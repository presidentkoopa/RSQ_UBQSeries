"""THE SNAP-TURN FIXES (2026-12-12 code read) as zs_port patches on the pinned port (tools/lib/bd22_pinned/, zs_port.read).
Applied by build.py after its own patches; names before tools/lib/ownname.py (RSQB_ / rsqb_). GENERATED from the committed
files by the 2026-12-12 fixer (each patch: a few lines of the pinned text, then the same with the fix in); edit the
committed zscript and regenerate, or edit a patch here, and rebuild.
  rsvr/melee.zs  A SNAP TURN SWINGS NOTHING (BD22 VR Reloaded rsvr/melee.zs / RSQ Melee club.zs rule): every yaw step owes
                 one arrival, re-seeded through TURN_LAG and on a stale arrival; the throw history (tOk) wiped with it; the
                 step counted two ways (TurnSteps: YawLedger's yaw ledger -- a sample's body yaw and the live yaw, each
                 step once, at any frame rate; RSQ Wheel's hand-back in its own tic -- and the hands' frame turning by
                 vr_snapTurn); an arrival read off the hand's place, the hand-back given one more lag tic (round 4).
  rsq/fists.zs   A SNAP TURN IS NOT A PUNCH: the yaw rule (tYaw / tOwed), and the frame-turn rule (RSQ_Fists.FrameTurned:
                 both hands' places turning round the body together, as RSVR_HandSync's render-time offsets do after a
                 snap: rig round 3b, a punch from both hands 1 tic after every snap at 90 / 72 Hz)."""

MELEE = [
    ('''			havePrev = true;
''',
     '''			havePrev = true;
			return;
		}

		// 2026-12-12 code read: A SNAP TURN SWINGS NOTHING (BD22 VR Reloaded's rsvr/melee.zs rule, from RSQ Melee club.zs, rig
		// /home/claude/proof/snapfire and /home/claude/proof/combined; this copy had not had it). The F7 note above holds
		// only when the hand sample and the body pose beside it come from the same frame. They do not on a snap: QuestZDoom
		// writes the hands only when it renders, and the hand reaches this reader through two events a tic each, so the
		// turn arrives up to TURN_LAG tics after the body's yaw step, later still when no frame lands between (a stale
		// pose). Every yaw step (a snap, RSQ Wheel handing one back the next tic, a teleport's facing) OWES one arrival: a
		// step re-seeds, as does every sample through TURN_LAG tics after it (a lag tic the blade moved pays one); what is
		// still owed at the lag's last tic (one at least if the blade did not move on it) is paid by the next tics it moves,
		// each re-seeding, within TURN_WAIT.
		Vector3 relNow = BodyFrame(mo, bout);
		bool reseed = false;
		// 2026-12-12 code read (combined rig round 4, lo 22, BD22 VR Reloaded's axe, this file's twin: 2/20, 1/20 turns at
		// 90 / 72 Hz still struck, each exactly 3 tics after the Wheel's hand-back, after the last re-seed): ONE ARRIVAL CAME
		// IN TWO TICS. The hands' heading comes back a
		// tic before their place does (rig: RSQ Wheel's "hands 45.0 45.0" at t28432, SFP POSE's step at t28433), so the
		// heading alone turned the blade round the hand on the lag's last tic and paid the hand-back's debt, and its place
		// arrived the tic after the lag as a 9.4-unit swing. An arrival is now read off the HAND's place in the body frame
		// (a turn of the tracking space moves it; a wrist turning the blade does not), and the hand-back -- a step while one
		// is still owed -- or a snap the live yaw showed before any sample (turnLate) gets one more lag tic, the measured lag.
		Vector3 handNow = BodyFrame(mo, fH);
		bool movedNow = (handNow - prevHandRel).Length() >= STILL_UNITS;
		prevHandRel = handNow;
		// 2026-12-12 code read (combined rig round 3, lo 22: BD22 VR Reloaded's axe (this file's twin) + RSQ Wheel open, 20/40 snaps at 90 and 72 Hz an
		// AxeAttack on the dummy the tic after the Wheel's hand-back, and no re-seed logged): the step was read only off the
		// sample's body yaw, and RSQ_PoseHandler takes that in NetworkProcess, at the START of a tic -- before the snap
		// reaches the pawn and after the Wheel (wr_TurnBack, ordered last) handed the last one back. A snap the Wheel hands
		// back in its own tic is never in any sample: every byaw read the same, while the frame drawn in between turned the
		// hands. TurnSteps counts the steps between the samples too (the live yaw at the last Tick: each side of it a step),
		// and, read by no yaw at all (a hand-back ordered before this handler), the hands' own frame turning by a snap.
		bool pending = mo.Level.maptime <= turnLagTo || (turnStale && mo.Level.maptime <= turnTo);
		int steps = TurnSteps(mo, pending);
		TurnMark(mo);
		if (steps > 0)
		{
			turnOwed = min((pending ? turnOwed : 0) + steps, 3);
			turnLagTo = max(pending ? turnLagTo : 0, mo.Level.maptime + TURN_LAG + ((pending || turnLate) ? 1 : 0));
			turnStale = false;
			reseed = true;
		}
		else if (mo.Level.maptime <= turnLagTo)
		{
			if (movedNow && turnOwed > 0)
				turnOwed--;
			if (mo.Level.maptime == turnLagTo)
			{
				if (!movedNow)
					turnOwed = max(turnOwed, 1);
				turnStale = turnOwed > 0;
				turnRel = handNow;	// round 4: the hand, as movedNow
				turnTo = mo.Level.maptime + TURN_WAIT;
			}
			reseed = true;
		}
		else if (turnStale)
		{
			if (mo.Level.maptime > turnTo)
			{
				turnStale = false;
				turnOwed = 0;
			}
			else if ((handNow - turnRel).Length() >= STILL_UNITS)
			{
				turnRel = handNow;
				if (--turnOwed <= 0)
				{
					turnStale = false;
					turnOwed = 0;
				}
				reseed = true;
			}
		}
		prevByaw = pByaw;
		if (reseed)
		{
			prevIn = bin; prevH = fH;
			prevOut = bout;
			prevPos = mo.pos;
			prevRel = relNow;
			prevRelIn = BodyFrame(mo, bin);
			prevStamp = pStamp;
			swingTics = 0;
			calmTics = 0;
			// and the throw's own hand history (ThrowSample, read on a let-go): a turn in it is no throw speed
			for (int t = 0; t < TWIN; t++)
				tOk[t] = false;
''', 1),
    ('''		{
			prevIn = bin; prevH = fH;
			prevOut = bout;
			prevPos = mo.pos;
			prevRel = BodyFrame(mo, bout);
			prevRelIn = BodyFrame(mo, bin);
			prevStamp = pStamp;
''',
     '''		{
			prevIn = bin; prevH = fH;
			prevOut = bout;
			prevPos = mo.pos;
			prevRel = BodyFrame(mo, bout);
			prevRelIn = BodyFrame(mo, bin);
			prevStamp = pStamp;
			prevByaw = pByaw;
			prevHandRel = BodyFrame(mo, fH);
			TurnMark(mo);
''', 1),
    ('''		if (lockKeep > 0 && lockRing && lockTarget)
			lockRing.SetOrigin(RSVR_AxeLock.Above(lockTarget), true);
''',
     '''		if (lockKeep > 0 && lockRing && lockTarget)
			lockRing.SetOrigin(RSVR_AxeLock.Above(lockTarget), true);
		YawLedger(mo);	// 2026-12-12 code read (round 4): every tic, the blade ready or not (TurnSteps)
''', 1),
    ('''		struck.Clear();
	}

''',
     '''		struck.Clear();
	}

	// 2026-12-12 code read (combined rig round 3, lo 22; Tick's snap-turn rule): EVERY YAW STEP, EITHER WAY, INCLUDING ONE
	// UNDONE IN ITS OWN TIC. The sample's body yaw (pByaw) is the pawn's angle when RSQ_PoseHandler's event is processed,
	// at the start of a tic: a snap lands after it, and RSQ Wheel's hand-back (wr_TurnBack, ordered last) undoes the snap
	// before the next one -- so with the ring up no sample ever showed a step, while QuestZDoom's frames drawn in between
	// still turned the hands by the snap and back. Read three ways, the most steps any of them saw:
	//   1. the samples' body yaw, as before (a step between two samples);
	//   2. the pawn's LIVE yaw at the last Tick, between that tic's sample and this one: a step each side of it (the snap
	//      before it, the hand-back after it: two steps, two hand arrivals). Without the Wheel the snap is one step and the
	//      next sample already carries it, so 1 and 2 agree;
	//   3. no yaw at all (a hand-back that ran before this handler hides the snap from every pawn read): both hands' frame
	//      yaw (the pose's F) and both hands' places round the body turning by vr_snapTurn (within FRAME_TOL) in one sample
	//      -- the tracking space turning, which no arm does -- counted only when no turn is already owed (the arrival of a
	//      turn already counted turns the hands the same way).
	// 2026-12-12 code read (combined rig round 4, lo 22 at 8 Hz: 2/9 turns an AxeAttack on the dummy and NO re-seed
	// logged): 1 and 2 needed a sample every tic (2's chain: consecutive stamps). Below ~35 fps the pose events arrive in
	// bunches, a frame's worth on one tic, so 2 never chained and 1 saw no step (the Wheel undoes every one before a sample
	// is taken). 1 and 2 are now one ledger, YawLedger, run every tic before anything can return: the pawn's yaw is
	// counted up to where it was at the last Tick, a step to the yaw a sample taken this tic carries (a turn after the last
	// reader: the Wheel's hand-back) and a step to the live yaw (a snap this tic, before this reader). Each step is counted
	// once, whenever samples come; a plain snap is one step (its sample then agrees with the ledger), the Wheel's snap and
	// hand-back two.
	void YawLedger(PlayerPawn mo)
	{
		if (!yawHave)
		{
			yawSeen = mo.angle;
			yawHave = true;
			return;
		}
		int now = mo.Level.maptime;
		let ph = RSQ_PoseHandler.Of(mo, off ? RSQ_Pose.OFF : RSQ_Pose.MAIN);
		if (ph && ph.count > 0 && ph.stamp[0] == now && abs(Actor.DeltaAngle(yawSeen, ph.byaw[0])) >= SNAP_DEG)
		{
			yawSteps = min(yawSteps + 1, 3);
			yawStepAt = now;
			yawSeen = ph.byaw[0];
		}
		if (abs(Actor.DeltaAngle(yawSeen, mo.angle)) >= SNAP_DEG)
		{
			yawSteps = min(yawSteps + 1, 3);
			yawStepAt = now;
			yawLive = true;
		}
		yawSeen = mo.angle;
	}
	void TurnMark(PlayerPawn mo)
	{
		markByaw = pByaw;
		markLive = mo.angle;
		markAt = mo.Level.maptime;
		markStamp = pStamp;
		let m = RSQ_PoseHandler.Of(mo, RSQ_Pose.MAIN);
		let o = RSQ_PoseHandler.Of(mo, RSQ_Pose.OFF);
		markHY = m && o && m.count > 0 && o.count > 0 && m.stamp[0] == pStamp && o.stamp[0] == pStamp;
		if (markHY)
		{
			markHY0 = atan2(m.F.y, m.F.x);
			markHY1 = atan2(o.F.y, o.F.x);
		}
	}

	int TurnSteps(PlayerPawn mo, bool pending)
	{
		int now = mo.Level.maptime;
		int steps = 0;
		turnHow = 0;
		turnLate = false;
		// 1 and 2: the ledger's steps (YawLedger), taken once; older than YAW_KEEP they were the last weapon's
		if (yawSteps > 0 && now - yawStepAt <= YAW_KEEP)
		{
			steps = yawSteps;
			turnHow = 2;
			turnLate = yawLive;
		}
		yawSteps = 0;
		yawLive = false;
		bool chain = markAt == now - 1 && pStamp == markStamp + 1;
		if (steps > 0 || pending || !chain || !markHY)
			return steps;
		let cv = CVar.FindCVar('vr_snapTurn');
		double snap = cv ? cv.GetFloat() : 45.0;
		if (snap <= SNAP_DEG)
			return 0;
		let m = RSQ_PoseHandler.Of(mo, RSQ_Pose.MAIN);
		let o = RSQ_PoseHandler.Of(mo, RSQ_Pose.OFF);
		if (!m || !o || m.count < 2 || o.count < 2 || m.stamp[0] != pStamp || o.stamp[0] != pStamp
			|| m.stamp[1] != markStamp || o.stamp[1] != markStamp)
			return 0;
		double d0 = Actor.DeltaAngle(markHY0, atan2(m.F.y, m.F.x));
		double d1 = Actor.DeltaAngle(markHY1, atan2(o.F.y, o.F.x));
		if (abs(abs(d0) - snap) > FRAME_TOL || abs(d1 - d0) > FRAME_TOL)
			return 0;
		if (!Orbit(m, d0) || !Orbit(o, d0))
			return 0;
		turnHow = 3;
		return 1;
	}

	// the hand's place round the body (its last two samples) turned by d degrees, within FRAME_TOL
	static bool Orbit(RSQ_Pose ph, double d)
	{
		Vector3 a = ph.pos[1] - ph.bod[1];
		Vector3 b = ph.pos[0] - ph.bod[0];
		if (a.xy.Length() < 4 || b.xy.Length() < 4)
			return false;
		return abs(Actor.DeltaAngle(VectorAngle(a.x, a.y), VectorAngle(b.x, b.y)) - d) <= FRAME_TOL;
	}

''', 1),
    ('''	int prevStamp;		// 1.97 F7: the stamp of the sample prevRel was taken from
''',
     '''	int prevStamp;		// 1.97 F7: the stamp of the sample prevRel was taken from
	double prevByaw;	// 2026-12-12 code read: the body yaw of that sample (the snap-turn rule in Tick)
	bool turnStale;		// turns stepped but not yet arrived at the blade (turnOwed of them), waited for until turnTo
	Vector3 turnRel;
	int turnTo, turnLagTo;
	int turnOwed;
	// 2026-12-12 code read (TurnSteps): the last Tick's body yaw of the sample, the pawn's LIVE yaw, its tic and stamp, and
	// both hands' frame yaw (the pose's F) with whether they were read
	double markByaw, markLive, markHY0, markHY1;
	int markAt, markStamp;
	bool markHY;
	int turnHow;		// what the last step was read from (TurnSteps: 2 the yaw ledger, 3 the hands' frame)
	// 2026-12-12 code read (combined rig round 4, lo 22; YawLedger, Tick): the pawn's yaw this hand has counted turns up to,
	// the steps counted and not yet taken, the tic of the last, whether one was the live yaw stepping in this tic (a snap
	// before this reader: its frame comes a tic later than one a sample shows), and the HAND's place in the body frame
	// last tic -- what a turn's arrival is read off
	double yawSeen;
	bool yawHave;
	int yawSteps, yawStepAt;
	bool yawLive, turnLate;
	Vector3 prevHandRel;
''', 1),
    ('''	const HIST = 6;
''',
     '''	const HIST = 6;
	// 2026-12-12 code read: the snap-turn rule (Tick), BD22 VR Reloaded's (rsvr/melee.zs) and RSQ Melee's (club.zs), proven on the rig
	const SNAP_DEG = 10.0;		// a body yaw step this big in a tic is a turn, not an arm
	const STILL_UNITS = 0.5;	// a blade point that moved less than this (about 1.5 cm) did not move: a stale frame
	const TURN_LAG = 2;			// tics the turn takes through the two events to reach the pose
	const TURN_WAIT = 35;		// how long a stale pose's late frame is waited for
	const FRAME_TOL = 3.0;		// 2026-12-12 code read: degrees the hands' frame turn may miss vr_snapTurn by (TurnSteps)
	const YAW_KEEP = 8;			// 2026-12-12 code read (round 4): tics a step YawLedger counted waits to be taken (a frame at 8 Hz is ~4.4)
''', 1),
]

FISTS = [
    ('''		double lu = d.z;
''',
     '''		double lu = d.z;

		// 2026-12-12 code read: A SNAP TURN IS NOT A PUNCH (RSQ Melee's rule, gloves.zs; rig /home/claude/proof/snapfire and
		// /home/claude/proof/combined). The hand is turned into the body's frame by the pawn's angle, but QuestZDoom writes
		// the hand only when it renders: on the snap tic it often still holds the frame drawn before the turn, so in the body
		// frame it swings 45 degrees round (about 15 units: a hook, without RSQ Melee loaded), and back when the late frame
		// lands. Every yaw step (a snap, RSQ Wheel handing one back the next tic, a teleport's facing) starts the history
		// again, and owes one arrival: a step whose tic the hand moved (world axes) paid it (or an earlier step's); what is
		// owed is paid by the next tics the hand moves, each starting the history again, within TURN_WAIT.
		bool restart = false;
		int tNow = mo.Level.maptime;
		if (tHave && abs(Actor.DeltaAngle(tYaw, mo.angle)) >= SNAP_DEG)
		{
			int owed = (tStale && tNow <= tTurnTo) ? tOwed : 0;
			owed++;
			if ((d - tPrevD).Length() >= STILL_UNITS) owed--;
			tOwed = clamp(owed, 0, 3);
			tStale = owed > 0;
			tTurnD = d; tTurnTo = tNow + TURN_WAIT;
			restart = true;
		}
		else if (tStale)
		{
			if (tNow > tTurnTo) { tStale = false; tOwed = 0; }
			else if ((d - tTurnD).Length() >= STILL_UNITS)
			{
				tTurnD = d;
				if (--tOwed <= 0) { tStale = false; tOwed = 0; }
				restart = true;
			}
		}
		tYaw = mo.angle; tPrevD = d; tHave = true;
		if (frameTurned)
			restart = true;	// 2026-12-12 code read: both hands turned round the body by the frame (RSQ_Fists.FrameTurned)
		if (restart)
			count = 0;
''', 1),
    ('''		if (!on)
		{
			count = 0;
			ready = false;
''',
     '''		if (!on)
		{
			count = 0;
			ready = false;
			tHave = false;
			tStale = false;
''', 1),
    ('''
	void Tick(PlayerPawn mo, Vector3 hand, bool on)
''',
     '''
	void Tick(PlayerPawn mo, Vector3 hand, bool on, bool frameTurned = false)
''', 1),
    ('''	int handIdx;			// 0 main, 1 off (set by RSQ_Fists)
''',
     '''	int handIdx;			// 0 main, 1 off (set by RSQ_Fists)
	// 2026-12-12 code read: the snap-turn rule (Tick), RSQ Melee's (gloves.zs)
	const SNAP_DEG = 10.0;	// a body yaw step this big in a tic is a turn, not an arm
	const STILL_UNITS = 0.5;	// a hand that moved less than this (world axes, against the body) did not move: a stale frame
	const TURN_WAIT = 35;	// tics a stale step waits for the frame that turns the hand
	double tYaw;
	Vector3 tPrevD, tTurnD;
	bool tHave, tStale;
	int tOwed, tTurnTo;
''', 1),
    ('''			offH[n].Tick(mo, RSVR_VRHand.OffPos(mo), offFist);
		}
''',
     '''			offH[n].Tick(mo, RSVR_VRHand.OffPos(mo), offFist);
		}
	}

	// 2026-12-12 code read (combined rig round 3b, GNRC 0.9.4 without RSQ Melee: Brass Knuckle in the main hand and the free
	// off fist threw a punch from BOTH hands 1 tic after 10/10 snaps at 90 Hz and 10/10 at 72 Hz, and landed; with the
	// chainsaw in the main hand the off fist 13/20 and 14/20; 0 at 8 Hz). The hands come from RSVR_HandSync's per-frame
	// offsets, turned into the body's frame by the pawn's angle AT RENDER TIME: the first frame drawn after a snap has the
	// pawn turned and the hands not yet, so the next tic both hands' offsets swing round the body by the snap (about 9 units,
	// 9.7 m/s: a jab and a hook), and back when a frame with the hands turned lands. The 12-12 yaw rule below never saw it:
	// on the snap's own tic the world-axis hand (the offset turned by the NEW angle) moved, which paid the step's debt.
	// Read here off the hands themselves, so no yaw and no handler order is involved (RSQ Wheel's hand-back included): both
	// hands' places, in the body's frame, turning round the body by the same angle (TURN_DEG or more, within TURN_TOL of each
	// other) with their distance from it and their height kept (TURN_KEEP) is the frame turning, never a blow -- a blow
	// moves a hand out, in, up or down, and two hooks turn the hands opposite ways. Both hands' histories start again.
	const TURN_DEG = 10.0;
	const TURN_TOL = 3.0;
	const TURN_KEEP = 2.0;
	Vector3 tB0[MAXPLAYERS], tB1[MAXPLAYERS];
	int tBAt[MAXPLAYERS];

	// the angle (degrees) both hands turned round the body this tic, 0 if they did not turn together
	double FrameTurned(PlayerPawn mo, int n, Vector3 h0, Vector3 h1)
	{
		Vector3 b = RSVR_HandSync.Body(mo);
		double c = cos(mo.angle), s = sin(mo.angle);
		Vector3 d0 = h0 - b;
		Vector3 d1 = h1 - b;
		Vector3 r0 = (d0.x * c + d0.y * s, -d0.x * s + d0.y * c, d0.z);
		Vector3 r1 = (d1.x * c + d1.y * s, -d1.x * s + d1.y * c, d1.z);
		bool had = tBAt[n] == level.maptime - 1;
		Vector3 p0 = tB0[n];
		Vector3 p1 = tB1[n];
		tB0[n] = r0;
		tB1[n] = r1;
		tBAt[n] = level.maptime;
		if (!had)
			return 0;
		double a0 = TurnOf(p0, r0), a1 = TurnOf(p1, r1);
		if (abs(a0) < TURN_DEG || abs(a1 - a0) > TURN_TOL)
			return 0;
		return a0;
	}

	// how far round the body a hand's place turned in a tic (degrees); 0 when it did anything else (out, in, up, down)
	static double TurnOf(Vector3 a, Vector3 b)
	{
		double la = a.xy.Length(), lb = b.xy.Length();
		if (la < 4 || lb < 4 || abs(la - lb) > TURN_KEEP || abs(a.z - b.z) > TURN_KEEP)
			return 0;
		return Actor.DeltaAngle(VectorAngle(a.x, a.y), VectorAngle(b.x, b.y));
''', 1),
    ('''			offH[n].handIdx = 1;
			mainH[n].Tick(mo, RSVR_VRHand.HandPos(mo), mainFist);
			offH[n].Tick(mo, RSVR_VRHand.OffPos(mo), offFist);
''',
     '''			offH[n].handIdx = 1;
			// 2026-12-12 code read: both hands' places read once, and whether the frame turned them round the body (FrameTurned)
			Vector3 hm = RSVR_VRHand.HandPos(mo);
			Vector3 ho = RSVR_VRHand.OffPos(mo);
			double turned = FrameTurned(mo, n, hm, ho);
			if (turned != 0 && (mainFist || offFist) && RSQ.PlayerInt(mo, 'rsq_switch_log', 0) > 0)
				Console.Printf("RSQB fists t%d: both hands turned %.1f round the body in a tic (a frame, not a blow): history restarted", mo.Level.maptime, turned);
			mainH[n].Tick(mo, hm, mainFist, turned != 0);
			offH[n].Tick(mo, ho, offFist, turned != 0);
''', 1),
]

PATCHES = {'rsvr/melee.zs': MELEE, 'rsq/fists.zs': FISTS}
