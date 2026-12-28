// RS_ShieldSawQ -- the thrown disc.
//
// Launched from the synced hand velocity (every machine computes the same launch from the
// same pose history), spinning in the plane the wrist gave it (UseActorRoll), it visits up to
// ssq_locks targets painted while you held the shield (state.zs: the rings), then comes home
// along the breadcrumbs it dropped on the way out -- not through a wall, until Return Patience runs out and it
// goes through (ssq_home_patience) -- and either
// lands in the hand that is waiting for it (a catch), or goes to the shoulder it is mounted on, or away
// (2026-11-27, owner: "it does not live anywhere by default").
//
// What it does to what it hits, by SpawnHealth: fodder is bisected and ripped through, a
// mid-tier takes the disc and is ground for a while, a heavy turns it away.

class SSQ_Disc : Actor
{
	const BD22_FODDER = 250;	// ssq_bd22: sliced through at or under this spawn health
	const BD22_MID = 1200;		// ssq_bd22: stuck and grinding at or under this
	enum EPhase { PH_OUT = 0, PH_EMBED, PH_HOME }

	PlayerPawn thrower;
	int phase;
	Array<Actor> locks;
	int lockAt;
	Array<double> crumbX, crumbY, crumbZ;	// Array<Vector3> is not allowed
	int crumbAt;
	int embedTics;
	Actor embedIn;
	Vector3 embedOfs;
	double cruise;		// units/tic
	const FASTER = 1.3;	// [RS_ENGINE] see Launch
	Vector3 preVel;		// the velocity going into this tic's move: a wall bounce's normal is the change
	double revFrac;		// the throw's bonus, 0..1. Since 2026-11-27 how hard the arm swung (Launch); it was the rev
	int age;
	Actor trail;
	Array<Actor> marks;
	Actor lastHit;
	int homeTics;		// tics spent on the way back: past ssq_home_patience it stops asking the level's permission
	int lastHitTic;
	// GUN BONSAI MELEE UPGRADES (SSQ_Upg, read by name at the throw; all 0 without the patch)
	int ricLeft;		// Ricochet: walls it may still turn off toward a new target
	int ricPend;		// tics left to find one after a wall (at the wall itself it sees nothing)
	// RICOCHET THROWS (owner 2026-10-31): a wall between it and the next ringed target is bounced off, not the end of
	// the throw -- ssq_bounces of them a throw. Off a wall it flies straight a few tics (bounceHold), then turns to the
	// ringed target again as soon as it can see it; out of sight it keeps flying (and bouncing) for up to 2 s.
	int bounces, bounceHold, blind;
	int grinder;		// Meat Grinder
	int cleaver;		// Cleaver: the hit tiers rise
	int hungry;			// Hungry Blades: +1 a tic embedded
	int buzz;			// Buzzsaw Return: grinds what it passes on the way home
	int wallLv;			// Wall Bounces: walls added to ssq_bounces
	int huntLeft, hunter;	// Hunter's Return: swerves left on this trip home, and the level
	Actor huntT;
	Array<Actor> hunted;

	Default
	{
		Projectile;
		+RIPPER
		+NOGRAVITY
		+BOUNCEONWALLS
		+BOUNCEONCEILINGS
		+BOUNCEONFLOORS
		+NOBOUNCESOUND
		+HITTRACER
		+CANBOUNCEWATER
		+USEBOUNCESTATE
		BounceType "Hexen";
		// OFF WALLS, NEVER OFF BODIES (2026-12-24, measured on the rig). "Hexen" sets this flag too, and a missile of damage 0 that has it is BLOCKED by every solid body (p_map.cpp
		// PIT_CheckThing) before SpecialMissileHit is asked: the disc hit through the bounce code, and then stood against what it had ground, at full speed and going nowhere, until its
		// patience ran out: no second ring, seven seconds to come home. Without it every body is asked of SpecialMissileHit, which says pass
		-ALLOWBOUNCEONACTORS
		BounceFactor 0.9;
		WallBounceFactor 0.9;
		// NO BounceCount. `BounceCount 1` meant the first wall or floor touch EXPLODED the
		// missile before it could bounce (p_map.cpp:3646, p_mobj.cpp:1839 -> P_ExplodeMissile
		// clears MF_MISSILE): the Bounce state never ran, SpecialMissileHit never fired again,
		// and a throw that clipped a door frame hovered at its first lock doing nothing until
		// the 12 s cap, with the shield unavailable. The default is unlimited.
		Radius 10;
		Height 6;
		Speed 20;
		Damage 0;
		DamageType "Saw";
		RenderStyle "Normal";
		SeeSound "";
		DeathSound "";
	}

	States
	{
	Spawn:
		SSQF ABCDEFGHIJKLMNOP 1;
		Loop;
	Death:
		SSQF A 1;
		Loop;
	Bounce:
		// OUT: the first thing it hits turns it around. HOME: it just clipped a corner on the
		// breadcrumb path -- v0.6 did nothing here and left it grinding along the wall, which
		// is the return that never arrives. Drop the crumb it is fighting and aim at the next.
		SSQF A 0 { if (invoker.phase == PH_OUT) { if (!invoker.Ricochet() && !invoker.WallBounce()) { if (invoker.ricLeft > 0) invoker.ricPend = 4; else invoker.Home(); } } else if (invoker.phase == PH_HOME && invoker.crumbAt >= 0) invoker.crumbAt--; }
		Goto Spawn;
	}

	// WHICH WEAPON THREW IT. Gun Bonsai's VR patch reads a missile's master as the weapon that fired it,
	// so the disc's damage is paid to the ShieldSaw and not to whatever the other hand holds (measured:
	// it went to the main-hand saber, before). Nothing else reads the disc's master.
	void Claim(Weapon saw)
	{
		master = saw;
		if (!saw) return;
		ricLeft = SSQ_Upg.Lv(saw, "Ricochet");
		grinder = SSQ_Upg.Lv(saw, "MeatGrinder");
		hunter = SSQ_Upg.Lv(saw, "HuntersReturn");
		cleaver = SSQ_Upg.Lv(saw, "Cleaver");
		hungry = SSQ_Upg.Lv(saw, "HungryBlades");
		buzz = SSQ_Upg.Lv(saw, "BuzzsawReturn");
		wallLv = SSQ_Upg.Lv(saw, "WallBounces");
	}

	// LOCKSTEP (Gun Bonsai VR patch, GBOVR_TREES.md 4.3 Throw): without the patch a throw visits ssq_locks targets. Under
	// it the Locks row is what Lockstep 4 reaches, one fewer for each level not learned, never under 1 (default 5: a
	// throw starts at 1 lock and Lockstep 1-4 makes it 2-5). Locks off (0) stays off.
	static int WantLocks(PlayerPawn mo)
	{
		int want = ssq_locks;
		if (want <= 0 || !SSQ_Upg.On()) return max(want, 0);
		return max(1, want - 4 + min(SSQ_Upg.Lv(mo ? mo.FindInventory('SSQ_ShieldSaw') : null, "Lockstep"), 4));
	}

	// RICOCHET: the wall it just hit turns it toward a new target instead of home
	bool Ricochet()
	{
		if (ricLeft <= 0) return false;
		let t = NearestFoe(768.0);
		if (!t) return false;
		ricLeft--;
		locks.Insert(lockAt, t);
		Vector3 d = (t.pos + (0, 0, t.height * 0.5)) - pos;
		double l = d.Length();
		if (l > 1) vel = d / l * max(cruise, vel.Length());
		A_StartSound("ssq/bounce", CHAN_5);
		SSQ_FX.Sparks(self, pos, (0, 0, 1), 8);
		// its ring goes in at the same place as its lock (owner 11-10: rings matched to targets by position, so a pushed
		// ring took the next target's place): the clean-up below reads marks[i] as locks[i]
		let m = Spawn('SSQ_LockMark', t.pos + (0, 0, t.height + 8));
		if (m) m.tracer = t;
		if (lockAt <= marks.Size()) marks.Insert(lockAt, m); else marks.Push(m);
		return true;
	}

	// RICOCHET THROWS: off the wall the engine already turned it (Hexen bounce); keep its speed, fly on
	bool WallBounce()
	{
		if (bounces <= 0) return false;
		bounces--;
		bounceHold = 4;
		double vl = vel.Length();
		if (vl > 0.01) vel = vel / vl * max(cruise, vl);
		A_StartSound("ssq/bounce", CHAN_5);
		// OFF THE WALL, NOT STRAIGHT UP (Quest teardown 00 3.1): the engine already turned the velocity, and the turn
		// (after minus before) points straight out of the wall. Up only if there was no turn to read.
		Vector3 turn = vel - preVel;
		Vector3 n = turn.Length() > 0.5 ? turn.Unit() : (0, 0, 1);
		SSQ_FX.Sparks(self, pos + n * 2, n, 8);
		if (thrower && thrower.player && SSQ_Handler.UVI(thrower.player, 'ssq_debug', 0)) Console.Printf("SSQ: wall bounce at %.0f %.0f %.0f, sparks along %.2f %.2f %.2f", pos.x, pos.y, pos.z, n.x, n.y, n.z);
		return true;
	}

	// the nearest live enemy this disc can see, that it is not already headed for or just hit
	Actor NearestFoe(double r)
	{
		Actor best = null;
		double bd = r;
		let it = BlockThingsIterator.Create(self, r);
		while (it.Next())
		{
			let t = it.thing;
			if (!t || t == thrower || !t.bShootable || t.health <= 0 || !t.bIsMonster || t.bFriendly) continue;
			if (t == lastHit || t == embedIn) continue;
			if (lockAt < locks.Size() && locks.Find(t) >= lockAt && locks.Find(t) < locks.Size()) continue;
			double d = Distance3D(t);
			if (d >= bd || !CheckSight(t)) continue;
			bd = d;
			best = t;
		}
		return best;
	}

	// ---- launch -------------------------------------------------------------------
	const DISC_KG = 5.0;	// the disc's weight for the speed rule: 31/35 of the hand's x 3 (it was the Disc Weight row)
	// handMps / hv: the off trigger let-go's reading (state.zs ReleaseTick, SSQ_Throw.Read: the hand's velocity at the
	// release), real m/s and its world map velocity
	void Launch(PlayerPawn mo, SSQ_Pose pose, double handMps, Vector3 hv)
	{
		thrower = mo;
		// ONE STANDARD THROW (owner 2026-12-07): the throw's line the arm's motion (SSQ_Throw.Line), the hand's speed
		// x 3 x the weight factor (DISC_KG), never past 30 m/s, the run on top; a flying weapon: no gravity, and never slower
		// than SSQ_Throw.DISC_MIN. 2026-12-14 (HOLD AND RELEASE): the reading is the off trigger let-go's, not the stroke's peak.
		// HARDER THROW, MORE DAMAGE (owner 2026-11-27): the swing's bonus is the damage's only (CutDamage): none at the
		// slowest throw (RELEASE_MPS, 1.5 m/s), all of Rev Throw Bonus at 4.4 m/s (twice MIN_MPS, as before), a straight
		// line between
		revFrac = clamp((handMps - SSQ_Throw.RELEASE_MPS) / (2 * SSQ_Throw.MIN_MPS - SSQ_Throw.RELEASE_MPS), 0, 1);
		Vector3 line = SSQ_Throw.Line(mo, 1, hv);
		// [RS_ENGINE] the disc flies FASTER (1.3) times the series' throw (owner 2026-12-28: "it could be fly a little faster")
		Vector3 lv = SSQ_Throw.LaunchVel(mo, line, SSQ_Throw.LeaveMps(handMps, DISC_KG) * FASTER, false);
		double sp = max(lv.Length(), SSQ_Throw.DISC_MIN * FASTER);
		Vector3 dir = lv.Length() > 0.001 ? lv.Unit() : pose.F;
		SSQ_Throw.Log(mo, 1, "thrown", handMps, sp * TICRATE / SSQ_Throw.Vu());
		Vector3 aim = dir;	// the lock cone opens along the throw, not along the controller
		// LEAVE TOWARD THE FIRST RING. The steering blends only 22% of the wanted heading per
		// tic and renormalises to the launch speed, so it can never catch up with a target the
		// swing did not point at -- it loops instead, which is most of what reads as a weird
		// slow throw. If a lock is already ringed and is not behind the swing, the disc leaves
		// along it and the steering only has to correct for the target moving.
		let h = SSQ_Handler.Get();
		Array<Actor> shown;
		if (h) h.ShownLocks(mo.PlayerNumber(), shown);
		if (shown.Size() > 0 && shown[0])
		{
			Vector3 td = (shown[0].pos + (0, 0, shown[0].height * 0.5)) - pose.pos[0];
			double tl = td.Length();
			// IT CURVES IN (2026-11-25, ONE THROW's middle ground): a marked throw is the arm's swing (state.zs
			// ReleaseTick), so it leaves halfway between the arm's line and the mark and the steering below bends it the rest
			// of the way. It snapped straight at the mark, and a slow flick was boosted to a 2.5 m/s throw's speed: a shot.
			if (tl > 1 && ((td / tl) dot dir) > 0) dir = SSQ_Throw.Halfway(dir, td);
		}
		// the throw plane from the wrist: the disc's face is the plate's face
		Vector3 nrm = SSQ_Guard.PlateNormal(mo, pose);
		Begin(mo, dir, sp, SSQ_Hand.RollOf(dir, nrm) * ssq_roll_sign, aim);
	}

	void Begin(PlayerPawn mo, Vector3 dir, double sp, double roll, Vector3 aim)
	{
		// RICOCHET THROWS (the hand's Launch never set this before 11-02); WALL BOUNCES (Gun Bonsai VR patch) adds a wall a
		// level
		bounces = max(0, ssq_bounces) + wallLv; bounceHold = 0; blind = 0;
		target = mo;
		cruise = sp;
		vel = dir * sp;
		angle = atan2(dir.y, dir.x);
		pitch = -asin(clamp(dir.z, -1, 1));
		self.roll = roll;
		phase = PH_OUT;
		crumbX.Clear(); crumbY.Clear(); crumbZ.Clear();
		Crumb();
		FindLocks(mo, aim);
		trail = Spawn('SSQ_DiscTrail', pos);
		if (trail) { trail.target = self; trail.scale = scale; }
	}

	// targets in a cone from a point along an aim, nearest angle first, line of sight required.
	// Used every tic while the shield is held (SSQ_Handler.LocksTick: the markers you see) and
	// once more at launch, so what flies is what was shown.
	static void FindTargets(PlayerPawn mo, Vector3 from, Vector3 aim, out Array<Actor> found, double cone = -1)
	{
		found.Clear();
		int want = WantLocks(mo);	// LOCKSTEP (Gun Bonsai VR patch)
		if (want <= 0) return;
		if (cone < 0) cone = ssq_lock_cone;
		double range = ssq_lock_range;
		Array<Actor> cand; Array<double> score;
		// EVERY ACTOR IN THE LEVEL was being walked, every tic, to find things within 1200 units
		// of one hand. A blockmap iterator around the hand looks at the few sectors that can
		// possibly hold a candidate instead -- the owner's lightsaber does the same, and on a
		// Quest the difference is not academic.
		let it = BlockThingsIterator.CreateFromPos(from.x, from.y, from.z - range, range * 2.0, range, false);
		Actor t;
		while (it.Next())
		{
			t = it.thing;
			if (!t) continue;
			if (t == mo || !t.bShootable || t.health <= 0 || (!t.bIsMonster && !t.player)) continue;
			if (t.player && !deathmatch) continue;
			if (t.bFriendly && !deathmatch) continue;
			Vector3 d = t.pos + (0, 0, t.height * 0.5) - from;
			double dist = d.Length();
			if (dist > range || dist < 1) continue;
			double ang = acos(clamp((d / dist) dot aim, -1, 1));
			if (ang > cone) continue;
			if (!mo.CheckSight(t)) continue;
			double sc = ang + dist / range * 4.0;
			int k = 0;
			while (k < cand.Size() && score[k] <= sc) k++;
			cand.Insert(k, t); score.Insert(k, sc);
		}
		for (int i = 0; i < cand.Size() && i < want; i++) found.Push(cand[i]);
	}

	// the list at launch: what the player was shown while holding (SSQ_Handler), else a fresh
	// cone along the throw
	void FindLocks(PlayerPawn mo, Vector3 aim)
	{
		locks.Clear();
		lockAt = 0;
		let h = SSQ_Handler.Get();
		Array<Actor> shown;
		if (h) h.ShownLocks(mo.PlayerNumber(), shown);
		if (shown.Size() == 0) FindTargets(mo, pos, aim, shown, SSQ_Throw.CONE_DEG);	// nothing painted: the standard's cone
		for (int i = 0; i < shown.Size(); i++)
		{
			if (!shown[i] || shown[i].health <= 0) continue;
			locks.Push(shown[i]);
			let m = Spawn('SSQ_LockMark', shown[i].pos + (0, 0, shown[i].height + 8));
			if (m) m.tracer = shown[i];
			marks.Push(m);		// one for every lock, so the two lists never slip
		}
		if (locks.Size() > 0) A_StartSound("ssq/lock", CHAN_6);
	}

	Actor CurrentLock()
	{
		while (lockAt < locks.Size())
		{
			let t = locks[lockAt];
			if (t && t.health > 0) return t;
			lockAt++;
		}
		return null;
	}

	// ---- flight -------------------------------------------------------------------
	override void Tick()
	{
		if (IsFrozen()) return;
		age++;
		if (!thrower || thrower.health <= 0) { Home(); }
		// [RS_ENGINE] IT ALWAYS COMES BACK. After 12 seconds it was simply gone, Return to Hand or not. Now it turns for home there,
		// straight through whatever is in the way; still out 3 seconds later, it is in the hand.
		if (age > 35 * 15) { Done((ssq_catch ? 1 : 0) != 0); return; }
		if (age > 35 * 12) { Home(); huntLeft = 0; huntT = null; homeTics = max(homeTics, ssq_home_patience + 1); }

		if (phase == PH_OUT && ricPend > 0)
		{
			// RICOCHET: off the wall now, so it can see what to turn toward; nothing in 4 tics and it goes home
			if (Ricochet()) ricPend = 0;
			else if (--ricPend <= 0) Home();
		}
		if (phase == PH_OUT)
		{
			let t = CurrentLock();
			bool seeIt = t && bounceHold <= 0 && CheckSight(t);
			if (bounceHold > 0) bounceHold--;
			if (t && !seeIt) { if (++blind > 70) Home(); }
			else blind = 0;
			if (seeIt)
			{
				Vector3 d = (t.pos + (0, 0, t.height * 0.5)) - pos;
				double dist = d.Length();
				if (dist > 1)
				{
					// IT CAN BUILD SPEED. The steering renormalised to the launch speed every tic,
					// so a disc that left slowly stayed slow all the way round the room however
					// many targets it chained. Now it winds up toward ssq_cruise_max while it has
					// somewhere to be, at ssq_cruise_gain a tic, and a throw that starts gentle
					// still arrives like a saw.
					double gain = ssq_cruise_gain;
					double top = ssq_cruise_max;
					if (gain > 0 && cruise < top) cruise = min(top, cruise * (1.0 + gain));
					// ONE STANDARD THROW: it curves in at SSQ_Throw.TURN_DEG a tic at most (it blended 22% of the way a tic)
					double vl = vel.Length();
					Vector3 now = vl > 0.001 ? vel / vl : d / dist;
					vel = SSQ_Throw.Turn(now, d / dist, dist, radius + t.radius + cruise) * cruise;
				}
			}
			else if (!t && (locks.Size() == 0 ? age > 35 * 2 : age > 8)) Home();
			if (age % max(1, ssq_crumb_every) == 0) Crumb();
		}
		else if (phase == PH_EMBED)
		{
			// DONE GRINDING: on to the next lock if there is one, home only when there is not.
			// (It went home with locks still waiting -- a Cacodemon ground, two imps never
			// visited.)
			// ...or it stopped being there to grind: Champions' Dark Red, at 1 health, turns
			// unshootable and is moved to the far corner of the map until it gets up -- the disc
			// followed it there by SetOrigin.
			if (!embedIn || embedIn.health <= 0 || embedTics <= 0 || !embedIn.bShootable)
			{
				// MEAT GRINDER: a kill while stuck frees it at full speed, straight at the next lock --
				// or, from level 2, at the nearest new enemy when there is none
				bool killed = grinder > 0 && (!embedIn || embedIn.health <= 0);
				if (killed && !CurrentLock() && grinder >= 2)
				{
					let nt = NearestFoe(768.0);
					if (nt) locks.Insert(lockAt, nt);
				}
				let nl = CurrentLock();
				if (nl)
				{
					phase = PH_OUT;
					if (killed)
					{
						cruise = ssq_cruise_max;
						Vector3 d = (nl.pos + (0, 0, nl.height * 0.5)) - pos;
						double l = d.Length();
						if (l > 1) vel = d / l * cruise;
						A_StartSound("ssq/throw", CHAN_6);
					}
				}
				else Home();
			}
			else
			{
				SetOrigin(embedIn.pos + embedOfs, true);
				vel = (0, 0, 0);
				embedTics--;
				if (embedTics % 3 == 0)
				{
					embedIn.DamageMobj(self, thrower, int((ssq_embed_dps + hungry) * 3 * (grinder > 1 ? 1.0 + 0.25 * (grinder - 1) : 1.0)), 'Saw');
					A_StartSound("ssq/grind", CHAN_5, 0, 0.8);
					SSQ_FX.Sparks(self, pos, (0, 0, 1), 3);
				}
			}
		}
		else if (phase == PH_HOME)
		{
			homeTics++;
			// HUNTER'S RETURN: on the way home it swerves through what is near its path
			if (Hunt()) { preVel = vel; Super.Tick(); if (trail) trail.SetOrigin(pos, true); return; }
			// IT COMES BACK. EVERY TIME. A disc walking crumbs through a doorway it no longer
			// fits through used to bounce until the 12-second age cap dropped it on the floor.
			// Past ssq_home_patience the geometry stops being consulted: it flies straight to
			// the hand. Nothing else in the mod depends on it being solid on the way in.
			if (!bNOCLIP && homeTics > ssq_home_patience)
			{
				bNOCLIP = true;
				crumbAt = -1;
			}
			let h = SSQ_Handler.Get();
			int pnum = thrower ? thrower.PlayerNumber() : -1;
			Vector3 goal = (crumbAt >= 0 && crumbAt < crumbX.Size()) ? (crumbX[crumbAt], crumbY[crumbAt], crumbZ[crumbAt]) : (thrower ? thrower.pos + (0, 0, thrower.height * 0.5) : pos);
			Vector3 d = goal - pos;
			double dist = d.Length();
			double sp = ssq_return_speed;
			// a hand waiting for it catches it; else it flies to the shoulder it is mounted on, or (not mounted) to the
			// player, and goes away there (his middle, DiscHome; 2026-11-27)
			// THE CATCH READS THE WHOLE STEP, not the one point the disc sits on (rig check 2026-11-27 ShieldSaw #15): the
			// disc moves 22 units a tic against a 24-unit catch, and the last step ends it the moment it is within 26 units
			// of the body's middle, so a hand held still near the body was caught on one throw and missed on the next by
			// where the steps happened to fall ("disc home, away" with the hand at rest). The hand within the catch radius
			// of the line the disc flies this tic -- to the goal itself on the last step -- catches it.
			if (h && pnum >= 0 && (ssq_catch ? 1 : 0) != 0)   // the catch needs only the hand near the disc
			{
				let pose = h.PoseOf(pnum);
				Vector3 stepEnd = (dist <= sp * 1.2) ? (crumbAt >= 0 ? pos : goal) : pos + d / max(dist, 0.001) * sp;
				if (pose.Fresh(Level.maptime) && SegDist(pose.pos[0], pos, stepEnd) <= ssq_catch_radius)
				{ Done(true); return; }
			}
			if (dist <= sp * 1.2)
			{
				if (crumbAt >= 0) { crumbAt--; }
				// owner 2026-12-14: "just make it always return to hand" -- with Return to Hand on (default) it lands in the hand
				else { Done((ssq_catch ? 1 : 0) != 0); return; }
			}
			else vel = d / dist * sp;
			// shortcut: skip crumbs the disc can already see past
			if (crumbAt > 0 && thrower && CheckSight(thrower)) crumbAt = -1;
		}

		// the disc keeps its launch orientation; the mesh frames do the spinning
		preVel = vel;
		Super.Tick();
		if (trail) trail.SetOrigin(pos, true);
		for (int i = 0; i < marks.Size(); i++)
		{
			let m = marks[i];
			if (!m) continue;
			if (!m.tracer || m.tracer.health <= 0 || (i < lockAt)) { m.Destroy(); marks[i] = null; continue; }
			m.SetOrigin(m.tracer.pos + (0, 0, m.tracer.height + 8), true);
			m.angle += 9;
		}
	}

	void Home()
	{
		if (phase == PH_HOME) return;
		phase = PH_HOME;
		embedIn = null;
		homeTics = 0;
		crumbAt = crumbX.Size() - 1;
		huntLeft = hunter;
		huntT = null;
		hunted.Clear();
	}

	// HUNTER'S RETURN: while it has swerves left, pick an enemy within reach of where it is and fly
	// through it at the return speed; true while it is doing that (the way home waits)
	bool Hunt()
	{
		if (hunter <= 0) return false;
		if (huntT && (huntT.health <= 0 || huntT == lastHit && Level.maptime - lastHitTic < 2)) { hunted.Push(huntT); huntT = null; huntLeft--; }
		if (!huntT && huntLeft > 0 && (age % 4) == 0)
		{
			double r = 160.0 + 32.0 * hunter;
			Actor best = null;
			double bd = r;
			let it = BlockThingsIterator.Create(self, r);
			while (it.Next())
			{
				let t = it.thing;
				if (!t || t == thrower || !t.bShootable || t.health <= 0 || !t.bIsMonster || t.bFriendly) continue;
				if (hunted.Find(t) < hunted.Size()) continue;
				double d = Distance3D(t);
				if (d >= bd || !CheckSight(t)) continue;
				bd = d;
				best = t;
			}
			huntT = best;
		}
		if (!huntT) return false;
		Vector3 d = (huntT.pos + (0, 0, huntT.height * 0.5)) - pos;
		double l = d.Length();
		if (l > 1) vel = d / l * ssq_return_speed;
		if (homeTics > 140) { huntT = null; huntLeft = 0; return false; }	// never at the cost of coming home
		return true;
	}

	void Crumb() { crumbX.Push(pos.x); crumbY.Push(pos.y); crumbZ.Push(pos.z); }

	// how far point q is from the segment a-b
	static double SegDist(Vector3 q, Vector3 a, Vector3 b)
	{
		Vector3 ab = b - a;
		double l2 = ab dot ab;
		if (l2 < 0.000001) return (q - a).Length();
		double t = clamp(((q - a) dot ab) / l2, 0.0, 1.0);
		return (q - (a + ab * t)).Length();
	}

	void Recall() { Home(); }

	// home: caught, or not (to the shoulder when mounted, else away: SSQ_Handler.DiscHome)
	void Done(bool caught)
	{
		let h = SSQ_Handler.Get();
		if (h && thrower) h.DiscHome(thrower.PlayerNumber(), caught);
		if (trail) trail.Destroy();
		for (int i = 0; i < marks.Size(); i++) if (marks[i]) marks[i].Destroy();
		Destroy();
	}

	// ---- hitting ------------------------------------------------------------------
	override int SpecialMissileHit(Actor victim)
	{
		if (!victim || victim == thrower || victim == embedIn) return 1;
		if (victim == target) return 1;
		if (!victim.bShootable || victim.health <= 0) return 1;
		if (victim.player && !deathmatch) return 1;
		// 2026-12-12 code read: allies too, as the rings, Wedge and Hunt already skip them -- a throw crossing a friendly
		// marine cut it in two or embedded and ground it
		if (victim.bFriendly && !deathmatch) return 1;
		if (victim == lastHit && Level.maptime - lastHitTic < 6) return 1;
		lastHit = victim; lastHitTic = Level.maptime;
		// BUZZSAW RETURN (Gun Bonsai VR patch): on the way home, a share of a grind hit to each body it passes, on top of
		// what the hit itself does
		if (phase == PH_HOME && buzz > 0 && thrower)
		{
			int bz = int(SSQ_Guard.GrindDamage(thrower) * SSQ_Upg.Num("BuzzsawReturn.share", buzz, 0) + 0.5);
			if (bz > 0)
			{
				SSQ_Upg.Touch("buzz.return", thrower, victim);
				victim.DamageMobj(self, thrower, bz, 'Saw');
				if (!victim || victim.health <= 0) return 1;
			}
		}

		double scale = ssq_cut_damage * (1.0 + revFrac * ssq_rev_throw_bonus);	// the swing's damage bonus (Launch)
		int base = int((24 + random(0, 20)) * scale);
		int sh = TierHealth(victim);
		bool tiers = (ssq_tiers ? 1 : 0) != 0;
		int fodder = ssq_tier_fodder;
		int mid = ssq_tier_mid;
		// BRUTAL DOOM v22 MONSTERS (ssq_bd22): its monsters are tougher than Doom's (measured on
		// brutal22test6, spawn health: zombie and shotgunner 40, imp and chaingunner 80, lost
		// soul 100, demon 200, revenant 250, cacodemon 400, hell knight 500, mancubus 600,
		// archvile 700, arachnotron 750, baron 1200, spider 4000, cyberdemon 5000), so on the
		// vanilla limits nearly everything from an imp up stopped the disc. With it on: sliced
		// through up to 250 (up to the revenant), stuck and grinding up to 1200 (to the baron),
		// glancing off past that.
		if ((ssq_bd22 ? 1 : 0) != 0) { fodder = BD22_FODDER; mid = BD22_MID; }
		// CLEAVER (Gun Bonsai VR patch): the tiers rise by the same share whichever tiers are in force
		int fodder0 = fodder, mid0 = mid;
		if (cleaver > 0)
		{
			fodder = int(fodder * SSQ_Upg.Num("Cleaver.fodder", cleaver, 1.0));
			mid = int(mid * SSQ_Upg.Num("Cleaver.mid", cleaver, 1.0));
		}
		int ring = RingOf(victim);

		// NOT THROUGH A BUDDHA: the bisect is DMG_FORCED, which the engine lets past a monster's BUDDHA
		// (p_interaction.cpp: the monster buddha test is skipped for DMG_FORCED). Champions' Dark Red
		// (it plays dead at 1 health and gets up) and the Undying mutation (kill its heart first) are
		// buddha on purpose; they take the grind or the glance instead, ordinary damage.
		// 2026-12-12 code read: nor through INVULNERABLE or NODAMAGE, which DMG_FORCED also skips: one disc gibbed
		// RSQ Monsters' EX white-soul orbiters (+INVULNERABLE, 80 health) and any small monster's scripted immortal phase.
		// They fall through to the grind or the glance, whose ordinary damage the engine refuses as it should.
		if (tiers && !victim.bBoss && !victim.bBuddha && !victim.bInvulnerable && !victim.bNoDamage && sh <= fodder)
		{
			// bisect: past the gib threshold every time. GetGibHealth(), never the GibHealth field: the field is a
			// sentinel unless a class sets it, and abs() of it made this sum smaller than base -- measured 11-02, a
			// 60-health imp took 42 and lived, so nothing was ever cut in two
			int gib = max(victim.health - victim.GetGibHealth() + 1, base);
			bool ne = victim.bNoExtremeDeath;
			victim.bNoExtremeDeath = false;
			if (sh > fodder0) SSQ_Upg.Touch("cleave.saw", thrower, victim);	// cut in two only because of Cleaver
			victim.DamageMobj(self, thrower, gib, 'Saw', DMG_FORCED);
			if (victim && victim.health > 0) victim.bNoExtremeDeath = ne;
			A_StartSound("ssq/hit", CHAN_5);
			SSQ_FX.Sparks(self, pos, (0, 0, 1), 6);
			Next(ring);
			return 1;
		}
		if (tiers && !victim.bBoss && sh <= mid && phase == PH_OUT)
		{
			if (sh > mid0) SSQ_Upg.Touch("cleave.saw", thrower, victim);	// ground only because of Cleaver
			victim.DamageMobj(self, thrower, base, 'Saw');
			if (victim && victim.health > 0)
			{
				phase = PH_EMBED;
				embedIn = victim;
				embedOfs = pos - victim.pos;
				embedTics = ssq_embed_tics;
				A_StartSound("ssq/hit", CHAN_5);
				Next(ring);
				return 1;
			}
			Next(ring);
			return 1;
		}
		// heavy, or tiers off: a glance
		int dmg = tiers ? int(base * ssq_glance_scale) : base;
		victim.DamageMobj(self, thrower, max(1, dmg), 'Saw');
		A_StartSound("ssq/bounce", CHAN_5);
		SSQ_FX.Sparks(self, pos, (0, 0, 1), 8);
		if (tiers)
		{
			Vector3 away = (pos - (victim.pos + (0, 0, victim.height * 0.5))).Unit();
			vel = away * cruise;
		}
		// ON TO THE NEXT LOCK either way. With Hit Tiers off this was inside the tiers branch,
		// so a multi-lock throw kept hitting lock 0 and never moved on.
		// Next() homes when the last lock is done; a free throw (no locks) flies on.
		Next(ring);
		return 1;
	}

	// THE HEALTH IT HAS TO LOSE, for the tiers: never less than the class's spawn health (a hurt
	// baron still turns the disc), but more when it has more. Champions raise StartHealth themselves
	// (their controller, once set up); LegenDoom Lite's legendaries do not: its ACS sets health to
	// spawn health x LD_legendaryhealth / 100 (300 %, LD_legendaryhealthboss for a boss), and at half
	// of that refills it once and transforms (LEGNDLIB.acs LDMonsterInit). Measured before this: a
	// legendary Brutal Doom imp (spawn health 80, health 240, a second 240 to come) was "fodder" and
	// the disc killed it outright, its whole second life skipped. So an untransformed legendary
	// counts the refill too. Read by name; 0 when LegenDoom Lite is not loaded.
	static int TierHealth(Actor v)
	{
		int sh = max(v.SpawnHealth(), v.health);
		String tk = "LDLegendaryMonsterToken", tr = "LDLegendaryMonsterTransformed";
		class<Inventory> ct = tk, cr = tr;
		// LegenDoom 3.0 (full) with "Legendary Monsters: Disabled" (LD_legendarymonsters 0) gives a legendary no health
		// and no transform (LEGENDMON.acs LDMonsterInit): no refill to count. LegenDoom Lite 4.2 has no such cvar (unchanged)
		let ldon = SSQ_CvKeep.Find('LD_legendarymonsters');
		if (ct && v.FindInventory(ct) && !(cr && v.FindInventory(cr)) && !(ldon && ldon.GetInt() == 0))
		{
			let cv = SSQ_CvKeep.Find(v.bBoss ? 'LD_legendaryhealthboss' : 'LD_legendaryhealth');
			int pct = cv ? cv.GetInt() : 300;
			// a miniboss RSQ Miniboss made legendary with its "LegenDoom: Best Health" on got the HIGHER of the two:
			// RSQMB_Service "bossfor" "ldhealth", by name (nothing links; without RSQ Miniboss, bBoss alone)
			Name wn = 'RSQMB_Ward';
			class<Inventory> wc = wn;
			if (!v.bBoss && wc && v.FindInventory(wc))
			{
				let sv = SSQ_Lookup.Find("RSQMB_Service").Next();
				if (sv && sv.GetInt("bossfor", "ldhealth", 0, 0, v) == 1) { let cb = SSQ_CvKeep.Find('LD_legendaryhealthboss'); pct = max(pct, cb ? cb.GetInt() : 200); }
			}
			sh += v.SpawnHealth() * (pct / 100);      // the ACS's own integer arithmetic
		}
		return sh;
	}

	// [RS_ENGINE] WHICH RING THIS BODY WEARS, of those still to be visited; -1 none
	int RingOf(Actor victim)
	{
		for (int k = lockAt; k < locks.Size(); k++) if (locks[k] == victim) return k;
		return -1;
	}

	// ONE BODY HIT, ONE RING DONE: ITS OWN. It ticked off the ring it was flying to whichever ringed body it hit, so clipping the
	// third on the way to the first left the first out and went to the third twice.
	void Next(int ring)
	{
		if (ring == lockAt) lockAt++;
		else if (ring > lockAt && ring < locks.Size())
		{
			locks.Delete(ring);
			if (ring < marks.Size()) { if (marks[ring]) marks[ring].Destroy(); marks.Delete(ring); }	// the marks stand in the locks' order
		}
		// the last lock is done: home. A free throw (no locks) flies on until a wall or its time
		if (phase == PH_OUT && locks.Size() > 0 && !CurrentLock()) Home();
	}
}

class SSQ_DiscTrail : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		RenderStyle "Add";
		Alpha 0.6;
	}
	States
	{
	Spawn:
		SSQF A 1 { if (target) { angle = target.angle; pitch = target.pitch; roll = target.roll; } else Destroy(); }
		Loop;
	}
}

// THE MARK OVER A LOCKED TARGET: the series' shared lock diamond (owner-approved, 2026-11-02), a GREEN outer ring
// round a WHITE centre, 48x48, four frames (sprites SSQR = the ring, SSQC = the centre; ShieldSaw's own lumps, so no
// two mods share one and neither cares which loads first). The ring is white art drawn AddShaded in green (so
// the ring stays apart from the white centre); the centre is a second actor, drawn Add, unshaded, that follows the
// ring's place, size, frame, alpha and visibility every tic. The two never overlap (no pixel is in both pictures).
// It billboards and does not turn with the world -- a diamond seen edge-on is nothing.
class SSQ_LockMark : Actor
{
	const GREEN = 0x20FF40;
	Actor centre;
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
		RenderStyle "AddShaded";
		Alpha 0.95;
		// the size the art was drawn for: it is a 48x48 picture, drawn at 0.35. The rank multipliers in LocksTick
		// are around THIS, not around 1.
		Scale 0.35;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		SetShade(GREEN);
		Follow();
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		Follow();
	}
	// the centre takes the ring's place and look. Movers set the ring's place before it ticks (LocksTick in
	// WorldTick) or after (the disc's own Tick); either way the centre is at most a tic behind, then caught up.
	void Follow()
	{
		if (!centre) centre = Spawn('SSQ_LockCentre', pos);
		if (!centre) return;
		if (centre.pos != pos) centre.SetOrigin(pos, true);
		centre.scale = scale;
		centre.alpha = alpha;
		centre.frame = frame;
		centre.bInvisible = bInvisible;
	}
	override void OnDestroy()
	{
		if (centre) centre.Destroy();
		Super.OnDestroy();
	}
	States
	{
	Spawn:
		SSQR ABCD 3 Bright;
		Loop;
	}
}

// the white centre of the lock diamond: posed by its SSQ_LockMark every tic, never on its own
class SSQ_LockCentre : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.95;
		Scale 0.35;
	}
	States
	{
	Spawn:
		SSQC A -1 Bright;	// the frame letter is copied from the ring every tic
		Stop;
	}
}
