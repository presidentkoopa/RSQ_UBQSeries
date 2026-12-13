// RSQDGT_Throw -- ONE STANDARD THROW, the series' single source for everything thrown (owner approved 2026-12-07, before the
// release). tools/core/stamp.py writes this WHOLE file into every throwing mod under the mod's prefix (as it writes the
// hand sync); do not edit a copy. Every mod still loads and plays alone: nothing here asks for another pk3.
//
// ONE MEASUREMENT (RSQDGT_ThrowSampler, RSQDGT_Throw.Read):
//   * Every tic each hand is recorded against the body -- ahead, to the left, up, the vertical squash taken out -- with the
//     tic it was seen on. The engine writes a hand only when it draws a frame, so a hand field that did not change since the
//     last tic is a LATE (repeated) pose: it is skipped, never counted as a still hand.
//   * The throw is the fastest 2-tic burst of the last WINDOW (8) tics, preferring bursts within 60 degrees of ahead
//     across the ground (a wind-up faster than the throw never leaves the hand). Speed = the distance between two real
//     samples divided by the REAL tics between them (a late pose inside a fixed "2 tics" read 3 tics of motion as 2: up to
//     1.5x over the hand). A burst that starts on a pose after a gap counts no faster than its neighbours allow (Scan):
//     a late pose that looks fresh cannot make a spike.
//   * Released on a tic whose pose is late: the reading waits at most LATE_WAIT (1) tic for the pose (RSQDGT_ThrowRelease).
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
//   * TRAVEL IS NOT A THROW (owner 2026-12-08: "RSQ Shieldsaw 'throws' whenever we are in mid-travel while grappling").
//     The engine writes the hand from the eye AS DRAWN (gl_openvr.cpp GetHandTransform: r_viewpoint.CenterEyePos), and a
//     frame draws the eye partway between the last two tics by the tic fraction, while the sampler takes the body at the
//     tic (mo.pos, viewz). So a hand held still reads off by up to a tic of the body's travel, by a different share every
//     frame, along the way the body went: nothing standing still, a fake flick in a grapple pull, a dash or a knockback.
//     Each sample keeps the body's travel of the tic it was drawn across; a burst's motion ALONG that travel gets a
//     deadband of TRAVEL_SLACK (0.6) of the larger tic's travel (TRAVEL_SLACK_LATE, 1.0, for a burst from a pose that may be
//     late). Motion across the travel, and every burst while the body stands, read exactly as before.
//   * Direction: ARM_SHARE (70%) the arm's motion, the rest where the hand points (Aim).
// ONE SPEED RULE (LeaveMps): the hand's speed x GAIN (3) x the weight factor KG_ARM+1 / (KG_ARM + kg) (1 at 1 kg), held
//   under CAP_MPS (30 m/s), plus the player's own run (LaunchVel). Flying weapons may carry their own cap (the saber keeps
//   its fast top speed, SABER_CAP: owner's exception). The Force fling is the Force: no weight factor (kg <= 0).
// ONE TOO-SLOW RULE: under MIN_MPS (2.2 m/s) it is not a throw. What can stay in the hand stays (saber, axe, disc, flare,
//   gun); a grenade cooks; a Distance Grab object is set down with only the hand's own motion; paint is kept PAINT_KEEP.
// ONE AIM ASSIST:
//   * painted: it throws when the arm moves MARK_MPS (1 m/s) or more within 60 degrees toward the mark (TowardMark),
//     leaves halfway between the throw's line and the mark (Halfway), and curves in at TURN_DEG (9) a tic (Turn); a falling
//     thing is given an arc onto the mark instead (ArcOnto);
//   * nothing painted: a CONE_DEG (12) cone round the throw's line bends its HEADING only (Cone + Bend);
//   * the speed is always the player's; the search is local (the blockmap round the hand, CONE_RANGE), never the whole map.
// PER OBJECT, only where the physics differ: falling things FALL_GRAVITY (0.35 of Doom's), steepest FALL_MAX_UP (40
//   degrees), no added lift; flying weapons no gravity and a least flight speed (DISC_MIN, SABER_MIN map units a tic).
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
	const AHEAD_COS = 0.5;		// "away from the body": within 60 degrees of ahead across the ground
	const JUMP_M = 0.5;			// a pose more than this many metres from the last in one tic is a jump (a menu, a teleport)
	const SNAP_DEG = 10.0;		// the body turned this much or more in one tic: a snap turn (or a teleport), not an arm
	const SNAP_HOLD = 2;		// ... and the hands are not read for this many tics after it (the pose catches up)
	const STILL_UNITS = 0.5;	// a hand that moved less than this (map units, against the body) on the snap tic "did not move"
	const TURN_WAIT = 35;		// ... and the first tic it moves, this many tics at most after, is the turn arriving
	const FRAME_TOL = 3.0;		// 2026-12-12: both hands turned round the body by the same angle, within this (degrees) ...
	const FRAME_KEEP = 2.0;		// ... each keeping its distance from the body and its height within this (map units): the frame
	const TRAVEL_SLACK = 0.6;		// share of a tic's body travel a fresh pose can be off along the travel (see TRAVEL below)
	const TRAVEL_SLACK_LATE = 1.0;	// ... and a pose that may be a tic late
	const ARM_SHARE = 0.7;		// the throw's line: this much the arm's motion, the rest where the hand points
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

	// ---- units: map units a tic <-> real m/s. Across the ground a map unit is 1 / vu metres; up and down the engine's
	// vertical squash (pixelstretch) makes it ps / vu.
	clearscope static double Vu() { let c = CVar.FindCVar("vr_vunits_per_meter"); double v = c ? c.GetFloat() : 34.0; return v > 0 ? v : 34.0; }
	clearscope static double Ps(Actor a) { double p = a ? a.Level.pixelstretch : 1.2; return p > 0.1 ? p : 1.2; }
	// a map velocity (units a tic) in real m/s
	clearscope static double Mps(Actor a, Vector3 v) { return (v.x, v.y, v.z * Ps(a)).Length() / Vu() * TICRATE; }

	// ---- THE MEASUREMENT -------------------------------------------------------------------------------------------
	// The fastest burst of hand h (0 main, 1 off) in the last WINDOW tics. Returns: real m/s, its velocity in the WORLD
	// (map units a tic, as a thing would fly it), whether it went ahead, and whether this tic's pose was a fresh one.
	static double, Vector3, bool, bool Read(PlayerPawn pmo, int h)
	{
		let s = RSQDGT_ThrowSampler.Get();
		if (!s || !pmo || !pmo.player) return 0, (0, 0, 0), false, false;
		s.Look(pmo);
		double m; Vector3 v; bool ahead, fresh;
		[m, v, ahead, fresh] = s.Burst(pmo, h);
		return m, v, ahead, fresh;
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
		s.Look(pmo);
		double m; Vector3 v;
		[m, v] = s.FastestAny(pmo, h);
		return m, v;
	}

	// this tic's pose of hand h is a new one (not late)
	static bool Fresh(PlayerPawn pmo, int h)
	{
		let s = RSQDGT_ThrowSampler.Get();
		if (!s || !pmo) return true;
		s.Look(pmo);
		return s.FreshNow(pmo, h);
	}

	// forget hand h's history (a thing put into the hand: its draw is no throw)
	static void Forget(PlayerPawn pmo, int h)
	{
		let s = RSQDGT_ThrowSampler.Get();
		if (s && pmo) s.Clear(pmo.PlayerNumber(), h);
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

	// a real m/s along a real-space unit line, as a map velocity (units a tic); falling: laid down to FALL_MAX_UP at most.
	// The player's run is added (the speed is always the player's).
	static Vector3 LaunchVel(PlayerPawn pmo, Vector3 line, double mps, bool falling)
	{
		Vector3 d = line;
		if (falling)
		{
			double flat = d.xy.Length();
			if (d.z > flat * tan(FALL_MAX_UP))
			{
				Vector2 h = flat > 0.000001 ? d.xy / flat : (cos(pmo.angle), sin(pmo.angle));
				d = (h * cos(FALL_MAX_UP), sin(FALL_MAX_UP));
			}
		}
		double u = mps * Vu() / TICRATE;
		return (d.x * u, d.y * u, d.z * u / Ps(pmo)) + pmo.vel;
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

	// ---- the rig's log: one line a release, only with the throw rig's probe loaded (tools/throwrig)
	static void Log(PlayerPawn pmo, int h, String what, double readMps, double leaveMps)
	{
		if (!CVar.FindCVar("tpr_on")) return;
		Console.Printf("RSQTHROW RSQDGT t%d hand %d %s read %.2f leave %.2f", pmo ? pmo.Level.maptime : 0, h, what, readMps, leaveMps);
	}
}

// A RELEASE THAT MAY WAIT FOR ITS POSE: Begin on the tic the hand lets go; Due is true that tic when its pose is fresh, else
// on the next (LATE_WAIT). One per hand that can throw.
class RSQDGT_ThrowRelease play
{
	int at, hand;
	bool pending;
	void Begin(PlayerPawn pmo, int h) { at = pmo.Level.maptime; hand = h; pending = true; }
	void Cancel() { pending = false; }
	bool Due(PlayerPawn pmo)
	{
		if (!pending || !pmo) return false;
		if (pmo.Level.maptime >= at + RSQDGT_Throw.LATE_WAIT || RSQDGT_Throw.Fresh(pmo, hand)) { pending = false; return true; }
		return false;
	}
}

// THE SAMPLER: both hands of every player, every tic, against the body, with the tic each pose was seen on. Read through
// RSQDGT_Throw. A look is made once a tic, before anything moves the pawn (WorldTick runs before the thinkers; an earlier
// reader in the same tic makes it then, also before them). The frame that wrote the hand drew the eye partway between the
// last two tics, not where the pawn stands now: see TRAVEL IS NOT A THROW.
class RSQDGT_ThrowSampler : StaticEventHandler
{
	const N = 12;						// samples kept a hand (more than WINDOW + LATE_WAIT + BURST_MAX)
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
	// a snap turn the frames had not drawn on its tic, per hand (see A SNAP TURN IS NOT A THROW): the hand against the body
	// at the last look and on the snap tic, until when its first move is the turn arriving, and a start-again owed
	Vector3 prevQ[MAXPLAYERS * 2], turnQ[MAXPLAYERS * 2];
	bool turnStale[MAXPLAYERS * 2];
	int turnTo[MAXPLAYERS * 2];
	int turnDrop[MAXPLAYERS * 2];		// samples still to start the history again (the frames' offsets come by an event: 2)
	int turnOwed[MAXPLAYERS * 2];		// 2026-12-12: steps not yet arrived (a snap, then RSQ Wheel handing it back the next tic)
	// 2026-12-12 code read (rig round 3: a yaw step another handler undid before this one looked, e.g. RSQ Wheel's hand-back,
	// is seen by no yaw read, while the frames drawn between still turned the hands): THE FRAME TURNING, READ OFF THE HANDS.
	// Both hands' places against the body turning round it by the same angle (SNAP_DEG or more, within FRAME_TOL), each
	// keeping its distance and height (FRAME_KEEP), is the tracking space turning -- no arm does that, and two arms
	// swinging turn opposite ways or move out, in, up or down. That tic starts both hands' history again (Look), whatever
	// the yaw said: no handler order and no yaw read is involved. fp: both hands' last fresh places (body frame, real scale).
	Vector3 fp[MAXPLAYERS * 2];
	bool fpOk[MAXPLAYERS];

	static RSQDGT_ThrowSampler Get() { return RSQDGT_ThrowSampler(StaticEventHandler.Find("RSQDGT_ThrowSampler")); }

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
		let c = CVar.FindCVar('vr_mode');
		Vector3 ref = (c && c.GetInt() == 10) ? e.ViewPos : (mo.pos.x, mo.pos.y, e.ViewPos.z);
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

	override void WorldLoaded(WorldEvent e) { for (int i = 0; i < MAXPLAYERS; i++) { seen[i] = 0; turnHold[i] = 0; offAt[i] = 0; fpOk[i] = false; Clear(i, 0); Clear(i, 1); } for (int j = 0; j < MAXPLAYERS * 2; j++) { turnStale[j] = false; turnDrop[j] = 0; } }

	override void WorldTick()
	{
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
		if (who[i] != mo) { Clear(i, 0); Clear(i, 1); raw[i * 2] = (0, 0, 0); raw[i * 2 + 1] = (0, 0, 0); yaw[i] = mo.angle; turnHold[i] = 0; body[i] = bodyNow; turnStale[i * 2] = false; turnStale[i * 2 + 1] = false; turnDrop[i * 2] = 0; turnDrop[i * 2 + 1] = 0; fpOk[i] = false; }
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
			// the snap tic's hand that did not move waits for the frame that turns it (A SNAP TURN IS NOT A THROW)
			Vector3 q = f - bodyNow;
			// 2026-12-12 (combined rig check: RSQ Wheel's Hold Still hands a snap back the next tic, a second step the other
			// way): every step OWES one arrival. A step whose tic the hand moved pays an earlier step's debt if one is owed and
			// stays owed itself; each later move pays one and starts the history again, within TURN_WAIT.
			if (snapNow)
			{
				int owed = (turnStale[hi] && now <= turnTo[hi]) ? turnOwed[hi] : 0;
				owed++;
				if (f != raw[hi] && (q - prevQ[hi]).Length() >= RSQDGT_Throw.STILL_UNITS) owed--;
				turnOwed[hi] = clamp(owed, 0, 3);
				turnStale[hi] = owed > 0;
				turnQ[hi] = q; turnTo[hi] = now + RSQDGT_Throw.TURN_WAIT; turnDrop[hi] = 0;
			}
			else if (turnStale[hi])
			{
				if (now > turnTo[hi]) { turnStale[hi] = false; turnOwed[hi] = 0; }
				else if (f != raw[hi] && (q - turnQ[hi]).Length() >= RSQDGT_Throw.STILL_UNITS)
				{
					turnQ[hi] = q;
					if (--turnOwed[hi] <= 0) { turnStale[hi] = false; turnOwed[hi] = 0; }
					turnDrop[hi] = turning ? 0 : (sent ? 2 : 1);
				}
			}
			prevQ[hi] = q;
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
			// the stale snap's turn arriving: start again here (from the frames' offsets, which come by an event, the next one too:
			// the offset of the frame that moved the raw field may be the one after it)
			if (turnDrop[hi] > 0) { Clear(i, h); turnDrop[hi]--; }
			if (frameTurn) Clear(i, h);	// 2026-12-12: the frame turned both hands round the body (THE FRAME TURNING)
			int base = hi * N, k = head[hi];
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
		[m, v, a, f] = Scan(mo, h, true);
		return m, v, a, f;
	}
	double, Vector3 FastestAny(PlayerPawn mo, int h)
	{
		double m; Vector3 v; bool a, f;
		[m, v, a, f] = Scan(mo, h, false);
		return m, v;
	}

	// preferAhead: the fastest burst that went ahead, else the fastest of all; otherwise the fastest of all.
	// A BURST FROM A POSE THAT MAY HAVE COME LATE IS HELD TO ITS NEIGHBOURS (the rig, 2026-12-07: ShieldSaw at 30 frames a
	// second with the late copy read a 4.0 m/s swing as 5.44). A late pose right after a tic with no frame cannot be told
	// from a fresh one: it looks new, but it may be a tic older than its tic says, so a burst that starts on it can read 3
	// tics of motion as 2 (1.5x). Such a burst (its older sample came after a gap) counts no faster than NEIGHBOUR_SLACK
	// times the faster of its two neighbours (the bursts one sample newer and one older); every other burst counts as it
	// is, so a run with no gaps (a frame every tic) reads exactly as before.
	const NEIGHBOUR_SLACK = 1.05;	// (1.1 let a 2.0 m/s swing read 2.2 at 30 frames a second with the late copy: thrown)
	double, Vector3, bool, bool Scan(PlayerPawn mo, int h, bool preferAhead)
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
			if (tb <= 0 || now - tb > RSQDGT_Throw.WINDOW) break;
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
				ba.Push(fl > 0.000001 && v.x >= RSQDGT_Throw.AHEAD_COS * fl);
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
		if (!preferAhead || bestM <= 0) { bestM = anyM; best = any; }
		// back into the world: the body's yaw now, and the vertical squash put back for a map velocity
		double c = cos(mo.angle), s = sin(mo.angle);
		Vector3 w = (best.x * c - best.y * s, best.x * s + best.y * c, best.z / RSQDGT_Throw.Ps(mo));
		return bestM, w, ahead, st[base + head[hi]] == now;
	}
}
