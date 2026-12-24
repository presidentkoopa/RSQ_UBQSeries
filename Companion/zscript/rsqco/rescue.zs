// RSQ Companion: HE GETS YOU UP WHEN YOU GO DOWN (the owner, 2026-12-24 09:00: "for DOWN when he comes to get us, the
// countdown stops, and the bar fills up 2x as fast, lets say he takes 1/2 damage when reviving us, if he goes DOWN then one
// of us needs to shoot our target or we lose a score life / die"). Run on the rig: notes/TO_TEST.md.
//
// WITH RSQ SLOWMO LOADED (its DOWN is the only DOWN you have), the moment you are DOWN:
//   HE COMES      whatever he was told: he leaves his post, starts no other move, and does not circle in the fight. He takes
//                 the way he always takes to you, shooting as he runs, the monster you owe first (it is left on one point of
//                 health for you, as every monster of yours is).
//   HE IS ON YOU  at HE_FRONT before your face where there is room, else inside HE_AT on whatever side: down on one knee, his free hand out to you, his gun quiet. Every tic he asks RSQ SlowMo for
//                 "down.help": DEATH IN stands still, the bar fills at twice the speed it drains, and full it gets you up
//                 (SlowMo/zscript/rsqsm/down.zs HelpAsk). Crawl off further than HE_OUT and it stops.
//   HALF DAMAGE   while he is on you (DamageMobj, marine.zs).
//   HE GOES DOWN  the asking stops and your clock runs on. Then it is his target or yours: he shoots from his knee, and
//                 over you as you lie, and this once he may finish it. His target dead: he is up, and on his way to you again. Yours dead: you are up.
//                 Your hand cannot lift him while you are DOWN yourself. Neither in time: a Score life, or you die.
//   AFTER         told to stay before, he goes back to where he was told.
// TO KNOW: while you are DOWN the world runs at a twentieth of its speed (down.zs DEPTH) and he does not (RSQ SlowMo leaves
// the series' own actors in real time), so little can hit him on the way.
// HE_AT, HE_OUT, HE_FRONT AND HE_BRAKE ARE THIS LANE'S: about 1.4 m, 2 m, 1.2 m and 6 m at his size.
// (launch room26, 2026-12-24: he came in at 20 and more a tic, slid 75 units past and knelt behind you, unseen; and with both of
// you DOWN he held his fire 243 times, because you were in the line and he could not step aside.)

extend class RSQCO_Marine
{
	const HE_AT = 44.0;
	const HE_OUT = 64.0;
	const HE_FRONT = 38.0;
	const HE_BRAKE = 200.0;
	const HE_EASE = 0.12;           // of what is left, a tic. 0.2 let him slide 39 units by you (launch room28); worked out with his own spring
	bool heDown;                    // you are DOWN and he means to get you up
	bool heOn;                      // he is on you
	int nRescue;
	Vector3 heSpot;                 // where he kneels: kept, so he does not circle you as you turn
	int heNear;                     // tics he has been beside you, not yet kneeling
	const HE_LATE = 35;
	transient CVar cvRevive;

	Service HeAsk()
	{
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_SLOWMO]) return null;
		return hand.series.slowmo;
	}

	// first thing of his every tic (marine.zs Think)
	void HelpLook()
	{
		bool was = heDown;
		heDown = false;
		youDown = false;
		let sv = HeAsk();
		if (mate == 0 && sv != null && leader != null && leader.player != null)
		{
			if (cvRevive == null) cvRevive = CVar.FindCVar("rsqco_revive");
			youDown = sv.GetInt("down", "", leader.PlayerNumber(), 0, null) == 1;
			heDown = youDown && (cvRevive == null || cvRevive.GetBool()) && (!against || downByHim) && !HallLesson();      // (against you, he comes only for what he did: hunt.zs)
		}
		if (downByHim && !youDown && level.maptime > dbTic + 5) downByHim = false;
		if (heDown && !was) heNear = 0;
		if (heDown && !was) Say(String.Format("RESCUE you are DOWN, %.0f away: he comes", Distance2D(leader)));
		if (!heDown && was)
		{
			if (heOn) { ackTics = 30; refused = false; }
			heOn = false;
			foe = null; hadFoe = false;
			Say("RESCUE over: you are up, or it is lost");
			BackToPost();           // (duel.zs)
		}
	}

	// the place before you, if there is floor and room there for him
	// (two calls, not one with an out Vector3: that compiles, and crashed the engine the first time it ran, launch room27)
	Vector3 HelpFront()
	{
		Vector2 p = leader.pos.xy + (cos(leader.angle), sin(leader.angle)) * HE_FRONT;
		return (p, leader.pos.z);
	}
	// (Think) where he is making for: that place, once he sees you and is near; until then the goal as it was
	Vector3 HelpSpot(Vector3 goal, double gap, bool sees)
	{
		if (!sees || gap >= HE_BRAKE || abs(leader.pos.z - pos.z) >= 48.0) return goal;
		Vector3 spot = HelpFront();
		return Walkable(leader.pos, spot) ? spot : goal;
	}

	// true while he is on you: he kneels, and does nothing else
	bool HelpTick()
	{
		if (!heDown) return false;
		let sv = HeAsk();
		bool near = sv != null && Distance2D(leader) < (heOn ? HE_OUT : HE_AT) && abs(leader.pos.z - pos.z) < 48.0 && CheckSight(leader);
		// on his way he goes on to the place before you, if there is one; HE_LATE tics near you and he kneels where he is
		if (near && !heOn)
		{
			heNear++;
			Vector3 spot = HelpFront();
			if (heNear < HE_LATE && (spot.xy - pos.xy).Length() > 14.0 && Walkable(leader.pos, spot)) return false;
		}
		if (!near) heNear = 0;
		if (!near)
		{
			if (heOn) { heOn = false; Say("RESCUE he lost hold of you"); }
			return false;
		}
		if (!heOn)
		{
			heftS = 0; heftV = 0;                                   // he is there: his run does not carry him on
			heSpot = HelpFront();
			if (!Walkable(leader.pos, heSpot) || (heSpot.xy - pos.xy).Length() > 24.0) heSpot = pos;
			heOn = true; nRescue++; Say("RESCUE he is on you");
		}
		sv.GetInt("down.help", "", leader.PlayerNumber(), 0, self);
		Vector2 left = heSpot.xy - pos.xy;                          // the last of the way, on his knee
		vel.xy = (0, 0);
		if (left.Length() > 3.0) vel.xy = left * 0.2;
		foe = null; hadFoe = false;
		wantYaw = AngleTo(leader);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = leader.pos + (0, 0, leader.height * 0.6);
		wantGesture = 5;
		if (InStateSequence(CurState, FindState("See"))) SetStateLabel("Spawn");
		stalls = 0; bump = 0; markTic = level.maptime; markDist = 1000000.0;
		return true;
	}

	// is this the monster you owe?
	bool YouOwe(Actor v)
	{
		if (!heDown || v == null) return false;
		let sv = HeAsk();
		return sv != null && sv.GetInt("down.mark", "", 0, 0, v) == 1;
	}

	// you are both DOWN: his target and yours are his to finish (the one time besides THAT ONE that rule 3 gives way)
	bool LastStand(Actor v) { return isDown && heDown && v != null && (v == downedBy || YouOwe(v)); }

	// (marine.zs Downed) he shoots from his knee while you are DOWN too
	void DownedFight()
	{
		if (!heDown) { foe = null; hadFoe = false; return; }
		if (downedBy != null && Hostile(downedBy) && Distance3D(downedBy) < SIGHT && CheckSight(downedBy) && (foe == null || !YouOwe(foe)))
		{
			foe = downedBy; foeSeen = level.maptime; foeAt = foe.pos;
		}
		Fight();
		if (foe != null) wantYaw = aimYaw;
	}
}
