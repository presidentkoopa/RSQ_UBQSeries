// RSQ Companion: HIS FIST AND HIS BOOT (work order G3; owner 2026-12-23 14:52: "What about slashing and whip cracking?
// Or melee"). Run on the rig: notes/TO_TEST.md.
//
// A monster that has reached him is hit, not shot at from an inch. He jabs it with his LEFT fist, his right hand keeping the
// gun, and every third blow at the same monster is his BOOT, which throws it back to where his gun can work. Both are filmed
// moves of the Carnegie Mellon database, in his table as "jab" (143_23) and "kick" (143_24) (tools/mocap/clips.txt), played
// through body.zs DoArm, and THE BLOW LANDS ON THE TIC THE FILMED FIST OR FOOT WAS FASTEST. He stands for the length of the
// move and does not fire in it. With captured moves off, or no such move in the table, the blow lands after ML_BLIND tics
// with no swing.
//
// WHERE THE NUMBERS ARE FROM
//   the blow          2 to 20: Doom's own punch (the Fist's A_Punch: random(1, 10) times 2). The boot does the same; what
//                     makes it the boot is the shove.
//   the tics it lands 13 of the jab's 28 and 22 of the kick's 42: measured from the film by tools/mocap/bvh2moves.py
//                     (clips.txt: the fist 6.1 m/s at 1.83 s, the foot 8.8 m/s at 5.02 s).
//   EVERYTHING ELSE IS THIS LANE'S OWN AND NOT YET TRIED: the reach, the pace of the moves, the tics between blows, the
//   shoves, "every third blow".
//
// HIS RULES HOLD: your monster and a boss are left on one point of health (rule 3); with Credit on the kill is yours.
// NOT WITH A SAW IN HIS HANDS: that is already a blade, and it takes both of them.
//
// WHAT IS HEARD: with RSQ Melee loaded, its own sounds by name (the swing, the three jabs in turn, and for the boot the one
// its SNDINFO calls "the kick"); nothing of RSQ Melee is in this pack. Without it, Doom II's own (the revenant's swing and
// its punch landing), silent in Doom 1.
//
// BRANCH companion-rifle-butt has a blow of its own at the same reach (the gun as a club). When both are merged one of them
// has to go first: see notes/TO_TEST.md.

extend class RSQCO_Marine
{
	const ML_REACH = 20.0;          // units between his edge and the monster's at which he starts a blow
	const ML_LAND = 36.0;           // ...and at which it still lands when the fist gets there
	const ML_EVERY = 30;            // tics from one blow landing to the next starting
	const ML_RATE = 1.5;            // the filmed moves are played this many times as fast (as his throw is)
	const ML_JAB_AT = 13.0;         // the jab's tic on which the fist was fastest
	const ML_KICK_AT = 22.0;        // the kick's tic on which the foot was fastest
	const ML_BLIND = 8;             // tics from deciding to landing, when there is no filmed move to time it by
	const ML_LONGEST = 30;          // tics: a blow that has not landed by then is dropped
	const ML_JAB_SHOVE = 3.0;       // units a tic a monster of Mass 100 is pushed back at by the fist
	const ML_KICK_SHOVE = 12.0;     // ...and by the boot
	const ML_BOOT = 3;              // every this-many-th blow at the same monster is the boot

	const ML_NONE = 0;
	const ML_JAB = 1;
	const ML_KICK = 2;
	int mlMove;                     // the blow on its way: one of the three above
	int mlTic;                      // no new blow before this tic
	int mlEnd;                      // the blow on its way is dropped after this tic
	bool mlSwing;                   // a filmed move is carrying it
	bool mlAfter;                   // it has landed, and he is still in the move
	Actor mlAt;                     // at what
	int mlRow;                      // blows at mlAt, one after another
	int nJab, nKick;
	transient CVar cvMelee;

	bool MeleeOn()
	{
		if (cvMelee == null) cvMelee = CVar.FindCVar("rsqco_melee");
		return cvMelee == null || cvMelee.GetBool();
	}

	// the sound of a blow: RSQ Melee's, RS Engine's own, or Doom's
	String MeleeSnd(String what, String plain)
	{
		if (MeleeHasPack()) return "rsqml/" .. what;
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_MELEE]) return plain;
		return "RAM/" .. (what == "whip" ? "jab2" : what == "buttshove" ? "uppercut" : what);
	}
	// (RSQ Melee itself is loaded, not the engine's)
	bool MeleeHasPack() { return CVar.FindCVar("rsqml_on") != null && hand != null && hand.series != null && hand.series.has[RSQCO_Series.M_MELEE]; }

	// is it near enough, and level enough with him, to be hit?
	bool MeleeNear(Actor v, double within)
	{
		return v != null && Hostile(v) && Distance2D(v) < radius + v.radius + within && abs(v.pos.z - pos.z) < height;
	}

	// his arm or leg is in a move of this file's
	String mlClip;                  // the move that carries it
	bool MeleeMoving() { return body != null && body.ArmIn(mlClip); }

	void MeleeBegin(Actor v)
	{
		int now = level.maptime;
		if (v != mlAt) { mlAt = v; mlRow = 0; }
		mlMove = ((mlRow % ML_BOOT) == ML_BOOT - 1 && !v.bDontThrust) ? ML_KICK : ML_JAB;
		double yaw = AngleTo(v);
		// WITH A LONG GUN IN HIS HANDS THE JAB IS THE GUN'S BUTT (Butt, marine.zs: work order B5): at once, no move to wait for.
		// The boot is still every third blow. (Decided at the merge of 2026-12-23; the owner may say otherwise.)
		RSQCO_Gun g = Gun();
		if (mlMove == ML_JAB && GxFist() == 1 && g.shot != RSQCO_Gun.S_MELEE && g.muzzle >= 25.0)      // (with berserk it is his fist: sharpguns.zs)
		{
			Butt(yaw);
			mlMove = ML_NONE; mlAfter = false;
			mlRow++;
			mlTic = now + ML_EVERY;
			return;
		}
		mlClip = mlMove == ML_KICK ? "kick" : "jab";
		mlSwing = body != null && body.DoArm(mlClip, yaw, ML_RATE);
		mlEnd = now + (mlSwing ? ML_LONGEST : ML_BLIND);
		mlAfter = false;
		Sound snd = MeleeSnd("swing", "skeleton/swing");
		A_StartSound(snd, CHAN_AUTO);
	}

	void MeleeLand()
	{
		int now = level.maptime;
		int blow = mlMove;
		mlMove = ML_NONE;
		mlTic = now + ML_EVERY;
		mlAfter = mlSwing;
		Actor v = mlAt;
		if (!MeleeNear(v, ML_LAND)) { Say("MELEE missed: it had gone"); return; }
		mlRow++;
		double yaw = AngleTo(v);
		LevelBare();                // (his bare hands have a level of their own: levels.zs)
		Actor by = HitBy();         // (you or him: hall.zs)
		int dmg = random[RSQCO_Shot](1, 10) * 2 * GxBlow();                                            // Doom's punch
		if (Spares(v) && dmg >= v.health) dmg = max(v.health - 1, 0);       // rule 3
		String what = v.GetClassName() .. "";
		bool canShove = !v.bDontThrust;
		double heavy = 100.0 / max(100.0, double(v.Mass));
		if (!v.bNoBlood) v.SpawnBlood(v.pos + (0, 0, v.height * (blow == ML_KICK ? 0.4 : 0.7)), yaw, max(dmg, 1));
		if (dmg > 0) v.DamageMobj(self, by, dmg, 'Melee', 0, yaw);
		if (v != null && v.health > 0 && canShove)
		{
			double shove = (blow == ML_KICK ? ML_KICK_SHOVE : ML_JAB_SHOVE) * heavy;
			v.vel.xy += (cos(yaw), sin(yaw)) * shove;
		}
		else if (v == null || v.health <= 0) { nKills++; mlRow = 0; }
		if (blow == ML_KICK)
		{
			nKick++;
			Sound snd = MeleeSnd("uppercut", "skeleton/melee");
			A_StartSound(snd, CHAN_WEAPON);
		}
		else
		{
			nJab++;
			Sound snd = MeleeSnd((nJab % 3) == 1 ? "jab1" : (nJab % 3) == 2 ? "jab2" : "jab3", "skeleton/melee");
			A_StartSound(snd, CHAN_WEAPON);
		}
		Say(String.Format("MELEE %s at %s damage %d", blow == ML_KICK ? "boot" : "jab", what, dmg));
	}

	// Called once a tic after Fight(), which has chosen his foe and turned his aim. True while he is in a blow: the caller
	// leaves him where he stands.
	bool MeleeTick()
	{
		int now = level.maptime;
		if (mlMove != ML_NONE)
		{
			// ---- a blow is on its way
			if (now > mlEnd || (mlSwing && !MeleeMoving()) || !MeleeNear(mlAt, ML_LAND * 2))
			{
				// too long, or something else took his body (a dive), or it is gone: no blow
				mlMove = ML_NONE; mlAfter = false; mlTic = now + 10;
				return false;
			}
			vel.xy = (0, 0);
			wantYaw = AngleTo(mlAt);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			nextShot = max(nextShot, now + 2);                                  // no shot while his fist is out
			bool lands = !mlSwing && now >= mlEnd;
			if (mlSwing && body.ShotAt() >= (mlMove == ML_KICK ? ML_KICK_AT : ML_JAB_AT)) lands = true;
			if (lands) MeleeLand();
			return true;
		}
		if (mlAfter)
		{
			// ---- it has landed: he stands until the filmed move has brought his arm or leg back
			if (MeleeMoving() && now <= mlEnd) { vel.xy = (0, 0); nextShot = max(nextShot, now + 2); return true; }
			mlAfter = false;
		}

		// ---- a new one?
		if (now < mlTic || !MeleeOn() || foe == null || !OnFloor() || body == null || body.shotOn) return false;
		if (Gun().shot == RSQCO_Gun.S_MELEE) return false;
		if (BladeOn() && body.captured) return false;                          // with RSQ Saber loaded the blade has it (blade.zs)
		if (!MeleeNear(foe, ML_REACH) || !CheckSight(foe)) return false;
		if (abs(DeltaAngle(aimYaw, AngleTo(foe))) > 40.0) return false;      // his aim has not come round to it yet
		MeleeBegin(foe);
		if (mlMove == ML_NONE) return false;                                   // (it was the gun's butt: done in the one tic)
		vel.xy = (0, 0);
		return true;
	}
}
