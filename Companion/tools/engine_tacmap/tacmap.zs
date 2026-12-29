// [TACMAP] THE LEVEL, AS SOMEBODY WHO HAS TO FIGHT IN IT KNOWS IT (src/playsim/p_tacmap.h).
//
// Where one can walk, every way into every room, cover, what sees what, who threatens which ground and who has claimed
// which spot: worked out by the engine for any map. For a monster, a bot or a companion of any mod.
//
//   TacMap.Want();                                    // every tic you need it. Nobody wants it: nothing is built
//   if (!TacMap.Ready()) return;                      // a second or two after the first Want
//   int t = TacMap.AskWay(self, target.pos, TacMap.UNSEEN | TacMap.APART);
//   if (TacMap.WayState(t) == TacMap.FOUND) ...       // some tics later: WaySteps(t), then [pos, kind, line] = WayStep(t, i)
//
// Long questions give a TICKET and are answered some tics later, on the same tic on every machine of a netgame. A ticket not looked at
// for 10 seconds is thrown away. -1 is no ticket. A saved game keeps claims, threats and hurts, and NO tickets: ask again when one is not known.
struct TacMap native play
{
	enum EWayState { NOTICKET, WORKING, FOUND, NOWAY }
	enum EMood { QUICK = 0, UNSEEN = 1, SAFE = 2, APART = 4, WIDE = 8 }
	enum EStep { NOSTEP, WALK, DROP, CLIMB, JUMP, DOOR, LIFT, TELE }
	enum ECover { OPEN = 0, LOW = 1, CORNER = 2, FULL = 4 }
	enum ESpot { COVERED = 1, SEES = 2, HIDDEN = 4, FREE = 8, NOHURT = 16, BEST = 32 }

	native static void Want();
	native static bool Ready();
	native static int Changes();										// counts up when the ground has changed: an old way may be wrong

	// ---- ways. who's own size, keys and step count. climb: the highest ledge he gets up; gap: the widest he jumps. team: his friends' number, any but 0
	native static int AskWay(Actor who, Vector3 to, int mood = 0, int team = 0, double climb = 0, double gap = 0, double nearEnough = 0);
	native static void WayEyes(Actor eye);								// before AskWay (UNSEEN) or AskFlank: somebody he keeps out of the sight of (at most 8; forgotten after the next Ask)
	native static void WayRules(Actor keysOf = null, bool once = true);	// before AskWay, AskFlank or Distance: he has this one's keys too (a companion his player's); once false: he keeps away from what can be worked a single time
	native static int WayState(int ticket);
	native static int WaySteps(int ticket);
	native static Vector3, int, int WayStep(int ticket, int i);			// where, how one gets there (EStep), the line that works it or -1
	native static double WayLength(int ticket);
	native static bool WayPartial(int ticket);							// it only leads to the nearest he can get
	native static void DropWay(int ticket);

	native static bool Straight(Actor who, Vector3 from, Vector3 to);	// can he walk it straight, his whole width, as things are now
	native static bool Clear(Vector3 from, Vector3 to, bool shot = false);	// nothing solid between
	native static int Distance(Actor who, Vector3 from, Vector3 to);	// about how far to walk, at once. -1: no way

	// ---- rooms
	native static int AreaAt(Vector3 p);								// -1: none
	native static Vector3, int AreaInfo(int area);						// the place in it nearest its middle, how many gates
	native static int AreaGate(int area, int i);
	native static Vector3, double, double, int, int, int GateInfo(int gate);	// middle, yaw from a to b, width, kind (EStep), area a, area b
	native static bool AreaSees(int a, int b);

	// ---- spots. Foe first, as often as there are foes (at most 8); then one FindSpot, which forgets them
	native static void SpotFoe(Actor foe);								// the worst for him first
	native static void SpotEye(Vector3 at, double up = 41);				// ...or a place where nobody is yet: its floor, and how high over it the eyes would be
	native static void SpotBare(int most);								// COVERED: so many of them may see him there all the same, never the first. Hidden from a whole crowd there is hardly ever a spot
	native static void SpotOff();										// what was said for the next FindSpot is forgotten
	native static void SpotLane(Vector3 from, double wide, double clear = 0);	// a friend stands here: keep out of his line to `aim`, this wide; clear: and he must not be this near his own
	native static void SpotAngle(double from, double lo, double hi, int side = 0);	// seen from `aim`, this far round from the direction `from`
	native static bool, Vector3, int, Vector3 FindSpot(Actor who, Vector3 around, double furthest, int want, Vector3 aim, double aimLo = 0, double aimHi = 100000, int team = 0, double nearest = 0);	// found, where, ECover, where to step to shoot
	// BEST: the one the fewest see, and see least of. All that the last FindSpot found, the best first: for one who has wishes of his own
	native static int SpotCount();
	native static Vector3, int, Vector3, int, int SpotGet(int i);		// where, ECover (more than one may be set), where to step to shoot, how many of them see him there, how many of the first two see an edge of him
	native static int CoverAt(Vector3 p, Vector3 from);					// ECover against somebody there

	// ---- a way in by another door than the one `front` is at
	native static int AskFlank(Actor who, Vector3 target, Vector3 front, int team = 0, double climb = 0, double gap = 0);
	native static int FlankState(int ticket);							// EWayState
	native static int, int, Vector3 FlankInfo(int ticket);				// a way's ticket (WayStep and the rest), the gate, where it is
	native static void DropFlank(int ticket);

	// ---- between friends
	native static bool Claim(Actor who, Vector3 at, int tics, int team);
	native static void Release(Actor who, int team);
	native static Actor ClaimedBy(Vector3 at, double within, int team);
	native static void Threat(int team, Vector3 at, double reach, int amount, int tics);	// this ground is dangerous to them: 1 to 1000
	native static void Hurt(int team, Vector3 at, int amount);			// one of them was hurt here. Remembered for minutes
	native static int ThreatAt(int team, Vector3 p);					// 0 to 1000
}

// THE SAME BY NAME, for a mod that must also load where there is no TacMap (another engine, an older one of ours): naming the struct there would stop
// its scripts from compiling, and a Service that is not found is no error.
//
//   let it = ServiceIterator.Find("TacMapService"); let s = it.Next();			// null: do as you did without
//   s.GetDouble("", "", 0, to.x, null, 'put'); ... 1, to.y ... 2, to.z ...		// first what goes with the question, number by number
//   int t = s.GetInt("", "", mood, 0, self, 'AskWay');							// then the question: its first number is intArg, who it is about objectArg
//   double x = s.GetDouble("", "", 0, 0, null, 'got');							// what is more than one number comes back here
//
// Each question below says what it takes: p0 to p10 were `put`, n is intArg, d doubleArg, who objectArg; o0 to o7 come back by `got`. What they mean is said above.
// Put and ask in one go: the numbers are everybody's. Playsim only, like all of it.
class TacMapService : Service
{
	private double p[11], o[8];
	private Vector3 PV(int i) { return (p[i], p[i + 1], p[i + 2]); }
	private void OV(int i, Vector3 v) { o[i] = v.x; o[i + 1] = v.y; o[i + 2] = v.z; }

	override double GetDouble(String request, string stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (nameArg == 'put') { if (intArg >= 0 && intArg < 11) p[intArg] = doubleArg; return doubleArg; }
		if (nameArg == 'got') return intArg >= 0 && intArg < 8 ? o[intArg] : 0;
		return 0;
	}

	override Object GetObject(String request, string stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (nameArg == 'ClaimedBy') return TacMap.ClaimedBy(PV(0), p[3], intArg);	// n team, p0-2 where, p3 within
		return null;
	}

	override int GetInt(String request, string stringArg, int n, double d, Object objectArg, Name nameArg)
	{
		let who = Actor(objectArg);
		Vector3 v, w; double x, y; int a, b, c;
		switch (nameArg)
		{
		case 'available': return 1;
		case 'Want': TacMap.Want(); return 1;
		case 'Ready': return TacMap.Ready() ? 1 : 0;
		case 'Changes': return TacMap.Changes();

		case 'AskWay': return TacMap.AskWay(who, PV(0), n, int(p[3]), p[4], p[5], p[6]);	// who, n mood, p0-2 to, p3 team, p4 climb, p5 gap, p6 nearEnough
		case 'WayEyes': TacMap.WayEyes(who); return 1;
		case 'WayRules': TacMap.WayRules(who, n != 0); return 1;			// who: whose keys, n may he work what works once
		case 'WayState': return TacMap.WayState(n);
		case 'WaySteps': return TacMap.WaySteps(n);
		case 'WayStep': [v, a, b] = TacMap.WayStep(n, int(d)); OV(0, v); o[3] = b; return a;	// n ticket, d which: its EStep. o0-2 where, o3 the line
		case 'WayLength': o[0] = TacMap.WayLength(n); return TacMap.WayPartial(n) ? 1 : 0;			// o0 how long. 1: it does not go all the way
		case 'DropWay': TacMap.DropWay(n); return 1;

		case 'Straight': return TacMap.Straight(who, PV(0), PV(3)) ? 1 : 0;			// who, p0-2 from, p3-5 to
		case 'Clear': return TacMap.Clear(PV(0), PV(3), n != 0) ? 1 : 0;			// the same; n 1: what stops a shot
		case 'Distance': return TacMap.Distance(who, PV(0), PV(3));

		case 'AreaAt': return TacMap.AreaAt(PV(0));
		case 'AreaInfo': [v, a] = TacMap.AreaInfo(n); OV(0, v); return a;	// how many gates. o0-2 its middle
		case 'AreaGate': return TacMap.AreaGate(n, int(d));
		case 'GateInfo': [v, x, y, a, b, c] = TacMap.GateInfo(n); OV(0, v); o[3] = x; o[4] = y; o[5] = b; o[6] = c; return a;	// its EStep. o0-2 where, o3 yaw, o4 width, o5 and o6 its areas
		case 'AreaSees': return TacMap.AreaSees(n, int(d)) ? 1 : 0;

		case 'SpotFoe': TacMap.SpotFoe(who); return 1;
		case 'SpotEye': TacMap.SpotEye(PV(0), p[3]); return 1;				// p0-2 where, p3 how high
		case 'SpotBare': TacMap.SpotBare(n); return 1;
		case 'SpotOff': TacMap.SpotOff(); return 1;
		case 'SpotLane': TacMap.SpotLane(PV(0), p[3], p[4]); return 1;		// p0-2 from, p3 wide, p4 clear
		case 'SpotAngle': TacMap.SpotAngle(p[0], p[1], p[2], n); return 1;	// p0 from, p1 lo, p2 hi, n side
		case 'FindSpot':	// who, n want, p0-2 around, p3 furthest, p4-6 aim, p7 and p8 how far from it, p9 team, p10 nearest: how many were found
			TacMap.FindSpot(who, PV(0), p[3], n, PV(4), p[7], p[8], int(p[9]), p[10]);
			return TacMap.SpotCount();
		case 'SpotGet': [v, a, w, b, c] = TacMap.SpotGet(n); OV(0, v); OV(3, w); o[6] = b; o[7] = c; return a;	// its ECover. o0-2 where, o3-5 where to step, o6 bare, o7 sides
		case 'CoverAt': return TacMap.CoverAt(PV(0), PV(3));

		case 'AskFlank': return TacMap.AskFlank(who, PV(0), PV(3), int(p[6]), p[7], p[8]);	// who, p0-2 target, p3-5 front, p6 team, p7 climb, p8 gap
		case 'FlankState': return TacMap.FlankState(n);
		case 'FlankInfo': [a, b, v] = TacMap.FlankInfo(n); OV(0, v); o[3] = b; return a;		// the way's ticket. o0-2 where, o3 the gate
		case 'DropFlank': TacMap.DropFlank(n); return 1;

		case 'Claim': return TacMap.Claim(who, PV(0), n, int(p[3])) ? 1 : 0;		// who, n tics, p0-2 where, p3 team
		case 'Release': TacMap.Release(who, n); return 1;
		case 'Threat': TacMap.Threat(n, PV(0), p[3], int(p[4]), int(p[5])); return 1;		// n team, p0-2 where, p3 reach, p4 amount, p5 tics
		case 'Hurt': TacMap.Hurt(n, PV(0), int(p[3])); return 1;			// n team, p0-2 where, p3 amount
		case 'ThreatAt': return TacMap.ThreatAt(n, PV(0));
		}
		return 0;
	}
}
