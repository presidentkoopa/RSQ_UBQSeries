// RSQ Companion: HOW SHARP HE IS, THE SECOND PART: LOOKING ALIVE, AND A PARTNER. NOT RUN (notes/TO_TEST.md).
//
// Same setting as sharp.zs: How Sharp He Is (rsqco_sharp) times who he is. At 0, or with Thinks For Himself off, every function here answers what the
// code did before it: he is exactly the marine he was. In a 1 v 1 or a hunt only his dodge (6) is different.
//
//   1 HIS GUN HAS WEIGHT   his aim speeds up and brakes, where it used to start at full speed; about three tics later on a long turn, one on a short one (LxSwing)
//   2 NEVER QUITE STILL    his gun up and nothing to shoot at: it floats, under half a degree, each man out of step with the others (LxWear)
//   3 A NOD                a good kill of yours that he saw: a beat later he looks round and nods. Seldom (LxKill, LxNods)
//   4 ONE AT A TIME        of a squad only one looks round at you at once, and nobody repeats it. Whoever is DOWN, calls a retreat or is stared at never has to ask (LxMay)
//   5 YOU CREEP            something awake is near, nobody sees it, and you walk: he walks at your pace, his gun up (LxGait)
//   6 HOW MUCH WARNING     he rolls once for each shot that comes at him. From across the room he dives; from beside him he is mostly hit (LxDives)
//   7 YOU STOP             in such a place, or just after a fight: he stands to some cover beside you, against the likeliest way in, his gun on that (LxCover)
//   8 A KNEE               a long shot at what is after you, with nothing after him: he may go down on one knee for it (LxKneel)
// WHERE FROM (ideas and numbers; no line of any is here): YaPB (Unlicense) 1, 2, 4, 5, 6; YaPB and ReGameDLL_CS (MIT) 3; ReGameDLL_CS 7, 8. File and line: notes/BOT_MINING.md.
// WHAT IT COSTS: no line looked along in most tics. 7 is up to five searches for a spot, one after the other, each spread over tics (tacmind.zs SpotGo), and not
// again for 175 tics; 8 is one line for each monster he might kneel for. NUMBERS WITHOUT A NAME BESIDE THEM ARE THIS LANE'S OWN.
// 7 NEVER HAPPENED (the start of 2026-12-28), and hardly could: he wanted a spot within 114 units of you (his following distance, less a little) that the way in does not
// see and one step from it does, and in a room with four walls and no pillar there is none; what he found and then did not like (in your view, across your way) he found
// again every time; and with no gate more than 128 from you he did not look at all. SINCE 2026-12-29, NOT COMPILED, NOT RUN: see LxCover.

extend class RSQCO_Marine
{
	// 1. YaPB: stiffness 200 (up to half as much again in a fight), damping critical across and 0.8 up and down, 3000 degrees a second a second. A tic of that:
	const LX_PULL = 0.22;
	const LX_BRAKE = 0.94;
	const LX_PULL_UP = 0.34;        // up and down is stiffer, so it arrives first
	const LX_BRAKE_UP = 0.95;
	const LX_START = 2.5;           // degrees a tic, each tic: no quicker than this up to speed
	const LX_WITH = 0.3;            // this much of how fast the mark itself goes: then he trails a runner as far as he did (reckoned: 1.9 tics)
	// 3
	const LX_NOD_EVERY = 1400;      // 40 s between two
	const LX_TOUGH = 300;           // health it began with
	const LX_FAR_KILL = 900.0;
	// 4
	const LX_LOOK = 1;              // a look at you of his own accord
	const LX_HURT = 2;              // you were hit and he does not see by what
	const LX_LOAD = 3;              // you load
	const LX_NODS = 4;
	const LX_GAP = 35;
	const LX_AGAIN = 140;           // the same by another (YaPB: 3 to 4 s)
	// 5
	const LX_DREAD = 768.0;
	const LX_SLOW = 9.5;            // units a tic: Doom's walk is 8.3, its run 16.6
	// 7
	const LX_STOOD = 53;            // tics you have stood (ReGameDLL: 1 to 3 s)
	const LX_LATELY = 350;          // tics a fight makes the place a bad one
	const LX_GUARD = 525;           // his gun is up there no longer than this
	const LX_REACH = 192.0;         // no further from you than this (ReGameDLL: 250)
	const LX_OUT = 224.0;           // one who comes by that way is looked for this far outside it
	const LX_ASK_FOR = 280;         // tics all his looking may take
	// 8
	const LX_LONG = 600.0;          // (ReGameDLL: 750, but his sight ends at 1024)
	const LX_KNEE_FOR = 350;

	// 1
	double lxYawV, lxPitV, lxYawAt, lxPitAt, lxYawTo, lxPitTo; Actor lxOf;
	// 2, 5, 7: his gun up with no foe
	bool lxGunUp; double lxUpYaw, lxUpPit; int lxUpTic, lxAimTic;
	// 3
	Actor lxOnMe; int lxOnMeTic;
	int lxNodAt, lxNodNext;
	// 4
	int lxKind, lxKindTic;
	// 5
	Actor lxWho;                    // the nearest awake one that neither of you sees; null, too, when you see any
	Vector3 lxYouWas; bool lxYouSet; double lxGoes;      // how fast you really go, a second's mean
	int lxCreepTic; bool lxCreep;
	// 6: the last few shots he has rolled for
	Actor lxShot[16]; int lxShotYes[16]; int lxShotAt;
	// 7
	bool lxSpotOn, lxSpotThere; Vector3 lxSpot, lxWatchAt; int lxSpotNext, lxSpotTill;
	// 8
	bool lxKnee; Actor lxKneeOf; int lxKneeTill, lxKneeNext, lxKneeTic, lxSteady;
	int nLxSwing, nLxStill, nLxNod, nLxHush, nLxCreep, nLxDive, nLxCaught, nLxCover, nLxKnee;

	void LxCounts()
	{
		Console.Printf("RSQCO ALIVE marine %d: swings %d, tics his gun floated %d, nods %d, signals kept back %d, crept %d, dived %d, caught %d, cover beside you %d, knees %d",
			mate, nLxSwing, nLxStill, nLxNod, nLxHush, nLxCreep, nLxDive, nLxCaught, nLxCover, nLxKnee);
	}

	// ------------------------------------------------------------------------------------------------ 1: his gun has weight (marine.zs Fight)
	// yaw, pit: where it should point. A spring with a speed of its own each way
	const LX_HEAVY = 0;
	void LxSwing(double yaw, double pit)
	{
		double dy = DeltaAngle(aimYaw, yaw), dp = pit - aimPitch;
		// (NO WEIGHT IN A FIGHT SINCE 2026-12-28 13:50: a quarter turn took 17 tics with it and 12 without, and nothing new may make him slower to the first shot)
		if (!KxOn() || duelOn || LX_HEAVY == 0)
		{
			// (as marine.zs had it)
			aimYaw += clamp(dy * VIEW_PART, -VIEW_MAX, VIEW_MAX);
			aimPitch += clamp(dp * VIEW_PART, -VIEW_MAX * 0.5, VIEW_MAX * 0.5);
			lxOf = null; lxYawV = 0; lxPitV = 0;
			return;
		}
		// (something else has put his aim somewhere since: it starts from rest)
		if (aimYaw != lxYawAt || aimPitch != lxPitAt) { lxYawV = 0; lxPitV = 0; lxOf = null; }
		double ry = 0, rp = 0;
		if (lxOf == foe)
		{
			ry = DeltaAngle(lxYawTo, yaw); rp = pit - lxPitTo;
			if (abs(ry) > 3.0) ry = 0;                              // (another part of it, or it was put somewhere: that is no pace)
			if (abs(rp) > 3.0) rp = 0;
		}
		else if (abs(dy) > 45.0) nLxSwing++;
		lxOf = foe; lxYawTo = yaw; lxPitTo = pit;
		lxYawV = LxPush(lxYawV, dy * LX_PULL - (lxYawV - ry * LX_WITH) * LX_BRAKE, VIEW_MAX);
		lxPitV = LxPush(lxPitV, dp * LX_PULL_UP - (lxPitV - rp * LX_WITH) * LX_BRAKE_UP, VIEW_MAX * 0.5);
		aimYaw += lxYawV; aimPitch += lxPitV;
		lxYawAt = aimYaw; lxPitAt = aimPitch;
	}
	// a tic of it: up to speed no quicker than LX_START, but he brakes as hard as he must, or he would run past it
	private double LxPush(double v, double by, double most)
	{
		if (v * by >= 0) by = clamp(by, -LX_START, LX_START);
		return clamp(v + by, -most, most);
	}

	// ------------------------------------------------------------------------------------------------ once a tic (marine.zs Wear, before his body is posed)
	void LxWear()
	{
		int now = level.maptime;
		// (a game loaded: nobody has claimed his spot for him, and no search is under way. He stands on where he is, and looks again)
		if (!lxSame) { lxSame = true; lxSpotOn = false; lxSpotThere = false; lxAsks = false; lxSkId = 0; lxSpotNext = min(lxSpotNext, now + 53); }
		if (!KxOn() || duelOn || leader == null || body == null || !SgFit() || InRoom())          // (the Break Room's fighters are not his to fight)
		{
			LxSpotOff(); LxAsksOff(); lxKnee = false; lxGunUp = false; lxCreep = false; lxWho = null; lxNodAt = 0; lxYouSet = false;
			return;
		}
		LxKnows();
		LxNods();
		LxCover();
		LxKneel();
		if (lxKnee) wantGesture = 5;                            // (the knee of the man who is DOWN, his head up and his gun at his shoulder: body.zs)
		LxGun();
	}

	private void LxKnows()
	{
		int now = level.maptime;
		// (your speed is taken from you every tic by the headset's walking: what counts is where you were. squad.zs)
		double went = lxYouSet ? (leader.pos.xy - lxYouWas.xy).Length() : 0.0;
		lxYouWas = leader.pos; lxYouSet = true;
		if (went > 64.0) went = 0;                              // (put somewhere)
		lxGoes += (went - lxGoes) * 0.1;
		if (((now + born) % BN_SENSE) == 5)
		{
			lxWho = null;
			bool seen = foe != null;
			double near = LX_DREAD, close = 400.0;
			Actor who = null;
			for (int i = 0; i < bnWho.Size(); i++)
			{
				Actor mo = bnWho[i];
				if (mo == null || !Hostile(mo)) continue;
				double far = Distance2D(mo);
				if (bnSeeYou[i] != 0 || bnSeeHim[i] != 0) seen = true;
				else if (far < near) { near = far; who = mo; }
				if (mo.target == self && bnSeeHim[i] != 0 && far < close) { close = far; lxOnMe = mo; lxOnMeTic = now; }
			}
			if (!seen) lxWho = who;
		}
		if (foe != null) lxWho = null;
		// 5: you walk, and it is near
		bool can = foe == null && lxGoes < LX_SLOW && !staying && !InHall() && !RetreatOn() && sqRole == 0;
		if (can && lxWho != null && lxGoes > 0.8) { if (!lxCreep) nLxCreep++; lxCreep = true; lxCreepTic = now; }
		else if (!can || now > lxCreepTic + 53) lxCreep = false;
	}

	// ------------------------------------------------------------------------------------------------ 2: his gun up, and never quite still
	private void LxGun()
	{
		int now = level.maptime;
		bool other = KxWatches() || foe != null;
		// (his aim goes on from where his gun really is: Fight and KxWatch take it from the way he stands, and it would jump)
		if (other && lxUpTic == now - 1 && lxUpTic > 0) { aimYaw = lxUpYaw; aimPitch = lxUpPit; if (body.aiming && !SqAims() && !testAim) { body.aimYaw = aimYaw; body.aimPitch = aimPitch; } }
		if (other) lxAimTic = now;
		lxGunUp = !other && (lxCreep || lxSpotThere) && body.armed && !body.aiming && !SgGunDown() && !body.shotOn && !idOn && !idGun && !bmOn && !fvOn && ackTics <= 0;
		if (lxGunUp)
		{
			if (lxUpTic != now - 1)
			{
				bool had = lxAimTic > 0 && lxAimTic == now - 1;
				lxUpYaw = had ? aimYaw : body.chestYaw; lxUpPit = had ? aimPitch : 20.0;
			}
			lxUpTic = now;
			// where you look, a little down; at his cover, the way in
			double yaw = leader.angle, pit = 12.0;
			if (lxSpotThere)
			{
				Vector3 d = lxWatchAt - (pos + (0, 0, 38.0));
				yaw = atan2(d.y, d.x); pit = clamp(-atan2(d.z, d.xy.Length()), -20.0, 20.0);
			}
			// NEVER AT YOU: past you on the side it is on, and on its way across you at the floor
			double you = AngleTo(leader), off = DeltaAngle(you, yaw);
			if (abs(off) < 35.0) yaw = you + (off >= 0 ? 35.0 : -35.0);
			if (abs(DeltaAngle(you, lxUpYaw)) < 25.0) pit = 45.0;
			lxUpYaw += clamp(DeltaAngle(lxUpYaw, yaw) * 0.2, -6.0, 6.0);
			lxUpPit += clamp((pit - lxUpPit) * 0.3, -6.0, 6.0);
			body.aiming = true; body.aimYaw = lxUpYaw; body.aimPitch = lxUpPit;
			if (now >= sgYouEnd) wantLook = lxSpotThere ? lxWatchAt : pos + (cos(yaw) * 256.0, sin(yaw) * 256.0, 38.0);
		}
		// not while there is anything to shoot at, nor in the kick of a shot
		if (!body.aiming || testAim || (foe != null && !SqAims()) || body.kickTics > 0 || kxExtra > 0) return;
		// (YaPB: two waves of 11 and 28 seconds, 2 degrees. That is a view; at the end of a barrel an arm's length off it is far too much, and too slow to be seen)
		double at0 = now + born * 7 + mate * 37;
		body.aimYaw += sin(at0 * 0.94) * 0.2 + sin(at0 * 3.1 + 50.0) * 0.12;
		body.aimPitch += sin(at0 * 0.61 + 120.0) * 0.18 + sin(at0 * 4.3) * 0.1;
		nLxStill++;
	}

	// ------------------------------------------------------------------------------------------------ 3: a nod
	// (handler.zs WorldThingDied, asked of Rip) one of them is dead. by: what it was hit with
	void LxKill(Actor mo, Actor by)
	{
		int now = level.maptime;
		if (!KxOn() || leader == null || hand == null || mo == null || !mo.bIsMonster || mo.bFriendly || mo.bBoss || duelOn || against || InHall() || now < lxNodNext) return;      // (a boss: signals.zs SgBig)
		// WAS IT YOURS? With His Kills Are Yours on, a hit of his has your name on it too (hall.zs HitBy): so not by what is his, nor
		// while one of them has shot missiles just now or has his disc out, and only with a trigger of yours just pulled
		if (mo.target != leader || now > max(sgRlPull[0], sgRlPull[1]) + 70) return;
		if (by != null)
		{
			String kind = by.GetClassName() .. "";
			if (kind.Left(5) ~== "RSQCO") return;
		}
		bool good = mo.SpawnHealth() >= LX_TOUGH || leader.Distance2D(mo) > LX_FAR_KILL;
		for (int i = -1; i < hand.mates.Size(); i++)
		{
			RSQCO_Marine o = i < 0 ? hand.marine : hand.mates[i];
			if (o == null) continue;
			if (o.roundsOf != null && o.roundsOf.shot == RSQCO_Gun.S_MISSILE && now < o.nextShot + 70) return;
			if (o.nSaw > 0 && now < o.sawNext) return;
			if (mo == o.lxOnMe && now < o.lxOnMeTic + 35) good = true;      // (it was on one of them)
		}
		if (!good) return;
		for (int i = -1; i < hand.mates.Size(); i++)
		{
			RSQCO_Marine o = i < 0 ? hand.marine : hand.mates[i];
			if (o == null || !o.KxOn() || !o.SgFit() || o.lxNodAt != 0 || o.Distance2D(leader) > IDLE_NEAR || !o.BnSeesHim(mo)) continue;
			o.lxNodAt = now + random[rsqcolook](53, 80);        // (ReGameDLL: 2 to 3 s; a nod may come sooner than a word)
			lxNodNext = now + 175;                              // (...and when it is given, a long time: LxNods)
			return;
		}
	}
	private void LxNods()
	{
		int now = level.maptime;
		if (lxNodAt == 0 || now < lxNodAt) return;
		if (now > lxNodAt + 70) { lxNodAt = 0; return; }        // (the moment has gone)
		if (!sgSees || Distance2D(leader) < SG_NEAR || BnBand() >= 2 || BnCover() || RetreatOn() || lxKnee) return;
		if (foe != null && Distance2D(foe) < SH_BUSY * 2.0) return;
		if (now < hurtTic + 35 || now < sgSnapEnd || now < sgNodEnd || sgBigTic != 0 || now < sgOverEnd || sgRestOn != null) return;
		// (his hand up for yours, his salute, a pose, a wave say more than a nod does: five.zs, pose.zs, idle.zs, bump.zs)
		if (fvOn || Saluting() || psOn || idOn || idGun || bmOn || body.shotOn || (mate == 0 && fvPeak >= FV_HARD && fvQuiet > 35)) return;
		if (!LxMay(LX_NODS)) return;
		SgNod();
		nLxNod++; lxNodAt = 0;
		if (hand != null && hand.marine != null) hand.marine.lxNodNext = now + LX_NOD_EVERY;
		Say("ALIVE a good one of yours: a nod");
	}

	// ------------------------------------------------------------------------------------------------ 4: one at a time
	// (signals.zs) may he turn to you now? Yes: then it is his. Always yes for a man alone
	bool LxMay(int what)
	{
		if (!KxOn() || hand == null || hand.mates.Size() == 0) return true;
		int now = level.maptime;
		for (int i = -1; i < hand.mates.Size(); i++)
		{
			RSQCO_Marine o = i < 0 ? hand.marine : hand.mates[i];
			if (o == null || o == self || o.isDown) continue;
			int ends = max(max(o.sgSnapEnd, o.sgNodEnd), o.sgYouEnd);
			bool busy = (ends > 0 && now < ends + LX_GAP) || o.sqArm > 0 || o.fvOn || o.sgRet == SG_CALL;
			if (busy || (o.lxKind == what && now < o.lxKindTic + LX_AGAIN)) { nLxHush++; return false; }
		}
		lxKind = what; lxKindTic = now;
		return true;
	}

	// ------------------------------------------------------------------------------------------------ 5: you creep
	// (marine.zs Think) top: how fast he would come after you. A little faster than you go, so he never falls behind; too far back he comes as ever
	double LxGait(double top, double gap, bool sees)
	{
		if (!lxCreep || !KxOn() || !sees || heDown || hunting || duelOn || gap > HOLD_OUT + 64.0) return top;
		return min(top, clamp(lxGoes * 1.15 + 0.5, 3.0, 10.0));
	}

	// ------------------------------------------------------------------------------------------------ 6: how much warning
	// (marine.zs Dodge) a shot is on its way to him and gets there in so many tics. Does he get out of its way? Rolled once for each
	bool LxDives(Actor mi, double left)
	{
		if (mi != null && TsDucks(mi, left)) return false;      // (behind his cover, or one step from it: tacsquad.zs)
		if (!KxOn() || mi == null) return true;
		for (int i = 0; i < 16; i++) if (lxShot[i] == mi) return lxShotYes[i] != 0;
		// (YaPB's steps, 150, 250 and 400 ms: 5, 9 and 14 tics. He looks every fourth tic from 18 on, so what comes from afar is first seen at 15 to 18; from 13 on it counts as that)
		double odds = left <= 5.0 ? 0.05 : left <= 9.0 ? 0.2 : left < 13.0 ? 0.5 : 0.92;
		odds *= (0.6 + 0.4 * kxHow) * PeOf(0.75, 1.15, 0.85, 1.0);
		if (duelOn) odds += 0.1 * RvMood();                     // (he has lost two running: more awake. rival.zs)
		bool yes = frandom[RSQCO_Move](0.0, 1.0) < odds;
		lxShot[lxShotAt] = mi; lxShotYes[lxShotAt] = yes ? 1 : 0;
		lxShotAt = (lxShotAt + 1) % 16;             // (four were too few: with five imps' shots on their way each was rolled again and again)
		if (yes) nLxDive++; else { nLxCaught++; Say(String.Format("ALIVE %.0f tics' warning of %s: too late", left, mi.GetClassName())); }
		return yes;
	}

	// ------------------------------------------------------------------------------------------------ 7: you stop in a bad place
	private void LxSpotOff()
	{
		if (!lxSpotOn) return;
		lxSpotOn = false; lxSpotThere = false;
		if (!tsOn && sqRole == 0) TsFree();                     // (else what he has claimed is another place)
	}
	private void LxAsksOff()
	{
		if (!lxAsks) return;
		if (lxSkId > 0) RSQCO_Tac.StopSpot();
		lxAsks = false; lxSkId = 0;
	}
	// (place.zs WsAtEase) how far from you he may stand at ease: as far as he follows, or as far as his cover may be
	double LxFar() { return lxSpotOn ? max(HOLD_OUT, LX_REACH + 24.0) : HOLD_OUT; }
	// place.zs has a place for him at ease (WsAtEase): it walks him there, holds him, and lets go when you move, when he can not see you, when a fight begins.
	// This only gives it a better one. WHAT HE LOOKS FOR, the first that is there:
	//   against the likeliest way in   a spot it does not see, with a step to where he sees it (a pillar, a corner, a crate)
	//                                  else BESIDE it: one who comes along outside does not see him till he is through, and he has his gun on it. Any room with a way in has that
	//   against the second likeliest   the same two
	//   against what is out there      (no way in is known, or none of it was to be had) his shoulder to a wall or a corner on that side
	private void LxCover()
	{
		int now = level.maptime;
		if (lxSpotOn)
		{
			if ((hurtTic > 0 && hurtTic >= now - 1) || lxGoes > 3.0) wsEase = false;      // (hit there: it is no cover. Or you go: in the headset wsStill does not see that)
			if (!wsEase || (wsEaseAt - lxSpot.xy).Length() > 1.0 || foe != null || sqRole != 0 || staying || tsOn || now > lxSpotTill) { LxSpotOff(); return; }
			if (!lxSpotThere && (pos.xy - lxSpot.xy).Length() < 14.0) { lxSpotThere = true; nLxCover++; }
			return;
		}
		if (lxAsks) { LxSeekOn(); return; }
		if (((now + born + mate * 3) % 9) != 8 || now < lxSpotNext || wsStill < LX_STOOD || lxGoes > 1.0) return;
		bool late = lastFoeTic > 0 && now < lastFoeTic + LX_LATELY;
		if (foe != null || (lxWho == null && !late) || tsOn || !SqFree() || InHall() || RetreatOn() || mwWhy != 0 || mxGo != 0 || body.shotOn || fvOn || idOn) return;      // (mxGo: he is off to look round a corner, sharpmind.zs)
		if (Distance2D(leader) > LX_REACH + 24.0) return;       // (he is still on his way to you)
		let p = SqPlan();
		if (p == null || p.Fighting() || p.job != 0 || p.doorOn || p.tsWatchOn || !hand.TacReady() || !hand.CoverOn() || hand.tac == null) return;
		lxSpotNext = now + 175;
		LxWays();
		lxAsks = true; lxTry = 0; lxSkId = 0; lxAskAt = now; lxAskTill = now + LX_ASK_FOR;
	}
	// the two likeliest ways in: those nearest to what is out there, or to where the last one was. And what he asks of each, in order
	transient bool lxSame, lxAsks; transient int lxSkId, lxTry, lxAskAt, lxAskTill, lxSkRoom;
	transient Array<int> lxTryG, lxTryK;                        // the gate, -1 none; 0 hidden from it, 1 beside it, 2 a wall against what is out there
	transient Vector3 lxSkWay, lxSkFrom;
	private void LxWays()
	{
		lxTryG.Clear(); lxTryK.Clear();
		lxSkRoom = RSQCO_Tac.AreaAt(leader.pos);
		lxSkFrom = lxWho != null ? lxWho.pos : foeAt;
		int best[2]; double least[2];
		for (int k = 0; k < 2; k++) { best[k] = -1; least[k] = 100000.0; }
		for (int i = 0; lxSkRoom >= 0 && i < 24; i++)
		{
			int g = RSQCO_Tac.AreaGate(lxSkRoom, i);
			if (g < 0) break;
			Vector3 q = RSQCO_Tac.GatePos(g);
			double you = (q.xy - leader.pos.xy).Length();
			if (you < 96.0) continue;                           // (you stand in it)
			double w = (q.xy - lxSkFrom.xy).Length() * 0.6 + you * 0.4;
			if (w < least[0]) { least[1] = least[0]; best[1] = best[0]; least[0] = w; best[0] = g; }
			else if (w < least[1]) { least[1] = w; best[1] = g; }
		}
		for (int k = 0; k < 2; k++)
		{
			if (best[k] < 0) continue;
			lxTryG.Push(best[k]); lxTryK.Push(0);
			lxTryG.Push(best[k]); lxTryK.Push(1);
		}
		lxTryG.Push(-1); lxTryK.Push(2);
	}
	// the next of them is asked. False: there is no asking that one
	private bool LxAsk1()
	{
		int g = lxTryG[lxTry], what = lxTryK[lxTry];
		int want = RSQCO_Tac.COVERED | RSQCO_Tac.FREE | RSQCO_Tac.NOHURT | RSQCO_Tac.ASKS;
		double lo = 0, hi = 100000.0;
		Vector3 way = lxSkFrom;
		if (g >= 0) { way = RSQCO_Tac.GatePos(g); lo = 96.0; hi = 1400.0; want = want | RSQCO_Tac.SEES; }
		// (there is no monster to hide from yet: the eyes of one who would stand there)
		Vector3 eye = way;
		if (what == 1)
		{
			double far;
			[eye, far] = RSQCO_Tac.GateOut(g, lxSkRoom, LX_OUT);
			if (far < 64.0) return false;                       // (it turns off at once outside)
			want = want | RSQCO_Tac.BESIDE;
		}
		TsUp();
		RSQCO_Tac.SpotLane(leader.pos, 56.0);
		RSQCO_Tac.SpotEye(eye, 42.0);
		lxSkWay = way;
		lxSkId = RSQCO_Tac.BeginSpot(self, leader.pos, LX_REACH, want, way, lo, hi, 56.0);
		return lxSkId > 0;
	}
	// (tacmind.zs SpotAsks) would he stand there? Not in your sight, nor in front of your gun, nor across your way, nor in a doorway, nor where you do not see each other;
	// and a straight walk. (Asked of each that would do: it was asked of the one that was found, and that was the same one every time)
	bool LxLikes(Vector3 s)
	{
		if (leader == null) return false;
		if (abs(DeltaAngle(leader.angle, atan2(s.y - leader.pos.y, s.x - leader.pos.x))) < 32.0 || abs(s.z - leader.pos.z) > MaxStepHeight) return false;
		if (WsInLine(s.xy, WS_LINE_OUT) >= 0 || WsCross(leader.pos.xy, pos.xy, s.xy) >= 4.0 || !Walkable(s, leader.pos) || WsThroat(s.xy)) return false;
		return RSQCO_Tac.Clear(s + (0, 0, 38.0), leader.pos + (0, 0, 38.0)) && RSQCO_Tac.Straight(self, pos, s);
	}
	private void LxSeekOn()
	{
		int now = level.maptime;
		let p = SqPlan();
		if (foe != null || tsOn || sqRole != 0 || staying || wsStill < LX_STOOD || mxGo != 0 || now > lxAskTill || p == null || p.Fighting() || !hand.TacReady()) { LxAsksOff(); return; }
		if (lxSkId == 0)
		{
			if (now < lxAskAt || p.tsSkBy != null || RSQCO_Tac.SpotBusy()) return;      // (another's question first)
			if (lxTry >= lxTryG.Size()) { lxAsks = false; lxSpotNext = now + 105; return; }
			if (!LxAsk1()) { lxSkId = 0; lxTry++; }
			return;
		}
		int n, kind; Vector3 s, st, way = lxSkWay;
		[n, s, kind, st] = RSQCO_Tac.StepSpot(lxSkId);
		if (n == 0) return;
		lxSkId = 0;
		if (n == -2) { lxAskAt = now + 5; return; }             // (another question came between: the same again, soon)
		if (n != 1) { lxTry++; return; }
		lxAsks = false;
		lxSpotNext = now + 53;
		if (!LxLikes(s)) return;                                // (you have turned since)
		if (!TsClaim(s, LX_GUARD)) { TsFree(); return; }
		lxSpotOn = true; lxSpotThere = false; lxSpot = s; lxSpotTill = now + LX_GUARD; lxSpotNext = now + LX_GUARD;
		// his gun: on the way in, or on the corner he would step round to see it
		lxWatchAt = way + (0, 0, 36.0);
		if ((st.xy - s.xy).Length() > 4.0)
		{
			Vector2 on = way.xy - st.xy;
			if (on.Length() > 1.0) lxWatchAt = (st.xy + on.Unit() * 64.0, s.z + 36.0);
		}
		wsEase = true; wsEaseAt = s.xy; wsLost = 0; wsEaseNext = now + LX_GUARD;
		static const String HOW[] = { "out of sight of the way in", "beside the way in", "a wall against it" };
		Say(String.Format("ALIVE you have stopped: cover beside you, %.0f off, %s at %.0f %.0f", (s.xy - pos.xy).Length(), HOW[lxTryK[lxTry]], way.x, way.y));
	}

	// ------------------------------------------------------------------------------------------------ 8: a knee
	private bool LxMayKneel()
	{
		int now = level.maptime;
		// (KxPlants: it is after you, nothing is after him, he has not been hit)
		if (foe == null || foe == leader || foeSeen < now - 2 || !KxPlants() || !OnFloor() || vel.xy.Length() > 1.0 || Distance2D(foe) < LX_LONG || sqRole != 0 || kxBlind) return false;
		if (BnCover() || BnBand() >= 3 || RetreatOn() || holdFire || !SqFit() || mwWhy != 0 || body.shotOn || now <= flankTic + 35 || nadeWind > 0) return false;
		let g = Gun();
		return g != null && g.shot == RSQCO_Gun.S_HITSCAN && g.pellets < 2;
	}
	private void LxKneel()
	{
		int now = level.maptime;
		bool may = LxMayKneel();
		if (lxKnee)
		{
			// (nothing more: his box is as tall as he is again the tic after next, tacsquad.zs TsRise)
			if (!may || now > lxKneeTill) { lxKnee = false; lxKneeNext = now + 175; lxSteady = 0; return; }
			TsLowNow(); lxKneeTic = now;
			return;
		}
		lxSteady = may ? lxSteady + 1 : 0;
		if (lxSteady < 18 || now < lxKneeNext || foe == lxKneeOf) return;
		lxKneeOf = foe;                                         // (once for each of them)
		if (!KxOdds(0.5)) return;
		// would he see it from down there?
		if (!WsRay(pos + (0, 0, 20.0), foe.pos + (0, 0, foe.height * 0.55), false)) return;
		lxKnee = true; lxKneeTill = now + LX_KNEE_FOR; lxKneeTic = now;
		TsLowNow();
		nLxKnee++;
		Say(String.Format("ALIVE a knee for a long shot, %.0f", Distance2D(foe)));
	}
	// (marine.zs Fight) how high he aims from: his gun is lower on a knee, and a shot leaves the gun by the angles reckoned here
	double LxEye()
	{
		if (lxKneeTic == 0 || level.maptime > lxKneeTic + 14 || body == null || !body.armed) return 38.0;
		return clamp(body.muzzle.z - pos.z, 14.0, 38.0);
	}
}
