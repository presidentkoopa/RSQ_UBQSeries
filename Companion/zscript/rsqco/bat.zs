// RSQ Companion: HE BATS A SHOT BACK WITH HIS BLADE (work order F4: "Saber: a blade of his own; he bats a missile back").
// NOT TESTED, NOT COMPILED (his rule: code only until he says).
//
// WITH RSQ SABER LOADED, a monster's shot that is coming at him and is not a rocket is met with his blade: it lights in
// his left hand, he swings his filmed slash at the shot, and as the shot reaches the blade it is TURNED and flies back
// at the monster that fired it. Then the blade goes out when his arm is back (blade.zs BladePose, as after a cut).
//
// WHAT IS RSQ SABER'S (read 2026-12-23: QuestSaber/zscript/ubqs_blade.zs Deflect and what follows it; its README; its
// SNDINFO; nothing of it is changed or copied in):
//   a turned shot is the turner's   its target becomes who turned it, so it hurts monsters; a seeking one seeks its
//                                   shooter; it keeps its own speed
//   where it goes                   RSQ Saber has three ways (Turned Shots Go: Your Aim, At Shooter, Mirrored). He has
//                                   no aim of yours to send it along, so his is AT SHOOTER
//   the sound                       ubqs/deflect (its clash), with ubqs/on and ubqs/swing as his blade comes out
// WHAT HE DOES NOT GET: RSQ Saber's sparks and flash at the blade (its own effect code), a parry, and the bullets and
// claws that your blade stops (a monster's bullet is not a thing in the air).
// A BATTED SHOT IS YOURS, as one his shield turns is (shield.zs): its target is you, so the kill and the score are yours.
//
// THIS LANE'S OWN, none of it tried:
//   WHICH SHOTS     a monster's missile coming at him (within 26 degrees of dead on), from his front (100 degrees either
//                   side), BAT_LEAST to BAT_FROM tics from reaching him. NOT A ROCKET: a shot of Damage 20 or more is his
//                   dive's, with its slow motion (marine.zs Dodge, slowmo.zs SM_BIG). His dive stands down for a shot his
//                   blade can take (Dodge asks BatTakes).
//   THE SHIELD FIRST   with RSQ ShieldSaw loaded too, his shield turns a shot when it is free; the blade takes the one
//                   the shield cannot (it has just turned one: a second fireball of a pair, a mancubus's salvo). While
//                   the blade is on a shot the shield leaves that shot alone (shield.zs).
//   THE SWING       the "slash" of his cuts, played at the pace that puts its fastest tic (23 of 45) on the tic the shot
//                   arrives; the pace is held between BAT_SLOW and BAT_FAST. The shot is turned when it is two tics from
//                   touching him or inside the blade's reach, whatever the film is doing, AS LONG AS his arm is still in the
//                   swing: a dive or a hit that cuts the move loses the bat.
//   HOW OFTEN       BAT_EVERY tics from one swing to the next.
// Needs captured moves (no arm, no blade: as his cuts). With RSQ Saber not loaded none of this runs. Menu: His Blade
// Bats Shots.

extend class RSQCO_Marine
{
	const BAT_FROM = 16.0;          // tics from him at which he may start the swing
	const BAT_LEAST = 5.0;          // nearer than this there is no time for one
	const BAT_SLOW = 1.4;           // the slash is played at least this many times as fast
	const BAT_FAST = 4.6;
	const BAT_EVERY = 12;
	const BAT_BIG = 20;             // as slowmo.zs SM_BIG: a missile of this Damage or more is a rocket

	Actor batAt;                    // the shot his blade is out for
	int batNext, nBat, nBatLost;
	transient CVar cvBat;

	bool BatOn()
	{
		if (!BladeOn() || HallNoStop()) return false;
		if (cvBat == null) cvBat = CVar.FindCVar("rsqco_bat");
		return cvBat == null || cvBat.GetBool();
	}

	// tics until this shot reaches him, if it is a monster's, coming at him from his front, and not a rocket; else -1
	double BatTics(Actor mi)
	{
		if (mi == null || !mi.bMissile || mi.target == null || !mi.target.bIsMonster || mi.target.bFriendly) return -1;
		if (mi.GetMissileDamage(0, 1) >= BAT_BIG) return -1;
		Vector3 toMe = pos + (0, 0, height * 0.5) - mi.pos;
		double sp = mi.vel.Length(), far = toMe.Length();
		if (sp < 1.0 || far < 1.0) return -1;
		if ((mi.vel dot toMe) / (sp * far) < 0.9) return -1;                               // not at him
		if (abs(DeltaAngle(angle, AngleTo(mi))) > 100.0) return -1;                        // behind him: he does not see it
		return far / sp;
	}

	// could his blade be free for a swing?
	bool BatFree()
	{
		return BatOn() && !isDown && OnFloor() && body != null && body.captured && !body.shotOn && sbMove == SB_NONE && !sbOut
			&& Gun().shot != RSQCO_Gun.S_MELEE;
	}

	// will his shield turn this one? (shield.zs: free, and the shot inside its SHIELD_TICS by then)
	bool BatShieldHas(double away) { return ShieldOn() && !SawAway() && level.maptime + int(away) - int(SHIELD_TICS) >= shieldNext; }      // (a disc that is thrown turns nothing: sawthrow.zs)

	// (Dodge asks) is this shot his blade's: one it is out for, or one it can take?
	bool BatTakes(Actor mi)
	{
		if (mi == null) return false;
		if (mi == batAt) return true;
		if (batAt != null || level.maptime < batNext || !BatFree()) return false;
		double away = BatTics(mi);
		return away >= BAT_LEAST && !BatShieldHas(away);
	}

	void BatTurn(Actor mi)
	{
		Actor shooter = mi.target;
		double sp = mi.vel.Length();
		Vector3 d = (-mi.vel.x, -mi.vel.y, -mi.vel.z);
		if (shooter != null && shooter.health > 0) d = shooter.pos + (0, 0, shooter.height * 0.5) - mi.pos;
		if (d.Length() < 0.001) d = (cos(angle), sin(angle), 0);
		d = d.Unit();
		mi.vel = d * sp;
		mi.angle = atan2(d.y, d.x);
		mi.pitch = -asin(clamp(d.z, -1.0, 1.0));
		mi.target = TurnedBy();                                                           // yours, as a shot his shield turns
		if (mi.bSeekerMissile) mi.tracer = shooter;
		nBat++;
		A_StartSound("ubqs/deflect", CHAN_AUTO, CHANF_OVERLAP);
		Say(String.Format("BAT turned a %s back at %s", mi.GetClassName(), shooter != null ? shooter.GetClassName() : 'None'));
	}

	// Once a tic, before his dodge (marine.zs Think).
	void BatTick()
	{
		int now = level.maptime;
		if (batAt != null)
		{
			// ---- his blade is out for a shot
			Actor mi = batAt;
			bool live = mi.bMissile && mi.target != null && mi.target.bIsMonster && !mi.target.bFriendly;
			if (!live || !sbOut || !BladeMoving())
			{
				if (live) { nBatLost++; Say("BAT lost: his swing was cut"); }
				batAt = null;
				return;
			}
			wantYaw = AngleTo(mi);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			Vector3 toMe = pos + (0, 0, height * 0.5) - mi.pos;
			double sp = mi.vel.Length(), far = toMe.Length();
			// (two tics before it would touch him, or inside the blade's reach: whichever of them thinks first this tic, it is turned in time)
			if (sp < 1.0 || far - radius - mi.radius <= sp * 2.0 || far <= radius + SB_LEN) { BatTurn(mi); batAt = null; }
			return;
		}
		// ---- a new one?
		if (now < batNext || hand == null || !BatFree()) return;
		for (int k = hand.shots.Size() - 1; k >= 0; k--)
		{
			Actor mi = hand.shots[k];
			double away = BatTics(mi);
			if (away < BAT_LEAST || away > BAT_FROM || BatShieldHas(away)) continue;
			sbClip = "slash";
			if (!body.DoArm(sbClip, AngleTo(mi), clamp(SB_SLASH_AT / away, BAT_SLOW, BAT_FAST))) { batNext = now + 35; return; }      // no such move: no blade
			sbMove = SB_NONE;                                                             // (not a cut: BladeTick only stands him until his arm is back)
			sbEnd = now + SB_LONGEST;
			sbOut = true;
			sbSwung = true;
			batAt = mi;
			batNext = now + BAT_EVERY;
			A_StartSound("ubqs/on", CHAN_AUTO);
			A_StartSound("ubqs/swing", CHAN_AUTO, CHANF_OVERLAP);
			Say(String.Format("BAT swings at a %s, %.1f tics off", mi.GetClassName(), away));
			return;
		}
	}
}
