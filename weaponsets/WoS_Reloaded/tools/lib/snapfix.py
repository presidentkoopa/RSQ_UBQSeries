"""THE SNAP-TURN FIXES (2026-12-12 code read) as zs_port patches on the pinned port (tools/lib/bd22_pinned/, zs_port.read).
Applied by build.py after its own patches; names before tools/lib/ownname.py (RSQB_ / rsqb_). GENERATED from the committed
files by the 2026-12-12 fixer (each patch: a few lines of the pinned text, then the same with the fix in); edit the
committed zscript and regenerate, or edit a patch here, and rebuild.
  rsvr/melee.zs  A SNAP TURN SWINGS NOTHING (BD22 VR Reloaded rsvr/melee.zs / RSQ Melee club.zs rule; 2026-12-14 code read,
                 owner: "snap turn still fires melee attacks when snap-turning rapidly"): RSVR_TurnGuard (the end of the file)
                 keeps the yaw steps of the last second (the live yaw every tic; both hands' places turning round the body by
                 vr_snapTurn with no step seen: FrameTurn); each sample's turn is taken out of the blade's speed, the hand's
                 place and the blade's heading apart (no count, no cap); the throw history (tOk) wiped on a turn.
  rsq/fists.zs   A SNAP TURN IS NOT A PUNCH: the same guard turns the fist's history with a turn it explains, and
                 RSQ_Fists.FrameTurned (both hands' places turning round the body together, rig round 3b) restarts it and
                 gives both hands' guards the turn and its undoing."""

MELEE = [
    ('''		return p;
	}
}
''',
     '''		return p;
	}
}

// A RUN OF SNAP TURNS IS NO BLOW (2026-12-14 code read; owner 04:50: "snap turn still fires melee attacks when snap-turning
// rapidly"). RSVR_TurnGuard, one per hand reader, the SAME code in RSQ Melee (RSQML_), BD22 VR Reloaded and the weapon sets
// (RSVR_). Offline replay (no engine): /tmp/snaprun/sim.py, 0 false blows for runs of 3-6 snaps 4-10 tics apart, both ways,
// RSQ Wheel's hand-back, split arrivals, moving hands, 90 Hz to 8 Hz; a jab right after the run still lands.
// WHY THE 12-12 RULES STILL FIRED. They counted: every yaw step OWED one hand arrival, a tic the hand moved PAID one, at
// most 3 owed, and the debt ran out TURN_WAIT tics after the step that set it. A snap is not one arrival, and a move is not
// always one: (1) on a headset the hand is never still, so a hand moving for real on a step's tic "paid" for a turn that
// had not arrived, and the turn then came as a 9-24 unit jump the next tic; (2) QuestZDoom's one-frame lag turns the hands
// out and back (two moves for one step), so the second was read; (3) both hands' frames can come a tic apart, and the
// heading a tic before the place; (4) in a run the next snap's step paid the last one's arrival, or the cap (3) was hit,
// or the 2-tic lag window ended between snaps. Any of these left one arrival read as a punch, a shove or a strike.
// THE RULE NOW: no count. Every yaw step of SNAP_DEG or more in a tic (the live yaw, every tic: Note; or both hands' frame
// seen turning with no yaw step at all, the RSQ Wheel hand-back ordered first: Add) is KEPT for KEEP tics (the event lag
// + the slowest frame: 35 tics; MAXN at most, the oldest dropped). While any is kept, a hand move from p to c (its place
// round the body's vertical axis) that a turn by a combination of the kept steps explains -- what is left after the turn
// is no more than FIT_TOL + half the raw move -- is that turn arriving (Fit answers the angle): the reader takes the turn
// out of the move (or starts its history again) and reads what is left. A hand that was still reads ~0, however many
// snaps, however late, in whatever order its frames come; a real swing made in or right after the run is the part the
// turn does not explain, read as before. The levels the hands' frame can hold are the yaw before the run and after each
// step (partial sums); a frame may lag the body's yaw by a level and catch up by any number of levels, so a move may be
// any difference of two such differences (Cands).
class RSVR_TurnGuard play
{
	const KEEP = 35;		// tics a yaw step's turn may still arrive at the hands (2 events + the slowest frame, ~8 Hz)
	const MAXN = 16;		// steps kept at most (a snap every 2 tics for a whole second)
	const SNAP_DEG = 10.0;	// a yaw step this big in a tic is a turn, not a head or a stick sweep
	const FIT_TOL = 1.5;	// map units a turned hand may miss its new place by (quarter-unit packing, a frame's drift)
	const MAXC = 64;		// turns tried at most
	double stepD[MAXN];
	int stepAt[MAXN];
	int n;
	double yawLast;
	bool yawHave;
	int candAt;
	Array<double> cand;	// the turns tried (Cands)
	Array<double> lv;	// the levels the frame can hold
	Array<double> d1;	// the differences of two levels

	// every tic, before the hands are read: the pawn's live yaw
	void Note(double yaw)
	{
		if (yawHave && abs(Actor.DeltaAngle(yawLast, yaw)) >= SNAP_DEG)
			Add(Actor.DeltaAngle(yawLast, yaw));
		yawLast = yaw;
		yawHave = true;
	}

	void Add(double d)
	{
		Prune();
		if (n >= MAXN)
			Drop(1);
		stepD[n] = d;
		stepAt[n] = level.maptime;
		n++;
		candAt = -1;
	}

	void Clear()
	{
		n = 0;
		candAt = -1;
		yawHave = false;
	}

	private void Drop(int k)
	{
		for (int i = k; i < n; i++)
		{
			stepD[i - k] = stepD[i];
			stepAt[i - k] = stepAt[i];
		}
		n -= k;
		candAt = -1;
	}

	private void Prune()
	{
		int now = level.maptime;
		int k = 0;
		while (k < n && (now - stepAt[k] > KEEP || stepAt[k] > now))
			k++;
		if (k > 0)
			Drop(k);
	}

	// a yaw step in the last KEEP tics
	bool Active()
	{
		Prune();
		return n > 0;
	}

	private bool InD1(double x)
	{
		for (int i = 0; i < d1.Size(); i++)
			if (abs(Actor.DeltaAngle(d1[i], x)) < 0.5)
				return true;
		return false;
	}
	private bool InCand(double x)
	{
		for (int i = 0; i < cand.Size(); i++)
			if (abs(Actor.DeltaAngle(cand[i], x)) < 0.5)
				return true;
		return false;
	}

	private void Cands()
	{
		if (candAt == level.maptime)
			return;
		candAt = level.maptime;
		cand.Clear();
		lv.Clear();
		lv.Push(0);
		double s = 0;
		for (int i = 0; i < n; i++)
		{
			s += stepD[i];
			lv.Push(s);
		}
		d1.Clear();
		d1.Push(0);
		for (int i = 0; i < lv.Size(); i++)
			for (int j = 0; j < lv.Size(); j++)
			{
				double x = Actor.Normalize180(lv[j] - lv[i]);
				if (!InD1(x))
					d1.Push(x);
			}
		for (int i = 0; i < d1.Size() && cand.Size() < MAXC; i++)
			for (int j = 0; j < d1.Size() && cand.Size() < MAXC; j++)
			{
				double x = Actor.Normalize180(d1[i] + d1[j]);
				if (abs(x) >= SNAP_DEG * 0.5 && !InCand(x))
					cand.Push(x);
			}
	}

	// the turn (degrees) that explains a hand's move from p to c -- both its place round the body's vertical axis, in any
	// one frame, map units -- or 0: no step kept, or no turn explains it
	double Fit(Vector3 p, Vector3 c)
	{
		if (!Active())
			return 0;
		Cands();
		double raw = (c - p).Length();
		double best = raw, bestA = 0;
		for (int i = 0; i < cand.Size(); i++)
		{
			double r = (c - TurnBy(p, cand[i])).Length();
			if (r < best)
			{
				best = r;
				bestA = cand[i];
			}
		}
		if (bestA != 0 && best <= FIT_TOL + 0.5 * raw)
			return bestA;
		return 0;
	}

	static clearscope Vector3 TurnBy(Vector3 v, double a)
	{
		double c = cos(a), s = sin(a);
		return (v.x * c - v.y * s, v.x * s + v.y * c, v.z);
	}

	// both hands' places turned round the body together by the same angle in one sample (SNAP_DEG or more, within 3 degrees
	// of each other), their distance from it and their height kept (2 units): the tracking space turning, which no pair of
	// arms does; 0 otherwise. A reader that sees no yaw step at all (RSQ Wheel's hand-back ordered before it) Adds this
	// turn and its undoing.
	static double Rigid(Vector3 p0, Vector3 c0, Vector3 p1, Vector3 c1)
	{
		double a0 = RoundBody(p0, c0), a1 = RoundBody(p1, c1);
		if (abs(a0) < SNAP_DEG || abs(a1 - a0) > 3.0)
			return 0;
		return a0;
	}
	static double RoundBody(Vector3 a, Vector3 b)
	{
		double la = a.xy.Length(), lb = b.xy.Length();
		if (la < 4 || lb < 4 || abs(la - lb) > 2.0 || abs(a.z - b.z) > 2.0)
			return 0;
		return Actor.DeltaAngle(VectorAngle(a.x, a.y), VectorAngle(b.x, b.y));
	}
}
''', 1),
    ('''			havePrev = true;
			return;
		}
''',
     '''			havePrev = true;
			return;
		}

		// 2026-12-12 code read: A SNAP TURN SWINGS NOTHING (RSQ Melee club.zs's rule, rig /home/claude/proof/snapfire and
		// /home/claude/proof/combined). The F7 note above holds only when the hand sample and the body pose beside it come
		// from the same frame. They do not on a snap: QuestZDoom writes the hands only when it renders, and the hand reaches
		// this reader through two events a tic each, so a turn arrives a tic or more after the body's yaw step, the hands'
		// heading sometimes a tic before their place.
		// 2026-12-14 code read (owner: "snap turn still fires melee attacks when snap-turning rapidly"): the 12-12 rule counted
		// the arrivals (every yaw step owed one; TURN_LAG re-seed tics; a tic the hand moved paid one; at most 3; a YawLedger of
		// steps), and a run of snaps broke the count: a hand moving for real paid for a turn not yet drawn, one snap's step
		// paid the last one's arrival, the cap or the lag window ran out between snaps. Now every sample is read with the turn
		// taken out, the hand's PLACE and the blade's HEADING apart (each may arrive on its own tic): RSVR_TurnGuard (the end
		// of this file) keeps the yaw steps of the last second (the live yaw every tic; or both hands' places turning round
		// the body by vr_snapTurn when no step was seen: FrameTurn) and answers the turn, if any, that explains each move; the
		// blade's speed is what is left. No count, no cap; a real swing in or right after the run is read as before.
		Vector3 handNow = BodyFrame(mo, fH);
		if (!turnG.Active() && pStamp != prevStamp)
		{
			double ft = FrameTurn(mo);
			if (ft != 0)
			{
				turnG.Add(ft);
				turnG.Add(-ft);
			}
		}
		double tH = turnG.Fit(prevHandRel, handNow);
		double tW = turnG.Fit(prevRel - prevHandRel, BodyFrame(mo, bout) - handNow);
		if (tH != 0 || tW != 0)
		{
			prevRel = RSVR_TurnGuard.TurnBy(prevHandRel, tH) + RSVR_TurnGuard.TurnBy(prevRel - prevHandRel, tW);
			prevRelIn = RSVR_TurnGuard.TurnBy(prevHandRel, tH) + RSVR_TurnGuard.TurnBy(prevRelIn - prevHandRel, tW);
			// and the throw's own hand history (ThrowSample, read on a let-go): a turn in it is no throw speed
			for (int t = 0; t < TWIN; t++)
				tOk[t] = false;
			if (RSQ.PlayerInt(mo, 'rsvr_melee_log', 0) > 0)
				Console.Printf("RSVR melee t%d: %s hand, a snap turn taken out (place %.0f, heading %.0f)", mo.Level.maptime, off ? "off" : "main", tH, tW);
		}
		prevHandRel = handNow;
		prevByaw = pByaw;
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
''', 1),
    ('''		if (lockKeep > 0 && lockRing && lockTarget)
			lockRing.SetOrigin(RSVR_AxeLock.Above(lockTarget), true);
''',
     '''		if (lockKeep > 0 && lockRing && lockTarget)
			lockRing.SetOrigin(RSVR_AxeLock.Above(lockTarget), true);
		if (!turnG)
			turnG = new('RSVR_TurnGuard');
		turnG.Note(mo.angle);	// 2026-12-14 code read: every tic, the blade ready or not (the yaw steps; RSVR_TurnGuard)
''', 1),
    ('''		struck.Clear();
	}

''',
     '''		struck.Clear();
	}

	// 2026-12-14 code read: a snap the pawn's yaw never showed (RSQ Wheel's hand-back ordered before this handler undoes
	// it in its own tic, while the frames drawn between still turned the hands): both hands' places, in the two newest
	// samples of consecutive stamps, turning round the body together by vr_snapTurn (within FRAME_TOL), their distance and
	// height kept -- the tracking space turning, which no pair of arms does. The angle, or 0. Asked only with no step kept.
	double FrameTurn(PlayerPawn mo)
	{
		let cv = CVar.FindCVar('vr_snapTurn');
		double snap = cv ? cv.GetFloat() : 45.0;
		if (snap <= SNAP_DEG)
			return 0;
		let m = RSQ_PoseHandler.Of(mo, RSQ_Pose.MAIN);
		let o = RSQ_PoseHandler.Of(mo, RSQ_Pose.OFF);
		if (!m || !o || m.count < 2 || o.count < 2 || m.stamp[0] != pStamp || o.stamp[0] != pStamp
			|| m.stamp[1] != pStamp - 1 || o.stamp[1] != pStamp - 1)
			return 0;
		double a = RSVR_TurnGuard.Rigid(m.pos[1] - m.bod[1], m.pos[0] - m.bod[0], o.pos[1] - o.bod[1], o.pos[0] - o.bod[0]);
		if (abs(abs(a) - snap) > FRAME_TOL)
			return 0;
		return a;
	}

''', 1),
    ('''	int prevStamp;		// 1.97 F7: the stamp of the sample prevRel was taken from
''',
     '''	int prevStamp;		// 1.97 F7: the stamp of the sample prevRel was taken from
	double prevByaw;	// 2026-12-12 code read: the body yaw of that sample (the snap-turn rule in Tick)
	RSVR_TurnGuard turnG;	// 2026-12-14 code read: the yaw steps of the last second (Tick)
	Vector3 prevHandRel;
''', 1),
    ('''	const HIST = 6;
''',
     '''	const HIST = 6;
	// the snap-turn rule (Tick; 2026-12-14 code read: RSVR_TurnGuard, at the end of this file)
	const SNAP_DEG = 10.0;		// a body yaw step this big in a tic is a turn, not an arm
	const FRAME_TOL = 3.0;		// degrees the hands' frame turn may miss vr_snapTurn by (FrameTurn)
''', 1),
]

FISTS = [
    ('''		double lu = d.z;
''',
     '''		double lu = d.z;

		// 2026-12-12 code read: A SNAP TURN IS NOT A PUNCH (RSQ Melee's rule, gloves.zs; rig /home/claude/proof/snapfire and
		// /home/claude/proof/combined). The hand is turned into the body's frame by the pawn's angle, but QuestZDoom writes
		// the hand only when it renders: after a snap it often still holds the frame drawn before the turn, so in the body
		// frame it swings round by the snap (about 15 units: a hook) and back when the late frame lands.
		// 2026-12-14 code read (owner: "snap turn still fires melee attacks when snap-turning rapidly"): the 12-12 rule counted
		// the arrivals (each yaw step owed one, a tic the hand moved paid one, at most 3), and a run of snaps broke the count.
		// Now RSVR_TurnGuard (rsvr/melee.zs) keeps the yaw steps of the last second, and a move it explains as a turn (a snap,
		// one of a run, RSQ Wheel's hand-back, whole or late) turns the history with it, so only the arm is read; no count, no
		// cap. Both hands turning round the body together with no step seen (RSQ_Fists.FrameTurned) restarts it, as before.
		if (count > 0)
		{
			double ta = turnG.Fit((fx[head], fy[head], fz[head]), (lf, ll, lu));
			if (ta != 0)
				for (int i = 0; i < count; i++)
				{
					int k = (head - i + HIST) % HIST;
					Vector3 r = RSVR_TurnGuard.TurnBy((fx[k], fy[k], fz[k]), ta);
					fx[k] = r.x;
					fy[k] = r.y;
				}
		}
		if (frameTurned)
			count = 0;	// 2026-12-12 code read: both hands turned round the body by the frame (RSQ_Fists.FrameTurned)
''', 1),
    ('''	void Tick(PlayerPawn mo, Vector3 hand, bool on)
	{
''',
     '''	void Tick(PlayerPawn mo, Vector3 hand, bool on)
	{
		if (!turnG)
			turnG = new('RSVR_TurnGuard');
		turnG.Note(mo.angle);	// 2026-12-14: every tic, the fist up or not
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
	// 2026-12-14 code read: the snap-turn rule (Tick): the yaw steps of the last second (RSVR_TurnGuard, rsvr/melee.zs)
	RSVR_TurnGuard turnG;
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
			// 2026-12-14 code read: that turn and its undoing are steps for both hands' RSVR_TurnGuard (no yaw step was seen:
			// RSQ Wheel's hand-back ordered first), so its late arrival is no blow either
			if (turned != 0)
			{
				for (int h = 0; h < 2; h++)
				{
					let fh = h == 0 ? mainH[n] : offH[n];
					if (!fh.turnG)
						fh.turnG = new('RSVR_TurnGuard');
					if (!fh.turnG.Active())
					{
						fh.turnG.Add(turned);
						fh.turnG.Add(-turned);
					}
				}
			}
			if (turned != 0 && (mainFist || offFist) && RSQ.PlayerInt(mo, 'rsq_switch_log', 0) > 0)
				Console.Printf("RSQB fists t%d: both hands turned %.1f round the body in a tic (a frame, not a blow): history restarted", mo.Level.maptime, turned);
			mainH[n].Tick(mo, hm, mainFist, turned != 0);
			offH[n].Tick(mo, ho, offFist, turned != 0);
''', 1),
]

PATCHES = {'rsvr/melee.zs': MELEE, 'rsq/fists.zs': FISTS}
