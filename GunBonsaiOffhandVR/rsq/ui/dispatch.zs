// THE DISPATCHER (10-27): how the skins get Gun Bonsai's screens.
//
//  In play   RSQUI_Handler (below) draws the skin round Gun Bonsai's own XP gauges, which draw
//            themselves: the shadowed EventHandler.zsc no longer skips any of Gun Bonsai's HUD
//            (d64248c removed that skip).
//  Menus     Gun Bonsai opens its three screens by NAME -- Menu.SetMenu("GunBonsaiStatusDisplay")
//            in ShowInfo, AwaitChoice("GunBonsaiWeaponLevelUpMenu" / "...PlayerLevelUpMenu") in its
//            upgrade givers. This patch's MENUDEF redefines those three names to point at the
//            routers in router.zs, which open the Mockup's menu instead (or behave exactly as Gun
//            Bonsai's own with GBOVR Menus and HUD Off, rsq_ui_skin 0). No further Gun Bonsai file is shadowed for it:
//            the choice still goes back through bonsai-choose-level-up-option, Choose(index).
//  Hand      The status screen browses both guns. Gun Bonsai's toggle/tune netevents act on
//            PerPlayerStats.menuHand, so the skin sends rsqui-menu-hand (RSQUI_Handler) first.
//
// OTHER MODS' HUDS. While a skin draws:
//  * RS Score draws its own line, untouched (the skin draws no score line since 10-27). An older build
//    set RS Score's rs_score_hide while a skin drew; that is only put back now, from rsq_ui_saved_scorehide.
//  * with rsq_ui_bottom on, the base game's fullscreen HUD would sit under our bottom row. Brutal
//    Doom's is chosen by its user cvar bd_sbartype; it is set to 5 (a type with no status bar) the same way
//    (saved in rsq_ui_saved_sbartype). Any other base HUD is left alone and drawn over.
//  Removing the patch while a skin is on leaves those two as they were set: put them back by hand
//  (rs_score_hide 0, bd_sbartype 1) or turn GBOVR Menus and HUD Off once before removing it.
class RSQUI_Dispatch ui
{
	RSQUI_Skin skin;
	int skinIdx;
	bool made;

	static int SkinIndex() { return RSQUI_Skin.On() ? 1 : 0; }

	static bool BottomOn()
	{
		return RSQUI_Skin.On() && rsq_ui_bottom;
	}

	RSQUI_Skin Current()
	{
		int k = SkinIndex();
		if (!made || k != skinIdx)
		{
			skin = RSQUI_Skin.Current();
			skinIdx = k;
			made = true;
		}
		return skin;
	}

	// From RenderOverlay. canDraw = the HUD is not hidden (screenblocks, automap, a menu open).
	bool Draw(RenderEvent e, bool canDraw)
	{
		let sk = Current();
		if (houseTick-- <= 0) { houseTick = 17; Housekeep(sk != null); }
		if (!sk) return false;
		if (!canDraw) return true;
		return sk.DrawHud(e);
	}

	// ---- other mods' HUDs ----
	int scoreKnown;   // 0 unknown, 1 RS Score loaded, 2 not
	int houseTick;
	void Housekeep(bool active)
	{
		if (!scoreKnown) scoreKnown = RSQUI_Data.ScoreServiceLoaded() ? 1 : 2;
		// RS Score draws its own line, untouched: only put back a hide an older build set.
		Manage("rs_score_hide", "rsq_ui_saved_scorehide", false, 1);
		// 5: a HUD type Brutal Doom has a token for (sbartype5, no "Unknown item" line) but no status bar
		// branch, so its HUD draws nothing while ours draws (0 printed "GiveInventory: Unknown item type
		// sbartype0" at every map start: independent review). Put back when the screens are switched off.
		Manage("bd_sbartype", "rsq_ui_saved_sbartype", active && BottomOn(), 5);
	}

	static void Manage(Name userVar, Name saveVar, bool want, int hideVal)
	{
		// the local cvar (FindCVar): what the console shows, what is archived, and what reaches
		// userinfo. Setting the userinfo copy (GetCVar with a player) did not stick on the rig.
		let uc = RSQGB_CvKeep.Find(userVar);
		let sv = RSQGB_CvKeep.Find(saveVar);
		if (!uc || !sv) return;
		if (want)
		{
			if (sv.GetInt() == -1) sv.SetInt(uc.GetInt());
			if (uc.GetInt() != hideVal) uc.SetInt(hideVal);
		}
		else if (sv.GetInt() != -1)
		{
			uc.SetInt(sv.GetInt());
			sv.SetInt(-1);
		}
	}

	// The menu a skin wants in place of Gun Bonsai's (0 status, 1 weapon level-up, 2 player level-up).
	static Name MenuFor(int which)
	{
		let sk = RSQUI_Skin.Current();
		if (!sk) return 'None';
		if (which == 0) return sk.StatusMenu();
		if (which == 1) return sk.WeaponLevelUpMenu();
		return sk.PlayerLevelUpMenu();
	}
}

// The skins' own event handler (MAPINFO): the HUD, the status screen's hand, and the settings version.
class RSQUI_Handler : StaticEventHandler
{
	ui RSQUI_Dispatch disp;

	override void OnRegister() { Migrate(); }

	// Saved settings outlive a removed choice, so a saved look is moved once (rsq_ui_cfgver), as RSQ Tactical Rig does.
	// settings version 1 (owner 11-05, "the only hud we want is the Mockup"): Screen Skin's four looks become GBOVR
	// Menus and HUD On / Off, and every saved look (Gun Bonsai 0, Mockup 1, Hex Rail 2, Terminal 3) becomes On.
	static void Migrate()
	{
		let ver = RSQGB_CvKeep.Find("rsq_ui_cfgver");
		if (!ver || ver.GetInt() >= 1) return;
		let sk = RSQGB_CvKeep.Find("rsq_ui_skin");
		if (sk) sk.SetInt(1);
		ver.SetInt(1);
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (!disp) disp = new("RSQUI_Dispatch");
		bool canDraw = gamestate == GS_LEVEL && playeringame[consoleplayer] && players[consoleplayer].mo
			&& screenblocks <= 11 && !automapactive
			&& menuactive == Menu.Off;   // owner 11-11: no HUD over a menu (any menu)
		disp.Draw(e, canDraw);
	}

	// "rsqui-friend" (friend_menu.zs): args what, the record's place in the player's list, the upgrade's place in its bag.
	// what: 0 switch the upgrade off or on, 1 tune it down, 2 up, 3 pick the gun's waiting level, 4 respec the gun
	void FriendAsks(int pn, int what, int rec, int up)
	{
		let mo = players[pn].mo;
		let st = mo ? TFLV_PerPlayerStats.GetStatsFor(mo) : null;
		if (!st || rec < 0 || rec >= st.weapons.Size()) return;
		let w = st.weapons[rec];
		if (!w || !w.rsqFriend) return;
		if (what == 3) { w.StartLevelUp(); return; }
		if (what == 4) { RSQGB_Growth.RespecFriend(mo, st, w); return; }
		if (!w.upgrades || up < 0 || up >= w.upgrades.upgrades.Size()) return;
		if (what == 0) w.ToggleUpgrade(up);
		else w.TuneUpgrade(up, what == 1 ? -1 : 1);
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.name == "rsqui-friend") { FriendAsks(e.player, e.args[0], e.args[1], e.args[2]); return; }
		if (e.name != "rsqui-menu-hand") return;
		let mo = players[e.player].mo;
		let st = mo ? TFLV_PerPlayerStats.GetStatsFor(mo) : null;
		if (st) st.menuHand = e.args[0] == 1 ? 1 : 0;
	}
}
