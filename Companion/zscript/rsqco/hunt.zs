// RSQ Companion: HE HUNTS YOU, HE IS AGAINST YOU, YOU BREAK UP AND TEAM UP (the owner, 2026-12-24 03:30: "someone we can 1 v 1, be
// hunted, work with, work against, team up, break up"). Run on the rig: notes/TO_TEST.md. Built on the 1 v 1 (duel.zs): the same fight, the same
// real damage switch, the same end, DOWN on one side and a hand up.
//
// HUNT ME (an order; again, and it is called off). He goes. When you next look he is nowhere: he is put on ground YOU HAVE WALKED, at
//   least HU_NEAR back along your trail and out of your sight, and after HU_HEAD tics he comes down that trail after you. It is the one
//   way in the map that is known to be open to him, doors and lifts and teleporters included. So he comes from behind, unless you
//   go back on yourself. No trail long enough yet: a shake of the head.
//   YOU HAVE ONE WARNING: a single knock in the controller on the side he is, when he comes within HU_KNOCK unseen; not again
//   for HU_AGAIN tics. (In the headset; Controller Pulse.) And his boots, and his laser.
//   He is never put beside you. Where the ladder would do that (marine.zs CatchUp) he is put back on your trail, out of sight.
//   MONSTERS go on being monsters: one that hurts you does not end it, as it does a 1 v 1. One that puts you DOWN does, and he
//   comes and gets you up. One that puts him DOWN does too.
// AGAINST ME (an order; again, and it is over). The same, over and over until you leave the map: when a round is over and you are both on
//   your feet he goes, and HU_REST tics later the next begins. Between rounds and in them he does nothing for you: no shots at monsters,
//   no gifts, no calls. If a monster puts you DOWN he does not come. If HE did, he does.
// BREAK UP AND TEAM UP (Trust Can Break You Up, on). His trust in you is a number you never see (trust.zs). At BR_BREAK or under
//   he has had enough: he is against you, by himself, on this map and the next, and takes no orders. TO WIN HIM BACK beat him and
//   then get him up with your own hand: each time is worth BR_MEND, and at BR_TEAM he is your partner again. It takes about two.
//   From the trust he starts with, that is seven times left lying DOWN with nobody coming.
// ALL NUMBERS ARE THIS LANE'S OWN, none tried.
// A GAME SAVED IN THE MIDDLE OF IT: your trail is not saved (handler.zs), and without it he had one crumb to go by, the one under your feet: he would have
//   walked straight at you, not seeing you, or the hunt was over. While he is against you he keeps a copy, and puts it back (HuKeep). NOT COMPILED, NOT RUN.
// WITH HE THINKS FOR HIMSELF ON (rsqco_brain) he does not know where you are: he is given hints, and must see or hear you himself: rival.zs.

class RSQCO_CmdHunt : RSQCO_Command
{
	Default { Tag "Rip: Hunt Me"; Inventory.Icon "RQCIHU"; }
	override bool Give(RSQCO_Marine him) { him.HuntAsk(false); return true; }
}
class RSQCO_CmdAgainst : RSQCO_Command
{
	Default { Tag "Rip: Against Me"; Inventory.Icon "RQCIAG"; }
	override bool Give(RSQCO_Marine him) { him.HuntAsk(true); return true; }
}

extend class RSQCO_Marine
{
	const HU_NEAR = 1000.0;         // back along your trail, at the least
	const HU_LEAST = 500.0;         // ...or this, when there is no more of it
	const HU_FAR = 5000.0;
	// HU_HEAD (a setting now: tune.zs) was 350;            // 10 s
	// HU_REST (a setting now: tune.zs) was 700;            // 20 s
	const HU_KNOCK = 640.0;
	const HU_AGAIN = 700;
	const BR_BREAK = 10;
	const BR_TEAM = 25;
	const BR_MEND = 10;

	bool hunting;                   // this duel is a hunt
	bool against;                   // ...and there will be another
	bool broken;                    // ...because he broke with you
	bool downByHim;                 // you are DOWN and he did it: he will get you up
	int dbTic;                      // ...since this tic (RSQ SlowMo's own word for it comes a tic later)
	const HU_PACE = 7.0;            // units a tic while you do not see him: he does not run up behind you
	int huNext, huKnock;
	int nHunt, nBreak, nTeam;
	Array<double> huX, huY, huZ; Array<int> huK, huL;       // your trail, as it was last tic
	int huBase, huSerial;
	transient CVar cvBreak;

	// he does nothing for you just now
	bool NotYours() { return duelOn || against; }
	void NoOrder() { refused = true; ackTics = 30; Say("ORDER refused: he is against you"); }

	// (rival.zs RivalTick) once a tic. A copy of 400 crumbs at the most, and only when there is a new one: every second or third tic while you run
	private void HuKeep()
	{
		if (!duelOn && !against)
		{
			if (huX.Size() > 0) { huX.Clear(); huY.Clear(); huZ.Clear(); huK.Clear(); huL.Clear(); }
			return;
		}
		if (huX.Size() > 0 && huSerial != hand.serial)
		{
			// a game loaded: another trail has begun, or none yet. The old one, and then what there is of the new
			Array<double> nx, ny, nz; Array<int> nk, nl;
			nx.Copy(hand.tx); ny.Copy(hand.ty); nz.Copy(hand.tz); nk.Copy(hand.tk); nl.Copy(hand.tl);
			hand.tx.Copy(huX); hand.ty.Copy(huY); hand.tz.Copy(huZ); hand.tk.Copy(huK); hand.tl.Copy(huL);
			for (int i = 0; i < nx.Size(); i++)
			{
				hand.tx.Push(nx[i]); hand.ty.Push(ny[i]); hand.tz.Push(nz[i]); hand.tk.Push(nk[i]); hand.tl.Push(nl[i]);
			}
			hand.tbase = huBase; hand.serial = huSerial;        // (so his place on it is his place still: marine.zs Think, seenSerial)
			Say(String.Format("HUNT a game loaded: your trail again, %d crumbs", hand.tx.Size()));
		}
		int n = hand.tx.Size();
		if (n == 0 || (n == huX.Size() && huBase == hand.tbase && huSerial == hand.serial && huX[n - 1] == hand.tx[n - 1] && huY[n - 1] == hand.ty[n - 1])) return;
		huX.Copy(hand.tx); huY.Copy(hand.ty); huZ.Copy(hand.tz); huK.Copy(hand.tk); huL.Copy(hand.tl);
		huBase = hand.tbase; huSerial = hand.serial;
	}

	void HuntAsk(bool all)
	{
		if (broken || HallHolds()) { refused = true; ackTics = 30; Say("HUNT he takes no orders"); return; }
		if (SdAsk(all)) return;                                 // (a fight of sides, begun or called off: sides.zs)
		if (against) { against = false; if (duelOn) DuelOver("called off"); ackTics = 30; refused = false; Say("AGAINST over"); return; }
		if (duelOn) { DuelOver("called off"); return; }
		if (!HuntBegin())
		{
			if (!all) return;
			huNext = level.maptime + 175;                           // (against you: he waits until there is a trail)
			refused = false;
		}
		against = all;
		if (all) Say("AGAINST begins");
	}

	bool HuntBegin()
	{
		int spot = HuntSpot();
		if (spot < 0) { refused = true; ackTics = 30; Say("HUNT refused: not enough of your trail behind you"); return false; }
		foe = null; hadFoe = false; thatFoe = null;                 // (a monster in his sights stops a 1 v 1 from starting, not this)
		DuelAsk();
		if (!duelOn) return false;
		hunting = true;
		duGo = level.maptime + HU_HEAD;
		huKnock = level.maptime + HU_HEAD;
		HuntPut(spot);
		nHunt++;
		Say(String.Format("HUNT begins in %d tics, %d from you, %d crumbs back", HU_HEAD, Distance2D(leader), hand.Newest() - spot));
		return true;
	}

	// a crumb of your trail to start from, unseen by you: anywhere from HU_NEAR to HU_FAR back; -1 none
	int HuntSpot()
	{
		if (hand == null || leader == null || hand.tx.Size() < 12) return -1;
		int n = hand.tx.Size();
		Array<int> good;
		int second = -1;
		double back = 0;
		Vector3 here = pos;
		for (int i = n - 2; i >= 0 && good.Size() < 24; i--)
		{
			double dx = hand.tx[i + 1] - hand.tx[i], dy = hand.ty[i + 1] - hand.ty[i];
			double stride = sqrt(dx * dx + dy * dy);
			back += min(stride, 64.0);                              // (a teleporter's leap is not walking)
			if (back > (HallHis() ? HU_NEAR * 1.6 : HU_FAR)) break;      // (in his room of the hall: a room or two back, not the whole wing)
			if (back < HU_LEAST || (i & 3) != 0 || hand.tk[i] == RSQCO_Handler.CR_AIR) continue;
			Vector3 c = (hand.tx[i], hand.ty[i], hand.tz[i]);
			if ((c.xy - leader.pos.xy).Length() < HU_LEAST * 0.6) continue;
			if (!PlaceAt(c)) continue;
			bool seen = CheckSight(leader);
			SetOrigin(here, false);
			if (seen) continue;
			if (back >= HU_NEAR) good.Push(i); else second = i;
		}
		SetOrigin(here, false);
		if (good.Size() > 0) return hand.tbase + good[random[RSQCO_Move](0, good.Size() - 1)];
		return second >= 0 ? hand.tbase + second : -1;
	}

	void HuntPut(int crumb)
	{
		int i = crumb - hand.tbase;
		if (i < 0 || i >= hand.tx.Size()) return;
		Vector3 old = pos;
		bool saw = InHisView(old) && CheckSight(leader);
		Vector3 c = (hand.tx[i], hand.ty[i], hand.tz[i]);
		if (!PlaceAt(c)) return;
		if (saw) SpawnTeleportFog(old, true, false);
		if (body != null) body.snap = true;
		// (what was carrying him where he was: a chain would pull him back to it, a ledge would lift him here)
		if (hkkPhase != 0) HkkDrop("he goes hunting"); else if (hookPhase != 0) HookEnd("he goes hunting");
		mantleTics = 0; shoveTics = 0; hopAt = 0;
		vxLeap = 0; vxHop = 0;
		if (cuStep != 0) CuClear();                                 // (a way from where he was is none from here: cutoff.zs, mapway.zs)
		if (mwWhy != 0) MwDrop();
		heftS = 0; heftV = 0;
		vel = (0, 0, 0);
		at = crumb;
		directOk = false; forceTrail = 0;
		holding = false;
		stalls = 0; bump = 0; farTics = 0; badTics = 0; waitTics = 0;
		markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
		lastPos = pos;
		foe = null; hadFoe = false;
	}

	// (marine.zs CatchUp) he has lost the way. true: he was put on your trail again, not beside you
	bool HuntLost(String why)
	{
		if (!duelOn || !hunting) return false;
		int spot = HuntSpot();
		if (spot < 0) { DuelOver("he lost you"); return false; }
		HuntPut(spot);
		seeTic = level.maptime;
		nextShot = max(nextShot, level.maptime + 35);
		Say(String.Format("HUNT %s: on your trail again, %d from you", why, Distance2D(leader)));
		return true;
	}

	// once a tic, before anything that moves him (Think; he is not DOWN). true: he does nothing else this tic
	bool HuntTick()
	{
		int now = level.maptime;
		if (duelOn && hunting)
		{
			if (now < duGo) { vel.xy = (0, 0); wantGesture = 0; if (InStateSequence(CurState, FindState("See"))) SetStateLabel("Spawn"); return true; }
			if (now >= huKnock && Distance2D(leader) < HU_KNOCK)
			{
				huKnock = now + HU_AGAIN;
				if (!CheckSight(leader) || !InHisView(pos)) { PulseAsk(1, CallSide(self)); Say(String.Format("HUNT he is near: %d", Distance2D(leader))); }
			}
			return RvHunt();        // (rival.zs: where he goes, and that he does not know where you are)
		}
		if (duelOn || !against || HallHolds()) return false;
		// ---- between two rounds
		if (heDown) { huNext = now + HU_REST; return false; }       // you are DOWN by his hand: he gets you up (rescue.zs)
		if (youDown || leader.health <= 0 || huNext == 0) huNext = now + HU_REST;
		if (now >= huNext)
		{
			huNext = 0;
			if (!HuntBegin()) { huNext = now + 175; refused = false; ackTics = 0; }     // (no trail to hide on yet: again in 5 s)
			if (duelOn) return true;
		}
		if (psOn) PoseDrop("he is against you");                    // (PoseTick is not reached: he would hold it, with no gun)
		vel.xy = (0, 0);
		foe = null; hadFoe = false;
		if (CheckSight(leader)) wantYaw = AngleTo(leader);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = leader.pos + (0, 0, leader.height * 0.8);
		wantGesture = 0;
		if (ackTics > 0) { ackTics--; wantGesture = refused ? 4 : 3; }
		if (InStateSequence(CurState, FindState("See"))) SetStateLabel("Spawn");
		return true;
	}

	// ------------------------------------------------------------------------------------------------ break up, team up
	bool BreakOn()
	{
		if (cvBreak == null) cvBreak = CVar.FindCVar("rsqco_breakup");
		if (cvTrust == null) cvTrust = CVar.FindCVar("rsqco_trust");
		return (cvBreak == null || cvBreak.GetBool()) && (cvTrust == null || cvTrust.GetBool());
	}

	// (trust.zs, whenever it moves, and once as a map begins)
	void TrustTurns()
	{
		if (!trRead || leader == null) return;
		if (!broken && BreakOn() && trust <= BR_BREAK)
		{
			broken = true; against = true; huNext = level.maptime + HU_REST;
			if (duelOn) DuelOver("he has had enough");
			refused = true; ackTics = 60;
			nBreak++;
			Say(String.Format("BREAK UP trust %d", trust));
		}
		else if (broken && (trust >= BR_TEAM || !BreakOn()))
		{
			broken = false; against = false;
			if (duelOn) DuelOver("you are partners again");
			refused = false; ackTics = 60;
			nTeam++;
			Say(String.Format("TEAM UP trust %d", trust));
		}
	}

	// (Used, marine.zs) you got him up with your own hand after beating him
	void Mended()
	{
		if (broken) Trusted(BR_MEND, "you beat him and gave him your hand");
	}
}
