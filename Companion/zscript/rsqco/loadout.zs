// RSQ Companion: THREE GUNS, NOT A LOCKER (the owner, 2026-12-24 10:35: "combat control, we can tell him to use certain kinds of
// weapons or not?"; 10:40: "he proibablyt doesn't need a full arsenal?"). Run on the rig: notes/TO_TEST.md.
//
//   HIS SIDEARM   the pack's first short gun. Always his, never dry.
//   HIS MAIN GUN  what he fires nearly all the time.
//   HIS HEAVY     a gun that fires missiles (a rocket launcher, a plasma rifle, a BFG): for what is tough, and never where its
//                 blast could reach you or him.
// THE ORDER USE THIS (the owner, 2026-12-29: "Match my gun: He switches when you do until you pick it again"). Taken: he uses the gun you hold, and changes when you
//   change. Taken again: that is over, and he has what he had before. It goes before everything below, whatever His Guns says, from map to map and in a saved game.
//   Fists, a saber, a grenade in your hand, a gun he can not use: he stays with the last one, and says nothing. With no rounds for it he takes one of his own till he has some.
//   One that bursts he holds as you do, and Shoot (marine.zs) keeps it quiet where the blast could reach you or him. Not while he is against you: LoMatched. It is Rip's
//   alone, not the squad's. NOT COMPILED, NOT RUN.
// YOU GIVE THEM TO HIM. Hold a gun out to him (takes.zs), or carry one off the gun bench to his chest (seats.zs): a gun that fires missiles is his heavy from then on, any
//   other his main. The pistol given is a main gun too: then he fires nothing else. His heavy given again off the bench: he puts it away and has none.
//   Yours stays yours: he has his own copy, and keeps it from map to map (RSQCO_LoadoutKept, a thing in your pockets that
//   is on no bar), whether or not you still carry one. A gun the pack's table does not have: a shake of the head.
// UNTIL YOU GIVE HIM ONE his main is whichever of the guns you carry fits the monster before him, and he has no heavy.
// His grenades and his shield are apart from this. "Every One You Carry" in His Guns is how it was: Choose, marine.zs.
// THE SCORES are Worth's (marine.zs): his heavy comes out when it is worth LO_HEAVY or more against what he is fighting. This lane's.

class RSQCO_LoadoutKept : Inventory
{
	String mainGun, heavyGun;
	bool matching; String matchGun;         // the order Use This is on, and the last gun of yours he took up for it
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
}

class RSQCO_CmdGun : RSQCO_Command
{
	Default { Tag "Rip: Use This"; Inventory.Icon "RQCIGN"; }
	override bool Give(RSQCO_Marine him) { him.TakeGun(); return true; }
}

extend class RSQCO_Marine
{
	const LO_HEAVY = 75.0;
	String loMain, loHeavy;         // weapon classes; "" none given
	bool loRead;
	int nGiven;
	bool loMatch;                   // the order Use This: he has the gun you have
	String loLast;                  // ...the last one of yours that he can use
	String loBefore;                // ...and what was in his hands when you gave the order
	transient Weapon loSeeR, loSeeO; transient RSQCO_Guns loSeeIn;      // what you held when it was last looked at, and the table it was looked up in

	bool ThreeGuns() { return cvGuns == null || cvGuns.GetInt() == 0; }
	bool Given(RSQCO_Gun g)
	{
		LoadoutRead();
		if (g == null) return false;
		return (loMain != "" && g.weapon ~== loMain) || (loHeavy != "" && g.weapon ~== loHeavy) || (loMatch && loLast != "" && g.weapon ~== loLast);
	}

	// (what you gave him on an earlier map)
	void LoadoutRead()
	{
		if (loRead || leader == null) return;
		loRead = true;
		let k = RSQCO_LoadoutKept(leader.FindInventory("RSQCO_LoadoutKept"));
		if (k != null) { loMain = k.mainGun; loHeavy = k.heavyGun; loMatch = k.matching && mate == 0; loLast = k.matchGun; }
	}

	// the gun of the table that this weapon of yours is, itself or by a class it comes from (a pack's gun for the other hand)
	// (make: one in no table is made out, as far as it can be)
	RSQCO_Gun TableGun(Weapon w, bool make = true) { return w != null ? TableGunOf(w.GetClass(), make) : null; }
	RSQCO_Gun TableGunOf(class<Weapon> wc, bool make = true)
	{
		if (wc == null || hand == null || hand.guns == null) return null;
		class<Object> c = wc;
		for (int up = 0; c != null && up < 12; up++)
		{
			String n = c.GetClassName();
			let g = hand.guns.Find(n);
			if (g != null) return g;
			c = c.GetParentClass();
		}
		class<Actor> was = Actor.GetReplacee(wc);
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			class<Actor> gc = hand.guns.guns[i].weapon;
			if (gc != null && (gc == was || Actor.GetReplacee(gc) == wc)) return hand.guns.guns[i];
		}
		return make ? GxMake(wc) : null;                        // (in no table: what can be read of it. sharpguns.zs)
	}

	// THE ORDER USE THIS: on, and taken again, off
	void TakeGun()
	{
		if (leader == null || leader.player == null) return;
		LoadoutRead();
		ackTics = 30;
		if (loMatch) { LoMatchOff(); return; }
		if (isDown || !Kitted())
		{
			refused = true;
			Say("LOADOUT no: he is down, or he has only his shotgun");
			return;
		}
		refused = false;
		loMatch = true;
		loLast = "";                                            // (you hold nothing he can use: his own choice till you do)
		loBefore = held != null ? held.weapon : "";
		loSeeR = null; loSeeO = null; loSeeIn = null;
		LoLook();
		LoKeep();
		nGiven++;
		Say(String.Format("LOADOUT he uses the gun you use: %s", loLast == "" ? "none yet" : loLast));
	}
	private void LoMatchOff()
	{
		loMatch = false;
		loLast = "";
		refused = false;
		LoKeep();
		// what was in his hands before, at once, if he still has it. Then Choose, as ever: what you gave him, else what fits
		if (loBefore != "" && Kitted() && !NotYours())
		{
			let g = hand.guns.Find(loBefore);
			if (g != null && g != held && Owns(g) && Loaded(g)) { held = g; nSwap++; nextShot = max(nextShot, level.maptime + 18); }
		}
		loBefore = "";
		chooseTic = 0;
		Say("LOADOUT his own guns again");
	}

	// (marine.zs Gun1, once a tic) have you changed guns? Looked up only when what you hold is another thing than before
	void LoLook()
	{
		LoadoutRead();
		if (!loMatch || mate > 0 || leader == null || leader.player == null || hand == null || hand.guns == null) return;
		Weapon r = leader.player.ReadyWeapon, o = leader.player.OffhandWeapon;
		if (r == loSeeR && o == loSeeO && hand.guns == loSeeIn) return;
		loSeeR = r; loSeeO = o; loSeeIn = hand.guns;
		let g = LoUsable(r);
		if (g == null) g = LoUsable(o);                         // (a fist or a saber in the one hand, a gun in the other)
		if (g == null || g.weapon ~== loLast) return;
		loLast = g.weapon;
		LoKeep();
		kitTic = 0; chooseTic = 0;                              // (he has one too, and takes it up now)
		Say(String.Format("LOADOUT you changed, and so does he: %s", loLast));
	}
	// a blade only if the pack's table has it (a saw): GxMake would make one of any fist or saber
	private RSQCO_Gun LoUsable(Weapon w)
	{
		if (w == null) return null;
		let g = TableGun(w, !w.bMeleeWeapon);
		if (g == null || !g.gxMade) return g;
		if (g.shot == RSQCO_Gun.S_MELEE) return null;
		// (a thing you throw has ammo as a launcher has, and was made out as one)
		String n = w.GetClassName();
		n = n.MakeLower();
		if (n.IndexOf("launch") < 0 && (n.IndexOf("nade") >= 0 || n.IndexOf("flare") >= 0)) return null;
		return g;
	}

	// (marine.zs Choose) the gun he has because you have it; null: he chooses as ever
	RSQCO_Gun LoMatched()
	{
		if (!loMatch || mate > 0 || NotYours() || broken || loLast == "") return null;
		let g = hand.guns.Find(loLast);
		if (g == null || !Owns(g) || !Loaded(g) || GxNoSaw(g)) return null;
		return g;
	}

	// what goes with you from map to map
	private void LoKeep()
	{
		if (leader == null) return;
		let k = RSQCO_LoadoutKept(leader.FindInventory("RSQCO_LoadoutKept"));
		if (k == null)
		{
			leader.GiveInventory("RSQCO_LoadoutKept", 1);
			k = RSQCO_LoadoutKept(leader.FindInventory("RSQCO_LoadoutKept"));
		}
		if (k == null) return;
		k.mainGun = loMain; k.heavyGun = loHeavy;
		k.matching = loMatch; k.matchGun = loLast;
	}

	// A GUN YOU GIVE HIM (takes.zs, seats.zs), his from then on. While he uses the gun you use he keeps it for after
	void LoadoutSet(RSQCO_Gun g)
	{
		LoadoutRead();
		ackTics = 30;
		refused = false;
		if (g.shot == RSQCO_Gun.S_MISSILE) loHeavy = (loHeavy ~== g.weapon) ? "" : g.weapon;
		else loMain = g.weapon;
		LoKeep();
		nGiven++;
		kitTic = 0; chooseTic = 0;
		Say(String.Format("LOADOUT main %s, heavy %s", loMain == "" ? "his own choice" : loMain, loHeavy == "" ? "none" : loHeavy));
	}

	RSQCO_Gun MainGun()
	{
		LoadoutRead();
		if (loMain != "") { let g = hand.guns.Find(loMain); if (g != null) return g; }      // (another pack this time: his own choice again)
		// THE ONE THAT FITS, of all you carry, by how far off his monster is and how tough (the owner, 2026-12-28: "He should always use relevant wrapons"; it was the
		// first shotgun of the table). Never one that bursts: that is his heavy, and you give it to him
		RSQCO_Gun best = null; double top = 0;
		double far = foe != null ? Distance3D(foe) : 300.0;
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			let g = hand.guns.guns[i];
			if (g.shot == RSQCO_Gun.S_MELEE || (g.shot == RSQCO_Gun.S_MISSILE && Bursts(g)) || !Owns(g) || !Loaded(g)) continue;
			double w = Worth(g, far, foe != null ? foe.health : 60, foe != null && foe.bBoss) + (g == held ? 12.0 : 0.0);
			if (w > top) { top = w; best = g; }
		}
		return best != null ? best : Sidearm();
	}

	// YOU GAVE HIM NO HEAVY: where a pack sends his shots itself and sees to it that none of them hurts you (`fires`), he takes the one that fits of what you carry
	private RSQCO_Gun OwnHeavy(double far, int hp, bool boss)
	{
		RSQCO_Gun best = null; double top = 0;
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			let g = hand.guns.guns[i];
			if (g.fires == "" || !Bursts(g) || !Owns(g) || !Loaded(g)) continue;
			double w = Worth(g, far, hp, boss) + (g == held ? 8.0 : 0.0);
			if (w > top) { top = w; best = g; }
		}
		return best;
	}

	// which of the three (marine.zs Choose)
	RSQCO_Gun ChooseOfThree(double far, int hp, bool boss)
	{
		let m = MainGun();
		RSQCO_Gun h = loHeavy != "" ? hand.guns.Find(loHeavy) : OwnHeavy(far, hp, boss);
		if (h != null && (!Owns(h) || !Loaded(h))) h = null;
		// (Shoot would hold it for as long as the monster is beside you, and he would stand there with it: his main has that one)
		if (h != null && foe != null && !duelOn && leader != null && Bursts(h) && foe.Distance3D(leader) < BlastYou(h)) h = null;
		if (m != null && (!Owns(m) || !Loaded(m) || GxNoSaw(m))) m = null;
		m = GxMain(m);                                          // (sharpguns.zs)
		double heavy = h != null ? Worth(h, far, hp, boss) : 0.0;
		if (h != null && h == held && heavy > 0) heavy += 8.0;              // (as Choose: no swapping for a hair's difference)
		if (h != null && foe != null && heavy >= LO_HEAVY) return h;
		if (m != null) return m;
		if (h != null && heavy > 0) return h;
		return Sidearm();
	}
}
