// SLAPPERS ONLY (rsqml_slappers, a server setting, off by default; Options -> Radiant Silvergun Options -> RSQ
// Melee). Moved from RSQ Gun Bonsai VR (rsq_slappers) on 2026-11-01; the stash and the pickup stand-in keep their
// class names (a save may hold them).
//
// WHAT THE TOGGLE DOES:
//   ON   at once (no need to wait for the next level): you are handed the boxing gloves and they
//        are put on both hands; every gun you carry is put away in a stash; gun pickups become
//        nothing while it lasts, and a weapon handed to you later is stashed within a quarter second.
//        You keep only the gloves and the base game's bare fist (owner 11-10, GoldenEye: fists only;
//        sabers, the ShieldSaw and every other melee weapon are stashed too). Ammo stays.
//        At each level start the same is done again.
//   OFF  at once: the stashed guns come back -- with no free ammo (what you had is what you have)
//        -- and the gun that was in your main hand goes back into it. The gloves stay in your
//        inventory. Gun pickups the toggle removed from the current level do not come back.
//
// (Start With Melee Hands, rsqml_gloves, is gone: owner 2026-11-24, "I ONLY NEED ONE SET OF HANDS".)
class RSQ_NoPickup : Actor
{
	// what a gun pickup becomes: nothing, gone on its first tic
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR RenderStyle "None"; }
	States { Spawn: TNT1 A 1; Stop; }
}

// The guns Slappers Only put away, carried with the player across levels.
class RSQ_SlapperStash : Inventory
{
	Array<String> guns;
	String mainGun, offGun;
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE +INVENTORY.QUIET }
}

class RSQML_Slappers : StaticEventHandler
{
	static bool On() { return RSQML.SVI("rsqml_slappers", 0) != 0; }

	int dueTic[MAXPLAYERS];
	int equipStage[MAXPLAYERS], equipTic[MAXPLAYERS];     // putting the gloves on both hands
	int restoreStage[MAXPLAYERS], restoreTic[MAXPLAYERS]; // giving the main gun back its hand
	String restoreOff[MAXPLAYERS];
	bool wasOn, seen, loaded;
	bool boxWas, boxSeen;     // Boxing Gloves, a tic ago (the menu flip equips at once)
	// a map begun: read the toggle afresh, so a new map is never a flip (a static handler is never saved)
	// A SAVE LOADED (2026-12-07): rsqml_slappers is nosave now (owner: options reverted on every load), so a load no longer
	// puts back the toggle the save was made with. What the save holds is read instead (SaveSlapped: guns in the stash), as
	// if it were the toggle before: Slappers Only turned off since -> the guns come back; turned on -> the gloves go on.
	override void WorldLoaded(WorldEvent e) { seen = false; boxSeen = false; loaded = e.IsSaveGame; for (int i = 0; i < MAXPLAYERS; i++) { equipStage[i] = 0; restoreStage[i] = 0; } }
	static bool SaveSlapped()
	{
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let s = RSQ_SlapperStash(players[pn].mo.FindInventory("RSQ_SlapperStash"));
			if (s && (s.guns.Size() > 0 || s.offGun != "")) return true;
		}
		return false;
	}

	override void CheckReplacement(ReplaceEvent e)
	{
		if (e.IsFinal) return;
		// the class that will really spawn, after every replacement so far
		Class<Actor> c = e.Replacement ? e.Replacement : e.Replacee;
		// (performance 2026-12-03: the class first, the setting after -- the setting by name was ~1.4 us on every spawn
		// in the game, and nearly nothing spawned is a weapon; IsGun reads only the class)
		if (!IsGun(c) || !On()) return;
		e.Replacement = "RSQ_NoPickup";
		e.IsFinal = true;
	}

	// SLAPPERS ONLY IS SLAPPERS ONLY (owner 2026-11-10, GoldenEye): every weapon goes but the gloves and the base game's own
	// bare fist (Doom's Fist, Brutal Doom's Melee_Attacks, BD22 VR's off-hand RSQ_Hands: the game falls back on them);
	// the sabers, the ShieldSaw, axes and every other melee weapon are stashed with the guns
	static bool IsGun(Class<Actor> c, Actor pawn = null)
	{
		let w = (Class<Weapon>)(c);
		if (!w) return false;
		String n = c.GetClassName();
		if (RSQML.IsGloveName(n)) return false;
		return !(n ~== "Fist" || n ~== "Melee_Attacks" || n ~== "RSQ_Hands");
	}

	// (called by RSQML_Gloves.WorldThingSpawned, the mod's one spawn hook, 2026-12-22; it was a hook of its own)
	void Spawned(Actor thing)
	{
		// anything that reached the world as a gun anyway (spawned with NO_REPLACE): a gun
		// lying on the floor with no owner goes
		// (performance 2026-11-27: a weapon first, the setting after: most things spawned are no weapon)
		let w = Weapon(thing);
		if (!w || w.owner || !On()) return;
		if (IsGun(w.GetClass())) w.Destroy();
	}

	override void PlayerEntered(PlayerEvent e)
	{
		if (e.PlayerNumber < 0 || e.PlayerNumber >= MAXPLAYERS) return;
		// the kit goes on a few tics in, after the mods that hand out their own weapons at spawn
		dueTic[e.PlayerNumber] = level.maptime + 3;
	}
	override void PlayerRespawned(PlayerEvent e)
	{
		if (e.PlayerNumber >= 0 && e.PlayerNumber < MAXPLAYERS) dueTic[e.PlayerNumber] = level.maptime + 3;
	}

	override void WorldTick()
	{
		bool slap = On();
		// ONE SET OF HANDS (owner 2026-11-24: "I ONLY NEED ONE SET OF HANDS"): Melee's own hands are no longer handed out
		// beside Brutal Doom's fist (Start With Melee Hands, rsqml_gloves, is gone). The punch
		// reader works on any fist. Melee's hands come as the boxing gloves (Boxing Gloves, Slappers Only), and since
		// 2026-12-14 ("fists are fists") as the main hand's fist in BD22 VR Reloaded, which gives the glove in place of
		// Brutal Doom's fists (service.zs "fists"; DropSpareHands keeps it there).
		bool box = false;   // Boxing Gloves is out of the game (owner 2026-12-15 16:40; gloves.zs Gloved): never read
		bool gloves = slap || box;
		// BOXING GLOVES TURNED ON IN THE MENU ARE PUT ON AT ONCE (owner 2026-12-07): given and raised in both hands, as
		// Slappers Only does, with nothing stashed (your guns stay in your inventory). A map start or a load is no flip:
		// there the gloves only go in your inventory, as before (owner 2026-11-11: "Inventory only").
		bool boxFlipOn = boxSeen && box && !boxWas && !slap;
		boxWas = box; boxSeen = true;
		// THE TOGGLE FLIPPED (a nosave cvar, read once a tic): act now, not at the next level
		if (loaded) { loaded = false; wasOn = SaveSlapped(); seen = true; }
		bool flipOn = seen && slap && !wasOn;
		bool flipOff = seen && !slap && wasOn;
		wasOn = slap; seen = true;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let pmo = players[pn].mo;
			if (flipOn)
			{
				// what the off hand held, to give it back when the toggle goes off (a kept melee weapon
				// such as the second saber is never stashed, so it is remembered here)
				let off = pmo.player.OffhandWeapon;
				let stash = StashOf(pmo);
				if (stash && off && !RSQML.IsGloveName(off.GetClassName())) stash.offGun = off.GetClassName();
				GiveGloves(pmo); Strip(pmo); GiveKit(pmo); StartEquip(pn);
			}
			if (flipOff) Restore(pn, pmo);
			if (boxFlipOn) { GiveGloves(pmo); StartEquip(pn); }
			if (dueTic[pn] > 0 && level.maptime >= dueTic[pn])
			{
				dueTic[pn] = 0;
				if (gloves) GiveGloves(pmo);
				else DropSpareHands(pmo);
				if (slap) { Strip(pmo); GiveKit(pmo); StartEquip(pn); }
				// Start With Melee Hands: the gloves go in your inventory only (owner 2026-11-11: "Inventory only").
				// You start with BD22's own start weapon, and the off hand keeps BD22 VR's RSQ_Hands (the
				// pump, the rifle grenade load, the hands on the guns). Equipping both hands at the start
				// (11-02) took the start weapon and RSQ_Hands away.
			}
			// AND IT STAYS THAT WAY: whatever hands you a gun later (a script, a mod's own
			// give, a cheat) loses it within a quarter of a second
			else if (slap && (level.maptime % 8) == pn % 8) Strip(pmo);
			EquipTick(pn, pmo);
			RestoreTick(pn, pmo);
		}
	}

	// a save from before carries Melee's hands as a second pair: they go at the level start (not from a hand holding them).
	// 2026-12-14 (owner: "melee needs to take over from bd22", "fists are fists"): the main-hand glove stays while it is the
	// only fist weapon (Doom's Fist and Brutal Doom's Melee_Attacks gone: BD22 VR Reloaded 3.0.5.4 and later take Brutal
	// Doom's fists away and the glove is the fists, asking "fists", service.zs)
	static void DropSpareHands(PlayerPawn pmo)
	{
		static const String H[] = { "RSQ_Glove", "RSQ_GloveOff" };
		bool otherFist = false;
		for (let it = pmo.Inv; it && !otherFist; it = it.Inv)
		{
			let w = Weapon(it);
			if (w && (w is "Fist" || RSQML_Gloves.IsBDFistClass(w.GetClass()))) otherFist = true;
		}
		for (int i = 0; i < 2; i++)
		{
			if (i == 0 && !otherFist) continue;
			let w = Weapon(pmo.FindInventory(H[i]));
			if (!w || pmo.player.ReadyWeapon == w || pmo.player.OffhandWeapon == w || pmo.player.PendingWeapon == w) continue;
			pmo.RemoveInventory(w);
			w.Destroy();
		}
	}

	static void Give(PlayerPawn pmo, Name cls)
	{
		Class<Inventory> c = cls;
		if (c && !pmo.FindInventory(c)) pmo.GiveInventory(c, 1);
	}

	static void GiveGloves(PlayerPawn pmo)
	{
		Give(pmo, "RSQ_Glove");
		Give(pmo, "RSQ_GloveOff");
	}

	static void GiveKit(PlayerPawn pmo)
	{
		GiveGloves(pmo);     // the gloves only (11-10: no sabers handed out; Slappers Only is fists only)
	}

	// PUT THE GLOVES ON: the main hand first, then the off hand once the main has switched (an
	// off-hand weapon raised while the main is still changing is lost to the switch).
	void StartEquip(int pn) { equipStage[pn] = 1; equipTic[pn] = level.maptime; }

	void EquipTick(int pn, PlayerPawn pmo)
	{
		if (equipStage[pn] == 0) return;
		let p = pmo.player;
		if (level.maptime - equipTic[pn] > 105) { equipStage[pn] = 0; return; }
		let g = Weapon(pmo.FindInventory("RSQ_Glove"));
		let o = Weapon(pmo.FindInventory("RSQ_GloveOff"));
		if (!g) { equipStage[pn] = 0; return; }
		if (equipStage[pn] == 1)
		{
			if (p.ReadyWeapon == g) { equipStage[pn] = 2; return; }
			if (p.PendingWeapon != g) { p.PendingWeapon = g; if (!p.ReadyWeapon) pmo.BringUpWeapon(); }
			return;
		}
		if (!o || p.OffhandWeapon == o) { equipStage[pn] = 0; return; }
		if (p.PendingWeapon == WP_NOCHANGE || p.PendingWeapon == null) p.PendingWeapon = o;
	}

	static RSQ_SlapperStash StashOf(PlayerPawn pmo)
	{
		let s = RSQ_SlapperStash(pmo.FindInventory("RSQ_SlapperStash"));
		if (!s) s = RSQ_SlapperStash(pmo.GiveInventoryType("RSQ_SlapperStash"));
		return s;
	}

	static void Strip(PlayerPawn pmo)
	{
		let p = pmo.player;
		bool tookReady = false;
		Array<Inventory> gone;
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			if (!w || !IsGun(w.GetClass(), pmo)) continue;
			gone.Push(w);
		}
		if (gone.Size() == 0) return;
		let stash = StashOf(pmo);
		for (int i = 0; i < gone.Size(); i++)
		{
			let w = Weapon(gone[i]);
			if (!w) continue;
			String n = w.GetClassName();
			if (stash && stash.guns.Find(n) == stash.guns.Size()) stash.guns.Push(n);
			if (p.ReadyWeapon == w) { p.ReadyWeapon = null; tookReady = true; if (stash) stash.mainGun = n; }
			if (p.OffhandWeapon == w) { p.OffhandWeapon = null; if (stash) stash.offGun = n; }
			if (p.PendingWeapon == w) p.PendingWeapon = WP_NOCHANGE;
			w.Destroy();
		}
		if (tookReady)
		{
			Weapon g = Weapon(pmo.FindInventory("RSQ_Glove"));
			// no gloves: whatever melee the game left you
			for (let it = pmo.Inv; it && !g; it = it.Inv)
			{
				let w = Weapon(it);
				if (w && !w.bOffhandWeapon && RSQML.IsSlapperClass(w.GetClass(), pmo)) g = w;
			}
			if (g) { p.PendingWeapon = g; pmo.BringUpWeapon(); }
		}
	}

	// THE GUNS COME BACK, with the ammo you have now: the gun's own pickup ammo is taken back off.
	void Restore(int pn, PlayerPawn pmo)
	{
		equipStage[pn] = 0;
		let stash = RSQ_SlapperStash(pmo.FindInventory("RSQ_SlapperStash"));
		if (!stash || (stash.guns.Size() == 0 && stash.offGun == "")) return;
		Array<Inventory> ammo; Array<int> had;
		for (let it = pmo.Inv; it; it = it.Inv) if (Ammo(it)) { ammo.Push(it); had.Push(it.Amount); }
		for (int i = 0; i < stash.guns.Size(); i++)
		{
			Class<Weapon> wc = stash.guns[i];
			if (wc && !pmo.FindInventory(wc)) pmo.GiveInventory(wc, 1);
		}
		// what the give added, taken back; ammo the player did not have before goes again
		for (int i = 0; i < ammo.Size(); i++) if (ammo[i]) ammo[i].Amount = had[i];
		for (let it = pmo.Inv; it; it = it.Inv) if (Ammo(it) && ammo.Find(it) == ammo.Size()) it.Amount = 0;
		Class<Weapon> mc = stash.mainGun;
		let mw = mc ? Weapon(pmo.FindInventory(mc)) : null;
		if (!mw)
			for (int i = 0; i < stash.guns.Size() && !mw; i++)
			{
				Class<Weapon> wc = stash.guns[i];
				let w = wc ? Weapon(pmo.FindInventory(wc)) : null;
				if (w && !w.bOffhandWeapon) mw = w;
			}
		restoreOff[pn] = stash.offGun;
		stash.guns.Clear(); stash.mainGun = ""; stash.offGun = "";
		if (mw) pmo.player.PendingWeapon = mw;
		restoreStage[pn] = 1; restoreTic[pn] = level.maptime;
	}

	// and the off-hand gun (BD22Q's off-hand copy of it) back into the off hand once the main is up
	void RestoreTick(int pn, PlayerPawn pmo)
	{
		if (restoreStage[pn] == 0) return;
		let p = pmo.player;
		if (level.maptime - restoreTic[pn] > 105) { restoreStage[pn] = 0; return; }
		if (p.PendingWeapon != WP_NOCHANGE && p.PendingWeapon != null) return;
		restoreStage[pn] = 0;
		Class<Weapon> oc = restoreOff[pn];
		let ow = oc ? Weapon(pmo.FindInventory(oc)) : null;
		if (ow && p.OffhandWeapon != ow) p.PendingWeapon = ow;
	}
}
