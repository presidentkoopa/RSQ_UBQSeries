// RSQ Texture Lights: SOFT ROOM LIGHT (FIELD, experimental, 2026-12-18).
//
// Owner 2026-12-18 13:30, E1M1's computer room: "the ceiling is still off. could we somehow fade the edges there? and
// those red ceiling lights on the lowered part of the ceiling, below the displays, should they be 'casting' a column
// of light down?"
//
// WHAT WAS WRONG. Doom lights a room by its sector: a mapper who wants light under a fixture makes a small sector there
// at light 255 in a room at 128. The engine draws exactly that: a bright polygon with a knife edge, white whatever
// colour the lamps over it are.
//
// WHAT THIS DOES. A sector clearly brighter than a neighbour is a BRIGHT ROOM (touching ones of about the same light
// are one group). What it has OVER the light round it is given a profile across its edge instead of a step: RM_K0
// of it at the edge, back to all of it a short way inside, and dying away outside to nothing at the distance
// Room Light Reach (RM_K0 * (1 - distance / reach) squared). A line is traced from the edge to each spot outside: light does
// not soak through walls.
// (Brightness, not light level: Doom's light equation is steep. A room at 159 next to one at 32 is mid grey beside
// black, and three quarters of 159 is already nearly black. The first try faded the level and the pools shrank to
// nothing; rig, E1M1's computer room.) If the group has a lamp flat from the table (TLITE..., a lit floor), the profile carries the
// lamp's colour, inside the sector too: red lamps over a spot make the spot red.
//
// The profile is one more canvas of the field, RSTLRML, 16 units a texel like the rest:
//   red    how much of the group's brightness the spot gets, 0 to 1 (0: nothing to say)
//   green  the group's number (1..255): RSTLHDR row 2 holds its colour times how bright it is NOW against when it
//          was worked out (a strobing fixture's skirt strobes with it, with no repaint), row 3 the light round it,
//          how high its ceiling lamps hang (what is above them takes the light without the colour) and its own light level
//   blue   255: this texel is inside the group
// Each surface's shader (tools/field/field.glsl RF_Room) works out the group's brightness at that pixel with the
// engine's own light equation, takes that share of it, and adds or takes the difference from its own sector's light
// through the slot a brightmap uses: so the two sides of the edge meet.
//
// Nothing here is saved or changes the game: the map's sectors are not touched.

extend class RSTL_Handler
{
	const RM_K0 = 0.85;             // a bright room's brightness at its own edge, as a part of all of it
	const RM_EDGE = 0.75;           // a neighbour this much darker (in light level) makes an edge
	const RM_IN = 20.0;             // ... and the distance inside the edge over which it comes back to full
	const RM_WORK = 2500;           // texel sums a tic (a sector asked counts 2, a trace 4)

	transient bool rmBuilt;
	transient Array<int> rmRoom, rmSRoom;      // how many runs, how many rooms fit in each cell's place (sheets.zs StoreRuns)
	transient int rmSerial;         // goes up with every picture and every new set of rooms
	transient int rmBuildN;         // how many times the rooms were found (the painter paints their numbers again)
	transient Array<int> rmSecG, rmBase;                    // per sector: its group + 1; its light when the rooms were found
	transient Array<int> rmPeak;                            // ... the most light it showed over the second before that
	transient int rmWatch;                                  // tics of that second still to go (0: not watching)
	transient Array<int> rmGL, rmGA, rmGCol, rmGZ, rmGSec;  // per group: light, the darkest light round it, lamp colour (0 none), ceiling lamp height code, a sector of it
	transient Array<double> rmGx0, rmGy0, rmGx1, rmGy1;
	transient Array<double> rmEx, rmEy, rmEdx, rmEdy;       // its edges toward darker rooms
	transient Array<int> rmEg, rmEs;                        // ... their group, and the sector inside
	// the pictures, a 512-unit cell each
	transient Array<int> rmTKey, rmTCx, rmTCy, rmTState, rmTVer, rmTFirst, rmTCount;
	transient Array<int> rmTSum, rmTSecFirst, rmTSecCount, rmTSecs;       // a cell's sectors and their heights as one number (a lift moved?)
	transient Array<int> rmPos, rmCol;
	transient Map<int, int> rmTMap;
	// the cell being worked out
	transient int rmJob;            // cell + 1
	transient int rmStage, rmAt;
	transient Array<int> rmJE;
	transient Array<double> rmV, rmD, rmPx, rmPy;
	transient Array<int> rmBe, rmOut;
	transient bool rmJTint;
	transient double rmSoft;

	void RoomClear()
	{
		rmBuilt = false; rmJob = 0; rmWatch = 0;
		rmSecG.Clear(); rmBase.Clear();
		rmGL.Clear(); rmGA.Clear(); rmGCol.Clear(); rmGZ.Clear(); rmGSec.Clear();
		rmGx0.Clear(); rmGy0.Clear(); rmGx1.Clear(); rmGy1.Clear();
		rmEx.Clear(); rmEy.Clear(); rmEdx.Clear(); rmEdy.Clear(); rmEg.Clear(); rmEs.Clear();
		rmTKey.Clear(); rmTCx.Clear(); rmTCy.Clear(); rmTState.Clear(); rmTVer.Clear(); rmTFirst.Clear(); rmTCount.Clear();
		rmTSum.Clear(); rmTSecFirst.Clear(); rmTSecCount.Clear(); rmTSecs.Clear();
		rmPos.Clear(); rmCol.Clear(); rmTMap.Clear(); rmRoom.Clear(); rmSRoom.Clear();
		rmSerial++; giveN++;
	}

	static bool RoomShut(Sector o)
	{
		return o.ceilingplane.ZatPoint(o.centerspot) - o.floorplane.ZatPoint(o.centerspot) < 2;
	}

	// DOORS (tenth build; owner 16:11 "please continue on soft room light"). A shut door used to be a wall to all this:
	// a bright room behind it threw nothing into the corridor, open or shut. Now a door sector is never a wall here. The
	// line from a bright room's edge to a spot outside is walked with the windows' door-aware walk (windows.zs Reaches):
	// if it passes a door, the texel keeps the door's number (blue), and the shader lets that much of the light through
	// as the door stands open (RSTLHDR row 1, the same numbers the sky's light uses). No repaint when a door moves.
	bool RoomWall(Sector o)
	{
		return RoomShut(o) && !DoorOf(o);
	}

	double RoomReach(int g)
	{
		return rmGL[g] ? rmSoft : rmSoft * 1.35;        // a pool's light runs a little farther
	}

	// POOLS (sixth-and-a-half build; the plan: "liquids throw their colour on the floor and walls round the pool").
	// A sector whose FLOOR is a lit flat of the table (nukage, lava, blood, water, a lit floor panel) is a pool: touching
	// ones with the same floor are one group, with light 0 as its mark. It has the same skirt as a bright room, but what
	// it throws is its own colour at a strength of its own, not a share of its room's brightness: a pool glows in the
	// dark. Its colour is the sector's floor glow when Glow In The Dark has given it one (so it pulses with the liquid),
	// else the table's (field.zs HeaderPaint). The shader makes it swim: spirals out of springs in the pool (field.glsl RF_Room).
	// edges are ranked by light level times share; a pool counts as a room at 140
	int RoomRank(int g) { return rmGL[g] ? rmGL[g] : 140; }

	// The bright rooms of the map as it is lit now.
	void RoomBuild()
	{
		RoomClear();
		if (!doorsFound) FindDoors();
		int n = level.sectors.Size();
		rmSecG.Resize(n); rmBase.Resize(n);
		rmSoft = clamp(rstl_roomsoft, 32, 256);
		Array<int> em; em.Resize(n);
		// the sky's rooms are the windows' business (windows.zs), when there is weather to light them by
		bool noSky = rstl_windows && Env() != null;
		for (int s = 0; s < n; s++)
		{
			Sector sec = level.sectors[s];
			// a strobing or flickering fixture counts at its brightest (RoomWatch); how bright it is at any moment is
			// the painter's business (field.zs HeaderPaint)
			int ll = clamp(sec.lightlevel, 0, 255);
			if (s < rmPeak.Size() && rmPeak[s] > ll) ll = rmPeak[s];
			rmBase[s] = ll; rmSecG[s] = 0; em[s] = 0;
			if (ll < 40 || RoomShut(sec)) continue;
			if (noSky && sec.GetTexture(Sector.ceiling) == skyflatnum) continue;
			for (int k = 0; k < sec.lines.Size(); k++)
			{
				Line l = sec.lines[k];
				if (!l.backsector || l.frontsector == l.backsector) continue;
				Sector o = l.frontsector == sec ? l.backsector : l.frontsector;
				if (RoomWall(o)) continue;
				int ol = clamp(o.lightlevel, 0, 255), oi = o.Index();
				if (oi < rmPeak.Size() && rmPeak[oi] > ol) ol = rmPeak[oi];
				if (ol <= ll * RM_EDGE - 2) { em[s] = 1; break; }
			}
		}
		Array<int> stack;
		// the pools first: a pool is never part of a bright room
		for (int s = 0; s < n && rstl_liquid; s++)
		{
			Sector sec = level.sectors[s];
			if (rmSecG[s] || RoomShut(sec) || sec.floorplane.isSlope()) continue;
			TextureID ft = sec.GetTexture(Sector.floor);
			int row = Slot(ft);
			if (row < 0 || ft == skyflatnum) continue;
			int g = rmGL.Size();
			rmGL.Push(0); rmGA.Push(0); rmGCol.Push(hsCol[tbFirst[row]] & 0xFFFFFF); rmGSec.Push(s);
			rmGZ.Push(clamp(int(floor(sec.floorplane.ZatPoint(sec.centerspot) / 8.0)) + 128, 0, 254));
			rmGx0.Push(1e9); rmGy0.Push(1e9); rmGx1.Push(-1e9); rmGy1.Push(-1e9);
			stack.Clear(); stack.Push(s); rmSecG[s] = g + 1;
			while (stack.Size())
			{
				int m = stack[stack.Size() - 1]; stack.Pop();
				Sector ms = level.sectors[m];
				for (int k = 0; k < ms.lines.Size(); k++)
				{
					Line l = ms.lines[k];
					if (!l.backsector || l.frontsector == l.backsector) continue;
					Sector os = l.frontsector == ms ? l.backsector : l.frontsector;
					int oi = os.Index();
					if (!rmSecG[oi] && os.GetTexture(Sector.floor) == ft && !RoomShut(os) && !os.floorplane.isSlope()) { rmSecG[oi] = g + 1; stack.Push(oi); }
				}
			}
		}
		int pools = rmGL.Size();
		for (int s = 0; s < n; s++)
		{
			if (!em[s] || rmSecG[s]) continue;
			int g = rmGL.Size();
			rmGL.Push(0); rmGA.Push(255); rmGCol.Push(0); rmGZ.Push(255); rmGSec.Push(s);
			rmGx0.Push(1e9); rmGy0.Push(1e9); rmGx1.Push(-1e9); rmGy1.Push(-1e9);
			stack.Clear(); stack.Push(s); rmSecG[s] = g + 1;
			while (stack.Size())
			{
				int m = stack[stack.Size() - 1]; stack.Pop();
				Sector ms = level.sectors[m];
				if (rmBase[m] > rmGL[g]) rmGL[g] = rmBase[m];
				for (int k = 0; k < ms.lines.Size(); k++)
				{
					Line l = ms.lines[k];
					if (!l.backsector || l.frontsector == l.backsector) continue;
					Sector os = l.frontsector == ms ? l.backsector : l.frontsector;
					int oi = os.Index();
					if (!rmSecG[oi] && abs(rmBase[oi] - rmBase[s]) <= 12 && !RoomWall(os) && !(noSky && os.GetTexture(Sector.ceiling) == skyflatnum)) { rmSecG[oi] = g + 1; stack.Push(oi); }
				}
			}
		}
		for (int s = 0; s < n; s++)
		{
			int g = rmSecG[s] - 1;
			if (g < 0) continue;
			Sector sec = level.sectors[s];
			for (int k = 0; k < sec.lines.Size(); k++)
			{
				Line l = sec.lines[k];
				// every line of the group stretches its box (the lamp colour fills the whole group)
				rmGx0[g] = min(rmGx0[g], min(l.v1.p.x, l.v2.p.x)); rmGx1[g] = max(rmGx1[g], max(l.v1.p.x, l.v2.p.x));
				rmGy0[g] = min(rmGy0[g], min(l.v1.p.y, l.v2.p.y)); rmGy1[g] = max(rmGy1[g], max(l.v1.p.y, l.v2.p.y));
				if (!l.backsector || l.frontsector == l.backsector) continue;
				Sector o = l.frontsector == sec ? l.backsector : l.frontsector;
				int oi = o.Index();
				if (rmSecG[oi] == g + 1 || RoomWall(o) || (rmGL[g] && rmBase[oi] > rmGL[g] * RM_EDGE - 2)) continue;
				rmEx.Push(l.v1.p.x); rmEy.Push(l.v1.p.y); rmEdx.Push(l.delta.x); rmEdy.Push(l.delta.y); rmEg.Push(g); rmEs.Push(s);
				if (rmBase[oi] < rmGA[g]) rmGA[g] = rmBase[oi];
			}
		}
		// A group's colour is its lamp flats' (the table's, not the map's lamps: those are thinned, and two fixtures side
		// by side would differ), a ceiling's before a floor's; and how high its ceiling lamps hang.
		for (int s = 0; s < n; s++)
		{
			int g = rmSecG[s] - 1;
			if (g < 0 || !rmGL[g]) continue;
			Sector sec = level.sectors[s];
			int row = Slot(sec.GetTexture(Sector.ceiling));
			if (row >= 0 && sec.GetTexture(Sector.ceiling) != skyflatnum)
			{
				if (!rmGCol[g] || rmGZ[g] == 255) rmGCol[g] = hsCol[tbFirst[row]] & 0xFFFFFF;
				int zq = clamp(int(floor(sec.ceilingplane.ZatPoint(sec.centerspot) / 8.0)) + 128, 0, 254);
				if (zq < rmGZ[g]) rmGZ[g] = zq;
				continue;
			}
			row = Slot(sec.GetTexture(Sector.floor));
			if (row >= 0 && !rmGCol[g]) rmGCol[g] = hsCol[tbFirst[row]] & 0xFFFFFF;
		}
		rmBuilt = true; rmBuildN++;
		if (rstl_debug)
		{
			Console.Printf("RSTL rooms: %d pools, %d bright groups, %d edges (softness %.0f)", pools, rmGL.Size() - pools, rmEx.Size(), rmSoft);
			for (int g = 0; g < rmGL.Size() && g < 40; g++)
				Console.Printf("RSTL room group %d: reach %.1f soft %.1f sector %d light %d round %d colour %06x lampz %d box %.0f %.0f %.0f %.0f", g + 1, RoomReach(g), rmSoft, rmGSec[g], rmGL[g], rmGA[g], rmGCol[g], rmGZ[g], rmGx0[g], rmGy0[g], rmGx1[g], rmGy1[g]);
		}
	}

	// Has the map's light moved as a whole (DarkDoom's settings, night indoors)? Then the rooms are found again.
	// A strobing fixture is a few sectors, not a quarter of the map.
	bool RoomMoved()
	{
		int n = level.sectors.Size();
		if (rmBase.Size() != n) return true;
		if (rmSoft != clamp(rstl_roomsoft, 32, 256)) return true;
		int moved = 0;
		for (int s = 0; s < n; s++) if (abs(clamp(level.sectors[s].lightlevel, 0, 255) - rmBase[s]) > 8) moved++;
		return moved * 4 > n;
	}

	// Every sector's light is watched for a second before the rooms are found: the most it showed is its light.
	void RoomWatch()
	{
		int n = level.sectors.Size();
		if (rmPeak.Size() != n) { rmPeak.Resize(n); for (int s = 0; s < n; s++) rmPeak[s] = 0; }
		for (int s = 0; s < n; s++)
		{
			int ll = clamp(level.sectors[s].lightlevel, 0, 255);
			if (ll > rmPeak[s]) rmPeak[s] = ll;
		}
		if (--rmWatch <= 0) { rmWatch = 0; RoomBuild(); }
	}

	// LIFTS AND MOVING FLOORS (owner 16:26: "a lift or moving floor between a bright room and the spot it lights"). The
	// skirt is traced once. A cell's sectors' heights are summed (doors left out: the shader opens and shuts those);
	// when the sum has changed, the cell is worked out again as the map now stands, its old picture up until then.
	int RoomSum(int t)
	{
		int sum = 0;
		for (int k = 0; k < rmTSecCount[t]; k++)
		{
			Sector s = level.sectors[rmTSecs[rmTSecFirst[t] + k]];
			if (DoorOf(s)) continue;
			sum = sum * 31 + int(s.floorplane.ZatPoint(s.centerspot) * 4) + int(s.ceilingplane.ZatPoint(s.centerspot) * 4) * 7;
		}
		return sum;
	}

	void RoomTick()
	{
		if (!rstl_room || !FieldMode())
		{
			if (rmBuilt) RoomClear();
			return;
		}
		if (rmWatch > 0) { RoomWatch(); return; }
		if (!rmBuilt)
		{
			// (not before tic 4: DarkDoom darkens the map as it loads)
			if (level.maptime >= 4) { rmPeak.Clear(); rmWatch = 36; }
			return;
		}
		// the old pictures stay up while the light is watched again
		if (level.maptime % 35 == 23 && RoomMoved()) { rmPeak.Clear(); rmWatch = 36; return; }
		if (!tracer) tracer = new("LineTracer");
		if (level.maptime % 35 == 5)
			for (int t = 0; t < rmTKey.Size(); t++)
				if (rmTState[t] == 1 && rmTSecCount[t] && t != rmJob - 1 && RoomSum(t) != rmTSum[t]) { rmTState[t] = 0; giveN++; rmTSum[t] = RoomSum(t); }
		if (!rmJob) RoomGive();
		if (rmJob) RoomStep();
	}

	// The nearest cell to a player that has no picture yet.
	transient int rmIdle, rmIdleN;
	void RoomGive()
	{
		int cells = PlayerCells(SHEET);
		if (rmIdle == cells && rmIdleN == giveN + 1) return;
		int best = 1000, bx = 0, by = 0, bt = -1;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			Vector3 pp = players[p].mo.pos;
			int pcx = int(floor(pp.x / SHEET)), pcy = int(floor(pp.y / SHEET));
			for (int dy = -3; dy <= 3; dy++)
				for (int dx = -3; dx <= 3; dx++)
				{
					int d = dx * dx + dy * dy;
					if (d >= best) continue;
					int key = ((pcx + dx + 128) & 255) | (((pcy + dy + 128) & 255) << 8);
					int tt = -1;
					if (rmTMap.CheckKey(key)) { tt = rmTMap.Get(key); if (rmTState[tt]) continue; }      // done; state 0: to be worked out (again)
					best = d; bx = pcx + dx; by = pcy + dy; bt = tt;
				}
		}
		if (best >= 1000) { rmIdle = cells; rmIdleN = giveN + 1; return; }
		if (bt >= 0) { rmJob = bt + 1; rmStage = 0; rmAt = 0; return; }
		int t = rmTKey.Size();
		int key = ((bx + 128) & 255) | (((by + 128) & 255) << 8);
		rmTKey.Push(key); rmTCx.Push(bx); rmTCy.Push(by); rmTState.Push(0); rmTVer.Push(0); rmTFirst.Push(0); rmTCount.Push(0);
		rmTSum.Push(0); rmTSecFirst.Push(0); rmTSecCount.Push(0);
		rmTMap.Insert(key, t);
		rmJob = t + 1; rmStage = 0; rmAt = 0;
	}

	// red: the share in 4s, and its lowest bit says "inside the group"; green: the group; blue: the door the light passed (door + 1)
	static int RoomPack(double share, int g, bool inside, int door = 0)
	{
		int r = min(252, (clamp(int(share * 255), 4, 255) + 3) & ~3) | (inside ? 1 : 0);
		return 0xFF000000 | (r << 16) | (((g % 255) + 1) << 8) | clamp(door, 0, 255);
	}

	// (ZScript's names do not tell g from G, the texels a side: no local here may be called g.)
	void RoomStep()
	{
		int t = rmJob - 1, left = RM_WORK;
		double x0 = rmTCx[t] * SHEET, y1 = (rmTCy[t] + 1) * SHEET, x1 = x0 + SHEET, y0 = y1 - SHEET;
		if (rmStage == 0)
		{
			rmJE.Clear(); rmJTint = false;
			for (int e = 0; e < rmEx.Size(); e++)
			{
				double r = RoomReach(rmEg[e]);
				double ax = rmEx[e], ay = rmEy[e], bx = ax + rmEdx[e], by = ay + rmEdy[e];
				if (max(ax, bx) + r < x0 || min(ax, bx) - r > x1 || max(ay, by) + r < y0 || min(ay, by) - r > y1) continue;
				rmJE.Push(e);
			}
			for (int gi = 0; gi < rmGL.Size(); gi++)
				if (rmGCol[gi] && rmGL[gi] && rmGx1[gi] >= x0 && rmGx0[gi] <= x1 && rmGy1[gi] >= y0 && rmGy0[gi] <= y1) rmJTint = true;
			if (!rmJE.Size() && !rmJTint) { rmTState[t] = 1; rmTCount[t] = 0; rmSerial++; rmJob = 0; return; }       // nothing bright near: an empty picture (the serial: the painter's list, field.zs NearList)
			if (rmV.Size() != G * G) { rmV.Resize(G * G); rmD.Resize(G * G); rmPx.Resize(G * G); rmPy.Resize(G * G); rmBe.Resize(G * G); rmOut.Resize(G * G); }
			for (int k = 0; k < G * G; k++) { rmV[k] = 0; rmBe[k] = 0; rmOut[k] = 0; }
			rmStage = 1; rmAt = 0;
			return;
		}
		if (rmStage == 1)
		{
			// every edge in reach: what its light would be on each texel near it, the strongest kept
			while (left > 0 && rmAt < rmJE.Size())
			{
				int e = rmJE[rmAt++], gi = rmEg[e];
				double r = RoomReach(gi), top = RoomRank(gi) * RM_K0;
				double ax = rmEx[e], ay = rmEy[e], dx = rmEdx[e], dy = rmEdy[e], bx = ax + dx, by = ay + dy;
				double l2 = max(1.0, dx * dx + dy * dy);
				int i0 = max(0, int(floor((min(ax, bx) - r - x0) / TEXEL))), i1 = min(G - 1, int(floor((max(ax, bx) + r - x0) / TEXEL)));
				int j0 = max(0, int(floor((y1 - max(ay, by) - r) / TEXEL))), j1 = min(G - 1, int(floor((y1 - min(ay, by) + r) / TEXEL)));
				for (int j = j0; j <= j1; j++)
				{
					double py = y1 - (j + 0.5) * TEXEL;
					for (int i = i0; i <= i1; i++)
					{
						double px = x0 + (i + 0.5) * TEXEL;
						double u = clamp(((px - ax) * dx + (py - ay) * dy) / l2, 0.0, 1.0);
						double qx = ax + dx * u, qy = ay + dy * u;
						double d2 = (px - qx) * (px - qx) + (py - qy) * (py - qy);
						left--;
						if (d2 > r * r) continue;
						double d = sqrt(d2), v = top * (1 - d / r) * (1 - d / r);
						int idx = j * G + i;
						if (v <= rmV[idx]) continue;
						rmV[idx] = v; rmD[idx] = d; rmPx[idx] = qx; rmPy[idx] = qy; rmBe[idx] = e + 1;
					}
				}
			}
			if (rmAt >= rmJE.Size()) { rmStage = 2; rmAt = 0; }
			return;
		}
		if (rmStage == 2)
		{
			// each texel: inside the group (its own profile), outside and in sight of the edge (the skirt), or nothing
			while (left > 0 && rmAt < G * G)
			{
				int idx = rmAt++;
				int e = rmBe[idx] - 1;
				if (e < 0 && !rmJTint) continue;
				double px = x0 + (idx % G + 0.5) * TEXEL, py = y1 - (idx / G + 0.5) * TEXEL;
				Sector sec = level.PointInSector((px, py));
				int si = sec.Index(), sg = rmSecG[si] - 1;
				double fz = sec.floorplane.ZatPoint((px, py));
				bool inl = level.IsPointInLevel((px, py, fz + 1));
				left -= 2;
				if (e < 0)
				{
					if (inl && sg >= 0 && rmGCol[sg] && rmGL[sg]) rmOut[idx] = RoomPack(1.0, sg, true);      // deep inside a coloured bright room
					continue;
				}
				if (!inl) { rmOut[idx] = 1; continue; }          // in a wall: it takes its neighbours' light below
				int gi = rmEg[e];
				if (sg == gi) { rmOut[idx] = RoomPack(rmGL[gi] ? 1.0 - (1.0 - RM_K0) * exp(-rmD[idx] / RM_IN) : RM_K0, gi, true); continue; }
				// a spot as bright as the group already, or inside another group that is: nothing to add
				if (rmGL[gi] && rmBase[si] >= rmGL[gi] - 12)
				{
					if (sg >= 0 && rmGCol[sg] && rmGL[sg]) rmOut[idx] = RoomPack(1.0, sg, true);
					continue;
				}
				double len = rmD[idx];
				Sector ms = level.sectors[rmEs[e]];
				int door = DoorOf(ms);                           // the edge is a door's own far side: its light is the door's to let out
				if (len > 6)
				{
					Vector2 q = (rmPx[idx], rmPy[idx]);
					double mc = door ? dFull[door - 1] : ms.ceilingplane.ZatPoint(q);
					double lo = max(fz, ms.floorplane.ZatPoint(q)), hi = min(sec.ceilingplane.ZatPoint((px, py)), mc);
					if (hi - lo < 4) continue;                   // no gap between the two at all
					double zz = min(lo + 20, hi - 2);
					left -= 4; traceN++;
					if (!Reaches((q.x + (px - q.x) / len * 2, q.y + (py - q.y) / len * 2, zz), (px, py, zz))) continue;
					if (rDoor) door = rDoor;
				}
				rmOut[idx] = RoomPack(rmV[idx] / RoomRank(gi), gi, false, door);
			}
			if (rmAt >= G * G) rmStage = 3;
			return;
		}
		// a texel hidden in a wall takes the brightest lit texel beside it, so the smoothing runs up to the wall
		for (int y = 0; y < G; y++)
			for (int x = 0; x < G; x++)
			{
				int idx = y * G + x;
				if (rmOut[idx] != 1) continue;
				int bestv = 0, bestc = 0;
				for (int ny = max(0, y - 1); ny <= min(G - 1, y + 1); ny++)
					for (int nx = max(0, x - 1); nx <= min(G - 1, x + 1); nx++)
					{
						int c = rmOut[ny * G + nx];
						if (c == 1 || c == 0) continue;
						int v = (c >> 16) & 255;
						if (v > bestv) { bestv = v; bestc = c; }
					}
				rmBe[idx] = bestc;          // kept aside: a filled texel is not a source for the next one
			}
		tPos.Clear(); tCol.Clear();
		for (int y = 0; y < G; y++)
		{
			int xs = 0, last = 0;
			for (int x = 0; x <= G; x++)
			{
				int col = 0;
				if (x < G)
				{
					int idx = y * G + x;
					col = rmOut[idx] == 1 ? rmBe[idx] : rmOut[idx];
				}
				if (col != last)
				{
					if (last) RunPut(tPos, tCol, 0, xs, x, y, last);
					xs = x; last = col;
				}
			}
		}
		int n = tPos.Size();
		while (rmRoom.Size() < rmTKey.Size()) { rmRoom.Push(0); rmSRoom.Push(0); }
		rmTFirst[t] = StoreRuns(rmPos, rmCol, rmTFirst[t], rmRoom[t]); rmRoom[t] = max(rmRoom[t], n);
		rmTCount[t] = n; rmTVer[t] = ++rmSerial; rmTState[t] = 1;
		// the sectors this cell's light was worked out through, for RoomSum
		tSecs.Clear();
		for (int y = 0; y < G; y += 2)
			for (int x = 0; x < G; x += 2)
			{
				int si = level.PointInSector((x0 + (x + 0.5) * TEXEL, y1 - (y + 0.5) * TEXEL)).Index();
				if (tSecs.Find(si) == tSecs.Size()) tSecs.Push(si);
			}
		rmTSecFirst[t] = StoreSecs(rmTSecs, rmTSecFirst[t], rmSRoom[t]); rmTSecCount[t] = tSecs.Size(); rmSRoom[t] = max(rmSRoom[t], tSecs.Size());
		rmTSum[t] = RoomSum(t);
		rmJob = 0;
		if (rstl_debug)
		{
			int nin = 0, nout = 0, nwall = 0, ncand = 0;
			for (int k = 0; k < G * G; k++) { if (rmV[k] > 0) ncand++; if (rmOut[k] == 1) nwall++; else if (rmOut[k] & 255) nin++; else if (rmOut[k]) nout++; }
			Console.Printf("RSTL room cell %d %d: %d edges, %d runs (texels: %d near an edge, %d inside, %d skirt, %d in walls)", rmTCx[t], rmTCy[t], rmJE.Size(), n, ncand, nin, nout, nwall);
		}
	}
}
