// RSQ Texture Lights: the light a lamp throws, worked out for the floor.
//
// The floors are cut into SHEETS, 512 units a side, and each sheet that a lamp or a window reaches has a small picture of the
// light falling on it: 32 x 32 texels, 16 units each, worked out once, a few hundred texels a tic. A floor texel takes light
// from every lamp that reaches it (the lamp's height above the floor sets how wide and how strong), and a line is traced from
// the lamp to the texel: a wall or a pillar in the way leaves it dark, so light stays in its room and things cast soft shadows.
// The picture is kept as runs of one color; field.zs paints them into the canvas every wall, floor, ceiling and thing reads.
// (Until 2026-12-22 there was a second way beside this, 40 flat models that showed the sheets as a film over floors and
// walls: "Surfaces Read The Light" off. Owner: "yes", delete it.)

extend class RSTL_Handler
{
	const G = 32;                   // texels a side
	const TEXEL = 16;               // map units a texel
	const SHEET = 512;
	const WORK_A_TIC = 1000;        // texel sums a tic while a sheet is worked out (a trace counts as 4)
	const PAIR_A_TIC = 120;         // lamps given their sheets a tic

	// ---- the sheets of this map (saved) ----
	Array<int> sKey;                // cell x, cell y, height
	Array<double> sOx, sOy, sOz;    // north-west corner and height
	Array<int> sState;              // 0 to be worked out, 1 ready
	Array<int> sRunFirst, sRunCount;
	Array<int> runPos, runCol;      // x0 | x1 << 6 | y << 12 | (rows - 1) << 17 ; colour
	// A run is joined to the same run in the row above it (rebuild lane 2026-12-22): one fill for up to BAND rows, never across a
	// band's edge, because the field paints a band at a time. A save from before holds runs of one row, which read the same.
	const BAND = 8;
	private transient int jnAt[G];      // the last run that began at this texel
	int RunPut(Array<int> pos, Array<int> cols, int first, int x0, int x1, int y, int c)
	{
		int i = jnAt[x0], xx = x0 | (x1 << 6);
		if ((y & (BAND - 1)) && i >= first && i < pos.Size() && (pos[i] & 4095) == xx && cols[i] == c && ((pos[i] >> 12) & 31) + (pos[i] >> 17) + 1 == y)
		{
			pos[i] += 1 << 17;
			return 0;
		}
		jnAt[x0] = pos.Size();
		pos.Push(xx | (y << 12)); cols.Push(c);
		return 1;
	}
	// A PICTURE WORKED OUT AGAIN TAKES ITS OLD PLACE (rebuild 2026-12-22). The runs are gathered in tPos, tCol and put where this picture's
	// last ones were, if they fit; only a picture that grew goes to the end of the list. Until then every new picture went to
	// the end and the old one stayed for good: the sun moves four degrees every quarter of a minute, a lift goes up and down, and
	// the lists grew for as long as the map was played, in memory and in every save. Gives where they start; room: how many fit there.
	transient Array<int> tPos, tCol, tSecs;
	transient Array<int> sRoom1, sRoom2, sRoom3;      // room: 0 not known (a loaded game): what stands there now
	int StoreRuns(Array<int> pos, Array<int> cols, int first, int room)
	{
		int n = tPos.Size();
		if (n > room && first + room != pos.Size()) first = pos.Size();
		for (int k = 0; k < n; k++)
		{
			int at = first + k;
			if (at < pos.Size()) { pos[at] = tPos[k]; cols[at] = tCol[k]; }
			else { pos.Push(tPos[k]); cols.Push(tCol[k]); }
		}
		return first;
	}

	// the same for a cell's rooms (tSecs)
	int StoreSecs(Array<int> all, int first, int room)
	{
		int n = tSecs.Size();
		if (n > room && first + room != all.Size()) first = all.Size();
		for (int k = 0; k < n; k++) { if (first + k < all.Size()) all[first + k] = tSecs[k]; else all.Push(tSecs[k]); }
		return first;
	}

	// FIELD (experimental, field.zs): the same picture's second layer, the strongest lamp's height over each texel
	// (walls, ceilings and things read it to know how high the light hangs), and each sheet's version.
	Array<int> sRun2First, sRun2Count, run2Pos, run2Col;
	// ... and its third: the sky's light as geometry (windows.zs). R: the spill (its square root), G: the sun, B: the door
	// that light came through (door + 1, wrapped into 1..255; 0 none).
	Array<int> sRun3First, sRun3Count, run3Pos, run3Col;
	Array<int> sVer;                // > 0: its runs are good (the number goes up with every new picture); <= 0: none
	Array<int> pS, pL;              // which lamp reaches which sheet
	int pairAt;                     // lamps below this have their sheets

	double lastBright;

	// ---- the sheet being worked out (not saved: a loaded game starts it again) ----
	transient bool jOn;
	transient int jSheet, jStage, jLampAt, jx, jy, jx0, jx1, jy0, jy1;
	transient bool jLampSet;
	transient Array<int> jLamps;
	transient Array<int> gC;                            // the color of each texel, as it is painted
	transient Array<double> gR, gG, gB;
	transient Array<double> gTv, gTz, gTh;              // the strongest lamp on each texel: its light, its height, its height over this floor
	transient Array<int> gOk;       // floor texels: -2 not asked, 1 this floor, 0 a drop (the sheet would hang in the air), 2 hidden (rock, or a higher floor)
	transient double lH, lR, lI, lRf;                   // the lamp on a floor: height, reach, strength, radius on the floor
	transient Map<int, int> keyMap;
	transient bool keyOk;
	transient LineTracer tracer;
	transient double workMs, workMax; transient int workN, traceN;

	// How lit a lamp's room is. A lamp glows on its own (its pixels are a brightmap), so a dark room dims its light
	// but never puts it out.
	double Lit(int i)
	{
		int ll = level.sectors[rSec[i]].lightlevel;
		return clamp((ll - 30) / 100.0, 0.6, 1.0);
	}

	// ======================================================================================================
	// Which sheets a lamp reaches
	// ======================================================================================================
	int SheetAt(int key, double ox, double oy, double oz)
	{
		if (!keyOk)
		{
			keyMap.Clear();
			for (int k = 0; k < sKey.Size(); k++) keyMap.Insert(sKey[k], k);
			keyOk = true;
		}
		if (keyMap.CheckKey(key))
		{
			int s = keyMap.Get(key);
			return abs(sOz[s] - oz) > 0.9 ? -1 : s;
		}
		int s = sKey.Size();
		giveN++;
		sKey.Push(key); sOx.Push(ox); sOy.Push(oy); sOz.Push(oz);
		sState.Push(0); sRunFirst.Push(0); sRunCount.Push(0);
		sRun2First.Push(0); sRun2Count.Push(0); sVer.Push(0);
		sRun3First.Push(0); sRun3Count.Push(0);
		keyMap.Insert(key, s);
		return s;
	}

	// A SAVE FROM BEFORE 2026-12-22 holds the walls' sheets of the old way too (bit 30 of their key). They are never shown: no
	// lamp reaches them any more, and they count as done, with nothing in them.
	const OLD_WALL = 0x40000000;
	void OldSheets()
	{
		int gone = 0;
		for (int s = 0; s < sKey.Size(); s++)
			if (sKey[s] & OLD_WALL) { sState[s] = 1; sVer[s] = 0; sRunCount[s] = 0; sRun2Count[s] = 0; if (s < sRun3Count.Size()) sRun3Count[s] = 0; gone++; }
		if (!gone) return;
		int n = 0;
		for (int p = 0; p < pS.Size(); p++) if (!(sKey[pS[p]] & OLD_WALL)) { pS[n] = pS[p]; pL[n] = pL[p]; n++; }
		pS.Resize(n); pL.Resize(n);
	}

	void Pair(int s, int i)
	{
		if (s < 0) return;
		pS.Push(s); pL.Push(i);
		if (sState[s]) Stale(s);
	}

	// What lamp i throws on a floor at height fz. False: nothing.
	bool FloorTerms(int i, double fz) { return !EngineLight() && LampTerms(i, fz); }      // (the engine's grid has the lamps: enginelight.zs)
	bool LampTerms(int i, double fz)
	{
		int fl = rFlags[i];
		double h = rZ[i] - fz, st = rStr[i], reach = rReach[i];
		if ((fl & F_FLAT) && !(fl & F_CEIL))
		{
			// (the field's pools throw a lit floor's light in the floor's own shape: rooms.zs)
			if (FieldMode() && rstl_room && rstl_liquid) return false;
			// a lit floor: a glow round it
			lH = 0; lR = clamp(reach * 0.8, 40, 200); lI = 0.3 * st; lRf = lR;
			return true;
		}
		if (h < 8) return false;
		if (fl & F_FLAT) lR = max(reach * 0.9 + h * 0.7, h * 1.3);
		else lR = reach * 1.5 + h * 0.6;
		lR = min(lR, 460);
		if (h >= lR - 8) return false;
		lH = h;
		lI = ((fl & F_FLAT) ? 0.62 : 0.55) * st * clamp(170.0 / h, 0.3, 1.0);
		lRf = min(250.0, sqrt(lR * lR - h * h));
		return true;
	}

	static double Ease(double v) { return 0.5 * (1 - exp(-2.2 * v)); }

	void LampSheets(int i)
	{
		int fl = rFlags[i];
		if (fl & F_DEAD) return;
		// The floors in reach, at each height found there: a lamp over a ledge lights the floor below the ledge too.
		Sector sec = level.sectors[rSec[i]];
		Array<double> hz;
		double reachF = 96;
		if (!sec.floorplane.isSlope())
		{
			double fz = sec.floorplane.ZatPoint((rX[i], rY[i]));
			hz.Push(fz);
			if (FloorTerms(i, fz)) reachF = max(reachF, lRf);
		}
		if (!((fl & F_FLAT) && !(fl & F_CEIL)))
		{
			for (int k = 0; k < 16 && hz.Size() < 4; k++)
			{
				double ang = k * 45.0 + 22.5, rr = reachF * (k < 8 ? 0.45 : 0.9);
				Vector2 q = (rX[i] + cos(ang) * rr, rY[i] + sin(ang) * rr);
				if (!(fl & F_FLAT) && (q.x - rX[i]) * rNx[i] + (q.y - rY[i]) * rNy[i] < 4) continue;
				Sector qs = level.PointInSector(q);
				if (qs.floorplane.isSlope()) continue;
				double fz = qs.floorplane.ZatPoint(q);
				if (fz > rZ[i] - 8 || !level.IsPointInLevel((q.x, q.y, fz + 1))) continue;
				bool have = false;
				for (int j = 0; j < hz.Size(); j++) if (abs(hz[j] - fz) < 1) have = true;
				if (!have) hz.Push(fz);
			}
		}
		for (int j = 0; j < hz.Size(); j++)
		{
			double fz = hz[j];
			if (!FloorTerms(i, fz)) continue;
			int cx0 = int(floor((rX[i] - lRf) / SHEET)), cx1 = int(floor((rX[i] + lRf) / SHEET));
			int cy0 = int(floor((rY[i] - lRf) / SHEET)), cy1 = int(floor((rY[i] + lRf) / SHEET));
			for (int cy = cy0; cy <= cy1; cy++)
				for (int cx = cx0; cx <= cx1; cx++)
				{
					int key = ((cx + 128) & 255) | (((cy + 128) & 255) << 8) | ((int(floor(fz)) & 0x3FFF) << 16);
					Pair(SheetAt(key, cx * SHEET, (cy + 1) * SHEET, fz), i);
				}
		}
	}

	// A sheet whose light changed (a lamp shot out, a new lamp): its picture goes and is worked out again.
	void Stale(int s)
	{
		sState[s] = 0; giveN++;
		if (sVer[s] > 0) { sVer[s] = -sVer[s]; fldSerial++; }
		if (jOn && jSheet == s) jOn = false;
	}

	// A sheet worked out again while its old picture stays up until the new one is done: a window's on a change of the sky, all
	// of them when Lamp Brightness moves.
	void Rework(int s)
	{
		sState[s] = 0; giveN++;
		if (jOn && jSheet == s) jOn = false;
	}

	void StaleLamp(int i)
	{
		for (int p = 0; p < pL.Size(); p++) if (pL[p] == i) Stale(pS[p]);
	}

	// ======================================================================================================
	// Working a sheet out, a slice a tic
	// ======================================================================================================
	void StartJob(int s)
	{
		while (sRun3First.Size() < sKey.Size()) { sRun3First.Push(0); sRun3Count.Push(0); }       // a save from before the sky layer
		jOn = true; jSheet = s; jStage = 0; jLampAt = 0; jLampSet = false;
		jLamps.Clear();
		for (int p = 0; p < pS.Size(); p++) if (pS[p] == s && !(rFlags[pL[p]] & (F_DEAD | F_YIELD))) jLamps.Push(pL[p]);
		if (gR.Size() != G * G) { gR.Resize(G * G); gG.Resize(G * G); gB.Resize(G * G); gOk.Resize(G * G); gTv.Resize(G * G); gTz.Resize(G * G); gTh.Resize(G * G); }
		for (int k = 0; k < G * G; k++) { gR[k] = 0; gG[k] = 0; gB[k] = 0; gOk[k] = -2; gTv[k] = 0; gTz[k] = 0; gTh[k] = 0; }
		if (!tracer) tracer = new("LineTracer");
		WindowJobStart(s);       // windows.zs: the windows that reach it, and the sky's state now
	}

	int FloorOk(double px, double py, double fz)
	{
		if (!level.IsPointInLevel((px, py, fz + 1))) return 2;
		Sector s = level.PointInSector((px, py));
		return abs(s.floorplane.ZatPoint((px, py)) - fz) < 1 ? 1 : 0;
	}

	void JobStep()
	{
		int s = jSheet, left = WORK_A_TIC;
		if (jStage == 4 || jStage == 5) { WindowStep(s, left); return; }     // windows.zs
		double bright = clamp(rstl_bright, 0.1, 2.0);
		if (jStage == 0)
		{
			while (left > 0)
			{
				if (jLampAt >= jLamps.Size()) { jStage = jWins.Size() ? 4 : 1; jy = 0; break; }
				int i = jLamps[jLampAt];
				if (!jLampSet)
				{
					if (!FloorTerms(i, sOz[s])) { jLampAt++; continue; }
					double cx = rX[i] - sOx[s], cy = sOy[s] - rY[i], r = lRf;
					jx0 = max(0, int(floor((cx - r) / TEXEL))); jx1 = min(G - 1, int(floor((cx + r) / TEXEL)));
					jy0 = max(0, int(floor((cy - r) / TEXEL))); jy1 = min(G - 1, int(floor((cy + r) / TEXEL)));
					if (jx0 > jx1 || jy0 > jy1) { jLampAt++; continue; }
					jx = jx0; jy = jy0; jLampSet = true;
				}
				double cr = ((rCol[i] >> 16) & 255) / 255.0, cg = ((rCol[i] >> 8) & 255) / 255.0, cb = (rCol[i] & 255) / 255.0;
				double str = lI * bright;
				bool lampDone = false;
				while (left > 0)
				{
					int idx = jy * G + jx;
					double v = 0;
					left--;
					double px = sOx[s] + (jx + 0.5) * TEXEL, py = sOy[s] - (jy + 0.5) * TEXEL;
					double dx = px - rX[i], dy = py - rY[i];
					double d2 = dx * dx + dy * dy + lH * lH;
					if (d2 < lR * lR && (lH == 0 || (rFlags[i] & F_FLAT) || dx * rNx[i] + dy * rNy[i] > -2))
					{
						int ok = gOk[idx];
						if (ok == -2) { ok = FloorOk(px, py, sOz[s]); gOk[idx] = ok; }
						if (ok == 1)
						{
							double q = d2 / (lR * lR);
							v = str * (1 - q) * (1 - q);
							if (lH > 0)
							{
								double d = sqrt(d2);
								v *= lH / d;
								// is the lamp in sight of this bit of floor? (not asked for light too faint to see, or on a
								// texel that is already as bright as it gets)
								if (v < 0.012 || (gR[idx] > 1.6 && gG[idx] > 1.6 && gB[idx] > 1.6)) { v = 0; }
								else
								{
									Vector3 from = (rX[i] + rNx[i] * 3, rY[i] + rNy[i] * 3, rZ[i]);
									if (rFlags[i] & F_FLAT) from.z -= 3;
									Vector3 to = (px, py, sOz[s] + 3);
									Vector3 dir = to - from;
									double len = dir.Length();
									left -= 3; traceN++;
									// wall mask 0: only what is solid stops the light, not a line that merely has a flag
									if (len > 6 && tracer.Trace(from, level.PointInSector(from.xy), dir / len, len, 0, 0, true)
										&& tracer.Results.Distance < len - 5) v = 0;
								}
							}
						}
					}
					if (v > 0)
					{
						gR[idx] += v * cr; gG[idx] += v * cg; gB[idx] += v * cb;
						if (v > gTv[idx])
						{
							gTv[idx] = v;
							if (lH > 0) { gTz[idx] = rZ[i]; gTh[idx] = lH; }
							else { gTz[idx] = sOz[s] + 14; gTh[idx] = 14; }       // a lit floor: its glow hugs the floor
						}
					}
					if (++jx > jx1) { jx = jx0; if (++jy > jy1) { lampDone = true; break; } }
				}
				if (lampDone) { jLampAt++; jLampSet = false; }
			}
			return;
		}
		if (jStage == 1)
		{
			// Light runs up to a wall, not to a texel short of it: a texel hidden in the wall takes the light of the
			// lit floor beside it, so the smoothing has something to blend toward.
			if (jWins.Size() && gSk.Size() == G * G)
			{
				// the sky's layer first, the same way (it marks nothing, so the lamps' pass below is not disturbed)
				for (int y = 0; y < G; y++)
					for (int x = 0; x < G; x++)
					{
						int idx = y * G + x;
						if (gOk[idx] == 1 || gOk[idx] == 0 || gSk[idx] > 0 || gSu[idx] > 0) continue;
						int best = -1; double bv = 0.004;
						for (int ny = max(0, y - 1); ny <= min(G - 1, y + 1); ny++)
							for (int nx = max(0, x - 1); nx <= min(G - 1, x + 1); nx++)
							{
								int n = ny * G + nx;
								if (gOk[n] != 1) continue;
								double sum = gSk[n] + gSu[n];
								if (sum > bv) { bv = sum; best = n; }
							}
						if (best < 0) continue;
						if (gOk[idx] == -2) gOk[idx] = FloorOk(sOx[s] + (x + 0.5) * TEXEL, sOy[s] - (y + 0.5) * TEXEL, sOz[s]);
						if (gOk[idx] != 2) continue;
						gSkTop[idx] = -1;       // filled: marked so it is not a source itself (gOk is left alone)
						gSk[idx] = gSk[best]; gSu[idx] = gSu[best]; gId[idx] = gId[best];
					}
			}
			for (int y = 0; y < G; y++)
				for (int x = 0; x < G; x++)
				{
					int idx = y * G + x;
					if (gOk[idx] == 1 || gOk[idx] == 0) continue;
					int best = -1; double bv = 0.004;
					for (int ny = max(0, y - 1); ny <= min(G - 1, y + 1); ny++)
						for (int nx = max(0, x - 1); nx <= min(G - 1, x + 1); nx++)
						{
							int n = ny * G + nx;
							if (gOk[n] != 1) continue;
							double sum = gR[n] + gG[n] + gB[n];
							if (sum > bv) { bv = sum; best = n; }
						}
					if (best < 0) continue;
					if (gOk[idx] == -2) gOk[idx] = FloorOk(sOx[s] + (x + 0.5) * TEXEL, sOy[s] - (y + 0.5) * TEXEL, sOz[s]);
					if (gOk[idx] != 2) continue;
					gOk[idx] = 3;       // filled: not a source for its own neighbours
					gR[idx] = gR[best]; gG[idx] = gG[best]; gB[idx] = gB[best];
					gTv[idx] = gTv[best]; gTz[idx] = gTz[best]; gTh[idx] = gTh[best];
				}
			jStage = 2;
			return;
		}
		// The picture as runs of one colour (its square root, in steps of 8: the shader squares it). Many lamps on one
		// spot do not add up to white: the sum is eased toward a ceiling, as an eye would.
		if (gC.Size() != G * G) gC.Resize(G * G);
		for (int idx = 0; idx < G * G; idx++)
		{
			double vr = gR[idx], vg = gG[idx], vb = gB[idx];
			if (vr <= 0 && vg <= 0 && vb <= 0) { gC[idx] = 0; continue; }      // (most of a picture)
			int r = int(sqrt(Ease(vr)) * 255) & ~7, g = int(sqrt(Ease(vg)) * 255) & ~7, b = int(sqrt(Ease(vb)) * 255) & ~7;
			gC[idx] = (r >= 16 || g >= 16 || b >= 16) ? 0xFF000000 | (r << 16) | (g << 8) | b : 0;
		}
		while (sRoom1.Size() < sKey.Size()) { int k = sRoom1.Size(); sRoom1.Push(sRunCount[k]); sRoom2.Push(sRun2Count[k]); sRoom3.Push(k < sRun3Count.Size() ? sRun3Count[k] : 0); }
		tPos.Clear(); tCol.Clear();
		for (int y = 0; y < G; y++)
		{
			int x0 = 0, last = 0;
			for (int x = 0; x <= G; x++)
			{
				int col = x < G ? gC[y * G + x] : 0;
				if (col == last) continue;
				if (last) RunPut(tPos, tCol, 0, x0, x, y, last);
				x0 = x; last = col;
			}
		}
		int n = tPos.Size();
		sRunFirst[s] = StoreRuns(runPos, runCol, sRunFirst[s], sRoom1[s]); sRunCount[s] = n; sRoom1[s] = max(sRoom1[s], n);
		// FIELD: the second layer, as runs too. R,G: the lamp's height + 16384 (15 bits); B: its height over the floor / 4.
		tPos.Clear(); tCol.Clear();
		if (n)
		{
			for (int y = 0; y < G; y++)
			{
				int x0 = 0, last = 0;
				for (int x = 0; x <= G; x++)
				{
					int col = 0;
					if (x < G && gC[y * G + x])
					{
						int idx = y * G + x;
						double lz = gTz[idx], lh = gTh[idx];
						if (gTv[idx] <= 0) { lz = sOz[s] + 96; lh = 96; }        // window light: as if from head height and a half
						int zq = clamp(int(lz) + 16384, 1, 32767), hq = clamp(int(lh / 4), 1, 255);
						col = 0xFF000000 | ((zq >> 8) << 16) | ((zq & 255) << 8) | hq;
					}
					if (col == last) continue;
					if (last) RunPut(tPos, tCol, 0, x0, x, y, last);
					x0 = x; last = col;
				}
			}
		}
		int n2 = tPos.Size();
		sRun2First[s] = StoreRuns(run2Pos, run2Col, sRun2First[s], sRoom2[s]); sRun2Count[s] = n2; sRoom2[s] = max(sRoom2[s], n2);
		// FIELD: the third layer, the sky's light
		tPos.Clear(); tCol.Clear();
		if (jWins.Size() && gSk.Size() == G * G)
		{
			for (int y = 0; y < G; y++)
			{
				int x0 = 0, last = 0;
				for (int x = 0; x <= G; x++)
				{
					int col = 0;
					if (x < G)
					{
						int idx = y * G + x;
						double sk = gSk[idx], su = gSu[idx];
						if (sk > 0 || su > 0)
						{
							int r = int(sqrt(min(1.0, sk)) * 255) & ~7, g = int(sqrt(min(1.0, su)) * 255) & ~7;      // (how much of the texel the sun's patch covers: the patch's edge is soft)
							if (r >= 16 || g) col = 0xFF000000 | (r << 16) | (g << 8) | (gId[idx] ? ((gId[idx] - 1) % 255) + 1 : 0);
						}
					}
					if (col == last) continue;
					if (last) RunPut(tPos, tCol, 0, x0, x, y, last);
					x0 = x; last = col;
				}
			}
		}
		int n3 = tPos.Size();
		sRun3First[s] = StoreRuns(run3Pos, run3Col, sRun3First[s], sRoom3[s]); sRun3Count[s] = n3; sRoom3[s] = max(sRoom3[s], n3);
		sVer[s] = abs(sVer[s]) + 1; fldSerial++;
		sState[s] = 1;
		if (rstl_debug)
		{
			double pk = 0; int okc = 0, hid = 0, pit = 0;
			for (int k = 0; k < G * G; k++) { pk = max(pk, max(gR[k], max(gG[k], gB[k]))); if (gOk[k] == 1) okc++; else if (gOk[k] >= 2) hid++; else if (gOk[k] == 0) pit++; }
			String ls = "";
			for (int k = 0; k < jLamps.Size() && k < 6; k++) ls = ls .. jLamps[k] .. " ";
			Console.Printf("RSTL sheet %d o %.0f %.0f %.0f: windows %d (sun %d/%d, %d %d %d %d %d %d %d), lamps %s(%d), %d runs, peak %.2f, texels floor %d hidden %d drop %d", s, sOx[s], sOy[s], sOz[s], jWins.Size(), sunHit, sunTry, sunWhat[0], sunWhat[1], sunWhat[2], sunWhat[3], sunWhat[4], sunWhat[5], sunWhat[6], ls, jLamps.Size(), n, pk, okc, hid, pit);
		}
		jOn = false;
		workN++;
	}

	// ======================================================================================================
	// How far a sheet is from the nearest player
	// ======================================================================================================
	double SheetNear2(int s)
	{
		double cx = sOx[s] + SHEET / 2, cy = sOy[s] - SHEET / 2;
		double best = 1e18;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			double dx = players[p].mo.pos.x - cx, dy = players[p].mo.pos.y - cy;
			double d = dx * dx + dy * dy;
			if (d < best) best = d;
		}
		return best;
	}
}

// Empty, for saves made with the old way switched on (2026-12-22: its flat models are gone).
class RSTL_Sheet : Actor
{
	States
	{
	Spawn:
	Second:
		TNT1 A 1;
		Stop;
	}
}
class RSTL_SheetF : RSTL_Sheet {}
class RSTL_SheetW : RSTL_Sheet {}
