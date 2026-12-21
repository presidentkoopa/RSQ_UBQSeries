// MAP CLEAR BONUS (owner 2026-12-18 19:31: "map clear bonuses are a cool idea"; 20:34: "double kill fix and map clear
// bonus, let's get this working with bd22"). design/GBOVR_GAMEPLAY.md 4.1.
//
// Clear a map -- its kills, secrets and items each at their row's percentage (0: that goal is not asked) -- and the gun
// that carried it gets a free level: the gun that earned the most XP on this map (PerPlayerStats MapMVP), else the gun
// in the main hand. The level is paid as XP up to that gun's next level, through Gun Bonsai's own AddXP, so its
// "level up ready" and the level-up screen run as for any level. Once a map, never again on a revisit (clearedMaps,
// kept with the player's stats through saves).
//
// With Brutal Doom 22: its kill total counts only the real monsters (its head hitboxes and dying bodies are -COUNTKILL),
// so the percentage is the map's own. Items default to off: monsters' drops and mods' spawns add countable items
// mid-map, so 100% items is often out of reach. A goal whose total is 0 on this map is skipped; a map with no goal left
// to meet pays nothing (an empty map is no clear).
//
// It speaks through RSQ Visual Rewards' toast when that is loaded (a gold chip, low in the view), else a plain line,
// and plays the owner's "win" (rsqgb/menu/choose).
class RSQGB_MapClear : EventHandler
{
	bool done;          // this map's bonus is paid (saved with the map)

	static int CI(String n, int d) { let c = CVar.FindCVar(n); return c ? c.GetInt() : d; }

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame) return;
		done = false;
		for (int i = 0; i < MAXPLAYERS; ++i)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let st = TFLV_PerPlayerStats.GetStatsFor(players[i].mo);
			if (st) st.MapStart();
		}
	}

	// one goal: -1 not asked (row 0, or nothing to count on this map), 1 met, 0 not yet
	static int Goal(int pct, int got, int total)
	{
		if (pct <= 0 || total <= 0) return -1;
		return got * 100 >= pct * total ? 1 : 0;
	}

	override void WorldTick()
	{
		if (done || level.maptime < 35 * 3 || level.maptime % 35) return;
		if (!CI("rsq_gb_mapclear", 1)) return;
		int goals[3];
		goals[0] = Goal(CI("rsq_gb_mc_kills", 90), level.killed_monsters, level.total_monsters);
		// Expanded Gun Bonsai (2026-12-19, design/ECONOMY.md 6.2): the secrets goal is not asked. At 100% it made the one
		// level a map guarantees rare; with Expanded on a cleared map is its kills (and items, if that row is set).
		goals[1] = Goal(RSQGB_Growth.Expanded() ? 0 : CI("rsq_gb_mc_secrets", 100), level.found_secrets, level.total_secrets);
		goals[2] = Goal(CI("rsq_gb_mc_items", 0), level.found_items, level.total_items);
		int asked = 0;
		for (int g = 0; g < 3; ++g)
		{
			if (goals[g] < 0) continue;
			if (goals[g] == 0) return;
			++asked;
		}
		if (!asked) return;
		done = true;
		for (int i = 0; i < MAXPLAYERS; ++i)
			if (playeringame[i] && players[i].mo) Pay(players[i].mo);
	}

	// XP from where this gun stands up to its next level (past any levels already waiting)
	static double XPToNextLevel(TFLV_WeaponInfo info)
	{
		double xp = info.XP;
		double m = info.maxXP;
		uint lvl = info.level;
		for (int guard = 0; xp >= m && guard < 100; ++guard)
		{
			xp -= m;
			++lvl;
			m = info.GetXPForLevel(lvl + 1);
		}
		return max(1.0, m - xp);
	}

	void Pay(PlayerPawn pawn)
	{
		let st = TFLV_PerPlayerStats.GetStatsFor(pawn);
		if (!st) return;
		String mapName = level.MapName.MakeLower();
		if (st.clearedMaps.Find(mapName) != st.clearedMaps.Size()) return;   // cleared before: no second bonus
		st.clearedMaps.Push(mapName);
		let info = st.MapMVP();
		if (!info) info = st.GetInfoForHand(0);
		if (!info || info.IsIgnored()) return;
		info.AddXP(XPToNextLevel(info));
		String gun = info.wpn ? info.wpn.GetTag() : "";
		pawn.A_StartSound("rsqgb/menu/choose", CHAN_AUTO, CHANF_UI | CHANF_LOCAL | CHANF_OVERLAP);
		String msg = gun != "" ? String.Format("STAGE CLEAR! +1 LEVEL: %s", gun) : "STAGE CLEAR! +1 LEVEL";
		if (!Toast(pawn, msg)) pawn.A_Print(msg);
	}

	// RSQ Visual Rewards' toast, asked by name (nothing without it): 1 shown
	static int Toast(Actor pawn, String msg)
	{
		let it = ServiceIterator.Find("RSQVR_Service");
		Service s;
		while (s = it.Next())
			if (s.GetClassName() == 'RSQVR_Service') return s.GetInt("toast", "up|" .. msg, 0, 0, pawn);
		return 0;
	}
}
