// RSQ Glow In The Dark -- ROOMS WITH NO CEILING (owner 2026-12-23 12:06: "let's try and use GITD's enhanced darkness to hide the ceiling and the ends of the
// hallways"). Another mod's own map hands its sectors over, one at a time, by name (RSQGD_Service "dark.sector"):
//   stringArg "ceiling"  the ceiling is black, the walls go from their own color at the floor to black at the top, and no glow comes down from above
//             "end"      the whole sector sinks: floor, walls and ceiling, by doubleArg 0..1, with DarkDoomZ's fog over it
//             both words together do both; "off" gives the sector back
// The map's own light, and what the player's Darkness Mode makes of it, stay as they are; so do sprites, models and hands. A sector nobody has asked for is not touched.
extend class RSQGD_Handler
{
	const DEEP_FOG = 170.0;            // the fog density of a sector sunk all the way
	Array<int> deep;                   // by sector: bit 0 no ceiling, bits 8-15 how far it is sunk. Empty until somebody asks

	bool NoCeiling(int i) { return i < deep.Size() && deep[i] != 0; }
	int DeepFog(int i) { return i < deep.Size() ? int((deep[i] >> 8) / 255.0 * DEEP_FOG) : 0; }

	int DarkSector(int i, String how, double far)
	{
		int n = Level.Sectors.Size();
		if (i < 0 || i >= n) return 0;
		int v = 0;
		if (how.IndexOf("ceiling") >= 0) v |= 1;
		if (how.IndexOf("end") >= 0) v |= clamp(int(far * 255), 0, 255) << 8;
		if (v == 0 && !(how ~== "off")) return 0;
		while (deep.Size() < n) deep.Push(0);
		deep[i] = v;
		let s = Level.Sectors[i];
		int k = 255 - (v >> 8);
		Color low = Color(255, k, k, k), high = (v & 1) ? Color(255, 0, 0, 0) : low;
		s.SetSpecialColor(Sector.floor, low); s.SetSpecialColor(Sector.wallbottom, low);
		s.SetSpecialColor(Sector.ceiling, high); s.SetSpecialColor(Sector.walltop, high);
		let d = RSQGD_DDZ_Handler(EventHandler.Find("RSQGD_DDZ_Handler"));
		s.SetFogDensity(max(d ? d.FogDensity : 0, DeepFog(i)));
		WriteSector(i);
		return 1;
	}
}
