// RSQ Texture Lights FIELD: THE AIR AND WHAT STANDS IN IT (owner 2026-12-19 01:17: "start on 1 and 2").
//
// 1. THINGS CAST SHADOWS. The walls throw shadows (glow.zs's height pictures, field.glsl RF_Shadow); a monster, a
//    barrel, a pillar and a player did not. Each is told to the shader as an upright cylinder (where, how wide, how
//    tall): the 8 nearest the eye, RSTLHDR rows 250 to 252, columns 16 to 23 (field.zs paints them). RF_ThingShade
//    cuts every light RF_Shadow is asked about: the flashlight, flares, a shot's flash, a blast, lightning.
//    A light's own carrier casts none on it (the shader skips a cylinder the light stands in).
//
// 2. THE AIR REMEMBERS THE FIGHT. A shot and a blast leave smoke where they happened: up to 6 clouds, each a ball
//    that grows, rises, thins over about half a minute, and takes in new smoke made inside it. No sprites: the
//    surfaces behind a cloud (and the things: field_thing.fp) fog themselves by how much of the eye's line to them
//    runs through it, and the cloud is lit by the flashlight, the flares and the flashes where that line is deepest
//    in it (torch.glsl RF_Smoke, RT_Air): a beam shows in the smoke. RSTLHDR rows 250 to 253, columns 32 to 37.
extend class RSTL_Handler
{
	const TB_MAX = 48;
	transient Array<double> tbX, tbY, tbZ, tbR, tbH;

	static bool CastsShadow(Actor a)
	{
		if (!a || a.bMissile || a.bNoBlockmap || a.bInvisible || a.alpha < 0.3 || a.radius < 6 || a.height < 12) return false;
		if (a.player) return a.health > 0;
		if (a.bIsMonster) return a.health > 0 && !a.bDormant;
		if (a.bSolid && a.bShootable) return a.health > 0;          // a barrel
		return a.bSolid && a.height >= 24;                          // a pillar, a tree, a lamp post
	}

	void BlockersTick()
	{
		if (level.maptime & 1) return;
		tbX.Clear(); tbY.Clear(); tbZ.Clear(); tbR.Clear(); tbH.Clear();
		if (!rstl_thingshadow || rstl_shadow <= 0 || !FieldMode()) return;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			let it = BlockThingsIterator.Create(players[p].mo, 900);
			while (it.Next() && tbX.Size() < TB_MAX)
			{
				Actor a = it.thing;
				if (!CastsShadow(a)) continue;
				bool have = false;
				for (int j = 0; j < tbX.Size() && !have; j++) have = tbX[j] == a.pos.x && tbY[j] == a.pos.y && tbZ[j] == a.pos.z;
				if (have) continue;
				// a sprite is narrower than the box it bumps with
				tbX.Push(a.pos.x); tbY.Push(a.pos.y); tbZ.Push(a.pos.z); tbR.Push(clamp(a.radius * 0.72, 7, 44)); tbH.Push(min(a.height, 400.0));
			}
		}
	}

	const SM_MAX = 6;
	Array<double> smX, smY, smZ, smR, smD;      // where, how wide, how thick (0 to 1)
	Array<int> smC;                             // its color

	// top: how thick this kind of smoke can make a cloud (a gun's own smoke stays thin enough to shoot through)
	void SmokeAdd(Vector3 at, double amt, double rad, int col, double top = 1.0)
	{
		if (rstl_smoke <= 0 || !FieldMode()) return;
		int best = -1;
		double bd = 1e9;
		for (int i = 0; i < smX.Size(); i++)
		{
			double d = (at - (smX[i], smY[i], smZ[i])).Length();
			if (d < smR[i] * 0.8 + 56 && d < bd) { bd = d; best = i; }
		}
		if (best >= 0)
		{
			// the cloud it was made in takes it: thicker, a little wider, and it leans toward the new smoke
			double w = 0.5 * amt / (smD[best] + amt);
			smX[best] += (at.x - smX[best]) * w; smY[best] += (at.y - smY[best]) * w; smZ[best] += (at.z - smZ[best]) * w;
			smD[best] = max(smD[best], min(top, smD[best] + amt));
			smR[best] = min(260.0, max(smR[best], rad) + rad * 0.06);
			if (amt > 0.2) smC[best] = col;
			return;
		}
		if (smX.Size() >= SM_MAX)
		{
			int thin = 0;
			for (int i = 1; i < smX.Size(); i++) if (smD[i] < smD[thin]) thin = i;
			if (smD[thin] > amt * 3) return;        // every cloud here is far thicker than this wisp
			smX.Delete(thin); smY.Delete(thin); smZ.Delete(thin); smR.Delete(thin); smD.Delete(thin); smC.Delete(thin);
		}
		smX.Push(at.x); smY.Push(at.y); smZ.Push(at.z); smR.Push(rad); smD.Push(min(top, amt)); smC.Push(col);
	}

	void SmokeTick()
	{
		// TEST (the rig's frames are seconds apart): rstl_smoketest 1 keeps a thick cloud 170 units in front of player 1
		if (rstl_smoketest > 0 && playeringame[0] && players[0].mo && (smX.Size() == 0 || smD[0] < 0.8))
		{
			let mo = players[0].mo;
			double ta = mo.angle - 90 * (rstl_smoketest - 1);      // 2: to the right of where the player faces
			if (rstl_smoketest == 1) SmokeAdd(mo.pos + (cos(ta) * 170, sin(ta) * 170, 36), 0.1, 110, 0xA8A39C);
			else SmokeAdd(mo.pos + (cos(ta) * 90, sin(ta) * 90, 48), 0.1, 170, 0xA8A39C);      // a bigger one, nearer: the eye stands in its edge
		}
		for (int i = smX.Size() - 1; i >= 0; i--)
		{
			smD[i] *= 0.9983;                       // half gone in about twelve seconds, a wisp for half a minute
			smR[i] = min(260.0, smR[i] + 0.1);
			Sector s = level.PointInSector((smX[i], smY[i]));
			smZ[i] = min(smZ[i] + 0.07, max(s.floorplane.ZatPoint((smX[i], smY[i])) + 24, s.ceilingplane.ZatPoint((smX[i], smY[i])) - 28));
			if (smD[i] < 0.02) { smX.Delete(i); smY.Delete(i); smZ.Delete(i); smR.Delete(i); smD.Delete(i); smC.Delete(i); }
		}
		MarksTest();
		// TEST: rstl_skytest 2 holds the last lightning strike's light (it lasts a quarter of a second)
		if (rstl_skytest == 2 && skStrikeAt > 0 && level.maptime % 3 == 0)
			AddGlow(GV_FLASH, (skStrikeXY.x, skStrikeXY.y, skStrikeZ + 160), 1000, 0xC8D8FF, 9);
	}

	// RSQ BALLISTICS, by name (no mod requires another)
	static clearscope bool HasBallistics()
	{
		Name n = 'RSQBL_Handler';      // (by a string at run time: a class named outright must exist when this is compiled)
		class<Object> c = n;
		return c != null;
	}

	// TEST (rstl_markstest 1): 40 places on the surfaces player 1 is looking at, for test marks (field.zs paints them)
	transient Array<double> tmX, tmY, tmZ;
	void MarksTest()
	{
		if (rstl_markstest != 1 || tmX.Size() > 0 || !playeringame[0] || !players[0].mo) return;
		// (from what player 1 is looking THROUGH: on the rig that is a camera, not the pawn)
		Actor mo = players[0].camera ? players[0].camera : Actor(players[0].mo);
		FLineTraceData d;
		for (int k = 0; k < 40; k++)
		{
			double a = mo.angle + (k % 8 - 3.5) * 5.0, p = mo.pitch + (k / 8 - 2) * 6.0;
			if (!mo.LineTrace(a, 700, p, TRF_THRUACTORS | TRF_ABSOFFSET, mo.player ? mo.player.viewz - mo.pos.z : 0.0, 0, 0, d)) continue;
			// (the place a hit is told at lies on the surface; a hair toward the shooter keeps it this side of it)
			Vector3 at = d.HitLocation - d.HitDir * 0.5;
			tmX.Push(at.x); tmY.Push(at.y); tmZ.Push(at.z);
		}
		if (tmX.Size()) Console.Printf("RSTL marks test: %d places, the first at %d %d %d, the eye at %d %d %d", tmX.Size(), tmX[0], tmY[0], tmZ[0], mo.pos.x, mo.pos.y, mo.pos.z);
	}

	// LIGHT SHAFTS (owner 2026-12-19 03:51: "2 sounds cool"). Where the sun shines in at a window, smoke in the room
	// shows its beam. The first try read the sun's patches off the floor and was wrong twice (a low sun's beam was
	// looked for a room away, through walls; and 16-unit floor texels made the beam a heap of blocks: seen on the rig).
	// So the beam is built from THE WINDOW ITSELF: every opening to the open sky is known (windows.zs), a beam is the
	// box the sun's rays draw through its four edges, and the smoke's shader cuts the eye's line by that box exactly
	// (torch.glsl RT_Shaft). Here, nine times a second: for each opening, does the sun stand outside it, and how much of it
	// do its rays reach from the sky (six rays; a courtyard's wall can stand in the way of a low sun).
	// EACH OPENING'S ANSWER IS KEPT (rebuild 2026-12-22; blueprint step 4). Until then all of them were asked again nine times a
	// second, 6 rays each, up to 576 rays in one tic with nothing moved. An answer is asked again when the sun has moved a degree
	// since they were asked, when its own opening has moved (a door on its way: nine times a second, as before), and, for
	// whatever else may have moved in the sun's way (a lift in the yard), one opening in turn each time.
	Array<double> shS, shBot, shTop, shFz;
	double shYaw, shPitch;
	transient int shOn;                              // how many of them a beam comes through now (the painter sleeps at 0)
	transient Array<double> skS, skBot, skTop;       // kept: how much of it the sun reaches (-1: not asked), its bottom and top then
	transient double skYaw, skPitch;                 // the sun they were asked for
	transient int skNext, skRays;                    // the turn; rays sent (the log)

	void ShaftsTick()
	{
		if (level.maptime % 4 != 3) return;      // nine times a second: a beam grows with the door that lets it in
		int n = wAx.Size();
		if (shS.Size() != n) { shS.Resize(n); shBot.Resize(n); shTop.Resize(n); shFz.Resize(n); }
		for (int w = 0; w < n; w++) shS[w] = 0;
		shOn = 0;
		if (!rstl_shafts || !FieldMode() || n == 0) return;
		if (rstl_dust <= 0 && (!rstl_smoke || smX.Size() == 0)) return;      // nothing in the air to show a beam
		let e = Env();
		if (!e || e.GetInt("sun.strength") < 50 || e.GetInt("day.time") == 3) return;
		shYaw = e.GetInt("sun.yaw") / 10.0; shPitch = max(8.0, e.GetInt("sun.pitch") / 10.0);
		Vector3 sd = (cos(shYaw) * cos(shPitch), sin(shYaw) * cos(shPitch), sin(shPitch));
		if (!tracer) tracer = new("LineTracer");
		int m = min(n, 96);
		if (skS.Size() != m) { skS.Resize(m); skBot.Resize(m); skTop.Resize(m); skYaw = 1e9; }
		if (abs(shPitch - skPitch) >= 1 || skYaw > 1e8 || Actor.absangle(shYaw, skYaw) >= 1)
		{
			skYaw = shYaw; skPitch = shPitch;
			for (int w = 0; w < m; w++) skS[w] = -1;
		}
		skNext = (skNext + 1) % m; skS[skNext] = -1;
		skRays = 0;
		for (int w = 0; w < m; w++)
		{
			if (sd.x * wNx[w] + sd.y * wNy[w] > -0.06) { skS[w] = -1; continue; }      // the sun is on the room's side of this wall
			double bot, top;
			if (Opening(w, bot, top) < 4) { skS[w] = -1; continue; }      // as it stands now: a door half up lets half a beam in, a shut one none
			if (skS[w] < 0 || skBot[w] != bot || skTop[w] != top) { skS[w] = ShaftSun(w, bot, top, sd); skBot[w] = bot; skTop[w] = top; }
			if (skS[w] <= 0) continue;
			shOn++;
			shS[w] = skS[w]; shBot[w] = bot; shTop[w] = top;
			Vector2 c = ((wAx[w] + wBx[w]) / 2 + wNx[w] * 12, (wAy[w] + wBy[w]) / 2 + wNy[w] * 12);
			shFz[w] = level.PointInSector(c).floorplane.ZatPoint(c);
		}
		if (rstl_debug) Console.Printf("RSTL shaft t%d: %d windows, sun %d (yaw %.0f pitch %.0f), %d rays", level.maptime, n, e.GetInt("sun.strength"), shYaw, shPitch, skRays);
	}

	// how much of an opening the sun reaches from outside, 0 to 1: six rays from just outside it
	double ShaftSun(int w, double bot, double top, Vector3 sd)
	{
		int ok = 0;
		for (int k = 0; k < 6; k++)
		{
			double t = 0.2 + 0.3 * (k % 3), hz = bot + (top - bot) * (k < 3 ? 0.3 : 0.75);
			Vector3 from = (wAx[w] + (wBx[w] - wAx[w]) * t - wNx[w] * 5, wAy[w] + (wBy[w] - wAy[w]) * t - wNy[w] * 5, hz);
			bool hit = tracer.Trace(from, level.PointInSector(from.xy), sd, 2048, TRACE_HitSky, 0, true);
			skRays++;
			int ht = tracer.Results.HitType;
			Sector hsec = tracer.Results.HitSector;
			if (ht == TRACE_HasHitSky || (!hit && ht == TRACE_HitNone)) ok++;
			else if ((ht == TRACE_HitWall || ht == TRACE_HitFloor) && hsec && hsec.GetTexture(Sector.ceiling) == skyflatnum && tracer.Results.Distance > 96) ok++;      // a yard's far wall stands for the horizon (as the sun's patches take it)
		}
		return ok / 6.0;
	}
}
