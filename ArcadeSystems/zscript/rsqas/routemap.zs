// RSQ_ArcadeSystems -- THE ROUTE MAP (the owner's render 03, 2026-12-22 00:32: "work something like this into our break
// room"): a board on the wall (handboard.zs hangs it and feels the hands on it). All fifteen
// maps of the route as tiles on its tree, the first at the foot, the five last along the top, each with the map drawn
// from its own lines (roomart.zs reads them) and the health of its monsters added up:
//   gold       the maps played, and the way between them
//   white      the two on offer now, their maps in their lanes' colours
//   teal       the ones that can still be reached from here
//   dark       the ones this route has passed by
// The route is sorted (handler.zs BeginBuild), so further up and further right is harder. (It said GOAL, EASY and HARD until the
// owner, 2026-12-22: "what is this why does it say goal and easy and hard?", and then: take all of them off.)
// The tiles come up one after the other, a map read every few tics, so the room does not stop to read fifteen maps.
class RSQAS_RouteMap play
{
	const TILE_W = 50.0;
	const TILE_H = 31.0;
	const STEP_X = 58.0;
	const STEP_Z = 38.0;
	const HAND_NEAR = 3.0;
	const FOOT = 10.0;          // the first tile's foot over the floor
	RSQAS_Page page;
	Array<Actor> bits;
	int next, prev;
	bool done, hand;            // hand: the small one
	int from[15], to[15];       // each tile's pieces in `bits`
	RSQAS_MapData data[15];     // and its map as read (the hand's only, for its hologram)

	double TileX(int r, int c) { return (c - r * 0.5) * STEP_X; }
	double TileZ(int r) { return FOOT + r * STEP_Z; }

	// can place (r, c) still be reached, standing before row `row` with the last map in column `prev`?
	static bool Open(int row, int prev, int r, int c)
	{
		if (r < row) return false;
		if (row == 0) return true;
		return c >= prev && c <= prev + (r - row) + 1;
	}

	static RSQAS_RouteMap Stand(RSQAS_Run run, int prev, Vector3 foot, Vector2 to, double size = 1)
	{
		let m = new("RSQAS_RouteMap");
		Vector2 d = to - foot.xy; d /= d.Length();
		let p = new("RSQAS_Page");
		p.mid = foot; p.near = d; p.right = (-d.y, d.x); p.facing = atan2(d.y, d.x); p.size = size; p.eye = 0;
		m.hand = size < 1;
		if (m.hand) p.near = d * HAND_NEAR;     // (its layers stand as far apart as a line needs to be seen before a tile)
		 p.stretch = level.pixelstretch;
		m.page = p; m.prev = prev;
		m.bits.Push(p.Flat("graphics/rsqas/RQTBOARD.png", -152, 222, 0, 304, 220));
		String seed = String.Format("SEED %06d", run.seed);
		p.Text("ROUTE MAP", "A", 0.62, -146, 219, 1.2, m.bits);
		p.Text(seed, "A", 0.62, 146 - seed.Length() * 16 * 0.62, 219, 1.2, m.bits);
		// the ways between the places (lines are models, tiles are sprites, and the engine draws a sprite as if it stood a
		// little nearer than it does: a line must stand well before what it is drawn on)
		for (int r = 0; r + 1 < RSQAS_Run.ROWS; r++)
			for (int c = 0; c <= r; c++)
				for (int s = 0; s < 2; s++)
				{
					bool took = run.Took(r, c) && run.Took(r + 1, c + s);
					bool offer = r + 1 == run.row && c == prev;
					bool can = Open(run.row, prev, r + 1, c + s) && (r >= run.row ? Open(run.row, prev, r, c) : offer);
					m.bits.Push(p.Stroke(took ? 3 : offer ? 4 : can ? 5 : 6, m.TileX(r, c), m.TileZ(r) + TILE_H, m.TileX(r + 1, c + s), m.TileZ(r + 1), 2.6, took || offer ? 2.2 : 0.9));
				}
		return m;
	}

	void Tile(RSQAS_Run run, int skill)
	{
		Put(next++, run, skill);
	}
	// one map's tile, new or again
	void Put(int i, RSQAS_Run run, int skill)
	{
		int r = 0;
		while (RSQAS_Run.Index(r + 1, 0) <= i) r++;
		int c = i - RSQAS_Run.Index(r, 0);
		bool took = r < run.row && run.Took(r, c), offer = r == run.row && Open(run.row, prev, r, c), can = Open(run.row, prev, r, c);
		double x = TileX(r, c), z = TileZ(r);
		String fr = took ? "G" : offer ? "W" : can ? "C" : "T";
		from[i] = to[i] = bits.Size();
		bits.Push(page.Flat(String.Format("graphics/rsqas/RQTF%s.png", fr), x - TILE_W * 0.5, z + TILE_H, 1.2, TILE_W, TILE_H));
		String m = run.maps[i];
		if (!LevelInfo.MapExists(m)) return;
		let d = RSQAS_MapData.Read(m, skill);
		to[i] = bits.Size();
		if (!d.ok) return;
		if (hand) data[i] = d;
		if (took && run.rTics[r] >= 0)
		{
			// a map won: its time and its kills stand where its lines were
			int sec = run.rTics[r] / 35;
			String tm = String.Format("%d:%02d", sec / 60, sec % 60), kl = String.Format("%d/%d", run.rKills[r], run.rAll[r]);
			double s1 = min(0.46, 34.0 / (16 * tm.Length())), s2 = min(0.34, 34.0 / (16 * kl.Length()));
			page.Text(tm, "Y", s1, x + 6.5 - tm.Length() * 8.0 * s1, z + 27, 2.0, bits);
			page.Text(kl, "W", s2, x + 6.5 - kl.Length() * 8.0 * s2, z + 16.5, 2.0, bits);
			to[i] = bits.Size();
		}
		int colour = took ? 3 : offer ? (run.row == 0 ? 3 : c == prev ? 7 : 8) : can ? 5 : 6;
		if (!took || run.rTics[r] < 0) RSQAS_Plan.Draw(page, d, colour, x, z + 19.5, 4.0, TILE_W - 6, TILE_H - 11.5, (offer ? 0.8 : 0.65) * (hand ? 1.5 : 1), (offer ? 90 : took ? 70 : can ? 60 : 40) * (hand ? 6 : 10) / 10, bits, true);
		to[i] = bits.Size();
		if ((!took && !can) || d.health <= 0) return;
		String hp = d.health >= 1000 ? String.Format("HP %dK", (d.health + 500) / 1000) : String.Format("HP %d", d.health);
		page.Text(hp, "W", 0.36, x - hp.Length() * 16 * 0.36 * 0.5, z + 6.9, 2.0, bits);
		to[i] = bits.Size();
	}

	// a tile every third tic, then all of it is laid to rest
	void Step(RSQAS_Run run, int skill, int clock)
	{
		if (done || clock % 3) return;
		if (next < RSQAS_Run.COUNT) { Tile(run, skill); return; }
		done = true;
		for (int i = 0; i < bits.Size(); i++) RSQAS_Hologram.Rest(bits[i]);
		Console.Printf("RSQAS route map: %d tiles, %d pieces", next, bits.Size());
	}
}
