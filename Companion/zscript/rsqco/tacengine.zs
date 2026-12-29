// RSQ Companion: THE ENGINE'S OWN KNOWLEDGE OF THE LEVEL, where there is one. The owner, 2026-12-29, of the engine's squad brain: "Yes, put it in". NOT COMPILED, NOT RUN.
//
// RS Engine can work out any map by itself (its TacMap, src/playsim/p_tacmap.h): floor, rooms, gates, ways, cover, sight, claims, danger. It answers under the name TacMapService
// (its zscript/tacmap.zs), and a Service that is not there is no error: so this one pack runs on it, on an RS Engine without it and on QuestZDoom 17.3.
//
//   IT IS THERE AND WANTED   tacEng is set, every question of RSQCO_Tac (tacmind.zs, its end) goes there, and the script's own map of the level is not made at all
//   IT IS NOT                tacEng is null and tacmind.zs does it, as it did
//
// Setting: Level Map By The Engine (rsqco_tacengine, on). Off: the script's, on any engine; so the two can be put side by side in one map.
// How a question is put: numbers first ('put', one by one), then its name; what is more than one number comes back by 'got'.

extend class RSQCO_Handler
{
	transient RSQCO_TacEng tacEng;
	transient Service tacSvc; transient bool tacLooked;
	transient CVar cvTacEng;
	// (tacmind.zs TacTick) is it the engine's this tic? True: it is
	bool TacByEngine()
	{
		if (!tacLooked)
		{
			tacLooked = true;
			let it = ServiceIterator.Find("TacMapService");
			tacSvc = it.Next();
			if (tacSvc != null && tacSvc.GetInt("", "", 0, 0, null, 'available') < 1) tacSvc = null;
			if (Debug()) Console.Printf("RSQCO TAC the level is worked out by %s", tacSvc != null ? "the engine" : "script: this engine has no TacMap");
		}
		if (cvTacEng == null) cvTacEng = CVar.FindCVar("rsqco_tacengine");
		if (tacSvc == null || (cvTacEng != null && !cvTacEng.GetBool())) { tacEng = null; return false; }
		if (tacEng == null) { tacEng = new("RSQCO_TacEng"); tacEng.s = tacSvc; tacEng.h = self; tacEng.bNo = level.maptime * 4; }
		return true;
	}
}

class RSQCO_TacEng play
{
	const TE_HUNT = 5712;           // a hunter's number: your trail is dangerous ground to it, and to nobody else
	const TE_ROUND = 0x20000000;    // a ticket of Round: a way's own with this bit
	const TE_BEST = 32;             // TacMap.BEST: as few of them as can be, his shoulders too
	const TE_ASKED = 31;            // the wishes both know (RSQCO_Tac.ESpot up to NOHURT)

	Service s; RSQCO_Handler h;
	Array<Actor> eyes;              // WayEyes, till the next question
	int nFoes;                      // told since the last search
	int bNo; bool bOk, spOk; int spKind, spBad; Vector3 spAt, spPeek;      // the last search

	private void Put(int i, double v) { s.GetDouble("", "", i, v, null, 'put'); }
	private void PutV(int i, Vector3 p) { Put(i, p.x); Put(i + 1, p.y); Put(i + 2, p.z); }
	private double Got(int i) { return s.GetDouble("", "", i, 0, null, 'got'); }
	private Vector3 GotV(int i) { double x = Got(i), y = Got(i + 1), z = Got(i + 2); return (x, y, z); }
	private int Q(Name what, int n = 0, double d = 0, Actor who = null) { return s.GetInt("", "", n, d, who, what); }

	void KeepUp() { Q('Want'); }
	bool Ready() { return Q('Ready') != 0; }

	// ---- ways
	void Eye(Actor e) { if (e != null && eyes.Size() < 8) eyes.Push(e); }
	void EyesOff() { eyes.Clear(); }
	private void EyesTold() { for (int i = 0; i < eyes.Size(); i++) if (eyes[i] != null) Q('WayEyes', 0, 0, eyes[i]); eyes.Clear(); }
	// your keys are his, and what works a single time is yours to work (mapway.zs MwWorks)
	private void Rules()
	{
		Actor you = null;
		if (h != null && h.marine != null) you = h.marine.leader;
		Q('WayRules', 0, 0, you);
	}
	int AskWay(Actor who, Vector3 to, int mood, int team, double climb, double gap)
	{
		if (who == null) { EyesOff(); return -1; }
		EyesTold();
		Rules();
		PutV(0, to); Put(3, team); Put(4, climb); Put(5, gap); Put(6, 0);
		return Q('AskWay', mood, 0, who);
	}
	int WayState(int t) { return t < 0 ? RSQCO_Tac.NOTICKET : Q('WayState', t); }
	int WaySteps(int t) { return t < 0 ? 0 : Q('WaySteps', t); }
	Vector3, int, int WayStep(int t, int i)
	{
		int k = Q('WayStep', t, i);
		Vector3 p = GotV(0);
		int ln = int(Got(3));
		return p, k, ln;
	}
	double WayLength(int t) { if (t < 0) return 0; Q('WayLength', t); return Got(0); }
	bool WayPartial(int t) { return t < 0 || WayState(t) != RSQCO_Tac.FOUND || Q('WayLength', t) != 0; }
	void DropWay(int t) { if (t >= 0) Q('DropWay', t); }

	bool Straight(Actor who, Vector3 p, Vector3 r) { if (who == null) return false; PutV(0, p); PutV(3, r); return Q('Straight', 0, 0, who) != 0; }
	bool Clear(Vector3 p, Vector3 r) { PutV(0, p); PutV(3, r); return Q('Clear') != 0; }
	int Distance(Actor who, Vector3 p, Vector3 r) { if (who == null) return -1; Rules(); PutV(0, p); PutV(3, r); return Q('Distance', 0, 0, who); }

	// ---- rooms
	int AreaAt(Vector3 p) { PutV(0, p); return Q('AreaAt'); }
	Vector3, int AreaInfo(int r) { int n = Q('AreaInfo', r); Vector3 p = GotV(0); return p, n; }
	int AreaGate(int r, int i) { return Q('AreaGate', r, i); }
	bool AreaSees(int r, int o) { return Q('AreaSees', r, o) != 0; }
	int GateKind(int g) { return g < 0 ? RSQCO_Tac.NOSTEP : Q('GateInfo', g); }
	int GateSide(int g, int i) { if (g < 0) return -1; Q('GateInfo', g); return int(Got(i == 0 ? 5 : 6)); }
	Vector3 GatePos(int g) { if (g < 0) return (0, 0, 0); Q('GateInfo', g); return GotV(0); }
	Vector3, double, double, int, int, int GateInfo(int g)
	{
		int k = Q('GateInfo', g);
		Vector3 p = GotV(0);
		double yaw = Got(3), across = Got(4);
		int a = int(Got(5)), b = int(Got(6));
		return p, yaw, across, k, a, b;
	}

	// ---- spots. The engine does a whole search in one go; its asker hears of it when he looks (StepSpot), a tic later, as from the script
	void Foe(Actor f) { if (f != null && nFoes < 8) { nFoes++; Q('SpotFoe', 0, 0, f); } }
	void FoeEye(Vector3 p, double up) { if (nFoes < 8) { nFoes++; PutV(0, p); Put(3, up); Q('SpotEye'); } }
	// (40: what marine.zs ThroughHim would hold his fire for, and a little)
	void Lane(Vector3 p, double wide) { PutV(0, p); Put(3, wide); Put(4, 40.0); Q('SpotLane'); }
	void Angle(double from, double lo, double hi, int side) { Put(0, from); Put(1, lo); Put(2, hi); Q('SpotAngle', side); }
	bool Find(Actor who, Vector3 about, double furthest, int want, Vector3 aim, double lo, double hi, int team, double nearest)
	{
		int ask = want & TE_ASKED;
		if ((want & (RSQCO_Tac.COVERED | RSQCO_Tac.HIDDEN)) != 0)
		{
			ask = ask | TE_BEST;
			Q('SpotBare', (want & RSQCO_Tac.HIDDEN) != 0 ? 0 : RSQCO_Tac.MayBare(nFoes));
		}
		nFoes = 0;
		PutV(0, about); Put(3, furthest); PutV(4, aim); Put(7, lo); Put(8, hi); Put(9, team); Put(10, nearest);
		int n = Q('FindSpot', ask, 0, who);
		spOk = false; spBad = 0; spKind = RSQCO_Tac.OPEN; spAt = (0, 0, 0); spPeek = (0, 0, 0);
		// (the best first. The marine who asks is asked himself of each, if he wants to be: sharpalive.zs LxLikes. All of them are read out before he is: he asks the engine too)
		Array<double> px, py, pz, qx, qy, qz; Array<int> kind, bad;
		for (int i = 0; i < n && i < 8; i++)
		{
			kind.Push(Q('SpotGet', i));
			px.Push(Got(0)); py.Push(Got(1)); pz.Push(Got(2)); qx.Push(Got(3)); qy.Push(Got(4)); qz.Push(Got(5));
			bad.Push(int(Got(6)) * 3 + int(Got(7)));
		}
		let r = RSQCO_Marine(who);
		// COVER IS WHAT HE CAN GET BEHIND. Hidden from the worst of them and in plain sight of the one he shoots at, with nothing to duck under and no step to a side: there one of three
		// stood out all the fight (the game of 2026-12-29 08:20). So those come last, and count as bad
		bool shoots = (want & RSQCO_Tac.COVERED) != 0 && (want & RSQCO_Tac.SEES) != 0;
		if (shoots) for (int i = 0; i < kind.Size(); i++) if ((kind[i] & (RSQCO_Tac.LOW | RSQCO_Tac.CORNER)) == 0) bad[i] += 4;
		for (int go = 0; go < 2 && !spOk; go++) for (int i = 0; i < kind.Size(); i++)
		{
			if (shoots && ((kind[i] & (RSQCO_Tac.LOW | RSQCO_Tac.CORNER)) == 0) != (go == 1)) continue;
			if (!shoots && go == 1) break;
			Vector3 p = (px[i], py[i], pz[i]);
			if ((want & RSQCO_Tac.DIRECT) != 0 && !Straight(who, about, p)) continue;
			if ((want & RSQCO_Tac.ASKS) != 0 && r != null && !r.LxLikes(p)) continue;
			spOk = true; spAt = p; spPeek = (qx[i], qy[i], qz[i]); spKind = kind[i]; spBad = bad[i];
			break;
		}
		return spOk;
	}
	int BeginSpot(Actor who, Vector3 about, double furthest, int want, Vector3 aim, double lo, double hi, double nearest)
	{
		if (who == null || AreaAt(about) < 0) { SpotsOff(); return 0; }
		Find(who, about, furthest, want, aim, lo, hi, RSQCO_Squad.TS_TEAM, nearest);
		bNo++; bOk = true;
		return bNo;
	}
	// 1 found, -1 none, -2 another question came between
	int StepSpot(int id) { if (!bOk || id != bNo) return -2; return spOk ? 1 : -1; }
	// what was told and is not to be asked after all
	void SpotsOff() { nFoes = 0; bOk = false; Q('SpotOff'); }

	// what is between him, standing at p, and somebody's eyes over `from`: looked along, as the script's is
	int CoverAt(Vector3 p, Vector3 from)
	{
		Vector3 e = from + (0, 0, 42.0);
		if (Clear(e, p + (0, 0, 24.0))) return RSQCO_Tac.OPEN;
		return Clear(e, p + (0, 0, 45.0)) ? RSQCO_Tac.LOW : RSQCO_Tac.FULL;
	}

	// ---- by another gate
	int AskFlank(Actor who, Vector3 target, Vector3 front, int team, double climb, double gap)
	{
		if (who == null) { EyesOff(); return -1; }
		// (none to be had: said at once, so that he can ask for something else)
		int room = AreaAt(target);
		int ways = room >= 0 ? Q('AreaInfo', room) : 0;
		if (ways < 2 || room == AreaAt(who.pos)) { EyesOff(); return -1; }
		if (team != 0 && h != null && h.squad != null) for (int i = 0; i < h.squad.foes.Size() && i < 4; i++) Eye(h.squad.foes[i]);
		EyesTold();
		Rules();
		PutV(0, target); PutV(3, front); Put(6, team); Put(7, climb); Put(8, gap);
		return Q('AskFlank', 0, 0, who);
	}
	// (a hunt) tacmind.zs Round: a place some way on from where he takes you to be, out of its sight, and a way there that is not your trail
	int AskRound(Actor who, Vector3 place, Vector2 head, double climb)
	{
		EyesOff();
		if (who == null || h == null) return -1;
		// (straight on rather than to a side; and out of its sight, or in it if there is nowhere else)
		bool ok = false;
		for (int i = 0; i < 3 && !ok; i++)
		{
			SpotsOff();
			FoeEye(place, 42.0);
			Angle(atan2(head.y, head.x), 0.0, i == 0 ? 60.0 : 100.0, 0);
			ok = Find(who, place, 700.0, i < 2 ? RSQCO_Tac.HIDDEN | RSQCO_Tac.NOHURT : RSQCO_Tac.NOHURT, place, 200.0, 700.0, 0, 200.0);
		}
		if (!ok) return -1;
		bOk = false;                                            // (it was nobody's search for cover)
		Vector3 to = spAt;
		for (int i = max(h.tx.Size() - 200, 0); i < h.tx.Size(); i += 12) Threat(TE_HUNT, (h.tx[i], h.ty[i], h.tz[i]), 64.0, 400, 200);
		int t = AskWay(who, to, RSQCO_Tac.SAFE, TE_HUNT, climb, 0);
		return t >= 0 ? t | TE_ROUND : -1;
	}
	private bool IsRound(int t) { return t >= 0 && (t & TE_ROUND) != 0; }
	int FlankState(int t) { if (t < 0) return RSQCO_Tac.NOTICKET; return IsRound(t) ? WayState(t & ~TE_ROUND) : Q('FlankState', t); }
	int, int, Vector3 FlankInfo(int t)
	{
		Vector3 p = (0, 0, 0);
		if (t < 0) return -1, -1, p;
		if (IsRound(t))
		{
			int w = t & ~TE_ROUND, n = WaySteps(w), k, ln;
			if (n <= 0) return -1, -1, p;
			[p, k, ln] = WayStep(w, n - 1);
			return w, -1, p;
		}
		int way = Q('FlankInfo', t);
		p = GotV(0);
		int g = int(Got(3));
		return way, g, p;
	}
	void DropFlank(int t) { if (t < 0) return; if (IsRound(t)) DropWay(t & ~TE_ROUND); else Q('DropFlank', t); }

	// ---- between friends
	bool Claim(Actor who, Vector3 p, int tics, int team) { if (who == null) return false; PutV(0, p); Put(3, team); return Q('Claim', tics, 0, who) != 0; }
	void Release(Actor who, int team) { if (who != null) Q('Release', team, 0, who); }
	Actor ClaimedBy(Vector3 p, double within) { PutV(0, p); Put(3, within); return Actor(s.GetObject("", "", RSQCO_Squad.TS_TEAM, 0, null, 'ClaimedBy')); }
	void Threat(int team, Vector3 p, double far, int how, int tics) { PutV(0, p); Put(3, far); Put(4, how); Put(5, tics); Q('Threat', team); }
	void Hurt(int team, Vector3 p, int how) { PutV(0, p); Put(3, how); Q('Hurt', team); }
	int ThreatAt(Vector3 p) { PutV(0, p); return Q('ThreatAt', RSQCO_Squad.TS_TEAM); }
}
