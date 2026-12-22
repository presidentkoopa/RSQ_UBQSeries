// RSQ Texture Lights: the lamps near a player: what is checked, the dynamic light pool, shooting a lamp out.
// (The light itself is painted: zscript/rstl/sheets.zs.)

extend class RSTL_Handler
{
	clearscope int LightBudget() { return clamp(rstl_lightcount, 0, 64); }

	// The nearest player's distance, squared (flat), to a lamp.
	double Near2(int i)
	{
		double best = 1e18;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			double dx = players[p].mo.pos.x - rX[i], dy = players[p].mo.pos.y - rY[i];
			double d = dx * dx + dy * dy;
			if (d < best) best = d;
		}
		return best;
	}

	// A SEARCH THAT FOUND NOTHING SLEEPS (rebuild 2026-12-22): the four searches for work near a player (the next sheet, the next room
	// picture, the next glow cell, the lamps to look at) went over everything every tic, though once the ground round him
	// is done there is nothing to find until he moves on or something is taken back. giveN goes up whenever something becomes
	// work again; PlayerCells changes when a player steps into another square.
	transient int giveN;
	int PlayerCells(double grid)
	{
		int h = 7;
		for (int p = 0; p < MAXPLAYERS; p++)
			if (playeringame[p] && players[p].mo) h = h * 40503 + (p + 1) * 911 + int(floor(players[p].mo.pos.x / grid)) * 7919 + int(floor(players[p].mo.pos.y / grid)) * 104729;
		return h;
	}

	// the lamps a player could see change: made again when he has moved 64 units, or a lamp was added or went out
	transient Array<int> swNear;
	transient int swCells, swN; transient double swRange;

	// A slice of the lamps a tic: what can change near a player is checked (the wall's texture, a ceiling that moved).
	void Sweep()
	{
		int n = rX.Size();
		if (!n) return;
		double on = rstl_range; on *= on;
		int cells = PlayerCells(64);
		if (cells != swCells || swN != n || swRange != on)
		{
			swCells = cells; swN = n; swRange = on;
			swNear.Clear();
			double far = rstl_range + 92; far *= far;      // (as far as one square's walk reaches past the range)
			for (int i = 0; i < n; i++) if (!(rFlags[i] & (F_DEAD | F_THING)) && Near2(i) <= far) swNear.Push(i);
		}
		// each lamp as often as when all of them were gone over: SWEEP_N of the map's lamps a tic
		int m = swNear.Size();
		int todo = n <= SWEEP_N ? m : min(m, (m * SWEEP_N + n - 1) / n);
		for (int c = 0; c < todo; c++)
		{
			if (sweepAt >= m) sweepAt = 0;
			int i = swNear[sweepAt++];
			int fl = rFlags[i];
			if ((fl & F_DEAD) || (fl & F_THING) || Near2(i) > on) continue;      // (a lamp that is a thing: things.zs keeps it)
			// still the texture it was read from?
			if (fl & F_FLAT)
			{
				Sector s = level.sectors[rSec[i]];
				int which = (fl & F_CEIL) ? Sector.ceiling : Sector.floor;
				if (int(s.GetTexture(which)) != rTex[i]) { Kill(i); continue; }
				double z = which == Sector.ceiling ? s.ceilingplane.ZatPoint((rX[i], rY[i])) : s.floorplane.ZatPoint((rX[i], rY[i]));
				if (abs(z - rZ[i]) > 8 && (fl & F_CEIL)) { rZ[i] = z; StaleLamp(i); }        // a lit ceiling that moved: its pool is worked out again
				else rZ[i] = z;
			}
			else
			{
				int id = rLine[i];
				Line l = level.lines[id >> 3];
				if (int(l.sidedef[(id >> 2) & 1].GetTexture(id & 3)) != rTex[i])
				{
					// a switch was thrown, or a script changed the wall: this line's lamps are read again
					if (redo.Find(id >> 3) == redo.Size()) redo.Push(id >> 3);
					Kill(i); continue;
				}
			}
		}
	}

	void Kill(int i)
	{
		rFlags[i] |= F_DEAD;
		lampSig++;
		StaleLamp(i);
		for (int k = 0; k < lightRec.Size(); k++) if (lightRec[k] == i) { lightRec[k] = -1; if (lights[k]) lights[k].args[3] = 0; }
	}

	// ---- the dynamic lights: a small pool, given to the lamps nearest a player ----
	void GiveLights()
	{
		// Real lights only when the game draws them (alone: this machine's gl_lights; in a net game every machine
		// must make the same actors, so only the mod's own switch decides).
		bool wantLights = rstl_lights && LightBudget() > 0;
		if (wantLights && !multiplayer)
		{
			let cv = RSTL_CvKeep.Find("gl_lights");
			if (cv && !cv.GetBool()) wantLights = false;
		}
		if (!wantLights)
		{
			if (lightsOn) { for (int k = 0; k < lights.Size(); k++) if (lights[k]) lights[k].Destroy(); lights.Clear(); lightRec.Clear(); lightsOn = false; }
			return;
		}
		lightsOn = true;
		int want = LightBudget();
		while (lights.Size() < want) { lights.Push(null); lightRec.Push(-1); }
		// the nearest 'want' live lamps within range: a pass that keeps the best so far (lamps in range are few)
		Array<int> pick; Array<double> pd;
		double range = rstl_range; range *= range;
		int n = rX.Size();
		for (int i = 0; i < n; i++)
		{
			if (rFlags[i] & (F_DEAD | F_YIELD)) continue;
			double d = Near2(i);
			if (d > range) continue;
			int at = pick.Size();
			while (at > 0 && pd[at - 1] > d) at--;
			if (at >= want) continue;
			pick.Insert(at, i); pd.Insert(at, d);
			if (pick.Size() > want) { pick.Pop(); pd.Pop(); }
		}
		// keep the lights that are still wanted where they are; hand the rest to the newcomers
		for (int k = 0; k < want; k++)
		{
			if (lightRec[k] < 0) continue;
			int f = pick.Find(lightRec[k]);
			if (f == pick.Size()) lightRec[k] = -1; else pick[f] = -1;
		}
		int next = 0;
		for (int k = 0; k < want; k++)
		{
			if (lightRec[k] >= 0) { Tune(k); continue; }
			while (next < pick.Size() && pick[next] < 0) next++;
			if (next >= pick.Size()) { if (lights[k]) lights[k].args[3] = 0; continue; }
			lightRec[k] = pick[next++];
			int i = lightRec[k], fl = rFlags[i];
			if (!lights[k]) lights[k] = Actor.Spawn("PointLightAttenuated", (0, 0, 0), NO_REPLACE);
			Vector3 p = (rX[i] + rNx[i] * 7, rY[i] + rNy[i] * 7, rZ[i] + ((fl & F_FLAT) ? ((fl & F_CEIL) ? -8 : 8) : 0));
			lights[k].SetOrigin(p, false);
			lights[k].args[0] = (rCol[i] >> 16) & 255; lights[k].args[1] = (rCol[i] >> 8) & 255; lights[k].args[2] = rCol[i] & 255;
			Tune(k);
		}
	}

	void Tune(int k)
	{
		int i = lightRec[k];
		if (!lights[k] || i < 0) return;
		lights[k].args[3] = int(rReach[i] * clamp(rstl_bright, 0.1, 2.0) * (0.5 + 0.5 * rStr[i]) * Lit(i));
	}

	override void WorldTick()
	{
		if (rstl_nopaint == 3) return;      // TEST
		// A LOADED GAME: the engine calls no map handler's WorldLoaded for one (static handlers only), so what the start of a map
		// asks once is asked here (rebuild lane 2026-12-22: until then nothing of the field was painted after a load)
		if (!fldWorld) FieldAsk();
		if (!rstl_on)
		{
			if (wasOn)
			{
				wasOn = false;
				ReleaseAll(true);
				for (int k = 0; k < lights.Size(); k++) if (lights[k]) lights[k].Destroy();
				lights.Clear(); lightRec.Clear(); lightsOn = false;
			}
			return;
		}
		wasOn = true;
		if (!built) { BuildSlice(); return; }
		int sk = rstl_skip;      // TEST: pieces of the tic left out (a sum of 1 2 4 8 16 32, or 64 for all of them)
		if (sk & 64) return;
		// windows (windows.zs): found after the lamps, given their sheets, and watched for the sky and their doors
		if (rstl_windows && !(sk & 1))
		{
			if (!winStarted || winScan >= 0) WindowSlice();
			else
			{
				for (int c = 0; c < 40 && winSheetsAt < wLine.Size(); c++) WindowSheets(winSheetsAt++);
				if (level.maptime % 35 == 5) WindowCheck();
			}
		}
		else if (winStarted && envKey != -1 && level.maptime % 35 == 5) WindowCheck();   // switched off: the window light goes
		double t0 = rstl_debug ? MSTimeF() : 0;
		if (redo.Size())
		{
			// a line whose texture changed: its dead lamps stay dead rows, the new texture's lamps are added
			int li = redo[redo.Size() - 1]; redo.Pop();
			DoLine(level.lines[li]);
			lampSig++; yieldDirty = true;
		}
		// lamps that have no sheets yet (the map's own at first, a thrown switch's later)
		if (!(sk & 2))
		{
		for (int c = 0; c < PAIR_A_TIC && pairAt < rX.Size(); c++) LampSheets(pairAt++);
		Sweep();
		if (jOn) JobStep();
		if (++lightsAt >= 12) { lightsAt = 0; GiveLights(); }
		}
		// the field keeps the sky's light as geometry and the sheets as colour: on a switch between them every window
		// sheet is worked out again
		int fm = FieldMode() ? 1 : 2;
		if (fm != lastFieldMode)
		{
			giveN++;
			if (lastFieldMode) for (int p = 0; p < pwS.Size(); p++) if (sState[pwS[p]]) Stale(pwS[p]);
			lastFieldMode = fm;
		}
		if (!(sk & 4)) { if (FieldMode()) GiveField(); else if (++sheetsAt >= 6) { sheetsAt = 0; GiveSheets(); } }
		if (!(sk & 8)) { DynTick(); RoomTick(); PlaneGlowTick(); TorchTick(); }      // rooms.zs, glow.zs, torch.zs
		if (!(sk & 16)) { if (!(sk & 128)) DarkTick(); if (!(sk & 256)) FramesTick(); }      // dark.zs, frames.zs
		if (!(sk & 32))
		{
		if (level.maptime % 70 == 23) ThingLamps();      // things.zs
		if (level.maptime == 3 || level.maptime % 70 == 41) PackLightsOff();
		if (level.maptime % 35 == 17) YieldCheck();
		SheetTick();
		}
		if (rstl_debug)
		{
			double dt = MSTimeF() - t0;
			workMs += dt; if (dt > workMax) workMax = dt;
			if (level.maptime % 350 == 349)
			{
				int shown = 0, ready = 0, runs = 0;
				for (int k = 0; k < SMAX; k++) if (tSheet[k]) shown++;
				for (int s = 0; s < sKey.Size(); s++) if (sState[s]) { ready++; runs += sRunCount[s]; }
				Console.Printf("RSTL t%d: %d lamps, %d sheets (%d worked out, %d runs, %d traces), %d shown, %d dynamic lights, %.3f ms a tic (worst %.2f)",
					level.maptime, nLamps, sKey.Size(), ready, runs, traceN, shown, lightsOn ? lights.Size() : 0, workMs / 350, workMax);
				workMs = 0; workMax = 0;
				// the sheets shown now: which, at what alpha, a window's (w) or a lamp's
				String sh = "";
				for (int k = 0; k < SMAX; k++)
					if (tSheet[k] && tAct[k]) sh = sh .. String.Format(" %d%s:%.2f", tSheet[k] - 1, sLamp0[tSheet[k] - 1] < 0 ? "w" : "", tAct[k].alpha);
				let pm = players[consoleplayer].mo;
				if (pm) Console.Printf("RSTL shown at %.0f %.0f:%s", pm.pos.x, pm.pos.y, sh);
			}
		}
	}

	// ---- shooting a lamp out ----
	override void WorldHitscanFired(WorldEvent e)
	{
		if (!rstl_on || !rstl_shoot || !built || !e.Thing) return;
		// A player's shot. With BD22 VR Reloaded's True Bullets (its default) the hitscan is the flying round's, not the
		// player's: the thing is an RSQ_PlayerRound whose target is the player (the ballistics lane's note of
		// 2026-12-19, ask 3: so no lamp could be shot out with True Bullets on).
		bool mine = e.Thing.player != null;
		if (!mine && e.Thing.target && e.Thing.target.player)
		{
			for (class<Object> c = e.Thing.GetClass(); c && !mine; c = c.GetParentClass()) mine = c.GetClassName() == 'RSQ_PlayerRound';
		}
		if (!mine) return;
		ShotAt(e.DamagePosition);
	}

	// A shot landed at p: the lamp within 14 units of it, if any, goes out.
	bool ShotAt(Vector3 p)
	{
		int best = -1; double bd = 14 * 14;
		int n = rX.Size();
		for (int i = 0; i < n; i++)
		{
			if (rFlags[i] & F_DEAD) continue;
			double dx = rX[i] - p.x, dy = rY[i] - p.y, dz = rZ[i] - p.z;
			double d = dx * dx + dy * dy + dz * dz;
			if (d < bd) { bd = d; best = i; }
		}
		if (best < 0) return false;
		Shatter(best);
		return true;
	}

	void Shatter(int i)
	{
		Vector3 p = (rX[i], rY[i], rZ[i]);
		int fl = rFlags[i];
		Vector3 n = (rNx[i], rNy[i], 0);
		if (fl & F_FLAT) n = (0, 0, (fl & F_CEIL) ? -1 : 1);
		Kill(i);
		// the dead lamp: one dark, still mark over it
		let a = Actor.Spawn((fl & F_FLAT) ? "RSTL_DeadFlat" : "RSTL_DeadWall", p + n * 0.4, NO_REPLACE);
		if (a && !(fl & F_FLAT)) a.angle = atan2(n.y, n.x);
		S_StartSoundAt(p, "rstl/break", CHAN_AUTO, 0, 0.9, 1.2);
		// sparks: engine particles, in the lamp's own colour, thrown off the surface and falling
		FSpawnParticleParams pp;
		pp.style = STYLE_Add; pp.flags = SPF_FULLBRIGHT;
		pp.startalpha = 1; pp.fadestep = -1; pp.sizestep = -0.04;
		pp.accel = (0, 0, -0.45); pp.startroll = 0; pp.rollvel = 0; pp.rollacc = 0;
		for (int k = 0; k < 14; k++)
		{
			pp.color1 = (k & 1) ? Color(255, 255, 240, 200) : Color(255, (rCol[i] >> 16) & 255, (rCol[i] >> 8) & 255, rCol[i] & 255);
			pp.pos = p + n * 2;
			pp.vel = n * frandom[RSTL](1.5, 5) + (frandom[RSTL](-2.2, 2.2), frandom[RSTL](-2.2, 2.2), frandom[RSTL](-1, 3));
			pp.lifetime = random[RSTL](14, 30); pp.size = frandom[RSTL](1.5, 3.2);
			level.SpawnParticle(pp);
		}
	}
}

// ---- a lamp that was shot out: one dark, still mark over it ----
class RSTL_Dead : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+NOTELEPORT
		+NOTONAUTOMAP
		RenderStyle "Translucent";
		Alpha 0.92;
		Scale 0.5;
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		RSTD A -1;
		Stop;
	}
}
class RSTL_DeadWall : RSTL_Dead { Default { +WALLSPRITE } }
class RSTL_DeadFlat : RSTL_Dead { Default { +FLATSPRITE } }
