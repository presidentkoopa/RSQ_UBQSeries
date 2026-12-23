// RSQ_ArcadeSystems -- THE ROUTE MAP (the owner's render 03, 2026-12-22 00:32: "work something like this into our break
// room"; built out 2026-12-23 12:58: "i want to build out that wall more"): the break room's west wall between AIR HOCKEY and LUCKY CLAW
// (handboard.zs hangs it and feels the hands on it). All fifteen maps of the route as POSTERS (poster.zs), on the route's tree. It lies on its side:
// the first at the left, the five last at the right, the easier of two always the lower one. A tree of five rows standing up put its last row out of
// his reach; so a poster is four times the size of a tile of the old board, and the highest still begins under his eyes' height and a hand.
//   cyan       the maps won, lit, and the way between them
//   gold       the two on offer now
//   dim        the ones that can still be reached from here; darker, the ones this route has passed by
// The route is sorted (handler.zs BeginBuild), so further up and further right is harder. (It said GOAL, EASY and HARD until the
// owner, 2026-12-22: "what is this why does it say goal and easy and hard?", and then: take all of them off.)
// The posters come up one after the other, a map read every third tic, so the room does not stop to read fifteen maps.
class RSQAS_RouteMap play
{
	// in map units (tools/arcade/poster_art.py has the same)
	const TILE_W = 19.0;
	const TILE_H = 22.5;
	const BOARD_W = 192.0;
	const BOARD_H = 86.0;
	const MIDZ = 40.25;         // the first poster's middle, over the board's foot
	const REACHZ = 0.6;         // a hand this near a poster's edge is on it
	// how far before the sheet each layer stands. (A model must stand well before the picture it is drawn on: the engine draws a sprite as if it stood a
	// little nearer than it does)
	const T_WAY = 2.1; const T_BACK = 2.3; const T_INK = 4.5; const T_FRAME = 4.8; const T_BEAST = 5.0; const T_SHADE = 5.5;
	RSQAS_Page page;
	Array<Actor> bits;
	int next, prev;
	bool done;
	int from[15], to[15];       // each poster's pieces in `bits`, its frame first
	int cell[15];               // and its canvas, -1 none
	RSQAS_MapData data[15];     // and its map as read (for its hologram)

	static double TileX(int r, int c)
	{
		static const double AT[] = { -83.5, -52.0, -20.5, 11.0, 63.0 };
		return AT[clamp(r, 0, 4)] + (r >= 3 && c % 2 ? 20.5 : 0);              // (the two long rows stand in two files, turn about)
	}
	// its foot
	static double TileZ(int r, int c)
	{
		static const double STEP[] = { 0, 25.0, 23.5, 11.75, 11.75 };
		return MIDZ + (c - r * 0.5) * STEP[clamp(r, 0, 4)] - TILE_H * 0.5;
	}

	// can place (r, c) still be reached, standing before row `row` with the last map in column `prev`?
	static bool Open(int row, int prev, int r, int c)
	{
		if (r < row) return false;
		if (row == 0) return true;
		return c >= prev && c <= prev + (r - row) + 1;
	}

	static RSQAS_RouteMap Stand(RSQAS_Run run, int prev, Vector3 foot, Vector2 to)
	{
		let m = new("RSQAS_RouteMap");
		Vector2 d = to - foot.xy; d /= d.Length();
		let p = new("RSQAS_Page");
		p.mid = foot; p.near = d; p.right = (-d.y, d.x); p.facing = atan2(d.y, d.x); p.size = 1; p.eye = 0;
		p.stretch = level.pixelstretch;
		m.page = p; m.prev = prev;
		for (int i = 0; i < 15; i++) m.cell[i] = -1;
		let ink = RSQAS_PosterInk.Get();
		if (ink) ink.GiveAll();
		m.bits.Push(p.Flat("graphics/rsqas/RQTBOARD.png", -BOARD_W * 0.5, BOARD_H, 0, BOARD_W, BOARD_H));
		String seed = String.Format("SEED %06d", run.seed);
		p.Text("ROUTE MAP", "A", 0.25, -91, BOARD_H - 2.6, 1.0, m.bits);
		p.Text(seed, "A", 0.25, 91 - seed.Length() * 16 * 0.25, BOARD_H - 2.6, 1.0, m.bits);
		// the ways between the places, from side to side; the posters stand before them
		for (int r = 0; r + 1 < RSQAS_Run.ROWS; r++)
			for (int c = 0; c <= r; c++)
				for (int s = 0; s < 2; s++)
				{
					bool took = run.Took(r, c) && run.Took(r + 1, c + s);
					bool offer = r + 1 == run.row && c == prev;
					bool can = Open(run.row, prev, r + 1, c + s) && (r >= run.row ? Open(run.row, prev, r, c) : offer);
					let g = p.Stroke(took ? 5 : offer ? 3 : 6, TileX(r, c) + TILE_W * 0.4, TileZ(r, c) + TILE_H * 0.5, TileX(r + 1, c + s) - TILE_W * 0.4, TileZ(r + 1, c + s) + TILE_H * 0.5, T_WAY, took || offer ? 0.9 : can ? 0.5 : 0.25);
					if (g) m.bits.Push(g);
				}
		return m;
	}

	void Tile(RSQAS_Run run, int skill)
	{
		Put(next++, run, skill);
	}
	// one map's poster, new or again
	void Put(int i, RSQAS_Run run, int skill)
	{
		int r = 0;
		while (RSQAS_Run.Index(r + 1, 0) <= i) r++;
		int c = i - RSQAS_Run.Index(r, 0);
		bool took = r < run.row && run.Took(r, c), offer = r == run.row && Open(run.row, prev, r, c), can = Open(run.row, prev, r, c);
		double x = TileX(r, c), z = TileZ(r, c), left = x - TILE_W * 0.5, top = z + TILE_H;
		from[i] = to[i] = bits.Size();
		let g = page.Flat(String.Format("graphics/rsqas/poster/RQPSF%s.png", took ? "C" : offer ? "G" : "D"), left, top, T_FRAME, TILE_W, TILE_H);
		if (!g) return;
		bits.Push(g);
		to[i] = bits.Size();
		String m = run.maps[i];
		if (!LevelInfo.MapExists(m)) return;
		let li = LevelInfo.FindLevelInfo(m);
		String name = li ? li.LookupLevelName() : m;
		let d = RSQAS_MapData.Read(m, skill);
		int pair = RSQAS_Poster.Hash(m .. name) % RSQAS_InkFont.PAIRS;
		g = page.Flat(String.Format("graphics/rsqas/poster/RQPSB%02d.png", pair), left, top, T_BACK, TILE_W, TILE_H);
		if (g) bits.Push(g);
		// what is written and drawn on it
		let ink = RSQAS_PosterInk.Get();
		cell[i] = ink ? ink.Take() : -1;
		if (cell[i] >= 0)
		{
			String tm = "", kl = "";
			if (took && run.rTics[r] >= 0)                  // a map won: its time and its kills
			{
				int sec = run.rTics[r] / 35;
				tm = String.Format("%d:%02d", sec / 60, sec % 60); kl = String.Format("%d/%d", run.rKills[r], run.rAll[r]);
			}
			RSQAS_Poster.Ink(ink.inkOf[cell[i]], d, name, m, RSQAS_InkFont.LIGHT[pair], tm, kl);
			g = page.Sheet("RSQAS_PosterSheet", cell[i], (left, z, T_INK), (left + TILE_W, z, T_INK), (0, 1, 0), TILE_H * page.stretch);
			if (g) bits.Push(g);
		}
		if (d.ok)
		{
			data[i] = d;
			double floorz = z + TILE_H * (1 - RSQAS_Poster.BAND / RSQAS_Poster.DOTSUP) + 0.2;
			g = RSQAS_Poster.Beast(page, RSQAS_Poster.Toughest(d), RSQAS_Poster.Tier(d.health), x, floorz, T_BEAST, TILE_W - 2.2, 14.4);
			if (g) bits.Push(g);
		}
		if (!took && !offer)
		{
			g = Actor.Spawn("RSQAS_PosterShade", page.At(left, top, T_SHADE), NO_REPLACE);
			if (g)
			{
				g.picnum = TexMan.CheckForTexture("textures/rsqas/RQAC10.png", TexMan.Type_Any);
				g.angle = page.facing; g.alpha = can ? 0.42 : 0.72;
				int tw, th; [tw, th] = TexMan.GetSize(g.picnum);
				g.scale = (TILE_W / max(1, tw), TILE_H / max(1, th));
				bits.Push(g);
			}
		}
		to[i] = bits.Size();
	}

	// a poster every third tic, then all of it is laid to rest
	void Step(RSQAS_Run run, int skill, int clock)
	{
		if (done || clock % 3) return;
		if (next < RSQAS_Run.COUNT) { Tile(run, skill); return; }
		done = true;
		for (int i = 0; i < bits.Size(); i++) RSQAS_Hologram.Rest(bits[i]);
		Console.Printf("RSQAS route map: %d posters, %d pieces", next, bits.Size());
	}
}
