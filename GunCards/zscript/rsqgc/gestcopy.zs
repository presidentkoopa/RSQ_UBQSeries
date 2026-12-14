// RSQGC_GCopy -- RSQ Gun Cards's OWN gesture reader (tools/gestcopy/gestcopy_template.zs, written by tools/gestcopy/gen_gestcopy.py;
// GENERATED, do not edit here). Owner 2026-11-04 19:45: "I worry that anyone who uses Gun Cards won't have the standout
// feature of the watch check card because they didn't have Gestures." So each mod whose standout rides on a gesture
// carries the detector itself. (It began as a copy of RSQ Gestures' reader, later RSQ Accessibility's; Accessibility was
// removed 2026-11-27, owner: "remove the whole mod", so this copy is the only reader and asks no other mod.)
//
// WHAT IT IS. The reader's pose rules and numbers, each number the default the old reader's settings gave (those
// settings are gone with Accessibility), the left hand mirrored the same way.
//   LOOK     the wrist checks by the rule of 2026-11-27 (owner: "Look at it, it shows"; "i want them to be fuckin
//            reliable"): the watch check ("inspect", the back of the wrist) and the pulse check ("pulse", the inside of
//            the wrist). A side of a wrist is checked while its face is turned toward your eyes AND you are looking toward
//            that wrist. No box, no pitch limit, no stillness, no hold: the answer is 0 or 2. See THE WRIST CHECK below.
//            It reads the raw hand pose and does not carry INSPECT's box reader. It has no tick in the hand and names
//            nothing on screen.
// Nothing is measured unless someone asked in the last IDLE tics.
// NETPLAY: the pose is the console player's local hardware; the answers are about the console player.
//
// THE HANDS: RSQGC_HandSync.Fix (tools/handsync), the frame's hand carried to the body this tic.
// Rig only, not headset-confirmed.

// where a hand is and how it is turned, in the player's own frame, in metres; every hand its own controller
class RSQGC_GPose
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
class RSQGC_GCopy : StaticEventHandler
{
	const IDLE = 35;
	const RING = 9;
	const SNAP = 8.0;
	// (STILL_M / TURN_WAIT went 2026-12-14: a late turn's arrival is RSQGC_GTurnGuard's, the end of this file)
	const NEVER = -1000000.0;
	const SAME_PEAK = 30.0;

	int lastAsk, lastRun;
	double prevAngle;
	bool live[2];
	Vector3 prevRel[2];
	double rvx[18], rvy[18], rvz[18];
	int ringAt[2], ringN[2];
	// 2026-12-14: the yaw steps of the last second, and the turn that explains a hand's move, if any (A SNAP TURN IS NO
	// GESTURE, Update; RSQGC_GTurnGuard below); prevBody: each hand against the body at the last tic (map units). The guard
	// replaced the 12-12 per-hand debt (turnStale, turnRel, turnTo, turnOwed).
	RSQGC_GTurnGuard turnG;
	Vector3 prevBody[2];
	// per hand: the watch check and the pulse check, 0 not or 2 checked; tics the watch check has been met
	int insState[2], insTics[2], pulState[2];

	static RSQGC_GCopy Get() { return RSQGC_GCopy(StaticEventHandler.Find("RSQGC_GCopy")); }
	static clearscope int Opt(String n, int d) { let c = CVar.FindCVar(n); return c ? c.GetInt() : d; }
	static double NowMs() { return gametic * 1000.0 / TICRATE; }
	static bool Dbg() { return Opt("rsqgc_debug_log", 0) >= 1; }

	override void OnRegister() { ResetAll(); lastAsk = -1000; lastRun = -1; }
	override void WorldLoaded(WorldEvent e) { ResetAll(); lastAsk = -1000; lastRun = -1; }

	void ResetAll()
	{
		if (turnG) turnG.Clear();	// 2026-12-14: no yaw read while idle, so no step kept from before
		for (int h = 0; h < 2; h++)
		{
			live[h] = false; ringN[h] = 0; ringAt[h] = 0;
			insState[h] = 0; insTics[h] = 0; pulState[h] = 0;
		}
	}

	PlayerPawn Me()
	{
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !playeringame[consoleplayer]) return null;
		let p = players[consoleplayer];
		if (!p || !p.mo || p.mo.health <= 0) return null;
		return p.mo;
	}

	bool Running() { return gametic - lastAsk <= IDLE; }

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
		// snaps broke the count. Now no count: RSQGC_GTurnGuard keeps the yaw steps of the last second and answers the turn,
		// if any, that explains a hand's move round the body; the velocity is what is left (shove.zs's way). A still hand
		// reads ~0 however many snaps, however late, in whatever order; a real gesture in or right after a run reads as
		// before. The snap tic's own wipe stays.
		if (!turnG) turnG = new('RSQGC_GTurnGuard');
		turnG.Note(pmo.Angle);
		bool snapNow = abs(Actor.DeltaAngle(prevAngle, pmo.Angle)) >= SNAP;
		if (snapNow) { live[0] = false; live[1] = false; ringN[0] = 0; ringN[1] = 0; }
		prevAngle = pmo.Angle;

		// the wrist checks first, from the raw hand pose (no swap: a hand is its own controller)
		for (int h = 0; h < 2; h++) Look1(pmo, h);
		for (int h = 0; h < 2; h++)
		{
			if (!RSQGC_GPose.PoseGood(pmo, h))
			{
				live[h] = false; ringN[h] = 0;
				continue;
			}
			Vector3 hp = RSQGC_HandSync.Fix(pmo, RSQGC_GPose.HandPos(pmo, h), h);
			Vector3 rel = RSQGC_GPose.Metric(hp - RSQGC_GPose.EyePos(pmo));
			// the turn is found against the body (the axis the hands turn round, map units), not the eye: the eye carries the
			// headset's own height and place, which move on their own every tic
			Vector3 bodyNow = hp - RSQGC_HandSync.Body(pmo);
			if (live[h])
			{
				Vector3 step = rel - prevRel[h];
				double ta = turnG.Fit(prevBody[h], bodyNow);
				if (ta != 0)
				{
					Vector3 turned = RSQGC_GTurnGuard.TurnBy(prevBody[h], ta) - prevBody[h];	// the turn's own move (flat: no z)
					Vector3 left = step - RSQGC_GPose.Metric((turned.x, turned.y, 0));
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
		}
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
	// Code only: not compiled, not run, not headset-confirmed.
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
		if (d.xy.Length() > RSQGC_GPose.ARM_MAX) return false;
		if (d.z < -RSQGC_GPose.ARM_MAX || d.z > pmo.Height + RSQGC_GPose.ARM_MAX) return false;
		return true;
	}
	// from the eyes to that wrist, in true proportions (the map is squashed by pixelstretch up and down); the frame's
	// hand carried to where the body is this tic (RSQGC_HandSync), so a tic with no frame does not swing the line
	static Vector3 ToWrist(PlayerPawn pmo, int h)
	{
		Vector3 to = RSQGC_HandSync.Fix(pmo, RawPos(pmo, h), h) - RSQGC_HandSync.Body(pmo);
		to.z *= RSQGC_GPose.Stretch();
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
		if (RSQGC_GPose.IsLeft(h)) n = -n;                                 // the back of a left hand is its left side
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
		if (s != was && Dbg()) Console.Printf("RSQGC watch check: %s hand %d -> %d, %s (t%d)", h == 0 ? "main" : "off", was, s, Why(pmo, h, false), level.maptime);
		was = pulState[h];
		s = PulseRule(pmo, h, was == 2) ? 2 : 0;
		pulState[h] = s;
		if (s != was && Dbg()) Console.Printf("RSQGC pulse check: %s hand %d -> %d, %s (t%d)", h == 0 ? "main" : "off", was, s, Why(pmo, h, true), level.maptime);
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
}

// RSQGC_GCopyService -- ask by name (no compile dependency); objectArg the asking PlayerPawn (anyone but the console player
// gets 0). -1 unknown.
//   "reader"     1: this reader is here
//   "inspect"    the watch check: 0 not, 2 checked, intArg the hand (0 main, 1 off)   "inspect.tics"  tics it has been met
//   "inspect.any" the higher of the two hands
//   "pulse"      the pulse check: 0 not, 2 checked
//   "pose.why"   (GetString) stringArg "watch" or "pulse", intArg the hand, objectArg the console player's pawn: why that
//                check is not met (which of the two tests fails, with its numbers), or "met"
class RSQGC_GCopyService : Service
{
	static int Pn(Object o) { let pmo = PlayerPawn(o); return (pmo && pmo.player) ? pmo.PlayerNumber() : consoleplayer; }

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "reader") return 1;
		let h = RSQGC_GCopy.Get();
		if (!h) return -1;
		int pn = Pn(objectArg);
		if (request ~== "inspect")      return h.Inspect(pn, intArg);
		if (request ~== "pulse")        return h.Pulse(pn, intArg);
		if (request ~== "inspect.tics") return h.InspectTics(pn, intArg);
		if (request ~== "inspect.any")  return max(h.Inspect(pn, 0), h.Inspect(pn, 1));
		return -1;
	}

	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (!(request ~== "pose.why")) return "";
		let h = RSQGC_GCopy.Get();
		let pmo = PlayerPawn(objectArg);
		if (!h || !pmo || !pmo.player || pmo.PlayerNumber() != consoleplayer) return "";
		return h.Why(pmo, intArg, stringArg ~== "pulse");
	}
}

// THE SNAP-TURN GUARD (2026-12-14; owner: "snap turn still fires attacks when snap-turning rapidly"). The SAME code as RSQ
// Melee's RSQML_TurnGuard (Melee/zscript/rsqml/core.zs, whose header says why the 12-12 counting rule failed and how this
// one reads), BD22 VR's RSVR_TurnGuard and ONE STANDARD THROW's <P>_ThrowTurnGuard (tools/core/throw_template.zs), under
// this copy's own name (RSQGC_GTurnGuard: every copy must load beside every other). Change one, change them all. Offline
// replay: /tmp/snaprun/sim.py (the gesture reader through rapid snap runs).
class RSQGC_GTurnGuard play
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
