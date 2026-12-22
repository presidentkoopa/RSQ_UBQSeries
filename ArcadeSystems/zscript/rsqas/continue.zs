// RSQ_ArcadeSystems -- THE CONTINUE SCREEN.
//
// The player dies on a ROUTE map: a second later (he has fallen) the words stand in the world in front of where he was
// looking when he died, low, where a fallen player's eyes are:
//     CONTINUE? 9          the thin big letters; the digit counts 9 to 0, one a second
//     ___________          one white rule
//     PRESS FIRE           the thin small letters
// He comes back the game's own way (the map restarts) and the words go with the map. At 0 the words become GAME OVER,
// stand 4 seconds, the route is thrown away and the game goes to the title.
//
// Nothing blinks, nothing shakes, the camera is never moved. Monsters, gold, XP and Rank are not touched.
// A straight map (no route, or not the route's map) shows nothing. In a net game this handler does nothing at all.
// The card is never read here: "is this a route map" is asked of RSQAS_Handler, which read it when the map loaded.

// One amber letter: the picture's shape filled with one colour.
class RSQAS_ContGlyph : RSQAS_Glyph
{
	Default { RenderStyle "Stencil"; }
}

// GAME OVER is on its way to the title: kept over the one map change between the route map and the room.
class RSQAS_ContinueOver : StaticEventHandler
{
	bool toTitle;
}

class RSQAS_Continue : EventHandler
{
	const APPEAR = 35;          // tics from the death to the words
	const SECOND = 35;          // tics a digit stands
	const FROM = 9;             // the first digit
	const OVER_HOLD = 35 * 4;   // tics GAME OVER stands
	const DIST = 160.0;         // how far in front of him the words stand (nearer if a wall is nearer)
	const NEAR = 40.0;          // never nearer than this
	const SC_BIG = 0.50;         // the big chunky letters' scale at DIST (32 pixels tall, 32 apart)
	const SC_SMALL = 0.50;       // the small chunky letters' scale at DIST (16 pixels tall, 16 apart)
	const SEG_S = 0.35;          // the seven-segment figures' scale (40 x 88 pixels)
	const TOP = 58.0;           // the figures' top over the floor, at DIST
	const RULE_Z = 23.0;        // the red line's top
	const RULE_H = 1.2;         // and its thickness
	const SMALL_Z = 18.0;       // the small line's top
	const EYE = 6.0;            // a fallen player's eyes over the floor: pulled in, the lines shrink toward this height

	enum EPhase { IDLE, FALLING, COUNTING, OVER, GONE, LEAVING };
	int phase, who, at, count;
	Array<Actor> words;         // everything standing now
	Actor digit;
	// where the words stand: the middle of the lines on the floor, the unit vector to the reader's right, the angle the
	// letters face, and the size (1 at DIST, less when a wall pulled them in)
	Vector3 mid; Vector2 right; double facing, size;
	double look;                // where he was looking when he died

	// the route handler's own verdict on this map (handler.zs WorldLoaded: card valid, PLAYING, this very map)
	bool OnRoute()
	{
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (!h || h.inRoom || !h.run || !h.run.valid) return false;
		return h.run.state == RSQAS_Run.PLAYING && h.run.Current() ~== level.MapName;
	}

	void Wipe()
	{
		for (int i = 0; i < words.Size(); i++) if (words[i]) words[i].Destroy();
		words.Clear();
		digit = null;
	}

	// how far the way is clear from `from` along `ang`, up to `want`
	double Reach(Actor mo, Vector3 from, double ang, double want)
	{
		FLineTraceData t;
		if (!mo.LineTrace(ang, want, 0, TRF_THRUACTORS | TRF_ABSPOSITION, from.z, from.x, from.y, t)) return want;
		return t.HitType == TRACE_HitNone ? want : min(want, t.Distance);
	}

	// one letter, its top left corner `x` to the reader's right of the middle and `z` over the floor
	Actor Put(TextureID tx, double x, double z, double sx, double sy, bool amber = false)
	{
		if (!tx.IsValid()) return null;
		Vector3 p = (mid.x + right.x * x * size, mid.y + right.y * x * size, mid.z + EYE + (z - EYE) * size);
		let g = Actor.Spawn(amber ? "RSQAS_ContGlyph" : "RSQAS_Glyph", p, NO_REPLACE);
		if (!g) return null;
		g.angle = facing;
		g.picnum = tx;
		g.scale = (sx * size, sy * size);
		if (amber) g.SetShade(Color(255, 176, 64));
		words.Push(g);
		return g;
	}

	// THE LOOK IS THE OWNER'S RENDER 06 (owner 2026-12-21 21:43: the renders are the look, not thin white letters):
	// CONTINUE? in the renders' chunky letters, pale yellow falling to red, and the count beside it in big red
	// seven-segment figures; a red line; PRESS FIRE in amber. Letters graphics/rsqas/RQCGnnn, RQCAnnn, the figures
	// RQC7n (tools/arcade/gen_art.py chunky()). The map of where he fell and the route tree of render 06 are not built.
	static TextureID Letter(int ch, String font)
	{
		return TexMan.CheckForTexture(String.Format("RQC%s%03d", font, ch), TexMan.Type_Any);
	}
	static TextureID Seg(int d) { return TexMan.CheckForTexture(String.Format("RQC7%d", clamp(d, 0, 9)), TexMan.Type_Any); }

	// a line of the chunky letters, its left end at x and its top at z. font "G" the big ones (32 apart), else the small
	// ones (16 apart). Returns the x after its last letter.
	double Line(String s, double x, double z, String font, double sc)
	{
		double a = (font == "G") ? 32.0 : 16.0;
		int n = s.Length();
		for (int i = 0; i < n; i++)
		{
			int ch = s.ByteAt(i);
			if (ch != 32) Put(Letter(ch, font), x + i * a * sc, z, sc, sc);
		}
		return x + n * a * sc;
	}
	static double Width(String s, String font, double sc) { return s.Length() * ((font == "G") ? 32.0 : 16.0) * sc; }

	// where the words go: in front of where he looked as he died, from where he lies now, pulled in if a wall is nearer (the line's two ends are
	// tried as well as its middle, so that it does not run into the side of a corridor)
	void Place(PlayerPawn mo)
	{
		double a = look;
		Vector3 eye = (mo.pos.x, mo.pos.y, mo.floorz + 32);
		double half = 100.0;
		double spread = atan2(half, DIST);
		double d = Reach(mo, eye, a, DIST + 8) - 8;
		for (int s = -1; s <= 1; s += 2)
		{
			double e = Reach(mo, eye, a + s * spread, (DIST + 8) / cos(spread)) * cos(spread) - 8;
			if (e < d) d = e;
		}
		d = clamp(d, NEAR, DIST);
		size = d / DIST;
		facing = a + 180;
		right = (cos(a - 90), sin(a - 90));
		mid = (mo.pos.x + cos(a) * d, mo.pos.y + sin(a) * d, mo.floorz);
	}

	void ShowCount()
	{
		Wipe();
		// CONTINUE? and two figures, centred together: 144 + 12 + 14 + 3 + 14
		double x = Line("CONTINUE?", -93.5, TOP - 8, "G", SC_BIG);
		Put(Seg(0), x + 12, TOP, SEG_S, SEG_S);
		digit = Put(Seg(count), x + 12 + 40 * SEG_S + 3, TOP, SEG_S, SEG_S);
		Put(TexMan.CheckForTexture("RQAC02", TexMan.Type_Any), -93.5, RULE_Z, 187.0 / 64.0, RULE_H / 16.0);
		Line("PRESS FIRE", -Width("PRESS FIRE", "A", SC_SMALL) * 0.5, SMALL_Z, "A", SC_SMALL);
	}

	override void WorldLoaded(WorldEvent e)
	{
		// a save made while the words stood brings them and this handler's state back as they were; anything else starts clean
		if (e.IsSaveGame) return;
		phase = IDLE; words.Clear(); digit = null;
		// the room after GAME OVER: nothing is built or offered, the game goes on to the title
		let st = RSQAS_ContinueOver(StaticEventHandler.Find("RSQAS_ContinueOver"));
		if (!st || !st.toTitle) return;
		st.toTitle = false;
		if (!RSQAS_Handler.IsRoom(level.MapName)) return;
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (h) { h.building = false; h.leaving = true; }
		phase = LEAVING;    // (an exit asked for while the map is still loading is not taken: the first tic asks)
	}

	override void PlayerDied(PlayerEvent e)
	{
		if (multiplayer || phase != IDLE) return;
		if (!OnRoute()) return;
		who = e.PlayerNumber;
		look = players[who].mo ? players[who].mo.angle : 0;
		phase = FALLING;
		at = level.maptime + APPEAR;
		Console.Printf("RSQAS continue: the player fell on route map %s", level.MapName);
	}

	override void WorldTick()
	{
		if (phase == IDLE || phase == GONE || multiplayer) return;
		if (phase == LEAVING)
		{
			phase = GONE;
			Console.Printf("RSQAS continue: %s is left for the title", level.MapName);
			level.ExitLevel(0, false);
			return;
		}
		let mo = players[who].mo;
		// up again without a map restart (a resurrection): the words go, and a later death counts afresh
		if (!mo || mo.health > 0 || players[who].playerstate != PST_DEAD)
		{
			if (phase != OVER) { Wipe(); phase = IDLE; Console.Printf("RSQAS continue: the player is up again, the words are gone"); return; }
		}
		if (level.maptime < at) return;
		if (phase == FALLING)
		{
			if (!mo) { phase = IDLE; return; }
			Place(mo);
			count = FROM;
			ShowCount();
			phase = COUNTING;
			at = level.maptime + SECOND;
			Console.Printf("RSQAS continue: CONTINUE? %d (%.0f units ahead, size %.2f)", count, DIST * size, size);
		}
		else if (phase == COUNTING)
		{
			if (count > 0)
			{
				count--;
				if (digit) digit.picnum = Seg(count); else ShowCount();
				at = level.maptime + SECOND;
				Console.Printf("RSQAS continue: CONTINUE? %d", count);
				return;
			}
			Wipe();
			Line("GAME OVER", -Width("GAME OVER", "G", 0.62) * 0.5, TOP, "G", 0.62);
			phase = OVER;
			at = level.maptime + OVER_HOLD;
			Console.Printf("RSQAS continue: GAME OVER");
		}
		else if (phase == OVER)
		{
			phase = GONE;
			// the route is thrown away, as "netevent rsqas_new" does. The route handler forgets it too, so that its
			// WorldUnloaded does not write this map back onto the card as a cleared one.
			RSQAS_Run.Clear();
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			if (h) h.run = null;
			// TO THE TITLE, by the room. The room's way out is the title (MAPINFO: next = "EndTitle", no tally, no story
			// text); a pack's map sent straight there shows the pack's story text for its cluster first, and
			// level.StartIntermission does nothing on this engine (rig 2026-12-21). So: to the room of this map's cluster
			// (the same cluster: no text), and the room is left for the title on its first tic (WorldLoaded below).
			let st = RSQAS_ContinueOver(StaticEventHandler.Find("RSQAS_ContinueOver"));
			if (st) st.toTitle = true;
			String room = RSQAS_Handler.RoomFor(level.cluster);
			Console.Printf("RSQAS continue: the route is thrown away; to the title by %s", room);
			level.ChangeLevel(room, 0, CHANGELEVEL_NOINTERMISSION);
		}
	}
}
