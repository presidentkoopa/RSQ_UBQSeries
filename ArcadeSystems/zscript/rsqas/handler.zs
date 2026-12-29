// RSQ_ArcadeSystems -- STAGE 1: walk a route.
//
// THE ROUTE IS OPT-IN (owner 2026-12-21: "many players just want to play a mapset straight through"). This handler
// touches a map only when the card says that this very map is the one the run is playing. Any other map (a new game on
// MAP01, a save, a warp) is left exactly as the pack made it, and the card is left alone too.
//
// ON A ROUTE MAP (WorldLoaded): Level.NextMap and Level.NextSecretMap are pointed at the room, the copy whose cluster is
// this map's (maps RSQAR00 to RSQAR12, tools/arcade/mkroom.py; MAPINFO.txt: the handoff's trap 1). Every kind of exit
// then leads there (rig 2026-12-21: Exit_Normal, Exit_Secret, ExitLevel, SecretExitLevel, the map's own exit line, a
// killed BossBrain; Teleport_NewMap goes where the map says, and such maps are rare).
//
// IN THE ROOM: the two lanes off the north wall are the two maps of the next row, the easier on the left (green), the
// harder on the right (red). Each lane has the map's board beside it, and runs into darkness: walking into the dark picks it. With no run on the card, or a finished one, a new route is built first: the loaded maps are
// drawn by the seed, a few counted each tic (roomart.zs RSQAS_MapData), the fifteen kept sorted from the least health to the most.
// ONE LETTER OF THE ROOM'S BOARDS. The series' Score Small letters (Visual Rewards' QWSW, the letters the Tutorial's
// boards are drawn in), a letter an actor, standing flat against its board at full brightness. The boards themselves
// are wall textures (tools/arcade/gen_art.py); only what changes from stage to stage is made of these. A real sprite
// name on purpose (an actor on TNT1 is thrown out before the renderer looks at it); the letter is its picnum.
class RSQAS_Glyph : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+WALLSPRITE
		+BRIGHT
	}
	States
	{
	Spawn:
		BAL1 A -1;
		Stop;
	}
}

// A SHEET OF DARK across a lane. The lanes fade to darkness by their light, but RSQ Glow In The Dark lights dark rooms'
// walls all the more, so the dark is also laid in the air: a row of these thin black sheets, each letting most of what
// is behind it through, ends in black whatever the walls do.
class RSQAS_Dark : RSQAS_Glyph
{
	Default
	{
		-BRIGHT
		RenderStyle "Translucent";
		Alpha 0.38;
	}
}

class RSQAS_DarkFlat : RSQAS_Dark { Default { -WALLSPRITE +FLATSPRITE } }

class RSQAS_Handler : EventHandler
{
	const ROOM = "RSQAR";
	const ROOMS = 13;
	const SAMPLE = 60;          // maps read for one route
	const PER_TIC = 3;          // of them a tic (a UDMF map's text is slow to read in script)
	const END_WAIT = 35 * 18;    // the finished route's tally and ranking stay this long, then the staff roll plays
	// THE ROOM (tools/arcade/mkroom.py): the two lanes' boxes and the three boards in the hall's north wall (y 256)
	const LANE_L0 = -400.0; const LANE_L1 = -208.0;
	const LANE_R0 = 208.0;  const LANE_R1 = 400.0;
	const HALL_X = 96.0;        // the hidden hall between them, this far each side of the middle
	const LANE_Y = 272.0;       // past the mouth: the lane's board goes white
	const LANE_GO = 560.0;      // into the dark: the choice is made (owner 2026-12-21 19:42: walking in takes you)
	const BOARD_Y = 256.5;      // in the boards' recess (its back is y 257)
	const BOARD_LX = -116.0; const BOARD_RX = 116.0;    // the lane boards' middles; each is 160 wide, 64..144 up
	const BOARD_W = 146.0;      // the widest a line may be on one
	Array<Actor> signHead, signLeft, signRight;
	// THE WORDS TYPE THEMSELVES IN (the handoff's rule for every arcade screen: letters land one at a time, nothing
	// blinks): a line's letters are made hidden and shown TYPE_RATE a tic, in the order they were made
	const TYPE_RATE = 2;
	Array<Actor> typing;
	Actor cursor;               // the solid block that rides the typing (letter 127); it does not blink, it leaves
	// THE NUMBERS ARE ALIVE (the handoff's rule): a lane's ENEMY and HP figures race, then lock one digit at a time from
	// the left. num*: the true line, how many of its digits are locked, and the letters now on the board.
	const LOCK_EVERY = 5;       // tics between one digit locking and the next
	const RACE_EVERY = 2;       // tics between two changes of the racing digits
	String numLeft, numRight;
	int lockLeft, lockRight, numStart;
	Array<Actor> numL, numR;
	int signPick;               // the lane whose sign is white now (-1 none)
	bool typeNext;              // the lines made now type themselves in (a new stage), or stand at once (a colour change)

	// the room's state, play side
	bool inRoom;
	RSQAS_Run run;
	int prevCol;                // the column of the map just played (the offer is prevCol and prevCol + 1)
	bool resume;                // the card said PLAYING: both alcoves go back to that map
	bool building;
	RSQAS_Pass pass;            // the password this route is built from (pass.zs)
	Array<String> cand;         // maps still to read
	Array<String> gotNm;        // maps read and kept
	Array<int> gotMon;
	Array<int> gotHp;
	int toRead, seedNow, rng;
	int endTic;
	bool leaving;
	bool wallDown;              // ROUTE-2 (code read 2026-12-24): the wall the boards hang on has gone down in this visit (secret.zs Lower), whoever's route it is now
	// what the overlay shows (written in play, read in ui)
	String uHead, uSub, uLeft1, uLeft2, uLeft3, uRight1, uRight2, uRight3;
	int uPick;                  // -1 none, 0 left, 1 right: the alcove being stood in

	static clearscope bool IsRoom(String m) { return m.Left(5) ~== ROOM; }

	static clearscope String RoomFor(int cluster)
	{
		String j = String.Format("%s%02d", ROOM, cluster);
		return (cluster >= 0 && cluster < ROOMS && LevelInfo.MapExists(j)) ? j : String.Format("%s00", ROOM);
	}

	// ---- the route's own dice: the same seed draws the same route on every machine
	int Dice(int n)
	{
		rng = (rng * 1103515245 + 12345) & 0x7fffffff;
		return n > 0 ? (rng >> 8) % n : 0;
	}

	// a loaded map's monsters and their health, (-1, 0) when it cannot be read or nothing stands in it. Counted by this mod's own
	// reader (roomart.zs) since 2026-12-22: it asked RSQ Miniboss, whose shipped pack does not know the question, and so every
	// route there was in the order drawn, not from easy to hard. The same skill is always counted, so a seed is one route.
	// The third answer: it holds a Boss Brain or its shooters, so its own monsters say nothing about how hard it is.
	static int, int, bool Scan(String m, int skill = 4)
	{
		let d = RSQAS_MapData.Read(m, skill, true);
		int n = d.tnum.Size();
		if (n == 0) return -1, 0, false;
		bool brain = false;
		// A BOSS MAP, whoever made it (owner 2026-12-23 03:35: "bad habit of seeding the boss map first since the mosnter count is low"): a Boss Brain, or a Cyberdemon
		// or a Spider Mastermind that is half of all the health in it, or one that stands where the games put theirs and is nearly empty
		int big = 0;
		for (int i = 0; i < n; i++)
		{
			if (RSQAS_Game.Brain(d.tnum[i])) brain = true;
			big += RSQAS_Game.Boss(d.tnum[i]);
		}
		if (big * 2 >= max(1, d.health)) brain = brain || big > 0;
		if (d.monsters < 40 && BossSlot(m)) brain = true;
		if (d.monsters == 0) return n >= 20 ? 1 : 0, n * 30, brain;    // another game's monsters have numbers of their own: a guess by its size
		return d.monsters, d.health, brain;
	}

	// ---- THE GAMES' OWN MAPS (owner 2026-12-22 23:32: "with stock maps the easy path stars on the boss map becasue of monster count, so
	// we need a solution for stock doom 1 and doom 2, tnt, plutonia. the real reward and path comes from non stock mapsets, really").
	// A boss map holds few monsters, so by health alone it came first. Now: a boss map, and any map with a Boss Brain, comes after all
	// others; the games' other maps also count by their place in the game; and they fill a route only where map packs do not.
	static clearscope bool IsStock(String m)
	{
		if (Wads.CheckNumForFullName(String.Format("maps/%s.wad", m)) >= 0) return false;
		int l = Wads.CheckNumForName(m, Wads.ns_global);
		if (l < 0) return false;
		String f = Wads.GetContainerName(Wads.GetLumpContainer(l));
		f = f.MakeLower();
		f.Replace(String.Format("%c", 92), "/");
		int cut = f.RightIndexOf("/");
		if (cut >= 0) f = f.Mid(cut + 1);
		static const String own[] = { "doom.wad", "doom1.wad", "doomu.wad", "doombfg.wad", "bfgdoom.wad", "doom2.wad", "doom2f.wad", "doom2bfg.wad", "bfgdoom2.wad", "tnt.wad", "plutonia.wad", "heretic.wad", "heretic1.wad", "hereticsr.wad", "hexen.wad", "hexdd.wad" };
		for (int i = 0; i < own.Size(); i++) if (f == own[i]) return true;
		return false;
	}
	// E1M8, MAP07, MAP30: where a pack made for the game puts its boss as well
	static clearscope bool BossSlot(String m)
	{
		m = m.MakeUpper();
		if ((m == "MAP07" || m == "MAP30") && !RSQAS_Game.Which()) return true;
		return m.Length() == 4 && m.ByteAt(0) == 69 && m.ByteAt(2) == 77 && m.ByteAt(3) == 56;
	}
	const THIN = 15;            // fewer monsters than this is no map to begin a route on
	const LAST = 10000000;      // more health than any map has
	// what a map is sorted by
	static clearscope int Rank(String m, int health, bool brain)
	{
		m = m.MakeUpper();
		if (IsStock(m))
		{
			int place = 16;
			if (m.Length() == 4 && m.ByteAt(0) == 69 && m.ByteAt(2) == 77)          // E1M1: an episode begins easy again
			{
				int e = m.ByteAt(1) - 48, k = m.ByteAt(3) - 48;
				if (k == 8) return LAST + e * 100000;
				place = k == 9 ? 18 + e * 2 : k * 3 + e * 2;
			}
			else if (m.ByteAt(0) == 77 && m.ByteAt(1) == 65 && m.ByteAt(2) == 80)
			{
				place = m.Mid(3).ToInt(10);
				if ((place == 7 || place == 30) && !RSQAS_Game.Which()) return LAST + place * 10000;
				if (place > 30) place = 20;                                         // the two secret ones are met halfway
			}
			health = int(health * (0.4 + 0.04 * place));
		}
		return brain ? LAST + min(health, 900000) : health;
	}

	// ---- A NEW ROUTE
	// every loaded map a route may hold
	static clearscope void MapList(out Array<String> all)
	{
		int n = LevelInfo.GetLevelInfoCount();
		for (int i = 0; i < n; i++)
		{
			let li = LevelInfo.GetLevelInfo(i);
			if (!li) continue;
			String m = li.MapName.MakeUpper();
			if (all.Find(m) < all.Size() || !RSQAS_Names.Counts(m)) continue;
			all.Push(m);
		}
		// by name, not by load order: two players with the same maps get the same route from the same seed (pass.zs)
		for (int i = 1; i < all.Size(); i++)
		{
			String m = all[i];
			int j = i - 1;
			while (j >= 0 && m < all[j]) { all[j + 1] = all[j]; j--; }
			all[j + 1] = m;
		}
	}

	// EVERY SECRET MAP LOADED (owner 2026-12-23 06:48: "they are put on the hidden path where they are sent to up to X secret maps of however many wads"): a map that
	// another one's secret exit leads to, and no ordinary map's ordinary exit
	static clearscope void SecretMaps(out Array<String> hid)
	{
		Array<String> nm, nx;
		int n = LevelInfo.GetLevelInfoCount();
		for (int i = 0; i < n; i++)
		{
			let li = LevelInfo.GetLevelInfo(i);
			if (!li || !RSQAS_Names.Counts(li.MapName)) continue;
			String a = li.MapName.MakeUpper(), b = li.NextMap.MakeUpper(), s = li.NextSecretMap.MakeUpper();
			nm.Push(a); nx.Push(b);
			if (s != "" && s != b && s != a && hid.Find(s) == hid.Size() && RSQAS_Names.Counts(s)) hid.Push(s);
		}
		Array<String> plain;
		for (int i = 0; i < nm.Size(); i++) if (nx[i] != nm[i] && hid.Find(nm[i]) == hid.Size() && hid.Find(nx[i]) < hid.Size() && plain.Find(nx[i]) == plain.Size()) plain.Push(nx[i]);
		for (int i = 0; i < plain.Size(); i++) hid.Delete(hid.Find(plain[i]));
	}

	// fresh: a new draw even if a seed is set (the board was punched to pieces)
	void BeginBuild(bool fresh = false)
	{
		building = true;
		cand.Clear(); gotNm.Clear(); gotMon.Clear(); gotHp.Clear();
		let sc = CVar.FindCVar("rsqas_seed");
		// THE NEXT BOARD OF A LONG RUN (run.zs): the run goes on, only its maps are new. The board punched to pieces: the same board again, by another seed
		next = run && run.valid && (run.state == RSQAS_Run.NEXT || fresh && run.board > 0) ? run : null;
		boardNow = next ? next.board : 0;
		seedNow = next && !fresh ? next.seed : sc && !fresh ? sc.GetInt() : 0;
		if (pass) seedNow = pass.seed;
		if (seedNow <= 0) seedNow = Random[rsqasseed](1, 999999);
		rng = seedNow;
		Array<String> all;
		MapList(all);
		// the secret maps are the hidden path's: on a route they are met no other way, unless there are too few maps without them
		Array<String> hid;
		SecretMaps(hid);
		if (int(all.Size()) - int(hid.Size()) >= RSQAS_Run.COUNT) for (int i = 0; i < hid.Size(); i++) { int k = all.Find(hid[i]); if (k < all.Size()) all.Delete(k); }
		// EVERY MAP IN ONE LINE, by the seed: the map packs' maps first, each shuffled, then the games' own. A board reads the next stretch of it: so nothing comes twice before all of it has
		// been read, and a password's board is the same board for whoever types it. The stretch is a quarter of what is loaded, SAMPLE at most
		Array<String> packs, stock;
		for (int i = 0; i < all.Size(); i++) { if (IsStock(all[i])) stock.Push(all[i]); else packs.Push(all[i]); }
		Array<String> way;
		Draw(packs, way); Draw(stock, way);
		int n = way.Size(), take = min(n, clamp(n / 4, 20, SAMPLE));
		cand.Clear();
		for (int i = take - 1; i >= 0; i--) cand.Push(way[(boardNow * take + i) % n]);
		rng = (seedNow + boardNow * 7919) & 0x7fffffff;
		toRead = cand.Size();
		Console.Printf("RSQAS route: seed %d, board %d, %d maps loaded, reading %d", seedNow, boardNow + 1, all.Size(), toRead);
	}
	RSQAS_Run next; int boardNow;

	void Draw(Array<String> from, out Array<String> way)
	{
		for (int i = 0; i < from.Size(); i++)
		{
			int k = i + Dice(from.Size() - i);
			String t = from[i]; from[i] = from[k]; from[k] = t;
			way.Push(from[i]);
		}
	}

	void BuildStep()
	{
		for (int k = 0; k < PER_TIC && cand.Size() > 0; k++)
		{
			String m = cand[cand.Size() - 1];
			cand.Pop();
			int c, h; bool brain;
			[c, h, brain] = Scan(m);
			if (c <= 0 && !brain) continue;               // empty, or not readable: not a map for a route
			gotNm.Push(m); gotMon.Push(c); gotHp.Push(Rank(m, h, brain));
		}
		uHead = "PLEASE WAIT";
		uSub = String.Format("MAP CHECK %02d/%02d", toRead - cand.Size(), toRead);
		if ((toRead - cand.Size()) % 9 == 0 || cand.Size() == 0) { uLeft1 = ""; uLeft2 = ""; uLeft3 = ""; uRight1 = ""; uRight2 = ""; uRight3 = ""; Signs(); }
		if (cand.Size() > 0) return;
		building = false;
		if (gotNm.Size() == 0)
		{
			uHead = "NO MAPS";
			uSub = "LOAD A MAP PACK";
			Signs();
			Console.Printf("RSQAS route: no map with monsters could be read");
			return;
		}
		// the fifteen: drawn by the seed (a short list is used round and round), then from the least health to the most
		Array<int> pick;
		int have = gotNm.Size();
		Array<int> order;
		for (int half = 0; half < 2; half++)            // the map packs' first, then the games' own, each shuffled
		{
			int from = order.Size();
			for (int i = 0; i < have; i++) if (IsStock(gotNm[i]) == (half == 1)) order.Push(i);
			for (int i = from; i < order.Size(); i++) { int k = i + Dice(order.Size() - i); int t = order[i]; order[i] = order[k]; order[k] = t; }
		}
		// at most five boss maps, one for each end of the route: they are sorted last. Real maps before nearly empty ones; both only when nothing else is left
		int bosses = 0;
		for (int turn = 0; turn < 3; turn++)
			for (int i = 0; i < order.Size() && pick.Size() < RSQAS_Run.COUNT; i++)
			{
				int k = order[i];
				if (k < 0) continue;
				bool boss = gotHp[k] >= LAST, thin = !boss && gotMon[k] < THIN;
				if (turn < 2 && boss && bosses >= RSQAS_Run.ROWS) continue;
				if (turn < 1 && thin) continue;
				if (boss) bosses++;
				pick.Push(k); order[i] = -1;
			}
		int own = pick.Size();
		for (int i = 0; own > 0 && pick.Size() < RSQAS_Run.COUNT; i++) pick.Push(pick[i % own]);          // (too few maps: round and round)
		for (int i = 1; i < pick.Size(); i++)
			for (int j = i; j > 0 && gotHp[pick[j]] < gotHp[pick[j - 1]]; j--) { int t = pick[j]; pick[j] = pick[j - 1]; pick[j - 1] = t; }
		run = new("RSQAS_Run");
		for (int i = 0; i < RSQAS_Run.ROWS; i++) { run.path[i] = -1; run.rTics[i] = -1; }        // (nothing taken yet: the board showed a gold way up its left side)
		run.held = RSQAS_Run.STARTWITH;
		run.valid = true; run.seed = seedNow; run.row = 0; run.col = 0; run.state = RSQAS_Run.CHOOSING;
		for (int i = 0; i < pick.Size(); i++) run.maps.Push(gotNm[pick[i]]);
		run.board = boardNow;
		if (next)                   // the run goes on: all but its maps and its way through them
		{
			run.tKills = next.tKills; run.tTics = next.tTics; run.tCont = next.tCont; run.tScore = next.tScore; run.held = next.held; run.bought = next.bought; run.woke = next.woke;
			run.tint = next.tint; run.top = next.top;
			if (next.state == RSQAS_Run.NEXT) run.found = next.found;             // (what he found on the last map: the question ball)
			next = null;
		}
		prevCol = 0; resume = false;
		pass = null;                // (a password is its seed: the route begins as any other does. pass.zs)
		run.Save();
		String hps = ""; for (int i = 0; i < pick.Size(); i++) hps.AppendFormat(" %s %d", gotNm[pick[i]], gotHp[pick[i]]);
		Console.Printf("RSQAS route built: seed %d, %d maps kept of %d read:%s", seedNow, have, toRead, hps);
		Offer();
	}

	// ---- THE LANES' DARK: sheets across each lane from where the light has gone to its end
	void Darken()
	{
		TextureID black = TexMan.CheckForTexture("RQAC10", TexMan.Type_Any);
		if (!black.IsValid()) return;
		for (int s = 0; s < 3; s++)                     // (the third: the rainbow hall, behind its wall)
		{
			double x0 = s == 0 ? LANE_L0 - 40 : s == 1 ? LANE_R0 - 40 : -HALL_X - 48, x1 = s == 0 ? LANE_L1 + 40 : s == 1 ? LANE_R1 + 40 : HALL_X + 48;
			for (double y = LANE_GO + 180; y < 1020; y += 40)             // (the frames go on turning beyond the place where he is taken)
			{
				let d = Actor.Spawn("RSQAS_Dark", (x0, y, 171), NO_REPLACE);
				if (!d) continue;
				d.angle = 270;
				d.picnum = black;
				d.scale = ((x1 - x0) / 64.0, 240.0 / 16.0);
			}
		}
	}

	// ---- THE BOARDS' WORDS
	// a line of letters centred on x, its top at z, in one of the four colours (W white, G green, R red, Y gold); `size`
	// is the letters' height in map units (the art is 28 pixels tall), shrunk if the line is wider than `fit`
	void Sign(out Array<Actor> into, String txt, double cx, double z, double size, String set, double fit)
	{
		txt = txt.MakeUpper();
		Array<TextureID> tx; Array<double> wd; Array<int> cs;
		double total = 0;
		for (int i = 0; i < txt.Length(); i++)
		{
			int ch = txt.ByteAt(i);
			TextureID t;
			double w = 14;
			if (ch > 32 && ch <= 96)
			{
				t = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQA%s%03d.png", set, ch), TexMan.Type_Any);
				if (t.IsValid()) { int tw, th; [tw, th] = TexMan.GetSize(t); w = tw + 1; }
			}
			tx.Push(t); wd.Push(w); cs.Push(ch); total += w;
		}
		if (total <= 0) return;
		double scale = size / 28.0;
		if (fit > 0 && total * scale > fit) scale = fit / total;
		double x = cx - total * scale * 0.5;
		for (int i = 0; i < tx.Size(); i++)
		{
			if (tx[i].IsValid() && inkTo)
			{
				// painted into the board's page: the letter's rectangles, its face and the shade under it, in the set's two colors (signfont.zs)
				if (RSQAS_SignFont.Has(cs[i]))
				{
					int face = set == "G" ? 0x40FF80 : set == "R" ? 0xFF6030 : set == "Y" ? 0xFFD040 : 0xFFFFFF, shade = set == "G" ? 0x104221 : set == "R" ? 0x42180C : set == "Y" ? 0x423510 : 0x424242;
					double dx = 1024 / inkWide * scale, dz = 640 / 80.0 * scale, px = (x - inkLeft) * 1024 / inkWide, pz = (144 - z) * 640 / 80.0;
					int f = RSQAS_SignFont.FROM[cs[i] - 33], m = RSQAS_SignFont.MANY[cs[i] - 33];
					for (int k = f; k < f + m; k++)
					{
						int r = RSQAS_SignFont.CUTS[k];
						inkTo.Box(px + (r & 31) * dx, pz + ((r >> 5) & 31) * dz, (((r >> 10) & 31) + 1) * dx, (((r >> 15) & 31) + 1) * dz, (r >> 20) & 1 ? shade : face);
					}
				}
			}
			else if (tx[i].IsValid())
			{
				let g = Actor.Spawn("RSQAS_Glyph", (x, BOARD_Y, z), NO_REPLACE);
				if (g)
				{
					g.angle = 270; g.picnum = tx[i]; g.scale = (scale, scale);
					into.Push(g);
					if (typeNext) { g.bInvisible = true; typing.Push(g); }
				}
			}
			x += wd[i] * scale;
		}
	}
	// A BOARD'S WORDS ARE ONE PICTURE (owner 2026-12-26: "these ones", of what the first painting had left; they were some eighty pictures, a letter each).
	// Paints(k, ..): from here on Sign() paints into board k's page (poster.zs Text 6 + k: 0 the head's, 1 the left one, 2 the right one) and makes no letters;
	// Hung() hangs the page's sheet in the board (64 to 144 up, `wide` across) and ends it. Words that type themselves in come in over a few tics; a board painted
	// anew (the lane he stands in goes white) is whole at once. Only the figures while they race are letters still (Numbers). Without the painter: letters, as before.
	RSQAS_InkPage inkTo; double inkLeft, inkWide;
	bool Paints(int k, double cx, double wide)
	{
		let ink = RSQAS_PosterInk.Get();
		inkTo = null;
		if (!ink) return false;
		inkTo = ink.Text(6 + k); inkLeft = cx - wide * 0.5; inkWide = wide;
		inkTo.whole = !typeNext;
		if (typeNext) inkTo.over = 24;
		return true;
	}
	void Hung(out Array<Actor> into, int k)
	{
		if (!inkTo) return;
		inkTo = null;
		let page = new("RSQAS_Page");
		page.mid = (inkLeft, BOARD_Y, 0); page.right = (1, 0); page.near = (0, -1); page.facing = 270; page.size = 1; page.eye = 0; page.stretch = level.pixelstretch;
		let g = page.Sheet("RSQAS_SignSheet", k, (0, 64, 0.2), (inkWide, 64, 0.2), (0, 1, 0), 80 * page.stretch);
		if (g) into.Push(g);
	}

	void Wipe(out Array<Actor> a) { for (int i = 0; i < a.Size(); i++) if (a[i]) a[i].Destroy(); a.Clear(); }

	// one lane's board: the map's name big, its lump name. (Its third line, the figures, is Numbers'.)
	void Board(out Array<Actor> into, double cx, String l1, String l2, String set, int k, String figures)
	{
		Wipe(into);
		Paints(k, cx, 160);
		Sign(into, l2, cx, 136, 16, set, BOARD_W);
		Sign(into, l1, cx, 113, 10, "W", BOARD_W);
		if (figures != "") Sign(into, figures, cx, 96, 11, set, BOARD_W);        // the figures, once they stand
		Hung(into, k);
	}

	// a figures line with its first `locked` digits true and the rest racing
	static String Raced(String txt, int locked)
	{
		String o = "";
		int seen = 0;
		for (int i = 0; i < txt.Length(); i++)
		{
			int ch = txt.ByteAt(i);
			if (ch >= 48 && ch <= 57) { o = o .. String.Format("%c", seen < locked ? ch : 48 + Random[rsqasfx](0, 9)); seen++; }
			else o = o .. String.Format("%c", ch);
		}
		return o;
	}

	static int Digits(String txt)
	{
		int n = 0;
		for (int i = 0; i < txt.Length(); i++) { int ch = txt.ByteAt(i); if (ch >= 48 && ch <= 57) n++; }
		return n;
	}

	void Numbers()
	{
		bool was = typeNext;
		typeNext = false;
		Wipe(numL); Wipe(numR);
		Sign(numL, Raced(numLeft, lockLeft), BOARD_LX, 96, 11, uPick == 0 ? "W" : "G", BOARD_W);
		Sign(numR, Raced(numRight, lockRight), BOARD_RX, 96, 11, uPick == 1 ? "W" : "R", BOARD_W);
		typeNext = was;
	}

	// the three boards from the u* lines. The board of the lane being stood in goes white.
	void Signs(bool type = true)
	{
		typing.Clear();
		typeNext = type;
		Wipe(signHead);
		if (wallDown || (run && run.open)) { Wipe(signLeft); Wipe(signRight); Wipe(numL); Wipe(numR); signPick = uPick; numLeft = ""; numRight = ""; return; }      // the wall they stand on is down (secret.zs)
		Array<String> hw; uHead.Split(hw, " ");
		// the narrow middle board (60 wide): the head's words one under another, the small line at the foot
		double hz = 136;
		Paints(0, 0, 64);
		for (int i = 0; i < hw.Size(); i++) { Sign(signHead, hw[i], 0, hz, 11, "Y", 50); hz -= 14; }
		Sign(signHead, uSub, 0, 84, 6, "W", 50);
		Hung(signHead, 0);
		signPick = uPick;
		if (type) { numLeft = uLeft3; numRight = uRight3; lockLeft = 0; lockRight = 0; numStart = level.maptime; }
		// figures that still race are letters (Numbers); once every one stands they are painted on their board with the rest
		bool race = lockLeft < Digits(numLeft) || lockRight < Digits(numRight);
		Board(signLeft, BOARD_LX, uLeft1, uLeft2, uPick == 0 ? "W" : "G", 1, race ? "" : numLeft);
		Board(signRight, BOARD_RX, uRight1, uRight2, uPick == 1 ? "W" : "R", 2, race ? "" : numRight);
		if (race) Numbers(); else { Wipe(numL); Wipe(numR); }
	}

	// ---- what the two alcoves hold
	String, String, String Card(String m)
	{
		let li = LevelInfo.FindLevelInfo(m);
		String nm = li ? li.LookupLevelName() : m;
		int c, h;
		[c, h] = Scan(m, RSQAS_RoomArt.SkillBit());
		String l3 = c > 0 ? String.Format("ENEMY %d  HP %d", c, h) : "";
		return m, nm.MakeUpper(), l3;
	}

	void Offer()
	{
		if (!run || !run.valid) return;
		String l = resume ? run.Current() : run.Offer(prevCol, false);
		String r = resume ? run.Current() : run.Offer(prevCol, true);
		uHead = String.Format("STAGE %s", run.Stages());
		uSub = String.Format("SEED %06d", run.seed);
		[uLeft1, uLeft2, uLeft3] = Card(l);
		[uRight1, uRight2, uRight3] = Card(r);
		Signs();
		Console.Printf("RSQAS room %s: stage %d of %d, left %s, right %s%s", level.MapName, run.Stage(), (run.board + 1) * RSQAS_Run.ROWS, l, r, resume ? " (resume)" : "");
	}

	// ROUTE-4 (code read 2026-12-24): the engine writes its config only when the game is closed in good order, and the card, the ranking and all the rest are in it.
	// So it is written here: on coming into the room, on leaving it (Go, GoHidden), at the tally (tally.zs) and at GAME OVER (continue.zs); each hidden in a change of map or a still board
	override void WorldLoaded(WorldEvent e) { Enter(false); if (inRoom) CVar.SaveConfig(); }

	// a map begins; or, `loaded`, a saved one comes back (RSQAS_Loaded below)
	void Enter(bool loaded)
	{
		inRoom = IsRoom(level.MapName);
		uPick = -1;
		let kr = RSQAS_KeyRoom(EventHandler.Find("RSQAS_KeyRoom"));
		if (!loaded && kr && kr.on) { inRoom = false; run = null; building = false; return; }          // he is at the keyboard: no room is laid out, and the card is not touched (keyroom.zs)
		// ROUTE-3, GOLD-2 (code read 2026-12-24): IS THIS GAME ON THE ROUTE AT ALL? The card alone cannot say: an unfinished route's card names a map, and an ordinary
		// game that came to the same map was taken over. A game is on the route from the break room on; a loaded one if it was when it was saved (RSQAS_Loaded.route)
		let st = RSQAS_Loaded(StaticEventHandler.Find("RSQAS_Loaded"));
		bool ours = inRoom || RSQAS_Ambush.Here() || (loaded ? run && run.valid : !st || st.route);
		if (st) st.route = ours;
		// A SAVED GAME brings its own run back: what was saved with it is what the run card says from now on (memcard.zs)
		if (loaded && run && run.valid) run.Save();
		run = RSQAS_Run.Load();
		leaving = false; secretExit = false;
		if (RSQAS_Ambush.Here())                            // a random hallway on the way to the map he chose (ambush.zs): every way out leads on to it
		{
			if (run.valid && run.amb == 1 && run.state == RSQAS_Run.PLAYING) { level.NextMap = run.Current(); level.NextSecretMap = run.Current(); }
			else run = null;
			return;
		}
		if (inRoom && run.valid && run.amb == 1) { run.amb = 2; run.Save(); }
		if (!inRoom)
		{
			// a route map, and only that: the card says this map is being played (or was just left and is loaded again)
			if (ours && run.valid && (run.state == RSQAS_Run.PLAYING || run.state == RSQAS_Run.CLEARED) && run.Current() ~== level.MapName)
			{
				String j = RoomFor(level.cluster);
				level.NextMap = j;
				level.NextSecretMap = j;
				if (run.state != RSQAS_Run.PLAYING) { run.state = RSQAS_Run.PLAYING; run.Save(); }
				Console.Printf("RSQAS route map %s (stage %d of %d): exits lead to %s", level.MapName, run.row + 1, RSQAS_Run.ROWS, j);
			}
			else run = null;    // not ours: nothing is touched
			return;
		}
		// THE ROOM (a loaded one still has its lanes' dark)
		if (!loaded) Darken();
		let pw = CVar.FindCVar("rsqas_pass");
		if (!loaded && pw && pw.GetString() != "")
		{
			let p = RSQAS_Pass.Open(pw.GetString());
			pw.SetString("");
			if (p.good && p.sameMaps) { pass = p; RSQAS_Run.Clear(); run = RSQAS_Run.Load(); RSQAS_Rival.Set(p); }
		}
		// A MAP OF THE HIDDEN PATH is behind him: counted, and the next one waits in the rainbow hall; after the last the wall is shut and the route goes on
		if (run.valid && run.hOn)
		{
			if (run.state == RSQAS_Run.CLEARED)
			{
				run.tKills += run.pKills; run.tTics += run.pTics;
				if (run.pScore >= 0) run.tScore = run.pScore;
				run.pKills = 0; run.pTics = 0; run.pScore = 0; run.pAll = 0;
				// its own secret exit leads to one more
				if (run.found == 2 && run.OnPath())
				{
					let li = LevelInfo.FindLevelInfo(run.hMaps[run.hNext]);
					String more = li ? li.NextSecretMap.MakeUpper() : "";
					if (more != "" && !(more ~== li.NextMap) && !IsRoom(more) && LevelInfo.MapExists(more) && run.hMaps.Find(more) == run.hMaps.Size()) run.hMaps.Insert(run.hNext + 1, more);
				}
				run.hNext++;
			}
			run.found = 0; run.hOn = false;
			run.state = RSQAS_Run.CHOOSING;
			if (run.hNext >= run.hMaps.Size()) run.EndPath();
			run.Save();
			prevCol = run.col; resume = false;
			Offer();
			return;
		}
		if (run.valid && run.state == RSQAS_Run.CLEARED)
		{
			// the map just played is counted, and added to the route's totals (run.zs)
			run.tKills += run.pKills; run.tTics += run.pTics;
			run.rTics[run.row] = run.pTics; run.rKills[run.row] = run.pKills; run.rAll[run.row] = run.pAll;
			if (run.pScore >= 0) run.tScore = run.pScore;
			run.pKills = 0; run.pTics = 0; run.pScore = 0; run.pAll = 0;
			run.top = max(run.top, run.Tier(run.Stage()));
			if (run.row >= RSQAS_Run.ROWS - 1)
			{
				// THE BOARD IS WON: the next one is drawn at once, and the hall behind him is the way to stop (halls.zs, WorldTick below)
				if (!multiplayer) run.KeepBest();
				run.board++; run.row = 0; run.col = 0; run.amb = 0; run.state = RSQAS_Run.NEXT;
				for (int i = 0; i < RSQAS_Run.ROWS; i++) { run.path[i] = -1; run.rTics[i] = -1; }
				run.Save();
				Console.Printf("RSQAS board %d won: seed %d, %d maps beaten", run.board, run.seed, run.Beaten());
				BeginBuild();
				return;
			}
			prevCol = run.col;
			run.row++;
			run.state = RSQAS_Run.CHOOSING;
			run.Save();
			resume = false;
			Offer();
		}
		else if (run.valid && run.state == RSQAS_Run.CHOOSING) { prevCol = run.col; resume = false; Offer(); }
		else if (run.valid && run.state == RSQAS_Run.PLAYING) { resume = true; Offer(); }      // the game was closed in the map
		else BeginBuild();                                                                    // no run, or a finished one, or a board won and the next not drawn yet
	}

	override void WorldUnloaded(WorldEvent e)
	{
		// a route map left by its exit (the engine is going to the room): the room counts it when it loads. A death and
		// a restart come through here too, and the map's own WorldLoaded then puts PLAYING back.
		if (inRoom || !run || !run.valid || run.state != RSQAS_Run.PLAYING) return;
		if (!(run.Current() ~== level.MapName)) return;
		run.state = RSQAS_Run.CLEARED;
		// the map as it stood on leaving it, for the route's totals (run.zs): the room adds it when it finds the map won
		run.pKills = level.killed_monsters;
		run.pAll = level.total_monsters;
		run.pTics = level.maptime;
		run.pScore = ScoreNow();
		// what the question ball in the room will say (secret.zs)
		run.found = level.total_secrets > 0 && level.found_secrets >= level.total_secrets && !run.hOn ? 1 : secretExit ? 2 : 0;
		run.Save();
		if (run.found) Console.Printf("RSQAS hidden: %s left, found %d (1 every secret, 2 the secret exit)", level.MapName, run.found);
	}

	bool secretExit;            // the way out he took was the map's secret one (its line, special 244, Exit_Secret; a script's own is not seen)
	// ROUTE-5 (code read 2026-12-24): asked BEFORE the line does its work. The exit itself unloads the map (WorldUnloaded, above), and the engine tells of a line
	// "activated" only after that: the flag came too late, every time. Each line says it afresh, so an exit that was refused is forgotten at the next one
	override void WorldLinePreActivated(WorldEvent e)
	{
		secretExit = !inRoom && run && e.ActivatedLine && e.ActivatedLine.special == 244 && e.Thing && e.Thing.player;
		// HEXEN'S MAPS HAVE NO EXIT, only portals to one another (special 74, Teleport_NewMap): on a route map a portal is the way out
		if (!inRoom && run && run.valid && run.state == RSQAS_Run.PLAYING && RSQAS_Game.Which() == RSQAS_Game.HEXEN && e.ActivatedLine && e.ActivatedLine.special == 74 && e.Thing && e.Thing.player && e.Thing.health > 0)
		{
			e.ShouldActivate = false;
			level.ExitLevel(0, false);
		}
	}

	// RSQ Score's running total for the first player, asked by name; -1 without RSQ Score
	static int ScoreNow()
	{
		let it = ServiceIterator.Find("RS_ScoreService");
		Service sv = it ? it.Next() : null;
		if (!sv) return -1;
		for (int p = 0; p < MAXPLAYERS; p++) if (playeringame[p] && players[p].mo) return sv.GetInt("score", "", 0, 0, players[p].mo);
		return -1;
	}

	// ---- HE STOPS (owner 2026-12-24 08:09 and 08:17): a board is won, and he has walked down the turquoise hall into its dark. The run is over and won: he stands where he began, and
	// the tally, the ranking and the staff roll come as they always did (tally.zs)
	// HE IS TURNED ROUND. In a headset the way he looks is the headset's, and setting his angle does nothing to it (run of 2026-12-24: the tally stood behind him). The engine turns the whole
	// room about him only when a level begins or he is teleported (p_teleport.cpp, resetDoomYaw): so that is what this is, with no fog and no sound
	static void TurnHim(PlayerPawn mo, Vector3 at, double a)
	{
		if (!mo.Teleport(at, a, 0)) { mo.SetOrigin(at, false); mo.A_SetAngle(a); }
		mo.SetZ(mo.floorz); mo.vel = (0, 0, 0); mo.reactiontime = 0; mo.ClearInterpolation();
	}
	void Finish(PlayerPawn mo)
	{
		if (leaving || !run || !run.MayStop()) return;
		run.EndPath();
		run.state = RSQAS_Run.FINISHED;
		run.Save();
		CVar.SaveConfig();
		for (int i = 0; i < voids.Size(); i++) if (voids[i]) voids[i].Destroy();
		voids.Clear(); voidT = 0;
		let art = RSQAS_RoomArt(EventHandler.Find("RSQAS_RoomArt"));
		if (art) { if (art.hands) art.hands.TakeDown(); art.hands = null; art.Redo(); }
		let halls = RSQAS_Halls(EventHandler.Find("RSQAS_Halls"));
		if (halls) halls.Turn(false);
		uHead = "ROUTE CLEAR";
		uSub = String.Format("SEED %06d", run.seed);
		uLeft1 = ""; uLeft2 = ""; uLeft3 = ""; uRight1 = ""; uRight2 = ""; uRight3 = "";
		Signs();
		endTic = level.maptime + END_WAIT;
		TurnHim(mo, (0, -128, 0), 90);
		Console.Printf("RSQAS route clear: seed %d, %d maps beaten", run.seed, run.Beaten());
	}
	// THE MONSTERS' COLOR FOR THIS STAGE (run.zs Tier): asked of RSQ Miniboss, whose Rank writes it, and it is told to hold it there (no rise and no fall by fighting, while he is on a
	// route); without RSQ Miniboss, of RSQ Monsters itself. In the room it is the next map's, so the knife switch's lamp shows what is coming.
	void Paint()
	{
		if (!run || !run.valid || run.state == RSQAS_Run.FINISHED) return;
		int want = run.Tier(run.Stage());
		let s = RSQAS_SwitchToy.Ranker();
		if (s)
		{
			for (int k = 0; k < 13; k++) { int now = s.GetInt("rank.tier"); if (now < 1 || now == want) break; s.GetInt("rank.step", "", now < want ? 1 : -1); }
			s.GetInt("rank.hold", "", 1);
		}
		else { let c = RSQAS_SwitchToy.World(); if (c && c.GetInt() != want) c.SetInt(want); }
		Console.Printf("RSQAS color: stage %d, %s", run.Stage(), RSQAS_ArenaToy.ColorName(want));
	}
	int painted;                                 // the stage the color was last set for on this map

	// ---- NOTHING (owner 2026-12-24 08:17: "when we walk down our easy or hard and the darkness overtakes us, let's make sure there is a beat where the player sees nothing around
	// them. from there we roll our special stage chance"): past the end of the light the dark closes round him, four walls of it, over him and under him, and goes with him. Only his own
	// hands are there. Then the chance is thrown (Go: RSQAS_Ambush.Due), and he goes where it says, or to the map he chose.
	const CLOSES = 18; const BEAT = 62;          // tics till it is all round him, till he goes
	transient Array<Actor> voids; transient int voidT, voidWay, voidWho;          // voidWay: 0 the green hall, 1 the red, 2 the rainbow, 3 the turquoise. Once it closes it closes: a step back is still in it
	void Take(int who, int hall)
	{
		voidWho = who; voidWay = hall;
		let mo = players[who].mo;
		if (!Swallow(mo)) return;
		if (hall == 3) Finish(mo); else if (hall == 2) GoHidden(); else Go(hall == 1);
	}
	bool Swallow(PlayerPawn mo)                     // true: the beat is over
	{
		TextureID black = TexMan.CheckForTexture("RQAC10", TexMan.Type_Any);
		TextureID under = TexMan.CheckForTexture("graphics/rsqas/RQVOID.png", TexMan.Type_Any);
		if (!mo || !black.IsValid() || !under.IsValid()) return true;
		if (voids.Size() == 0)
		{
			for (int i = 0; i < 6; i++)
			{
				let d = Actor.Spawn(i < 4 ? "RSQAS_Dark" : "RSQAS_DarkFlat", mo.pos, NO_REPLACE);
				if (!d) continue;
				d.picnum = i < 4 ? black : under; d.alpha = 0; d.angle = i < 4 ? i * 90 : 0;
				d.scale = i < 4 ? (104 / 64.0, 190 / 16.0) : (2.0, 2.0);
				voids.Push(d);
			}
			voidT = 0;
		}
		voidT++;
		Vector3 c = mo.pos + mo.vel;
		for (int i = 0; i < voids.Size(); i++)
		{
			let d = voids[i];
			if (!d) continue;
			d.alpha = min(1.0, double(voidT) / CLOSES);
			if (i < 4)
			{
				double a = i * 90;               // it looks at him from the other side: its picture begins at its left and hangs down
				d.SetOrigin((c.xy - (cos(a), sin(a)) * 48 - (-sin(a), cos(a)) * 52, c.z + 140), true);
			}
			else d.SetOrigin((c.xy, i == 4 ? c.z + 0.6 : c.z + 118), true);
		}
		return voidT >= BEAT;
	}

	// into the rainbow hall's dark: the next map of the hidden path (secret.zs drew them)
	void GoHidden()
	{
		if (leaving || !run || !run.valid || !run.open || run.hNext >= run.hMaps.Size()) return;
		// ROUTE-1 (code read 2026-12-24): a map of the path that is not loaded any more is taken off it, before anything is given or written: the engine
		// cannot open it, and by then it has let go of this room. With none left the hall leads nowhere, and the green or the red one ends the path as always.
		bool less = false;
		while (run.hNext < run.hMaps.Size() && !LevelInfo.MapExists(run.hMaps[run.hNext]))
		{
			Console.Printf("RSQAS hidden: %s is not loaded any more", run.hMaps[run.hNext]);
			run.hMaps.Delete(run.hNext); less = true;
		}
		if (less) run.Save();
		if (run.hNext >= run.hMaps.Size()) return;
		RSQAS_StoneToy.Leaving();
		RSQAS_GadgetToy.Leaving();
		run.hOn = true; run.state = RSQAS_Run.PLAYING;
		run.Save();
		String m = run.Current();
		leaving = true;
		int fl = CHANGELEVEL_NOINTERMISSION;
		let ps = CVar.FindCVar("rsqas_pistolstart");
		if (ps && ps.GetBool()) fl |= CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH;
		Console.Printf("RSQAS hidden: the path sends you to %s (%d of %d)", m, run.hNext + 1, run.hMaps.Size());
		CVar.SaveConfig();                                  // (ROUTE-4)
		level.ChangeLevel(m, 0, fl);
	}

	// is there a map at the end of that hall tonight? (the packs may have changed: ROUTE-1, ROUTE-6. Then no dark closes; Go and GoHidden say why)
	bool Leads(int hall)
	{
		bool ok = false;
		if (hall < 0) { for (int i = run.hNext; i < run.hMaps.Size(); i++) if (LevelInfo.MapExists(run.hMaps[i])) ok = true; }
		else ok = LevelInfo.MapExists(resume ? run.Current() : run.Offer(prevCol, hall == 1));
		if (!ok) { if (hall < 0) GoHidden(); else Go(hall == 1); }
		return ok;
	}
	void Go(bool right)
	{
		if (leaving || !run || !run.valid) return;
		{
			// ROUTE-6, GOLD-11 (code read 2026-12-24): the pack may be missing tonight. Then nothing is touched, given or written, and the run waits for it
			// (it was dropped here, after the stone and the machine had given their leaving presents, and a new route took him at once)
			String aim = resume ? run.Current() : run.Offer(prevCol, right);
			if (!LevelInfo.MapExists(aim)) { if (level.maptime % 70 == 0) Console.Printf("RSQAS route: %s is not loaded; the route waits for it", aim); return; }
		}
		if (!resume) { run.col = run.row == 0 ? 0 : prevCol + (right ? 1 : 0); }
		if (run.row == 0 && !resume) RSQAS_Stats.Empty();
		RSQAS_StoneToy.Leaving();
		RSQAS_GadgetToy.Leaving();
		run.EndPath();                                      // the ball, or the open wall, is left behind
		run.state = RSQAS_Run.PLAYING;
		run.path[run.row] = run.col;
		run.Save();
		String m = run.Current();
		leaving = true;
		int fl = CHANGELEVEL_NOINTERMISSION;
		let ps = CVar.FindCVar("rsqas_pistolstart");
		if (ps && ps.GetBool()) fl |= CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH;
		if (!resume && RSQAS_Ambush.Due(run)) { run.amb = 1; run.Save(); m = RSQAS_Ambush.Hallway(); }
		Console.Printf("RSQAS room sends you to %s (stage %d of %d, %s)", m, run.row + 1, RSQAS_Run.ROWS, right ? "right" : "left");
		CVar.SaveConfig();                                  // (ROUTE-4)
		level.ChangeLevel(m, 0, fl);
	}

	override void WorldTick()
	{
		if (run && run.valid && !building && level.maptime >= 3 && painted != run.Stage() && !multiplayer) { painted = run.Stage(); Paint(); }
		if (!inRoom || leaving) return;
		// the typing: the next letters are shown, and the block stands where the one after them will land
		for (int k = 0; k < TYPE_RATE && typing.Size() > 0; k++) { if (typing[0]) typing[0].bInvisible = false; typing.Delete(0); }
		if (typing.Size() > 0 && typing[0])
		{
			if (!cursor)
			{
				cursor = Actor.Spawn("RSQAS_Glyph", typing[0].pos, NO_REPLACE);
				if (cursor) { cursor.angle = 270; cursor.picnum = TexMan.CheckForTexture("graphics/rsqas/RQAW127.png", TexMan.Type_Any); }
			}
			if (cursor) { cursor.SetOrigin(typing[0].pos, false); cursor.scale = typing[0].scale; }
		}
		else if (cursor) { cursor.Destroy(); cursor = null; }
		// the figures: racing, locking one digit at a time once the words are in
		if (!building && (numLeft != "" || numRight != ""))
		{
			int dl = Digits(numLeft), dr = Digits(numRight);
			if (lockLeft < dl || lockRight < dr)
			{
				int age = level.maptime - numStart;
				if (typing.Size() == 0 && age % LOCK_EVERY == 0) { if (lockLeft < dl) lockLeft++; if (lockRight < dr) lockRight++; }
				if (lockLeft >= dl && lockRight >= dr) Signs(false);           // the last one stands: the boards are painted with their figures
				else if (age % RACE_EVERY == 0) Numbers();
			}
		}
		// A CONTINUE: he comes to before the stone (stone.zs), and it is the first thing he sees
		if (level.maptime == 2 && !multiplayer && run && run.valid && run.woke && players[consoleplayer].mo)
		{
			let mo = players[consoleplayer].mo;
			mo.SetOrigin((RSQAS_StoneToy.Before(66, 0), 0), false); mo.SetZ(mo.floorz); mo.vel = (0, 0, 0);
			TurnHim(mo, mo.pos, RSQAS_StoneToy.FACES + 180);
		}
		if (building) { BuildStep(); return; }
		if (!run || !run.valid) return;
		if (run.state == RSQAS_Run.FINISHED)
		{
			if (endTic <= 0 || level.maptime < endTic) return;
			let end = RSQAS_Tally(EventHandler.Find("RSQAS_Tally"));
			if (end && !end.RollOver()) return;             // the staff roll plays (staffroll.zs), to its end or to a button
			leaving = true; level.ExitLevel(0, false);      // MAPINFO: next = EndTitle
			return;
		}
		if (voids.Size()) { Take(voidWho, voidWay); return; }
		// which lane a player is in, and whether one has walked on into its dark
		int side = -1;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			Vector3 p = players[i].mo.pos;
			if (abs(p.x) < HALL_X && p.y <= -LANE_GO && run.MayStop()) { Take(i, 3); return; }
			if (p.y < LANE_Y) continue;
			if (abs(p.x) < HALL_X && run.open) { if (p.y >= LANE_GO && Leads(-1)) { Take(i, 2); return; } continue; }
			int here = (p.x > LANE_L0 && p.x < LANE_L1) ? 0 : ((p.x > LANE_R0 && p.x < LANE_R1) ? 1 : -1);
			if (here < 0) continue;
			if (side < 0 || p.y >= LANE_GO) side = here;
			if (p.y >= LANE_GO && Leads(here)) { uPick = here; Take(i, here); return; }
		}
		uPick = side;
		if (side != signPick) Signs(false);
	}

	// "netevent rsqas_new": the card is cleared; in the room a new route is built at once
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "rsqas_new")) return;
		RSQAS_Run.Clear();
		run = null; painted = 0;
		Console.Printf("RSQAS route: a new route will be drawn in the room");
		if (inRoom && !leaving)
		{
			// ROUTE-2, SCREENS-2, SCREENS-5 (code read 2026-12-24): there is no run until the new one is built, and the old one's tally, cards, holograms and
			// route map came down with it: they stayed, and a hand at the old board read a run that was not there
			resume = false;
			let tl = RSQAS_Tally(EventHandler.Find("RSQAS_Tally"));
			if (tl && tl.phase >= 1 && tl.phase <= 3) { tl.Wipe(); if (tl.phase < 3) tl.phase = 0; }      // (the staff roll takes itself away: tally.zs)
			let art = RSQAS_RoomArt(EventHandler.Find("RSQAS_RoomArt"));
			if (art) { if (art.hands) art.hands.TakeDown(); art.hands = null; art.Redo(); }               // (it lays itself out again when the building is over)
			BeginBuild();
		}
	}

	ui void Line(Font f, String s, double x, double y, int col, int align, int W, int H)
	{
		if (s == "") return;
		double w = f.StringWidth(s);
		double sx = align == 1 ? x - w / 2 : (align == 2 ? x - w : x);
		double vw = W, vh = H;
		Screen.DrawText(f, col, sx, y, s, DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true);
	}
}

// A SAVED GAME LOADED: this engine calls WorldLoaded on static handlers only then (rsq_enginesurvey 23_SAVEGAMES 5), and what
// the room draws is never in a save, so without this a save made in the room came back as an empty room (found on the rig
// 2026-12-22, and as true of the autosave on entering it). The room is laid out again as if it had just been entered.
class RSQAS_Loaded : StaticEventHandler
{
	// ROUTE-3, GOLD-2 (code read 2026-12-24): this game has been in the break room (RSQAS_Handler.Enter keeps it). Here, because this handler outlives the maps
	// and is in no save. Every new game begins without it (the engine calls NewGame for a new game and for the title, never for a loaded one)
	bool route;
	override void NewGame() { route = false; }

	// CORRUPTION CARDS (owner 2026-12-24 16:21: it "asks me if i want to keep my current cards and continue polaying (i want this to stop) when i click anything it rolls credits"). It asks on leaving
	// any map whose next one is the game's end (its skipend.zscript), and the break room's is the title. Its own setting for not asking is put on
	static void Quiet()
	{
		let cv = CVar.FindCVar("ccards_noofferskip");
		if (cv && !cv.GetBool()) cv.SetBool(true);
	}
	override void OnRegister() { Quiet(); }
	override void WorldUnloaded(WorldEvent e) { Quiet(); }

	override void WorldLoaded(WorldEvent e)
	{
		if (!e.IsSaveGame) return;
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (!h) return;
		h.Enter(true);
		let tl = RSQAS_Tally(EventHandler.Find("RSQAS_Tally"));
		if (tl) tl.Again();                                 // (ROUTE-X1, ROUTE-11)
		let r = RSQAS_RoomArt(EventHandler.Find("RSQAS_RoomArt"));
		if (r) r.Fresh();
		let m = RSQAS_MemCardRoom(EventHandler.Find("RSQAS_MemCardRoom"));
		if (m) m.Forget();
		let hl = RSQAS_Halls(EventHandler.Find("RSQAS_Halls"));
		if (hl) hl.Lay();
		let fa = RSQAS_Fallen(EventHandler.Find("RSQAS_Fallen"));
		if (fa && fa.up) fa.Again();
		let ra = RSQAS_Radio(EventHandler.Find("RSQAS_Radio"));
		if (ra) ra.Again();
		let to = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		if (to) to.Again();
		let am = RSQAS_Ambush(EventHandler.Find("RSQAS_Ambush"));
		if (am) am.Again();
		Console.Printf("RSQAS loaded: %s, %s", level.MapName, h.run && h.run.valid ? String.Format("stage %d, seed %d", h.run.row + 1, h.run.seed) : "no run");
	}
}
