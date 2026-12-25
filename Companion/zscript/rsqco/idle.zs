// RSQ Companion: WHAT HE DOES BETWEEN FIGHTS (work order D2: "Idle life: checks his gun, sits when you stop long, a wave
// when you load in, a salute at the exit"). Run on the rig: notes/TO_TEST.md.
//
// Two filmed moves of the Carnegie Mellon database, in his table (tools/mocap/clips.txt), played through body.zs DoArm: his
// LEFT arm follows the film, his right hand keeps the gun low.
//   A WAVE      "wave" (141_16, "Wave Hello", mirrored to his left hand). Two seconds into a map, if he can see you; and
//               when you come back into his sight after IDLE_GONE tics out of it. He turns to you for it.
//   A WAIT      "watch" (40_10, "wait for bus": he looks one way, then the other, then lifts his left wrist and looks at
//               it). When you and he have both stood still for IDLE_AFTER tics with nothing to fight, and after that every
//               IDLE_EVERY_LO to IDLE_EVERY_HI tics for as long as you both stand.
// HE DROPS EITHER AT ONCE for a monster, for a hit, or when you walk off (more than IDLE_LEASH from where you stood, or
// out of his sight): the move is cut and the code below this in his tic has him again.
//
// NOT DONE, AND WHY: "checks his gun" and "a salute at the exit": the database has neither (its index was searched for
// salute, gun, rifle, check; it has "shooting a gun" and "soldiers march"). "Sits when you stop long": its sits are onto a
// stool or a step (13_01 to 13_06, 14_27 to 14_36, 75_17 to 75_20), and he has no stool. Say if one of those should be
// made to do, or name a clip from somewhere else.
// EVERY NUMBER HERE IS THIS LANE'S OWN and none has been tried.

extend class RSQCO_Marine
{
	const IDLE_HELLO = 70;          // tics into a map at which he waves, if he sees you
	const IDLE_GONE = 700;          // tics out of his sight (20 s) after which seeing you again is worth a wave
	const IDLE_AFTER = 420;         // tics both of you still (12 s) before the first wait
	// IDLE_EVERY_LO (a setting now: tune.zs) was 1050;     // tics from one wait to the next (30 to 45 s)
	// IDLE_EVERY_HI (a setting now: tune.zs) was 1575;
	const IDLE_STILL = 0.5;         // units a tic: slower than this is standing
	const IDLE_NEAR = 512.0;        // you are within this of him, or there is no wave and no wait
	const IDLE_LEASH = 96.0;        // you have walked this far from where you stood: he drops it
	const IDLE_CHECK = 90;          // tics a look at his gun takes (this lane's number)
	const IDLE_LONGEST = 230;       // tics: no idle move lasts longer (the wait is 208)

	bool idOn;                      // an idle move is playing
	String idClip;                  // ...this one
	int idEnd;                      // it is dropped after this tic whatever the move says
	int idStill;                    // tics both of you have stood still with nothing to fight
	int idNext;                     // no wait before this tic
	int idSeen;                     // the last tic he saw you
	bool idSees;                    // he saw you at his last look
	bool idHello;                   // this map's wave has been given (or its moment missed)
	Vector3 idYouAt;                // where you stood when it began
	int nWave, nWait, nCheck;
	bool idGun;                     // he is checking his gun
	transient CVar cvIdle;

	bool IdleOn()
	{
		if (cvIdle == null) cvIdle = CVar.FindCVar("rsqco_idle");
		return cvIdle == null || cvIdle.GetBool();
	}

	bool IdleBegin(String clip, double yaw)
	{
		if (body == null || body.shotOn || !body.DoArm(clip, yaw, 1.0)) return false;
		idClip = clip;
		idOn = true;
		idEnd = level.maptime + IDLE_LONGEST;
		idYouAt = leader.pos;
		idStill = 0;
		return true;
	}

	// Called once a tic after Fight(), which has chosen his foe. True while he is in an idle move: the caller leaves him
	// where he stands.
	bool IdleTick()
	{
		int now = level.maptime;
		if (leader == null) return false;

		// ---- does he see you? (one sight check every eighth tic)
		bool sawBefore = idSees;
		int gone = now - idSeen;
		if (((now + born) & 7) == 3)
		{
			idSees = CheckSight(leader);
			if (idSees) idSeen = now;
		}

		// ---- CHECKING HIS GUN (work order R7): his own reload by hand played with no round changed: the magazine out, a hand to
		// his belt, back in. (No filmed clip of a gun check exists in the database.) A monster, a hit or you walking off: dropped.
		if (idGun)
		{
			if (body == null || body.loadTics <= 0) { idGun = false; return false; }
			if (foe != null || now < hurtTic + 5 || !idSees || (leader.pos.xy - idYouAt.xy).Length() > IDLE_LEASH || !IdleOn())
			{
				body.loadTics = 0; idGun = false;
				return false;
			}
			vel.xy = (0, 0);
			return true;
		}

		if (idOn)
		{
			// ---- in one: drop it for a monster, a hit, or you walking off
			bool mine = body != null && body.ArmIn(idClip);
			if (!mine || now > idEnd) { idOn = false; return false; }
			bool drop = foe != null || now < hurtTic + 5 || !idSees || (leader.pos.xy - idYouAt.xy).Length() > IDLE_LEASH || !IdleOn();
			if (drop)
			{
				body.shotOn = false;                                            // the move is cut; his body eases out of it
				idOn = false;
				return false;
			}
			vel.xy = (0, 0);
			return true;
		}

		if (!IdleOn() || foe != null || !OnFloor() || body == null || body.shotOn || now < hurtTic + 105)
		{
			idStill = 0;
			return false;
		}
		double far = Distance2D(leader);

		// ---- a wave: as a map begins, and when you come back
		if (!idHello && now - born >= IDLE_HELLO)
		{
			idHello = true;                                                     // once a map, given or not
			if (idSees && far < IDLE_NEAR && IdleBegin("wave", AngleTo(leader))) { nWave++; Say("IDLE wave: the map has begun"); return true; }
		}
		if (idSees && !sawBefore && gone >= IDLE_GONE && far < IDLE_NEAR)
		{
			if (IdleBegin("wave", AngleTo(leader))) { nWave++; Say(String.Format("IDLE wave: you were gone %d tics", gone)); return true; }
		}

		// ---- a wait: both of you standing
		bool still = vel.xy.Length() < IDLE_STILL && leader.vel.xy.Length() < IDLE_STILL && idSees && far < IDLE_NEAR;
		if (!still) { idStill = 0; return false; }
		idStill++;
		if (rsStill >= SIT_AFTER && !InRoom() && !HallNoGuns() && BnMay(BNA_IDLE) && RestSit()) return true;      // (couch.zs)
		if (idStill >= IDLE_AFTER && now >= idNext && BnMay(BNA_IDLE))
		{
			// every second time it is his gun he looks at, when it is one he loads
			RSQCO_Gun g = Gun();
			if ((nWait & 1) == 1 && g != null && g.shot != RSQCO_Gun.S_MELEE && g.mag > 0 && body.loadTics <= 0 && !HallNoGuns())
			{
				body.Reloading(IDLE_CHECK);
				idGun = true; idYouAt = leader.pos; idStill = 0;
				idNext = now + random[RSQCO_Idle](IDLE_EVERY_LO, IDLE_EVERY_HI);
				nWait++; nCheck++;
				Say(String.Format("IDLE he checks his %s", g.title));
				return true;
			}
			if (IdleBegin("watch", angle))
			{
				idNext = now + random[RSQCO_Idle](IDLE_EVERY_LO, IDLE_EVERY_HI);
				nWait++;
				Say("IDLE wait: he looks about and at his wrist");
				return true;
			}
			idNext = now + 350;                                                 // no such move: ask again in ten seconds
		}
		return false;
	}
}
