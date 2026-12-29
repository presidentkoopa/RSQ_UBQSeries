// RSQ Companion: HE LEARNS THE MAP, AND FINDS HIS OWN WAY ABOUT IT. The owner, 2026-12-28: "Build the map memory". NOT COMPILED IN THE ENGINE, NOT RUN (notes/TO_TEST.md, top).
//
// Until now he had your trail (400 crumbs of it) and the floor within 960 units (squad.zs RSQCO_Field). Now he keeps every place either of you has walked, all over the map.
// Switch: Learns The Map (rsqco_chart, on). Off, nothing here is asked and he is as he was.
//
// SINCE 12-28 THE LEVEL IS KNOWN beyond what anybody has walked: tacmind.zs feels it out ("the engine" below is that). While it is there (tacsquad.zs
// TacReady) MwAsk asks IT for the way and MwStep walks it, by the same code as ever: a walk, a drop, a ledge, a gap, a door, a lift, a teleporter. What is
// below, the chart, stays for two things: WHERE THE SQUAD HAS BEEN, and the way he finds by himself while the engine has none for him.
//   Knows The Level (rsqco_knows)   1 he knows every room from the start. 0 only where one of you has been: a way of the engine's that goes anywhere else
//                                   is no way, and he looks on his own chart.
// A way of the engine's that asks for a door or a lift he never works (one that works once: marine.zs UseLine) is no way either.
//
//   GO WHERE I POINT   no straight way there: he goes round by the ways he knows. None known: the shake of the head, as ever.
//   BACK TO HIS POST   caught on something, or put off it by a fight: he looks for a way before he gives it up.
//   COMING TO YOU      your trail is a long way round: he takes the short one. And before he would be put beside you (marine.zs CatchUp) he tries to walk it,
//                      unless it is going badly for you, or you are DOWN: then he is put there, as before.
//   GOING ROUND        nowhere on the floor by you to go round to (squad.zs): he goes round by rooms you have both been through, doors opened on the way.
//   CUTTING YOU OFF    in a hunt, from further off than cutoff.zs could look. He goes by the same hint as ever, never by where you are.
//
// WHAT HE KEEPS (RSQCO_Chart). PLACES, and WAYS from one to another. A place is put down only where the last one can no longer be walked straight to, at the last
// spot from which it could be; so a corner has one and a long hall few. A way is one of
//   WALK    both ways, tried with a body of his size. A door on it is known by its line.
//   DROP    one way, down.      CLIMB   one way, up a ledge no higher than he can take (marine.zs TryMantle).      JUMP   one way, over a gap you jumped.
//   LIFT    the same spot at two heights, and the line that works it.      TELE   one way, the teleporter you took.
// Places that see one another are joined as time allows, one pair a tic, so he can cut across a room you went round the edge of.
// HE KNOWS NOTHING NEITHER OF YOU HAS WALKED. A switch, an exit, a line that works once: never his (marine.zs UseLine).
//
// A SEARCH is A* over it, CH_POPS places a tic. A way that failed him is left alone for a while, twice as long each time, till somebody walks it.
//
// WHERE IT IS FROM: read, no line of any is here (CREDITS.txt; notes/BOT_MINING.md has file and line).
//   ZetaBot (Gustavo Ramos Rehermann, MIT): a place at the last spot that still had the old one in sight; the teleporter one way. AND WHAT NOT TO DO: its whole search in one tic.
//   YaPB (Unlicense): how near counts as there, by what comes next; a clock on every single way; the jump kept as it was jumped.
//   ReGameDLL_CS (MIT): a number on each search, so that nothing has to be wiped; one more cost for each kind of way.
// EVERY NUMBER HERE IS THIS LANE'S OWN, none tried, but for those said to be another file's.

// ---- somebody whose steps are kept
class RSQCO_Walker play
{
	bool on;
	int cur;                        // the place he was at last
	Vector3 was, kept, good;        // a tic ago; the last spot looked at; the last with a straight way from cur
	bool air, rose; Vector3 off; double peak;
	bool ride; int rideN; Vector3 rideAt; Sector rideS;
	Sector sec; double secD;
}

class RSQCO_Chart play
{
	enum EWay { WALK, DROP, CLIMB, JUMP, LIFT, TELE }
	const CH_MOST = 2000;           // places
	const CH_SLOTS = 10;            // ways out of one
	const CH_BOX = 256.0;           // they are looked up by squares this wide
	const CH_HASH = 1024;
	const CH_STEP = 24.0;           // he is looked at every this far (handler.zs STEP)
	const CH_LONG = 208.0;          // no way longer than this
	const CH_SAME = 28.0;           // this near a place is at it
	const CH_BODY = 16.0;           // a way is felt every this far: half his width
	const CH_POPS = 48;
	const CH_LINES = 256;           // lines read a tic, at the start
	const CH_GAP = 160.0;           // the widest jump kept: 8 up is 16 tics, at 10 a tic (marine.zs JUMP_Z)
	const CH_FALL = 256.0;          // further out than this it was no fall
	const CH_ILL = 700;             // a way that failed is left alone this long, then twice, four and eight times that
	const CH_NO = -1000000.0;

	// places
	Array<double> nx, ny, nz, nOver;        // nOver: how far over the sector's own floor (a bridge)
	Array<int> nNext, nLift;                // the next in its square; the line of the lift it is on, or -1
	int box[CH_HASH];
	// ways: CH_SLOTS of them for each place
	Array<int> wTo, wKind, wLine, wIll, wBad;
	Array<int> wSure;                       // walked, not only felt
	Array<int> qA, qB; int qHead;           // pairs to be tried
	Array<int> doorOf; int doorAt;          // for each sector the line of its door + 1
	int nWays, nTele, made;
	bool full;

	// a search
	Array<int> sSeen, sBack; Array<double> sG; Array<int> sDone;
	Array<double> hF; Array<int> hN;
	Array<double> dear;                      // what a place costs more, for this search only
	Array<int> taxed;
	int sNo, sState, sFrom, sTo, sTic;      // sState: 0 none, 1 at it, 2 found, 3 no way
	double sLen;
	RSQCO_Marine sWho;
	double ms, msMost; int msTics, msSaid, nSearch, nFound;

	static RSQCO_Chart Begin()
	{
		let c = new("RSQCO_Chart");
		for (int i = 0; i < CH_HASH; i++) c.box[i] = -1;
		c.doorOf.Resize(level.Sectors.Size());
		for (int i = 0; i < c.doorOf.Size(); i++) c.doorOf[i] = 0;
		return c;
	}

	Vector3 At(int n) { return (nx[n], ny[n], nz[n]); }
	Vector2 Flat(int n) { return (nx[n], ny[n]); }
	private int Sq(double v) { return int(floor(v / CH_BOX)); }
	private int Bucket(int x, int y) { return (x * 7919 + y * 104729) & (CH_HASH - 1); }
	private double Far(int a, int b) { return (At(a) - At(b)).Length(); }

	// ------------------------------------------------------------------------------------------------ the floor
	// the floor under his box there, from one at z: CH_NO when he does not fit, or it is more than a step up or down (squad.zs RSQCO_Field Holds)
	private double Floor1(RSQCO_Feeler a, Vector2 p, double z)
	{
		a.SetZ(z);
		FCheckPosition tm;
		if (!a.CheckPosition(p, false, tm))
		{
			Actor b = a.BlockingMobj;
			if (b == null || !(b.bIsMonster || b.player != null || b is "RSQCO_Marine")) return CH_NO;
			a.bThruActors = true;
			bool fine = a.CheckPosition(p, false, tm);
			a.bThruActors = false;
			if (!fine) return CH_NO;
		}
		if (abs(tm.floorz - z) > a.MaxStepHeight || tm.ceilingz - max(tm.floorz, z) < a.height || !level.IsPointInLevel((p, tm.floorz + 1.0))) return CH_NO;
		return tm.floorz;
	}
	// has either of you been about here?
	const CH_KNOWN = 176.0;         // a hall's places are up to CH_LONG apart, and one may have walked down its other side
	bool Known(Vector3 p)
	{
		int x = Sq(p.x), y = Sq(p.y);
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
			for (int m = box[Bucket(x + i, y + j)]; m >= 0; m = nNext[m]) if ((Flat(m) - p.xy).Length() < CH_KNOWN && abs(nz[m] - p.z) < 72.0) return true;
		return false;
	}
	// can he walk straight from p to q?
	bool Clear(RSQCO_Feeler a, Vector3 p, Vector3 q)
	{
		Vector2 d = q.xy - p.xy;
		double len = d.Length();
		if (len > CH_LONG * 1.5) return false;
		int n = int(len / CH_BODY) + 1;
		double z = p.z;
		for (int i = 1; i <= n; i++)
		{
			z = Floor1(a, p.xy + d * (double(i) / n), z);
			if (z <= CH_NO) return false;
		}
		return abs(z - q.z) <= a.MaxStepHeight;
	}

	// ------------------------------------------------------------------------------------------------ places and ways
	private int Place(Vector3 p)
	{
		if (nx.Size() >= CH_MOST) { full = true; return -1; }
		int n = nx.Size();
		nx.Push(p.x); ny.Push(p.y); nz.Push(p.z);
		nOver.Push(p.z - RSQCO_Marine.FloorAt(p.xy));
		int b = Bucket(Sq(p.x), Sq(p.y));
		nNext.Push(box[b]); box[b] = n;
		nLift.Push(-1);
		for (int i = 0; i < CH_SLOTS; i++) { wTo.Push(-1); wKind.Push(0); wLine.Push(-1); wIll.Push(0); wBad.Push(0); wSure.Push(0); }
		sSeen.Push(0); sBack.Push(-1); sG.Push(0); sDone.Push(0); dear.Push(0);
		// who could be walked straight to from here? Tried later, a pair a tic
		int x = Sq(p.x), y = Sq(p.y), asked = 0;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
		{
			for (int m = box[Bucket(x + i, y + j)]; m >= 0; m = nNext[m])
			{
				if (m == n || Sq(nx[m]) != x + i || Sq(ny[m]) != y + j || asked >= 14) continue;
				if ((Flat(m) - p.xy).Length() > CH_LONG || abs(nz[m] - p.z) > 96.0) continue;
				qA.Push(n); qB.Push(m); asked++;
			}
		}
		return n;
	}
	// the place he is at, if he is at one
	private int Here(RSQCO_Feeler a, Vector3 p, double within)
	{
		int x = Sq(p.x), y = Sq(p.y), best = -1;
		double least = within;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
		{
			for (int m = box[Bucket(x + i, y + j)]; m >= 0; m = nNext[m])
			{
				double f = (Flat(m) - p.xy).Length();
				if (f >= least || abs(nz[m] - p.z) > a.MaxStepHeight) continue;
				least = f; best = m;
			}
		}
		return best >= 0 && Clear(a, p, At(best)) ? best : -1;
	}
	private int PlaceOr(RSQCO_Feeler a, Vector3 p) { int n = Here(a, p, CH_SAME); return n >= 0 ? n : Place(p); }

	// the nearest known place with a straight way between it and p: -1 none. The six nearest are tried
	int Near(RSQCO_Feeler a, Vector3 p)
	{
		int x = Sq(p.x), y = Sq(p.y);
		Array<int> c; Array<double> cf;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
		{
			for (int m = box[Bucket(x + i, y + j)]; m >= 0; m = nNext[m])
			{
				if (Sq(nx[m]) != x + i || Sq(ny[m]) != y + j || abs(nz[m] - p.z) > 96.0 || c.Find(m) != c.Size()) continue;
				double f = (Flat(m) - p.xy).Length();
				if (f > CH_LONG * 1.5) continue;
				int k = 0;
				while (k < c.Size() && cf[k] <= f) k++;
				if (k >= 6) continue;
				c.Insert(k, m); cf.Insert(k, f);
				if (c.Size() > 6) { c.Pop(); cf.Pop(); }
			}
		}
		for (int k = 0; k < c.Size(); k++) if (Clear(a, p, At(c[k]))) return c[k];
		return -1;
	}

	private int WayTo(int from, int to)
	{
		for (int i = from * CH_SLOTS; i < (from + 1) * CH_SLOTS; i++) if (wTo[i] == to) return i;
		return -1;
	}
	// the door a straight walk goes through: its line, or -1
	private int DoorOn(Vector3 p, Vector3 q)
	{
		Vector2 d = q.xy - p.xy;
		int n = int(d.Length() / 12.0) + 1;
		for (int i = 0; i <= n; i++)
		{
			Sector s = level.PointInSector(p.xy + d * (double(i) / n));
			if (s != null && s.Index() < doorOf.Size() && doorOf[s.Index()] > 0) return doorOf[s.Index()] - 1;
		}
		return -1;
	}
	// one way. sure: somebody has gone it, and then it never gives up its place to one that was only felt
	private void Way(int from, int to, int kind, int ln, bool sure)
	{
		if (from < 0 || to < 0 || from == to) return;
		int e = WayTo(from, to);
		if (e >= 0)
		{
			if (sure) { wSure[e] = 1; wIll[e] = 0; wBad[e] = 0; }
			if (kind == WALK) wKind[e] = WALK;                      // (walked after all: better than any drop or jump)
			if (ln >= 0) wLine[e] = ln;
			return;
		}
		double len = Far(from, to), most = sure ? -1.0 : len;
		int spot = -1;
		for (int i = from * CH_SLOTS; i < (from + 1) * CH_SLOTS; i++)
		{
			if (wTo[i] < 0) { spot = i; nWays++; break; }
			// (none free: the longest that was only felt)
			if (wSure[i] == 0 && wKind[i] == WALK && Far(from, wTo[i]) > most) { most = Far(from, wTo[i]); spot = i; }
		}
		if (spot < 0) return;
		wTo[spot] = to; wKind[spot] = kind; wLine[spot] = ln; wIll[spot] = 0; wBad[spot] = 0; wSure[spot] = sure ? 1 : 0;
		if (kind == TELE) nTele++;
	}
	private void Both(int a, int b, bool sure)
	{
		if (a < 0 || b < 0 || a == b) return;
		int ln = DoorOn(At(a), At(b));
		Way(a, b, WALK, ln, sure); Way(b, a, WALK, ln, sure);
	}
	// is there a nearer place in the same direction that leads there already? Then this way is worth nothing
	private bool Idle(int a, int b)
	{
		Vector2 d = Flat(b) - Flat(a);
		double len = d.Length();
		if (len < 1.0) return true;
		for (int i = a * CH_SLOTS; i < (a + 1) * CH_SLOTS; i++)
		{
			int c = wTo[i];
			if (c < 0 || c == b || wKind[i] != WALK) continue;
			Vector2 g = Flat(c) - Flat(a);
			double gl = g.Length();
			if (gl < 1.0 || gl >= len || (g dot d) < 0.94 * gl * len) continue;      // (20 degrees)
			int e = WayTo(c, b);
			if (e >= 0 && wKind[e] == WALK) return true;
		}
		return false;
	}

	// ------------------------------------------------------------------------------------------------ somebody walks
	// a place at p, joined to where he was: straight, or by the last spot that still had a straight way
	private int Come(RSQCO_Walker w, RSQCO_Feeler a, Vector3 p)
	{
		int n = PlaceOr(a, p);
		if (n < 0) return w.cur;
		if (w.cur >= 0 && n != w.cur)
		{
			if (Clear(a, At(w.cur), At(n))) Both(w.cur, n, true);
			else
			{
				int m = PlaceOr(a, w.good);
				Both(w.cur, m, true);
				// (the last bit was walked whatever the feeler says of it, if it is a bit and no more than a step)
				if (m >= 0 && m != n && (At(m) - At(n)).Length() < CH_STEP * 3.0 && abs(nz[m] - nz[n]) <= a.MaxStepHeight) Both(m, n, true);
			}
		}
		w.cur = n; w.good = p; w.kept = p;
		return n;
	}

	// once a tic for each. you: only your teleporters are kept (his own are his being put somewhere)
	void Note(RSQCO_Walker w, Actor who, RSQCO_Feeler a, bool you, int teleLine)
	{
		Vector3 p = who.pos;
		bool stands = p.z <= who.floorz + 1.0 || who.bOnMobj;
		if (full && !w.on) return;
		if (!w.on)
		{
			w.was = p;
			if (!stands) return;
			w.on = true; w.air = false; w.ride = false; w.sec = null;
			w.cur = PlaceOr(a, p); w.good = p; w.kept = p;
			return;
		}
		Vector3 was = w.was;
		w.was = p;
		if ((p.xy - was.xy).Length() > 64.0)                          // (handler.zs JUMP)
		{
			bool by = you && teleLine >= 0 && !w.air && !w.ride;
			int from = by ? Come(w, a, was) : -1;
			w.on = false;
			if (!by || !stands) return;
			w.on = true; w.air = false; w.sec = null;
			w.cur = PlaceOr(a, p); w.good = p; w.kept = p;
			Way(from, w.cur, TELE, teleLine, true);
			return;
		}

		// ---- off the floor, and down again
		if (!stands)
		{
			if (!w.air) { w.air = true; w.rose = who.vel.z > 2.0; w.off = was; w.peak = p.z; }
			w.peak = max(w.peak, p.z);
			w.sec = null;
			return;
		}
		if (w.air)
		{
			w.air = false; w.ride = false;
			if (w.cur < 0) { w.on = false; return; }
			if (!Clear(a, w.off, p)) { Landed(w, a, p); return; }      // (else it was only stairs, or a hop)
		}

		// ---- a floor that carries him: nothing of it is kept but where it took him on and where it set him down
		Sector s = who.CurSector;
		bool carried = s != null && s == w.sec && !who.bOnMobj && abs(s.floorplane.D - w.secD) > 0.01;
		w.sec = s; w.secD = s != null ? s.floorplane.D : 0;
		if (carried)
		{
			if (!w.ride) { w.ride = true; w.rideS = s; w.rideAt = was; w.rideN = Come(w, a, was); }
			return;
		}
		if (w.ride)
		{
			w.ride = false;
			if (abs(p.z - w.rideAt.z) > a.MaxStepHeight)
			{
				int ln = s == w.rideS ? LiftOf(s) : -1;
				int n = PlaceOr(a, p);
				if (ln >= 0 && n >= 0 && w.rideN >= 0)
				{
					nLift[n] = ln; nLift[w.rideN] = ln;
					Way(w.rideN, n, LIFT, ln, true); Way(n, w.rideN, LIFT, ln, true);
				}
				w.cur = n; w.good = p; w.kept = p;
				if (n < 0) w.on = false;
				return;
			}
		}

		// ---- walking
		if ((p.xy - w.kept.xy).Length() < CH_STEP) return;
		w.kept = p;
		if (w.cur < 0) { w.on = false; return; }
		if (!Clear(a, At(w.cur), p))
		{
			// round a corner: a place at the last spot that saw the old one, and on from there
			int m = PlaceOr(a, w.good);
			if (m == w.cur || m < 0) { Come(w, a, p); return; }
			Both(w.cur, m, true);
			w.cur = m;
			if (!Clear(a, At(m), p)) { Come(w, a, p); return; }
			w.good = p;
			return;
		}
		w.good = p;
		int n = Here(a, p, CH_SAME);
		if (n >= 0 && n != w.cur) { if (Clear(a, At(w.cur), At(n))) { Both(w.cur, n, true); w.cur = n; } }
		else if (n < 0 && (p.xy - Flat(w.cur)).Length() > CH_LONG - CH_STEP * 1.5) Come(w, a, p);
	}

	// he left the floor at w.off and is down at p, and there is no walking between them
	private void Landed(RSQCO_Walker w, RSQCO_Feeler a, Vector3 p)
	{
		Vector3 from = w.off;
		double up = p.z - from.z, len = (p.xy - from.xy).Length();
		int kind = -1;
		if (w.peak < from.z + a.height * 1.5)                         // (higher: a hook, a blast, a friend's hands. No way of his)
		{
			if (up < -a.MaxStepHeight) kind = w.rose && len > 72.0 ? (len <= CH_GAP ? JUMP : -1) : (len <= CH_FALL ? DROP : -1);
			else if (up > a.MaxStepHeight && up <= a.height * 1.2 && len <= 72.0) kind = CLIMB;      // (1.2: marine.zs TryMantle)
			else if (len <= CH_GAP && up <= 40.0) kind = JUMP;
		}
		int f = -1;
		if (kind >= 0) f = Come(w, a, from);
		int n = PlaceOr(a, p);
		if (n < 0) { w.on = false; return; }
		if (kind >= 0) Way(f, n, kind, -1, true);
		w.cur = n; w.good = p; w.kept = p; w.sec = null;
	}

	// the line that works a lift: one of its own sides, one that repeats
	private int LiftOf(Sector s)
	{
		if (s == null) return -1;
		for (int i = 0; i < s.Lines.Size(); i++)
		{
			Line l = s.Lines[i];
			if (l != null && RSQCO_Lines.Family(l) == RSQCO_Lines.FAM_LIFT && RSQCO_Lines.Repeats(l) && RSQCO_Lines.Works(l) == s) return l.Index();
		}
		return -1;
	}
	// you have worked a door from somewhere else: now he knows what opens it
	void Worked(Line l)
	{
		if (l == null || RSQCO_Lines.Family(l) != RSQCO_Lines.FAM_DOOR) return;
		Sector s = RSQCO_Lines.Works(l);
		if (s != null && s.Index() < doorOf.Size()) doorOf[s.Index()] = l.Index() + 1;
	}

	// ------------------------------------------------------------------------------------------------ once a tic (RSQCO_Handler ChartTick)
	void Work(RSQCO_Feeler a, Actor you)
	{
		// the map's doors, those opened by hand
		for (int i = 0; i < CH_LINES && doorAt < level.Lines.Size(); i++, doorAt++)
		{
			Line l = level.Lines[doorAt];
			if (l == null || l.special == 0 || l.args[0] != 0 || l.backsector == null || RSQCO_Lines.Family(l) != RSQCO_Lines.FAM_DOOR) continue;
			doorOf[l.backsector.Index()] = doorAt + 1;
		}
		if (sState == 1) Search(a, you);
		else if (qHead < qA.Size())
		{
			int p = qA[qHead], q = qB[qHead];
			qHead++;
			if (qHead >= qA.Size()) { qA.Clear(); qB.Clear(); qHead = 0; }
			if (WayTo(p, q) < 0 && !Idle(p, q) && !Idle(q, p) && Clear(a, At(p), At(q))) Both(p, q, false);
		}
	}

	// ------------------------------------------------------------------------------------------------ a search
	// what a place costs more this time. Before Ask
	void Tax(int n, double by) { if (dear[n] == 0) taxed.Push(n); dear[n] += by; }
	// every place this near p, once
	void TaxBy(Vector3 p, double within, double by)
	{
		int x = Sq(p.x), y = Sq(p.y);
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
		{
			for (int m = box[Bucket(x + i, y + j)]; m >= 0; m = nNext[m])
				if (dear[m] == 0 && (Flat(m) - p.xy).Length() < within && abs(nz[m] - p.z) < 48.0) Tax(m, by);
		}
	}
	bool Busy(RSQCO_Marine but) { return sState == 1 && sWho != null && sWho != but; }
	void TaxOff() { for (int i = 0; i < taxed.Size(); i++) dear[taxed[i]] = 0; taxed.Clear(); }

	bool Ask(RSQCO_Marine who, int from, int to, bool now)
	{
		if (sState == 1 && sWho != null && sWho != who)
		{
			if (!now) return false;                                 // (one at a time, and what places cost more is that one's)
			TaxOff();
		}
		if (from < 0 || to < 0) { TaxOff(); sState = 0; sWho = null; return false; }
		sWho = who; sFrom = from; sTo = to; sNo++; sState = 1; sLen = 0; sTic = level.maptime;
		hF.Clear(); hN.Clear();
		sSeen[from] = sNo; sG[from] = 0; sBack[from] = -1; sDone[from] = 0;
		HeapPut(Guess(from), from);
		nSearch++;
		return true;
	}
	// (a teleporter may beat any straight line: with one known there is no guessing)
	private double Guess(int n) { return nTele > 0 ? 0.0 : Far(n, sTo); }
	private void HeapPut(double f, int n)
	{
		int i = hF.Size();
		hF.Push(f); hN.Push(n);
		while (i > 0)
		{
			int up = (i - 1) / 2;
			if (hF[up] <= f) break;
			hF[i] = hF[up]; hN[i] = hN[up];
			i = up;
		}
		hF[i] = f; hN[i] = n;
	}
	private int HeapTop()
	{
		int top = hN[0], last = hF.Size() - 1;
		double f = hF[last]; int n = hN[last];
		hF.Pop(); hN.Pop();
		if (last == 0) return top;
		int i = 0;
		while (true)
		{
			int k = i * 2 + 1;
			if (k >= last) break;
			if (k + 1 < last && hF[k + 1] < hF[k]) k++;
			if (hF[k] >= f) break;
			hF[i] = hF[k]; hN[i] = hN[k];
			i = k;
		}
		hF[i] = f; hN[i] = n;
		return top;
	}
	static bool Shut(Line l, double tall)
	{
		Sector s = RSQCO_Lines.Works(l);
		if (s == null) return false;
		Vector2 c = s.centerspot;
		return s.ceilingplane.ZatPoint(c) - s.floorplane.ZatPoint(c) < tall;
	}
	// what a way costs, in units walked: under 0, it is no way now
	private double Price(int from, int e, RSQCO_Feeler a, Actor you)
	{
		int to = wTo[e], kind = wKind[e];
		if (wIll[e] > level.maptime) return -1.0;
		Vector2 q = Flat(to);
		if (nLift[to] < 0 && abs(RSQCO_Marine.FloorAt(q) + nOver[to] - nz[to]) > a.MaxStepHeight) return -1.0;      // (that floor has moved for good)
		double c = Far(from, to) + dear[to];
		if (wLine[e] >= 0)
		{
			Line l = level.Lines[wLine[e]];
			int lock = RSQCO_Lines.Lock(l);
			bool key = lock <= 0 || you.CheckKeys(lock, false, true);
			if (kind == LIFT) { if (!key) return -1.0; c += 400.0; }
			else if (kind == WALK && Shut(l, a.height)) { if (!key || !RSQCO_Lines.Repeats(l)) return -1.0; c += 160.0; }
		}
		if (kind == DROP) c += 16.0;
		else if (kind == CLIMB) c += 160.0;
		else if (kind == JUMP) c += 200.0;
		else if (kind == TELE) c = 64.0 + dear[to];
		return c;
	}
	private void Search(RSQCO_Feeler a, Actor you)
	{
		if (sWho == null) { sState = 0; TaxOff(); return; }
		int n = 0;
		while (n < CH_POPS)
		{
			if (hF.Size() == 0) { sState = 3; TaxOff(); return; }
			int c = HeapTop();
			if (sDone[c] != 0) continue;                                 // (come by a cheaper way already)
			sDone[c] = 1;
			n++;
			if (c == sTo) { sState = 2; sLen = sG[c]; nFound++; TaxOff(); return; }
			for (int e = c * CH_SLOTS; e < (c + 1) * CH_SLOTS; e++)
			{
				int to = wTo[e];
				if (to < 0 || (sSeen[to] == sNo && sDone[to] != 0)) continue;
				double w = Price(c, e, a, you);
				if (w < 0) continue;
				double g = sG[c] + w;
				if (sSeen[to] == sNo && sG[to] <= g) continue;
				sSeen[to] = sNo; sG[to] = g; sBack[to] = e; sDone[to] = 0;
				HeapPut(g + Guess(to), to);
			}
		}
	}
	// the ways of it, first to last
	bool Take(Array<int> ways)
	{
		ways.Clear();
		if (sState != 2) return false;
		Array<int> rev;
		int c = sTo;
		for (int i = 0; i < CH_MOST && c != sFrom; i++) { int e = sBack[c]; if (e < 0) return false; rev.Push(e); c = e / CH_SLOTS; }
		for (int i = rev.Size() - 1; i >= 0; i--) ways.Push(rev[i]);
		sState = 0; sWho = null;
		return true;
	}
	void Drop1(RSQCO_Marine who) { if (sWho == who) { if (sState == 1) TaxOff(); sState = 0; sWho = null; } }

	void Failed(int e, int to)
	{
		if (e < 0 || e >= wTo.Size() || wTo[e] != to) return;
		wIll[e] = level.maptime + (CH_ILL << min(wBad[e], 3));
		wBad[e]++;
	}
	void Went(int e, int to) { if (e >= 0 && e < wTo.Size() && wTo[e] == to) { wIll[e] = 0; wBad[e] = 0; } }
}

// ---- the handler keeps it: your steps, and Rip's own
extend class RSQCO_Handler
{
	RSQCO_Chart chart;
	RSQCO_Walker walkYou, walkHim;
	int teleL, teleTic;
	transient CVar cvChart;

	bool ChartOn()
	{
		if (cvChart == null) cvChart = CVar.FindCVar("rsqco_chart");
		return cvChart == null || cvChart.GetBool();
	}
	// (WorldLineActivated) a line you have worked or crossed
	void ChartLine(Line l)
	{
		if (tac != null && l != null && RSQCO_Lines.Family(l) != RSQCO_Lines.FAM_TELE) tac.Worked(l);      // (tacmind.zs: that ground may be another now)
		if (chart == null || l == null) return;
		if (RSQCO_Lines.Family(l) == RSQCO_Lines.FAM_TELE) { teleL = RSQCO_Lines.Repeats(l) ? l.Index() : -1; teleTic = level.maptime; }
		else chart.Worked(l);
	}
	// (WorldTick, after SquadTick: the feeler is the squad's)
	void ChartTick(PlayerPawn you)
	{
		if (marine == null || squad == null || you.health <= 0 || !ChartOn() || marine.InHall() || RSQCO_Marine.InRoom())
		{
			if (walkYou != null) { walkYou.on = false; walkHim.on = false; }
			if (chart != null && chart.sState == 1) { chart.sState = 0; chart.sWho = null; chart.TaxOff(); }
			return;
		}
		let f = squad.Feels(you);
		if (f == null) return;
		double t0 = MSTimeF();
		if (chart == null) { chart = RSQCO_Chart.Begin(); chart.made = level.maptime; }
		if (walkYou == null) { walkYou = new("RSQCO_Walker"); walkHim = new("RSQCO_Walker"); }
		chart.Note(walkYou, you, f, true, level.maptime <= teleTic + 1 && teleTic > 0 ? teleL : -1);
		if (marine.isDown || marine.hookPhase != 0 || marine.hkkPhase != 0) walkHim.on = false;
		else chart.Note(walkHim, marine, f, false, -1);
		chart.Work(f, you);
		double t = MSTimeF() - t0;
		chart.ms += t; chart.msTics++; chart.msMost = max(chart.msMost, t);
		if (level.maptime > chart.msSaid + 350)
		{
			if (Debug()) Console.Printf("RSQCO CHART cost %.3f ms a tic, most %.2f; places %d, ways %d, pairs waiting %d, searches %d, found %d%s", chart.ms / max(chart.msTics, 1), chart.msMost, chart.nx.Size(), chart.nWays, chart.qA.Size() - chart.qHead, chart.nSearch, chart.nFound, chart.full ? ", FULL" : "");
			chart.ms = 0; chart.msTics = 0; chart.msMost = 0; chart.msSaid = level.maptime;
		}
	}
}

// ---- he goes by it
extend class RSQCO_Marine
{
	const MW_POST = 1;              // what for: where he was sent
	const MW_HOME = 2;              // to you
	const MW_ROUND = 3;             // round their side (squad.zs)
	const MW_CUT = 4;               // to cut you off (cutoff.zs)
	const MW_COVER = 5;             // to the spot he is going to fight from (tacsquad.zs)
	const MW_CLIMB = 67.0;          // the highest ledge he takes: 1.2 of him (marine.zs TryMantle)
	const MW_THINK = 1;             // MwStep's answers: still looking for a way
	const MW_GOES = 2;
	const MW_THERE = 3;
	const MW_NONE = 4;              // no way, or it has failed him MW_TRIES times
	const MW_TRIES = 3;
	const MW_POINT = 4096.0;        // you may point this far (commands.zs, hands.zs; it was 1600, and he walked straight or not at all)
	const MW_FAR = 1050;            // tics he may take to walk to you before he is put beside you after all

	int mwWhy, mwState;             // mwState: 0 none, 1 a search, 2 on his way
	Vector3 mwTo;
	Array<int> mwE, mwN, mwK, mwL;  // each way: its number and the place it leads to on his chart (-1: the engine's), its kind, its line
	Array<double> mwX, mwY, mwZ;    // ...and where that is
	bool mwEng;                     // this way is the engine's
	transient int mwTk;             // the engine's ticket for it and one more, 0 none. (A saved game keeps no tickets: he asks again)
	double mwSeg;                   // how long the bit he is on is
	int mwI, mwTic, mwClock, mwLast, mwStuck, mwAgain, mwHop, mwAim, mwTight, mwRest;
	double mwLen;
	int mwDoubt;                    // when he looks once more whether this bit of the way still goes
	double mwDoubtFar;
	bool mwMust, mwWas, mwWent;
	Vector3 mwPost;
	int mwNext, mwCan;
	int nMwPost, nMwHome, nMwRound, nMwCut, nMwThere, nMwNone;

	private RSQCO_Feeler MwFeel() { return hand != null && hand.squad != null && leader != null ? hand.squad.Feels(leader) : null; }
	bool MwChartOn() { return hand != null && hand.chart != null && hand.ChartOn() && !InHall() && !InRoom(); }
	// is the engine to be asked, for this? (Where you send him and the way to you are Learns The Map's, and never in the hall; the rest is the squad's)
	bool MwTac(int why) { return hand != null && leader != null && hand.TacReady() && (why >= MW_ROUND || (hand.ChartOn() && !InHall())); }
	bool MwOn() { return MwChartOn() || MwTac(MW_HOME); }

	// find me a way there. False: there is none, or somebody else is asking
	bool MwAsk(Vector3 to, int why, bool now = false)
	{
		if (MwTac(why) && (mwWhy != why || mwAgain < 2))          // (twice it has led him wrong: his own map)
		{
			int t = MwTacAsk(to, why);
			if (t >= 0)
			{
				if (hand.chart != null) hand.chart.Drop1(self);
				MwTicketOff();
				if (mwWhy != why) { mwAgain = 0; mwWent = false; }
				mwTk = t + 1; mwEng = true;
				mwWhy = why; mwState = 1; mwTo = to; mwTic = level.maptime;
				return true;
			}
		}
		return MwChartAsk(to, why, now);
	}
	private void MwTicketOff() { if (mwTk > 0) RSQCO_Tac.DropWay(mwTk - 1); mwTk = 0; }
	// before he asks. (Your keys are his: tacmind.zs Opens and marine.zs UseLine ask your pockets. Nothing is put in his)
	void MwKeys()
	{
		TsUp();                                                 // (and his whole height, if he was ducking: tacsquad.zs)
	}
	private int MwTacAsk(Vector3 to, int why)
	{
		MwKeys();
		if (why == MW_CUT) return RSQCO_Tac.AskWay(self, to, RSQCO_Tac.QUICK, 0, MW_CLIMB, RSQCO_Chart.CH_GAP);      // (he is against you: no friend's number)
		int mood = RSQCO_Tac.QUICK;
		if (why == MW_ROUND || why == MW_COVER) mood = RSQCO_Tac.APART | RSQCO_Tac.SAFE;
		if (why == MW_ROUND && hand.squad != null && hand.squad.foes.Size() > 0)
		{
			mood = mood | RSQCO_Tac.UNSEEN;
			for (int i = 0; i < hand.squad.foes.Size() && i < 8; i++) if (hand.squad.foes[i] != null) RSQCO_Tac.WayEyes(hand.squad.foes[i]);
		}
		return RSQCO_Tac.AskWay(self, to, mood, RSQCO_Squad.TS_TEAM, MW_CLIMB, RSQCO_Chart.CH_GAP);
	}
	private void MwClear()
	{
		mwE.Clear(); mwN.Clear(); mwK.Clear(); mwL.Clear();
		mwX.Clear(); mwY.Clear(); mwZ.Clear();
	}
	Vector3 MwAt(int i) { return (mwX[i], mwY[i], mwZ[i]); }
	// may he work this door, this lift? What works once is never his, nor what asks for a key you have not
	private bool MwWorks(int ln, bool lift)
	{
		if (ln < 0) return true;                                // (nothing to work: it goes by itself, or it is open)
		if (ln >= level.Lines.Size()) return false;
		Line l = level.Lines[ln];
		if (!lift && !RSQCO_Chart.Shut(l, Height)) return true;
		int fam = RSQCO_Lines.Family(l), lock = RSQCO_Lines.Lock(l);
		if (fam != (lift ? RSQCO_Lines.FAM_LIFT : RSQCO_Lines.FAM_DOOR) || !RSQCO_Lines.Repeats(l)) return false;
		return lock <= 0 || leader.CheckKeys(lock, false, true);
	}
	// (Knows The Level off) has one of you been all along this way?
	private bool MwBeen()
	{
		if (hand.chart == null) return false;
		Vector3 was = pos;
		for (int i = 0; i < mwX.Size(); i++)
		{
			Vector3 q = MwAt(i), d = q - was;
			int n = mwK[i] == RSQCO_Chart.WALK ? min(int(d.xy.Length() / 128.0), 64) : 0;
			for (int k = 1; k <= n; k++) if (!hand.chart.Known(was + d * (double(k) / (n + 1)))) return false;
			if (!hand.chart.Known(q)) return false;
			was = q;
		}
		return true;
	}
	// a way the engine has found is his now, ticket t (and the ticket is done with). False: it is none for him
	bool MwTake(int t, int why, Vector3 to)
	{
		if (mwWhy != 0 && mwWhy != why) MwDrop();                // (what he was on: his cover)
		int n = RSQCO_Tac.WayState(t) == RSQCO_Tac.FOUND ? RSQCO_Tac.WaySteps(t) : 0;
		double len = RSQCO_Tac.WayLength(t);
		bool ok = n > 0 && n <= 1024 && !RSQCO_Tac.WayPartial(t);      // (one that only goes near it is what a shake of the head is for)
		MwClear();
		String no = n <= 0 ? "there is none" : "it does not go all the way";
		for (int i = 0; i < n && ok; i++)
		{
			Vector3 q; int k, ln;
			[q, k, ln] = RSQCO_Tac.WayStep(t, i);
			int kind = k == RSQCO_Tac.DROP ? RSQCO_Chart.DROP : k == RSQCO_Tac.CLIMB ? RSQCO_Chart.CLIMB : k == RSQCO_Tac.JUMP ? RSQCO_Chart.JUMP : k == RSQCO_Tac.LIFT ? RSQCO_Chart.LIFT : k == RSQCO_Tac.TELE ? RSQCO_Chart.TELE : RSQCO_Chart.WALK;
			bool works = k == RSQCO_Tac.LIFT || k == RSQCO_Tac.DOOR;
			if (works && !MwWorks(ln, k == RSQCO_Tac.LIFT)) { ok = false; no = "a door or a lift on it is not his to work"; }
			mwE.Push(-1); mwN.Push(-1); mwK.Push(kind); mwL.Push(works && ln < level.Lines.Size() ? ln : -1);
			mwX.Push(q.x); mwY.Push(q.y); mwZ.Push(q.z);
		}
		RSQCO_Tac.DropWay(t);
		if (ok && !hand.KnowsAll() && !MwBeen()) { ok = false; no = "neither of you has been there"; }
		if (!ok) { Say(String.Format("MAP the engine's way for %d is not for him: %s", why, no)); MwClear(); return false; }
		if (mwWhy != why) { mwAgain = 0; mwWent = false; }
		mwWhy = why; mwEng = true; mwTo = to; mwLen = len;
		MwSet();
		return true;
	}
	private void MwSet()
	{
		mwState = 2; mwI = 0; mwStuck = 0; mwHop = -1; mwAim = 0; mwTight = 0; mwRest = 0;
		mwLast = level.maptime;
		MwLeg();
		Say(String.Format("MAP a way for %d%s: %d places, %.0f long, found in %d tics", mwWhy, mwEng ? " by the engine" : "", mwX.Size(), mwLen, max(level.maptime - mwTic, 0)));
	}
	// the clock starts again for the next bit of it
	private void MwLeg() { mwClock = level.maptime; mwSeg = mwI < mwX.Size() ? ((mwX[mwI], mwY[mwI]) - pos.xy).Length() : 0.0; }
	// the line of the lift this place is on, -1 none
	private int MwLift(int i)
	{
		if (!mwEng) return hand.chart != null ? hand.chart.nLift[mwN[i]] : -1;
		if (mwK[i] == RSQCO_Chart.LIFT) return mwL[i];
		return i + 1 < mwK.Size() && mwK[i + 1] == RSQCO_Chart.LIFT ? mwL[i + 1] : -1;
	}
	private double MwOver(int i) { return !mwEng && hand.chart != null ? hand.chart.nOver[mwN[i]] : 0.0; }

	// the same on his own chart
	bool MwChartAsk(Vector3 to, int why, bool now = false)
	{
		if (!MwChartOn()) return false;
		MwTicketOff();
		mwEng = false;
		let a = MwFeel();
		if (a == null || (hand.chart.Busy(self) && !now)) return false;
		int from = hand.chart.Near(a, pos), goal = from >= 0 ? hand.chart.Near(a, to) : -1;
		if (!hand.chart.Ask(self, from, goal, now)) return false;
		if (mwWhy != why) { mwAgain = 0; mwWent = false; }
		mwWhy = why; mwState = 1; mwTo = to; mwTic = level.maptime;
		return true;
	}
	void MwDrop()
	{
		if (hand != null && hand.chart != null) hand.chart.Drop1(self);
		MwTicketOff();
		mwWhy = 0; mwState = 0; mwAgain = 0; mwWent = false; mwMust = false; mwEng = false;
		MwClear();
	}

	// is the search through? MW_THINK, MW_GOES (there is a way), MW_NONE
	int MwPoll()
	{
		if (mwState == 2) return MW_GOES;
		let c = hand != null ? hand.chart : null;
		if (mwState == 1 && mwEng)
		{
			if (mwTk == 0) return MwAsk(mwTo, mwWhy, mwWhy == MW_POST) ? MW_THINK : MW_NONE;      // (a game loaded: it kept no ticket)
			int st = RSQCO_Tac.WayState(mwTk - 1);
			if (st == RSQCO_Tac.WORKING && level.maptime < mwTic + 175) return MW_THINK;
			int t = mwTk - 1;
			mwTk = 0;
			if (st == RSQCO_Tac.FOUND && MwTake(t, mwWhy, mwTo)) return MW_GOES;
			RSQCO_Tac.DropWay(t);
			// (the engine has none for him: is there one on his own map? He may have seen you do what it does not know of)
			return MwChartAsk(mwTo, mwWhy, mwWhy == MW_POST) ? MW_THINK : MW_NONE;
		}
		if (mwState != 1 || c == null || c.sWho != self || !MwChartOn()) return MW_NONE;
		if (c.sState == 1) return MW_THINK;
		mwLen = c.sLen;
		if (!c.Take(mwE)) { c.Drop1(self); return MW_NONE; }
		mwN.Clear(); mwK.Clear(); mwL.Clear(); mwX.Clear(); mwY.Clear(); mwZ.Clear();
		// (first the place he starts from: a straight walk)
		mwN.Push(c.sFrom); mwK.Push(RSQCO_Chart.WALK); mwL.Push(-1);
		for (int i = 0; i < mwE.Size(); i++) { int e = mwE[i]; mwN.Push(c.wTo[e]); mwK.Push(c.wKind[e]); mwL.Push(c.wLine[e]); }
		mwE.Insert(0, -1);
		for (int i = 0; i < mwN.Size(); i++) { int p = mwN[i]; mwX.Push(c.nx[p]); mwY.Push(c.ny[p]); mwZ.Push(c.nz[p]); }
		MwSet();
		return MW_GOES;
	}

	// this way has failed him: another, from where he stands
	private int MwFail(String why, bool blame)
	{
		let c = hand.chart;
		if (blame && c != null && !mwEng && mwI < mwN.Size()) c.Failed(mwE[mwI], mwN[mwI]);
		mwAgain++;
		Say(String.Format("MAP way %d of %d fails, %s", mwI, mwN.Size(), why));
		vel.xy = (0, 0);
		if (mwAgain <= MW_TRIES && (mwWhy < MW_ROUND || (mwEng && !blame)) && MwAsk(mwTo, mwWhy)) return MW_THINK;
		nMwNone++;
		return MW_NONE;
	}

	private void MwToward(Vector2 p, double pace)
	{
		Vector2 d = p - pos.xy;
		double left = d.Length();
		if (left < 0.5) { vel.xy = (0, 0); return; }
		vel.xy = d / left * min(pace, left);
		wantYaw = atan2(d.y, d.x);
	}
	private void MwStand(Vector2 look) { vel.xy = (0, 0); if ((look - pos.xy).Length() > 8.0) wantYaw = atan2(look.y - pos.y, look.x - pos.x); }

	// one tic of his way, at this pace. It sets how fast and which way he goes; who asked does the rest of him
	int MwStep(double pace)
	{
		if (mwState != 2)
		{
			int r = MwPoll();
			if (r != MW_GOES) return r;
		}
		let c = hand.chart;
		if (c == null && !mwEng) return MW_NONE;
		int now = level.maptime;
		if (now > mwLast + 1) mwClock += now - mwLast - 1;            // (something else had him meanwhile: not the way's fault)
		mwLast = now;
		mwWent = true;
		int n = mwN.Size();

		// ---- the places he has reached
		for (int g = 0; g < 4 && mwI < n; g++)
		{
			Vector3 q = MwAt(mwI);
			int k = mwK[mwI], next = mwI + 1 < n ? mwK[mwI + 1] : RSQCO_Chart.WALK;
			double near = next == RSQCO_Chart.WALK ? REACH : 14.0;            // (a jump, a drop, a lift or a teleporter next: right on it)
			// (he has walked over the teleporter's line and is through it already)
			if (next == RSQCO_Chart.TELE)
			{
				Vector3 o = MwAt(mwI + 1);
				if ((o.xy - pos.xy).Length() < 48.0 && abs(o.z - pos.z) < 48.0 && (o.xy - q.xy).Length() > 96.0) { mwI += 2; MwLeg(); mwStuck = 0; mwAim = 0; mwRest = 0; continue; }
			}
			if ((q.xy - pos.xy).Length() > near || abs(q.z - pos.z) > MaxStepHeight || (k == RSQCO_Chart.JUMP && !OnFloor())) break;
			if (!mwEng) c.Went(mwE[mwI], mwN[mwI]);
			mwI++; MwLeg(); mwStuck = 0; mwAim = 0; mwRest = 0;
		}
		if (mwI >= n)
		{
			// the last of it, off his map
			double left = (mwTo.xy - pos.xy).Length();
			if (left < 16.0) { nMwThere++; vel.xy = (0, 0); Say("MAP he is there"); return MW_THERE; }
			MwStick();
			if (mwStuck > 24 || now > mwClock + 140 + int(left * 2.0 / max(pace, 1.0))) { nMwThere++; vel.xy = (0, 0); Say(String.Format("MAP he is there, but for %.0f", left)); return left < 64.0 ? MW_THERE : MW_NONE; }
			MwToward(mwTo.xy, pace);
			return MW_GOES;
		}

		Vector3 q = MwAt(mwI);
		int kind = mwK[mwI];
		Line l = null;
		if (mwL[mwI] >= 0 && mwL[mwI] < level.Lines.Size()) l = level.Lines[mwL[mwI]];
		double far = (q.xy - pos.xy).Length();

		// ---- the clock: every way has its time
		bool slow = kind == RSQCO_Chart.LIFT || l != null || MwLift(mwI) >= 0;
		if (now > mwClock + (slow ? 700 : 140) + int(max(RSQCO_Chart.CH_LONG, mwSeg) * 2.0 / max(pace, 1.0))) return MwFail("too long about it", true);
		// has the ground changed since the engine found it: does this bit still go? (Asked once a second)
		// (he is a step off the line, for he was fighting while it was worked out, and a corner is in it: he slides round that. So one no is not enough: another look twelve tics on, and
		// only if he comes no nearer. The game of 2026-12-29: he gave up the way to his cover five tics after he had set out)
		if (mwEng && (((now + born) % 35) == 0 || now == mwDoubt) && kind == RSQCO_Chart.WALK && l == null && MwLift(mwI) < 0 && OnFloor() && !RSQCO_Tac.Straight(self, pos, q))
		{
			if (now != mwDoubt) { mwDoubt = now + 12; mwDoubtFar = far; }
			else if (far > mwDoubtFar - 24.0) return MwFail("the ground has changed", false);
		}

		// ---- a teleporter: as he follows you through one (marine.zs Think, a jump in your trail)
		if (kind == RSQCO_Chart.TELE)
		{
			Vector3 old = pos;
			if (!PlaceAt(q)) return MwFail("no room on the other side", true);
			SpawnTeleportFog(old, true, false);
			SpawnTeleportFog(pos, false, false);
			if (body != null) body.snap = true;
			heftS = 0; heftV = 0;
			vel = (0, 0, 0);
			nJump++;
			Say("MAP through the teleporter");
			return MW_GOES;
		}

		// ---- a lift: he stands on it till it has brought him there
		// (at its height: he walks to where you stood on it when it set you down)
		if (kind == RSQCO_Chart.LIFT && abs(q.z - pos.z) > MaxStepHeight)
		{
			MwStand(q.xy);
			mwStuck = 0;
			bool works = CurSector != null && CurSector.PlaneMoving(Sector.floor);
			if (works) mwRest = 0; else mwRest++;
			if (mwRest == 18 && l != null && !UseLine(l, false)) return MwFail("the lift does not answer", true);
			if (mwRest > (l != null ? 105 : 350)) return MwFail("the lift does not come", true);
			return MW_GOES;
		}
		// ...and one that is not where he needs it: he calls it, and waits off it
		int li = MwLift(mwI);
		if (li >= 0 && kind == RSQCO_Chart.WALK && abs(FloorAt(q.xy) + MwOver(mwI) - q.z) > MaxStepHeight && level.PointInSector(q.xy) != CurSector)
		{
			Sector s = level.PointInSector(q.xy);
			mwStuck = 0;
			if (far < 160.0)
			{
				MwStand(q.xy);
				if (s != null && !s.PlaneMoving(Sector.floor) && ++mwRest > 10) { mwRest = 0; if (!UseLine(level.Lines[li], false)) return MwFail("the lift does not answer", true); }
				return MW_GOES;
			}
		}

		// ---- a shut door: he opens it, and waits till he fits under it
		if (kind == RSQCO_Chart.WALK && l != null && RSQCO_Chart.Shut(l, Height))
		{
			Vector2 mid = l.v1.p + l.delta * 0.5;
			if ((mid - pos.xy).Length() < 72.0 || mwStuck > 3)
			{
				mwStuck = max(mwStuck, 4);                              // (he stays at it till it is open)
				MwStand(q.xy);
				if (--mwRest <= 0) { mwRest = 35; if (!UseLine(l, true)) return MwFail("the door does not open", true); }
				return MW_GOES;
			}
		}

		MwStick();
		if (mwStuck == 2 && kind != RSQCO_Chart.DROP && TryMantle(atan2(q.y - pos.y, q.x - pos.x))) { mwStuck = 0; return MW_GOES; }
		if (mwStuck == 5)
		{
			Line bl = MovementBlockingLine != null ? MovementBlockingLine : BlockingLine;
			if (bl != null && UseLine(bl, true)) { mwClock = now; }
			mwTight = now + 35; mwAim = 0;                              // (place by place for a while: no corner cut)
		}
		if (mwStuck > 45) return MwFail("something is in his way", true);
		if (q.z > pos.z + MaxStepHeight && far < 40.0 && kind != RSQCO_Chart.CLIMB && kind != RSQCO_Chart.JUMP && OnFloor() && now > mwClock + 35) return MwFail("he has come off it", false);

		// ---- a jump: from the edge you jumped it, and once more in the air when it is still above him or far (marine.zs Think)
		if (kind == RSQCO_Chart.JUMP)
		{
			if (OnFloor() && mwHop != mwI) { mwHop = mwI; airJumps = 0; BendToJump(); }
			else if (!OnFloor() && airJumps == 0 && vel.z < 0 && pos.z < q.z + 8.0 && far > 24.0) { vel.z = JUMP_Z * 1.2; airJumps = 1; nHop++; Say("MOVE second jump"); }
			else if (OnFloor() && now > hopTic + 24) return MwFail("he fell short", true);
			MwToward(q.xy, max(pace, 11.0));
			return MW_GOES;
		}

		// ---- a walk: to the furthest place ahead he can walk straight to, asked every fourth tic
		if (kind == RSQCO_Chart.WALK && now > mwTight && ((now + born) & 3) == 0)
		{
			mwAim = 0;
			for (int k = 1; k <= 3 && mwI + k < n; k++)
			{
				int e = mwI + k;
				if (mwK[e] != RSQCO_Chart.WALK || mwL[e] >= 0 || mwL[mwI] >= 0 || MwLift(e) >= 0 || MwLift(mwI) >= 0) break;
				Vector3 t = MwAt(e);
				if ((t.xy - pos.xy).Length() > 420.0 || !(mwEng ? RSQCO_Tac.Straight(self, pos, t) : MwWide(t.xy))) break;
				mwAim = k;
			}
			if (mwAim > 0) { mwI += mwAim; mwAim = 0; MwLeg(); q = MwAt(mwI); }
		}
		MwToward(q.xy, pace);
		return MW_GOES;
	}
	private void MwStick() { if ((pos.xy - lastPos.xy).Length() < 0.7 && level.maptime > mwClock + 4) mwStuck++; else if (mwStuck > 0) mwStuck--; }
	// a straight walk for the whole width of him
	private bool MwWide(Vector2 p)
	{
		Vector2 d = p - pos.xy;
		double len = d.Length();
		if (len < 1.0) return true;
		Vector2 side = (-d.y, d.x) / len * (radius + 1.0);
		return WsWay(pos.xy, pos.z, p) && WsWay(pos.xy + side, FloorAt(pos.xy + side), p + side) && WsWay(pos.xy - side, FloorAt(pos.xy - side), p - side)
			&& WsRay(pos + (0, 0, MaxStepHeight + 4.0), (p, FloorAt(p) + MaxStepHeight + 4.0), true);
	}

	// ------------------------------------------------------------------------------------------------ where he was sent (marine.zs Order and Think)
	bool MwSend(Vector3 where, bool was, Vector3 old)
	{
		Vector3 to = (where.xy, FloorAt(where.xy));
		MwDrop();
		if (!MwAsk(to, MW_POST, true)) return false;
		mwWas = was; mwPost = old;
		return true;
	}
	// a tic of the way to his post: is he going?
	bool MwPostStep()
	{
		int r = MwStep(11.0);
		if (r == MW_THINK) { vel.xy = (0, 0); return false; }
		if (r == MW_GOES)
		{
			if (!mwMust) { mwMust = true; nMwPost++; ackTics = 30; refused = false; }      // (now he knows he can: the nod)
			return true;
		}
		bool went = mwWent;
		MwDrop();
		sent = false;
		vel.xy = (0, 0);
		if (r == MW_THERE) { post = pos; Say("POST reached, by his own way"); return false; }
		refused = true; ackTics = 30;
		// never set off: he is what he was. On the way: this is as far as he gets
		if (went) post = pos; else { staying = mwWas; post = mwPost; }
		Say(went ? "POST not reached: he stays here" : "ORDER go there: he knows no way");
		return false;
	}

	// ------------------------------------------------------------------------------------------------ to you
	// how much of your trail is still before him
	private double MwTrail()
	{
		int lo = hand.tbase, i = max(at - lo, 0);
		return max(hand.tx.Size() - i, 0) * RSQCO_Handler.STEP;
	}
	// (marine.zs Think, before the ladder) true: he comes by his own way this tic
	bool MwHome(double gap, bool sees)
	{
		int now = level.maptime;
		// (what he was at with it has been taken from him: he is here, so none of these has him any more)
		if (mwWhy == MW_POST || (mwWhy == MW_ROUND && sqRole != SQ_GO && sqRole != SQ_GATE && sqRole != SQ_WATCH) || (mwWhy == MW_CUT && cuStep < 6) || (mwWhy == MW_COVER && !tsOn)) MwDrop();
		if (mwWhy == MW_HOME)
		{
			if (hunting || duelOn || !MwOn()) { MwDrop(); return false; }
			bool bad = gap > 900.0 && (heDown || BnBand() >= 2);        // (you need him now: the ladder may put him there)
			if (bad || now > mwCan - 35 && mwMust && gap > 900.0 && !sees) { MwDrop(); HallTrail(); return false; }
			if (sees && gap < DIRECT && WsWay(pos.xy, pos.z, leader.pos.xy)) { MwDrop(); HallTrail(); return false; }
			bool set = mwState == 2;
			if (!set)
			{
				int p = MwPoll();
				if (p == MW_THINK) return false;                        // (he goes on as before meanwhile)
				if (p == MW_NONE || (!mwMust && mwLen > MwTrail() * 0.8)) { bool went = mwWent; MwDrop(); mwNext = now + 350; if (went) HallTrail(); return false; }
				nMwHome++;
			}
			double top = max(9.0, hand.fast * 1.15);
			if (gap > DIRECT) top = min(top * 1.4, 24.0);
			int r = MwStep(top);
			if (r == MW_THINK) return false;
			if (r != MW_GOES) { MwDrop(); mwNext = now + 350; HallTrail(); return false; }
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			wantLook = LookNow();
			wantGesture = vel.xy.Length() > 1.0 ? 1 : 2;
			SqDone(vel.xy.Length() > 1.0);
			return true;
		}
		if (mwWhy != 0 || sees || hunting || duelOn || gap < 400.0 || now < mwNext || !OnFloor() || !MwOn()) return false;
		mwNext = now + 70;
		if (MwTrail() < max(700.0, gap * 1.6)) return false;
		mwMust = false;
		MwAsk(leader.pos, MW_HOME);
		return false;
	}
	// (marine.zs Think) he is about to be put beside you: can he walk it? Once in MW_FAR tics, and not when you need him now
	bool MwInstead()
	{
		int now = level.maptime;
		if (hunting || duelOn || heDown || BnBand() >= 2 || !MwOn() || !OnFloor() || !TestMobjLocation()) return false;
		if (mwWhy == MW_HOME) { if (!mwMust) { mwMust = true; mwCan = now + MW_FAR; } return now < mwCan - 35; }
		if (mwWhy != 0 || now < mwCan) return false;
		mwCan = now + MW_FAR;
		if (!MwAsk(leader.pos, MW_HOME)) return false;
		mwMust = true;
		Say("MAP he looks for his own way to you first");
		return true;
	}

	// ------------------------------------------------------------------------------------------------ round their side (squad.zs Work: nowhere near by to go to)
	// (on his own chart. With the engine's map it is tacsquad.zs TsRoundFar)
	bool MwRound(Vector2 mid, Vector2 you, int side, Actor on, Array<Actor> foes)
	{
		if (!MwChartOn() || on == null || mwWhy != 0 || hand.chart.sState == 1) return false;
		let c = hand.chart;
		double hisYaw = atan2(you.y - mid.y, you.x - mid.x), ideal = clamp(IdealDist(Gun()), 176.0, 360.0);
		Array<int> best; Array<double> bw;
		Vector2 u = mid - you;
		double len = max(u.Length(), 1.0);
		u /= len;
		for (int i = 0; i < c.nx.Size(); i++)
		{
			Vector2 p = c.Flat(i), g = p - mid, r = p - you;
			if (abs(g.x) > 1200.0 || abs(g.y) > 1200.0) continue;
			// before you, or by one of them: he would rather not (squad.zs RSQCO_Field Price)
			double along = r dot u;
			if (along > 40.0 && along < len + 96.0 && abs(r.x * u.y - r.y * u.x) < 72.0 + along * 0.35) c.Tax(i, 500.0);
			for (int k = 0; k < foes.Size() && k < 8; k++) if (foes[k] != null && (foes[k].pos.xy - p).Length() < 144.0) { c.Tax(i, 500.0); break; }
			double far = g.Length();
			if (far < 144.0 || far > 480.0 || abs(c.nz[i] - on.pos.z) > 160.0) continue;
			double turn = DeltaAngle(hisYaw, atan2(g.y, g.x)), off = abs(turn);
			if ((side != 0 && turn * side < 0) || off < 55.0 || off > 130.0) continue;      // (squad.zs Weigh, the same)
			double w = 4.0 - abs(off - 90.0) / 25.0 - abs(far - ideal) / 120.0 - (p - pos.xy).Length() / 400.0;
			int k = 0;
			while (k < best.Size() && bw[k] >= w) k++;
			if (k >= 5) continue;
			best.Insert(k, i); bw.Insert(k, w);
			if (best.Size() > 5) { best.Pop(); bw.Pop(); }
		}
		for (int i = 0; i < best.Size(); i++)
		{
			Vector3 p = c.At(best[i]);
			if (c.dear[best[i]] > 0 || !WsRay(p + (0, 0, 38.0), on.pos + (0, 0, on.height * 0.6), false)) continue;
			return MwChartAsk(p, MW_ROUND);
		}
		c.TaxOff();
		return false;
	}
	// (squad.zs SqMove) a tic of it: 0 he is on his way, 1 he is there, 2 it is off
	int MwRoundStep(double pace)
	{
		bool set = mwState == 2;
		int r = MwStep(pace);
		if (r == MW_THINK) { vel.xy = (0, 0); return 0; }
		if (r == MW_GOES)
		{
			if (!set) { if (mwLen > 2400.0) return 2; nMwRound++; }      // (they will not stand there so long)
			return 0;
		}
		return r == MW_THERE ? 1 : 2;
	}

	// ------------------------------------------------------------------------------------------------ to cut you off (cutoff.zs)
	// from the place he takes you to be at, and the way you were going there. Never from where you are. Your trail costs more, so it is another way if there is one
	bool MwCutAsk(Vector3 at0, Vector2 head)
	{
		if (!MwChartOn() || mwWhy != 0 || hand.chart.sState == 1) return false;
		let c = hand.chart;
		double yaw = atan2(head.y, head.x);
		int best = -1; double top = -1000.0;
		for (int i = 0; i < c.nx.Size(); i++)
		{
			Vector2 g = c.Flat(i) - at0.xy;
			if (abs(g.x) > 760.0 || abs(g.y) > 760.0) continue;
			double far = g.Length();
			if (far < CU_LO || far > 760.0 || abs(c.nz[i] - at0.z) > 200.0) continue;      // (the floor about the place is felt 960 each way: he comes in over it)
			double by = abs(DeltaAngle(yaw, atan2(g.y, g.x)));
			if (by > 100.0) continue;
			double w = cos(by) * 2.0 - abs(far - 420.0) / 300.0 + frandom[RSQCO_Move](0.0, 1.0);
			if (w > top) { top = w; best = i; }
		}
		if (best < 0) return false;
		// his way down your trail: every fourth crumb, and the places by it
		int lo = hand.tbase, a = clamp(min(at, rvTo) - lo, 0, hand.tx.Size() - 1), b = clamp(max(at, rvTo) - lo, 0, hand.tx.Size() - 1);
		for (int i = a; i <= b; i += 4) c.TaxBy((hand.tx[i], hand.ty[i], hand.tz[i]), 72.0, 300.0);
		return MwChartAsk(c.At(best), MW_CUT);
	}
	// how much of the way found is your trail after all, 0 to 1
	double MwSame()
	{
		int n = mwX.Size(), same = 0;
		if (n == 0) return 1.0;
		int lo = hand.tbase, a = clamp(min(at, rvTo) - lo, 0, hand.tx.Size() - 1), b = clamp(max(at, rvTo) - lo, 0, hand.tx.Size() - 1);
		for (int k = 0; k < n; k++)
		{
			Vector3 q = MwAt(k);
			for (int i = a; i <= b; i += 3) if (abs(hand.tx[i] - q.x) < 72.0 && abs(hand.ty[i] - q.y) < 72.0 && abs(hand.tz[i] - q.z) < 48.0) { same++; break; }
		}
		return double(same) / n;
	}
}
