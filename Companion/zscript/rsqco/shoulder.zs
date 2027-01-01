// RSQ Companion: A HAND ON HIS SHOULDER HOLDS HIM BACK (work order R6). Your empty hand on either shoulder of his: he
// stops where he is, starts nothing and does not fire, and looks at you. Let go and he goes on as he was: it is no order, he
// neither stays nor comes for it.
// WITH NOTHING TO FIGHT an open hand lying there is enough (SHO_REST tics). In a fight the grip must be shut, so that a hand brushing him does not stop his fire.
// (The owner, 2026-12-31: "I cant put a hand on shoulder if he keeps moving away from me". Two things were in the way. He stepped back from anyone nearer than 40 units
// (marine.zs SPACE), and from there an arm does not reach: now, with nothing to fight, he holds his ground until you stand in him (SHO_IN). And the main hand's grip sends
// no key on QuestZDoom 17.3 with RSQoopaControls, so a shut hand there was never seen.)
// A monster that hurts him breaks it off, and so does a gun or a tool in that hand (its grip
// is the gun's). Both hands count. Never while he is down, and not for SHO_AGAIN tics after it was broken off.
// THE HEADSET ONLY can say whether SHO_REACH is right. Switch: Hand On His Shoulder (rsqco_shoulder). Numbers: this lane's.
// (RSQ Gadgets' own marine, the one its beacon calls, takes a hand on HIS shoulder for something else: a stimpack. He is
// another man, and each looks only at a hand on his own.)
extend class RSQCO_Marine
{
	const SHO_REACH = 12.0;         // units from the shoulder to your hand, along the floor (35 cm)
	const SHO_TALL = 12.0;          // ...and up or down
	const SHO_SIDE = 8.0;           // units a shoulder is out from the middle of him
	const SHO_AT = 0.82;            // ...and this much of his height up
	const SHO_AGAIN = 70;
	const SHO_REST = 7;             // tics an open hand lies on it before it counts
	const SHO_IN = 16.0;            // nearer than this you stand in him: then he steps back, fight or none

	bool shoOn;
	int shoNext, nShoulder;
	int shoLies;                    // tics an open hand has lain there
	transient Vector3 shoAt; transient int shoWith;
	transient CVar cvShoulder;
	transient RSQCO_Hands shoHands;

	// nothing to fight, no game of his on: he lets you come close (marine.zs Think)
	bool ShoEase() { return foe == null && !duelOn && !against && !hunting; }

	// is your hand h, empty, on either of them?
	bool ShoulderHand(int h)
	{
		if (shoHands.Busy(leader, h)) return false;                     // (it carries something: enginehands.zs)
		if (!shoHands.Bare(leader.player, h)) return false;             // (the hand signs' own test: hands.zs)
		Vector3 fist = h == 0 ? leader.AttackPos : leader.OffhandPos;
		if (abs(fist.z - (pos.z + height * SHO_AT)) > SHO_TALL) return false;
		for (int s = -1; s <= 1; s += 2)
		{
			Vector2 there = pos.xy + (cos(angle + 90 * s), sin(angle + 90 * s)) * SHO_SIDE;
			if ((fist.xy - there).Length() <= SHO_REACH) { shoAt = (there, pos.z + height * SHO_AT); shoWith = h; return true; }
		}
		return false;
	}

	// ...so that it holds him: shut, at any time; open, when it lies there and there is nothing to fight (nor a fist, a palm or a pose of his to meet)
	private bool ShoulderHolds()
	{
		bool open = false;
		for (int h = 0; h < 2; h++)
		{
			if (!ShoulderHand(h)) continue;
			if (shoHands.HisGrip(leader, h)) { shoLies = SHO_REST + 1; return true; }
			open = true;
		}
		if (!open || !ShoEase() || bnWho.Size() > 0 || fvOn || bmOn || psOn) { shoLies = 0; return false; }
		return ++shoLies > SHO_REST;
	}

	// once a tic, before Fight() (marine.zs Think). True while he is held: the caller leaves him where he stands.
	bool ShoulderTick()
	{
		int now = level.maptime;
		if (leader == null || leader.player == null) return false;
		if (now < shoNext) return false;
		if (cvShoulder == null) cvShoulder = CVar.FindCVar("rsqco_shoulder");
		if (shoHands == null) shoHands = RSQCO_Hands(EventHandler.Find("RSQCO_Hands"));
		bool held = (cvShoulder == null || cvShoulder.GetBool()) && shoHands != null && RSQCO_Hands.InVR(leader)
			&& Distance2D(leader) < 80.0 && OnFloor() && ShoulderHolds();
		if (held && now < hurtTic + 5) { held = false; shoNext = now + SHO_AGAIN; Say("SHOULDER broken off: he is hurt"); }
		if (held != shoOn)
		{
			shoOn = held;
			if (held) { nShoulder++; Say("SHOULDER your hand is on it: he waits"); }
			else Say("SHOULDER let go: he goes on");
		}
		if (!held) return false;
		EhRest(shoWith, shoAt, "relax");                        // (your drawn hand lies on it)
		vel.xy = (0, 0);
		foe = null; hadFoe = false;
		nextShot = max(nextShot, now + 10);
		wantYaw = AngleTo(leader);
		angle += clamp(DeltaAngle(angle, wantYaw), -4.0, 4.0);
		return true;
	}
}
