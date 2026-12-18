// The Doom main menu's "select something" (owner 2026-12-18 16:35, 16:40): heard on the main menu and nowhere else.
//
// SNDINFO cannot do that: menu/choose is one name for every menu's Enter. So the engine's sound is left alone and this
// watches the menu stack instead. When a menu opens over the main menu (New Game, Options, Load, Save, Quit, Read This),
// something on the main menu was chosen, and rsqgb/menu/main plays on the menu's own channel, over the stock beep.
//
// A StaticEventHandler so it is alive on the title screen too, before any map.
class RSQGB_MenuSounds : StaticEventHandler
{
	ui Menu lastMenu;
	ui bool lastWasMain;

	static ui bool IsMain(Menu m)
	{
		let lm = ListMenu(m);
		if (!lm || !lm.mDesc) return false;
		Name n = lm.mDesc.mMenuName;
		return n == 'MainMenu' || n == 'MainMenuTextOnly';
	}

	override void UiTick()
	{
		let m = Menu.GetCurrentMenu();
		if (m == lastMenu) return;
		if (lastWasMain && m && lastMenu && m.mParentMenu == lastMenu)
		{
			float vol = 1.0;
			let cv = CVar.FindCVar("snd_menuvolume");
			if (cv) vol = cv.GetFloat();
			S_StartSound("rsqgb/menu/main", CHAN_VOICE, CHANF_UI, vol, ATTN_NONE);
		}
		lastMenu = m;
		lastWasMain = IsMain(m);
	}
}
