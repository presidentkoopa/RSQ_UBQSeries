// CARRYING IT. One object per hand, from the catch until you let go.
//
// A PLAIN EventHandler, NOT A StaticEventHandler, and that is load-bearing.
//
// The saved flags below are the ONLY record that a held object was ever normal.
// The object's own flags are serialized by the engine; if the backup that undoes
// them is not serialized alongside, a save taken while you are holding something
// restores the MODIFIED object and loses the record of what it used to be --
// permanently weightless, permanently unpickable, and nothing in the log.
//
// A plain EventHandler's fields are serialized with the level. A
// StaticEventHandler is marked transient and its fields are NOT. So the split is
// forced: measurement may be static, held-object state may not.
//
// =========================================================================
// THE CARRY IS A SPRING, NOT A TELEPORT (report §3.3, every Quest grab agrees)
// =========================================================================
//
//   vel = palmVel * share + (target - pos) * k,   clamped to vmax
//
// SetOrigin is a teleport: it puts the object through the wall you hold it
// against, and there is nothing to push back. Asking for a VELOCITY lets the
// engine's own movement do the collision -- so pinning something against a wall
// is not a feature anyone writes, it is what happens when the hand keeps asking
// and the wall keeps refusing. And that refusal is measurable: STRAIN, the
// distance between where the hand wants the object and where it is, which the
// rumble plays (feel.zs) and which ends the hold if it goes on too long.
//
// MASS DECIDES THE SPRING. `share` is the same k/(k+kg) the pull steers on:
//   - the FEED-FORWARD term (palm velocity x share) is what makes a clip stay
//     glued to the hand through a fast move, and a barrel trail behind it;
//   - k (rsqdg_hold_k x (0.33 + 0.67 share)) is how hard the lag is pulled in;
//   - vmax (x sqrt(share), floor 0.3) is how fast the ARM can haul it.
// THE BODY'S OWN MOTION IS FED FORWARD IN FULL, and only the arm's part is
// scaled by mass. Found in review: scaling the whole palm delta made walking
// with a barrel a permanent 0.8 m lag -- constant "strain", constant rumble --
// and running past vmax dropped it. You carry a barrel at walking pace; it is
// your arm that cannot whip it about.
// So weight is felt in the hand's motion with no extra rule for it.
//
// THE TARGET IS A STAND-OFF, not the palm (D5, report §13): a short distance
// ahead of the hand along where it points, plus the object's own half-size --
// so a barrel sits in front of your hand rather than inside your view, and
// pointing the hand at a wall puts the object on the wall.
class RSQDG_Hold : EventHandler
{
	private Actor held[2];

	// ---- the borrowed state, one owner --------------------------------------
	//
	// Captured BEFORE the first mutation and restored on every exit. The flight
	// hands the object over with its TRUE flags already put back, precisely so
	// that what gets saved here is the truth rather than what the flight
	// imposed. That handover order is not incidental -- it is the whole fix for
	// the trap the desktop tree documents three times.
	private bool   savedNoGrav[2];
	private bool   savedThruActors[2];
	private bool   savedSpecial[2];
	private bool   savedCorpse[2];
	private double savedRadius[2];
	private double savedHeight[2];
	private bool   savedShoot[2];

	// BOTH HANDS ON IT (owner 2026-10-31, picked "two-hand lift"): the other palm on the held thing, that hand empty.
	// It then handles as if rsqdg_two_hand times lighter -- follows faster, sags less, throws harder -- and sits
	// between the two hands. Read fresh every tic; the release reads the last tic's.
	private bool   two[2];

	// ---- A HELD THING TURNS WITH THE WRIST (rs_held.zs, rs_hold_rotate) -------
	//
	// WorldHands' carry: a held sprite gets +ROLLSPRITE/+ROLLCENTER/
	// +INTERPOLATEANGLES and its roll follows the controller's (NEGATED -- "turning
	// the wrist one way rolled the barrel the other", headset 2026-08-28); a held
	// VOXEL also takes the hand's pitch (negated: HandPitch is up-positive, Actor
	// pitch down-positive) and yaw, because a voxel has a front and a top and all
	// three angles show. Stock QZD draws a voxel's pitch and roll only with
	// UseActorPitch/UseActorRoll, which SetModelFlag gives this one actor; its
	// middle is kept on the hand with WorldOffset (RSQDG_Turn.Fix, flight.zs).
	//
	// ONE CHANGE, AND THE GESTURE FORCES IT. WorldHands holds on a squeeze, so the
	// wrist is free; here the PALM POSE is the hold (or, since 11-07, the grip owns a walk-up carry: near.zs), and the hand is rolled
	// a quarter turn while carrying. Taken literally, every held thing would lie on
	// its side. So the roll is the wrist's turn SINCE THE CATCH: the thing arrives
	// upright and tips as you tip your wrist (within the palm tolerance, +-30 deg).
	//
	// Every borrowed angle and flag is saved first and put back on every exit.
	private bool    turnOn[2];
	private bool    tSprite[2], tCentre[2], tInterp[2], tVoxel[2];
	private double  tRoll[2], tPitch[2], tAngle[2], tRef[2];
	private Vector3 tOfs[2];

	// A FREEZE, rather than a target recomputed when the pose lies.
	//
	// The VR hand fields do not freeze when a menu opens -- they COLLAPSE TO
	// THE BODY (hw_vrmodes.cpp:442; the real write is gated on menuactive,
	// hw_openxrdevice.cpp:568). A carry that chased the live hand point would
	// haul the object into the player's chest for as long as the menu stayed
	// open, then fling it back out. So a bad pose stops the object dead where
	// it is, and refuses to read the release as a throw.
	private bool frozen[2];
	// 2026-12-12 code read (combined rig round 4, lo 20): the held thing stood in a frozen world last tic (WorldTick)
	private bool worldHeld[2];

	// The spring's memory: last tic's palm (for the feed-forward) and the
	// strain it measured.
	private Vector3 lastPalm[2];
	private Vector3 lastBody[2];
	private bool    havePalm[2];
	private double  strainM[2];
	private int     strainTics[2];

	// HOW LONG A HOLD SURVIVES BEING HELD BACK. Half a second at more than
	// rsqdg_hold_break metres short: the object is behind a wall, or you walked
	// away from where it is stuck. Let go of it there, rather than tow it
	// through the geometry or keep it straining for ever.
	const BREAK_TICS = 18;

	// A palm that moves further than this in one tic did not move, it was
	// moved -- a teleport, a level-start pose. No feed-forward from that.
	const PALM_JUMP = 64.0;

	static RSQDG_Hold Get()
	{
		return RSQDG_Hold(RSQDG_CvKeep.Handler("RSQDG_Hold"));
	}

	bool HandIsFull(int hand) const
	{
		return (hand == 0 || hand == 1) && held[hand] != null;
	}

	Actor HeldBy(int hand) const
	{
		return (hand == 0 || hand == 1) ? held[hand] : null;
	}

	bool IsHeld(Actor a) const
	{
		return a && (held[0] == a || held[1] == a);
	}

	// Metres the object is short of where the hand wants it. 0 when empty.
	double Strain(int hand) const
	{
		return (hand == 0 || hand == 1) && held[hand] ? strainM[hand] : 0;
	}

	// What both hands are carrying, in kilograms. The burden token reads it.
	double CarriedKg() const
	{
		double kg = 0;
		for (int h = 0; h < 2; h++)
			if (held[h]) kg += RSQDG_Mass.Kg(held[h]);
		return kg;
	}

	// ---- taking it ---------------------------------------------------------
	//
	// Called by the flight on a successful catch, with the object's true flags
	// already restored. Returns false if it could not be taken, so the caller
	// can leave it in the air rather than dropping it on a refusal.
	bool Take(int hand, Actor a, PlayerInfo p)
	{
		if (hand != 0 && hand != 1 || !a) return false;
		if (held[hand]) return false;

		// NOT OUT OF THE OTHER HAND. Two holders would each save the object's
		// state before touching it, so the second records what the first already
		// changed as the "original". Whichever releases last restores that
		// fiction and the true values are gone.
		if (held[1 - hand] == a) return false;

		// The settle list may still be lending it pass-through (throw.zs).
		let settler = RSQDG_Throw.Get();
		if (settler) settler.Unsettle(a);

		savedNoGrav[hand]     = a.bNOGRAVITY;
		savedThruActors[hand] = a.bTHRUACTORS;
		savedSpecial[hand]    = a.bSPECIAL;
		savedCorpse[hand]     = a.bCORPSE;
		savedRadius[hand]     = a.Radius;
		savedHeight[hand]     = a.Height;
		savedShoot[hand]      = a.bSHOOTABLE;
		// A BODY SHIELD (owner 2026-10-31): a held corpse stops bullets. A corpse is not shootable; while it is held it
		// is, and with its health at or below 0 DamageMobj does nothing to it -- the bullet just stops there. A barrel
		// is shootable already (and goes off when it is hit, held or not). Fireballs: ShieldTick.
		// (The Body Shield row rules; the 11-02 patch tree's wear-out was removed with the grab tree, 0.99a item 17.)
		if (Shieldy(a) && a.Health <= 0 && RSQDG_Reach.Flag("rsqdg_body_shield", p, true)) a.bSHOOTABLE = true;

		// Weightless while carried, pass-through so it does not fight your own
		// collision cylinder, and not collectable by walking over your own hand.
		a.bNOGRAVITY  = true;
		a.bTHRUACTORS = true;
		a.bSPECIAL    = false;
		a.Vel = (0, 0, 0);

		// A PICKUP'S RADIUS IS ITS TRIGGER, not its body (a clip is radius 20,
		// the same as a shotgun guy). Carried at that size, a clip stops 20
		// units from every wall you reach toward. Capped at its own half-height
		// -- the flight's lesson again -- and only for pickups: a barrel's
		// radius IS the barrel.
		if (a is "Inventory")
		{
			double thin = max(RSQDG_Reach.Num("rsqdg_flight_radius", p, 2.0),
				min(a.Radius, a.Height * 0.5));
			if (a.Radius > thin) a.A_SetSize(thin, a.Height);
		}

		held[hand] = a; restClean = false;
		TellHeld(hand);
		frozen[hand] = false;
		worldHeld[hand] = false;
		palmWait[hand] = 0;
		// THE THROW IS OF WHAT THE HAND DOES WHILE IT HOLDS IT (owner 2026-11-22, the pulled barrel): the throw window is
		// cleared, so the pull's own flick toward you -- or the reach to it -- can never be what a quick throw reads.
		// Every take comes here, a catch and a walk-up alike.
		let aimT = RSQDG_Aim.Get();
		if (aimT) aimT.ForgetPalm(hand);
		havePalm[hand] = false;
		strainM[hand] = 0;
		strainTics[hand] = 0;
		turnOn[hand] = false;
		if (p.mo) tRef[hand] = RSQDG_Reach.Roll(p.mo, hand);

		if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
			Console.Printf("[RSQDG] hand %d CAUGHT %s (%.1f kg)", hand, a.GetClassName(), RSQDG_Mass.Kg(a));
		return true;
	}

	// A corpse that got up while in your hand (an Arch-Vile) is a monster now,
	// at its living size; giving it back the corpse's size would make a
	// quarter-height imp. The flight has the same guard.
	private bool Raised(int hand, Actor a) const
	{
		return savedCorpse[hand] && a.Health > 0 && !a.bCORPSE;
	}

	// Every borrowed thing back, in one place. Every exit goes through here.
	//
	// BUT NOT ALWAYS AT ONCE (review): the object may be overlapping the
	// player or a wall it was pinned to, and a solid barrel turned solid
	// inside a solid player locks both; a clip widened back to its trigger
	// radius inside a wall cannot move. So gravity comes back now, and the
	// rest -- collision, size, collectability -- is handed to the settle list
	// (throw.zs), which puts each back the first tic it fits. One owner of
	// the remaining backup: the settler, from this line on.
	private void Restore(int hand, Actor a, int minTics = 0)
	{
		Unturn(hand, a);
		a.bNOGRAVITY = savedNoGrav[hand];
		if (!Raised(hand, a)) a.bSHOOTABLE = savedShoot[hand];
		double r = Raised(hand, a) ? a.Radius : savedRadius[hand];
		double h = Raised(hand, a) ? a.Height : savedHeight[hand];
		let th = RSQDG_Throw.Get();
		if (th)
		{
			th.Settle(a, savedThruActors[hand], savedSpecial[hand], r, h, minTics);
			return;
		}
		a.bTHRUACTORS = savedThruActors[hand];
		a.bSPECIAL    = savedSpecial[hand];
		if (a.Radius != r || a.Height != h) a.A_SetSize(r, h);
	}

	// ---- the turn ---------------------------------------------------------------
	private void Turn(int h, Actor a, PlayerPawn pmo, PlayerInfo p)
	{
		if (!rsqdg_hold_turn) { Unturn(h, a); return; }
		if (!turnOn[h])
		{
			turnOn[h]  = true;
			tSprite[h] = a.bROLLSPRITE;
			tCentre[h] = a.bROLLCENTER;
			tInterp[h] = a.bINTERPOLATEANGLES;
			tRoll[h]   = a.Roll;
			tPitch[h]  = a.Pitch;
			tAngle[h]  = a.Angle;
			tOfs[h]    = a.WorldOffset;
			tVoxel[h]  = false;
		}
		a.bROLLSPRITE = true;
		a.bROLLCENTER = true;
		a.bINTERPOLATEANGLES = true;
		double before = a.Roll;
		a.Roll = tRoll[h] - RSQDG_Reach.NormDeg(RSQDG_Reach.Roll(pmo, h) - tRef[h]);
		if (RSQDG_Voxels.Drawn(a, p))
		{
			if (!tVoxel[h])
			{
				a.SetModelFlag(MDL_USEACTORPITCH | MDL_USEACTORROLL);
				tVoxel[h] = true;
			}
			a.Pitch = -RSQDG_Reach.Pitch(pmo, h);
			a.Angle = RSQDG_Reach.Yaw(pmo, h);
			a.WorldOffset = tOfs[h] + RSQDG_Turn.Fix(a, savedHeight[h] * 0.5, true, (before + a.Roll) * 0.5);
		}
	}

	private void Unturn(int h, Actor a)
	{
		if (!turnOn[h] || !a) { turnOn[h] = false; return; }
		turnOn[h] = false;
		a.bROLLSPRITE = tSprite[h];
		a.bROLLCENTER = tCentre[h];
		a.bINTERPOLATEANGLES = tInterp[h];
		a.Roll = tRoll[h];
		a.Pitch = tPitch[h];
		a.Angle = tAngle[h];
		a.WorldOffset = tOfs[h];
		if (tVoxel[h]) a.ResetModelFlags();
		tVoxel[h] = false;
	}

	private void Forget(int hand)
	{
		held[hand] = null;
		TellHeld(hand);
		palmWait[hand] = 0;
		lateAt[hand] = 0;
		SwingForget(hand);
		two[hand] = false;
		turnOn[hand] = false;
		sag[hand] = 0;
		frozen[hand] = false;
		worldHeld[hand] = false;
		havePalm[hand] = false;
		strainM[hand] = 0;
		strainTics[hand] = 0;
	}

	// ---- letting go --------------------------------------------------------
	//
	// THE RELEASE DECIDES, by the same rule the launch uses: open your hand while
	// it is moving and the object is thrown; open it at rest and it simply drops.
	// A BARREL ONLY (2026-12-14, Throwable): anything else is always set down.
	// One act, two meanings, and which one you got is decided by whether your arm
	// was doing anything. `canThrow` false is a set-down whatever the arm did --
	// the path for a hold that broke.
	void Release(int hand, PlayerInfo p, bool canThrow = true)
	{
		Actor a = held[hand];
		if (!a) return;
		// ONLY A BARREL IS THROWN (owner 2026-12-14: "why would i want to throw anything i pull towards me? ... i would only
		// throw a barrel"). Anything else carried -- ammo, a gun, health, armor, a key, a powerup, a flare, a corpse -- is
		// SET DOWN where the hand lets go, with no speed of its own, whatever the arm did (the hold-broke path): a pickup is
		// then collected or lies there, never launched. A barrel (Throwable) throws exactly as before.
		if (!Throwable(a)) canThrow = false;

		// ONE STANDARD THROW (owner 2026-12-07). 2026-12-14 evening (THE RELEASE VELOCITY, the series' throw): a let-go is
		// read FOLLOW (1) tic on, so the hand AT the release is seen, or a tic more when that tic's pose came late (lateAt;
		// the barrel stays in the hand meanwhile, as RSQDGT_ThrowRelease would keep it). Only when a reading can be made: a
		// bad or frozen pose sets it down at once, as before.
		let aimNow = RSQDG_Aim.Get();
		if (canThrow && p.mo && aimNow && aimNow.PoseGood() && !frozen[hand])
		{
			if (lateAt[hand] == 0 || level.maptime < lateAt[hand]) { lateAt[hand] = max(level.maptime, 1); return; }
			int waited = level.maptime - lateAt[hand];
			if (waited < RSQDGT_Throw.FOLLOW + RSQDGT_Throw.LATE_WAIT && !(waited >= RSQDGT_Throw.FOLLOW && RSQDGT_Throw.Fresh(p.mo, hand))) return;
		}
		lateAt[hand] = 0;
		// THE READING: the series' one (RSQDGT_Throw.Read: the hand's velocity at the release, against the body). A BAD
		// POSE THROWS NOTHING: the collapse to the body position would otherwise read as the hardest throw of the session.
		double ms = 0;
		Vector3 hv = (0, 0, 0);
		let aim = RSQDG_Aim.Get();
		if (canThrow && aim && aim.PoseGood() && !frozen[hand] && p.mo)
		{
			bool ahead, fresh;
			[ms, hv, ahead, fresh] = RSQDGT_Throw.Read(p.mo, hand);
		}
		// PAINTED (the Barrel Lock-On, lockon.zs): a release with the arm at 1 m/s or more toward the lock throws, however
		// slow. Else it is a throw at MIN_MPS (2.2 m/s) or more; slower, it is SET DOWN with only the hand's own motion.
		bool painted = false;
		let lo0 = RSQDG_LockOn.Get();
		if (lo0 && p.mo && RSQDG_LockOn.On(p) && RSQDG_LockOn.IsBarrel(a))
		{
			bool have; Actor lt; Vector3 la;
			[have, lt, la] = lo0.Target();
			if (have) painted = RSQDGT_Throw.TowardMark(ms, hv, level.Vec3Diff(a.Pos, la));
		}
		bool thrown = canThrow && p.mo && (ms >= RSQDGT_Throw.MIN_MPS || painted);
		// 2026-12-12 (owner: "Barrel throwing was never satisfying ... I'd love a new solution"; his pick: point and pull the
		// trigger): with RSQ Melee's Point And Throw Barrels on (MeleePoints), a carried BARREL is thrown only by its hand's
		// trigger, to Melee's landing ring (Melee asks "hold.thing" and "hold.handoff", throw.zs). Letting go of it here,
		// however the arm moves, SETS IT DOWN: no swing throw, no painted throw, its own motion capped at the throw's
		// slowest (MIN_MPS) so a let-go mid-swing does not toss it. Anything else carried throws as before.
		bool meleeOwns = canThrow && p.mo && RSQDG_LockOn.IsBarrel(a) && MeleePoints(p);
		if (meleeOwns) { thrown = false; painted = false; }
		// THE SPEED RULE: the hand's speed x 3 x the weight factor 31/(30 + kg) (EffKg: two hands carry half), at most
		// 30 m/s, along the arm's motion (RSQDGT_Throw.Line), no steeper than 40 degrees, the run on top.
		// (It was the hand x 30/(30 + kg) x Throw Boost 2.5 x Throw Strength, uncapped, along the arm alone.)
		Vector3 v = hv;
		Vector3 body = (0, 0, 0);
		Vector3 line = (0, 0, 0);
		double kg = EffKg(hand, a, p);
		if (thrown)
		{
			line = RSQDGT_Throw.Line(p.mo, hand, hv);
			v = RSQDGT_Throw.LaunchVel(p.mo, line, RSQDGT_Throw.LeaveMps(ms, kg), true);
			body = p.mo.Vel;
		}
		RSQDGT_Throw.Log(p.mo, hand, thrown ? "thrown" : "set down", ms, RSQDG_Reach.Metres(v - body) * TICRATE);

		// A thrown pickup stays uncollectable for a moment, or walking after
		// your own throw picks it straight back up on the same tic.
		Restore(hand, a, thrown ? 10 : 0);
		// 2026-11-27 (owner: "i feel like melee should have throwing barrels, they have punching barrels and
		// gun-butt-shove barrels and pistol-whip-to-launch-barrels??"): SENDING A BARREL AT A MONSTER IS RSQ MELEE'S.
		// The grab and the carry stay here; a carried barrel that is THROWN (the test above passed; a set-down never
		// comes here) is offered to RSQ Melee by name (MeleeThrow, below). When it takes it, the barrel is its flying
		// barrel from this tic: no throw of ours (no lock-on steering, aim assist, air, spin or impact watch). The hand
		// lets go as on any throw: everything borrowed was put back just above, the carry is forgotten, the throw's
		// whoosh plays (from you: the barrel actor is gone) and "hold.throw" is told, with no thing. Without RSQ Melee,
		// with its Barrel Launch off, or for anything that is not a barrel: our own throw below, unchanged.
		// PAINTED BY RSQ MELEE'S TRIGGER (ONE STANDARD THROW: a painted release throws with the arm at 1 m/s or more toward
		// the mark): a let-go too slow for a throw is still offered to Melee, for its painted monster only ("toward": Melee
		// checks the arm's way against the mark), along the arm at the standard's speed
		bool meleePaint = !thrown && !meleeOwns && canThrow && p.mo && Throwable(a) && ms >= RSQDGT_Throw.MARK_MPS;
		if (meleePaint)
		{
			line = RSQDGT_Throw.Line(p.mo, hand, hv);
			v = RSQDGT_Throw.LaunchVel(p.mo, line, RSQDGT_Throw.LeaveMps(ms, kg), true);
			body = p.mo.Vel;
		}
		if ((thrown || meleePaint) && p.mo)
		{
			double heftM = RSQDG_Mass.Heft(a);
			String nameM = a.GetClassName();
			RSQDG_Tell.Unlit(a);
			if (MeleeThrow(hand, a, p, v - body, meleePaint))
			{
				double mpsM = RSQDG_Reach.Metres(v - body) * TICRATE;
				RSQDG_Feel.Whoosh(p.mo, p, mpsM, heftM);
				if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
					Console.Printf("[RSQDG] t%d hand %d threw %s at %.1f m/s: handed to RSQ Melee's barrel launch", level.maptime, hand, nameM, mpsM);
				Forget(hand);
				let feelM = RSQDG_Feel.Get();
				if (feelM) feelM.OnRelease(hand, null, true);
				return;
			}
		}
		if (meleePaint) { v = hv; body = (0, 0, 0); }	// Melee did not take it: set down after all
		if (meleeOwns)
		{
			// set down gently (the cap above, MIN_MPS): the trigger is the throw now
			double sm = RSQDG_Reach.Metres(v) * TICRATE;
			if (sm > RSQDGT_Throw.MIN_MPS) v *= RSQDGT_Throw.MIN_MPS / sm;
		}
		// BARREL LOCK-ON (lockon.zs): a barrel thrown with a lock goes to the locked monster, steered in flight, at the
		// swing's speed across the ground (at least the lob that reaches); the body's run is not added (it must land).
		// Anything else, or no lock: the aim assist.
		if (thrown && p.mo)
		{
			let lo = RSQDG_LockOn.Get();
			bool sent = false;
			Vector3 lv;
			Vector3 va = v - body;
			if (lo) { [sent, lv] = lo.Send(p, a, va.xy.Length(), false); }
			if (sent) { v = lv; body = (0, 0, 0); }
			else v = Assist(p, a, v - body) + body;	// nothing painted: the standard's cone bends the heading
		}
		a.Vel = v;

		// INTO THE AIR, EVERY RELEASE: thrown or set down, it falls at the one
		// rate WorldHands gives everything that leaves a hand (throw.zs Air).
		let air = RSQDG_Throw.Get();
		double mps = RSQDG_Reach.Metres(v - body) * TICRATE;
		double spin = thrown ? clamp(mps * 3.0, 4.0, 28.0) * (FRandom[RSQDGSpin](0, 1) < 0.5 ? -1 : 1) * RSQDG_Reach.Num("rsqdg_throw_spin", p, 1.0) : 0.0;
		if (air) air.Air(a, spin, p);
		if (thrown) RSQDG_Feel.Whoosh(a, p, mps, RSQDG_Mass.Heft(a));

		if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
			Console.Printf("[RSQDG] t%d hand %d released %s at %.1f m/s (%s; arm %.1f, body %.1f; hand %.1f, 1-tic peak %.1f), heading %.0f deg off your facing, %.0f deg up",
				level.maptime, hand, a.GetClassName(), RSQDG_Reach.Metres(v) * TICRATE,
				thrown ? "thrown" : "dropped",
				RSQDG_Reach.Metres(v - body) * TICRATE, RSQDG_Reach.Metres(body) * TICRATE,
				ms, aim ? aim.PeakOneTicMps(hand) : 0,
				v.xy.Length() > 0.01 && p.mo ? abs(Actor.DeltaAngle(p.mo.Angle, VectorAngle(v.x, v.y))) : 0,
				atan2(v.z * RSQDG_Reach.PIXELSTRETCH, max(0.01, v.xy.Length())));

		Forget(hand);

		// A thrown thing is watched until it lands: the impact is what hurts
		// (throw.zs).
		if (thrown && p.mo)
		{
			let th = RSQDG_Throw.Get();
			if (th) th.Watch(a, p.mo, hand, body.xy);
		}

		let feel = RSQDG_Feel.Get();
		if (feel) feel.OnRelease(hand, a, thrown);
	}

	// A THING A HAND MAY THROW (owner 2026-12-14: "i would only throw a barrel"): a barrel, by its MASSDEF row's `impact
	// explode` (RSQDG_Mass.FLIGHT_EXPLODE: ExplosiveBarrel, BurningBarrel and what inherits them), the same mark the Barrel
	// Lock-On's IsBarrel reads (without its health and shootable test, so a barrel throws exactly as it always did).
	static bool Throwable(Actor a)
	{
		return a && !a.bISMONSTER && (RSQDG_Mass.Flags(a) & RSQDG_Mass.FLIGHT_EXPLODE);
	}

	// 2026-11-27 (owner: "i feel like melee should have throwing barrels"; before it, "can triggers do targeting for
	// barrel throwing or barrel punching"): RSQ MELEE THROWS THE BARREL WHEN IT IS LOADED. Asked by name, nothing linked
	// (RSQML_Service "barrel.throw": the barrel, player number x 2 + hand, the throw's direction packed as Melee's shove
	// packs its own: yaw in whole degrees x 1000 + pitch + 90). true: Melee launched it and the barrel actor is gone.
	// false: no RSQ Melee, an older one (it answers 0 to what it does not know), its Barrel Launch off, or not a barrel
	// by its rule.
	// RULE CHOSEN HERE (his words do not decide it): while our own Barrel Lock-On holds a lock for this barrel, Melee is
	// asked for a PAINTED throw only ("painted"); with nothing painted it answers 0 and the barrel goes to the lock as
	// before. The same order as Melee's punched barrel: the trigger's paint, then the lock, then the way it went.
	private bool MeleeThrow(int hand, Actor a, PlayerInfo p, Vector3 way, bool towardOnly = false)
	{
		if (!a || !p || !p.mo || !a.bSHOOTABLE || a.Health <= 0 || a.bISMONSTER) return false;
		let it = RSQDG_Lookup.Find("RSQML_Service");
		Service s = it.Next();
		if (!s) return false;
		bool haveLock = false; Actor lockT; Vector3 lockAt;
		let lo = RSQDG_LockOn.Get();
		if (lo && RSQDG_LockOn.On(p) && RSQDG_LockOn.IsBarrel(a)) { [haveLock, lockT, lockAt] = lo.Target(); }
		Vector3 d = way.Length() > 0.0001 ? way.Unit() : (cos(p.mo.Angle), sin(p.mo.Angle), 0);
		int yaw = int(round(VectorAngle(d.x, d.y))) % 360;
		if (yaw < 0) yaw += 360;
		int pit = clamp(int(round(asin(clamp(d.z, -1, 1)))), -90, 90) + 90;
		// the throw's own speed goes with it (" v=", map units a tic): a hand-thrown barrel follows the arm (ONE STANDARD THROW)
		String ask = String.Format("%s v=%.3f", towardOnly ? "painted toward" : haveLock ? "painted" : "", way.Length());
		return s.GetInt("barrel.throw", ask, p.mo.PlayerNumber() * 2 + hand, yaw * 1000 + pit, a) == 1;
	}

	// 2026-12-12 (owner: "Barrel throwing was never satisfying ... I'd love a new solution"): RSQ Melee's POINT AND THROW.
	// MeleePoints: Melee is loaded and says it throws this player's carried barrels by the trigger (RSQML_Service
	// "barrel.point"; an older Melee answers 0 to what it does not know: our throw as before).
	static bool MeleePoints(PlayerInfo p)
	{
		return MeleeWay(p) == 1;
	}
	// 1: by the trigger, to where he looks. 2: by his arm (2027-01-01). Either way the aiming is Melee's and our lock stands down
	static int MeleeWay(PlayerInfo p)
	{
		if (!p || !p.mo) return 0;
		let s = RSQDG_Lookup.Find("RSQML_Service").Next();
		return s ? s.GetInt("barrel.point", "", p.mo.PlayerNumber()) : 0;
	}

	// HandOff: Melee's trigger takes the barrel this hand carries (RSQDG_ThrowService "hold.handoff", throw.zs). Everything
	// borrowed is put back (Restore), the carry is forgotten and the hand lets go as on a throw (the whoosh, the release
	// feel) -- MeleeThrow's taken path, without the swing. Melee then launches the barrel (it takes the actor's place).
	bool HandOff(int hand, PlayerInfo p)
	{
		if (hand < 0 || hand > 1 || !p || !p.mo) return false;
		Actor a = held[hand];
		if (!a) return false;
		lateAt[hand] = 0;
		palmWait[hand] = 0;
		double heft = RSQDG_Mass.Heft(a);
		Restore(hand, a, 10);
		RSQDG_Feel.Whoosh(p.mo, p, 12.0, heft);
		if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
			Console.Printf("[RSQDG] t%d hand %d: %s handed to RSQ Melee's trigger throw", level.maptime, hand, a.GetClassName());
		Forget(hand);
		let feel = RSQDG_Feel.Get();
		if (feel) feel.OnRelease(hand, null, true);
		return true;
	}

	// ---- THE PALM'S LET-GO WAITS FOR THE STROKE (owner 2026-11-22: "distance grabbing barrels they seem like they come
	// to my hand and are ready to be thrown but they just fly off in a given direction, if i set them down and then pick
	// them up i can throw much better") ---------------------------------------------------------------------------------
	//
	// A pulled carry the grip does not own is let go by the PALM: the falling edge of the palm-out pose (grab.zs). A throw
	// turns the wrist, so that edge came in the WIND-UP, wherever the wrist happened to leave the palm-out band -- not
	// when you meant to let go. Release then read the last ~200 ms, which held only the wind-up: no forward stroke in it,
	// so ThrowVelocity fell back to the fastest motion in ANY direction, and the barrel flew off along the wind-up. A
	// barrel set down and picked up again is the grip's (near.zs), let go when the grip opens, at the end of the stroke:
	// that is why it threw well.
	//
	// So the palm's let-go, with the hand moving, now holds on through the stroke and lets go at its peak: once a forward
	// stroke of PALM_STROKE_MPS or more has been seen since the wrist turned and this tic's forward speed has fallen under
	// PALM_PAST of its fastest, or PALM_WAIT_MAX tics on. The wind-up's turnaround (the hand slow for a tic) is not a stop:
	// only a stroke that has peaked lets go. The palm back out keeps it in the hand; the grip taking it over keeps it too.
	// A still hand lets go at once (a set-down), as before. The same Release, so the same throw as a walk-up.
	const PALM_WAIT_MAX = 9;        // a quarter of a second: no stroke is slower than that from the wrist's turn
	const PALM_PAST = 0.7;          // the stroke has peaked: this tic's forward speed under 70% of its fastest
	const PALM_STROKE_MPS = 1.0;    // a forward stroke worth waiting for, m/s of the hand
	const PALM_STILL_MPS = 0.5;     // Release's own line between a throw and a set-down
	private int palmWait[2];        // tics the palm's let-go has waited for the stroke (0: none waiting)
	private int lateAt[2];          // a let-go waiting to be read: the tic it was asked (Release reads it a tic on, two when that pose came late)
	private double palmStroke[2];   // the fastest forward speed of the hand seen since the wrist turned, m/s

	void LetGoPalm(int hand, PlayerInfo p)
	{
		if ((hand != 0 && hand != 1) || !held[hand]) return;
		// not a barrel: no throw to wait for, it is set down now (Throwable, owner 2026-12-14)
		if (!Throwable(held[hand])) { Release(hand, p, false); return; }
		let aim = RSQDG_Aim.Get();
		if (!p || !p.mo || !aim || !aim.PoseGood() || frozen[hand]) { Release(hand, p); return; }
		double nowMps = RSQDG_Reach.Metres(aim.StepWorld(hand)) * TICRATE;
		if (nowMps < PALM_STILL_MPS) { Release(hand, p); return; }
		palmWait[hand] = 1;
		palmStroke[hand] = aim.StepFresh(hand) ? aim.ForwardNowM(hand, p.mo.Angle) * TICRATE : 0.0;
		if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
			Console.Printf("[RSQDG] t%d hand %d: palm turned back mid-swing (%.1f m/s) -- lets go at the stroke's peak", level.maptime, hand, nowMps);
	}

	// true: the waiting let-go happens now
	private bool PalmDue(int h, PlayerPawn pmo, RSQDG_Aim aim)
	{
		if (++palmWait[h] > PALM_WAIT_MAX || !aim) return true;
		if (!aim.StepFresh(h)) return false;   // a tic with no new hand pose says nothing about the stroke
		double now = aim.ForwardNowM(h, pmo.Angle) * TICRATE;
		if (now > palmStroke[h]) palmStroke[h] = now;
		return palmStroke[h] >= PALM_STROKE_MPS && now < palmStroke[h] * PALM_PAST;
	}

	// Put it back the way it was found and forget it. Not a drop and not a
	// throw -- this is the path for a hold that cannot continue: the mechanic
	// switched off, the player died, the level ended.
	void Drop(int hand)
	{
		Actor a = held[hand];
		if (a)
		{
			Restore(hand, a);
			a.Vel = (0, 0, 0);
			// Told, like every other ending, so a listener that dressed the
			// thing can undress it -- switched off, died, level change.
			RSQDG_Events.Tell("hold.drop", hand, a);
		}
		Forget(hand);
	}

	void DropAll()
	{
		Drop(0);
		Drop(1);
	}

	// Where the hand wants the object's ORIGIN (feet, not centre) this tic.
	private Vector3 Target(PlayerPawn pmo, PlayerInfo p, int h, Actor a, int ph = -1)
	{
		if (ph < 0) ph = h;
		// 2026-12-12 code read: the frame-carried hand (RSQDG_HandSync), as aim.zs and flight.zs read it -- the raw field
		// is a step behind on a tic with no frame and sits off the frame's interpolated eye, so the carry jerked on hitches
		Vector3 palm = RSQDG_HandSync.Fix(pmo, RSQDG_Reach.Palm(pmo, ph), ph);
		Vector3 dir  = RSQDG_Reach.Dir(pmo, ph);   // room-space unit vector

		// Metres ahead of the hand: the setting, plus the object's half-size so
		// its near face, not its middle, sits at the stand-off. Half-size from
		// the TRUE radius capped by half-height, for the same reason as the
		// thinning above.
		double half = min(savedRadius[h], savedHeight[h] * 0.5) / RSQDG_Reach.UNITS_PER_METRE_XY;
		double m = max(0.0, RSQDG_Reach.Num("rsqdg_hold_dist", p, 0.30)) + half;

		// Room metres to map units, per axis (34 across, 28.3 up).
		Vector3 off = (dir.x * m * RSQDG_Reach.UNITS_PER_METRE_XY,
		               dir.y * m * RSQDG_Reach.UNITS_PER_METRE_XY,
		               dir.z * m * RSQDG_Reach.UNITS_PER_METRE_XY / RSQDG_Reach.PIXELSTRETCH);
		Vector3 c = palm + off;
		return (c.x, c.y, c.z - a.Height * 0.5 - sag[h]);
	}

	// WHAT HEAVY LOOKS LIKE (rs_held.zs HoldSag): a heavy thing hangs lower, and
	// dips further while you swing it, and settles when you stop. Units below the
	// hand: heavy x rsqdg_hold_sag x (3 + swing x 4), heavy = log10(kg + 1) / 1.8
	// (the strain haptic's logarithmic order; a barrel ~1, a clip ~0.07), swing =
	// the arm's speed / 6 units a tic. WorldHands lowered only the DRAWING, in the
	// hand model's frame (Z over pixelstretch); here it lowers where the spring
	// carries the thing, by the same amount.
	private double sag[2];
	private void UpdateSag(int h, Actor a, Vector3 armVel, PlayerInfo p)
	{
		double amount = RSQDG_Reach.Num("rsqdg_hold_sag", p, 1.0);
		if (amount <= 0) { sag[h] = 0; return; }
		double heavy = clamp(log10(max(EffKg(h, a, p), 0.0) + 1.0) / 1.8, 0.0, 1.0);
		double swing = clamp(armVel.Length() / 6.0, 0.0, 1.0);
		sag[h] = heavy * amount * (3.0 + swing * 4.0) / RSQDG_Reach.PIXELSTRETCH;
	}

	void DgTick()
	{
		let p = players[consoleplayer];
		if (!p || !p.mo) { DropAll(); return; }
		let pmo = p.mo;

		// OFF HAS TO MEAN OFF, and that includes handing back everything
		// borrowed. A held object left weightless and pass-through after the
		// mechanic was switched off is an object nothing in the game will ever
		// put right.
		if (pmo.Health <= 0 || !RSQDG_Reach.Flag("rsqdg_on", p, true))
		{
			DropAll();
			UpdateBurden(pmo, p);
			return;
		}

		let aim = RSQDG_Aim.Get();
		bool good = aim && aim.PoseGood();
		ShieldWatch();   // the missile list, begun when a carry begins and emptied when the last one ends

		for (int h = 0; h < 2; h++)
		{
			Actor a = held[h];
			if ((level.maptime % 35) == 3) toldOnce[h] = false;   // said again once a second (TellHeld)
			TellHeld(h);
			if (!a) { Forget(h); continue; }

			// GOT UP, or GOT TAKEN: an Arch-Vile raised it, or something put
			// it in an inventory. Either way it is not ours to steer.
			if (Raised(h, a) || (Inventory(a) && Inventory(a).Owner))
			{
				if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
					Console.Printf("[RSQDG] hand %d: %s is no longer a held thing", h, a.GetClassName());
				Drop(h);
				continue;
			}

			if (!good)
			{
				// STOP WHERE IT IS. Not "carry on toward the body position",
				// which is what reading the live hand point would do.
				frozen[h] = true;
				havePalm[h] = false;
				strainM[h] = 0;
				strainTics[h] = 0;
				a.Vel = (0, 0, 0);
				swFed[h] = (0, 0, 0);   // nothing of the body's motion was fed forward (SwingTick)
				continue;
			}
			// 2026-12-12 code read: the spring's target may have moved while frozen; the catch-up is not a swing (SwingReseed)
			if (frozen[h]) SwingReseed(h, 2);
			frozen[h] = false;

			// 2026-12-12 code read (combined rig round 4, lo 20 at 8 Hz: as RSQ Wheel's ring CLOSED -- "the ring closed: the
			// world runs", t80624 -- the held barrel clubbed the ring's dummies on the next tics, 11.6 m/s for 269, 8.0 for 127,
			// 3.0 for 18). The ring stops the world while it is up (Time While Open: Frozen, Level.SetFrozen): the held thing
			// does not move, but the spring went on aiming its Vel at the hand's carry point, which the snaps handed back had
			// left elsewhere (at 8 Hz the hands' heading did not come back with the view). The world running again let that Vel
			// go in one tic, then the spring hauled the rest -- read as a swing, with no turn, mode change or pose freeze to
			// excuse it. Now a thing the world holds still is held still here too (no Vel stored up, no strain counted, no
			// chord read), and the tic the world runs again re-seeds the swing reading as a frozen pose's end does: the haul
			// to the carry point is not a swing (SwingReseed, why 4).
			if (a.isFrozen())
			{
				a.Vel = (0, 0, 0);
				swFed[h] = (0, 0, 0);
				strainTics[h] = 0;
				worldHeld[h] = true;
				continue;
			}
			if (worldHeld[h])
			{
				worldHeld[h] = false;
				havePalm[h] = false;   // no feed-forward from the palm's step across the freeze
				SwingReseed(h, 4);
			}

			// A LET-GO WAITING TO BE READ (ONE STANDARD THROW): a tic on, two when that pose came late (Release)
			if (lateAt[h] > 0 && level.maptime > lateAt[h]) { Release(h, p); continue; }
			// THE PALM'S LET-GO, WAITING FOR THE STROKE (LetGoPalm): the palm back out or the grip taking it keeps it held
			if (palmWait[h] > 0)
			{
				if (RSQDG_Near.OwnsHand(p, h) || RSQDG_Reach.PalmOk(pmo, p, h)) palmWait[h] = 0;
				else if (PalmDue(h, pmo, aim))
				{
					if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
						Console.Printf("[RSQDG] t%d hand %d: the stroke's peak -- let go after %d tics", level.maptime, h, palmWait[h] - 1);
					palmWait[h] = 0;
					Release(h, p);
					continue;
				}
			}

			// 2026-12-12 code read: the palm AND the body the spring reads are HandSync's (frame-carried hand, body at the
			// VIEW's height), as the rest of the mod. It read the raw field against pmo.Pos (the feet): a step up lifts the
			// feet 8-24 units in one tic while the view (and the hands) follow over several, so bodyVel.z spiked by the step
			// (16 units = ~19.8 m/s), armVel.z by minus it -- the carried thing popped up on every stair and SwingTick read
			// the pop as a swing.
			Vector3 palm = RSQDG_HandSync.Fix(pmo, RSQDG_Reach.Palm(pmo, h), h);
			Vector3 body = RSQDG_HandSync.Body(pmo);
			Vector3 armVel = (0, 0, 0), bodyVel = (0, 0, 0);
			if (havePalm[h])
			{
				bodyVel = body - lastBody[h];
				armVel = (palm - lastPalm[h]) - bodyVel;
				if (bodyVel.Length() > PALM_JUMP) bodyVel = (0, 0, 0);   // teleported
				if (armVel.Length() > PALM_JUMP)  armVel  = (0, 0, 0);
			}
			lastPalm[h] = palm;
			lastBody[h] = body;
			havePalm[h] = true;

			// NO AUTO-RELEASE (owner 2026-11-07 10:38/10:4x: "it drops out of his hand most of the time and barely ever
			// throws"). The old rsqdg_auto_throw let go by itself as a swing peaked; removed with its row. A carried thing
			// stays in the hand until the hand lets go: the grip (near.zs, a walk-up or a pulled carry the grip took over)
			// or the palm rolled back (a pulled carry the grip never took). Release() throws at the stroke's peak.
			bool wasTwo = two[h];
			two[h] = BothHands(pmo, p, h, a);
			if (two[h] && !wasTwo) RSQDG_Feel.Thud(a, p, RSQDG_Mass.Heft(a), 0.3);   // the second hand takes hold
			if (two[h] != wasTwo && RSQDG_Reach.Flag("rsqdg_debug", p, false))
				Console.Printf("[RSQDG] hand %d: %s %s", h, a.GetClassName(), two[h] ? "BOTH HANDS" : "one hand");
			// 2026-12-12 code read (combined rig round 3, lo 10: right after a snap QuestZDoom's two-hand grip latched and
			// unlatched the off hand, the carry went "BOTH HANDS" -> "one hand" and 3 tics later "swung ExplosiveBarrel hit
			// SFP_Dummy at 3.0 m/s", 9/20 snaps at 90 Hz; and every catch that went "BOTH HANDS" on its tic clubbed the
			// dummy at 6.7 m/s the tic after): the carry mode moves the spring's target from one hand's point to the two
			// hands' middle (or back) in one tic, and the spring hauls the thing there over the next ones -- read as a
			// swing. A mode change re-seeds the swing reading as a turn does (SwingReseed).
			if (two[h] != wasTwo) SwingReseed(h, 1);
			UpdateSag(h, a, armVel, p);
			Turn(h, a, pmo, p);
			Vector3 want = Target(pmo, p, h, a);
			if (two[h]) want = (want + Target(pmo, p, h, a, 1 - h)) * 0.5;
			Vector3 err = want - a.Pos;

			// STRAIN is measured BEFORE this tic's push, from where the
			// engine let the object get to on the last one.
			strainM[h] = RSQDG_Reach.Metres(err);

			double breakM = RSQDG_Reach.Num("rsqdg_hold_break", p, 1.5);
			if (breakM > 0 && strainM[h] > breakM)
			{
				if (++strainTics[h] >= BREAK_TICS)
				{
					if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
						Console.Printf("[RSQDG] hand %d lost %s -- held back %.2f m",
							h, a.GetClassName(), strainM[h]);
					Release(h, p, false);
					continue;
				}
			}
			else strainTics[h] = 0;

			double pk = max(0.1, RSQDG_Reach.Num("rsqdg_pull_kg", p, 10.0));
			double share = pk / (pk + EffKg(h, a, p));
			double k = clamp(RSQDG_Reach.Num("rsqdg_hold_k", p, 0.6), 0.05, 0.95)
				* (0.33 + 0.67 * share);
			double vmax = RSQDG_Reach.Num("rsqdg_hold_vmax", p, 40.0) * max(0.3, sqrt(share));

			// The arm's part, mass-scaled and capped; the body's, in full.
			Vector3 v = armVel * share + err * k;
			double vl = v.Length();
			if (vl > vmax) v *= vmax / vl;
			a.Vel = v + bodyVel;
			// the body's motion given the object for the move the next SwingTick measures (2026-12-12 code read, SwingTick)
			Vector3 fed = swFed[h];
			swFed[h] = bodyVel;
			ShieldTick(pmo, p, h, a);
			SwingTick(pmo, p, h, a, bodyVel, fed, aim);
		}

		UpdateBurden(pmo, p);
		PruneFlying();
	}

	// ---- HITTING THINGS WITH WHAT YOU HOLD (owner pick 19, 2026-10-31) -------------------------
	//
	// apply/04_DISTANCEGRAB.md §7 (the gap: a held thing is bTHRUACTORS, so it cannot collide with a body and
	// nothing tested a swing) and surveys/01_MELEE.md §3.5 (test the CHORD, never the point: a fast swing moves
	// further in a tic than a lost soul is wide). The three decisions §7 asks for, as built:
	//   1. bTHRUACTORS STAYS: without it a held barrel shoves monsters through the spring and the strain reads every
	//      body as a wall. So this is a script hit test over a pass-through object -- which is why it is a sweep.
	//   2. THE SPEED IS THE OBJECT'S OWN TRAVEL, not the hand's, with the body's own motion taken out: sag and spring
	//      lag are honoured, and carrying a barrel past an imp (or walking into one) is not a hit.
	//      rsqdg_swing_mps (3 m/s, rsqdg_throw_min's default).
	//   3. ONCE PER SWING PER MONSTER: a hand's victims are remembered until its swing ends (the object under the gate
	//      for SWING_QUIET tics), so a barrel resting against a monster never ticks damage at 35 Hz.
	// THE SWEEP IS A SEGMENT AGAINST CYLINDERS, done in script, rather than §3.5's LineTrace: a trace stops at the
	// FIRST actor and has no width (its `fatten` is extra length), while the swung thing has a body -- the throw's
	// BodyRadius -- and may cross two monsters in a tic. The held thing moves in a straight line inside a tic (the
	// engine moves it by Vel), so the chord between its last two positions is its exact path: no sagitta to cover.
	// SCORED BY THE THROW'S OWN RULE (RSQDG_Throw.DamageFor, Stagger): the same kilograms and joules, so a swung
	// barrel and a thrown barrel cannot disagree about what a barrel weighs.
	const SWING_VICTIMS = 4;
	const SWING_QUIET = 6;
	private Vector3 swLast[2];
	private Vector3 swFed[2];     // the body velocity put into the object's Vel last tic: what its chord carries of the body
	private bool    swHave[2];
	private int     swQuiet[2];
	private Actor   swHit[2 * SWING_VICTIMS];
	// A SNAP TURN SWINGS NOTHING (2026-12-12 code read; combined rig check: a barrel held through a snap turn clubbed a
	// dummy 31 units out on 16/20 snaps at 90 Hz, 11/20 at 72, "swung ExplosiveBarrel hit SFP_Dummy at 7.6 m/s"). The speed
	// here is the held thing's own travel, and a turn swings the hand -- and with it where the spring carries the thing --
	// round the body: the spring then hauls it there over several tics (7.6 m/s the tic after, falling off as the gap
	// closes), sweeping through whatever stands beside you. The series' rule (RSQ Melee gloves/shove/club, aim.zs): the
	// turn reaches the hand on the step's own tic or, when no frame was drawn in between, on the first tic the hand moves
	// after it (aim.zs TurnTic, which also counts RSQ Wheel's hand-back, a second step the next tic). From that tic the
	// chord is the turn's, not a swing, for SWING_TURN_LAG tics (the spring's peak comes the tic after), and after that
	// for as long as the thing is still slowing down (the haul closing); it ends once the speed is under the gate or
	// rises again (an arm swinging on top of it), within TURN_WAIT tics.
	// 2026-12-14 code read (owner: "snap turn still fires attacks when snap-turning rapidly"): TurnTic was the 12-12
	// counting rule's (each step owed one arrival, at most 3), which a run of snaps broke, so a late arrival came with no
	// turn tic and its haul clubbed as a swing. TurnTic is now RSQDG_TurnGuard's (aim.zs): every tic a hand's move is a turn
	// by a combination of the yaw steps of the last second, whatever the run. Nothing here changed.
	const SWING_TURN_LAG = 2;
	const SWING_TURN_TOL = 0.3;    // m/s a tic the haul may read faster than the tic before and still be the haul
	const TURN_WAIT = 35;
	private int     swTurnAt[2];   // the tic the hand's turn arrived (0: none)
	private double  swTurnMps[2];  // the haul's speed last tic
	private int     swTurnWhy[2];  // 2026-12-12 code read: what started the haul (0 a turn, 1 the carry mode, 2 a freeze's end, 3 a take,
	                               // 4 the world running again after a time freeze, RSQ Wheel's ring closing: round 4)

	// 2026-12-12 code read (combined rig round 3, lo 10): ANYTHING THAT MOVES THE SPRING'S TARGET IN ONE TIC is a turn for
	// this reading -- a turn, the carry going both hands <-> one hand, a hold starting (a catch, a walk-up, the thing moved
	// to the other hand: Forget + Take) or a frozen carry resuming. The spring hauls the thing to the new point over the next
	// tics; that haul is not a swing. Re-seeded, not ended: a mode change inside a turn's window starts the window again
	// (the old one ended 3 tics after the snap, while the mode change's haul was still to come: the 3.0 m/s "swing").
	private void SwingReseed(int h, int why)
	{
		if (h != 0 && h != 1) return;
		swTurnAt[h] = max(level.maptime, 1);
		swTurnMps[h] = 0;
		swTurnWhy[h] = why;
	}

	private void SwingForget(int h)
	{
		swHave[h] = false;
		swFed[h] = (0, 0, 0);
		swQuiet[h] = 0;
		swTurnAt[h] = 0;
		for (int v = 0; v < SWING_VICTIMS; v++) swHit[h * SWING_VICTIMS + v] = null;
	}

	private bool SwingHad(int h, Actor t) const
	{
		for (int v = 0; v < SWING_VICTIMS; v++) if (swHit[h * SWING_VICTIMS + v] == t) return true;
		return false;
	}

	private void SwingTick(PlayerPawn pmo, PlayerInfo p, int h, Actor a, Vector3 bodyVel, Vector3 fed, RSQDG_Aim aim)
	{
		Vector3 now = a.Pos;
		Vector3 last = swLast[h];
		bool have = swHave[h];
		swLast[h] = now;
		swHave[h] = true;
		if (!have) SwingReseed(h, 3);   // 2026-12-12 code read: a hold starting (SwingReseed)
		// the turn reaching this hand (or the other one, two-handed: the spring carries the thing to their middle)
		if (aim)
		{
			int tt = aim.TurnTic(h);
			if (two[h]) tt = max(tt, aim.TurnTic(1 - h));
			if (tt == level.maptime && tt > 0) SwingReseed(h, 0);
		}
		if (swTurnAt[h] > 0 && level.maptime - swTurnAt[h] > TURN_WAIT) swTurnAt[h] = 0;
		if (!have || !RSQDG_Reach.Flag("rsqdg_swing", p, true)) return;

		Vector3 chord = now - last;                     // where the engine moved it last tic
		if (chord.Length() > PALM_JUMP) return;         // moved, not swung (a teleport)
		// 2026-12-12 code read: the body's motion taken out is what was FED into last tic's Vel (fed), not this tic's
		// bodyVel -- the chord was moved by the former, so any change in the body's speed between two tics (a step, a
		// landing, a lift starting, a knockback) read as a swing and clubbed whatever stood beside a Body Shield.
		Vector3 rel = chord - fed;                      // the swing, the body's own motion taken out
		double mps = RSQDG_Reach.Metres(rel) * TICRATE;
		double gate = RSQDG_Reach.Num("rsqdg_swing_mps", p, 3.0);
		if (swTurnAt[h] > 0)
		{
			// the turn's haul (A SNAP TURN SWINGS NOTHING above): no swing, the victims kept as they were
			bool haul = level.maptime - swTurnAt[h] <= SWING_TURN_LAG
				|| (mps >= gate && mps <= swTurnMps[h] + SWING_TURN_TOL);
			if (haul)
			{
				swTurnMps[h] = mps;
				if (RSQDG_Reach.Flag("rsqdg_debug", p, false) && mps >= gate)
				{
					// 2026-12-12 code read: the turn's line kept word for word (the rig counts it); the other causes name themselves
					String why = "carried round by a turn";
					if (swTurnWhy[h] == 1) why = "carried to the new grip (both hands <-> one)";
					else if (swTurnWhy[h] == 2) why = "carried on after a frozen pose";
					else if (swTurnWhy[h] == 3) why = "carried in by the take";
					else if (swTurnWhy[h] == 4) why = "carried on as the world ran again";
					Console.Printf("[RSQDG] t%d hand %d: %s %s at %.1f m/s, not a swing", level.maptime, h, a.GetClassName(), why, mps);
				}
				return;
			}
			swTurnAt[h] = 0;
		}
		if (mps < gate)
		{
			// the swing is over once it has been slow a moment: the next one may hit the same monster again
			if (++swQuiet[h] >= SWING_QUIET)
				for (int v = 0; v < SWING_VICTIMS; v++) swHit[h * SWING_VICTIMS + v] = null;
			return;
		}
		swQuiet[h] = 0;

		double br = RSQDG_Throw.BodyRadius(a);
		Vector2 seg = chord.xy;
		double len2 = seg dot seg;
		Vector3 mid = (last + now) * 0.5;
		// COLLECTED FIRST, STRUCK AFTER (throw.zs's rule): damage inside the iterator can kill and unlink.
		Array<Actor> victims;
		let it = BlockThingsIterator.CreateFromPos(mid.x, mid.y, mid.z, 128, sqrt(len2) * 0.5 + br + 8, false);
		while (it.Next())
		{
			Actor t = it.thing;
			if (!t || t == a || t == pmo || t.player || !t.bISMONSTER || !t.bSHOOTABLE || t.Health <= 0 || RSQDG_Throw.Helper(t)
				|| t.bDORMANT || t.bFRIENDLY || IsHeld(t) || SwingHad(h, t)) continue;
			// the nearest point of the chord to the monster's axis, and the body there
			double u = len2 > 0 ? clamp(((t.Pos.xy - last.xy) dot seg) / len2, 0.0, 1.0) : 0.0;
			Vector2 q = last.xy + seg * u;
			if ((t.Pos.xy - q).Length() > br + t.Radius) continue;
			double z = last.z + chord.z * u;
			if (z > t.Pos.z + t.Height || z + a.Height < t.Pos.z) continue;
			victims.Push(t);
			if (victims.Size() >= SWING_VICTIMS) break;
		}
		if (victims.Size() == 0) return;

		double kg = RSQDG_Mass.Kg(a);
		double heft = RSQDG_Mass.Heft(a);
		for (int k = 0; k < victims.Size(); k++)
		{
			Actor t = victims[k];
			if (!t || t.Health <= 0 || !a) continue;
			for (int v = 0; v < SWING_VICTIMS; v++)
				if (!swHit[h * SWING_VICTIMS + v]) { swHit[h * SWING_VICTIMS + v] = t; break; }
			String tn = t.GetClassName();
			int dmg = RSQDG_Throw.DamageFor(kg, mps, p);
			// the HELD THING is the inflictor and the player the source, as a throw: kill credit and infighting go to
			// the player, and the kick comes from the thing that hit
			// RSQ Score (11-03, its sheet B S10, D1): named BEFORE the blow as the swing of a held thing (grab.swing), so a
			// kill by it is Clubbed, not a punch or a throw; nothing without RSQ Score
			if (t.bIsMonster) { let sc = RSQDG_Lookup.Find("RS_ScoreService").Next(); if (sc) sc.GetInt("touch", "grab.swing", pmo.PlayerNumber(), 0, t); }
			t.DamageMobj(a, pmo, dmg, 'Melee');
			RSQDG_Throw.Stagger(t, kg, mps, rel.xy, dmg, p);
			if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
				Console.Printf("[RSQDG] hand %d: swung %s hit %s at %.1f m/s for %d", h, a.GetClassName(), tn, mps, dmg);
			RSQDG_Events.Tell("hold.hit", h, t);
		}
		if (!a) return;
		// it met a body: most of the swing stops there, and the hand feels it (a thrown thing is felt in no hand;
		// a swung one has not left it -- apply/04 §8)
		a.Vel = bodyVel + (a.Vel - bodyVel) * 0.3;
		RSQDG_Feel.Thud(a, p, heft, min(1.0, mps / 8.0));
		let feel = RSQDG_Feel.Get();
		if (feel) feel.Pulse(h, RSQDG_Feel.PRI_CATCH, heft >= 0.55 ? 2 : 1);
	}

	// ---- both hands, aim, shield ---------------------------------------------------

	// The kilograms the hand feels: the thing's own, divided when both hands carry it.
	private double EffKg(int h, Actor a, PlayerInfo p) const
	{
		double kg = RSQDG_Mass.Kg(a);
		if ((h == 0 || h == 1) && two[h]) kg /= TwoHandK(p);
		return kg;
	}

	// how many times lighter two palms make a thing: the Two Hands row
	static double TwoHandK(PlayerInfo p)
	{
		return max(1.0, RSQDG_Reach.Num("rsqdg_two_hand", p, 2.0));
	}

	// The other hand is empty and its palm is on the thing: within its body plus a quarter metre.
	private bool BothHands(PlayerPawn pmo, PlayerInfo p, int h, Actor a)
	{
		if (RSQDG_Reach.Num("rsqdg_two_hand", p, 2.0) <= 1.0 || held[1 - h]) return false;
		Vector3 op = RSQDG_HandSync.Fix(pmo, RSQDG_Reach.Palm(pmo, 1 - h), 1 - h);   // 2026-12-12 code read: frame-carried, as Target()
		double pad = 0.25 * RSQDG_Reach.UNITS_PER_METRE_XY;
		double r = min(savedRadius[h], max(savedHeight[h] * 0.5, 8.0)) + pad;
		double mid = a.Pos.z + a.Height * 0.5;
		if ((op.xy - a.Pos.xy).Length() > r) return false;
		return abs(op.z - mid) <= a.Height * 0.5 + pad / RSQDG_Reach.PIXELSTRETCH;
	}

	// THROW AIM ASSIST (ONE STANDARD THROW, owner 2026-12-07; it was a 12-degree cone that also re-lobbed the throw onto the
	// monster): a monster you can see within 12 degrees of the throw's line turns its HEADING only (its speed and its
	// height kept). Static, and so callable for a thing no hand holds: RSQ Melee's Headlock throw (throw.zs HeadlockThrow).
	static Vector3 Assist(PlayerInfo p, Actor a, Vector3 v)
	{
		if (!p || !p.mo || !a || v.xy.Length() < 0.5) return v;
		Vector3 from = a.Pos + (0, 0, a.Height * 0.5);
		Actor best = RSQDGT_Throw.Cone(p.mo, from, RSQDGT_Throw.RealDir(a, v));
		if (best && RSQDG_Reach.Flag("rsqdg_debug", p, false)) Console.Printf("[RSQDG] throw assist: onto %s", best.GetClassName());
		return RSQDGT_Throw.Bend(p.mo, v, from, best);
	}

	// What can be a shield: a corpse, a barrel, a body of a thing -- not a pickup, not a living monster.
	static bool Shieldy(Actor a)
	{
		return a && !(a is "Inventory") && (a.bCORPSE || !a.bISMONSTER) && RSQDG_Mass.Kg(a) >= 20.0;
	}

	// A HELD BODY STOPS FIREBALLS. The held thing is pass-through while carried (so it does not fight your own
	// collision), and PIT_CheckThing lets a missile through anything pass-through -- so each tic every enemy missile
	// whose next step crosses the held thing's body is stopped on it and goes off there. A held barrel that is hit
	// takes the hit (and goes off). The body is the thing's own radius and its living height, 24..56.
	// Every missile in the level, from its spawn: a blockmap search misses the ones that are not linked in it
	// (rig 2026-10-31: Brutal Doom's imp ball went straight through a held barrel unseen).
	private Array<Actor> flying;
	// (performance 2026-11-27: Brutal Doom's bullets are missiles, so in a fight 64+ stay in the list and it was walked on
	// every missile spawned -- 0.7 ms a tic measured on the rig; now pruned at most once a tic. ShieldTick still skips a
	// dead or non-missile entry itself.)
	private transient int pruneTic;
	// ONLY WHILE SOMETHING IS CARRIED (2026-12-22, design/codereads/DistanceGrab.md step 4): every missile anyone fired was
	// written down all map long, for a shield that is rarely up. Now none is while both hands are empty; the tic a carry
	// begins the map's missiles are looked for once (ShieldWatch, in the order they were born, as the list had them), so a
	// shot already on its way when the barrel is picked up is stopped as before. The list is emptied when the last carry ends.
	private transient bool shieldWas;
	override void WorldThingSpawned(WorldEvent e)
	{
		if (!e.Thing || !e.Thing.bMISSILE) return;
		if (!held[0] && !held[1]) return;
		if (flying.Size() >= 64 && pruneTic != level.maptime) { pruneTic = level.maptime; PruneFlying(); }
		flying.Push(e.Thing);
	}
	// ASLEEP (aim.zs ONE HANDLER): both hands empty. The tick then came down to: the missile list emptied when the last
	// carry ended, both hands' leftovers forgotten, the burden token looked for. The first two are done once after a
	// carry (restClean; a new hold takes it back), the token only while there may be one: Heavy Slows You on, one given
	// at the last look, or not looked yet since a load (the report: "looked for in your inventory, though Heavy Slows
	// You is off").
	private transient bool restClean, burdenKnown, burdenHad;
	bool DgResting() const { return !held[0] && !held[1]; }
	void DgQuiet(PlayerPawn pmo, PlayerInfo p)
	{
		if (!restClean) { ShieldWatch(); Forget(0); Forget(1); PruneFlying(); restClean = true; }
		if ((level.maptime % 35) == 3) { toldOnce[0] = false; toldOnce[1] = false; TellHeld(0); TellHeld(1); }
		if (!burdenKnown || burdenHad || RSQDG_Reach.Flag("rsqdg_heavy", p, false)) UpdateBurden(pmo, p);
	}

	// HAND STATE TOLD BY ITS OWNER (work order item 2; codereads/Melee.md step 2: "Distance Grab ... say when a hand is
	// busy; Melee keeps it"). RSQ Melee asked by name, for each hand each tic, what this mod's hand carries ("hold.thing",
	// "hold.full"). It is TOLD now, when it changes: at a take, when a hand is forgotten, and once a second again (a load
	// puts Melee's copy back to "not known", and then it asks as before until it is told). By name, as it asked: with
	// no RSQ Melee, or an older one, the words go nowhere. The console player's hands only, as the answers were.
	private transient Actor toldHeld[2];
	private transient bool toldOnce[2];
	private void TellHeld(int hand)
	{
		if (hand != 0 && hand != 1) return;
		if (toldOnce[hand] && toldHeld[hand] == held[hand]) return;
		toldOnce[hand] = true; toldHeld[hand] = held[hand];
		let it = RSQDG_Lookup.Find("RSQML_Service");
		Service s;
		while (s = it.Next()) s.GetInt("told.hold", "", hand, 0, held[hand]);
	}

	private void ShieldWatch()
	{
		bool now = held[0] || held[1];
		if (now == shieldWas) return;
		shieldWas = now;
		flying.Clear();
		if (!now) return;
		let it = ThinkerIterator.Create('Actor');
		Actor m;
		while (m = Actor(it.Next())) if (m.bMISSILE) flying.Push(m);
	}
	private void PruneFlying()
	{
		for (int k = flying.Size() - 1; k >= 0; k--)
			if (!flying[k] || !flying[k].bMISSILE) flying.Delete(k);
	}


	private void ShieldTick(PlayerPawn pmo, PlayerInfo p, int h, Actor a)
	{
		if (!Shieldy(a) || !RSQDG_Reach.Flag("rsqdg_body_shield", p, true)) return;
		if (savedShoot[h] && a.Health <= 0) return;   // a barrel that went off: its own blast is not stopped
		let def = GetDefaultByType(a.GetClass());
		double r = max(savedRadius[h], 14.0);
		double ht = clamp(def ? def.Height : savedHeight[h], 24.0, 56.0);
		double z0 = a.Pos.z + a.Height * 0.5 - ht * 0.5;
		Array<Actor> hits;
		Array<double> hx, hy, hz;
		for (int k = 0; k < flying.Size(); k++)
		{
			Actor m = flying[k];
			if (!m || (m.Pos.xy - a.Pos.xy).Length() > 200) continue;
			if (m && m.bMISSILE && RSQDG_Reach.Flag("rsqdg_trace", p, false))
				Console.Printf("[RSQDG] shield sees %s at %.0f %.0f %.0f vel %.1f %.1f %.1f r %.0f (held %.0f %.0f %.0f r %.0f ht %.0f)", m.GetClassName(), m.Pos.x, m.Pos.y, m.Pos.z, m.Vel.x, m.Vel.y, m.Vel.z, m.Radius, a.Pos.x, a.Pos.y, z0, r, ht);
			// coming at it, at a missile's speed, and not its own (a blast's debris, a trail puff)
			if (!m || m == a || !m.bMISSILE || m.target == pmo || m.target == a || m.Vel.Length() < 4.0) continue;
			if (((a.Pos.xy - m.Pos.xy) dot m.Vel.xy) <= 0) continue;
			Vector2 d = m.Vel.xy;
			double l2 = d dot d;
			double t = l2 > 0 ? clamp(((a.Pos.xy - m.Pos.xy) dot d) / l2, 0.0, 1.0) : 0.0;
			Vector2 q = m.Pos.xy + d * t;
			if ((q - a.Pos.xy).Length() > r + m.Radius) continue;
			double z = m.Pos.z + m.Vel.z * t;
			if (z + m.Height < z0 || z > z0 + ht) continue;
			hits.Push(m); hx.Push(q.x); hy.Push(q.y); hz.Push(z);
		}
		for (int i = 0; i < hits.Size(); i++)
		{
			Actor m = hits[i];
			if (!m || !m.bMISSILE) continue;
			if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
				Console.Printf("[RSQDG] hand %d: %s stopped %s", h, a.GetClassName(), m.GetClassName());
			m.SetOrigin((hx[i], hy[i], hz[i]), false);
			Actor src = m.target;
			if (a && a.bSHOOTABLE && a.Health > 0) a.DamageMobj(m, src, max(1, m.GetMissileDamage(7, 1)), m.DamageType);
			if (m) m.ExplodeMissile(null, a);
			RSQDG_Events.Tell("hold.block", h, a);
		}
	}

	// ---- the burden --------------------------------------------------------
	//
	// HEAVY THINGS SLOW YOU, through the only hook that can (report §5.1):
	// Inventory.GetSpeedFactor, multiplied in by TweakSpeeds INSIDE MovePlayer,
	// after MovePlayer has reset Speed for the tic -- which is why A_SetSpeed
	// from anywhere never works in VR. Given and taken HERE, every tic, by the
	// thing that knows what is held: a flag set in one place and cleared in
	// another is the bug that outlives the session.
	private transient RSQDG_Bag burdenBag;
	private void UpdateBurden(PlayerPawn pmo, PlayerInfo p)
	{
		double factor = 1.0;
		if (RSQDG_Reach.Flag("rsqdg_heavy", p, false) && pmo.Health > 0)
		{
			// Half speed at rsqdg_burden_kg; a clip is nothing, a barrel is
			// felt, two barrels are a struggle.
			double ref = max(1.0, RSQDG_Reach.Num("rsqdg_burden_kg", p, 120.0));
			factor = 1.0 / (1.0 + CarriedKg() / ref);
		}

		// (2026-12-22: the token was looked for in his whole inventory every tic, though Heavy Slows You is off as shipped
		// and he rarely has one. RSQDG_Bag keeps the engine's answer until something is added or a second has gone: bag.zs)
		if (!burdenBag) burdenBag = new('RSQDG_Bag');
		burdenBag.Open(pmo, 1);
		let tok = RSQDG_Burden(burdenBag.Find(0, 'RSQDG_Burden'));
		burdenKnown = true; burdenHad = false;
		if (factor > 0.99)
		{
			if (tok) tok.Destroy();
			return;
		}
		if (!tok)
		{
			tok = RSQDG_Burden(pmo.GiveInventoryType("RSQDG_Burden"));
			if (!tok) return;
		}
		burdenHad = true;
		tok.factor = factor;
	}

	private void TakeBurden()
	{
		let p = players[consoleplayer];
		if (!p || !p.mo) return;
		let tok = p.mo.FindInventory("RSQDG_Burden");
		if (tok) tok.Destroy();
	}

	void DgLoaded(WorldEvent e) { if (e.IsSaveGame) return; DropAll(); TakeBurden(); }   // a load keeps its carry (as throw.zs)
	void DgUnloaded(WorldEvent e) { DropAll(); TakeBurden(); }
}

// The slowdown itself. Nothing but a number the hold handler writes. Undroppable,
// invisible, and destroyed by the handler the tic nothing heavy is held -- or on
// any map change, so it can never ride into a new level by itself.
class RSQDG_Burden : Inventory
{
	double factor;

	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
		Inventory.MaxAmount 1;
	}

	override double GetSpeedFactor()
	{
		return clamp(factor, 0.2, 1.0);
	}
}
