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
//
// ONE OWNER OF THE SPRITE COLOR (rebuild 2026-12-22, blueprint step 3). Until then this file wrote the glow's tint, and the
// lighting's DarkMarks (rstl/dark.zs) went over EVERY room of the map EVERY tic after it to lay its two marks on top ("the room lights
// this thing", "the room is under the open sky"). Now the room's color is made once, tint and marks together, and only when
// something it is made of has changed: the floor's glow, a switch, the ceiling turning to sky. A quarter of the map is looked
// at each tic, as before, so every color arrives on the same tic as before. The marks and what they mean: dark.zs.

class RSQNE_RoomGlow : EventHandler
{
	const K = 0.25;          // how far toward the glow colour (FX Lab's common.glsl RS_GLOW_K must match)
	const PASS = 4;          // tics for one pass over the whole map

	Array<int> ownSpr;       // per sector: 1 = the map's own sprite colour (never touched)
	Array<int> wrote;        // per sector: the tint this wrote last, without the marks (0xFFFFFF: plain white)
	bool was;                // on as of the last tic
	int phase;
	transient Array<int> seen;      // per sector: the glow its tint was made from (with the band's switch), + 1; 0 not asked yet
	transient int marked;           // the marks as they were last laid: 1 on, 2 off (0: not yet)
	transient RSTL_Handler field;
	transient CVar cvOn, cvBand;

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
		ownSpr.Clear(); wrote.Clear(); seen.Clear();
		for (int i = 0; i < n; i++)
		{
			Color c = Level.Sectors[i].SpecialColors[Sector.sprites];
			ownSpr.Push(Ours(c) ? 0 : 1);
			wrote.Push(int(c) & 0xFFFFFF);
		}
		was = false;
		phase = 0;
	}

	transient int xAll; transient Array<int> x0; transient double xT;
	override void WorldTick()
	{
		if (!x0.Size()) for (int i = 0; i < Level.Sectors.Size(); i++) x0.Push(int(Level.Sectors[i].SpecialColors[Sector.sprites]) & 0xFFFFFF);
		double t = MSTimeF(); XTick(); xT += MSTimeF() - t;
	}
	void XTick()
	{
		int n = Level.Sectors.Size();
		if (ownSpr.Size() != n) return;
		if (seen.Size() != n) { seen.Clear(); seen.Resize(n); }
		if (!field) field = RSTL_Handler(EventHandler.Find("RSTL_Handler"));
		if (!cvOn) cvOn = RSQGD_CvKeep.Find("rsqne_roomglow");
		if (!cvBand) cvBand = RSQGD_CvKeep.Find("rsqlt_roomglow");      // RSQ Monsters' Room Glow row (absent: on)
		bool on = rsqgd_enabled && (!cvOn || cvOn.GetBool());
		int band = (!cvBand || cvBand.GetBool()) ? 0x1000000 : 0;
		bool marks = field && field.DarkWant();
		// a switch moved: the whole map in one tic
		bool sw = on != was, all = sw || marked != (marks ? 1 : 2);
		if (sw) for (int i = 0; i < n; i++) seen[i] = 0;
		if (all) xAll = Level.maptime;
		was = on;
		marked = marks ? 1 : 2;
		for (int i = all ? 0 : phase; i < n; i += all ? 1 : PASS)
		{
			Sector s = Level.Sectors[i];
			int now = int(s.SpecialColors[Sector.sprites]) & 0xFFFFFF, put = now;
			if (!ownSpr[i] && (sw || i % PASS == phase))
			{
				int k = !on ? 1 : ((s.GetGlowHeight(Sector.floor) > 0 ? int(s.GetGlowColor(Sector.floor)) & 0xFFFFFF : 0) | band) + 1;
				if (k != seen[i])
				{
					seen[i] = k;
					int c = on ? Tint((k - 1) & 0xFFFFFF, band != 0) : 0xFFFFFF;
					if (c != wrote[i]) { wrote[i] = c; put = c; }
				}
			}
			put = RSTL_Handler.DarkMarkOf(put, marks, s.GetTexture(Sector.ceiling) == skyflatnum);
			if (put != now) s.SetSpecialColor(Sector.sprites, 0xFF000000 | put);
		}
		phase = (phase + 1) % PASS;
		if (field) field.dkOwned = Level.maptime;
	}

	// c: the floor's glow (0: none)
	static int Tint(int c, bool band)
	{
		if (c == 0) return 0xFFFFFF;
		int r = 255 - int(K * (255 - ((c >> 16) & 255)) + 0.5);
		int g = 255 - int(K * (255 - ((c >> 8) & 255)) + 0.5);
		int b = 255 - int(K * (255 - (c & 255)) + 0.5);
		b |= 1;
		r = band ? (r | 1) : (r & ~1);
		if (r == 255 && g == 255 && b == 255) r = 254;   // a white glow still reads as ours, band off
		return (r << 16) | (g << 8) | b;
	}
}
