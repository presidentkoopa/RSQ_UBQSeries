// RSQDGT_Throw -- ONE STANDARD THROW, the series' single source for everything thrown (owner approved 2026-12-07, before the
// release). tools/core/stamp.py writes this WHOLE file into every throwing mod under the mod's prefix (as it writes the
// hand sync); do not edit a copy. Every mod still loads and plays alone: nothing here asks for another pk3.
//
// ONE MEASUREMENT (RSQDGT_ThrowSampler, RSQDGT_Throw.Read):
//   * Every tic each hand is recorded against the body -- ahead, to the left, up, the vertical squash taken out -- with the
//     tic it was seen on. The engine writes a hand only when it draws a frame, so a hand field that did not change since the
//     last tic is a LATE (repeated) pose: it is skipped, never counted as a still hand.
//   * THE RELEASE VELOCITY (2026-12-14 evening, owner: "throwing grenades sucks ... do you not know what throwing a
//     baseball is?"): the hand's velocity AT the release, as a ball leaves a real hand. A let-go is read FOLLOW (1) tic
//     after it (RSQDGT_ThrowRelease), so the stretch round the release itself is seen: the fastest throwing 2-tic stretch
//     (BURST; up to BURST_MAX over a late pose) among those ending in the last LOOK_TICS (4) tics (Release / Scan), so a
//     let-go a tic or two after the peak still reads the swing. Speed = the distance between two real samples divided by
//     the REAL tics between them; a stretch that starts on a pose after a gap counts no faster than its neighbours allow
//     (Scan): a late pose cannot stretch it. Its direction is that stretch's own, in full 3D.
//     Why (tools/throwrig/ballsim.py, the offline replay): the 4-tic average that stood from the afternoon ended a tic
//     BEFORE the release and reached back into the stroke's speeding up and its turn over the top, so a 10 m/s fastball
//     read about 4.5 m/s, pointing 20-30 degrees high; GAIN 3 then threw it twice as far as a real ball, and a gentle lob
//     or a flick read under MIN_MPS and cooked.
//   * A THROW GOES AWAY FROM YOU: overhand (leaving forward-and-DOWN, as a fastball does), underhand (forward-UP, however
//     steep a lob), sidearm, a frisbee across the body. A stretch counts when ahead is at least FWD_MIN (0.26: within 75
//     degrees of straight ahead, in any way) of its whole speed (Throwing); only a pull back toward you, or a lift or drop
//     with almost nothing forward in it, reads 0 and the thing stays in the hand (a grenade cooks; one already cooking
//     drops from the hand). No any-direction fallback (it threw a lifted hand's thing upward).
//   * Released on a tic whose pose is late: the reading waits at most LATE_WAIT (1) tic more for the pose (RSQDGT_ThrowRelease).
//   * A SNAP TURN IS NOT A THROW (owner 2026-12-08: "the shieldsaw flies out during snap turn"). The hand is measured
//     against the body's yaw of the tic it is read on, while its pose can come from a frame before the turn: a 45 degree
//     snap swung a hand half a metre out about 0.38 m in one tic, under JUMP_M, read as about 13 m/s, and threw. A body
//     yaw change of SNAP_DEG (10) or more in one tic now wipes both hands' samples and reads nothing for SNAP_HOLD (2)
//     tics; smooth turning (a few degrees a tic) is untouched.
//     2026-12-12 (owner: "everything should have this fix", RSQ Melee's rule, rig: /home/claude/proof/snapfire): a FIXED
//     hold is not enough. The engine writes the hands only when it draws, and at a low frame rate the pre-turn pose can
//     stand for 5 tics or more after the snap (rig, 0.24 frames a tic): the hold ran out first. So: a hand that did not
//     move on the snap tic (no frame wrote it, or it stepped under STILL_UNITS against the body) is still waiting for the
//     frame that turns it, and the first tic it moves after the hold, up to TURN_WAIT tics, starts its history again
//     (that sample is the first, so the turn's jump is never a burst; from the frames' offsets, the next sample too). A hand
//     that moved inside the hold is already wiped.
//     2026-12-14 (owner: "snap turn still fires attacks when snap-turning rapidly"; RSQ Melee's RSQML_TurnGuard, the same
//     code): that rule COUNTED -- every step owed one arrival, a tic the hand moved paid one, at most 3 -- and a run of
//     snaps broke the count (a living hand moving on a step's tic paid for a turn not yet drawn; QuestZDoom's one-frame lag
//     turns the hands out and back, two moves for one step; the next snap's step paid the last one's arrival; the cap).
//     Now no count: RSQDGT_ThrowTurnGuard (the end of this file) keeps the body's yaw steps of the last second, and a hand's
//     new sample that a turn by a combination of them explains against its last one turns the hand's whole history with
//     it, so only the arm is left to read. A still hand reads ~0 however many snaps, however late, in whatever order; a
//     real throw in or right after the run is the part no turn explains. The hold above stays.
//   * TRAVEL IS NOT A THROW (owner 2026-12-08: "RSQ Shieldsaw 'throws' whenever we are in mid-travel while grappling").
//     The engine writes the hand from the eye AS DRAWN (gl_openvr.cpp GetHandTransform: r_viewpoint.CenterEyePos), and a
//     frame draws the eye partway between the last two tics by the tic fraction, while the sampler takes the body at the
//     tic (mo.pos, viewz). So a hand held still reads off by up to a tic of the body's travel, by a different share every
//     frame, along the way the body went: nothing standing still, a fake flick in a grapple pull, a dash or a knockback.
//     Each sample keeps the body's travel of the tic it was drawn across; a burst's motion ALONG that travel gets a
//     deadband of TRAVEL_SLACK (0.6) of the larger tic's travel (TRAVEL_SLACK_LATE, 1.0, for a burst from a pose that may be
//     late). Motion across the travel, and every burst while the body stands, read exactly as before.
//   * Direction: the arm's motion (ARM_SHARE 1: where the controller points no longer bends the line; it is used only when
//     the arm reads nothing, Line).
// ONE SPEED RULE (LeaveMps): the hand's speed x GAIN (3) x the weight factor KG_ARM+1 / (KG_ARM + kg) (1 at 1 kg), held
//   under CAP_MPS (30 m/s), plus the player's own run (LaunchVel). Flying weapons may carry their own cap (the saber keeps
//   its fast top speed, SABER_CAP: owner's exception). The Force fling is the Force: no weight factor (kg <= 0).
// THE BALL RULE (BallMps, 2026-12-14 evening): a thing thrown like a ball (the grenades) leaves at the hand's own speed,
//   as a real ball does, scaled only so it lands where a real ball would: a falling thing here falls at FALL_GRAVITY x
//   Doom's gravity (15.1 m/s^2 at 34 units a metre and the 1.2 squash, 1.54 x real), and the same path under g' at speed v'
//   is the real one at v' = v x sqrt(g' / 9.81) (Ballistic: 1.24 x), times BALL_BOOST (1.05: a 2-tic stretch over a
//   curving swing reads a few per cent under the hand's true speed). x the weight factor, at most BALL_CAP (40 m/s), up to
//   BALL_MAX_UP (75 degrees: a lob is a lob). Under LOB_MPS (1.2 m/s) it stays in the hand.
// ONE TOO-SLOW RULE: under MIN_MPS (2.2 m/s) it is not a throw. What can stay in the hand stays (saber, axe, disc, flare,
//   gun); a grenade cooks (under LOB_MPS, the ball rule); a Distance Grab object is set down with only the hand's own
//   motion; paint is kept PAINT_KEEP.
// ONE AIM ASSIST:
//   * painted: it throws when the arm moves MARK_MPS (1 m/s) or more within 60 degrees toward the mark (TowardMark),
//     leaves halfway between the throw's line and the mark (Halfway), and curves in at TURN_DEG (9) a tic (Turn); a falling
//     thing is given an arc onto the mark instead (ArcOnto);
//   * nothing painted: a CONE_DEG (12) cone round the throw's line bends its HEADING only (Cone + Bend);
//   * a ball (Assist, 2026-12-14 evening): a live monster within ASSIST_DEG (6) of the throw's heading whose hit needs
//     the elevation changed by ASSIST_PITCH (5) degrees or less, at the throw's own speed and fall (the arc nearest the
//     throw's), bends both: a gentle pull onto it, never a different throw;
//   * the speed is always the player's; the search is local (the blockmap round the hand, CONE_RANGE), never the whole map.
// PER OBJECT, only where the physics differ: falling things FALL_GRAVITY (0.35 of Doom's), steepest FALL_MAX_UP (40
//   degrees), no added lift; flying weapons no gravity and a least flight speed (DISC_MIN, SABER_MIN map units a tic).
// RSQ ShieldSaw's hold-and-release (2026-12-14) throws from RELEASE_MPS (1.5 m/s): a grip let go is deliberate, so it
//   needs less margin than a trigger's MIN_MPS. Every other trigger keeps MIN_MPS.
// RIG: with the throw rig's probe loaded (tools/throwrig, its cvar tpr_on), Log prints one RSQTHROW line a throw.
class RSQDGT_Throw play
{
	const MIN_MPS = 2.2;		// under this the hand is not throwing
	const GAIN = 3.0;			// the leave speed is the hand's x GAIN x the weight factor
	const KG_ARM = 30.0;		// the weight factor (KG_ARM + 1) / (KG_ARM + kg): 1 at 1 kg, 0.5 at 32 kg
	const CAP_MPS = 30.0;		// the arm's part of a leave speed never passes this
	const WINDOW = 8;			// tics read back for the throw's burst
	const BURST = 2;			// a burst: two samples at least this many tics apart
	const BURST_MAX = 4;		// and at most this many (more late poses than that between them: not one burst)
	const LATE_WAIT = 1;		// a release on a late pose waits this many tics for the pose, at most
	const AHEAD_COS = 0.5;		// (RSQ ShieldSaw's own pose test still reads this: within 60 degrees of ahead across the ground)
	const JUMP_M = 0.5;			// a pose more than this many metres from the last in one tic is a jump (a menu, a teleport)
	const SNAP_DEG = 10.0;		// the body turned this much or more in one tic: a snap turn (or a teleport), not an arm
	const SNAP_HOLD = 2;		// ... and the hands are not read for this many tics after it (the pose catches up)
	// (STILL_UNITS / TURN_WAIT went 2026-12-14: a late turn's arrival is RSQDGT_ThrowTurnGuard's, below)
	const FRAME_TOL = 3.0;		// 2026-12-12: both hands turned round the body by the same angle, within this (degrees) ...
	const FRAME_KEEP = 2.0;		// ... each keeping its distance from the body and its height within this (map units): the frame
	const TRAVEL_SLACK = 0.6;		// share of a tic's body travel a fresh pose can be off along the travel (see TRAVEL below)
	const TRAVEL_SLACK_LATE = 1.0;	// ... and a pose that may be a tic late
	const ARM_SHARE = 1.0;		// the throw's line: this much the arm's motion, the rest where the hand points (0.7 until 2026-12-14)
	const MARK_MPS = 1.0;		// a painted throw: the arm at this speed or more ...
	const MARK_COS = 0.5;		// ... within 60 degrees toward the mark
	const TURN_DEG = 9.0;		// a homing throw turns toward its mark at most this much a tic
	const CONE_DEG = 12.0;		// nothing painted: a monster this close to the throw's line bends its heading
	const CONE_RANGE = 1200.0;	// how far (map units) that cone looks, through the blockmap round the hand
	const PAINT_KEEP = 105;		// a too-slow release keeps the paint this many tics (3 s)
	const FALL_GRAVITY = 0.35;	// falling things: this much of Doom's gravity
	const FALL_MAX_UP = 40.0;	// and they leave no steeper than this (a hard overhand goes out, not into the ceiling)
	const DISC_MIN = 12.0;		// the ShieldSaw disc flies at least this fast (map units a tic)
	const SABER_MIN = 14.0;		// the saber too
	const SABER_CAP = 44.0;		// the saber's own top speed (map units a tic, about 45 m/s): the owner's exception
	const FOLLOW = 1;			// a let-go is read this many tics after it: the stretch round the release itself is seen
	const LOOK_TICS = 4;		// the release velocity: the fastest stretch ending in the last this many tics (Release)
	const FWD_MIN = 0.26;		// a throw: ahead is at least this share of the hand's whole speed (within 75 degrees of ahead)
	const RELEASE_MPS = 1.5;	// RSQ ShieldSaw's grip let-go: slower than this is no throw
	const LOB_MPS = 1.2;		// THE BALL RULE: a ball let go slower than this stays in the hand (a grenade cooks)
	const G_REAL = 9.81;		// a real ball's fall, m/s^2
	const BALL_BOOST = 1.05;	// the 2-tic stretch over a curving swing reads this much under the true release speed
	const BALL_CAP = 40.0;		// a ball never leaves faster than this (m/s)
	const BALL_MAX_UP = 75.0;	// and no steeper than this (degrees): a lob may go high
	const ASSIST_DEG = 6.0;		// a ball's aim assist: a monster this close to the throw's heading ...
	const ASSIST_PITCH = 5.0;	// ... that this little change of elevation puts it on

	// ---- units: map units a tic <-> real m/s. Across the ground a map unit is 1 / vu metres; up and down the engine's
	// vertical squash (pixelstretch) makes it ps / vu.
	clearscope static double Vu() {  double v = vr_vunits_per_meter; return v > 0 ? v : 34.0; }
	clearscope static double Ps(Actor a) { double p = a ? a.Level.pixelstretch : 1.2; return p > 0.1 ? p : 1.2; }
	// a map velocity (units a tic) in real m/s
	clearscope static double Mps(Actor a, Vector3 v) { return (v.x, v.y, v.z * Ps(a)).Length() / Vu() * TICRATE; }

	// ---- THE MEASUREMENT -------------------------------------------------------------------------------------------
	// THE RELEASE VELOCITY of hand h (0 main, 1 off): see THE RELEASE VELOCITY and A THROW GOES AWAY FROM YOU above. Returns:
	// real m/s (0: no throwing motion), its velocity in the WORLD (map units a tic, as a thing would fly it), whether it went
	// ahead (true whenever the speed is above 0), and whether this tic's pose was a fresh one.
	static double, Vector3, bool, bool Read(PlayerPawn pmo, int h)
	{
		let s = RSQDGT_ThrowSampler.Get();
		if (!s || !pmo || !pmo.player) return 0, (0, 0, 0), false, false;
		double m; Vector3 v; bool ahead, fresh;
		if (!s.Mine())
		{
			// THE ONE READER (below, at the sampler): another copy reads the hands. Its answer, asked by name
			let w = s.work;
			m = w.GetDouble("read", "", h, 0, pmo);
			int f = w.GetInt("flags");
			if (m > 0) v = (w.GetDouble("x"), w.GetDouble("y"), w.GetDouble("z"));
			return m, v, (f & 1) != 0, (f & 2) != 0;
		}
		s.Look(pmo);
		[m, v, ahead, fresh] = s.Release(pmo, h);
		return m, v, ahead, fresh;
	}

	// a grip let-go's reading: the same release velocity as Read (kept by name for the callers that ask for it)
	static double, Vector3, bool, bool ReadRelease(PlayerPawn pmo, int h)
	{
		double m; Vector3 v; bool ahead, fresh;
		[m, v, ahead, fresh] = Read(pmo, h);
		return m, v, ahead, fresh;
	}

	// a velocity in the body's frame (ahead, left, up; real scale) that throws: ahead at least FWD_MIN of the whole, in
	// full 3D (A THROW GOES AWAY FROM YOU): forward-and-down, forward-and-up and across the body all count
	clearscope static bool Throwing(Vector3 b)
	{
		double l = b.Length();
		return l > 0.000001 && b.x >= FWD_MIN * l;
	}

	// the speed only (m/s), for a mod that asks "is this hand throwing now?" without a release (the disc's flick)
	static double Speed(PlayerPawn pmo, int h)
	{
		double m; Vector3 v; bool ahead, fresh;
		[m, v, ahead, fresh] = Read(pmo, h);
		return m;
	}

	// the fastest burst of the last WINDOW tics whatever its way (not a throw's reading: a strike, a flick down), real m/s
	// and its world map velocity
	static double, Vector3 Fastest(PlayerPawn pmo, int h)
	{
		let s = RSQDGT_ThrowSampler.Get();
		if (!s || !pmo || !pmo.player) return 0, (0, 0, 0);
		double m; Vector3 v;
		if (!s.Mine())
		{
			let w = s.work;
			m = w.GetDouble("fast", "", h, 0, pmo);
			if (m > 0) v = (w.GetDouble("x"), w.GetDouble("y"), w.GetDouble("z"));
			return m, v;
		}
		s.Look(pmo);
		[m, v] = s.FastestAny(pmo, h);
		return m, v;
	}

	// this tic's pose of hand h is a new one (not late)
	static bool Fresh(PlayerPawn pmo, int h)
	{
		let s = RSQDGT_ThrowSampler.Get();
		if (!s || !pmo) return true;
		if (!s.Mine()) return s.work.GetInt("fresh", "", h, 0, pmo) != 0;
		s.Look(pmo);
		return s.FreshNow(pmo, h);
	}

	// forget hand h's history (a thing put into the hand: its draw is no throw)
	static void Forget(PlayerPawn pmo, int h)
	{
		let s = RSQDGT_ThrowSampler.Get();
		if (!s || !pmo) return;
		if (!s.Mine()) { s.work.GetInt("forget", "", h, 0, pmo); return; }
		s.Clear(pmo.PlayerNumber(), h);
	}

	// where hand h points, a unit vector in real space: the engine's own aim of that controller (AttackDir / OffhandDir,
	// as its shots leave; the raw AttackAngle is 90 degrees off and its pitch the other way up), the squash taken out
	static Vector3 Aim(PlayerPawn pmo, int h)
	{
		Vector3 ap;
		if (!pmo.OverrideAttackPosDir) ap = (pmo.angle, pmo.pitch, 0);
		else ap = h == 0 ? pmo.AttackDir(pmo, pmo.angle, pmo.pitch) : pmo.OffhandDir(pmo, pmo.angle, pmo.pitch);
		double cp = cos(ap.y);
		Vector3 v = (cp * cos(ap.x), cp * sin(ap.x), -sin(ap.y) * Ps(pmo));
		double l = v.Length();
		return l > 0.000001 ? v / l : (cos(pmo.angle), sin(pmo.angle), 0);
	}

	// a map velocity's direction in real space (the vertical squash taken out), unit
	clearscope static Vector3 RealDir(Actor a, Vector3 v)
	{
		Vector3 r = (v.x, v.y, v.z * Ps(a));
		double l = r.Length();
		return l > 0.000001 ? r / l : (0, 0, 0);
	}

	// THE THROW'S LINE (real space, unit): ARM_SHARE the arm's motion (armVel: a map velocity), the rest where hand h points
	static Vector3 Line(PlayerPawn pmo, int h, Vector3 armVel)
	{
		Vector3 arm = RealDir(pmo, armVel), aim = Aim(pmo, h);
		if (arm.Length() < 0.5) return aim;
		Vector3 d = arm * ARM_SHARE + aim * (1.0 - ARM_SHARE);
		return d.Length() > 0.000001 ? d.Unit() : arm;
	}

	// ---- THE SPEED RULE --------------------------------------------------------------------------------------------
	// the leave speed (real m/s) for a hand at handMps throwing kg kilograms; kg <= 0: no weight factor (the Force);
	// cap: that thing's own cap in m/s (0 = CAP_MPS)
	clearscope static double LeaveMps(double handMps, double kg, double cap = 0)
	{
		if (handMps <= 0) return 0;
		double f = kg > 0 ? (KG_ARM + 1.0) / (KG_ARM + kg) : 1.0;
		return min(handMps * GAIN * f, cap > 0 ? cap : CAP_MPS);
	}

	// a real m/s along a real-space unit line, as a map velocity (units a tic); falling: laid down to maxUp degrees at
	// most (0: FALL_MAX_UP; a ball passes BALL_MAX_UP). The player's run is added (the speed is always the player's).
	static Vector3 LaunchVel(PlayerPawn pmo, Vector3 line, double mps, bool falling, double maxUp = 0)
	{
		Vector3 d = line;
		if (falling)
		{
			double up = maxUp > 0 ? maxUp : FALL_MAX_UP;
			double flat = d.xy.Length();
			if (d.z > flat * tan(up))
			{
				Vector2 h = flat > 0.000001 ? d.xy / flat : (cos(pmo.angle), sin(pmo.angle));
				d = (h * cos(up), sin(up));
			}
		}
		double u = mps * Vu() / TICRATE;
		return (d.x * u, d.y * u, d.z * u / Ps(pmo)) + pmo.vel;
	}

	// ---- THE BALL RULE (see the header) ------------------------------------------------------------------------------
	// a thing's fall here (grav: its Gravity), real m/s^2: Doom's pull (level gravity x the sector's x 1/800 a tic a tic,
	// vertical map units) at the real scale of a vertical unit (Ps / Vu metres)
	static double FallMps2(Actor a, double grav)
	{
		double lg = a ? a.Level.gravity : 800.0;
		double sg = (a && a.CurSector) ? a.CurSector.gravity : 1.0;
		return max(grav, 0.0) * lg * sg * 0.00125 * Ps(a) / Vu() * TICRATE * TICRATE;
	}
	// the speed factor that makes a thing falling at grav fly a real ball's path: sqrt(its fall / 9.81) x BALL_BOOST
	static double Ballistic(Actor a, double grav)
	{
		double g = FallMps2(a, grav);
		return (g > 0.01 ? sqrt(g / G_REAL) : 1.0) * BALL_BOOST;
	}
	// a ball's leave speed (real m/s) for a hand at handMps throwing kg kilograms that falls at grav
	static double BallMps(Actor a, double handMps, double kg, double grav)
	{
		if (handMps <= 0) return 0;
		double f = kg > 0 ? (KG_ARM + 1.0) / (KG_ARM + kg) : 1.0;
		return min(handMps * Ballistic(a, grav) * f, BALL_CAP);
	}

	// ---- THE AIM ASSIST ---------------------------------------------------------------------------------------------
	// a painted release throws when the hand moves MARK_MPS or more, within 60 degrees toward the mark (any lengths, one frame)
	clearscope static bool TowardMark(double handMps, Vector3 hand, Vector3 toMark)
	{
		double a = hand.Length(), b = toMark.Length();
		if (handMps < MARK_MPS || a < 0.000001 || b < 0.000001) return false;
		return (hand / a) dot (toMark / b) >= MARK_COS;
	}

	// a painted throw leaves halfway between the throw's line and the mark (both any length)
	clearscope static Vector3 Halfway(Vector3 line, Vector3 toMark)
	{
		double a = line.Length(), b = toMark.Length();
		if (a < 0.000001) return b > 0.000001 ? toMark / b : (0, 0, 0);
		if (b < 0.000001) return line / a;
		Vector3 v = line / a + toMark / b;
		return v.Length() > 0.000001 ? v.Unit() : toMark / b;
	}

	// a homing throw's heading this tic: dir turned toward want by at most TURN_DEG (both unit); closer than near map
	// units it goes straight there (no orbiting a target it is about to hit)
	clearscope static Vector3 Turn(Vector3 dir, Vector3 want, double dist, double near)
	{
		if (dist <= near) return want;
		double c = clamp(dir dot want, -1.0, 1.0);
		double ang = acos(c);
		if (ang <= TURN_DEG) return want;
		double k = TURN_DEG / ang;
		Vector3 v = dir * (1.0 - k) + want * k;
		return v.Length() > 0.000001 ? v.Unit() : want;
	}

	// a falling thing's arc onto a mark: the map velocity at speed (units a tic) from `from` that comes down on `to` under
	// grav (units a tic a tic), the low arc; past its reach, the farthest arc (45 degrees, laid down to FALL_MAX_UP)
	static Vector3 ArcOnto(Actor a, Vector3 from, Vector3 to, double speed, double grav)
	{
		Vector3 d = a.Level.Vec3Diff(from, to);
		double x = d.xy.Length(), y = d.z;
		Vector2 h = x > 0.000001 ? d.xy / x : (cos(a.angle), sin(a.angle));
		double v2 = speed * speed, g = max(grav, 0.0001);
		double disc = v2 * v2 - g * (g * x * x + 2 * y * v2);
		double ang = 45;
		if (disc >= 0 && x > 0.000001) ang = atan((v2 - sqrt(disc)) / (g * x));
		ang = min(ang, FALL_MAX_UP);
		return (h * speed * cos(ang), speed * sin(ang));
	}

	// NOTHING PAINTED: the live monster nearest the throw's line within CONE_DEG, seen from `from` (local: the blockmap
	// round it out to CONE_RANGE). line: a real-space unit. null when none.
	static Actor Cone(PlayerPawn pmo, Vector3 from, Vector3 line)
	{
		Vector3 dm = (line.x, line.y, line.z / Ps(pmo));
		if (dm.Length() < 0.000001) return null;
		dm = dm.Unit();
		let it = BlockThingsIterator.CreateFromPos(from.x, from.y, from.z, 0, CONE_RANGE, false);
		Actor best = null;
		double bestC = cos(CONE_DEG);
		while (it.Next())
		{
			let m = it.thing;
			if (!m || !m.bISMONSTER || !m.bSHOOTABLE || m.health <= 0 || m.bFRIENDLY || m == pmo) continue;
			Vector3 to = pmo.Level.Vec3Diff(from, m.pos + (0, 0, m.height * 0.5));
			double l = to.Length();
			if (l < 1 || l > CONE_RANGE) continue;
			double c = (to / l) dot dm;
			if (c < bestC) continue;
			if (!pmo.CheckSight(m, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			best = m; bestC = c;
		}
		return best;
	}

	// bend a map velocity's HEADING onto `target` (its height and its speed kept)
	static Vector3 Bend(PlayerPawn pmo, Vector3 vel, Vector3 from, Actor target)
	{
		if (!target) return vel;
		Vector2 to = pmo.Level.Vec2Diff(from.xy, target.pos.xy);
		double flat = vel.xy.Length();
		if (to.Length() < 0.000001 || flat < 0.000001) return vel;
		Vector2 h = to.Unit() * flat;
		return (h.x, h.y, vel.z);
	}

	// A BALL'S AIM ASSIST (see the header): vel a map velocity with the player's run in it, from where it leaves, grav its
	// Gravity (0: it flies straight). The live monster in sight within ASSIST_DEG of its heading that a change of
	// elevation of ASSIST_PITCH or less puts it on (its middle, at this speed and fall: the arc nearest the throw's), the
	// nearest in angle, turns heading and elevation onto it; the speed is kept. None: vel as it was.
	static Vector3 Assist(PlayerPawn pmo, Vector3 vel, Vector3 from, double grav)
	{
		if (!pmo) return vel;
		double pst = Ps(pmo);
		Vector3 tv = vel - pmo.vel;
		Vector3 r = (tv.x, tv.y, tv.z * pst);	// real scale, map units a tic
		double sp = r.Length(), flat = r.xy.Length();
		if (sp < 0.000001 || flat < 0.000001) return vel;
		double hd = VectorAngle(r.x, r.y), el = atan2(r.z, flat);
		double g = FallMps2(pmo, grav) * Vu() / (TICRATE * TICRATE);	// real scale, map units a tic a tic
		let it = BlockThingsIterator.CreateFromPos(from.x, from.y, from.z, 0, CONE_RANGE, false);
		Actor best = null;
		double bestS = 0, bestHd = 0, bestEl = 0;
		while (it.Next())
		{
			let m = it.thing;
			if (!m || !m.bISMONSTER || !m.bSHOOTABLE || m.health <= 0 || m.bFRIENDLY || m == pmo) continue;
			Vector3 to = pmo.Level.Vec3Diff(from, m.pos + (0, 0, m.height * 0.5));
			double dx = to.xy.Length(), dy = to.z * pst;
			if (dx < 1 || dx > CONE_RANGE) continue;
			double mh = VectorAngle(to.x, to.y);
			double dh = abs(Actor.DeltaAngle(hd, mh));
			if (dh > ASSIST_DEG) continue;
			double want = atan2(dy, dx);
			if (g > 0.000001)
			{
				double v2 = sp * sp;
				double disc = v2 * v2 - g * (g * dx * dx + 2 * dy * v2);
				if (disc < 0) continue;		// out of this throw's reach
				double rt = sqrt(disc);
				double lo = atan((v2 - rt) / (g * dx)), hi = atan((v2 + rt) / (g * dx));
				want = abs(lo - el) <= abs(hi - el) ? lo : hi;
			}
			double de = abs(want - el);
			if (de > ASSIST_PITCH) continue;
			double sc = dh * dh + de * de;
			if (best && sc >= bestS) continue;
			if (!pmo.CheckSight(m, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			best = m; bestS = sc; bestHd = mh; bestEl = want;
		}
		if (!best) return vel;
		double ce = cos(bestEl);
		return (sp * ce * cos(bestHd), sp * ce * sin(bestHd), sp * sin(bestEl) / pst) + pmo.vel;
	}

	// ---- the rig's log: one line a release, only with the throw rig's probe loaded (tools/throwrig)
	static void Log(PlayerPawn pmo, int h, String what, double readMps, double leaveMps)
	{
		if (!RSQDGT_CvKeep.Find("tpr_on")) return;
		Console.Printf("RSQTHROW RSQDGT t%d hand %d %s read %.2f leave %.2f", pmo ? pmo.Level.maptime : 0, h, what, readMps, leaveMps);
	}
}

// A RELEASE READ JUST AFTER IT (2026-12-14 evening): Begin on the tic the hand lets go; Due is true FOLLOW (1) tic later
// when that tic's pose is fresh, else on the next (LATE_WAIT), so the reading sees the hand AT the release, not a tic
// before it (THE RELEASE VELOCITY). Until then Due is false: the caller keeps what it holds and asks again next tic. One
// per hand that can throw.
class RSQDGT_ThrowRelease play
{
	int at, hand;
	bool pending;
	void Begin(PlayerPawn pmo, int h) { at = pmo.Level.maptime; hand = h; pending = true; }
	void Cancel() { pending = false; }
	bool Due(PlayerPawn pmo)
	{
		if (!pending || !pmo) return false;
		int waited = pmo.Level.maptime - at;
		if (waited < RSQDGT_Throw.FOLLOW) return false;
		if (waited >= RSQDGT_Throw.FOLLOW + RSQDGT_Throw.LATE_WAIT || RSQDGT_Throw.Fresh(pmo, hand)) { pending = false; return true; }
		return false;
	}
}

// THE ONE READER'S KEEPER: what another mod's copy asks of the copy that reads the hands (see the sampler, THE ONE READER). A reading is asked
// in one call ("read", "fast"), which answers its speed and keeps the rest; "x", "y", "z" and "flags" (1 it went ahead, 2 the pose was fresh)
// hand over what was kept. Its class name is what the copies find each other by.
class RSQDGT_ThrowKeep : Service
{
	Vector3 keptV;
	int keptF;

	override double GetDouble(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request == "x") return keptV.x;
		if (request == "y") return keptV.y;
		if (request == "z") return keptV.z;
		keptV = (0, 0, 0); keptF = 0;
		let pmo = PlayerPawn(objectArg);
		let s = RSQDGT_ThrowSampler.Get();
		if (!s || !pmo || !pmo.player) return 0;
		double m; Vector3 v; bool ahead, fresh;
		if (request == "read")
		{
			s.Look(pmo);
			[m, v, ahead, fresh] = s.Release(pmo, intArg);
			keptV = v;
			if (ahead) keptF |= 1;
			if (fresh) keptF |= 2;
			return m;
		}
		if (request == "fast")
		{
			s.Look(pmo);
			[m, v] = s.FastestAny(pmo, intArg);
			keptV = v;
			return m;
		}
		return 0;
	}
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request == "flags") return keptF;
		let pmo = PlayerPawn(objectArg);
		let s = RSQDGT_ThrowSampler.Get();
		if (request == "fresh")
		{
			if (!s || !pmo) return 1;
			s.Look(pmo);
			return s.FreshNow(pmo, intArg) ? 1 : 0;
		}
		if (request == "forget")
		{
			if (s && pmo) s.Clear(pmo.PlayerNumber(), intArg);
			return 1;
		}
		return 0;
	}
}

// THE SAMPLER: both hands of every player, every tic, against the body, with the tic each pose was seen on. Read through
// RSQDGT_Throw. A look is made once a tic, before anything moves the pawn (WorldTick runs before the thinkers; an earlier
// reader in the same tic makes it then, also before them). The frame that wrote the hand drew the eye partway between the
// last two tics, not where the pawn stands now: see TRAVEL IS NOT A THROW.
class RSQDGT_ThrowSampler : StaticEventHandler
{
	const N = 12;						// samples kept a hand (more than WINDOW + LATE_WAIT + BURST_MAX, and LOOK_TICS + BURST_MAX)
	double sx[MAXPLAYERS * 2 * N], sy[MAXPLAYERS * 2 * N], sz[MAXPLAYERS * 2 * N];
	int st[MAXPLAYERS * 2 * N];			// maptime + 1 the sample was seen (0: none)
	int head[MAXPLAYERS * 2];			// the newest sample's slot
	Vector3 raw[MAXPLAYERS * 2];		// the hand field at the last look
	int seen[MAXPLAYERS];				// maptime + 1 of the last look
	PlayerPawn who[MAXPLAYERS];
	double yaw[MAXPLAYERS];				// the body's yaw at the last look
	Vector3 body[MAXPLAYERS];			// the body (x, y, viewz) at the last look
	double mx[MAXPLAYERS * 2 * N], my[MAXPLAYERS * 2 * N], mz[MAXPLAYERS * 2 * N];	// a sample's tic of body travel (body frame, real scale)
	int turnHold[MAXPLAYERS];			// maptime + 1 up to which a snap turn keeps the hands unread
	// 2026-12-14: each player's yaw steps of the last second, and the turn that explains a hand's new sample, if any (see A
	// SNAP TURN IS NOT A THROW; RSQDGT_ThrowTurnGuard below). It replaced the 12-12 per-hand debt (prevQ, turnQ, turnStale,
	// turnTo, turnDrop, turnOwed).
	RSQDGT_ThrowTurnGuard turnG[MAXPLAYERS];
	// 2026-12-12 code read (rig round 3: a yaw step another handler undid before this one looked, e.g. RSQ Wheel's hand-back,
	// is seen by no yaw read, while the frames drawn between still turned the hands): THE FRAME TURNING, READ OFF THE HANDS.
	// Both hands' places against the body turning round it by the same angle (SNAP_DEG or more, within FRAME_TOL), each
	// keeping its distance and height (FRAME_KEEP), is the tracking space turning -- no arm does that, and two arms
	// swinging turn opposite ways or move out, in, up or down. That tic starts both hands' history again (Look), whatever
	// the yaw said: no handler order and no yaw read is involved. fp: both hands' last fresh places (body frame, real scale).
	Vector3 fp[MAXPLAYERS * 2];
	bool fpOk[MAXPLAYERS];

	static RSQDGT_ThrowSampler Get() { return RSQDGT_ThrowSampler(StaticEventHandler.Find("RSQDGT_ThrowSampler")); }

	// THE ONE READER (owner 2026-12-23: "Yes", to "one copy do the watching and tell the others"; each mod still works alone). Every mod that
	// throws carries this file, and every copy read both hands of every player every tic and did the same sums on them: nine times over in a
	// full load order. Now ONE copy reads. Each copy has a keeper (RSQDGT_ThrowKeep, below), a service, and the engine hands every copy the same
	// list of those in the same order (its services are made once, at startup): the FIRST in that list is the reader's, for everybody. The
	// reader's own askers go on as before; every other copy's askers ask the reader's keeper by name (RSQDGT_Throw.Read, Fastest, Fresh, Forget),
	// so nothing is linked and a copy loaded alone is its own reader. A copy stamped before this (the old weapon sets', BD22 VR Reloaded's,
	// BrutalWolf Reloaded's: tools/core/throw_template_old.zs) has no keeper: it is in nobody's list, and reads for itself as it always did.
	// The hands' history is ONE now: a Forget by any mod forgets that hand for all of them (one thing is in a hand at a time).
	Service work;				// the reader's keeper
	bool workGot, workMine;
	bool Mine()
	{
		if (!workGot)
		{
			workGot = true;
			let it = ServiceIterator.Find("_throwkeep");
			work = it.Next();
			workMine = !work || work.GetClassName() == 'RSQDGT_ThrowKeep';
		}
		return workMine;
	}

	// THE FRAME'S OWN OFFSETS FIRST (2026-12-12, the ShieldSaw flew out walking down stairs: rig, stairs of 16, hands
	// still, read 2.28 m/s at 72 Hz and 3.49 at 30 Hz, never on the flat). The raw field is drawn from the frame's
	// INTERPOLATED eye, and on a stair the view rises and falls on its own curve (the step-up's viewheight recovery, the
	// fall and landing down a step) that the travel allowance below, made for walking on the flat, cannot take out; looking
	// down a stair, that vertical wobble also passes the throw's "forward" test. The HandSync copies already send, each
	// frame, every controller measured against THAT frame's own eye ("RSQ_hs", tools/handsync): nothing of the body's
	// travel or the view's height is in it. A tic that got one reads it; travel is then nothing. Without one (no HandSync
	// sender loaded and none here, a menu, the first tics) the raw field and the allowance below, as before.
	const OFF_FRESH = 10;				// tics an offset stands as "the hands are being sent" (HandSync's FRESH)
	Vector3 off[MAXPLAYERS * 2];		// the controllers' offsets from the frame's eye, as last sent
	int offAt[MAXPLAYERS];				// maptime + 1 they last arrived, 0 = never
	bool fromOff[MAXPLAYERS * 2];		// the hand's history is made of offsets (a switch of source starts it again)

	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "RSQ_hs")) return;
		if (!Mine()) return;		// THE ONE READER: another copy takes them
		int i = e.Player;
		if (i < 0 || i >= MAXPLAYERS || !playeringame[i]) return;
		off[i * 2] = UnpackOff(e.Args[0]);
		off[i * 2 + 1] = UnpackOff(e.Args[1]);
		offAt[i] = level.maptime + 1;
	}
	static clearscope Vector3 UnpackOff(int a)
	{
		int x = a & 0x3FF, y = (a >> 10) & 0x3FF, z = (a >> 20) & 0x3FF;
		if (x >= 512) x -= 1024;
		if (y >= 512) y -= 1024;
		if (z >= 512) z -= 1024;
		return (x / 4.0, y / 4.0, z / 4.0);
	}

	// THE SENDER WHEN NO HANDSYNC IS LOADED (Grenade alone, a weapon set's grenade): the first throw copy in THROWERS that
	// is loaded sends "RSQ_hs" itself, packed as HandSync packs it. With any HandSync copy loaded that copy sends, never this.
	static const String HANDSYNCS[] = { "RSQTR", "RSQDG", "RSQFF", "RSQGC", "RSQGR", "RSQMB", "RSQML", "RSQPL", "SSQ", "UBQS" };
	static const String THROWERS[] = { "RSQGN", "RSQFF", "SSQ", "UBQS", "RSQDGT", "RSQML", "RSQTR", "WOSB_GN", "GNRCB_GN", "RSVR" };
	ui int sendRole;					// 0 not worked out yet, 1 this copy sends, 2 another does
	ui int sentA, sentB, sentTic;
	override void RenderOverlay(RenderEvent e)
	{
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !playeringame[consoleplayer]) return;
		let mo = players[consoleplayer].mo;
		if (!mo || !mo.OverrideAttackPosDir || mo.AttackPos == mo.OffhandPos) return;
		if (sendRole == 0) sendRole = WhoSends();
		if (sendRole != 1) return;
		Vector3 ref = (vr_mode == 10) ? e.ViewPos : (mo.pos.x, mo.pos.y, e.ViewPos.z);
		int a = PackOff(mo.AttackPos - ref), b = PackOff(mo.OffhandPos - ref);
		if (a == 0 || b == 0) return;
		if (a == sentA && b == sentB && level.maptime - sentTic < 2 && level.maptime >= sentTic) return;
		sentA = a; sentB = b; sentTic = level.maptime;
		EventHandler.SendNetworkEvent("RSQ_hs", a, b);
	}
	ui int WhoSends()
	{
		for (int i = 0; i < HANDSYNCS.Size(); i++)
		{
			class<StaticEventHandler> hc = HANDSYNCS[i] .. "_HandSync";
			if (hc && StaticEventHandler.Find(hc)) return 2;
		}
		for (int i = 0; i < THROWERS.Size(); i++)
		{
			class<StaticEventHandler> tc = THROWERS[i] .. "_ThrowSampler";
			if (!tc || !StaticEventHandler.Find(tc)) continue;
			return tc == GetClass() ? 1 : 2;
		}
		return 1;
	}
	static clearscope int PackOff(Vector3 v)
	{
		int x = int(round(v.x * 4)), y = int(round(v.y * 4)), z = int(round(v.z * 4));
		if (abs(x) > 511 || abs(y) > 511 || abs(z) > 511) return 0;
		return (x & 0x3FF) | ((y & 0x3FF) << 10) | ((z & 0x3FF) << 20) | (1 << 30);
	}

	override void WorldLoaded(WorldEvent e) { for (int i = 0; i < MAXPLAYERS; i++) { seen[i] = 0; turnHold[i] = 0; offAt[i] = 0; fpOk[i] = false; Clear(i, 0); Clear(i, 1); if (turnG[i]) turnG[i].Clear(); } }

	override void WorldTick()
	{
		if (!Mine()) return;		// THE ONE READER: another copy reads the hands
		for (int i = 0; i < MAXPLAYERS; i++)
			if (playeringame[i] && players[i].mo)
				Look(players[i].mo);
	}

	void Clear(int i, int h)
	{
		if (i < 0 || i >= MAXPLAYERS) return;
		int b = (i * 2 + h) * N;
		for (int k = 0; k < N; k++) st[b + k] = 0;
	}

	void Look(PlayerPawn mo)
	{
		if (!mo || !mo.player) return;
		int i = mo.PlayerNumber();
		if (i < 0 || i >= MAXPLAYERS) return;
		int now = mo.Level.maptime + 1;
		if (seen[i] == now && who[i] == mo) return;
		Vector3 bodyNow = (mo.pos.x, mo.pos.y, mo.player.viewz);
		if (!turnG[i]) turnG[i] = new('RSQDGT_ThrowTurnGuard');
		if (who[i] != mo) { Clear(i, 0); Clear(i, 1); raw[i * 2] = (0, 0, 0); raw[i * 2 + 1] = (0, 0, 0); yaw[i] = mo.angle; turnHold[i] = 0; body[i] = bodyNow; fpOk[i] = false; turnG[i].Clear(); }
		turnG[i].Note(mo.angle);		// 2026-12-14: every look, the body's yaw steps (A SNAP TURN IS NOT A THROW)
		Vector3 trav = bodyNow - body[i];		// the tic the newest frames were drawn across (see TRAVEL IS NOT A THROW)
		body[i] = bodyNow;
		seen[i] = now; who[i] = mo;
		// a snap turn (or a teleport's turn): the body's yaw jumped, so a hand read against it now would seem swung round
		// the body (see A SNAP TURN IS NOT A THROW above): wipe and wait for poses drawn after the turn
		bool snapNow = abs(Actor.DeltaAngle(yaw[i], mo.angle)) >= RSQDGT_Throw.SNAP_DEG;
		if (snapNow) turnHold[i] = now + RSQDGT_Throw.SNAP_HOLD;
		yaw[i] = mo.angle;
		bool turning = now <= turnHold[i];
		// both hands on one point: a menu or a save wrote them, not a controller
		bool collapsed = mo.AttackPos == mo.OffhandPos;
		double c = cos(mo.angle), s = sin(mo.angle), ps = RSQDGT_Throw.Ps(mo), vu = RSQDGT_Throw.Vu();
		Vector3 tb = (trav.x * c + trav.y * s, trav.y * c - trav.x * s, trav.z * ps);
		bool sent = offAt[i] > 0 && now - offAt[i] <= OFF_FRESH && now >= offAt[i];	// the frames' own offsets are arriving
		// the frame turning both hands round the body (THE FRAME TURNING, above): read on the tics both hands have a fresh place
		bool frameTurn = false;
		{
			bool g0, g1;
			Vector3 p0, p1;
			[g0, p0] = FramePlace(mo, i, 0, sent, now, c, s, ps);
			[g1, p1] = FramePlace(mo, i, 1, sent, now, c, s, ps);
			if (g0 && g1)
			{
				if (fpOk[i])
				{
					double a0 = TurnOf(fp[i * 2], p0), a1 = TurnOf(fp[i * 2 + 1], p1);
					frameTurn = abs(a0) >= RSQDGT_Throw.SNAP_DEG && abs(a1 - a0) <= RSQDGT_Throw.FRAME_TOL;
					// 2026-12-14: no yaw step was seen (RSQ Wheel's hand-back ordered first): that turn and its undoing are
					// steps for the guard, so its late arrival on one hand is no burst either
					if (frameTurn && !turnG[i].Active()) { turnG[i].Add(a0); turnG[i].Add(-a0); }
				}
				fp[i * 2] = p0;
				fp[i * 2 + 1] = p1;
				fpOk[i] = true;
			}
		}
		for (int h = 0; h < 2; h++)
		{
			int hi = i * 2 + h;
			Vector3 f = h == 0 ? mo.AttackPos : mo.OffhandPos;
			if (collapsed || turning) { Clear(i, h); raw[hi] = f; continue; }
			if (sent != fromOff[hi]) { Clear(i, h); fromOff[hi] = sent; }	// a switch of source: the two do not difference
			Vector3 o;
			Vector3 tbh = tb;
			if (sent)
			{
				raw[hi] = f;
				if (offAt[i] != now) continue;	// no offset this tic: no frame, or an unchanged hand (not re-sent): skipped
				o = off[hi];
				tbh = (0, 0, 0);				// measured against the frame's own eye: no body travel in it to allow for
			}
			else
			{
				if (f == raw[hi]) continue;		// no frame wrote it since the last look: a late pose, skipped
				raw[hi] = f;
				o = f - (mo.pos.x, mo.pos.y, mo.player.viewz);
			}
			Vector3 b = (o.x * c + o.y * s, o.y * c - o.x * s, o.z * ps);	// ahead, left, up (real scale)
			if (frameTurn) Clear(i, h);	// 2026-12-12: the frame turned both hands round the body (THE FRAME TURNING)
			int base = hi * N, k = head[hi];
			// 2026-12-14: a snap's turn arriving at this hand (whole or late, one of a run, RSQ Wheel's hand-back; see A SNAP
			// TURN IS NOT A THROW): the turn the guard finds between the last sample and this one turns the whole history with
			// it, so the bursts read only the arm. The samples' travel is left as it is (no history crosses a yaw step: the hold
			// wipes it, and the frame-turning tic above starts again).
			if (st[base + k] > 0)
			{
				double ta = turnG[i].Fit((sx[base + k], sy[base + k], sz[base + k]), b);
				if (ta != 0)
					for (int j = 0; j < N; j++)
					{
						if (st[base + j] <= 0) continue;
						Vector3 r = RSQDGT_ThrowTurnGuard.TurnBy((sx[base + j], sy[base + j], sz[base + j]), ta);
						sx[base + j] = r.x; sy[base + j] = r.y;
					}
			}
			if (st[base + k] > 0 && (b - (sx[base + k], sy[base + k], sz[base + k])).Length() / vu > RSQDGT_Throw.JUMP_M * (now - st[base + k]))
				Clear(i, h);					// a jump, not an arm: start again from here
			k = (k + 1) % N;
			head[hi] = k;
			sx[base + k] = b.x; sy[base + k] = b.y; sz[base + k] = b.z; st[base + k] = now;
			mx[base + k] = tbh.x; my[base + k] = tbh.y; mz[base + k] = tbh.z;
		}
	}

	// this tic's fresh place of a hand against the body (ahead, left, up, real scale), as Look reads it; false: no new pose
	bool, Vector3 FramePlace(PlayerPawn mo, int i, int h, bool sent, int now, double c, double s, double ps)
	{
		int hi = i * 2 + h;
		Vector3 o = (0, 0, 0);
		if (sent)
		{
			if (offAt[i] != now) return false, o;
			o = off[hi];
		}
		else
		{
			Vector3 f = h == 0 ? mo.AttackPos : mo.OffhandPos;
			if (f == raw[hi]) return false, o;
			o = f - (mo.pos.x, mo.pos.y, mo.player.viewz);
		}
		return true, (o.x * c + o.y * s, o.y * c - o.x * s, o.z * ps);
	}

	// how far round the body a hand's place turned (degrees), 0 when it did anything else (out, in, up, down)
	static double TurnOf(Vector3 a, Vector3 b)
	{
		double la = a.xy.Length(), lb = b.xy.Length();
		if (la < 4 || lb < 4 || abs(la - lb) > RSQDGT_Throw.FRAME_KEEP || abs(a.z - b.z) > RSQDGT_Throw.FRAME_KEEP) return 0;
		return Actor.DeltaAngle(VectorAngle(a.x, a.y), VectorAngle(b.x, b.y));
	}

	bool FreshNow(PlayerPawn mo, int h)
	{
		int i = mo.PlayerNumber();
		if (i < 0 || i >= MAXPLAYERS) return true;
		int hi = i * 2 + h;
		return st[hi * N + head[hi]] == mo.Level.maptime + 1;
	}

	double, Vector3, bool, bool Burst(PlayerPawn mo, int h)
	{
		double m; Vector3 v; bool a, f;
		[m, v, a, f] = Scan(mo, h, true, RSQDGT_Throw.WINDOW);
		return m, v, a, f;
	}
	double, Vector3 FastestAny(PlayerPawn mo, int h)
	{
		double m; Vector3 v; bool a, f;
		[m, v, a, f] = Scan(mo, h, false, RSQDGT_Throw.WINDOW);
		return m, v;
	}

	// THE RELEASE VELOCITY (header): the fastest throwing stretch (Scan) among those ending in the last LOOK_TICS tics,
	// read FOLLOW tic after the let-go (RSQDGT_ThrowRelease), so the stretch round the release itself is among them
	double, Vector3, bool, bool Release(PlayerPawn mo, int h)
	{
		int i = mo.PlayerNumber();
		if (i < 0 || i >= MAXPLAYERS || h < 0 || h > 1) return 0, (0, 0, 0), false, false;
		double m; Vector3 v; bool a, f;
		[m, v, a, f] = Scan(mo, h, true, RSQDGT_Throw.LOOK_TICS);
		return m, v, m > 0, f;
	}

	// preferAhead: the fastest burst that throws (Throwing), else nothing (2026-12-14); otherwise the fastest of all.
	// lookTics: a burst's newer sample is at most this many tics old (WINDOW; LOOK_TICS for the release velocity); its older
	// one at most WINDOW.
	// A BURST FROM A POSE THAT MAY HAVE COME LATE IS HELD TO ITS NEIGHBOURS (the rig, 2026-12-07: ShieldSaw at 30 frames a
	// second with the late copy read a 4.0 m/s swing as 5.44). A late pose right after a tic with no frame cannot be told
	// from a fresh one: it looks new, but it may be a tic older than its tic says, so a burst that starts on it can read 3
	// tics of motion as 2 (1.5x). Such a burst (its older sample came after a gap) counts no faster than NEIGHBOUR_SLACK
	// times the faster of its two neighbours (the bursts one sample newer and one older); every other burst counts as it
	// is, so a run with no gaps (a frame every tic) reads exactly as before.
	const NEIGHBOUR_SLACK = 1.05;	// (1.1 let a 2.0 m/s swing read 2.2 at 30 frames a second with the late copy: thrown)
	double, Vector3, bool, bool Scan(PlayerPawn mo, int h, bool preferAhead, int lookTics)
	{
		int i = mo.PlayerNumber();
		if (i < 0 || i >= MAXPLAYERS || h < 0 || h > 1) return 0, (0, 0, 0), false, false;
		int hi = i * 2 + h, base = hi * N;
		int now = mo.Level.maptime + 1;
		double vu = RSQDGT_Throw.Vu();
		// the bursts, newest first: each sample b against the newest older sample at least BURST tics before it
		Array<double> bm; Array<double> bx; Array<double> by; Array<double> bz; Array<bool> ba; Array<bool> bg;
		for (int nb = 0; nb < N; nb++)
		{
			int kb = (head[hi] - nb + N) % N;
			int tb = st[base + kb];
			if (tb <= 0 || now - tb > lookTics) break;
			for (int na = nb + 1; na < N; na++)
			{
				int ka = (head[hi] - na + N) % N;
				int ta = st[base + ka];
				if (ta <= 0 || ta >= tb || now - ta > RSQDGT_Throw.WINDOW) break;
				int dt = tb - ta;
				if (dt < RSQDGT_Throw.BURST) continue;
				if (dt > RSQDGT_Throw.BURST_MAX) break;
				// its older sample came after a gap (the sample before it more than a tic older): it may be a late pose
				int kp = (head[hi] - na - 1 + N) % N;
				int tp = na + 1 < N ? st[base + kp] : 0;
				bool gap = tp > 0 && tp < ta && ta - tp > 1;
				Vector3 dsp = ((sx[base + kb] - sx[base + ka]), (sy[base + kb] - sy[base + ka]), (sz[base + kb] - sz[base + ka]));
				// TRAVEL IS NOT A THROW: the hand's motion along the body's travel, less what the drawing can have put there
				Vector3 ma = (mx[base + ka], my[base + ka], mz[base + ka]), mb = (mx[base + kb], my[base + kb], mz[base + kb]);
				double allow = max(ma.Length(), mb.Length()) * (gap ? RSQDGT_Throw.TRAVEL_SLACK_LATE : RSQDGT_Throw.TRAVEL_SLACK);
				Vector3 mv = ma + mb;
				double ml = mv.Length();
				if (allow > 0.000001 && ml > 0.000001)
				{
					Vector3 u = mv / ml;
					double along = dsp dot u;
					double kept = along > 0 ? max(0.0, along - allow) : min(0.0, along + allow);
					dsp += (kept - along) * u;
				}
				Vector3 v = dsp / dt;
				double fl = v.xy.Length();
				bm.Push(v.Length() / vu * TICRATE); bx.Push(v.x); by.Push(v.y); bz.Push(v.z);
				ba.Push(RSQDGT_Throw.Throwing(v));
				bg.Push(gap);
				break;
			}
		}
		double bestM = 0, anyM = 0;
		Vector3 best = (0, 0, 0), any = (0, 0, 0);
		int n = bm.Size();
		for (int k = 0; k < n; k++)
		{
			// a burst from a pose that may be late, held to the faster of its neighbours (k - 1 newer, k + 1 older)
			double m = bm[k];
			if (bg[k] && n > 1)
			{
				double nbM = 0;
				if (k > 0) nbM = bm[k - 1];
				if (k + 1 < n) nbM = max(nbM, bm[k + 1]);
				m = min(m, nbM * NEIGHBOUR_SLACK);
			}
			Vector3 v = (bx[k], by[k], bz[k]);
			double l = v.Length();
			if (l > 0.000001) v = v / l * (m * vu / TICRATE);
			if (m > anyM) { anyM = m; any = v; }
			if (m > bestM && ba[k]) { bestM = m; best = v; }
		}
		bool ahead = bestM > 0 && (preferAhead || bestM >= anyM);
		// (2026-12-14: no any-direction fallback for a throw -- A THROW GOES AWAY FROM YOU; FastestAny still reads any way)
		if (!preferAhead) { bestM = anyM; best = any; }
		// back into the world: the body's yaw now, and the vertical squash put back for a map velocity
		double c = cos(mo.angle), s = sin(mo.angle);
		Vector3 w = (best.x * c - best.y * s, best.x * s + best.y * c, best.z / RSQDGT_Throw.Ps(mo));
		return bestM, w, ahead, st[base + head[hi]] == now;
	}
}

// THE SNAP-TURN GUARD (2026-12-14; owner: "snap turn still fires attacks when snap-turning rapidly"). The SAME code as RSQ
// Melee's RSQML_TurnGuard (Melee/zscript/rsqml/core.zs, whose header says why the 12-12 counting rule failed and how this
// one reads) and BD22 VR's RSVR_TurnGuard, under this copy's own name (RSQDGT_ThrowTurnGuard: RSQML_TurnGuard and
// RSVR_TurnGuard are already taken in the mods that carry this file, and every copy must load beside every other).
// Change one, change them all. Offline replay: /tmp/snaprun/sim.py (the throw reader through rapid snap runs).
class RSQDGT_ThrowTurnGuard play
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
