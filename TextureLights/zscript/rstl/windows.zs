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
	int sunYawAt, sunPitchAt;       // the sun's place (tenths of a degree) the window sheets were last worked out for

	// ---- the sheet being worked out: its windows, and the sky's state read when it started (not saved) ----
	transient Array<int> jWins;
	transient Array<double> jSun;       // for each of them: how much of the opening the sun reaches from outside (0: it stands on the room's side, or a wall hides it)
	transient int jWinAt, jWx, jWy;
	transient bool eOn;
	transient double eSkR, eSkG, eSkB, eSuR, eSuG, eSuB, eSun, eSpill;
	transient Vector3 eDir;
	transient int sunTry, sunHit, sunWhat[8];
	transient Service envSvc;
	transient bool envAsked;

	// ======================================================================================================
	// DOORS, and THE SKY'S LIGHT AS ITS OWN LAYER (the field only; owner 2026-12-18: "the light coming in only appears
	// once the door is fully open, and only goes away once fully closed. ideally it would fill and lessen with the
	// opening and closing")
	// ======================================================================================================
	// The sheets painted the sky's light in the sky's colour, as the doors stood when the sheet was worked out: a door
	// that moved meant working the sheet out again, a second or more late, and a door between the room and the opening
	// was never watched at all. In the field the sky's light is kept apart from the lamps', and as GEOMETRY only:
	//   - how much of the sky's spill each texel gets, and whether the sun reaches it, worked out AS IF EVERY DOOR WERE
	//     OPEN (a line of light that meets a door is carried on past it, if it passes under the door's open height);
	//   - which door that light came through.
	// What the sky is doing (its colour and strength, the sun's, a lightning flash) and how far each door stands open
	// are NUMBERS in a small canvas, RSTLHDR, written every tic (field.zs) and read by every surface's shader. So the
	// light follows a door as it moves, the day as it turns and a flash as it happens, and nothing is worked out or
	// painted again for any of them.
	Array<int> dSec;                    // the door sectors of this map (saved)
	Array<double> dFull;                // each one's ceiling when it is fully open
	bool doorsFound;
	transient Map<int, int> doorMap;     // sector index -> door + 1
	transient bool doorOfOk;
	transient Array<double> gSk, gSkTop, gSu;       // the sheet being worked out: the spill, its strongest part, the sun
	transient Array<int> gId;                       // the door that texel's light came through (door + 1; 0 none)
	transient int rDoor;                            // the door the last line of light passed (door + 1)
	int lastFieldMode;                              // 1 the field, 2 the sheets (0 not looked at yet)

	// Every sector a door special moves: the line's back sector (tag 0, the door you push), or every sector of its tag.
	void FindDoors()
	{
		doorsFound = true;
		dSec.Clear(); dFull.Clear(); doorMap.Clear();
		for (int i = 0; i < level.lines.Size(); i++)
		{
			Line l = level.lines[i];
			int sp = l.special;
			// Door_Close 10, Door_Open 11, Door_Raise 12, Door_LockedRaise 13, Door_WaitRaise 105, Door_WaitClose 106,
			// Generic_Door 202, Door_CloseWaitOpen 249 (the same list as RSQ Environment's door sounds)
			if (sp != 10 && sp != 11 && sp != 12 && sp != 13 && sp != 105 && sp != 106 && sp != 202 && sp != 249) continue;
			int tag = l.args[0];
			if (tag == 0) { if (l.backsector) AddDoor(l.backsector); continue; }
			let it = level.CreateSectorTagIterator(tag);
			int si;
			while ((si = it.Next()) >= 0) AddDoor(level.sectors[si]);
		}
		doorOfOk = true;
		if (rstl_debug) Console.Printf("RSTL doors: %d door sectors", dSec.Size());
	}

	void AddDoor(Sector s)
	{
		if (doorMap.CheckKey(s.Index()) || dSec.Size() >= 2000) return;
		double z; Vertex v;
		[z, v] = s.FindLowestCeilingSurrounding();
		double now = s.ceilingplane.ZatPoint(s.centerspot);
		dSec.Push(s.Index()); dFull.Push(max(now, z - 4));
		doorMap.Insert(s.Index(), dSec.Size());
	}

	// door + 1 of a sector, 0 if it is no door
	int DoorOf(Sector s)
	{
		if (!doorOfOk)
		{
			doorMap.Clear();
			for (int k = 0; k < dSec.Size(); k++) doorMap.Insert(dSec[k], k + 1);
			doorOfOk = true;
		}
		if (!s) return 0;
		int i = s.Index();
		return doorMap.CheckKey(i) ? doorMap.Get(i) : 0;
	}

	// how far door d stands open now, 0 to 1 (clearscope: the painter asks every tic)
	clearscope double DoorOpen(int d)
	{
		Sector s = level.sectors[dSec[d]];
		double f = s.floorplane.ZatPoint(s.centerspot), span = dFull[d] - f;
		if (span < 4) return 1;
		return clamp((s.ceilingplane.ZatPoint(s.centerspot) - f) / span, 0.0, 1.0);
	}

	// Does light get from one point to another, every door taken as open? A line stopped by a door (its face, or its
	// lowered ceiling) is carried on from the door's far side, if it passes under the door's open height. rDoor is the
	// first door passed.
	bool Reaches(Vector3 from, Vector3 to)
	{
		rDoor = 0;
		Vector3 dir = to - from;
		double len = dir.Length();
		if (len <= 6) return true;
		dir /= len;
		double at = 0;
		for (int hop = 0; hop < 4; hop++)
		{
			Vector3 p = from + dir * at;
			Sector ps = level.PointInSector(p.xy);
			int d = DoorOf(ps);
			if (d)
			{
				// inside a door: under its open height? then walk to its far side
				if (p.z >= dFull[d - 1] - 1 || p.z <= ps.floorplane.ZatPoint(p.xy)) return false;
				if (!rDoor) rDoor = d;
				bool gone = false;
				for (int k = 0; k < 48 && !gone; k++)
				{
					at += 4;
					if (at >= len - 5) return true;
					Vector3 q = from + dir * at;
					if (level.PointInSector(q.xy) != ps) gone = true;
					else if (q.z >= dFull[d - 1] - 1) return false;
				}
				if (!gone) return false;
				at += 1;
				continue;
			}
			double rest = len - at;
			if (rest <= 6) return true;
			if (!tracer.Trace(p, ps, dir, rest, 0, 0, true) || tracer.Results.Distance >= rest - 5) return true;
			// stopped. By a door?
			Sector hs = null;
			if (tracer.Results.HitType == TRACE_HitWall && tracer.Results.HitLine)
			{
				Line hl = tracer.Results.HitLine;
				if (DoorOf(hl.frontsector)) hs = hl.frontsector;
				else if (DoorOf(hl.backsector)) hs = hl.backsector;
			}
			else if (tracer.Results.HitType == TRACE_HitCeiling && DoorOf(tracer.Results.HitSector)) hs = tracer.Results.HitSector;
			if (!hs) return false;
			at += tracer.Results.Distance + 1.5;
			// just past the door's face: if that is not inside the door (the line met the door's far face from within
			// its neighbour), step until it is, a few units at most
			Vector3 pp = from + dir * at;
			for (int k = 0; k < 4 && level.PointInSector(pp.xy) != hs; k++) { at += 1.5; pp = from + dir * at; }
			if (level.PointInSector(pp.xy) != hs) return false;
		}
		return false;
	}

	// The same for the sun: from a floor texel toward the sun, every door taken as open. True: it gets out.
	bool SunReaches(Vector3 from)
	{
		rDoor = 0;
		double at = 0;
		for (int hop = 0; hop < 4; hop++)
		{
			Vector3 p = from + eDir * at;
			Sector ps = level.PointInSector(p.xy);
			int d = DoorOf(ps);
			if (d)
			{
				if (p.z >= dFull[d - 1] - 1) return false;
				if (!rDoor) rDoor = d;
				bool gone = false;
				for (int k = 0; k < 48 && !gone; k++)
				{
					at += 4;
					Vector3 q = from + eDir * at;
					if (level.PointInSector(q.xy) != ps) gone = true;
					else if (q.z >= dFull[d - 1] - 1) return false;
				}
				if (!gone) return false;
				at += 1;
				continue;
			}
			bool hit = tracer.Trace(p, ps, eDir, 2048 - at, TRACE_HitSky, 0, true);
			int ht = tracer.Results.HitType;
			if (hop == 0 && ht >= 0 && ht < 8) sunWhat[ht]++;
			Sector hsec = tracer.Results.HitSector;
			if (ht == TRACE_HasHitSky || (!hit && ht == TRACE_HitNone)) return true;
			Sector hs = null;
			if (ht == TRACE_HitWall && tracer.Results.HitLine)
			{
				Line hl = tracer.Results.HitLine;
				if (DoorOf(hl.frontsector)) hs = hl.frontsector;
				else if (DoorOf(hl.backsector)) hs = hl.backsector;
			}
			else if (ht == TRACE_HitCeiling && DoorOf(hsec)) hs = hsec;
			if (!hs) return (ht == TRACE_HitWall || ht == TRACE_HitFloor) && hsec && hsec.GetTexture(Sector.ceiling) == skyflatnum;
			at += tracer.Results.Distance + 1.5;
			Vector3 pp = from + eDir * at;
			for (int k = 0; k < 4 && level.PointInSector(pp.xy) != hs; k++) { at += 1.5; pp = from + eDir * at; }
			if (level.PointInSector(pp.xy) != hs) return false;
		}
		return false;
	}

	// An opening's bottom and top with its doors taken as fully open (the field works the sky's light out that way).
	double OpeningFull(int w, out double bot, out double top)
	{
		Line l = level.lines[wLine[w]];
		Vector2 m = l.v1.p + l.delta * 0.5;
		Sector a = l.frontsector, b = l.backsector;
		int da = DoorOf(a), db = DoorOf(b);
		bot = max(a.floorplane.ZatPoint(m), b.floorplane.ZatPoint(m));
		top = min(da ? dFull[da - 1] : a.ceilingplane.ZatPoint(m), db ? dFull[db - 1] : b.ceilingplane.ZatPoint(m));
		return max(0.0, top - bot);
	}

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
		if (!doorsFound) FindDoors();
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
		if (FieldMode()) OpeningFull(w, ob, ot); else Opening(w, ob, ot);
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
		// THE FIELD: the sky's colour and strength are numbers the shader reads (RSTLHDR), so only what changes the
		// GEOMETRY of the light asks for a new picture: the time or the kind of day (the sun moves), the weather's
		// light going on or off.
		// AND THE SUN MOVING BY THE CLOCK (owner 2026-12-19 05:27: "and that light source needs to move with our clock,
		// right? for time?"; found on the rig 12-19 with a four-minute day through a test room's window: the sun's
		// patch on the floor was worked out when dawn became day and day became dusk, three times a day, and stood
		// still between). The sun's place is geometry too: when it has moved 4 degrees round or up since the patch
		// was worked out, and 3 seconds have passed, the sheets are worked out again (Rework: the new picture takes
		// the old one's place in one go, nothing blinks).
		bool sunMoved = false;
		let es = Env();
		if (es && key >= 0 && FieldMode())
		{
			int sy = es.GetInt("sun.yaw"), sp = es.GetInt("sun.pitch");
			int dy = abs(sy - sunYawAt) % 3600; if (dy > 1800) dy = 3600 - dy;
			sunMoved = (dy >= 40 || abs(sp - sunPitchAt) >= 40) && level.maptime - envKeyAt >= 105 && es.GetInt("sun.strength") >= 50;
		}
		if (key != envKey && FieldMode() && !big && !sunMoved) { envKey = key; }
		if (sunMoved || (key != envKey && (big || level.maptime - envKeyAt >= 350)))
		{
			envKey = key; envKeyAt = level.maptime;
			if (es) { sunYawAt = es.GetInt("sun.yaw"); sunPitchAt = es.GetInt("sun.pitch"); }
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
			// THE FIELD: a door at the opening is a number in RSTLHDR, read every frame: nothing to work out again
			Line wl = level.lines[wLine[winWatch]];
			if (FieldMode() && (DoorOf(wl.frontsector) || DoorOf(wl.backsector))) continue;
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
		// a test: "netevent RSTLWave" starts the level-up wave's ring of light at the player
		if (e.Name ~== "RSTLWave" && players[e.Player].mo) Wave(players[e.Player].mo.pos.xy, 0xFFC020);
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
		if (FieldMode())
		{
			eOn = true;         // geometry only: the strengths are read by the shader
			if (gSk.Size() != G * G) { gSk.Resize(G * G); gSkTop.Resize(G * G); gSu.Resize(G * G); gId.Resize(G * G); }
			for (int q = 0; q < G * G; q++) { gSk[q] = 0; gSkTop[q] = 0; gSu[q] = 0; gId[q] = 0; }
		}
		if (!eOn) jWins.Clear();
		jSun.Clear();
		for (int k = 0; k < jWins.Size(); k++) jSun.Push(WinSun(jWins[k]));
	}

	// ONE SUN (owner 2026-12-19 05:25: "WE need a single source of light ourside, like, an incoming direction and angle,
	// here in this map light comes in from all windows equally at no angle"). The sun's patch on a floor is worked out
	// from the WINDOW: a floor texel is in the sun when the sun's ray from it passes through an opening the sun stands
	// outside of. So only the windows that face the sun throw a patch, the patch lies where the sun's angle puts it
	// (near the wall under a high sun, long across the room under a low one), and it moves as the day does (RSQ
	// Environment's Day Length). The older way sent a ray from every floor texel and asked whether it met the sky; in
	// real maps it almost never did (E1M1: "sun 0/96"), so every window gave only the sky's even light.
	// How much of an opening the sun reaches from outside: six rays from just outside it toward the sun.
	double WinSun(int w)
	{
		if (eDir.x * wNx[w] + eDir.y * wNy[w] > -0.06) return 0;
		double bot, top;
		if (OpeningFull(w, bot, top) < 12) return 0;
		if (!tracer) tracer = new("LineTracer");
		int ok = 0;
		for (int k = 0; k < 6; k++)
		{
			double t = 0.2 + 0.3 * (k % 3), hz = bot + (top - bot) * (k < 3 ? 0.3 : 0.75);
			Vector3 from = (wAx[w] + (wBx[w] - wAx[w]) * t - wNx[w] * 5, wAy[w] + (wBy[w] - wAy[w]) * t - wNy[w] * 5, hz);
			bool hit = tracer.Trace(from, level.PointInSector(from.xy), eDir, 2048, TRACE_HitSky, 0, true);
			int ht = tracer.Results.HitType;
			Sector hsec = tracer.Results.HitSector;
			if (ht == TRACE_HasHitSky || (!hit && ht == TRACE_HitNone)) ok++;
			else if ((ht == TRACE_HitWall || ht == TRACE_HitFloor) && hsec && hsec.GetTexture(Sector.ceiling) == skyflatnum && tracer.Results.Distance > 96) ok++;
		}
		return ok / 6.0;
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
				bool fld = FieldMode();
				double open = fld ? OpeningFull(w, bot, top) : Opening(w, bot, top);
				if (open < 12 || (!fld && eSpill <= 0.01)) { jWinAt++; continue; }
				double wz = (bot + top) / 2;
				double h = wz - sOz[s];
				if (h < 4) { jWinAt++; continue; }
				Vector2 a = (wAx[w], wAy[w]), b = (wBx[w], wBy[w]);
				Vector2 ab = b - a;
				double ab2 = ab dot ab;
				double half = sqrt(ab2) / 2;
				double R = min(WIN_REACH, 220 + half * 0.6 + open * 0.8);
				double str = (fld ? 1.0 : eSpill) * clamp(open / 96.0, 0.35, 1.2);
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
					// UNDER A WINDOWSILL IT IS DARK (owner 2026-12-19 04:25: "since there is kind of a windowsil should it
					// not have a dark patch near the wall before lighting up"). From the floor, whatever stands between
					// this spot and the opening hides the low part of the sky in it: the sill, or the edge of a ledge the
					// window is set back on (E1M1's start room: a ledge 24 high and 32 deep; the first try measured from
					// the opening itself, 32 units behind the wall the player sees, and changed nothing). So the floor is
					// walked from the opening toward this spot, 64 units of it, and the steepest edge on the way says how
					// high the eye must look to clear it. Of the strip of sky between that and the lintel, as a floor
					// takes it (by the sine squared of its height), this much is left: nothing at the foot of the wall,
					// nearly all of it a few steps into the room. A door has no sill: its light starts at the threshold.
					double lint = top - sOz[s];
					if (lint > 4 && rstl_silltest == 0)
					{
						double dd = sqrt(dq dot dq);
						double tl = max(0.0, (bot - sOz[s]) / max(dd, 1.0));
						Vector2 u = dq / max(dd, 0.001);
						for (double g = 3; g < min(dd - 2, 66.0); g += 6)
						{
							Vector2 c = q + u * g;
							double f = level.PointInSector(c).floorplane.ZatPoint(c) - sOz[s];
							if (f > 2) tl = max(tl, f / (dd - g));
						}
						if (tl > 0)
						{
							double th = lint / max(dd, 1.0);
							// (to the power 2.5: the field's light is squeezed toward full where it is strong, RF_Sky's
							// soft shoulder, and the true ramp vanished in it: measured on the rig, a fifth darker and
							// no more. This puts the dark strip back where the eye expects it: about 25 units of
							// shadow under a 24-unit sill, full light some 60 units out.)
							double k = clamp(1.0 - (tl * tl / (1 + tl * tl)) / max(th * th / (1 + th * th), 0.0001), 0.0, 1.0);
							v *= k * k * sqrt(k);
							left--;
						}
					}
					if (v < 0.01) continue;
					// in sight of the opening? (walls and pillars inside shadow the spill)
					Vector3 from = (q.x + wNx[w] * 2, q.y + wNy[w] * 2, wz);
					Vector3 to = (px, py, sOz[s] + 3);
					Vector3 dir = to - from;
					double len = dir.Length();
					left -= 3; traceN++;
					if (fld)
					{
						if (!Reaches(from, to)) continue;
						gSk[idx] += v;
						if (v > gSkTop[idx]) { gSkTop[idx] = v; if (gSu[idx] <= 0 || rDoor) gId[idx] = rDoor; }
						continue;
					}
					if (len > 6 && tracer.Trace(from, level.PointInSector(from.xy), dir / len, len, 0, 0, true) && tracer.Results.Distance < len - 5) continue;
					gR[idx] += v * eSkR; gG[idx] += v * eSkG; gB[idx] += v * eSkB;
				}
			}
			return left;
		}
		// stage 5: the sun
		bool fld5 = FieldMode();
		if (eSun <= 0.01 && !fld5) { jStage = 1; jy = 0; return left; }
		while (left > 0)
		{
			left--;
			int idx = jWy * G + jWx;
			double px = sOx[s] + (jWx + 0.5) * TEXEL, py = sOy[s] - (jWy + 0.5) * TEXEL;
			bool last = false;
			if (++jWx >= G) { jWx = 0; if (++jWy >= G) last = true; }
			if (fld5 && WinTexel(s, idx, px, py))
			{
				sunTry++;
				double best = 0; int bestDoor = 0;
				Vector2 sd = eDir.xy;
				for (int k = 0; k < jWins.Size() && k < jSun.Size(); k++)
				{
					if (jSun[k] <= 0) continue;
					int w = jWins[k];
					Vector2 a = (wAx[w], wAy[w]), e = (wBx[w] - wAx[w], wBy[w] - wAy[w]);
					double den = sd.x * e.y - sd.y * e.x;
					if (abs(den) < 0.0001) continue;
					double bot, top;
					OpeningFull(w, bot, top);
					// four spots of the texel: a texel on the patch's edge is partly lit, so the edge is soft
					int inN = 0; double us = 0, zs = 0;
					for (int q = 0; q < 4; q++)
					{
						Vector2 r = a - (px + ((q & 1) ? 4 : -4), py + ((q & 2) ? 4 : -4));
						double t = (r.x * e.y - r.y * e.x) / den, u = (r.x * sd.y - r.y * sd.x) / den;
						if (t <= 0 || u < 0 || u > 1) continue;
						double z = sOz[s] + 2 + t * eDir.z;
						if (z < bot || z > top) continue;
						inN++; us = u; zs = z;
					}
					if (!inN) continue;
					left -= 3; traceN++;
					// nothing inside the room between the opening and this spot (a pillar shades its patch)
					if (!Reaches((a.x + e.x * us + wNx[w] * 2, a.y + e.y * us + wNy[w] * 2, zs), (px, py, sOz[s] + 3))) continue;
					double v = jSun[k] * inN / 4.0;
					if (v > best) { best = v; bestDoor = rDoor; }
				}
				if (best > 0)
				{
					sunHit++;
					gSu[idx] = max(gSu[idx], best);
					if (bestDoor || gSkTop[idx] < 0.3) gId[idx] = bestDoor;
				}
			}
			else if (!fld5 && WinTexel(s, idx, px, py))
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
