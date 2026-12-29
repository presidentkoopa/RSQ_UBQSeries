// RSQ Companion: THE SQUAD FIGHTS BY THE LEVEL. The owner, 2026-12-28: "we have a squad and if we find a way to teach them a given level they can reall work
// together in the FEAR and Selaco style". NOT RUN (notes/TO_TEST.md).
//
// WHAT THEY KNOW OF THE LEVEL IS IN tacmind.zs ("the engine" below is that): where one can stand and walk, the ways into a room, what hides you from whom. Nobody has to
// have been there, but what is far off is known later. This file is what the squad does with it. squad.zs keeps the plan and calls this; mapway.zs walks the ways.
// Switches: Squad Tactics and Thinks For Himself, both; off, TacOn says no, nobody asks for the map, and he is the marine he was. Not in the Break Room, not in the
// training hall but for its squad room. Fights From Cover (rsqco_cover, on) is the first of these alone.
//
//   1 COVER            each fights from a spot of his own, claimed: hidden from the awake ones, sees his, out of your line of fire, near you. He steps out (or stands up)
//                      to shoot and back (or down) to load, and now and then for a moment. Never more than half of them hidden at once. Another spot when they have come
//                      round it, when one is on him, when you have gone on: one goes at a time, the others shoot (squad.zs MayStep). A RETREAT goes from cover to cover.
//   2 ANOTHER GATE     they are in one room with two ways in or more, and you are not in it: one or two go in by another. They hold their fire till all are there: a nod,
//                      and they open up together. Whoever stays pins them. Nowhere near to go round to: the same.
//   3 A DOOR           the room behind it has three ways in or more: with three men, one goes to another of them, if it is near on foot. He comes in when you do.
//   4 LOST             what they fought is out of everybody's sight: each has his gun on one of the ways out of the room it was lost in, not on where it stood.
//   5 WHAT IT IS TOLD  ground the awake ones threaten, where you or a man was hit (kept for minutes), who has which spot. So ways go round what is dangerous.
//
// NO MORE THAN ONE SEARCH FOR A SPOT A TIC, of all of them together (TsCover); ways and gates are asked for and answered some tics later.
// F.E.A.R. and Selaco are where the idea is from; no line of either is here. EVERY NUMBER IS THIS LANE'S OWN, none tried.

extend class RSQCO_Handler
{
	transient int tacTic; transient bool tacYes;
	transient CVar cvKnows, cvCover, cvTac;

	// is the engine's map of the level wanted at all?
	bool TacOn()
	{
		if (tacTic == level.maptime + 1) return tacYes;         // (asked many times a tic)
		tacTic = level.maptime + 1;
		if (cvTac == null) cvTac = CVar.FindCVar("rsqco_tac");
		tacYes = (cvTac == null || cvTac.GetBool()) && marine != null && marine.leader != null && squad != null && marine.BrainOn() && squad.Asked() && !RSQCO_Marine.InRoom() && (!marine.InHall() || marine.HallTactics());
		return tacYes;
	}
	// ...and is it there? (A second or two after a map begins)
	bool TacReady() { return TacOn() && RSQCO_Tac.Ready(); }
	// Knows The Level: 1 the whole of it, 0 only where one of you has been (mapway.zs)
	bool KnowsAll()
	{
		if (cvKnows == null) cvKnows = CVar.FindCVar("rsqco_knows");
		return cvKnows == null || cvKnows.GetInt() > 0;
	}
	bool CoverOn()
	{
		if (cvCover == null) cvCover = CVar.FindCVar("rsqco_cover");
		return cvCover == null || cvCover.GetBool();
	}
}

extend class RSQCO_Squad
{
	const TS_TEAM = 5711;           // our number among the engine's teams: any but 0, and hardly another mod's
	const TS_STAY = 50;             // tics he keeps a spot, at the least
	const TS_NEAR = 144.0;          // one of them this near: he goes
	const TS_WAIT = 210;            // the first one there waits this long for the second
	const TS_ROUND_MOST = 2400.0;   // units on foot: they will not stand there so long (mapway.zs MwRoundStep)
	const TS_GATE_FAR = 900.0;      // "near on foot", for the other door
	const TS_WATCH_FOR = 350;

	// what TsSpot found
	Vector3 tsFAt, tsFStep; int tsFKind;
	int tsOneTic;                   // the last tic one was found in one go: not two of them in one tic (sharpmind.zs)
	// ---- 2
	int tsTk, tsTic;                // the engine's ticket for another gate and one more, 0 none; since when
	bool tsFirst;                   // it was asked before the floor near by was
	bool tsFlankTried, tsByGate, tsOpened;
	int tsGate;                     // the gate the first man took, -1 none
	Vector3 tsRoomAt;
	// ---- 3
	Vector3 tsDoorMid;
	// ---- 4
	Actor lostWho; Vector3 lostAt;
	bool tsWatchOn; int tsWatchTic, tsWatchWas, tsWatchMan, tsWatchArea;
	Vector2 tsWatchYou;
	Array<int> tsGates, tsTaken;
	// ---- 5
	int tsHurtWas; bool tsHurtSet; int tsHealth;
	int nTsAsk, nTsSpot, nTsFlanked, nTsFlank, nTsOpen, nTsGate, nTsWatch, nTsHurt, nTsBack;

	void TsOff(String why)
	{
		for (int i = 0; i < men.Size(); i++) men[i].TsDrop(why);
		tsWatchOn = false; tsByGate = false; tsOpened = false; lostWho = null; tsHurtSet = false;
		TsTicketOff();
	}
	private void TsTicketOff() { if (tsTk > 0) RSQCO_Tac.DropFlank(tsTk - 1); tsTk = 0; }
	void TsCounts()
	{
		Console.Printf("RSQCO SQUAD by the level: spots asked %d taken %d, come round %d; other gates %d, opened up %d; a room's other door %d; ways out watched %d; hurt told %d; back to cover %d", nTsAsk, nTsSpot, nTsFlanked, nTsFlank, nTsOpen, nTsGate, nTsWatch, nTsHurt, nTsBack);
	}

	// ------------------------------------------------------------------------------------------------ 5: what the engine is told
	private void TsTell(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime;
		// the last place one of them was seen at: the nearest to you
		if (nFoes > 0)
		{
			double least = 100000.0;
			for (int i = 0; i < foes.Size(); i++)
			{
				if (foes[i] == null || foes[i].health <= 0) continue;
				double f = foes[i].Distance2D(you);
				if (f < least) { least = f; lostWho = foes[i]; lostAt = foes[i].pos; }
			}
		}
		if (!h.TacReady()) return;
		if (now % 9 == 2)
		{
			for (int i = 0; i < foes.Size() && i < 12; i++)
			{
				let mo = foes[i];
				if (mo == null || mo.health <= 0) continue;
				int k = r.bnWho.Find(mo);
				double pts = k < r.bnWho.Size() ? r.bnPts[k] : 2.0;
				RSQCO_Tac.Threat(TS_TEAM, mo.pos, mo.MissileState != null ? 900.0 : 256.0, clamp(int(60.0 + pts * 30.0), 60, 800), 12);
			}
		}
		// you have been hit (brain.zs BnHurt: by a monster)
		if (!tsHurtSet) { tsHurtSet = true; tsHurtWas = r.bnHurtTic; tsHealth = you.health; }
		if (r.bnHurtTic != tsHurtWas)
		{
			tsHurtWas = r.bnHurtTic;
			RSQCO_Tac.Hurt(TS_TEAM, you.pos, clamp((tsHealth - you.health) * 8, 40, 600));
			nTsHurt++;
		}
		tsHealth = you.health;
	}

	// ------------------------------------------------------------------------------------------------ a spot
	// the engine's best for him, into tsFAt, tsFKind and tsFStep (where he steps to, to shoot)
	bool TsSpot(RSQCO_Marine m, Vector3 about, double furthest, int want, Vector3 aim, double lo, double hi, double nearest, bool slow = false)
	{
		m.TsUp();
		if ((want & (RSQCO_Tac.COVERED | RSQCO_Tac.HIDDEN)) != 0)
		{
			Array<Actor> all;
			TsShooters(m, all);
			for (int i = 0; i < all.Size(); i++) RSQCO_Tac.SpotFoe(all[i]);
		}
		if (m.leader != null) RSQCO_Tac.SpotLane(m.leader.pos, 56.0);
		if (slow) { nTsAsk++; tsSkId = RSQCO_Tac.BeginSpot(m, about, furthest, want, aim, lo, hi, nearest); return tsSkId > 0; }       // (true: it is under way, TsSeekOn)
		tsOneTic = level.maptime;
		bool ok; Vector3 spot; int kind; Vector3 stepTo;
		[ok, spot, kind, stepTo] = RSQCO_Tac.FindSpot(m, about, furthest, want, aim, lo, hi, TS_TEAM, nearest);
		nTsAsk++;
		if (!ok) return false;
		tsFAt = spot; tsFKind = kind; tsFStep = stepTo;
		return true;
	}
	// WHOM HE NEEDS COVER FROM: those that shoot, the worst for him first, eight at the most. A pinky walks round any wall, and one a map away hits nobody
	const TS_SHOOT_FAR = 1536.0;
	void TsShooters(RSQCO_Marine m, out Array<Actor> all)
	{
		all.Clear();
		Array<double> bad;
		for (int i = 0; i < foes.Size(); i++)
		{
			let mo = foes[i];
			if (mo == null || mo.health <= 0 || mo.MissileState == null) continue;
			double w = mo.Distance2D(m);
			if (w > TS_SHOOT_FAR) continue;
			if (mo.target == m) w -= 900.0; else if (mo.target == m.leader) w -= 300.0;
			if (mo == m.foe) w -= 250.0;
			int k = all.Size();
			while (k > 0 && bad[k - 1] > w) k--;
			if (k >= 8) continue;
			all.Insert(k, mo); bad.Insert(k, w);
			if (all.Size() > 8) { all.Pop(); bad.Pop(); }
		}
	}
	// DOES HE NEED IT NOW? One that shoots is after him, or he has just been hit, or it is a hard fight. Else he stands and shoots: cover costs him shots (thirty seconds in
	// the training room, 2026-12-29: 38 from cover, 88 without)
	private bool TsWanted(RSQCO_Marine r, RSQCO_Marine m)
	{
		if (tsNow.Size() == 0) return false;
		if (m.health < 50 || (m.hurtTic > 0 && level.maptime < m.hurtTic + 105) || r.BnBand() >= 2) return true;
		for (int i = 0; i < tsNow.Size(); i++) if (tsNow[i].target == m) return true;
		return false;
	}
	private Actor TsNearest(Vector2 p)
	{
		Actor on = null;
		double least = 100000.0;
		for (int i = 0; i < foes.Size(); i++)
		{
			if (foes[i] == null || foes[i].health <= 0) continue;
			double f = (foes[i].pos.xy - p).Length();
			if (f < least) { least = f; on = foes[i]; }
		}
		return on;
	}

	// ------------------------------------------------------------------------------------------------ 1: cover
	// how far from you he may stand
	// (160 and 240 where you need him near: there was hardly ever anything to stand behind so near you)
	private double TsReach(RSQCO_Marine r, RSQCO_Marine m) { return min(r.BnCover() ? 208.0 : r.BnBand() >= 2 ? 304.0 : 384.0, m.Leash()); }

	private void TsCover(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime;
		bool on = h.TacReady() && h.CoverOn() && !r.youDown && !r.RetreatOn() && lately < 330.0 && !tsWatchOn;
		bool asked = TsSeekOn(r, you, on);                      // (one search at a time)
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[(i + now) % men.Size()];                // (whose turn it is to ask first goes round)
			// (all of them behind something, loading: the fight is not over for that)
			bool hot = Fighting() || (m.tsOn && m.loadUntil > now && now < fightTic + 140);
			if (!on || !hot || !m.TsFit()) { if (m.tsOn) m.TsDrop(hot ? "he can not stay" : "the fight is over"); continue; }
			String why = "";
			if (m.tsOn)
			{
				if ((now + m.mate * 3) % 9 != 0) continue;
				if ((now + m.mate * 9) % 63 < 9) m.TsClaim(m.tsAt, 140);
				why = TsMoveOn(r, m, you);
				if (why == "") continue;
			}
			if (asked || now < m.tsNext) continue;
			asked = true;
			TsSeek(r, m, you, why);
		}
	}
	// is his spot no good any more? "": it is
	private Array<Actor> tsNow;
	private String TsMoveOn(RSQCO_Marine r, RSQCO_Marine m, PlayerPawn you)
	{
		int now = level.maptime;
		int bare = 0;
		for (int i = 0; i < foes.Size(); i++) if (foes[i] != null && m.Distance2D(foes[i]) < TS_NEAR && abs(foes[i].pos.z - m.pos.z) < 72.0) return "one is on him";
		if (m.tsLane > 8) return "you are in his line";
		if (now < m.tsSince + TS_STAY) return "";
		if ((m.tsAt.xy - you.pos.xy).Length() > TsReach(r, m) + 96.0) return "you have gone on";
		// (as it was chosen: tacmind.zs Bare)
		TsShooters(m, tsNow);
		if (tsNow.Size() == 0) return "none of them shoots";
		bool worst = false;
		for (int i = 0; i < tsNow.Size() && i < 5; i++)
		{
			let mo = tsNow[i];
			if (RSQCO_Tac.CoverAt(m.tsAt, mo.pos) != RSQCO_Tac.OPEN) continue;
			if (RSQCO_Tac.Clear(mo.pos + (0, 0, mo.height * 0.75), m.tsAt + (0, 0, 24.0))) { bare++; if (i == 0 && mo.target == m) worst = true; }
		}
		// (the worst of them is another one every moment, so it counts only while it is after him; and one may always look in: they walk about. He had run from spot to spot, 24
		// times out of 23 spots, in the start of 2026-12-29)
		m.tsBare = worst || bare > max(RSQCO_Tac.MayBare(tsNow.Size()), 1) ? m.tsBare + 1 : 0;
		if (m.tsBare >= 3) { nTsFlanked++; return "they have come round it"; }
		if (m.tsBlind > 30) return "he sees none of them from there";
		return "";
	}
	private void TsSeek(RSQCO_Marine r, RSQCO_Marine m, PlayerPawn you, String why)
	{
		int now = level.maptime;
		m.tsNext = now + 70;
		Actor on = m.foe != null && r.Hostile(m.foe) ? m.foe : TsNearest(m.pos.xy);
		let g = m.Gun();
		TsShooters(m, tsNow);
		bool ok = on != null && g != null && g.shot != RSQCO_Gun.S_MELEE && TsWanted(r, m);
		if (ok)
		{
			double ideal = m.IdealDist(g);
			// (badly hurt he only wants to be out of their sight, till he is better)
			bool hurt = m.health < 35 && men.Size() > 1 && !r.BnCover();
			int want = RSQCO_Tac.COVERED | RSQCO_Tac.FREE | RSQCO_Tac.NOHURT | (hurt ? RSQCO_Tac.HIDDEN : RSQCO_Tac.SEES);
			ok = TsSpot(m, you.pos, TsReach(r, m), want, on.pos, m.Bursts(g) ? 224.0 : min(ideal * 0.6, 160.0), clamp(ideal * 2.5, 500.0, 1024.0), 48.0, true);
		}
		if (ok) { tsSkBy = m; tsSkWhy = why; }
		else if (m.tsOn) m.TsDrop(why);
	}
	// the search for one of them, spread over tics (tacmind.zs SpotGo). True while there is one under way
	RSQCO_Marine tsSkBy; String tsSkWhy; int tsSkId;
	private bool TsSeekOn(RSQCO_Marine r, PlayerPawn you, bool on)
	{
		let m = tsSkBy;
		if (m == null) return false;
		if (!on || !m.TsFit()) { tsSkBy = null; RSQCO_Tac.StopSpot(); return false; }
		int n; Vector3 spot; int kind; Vector3 stepTo;
		[n, spot, kind, stepTo] = RSQCO_Tac.StepSpot(tsSkId);
		if (n == 0) return true;
		tsSkBy = null;
		if (n == -2) { m.tsNext = min(m.tsNext, level.maptime + 5); return false; }        // (another question came between: he asks again)
		if (n == 1) { tsFAt = spot; tsFKind = kind; tsFStep = stepTo; }
		TsSeekEnd(m, tsSkWhy, n == 1);
		return true;
	}
	private void TsSeekEnd(RSQCO_Marine m, String why, bool ok)
	{
		int now = level.maptime;
		if (ok)
		{
			int walk = RSQCO_Tac.Distance(m, m.pos, tsFAt);
			ok = walk >= 0 && walk < 800;
		}
		if (!ok) { if (m.tsOn) m.TsDrop(why); return; }          // (none about: he stands as he did before there was one, place.zs)
		if (m.tsOn && (tsFAt.xy - m.tsAt.xy).Length() < 32.0) { m.tsSince = now; m.tsBare = 0; m.tsLane = 0; return; }
		double far = (tsFAt.xy - m.pos.xy).Length();
		if (why != "one is on him" && !m.SqMayStep(far)) { m.tsNext = now + 9; return; }      // (another of them is on his way: he shoots)
		m.TsFree();
		if (!m.TsClaim(tsFAt, 140)) { m.TsFree(); if (m.tsOn) m.TsClaim(m.tsAt, 140); m.tsNext = now + 9; return; }
		nTsSpot++;
		m.TsTake(tsFAt, tsFKind, tsFStep, why);
	}
	// how many of the others are behind their cover this moment
	int TsHidden(RSQCO_Marine but)
	{
		int n = 0;
		for (int i = 0; i < men.Size(); i++) if (men[i] != but && (men[i].TsHides() || men[i].isDown)) n++;
		return n;
	}

	// a retreat (Back): by the place he is to fall back to, is there something to stand behind?
	private void TsBackSpot(RSQCO_Marine m, RSQCO_Marine r)
	{
		m.tsBackOn = false; m.tsBackGo = false;
		if (!h.TacReady() || !h.CoverOn() || nFoes == 0) return;
		let on = TsNearest(m.pos.xy);
		if (on == null) return;
		Vector3 p = r.SgPlace(m.sqAlong);
		if (!TsSpot(m, p, 176.0, RSQCO_Tac.COVERED | RSQCO_Tac.FREE | RSQCO_Tac.NOHURT, on.pos, 128.0, 100000.0, 0.0)) return;
		if (!RSQCO_Tac.Straight(m, p, tsFAt)) return;
		m.TsFree();
		if (!m.TsClaim(tsFAt, 350)) return;
		m.tsBackOn = true; m.tsBackAt = tsFAt; m.tsKind = tsFKind;
		nTsBack++;
		Say(String.Format("marine %d falls back to cover, %.0f off the way", m.mate, (tsFAt.xy - p.xy).Length()));
	}

	// ------------------------------------------------------------------------------------------------ 2: by another gate
	// are they in one room, with two ways in or more, and you not in it?
	private bool TsRoom(PlayerPawn you)
	{
		if (!h.TacReady()) return false;
		let on = TsNearest(mid);
		if (on == null) return false;
		int room = RSQCO_Tac.AreaAt(on.pos);
		if (room < 0 || room == RSQCO_Tac.AreaAt(you.pos)) return false;
		int here = 0, n = 0;
		for (int i = 0; i < foes.Size() && i < 32; i++) if (foes[i] != null) { n++; if (RSQCO_Tac.AreaAt(foes[i].pos) == room) here++; }
		if (here * 10 < n * 7) return false;
		Vector3 c; int gates;
		[c, gates] = RSQCO_Tac.AreaInfo(room);
		return gates >= 2;
	}
	private bool TsFlankAsk(RSQCO_Marine m, PlayerPawn you, bool first)
	{
		if (m == null || !h.TacReady() || (m.mwWhy != 0 && m.mwWhy != RSQCO_Marine.MW_COVER)) return false;
		let on = TsNearest(mid);
		if (on == null) return false;
		TsTicketOff();
		m.MwKeys();
		int t = RSQCO_Tac.AskFlank(m, on.pos, you.pos, TS_TEAM, RSQCO_Marine.MW_CLIMB, RSQCO_Chart.CH_GAP);
		if (t < 0) return false;
		tsTk = t + 1; tsTic = level.maptime; tsFirst = first; tsFlankTried = true;
		if (job == 0) jobSide = lastOut != null ? -sideOut : 0;
		job = 4; jobMan = m; jobFor = null;
		return true;
	}
	// (Work) an answer to either: a gate of their room (4), or another of a door's room (5)
	private void TsWork(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime, t = tsTk - 1;
		let m = jobMan;
		bool door = job == 5;
		bool fit = m != null && t >= 0 && h.TacReady() && (door ? (doorOn && m.sqRole == RSQCO_Marine.SQ_DOOR) : (roundOn && m.SqFree()));
		int st = RSQCO_Tac.NOWAY;
		if (fit) st = RSQCO_Tac.FlankState(t);
		if (st == RSQCO_Tac.WORKING && now < tsTic + 175) return;
		job = 0;
		int way = -1, gate = -1; Vector3 p;
		if (st == RSQCO_Tac.FOUND) [way, gate, p] = RSQCO_Tac.FlankInfo(t);
		double len = way >= 0 ? RSQCO_Tac.WayLength(way) : 0.0;
		bool ok = way >= 0 && len <= (door ? TS_GATE_FAR : TS_ROUND_MOST) && (door || gate != tsGate) && m.MwTake(way, RSQCO_Marine.MW_ROUND, p);
		TsTicketOff();
		if (door)
		{
			if (!ok) { if (fit) Say("no other gate of that room is near"); return; }
			m.SqTake(RSQCO_Marine.SQ_GATE, null, p.xy, Yaw(tsDoorMid.xy - p.xy));
			m.tsLook = tsDoorMid;
			m.TsClaim(p, SQ_DOOR_FOR);
			nTsGate++;
			Say(String.Format("marine %d takes another gate of it, %d, %.0f on foot", m.mate, gate, len));
			return;
		}
		if (ok)
		{
			tsGate = gate; tsByGate = true;
			TsGoes(m, p);
			m.TsClaim(p, 700);
			Say(String.Format("marine %d goes in by another gate, %d: %.0f on foot, %d of them", m.mate, gate, len, nFoes));
			return;
		}
		if (!fit) return;                                       // (GoRound sees to it: nobody has gone)
		if (lastOut != null) { roundWant = 0; return; }         // (one is on his way: that will do)
		if (tsFirst && field != null && Send(m, RSQCO_Marine.SQ_GO, jobSide)) return;
		if (TsSpotRound(m, you)) return;
		TsNowhere();
	}
	private void TsNowhere()
	{
		Say("nowhere to go round to, by the level either");
		job = 0; roundWant = 0;
		if (lastOut == null) { roundOn = false; roundNext = level.maptime + 175; }
	}
	private void TsGoes(RSQCO_Marine m, Vector3 p)
	{
		m.SqTake(RSQCO_Marine.SQ_GO, null, p.xy, Yaw(mid - p.xy));
		Vector2 you = m.leader.pos.xy;
		sideOut = Actor.DeltaAngle(Yaw(you - mid), Yaw(p.xy - mid)) > 0 ? 1 : -1;
		nRound++; nTsFlank++;
		m.nMwRound++;
		lastOut = m;
		Vector3 to = m.mwX.Size() > 0 ? m.MwAt(min(1, m.mwX.Size() - 1)) : p;
		Sign(m, Yaw(to.xy - m.pos.xy));
		job = 0; roundWant--;
	}
	// (RoundFar) nothing on the floor by you. True: something is under way
	private bool TsRoundFar(PlayerPawn you)
	{
		if (!tsFlankTried && TsFlankAsk(jobMan, you, false)) return true;
		return TsSpotRound(jobMan, you);
	}
	// a place at their side that sees them, wherever the way to it goes: 55 to 130 degrees round, as squad.zs Weigh has it
	private bool TsSpotRound(RSQCO_Marine m, PlayerPawn you)
	{
		let on = TsNearest(mid);
		if (m == null || on == null || !h.TacReady() || !m.SqFree() || (m.mwWhy != 0 && m.mwWhy != RSQCO_Marine.MW_COVER)) return false;
		RSQCO_Tac.SpotAngle(Yaw(you.pos.xy - on.pos.xy), 55.0, 130.0, jobSide);
		if (!TsSpot(m, on.pos, 480.0, RSQCO_Tac.SEES | RSQCO_Tac.FREE | RSQCO_Tac.NOHURT, on.pos, 144.0, 480.0, 144.0)) return false;
		Vector3 p = tsFAt;
		m.TsDrop("he goes round");
		if (!m.MwAsk(p, RSQCO_Marine.MW_ROUND)) return false;
		TsGoes(m, p);
		m.TsClaim(p, 700);
		Say(String.Format("marine %d looks for a way round by the level, %.0f degrees round", m.mate, Apart(p.xy, you.pos.xy)));
		return true;
	}
	// (squad.zs SqQuiet) is a man who is there still to wait?
	bool TsHold() { return roundOn && tsByGate && !tsOpened; }
	// all who went are there: a nod, and they open up
	private void TsOpenUp()
	{
		if (!TsHold()) return;
		int now = level.maptime, going = 0, there = 0, since = now;
		RSQCO_Marine by = null, stays = null;
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (m.sqRole == RSQCO_Marine.SQ_GO) going++;
			else if (m.sqRole == RSQCO_Marine.SQ_SIDE) { there++; since = min(since, m.sqTic); if (by == null) by = m; }
			else if (m.sqRole == 0 && !m.isDown && stays == null) stays = m;
		}
		if (there == 0) return;
		if ((going > 0 || roundWant > 0 || job == 4) && now < since + TS_WAIT) return;
		tsOpened = true; nTsOpen++;
		if (stays != null) by = stays;
		if (by.body != null) by.SgNod();
		for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_SIDE || men[i] == stays) men[i].nextShot = max(now + 8, men[i].loadUntil);
		Say(String.Format("%d there, a nod: they open up together", there));
	}

	// ------------------------------------------------------------------------------------------------ 3: a door, and the room's others
	private void TsDoorGate(PlayerPawn you)
	{
		if (!h.TacReady() || men.Size() < 3 || job != 0) return;
		let m = men[2];
		if (m.sqRole != RSQCO_Marine.SQ_DOOR) return;
		int mine = RSQCO_Tac.AreaAt(you.pos), room = -1;
		for (double far = 48.0; far <= 144.0 && room < 0; far += 32.0)
		{
			Vector2 q = doorP - doorN * far;
			int a = RSQCO_Tac.AreaAt((q, RSQCO_Marine.FloorAt(q)));
			if (a >= 0 && a != mine) room = a;
		}
		if (room < 0) return;
		Vector3 c; int gates;
		[c, gates] = RSQCO_Tac.AreaInfo(room);
		if (gates < 3) return;
		TsTicketOff();
		m.MwKeys();
		int t = RSQCO_Tac.AskFlank(m, c, you.pos, TS_TEAM, RSQCO_Marine.MW_CLIMB, RSQCO_Chart.CH_GAP);
		if (t < 0) return;
		tsTk = t + 1; tsTic = level.maptime; tsDoorMid = c;
		job = 5; jobMan = m; jobFor = null;
		Say(String.Format("the room behind it has %d ways in", gates));
	}

	// ------------------------------------------------------------------------------------------------ 4: it is lost
	void TsWatchOver(String why)
	{
		tsWatchOn = false;
		for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_WATCH) men[i].SqLeave(why, false);
		Say("watching the ways out is over: " .. why);
	}
	private void TsWatch(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime;
		if (tsWatchOn)
		{
			if (Fighting()) { TsWatchOver("there it is"); return; }
			if (lostWho == null || !r.Hostile(lostWho)) { TsWatchOver("it is dead"); return; }
			if (now > tsWatchTic + TS_WATCH_FOR) { TsWatchOver("long enough"); return; }
			if ((you.pos.xy - tsWatchYou).Length() > 256.0) { TsWatchOver("you have gone on"); return; }
			if (r.youDown || r.RetreatOn()) { TsWatchOver("you need them"); return; }
			if (tsWatchMan < men.Size()) { TsWatchOne(men[tsWatchMan], you); tsWatchMan++; return; }      // (one of them a tic)
			int n = 0;
			for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_WATCH) n++;
			if (n == 0) TsWatchOver("nobody is on it");
			return;
		}
		if (fightTic == 0 || fightTic == tsWatchWas || Fighting() || now > fightTic + 105 || !h.TacReady()) return;
		if (roundOn || holdOn || doorOn || job != 0 || r.youDown || r.sgRet != 0 || lately > 250.0) return;
		if (lostWho == null || lostWho.target == null || !r.Hostile(lostWho)) return;
		tsWatchWas = fightTic;                                  // (once for each time it is lost)
		int room = RSQCO_Tac.AreaAt(lostAt);
		if (room < 0) return;
		Vector3 c; int gates;
		[c, gates] = RSQCO_Tac.AreaInfo(room);
		tsGates.Clear(); tsTaken.Clear();
		for (int i = 0; i < gates && i < 24; i++) { int g = RSQCO_Tac.AreaGate(room, i); if (g >= 0) { tsGates.Push(g); tsTaken.Push(0); } }
		if (tsGates.Size() == 0) return;
		tsWatchOn = true; tsWatchTic = now; tsWatchYou = you.pos.xy; tsWatchMan = 0; tsWatchArea = room;
		Say(String.Format("a %s is lost: the room it was in has %d ways out", lostWho.GetClassName(), tsGates.Size()));
	}
	private void TsWatchOne(RSQCO_Marine m, PlayerPawn you)
	{
		if (m == null || m.MxMayCheck() || !m.SqFree() || (m.mwWhy != 0 && m.mwWhy != RSQCO_Marine.MW_COVER) || m.Distance2D(you) > 640.0) return;
		int best = -1; double least = 100000.0;
		Vector3 bestAt; bool bestSees = false;
		for (int i = 0; i < tsGates.Size(); i++)
		{
			if (tsTaken[i] != 0) continue;
			Vector3 p = RSQCO_Tac.GatePos(tsGates[i]);
			// the way it would have taken (near where it was), and one he need not run to
			bool sees = RSQCO_Tac.Clear(m.pos + (0, 0, 41.0), p + (0, 0, 32.0));
			double w = (p.xy - lostAt.xy).Length() * 0.6 + (p.xy - m.pos.xy).Length() * 0.4 + (sees ? 0.0 : 300.0);
			if (w < least) { least = w; best = i; bestAt = p; bestSees = sees; }
		}
		if (best < 0) return;
		tsTaken[best] = 1;
		Vector3 spot = m.pos;
		if (!bestSees || (bestAt.xy - m.pos.xy).Length() > 900.0)
		{
			if (TsSpot(m, you.pos, 384.0, RSQCO_Tac.SEES | RSQCO_Tac.FREE | RSQCO_Tac.NOHURT, bestAt, 96.0, 1000.0, 48.0)) spot = tsFAt;
		}
		m.SqTake(RSQCO_Marine.SQ_WATCH, null, spot.xy, Yaw(bestAt.xy - m.pos.xy));
		m.tsLook = bestAt; m.tsLookGate = tsGates[best];
		m.TsClaim(spot, TS_WATCH_FOR);
		if (!RSQCO_Tac.Straight(m, m.pos, spot) && !m.MwAsk(spot, RSQCO_Marine.MW_ROUND)) { m.sqTo = m.pos.xy; }      // (then from where he is)
		nTsWatch++;
		Say(String.Format("marine %d has the way out at %.0f %.0f", m.mate, bestAt.x, bestAt.y));
	}
}

// ---- what each man does with his part of it
extend class RSQCO_Marine
{
	const TS_DUCK = 28.0;           // his height behind something low: Doom's own crouching player is half of 56

	bool tsOn, tsThere;             // he has a spot; he is at it
	Vector3 tsAt, tsPeek;           // the spot; where he steps to, to shoot
	int tsKind;                     // what cover it is (TacMap's ECover)
	bool tsHide; int tsTurn;        // behind it just now; until when so
	int tsSince, tsNext, tsBare, tsLane;
	int tsBlind;                    // tics he has stood out of it, able to shoot, and seen none of them
	bool tsMine;                    // he has claimed something
	bool tsLow; int tsLowTic; double tsTall;      // his box is a ducking man's; when he last said so
	bool tsBackOn, tsBackGo; Vector3 tsBackAt;      // a retreat: cover beside the way, and he has left the way for it
	bool tsSideOn, tsSideDone;
	Vector3 tsLook; int tsLookGate; // what he covers, at a gate or a way out
	int nTsHide, nTsLoadHid, nTsLoadBare;

	bool TsClaim(Vector3 p, int tics) { tsMine = true; return RSQCO_Tac.Claim(self, p, tics, RSQCO_Squad.TS_TEAM); }
	void TsFree()
	{
		if (!tsMine) return;
		tsMine = false;
		RSQCO_Tac.Release(self, RSQCO_Squad.TS_TEAM);
	}
	// (marine.zs DamageMobj) he has been hit
	void TsHurt(int damage) { if (hand != null && hand.TacReady()) RSQCO_Tac.Hurt(RSQCO_Squad.TS_TEAM, pos, clamp(damage * 8, 40, 600)); }

	// may he have a spot, or keep it?
	bool TsFit()
	{
		if (sqRole != 0 || !SqFit() || (mate == 0 && sgRet != 0) || (mwWhy != 0 && mwWhy != MW_COVER)) return false;
		// (a dodge, a knock: for that he does not give up his spot, he goes back to it)
		if (!OnFloor() && mwWhy != MW_COVER && !(tsOn && pos.z - floorz < 48.0)) return false;
		if (CurSector != null && CurSector.floordata != null && !tsOn) return false;
		return Distance2D(leader) < Leash() + 160.0;
	}
	void TsTake(Vector3 spot, int kind, Vector3 stepTo, String why)
	{
		if (mwWhy == MW_COVER) MwDrop();
		TsUp();
		tsOn = true; tsThere = false; tsAt = spot; tsPeek = stepTo; tsKind = kind;
		tsSince = level.maptime; tsBare = 0; tsLane = 0; tsHide = false; tsTurn = level.maptime; tsBlind = 0;
		sqOn = null; sqWay.Clear(); sqTo = spot.xy; sqI = 0; sqStuck = 0; sqTic = level.maptime;
		// (place.zs's own words for it: the others see his place, and that he is on his way. mates.zs MatePlace, squad.zs MayStep)
		wsSpot = spot.xy; wsHas = true; wsThere = false; wsBent = false; wsStage = 0; wsDoor = false; wsEase = false;
		Say(String.Format("COVER kind %d at %.0f %.0f, %.0f off%s%s", kind, spot.x, spot.y, (spot.xy - pos.xy).Length(), why != "" ? ": " : "", why));
		if (!RSQCO_Tac.Straight(self, pos, spot) && !MwAsk(spot, MW_COVER)) { TsDrop("no way to it"); tsNext = level.maptime + 70; }
	}
	void TsDrop(String why)
	{
		if (!tsOn) return;
		tsOn = false; tsThere = false; tsHide = false;
		TsUp();
		if (mwWhy == MW_COVER) MwDrop();
		TsFree();
		wsHas = false; wsStage = 0;
		tsNext = max(tsNext, level.maptime + 18);
		if (leader != null && hand != null && !isDown) HallTrail();
		Say("COVER he leaves it: " .. why);
	}
	// has he somewhere to step out to?
	private bool TsSteps() { double f = (tsPeek.xy - tsAt.xy).Length(); return f > 4.0 && f < 160.0 && abs(tsPeek.z - tsAt.z) <= MaxStepHeight; }
	bool TsHides() { return tsOn && tsThere && tsHide; }

	// he ducks: his box as well, or they would hit the air where his head was. Said every tic he does
	private void TsLowNow()
	{
		tsLowTic = level.maptime;
		if (!tsLow) { tsLow = true; tsTall = height; A_SetSize(-1, TS_DUCK); }
	}
	// (marine.zs Think, first thing) ...and not said: he is as tall as he was
	void TsRise()
	{
		if (tsLow && level.maptime > tsLowTic + 1) TsUp();
	}
	// at once. (Whatever the engine is asked for him, it is asked for the size he is: a way for a ducking man is none)
	void TsUp()
	{
		if (!tsLow) return;
		tsLow = false;
		A_SetSize(-1, tsTall);
	}

	// behind it, or out of it?
	private void TsPosture(RSQCO_Squad p)
	{
		int now = level.maptime;
		bool load = now < loadUntil;
		if (!TsSteps() && (tsKind & RSQCO_Tac.LOW) == 0) { tsHide = false; return; }
		if (load)
		{
			if (!tsHide) { tsHide = true; nTsLoadHid++; }
			tsTurn = now + 4;                                   // (the magazine is in: up)
			return;
		}
		// you need him, another is on his way, or half of them are behind something: he shoots
		bool many = p.Moving(self) || p.TsHidden(self) * 2 >= p.men.Size();
		bool needed = many || BnCover() || foe == null;
		// BETWEEN TWO SHOTS OF A SLOW GUN HE IS BEHIND IT: he can not shoot now, and by the time he can he is out again. It costs no shot
		int gapTo = nextShot - now, step = (tsKind & RSQCO_Tac.LOW) != 0 ? 5 : 4 + int((tsPeek.xy - tsAt.xy).Length() / FM_SPEED);
		if (!many && gapTo >= step * 2 + 4) { if (!tsHide) { tsHide = true; nTsHide++; } tsTurn = nextShot - step; return; }
		if (tsHide) { if (now >= tsTurn) { tsHide = false; tsTurn = now + random[RSQCO_Move](50, 90); } return; }
		if (needed) return;
		if (hurtTic >= now - 1 && tsTurn > now && now > tsSince + 18) tsTurn = now;      // (hit: down at once)
		if (now < tsTurn) return;
		tsHide = true; nTsHide++;
		tsTurn = now + (health < 45 ? random[RSQCO_Move](28, 44) : random[RSQCO_Move](14, 26));
	}

	// (marine.zs Think, after his part of the plan) true: his spot moved him this tic
	bool TsMove()
	{
		let p = SqPlan();
		if (!tsOn || p == null || sqRole != 0 || (!OnFloor() && mwWhy != MW_COVER)) return false;
		int now = level.maptime;
		sqFast = 0;
		// (a short way he goes with his gun on it, and shoots: at a run he looks where he runs)
		double pace = foe != null && foeSeen >= now - 2 && (tsAt.xy - pos.xy).Length() < 176.0 ? FM_SPEED + 1.0 : SQ_PACE;
		if (!tsThere)
		{
			if (mwWhy == MW_COVER)
			{
				int r = MwStep(pace);
				if (r == MW_NONE) { TsDrop("no way to it"); tsNext = now + 70; return false; }
				sqFast = vel.xy.Length();
				if (sqFast > 0.1) sqDir = vel.xy / sqFast;
				if (r == MW_THERE) { MwDrop(); tsThere = true; }
			}
			else if (!SqWalk(pace)) tsThere = true;
			else if (sqStuck > 30) { TsDrop("something is in his way"); tsNext = now + 35; return false; }
			if (tsThere) { wsThere = true; tsTurn = now + random[RSQCO_Move](50, 90); sqStuck = 0; }
		}
		if (tsThere)
		{
			TsPosture(p);
			if (foe != null && foeSeen >= now - 2) tsBlind = 0; else if (!tsHide && now >= loadUntil) tsBlind++;
			Vector2 to = !tsHide && TsSteps() ? tsPeek.xy : tsAt.xy;
			Vector2 d = to - pos.xy;
			double left = d.Length();
			if (left > 200.0) { tsThere = false; wsThere = false; sqTic = now; sqStuck = 0; }      // (thrown off it, a dodge: back to it)
			else if (left > 6.0)
			{
				sqDir = d / left; sqFast = min(FM_SPEED + 1.0, left);
				if ((pos.xy - lastPos.xy).Length() < 0.7) sqStuck++; else if (sqStuck > 0) sqStuck--;
				if (sqStuck > 24) { TsDrop("he can not step out"); tsNext = now + 35; return false; }
			}
			if (tsHide && (tsKind & RSQCO_Tac.LOW) != 0 && left < 14.0) TsLowNow();
		}
		// you stand in his line of fire (marine.zs Fight): he has to have another
		if (flankTic == now) tsLane += 2; else if (tsLane > 0 && (now & 3) == 0) tsLane--;
		bool going = sqFast > 1.0, runs = sqFast > FM_SPEED + 1.5;
		vel.xy = (0, 0);
		if (going) vel.xy = sqDir * sqFast;
		wantYaw = runs ? atan2(sqDir.y, sqDir.x) : foe != null ? aimYaw : SqYawTo(p.mid);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = foe != null ? foeAt + (0, 0, 32.0) : pos + (cos(wantYaw) * 256.0, sin(wantYaw) * 256.0, 38.0);
		wantGesture = going ? 1 : tsLowTic == now ? 5 : 0;
		if (ackTics > 0) ackTics--;
		SqDone(going);
		return true;
	}

	// ------------------------------------------------------------------------------------------------ (squad.zs SqMove) his other parts
	// a door's other gate, or a way out to watch. False: it is off
	private bool TsPart()
	{
		sqFast = 0;
		if (!sqThere)
		{
			if (mwWhy == MW_ROUND)
			{
				int r = MwStep(SQ_PACE);
				if (r == MW_NONE) { SqLeave("he can not get to it", false); return false; }
				sqFast = vel.xy.Length();
				if (sqFast > 0.1) sqDir = vel.xy / sqFast;
				if (r == MW_THERE) { MwDrop(); sqTo = pos.xy; sqThere = true; }
			}
			else if (!SqWalk(SQ_PACE)) sqThere = true;
			else if (sqStuck > 30) { SqLeave("something is in his way", false); return false; }
			if (sqThere) { sqFast = 0; Say(String.Format("SQUAD he covers %.0f %.0f", tsLook.x, tsLook.y)); }
		}
		sqFace = SqYawTo(tsLook.xy);
		return true;
	}
	// he is in by their other gate: if he sees none of them from it, a step or two to where he does. True: he is on it
	private bool TsSide()
	{
		let p = SqPlan();
		if (p == null || !p.tsByGate || hand == null || !hand.TacReady()) return false;
		if (!tsSideDone)
		{
			tsSideDone = true;
			if (foe == null || foeSeen < level.maptime - 9)
			{
				Actor on = null; double least = 100000.0;
				for (int i = 0; i < p.foes.Size(); i++) if (p.foes[i] != null) { double f = Distance2D(p.foes[i]); if (f < least) { least = f; on = p.foes[i]; } }
				if (on != null && p.TsSpot(self, pos, 320.0, RSQCO_Tac.SEES | RSQCO_Tac.FREE | RSQCO_Tac.NOHURT, on.pos, 96.0, 900.0, 0.0) && RSQCO_Tac.Straight(self, pos, p.tsFAt))
				{
					Vector3 q = p.tsFAt;
					sqTo = q.xy; sqStuck = 0; tsSideOn = true;
				}
			}
		}
		if (!tsSideOn) return false;
		if (sqStuck > 20 || !SqWalk(FM_SPEED)) { tsSideOn = false; sqTo = pos.xy; return false; }
		return true;
	}
	// a retreat: along the way, and at the end of his bit of it to the cover beside it. False: he is there
	private bool TsBackWalk(RSQCO_Marine r)
	{
		if (!tsBackGo && SqBackWalk(r)) return true;
		if (!tsBackOn) return false;
		tsBackGo = true;
		Vector2 d = tsBackAt.xy - pos.xy;
		double left = d.Length();
		if (left < 12.0) return false;
		sqDir = d / left; sqFast = min(12.0, left);
		return true;
	}
	// ...and there, behind it: he stands to shoot and ducks to load. False: he has none
	private bool TsRear()
	{
		if (!tsBackOn || (tsBackAt.xy - pos.xy).Length() > 40.0) return false;
		if ((tsKind & RSQCO_Tac.LOW) != 0 && level.maptime < loadUntil) TsLowNow();
		return true;
	}
}
