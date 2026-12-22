// RSQ Texture Lights: DARKNESS IN THE FIELD (experimental, 2026-12-18).
//
// Owner 2026-12-18 16:26: "let's get on darkness too, i want pure blackness or as close as we can get, as our floor."
//
// WHAT WAS THERE. Glow In The Dark's DarkDoomZ darkens a map by lowering every SECTOR's light level: room by room, in
// steps, and the engine still brightens whatever is near the eye. It cannot reach black where a lamp's pool should
// stay, because the lamp's pool lies in the same sector.
//
// WHAT THIS DOES. Every surface's shader already adds the field's light through the slot a brightmap uses, and that
// slot takes a minus sign (the engine: min(room light + glow band, 1) + slot, times the texture). So the shader works
// out the room's own light exactly as the engine is about to (tools/field/dark.glsl RD_RoomLight) and hands a part of
// it back negative. PER PIXEL, and only the room's light: the lamps' pools, the sky's light, soft room light, liquid
// light, moving lights, rings, the flashlight, Glow In The Dark's band and neon lines and a texture's lit pixels are
// not the room's light and are left as they are. At Darkness 1 a spot nothing lights is BLACK (0, not "nearly"), and a
// pool of lamp light lies in it with the soft edge the field gave it.
//   Darkness (rstl_dark, 0 to 1)            how much of the room's light is taken everywhere. 0: nothing, today's look.
//   Darkness Distance (rstl_darkdist)       the room's light fades to black with distance from the eye: all of it
//                                           there to 0.3 of this distance, none at this distance. 0: off. What the
//                                           field lights is NOT faded: far lamps, neon and screens stand in the black.
//   Dark Corners (rstl_darkcorner, 0 to 1)  the room's light is taken where a floor or a ceiling meets a wall, and up
//                                           a wall from its foot and down from its top (dark.glsl RD_Corner).
//   Darkness On Monsters (rstl_darkthings)  how much of all this a thing takes. 1: a monster is as dark as the floor
//                                           it stands on. 0: things keep the room's light (they stand out).
//   Darkness Under The Sky (rstl_darksky)   how much of all this a room under the open sky takes (its floor, its
//                                           walls, the things in it). 0: outdoors keeps the light the weather and
//                                           Glow In The Dark's DarkDoomZ give it.
//
// THE NUMBERS: RSTLHDR row 255 (read with RF_H(x, 255)), written by DarkPaint when they change and once a second.
//   x 0        red Darkness, green Darkness Distance / 16 (0: off), blue Dark Corners         (all 0: nothing is done)
//   x 1        red Darkness On Monsters, green Darkness Under The Sky, blue 255 while the marks below are on the map
//   x 8 to 18  LAMP'S SPOTS: one bit a bright group of rooms.zs (the group's number as RSTLRML's green holds it,
//              1 to 255): bit (number % 24) of texel 8 + number / 24, the texel read as red << 16 | green << 8 | blue.
//   x 24 to 34 the same way, one bit a group: the group is UNDER THE OPEN SKY (with no weather mod the sky's rooms
//              are bright groups, and their soft edge indoors is the daylight coming in at a door or a window: it is
//              taken only as far as Darkness Under The Sky says)
// With the light amp goggles or an invulnerability sphere the engine draws everything at full light on purpose:
// the numbers of x 0 are then 0, or the goggles would show a black map.
//
// LAMP'S SPOTS. A sector brighter than the rooms round it (rooms.zs calls it a bright group) is either a mapper's
// lamp (the spot under a fixture, a patch of light on a floor) or just a brighter room. Darkness leaves a lamp's spot
// what it has OVER the rooms round it and takes everything from a brighter room, with the soft edge RF_Room gave it.
// A lamp's spot: a group with a lamp flat (rooms.zs gives it a color and its whole inside is in the canvas), or one
// small enough that every spot inside it is in the canvas (within Room Light Reach of one of its edges). One group is
// tested a tic (DarkSpot).
//
// THINGS. A monster in a dark room must go dark and a plasma ball must not, and both reach the shader as "full
// light" when the room is at 255. The engine multiplies a thing by its sector's sprite color ONLY when the room lights
// it (hw_sprites.cpp: a fullbright frame is not), so the sprite color is the tell. Glow In The Dark's Neon already
// writes a tint there in every room with a floor glow (its roomglow.zs: blue's lowest bit set, no channel under 190,
// not white). DarkTick gives every room whose sprite color is plain white the faintest such tint, 254 254 255: by
// Neon's own rule it is "ours, band off", so Neon keeps managing that room, RSQ Monsters' tier shaders draw no band for
// it, and a sprite loses 1/255 of its red and green. Seen on the rig: at light 255 and Darkness 1 the imp is black
// and the lamp post beside it is lit; with the marks off both are lit.
//
// THE OPEN SKY. A room with a sky for a ceiling is marked too, so the shader can leave it its daylight:
//   its floor's and its walls' color (white only; a map's own color is left alone) becomes 255 255 254;
//   green's lowest bit of its sprite color is set (and cleared in every other room: in one of the marks above, or in
//   Neon's own tint, where it moves the tint by 1/255). Neon lays it together with its tint (DarkMarkOf).
// rstl_darkmark off takes every mark back off (sprite colors 254 254 255 and 254 253 255 and floor and wall colors
// 255 255 254 go back to white).

class RSTL_DarkMarker : Thinker
{
	RSTL_Handler own;
	override void Tick() { if (own) { double a = MSTimeF(); own.DarkMarks(); own.xNew += MSTimeF() - a; own.OldPass(); } }
}

extend class RSTL_Handler
{
	transient Array<int> xc, xw, xo; transient int xp, xBad, xN, xMk, xChg; transient bool xWas; transient double xNew, xOld; transient int xBadSec;
	static int XT(Sector s, bool band)
	{
		int c = int(s.GetGlowColor(Sector.floor)) & 0xFFFFFF;
		if (c == 0 || s.GetGlowHeight(Sector.floor) <= 0) return 0xFFFFFF;
		int r = 255 - int(0.25 * (255 - ((c >> 16) & 255)) + 0.5), g = 255 - int(0.25 * (255 - ((c >> 8) & 255)) + 0.5), b = 255 - int(0.25 * (255 - (c & 255)) + 0.5);
		b |= 1; r = band ? (r | 1) : (r & ~1); if (r == 255 && g == 255 && b == 255) r = 254;
		return (r << 16) | (g << 8) | b;
	}
	void OldPass()
	{
		int n = level.sectors.Size(); let rg = RSQNE_RoomGlow(EventHandler.Find("RSQNE_RoomGlow")); if (!rg || rg.ownSpr.Size() != n) return;
		if (xc.Size() != n) { xc.Resize(n); xw.Resize(n); for (int i = 0; i < n; i++) { xc[i] = int(level.sectors[i].SpecialColors[Sector.sprites]) & 0xFFFFFF; xw[i] = rg.wrote[i]; } xWas = rg.was; xMk = 1; return; }
		double t = MSTimeF();
		let c1 = CVar.FindCVar("rsqne_roomglow"); let c2 = CVar.FindCVar("rsqlt_roomglow");
		bool on = (!c1 || c1.GetBool()) && rsqgd_enabled, band = !c2 || c2.GetBool();
		if (!on) { if (xWas) for (int i = 0; i < n; i++) if (!rg.ownSpr[i] && xw[i] != 0xFFFFFF) { xw[i] = 0xFFFFFF; xc[i] = 0xFFFFFF; } xWas = false; }
		else { bool all = !xWas; xWas = true; xp = (rg.phase + 3) % 4; for (int i = all ? 0 : xp; i < n; i += all ? 1 : 4) { int c = XT(level.sectors[i], band); if (rg.ownSpr[i] || xw[i] == c) continue; xc[i] = c; xw[i] = c; xChg++; } xp = (xp + 1) % 4; }
		bool want = rstl_darkmark && FieldMode();
		if (want || xMk != 2) { for (int i = 0; i < n; i++) xc[i] = DarkMarkOf(xc[i], want, level.sectors[i].GetTexture(Sector.ceiling) == skyflatnum); xMk = want ? 1 : 2; }
		xOld += MSTimeF() - t; xN++;
		for (int i = 0; i < n; i++) { int c = int(level.sectors[i].SpecialColors[Sector.sprites]) & 0xFFFFFF; if (c != xc[i]) { xBad++; if (xBad < 60) Console.Printf("SPX differs t%d room %d: new %06x old %06x; glow now %06x h %.0f, slot %d, last all %d, wrote %06x xw %06x seen %06x", level.maptime, i, c, xc[i], int(level.sectors[i].GetGlowColor(0)) & 0xFFFFFF, level.sectors[i].GetGlowHeight(0), (rg.phase + 3) % 4, rg.xAll, rg.wrote[i], xw[i], rg.seen[i]); } }
		if (xN % 100 == 0) Console.Printf("SPX t%d: %d tics, %d rooms, %d tints changed, %d differ; new %.4f ms a tic, old %.4f", level.maptime, xN, n, xChg, xBad, (xNew + rg.xT) / xN, xOld / xN);
	}
	const DK_MARK = 0xFEFEFF;                   // the sprite color that says "the room lights this thing"
	const DK_SKYMARK = 0xFEFDFF;                // ... and "the room is under the open sky" (green's lowest bit)
	const DK_WORLD = 0xFFFFFE;                  // the floor and wall color of a room under the open sky
	RSTL_DarkMarker dkMarker;                   // the thinker that calls DarkMarks (saved with the game: one a map, ever)
	transient int dkScan;                       // the next sector to look at
	transient int dkMarked;                     // 1: the marks are on, 2: they were taken off
	transient int dkRoomN, dkAt, dkVer;         // the rooms these spots were worked out for; the next group; goes up when dkSpot changes
	transient Array<int> dkSpot;                // per bright group: 1 a lamp's spot, + 2 under the open sky
	ui transient int dkLast0, dkLast1, dkLastVer, dkTic;
	ui transient bool dkInit;

	// a sprite color Glow In The Dark's Neon wrote (its roomglow.zs Ours), or one of the two marks
	static bool DarkCoded(int col)
	{
		int r = (col >> 16) & 255, gr = (col >> 8) & 255, b = col & 255;
		return (b & 1) == 1 && r >= 190 && gr >= 190 && b >= 190 && col != 0xFFFFFF;
	}

	transient int dkOwned;                      // the last tic Neon's room glow laid the marks with its tint (then nothing is left to do here for the sprites)
	bool DarkWant() { return rstl_darkmark && FieldMode(); }

	// a room's sprite color with the marks on it (want) or off it
	static int DarkMarkOf(int col, bool want, bool sky)
	{
		if (!want) return (col == DK_MARK || col == DK_SKYMARK) ? 0xFFFFFF : col;
		if (col == 0xFFFFFF || col == DK_MARK || col == DK_SKYMARK) return sky ? DK_SKYMARK : DK_MARK;
		if (!DarkCoded(col)) return col;
		int put = sky ? (col | 0x100) : (col & ~0x100);
		return put == 0xFFFFFF ? 0xFFFDFF : put;
	}

	// THE MARKS. The sprites' colors have one owner since 2026-12-22: Neon's room glow (pack/rsqne/roomglow.zs) lays the marks
	// together with its tint, a quarter of the map a tic, and says so in dkOwned. Here: the floors and walls of the rooms under
	// the open sky, an eighth of the map a tic, all of it when the switch moves; and the sprites too where that file is not
	// running (this pack without Glow In The Dark). Called by RSTL_DarkMarker, a thinker: after EVERY event handler's WorldTick.
	void DarkMarks()
	{
		int n = level.sectors.Size();
		bool want = DarkWant();
		if (!want && dkMarked == 2) return;
		bool spr = dkOwned != level.maptime;
		bool all = dkMarked != (want ? 1 : 2);          // (or the first tic, or a loaded game)
		int w0 = all ? 0 : dkScan, w1 = all ? n : min(n, dkScan + (n + 7) / 8);
		dkScan = w1 >= n ? 0 : w1;
		if (spr) for (int i = 0; i < n; i++)
		{
			Sector sec = level.sectors[i];
			int col = int(sec.SpecialColors[Sector.sprites]) & 0xFFFFFF, put = DarkMarkOf(col, want, sec.GetTexture(Sector.ceiling) == skyflatnum);
			if (put != col) sec.SetSpecialColor(Sector.sprites, 0xFF000000 | put);
		}
		for (int i = w0; i < w1; i++)
		{
			Sector sec = level.sectors[i];
			bool sky = want && sec.GetTexture(Sector.ceiling) == skyflatnum;
			for (int sl = Sector.floor; sl <= Sector.wallbottom; sl++)
			{
				if (sl == Sector.ceiling) continue;
				int col = int(sec.SpecialColors[sl]) & 0xFFFFFF;
				if (sky) { if (col == 0xFFFFFF) sec.SetSpecialColor(sl, 0xFF000000 | DK_WORLD); }
				else if (col == DK_WORLD) sec.SetSpecialColor(sl, 0xFFFFFFFF);
			}
		}
		dkMarked = want ? 1 : 2;
	}

	void DarkTick()
	{
		if (!dkMarker) { dkMarker = new("RSTL_DarkMarker"); dkMarker.own = self; }
		// ---- lamp's spots: one bright group a tic ----
		if (dkRoomN != rmBuildN || !rmBuilt)
		{
			dkRoomN = rmBuildN;
			if (dkSpot.Size()) { dkSpot.Clear(); dkVer++; }
			dkAt = 0;
		}
		if (rmBuilt && dkAt < min(rmGL.Size(), 255))
		{
			int gi = dkAt++;
			// (2: the group is under the open sky; its soft edge indoors is the daylight coming in)
			dkSpot.Push((DarkSpot(gi) ? 1 : 0) | (level.sectors[rmGSec[gi]].GetTexture(Sector.ceiling) == skyflatnum ? 2 : 0));
			dkVer++;
			if (rstl_debug && dkAt == min(rmGL.Size(), 255))
			{
				int spots = 0, rooms = 0;
				String list = "";
				for (int k = 0; k < dkAt; k++) if (rmGL[k]) { rooms++; if (dkSpot[k] & 1) { spots++; list = list .. " " .. (k + 1); } }
				Console.Printf("RSTL darkness: %d bright groups, %d of them lamp spots (they keep their light in the dark):%s", rooms, spots, list);
			}
		}
	}

	// is every spot inside this bright group in the room canvas (rooms.zs RoomStep: a texel inside a group is written
	// when the group has a lamp's color, or when the texel is within reach of an edge of the group)?
	bool DarkSpot(int gi)
	{
		if (!rmGL[gi]) return false;                        // a pool: not a bright room at all
		if (rmGCol[gi]) return true;
		double r = rmSoft * 0.9;
		double x0 = rmGx0[gi], y0 = rmGy0[gi], x1 = rmGx1[gi], y1 = rmGy1[gi];
		if (max(x1 - x0, y1 - y0) > rmSoft * 6) return false;
		Array<int> ed;
		for (int e = 0; e < rmEg.Size(); e++) if (rmEg[e] == gi) ed.Push(e);
		if (!ed.Size()) return false;
		for (double py = y0 + 8; py < y1; py += 24)
		{
			for (double px = x0 + 8; px < x1; px += 24)
			{
				Sector sec = level.PointInSector((px, py));
				if (rmSecG[sec.Index()] != gi + 1 || !level.IsPointInLevel((px, py, sec.floorplane.ZatPoint((px, py)) + 1))) continue;
				bool near = false;
				for (int k = 0; k < ed.Size() && !near; k++)
				{
					int e = ed[k];
					double dx = rmEdx[e], dy = rmEdy[e];
					double u = clamp(((px - rmEx[e]) * dx + (py - rmEy[e]) * dy) / max(1.0, dx * dx + dy * dy), 0.0, 1.0);
					double qx = rmEx[e] + dx * u - px, qy = rmEy[e] + dy * u - py;
					near = qx * qx + qy * qy < r * r;
				}
				if (!near) return false;
			}
		}
		return true;
	}

	ui void DarkPaint()
	{
		if (!dkInit) { dkInit = true; dkLast0 = -1; dkLast1 = -1; dkLastVer = -1; }
		// (once a second everything is written again: a canvas that was cleared behind our back stays wrong for a second at most)
		bool again = ++dkTic >= 35;
		if (again) dkTic = 0;
		PlayerInfo p = players[consoleplayer];
		bool goggles = p.fixedlightlevel != -1 || p.fixedcolormap != PlayerInfo.NOFIXEDCOLORMAP;
		int v0 = 0;
		if (!goggles)
			v0 = (int(clamp(rstl_dark, 0.0, 1.0) * 255 + 0.5) << 16) | (clamp(int(rstl_darkdist / 16 + 0.5), 0, 255) << 8) | int(clamp(rstl_darkcorner, 0.0, 1.0) * 255 + 0.5);
		int v1 = (int(clamp(rstl_darkthings, 0.0, 1.0) * 255 + 0.5) << 16) | (int(clamp(rstl_darksky, 0.0, 1.0) * 255 + 0.5) << 8) | (dkMarked == 1 ? 255 : 0);
		if (v0 != dkLast0 || again) { dkLast0 = v0; Fill(fCh, 0, 255, 1, 256, 0xFF000000 | v0); }
		if (v1 != dkLast1 || again) { dkLast1 = v1; Fill(fCh, 1, 255, 2, 256, 0xFF000000 | v1); }
		if (dkVer != dkLastVer || again)
		{
			dkLastVer = dkVer;
			for (int t = 0; t < 11; t++)
			{
				int bits = 0, sbits = 0;
				for (int b = 0; b < 24; b++)
				{
					int gi = t * 24 + b - 1;             // the group's number is its index + 1
					if (gi < 0 || gi >= dkSpot.Size()) continue;
					if (dkSpot[gi] & 1) bits |= 1 << b;
					if (dkSpot[gi] & 2) sbits |= 1 << b;
				}
				Fill(fCh, 8 + t, 255, 9 + t, 256, 0xFF000000 | bits);
				Fill(fCh, 24 + t, 255, 25 + t, 256, 0xFF000000 | sbits);
			}
		}
	}
}
