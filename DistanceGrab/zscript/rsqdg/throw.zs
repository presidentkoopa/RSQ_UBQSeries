// WHAT A THROWN THING DOES WHEN IT GETS THERE.
//
// The Power Loader's TickFlung and the saber's SlamTick, the same idea twice on
// Quest (report §5.4): keep a short list of thrown actors and their speed last
// tic, and a speed that falls below HALF of last tic's IS the impact -- a wall,
// a floor, a body. Nothing about the object is changed to make this work.
//
// NOT +MISSILE, and the reasons are the design doc's: P_ExplodeMissile jumps
// the actor to Death on the first line it touches (a thrown barrel goes off on
// a doorframe whatever the throw), the whole P_XYMovement branch changes, the
// thrower is passed through, monsters stop treating it as a target, and an actor
// that survives the throw is left PERMANENTLY mutated. The tracker does the
// damage instead, so the object never has to be a missile, never has to be
// shootable, and is never touched.
//
// TWO WAYS TO LAND A HIT:
//
//   SOLID things (a barrel) are stopped by what they hit, and the speed drop
//   says so. The damage goes to everything shootable in reach of the stop.
//
//   NON-SOLID things (every pickup: a clip, a shotgun) are NOT stopped by
//   monsters -- Doom lets them pass straight through. So each tic the tracker
//   also asks whether the object's cylinder is inside a shootable one, and
//   that counts as a hit too, once per victim.
//
// THE NUMBERS: damage is kinetic energy over rsqdg_throw_j (joules per point),
// from the kilograms the pull already uses -- so a keycard stings, a shotgun
// hurts, and a barrel at a run is a weapon. A MASSDEF `impact explode` row (the
// exploding barrel ships one) sets the object off on a hard landing, with the
// thrower credited.
//
// A plain EventHandler: it holds actor pointers and must be saved with them, or
// a save taken mid-throw would come back with the barrel flying and nobody
// watching it land.
class RSQDG_Throw : EventHandler
{

	const MAX_WATCH  = 16;
	const LIFE_TICS  = 105;     // three seconds; nothing flies longer than that
	const STILL_TICS = 6;       // this long under ~0.6 m/s and it has landed
	const MAX_VICTIMS = 4;

	private Actor   wa[MAX_WATCH];       // the object
	private Actor   wBy[MAX_WATCH];      // who threw it -- credit and immunity
	private double  wLast[MAX_WATCH];    // speed last tic, map units/tic
	private double  wLastXY[MAX_WATCH];  // a thrown monster's speed across the ground last tic, the body's run out, m/s
	private double  wLastMps[MAX_WATCH]; // the same, as an impact speed (see ImpactMps)
	private int     wAge[MAX_WATCH];
	private int     wStill[MAX_WATCH];
	private int     wHand[MAX_WATCH];
	private Actor   wHit[MAX_WATCH * MAX_VICTIMS];   // already struck by this throw
	private Vector2 wBody[MAX_WATCH];    // the thrower's own velocity, added at release
	private bool    wAir[MAX_WATCH];     // off the floor last tic (a re-catch now is a mid-air one)
	private double  wRel[MAX_WATCH];     // how hard it was thrown, m/s, the body's run taken out
	private double  wKg[MAX_WATCH];      // the kilograms it counts as (the Headlock throw's weight %), 0 = its own

	// ---- the throw ledger: what a SCORER needs to know, after the fact ---------
	//
	// The watch above forgets a throw the tic it lands, and a barrel's blast comes
	// tics after that (its death sequence runs first), so the facts a scorer asks
	// about -- whose throw, how hard it landed, whether the landing set it off --
	// are written here and kept for LOG_TICS. Read through RSQDG_ThrowService
	// (bottom of this file); nothing here changes what a throw does.
	// Serialized with the handler, like the watch.
	const MAX_LOG  = 16;
	const LOG_TICS = 350;       // ten seconds after the release
	private Actor   lgA[MAX_LOG];        // the object
	private Actor   lgBy[MAX_LOG];       // the thrower's pawn
	private int     lgRel[MAX_LOG];      // level.maptime of the release
	private int     lgCms[MAX_LOG];      // impact speed, cm/s; -1 until it lands
	private bool    lgBlast[MAX_LOG];    // its hard landing set it off (or a thrown blast set it off)
	private int     lgJuggle[MAX_LOG];   // mid-air re-catches carried into this throw
	private bool    lgAloft[MAX_LOG];    // taken back into a hand / a pull before it landed
	private int     lgKg[MAX_LOG];       // the kilograms it was thrown at (RSQ Score's Heavy Throw asks "throw.kg", 11-09)

	// ---- the settle list ---------------------------------------------------
	//
	// A released object's collision, size and collectability, still borrowed,
	// put back the first tic each one FITS (hold.zs Restore says why). The
	// single owner of that backup from the moment of release.
	const MAX_SETTLE = 8;
	const SETTLE_GIVEUP = 70;   // two seconds wedged: restore anyway, as before
	private Actor   sa[MAX_SETTLE];
	private bool    sThru[MAX_SETTLE];
	private bool    sSpecial[MAX_SETTLE];
	private double  sRadius[MAX_SETTLE];
	private double  sHeight[MAX_SETTLE];
	private int     sAge[MAX_SETTLE];
	private int     sMin[MAX_SETTLE];

	// ---- the air: what WorldHands' RS_Flight does to everything that leaves a hand --
	//
	// EVERY RELEASE, NOT EVERY THROW (rs_flight.zs, owner + designer 2026-09-28): a
	// medikit set down and the same medikit tossed must fall at one rate. Three
	// things, all WorldHands' numbers:
	//
	//   GRAVITY ADDED BACK, NOT TURNED DOWN. Doom's gravity is ~4 g for a thrown
	//   thing; ONE STANDARD THROW's 0.35 of Doom's (it was rsqdg_air_gravity, 0.27, real gravity). Each tic the part not wanted
	//   is ADDED BACK -- Vel.z += GetGravity() * (1 - 0.27) -- under the engine's
	//   own conditions (AActor::FallAndSink: above floorz + 2, not NOGRAVITY, not in
	//   water). Nothing on the actor is changed, so losing this list (a save, a
	//   level change) costs only the correction: the thing falls at Doom's rate.
	//   This is the long, lazy arc of a WorldHands throw.
	//   DRAG from MASSDEF, DIVISIVE: Vel /= (1 + drag * speed) never changes sign.
	//   FLUTTER: a MASSDEF `flutter` thing wobbles sideways by up to 0.35 u/t a
	//   tic while it falls, from a named RNG.
	// Until it is resting (on its floor, under 1 u/t, after 4 tics) or 1400 tics.
	//
	// WorldHands ran this on WorldStep (its fork's slow-motion hook); stock has no
	// WorldStep, so it runs on WorldTick, as the rest of this pack does.
	const MAX_AIR = 16;
	private Actor airA[MAX_AIR];
	private int   airTics[MAX_AIR];

	// THROWN THINGS TURN IN THE AIR (owner 2026-10-31: "some life"): spinDeg a tic about its up (a voxel or a model
	// shows it) and, for a flat sprite, rolled end over end; both settle when it lands. 0: set down, no spin.
	private double airSpin[MAX_AIR];
	private bool airRolled[MAX_AIR], airWasRoll[MAX_AIR];
	void Air(Actor a, double spinDeg = 0, PlayerInfo p = null)
	{
		if (!a) return;
		int slot = -1, oldest = 0;
		for (int i = 0; i < MAX_AIR; i++)
		{
			if (airA[i] == a) { slot = i; break; }
			if (!airA[i] && slot < 0) slot = i;
			if (airTics[i] > airTics[oldest]) oldest = i;
		}
		if (slot < 0) slot = oldest;
		airA[slot] = a; calm = false;
		airTics[slot] = 0;
		airSpin[slot] = spinDeg;
		airRolled[slot] = false;
		if (spinDeg != 0 && !RSQDG_Voxels.Drawn(a, p))
		{
			airWasRoll[slot] = a.bROLLSPRITE;
			a.bROLLSPRITE = true; a.bROLLCENTER = true;
			airRolled[slot] = true;
		}
	}

	bool InAir(Actor a) const
	{
		if (!a) return false;
		for (int i = 0; i < MAX_AIR; i++) if (airA[i] == a) return true;
		return false;
	}

	// The gravity a tracked thing is really falling at, as a fraction of Doom's.
	static double GravityScale(Actor a)
	{
		let th = Get();
		if (!th || !th.InAir(a)) return 1.0;
		return RSQDGT_Throw.FALL_GRAVITY;	// ONE STANDARD THROW: a falling thing falls at 0.35 of Doom's (it was Throw Gravity, 0.27)
	}

	private void TickAir()
	{
		let p = players[consoleplayer];
		double gscale  = RSQDGT_Throw.FALL_GRAVITY;	// ONE STANDARD THROW (it was Throw Gravity, 0.27)
		double flutter = RSQDG_Reach.Num("rsqdg_air_flutter", p, 0.35);
		int maxTics    = int(RSQDG_Reach.Num("rsqdg_air_maxtics", p, 1400));
		let hold = RSQDG_Hold.Get();
		let fl = RSQDG_Flight.Get();
		for (int i = 0; i < MAX_AIR; i++)
		{
			Actor a = airA[i];
			if (!a) continue;
			// Back in a hand, or pulled again: not falling any more.
			if (a.bDESTROYED || (hold && hold.IsHeld(a)) || (fl && fl.IsFlying(a))) { airA[i] = null; continue; }
			airTics[i]++;
			if (gscale < 1.0 && a.Pos.Z > a.floorz + 2 && !a.bNOGRAVITY && a.waterlevel == 0)
				a.Vel.Z += a.GetGravity() * (1.0 - gscale);
			double drag = RSQDG_Mass.Drag(a);
			if (drag > 0)
			{
				double sp = a.Vel.Length();
				if (sp > 0) a.Vel = a.Vel / (1.0 + drag * sp);
			}
			if ((RSQDG_Mass.Flags(a) & RSQDG_Mass.FLIGHT_FLUTTER) && flutter > 0 && a.Pos.Z > a.floorz + 2)
			{
				a.Vel.X += FRandom[RSQDGAir](-flutter, flutter);
				a.Vel.Y += FRandom[RSQDGAir](-flutter, flutter);
			}
			bool onFloor = a.Pos.Z <= a.floorz + 1.0;
			if (airSpin[i] != 0)
			{
				if (onFloor) airSpin[i] *= 0.6;                 // it rolls to a stop on the ground
				if (airRolled[i]) a.Roll += airSpin[i] * 1.5; else a.Angle += airSpin[i];
				if (abs(airSpin[i]) < 0.5) { airSpin[i] = 0; if (airRolled[i]) { a.Roll = 0; a.bROLLSPRITE = airWasRoll[i]; airRolled[i] = false; } }
			}
			bool resting = onFloor && (a.Vel.Length() < 1.0);
			if (resting && airRolled[i]) { a.Roll = 0; a.bROLLSPRITE = airWasRoll[i]; airRolled[i] = false; airSpin[i] = 0; }
			if ((resting && airTics[i] > 4) || airTics[i] > maxTics) airA[i] = null;
		}
	}

	// Take over the rest of a release. The object stays pass-through, uncollectable
	// and at its carried size until it is clear of everything it would collide
	// with -- and for at least `minTics`.
	void Settle(Actor a, bool thru, bool special, double radius, double height, int minTics)
	{
		if (!a) return;
		int slot = -1;
		for (int i = 0; i < MAX_SETTLE; i++)
		{
			if (sa[i] == a) { slot = i; break; }
			if (!sa[i] && slot < 0) slot = i;
		}
		if (slot < 0)
		{
			// Full (eight things wedged at once): finish the oldest now.
			int oldest = 0;
			for (int i = 1; i < MAX_SETTLE; i++) if (sAge[i] > sAge[oldest]) oldest = i;
			Finish(oldest, true);
			slot = oldest;
		}
		sa[slot] = a; sThru[slot] = thru; sSpecial[slot] = special; calm = false;
		sRadius[slot] = radius; sHeight[slot] = height;
		sAge[slot] = 0; sMin[slot] = minTics;
		a.bTHRUACTORS = true;
		a.bSPECIAL = false;
		TrySettle(slot);
	}

	// SOMEONE ELSE IS ABOUT TO BORROW IT. Whoever saves its flags next must
	// save the TRUE ones, not the pass-through ones still lent to the settle --
	// the second-claimant trap (report §11.2). So the settle hands everything
	// back first, unconditionally. Called by the flight and the hold before
	// they capture anything.
	void Unsettle(Actor a)
	{
		if (!a) return;
		for (int i = 0; i < MAX_SETTLE; i++) if (sa[i] == a) Finish(i, true);
	}

	bool Settling(Actor a) const
	{
		if (!a) return false;
		for (int i = 0; i < MAX_SETTLE; i++) if (sa[i] == a) return true;
		return false;
	}

	// Put everything back. `force` skips the fit test (giving up, or full).
	private void Finish(int i, bool force)
	{
		Actor a = sa[i];
		sa[i] = null;
		if (!a) return;
		a.bTHRUACTORS = sThru[i];
		if (a.Radius != sRadius[i] || a.Height != sHeight[i])
			a.A_SetSize(sRadius[i], sHeight[i], !force);
		a.bSPECIAL = sSpecial[i];
	}

	private void TrySettle(int i)
	{
		Actor a = sa[i];
		if (!a) { sa[i] = null; return; }
		if (sAge[i] >= SETTLE_GIVEUP) { Finish(i, true); return; }
		if (sAge[i] < sMin[i]) return;

		// SIZE FIRST, tested: A_SetSize with testpos refuses a size that
		// would put it inside a wall or a solid thing.
		if (a.Radius != sRadius[i] || a.Height != sHeight[i])
		{
			bool wasThru = a.bTHRUACTORS;
			a.bTHRUACTORS = sThru[i];
			bool ok = a.A_SetSize(sRadius[i], sHeight[i], true);
			a.bTHRUACTORS = wasThru;
			if (!ok) return;
		}
		// THEN COLLISION: would it be stuck with its own flags back?
		a.bTHRUACTORS = sThru[i];
		if (!a.TestMobjLocation())
		{
			a.bTHRUACTORS = true;
			return;
		}
		Finish(i, false);
	}

	static RSQDG_Throw Get()
	{
		return RSQDG_Throw(RSQDG_CvKeep.Handler("RSQDG_Throw"));
	}

	bool Watching(Actor a) const
	{
		if (!a) return false;
		for (int i = 0; i < MAX_WATCH; i++) if (wa[i] == a) return true;
		return false;
	}

	// kg: what it counts as for the impact (HeadlockThrow below: a monster RSQ Melee's Headlock threw, at its weight %);
	// 0 = its own MASSDEF / Doom-mass kilograms (mass.zs Kg)
	void Watch(Actor a, Actor by, int hand, Vector2 body = (0, 0), double kg = 0)
	{
		if (!a) return;
		int slot = -1;
		for (int i = 0; i < MAX_WATCH; i++)
		{
			if (wa[i] == a) { slot = i; break; }
			if (!wa[i] && slot < 0) slot = i;
		}
		// Full: the oldest throw gives way. Sixteen things in the air from
		// one pair of hands means the first of them has long since landed.
		if (slot < 0)
		{
			int oldest = 0;
			for (int i = 1; i < MAX_WATCH; i++) if (wAge[i] > wAge[oldest]) oldest = i;
			slot = oldest;
		}
		wa[slot] = a; calm = false;
		wBy[slot] = by;
		wLast[slot] = a.Vel.Length();
		wLastXY[slot] = AcrossMps(a.Vel, body);
		wLastMps[slot] = ImpactMps(a, a.Vel, body);
		wAge[slot] = 0;
		wStill[slot] = 0;
		wHand[slot] = hand;
		wBody[slot] = body;
		wAir[slot] = false;
		wRel[slot] = ImpactMps(a, a.Vel, body);
		wKg[slot] = kg;
		for (int v = 0; v < MAX_VICTIMS; v++) wHit[slot * MAX_VICTIMS + v] = null;
		LogThrow(a, by, kg);
	}

	// ---- the ledger --------------------------------------------------------

	private int LogFind(Actor a) const
	{
		if (!a) return -1;
		for (int k = 0; k < MAX_LOG; k++)
			if (lgA[k] == a && level.maptime - lgRel[k] <= LOG_TICS) return k;
		return -1;
	}

	private int LogSlot(Actor a)
	{
		int slot = -1, oldest = 0;
		for (int k = 0; k < MAX_LOG; k++)
		{
			if (lgA[k] == a) return k;
			if (!lgA[k] && slot < 0) slot = k;
			if (lgRel[k] < lgRel[oldest]) oldest = k;
		}
		return slot >= 0 ? slot : oldest;
	}

	// A new throw of `a`. If it was caught back out of its previous throw before
	// that one landed, the catch is carried: a juggle.
	private void LogThrow(Actor a, Actor by, double kg = 0)
	{
		int prev = LogFind(a);
		int juggle = (prev >= 0 && lgAloft[prev]) ? lgJuggle[prev] + 1 : 0;
		int k = LogSlot(a);
		lgA[k] = a; lgBy[k] = by; lgRel[k] = level.maptime;
		lgCms[k] = -1; lgBlast[k] = false; lgJuggle[k] = juggle; lgAloft[k] = false;
		lgKg[k] = int(round(kg > 0 ? kg : RSQDG_Mass.Kg(a)));
	}

	private void LogLanded(Actor a, double mps)
	{
		int k = LogFind(a);
		if (k >= 0 && lgCms[k] < 0) lgCms[k] = int(mps * 100);
	}

	// Read by RSQDG_ThrowService. -1 when `a` is no recent throw.
	int Ask(String request, Actor a) const
	{
		int k = LogFind(a);
		if (k < 0) return -1;
		if (request ~== "throw.by")     return (lgBy[k] && lgBy[k].player) ? lgBy[k].PlayerNumber() : -1;
		if (request ~== "throw.age")    return level.maptime - lgRel[k];
		if (request ~== "throw.cms")    return lgCms[k];
		if (request ~== "throw.kg")     return lgKg[k];
		if (request ~== "throw.blast")  return lgBlast[k] ? 1 : 0;
		if (request ~== "throw.juggle") return lgJuggle[k];
		return -1;
	}

	// A BLAST IS THE THROWER'S, DOWN THE CHAIN. The engine already credits the kill
	// (a barrel killed through DamageMobj with the thrower as source keeps him as its
	// target, and its A_Explode passes that on -- measured, QZD 17.3 + brutal22test6:
	// three imps killed by a thrown BarrelVOX, every one with target = the player,
	// inflictor = the barrel). What it cannot say is that it was a THROW that set it
	// off; a barrel shot by the same player looks identical. So a barrel that dies to
	// a thrown blast is written down as one too, and so on along the chain.
	override void WorldThingDied(WorldEvent e)
	{
		let a = e.Thing;
		if (!a || a.bIsMonster || !e.Inflictor || e.Inflictor == a) return;
		int src = LogFind(e.Inflictor);
		if (src < 0 || !lgBlast[src]) return;
		if (!(RSQDG_Mass.Flags(a) & RSQDG_Mass.FLIGHT_EXPLODE)) return;
		Actor by = lgBy[src];
		int rel = lgRel[src];
		int k = LogSlot(a);
		lgA[k] = a; lgBy[k] = by; lgRel[k] = rel;
		lgCms[k] = lgCms[src]; lgBlast[k] = true; lgJuggle[k] = lgJuggle[src]; lgAloft[k] = false; lgKg[k] = lgKg[src];
	}

	// the kilograms a watched throw counts as: the weight it was thrown at (wKg), else its own
	private double KgOf(int i)
	{
		return wKg[i] > 0 ? wKg[i] : RSQDG_Mass.Kg(wa[i]);
	}

	private void Forget(int i)
	{
		wa[i] = null;
		wKg[i] = 0;
		wBody[i] = (0, 0);
		wBy[i] = null;
		for (int v = 0; v < MAX_VICTIMS; v++) wHit[i * MAX_VICTIMS + v] = null;
	}

	private bool AlreadyHit(int i, Actor t)
	{
		for (int v = 0; v < MAX_VICTIMS; v++) if (wHit[i * MAX_VICTIMS + v] == t) return true;
		return false;
	}

	private void MarkHit(int i, Actor t)
	{
		for (int v = 0; v < MAX_VICTIMS; v++)
		{
			if (!wHit[i * MAX_VICTIMS + v]) { wHit[i * MAX_VICTIMS + v] = t; return; }
		}
	}

	// HOW HARD IT ARRIVED, in metres a second as a body would feel it.
	//
	// DOOM'S GRAVITY IS ABOUT FOUR AND A HALF G. One map unit per tic squared,
	// and vertically 28.3 units is a metre: 35^2 / 28.3 = 43 m/s^2. Read raw, a
	// barrel set down from hand height lands at a speed that in the real world
	// would be a fall from two storeys -- and the first rig run blew one up at
	// the player's feet for exactly that. So the VERTICAL part is scaled by
	// sqrt(g / g_doom): a drop from height h then lands at sqrt(2 g h), what
	// that drop is in the room. Horizontal speed is the throw's own and is left
	// alone.
	//
	// AND ONLY THE ARM'S SPEED COUNTS SIDEWAYS. A throw made while moving
	// carries the body's velocity so the object does not fall behind you -- but
	// Doom walking is ~8 m/s, so counted raw a flick while walking would set a
	// barrel off at the first wall (review). The thrower's velocity at release
	// is stored and taken back out here.
	static double ImpactMps(Actor a, Vector3 v, Vector2 body = (0, 0))
	{
		v = (v.x - body.x, v.y - body.y, v.z);
		// The gravity it is REALLY falling at: a released thing is in the air list
		// at a fraction of Doom's (TickAir), and its landing speed is already real.
		double gDoom = a.GetGravity() * GravityScale(a) * TICRATE * TICRATE
			/ (RSQDG_Reach.UNITS_PER_METRE_XY / RSQDG_Reach.PIXELSTRETCH);
		double f = (gDoom > 9.81) ? sqrt(9.81 / gDoom) : 1.0;
		double h = v.xy.Length() / RSQDG_Reach.UNITS_PER_METRE_XY;
		double z = v.z * RSQDG_Reach.PIXELSTRETCH / RSQDG_Reach.UNITS_PER_METRE_XY * f;
		return sqrt(h * h + z * z) * TICRATE;
	}

	const BARREL_KG = 60.0;     // MASSDEF's ExplosiveBarrel: the energy a thrown monster's impact gate is matched to

	// Speed across the ground, m/s, the thrower's run taken out.
	static double AcrossMps(Vector3 v, Vector2 body)
	{
		return (v.xy - body).Length() / RSQDG_Reach.UNITS_PER_METRE_XY * TICRATE;
	}

	// Joules -> points. Never zero for a real hit: anything that registered as
	// an impact at all deserves to be noticed by what it hit.
	// Public: a SWUNG thing (hold.zs, owner pick 19) is scored by the same rule, so a thrown barrel and a
	// swung barrel cannot disagree about what a barrel weighs (apply/04 §7).
	static int DamageFor(double kg, double speedMps, PlayerInfo p)
	{
		double j = 0.5 * kg * speedMps * speedMps;
		double per = max(0.5, RSQDG_Reach.Num("rsqdg_throw_j", p, 15.0));
		// Bounded before int(): a monster's corpse weighs its Mass, and Champions gives its Bronze
		// champion Mass 0x7FFFFFFF ("immovable"), which kept on its corpse -- 2.1e9 kg x v^2 went past
		// the int range (rsqdg_corpses on, dropped from a height).
		return max(1, int(min(j / per, 1000000.0)));
	}

	// 2026-12-12 code read: not a friend and not a player, as the swing (hold.zs SwingTick) and the lock-on (Lockable)
	// already skip them -- a clip tossed past a friendly marine or dog hurt, staggered and shoved it. (A barrel's blast
	// still hurts by its own A_Explode.)
	private static bool CanHurt(Actor t, Actor a, Actor by)
	{
		return t && t != a && t != by && t.bSHOOTABLE && t.Health > 0 && !t.bDORMANT && !t.bFRIENDLY && !t.player && !Helper(t);
	}

	// A HITBOX HELPER, NOT A MONSTER: Brutal Doom's head boxes (Knight_NobleHeadshot and kin, Head_Sys.dec) are shootable
	// non-solid things warped onto a MASTER. A thrown body hit the Hell Knight and its head box both (two blows), and
	// the aim assist could pick the head box. Anything shootable riding a master without being solid is skipped.
	static bool Helper(Actor t)
	{
		return t && t.master && !t.bSOLID && t.master != t;
	}

	// The object's real half-width: a pickup's radius is its pickup trigger
	// (a clip is 20), so it is capped at half its height, as the carry does.
	static double BodyRadius(Actor a)
	{
		return (a is "Inventory") ? min(a.Radius, a.Height * 0.5) : a.Radius;
	}

	// Is t's cylinder overlapping a's?
	private static bool Touching(Actor a, Actor t, double pad)
	{
		Vector2 d = t.Pos.xy - a.Pos.xy;
		if (d.Length() > BodyRadius(a) + t.Radius + pad) return false;
		return a.Pos.z <= t.Pos.z + t.Height + pad && t.Pos.z <= a.Pos.z + a.Height + pad;
	}

	// A HEAVY HIT STAGGERS (owner 2026-10-31: "throw kills with weight"): what a thrown -- or swung (hold.zs) --
	// thing hits hard enough and lives is knocked into its Pain (the attack it was winding up is broken off) and
	// shoved the way the thing was moving. `dir` need not be a unit vector.
	static void Stagger(Actor t, double kg, double speedMps, Vector2 dir, int dmg, PlayerInfo p)
	{
		if (!t || t.Health <= 0 || !t.bISMONSTER || dmg < RSQDG_Reach.Num("rsqdg_throw_stun", p, 20.0)) return;
		State pain = t.FindState("Pain");
		if (pain && !t.InStateSequence(t.CurState, pain)) t.SetState(pain);
		double push = min(12.0, kg * speedMps / max(50.0, double(t.Mass)) * 2.0);
		Vector2 d = dir.Length() > 0.01 ? dir.Unit() : (0, 0);
		if (!t.bDONTTHRUST) t.Vel.xy += d * push;
	}

	// HIT-STOP (owner pick 22, an OPTION, off by default; surveys/01_MELEE.md §3.6): a monster a thrown thing hits
	// freezes for rsqdg_hitstop tics -- 3 a tap, 4 the survey's number, 6 heavy. freezetics, which early-returns out
	// of AActor::Tick (p_mobj.cpp:3948-3952) before states, movement and AI and counts itself down, so nothing has to
	// undo it; its shove (Stagger) waits in Vel and plays out after. Never the player: hands are tracked outside the
	// playsim (§3.6), and only a monster is ever passed here.
	static void HitStop(Actor t, PlayerInfo p)
	{
		if (!t || t.Health <= 0 || !t.bISMONSTER || t.player) return;
		int n = int(RSQDG_Reach.Num("rsqdg_hitstop", p, 0));
		if (n <= 0) return;
		t.freezetics = max(t.freezetics, min(n, 10));
		if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
			Console.Printf("[RSQDG] hit-stop: %s frozen %d tics", t.GetClassName(), min(n, 10));
	}

	private void Strike(int i, Actor t, double speedMps, PlayerInfo p)
	{
		Actor a = wa[i];
		if (!a || !t) return;
		String an = a.GetClassName(), tn = t.GetClassName();
		double kg = KgOf(i);
		Vector2 dir = a.Vel.xy;
		int dmg = DamageFor(kg, speedMps, p);
		MarkHit(i, t);
		// The OBJECT is the inflictor and the THROWER the source: kill credit
		// and infighting both go to whoever threw it, and the kick comes from
		// the direction the object was travelling.
		t.DamageMobj(a, wBy[i], dmg, 'Melee');
		// A THROWN FLARE SETS IT ON FIRE (owner 11-06, BUGS_1.0 item 4): RSQ FnF's burning flare, by name; FnF decides
		// (Brutal Doom only, the kinds that burn) and burns it. The struck monster rides on the flare's tracer.
		if (t && t.Health > 0 && a && a.GetClassName() == 'RSQFF_Flare')
		{
			a.tracer = t;
			let fit = RSQDG_Lookup.Find("RSQFF_Service");
			Service fs;
			while (fs = fit.Next()) fs.GetInt("flare.hit", "", wBy[i] && wBy[i].player ? wBy[i].PlayerNumber() : -1, 0, a);
			if (a) a.tracer = null;
		}
		Stagger(t, kg, speedMps, dir, dmg, p);
		HitStop(t, p);
		if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
			Console.Printf("[RSQDG] thrown %s hit %s at %.1f m/s for %d (as %.0f kg)", an, tn, speedMps, dmg, kg);
		RSQDG_Events.Tell("throw.hit", wHand[i], t);   // t may be gone (gibbed): null then
	}

	private void Impact(int i, double speedMps, PlayerInfo p)
	{
		Actor a = wa[i];
		LogLanded(a, speedMps);
		// a hard landing kicks up dust (owner 2026-10-31: "some life"), more the harder and heavier it came down
		if (a && speedMps > 2.5 && RSQDG_Reach.Flag("rsqdg_dust", p, true))
		{
			int n = clamp(int(speedMps * 1.5 + RSQDG_Mass.Kg(a) / 15.0), 4, 24);
			for (int k = 0; k < n; k++)
			{
				double an = k * 360.0 / n + FRandom[RSQDGDust](-10, 10);
				double sp = FRandom[RSQDGDust](0.6, 1.6) * min(3.0, speedMps / 4.0);
				a.A_SpawnParticle(0x8C8070, 0, 22, FRandom[RSQDGDust](3, 6), 0, 0, 0, 1, cos(an) * sp, sin(an) * sp, FRandom[RSQDGDust](0.2, 0.9), 0.55, -0.025);
			}
		}

		// Everything shootable within reach of where it stopped, once each.
		// COLLECTED FIRST, STRUCK AFTER (review): damage inside the iterator
		// can kill and destroy actors -- a gib death, a second barrel going off
		// -- and unlink blockmap nodes the iterator has already stepped to.
		double reach = BodyRadius(a) + 16;
		Array<Actor> victims;
		let it = BlockThingsIterator.Create(a, reach);
		while (it.Next() && victims.Size() < MAX_VICTIMS)
		{
			Actor t = it.thing;
			if (!CanHurt(t, a, wBy[i]) || AlreadyHit(i, t)) continue;
			// The iterator is 2D (report §3.2): range-test the height in script.
			if (!Touching(a, t, 16)) continue;
			victims.Push(t);
		}
		for (int v = 0; v < victims.Size(); v++)
		{
			if (!wa[i]) return;          // the object itself went (a barrel hit a barrel)
			if (victims[v] && victims[v].Health > 0) Strike(i, victims[v], speedMps, p);
		}
		a = wa[i];
		if (!a) return;

		// A THROWN MONSTER TAKES THE IMPACT TOO (owner pick 23: the Headlock's throw, near.zs). The only living
		// thing that is ever watched here is one thrown out of a Headlock (the distance grab never holds the living,
		// D6), so a living monster stopping is a body hitting a wall or another body, and it hurts as the same
		// joules hurt what it hit. The thrower is the source: the kill is his.
		if (a.bISMONSTER && a.Health > 0 && a.bSHOOTABLE)
		{
			int self = DamageFor(KgOf(i), speedMps, p);
			if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
				Console.Printf("[RSQDG] thrown %s landed hard at %.1f m/s, takes %d (as %.0f kg)", a.GetClassName(), speedMps, self, KgOf(i));
			a.DamageMobj(null, wBy[i], self, 'Melee');
			a = wa[i];
			if (!a) return;
		}

		let feel = RSQDG_Feel.Get();
		if (feel) feel.OnImpact(a, p, speedMps, RSQDG_Mass.Heft(a));
		RSQDG_Feel.Thud(a, p, RSQDG_Mass.Heft(a), min(1.0, speedMps / 8.0));
		RSQDG_Events.Tell("throw.impact", wHand[i], a);

		// A HARD THROW SETS OFF WHAT IS MADE TO GO OFF (owner 2026-10-31: "barrels blow on impact"). MASSDEF's
		// `impact explode`; the thrower is the source, so the kill is his. Killed through damage rather than A_Die,
		// so its own death sequence -- the explosion -- runs exactly as if it had been shot. Judged by how hard it
		// was THROWN (rsqdg_throw_explode m/s at release), not by the landing: a barrel set down falls from your hand
		// at ~5 m/s, and a barrel thrown flat into an imp at 4 hits slower than that.
		double hard = RSQDG_Reach.Num("rsqdg_throw_explode", p, 4.0);
		if (hard > 0 && wRel[i] >= hard
			&& (RSQDG_Mass.Flags(a) & RSQDG_Mass.FLIGHT_EXPLODE)
			&& a.bSHOOTABLE && a.Health > 0)
		{
			if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
				Console.Printf("[RSQDG] thrown %s went off (thrown %.1f, hit %.1f m/s)", a.GetClassName(), wRel[i], speedMps);
			int k = LogFind(a);
			if (k >= 0) lgBlast[k] = true;      // before the damage: the ledger says why it went off
			// C4 (11-16): a thing with no plain Death state goes off only to its own damage types -- BD22's burning
			// barrel (BurningBarrel1) has Death.Explosive and Death.SSG and nothing else, so 'None' left it standing.
			// Those get the blow as Explosive; every other barrel keeps the untyped blow it always had.
			Name how = a.FindState('Death', true) ? 'None' : 'Explosive';
			if (RSQDG_Reach.Flag("rsqdg_debug", p, false) && how == 'Explosive')
				Console.Printf("[RSQDG] %s has no plain Death state: the blow is Explosive", a.GetClassName());
			a.DamageMobj(null, wBy[i], a.Health, how, DMG_FORCED);
		}
	}

	// Impact's blast rule, asked ahead: thrown at Barrel Blast or more, MASSDEF `impact explode`, still standing.
	private bool WouldGoOff(int i, Actor a, PlayerInfo p)
	{
		double hard = RSQDG_Reach.Num("rsqdg_throw_explode", p, 4.0);
		return a && hard > 0 && wRel[i] >= hard
			&& (RSQDG_Mass.Flags(a) & RSQDG_Mass.FLIGHT_EXPLODE)
			&& a.bSHOOTABLE && a.Health > 0;
	}

	// BARREL LOCK-ON (lockon.zs): a steered barrel that met its locked monster lands its blow now, as a stop would --
	// a solid barrel glancing off a body's side loses less than half its speed and the stop test above would miss it
	// (rig 11-07: the grace uppercut's barrel slid down the imp's side and away, no blow). The speed is the faster of
	// this tic's and last tic's. false: it was not being watched.
	bool ImpactNow(Actor a)
	{
		let p = players[consoleplayer];
		if (!a || !p) return false;
		for (int i = 0; i < MAX_WATCH; i++)
		{
			if (wa[i] != a) continue;
			Impact(i, max(wLastMps[i], ImpactMps(a, a.Vel, wBody[i])), p);
			Forget(i);
			return true;
		}
		return false;
	}

	void DgTick()
	{
		let p = players[consoleplayer];
		if (!p) return;

		for (int k = 0; k < MAX_SETTLE; k++)
		{
			if (!sa[k]) continue;
			sAge[k]++;
			TrySettle(k);
		}

		TickAir();

		for (int i = 0; i < MAX_WATCH; i++)
		{
			Actor a = wa[i];
			if (!a) { if (wBy[i]) Forget(i); continue; }

			// Taken back into a hand, or into the air by a new pull: no longer
			// a throw.
			let hold = RSQDG_Hold.Get();
			let fl = RSQDG_Flight.Get();
			if ((hold && hold.IsHeld(a)) || (fl && fl.IsFlying(a)))
			{
				// Caught back before it landed (it was off the floor last tic): the
				// next throw of it carries the catch (the ledger's juggle).
				int k = LogFind(a);
				if (k >= 0 && wAir[i] && lgCms[k] < 0) lgAloft[k] = true;
				Forget(i);
				continue;
			}

			double speed = a.Vel.Length();
			double mps = ImpactMps(a, a.Vel, wBody[i]);
			double lastMps = wLastMps[i];
			double minMps = RSQDG_Reach.Num("rsqdg_throw_min", p, 3.0);
			wAge[i]++;

			// PASSING THROUGH A BODY. Pickups are not solid and Doom lets them
			// fly through monsters untouched, so overlap is a hit by itself.
			// SO IS A BARREL FOR ITS FIRST TICS: the settle list keeps a released thing pass-through for at least
			// 10 tics (hold.zs Restore), and in those a thrown barrel flew straight through a Cacodemon 80 units away
			// with no hit (rig 2026-10-31, the hit-stop test). Pass-through is pass-through, solid or not.
			if ((!a.bSOLID || a.bTHRUACTORS) && mps >= minMps)
			{
				Actor hitT = null;
				let it = BlockThingsIterator.Create(a, BodyRadius(a) + 8);
				while (it.Next())
				{
					Actor t = it.thing;
					if (!CanHurt(t, a, wBy[i]) || AlreadyHit(i, t)) continue;
					if (!Touching(a, t, 0)) continue;
					hitT = t;
					break;
				}
				if (hitT)
				{
					LogLanded(a, mps);
					Strike(i, hitT, mps, p);
					if (!wa[i]) { Forget(i); continue; }
					// It does not sail on through: it hit something, and
					// stops most of its travel there.
					a.Vel *= 0.25;
					speed = a.Vel.Length();
				}
			}

			// A THROWN MONSTER (near.zs, the Headlock's throw) IS STOPPED ONLY BY A WALL OR A BODY. Its landing is
			// not its impact -- a monster takes no falling damage in Doom, and one thrown off a step fell 48 units in
			// the rig and read as a 5.8 m/s blow -- so it is judged across the ground: the impact is its sideways
			// speed halving, and that speed is the blow. And its gate is the SAME ENERGY as the gate for MASSDEF's
			// heaviest common thing, the 60 kg barrel at rsqdg_throw_min, not the same speed: Brutal Doom's Zombieman
			// is Mass 300 (rig), so the arm/(arm+kg) throw sends it off at 2.4 m/s from a 10.5 m/s hand, under a
			// 3 m/s speed gate and never an impact -- while 300 kg at 2.4 m/s carries more than a barrel at 3.
			if (a.bISMONSTER && a.Health > 0)
			{
				double xy = AcrossMps(a.Vel, wBody[i]);
				double lastXY = wLastXY[i];
				double gate = minMps * sqrt(BARREL_KG / max(BARREL_KG, KgOf(i)));
				if (wAge[i] > 1 && lastXY >= gate && xy < lastXY * 0.5)
				{
					Impact(i, lastXY, p);
					Forget(i);
					continue;
				}
				wLast[i] = speed;
				wLastMps[i] = mps;
				wLastXY[i] = xy;
				wAir[i] = a.Pos.Z > a.FloorZ + 2 && !a.bOnMobj;
				if (xy < 0.6) wStill[i]++; else wStill[i] = 0;
				if (wStill[i] >= STILL_TICS || wAge[i] >= LIFE_TICS) Forget(i);
				continue;
			}

			// A BARREL THROWN HARD GOES OFF WHERE IT LANDS (README: "It goes off where it first hits or lands"; rig check
			// 2026-11-27 row 17, B_D3: barrels lobbed at 6.1 and 5.0 m/s came down on the floor and stayed whole). The
			// stop test below needs the speed to halve in one tic, and a lob coming down at a shallow angle keeps most of
			// its speed as it slides on: no halving, no impact, no blast. So the touchdown itself is the impact for a
			// thing that would go off (Barrel Blast is judged by the throw, wRel, as Impact judges it). Other thrown
			// things keep the stop test only.
			bool airNow = a.Pos.Z > a.FloorZ + 2 && !a.bOnMobj;
			if (wAir[i] && !airNow && WouldGoOff(i, a, p))
			{
				Impact(i, max(lastMps, mps), p);
				Forget(i);
				continue;
			}

			// THE IMPACT: last tic it was moving fast enough to matter, this
			// tic it has lost more than half of that. A wall, the floor,
			// something solid. Speed taken from BEFORE the stop.
			if (wAge[i] > 1 && lastMps >= minMps && speed < wLast[i] * 0.5)
			{
				// ONE IMPACT PER THROW. What it does after the first stop is a
				// bounce, and a bounce is not a second blow.
				Impact(i, lastMps, p);
				Forget(i);
				continue;
			}

			wLast[i] = speed;
			wLastMps[i] = ImpactMps(a, a.Vel, wBody[i]);
			wAir[i] = a.Pos.Z > a.FloorZ + 2 && !a.bOnMobj;
			if (mps < 0.6) wStill[i]++;
			else wStill[i] = 0;

			if (wStill[i] >= STILL_TICS || wAge[i] >= LIFE_TICS) Forget(i);
		}
		DgCalm();
	}
	// ASLEEP (aim.zs ONE HANDLER; codereads/DistanceGrab.md step 1): nothing settling, watched or in the air means this
	// tick does nothing at all (three loops over empty places). calm is worked out by the tick itself at its end and
	// taken back by whatever puts a thing into one of the three lists; after a load it is false until a tick has looked.
	private transient bool calm;
	private void DgCalm()
	{
		calm = false;
		for (int k = 0; k < MAX_SETTLE; k++) if (sa[k]) return;
		for (int i = 0; i < MAX_WATCH; i++) if (wa[i] || wBy[i]) return;
		for (int i = 0; i < MAX_AIR; i++) if (airA[i]) return;
		calm = true;
	}
	bool DgResting() const { return calm; }

	void DgLoaded(WorldEvent e)
	{
		// A savegame brings its throws back with it -- that is why this is a
		// plain, serialized handler.
		if (e.IsSaveGame) return;
		for (int i = 0; i < MAX_WATCH; i++) Forget(i);
		for (int k = 0; k < MAX_LOG; k++) { lgA[k] = null; lgBy[k] = null; }
		for (int i = 0; i < MAX_AIR; i++) airA[i] = null;
	}

	void DgUnloaded(WorldEvent e)
	{
		for (int i = 0; i < MAX_AIR; i++) airA[i] = null;
		for (int k = 0; k < MAX_SETTLE; k++) Finish(k, true);
		for (int i = 0; i < MAX_WATCH; i++) Forget(i);
	}
}


// THE THROW, FOR A SCORER (RSQ_Score's physical bonuses), found by name like the
// rig's RSQTR_RigService -- nothing links. Every answer is -1 when there is nothing
// to say.
//   GetInt("throw.by",     "", 0, 0, object)   player number of whoever threw it
//   GetInt("throw.age",    "", 0, 0, object)   tics since it left the hand
//   GetInt("throw.cms",    "", 0, 0, object)   how hard it landed, cm/s (-1 in flight)
//   GetInt("throw.kg",     "", 0, 0, object)   the kilograms it was thrown at (RSQ Score's Heavy Throw: 100 and up)
//   GetInt("throw.blast",  "", 0, 0, object)   1: its throw set it off (or a thrown blast did)
//   GetInt("throw.juggle", "", 0, 0, object)   times it was caught back out of the air first
//   GetInt("hold.full",    "", hand, 0, pawn)  1 while that hand carries something
// FOR RSQ MELEE'S HEADLOCK (moved there from near.zs on 2026-11-01), asked by name:
//   GetInt("near.dist",    "", hand, 0, pawn)  -2 while that hand is ours already (grip pressed for us, carrying,
//                                              a door, a rig holster); else map units from the palm to our nearest
//                                              walk-up thing, -1 none. Melee takes the off-grip press only when its
//                                              monster is nearer (near.zs; we ask it "headlock.claim" back).
//   GetInt("headlock.throw", "", playerNumber, weight %, monster)  the monster Melee just let go of, its Vel the
//                                              off hand's swing (map units a tic): thrown as a heavy thing is thrown
//                                              from a hand -- the throw's strength, arm/(arm + its counted kg), the
//                                              boost, aim assist, the body's run -- then watched to its impact (same
//                                              blow as before the move). 1 done.
//   GetInt("headlock.caught", "", playerNumber, 0, monster)  the catch's thud and tick in the off hand. 1 done.
// FOR RSQ MELEE'S UPPERCUT BARREL (Barrel Lock-On, lockon.zs; owner 11-07), asked by name:
//   GetInt("lockon.on",   "", playerNumber)       1 while that player's Distance Grab and Barrel Lock-On are on (Melee's
//                                                 uppercut barrel kick is on with it)
//   GetInt("lockon.kick", "", playerNumber, forward, barrel)  the barrel Melee's uppercut just met; `forward` is Melee's
//                                                 own forward kick, map units a tic. With a lock roughly ahead the barrel
//                                                 is sent to the locked monster, steered, and watched as a throw (impact,
//                                                 stagger, blast): 1. 0: no lock, or not ahead -- Melee kicks it itself.
// FOR RSQ SLOWMO'S LOCKED BARREL CUE (design/SLOWMO_BARRELS.md cue 1; owner 11-07), asked by name:
//   GetInt("lockon.met",  "", 0, 0, barrel)       1 once that barrel's steering (a locked throw or uppercut) ended on its
//                                                 locked monster (lockon.zs TickSteer "met", set just before its blow
//                                                 lands); 0 otherwise. The newest eight are remembered.
// FOR RSQ MELEE'S POINT AND THROW (2026-12-12, owner: "Barrel throwing was never satisfying"; his pick: point and pull
// the trigger), asked by name:
//   GetObject("hold.thing",  "", hand, 0, pawn)  what that hand carries (null: nothing, or not the console player)
//   GetInt("hold.handoff",   "", hand, 0, pawn)  that hand lets go of what it carries for Melee to launch: everything
//                                                 borrowed put back, the carry forgotten, the whoosh (hold.zs HandOff).
//                                                 1 done, 0 nothing held.
// With Melee's Point And Throw Barrels on (RSQML_Service "barrel.point"), letting go of a carried barrel only sets it
// down and the Barrel Lock-On stands down (hold.zs MeleePoints, lockon.zs On).
// A throw is remembered for ten seconds after the release. The hands, like the rest
// of the grab, are the console player's own (hold.full is 0 for anyone else).
class RSQDG_ThrowService : Service play
{
	override Object GetObject(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "hold.thing")
		{
			let who = Actor(objectArg);
			if (who && who.player != players[consoleplayer]) return null;
			let hold = RSQDG_Hold.Get();
			return hold ? hold.HeldBy(intArg & 1) : null;
		}
		return null;
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "hold.handoff")
		{
			let who = Actor(objectArg);
			if (!who || who.player != players[consoleplayer]) return 0;
			let hold = RSQDG_Hold.Get();
			return (hold && hold.HandOff(intArg & 1, who.player)) ? 1 : 0;
		}
		if (request ~== "hold.full")
		{
			let who = Actor(objectArg);
			if (who && who.player != players[consoleplayer]) return 0;
			let hold = RSQDG_Hold.Get();
			return (hold && hold.HandIsFull(intArg & 1)) ? 1 : 0;
		}
		if (request ~== "near.dist")
		{
			let who = PlayerPawn(objectArg);
			if (!who || who.player != players[consoleplayer]) return -1;
			return int(RSQDG_Near.NearDist(who, intArg & 1));
		}
		if (request ~== "headlock.throw") return HeadlockThrow(intArg, doubleArg, Actor(objectArg)) ? 1 : 0;
		if (request ~== "lockon.on")
			return (intArg >= 0 && intArg < MAXPLAYERS && playeringame[intArg] && RSQDG_LockOn.On(players[intArg])) ? 1 : 0;
		if (request ~== "lockon.kick")
		{
			let lo = RSQDG_LockOn.Get();
			if (!lo || intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg]) return 0;
			return lo.Kick(players[intArg], Actor(objectArg), doubleArg) ? 1 : 0;
		}
		if (request ~== "lockon.met")
		{
			let lo = RSQDG_LockOn.Get();
			return (lo && lo.Met(Actor(objectArg))) ? 1 : 0;
		}
		if (request ~== "headlock.caught")
		{
			let a = Actor(objectArg);
			if (!a || intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg]) return 0;
			let feel = RSQDG_Feel.Get();
			if (!feel) return 0;
			feel.OnCatch(1, a, players[intArg], false, RSQDG_Mass.Heft(a));
			return 1;
		}
		let th = RSQDG_Throw.Get();
		return th ? th.Ask(request, Actor(objectArg)) : -1;
	}

	// THROWING THE MONSTER RSQ MELEE'S HEADLOCK HELD (owner pick 23, 2026-10-31; was near.zs ThrowSwing until 11-01).
	// Melee decides when (the off grip let go mid-swing: its HOLD AND RELEASE, 2026-12-14) and hands the monster over with the hand's velocity in
	// its Vel. From here it is thrown as a heavy object is thrown from a hand (hold.zs Release): times the throw's
	// strength, times arm/(arm + its counted kilograms) -- a monster's kilograms are its Doom Mass (mass.zs) x Melee's
	// Headlock Throw Weight % (BD's zombies are Mass 300, a knockback number, not a weight: D37) -- times the boost,
	// onto a monster in the aim-assist cone if there is one, plus the body's run. Then the throw's own tracker watches
	// it: when it is stopped by a wall or a body, what it hits takes the impact AND SO DOES IT, by the same joules.
	static bool HeadlockThrow(int n, double pct, Actor a)
	{
		if (!a || a.Health <= 0 || n < 0 || n >= MAXPLAYERS || !playeringame[n] || !players[n].mo) return false;
		let p = players[n];
		let pmo = p.mo;
		Vector3 hand = a.Vel;
		double realKg = RSQDG_Mass.Kg(a);
		double kg = realKg * clamp(pct, 1.0, 100.0) / 100.0;
		double armKg = RSQDGT_Throw.KG_ARM;
		// ONE STANDARD THROW (owner 2026-12-07): the hand's speed Melee read x 3 x 31/(30 + the counted kilograms), at most
		// 30 m/s, along the arm's motion bent 30% toward where the off hand points, the run on top; the 12-degree cone
		// bends its heading. (It was the hand x Throw Strength x 30/(30 + kg) x Throw Boost 2.5.)
		double handMps = RSQDGT_Throw.Mps(pmo, hand);
		Vector3 line = RSQDGT_Throw.Line(pmo, 1, hand);
		Vector3 body = pmo.Vel;
		Vector3 v = RSQDGT_Throw.LaunchVel(pmo, line, RSQDGT_Throw.LeaveMps(handMps, kg), true);
		v = RSQDG_Hold.Assist(p, a, v - body) + body;
		RSQDGT_Throw.Log(pmo, 1, "headlock thrown", handMps, RSQDG_Reach.Metres(v - body) * TICRATE);
		a.Vel = v;
		double mps = RSQDG_Reach.Metres(v - body) * TICRATE;
		if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
			Console.Printf("[RSQDG] Headlock (RSQ Melee): threw %s at %.1f m/s (counted as %.0f kg of its %.0f; hand %.1f m/s)", a.GetClassName(), mps,
				kg, realKg, RSQDG_Reach.Metres(hand) * TICRATE);
		let th = RSQDG_Throw.Get();
		if (th)
		{
			th.Air(a, 0);
			// SAME BLOW AS BEFORE (owner 2026-10-31: "back to old damage"): it flies faster, but the impact counts the
			// weight that makes its energy what the full-weight throw had -- realKg x ((arm + kg) / (arm + realKg))^2
			// (a BD zombie: 300 x (120/330)^2 = 40 kg at 6.6 m/s, the same ~56 as 300 kg at 2.4).
			double hitKg = realKg * ((armKg + kg) / (armKg + realKg)) ** 2;
			th.Watch(a, pmo, 1, body.xy, max(1.0, hitKg));
		}
		RSQDG_Feel.Whoosh(a, p, mps, RSQDG_Mass.Heft(a));
		let feel = RSQDG_Feel.Get();
		if (feel) feel.OnRelease(1, a, true);
		return true;
	}
}
