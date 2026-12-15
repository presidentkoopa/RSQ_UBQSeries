// @P@_GCopy -- @MOD@'s OWN gesture reader (tools/gestcopy/gestcopy_template.zs, written by tools/gestcopy/gen_gestcopy.py;
// GENERATED, do not edit here). Owner 2026-11-04 19:45: "I worry that anyone who uses Gun Cards won't have the standout
// feature of the watch check card because they didn't have Gestures." So each mod whose standout rides on a gesture
// carries the detector itself. (It began as a copy of RSQ Gestures' reader, later RSQ Accessibility's; Accessibility was
// removed 2026-11-27, owner: "remove the whole mod", so this copy is the only reader and asks no other mod.)
//
// WHAT IT IS. The reader's pose rules and numbers, each number the default the old reader's settings gave (those
// settings are gone with Accessibility), the left hand mirrored the same way.
@IF INSPECT@
//   INSPECT  the watch check, one hand: in front of the eyes at chest-to-face height, wrist turned INS_TWIST degrees,
//            still, held INS_HOLD tics.
@END@
@IF LOOK@
//   LOOK     the wrist checks by the rule of 2026-11-27 (owner: "Look at it, it shows"; "i want them to be fuckin
//            reliable"): the watch check ("inspect", the back of the wrist) and the pulse check ("pulse", the inside of
//            the wrist). A side of a wrist is checked while its face is turned toward your eyes AND you are looking toward
//            that wrist. No box, no pitch limit, no stillness, no hold: the answer is 0 or 2. See THE WRIST CHECK below.
//            It reads the raw hand pose and does not carry INSPECT's box reader. It has no tick in the hand and names
//            nothing on screen.
@END@
@IF PAIR@
//   PAIR     both hands down, both thrown apart, both palms out, both palms thrust, sent as the network event
//            @p@_pair (arg0 the kind, arg1 hundredths).
@END@
// Nothing is measured unless someone asked in the last IDLE tics.
// NETPLAY: the pose is the console player's local hardware; the answers are about the console player.
//
// THE HANDS: @HS@.Fix (tools/handsync), the frame's hand carried to the body this tic.

// where a hand is and how it is turned, in the player's own frame, in metres; every hand its own controller
class @P@_GPose
{
	const ARM_MAX = 96.0;

	static clearscope double UnitsPerMeter() { let c = CVar.FindCVar("vr_vunits_per_meter"); double u = c ? c.GetFloat() : 34.0; return u > 1.0 ? u : 34.0; }
	static clearscope double Stretch() { double ps = level.pixelstretch; return ps > 0.1 ? ps : 1.2; }
	static clearscope bool MainIsLeft() { let cs = CVar.FindCVar("vr_control_scheme"); return cs && cs.GetInt() >= 10; }
	static clearscope bool IsLeft(int hand) { return (hand == 0) == MainIsLeft(); }

	static clearscope bool PoseGood(PlayerPawn pmo, int hand)
	{
		if (!pmo || !pmo.player || !pmo.OverrideAttackPosDir) return false;
		if (pmo.AttackPos == pmo.OffhandPos) return false;
		Vector3 h = HandPos(pmo, hand);
		if (h.x == 0 && h.y == 0 && h.z == 0) return false;
		Vector3 d = h - pmo.Pos;
		if (d.xy.Length() > ARM_MAX) return false;
		if (d.z < -ARM_MAX || d.z > pmo.Height + ARM_MAX) return false;
		return true;
	}
	static clearscope Vector3 HandPos(PlayerPawn pmo, int hand) { return hand == 0 ? pmo.AttackPos : pmo.OffhandPos; }
	// THE ENGINE'S FIXED EYE HEIGHT (owner 2026-11-11, design/rigtest_2026-11-10/RESULTS_DOWNSHOT.md). With
	// vr_crouch_use_button on, QuestZDoom 17.3 places the eyes and the hands at viewz + the headset's height - a height it
	// caches ONCE (hw_openxrdevice.cpp:158-170, getDoomPlayerHeightWithoutCrouch: the pawn's ViewHeight at its first
	// frame). RSQ SlowMo's DOWN scales the pawn's ViewHeight to 40% while you are down, so pmo.ViewHeight is not that number
	// then; the pawn class's default (pmo.Default) is, crouched or not. A crouch still reaches the eyes through viewz. Code only, not shown.
	static clearscope double StandEyeHeight(PlayerPawn pmo) { return pmo ? pmo.Default.ViewHeight : 41.0; }

	static clearscope Vector3 EyePos(PlayerPawn pmo)
	{
		let p = pmo.player;
		double u = UnitsPerMeter(), ps = Stretch();
		let adj = CVar.FindCVar("vr_height_adjust");
		double hmdH = (pmo.HmdPosition.y + (adj ? adj.GetFloat() : 0)) * u / ps;
		let cb = CVar.FindCVar("vr_crouch_use_button");
		double h = (cb && cb.GetBool()) ? StandEyeHeight(pmo) : hmdH;
		return (pmo.Pos.x, pmo.Pos.y, p.viewz + hmdH - h);
	}
	static clearscope Vector3 Metric(Vector3 v) { return (v.x, v.y, v.z * Stretch()) / UnitsPerMeter(); }
	static clearscope Vector3 FromEyes(PlayerPawn pmo, int hand) { return Metric(HandPos(pmo, hand) - EyePos(pmo)); }
	static clearscope Vector3 Body(PlayerPawn pmo, int hand)
	{
		Vector3 d = FromEyes(pmo, hand);
		double c = cos(pmo.Angle), s = sin(pmo.Angle);
		return (d.x * c + d.y * s, -d.x * s + d.y * c, d.z);
	}
	static clearscope double Roll(PlayerPawn pmo, int hand)  { return hand == 0 ? pmo.AttackRoll : pmo.OffhandRoll; }
	static clearscope double Pitch(PlayerPawn pmo, int hand) { return hand == 0 ? pmo.AttackPitch : pmo.OffhandPitch; }
}

// the reader, the parts named above. STATIC (never in a save; started afresh on every level).
class @P@_GCopy : StaticEventHandler
{
	const IDLE = 35;
	const RING = 9;
	const SNAP = 8.0;
	// (STILL_M / TURN_WAIT went 2026-12-14: a late turn's arrival is @P@_GTurnGuard's, the end of this file)
	const NEVER = -1000000.0;
	const SAME_PEAK = 30.0;
@IF PAIR@
	const PAIR_DOWN  = 0;
	const PAIR_APART = 1;
	const PAIR_PALMS = 2;
	const PAIR_THRUST = 3;
	const PAIR_KINDS = 4;
@END@

	int lastAsk, lastRun;
	double prevAngle;
	bool live[2];
	Vector3 prevRel[2];
	double rvx[18], rvy[18], rvz[18];
	int ringAt[2], ringN[2];
	// 2026-12-14: the yaw steps of the last second, and the turn that explains a hand's move, if any (A SNAP TURN IS NO
	// GESTURE, Update; @P@_GTurnGuard below); prevBody: each hand against the body at the last tic (map units). The guard
	// replaced the 12-12 per-hand debt (turnStale, turnRel, turnTo, turnOwed).
	@P@_GTurnGuard turnG;
	Vector3 prevBody[2];
@IF INSPECT@
	int insState[2], insTics[2];
@END@
@IF LOOK@
	// per hand: the watch check and the pulse check, 0 not or 2 checked; tics the watch check has been met
	int insState[2], insTics[2], pulState[2];
@END@
@IF PAIR@
	int quietTill;
	transient Service svcGrapple, svcWheel;
	transient int svcLook;
	double downAt[2], downMps[2], apartAt[2], palmsAt[2], thrustAt[2], thrustMps[2], saidAt[PAIR_KINDS];
	int pairAsk;
	double palmsHeldFor;
	bool palmsSaid;
@END@

	static @P@_GCopy Get() { return @P@_GCopy(StaticEventHandler.Find("@P@_GCopy")); }
	static clearscope int Opt(String n, int d) { let c = CVar.FindCVar(n); return c ? c.GetInt() : d; }
	static double NowMs() { return gametic * 1000.0 / TICRATE; }
	static bool Dbg() { return Opt("@DBG@", 0) >= 1; }

	override void OnRegister() { ResetAll(); lastAsk = -1000; lastRun = -1; }
	override void WorldLoaded(WorldEvent e) { ResetAll(); lastAsk = -1000; lastRun = -1; }

	void ResetAll()
	{
		if (turnG) turnG.Clear();	// 2026-12-14: no yaw read while idle, so no step kept from before
		for (int h = 0; h < 2; h++)
		{
			live[h] = false; ringN[h] = 0; ringAt[h] = 0;
@IF INSPECT@
			insState[h] = 0; insTics[h] = 0;
@END@
@IF LOOK@
			insState[h] = 0; insTics[h] = 0; pulState[h] = 0;
@END@
@IF PAIR@
			downAt[h] = NEVER; downMps[h] = 0; apartAt[h] = NEVER; palmsAt[h] = NEVER; thrustAt[h] = NEVER; thrustMps[h] = 0;
@END@
		}
@IF PAIR@
		for (int k = 0; k < PAIR_KINDS; k++) saidAt[k] = NEVER;
		pairAsk = -1000;
		palmsHeldFor = 0; palmsSaid = false;
@END@
	}

	PlayerPawn Me()
	{
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !playeringame[consoleplayer]) return null;
		let p = players[consoleplayer];
		if (!p || !p.mo || p.mo.health <= 0) return null;
		return p.mo;
	}

@IF PAIR@
	// the two-hand events are read while a mod asked about them in the last second
	bool TwoHandWanted() { return gametic - pairAsk <= IDLE; }
	bool Running() { return gametic - lastAsk <= IDLE || TwoHandWanted(); }
@END@
@IF !PAIR@
	bool Running() { return gametic - lastAsk <= IDLE; }
@END@

	override void WorldTick()
	{
		if (!Running())
		{
			if (lastRun >= 0) { ResetAll(); lastRun = -1; }
		}
		else Update();
	}

	void Update()
	{
		if (lastRun == gametic) return;
		lastRun = gametic;
		let pmo = Me();
		if (!pmo) { ResetAll(); return; }

		// A SNAP TURN IS NO GESTURE (2026-12-12, the rule of RSQ Melee's gloves.zs / shove.zs, rig: /home/claude/proof/snapfire):
		// the hands are written per rendered frame, so on the snap tic a hand often still holds the pre-turn frame and the next
		// drawn frame jumps it by the turn. Wiping on the snap tic alone kept that jump as a velocity. A hand that did not move
		// on the snap tic (against the body, not the eye) is wiped again on the first tic it moves (the turn arriving, however
		// late, up to TURN_WAIT tics).
		// 2026-12-14 (owner: "snap turn still fires attacks when snap-turning rapidly"; RSQ Melee's RSQML_TurnGuard, the same
		// code): that rule COUNTED -- every step owed one arrival, a tic the hand moved paid one, at most 3 -- and a run of
		// snaps broke the count. Now no count: @P@_GTurnGuard keeps the yaw steps of the last second and answers the turn,
		// if any, that explains a hand's move round the body; the velocity is what is left (shove.zs's way). A still hand
		// reads ~0 however many snaps, however late, in whatever order; a real gesture in or right after a run reads as
		// before. The snap tic's own wipe stays.
		if (!turnG) turnG = new('@P@_GTurnGuard');
		turnG.Note(pmo.Angle);
		bool snapNow = abs(Actor.DeltaAngle(prevAngle, pmo.Angle)) >= SNAP;
		if (snapNow) { live[0] = false; live[1] = false; ringN[0] = 0; ringN[1] = 0; }
		prevAngle = pmo.Angle;

@IF LOOK@
		// the wrist checks first, from the raw hand pose (no swap: a hand is its own controller)
		for (int h = 0; h < 2; h++) Look1(pmo, h);
@END@
		for (int h = 0; h < 2; h++)
		{
			if (!@P@_GPose.PoseGood(pmo, h))
			{
				live[h] = false; ringN[h] = 0;
@IF INSPECT@
				SetInspect(h, 0);
				insTics[h] = 0;
@END@
				continue;
			}
			Vector3 hp = @HS@.Fix(pmo, @P@_GPose.HandPos(pmo, h), h);
			Vector3 rel = @P@_GPose.Metric(hp - @P@_GPose.EyePos(pmo));
			// the turn is found against the body (the axis the hands turn round, map units), not the eye: the eye carries the
			// headset's own height and place, which move on their own every tic
			Vector3 bodyNow = hp - @HS@.Body(pmo);
			if (live[h])
			{
				Vector3 step = rel - prevRel[h];
				double ta = turnG.Fit(prevBody[h], bodyNow);
				if (ta != 0)
				{
					Vector3 turned = @P@_GTurnGuard.TurnBy(prevBody[h], ta) - prevBody[h];	// the turn's own move (flat: no z)
					Vector3 left = step - @P@_GPose.Metric((turned.x, turned.y, 0));
					if (left.Length() < step.Length()) step = left;
				}
				Vector3 v = step * TICRATE;
				int at = (ringAt[h] + 1) % RING;
				ringAt[h] = at;
				rvx[h * RING + at] = v.x; rvy[h * RING + at] = v.y; rvz[h * RING + at] = v.z;
				if (ringN[h] < RING) ringN[h]++;
			}
			prevBody[h] = bodyNow;
			prevRel[h] = rel;
			live[h] = true;
@IF INSPECT@
			Inspect1(pmo, h);
@END@
		}
@IF PAIR@
		bool quiet = Quiet(pmo);
		if (TwoHandWanted()) TwoHand(pmo, quiet);
@END@
	}

	Vector3 VelAgo(int h, int ago)
	{
		int i = (ringAt[h] - ago + RING * 4) % RING;
		return (rvx[h * RING + i], rvy[h * RING + i], rvz[h * RING + i]);
	}
	double SpeedNow(int h)
	{
		int n = min(ringN[h], 3);
		if (n <= 0) return 0;
		Vector3 s = (0, 0, 0);
		for (int i = 0; i < n; i++) s += VelAgo(h, i);
		s /= n;
		return s.Length();
	}
	int PeakAgo(int h)
	{
		int best = -1; double bs = -1;
		for (int i = 0; i < ringN[h]; i++) { double s = VelAgo(h, i).Length(); if (s > bs) { bs = s; best = i; } }
		return best;
	}
	Vector3 PeakVel(int h) { int a = PeakAgo(h); return a < 0 ? (0, 0, 0) : VelAgo(h, a); }
	double PeakAgeMs(int h) { int a = PeakAgo(h); return a < 0 ? -1 : a * 1000.0 / TICRATE; }

	PlayerPawn Asked(int pn)
	{
		lastAsk = gametic;
		if (pn != consoleplayer) return null;
		Update();
		return Me();
	}

@IF INSPECT@
	// ---- INSPECT: the watch check, the old reader's box rule and numbers ---------------------------------------------
	// the box in front of the eyes, metres (forward near / far, down, up, to the side), the pitch limit in degrees
	const INS_NEAR = 0.15;
	const INS_FAR = 0.65;
	const INS_LOW = 0.30;
	const INS_HIGH = 0.20;
	const INS_SIDE = 0.35;
	const INS_PITCH = 60.0;
	const INS_TWIST = 35.0;       // degrees the back of the wrist turns to start the check
	const INS_UNTWIST = 20.0;     // degrees it may come back and keep it
	const INS_STILL = 1.2;        // m/s: slower than this is still
	const INS_HOLD = 6;           // tics held to go from entering to held
	const INS_SLACK = 0.05;       // metres the box grows while the check is kept
	void SetInspect(int h, int s)
	{
		if (insState[h] == s) return;
		if (Dbg()) Console.Printf("@P@ watch check: %s hand %d -> %d (t%d)", h == 0 ? "main" : "off", insState[h], s, level.maptime);
		insState[h] = s;
	}

	static bool InspectPose(PlayerPawn pmo, int h, double slack, double need)
	{
		Vector3 b = @P@_GPose.Body(pmo, h);
		if (b.x < INS_NEAR - slack || b.x > INS_FAR + slack) return false;
		if (b.z < -INS_LOW - slack || b.z > INS_HIGH + slack) return false;
		if (abs(b.y) > INS_SIDE + slack) return false;
		if (abs(Actor.Normalize180(@P@_GPose.Pitch(pmo, h))) > INS_PITCH + slack * 100) return false;
		double r = Actor.Normalize180(@P@_GPose.Roll(pmo, h));
		// the back of the wrist toward the eyes; the left controller reports the mirrored twist with the opposite sign (the
		// reader's rig measurement), so the sign is flipped for the physical left hand
		double s = @P@_GPose.IsLeft(h) ? -1 : 1;
		return -r * s >= need;
	}

	void Inspect1(PlayerPawn pmo, int h)
	{
		int s = insState[h];
		bool still = SpeedNow(h) < INS_STILL;
		if (s == 0)
		{
			if (still && InspectPose(pmo, h, 0, INS_TWIST))
			{
				insTics[h] = 1;
				SetInspect(h, 1);
			}
			else { insTics[h] = 0; SetInspect(h, 0); }
			return;
		}
		bool keep = InspectPose(pmo, h, INS_SLACK, INS_UNTWIST);
		if (!keep || (s == 1 && !still)) { insTics[h] = 0; SetInspect(h, 0); return; }
		insTics[h]++;
		if (s == 1 && insTics[h] >= INS_HOLD) SetInspect(h, 2);
	}

	// the "inspect" answer: 0 not, 1 entering, 2 held
	int Inspect(int pn, int h)     { if (!Asked(pn) || h < 0 || h > 1) return 0; return insState[h]; }
	int InspectTics(int pn, int h) { if (!Asked(pn) || h < 0 || h > 1) return 0; return insTics[h]; }
@END@

@IF LOOK@
	// ---- THE WRIST CHECK: "LOOK AT IT, IT SHOWS" (2026-11-27) ---------------------------------------------------
	// Owner 2026-11-27: "both watch cards and the pulse start fight card are WILDILY unreliable in when and how they
	// showup, and it makes me LIVID." "i want them to be fuckin reliable." Asked how the wrist cards should show, he
	// chose "Look at it, it shows": no box, no stillness, no hold. So the box in front of the eyes, the pitch limit, the
	// twist of the roll number alone, the stillness test, the hold time, the slack and every ease on them are gone.
	// ONE RULE for both checks. A side of a wrist is checked while
	//   (a) FACE: that side's face is turned toward your eyes: the angle between the face's normal and the line from the
	//       wrist to your eyes (0 square on, 90 edge on, over 90 turned away) is under the limit. The normal comes from
	//       the hand's whole orientation, angle, pitch and roll together; where the hand is does not enter.
	//   (b) GAZE: you are looking toward that wrist: the angle between where your head points and the line from your
	//       eyes to the wrist is under the limit.
	// The back of the wrist is the watch check ("inspect"), the inside is the pulse check ("pulse"). Each limit has a
	// looser value to KEEP a check than to START one, so it does not flicker at the edge.
	//
	// THE ANGLES, AND WHY (the lesson of Gun Cards' note of 2026-11-12 14:11, card.zs: "a real check tilts the wrist only
	// 45-80 degrees, which measures under FACE_MIN", 60 degrees off square, "so the test hid every checked card"):
	//   the back of the wrist   starts under FACE_BACK_ON 80, kept under FACE_BACK_KEEP 88. With the forearm across the
	//       chest 30 cm under the eyes, a wrist tilted 60 degrees has its back 61-82 degrees off square to the eyes and
	//       one tilted 80 degrees 42-63 (worked out for this rule, tools/gestcopy): 60 hid them, 80 takes them, and
	//       past 88 the card is edge on (a line of dashes) anyway. A gun held out to aim has the back of that hand 86-126
	//       degrees off square: turned away, so aiming does not start it.
	//   the inside of the wrist starts under FACE_IN_ON 60, kept under FACE_IN_KEEP 75. Turning the palm up to the face
	//       is the forearm's easy way round: a pulse check measures 5-50 degrees off square. It is NOT 80 like the back
	//       because the inside of a hand held out to aim already half faces you (54-90 degrees off square, most often
	//       65-85): at 80 an off-hand gun aimed while you look down it would be a pulse check.
	//   the gaze                starts under GAZE_ON 50, kept under GAZE_KEEP 65. The headset cannot see where the eyes
	//       point, only the head; 50 degrees is about the edge of the headset's picture, so a wrist you can see with a
	//       glance of the eyes alone counts, and one at your hip or your side does not.
	// The left hand is the right hand's mirror image: the back of the right hand is the controller's right side, the
	// back of the left hand its left side. (Gun Cards' FaceDot and RSQ Boss's InnerDot had the left hand's sideways
	// part with the wrong sign until this day; they agreed with this only at a full 90 degree turn.)
	// Code only: not compiled, not run.
	const SIDE_IN = 1;            // the inside of the wrist (the pulse side)
	const SIDE_BACK = 2;          // the back of the wrist (the watch side)
	const FACE_BACK_ON = 80.0;
	const FACE_BACK_KEEP = 88.0;
	const FACE_IN_ON = 60.0;
	const FACE_IN_KEEP = 75.0;
	const GAZE_ON = 50.0;
	const GAZE_KEEP = 65.0;

	// the raw hand (0 main, 1 off): each hand its own controller
	static Vector3 RawPos(PlayerPawn pmo, int h) { return h == 0 ? pmo.AttackPos : pmo.OffhandPos; }
	static bool RawGood(PlayerPawn pmo, int h)
	{
		if (!pmo || !pmo.player || !pmo.OverrideAttackPosDir) return false;
		if (pmo.AttackPos == pmo.OffhandPos) return false;   // the engine's collapsed pose (a menu just closed)
		Vector3 hp = RawPos(pmo, h);
		if (hp.x == 0 && hp.y == 0 && hp.z == 0) return false;
		Vector3 d = hp - pmo.Pos;
		if (d.xy.Length() > @P@_GPose.ARM_MAX) return false;
		if (d.z < -@P@_GPose.ARM_MAX || d.z > pmo.Height + @P@_GPose.ARM_MAX) return false;
		return true;
	}
	// from the eyes to that wrist, in true proportions (the map is squashed by pixelstretch up and down); the frame's
	// hand carried to where the body is this tic (@HS@), so a tic with no frame does not swing the line
	static Vector3 ToWrist(PlayerPawn pmo, int h)
	{
		Vector3 to = @HS@.Fix(pmo, RawPos(pmo, h), h) - @HS@.Body(pmo);
		to.z *= @P@_GPose.Stretch();
		return to;
	}
	// FACE: degrees between that side's face and the line from the wrist to your eyes (0 square on, 90 edge on)
	static double FaceOff(PlayerPawn pmo, int h, int side)
	{
		if (!RawGood(pmo, h)) return 180;
		double y = (h == 0 ? pmo.AttackAngle : pmo.OffhandAngle) + 90;   // the engine stores the hand's yaw minus 90
		double p = h == 0 ? pmo.AttackPitch : pmo.OffhandPitch;          // up is positive
		double r = Actor.Normalize180(h == 0 ? pmo.AttackRoll : pmo.OffhandRoll);   // + = the controller's top to its right
		Vector3 f = (cos(p) * cos(y), cos(p) * sin(y), sin(p));          // where the hand points
		Vector3 r0 = (sin(y), -cos(y), 0);                               // its right side before the roll
		Vector3 u0 = r0 cross f;                                         // its top before the roll
		Vector3 n = r0 * cos(r) - u0 * sin(r);                           // the controller's right side: the back of a right hand
		if (@P@_GPose.IsLeft(h)) n = -n;                                 // the back of a left hand is its left side
		if (side == SIDE_IN) n = -n;
		Vector3 to = -ToWrist(pmo, h);
		double d = to.Length();
		if (d < 0.01) return 180;
		return acos(clamp((n dot to) / d, -1.0, 1.0));
	}
	// GAZE: degrees between where your head points and the line from your eyes to that wrist
	static double GazeOff(PlayerPawn pmo, int h)
	{
		if (!RawGood(pmo, h)) return 180;
		Vector3 to = ToWrist(pmo, h);
		double d = to.Length();
		if (d < 0.01) return 180;
		Vector3 look = (cos(pmo.Angle) * cos(pmo.Pitch), sin(pmo.Angle) * cos(pmo.Pitch), -sin(pmo.Pitch));
		return acos(clamp((to / d) dot look, -1.0, 1.0));
	}
	static double FaceMax(int side, bool held)
	{
		if (side == SIDE_IN) return held ? FACE_IN_KEEP : FACE_IN_ON;
		return held ? FACE_BACK_KEEP : FACE_BACK_ON;
	}
	// THE RULE: that side of that wrist is checked (held: it was checked last tic, so the looser angles keep it)
	static bool Checked(PlayerPawn pmo, int h, int side, bool held)
	{
		if (!RawGood(pmo, h)) return false;
		return FaceOff(pmo, h, side) < FaceMax(side, held) && GazeOff(pmo, h) < (held ? GAZE_KEEP : GAZE_ON);
	}
	// the watch is the back of the wrist, the pulse check the inside
	static bool WatchRule(PlayerPawn pmo, int h, bool held) { return Checked(pmo, h, SIDE_BACK, held); }
	static bool PulseRule(PlayerPawn pmo, int h, bool held) { return Checked(pmo, h, SIDE_IN, held); }

	void Look1(PlayerPawn pmo, int h)
	{
		int was = insState[h];
		int s = WatchRule(pmo, h, was == 2) ? 2 : 0;
		insTics[h] = s == 2 ? insTics[h] + 1 : 0;
		insState[h] = s;
		if (s != was && Dbg()) Console.Printf("@P@ watch check: %s hand %d -> %d, %s (t%d)", h == 0 ? "main" : "off", was, s, Why(pmo, h, false), level.maptime);
		was = pulState[h];
		s = PulseRule(pmo, h, was == 2) ? 2 : 0;
		pulState[h] = s;
		if (s != was && Dbg()) Console.Printf("@P@ pulse check: %s hand %d -> %d, %s (t%d)", h == 0 ? "main" : "off", was, s, Why(pmo, h, true), level.maptime);
	}

	// WHY A CHECK IS NOT MET ("pose.why"): which of the two tests fails, with its numbers, or "met"; then both numbers
	// and the limits in use (the looser ones while it is checked). Read only.
	String Why(PlayerPawn pmo, int h, bool pulse)
	{
		if (h < 0 || h > 1) return "";
		if (!RawGood(pmo, h)) return "no hand pose";
		int side = pulse ? SIDE_IN : SIDE_BACK;
		bool held = (pulse ? pulState[h] : insState[h]) == 2;
		double fo = FaceOff(pmo, h, side);
		double go = GazeOff(pmo, h);
		double fm = FaceMax(side, held), gm = held ? GAZE_KEEP : GAZE_ON;
		String sn = side == SIDE_IN ? "the inside of the wrist" : "the back of the wrist";
		String why = "met";
		if (fo >= fm && go >= gm) why = String.Format("%s is not turned to your eyes (face %.0f >= %.0f) and you are not looking at it (gaze %.0f >= %.0f)", sn, fo, fm, go, gm);
		else if (fo >= fm) why = String.Format("%s is not turned to your eyes (face %.0f >= %.0f)", sn, fo, fm);
		else if (go >= gm) why = String.Format("you are not looking at it (gaze %.0f >= %.0f)", go, gm);
		return String.Format("%s; %s face %.0f of %.0f, gaze %.0f of %.0f degrees%s", why, sn, fo, fm, go, gm, held ? " (checked: the looser limits)" : "");
	}

	// the answers: "inspect" the watch check, "pulse" the pulse check: 0 not, 2 checked (never 1: there is no hold)
	int Inspect(int pn, int h)     { if (!Asked(pn) || h < 0 || h > 1) return 0; return insState[h]; }
	int InspectTics(int pn, int h) { if (!Asked(pn) || h < 0 || h > 1) return 0; return insTics[h]; }
	int Pulse(int pn, int h)       { if (!Asked(pn) || h < 0 || h > 1) return 0; return pulState[h]; }
@END@
@IF PAIR@
	// ---- QUIET: in an RSQ Grapple move or with RSQ Wheel open, no two-hand events -------------
	// RSQ Grapple 2.0 has no rope and answers only "g2." names (its service.zs): "g2.mode" above 0 is a move under way
	// (the fly-to, the spike, the snap onto a ledge) and "g2.air" 1 an air kick-chain, whose both-hands-down swing is
	// the Grapple's air spike (2026-12-07; "climbing", "swinging" and "reeling" answered -1 since the rework).
	static Service FindSvc(String n) { let it = ServiceIterator.Find(n); return it.Next(); }
	bool Quiet(PlayerPawn pmo)
	{
		if (gametic >= svcLook)
		{
			if (!svcGrapple) svcGrapple = FindSvc("RSQGR_Service");
			if (!svcWheel) svcWheel = FindSvc("wr_RigService");
			svcLook = gametic + TICRATE;
		}
		// THE GROUND POUND WORKS OFF A KICK (owner 2026-12-15 16:52: "why do you refuse to make ground pound work off of a
		// kick"). Until now every two-hand gesture was silenced the whole time you were in the air after a Grapple
		// kick-off ("g2.air"), and for RING tics after: a pound in the air after a kick could never be read. Now the
		// Grapple silences them only while its hook is working (the claw out, the fly-to, the ledge snap: "g2.mode"),
		// with no tics after; the moment the kick lands you off the monster, both fists down is a Ground Pound.
		bool hook = svcGrapple && svcGrapple.GetInt("g2.mode", "", 0, 0, pmo) > 0;
		bool wheel = svcWheel && svcWheel.GetInt("IsOpen", "", 0, 0, pmo) == 1;
		if (wheel) quietTill = gametic + RING;
		return hook || gametic < quietTill;
	}

	// ---- BOTH HANDS ---------------------------------------------------------------------------------------------------
	// the old reader's two-hand numbers: the window both hands must land in, how old a peak may be, how soon the same
	// gesture may come again (ms); speeds in m/s and the share of a move that must go the named way; heights and reaches
	// in metres from the eyes; the pitch a palm or a thrust must point up (degrees); how long palms are held out (ms)
	const TWO_WINDOW_MS = 120.0;
	const TWO_AGE_MS = 180.0;
	const TWO_REPEAT_MS = 500.0;
	const TWO_DOWN_MPS = 2.0;
	const TWO_DOWN_FRAC = 0.5;
	const TWO_HIP_M = 0.60;
	const TWO_APART_MPS = 2.0;
	const TWO_CHEST_M = 0.40;
	const TWO_CHEST_R = 0.50;
	const TWO_FRONT_M = 0.25;
	const TWO_THRUST_MPS = 2.0;      // (2.5 until 2026-12-14, owner 15:53: "why is clear out SO hard to pull off"; Ground Pound's)
	const TWO_THRUST_FRAC = 0.6;
	const TWO_THRUST_PITCH = 20.0;
	const TWO_PALMS_PITCH = 40.0;
	const TWO_PALMS_GAP = 0.25;
	const TWO_THRUST_GAP = 0.15;     // the thrust's own: hands this far apart sideways (it was the palms' 0.25)
	const TWO_THRUST_WINDOW_MS = 200.0;   // the thrust's own window for the two hands (it was the pairs' 120)
	const TWO_HOLD_MS = 400.0;
	const STILL_MPS = 0.3;
	static clearscope bool IsBraced(PlayerInfo p) { return p && (p.WeaponState & WF_TWOHANDSTABILIZED) != 0; }
	double PeakTimeMs(int h, double maxAgeMs)
	{
		double age = PeakAgeMs(h);
		if (age < 0) return NEVER;
		if (maxAgeMs > 0 && age > maxAgeMs) return NEVER;
		return NowMs() - age;
	}
	bool PalmOut(PlayerPawn pmo, int h, double frontM, double hipM, double stillMps)
	{
		if (!live[h] || ringN[h] <= 0) return false;
		if (pmo.player.cmd.buttons & (BT_ATTACK | BT_ALTATTACK)) return false;
		if (PeakVel(h).Length() >= stillMps) return false;
		if (Actor.Normalize180(@P@_GPose.Pitch(pmo, h)) < TWO_PALMS_PITCH) return false;
		Vector3 b = @P@_GPose.Body(pmo, h);
		return b.x >= frontM && b.z >= -hipM;
	}

	void TwoHand(PlayerPawn pmo, bool quiet)
	{
		if (quiet || !live[0] || !live[1]) { for (int h = 0; h < 2; h++) { downAt[h] = NEVER; apartAt[h] = NEVER; palmsAt[h] = NEVER; thrustAt[h] = NEVER; } palmsHeldFor = 0; palmsSaid = false; return; }
		double now = NowMs();
		double windowMs = TWO_WINDOW_MS, ageMs = TWO_AGE_MS, repeatMs = TWO_REPEAT_MS;
		double hipM = TWO_HIP_M, chestM = TWO_CHEST_M, chestR = TWO_CHEST_R, frontM = TWO_FRONT_M;
		bool doThrust = !IsBraced(pmo.player);
		double fc = cos(pmo.Angle), fs = sin(pmo.Angle);

		for (int h = 0; h < 2; h++)
		{
			double peakAt = PeakTimeMs(h, ageMs);
			Vector3 vel = PeakVel(h);
			Vector3 rel = @P@_GPose.FromEyes(pmo, h);
			double speed = vel.Length();

			double downMove = -vel.z;
			bool downish = speed > 0.0001 && downMove / speed >= TWO_DOWN_FRAC;
			if (peakAt > NEVER && peakAt > saidAt[PAIR_DOWN] + SAME_PEAK && downMove >= TWO_DOWN_MPS && downish && rel.z <= -hipM)
			{
				downAt[h] = peakAt;
				downMps[h] = downMove;
			}

			Vector3 fromChest = (rel.x, rel.y, rel.z + chestM);
			double chestDist = fromChest.Length();
			if (peakAt > NEVER && peakAt > saidAt[PAIR_APART] + SAME_PEAK && chestDist > 0.0001 && chestDist <= chestR)
			{
				if ((vel dot fromChest.Unit()) >= TWO_APART_MPS * 0.5) apartAt[h] = peakAt;
			}

			if (PalmOut(pmo, h, frontM, hipM, STILL_MPS)) { if (palmsAt[h] <= NEVER) palmsAt[h] = now; }
			else palmsAt[h] = NEVER;

			double fwd = vel.x * fc + vel.y * fs;
			if (doThrust && peakAt > NEVER && peakAt > saidAt[PAIR_THRUST] + SAME_PEAK && fwd >= TWO_THRUST_MPS && speed > 0.0001
				&& fwd / speed >= TWO_THRUST_FRAC && rel.z >= -hipM)   // (no tilt test since 2026-12-14: a fist thrown straight counts; TWO_THRUST_PITCH unread)
			{
				thrustAt[h] = peakAt;
				thrustMps[h] = fwd;
			}
		}

		double capMs = ageMs > 0 ? ageMs : RING * 1000.0 / TICRATE;
		double liveMs = capMs + windowMs;

		if (Together(downAt[0], downAt[1], windowMs, now, liveMs))
		{
			if (Announce(PAIR_DOWN, min(downMps[0], downMps[1]), now, repeatMs)) { downAt[0] = NEVER; downAt[1] = NEVER; }
		}
		if (Together(apartAt[0], apartAt[1], windowMs, now, liveMs))
		{
			Vector3 sep = @P@_GPose.FromEyes(pmo, 0) - @P@_GPose.FromEyes(pmo, 1);
			double rate = 0;
			if (sep.Length() > 0.0001) { Vector3 closing = PeakVel(0) - PeakVel(1); rate = closing dot sep.Unit(); }
			if (rate >= TWO_APART_MPS && Announce(PAIR_APART, rate, now, repeatMs)) { apartAt[0] = NEVER; apartAt[1] = NEVER; }
		}

		Vector3 b0 = @P@_GPose.Body(pmo, 0), b1 = @P@_GPose.Body(pmo, 1);
		bool apartEnough = abs(b0.y - b1.y) >= TWO_PALMS_GAP;
		bool thrustApart = abs(b0.y - b1.y) >= TWO_THRUST_GAP;
		if (doThrust && thrustApart && Together(thrustAt[0], thrustAt[1], TWO_THRUST_WINDOW_MS, now, capMs + TWO_THRUST_WINDOW_MS))
		{
			if (Announce(PAIR_THRUST, min(thrustMps[0], thrustMps[1]), now, repeatMs)) { thrustAt[0] = NEVER; thrustAt[1] = NEVER; }
		}
		if (palmsAt[0] > NEVER && palmsAt[1] > NEVER && apartEnough)
		{
			palmsHeldFor = (now - max(palmsAt[0], palmsAt[1])) / 1000.0;
			if (!palmsSaid && palmsHeldFor * 1000.0 >= TWO_HOLD_MS && Announce(PAIR_PALMS, palmsHeldFor, now, 0)) palmsSaid = true;
		}
		else { palmsHeldFor = 0; palmsSaid = false; }
	}

	bool Together(double a, double b, double windowMs, double now, double liveMs)
	{
		if (a <= NEVER || b <= NEVER) return false;
		if (now - a > liveMs || now - b > liveMs) return false;
		return abs(a - b) <= windowMs;
	}

	bool Announce(int which, double mag, double now, double repeatMs)
	{
		if (which < 0 || which >= PAIR_KINDS) return false;
		if (repeatMs > 0 && now - saidAt[which] < repeatMs) return false;
		EventHandler.SendNetworkEvent("@p@_pair", which, int(round(mag * 100)), 0);
		saidAt[which] = now;
		if (Dbg())
		{
			static const String pairName[] = { "both hands down", "both hands apart", "both palms out", "both palms thrust" };
			Console.Printf("@P@ pair: %s, %.2f (t%d)", pairName[which], mag, level.maptime);
		}
		return true;
	}

	// "pair.ago": ms since that two-hand gesture fired, -1 never; asking keeps the two-hand events read a second
	double PairAgoMs(int pn, int k) { pairAsk = gametic; if (!Asked(pn) || k < 0 || k >= PAIR_KINDS || saidAt[k] <= NEVER) return -1; return NowMs() - saidAt[k]; }
@END@
}

// @P@_GCopyService -- ask by name (no compile dependency); objectArg the asking PlayerPawn (anyone but the console player
// gets 0). -1 unknown.
//   "reader"     1: this reader is here
@IF INSPECT@
//   "inspect"    0 not, 1 entering, 2 held, intArg the hand (0 main, 1 off)     "inspect.tics"  tics since the pose was met
//   "inspect.any" the higher of the two hands
@END@
@IF LOOK@
//   "inspect"    the watch check: 0 not, 2 checked, intArg the hand (0 main, 1 off)   "inspect.tics"  tics it has been met
//   "inspect.any" the higher of the two hands
//   "pulse"      the pulse check: 0 not, 2 checked
//   "pose.why"   (GetString) stringArg "watch" or "pulse", intArg the hand, objectArg the console player's pawn: why that
//                check is not met (which of the two tests fails, with its numbers), or "met"
@END@
@IF PAIR@
//   "pair.reader" 1: this mod reads both hands itself (both hands down / apart / palms / palms thrust)
//   "pair.ago"   ms since that two-hand gesture (intArg the kind) fired, -1 never; asking keeps the reader awake
@END@
class @P@_GCopyService : Service
{
	static int Pn(Object o) { let pmo = PlayerPawn(o); return (pmo && pmo.player) ? pmo.PlayerNumber() : consoleplayer; }

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "reader") return 1;
@IF PAIR@
		if (request ~== "pair.reader") return 1;
@END@
		let h = @P@_GCopy.Get();
		if (!h) return -1;
		int pn = Pn(objectArg);
@IF LOOK@
		if (request ~== "inspect")      return h.Inspect(pn, intArg);
		if (request ~== "pulse")        return h.Pulse(pn, intArg);
		if (request ~== "inspect.tics") return h.InspectTics(pn, intArg);
		if (request ~== "inspect.any")  return max(h.Inspect(pn, 0), h.Inspect(pn, 1));
@END@
@IF INSPECT@
		if (request ~== "inspect")      return h.Inspect(pn, intArg);
		if (request ~== "inspect.tics") return h.InspectTics(pn, intArg);
		if (request ~== "inspect.any")  return max(h.Inspect(pn, 0), h.Inspect(pn, 1));
@END@
@IF PAIR@
		if (request ~== "pair.ago")     return int(h.PairAgoMs(pn, intArg));
@END@
		return -1;
	}
@IF LOOK@

	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (!(request ~== "pose.why")) return "";
		let h = @P@_GCopy.Get();
		let pmo = PlayerPawn(objectArg);
		if (!h || !pmo || !pmo.player || pmo.PlayerNumber() != consoleplayer) return "";
		return h.Why(pmo, intArg, stringArg ~== "pulse");
	}
@END@
}

// THE SNAP-TURN GUARD (2026-12-14; owner: "snap turn still fires attacks when snap-turning rapidly"). The SAME code as RSQ
// Melee's RSQML_TurnGuard (Melee/zscript/rsqml/core.zs, whose header says why the 12-12 counting rule failed and how this
// one reads), BD22 VR's RSVR_TurnGuard and ONE STANDARD THROW's <P>_ThrowTurnGuard (tools/core/throw_template.zs), under
// this copy's own name (@P@_GTurnGuard: every copy must load beside every other). Change one, change them all. Offline
// replay: /tmp/snaprun/sim.py (the gesture reader through rapid snap runs).
class @P@_GTurnGuard play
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
