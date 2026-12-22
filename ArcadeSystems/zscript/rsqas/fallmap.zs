// RSQ_ArcadeSystems -- THE MAP OF WHERE YOU FELL (the owner's render 06, 2026-12-22 00:31): on the continue screen
// (continue.zs), the map being played as a hologram, tilted up to face a player who lies on the floor; on it the way he
// walked, drawn from START to a white X where he fell; the monsters still alive as yellow lights, the one that got him
// red; EXIT in gold.
//
// It is the route room's hologram (hologram.zs: the same reader, the same simplified walls and pictures) stood on a
// slope. An upright sprite cannot lean, so here a wall is a model, one flat unit sheet (models/rsqas/sheet.md3) stretched
// and turned to its place: length along the wall, height square to the slope. The angles are worked out in the
// engine's stretched space and the models carry CORRECTPIXELSTRETCH (the rule RSQ Avatar's math.zs found and tested).

class RSQAS_TiltWall : RSQAS_HoloPiece
{
	Default { -WALLSPRITE }
}
class RSQAS_TiltLine : RSQAS_HoloPiece       // frame 0 the way, 1 its end, 2 dim red, 3 gold, 4 white, 5 cyan, 6 dark teal, 7 green, 8 orange
{
	Default { -WALLSPRITE }
}

// Where the continue screen stands: a page x to the reader's right, z over the floor, t toward him, shrunk toward his eye.
class RSQAS_Page play
{
	Vector3 mid; Vector2 right, near;
	double facing, size, eye, stretch;

	Vector3 At(double x, double z, double t)
	{
		return (mid.xy + right * (x * size) + near * (t * size), mid.z + eye + (z - eye) * size);
	}

	// a flat picture facing the reader, its left end and top given, w by h
	Actor Flat(String tex, double x, double z, double t, double w, double h)
	{
		TextureID id = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		if (!id.IsValid()) return null;
		int tw, th; [tw, th] = TexMan.GetSize(id);
		let g = Actor.Spawn("RSQAS_CardGlyph", At(x, z, t), NO_REPLACE);
		if (!g) return null;
		g.angle = facing; g.picnum = id; g.scale = (w * size / tw, h * size / th);
		return g;
	}
	// a line of the chunky letters (font G the big ones, 32 apart; W A R Y the small, 16 apart); its pieces go into `into`
	void Text(String s, String font, double sc, double x, double z, double t, Array<Actor> into)
	{
		s = s.MakeUpper();
		double step = (font == "G" ? 32 : 16) * sc;
		for (int i = 0; i < s.Length(); i++)
		{
			int ch = s.ByteAt(i);
			if (ch <= 32) continue;
			TextureID id = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", font, ch), TexMan.Type_Any);
			if (!id.IsValid()) continue;
			let g = Actor.Spawn("RSQAS_CardGlyph", At(x + i * step, z, t), NO_REPLACE);
			if (g) { g.angle = facing; g.picnum = id; g.scale = (sc * size, sc * size); into.Push(g); }
		}
	}
	// a line drawn on the page from (x0, z0) to (x1, z1), w wide
	Actor Stroke(int colour, double x0, double z0, double x1, double z1, double t, double w)
	{
		double dx = x1 - x0, dz = z1 - z0, l = sqrt(dx * dx + dz * dz);
		if (l < 0.01) return null;
		Vector3 up = (-dz / l, dx / l, 0);
		return Sheet("RSQAS_TiltLine", colour, (x0, z0, t) - up * w * 0.5, (x1, z1, t) - up * w * 0.5, up, w);
	}

	// a sheet from page point a to b, its height `tall` along the page direction up (x, z, t; any length)
	Actor Sheet(class<Actor> cls, int fr, Vector3 a, Vector3 b, Vector3 up, double tall)
	{
		Vector3 p = At(a.x, a.y, a.z), q = At(b.x, b.y, b.z);
		Vector3 u = q - p; u.z *= stretch;
		double len = u.Length();
		if (len < 0.01) return null;
		u /= len;
		Vector3 n = (right * up.x + near * up.z, up.y * stretch);
		n -= u * (n dot u);
		double nl = n.Length();
		if (nl < 0.0001) return null;
		n /= nl;
		let g = Actor.Spawn(cls, p, NO_REPLACE);
		if (!g) return null;
		Vector3 y = n cross u;
		double pm = asin(clamp(u.z, -1.0, 1.0));
		double ang = (u.x * u.x + u.y * u.y > 1e-10) ? atan2(u.y, u.x) : 0;
		Vector3 y0 = (-sin(ang), cos(ang), 0), z0 = (-sin(pm) * cos(ang), -sin(pm) * sin(ang), cos(pm));
		g.angle = ang; g.pitch = -pm; g.roll = atan2(y dot z0, y dot y0);
		g.scale = (len / 64.0, tall * size / 64.0);
		g.frame = fr;
		return g;
	}
}

// A MAP AS A FLAT PLAN of a given number of lines at most, drawn on a page: the room's cards and the route map's tiles.
class RSQAS_Plan : RSQAS_Hologram
{
	static RSQAS_Plan Draw(RSQAS_Page page, RSQAS_MapData d, int colour, double cx, double cz, double t, double wide, double high, double line, int most, Array<Actor> into, bool outline = false)
	{
		let h = new("RSQAS_Plan");
		h.k = min(wide / max(1, d.maxx - d.minx), high / max(1, d.maxy - d.miny));
		h.midx = (d.minx + d.maxx) * 0.5; h.midy = (d.miny + d.maxy) * 0.5;
		h.kz = 0.001;
		h.outline = outline;
		h.Simplify(d, most);
		for (int i = 0; i < h.ax.Size(); i++)
		{
			let g = page.Stroke(colour, cx + (h.ax[i] - h.midx) * h.k, cz + (h.ay[i] - h.midy) * h.k, cx + (h.bx[i] - h.midx) * h.k, cz + (h.by[i] - h.midy) * h.k, t, line);
			if (g) into.Push(g);
		}
		return h;
	}
}

class RSQAS_FallMap : RSQAS_Hologram
{
	const TILT = 52.0;          // the slope: 0 lies on the floor, 90 stands like a picture
	const LIFT = 0.8;           // the walls' height on it, of what the route room's have
	RSQAS_Page page;
	double cx, cz, ct;          // the slope's middle on the page
	Vector3 north, up;          // the map's north and its height, as page directions (x, z, t)
	Array<Actor> trail;         // the way walked, shown piece by piece
	Array<Actor> last;          // the X and what stands with it: shown when the way has reached it
	int shownTrail;

	Vector3 On(double x, double y, double h)
	{
		double e = (x - midx) * k, n = (y - midy) * k;
		return (cx + e, cz, ct) + north * n + up * h;
	}
	double Height(double f) { return (FloorZ(f) - BASE_Z) * LIFT; }

	static RSQAS_FallMap Stand(RSQAS_Page page, RSQAS_MapData d, double cx, double cz, double ct, double wide, double high, int most)
	{
		let h = new("RSQAS_FallMap");
		h.page = page; h.cx = cx; h.cz = cz; h.ct = ct;
		h.north = (0, sin(TILT) / page.stretch, -cos(TILT));
		h.up = (0, cos(TILT) / page.stretch, sin(TILT));
		h.midx = (d.minx + d.maxx) * 0.5; h.midy = (d.miny + d.maxy) * 0.5;
		h.k = min(wide / max(1, d.maxx - d.minx), high / max(1, d.maxy - d.miny));
		double lo = 1e9, hi = -1e9;
		for (int i = 0; i < d.la.Size(); i++)
			for (int q = 0; q < 2; q++)
			{
				int s = q ? d.lback[i] : d.lfront[i];
				if (s >= 0) { lo = min(lo, d.sfloor[s]); hi = max(hi, d.sfloor[s]); }
			}
		if (lo > hi) lo = hi = 0;
		h.minFloor = lo;
		h.kz = min(h.k * 2.0, 22.0 / max(1.0, hi - lo));
		h.Simplify(d, most);
		double nearY = 1e9, farY = -1e9;
		for (int i = 0; i < h.ax.Size(); i++) { nearY = min(nearY, h.ay[i]); farY = max(farY, h.ay[i]); }
		for (int i = 0; i < h.ax.Size(); i++)
		{
			double f = (h.foot[i] - BASE_Z) * LIFT, t = h.tall[i] * LIFT;
			Vector3 a = h.On(h.ax[i], h.ay[i], f), b = h.On(h.bx[i], h.by[i], f);
			let g = page.Sheet("RSQAS_TiltWall", Size((b - a).Length(), 2, 6) * 4 + Size(t, 2, 4), a, b, h.up, t);
			if (!g) continue;
			g.bInvisible = true;
			h.wall.Push(g);
			h.startAt.Push(int(18 * (h.ay[i] - nearY) / max(1.0, farY - nearY)));
		}
		return h;
	}

	Actor Glow(String pic, double x, double y, double h, double sz, bool hold = true)
	{
		Vector3 p = On(x, y, h);
		let g = Actor.Spawn("RSQAS_HoloDot", page.At(p.x, p.y, p.z), NO_REPLACE);
		if (!g) return null;
		g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQHD%s.png", pic), TexMan.Type_Any);
		g.scale = (sz / 16.0 * page.size, sz / 16.0 * page.size);
		g.bInvisible = hold;
		if (hold) later.Push(g);
		return g;
	}

	void Word(String w, String font, double s, Vector3 p, double dx, double dz)
	{
		double step = (font == "K" ? 32 : 16) * s;
		for (int i = 0; i < w.Length(); i++)
		{
			let c = Actor.Spawn("RSQAS_CardGlyph", page.At(p.x + dx + i * step, p.y + dz, p.z + 3), NO_REPLACE);
			if (!c) continue;
			c.angle = page.facing; c.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", font, w.ByteAt(i)), TexMan.Type_Any);
			c.scale = (s * page.size, s * page.size); c.bInvisible = true; later.Push(c);
		}
	}

	// START, one light an exit, and the monsters: alive ones yellow where they stand now, the one that got him red
	void Marks(RSQAS_MapData d, Actor killer)
	{
		bool started = false; int exits = 0;
		for (int i = 0; i < d.markKind.Size(); i++)
		{
			double x = d.markX[i], y = d.markY[i], h = (Under(x, y) - BASE_Z) * LIFT + 2;
			if (d.markKind[i] == 0 && !started) { started = true; Glow("G", x, y, h, 6); Word("START", "K", 0.14, On(x, y, h), 3.5, 2.2); }
			else if (d.markKind[i] == 1 && exits < 2) { exits++; Glow("O", x, y, h, 6); if (exits == 1) Word("EXIT", "Y", 0.28, On(x, y, h), 3.5, 2.2); }
		}
		int n = 0, seen = 0, every = max(1, (level.total_monsters - level.killed_monsters + 59) / 60);
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (!a.bIsMonster || a.health <= 0 || a.bFriendly || a == killer) continue;
			if (seen++ % every || n++ > 80) continue;
			Glow("Y", a.pos.x, a.pos.y, Height(a.floorz) + 1.4, 2.4);
		}
		if (killer && killer.bIsMonster) Glow("R", killer.pos.x, killer.pos.y, Height(killer.floorz) + 2, 5);
	}

	// THE WAY WALKED: the points the player was at (continue.zs keeps them), a straight run of them one piece. gap: 1 where
	// he was moved (a teleport), and no line is drawn. It ends in the X.
	void Way(Array<double> px, Array<double> py, Array<double> pz, Array<int> gap)
	{
		int n = px.Size();
		int from = 0;
		for (int i = 1; i < n; i++)
		{
			if (gap[i]) { from = i; continue; }
			// may this run go on to the next point? (all between must lie near the line)
			if (i + 1 < n && !gap[i + 1] && i - from < 12)
			{
				double ex = px[i + 1] - px[from], ey = py[i + 1] - py[from], l = sqrt(ex * ex + ey * ey);
				bool straight = l > 1;
				for (int j = from + 1; j <= i && straight; j++)
					if (abs(ex * (py[j] - py[from]) - ey * (px[j] - px[from])) / l * k > 0.7 || abs(pz[j] - pz[from]) * kz > 1.5) straight = false;
				if (straight) continue;
			}
			Vector3 a = On(px[from], py[from], Height(pz[from]) + 1.2), b = On(px[i], py[i], Height(pz[i]) + 1.2);
			// it lies on the slope: its width is across the way, in the slope's own plane
			Vector3 run = b - a;
			double l = run.Length();
			if (l < 0.05) { continue; }
			Vector3 side = (-(run.y * page.stretch * sin(TILT) - run.z * cos(TILT)) , 0, 0) + north * run.x;
			let g = page.Sheet("RSQAS_TiltLine", i > n - 6 ? 1 : 0, a - side / max(0.01, side.Length()) * 0.7, b - side / max(0.01, side.Length()) * 0.7, side, 1.4);
			if (g) { g.bInvisible = true; trail.Push(g); }
			from = i;
		}
		if (n == 0) return;
		double x = px[n - 1], y = py[n - 1], h = Height(pz[n - 1]) + 2.5;
		Vector3 p = On(x, y, h);
		let g = Actor.Spawn("RSQAS_CardGlyph", page.At(p.x - 4.5, p.y + 4.5, p.z + 4), NO_REPLACE);
		if (g)
		{
			g.angle = page.facing; g.picnum = TexMan.CheckForTexture("graphics/rsqas/RQCW088.png", TexMan.Type_Any);
			g.scale = (0.5 * page.size, 0.5 * page.size); g.bInvisible = true; last.Push(g);
		}
		let w = Glow("W", x, y, h, 11, false);
		if (w) { w.bInvisible = true; last.Push(w); }
	}

	override void Step()
	{
		age++;
		if (!risen)
		{
			bool all = true;
			for (int i = 0; i < wall.Size(); i++)
			{
				int t = age - startAt[i];
				if (t <= 0) { all = false; continue; }
				if (t > GROW || !wall[i]) continue;
				if (t < GROW) all = false;
				if (t == 1) { wall[i].bInvisible = false; full.Push(wall[i].scale.y); at0.Push(i); }
				for (int j = 0; j < at0.Size(); j++) if (at0[j] == i) wall[i].scale.y = full[j] * sin(90.0 * t / GROW);
			}
			if (!all) return;
			risen = true;
			for (int i = 0; i < later.Size(); i++) if (later[i]) later[i].bInvisible = false;
			for (int i = 0; i < wall.Size(); i++) Rest(wall[i]);
			for (int i = 0; i < later.Size(); i++) Rest(later[i]);
			return;
		}
		// the way draws itself in about three seconds, then the X stands at its end
		int rate = max(1, (trail.Size() + 89) / 90);
		for (int n = 0; n < rate && shownTrail < trail.Size(); n++, shownTrail++) if (trail[shownTrail]) trail[shownTrail].bInvisible = false;
		if (shownTrail >= trail.Size()) for (int i = 0; i < last.Size(); i++) if (last[i]) last[i].bInvisible = false;
	}
	Array<double> full; Array<int> at0;

	void Wipe()
	{
		for (int i = 0; i < wall.Size(); i++) if (wall[i]) wall[i].Destroy();
		for (int i = 0; i < later.Size(); i++) if (later[i]) later[i].Destroy();
		for (int i = 0; i < trail.Size(); i++) if (trail[i]) trail[i].Destroy();
		for (int i = 0; i < last.Size(); i++) if (last[i]) last[i].Destroy();
		wall.Clear(); later.Clear(); trail.Clear(); last.Clear();
	}
}
