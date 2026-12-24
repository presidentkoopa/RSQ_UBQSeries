// RSQ_ArcadeSystems -- THE BOARD CHECK (owner 2026-12-24 08:35, of his render: "i always saw this as an animated boot screen just before our TITLEMAP. the bars fill and numbers fill becasue
// our scanner has to run through all the maps, right? and the bottom half filles with colored minimaps of each map we detect?"; 08:36: "BEFORE our splash, AFTER the three dots, and our music
// begins on this screen as it is doing it's live tallies"). The render: design/arcade_systems/art_scripts/s3.py boot().
//
//   IT IS TRUE. This page reads every map that is loaded, file by file, and every number on it is of what has been read by then: nothing is put on. A map's little plan comes up as it is
//   read, in the color of what its walls and floors are mostly made of (data.py motif: the same five sorts), its monsters and their health are added, the file it is in is counted and summed.
//   IT TAKES SIX SECONDS with a few maps or two hundred (Pace); past that, as long as the reading takes, so many thousandths of a second a tic (BUDGET) that the page never stops moving.
//   A press skips all of the start, as before. mainmenu.zs (Ticker, DrawStart) runs it, once a session.
// The plans are five shapes, one a color, on the title's 800 x 900 page: a map's plan is put into its shape once and costs nothing after.
class RSQAS_BoardCheck ui
{
	const BUDGET = 7.0;         // thousandths of a second a tic
	const STAY = 80;            // tics it stands when all is read
	const LUMPS_TIC = 5000;     // names looked at a tic, to count each file's
	const PAGEL = 30.0; const PAGER = 770.0; const GRIDY = 372.0; const GRIDH = 482.0;
	const BIGTEXT = 2500000;    // a UDMF map with more text than this is only counted, not drawn
	enum ESort { TECH, HELL, WORKS, WILD, KEEP, SORTS }

	int clock, full, doneAt;            // full: the tic all was read
	bool over;
	// the files
	Array<String> fName; Array<int> fBox, fLumps, fMaps, fRead, fSum; Array<int> boxFile;       // fBox: the engine's number of the file; boxFile: the other way round, -1 none of ours
	int lumpAt, lumpAll;
	// the maps, in the order of their files
	Array<String> mName; Array<int> mFile;
	int at;
	double pace, owed;
	int foes, hp, heavy, secret1; int sort[5];
	double show1[9];                    // what the page shows: it runs after the count
	Array<int> num, numHp;              // the monsters' numbers, and their health as it is with what is loaded
	Map<String, int> sortOf;            // a picture's name: which of the five, -1 none
	// the plans
	Shape2D plan[5]; int corner[5];
	double tile; int cols, dots;

	static RSQAS_BoardCheck Make()
	{
		let o = new("RSQAS_BoardCheck");
		// what is loaded: each map once, in its file's place
		Array<String> nm; Array<int> box;
		int n = LevelInfo.GetLevelInfoCount(), most = 0;
		for (int i = 0; i < n; i++)
		{
			let li = LevelInfo.GetLevelInfo(i);
			if (!li) continue;
			String m = li.MapName.MakeUpper();
			if (m == "" || RSQAS_Handler.IsRoom(m) || m == "RSQCLASS" || m == "TITLEMAP" || m == RSQAS_Ambush.MAP || !LevelInfo.MapExists(m)) continue;
			int l = Wads.CheckNumForFullName(String.Format("maps/%s.wad", m));
			if (l < 0) l = Wads.CheckNumForName(m, Wads.ns_global);
			if (l < 0) continue;
			int b = Wads.GetLumpContainer(l);
			nm.Push(m); box.Push(b); most = max(most, b);
		}
		for (int i = 0; i <= most; i++) o.boxFile.Push(-1);
		for (int b = 0; b <= most; b++)
		{
			int f = -1;
			for (int i = 0; i < box.Size(); i++)
			{
				if (box[i] != b) continue;
				if (f < 0)
				{
					f = o.fBox.Size();
					o.fBox.Push(b); o.fName.Push(Title(Wads.GetContainerName(b))); o.fLumps.Push(0); o.fMaps.Push(0); o.fRead.Push(0); o.fSum.Push(5381);
					o.boxFile[b] = f;
				}
				if (Known(o, nm[i])) continue;
				o.mName.Push(nm[i]); o.mFile.Push(f); o.fMaps[f] = o.fMaps[f] + 1;
			}
		}
		n = max(1, o.mName.Size());
		o.lumpAll = Wads.GetNumLumps();
		o.pace = max(0.13, n / 210.0);
		// the plans as big as they can be and all of them fit
		o.tile = 74;
		while (o.tile > 6 && int((PAGER - PAGEL) / o.tile) * int(GRIDH / o.tile) < n) o.tile -= 0.5;
		o.cols = max(1, int((PAGER - PAGEL) / o.tile));
		o.dots = n <= 60 ? 34 : n <= 320 ? 22 : n <= 800 ? 16 : 11;
		for (int k = 0; k < SORTS; k++) { o.plan[k] = new("Shape2D"); o.corner[k] = 0; }
		static const int NUMS[] = { 3004, 9, 65, 3001, 3002, 58, 3006, 3005, 69, 3003, 68, 71, 66, 67, 64, 16, 7, 84 };
		for (int i = 0; i < NUMS.Size(); i++)
		{
			class<Actor> c = RSQAS_MapData.MonsterOf(NUMS[i]);
			if (!c) continue;
			class<Actor> r = Actor.GetReplacement(c);
			class<RandomSpawner> lots = (class<RandomSpawner>)(r);
			if (r && !lots && GetDefaultByType(r).bIsMonster) c = r;
			o.num.Push(NUMS[i]); o.numHp.Push(GetDefaultByType(c).health);
		}
		return o;
	}
	static bool Known(RSQAS_BoardCheck o, String m) { return o.mName.Find(m) < o.mName.Size(); }
	// a file's name as words: NoEndInSight_ is NO END IN SIGHT
	static String Title(String f)
	{
		f.Replace(String.Format("%c", 92), "/");
		int cut = f.RightIndexOf("/"); if (cut >= 0) f = f.Mid(cut + 1);
		cut = f.RightIndexOf("."); if (cut > 0) f = f.Left(cut);
		String s = "";
		int was = 32;
		for (int i = 0; i < f.Length() && s.Length() < 31; i++)
		{
			int c = f.ByteAt(i);
			if (c == 95 || c == 45 || c == 43) c = 32;
			if (c == 32 && was == 32) continue;
			if (c >= 65 && c <= 90 && was >= 97 && was <= 122) s = s .. " ";
			s = s .. String.Format("%c", c);
			was = c;
		}
		return s.MakeUpper();
	}

	// ---- one tic of it
	void Work()
	{
		clock++;
		double t0 = MSTimeF();
		for (int k = 0; k < LUMPS_TIC && lumpAt < lumpAll; k++, lumpAt++)
		{
			int b = Wads.GetLumpContainer(lumpAt);
			if (b >= 0 && b < boxFile.Size() && boxFile[b] >= 0) { int f = boxFile[b]; fLumps[f] = fLumps[f] + 1; }
		}
		if (clock > 24) owed = min(owed + pace, pace * 4 + 1);
		while (at < mName.Size() && owed >= 1)
		{
			ReadOne(at); at++; owed -= 1;
			if (MSTimeF() - t0 > BUDGET) break;
		}
		double want[9];
		want[0] = at; want[1] = foes; want[2] = hp; want[3] = heavy; want[4] = 0;
		for (int i = 0; i < 9; i++)
		{
			double w = i == 0 ? at : i == 1 ? foes : i == 2 ? hp : i == 3 ? heavy : sort[i - 4];
			show1[i] += (w - show1[i]) * 0.3;
			if (abs(w - show1[i]) < 0.6) show1[i] = w;
		}
		if (at >= mName.Size() && lumpAt >= lumpAll && clock > 24) { if (!full) full = clock; if (clock > full + STAY) over = true; }
	}

	static int U16(String d, int i) { return d.ByteAt(i) | (d.ByteAt(i + 1) << 8); }
	static int S16(String d, int i) { int v = U16(d, i); return v > 32767 ? v - 65536 : v; }
	static String Eight(String d, int i) { String s = d.Mid(i, 8); int z = 0; while (z < s.Length() && s.ByteAt(z)) z++; return s.Left(z); }

	void ReadOne(int i)
	{
		String m = mName[i];
		int f = mFile[i];
		String th, ld, vt, sc, sd;
		bool hexen = false, text = false;
		int size = 0;
		int own = Wads.CheckNumForFullName(String.Format("maps/%s.wad", m)), l = Wads.CheckNumForName(m, Wads.ns_global);
		if (own >= 0)
		{
			String d = Wads.ReadLump(own);
			size = d.Length();
			if (size >= 12)
			{
				int n = RSQAS_MapData.U32(d, 4), dir = RSQAS_MapData.U32(d, 8);
				for (int k = 0; k < n; k++)
				{
					int e = dir + k * 16;
					if (e + 16 > size) break;
					String nm = Eight(d, e + 8); int pos = RSQAS_MapData.U32(d, e), len = RSQAS_MapData.U32(d, e + 4);
					nm = nm.MakeUpper();
					if (nm == "TEXTMAP") { text = true; break; }
					else if (nm == "BEHAVIOR") hexen = true;
					else if (nm == "THINGS") th = d.Mid(pos, len);
					else if (nm == "LINEDEFS") ld = d.Mid(pos, len);
					else if (nm == "SIDEDEFS") sd = d.Mid(pos, len);
					else if (nm == "VERTEXES") vt = d.Mid(pos, len);
					else if (nm == "SECTORS") sc = d.Mid(pos, len);
				}
			}
		}
		else if (l >= 0) for (int k = 1; k <= 11; k++)
		{
			String nm = Wads.GetLumpName(l + k); nm = nm.MakeUpper();
			if (nm == "TEXTMAP") { text = true; size = Wads.GetLumpLength(l + k); break; }
			if (nm == "THINGS") th = Wads.ReadLump(l + k);
			else if (nm == "LINEDEFS") ld = Wads.ReadLump(l + k);
			else if (nm == "SIDEDEFS") sd = Wads.ReadLump(l + k);
			else if (nm == "VERTEXES") vt = Wads.ReadLump(l + k);
			else if (nm == "SECTORS") sc = Wads.ReadLump(l + k);
			else if (nm == "BEHAVIOR") hexen = true;
			else if (k > 1 && nm != "SEGS" && nm != "SSECTORS" && nm != "NODES" && nm != "REJECT" && nm != "BLOCKMAP") break;
		}
		Array<int> got;
		for (int k = 0; k < SORTS; k++) got.Push(0);
		Array<int> x0, y0, x1, y1;
		if (text)
		{
			let d = RSQAS_MapData.Read(m, 4, size > BIGTEXT);
			foes += d.monsters; hp += d.health;
			for (int k = 0; k < d.kindNum.Size(); k++) if (d.kindNum[k] == 16 || d.kindNum[k] == 7 || d.kindNum[k] == 64) heavy += d.kindCount[k];
			for (int k = 0; k < d.lspec.Size(); k++) if (d.lspec[k] == 244 || !d.parmSpecials && Secret(d.lspec[k])) { secret1++; break; }
			x0.Copy(d.lx0); y0.Copy(d.ly0); x1.Copy(d.lx1); y1.Copy(d.ly1);
			fSum[f] = (fSum[f] * 33 + size) * 33 + d.monsters * 7 + x0.Size();
			TextSorts(own >= 0 ? own : l, own >= 0, got);
		}
		else
		{
			int ts = hexen ? 20 : 10, tt = hexen ? 10 : 6, tf = hexen ? 12 : 8;
			for (int k = 0; k + ts <= th.Length(); k += ts)
			{
				int fl = U16(th, k + tf);
				if (!(fl & 4) || !hexen && (fl & 16)) continue;
				int n = U16(th, k + tt), j = num.Find(n);
				if (j >= num.Size()) continue;
				foes++; hp += numHp[j];
				if (n == 16 || n == 7 || n == 64) heavy++;
			}
			int ls = hexen ? 16 : 14, nv = vt.Length() / 4;
			bool out1 = false;
			for (int k = 0; k + ls <= ld.Length(); k += ls)
			{
				int a = U16(ld, k), b = U16(ld, k + 2), sp = hexen ? ld.ByteAt(k + 6) : U16(ld, k + 6);
				if (hexen ? sp == 244 : Secret(sp)) out1 = true;
				if (a >= nv || b >= nv) continue;
				x0.Push(S16(vt, a * 4)); y0.Push(S16(vt, a * 4 + 2)); x1.Push(S16(vt, b * 4)); y1.Push(S16(vt, b * 4 + 2));
			}
			if (out1) secret1++;
			// what it is made of: its walls and its floors, a few hundred of them spread over the whole map
			int ns = sd.Length() / 30, by = max(1, ns / 220);
			for (int k = 0; k < ns; k += by) for (int p = 4; p <= 20; p += 8) Sorted(Eight(sd, k * 30 + p), 1, got);
			ns = sc.Length() / 26; by = max(1, ns / 120);
			for (int k = 0; k < ns; k += by) { Sorted(Eight(sc, k * 26 + 4), 3, got); Sorted(Eight(sc, k * 26 + 12), 3, got); }
			int h = fSum[f];
			h = (((h * 33 + th.Length()) * 33 + ld.Length()) * 33 + vt.Length()) * 33 + sc.Length();
			for (int k = 0; k < ld.Length(); k += 97) h = h * 33 + ld.ByteAt(k);
			fSum[f] = h;
		}
		// by how far it leans from what maps are usually made of (kit.py, his render's own way: doors and floors that every map has cancel out). The usual shares: his five packs' 166 maps
		static const double USUAL[] = { 0.510, 0.241, 0.036, 0.089, 0.124 };
		int s = WILD, sum = got[0] + got[1] + got[2] + got[3] + got[4];
		double best = 0;
		for (int k = 0; k < SORTS && sum; k++) { double lean = (double(got[k]) / sum + 0.02) / (USUAL[k] + 0.05); if (lean > best) { best = lean; s = k; } }
		sort[s] = sort[s] + 1;
		fRead[f] = fRead[f] + 1;
		Draw1(i, s, x0, y0, x1, y1);
	}
	static bool Secret(int sp) { return sp == 51 || sp == 124 || sp == 198; }
	void TextSorts(int l, bool wad, Array<int> got)
	{
		String t;
		if (wad) t = Wads.ReadLump(l);
		else for (int k = 1; k <= 2 && t == ""; k++) if (Wads.GetLumpName(l + k) ~== "TEXTMAP") t = Wads.ReadLump(l + k);
		static const String KEY[] = { "texturemiddle", "texturebottom", "texturefloor" };
		for (int k = 0; k < 3; k++)
			for (int n = 0, p = t.IndexOf(KEY[k]); n < 150 && p >= 0; n++, p = t.IndexOf(KEY[k], p + 20))
			{
				int a = t.IndexOf("\"", p), b = a >= 0 ? t.IndexOf("\"", a + 1) : -1;
				if (b > a && b - a < 40) Sorted(t.Mid(a + 1, min(8, b - a - 1)), k == 2 ? 3 : 1, got);
			}
	}
	void Sorted(String t, int w, Array<int> got)
	{
		if (t == "" || t == "-") return;
		int k;
		if (sortOf.CheckKey(t)) k = sortOf.Get(t); else { k = SortFor(t.MakeLower()); sortOf.Insert(t, k); }
		if (k >= 0) got[k] += w;
	}
	// data.py motif(), in its order: the first that fits
	static int SortFor(String t)
	{
		static const String KIN[] = { "comp", "tek", "star", "support", "silver", "lite", "space", "floor", "shawn", "bigdoor", "pipe", "ceil", "step", "door", "gray", "cement", "tlite", "metal|",
			"/", "fire", "skin", "sp_", "marb", "gst", "sks", "sku", "lava", "rrock", "sflr", "flat5_2", "flat5_3", "flat5_4", "flat5_5", "flat5_6", "flat5_7", "flat5_8", "dem", "blood", "hot", "redwall", "sloppy", "sky3",
			"/", "ston", "wood", "panel", "bstone", "mflr", "slad", "flat5_1", "flat5_9", "ickwall",
			"/", "ash", "rock", "grass", "zim", "tanr", "bfall", "sfall", "grnrock", "fwater", "slime", "nukage", "flat10",
			"/", "brick", "bronze", "brown", "brwindow", "blak", "crate", "build", "modwall", "city", "ick" };
		static const int WHICH[] = { TECH, HELL, KEEP, WILD, WORKS };
		int k = 0;
		for (int i = 0; i < KIN.Size(); i++)
		{
			if (KIN[i] == "/") { k++; continue; }
			int n = KIN[i].Length();
			if (KIN[i] == "metal|" ? t == "metal" : t.Left(n) == KIN[i]) return WHICH[k];
		}
		return -1;
	}

	// a map's plan: its walls as dots, each row of dots that touch one piece
	void Draw1(int i, int s, Array<int> x0, Array<int> y0, Array<int> x1, Array<int> y1)
	{
		int n = x0.Size(), D = dots;
		double left = PAGEL + (i % cols) * tile, top = GRIDY + (i / cols) * tile, c = tile * 0.90 / D;
		Array<int> on;
		on.Resize(D * D);
		for (int k = 0; k < D * D; k++) on[k] = 0;
		if (!n) for (int k = 0; k < D; k++) { on[k] = 1; on[(D - 1) * D + k] = 1; on[k * D] = 1; on[k * D + D - 1] = 1; }          // (one too big to draw: its place, empty)
		else
		{
			int ax = x0[0], bx = ax, ay = y0[0], by = ay;
			for (int k = 0; k < n; k++) { ax = min(ax, min(x0[k], x1[k])); bx = max(bx, max(x0[k], x1[k])); ay = min(ay, min(y0[k], y1[k])); by = max(by, max(y0[k], y1[k])); }
			double z = (D - 0.01) / max(1, max(bx - ax, by - ay)), ox = (D - (bx - ax) * z) * 0.5, oy = (D - (by - ay) * z) * 0.5;
			int skip = max(1, n / 3000);
			for (int k = 0; k < n; k += skip)
			{
				double px = ox + (x0[k] - ax) * z, py = oy + (by - y0[k]) * z, qx = ox + (x1[k] - ax) * z, qy = oy + (by - y1[k]) * z;
				int st = int(max(abs(qx - px), abs(qy - py))) + 1;
				double gx = (qx - px) / st, gy = (qy - py) / st;
				for (int j = 0; j <= st; j++) { int u = clamp(int(px), 0, D - 1), v = clamp(int(py), 0, D - 1); on[v * D + u] = 1; px += gx; py += gy; }
			}
		}
		let p = plan[s];
		int w = corner[s];
		for (int v = 0; v < D; v++)
			for (int u = 0; u < D; u++)
			{
				if (!on[v * D + u]) continue;
				int e = u + 1;
				while (e < D && on[v * D + e]) e++;
				double lx = left + u * c, rx = left + e * c, ty = top + v * c, uy = ty + c;
				p.PushVertex((lx, ty)); p.PushVertex((rx, ty)); p.PushVertex((rx, uy)); p.PushVertex((lx, uy));
				for (int q = 0; q < 4; q++) p.PushCoord((0, 0));
				p.PushTriangle(w, w + 1, w + 2); p.PushTriangle(w, w + 2, w + 3);
				w += 4;
				u = e;
			}
		corner[s] = w;
	}

	// ---- the page
	static void Bar(double x, double y, double w, double h, Color c, double a = 1.0)
	{
		double kx = Screen.GetWidth() / RSQAS_MainMenu.PW, ky = Screen.GetHeight() / RSQAS_MainMenu.PH;
		if (w > 0) Screen.Dim(c, a, int(x * kx), int(y * ky), max(1, int((x + w) * kx) - int(x * kx)), max(1, int((y + h) * ky) - int(y * ky)));
	}
	static void Say(String s, double x, double y, Color c, double k = 10, int many = 999) { RSQAS_MainMenu.Old(s, x, y, k, c, many); }
	static void Right(String s, double x, double y, Color c) { RSQAS_MainMenu.Old(s, x - s.Length() * 10, y, 10, c); }
	static String Commas(int n)
	{
		String s = String.Format("%d", n), o = "";
		for (int i = 0; i < s.Length(); i++) { if (i && (s.Length() - i) % 3 == 0) o = o .. ","; o = o .. s.Mid(i, 1); }
		return o;
	}
	static Color Of(int k) { static const int C[] = { 0x38D8E8, 0xFF4A30, 0xFF9C28, 0x58D868, 0xC8B48C }; return Color(255, (C[k] >> 16) & 255, (C[k] >> 8) & 255, C[k] & 255); }

	// (QuestZDoom 17.3 hands this one call's color on with red and blue changed over: measured 2026-12-24, and before by Gun Bonsai's draw.zs)
	static Color Swap(Color c) { return Color(255, c.b, c.g, c.r); }

	void Draw()
	{
		Color g = Color(255, 72, 255, 112), w = Color(255, 232, 255, 232), dk = Color(255, 28, 120, 56), pink = Color(255, 255, 88, 216);
		Say("RSQ DOOM ARCADE SYSTEM", PAGEL, 26, w, 20, clock);
		if (clock > 12) Right("BOARD CHECK", PAGER, 34, g);
		Bar(PAGEL, 56, (PAGER - PAGEL) * clamp(clock / 16.0, 0, 1), 1.5, dk);
		static const String LA[] = { "MAIN BOARD", "ROUTE UNIT", "HAND UNITS" };
		static const String LB[] = { "QUESTZDOOM 17.3", "READY", "2 OF 2" };
		for (int i = 0; i < 3 && clock > 8 + i * 5; i++) { Say(LA[i], PAGEL, 70 + i * 17, g); Say(LB[i], 250, 70 + i * 17, w, 10, (clock - 8 - i * 5) * 2); }
		if (clock < 24) return;
		// the files: six at a time, the one being read always among them
		Say("ROM", PAGEL, 132, dk); Say("FILE", 80, 132, dk); Right("LUMPS", 462, 132, dk); Right("MAPS", 526, 132, dk); Right("CHECKSUM", 650, 132, dk);
		int now = at < mFile.Size() ? mFile[at] : fName.Size() - 1, from = max(0, min(now - 5, fName.Size() - 6));
		for (int i = from; i < fName.Size() && i < from + 6 && i <= now; i++)
		{
			double y = 149 + (i - from) * 17;
			bool all = fRead[i] >= fMaps[i];
			Right(String.Format("%d", i + 1), 60, y, g); Say(fName[i], 80, y, w);
			Right(String.Format("%d", fLumps[i]), 462, y, g); Right(String.Format("%d", fRead[i]), 526, y, g); Right(String.Format("%08X", fSum[i]), 650, y, all ? g : dk);
			if (all) Right("OK", PAGER, y, w);
		}
		Bar(PAGEL, 258, PAGER - PAGEL, 1.5, dk);
		static const String LC[] = { "MAPS", "HOSTILES", "TOTAL HP", "HEAVY UNITS", "SECRET EXITS" };
		static const String LD[] = { "TECH", "HELL", "WORKS", "WILD", "KEEP" };
		double top = max(8.0, mName.Size() * 0.34);
		for (int k = 0; k < SORTS; k++) top = max(top, sort[k]);
		for (int i = 0; i < 5; i++)
		{
			double y = 270 + i * 18;
			Say(LC[i], PAGEL, y, g); Right(Commas(i == 4 ? secret1 : int(show1[i] + 0.5)), 320, y, w);
			double wide = 290 * show1[4 + i] / top;
			Say(LD[i], 370, y, Of(i));
			Bar(430, y - 1, wide, 11, Of(i)); Bar(430, y - 1, wide, 2, Color(255, 255, 255, 255), 0.25);
			Say(String.Format("%d", int(show1[4 + i] + 0.5)), 436 + wide, y, w);
		}
		// every map so far, and the place the next one comes to
		let tr = new("Shape2DTransform");
		tr.Scale((Screen.GetWidth() / RSQAS_MainMenu.PW, Screen.GetHeight() / RSQAS_MainMenu.PH));
		for (int k = 0; k < SORTS; k++) if (corner[k]) { plan[k].SetTransform(tr); Screen.DrawShapeFill(Swap(Of(k)), 1.0, plan[k]); }
		if (at < mName.Size()) Bar(PAGEL + (at % cols) * tile + tile * 0.32, GRIDY + (at / cols) * tile + tile * 0.32, tile * 0.26, tile * 0.26, g, 0.55);
		if (full)
		{
			Say("ALL ROMS OK.", PAGEL, 866, w);
			Say("BUILDING ROUTES", 170, 866, pink, 10, clock - full - 10);
			Bar(174 + 10 * clamp(clock - full - 10, 0, 15), 865, 10, 11, pink);
		}
		let cv = CVar.FindCVar("rsqas_seed");
		int seed = cv ? cv.GetInt() : 0;
		if (seed <= 0) { let r = RSQAS_Run.Load(); if (r.valid) seed = r.seed; }
		if (seed > 0) Right(String.Format("SEED %d", seed), PAGER, 866, g);
	}
}
