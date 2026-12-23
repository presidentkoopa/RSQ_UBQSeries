// RSQ_ArcadeSystems -- THE ROUTE ROOM'S TWO CARDS (owner 2026-12-21 22:39, pointing at the room's boards and at his
// renders 03, 04 and 24: "monsters items and secrets, turn this shit up to 11. consider it an art project").
// For each of the two maps on offer the room now shows, on its back wall beside that map's lane:
//   a hazard tape with the map's name and author running along it;
//   THE MAP ITSELF, drawn from its own lines (its LINEDEFS and VERTEXES, read from the map's lumps without loading
//   it), in the lane's colour, coming in row by row;
//   its name; and MONSTERS, ITEMS and SECRETS, counted from its THINGS and SECTORS for the skill being played, the
//   figures racing and locking;
// and in the lane's mouth THE MAP'S OWN MONSTERS stand, at their true size: the kinds it holds most of, the big ones
// at the back. Between the cards: the stage, and the route's fifteen places with the way come so far.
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
		static const int n[] = { 3004, 9, 65, 3001, 3002, 58, 3006, 3005, 69, 3003, 68, 71, 66, 67, 64, 16, 7, 84 };
		static const String c[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Spectre", "LostSoul", "Cacodemon",
			"HellKnight", "BaronOfHell", "Arachnotron", "PainElemental", "Revenant", "Fatso", "Archvile", "Cyberdemon",
			"SpiderMastermind", "WolfensteinSS" };
		for (int i = 0; i < n.Size(); i++) if (n[i] == num) return c[i];
		return "";
	}
	static bool IsItem(int num)
	{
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
			int mk = num == 1 ? 0 : (num == 5 || num == 40) ? 2 : (num == 6 || num == 39) ? 3 : (num == 13 || num == 38) ? 4 : -1;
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
		want = false; placed = false; phase = 0; up = false; tries = 0; rested = false; hands = null; dataL = dataR = null; holoL = holoR = null;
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
	void Drawing(RSQAS_MapData d, int colour, double top)
	{
		let page = new("RSQAS_Page");
		page.mid = (origin, eyeZ); page.right = right; page.near = (0, -1); page.facing = faceAngle; page.size = fit; page.eye = 0; page.stretch = level.pixelstretch;
		double wide = GW * CELL, high = GH * CELL;
		int before = glyphs.Size();
		RSQAS_Plan.Draw(page, d, colour, 0, top - high * 0.5, 0.3, wide, high, 1.7, 170, glyphs);
		for (int i = before; i < glyphs.Size(); i++) { glyphs[i].bInvisible = true; reveal.Push(glyphs[i]); }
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
	Array<Actor> marks;         // shown when the drawing is whole
	RSQAS_MapData dataL, dataR; // the two maps as read, for their holograms
	RSQAS_Hologram holoL, holoR;
	bool rested;
	RSQAS_HandBoard hands;      // the route map on the wall
	int sunk;                   // how far the boards have gone down
	// THE BOARDS GO DOWN with the wall they hang on (secret.zs); `z`: how far, all told. The monsters in the halls' mouths stay. False: they do not hang yet
	bool Sink(int z)
	{
		if (!up) return false;
		if (z <= sunk) return true;
		for (int i = 0; i < glyphs.Size(); i++)
		{
			let g = glyphs[i];
			if (!g || abs(g.pos.x) > 206 || g.pos.y < 244 || g.pos.y > 256) continue;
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

	// a monster kind stood in the lane's mouth at its true size, facing the stand
	void StandIn(String cls, double x, double y)
	{
		class<Actor> c = cls;
		if (!c) return;
		c = Actor.GetReplacement(c);
		let def = GetDefaultByType(c);
		TextureID t; bool flip; Vector2 sc;
		if (def && def.SpawnState) [t, flip, sc] = def.SpawnState.GetSpriteTexture(1);
		if (!t.IsValid()) return;
		let s = level.PointInSector((x, y));
		let g = Actor.Spawn("RSQAS_CardGlyph", (x, y, s.floorplane.ZatPoint((x, y))), NO_REPLACE);
		if (g) { g.angle = 270; g.picnum = t; g.scale = def.scale; glyphs.Push(g); }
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
		Tape(136, who != "" ? String.Format("%s   BY %s   ", name, who) : String.Format("%s   %s   ", name, m), lane == 0 ? -1 : 1);
		// this card's words keep this card's place as they run (RunWords)
		for (int i = 0; i < tapeG.Size(); i++) { wG.Push(tapeG[i]); wX.Push(tapeX[i]); wZ.Push(tapeZ[i]); wDir.Push(tapeDir[i]); wOx.Push(x); wSpan.Push(tapeSpan); }
		tapeG.Clear(); tapeX.Clear(); tapeZ.Clear(); tapeDir.Clear();
		if (d.ok) Drawing(d, lane == 0 ? 7 : 8, 116);
		Row(name, "G", 0.42, -15);
		if (d.ok)
		{
			Row(String.Format("MONSTERS %5d", d.monsters), "A", 0.62, -34);
			Row(String.Format("ITEMS    %5d", d.items), "A", 0.62, -48);
			Row(String.Format("SECRETS  %5d", d.secrets), "A", 0.62, -62);
			// beside each count, one of Doom's own: an imp's head height of monster, a medikit, and a mark for the unknown
			Icon("TROOA1", -84, -45, 13);
			Icon("MEDIA0", -84, -58, 9);
			Slab("graphics/rsqas/RQCM063.png", -90, -62, 12, 12, 32, 32);
			// its monsters in the lane's mouth: the six kinds it holds most of, the tallest at the back
			double lx = lane == 0 ? -304 : 304;
			for (int n = 0; n < 6; n++)
			{
				int best = -1;
				for (int i = 0; i < d.kindNum.Size(); i++) if (d.kindCount[i] > 0 && (best < 0 || d.kindCount[i] > d.kindCount[best])) best = i;
				if (best < 0) break;
				d.kindCount[best] = 0;
				StandIn(RSQAS_MapData.MonsterOf(d.kindNum[best]), lx + ((n & 1) ? 56 : -56) * (1.0 - n * 0.06), 300 + n * 34);
			}
		}
		else Row(m, "A", 0.62, -34);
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
		Row("STAGE", "A", 0.7, 132);
		Row(String.Format("%d/%d", run.row + 1, RSQAS_Run.ROWS), "G", 0.8, 116);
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

	override void WorldTick()
	{
		if (!up)
		{
			if (tries > 40 || level.maptime < 12 || level.maptime % 6) return;
			tries++;
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			if (!h || !h.inRoom || h.building || !h.run || !h.run.valid || h.run.state != RSQAS_Run.CHOOSING) return;
			block = TexMan.CheckForTexture("graphics/rsqas/RQAW127.png", TexMan.Type_Any);
			faceAngle = 270;
			right = (1, 0);
			Card(h.run.Offer(h.prevCol, false), -124, 0);
			Card(h.run.Offer(h.prevCol, true), 124, 1);
			Middle(h.run, h.prevCol);
			typing.Clear(); curW.Clear(); curH.Clear();
			oneMap = h.run.row == 0;
			up = true; clock = 0; lockedAt = 0; sunk = 0;
			Console.Printf("RSQAS room art: %d pieces, %d of them the drawings", glyphs.Size(), reveal.Size());
			return;
		}
		clock++;
		// the tapes of both cards run (their words keep their own card's place: RunTapes moves them along `right` from
		// `origin`, so each card's words are moved by where they were put)
		for (int n = 0; n < 12 && reveal.Size() > 0; n++) { if (reveal[0]) reveal[0].bInvisible = false; reveal.Delete(0); }
		if (reveal.Size() == 0 && marks.Size() > 0) { for (int i = 0; i < marks.Size(); i++) if (marks[i]) marks[i].bInvisible = false; marks.Clear(); }
		if (!rested && clock > 120 && reveal.Size() == 0 && digG.Size() == 0)
		{
			// all but the tapes' running words now stands still for good (hologram.zs Rest)
			rested = true;
			for (int i = 0; i < glyphs.Size(); i++) if (glyphs[i] && wG.Find(glyphs[i]) == wG.Size()) RSQAS_Hologram.Rest(glyphs[i]);
		}
		RunWords();
		Figures();
		// the holograms are worked out one after the other, so a big map does not hold up one tic for both
		if (clock == 2 && dataL)
			holoL = oneMap ? RSQAS_Hologram.Build(dataL, (0, 96), 344, 208, "Y", 460) : RSQAS_Hologram.Build(dataL, (-94, 96), 172, 208, "G", 300);
		if (clock == 4 && dataR && !oneMap) holoR = RSQAS_Hologram.Build(dataR, (94, 96), 172, 208, "R", 300);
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
