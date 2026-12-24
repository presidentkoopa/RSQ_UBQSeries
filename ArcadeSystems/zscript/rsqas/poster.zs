// RSQ_ArcadeSystems -- THE POSTERS (owner 2026-12-23 12:58: "two of these are similar to a screen we already have but i want to build out that wall more ...
// these cards are cool, but we could need to geenrate them for every map ever made?"). None is made ahead: the route map (routemap.zs) puts each one
// together on the spot, for whatever map is loaded:
//   a sunburst in one of sixteen pairs of colors, by the map's name (tools/arcade/poster_art.py)
//   THE INK: the map's own outline, its name, its slot and its strength; a map that is won has its time and its kills there too
//   its toughest monster, in the color of RSQ's ladder that its strength comes to
//   its frame
// Five or six actors a poster, where the lines and the letters alone would be ninety.
//
// THE INK is painted into a canvas, one a poster, as RSQ Droplets and RSQ Gore paint their floors (Droplets/zscript/rsdr/paint.zs has the engine's lines): in VR
// a picture drawn into a canvas lands anywhere, but a clip rectangle is cut in the canvas's own dots. So every line and every letter is rectangles cut
// out of one very large white quad. Painted once, FILLS rectangles a tic, and shown by shaders/rsqas/poster.fp on a clear sheet. Two marks in its corners tell
// the shader which way up this driver holds it.
class RSQAS_InkPage play
{
	Array<int> a, b, c;         // x | y << 16, width | height << 16, color
	int gen;
	void Box(double x, double y, double w, double h, int col)
	{
		int x0 = clamp(int(round(x)), 0, RSQAS_PosterInk.INKW), y0 = clamp(int(round(y)), RSQAS_PosterInk.EDGE, RSQAS_PosterInk.INKH - RSQAS_PosterInk.EDGE);
		int x1 = clamp(int(round(x + w)), 0, RSQAS_PosterInk.INKW), y1 = clamp(int(round(y + h)), RSQAS_PosterInk.EDGE, RSQAS_PosterInk.INKH - RSQAS_PosterInk.EDGE);
		if (x1 <= x0 || y1 <= y0 || a.Size() >= RSQAS_PosterInk.MOST) return;
		a.Push(x0 | (y0 << 16)); b.Push((x1 - x0) | ((y1 - y0) << 16)); c.Push(col);
	}
	// a line two dots thick, as the runs it is made of
	void Line(double x0, double y0, double x1, double y1, int col)
	{
		double dx = x1 - x0, dy = y1 - y0;
		bool flat = abs(dx) >= abs(dy);
		int n = int(min(abs(dx), abs(dy)) / 2) + 1;
		for (int i = 0; i < n && i < 200; i++)
		{
			double p = x0 + dx * i / n, q = y0 + dy * i / n, sx = dx / n, sy = dy / n;
			if (flat) Box(min(p, p + sx) - 1, q + sy * 0.5 - 1, abs(sx) + 2, 2, col); else Box(p + sx * 0.5 - 1, min(q, q + sy) - 1, 2, abs(sy) + 2, col);
		}
	}
	// letters 16 dots wide; side: -1 from x on, 0 round it, 1 up to it
	void Word(String s, double x, double y, int col, int side = 0)
	{
		int n = s.Length();
		double left = side < 0 ? x : side > 0 ? x - n * 16 : x - n * 8;
		for (int i = 0; i < n; i++)
		{
			int ch = s.ByteAt(i);
			if (!RSQAS_InkFont.Has(ch)) continue;
			int f = RSQAS_InkFont.FROM[ch - 33], m = RSQAS_InkFont.MANY[ch - 33];
			for (int k = f; k < f + m; k++)
			{
				int r = RSQAS_InkFont.CUTS[k];
				Box(left + i * 16 + (r & 15), y + ((r >> 4) & 15), ((r >> 8) & 15) + 1, ((r >> 12) & 15) + 1, col);
			}
		}
	}
}

class RSQAS_PosterInk : EventHandler
{
	const CELLS = 19;           // fifteen on the wall, and four for the ones he has torn off (ANIMDEFS.poster, MODELDEF.poster, GLDEFS.poster, TEXTURES.poster)
	const INKW = 256; const INKH = 368;
	const EDGE = 6;             // the marks' rows, top and bottom
	const FILLS = 240;          // rectangles a tic
	const MOST = 900;           // and a poster
	RSQAS_InkPage inkOf[CELLS];
	bool live[CELLS]; int freed[CELLS], made;

	static RSQAS_PosterInk Get() { return RSQAS_PosterInk(EventHandler.Find("RSQAS_PosterInk")); }
	// a clean page: the one that has been free the longest, -1 none
	int Take()
	{
		int k = -1;
		for (int i = 0; i < CELLS; i++) if (!live[i] && (k < 0 || freed[i] < freed[k])) k = i;
		if (k < 0) return -1;
		live[k] = true;
		inkOf[k] = new("RSQAS_InkPage");
		inkOf[k].gen = ++made;
		return k;
	}
	void Give(int k) { if (k >= 0 && k < CELLS) { live[k] = false; freed[k] = ++made; } }
	void GiveAll() { for (int i = 0; i < CELLS; i++) { if (live[i]) Give(i); inkOf[i] = null; } }

	ui transient Canvas uCv[CELLS];
	ui transient int uGen[CELLS], uAt[CELLS];
	ui transient TextureID uWhite;
	ui transient Shape2DTransform uXf;

	ui void Fill(Canvas c, int x0, int y0, int x1, int y1, Color col)
	{
		c.DrawTexture(uWhite, false, -3000, -3000, DTA_DestWidth, 6512, DTA_DestHeight, 6512, DTA_ClipLeft, x0, DTA_ClipTop, y0, DTA_ClipRight, x1, DTA_ClipBottom, y1, DTA_Color, col);
	}
	override void UiTick()
	{
		if (!made || automapactive) return;                   // (with the automap's fixed pitch the plane it is drawn on can turn edge on to the eye)
		if (!uXf)
		{
			uWhite = TexMan.CheckForTexture("graphics/rsqas/poster/RQPSWHT.png", TexMan.Type_Any);
			uXf = new("Shape2DTransform");
			uXf.Scale((16, 16));
		}
		int left = FILLS;
		for (int k = 0; k < CELLS && left > 0; k++)
		{
			let s = inkOf[k];
			if (!s || (uGen[k] == s.gen && uAt[k] >= s.a.Size())) continue;
			if (!uCv[k]) uCv[k] = TexMan.GetCanvas(String.Format("RQPSC%02d", k));
			let c = uCv[k];
			if (!c) continue;
			c.SetTransform(uXf);
			if (uGen[k] != s.gen)
			{
				Fill(c, 0, 0, INKW, INKH, 0xFF000000);
				Fill(c, 0, 0, 12, 4, 0xFFFF00FF); Fill(c, 0, INKH - 4, 12, INKH, 0xFF00FF00);
				uGen[k] = s.gen; uAt[k] = 0; left -= 3;
			}
			for (; uAt[k] < s.a.Size() && left > 0; left--)
			{
				int i = uAt[k]++, x = s.a[i] & 0xFFFF, y = s.a[i] >> 16;
				Fill(c, x, y, x + (s.b[i] & 0xFFFF), y + (s.b[i] >> 16), 0xFF000000 | s.c[i]);
			}
			c.ClearTransform();
		}
	}
}

class RSQAS_PosterSheet : RSQAS_CardGlyph { Default { -WALLSPRITE } }                                   // models/rsqas/sheet.md3 with one canvas each (MODELDEF.poster)
class RSQAS_PosterShade : RSQAS_CardGlyph { Default { -BRIGHT RenderStyle "Translucent"; Alpha 0.5; } }     // the dark over the ones that are not for now

class RSQAS_Poster play
{
	const DOTSUP = 184.0;        // a poster in its own dots, up; the band its name stands on begins at BAND
	const BAND = 141.0;
	// ---- WHO IS ON IT. The toughest of Doom's kinds that stand in the map (their number in the bestiary, -1 none it knows) ...
	static int Toughest(RSQAS_MapData d)
	{
		int best = -1, most = 0;
		for (int i = 0; d && i < d.kindNum.Size(); i++)
		{
			String n = RSQAS_MapData.MonsterOf(d.kindNum[i]);
			class<Actor> c = n;
			if (!c) continue;
			int h = GetDefaultByType(c).health, f = RSQAS_Game.Which() ? RSQAS_Game.SitsFor(n) : RSQAS_Bestiary.Own(n);
			if (f >= 0 && f < RSQAS_Bestiary.FAMS && h > most) { most = h; best = f; }
		}
		return best;
	}
	// ... and its color: the ladder, Common to White, by all the health in the map (the steps of his picture's hundred and sixty six)
	static int Tier(int hp)
	{
		static const int UPTO[] = { 4500, 7500, 10500, 14500, 16500, 18500, 21500, 25000, 27500, 32500, 38000, 51500 };
		for (int i = 0; i < UPTO.Size(); i++) if (hp < UPTO[i]) return i + 1;
		return 13;
	}
	// its picture on a page, standing on `foot`, as large as the room it has: RSQ Monsters' own body of that color, or a painted one (RSQAS_Look); with neither
	// loaded Doom's picture under a tint (TRNSLATE.poster)
	static Actor Beast(RSQAS_Page p, int fam, int tier, double cx, double foot, double t, double wide, double tall)
	{
		let b = RSQAS_Bestiary.Get();
		if (!b || fam < 0 || fam >= RSQAS_Bestiary.FAMS) return null;
		let r = new("RSQAS_BestRec");
		r.fam = fam; r.tier = clamp(tier, 1, 13); r.ladder = true;
		State s; int lk; [s, lk] = b.Stance(r);
		if (!s) return null;
		TextureID x, plain; bool fl, fl2;
		[x, fl] = RSQAS_Look.Of(s, lk);
		if (!x.IsValid()) return null;
		[plain, fl2] = RSQAS_Look.Of(s, 0);
		Vector2 sz = TexMan.GetScaledSize(x), o = TexMan.GetScaledOffset(x);
		double k = min(wide / max(1.0, sz.x), tall / max(1.0, sz.y));
		let g = Actor.Spawn("RSQAS_CardGlyph", p.At(cx - sz.x * k * 0.5 + (fl ? sz.x - o.x : o.x) * k, foot + (sz.y - o.y) * k, t), NO_REPLACE);
		if (!g) return null;
		g.angle = p.facing; g.picnum = x; g.bXFlip = fl; g.scale = (k * p.size, k * p.size);
		if (lk > 1 && x == plain) g.A_SetTranslation(String.Format("rsqaspm%d", lk));
		return g;
	}

	// ---- WHAT IS WRITTEN ON IT
	static String Plain(String s)
	{
		s = s.MakeUpper();
		String o = "";
		for (int i = 0; i < int(s.Length()) && int(o.Length()) < 60; i++)
		{
			int k = s.ByteAt(i);
			if (k == 28) { if (i + 1 < int(s.Length()) && s.ByteAt(i + 1) == 91) while (i < int(s.Length()) && s.ByteAt(i) != 93) i++; else i++; continue; }     // a color code
			if (RSQAS_InkFont.Has(k)) o = o .. String.Format("%c", k);
			else if (k == 32 && o != "") o = o .. " ";
		}
		return o;
	}
	const LETTERS = 15;         // in a line
	static String, String Two(String s)
	{
		if (int(s.Length()) <= LETTERS) return s, "";
		Array<String> w; s.Split(w, " ", TOK_SKIPEMPTY);
		String a = "", b = "";
		for (int i = 0; i < w.Size(); i++)
		{
			if (b == "" && int(a.Length() + w[i].Length()) + (a == "" ? 0 : 1) <= LETTERS) a = a .. (a == "" ? "" : " ") .. w[i];
			else b = b .. (b == "" ? "" : " ") .. w[i];
		}
		if (a == "") { a = b.Left(LETTERS); b = b.Mid(LETTERS); }
		return a, b.Left(LETTERS);
	}
	static int Hash(String s) { int h = 7; for (int i = 0; i < int(s.Length()); i++) h = (h * 31 + s.ByteAt(i)) & 0x3FFFFFF; return h; }

	static void Ink(RSQAS_InkPage k, RSQAS_MapData d, String name, String slot, int light, String tm, String kl)
	{
		String a, b; [a, b] = Two(Plain(name));
		bool won = tm != "";
		double y = 288;
		if (b == "") k.Word(a, 128, y + (won ? 2 : 9), 0xFFFFFF);
		else { k.Word(a, 128, y, 0xFFFFFF); k.Word(b, 128, y + 17, 0xFFFFFF); }
		if (won) { double at = b == "" ? y + 24 : y + 35; k.Word(tm, 10, at, 0xFFE650, -1); k.Word(kl, 246, at, 0x46FFFF, 1); }
		k.Word(slot.Left(8), 10, 343, light, -1);
		if (d && d.health > 0) k.Word(d.health >= 100000000 ? "" : String.Format("%dK", (d.health + 500) / 1000), 246, 343, light, 1);
		// its outline, last: a page that is full loses a wall and not a letter
		if (d && d.ok)
		{
			let h = new("RSQAS_Plan");
			double wide = 224, high = 226;                      // (its dots stand as high as they are wide)
			h.k = min(wide / max(1, d.maxx - d.minx), high / max(1, d.maxy - d.miny));
			h.midx = (d.minx + d.maxx) * 0.5; h.midy = (d.miny + d.maxy) * 0.5;
			h.kz = 0.001; h.outline = true;
			h.Simplify(d, 80);
			for (int i = 0; i < h.ax.Size(); i++)
				k.Line(128 + (h.ax[i] - h.midx) * h.k, 134 - (h.ay[i] - h.midy) * h.k, 128 + (h.bx[i] - h.midx) * h.k, 134 - (h.by[i] - h.midy) * h.k, light);
		}
	}
}
