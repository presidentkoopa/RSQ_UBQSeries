// RSQ Companion: HIS SHIELD BASH (the rest of work order F2: "bullets, a bash, the saw thrown": this is the bash).
// NOT TESTED, NOT COMPILED (his rule: code only until he says).
//
// WITH RSQ SHIELDSAW LOADED, every third blow at a monster that has reached him is a SHOVE WITH HIS SHIELD: it comes
// up on his left arm, he drives it into the monster with a filmed shove, and the monster is thrown back and lifted,
// which is the room his gun wants. It stands where his boot stood (melee.zs: "every third blow at the same monster is
// his boot, which throws it back") and, when RSQ Saber is loaded too and his blade has the close monster, where the
// downward cut stood (blade.zs). THAT SECOND ONE IS THIS LANE'S CALL AND THE OWNER'S TO OVERRULE: the downward cut is
// the one that turns his back (notes/TO_TEST.md, "His to decide"); with His Shield Bash off it is back.
//
// WHAT IS RSQ SHIELDSAW'S, number for number (read 2026-12-23: ShieldSaw/zscript/ssq/guard.zs Bash, props.zs SSQ_BashHit,
// its CVARINFO; its settings are read by name; nothing of it is changed or copied in):
//   how hard        a bash is measured by the arm's speed along the shield's face, in map units a second ("eff")
//   the blow        10 + 0.15 x eff, held to 10..40, times Bash Damage (ssq_bash_damage), of type Melee
//   the throw back  eff / 20, held to 4..16, times ssq_bash_knock (1.35), times 100 over its Mass (0.08 to 2)
//   the lift        ssq_bash_lift (2.5) by the same weight; not what cannot be pushed, and not what flies
//   what is seen    SSQ_BashHit, the owner's own five-frame burst, on the body's face toward him at the shield's height
//   the sound       ssq/bash
//   its switch      Shield Bash (ssq_bash): off, and he does not bash either
// HOW HARD HIS IS: not chosen. It is the filmed wrist's speed at its fastest (2.43 m/s, measured by
// tools/mocap/bvh2moves.py) times the pace the film is played at (BA_RATE), in map units (vr_vunits_per_meter, 34):
// about 124 a second, which by the numbers above is a blow of 28 and a throw back of 8.4 for a Mass of 100.
// (RSQ ShieldSaw calls anything from 70 a second a bash: ssq_bash_speed.)
// NOT HIS: its sparks and buzz, the hit-stop, the wall slam, Charge and Shield Dash (the upgrades).
//
// HIS ARM is a filmed move: the Carnegie Mellon database has no shield, so it is its "pushing a swing" (79_30, 3.70 to
// 4.95 s), in his table as "shove" (tools/mocap/clips.txt): both arms driven out from the chest, knees dipping. His
// LEFT arm does it; his right keeps the gun (body.zs DoArm). THE BLOW LANDS ON THE TIC THE WRIST WAS FASTEST (11 of 44).
// The shield is on his arm for the length of the move, as it is for a block (shield.zs draws it: baShow).
//
// THIS LANE'S OWN, none of it tried: BA_RATE, that it is every third blow, the reaches (his fist's, or his blade's when
// the blade has the monster). HIS RULES HOLD: your monster and a boss are left on one point (rule 3); with Credit on
// the kill is yours. A monster that cannot be pushed gets the old third blow, not this one.
// Menu: His Shield Bash. Needs His Shield on. With RSQ ShieldSaw not loaded none of this runs.

extend class RSQCO_Marine
{
	const BA_RATE = 1.5;            // the filmed shove is played this many times as fast (as his other blows)
	const BA_AT = 11.0;             // the clip's tic on which the wrist was fastest
	const BA_MPS = 2.43;            // ...and how fast, metres a second
	const BA_LAND = 44.0;           // units between his edge and the monster's at which it still lands (his blade's SB_LAND)
	const BA_LONGEST = 30;
	const BA_BLIND = 8;
	const BA_SHOW = 24;             // tics the shield stays on his arm after the blow (SHIELD_SHOW)

	bool baOn;                      // the shove is on its way
	bool baSwing;                   // a filmed move is carrying it
	bool baAfter;                   // it has landed, and his arm is still in the move
	bool baForBlade;                // it stands in for the blade's third cut (else for the boot)
	int baEnd, baShow, nBash;
	Actor baAt;
	transient CVar cvBash, cvSsqBash, cvSsqBashDmg, cvSsqKnock, cvSsqLift, cvMetre;

	bool BashOn()
	{
		if (!ShieldOn() || SawAway()) return false;                     // (the disc that is thrown is not on his arm: sawthrow.zs)
		if (cvBash == null) cvBash = CVar.FindCVar("rsqco_bash");
		if (cvBash != null && !cvBash.GetBool()) return false;
		if (cvSsqBash == null) cvSsqBash = CVar.FindCVar("ssq_bash");
		return cvSsqBash == null || cvSsqBash.GetBool();
	}

	// how hard, RSQ ShieldSaw's way: map units a second along the shield's face
	double BashEff()
	{
		if (cvMetre == null) cvMetre = CVar.FindCVar("vr_vunits_per_meter");
		double units = cvMetre != null ? cvMetre.GetFloat() : 34.0;
		if (units < 1.0) units = 34.0;
		return BA_MPS * BA_RATE * units;
	}

	// is the next blow at this monster the third: the one that throws it back?
	bool BashDue(Actor v)
	{
		if (v == null || v.bDontThrust) return false;
		int now = level.maptime;
		if (BladeOn() && body.captured)
		{
			baForBlade = true;
			return sbAt == v && (sbRow % SB_THIRD) == SB_THIRD - 1 && now >= sbTic && sbMove == SB_NONE && !sbOut && BladeNear(v, SB_REACH);
		}
		baForBlade = false;
		return MeleeOn() && mlAt == v && (mlRow % ML_BOOT) == ML_BOOT - 1 && now >= mlTic && mlMove == ML_NONE && MeleeNear(v, ML_REACH);
	}

	void BashLand()
	{
		int now = level.maptime;
		baOn = false;
		baAfter = baSwing;
		baShow = now + BA_SHOW;
		if (baForBlade) sbTic = now + SB_EVERY; else mlTic = now + ML_EVERY;
		Actor v = baAt;
		if (!MeleeNear(v, BA_LAND)) { Say("BASH missed: it had gone"); return; }
		if (baForBlade) sbRow++; else mlRow++;
		double yaw = AngleTo(v);
		double eff = BashEff();
		if (cvSsqBashDmg == null) cvSsqBashDmg = CVar.FindCVar("ssq_bash_damage");
		if (cvSsqKnock == null) cvSsqKnock = CVar.FindCVar("ssq_bash_knock");
		if (cvSsqLift == null) cvSsqLift = CVar.FindCVar("ssq_bash_lift");
		int dmg = int(clamp(10.0 + 0.15 * eff, 10.0, 40.0) * (cvSsqBashDmg != null ? cvSsqBashDmg.GetFloat() : 1.0));
		if ((v.bBoss || HisLately(v)) && dmg >= v.health) dmg = max(v.health - 1, 0);       // rule 3
		if (cvCredit == null) cvCredit = CVar.FindCVar("rsqco_credit");
		Actor by = (cvCredit == null || cvCredit.GetBool()) ? Actor(leader) : Actor(self);
		String what = v.GetClassName() .. "";
		Vector3 face = (v.pos.xy - (cos(yaw), sin(yaw)) * v.radius * 0.8, v.pos.z + v.height * 0.6);
		if (dmg > 0) v.DamageMobj(self, by, dmg, 'Melee', DMG_THRUSTLESS, yaw);
		A_StartSound("ssq/bash", CHAN_WEAPON, CHANF_OVERLAP);
		String burstName = "SSQ_BashHit";                                                   // (by name: RSQ ShieldSaw's)
		class<Actor> burstClass = burstName;
		if (burstClass != null) Spawn(burstClass, face, NO_REPLACE);
		double knock = 0;
		if (v != null && v.health > 0)
		{
			double heavy = clamp(100.0 / max(v.Mass, 1.0), 0.08, 2.0);
			knock = clamp(eff / 20.0, 4.0, 16.0) * (cvSsqKnock != null ? cvSsqKnock.GetFloat() : 1.35) * heavy;
			if (!v.bDontThrust && v.Mass < 0x7FFFFFFF)
			{
				v.Thrust(knock, yaw);
				if (!v.bNoGravity) v.vel.z += (cvSsqLift != null ? cvSsqLift.GetFloat() : 2.5) * heavy;
			}
		}
		else
		{
			nKills++;
			if (baForBlade) sbRow = 0; else mlRow = 0;
		}
		nBash++;
		Say(String.Format("BASH %s damage %d, thrown back %.1f a tic (in place of his %s)", what, dmg, knock, baForBlade ? "downward cut" : "boot"));
	}

	// Called once a tic after Fight(), before his blade and his fist. True while the shove is on its way or his arm is
	// coming back: the caller leaves him where he stands.
	bool BashTick()
	{
		int now = level.maptime;
		if (baOn)
		{
			if (now > baEnd || (baSwing && (body == null || !body.ArmIn("shove"))) || !MeleeNear(baAt, BA_LAND * 2))
			{
				baOn = false; baAfter = false;                                  // too long, or a dive took his body, or it is gone
				return false;
			}
			vel.xy = (0, 0);
			wantYaw = AngleTo(baAt);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			nextShot = max(nextShot, now + 2);
			baShow = now + 2;                                                    // (the shield is on his arm for the move)
			bool lands = !baSwing && now >= baEnd;
			if (baSwing && body.ShotAt() >= BA_AT) lands = true;
			if (lands) BashLand();
			return true;
		}
		if (baAfter)
		{
			if (body != null && body.ArmIn("shove") && now <= baEnd) { vel.xy = (0, 0); nextShot = max(nextShot, now + 2); return true; }
			baAfter = false;
		}
		// ---- a new one?
		if (!BashOn() || foe == null || !OnFloor() || body == null || body.shotOn) return false;
		if (Gun().shot == RSQCO_Gun.S_MELEE) return false;
		// WITH HIS UPPERCUT (upper.zs, merged 2026-12-23): what he has knocked into the air is yours, so no bash at it; and
		// when both are due at a light monster the uppercut goes first, the bash on the blow after.
		if (ucAir != null && ucAir == foe) return false;
		if (UpperOn() && now >= ucNext && UcCan(foe)) return false;
		if (!BashDue(foe) || !CheckSight(foe)) return false;
		if (abs(DeltaAngle(aimYaw, AngleTo(foe))) > 40.0) return false;
		baAt = foe;
		baSwing = body.DoArm("shove", AngleTo(foe), BA_RATE);
		baEnd = now + (baSwing ? BA_LONGEST : BA_BLIND);
		baOn = true;
		baAfter = false;
		baShow = now + 2;
		vel.xy = (0, 0);
		return true;
	}
}
