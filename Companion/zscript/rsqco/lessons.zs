// RSQ Companion: HIS OWN WING OF THE TRAINING HALL (RSQ Controls' map RSQCLASS, rooms 24 to 31; the owner, 2026-12-24 18:51: "we need a dedicated training room for the companion, we have one, but
// it needs to cover all of his features"). In those rooms, and on his stage (room 21), HE IS HIMSELF: what hall.zs holds back in the others (1 v 1, hunts, his gadgets, his squad, what he
// throws you, his calls) is on. HallHolds() says which it is; every file that used to ask InHall() for that asks it instead.
//   GetInt "n"      "<what>": how many times he has done it (LsCount)
//   GetInt "cue"    "<move>", objectArg the monster: he does this one move, now, at that one, and no other till it is done or LS_FOR tics are over. Returns 1. "" ends it
//   GetInt "cued"   1 while a cue is on
//   GetInt "set"    "<what>", intArg: a thing made ready for a lesson (LsSet)
//   GetInt "state"  "<what>" (LsState)
//   GetString "gun.other"  a weapon class of the pack's that he has not got as his main or his heavy, "" none
extend class RSQCO_Marine
{
	const LS_FOR = 280;             // 8 s
	const HA_R_HIS = 24;            // the first of his rooms (RSQ Controls classes.zs R_ORDERS)
	const HA_R_SQUAD = 31;          // ...and the one the squad brain is on in, no other (R_SQUAD: SQUAD TACTICS, owner 2026-12-25 14:48: "he has new features and needs another pass")
	String lsCue; int lsEnd, lsWas; Actor lsAt;

	bool HallHis() { int k = HallRoom(); return k == HA_R_RIP || k >= HA_R_HIS; }
	bool HallHolds() { return InHall() && !HallHis(); }
	bool HallTactics() { return HallRoom() == HA_R_SQUAD; }
	bool Cued(String what) { return lsCue == what; }

	int LsCount(String w)
	{
		if (w == "saw") return nSawBack; if (w == "bash") return nBash; if (w == "nade") return nNade; if (w == "hookkick") return nHookKick;
		if (w == "whip") return nCrack; if (w == "saber") return nSlash + nChop; if (w == "upper") return nUpper; if (w == "headlock") return nHold;
		if (w == "headlock.yours") return nHoldYours; if (w == "mine") return nGadget; if (w == "call") return nCall; if (w == "caught") return nCaught;
		if (w == "five") return nFive; if (w == "shoulder") return nShoulder; if (w == "given") return nGiven; if (w == "taken") return nTaken;
		if (w == "screen") return nScreen; if (w == "rescue") return nRescue; if (w == "reload") return nReload; if (w == "kills") return nKills;
		if (w == "duel") return nDuel; if (w == "duel.won") return nDuelWon; if (w == "duel.lost") return nDuelLost; if (w == "hunt") return nHunt;
		if (w == "sit") return nFloor; if (w == "pose") return nPose; if (w == "orders") return nOrder; if (w == "up") return nUp;
		let sq = hand != null ? hand.squad : null;
		if (sq != null)
		{
			if (w == "round") return sq.nArrived; if (w == "round.yours") return sq.nYours; if (w == "big") return sq.nBig;
			if (w == "door") return sq.nStack; if (w == "helped") return sq.nHelped; if (w == "men") return 1 + hand.mates.Size();
		}
		if (w == "look") { let wc = RSQCO_WristCam(EventHandler.Find("RSQCO_WristCam")); return wc ? wc.nLook : 0; }
		return -1;
	}
	int LsState(String w)
	{
		if (w == "kitted") return Kitted() ? 1 : 0;
		if (w == "levels") return LevelsOn() ? 1 : 0;
		if (w == "nades") return NadesOn() && NadeAmmo() != null ? 1 : 0;
		if (w == "that") return thatFoe != null ? 1 : 0;
		if (w == "holdfire") return holdFire ? 1 : 0;
		if (w == "duel") return duelOn ? 1 : 0;
		if (w == "duel.live") return DuelLive() ? 1 : 0;
		if (w == "saberduel") return svOn ? 1 : 0;
		if (w == "hunting") return hunting ? 1 : 0;
		if (w == "sitting") return rsNow != RS_NONE ? 1 : 0;
		if (w == "youdown") return youDown ? 1 : 0;
		if (w == "melee") return MeleeHasPack() ? 1 : 0;
		return -1;
	}
	// is what this move needs loaded, and switched on? (Every Toy does not matter here: a cue has it on)
	bool LsCan(String w)
	{
		if (hand == null || hand.series == null) return false;
		int m = w == "saw" || w == "bash" ? RSQCO_Series.M_SAW : w == "nade" ? RSQCO_Series.M_GRENADE : w == "hookkick" ? RSQCO_Series.M_GRAPPLE : w == "whip" ? RSQCO_Series.M_WHIP
			: w == "saber" ? RSQCO_Series.M_SABER : w == "upper" ? RSQCO_Series.M_MELEE : w == "mine" ? RSQCO_Series.M_GADGETS : -1;
		return m < 0 || hand.series.has[m];
	}
	int LsSet(String w, int v, Object o)
	{
		int now = level.maptime;
		class<Inventory> am = NadeAmmo();
		if (w == "nades") { if (am != null && CountInv(am) < v) GiveInventory(am, v - CountInv(am)); nadeNext = now; return 1; }
		if (w == "rounds") { roundsOf = Gun(); rounds = min(rounds, v); return 1; }
		if (w == "call") { clNext = 0; clSaid.Clear(); clWhen.Clear(); return 1; }
		if (w == "gift")
		{
			shMap = level.MapName; shStims = max(shStims, 1); shTic = 0; bnKindNext = 0;
			// (your gun's own ammo, so that he has some to throw)
			let p = leader ? leader.player : null;
			class<Ammo> at = p && p.ReadyWeapon ? p.ReadyWeapon.AmmoType1 : null;
			if (v == 1 && at != null) { int want = max(1, GetDefaultByType(at).Amount) * 4; if (CountInv(at) < want) GiveInventory(at, want); }
			return 1;
		}
		if (w == "calm") { foe = null; hadFoe = false; thatFoe = null; lastFoeTic = -SIT_AFTER * 2; hurtTic = -SIT_AFTER; bnDanger = 0; bnPeak = 0; health = HEALTH_FULL; staying = false; sent = false; holdFire = false; return 1; }
		if (w == "five") { fvNext = 0; fvQuiet = 100; fvPeak = max(fvPeak, 90); idSees = true; return 1; }
		if (w == "sit") { rsStill = SIT_AFTER + 5; lastFoeTic = -SIT_AFTER * 2; return 1; }
		if (w == "down") { let by = Actor(o); if (isDown || by == null) return 0; stOn = null; staying = false; GoDown(by); return isDown ? 1 : 0; }
		if (hand != null && (w == "squad" || w == "plan" || w == "floor" || w == "mate.down" || w == "mate.up" || w == "real")) return LsSquadSet(w, v, Actor(o));
		if (w == "play") { duReal = false; duYou = DU_PRETEND; duHim = DU_PRETEND; return 1; }         // (a duel that hurts nobody, whatever Real Duel Damage says)
		if (w == "duel.off") { if (duelOn) DuelOver("the room says so"); against = false; return 1; }
		if (w == "at") { let a = Actor(o); if (a != null) HallPut(a.pos.xy); return 1; }
		return 0;
	}
	// SQUAD TACTICS. "squad": so many of them. "plan": the one thing they are to do now, 1 go round, 2 hold the front, 3 the big one, 4 a man down, 5 a doorway; the others wait.
	// "mate.down", o where: one of the others is DOWN there. "mate.up": whoever is down is up
	int LsSquadSet(String w, int v, Actor o)
	{
		int now = level.maptime;
		if (w == "squad") { hand.lsSquad = v; return 1; }
		// "real": from here on nothing in SQUAD TACTICS is a lesson. They choose where they stand, they can be hurt, they fight as on a map; 0 and it is the lesson again.
		// (In the lessons no marine takes a place of his own, and none can be hit: notes/HANDOFF_SQUAD_AND_TRAINING_ROOM.md 5)
		if (w == "real") { if (v == 0 || (AtHall() && (HallTactics() || hand.lsReal))) { hand.lsReal = v != 0; return 1; } return 0; }
		if (w == "mate.up")
		{
			for (int i = 0; i < hand.mates.Size(); i++) if (hand.mates[i] != null && hand.mates[i].isDown) hand.mates[i].GetUp("the lesson", HEALTH_FULL);
			return 1;
		}
		if (w == "mate.down")
		{
			if (o == null || hand.mates.Size() == 0 || hand.mates[0] == null || hand.mates[0].isDown) return 0;
			let m = hand.mates[0];
			if (m.sqRole != 0) m.SqLeave("the lesson", false);
			m.HallPut(o.pos.xy);
			m.GoDown(o);
			return m.isDown ? 1 : 0;
		}
		let sq = hand.squad;
		if (sq == null) return 0;
		if (w == "floor")                                       // (the room has changed under them: what they had felt out of it is wrong)
		{
			sq.Off("the floor has moved");
			hand.tac = null;                                    // (and the level's map: it had every square at its old height. Felt out again from where you stand, a second or two)
			for (int i = -1; i < hand.mates.Size(); i++) { let m = i < 0 ? hand.marine : hand.mates[i]; if (m != null) { m.WsForget(); m.HallTrail(); } }
			return 1;
		}
		if (v == 1) sq.roundNext = min(sq.roundNext, now); else sq.roundNext = max(sq.roundNext, now + 70);
		if (v == 2) sq.holdNext = min(sq.holdNext, now); else sq.holdNext = max(sq.holdNext, now + 70);
		for (int i = -1; i < hand.mates.Size(); i++)
		{
			let m = i < 0 ? hand.marine : hand.mates[i];
			if (m == null) continue;
			// (nothing else of theirs comes between: no neck held, no kick, no throw, no high five, no sitting down)
			m.hlNext = max(m.hlNext, now + 35); m.hkkNext = max(m.hkkNext, now + 35); m.nadeNext = max(m.nadeNext, now + 35); m.ucNext = max(m.ucNext, now + 35); m.sawNext = max(m.sawNext, now + 35);
			m.fvNext = max(m.fvNext, now + 70); m.sgRetNext = max(m.sgRetNext, now + 70);
		}
		return 1;
	}
	void LsBegin(String w, Actor v)
	{
		if (w == "" || v == null || !LsCan(w) || isDown || body == null) { lsCue = ""; return; }
		lsCue = w; lsAt = v; lsEnd = level.maptime + LS_FOR; lsWas = LsCount(w);
		staying = false; sent = false; stOn = null; holdFire = false;
		health = HEALTH_FULL;
		if (w == "nade") LsSet("nades", 2, null);
		if (w == "mine") { gtMap = level.MapName; gtMines = max(gtMines, 1); }
		if (w == "saber") sbRow = 0;
		// (what is on its way is not cut: the next tic waits for his body)
		Say(String.Format("LESSON %s at a %s", w, v.GetClassName()));
	}
	// Once a tic, before he thinks (marine.zs Think): the cue's monster is his, its move is due, the others are not
	void LsTick()
	{
		if (lsCue == "") return;
		int now = level.maptime;
		if (!HallHis() || now > lsEnd || lsAt == null || lsAt.health <= 0 || LsCount(lsCue) > lsWas) { Say(String.Format("LESSON %s over: %s", lsCue, LsCount(lsCue) > lsWas ? "done" : "not done")); lsCue = ""; return; }
		foe = lsAt; hadFoe = true; foeSeen = now; foeAt = lsAt.pos;
		bnHardTic = 0;
		nextShot = max(nextShot, now + 4);                          // (his gun is quiet meanwhile)
		sawNext = Cued("saw") ? 0 : max(sawNext, now + 5);
		hkkNext = Cued("hookkick") ? 0 : max(hkkNext, now + 5);
		if (Cued("hookkick")) hookNext = 0;
		nadeNext = max(nadeNext, now + 5);
		whTic = Cued("whip") ? min(whTic, now) : max(whTic, now + 5);
		ucNext = Cued("upper") ? min(ucNext, now) : max(ucNext, now + 5);
		hlNext = Cued("headlock") ? min(hlNext, now) : max(hlNext, now + 5);
		if (!Cued("saber") && sbMove == SB_NONE && !sbOut) sbTic = max(sbTic, now + 5);
		if (Cued("bash")) { mlAt = lsAt; if (mlMove == ML_NONE) { mlRow = ML_BOOT - 1; mlTic = min(mlTic, now); } } else mlTic = max(mlTic, now + 5);
		gtNext = Cued("mine") ? min(gtNext, now) : max(gtNext, now + 5);
		if (Cued("nade") && body != null && !body.shotOn && nadeWind <= 0 && NadeGood(lsAt.pos)) NadeBegin(lsAt.pos, "the lesson");
	}
	String LsOther()
	{
		if (hand == null || hand.guns == null || !Kitted()) return "";
		LoadoutRead();
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			let g = hand.guns.guns[i];
			if (g == own || g == Sidearm() || Given(g) || g.shot != RSQCO_Gun.S_HITSCAN) continue;
			class<Weapon> wc = g.weapon;
			if (wc != null) return g.weapon;
		}
		return "";
	}
}
