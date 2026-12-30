// RSQ_ArcadeSystems -- THE ROUTE ROOM'S TWO CARDS (owner 2026-12-21 22:39, pointing at the room's boards and at his
// renders 03, 04 and 24: "monsters items and secrets, turn this shit up to 11. consider it an art project").
// For each of the two maps on offer the room now shows, on its back wall beside that map's lane:
//   a hazard tape with the map's name and author running along it;
//   THE MAP ITSELF, drawn from its own lines (its LINEDEFS and VERTEXES, read from the map's lumps without loading
//   it), in the lane's colour, coming in row by row;
//   its name; and MONSTERS, ITEMS and SECRETS, counted from its THINGS and SECTORS for the skill being played, the
//   figures racing and locking;
// Nobody stands in the two lanes (owner 2026-12-23 09:25: "get monsters out of the tunnels in the break room, ok? dead ones in thepurple tunnel and the
// secret rainbow tunnel": fallen.zs). Between the cards: the stage, and the route's fifteen places with the way come so far.
// On the floor before the cards stand THE HOLOGRAMS of the same maps (hologram.zs).
// Read: Doom, Hexen and UDMF format maps, in a WAD or as maps/NAME.wad in a pk3. Nothing blinks; the camera is not touched; the lanes, the walk-in choice and the fade are handler.zs's.

// What a map's lumps say, without loading it. Doom, Hexen and UDMF format; a map in a WAD or kept as maps/NAME.wad.
class RSQAS_MapData
{
	bool ok;
	int monsters, items, secrets;
	int health;                         // the monsters' health added up (as they are now: a replaced monster counts as its replacement)
	// the map as it is written: vertexes, lines (their ends, the sectors in front and behind, -1 none), sectors, things
	Array<double> vx, vy;
	Array<int> la, lb, lfront, lback, lspec;
	Array<int> sfloor, sceil, ssecret;
	Array<int> sideSec;
	Array<double> tx, ty;
	Array<int> tnum;                    // only the things there at this skill
	bool parmSpecials;                  // the lines' specials are Hexen's numbers (Hexen format, UDMF's zdoom namespace)
	// what the drawings use
	Array<int> lx0, ly0, lx1, ly1;
	int minx, miny, maxx, maxy;
	Array<int> kindNum, kindCount;      // monster kinds by editor number, and how many of each
	Array<int> markX, markY, markKind;  // what is marked on the drawing: 0 the start, 1 an exit, 2 3 4 a blue, yellow, red key

	static int U16(String d, int at) { return d.ByteAt(at) | (d.ByteAt(at + 1) << 8); }
	static int S16(String d, int at) { int v = U16(d, at); return v > 32767 ? v - 65536 : v; }
	static int U32(String d, int at) { return d.ByteAt(at) | (d.ByteAt(at + 1) << 8) | (d.ByteAt(at + 2) << 16) | (d.ByteAt(at + 3) << 24); }

	static String MonsterOf(int num)
	{
		if (RSQAS_Game.Which()) return RSQAS_Game.Monster(num);
		static const int n[] = { 3004, 9, 65, 3001, 3002, 58, 3006, 3005, 69, 3003, 68, 71, 66, 67, 64, 16, 7, 84 };
		static const String c[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Spectre", "LostSoul", "Cacodemon",
			"HellKnight", "BaronOfHell", "Arachnotron", "PainElemental", "Revenant", "Fatso", "Archvile", "Cyberdemon",
			"SpiderMastermind", "WolfensteinSS" };
		for (int i = 0; i < n.Size(); i++) if (n[i] == num) return c[i];
		return "";
	}
	static bool IsItem(int num)
	{
		if (RSQAS_Game.Which()) return RSQAS_Game.Item(num);
		static const int n[] = { 2001, 2002, 2003, 2004, 2005, 2006, 82, 2007, 2008, 2010, 2046, 2047, 2048, 2049, 17, 8,
			2011, 2012, 2013, 2014, 2015, 2018, 2019, 2022, 2023, 2024, 2025, 2026, 2045, 83, 5, 6, 13, 38, 39, 40 };
		for (int i = 0; i < n.Size(); i++) if (n[i] == num) return true;
		return false;
	}

	void Kind(int num)
	{
		for (int i = 0; i < kindNum.Size(); i++) if (kindNum[i] == num) { kindCount[i]++; return; }
		kindNum.Push(num); kindCount.Push(1);
	}

	// counting: only what stands in it, for sorting a route (handler.zs Scan); its lines are not looked at
	bool counting;
	static RSQAS_MapData Read(String m, int skillBit, bool counting = false)
	{
		let o = new("RSQAS_MapData");
		m = m.MakeUpper();
		o.counting = counting;
		String th, ld, vt, sc, sd, tm;
		bool hexen = false;
		int l = Wads.CheckNumForName(m, Wads.ns_global);
		int f = Wads.CheckNumForFullName(String.Format("maps/%s.wad", m));
		if (f >= 0)
		{
			// a map kept as its own WAD inside a pk3: its directory names the lumps
			String d = Wads.ReadLump(f);
			if (d.Length() < 12) return o;
			int n = U32(d, 4), dir = U32(d, 8);
			for (int i = 0; i < n; i++)
			{
				int e = dir + i * 16;
				if (e + 16 > d.Length()) break;
				int pos = U32(d, e), size = U32(d, e + 4);
				String nm = "";
				for (int k = 0; k < 8; k++) { int ch = d.ByteAt(e + 8 + k); if (!ch) break; nm.AppendCharacter(ch); }
				nm = nm.MakeUpper();
				if (nm == "TEXTMAP") { tm = d.Mid(pos, size); break; }
				else if (nm == "BEHAVIOR") hexen = true;
				else if (nm == "THINGS") th = d.Mid(pos, size);
				else if (nm == "LINEDEFS") ld = d.Mid(pos, size);
				else if (nm == "SIDEDEFS") sd = d.Mid(pos, size);
				else if (nm == "VERTEXES") vt = d.Mid(pos, size);
				else if (nm == "SECTORS") sc = d.Mid(pos, size);
			}
		}
		else if (l >= 0)
		{
			for (int i = 1; i <= 11; i++)
			{
				String nm = Wads.GetLumpName(l + i); nm = nm.MakeUpper();
				if (nm == "TEXTMAP") { tm = Wads.ReadLump(l + i); break; }
				if (nm == "THINGS") th = Wads.ReadLump(l + i);
				else if (nm == "LINEDEFS") ld = Wads.ReadLump(l + i);
				else if (nm == "SIDEDEFS") sd = Wads.ReadLump(l + i);
				else if (nm == "VERTEXES") vt = Wads.ReadLump(l + i);
				else if (nm == "SECTORS") sc = Wads.ReadLump(l + i);
				else if (nm == "BEHAVIOR") hexen = true;
				else if (i > 1 && nm != "SEGS" && nm != "SSECTORS" && nm != "NODES" && nm != "REJECT" && nm != "BLOCKMAP") break;
			}
		}
		else return o;
		if (counting) { ld = ""; sd = ""; vt = ""; sc = ""; }
		if (tm.Length() > 0) o.ReadText(tm, skillBit);
		else if (counting && th.Length() > 0) o.ReadBinary(th, ld, sd, vt, sc, hexen, skillBit);
		else if (th.Length() == 0 || ld.Length() == 0 || vt.Length() == 0) return o;
		else o.ReadBinary(th, ld, sd, vt, sc, hexen, skillBit);
		o.Finish();
		return o;
	}

	void ReadBinary(String th, String ld, String sd, String vt, String sc, bool hexen, int skillBit)
	{
		parmSpecials = hexen;
		int ts = hexen ? 20 : 10, tt = hexen ? 10 : 6, tf = hexen ? 12 : 8;
		for (int i = 0; i + ts <= th.Length(); i += ts)
		{
			int fl = U16(th, i + tf);
			if (!(fl & skillBit)) continue;
			if (!hexen && (fl & 16)) continue;                  // multiplayer only
			tx.Push(S16(th, i + (hexen ? 2 : 0))); ty.Push(S16(th, i + (hexen ? 4 : 2))); tnum.Push(U16(th, i + tt));
		}
		for (int i = 0; i + 26 <= sc.Length(); i += 26)
		{
			int sp = U16(sc, i + 22);
			sfloor.Push(S16(sc, i)); sceil.Push(S16(sc, i + 2)); ssecret.Push((sp == 9 || (sp & 1024)) ? 1 : 0);
		}
		for (int i = 0; i + 30 <= sd.Length(); i += 30) sideSec.Push(U16(sd, i + 28));
		for (int i = 0; i + 4 <= vt.Length(); i += 4) { vx.Push(S16(vt, i)); vy.Push(S16(vt, i + 2)); }
		int ls = hexen ? 16 : 14, fs = hexen ? 12 : 10;
		for (int i = 0; i + ls <= ld.Length(); i += ls)
			AddLine(U16(ld, i), U16(ld, i + 2), U16(ld, i + fs), U16(ld, i + fs + 2), hexen ? ld.ByteAt(i + 6) : U16(ld, i + 6));
	}

	void AddLine(int a, int b, int front, int back, int spec)
	{
		la.Push(a); lb.Push(b); lfront.Push(front); lback.Push(back); lspec.Push(spec);
	}

	// UDMF: the text is cut at its closing braces, and each block's few fields are looked for by name
	static bool Letter(int c) { return (c >= 97 && c <= 122) || (c >= 65 && c <= 90) || (c >= 48 && c <= 57) || c == 95; }
	static int Field(String s, String key)        // where the value starts, -1 no such field
	{
		int at = -1, n = key.Length();
		while (true)
		{
			at = s.IndexOf(key, at + 1);
			if (at < 0) return -1;
			if (at > 0 && Letter(s.ByteAt(at - 1))) continue;
			int q = at + n;
			while (q < s.Length() && s.ByteAt(q) <= 32) q++;
			if (q < s.Length() && s.ByteAt(q) == 61) return q + 1;
		}
		return -1;
	}
	static double Num(String s, String key, double none)
	{
		int q = Field(s, key);
		if (q < 0) return none;
		while (q < s.Length() && s.ByteAt(q) <= 32) q++;
		String v = s.Mid(q, 24);
		return v.ToDouble();
	}
	static bool Yes(String s, String key)
	{
		int q = Field(s, key);
		return q >= 0 && s.Mid(q, 8).IndexOf("true") >= 0;
	}

	void ReadText(String t, int skillBit)
	{
		Array<String> bl;
		t.Split(bl, "}");
		String sk = skillBit == 1 ? "skill2" : skillBit == 2 ? "skill3" : "skill4";
		String head = t.Left(400); head = head.MakeLower();
		parmSpecials = head.IndexOf("\"doom\"") < 0;
		for (int i = 0; i < bl.Size(); i++)
		{
			int o = bl[i].IndexOf("{");
			if (o < 0) continue;
			String h = bl[i].Left(o);
			if (counting && h.IndexOf("thing") < 0) continue;
			String s = bl[i].Mid(o + 1);
			if (h.IndexOf("vertex") >= 0) { vx.Push(Num(s, "x", 0)); vy.Push(Num(s, "y", 0)); }
			else if (h.IndexOf("linedef") >= 0)
				AddLine(int(Num(s, "v1", 0)), int(Num(s, "v2", 0)), int(Num(s, "sidefront", 65535)), int(Num(s, "sideback", 65535)), int(Num(s, "special", 0)));
			else if (h.IndexOf("sidedef") >= 0) sideSec.Push(int(Num(s, "sector", 0)));
			else if (h.IndexOf("sector") >= 0)
			{
				int sp = int(Num(s, "special", 0));
				sfloor.Push(int(Num(s, "heightfloor", 0))); sceil.Push(int(Num(s, "heightceiling", 0)));
				ssecret.Push((sp == 9 || (sp & 1024)) ? 1 : 0);
			}
			else if (h.IndexOf("thing") >= 0)
			{
				int n = int(Num(s, "type", 0));
				if (n != 1 && (!Yes(s, sk) || !Yes(s, "single"))) continue;
				tx.Push(Num(s, "x", 0)); ty.Push(Num(s, "y", 0)); tnum.Push(n);
			}
		}
	}

	int SideSector(int side) { return side >= 0 && side < sideSec.Size() && sideSec[side] < sfloor.Size() ? sideSec[side] : -1; }

	static bool IsExit(int sp, bool parm)
	{
		return parm ? (sp == 243 || sp == 244 || sp == 74 || sp == 75) : (sp == 11 || sp == 51 || sp == 52 || sp == 124 || sp == 197 || sp == 198);
	}

	void Finish()
	{
		for (int i = 0; i < tnum.Size(); i++)
		{
			int num = tnum[i];
			int mk = RSQAS_Game.Mark(num);
			if (mk >= 0) { markX.Push(int(tx[i])); markY.Push(int(ty[i])); markKind.Push(mk); }
			if (MonsterOf(num) != "") { monsters++; Kind(num); }
			else if (IsItem(num)) items++;
		}
		for (int i = 0; i < kindNum.Size(); i++)
		{
			class<Actor> c = MonsterOf(kindNum[i]), r;
			if (c) r = Actor.GetReplacement(c);
			// a monster pack often puts a draw of lots in a monster's place, and that has 1,000 health whatever it draws: every map was then sorted by its count alone,
			// and the boss maps came first
			class<RandomSpawner> lots = (class<RandomSpawner>)(r);
			if (r && !lots && GetDefaultByType(r).bIsMonster) c = r;
			if (c) health += GetDefaultByType(c).health * kindCount[i];
		}
		for (int i = 0; i < ssecret.Size(); i++) secrets += ssecret[i];
		minx = miny = 99999; maxx = maxy = -99999;
		int nv = vx.Size();
		for (int i = 0; i < la.Size(); i++)
		{
			int a = la[i], b = lb[i];
			// (from here a line's sides are its sectors)
			lfront[i] = SideSector(lfront[i]); lback[i] = SideSector(lback[i]);
			if (a < 0 || b < 0 || a >= nv || b >= nv) { la[i] = lb[i] = 0; continue; }
			int x0 = int(vx[a]), y0 = int(vy[a]), x1 = int(vx[b]), y1 = int(vy[b]);
			lx0.Push(x0); ly0.Push(y0); lx1.Push(x1); ly1.Push(y1);
			if (IsExit(lspec[i], parmSpecials)) { markX.Push((x0 + x1) / 2); markY.Push((y0 + y1) / 2); markKind.Push(1); }
			minx = min(minx, min(x0, x1)); maxx = max(maxx, max(x0, x1));
			miny = min(miny, min(y0, y1)); maxy = max(maxy, max(y0, y1));
		}
		ok = lx0.Size() > 0;
	}
}

class RSQAS_RoomArt : RSQAS_Tally
{
	const GW = 96;              // the map drawing's grid, in dots
	const GH = 60;
	const CELL = 2.14;            // a dot's size on the card (card units)
	Array<Actor> reveal;        // the drawing's pieces not yet shown, top row first
	bool up;
	int tries;

	Array<Actor> wG; Array<double> wX, wZ, wOx, wSpan; Array<int> wDir;      // both cards' tape words

	override void WorldLoaded(WorldEvent e) { Fresh(); }
	// taken down and laid out again for a route that has changed (handboard.zs); the board stays unless it is gone itself
	void Redo()
	{
		let keep = hands;
		if (holoL) holoL.Clear();
		if (holoR) holoR.Clear();
		Wipe();
		Fresh();
		hands = keep;
	}
	void Fresh()
	{
		reveal.Clear(); marks.Clear(); glyphs.Clear(); wG.Clear(); wX.Clear(); wZ.Clear(); wOx.Clear(); wSpan.Clear(); wDir.Clear();
		want = false; placed = false; phase = 0; up = false; gone1 = false; tries = 0; rested = false; hands = null; dataL = dataR = null; holoL = holoR = null;
	}

	// RENDER-X3 (code read 2026-12-24): from the lounge a wall is before the cards, and all their pieces were drawn behind it
	bool gone1;
	void Far()
	{
		let mo = players[consoleplayer].mo;
		bool f = !multiplayer && mo && mo.pos.x > 1180;
		if (f == gone1) return;
		gone1 = f;
		for (int i = 0; i < glyphs.Size(); i++) if (glyphs[i]) glyphs[i].RenderRequired = f ? 1 << 30 : 0;          // (not bInvisible: the tapes and Sink() own that)
	}

	void RunWords()
	{
		for (int i = 0; i < wG.Size(); i++)
		{
			if (!wG[i]) continue;
			double x = wX[i] + wDir[i] * TAPE_RUN;
			if (x > -TAPE_W + wSpan[i]) x -= wSpan[i];
			if (x < -TAPE_W) x += wSpan[i];
			wX[i] = x;
			wG[i].bInvisible = x > TAPE_W - 8;
			wG[i].SetOrigin((wOx[i] + x * 0.68, 248.2, 112 - sunk + wZ[i] * 0.68), true);
		}
	}

	// THE MAP, as lines on the card (fallmap.zs RSQAS_Plan), coming in one after another
	void Drawing(RSQAS_MapData d, int lane, double top)
	{
		let page = new("RSQAS_Page");
		page.mid = (origin, eyeZ); page.right = right; page.near = (0, -1); page.facing = faceAngle; page.size = fit; page.eye = 0; page.stretch = level.pixelstretch;
		double wide = GW * CELL, high = GH * CELL;
		int before = glyphs.Size();
		// one picture (poster.zs Card, RENDER-1 of the code read 2026-12-24); without its painter the lines are pieces, as they were
		let ink = RSQAS_PosterInk.Get();
		if (ink) Painted(ink.Card(lane), page, d, lane, top - high * 0.5, wide, high);
		else
		{
			RSQAS_Plan.Draw(page, d, lane == 0 ? 7 : 8, 0, top - high * 0.5, 0.3, wide, high, LINEW, 170, glyphs);
			for (int i = before; i < glyphs.Size(); i++) { glyphs[i].bInvisible = true; reveal.Push(glyphs[i]); }
		}
		double k = min(wide / max(1, d.maxx - d.minx), high / max(1, d.maxy - d.miny)) / CELL;
		double ox = (GW - (d.maxx - d.minx) * k) * 0.5, oy = (GH - (d.maxy - d.miny) * k) * 0.5;
		double left = -wide * 0.5;
		// WHAT IS MARKED: the start white, an exit gold, the keys in their own colours; a little nearer than the lines
		static const String mc[] = { "textures/rsqas/RQAC00.png", "textures/rsqas/RQAC03.png", "textures/rsqas/RQAC08.png", "textures/rsqas/RQAC06.png", "textures/rsqas/RQAC04.png" };
		Vector2 keep = origin;
		origin = keep + (0, -0.6);
		for (int i = 0; i < d.markX.Size() && i < 24; i++)
		{
			double mx = ox + (d.markX[i] - d.minx) * k, my = oy + (d.maxy - d.markY[i]) * k;
			before = glyphs.Size();
			double sz = d.markKind[i] < 2 ? 4.0 : 3.0;
			Slab(mc[d.markKind[i]], left + mx * CELL - sz * CELL * 0.5, top - my * CELL + sz * CELL * 0.5, sz * CELL, sz * CELL, 64, 16);
			if (glyphs.Size() > before) { glyphs[before].bInvisible = true; marks.Push(glyphs[before]); }
		}
		origin = keep;
	}
	const LINEW = 1.7;          // a line's width on the card
	const RIM = 4.0;            // the sheet is so much larger than the drawing on every side: its top and foot rows never show
	const COMES = 28;           // tics the drawing comes in over
	// the drawing painted on its sheet: the same lines, in the same colors (graphics/rsqas/RQHLN, RQHLO)
	void Painted(RSQAS_InkPage ink, RSQAS_Page page, RSQAS_MapData d, int lane, double midz, double wide, double high)
	{
		let h = new("RSQAS_Plan");
		h.k = min(wide / max(1, d.maxx - d.minx), high / max(1, d.maxy - d.miny));
		h.midx = (d.minx + d.maxx) * 0.5; h.midy = (d.miny + d.maxy) * 0.5;
		h.kz = 0.001;
		h.Simplify(d, 170);
		double w = wide + RIM * 2, t = high + RIM * 2, dx = ink.iw / w, dz = ink.ih / t;
		for (int i = 0; i < h.ax.Size(); i++)
			ink.Thick((w * 0.5 + (h.ax[i] - h.midx) * h.k) * dx, (t * 0.5 - (h.ay[i] - h.midy) * h.k) * dz, (w * 0.5 + (h.bx[i] - h.midx) * h.k) * dx, (t * 0.5 - (h.by[i] - h.midy) * h.k) * dz,
				LINEW * dx, LINEW / page.stretch * dz, lane == 0 ? 0x38FF7C : 0xFF682C);
		ink.over = COMES;
		let g = page.Sheet("RSQAS_PosterSheet", RSQAS_PosterInk.CELLS + lane, (-w * 0.5, midz - t * 0.5, 0.3), (w * 0.5, midz - t * 0.5, 0.3), (0, 1, 0), t * page.stretch);
		if (g) glyphs.Push(g);
	}
	Array<Actor> marks;         // shown when the drawing is whole
	RSQAS_MapData dataL, dataR; // the two maps as read, for their holograms
	RSQAS_Hologram holoL, holoR;
	bool rested;
	RSQAS_HandBoard hands;      // the route map on the wall
	int sunk;                   // how far the boards have gone down
	// THE BOARDS GO DOWN with the wall they hang on (secret.zs); `z`: how far, all told. False: they do not hang yet
	bool Sink(int z)
	{
		if (!up) return false;
		if (z <= sunk) return true;
		for (int i = 0; i < glyphs.Size(); i++)
		{
			let g = glyphs[i];
			if (!g || abs(g.pos.x) > 240 || g.pos.y < 244 || g.pos.y > 256) continue;         // (240: a sheet of painted counts begins wider than its card)
			g.SetOrigin(g.pos - (0, 0, z - sunk), false);
			if (z >= 207) g.bInvisible = true;
		}
		eyeZ -= z - sunk;                                   // (the running words and figures are put by it)
		sunk = z;
		return true;
	}
	bool oneMap;                // the first stage: both lanes lead to one map, and it stands alone and large

	// a small picture beside a count: a sprite by name, its foot at `foot`
	void Icon(String sprite, double x, double foot, double tall)
	{
		TextureID t = TexMan.CheckForTexture(sprite, TexMan.Type_Sprite);
		if (!t.IsValid()) return;
		Vector2 sz = TexMan.GetScaledSize(t);
		double k = tall / max(1.0, sz.y) * fit;
		let g = Actor.Spawn("RSQAS_CardGlyph", (origin + right * (x * fit) + (0, -0.6), eyeZ + foot * fit), NO_REPLACE);
		if (g) { g.angle = faceAngle; g.picnum = t; g.scale = (k, k); glyphs.Push(g); }
	}

	// ONE LANE'S CARD: its middle at x on the back wall. colour: the lane's flat (the drawing), font: its small letters
	void Card(String m, double x, int lane)
	{
		let li = LevelInfo.FindLevelInfo(m);
		String name = li ? li.LookupLevelName() : m;
		String who = li ? li.AuthorName : "";
		let d = RSQAS_MapData.Read(m, SkillBit());
		if (d.ok) { if (lane == 0) dataL = d; else dataR = d; }
		fit = 0.68;
		origin = (x, 252);
		eyeZ = 112;
		Slab("textures/rsqas/RQAC10.png", -118, 140, 236, 270, 64, 16);       // its black sheet
		origin = (x, 249);
		tapeSpan = 0;
		// (owner 2026-12-26, of the count of the room: "Build it".) The tape's words and the three counts are painted, one sheet each (PaintedTape, PaintedRows): they
		// were some sixty to a hundred pictures a card, the tape's moved every tic. Without the painter they are pieces, as they were
		let ink = RSQAS_PosterInk.Get();
		let page = new("RSQAS_Page");
		page.mid = (origin, eyeZ); page.right = right; page.near = (0, -1); page.facing = faceAngle; page.size = fit; page.eye = 0; page.stretch = level.pixelstretch;
		String words = who != "" ? String.Format("%s   BY %s   ", name, who) : String.Format("%s   %s   ", name, m);
		if (ink) PaintedTape(ink.Text(lane), page, lane, 136, words, lane == 0 ? -1 : 1); else Tape(136, words, lane == 0 ? -1 : 1);
		// this card's words keep this card's place as they run (RunWords)
		for (int i = 0; i < tapeG.Size(); i++) { wG.Push(tapeG[i]); wX.Push(tapeX[i]); wZ.Push(tapeZ[i]); wDir.Push(tapeDir[i]); wOx.Push(x); wSpan.Push(tapeSpan); }
		tapeG.Clear(); tapeX.Clear(); tapeZ.Clear(); tapeDir.Clear();
		if (d.ok) Drawing(d, lane, 116);
		Row(name, "G", 0.42, -15);
		if (d.ok)
		{
			if (ink) PaintedRows(ink.Text(2 + lane), page, lane, String.Format("MONSTERS %5d", d.monsters), String.Format("ITEMS    %5d", d.items), String.Format("SECRETS  %5d", d.secrets));
			else
			{
				Row(String.Format("MONSTERS %5d", d.monsters), "A", 0.62, -34);
				Row(String.Format("ITEMS    %5d", d.items), "A", 0.62, -48);
				Row(String.Format("SECRETS  %5d", d.secrets), "A", 0.62, -62);
			}
			// beside each count, one of Doom's own: an imp's head height of monster, a medikit, and a mark for the unknown
			Icon(RSQAS_Game.Which() ? TexMan.GetName(RSQAS_Toy.ItemPic("ZombieMan")) : "TROOA1", -84, -45, 13);
			Icon(RSQAS_Game.Which() ? "PTN2A0" : "MEDIA0", -84, -58, 9);
			Slab("graphics/rsqas/RQCM063.png", -90, -62, 12, 12, 32, 32);
		}
		else Row(m, "A", 0.62, -34);
	}

	// THE TAPE, ITS WORDS PAINTED: the same band and edges (stagecard.zs Tape); the words once, a letter in every 16 dots, 64 to a line from row 16 down, in the tape
	// letters' own yellow. shaders/rsqas/tape.fp runs them along the sheet at the tape's own pace and gives each letter its dark edge
	void PaintedTape(RSQAS_InkPage ink, RSQAS_Page page, int lane, double top, String words, int dir)
	{
		Slab("graphics/rsqas/RQCHAZ.png", -TAPE_W, top, TAPE_W * 2, 2.2, 256, 8);
		Slab("textures/rsqas/RQAC02.png", -TAPE_W, top - 2.2, TAPE_W * 2, 9.6, 64, 16);
		Slab("graphics/rsqas/RQCHAZ.png", -TAPE_W, top - 11.8, TAPE_W * 2, 2.2, 256, 8);
		words = words.MakeUpper();
		int n = min(int(words.Length()), 2048);
		for (int i = 0; i < n; i++) ink.Sign(words.ByteAt(i), (i % 64) * 16, 16 + (i / 64) * 16, 1, 0xFFE840);
		ink.top.Push(RSQAS_InkPage.Nibs(n >> 8, (n >> 4) & 15, n & 15));
		ink.top.Push(RSQAS_InkPage.Nibs(dir > 0 ? 15 : 0, 0, 0));
		double foot = top - 3.6 - 16 * TAPE_S;
		let g = page.Sheet("RSQAS_TextSheet", lane, (-TAPE_W, foot, 1.2), (TAPE_W, foot, 1.2), (0, 1, 0), 16 * TAPE_S * page.stretch);
		if (g) glyphs.Push(g);
	}
	// THE THREE COUNTS, PAINTED, in the small letters' amber: two dots of the page to a dot of a letter, so the sheet is 1024 / ROWDOTS wide and 640 / ROWDOTS high,
	// the counts at its foot. (The figures no longer race before they stand: they come in with the rest.)
	const ROWDOTS = 3.2258;     // dots of the page to one of the card's units: 2 / 0.62, the size the counts were
	const ROWFOOT = -78.0;      // the sheet's foot on the card
	void PaintedRows(RSQAS_InkPage ink, RSQAS_Page page, int lane, String r0, String r1, String r2)
	{
		double wide = 1024 / ROWDOTS, tall = 640 / ROWDOTS;
		for (int k = 0; k < 3; k++)
		{
			String s = k == 0 ? r0 : k == 1 ? r1 : r2;
			s = s.MakeUpper();
			int n = s.Length();
			double y = (ROWFOOT + tall - (-34 - 14 * k)) * ROWDOTS;
			for (int i = 0; i < n; i++) ink.Sign(s.ByteAt(i), 512 - n * 16 + i * 32, y, 2, 0xFFB030);
		}
		ink.over = COMES;
		let g = page.Sheet("RSQAS_TextSheet", 2 + lane, (-wide * 0.5, ROWFOOT, 0.35), (wide * 0.5, ROWFOOT, 0.35), (0, 1, 0), tall * page.stretch);
		if (g) glyphs.Push(g);
	}

	static int SkillBit()
	{
		int sk = G_SkillPropertyInt(SKILLP_ACSReturn);
		return sk <= 1 ? 1 : sk == 2 ? 2 : 4;
	}

	// BETWEEN THE CARDS: the stage, and the route's fifteen places: the way come so far in gold, the two on offer white
	void Middle(RSQAS_Run run, int prev)
	{
		fit = 0.68;
		origin = (0, 252);
		eyeZ = 112;
		Slab("textures/rsqas/RQAC10.png", -68, 140, 136, 270, 64, 16);
		origin = (0, 249);
		// (owner 2026-12-26: "these ones", of what the first painting had left.) STAGE, the fifteen places and the seed are painted: two sheets, where they were 31 pictures
		let ink = RSQAS_PosterInk.Get();
		if (ink) { PaintedMiddle(ink, run, prev); Row(run.Stages(), "G", 0.8, 116); return; }
		Row("STAGE", "A", 0.7, 132);
		Row(run.Stages(), "G", 0.8, 116);
		for (int r = 0; r < RSQAS_Run.ROWS; r++)
			for (int c = 0; c <= r; c++)
			{
				bool offer = r == run.row && (run.row == 0 || c == prev || c == prev + 1);
				String tex = offer ? "textures/rsqas/RQAC00.png" : run.Took(r, c) ? "textures/rsqas/RQAC03.png" : "graphics/rsqas/RQHND.png";
				double w = offer ? 12 : 8;
				Slab(tex, (c - r * 0.5) * 18 - w * 0.5, 8 + r * 16 + w * 0.5, w, w, 64, 16);
			}
		Row(String.Format("SEED %06d", run.seed), "W", 0.42, -74);
	}

	// THE MIDDLE CARD, PAINTED. Its two sizes of letter do not go into one page: a letter's dot must be a whole number of the page's. So STAGE and the places
	// have one page, 5 dots across and 2 up to a dot of STAGE (the page's dots need not be square on the wall), and the seed another, 2 by 2. Shown by words.fp.
	const MIDDOTSX = 7.142857; const MIDDOTSZ = 2.857143;        // dots of the page to one of the card's units: 5 / 0.7 across, 2 / 0.7 up
	const MIDTOP = 140.0;                                // the first sheet's top on the card
	const SEEDDOTS = 4.761905; const SEEDFOOT = -86.0;   // 2 / 0.42; the second sheet's foot
	void PaintedMiddle(RSQAS_PosterInk ink, RSQAS_Run run, int prev)
	{
		let page = new("RSQAS_Page");
		page.mid = (origin, eyeZ); page.right = right; page.near = (0, -1); page.facing = faceAngle; page.size = fit; page.eye = 0; page.stretch = level.pixelstretch;
		let p = ink.Text(4);
		double wide = 1024 / MIDDOTSX, tall = 640 / MIDDOTSZ;
		String s = "STAGE";
		for (int i = 0; i < 5; i++) p.Sign(s.ByteAt(i), 512 - 200 + i * 80, (MIDTOP - 132) * MIDDOTSZ, 5, 0xFFB030, 2);
		for (int r = 0; r < RSQAS_Run.ROWS; r++)
			for (int c = 0; c <= r; c++)
			{
				bool offer = r == run.row && (run.row == 0 || c == prev || c == prev + 1);
				double w = offer ? 12 : 8;
				p.Box((wide * 0.5 + (c - r * 0.5) * 18 - w * 0.5) * MIDDOTSX, (MIDTOP - (8 + r * 16 + w * 0.5)) * MIDDOTSZ, w * MIDDOTSX, w * MIDDOTSZ, offer ? 0xFFFFFF : run.Took(r, c) ? 0xFFD040 : 0x542228);
			}
		let g = page.Sheet("RSQAS_TextSheet", 4, (-wide * 0.5, MIDTOP - tall, 0.3), (wide * 0.5, MIDTOP - tall, 0.3), (0, 1, 0), tall * page.stretch);
		if (g) glyphs.Push(g);
		let q = ink.Text(5);
		wide = 1024 / SEEDDOTS; tall = 640 / SEEDDOTS;
		s = String.Format("SEED %06d", run.seed);
		int n = s.Length();
		for (int i = 0; i < n; i++) q.Sign(s.ByteAt(i), 512 - n * 16 + i * 32, (SEEDFOOT + tall + 74) * SEEDDOTS, 2, 0xFFFFFF);
		g = page.Sheet("RSQAS_TextSheet", 5, (-wide * 0.5, SEEDFOOT, 0.3), (wide * 0.5, SEEDFOOT, 0.3), (0, 1, 0), tall * page.stretch);
		if (g) glyphs.Push(g);
	}

	override void WorldTick()
	{
		if (!up)
		{
			if (tries > 40 || level.maptime < 12 || level.maptime % 6) return;
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			if (!h || !h.inRoom || h.building) return;         // (a big megawad takes its time to read: that is no try)
			tries++;
			// a map he was in the middle of is drawn too: both halls lead back to it (owner 2026-12-24 16:21: "i have no map outlines now")
			bool back = h.resume && h.run && h.run.state == RSQAS_Run.PLAYING;
			if (!h.run || !h.run.valid || h.run.state != RSQAS_Run.CHOOSING && !back) return;
			block = TexMan.CheckForTexture("graphics/rsqas/RQAW127.png", TexMan.Type_Any);
			faceAngle = 270;
			right = (1, 0);
			Card(back ? h.run.Current() : h.run.Offer(h.prevCol, false), -124, 0);
			Card(back ? h.run.Current() : h.run.Offer(h.prevCol, true), 124, 1);
			Middle(h.run, h.prevCol);
			typing.Clear(); curW.Clear(); curH.Clear();
			oneMap = h.run.row == 0 || back;
			up = true; clock = 0; lockedAt = 0; sunk = 0;
			if (h.wallDown) Sink(int(RSQAS_SecretToy.TALL));     // ROUTE-2 (code read 2026-12-24): a new route's cards, and the wall is down: they are down with it, not in the air
			Console.Printf("RSQAS room art: %d pieces, %d of them the drawings", glyphs.Size(), reveal.Size());
			return;
		}
		clock++;
		// the tapes of both cards run (their words keep their own card's place: RunTapes moves them along `right` from
		// `origin`, so each card's words are moved by where they were put)
		for (int n = 0; n < 12 && reveal.Size() > 0; n++) { if (reveal[0]) reveal[0].bInvisible = false; reveal.Delete(0); }
		if (reveal.Size() == 0 && clock > COMES + 2 && marks.Size() > 0) { for (int i = 0; i < marks.Size(); i++) if (marks[i]) marks[i].bInvisible = false; marks.Clear(); }
		if (!rested && clock > 120 && reveal.Size() == 0 && digG.Size() == 0)
		{
			// all but the tapes' running words now stands still for good (hologram.zs Rest)
			rested = true;
			for (int i = 0; i < glyphs.Size(); i++) if (glyphs[i] && wG.Find(glyphs[i]) == wG.Size()) RSQAS_Hologram.Rest(glyphs[i]);
		}
		Far();
		if (!gone1) RunWords();
		Figures();
		// the holograms are worked out one after the other, so a big map does not hold up one tic for both
		if (clock == 2 && dataL)
			holoL = oneMap ? RSQAS_Hologram.Build(dataL, (0, 96), 344, 208, "Y", 0) : RSQAS_Hologram.Build(dataL, (-94, 96), 172, 208, "G", 0);
		if (clock == 4 && dataR && !oneMap) holoR = RSQAS_Hologram.Build(dataR, (94, 96), 172, 208, "R", 1);
		if (clock == 6 && !multiplayer && !hands)
		{
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			if (h && h.run && h.run.valid) hands = RSQAS_HandBoard.Hang(h, self);
		}
		if (hands) hands.Step();
		if (holoL) holoL.Step();
		if (holoR) holoR.Step();
	}
}
