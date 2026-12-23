// MEASUREMENT. Runs the cone, publishes what each hand is pointing at, and
// does nothing else.
//
// REGISTERED BEFORE THE GRAB'S OWN HANDLERS (MAPINFO: after HandSync, Policy, MassTable and Voxels, which only
// answer questions), and that is the semantics rather than a formality. Handlers
// tick in registration order and that decides who sees whose writes inside one
// tic. The desktop build's catch test lived in a handler registered 4th and
// asked "is the flying object on my palm" BEFORE the handler registered 7th
// wrote the object's new position -- so the only position it ever saw was last
// tic's, ~23 units short, against a volume needing <= 1.0 where it scored ~17.
// The window was not tight, it was shut, and it passed testing because the
// residual error is a constant number of units and so hides entirely at arm's
// reach.
//
// So: this publishes, RSQDG_Grab decides, RSQDG_Tell draws. Nothing in this
// file writes to the playsim and nothing else in the package runs the cone.
class RSQDG_Aim : EventHandler
{
	// ONE HANDLER (work order item 2, 2026-12-22: "one handler in place of twelve"; codereads/DistanceGrab.md step 7). The
	// mod's eleven level handlers each had WorldTick, WorldLoaded and WorldUnloaded of their own and the engine called
	// all of them. THIS one is called now, and it calls the other ten itself, in the order MAPINFO lists them (which was
	// the engine's order: events.cpp walks forward for WorldTick and WorldLoaded and BACKWARD for WorldUnloaded, so the
	// unload runs last to first and this handler's own comes last). The ten keep their class names, their fields and
	// their places in MAPINFO, so a save holds them as before; their old hooks are plain functions (DgTick, DgLoaded,
	// DgUnloaded) that the engine no longer finds. Left where they were, each the only listener of its kind:
	// RSQDG_Hold.WorldThingSpawned, RSQDG_Throw.WorldThingDied, RSQDG_Near's key, menu and network hooks, OnRegister.
	// A handler missing from an old save is passed over, as the engine passed over it.
	private transient RSQDG_LockOn dLock;
	private transient RSQDG_Grab dGrab;
	private transient RSQDG_Flight dFlight;
	private transient RSQDG_Hold dHold;
	private transient RSQDG_Throw dThrow;
	private transient RSQDG_Feel dFeel;
	private transient RSQDG_Tell dTell;
	private transient RSQDG_Laser dLaser;
	private transient RSQDG_Near dNear;
	private transient RSQDG_Perk dPerk;
	private transient bool dGot;
	private void DgGet()
	{
		dGot = true;
		dLock = RSQDG_LockOn(EventHandler.Find("RSQDG_LockOn"));
		dGrab = RSQDG_Grab(EventHandler.Find("RSQDG_Grab"));
		dFlight = RSQDG_Flight(EventHandler.Find("RSQDG_Flight"));
		dHold = RSQDG_Hold(EventHandler.Find("RSQDG_Hold"));
		dThrow = RSQDG_Throw(EventHandler.Find("RSQDG_Throw"));
		dFeel = RSQDG_Feel(EventHandler.Find("RSQDG_Feel"));
		dTell = RSQDG_Tell(EventHandler.Find("RSQDG_Tell"));
		dLaser = RSQDG_Laser(EventHandler.Find("RSQDG_Laser"));
		dNear = RSQDG_Near(EventHandler.Find("RSQDG_Near"));
		dPerk = RSQDG_Perk(EventHandler.Find("RSQDG_Perk"));
	}
	// ASLEEP UNLESS NEEDED (work order item 2; codereads/DistanceGrab.md step 1: "No palm out, no grip down, nothing held,
	// flying, humming or locked: stop after reading the hands. The wrist history must still be kept"). This handler's own
	// tick (the hands, the pose, the wrist's history) runs every tic. Then, when no palm is turned out and every other
	// handler says it is at rest (each one's DgResting stands beside the state it looks at), the others are not called,
	// but for what still does something in that state: the hold's leftovers and burden token (DgQuiet), the beam's lead
	// history (DgQuiet), the walk-up grip's "is anything in reach" (it decides whether a grip press is ours, so it is
	// asked every tic as before) and the perk's look once a second. Not before one whole tic has run since this handler
	// was made or loaded (dFull): first-tic work (the mass table's load, a load's clean-up) happens as it did.
	// The two stand-down clocks are kept by PalmOk, once a tic whoever asks (reach.zs StandClocks).
	private transient bool dFull;
	// ONE SEARCH (work order item 2; codereads/DistanceGrab.md step 3: "one gather for pickups, monsters, barrels and
	// grip"). While this handler runs the mod's tick (gLive), the first of the two wide searches that is needed (the
	// cone's pickups, cone.zs Gather; the lock-on's monsters, lockon.zs BestMonster: each 512 units round a palm) walks the
	// block map ONCE over a box that holds every search's own box, and keeps what it met (gAll). Each search then looks
	// through that list with its own tests, unchanged. The two small ones (a barrel in punching reach, a thing in the
	// grip's reach: 96 and about 18 units) use the list only when it has been made this tic; on a quiet tic they walk
	// their own few blocks as before, which is less than the wide walk.
	// THE SAME THINGS ARE FOUND: a block walk hands back everything in the blocks its box touches and tests nothing
	// (p_maputl.cpp FMultiBlockThingsIterator::Next), every search has a distance test of its own that is tighter than
	// its box, and this box holds theirs. A thing destroyed since the walk reads as null and is passed over. The order
	// things come in may differ, which could only matter between two things at exactly the same distance or angle.
	// Asked from outside the mod's tick (another mod's question to the service), every search walks for itself.
	transient Array<Actor> gAll;
	private transient int gTic;
	private transient Actor gMo;
	private transient bool gLive;
	bool GatherHave(PlayerPawn pmo) const { return gLive && pmo && gTic == gametic + 1 && gMo == pmo; }
	bool GatherAll(PlayerPawn pmo, PlayerInfo p)
	{
		if (!gLive || !pmo || !p) return false;
		if (gTic == gametic + 1 && gMo == pmo) return true;
		double reach = max(RSQDG_Reach.Num("rsqdg_reach", p, 512.0), 0.0) + 2.0;
		double body = RSQDG_LockOn.PUNCH_RANGE + 34.0;
		Vector3 o0 = RSQDG_Reach.Palm(pmo, 0), o1 = RSQDG_Reach.Palm(pmo, 1), b = pmo.Pos;
		double x0 = min(b.x - body, min(o0.x, o1.x) - reach), x1 = max(b.x + body, max(o0.x, o1.x) + reach);
		double y0 = min(b.y - body, min(o0.y, o1.y) - reach), y1 = max(b.y + body, max(o0.y, o1.y) + reach);
		double z0 = min(b.z, min(o0.z, o1.z)), z1 = max(b.z + pmo.Height, max(o0.z, o1.z));
		gAll.Clear();
		BlockThingsIterator it = BlockThingsIterator.CreateFromPos((x0 + x1) * 0.5, (y0 + y1) * 0.5, z0, (z1 - z0) + reach, max(x1 - x0, y1 - y0) * 0.5 + 1.0, false);
		while (it.Next()) if (it.thing) gAll.Push(it.thing);
		gTic = gametic + 1; gMo = pmo;
		return true;
	}
	private bool DgAsleep()
	{
		let p = players[consoleplayer];
		if (!dFull || !p || !p.mo || p.mo.Health <= 0 || !poseTrusted || target[0] || target[1]) return false;
		if (!RSQDG_Reach.Flag("rsqdg_on", p, true)) return false;
		let pmo = p.mo;
		if (RSQDG_Reach.PalmPose(pmo, p, 0) || RSQDG_Reach.PalmPose(pmo, p, 1)) return false;
		RSQDG_Reach.PalmOk(pmo, p, 0);
		RSQDG_Reach.PalmOk(pmo, p, 1);
		bool two = RSQDG_Reach.TwoHanding(p);
		if (!dLock || !dGrab || !dFlight || !dHold || !dThrow || !dFeel || !dTell || !dLaser) return false;
		if (!dLock.DgResting() || !dGrab.DgResting(two) || !dFlight.DgResting() || !dHold.DgResting()
			|| !dThrow.DgResting() || !dFeel.DgResting() || !dTell.DgResting() || !dLaser.DgResting()) return false;
		dHold.DgQuiet(pmo, p);
		dLaser.DgQuiet(pmo, p, two);
		if (dNear) dNear.DgTick();
		if (dPerk) dPerk.DgTick();
		return true;
	}
	override void WorldTick()
	{
		if (!dGot) DgGet();
		gLive = true;   // ONE SEARCH: the list is shared only inside this run
		DgTick();
		if (DgAsleep()) { gLive = false; gAll.Clear(); return; }
		dFull = true;
		if (dLock) dLock.DgTick();
		if (dGrab) dGrab.DgTick();
		if (dFlight) dFlight.DgTick();
		if (dHold) dHold.DgTick();
		if (dThrow) dThrow.DgTick();
		if (dFeel) dFeel.DgTick();
		if (dTell) dTell.DgTick();
		if (dLaser) dLaser.DgTick();
		if (dNear) dNear.DgTick();
		if (dPerk) dPerk.DgTick();
		gLive = false; gAll.Clear();
	}
	override void WorldLoaded(WorldEvent e)
	{
		DgGet();
		DgLoaded(e);
		if (dLock) dLock.DgLoaded(e);
		if (dGrab) dGrab.DgLoaded(e);
		if (dFlight) dFlight.DgLoaded(e);
		if (dHold) dHold.DgLoaded(e);
		if (dThrow) dThrow.DgLoaded(e);
		if (dFeel) dFeel.DgLoaded(e);
		if (dTell) dTell.DgLoaded(e);
		if (dNear) dNear.DgLoaded(e);
	}
	override void WorldUnloaded(WorldEvent e)
	{
		if (!dGot) DgGet();
		if (dLaser) dLaser.DgUnloaded(e);
		if (dTell) dTell.DgUnloaded(e);
		if (dFeel) dFeel.DgUnloaded(e);
		if (dThrow) dThrow.DgUnloaded(e);
		if (dHold) dHold.DgUnloaded(e);
		if (dFlight) dFlight.DgUnloaded(e);
		if (dGrab) dGrab.DgUnloaded(e);
		if (dLock) dLock.DgUnloaded(e);
		DgUnloaded(e);
	}

	private Actor target[2];

	// WHY THE CONE IS NOT RUN BY ITS CONSUMERS. It is a blockmap walk per hand
	// per tic, and two callers would also be free to disagree about the answer
	// -- which in a headset reads as the aim being randomly off and is
	// unfalsifiable from inside the game.
	static RSQDG_Aim Get()
	{
		return RSQDG_Aim(RSQDG_CvKeep.Handler("RSQDG_Aim"));
	}

	Actor TargetFor(int hand) const
	{
		return (hand == 0 || hand == 1) ? target[hand] : null;
	}

	// BARREL LOCK-ON (lockon.zs): a palm the lock-on finds on a monster has no item pick this tic (the monster wins)
	void Suppress(int hand)
	{
		if (hand == 0 || hand == 1) target[hand] = null;
	}

	// Whether the pose is trustworthy this tic. Published rather than re-derived
	// so the lock and the carry cannot disagree with the drawing about it.
	private bool poseTrusted;
	bool PoseGood() const { return poseTrusted; }

	void DgTick()
	{
		// consoleplayer, because the VR pose fields are written for the camera
		// player alone and hold class defaults for everyone else -- both writers
		// key on `r_viewpoint.camera` and touch only that pawn. There is no path
		// by which a peer's hand pose reaches this machine.
		//
		// So this is a LOCAL read for a LOCAL decision. What it decides travels
		// afterwards as a command carrying a network ID, never as a position.
		let p = players[consoleplayer];
		if (!p || !p.mo)
		{
			target[0] = null; target[1] = null; poseTrusted = false;
			return;
		}
		let pmo = p.mo;

		if (pmo.Health <= 0 || !RSQDG_Reach.Flag("rsqdg_on", p, true))
		{
			target[0] = null; target[1] = null; poseTrusted = false;
			return;
		}

		// THE POSE COLLAPSES TO THE BODY WHEN A MENU IS OPEN -- it does not
		// freeze, which is the trap.
		//
		// OpenXRDeviceMode::SetUp() calls its base unconditionally and only then
		// gates the hand block on `gamestate == GS_LEVEL && menuactive ==
		// MENU_Off` (hw_openxrdevice.cpp:568). The level still renders behind an
		// open menu, so the fields fall back to the pawn's attack point, yaw
		// becomes viewYaw - 90 and pitch -viewPitch. The first frame after the
		// menu closes therefore reads as a one-metre swing.
		//
		// LATCHED ON A JUMP, NOT ON `menuactive`, and on purpose. Whether a mod
		// can read `menuactive` from play scope is not established -- stock's own
		// play code does it, but that is stock reading its own symbol. A jump
		// threshold needs no engine symbol at all, catches tracking loss as well
		// as menus, and cannot be wrong about something it does not consult.
		//
		// A metre in a single tic is 28.6 ms of arm movement. No arm does that.
		// IN THE TRACKING SPACE'S FRAME, NOT THE WORLD'S (PORT_SCOPE A2).
		//
		// The hand is measured relative to the pawn, and un-rotated by the yaw
		// of the TRACKING SPACE -- the room you are standing in -- before it is
		// differenced. Then:
		//
		//   - WALKING IS NOT A THROW. The hand's world position moves at
		//     walking speed while your arm is still; relative to the pawn it
		//     does not move. Opening a hand while walking used to throw.
		//   - A TURN IS NOT A THROW. A snap turn swings the tracking space,
		//     hand included, through 45 degrees about the pawn in one tic -- a
		//     third of a metre of "hand motion" in 28 ms. Un-rotated by the same
		//     45, it cancels. Smooth stick turning likewise.
		//   - A HEAD TURN IS NOT A THROW, and this is why it is not pmo.Angle.
		//     On QuestZDoom the pawn's angle FOLLOWS THE HEADSET
		//     (hw_openxrdevice.cpp: G_AddViewAngle(-hmdYawDelta)), while the
		//     hands stay where they are in the room. Un-rotating by the pawn's
		//     angle made a glance sideways swing every hand vector -- a hand
		//     0.4 m out under a 200 deg/s head turn read as 1.7 m/s, a throw.
		//     (Found in review, 2026-10-26; the first cut of this used Angle.)
		//
		// THE TRACKING YAW IS NOT EXPOSED, so it is inferred, and the inference
		// is exact in the cases that matter. A head turn changes Angle and
		// leaves both hands' world yaws alone. A snap or stick turn rotates
		// the whole tracking space, so Angle AND BOTH HAND YAWS change by the
		// same amount in the same tic. So the frame turns by Angle's change only
		// on a tic where both hands turned with it. A wrist that happens to
		// rotate by exactly the head's delta, on both hands at once, inside a
		// degree and a half, is the only thing that can fool it.
		//
		// The jump test uses the same frame, so a teleporter or a fast lift no
		// longer reads as tracking having lied.
		poseTrusted = true;
		// A SAVE COLLAPSES THE POSE FOR ONE TIC, and the jump test below cannot see it. The savegame
		// picture is rendered through the MONO VRMode::SetUp (hw_entrypoint.cpp:142, toscreen false),
		// which writes BOTH hands to the pawn's attack point, yaw - 90 and -pitch (hw_vrmodes.cpp:438-443),
		// and the playsim reads that before the next VR frame puts the hands back. Half a metre: under
		// rsqdg_jump_m, so a barrel held through a save was thrown at 5.6 m/s (rig, 2026-10-30). Two
		// real controllers never share one exact position and angle; that is the test. On the tic it
		// APPEARS only, so a flat-screen run (collapsed on every frame) is not blinded for good.
		bool same = pmo.AttackPos == pmo.OffhandPos && pmo.AttackAngle == pmo.OffhandAngle && pmo.AttackPitch == pmo.OffhandPitch;
		bool collapsed = same && !wasSame;
		wasSame = same;
		if (collapsed) poseTrusted = false;
		double ang = pmo.Angle;
		double hy0 = RSQDG_Reach.Yaw(pmo, 0);
		double hy1 = RSQDG_Reach.Yaw(pmo, 1);
		bool snapNow = framePrimed && abs(RSQDG_Reach.NormDeg(ang - lastAngle)) >= SNAP_DEG;
		// 2026-12-14: the pawn's yaw steps of the last second (RSQDG_TurnGuard, the end of this file; see the hand loop)
		if (!turnG) turnG = new('RSQDG_TurnGuard');
		turnG.Note(ang);
		if (framePrimed)
		{
			double dA  = RSQDG_Reach.NormDeg(ang - lastAngle);
			double dH0 = RSQDG_Reach.NormDeg(hy0 - lastHandYaw[0]);
			double dH1 = RSQDG_Reach.NormDeg(hy1 - lastHandYaw[1]);
			bool followed = abs(dH0 - dA) < FRAME_TOL && abs(dH1 - dA) < FRAME_TOL;
			if (abs(dA) > 0.01 && followed)
				frameYaw = RSQDG_Reach.NormDeg(frameYaw + dA);

			// A HEAD TURN BLINDS THE THROW FOR TWO TICS. Measured in the rig:
			// on the tic the head turns, the engine reports both hands rotated
			// the OTHER way by the same amount, and puts them back the tic
			// after -- the hand pose is built from the new headset yaw and the
			// previous view yaw for one tic. That is engine code, so a real
			// head turn does it too, and the hands appear to jump by turn x
			// arm length: a 20-degree glance read as a 4.7 m/s throw. Nothing
			// in the pose can tell that jump from a real one, so the sampler
			// records nothing on those tics. The cost: you cannot throw in the
			// same instant you whip your head round.
			if (abs(dA) > HEAD_TURN_DEG && !followed) quietTics = 2;
		}
		else
		{
			frameYaw = ang;   // any start will do; only changes are ever used
			framePrimed = true;
		}
		lastAngle = ang;
		lastHandYaw[0] = hy0;
		lastHandYaw[1] = hy1;

		for (int h = 0; h < 2; h++)
		{
			// 2026-11-03 (owner: "strafing left and right causes the melee 'whoosh'"): the frame's hand carried to where the
			// body is this tic, against the body at the VIEW's height (RSQDG_HandSync): a tic with no frame read a still
			// hand as a step-long throw, and a stair's view dip as a drop
			Vector3 now = RSQDG_HandSync.Fix(pmo, RSQDG_Reach.Palm(pmo, h), h);
			Vector3 off = now - RSQDG_HandSync.Body(pmo);
			Vector2 flat = Actor.RotateVector(off.xy, -frameYaw);
			Vector3 rel = (flat.x, flat.y, off.z);

			Vector3 dRel = rel - lastRel[h];
			// A SNAP TURN WHOSE FRAME CAME LATE (2026-12-12, owner: "everything should have this fix", RSQ Melee's rule, rig:
			// /home/claude/proof/snapfire). The frame turns only on a tic where both hands followed the pawn's step; when the
			// hands come a frame late the pawn steps one tic (quietTics, 2) and the hands the next, neither tic follows, and
			// the arrival jumps rel by the whole turn (about a third of a metre: under rsqdg_jump_m, a throw or a carried
			// object flung). At a low frame rate it came after the 2 quiet tics.
			// 2026-12-14 (owner: "snap turn still fires attacks when snap-turning rapidly"; RSQ Melee's RSQML_TurnGuard, the
			// same code): the 12-12 rule COUNTED the arrivals -- every step owed one, a tic the hand moved paid one, at most 3
			// -- and a run of snaps broke the count (a living hand moving on a step's tic paid for a turn not yet drawn; the
			// one-frame lag turns the hands out and back; the next snap's step paid the last one's arrival; the cap). Now no
			// count: RSQDG_TurnGuard keeps the pawn's yaw steps of the last second, and a move of the hand round the body that
			// a turn by a combination of them explains is that turn arriving -- it is taken out of the step (the frame
			// inferred above may have followed none, some or all of the run: the guard's differences of levels cover each),
			// and the tic is a turn tic for hold.zs SwingTick (TurnTic). A still hand reads ~0 however many snaps, however
			// late; a real throw in or right after the run is the part no turn explains.
			bool turnArrives = false;
			if (primed[h])
			{
				double ta = turnG.Fit(lastRel[h], rel);
				if (ta != 0)
				{
					turnArrives = true;
					Vector3 dT = rel - RSQDG_TurnGuard.TurnBy(lastRel[h], ta);
					if (dT.Length() < dRel.Length()) dRel = dT;
				}
			}
			if (snapNow || turnArrives) mTurnTic[h] = level.maptime;   // 2026-12-12 code read: for hold.zs SwingTick (TurnTic)
			if (primed[h])
			{
				double jumped = RSQDG_Reach.Metres(dRel);
				if (jumped > RSQDG_Reach.Num("rsqdg_jump_m", p, 1.0))
					poseTrusted = false;
			}
			// A bad pose contributes a ZERO sample rather than the collapse
			// delta, which would otherwise be the hardest throw of the session.
			palmVel[h * PITCH_WINDOW + palmAt[h]] =
				(primed[h] && poseTrusted && quietTics <= 0) ? dRel : (0, 0, 0);
			palmAt[h] = (palmAt[h] + 1) % PITCH_WINDOW;
			// THIS TIC'S STEP for hold.zs's throw (owner 11-06, D40): a step of exactly nothing is a tic with no new pose
			// (no frame drew the hands between two tics, so the hand is carried to the body unchanged), not a stop
			stepNow[h] = (primed[h] && poseTrusted && quietTics <= 0) ? dRel : (0, 0, 0);
			stepNew[h] = rel != lastRel[h];

			lastRel[h] = rel;
			primed[h] = true;
		}
		if (quietTics > 0) quietTics--;

		// The wrist is sampled whatever the pose is doing, because the sampler
		// needs an unbroken chain to difference against -- it just contributes
		// zero on a tic it cannot trust.
		SampleWrist(pmo, 0, poseTrusted);
		SampleWrist(pmo, 1, poseTrusted);
		// and the tic after must not difference against the collapsed pose (a throw, or a flick)
		if (collapsed) { primed[0] = false; primed[1] = false; pitchPrimed[0] = false; pitchPrimed[1] = false; }

		// Hold last tic's answer through a bad pose rather than acquiring from
		// the body. Every consumer must do the same: a carry that recomputed
		// from the live hand point would drag a held object into the player's
		// chest for as long as the menu stayed open.
		if (!poseTrusted) return;

		// one walk for both hands when both palms are out (RSQDG_Cone.Gather)
		bool ok0 = RSQDG_Reach.PalmOk(pmo, p, 0), ok1 = RSQDG_Reach.PalmOk(pmo, p, 1);
		double reach = RSQDG_Reach.Num("rsqdg_reach", p, 512.0);
		if (ok0 && ok1 && reach > 0)
		{
			RSQDG_Cone.Gather(pmo, RSQDG_Reach.Palm(pmo, 0), RSQDG_Reach.Palm(pmo, 1), reach, mCand);
			target[0] = RSQDG_Cone.BestFrom(pmo, p, 0, mCand);
			target[1] = RSQDG_Cone.BestFrom(pmo, p, 1, mCand);
			mCand.Clear();
		}
		else
		{
			target[0] = ok0 ? RSQDG_Cone.Best(pmo, p, 0) : null;
			target[1] = ok1 ? RSQDG_Cone.Best(pmo, p, 1) : null;
		}
	}

	private transient Array<Actor> mCand;   // this tic's cone candidates (Gather), emptied after use
	private bool wasSame;          // last tic both hands were written to one point (a collapse)
	private Vector3 lastRel[2];   // palm relative to the pawn, in the tracking frame
	private bool    primed[2];

	// The inferred yaw of the tracking space, and what it is inferred from.
	const FRAME_TOL = 1.5;        // degrees: how closely both hands must follow
	const HEAD_TURN_DEG = 0.5;    // degrees/tic of unfollowed pawn turn = a head turn
	private int     quietTics;    // tics the throw sampler records nothing
	private double  frameYaw;
	private double  lastAngle;
	private double  lastHandYaw[2];
	private bool    framePrimed;
	// a snap turn the frames had not drawn on its tic (2026-12-12, see the hand loop above)
	const SNAP_DEG = 10.0;        // degrees/tic of pawn turn: a snap (or a teleport's facing)
	// 2026-12-14: the pawn's yaw steps of the last second (RSQDG_TurnGuard); it replaced the 12-12 per-hand debt (STILL_UNITS,
	// TURN_WAIT, snapStale, snapRel, snapTo, snapOwed)
	private RSQDG_TurnGuard turnG;

	// ---- palm velocity, for the throw --------------------------------------
	//
	// DIFFERENCED, because there is none to read. The fork's AttackVel and
	// OffhandVel are OpenXR's own XrSpaceVelocity and they do not exist on
	// stock; the entire VR surface here is ten readonly pose fields.
	//
	// THE PEAK OVER A WINDOW, not the last tic. A throw is decided by the
	// fastest part of the motion, and the hand is usually already decelerating
	// by the time the fingers open -- taking the final tic would under-read
	// every throw and the player would have to exaggerate to compensate.
	private Vector3 palmVel[2 * PITCH_WINDOW];
	private int     palmAt[2];

	// Map units per tic, direction included, IN THE WORLD -- a throw needs to
	// know which way. The samples are in the tracking frame; the peak is turned
	// back into the world by the frame's current yaw.
	//
	// READ OVER TWO TICS, NOT ONE (owner pick 24, 2026-10-31; apply/04_DISTANCEGRAB.md §4 item 1a,
	// surveys/06_GRAB_INTERACTION.md §4.4). The peak is taken over the window's 2-tic deltas --
	// each pair of adjacent per-tic samples averaged -- and no longer over single tics. A 1-tic delta
	// carries twice the quantisation and jitter of a 2-tic one, and the MAXIMUM of a noisy set turns
	// that noise straight into an over-read: the harder the throw, the more samples it has to find a
	// lucky one in. It also stops one stale tic (the pose written per rendered frame, so a slow frame
	// repeats the last hand and the next tic carries two tics of motion) from reading as a throw of
	// twice the speed. Still per tic, so nothing that multiplies it changes units.
	Vector3 PalmVelocity(int hand) const
	{
		if (hand != 0 && hand != 1) return (0, 0, 0);
		Vector3 best = (0, 0, 0);
		double bestLen = -1.0;
		for (int i = 0; i < PITCH_WINDOW; i++)
		{
			// sample i and the one before it in time (the ring is written at palmAt, oldest first);
			// the oldest sample has no older partner inside the window, so it is only ever the newer half
			if (i == palmAt[hand]) continue;
			int j = (i + PITCH_WINDOW - 1) % PITCH_WINDOW;
			Vector3 v = (palmVel[hand * PITCH_WINDOW + i] + palmVel[hand * PITCH_WINDOW + j]) * 0.5;
			// Compared in REAL length, not map length, or a mostly-vertical
			// throw would be judged against a stretched axis and win ties it
			// should lose.
			double l = RSQDG_Reach.Metres(v);
			if (l > bestLen) { bestLen = l; best = v; }
		}
		Vector2 w = Actor.RotateVector(best.xy, frameYaw);
		return (w.x, w.y, best.z);
	}

	// The old reading (the fastest single tic), kept for the debug line only: the release prints both
	// so the two estimators can be compared on a real throw.
	// ---- the throw's own reads (hold.zs, owner 11-06: "Throwing is still off, sometimes it doesn't follow through, or it
	// drops at my feet"; docs/DECISIONS.md D40) ----
	private Vector3 stepNow[2];
	private bool stepNew[2];
	private int mTurnTic[2];

	// 2026-12-12 code read (combined rig check: a barrel held through a snap clubbed the dummies, 16/20 snaps at 90 Hz): the
	// last tic this hand's frame turned with the pawn -- a pawn yaw step (a snap, RSQ Wheel's hand-back, a teleport's
	// facing) or, after a stale step, the first tic the hand moved (the turn arriving). hold.zs SwingTick reads it.
	int TurnTic(int hand) const { return (hand == 0 || hand == 1) ? mTurnTic[hand] : -1; }

	// this tic's palm step, map units, the body's motion taken out (the frame-carried hand, HandSync), in the world
	Vector3 StepWorld(int hand) const
	{
		if (hand != 0 && hand != 1) return (0, 0, 0);
		Vector2 w = Actor.RotateVector(stepNow[hand].xy, frameYaw);
		return (w.x, w.y, stepNow[hand].z);
	}

	// this tic brought a new hand pose (false: a tic with no frame between, the step says nothing)
	bool StepFresh(int hand) const { return (hand == 0 || hand == 1) && stepNew[hand]; }

	// THE THROW'S VELOCITY: the fastest 2-tic window of the last ~200 ms that moves AWAY from you (across the ground
	// within 60 degrees of where you face, the auto-throw's own gate), so a wind-up faster than the throw is never
	// what leaves the hand. None such (a sideways or straight-up toss): PalmVelocity, the old read.
	Vector3 ThrowVelocity(int hand, double faceAngle) const
	{
		if (hand != 0 && hand != 1) return (0, 0, 0);
		Vector2 face = (cos(faceAngle), sin(faceAngle));
		Vector3 best = (0, 0, 0);
		double bestLen = -1.0;
		for (int i = 0; i < PITCH_WINDOW; i++)
		{
			if (i == palmAt[hand]) continue;
			int j = (i + PITCH_WINDOW - 1) % PITCH_WINDOW;
			Vector3 v = (palmVel[hand * PITCH_WINDOW + i] + palmVel[hand * PITCH_WINDOW + j]) * 0.5;
			Vector2 w = Actor.RotateVector(v.xy, frameYaw);
			double across = w.Length();
			if (across < 0.001 || (w dot face) <= 0.5 * across) continue;
			double l = RSQDG_Reach.Metres(v);
			if (l > bestLen) { bestLen = l; best = (w.x, w.y, v.z); }
		}
		return bestLen > 0 ? best : PalmVelocity(hand);
	}

	// THE THROW WINDOW STARTS AT THE TAKE (owner 2026-11-22, the pulled barrel; hold.zs Take): what the hand did before it
	// held anything -- the pull's flick toward you, the reach to the thing -- is not a throw of it. The ring is zeroed;
	// it fills again from the next tic.
	void ForgetPalm(int hand)
	{
		if (hand != 0 && hand != 1) return;
		for (int i = 0; i < PITCH_WINDOW; i++) palmVel[hand * PITCH_WINDOW + i] = (0, 0, 0);
	}

	// one 2-tic window's metres if it goes away from you (ThrowVelocity's own forward gate), else 0
	private double ForwardM(int hand, int i, Vector2 face) const
	{
		int j = (i + PITCH_WINDOW - 1) % PITCH_WINDOW;
		Vector3 v = (palmVel[hand * PITCH_WINDOW + i] + palmVel[hand * PITCH_WINDOW + j]) * 0.5;
		Vector2 w = Actor.RotateVector(v.xy, frameYaw);
		double across = w.Length();
		if (across < 0.001 || (w dot face) <= 0.5 * across) return 0;
		return RSQDG_Reach.Metres(v);
	}

	// THE NEWEST 2-TIC WINDOW'S FORWARD SPEED, metres a tic (0: not going away from you), for the palm's let-go (hold.zs
	// LetGoPalm, owner 2026-11-22: it waits for the stroke to peak)
	double ForwardNowM(int hand, double faceAngle) const
	{
		if (hand != 0 && hand != 1) return 0;
		int newest = (palmAt[hand] + PITCH_WINDOW - 1) % PITCH_WINDOW;
		Vector2 face = (cos(faceAngle), sin(faceAngle));
		return ForwardM(hand, newest, face);
	}

	double PeakOneTicMps(int hand) const
	{
		if (hand != 0 && hand != 1) return 0;
		double b = 0;
		for (int i = 0; i < PITCH_WINDOW; i++) b = max(b, RSQDG_Reach.Metres(palmVel[hand * PITCH_WINDOW + i]));
		return b * TICRATE;
	}

	// ---- the wrist, for the launch gesture ---------------------------------
	//
	// THERE IS NO HAND VELOCITY ON THIS ENGINE. None -- no linear velocity, no
	// angular rate, no trigger or grip scalar. The whole VR surface is ten
	// readonly pose fields. The fork added AttackVel/OffhandVel natives; they do
	// not exist here, so any motion gesture has to difference the pose itself.
	//
	// WRIST PITCH RATE, and it is turn-immune AT SOURCE rather than by
	// correction. Stock writes `AttackPitch = -weaponangles[PITCH]` with no yaw
	// term at all (hw_openxrdevice.cpp:586-588); the yaw term appears only in
	// AttackAngle (:590). So a snap turn cannot contaminate this, and the fork's
	// VRTurnYaw accumulator -- which does not exist on stock -- is not needed.
	//
	// That is also why the shoulder-pull gesture is dropped rather than ported:
	// it pairs a position delta against a yaw-carrying direction with nothing to
	// reconcile the two frames, which is broken here and was always fragile.
	//
	// A RATE, NOT A TOTAL. Degrees per tic, so a slow deliberate lift of the
	// whole forearm never crosses it however far it travels, while a sharp tip
	// of the wrist does immediately. That is what separates the gesture from
	// ordinary aiming, and it is why raising the threshold is the fix if it ever
	// misfires -- not shortening the window.
	//
	// ERGONOMICS, not technology, decided this. Dragging the hand back toward
	// the body is a SHOULDER movement, and seated with an elbow on an armrest
	// that is the one motion you cannot repeat. A wrist tip is the same intent
	// routed through the joint that is still free. This mod is played seated.
	const PITCH_WINDOW = 7;   // ~200 ms. The peak lingers long enough that a
	                          // release a tic or two after the flick still sees it.

	private double pitchRate[2 * PITCH_WINDOW];
	private int    pitchAt[2];
	private double lastPitch[2];
	private bool   pitchPrimed[2];

	// The fastest single tic in the window, upward only. Upward because the
	// gesture is "tip it up at me"; a downward flick is putting something down.
	double PeakPitchUp(int hand) const
	{
		if (hand != 0 && hand != 1) return 0.0;
		double best = 0.0;
		for (int i = 0; i < PITCH_WINDOW; i++)
		{
			double v = pitchRate[hand * PITCH_WINDOW + i];
			if (v > best) best = v;
		}
		return best;
	}

	// Called once the gesture has fired, so the lingering peak cannot fire a
	// second launch the instant the first one lands.
	void ForgetWrist(int hand)
	{
		if (hand != 0 && hand != 1) return;
		for (int i = 0; i < PITCH_WINDOW; i++)
			pitchRate[hand * PITCH_WINDOW + i] = 0.0;
	}

	private void SampleWrist(PlayerPawn pmo, int h, bool good)
	{
		double now = RSQDG_Reach.Pitch(pmo, h);
		if (!pitchPrimed[h]) { lastPitch[h] = now; pitchPrimed[h] = true; }

		// Wrapped, because pitch crossing +/-180 is not a 360-degree flick.
		double d = now - lastPitch[h];
		while (d > 180) d -= 360;
		while (d < -180) d += 360;
		lastPitch[h] = now;

		// A bad pose contributes NOTHING rather than a huge bogus delta. The
		// collapse to the body position when a menu opens would otherwise read
		// as the sharpest wrist flick of the session.
		pitchRate[h * PITCH_WINDOW + pitchAt[h]] = good ? d : 0.0;
		pitchAt[h] = (pitchAt[h] + 1) % PITCH_WINDOW;
	}

	// SETTINGS GENERATIONS, each once (rsqdg_cfgver; FindCVar, the values the config saves).
	// 1 (2026-10-31, owner: "smoother, quicker arc / travel time, rotating, some life"): a quicker, higher, turning pull.
	static void Migrate()
	{
		let ver = RSQDG_CvKeep.Find("rsqdg_cfgver");
		if (!ver) return;
		CVar c;
		if (ver.GetInt() < 1)
		{
			c = RSQDG_CvKeep.Find("rsqdg_path_speed"); if (c) c.SetFloat(22.0);
			c = RSQDG_CvKeep.Find("rsqdg_path_tmax");  if (c) c.SetFloat(40.0);
			c = RSQDG_CvKeep.Find("rsqdg_path_arc");   if (c) c.SetFloat(0.25);
			c = RSQDG_CvKeep.Find("rsqdg_tumble");     if (c) c.SetFloat(1.0);
			ver.SetInt(1);
		}
		// 2 (2026-10-31, owner: "barrels blow on impact"): the barrel goes off by how hard it was THROWN, 4 m/s.
		if (ver.GetInt() < 2)
		{
			c = RSQDG_CvKeep.Find("rsqdg_throw_explode"); if (c) c.SetFloat(4.0);
			ver.SetInt(2);
		}
		// 3 (2026-10-31, owner: "i don't want to grab corpses"): corpses off.
		if (ver.GetInt() < 3)
		{
			c = RSQDG_CvKeep.Find("rsqdg_corpses"); if (c) c.SetBool(false);
			ver.SetInt(3);
		}
		// 4 (2026-12-07, owner): Catch Window 4 -> 12 tics; a saved 4 (the old default) moves, any other value stays.
		if (ver.GetInt() < 4)
		{
			c = RSQDG_CvKeep.Find("rsqdg_catch_hold"); if (c && c.GetFloat() == 4.0) c.SetFloat(12.0);
			ver.SetInt(4);
		}
		// 5 (2026-12-14, owner's first desktop play): the Reach Cone off by default ("should it just be the beam?") and the
		// Arc pull's pace by distance ("1000 miles an hour, insane"): Arc Speed is now the TOP speed (22 -> 14 m/s),
		// Shortest Flight 6 -> 10 tics, Longest 40 -> 60. Each moves only from the old default; a value he chose stays.
		if (ver.GetInt() < 5)
		{
			c = RSQDG_CvKeep.Find("rsqdg_cone");       if (c && c.GetBool()) c.SetBool(false);
			c = RSQDG_CvKeep.Find("rsqdg_path_speed"); if (c && c.GetFloat() == 22.0) c.SetFloat(14.0);
			c = RSQDG_CvKeep.Find("rsqdg_path_tmin");  if (c && c.GetFloat() == 6.0) c.SetFloat(10.0);
			c = RSQDG_CvKeep.Find("rsqdg_path_tmax");  if (c && c.GetFloat() == 40.0) c.SetFloat(60.0);
			ver.SetInt(5);
		}
		// 6 (2026-12-14b, owner: "did you play Alyx? ... lumberingly launch themselves into the air in a massive arc"): the
		// Arc pull is a gravity-glove throw (flight.zs StartPath). Four rows MEAN something new, so they take the new value
		// whatever they hold (an old value read the new way would be wrong): Arc Speed (14 m/s top -> 45, the distance rate),
		// Shortest Flight (10 -> 13 tics, now every pull's base), Arc Height -> Arc Gravity (0.25 of the distance -> 1.3 g),
		// Pull Smoothness -> Catch Ease (0.6 -> 0.5 m). Three keep their meaning and move only from the 12-14 default:
		// Catch Speed 3 -> 5 m/s, Longest Flight 60 -> 30 tics, Arc Pull In 1.6 -> 1 (off).
		if (ver.GetInt() < 6)
		{
			c = RSQDG_CvKeep.Find("rsqdg_path_speed");  if (c) c.SetFloat(45.0);
			c = RSQDG_CvKeep.Find("rsqdg_path_tmin");   if (c) c.SetFloat(13.0);
			c = RSQDG_CvKeep.Find("rsqdg_path_arc");    if (c) c.SetFloat(1.3);
			c = RSQDG_CvKeep.Find("rsqdg_path_smooth"); if (c) c.SetFloat(0.5);
			c = RSQDG_CvKeep.Find("rsqdg_path_vcatch"); if (c && c.GetFloat() == 3.0) c.SetFloat(5.0);
			c = RSQDG_CvKeep.Find("rsqdg_path_tmax");   if (c && c.GetFloat() == 60.0) c.SetFloat(30.0);
			c = RSQDG_CvKeep.Find("rsqdg_path_accel");  if (c && abs(c.GetFloat() - 1.6) < 0.001) c.SetFloat(1.0);
			ver.SetInt(6);
		}
	}

	void DgLoaded(WorldEvent e)
	{
		Migrate();
		target[0] = null; target[1] = null;
		primed[0] = false; primed[1] = false;
		framePrimed = false;
		poseTrusted = false;
	}

	void DgUnloaded(WorldEvent e)
	{
		target[0] = null; target[1] = null;
		primed[0] = false; primed[1] = false;
		framePrimed = false;
		poseTrusted = false;
	}
}

// THE SNAP-TURN GUARD (2026-12-14; owner: "snap turn still fires attacks when snap-turning rapidly"). The SAME code as RSQ
// Melee's RSQML_TurnGuard (Melee/zscript/rsqml/core.zs, whose header says why the 12-12 counting rule failed and how this
// one reads), BD22 VR's RSVR_TurnGuard and the shared readers' copies (<P>_ThrowTurnGuard, <P>_GTurnGuard), under this
// mod's own name (every copy must load beside every other). Change one, change them all. Read by RSQDG_Aim (the hand loop; hold.zs SwingTick through TurnTic).
class RSQDG_TurnGuard play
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
