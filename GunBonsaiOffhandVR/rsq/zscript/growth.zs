// RESPEC and STARTING PLAYER LEVELS (owner 2026-12-19 00:44: "go on 2 - 4"; design/GBOVR_GAMEPLAY.md 4.2, 4.3).
//
// RESPEC, from GBOVR's menu (each a SafeCommand: the engine asks Yes / No first):
//   netevent rsqgb-respec 0|1   the gun in the main (0) or off (1) hand. Its upgrades are switched off and removed, and
//                               every level it had comes back as XP, so the levels wait to be chosen again (the info key,
//                               as for any level). Each chosen gun level pays 1 player XP, and those levels paid it once:
//                               PerPlayerStats.playerXPOwed takes that much back from the next player XP, so a respec
//                               never makes a player level. LegenDoom effects already given are not given again
//                               (WeaponInfo.rsqLDFloor).
//   netevent rsqgb-respec-player  every player upgrade off and removed; the player levels come back to choose again.
// On an arcade route (RSQ Arcade Systems, asked by name) all three are refused: rsq_gb_route_respec, on (reroll.zs Refused).
// A level-up screen open when it runs is put off first (the level waits, free: DeferLevelUp's rule).
//
// STARTING PLAYER LEVELS (rsq_gb_start_levels, 0-10): on the first map of a game, a player with no levels and no XP
// gets that many player levels waiting, chosen one at a time as any other. Once a game (rsqStartGiven, saved).
class RSQGB_Growth : EventHandler
{
	static int CI(Name n, int d) { let c = RSQGB_CvKeep.Find(n); return c ? c.GetInt() : d; }

	// EXPANDED GUN BONSAI (owner 2026-12-19 02:55: "i do not want my mods' behavior changed unless the player chooses to opt
	// into this expanded GB system"): one row, rsq_gb_expanded1, OFF by default. Off: no player XP without a gun, no
	// Overcharge, none of the series' player upgrades is offered or acts, RSQ Miniboss gives no player levels and no helmet,
	// and every other RSQ mod reads 0 for its card ("perk") -- each behaves as it does without Gun Bonsai VR.
	static clearscope bool Expanded() {  return rsq_gb_expanded1 != 0; }
	// A MONSTER RAISED FROM THE DEAD PAYS A QUARTER OF ITS XP (owner 2026-12-19 06:38, design/ECONOMY.md 6.9): XP is damage
	// dealt, so an Arch-vile's raise or an Abyss monster's second life paid a body's XP again in full. A raised body is
	// marked here (RSQGB_Risen) and PerPlayerStats GetXPForDamage reads the mark by name: x Risen Monster XP
	// (rsq_gb_risen_xp, 25%). Kill bits are untouched (the owner: Brutal Doom's hard difficulties need them).
	override void WorldThingRevived(WorldEvent e)
	{
		if (e.Thing && e.Thing.bIsMonster && !e.Thing.player && !e.Thing.FindInventory("RSQGB_Risen")) e.Thing.GiveInventory("RSQGB_Risen", 1);
	}
	// Overcharge follows the switch: turned off (or on) mid-game, every bag of every player is worked out again
	int lastExpanded;
	override void WorldTick()
	{
		// the hello to RSQ Visual Rewards: this pack TELLS its stun mark (core.zs RSQ_Dazed.TellStun), so its marker
		// service need not be asked for every bar
		if (level.maptime % 35 == 9)
		{
			let vit = ServiceIterator.Find("RSQVR_Service");
			Service vs;
			while (vs = vit.Next()) if (vs.GetClassName() == 'RSQVR_Service') vs.GetInt("told.mark", "RSQTHP_MarkerGBVR", 0, 0, null);
		}
		if (level.maptime % 17) return;
		int now = Expanded() ? 1 : 2;
		if (now == lastExpanded) return;
		bool first = lastExpanded == 0;
		lastExpanded = now;
		if (first && now == 2) return;   // off from the start: nothing was ever overcharged
		for (int i = 0; i < MAXPLAYERS; ++i)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let st = TFLV_PerPlayerStats.GetStatsFor(players[i].mo);
			if (!st) continue;
			if (st.upgrades) st.upgrades.RsqOvercharge(st, null);
			for (int w = 0; w < st.weapons.Size(); ++w)
				if (st.weapons[w] && st.weapons[w].upgrades) st.weapons[w].upgrades.RsqOvercharge(st, st.weapons[w]);
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame) return;
		for (int i = 0; i < MAXPLAYERS; ++i)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let st = TFLV_PerPlayerStats.GetStatsFor(players[i].mo);
			if (!st || st.rsqStartGiven) continue;
			st.rsqStartGiven = true;
			int n = clamp(rsq_gb_start_levels, 0, 10);
			if (n <= 0 || st.level > 0 || st.XP > 0) continue;
			st.XP += n * TFLV_WeaponInfo.RSQ_PlayerLevels();
			st.Fanfare();
			players[i].mo.A_Print(String.Format("%d PLAYER LEVEL%s TO CHOOSE: the info key", n, n == 1 ? "" : "S"));
		}
	}

	// GUN LEVELS GIVEN OUTRIGHT (2026-12-19, design/ECONOMY.md 5, 8 and 10; owner 05:05 "Gun levels", then 05:50 "BigBoss,
	// level both guns 1x each and the player 2x once, no change to minibosses"). RSQ Miniboss asks:
	//   "gun.levels.add"    a Boss win: n levels (1) on the gun that earned the most XP on this map (Map Clear's rule,
	//                       PerPlayerStats MapMVP: early, the Boss fight is most of a map's XP), else the main hand's
	//   "gun.levels.hands"  a Big Boss win: n levels (1) on EACH hand's gun (its 2 player levels are "player.levels.add")
	// A Boss win gave a player level before; with that and the Big Boss's two, a map paid about 2.3 player levels against
	// 1.25 kiosk purchases. A gun level is a third of a player level: a map is now about 1.8.
	// n more levels on one gun: the XP from where it stands through them (past any levels already waiting)
	static void LevelUp(TFLV_WeaponInfo info, int n)
	{
		double xp = info.XP, m = info.maxXP;
		uint lvl = info.level;
		for (int guard = 0; xp >= m && guard < 100; ++guard) { xp -= m; ++lvl; m = info.GetXPForLevel(lvl + 1); }
		double need = max(1.0, m - xp);
		for (int k = 1; k < n; ++k) need += info.GetXPForLevel(lvl + 1 + k);
		info.AddXP(need);
	}
	static void Told(PlayerPawn pawn, TFLV_WeaponInfo info, int n, String why)
	{
		String gun = info.wpn ? info.wpn.GetTag() : "";
		String msg = String.Format("+%d LEVEL%s%s", n, n == 1 ? "" : "S", gun != "" ? ": " .. gun : "");
		if (!RSQGB_MapClear.Toast(pawn, msg)) pawn.A_Print(msg);
		if ((rsqgb_menusound_debug ? 1 : 0) || CI("bonsai_debug", 0)) Console.Printf("RSQGB: %d gun level%s given (%s) to player %d's %s", n, n == 1 ? "" : "s", why, pawn.PlayerNumber(), gun);
	}
	static int GiveGunLevels(PlayerPawn pawn, int n, String why)
	{
		if (!pawn || !pawn.player || n <= 0 || !Expanded()) return 0;   // Expanded Gun Bonsai only
		let st = TFLV_PerPlayerStats.GetStatsFor(pawn);
		if (!st) return 0;
		let info = st.MapMVP();
		if (!info) info = st.GetInfoForHand(0);
		if (!info || info.IsIgnored()) return 0;
		n = min(n, 5);
		LevelUp(info, n);
		Told(pawn, info, n, why);
		return n;
	}
	// each hand's gun (the off hand's only when it holds one, and not the same record twice). Returns the guns leveled
	static int GiveHandLevels(PlayerPawn pawn, int n, String why)
	{
		if (!pawn || !pawn.player || n <= 0 || !Expanded()) return 0;   // Expanded Gun Bonsai only
		let st = TFLV_PerPlayerStats.GetStatsFor(pawn);
		if (!st) return 0;
		n = min(n, 5);
		int guns = 0;
		TFLV_WeaponInfo first = null;
		for (int h = 0; h < 2; ++h)
		{
			let info = st.GetInfoForHand(h);
			if (!info || info == first || info.IsIgnored()) continue;
			if (!first) first = info;
			LevelUp(info, n);
			Told(pawn, info, n, why);
			++guns;
		}
		return guns;
	}

	// player levels given outright (RSQGB_Service "player.levels.add": Miniboss's Boss win, Big Boss win, kiosk helmet). Each
	// is rsq_gb_player_levels player XP straight onto the record, as Starting Player Levels gives them: past a respec's debt.
	static int GiveLevels(PlayerPawn pawn, int n, String why)
	{
		if (!pawn || !pawn.player || n <= 0 || !Expanded()) return 0;   // Expanded Gun Bonsai only
		let st = TFLV_PerPlayerStats.GetStatsFor(pawn);
		if (!st) return 0;
		n = min(n, 10);
		st.XP += n * TFLV_WeaponInfo.RSQ_PlayerLevels();
		st.Fanfare();
		if ((rsqgb_menusound_debug ? 1 : 0) || CI("bonsai_debug", 0)) Console.Printf("RSQGB: %d player level%s given (%s) to player %d", n, n == 1 ? "" : "s", why, pawn.PlayerNumber());
		return n;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || !playeringame[e.Player] || !players[e.Player].mo) return;
		let pawn = players[e.Player].mo;
		if (e.Name ~== "rsqgb-respec") RespecGun(pawn, clamp(e.Args[0], 0, 1));
		else if (e.Name ~== "rsqgb-respec-player") RespecPlayer(pawn);
	}

	// a level-up screen in progress is put off, free (EventHandler DeferLevelUp's rule): its giver would otherwise land
	// a choice on a bag that is gone
	static void PutOffLevelUp(TFLV_PerPlayerStats st)
	{
		let giver = st.currentEffectGiver;
		st.currentEffectGiver = null;
		if (giver) giver.Destroy();
	}

	static void RespecGun(PlayerPawn pawn, int hand)
	{
		if (RSQGB_Reroll.Refused(pawn)) return;
		let st = TFLV_PerPlayerStats.GetStatsFor(pawn);
		if (!st) return;
		let info = st.GetInfoForHand(hand);
		if (!info || info.IsIgnored())
		{
			pawn.A_Print(hand ? "RESPEC: no gun in the off hand" : "RESPEC: no gun in the main hand");
			return;
		}
		uint n = info.level;
		String gun = info.wpn ? info.wpn.GetTag() : "";
		if (n == 0 && info.upgrades.upgrades.Size() == 0)
		{
			pawn.A_Print(String.Format("RESPEC: %s has nothing to respec", gun));
			return;
		}
		PutOffLevelUp(st);
		info.upgrades.OnDeactivate(st, info);
		info.upgrades = new("TFLV_Upgrade_UpgradeBag");
		double refund = 0;
		for (uint l = 1; l <= n; ++l) refund += info.GetXPForLevel(l);
		info.rsqLDFloor = max(info.rsqLDFloor, n);
		info.level = 0;
		info.rsqOffer = "";                             // (its level is among those given back)
		info.XP += refund;
		info.maxXP = info.GetXPForLevel(1);
		st.playerXPOwed += n;
		if (info.XP >= info.maxXP) info.Fanfare();
		pawn.A_Print(String.Format("RESPEC: %s, %d level%s to choose again", gun, n, n == 1 ? "" : "s"));
	}

	// A FRIEND'S GUN (2026-12-25, the owner's yes): from his own status screen (rsq/ui/friend_menu.zs). As above, but no player XP is owed unless
	// that gun's levels paid some
	static bool RespecFriend(PlayerPawn pawn, TFLV_PerPlayerStats st, TFLV_WeaponInfo info)
	{
		if (!info || !info.rsqFriend || info.IsIgnored() || RSQGB_Reroll.Refused(pawn)) return false;
		uint n = info.level;
		if (n == 0 && info.upgrades.upgrades.Size() == 0) return false;
		PutOffLevelUp(st);
		info.upgrades.OnDeactivate(st, info);
		info.upgrades = new("TFLV_Upgrade_UpgradeBag");
		double refund = 0;
		for (uint l = 1; l <= n; ++l) refund += info.GetXPForLevel(l);
		info.rsqLDFloor = max(info.rsqLDFloor, n);
		info.level = 0;
		info.rsqOffer = "";
		info.XP += refund;
		info.maxXP = info.GetXPForLevel(1);
		if (info.rsqFriendPays) st.playerXPOwed += n;
		pawn.A_Print(String.Format("RESPEC: %s, %d level%s to choose again", info.RsqTag(), n, n == 1 ? "" : "s"));
		return true;
	}

	static void RespecPlayer(PlayerPawn pawn)
	{
		if (RSQGB_Reroll.Refused(pawn)) return;
		let st = TFLV_PerPlayerStats.GetStatsFor(pawn);
		if (!st) return;
		uint n = st.level;
		if (n == 0 && st.upgrades.upgrades.Size() == 0)
		{
			pawn.A_Print("RESPEC: no player upgrades to respec");
			return;
		}
		PutOffLevelUp(st);
		st.upgrades.OnDeactivate(st, null);
		st.upgrades = new("TFLV_Upgrade_UpgradeBag");
		st.level = 0;
		st.XP += n * TFLV_WeaponInfo.RSQ_PlayerLevels();
		if (n) st.Fanfare();
		pawn.A_Print(String.Format("RESPEC: player, %d level%s to choose again", n, n == 1 ? "" : "s"));
	}
}

// MAX HEALTH (owner 2026-12-19: "max health is good"; design 4.4). A player upgrade: +10 max health a level, 5 levels.
// Given as the pawn's stamina, which the engine adds to max health: Brutal Doom 22's Medikit2 / Stimpack2 / HealthPlus
// are plain Health items with no MaxAmount, so they heal to the new max with no patch. (BD's "stamina" for sprinting is
// its UsedStamina item, a different thing; BD22 VR Reloaded 3.0.6.1 never writes the pawn's stamina.) The soul sphere's
// own 200 cap is left alone.
// the mark of a monster that was raised from the dead (RSQGB_Growth.WorldThingRevived)
class RSQGB_Risen : Inventory
{
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET; }
}

class RSQGB_Upgrade_MaxHealth : TFLV_Upgrade_BaseUpgrade
{
	const PER_LEVEL = 10;
	const MAX_LEVELS = 5;
	int applied;          // the stamina this upgrade has put on `onPawn`
	PlayerPawn onPawn;    // the pawn it is on (a new pawn after a co-op respawn starts from 0)

	override bool IsSuitableForPlayer(TFLV_PerPlayerStats stats) { return max_level < MAX_LEVELS; }

	void Apply(Actor who, int want)
	{
		let pp = PlayerPawn(who);
		if (!pp) return;
		if (pp != onPawn) { onPawn = pp; applied = 0; }
		pp.stamina += want - applied;
		applied = want;
	}

	override void OnActivate(TFLV_PerPlayerStats stats, TFLV_WeaponInfo info) { if (stats) Apply(stats.owner, level * PER_LEVEL); }
	override void OnDeactivate(TFLV_PerPlayerStats stats, TFLV_WeaponInfo info) { if (stats) Apply(stats.owner, 0); }
	// keeps up with a level gained or tuned on the STATUS screen, and a new pawn
	override void Tick(Actor owner)
	{
		int want = level * PER_LEVEL;
		if (owner != onPawn || applied != want) Apply(owner, want);
	}

	override void GetTooltipFields(Dictionary fields, uint level)
	{
		fields.insert("bonus", "+" .. (level * PER_LEVEL));
	}
}
