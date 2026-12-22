// RSQ_ArcadeSystems -- THE TITLE MAP (maps/TITLEMAP.wad, tools/arcade/mktitle.py): the scene behind the main menu.
// Second pass: the map, in the Tutorial's look. Its colours are the map's own (each part's light colour and colour
// line), so nothing is done here yet. Next: the marine (RSQ Avatar's pieces, with the Silvergun: owner 2026-12-21 18:03
// "titlemap always shows our avatar, no matter what"), the boot intro and our own menu.
// The marine on the plinth: RSQ Avatar's pieces posed once (MODELDEF.txt), breathing slowly. The gun is its own model
// because it has its own skin.
class RSQAS_TitleMarine : Actor
{
	Default { +NOGRAVITY +NOBLOCKMAP +NOINTERACTION +BRIGHT Scale 2.6; }
	States { Spawn: BAL1 ABCDEFGH 11; Loop; }
}
class RSQAS_TitleGun : RSQAS_TitleMarine {}

class RSQAS_Title : EventHandler
{
	override void WorldLoaded(WorldEvent e)
	{
		if (!(level.MapName ~== "TITLEMAP")) return;
		// on the plinth (tools/arcade/mktitle.py PLINTH), aiming across the picture into the black half
		Vector3 at = (-48, 40, 40);
		let m = Actor.Spawn("RSQAS_TitleMarine", at); if (m) m.angle = 10;
		let g = Actor.Spawn("RSQAS_TitleGun", at); if (g) g.angle = 10;
	}

	// The title screen is always up on the title map: no "press a key" step.
	override void UiTick()
	{
		if (gamestate != GS_TITLELEVEL || level.maptime < 8) return;
		if (Menu.GetCurrentMenu() == null) Menu.SetMenu('MainMenu');
	}
}
