// RSQ Grenade -- THE EXTRA BLAST LOOKS (owner 2026-12-15 12:52: "i do like our OG grenade explosion. i like your mockups
// a lot too though, so myabe we can have variety in our blasts"; 12:58: "make the incendiary and freeze even bolder ...
// we can spare the bduged for those few frames"; 13:12: "all of them").
//
// VARIETY, NOT REPLACEMENT. The blasts that ship play exactly as before. Each row of Extra Blast Looks (CVARINFO
// rsqgn_vx_*, on by default) adds its look to HALF of those blasts, at random (a coin per blast): the other half are the
// originals alone. Off: the originals every time.
//
// SPRITE SCALING (the Sega Super Scaler way): a piece is one of the pack's own frames, scaled per tic (a ring racing
// out, a chunk growing as it flies at you, a crystal popping up). Pieces stay near the blast's own pixel size: rings
// switch between a small and a big ring frame, chunks top out at about 2-3x.
//
// THE PIECES. Every piece is an RSQGN_VxBit (an RSQGN_BarrelBit): counted against Effects Cap like the blasts' own
// layers (none spawned past it), run on the world's time (RSQ SlowMo: RSQGN_Clock), gone when its own clock says.
//   Barrels (#5-#9): a floor shockwave ring out to the blast's reach and 7 hot chunks.
//   Frag: 6 hot chunks.
//   Incendiary: the PS1 fire (shaders/rsqgn/psx.fp on copies of the pack's flames and glows, TEXTURES.txt): a column
//     of soft additive glows burning white-hot to red, a ring of burning fuel racing out to the fire's reach, 9 burning
//     globs that set fires where they land, flames over the burning ground for its whole life.
//   Freeze: a cold-snap ring, frost creeping over the floor, a crown of 10 big crystals that pop up round the blast,
//     glint (glint.fp) and shatter in turn, 14 big glinting shards that bounce and shatter.
//   Impact: hit-stop (the blast's own frames hold 3 tics on the hit: RSQGN_Boom.HoldFor), a streak star, three shock
//     rings, 12 pieces of rubble kicked low and far.
//   Stun: pixel lightning arcs that jump every 2 tics (textured particles: square whatever the particle setting),
//     torn sideways in bands on the glitch beats, two pulse rings.
//   Smoke: a burst at once (the cloud's own puffs start 12 tics in): 12 puffs rolling out low and a hissing column, in
//     mesh transparency (mesh.fp).
//   Flash: a hard pixel star over the bloom, 8 rays, a negative afterimage stepping through colours.
//   Charm: 14 pink twinkles spiralling up, two slow pink rings.
//   Infight: 8 anger marks popping, green arcs, two fast green rings.
// Nothing here lights the room, shakes the view or tints it.

class RSQGN_VxBit : RSQGN_BarrelBit
{
	double clk;        // the world's time not yet stepped (RSQGN_Clock)
	int age;           // steps taken
	int delay;         // steps before it shows
	Default
	{
		+NOINTERACTION
		+NOGRAVITY
		+BRIGHT
		RenderStyle "Add";
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Names:   // never entered: names every sprite a piece sets by hand, so GetSpriteIndex finds them
		QB00 R 0;
		QB01 A 0;
		QE01 A 0;
		QE01 T 0;
		QE01 V 0;
		QE02 A 0;
		QE02 O 0;
		QGIC H 0;
		QGVF A 0;
		QGVG A 0;
		QGVB A 0;
		QGVI A 0;
		QGVS A 0;
		QGVH A 0;
		Stop;
	}

	// a piece, if the effects cap has room (Effects Cap, rsqgn_barrel_cap): counted, as the blasts' own layers are
	static RSQGN_VxBit Make(Class<RSQGN_VxBit> c, Vector3 p, int wait = 0)
	{
		let bk = RSQGN_BarrelBook.Get();
		if (bk && !bk.Room()) return null;
		let a = RSQGN_VxBit(Actor.Spawn(c, p));
		if (!a) return null;
		a.RSQCount(bk);
		a.delay = wait;
		a.bInvisible = true;
		return a;
	}
	// set up: the caller has filled its fields; the first step now, so it shows on the tic it was spawned
	void Go()
	{
		if (!StepIt()) { Destroy(); return; }
		ClearInterpolation();
	}
	bool StepIt()
	{
		if (age < delay) { bInvisible = true; age++; return true; }
		bool on = Step(age - delay);
		age++;
		return on;
	}
	// one world tic of it, `a` steps after it first showed; false: it is done
	virtual bool Step(int a) { return false; }

	override void Tick()
	{
		if (IsFrozen()) return;
		ClearInterpolation();
		clk += RSQGN_Clock.W();
		while (clk >= 1.0)
		{
			clk -= 1.0;
			if (!StepIt()) { Destroy(); return; }
		}
	}

	double FloorAt(Vector2 p) { return CurSector ? CurSector.floorplane.ZatPoint(p) : floorz; }
	void Show(Name spr, int fr)
	{
		sprite = GetSpriteIndex(spr);
		frame = fr;
		bInvisible = false;
	}
	// a fade in 4 steps (hard, as the blasts' own)
	static double Steps4(double v) { return v <= 0 ? 0 : int(v * 4.0 + 0.999) / 4.0; }
}

// ---------------------------------------------------------------------------------------------------------------------
// A FLOOR RING racing out (two size steps of the pack's ring art: QB00 R small, QE01 A big), or frost creeping (creep)
// ---------------------------------------------------------------------------------------------------------------------
class RSQGN_VxRing : RSQGN_VxBit
{
	double reach, amul;
	int tics;
	bool creep;
	void Setup(double r, int t, Name trans, double am = 1.0, bool cr = false)
	{
		reach = r; tics = t; amul = am; creep = cr;
		bFlatSprite = true; bForceXYBillboard = false; bRollSprite = false;
		angle = frandom[RSQGNVx](0, 360);
		if (trans != 'None') A_SetTranslation(trans);
		SetOrigin((pos.x, pos.y, FloorAt(pos.xy) + 0.6 + frandom[RSQGNVx](0, 0.3)), false);
		Go();
	}
	override bool Step(int a)
	{
		double diam, al;
		if (creep)
		{
			// FROST CREEP: out from 80 to 260 units across over 16 tics, held, gone in 4 steps from tic 22 to 34
			if (a > 33) return false;
			double p = min(1.0, a / 16.0);
			diam = 80 + 180 * (1 - (1 - p) ** 2);
			al = a < 21 ? 1.0 : Steps4(1 - (a - 21) / 12.0);
		}
		else
		{
			if (a >= tics) return false;
			double p = 1 - (1 - (a + 1.0) / tics) ** 2;    // fast out, easing at the edge
			diam = 2 * reach * p;
			al = a < tics * 0.5 ? 1.0 : Steps4(1 - (a - tics * 0.5) / (tics * 0.5));
		}
		if (diam < 60) { Show('QB00', 17); scale = (diam / 30.0, diam / 30.0); }   // R: the small ring, 30 across
		else { Show('QE01', 0); scale = (diam / 161.0, diam / 161.0); }           // A: the big ring, 161 across
		alpha = al * amul;
		return true;
	}
}

// ---------------------------------------------------------------------------------------------------------------------
// A CHUNK thrown out: one small frame, growing as it flies (the arcade "coming at you"), stepping hot -> cooled, turning
// in 90-degree steps, falling. set 0 barrel fire (QB01 A-K), 1 frag fire (QE02 A-F, QB01 G-K), 2 an Incendiary glob
// (QGVB, the PS1 look, the kind's gold; sets a fire where it lands), 3 rubble (QB01 H I J Q R, bouncing)
// ---------------------------------------------------------------------------------------------------------------------
class RSQGN_VxChunk : RSQGN_VxBit
{
	int set, life, rot0;
	Vector3 v;
	double drag, grav, s0, s1;
	void Setup(int st, Vector3 vel, double dr, double gr, double a0, double a1, int lf)
	{
		set = st; v = vel; drag = dr; grav = gr; s0 = a0; s1 = a1; life = lf;
		rot0 = random[RSQGNVx](0, 3);
		if (set == 2) A_SetTranslation('RSQGN_K2');
		Go();
	}
	override bool Step(int a)
	{
		if (a >= life) return false;
		Vector3 p = pos;
		if (a > 0) { p += v; v.x *= drag; v.y *= drag; v.z -= grav; }
		double fz = FloorAt(p.xy);
		if (p.z <= fz + 2)
		{
			p.z = fz + 2;
			if (set == 2)
			{
				// a glob lands: a fire where it fell, for 60 tics
				let b = RSQGN_VxBurn(Make("RSQGN_VxBurn", p));
				if (b) b.Setup(6, 3, 60, 0.6);
				return false;
			}
			if (set == 3 && v.z < -1) v.z = -v.z * 0.35;
			else v.z = 0;
		}
		double s = s0 + (s1 - s0) * min(1.0, a / 8.0);
		bool hot;
		int n;
		if (set == 2)
		{
			Show('QGVB', min(2, a / 4));
			hot = true;
		}
		else if (set == 3)
		{
			n = min(4, a * 5 / life);
			static const int RF[] = { 7, 8, 9, 16, 17 };   // H I J Q R
			Show('QB01', RF[n]);
			hot = a < 4;
		}
		else
		{
			n = min(10, a * 11 / life);
			if (set == 1 && n < 6) Show('QE02', n);           // A-F
			else if (set == 1) Show('QB01', n);                // G-K
			else Show('QB01', n);                              // A-K
			hot = n < 6;
		}
		A_SetRenderStyle(1.0, hot ? STYLE_Add : STYLE_Translucent);
		bBright = hot;
		scale = (s, s);
		roll = ((a / 2 + rot0) % 4) * 90;
		SetOrigin(p, true);
		return true;
	}
}

// ---------------------------------------------------------------------------------------------------------------------
// INCENDIARY: the PS1 flames (QGVF: RSQGN_Flame's art through psx.fp), a spawner of them, the burning fuel's ring, the
// column of glows
// ---------------------------------------------------------------------------------------------------------------------
class RSQGN_VxFlame : RSQGN_VxBit
{
	double vz;
	void Setup(double s, double rise) { scale = (s, s); vz = rise; Go(); }
	override bool Step(int a)
	{
		if (a >= 16) return false;
		Show('QGVF', a / 2);                                   // A-H, 2 tics each (RSQGN_Flame's pace)
		if (a > 0) SetOrigin(pos + (0, 0, vz), true);
		return true;
	}
}
class RSQGN_VxBurn : RSQGN_VxBit
{
	double r, rise;
	int every, left;
	void Setup(double rad, int ev, int lf, double ri = -1) { r = rad; every = ev; left = lf; rise = ri; Go(); }
	override bool Step(int a)
	{
		if (a >= left) return false;
		if (a % every) return true;
		double an = frandom[RSQGNVx](0, 360), d = sqrt(frandom[RSQGNVx](0, 1)) * r;
		Vector2 p = pos.xy + (cos(an) * d, sin(an) * d);
		let f = RSQGN_VxFlame(Make("RSQGN_VxFlame", (p.x, p.y, FloorAt(p) + 2)));
		if (f) f.Setup(1.0, rise >= 0 ? rise : frandom[RSQGNVx](0.3, 0.8));
		return true;
	}
}
class RSQGN_VxNapalm : RSQGN_VxBit
{
	double reach;
	void Setup(double r) { reach = r; Go(); }
	override bool Step(int a)
	{
		if (a < 1) return true;
		if (a > 12) return false;
		double rad = reach * (1 - (1 - a / 12.0) ** 2);
		for (int i = 0; i < 7; i++)
		{
			double an = frandom[RSQGNVx](0, 360);
			Vector2 p = pos.xy + (cos(an) * rad, sin(an) * rad);
			let f = RSQGN_VxFlame(Make("RSQGN_VxFlame", (p.x, p.y, FloorAt(p) + 2)));
			if (f) f.Setup(1.0, frandom[RSQGNVx](0.4, 1.0));
		}
		return true;
	}
}
class RSQGN_VxGlow : RSQGN_VxBit
{
	Vector3 v;
	double s0, s1;
	int life, col;
	void Setup(Vector3 vel, double a0, double a1, int lf)
	{
		v = vel; s0 = a0; s1 = a1; life = lf; col = -1;
		A_SetRenderStyle(0.9, STYLE_AddStencil);
		Go();
	}
	override bool Step(int a)
	{
		if (a >= life) return false;
		double f = a / double(life);
		// white-hot, yellow, orange, ember red
		int c = f < 0.15 ? 0xFFF0C8 : f < 0.45 ? 0xFFAA3C : f < 0.75 ? 0xE65A19 : 0x82230C;
		if (c != col) { col = c; SetShade(c); }
		Show('QGVG', frame);
		double s = s0 + (s1 - s0) * min(1.0, f * 1.6);
		scale = (s, s);
		alpha = 0.9 * (f > 0.7 ? 1 - (f - 0.7) / 0.3 : 1.0);
		if (a > 0) SetOrigin(pos + v, true);
		return true;
	}
}
class RSQGN_VxColumn : RSQGN_VxBit
{
	override bool Step(int a)
	{
		if (a >= 13) return false;
		for (int i = 0; i < 2; i++)
		{
			let g = RSQGN_VxGlow(Make("RSQGN_VxGlow", pos + (frandom[RSQGNVx](-26, 26), frandom[RSQGNVx](-26, 26), frandom[RSQGNVx](6, 30))));
			if (!g) continue;
			g.frame = random[RSQGNVx](0, 2);
			g.Setup((frandom[RSQGNVx](-1.2, 1.2), frandom[RSQGNVx](-1.2, 1.2), frandom[RSQGNVx](1.6, 3.4)),
				frandom[RSQGNVx](0.08, 0.14), frandom[RSQGNVx](0.26, 0.44), random[RSQGNVx](16, 30));
		}
		return true;
	}
}

// ---------------------------------------------------------------------------------------------------------------------
// FREEZE: the crystals of the crown, the shards (QGVI: QGIC A-C through glint.fp), and their shatter (QGIC I, H)
// ---------------------------------------------------------------------------------------------------------------------
class RSQGN_VxCrystal : RSQGN_VxBit
{
	int pick, shat;
	double pk;
	void Setup(int fr, double peak, int shatterAt) { pick = fr; pk = peak; shat = shatterAt; Go(); }
	override bool Step(int a)
	{
		double fz = FloorAt(pos.xy);
		if (a >= shat)
		{
			int i = a - shat;
			if (i > 7) return false;
			Show('QGIC', i < 4 ? 8 : 7);                        // I, then H
			double s = 1.6 + 0.25 * i;
			scale = (s, s);
			alpha = 1 - i / 8.0;
			SetOrigin((pos.x, pos.y, fz + 14), true);
			return true;
		}
		double sc = 1.0;
		if (a == 0) sc = 0.3; else if (a == 1) sc = 0.75; else if (a == 2) sc = 1.2;   // pops up past its size, settles
		Show('QGVI', pick);
		scale = (pk * 0.8 * sc, pk * 1.4 * sc);                 // drawn tall: a standing crystal
		SetOrigin((pos.x, pos.y, fz + 10 * pk * 1.4 * sc), true);
		return true;
	}
}
class RSQGN_VxShard : RSQGN_VxBit
{
	int pick, life;
	Vector3 v;
	void Setup(Vector3 vel, int lf) { v = vel; life = lf; pick = random[RSQGNVx](0, 2); Go(); }
	override bool Step(int a)
	{
		if (a >= life)
		{
			int i = a - life;
			if (i > 6) return false;
			Show('QGIC', i < 3 ? 8 : 7);
			double s = 1.3 + 0.15 * i;
			scale = (s, s);
			alpha = 1 - i / 7.0;
			return true;
		}
		Vector3 p = pos;
		if (a > 0) { p += v; v.x *= 0.88; v.y *= 0.88; v.z -= 0.9; }
		double fz = FloorAt(p.xy);
		if (p.z < fz + 4) { p.z = fz + 4; v.z = -v.z * 0.3; }
		Show('QGVI', pick);
		double s = 1.6 + 1.4 * min(1.0, a / 8.0);
		scale = (s, s);
		roll = ((a / 3) % 4) * 90;
		SetOrigin(p, true);
		return true;
	}
}

// ---------------------------------------------------------------------------------------------------------------------
// STARS, RAYS, THE AFTERIMAGE, TWINKLES, MARKS: one frame each, scaled per tic
// ---------------------------------------------------------------------------------------------------------------------
class RSQGN_VxStar : RSQGN_VxBit
{
	bool flash;
	void Setup(bool fl) { flash = fl; Go(); }
	override bool Step(int a)
	{
		// Impact: 1.0 to 2.8 over 5 tics, fading the last two; Flash: 1.2 to 3.4 over 4
		static const double SI[] = { 1.0, 1.6, 2.2, 2.6, 2.8 };
		static const double AI[] = { 1.0, 1.0, 1.0, 0.75, 0.5 };
		static const double SF[] = { 1.2, 2.2, 3.0, 3.4 };
		if (a >= (flash ? 4 : 5)) return false;
		double s = flash ? SF[a] : SI[a];
		Show('QE02', 14);                                       // O: the streak star
		scale = (s, s);
		alpha = flash ? 1.0 : AI[a];
		roll = (a % 2) * 45;
		return true;
	}
}
class RSQGN_VxGhost : RSQGN_VxBit
{
	int col;
	override bool Step(int a)
	{
		if (a >= 21) return false;
		static const int GHOSTCOL[] = { 0x00FFFF, 0xFF00FF, 0x5A5AFF, 0x00A0A0, 0x780078, 0x28285A };
		if (a == 0) A_SetRenderStyle(1.0, STYLE_AddStencil);
		int c = GHOSTCOL[min(5, a / 3)];
		if (c != col) { col = c; SetShade(c); }
		Show('QE02', 14);
		scale = (3.4, 3.4);
		roll = 45;
		return true;
	}
}
class RSQGN_VxRay : RSQGN_VxBit
{
	Vector2 dir;
	void Setup(double ang) { dir = (cos(ang), sin(ang)); Go(); }
	override bool Step(int a)
	{
		if (a >= 6) return false;
		Show('QE01', 19);                                       // T: the four-way streak
		scale = (1.6, 1.6);
		alpha = 1 - a / 6.0;
		if (a > 0) SetOrigin(pos + (dir.x * 34, dir.y * 34, 0), true);
		return true;
	}
}
class RSQGN_VxTwinkle : RSQGN_VxBit
{
	Vector3 c0;
	double ang0;
	int idx;
	void Setup(Vector3 centre, double a0, int i) { c0 = centre; ang0 = a0; idx = i; A_SetTranslation('RSQGN_VxPink'); Go(); }
	override bool Step(int a)
	{
		if (a >= 30) return false;
		static const double PULSE[] = { 0.5, 1.0, 1.5, 1.0 };
		double an = ang0 + a * 12.6, rad = 40 + a * 1.5;
		Show('QE01', 21);                                       // V: the twinkle
		double s = PULSE[(a + idx) % 4] * 1.4;
		scale = (s, s);
		alpha = a > 22 ? 1 - (a - 22) / 8.0 : 1.0;
		SetOrigin(c0 + (cos(an) * rad, sin(an) * rad, 12 + a * 3), a > 0);
		return true;
	}
}
class RSQGN_VxMark : RSQGN_VxBit
{
	double pk;
	int hold;
	void Setup(double peak, int hd) { pk = peak; hold = hd; A_SetTranslation('RSQGN_VxGreen'); Go(); }
	override bool Step(int a)
	{
		if (a > hold + 4) return false;
		static const double POPIN[] = { 0.35, 0.8, 1.15, 1.0 };
		static const double POPOUT[] = { 0.6, 0.3, 0.15 };
		double c;
		if (a < 4) c = POPIN[a];
		else if (a < hold) c = 1.0;
		else if (a < hold + 2) c = 0.85;
		else c = POPOUT[min(2, a - hold - 2)];
		Show('QE01', 19);
		scale = (pk * c, pk * c);
		roll = ((a / 2) % 4) * 90;
		return true;
	}
}

// ---------------------------------------------------------------------------------------------------------------------
// LIGHTNING ARCS (Stun, Infight): zigzags of square dots (textured particles, RSQGNPX) from the blast's heart out to
// points round it, a new set every 2 tics; with glitch, bands of them torn sideways on alternate beats
// ---------------------------------------------------------------------------------------------------------------------
class RSQGN_VxArcs : RSQGN_VxBit
{
	int col, n, lastTic;
	bool glitch;
	void Setup(int c, int num, int un, bool gl) { col = c; n = num; lastTic = un; glitch = gl; Go(); }
	override bool Step(int a)
	{
		if (a >= lastTic) return false;
		bInvisible = true;
		if (a % 2) return true;
		double w = RSQGN_Clock.W();
		FSpawnParticleParams pp;
		pp.texture = TexMan.CheckForTexture("RSQGNPX", TexMan.Type_Any);
		pp.style = STYLE_Add;
		pp.flags = SPF_FULLBRIGHT;
		pp.lifetime = RSQGN_Clock.Life(2, w);
		pp.sizestep = 0; pp.fadestep = 0;
		pp.vel = (0, 0, 0); pp.accel = (0, 0, 0);
		pp.startroll = 0; pp.rollvel = 0; pp.rollacc = 0;
		double fz = FloorAt(pos.xy);
		// the glitch beat: three bands torn sideways
		bool beat = glitch && a < 16 && (a / 2) % 2 == 0;
		Array<double> bz0, bz1, bsx, bsy;
		for (int b = 0; b < 3; b++)
		{
			double z0 = beat ? fz + frandom[RSQGNVx](0, 140) : 1e9;
			bz0.Push(z0);
			bz1.Push(z0 + frandom[RSQGNVx](4, 9));
			double sa = frandom[RSQGNVx](0, 360), sd = frandom[RSQGNVx](6, 18) * (random[RSQGNVx](0, 1) ? 1 : -1);
			bsx.Push(cos(sa) * sd);
			bsy.Push(sin(sa) * sd);
		}
		int m = a < lastTic * 0.55 ? n : max(1, n / 3);
		Vector3 o = (pos.x, pos.y, fz + 24);
		for (int i = 0; i < m; i++)
		{
			double an = frandom[RSQGNVx](0, 360), d = frandom[RSQGNVx](60, 160);
			Vector3 e = (pos.x + cos(an) * d, pos.y + sin(an) * d, fz + frandom[RSQGNVx](0, 60));
			Vector2 perp = (-sin(an), cos(an));
			Vector3 prev = o;
			for (int s = 1; s <= 7; s++)
			{
				double f = s / 7.0;
				Vector3 q = o + (e - o) * f;
				if (s < 7)
				{
					double j = frandom[RSQGNVx](-12, 12);
					q += (perp.x * j, perp.y * j, frandom[RSQGNVx](-8, 8));
				}
				Vector3 dv = q - prev;
				int pts = max(1, int(dv.Length() / 3));
				for (int k = 0; k < pts; k++)
				{
					Vector3 pt = prev + dv * (k / double(pts));
					bool torn = false;
					for (int b = 0; b < 3; b++)
						if (pt.z >= bz0[b] && pt.z < bz1[b]) { pt.x += bsx[b]; pt.y += bsy[b]; torn = true; }
					pp.pos = pt;
					pp.color1 = col; pp.size = 14; pp.startalpha = 0.55;
					Level.SpawnParticle(pp);
					pp.color1 = torn ? col : 0xFFFFFF; pp.size = 7; pp.startalpha = 1.0;
					Level.SpawnParticle(pp);
				}
				prev = q;
			}
		}
		return true;
	}
}

// ---------------------------------------------------------------------------------------------------------------------
// SMOKE: the burst's rolling puffs (QGVS: the cloud's QGCL art through mesh.fp) and the hissing column (QGVH: QGSC)
// ---------------------------------------------------------------------------------------------------------------------
class RSQGN_VxPuff : RSQGN_VxBit
{
	Vector2 dir;
	double sp, z0;
	Default { -BRIGHT RenderStyle "Normal"; }
	void Setup(double ang, double speed, double zz) { dir = (cos(ang), sin(ang)); sp = speed; z0 = zz; Go(); }
	override bool Step(int a)
	{
		if (a >= 56) return false;
		double d = 0;
		for (int k = 0; k < a; k++) d += sp * 0.92 ** k;
		Vector2 p = (dir.x * d, dir.y * d);
		Show('QGVS', min(11, a / 5));
		double s = 0.6 + 1.2 * min(1.0, a / 18.0);
		scale = (s, s);
		Vector2 at = (c0x, c0y) + p;
		SetOrigin((at.x, at.y, FloorAt(at) + z0 + 0.15 * a), a > 0);
		return true;
	}
	double c0x, c0y;
}
class RSQGN_VxHiss : RSQGN_VxBit
{
	Default { -BRIGHT RenderStyle "Normal"; }
	override bool Step(int a)
	{
		if (a >= 40) return false;
		Show('QGVH', (a / 2) % 5);
		double s = 1.0 + 0.5 * min(1.0, a / 10.0);
		scale = (s, s);
		return true;
	}
}

// =====================================================================================================================
// WHO GETS WHAT: called by the blasts (explosions.zs RSQGN_Boom.Begin for barrels; kinds.zs RSQGN_Kind.Look for grenades)
// =====================================================================================================================
class RSQGN_Vx play
{
	// the row is on, and this blast won the coin: half the blasts get the extra look, half are the original alone
	static bool Pick(String cv) { return RSQGN_Fx.B(cv, true) && random[RSQGNVx](0, 1) == 1; }

	static void Ring(Vector3 p, double reach, int tics, Name trans, int wait = 0, double am = 1.0)
	{
		let r = RSQGN_VxRing(RSQGN_VxBit.Make("RSQGN_VxRing", p, wait));
		if (r) r.Setup(reach, tics, trans, am);
	}
	static void Chunks(Vector3 p, int set, int n, double sk, double vk, double a0, double a1, int w0, int w1)
	{
		for (int i = 0; i < n; i++)
		{
			double an = frandom[RSQGNVx](0, 360), hs = frandom[RSQGNVx](9, 16) * vk;
			let c = RSQGN_VxChunk(RSQGN_VxBit.Make("RSQGN_VxChunk", p + (0, 0, frandom[RSQGNVx](10, 24)), random[RSQGNVx](w0, w1)));
			if (c) c.Setup(set, (cos(an) * hs, sin(an) * hs, frandom[RSQGNVx](7, 14) * vk), 0.9, 1.1, a0 * sk, a1 * sk, random[RSQGNVx](18, 26));
		}
	}

	// BARRELS (#5-#9, not a chain's mega or mushroom, not under water): the ring out to the blast's reach, 7 chunks
	static void ForBarrel(RSQGN_Boom b)
	{
		if (!b || !Pick("rsqgn_vx_barrel")) return;
		let c = RSQGN_CvKeep.Find("rsqgn_barrel_radius");
		double reach = 128 * (c ? clamp(c.GetFloat(), 1.0, 3.0) : 1.5);
		Ring(b.pos, reach, 9, 'None', 1);
		Chunks(b.pos, 0, 7, b.k, 0.5 + 0.5 * b.k, 1.2, 2.6, 2, 4);
	}

	// GRENADES, by kind. `boom`: the new blast this grenade plays (none with Grenade Explosion: Original, or on a kind
	// without a fireball)
	static void ForKind(Actor at, int k, Actor by, RSQGN_Boom boom)
	{
		if (!at || at.waterlevel >= 3) return;                 // under water: the originals alone
		Vector3 p = at.pos;
		double fz = at.CurSector ? at.CurSector.floorplane.ZatPoint(p.xy) : at.floorz;
		bool onFloor = p.z - fz < 24;                            // the floor rings only on (or just over) a floor
		switch (k)
		{
		case RSQGN_Kind.FRAG:
			if (boom && Pick("rsqgn_vx_frag")) Chunks(p, 1, 6, 1.0, 1.0, 1.0, 2.2, 2, 3);
			break;
		case RSQGN_Kind.IMPACT:
			if (!Pick("rsqgn_vx_impact")) break;
			if (boom) boom.HoldFor(3);
			{ let s = RSQGN_VxStar(RSQGN_VxBit.Make("RSQGN_VxStar", p + (0, 0, 22))); if (s) s.Setup(false); }
			if (onFloor) { Ring(p, 260, 7, 'None', 1); Ring(p, 220, 9, 'RSQGN_K1', 3); Ring(p, 180, 10, 'RSQGN_K1', 6, 0.75); }
			for (int i = 0; i < 12; i++)
			{
				double an = frandom[RSQGNVx](0, 360), hs = frandom[RSQGNVx](12, 22);
				let c = RSQGN_VxChunk(RSQGN_VxBit.Make("RSQGN_VxChunk", p + (0, 0, 6), random[RSQGNVx](0, 2)));
				if (c) c.Setup(3, (cos(an) * hs, sin(an) * hs, frandom[RSQGNVx](3, 8)), 0.85, 1.2, 1.4, 2.2, random[RSQGNVx](14, 22));
			}
			break;
		case RSQGN_Kind.INCENDIARY:
		{
			if (!Pick("rsqgn_vx_incendiary")) break;
			int lv = max(1, RSQGN_Upg.Lv(by, "Incendiary"));
			int bb = RSQGN_Upg.Lv(by, "BigBang");
			double r = 200 * (bb > 0 ? RSQGN_Upg.Num("BigBang.mult", bb, 1.0) : 1.0);   // the fire's reach (thrown.zs Blast)
			let col = RSQGN_VxBit.Make("RSQGN_VxColumn", p);
			if (col) col.Go();
			if (onFloor)
			{
				let nap = RSQGN_VxNapalm(RSQGN_VxBit.Make("RSQGN_VxNapalm", p));
				if (nap) nap.Setup(r);
				let burn = RSQGN_VxBurn(RSQGN_VxBit.Make("RSQGN_VxBurn", p, 12));
				if (burn) burn.Setup(r, 2, (3 + lv) * TICRATE - 12);   // over the burning ground for its whole life
			}
			for (int i = 0; i < 9; i++)
			{
				double an = frandom[RSQGNVx](0, 360), hs = frandom[RSQGNVx](8, 17);
				let g = RSQGN_VxChunk(RSQGN_VxBit.Make("RSQGN_VxChunk", p + (0, 0, frandom[RSQGNVx](14, 30)), random[RSQGNVx](2, 4)));
				if (g) g.Setup(2, (cos(an) * hs, sin(an) * hs, frandom[RSQGNVx](8, 15)), 0.9, 1.1, 1.0, 2.2, 80);
			}
			break;
		}
		case RSQGN_Kind.FREEZE:
		{
			if (!Pick("rsqgn_vx_freeze")) break;
			if (onFloor)
			{
				Ring(p, 240, 8, 'RSQGN_K3');
				let cr = RSQGN_VxRing(RSQGN_VxBit.Make("RSQGN_VxRing", p, 1));
				if (cr) cr.Setup(0, 0, 'RSQGN_K3', 1.0, true);
			}
			double a0 = frandom[RSQGNVx](0, 360);
			for (int i = 0; i < 10; i++)
			{
				double an = a0 + i * 36 + frandom[RSQGNVx](-11, 11), d = frandom[RSQGNVx](110, 150);
				let c = RSQGN_VxCrystal(RSQGN_VxBit.Make("RSQGN_VxCrystal", p + (cos(an) * d, sin(an) * d, 0), 3 + i / 2));
				if (c) c.Setup(random[RSQGNVx](0, 2), frandom[RSQGNVx](2.4, 3.2), 27 - i / 2 + (i * 3) % 7);
			}
			for (int i = 0; i < 14; i++)
			{
				double an = frandom[RSQGNVx](0, 360), hs = frandom[RSQGNVx](6, 13) * 1.3;
				let s = RSQGN_VxShard(RSQGN_VxBit.Make("RSQGN_VxShard", p + (0, 0, frandom[RSQGNVx](10, 30)), random[RSQGNVx](1, 4)));
				if (s) s.Setup((cos(an) * hs, sin(an) * hs, frandom[RSQGNVx](5, 11) * 1.2), random[RSQGNVx](16, 22));
			}
			break;
		}
		case RSQGN_Kind.STUN:
		{
			if (!Pick("rsqgn_vx_stun")) break;
			if (onFloor) { Ring(p, 200, 8, 'RSQGN_K4'); Ring(p, 160, 8, 'RSQGN_K4', 10, 0.75); }
			let arcs = RSQGN_VxArcs(RSQGN_VxBit.Make("RSQGN_VxArcs", p));
			if (arcs) arcs.Setup(0xAA50FF, 7, 30, true);
			break;
		}
		case RSQGN_Kind.SMOKE:
		{
			if (!Pick("rsqgn_vx_smoke")) break;
			for (int i = 0; i < 12; i++)
			{
				let f = RSQGN_VxPuff(RSQGN_VxBit.Make("RSQGN_VxPuff", p, random[RSQGNVx](0, 3)));
				if (!f) continue;
				f.c0x = p.x; f.c0y = p.y;
				f.Setup(frandom[RSQGNVx](0, 360), frandom[RSQGNVx](3, 7), frandom[RSQGNVx](4, 18));
			}
			let h = RSQGN_VxBit.Make("RSQGN_VxHiss", (p.x, p.y, fz));
			if (h) h.Go();
			break;
		}
		case RSQGN_Kind.FLASH:
		{
			if (!Pick("rsqgn_vx_flash")) break;
			let s = RSQGN_VxStar(RSQGN_VxBit.Make("RSQGN_VxStar", p + (0, 0, 24)));
			if (s) s.Setup(true);
			let g = RSQGN_VxBit.Make("RSQGN_VxGhost", p + (0, 0, 24), 3);
			if (g) g.Go();
			for (int i = 0; i < 8; i++)
			{
				let r = RSQGN_VxRay(RSQGN_VxBit.Make("RSQGN_VxRay", p + (0, 0, 24), 1 + i % 2));
				if (r) r.Setup(i * 45);
			}
			break;
		}
		case RSQGN_Kind.CHARM:
		{
			if (!Pick("rsqgn_vx_charm")) break;
			if (onFloor) { Ring(p, 180, 14, 'RSQGN_K7'); Ring(p, 140, 14, 'RSQGN_K7', 8, 0.75); }
			for (int i = 0; i < 14; i++)
			{
				let t = RSQGN_VxTwinkle(RSQGN_VxBit.Make("RSQGN_VxTwinkle", p, i / 2));
				if (t) t.Setup((p.x, p.y, fz), i * 360.0 / 14, i);
			}
			break;
		}
		case RSQGN_Kind.INFIGHT:
		{
			if (!Pick("rsqgn_vx_infight")) break;
			if (onFloor) { Ring(p, 220, 6, 'RSQGN_K8'); Ring(p, 220, 6, 'RSQGN_K8', 4, 0.75); }
			let arcs = RSQGN_VxArcs(RSQGN_VxBit.Make("RSQGN_VxArcs", p));
			if (arcs) arcs.Setup(0x3CDC5A, 4, 20, false);
			double yaw = frandom[RSQGNVx](0, 360);
			for (int i = 0; i < 8; i++)
			{
				double x = frandom[RSQGNVx](-90, 90), y = frandom[RSQGNVx](-40, 40);
				Vector3 q = (p.x + x * cos(yaw) - y * sin(yaw), p.y + x * sin(yaw) + y * cos(yaw), fz + frandom[RSQGNVx](40, 90));
				let m = RSQGN_VxMark(RSQGN_VxBit.Make("RSQGN_VxMark", q, 2 + i * 2));
				if (m) m.Setup(frandom[RSQGNVx](1.6, 2.2), 5);
			}
			break;
		}
		}
	}
}
