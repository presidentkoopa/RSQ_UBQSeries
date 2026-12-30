// RSQ_ArcadeSystems -- THE MAP AS A HOLOGRAM (owner 2026-12-21 23:06, with his render 09: "im looking for this next time
// we pick this upo"). The level itself, a glowing wireframe model standing in the route room's pit in front of the
// stand: its walls with their height, its floors at their own levels, seen from above. In it, small lights for its
// monsters (yellow) and items (blue-white), a mark over each secret place, its keys on short stalks in their colours,
// START on a green stalk and EXIT on a gold one. It stands over a projector in the pit, in the projector's light, and
// rises out of its floor from the near side to the far one when the room opens. The name and the counts are on the
// card behind and above it (roomart.zs). Two maps on offer: two holograms, the left lane's green, the right one's
// orange. The first stage has one map: it stands alone, large, in gold.
//
// HOW (owner 2026-12-26: "modern maps are M A S S I V E", "Rebuild them"). Each wall was a sheet of its own, hundreds of them, each drawn by itself for each eye.
// Now the walls and the lights of the monsters and items are painted once into one picture that keeps every wall's foot and top, and ONE model shows it, whatever the
// size of the map: Walls() below, shaders/rsqas/holo.fp, tools/arcade/holo_model.py. The lines are first made simple: their ends are pulled to a grid as fine as the
// picture, doubles and specks dropped, and runs of walls in a line joined. A two-sided line is drawn only where the floor steps, as the step.
// (fallmap.zs, the continue screen's tilted map, still stands on sheets, and uses Simplify, Size and the arrays here.)
// Nothing blinks; the camera is not touched; nothing here can be walked into.
class RSQAS_HoloPiece : RSQAS_Glyph
{
	Default { +NOSAVEGAME RenderStyle "Add"; }
}
class RSQAS_HoloDot : RSQAS_HoloPiece
{
	Default { -WALLSPRITE +FORCEXYBILLBOARD }
}
class RSQAS_HoloFlat : RSQAS_HoloPiece
{
	Default { -WALLSPRITE +FLATSPRITE }
}
class RSQAS_HoloBeam : RSQAS_HoloPiece
{
	Default { -WALLSPRITE }
}

class RSQAS_HoloSheets : RSQAS_HoloPiece { Default { -WALLSPRITE } }       // models/rsqas/holo_wide.md3, holo_half.md3: a frame for each page and size (MODELDEF.poster)

class RSQAS_Hologram play
{
	const BASE_Z = -10.0;       // the lowest floor's height in the room
	const PIT_Z = -40.0;        // the projector's (tools/arcade/mkroom.py PIT)
	const GROW = 14;            // tics a wall takes to rise
	const MOSTWALLS = 900;      // painted, so they cost nothing once they are there
	const SWEEP = 40;           // tics from the first wall starting to the last one starting

	// a wall, simplified: its ends (map units), its foot and its height (room units), the floors before and behind it
	Array<double> ax, ay, bx, by, foot, tall;
	Array<Actor> wall;
	Array<int> startAt;
	Array<Actor> later;         // the lights, stalks and words: shown once the walls stand
	Array<Actor> base;          // the projector's own: its beam, its two flat sheets, its light
	int lightSize;
	bool isAway;                // put away for another (handboard.zs)
	Actor scan;                 // the sheet of light that travels slowly up and down through it
	double k, kz, midx, midy, minFloor, top;
	Vector2 mid;
	String hue;
	int age;
	bool risen;
	// THE QUIET ONE (owner 2026-12-25: "too much is going on and it needs to quiet down", "The holograms and that main room matter the most."): the holograms in the
	// pit. Small steps are left out, a run of walls that bends a little or whose floor changes a little is one wall, and past MOSTWALLS of them the shortest inner
	// steps go first and the outer walls stay. A third of the lights
	bool quiet;
	bool outline;               // only the map's outer walls, and never on a coarser grid: too many, and the shortest go (small plans)

	Vector2 Place(double x, double y) { return (mid.x + (x - midx) * k, mid.y + (y - midy) * k); }
	double FloorZ(double f) { return BASE_Z + (f - minFloor) * kz; }

	static RSQAS_Hologram Build(RSQAS_MapData d, Vector2 mid, double wide, double deep, String hue, int page)       // page: 0 the left one's picture, 1 the right one's, 2 the route map's
	{
		let h = new("RSQAS_Hologram");
		h.mid = mid; h.hue = hue; h.quiet = true;
		h.midx = (d.minx + d.maxx) * 0.5; h.midy = (d.miny + d.maxy) * 0.5;
		h.k = min(wide / max(1, d.maxx - d.minx), deep / max(1, d.maxy - d.miny));
		// the floors' own heights are kept, drawn taller than they are so they read at this size, but never a tower
		double lo = 1e9, hi = -1e9;
		for (int i = 0; i < d.la.Size(); i++)
		{
			for (int q = 0; q < 2; q++)
			{
				int s = q ? d.lback[i] : d.lfront[i];
				if (s < 0) continue;
				lo = min(lo, d.sfloor[s]); hi = max(hi, d.sfloor[s]);
			}
		}
		if (lo > hi) lo = hi = 0;
		h.minFloor = lo;
		h.kz = min(h.k * 2.0, 34.0 / max(1.0, hi - lo));
		h.Simplify(d, MOSTWALLS);
		h.Walls(page, wide, deep);
		h.Things(d);
		h.Projector(wide, deep);
		Console.Printf("RSQAS hologram: %d lines painted as %d walls in %d strokes, %d marks", d.la.Size(), h.ax.Size(), h.ink ? h.ink.a.Size() : 0, h.later.Size());
		return h;
	}

	// ---- the lines made simple
	void Simplify(RSQAS_MapData d, int most)
	{
		double q = (quiet ? 0.4 : 0.8) / k;             // the grid: 0.8 of a room unit to start with, or as fine as the picture
		int minStep = quiet ? 48 : 16;
		double bend = quiet ? 0.86 : 0.97, footTo = quiet ? 3.0 : 0.6, tallTo = quiet ? 4.0 : 1.0;
		for (int tries = 0; tries < 12; tries++)
		{
			Array<int> sa, sb, alive, outer; Array<double> sf, st;
			Array<int> vgx, vgy, deg, s1, s2;
			Map<int, int> vid, seen;
			vid.Clear(); seen.Clear();              // (a Map declared in a loop keeps what it held the time before)
			for (int i = 0; i < d.la.Size(); i++)
			{
				int fr = d.lfront[i], bk = d.lback[i];
				if (fr < 0 && bk < 0) continue;
				double f, t;
				if (fr >= 0 && bk >= 0)
				{
					if (outline) continue;
					int a = d.sfloor[fr], b = d.sfloor[bk];
					if (abs(a - b) < minStep) continue;
					f = FloorZ(min(a, b)); t = max(1.2, abs(a - b) * kz);
				}
				else
				{
					int s = fr >= 0 ? fr : bk;
					f = FloorZ(d.sfloor[s]); t = clamp((d.sceil[s] - d.sfloor[s]) * k * 2.0, 3.0, 11.0);
				}
				int gx0 = int(round((d.vx[d.la[i]] - d.minx) / q)), gy0 = int(round((d.vy[d.la[i]] - d.miny) / q));
				int gx1 = int(round((d.vx[d.lb[i]] - d.minx) / q)), gy1 = int(round((d.vy[d.lb[i]] - d.miny) / q));
				if (gx0 == gx1 && gy0 == gy1) continue;
				int k0 = gx0 * 4096 + gy0, k1 = gx1 * 4096 + gy1;
				if (k0 > k1) { int w = k0; k0 = k1; k1 = w; w = gx0; gx0 = gx1; gx1 = w; w = gy0; gy0 = gy1; gy1 = w; }
				int key = (k0 * 73856093) ^ (k1 * 19349663);
				if (seen.CheckKey(key)) continue;
				seen.Insert(key, 1);
				int v0, v1;
				if (vid.CheckKey(k0)) v0 = vid.Get(k0); else { v0 = vgx.Size(); vid.Insert(k0, v0); vgx.Push(gx0); vgy.Push(gy0); deg.Push(0); s1.Push(-1); s2.Push(-1); }
				if (vid.CheckKey(k1)) v1 = vid.Get(k1); else { v1 = vgx.Size(); vid.Insert(k1, v1); vgx.Push(gx1); vgy.Push(gy1); deg.Push(0); s1.Push(-1); s2.Push(-1); }
				int n = sa.Size();
				sa.Push(v0); sb.Push(v1); sf.Push(f); st.Push(t); alive.Push(1); outer.Push(fr < 0 || bk < 0 ? 1 : 0);
				if (deg[v0] == 0) s1[v0] = n; else if (deg[v0] == 1) s2[v0] = n;
				deg[v0]++;
				if (deg[v1] == 0) s1[v1] = n; else if (deg[v1] == 1) s2[v1] = n;
				deg[v1]++;
			}
			// two walls that meet nothing else at their corner, stand alike and run on in a line are one wall
			int count = sa.Size();
			for (int v = 0; v < vgx.Size(); v++)
			{
				if (deg[v] != 2) continue;
				int a = s1[v], b = s2[v];
				if (a == b || (quiet && outer[a] != outer[b]) || abs(sf[a] - sf[b]) > footTo || abs(st[a] - st[b]) > tallTo) continue;
				int oa = sa[a] == v ? sb[a] : sa[a], ob = sa[b] == v ? sb[b] : sa[b];
				if (oa == ob) continue;
				double ux = vgx[v] - vgx[oa], uy = vgy[v] - vgy[oa], wx = vgx[ob] - vgx[v], wy = vgy[ob] - vgy[v];
				double len = sqrt((ux * ux + uy * uy) * (wx * wx + wy * wy));
				if (len <= 0 || (ux * wx + uy * wy) / len < bend) continue;
				sa[a] = oa; sb[a] = ob; alive[b] = 0; count--;
				if (s1[ob] == b) s1[ob] = a; else if (s2[ob] == b) s2[ob] = a;
				deg[v] = 0;
			}
			if (count <= most || tries == 11 || outline || quiet)
			{
				double least = 0;           // the shortest wall kept
				if (count > most)
				{
					Array<double> ls;
					double lo = 0, hi = 0;
					for (int i = 0; i < sa.Size(); i++)
					{
						double wx = vgx[sa[i]] - vgx[sb[i]], wy = vgy[sa[i]] - vgy[sb[i]];
						ls.Push(alive[i] ? sqrt(wx * wx + wy * wy) * (quiet && outer[i] ? 4 : 1) : -1);
						hi = max(hi, ls[i]);
					}
					for (int n = 0; n < 18; n++)
					{
						least = (lo + hi) * 0.5; int over = 0;
						for (int i = 0; i < ls.Size(); i++) if (ls[i] >= least) over++;
						if (over > most) lo = least; else hi = least;
					}
					least = hi;
					for (int i = 0; i < ls.Size(); i++) if (ls[i] < least) alive[i] = 0;
				}
				for (int i = 0; i < sa.Size() && ax.Size() < most; i++)
				{
					if (!alive[i]) continue;
					ax.Push(d.minx + vgx[sa[i]] * q); ay.Push(d.miny + vgy[sa[i]] * q);
					bx.Push(d.minx + vgx[sb[i]] * q); by.Push(d.miny + vgy[sb[i]] * q);
					foot.Push(sf[i]); tall.Push(st[i]);
				}
				return;
			}
			q *= 1.25;
			minStep += 8;
		}
	}

	// ---- the walls
	static int Size(double v, double least, int classes)      // which of the pictures' sizes: least, twice it, four times it...
	{
		int c = 0;
		while (c < classes - 1 && v > least * 1.42) { least *= 2; c++; }
		return c;
	}

	// All of them painted into one picture (poster.zs, a page of its own), which one model shows (models/rsqas/holo_*.md3, shaders/rsqas/holo.fp). From the near
	// side to the far one: that is how it comes in
	RSQAS_InkPage ink;
	double wideP, deepP;                    // what the page holds, in room units
	const RIM = 4.0;                        // on every side of the map: the page's top and foot rows never show
	const PAINTROWS = 32;                   // it comes in by so many rows
	const INKFULL = 1.2; const INKLEAN = 0.8;     // a wall, and one on a crowded map
	static int Paint(double foot, double top)
	{
		return (clamp(int(round((foot - BASE_Z + 4) * 255.0 / 64)), 0, 255) << 16) | (clamp(int(round((top - BASE_Z + 4) * 255.0 / 64)), 0, 255) << 8) | 255;
	}
	double InkX(double x) { return (wideP * 0.5 + (x - midx) * k) * ink.iw / wideP; }
	double InkY(double y) { return (deepP * 0.5 - (y - midy) * k) * ink.ih / deepP; }
	void Walls(int page, double wide, double deep)
	{
		let pi = RSQAS_PosterInk.Get();
		if (!pi) return;
		ink = pi.Holo(page);
		wideP = wide + RIM * 2; deepP = deep + RIM * 2;
		double nearY = 1e9, farY = -1e9;
		top = BASE_Z;
		for (int i = 0; i < ax.Size(); i++) { nearY = min(nearY, min(ay[i], by[i])); farY = max(farY, max(ay[i], by[i])); top = max(top, foot[i] + tall[i]); }
		double px = ink.iw / wideP, py = ink.ih / deepP;
		double thick = ax.Size() > 500 ? INKLEAN : INKFULL;
		Array<int> row;
		for (int i = 0; i < ax.Size(); i++) row.Push(clamp(int(((ay[i] + by[i]) * 0.5 - nearY) / max(1.0, farY - nearY) * PAINTROWS), 0, PAINTROWS - 1));
		for (int r = 0; r < PAINTROWS; r++)
			for (int i = 0; i < ax.Size(); i++)
				if (row[i] == r) ink.Thick(InkX(ax[i]), InkY(ay[i]), InkX(bx[i]), InkY(by[i]), thick * px, thick * py, Paint(foot[i], foot[i] + tall[i]));
		ink.over = SWEEP;
		double high = clamp(top + 4 - BASE_Z, 8.0, 62.0);       // (the lights stand a little over their floors)
		ink.markA = (int(round(wideP * 0.5)) << 16) | (int(round(deepP)) << 8) | int(ceil(high * 4));
		ink.markB = hue == "G" ? 0x28FF78 : hue == "R" ? 0xFF4E1E : hue == "C" ? 0x1EBED7 : 0xFFB028;
		let g = Actor.Spawn("RSQAS_HoloSheets", (mid, BASE_Z), NO_REPLACE);
		if (!g) return;
		g.frame = page * 2 + (wide > 200 ? 0 : 1);
		g.scale = (1, ceil(high * 4) * 0.25 / 64 * level.pixelstretch);
		base.Push(g);
	}
	// a monster's light or an item's, in the same picture: a round one
	void PaintLight(double x, double y, double z, double size, bool item)
	{
		if (!ink) return;
		int col = (Paint(z, BASE_Z) & 0xFF0000) | (item ? 0x200 : 0) | 255;
		double cx = InkX(x), cy = InkY(y), w = size * ink.iw / wideP, t = size * ink.ih / deepP;
		ink.Box(cx - w * 0.5, cy - t * 0.22, w, t * 0.44, col);
		ink.Box(cx - w * 0.36, cy - t * 0.36, w * 0.72, t * 0.72, col);
		ink.Box(cx - w * 0.22, cy - t * 0.5, w * 0.44, t, col);
	}

	// the floor (room units) under a point of the map: the nearest wall's foot
	double Under(double x, double y)
	{
		double best = 1e18, z = BASE_Z;
		for (int i = 0; i < ax.Size(); i++)
		{
			double ex = bx[i] - ax[i], ey = by[i] - ay[i];
			double t = clamp(((x - ax[i]) * ex + (y - ay[i]) * ey) / max(1e-6, ex * ex + ey * ey), 0, 1);
			double dx = ax[i] + ex * t - x, dy = ay[i] + ey * t - y;
			double dd = dx * dx + dy * dy;
			if (dd < best) { best = dd; z = foot[i]; }
		}
		return z;
	}

	Actor Speck(String pic, Vector2 at, double z, double size)
	{
		let g = Actor.Spawn("RSQAS_HoloDot", (at, z), NO_REPLACE);
		if (!g) return null;
		g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQHD%s.png", pic), TexMan.Type_Any);
		g.scale = (size / 16.0, size / 16.0);
		g.bInvisible = true;
		later.Push(g);
		return g;
	}

	// a stalk with a light on its end and, if given, a word beside it
	void Stalk(String pic, String flat, double x, double y, double high, double ball, String word, String font)
	{
		Vector2 at = Place(x, y);
		double z = Under(x, y);
		let g = Actor.Spawn("RSQAS_HoloPiece", (at - (0.4, 0), z + high), NO_REPLACE);
		if (g)
		{
			g.angle = 270; g.picnum = TexMan.CheckForTexture(flat, TexMan.Type_Any);
			g.scale = (0.8 / 64, high / 16); g.bInvisible = true; later.Push(g);
		}
		Speck(pic, at + (0, -0.4), z + high, ball);
		double s = font == "K" ? 0.18 : 0.38, step = (font == "K" ? 32 : 16) * s;     // (K is the big alphabet, in green)
		for (int i = 0; i < word.Length(); i++)
		{
			let c = Actor.Spawn("RSQAS_CardGlyph", (at + (4 + i * step, -0.6), z + high + 3.2), NO_REPLACE);
			if (!c) continue;
			c.angle = 270; c.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", font, word.ByteAt(i)), TexMan.Type_Any);
			c.scale = (s, s); c.bInvisible = true; later.Push(c);
		}
	}

	// ---- what is in the map
	void Things(RSQAS_MapData d)
	{
		// monsters and items: every one when there are few, else every second, third... so the crowd keeps its shape
		int em = quiet ? (d.monsters + 23) / 24 : (d.monsters + 69) / 70, ei = quiet ? (d.items + 11) / 12 : (d.items + 39) / 40, nm = 0, ni = 0;
		for (int i = 0; i < d.tnum.Size(); i++)
		{
			bool mon = RSQAS_MapData.MonsterOf(d.tnum[i]) != "";
			if (!mon && !RSQAS_MapData.IsItem(d.tnum[i])) continue;
			if (mon ? (nm++ % max(1, em)) : (ni++ % max(1, ei))) continue;
			PaintLight(d.tx[i], d.ty[i], Under(d.tx[i], d.ty[i]) + 1.6, mon ? 3.2 : 2.2, !mon);
		}
		// a secret place: the middle of its sector's lines
		int shown = 0;
		for (int s = 0; s < d.ssecret.Size() && shown < 12; s++)
		{
			if (!d.ssecret[s]) continue;
			double x = 0, y = 0; int n = 0;
			for (int i = 0; i < d.la.Size(); i++)
				if (d.lfront[i] == s || d.lback[i] == s) { x += d.vx[d.la[i]] + d.vx[d.lb[i]]; y += d.vy[d.la[i]] + d.vy[d.lb[i]]; n += 2; }
			if (!n) continue;
			x /= n; y /= n; shown++;
			let g = Actor.Spawn("RSQAS_CardGlyph", (Place(x, y) - (3, 0), Under(x, y) + 13), NO_REPLACE);
			if (g) { g.angle = 270; g.picnum = TexMan.CheckForTexture("graphics/rsqas/RQCM063.png", TexMan.Type_Any); g.scale = (0.2, 0.2); g.bInvisible = true; later.Push(g); }
		}
		// the start, the exits (one to a place), the keys
		Array<double> ex, ey;
		bool started = false;
		for (int i = 0; i < d.markKind.Size(); i++)
		{
			int mk = d.markKind[i]; double x = d.markX[i], y = d.markY[i];
			if (mk == 0) { if (!started) Stalk("G", "textures/rsqas/RQAC01.png", x, y, 26, 5, "START", "K"); started = true; }
			else if (mk == 1)
			{
				bool near = false;
				for (int j = 0; j < ex.Size(); j++) if (abs(ex[j] - x) * k < 16 && abs(ey[j] - y) * k < 16) near = true;
				if (near || ex.Size() >= 4) continue;
				ex.Push(x); ey.Push(y);
				Stalk("O", "textures/rsqas/RQAC03.png", x, y, 20, 5, "EXIT", "Y");
			}
			else Stalk(mk == 2 ? "B" : mk == 3 ? "Y" : "R", mk == 2 ? "textures/rsqas/RQAC08.png" : mk == 3 ? "textures/rsqas/RQAC06.png" : "textures/rsqas/RQAC04.png", x, y, 12, 4, "", "");
		}
	}

	// ---- what throws it: the light from the pit's floor, the grid it stands on, the sheet of light through it
	void Projector(double wide, double deep)
	{
		let b = Actor.Spawn("RSQAS_HoloBeam", (mid, PIT_Z), NO_REPLACE);
		if (b) { b.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQHB%s.png", hue), TexMan.Type_Any); b.scale = (wide * 0.94 / 128, (BASE_Z - PIT_Z) / 64); base.Push(b); }
		let p = Actor.Spawn("RSQAS_HoloFlat", (mid, PIT_Z + 0.5), NO_REPLACE);
		if (p) { p.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQHP%s.png", hue), TexMan.Type_Any); p.scale = (wide * 0.4 / 64, wide * 0.5 / 64); base.Push(p); }
		let g = Actor.Spawn("RSQAS_HoloFlat", (mid, BASE_Z - 0.5), NO_REPLACE);
		if (g) { g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQHF%s.png", hue), TexMan.Type_Any); g.scale = (deep / 256, wide / 256); base.Push(g); }       // (a flat sheet's own across runs north)
		scan = Actor.Spawn("RSQAS_HoloFlat", (mid, BASE_Z), NO_REPLACE);
		if (scan) { scan.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQHS%s.png", hue), TexMan.Type_Any); scan.scale = (deep / 256, wide / 256); scan.bInvisible = true; }
		let l = DynamicLight(Actor.Spawn("RSQAS_CardLight", (mid, BASE_Z + 14), NO_REPLACE));
		if (l)
		{
			l.args[0] = hue == "G" ? 40 : 255; l.args[1] = hue == "G" ? 255 : hue == "R" ? 90 : 190; l.args[2] = hue == "G" ? 120 : hue == "R" ? 30 : 60;
			l.args[3] = int(min(wide, 240) * 0.75);
			if (hue == "C") { l.args[0] = 30; l.args[1] = 190; l.args[2] = 215; }
			lightSize = l.args[3]; light = l;
		}
	}

	// A piece that will not move again is taken off the engine's list of things to run each tic: it is still drawn,
	// and hundreds of them then cost the game nothing but the drawing.
	static void Rest(Actor a)
	{
		if (!a) return;
		a.ClearInterpolation();
		a.ChangeStatNum(Thinker.STAT_INFO);
	}

	DynamicLight light;

	// put away, or back as it was: it waits where it had got to
	void Away(bool a)
	{
		if (isAway == a) return;
		isAway = a;
		for (int i = 0; i < wall.Size(); i++) if (wall[i]) wall[i].bInvisible = a || age <= startAt[i];
		for (int i = 0; i < later.Size(); i++) if (later[i]) later[i].bInvisible = a || !risen;
		for (int i = 0; i < base.Size(); i++) if (base[i]) base[i].bInvisible = a;
		if (scan) scan.bInvisible = a || !risen;
		if (light) light.args[3] = a ? 0 : lightSize;
	}
	void Clear()
	{
		for (int i = 0; i < wall.Size(); i++) if (wall[i]) wall[i].Destroy();
		for (int i = 0; i < later.Size(); i++) if (later[i]) later[i].Destroy();
		for (int i = 0; i < base.Size(); i++) if (base[i]) base[i].Destroy();
		if (scan) scan.Destroy();
		if (light) light.Destroy();
	}

	virtual void Step()
	{
		if (isAway) return;
		age++;
		if (!risen)
		{
			bool all = true;
			for (int i = 0; i < wall.Size(); i++)
			{
				int t = age - startAt[i];
				if (t <= 0) { all = false; continue; }
				if (t > GROW) continue;
				if (t < GROW) all = false;
				if (!wall[i]) continue;
				double f = sin(90.0 * t / GROW);
				double hgt = tall[i] * f;
				int ch = Size(tall[i], 2, 4);
				wall[i].bInvisible = false;
				wall[i].scale.y = hgt / (8 << ch);
				wall[i].SetZ(foot[i] + hgt);            // (a sheet hangs from its top)
			}
			if (all && age > SWEEP + GROW)
			{
				risen = true;
				for (int i = 0; i < later.Size(); i++) if (later[i]) later[i].bInvisible = false;
				for (int i = 0; i < wall.Size(); i++) Rest(wall[i]);
				for (int i = 0; i < later.Size(); i++) Rest(later[i]);
				for (int i = 0; i < base.Size(); i++) Rest(base[i]);
				if (scan) scan.bInvisible = false;
			}
			return;
		}
		// twelve seconds up and down again
		if (scan) scan.SetZ(BASE_Z + (top + 4 - BASE_Z) * (0.5 - 0.5 * cos((age % 420) * 360.0 / 420)));
	}
}
