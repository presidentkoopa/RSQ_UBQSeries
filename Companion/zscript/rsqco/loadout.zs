// RSQ Companion: THREE GUNS, NOT A LOCKER (the owner, 2026-12-24 10:35: "combat control, we can tell him to use certain kinds of
// weapons or not?"; 10:40: "he proibablyt doesn't need a full arsenal?"). Run on the rig: notes/TO_TEST.md.
//
//   HIS SIDEARM   the pack's first short gun. Always his, never dry.
//   HIS MAIN GUN  what he fires nearly all the time.
//   HIS HEAVY     a gun that fires missiles (a rocket launcher, a plasma rifle, a BFG): for what is tough, and never where its
//                 blast could reach you or him.
// YOU GIVE THEM TO HIM. Hold a gun and take the order USE THIS: a gun that fires missiles is his heavy from then on, any other his
//   main. The pistol given is a main gun too: then he fires nothing else. His heavy given again: he puts it away and has none.
//   Yours stays yours: he has his own copy, and keeps it from map to map (RSQCO_LoadoutKept, a thing in your pockets that
//   is on no bar), whether or not you still carry one. A gun the pack's table does not have: a shake of the head.
// UNTIL YOU GIVE HIM ONE his main is whichever of the guns you carry fits the monster before him, and he has no heavy.
// His grenades and his shield are apart from this. "Every One You Carry" in His Guns is how it was: Choose, marine.zs.
// THE SCORES are Worth's (marine.zs): his heavy comes out when it is worth LO_HEAVY or more against what he is fighting. This lane's.

class RSQCO_LoadoutKept : Inventory
{
	String mainGun, heavyGun;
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

	bool ThreeGuns() { return cvGuns == null || cvGuns.GetInt() == 0; }
	bool Given(RSQCO_Gun g) { LoadoutRead(); return g != null && ((loMain != "" && g.weapon ~== loMain) || (loHeavy != "" && g.weapon ~== loHeavy)); }

	// (what you gave him on an earlier map)
	void LoadoutRead()
	{
		if (loRead || leader == null) return;
		loRead = true;
		let k = RSQCO_LoadoutKept(leader.FindInventory("RSQCO_LoadoutKept"));
		if (k != null) { loMain = k.mainGun; loHeavy = k.heavyGun; }
	}

	// the gun of the table that this weapon of yours is, itself or by a class it comes from (a pack's gun for the other hand)
	RSQCO_Gun TableGun(Weapon w) { return w != null ? TableGunOf(w.GetClass()) : null; }
	RSQCO_Gun TableGunOf(class<Weapon> wc)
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
		return GxMake(wc);                                      // (in no table: what can be read of it. sharpguns.zs)
	}

	void TakeGun()
	{
		if (leader == null || leader.player == null) return;
		LoadoutRead();
		let g = TableGun(leader.player.ReadyWeapon);
		if (g == null) g = TableGun(leader.player.OffhandWeapon);
		ackTics = 30;
		if (g == null || isDown || !Kitted())
		{
			refused = true;
			Say("LOADOUT no: the gun in your hand is not in the pack's table for him");
			return;
		}
		LoadoutSet(g);
	}

	// (...and takes.zs: a gun you hold out to him)
	void LoadoutSet(RSQCO_Gun g)
	{
		LoadoutRead();
		ackTics = 30;
		refused = false;
		if (g.shot == RSQCO_Gun.S_MISSILE) loHeavy = (loHeavy ~== g.weapon) ? "" : g.weapon;
		else loMain = g.weapon;
		let k = RSQCO_LoadoutKept(leader.FindInventory("RSQCO_LoadoutKept"));
		if (k == null)
		{
			leader.GiveInventory("RSQCO_LoadoutKept", 1);
			k = RSQCO_LoadoutKept(leader.FindInventory("RSQCO_LoadoutKept"));
		}
		if (k != null) { k.mainGun = loMain; k.heavyGun = loHeavy; }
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
