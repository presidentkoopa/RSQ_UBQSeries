// RSQ Companion: A FIST BUMP (work order E1: "A fist bump and a high five; a hand on his shoulder holds him back").
// Run on the rig: notes/TO_TEST.md.
//
// IN THE HEADSET, with nothing to fight: stand within BUMP_NEAR of him and hold a fist (the grip shut, either hand) out
// toward him for BUMP_HOLD tics. He turns to you and holds his LEFT fist out, his right hand keeping the gun. Put your
// fist on his: that is the bump. He takes his arm back; if you leave him hanging he takes it back by himself.
//
// HIS ARM is a filmed move: the Carnegie Mellon database has no fist bump, so it is its "hand shake" (79_06), mirrored
// to his left arm, in his table of moves as "offer" (tools/mocap/clips.txt): the arm is out by the clip's tic 12, held to
// tic 89 (with the shake of the handshake at 68 to 82), and comes back. Played through body.zs DoArm at BUMP_RATE.
// YOUR HANDS are read as hands.zs reads them (the series' way: AttackPos, OffhandPos, the grips as RSQ Distance Grab's
// keys). A fist held out at him from near by used to be read as "go there" (an arm out, held): hands.zs now asks
// BumpAsked first and leaves that fist to this file.
// THE SOUND is Doom's own (misc/chat2, the lump DSTINK: a small knock). Nothing was made for this.
// nBump counts them: the work order's trust (D3) can read it when it is built.
//
// NOT DONE: the high five (the database's high fives are walk-ins), the hand on his shoulder.
// EVERY NUMBER HERE IS THIS LANE'S OWN and none has been tried, least of all in a headset; the clip's tics are measured.

extend class RSQCO_Marine
{
	// (owner 2026-12-31: the tutorial's second room asks for a bump and it never came. These were never tried in a
	// headset; the touch asked for your fist within 10 units of where his hand part is, and a grip still shut on it.
	// Eased: a wider aim at him, a bigger touch, and any hand of yours that reaches his fist meets it)
	const BUMP_NEAR = 96.0;         // units: you are this near him
	const BUMP_OUT = 12.0;          // units your fist is out from you toward him (was 14; hands.zs counts an arm as out at 15)
	const BUMP_ASIDE = 20.0;        // ...and no further than this to either side of the line from you to him (was 14)
	const BUMP_HOLD = 8;            // tics your fist is held out before he answers
	const BUMP_TOUCH = 18.0;        // units between your hand and his fist, along the floor: a bump (was 10)
	const BUMP_TALL = 30.0;         // ...and this near his chest's height (was 20)
	const BUMP_EVERY = 175;         // tics from one bump (or one left hanging) to the next
	const BUMP_RATE = 1.5;          // the filmed move is played this many times as fast
	const BUMP_HELD = 12.0;         // the clip's tic by which his arm is out
	const BUMP_BACK = 89.0;         // the clip's tic at which it starts back

	bool bmOn;                      // his fist is out, or on its way out or back
	bool bmDone;                    // this one has been met
	int bmHeld;                     // tics your fist has been held out at him
	int bmNext;                     // no new one before this tic
	int nBump, nHung;
	int bmWith, bmRest;             // the hand that met it; until when it is drawn there
	transient CVar cvBump;
	transient RSQCO_Hands bmHands;

	bool BumpOn()
	{
		if (cvBump == null) cvBump = CVar.FindCVar("rsqco_bump");
		return cvBump == null || cvBump.GetBool();
	}

	// (hands.zs asks, and BumpTick) is this fist of yours held out at him from near by?
	bool BumpAsked(PlayerPawn p, Vector3 fist)
	{
		if (p == null || p != leader || !BumpOn() || isDown || foe != null) return false;
		Vector2 toHim = pos.xy - p.pos.xy;
		double gap = toHim.Length();
		if (gap < 20.0 || gap > BUMP_NEAR) return false;
		toHim /= gap;
		Vector2 arm = fist.xy - p.pos.xy;
		double along = arm.x * toHim.x + arm.y * toHim.y;
		double aside = abs(arm.x * toHim.y - arm.y * toHim.x);
		return along >= BUMP_OUT && aside <= BUMP_ASIDE;
	}

	// Called once a tic after Fight(). True while his fist is out: the caller leaves him where he stands.
	bool BumpTick()
	{
		int now = level.maptime;
		if (leader == null || body == null) return false;
		if (bmHands == null) bmHands = RSQCO_Hands(EventHandler.Find("RSQCO_Hands"));
		if (bmHands == null || !RSQCO_Hands.InVR(leader)) return false;

		if (bmOn)
		{
			if (!body.ArmIn("offer")) { bmOn = false; if (!bmDone) { nHung++; Say("BUMP left hanging"); } return false; }
			if (foe != null || now < hurtTic + 5) { body.shotOn = false; bmOn = false; return false; }      // a monster: not now
			vel.xy = (0, 0);
			wantYaw = AngleTo(leader);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			double clipAt = body.ShotAt();
			Actor mine = body.part[RSQCO_Body.P_HAND_L];
			if (mine != null && now < bmRest) EhRest(bmWith, mine.pos, "fist");      // (your hand stays on his: enginehands.zs)
			if (!bmDone && mine != null && clipAt >= BUMP_HELD && clipAt < BUMP_BACK)
			{
				for (int h = 0; h < 2; h++)
				{
					if (bmHands.Busy(leader, h)) continue;      // (open or shut: a hand that reaches his fist meets it)
					Vector3 fist = h == 0 ? leader.AttackPos : leader.OffhandPos;
					if ((fist.xy - mine.pos.xy).Length() > BUMP_TOUCH || abs(fist.z - (pos.z + height * 0.65)) > BUMP_TALL) continue;
					bmDone = true; bmWith = h; bmRest = now + 8;
					nBump++;
					A_StartSound("misc/chat2", CHAN_AUTO);                      // Doom's own small knock
					if (hand == null || bmHands.ehHold == null) body.shotT = BUMP_BACK;      // and his arm comes back (with your hand drawn on it, a moment later: below)
					Say(String.Format("BUMP met, with your %s hand: %d so far", h == 0 ? "gun" : "other", nBump));
					break;
				}
			}
			if (bmDone && now == bmRest && clipAt < BUMP_BACK) body.shotT = BUMP_BACK;
			return true;
		}

		if (now < bmNext || !BumpOn() || foe != null || isDown || !OnFloor() || body.shotOn) { bmHeld = 0; return false; }
		bool asked = false;
		for (int h = 0; h < 2; h++)
			if (bmHands.HisGrip(leader, h) && !bmHands.Busy(leader, h) && BumpAsked(leader, h == 0 ? leader.AttackPos : leader.OffhandPos)) asked = true;
		if (!asked) { bmHeld = 0; return false; }
		bmHeld++;
		if (bmHeld < BUMP_HOLD || !CheckSight(leader)) return false;
		bmHeld = 0;
		bmNext = now + BUMP_EVERY;
		if (!body.DoArm("offer", AngleTo(leader), BUMP_RATE)) return false;       // no such move in his table: nothing
		bmOn = true; bmDone = false;
		Say("BUMP he holds his fist out");
		vel.xy = (0, 0);
		return true;
	}
}
