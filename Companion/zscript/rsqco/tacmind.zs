// RSQ Companion: WHAT THE SQUAD KNOWS OF THE LEVEL, worked out in script. One pack for RS Engine as it is and for QuestZDoom 17.3. NOT RUN (notes/TO_TEST.md).
//
// tacsquad.zs, mapway.zs and cutoff.zs ask (RSQCO_Tac, at the end of this file); RSQCO_TacMind has the answers. Nobody asks for it (handler TacOn): nothing is done.
//
//   THE FLOOR    felt out from where you stand by an unseen thing of your size (squad.zs RSQCO_Feeler), square by square, 24 units each, TM_ASK a tic, what is near you first.
//                So a room nobody has entered is known too, a little later. A shut door is stepped over to its other side; a lift, a ledge, a drop, a teleporter are ways.
//   ROOMS        floor joined together and wide is a room, narrow is a passage; where two meet is a gate. Worked out again as the floor grows, a piece a tic.
//   WAYS         the cheapest over the squares, TM_POPS a tic, one question after the other; then pulled straight.
//   COVER        asked when it is wanted: the squares about him with a wall or a ledge on the side the monsters are, and a line looked along for the best of them.
//                The first that hides him from all of them, his whole width; if there is none, the one fewest can see (SpotKeep). THAT RULE: NOT COMPILED, NOT RUN
//   DANGER       what the awake ones threaten (gone in a moment), where one of us was hit (gone after two minutes), who has which spot.
//
// WHAT IT COSTS is in the log every ten seconds: "TAC cost", the mean, THE WORST TIC and what was done in it. Every loop here has an end that is a number.
// SAVED GAMES: none of it is saved. It is felt out again after a load, in a few seconds; every machine of a netgame loads at once, so all begin again on one tic.
// NO DICE AND NO CLOCK decide anything here (the milliseconds are for the log).
// The shape of it is from this lane's own TacMap (RS_Engine feature/tacmap). EVERY NUMBER IS THIS LANE'S OWN.

// ---- a way somebody asked for
class RSQCO_TacWay play
{
	int id, how, seen, asked;       // how: how it stands, RSQCO_Tac's EWayState
	Actor who; Vector3 from, to;
	int mood, team, notArea; double climb;
	Array<double> ex, ey, ez;       // those he would not be seen by
	int cFrom, cTo;
	Array<int> path, pathK, pathL;  // squares, how one gets to each, its line
	int at, tryTo;                  // pulling it straight: from here, to there
	Array<double> x, y, z; Array<int> k, l;
	double len; bool part;
	void Add(Vector3 p, int kind, int ln)
	{
		if (x.Size() > 0) { Vector3 d = p - (x[x.Size() - 1], y[y.Size() - 1], z[z.Size() - 1]); if (kind != RSQCO_Tac.TELE) len += d.Length(); }
		else len = (p - from).Length();
		x.Push(p.x); y.Push(p.y); z.Push(p.z); k.Push(kind); l.Push(ln);
	}
}
class RSQCO_TacFlank play { int id, way, gate, seen; Vector3 at; }

class RSQCO_TacMind play
{
	const TM_C = 24.0;
	const TM_PG = 64;               // squares a side of a page
	const TM_MOST = 90000;          // squares of floor kept, at the most: about three of the largest Doom II maps
	const TM_ASK = 40;              // squares felt a tic; TM_ASK_HOT in a fight
	const TM_ASK_HOT = 16;
	const TM_POPS = 260;
	const TM_POPMOST = 40000;
	const TM_RAYS = 40;             // lines looked along a tic for ways
	const TM_NEAR = 1300.0;
	const TM_LINES = 256;
	const TM_ROOM = 500;            // squares a tic for the rooms
	const TM_NECK = 4;              // no more squares across than this is a passage (128 units, wall to wall)
	const TM_SPECK = 10;
	const TM_SPOTC = 900;           // squares looked at for a spot
	const TM_SPOTR = 44;            // lines looked along for one
	const TM_HURT = 4200;
	const TM_LONG = 480.0;
	const TM_HEAT = 2048;

	enum ELink { TL_ASK, TL_NONE, TL_WALK, TL_DROP, TL_CLIMB, TL_DOOR, TL_LIFT, TL_TELE }

	RSQCO_Handler h; RSQCO_Feeler a;
	Vector2 org; int pw, ph;
	Array<int> pgOf, pg;            // a page's place; the first square of floor at each place, + 1
	// the squares
	Array<double> cx, cy, cz;
	Array<int> cNext, cSec, cArea, cUsed;
	Array<int> cTo, cHow, cLine;    // four each: E W N S
	Array<int> todo, hot; int todoAt, hotAt;
	Array<int> farFrom, farTo, farLine;
	// the map's lines
	Array<int> doorOf, liftOf, tele; Array<double> teleX, teleY, teleZ; int lineAt;
	bool full; int made, warm;
	double fFloor, fCeil; Sector fSec;      // what Feel found

	static RSQCO_TacMind Begin(RSQCO_Handler h)
	{
		let m = new("RSQCO_TacMind");
		m.h = h; m.made = level.maptime;
		double x0 = 1000000.0, y0 = 1000000.0, x1 = -1000000.0, y1 = -1000000.0;
		for (int i = 0; i < level.Vertexes.Size(); i++)
		{
			Vector2 p = level.Vertexes[i].p;
			x0 = min(x0, p.x); y0 = min(y0, p.y); x1 = max(x1, p.x); y1 = max(y1, p.y);
		}
		m.org = (x0 - 48.0, y0 - 48.0);
		m.pw = int((x1 - x0 + 96.0) / (TM_C * TM_PG)) + 1; m.ph = int((y1 - y0 + 96.0) / (TM_C * TM_PG)) + 1;
		if (m.pw < 1 || m.ph < 1 || m.pw > 64 || m.ph > 64) { m.pw = 0; m.ph = 0; }
		m.pgOf.Resize(m.pw * m.ph);
		for (int i = 0; i < m.pgOf.Size(); i++) m.pgOf[i] = -1;
		int n = level.Sectors.Size();
		m.doorOf.Resize(n); m.liftOf.Resize(n);
		for (int i = 0; i < n; i++) { m.doorOf[i] = 0; m.liftOf[i] = 0; }
		m.heat.Resize(TM_HEAT);
		for (int i = 0; i < TM_HEAT; i++) m.heat[i] = 0;
		m.aTic = -100000;
		// (this may be the second of a map: a floor that changed, lessons.zs. A ticket or a question of the first must never pass for one of this one's)
		m.ids = level.maptime * 8; m.bNo = level.maptime * 4;
		return m;
	}

	Vector3 Pos(int c) { return (cx[c], cy[c], cz[c]); }
	Vector2 Flat(int c) { return (cx[c], cy[c]); }
	private Vector2 Dir(int k)
	{
		if (k == 0) return (1.0, 0.0);
		if (k == 1) return (-1.0, 0.0);
		if (k == 2) return (0.0, 1.0);
		return (0.0, -1.0);
	}
	private int Back(int k) { return k ^ 1; }

	// ------------------------------------------------------------------------------------------------ the squares
	// where in pg the square of p is, -1 off the map. mk: a page is made for it
	private int Slot(Vector2 p, bool mk)
	{
		int sx = int(floor((p.x - org.x) / TM_C)), sy = int(floor((p.y - org.y) / TM_C));
		if (sx < 0 || sy < 0 || sx >= pw * TM_PG || sy >= ph * TM_PG) return -1;
		int q = (sy / TM_PG) * pw + sx / TM_PG;
		if (pgOf[q] < 0)
		{
			if (!mk) return -1;
			pgOf[q] = pg.Size();
			pg.Resize(pg.Size() + TM_PG * TM_PG);
			for (int i = pgOf[q]; i < pg.Size(); i++) pg[i] = 0;
		}
		return pgOf[q] + (sy % TM_PG) * TM_PG + sx % TM_PG;
	}
	private Vector2 Mid(Vector2 p) { return ((floor((p.x - org.x) / TM_C) + 0.5) * TM_C + org.x, (floor((p.y - org.y) / TM_C) + 0.5) * TM_C + org.y); }
	private int CellIn(Vector2 p, double z, double step)
	{
		int s = Slot(p, false), best = -1; double least = step + 0.1;
		if (s < 0) return -1;
		for (int c = pg[s] - 1; c >= 0; c = cNext[c]) { double d = abs(cz[c] - z); if (d < least) { least = d; best = c; } }
		return best;
	}
	int CellAt(Vector3 p)
	{
		int best = -1; double least = 100000.0;
		for (int r = 0; r <= 2 && best < 0; r++)
			for (int j = -r; j <= r; j++) for (int i = -r; i <= r; i++)
			{
				if (max(abs(i), abs(j)) != r) continue;
				int c = CellIn(p.xy + (i * TM_C, j * TM_C), p.z, 40.0);
				if (c < 0) continue;
				double d = (Flat(c) - p.xy).Length() + abs(cz[c] - p.z);
				if (d < least) { least = d; best = c; }
			}
		return best;
	}
	private int Make(Vector2 p, double z, Sector s)
	{
		if (cx.Size() >= TM_MOST) { full = true; return -1; }
		int at = Slot(p, true);
		if (at < 0) return -1;
		int c = cx.Size();
		cx.Push(p.x); cy.Push(p.y); cz.Push(z);
		cNext.Push(pg[at] - 1); pg[at] = c + 1;
		cSec.Push(s != null ? s.Index() : -1); cArea.Push(-1); cUsed.Push(0);
		for (int k = 0; k < 4; k++) { cTo.Push(-1); cHow.Push(TL_ASK); cLine.Push(-1); }
		sSeen.Push(0); sG.Push(0); sBack.Push(-1); sDone.Push(0); sEye.Push(0);
		if (h.marine != null && h.marine.leader != null && (h.marine.leader.pos.xy - p).Length() < TM_NEAR) hot.Push(c); else todo.Push(c);
		return c;
	}

	// ------------------------------------------------------------------------------------------------ feeling
	// may his box be at p, coming from a floor at z? What walks about is not counted. fFloor, fCeil and fSec say what is there, also when he can not (false: a wall)
	private bool Feel(Vector2 p, double z)
	{
		a.SetZ(z);
		FCheckPosition tm;
		bool ok = a.CheckPosition(p, false, tm);
		if (!ok)
		{
			Actor b = a.BlockingMobj;
			if (b == null || !(b.bIsMonster || b.player != null || b is "RSQCO_Marine")) return false;
			a.bThruActors = true;
			ok = a.CheckPosition(p, false, tm);
			a.bThruActors = false;
			if (!ok) return false;
		}
		fFloor = tm.floorz; fCeil = tm.ceilingz; fSec = tm.ceilingsector;
		return level.IsPointInLevel((p, max(tm.floorz, z) + 1.0));
	}
	// can he walk straight from p to q, all of his width?
	bool Clear(Vector3 p, Vector3 q)
	{
		Vector2 d = q.xy - p.xy;
		double len = d.Length(), z = p.z;
		if (a == null || len > TM_LONG) return false;
		if (tele.Size() > 0 && ByTele(p.xy, q.xy) >= 0) return false;
		int n = int(len / 16.0) + 1;
		for (int i = 1; i <= n; i++)
		{
			nFelt++;
			if (!Feel(p.xy + d * (double(i) / n), z)) return false;
			if (abs(fFloor - z) > a.MaxStepHeight || fCeil - max(fFloor, z) < a.height) return false;
			z = fFloor;
		}
		return abs(z - q.z) <= a.MaxStepHeight;
	}
	// nothing solid between two points
	bool Ray(Vector3 p, Vector3 q)
	{
		Vector3 d = q - p;
		double len = d.Length();
		if (len < 4.0) return true;
		if (a == null) return false;
		nRay++;
		FLineTraceData tr;
		if (a.LineTrace(atan2(d.y, d.x), len, -atan2(d.z, d.xy.Length()), TRF_ABSPOSITION | TRF_THRUACTORS, p.z, p.x, p.y, tr) && tr.HitType != TRACE_HitNone && tr.Distance < len - 4.0) return false;
		return true;
	}
	// the teleporter a step from p to q goes over from its front, -1 none
	private int ByTele(Vector2 p, Vector2 q)
	{
		for (int i = 0; i < tele.Size() && i < 64; i++)
		{
			Line l = level.Lines[tele[i]];
			Vector2 v = l.v1.p, d = l.delta;
			double sp = (p.x - v.x) * d.y - (p.y - v.y) * d.x, sq = (q.x - v.x) * d.y - (q.y - v.y) * d.x;      // (over 0: in front of it)
			if (sp < 0 || sq >= 0) continue;
			double t = sp / (sp - sq), len2 = d.x * d.x + d.y * d.y;
			Vector2 x = p + (q - p) * t - v;
			double u = (x.x * d.x + x.y * d.y) / max(len2, 1.0);
			if (u >= -0.05 && u <= 1.05) return i;
		}
		return -1;
	}
	private void Join(int c, int k, int n, int how, int ln)
	{
		int e = c * 4 + k;
		cTo[e] = n; cHow[e] = how; cLine[e] = ln;
	}
	// what is on that side of a square?
	private void Side(int c, int k)
	{
		int e = c * 4 + k;
		if (cHow[e] != TL_ASK) return;
		cHow[e] = TL_NONE;
		Vector2 d = Dir(k), p = Flat(c), q = p + d * TM_C;
		double z = cz[c];
		if (tele.Size() > 0)
		{
			int t = ByTele(p, q);
			if (t >= 0) { FarTele(c, t); return; }
		}
		nFelt++;
		if (!Feel(q, z)) return;
		double fl = fFloor, ce = fCeil, up = fl - z;
		int cs = fSec != null ? fSec.Index() : -1;
		Sector s = level.PointInSector(q);
		if (s == null) return;
		int si = s.Index();
		if (ce - max(fl, z) < a.height && cs >= 0 && doorOf[cs] > 0 && abs(up) <= a.MaxStepHeight) { Hop(c, k, cs); return; }
		if (up > a.MaxStepHeight)
		{
			if (ce - fl < a.height) return;
			int lift = liftOf[si];
			if (lift == 0 && up > 67.0) return;                     // (1.2 of him: marine.zs TryMantle)
			int n = CellIn(q, fl, a.MaxStepHeight);
			if (n < 0) n = Make(q, fl, s);
			if (n < 0) return;
			Join(c, k, n, lift > 0 ? TL_LIFT : TL_CLIMB, lift - 1);
			return;
		}
		if (ce - max(fl, z) < a.height) return;
		int n = CellIn(q, fl, 8.0);
		if (n < 0) n = Make(q, fl, s);
		if (n < 0) return;
		if (up < -a.MaxStepHeight) { Join(c, k, n, TL_DROP, -1); return; }
		Join(c, k, n, TL_WALK, -1);
		int b = n * 4 + Back(k);
		if (cHow[b] == TL_ASK || cHow[b] == TL_NONE) Join(n, Back(k), c, TL_WALK, -1);
	}
	// a shut door: the first place behind it he fits
	private void Hop(int c, int k, int door)
	{
		Vector2 d = Dir(k), p = Flat(c);
		double z = cz[c];
		for (int j = 2; j <= 9; j++)
		{
			Vector2 q = p + d * (TM_C * j);
			nFelt++;
			if (!Feel(q, z)) return;
			if (abs(fFloor - z) > a.MaxStepHeight) return;
			if (fCeil - max(fFloor, z) < a.height) { if (fSec == null || doorOf[fSec.Index()] == 0) return; continue; }
			double fl = fFloor;
			int n = CellIn(q, fl, 8.0);
			if (n < 0) n = Make(q, fl, level.PointInSector(q));
			if (n < 0) return;
			Join(c, k, n, TL_DOOR, doorOf[door] - 1);
			int b = n * 4 + Back(k);
			if (cHow[b] == TL_ASK || cHow[b] == TL_NONE) Join(n, Back(k), c, TL_DOOR, doorOf[door] - 1);
			return;
		}
	}
	private void FarTele(int c, int t)
	{
		for (int i = max(farFrom.Size() - 16, 0); i < farFrom.Size(); i++) if (farFrom[i] == c && farLine[i] == tele[t]) return;
		if (farFrom.Size() >= 512) return;
		Vector3 to = (teleX[t], teleY[t], teleZ[t]);
		int n = Seed(to);
		if (n < 0) return;
		farFrom.Push(c); farTo.Push(n); farLine.Push(tele[t]);
	}
	// a place somebody stands at: the feeling goes on from there
	int Seed(Vector3 p)
	{
		int c = CellIn(p.xy, p.z, a.MaxStepHeight);
		if (c >= 0) return c;
		Vector2 q = Mid(p.xy);
		nFelt++;
		if (!Feel(q, p.z) || abs(fFloor - p.z) > a.MaxStepHeight || fCeil - fFloor < a.height) return -1;
		c = CellIn(q, fFloor, 8.0);
		return c >= 0 ? c : Make(q, fFloor, level.PointInSector(q));
	}

	// the map's doors, lifts and teleporters, some lines a tic
	private void Lines()
	{
		// (where the teleporters of a map lead is gathered in a tic of its own, and then no more than four of their lines a tic)
		if (!destSet) { GatherLeads(); return; }
		int leads = 0;
		for (int i = 0; i < TM_LINES && lineAt < level.Lines.Size() && leads < 4; i++, lineAt++)
		{
			Line l = level.Lines[lineAt];
			if (l == null || l.special == 0) continue;
			int fam = RSQCO_Lines.Family(l);
			if (fam == RSQCO_Lines.FAM_DOOR) { if (l.args[0] == 0 && l.backsector != null) doorOf[l.backsector.Index()] = lineAt + 1; }
			else if (fam == RSQCO_Lines.FAM_LIFT && RSQCO_Lines.Repeats(l))
			{
				Sector s = RSQCO_Lines.Works(l);
				if (s != null && liftOf[s.Index()] == 0) liftOf[s.Index()] = lineAt + 1;
			}
			else if (fam == RSQCO_Lines.FAM_TELE && l.special == 70 && RSQCO_Lines.Repeats(l) && tele.Size() < 64) { Lead(l); leads++; }
		}
	}
	Array<Actor> dests; bool destSet;
	// (once a map: going over all things of it for each line took 223 ms in one tic on Abandon MAP10, 9,013 monsters, if that was it)
	private void GatherLeads()
	{
		destSet = true;
		let it = ThinkerIterator.Create("TeleportDest");
		Actor o;
		while ((o = Actor(it.Next())) != null && dests.Size() < 512) dests.Push(o);
	}
	// where a teleporter leads, if to one place only
	private void Lead(Line l)
	{
		Actor to = null; int n = 0;
		if (l.args[0] != 0)
		{
			let it = level.CreateActorIterator(l.args[0], "TeleportDest");
			Actor o;
			while ((o = it.Next()) != null && n < 3) { to = o; n++; }
		}
		else
		{
			for (int i = 0; i < dests.Size() && n < 3; i++) if (dests[i] != null && dests[i].CurSector != null && dests[i].CurSector.GetTag(0) == l.args[1]) { to = dests[i]; n++; }
		}
		if (n != 1 || to == null) return;
		tele.Push(l.Index()); teleX.Push(to.pos.x); teleY.Push(to.pos.y); teleZ.Push(RSQCO_Marine.FloorAt(to.pos.xy));
	}
	// you have worked a door from somewhere else, so he knows what opens it; and what was shut there is asked again
	void Worked(Line l)
	{
		if (l == null) return;
		Sector s = RSQCO_Lines.Works(l);
		if (s == null) return;
		if (RSQCO_Lines.Family(l) == RSQCO_Lines.FAM_DOOR && doorOf[s.Index()] == 0) doorOf[s.Index()] = l.Index() + 1;
		againAt.Push(s.Index()); againTic.Push(level.maptime + 150);
	}
	Array<int> againAt, againTic; int agI, agSec;
	// a floor or a door has come to rest: every side that led nowhere there is asked again, some squares a tic
	private void Again()
	{
		if (agSec < 0)
		{
			if (againAt.Size() == 0 || level.maptime < againTic[0]) return;
			agSec = againAt[0]; agI = 0;
			againAt.Delete(0); againTic.Delete(0);
		}
		Sector s = level.Sectors[agSec];
		Vector2 cen = s.centerspot;
		int to = min(agI + 1500, cx.Size());
		for (; agI < to; agI++)
		{
			bool own = cSec[agI] == agSec;
			if (!own && (abs(cx[agI] - cen.x) > 640.0 || abs(cy[agI] - cen.y) > 640.0)) continue;
			bool asks = false;
			for (int k = 0; k < 4; k++) if (cHow[agI * 4 + k] == TL_NONE) { cHow[agI * 4 + k] = TL_ASK; asks = true; }
			if (asks) hot.Push(agI);
		}
		if (agI >= cx.Size()) agSec = -1;
	}

	private void Grow(PlayerPawn you, bool fight)
	{
		if (level.maptime % 9 == 1)
		{
			if (you.pos.z <= you.floorz + 1.0) Seed(you.pos);
			for (int i = 0; i < h.squad.men.Size(); i++) if (h.squad.men[i] != null && h.squad.men[i].OnFloor()) Seed(h.squad.men[i].pos);
		}
		// what was far when it was found and is near now goes first: some of it looked at a tic
		int seen = 0;
		while (warm < todo.Size() && seen < 200)
		{
			int c = todo[warm];
			if (c >= 0 && (Flat(c) - you.pos.xy).Length() < TM_NEAR) { hot.Push(c); todo[warm] = -1; }
			warm++; seen++;
		}
		if (warm >= todo.Size()) warm = todoAt;
		int most = nFelt + (fight ? TM_ASK_HOT : TM_ASK), n = 0;
		while (nFelt < most && n++ < 400)
		{
			int c = -1;
			if (hotAt < hot.Size()) c = hot[hotAt++];
			else if (todoAt < todo.Size()) c = todo[todoAt++];
			else break;
			if (c < 0) continue;
			for (int k = 0; k < 4; k++) Side(c, k);
		}
		if (hotAt > 4000 && hotAt >= hot.Size()) { hot.Clear(); hotAt = 0; }
	}
	bool Done() { return hotAt >= hot.Size() && todoAt >= todo.Size() && lineAt >= level.Lines.Size(); }

	// ------------------------------------------------------------------------------------------------ rooms and gates
	int aStage, aI, aN, aTic, aWas, aFill, aRun;
	Array<int> aNeck, aMine, aStack;                                        // by square, while it is worked out
	Array<int> aSize, aKind, aTo; Array<double> aX, aY;                     // by region
	Array<int> rMid; Array<double> rFar;                                    // by room: the square nearest its middle
	Array<int> bA, bB, bN, bHow, bOne, bCellA, bCellB; Array<double> bX, bY, bZ;  // gates being made
	Array<int> bHead, bNext, bGate;
	// the rooms as they stand
	int nAreas;
	Array<int> areaMid, areaHead, agNext, agGate;
	Array<int> gA, gB, gHow, gOne, gN, gCellA, gCellB; Array<double> gX, gY, gZ;

	private int Run(int c, int k) { int n = 0; while (n < TM_NECK + 1) { int e = c * 4 + k; if (cHow[e] != TL_WALK) break; c = cTo[e]; n++; } return n; }
	private int Root(int r) { for (int g = 0; g < 64 && aTo[r] != r; g++) r = aTo[r]; return r; }

	private void Rooms()
	{
		int now = level.maptime;
		if (aStage == 0)
		{
			int n = cx.Size();
			if (n < 4 || (n < 300 && !Done()) || lineAt < level.Lines.Size() || now < aTic + 140) return;      // (a small place that is shut is a room too: MAP07 begins in one)
			if (n == aWas || (n < aWas * 5 / 4 && !Done())) return;
			aN = n; aI = 0; aStage = 1;
			aNeck.Resize(n); aMine.Resize(n);
			return;
		}
		int to = min(aI + TM_ROOM, aN);
		if (aStage == 1)
		{
			// a passage: no more than TM_NECK squares from side to side, one way or the other
			for (; aI < to; aI++)
			{
				int c = aI;
				aMine[c] = -1;
				aNeck[c] = Run(c, 0) + Run(c, 1) + 1 <= TM_NECK || Run(c, 2) + Run(c, 3) + 1 <= TM_NECK ? 1 : 0;
			}
			if (aI >= aN) { aStage = 2; aI = 0; aSize.Clear(); aKind.Clear(); aTo.Clear(); aX.Clear(); aY.Clear(); aStack.Clear(); aRun = -1; }
		}
		else if (aStage == 2)
		{
			// what hangs together is one region
			int did = 0;
			while (did < TM_ROOM)
			{
				if (aStack.Size() == 0)
				{
					while (aI < aN && aMine[aI] >= 0 && did < TM_ROOM * 4) { aI++; did++; }
					if (aI >= aN) { aStage = 3; aI = 0; break; }
					if (aMine[aI] >= 0) break;
					aRun = aSize.Size();
					aSize.Push(0); aKind.Push(aNeck[aI]); aTo.Push(aRun); aX.Push(0); aY.Push(0);
					aMine[aI] = aRun; aStack.Push(aI);
				}
				int c = aStack[aStack.Size() - 1];
				aStack.Pop();
				did++;
				aSize[aRun]++; aX[aRun] += cx[c]; aY[aRun] += cy[c];
				for (int k = 0; k < 4; k++)
				{
					int e = c * 4 + k;
					if (cHow[e] != TL_WALK) continue;
					int n = cTo[e];
					if (n >= aN || aMine[n] >= 0 || aNeck[n] != aNeck[c]) continue;
					aMine[n] = aRun; aStack.Push(n);
				}
			}
		}
		else if (aStage == 3)
		{
			// a speck belongs to the largest beside it
			for (; aI < to; aI++)
			{
				int r = Root(aMine[aI]);
				if (aSize[r] >= TM_SPECK) continue;
				for (int k = 0; k < 4; k++)
				{
					int e = aI * 4 + k;
					if (cHow[e] != TL_WALK || cTo[e] >= aN) continue;
					int o = Root(aMine[cTo[e]]);
					if (o == r || aSize[o] < aSize[r] || (aSize[o] == aSize[r] && o > r)) continue;
					aTo[r] = o; aSize[o] += aSize[r]; aX[o] += aX[r]; aY[o] += aY[r];
					break;
				}
			}
			if (aI >= aN)
			{
				aStage = 4; aI = 0;
				rMid.Clear(); rFar.Clear(); bHead.Clear();
				for (int i = 0; i < aSize.Size(); i++) { rMid.Push(-1); rFar.Push(1000000000.0); bHead.Push(-1); }
				bA.Clear(); bB.Clear(); bN.Clear(); bHow.Clear(); bOne.Clear(); bCellA.Clear(); bCellB.Clear(); bX.Clear(); bY.Clear(); bZ.Clear(); bNext.Clear(); bGate.Clear();
			}
		}
		else if (aStage == 4)
		{
			// middles, and where two rooms meet
			for (; aI < to; aI++)
			{
				int c = aI, r = Root(aMine[c]);
				double dx = cx[c] - aX[r] / aSize[r], dy = cy[c] - aY[r] / aSize[r], d = dx * dx + dy * dy;
				if (d < rFar[r]) { rFar[r] = d; rMid[r] = c; }
				for (int k = 0; k < 4; k++)
				{
					int e = c * 4 + k;
					if (cHow[e] < TL_WALK || cTo[e] >= aN) continue;
					int n = cTo[e], o = Root(aMine[n]);
					if (o == r || (cHow[e] == TL_WALK && o < r)) continue;      // (a walk goes both ways: once is enough)
					Meet(c, n, min(r, o), max(r, o), cHow[e], r > o);
				}
			}
			if (aI >= aN) { aStage = 5; aI = 0; }
		}
		else if (aStage == 5)
		{
			// (worked out aside, and put in place in one tic: nobody may read half of the old rooms and half of the new)
			for (; aI < to; aI++) aMine[aI] = Root(aMine[aI]);
			if (aI < aN) return;
			cArea.Copy(aMine);
			while (cArea.Size() < cx.Size()) cArea.Push(-1);
			nAreas = aSize.Size();
			areaMid.Copy(rMid); areaHead.Copy(bHead); agNext.Copy(bNext); agGate.Copy(bGate);
			gA.Copy(bA); gB.Copy(bB); gHow.Copy(bHow); gOne.Copy(bOne); gN.Copy(bN); gCellA.Copy(bCellA); gCellB.Copy(bCellB); gX.Copy(bX); gY.Copy(bY); gZ.Copy(bZ);
			aStage = 0; aTic = now; aWas = aN; nRooms++;
		}
	}
	int nRooms;
	private void Meet(int c, int n, int ra, int rb, int how, bool turned)
	{
		Vector2 m = (Flat(c) + Flat(n)) * 0.5;
		int g = -1, guard = 0, dir = 0;                         // 1: only from ra into rb, 2: only back
		if (how == TL_DROP || how == TL_CLIMB || how == TL_LIFT) dir = turned ? 2 : 1;
		for (int i = bHead[ra]; i >= 0 && guard++ < 200; i = bNext[i])
		{
			int o = bGate[i];
			if (bB[o] != rb || bA[o] != ra) continue;
			if (abs(bX[o] / bN[o] - m.x) < 120.0 && abs(bY[o] / bN[o] - m.y) < 120.0) { g = o; break; }
		}
		if (g < 0)
		{
			if (bA.Size() >= 4000) return;
			g = bA.Size();
			bA.Push(ra); bB.Push(rb); bN.Push(0); bHow.Push(how); bOne.Push(dir); bCellA.Push(turned ? n : c); bCellB.Push(turned ? c : n); bX.Push(0); bY.Push(0); bZ.Push(0);
			bNext.Push(bHead[ra]); bGate.Push(g); bHead[ra] = bNext.Size() - 1;
			bNext.Push(bHead[rb]); bGate.Push(g); bHead[rb] = bNext.Size() - 1;
		}
		bN[g]++; bX[g] += m.x; bY[g] += m.y; bZ[g] += cz[c];
		if (how == TL_WALK) bHow[g] = TL_WALK;
		if (bOne[g] != dir) bOne[g] = 0;
	}
	int AreaOf(Vector3 p) { int c = CellAt(p); return c >= 0 && c < cArea.Size() ? cArea[c] : -1; }
	int GatesOf(int r) { int n = 0; if (r < 0 || r >= nAreas) return 0; for (int i = areaHead[r]; i >= 0 && n < 64; i = agNext[i]) n++; return n; }
	int GateOf(int r, int k) { int n = 0; if (r < 0 || r >= nAreas) return -1; for (int i = areaHead[r]; i >= 0 && n < 64; i = agNext[i]) { if (n == k) return agGate[i]; n++; } return -1; }
	Vector3 GateAt(int g)
	{
		// (the square of it nearest its middle would be better still; a side of it that can be stood on will do)
		return (gX[g] / gN[g], gY[g] / gN[g], gZ[g] / gN[g]);
	}

	// ------------------------------------------------------------------------------------------------ danger, and who has what
	Array<double> tX, tY, tZ, tFar; Array<int> tHow, tTill;
	Array<double> uX, uY, uZ; Array<int> uHow, uTic;
	Array<Actor> qWho; Array<double> qX, qY, qZ; Array<int> qTill;
	Array<int> heat; bool heatOld;
	private int HeatIn(double x, double y) { return (int(floor(x / 128.0)) * 7919 + int(floor(y / 128.0)) * 104729) & (TM_HEAT - 1); }
	void Threat(Vector3 p, double far, int how, int last)
	{
		if (tX.Size() >= 24) return;
		tX.Push(p.x); tY.Push(p.y); tZ.Push(p.z); tFar.Push(min(far, 1024.0)); tHow.Push(how); tTill.Push(level.maptime + last);
		heatOld = true;
	}
	void Hurt(Vector3 p, int how)
	{
		if (uX.Size() >= 48) { uX.Delete(0); uY.Delete(0); uZ.Delete(0); uHow.Delete(0); uTic.Delete(0); }
		uX.Push(p.x); uY.Push(p.y); uZ.Push(p.z); uHow.Push(how); uTic.Push(level.maptime);
		heatOld = true;
	}
	private void Heat1(double x, double y, double far, int how)
	{
		int r = int(far / 128.0);
		for (int j = -r; j <= r; j++) for (int i = -r; i <= r; i++)
		{
			double d = sqrt(double(i * i + j * j)) * 128.0;
			if (d > far) continue;
			int b = HeatIn(x + i * 128.0, y + j * 128.0);
			heat[b] = min(heat[b] + int(how * (1.0 - d / (far + 128.0))), 1000);
		}
	}
	private void Dangers()
	{
		int now = level.maptime;
		if (now % 9 != 5) return;
		for (int i = tX.Size() - 1; i >= 0; i--) if (tTill[i] < now) { tX.Delete(i); tY.Delete(i); tZ.Delete(i); tFar.Delete(i); tHow.Delete(i); tTill.Delete(i); heatOld = true; }
		while (uX.Size() > 0 && uTic[0] < now - TM_HURT) { uX.Delete(0); uY.Delete(0); uZ.Delete(0); uHow.Delete(0); uTic.Delete(0); heatOld = true; }
		for (int i = qWho.Size() - 1; i >= 0; i--) if (qWho[i] == null || qTill[i] < now) { qWho.Delete(i); qX.Delete(i); qY.Delete(i); qZ.Delete(i); qTill.Delete(i); }
		if (!heatOld) return;
		heatOld = false;
		for (int i = 0; i < TM_HEAT; i++) heat[i] = 0;
		for (int i = 0; i < tX.Size(); i++) Heat1(tX[i], tY[i], tFar[i], tHow[i]);
		for (int i = 0; i < uX.Size(); i++) Heat1(uX[i], uY[i], 128.0, uHow[i] * (TM_HURT - (now - uTic[i])) / TM_HURT);
	}
	int ThreatAt(double x, double y) { return heat[HeatIn(x, y)]; }
	// has a friend it, or stands to have one this near?
	Actor Taken(Vector3 p, double within, Actor but)
	{
		for (int i = 0; i < qWho.Size(); i++)
			if (qWho[i] != null && qWho[i] != but && qTill[i] >= level.maptime && abs(qZ[i] - p.z) < 64.0 && ((qX[i], qY[i]) - p.xy).Length() < within) return qWho[i];
		return null;
	}
	bool Claim(Actor who, Vector3 p, int last)
	{
		if (Taken(p, 48.0, who) != null) return false;
		Release(who);
		if (qWho.Size() >= 32) return false;
		qWho.Push(who); qX.Push(p.x); qY.Push(p.y); qZ.Push(p.z); qTill.Push(level.maptime + last);
		return true;
	}
	void Release(Actor who) { for (int i = qWho.Size() - 1; i >= 0; i--) if (qWho[i] == who) { qWho.Delete(i); qX.Delete(i); qY.Delete(i); qZ.Delete(i); qTill.Delete(i); } }

	// ------------------------------------------------------------------------------------------------ ways
	Array<RSQCO_TacWay> ways; Array<RSQCO_TacFlank> flanks;
	Array<double> eyX, eyY, eyZ;    // WayEyes, till the next question
	int ids;
	RSQCO_TacWay cur; int pops, sNo, sBest, sLeast;
	Array<int> sSeen, sG, sBack, sDone, sEye;       // by square. sBack: the side of the square it was come from (square * 4 + side), or -2 - far
	Array<int> pF, pC;                               // the heap

	RSQCO_TacWay WayOf(int id) { for (int i = 0; i < ways.Size(); i++) if (ways[i].id == id) { ways[i].seen = level.maptime; return ways[i]; } return null; }
	void WayOff(int id)
	{
		for (int i = 0; i < ways.Size(); i++) if (ways[i].id == id) { if (cur == ways[i]) cur = null; ways.Delete(i); return; }
	}
	int Ask(Actor who, Vector3 from, Vector3 to, int mood, int team, double climb, int notArea)
	{
		if (ways.Size() >= 12) { eyX.Clear(); eyY.Clear(); eyZ.Clear(); return -1; }
		let w = new("RSQCO_TacWay");
		w.id = ++ids; w.who = who; w.from = from; w.to = to; w.mood = mood; w.team = team; w.climb = climb; w.notArea = notArea;
		w.seen = level.maptime; w.asked = level.maptime;
		w.ex.Copy(eyX); w.ey.Copy(eyY); w.ez.Copy(eyZ);
		eyX.Clear(); eyY.Clear(); eyZ.Clear();
		w.cFrom = CellAt(from); w.cTo = CellAt(to);
		w.how = w.cFrom >= 0 && w.cTo >= 0 ? RSQCO_Tac.WORKING : RSQCO_Tac.NOWAY;
		ways.Push(w);
		return w.id;
	}
	private void HeapPut(int f, int c)
	{
		int i = pF.Size();
		pF.Push(f); pC.Push(c);
		while (i > 0) { int u = (i - 1) / 2; if (pF[u] <= f) break; pF[i] = pF[u]; pC[i] = pC[u]; i = u; }
		pF[i] = f; pC[i] = c;
	}
	private int HeapTop()
	{
		int top = pC[0], last = pF.Size() - 1, f = pF[last], c = pC[last], i = 0;
		pF.Pop(); pC.Pop();
		if (last == 0) return top;
		while (true)
		{
			int k = i * 2 + 1;
			if (k >= last) break;
			if (k + 1 < last && pF[k + 1] < pF[k]) k++;
			if (pF[k] >= f) break;
			pF[i] = pF[k]; pC[i] = pC[k]; i = k;
		}
		pF[i] = f; pC[i] = c;
		return top;
	}
	// (a teleporter beats any straight line: with one known there is no guessing)
	private int Guess(int c, int g) { return farFrom.Size() > 0 ? 0 : int(abs(cx[c] - cx[g]) + abs(cy[c] - cy[g])); }
	private bool Opens(int ln)
	{
		if (ln < 0 || ln >= level.Lines.Size() || h.marine == null || h.marine.leader == null) return false;
		Line l = level.Lines[ln];
		if (!RSQCO_Lines.Repeats(l)) return false;
		int lock = RSQCO_Lines.Lock(l);
		return lock <= 0 || h.marine.leader.CheckKeys(lock, false, true);
	}
	// what one step costs, units; under 0: it is none
	private int Price(RSQCO_TacWay w, int how, int ln, int n)
	{
		int c = 24;
		if (how == TL_DROP) c += 16;
		else if (how == TL_CLIMB) { if (w.climb < 25.0) return -1; c += 160; }
		else if (how == TL_DOOR) { if (RSQCO_Chart.Shut(level.Lines[ln], a.height)) { if (!Opens(ln)) return -1; c += 160; } c += 48; }
		else if (how == TL_LIFT) { if (!Opens(ln)) return -1; c += 400; }
		else if (how == TL_TELE) c = 64;
		int s = cSec[n];
		if (s >= 0)
		{
			Sector q = level.Sectors[s];
			if (q.damageamount > 0) c += 200;
			// (that floor is somewhere else for good. A bridge is over the floor of its sector: only what was ON it is asked)
			if (liftOf[s] == 0 && cz[n] < q.floorplane.ZatPoint(Flat(n)) - a.MaxStepHeight) return -1;
		}
		if ((w.mood & RSQCO_Tac.SAFE) != 0) c += ThreatAt(cx[n], cy[n]) / 8;
		if ((w.mood & RSQCO_Tac.APART) != 0 && cUsed[n] > level.maptime) c += 48;
		if (w.notArea >= 0 && n < cArea.Size() && cArea[n] == w.notArea) c += 600;
		return c;
	}
	// would one of them see him there? Remembered for the search: sEye is its number twice, and one more when seen
	private bool Seen1(RSQCO_TacWay w, int n)
	{
		if (sEye[n] / 2 == sNo) return (sEye[n] & 1) != 0;
		bool yes = false;
		for (int i = 0; i < w.ex.Size() && i < 4 && !yes; i++) yes = Ray((w.ex[i], w.ey[i], w.ez[i]), Pos(n) + (0, 0, 41.0));
		sEye[n] = sNo * 2 + (yes ? 1 : 0);
		return yes;
	}
	private void Begin1(RSQCO_TacWay w)
	{
		cur = w; pops = 0; sNo++; sBest = w.cFrom; sLeast = Guess2(w.cFrom, w.cTo);
		pF.Clear(); pC.Clear();
		sSeen[w.cFrom] = sNo; sG[w.cFrom] = 0; sBack[w.cFrom] = -1; sDone[w.cFrom] = 0;
		HeapPut(Guess(w.cFrom, w.cTo), w.cFrom);
		nWays++;
	}
	private int Guess2(int c, int g) { return int(abs(cx[c] - cx[g]) + abs(cy[c] - cy[g]) + abs(cz[c] - cz[g]) * 2.0); }
	private void Try(RSQCO_TacWay w, int c, int n, int how, int ln, int via, bool eyes)
	{
		if (n < 0 || (sSeen[n] == sNo && sDone[n] != 0)) return;
		int p = Price(w, how, ln, n);
		if (p < 0) return;
		if (eyes && Seen1(w, n)) p += 72;
		int g = sG[c] + p;
		if (sSeen[n] == sNo && sG[n] <= g) return;
		sSeen[n] = sNo; sG[n] = g; sBack[n] = via; sDone[n] = 0;
		HeapPut(g + Guess(n, w.cTo), n);
	}
	private void Ways1()
	{
		int now = level.maptime;
		for (int i = ways.Size() - 1; i >= 0; i--) if (ways[i].seen < now - 350) { if (cur == ways[i]) cur = null; ways.Delete(i); }
		for (int i = flanks.Size() - 1; i >= 0; i--) if (flanks[i].seen < now - 350) flanks.Delete(i);
		if (cur == null) for (int i = 0; i < ways.Size(); i++) if (ways[i].how == RSQCO_Tac.WORKING) { Begin1(ways[i]); break; }
		if (cur == null) return;
		let w = cur;
		if (w.path.Size() > 0) { Pull(w); return; }
		bool eyes = (w.mood & RSQCO_Tac.UNSEEN) != 0 && w.ex.Size() > 0;
		int rays = nRay + TM_RAYS;
		for (int n = 0; n < TM_POPS; n++)
		{
			if (pF.Size() == 0 || pops > TM_POPMOST) { w.part = true; Trace(w, sBest); return; }
			int c = HeapTop();
			if (sDone[c] != 0) continue;
			sDone[c] = 1; pops++;
			if (c == w.cTo) { Trace(w, c); return; }
			int d = Guess2(c, w.cTo);
			if (d < sLeast) { sLeast = d; sBest = c; }
			for (int k = 0; k < 4; k++) { int e = c * 4 + k; if (cHow[e] >= TL_WALK) Try(w, c, cTo[e], cHow[e], cLine[e], e, eyes); }
			for (int i = 0; i < farFrom.Size(); i++) if (farFrom[i] == c) Try(w, c, farTo[i], TL_TELE, farLine[i], -2 - i, eyes);
			if (nRay >= rays) return;                               // (the rest of it next tic)
		}
	}
	private void Trace(RSQCO_TacWay w, int c)
	{
		Array<int> rc, rk, rl;
		for (int g = 0; g < 6000 && c != w.cFrom; g++)
		{
			int b = sBack[c];
			if (b == -1) break;
			rc.Push(c);
			if (b >= 0) { rk.Push(cHow[b]); rl.Push(cLine[b]); c = b / 4; } else { rk.Push(TL_TELE); rl.Push(farLine[-2 - b]); c = farFrom[-2 - b]; }
		}
		if (c != w.cFrom) { w.how = RSQCO_Tac.NOWAY; cur = null; return; }      // (longer than anybody walks)
		w.path.Push(w.cFrom); w.pathK.Push(TL_WALK); w.pathL.Push(-1);
		for (int i = rc.Size() - 1; i >= 0; i--) { w.path.Push(rc[i]); w.pathK.Push(rk[i]); w.pathL.Push(rl[i]); }
		w.at = -1; w.tryTo = -1; w.len = 0;
		if (w.part && w.path.Size() < 3) { w.how = RSQCO_Tac.NOWAY; cur = null; }
	}
	// the way pulled straight: from each corner on to the furthest square he can walk straight to. Three looks a tic
	private void Pull(RSQCO_TacWay w)
	{
		int n = w.path.Size(), most = nFelt + 60;
		while (nFelt < most)
		{
			// w.at: the square he is at, -1 where he stands
			Vector3 p = w.from;
			if (w.at >= 0) p = Pos(w.path[w.at]);
			if (w.at >= n - 1)
			{
				Vector3 e = w.to;
				if (!w.part && (e - p).Length() > 4.0 && Clear(p, e)) w.Add(e, RSQCO_Tac.WALK, -1);
				if (w.x.Size() == 0) w.Add(p, RSQCO_Tac.WALK, -1);
				for (int i = 0; i < n; i++) if ((w.mood & RSQCO_Tac.APART) != 0) cUsed[w.path[i]] = level.maptime + 210;
				w.how = RSQCO_Tac.FOUND; nFound++;
				if (level.maptime - w.asked > slow) slow = level.maptime - w.asked;
				cur = null;
				return;
			}
			int next = w.at + 1, how = w.pathK[next];
			if (how != TL_WALK)
			{
				Vector3 q = Pos(w.path[next]);
				// (a lift: onto it while it is down, and up with it. mapway.zs MwStep calls it from beside it)
				if (how == TL_LIFT) { w.Add((q.xy, p.z), RSQCO_Tac.WALK, -1); w.Add(q, RSQCO_Tac.LIFT, w.pathL[next]); }
				else w.Add(q, how == TL_DROP ? RSQCO_Tac.DROP : how == TL_CLIMB ? RSQCO_Tac.CLIMB : how == TL_DOOR ? RSQCO_Tac.DOOR : RSQCO_Tac.TELE, w.pathL[next]);
				w.at = next; w.tryTo = -1;
				continue;
			}
			if (w.tryTo < 0)
			{
				// how far may it be at all? Walks only, and 300 units
				int t = next;
				while (t + 1 < n && w.pathK[t + 1] == TL_WALK && (Pos(w.path[t + 1]) - p).Length() < 300.0 && t < next + 24) t++;
				w.tryTo = t;
			}
			Vector3 q = Pos(w.path[w.tryTo]);
			if (w.tryTo == next || Clear(p, q)) { w.Add(q, RSQCO_Tac.WALK, -1); w.at = w.tryTo; w.tryTo = -1; }
			else w.tryTo = next + (w.tryTo - next) / 2;
		}
	}

	// ------------------------------------------------------------------------------------------------ round by another gate
	Array<double> fD; Array<int> fG, fQ;
	// how far every room is from p by the gates, and the gate one comes in by. no: a room that is not gone through
	private void Spread(Vector3 p, int from, int no)
	{
		fD.Clear(); fG.Clear(); fQ.Clear();
		for (int i = 0; i < nAreas; i++) { fD.Push(1000000.0); fG.Push(-1); }
		fD[from] = 0; fQ.Push(from);
		for (int i = 0; i < fQ.Size() && i < 1500; i++)
		{
			int r = fQ[i];
			if (r == no && r != from) continue;
			Vector3 at = p;
			if (fG[r] >= 0) at = GateAt(fG[r]);
			int guard = 0;
			for (int j = areaHead[r]; j >= 0 && guard++ < 64; j = agNext[j])
			{
				int g = agGate[j], o = gA[g] == r ? gB[g] : gA[g];
				if (gOne[g] == (gA[g] == r ? 2 : 1)) continue;             // (it goes the other way only)
				double d = fD[r] + (GateAt(g) - at).Length();
				if (d >= fD[o] - 1.0) continue;
				fD[o] = d; fG[o] = g; fQ.Push(o);
			}
		}
	}
	// about how far from p to q by the gates, -1 no way known
	int FarBy(Vector3 p, Vector3 q)
	{
		int from = AreaOf(p), to = AreaOf(q);
		if (from < 0 || to < 0 || nAreas == 0) return -1;
		if (from == to) return int((q - p).Length());
		Spread(p, from, -1);
		if (fD[to] >= 1000000.0) return -1;
		return int(fD[to] + (q - GateAt(fG[to])).Length());
	}
	int Flank(Actor who, Vector3 target, Vector3 front, int team, double climb)
	{
		int room = AreaOf(target), fr = AreaOf(front), me = AreaOf(who.pos);
		if (room < 0 || me < 0 || me == room || nAreas == 0 || flanks.Size() >= 8) return -1;
		int not = -1;
		if (fr >= 0 && fr != room) { Spread(front, fr, -1); not = fG[room]; }
		else
		{
			// (he is in it already, or nobody knows where: the gate nearest him)
			double least = 1000000.0;
			for (int j = 0; j < 64; j++) { int g = GateOf(room, j); if (g < 0) break; double d = (GateAt(g) - front).Length(); if (d < least) { least = d; not = g; } }
		}
		Spread(who.pos, me, room);
		int best = -1; double least = 1000000.0;
		for (int j = 0; j < 64; j++)
		{
			int g = GateOf(room, j);
			if (g < 0) break;
			if (g == not) continue;
			int o = gA[g] == room ? gB[g] : gA[g];
			if (fD[o] >= 1000000.0 || gOne[g] == (gA[g] == o ? 2 : 1)) continue;
			Vector3 p = GateAt(g);
			if (not >= 0 && (p - GateAt(not)).Length() < 128.0) continue;      // (as good as the same)
			Vector3 at = who.pos;
			if (fG[o] >= 0) at = GateAt(fG[o]);
			double d = fD[o] + (p - at).Length() + (o == fr && o != me ? 800.0 : 0.0);
			// (the start of 2026-12-28 12:23: he went in by the nearest other gate, saw none of them from it, and never fired)
			if (j < 32 && !Ray(p + (0, 0, 41.0), target + (0, 0, 32.0))) d += 700.0;
			if (abs(Actor.DeltaAngle(atan2(front.y - target.y, front.x - target.x), atan2(p.y - target.y, p.x - target.x))) < 35.0) d += 350.0;
			if ((p - target).Length() > 900.0) d += 400.0;
			if (d < least) { least = d; best = g; }
		}
		if (best < 0) return -1;
		// just inside it, on their side
		int c = gA[best] == room ? gCellA[best] : gCellB[best];
		for (int i = 0; i < h.squad.foes.Size() && i < 4; i++) if (h.squad.foes[i] != null) { Vector3 e = h.squad.foes[i].pos + (0, 0, h.squad.foes[i].height * 0.75); eyX.Push(e.x); eyY.Push(e.y); eyZ.Push(e.z); }
		if (team == 0) { eyX.Clear(); eyY.Clear(); eyZ.Clear(); }              // (a hunt: he does not know who sees him)
		int w = Ask(who, who.pos, Pos(c), team != 0 ? RSQCO_Tac.UNSEEN | RSQCO_Tac.APART : RSQCO_Tac.QUICK, team, climb, fr != me ? fr : -1);
		if (w < 0) return -1;
		let f = new("RSQCO_TacFlank");
		f.id = ++ids; f.way = w; f.gate = best; f.at = Pos(c); f.seen = level.maptime;
		flanks.Push(f);
		nFlank++;
		return f.id;
	}
	// (a hunt) no other gate, or both of you in one great room: a place some way on from where he takes you to be, out of its sight, and a way there that is not your trail
	int Round(Actor who, Vector3 place, Vector2 head, double climb)
	{
		int start = CellAt(place);
		if (start < 0 || flanks.Size() >= 8) return -1;
		int was = dNo.Size();
		if (was < cx.Size()) { dNo.Resize(cx.Size()); dG.Resize(cx.Size()); for (int i = was; i < dNo.Size(); i++) dNo[i] = 0; }
		dN++;
		dQ.Clear(); dQ.Push(start); dNo[start] = dN;
		double yaw = atan2(head.y, head.x);
		Array<int> best; Array<double> bw;
		for (int i = 0; i < dQ.Size() && i < 1600; i++)
		{
			int c = dQ[i];
			for (int k = 0; k < 4; k++)
			{
				int e = c * 4 + k, n = cTo[e];
				if (cHow[e] < TL_WALK || cHow[e] > TL_DOOR || dNo[n] == dN) continue;
				dNo[n] = dN; dQ.Push(n);
			}
			if ((i & 7) != 0) continue;
			Vector2 g = Flat(c) - place.xy;
			double far = g.Length(), off = abs(Actor.DeltaAngle(yaw, atan2(g.y, g.x)));
			if (far < 200.0 || far > 700.0 || off > 100.0) continue;
			double w = cos(off) * 2.0 - abs(far - 420.0) / 300.0;
			int k = best.Size();
			while (k > 0 && bw[k - 1] < w) k--;
			if (k >= 12) continue;
			best.Insert(k, c); bw.Insert(k, w);
			if (best.Size() > 12) { best.Pop(); bw.Pop(); }
		}
		int to = -1;
		for (int i = 0; i < best.Size() && to < 0; i++) if (!Ray(place + (0, 0, 41.0), Pos(best[i]) + (0, 0, 41.0))) to = best[i];
		if (to < 0 && best.Size() > 0) to = best[0];
		if (to < 0) return -1;
		// your trail costs him three times as much
		for (int i = max(h.tx.Size() - 200, 0); i < h.tx.Size(); i++) { int c = CellIn((h.tx[i], h.ty[i]), h.tz[i], 40.0); if (c >= 0) cUsed[c] = level.maptime + 350; }
		eyX.Clear(); eyY.Clear(); eyZ.Clear();
		int w = Ask(who, who.pos, Pos(to), RSQCO_Tac.APART, 0, climb, -1);
		if (w < 0) return -1;
		let f = new("RSQCO_TacFlank");
		f.id = ++ids; f.way = w; f.gate = -1; f.at = Pos(to); f.seen = level.maptime;
		flanks.Push(f);
		return f.id;
	}
	RSQCO_TacFlank FlankOf(int id) { for (int i = 0; i < flanks.Size(); i++) if (flanks[i].id == id) { flanks[i].seen = level.maptime; return flanks[i]; } return null; }
	void FlankOff(int id, bool all) { for (int i = 0; i < flanks.Size(); i++) if (flanks[i].id == id) { if (all) WayOff(flanks[i].way); flanks.Delete(i); return; } }

	// ------------------------------------------------------------------------------------------------ a spot
	Array<double> foX, foY, foZ, foE;       // SpotFoe: feet, and eyes over them
	bool laneOn; Vector3 lane; double laneWide;
	bool angOn; double angFrom, angLo, angHi; int angSide;
	Array<int> bfs, bfsNo; int bNo;
	Vector3 spAt, spPeek; int spKind;
	void SpotDone() { foX.Clear(); foY.Clear(); foZ.Clear(); foE.Clear(); laneOn = false; angOn = false; }

	// what is between him, standing at p, and eyes at e: RSQCO_Tac's ECover
	int Cover(Vector3 p, Vector3 e)
	{
		if (Ray(e, p + (0, 0, 24.0))) return RSQCO_Tac.OPEN;
		return Ray(e, p + (0, 0, 45.0)) ? RSQCO_Tac.LOW : RSQCO_Tac.FULL;
	}
	// is there something beside this square on the side f is? (Only a sign that a look is worth it)
	private bool Wall(int c, double fx, double fy)
	{
		double dx = fx - cx[c], dy = fy - cy[c];
		int k1 = dx > 0 ? 0 : 1, k2 = dy > 0 ? 2 : 3;
		if (abs(dy) > abs(dx)) { int t = k1; k1 = k2; k2 = t; }
		bool both = min(abs(dx), abs(dy)) * 2.0 > max(abs(dx), abs(dy));
		for (int i = 0; i < 2; i++)
		{
			int q = c;
			for (int j = 0; j < 2; j++)
			{
				int e = q * 4 + (i == 0 ? k1 : k2);
				int how = cHow[e];
				if (how == TL_NONE || how == TL_CLIMB || how == TL_DOOR || how == TL_LIFT) return true;
				if (how != TL_WALK) break;
				q = cTo[e];
			}
			if (!both) break;
		}
		return false;
	}
	// ---- the question, kept while it is worked on
	Actor pWho; Vector3 pAbout, pAim; double pFar, pLo, pHi, pNear; int pWant; Vector2 pLine; double pLong; bool pHides;
	Array<int> eV, eNo;             // by square: does it see `aim`, standing (1 yes), and in which question that was asked
	int nWall, nEdge;               // which of the two ways found it

	// may he stand there at all, for this question?
	private bool Fit1(int c)
	{
		Vector2 p = Flat(c), g = p - pAim.xy;
		double far = g.Length();
		if (far < pLo || far > pHi || (p - pAbout.xy).Length() < pNear) return false;
		int s = cSec[c];
		if (s >= 0 && (((pWant & RSQCO_Tac.NOHURT) != 0 && level.Sectors[s].damageamount > 0) || liftOf[s] > 0)) return false;
		if (angOn)
		{
			double t = Actor.DeltaAngle(angFrom, atan2(g.y, g.x));
			if (abs(t) < angLo || abs(t) > angHi || (angSide != 0 && t * angSide < 0)) return false;
		}
		if (laneOn)
		{
			Vector2 r = p - lane.xy;
			double along = r dot pLine;
			if (along > 0 && along < pLong && abs(r.x * pLine.y - r.y * pLine.x) < laneWide) return false;
		}
		return (pWant & RSQCO_Tac.FREE) == 0 || Taken(Pos(c), 64.0, pWho) == null;
	}
	// from there to what he is to see: do YOU stand in the line? (He took a spot behind you, held his fire at it, and left it again: 2026-12-29 03:18, tic 987)
	private bool Past(Vector2 p)
	{
		if (!laneOn) return true;
		Vector2 d = pAim.xy - p, r = lane.xy - p;
		double len = d.Length();
		if (len < 1.0) return true;
		d /= len;
		double along = r dot d;
		return along < 0 || along > len || abs(r.x * d.y - r.y * d.x) > 40.0;      // (32 is what marine.zs ThroughHim asks, from his muzzle)
	}
	private double Like1(int c)
	{
		Vector2 p = Flat(c);
		double w = 4.0 - (p - pWho.pos.xy).Length() / 90.0 - (p - pAbout.xy).Length() / 300.0 - ThreatAt(p.x, p.y) / 400.0;
		if ((pWant & RSQCO_Tac.SEES) != 0 && !Past(p)) w -= 1.0;
		if ((pWant & RSQCO_Tac.BESIDE) != 0 && foX.Size() > 0)
		{
			// (out of the cone somebody outside that opening looks in by; and something at his shoulder)
			Vector2 e = (foX[0], foY[0]);
			w += min(abs(Actor.DeltaAngle(atan2(pAim.y - e.y, pAim.x - e.x), atan2(p.y - e.y, p.x - e.x))) / 20.0, 2.5);
			if (Wall(c, e.x, e.y)) w += 0.7;
		}
		return w;
	}
	// A SEARCH FOR COVER IS SPREAD OVER TICS: SpotBegin, then SpotGo tic by tic, some squares and some lines each. All of it at once made single tics of
	// 8 to 23 ms in the start of 2026-12-28 12:40 (other lanes beside it). Spot() is the same thing gone through in one go, for the small questions.
	// One search at a time: any other question (SpotFoe, SpotLane, SpotAngle, Spot) ends one that is under way, and its asker asks again.
	const TM_SKC = 120;             // squares a tic
	const TM_SKR = 20;              // lines looked along a tic (one place may take some more). 10 of them were 0.06 ms at the most, 2026-12-29
	const TM_SKMORE = 3;            // ...and so many times TM_SPOTR and half that of TM_EDGER in all: with five that shoot, 44 lines were four squares of sixteen
	const TM_SKSMALL = 420;         // squares at the most, where no cover is asked for
	int skOn;                       // 0 none under way, 1 the floor about, 2 those by a wall, 3 looks from every fourth square, 4 which of them differ, 5 between those
	int skI, skRays, skLooked, skEnd;       // skEnd: 0 not ended, 1 found, -1 none
	Array<int> skB, skAt, skPc, skPk; Array<double> skW, skPw;
	void SpotStop() { if (skOn != 0) { skOn = 0; skEnd = -2; SpotDone(); } }
	// HOW GOOD IS IT? hdBad: 3 for each that sees him there, 1 for each of the two worst that sees his side; 0 he is hidden. The first with 0 ends the search; else the
	// least bad is kept till the end of it. (The first that would do was taken, with one or two of five looking in: that is half a cover)
	int hdBad, skBad, spBad; Vector3 rsAt, rsPeek; int rsKind;
	private bool SpotKeep()
	{
		if (hdBad <= 0) return true;
		if (skBad < 0 || hdBad < skBad) { skBad = hdBad; rsAt = spAt; rsPeek = spPeek; rsKind = spKind; }
		return false;
	}
	// he himself is asked of it (sharpalive.zs LxLikes), when he wants to be
	private bool SpotAsks()
	{
		if ((pWant & RSQCO_Tac.DIRECT) != 0 && !Clear(pAbout, spAt)) return false;
		if ((pWant & RSQCO_Tac.ASKS) == 0) return true;
		let r = RSQCO_Marine(pWho);
		return r == null || r.LxLikes(spAt);
	}
	private int SpotOver(bool good)
	{
		spBad = 0;
		if (!good && skBad >= 0) { spAt = rsAt; spPeek = rsPeek; spKind = rsKind; spBad = skBad; good = true; }
		skBad = -1;
		skOn = 0; skEnd = good ? 1 : -1;
		if (good) nGood++;
		SpotDone();
		return skEnd;
	}
	bool SpotBegin(Actor who, Vector3 about, double furthest, int want, Vector3 aim, double lo, double hi, double nearest)
	{
		SpotStop();
		int start = CellAt(about);
		nSpot++;
		skEnd = -1;
		if (start < 0 || who == null) { SpotDone(); return false; }
		pWho = who; pAbout = about; pAim = aim; pFar = furthest; pLo = lo; pHi = hi; pNear = nearest; pWant = want;
		pHides = (want & (RSQCO_Tac.COVERED | RSQCO_Tac.HIDDEN)) != 0 && foX.Size() > 0;
		pLine = aim.xy - lane.xy;
		pLong = max(pLine.Length(), 1.0);
		pLine /= pLong;
		bNo++;
		SpotRoom();
		bfs.Clear(); bfs.Push(start); bfsNo[start] = bNo;
		skB.Clear(); skW.Clear(); skAt.Clear(); skPc.Clear(); skPk.Clear(); skPw.Clear();
		skOn = 1; skI = 0; skRays = 0; skLooked = 0; skEnd = 0; skBad = -1;
		return true;
	}
	// (the floor known may have grown since the last tic)
	private void SpotRoom()
	{
		int was = bfsNo.Size();
		if (was >= cx.Size()) return;
		bfsNo.Resize(cx.Size()); eV.Resize(cx.Size()); eNo.Resize(cx.Size());
		for (int i = was; i < bfsNo.Size(); i++) { bfsNo[i] = 0; eV[i] = 0; eNo[i] = 0; }
	}
	bool Spot(Actor who, Vector3 about, double furthest, int want, Vector3 aim, double lo, double hi, double nearest)
	{
		return SpotBegin(who, about, furthest, want, aim, lo, hi, nearest) && SpotGo(1 << 24, 1 << 24) == 1;
	}
	// 1 found, -1 none, -2 it was broken off, 0 not ended yet
	int SpotGo(int cells, int rays)
	{
		double t0 = MSTimeF();
		int n = SpotGo1(cells, rays);
		spMost = max(spMost, MSTimeF() - t0);
		return n;
	}
	private int SpotGo1(int cells, int rays)
	{
		if (skOn == 0) return skEnd != 0 ? skEnd : -2;             // (0: a game loaded in the middle of one)
		if (pWho == null) { SpotStop(); return skEnd; }
		SpotRoom();
		int r0 = nRay, r1 = nRay + rays;
		bool once = rays > 1000;                                   // (all of it in this tic: no more lines than it ever was)
		if (skOn == 1)
		{
			int most = pHides && (pWant & RSQCO_Tac.SEES) != 0 ? TM_SPOTC : TM_SKSMALL;
			int till = min(most, skI + cells);
			for (; skI < bfs.Size() && skI < till; skI++) SpotCell(bfs[skI]);
			if (skI < bfs.Size() && skI < most) return 0;
			skOn = 2; skI = 0;
			if (cells < TM_SPOTC) return 0;
		}
		// those with a wall or a ledge beside them, on their side: the only ones he can duck behind
		if (skOn == 2)
		{
			int most2 = once ? TM_SPOTR : TM_SPOTR * TM_SKMORE;
			for (; skI < skB.Size() && skRays + nRay - r0 < most2; skI++)
			{
				if (nRay >= r1) { skRays += nRay - r0; return 0; }
				if (Suits(skB[skI], pWant, pAim, pHides) && SpotKeep()) { nWall++; return SpotOver(true); }
			}
			if (!pHides || (pWant & RSQCO_Tac.SEES) == 0 || (pWant & RSQCO_Tac.BESIDE) != 0) return SpotOver(false);
			if (skBad >= 0 && (once || skBad < 3)) return SpotOver(false);      // (nobody sees more than his shoulder there: that will do)
			skOn = 3; skI = 0; skRays = 0; r0 = nRay;
		}
		// at the edge of what the monster sees
		if (skOn == 3)
		{
			for (; skI < bfs.Size() && skI < TM_SPOTC && skLooked < TM_EDGES; skI++)
			{
				if (nRay >= r1) { skRays += nRay - r0; return 0; }
				int c = bfs[skI];
				if (((int(floor((cx[c] - org.x) / TM_C)) | int(floor((cy[c] - org.y) / TM_C))) & 3) != 0) continue;
				double far = (Flat(c) - pAim.xy).Length();
				if (far < pLo - 48.0 || far > pHi + 48.0) continue;
				skLooked++;
				Sees1(c);
				skAt.Push(c);
			}
			skOn = 4;
		}
		if (skOn == 4) { EdgePairs(); skOn = 5; skI = 0; }
		int most5 = once ? TM_EDGER : TM_EDGER * TM_SKMORE / 2;
		for (; skI < skPc.Size() && skRays + nRay - r0 < most5; skI++)
		{
			if (nRay >= r1) { skRays += nRay - r0; return 0; }
			if (Edge1(skPc[skI], skPk[skI])) { nEdge++; return SpotOver(true); }
		}
		return SpotOver(false);
	}
	private void SpotCell(int c)
	{
		for (int k = 0; k < 4; k++)
		{
			int e = c * 4 + k, n = cTo[e];
			if (cHow[e] != TL_WALK && cHow[e] != TL_DROP && cHow[e] != TL_CLIMB) continue;
			if (bfsNo[n] == bNo || (Flat(n) - pAbout.xy).Length() > pFar) continue;
			bfsNo[n] = bNo; bfs.Push(n);
		}
		if ((pHides && (pWant & RSQCO_Tac.BESIDE) == 0 && !Wall(c, foX[0], foY[0])) || !Fit1(c)) return;
		double w = Like1(c);
		int k = skB.Size();
		while (k > 0 && skW[k - 1] < w) k--;
		if (k >= 16) return;
		skB.Insert(k, c); skW.Insert(k, w);
		if (skB.Size() > 16) { skB.Pop(); skW.Pop(); }
	}
	private bool Sees1(int c)
	{
		if (eNo[c] == bNo) return eV[c] != 0;
		eNo[c] = bNo;
		eV[c] = Ray(Pos(c) + (0, 0, 41.0), pAim + (0, 0, 32.0)) ? 1 : 0;
		return eV[c] != 0;
	}
	// WHERE COVER REALLY IS. Not "a square with a wall beside it" (the start of 2026-12-28 12:23: 26 searches, nothing found; at that very place 37 squares were good and
	// the wall rule let one of them through): it is where a square that sees it lies beside one that does not. So: a look from every fourth square, TM_EDGES of them;
	// between two that differ, the squares between; and the hidden one of the pair is his, the other is where he steps to.
	// Tried outside the game on Doom II's own lines, 50 places a map against a crowd of four, the wall rule alone / with this: MAP01 32 / 40, MAP07 8 / 10, MAP11 20 / 34, MAP15 20 / 25
	const TM_EDGES = 40;
	const TM_EDGER = 72;            // lines looked along, at the most
	private void EdgePairs()
	{
		for (int i = 0; i < skAt.Size(); i++)
			for (int k = 0; k < 4; k += 2)
			{
				int c = skAt[i], q = c, j = 0;
				while (j < 4 && cHow[q * 4 + k] == TL_WALK) { q = cTo[q * 4 + k]; j++; }
				if (j < 4 || eNo[q] != bNo || eV[q] == eV[c]) continue;
				double w = Like1(c);
				int p = skPc.Size();
				while (p > 0 && skPw[p - 1] < w) p--;
				if (p >= 12) continue;
				skPc.Insert(p, c); skPk.Insert(p, k); skPw.Insert(p, w);
				if (skPc.Size() > 12) { skPc.Pop(); skPk.Pop(); skPw.Pop(); }
			}
	}
	private bool Edge1(int c, int k)
	{
		int on[5];
		on[0] = c;
		for (int j = 1; j < 5; j++)
		{
			if (cHow[on[j - 1] * 4 + k] != TL_WALK) return false;           // (a door may have shut since)
			on[j] = cTo[on[j - 1] * 4 + k];
		}
		for (int j = 0; j < 5; j++) Sees1(on[j]);
		for (int j = 0; j < 4; j++)
		{
			if (eV[on[j]] == eV[on[j + 1]]) continue;
			int by = eV[on[j + 1]] != 0 ? -1 : 1, from = by < 0 ? j : j + 1, seer = by < 0 ? on[j + 1] : on[j];
			if (!Past(Flat(seer))) continue;
			// that one, or one further in
			for (int g = 0; g < 2; g++)
			{
				int t = from + by * g;
				if (t < 0 || t > 4 || eV[on[t]] != 0) break;
				if (!Fit1(on[t])) continue;
				int kind = Hides1(on[t], pWant);
				if (kind < 0) continue;
				spAt = Pos(on[t]); spPeek = Pos(seer); spKind = kind | RSQCO_Tac.CORNER;
				if (SpotAsks() && SpotKeep()) return true;
			}
		}
		return false;
	}
	// FROM HOW MANY OF THEM MAY HE BE SEEN THERE? Not from the first, which is the worst for him; of three to five one of the others, of six to eight two.
	// (It had to hide him from all eight: MAP11, 2026-12-28, in cover 26 s of 415. Cover is where fewer can shoot at him than where he stands)
	int Bare(int n) { return n < 3 ? 0 : n < 6 ? 1 : 2; }
	// covered from them, but for so many? How; -1 no. And how well (hdBad)
	private int Hides1(int c, int want)
	{
		Vector3 p = Pos(c);
		int kind = 0, seen = 0, may = (want & RSQCO_Tac.HIDDEN) != 0 ? 0 : Bare(min(foX.Size(), 8));
		for (int i = 0; i < foX.Size() && i < 8; i++)
		{
			int k = Cover(p, (foX[i], foY[i], foZ[i] + foE[i]));
			if (k == RSQCO_Tac.OPEN || (k == RSQCO_Tac.LOW && (want & RSQCO_Tac.HIDDEN) != 0)) { if (i == 0 || ++seen > may) return -1; continue; }
			if (k == RSQCO_Tac.LOW) kind = RSQCO_Tac.LOW; else if (kind == 0) kind = RSQCO_Tac.FULL;
		}
		// his box is 32 wide and what is hidden so far is its middle: a hand's breadth inside the edge, and every bullet finds his shoulder
		hdBad = seen * 3;
		for (int i = 0; i < foX.Size() && i < 2; i++)
		{
			Vector3 e = (foX[i], foY[i], foZ[i] + foE[i]);
			Vector2 d = e.xy - p.xy;
			double len = d.Length();
			if (len < 1.0) continue;
			Vector3 q = (-d.y / len * 14.0, d.x / len * 14.0, 0);
			if (Ray(e, p + q + (0, 0, 24.0)) || Ray(e, p - q + (0, 0, 24.0))) hdBad++;
		}
		return kind;
	}
	private bool Suits(int c, int want, Vector3 aim, bool hides)
	{
		Vector3 p = Pos(c);
		int kind = 0;
		hdBad = 0;
		if (hides) { kind = Hides1(c, want); if (kind < 0) return false; }
		spAt = p; spPeek = p; spKind = kind;
		if ((want & RSQCO_Tac.SEES) == 0) return SpotAsks();
		Vector3 to = aim + (0, 0, 32.0);
		// (seen by him he shoots at, and nothing to get behind: the last choice. tacengine.zs Find)
		if (Past(Flat(c)) && Ray(p + (0, 0, 41.0), to)) { if (hides && (kind & RSQCO_Tac.LOW) == 0) hdBad += 4; return SpotAsks(); }
		// a step or two to a side, and he sees past it
		bool wide = abs(aim.x - p.x) > abs(aim.y - p.y);
		for (int s = 0; s < 2; s++)
		{
			int k = wide ? 2 + s : s, q = c;
			for (int j = 0; j < 2; j++)
			{
				int e = q * 4 + k;
				if (cHow[e] != TL_WALK) break;
				q = cTo[e];
				if (!Past(Flat(q)) || !Ray(Pos(q) + (0, 0, 41.0), to)) continue;
				spPeek = Pos(q); spKind = kind | RSQCO_Tac.CORNER;
				return SpotAsks();
			}
		}
		return false;
	}
	// about how far on foot, at once: -1 when it is not found within so many squares
	Array<int> dNo, dG, dQ; int dN;
	int Walk(Vector3 p, Vector3 q)
	{
		int from = CellAt(p), to = CellAt(q);
		if (from < 0 || to < 0) return -1;
		int was = dNo.Size();
		if (was < cx.Size()) { dNo.Resize(cx.Size()); dG.Resize(cx.Size()); for (int i = was; i < dNo.Size(); i++) dNo[i] = 0; }
		dN++;
		dQ.Clear(); dQ.Push(from); dNo[from] = dN; dG[from] = 0;
		for (int i = 0; i < dQ.Size() && i < 1600; i++)
		{
			int c = dQ[i];
			if (c == to) return int(dG[c] * TM_C * 0.8);            // (squares go round corners: a slanting way is shorter)
			for (int k = 0; k < 4; k++)
			{
				int e = c * 4 + k, n = cTo[e];
				if (cHow[e] < TL_WALK || cHow[e] > TL_CLIMB || dNo[n] == dN) continue;
				dNo[n] = dN; dG[n] = dG[c] + 1; dQ.Push(n);
			}
		}
		return -1;
	}

	// ------------------------------------------------------------------------------------------------ once a tic (RSQCO_Handler TacTick)
	int nFelt, nRay, nWays, nFound, nFlank, nSpot, nGood, slow, said, tics, did0, did1;
	double ms, msMost; int mostFelt, mostRay, mostStage;
	bool Ready() { return lineAt >= level.Lines.Size() && (cx.Size() >= 600 || Done()) && nRooms > 0; }
	double ptMost[11], spMost;      // the longest, in ms: the lines, floor asked again, floor felt, the six steps of the rooms, dangers, ways; and one go at a search for a spot
	private double Part(int i, double since) { double t = MSTimeF(); ptMost[i] = max(ptMost[i], t - since); return t; }
	void PartsSaid()
	{
		Console.Printf("RSQCO TAC longest: lines %.2f, again %.2f, felt %.2f, rooms %.2f %.2f %.2f %.2f %.2f %.2f, dangers %.2f, ways %.2f; a spot %.2f", ptMost[0], ptMost[1], ptMost[2], ptMost[3], ptMost[4], ptMost[5], ptMost[6], ptMost[7], ptMost[8], ptMost[9], ptMost[10], spMost);
		for (int i = 0; i < 11; i++) ptMost[i] = 0;
		spMost = 0;
	}
	void Tick(PlayerPawn you)
	{
		if (pw == 0 || h.squad == null) return;
		a = h.squad.Feels(you);
		if (a == null) return;
		double t0 = MSTimeF();
		int f0 = nFelt, r0 = nRay;
		if (agReady == 0) { agReady = 1; agSec = -1; }
		// (which part of it a long tic was: the 32 ms and the 223 ms of 2026-12-28 could not be told)
		double p1 = t0;
		if (lineAt < level.Lines.Size()) { Lines(); Part(0, p1); }
		else
		{
			Again(); p1 = Part(1, p1);
			Grow(you, h.squad.Fighting()); p1 = Part(2, p1);
			int st = aStage;
			Rooms(); p1 = Part(3 + st, p1);
			Dangers(); p1 = Part(9, p1);
			Ways1(); Part(10, p1);
		}
		double t = MSTimeF() - t0;
		ms += t; tics++;
		if (t > msMost) { msMost = t; mostFelt = nFelt - f0; mostRay = nRay - r0; mostStage = aStage; }
		if (level.maptime > said + 350)
		{
			if (h.Debug()) Console.Printf("RSQCO TAC cost %.3f ms a tic, WORST %.2f (felt %d, lines %d, rooms' stage %d); floor %d squares%s%s, rooms %d gates %d, ways %d found %d slowest %d tics, spots %d of %d (%d by a wall, %d at an edge), flanks %d, in the squad's tic most %.2f", ms / max(tics, 1), msMost, mostFelt, mostRay, mostStage, cx.Size(), Done() ? ", all of it" : "", full ? ", FULL" : "", nAreas, gA.Size(), nWays, nFound, slow, nGood, nSpot, nWall, nEdge, nFlank, h.squad.msMost);
			if (h.Debug()) PartsSaid();
			ms = 0; tics = 0; msMost = 0; said = level.maptime;
		}
	}
	int agReady;
}

extend class RSQCO_Handler
{
	transient RSQCO_TacMind tac;
	// (squad.zs SquadTick) while it is wanted
	void TacTick(PlayerPawn you)
	{
		if (!TacOn()) return;
		if (TacByEngine()) { tac = null; tacEng.KeepUp(); return; }      // (the engine knows it: tacengine.zs)
		if (tac == null) tac = RSQCO_TacMind.Begin(self);
		tac.Tick(you);
	}
}

// ---- WHAT IS ASKED. The names are those of this lane's TacMap in RS_Engine feature/tacmap, so that the squad's files say the same whichever answers
class RSQCO_Tac play
{
	enum EWayState { NOTICKET, WORKING, FOUND, NOWAY }
	enum EMood { QUICK = 0, UNSEEN = 1, SAFE = 2, APART = 4, WIDE = 8 }
	enum EStep { NOSTEP, WALK, DROP, CLIMB, JUMP, DOOR, LIFT, TELE }
	enum ECover { OPEN = 0, LOW = 1, CORNER = 2, FULL = 4 }
	// BESIDE: it need have no wall by it (hidden from what is outside an opening, and he sees the opening). ASKS: the marine who asks is asked himself of each that would do
	enum ESpot { COVERED = 1, SEES = 2, HIDDEN = 4, FREE = 8, NOHURT = 16, BESIDE = 32, ASKS = 64, DIRECT = 128 }      // DIRECT: a straight walk from the place it is asked about

	private static RSQCO_TacMind Mind() { let h = RSQCO_Handler(EventHandler.Find("RSQCO_Handler")); return h != null ? h.tac : null; }
	// the engine's, if it is that: null else (tacengine.zs)
	private static RSQCO_TacEng Eng() { let h = RSQCO_Handler(EventHandler.Find("RSQCO_Handler")); return h != null ? h.tacEng : null; }
	static bool ByEngine() { return Eng() != null; }
	static bool Ready() { let e = Eng(); if (e != null) return e.Ready(); let m = Mind(); return m != null && m.Ready(); }

	static int AskWay(Actor who, Vector3 to, int mood, int team, double climb, double gap) { let e = Eng(); if (e != null) return e.AskWay(who, to, mood, team, climb, gap); let m = Mind(); return m != null && who != null ? m.Ask(who, who.pos, to, mood, team, climb, -1) : -1; }
	static void WayEyes(Actor eye)
	{
		let e = Eng(); if (e != null) { e.Eye(eye); return; }
		let m = Mind();
		if (m == null || eye == null || m.eyX.Size() >= 4) return;
		m.eyX.Push(eye.pos.x); m.eyY.Push(eye.pos.y); m.eyZ.Push(eye.pos.z + eye.height * 0.75);
	}
	// (those of WayEyes are forgotten)
	static void EyesOff()
	{
		let e = Eng(); if (e != null) { e.EyesOff(); return; }
		let m = Mind(); if (m != null) { m.eyX.Clear(); m.eyY.Clear(); m.eyZ.Clear(); }
	}
	static int WayState(int t) { let e = Eng(); if (e != null) return e.WayState(t); let m = Mind(); if (m == null) return NOTICKET; let w = m.WayOf(t); return w != null ? w.how : NOTICKET; }
	static int WaySteps(int t) { let e = Eng(); if (e != null) return e.WaySteps(t); let m = Mind(); if (m == null) return 0; let w = m.WayOf(t); return w != null && w.how == FOUND ? w.x.Size() : 0; }
	static Vector3, int, int WayStep(int t, int i)
	{
		let e = Eng(); if (e != null) { Vector3 p; int k, ln; [p, k, ln] = e.WayStep(t, i); return p, k, ln; }
		let m = Mind();
		RSQCO_TacWay w = null;
		if (m != null) w = m.WayOf(t);
		if (w == null || i < 0 || i >= w.x.Size()) return (0, 0, 0), NOSTEP, -1;
		return (w.x[i], w.y[i], w.z[i]), w.k[i], w.l[i];
	}
	static double WayLength(int t) { let e = Eng(); if (e != null) return e.WayLength(t); let m = Mind(); if (m == null) return 0; let w = m.WayOf(t); return w != null ? w.len : 0.0; }
	static bool WayPartial(int t) { let e = Eng(); if (e != null) return e.WayPartial(t); let m = Mind(); if (m == null) return true; let w = m.WayOf(t); return w == null || w.part; }
	static void DropWay(int t) { let e = Eng(); if (e != null) { e.DropWay(t); return; } let m = Mind(); if (m != null) m.WayOff(t); }

	static bool Straight(Actor who, Vector3 p, Vector3 q) { let e = Eng(); if (e != null) return e.Straight(who, p, q); let m = Mind(); return m != null && m.Clear(p, q); }
	static bool Clear(Vector3 p, Vector3 q) { let e = Eng(); if (e != null) return e.Clear(p, q); let m = Mind(); return m != null && m.Ray(p, q); }
	static int Distance(Actor who, Vector3 p, Vector3 q) { let e = Eng(); if (e != null) return e.Distance(who, p, q); let m = Mind(); return m != null ? m.Walk(p, q) : -1; }

	static int AreaAt(Vector3 p) { let e = Eng(); if (e != null) return e.AreaAt(p); let m = Mind(); return m != null ? m.AreaOf(p) : -1; }
	static Vector3, int AreaInfo(int r)
	{
		let e = Eng(); if (e != null) { Vector3 p; int n; [p, n] = e.AreaInfo(r); return p, n; }
		let m = Mind();
		if (m == null || r < 0 || r >= m.nAreas || m.areaMid[r] < 0) return (0, 0, 0), 0;
		return m.Pos(m.areaMid[r]), m.GatesOf(r);
	}
	static int AreaGate(int r, int i) { let e = Eng(); if (e != null) return e.AreaGate(r, i); let m = Mind(); return m != null ? m.GateOf(r, i) : -1; }
	static int FarBy(Vector3 p, Vector3 q) { let e = Eng(); if (e != null) return e.Distance(e.h.marine, p, q); let m = Mind(); return m != null ? m.FarBy(p, q) : -1; }
	static int GateKind(int g) { let e = Eng(); if (e != null) return e.GateKind(g); let m = Mind(); if (m == null || g < 0 || g >= m.gHow.Size()) return NOSTEP; int how = m.gHow[g]; return how == RSQCO_TacMind.TL_DOOR ? DOOR : how == RSQCO_TacMind.TL_LIFT ? LIFT : how == RSQCO_TacMind.TL_DROP ? DROP : how == RSQCO_TacMind.TL_CLIMB ? CLIMB : WALK; }
	// where, the way from its room a into b, about how wide, its kind (EStep), a, b
	static Vector3, double, double, int, int, int GateInfo(int g)
	{
		let e = Eng(); if (e != null) { Vector3 p; double yaw, across; int k, a, b; [p, yaw, across, k, a, b] = e.GateInfo(g); return p, yaw, across, k, a, b; }
		let m = Mind();
		if (m == null || g < 0 || g >= m.gA.Size()) return (0, 0, 0), 0, 0, NOSTEP, -1, -1;
		Vector2 d = m.Flat(m.gCellB[g]) - m.Flat(m.gCellA[g]);
		return m.GateAt(g), atan2(d.y, d.x), m.gN[g] * 24.0 + 32.0, GateKind(g), m.gA[g], m.gB[g];
	}
	// (from the middle of one to the middle of the other. Only a hint)
	static bool AreaSees(int r, int o)
	{
		let e = Eng(); if (e != null) return e.AreaSees(r, o);
		let m = Mind();
		if (m == null || r < 0 || o < 0 || r >= m.nAreas || o >= m.nAreas || m.areaMid[r] < 0 || m.areaMid[o] < 0) return true;
		return m.Ray(m.Pos(m.areaMid[r]) + (0, 0, 41.0), m.Pos(m.areaMid[o]) + (0, 0, 41.0));
	}
	static int GateSide(int g, int i) { let e = Eng(); if (e != null) return e.GateSide(g, i); let m = Mind(); if (m == null || g < 0 || g >= m.gA.Size()) return -1; return i == 0 ? m.gA[g] : m.gB[g]; }
	static Actor ClaimedBy(Vector3 p, double within) { let e = Eng(); if (e != null) return e.ClaimedBy(p, within); let m = Mind(); return m != null ? m.Taken(p, within, null) : null; }
	static int ThreatAt(Vector3 p) { let e = Eng(); if (e != null) return e.ThreatAt(p); let m = Mind(); return m != null ? m.ThreatAt(p.x, p.y) : 0; }
	// straight out of a room by this gate of it, as far as it is open there, `most` at the most: the place, and how far that is
	static Vector3, double GateOut(int g, int room, double most)
	{
		Vector3 p; double yaw, across; int kind, a, b;
		[p, yaw, across, kind, a, b] = GateInfo(g);
		if (a < 0) return p, 0.0;
		if (a != room) yaw += 180.0;
		Vector3 u = (cos(yaw), sin(yaw), 0), up = (0, 0, 41.0);
		double far = 0;
		for (double d = 32.0; d <= most; d += 32.0) { if (!Clear(p + up, p + u * d + up)) break; far = d; }
		return p + u * far, far;
	}
	static Vector3 GatePos(int g) { let e = Eng(); if (e != null) return e.GatePos(g); let m = Mind(); if (m == null || g < 0 || g >= m.gA.Size()) return (0, 0, 0); return m.GateAt(g); }

	static void SpotFoe(Actor f)
	{
		let e = Eng(); if (e != null) { e.Foe(f); return; }
		let m = Mind();
		if (m == null) return;
		m.SpotStop();
		if (f == null || m.foX.Size() >= 8) return;
		m.foX.Push(f.pos.x); m.foY.Push(f.pos.y); m.foZ.Push(f.pos.z); m.foE.Push(f.height * 0.75);
	}
	// ...or a place where nobody is yet: its floor, and how high over it the eyes would be
	static void SpotEye(Vector3 p, double up)
	{
		let e = Eng(); if (e != null) { e.FoeEye(p, up); return; }
		let m = Mind();
		if (m == null) return;
		m.SpotStop();
		if (m.foX.Size() >= 8) return;
		m.foX.Push(p.x); m.foY.Push(p.y); m.foZ.Push(p.z); m.foE.Push(up);
	}
	static bool SpotBusy() { let e = Eng(); if (e != null) return false; let m = Mind(); return m == null || m.skOn != 0; }
	// how good the last one found is: 0 he is hidden from all of them, his shoulders too (SpotKeep)
	static int SpotBad() { let e = Eng(); if (e != null) return e.spBad; let m = Mind(); return m != null ? m.spBad : 0; }
	static void SpotLane(Vector3 p, double wide) { let e = Eng(); if (e != null) { e.Lane(p, wide); return; } let m = Mind(); if (m != null) { m.SpotStop(); m.laneOn = true; m.lane = p; m.laneWide = wide; } }
	static void SpotAngle(double from, double lo, double hi, int side) { let e = Eng(); if (e != null) { e.Angle(from, lo, hi, side); return; } let m = Mind(); if (m != null) { m.SpotStop(); m.angOn = true; m.angFrom = from; m.angLo = lo; m.angHi = hi; m.angSide = side; } }
	static bool, Vector3, int, Vector3 FindSpot(Actor who, Vector3 about, double furthest, int want, Vector3 aim, double lo, double hi, int team, double nearest)
	{
		let e = Eng(); if (e != null) { e.bOk = false; bool ok = e.Find(who, about, furthest, want, aim, lo, hi, team, nearest); return ok, e.spAt, e.spKind, e.spPeek; }
		let m = Mind();
		if (m == null || who == null || !m.Spot(who, about, furthest, want, aim, lo, hi, nearest)) return false, (0, 0, 0), OPEN, (0, 0, 0);
		return true, m.spAt, m.spKind, m.spPeek;
	}
	// the same, spread over tics: BeginSpot (after SpotFoe and the others), then StepSpot every tic: 0 not ended yet, 1 found, -1 none, -2 broken off by another question
	// (the number of the question, 0 if it can not be asked: with it only his own answer is taken, never that of one who asked in between)
	static int BeginSpot(Actor who, Vector3 about, double furthest, int want, Vector3 aim, double lo, double hi, double nearest)
	{
		let e = Eng(); if (e != null) return e.BeginSpot(who, about, furthest, want, aim, lo, hi, nearest);
		let m = Mind();
		return m != null && m.SpotBegin(who, about, furthest, want, aim, lo, hi, nearest) ? m.bNo : 0;
	}
	static int, Vector3, int, Vector3 StepSpot(int id)
	{
		let e = Eng(); if (e != null) { int k = e.StepSpot(id); return k, e.spAt, e.spKind, e.spPeek; }
		let m = Mind();
		if (m == null || m.bNo != id) return -2, (0, 0, 0), OPEN, (0, 0, 0);
		int n = m.SpotGo(RSQCO_TacMind.TM_SKC, RSQCO_TacMind.TM_SKR);
		return n, m.spAt, m.spKind, m.spPeek;
	}
	static void StopSpot() { let e = Eng(); if (e != null) { e.SpotsOff(); return; } let m = Mind(); if (m != null) m.SpotStop(); }
	static int MayBare(int n) { return n < 3 ? 0 : n < 6 ? 1 : 2; }      // (RSQCO_TacMind.Bare says why)
	static int CoverAt(Vector3 p, Vector3 from) { let e = Eng(); if (e != null) return e.CoverAt(p, from); let m = Mind(); return m != null ? m.Cover(p, from + (0, 0, 42.0)) : OPEN; }

	static int AskFlank(Actor who, Vector3 target, Vector3 front, int team, double climb, double gap) { let e = Eng(); if (e != null) return e.AskFlank(who, target, front, team, climb, gap); let m = Mind(); return m != null && who != null ? m.Flank(who, target, front, team, climb) : -1; }
	static int AskRound(Actor who, Vector3 place, Vector2 head, double climb) { let e = Eng(); if (e != null) return e.AskRound(who, place, head, climb); let m = Mind(); return m != null && who != null ? m.Round(who, place, head, climb) : -1; }
	static int FlankState(int t) { let e = Eng(); if (e != null) return e.FlankState(t); let m = Mind(); if (m == null) return NOTICKET; let f = m.FlankOf(t); return f != null ? WayState(f.way) : NOTICKET; }
	static int, int, Vector3 FlankInfo(int t)
	{
		let e = Eng(); if (e != null) { int w, g; Vector3 p; [w, g, p] = e.FlankInfo(t); return w, g, p; }
		let m = Mind();
		RSQCO_TacFlank f = null;
		if (m != null) f = m.FlankOf(t);
		if (f == null) return -1, -1, (0, 0, 0);
		return f.way, f.gate, f.at;
	}
	static void DropFlank(int t) { let e = Eng(); if (e != null) { e.DropFlank(t); return; } let m = Mind(); if (m != null) m.FlankOff(t, true); }

	static bool Claim(Actor who, Vector3 p, int tics, int team) { let e = Eng(); if (e != null) return e.Claim(who, p, tics, team); let m = Mind(); return m != null && who != null && m.Claim(who, p, tics); }
	static void Release(Actor who, int team) { let e = Eng(); if (e != null) { e.Release(who, team); return; } let m = Mind(); if (m != null) m.Release(who); }
	static void Threat(int team, Vector3 p, double far, int how, int tics) { let e = Eng(); if (e != null) { e.Threat(team, p, far, how, tics); return; } let m = Mind(); if (m != null) m.Threat(p, far, how, tics); }
	static void Hurt(int team, Vector3 p, int how) { let e = Eng(); if (e != null) { e.Hurt(team, p, how); return; } let m = Mind(); if (m != null) m.Hurt(p, how); }
}
