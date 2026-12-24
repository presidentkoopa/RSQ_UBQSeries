// RSQ_ArcadeSystems -- THE CONTINUE SCREEN (the owner's renders 06 and 47, 2026-12-22 00:31).
//
// The player dies on a ROUTE map: a second later (he has fallen) it stands in the world in front of him:
//     CONTINUE?  09        the chunky letters and the seven-segment figures; the count goes 9 to 0, one a second
//     the map he fell on   a hologram tilted up to face him, the way he walked drawn from START to an X (fallmap.zs)
//     the route            its fifteen places as a tree, the way taken in gold, this map red; ENEMY and TIME
//     THE FIRE             in a ring round him, climbing and closing in while the count runs down
//     HIS CONTINUES        a small gold tombstone for each one he holds (stone.zs); going on takes one. With none left there is
//                          no count: the fire, and GAME OVER.
// On a map of THE HIDDEN PATH a fall costs nothing and ends the path: two seconds, and he stands in the room again with all he had.
// Fire (or use) and he is in the break room, before his stone, with all he had, and chooses again (owner 2026-12-23 07:14: "when we continue, restart at the breakroom"). At 0 the ring comes through in white and GAME OVER stands
// in it, then its three panels (gameover.zs); the route is thrown away and the game goes to the title.
//
// Nothing blinks, nothing shakes, the camera is never moved. Monsters, gold, XP and Rank are not touched.
// A straight map (no route, or not the route's map) shows nothing. In a net game this handler does nothing at all.
// The card is never read here: "is this a route map" is asked of RSQAS_Handler, which read it when the map loaded.

// One amber letter: the picture's shape filled with one colour.
class RSQAS_ContGlyph : RSQAS_Glyph
{
	// never a SOLID stencil: the engine leaves its flat fill switched on, and every solid sprite and model drawn after it is white (hw_renderstate.h
	// SetTextureMode has no way back to normal; seen on the betting board, 2026-12-23). A hair under solid, it is put back.
	override void BeginPlay() { Super.BeginPlay(); A_SetRenderStyle(0.99, STYLE_TranslucentStencil); }
}

// GAME OVER is on its way to the title: kept over the one map change between the route map and the room.
class RSQAS_ContinueOver : StaticEventHandler
{
	bool toTitle;
}

// a flame, or an ember: an upright sprite that turns to whoever looks at it
class RSQAS_Flame : RSQAS_Glyph
{
	Default { -WALLSPRITE +NOSAVEGAME }
}

class RSQAS_White : RSQAS_Flame
{
	Default { RenderStyle "Add"; Alpha 0; }
}

class RSQAS_Continue : EventHandler
{
	const APPEAR = 35;          // tics from the death to the words
	const SECOND = 35;          // tics a digit stands
	const FROM = 9;             // the first digit
	const OVER_HOLD = 35 * 4;   // tics GAME OVER stands
	const DIST = 160.0;         // how far in front of him the words stand (nearer if a wall is nearer)
	const NEAR = 28.0;          // never nearer than this
	const SC_BIG = 0.50;         // the big chunky letters' scale at DIST (32 pixels tall, 32 apart)
	const SC_SMALL = 0.50;       // the small chunky letters' scale at DIST (16 pixels tall, 16 apart)
	const SEG_S = 0.35;          // the seven-segment figures' scale (40 x 88 pixels)
	const TOP = 124.0;          // the figures' top over the floor, at DIST
	const RULE_Z = 90.0;        // the red line's top
	const RULE_H = 1.2;         // and its thickness
	const SMALL_Z = 86.0;       // the small line's top
	const PAGE_H = 128.0;       // the whole page's height: a low ceiling makes it smaller, and nearer
	const NEARER = 72.0;        // the page is brought this near (it fills the same part of the view), so that the fire closes in behind it
	const FAR_RING = 230.0;     // the ring's first radius
	const FLAMES = 230;         // flames at most
	const EMBERS = 44;
	const WHITES = 20;          // the soft lights that wash the ring white as it comes through
	const COUNT_TICS = SECOND * (FROM + 1);     // the count, 9 to the end of 0
	const EYE_Z = 6.0;           // a fallen player's eyes over the floor: pulled in, the lines shrink toward this height

	enum EPhase { IDLE, FALLING, COUNTING, OVER, GONE, LEAVING, BACK };
	bool goesOn;                // BACK: a continue was used (else: the hidden path is over)

	// a continue is taken from him: false when he has none
	bool Pay()
	{
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (!h || !h.run || !h.run.valid) return true;
		if (h.run.held < 1) return false;
		h.run.held--; h.run.tCont++;
		h.run.Save();
		goesOn = true; phase = BACK; at = level.maptime;
		Console.Printf("RSQAS continue: one used, %d left", h.run.held);
		return true;
	}
	void Stone(int i)
	{
		let g = Put(TexMan.CheckForTexture("graphics/rsqas/stone/RQTOMB.png", TexMan.Type_Any), -96 + i * 12, TOP - 23, 10.0 / 76, 10.0 / 76);
	}
	int Held() { let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler")); return h && h.run && h.run.valid ? h.run.held : 1; }
	int phase, who, at, count;
	Array<Actor> words;         // everything standing now
	Actor digit;
	// where the words stand: the middle of the lines on the floor, the unit vector to the reader's right, the angle the
	// letters face, and the size (1 at DIST, less when a wall pulled them in)
	Vector3 mid; Vector2 right; double facing, size;
	// THE WAY HE CAME, for the map of where he fell (fallmap.zs): a point every so often while a route map is played
	Array<double> wayX, wayY, wayZ; Array<int> wayGap;
	double wayStep;             // how far apart the points are kept; doubled each time there are too many
	int tracking;               // 0 not known yet, 1 a route map, 2 not
	RSQAS_MapData data; RSQAS_Page page; RSQAS_FallMap chart;
	Actor killer;
	Array<Actor> white;         // the white the ring swells to
	Array<Actor> fire;          // the flames, then the embers
	DynamicLight fireLight; Actor dark, floorGlow;
	Vector3 heart;              // where he lies: the ring's middle
	int fireFrom, killedAt, mapGoes;
	RSQAS_GameOver ends;        // GAME OVER's three panels (gameover.zs)
	String killedBy; int killedTier;    // the enemy that did it, "" if it was none
	int prevB;                  // his buttons last tic
	double size0;               // the page's size while it counts (GAME OVER stands nearer, and smaller)

	// the route handler's own verdict on this map (handler.zs WorldLoaded: card valid, PLAYING, this very map)
	bool OnRoute()
	{
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (!h || h.inRoom || !h.run || !h.run.valid) return false;
		return h.run.state == RSQAS_Run.PLAYING && (h.run.Current() ~== level.MapName || RSQAS_Ambush.Here());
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
		Vector3 p = (mid.x + right.x * x * size, mid.y + right.y * x * size, mid.z + EYE_Z + (z - EYE_Z) * size);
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

	// where the page stands: in front of where he is looking now, from where he lies, pulled in if a wall is nearer (its two
	// ends are tried as well as its middle, so that it does not run into the side of a corridor) and made smaller under
	// a low ceiling
	void Place(PlayerPawn mo)
	{
		double a = mo.angle;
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
		for (int n = 0; n < 2; n++)
		{
			double room = 1e9;
			for (int s = 1; s <= 3; s++)
			{
				Vector2 q = mo.pos.xy + (cos(a), sin(a)) * (d * s / 3.0);
				let sec = level.PointInSector(q);
				room = min(room, sec.ceilingplane.ZatPoint(q) - mo.floorz);
			}
			d = clamp(min(d, DIST * (room - 2) / PAGE_H), NEAR, DIST);
		}
		d = min(d, NEARER);
		size = d / DIST;
		facing = a + 180;
		right = (cos(a - 90), sin(a - 90));
		mid = (mo.pos.x + cos(a) * d, mo.pos.y + sin(a) * d, mo.floorz);
		page = new("RSQAS_Page");
		page.mid = mid; page.right = right; page.near = (-cos(a), -sin(a)); page.facing = facing; page.size = size; page.eye = EYE_Z;
		page.stretch = level.pixelstretch;
	}

	// ---- the way he came
	void Track()
	{
		if (level.maptime < 6 || level.maptime % 4) return;
		if (tracking == 0) { tracking = OnRoute() ? 1 : 2; wayStep = 48; }
		if (tracking != 1) return;
		PlayerPawn mo = null;
		for (int i = 0; i < MAXPLAYERS && !mo; i++) if (playeringame[i]) mo = players[i].mo;
		if (!mo || mo.health <= 0) return;
		int n = wayX.Size();
		double far = n ? (mo.pos.xy - (wayX[n - 1], wayY[n - 1])).Length() : 1e9;
		if (far < wayStep && !(n && abs(mo.floorz - wayZ[n - 1]) > 40)) return;
		Mark(mo, n && far > max(400.0, wayStep * 2));
		if (wayX.Size() < 300) return;
		// too many: every second one goes (never one that begins again after a teleport)
		for (int i = wayX.Size() - 2; i > 0; i -= 2)
			if (!wayGap[i]) { wayX.Delete(i); wayY.Delete(i); wayZ.Delete(i); wayGap.Delete(i); }
		wayStep *= 2;
	}
	void Mark(Actor mo, bool gap) { wayX.Push(mo.pos.x); wayY.Push(mo.pos.y); wayZ.Push(mo.floorz); wayGap.Push(gap ? 1 : 0); }

	// ---- THE ROUTE: its fifteen places as a tree, the way taken in gold, the map he fell on red
	void Tree(RSQAS_Run run, double cx, double z0)
	{
		if (!run || !run.valid) return;
		for (int r = 0; r < RSQAS_Run.ROWS; r++)
			for (int c = 0; c <= r; c++)
			{
				double x = cx + (c - r * 0.5) * 13.5, z = z0 + r * 11.0;
				for (int s = 0; s < 2 && r + 1 < RSQAS_Run.ROWS; s++)
				{
					double x1 = cx + (c + s - (r + 1) * 0.5) * 13.5, z1 = z + 11.0;
					bool took = run.Took(r, c) && run.Took(r + 1, c + s) && r + 1 <= run.row;
					double w = took ? 1.3 : 0.5;
					Vector3 a = (x, z, -0.8), b = (x1, z1, -0.8), run2 = b - a, up = (-run2.y, run2.x, 0);
					up /= up.Length();
					let g = page.Sheet("RSQAS_TiltLine", took ? 3 : 2, a - up * w * 0.5, b - up * w * 0.5, up, w);
					if (g) words.Push(g);
				}
				bool here = r == run.row && c == run.col, took = run.Took(r, c) && r <= run.row;
				double w = here ? 6.5 : took ? 5.5 : 4;
				Put(TexMan.CheckForTexture(here ? "textures/rsqas/RQAC02.png" : took ? "textures/rsqas/RQAC03.png" : "graphics/rsqas/RQHND.png", TexMan.Type_Any),
					x - w * 0.5, z + w * 0.5, w / (here || took ? 64.0 : 16.0), w / 16.0);
			}
	}

	// ---- THE FIRE (owner 2026-12-22 00:45: "flame in a ring around the player growing higher and closing in"; of the first
	// one, a dozen flat strips in a circle: "that ring looks like shit"). RSQ Score's own PSX Doom flames, the ones a
	// revival burns with (Score/sprites/revivefire, copied as RQPF by tools/arcade/gen_art.py), a great many small ones
	// standing round him, each at its own depth, size and moment, so there is no panel and no edge to see. While the
	// count runs down they grow and close in until they stand just behind the page; at 0 they come through it, stand over
	// everything, and burn down.
	// Their places go round by the golden angle: the first n of them, whatever n is, are spread evenly. A small ring
	// needs fewer, and the last of them shrink away as it closes.
	void LightFire()
	{
		// a dark sheet behind the page, so that a bright room, and the fire, do not wash its lights out
		dark = Actor.Spawn("RSQAS_Dark", page.At(-130, 134, -34), NO_REPLACE);
		if (dark) { dark.angle = facing; dark.picnum = TexMan.CheckForTexture("graphics/rsqas/RQHBACK.png", TexMan.Type_Any); dark.scale = (260.0 / 64 * size, 134.0 / 40 * size); dark.alpha = 0.7; }
		heart = (mid.xy + page.near * (DIST * size), mid.z);
		for (int i = 0; i < FLAMES + EMBERS; i++) { let g = Actor.Spawn("RSQAS_Flame", heart, NO_REPLACE); if (g) g.bInvisible = true; fire.Push(g); }
		for (int i = 0; i < WHITES; i++)
		{
			let g = Actor.Spawn("RSQAS_White", heart, NO_REPLACE);
			if (g) { g.picnum = TexMan.CheckForTexture("graphics/rsqas/RQWHITE.png", TexMan.Type_Any); g.bInvisible = true; }
			white.Push(g);
		}
		floorGlow = Actor.Spawn("RSQAS_HoloFlat", heart + (0, 0, 0.6), NO_REPLACE);
		if (floorGlow) { floorGlow.picnum = TexMan.CheckForTexture("graphics/rsqas/RQFLOOR.png", TexMan.Type_Any); floorGlow.bInvisible = true; }
		fireLight = DynamicLight(Actor.Spawn("PointLight", heart + (0, 0, 40), NO_REPLACE));
		if (fireLight) { fireLight.args[0] = 255; fireLight.args[1] = 96; fireLight.args[2] = 24; fireLight.args[3] = 0; }
		fireFrom = level.maptime; size0 = size;
	}
	static double Chance(int i, int k) { double v = sin(i * 127.1 + k * 311.7) * 43758.5453; return v - floor(v); }     // the same every time

	void Burn()
	{
		if (fire.Size() == 0) return;
		int t = level.maptime - fireFrom;
		double u = clamp(double(t) / COUNT_TICS, 0, 1), o = clamp(double(t - COUNT_TICS) / OVER_HOLD, 0, 1);      // through the count, through GAME OVER
		double back = DIST * size0 + 22;                        // just behind the page
		double shut = Shut();
		double r = t < COUNT_TICS ? FAR_RING + (back - FAR_RING) * (u * (1.5 - 0.5 * u)) : back + (shut - back) * clamp(o * 5, 0, 1);
		double tall = t < COUNT_TICS ? 20 + 66 * u ** 1.2 : 96 * (1 - clamp((t - COUNT_TICS - 8) / 46.0, 0, 1));
		double wide = clamp(tall * 0.5, 14, 34);
		double need = 2 * 180 / 57.2958 * r / (wide * 0.30);    // how many it takes to stand shoulder to shoulder, three deep
		for (int i = 0; i < FLAMES; i++)
		{
			let g = fire[i];
			if (!g) continue;
			double s = clamp(need - i, 0, 8) / 8.0;             // the last few are on their way out
			if (s <= 0 || tall < 3) { g.bInvisible = true; continue; }
			g.bInvisible = false;
			double a = i * 137.50776 + 6 * sin(t * 1.1 + i * 57), rr = r * (0.97 + 0.20 * Chance(i, 1));
			double h = tall * (0.62 + 0.62 * Chance(i, 2)) * (1 + 0.10 * sin(t * 7 + i * 91)) * s;
			int kind = 1 + int(Chance(i, 3) * 6);
			if (h > 60 && (kind == 2 || kind == 3)) kind = 6;    // (a short picture is not stretched tall: its dots would grow into blocks)
			g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQPF%d%02d.png", kind, (t / 2 + int(Chance(i, 4) * 16)) % 16), TexMan.Type_Any);
			double k = min(h / PicTall(kind), 1.4);
			g.scale = (k * (0.95 + 0.4 * Chance(i, 5)), k);
			g.bXFlip = Chance(i, 6) > 0.5;
			Vector2 at = heart.xy + (cos(a), sin(a)) * rr;
			double z = clamp(level.PointInSector(at).floorplane.ZatPoint(at), heart.z - 48, heart.z + 48);
			g.SetOrigin((at, z - 3 * k), t > 1);                // (its white-hot foot a little under the floor: no line where it stands)
		}
		// embers: up off the ring, round and in, and out
		for (int i = 0; i < EMBERS; i++)
		{
			let g = fire[FLAMES + i];
			if (!g) continue;
			int life = 40 + int(Chance(i, 7) * 40), age = (t + int(Chance(i, 8) * life)) % life, turn = (t + int(Chance(i, 8) * life)) / life;
			double f = double(age) / life;
			g.bInvisible = tall < 12 || t < 20;
			double a = 360 * Chance(i + turn * 53, 9) + 24 * f, rr = r * (1.04 - 0.22 * f);
			g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQPFE%02d.png", (i % 3) * 4 + min(3, int(f * 4))), TexMan.Type_Any);
			g.scale = (0.24, 0.24);
			g.SetOrigin((heart.xy + (cos(a), sin(a)) * rr, heart.z + tall * (0.4 + 1.5 * f)), age > 0);
		}
		// THE WHITE (owner 2026-12-22 01:15, of the first ring: "the ring closing and the screen going white right before you're
		// engulfed was a nice touch"): it swells through the last of the 0, is at its height as the ring comes through, and
		// leaves the fire standing. A swell, not a flash.
		double hot = t < COUNT_TICS ? clamp(double(t - COUNT_TICS + 26) / 32, 0, 1) : t < COUNT_TICS + 6 ? clamp(double(t - COUNT_TICS + 26) / 32, 0, 1) : clamp(1 - double(t - COUNT_TICS - 40) / 44, 0, 1);
		hot = hot * hot * (3 - 2 * hot);
		if (hot > 0.3 && t < COUNT_TICS && words.Size() > 0) { Wipe(); if (chart) chart.Wipe(); chart = null; }     // the white swallows the count
		for (int i = 0; i < white.Size(); i++)
		{
			let g = white[i];
			if (!g) continue;
			g.bInvisible = hot <= 0;
			g.alpha = hot * 0.62;
			double a = 360.0 * i / WHITES;
			g.scale = (r * 0.9 / 64 * 1.25, (t < COUNT_TICS ? tall : 110.0) * 1.3 / 124);     // (and it stands after the fire has burned down)
			g.SetOrigin((heart.xy + (cos(a), sin(a)) * r * 0.9, heart.z - 10), t > 1);
		}
		if (floorGlow)
		{
			floorGlow.bInvisible = tall < 3;
			floorGlow.scale = (r * 1.05 / 0.80 / 128, r * 1.05 / 0.80 / 128); floorGlow.alpha = clamp(tall / 60, 0.25, 0.9);
		}
		if (dark && t > COUNT_TICS) dark.alpha = 0.7 * (1 - clamp(o * 5, 0, 1));
		if (fireLight) fireLight.args[3] = int(clamp(60 + tall * 2.0, 0, 280) * clamp(tall / 20, 0, 1));
	}
	double Shut() { return max(34.0, (DIST * size0 + 22) * 0.74); }      // how near the ring comes at GAME OVER
	static double PicTall(int kind) { return kind == 1 ? 58 : kind == 2 ? 48 : kind == 3 ? 34 : kind == 4 ? 56 : kind == 5 ? 54 : 84; }

	void PutOut()
	{
		for (int i = 0; i < fire.Size(); i++) if (fire[i]) fire[i].Destroy();
		fire.Clear();
		if (dark) dark.Destroy();
		if (floorGlow) floorGlow.Destroy();
		for (int i = 0; i < white.Size(); i++) if (white[i]) white[i].Destroy();
		white.Clear();
		if (fireLight) fireLight.Destroy();
		if (chart) chart.Wipe();
		chart = null;
		if (ends) ends.Wipe();
		ends = null;
	}

	void ShowCount()
	{
		Wipe();
		Line("CONTINUE?", -96, TOP - 6, "G", SC_BIG);
		for (int i = 0; i < Held(); i++) Stone(i);
		Put(Seg(0), 64, TOP, SEG_S, SEG_S);
		digit = Put(Seg(count), 64 + 40 * SEG_S + 3, TOP, SEG_S, SEG_S);
		Put(TexMan.CheckForTexture("RQAC02", TexMan.Type_Any), -96, RULE_Z, 192.0 / 64.0, RULE_H / 16.0);
		// the right-hand side: the route, and how far this map was got through
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		RSQAS_Run run = h ? h.run : null;
		Tree(run, 64, 38);
		Line("PRESS FIRE", 64 - Width("PRESS FIRE", "A", 0.36) * 0.5, TOP - 36, "A", 0.36);
		int t = killedAt / 35;
		Line(String.Format("ENEMY %5s", String.Format("%d/%d", level.killed_monsters, level.total_monsters)), 34, 31, "W", 0.32);
		Line(String.Format("TIME  %5s", String.Format("%d:%02d", t / 60, t % 60)), 34, 24, "W", 0.32);
	}

	override void WorldLoaded(WorldEvent e)
	{
		// a save made while the words stood brings them and this handler's state back as they were; anything else starts clean
		if (e.IsSaveGame) return;
		phase = IDLE; goesOn = false; words.Clear(); digit = null; fire.Clear(); fireLight = null; dark = null; floorGlow = null; chart = null; data = null; killer = null;
		tracking = 0; wayX.Clear(); wayY.Clear(); wayZ.Clear(); wayGap.Clear();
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
		killedAt = level.maptime;
		killer = players[who].attacker;
		let sc = RSQAS_Stats(EventHandler.Find("RSQAS_Stats"));
		killedBy = RSQAS_Stats.Foe(killer) ? String.Format("%s", killer.GetClassName()) : ""; killedTier = killedBy != "" && sc ? sc.TierOf(killer) : 0;
		if (players[who].mo) Mark(players[who].mo, false);
		let hh = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (hh && hh.run && hh.run.hOn)
		{
			phase = BACK; at = level.maptime + 70;
			Console.Printf("RSQAS hidden: the player fell on %s, the path is over", level.MapName);
			return;
		}
		data = RSQAS_MapData.Read(level.MapName, RSQAS_RoomArt.SkillBit());
		phase = FALLING;
		at = level.maptime + APPEAR;
		Console.Printf("RSQAS continue: the player fell on route map %s", level.MapName);
	}

	override void WorldTick()
	{
		if (phase == IDLE && !multiplayer) Track();
		if (phase == IDLE || phase == GONE || multiplayer) return;
		if (chart) chart.Step();
		Burn();
		if (phase == LEAVING)
		{
			phase = GONE;
			Console.Printf("RSQAS continue: %s is left for the title", level.MapName);
			level.ExitLevel(0, false);
			return;
		}
		let mo = players[who].mo;
		// THE USE BUTTON starts the map again for a fallen player, by itself (PlayerPawn.DeathThink): that takes a continue as fire does, and does nothing without one
		if ((phase == FALLING || phase == COUNTING || phase == BACK) && (players[who].playerstate == PST_ENTER || players[who].playerstate == PST_REBORN))
		{
			if (phase != BACK) Pay();
			players[who].playerstate = PST_DEAD;
		}
		if (phase == BACK)
		{
			if (mo && mo.health > 0) { phase = IDLE; return; }              // something else had him up again
			if (level.maptime < at) return;
			phase = GONE;
			let hh = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			if (hh && hh.run)
			{
				let r = hh.run;
				r.EndPath();
				if (goesOn)
				{
					// the same two maps are before him again
					r.path[r.row] = -1; r.col = r.row > 0 ? max(0, r.path[r.row - 1]) : 0; r.woke = true;
				}
				r.state = RSQAS_Run.CHOOSING; r.Save();
			}
			if (mo && mo.health <= 0) players[who].Resurrect();
			level.ChangeLevel(RSQAS_Handler.RoomFor(level.cluster), 0, CHANGELEVEL_NOINTERMISSION);
			return;
		}
		// up again without a map restart (a resurrection): the words go, and a later death counts afresh
		if (!mo || mo.health > 0 || players[who].playerstate != PST_DEAD)
		{
			if (phase != OVER) { Wipe(); PutOut(); phase = IDLE; Console.Printf("RSQAS continue: the player is up again, the words are gone"); return; }
		}
		if (phase == OVER && chart && level.maptime >= mapGoes) { chart.Wipe(); chart = null; }
		// PRESS FIRE: the engine itself takes only the use button from a fallen player, so fire is taken here, a press begun
		// after the count stands (a trigger still held from the fight is not one)
		int b = players[who].cmd.buttons & (BT_ATTACK | BT_OFFHANDATTACK), press = b & ~prevB;
		prevB = b;
		if (phase == COUNTING && press && players[who].playerstate == PST_DEAD && Pay())
		{
			Console.Printf("RSQAS continue: fire: he goes on");
			return;
		}
		if (level.maptime < at) return;
		if (phase == FALLING)
		{
			if (!mo) { phase = IDLE; return; }
			Place(mo);
			if (Held() < 1)
			{
				// no continue left: the ring is nearly shut as it stands up, and the white and GAME OVER come at once
				count = 0;
				LightFire();
				fireFrom = level.maptime - COUNT_TICS + 45;
				phase = COUNTING; at = level.maptime + 45;
				Console.Printf("RSQAS continue: none left");
				return;
			}
			count = FROM;
			ShowCount();
			if (data && data.ok)
			{
				chart = RSQAS_FallMap.Stand(page, data, -40, 48, 4, 112, 106, 260);
				chart.Marks(data, killer);
				chart.Way(wayX, wayY, wayZ, wayGap);
				Console.Printf("RSQAS continue: the map of the fall: %d walls, the way in %d pieces from %d points", chart.wall.Size(), chart.trail.Size(), wayX.Size());
			}
			LightFire();
			phase = COUNTING;
			at = level.maptime + SECOND;
			Console.Printf("RSQAS continue: CONTINUE? %d (%.0f units ahead, size %.2f)", count, DIST * size, size);
		}
		else if (phase == COUNTING)
		{
			if (count > 0)
			{
				count--;
				if (digit) digit.picnum = Seg(count); else if (count > 0) ShowCount();
				at = level.maptime + SECOND;
				Console.Printf("RSQAS continue: CONTINUE? %d", count);
				return;
			}
			Wipe();
			// the white takes the page, and GAME OVER comes out of it (gameover.zs)
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			ends = RSQAS_GameOver.Begin(page, who, h ? h.run : null, killedBy, killedTier);
			mapGoes = level.maptime + 3;
			phase = OVER;
			Console.Printf("RSQAS continue: GAME OVER");
		}
		else if (phase == OVER)
		{
			// the use button starts the map again for a fallen player (PlayerPawn.DeathThink): not from here
			if (players[who].playerstate == PST_ENTER || players[who].playerstate == PST_REBORN) players[who].playerstate = PST_DEAD;
			if (ends && ends.Step()) return;
			phase = GONE;
			// the route is thrown away, as "netevent rsqas_new" does. The route handler forgets it too, so that its
			// WorldUnloaded does not write this map back onto the card as a cleared one.
			RSQAS_Run.Clear();
			CVar.SaveConfig();                              // ROUTE-4 (code read 2026-12-24): the route's end and its line on the ranking are on the disk now, not only when the game is closed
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
