// RSQ FX Lab: Hits -- THE RECIPES: what each effect is made of. Every piece is an RSQFXH_Bit (bit.zs) with one of our
// pre-drawn sprites (art.zs, lab/fx_lab/hits/tools/gen_hits_art.py). Light (fire, sparks, plasma, flashes) is additive;
// dust, smoke, rocks and cracks are drawn normal (lab/fx_lab/STYLE.md 8).

extend class RSQFXH_Handler
{
	static const String SPARKSPR[] = { "HXHA", "HXHB", "HXHC", "HXHD", "HXHE", "HXHF", "HXHG", "HXHH", "HXHI", "HXHJ", "HXHK", "HXHL" };
	static const String ROCK[] = { "HXR1", "HXR2", "HXR3", "HXR4" };
	static const String SHARD[] = { "HXI1", "HXI2", "HXI3", "HXI4" };

	static double Rnd(double a, double b) { return frandom[RSQFXH](a, b); }

	static double TallOf(Actor mo)
	{
		// the living height: Die() has already cut the corpse's
		let d = GetDefaultByType(mo.GetClass());
		return max(16.0, d ? d.Height : mo.height);
	}

	// ------------------------------------------------------------------ building blocks
	// a PSX fire tongue standing on the ground at `at`: loops, dies down over its last 10 steps; starts at a random frame
	RSQFXH_Bit Tongue(Vector3 at, Name spr, int life, double sc, int delay = 0)
	{
		let b = Piece(at, spr, RSQFXH_Art.N_HXO1, 2, sc);
		if (!b) return null;
		b.cycle = true;
		b.age = random[RSQFXH](0, 15) * 2;
		b.life = b.age + life;
		b.shrinkT = 10;
		b.fadeT = 3;
		b.bForceYBillboard = true;
		if (delay > 0) { b.delay = delay; b.bInvisible = true; }
		return b;
	}

	// a flat ring of fire on the ground, looping
	RSQFXH_Bit FireRing(Vector3 at, Name spr, int life, double sc)
	{
		let b = Piece(at + (0, 0, 1), spr, RSQFXH_Art.N_HXO4, 2, sc);
		if (!b) return null;
		b.bFlatSprite = true;
		b.angle = Rnd(0, 360);
		b.cycle = true;
		b.life = life;
		b.fadeT = 6;
		return b;
	}

	// rocks or ice shards thrown out of `at`, tumbling, one bounce on the ground fz
	void Debris(Vector3 at, double fz, int n, bool ice, double speed, double sc, double ax, double ay)
	{
		for (int i = 0; i < n; i++)
		{
			int k = random[RSQFXH](0, 3);
			let b = Piece(at + (Rnd(-4, 4), Rnd(-4, 4), Rnd(-2, 4)), ice ? SHARD[k] : ROCK[k], RSQFXH_Art.N_HXR1, Rnd(0.7, 1.4),
				sc * Rnd(0.85, 1.15), STYLE_Normal);
			if (!b) continue;
			b.cycle = true;
			b.rev = random[RSQFXH](0, 1) == 1;
			b.life = random[RSQFXH](42, 60);
			b.fadeT = 4;
			double a = Rnd(0, 360), s = speed * Rnd(0.5, 1.0);
			b.v = (cos(a) * s + ax, sin(a) * s + ay, Rnd(0.5, 1.2) * speed);
			b.grav = 0.5;
			b.bounces = 1;
			b.fz = fz;
		}
	}

	// ground crack at `at`: races out white-hot, cools, holds `hold` steps
	RSQFXH_Bit Crack(Vector3 at, double sc, int hold)
	{
		static const String CR[] = { "HXC1", "HXC2", "HXC3" };
		let b = Piece(at + (0, 0, 0.6), CR[random[RSQFXH](0, 2)], RSQFXH_Art.N_HXC1, 2, sc, STYLE_Normal);
		if (!b) return null;
		b.bBright = true;
		b.bFlatSprite = true;
		b.angle = Rnd(0, 360);
		b.life += hold;
		b.fadeT = 4;
		return b;
	}

	// Melee's pixel wave (two rings, the second a little later, wider and fainter): rainbow, or one shade
	void Wave(Vector3 at, double reach, Color c, bool rainbow, double alpha = 1.0)
	{
		double h0 = Rnd(0, 360);
		for (int k = 0; k < 2; k++)
		{
			let b = Piece(at + (0, 0, 1 + k), 'HXSW', RSQFXH_Art.N_HXSW, 1, reach * 2.0 / 89.0 * (k == 0 ? 1.0 : 1.15),
				STYLE_AddShaded, k == 0 ? alpha : alpha * 0.45);
			if (!b) continue;
			b.bFlatSprite = true;
			if (k > 0) { b.delay = 3; b.bInvisible = true; }
			if (rainbow) { b.mode = 4; b.hue0 = h0 + k * 40; b.Rainbow(); }
			else b.SetShade(c);
		}
	}

	// a burst of small things flying out of `at`
	void Spray(Vector3 at, Name spr, int nf, int n, double speed, double sc, double tpf = 2, double grav = 0, double up = 0)
	{
		for (int i = 0; i < n; i++)
		{
			let b = Piece(at, spr, nf, tpf, sc * Rnd(0.8, 1.2));
			if (!b) continue;
			double a = Rnd(0, 360), s = speed * Rnd(0.4, 1.0);
			b.v = (cos(a) * s, sin(a) * s, Rnd(-0.3, 1.0) * speed * 0.6 + up);
			b.grav = grav;
			b.fz = -32768;
			b.roll = Rnd(0, 360);
		}
	}

	// ------------------------------------------------------------------ 1. TIER DEATHS
	void TierDeath(Actor mo, int t)
	{
		double hg = TallOf(mo);
		double sz = clamp(hg / 56.0, 0.7, 2.2);
		double rad = max(mo.radius, 12.0);
		double fz = mo.floorz;
		Vector3 p = mo.pos;
		Vector3 mid = p + (0, 0, hg * 0.5);
		Vector3 ground = (p.x, p.y, fz);
		switch (t)
		{
		case 3:   // BLUE: a lightning burst, and bolts down to the ground around it
		{
			Piece(mid, 'HXL1', RSQFXH_Art.N_HXL1, 2, 0.9 * sz);
			for (int i = 0; i < 3; i++)
			{
				double a = Rnd(0, 360), r = Rnd(0.6, 1.6) * rad;
				Vector3 at = (p.x + cos(a) * r, p.y + sin(a) * r, fz);
				let b = Piece(at, 'HXL3', RSQFXH_Art.N_HXL3, 2, 1.0);
				if (b)
				{
					b.bForceYBillboard = true;
					b.scale = (Rnd(0.7, 1.0), max(0.3, (mid.z + hg * 0.2 - fz) / 96.0));
					b.delay = i * 3 + 1; b.bInvisible = true;
				}
				let g = Piece(at, 'HXL2', RSQFXH_Art.N_HXL2, 2, 0.8);
				if (g) { g.bForceYBillboard = true; g.delay = i * 3 + 2; g.bInvisible = true; }
			}
			Spray(mid, 'HXHB', RSQFXH_Art.N_HXHB, 4, 4, 0.6, 1);
			break;
		}
		case 5:   // CYAN: shatters into ice shards, a frost puff
		{
			Debris(mid, fz, 8, true, 4.5, sz * 0.9, 0, 0);
			for (int i = 0; i < 3; i++)
			{
				let b = Piece(mid + (Rnd(-8, 8), Rnd(-8, 8), Rnd(-8, 8)), 'HXF1', RSQFXH_Art.N_HXF1, 3, sz * Rnd(0.9, 1.3), STYLE_Normal);
				if (b) { b.v = (Rnd(-0.6, 0.6), Rnd(-0.6, 0.6), Rnd(0.1, 0.5)); b.bBright = true; }
			}
			Spray(mid, 'HXF2', RSQFXH_Art.N_HXF2, 4, 2.5, 1.0, 2);
			break;
		}
		case 2:   // GREEN: an acid splash, and a puddle of green PSX fire that burns about 2 s
		{
			Piece(mid, 'HXA1', RSQFXH_Art.N_HXA1, 2, sz);
			Spray(mid, 'HXHA', RSQFXH_Art.N_HXHA, 4, 3, 0.6, 1, 0.3);
			FireRing(ground, 'HXG4', 70, 0.45 * sz);
			Tongue(ground, 'HXG2', 62, 0.8 * sz, 2);
			for (int i = 0; i < 4; i++)
			{
				double a = i * 90 + Rnd(-25, 25), r = Rnd(0.6, 1.1) * 16 * sz;
				Tongue(ground + (cos(a) * r, sin(a) * r, 0), 'HXG1', random[RSQFXH](52, 66), Rnd(0.6, 0.9) * sz, 2 + i * 2);
			}
			break;
		}
		case 7:   // YELLOW: a PSX fire flare-up
		{
			Tongue(ground, 'HXO3', 46, sz);
			for (int i = 0; i < 4; i++)
			{
				double a = i * 90 + Rnd(-30, 30), r = rad * Rnd(0.6, 1.0);
				Tongue(ground + (cos(a) * r, sin(a) * r, 0), 'HXO2', random[RSQFXH](32, 44), Rnd(0.7, 0.95) * sz, i);
			}
			let ring = FireRing(ground, 'HXO4', 18, 0.7 * sz);
			if (ring) ring.cycle = false;
			Spray(mid, 'HXHF', RSQFXH_Art.N_HXHF, 4, 2, 0.7, 1, 0, 1.5);
			break;
		}
		case 4:   // PURPLE: a plasma implosion, then the pop
		{
			Piece(mid, 'HXP1', RSQFXH_Art.N_HXP1, 2, 1.2 * sz);
			let pop = Piece(mid, 'HXP2', RSQFXH_Art.N_HXP2, 2, 1.3 * sz);
			if (pop) { pop.delay = 15; pop.bInvisible = true; }
			let rs = Piece(mid, 'HXP3', RSQFXH_Art.N_HXP3, 2, 1.1 * sz);
			if (rs) { rs.delay = 15; rs.bInvisible = true; rs.roll = Rnd(0, 360); }
			break;
		}
		case 10:  // RED: a blood-red shockwave ring
		{
			Wave(ground, 90 * sz, Color(255, 255, 36, 24), false);
			Piece(mid, 'HXD1', RSQFXH_Art.N_HXD1, 3, 1.2 * sz);
			Piece(mid, 'HXD2', RSQFXH_Art.N_HXD2, 2, 0.9 * sz);
			break;
		}
		case 6:   // BROWN: healing-green motes rising
		{
			for (int i = 0; i < 10; i++)
			{
				double a = Rnd(0, 360), r = Rnd(0, 1.2) * rad;
				let b = Piece((p.x + cos(a) * r, p.y + sin(a) * r, fz + Rnd(2, hg * 0.7)), 'HXM1', RSQFXH_Art.N_HXM1, 3, Rnd(1.0, 1.6));
				if (!b) continue;
				b.cycle = true;
				b.life = random[RSQFXH](40, 62);
				b.fadeT = 4;
				b.mode = 2;
				b.phase = Rnd(0, 360);
				b.v = (0, 0, Rnd(0.7, 1.5));
				b.delay = random[RSQFXH](0, 10); b.bInvisible = b.delay > 0;
			}
			Wave(ground, 48 * sz, Color(255, 60, 230, 90), false, 0.8);
			break;
		}
		case 9:   // GRAY: stone chunks and a dust burst
		{
			Debris(mid, fz, 7, false, 4, sz, 0, 0);
			Piece(mid, 'HXE1', RSQFXH_Art.N_HXE1, 2, 0.9 * sz, STYLE_Normal);
			for (int i = 0; i < 2; i++)
			{
				let b = Piece(ground + (Rnd(-12, 12), Rnd(-12, 12), 8), 'HXE2', RSQFXH_Art.N_HXE2, 3, sz, STYLE_Normal);
				if (b) b.v = (Rnd(-0.7, 0.7), Rnd(-0.7, 0.7), 0.2);
			}
			break;
		}
		case 12:  // BLACK: a smoke burst
		{
			for (int i = 0; i < 6; i++)
			{
				double a = Rnd(0, 360);
				let b = Piece(mid + (cos(a) * 6, sin(a) * 6, Rnd(-8, 8)), 'HXK1', RSQFXH_Art.N_HXK1, 3, Rnd(1.0, 1.4) * sz, STYLE_Normal);
				if (!b) continue;
				b.v = (cos(a) * Rnd(0.5, 1.1), sin(a) * Rnd(0.5, 1.1), Rnd(0.2, 0.7));
				b.grow = 1.01;
				b.roll = Rnd(0, 360);
			}
			Spray(mid, 'HXHK', RSQFXH_Art.N_HXHK, 3, 2, 0.6, 1);
			break;
		}
		case 13:  // WHITE: a gold sparkle burst
		{
			for (int i = 0; i < 3; i++) Piece(mid + (Rnd(-10, 10), Rnd(-10, 10), Rnd(-10, 10)), 'HXY1', RSQFXH_Art.N_HXY1, 2, 1.5 * sz);
			Spray(mid, 'HXY2', RSQFXH_Art.N_HXY2, 10, 3.5, 1.3, 3, 0.08, 1.0);
			Wave(ground, 80 * sz, Color(255, 255, 210, 80), false);
			break;
		}
		case 11:  // ABYSS: a short dark vortex
		{
			let b = Piece(mid, 'HXV1', RSQFXH_Art.N_HXV1, 2, 1.3 * sz, STYLE_Normal);
			if (b) { b.cycle = true; b.life = 32; b.mode = 3; b.spin = 14; b.fadeT = 4; }
			let f = Piece(ground + (0, 0, 1), 'HXV1', RSQFXH_Art.N_HXV1, 2, 1.7 * sz, STYLE_Normal, 0.9);
			if (f) { f.bFlatSprite = true; f.cycle = true; f.life = 36; f.mode = 3; f.spin = -10; f.fadeT = 4; }
			Spray(mid, 'HXHJ', RSQFXH_Art.N_HXHJ, 4, 3, 0.6, 1);
			break;
		}
		case 8:   // FIREBLU: blue PSX fire
		{
			Tongue(ground, 'HXB3', 46, sz);
			for (int i = 0; i < 3; i++)
			{
				double a = i * 120 + Rnd(-30, 30), r = rad * Rnd(0.5, 0.9);
				Tongue(ground + (cos(a) * r, sin(a) * r, 0), 'HXB2', random[RSQFXH](34, 44), Rnd(0.7, 0.95) * sz, i);
			}
			let ring = FireRing(ground, 'HXB4', 18, 0.7 * sz);
			if (ring) ring.cycle = false;
			break;
		}
		}
	}

	// ------------------------------------------------------------------ 3. WALL SPLAT
	void WallSplat(Actor mo)
	{
		Line l = mo.MovementBlockingLine;
		if (!l) return;
		Vector2 a = l.v1.p, d = l.delta;
		double dd = d dot d;
		if (dd < 1) return;
		double k = clamp(((mo.pos.xy - a) dot d) / dd, 0.0, 1.0);
		Vector2 cp = a + d * k;
		Vector2 dir = cp - mo.pos.xy;
		double dist = dir.Length();
		if (dist < 0.5) dir = (cos(mo.angle), sin(mo.angle)); else dir /= dist;
		double hz = TallOf(mo) * 0.55;
		mo.A_SprayDecal("RSQFXHWallCrack", dist + 32, (0, 0, hz), (dir.x, dir.y, 0));
		Vector3 hit = (cp.x - dir.x * 3, cp.y - dir.y * 3, mo.pos.z + hz);
		let b = Piece(hit, 'HXE2', RSQFXH_Art.N_HXE2, 2, 0.9, STYLE_Normal);
		if (b) b.v = (-dir.x * 0.6, -dir.y * 0.6, 0.3);
		let c = Piece(hit, 'HXE1', RSQFXH_Art.N_HXE1, 1, 0.5, STYLE_Normal);
		Debris(hit, mo.floorz, 4, false, 2, 0.7, -dir.x * 2.5, -dir.y * 2.5);
	}

	// ------------------------------------------------------------------ 4. EXPLOSIONS
	// The explosion's OWN look (owner 2026-12-14: "why does throwing grenade trigger ground pound?"): no rocks, floor
	// cracks or dust ring, which are Ground Pound's. STYLE.md 6: the flash first, the fireball peaks early, a fire
	// column off the ground, hot sparks, then black smoke that erodes (rule 5) and stays low (never a cloud in the sky).
	void Boom(Vector3 at, double fz, double cz, bool incendiary)
	{
		bool low = at.z - fz < 56;
		Vector3 ground = (at.x, at.y, fz);
		Piece(at, 'HXX3', RSQFXH_Art.N_HXX3, 1, 1.5);
		let fb = Piece(at, 'HXX1', RSQFXH_Art.N_HXX1, 2, 1.15);
		if (fb) fb.roll = random[RSQFXH](0, 3) * 90;
		if (low)
		{
			let col = Piece(ground, 'HXX2', RSQFXH_Art.N_HXX2, 2, 0.85);
			if (col) { col.bForceYBillboard = true; col.delay = 1; col.bInvisible = true; }
		}
		for (int i = 0; i < 2; i++)
		{
			let sp = Piece(at, 'HXX4', RSQFXH_Art.N_HXX4, 2, Rnd(1.1, 1.5));
			if (sp) sp.roll = Rnd(0, 360);
		}
		// smoke: a few puffs that start after the fire, drift a little and erode away under the ceiling
		double top = min(at.z + 24, cz - 24);
		for (int i = 0; i < 3; i++)
		{
			double a = i * 120 + Rnd(-30, 30);
			Vector3 sat = (at.x + cos(a) * 8, at.y + sin(a) * 8, max(fz + 8, min(at.z + Rnd(0, 8), top)));
			let b = Piece(sat, 'HXK1', RSQFXH_Art.N_HXK1, 3, Rnd(0.9, 1.2), STYLE_Normal);
			if (!b) continue;
			b.delay = 8 + i * 2; b.bInvisible = true;
			b.v = (cos(a) * 0.4, sin(a) * 0.4, at.z + 8 < top ? 0.15 : 0);
			b.roll = Rnd(0, 360);
			b.fadeT = 3;
		}
		if (incendiary && at.z - fz < 160)
		{
			// the Incendiary Launcher's fire stays burning on the ground about 3 s
			FireRing(ground, 'HXO4', 105, 0.8);
			for (int i = 0; i < 5; i++)
			{
				double a = i * 72 + Rnd(-20, 20), r = Rnd(10, 30);
				Tongue(ground + (cos(a) * r, sin(a) * r, 0), (i % 2) == 1 ? 'HXO2' : 'HXO1', random[RSQFXH](88, 105), Rnd(0.75, 1.0), i);
			}
		}
	}

	// ------------------------------------------------------------------ 5. TIER-COLORED HIT SPARKS
	void HitSpark(Actor mo, Actor inf, Actor src, int t)
	{
		if (t < 2 || t > 13) return;
		Vector3 at;
		if (inf && inf != src && inf != mo && mo.Distance3D(inf) < mo.radius + 40) at = inf.pos;
		else
		{
			Vector2 d = src.pos.xy - mo.pos.xy;
			double l = d.Length();
			d = l > 0 ? d / l : (1, 0);
			at = mo.pos + (d.x * mo.radius * 0.8, d.y * mo.radius * 0.8, mo.height * 0.6);
		}
		if (SkyAt(at, 4)) return;
		let b = Piece(at, SPARKSPR[t - 2], RSQFXH_Art.N_HXHA, 1, Rnd(0.5, 0.7));
		if (b) b.roll = Rnd(0, 360);
	}
}
