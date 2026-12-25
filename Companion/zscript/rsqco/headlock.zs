// RSQ Companion: HE HOLDS ONE FOR YOU (work order R9: "a headlock of his own"; FURTHEST.md 2). Run on the rig: notes/TO_TEST.md.
//
// A light monster that has reached him, in a fight that is not a bad one, with you near and looking: now and then he does not hit it. He gets his
// left arm round its neck and turns it to you, and holds it there for your shot. He does not hurt it: it is yours.
// After HL_FOR he lets it go with his boot. A hit on him, a second monster on him, or the fight turning bad: he drops it at once.
//
// AS YOUR OWN HEADLOCK HOLDS ONE (RSQ Melee, headlock.zs 320 to 380): the monster is frozen (freezetics, 2, put back every tic, so letting go is
// just not doing it) and carried with SetOrigin; nothing over Mass 400 (its rsqml_headlock_mass), no boss, three seconds (rsqml_headlock_secs).
// WHERE HIS ARM IS is worked out, not filmed: his fist before his far shoulder, the elbow out, so the forearm lies across his chest (body.zs crook).
// THIS LANE'S OWN: how often, how near, how high he lifts it.

extend class RSQCO_Body
{
	bool crook;                     // his left arm is round something's neck
	bool salute;                    // his right hand is at his brow
	// where that hand is from its shoulder (model units), and its turn: its fingers point across him, to his right
	// (two answers each, place and turn (yaw, pitch): a function that gives back a vector and two numbers at once has not been tried on 17.3)
	Vector3 CrookHand(Vector3 fw, Vector3 lf) { return fw * 10.0 - lf * 9.0 + (0, 0, 1.5); }
	Vector2 CrookTurn() { return (chestYaw - 70.0, -8.0); }
	// from his neck: beside his own eye (the body's measure of where that is), on the right; the hand level, its fingers to the front and in
	Vector3 BrowHand(Vector3 fw, Vector3 lf)
	{
		Vector3 e = RSQCO_B.Eye(kind);
		return fw * (e.x - 1.0) - lf * 5.0 + (0, 0, e.z + 1.5);
	}
	Vector2 BrowTurn() { return (chestYaw + 35.0, -28.0); }
}

extend class RSQCO_Marine
{
	const HL_FOR = 105;
	const HL_EVERY = 1050;          // half a minute from one to the next
	const HL_REACH = 24.0;
	const HL_YOU = 480.0;
	const HL_MASS = 400;
	const HL_KICK = 11.0;

	Actor hlAt;
	int hlTic, hlNext, hlSeen, hlHealth;
	int nHold, nHoldYours;
	transient CVar cvHold;

	bool HoldOn()
	{
		if (cvHold == null) cvHold = CVar.FindCVar("rsqco_headlock");
		return cvHold == null || cvHold.GetBool();
	}
	// (marine.zs Wear) is his arm round one this very tic?
	bool Crooked() { return hlAt != null && hlSeen == level.maptime; }

	private bool HoldCan(Actor v)
	{
		return v != null && Hostile(v) && !v.bBoss && v.Mass <= HL_MASS && !v.bFloat && !v.bNoGravity && !v.bDontThrust && v.height <= 64.0 && v.radius <= 30.0
			&& v.pos.z <= v.floorz + 1.0 && v != thatFoe && !(TandemFirst(v) > 0);
	}
	// (the one he has, or would take, is not a crowd. It was counted: launch next6, once the brain had seen the imp he never took it)
	int HoldCrowd()
	{
		int n = 0;
		Actor his = hlAt != null ? hlAt : foe;
		for (int i = 0; i < bnWho.Size(); i++) if (bnWho[i] != null && bnWho[i] != his && Distance2D(bnWho[i]) < 160.0) n++;
		return n;
	}

	void HoldDrop(String why, bool boot)
	{
		Actor v = hlAt;
		hlAt = null;
		hlNext = level.maptime + HL_EVERY;
		if (v == null) { Say("HOLD over: " .. why); return; }
		v.freezetics = 0;
		if (v.health > 0)
		{
			State pain = v.FindState("Pain");
			if (pain != null) v.SetState(pain);
			if (boot && v != null)
			{
				double heavy = 100.0 / max(100.0, double(v.Mass));
				v.vel.xy += (cos(angle), sin(angle)) * (HL_KICK * heavy);
				if (body != null) body.DoArm("kick", angle, 2.0);
				Sound snd = "skeleton/melee";
				if (MeleeHasPack()) snd = "rsqml/uppercut";
				A_StartSound(snd, CHAN_WEAPON);
			}
		}
		else nHoldYours++;
		Say(String.Format("HOLD over: %s", why));
	}

	// (brain.zs BnMoves, as his other moves up close) true while he holds one
	bool HoldTick()
	{
		int now = level.maptime;
		if (hlAt != null)
		{
			Actor v = hlAt;
			if (hlSeen < now - 2) { HoldDrop("something else had him", false); return false; }
			if (v.health <= 0) { HoldDrop("you shot it out of his arm", false); return false; }
			if (v.health < hlHealth) { hlHealth = v.health; hlTic = max(hlTic, now - HL_FOR / 2); }      // (you are at it: he gives you the time)
			if (hurtTic >= now - 1 || health < 35) { HoldDrop("he was hit", false); return false; }
			if (BnBand() >= 2 || HoldCrowd() >= 2 || !HoldOn()) { HoldDrop("the fight turned", true); return false; }
			if (now - hlTic > HL_FOR) { HoldDrop("held long enough", true); return true; }
			hlSeen = now;
			vel.xy = (0, 0);
			nextShot = max(nextShot, now + 6);
			wantYaw = AngleTo(leader);
			angle += clamp(DeltaAngle(angle, wantYaw), -9.0, 9.0);
			// before his chest, its neck at the crook of his arm, its back to him
			double ahead = radius * 0.4 + v.radius * 0.55;
			// (and a little to his left, the arm he has it in: seen on the rig, launch next2, a flat monster square before him hid him whole)
			Vector2 there = pos.xy + (cos(angle), sin(angle)) * ahead + (-sin(angle), cos(angle)) * 9.0;
			double z = max(pos.z + 33.0 - v.height * 0.8, FloorAt(there));
			v.freezetics = 2;
			v.vel = (0, 0, 0);
			v.SetOrigin((there, z), true);
			v.angle = angle;
			return true;
		}
		// ---- a new one?
		if (now < hlNext || !HoldOn() || foe == null || !OnFloor() || body == null || body.shotOn || !body.captured || leader == null) return false;
		if (!BrainOn() || BnBand() >= 2 || BnCover() || health < 50 || holdFire) return false;
		if (!MeleeNear(foe, HL_REACH) || !HoldCan(foe)) return false;
		if (Distance2D(leader) > HL_YOU || Distance2D(leader) < 48.0 || !InHisView(pos) || !CheckSight(leader) || HoldCrowd() >= 1) return false;
		if (abs(DeltaAngle(aimYaw, AngleTo(foe))) > 50.0) return false;
		hlAt = foe;
		hlTic = now; hlSeen = now; hlHealth = foe.health;
		nHold++;
		A_StartSound("*grunt", CHAN_BODY);
		Say(String.Format("HOLD he has a %s for you", foe.GetClassName()));
		return true;
	}
}
