// RSQ_ArcadeSystems -- THE CEILING AND THE FAR ENDS ARE NOT THERE (owner 2026-12-23 12:06: "let's try and use GITD's enhanced darkness to hide the ceiling and the ends
// of the hallways").
//
// Once, as the room begins, every sector of it is handed to RSQ Glow In The Dark by name (RSQGD_Service "dark.sector", its deep.zs): over the rooms the ceiling is black
// and the walls go up into it, the green and the red hall too; and every hall sinks, rib by rib, until its last ribs are nothing. The purple hall and the rainbow one keep
// their ceilings: only their ends go. The light of the map is not changed by it, and what is lit by itself (neon, models, boards, holograms, hands) is as bright as before.
// Without Glow In The Dark, or with one that does not know the word, Own() does the same with what the engine has.
class RSQAS_RoomDark : EventHandler
{
	const FIRST = 256.0; const BAY = 96.0;      // (halls.zs)
	const FOG = 170.0;
	transient bool done;                        // (again after a load: it costs one pass)

	// how far a hall's bay is sunk: the first two as they are, the seventh gone
	static double Sunk(double y) { return clamp(((abs(y) - FIRST) / BAY - 1.6) / 4.4, 0.0, 1.0); }

	static String, double What(Sector s)
	{
		Vector2 c = s.centerspot;
		if (c.x > 448 && c.y < 36 && c.y > -1200) return "", 0;                                       // the arena has a dark of its own
		if (c.x > 1561) return "", 0;                                                                   // the highway outside the window
		if (c.x < -147 && c.y < -262 && c.y > -500) return "", 0;                                       // the bathrooms are lit
		for (int t = s.CountTags() - 1; t >= 0; t--)
		{
			int g = s.GetTag(t);
			if (g == 5 || g == 6) return "ceiling,end", Sunk(c.y);
			if (g == 9 || g == 10) return "end", Sunk(c.y);
		}
		return "ceiling", 0;
	}
	void Own(Sector s, String how, double far)
	{
		int k = 255 - int(clamp(far, 0.0, 1.0) * 255);
		Color low = Color(255, k, k, k), high = low;
		if (how.IndexOf("ceiling") >= 0) high = Color(255, 0, 0, 0);
		s.SetSpecialColor(Sector.floor, low); s.SetSpecialColor(Sector.wallbottom, low);
		s.SetSpecialColor(Sector.ceiling, high); s.SetSpecialColor(Sector.walltop, high);
		if (far > 0) s.SetFogDensity(int(far * FOG));
	}
	override void WorldTick()
	{
		if (done || level.maptime < 1) return;
		done = true;
		if (!RSQAS_Handler.IsRoom(level.MapName)) return;
		Service gd;
		let it = ServiceIterator.Find("RSQGD_Service");
		Service v;
		while (v = it.Next()) if (v.GetClassName() == 'RSQGD_Service') gd = v;
		int took = 0;
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			String how; double far;
			[how, far] = What(level.Sectors[i]);
			if (how == "") continue;
			if (gd && gd.GetInt("dark.sector", how, i, far) == 1) took++;
			else Own(level.Sectors[i], how, far);
		}
		Console.Printf("RSQAS dark: %d of %d sectors taken by Glow In The Dark", took, level.Sectors.Size());
	}
}
