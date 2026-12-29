// RSQ Companion: SIDES. You against Rip and his men, or you and some of them against him and the rest. NOT COMPILED, NOT RUN.
//
// THE OWNER, 2026-12-25 15:06: "eventually do squad combat where we fight against out boi and his team, or with them". The plan it is built by: notes/HANDOFF_SQUAD_AND_TRAINING_ROOM.md 5 to 7.
//
// HOW IT BEGINS AND ENDS. The order AGAINST ME (hunt.zs), with a Squad Size of 2 or 3 and Against Me Teams (rsqco_sides) not on Rip Alone. Taken again it is over, and so it is when you leave the
//   map, when you die, when a monster puts you DOWN (Rip comes for you), and when there is nobody left but Rip. Then all of them are yours again, on their feet and well.
//   Never by itself: when he has had enough of you (hunt.zs, broken) it is he alone, as ever. Not in the Break Room or the training hall. 1 v 1 and Hunt Me are Rip alone as they were.
//   THE KINDS   All Of Them: you alone against Rip and his men. One With You, Two With You: so many of the others stay yours. There are never more than there are (mates.zs MT_MOST).
//   A ROUND     two knocks: they are gone, on ground you have walked, unseen by you, and have the head start of a hunt (no trail yet: they walk off from you). One knock: it begins.
//   DOWN        a man with nothing left is DOWN. One of his side gets him up in SQ_LIFT tics, with half of what he had. Use on one of yours gets him up as ever; on one of theirs it does nothing.
//               You as well: three knocks, his own sound at going DOWN, the edges red. They let you be, your shots do nothing to them, and one of yours comes and gets you up. Alone, it is lost.
//   IT IS LOST  by the side that has nobody standing. Those who won nod, those who lost shake their heads. It counts as a 1 v 1 does (duel.zs nDuelWon, rival.zs RvOver). Rest, and the next round.
//   DAMAGE      Real Duel Damage off: DU_PRETEND points each, and nobody is hurt. On: your health and theirs; the hit that would kill you puts you DOWN instead, and after the round you have the
//               health you began it with. A monster hurts them as ever and ends nothing; what put one of them DOWN is owed as ever, too.
//
// WHO IS AGAINST WHOM is one question, RSQCO_Sides.Foe(a, b), and everybody asks it: whom they may shoot, whose shot hits, whose goes through, what hurts, what is dodged. With no such fight on
//   (sdOf null) it answers what the 1 v 1 always did, and nothing else in this file runs.
//
// THEIR PLAN is a squad's plan of its own (RSQCO_SidePlan, one for each side), beside the one against monsters, which waits meanwhile (squad.zs SquadTick):
//   WHAT THEY KNOW  only what one of them sees or hears; what one knows all of his side know. Eyes as in a hunt: the way his head points, longer to notice the further off (rival.zs). Ears: a shot,
//                   a run, near by; about where, not where. Being hit says about where from. With nothing at all for a while: a hint, a place of yours some seconds old and never near you.
//                   Nothing here reads where you are but the sight, the ears and the hint. YOURS know what you see, too.
//   GO ROUND        two standing or more: one goes in by another gate of the room you were seen in, or round to your side, his gun quiet till he is there. Another keeps you busy.
//   COVER           each has a spot of his own, out to shoot and back to load (tacsquad.zs TsMove), and from time to time one goes for a nearer one while another shoots.
//   ONE MOVES       near you they come on by turns, the others stand with their guns on the place.
//   A MAN DOWN      the nearest who can goes to him.
//   YOURS           stay by you as in any fight, take cover near you, out of your line of fire, and get you and each other up.
//
// WHAT IS SAVED: the round, the points, who is on which side. What they knew of you is not: after a load they have to find you again.
// WHAT IT COSTS: one or two lines of sight a man a tic, and the searches the squad makes anyway, never two at once. NOT MEASURED. EVERY NUMBER IS THIS LANE'S OWN, none tried.

class RSQCO_Sides play
{
	const SI_NONE = 0;
	const SI_READY = 1;             // they have gone, or are going
	const SI_FIGHT = 2;
	const SI_REST = 3;              // between two rounds
	const SI_WALK = 175;            // no trail to put them on: tics they have to walk off
	const SI_NOTNEAR = 256.0;       // a hint is never nearer to you than this

	transient RSQCO_Handler h;
	bool on;
	int phase, goTic, nextTic, yours, rounds;
	int nWon, nLost;                // you, your side
	bool real, hid;                 // real damage; they were put where you do not see them
	int youPts[MAXPLAYERS], youWas[MAXPLAYERS];
	bool youOut[MAXPLAYERS];        // DOWN, in this fight only
	Array<double> hx, hy, hz;       // where you were, a second apart, the last sixteen (rival.zs keeps the same for the hunt)
	Vector3 hintAt;
	transient RSQCO_SidePlan planYou, planHis;
	transient RSQCO_SidePlan seek;  // whose search for a spot is under way: one at a time, of both
	transient int oneTic;           // the last tic a spot was looked for in one go

	bool Live() { return on && phase == SI_FIGHT; }
	bool Busy() { return on && (phase == SI_READY || phase == SI_FIGHT); }

	// ==== ARE THESE TWO AGAINST EACH OTHER, now?
	static bool Foe(Actor a, Actor b)
	{
		if (a == null || b == null || a == b) return false;
		let m = RSQCO_Marine(a);
		if (m != null) return m.SdAgainst(b);
		let o = RSQCO_Marine(b);
		return o != null && o.SdAgainst(a);
	}

	static int Number(Actor a)
	{
		if (a == null || a.player == null) return -1;
		int n = a.PlayerNumber();
		return n >= 0 && n < MAXPLAYERS && players[n].mo == a ? n : -1;
	}
	// the side he is on: 0 yours, 1 Rip's; -1 when he has no part in it, or is not standing
	int SideNow(Actor mo)
	{
		let m = RSQCO_Marine(mo);
		if (m != null) return m.sdOf == self && !m.isDown && m.health > 0 ? m.sdSide : -1;
		int n = Number(mo);
		return n >= 0 && !youOut[n] && mo.health > 0 ? 0 : -1;
	}
	int Men() { return h != null ? 1 + h.mates.Size() : 0; }
	RSQCO_Marine Man(int i)
	{
		if (h == null) return null;
		if (i == 0) return h.marine;
		return i - 1 < h.mates.Size() ? h.mates[i - 1] : null;
	}
	int Standing(int side)
	{
		int n = 0;
		for (int i = 0; i < Men(); i++) { let m = Man(i); if (m != null && m.sdSide == side && SideNow(m) == side) n++; }
		if (side == 0) for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo != null && SideNow(players[i].mo) == 0) n++;
		return n;
	}
	RSQCO_SidePlan PlanOf(RSQCO_Marine m)
	{
		if (m == null || !Live()) return null;
		if (m.sdSide == 1) return planHis;
		return planYou;
	}
	private void Told(String what) { if (h != null && h.Debug()) Console.Printf("RSQCO SIDES %s, tic %d", what, level.maptime); }

	// ------------------------------------------------------------------------------------------------ a round
	void Begin(RSQCO_Handler hd)
	{
		h = hd;
		on = true;
		rounds = 0;
		NewRound();
	}
	private void NewRound()
	{
		let r = h.marine;
		int now = level.maptime, want = h.SidesWant(), n = 0;
		for (int i = 1; i < Men(); i++) if (Man(i) != null) n++;
		if (r == null || want <= 0 || n == 0) { EndAll("nobody to fight with"); return; }
		CVar c = CVar.FindCVar("rsqco_duel_real");
		real = c == null || c.GetBool();
		yours = clamp(want - 1, 0, n);
		phase = SI_READY;
		PlansOff();
		// yours are those with the lowest numbers; Rip never
		int given = 0;
		for (int k = 1; k <= RSQCO_Marine.MT_MOST; k++) for (int i = 1; i < Men(); i++)
		{
			let m = Man(i);
			if (m == null || m.mate != k) continue;
			m.SdJoin(self, given < yours ? 0 : 1);
			given++;
		}
		r.SdJoin(self, 1);
		int spot = r.HuntSpot();
		hid = spot >= 0;
		goTic = now + (hid ? r.HU_HEAD : max(r.DU_READY, SI_WALK));
		if (hid) r.HuntPut(spot);
		for (int i = 0; i < Men(); i++)
		{
			let m = Man(i);
			if (m == null) continue;
			m.duGo = goTic;
			if (hid && i > 0 && m.sdSide == 1) m.SdPutBy(r);
		}
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			youPts[i] = RSQCO_Marine.DU_PRETEND; youOut[i] = false; youWas[i] = 0;
			if (!playeringame[i] || players[i].mo == null) continue;
			youWas[i] = players[i].mo.health;
			Guard(players[i].mo);
		}
		rounds++;
		r.nDuel++;
		r.PulseAsk(2);
		Told(String.Format("round %d in %d tics: %d with you, %d against you, %s damage", rounds, goTic - now, yours, n + 1 - yours, real ? "real" : "no"));
	}
	private void Guard(PlayerPawn p) { if (p.FindInventory("RSQCO_DuelGuard") == null) p.GiveInventory("RSQCO_DuelGuard", 1); }

	private void PlansOff()
	{
		if (planYou != null) planYou.SpOff();
		if (planHis != null) planHis.SpOff();
		planYou = null; planHis = null; seek = null;
	}
	// you have the health you began with, and are on your feet
	private void Heal(bool well)
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			youOut[i] = false;
			if (!well || !real || !playeringame[i] || players[i].mo == null) continue;
			let p = players[i].mo;
			if (p.health > 0 && p.health < youWas[i]) p.A_SetHealth(youWas[i]);
		}
	}
	private void RoundOver(bool youWon)
	{
		let r = h.marine;
		if (youWon) { nWon++; r.nDuelWon++; } else { nLost++; r.nDuelLost++; }
		r.RvOver(youWon ? "you won" : "he won");                // (his mood, as after a 1 v 1: rival.zs)
		PlansOff();
		phase = SI_REST;
		for (int i = 0; i < Men(); i++) { let m = Man(i); if (m != null && m.sdOf == self) m.SdRoundOver((m.sdSide == 0) == youWon); }
		Heal(true);
		nextTic = level.maptime + r.HU_REST;
		r.PulseAsk(youWon ? 1 : 2);
		Told(String.Format("round %d is over: %s won; you %d, he %d", rounds, youWon ? "you" : "he", nWon, nLost));
	}
	// ALL OF IT is over: everybody is yours again
	void EndAll(String why)
	{
		if (!on) return;
		if (h == null) h = RSQCO_Handler(EventHandler.Find("RSQCO_Handler"));
		bool fought = phase == SI_FIGHT;
		on = false;
		phase = SI_NONE;
		PlansOff();
		for (int i = 0; i < Men(); i++) { let m = Man(i); if (m != null && m.sdOf == self) m.SdLeave(why); }
		Heal(fought && why != "a monster has put you down");    // (RSQ SlowMo has you then: down.zs)
		Told("over: " .. why);
	}
	// (handler.zs WorldUnloaded) you leave the map in the middle of a round: with the health you began it with. The men are made anew on the next one, all of them yours
	void MapOver() { if (Live()) Heal(true); }
	// (duel.zs DuelOver) somebody says the fight is over. A monster's blow is no reason here, as in a hunt
	void Word(String why)
	{
		if (why == "a monster has hurt him" || why == "a monster has hurt you" || why == "a monster has put him down" || why == "he won" || why == "you won" || why == "he lost you") return;
		EndAll(why);
	}

	// ==== once a tic (squad.zs SquadTick), before any of them thinks
	void Tick(RSQCO_Handler hd, PlayerPawn you)
	{
		h = hd;
		if (!on) return;
		let r = h.marine;
		int now = level.maptime;
		if (r == null) { EndAll("he is gone"); return; }
		if (r.broken) { EndAll("he has had enough"); return; }     // (from here on it is he alone, and he takes no orders: hunt.zs)
		if (you.health <= 0) { EndAll("you are dead"); return; }
		if (r.youDown) { EndAll("a monster has put you down"); return; }
		if (!r.BrainOn() || h.squad == null || !h.squad.Asked() || r.InHall() || RSQCO_Marine.InRoom()) { EndAll("not here, or his brain is off"); return; }
		int n = 0;
		for (int i = 1; i < Men(); i++) { let m = Man(i); if (m != null && m.sdOf == self) n++; }
		if (n == 0) { EndAll("the squad has gone home"); return; }
		if (now % 35 == 0)
		{
			CVar c = CVar.FindCVar("rsqco_fight");
			if (c != null && !c.GetBool()) { EndAll("he does not fight"); return; }
			hx.Push(you.pos.x); hy.Push(you.pos.y); hz.Push(you.pos.z);
			if (hx.Size() > 16) { hx.Delete(0); hy.Delete(0); hz.Delete(0); }
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				if (!playeringame[i] || players[i].mo == null) continue;
				Guard(players[i].mo);                           // (one who has come back to life has new pockets)
				if (Live() && youOut[i] && players[i].mo.health > 0) players[i].mo.A_SetBlend("80 00 00", 0.3, 34);
			}
		}
		if (phase == SI_REST) { if (now >= nextTic) NewRound(); return; }
		if (phase == SI_READY)
		{
			if (now < goTic) return;
			phase = SI_FIGHT;
			for (int i = 0; i < Men(); i++) { let m = Man(i); if (m != null && m.sdOf == self) m.SdStart(); }
			r.PulseAsk(1);
			Told("it begins");
		}
		if (!Live()) return;
		if (planHis == null) { planHis = new("RSQCO_SidePlan"); planHis.SpBegin(self, 1); }      // (or a game loaded)
		if (planYou == null) { planYou = new("RSQCO_SidePlan"); planYou.SpBegin(self, 0); }
		Noise();
		planHis.SpTick(you);
		planYou.SpTick(you);
		int a = Standing(0), b = Standing(1);
		if (a == 0 || b == 0) RoundOver(a > 0);
	}

	// who has fired since the last tic. The engine says only that somebody's shot woke him, and a shot of any of them is heard as yours (attach.zs FitAlert): in a tic
	// in which one of them has fired, yours is not told from it, and nobody hears it
	private void Noise()
	{
		bool any = false;
		for (int i = 0; i < Men(); i++)
		{
			let m = Man(i);
			if (m == null) continue;
			m.sdBang = m.nShots != m.sdShots;
			m.sdShots = m.nShots;
			if (m.sdBang) any = true;
		}
		for (int i = 0; i < Men(); i++)
		{
			let m = Man(i);
			if (m == null) continue;
			Actor by = m.LastHeard;
			m.LastHeard = null;
			m.sdHeard = null;
			if (!any && by != null && by.player != null) m.sdHeard = by;
		}
	}

	// THE HINT, as the director of a hunt gives it (rival.zs RvHint): where you were 5 to 10 seconds ago, and if that is near you, further back on your trail. False: nothing to say
	bool Hint(PlayerPawn you)
	{
		int n = hx.Size();
		if (n > 0)
		{
			int k = max(n - 1 - random[RSQCO_Move](5, 10), 0);
			hintAt = (hx[k], hy[k], hz[k]);
			if ((hintAt.xy - you.pos.xy).Length() >= SI_NOTNEAR) return true;
		}
		for (int i = h.tx.Size() - 1; i >= 0; i--)
		{
			if (h.tk[i] != RSQCO_Handler.CR_WALK || ((h.tx[i], h.ty[i]) - you.pos.xy).Length() < SI_NOTNEAR) continue;
			hintAt = (h.tx[i], h.ty[i], h.tz[i]);
			return true;
		}
		return false;
	}

	// ------------------------------------------------------------------------------------------------ shots
	// (mates.zs PassAll) a shot of this one's: whom does it pass by? Those on his own side, and everybody while there is no fight
	void Pass(Actor by, bool through)
	{
		int s = SideNow(by);
		for (int i = 0; i < Men(); i++)
		{
			let m = Man(i);
			if (m == null || m == by) continue;
			if (Live() && s >= 0 && m.sdOf == self && m.sdSide != s) continue;      // (it is meant for him)
			m.bShootable = !through && !m.isDown;
		}
	}
	// (duel.zs, the thing in your pockets) one of their hits on you. What it gives back is what lands
	int YouHurt(RSQCO_Marine by, int damage, Actor you)
	{
		int n = Number(you);
		if (n < 0 || !Live() || by.sdSide == 0 || SideNow(you) != 0) return 0;      // (nothing of yours, and nothing while you are DOWN)
		if (!real)
		{
			youPts[n] -= damage;
			if (youPts[n] <= 0) YouDown(n);
			return 0;
		}
		int saved = 0;
		let ar = BasicArmor(you.FindInventory("BasicArmor"));
		if (ar != null) saved = min(ar.Amount, int(damage * ar.SavePercent));
		if (damage - saved < you.health) return damage;
		YouDown(n);
		return 0;
	}
	private void YouDown(int n)
	{
		let p = players[n].mo;
		youOut[n] = true;
		p.A_StartSound("*death", CHAN_VOICE);
		p.A_SetBlend("80 00 00", 0.5, 35);
		if (h != null && h.marine != null && h.marine.leader == p) h.marine.PulseAsk(RSQCO_Marine.PULSE_DOWN);
		Told("you are DOWN");
	}
	// one of yours has got you up
	void YouUp(int n)
	{
		if (n < 0 || n >= MAXPLAYERS || !youOut[n] || players[n].mo == null) return;
		let p = players[n].mo;
		youOut[n] = false;
		youPts[n] = RSQCO_Marine.DU_PRETEND / 2;
		if (real && p.health > 0 && p.health < RSQCO_Marine.HEALTH_FULL / 2) p.A_SetHealth(RSQCO_Marine.HEALTH_FULL / 2);
		p.A_StartSound("*land", CHAN_VOICE);
		if (h != null && h.marine != null && h.marine.leader == p) h.marine.PulseAsk(1);
		Told("you are up");
	}
}

extend class RSQCO_Handler
{
	RSQCO_Sides sides;
	transient CVar cvSides;
	// Against Me Teams: 0 Rip alone, 1 all of them, 2 one with you, 3 two with you
	int SidesWant()
	{
		if (cvSides == null) cvSides = CVar.FindCVar("rsqco_sides");
		return cvSides != null ? clamp(cvSides.GetInt(), 0, 3) : 0;
	}
	// (the order Against Me) True: it is one of sides and has begun, or he has shaken his head. False: it is Rip alone, as it was (hunt.zs)
	bool SidesAsk()
	{
		let r = marine;
		if (r == null || r.leader == null || SidesWant() == 0 || !r.BrainOn() || squad == null || !squad.Asked() || r.InHall() || RSQCO_Marine.InRoom()) return false;
		int n = 0;
		bool well = !r.isDown && !r.heDown && !r.youDown && !r.OnRest() && r.leader.health > 0;
		for (int i = 0; i < mates.Size(); i++) if (mates[i] != null) { n++; if (mates[i].isDown) well = false; }
		if (n == 0) return false;
		CVar c = CVar.FindCVar("rsqco_fight");
		if (c != null && !c.GetBool()) well = false;
		if (!well) { r.refused = true; r.ackTics = 30; r.Say("SIDES refused"); return true; }
		if (sides == null) sides = new("RSQCO_Sides");
		sides.Begin(self);
		return true;
	}
}

// ==== THE PLAN OF ONE SIDE. A squad's plan (squad.zs), so that what each man does with a part of it is the same code: his way round, his cover, the man he gets up
class RSQCO_SidePlan : RSQCO_Squad
{
	const SP_NOW = 9;               // tics: one of them sees him
	const SP_FRESH = 350;           // he was here a moment ago
	const SP_OLD = 1400;            // older than this it is worth nothing
	const SP_LEG = 70;              // near you one moves this long, then another
	const SP_AWAY = 420.0;          // you are this far from where he was going round to: it is off
	const SP_ROUND_MOST = 700;      // tics on the way
	const SP_LONG = 260;            // tics at one spot, and some more, before he goes for a nearer one

	RSQCO_Sides spOf;
	int spSide;
	// whom they are against, and what they know of each
	Array<Actor> kWho; Array<double> kX, kY, kZ; Array<int> kSeen, kTold, kDone;      // the last place; when seen, when anything was known, 1: looked for there, and he was not
	Array<double> kWasX, kWasY, kPace;
	int spHintNext, spHelpNext;
	// whose turn it is to come on
	RSQCO_Marine goMan, goNext; int goSince, goSeen, goNextTic;
	// going round
	int rdTk, rdTic, rdNext; RSQCO_Marine rdMan, rdHold; Vector3 rdAt;
	// a search for cover
	int ckId; RSQCO_Marine ckMan; String ckWhy;

	void SpBegin(RSQCO_Sides s, int which)
	{
		spOf = s; spSide = which; h = s.h;
		live = true;
		spHintNext = level.maptime;
		rdNext = level.maptime + (which == 1 ? 105 : 175);
	}
	void SpOff()
	{
		live = false;
		if (rdTk > 0) RSQCO_Tac.DropFlank(rdTk - 1);
		rdTk = 0;
		if (ckMan != null) RSQCO_Tac.StopSpot();
		ckMan = null;
		if (spOf != null && spOf.seek == self) spOf.seek = null;
	}
	private void SpSay(String what) { if (h != null && h.Debug()) Console.Printf("RSQCO SIDES (%s) %s, tic %d", spSide == 1 ? "his" : "yours", what, level.maptime); }

	// ==== once a tic
	void SpTick(PlayerPawn you)
	{
		int now = level.maptime;
		h = spOf.h;
		men.Clear();
		for (int i = 0; i < spOf.Men(); i++)
		{
			let m = spOf.Man(i);
			if (m == null || m.sdOf != spOf || m.sdSide != spSide) continue;
			if (m.sqOf != self) { m.sqRole = 0; m.sqOf = self; m.sqWay.Clear(); m.sqOn = null; m.sqArm = 0; m.sqKneel = 0; m.sdYou = null; m.TsDrop("a new plan"); if (m.mwWhy != 0) m.MwDrop(); }
			if (m.isDown && m.sqRole != 0) m.SqLeave("he is down", false);      // (a monster's doing: marine.zs GoDown knows nothing of his part)
			men.Push(m);
		}
		SpWho();
		for (int i = 0; i < men.Size(); i++)
		{
			if (men[i].isDown) continue;
			men[i].SdKnows(self);
			men[i].SdEyes(self);
			men[i].SdEars(self);
		}
		if (spSide == 0 && now % 5 == 2) SpYouSee();
		SpLies();
		SpDown();
		SpRound(you);
		SpCover(you);
		if (now % 5 == 1) SpLoads();
		if (spSide == 1) SpHint(you);
	}

	// ------------------------------------------------------------------------------------------------ what they know
	private void SpForget(int i)
	{
		kWho.Delete(i); kX.Delete(i); kY.Delete(i); kZ.Delete(i); kSeen.Delete(i); kTold.Delete(i); kDone.Delete(i); kWasX.Delete(i); kWasY.Delete(i); kPace.Delete(i);
	}
	private void SpAdd(Actor mo)
	{
		if (kWho.Find(mo) != kWho.Size()) return;
		kWho.Push(mo); kX.Push(0); kY.Push(0); kZ.Push(0); kSeen.Push(-100000); kTold.Push(-100000); kDone.Push(1);
		kWasX.Push(mo.pos.x); kWasY.Push(mo.pos.y); kPace.Push(0);
	}
	// who is there to be against. One who is DOWN is none, and is forgotten: up again, he has to be found again
	private void SpWho()
	{
		for (int i = kWho.Size() - 1; i >= 0; i--) if (kWho[i] == null || spOf.SideNow(kWho[i]) != 1 - spSide) SpForget(i);
		for (int i = 0; i < spOf.Men(); i++) { let m = spOf.Man(i); if (m != null && spOf.SideNow(m) == 1 - spSide) SpAdd(m); }
		if (spSide == 1) for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo != null && spOf.SideNow(players[i].mo) == 0) SpAdd(players[i].mo);
		// how fast he goes: that is heard, and one who stands still is harder to see
		for (int i = 0; i < kWho.Size(); i++)
		{
			Vector2 p = kWho[i].pos.xy;
			double far = (p - (kWasX[i], kWasY[i])).Length();
			kPace[i] = far > 40.0 ? 0.0 : far;                  // (put there: a teleporter)
			kWasX[i] = p.x; kWasY[i] = p.y;
		}
	}
	double SpPace(Actor mo) { int i = kWho.Find(mo); return i < kWho.Size() ? kPace[i] : 0.0; }
	void SpTell(Actor mo, Vector3 p, bool seen)
	{
		int now = level.maptime, i = kWho.Find(mo);
		if (i >= kWho.Size()) return;
		if (!seen && now <= kSeen[i] + 35) return;              // (they know better)
		kX[i] = p.x; kY[i] = p.y; kZ[i] = p.z;
		kTold[i] = now; kDone[i] = 0;
		if (seen) kSeen[i] = now;
	}
	// yours: what you look at, they know of
	private void SpYouSee()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || players[n].mo == null || spOf.SideNow(players[n].mo) != 0) continue;
			let p = players[n].mo;
			for (int i = 0; i < kWho.Size(); i++)
			{
				Actor mo = kWho[i];
				if (mo == null || p.Distance2D(mo) > 2048.0 || abs(p.DeltaAngle(p.angle, p.AngleTo(mo))) > 45.0 || !p.CheckSight(mo)) continue;
				SpTell(mo, mo.pos, true);
			}
		}
	}
	private void SpLies()
	{
		int now = level.maptime;
		foes.Clear();
		Vector2 sum = (0, 0);
		int n = 0;
		for (int i = 0; i < kWho.Size(); i++)
		{
			if (kSeen[i] >= now - SP_NOW) foes.Push(kWho[i]);
			if (kDone[i] == 0 && kTold[i] >= now - SP_FRESH) { sum += (kX[i], kY[i]); n++; }
		}
		nFoes = foes.Size();
		if (n > 0) mid = sum / double(n);
		if (nFoes > 0) { if (!Fighting()) fightSince = now; fightTic = now; }
	}
	Vector3 SpAt(int k) { return (kX[k], kY[k], kZ[k]); }
	int SpNews(int k) { return kTold[k]; }
	// which of them is he to see to: the one he knows most lately about, and near. -1 none
	int SpBest(RSQCO_Marine m)
	{
		int now = level.maptime, best = -1;
		double least = 1000000.0;
		for (int i = 0; i < kWho.Size(); i++)
		{
			if (kDone[i] != 0 || kTold[i] < now - SP_OLD) continue;
			double w = (now - kTold[i]) * 1.5 + ((kX[i], kY[i]) - m.pos.xy).Length();
			if (kWho[i] == m.foe) w -= 200.0;
			if (w < least) { least = w; best = i; }
		}
		return best;
	}
	// he has looked there, and there was nobody
	void SpSearched(int k)
	{
		if (k < 0 || k >= kDone.Size() || kDone[k] != 0) return;
		kDone[k] = 1;
		SpSay(String.Format("nobody at %.0f %.0f", kX[k], kY[k]));
	}
	private void SpHint(PlayerPawn you)
	{
		int now = level.maptime;
		if (now < spHintNext || kWho.Find(you) == kWho.Size()) return;
		for (int i = 0; i < kWho.Size(); i++) if (kDone[i] == 0 && kTold[i] >= now - SP_OLD) return;
		spHintNext = now + random[RSQCO_Move](175, 350);
		if (!spOf.Hint(you)) return;
		SpTell(you, spOf.hintAt, false);
		SpSay(String.Format("a hint, %.0f from you", (spOf.hintAt.xy - you.pos.xy).Length()));
	}

	// ------------------------------------------------------------------------------------------------ who may do what
	int SpUp()
	{
		int n = 0;
		for (int i = 0; i < men.Size(); i++) if (men[i] != null && !men[i].isDown) n++;
		return n;
	}
	private bool SpUnder(RSQCO_Marine m, double far)
	{
		for (int i = 0; i < foes.Size(); i++) if (foes[i] != null && m.Distance2D(foes[i]) < far) return true;
		return false;
	}
	// ONE COMES ON, the others stand with their guns on the place; after SP_LEG tics it is another's turn
	bool SpMayGo(RSQCO_Marine m)
	{
		int now = level.maptime;
		if (SpUp() < 2) return true;
		if (goMan == null || goMan.isDown || goMan.sqRole != 0 || goMan.tsOn || now > goSeen + 5) { goMan = m; goSince = now; goSeen = now; }
		if (goMan == m)
		{
			if (now > goSince + SP_LEG && goNext != null && goNext != m && !goNext.isDown && now <= goNextTic + 3)
			{
				goMan = goNext; goSince = now; goSeen = now; goNext = null;
				nStep++;
				return false;
			}
			goSeen = now;
			return true;
		}
		goNext = m; goNextTic = now;
		return false;
	}

	// ------------------------------------------------------------------------------------------------ a man DOWN, or you
	private void SpDown()
	{
		int now = level.maptime;
		if (fallen != null && !fallen.isDown) fallen = null;
		if (helper != null && (helper.isDown || helper.sqRole != RSQCO_Marine.SQ_HELP)) { helper = null; spHelpNext = now + 70; }
		if (helper != null || now < spHelpNext || now % 9 != 2) return;
		// you first
		PlayerPawn who = null;
		if (spSide == 0) for (int n = 0; n < MAXPLAYERS && who == null; n++) if (playeringame[n] && players[n].mo != null && players[n].mo.health > 0 && spOf.youOut[n]) who = players[n].mo;
		fallen = null;
		if (who == null) for (int i = 0; i < men.Size(); i++) if (men[i].isDown && now >= men[i].downTic + SQ_HELP_AT) { fallen = men[i]; break; }
		Actor to = who;
		if (to == null) to = fallen;
		if (to == null) return;
		// (the last one standing sees to who is shooting at him first)
		if (SpUp() < 2 && spSide == 1 && nFoes > 0) return;
		RSQCO_Marine best = null;
		double least = 1600.0;
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (m == fallen || m.isDown || m.staying || (m.sqRole != 0 && m.sqRole != RSQCO_Marine.SQ_SIDE) || SpUnder(m, 160.0)) continue;
			double far = m.Distance2D(to);
			if (far < least) { least = far; best = m; }
		}
		if (best == null) return;
		if (best.sqRole != 0) best.SqLeave("somebody is down", false);
		best.SqTake(RSQCO_Marine.SQ_HELP, null, to.pos.xy, 0);
		best.sdYou = who;
		helper = best;
		SpSay(String.Format("marine %d goes to %s", best.mate, who != null ? "you" : String.Format("marine %d", fallen.mate)));
	}

	// ------------------------------------------------------------------------------------------------ going round
	private int SpKnown(double older)
	{
		int now = level.maptime, best = -1;
		for (int i = 0; i < kWho.Size(); i++) if (kDone[i] == 0 && kTold[i] >= now - older && (best < 0 || kTold[i] > kTold[best])) best = i;
		return best;
	}
	private void SpRound(PlayerPawn you)
	{
		int now = level.maptime;
		int about = SpKnown(SP_FRESH);
		Vector3 here = rdAt;
		if (about >= 0) here = SpAt(about);
		bool out1 = false;
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (m.sqRole != RSQCO_Marine.SQ_GO && m.sqRole != RSQCO_Marine.SQ_SIDE) continue;
			String why = "";
			if (about < 0) why = "nobody knows where they are";
			else if ((here.xy - rdAt.xy).Length() > SP_AWAY) why = "they have gone somewhere else";
			else if (m.sqRole == RSQCO_Marine.SQ_GO)
			{
				if (now > m.sqTic + SP_ROUND_MOST) why = "too long about it";
				else if (m.hurtTic > m.sqTic && m.hurtTic >= now - 2) why = "they have seen him";
				else if (SpUnder(m, 224.0)) why = "he has run into one";
			}
			else if (now > m.sqTic + SQ_ROUND_FOR || (now > m.sqTic + 70 && (m.foe == null || m.foeSeen < now - 70))) why = "he goes on from there";
			if (why == "") { out1 = true; continue; }
			m.SqLeave(why, false);
			rdNext = now + m.SQ_EVERY / 2;
		}
		if (rdTk > 0) { SpRoundWait(); return; }
		if (out1 || about < 0 || now < rdNext || now % 9 != 5 || !h.TacReady() || SpUp() < 2) return;
		// who goes: rather one who sees none of them; the other, nearest to them, keeps them busy
		RSQCO_Marine best = null, holds = null;
		double top = -100000.0, near = 100000.0;
		Vector3 at0 = here;
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (m.isDown || m.staying || m.sqRole != 0 || m.health < 25 || !m.OnFloor()) continue;
			double w = m.health * 0.3 + (m.foe == null || m.foeSeen < now - 35 ? 60.0 : 0.0) - (m.mate == 0 ? 25.0 : 0.0);
			if (SpUnder(m, 192.0)) w -= 200.0;
			if (w > top) { top = w; best = m; }
		}
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (m.isDown || m == best || m.sqRole == RSQCO_Marine.SQ_HELP) continue;
			double far = (m.pos.xy - at0.xy).Length();
			if (far < near) { near = far; holds = m; }
		}
		rdNext = now + 105;
		if (best == null || holds == null || top < 0) return;
		rdMan = best; rdHold = holds; rdAt = at0;
		best.TsDrop("he goes round");
		if (best.mwWhy != 0) best.MwDrop();
		best.MwKeys();
		if (h.tac != null) { h.tac.eyX.Clear(); h.tac.eyY.Clear(); h.tac.eyZ.Clear(); }
		for (int i = 0; i < foes.Size() && i < 4; i++) RSQCO_Tac.WayEyes(foes[i]);      // (those seen just now: his way keeps out of their sight)
		int t = RSQCO_Tac.AskFlank(best, at0, holds.pos, TS_TEAM, RSQCO_Marine.MW_CLIMB, RSQCO_Chart.CH_GAP);
		if (h.tac != null) { h.tac.eyX.Clear(); h.tac.eyY.Clear(); h.tac.eyZ.Clear(); }
		if (t >= 0) { rdTk = t + 1; rdTic = now; return; }
		SpRoundSpot();
	}
	private void SpRoundWait()
	{
		int now = level.maptime, t = rdTk - 1;
		let m = rdMan;
		bool fit = m != null && !m.isDown && m.sqRole == 0 && h.TacReady();
		int st = RSQCO_Tac.NOWAY;
		if (fit) st = RSQCO_Tac.FlankState(t);
		if (st == RSQCO_Tac.WORKING && now < rdTic + 175) return;
		int way = -1, gate = -1; Vector3 p;
		if (st == RSQCO_Tac.FOUND) [way, gate, p] = RSQCO_Tac.FlankInfo(t);
		bool ok = false;
		if (way >= 0 && RSQCO_Tac.WayLength(way) <= TS_ROUND_MOST)
		{
			m.TsDrop("he goes round");
			ok = m.MwTake(way, RSQCO_Marine.MW_ROUND, p);
		}
		RSQCO_Tac.DropFlank(t);
		rdTk = 0;
		if (ok) { SpGoes(m, p); return; }
		if (fit) SpRoundSpot();
	}
	// no other gate: a place at their side that sees where he is, 55 to 130 degrees round from the man who holds them
	private void SpRoundSpot()
	{
		int now = level.maptime;
		let m = rdMan;
		if (m == null || m.isDown || rdHold == null || spOf.oneTic == now) return;
		spOf.oneTic = now;
		RSQCO_Tac.SpotAngle(Yaw(rdHold.pos.xy - rdAt.xy), 55.0, 130.0, 0);
		bool ok; Vector3 spot; int kind; Vector3 stepTo;
		[ok, spot, kind, stepTo] = RSQCO_Tac.FindSpot(m, rdAt, 480.0, RSQCO_Tac.SEES | RSQCO_Tac.FREE | RSQCO_Tac.NOHURT, rdAt, 144.0, 480.0, TS_TEAM, 144.0);
		if (!ok) { rdNext = now + 175; return; }
		m.TsDrop("he goes round");
		if (m.mwWhy != 0) m.MwDrop();
		if (!m.MwAsk(spot, RSQCO_Marine.MW_ROUND)) { rdNext = now + 175; return; }
		SpGoes(m, spot);
	}
	private void SpGoes(RSQCO_Marine m, Vector3 p)
	{
		m.SqTake(RSQCO_Marine.SQ_GO, null, p.xy, Yaw(rdAt.xy - p.xy));
		m.TsClaim(p, SP_ROUND_MOST);
		nRound++;
		if (rdHold != null && rdHold.body != null) rdHold.SgNod();
		SpSay(String.Format("marine %d goes round, %.0f degrees", m.mate, abs(Actor.DeltaAngle(Yaw(m.pos.xy - rdAt.xy), Yaw(p.xy - rdAt.xy)))));
	}

	// ------------------------------------------------------------------------------------------------ cover
	private void SpCover(PlayerPawn you)
	{
		int now = level.maptime;
		bool on = h.TacReady() && h.CoverOn();
		// ---- one search at a time, tic by tic
		if (ckMan == null && spOf.seek == self) { RSQCO_Tac.StopSpot(); spOf.seek = null; }      // (he has been sent home meanwhile)
		if (ckMan != null)
		{
			let m = ckMan;
			if (!on || m.isDown || m.sqRole != 0) { RSQCO_Tac.StopSpot(); ckMan = null; spOf.seek = null; }
			else
			{
				int n; Vector3 spot; int kind; Vector3 stepTo;
				[n, spot, kind, stepTo] = RSQCO_Tac.StepSpot(ckId);
				if (n != 0)
				{
					ckMan = null; spOf.seek = null;
					if (n == 1) SpTake(m, spot, kind, stepTo);
					else { m.tsNext = now + (n == -2 ? 5 : 70); if (n != -2 && m.tsOn && ckWhy != "nearer") m.TsDrop(ckWhy); }
				}
			}
		}
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[(i + now) % men.Size()];
			if (m.isDown || m.sqRole != 0 || m == ckMan) continue;
			if (!on) { if (m.tsOn) m.TsDrop("no more of it"); continue; }
			String why = "";
			if (m.tsOn)
			{
				if ((now + m.mate * 9) % 63 == 0) m.TsClaim(m.tsAt, 140);
				if ((now + m.mate * 3) % 9 != 0) continue;
				why = SpMoveOn(m, you);
				if (why == "") continue;
				if (why == "one is on him" || why == "he sees nobody from there" || why == "you have gone on") { m.TsDrop(why); continue; }
			}
			if (ckMan != null || spOf.seek != null || now < m.tsNext || Moving(m) || !m.OnFloor()) continue;
			if (!m.tsOn && spSide == 0 && (m.leader == null || m.Distance2D(m.leader) > m.Leash() + 96.0)) continue;      // (he has to catch up with you first)
			SpSeek(m, why);
		}
	}
	// is his spot no good any more, or has he been there long enough? "": he stays
	private String SpMoveOn(RSQCO_Marine m, PlayerPawn you)
	{
		int now = level.maptime;
		if (SpUnder(m, TS_NEAR)) return "one is on him";
		if (m.tsLane > 8) return "you are in his line";
		if (now < m.tsSince + TS_STAY) return "";
		if (m.tsBlind > 70) return "he sees nobody from there";
		if (spSide == 0 && m.leader != null && (m.tsAt.xy - m.leader.pos.xy).Length() > m.Leash() + 96.0) return "you have gone on";
		int bare = 0;
		for (int i = 0; i < foes.Size(); i++)
		{
			let mo = foes[i];
			if (mo == null || RSQCO_Tac.CoverAt(m.tsAt, mo.pos) != RSQCO_Tac.OPEN) continue;
			bare++;
		}
		m.tsBare = bare > 0 ? m.tsBare + 1 : 0;
		if (m.tsBare >= 3) return "they have come round it";
		// one goes for a nearer one while another shoots
		if (spSide != 1 || !m.tsThere || now < m.tsSince + SP_LONG + ((m.born + m.tsSince) & 127) || m.foe == null || m.health < 40) return "";
		if ((m.foeAt.xy - m.pos.xy).Length() < m.IdealDist(m.Gun()) + 64.0) return "";
		for (int i = 0; i < men.Size(); i++) if (men[i] != m && !men[i].isDown && men[i].foe != null && men[i].foeSeen >= now - SP_NOW && !men[i].TsHides() && men[i].loadUntil < now) return "nearer";
		return "";
	}
	private void SpSeek(RSQCO_Marine m, String why)
	{
		int now = level.maptime, k = SpBest(m);
		m.tsNext = now + 35;
		let g = m.Gun();
		if (k < 0 || kTold[k] < now - 175 || g == null || g.shot == RSQCO_Gun.S_MELEE) { if (m.tsOn && why != "nearer") m.TsDrop(why); return; }
		Vector3 aim = SpAt(k);
		double far = (aim.xy - m.pos.xy).Length();
		if (spSide == 1 && far > 1400.0) return;                // (he comes nearer first)
		m.TsUp();
		RSQCO_Tac.StopSpot();
		if (spSide == 0) RSQCO_Tac.SpotLane(m.leader.pos, 56.0);
		// the one he sees to first, and then the others they know of
		RSQCO_Tac.SpotEye(aim, 42.0);
		for (int i = 0; i < kWho.Size() && i < 8; i++) if (i != k && kDone[i] == 0 && kTold[i] >= now - SP_FRESH) RSQCO_Tac.SpotEye(SpAt(i), 42.0);
		double hi = clamp(m.IdealDist(g) * 2.5, 500.0, 1200.0), lo = m.Bursts(g) ? 224.0 : 144.0, wide = 400.0, off = 0.0;
		Vector3 about = m.pos;
		if (why == "nearer") { hi = max(far * 0.8, 300.0); wide = 480.0; }
		if (spSide == 0) { about = m.leader.pos; wide = min(384.0, m.Leash()); off = 48.0; }
		int id = RSQCO_Tac.BeginSpot(m, about, wide, RSQCO_Tac.COVERED | RSQCO_Tac.SEES | RSQCO_Tac.FREE | RSQCO_Tac.NOHURT, aim, lo, hi, off);
		if (id <= 0) { m.tsNext = now + 70; if (m.tsOn && why != "nearer") m.TsDrop(why); return; }
		nTsAsk++;
		ckMan = m; ckId = id; ckWhy = why;
		spOf.seek = self;
	}
	private void SpTake(RSQCO_Marine m, Vector3 spot, int kind, Vector3 stepTo)
	{
		int now = level.maptime;
		m.tsNext = now + 70;
		int walk = RSQCO_Tac.Distance(m, m.pos, spot);
		if (walk < 0 || walk > 900) { if (m.tsOn && ckWhy != "nearer") m.TsDrop(ckWhy); return; }
		if (m.tsOn && (spot.xy - m.tsAt.xy).Length() < 32.0) { m.tsSince = now; m.tsBare = 0; m.tsLane = 0; return; }
		if (Moving(m)) { m.tsNext = now + 9; return; }          // (another has set off meanwhile: he shoots)
		m.TsFree();
		if (!m.TsClaim(spot, 350)) { if (m.tsOn) m.TsDrop("somebody else has it"); m.tsNext = now + 9; return; }
		if (m.mwWhy == RSQCO_Marine.MW_ROUND) m.MwDrop();
		m.sdLook = 0;
		m.TsTake(spot, kind, stepTo, ckWhy);
		mover = m; moverTic = now;
		nStep++; nTsSpot++;
	}

	// ------------------------------------------------------------------------------------------------ one loads at a time
	private void SpLoads()
	{
		int now = level.maptime;
		if (Loading(null) != null) return;
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (m.isDown || m.sqRole == RSQCO_Marine.SQ_HELP || (m.foe != null && m.foeSeen >= now - 35 && !m.TsHides())) continue;
			let g = m.Gun();
			if (g == null || g.mag < RSQCO_Marine.SQ_MAG || m.roundsOf != g || now < m.loadUntil || m.rounds <= 0 || m.rounds * 2 > g.mag) continue;
			m.LoadNow(g);
			nTopUp++;
			return;
		}
	}
}

// ==== EACH MAN OF IT
extend class RSQCO_Marine
{
	RSQCO_Sides sdOf;               // he is in a fight of sides: this one. null: he is not, and nothing below does anything
	int sdSide;                     // 0 yours, 1 Rip's
	int sdPts;                      // with real damage off: what is left of him
	PlayerPawn sdYou;               // it is you he is getting up (his part is SQ_HELP)
	// his eyes and ears on them: of each, how far he is to noticing him, and when he last saw him
	Array<Actor> sdWho; Array<double> sdNote; Array<int> sdSaw;
	int sdTurn, sdWarn, sdEarNext;
	int sdShots; bool sdBang; Actor sdHeard;
	// his aim
	Actor sdAimOf; Vector2 sdAimAt; double sdSweep, sdSettle, sdWild; int sdHold;
	// his feet
	bool sdPlain; int sdPlainTic, sdRough, sdStuck, sdRetry, sdNoWay;
	int sdLook; double sdLookYaw;   // since when he looks about, and the way he faced
	int nSdDown, nSdPut;

	// (RSQCO_Sides.Foe, and through it everybody)
	bool SdAgainst(Actor mo)
	{
		if (mo == null) return false;
		if (sdOf == null) return mo == leader && DuelLive();    // (a 1 v 1, a hunt: you and he, and nobody else)
		if (!sdOf.Live() || isDown) return false;
		int s = sdOf.SideNow(mo);
		return s >= 0 && s != sdSide;
	}
	// he is one of yours in it: he minds where you stand when he shoots
	bool SdYours() { return sdOf != null && sdSide == 0; }

	// (hunt.zs HuntAsk) True: it was about a fight of sides, begun, refused or called off
	bool SdAsk(bool all)
	{
		if (sdOf != null) { sdOf.EndAll("called off"); return true; }
		if (!all || against || duelOn || hand == null) return false;
		return hand.SidesAsk();
	}

	// ------------------------------------------------------------------------------------------------ in, and out again
	private void SdClear(String why)
	{
		if (psOn) PoseDrop(why);
		SvStop();
		if (sqRole != 0) SqLeave(why, false);
		TsDrop(why);
		TsFree();
		if (mwWhy != 0) MwDrop();
		if (hkkPhase != 0) HkkDrop(why); else if (hookPhase != 0) HookEnd(why);
		heOn = false; lsCue = ""; vxLeap = 0; vxHop = 0;
		sdYou = null; sdLook = 0; sdStuck = 0; sdNoWay = 0; sdRetry = 0; sdRough = 0; sdAimOf = null;
		sdWho.Clear(); sdNote.Clear(); sdSaw.Clear();
		foe = null; hadFoe = false; thatFoe = null;
	}
	void SdJoin(RSQCO_Sides s, int which)
	{
		hand = s.h;
		SdClear("a fight of sides");
		if (isDown) GetUp("a new round", HEALTH_FULL);          // (a monster put him DOWN in the rest: he would lie there with no clock, and a side of one had lost before it began)
		sdOf = s; sdSide = which;
		sdPts = DU_PRETEND;
		sdWarn = -10000; sdEarNext = 0; sdShots = nShots; sdBang = false; sdHeard = null;
		hunting = false;
		duelOn = which == 1;                                    // (yours are your partners till it begins: SdStart)
		against = which == 1;
		duReal = s.real; duLost = false; duErrTic = 0;
		rvQuick = REACT;
		health = HEALTH_FULL;
		if (which == 1) { staying = false; sent = false; }
		holding = false;
		ackTics = 30; refused = false;
	}
	void SdStart()
	{
		if (sdSide == 0) { SdClear("it begins"); duelOn = true; }
		seeTic = level.maptime;
		duErrTic = 0;
	}
	// (RSQCO_Sides NewRound) the others of his side are put about Rip, who has just been put on your trail (hunt.zs HuntPut)
	void SdPutBy(RSQCO_Marine r)
	{
		Vector3 old = pos;
		bool saw = InHisView(old) && CheckSight(leader);
		bool ok = false;
		for (int k = 0; k < 16 && !ok; k++)
		{
			double a = r.angle + 180.0 + mate * 45.0 + k * 45.0, far = k < 8 ? 48.0 : 80.0;
			Vector2 q = r.pos.xy + (cos(a), sin(a)) * far;
			if (!r.WsWay(r.pos.xy, r.pos.z, q) || !PlaceAt((q, FloorAt(q)))) continue;
			ok = !CheckSight(leader);
			if (!ok) SetOrigin(old, false);
		}
		if (!ok) SetOrigin(r.pos, false);                       // (where he stands there is room for him, too: they pass through one another. mates.zs Elbow)
		if (saw) SpawnTeleportFog(old, true, false);
		if (body != null) body.snap = true;
		mantleTics = 0; shoveTics = 0; hopAt = 0;
		heftS = 0; heftV = 0;
		vel = (0, 0, 0);
		at = r.at;
		directOk = false; forceTrail = 0; holding = false;
		stalls = 0; bump = 0; farTics = 0; badTics = 0; waitTics = 0;
		markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
		lastPos = pos;
	}
	void SdRoundOver(bool won)
	{
		SdClear("the round is over");
		if (isDown) GetUp("the round is over", HEALTH_FULL);
		health = HEALTH_FULL;
		sdPts = DU_PRETEND;
		duelOn = false;
		ackTics = 60; refused = !won;                           // (a nod, or a shake of the head)
	}
	void SdLeave(String why)
	{
		SdClear(why);
		if (isDown) GetUp(why, HEALTH_FULL);
		health = HEALTH_FULL;
		bool his = sdSide == 1;
		sdOf = null; sdSide = 0;
		duelOn = false; hunting = false; duLost = false;
		against = broken;                                       // (he has had enough of you: that goes on, he alone. hunt.zs TrustTurns)
		huNext = broken ? level.maptime + HU_REST : 0;
		ackTics = 30; refused = false;
		if (his && leader != null && hand != null) HallTrail();      // (back to you: your trail, at the newest crumb he can walk straight to)
		Say("SIDES over: " .. why);
	}

	// ------------------------------------------------------------------------------------------------ hurt, DOWN, up
	// (duel.zs DuelHimHurt) one of the other side has hit him
	int SdHurt(Actor inflictor, int damage, Actor by)
	{
		int now = level.maptime;
		if (sqRole == SQ_HELP && sqKneel > 0) damage = max(1, (damage + 1) / 2);      // (as with a monster: marine.zs DamageMobj)
		hurtTic = now; sdWarn = now;
		Actor from = inflictor != null ? inflictor : by;
		if (body != null && from != null) body.Flinch(AngleTo(from), damage);
		// about where that came from
		let p = sdOf.PlanOf(self);
		if (p != null && by != null)
		{
			double a = frandom[RSQCO_Move](0.0, 360.0), r = 32.0 + Distance2D(by) * 0.15 * frandom[RSQCO_Move](0.0, 1.0);
			p.SpTell(by, (by.pos.x + cos(a) * r, by.pos.y + sin(a) * r, by.pos.z), false);
		}
		if (!sdOf.real)
		{
			sdPts -= damage;
			if (sdPts <= 0) SdDrop(by);
			return 0;
		}
		if (damage < health) { health -= damage; return damage; }
		SdDrop(by);
		return 0;
	}
	private void SdDrop(Actor by)
	{
		isDown = true;
		downDuel = true; downedBy = null; downLate = false;     // (nothing is owed for him)
		downTic = level.maptime;
		if (sqRole != 0) SqLeave("he is down", false);
		TsDrop("he is down"); TsFree();
		if (mwWhy != 0) MwDrop();
		if (sdOf.real) health = 1;
		bShootable = false;
		foe = null; hadFoe = false; sent = false; sdLook = 0;
		vel = (0, 0, 0);
		A_StartSound("*death", CHAN_VOICE);
		nSdDown++;
		Say(String.Format("SIDES down by %s", by == null ? "nobody" : by.player != null ? "you" : by.GetClassName() .. ""));
	}
	void SdGetUp(String why)
	{
		GetUp(why, max(health, HEALTH_FULL / 2));
		sdPts = DU_PRETEND / 2;
		seeTic = level.maptime;
	}
	// (marine.zs Think, before his own DOWN has him) True: he lies there, and no clock runs. What gets him up is one of his side, you, or the end of the round
	bool SdDowned()
	{
		if (!isDown || sdOf == null || !sdOf.Live()) return false;
		vel.xy = (0, 0);
		if (!downDuel && (downedBy == null || downedBy.health <= 0)) { GetUp("his target is dead", HEALTH_FULL); return true; }      // (a monster put him there: as ever)
		wantGesture = 5;
		wantLook = pos + (cos(angle) * 128.0, sin(angle) * 128.0, 20.0);
		if (InStateSequence(CurState, FindState("See"))) SetStateLabel("Spawn");
		lastPos = pos;
		return true;
	}
	// (marine.zs Used) Use on him, in such a fight. True: that was all of it
	bool SdUsed()
	{
		if (sdOf == null) return false;
		if (sdSide == 1) { if (!isDown) NoOrder(); return true; }
		if (!isDown) return false;
		if (sdOf.SideNow(leader) == 0) SdGetUp("you reached him");      // (not while you are DOWN yourself)
		return true;
	}

	// ------------------------------------------------------------------------------------------------ his eyes and ears (RSQCO_SidePlan SpTick)
	void SdKnows(RSQCO_SidePlan p)
	{
		for (int i = sdWho.Size() - 1; i >= 0; i--) if (sdWho[i] == null || p.kWho.Find(sdWho[i]) == p.kWho.Size()) { sdWho.Delete(i); sdNote.Delete(i); sdSaw.Delete(i); }
		for (int i = 0; i < p.kWho.Size(); i++) if (sdWho.Find(p.kWho[i]) == sdWho.Size()) { sdWho.Push(p.kWho[i]); sdNote.Push(0); sdSaw.Push(-100000); }
	}
	// he sees him, this tic
	bool SdSees(Actor mo) { int i = sdWho.Find(mo); return i < sdWho.Size() && sdSaw[i] == level.maptime; }
	// (marine.zs Fight, where it was CheckSight)
	bool SdEyesOn(Actor mo)
	{
		if (mo == null) return false;
		return (mo.player != null || mo is "RSQCO_Marine") ? SdSees(mo) : CheckSight(mo);
	}
	// one line to the man he is on every tic, and one to the others in turn
	void SdEyes(RSQCO_SidePlan p)
	{
		int n = sdWho.Size();
		if (n == 0) return;
		int t = foe != null ? sdWho.Find(foe) : n;
		if (t < n) SdEye(t, 1, p);
		sdTurn = (sdTurn + 1) % n;
		if (sdTurn != t) SdEye(sdTurn, n, p);
	}
	private void SdEye(int i, int by, RSQCO_SidePlan p)
	{
		int now = level.maptime;
		Actor mo = sdWho[i];
		if (mo == null) return;
		double gap = Distance2D(mo), off = abs(DeltaAngle(body != null ? body.headYaw : angle, AngleTo(mo)));
		bool had = now <= sdSaw[i] + RV_KEEP;
		double need = SdNeed(mo, gap, off, p);
		if (had) need = off < RV_EDGE || gap < RV_TOUCH ? 1.0 : 0.0;
		if (gap > RV_FAR || need <= 0 || !CheckSight(mo)) { sdNote[i] = max(sdNote[i] - by / 70.0, 0.0); return; }
		sdNote[i] = min(sdNote[i] + by / need, 1.0);
		if (!had && sdNote[i] < 1.0) return;
		if (!had && (foe == null || foe == mo || !SdEyesOn(foe)))
		{
			// new to him: a moment longer when he had no idea
			rvQuick = now < sdWarn + RV_WARY ? 7 : random[RSQCO_Move](14, 18);
			seeTic = now;
			foe = mo;
		}
		else if (had && mo == foe && now > sdSaw[i] + 10) { rvQuick = 7; seeTic = now; }      // (back round the corner, and he was waiting for it)
		sdSaw[i] = now; sdNote[i] = 1.0;
		if (foe == mo) { foeSeen = now; foeAt = mo.pos; }
		p.SpTell(mo, mo.pos, true);
	}
	// how many tics of it he takes to notice; 0: from there he can not. (rival.zs RvNeed, for anybody and not only for you)
	private double SdNeed(Actor mo, double gap, double off, RSQCO_SidePlan p)
	{
		if (gap < RV_TOUCH) return 6.0;
		double need = 3.0 + gap / 48.0;
		if (off > RV_AHEAD)
		{
			if (off > RV_EDGE || gap > (off > RV_WIDE ? RV_NEXT : RV_SIDE)) return 0;
			need *= off > RV_WIDE ? 3.0 : 2.0;
		}
		if (gap > RV_HARD && p.SpPace(mo) < 1.0) need *= 2.0;
		if (mo.bShadow) need *= 2.0;
		if (level.maptime < sdWarn + RV_WARY) need *= 0.6;
		return max(need, 2.0);
	}
	void SdEars(RSQCO_SidePlan p)
	{
		int now = level.maptime;
		if (now < sdEarNext) return;
		for (int i = 0; i < sdWho.Size(); i++)
		{
			Actor mo = sdWho[i];
			if (mo == null || now <= sdSaw[i] + 9) continue;
			let o = RSQCO_Marine(mo);
			bool bang = o != null ? o.sdBang : sdHeard == mo;
			double far = 0;
			if (bang) far = RV_SHOT;
			else if (((now + born + i * 5) % 18) == 0 && mo.pos.z <= mo.floorz + 1.0)
			{
				double pace = p.SpPace(mo);
				if (pace > 4.0) far = pace > 9.0 ? RV_RUN : RV_WALK;
			}
			if (far <= 0) continue;
			double gap = Distance2D(mo), chance = 1.5 * (1.0 - gap / far);
			if (chance <= 0 || frandom[RSQCO_Move](0.0, 1.0) > chance) continue;
			double a = frandom[RSQCO_Move](0.0, 360.0), r = 48.0 + gap * 0.25 * frandom[RSQCO_Move](0.0, 1.0);
			p.SpTell(mo, (mo.pos.x + cos(a) * r, mo.pos.y + sin(a) * r, mo.pos.z), false);
			sdWarn = now; sdEarNext = now + 35;
			return;
		}
	}

	// (tacsquad.zs TsUnder, for his cover) is he likely to be shot at? One of them was before him a moment ago
	bool SdUnder()
	{
		for (int i = 0; i < sdWho.Size(); i++) if (sdWho[i] != null && sdSaw[i] >= level.maptime - 35 && Distance2D(sdWho[i]) < RSQCO_Squad.TS_SHOOT_FAR) return true;
		return false;
	}
	// (marine.zs Hostile) a player, or another of them
	bool SdHostile(Actor mo) { return mo != null && mo.health > 0 && RSQCO_Sides.Foe(self, mo); }

	// ------------------------------------------------------------------------------------------------ whom he shoots at (marine.zs Pick)
	void SdPick()
	{
		int now = level.maptime;
		Actor best = null;
		double least = 1000000.0;
		for (int i = 0; i < sdWho.Size(); i++)
		{
			Actor mo = sdWho[i];
			if (mo == null || sdSaw[i] < now - 3 || !SdAgainst(mo)) continue;
			double w = Distance2D(mo);
			if (mo == foe) w = w * 0.7 - 60.0;                  // (he does not flit)
			if (w < least) { least = w; best = mo; }
		}
		// nobody: a monster that is after him, or, one of yours, after you. Else he lets them be
		if (best == null) for (int i = 0; i < bnWho.Size(); i++)
		{
			Actor mo = bnWho[i];
			if (mo == null || bnSeeHim[i] == 0 || !(mo.target == self || (sdSide == 0 && mo.target == leader)) || !Hostile(mo)) continue;
			double w = Distance2D(mo);
			if (w < SIGHT && w < least) { least = w; best = mo; }
		}
		if (best != null)
		{
			if (best != foe) { foe = best; foeSeen = now; foeAt = best.pos; }
			return;
		}
		if (foe != null && (!Hostile(foe) || now - foeSeen > FORGET)) foe = null;
	}

	// ------------------------------------------------------------------------------------------------ his aim (duel.zs DuelMiss)
	// as against you alone (rival.zs RvAim): by the distance, his pace, how fast the other crosses his view, and it settles. And more of them than of you: each of them worse
	private void SdAim()
	{
		if (sdOf == null || foe == null) return;
		Vector2 here = foe.pos.xy;
		Vector2 d = here - pos.xy;
		if (foe != sdAimOf || !SdSees(foe)) { sdAimOf = foe; sdSweep = 0; sdSettle = 0; sdHold = random[RSQCO_Shot](70, 175); }
		else
		{
			Vector2 go = here - sdAimAt;
			if (go.Length() > 40.0) go = (0, 0);
			double g = max(d.Length(), 64.0);
			double s = abs(d.x * go.y - d.y * go.x) / (g * g) * 57.2958 * 35.0;
			sdSweep += (s - sdSweep) * (s > sdSweep ? 0.3 : 0.08);
			sdSettle = sdSweep > VX_SWEEP ? max(sdSettle - 0.05, 0.0) : min(sdSettle + 1.0 / max(sdHold, 1), 1.0);
		}
		sdAimAt = here;
		double w = DU_ERR * RV_BASE * (1.0 + max(d.Length() - 200.0, 0.0) / RV_ERR_FAR);
		w *= 1.0 + RV_ERR_HIS * min(vel.xy.Length() / FM_SPEED, 1.0) + RV_ERR_YOU * min(sdSweep / VX_SWEEP, VX_SWEEP_MOST);
		w *= 1.0 - RV_ERR_SET * sdSettle;
		w *= 1.0 + 0.25 * max(sdOf.Standing(sdSide) - sdOf.Standing(1 - sdSide), 0);
		sdWild = min(w, RV_ERR_MOST);
	}
	double SdMiss()
	{
		if (foe == null || (foe.player == null && !(foe is "RSQCO_Marine"))) return 0;      // (a monster: he shoots as ever)
		SdAim();
		if (level.maptime >= duErrTic) { duErrTic = level.maptime + random[RSQCO_Shot](9, 35); duErr = frandom[RSQCO_Shot](-1.0, 1.0); }
		return clamp(duErr, -1.0, 1.0) * sdWild;
	}

	// ==== A TIC OF IT (marine.zs Think, when nothing carries him). True: that was his tic. False: he does what he always does, that is, he is with you
	bool SdTick()
	{
		if (sdOf == null || leader == null) return false;
		int now = level.maptime, ph = sdOf.phase;
		if (ph != RSQCO_Sides.SI_FIGHT)
		{
			if (sdSide == 0 || !sdOf.on) return false;
			foe = null; hadFoe = false;
			if (ph == RSQCO_Sides.SI_READY && !sdOf.hid) SdWalkOff(); else SdStand(ph == RSQCO_Sides.SI_REST);
			return true;
		}
		let p = sdOf.PlanOf(self);
		if (p == null) { foe = null; hadFoe = false; SdStand(false); return true; }
		if (sdSide == 0)
		{
			// yours: nothing to do for them here, and he comes along with you as ever
			bool busy = staying || sqRole != 0 || tsOn || (foe != null && foeSeen >= now - 1 && Distance2D(leader) < Leash());
			if (!busy) return false;
		}
		else if (!level.IsPointInLevel(pos) || !TestMobjLocation()) { if (++badTics > 17) SdAnew(); }
		else badTics = 0;
		BatTick();                                              // (as Think has it: a monster's shot, with RSQ Saber loaded. bat.zs)
		Dodge();
		if (dashTic == now) return true;
		bool clears = GetClear();                               // (a live grenade beside him)
		Fight();
		if (clears) return true;
		if (!OnFloor() && mwWhy == 0) { SqDone(true); return true; }      // (off a step: it carries him)
		if (sqRole == SQ_HELP) { SdHelps(p); return true; }
		if (sqRole != 0 && SqMove()) return true;               // (on his way round, or there: squad.zs)
		if (tsOn && TsMove()) return true;                      // (his cover: tacsquad.zs)
		if (sdSide == 0) SdBeside(); else SdStalk(p);
		return true;
	}

	// ---- his feet, his face, his head, when this file moves him. idle: the way he faces with nobody in his sights
	private void SdFeet(double idle)
	{
		double fast = vel.xy.Length();
		bool going = fast > 1.0, runs = fast > FM_SPEED + 1.5;
		wantYaw = runs ? atan2(vel.y, vel.x) : foe != null ? aimYaw : idle;
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		if (foe != null) wantLook = foeAt + (0, 0, 32.0);
		else wantLook = pos + (cos(idle) * 256.0, sin(idle) * 256.0, 38.0);
		wantGesture = going ? 1 : 0;
		if (ackTics > 0) { ackTics--; if (!going) wantGesture = refused ? 4 : 3; }
		SqDone(going);
	}
	private void SdStand(bool atYou)
	{
		vel.xy = (0, 0);
		double yaw = angle;
		if (atYou && CheckSight(leader)) yaw = AngleTo(leader);
		SdFeet(yaw);
		if (atYou) wantLook = leader.pos + (0, 0, leader.height * 0.8);
	}
	// no trail of yours to put them on: they walk off from you, as before a 1 v 1
	private void SdWalkOff()
	{
		static const double OFFS[] = { 0, 40, -40, 80, -80 };
		vel.xy = (0, 0);
		Vector2 d = pos.xy - leader.pos.xy;
		double far = d.Length(), yaw = far > 2.0 ? atan2(d.y, d.x) + mate * 25.0 : angle;
		if (far < 900.0) for (int k = 0; k < 5; k++)
		{
			Vector2 w = (cos(yaw + OFFS[k]), sin(yaw + OFFS[k]));
			if (!Walkable(pos, (pos.xy + w * 48.0, pos.z)) || !WsWay(pos.xy, pos.z, pos.xy + w * 48.0)) continue;
			vel.xy = w * 9.0;
			break;
		}
		SdFeet(yaw);
	}
	// he has lost his way for good: on your trail again, where you do not see him. Never before your eyes
	private void SdAnew()
	{
		badTics = 0;
		if (InHisView(pos) && CheckSight(leader)) return;
		int spot = HuntSpot();
		if (spot < 0) return;
		TsDrop("he has lost his way");
		HuntPut(spot);
		nSdPut++;
		Say("SIDES on your trail again");
	}

	private bool SdStraight(Vector3 to) { return RSQCO_Tac.Ready() ? RSQCO_Tac.Straight(self, pos, to) : HallClear(to.xy); }
	// to a place, straight or by a way he finds (mapway.zs). 0 he is on it, or thinks; 1 he is there; 2 he knows none
	private int SdGoTo(Vector3 to, double pace)
	{
		int now = level.maptime;
		Vector2 d = to.xy - pos.xy;
		double left = d.Length();
		vel.xy = (0, 0);
		if (left < REACH && abs(to.z - pos.z) < 48.0) { if (mwWhy != 0) MwDrop(); sdStuck = 0; return 1; }
		if (now < sdRough) sdPlain = false;
		else if (((now + born) & 3) == 0 || now > sdPlainTic + 4) { sdPlainTic = now; sdPlain = left < 900.0 && SdStraight(to); }
		if (sdPlain && OnFloor())
		{
			if (mwWhy != 0) MwDrop();
			vel.xy = d / max(left, 0.1) * min(pace, left);
			if ((pos.xy - lastPos.xy).Length() < 0.7) sdStuck++; else if (sdStuck > 0) sdStuck--;
			if (sdStuck > 12) { sdStuck = 0; sdRough = now + 70; }      // (caught on something: by a way, then)
			return 0;
		}
		// (it is another place by now: another way, but not every tic)
		if (mwWhy == MW_ROUND && (mwTo.xy - to.xy).Length() > max(160.0, left * 0.3) && now >= sdRetry) MwDrop();
		if (mwWhy != MW_ROUND)
		{
			if (now < sdRetry) return 0;
			sdRetry = now + 35;
			if (mwWhy != 0) MwDrop();
			if (!MwAsk(to, MW_ROUND)) return 2;
		}
		int r = MwStep(pace);
		if (r == MW_THINK) vel.xy = (0, 0);
		if (r != MW_NONE && r != MW_THERE) return 0;
		MwDrop();
		vel.xy = (0, 0);
		sdRetry = now + 35;
		return r == MW_THERE ? 1 : 2;
	}

	// from side to side at his gun's distance (marine.zs FightMove, without you to stay by, or with: tether). He never steps into your line of fire when he is yours
	private void SdFoot(double tether)
	{
		int now = level.maptime;
		vel.xy = (0, 0);
		if (foe == null || !OnFloor()) return;
		if (tether > 0 && flankTic == now && flankDir.Length() > 0.5) { vel.xy = flankDir * 7.0; return; }      // (you are in his line: marine.zs Fight)
		RSQCO_Gun g = Gun();
		Vector2 to = foeAt.xy - pos.xy;
		double far = to.Length();
		if (far < 1.0) return;
		Vector2 fwd = to / far;
		Vector2 side = (-fwd.y, fwd.x);
		if (fmSide == 0) { fmSide = random[RSQCO_Move](0, 1) == 0 ? 1 : -1; fmTic = now; }
		if (now - fmTic > FM_MIN && frandom[RSQCO_Move](0.0, 1.0) < FM_FLIP) { fmSide = -fmSide; fmTic = now; }
		if ((now & 3) == 0) fmBack = frandom[RSQCO_Move](0.0, 1.0) < BackOdds();
		double ideal = IdealDist(g) * Nearer();
		for (int k = 0; k < 2; k++)
		{
			Vector2 way = side * fmSide;
			if (g.shot == RSQCO_Gun.S_MELEE) { if (far <= radius + foe.radius + 8.0) return; way = fwd; }
			else if (fmBack) way -= fwd;
			else if (far > ideal + FM_RANGE) way += fwd;
			else if (far < ideal - FM_RANGE) way -= fwd;
			if (way.Length() < 0.01) way = side * fmSide;
			way = way.Unit();
			Vector2 p = pos.xy + way * 40.0;
			double fromYou = (p - leader.pos.xy).Length();
			bool may = tether <= 0 || (fromYou < tether && fromYou > SPACE && !InYourFire(p));
			if (may && Walkable(pos, (p, pos.z))) { vel.xy = way * FM_SPEED; nFightMove++; return; }
			fmSide = -fmSide; fmTic = now;
		}
	}

	// yours, with somebody in his sights and no cover: beside you, or where you told him to stay
	private void SdBeside()
	{
		if (staying) vel.xy = (0, 0); else SdFoot(Leash());
		SdFeet(foe != null ? aimYaw : angle);
	}

	// Rip and his men, with no other part: they shoot at whom they see, and look for whom they do not
	private void SdStalk(RSQCO_SidePlan p)
	{
		int now = level.maptime;
		vel.xy = (0, 0);
		if (foe != null && foeSeen >= now - 9)
		{
			if (mwWhy != 0) MwDrop();
			sdLook = 0; sdNoWay = 0;
			SdFoot(0);
			SdFeet(aimYaw);
			return;
		}
		int k = p.SpBest(self);
		if (sdLook != 0)
		{
			// there, and nobody: ahead, one side, the other, and behind him (rival.zs RvHunt)
			int stage = (now - sdLook) / RV_STEP;
			if (stage < 4 && (k < 0 || p.SpNews(k) <= sdLook))
			{
				double by = stage == 1 ? 70.0 : stage == 2 ? -70.0 : stage == 3 ? 160.0 : 0.0;
				RvStand(sdLookYaw + by * 0.6, sdLookYaw + by);
				return;
			}
			if (k >= 0 && p.SpNews(k) <= sdLook) { p.SpSearched(k); foe = null; hadFoe = false; }
			sdLook = 0;
			k = p.SpBest(self);
		}
		if (k < 0) { SdFeet(angle); return; }                   // (till the next hint: a few seconds)
		Vector3 to = p.SpAt(k);
		double left = (to.xy - pos.xy).Length();
		bool near = left < 640.0;
		if (near && !p.SpMayGo(self)) { SdFeet(SqYawTo(to.xy)); return; }      // (another comes on: his gun is on the place)
		int r = SdGoTo(to, near ? HU_PACE : 11.0);
		if (r == 1 || (left < 224.0 && ((now + born) % 9) == 0 && WsRay(pos + (0, 0, 41.0), to + (0, 0, 32.0), false)))
		{
			// (he is there, or sees from here that nobody is)
			if (mwWhy != 0) MwDrop();
			vel.xy = (0, 0);
			sdLook = now; sdLookYaw = SqYawTo(to.xy);
			if (r == 1) sdLookYaw = angle;
			foe = null; hadFoe = false;                         // (or his head would stay on where he last saw one)
			sdNoWay = 0;
		}
		else if (r == 2)
		{
			p.SpSearched(k);                                    // (no way there: the next place)
			if (++sdNoWay > 3) { sdNoWay = 0; SdAnew(); }
		}
		SdFeet(SqYawTo(to.xy));
	}

	// to a man of his side who is DOWN, or to you, and on him
	private void SdHelps(RSQCO_SidePlan p)
	{
		int now = level.maptime;
		vel.xy = (0, 0);
		if (sdYou != null)
		{
			int n = RSQCO_Sides.Number(sdYou);
			if (n < 0 || !sdOf.youOut[n] || sdYou.health <= 0) { SqLeave("you are up", false); sdYou = null; SdFeet(angle); return; }
			bool on1 = Distance2D(sdYou) < (sqKneel > 0 ? SQ_ON + 20.0 : SQ_ON) && abs(sdYou.pos.z - pos.z) < 48.0;
			if (!on1)
			{
				sqKneel = 0;
				if (SdGoTo(sdYou.pos, SQ_PACE + 3.0) == 2 && now > sqTic + 350) { SqLeave("he can not reach you", false); sdYou = null; }
				SdFeet(angle);
				return;
			}
			if (mwWhy != 0) MwDrop();
			sqKneel++;
			wantYaw = AngleTo(sdYou);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			wantLook = sdYou.pos + (0, 0, sdYou.height * 0.6);
			wantGesture = 5;
			SqDone(false);
			if (sqKneel < SQ_LIFT) return;
			sdOf.YouUp(n);
			p.nHelped++;
			SqLeave("you are up", false);
			sdYou = null;
			return;
		}
		let f = p.fallen;
		if (f == null || !f.isDown) { SqLeave("he is up", false); SdFeet(angle); return; }
		if (sqKneel == 0 && (Distance2D(f) > 150.0 || !SdStraight(f.pos)))
		{
			if (SdGoTo(f.pos, SQ_PACE + 1.0) == 2 && now > sqTic + 175) SqLeave("no way to him", false);
			SdFeet(angle);
			return;
		}
		if (mwWhy != 0) MwDrop();
		if (!SqMove()) SdFeet(angle);                           // (the last of it, and his hand: squad.zs)
	}
}
