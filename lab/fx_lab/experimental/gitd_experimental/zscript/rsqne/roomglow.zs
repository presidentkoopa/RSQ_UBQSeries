// RSQ GITD Neon: MONSTERS TAKE THE GLOW (owner 2026-12-15). Every thing standing in a room picks up that room's floor
// glow: each sector's sprite colour (Sector.SetSpecialColor, slot sprites; the engine multiplies every sprite drawn in
// that sector by it, hw_sprites.cpp:186-195, main.fp:248-251) is pulled a quarter of the way from white toward the
// sector's floor glow colour. Live: the whole map is read again every 4 tics (and so in front of the live menu page).
//
// THE CODE (read back by RSQ Monsters' tier shaders (in the tier packs), common.glsl RS_GlowRead): the tint t = 255 - K x (255 - glow)
// per channel, K = 0.25, then
//   blue's lowest bit set   = this colour was written here (not the map's own),
//   red's lowest bit        = the floor-glow band on the tier monsters is on (RSQ Monsters' "Room Glow" row).
// A room with no floor glow is left plain white. A sector whose map set its own sprite colour is never touched.
// Slots: RSQ Monsters' Tier Looks owns the sprite ADDITIVE colour (its switch code); this writes only the sprite SPECIAL colour.

class RSQNE_RoomGlow : EventHandler
{
	const K = 0.25;          // how far toward the glow colour (FX Lab's common.glsl RS_GLOW_K must match)
	const PASS = 4;          // tics for one pass over the whole map

	Array<int> ownSpr;       // per sector: 1 = the map's own sprite colour (never touched)
	Array<int> wrote;        // per sector: the colour this wrote last (0xFFFFFF: plain white)
	bool was;                // on as of the last tic
	int phase;

	static bool B(String n, bool def)
	{
		let c = CVar.FindCVar(n);
		return c ? c.GetBool() : def;
	}

	// a colour this handler would write (or plain white): never the map's own
	static bool Ours(Color c)
	{
		int r = c.r, g = c.g, b = c.b;
		if (r == 255 && g == 255 && b == 255) return true;
		return (b & 1) == 1 && r >= 190 && g >= 190 && b >= 190;
	}

	override void WorldLoaded(WorldEvent e)
	{
		int n = Level.Sectors.Size();
		if (e.IsSaveGame && ownSpr.Size() == n && wrote.Size() == n) return;   // a saved game keeps its colours
		ownSpr.Clear(); wrote.Clear();
		for (int i = 0; i < n; i++)
		{
			Color c = Level.Sectors[i].SpecialColors[Sector.sprites];
			ownSpr.Push(Ours(c) ? 0 : 1);
			wrote.Push(int(c) & 0xFFFFFF);
		}
		was = false;
		phase = 0;
	}

	override void WorldTick()
	{
		int n = Level.Sectors.Size();
		if (ownSpr.Size() != n) return;
		bool on = B("rsqne_roomglow", true) && B("rsqgd_enabled", true);
		if (!on)
		{
			if (was) for (int i = 0; i < n; i++) Put(i, 0xFFFFFF);
			was = false;
			return;
		}
		bool band = B("rsqlt_roomglow", true);   // RSQ Monsters' Room Glow row (absent: on)
		bool all = !was;
		was = true;
		for (int i = all ? 0 : phase; i < n; i += all ? 1 : PASS) Put(i, Tint(Level.Sectors[i], band));
		phase = (phase + 1) % PASS;
	}

	static int Tint(Sector s, bool band)
	{
		int c = int(s.GetGlowColor(Sector.floor)) & 0xFFFFFF;
		if (c == 0 || s.GetGlowHeight(Sector.floor) <= 0) return 0xFFFFFF;
		int r = 255 - int(K * (255 - ((c >> 16) & 255)) + 0.5);
		int g = 255 - int(K * (255 - ((c >> 8) & 255)) + 0.5);
		int b = 255 - int(K * (255 - (c & 255)) + 0.5);
		b |= 1;
		r = band ? (r | 1) : (r & ~1);
		if (r == 255 && g == 255 && b == 255) r = 254;   // a white glow still reads as ours, band off
		return (r << 16) | (g << 8) | b;
	}

	void Put(int i, int c)
	{
		if (ownSpr[i] || wrote[i] == c) return;
		Level.Sectors[i].SetSpecialColor(Sector.sprites, Color(255, (c >> 16) & 255, (c >> 8) & 255, c & 255));
		wrote[i] = c;
	}
}
