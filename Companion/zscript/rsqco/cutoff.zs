// RSQ Companion: HE CUTS YOU OFF. In a hunt he no longer only comes down your trail: he goes round and meets you from ahead or from the side.
// The owner, 2026-12-25 12:25: "Let Rip cut you off". Setting: Cuts You Off (rsqco_n_cutoff, percent; 0 never). Run 2026-12-25 (play4, notes/TO_TEST.md).
//
// HE STILL DOES NOT KNOW WHERE YOU ARE. He goes by what the hunt gives him anyway (rival.zs): the hint, a noise, or where he last saw you, and the way your
// trail led there. That is a PLACE and a HEADING, some seconds old. He is wrong whenever you have turned off since.
//   1 THINKS     the floor about that place is felt out (squad.zs RSQCO_Field, two helpings a tic). He goes on down your trail meanwhile; near it he stands and listens.
//   2 CHOOSES    a spot CU_LO to CU_HI from it, ahead or to a side, out of its sight if there is one. The way he would have come costs more, straight at it too.
//                If more than CU_SAME of the way is your trail after all, there is no other way round: he comes as he always did.
// FROM FURTHER OFF THAN CU_FAR he asks his own map of the level for a way to such a spot (mapway.zs MwCutAsk): steps 6, thinking, and 7, going. Then 4 and 5 as below.
//   3 GOES ROUND  4 WAITS there, 2 to 6 seconds, looking the way you should come  5 COMES IN to the place from there, and on down your trail as before.
// SINCE RS ENGINE (12-28) the engine knows the level, and is asked first (step 8): is there another gate into the room that place is in than the one your trail
// came in by? IT IS GIVEN THE PLACE AND THE HEADING HE HAS BEEN GIVEN, NEVER WHERE YOU ARE. If there is: 9 round to it, 10 waiting there, 11 in to the place. If
// there is none, or it is not to be asked (tacsquad.zs TacOn): the floor and his own map, as below.
// Seeing you at any time ends it (the fight). A noise near the place does not: he keeps to it, and looks that way. One further off does.
// The knock in your controller when he is near and unseen (hunt.zs) is as it was. Shut doors are walls to him here: he goes round where it is open.
// ALL NUMBERS ARE THIS LANE'S OWN, none tried.

extend class RSQCO_Marine
{
	const RVS_CUT = 8;              // (rival.zs has 0 to 7)
	const CU_FAR = 880.0;           // he is this near the place before a way is looked for: further is off the felt floor
	const CU_NEAR = 240.0;          // nearer than this he is as good as there
	const CU_HARK = 480.0;          // he stands and listens from here on, while the floor is still being felt
	const CU_LO = 200.0;
	const CU_HI = 560.0;
	const CU_LONG = 100;            // squares of 24 at most
	const CU_SAME = 0.6;
	const CU_EVERY = 350;           // tics from one throw of the dice to the next
	const CU_NOISE = 480.0;
	const CU_MOST = 5000.0;         // by his map, no longer than this

	int CU_ODDS;                    // (a setting: tune.zs)
	transient RSQCO_Field cuOn;
	const CU_CAME = 14;             // crumbs back from the place, 24 units each: the side you came to it from
	transient int cuTk;             // the engine's ticket and one more, 0 none
	int nCutGate;
	int cuStep;                     // 0 nothing; 1 the floor; 2 the search; 3 going round; 4 waiting there; 5 coming in
	int cuTic, cuNext, cuUntil;
	bool cuRound;                   // the way round has been asked for too
	Vector3 cuAt; Vector2 cuHead;   // the place, and the way you were going there
	bool cuReady;                   // the way in is found
	int nCut, nCutThere, nCutNone;

	// (rival.zs) he has a new place to go to: a hint, a noise, where he lost you
	void CuWant()
	{
		int now = level.maptime;
		if (cuStep >= 3) return;
		int i = rvTo - hand.tbase;
		if (CU_ODDS <= 0 || HallHolds() || svOn || i < 0 || i >= hand.tx.Size() || hand.tk[i] != RSQCO_Handler.CR_WALK || (rvToP.xy - pos.xy).Length() < CU_NEAR) { cuStep = 0; return; }
		if (cuStep > 0 && (cuOn != null || cuStep == 8) && (rvToP.xy - cuAt.xy).Length() < 192.0 && abs(rvToP.z - cuAt.z) < 24.0) return;      // (much the same place: he goes on with it)
		CuTicketOff();
		cuStep = 0;
		if (now < cuNext) return;
		cuNext = now + CU_EVERY;
		if (random[RSQCO_Move](1, 100) > CU_ODDS) return;
		// the way you were going: on from there, or the way you came to it when it is the last of your trail
		int a = i, b = min(i + 6, hand.tx.Size() - 1);
		if (b - a < 3) { b = i; a = max(i - 6, 0); }
		Vector2 h = (hand.tx[b] - hand.tx[a], hand.ty[b] - hand.ty[a]);
		if (h.Length() < 24.0 || h.Length() > 400.0) return;
		cuHead = h.Unit();
		cuAt = rvToP;
		if (CuGateAsk(i)) { cuOn = null; cuStep = 8; cuTic = now; return; }
		CuFloor();
	}
	// nothing of the engine's: the floor about the place, or his own map from far off
	private void CuFloor()
	{
		cuOn = RSQCO_Field.Begin(cuAt.xy, cuAt.z);
		cuStep = 1; cuTic = level.maptime;
		if ((cuAt.xy - pos.xy).Length() > CU_FAR && MwCutAsk(cuAt, cuHead)) cuStep = 6;
	}

	// ---- 8: by another gate of the room that place is in. i: the crumb of your trail it is
	private void CuTicketOff() { if (cuTk > 0) RSQCO_Tac.DropFlank(cuTk - 1); cuTk = 0; }
	private bool CuGateAsk(int i)
	{
		if (!MwTac(MW_CUT) || mwWhy != 0) return false;
		// the side you came to it from: that one he does not want. By your trail as it was there, or against the way you were going
		int k = max(i - CU_CAME, 0);
		Vector3 front = (hand.tx[k], hand.ty[k], hand.tz[k]);
		if ((front.xy - cuAt.xy).Length() < 96.0 || abs(front.z - cuAt.z) > 128.0) front = (cuAt.xy - cuHead * 256.0, cuAt.z);
		MwKeys();
		CuTicketOff();
		int t = RSQCO_Tac.AskFlank(self, cuAt, front, 0, MW_CLIMB, RSQCO_Chart.CH_GAP);
		if (t < 0) t = RSQCO_Tac.AskRound(self, cuAt, cuHead, MW_CLIMB);      // (no other gate, or it is all one great room: tacmind.zs)
		if (t < 0) return false;
		cuTk = t + 1; cuRound = false;
		return true;
	}
	// He goes on as before meanwhile
	private void CuGatePlan()
	{
		int now = level.maptime;
		int st = cuTk > 0 ? RSQCO_Tac.FlankState(cuTk - 1) : RSQCO_Tac.NOTICKET;      // (a game loaded: it kept none)
		if (st == RSQCO_Tac.WORKING && now < cuTic + 175) return;
		// (the engine says only now that there is no other gate he can get to; the script says so when it is asked)
		if (st == RSQCO_Tac.NOWAY && !cuRound && RSQCO_Tac.ByEngine())
		{
			cuRound = true;
			CuTicketOff();
			int t = RSQCO_Tac.AskRound(self, cuAt, cuHead, MW_CLIMB);
			if (t >= 0) { cuTk = t + 1; cuTic = now; return; }
		}
		int way = -1, gate = -1; Vector3 p;
		if (st == RSQCO_Tac.FOUND) [way, gate, p] = RSQCO_Tac.FlankInfo(cuTk - 1);
		bool ok = way >= 0 && mwWhy == 0 && RSQCO_Tac.WayLength(way) <= CU_MOST && MwTake(way, MW_CUT, p);
		CuTicketOff();
		double same = ok ? MwSame() : 1.0;
		if (!ok || same > CU_SAME)
		{
			if (ok) MwDrop();
			nCutNone++;
			Say(String.Format("HUNT no other gate for him, %.0f%% of it your trail: he looks on the floor", same * 100.0));
			CuFloor();
			return;
		}
		cuStep = 9; cuTic = now;
		RvBe(RVS_CUT);
		nCut++; nCutGate++; nMwCut++;
		Vector2 d = p.xy - cuAt.xy;
		Say(String.Format("HUNT he cuts you off by another gate, %d: %.0f long, %.0f from the place and %.0f degrees off your way", gate, mwLen, d.Length(), abs(DeltaAngle(atan2(cuHead.y, cuHead.x), atan2(d.y, d.x)))));
	}
	// ---- 9 round to it, 10 there, 11 in from there. True always
	private bool CuGateGo()
	{
		int now = level.maptime;
		if (cuStep == 10)
		{
			// (the way in is asked for as he gets there, so that he has it when he wants it)
			int w = MwPoll();
			if (mwWhy != MW_CUT || w == MW_NONE) { CuBack("no way in"); return true; }
			if (now < cuUntil || w == MW_THINK)
			{
				if (now > cuUntil + 210) { CuBack("no way in"); return true; }
				double to = now < rvWarnTic + RV_WARY && rvWarnTic > cuTic ? AngleTo2(rvNoise) : AngleTo2(cuAt);
				int turn = ((now - cuTic) / (RV_STEP * 2)) % 4;
				return RvStandOr(to, to + (turn == 1 ? 40.0 : turn == 3 ? -40.0 : 0.0));
			}
			cuStep = 11; cuTic = now;
			Say("HUNT he comes in from there");
		}
		Dodge();
		if (dashTic == now || GetClear()) return true;
		int r = MwStep((cuAt.xy - pos.xy).Length() > RV_NEAR ? 11.0 : HU_PACE);
		if (r == MW_THERE)
		{
			if (cuStep == 9)
			{
				nCutThere++;
				MwDrop();
				if (!MwAsk(cuAt, MW_CUT)) { CuBack("no way in"); return true; }
				cuStep = 10; cuTic = now; cuUntil = now + random[RSQCO_Move](70, 210);
				Say(String.Format("HUNT he is there, %.0f from the place, and waits %d tics", (cuAt.xy - pos.xy).Length(), cuUntil - now));
				double to = AngleTo2(cuAt);
				return RvStandOr(to, to);
			}
			// at the place itself, and nothing: on along your trail
			CuClear();
			at = RvCrumb(cuAt);
			RvLookAbout(RvOnward(), true);
			vel.xy = (0, 0);
			return true;
		}
		if (r == MW_NONE || now > cuTic + 1400) { CuBack("something is in his way"); return true; }
		if (r == MW_THINK) vel.xy = (0, 0);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = RvLook();
		wantGesture = vel.xy.Length() > 1.0 ? 1 : 0;
		if (ackTics > 0) ackTics--;
		SqDone(vel.xy.Length() > 1.0);
		return true;
	}

	// ---- 6: is there a way by his map that is not your trail? He goes on as before meanwhile
	private void CuFarPlan()
	{
		int now = level.maptime;
		if (cuOn == null || hand.squad == null || now > cuTic + 350) { CuClear(); return; }
		let f = hand.squad.Feels(leader);
		if (f != null && !cuOn.done) cuOn.Feel(f);
		int r = MwPoll();
		if (r == MW_THINK) return;
		double same = r == MW_GOES ? MwSame() : 1.0;
		if (r != MW_GOES || same > CU_SAME || mwLen > CU_MOST)
		{
			nCutNone++;
			Say(String.Format("HUNT no other way by the map: %.0f long, %.0f%% of it your trail", mwLen, same * 100.0));
			MwDrop();
			cuStep = 1; cuTic = now;                            // (nearer to, he may still look on the floor)
			return;
		}
		cuStep = 7; cuTic = now;
		RvBe(RVS_CUT);
		nCut++; nMwCut++;
		Say(String.Format("HUNT he cuts you off by the map: %.0f long, %.0f%% of it your trail, to %.0f from the place", mwLen, same * 100.0, (mwTo.xy - cuAt.xy).Length()));
	}
	// ---- 7: he goes it. True always
	private bool CuFarGo()
	{
		int now = level.maptime;
		let f = hand.squad != null ? hand.squad.Feels(leader) : null;
		if (f != null && !cuOn.done) cuOn.Feel(f);
		Dodge();
		if (dashTic == now || GetClear()) return true;
		int r = MwStep((cuAt.xy - pos.xy).Length() > RV_NEAR ? 11.0 : HU_PACE);
		if (r == MW_THERE)
		{
			double to = AngleTo2(cuAt);
			if (cuOn.done) CuWait();
			return cuStep == 4 ? RvStandOr(to, to) : cuStep == 7 ? RvStandOr(to, to) : true;
		}
		if (r != MW_GOES || now > cuTic + 1400) { CuBack("his map was wrong"); return true; }
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = RvLook();
		wantGesture = 1;
		if (ackTics > 0) ackTics--;
		SqDone(vel.xy.Length() > 1.0);
		return true;
	}
	// he is there: he looks for the way in, and waits
	private void CuWait()
	{
		nCutThere++;
		Array<Actor> nobody;
		cuReady = false;
		if (!cuOn.Ask(pos.xy, cuAt.xy, cuAt.xy, false, nobody)) { CuBack("no way in"); return; }
		if (mwWhy == MW_CUT) MwDrop();
		sqOn = cuOn;
		cuStep = 4; cuTic = level.maptime; cuUntil = level.maptime + random[RSQCO_Move](70, 210);
		Say(String.Format("HUNT he is there, %.0f from the place, and waits %d tics", (cuAt.xy - pos.xy).Length(), cuUntil - level.maptime));
	}

	// ---- 1 and 2, while he goes on as before. True: he stands and listens this tic
	private bool CuPlan()
	{
		int now = level.maptime;
		if (cuStep == 6) { CuFarPlan(); return false; }
		if (cuStep == 8) { CuGatePlan(); return false; }
		if (cuStep != 1 && cuStep != 2) return false;
		if (cuOn == null || hand.squad == null || now > cuTic + 700) { cuStep = 0; cuOn = null; return false; }
		double gap = (cuAt.xy - pos.xy).Length();
		if (gap < CU_NEAR) { cuStep = 0; cuOn = null; return false; }
		if (cuStep == 1)
		{
			let f = hand.squad.Feels(leader);
			if (f == null) return false;
			for (int k = 0; k < 2 && !cuOn.done; k++) cuOn.Feel(f);
			if (cuOn.done && gap < CU_FAR && OnFloor())
			{
				CuTrail();
				Array<Actor> nobody;
				if (cuOn.Ask(pos.xy, cuAt.xy, pos.xy, true, nobody)) cuStep = 2;
				else if (gap < CU_HARK) { cuStep = 0; cuOn = null; return false; }      // (no floor he knows leads from here to there)
			}
		}
		else if (cuOn.Work()) { CuChoose(); return false; }
		return gap < CU_HARK && rvState == RVS_GO;
	}

	// the way he would have come: from the crumb he is at to the one he makes for
	private void CuTrail()
	{
		int lo = clamp(min(at, rvTo) - hand.tbase, 0, hand.tx.Size() - 1), hi = clamp(max(at, rvTo) - hand.tbase, 0, hand.tx.Size() - 1);
		Array<int> on;
		for (int i = lo; i <= hi; i++)
		{
			int c = cuOn.Cell((hand.tx[i], hand.ty[i]));
			if (c >= 0 && cuOn.ok[c] == 1 && abs(cuOn.fz[c] - hand.tz[i]) < 40.0) on.Push(c);
		}
		cuOn.Mark(on, 1);                                       // (a crumb a square: each is counted from its neighbours too, so it comes to 2)
	}

	private void CuChoose()
	{
		int best = -1;
		double least = 1000000.0, yaw = atan2(cuHead.y, cuHead.x);
		for (int n = 0; n < 200; n++)
		{
			double by = frandom[RSQCO_Move](-100.0, 100.0), r = frandom[RSQCO_Move](CU_LO, CU_HI);
			int c = cuOn.Cell(cuAt.xy + (cos(yaw + by), sin(yaw + by)) * r);
			if (c < 0 || cuOn.ok[c] != 1 || cuOn.dist[c] >= RSQCO_Field.FD_NONE) continue;
			double w = cuOn.dist[c] - 50.0 * cos(by);               // (2 a square of 24, at the least)
			if (w >= least) continue;
			if (CuOpen(c)) w += 30.0;
			if (w < least) { least = w; best = c; }
		}
		int same = 0, n = 0;
		if (best >= 0 && cuOn.Way(best, sqWay))
		{
			n = sqWay.Size();
			for (int i = 0; i < n; i++) if (cuOn.used[sqWay[i]] > 0) same++;
		}
		if (n < 6 || n > CU_LONG || same > n * CU_SAME)
		{
			nCutNone++;
			Say(String.Format("HUNT no other way round: %d squares, %d of them your trail", n, same));
			sqWay.Clear(); cuStep = 0; cuOn = null;
			return;
		}
		CuTake(cuOn.At(best));
		cuStep = 3; cuTic = level.maptime;
		RvBe(RVS_CUT);
		nCut++;
		Vector2 d = cuOn.At(best) - cuAt.xy;
		Say(String.Format("HUNT he cuts you off: %d squares, %d of them your trail, to %.0f from the place and %.0f degrees off your way", n, same, d.Length(), abs(DeltaAngle(yaw, atan2(d.y, d.x)))));
	}
	// can that square be seen from the place?
	private bool CuOpen(int c)
	{
		Vector3 a = (cuOn.At(c), cuOn.fz[c] + 41.0), b = cuAt + (0, 0, 41.0), d = b - a;
		FLineTraceData tr;
		LineTrace(atan2(d.y, d.x), d.Length(), -atan2(d.z, d.xy.Length()), TRF_THRUACTORS | TRF_ABSPOSITION, a.z, a.x, a.y, tr);
		return tr.HitType == TRACE_HitNone || tr.Distance > d.Length() - 8.0;
	}
	// (squad.zs SqWalk) the way in sqWay is his now, from the square of it he is nearest to
	private void CuTake(Vector2 to)
	{
		sqOn = cuOn; sqTo = to; sqI = 0; sqTo2 = 0; sqStuck = 0; sqTight = 0; sqTic = level.maptime;
		double near = 100000.0;
		for (int i = 0; i < sqWay.Size() && i < 12; i++) { double f = (cuOn.At(sqWay[i]) - pos.xy).Length(); if (f < near) { near = f; sqI = i; } }
	}

	// ---- 3 to 5. True always: nothing else moves him this tic
	private bool CuGo()
	{
		int now = level.maptime;
		if (cuStep >= 9) return CuGateGo();
		if (cuStep == 7 && cuOn != null) return CuFarGo();
		if (cuOn == null || sqOn == null || cuStep < 3) { CuBack("the way is gone"); return true; }      // (a game loaded)
		if (cuStep == 4)
		{
			if (!cuReady) cuReady = cuOn.Work();
			if (now < cuUntil || !cuReady)
			{
				double to = now < rvWarnTic + RV_WARY && rvWarnTic > cuTic ? AngleTo2(rvNoise) : AngleTo2(cuAt);
				int turn = ((now - cuTic) / (RV_STEP * 2)) % 4;
				return RvStandOr(to, to + (turn == 1 ? 40.0 : turn == 3 ? -40.0 : 0.0));
			}
			if (!cuOn.Way(cuOn.Near(cuAt.xy), sqWay)) { CuBack("no way in"); return true; }
			CuTake(cuAt.xy);
			cuStep = 5; cuTic = now;
			Say("HUNT he comes in from there");
		}
		Dodge();
		if (dashTic == now || GetClear()) return true;
		bool on = SqWalk((cuAt.xy - pos.xy).Length() > RV_NEAR ? 11.0 : HU_PACE);
		if (sqStuck > 40 || now > cuTic + 525) { CuBack("something is in his way"); return true; }
		if (!on)
		{
			if (cuStep == 3)
			{
				CuWait();
				if (cuStep != 4) return true;
				double to = AngleTo2(cuAt);
				return RvStandOr(to, to);
			}
			// at the place itself, and nothing: on along your trail
			CuClear();
			at = RvCrumb(cuAt);
			RvLookAbout(RvOnward(), true);
			vel.xy = (0, 0);
			return true;
		}
		vel.xy = sqDir * sqFast;
		wantYaw = atan2(sqDir.y, sqDir.x);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = RvLook();
		wantGesture = 1;
		if (ackTics > 0) ackTics--;
		SqDone(true);
		return true;
	}

	private void CuClear() { CuTicketOff(); if (mwWhy == MW_CUT) MwDrop(); cuStep = 0; cuOn = null; sqOn = null; sqWay.Clear(); }

	// he gives it up and comes the old way
	private void CuBack(String why)
	{
		Say(String.Format("HUNT not round after all: %s", why));
		vel.xy = (0, 0);
		Vector3 p = cuAt;
		CuDrop();
		RvMake(RvCrumb(p)); RvBe(RVS_GO);
		rvFull = true;
	}

	// (rival.zs RvMake, RvBe, RvLeave) something else has come up: he is off your trail, so he takes it up at the nearest of it he can walk straight to
	void CuDrop()
	{
		if (cuStep < 3) return;
		if (cuStep == 6 || cuStep == 8) { CuClear(); return; }                 // (he was only thinking: he has not left your trail)
		CuClear();
		if (hand == null || hand.tx.Size() == 0) return;
		int best = -1, asked = 0;
		double near = 700.0;
		for (int i = hand.tx.Size() - 1; i >= 0 && asked < 40; i -= 2)
		{
			double f = ((hand.tx[i], hand.ty[i]) - pos.xy).Length();
			if (f >= near || hand.tk[i] != RSQCO_Handler.CR_WALK || abs(hand.tz[i] - pos.z) > 96.0) continue;
			asked++;
			if (RvClear((hand.tx[i], hand.ty[i]))) { near = f; best = i; }
		}
		at = best >= 0 ? hand.tbase + best : RvCrumb(pos);
	}

	// (rival.zs RvHear) he is on his way round, and that was about where he takes you to be: he keeps to it
	bool CuHears() { return cuStep >= 3 && (rvNoise.xy - cuAt.xy).Length() < CU_NOISE; }
}
