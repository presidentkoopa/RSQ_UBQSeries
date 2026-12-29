// RSQ Companion: HUNTING YOU, AND AN EQUAL (work order H10, the third of the three on brain.zs; notes/BRAIN.md; the owner's two research
// reports of 2026-12-24: "one" is notes/PARTNER_REPORT.md, "two" is PARTNER_REPORT_2.md). Run on the rig: notes/TO_TEST.md.
// Switch: He Thinks For Himself (rsqco_brain). Off: every function here answers what the code did before, and he hunts, aims and forgets as he did.
//
// THE HUNT DOES NOT CHEAT (Hunt Me, Against Me). Two minds, as Alien: Isolation has them (two F1). THE DIRECTOR knows where you are, and gives him
//   only a hint: a place on your own trail 5 to 10 seconds old, up to RV_ERRED off along it, and never nearer you than RV_BLUR. HE
//   goes there, looks about, goes on along the trail, and has to see or hear you himself.
//   SEES    the way his HEAD points (what you see is what he sees): far ahead, less to the sides, nothing behind but what is within reach. It takes
//           him a moment, longer the further off; far off and standing still or crouched, up to three seconds (Counter-Strike's, one F1).
//   HEARS   your shots, as Doom's own monsters do: the engine puts the shooter in LastHeard of everything the noise reaches (p_enemy.cpp 131 to 154
//           of the pinned engine), through open ways, not through shut ones; a quiet gun is not heard. A door or a lift you use, your running. The
//           further off the less likely, and the less sure where.
//   LOSES YOU  he goes where he last saw you, looks about, and one time in three waits 3 to 15 seconds out of sight for you instead. After a
//           minute with nothing he hears and sees better, and better again each minute after (Mr. X, two F2).
// PRESSURE   a gauge, 0 to 100: it rises while he sees you, slower while he is near. Full, he backs off down the trail, is gone, and 20 to 40
//           seconds later begins again from somewhere else on it. Not in the middle of a fight with sabers.
// AN EQUAL WITH A GUN (every gunfight with him). The shot goes wide by an error thrown anew every 9 to 35 tics; it grows with the distance, his speed
//   and yours, and settles over 2 to 5 seconds while you hold still or go straight. Turn sharply or go out of sight and it starts over. (Counter-
//   Strike's bots, one F2; UT^2, two F3.) He answers in 7 tics when he is watching for you, 14 to 18 when surprised. Two losses running: nearer and
//   wilder. Three wins running: he shows off, his first shot comes late.
// HE REMEMBERS (one D3) where you went DOWN on a map, where he did, and what put you there. There again with you he slows, looks at the place, looks at
//   you, and goes first past it. The first of that kind to turn up is his. One such thing in five minutes, never the same one twice on a map.
//
// TRIED OUTSIDE THE GAME (Python, his turn of aim, his guns' numbers from Vanilla Doom VR's RSQCOGUN, 100 health, no armour, the gap held). Seconds from
// seeing you to bringing you down, the middle of 600 fights, before -> now:
//                          shotgun 200     shotgun 600     pistol 200      pistol 600
//   you stand still        1.3 -> 1.3      4.5 -> 5.5      4.3 -> 3.8     15.3 -> 15.7
//   sidestep at 8 a tic    1.5 -> 2.4      4.5 -> 15       5.9 -> 10      15.7 -> 38
//   run at 16              3.3 -> 6.3      4.5 -> 17       14 -> 31       15.8 -> 45
// So one who stands still is about as well off as he was (near by, against the pistol, half a second worse), and one who keeps moving is far better off.
// The gauge: in the same kind of model he finds you after about half a minute and goes off after 30 to 50 seconds of a hunt in which you fight.
// NUMBERS WITH NO SOURCE NAMED ARE THIS LANE'S OWN, none tried in the game.

// what he remembers: a thing in your pockets, as his trust is kept (trust.zs), so it goes from map to map and into a saved game
class RSQCO_RivalKept : Inventory
{
	const KP_MOST = 24;
	Array<String> kpMap;            // of each place: its map,
	Array<double> kpX, kpY, kpZ;
	Array<int> kpWho;               // 0 you went DOWN there, 1 he did,
	Array<String> kpBy;             // what did it ("" not known),
	Array<int> kpId;                // and a number of its own
	int kpIds;
	bool kpHas; int kpTold;         // when he last showed one (level.totaltime)
	int kpRun;                      // wins of his running; below 0, losses
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
	void KpDrop(int i)
	{
		kpMap.Delete(i); kpX.Delete(i); kpY.Delete(i); kpZ.Delete(i); kpWho.Delete(i); kpBy.Delete(i); kpId.Delete(i);
	}
	int KpKeep(String mapIs, Vector3 p, int who, String by)
	{
		// (the same place again: it is one memory, and the newest)
		for (int i = kpMap.Size() - 1; i >= 0; i--)
			if (kpWho[i] == who && kpMap[i] ~== mapIs && (p.xy - (kpX[i], kpY[i])).Length() < 256.0 && abs(p.z - kpZ[i]) < 64.0) KpDrop(i);
		while (kpMap.Size() >= KP_MOST) KpDrop(0);
		kpIds++;
		kpMap.Push(mapIs); kpX.Push(p.x); kpY.Push(p.y); kpZ.Push(p.z); kpWho.Push(who); kpBy.Push(by); kpId.Push(kpIds);
		return kpIds;
	}
}

extend class RSQCO_Marine
{
	// ---- the hunt
	const RVS_NONE = 0;             // not begun
	const RVS_GO = 1;               // on his way along the trail to rvTo
	const RVS_LOOK = 2;             // there: he looks about
	const RVS_SEEN = 3;             // he has you
	const RVS_LAST = 4;             // to where he last saw you
	const RVS_WAIT = 5;             // out of sight, waiting for you
	const RVS_LEAVE = 6;            // the gauge is full: he backs off
	const RVS_OFF = 7;              // gone

	const RV_AHEAD = 30.0;          // degrees off the way his head points: here he sees out to RV_FAR
	const RV_FAR = 2048.0;          // (what his pellets reach: marine.zs Shoot)
	const RV_WIDE = 75.0;           // ...here out to RV_SIDE
	const RV_SIDE = 768.0;
	const RV_EDGE = 110.0;          // ...and here only what is within RV_NEXT. Further round he sees nothing
	const RV_NEXT = 192.0;
	const RV_TOUCH = 64.0;          // this near he knows you are there, whichever way he looks
	const RV_HARD = 384.0;          // further than this, standing still or crouched is harder to see
	const RV_KEEP = 70;             // tics unseen before he has lost you
	const RV_WARY = 350;            // tics he is on his guard after a noise or a sight of you
	const RV_SHOT = 2000.0;         // how far each is heard: a shot (Counter-Strike: no chance left at 2000, one F1),
	const RV_DOOR = 1200.0;         // a door or a lift,
	const RV_RUN = 512.0;           // you running,
	const RV_WALK = 192.0;          // and walking
	const RV_LONG = 2100;           // tics with nothing after which he is a quarter keener, and again each time (two F2)
	const RV_ERRED = 10;            // crumbs a hint is off, at most: 256 units (one F1), a crumb being 24 to 26
	const RV_BLUR = 128.0;
	const RV_HINT = 350;            // tics between two hints: this to twice this
	const RV_STEP = 24;             // tics he looks one way
	const RV_FULL = 100.0;
	const RV_UP_SEEN = 6.0;         // what the gauge rises a second (one F1 has 8, 4 and 1: he would have gone in the middle of most fights)
	const RV_UP_NEAR = 3.0;
	const RV_UP_ELSE = 0.5;
	const RV_NEAR = 384.0;

	int rvState, rvSince, rvUntil;
	int rvRound;                    // the round this is all about (its duGo)
	double rvGauge;
	bool rvLine;                    // a clear line to you, this tic
	bool rvSees;                    // he sees you, this tic
	bool rvHas;                     // he has you: has seen you, and not yet lost you
	double rvNote;                  // 0 to 1: how far he is to noticing you
	int rvEyeTic, rvSeenTic;
	Vector3 rvSpot; int rvSpotAt;   // where he last saw you, and the crumb you were at
	int rvWarnTic, rvBangTic;       // when he last heard something; when your last shot was
	int rvEarNext, rvShots;
	bool rvPend;
	Vector3 rvNoise;                // about where he thinks it was
	int rvTo; Vector3 rvToP;        // the crumb he is making for, and its place (the count of crumbs shifts when a loop of yours is cut)
	bool rvBack;                    // it lies behind him on the trail
	bool rvFull;                    // a look all round, or only to the sides
	int rvHintTic;
	double rvYaw;                   // the way he faces as he begins to look about
	int rvGlance; double rvGlanceBy;
	Array<double> rvWx, rvWy, rvWz; // where you were, a second apart, the last sixteen
	Vector3 rvYouAt; bool rvYouHas;
	double rvPace;                  // how far you went this tic
	Vector2 rvStride;
	double rvTall;                  // how high your headset stands when you stand, metres
	int nRvHint, nRvFound, nRvLost, nRvOff;

	// ---- the fight
	const RV_BASE = 0.8;            // of DU_ERR: standing himself, at 200 units, at the start. Sidestepping it is all of DU_ERR
	const RV_ERR_HIS = 0.25;        // that much more at his fighting pace
	const RV_ERR_YOU = 1.25;        // ...while you run at 16 units a tic
	const RV_ERR_FAR = 400.0;       // ...and as much again for each of these beyond 200
	const RV_ERR_SET = 0.4;         // what holding still or going straight takes off it, once it has settled
	const RV_ERR_MOST = 14.0;       // degrees
	double rvWild;                  // how wide his shots may go just now, degrees
	double rvSettle; int rvHold;    // how settled he is, 0 to 1, and the tics it takes
	Vector2 rvDir; bool rvDirHas;
	int rvQuick;                    // his reaction this time, tics
	bool rvFirst;                   // he has not taken you up yet, this round
	int rvRun;                      // wins of his running; below 0, losses

	// ---- what he remembers
	const RV_TELL = 10500;          // tics between two memories shown: 5 minutes
	const RV_THERE = 384.0;         // you are this near the place
	const RV_AWAY = 768.0;          // ...and have been this far from it since the map began, or since it happened
	const RV_PAST = 96.0;
	const RV_OWN = 250.0;           // what his own kind is worth to him (brain.zs BnWorth: over anything but the one you owe)
	bool rvRead, rvYouWas, rvHimWas;
	Array<String> rvKinds;          // what has put you DOWN
	Array<String> rvKindTold;
	Array<int> rvLeft, rvTold;      // places you have been away from; places he has shown
	int rvTell, rvTellTic, rvTellRun, rvStuck;
	Vector3 rvTellAt, rvTellTo;
	Actor rvOwn, rvDownBy; int rvOwnTic, rvDownTic, rvAsk;

	// ==== once a tic, before he thinks (marine.zs Tick)
	void RivalTick()
	{
		if (leader == null || hand == null) return;
		HuKeep(); if (sdOf != null) return;                                               // (hunt.zs: your trail, over a saved game)
		if ((!BrainOn() || !duelOn) && (cuStep != 0 || cuTk > 0)) CuClear();      // (cutoff.zs: over in the middle of it, his way and his ticket go too)
		if (!BrainOn()) { rvState = RVS_NONE; rvHas = false; rvSees = false; rvRound = 0; rvOwn = null; rvTell = 0; return; }
		int now = level.maptime;
		Vector2 go = leader.pos.xy - rvYouAt.xy;
		rvPace = go.Length();
		if (!rvYouHas || rvPace > 40.0) { rvPace = 0; go = (0, 0); rvSettle = 0; }          // (put there: a teleporter)
		rvStride = go;
		rvYouAt = leader.pos; rvYouHas = true;
		if ((now % 35) == 0)
		{
			rvWx.Push(leader.pos.x); rvWy.Push(leader.pos.y); rvWz.Push(leader.pos.z);
			if (rvWx.Size() > 16) { rvWx.Delete(0); rvWy.Delete(0); rvWz.Delete(0); }
		}
		rvTall = max(rvTall * 0.9999, leader.HmdPosition.y);    // (it sinks to a tenth less in half a minute, for one who sits down)
		RvRemember();
		if (!duelOn) { rvState = RVS_NONE; rvHas = false; rvSees = false; rvRound = 0; RvKind(); return; }
		if (rvRound != duGo)
		{
			rvRound = duGo;
			rvState = RVS_NONE; rvGauge = 0; rvNote = 0; rvHas = false; rvSees = false; rvFirst = true;
			rvSeenTic = duGo; rvWarnTic = -RV_WARY; rvBangTic = -RV_WARY; rvEarNext = 0;
			rvSettle = 0; rvDirHas = false; duErrTic = 0; rvQuick = REACT;
			LastHeard = null; rvPend = hand.pendingSet; rvShots = nShots;
			rvOwn = null; rvTell = 0;
			if (cuStep != 0 || cuTk > 0) CuClear();                 // (cutoff.zs)
			cuNext = 0;
		}
		RvEyes();
		if (hunting) RvEars();
		VxTick();                                               // (sharprival.zs)
		RvAim();
	}

	// ---- his eyes. One line a tic; what asks after it (RvSight) has the answer of this tic
	private void RvEyes()
	{
		int now = level.maptime;
		rvEyeTic = now;
		bool saw = rvSees;
		rvLine = DuelLive() && leader.health > 0 && !isDown && CheckSight(leader);
		rvSees = false;
		if (!hunting) rvSees = rvLine;                          // (a 1 v 1: he knows where you are when there is a line, as he did)
		else if (rvLine)
		{
			double off = abs(DeltaAngle(body != null ? body.headYaw : angle, AngleTo(leader)));
			double gap = Distance2D(leader);
			if (rvHas) rvSees = off < RV_EDGE || gap < RV_TOUCH;
			else
			{
				double need = RvNeed(gap, off);
				if (need > 0) { rvNote += 1.0 / need; rvSees = rvNote >= 1.0; }
				else rvNote = max(rvNote - 1.0 / 70.0, 0.0);
			}
		}
		else if (!rvHas) rvNote = max(rvNote - 1.0 / 70.0, 0.0);

		if (rvSees)
		{
			if (!rvHas) RvFound();
			else if (now > rvSeenTic + 10) { seeTic = now; rvQuick = 7; }                   // back round the corner, and he was waiting for it
			rvSeenTic = now; rvSpot = leader.pos; rvSpotAt = hand.Newest(); rvNote = 1.0;
		}
		else if (rvHas)
		{
			// the tic you are gone he makes for the last crumb he saw you at, not for you
			if (saw && hunting && rvState == RVS_SEEN) { RvMake(rvSpotAt); RvBe(RVS_LAST); CuWant(); }
			if (now > rvSeenTic + RV_KEEP) RvLost();
		}
	}

	// how many tics of seeing you it takes him to notice; 0: from there he can not
	private double RvNeed(double gap, double off)
	{
		if (gap < RV_TOUCH) return 6.0;
		double need = 3.0 + gap / 48.0;                         // (7 at 200 units, 24 at 1024)
		if (off > RV_AHEAD)
		{
			if (off > RV_EDGE || gap > (off > RV_WIDE ? RV_NEXT : RV_SIDE)) return 0;
			need *= off > RV_WIDE ? 3.0 : 2.0;
		}
		else if (gap > RV_FAR) return 0;
		if (gap > RV_HARD)
		{
			if (rvPace < 1.0) need *= 2.0;                      // (both, at 1024: 97 tics. Counter-Strike's is about 3 seconds)
			if (RvLow()) need *= 2.0;
		}
		if (level.maptime < rvBangTic + 18) need *= 0.5;        // the flash of your gun
		if (level.maptime < rvWarnTic + RV_WARY) need *= 0.6;
		return max(need * VxHidden() / RvKeen(), 2.0);
	}

	// are you crouched: by the button, or by ducking your head under three quarters of how high it stands
	private bool RvLow()
	{
		if (leader.player == null) return false;
		if (leader.player.crouchfactor < 0.75) return true;
		if (!RSQCO_Hands.InVR(leader)) return false;
		return rvTall > 0.6 && leader.HmdPosition.y < rvTall * 0.75;
	}

	// 1, and a quarter more for every RV_LONG tics he has had nothing of you; twice at most
	private double RvKeen()
	{
		int blank = level.maptime - max(rvSeenTic, rvWarnTic);
		return 1.0 + 0.25 * clamp(blank / RV_LONG, 0, 4);
	}

	private void RvFound()
	{
		int now = level.maptime;
		bool expected = rvState == RVS_WAIT || rvState == RVS_LOOK || now < rvWarnTic + RV_WARY || now < rvSeenTic + RV_WARY;
		if (!hunting && rvFirst) expected = true;               // (you both know it begins)
		else if (hunting && rvFirst && now >= rvWarnTic + RV_WARY && rvState != RVS_LOOK) expected = false;      // (rvSeenTic was only the start of the round)
		rvQuick = expected ? 7 : random[RSQCO_Move](14, 18);    // (one F2)
		if (rvFirst && rvRun >= 3) rvQuick += 7;                // showing off (one F2: 0.2 s)
		rvFirst = false;
		rvHas = true;
		seeTic = now;
		foe = leader; foeSeen = now; foeAt = leader.pos;        // (Pick asks only every eighth tic, and that would come on top)
		RvAnew();
		if (!hunting) return;
		nRvFound++;
		if (rvState == RVS_OFF) rvGauge = 0;                    // you found him where he was resting: it begins again
		if (rvState != RVS_LEAVE) RvBe(RVS_SEEN);
		Say(String.Format("HUNT he sees you, %d off; he shoots in %d tics, gauge %d", Distance2D(leader), rvQuick, rvGauge));
	}

	private void RvLost()
	{
		rvHas = false; rvNote = 0;
		if (!hunting) return;
		nRvLost++;
		if (rvState != RVS_LAST && rvState != RVS_LOOK) return;
		if (random[RSQCO_Move](0, 2) == 0)
		{
			RvBe(RVS_WAIT);                                     // (one F1: 33 in a hundred, 3 to 15 seconds)
			rvUntil = level.maptime + random[RSQCO_Move](105, 525);
			foe = null; hadFoe = false;                         // his gun comes down, and his laser with it
			Say(String.Format("HUNT he lost you, and waits %d tics", rvUntil - level.maptime));
		}
		else Say("HUNT he lost you");
	}

	// ---- his ears
	private void RvEars()
	{
		int now = level.maptime;
		bool bang = LastHeard == leader;                        // (Doom's own: what a shot of yours wakes)
		LastHeard = null;
		if (nShots != rvShots) { rvShots = nShots; bang = false; }                          // (his own shot is heard as yours: attach.zs FitAlert)
		bool pend = hand.pendingSet;                            // (handler.zs WorldLineActivated: you worked a line)
		bool door = false;
		if (pend && !rvPend && hand.pendingLine >= 0 && hand.pendingLine < level.Lines.Size())
		{
			int fam = RSQCO_Lines.Family(level.Lines[hand.pendingLine]);
			door = fam == RSQCO_Lines.FAM_DOOR || fam == RSQCO_Lines.FAM_LIFT;
		}
		rvPend = pend;
		if (bang) rvBangTic = now;
		if (rvHas || !DuelLive() || rvState == RVS_NONE || rvState == RVS_LEAVE || rvState == RVS_OFF || now < rvEarNext) return;
		if (bang) RvHear(RV_SHOT);
		else if (door) RvHear(RV_DOOR);
		else if (((now + born) % 18) == 0 && rvPace > 4.0 && leader.pos.z <= leader.floorz + 1.0 && !RvLow()) RvHear(rvPace > 9.0 ? RV_RUN : RV_WALK);
	}

	private void RvHear(double far)
	{
		int now = level.maptime;
		double gap = Distance2D(leader);
		double chance = 1.5 * (1.0 - gap / (far * RvKeen()));
		if (chance <= 0 || frandom[RSQCO_Move](0.0, 1.0) > chance) return;
		rvEarNext = now + 35;
		double a = frandom[RSQCO_Move](0.0, 360.0), r = 48.0 + gap * 0.25 * frandom[RSQCO_Move](0.0, 1.0);
		rvNoise = (leader.pos.x + cos(a) * r, leader.pos.y + sin(a) * r, leader.pos.z);
		rvWarnTic = now;
		if (rvState == RVS_WAIT) return;                        // (he stays where he is, and turns to it: RvHunt)
		if (CuHears()) return;                                  // (cutoff.zs: he is on his way round to just there)
		RvMake(RvCrumb(rvNoise));
		RvBe(RVS_GO);
		rvFull = true;
		CuWant();
		Say(String.Format("HUNT he hears you, %d off, and is %d wrong", gap, r));
	}

	// (duel.zs DuelHimHurt) you have hit him and he had not seen you: he comes round to where it came from. Surprised: that is not a warning
	void RvFelt()
	{
		if (!BrainOn() || !duelOn || !hunting || rvHas || leader == null || rvState == RVS_NONE || rvState == RVS_LEAVE) return;
		if (rvState == RVS_OFF) rvGauge = 0;
		rvNote = max(rvNote, 0.7);
		RvLookAbout(AngleTo(leader) + frandom[RSQCO_Move](-15.0, 15.0), true);
	}

	// ==== THE HUNT, a tic (hunt.zs HuntTick, once it has begun). True: he stands, and nothing else moves him
	bool RvHunt()
	{
		if (!BrainOn() || hand == null || hand.tx.Size() == 0 || rvRound != duGo) return false;
		int now = level.maptime;
		if (!rvSees && VxAir()) return true;                    // (in the air of a leap, and you are gone: he comes down first. sharprival.zs)
		if (rvState == RVS_NONE) RvHint();
		if (rvState != RVS_LEAVE && rvState != RVS_OFF)
		{
			rvGauge = min(rvGauge + (rvSees ? RV_UP_SEEN : Distance2D(leader) < RV_NEAR ? RV_UP_NEAR : RV_UP_ELSE) / 35.0, RV_FULL);
			if (rvGauge >= RV_FULL && !svOn) RvLeave();
		}
		if (rvState == RVS_LEAVE)
		{
			// he backs off down the trail, shooting while he sees you; out of your sight, or after six seconds, he is gone
			forceTrail = 12; directOk = false; holding = false;
			bool there = RvArrived();
			bool watched = rvLine && InHisView(pos);                                       // (never gone before your eyes, but for the 20 seconds that end it whatever happens)
			if (watched ? now > rvSince + 700 : (there || now >= rvUntil || now > rvSince + 35)) RvGone();
			return rvState == RVS_OFF;
		}
		if (rvHas && rvSees) { if (rvState != RVS_SEEN) RvBe(RVS_SEEN); return false; }      // the fight and the way to you, as they were
		if (rvState == RVS_OFF)
		{
			if (now < rvUntil) return RvStandOr(rvYaw, rvYaw);
			int spot = HuntSpot();
			if (spot >= 0) HuntPut(spot);
			rvGauge = 0; rvNote = 0;
			huKnock = now;
			RvHint();
			Say(String.Format("HUNT he begins again, %d from you", Distance2D(leader)));
		}
		if (rvState == RVS_SEEN) { RvMake(RvCrumb(rvSpot)); RvBe(RVS_LAST); CuWant(); }
		if (rvState == RVS_GO || rvState == RVS_LAST || rvState == RVS_LOOK)
		{
			if (!VxSearching() && CuPlan()) { int t = ((now - cuTic) / RV_STEP) % 3; return RvStandOr(angle, angle + (t == 1 ? 60.0 : t == 2 ? -60.0 : 0.0)); }
		}
		if (rvState == RVS_CUT) return CuGo();                  // (cutoff.zs: round, and at you from ahead)
		if (rvState == RVS_WAIT)
		{
			double to = AngleTo2(now < rvWarnTic + RV_WARY && rvWarnTic > rvSince ? rvNoise : rvSpot);
			if (now < rvUntil) return RvStandOr(to, to);
			RvMake(RvCrumb(rvSpot)); RvBe(RVS_LAST);
			rvFull = true;
		}
		if (rvState == RVS_GO || rvState == RVS_LAST)
		{
			if (!RvArrived()) return false;                     // (the way he goes along your trail is marine.zs Think's, from `at`)
			RvLookAbout(RvOnward(), rvFull || rvState == RVS_LAST);
		}
		if (rvState == RVS_LOOK)
		{
			if (VxSearch()) return true;                       // (the room by its ways in: sharprival.zs)
			// ahead, one side, the other, and behind him; on the way only the two sides
			int step = (now - rvSince) / RV_STEP + (rvFull ? 0 : 1);
			if (step < (rvFull ? 4 : 3))
			{
				double by = step == 1 ? 70.0 : step == 2 ? -70.0 : step == 3 ? 160.0 : 0.0;
				return RvStandOr(rvYaw + by * 0.6, rvYaw + by);
			}
			// and on: a new hint, if one is due, or further along your trail
			if (now >= rvHintTic || at > hand.Newest()) RvHint();
			else { RvMake(min(at + random[RSQCO_Move](20, 40), hand.Newest())); RvBe(RVS_GO); rvFull = false; }
		}
		return RvArrived() ? RvStandOr(rvYaw, rvYaw) : false;   // (never on past the last crumb: from there marine.zs would walk him straight to you)
	}

	void RvBe(int what) { if (what != RVS_CUT) CuDrop(); rvState = what; rvSince = level.maptime; }

	private void RvLookAbout(double yaw, bool full)
	{
		rvYaw = yaw; rvFull = full;
		foe = null; hadFoe = false;
		RvBe(RVS_LOOK);
	}

	// the way your trail goes on from where he is
	private double RvOnward()
	{
		int i = min(at + 3, hand.Newest()) - hand.tbase;
		if (i < 0 || i >= hand.tx.Size()) return angle;
		Vector2 d = (hand.tx[i], hand.ty[i]) - pos.xy;
		return d.Length() > 24.0 ? atan2(d.y, d.x) : angle;
	}
	private double AngleTo2(Vector3 p) { return atan2(p.y - pos.y, p.x - pos.x); }

	// THE DIRECTOR. A place on your trail some seconds old, off by a little, and never where you are
	private void RvHint()
	{
		int now = level.maptime;
		int n = rvWx.Size();
		Vector3 p = leader.pos;
		int ago = random[RSQCO_Move](5, 10);
		if (n > 0) { int k = max(n - 1 - ago, 0); p = (rvWx[k], rvWy[k], rvWz[k]); }
		int c = RvCrumb(p) + random[RSQCO_Move](-RV_ERRED, RV_ERRED);
		c = clamp(c, hand.tbase, hand.Newest());
		for (int guard = 0; guard < 40 && c > hand.tbase; guard++)
		{
			int i = c - hand.tbase;
			if (((hand.tx[i], hand.ty[i]) - leader.pos.xy).Length() >= RV_BLUR) break;
			c--;
		}
		RvMake(c);
		RvBe(RVS_GO);
		rvFull = true;
		rvHintTic = now + random[RSQCO_Move](RV_HINT, RV_HINT * 2);
		nRvHint++;
		CuWant();                                               // (cutoff.zs: does he come down your trail, or round?)
		Say(String.Format("HUNT a hint, %d s old, %d from you, %s him on the trail", ago, (rvToP.xy - leader.pos.xy).Length(), rvBack ? "behind" : "ahead of"));
	}

	// the crumb nearest a place, the newest of them
	private int RvCrumb(Vector3 p)
	{
		int best = 0; double near = 1000000000.0;
		for (int i = hand.tx.Size() - 1; i >= 0; i--)
		{
			double dx = hand.tx[i] - p.x, dy = hand.ty[i] - p.y, dz = hand.tz[i] - p.z;
			double d = dx * dx + dy * dy + dz * dz;
			if (d < near) { near = d; best = i; }
		}
		return hand.tbase + best;
	}

	// a straight way there, and not only for the middle of him
	private bool RvClear(Vector2 p)
	{
		if (!HallClear(p)) return false;                        // (hall.zs: floor he can walk, nothing between, 900 units at most)
		Vector2 d = p - pos.xy;
		double len = d.Length();
		if (len < 24.0) return true;
		double yaw = atan2(d.y, d.x);
		for (int s = -1; s <= 1; s += 2)
		{
			FLineTraceData tr;
			if (LineTrace(yaw, len, 0, TRF_THRUACTORS, MaxStepHeight, 0, s * (radius - 2.0), tr) && tr.HitType != TRACE_HitNone && tr.Distance < len - 16.0) return false;
		}
		return true;
	}

	// HE MAKES FOR THIS CRUMB: straight there, or on along the trail, or back along it. How a hint becomes a walk: `at` is the crumb marine.zs
	// Think walks him to, and counts up as he reaches each; going back, RvArrived counts it down before Think looks
	void RvMake(int c)
	{
		if (hand == null || hand.tx.Size() == 0) return;
		CuDrop();
		int lo = hand.tbase, hi = hand.Newest();
		c = clamp(c, lo, hi);
		if (hand.tk[c - lo] == RSQCO_Handler.CR_JUMP && c < hi) c++;      // (Think would put him on that one, not walk him)
		int i = c - lo;
		at = clamp(at, lo, hi + 1);
		rvBack = false;
		if (RvClear((hand.tx[i], hand.ty[i])) && abs(hand.tz[i] - pos.z) < 40.0) at = c;
		else if (at <= c)
		{
			// in a fight he has left the trail: the newest crumb short of that one that he can walk straight to
			int k = at - lo;
			if (((hand.tx[k], hand.ty[k]) - pos.xy).Length() > 64.0)
			{
				int hop = max((c - at) / 12, 1);
				for (int j = c - hop; j > at; j -= hop)
				{
					if (hand.tk[j - lo] == RSQCO_Handler.CR_JUMP || !RvClear((hand.tx[j - lo], hand.ty[j - lo]))) continue;
					at = j;
					break;
				}
			}
		}
		else
		{
			at = min(at, hi);
			// back only where the way he came is a way back: not through a teleporter, not up a drop he came down
			int upTo = c;
			for (int j = at; j > c; j--) if (!RvEdge(j)) { upTo = j; break; }
			c = upTo; i = c - lo;
			rvBack = true;
		}
		rvTo = c; rvToP = (hand.tx[i], hand.ty[i], hand.tz[i]);
		stalls = 0; bump = 0; forceTrail = 0; directOk = false; holding = false;
		markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
	}

	// can he go back from this crumb to the one before it?
	private bool RvEdge(int c)
	{
		int i = c - hand.tbase;
		if (i < 1 || i >= hand.tx.Size()) return false;
		return hand.tk[i] != RSQCO_Handler.CR_JUMP && hand.tk[i - 1] != RSQCO_Handler.CR_JUMP && hand.tz[i - 1] - hand.tz[i] <= MaxStepHeight;
	}
	private bool RvAt(int c)
	{
		int i = c - hand.tbase;
		if (i < 0 || i >= hand.tx.Size()) return true;
		return ((hand.tx[i], hand.ty[i]) - pos.xy).Length() < REACH && abs(hand.tz[i] - pos.z) < 40.0;      // (as Think has it)
	}

	// is he there? Going back it also hands him the next crumb behind
	private bool RvArrived()
	{
		int lo = hand.tbase, hi = hand.Newest();
		bool lost = rvTo < lo || rvTo > hi;
		if (!lost) { int i = rvTo - lo; lost = ((hand.tx[i], hand.ty[i]) - rvToP.xy).Length() > 8.0; }
		if (lost)
		{
			rvTo = RvCrumb(rvToP);
			int i = rvTo - lo;
			rvToP = (hand.tx[i], hand.ty[i], hand.tz[i]);
		}
		if (rvBack && at < rvTo) rvBack = false;
		if (!rvBack) return at > rvTo || (at == rvTo && RvAt(at));
		at = min(at, hi);
		for (int guard = 0; guard < 6 && RvAt(at); guard++)
		{
			if (at <= rvTo || !RvEdge(at)) return true;
			at--;
		}
		return false;
	}

	// he stands, his body one way and his head another
	private void RvStand(double yaw, double head)
	{
		vel.xy = (0, 0);
		wantYaw = yaw;
		angle += clamp(DeltaAngle(angle, yaw), -8.0, 8.0);
		wantLook = pos + (cos(head) * 384.0, sin(head) * 384.0, 38.0);
		wantGesture = 0;
		if (ackTics > 0) ackTics--;
		if (InStateSequence(CurState, FindState("See"))) SetStateLabel("Spawn");
		stalls = 0; bump = 0; markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
	}
	// ...but not in the way of a rocket or a grenade of yours
	private bool RvStandOr(double yaw, double head)
	{
		Dodge();
		if (dashTic == level.maptime || GetClear()) return true;
		RvStand(yaw, head);
		return true;
	}

	// (marine.zs LookNow) he has not got you: where he looks as he goes. Not at you through a wall
	bool RvBlind() { return BrainOn() && duelOn && hunting && !rvSees; }
	Vector3 RvLook()
	{
		int now = level.maptime;
		if (now < rvWarnTic + 70) return rvNoise + (0, 0, 38.0);
		if (rvHas) return rvSpot + (0, 0, 38.0);
		if (now >= rvGlance)
		{
			rvGlance = now + random[RSQCO_Move](25, 60);
			rvGlanceBy = random[RSQCO_Move](-1, 1) * 50.0;
		}
		double a = wantYaw + rvGlanceBy;
		return pos + (cos(a) * 384.0, sin(a) * 384.0, 38.0);
	}

	// (marine.zs Think) how fast he goes while he does not see you: at a run while where he is going is still far off
	double RvGait()
	{
		if (!BrainOn() || rvState == RVS_NONE) return HU_PACE;
		return (rvToP.xy - pos.xy).Length() > RV_NEAR ? 11.0 : HU_PACE;
	}

	// THE GAUGE IS FULL
	private void RvLeave()
	{
		if (HuntSpot() < 0) { rvGauge = 60.0; return; }         // (nowhere to go to)
		CuDrop();
		int now = level.maptime;
		int lo = hand.tbase;
		at = clamp(at, lo, hand.Newest());
		int c = at;
		while (c > max(lo, at - 60) && RvEdge(c)) c--;
		rvTo = c; rvToP = (hand.tx[c - lo], hand.ty[c - lo], hand.tz[c - lo]);
		rvBack = true;
		RvBe(RVS_LEAVE);
		rvUntil = now + 210;
		Say("HUNT the gauge is full: he backs off");
	}
	private void RvGone()
	{
		int spot = HuntSpot();
		if (spot >= 0) HuntPut(spot);
		foe = null; hadFoe = false;
		rvHas = false; rvSees = false; rvNote = 0;
		RvBe(RVS_OFF);
		rvYaw = RvOnward();
		rvUntil = level.maptime + random[RSQCO_Move](700, 1400);                            // (one F1: 20 to 40 seconds)
		nRvOff++;
		Say(String.Format("HUNT he is off for %d tics", rvUntil - level.maptime));
	}
	bool RvLeaving() { return rvState == RVS_LEAVE && BrainOn() && duelOn && hunting; }

	// ---- what the other files ask
	// does he see you? (marine.zs Pick, Fight and Think, where it was CheckSight(leader))
	bool RvSight()
	{
		if (!BrainOn() || !DuelLive() || rvEyeTic != level.maptime) return CheckSight(leader);
		return rvSees;
	}
	// may his saber have this tic? In a hunt only when he has you, and not as he goes (marine.zs Think)
	bool RvSaber()
	{
		if (!BrainOn() || !duelOn || !hunting || (rvHas && rvState != RVS_LEAVE)) return true;
		SvStop();
		return false;
	}
	// tics from seeing to shooting (marine.zs Fight)
	int RvReact() { return (duelOn && BrainOn()) ? rvQuick : REACT; }

	// ==== AN EQUAL WITH A GUN
	private void RvAnew() { rvSettle = 0; rvHold = random[RSQCO_Shot](70, 175); duErrTic = 0; }

	private void RvAim()
	{
		if (!rvSees) { if (rvSettle > 0) RvAnew(); rvDirHas = false; }
		else
		{
			if (rvPace > 3.0)
			{
				Vector2 u = rvStride / rvPace;
				if (!rvDirHas || (u dot rvDir) < 0.7) { RvAnew(); rvDir = u; rvDirHas = true; }      // you set off, or turned by more than 45 degrees
				else
				{
					rvDir = rvDir * 0.9 + u * 0.1;              // (a wide curve he can follow)
					double len = rvDir.Length();
					if (len > 0.01) rvDir = rvDir / len;
				}
			}
			rvSettle = min(rvSettle + 1.0 / max(rvHold, 1), 1.0);
		}
		double w = DU_ERR * RV_BASE * (1.0 + max(Distance2D(leader) - 200.0, 0.0) / RV_ERR_FAR);
		w *= 1.0 + RV_ERR_HIS * min(vel.xy.Length() / FM_SPEED, 1.0) + RV_ERR_YOU * VxCross();      // (min(rvPace / 16.0, 1.5) with How Sharp He Is at 0: sharprival.zs)
		w *= VxShaky();
		w *= 1.0 - RV_ERR_SET * rvSettle;
		if (rvRun <= -2) w *= 1.2;                              // (one F2)
		rvWild = min(w, RV_ERR_MOST);
	}
	// (duel.zs DuelMiss) degrees off you
	double RvMiss()
	{
		if (level.maptime >= duErrTic) { duErrTic = level.maptime + random[RSQCO_Shot](9, 35); duErr = frandom[RSQCO_Shot](-1.0, 1.0); }
		return clamp(duErr, -1.0, 1.0) * rvWild;                // (duErr is in degrees when the brain has only just been switched on)
	}

	// ---- his mood, from fight to fight
	// (duel.zs DuelOver) who won it, if anybody did
	void RvOver(String why)
	{
		if (!BrainOn() || leader == null) return;
		if (why == "he won") rvRun = max(rvRun, 0) + 1;
		else if (why == "you won") rvRun = min(rvRun, 0) - 1;
		else return;
		let k = RvKeeper(true);
		if (k != null) k.kpRun = rvRun;
		Say(String.Format("RIVAL %s: %d running", why, abs(rvRun)));
	}
	// (saberduel.zs SvStart) one step of its number
	int RvMood() { return !BrainOn() ? 0 : rvRun <= -2 ? 1 : rvRun >= 3 ? -1 : 0; }
	// (marine.zs FightMove) two losses running, he comes closer
	double RvNearer() { return (duelOn && RvMood() > 0) ? 0.8 : 1.0; }

	// ==== HE REMEMBERS
	RSQCO_RivalKept RvKeeper(bool make)
	{
		if (leader == null) return null;
		let k = RSQCO_RivalKept(leader.FindInventory("RSQCO_RivalKept"));
		if (k == null && make)
		{
			leader.GiveInventory("RSQCO_RivalKept", 1);
			k = RSQCO_RivalKept(leader.FindInventory("RSQCO_RivalKept"));
		}
		return k;
	}

	// once a tic: has either of you just gone DOWN by a monster?
	private void RvRemember()
	{
		if (!rvRead)
		{
			rvRead = true;
			let k = RvKeeper(false);
			if (k != null)
			{
				rvRun = k.kpRun;
				for (int i = 0; i < k.kpBy.Size(); i++) if (k.kpWho[i] == 0 && k.kpBy[i] != "" && rvKinds.Find(k.kpBy[i]) == rvKinds.Size()) rvKinds.Push(k.kpBy[i]);
			}
		}
		bool mapOk = !HallHolds() && !(level.MapName.Left(5) ~== "RSQAR");
		if (youDown && !rvYouWas && !downByHim && mapOk)
		{
			// what did it: the monster you owe (RSQ SlowMo says which), else what hurt you last
			Actor by = null;
			let sv = HeAsk();
			for (int i = 0; sv != null && by == null && i < bnWho.Size(); i++) if (bnWho[i] != null && sv.GetInt("down.mark", "", 0, 0, bnWho[i]) == 1) by = bnWho[i];
			if (by == null) by = bnHurtBy;
			rvDownBy = by; rvDownTic = level.maptime;
			RvKeep(0, (leader.pos.xy, leader.floorz), by);
		}
		if (isDown && !rvHimWas && !downDuel && mapOk) RvKeep(1, (pos.xy, floorz), downedBy);
		rvYouWas = youDown; rvHimWas = isDown;
	}
	private void RvKeep(int who, Vector3 p, Actor by)
	{
		let k = RvKeeper(true);
		if (k == null) return;
		String kind = by != null ? by.GetClassName() .. "" : "";
		k.KpKeep(level.MapName, p, who, kind);
		if (who == 0 && kind != "" && rvKinds.Find(kind) == rvKinds.Size()) rvKinds.Push(kind);
		Say(String.Format("REMEMBERS %s went down here, by %s; %d places", who == 0 ? "you" : "he", kind == "" ? "nobody knows what" : kind, k.kpMap.Size()));
	}

	// is it time for one? (level.totaltime runs on from map to map; a new game winds it back)
	private bool RvMayTell(RSQCO_RivalKept k) { return k != null && (!k.kpHas || level.totaltime >= k.kpTold + RV_TELL || level.totaltime < k.kpTold); }

	// THE FIRST OF THE KIND THAT PUT YOU DOWN: he looks at it, then it is his. One monster a tic, no new trace
	private void RvKind()
	{
		int now = level.maptime;
		if (rvOwn != null && (rvOwn.health <= 0 || !Hostile(rvOwn) || now > rvOwnTic + 1050)) rvOwn = null;
		if (rvOwn != null || rvKinds.Size() == 0 || bnWho.Size() == 0 || against || isDown || youDown || heDown || holdFire || thatFoe != null || HallHolds()) return;
		rvAsk = (rvAsk + 1) % bnWho.Size();
		Actor mo = bnWho[rvAsk];
		if (mo == null || mo.bBoss || mo == rvDownBy || (rvDownTic > 0 && now < rvDownTic + 700) || !Hostile(mo)) return;      // (the big ones are yours)
		String kind = mo.GetClassName() .. "";
		if (rvKinds.Find(kind) == rvKinds.Size() || rvKindTold.Find(kind) != rvKindTold.Size()) return;
		if (!BnSeesHim(mo) || TandemHeld(mo) || Distance3D(mo) > SIGHT) return;
		let k = RvKeeper(false);
		if (!RvMayTell(k)) return;
		if (cvFight != null && !cvFight.GetBool()) return;
		k.kpHas = true; k.kpTold = level.totaltime;
		rvKindTold.Push(kind);
		rvOwn = mo; rvOwnTic = now;
		foe = mo; foeSeen = now; foeAt = mo.pos;
		if (!hadFoe) { aimYaw = angle; aimPitch = 0; hadFoe = true; }
		lastFoeTic = now;
		seeTic = BnBand() < 2 ? now + 21 : now;                 // his head is on it first, and then his gun
		Say(String.Format("REMEMBERS a %s put you down: this one is his", kind));
	}

	// A PLACE WHERE ONE OF YOU WENT DOWN (marine.zs Think, when nothing else has him). True: this tic is that
	bool RvTellTick()
	{
		if (!BrainOn() || leader == null || duelOn || against || HallHolds()) { rvTell = 0; return false; }
		int now = level.maptime;
		if (rvTell == 0) { if (((now + born) % 9) != 4) return false; RvTellLook(); if (rvTell == 0) return false; }
		else if (now > rvTellRun + 1) { rvTell = 0; return false; }      // (something else has had him in between: it is over)
		rvTellRun = now;
		if (foe != null || heDown || youDown || bnWho.Size() > 0 || ackTics > 0 || now < hurtTic + 5 || !OnFloor() || Distance2D(leader) > RV_THERE * 2.0) { RvTellEnd("dropped"); return false; }
		int t = now - rvTellTic;
		Vector2 d = rvTellAt.xy - pos.xy;
		double far = d.Length();
		wantLook = rvTellAt + (0, 0, 8.0);
		vel.xy = (0, 0);
		double pace = 0;
		if (rvTell == 1)
		{
			// he slows, his eyes on it
			if (far > 96.0) { pace = 2.5; vel.xy = d / far * pace; }
			if (far > 1.0) wantYaw = atan2(d.y, d.x);
			if (t >= 60) { rvTell = 2; rvTellTic = now; }
		}
		else if (rvTell == 2)
		{
			// he looks at you
			wantLook = leader.pos + (0, 0, leader.height * 0.9);
			if (t >= 45) { rvTell = 3; rvTellTic = now; rvStuck = 0; }
		}
		else
		{
			// and goes first
			d = rvTellTo.xy - pos.xy;
			far = d.Length();
			if ((pos.xy - lastPos.xy).Length() < 0.5) rvStuck++; else rvStuck = 0;
			if (far < 16.0 || t > 175 || rvStuck > 17) { RvTellEnd("shown"); return false; }
			pace = min(7.0, far * 0.25 + 1.0);                  // (he brakes, or his weight carries him on: as hall.zs)
			vel.xy = d / far * pace;
			wantYaw = atan2(d.y, d.x);
			if ((rvTellAt.xy - pos.xy).Length() < 48.0) wantLook = pos + (cos(wantYaw) * 256.0, sin(wantYaw) * 256.0, 38.0);
		}
		angle += clamp(DeltaAngle(angle, wantYaw), -12.0, 12.0);
		wantGesture = pace > 1.0 ? 1 : 0;
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (pace > 1.0 && !walkingNow) SetStateLabel("See");
		else if (pace <= 1.0 && walkingNow) SetStateLabel("Spawn");
		holding = false; stalls = 0; bump = 0;
		markTic = now; markDist = 1000000.0; markPos = pos; markAt = at;
		return true;
	}
	private void RvTellEnd(String how)
	{
		rvTell = 0;
		HallTrail();                                            // (hall.zs: he takes up your trail at the newest crumb he can walk straight to)
		Say(String.Format("REMEMBERS %s", how));
	}
	private void RvTellLook()
	{
		let k = RvKeeper(false);
		if (k == null) return;
		bool may = RvMayTell(k) && foe == null && bnWho.Size() == 0 && bnDanger < 10.0 && OnFloor() && ackTics <= 0;
		for (int i = 0; i < k.kpMap.Size(); i++)
		{
			if (!(k.kpMap[i] ~== level.MapName)) continue;
			int id = k.kpId[i];
			Vector3 p = (k.kpX[i], k.kpY[i], k.kpZ[i]);
			double far = (leader.pos.xy - p.xy).Length();
			bool been = rvLeft.Find(id) != rvLeft.Size();
			if (far > RV_AWAY && !been) rvLeft.Push(id);
			if (!may || !been || far > RV_THERE || rvTold.Find(id) != rvTold.Size() || abs(p.z - pos.z) > 64.0) continue;
			double his = (p.xy - pos.xy).Length();
			if (his < 48.0 || his > RV_THERE * 1.25 || !RvClear(p.xy)) continue;
			Vector2 on = p.xy + (p.xy - pos.xy) / his * RV_PAST;
			rvTellAt = p;
			rvTellTo = RvClear(on) ? (on, p.z) : p;
			rvTell = 1; rvTellTic = level.maptime;
			rvTold.Push(id);
			k.kpHas = true; k.kpTold = level.totaltime;
			Say(String.Format("REMEMBERS %s went down here, by %s", k.kpWho[i] == 0 ? "you" : "he", k.kpBy[i]));
			return;
		}
	}
}
