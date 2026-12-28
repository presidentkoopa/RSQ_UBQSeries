// RSQ Texture Lights: THE ENGINE'S LIGHT GRID (RS_Engine, 2026-12-28). RS_Engine holds standing light in a grid of its own
// that every wall, floor, sprite and model of any mod reads (its wadsrc/static/zscript/lightfield.zs). Where it answers, the
// lamps are handed to it, and the sheets give the shaders no lamp light of their own (FloorTerms, sheets.zs). On
// QuestZDoom 17.3 nobody answers, and all is as before: one pack for both.
// Everything else of the field (sky, rooms, neon, pools, moving lights, darkness) stays here.

extend class RSTL_Handler
{
	const ENG_A_TIC = 64;           // lamps looked at a tic, after the first go round
	transient bool engAsked;
	transient Service eng;
	transient Array<int> engSig;    // what the engine was last told of each lamp; 0: it has none
	transient int engAt;
	transient int engMoves;         // 1: the engine takes the lights that move, too; 2: it does not

	// THE NEON. RS_Engine draws the lines, the rooms' glow and the light they give itself, from the map's own edges and the rooms' glow
	// colours (its edgeglow.zs), on every texture. These are Neon's sliders, told when they change; what a room does to its
	// neon (a flash, the heartbeat, DOWN, a tier, the power) is in the shaders (RF_EngineNeon).
	ui transient bool engNeonAsked;
	ui transient Service engNeon;
	ui transient double engP[12];
	ui void EngineNeonTick(double beat)
	{
		if (!engNeonAsked)
		{
			engNeonAsked = true;
			let it = ServiceIterator.Find("EdgeGlowService");
			engNeon = it.Next();
			if (engNeon && !engNeon.GetIntUI("available")) engNeon = null;
			for (int i = 0; i < 12; i++) engP[i] = -1;
		}
		if (!engNeon) return;
		// SOFTER (2026-12-28): the engine draws a line on every texture, both sides of every step and up every corner, so the same slider
		// gave some twice the light of the old neon in all 35 looks. These bring it back; Neon Brightness at 2 is still above what it was.
		double v[12];
		v[0] = rsqne_neon ? clamp(rstl_neon, 0.0, 2.0) * 0.7 : 0; v[1] = clamp(rstl_lineglow, 0.0, 2.0) * clamp(rstl_gdband, 0.0, 1.0) * 0.7;
		v[2] = rstl_gdcorner * 0.75; v[3] = rstl_gdledge * 0.75; v[4] = rstl_gdflat; v[5] = rstl_gdband;
		v[6] = rstl_gdfloor ? rstl_gdplanes * clamp(rstl_gdband, 0.0, 1.0) * 0.7 : 0; v[7] = rstl_blend; v[8] = rstl_neonpulse; v[9] = rstl_neonstatic; v[10] = beat;
		v[11] = rstl_on && FieldMode() ? 1 : 0;
		for (int i = 0; i < 11; i++) if (v[i] != engP[i]) { engP[i] = v[i]; engNeon.GetIntUI("param", "", i, v[i]); }
		if (v[11] != engP[11]) { engP[11] = v[11]; engNeon.GetIntUI("set", "", int(v[11])); }
	}

	bool EngineLight()
	{
		if (!engAsked)
		{
			engAsked = true;
			let it = ServiceIterator.Find("LightFieldService");
			eng = it.Next();
			if (eng && !eng.GetInt("available")) eng = null;
		}
		return eng != null;
	}

	void EngineOff()
	{
		if (!eng) return;
		eng.GetInt("clear", "", 0, 0, null, 'RSTL');
		engSig.Clear();
	}

	// THE LIGHTS THAT MOVE: rockets, blasts, shots, flares, flashlights. The engine shows 64 of them, with shadows, on every
	// surface. The numbers of field.zs and torch.zs are painted all the same: the smoke in the air reads them. The field's
	// shaders ask the engine for the sum (RF_Dyn, field.glsl), so the relief, the wet floors and the shine know all 64.
	bool EngineMoving()
	{
		if (!engMoves) engMoves = EngineLight() && eng.GetInt("moving") ? 1 : 2;
		return engMoves == 1;
	}

	// WHOSE BLASTS. RS_Engine lights every mod's explosions itself. While these here are lit by us (events.zs Boom: white-hot, a ring, smoke),
	// it is told so and leaves its flash out; its bent air and rumble stay. It forgets at a map's end, and so does this.
	transient Service engBlast;
	transient int engBlastAsked, engBlastSaid;      // said: 1 yes, 2 no
	void EngineBlastTick()
	{
		if (!engBlastAsked)
		{
			engBlastAsked = 1;
			let it = ServiceIterator.Find("BlastService");
			engBlast = it.Next();
		}
		if (!engBlast) return;
		int say = rstl_on && built && rstl_dyn > 0 && rstl_dynblast && FieldMode() && EngineMoving() ? 1 : 2;
		if (say == engBlastSaid) return;
		engBlastSaid = say;
		engBlast.GetInt("lit", "", say == 1 ? 1 : 0, 0, null, 'RSTL');
	}

	static int EngCol(int col, double strength) { return (col & 0xFFFFFF) | (clamp(int(strength * 32 + 0.5), 0, 255) << 24); }

	void EngFlash(int id, Vector3 p, double reach, int col, double strength, int tics)
	{
		eng.GetInt("light", String.Format("%.1f %.1f %.1f %.0f %.2f %d 1", p.x, p.y, p.z, reach, strength, tics), col & 0xFFFFFF, id, null, 'RSTL');
	}

	void EngineMoveTick()
	{
		if (!EngineMoving() || !FieldMode()) return;
		if (rstl_dyn > 0) for (int k = 0; k < mAct.Size(); k++)
		{
			Actor a = mAct[k];
			if (!a || k >= mLit.Size() || !mLit[k] || (!mBoom[k] && !DynGlows(a))) continue;
			double r = 190 + a.radius * 8, i = 1.8;
			if (mBoom[k] > 0) { r *= 2.4; i *= max(0.0, 1.0 - mBoom[k] / 12.0) * 1.5; }
			if (i > 0.01) eng.GetInt("follow", "", EngCol(DynColor(a), i), r, a, 'RSTL');
		}
		if (!rstl_torch) return;
		for (int k = 0; k < tqfAct.Size(); k++)
		{
			Actor a = tqfAct[k];
			if (!a || tqfNowReach[k] < 4 || tqfNowStr[k] < 0.004) continue;
			// (it wavers as a flame does, each on its own count)
			double t = level.maptime / 35.0 * 57.3, ph = tqfSeed[k] * 21.2;
			double s = tqfNowStr[k] * clamp(rstl_flarelight, 0.0, 2.0) * 1.25 * (1.0 + 0.05 * sin(t * 11.0 + ph) * sin(t * 4.3 + ph * 1.7) + 0.03 * sin(t * 27.0 + ph * 2.3));
			int col = (int(clamp(tqfNowR[k], 0, 255)) << 16) | (int(clamp(tqfNowG[k], 0, 255)) << 8) | int(clamp(tqfNowB[k], 0, 255));
			if (tqfLed[k]) eng.GetInt("light", String.Format("%.2f %.2f %.2f %.0f %.3f 1 0 %.3f %.3f %.3f", a.pos.x, a.pos.y, a.pos.z + tqfZ[k] + 6, tqfNowReach[k], s, tqfMx[k], tqfMy[k], tqfMz[k]), col, 300 + k, null, 'RSTL');
			else eng.GetInt("follow", String.Format("%.1f", tqfZ[k] + 6), EngCol(col, s), tqfNowReach[k], a, 'RSTL');
		}
		for (int i = 0; i < TQ_BEAMS; i++)
		{
			if (!TorchLit(i)) continue;
			double k = tqStr[i] * clamp(rstl_torchlight, 0.0, 2.0);
			Vector3 p = tqPos[i], d = tqDir[i], m = tqMv[i], v = tqDv[i];
			if (!rstl_torchsmooth) { m = (0, 0, 0); v = (0, 0, 0); }
			eng.GetInt("beam", String.Format("%.3f %.3f %.3f %.5f %.5f %.5f %.2f %.2f %.0f %.3f", p.x, p.y, p.z, d.x, d.y, d.z, tqIn[i], tqOut[i], tqReach[i], k * 2.6)
				.. String.Format(" %.3f %.3f %.3f %.5f %.5f %.5f", m.x, m.y, m.z, v.x, v.y, v.z), tqCol[i], 200 + i, null, 'RSTL');
			double b = tqBncS[i] * clamp(rstl_torchlight, 0.0, 2.0) * clamp(rstl_torchbounce, 0.0, 1.0) * 0.3;
			if (b > 0.004) eng.GetInt("light", String.Format("%.1f %.1f %.1f %.0f %.3f 1 0", tqBnc[i].x, tqBnc[i].y, tqBnc[i].z, tqBncR[i], b), tqCol[i], 210 + i, null, 'RSTL');
		}
	}

	// Called every tic once the lamps are found. A loaded game starts with none in the engine and none in engSig.
	void EngineLamps()
	{
		if (!EngineLight()) return;
		int n = rX.Size(), k = min(n, ENG_A_TIC);
		if (engSig.Size() < n) { engSig.Resize(n); k = n; }
		double bright = clamp(rstl_bright, 0.1, 2.0);
		for (; k > 0; k--)
		{
			int i = engAt = (engAt + 1) % n;
			int fl = rFlags[i];
			int sig = !rstl_pools || (fl & (F_DEAD | F_YIELD)) ? 0 : 1 + int(bright * 100) + 1000 * int(rStr[i] * 100) + 200000 * (rCol[i] % 9973);
			if (sig == engSig[i]) continue;
			engSig[i] = sig;
			if (!sig) { eng.GetInt("remove", "", 0, i, null, 'RSTL'); continue; }
			// the lamp's reach and strength as the sheets take them, for the floor under it
			Sector sec = level.sectors[rSec[i]];
			if (!LampTerms(i, sec.floorplane.ZatPoint((rX[i], rY[i])))) { lR = rReach[i] * 1.5; lI = 0.55 * rStr[i]; }
			double z = rZ[i] + (!(fl & F_FLAT) ? 0 : (fl & F_CEIL) ? -3 : 3);
			eng.GetInt("set", String.Format("%.2f %.2f %.2f %.1f %.3f", rX[i] + rNx[i] * 3, rY[i] + rNy[i] * 3, z, lR, lI * 1.25 * bright), rCol[i] & 0xFFFFFF, i, null, 'RSTL');
		}
	}
}
