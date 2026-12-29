// RSQ Companion: A HIGH FIVE, AND A SALUTE (work order E1, D2). Run on the rig: notes/TO_TEST.md.
//
// A HIGH FIVE. After a fight that was a hard one (his own measure of it, brain.zs, over FV_HARD) and is over, if you are near and he sees you,
// he puts his hand up for you, for FV_WAIT tics. In the headset, touch it with your hand; on a flat screen, Use. Or you start it: an OPEN hand
// held up at him, level with your eyes or higher, and he puts his up. (A shut one up there is still "stay": hands.zs.)
//   His arm is filmed: Carnegie Mellon 141_22, "High Five", from the hips up and mirrored (clips.txt, "five"), stopped where the hand is
//   highest, its tic 23. It counts for his trust as a fist bump does. The sound is Doom's own (misc/chat2), as the bump's.
// A SALUTE. Once a map, when the last monster of it is dead and he sees you: his gun goes down and his hand to his brow.
//   There is no salute on film (the index was searched, 2026-12-24 17:26), so where his hand goes is worked out from where his own eye is
//   (headlock.zs BrowHand). FOR HIS EYE: does it read as a salute?
// Switch: Between Fights (rsqco_idle), as his other manners. NUMBERS: this lane's.

extend class RSQCO_Marine
{
	const FV_HARD = 60;
	const FV_WAIT = 140;
	const FV_NEAR = 150.0;          // (110 at first: at ease he stands 110 off, launch next5)
	const FV_TOP = 23.0;            // the film's tic with the hand highest
	const FV_TOUCH = 13.0;          // units between your hand and his
	const FV_ASK = 10;              // tics your open hand is up before he answers
	const SL_FOR = 60;

	bool fvOn, fvMet;
	int fvEnd, fvNext, fvHeld, fvPeak, fvQuiet;
	int slTic; bool slDone;
	bool fvUse;
	int nFive, nFiveLeft, nSalute;
	int fvWith, fvRest;             // as bmWith and bmRest, bump.zs

	bool Saluting() { return slTic > 0 && level.maptime < slTic + SL_FOR; }

	// your open hand, up and toward him
	private bool FiveAsked()
	{
		if (bmHands == null) bmHands = RSQCO_Hands(EventHandler.Find("RSQCO_Hands"));
		if (bmHands == null || !RSQCO_Hands.InVR(leader)) return false;
		for (int h = 0; h < 2; h++)
		{
			if (bmHands.HisGrip(leader, h) || !bmHands.Bare(leader.player, h) || bmHands.Busy(leader, h)) continue;
			Vector3 p = h == 0 ? leader.AttackPos : leader.OffhandPos;
			if (p.z < leader.player.viewz - 2.0) continue;
			Vector2 toHim = pos.xy - leader.pos.xy, arm = p.xy - leader.pos.xy;
			double gap = max(toHim.Length(), 1.0);
			if ((arm dot toHim) / gap > 8.0) return true;
		}
		return false;
	}

	private bool FiveBegin(String why)
	{
		if (!body.DoArm("five", AngleTo(leader), 1.5)) return false;
		fvOn = true; fvMet = false;
		fvEnd = level.maptime + FV_WAIT;
		fvNext = level.maptime + 700;
		Say("FIVE his hand is up: " .. why);
		return true;
	}

	// once a tic after Fight() (marine.zs Think). True while his hand is up or he salutes
	bool FiveTick()
	{
		int now = level.maptime;
		if (leader == null || leader.player == null || body == null) return false;
		bool use = (leader.player.cmd.buttons & BT_USE) != 0;
		bool press = use && !fvUse;
		fvUse = use;
		fvPeak = max(fvPeak, bnPeak);
		fvQuiet = (foe != null || bnWho.Size() > 0) ? 0 : fvQuiet + 1;
		if (fvOn)
		{
			if (!body.ArmIn("five")) { fvOn = false; return false; }
			if (foe != null || now < hurtTic + 5) { body.shotOn = false; fvOn = false; return false; }
			vel.xy = (0, 0);
			wantYaw = AngleTo(leader);
			angle += clamp(DeltaAngle(angle, wantYaw), -15.0, 15.0);
			if (fvMet)                                                  // (his arm comes down)
			{
				if (now < fvRest && body.part[RSQCO_Body.P_HAND_L] != null) EhRest(fvWith, body.part[RSQCO_Body.P_HAND_L].pos, "open");
				return true;
			}
			if (body.ShotAt() >= FV_TOP) body.shotRate = 0;             // up: held
			if (body.shotRate > 0) return true;
			bool met = false;
			if (RSQCO_Hands.InVR(leader))
			{
				Actor mine = body.part[RSQCO_Body.P_HAND_L];
				for (int h = 0; h < 2 && mine != null; h++)
				{
					Vector3 p = h == 0 ? leader.AttackPos : leader.OffhandPos;
					if ((p - mine.pos).Length() < FV_TOUCH) { met = true; fvWith = h; fvRest = now + 8; }
				}
			}
			else met = press && Distance2D(leader) < 80.0;
			if (met)
			{
				fvMet = true; nFive++;
				A_StartSound("misc/chat2", CHAN_AUTO, 0, 1.0, ATTN_NORM, 1.3);
				Trusted(TR_BUMP, "a high five");
				body.shotRate = 1.5;
				Say("FIVE met");
			}
			else if (now > fvEnd || Distance2D(leader) > FV_NEAR * 1.6) { fvMet = true; nFiveLeft++; body.shotRate = 1.2; Say("FIVE left hanging"); }
			return true;
		}
		if (Saluting())
		{
			if (foe != null || now < hurtTic + 5) { slTic = 0; return false; }
			vel.xy = (0, 0);
			wantYaw = AngleTo(leader);
			angle += clamp(DeltaAngle(angle, wantYaw), -15.0, 15.0);
			return true;
		}
		if (!IdleOn() || foe != null || !OnFloor() || body.shotOn || !body.captured || now < hurtTic + 70 || staying) { fvHeld = 0; return false; }
		if (Distance2D(leader) > 400.0 || !idSees) return false;
		// ---- the last of them
		if (!slDone && level.total_monsters > 0 && level.killed_monsters >= level.total_monsters && fvQuiet > 50)
		{
			slDone = true; slTic = now; nSalute++;
			Say("SALUTE the map is clear");
			return true;
		}
		if (now < fvNext) return false;
		if (Distance2D(leader) < FV_NEAR && Distance2D(leader) > 24.0)
		{
			fvHeld = FiveAsked() ? fvHeld + 1 : 0;
			if (fvHeld >= FV_ASK) { fvHeld = 0; return FiveBegin("yours is"); }
		}
		if (fvQuiet > 70 && fvPeak >= FV_HARD)
		{
			// (he comes over to you for it: at ease he stands anywhere from 70 to 160 off, and at 111 he never put it up. Launch next3)
			if (InHisView(pos) && Distance2D(leader) > 70.0 && Distance2D(leader) < 320.0 && fvQuiet < 350 && CanWalkTo(leader.pos))
			{
				Vector2 d = leader.pos.xy - pos.xy;
				vel.xy = d.Unit() * min(6.0, d.Length() * 0.1);
				wantYaw = atan2(d.y, d.x); wantGesture = 1;
				angle += clamp(DeltaAngle(angle, wantYaw), -15.0, 15.0);
				wantLook = leader.pos + (0, 0, leader.height * 0.9);
				if (!InStateSequence(CurState, FindState("See"))) SetStateLabel("See");
				holding = false; stalls = 0; bump = 0;
				markTic = now; markDist = 1000000.0; markPos = pos; markAt = at;
				return true;
			}
			if (Distance2D(leader) < FV_NEAR && InHisView(pos)) { fvPeak = 0; return FiveBegin("that was a hard one"); }
			if (fvQuiet > 700) fvPeak = 0;                              // (the moment has gone)
		}
		return false;
	}
}
