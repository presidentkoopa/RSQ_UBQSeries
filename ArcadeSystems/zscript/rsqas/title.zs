// RSQ_ArcadeSystems -- THE TITLE MAP (maps/TITLEMAP.wad, tools/arcade/mktitle.py): the sky behind the main menu. The marine in front of
// it is the owner's picture, drawn by the menu (mainmenu.zs; 2026-12-22 23:10: "swap in this transparent bad boi here"). A posed
// model of RSQ Avatar stood here before.
class RSQAS_Title : EventHandler
{
	// THE MENU'S SONG IS OURS (owner 2026-12-23 09:02: "we need to ensure our main menu does not have tis music overwritten by Synthdoom or any other
	// mod, like the breakroom"): whatever a music mod starts here is put back within a tic, for as long as the title stands. The song that already
	// plays goes on, so this never starts it over. Every page opened from the title (options, ranking, the demo's staff roll) is on this map too.
	// SILENCE, but for the noise, until the dots are up (2026-12-23 13:28: "statuc. dots. music starts."): mainmenu.zs says when.
	ui void Song(RSQAS_Session s)
	{
		if (!(level.MapName ~== "TITLEMAP")) return;
		if (s && !s.booted && !s.song) { if (musplaying.name != "") S_ChangeMusic(""); return; }
		if (!(musplaying.name ~== RSQAS_Roll.SONG)) S_ChangeMusic(RSQAS_Roll.SONG, 0, true);
	}
	// the start's first tics, before the menu is up to draw it
	override void RenderOverlay(RenderEvent e)
	{
		if (gamestate != GS_TITLELEVEL || Menu.GetCurrentMenu()) return;
		let s = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session"));
		if (s && !s.booted) RSQAS_MainMenu.DrawStart(s.clock);
	}

	// THE TITLE'S SKY IS OURS (MAPINFO): a weather mod's, put over it, is taken off again within a tic
	transient TextureID sky;
	override void WorldTick()
	{
		if (!(level.MapName ~== "TITLEMAP")) return;
		if (!sky.IsValid()) sky = TexMan.CheckForTexture("RQHS01", TexMan.Type_Any);
		if (sky.IsValid() && level.skytexture1 != sky && !(TexMan.GetName(level.skytexture1).Left(4) ~== "RQHS")) level.ChangeSky(sky, sky);
	}

	// The title screen is always up on the title map: no "press a key" step. NOT AT ONCE when a menu closes: a new game closes them all and begins only a
	// tic later (g_game.cpp ga_newgame2), and a menu put up in between stood over the new game, paused it before its third tic, and kept Corruption Cards
	// from ever dealing (owner 2026-12-23 09:02: "we start a new game, but have to escape back to the menu to start another new game").
	ui int bare;
	override void UiTick()
	{
		let s = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session"));
		if (gamestate == GS_TITLELEVEL) { Song(s); if (s && !s.booted) { if (s.clock == 0) S_StartSound("rsqas/scramble", CHAN_BODY, CHANF_UI, 0.8); s.clock++; } }
		if (gamestate != GS_TITLELEVEL || level.maptime < 8 || Menu.GetCurrentMenu()) { bare = 0; return; }
		if (++bare > 4)
		{
			bare = 0;
			if (RSQAS_MainMenu.FindEpisode("Arcade Route") < 0) RSQAS_MainMenu.MakeEpisodes();       // (SCREENS-X1)
			Menu.SetMenu('MainMenu');
		}
	}
}
