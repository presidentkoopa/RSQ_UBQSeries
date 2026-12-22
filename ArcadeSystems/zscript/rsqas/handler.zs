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
// harder on the right (red). Each door has the map's sign over it. Standing in a lane for a second picks it. With no run on the card, or a finished one, a new route is built first: the loaded maps are
// drawn by the seed, a few read each tic by RSQ Miniboss's scanner (asked by name: without it the maps are drawn but not
// measured), the fifteen kept sorted from the least health to the most.
// ONE LETTER OF THE ROOM'S OWN SIGNS. The engine's small font, a letter an actor, standing flat like a sign and drawn in
// one bright colour (Shaded: the letter's own brightness is how solid it is, the colour is ours), so a sign can be any colour and any size with no art
// of ours. A real sprite name on purpose (an actor on TNT1 is thrown out before the renderer looks at it); the letter is
// its picnum. Stage 1's stand-in for the series' letters (track D).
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
		RenderStyle "Shaded";
	}
	States
	{
	Spawn:
		BAL1 A -1;
		Stop;
	}
}

class RSQAS_Handler : EventHandler
{
	const ROOM = "RSQAR";
	const ROOMS = 13;
	const SAMPLE = 60;          // maps read for one route
	const PER_TIC = 3;          // of them a tic (a UDMF map's text is slow to read in script)
	const DWELL = 35;           // tics in an alcove to pick it
	const END_WAIT = 35 * 6;    // the finished route's line stays this long before the game ends
	// THE ROOM (tools/arcade/mkroom.py): the two lanes' boxes, where the signs hang, and the parts' light by sector tag
	const LANE_L0 = -320.0; const LANE_L1 = -64.0;
	const LANE_R0 = 64.0;   const LANE_R1 = 320.0;
	const LANE_Y = 288.0;       // past the door
	const SIGN_Y = 250.0;       // just in front of the wall over the doors (the hall's north wall is y 256)
	const C_HEAD = 0xFFD040; const C_SUB = 0xB0B0C0;
	const C_LEFT = 0x40FF80; const C_RIGHT = 0xFF6030; const C_PICK = 0xFFFFFF;
	Array<Actor> signHead, signLeft, signRight;
	int signPick;               // the lane whose sign is white now (-1 none)

	// the room's state, play side
	bool inRoom;
	RSQAS_Run run;
	int prevCol;                // the column of the map just played (the offer is prevCol and prevCol + 1)
	bool resume;                // the card said PLAYING: both alcoves go back to that map
	bool building;
	Array<String> cand;         // maps still to read
	Array<String> gotNm;        // maps read and kept
	Array<int> gotMon;
	Array<int> gotHp;
	int toRead, seedNow, rng;
	int dwellSide, dwellTics;
	int endTic;
	bool leaving;
	// what the overlay shows (written in play, read in ui)
	String uHead, uSub, uLeft1, uLeft2, uLeft3, uRight1, uRight2, uRight3;
	int uPick;                  // -1 none, 0 left, 1 right: the alcove being stood in
	double uFill;               // 0..1 of DWELL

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

	// "<monsters>|<health>" of a loaded map from RSQ Miniboss's scanner, (-2, 0) without it
	static int, int Scan(String m)
	{
		// (by name through the iterator: Service.Find wants a class the compiler knows, and RSQ Miniboss may not be loaded)
		let it = ServiceIterator.Find("RSQMB_MapScan");
		let sv = it ? it.Next() : null;
		if (!sv) return -2, 0;
		String a = sv.GetStringData("scan", m);
		if (a == "") return -2, 0;      // an RSQ Miniboss from before 2026-12-21 does not know the request: as without it
		Array<String> f;
		a.Split(f, "|");
		if (f.Size() != 2) return -1, 0;
		return f[0].ToInt(10), f[1].ToInt(10);
	}

	// ---- A NEW ROUTE
	void BeginBuild()
	{
		building = true;
		cand.Clear(); gotNm.Clear(); gotMon.Clear(); gotHp.Clear();
		let sc = CVar.FindCVar("rsqas_seed");
		seedNow = sc ? sc.GetInt() : 0;
		if (seedNow <= 0) seedNow = Random[rsqasseed](1, 999999);
		rng = seedNow;
		Array<String> all;
		int n = LevelInfo.GetLevelInfoCount();
		for (int i = 0; i < n; i++)
		{
			let li = LevelInfo.GetLevelInfo(i);
			if (!li) continue;
			String m = li.MapName.MakeUpper();
			if (m == "" || IsRoom(m) || m == "RSQCLASS" || m == "TITLEMAP" || all.Find(m) < all.Size()) continue;
			if (!LevelInfo.MapExists(m)) continue;
			all.Push(m);
		}
		// a draw of SAMPLE of them, by the seed
		int want = min(SAMPLE, all.Size());
		for (int i = 0; i < want; i++)
		{
			int k = i + Dice(all.Size() - i);
			String t = all[i]; all[i] = all[k]; all[k] = t;
			cand.Push(all[i]);
		}
		toRead = cand.Size();
		Console.Printf("RSQAS route: seed %d, %d maps loaded, reading %d", seedNow, all.Size(), toRead);
	}

	void BuildStep()
	{
		for (int k = 0; k < PER_TIC && cand.Size() > 0; k++)
		{
			String m = cand[cand.Size() - 1];
			cand.Pop();
			int c, h;
			[c, h] = Scan(m);
			if (c == -2) { c = 1; h = gotNm.Size(); }     // no scanner: kept in the order drawn
			if (c <= 0) continue;                         // empty, or not readable: not a map for a route
			gotNm.Push(m); gotMon.Push(c); gotHp.Push(h);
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
		for (int i = 0; i < have; i++) order.Push(i);
		for (int i = 0; i < have; i++) { int k = i + Dice(have - i); int t = order[i]; order[i] = order[k]; order[k] = t; }
		for (int i = 0; i < RSQAS_Run.COUNT; i++) pick.Push(order[i % have]);
		for (int i = 1; i < pick.Size(); i++)
			for (int j = i; j > 0 && gotHp[pick[j]] < gotHp[pick[j - 1]]; j--) { int t = pick[j]; pick[j] = pick[j - 1]; pick[j - 1] = t; }
		run = new("RSQAS_Run");
		run.valid = true; run.seed = seedNow; run.row = 0; run.col = 0; run.state = RSQAS_Run.CHOOSING;
		for (int i = 0; i < pick.Size(); i++) run.maps.Push(gotNm[pick[i]]);
		run.Save();
		prevCol = 0; resume = false;
		Console.Printf("RSQAS route built: seed %d, %d maps kept of %d read", seedNow, have, toRead);
		Offer();
	}

	// ---- THE SIGNS
	// a line of letters centred on x, its top at z, facing the stand (south); returns nothing, keeps the letters in `into`
	void Sign(out Array<Actor> into, String txt, double cx, double y, double z, double scale, int col, double fit = 0)
	{
		txt = txt.MakeUpper();
		Array<TextureID> tx; Array<double> wd;
		double total = 0;
		for (int i = 0; i < txt.Length(); i++)
		{
			int ch = txt.ByteAt(i);
			TextureID t;
			double w = 4;
			if (ch > 32 && ch < 96) { t = TexMan.CheckForTexture(String.Format("STCFN%03d", ch), TexMan.Type_Any); if (t.IsValid()) { int tw, th; [tw, th] = TexMan.GetSize(t); w = tw; } }
			tx.Push(t); wd.Push(w); total += w;
		}
		if (total <= 0) return;
		if (fit > 0 && total * scale > fit) scale = fit / total;
		double x = cx - total * scale * 0.5;
		for (int i = 0; i < tx.Size(); i++)
		{
			if (tx[i].IsValid())
			{
				// twice, a hair apart: one Shaded letter is thin against a busy wall
				for (int k = 0; k < 2; k++)
				{
					let g = Actor.Spawn("RSQAS_Glyph", (x, y - 0.5 * k, z), NO_REPLACE);
					if (!g) continue;
					g.angle = 270;
					g.picnum = tx[i];
					g.scale = (scale, scale);
					g.SetShade(col);
					into.Push(g);
				}
			}
			x += wd[i] * scale;
		}
	}

	void Wipe(out Array<Actor> a) { for (int i = 0; i < a.Size(); i++) if (a[i]) a[i].Destroy(); a.Clear(); }

	void Tint(Array<Actor> a, int col) { for (int i = 0; i < a.Size(); i++) if (a[i]) a[i].SetShade(col); }

	// the three signs from the u* lines: the head hangs in the hall, a card hangs over each door
	void Signs()
	{
		Wipe(signHead); Wipe(signLeft); Wipe(signRight);
		signPick = -1;
		// the head on the block between the two doors (128 wide), its words one under another
		Array<String> hw; uHead.Split(hw, " ");
		double hz = 200;
		if (hw.Size() <= 1) { Sign(signHead, uHead, 0, SIGN_Y, hz, 3.0, C_HEAD, 116); hz -= 30; }
		else
		{
			Sign(signHead, hw[0], 0, SIGN_Y, hz, 3.0, C_HEAD, 116); hz -= 28;
			String rest = "";
			for (int i = 1; i < hw.Size(); i++) rest = rest .. (i > 1 ? " " : "") .. hw[i];
			Sign(signHead, rest, 0, SIGN_Y, hz, 3.0, C_HEAD, 116); hz -= 30;
		}
		Sign(signHead, uSub, 0, SIGN_Y, hz, 1.6, C_SUB, 116);
		double lx = (LANE_L0 + LANE_L1) * 0.5, rx = (LANE_R0 + LANE_R1) * 0.5;
		Sign(signLeft, uLeft2, lx, SIGN_Y, 250, 3.0, C_LEFT, 240);
		Sign(signLeft, uLeft1, lx, SIGN_Y, 224, 2.0, C_LEFT, 240);
		Sign(signLeft, uLeft3, lx, SIGN_Y, 204, 2.0, C_LEFT, 240);
		Sign(signRight, uRight2, rx, SIGN_Y, 250, 3.0, C_RIGHT, 240);
		Sign(signRight, uRight1, rx, SIGN_Y, 224, 2.0, C_RIGHT, 240);
		Sign(signRight, uRight3, rx, SIGN_Y, 204, 2.0, C_RIGHT, 240);
	}

	// the parts' own light, by sector tag: the hall violet, the left lane and its trough green, the right ones red.
	// RSQ Glow In The Dark adds its glow on top; without it this is all the colour the room has.
	void Paint()
	{
		static const int TAGS[] = { 1, 2, 3, 4, 5, 6, 7, 8 };
		static const int COLS[] = { 0x9078FF, 0xC0B0FF, 0x50FF80, 0xFF6838, 0x50FF80, 0xFF6838, 0x60FFFF, 0x60FFFF };
		for (int k = 0; k < 8; k++)
		{
			let it = level.CreateSectorTagIterator(TAGS[k]);
			int n;
			while ((n = it.Next()) >= 0) level.sectors[n].SetColor(COLS[k], 0);
		}
	}

	// ---- what the two alcoves hold
	String, String, String Card(String m)
	{
		let li = LevelInfo.FindLevelInfo(m);
		String nm = li ? li.LookupLevelName() : m;
		int c, h;
		[c, h] = Scan(m);
		String l3 = c > 0 ? String.Format("ENEMY %d  HP %d", c, h) : "";
		return m, nm.MakeUpper(), l3;
	}

	void Offer()
	{
		if (!run || !run.valid) return;
		String l = resume ? run.Current() : run.Offer(prevCol, false);
		String r = resume ? run.Current() : run.Offer(prevCol, true);
		uHead = String.Format("STAGE %d OF %d", run.row + 1, RSQAS_Run.ROWS);
		uSub = String.Format("SEED %06d", run.seed);
		[uLeft1, uLeft2, uLeft3] = Card(l);
		[uRight1, uRight2, uRight3] = Card(r);
		Signs();
		Console.Printf("RSQAS room %s: stage %d of %d, left %s, right %s%s", level.MapName, run.row + 1, RSQAS_Run.ROWS, l, r, resume ? " (resume)" : "");
	}

	override void WorldLoaded(WorldEvent e)
	{
		inRoom = IsRoom(level.MapName);
		uPick = -1;
		run = RSQAS_Run.Load();
		if (!inRoom)
		{
			// a route map, and only that: the card says this map is being played (or was just left and is loaded again)
			if (run.valid && (run.state == RSQAS_Run.PLAYING || run.state == RSQAS_Run.CLEARED) && run.Current() ~== level.MapName)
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
		// THE ROOM
		Paint();
		if (run.valid && run.state == RSQAS_Run.CLEARED)
		{
			// the map just played is counted
			if (run.row >= RSQAS_Run.ROWS - 1)
			{
				run.state = RSQAS_Run.FINISHED;
				run.Save();
				uHead = "ROUTE CLEAR";
				uSub = String.Format("SEED %06d", run.seed);
				uLeft1 = ""; uLeft2 = ""; uLeft3 = ""; uRight1 = ""; uRight2 = ""; uRight3 = "";
				endTic = level.maptime + END_WAIT;
				Signs();
				Console.Printf("RSQAS route clear: seed %d", run.seed);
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
		else BeginBuild();                                                                    // no run, or a finished one
	}

	override void WorldUnloaded(WorldEvent e)
	{
		// a route map left by its exit (the engine is going to the room): the room counts it when it loads. A death and
		// a restart come through here too, and the map's own WorldLoaded then puts PLAYING back.
		if (inRoom || !run || !run.valid || run.state != RSQAS_Run.PLAYING) return;
		if (!(run.Current() ~== level.MapName)) return;
		run.state = RSQAS_Run.CLEARED;
		run.Save();
	}

	void Go(bool right)
	{
		if (leaving || !run || !run.valid) return;
		if (!resume) { run.col = run.row == 0 ? 0 : prevCol + (right ? 1 : 0); }
		run.state = RSQAS_Run.PLAYING;
		run.Save();
		String m = run.Current();
		if (!LevelInfo.MapExists(m))
		{
			Console.Printf("RSQAS route: %s is not loaded any more; the route is dropped", m);
			RSQAS_Run.Clear();
			BeginBuild();
			return;
		}
		leaving = true;
		int fl = CHANGELEVEL_NOINTERMISSION;
		let ps = CVar.FindCVar("rsqas_pistolstart");
		if (ps && ps.GetBool()) fl |= CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH;
		Console.Printf("RSQAS room sends you to %s (stage %d of %d, %s)", m, run.row + 1, RSQAS_Run.ROWS, right ? "right" : "left");
		level.ChangeLevel(m, 0, fl);
	}

	override void WorldTick()
	{
		if (!inRoom || leaving) return;
		if (building) { BuildStep(); return; }
		if (!run || !run.valid) return;
		if (run.state == RSQAS_Run.FINISHED)
		{
			if (endTic > 0 && level.maptime >= endTic) { leaving = true; level.ExitLevel(0, false); }   // MAPINFO: next = EndTitle
			return;
		}
		// which lane the first player in one stands in
		int side = -1;
		for (int i = 0; i < MAXPLAYERS && side < 0; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			Vector3 p = players[i].mo.pos;
			if (p.y < LANE_Y) continue;
			if (p.x > LANE_L0 && p.x < LANE_L1) side = 0;
			else if (p.x > LANE_R0 && p.x < LANE_R1) side = 1;
		}
		if (side != dwellSide) { dwellSide = side; dwellTics = 0; }
		else if (side >= 0) dwellTics++;
		uPick = side;
		uFill = side >= 0 ? clamp(double(dwellTics) / DWELL, 0, 1) : 0;
		if (side != signPick)
		{
			Tint(signLeft, side == 0 ? C_PICK : C_LEFT);
			Tint(signRight, side == 1 ? C_PICK : C_RIGHT);
			signPick = side;
		}
		if (side >= 0 && dwellTics >= DWELL) Go(side == 1);
	}

	// "netevent rsqas_new": the card is cleared; in the room a new route is built at once
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "rsqas_new")) return;
		RSQAS_Run.Clear();
		run = null;
		Console.Printf("RSQAS route: a new route will be drawn in the room");
		if (inRoom && !leaving) { resume = false; BeginBuild(); }
	}

	// ---- ON THE HUD: only the bar that fills while you stand in a lane. Everything else is a sign in the room.
	override void RenderOverlay(RenderEvent e)
	{
		if (!inRoom || automapactive || uPick < 0 || uFill <= 0) return;
		int n = int(uFill * 10);
		String bar = "";
		for (int i = 0; i < 10; i++) bar = bar .. (i < n ? "#" : "-");
		Line(smallfont, bar, 160, 112, Font.CR_WHITE, 1, 320, 200);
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
