// RSQ_ArcadeSystems -- THE TITLE MAP (maps/TITLEMAP.wad, tools/arcade/mktitle.py): the scene behind the main menu.
// Second pass: the map, in the Tutorial's look. Its colours are the map's own (each part's light colour and colour
// line), so nothing is done here yet. Next: the marine (RSQ Avatar's pieces, with the Silvergun: owner 2026-12-21 18:03
// "titlemap always shows our avatar, no matter what"), the boot intro and our own menu.
class RSQAS_Title : EventHandler
{
	override void WorldLoaded(WorldEvent e)
	{
		if (!(level.MapName ~== "TITLEMAP")) return;
	}
}
