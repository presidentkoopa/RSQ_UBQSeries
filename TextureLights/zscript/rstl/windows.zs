// RSQ Texture Lights: LIGHT THROUGH WINDOWS (owner 2026-12-17 01:10: "could texturelights somehow work to allow us to have
// 'light' coming in through windows and onto the geometry indoors?"; "if it were a window to outside, could the 'sunlight'
// level not spill into to our darker indoors in a similar fashion"). EXPERIMENTAL.
//
// A WINDOW is any opening from a room under a roof into a room under open sky: a window, a doorway, a gap in a wall.
// Each lights the floor sheets inside it (the same sheets, canvases and one-quad models as the lamps, sheets.zs), two ways:
//   - THE SKY'S SPILL: the opening is a soft area light in the sky's colour, fading across the floor inside, shadowed by
//     the walls with the lamps' own trace;
//   - THE SUN: from every floor texel inside, a line toward the sun (or the moon). If it gets out (it meets the SKY, with
//     the engine's own TRACE_HitSky, RSQ_EngineSurvey 13_ACTORS, or stops on something standing under open sky), that
//     texel is in sunlight: the window's real shape lands on the floor, slanting with the hour.
// THE SUN TEST: sunlight when the line toward the sun gets OUT, to the sky or to anything under open sky.
// What the sky is doing comes from RSQ Environment's weather (its service: "sky.color", "sun.color", "sun.yaw",
// "sun.pitch", "sun.strength", "spill.strength", "sky.key", "flash"); without its weather the windows give no light.
// When its "sky.key" changes (the hour turns, a storm rolls in) the window sheets are painted again, nearest first.
// A door opening or closing changes its window's light too (the openings are looked at a slice a second).

extend class RSTL_Handler
{
	const WIN_MAX = 800;
	const WIN_LINES_A_TIC = 400;
	const WIN_REACH = 380.0;        // how far across the floor a window's light is worked out
	const SUN_MIN_PITCH = 22.0;     // a sun lower than this still throws its patch (Doom's yards are small, their walls high)

	// ---- the windows of this map (saved) ----
	Array<double> wAx, wAy, wBx, wBy;   // the opening's two ends, a unit inside the room
	Array<double> wNx, wNy;             // into the room
	Array<double> wOpen;                // its height when last painted (a door that moves changes it)
	Array<int> wLine, wIn;              // the line; the side that is the room's (0 front, 1 back)
	Array<int> pwS, pwW;                // which window reaches which sheet
	int winScan;                        // the next line to look at; -1 when done
	bool winStarted;
	int winSheetsAt;                    // windows below this have their sheets
	int envKey, winWatch, envKeyAt;

	// ---- the sheet being worked out: its windows, and the sky's state read when it started (not saved) ----
	transient Array<int> jWins;
	transient int jWinAt, jWx, jWy;
	transient bool eOn;
	transient double eSkR, eSkG, eSkB, eSuR, eSuG, eSuB, eSun, eSpill;
	transient Vector3 eDir;
	transient int sunTry, sunHit, sunWhat[8];
	transient Service envSvc;
	transient bool envAsked;

	Service Env()
	{
		if (!envAsked)
		{
			envAsked = true;
			let it = ServiceIterator.Find("RSEnv_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSEnv_Service') envSvc = s;
		}
		return envSvc;
	}

	// the sky's key: -1 while there is no weather lighting the day (then the windows paint nothing)
	int SkyKey()
	{
		let e = Env();
		if (!e || !rstl_windows || e.GetInt("outside") != 1) return -1;
		return e.GetInt("sky.key");
	}

	// ======================================================================================================
	// Finding the windows, a slice a tic after the lamps are found
	// ======================================================================================================
	void WindowSlice()
	{
		if (!winStarted) { winStarted = true; winScan = 0; }
		if (winScan < 0) return;
		int end = min(winScan + WIN_LINES_A_TIC, level.lines.Size());
		for (; winScan < end; winScan++)
		{
			Line l = level.lines[winScan];
			if (!l.frontsector || !l.backsector || l.frontsector == l.backsector) continue;
			for (int si = 0; si < 2; si++)
			{
				Sector ins = si == 0 ? l.frontsector : l.backsector;
				Sector outs = si == 0 ? l.backsector : l.frontsector;
				if (ins.GetTexture(Sector.ceiling) == skyflatnum || outs.GetTexture(Sector.ceiling) != skyflatnum) continue;
				AddWindow(l, si);
			}
		}
		if (winScan >= level.lines.Size())
		{
			winScan = -1;
			if (rstl_debug) Console.Printf("RSTL windows: %d openings to the open sky", wLine.Size());
		}
	}

	void AddWindow(Line l, int si)
	{
		if (wLine.Size() >= WIN_MAX) return;
		Vector2 d = l.delta;
		double len = d.Length();
		if (len < 8) return;
		Vector2 n = (d.y / len, -d.x / len);          // into the front sector (it is on the right of v1 -> v2)
		if (si) n = -n;
		wAx.Push(l.v1.p.x + n.x); wAy.Push(l.v1.p.y + n.y);
		wBx.Push(l.v2.p.x + n.x); wBy.Push(l.v2.p.y + n.y);
		wNx.Push(n.x); wNy.Push(n.y);
		wLine.Push(l.Index()); wIn.Push(si);
		double ob, ot;
		wOpen.Push(Opening(wLine.Size() - 1, ob, ot));
	}

	// the opening's bottom and top at its middle now (0 tall: a closed door)
	double Opening(int w, out double bot, out double top)
	{
		Line l = level.lines[wLine[w]];
		Vector2 m = l.v1.p + l.delta * 0.5;
		Sector a = l.frontsector, b = l.backsector;
		bot = max(a.floorplane.ZatPoint(m), b.floorplane.ZatPoint(m));
		top = min(a.ceilingplane.ZatPoint(m), b.ceilingplane.ZatPoint(m));
		return max(0.0, top - bot);
	}

	Sector RoomOf(int w)
	{
		Line l = level.lines[wLine[w]];
		return wIn[w] == 0 ? l.frontsector : l.backsector;
	}

	// the floor sheets a window reaches: across the floor inside, WIN_REACH deep and as wide as the opening plus the reach.
	// Every floor height inside gets its sheets: a map's window usually has a sill or step sector just inside the
	// opening, and the room's floor is lower (owner 2026-12-17 10:44, "light through windows does not work for me":
	// on MapsOfChaos E1M1 the light landed on window 0's sill at 8 and the room floor at -16 got nothing).
	void WindowSheets(int w)
	{
		Array<double> zs;
		Array<int> secs;
		double ob, ot;
		Opening(w, ob, ot);
		for (int k = 24; k <= 264 && zs.Size() < 3; k += 24)
		{
			Vector2 pk = ((wAx[w] + wBx[w]) / 2 + wNx[w] * k, (wAy[w] + wBy[w]) / 2 + wNy[w] * k);
			Sector sk = level.PointInSector(pk);
			if (sk.GetTexture(Sector.ceiling) == skyflatnum || sk.floorplane.isSlope()) continue;
			double fz = sk.floorplane.ZatPoint(pk);
			if (fz > ot - 8) continue;      // a floor at or above the top of the opening: the light cannot reach it
			bool seen = false;
			for (int i = 0; i < zs.Size(); i++) if (abs(zs[i] - fz) < 1) seen = true;
			if (seen) continue;
			zs.Push(fz); secs.Push(sk.Index());
		}
		Vector2 m = ((wAx[w] + wBx[w]) / 2 + wNx[w] * 24, (wAy[w] + wBy[w]) / 2 + wNy[w] * 24);
		double x0 = min(wAx[w], wBx[w]) - WIN_REACH, x1 = max(wAx[w], wBx[w]) + WIN_REACH;
		double y0 = min(wAy[w], wBy[w]) - WIN_REACH, y1 = max(wAy[w], wBy[w]) + WIN_REACH;
		int cx0 = int(floor(x0 / SHEET)), cx1 = int(floor(x1 / SHEET));
		int cy0 = int(floor(y0 / SHEET)), cy1 = int(floor(y1 / SHEET));
		for (int f = 0; f < zs.Size(); f++)
		{
			double fz = zs[f];
			for (int cy = cy0; cy <= cy1; cy++)
				for (int cx = cx0; cx <= cx1; cx++)
				{
					// only the cells in front of the opening
					double ccx = (cx + 0.5) * SHEET, ccy = (cy + 0.5) * SHEET;
					if ((ccx - m.x) * wNx[w] + (ccy - m.y) * wNy[w] < -SHEET * 0.75) continue;
					int key = ((cx + 128) & 255) | (((cy + 128) & 255) << 8) | ((int(floor(fz)) & 0x3FFF) << 16);
					int s = SheetAt(key, cx * SHEET, (cy + 1) * SHEET, fz, 1, 0, secs[f], -1 - w);
					if (s < 0) continue;
					bool had = false;
					for (int p = 0; p < pwS.Size(); p++) if (pwS[p] == s && pwW[p] == w) had = true;
					if (had) continue;
					pwS.Push(s); pwW.Push(w);
					if (sState[s]) Stale(s);
				}
		}
	}

	// every second: the sky changed (paint the window sheets again), or a door moved (that window's sheets)
	void WindowCheck()
	{
		// The sky's key moves with every step of the weather's light. A window sheet is worked out again while it stays
		// on show (Rework: the new picture replaces the old in one go), and at most once every 10 seconds unless the time of
		// day or the kind of day (the key's low 5 bits) changed, or the window light was switched on or off
		// (owner 2026-12-17 10:44: the light blinked out with each repaint).
		int key = SkyKey();
		bool big = key < 0 || envKey < 0 || (key & 31) != (envKey & 31);
		if (key != envKey && (big || level.maptime - envKeyAt >= 350))
		{
			envKey = key; envKeyAt = level.maptime;
			for (int p = 0; p < pwS.Size(); p++) if (sState[pwS[p]]) Rework(pwS[p]);
			if (rstl_debug) Console.Printf("RSTL windows: the sky changed (key %d): %d window sheets worked out again", key, pwS.Size());
		}
		int n = wLine.Size();
		for (int c = 0; c < 64 && n > 0; c++)
		{
			winWatch = (winWatch + 1) % n;
			double b, t;
			double o = Opening(winWatch, b, t);
			if (abs(o - wOpen[winWatch]) < 8) continue;
			wOpen[winWatch] = o;
			for (int p = 0; p < pwS.Size(); p++) if (pwW[p] == winWatch && sState[pwS[p]]) Stale(pwS[p]);
		}
	}

	// netevent RSTLGoWindow (Test and Debug: Go to a Window): stand inside the next big window, looking out at it, with
	// the floor its light falls on in front of you
	int goWin;
	Array<int> goOrder, goKind;
	int goBuilt;     // the window count goOrder was sorted for

	// what an opening is, seen from its room: 0 a window (a sill and a lintel), 1 a doorway (a lintel, no sill),
	// -1 neither (no lintel: the open side of a room or a courtyard; or too small or closed)
	int OpeningKind(int w)
	{
		double ob, ot;
		double open = Opening(w, ob, ot);
		double len = (wBx[w] - wAx[w], wBy[w] - wAy[w]).Length();
		if (open < 24 || len < 24 || len > 384) return -1;
		Vector2 p = ((wAx[w] + wBx[w]) / 2 + wNx[w] * 48, (wAy[w] + wBy[w]) / 2 + wNy[w] * 48);
		Sector rs = level.PointInSector(p);
		if (rs.GetTexture(Sector.ceiling) == skyflatnum) return -1;
		double rf = rs.floorplane.ZatPoint(p), rc = rs.ceilingplane.ZatPoint(p);
		// the lintel: the opening's top is below the room's ceiling, or the window's own sector (RoomOf) is lower
		Sector ws = RoomOf(w);
		Vector2 m = level.lines[wLine[w]].v1.p + level.lines[wLine[w]].delta * 0.5;
		bool lintel = ot <= rc - 8 || ws.ceilingplane.ZatPoint(m) <= rc - 8;
		if (!lintel) return -1;
		return ob >= rf + 16 ? 0 : 1;
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player == consoleplayer && e.Name ~== "RSTLGoWindow") GoWindow();
	}

	void GoWindow()
	{
		let mo = players[consoleplayer].mo;
		int n = wLine.Size();
		if (!mo || !n) { Console.Printf("RSQ Texture Lights: no windows to the open sky on this map"); return; }
		// Real openings only (owner 2026-12-17 11:03, "that not a window": the biggest opening was the open side of a
		// courtyard). A window has a sill and a lintel; a doorway has a lintel; an opening with no lintel is the open side
		// of a room and is skipped. Windows first, then doorways, the biggest of each first.
		if (goBuilt != n)
		{
			goBuilt = n;
			goOrder.Clear(); goKind.Clear();
			Array<double> size;
			for (int w = 0; w < n; w++)
			{
				int kind = OpeningKind(w);
				if (kind < 0) continue;
				double b, t;
				double sz = Opening(w, b, t) * (wBx[w] - wAx[w], wBy[w] - wAy[w]).Length() + (kind == 0 ? 1e7 : 0);
				int at = 0;
				while (at < size.Size() && size[at] >= sz) at++;
				size.Insert(at, sz); goOrder.Insert(at, w); goKind.Insert(at, kind);
			}
		}
		int n2 = goOrder.Size();
		if (!n2) { Console.Printf("RSQ Texture Lights: no window or doorway to the open sky on this map"); return; }
		for (int c = 0; c < n2; c++)
		{
			int gi = (goWin + c) % n2;
			int w = goOrder[gi];
			double b, t;
			if (Opening(w, b, t) < 24) continue;
			// stand back from it, in the room, as far as the room allows (up to 200)
			Vector2 p;
			bool ok = false;
			for (double back = 200; back >= 64 && !ok; back -= 34)
			{
				p = ((wAx[w] + wBx[w]) / 2 + wNx[w] * back, (wAy[w] + wBy[w]) / 2 + wNy[w] * back);
				Sector ps = level.PointInSector(p);
				ok = ps.GetTexture(Sector.ceiling) != skyflatnum && level.IsPointInLevel((p, ps.floorplane.ZatPoint(p) + 8))
					&& ps.ceilingplane.ZatPoint(p) - ps.floorplane.ZatPoint(p) >= 56;
			}
			if (!ok) continue;
			Sector s = level.PointInSector(p);
			goWin = gi + 1;
			mo.SetOrigin((p, s.floorplane.ZatPoint(p)), false);
			mo.vel = (0, 0, 0);
			mo.angle = atan2(-wNy[w], -wNx[w]);
			mo.player.resetDoomYaw = true;
			Console.Printf("RSQ Texture Lights: inside %s %d of %d (it looks out toward %.0f degrees)", goKind[gi] == 0 ? "window" : "doorway", gi + 1, n2, atan2(-wNy[w], -wNx[w]));
			return;
		}
		Console.Printf("RSQ Texture Lights: no big window with a room behind it");
	}

	// ======================================================================================================
	// Working a sheet out: the windows' part (sheets.zs JobStep stages 4 and 5)
	// ======================================================================================================
	void WindowJobStart(int s)
	{
		jWins.Clear();
		for (int p = 0; p < pwS.Size(); p++) if (pwS[p] == s) jWins.Push(pwW[p]);
		jWinAt = 0; jWx = 0; jWy = 0;
		sunTry = 0; sunHit = 0; for (int q = 0; q < 8; q++) sunWhat[q] = 0;
		eOn = false;
		if (!jWins.Size() || SkyKey() < 0) { jWins.Clear(); return; }
		let e = Env();
		double k = clamp(rstl_winbright, 0.0, 2.0);
		int sc = e.GetInt("sky.color"), uc = e.GetInt("sun.color");
		eSkR = ((sc >> 16) & 255) / 255.0; eSkG = ((sc >> 8) & 255) / 255.0; eSkB = (sc & 255) / 255.0;
		eSuR = ((uc >> 16) & 255) / 255.0; eSuG = ((uc >> 8) & 255) / 255.0; eSuB = (uc & 255) / 255.0;
		eSun = clamp(e.GetInt("sun.strength") / 1000.0, 0.0, 1.0) * 0.5 * k;
		eSpill = clamp(e.GetInt("spill.strength") / 1000.0, 0.0, 1.0) * 1.6 * k;   // 0.3 was too faint to see in a real map: on MapsOfChaos E1M1 only Window Brightness 2 showed it (owner 10:44)
		double yaw = e.GetInt("sun.yaw") / 10.0, pitch = max(SUN_MIN_PITCH, e.GetInt("sun.pitch") / 10.0);
		eDir = (cos(yaw) * cos(pitch), sin(yaw) * cos(pitch), sin(pitch));
		eOn = eSun > 0.01 || eSpill > 0.01;
		if (!eOn) jWins.Clear();
	}

	// a texel of this sheet's floor that sky light may fall on: this floor, under a roof (a texel under open sky is
	// outdoors: the sky lights it already)
	bool WinTexel(int s, int idx, double px, double py)
	{
		int ok = gOk[idx];
		if (ok == -2) { ok = FloorOk(px, py, sOz[s]); gOk[idx] = ok; }
		if (ok != 1) return false;
		return level.PointInSector((px, py)).GetTexture(Sector.ceiling) != skyflatnum;
	}

	// stage 4: each window's spill; stage 5: the sun on every texel. Returns the work left this tic.
	int WindowStep(int s, int left)
	{
		if (jStage == 4)
		{
			while (left > 0)
			{
				if (jWinAt >= jWins.Size()) { jStage = 5; jWx = 0; jWy = 0; break; }
				int w = jWins[jWinAt];
				double bot, top;
				double open = Opening(w, bot, top);
				if (open < 12 || eSpill <= 0.01) { jWinAt++; continue; }
				double wz = (bot + top) / 2;
				double h = wz - sOz[s];
				if (h < 4) { jWinAt++; continue; }
				Vector2 a = (wAx[w], wAy[w]), b = (wBx[w], wBy[w]);
				Vector2 ab = b - a;
				double ab2 = ab dot ab;
				double half = sqrt(ab2) / 2;
				double R = min(WIN_REACH, 220 + half * 0.6 + open * 0.8);
				double str = eSpill * clamp(open / 96.0, 0.35, 1.2);
				while (left > 0)
				{
					left--;
					int idx = jWy * G + jWx;
					double px = sOx[s] + (jWx + 0.5) * TEXEL, py = sOy[s] - (jWy + 0.5) * TEXEL;
					if (++jWx >= G) { jWx = 0; if (++jWy >= G) { jWy = 0; jWinAt++; break; } }
					Vector2 p = (px, py);
					double t = clamp(((p - a) dot ab) / max(1.0, ab2), 0.0, 1.0);
					Vector2 q = a + ab * t;
					Vector2 dq = p - q;
					if (dq.x * wNx[w] + dq.y * wNy[w] <= 0) continue;           // behind the opening
					double d2 = (dq dot dq) + h * h;
					if (d2 >= R * R) continue;
					if (!WinTexel(s, idx, px, py)) continue;
					double qq = d2 / (R * R);
					double v = str * (1 - qq) * (1 - qq) * clamp(h / sqrt(d2) + 0.35, 0.0, 1.0);
					if (v < 0.01) continue;
					// in sight of the opening? (walls and pillars inside shadow the spill)
					Vector3 from = (q.x + wNx[w] * 2, q.y + wNy[w] * 2, wz);
					Vector3 to = (px, py, sOz[s] + 3);
					Vector3 dir = to - from;
					double len = dir.Length();
					left -= 3; traceN++;
					if (len > 6 && tracer.Trace(from, level.PointInSector(from.xy), dir / len, len, 0, 0, true) && tracer.Results.Distance < len - 5) continue;
					gR[idx] += v * eSkR; gG[idx] += v * eSkG; gB[idx] += v * eSkB;
				}
			}
			return left;
		}
		// stage 5: the sun
		if (eSun <= 0.01) { jStage = 1; jy = 0; return left; }
		while (left > 0)
		{
			left--;
			int idx = jWy * G + jWx;
			double px = sOx[s] + (jWx + 0.5) * TEXEL, py = sOy[s] - (jWy + 0.5) * TEXEL;
			bool last = false;
			if (++jWx >= G) { jWx = 0; if (++jWy >= G) last = true; }
			if (WinTexel(s, idx, px, py))
			{
				Vector3 from = (px, py, sOz[s] + 4);
				left -= 3; traceN++;
				sunTry++;
				bool hit = tracer.Trace(from, level.PointInSector(from.xy), eDir, 2048, TRACE_HitSky, 0, true);
				int ht = tracer.Results.HitType;
				if (ht >= 0 && ht < 8) sunWhat[ht]++;
				// sunlight when the line reaches the open: the sky itself, or whatever stops it out under the open sky (a
				// courtyard's far wall or its ground: Doom's open sky is only the ceiling plane, so a low sun meets the
				// yard's walls first). Anything that stops it under a roof is shade.
				Sector hs = tracer.Results.HitSector;
				bool open = ht == TRACE_HasHitSky || (!hit && ht == TRACE_HitNone)
					|| ((ht == TRACE_HitWall || ht == TRACE_HitFloor) && hs && hs.GetTexture(Sector.ceiling) == skyflatnum);
				if (open)
				{
					sunHit++;
					gR[idx] += eSun * eSuR; gG[idx] += eSun * eSuG; gB[idx] += eSun * eSuB;
				}
			}
			if (last) { jStage = 1; jy = 0; break; }
		}
		return left;
	}
}
