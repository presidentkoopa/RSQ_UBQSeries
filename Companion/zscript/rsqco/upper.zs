// RSQ Companion: HIS UPPERCUT SETS UP YOUR SHOT (work order F5: "an uppercut that sets up yours").
// Run on the rig: notes/TO_TEST.md.
//
// WITH RSQ MELEE LOADED, a light monster that has reached him is now and then hit UPWARD: it leaves the floor, held in
// its pain for the flight, and HE DOES NOT SHOOT, CUT OR HIT IT WHILE IT IS UP: that shot is yours. (The other way
// round is already there: what YOU launch, he shoots in the air. tandem.zs.)
//
// THE LIFT IS RSQ MELEE'S OWN UPPERCUT, number for number (read 2026-12-23: Melee/zscript/rsqml/gloves.zs Launch; core.zs
// Stagger, UnitsPerMetre, Stretch; nothing of it is changed or copied in):
//   up      5 + 4 x power map units a tic, x 100 / its mass (0.1 to 1.5). His is always a full-power one: 9
//   back    2 + 3 x power, by the same weight: 5
//   the cap RSQ Melee's Lift Cap (rsqml_punch_lift_cap, metres of air), read by name
//   held    its Pain state for the flight, 2 x the lift in tics (up and down again at gravity 1)
//   sound   rsqml/swing as it starts, rsqml/uppercut as it lands
// RSQ SCORE'S AIR COMBO PAYS YOU FOR IT: THE OWNER'S WORD (2026-12-24 02:02, told that RSQ Melee's record of who
// launched a monster had no request for another mod to write it: "fix it, there is no melee lane"). RSQ Melee's service
// now has "launch.mark" (Melee/zscript/rsqml/service.zs, added by this lane with his leave), and his uppercut writes
// what it lifts down as YOUR launch. With an RSQ Melee from before that day the request answers 0 and nothing is written.
//
// HIS ARM is a filmed move: a left uppercut from the Carnegie Mellon database's "boxing" (15_13, 54.15 to 55.55 s), in
// his table as "upper" (tools/mocap/clips.txt): the fist goes back behind the hip, the knees bend, and it is driven
// forward and up. THE BLOW LANDS ON THE TIC THE FILMED FIST WAS FASTEST (23 of 49, measured). Played through body.zs
// DoArm, his right hand keeping the gun.
//
// THIS LANE'S OWN, none of it tried:
//   WHICH MONSTER   his foe, at arm's reach, on the floor, one that a full uppercut lifts at UC_MIN or more (that is a
//                   Mass of 180 or under: zombies, imps; a demon's 400 gives 2 units and is left to his fist). Not a
//                   boss, not one that cannot be pushed, not one that flies. And only when YOU can see it from inside
//                   UC_YOU: a set-up nobody can use is not one.
//   HOW OFTEN       UC_EVERY tics apart. When it may, it goes before his blade and his fist.
//   THE BLOW        Doom's punch, 2 to 20, as his jab; but NEVER THE LAST POINT of any monster: it is a set-up, the kill
//                   is yours. (So your monster's last point is safe too: rule 3.)
//   HOW LONG HE HOLDS OFF   until it is down, dead, or the flight's tics and UC_GRACE more have gone.
// With RSQ Melee not loaded none of this runs. Menu: His Uppercut.

extend class RSQCO_Marine
{
	const UC_REACH = 20.0;          // as his fist (ML_REACH)
	const UC_LAND = 36.0;           // as his fist (ML_LAND)
	const UC_RATE = 1.5;            // as his fist (ML_RATE)
	const UC_AT = 23.0;             // the clip's tic on which the fist was fastest
	const UC_BLIND = 8;
	const UC_LONGEST = 40;
	const UC_EVERY = 210;           // tics: 6 s
	const UC_MIN = 5.0;             // map units a tic: less lift than this is no launch
	const UC_YOU = 768.0;
	const UC_GRACE = 4;

	bool ucOn;                      // the blow is on its way
	bool ucSwing;                   // a filmed move is carrying it
	bool ucAfter;                   // it has landed, and his arm is still in the move
	int ucEnd, ucNext;
	Actor ucAt;                     // at what
	Actor ucAir;                    // the one he launched, while it is up
	int ucAirFrom, ucAirEnd;
	int nUpper, nUpperLeft;         // launched; and of those, still alive when they came down (you did not take the shot)
	transient CVar cvUpper, cvLiftCap, cvUnits;

	bool UpperOn()
	{
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_MELEE]) return false;
		if (!ToysOn()) return false;
		if (cvUpper == null) cvUpper = CVar.FindCVar("rsqco_upper");
		return cvUpper == null || cvUpper.GetBool();
	}

	double UcHeavy(Actor v) { return clamp(100.0 / max(v.Mass, 1.0), 0.1, 1.5); }

	// RSQ Melee's lift for a full-power uppercut on this monster, under its Lift Cap
	double UcLift(Actor v)
	{
		double lift = 9.0 * UcHeavy(v);
		if (cvLiftCap == null && !multiplayer) cvLiftCap = CVar.FindCVar("rsqml_punch_lift_cap");
		if (cvLiftCap == null && !multiplayer) cvLiftCap = CVar.FindCVar("rah_lift_cap");      // (RS Engine's own melee: the same thing)
		double capM = cvLiftCap != null ? cvLiftCap.GetFloat() : 3.0;
		if (capM > 0)
		{
			if (cvUnits == null && !multiplayer) cvUnits = CVar.FindCVar("vr_vunits_per_meter");
			double units = cvUnits != null ? cvUnits.GetFloat() : 34.0;
			if (units < 1.0) units = 34.0;
			double stretch = level.pixelstretch > 0.1 ? level.pixelstretch : 1.2;
			lift = min(lift, sqrt(2.0 * capM * units / stretch));
		}
		return lift;
	}

	bool UcCan(Actor v)
	{
		if (!Hostile(v) || v.bBoss || v.bDontThrust || v.bNoGravity || v.bFloat) return false;
		if (v.pos.z > v.floorz + 1.0 || UcLift(v) < UC_MIN) return false;
		if (leader == null || leader.health <= 0 || leader.Distance2D(v) > UC_YOU) return false;
		return leader.CheckSight(v);
	}

	void UpperLand()
	{
		int now = level.maptime;
		ucOn = false;
		ucAfter = ucSwing;
		ucNext = now + UC_EVERY;
		Actor v = ucAt;
		if (!MeleeNear(v, UC_LAND) || !UcCan(v)) { Say("UPPERCUT missed: it had gone"); return; }
		double yaw = AngleTo(v);
		Actor by = HitBy();         // (you or him: hall.zs)
		int dmg = min(random[RSQCO_Shot](1, 10) * 2, v.health - 1);                        // Doom's punch; never the last point
		String what = v.GetClassName() .. "";
		double lift = UcLift(v);
		double heavy = UcHeavy(v);
		if (!v.bNoBlood) v.SpawnBlood(v.pos + (0, 0, v.height * 0.8), yaw, max(dmg, 1));
		LevelBare();                                            // (levels.zs)
		if (dmg > 0) v.DamageMobj(self, by, dmg, 'Melee', DMG_THRUSTLESS, yaw);
		A_StartSound(MeleeSnd("uppercut", "skeleton/melee"), CHAN_WEAPON);
		if (v == null || v.health <= 0) { Say("UPPERCUT: it died of it"); return; }      // (cannot be: the last point is kept. A script of another mod could)
		v.vel.z = max(v.vel.z, lift);
		v.vel.xy += (cos(yaw), sin(yaw)) * 5.0 * heavy;
		int air = int(2.0 * lift);
		if (air >= 4)
		{
			State pain = v.FindState("Pain");                                               // RSQ Melee's Stagger
			if (pain != null) v.SetState(pain);
			if (v != null && v.tics >= 0 && v.tics < air) v.tics = air;
		}
		Service ml = RSQCO_Series.Ask("RSQML_Service");                                    // it is your launch, for RSQ Score (see the head)
		int marked = (ml != null && leader != null) ? ml.GetInt("launch.mark", "", leader.PlayerNumber(), 0, v) : 0;
		ucAir = v;
		ucAirFrom = now;
		ucAirEnd = now + air + UC_GRACE;
		nUpper++;
		Say(String.Format("UPPERCUT %s damage %d, up %.1f a tic, in the air about %d tics: yours%s", what, dmg, lift, air, marked == 1 ? ", and written down as your launch" : ""));
	}

	// Called once a tic after Fight(), before his blade and his fist. True while the blow is on its way, or what he
	// launched is still up: the caller leaves him where he stands, and nothing else of his touches it.
	bool UpperTick()
	{
		int now = level.maptime;
		if (ucAir != null)
		{
			// ---- it is up: he holds off
			// (it has not left the floor on the tic it is hit: the first three tics count as up)
			bool isUp = ucAir.health > 0 && now <= ucAirEnd && (now <= ucAirFrom + 3 || ucAir.pos.z > ucAir.floorz + 1.0);
			if (isUp)
			{
				if (foe != ucAir) return false;                                 // another monster has him: he fights that one
				nextShot = max(nextShot, now + 2);
				vel.xy = (0, 0);
				wantYaw = AngleTo(ucAir);
				angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
				return true;
			}
			if (ucAir.health > 0) { nUpperLeft++; Say("UPPERCUT: it came down alive"); }
			else Say("UPPERCUT: it died in the air");
			ucAir = null;
		}
		if (ucOn)
		{
			// ---- the blow is on its way
			if (now > ucEnd || (ucSwing && (body == null || !body.ArmIn("upper"))) || !MeleeNear(ucAt, UC_LAND * 2))
			{
				ucOn = false; ucAfter = false; ucNext = now + 10;
				return false;
			}
			vel.xy = (0, 0);
			wantYaw = AngleTo(ucAt);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			nextShot = max(nextShot, now + 2);
			bool lands = !ucSwing && now >= ucEnd;
			if (ucSwing && body.ShotAt() >= UC_AT) lands = true;
			if (lands) UpperLand();
			return true;
		}
		if (ucAfter)
		{
			// ---- it has landed and missed: he stands until the filmed move has brought his arm back
			if (body != null && body.ArmIn("upper") && now <= ucEnd) { vel.xy = (0, 0); nextShot = max(nextShot, now + 2); return true; }
			ucAfter = false;
		}

		// ---- a new one?
		if (BrainOn() && BnBand() >= 2) return false;                           // (a hard fight: no time to set one up for you. brain.zs)
		if (now < ucNext || !UpperOn() || foe == null || !OnFloor() || body == null || body.shotOn) return false;
		if (Gun().shot == RSQCO_Gun.S_MELEE) return false;
		if (!MeleeNear(foe, UC_REACH) || !CheckSight(foe) || !UcCan(foe)) return false;
		if (abs(DeltaAngle(aimYaw, AngleTo(foe))) > 40.0) return false;
		ucAt = foe;
		ucSwing = body.DoArm("upper", AngleTo(foe), UC_RATE);
		ucEnd = now + (ucSwing ? UC_LONGEST : UC_BLIND);
		ucOn = true;
		ucAfter = false;
		A_StartSound("rsqml/swing", CHAN_AUTO);
		vel.xy = (0, 0);
		return true;
	}
}
