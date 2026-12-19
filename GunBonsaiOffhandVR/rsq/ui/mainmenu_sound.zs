// The Doom main menu's "select something" (owner 2026-12-18 16:35, 16:40, 18:27): heard on the way into a game and
// nowhere else -- the main menu, Brutal Doom's game mode select (PlayerclassMenu), the episode select, the difficulty
// select (SkillMenu) and the difficulty's "are you sure?" message (Brutal Doom's mustconfirm on Normal and up).
//
// SNDINFO cannot do that: menu/choose is one name for every menu's Enter. So the engine's sound is left alone and this
// watches the menu stack instead:
//   - a menu opens over one of those menus: something on it was chosen (New Game, Options, Load, Quit, a game mode,
//     an episode, a difficulty that asks to confirm);
//   - the menus close from the difficulty select or its message: a difficulty was chosen, or the message answered Yes,
//     and the game starts. Back (Escape, No) never closes to nothing from there, it returns one menu.
// rsqgb/menu/main (insertcoin) plays on the menu's own channel, over the stock beep. No (or Escape) to the "are you
// sure?" plays rsqgb/menu/denied (owner 19:05).
//
// A StaticEventHandler so it is alive on the title screen too, before any map.
class RSQGB_MenuSounds : StaticEventHandler
{
	ui Menu lastMenu;
	ui bool hadMenu;       // a menu was open last tic
	ui bool lastWasPath;   // lastMenu is one of the menus on the way into a game
	ui bool lastWasStart;  // lastMenu is the difficulty select or a message over it
	ui bool lastWasAsk;    // lastMenu is the difficulty's "are you sure?" message

	// A list menu's or an option menu's name. The difficulty select is an OPTION menu in the owner's order (owner 12-19
	// 01:21, "one more yes or no choice before game start, that we missed": QuestZDoom builds SkillMenu as an option
	// menu when there are many skills -- Brutal_Difficulties has 7 -- and only list menus were read, so the difficulty,
	// its "are you sure?" and the start were all silent. Rig: the menu walk TestRig/gbovr/menuwalk.)
	static ui Name MenuName(Menu m)
	{
		let lm = ListMenu(m);
		if (lm && lm.mDesc) return lm.mDesc.mMenuName;
		let om = OptionMenu(m);
		if (om && om.mDesc) return om.mDesc.mMenuName;
		return 'None';
	}

	static ui bool IsPath(Menu m)
	{
		Name n = MenuName(m);
		return n == 'MainMenu' || n == 'MainMenuTextOnly' || n == 'PlayerclassMenu'
			|| n == 'EpisodeMenu' || n == 'SkillMenu';
	}

	// the difficulty's "are you sure?" message (Brutal Doom's mustconfirm)
	static ui bool IsAsk(Menu m)
	{
		return m && m is "MessageBoxMenu" && m.mParentMenu && MenuName(m.mParentMenu) == 'SkillMenu';
	}

	// Quit Game's "are you sure?": the one message box the main menu opens (Load, Save, Options and the rest are menus)
	static ui bool IsQuitAsk(Menu m)
	{
		if (!m || !(m is "MessageBoxMenu") || !m.mParentMenu) return false;
		Name n = MenuName(m.mParentMenu);
		return n == 'MainMenu' || n == 'MainMenuTextOnly';
	}

	// the difficulty select, or the "are you sure?" message opened over it
	static ui bool IsStart(Menu m)
	{
		if (!m) return false;
		return MenuName(m) == 'SkillMenu' || IsAsk(m);
	}

	ui void PlayPick(Sound snd = "rsqgb/menu/main")
	{
		let dbg = CVar.FindCVar("rsqgb_menusound_debug");
		if (dbg && dbg.GetBool()) Console.Printf("RSQGB menu sound: %s", snd);
		float vol = 1.0;
		let cv = CVar.FindCVar("snd_menuvolume");
		if (cv) vol = cv.GetFloat();
		S_StartSound(snd, CHAN_VOICE, CHANF_UI, vol, ATTN_NONE);
	}

	override void UiTick()
	{
		let m = Menu.GetCurrentMenu();
		// A closed menu is destroyed, and a pointer to it reads null: so "the menus closed" is told by hadMenu, not by
		// comparing m with lastMenu (both would be null).
		if (!m)
		{
			if (hadMenu && lastWasStart) PlayPick();
			hadMenu = false;
			lastMenu = null;
			lastWasPath = false;
			lastWasStart = false;
			lastWasAsk = false;
			return;
		}
		if (hadMenu && m == lastMenu) return;
		// Quit Game picked: the "are you sure?" box opened over the main menu plays the quit sound (the pack's denied, whole;
		// owner 2026-12-19 02:14), not insertcoin. Yes plays it again as the game closes (SNDINFO: menu/quit1, menu/quit2).
		if (hadMenu && lastMenu && lastWasPath && m.mParentMenu == lastMenu && IsQuitAsk(m)) PlayPick("rsqgb/menu/quit");
		else if (hadMenu && lastMenu && lastWasPath && m.mParentMenu == lastMenu) PlayPick();
		// No (or Escape) to the "are you sure?": back on the difficulty select (owner 19:05: denied)
		else if (hadMenu && lastWasAsk && MenuName(m) == 'SkillMenu') PlayPick("rsqgb/menu/denied");
		hadMenu = true;
		lastMenu = m;
		lastWasPath = IsPath(m);
		lastWasStart = IsStart(m);
		lastWasAsk = IsAsk(m);
	}
}
