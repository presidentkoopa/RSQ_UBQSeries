// RSQ_ArcadeSystems -- THE TITLE MAP (maps/TITLEMAP.wad, tools/arcade/mktitle.py): the scene behind the main menu.
// First pass: the map and its colours. The marine (RSQ Avatar's pieces, with the Silvergun: owner 2026-12-21 18:03
// "titlemap always shows our avatar, no matter what"), the boot intro and our own menu come next.
class RSQAS_Title : EventHandler
{
	// each part's own light by sector tag: the stair climbs through the spectrum, the lakes wear their liquids' colours.
	// RSQ Glow In The Dark adds its glow on top; without it this is the colour the scene has.
	override void WorldLoaded(WorldEvent e)
	{
		if (!(level.MapName ~== "TITLEMAP")) return;
		static const int TAGS[] = { 10, 11, 12, 13, 14, 15, 16, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29 };
		static const int COLS[] = { 0xA080C0, 0xFF3048, 0x50FF70, 0xFF60C0, 0x60C0FF, 0xFF9040, 0xB0FF50,
			0xFF4060, 0xFF9030, 0xFFE040, 0x50FF80, 0x40C0FF, 0xA060FF, 0x60FFFF, 0xFF7028, 0xFFFFFF, 0x4080FF };
		for (int k = 0; k < 17; k++)
		{
			let it = level.CreateSectorTagIterator(TAGS[k]);
			int n;
			while ((n = it.Next()) >= 0) level.sectors[n].SetColor(COLS[k], 0);
		}
	}
}
