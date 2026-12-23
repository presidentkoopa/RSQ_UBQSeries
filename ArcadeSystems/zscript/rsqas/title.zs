// RSQ_ArcadeSystems -- THE TITLE MAP (maps/TITLEMAP.wad, tools/arcade/mktitle.py): the sky behind the main menu. The marine in front of
// it is the owner's picture, drawn by the menu (mainmenu.zs; 2026-12-22 23:10: "swap in this transparent bad boi here"). A posed
// model of RSQ Avatar stood here before.
class RSQAS_Title : EventHandler
{
	// The title screen is always up on the title map: no "press a key" step.
	override void UiTick()
	{
		if (gamestate != GS_TITLELEVEL || level.maptime < 8) return;
		if (Menu.GetCurrentMenu() == null) Menu.SetMenu('MainMenu');
	}
}
