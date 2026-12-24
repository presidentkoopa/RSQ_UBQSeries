// THE WHIP'S TWO MOVES (owner 2026-11-27: "the whip is been conceptually cool but a huge pain in the ass. what i want is
// to do a big wide swing and damage + knockback + slomo in a nearly 120 arc on front of me, and if i crack down to the
// ground the impact sends out a shockwave and sends enemies airborne with contextual slowmo", and "i want to tone this
// thing down"). Both are read from the whip hand; no button is held or pressed for either:
//
//   WIDE SWING    a big wide level swing of the whip hand (the hand round the body through SWEEP_ARC degrees, fast,
//                 mostly level). Every monster in sight within SWEEP_REACH, in the 120 degrees in front of the swing
//                 (SWEEP_FAN either side of its middle), takes SWEEP_DMG, is knocked back and flinches; RSQ SlowMo
//                 is asked for slow motion when it hit something.
//   GROUND CRACK  a hard downward flick of the whip hand (fast down, then stopped). The thong flies to the floor where
//                 the hand's line meets it; the impact sends out a shockwave: every living hostile monster within
//                 SHOCK_M of it is thrown up into the air and outward and staggered, and RSQ SlowMo is asked for slow
//                 motion when it threw something. A boss or a monster of mass 1000 or more is staggered, not lifted.
//
// A SNAP TURN OR A HEAD TURN IS NEITHER (findings F1): the hand is measured against the body in the world's own axes
// (it was turned by the pawn's angle, which follows the headset, so a turn read as a fast hand), and the tic the
// tracking space turns, or the pawn's angle steps, is skipped with everything read before it (LashTick).
//
// The pointed crack at a monster, the snag (wrap, trip, interrupt, pin), the parry, the pickup fetch, the switch throw
// and Whip Style went the same day ("i want to tone this thing down"). Code only: not compiled, not run.
//
// 2026-12-23 (owner: "replace RSQ Whip mesh logic and sound with RSQ Castlevania whip, the chain form"; its numbers:
// "Castlevania's, all of them"). With Real Whip on (rsqwp_real, the default: real.zs) NO MOVE IS READ OFF THE HAND: the
// thong itself is the weapon and this file only lends it the shockwave (GroundImpact) and the targets' rules. With Real
// Whip off the moves are read here as before, three now: Castlevania's FORWARD LASH (a hard push forward, then a stop:
// the thong flies out along the hand's line to LASH_REACH and strikes what its outer part passes) between the two.
// Castlevania's numbers: the Wide Swing 70 (it was 8), the lash 160, each times the holy chain's 1.6; the swing's reach
// times the holy chain's 1.5. A barrel is RSQ Melee's to launch.
// 2026-12-24: every shootable thing is struck, as in Castlevania (Things).
extend class RSQWP_Whip
{
	// ---- the numbers that were here before 2026-11-27, unchanged unless said --------------------------------------
	const FLICK_MPS = 1.6;        // the Ground Crack's flick: the hand at least this fast DOWNWARD (m/s, against the body) ...
	const FLICK_STOP = 0.4;       // ... then down to this part of that tic's speed within FLICK_WIN tics: the snap
	const FLICK_WIN = 4;
	const LASH_GAP = 8;           // tics between two moves
	const CRACK_REACH = 4.5;      // metres: how far along the hand's line the Ground Crack looks for the floor
	const SWEEP_ARC = 70.0;       // degrees of the hand round the body within SWEEP_WIN tics
	const SWEEP_WIN = 8;
	const SWEEP_MPS = 2.0;        // the hand's average speed through it
	const SWEEP_REACH = 2.6;      // metres: the arm and the thong
	const SWEEP_FAN = 60.0;       // degrees either side of the swing's middle: 120 in all (was 75; owner 2026-11-27: "a nearly 120 arc")
	const SHOCK_THING = 30;       // what the shockwave does to a thing that is no monster (Castlevania's)
	const SWEEP_DMG = 70;         // x the chain's (chain.zs CHAIN_DMG). Castlevania's (owner 2026-12-23: "Castlevania's, all of them"); it was 8
	const SWEEP_PUSH = 7.0;       // map units a tic, the Wide Swing's knockback; the shockwave's push outward too
	const HEAVY_MASS = 1000;      // from this mass a monster is not pushed or lifted (the sweep's rule, named)
	// ---- chosen 2026-11-27 (owner: "damage + knockback + slomo", "sends enemies airborne with contextual slowmo") ---
	const SWEEP_SLOW_MS = 500;    // the Wide Swing's slow motion, asked of RSQ SlowMo: half a second
	const SHOCK_M = 3.0;          // metres: the shockwave's radius round the impact
	const SHOCK_LIFT = 10.0;      // map units a tic upward (the engine's jump is 8): about 1.5 m into the air
	const SHOCK_SLOW_MS = 1000;   // the Ground Crack's slow motion: a second
	const TURN_SKIP = 20.0;       // degrees: the pawn's angle stepping more than this in one tic is a snap turn, not a head

	Vector3 lsRel[NW];            // the whip hand against the body, the world's axes, room units
	bool    lsHave[NW];
	double  lsSpd[NW * 8];        // the last 8 tics' speeds, m/s (ring)
	Vector3 lsVel[NW * 8];        // and velocities, m/s, the world's axes (z up)
	double  lsYaw[NW * 8];        // the hand's bearing round the body, degrees, the world's
	int     lsAt[NW];
	int     lsLast[NW];           // the tic of the last move
	double  lsAng[NW];            // the pawn's angle last tic
	// 2026-12-14: each player's yaw steps of the last second (RSQWP_TurnGuard, the end of this file; fed every tic by
	// whip.zs TrackFrame, read by LashTick). It replaced the 12-12 stale-snap rule (STILL_UNITS, TURN_WAIT, lsLastRel,
	// lsTurnRel, lsStale, lsTurnTo).
	RSQWP_TurnGuard lsTurnG[MAXPLAYERS];

	static clearscope double M2U() {  double v = vr_vunits_per_meter; return v > 0 ? v : 34; }

	Vector3 LsVelAgo(int i, int ago) { return lsVel[i * 8 + (lsAt[i] - ago + 16) % 8]; }
	double  LsSpdAgo(int i, int ago) { return lsSpd[i * 8 + (lsAt[i] - ago + 16) % 8]; }
	double  LsYawAgo(int i, int ago) { return lsYaw[i * 8 + (lsAt[i] - ago + 16) % 8]; }

	// everything read of the hand so far is forgotten: the next tic only takes the hand's place
	void LsReset(int i)
	{
		lsHave[i] = false;
		for (int k = 0; k < 8; k++) { lsSpd[i * 8 + k] = 0; lsVel[i * 8 + k] = (0, 0, 0); lsYaw[i * 8 + k] = 0; }
	}

	// RSQ Gun Bonsai VR's Kill Rewards bits, by name (the whip loads without it): never a whip target.
	static clearscope bool NotATarget(Actor a)
	{
		if (!a) return true;
		String n = a.GetClassName();
		n = n.MakeLower();
		// (2026-12-24, when the whip began to strike every shootable thing, as Castlevania's does: nor the Series' own gibs,
		// RSQ Gore, nor what you set out yourself, RSQ Gadgets)
		return n.IndexOf("rsq_kr") == 0 || n.IndexOf("rsqgo_") == 0 || n.IndexOf("rsqga_") == 0;
	}

	// WHAT IS NO MONSTER AND CAN BE BROKEN (2026-12-24; the owner: "the same as the RSQ Castlevania whip in its behavior").
	// Castlevania's whip strikes every shootable thing: its candles and blocks. So does this one now: a lamp, a barrel, a
	// mod's crates. Gathered while a blow walks the things round it (ThingAdd) and struck after the walk (Things), because
	// RSQ Melee takes a barrel out of the map: the nearest is offered to it first, as before (AskBarrel); what it does not
	// launch takes the blow. Until 2026-12-24 the whip left all of them alone.
	transient Array<Actor> thingWho;
	transient Array<int> thingFor;
	void ThingAdd(Actor v, int dmg) { thingWho.Push(v); thingFor.Push(dmg); }
	int Things(int i, PlayerPawn pmo, int hand, Actor bar, String what)
	{
		int n = 0;
		Actor gone = null;
		if (bar && AskBarrel(pmo, hand, bar, what)) { gone = bar; n++; }
		for (int k = 0; k < thingWho.Size(); k++)
		{
			let v = thingWho[k];
			if (!v || v == gone || v.bDestroyed || v.Health <= 0) continue;
			Note(i, v, thingFor[k]);
			if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d THING t%d: %s (health %d) for %d", i, level.maptime, v.GetClassName(), v.Health, thingFor[k]);
			RSQWP_Perks.Hurt(v, pmo, pmo, thingFor[k], DmgType(), DMG_THRUSTLESS);
			n++;
		}
		thingWho.Clear(); thingFor.Clear();
		return n;
	}

	// COUNTS FOR ANY MOD THAT ASKS (service.zs "count.*"): how often each of the whip's moves has happened on this level,
	// a player. Looks at nothing and decides nothing.
	enum ETally { TL_OUT, TL_CRACK, TL_HIT, TL_PERFECT, TL_GROUND, TL_TOUCH, TL_SHIELD, TL_ASIDE, TL_BACK, TL_CATCH, TL_SWING, TL_LETGO, TL_FLAME, TL_WIDE, TL_LASH, TL_N }
	int tally[MAXPLAYERS * TL_N];
	void Count(PlayerPawn pmo, int what)
	{
		if (!pmo || !pmo.player) return;
		tally[pmo.PlayerNumber() * TL_N + what]++;
	}

	// RSQ SLOWMO, BY NAME (owner 2026-11-27: "slomo", "contextual slowmo"): its service's own door for another mod
	// (RSQSM_Service "start": the reason, the hold in milliseconds, speed 0 = the player's own World Speed row). Found by
	// name as util.zs WorldScale finds it; nothing happens without RSQ SlowMo, or with its Other / Unknown Mods row off.
	static void AskSlow(int ms)
	{
		let it = RSQWP_Lookup.Find("RSQSM_Service");
		Service s;
		while (s = it.Next())
		{
			if (s.GetInt("start", "whip", ms, 0, null) >= 0) return;
		}
	}

	// 2026-12-12 (owner, RSQ Melee: "Our punch hook or uppercut never reliably launched a barrel. I'd love a new solution";
	// his pick: ANY BLOW LAUNCHES A FLOOR BARREL -- "whip lash" named among them -- at whatever you look at): a barrel the
	// Wide Swing's fan or the Ground Crack's shockwave reaches is handed to RSQ Melee by name (RSQML_Service
	// "barrel.struck", the barrel and this hand), which sends it to the player's gaze target. The nearest one per move;
	// asked after the walk (Melee takes the barrel out of the map). Nothing without Melee, with its Any Blow Launches
	// Barrels row off, or for a thing Melee does not call a barrel (it answers 0): the whip leaves it alone, as before.
	static bool AskBarrel(PlayerPawn pmo, int hand, Actor b, String what)
	{
		if (!pmo || !b || b.bDestroyed || b.Health <= 0) return false;
		let s = RSQWP_Lookup.Find("RSQML_Service").Next();
		return s && s.GetInt("barrel.struck", what, pmo.PlayerNumber() * 2 + (hand & 1), 0, b) == 1;
	}
	// a candidate: shootable, standing, no monster, no player (Melee decides whether it is a barrel)
	static bool MaybeBarrel(Actor v, PlayerPawn pmo)
	{
		return v && v != pmo && !v.player && !v.bISMONSTER && v.bSHOOTABLE && !v.bNONSHOOTABLE && v.Health > 0 && !NotATarget(v);
	}

	// into its Pain state (the sweep's flinch, the shockwave's stagger): whatever it was doing is broken off
	static void Stagger(Actor v)
	{
		State pain = v.FindState("Pain");
		if (pain && !v.InStateSequence(v.CurState, pain)) v.SetState(pain);
	}

	// ---- every tic, per whip (whip.zs WorldTick2) -------------------------------------------------------------------
	void LashTick(int i, PlayerPawn pmo, int hand)
	{
		// no hand to read (a menu just closed, a save, the first tics): nothing read across it is a move
		if (!RSQWP_Util.PoseGood(pmo, hand)) { LsReset(i); lsLast[i] = level.maptime + 2; return; }
		Vector3 eye = pmo.pos + (0, 0, SteadyEye(pmo));
		// 2026-11-27 (findings F1; owner: a snap turn or a head turn must not trigger either move): the hand against the
		// body in the WORLD's axes. It was turned by minus the pawn's angle, and on QuestZDoom that angle follows the
		// headset, so turning the head put speed into a still hand.
		Vector3 rel = ToRoom(BodyHand(pmo, hand)) - ToRoom(eye);
		// ... and the tic the tracking space turns (a snap or stick turn: whip.zs TrackFrame, the Classic crack's guard),
		// or the pawn's angle steps by more than TURN_SKIP (the rig, 11-02: it took a 45 degree snap one tic before the
		// controllers did), is skipped, with every sample before it; no move for LASH_GAP tics after
		double step = lsHave[i] ? abs(Actor.DeltaAngle(lsAng[i], pmo.angle)) : 0.0;
		lsAng[i] = pmo.angle;
		// 2026-12-12 (owner: "everything should have this fix", RSQ Melee's rule, rig: /home/claude/proof/snapfire): only
		// the turn's own tic was skipped. The hand is written per drawn frame, so on the pawn's step it often still holds
		// the pre-turn frame, and at a low frame rate the frame that turns it can come several tics later; TrackFrame's
		// turnTic catches that arrival only when both controllers' yaws and the frame-matched offsets step on the SAME tic,
		// and hpRel comes through an event. The 12-12 rule skipped the first move after a stale snap tic again.
		// 2026-12-14 (owner: "snap turn still fires attacks when snap-turning rapidly"; RSQ Melee's RSQML_TurnGuard, the same
		// code): that rule kept ONE stale flag, and a run of snaps broke it (a living hand moving on a step's tic cleared it;
		// the one-frame lag turns the hand out and back, two moves for one step; a second step reset it before the first
		// turn arrived): the late arrivals of a run one way, 45 + 45 degrees of the hand's bearing round the body in a few
		// tics at a turn's speed, were a Wide Swing. Now RSQWP_TurnGuard keeps the yaw steps of the last second, and a move
		// of the hand round the body that a turn by a combination of them explains is that turn arriving: it is taken out
		// of the move, and the bearings read so far are turned with it, so the Wide Swing's arc and speed are the arm's
		// alone. A still hand reads ~0 however many snaps, however late; a real swing in or right after the run reads as
		// before. The step's own tic (and TrackFrame's) is still skipped with everything before it.
		if (turnTic[i / 2] == level.maptime || step > TURN_SKIP)
		{
			LsReset(i);
			lsLast[i] = level.maptime;
			RealQuiet(i, 3);               // real.zs: and the real whip makes no crack out of a turn
			return;
		}
		if (!lsHave[i]) { lsRel[i] = rel; lsHave[i] = true; return; }
		Vector3 d = rel - lsRel[i];
		let tg = lsTurnG[i / 2];
		double ta = tg ? tg.Fit(lsRel[i], rel) : 0;
		if (ta != 0)
		{
			Vector3 dT = rel - RSQWP_TurnGuard.TurnBy(lsRel[i], ta);
			if (dT.Length() < d.Length())
			{
				d = dT;
				for (int k = 0; k < 8; k++) lsYaw[i * 8 + k] = Actor.Normalize180(lsYaw[i * 8 + k] + ta);
			}
		}
		lsRel[i] = rel;
		if (d.Length() > 24) return;   // a teleport or a pose jump, not an arm
		Vector3 v = d * TICRATE / M2U();
		lsAt[i] = (lsAt[i] + 1) % 8;
		lsVel[i * 8 + lsAt[i]] = v;
		lsSpd[i * 8 + lsAt[i]] = v.Length();
		lsYaw[i * 8 + lsAt[i]] = atan2(rel.y, rel.x);
		if (wstate[i] != ST_OUT || reachTic[i] > 0 || level.maptime - lsLast[i] < LASH_GAP) return;
		// THE REAL WHIP (real.zs, Real Whip on): no move is read off the hand. What the thong does is the move: its tip past
		// the speed of a crack is the crack, wherever it is; the three below are the whip with Real Whip off.
		if (realOn) return;
		if (Sweep(i, pmo, hand)) return;
		if (ForwardLash(i, pmo, hand)) return;
		GroundCrack(i, pmo, hand);
	}

	// THE WIDE SWING: the hand's bearing round the body has turned through SWEEP_ARC in SWEEP_WIN tics, fast and level
	// (the sweep's own test, unchanged). 2026-11-27 (owner: "damage + knockback + slomo in a nearly 120 arc on front of
	// me"): the fan is 60 degrees either side of the swing's middle, other mods are told before the damage (findings
	// F8), and RSQ SlowMo is asked when it hit something.
	bool Sweep(int i, PlayerPawn pmo, int hand)
	{
		double turned = 0, spd = 0, flat = 0, up = 0;
		for (int a = 0; a < SWEEP_WIN - 1; a++)
		{
			turned += Actor.DeltaAngle(LsYawAgo(i, a + 1), LsYawAgo(i, a));
			Vector3 v = LsVelAgo(i, a);
			spd += v.Length(); flat += v.xy.Length(); up += abs(v.z);
		}
		spd /= SWEEP_WIN - 1;
		if (abs(turned) < SWEEP_ARC || spd < SWEEP_MPS || up > flat * 0.6) return false;
		lsLast[i] = level.maptime;
		// the fan's middle: where the hand was halfway through (its bearing is the world's already)
		double mid = Actor.Normalize180(LsYawAgo(i, SWEEP_WIN / 2));
		double reach = SWEEP_REACH * CHAIN_LEN * M2U();
		int n = 0;
		Actor bar = null;
		double barD = 1e9;
		let it = BlockThingsIterator.Create(pmo, reach);
		while (it.Next())
		{
			let v = it.thing;
			// 2026-12-12 (RSQ Melee's Any Blow, AskBarrel above): the nearest barrel-like thing in the fan, in sight
			if (MaybeBarrel(v, pmo))
			{
				Vector2 tb = v.pos.xy - pmo.pos.xy;
				double db = tb.Length();
				if (db - v.radius <= reach && db < barD && abs(Actor.DeltaAngle(mid, atan2(tb.y, tb.x))) <= SWEEP_FAN
					&& pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) { bar = v; barD = db; }
				if (db - v.radius <= reach && !JustHit(i, v) && abs(Actor.DeltaAngle(mid, atan2(tb.y, tb.x))) <= SWEEP_FAN
					&& pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) ThingAdd(v, int(SWEEP_DMG * CHAIN_DMG));
				continue;
			}
			// 2026-12-12 code read: + bFRIENDLY. The swing hurt, pushed and staggered friendly monsters (allies, Brutal
			// Doom's marines) in its fan, while the Ground Crack's shockwave already skipped them; now both do.
			if (!v || v == pmo || v.player || v.Health <= 0 || !v.bSHOOTABLE || v.bNONSHOOTABLE || !v.bISMONSTER || v.bFRIENDLY || NotATarget(v) || JustHit(i, v)) continue;
			Vector2 to = v.pos.xy - pmo.pos.xy;
			if (to.Length() - v.radius > reach) continue;
			if (abs(Actor.DeltaAngle(mid, atan2(to.y, to.x))) > SWEEP_FAN) continue;
			if (!pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			Note(i, v); RSQWP_Events.Whipped(v, pmo);   // noted BEFORE the blow (service.zs), so a scorer hearing the death reads it
			RSQWP_Perks.Hurt(v, pmo, pmo, int(SWEEP_DMG * CHAIN_DMG), DmgType(), DMG_THRUSTLESS);
			if (!v || v.bDestroyed || v.Health <= 0) { n++; continue; }
			Vector2 away = to.Length() > 0.01 ? to.Unit() : Actor.AngleToVector(mid, 1);
			if (!v.bDONTTHRUST && v.Mass < HEAVY_MASS) v.vel.xy += away * SWEEP_PUSH * clamp(400.0 / max(v.Mass, 50), 0.3, 2.0);
			Stagger(v);
			n++;
		}
		n += Things(i, pmo, hand, bar, "whip lash");
		Count(pmo, TL_WIDE);
		Noise(pmo, 'crack', pmo.pos + (Actor.AngleToVector(mid, reach * 0.7), SteadyEye(pmo) * 0.8));
		Buzz(pmo, hand, 0.9, 6);
		if (n > 0) AskSlow(SWEEP_SLOW_MS);
		if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d WIDE SWING t%d: %.0f degrees at %.1f m/s, middle %.0f, %d hit", i, level.maptime, turned, spd, mid, n);
		return true;
	}

	// THE GROUND CRACK (owner 2026-11-27: "if i crack down to the ground the impact sends out a shockwave"): a hard
	// downward flick. The flick reader's own numbers, read downward: the hand's fastest downward tic of the last
	// FLICK_WIN at FLICK_MPS or more, more down than across in that tic, and the hand now at FLICK_STOP of that tic's
	// speed or less. The thong then flies to the floor (whip.zs Reach) and lands REACH_TICS later (GroundImpact).
	bool GroundCrack(int i, PlayerPawn pmo, int hand)
	{
		double dn = 0;
		int at = 0;
		for (int a = 1; a <= FLICK_WIN; a++)
		{
			Vector3 va = LsVelAgo(i, a);
			double vz = -va.z;
			if (vz > dn) { dn = vz; at = a; }
		}
		if (dn < FLICK_MPS) return false;
		Vector3 pv = LsVelAgo(i, at);
		if (dn < pv.xy.Length()) return false;                      // across more than down: not a crack at the ground
		if (LsSpdAgo(i, 0) > pv.Length() * FLICK_STOP) return false;   // the hand has not stopped yet
		lsLast[i] = level.maptime;
		// WHERE IT LANDS: where the whip hand's line meets the floor within CRACK_REACH; if the line meets no floor
		// there (it ends in the air, or on a wall or a ceiling), the floor straight under where the line ends
		// 2026-12-12 code read: the frame-matched hand (BodyHand), not the raw pose, which trails by up to a tic of travel:
		// a crack made running landed behind where the hand pointed
		Vector3 org = BodyHand(pmo, hand);
		Vector3 dir = RSQWP_Util.MapDir(RSQWP_Util.HandYaw(pmo, hand), RSQWP_Util.HandPitch(pmo, hand));
		double reach = CRACK_REACH * M2U();
		let tr = GetTracer();
		tr.shooter = pmo;
		Vector3 pt = org + dir * reach;
		bool onFloor = false;
		if (tr.Trace(org, level.PointInSector(org.xy), dir, reach, 0, RSQWP_Tracer.WALLMASK, true, pmo) && tr.Results.HitType != TRACE_HitNone)
		{
			onFloor = tr.Results.HitType == TRACE_HitFloor;
			pt = onFloor ? tr.Results.HitPos : org + dir * max(8.0, tr.Results.Distance - 4);
		}
		if (!onFloor)
		{
			if (tr.Trace(pt, level.PointInSector(pt.xy), (0, 0, -1), 4096, 0, RSQWP_Tracer.WALLMASK, true, pmo) && tr.Results.HitType == TRACE_HitFloor)
				pt = tr.Results.HitPos;
			else
				pt = (pt.x, pt.y, level.PointInSector(pt.xy).floorplane.ZatPoint(pt.xy));
		}
		reachPt[i] = pt;
		reachTic[i] = REACH_TICS; flyOf[i] = REACH_TICS; flyTic[i] = REACH_TICS + FLY_HOLD;     // chain.zs Fly: the thong rolls out to the spot
		reachKind[i] = 1;
		Noise(pmo, 'swish', org);
		Buzz(pmo, hand, 0.6, 3);
		if ((rsqwp_debug != 0))
			Console.Printf("T_WPW %d GROUND CRACK t%d: down %.1f m/s, now %.1f; the floor at (%.0f %.0f %.0f), %s", i, level.maptime, dn, LsSpdAgo(i, 0), pt.x, pt.y, pt.z, onFloor ? "on the hand's line" : "under the line's end");
		return true;
	}

	// THE IMPACT (whip.zs Reach, when the thong lands): a ring and dust, the heavy crack, and the shockwave. Every living
	// hostile monster within SHOCK_M of the spot, in the player's sight, is told to other mods (RSQWP_Events.Whipped),
	// thrown up (SHOCK_LIFT) and outward (the Wide Swing's push, by its mass as there) and staggered; a boss, a monster
	// that cannot be pushed, or one of HEAVY_MASS or more is only staggered; one that flies is pushed, not lifted. No
	// damage: his words give the shockwave none. RSQ SlowMo is asked when it caught at least one.
	void GroundImpact(int i, PlayerPawn pmo, int hand, Vector3 at, double size = 1.0)
	{
		double r = SHOCK_M * M2U() * size;     // size: the real whip's crack on the floor, by its speed (real.zs); 1 as it was
		Noise(pmo, 'crackheavy', at);
		RSQWP_Looks.Spark(at + (0, 0, 4), 'crack');
		RSQWP_Looks.Ring(at, r);
		Buzz(pmo, hand, 1.0, 6);
		int n = 0, lifted = 0;
		// RSQ SCORE, BY NAME (2026-11-27; owner, on Score and today's Whip: "New rows for new moves"): the shockwave deals
		// no blow, so Score is told that this player's Ground Crack caught the monster ("touch" ground.crack, as RSQ Melee
		// and the Saber tell it their moves). Its Ground Crack row and its combos read it. Nothing without RSQ Score.
		Service score = RSQWP_Lookup.Find("RS_ScoreService").Next();
		Actor bar = null;
		double barD = 1e9;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, 64, r, false);
		while (it.Next())
		{
			let v = it.thing;
			// 2026-12-12 (RSQ Melee's Any Blow, AskBarrel above): the nearest barrel-like thing the wave reaches
			if (MaybeBarrel(v, pmo))
			{
				double db = (v.pos.xy - at.xy).Length();
				if (db - v.radius <= r && db < barD && v.pos.z <= at.z + r && v.pos.z + v.height >= at.z - r) { bar = v; barD = db; }
				// (Castlevania: the shockwave puts out candles and cracks blocks for 30; monsters are only thrown)
				if (db - v.radius <= r && !JustHit(i, v) && v.pos.z <= at.z + r && v.pos.z + v.height >= at.z - r
					&& pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) ThingAdd(v, SHOCK_THING);
				continue;
			}
			if (!v || v == pmo || v.player || v.Health <= 0 || !v.bSHOOTABLE || v.bNONSHOOTABLE || !v.bISMONSTER || v.bFRIENDLY || NotATarget(v) || JustHit(i, v)) continue;
			Vector2 to = v.pos.xy - at.xy;
			double l = to.Length();
			if (l - v.radius > r) continue;
			if (v.pos.z > at.z + r || v.pos.z + v.height < at.z - r) continue;   // a floor above or below the wave
			if (!pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			Note(i, v); RSQWP_Events.Whipped(v, pmo);
			if (score) score.GetInt("touch", "ground.crack", pmo.PlayerNumber(), 0, v);
			if (!v.bBOSS && !v.bDONTTHRUST && v.Mass < HEAVY_MASS)
			{
				Vector2 away = l > 0.01 ? to / l : Actor.AngleToVector(pmo.angle, 1);
				v.vel.xy += away * SWEEP_PUSH * clamp(400.0 / max(v.Mass, 50), 0.3, 2.0);
				if (!v.bNOGRAVITY) { v.vel.z = max(v.vel.z, SHOCK_LIFT); lifted++; }
			}
			Stagger(v);
			n++;
		}
		Things(i, pmo, hand, bar, "whip crack");
		if (n > 0) AskSlow(SHOCK_SLOW_MS);
		if ((rsqwp_debug != 0))
			Console.Printf("T_WPW %d IMPACT t%d at (%.0f %.0f %.0f): %d in the shockwave, %d thrown up", i, level.maptime, at.x, at.y, at.z, n, lifted);
	}

	// ---- THE FORWARD LASH (from RSQ Castlevania, 2026-12-23; there from RS Dracula, 2026-12-12). Real Whip off only. -----
	// Richter's whip in SotN is a straight crack forward (src/ric/pl_whip.c: the pieces snap out from the hand along
	// his facing, the tip pieces carry the hitbox). In VR: a hard forward push of the whip hand, then a stop (the same
	// snap the Ground Crack reads, aimed forward): the thong flies out along the line the hand points, to LASH_REACH, in
	// LASH_TICS, and everything along its outer part is struck (LashImpact). More forward than down, or it is a Ground
	// Crack; a level arc round the body is the Wide Swing, read first. Design: 3BH-2 (crack by speed, the original's
	// reach, no faster than the original's attack).
	const LASH_MPS = 2.0;         // the hand's forward speed at the push's fastest tic, m/s
	const LASH_REACH = 120.0;     // map units: the holy chain's (Castlevania's level 3; its leather whip reaches 72, about the original's cracked length)
	const LASH_TICS = 3;          // the snap's flight: faster than the Ground Crack's REACH_TICS
	const LASH_COOL = 12;         // tics between two lashes: about the original's whip attack rate [C: pl_setstep.c timing]
	const LASH_DMG = 160;         // x the chain's (chain.zs CHAIN_DMG): the original's four hits of 25 and their 15 splash in one
	const LASH_PUSH = 4.0;        // map units a tic, along the lash

	bool ForwardLash(int i, PlayerPawn pmo, int hand)
	{
		if (level.maptime - lsLast[i] < LASH_COOL) return false;
		Vector2 face = Actor.AngleToVector(pmo.angle, 1);
		double best = 0; int at = 0;
		for (int a = 1; a <= FLICK_WIN; a++)
		{
			Vector3 va = LsVelAgo(i, a);
			double fwd = va.xy dot face;
			if (fwd > best) { best = fwd; at = a; }
		}
		if (best < LASH_MPS) return false;
		Vector3 pv = LsVelAgo(i, at);
		double side = abs(pv.xy dot (-face.y, face.x));
		if (side > best || -pv.z > best) return false;                  // across, or down: the swing's or the crack's
		if (LsSpdAgo(i, 0) > pv.Length() * FLICK_STOP) return false;   // the hand has not stopped yet
		lsLast[i] = level.maptime;
		Vector3 org = RSQWP_Util.HandPos(pmo, hand);
		Vector3 dir = RSQWP_Util.MapDir(RSQWP_Util.HandYaw(pmo, hand), RSQWP_Util.HandPitch(pmo, hand));
		Vector3 pt = org + dir * LASH_REACH;
		let tr = GetTracer();
		tr.shooter = pmo;
		if (tr.Trace(org, level.PointInSector(org.xy), dir, LASH_REACH, 0, RSQWP_Tracer.WALLMASK, true, pmo) && tr.Results.HitType != TRACE_HitNone)
			pt = org + dir * max(8.0, tr.Results.Distance - 2);         // a wall or floor stops it short
		reachPt[i] = pt;
		reachTic[i] = LASH_TICS; flyOf[i] = LASH_TICS; flyTic[i] = LASH_TICS + FLY_HOLD;
		reachKind[i] = 2;
		Noise(pmo, 'swish', org);
		Buzz(pmo, hand, 0.5, 2);
		if ((rsqwp_debug != 0))
			Console.Printf("T_WPW %d FORWARD LASH t%d: forward %.1f m/s, tip (%.0f %.0f %.0f)", i, level.maptime, best, pt.x, pt.y, pt.z);
		return true;
	}

	// THE LASH LANDS: the crack at the tip, and every living shootable thing whose body the outer 60% of the line
	// passes within its radius (plus the thong's own 6) is struck, flinches and is pushed along the lash.
	void LashImpact(int i, PlayerPawn pmo, int hand, Vector3 tip)
	{
		Vector3 org = RSQWP_Util.HandPos(pmo, hand);
		Vector3 seg = tip - org;
		double len = seg.Length();
		if (len < 1) return;
		Vector3 dir = seg / len;
		Noise(pmo, 'crack', tip);
		RSQWP_Looks.Spark(tip, 'crack');
		Buzz(pmo, hand, 1.0, 4);
		int n = 0;
		// every shootable thing, as Castlevania's; the nearest that is no monster is offered to RSQ Melee first (Things)
		Actor bar = null;
		double barD = 1e9;
		let it = BlockThingsIterator.CreateFromPos(tip.x, tip.y, tip.z, 64, len + 32, false);
		while (it.Next())
		{
			let v = it.thing;
			bool barrel = MaybeBarrel(v, pmo);
			if (!barrel && (!v || v == pmo || v.player || v.Health <= 0 || !v.bSHOOTABLE || v.bNONSHOOTABLE || !v.bISMONSTER || v.bFRIENDLY || NotATarget(v) || JustHit(i, v))) continue;
			// the nearest point of the line to the thing's middle, on the outer part of the lash
			Vector3 mid = v.pos + (0, 0, v.height / 2);
			double u = clamp((mid - org) dot dir, len * 0.4, len);       // the nearest point of the OUTER part to it
			Vector3 near = org + dir * u;
			if ((near.xy - mid.xy).Length() > v.radius + 6) continue;
			if (near.z < v.pos.z - 6 || near.z > v.pos.z + v.height + 6) continue;
			if (!pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			if (barrel)
			{
				if (!JustHit(i, v)) ThingAdd(v, int(LASH_DMG * CHAIN_DMG));
				if (u < barD) { bar = v; barD = u; }
				continue;
			}
			Note(i, v); RSQWP_Events.Whipped(v, pmo);
			RSQWP_Perks.Hurt(v, pmo, pmo, int(LASH_DMG * CHAIN_DMG), DmgType(), DMG_THRUSTLESS);
			n++;
			if (!v || v.bDestroyed || v.Health <= 0) continue;
			if (!v.bDONTTHRUST && v.Mass < HEAVY_MASS) v.vel.xy += dir.xy * LASH_PUSH * clamp(400.0 / max(v.Mass, 50), 0.3, 2.0);
			Stagger(v);
		}
		n += Things(i, pmo, hand, bar, "whip lash");
		Count(pmo, TL_LASH);
		if ((rsqwp_debug != 0))
			Console.Printf("T_WPW %d LASH LANDS t%d at (%.0f %.0f %.0f): %d struck", i, level.maptime, tip.x, tip.y, tip.z, n);
	}
}

// THE SNAP-TURN GUARD (2026-12-14; owner: "snap turn still fires attacks when snap-turning rapidly"). The SAME code as RSQ
// Melee's RSQML_TurnGuard (Melee/zscript/rsqml/core.zs, whose header says why the 12-12 counting rule failed and how this
// one reads), BD22 VR's RSVR_TurnGuard and the shared readers' copies (<P>_ThrowTurnGuard, <P>_GTurnGuard), under this
// mod's own name (every copy must load beside every other). Change one, change them all. Read by LashTick (the Wide Swing and the Ground Crack); fed by whip.zs TrackFrame.
class RSQWP_TurnGuard play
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
