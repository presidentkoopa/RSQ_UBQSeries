// RSQ Droplets: a hit. Everything a wound sheds is decided here, in the tic it is shed.

extend class RSDR_Handler
{
	transient TextureID txDrop, txMist, txPuff;

	// One drop in the air: an engine particle. It is not an actor, runs no script, and ends on the tic the arc ends.
	void Drop(Vector3 p, Vector3 v, double g, int life, int col, double size)
	{
		if (!txDrop.IsValid()) txDrop = TexMan.CheckForTexture("RSDRDROP", TexMan.Type_Any);
		FSpawnParticleParams pp;
		pp.color1 = col; pp.texture = txDrop; pp.style = STYLE_Translucent; pp.flags = 0;
		pp.lifetime = life + 1; pp.size = size; pp.sizestep = 0;
		pp.pos = p; pp.vel = v; pp.accel = (0, 0, -g);
		pp.startalpha = clamp(rsdr_alpha, 0.3, 1.0); pp.fadestep = 0;
		pp.startroll = 0; pp.rollvel = 0; pp.rollacc = 0;
		level.SpawnParticle(pp);
		cParts++;
	}

	void Puff(Vector3 p, int col, bool big)
	{
		FSpawnParticleParams pp;
		pp.color1 = col; pp.style = STYLE_Translucent;
		pp.pos = p; pp.accel = (0, 0, 0);
		pp.startroll = cfrandom[RSDR](0, 360); pp.rollacc = 0;
		if (rsdr_mist)
		{
			if (!txMist.IsValid()) txMist = TexMan.CheckForTexture("RSDRMIST", TexMan.Type_Any);
			pp.texture = txMist; pp.flags = SPF_ROLL;
			pp.lifetime = big ? 26 : 18; pp.size = big ? 14 : 9; pp.sizestep = big ? 1.1 : 0.8;
			pp.vel = (cfrandom[RSDR](-0.2, 0.2), cfrandom[RSDR](-0.2, 0.2), cfrandom[RSDR](-0.1, 0.25));
			pp.startalpha = 0.45; pp.fadestep = -1; pp.rollvel = cfrandom[RSDR](-1.3, 1.3);
			level.SpawnParticle(pp);
			cParts++;
		}
		// the burst at the wound: Droplets' five puff frames, played once by one particle (ANIMDEFS.rsdr)
		if (!txPuff.IsValid()) txPuff = TexMan.CheckForTexture("RSDRPF1", TexMan.Type_Any);
		pp.texture = txPuff; pp.flags = SPF_ROLL | SPF_LOCAL_ANIM;
		pp.lifetime = 10; pp.size = big ? 26 : 17; pp.sizestep = 0;
		pp.vel = (0, 0, 0); pp.startalpha = 0.9; pp.fadestep = 0; pp.rollvel = 0;
		level.SpawnParticle(pp);
		cParts++;
	}

	// The hands of every player, a tic apart: a swing past a wound throws its blood the way the hand went.
	void Hands()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) { hOk[2 * i] = hOk[2 * i + 1] = 0; continue; }
			let mo = players[i].mo;
			if (!mo.OverrideAttackPosDir) { hOk[2 * i] = hOk[2 * i + 1] = 0; continue; }
			for (int h = 0; h < 2; h++)
			{
				Vector3 c = h ? mo.OffhandPos : mo.AttackPos;
				int j = 2 * i + h;
				if (hOk[j]) { hvx[j] = c.x - hx[j] - mo.vel.x; hvy[j] = c.y - hy[j] - mo.vel.y; hvz[j] = c.z - hz[j] - mo.vel.z; }
				else hvx[j] = hvy[j] = hvz[j] = 0;
				hx[j] = c.x; hy[j] = c.y; hz[j] = c.z;
				if (hOk[j] < 2) hOk[j]++;
			}
		}
	}

	// (an 'out Vector3' of a local does not run on this VM: "REGT_ADDROF not implemented for vectors")
	Vector3 swDir;
	bool Swing(Vector3 p)
	{
		double best = 2.5 * 2.5;        // units a tic: about 2.6 metres a second
		bool got = false;
		for (int j = 0; j < 16; j++)
		{
			if (hOk[j] < 2) continue;
			double dx = hx[j] - p.x, dy = hy[j] - p.y, dz = hz[j] - p.z;
			if (dx * dx + dy * dy + dz * dz > 72 * 72) continue;
			double sp = hvx[j] * hvx[j] + hvy[j] * hvy[j] + hvz[j] * hvz[j];
			if (sp > best) { best = sp; swDir = (hvx[j], hvy[j], hvz[j]); got = true; }
		}
		return got;
	}

	// lv: 0 a graze, 1 a hit, 2 a heavy hit (the engine picks it from the damage)
	void EmitHit(Actor b, int lv, int fixed)
	{
		// The engine faces the blood ALONG the shot (rig, 2026-12-17: a monster due north of the shooter bled with angle
		// 90), so the shooter is behind it. Until then Droplets read it the other way round and threw its main drops back
		// at the shooter; they now leave by the far side of the body, as they should, and reach the wall behind.
		Emit(b.target, b, b.pos, b.angle + 180, lv, BloodCol(b.target, fixed), false);
	}

	// ANOTHER MOD'S BLOOD (owner 2026-12-17: "yes and yes"; With Other Blood, rsdr_others). Brutal Doom 22 has its own
	// blood: its sprays, floor spots, pools, footprints, ceiling spots and drips (RSQ Optimization runs them cheaply).
	// What it lacks is blood that stays on the walls (its wall splats are engine decals, 20 at most, gone fast), blood
	// running down them, wounded monsters' trails and the VR swing. So a hurt monster whose blood is not ours sheds
	// only those: its drops are traced as ours are, and only the ones that land on a wall leave a mark; nothing is drawn
	// in the air (its own spray is), and nothing lands on a floor or a ceiling (its own blood does), unless a hand swung
	// through the wound (the swing is Droplets' own, whole). The wound's place and the shot's line are not known here
	// (the engine's blood actor is the other mod's): the wound is on the victim's side toward whoever hurt it.
	void OtherHit(Actor victim, Actor inf, Actor src, int damage)
	{
		Actor from = inf && inf != victim ? inf : src;
		double face = from && from != victim ? victim.AngleTo(from) : victim.angle;
		Vector3 pos = victim.pos + (Actor.AngleToVector(face, victim.radius * 0.6), victim.height * 0.6);
		int lv = damage > 12 ? 2 : damage >= 9 ? 1 : 0;     // as the engine picks its blood's state (p_mobj.cpp P_SpawnBlood)
		cOther++;
		Emit(victim, victim, pos, face, lv, BloodCol(victim, 0), true);
	}

	// tr: the actor the traces start from (any actor: the traces use absolute positions); face: the angle toward the
	// shooter (the blood flies away from it); other: another mod's blood (see OtherHit).
	void Emit(Actor victim, Actor tr, Vector3 pos, double face, int lv, int col, bool other)
	{
		double g = Grav(), force = clamp(rsdr_force, 0.25, 3.0);
		int amt = clamp(rsdr_amount, 0, 2);
		cHits++;

		bool swing = rsdr_swing && Swing(pos);
		Vector3 sw = swDir;
		double swSpeed = swing ? min(sw.Length() * 1.6, 15.0) : 0;
		if (swing) { sw = sw.Unit(); cSwing++; }
		bool wallsOnly = other && !swing;

		// how far the consoleplayer's eye is: far hits spend less on what only this machine draws
		double far = 0;
		let cam = players[consoleplayer].camera;
		if (cam) far = (cam.pos.xy - pos.xy).Length();
		bool thin = far > 1400;

		static const int leadN[] = { 1, 1, 2,  1, 2, 3,  2, 3, 4 };
		int leads = leadN[lv * 3 + amt];
		int extras = thin ? 0 : 1 + amt;
		double away = face + 180;                   // the shot's own direction: out of the far side of the body
		Vector3 vv = victim ? victim.vel * 0.5 : (0, 0, 0);
		int landSound = 0;

		for (int i = 0; i < leads; i++)
		{
			Vector3 v;
			if (swing)
			{
				double a = atan2(sw.y, sw.x) + frandom[RSDR](-22, 22);
				double up = asin(clamp(sw.z, -1, 1)) + frandom[RSDR](0, 30);
				double s = swSpeed * frandom[RSDR](0.6, 1.0);
				v = (cos(a) * cos(up) * s, sin(a) * cos(up) * s, sin(up) * s);
			}
			else
			{
				bool back = (i == 1);                   // the second drop comes back at the shooter and falls short
				double a = (back ? face : away) + frandom[RSDR](-38, 38);
				double up = frandom[RSDR](-8, 52);
				double s = (back ? frandom[RSDR](2.5, 6) : frandom[RSDR](5, 11.5)) * force;
				v = (cos(a) * cos(up) * s, sin(a) * cos(up) * s, sin(up) * s);
			}
			v += vv;
			Fly(tr, pos, v, g);
			int t = hitT, due = level.maptime + t;
			int roll = random[RSDR](0, 99) + lv * 12;
			int shape = roll < 56 ? RSDR_Stamps.SPECK + random[RSDR](0, RSDR_Stamps.SPECK_N - 1)
				: roll < 92 ? RSDR_Stamps.SPOT7 + random[RSDR](0, RSDR_Stamps.SPOT7_N - 1)
				: roll < 112 ? RSDR_Stamps.SPOT10 + random[RSDR](0, RSDR_Stamps.SPOT10_N - 1)
				: RSDR_Stamps.SPOT13 + random[RSDR](0, RSDR_Stamps.SPOT13_N - 1);
			bool marked = false;
			if (hitKind == K_FLOOR && !wallsOnly) marked = MarkFlat(hitSec, hitPos, false, shape, random[RSDR](0, 7), col, due);
			else if (hitKind == K_CEIL && !wallsOnly)
			{
				marked = MarkFlat(hitSec, hitPos, true, shape, random[RSDR](0, 7), col, due);
				if (marked && rsdr_drips && roll >= 56) Later(EV_DRIP, due + random[RSDR](20, 60), hitPos, col, random[RSDR](2, 5), null);
			}
			else if (hitKind == K_WALL)
			{
				// a big drop splashes on a wall: one of Stiegi's wall splats (Nice Blood On The Walls HQ), not a floor spot
				if (roll >= 92) shape = RSDR_Stamps.WSPLAT + random[RSDR](0, RSDR_Stamps.WSPLAT_N - 1);
				marked = MarkWall(hitLine, hitSide, hitPos, shape, col, due, rsdr_runs && roll >= 56 && random[RSDR](0, 2));
			}
			if (marked && !landSound) { landSound = 1; Later(EV_SOUND, due, hitPos, 0, 30 + lv * 20, null); }

			// what this machine sees of it (another mod's own spray is in the air already)
			if (wallsOnly || (thin && i > 0)) continue;
			double size = shape >= RSDR_Stamps.SPOT10 ? 5.0 : shape >= RSDR_Stamps.SPOT7 ? 4.0 : 3.0;
			Drop(pos, v, g, t, col, size);
			for (int x = 0; x < extras; x++)
			{
				Vector3 ev = v * cfrandom[RSDR](0.55, 1.05) + (cfrandom[RSDR](-1.2, 1.2), cfrandom[RSDR](-1.2, 1.2), cfrandom[RSDR](-0.6, 1.4));
				// an extra drop leaves no mark and is not traced: it lives as long as its lead, a little less or more
				Drop(pos, ev, g, clamp(t + int(cfrandom[RSDR](-3, 2)), 3, MAXFLY), col, cfrandom[RSDR](2.0, 3.4));
			}
		}

		// a heavy hit throws a big splat onto the wall behind the victim, if one is close (Stiegi's wall splats)
		if (lv == 2 && !swing) WallBehind(tr, pos, away, col);
		if (other) return;
		// a heavy hit on something standing leaves Droplets' splat on the floor under it
		if (lv == 2 && victim && victim.pos.z - victim.floorz < 24)
		{
			Vector3 fp = (victim.pos.xy + Actor.AngleToVector(away, frandom[RSDR](4, 18)), victim.floorz);
			MarkFlat(victim.CurSector, fp, false, RSDR_Stamps.SPLAT + random[RSDR](0, RSDR_Stamps.SPLAT_N - 1), random[RSDR](0, 7), col, level.maptime + 10);
		}
		if (far < 1800) Puff(pos, col, lv == 2);
	}

	// One trace out of the far side of the body, a little downward, 128 units: a wall there takes a big splat (and,
	// often, a run under it). This is what the engine's wall decal does, but it stays.
	void WallBehind(Actor tr, Vector3 pos, double away, int col)
	{
		FLineTraceData d;
		cTraces++;
		if (!tr.LineTrace(away + frandom[RSDR](-14, 14), 128, frandom[RSDR](-4, 16), TRF_THRUACTORS | TRF_ABSPOSITION, pos.z, pos.x, pos.y, d)) return;
		if (d.HitType != TRACE_HitWall || !d.HitLine || d.HitTexture == skyflatnum) return;
		int due = level.maptime + 1 + int(d.Distance / 14);
		if (MarkWall(d.HitLine, d.LineSide, d.HitLocation, RSDR_Stamps.WSPLATB + random[RSDR](0, RSDR_Stamps.WSPLATB_N - 1), col, due, rsdr_runs && random[RSDR](0, 1)))
			cBehind++;
	}

	// Boot prints: a player who walks through blood leaves ten prints, each fainter. Checked every eighth tic.
	void Boots()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let mo = players[i].mo;
			if (mo.pos.z - mo.floorz > 1 || mo.health <= 0) continue;
			double dx = mo.pos.x - stepX[i], dy = mo.pos.y - stepY[i];
			if (dx * dx + dy * dy < 26 * 26) continue;
			double head = atan2(dy, dx);
			stepX[i] = mo.pos.x; stepY[i] = mo.pos.y;
			int c = InBlood(mo.pos);
			if (c) { stepN[i] = 10; stepCol[i] = c; continue; }
			if (stepN[i] <= 0) continue;
			bool left = stepN[i] & 1;
			int idx = (16 - int(round(head / 22.5))) & 15;        // canvas +y is south: the heading turns the other way
			Vector2 side = Actor.AngleToVector(head + (left ? 90 : -90), 6);
			double f = 0.35 + 0.065 * stepN[i];
			int sc = stepCol[i];
			int col = 0xFF000000 | (int(((sc >> 16) & 255) * f) << 16) | (int(((sc >> 8) & 255) * f) << 8) | int((sc & 255) * f);
			MarkFlat(mo.CurSector, (mo.pos.xy + side, mo.floorz), false, (left ? RSDR_Stamps.FOOTL : RSDR_Stamps.FOOTR) + idx, 0, BloodCol(null, col), level.maptime + 1);
			stepN[i]--; cPrints++;
		}
	}

	int InBlood(Vector3 p)
	{
		int n = Budget();
		for (int k = 0; k < n; k++)
		{
			if (!tAct[k] || tKind[k] != K_FLOOR || abs(tAct[k].pos.z - p.z) > 0.6) continue;
			double cx = p.x - tOx[k], cy = tOy[k] - p.y;
			if (cx < 0 || cy < 0 || cx >= TSIZE || cy >= TSIZE) continue;
			if (tOcc[k * 16 + (int(cy) >> 5)] & (1 << (int(cx) >> 5))) return tCol[k];
		}
		return 0;
	}
}

// ---- the blood the engine spawns: one actor for one tic, which sheds everything and is gone ----
class RSDR_Blood : Actor
{
	int fixedCol;
	property FixedColor: fixedCol;

	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+THRUACTORS
		+PUFFGETSOWNER      // the engine gives it the bleeder as its target
		+NOINTERACTION
		RenderStyle "None";
	}

	void Shed(int lv)
	{
		let h = RSDR_Handler.Get();
		if (!h) return;
		if (!rsdr_debug) { h.EmitHit(self, lv, fixedCol); return; }
		double t0 = MSTimeF();
		h.EmitHit(self, lv, fixedCol);
		h.msEmit += MSTimeF() - t0;
	}

	// The engine starts the blood one or two states on for a lighter hit (p_mobj.cpp P_SpawnBlood).
	States
	{
	Spawn:
		TNT1 A 0 NoDelay { Shed(2); }
		Stop;
		TNT1 A 0 { Shed(1); }
		Stop;
		TNT1 A 0 { Shed(0); }
		Stop;
	}
}

class RSDR_Splatter : RSDR_Blood
{
	States
	{
	Spawn:
		TNT1 A 0 NoDelay { Shed(1); }
		Stop;
	}
}

class RSDR_BloodBlue : RSDR_Blood   { Default { RSDR_Blood.FixedColor 0x0000CC; } }
class RSDR_BloodGreen : RSDR_Blood  { Default { RSDR_Blood.FixedColor 0x00C700; } }
class RSDR_BloodYellow : RSDR_Blood { Default { RSDR_Blood.FixedColor 0xCCCC00; } }
class RSDR_BloodOrange : RSDR_Blood { Default { RSDR_Blood.FixedColor 0xCC6600; } }
class RSDR_BloodBlack : RSDR_Blood  { Default { RSDR_Blood.FixedColor 0x282018; } }

// ---- a tile: the one flat model that shows all the blood on a stretch of floor, ceiling or wall ----
class RSDR_Tile : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+THRUACTORS
		RenderRadius 364;       // drawn whenever any sector its 512 units reach is in view, not only its own
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		RSDT A -1;
		Stop;
	Second:
		RSDU A -1;
		Stop;
	}
}
class RSDR_TileF : RSDR_Tile { Default { +MOVEWITHSECTOR } }
class RSDR_TileC : RSDR_Tile {}
class RSDR_TileW : RSDR_Tile {}
