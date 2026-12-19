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
// A level-up screen open when it runs is put off first (the level waits, free: DeferLevelUp's rule).
//
// STARTING PLAYER LEVELS (rsq_gb_start_levels, 0-10): on the first map of a game, a player with no levels and no XP
// gets that many player levels waiting, chosen one at a time as any other. Once a game (rsqStartGiven, saved).
class RSQGB_Growth : EventHandler
{
	static int CI(String n, int d) { let c = CVar.FindCVar(n); return c ? c.GetInt() : d; }

	// EXPANDED GUN BONSAI (owner 2026-12-19 02:55: "i do not want my mods' behavior changed unless the player chooses to opt
	// into this expanded GB system"): one row, rsq_gb_expanded, OFF by default. Off: no player XP without a gun, no
	// Overcharge, none of the series' player upgrades is offered or acts, RSQ Miniboss gives no player levels and no helmet,
	// and every other RSQ mod reads 0 for its card ("perk") -- each behaves as it does without Gun Bonsai VR.
	static clearscope bool Expanded() { let c = CVar.FindCVar("rsq_gb_expanded"); return c && c.GetInt() != 0; }
	// Overcharge follows the switch: turned off (or on) mid-game, every bag of every player is worked out again
	int lastExpanded;
	override void WorldTick()
	{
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
			int n = clamp(CI("rsq_gb_start_levels", 0), 0, 10);
			if (n <= 0 || st.level > 0 || st.XP > 0) continue;
			st.XP += n * TFLV_WeaponInfo.RSQ_PlayerLevels();
			st.Fanfare();
			players[i].mo.A_Print(String.Format("%d PLAYER LEVEL%s TO CHOOSE: the info key", n, n == 1 ? "" : "S"));
		}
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
		if (CI("rsqgb_menusound_debug", 0) || CI("bonsai_debug", 0)) Console.Printf("RSQGB: %d player level%s given (%s) to player %d", n, n == 1 ? "" : "s", why, pawn.PlayerNumber());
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
		info.XP += refund;
		info.maxXP = info.GetXPForLevel(1);
		st.playerXPOwed += n;
		if (info.XP >= info.maxXP) info.Fanfare();
		pawn.A_Print(String.Format("RESPEC: %s, %d level%s to choose again", gun, n, n == 1 ? "" : "s"));
	}

	static void RespecPlayer(PlayerPawn pawn)
	{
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
