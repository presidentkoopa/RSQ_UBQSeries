// RSQ Companion: HOW SHARP HE IS, AGAINST YOU. Only in a 1 v 1 (duel.zs) or a hunt (hunt.zs, rival.zs); beside you nothing here runs.
// Run 2026-12-28 (tools/testsharp) but for B, the leap of C and the way D chooses its doors: those are of 12-29, NOT COMPILED, NOT RUN.
//
// Setting: How Sharp He Is (sharp.zs KxOn, kxHow). At 0 he aims, looks about and stands as he did. In between, his aim is that much of the way from the old sum to the new.
//
//   A HIS AIM       what throws it off is how fast you cross his view, no longer how fast you run: round him near by he misses, straight at him he does not. And: how
//                   little of you shows, how far he had to turn to face you, and whether he is in the air. All three only ever make him worse than he was
//   B COVER         a 1 v 1: his gun is empty, or he is badly hurt: behind something near, if there is anything, and out again. Needs Squad Tactics (tacmind.zs).
//                   (The start of 12-28: a place was found 5 times out of 6 and never once gone to, for it had to lie in a straight line from him, and what is round a
//                   corner does not. Now he asks for the way there, and fights on for the tic or two that takes.) Out of your sight already, he loads where he is
//   C HIS STEP      you have had him in your sights for a moment: now and then he goes the other way, or jumps. Or HE LEAPS, to a side or slantwise in: his knees go
//                   first, some 100 to 170 units, low, and he comes down on them. From a missile too, now and then, in place of the dive (marine.zs Dodge). How often, and
//                   how often inward, is who he is (people.zs). Only where he can see floor all the way: no ledge, no slime, no wall, nobody there. FOR SOMEBODY IN A
//                   HEADSET: never from nearer than VX_LEAP_NEAR, never to nearer than VX_LEAP_CLEAR, and the nearer you are the slower he crosses your view
//   D A HUNT        he hears you land from a height (doors and lifts he heard already: rival.zs RvEars). In a room he goes and looks at its ways in, one after the
//                   other, that nearest to your heading first, and no longer turns on the spot. A sliver of you at a door's edge takes him longer to notice
//   E HE DROPS IT   beaten in a 1 v 1 with real damage: the gun in his hands falls, with what was left in it. The weapon pack's own pickup
//
// THE SUMS OF A (a model outside the game, not a measurement). The middle was to stay. Old: 1 + 0.25 his pace + 1.25 x (your pace / 16, at most 1.5). New: 1.25 x
//   (degrees a second you cross his view / VX_SWEEP, at most 2). Both put through rvWild's own sum (DU_ERR 5, the distance, the cap of 14) for paces 0, 4, 8, 12 and 16,
//   distances 100 to 700, and every direction alike; his error even from side to side, you 44 units wide with his pellets' own spread. Shots that find you:
//      old 49.0 in 100;   VX_SWEEP 50: 47.0   60: 48.4   70: 49.6   80: 50.7   100: 52.3.   60 is the last round one that is not above the old.
//   So on the whole he is as he was, and it moves about in there. The term, old -> new:
//      sideways at 8:  150 off 0.5 -> 1.3    300 off 0.5 -> 0.9    600 off 0.5 -> 0.45        sideways at 16:  200 off 1 -> 2    600 off 1 -> 0.9
//      straight at him or away, any pace:  up to 1 -> 0
//   One who stands still in the open is off exactly as before. The three others of A multiply by 1 or more, never less.
// WHERE FROM (ideas and numbers, no line of any): YaPB (Unlicense): the sweep. ReGameDLL_CS (MIT): the five parts of you and their weights, the turn, the landing.
//   ZetaBot (MIT): the jump, the gun that falls. File and line in notes/BOT_MINING.md. NUMBERS WITHOUT A NAME BESIDE THEM ARE THIS LANE'S OWN.
// WHAT IT COSTS: a line a tic for five tics when he first sees you, then one every other tic. A search for cover is some 45 lines at once, two of them at the
//   most, and not again for VX_COVER_AGAIN tics (measured 12-28: 0.17 ms the longest). A leap thought of: some 12 squares of floor and 4 lines for each way he tries, four ways at the most.

extend class RSQCO_Marine
{
	const VX_SWEEP = 60.0;          // degrees a second across his view that count as running did (the sums above)
	const VX_SWEEP_MOST = 2.0;
	const VX_LAND = 10.0;           // you came down this fast or faster: some 50 units. A jump on the level is 8
	const VX_COVER_GAP = 140;       // tics from one time in cover, or one time he stands it, to the next
	const VX_COVER_AGAIN = 18;      // ...and when there was nothing near: he has moved since
	const VX_COVER_THINK = 20;      // tics he waits for the way there
	const VX_MW = 6;                // mapway.zs mwWhy (it has 1 to 5): his way to it
	const VX_COVER_FAR = 320.0;
	const VX_COVER_HURT = 35;       // health under which he goes behind something...
	const VX_HURT_GAP = 500;        // ...and not again for so long: he has come to fight
	const VX_COVER_MOST = 350;      // tics, whatever happens
	const VX_RUN = 11.0;
	const VX_SIGHTED = 10;          // tics in your sights before he minds: a man has to see that first
	const VX_LEAP_NEAR = 192.0;
	const VX_LEAP_CLEAR = 144.0;
	const VX_LEAP_TURN = 0.035;     // no faster than this much of how far off you are, a tic: two degrees of your view
	const VX_LEAP_FAST = 10.0;
	const VX_LEAP_SLOW = 5.5;
	const VX_LEAP_LOW = 5.5;        // how he leaves the floor: 15 units high...
	const VX_LEAP_HIGH = 8.0;       // ...to 32, Doom's own jump
	const VX_LEAP_WARN = 9.0;       // tics' warning of a missile he needs: his knees, and then to be out of its way
	const VX_WAYS = 3;
	const VX_STRAY = 176.0;         // no further off your trail than this while he looks
	const VX_LOST = 700;            // tics he makes do with his sidearm

	int vxRound;                    // the round this is about (its duGo)
	// A
	double vxSweep;                 // degrees a second, eased
	bool vxSwept;
	int vxLooked, vxShown, vxPartI; // which of the five parts of you were looked at, and seen
	double vxShare;                 // how much of you shows, 0.1 to 1
	bool vxSliver;
	bool vxSaw; int vxSawTic;
	double vxTurn; int vxTurnTic;   // how far he had to come round, and when that begins to wear off
	// B
	int vxCov;                      // 0 no, 1 on his way, 2 behind it, 3 stepping out, 4 he asks for the way there (and fights on)
	bool vxCovBy;                   // he goes there by a way (mapway.zs), not straight
	double vxCovReach;              // no longer than this
	transient int vxTk;             // the ticket for it and one more, 0 none (tacmind.zs. A saved game keeps none)
	bool vxCovHurt;                 // because he is hurt, not to load
	Vector3 vxCovAt, vxCovPeek; int vxCovKind, vxCovTic, vxCovTill, vxCovNext, vxHurtNext, vxBare;
	// C
	int vxSight, vxStepNext, vxHop;
	int vxLeap, vxLeapTic, vxLeapNext, vxLandTill;         // 0 no, 1 his knees go, 2 in the air; the tic of that
	Vector2 vxLeapTo; double vxLeapFast, vxLeapUp;
	// D
	double vxFall;
	int vxWayOf, vxWayN, vxWayI, vxWayTic, vxWayTill;      // the look about this belongs to (its rvSince, and one more)
	double vxWX[3], vxWY[3];
	bool vxGo; Vector2 vxGoTo; Vector3 vxHome;
	int nVxSweep, nVxSliver, nVxTurn, nVxCover, nVxCoverHurt, nVxJump, nVxStep, nVxLand, nVxRoom, nVxWay, nVxDrop, nVxLeap, nVxLeapIn, nVxLeapShot, nVxStay;

	void VxCounts()
	{
		Console.Printf("RSQCO SHARP RIVAL: crossed his view %d, a sliver %d, far turns %d; cover %d (hurt %d); jumps %d, steps %d; landings heard %d, rooms searched %d, ways looked at %d; guns dropped %d",
			nVxSweep, nVxSliver, nVxTurn, nVxCover, nVxCoverHurt, nVxJump, nVxStep, nVxLand, nVxRoom, nVxWay, nVxDrop);
		Console.Printf("RSQCO SHARP RIVAL: leaps %d (slantwise in %d, from a missile %d); loaded where you did not see him %d", nVxLeap, nVxLeapIn, nVxLeapShot, nVxStay);
	}

	private void VxRest()
	{
		vxSweep = 0; vxSwept = false; vxLooked = 0; vxShown = 0; vxPartI = 0; vxShare = 1.0; vxSliver = false;
		vxSaw = false; vxSawTic = 0; vxTurn = 0; vxTurnTic = 0;
		VxWayOff();
		vxCov = 0; vxCovNext = 0; vxHurtNext = 0; vxBare = 0;
		vxSight = 0; vxStepNext = 0; vxHop = 0;
		vxLeap = 0; vxLeapNext = 0; vxLandTill = 0;
		vxFall = 0; vxWayOf = 0; vxWayN = 0; vxWayI = 0; vxWayTic = 0; vxGo = false;
	}

	// ==== once a tic of a duel or a hunt (rival.zs RivalTick), after his eyes and ears and before his aim
	void VxTick()
	{
		if (!KxOn()) { VxRest(); return; }
		if (vxRound != duGo) { VxRest(); vxRound = duGo; }
		VxCrossing();
		VxParts();
		VxTurning();
		VxLanding();
		VxLeapTick();
		VxSights();
	}

	// ------------------------------------------------------------------------------------------------ A: his aim
	private void VxCrossing()
	{
		double s = 0;
		if (rvSees)
		{
			// (your own steps only: his are in the old sum, RV_ERR_HIS)
			Vector2 d = leader.pos.xy - pos.xy;
			double g = max(d.Length(), 64.0);
			s = abs(d.x * rvStride.y - d.y * rvStride.x) / (g * g) * 57.2958 * 35.0;
		}
		// (up in a few tics. Stop, and nine parts in ten of it are gone in under a second: the middle one of YaPB's five)
		vxSweep += (s - vxSweep) * (s > vxSweep ? 0.3 : 0.08);
		bool fast = vxSweep > VX_SWEEP;
		if (fast && !vxSwept) nVxSweep++;
		vxSwept = fast;
	}
	// (rival.zs RvAim) in the place of min(rvPace / 16.0, 1.5)
	double VxCross()
	{
		double was = min(rvPace / 16.0, 1.5);
		if (!KxOn()) return was;
		return was + (min(vxSweep / VX_SWEEP, VX_SWEEP_MOST) - was) * kxHow;
	}

	// the middle of you, your head, a side, the other, your feet: one at a time (sharp.zs KxPoint). The weights are ReGameDLL's
	private void VxParts()
	{
		static const int WEIGH[] = { 40, 10, 20, 20, 10 };
		if (!rvLine) { vxLooked = 0; vxShown = 0; vxPartI = 0; vxShare = 1.0; vxSliver = false; return; }
		if (vxLooked == 31 && ((level.maptime + born) & 1) != 0) return;
		Vector3 eye = pos + (0, 0, 38.0);
		int bit = 1 << vxPartI;
		vxLooked |= bit;
		if (WsRay(eye, KxPoint(leader, vxPartI, eye), false)) vxShown |= bit;
		else vxShown &= ~bit;
		vxPartI = (vxPartI + 1) % 5;
		int all = 0, some = 0;
		for (int i = 0; i < 5; i++)
		{
			if ((vxLooked & (1 << i)) != 0) all += WEIGH[i];
			if ((vxShown & (1 << i)) != 0) some += WEIGH[i];
		}
		vxShare = clamp(double(some) / max(all, 1), 0.1, 1.0);
		if (vxLooked != 31) return;
		bool little = vxShare < 0.55;
		if (little && !vxSliver) nVxSliver++;
		vxSliver = little;
	}
	// (rival.zs RvNeed) so many times as long to notice you; 1 with all of you in the open
	double VxHidden()
	{
		if (!KxOn()) return 1.0;
		return 1.0 + (1.0 / max(vxShare, 0.35) - 1.0) * kxHow;
	}

	private void VxTurning()
	{
		int now = level.maptime;
		if (rvSees)
		{
			if (!vxSaw && (vxSawTic == 0 || now > vxSawTic + 10))
			{
				vxTurn = abs(DeltaAngle(hadFoe ? aimYaw : angle, AngleTo(leader)));
				vxTurnTic = max(now, seeTic) + RvReact();
				if (vxTurn > 45.0) nVxTurn++;
			}
			vxSawTic = now;
		}
		vxSaw = rvSees;
	}
	// (rival.zs RvAim) times his error: 1, or more
	double VxShaky()
	{
		if (!KxOn()) return 1.0;
		double w = 1.0 + 0.5 * (1.0 - vxShare);
		if (vxTurn > 10.0)
		{
			// (ReGameDLL: half as good after a turn of 180, and longer about it the further it was: 0.25 s to 1.25)
			double part = vxTurn / 180.0;
			double left = 1.0 - max(level.maptime - vxTurnTic, 0) / (9.0 + 35.0 * part);
			if (left > 0) w *= 1.0 + part * left; else vxTurn = 0;
		}
		if (!OnFloor() || level.maptime < vxLandTill) w *= 1.25;
		return 1.0 + (w - 1.0) * kxHow;
	}

	// ------------------------------------------------------------------------------------------------ D: he hears you land
	private void VxLanding()
	{
		if (leader.pos.z > leader.floorz + 1.0 && !leader.bOnMobj) { vxFall = leader.vel.z; return; }
		double fell = -vxFall;
		vxFall = 0;
		int now = level.maptime;
		if (fell < VX_LAND || !hunting || rvHas || !DuelLive() || now < rvEarNext) return;
		if (rvState == RVS_NONE || rvState == RVS_LEAVE || rvState == RVS_OFF) return;      // (as RvEars has it)
		RvHear(KX_LOAD * kxHow);                                // (ReGameDLL: 1100, as far as a magazine. Nearer is likelier, and he is wrong about where)
		if (rvEarNext > now) { nVxLand++; Say("HUNT he heard you land"); }
	}

	// ------------------------------------------------------------------------------------------------ C: you have him in your sights
	private bool VxOnHim(double yaw, double down, Vector3 from)
	{
		Vector3 d = pos + (0, 0, height * 0.55) - from;
		double far = max(d.xy.Length(), 1.0);
		return abs(DeltaAngle(yaw, atan2(d.y, d.x))) < atan2(24.0, far) + 1.0 && abs(down + atan2(d.z, far)) < atan2(36.0, far) + 1.0;
	}
	// (the controllers read as place.zs WsLines reads them: the angle is 90 short, the pitch is positive UP)
	private bool VxAimedAt()
	{
		if (leader.player == null) return false;
		if (RSQCO_Hands.InVR(leader))
		{
			if (VxOnHim(leader.AttackAngle + 90.0, -leader.AttackPitch, leader.AttackPos)) return true;
			return leader.player.OffhandWeapon != null && VxOnHim(leader.OffhandAngle + 90.0, -leader.OffhandPitch, leader.OffhandPos);
		}
		return VxOnHim(leader.angle, leader.pitch, (leader.pos.xy, leader.player.viewz));
	}
	private void VxSights()
	{
		int now = level.maptime;
		if (!rvSees || svOn || (vxCov != 0 && vxCov != 4) || hopAt != 0 || vxLeap != 0 || !OnFloor() || now < dashTic + 35 || !VxAimedAt()) { vxSight = 0; return; }
		if (++vxSight < VX_SIGHTED || now < vxStepNext) return;
		vxStepNext = now + int(random[RSQCO_Move](90, 220) / max(kxHow, 0.3));       // (never on a beat. ZetaBot jumps more than once a second: far too often for him)
		if (!KxOdds(0.9)) return;
		if (VxLeapMay() && frandom[RSQCO_Move](0.0, 1.0) < VxLeaps())
		{
			Vector2 toYou = leader.pos.xy - pos.xy;
			if (toYou.Length() > 1.0 && VxLeapTry(toYou.Unit(), VX_LEAP_NEAR)) { Say("DUEL he leaps out of your sights"); return; }
		}
		if (random[RSQCO_Move](0, 2) == 0 && VxJumpRoom())
		{
			BendToJump();
			vxHop = now;
			nVxJump++;
			Say("DUEL he jumps out of your sights");
			return;
		}
		if (fmSide == 0) fmSide = 1;
		fmSide = -fmSide; fmTic = now;                          // (marine.zs FightMove goes that way from this tic on)
		nVxStep++;
	}
	// over his head, and floor where he comes down
	private bool VxJumpRoom()
	{
		if (ceilingz - pos.z < height + 36.0) return false;
		double sp = vel.xy.Length();
		if (sp < 1.0) return true;
		return Walkable(pos, (pos.xy + vel.xy / sp * min(sp * 20.0, 120.0), pos.z));
	}

	// ---- HE LEAPS
	// (who he is, read here: a duel's other numbers are nobody's in particular, people.zs PeOf)
	private double VxLeaps()
	{
		static const double OFTEN[] = { 0.35, 0.2, 0.3, 0.55, 0.25 };
		return OFTEN[clamp(person, 0, 4)] * kxHow;
	}
	private bool VxLeapMay()
	{
		int now = level.maptime;
		if (sdOf != null) return false;                         // (a fight of sides: VxTick, which would bring him off the floor and down again, does not run in one)
		if (!KxOn() || !DuelLive() || svOn || isDown || vxLeap != 0 || vxHop != 0 || hopAt != 0 || (vxCov != 0 && vxCov != 4) || now < vxLeapNext || now < dashTic + 35) return false;
		if (!OnFloor() || bOnMobj || mantleTics > 0 || shoveTics > 0 || hookPhase != 0 || hkkPhase != 0 || RvLeaving() || HallNoStop()) return false;
		return CurSector == null || CurSector.floordata == null;
	}
	// (marine.zs Dodge) one of yours is coming, or a monster's in a hunt, and he has made up his mind to be out of its way. True: by a leap, and this tic he does not dive
	bool VxLeapShot(Actor mi, double left)
	{
		if (vxLeap != 0) return true;
		if (mi == null || left < VX_LEAP_WARN || !VxLeapMay() || frandom[RSQCO_Move](0.0, 1.0) >= VxLeaps()) return false;
		Vector2 at2 = -mi.vel.xy;
		if (at2.Length() < 0.1 || !VxLeapTry(at2.Unit(), VX_LEAP_NEAR)) return false;
		nVxLeapShot++;
		Say(String.Format("DUEL he leaps from %s", mi.GetClassName()));
		return true;
	}
	// fwd: towards you, or towards what comes. Either side, and slantwise in or not: the dice say, and the floor
	private bool VxLeapTry(Vector2 fwd, double least)
	{
		static const double SLANTWISE[] = { 0.3, 0.1, 0.3, 0.6, 0.2 };
		double gap = Distance2D(leader);
		if (gap < least) return false;
		double fast = clamp(gap * VX_LEAP_TURN, VX_LEAP_SLOW, VX_LEAP_FAST), up = frandom[RSQCO_Move](VX_LEAP_LOW, VX_LEAP_HIGH);
		double inward = frandom[RSQCO_Move](0.0, 1.0) < SLANTWISE[clamp(person, 0, 4)] ? frandom[RSQCO_Move](0.35, 0.8) : 0.0;
		int s = random[RSQCO_Move](0, 1) == 0 ? 1 : -1;
		Vector2 side = (-fwd.y, fwd.x);
		for (int k = inward > 0 ? 0 : 2; k < 4; k++)
		{
			double by = k < 2 ? inward : 0.0;
			Vector2 way = side * ((k & 1) == 0 ? s : -s) + fwd * by;
			way = way.Unit();
			if (!VxLeapFits(way, fast, up)) continue;
			vxLeapTo = way; vxLeapFast = fast; vxLeapUp = up;
			vxLeap = 1; vxLeapTic = level.maptime + JUMP_BEND;
			vxLeapNext = level.maptime + int(random[RSQCO_Move](140, 420) / max(kxHow, 0.3));
			if (body != null) body.Bend(4.5);                   // (his knees first, as for any jump of his: marine.zs BendToJump. It is what tells you)
			nVxJump++;
			if (by > 0) nVxLeapIn++;
			return true;
		}
		return false;
	}
	// all the way to where he comes down and a little further: floor within a step of the last, nothing that hurts or moves, room over his head, no wall, nobody there, not on you
	private bool VxLeapFits(Vector2 way, double fast, double up)
	{
		double pull = GetGravity();
		if (pull < 0.3) return false;
		double far = fast * (2.0 * up / pull + 1.0) + 32.0, high = up * up / (2.0 * pull) + height + 4.0, z = pos.z;
		int n = int(far / 16.0) + 1;
		for (int i = 1; i <= n; i++)
		{
			Vector2 p = pos.xy + way * (far * i / n);
			Sector sec = level.PointInSector(p);
			if (sec == null || sec.damageamount > 0 || sec.floordata != null || sec.ceilingdata != null) return false;
			double fl = sec.floorplane.ZatPoint(p);
			if (abs(fl - z) > MaxStepHeight || sec.ceilingplane.ZatPoint(p) - max(fl, pos.z) < high) return false;
			if ((p - leader.pos.xy).Length() < VX_LEAP_CLEAR) return false;
			z = fl;
		}
		if (abs(z - pos.z) > MaxStepHeight) return false;
		Vector2 land = pos.xy + way * far;
		if (!RvClear(land) || !WsRay(pos + (0, 0, MaxStepHeight + 4.0), (land, z + MaxStepHeight + 4.0), true)) return false;
		return CheckPosition(land);
	}
	// off the floor, and down again. (dashTic: for twelve tics nothing of his thinking takes hold of him, as in a dive, and he shoots: marine.zs Think)
	private void VxLeapTick()
	{
		int now = level.maptime;
		if (vxLeap == 1)
		{
			if (now < vxLeapTic) return;
			vxLeap = 0;
			if (now > vxLeapTic + 2 || !DuelLive() || svOn || isDown || !OnFloor() || hopAt != 0 || hookPhase != 0 || hkkPhase != 0 || mantleTics > 0 || now < dashTic + 12) return;
			if (!VxLeapFits(vxLeapTo, vxLeapFast, vxLeapUp)) return;      // (you, or a door, came in between: he only bent his knees)
			vel = (vxLeapTo * vxLeapFast, vxLeapUp);
			heftS = vxLeapFast; heftV = 0; heftDir = vxLeapTo;
			vxLeap = 2; vxLeapTic = now; vxHop = now;
			dashTic = now; hopTic = now;
			nHop++; nVxLeap++;
			A_StartSound("*jump", CHAN_BODY);
			Say(String.Format("DUEL he leaps, %.1f a tic, %.1f up", vxLeapFast, vxLeapUp));
			return;
		}
		if (vxLeap != 2 || now < vxLeapTic + 3) return;
		if (!OnFloor()) { if (now > vxLeapTic + 70) vxLeap = 0; return; }
		// he is down: his body bends to it by itself (body.zs, from how fast he fell), and he has to find his feet
		vxLeap = 0; vxHop = 0;
		vxLandTill = now + 8;
		vel.xy = vel.xy * 0.4;
		heftS *= 0.4; heftV = 0;
	}
	// a tic of the air, once those twelve are over: it carries him. (Any walk would take hold of him there)
	private bool VxAir()
	{
		if (vxHop == 0 || OnFloor() || level.maptime >= vxHop + 45) return false;
		if (foe != null) wantYaw = aimYaw; else wantYaw = AngleTo2(rvSpot);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = LookNow();
		wantGesture = 1;
		if (ackTics > 0) ackTics--;
		SqDone(true);
		return true;
	}

	// ------------------------------------------------------------------------------------------------ B: cover
	// (marine.zs Think, after his other parts and before he goes your way) true: he was moved from here this tic
	bool VxMove()
	{
		if (!duelOn) return false;
		if (!KxOn() || !DuelLive() || svOn) { if (vxCov != 0) VxCoverOver("no more of it"); return false; }
		int now = level.maptime;
		// in the air of his jump: it carries him
		if (VxAir()) return true;
		if (vxHop != 0 && now > vxHop + JUMP_BEND + 2) vxHop = 0;
		if (hunting) return false;                              // (there he goes by rival.zs)
		if (vxCov == 0 && !VxCoverAsk()) return false;
		if (vxCov == 4 && !VxCoverWay()) return false;          // (he fights on meanwhile)
		return VxCoverGo();
	}

	private bool VxCoverAsk()
	{
		int now = level.maptime;
		if (now < vxCovNext || !OnFloor() || hopAt != 0 || vxLeap != 0 || hand == null) return false;
		if (CurSector != null && CurSector.floordata != null) return false;
		int left = loadUntil - now;
		bool load = left > 20;
		// he has gone out of your sight by himself, as he fought: there he loads, and does not walk round to you with an empty gun
		if (!rvSees)
		{
			if (!load || rvLine || rvFirst || now > rvSeenTic + 105 || (rvSpot.xy - pos.xy).Length() < 160.0) return false;
			vxCovNext = now + VX_COVER_GAP;
			if (!KxOdds(0.75)) return false;
			vxCov = 2; vxCovHurt = false; vxCovAt = pos; vxCovPeek = pos; vxCovKind = RSQCO_Tac.FULL;
			vxCovTic = now; vxCovTill = 0; vxBare = 0;
			nVxStay++;
			Say("DUEL you do not see him: he loads where he is");
			return true;
		}
		bool hurt = now >= vxHurtNext && (duReal ? health : duHim) < VX_COVER_HURT;
		if ((!load && !hurt) || (KxRushes() && !load)) return false;
		double gap = Distance2D(leader);
		if (gap < 160.0 || !hand.TacReady()) return false;
		vxCovNext = now + VX_COVER_GAP;
		if (!KxOdds(0.75)) return false;                        // (now and then he stands it: you can not count on either)
		vxCovNext = now + VX_COVER_AGAIN;
		// (to load he must be there before it is done)
		double within = hurt ? VX_COVER_FAR : min((left - 8) * VX_RUN * 0.6, VX_COVER_FAR);
		TsUp();                                                 // (his whole height, if he was ducking: it is asked for the size he is. tacsquad.zs)
		bool ok = false; Vector3 spot; int kind; Vector3 stepTo;
		double from = 0;
		for (int k = 0; k < 2 && !ok; k++)
		{
			RSQCO_Tac.SpotFoe(leader);
			[ok, spot, kind, stepTo] = RSQCO_Tac.FindSpot(self, pos, within, RSQCO_Tac.COVERED | RSQCO_Tac.SEES | RSQCO_Tac.NOHURT, leader.pos, max(128.0, gap * 0.5), 1200.0, 0, from);
			if (!ok) return false;                              // (nothing: he fights where he is, as he did)
			// (near as the crow flies, and a long way round: the next one, further off)
			int walk = RSQCO_Tac.Distance(self, pos, spot);
			if (walk < 0 || walk > within * 1.3 + 32.0) { ok = false; from = (spot.xy - pos.xy).Length() + 24.0; }
		}
		if (!ok) return false;
		vxCovHurt = !load; vxCovAt = spot; vxCovPeek = stepTo; vxCovKind = kind; vxCovReach = within * 1.3 + 64.0;
		vxCovTic = now; vxCovTill = 0; vxBare = 0; vxCovBy = false;
		if (RSQCO_Tac.Straight(self, pos, spot)) { VxWalkTo(spot.xy); VxCoverSets(); return true; }
		// round a corner: that is what a corner is for. The way there is worked out from the next tic on
		int t = RSQCO_Tac.AskWay(self, spot, RSQCO_Tac.QUICK, 0, MW_CLIMB, RSQCO_Chart.CH_GAP);
		if (t < 0) return false;
		vxTk = t + 1;
		vxCov = 4;
		return true;
	}
	// 4: is the way there? True: he goes
	private bool VxCoverWay()
	{
		int now = level.maptime;
		int t = vxTk - 1;
		int st = t >= 0 ? RSQCO_Tac.WayState(t) : RSQCO_Tac.NOTICKET;      // (a game loaded: it kept none)
		if (st == RSQCO_Tac.WORKING && now <= vxCovTic + VX_COVER_THINK) return false;
		bool ok = st == RSQCO_Tac.FOUND && OnFloor() && hopAt == 0 && vxLeap == 0 && (vxCovHurt || now < loadUntil - 10) && MwTake(t, VX_MW, vxCovAt);
		// (a door, a lift, a ledge: not with you behind him)
		if (ok && mwLen > vxCovReach) ok = false;
		for (int i = 0; ok && i < mwK.Size(); i++) if (mwL[i] >= 0 || (mwK[i] != RSQCO_Chart.WALK && mwK[i] != RSQCO_Chart.DROP)) ok = false;
		if (!ok)
		{
			VxWayOff();
			vxCov = 0;
			vxCovNext = now + VX_COVER_AGAIN;
			return false;
		}
		vxTk = 0;                                               // (MwTake is done with it)
		vxCovBy = true;
		VxCoverSets();
		return true;
	}
	private void VxCoverSets()
	{
		vxCov = 1;
		vxCovNext = level.maptime + VX_COVER_GAP;
		if (vxCovHurt) { vxHurtNext = level.maptime + VX_HURT_GAP; nVxCoverHurt++; }
		nVxCover++;
		Say(String.Format("DUEL he goes behind something, %.0f off%s: %s", (vxCovAt.xy - pos.xy).Length(), vxCovBy ? String.Format(", %.0f on foot", mwLen) : "", vxCovHurt ? "he is hurt" : "he loads"));
	}
	// the ticket and the way, whatever ends it
	private void VxWayOff()
	{
		if (vxTk > 0) RSQCO_Tac.DropWay(vxTk - 1);
		vxTk = 0; vxCovBy = false;
		if (mwWhy == VX_MW) MwDrop();
	}
	// (squad.zs SqWalk) straight there, by no field
	private void VxWalkTo(Vector2 to) { sqOn = null; sqWay.Clear(); sqTo = to; sqI = 0; sqStuck = 0; sqTic = level.maptime; }

	private void VxCoverOver(String why)
	{
		bool went = vxCov != 4;
		VxWayOff();
		vxCov = 0;
		if (!went) return;                                      // (he had only asked for the way)
		vxCovNext = max(vxCovNext, level.maptime + VX_COVER_GAP);
		if (hand != null && leader != null && !isDown) HallTrail();      // (he takes up your trail where he can: hall.zs)
		Say("DUEL out of cover: " .. why);
	}
	private bool VxCoverGo()
	{
		int now = level.maptime;
		bool load = now < loadUntil;
		if (Distance2D(leader) < 128.0 && (rvLine || rvPace > 4.0)) { VxCoverOver("you are on him"); return false; }      // (he sees you, or hears your steps. Else he does not know)
		if (now > vxCovTic + VX_COVER_MOST) { VxCoverOver("long enough"); return false; }
		if (KxRushes() && !load) { VxCoverOver("you load"); return false; }
		sqFast = 0;
		if (vxCov == 1)
		{
			if (!load && !vxCovHurt) { VxCoverOver("it is loaded"); return false; }
			bool there = false;
			if (vxCovBy)
			{
				int r = MwStep(VX_RUN);
				if (r == MW_THERE) there = true;
				else if (r != MW_GOES && r != MW_THINK) { VxCoverOver("the way there is none"); return false; }      // (MW_THINK: another way is being worked out)
				// (what MwStep has set is what is done below for either way of going)
				double fast = vel.xy.Length();
				if (fast > 0.1 && !there) { sqDir = vel.xy / fast; sqFast = fast; }
			}
			else there = !SqWalk(VX_RUN);
			if (there) { VxWayOff(); sqFast = 0; vxCov = 2; vxCovTill = now + (vxCovHurt ? random[RSQCO_Move](50, 90) : 0); vxBare = 0; }
			else if (!vxCovBy && sqStuck > 20) { VxCoverOver("something is in his way"); return false; }
		}
		if (vxCov == 2)
		{
			Vector2 d = vxCovAt.xy - pos.xy;
			double left = d.Length();
			if (left > 100.0) { VxCoverOver("he was thrown off it"); return false; }
			if (left > 6.0) { sqDir = d / left; sqFast = min(FM_SPEED, left); }
			if ((vxCovKind & RSQCO_Tac.LOW) != 0 && left < 14.0) TsLowNow();
			// you have come round it
			if (rvLine) vxBare++; else vxBare = 0;
			if (vxBare > (load ? 10 : 18))
			{
				VxCoverOver("you have come round it");
				if (load) vxCovNext = now + 2;                  // (something else, while there is time)
				return false;
			}
			if (now >= vxCovTill && !load)
			{
				if ((vxCovKind & RSQCO_Tac.CORNER) == 0) { VxCoverOver("he stands up"); return false; }
				vxCov = 3; vxCovTill = now + 45;
				VxWalkTo(vxCovPeek.xy);
			}
		}
		if (vxCov == 3)
		{
			sqFast = 0;
			if (rvSees || now > vxCovTill || !SqWalk(FM_SPEED)) { VxCoverOver("he steps out"); return false; }
		}
		bool going = sqFast > 1.0, runs = sqFast > FM_SPEED + 1.5;
		vel.xy = (0, 0);
		if (going) vel.xy = sqDir * sqFast;
		wantYaw = runs ? atan2(sqDir.y, sqDir.x) : foe != null ? aimYaw : AngleTo2(rvSpot);      // (where he last saw you: he does not see through it either)
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		if (foe != null) wantLook = foeAt + (0, 0, 32.0); else wantLook = rvSpot + (0, 0, 32.0);
		wantGesture = going ? 1 : tsLowTic == now ? 5 : 0;
		if (ackTics > 0) ackTics--;
		SqDone(going);
		return true;
	}

	// ------------------------------------------------------------------------------------------------ D: a room by its ways in
	// (rival.zs RvHunt, as he looks about) true: he is at it. False: as he did, or it is done and he goes on
	bool VxSearch()
	{
		int now = level.maptime;
		if (!KxOn() || !rvFull) return false;
		if (vxWayOf != rvSince + 1)
		{
			vxWayOf = rvSince + 1; vxWayN = 0; vxWayI = 0; vxWayTic = 0; vxGo = false;
			// (hit from somewhere, he turns to that: rival.zs RvFelt)
			if (now <= rvSince + 2 && now > hurtTic + 9 && KxOdds(1.0)) VxWaysFind();
		}
		if (vxWayN == 0) return false;
		if (vxWayI < vxWayN)
		{
			Vector2 w = (vxWX[vxWayI], vxWY[vxWayI]);
			Vector2 d = w - pos.xy;
			double far = max(d.Length(), 1.0), yaw = atan2(d.y, d.x);
			if (vxWayTic == 0)
			{
				// some steps towards it, to see out through it. Never far from your trail, and never where he can not get back from
				vxWayTic = now; vxWayTill = now + RV_STEP; vxGo = false;
				nVxWay++;
				double go = min(far - 72.0, 160.0);
				if (go > 24.0)
				{
					Vector2 q = pos.xy + d / far * go;
					Vector3 q3 = (q, FloorAt(q));
					if ((q - vxHome.xy).Length() < VX_STRAY && RSQCO_Tac.Straight(self, pos, q3) && RSQCO_Tac.Straight(self, q3, vxHome)) { vxGo = true; vxGoTo = q; }
				}
			}
			if (vxGo)
			{
				if ((vxGoTo - pos.xy).Length() > 10.0 && now < vxWayTic + 40) { VxStroll(vxGoTo, yaw); return true; }
				vxGo = false; vxWayTill = now + RV_STEP;
			}
			if (now < vxWayTill) return RvStandOr(yaw, yaw);
			vxWayI++; vxWayTic = 0;
			if (vxWayI < vxWayN) return RvStandOr(yaw, yaw);
		}
		// and back to where he left your trail
		if (vxWayTic == 0) vxWayTic = now;
		Vector2 back = vxHome.xy - pos.xy;
		if (back.Length() > 20.0 && now < vxWayTic + 45) { VxStroll(vxHome.xy, atan2(back.y, back.x)); return true; }
		vxWayN = 0;
		rvSince = now - RV_STEP * 5;                            // (his look about is over: RvHunt goes on from there)
		vxWayOf = rvSince + 1;
		return false;
	}
	// (rival.zs RvHunt) he is in the middle of it: no plan to cut you off takes him out of it
	bool VxSearching() { return rvState == RVS_LOOK && vxWayN > 0 && vxWayOf == rvSince + 1; }
	private void VxWaysFind()
	{
		if (hand == null || !hand.TacReady()) return;
		int room = RSQCO_Tac.AreaAt(pos);
		if (room < 0) return;
		int gates = VxWaysOf(room);
		if (vxWayN == 0)
		{
			// he stands in a doorway or a short passage, and has just come by both its ends: the room that the nearest of them opens on
			int by = -1; double near = 224.0;
			for (int i = 0; i < gates && i < 24; i++)
			{
				int g = RSQCO_Tac.AreaGate(room, i);
				if (g < 0) continue;
				Vector3 p = RSQCO_Tac.GatePos(g);
				// (the one ahead of him counts for nearer than the one behind)
				double far = (p.xy - pos.xy).Length() * (abs(DeltaAngle(rvYaw, AngleTo2(p))) > 100.0 ? 2.0 : 1.0);
				if (far < near && abs(p.z - pos.z) < 96.0) { near = far; by = g; }
			}
			if (by < 0) return;
			int other = RSQCO_Tac.GateSide(by, 0);
			if (other == room) other = RSQCO_Tac.GateSide(by, 1);
			if (other < 0 || other == room) return;
			gates = VxWaysOf(other);
			if (vxWayN == 0) return;
		}
		vxHome = pos;
		nVxRoom++;
		Say(String.Format("HUNT he searches a room of %d ways in, %d of them", gates, vxWayN));
	}
	// up to three of that room's, those nearest to the way he takes you to have gone first. How many it has
	private int VxWaysOf(int room)
	{
		Vector3 mid; int gates;
		[mid, gates] = RSQCO_Tac.AreaInfo(room);
		vxWayN = 0;
		if (gates < 2) return gates;                            // (there is only the one he came by)
		Array<double> off, wx, wy;
		for (int i = 0; i < gates && i < 24; i++)
		{
			int g = RSQCO_Tac.AreaGate(room, i);
			if (g < 0) continue;
			Vector3 p = RSQCO_Tac.GatePos(g);
			Vector2 d = p.xy - pos.xy;
			double far = d.Length();
			if (far < 56.0 || far > 700.0 || abs(p.z - pos.z) > 96.0) continue;
			// one he can look at from here: round a corner of the room he would have stared at its wall. (A shut door is in its own way)
			if (RSQCO_Tac.GateKind(g) != RSQCO_Tac.DOOR)
			{
				// (just before it, or a little further in: its middle may lie in the thick of the wall, and slantwise that is not seen. Of a room with four gaps he looked at one)
				bool clear1 = false;
				for (double in1 = 40.0; in1 <= 112.0 && !clear1; in1 += 36.0)
				{
					Vector2 q = p.xy - d / far * min(in1, far * 0.5);
					clear1 = RSQCO_Tac.Clear(pos + (0, 0, 41.0), (q, p.z + 41.0));
				}
				if (!clear1) continue;
			}
			// (two halves of one opening are one)
			bool same = false;
			for (int k = 0; k < wx.Size(); k++) if (((wx[k], wy[k]) - p.xy).Length() < 96.0) same = true;
			if (same) continue;
			double a = abs(DeltaAngle(rvYaw, AngleTo2(p)));
			int at2 = off.Size();
			while (at2 > 0 && off[at2 - 1] > a) at2--;
			off.Insert(at2, a); wx.Insert(at2, p.x); wy.Insert(at2, p.y);
		}
		vxWayN = min(off.Size(), VX_WAYS);
		for (int i = 0; i < vxWayN; i++) { vxWX[i] = wx[i]; vxWY[i] = wy[i]; }
		return gates;
	}
	private void VxStroll(Vector2 to, double head)
	{
		Dodge();
		if (dashTic == level.maptime || GetClear()) return;
		Vector2 d = to - pos.xy;
		double left = max(d.Length(), 0.1);
		vel.xy = d / left * min(HU_PACE, left);
		wantYaw = atan2(d.y, d.x);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = pos + (cos(head) * 384.0, sin(head) * 384.0, 38.0);
		wantGesture = 1;
		if (ackTics > 0) ackTics--;
		SqDone(true);
	}

	// ------------------------------------------------------------------------------------------------ E: it is over
	// (duel.zs DuelOver, while everything is still as it was)
	void VxOver(String why)
	{
		if (vxCov != 0) VxCoverOver("the duel is over");
		if (KxOn() && why == "you won") VxDropGun();
		VxRest();
	}
	// Only a gun you have as well: then its pickup is so many rounds to you, by the engine's own rule, and no gun you were not given yet. They are HIS rounds, taken
	// from what he has, so there is no more of it than there was. Not his sidearm: that never runs dry, and would be a well of bullets
	private void VxDropGun()
	{
		if (!duReal || hunting || svOn || InHall() || held == null || !Kitted() || held == own || held == Sidearm() || held.shot == RSQCO_Gun.S_MELEE) return;
		class<Weapon> wc = held.weapon;
		class<Ammo> kind = AmmoOf(held);
		if (wc == null || kind == null || leader.FindInventory(wc) == null) return;
		int left = GetDefaultByType(wc).AmmoGive1;              // (no magazine: what one of these has in it on the floor)
		if (held.mag > 0) left = GxLeftIn(held) * UseOf(held);   // (each gun keeps its own count, and a magazine not in yet is not in: sharpguns.zs)
		left = min(left, CountInv(kind));
		if (left < 1) return;
		let w = Weapon(Spawn(wc, pos + (0, 0, height * 0.5), NO_REPLACE));
		if (w == null) return;
		w.AmmoGive1 = left; w.AmmoGive2 = 0;
		w.bIgnoreSkill = true;                                  // (what was in it, on every skill)
		w.bDropped = true;                                      // (taken once: in a net game a gun of the map's stays where it lies)
		w.bCountItem = false;
		w.angle = angle;
		w.vel = (vel.x + frandom[RSQCO_Move](-3.0, 3.0), vel.y + frandom[RSQCO_Move](-3.0, 3.0), frandom[RSQCO_Move](2.0, 5.0));
		TakeInventory(kind, left);
		// (and when you pick it up he is not given as many again: share.zs ShareBack)
		String kn = kind.GetClassName() .. "";
		shKind.Push(kn); shOwed.Push(left); shWhen.Push(level.maptime);
		// (when he has it again he has to load it first: squad.zs, and sharpguns.zs, where what is left in each gun is kept)
		if (held.mag > 0)
		{
			sqDry = held;
			if (roundsOf == held) { rounds = 0; gxWas = 0; } else GxKeep(held, 0);
		}
		Say(String.Format("DUEL he drops the %s, %d in it", held.title, left));
		held = Sidearm();
		chooseTic = level.maptime + VX_LOST;                    // (then he has found himself another)
		nVxDrop++;
	}
}
