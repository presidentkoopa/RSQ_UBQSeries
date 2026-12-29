// RSQ Companion: 1 v 1 (the owner, 2026-12-24 03:30: "someone we can 1 v 1"; 03:35: "real damage both ways, toggle on off";
// 09:00, of losing it: DOWN, "when he comes to get us, the countdown stops"). Run on the rig: notes/TO_TEST.md.
//
// THE ORDER "1 v 1" (RSQ Wheel's ITEMS ring, or the inventory bar) starts it; taken again it calls it off.
//   FIRST       DU_READY tics in which he walks off from you, his back turned, to DU_APART. Nobody can be hurt yet. Both
//               controllers knock twice at the word and once as it begins (Controller Pulse).
//   THEN        he fights you as he fights a monster: the same gun for the distance, the same turn of his aim, footwork,
//               reloads and dives (from your missiles too). Out of sight he comes down your trail after you.
//   WHAT IS OFF his rule never to fire where you stand (that is what this is); the shots that fly through him (yours now
//               hit him); and every trick of his arms but the butt of his gun: no fist, blade, whip, saw, hook, grenade.
//               His Guns' upgrades do not ride on what he fires at you, but for the pace of Rapid Fire.
//   HE MISSES   his aim wanders up to DU_ERR degrees off you, a new error every DU_ERR_FOR tics. Without it he is a machine.
//               (With He Thinks For Himself on the error grows with distance and speed and settles while you stand: rival.zs RvAim.)
//   REAL DAMAGE (Options, on): your health and his. The first to be brought down loses.
//               YOU:  with RSQ SlowMo you go DOWN with no kill owed ("down.friend", down.zs FriendDown) and he comes and
//                     gets you up (rescue.zs). It does not count toward your DOWNs. Without RSQ SlowMo, or with its DOWN or
//                     He Revives You off, you are left on one point of health and it is over.
//               HIM:  he goes DOWN and Use on him gets him up, as always. It does not shorten his clock, and his trust in
//                     you does not move.
//               Off: every hit counts and none hurts. DU_PRETEND points each; at nothing it is over.
//   A MONSTER   that hurts either of you ends it: he is your partner that same tic. He will not start one with a monster
//               in his sights, in the Break Room, while he is DOWN, or with He Fights off: a shake of the head.
// HOW YOU ARE KEPT ALIVE: RSQCO_DuelGuard, a thing in your pockets with no picture, hears every hit of HIS before your
// armour does (ModifyDamage: p_interaction.cpp 1217 of the pinned engine, before AbsorbDamage at 1368). The hit that would
// kill you does nothing and ends the duel. Outside a duel it stops anything of his that could still reach you.
// NUMBERS ALL THIS LANE'S OWN, none tried: DU_READY, DU_APART, DU_ERR, DU_ERR_FOR, DU_PRETEND.

class RSQCO_DuelGuard : Inventory
{
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (!passive || damage <= 0 || owner == null) return;
		let him = RSQCO_Marine(source);
		if (him == null) return;
		newdamage = him.DuelYouHurt(damage, owner);
	}
}

extend class RSQCO_Marine
{
	// DU_READY (a setting now: tune.zs) was 105;           // 3 s
	const DU_APART = 256.0;
	// DU_ERR (a setting now: tune.zs) was 5.0;
	const DU_ERR_FOR = 12;
	const DU_PRETEND = 100;
	bool duelOn;
	int duGo;                       // the tic it begins
	bool duReal;
	bool duLost;                    // you were brought down: settled on his next tic
	int duYou, duHim;               // (with real damage off) what is left of each
	double duErr; int duErrTic;
	bool downDuel;                  // he is DOWN by your hand: no kill is owed for him
	int nDuel, nDuelWon, nDuelLost;
	transient CVar cvReal;

	// (in a fight of sides: he is on the other side from you, on his feet, and it has begun. sides.zs)
	bool DuelLive() { return sdOf != null ? sdOf.Live() && sdSide == 1 && !isDown : duelOn && level.maptime >= duGo && !duLost; }
	bool DuelApart(double gap) { return duelOn && sdOf == null && level.maptime < duGo && gap < DU_APART; }

	void DuelAsk()
	{
		if (duelOn) { DuelOver("called off"); return; }
		hunting = false;                // (hunt.zs says so after)
		if (cvFight == null) cvFight = CVar.FindCVar("rsqco_fight");
		if (leader == null || HallHolds() || leader.health <= 0 || isDown || heDown || foe != null || (cvFight != null && !cvFight.GetBool()) || level.MapName.Left(5) ~== "RSQAR")
		{
			refused = true; ackTics = 30;
			Say("DUEL refused");
			return;
		}
		if (psOn) PoseDrop("a duel");           // (PoseTick is not asked in a duel: he would hold his pose through it, with no gun)
		if (leader.FindInventory("RSQCO_DuelGuard") == null) leader.GiveInventory("RSQCO_DuelGuard", 1);
		if (cvReal == null) cvReal = CVar.FindCVar("rsqco_duel_real");
		duelOn = true;
		duReal = cvReal == null || cvReal.GetBool();
		duLost = false;
		duYou = DU_PRETEND; duHim = DU_PRETEND;
		duGo = level.maptime + DU_READY;
		duErrTic = 0;
		thatFoe = null;
		foe = null; hadFoe = false;
		holding = false;
		refused = false; ackTics = 30;
		nDuel++;
		PulseAsk(2);
		Say(String.Format("DUEL in %d tics, %s damage; you %d, he %d", DU_READY, duReal ? "real" : "no", leader.health, health));
	}

	void DuelOver(String why)
	{
		if (!duelOn) return;
		if (sdOf != null) { sdOf.Word(why); return; }      // (one of several: what ends it for all of them, and what does not, is sides.zs's)
		RvOver(why);                    // (who won, for his mood: rival.zs)
		VxOver(why);                    // (he comes out of cover; beaten, his gun falls: sharprival.zs)
		duelOn = false;
		SvStop();                       // (beaten he is DOWN and Think comes no further than that: his saber would have stayed lit in his hand. saberduel.zs)
		hunting = false;
		huNext = 0;
		duLost = false;
		foe = null; hadFoe = false;
		if (!isDown) { ackTics = 30; refused = false; }
		BackToPost();
		Say(String.Format("DUEL over: %s", why));
	}

	// told to stay before it: he goes back there
	void BackToPost()
	{
		if (staying && (post.xy - pos.xy).Length() > 24.0) { sent = true; sentTic = level.maptime; sentFrom = pos; }
	}

	// once a tic (Think)
	void DuelTick()
	{
		if (!duelOn) return;
		if (leader.health <= 0) { DuelOver("you are dead"); return; }
		if (youDown) { DuelOver("a monster has put you down"); return; }
		if (duLost) { DuelYouLose(); return; }
		if (level.maptime == duGo) { seeTic = level.maptime; PulseAsk(1); Say("DUEL begins"); }
	}

	// one of his hits on you, asked by the guard before your armour. What it gives back is what lands
	int DuelYouHurt(int damage, Actor you)
	{
		if (sdOf != null) return sdOf.YouHurt(self, damage, you);      // (sides.zs)
		if (!DuelLive() || you != leader) return 0;
		if (!duReal)
		{
			duYou -= damage;
			if (duYou <= 0) duLost = true;
			return 0;
		}
		int saved = 0;
		let ar = BasicArmor(you.FindInventory("BasicArmor"));
		if (ar != null) saved = min(ar.Amount, int(damage * ar.SavePercent));
		if (damage - saved < you.health) return damage;
		duLost = true;
		return 0;
	}

	private void DuelYouLose()
	{
		nDuelLost++;
		bool real = duReal;
		DuelOver("he won");
		if (!real) return;
		leader.A_SetHealth(1);
		int down = 0;
		if (cvRevive == null) cvRevive = CVar.FindCVar("rsqco_revive");
		if (cvRevive == null || cvRevive.GetBool())
		{
			let sv = HeAsk();
			if (sv != null) down = sv.GetInt("down.friend", "", leader.PlayerNumber(), 0, self);
		}
		if (down == 1) { downByHim = true; dbTic = level.maptime; }
		Say(down == 1 ? "DUEL you are DOWN" : "DUEL no DOWN to be had: you are left on 1 health");
	}

	// one of yours on him (DamageMobj, marine.zs)
	int DuelHimHurt(Actor inflictor, int damage, Actor by = null)
	{
		if (sdOf != null) return SdHurt(inflictor, damage, by);        // (sides.zs)
		hurtTic = level.maptime;
		RvFelt();                       // (rival.zs)
		if (body != null) body.Flinch(AngleTo(inflictor != null ? inflictor : Actor(leader)), damage);
		if (!duReal)
		{
			duHim -= damage;
			if (duHim <= 0) { nDuelWon++; DuelOver("you won"); }
			return 0;
		}
		if (damage < health) { health -= damage; return damage; }
		nDuelWon++;
		DuelOver("you won");
		isDown = true;
		downDuel = true;
		downedBy = null;
		downTic = level.maptime;
		downLate = false;
		health = 1;
		bShootable = false;
		sent = false;
		vel = (0, 0, 0);
		A_StartSound("*death", CHAN_VOICE);
		return 0;
	}

	// how far off you his aim is just now, degrees
	double DuelMiss()
	{
		if (sdOf != null) return SdMiss();                          // (sides.zs)
		if (BrainOn()) return RvMiss();                             // (rival.zs)
		if (level.maptime >= duErrTic) { duErrTic = level.maptime + DU_ERR_FOR; duErr = frandom[RSQCO_Shot](-DU_ERR, DU_ERR); }
		return duErr;
	}
}
