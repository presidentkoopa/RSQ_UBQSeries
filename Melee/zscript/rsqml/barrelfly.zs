// barrelfly.zs -- THE LAUNCHED BARREL (owner 2026-11-12 05:11: "gun butt shove needs to send barrels flyin like our
// uppercut does. also our uppercut is bullshit it is supposed to send barrels flying. and we may as well have it trigger
// contextual slo mo ... (say 3 seconds or explosion, whichever happens first) and we want them to move at a good bit of
// speed in the air with a nice tumble, even in slowmo ... just have it be sent to the closest enemy").
//
// An uppercut into a barrel, or a gun-butt shove into one (Barrel Launch, rsqml_barrel_launch, on): the barrel is taken
// out of the map and this flies in its place -- the barrel's own sprite, tumbling -- to the monster that hand has painted
// (until 2026-11-27: the nearest living monster the barrel could see), on a low fast arc that leans after it as it moves.
// With none painted it goes where you hit it. It goes off on the first monster, wall, floor or ceiling it meets, or after LIFE: the barrel's own class is
// put back there and blown up with you as the one who did it, so the blast, its damage, its look and your kills are the
// barrel's own (Brutal Doom's, RSQ Grenade's dressing, RSQ Score's Field Goal).
// IN SLOW MOTION IT IS NOT SLOWED: RSQ SlowMo leaves every actor whose class starts "rsq" in real time (its clock.zs
// RealTime), and this is one. The launch asks RSQ SlowMo for a game slow of up to SLOW_MS ("start.barrel", its own
// switch: Barrel Launch Slow-Mo, rsqml_barrel_slowmo, on) and ends it when the barrel goes off ("stop").
// RSQ Distance Grab's Barrel Lock-On, when it holds a lock, still takes an uppercut's barrel to the lock as before.
// Code and one rig run (design/HANDOFF_SESSION_2026-11-12.md).
// 2026-11-27 (owner: "throwing barrels is still all wrong ... can triggers do targeting for barrel throwing or barrel
// punching"): THE TARGET IS THE ONE THE TRIGGER PAINTED, no longer the nearest monster. While the hand that launches it
// is held as a fist (or holds the gun) with its fire held, the monster nearest that hand's aim line is painted
// (gloves.zs PaintTick; nothing is drawn: the ring was removed 2026-11-28) and the barrel flies to it. With nothing painted it flies the
// way it was hit. The speed, the tumble, when it goes off, whose blast it is and the slow motion are as they were.
// 2026-11-27 (owner: "i feel like melee should have throwing barrels, they have punching barrels and gun-butt-shove
// barrels and pistol-whip-to-launch-barrels??"): SENDING A BARREL AT A MONSTER IS ONE THING, THIS ONE. Launch is now
// also called for a barrel thrown from the hand (RSQ Distance Grab carries it and asks RSQML_Service "barrel.throw",
// service.zs; how "throw") and for a pistol whip or a butt strike that meets one (club.zs Strike; how "pistol whip" /
// "butt strike"). All fly the same. Only the launch's own sound differs (below).
// 2026-12-12 (owner: "Barrel throwing was never satisfying, it was hard to get an idea of where I was going to end up
// throwing it. Our punch hook or uppercut never reliably launched a barrel. I'd love a new solution to this"; his picks:
// point and pull the trigger, any blow launches a floor barrel at what you look at, a landing ring and a target word):
// LaunchTo, below, is the new launch (barrelaim.zs RSQML_BarrelAim decides the target and draws the ring). It goes
// WHERE THE RING IS: onto a monster it is GUIDED (solved each tic onto the monster's middle, so it lands every time),
// onto a point (the floor, a wall, a ceiling) it is a solved lob that reaches that point exactly. The flier, its
// tumble, how it goes off, whose blast it is, the slow motion and the map's hold on the barrel are Launch's own
// (Make and Away, shared). Launch (the painted target, the way it was hit) stays for the old rows (Point And Throw
// Barrels / Any Blow Launches Barrels off) and RSQ Distance Grab's "barrel.throw".
class RSQML_FlyingBarrel : Actor
{
	const SPEED = 28.0;        // map units a tic along the floor (about 29 m/s)
	const GRAV = 0.5;          // its own fall, a tic
	const REACH = 1536.0;      // how far a monster may be to be sent to (since 2026-11-27: to be painted, from the hand)
	const LIFE = 105;          // 3 s
	const SPIN = 24.0;         // the tumble, degrees a tic
	const SLOW_MS = 3000;
	const THROW_MORE = 2.5; const THROW_LEAST = 12.0; const THROW_MOST = 30.0;      // a hand's throw, map units a tic (Launch)

	class<Actor> cls;
	bool thrown;			// a hand throw's (Launch speed): no lean, its own arc
	double fallRate;		// its fall a tic (GRAV; a hand throw's FALL_GRAVITY)
	PlayerPawn by;
	Actor aim;
	int born;
	// 2026-12-12 code read: the map's hold on the barrel (its TID, thing special, args and activation type). They were lost with
	// the original (Destroy is no death, so its special never ran) and the barrel put back in Boom was a fresh one: a
	// barrel that opened a door on death, or one an ACS ThingCount waited on, could soft-lock a scripted map. This flier
	// carries the TID in flight (a script counting it still sees it), and Boom hands all of it to the barrel it blows up,
	// before the damage, so the engine's own death handling runs the special with you as the activator.
	int keepTid, keepSpecial, keepActivation;
	int keepArgs[5];
	// 2026-12-12 (LaunchTo): guided onto aim, the tics left to reach it, and the most tics it may fly
	bool guided;
	int left, lifeT;
	const LOB_K = 0.05;        // LaunchTo's lob: its top this share of the distance above the straight line ...
	const LOB_MIN = 6.0;       // ... at least this (map units) ...
	const LOB_MAX = 40.0;      // ... at most this: fast and fairly flat, as Launch's

	Default
	{
		Radius 10;
		Height 32;
		+NOINTERACTION
		+NOGRAVITY
		+NOBLOCKMAP
		+DONTSPLASH
		+NOTELEPORT
		+ROLLSPRITE
		+ROLLCENTER
		+INTERPOLATEANGLES
	}
	States { Spawn: TNT1 A -1; Stop; }

	// A LITTLE HELP (2027-01-01): the monster a hand throw was nearly at, by its way across the floor alone (an arm throws high or low and means the same one). Half again the cone a blow's target has, since an arm is no
	// gun barrel; the same row, Barrel Aim Cone, sets both, and at its least there is next to none. Of two the one nearer the line; the speed is the arm's, made enough to get there (Launch)
	static Actor NearlyInLine(PlayerPawn pmo, Vector3 from, Vector3 dir)
	{
		if (dir.xy.Length() < 0.05) return null;               // straight up or down: nobody is meant
		Vector2 way = dir.xy.Unit();
		double bestA = RSQML_BarrelAim.ConeDeg() * 1.5;
		Actor best = null;
		let it = BlockThingsIterator.CreateFromPos(from.x, from.y, from.z - REACH, 2 * REACH, REACH, false);
		while (it.Next())
		{
			let a = it.thing;
			if (!RSQML.IsFoe(pmo, a) || a.bDORMANT) continue;
			Vector2 to = a.pos.xy - from.xy;
			double d = to.Length();
			if (d < 1 || d > REACH) continue;
			double off = max(0.0, acos(clamp((to / d) dot way, -1.0, 1.0)) - atan(a.radius / d));
			if (off >= bestA || !pmo.CheckSight(a, SF_IGNOREVISIBILITY)) continue;
			best = a; bestA = off;
		}
		return best;
	}

	// the flier in the barrel's place: its look, its size and the map's hold on it (2026-12-12: shared by Launch and LaunchTo)
	static RSQML_FlyingBarrel Make(PlayerPawn pmo, Actor b, Actor t)
	{
		let f = RSQML_FlyingBarrel(Actor.Spawn("RSQML_FlyingBarrel", b.pos + (0, 0, 12), NO_REPLACE));
		if (!f) return null;
		f.cls = b.GetClass(); f.by = pmo; f.aim = t; f.born = level.maptime; f.fallRate = GRAV;
		f.sprite = b.sprite; f.frame = b.frame; f.scale = b.scale; f.Translation = b.Translation;
		f.A_SetSize(b.radius, b.height);
		f.angle = b.angle;
		f.keepTid = b.tid; f.keepSpecial = b.special; f.keepActivation = b.activationtype;
		for (int k = 0; k < 5; k++) f.keepArgs[k] = b.args[k];
		return f;
	}

	// barrel b, hit by pmo's hand (0 main, 1 off) toward dir (map units, used when that hand has painted no monster).
	// False: not launched. (2026-11-27: Nearest(), "the nearest living monster the barrel sees", is gone.)
	// speed: a hand THROW's own speed (map units a tic; ONE STANDARD THROW, 2026-12-07: "hand-thrown barrel follows the
	// arm"): it flies the way and as fast as it was thrown, falling at 0.35 of Doom's gravity, and painted it is given an arc
	// onto the monster at that speed (it does not lean after it). 0: a punch, a shove or a whip, at SPEED as before.
	static bool Launch(PlayerPawn pmo, Actor b, Vector3 dir, String how, int hand, double speed = 0)
	{
		if (!pmo || !b || b.health <= 0) return false;
		Actor t = RSQML_Gloves.Painted(pmo, hand);
		let f = Make(pmo, b, t);
		if (!f) return false;
		Vector3 from = f.pos;
		if (speed > 0)
		{
			f.thrown = true;
			f.fallRate = RSQML_Throw.FALL_GRAVITY;
			if (!t) { t = NearlyInLine(pmo, from, dir); f.aim = t; }
			// A BARREL IS THROWN LIKE A BARREL OUGHT TO BE (2027-01-01): an arm gives one of its weight 5 units a tic, and it dropped at his feet ("it was always kinda jank"). The arm still says how hard, between a
			// toss and nearly a punch's launch; and a monster it is meant for is reached, if it can be at all
			speed = clamp(speed * THROW_MORE, THROW_LEAST, THROW_MOST);
			if (t) speed = clamp(sqrt(f.fallRate * ((t.pos.xy - from.xy).Length() + 64)) * 1.1, speed, THROW_MOST);
			if (t) f.vel = RSQML_Throw.ArcOnto(pmo, from, t.pos + (0, 0, t.height * 0.5), speed, f.fallRate);
			else f.vel = (dir.Length() > 0.0001 ? dir.Unit() : (cos(pmo.angle), sin(pmo.angle), 0)) * speed;
		}
		else if (t)
		{
			Vector3 to = t.pos + (0, 0, t.height * 0.5) - from;
			double d = max(1.0, to.xy.Length());
			double tics = max(4.0, d / SPEED);
			f.vel.xy = to.xy / tics;
			f.vel.z = (to.z + 0.5 * GRAV * tics * tics) / tics;
		}
		else
		{
			Vector2 h = dir.xy.Length() > 0.01 ? dir.xy.Unit() : (cos(pmo.angle), sin(pmo.angle));
			f.vel.xy = h * SPEED;
			f.vel.z = 5.0;
		}
		if (RSQML.Debug() > 0)
			Console.Printf("RSQML barrel launch (%s): %s -> %s, vel (%.1f %.1f %.1f)", how, b.GetClassName(), t ? String.Format("the painted %s at %.0f units", t.GetClassName(), b.Distance3D(t)) : "nothing painted: the way it was hit", f.vel.x, f.vel.y, f.vel.z);
		Away(pmo, f, b, from, how, hand);
		return true;
	}

	// 2026-12-12 (owner: "I'd love a new solution to this"): THE LAUNCH TO THE RING (barrelaim.zs). mon: the monster the
	// ring is on (guided onto it); else at: the point the ring marks (the floor, a wall, a ceiling, or the floor under the
	// end of the aim). False: not launched.
	static bool LaunchTo(PlayerPawn pmo, Actor b, Actor mon, Vector3 at, String how, int hand)
	{
		if (!pmo || !b || b.health <= 0) return false;
		if (mon && mon.health <= 0) mon = null;
		let f = Make(pmo, b, mon);
		if (!f) return false;
		Vector3 from = f.pos;
		Vector3 goal = mon ? mon.pos + (0, 0, mon.height * 0.5) : at;
		f.guided = mon != null;
		f.Solve(goal, true);
		f.lifeT = max(LIFE, f.left + 35);
		if (RSQML.Debug() > 0)
			Console.Printf("RSQML barrel launch (%s): %s -> %s at (%.0f %.0f %.0f), %d tics, fall %.2f, vel (%.1f %.1f %.1f)", how, b.GetClassName(),
				mon ? String.Format("the ringed %s", mon.GetClassName()) : "the ring's point", goal.x, goal.y, goal.z, f.left, f.fallRate, f.vel.x, f.vel.y, f.vel.z);
		Away(pmo, f, b, from, how, hand);
		return true;
	}

	// the velocity that puts the flier's middle on goal in `left` tics under its own fall (Tick: the fall, then the move,
	// so after n tics it has risen n vz - g n (n + 1) / 2). first: the tics and the fall are chosen (SPEED along the floor,
	// a lob LOB_K of the way up); after that (guided) the fall is kept and the tics count down, so a still monster is met
	// on the very arc the first tic chose and a moving one is followed.
	void Solve(Vector3 goal, bool first)
	{
		Vector3 to = goal - (pos + (0, 0, height * 0.5));
		double d = to.xy.Length();
		if (first)
		{
			left = max(4, int(ceil(d / SPEED)));
			double lob = clamp(d * LOB_K, LOB_MIN, LOB_MAX);
			fallRate = clamp(8.0 * lob / (left * left), 0.05, 1.5);
		}
		int n = max(1, left);
		vel.xy = to.xy / n;
		vel.z = (to.z + fallRate * n * (n + 1) * 0.5) / n;
	}

	// the barrel leaves the map and the flier is in its place: the launch's dust, its sound and the slow motion
	// (2026-12-12: shared by Launch and LaunchTo, as Launch did it)
	static void Away(PlayerPawn pmo, RSQML_FlyingBarrel f, Actor b, Vector3 from, String how, int hand)
	{
		b.bSHOOTABLE = false; b.bSOLID = false;
		b.Destroy();
		if (f.keepTid != 0) f.ChangeTid(f.keepTid);   // after the original is gone (2026-12-12 code read, above)
		// 2026-11-27 (owner: "melee should have throwing barrels"): a THROW hit nothing, so no dust off the floor and no
		// hit sound (rule chosen here; RSQ Distance Grab plays its own throw whoosh); a PISTOL WHIP's launch is the whip's
		// sound (rsqml/whip, club.zs), the butt strike's the shove's as before
		// 2026-12-12: the trigger's throw ("point throw") is a throw too; a jab's or a hook's launch is that punch's sound;
		// a blow another mod asked for (RSQML_Service "barrel.struck": the whip's lash, BD22 VR's axe) plays its own sound
		bool isThrow = how == "throw" || how == "point throw";
		bool theirs = how.Left(5) == "mod: ";
		if (!isThrow) RSQML_Spark.Dust(from - (0, 0, 8));
		// the owner's sounds (2026-11-16): an uppercut's launch is the uppercut's, a gun-butt shove's the shove's
		if (how == "uppercut") RSQML_Gloves.HitSound(pmo, 0, RSQML_Gloves.PK_UPPER);
		else if (how == "jab") RSQML_Gloves.HitSound(pmo, hand, RSQML_Gloves.PK_JAB);
		else if (how == "hook") RSQML_Gloves.HitSound(pmo, hand, RSQML_Gloves.PK_HOOK);
		else if (how == "pistol whip")
		{
			pmo.A_StartSound("rsqml/whip", CHAN_AUTO, CHANF_OVERLAP, 1.0);
			if (RSQML.Debug() > 0) Console.Printf("RSQML sound t%d: whip (a barrel)", level.maptime);
		}
		else if (!isThrow && !theirs)
		{
			pmo.A_StartSound("rsqml/buttshove", CHAN_AUTO, 0, 1.0);
			if (RSQML.Debug() > 0) Console.Printf("RSQML sound t%d: buttshove (a barrel)", level.maptime);
		}
		if (RSQML.MV((rsqml_barrel_slowmo ? 1 : 0)) != 0)
		{
			let sm = RSQML.Svc("RSQSM_Service");
			if (sm) sm.GetInt("start.barrel", "", SLOW_MS, 0);
		}
	}

	override void Tick()
	{
		if (isFrozen()) return;
		if (!by || !cls) { Destroy(); return; }
		// 2026-12-12 (LaunchTo): GUIDED onto its monster, the arc solved again each tic with the tics left (Solve)
		if (guided)
		{
			if (aim && aim.health > 0) Solve(aim.pos + (0, 0, aim.height * 0.5), false);
			if (left > 1) left--;
		}
		// it leans after its monster (the speed along the floor kept)
		else if (aim && aim.health > 0 && !thrown)
		{
			Vector2 to = aim.pos.xy - pos.xy;
			double d = to.Length(), sp = vel.xy.Length();
			if (d > 1 && sp > 0.5) { Vector2 w = vel.xy * 0.7 + to / d * sp * 0.3; if (w.Length() > 0.01) vel.xy = w.Unit() * sp; }
		}
		vel.z -= fallRate;
		double len = vel.Length();
		FLineTraceData lt;
		if (len > 0.01 && LineTrace(VectorAngle(vel.x, vel.y), len + radius, -atan2(vel.z, max(0.001, vel.xy.Length())), TRF_THRUACTORS, height * 0.5, 0, 0, lt)
			&& lt.HitType != FLineTraceData.TRACE_HitNone)
		{
			Vector3 at = lt.HitLocation - vel / len * radius;
			SetOrigin((at.x, at.y, max(at.z - height * 0.5, floorz)), true);
			Boom("a wall, the floor or the ceiling");
			return;
		}
		SetOrigin(pos + vel, true);
		roll += SPIN;
		let it = BlockThingsIterator.Create(self, radius + 64);
		while (it.Next())
		{
			let a = it.thing;
			if (!a || a.health <= 0 || !RSQML.IsFoe(by, a)) continue;
			if ((a.pos.xy - pos.xy).Length() > radius + a.radius + 6) continue;
			if (pos.z > a.pos.z + a.height + 6 || pos.z + height < a.pos.z - 6) continue;
			Boom(String.Format("%s", a.GetClassName()));
			return;
		}
		if (level.maptime - born > (lifeT > 0 ? lifeT : LIFE)) Boom("its time");
	}

	void Boom(String why)
	{
		let b = Actor.Spawn(cls, pos, NO_REPLACE);
		if (RSQML.Debug() > 0) Console.Printf("RSQML barrel goes off on %s after %d tics at (%.0f %.0f %.0f)", why, level.maptime - born, pos.x, pos.y, pos.z);
		if (keepTid != 0) ChangeTid(0);
		if (b)
		{
			// the map's TID, special and args go onto the barrel that dies (2026-12-12 code read, see keepTid)
			if (keepTid != 0) b.ChangeTid(keepTid);
			b.special = keepSpecial; b.activationtype = keepActivation;
			for (int k = 0; k < 5; k++) b.args[k] = keepArgs[k];
			b.target = by;
			let g = RSQML_Gloves.Get();
			if (g) g.NoteKick(b, by.PlayerNumber(), born);
			b.DamageMobj(by, by, b.health * 3 + 100, 'None', DMG_THRUSTLESS);
		}
		else if (keepSpecial != 0 && by) by.A_CallSpecial(keepSpecial, keepArgs[0], keepArgs[1], keepArgs[2], keepArgs[3], keepArgs[4]);   // no barrel to die: the special still runs
		let sm = RSQML.Svc("RSQSM_Service");
		if (sm) sm.GetInt("stop", "barrel");
		Destroy();
	}
}
