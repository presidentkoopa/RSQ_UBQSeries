// RSQ_ArcadeSystems -- FOUR LOCKERS FOR PARTS, numbered (owner 2026-12-29: "Can we make 4 lockers, numbered? and have them store X number of parts? between saves? return to
// break room, etc."; "open lock with actual avatar hand, or press use next to it, I guess. present a grid inventoy where parts are Y by Z in size, player can organize their
// locker. over time we expand it or some shit"). South wall, between the gadget machine and the parts bench.
//
//   THE DOOR     a hand takes the handle and swings it; let go past half, it falls open, else shut. Use on it does the same. One stands open at a time
//   THE GRID     COLS by ROWS squares. A part takes as many as its model is long and high (partsize.txt, measured by tools; one that is not in it: by its place on a gun)
//   THE TRAYROWS     under the grid: what he carries. The blue button brings the next ones, when there are more
//   HIS HAND     grips a part, carries it, lets go: over free squares it stays there (green), else it goes back where it was. Let go over the tray, or outside: it is his again.
//                Without a headset: use picks up what he looks at, use again puts it down
//
// KEPT BETWEEN SAVES: a line of text for each locker in the engine's ini (rsqas_locker1 to 4), as the route's card is: "<columns>x<rows>;<class>,<x>,<y>,<w>,<h>|..." So a new
// game, a new route and a death leave them as they are; and an older save loaded after something was put away has it twice. A part whose set is not loaded keeps its squares, as a
// dark shape, and is there again with the set.
class RSQAS_PropLocker1 : RSQAS_Prop {}
class RSQAS_PropLocker2 : RSQAS_Prop {}
class RSQAS_PropLocker3 : RSQAS_Prop {}
class RSQAS_PropLocker4 : RSQAS_Prop {}
class RSQAS_PropLockerDoor1 : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_PropLockerDoor2 : RSQAS_PropLockerDoor1 {}
class RSQAS_PropLockerDoor3 : RSQAS_PropLockerDoor1 {}
class RSQAS_PropLockerDoor4 : RSQAS_PropLockerDoor1 {}

class RSQAS_Stowed play
{
	String cls;
	int x, y, w, h;             // its squares, from the left and from the top
	double sc, mx, mz;          // its size in here, and where its model's middle is
	int many;                   // in the tray: how many of it he has
	Actor mo;                   // what is seen of it
	class<Inventory> Kind() { class<Inventory> c = cls; return c; }
	void Gone() { if (mo) mo.Destroy(); mo = null; }
}

class RSQAS_LockersToy : RSQAS_Toy
{
	const COUNT = 4; const FIRSTX = 200.0; const APART = 22.6; const WIDE = 22.0; const BACKY = -255.0; const FRONTY = -242.0;
	const COLS = 8; const ROWS = 10; const TRAYROWS = 3; const CELL = 2.5;
	const LEFT = -10.0; const GRIDTOP = 54.9; const TRAYTOP = 27.4;       // on the page: x to his right, z over the floor
	const PLANEY = -249.0; const PARTY = -246.4;
	const FULLOPEN = 112.0; const NEXTX = 0.0; const NEXTZ = 15.0;
	Actor door[COUNT];
	double swing[COUNT], to[COUNT];
	int cur, grab, wait;                        // which is open, -1 none; which hand has a door; 
	int grabbed;
	Array<RSQAS_Stowed> kept, bag;
	Array<Actor> panel;
	Array<String> known; Array<double> size;    // partsize.txt: five numbers for each name
	bool measured;
	int page0, pages;                           // which tray full is shown
	Actor nextKey;
	RSQAS_Stowed held;
	bool fromBag; int hand; double offx, offz; int hx, hy;
	Actor shade; int full;

	static double DoorX(int i) { return FIRSTX + (COUNT - 1 - i) * APART; }		// 1 to 4 from his left

	override void Lay()
	{
		cur = -1; grab = -1; grabbed = -1; held = null; shade = null; nextKey = null; full = 0; page0 = 0; wait = 0;
		for (int i = 0; i < COUNT; i++)
		{
			swing[i] = 0; to[i] = 0;
			static const class<Actor> BODY[] = { "RSQAS_PropLocker1", "RSQAS_PropLocker2", "RSQAS_PropLocker3", "RSQAS_PropLocker4" };          // (a light of its own for each)
			Put(BODY[i], (DoorX(i), BACKY, 0));
			static const class<Actor> DOORS[] = { "RSQAS_PropLockerDoor1", "RSQAS_PropLockerDoor2", "RSQAS_PropLockerDoor3", "RSQAS_PropLockerDoor4" };
			door[i] = Put(DOORS[i], (DoorX(i) + WIDE / 2, FRONTY, 0));
			Block(DoorX(i), BACKY + 6, 11, 62);
		}
	}

	// ---- HOW LARGE A PART IS IN HERE
	void Measure()
	{
		if (measured) return;
		measured = true;
		int l = Wads.CheckNumForFullName("zscript/rsqas/partsize.txt");
		if (l < 0) return;
		Array<String> line;
		Wads.ReadLump(l).Split(line, "\n", TOK_SKIPEMPTY);
		for (int i = 0; i < line.Size(); i++)
		{
			if (line[i].Left(2) == "//") continue;
			Array<String> f; line[i].Split(f, " ", TOK_SKIPEMPTY);
			if (f.Size() < 6) continue;
			known.Push(f[0].MakeLower());
			for (int k = 1; k < 6; k++) size.Push(f[k].ToDouble());
		}
	}
	RSQAS_Stowed Make(String cls)
	{
		Measure();
		let s = new("RSQAS_Stowed");
		s.cls = cls; s.many = 1; s.sc = 0.7; s.w = 1; s.h = 1;
		String low = cls; low = low.MakeLower();
		int at = known.Find(low);
		if (at < known.Size())
		{
			s.w = clamp(int(size[at * 5]), 1, COLS); s.h = clamp(int(size[at * 5 + 1]), 1, TRAYROWS);
			s.sc = size[at * 5 + 2]; s.mx = size[at * 5 + 3]; s.mz = size[at * 5 + 4];
			return s;
		}
		// muzzle, top, under, side, stock, magazine, charm, barrel, front
		static const int ACROSS[] = { 2, 1, 1, 1, 2, 1, 1, 4, 2 };
		static const int UP[] = { 1, 1, 1, 1, 2, 1, 1, 1, 1 };
		int p = RSQAS_PartsToy.Get(RSQAS_PartsToy.About(cls), "place").ToInt();
		if (p >= 0 && p < 9) { s.w = ACROSS[p]; s.h = UP[p]; }
		return s;
	}

	// ---- THE SQUARES
	static bool Free(Array<RSQAS_Stowed> list, int x, int y, int w, int h, int rows)
	{
		if (x < 0 || y < 0 || x + w > COLS || y + h > rows) return false;
		for (int i = 0; i < list.Size(); i++)
		{
			let o = list[i];
			if (x < o.x + o.w && o.x < x + w && y < o.y + o.h && o.y < y + h) return false;
		}
		return true;
	}
	static bool, int, int Room(Array<RSQAS_Stowed> list, int w, int h, int rows)
	{
		for (int y = 0; y + h <= rows; y++) for (int x = 0; x + w <= COLS; x++) if (Free(list, x, y, w, h, rows)) return true, x, y;
		return false, 0, 0;
	}

	// ---- WHAT IS KEPT
	static CVar Line(int i) { return CVar.FindCVar(String.Format("rsqas_locker%d", i + 1)); }
	void Load(int i)
	{
		kept.Clear();
		let cv = Line(i);
		String s = cv ? cv.GetString() : "";
		int cut = s.IndexOf(";");
		if (cut < 0) return;
		Array<String> one;
		s.Mid(cut + 1).Split(one, "|", TOK_SKIPEMPTY);
		for (int k = 0; k < one.Size(); k++)
		{
			Array<String> f; one[k].Split(f, ",");
			if (f.Size() < 5 || f[0] == "") continue;
			let p = Make(f[0]);
			if (!p.Kind()) { p.w = clamp(f[3].ToInt(), 1, COLS); p.h = clamp(f[4].ToInt(), 1, TRAYROWS); }          // its set is not loaded: as large as it was
			p.x = f[1].ToInt(); p.y = f[2].ToInt();
			if (!Free(kept, p.x, p.y, p.w, p.h, ROWS))                                                             // (a set made anew may have made it larger)
			{
				bool ok; int nx, ny; [ok, nx, ny] = Room(kept, p.w, p.h, ROWS);
				if (!ok) { p.w = 1; p.h = 1; [ok, nx, ny] = Room(kept, 1, 1, ROWS); }
				p.x = nx; p.y = ny;
				if (!ok) { let mo = players[consoleplayer].mo; if (mo && p.Kind()) mo.GiveInventory(p.Kind(), 1); continue; }
			}
			kept.Push(p);
		}
	}
	void Save()
	{
		if (cur < 0) return;
		let cv = Line(cur);
		if (!cv) return;
		String s = String.Format("%dx%d;", COLS, ROWS);
		for (int k = 0; k < kept.Size(); k++) s.AppendFormat("%s%s,%d,%d,%d,%d", k ? "|" : "", kept[k].cls, kept[k].x, kept[k].y, kept[k].w, kept[k].h);
		cv.SetString(s);
	}

	// ---- WHAT IS SEEN
	void Show(RSQAS_Stowed p, bool tray, Array<Actor> with)
	{
		p.Gone();
		double top = tray ? TRAYTOP : GRIDTOP;
		let c = p.Kind();
		if (!c)
		{
			let g = page.Flat("graphics/rsqas/lockers/dark.png", LEFT + p.x * CELL + 0.2, top - p.y * CELL - 0.2, 1.2, p.w * CELL - 0.4, p.h * CELL - 0.4);
			p.mo = g;
			return;
		}
		p.mo = Look(c, p.sc);
		if (p.mo) p.mo.SetOrigin(Stand(p, LEFT + (p.x + p.w * 0.5) * CELL, top - (p.y + p.h * 0.5) * CELL, PARTY), false);
		if (tray && p.many > 1) page.Text(String.Format("%d", p.many), "Y", 0.09, LEFT + (p.x + p.w) * CELL - 1.6, top - (p.y + p.h) * CELL + 0.3, 5.0, with);
	}
	Actor Look(class<Inventory> c, double sc)
	{
		let g = Actor.Spawn(c, (DoorX(max(cur, 0)), PARTY, 40), NO_REPLACE);
		if (!g) return null;
		g.bSpecial = false; g.bNoGravity = true; g.bNoInteraction = true; g.bDropped = false; g.vel = (0, 0, 0);
		g.angle = 180; g.scale = g.scale * sc;             // its muzzle end to his right
		return g;
	}
	// where its actor stands, for its middle to be at this place of the page
	Vector3 Stand(RSQAS_Stowed p, double x, double z, double y) { return (DoorX(cur) - x + p.mx * p.sc, y, z - p.mz * p.sc); }

	void Tray(PlayerPawn mo)
	{
		for (int i = 0; i < bag.Size(); i++) bag[i].Gone();
		bag.Clear(); Rub();
		if (nextKey) nextKey.Destroy();
		nextKey = null;
		if (cur < 0 || !mo) return;
		int full0 = 0;
		Array<RSQAS_Stowed> pageful;
		for (let v = mo.Inv; v; v = v.Inv)
		{
			if (v.Amount < 1 || v is "Weapon" || v is "Ammo") continue;
			String n = v.GetClassName();
			if (RSQAS_PartsToy.About(n) == "") continue;
			let p = Make(n);
			p.many = v.Amount;
			bool ok; int x, y; [ok, x, y] = Room(pageful, p.w, p.h, TRAYROWS);
			if (!ok) { full0++; pageful.Clear(); [ok, x, y] = Room(pageful, p.w, p.h, TRAYROWS); }
			p.x = x; p.y = y;
			pageful.Push(p);
			if (full0 == page0) bag.Push(p);
		}
		pages = full0 + 1;
		if (page0 >= pages) { page0 = 0; if (pages > 0 && bag.Size() == 0 && pageful.Size()) { Tray(mo); return; } }
		for (int i = 0; i < bag.Size(); i++) Show(bag[i], true, sign);
		if (pages > 1) { nextKey = Actor.Spawn("RSQAS_PropButton2", (DoorX(cur) - NEXTX, FRONTY - 2.0, NEXTZ - 1.6), NO_REPLACE); if (nextKey) nextKey.scale = (0.5, 0.5); }
	}
	void Tell(String s)
	{
		double sc = min(0.2, 19.0 / (16.0 * max(1, int(s.Length()))));
		page.Text(s, "R", sc, -int(s.Length()) * 8 * sc, 56, 3, sign);
	}

	// ---- OPEN AND SHUT
	void Open(int i, PlayerPawn mo)
	{
		if (cur == i) return;
		if (cur >= 0) Shut(mo);
		cur = i; page0 = 0; full = 0;
		Write((DoorX(i), PLANEY, 0), 90);
		Actor g = page.Flat("graphics/rsqas/lockers/grid" .. (i + 1) .. ".png", LEFT, GRIDTOP, 0, COLS * CELL, ROWS * CELL); if (g) panel.Push(g);
		g = page.Flat("graphics/rsqas/lockers/tray" .. (i + 1) .. ".png", LEFT, TRAYTOP, 0, COLS * CELL, TRAYROWS * CELL); if (g) panel.Push(g);
		Load(i);
		for (int k = 0; k < kept.Size(); k++) Show(kept[k], false, sign);
		Tray(mo);
	}
	void Shut(PlayerPawn mo)
	{
		if (cur < 0) return;
		Back(mo);
		Save();
		CVar.SaveConfig();
		for (int k = 0; k < kept.Size(); k++) kept[k].Gone();
		for (int k = 0; k < bag.Size(); k++) bag[k].Gone();
		for (int k = 0; k < panel.Size(); k++) if (panel[k]) panel[k].Destroy();
		kept.Clear(); bag.Clear(); panel.Clear(); Rub();
		if (nextKey) nextKey.Destroy();
		nextKey = null;
		to[cur] = 0;
		cur = -1;
	}
	Vector3 Handle(int i)
	{
		double a = -swing[i], lx = -WIDE + 2.3, ly = 2.6;
		return (DoorX(i) + WIDE / 2 + lx * cos(a) - ly * sin(a), FRONTY + lx * sin(a) + ly * cos(a), 36.5);
	}

	// ---- A PART IN HIS HAND
	// where a hand is on the open locker's page; false: not near it
	bool, double, double Over(RSQAS_ToyHands h, int i)
	{
		if (cur < 0 || !h.good[i]) return false, 0, 0;
		Vector3 p = h.palm[i];
		if (!h.vr)
		{
			Vector3 e = (h.mo.pos.xy, h.mo.player.viewz);
			if (h.way[i].y > -0.05) return false, 0, 0;
			double far = (PARTY - e.y) / h.way[i].y;
			if (far < 0 || far > 90) return false, 0, 0;
			p = e + h.way[i] * far;
		}
		double x = DoorX(cur) - p.x;
		return abs(p.y - PARTY) < 8 && abs(x) < WIDE / 2 + 2 && p.z > 12 && p.z < 60, x, p.z;
	}
	static int Which(Array<RSQAS_Stowed> list, double x, double z, double top)
	{
		int cx = int(floor((x - LEFT) / CELL)), cy = int(floor((top - z) / CELL));
		for (int k = 0; k < list.Size(); k++) { let o = list[k]; if (cx >= o.x && cx < o.x + o.w && cy >= o.y && cy < o.y + o.h) return k; }
		return -1;
	}
	bool Pick(int i, double x, double z, PlayerPawn mo)
	{
		int k = Which(kept, x, z, GRIDTOP);
		if (k >= 0)
		{
			if (!kept[k].Kind()) { Say("rsqas/switch_no", door[cur]); return false; }          // (a dark one stays: there is nothing to give him)
			held = kept[k]; hx = held.x; hy = held.y; fromBag = false;
			kept.Delete(k);
		}
		else
		{
			k = Which(bag, x, z, TRAYTOP);
			if (k < 0) return false;
			held = Make(bag[k].cls); fromBag = true;
			held.x = bag[k].x; held.y = bag[k].y;
			held.mo = Look(held.Kind(), held.sc);
			if (bag[k].many < 2) bag[k].Gone();                 // (more of it: the others stay to be seen)
		}
		double top = fromBag ? TRAYTOP : GRIDTOP;
		offx = LEFT + (held.x + held.w * 0.5) * CELL - x; offz = top - (held.y + held.h * 0.5) * CELL - z;
		hand = i;
		Say("rsqas/bench", door[cur]);
		return true;
	}
	// the squares it would take, let go here
	bool, int, int Aim(double x, double z)
	{
		int gx = int(round((x + offx - LEFT) / CELL - held.w * 0.5)), gy = int(round((GRIDTOP - z - offz) / CELL - held.h * 0.5));
		gx = clamp(gx, 0, COLS - held.w);
		if (gy < 0 && gy > -2) gy = 0;
		return gy >= 0 && gy + held.h <= ROWS && Free(kept, gx, gy, held.w, held.h, ROWS), gx, gy;
	}
	// back where it was
	void Back(PlayerPawn mo)
	{
		if (!held) return;
		if (shade) shade.Destroy();
		shade = null;
		if (fromBag) held.Gone();
		else { held.x = hx; held.y = hy; kept.Push(held); Show(held, false, sign); }
		held = null;
	}
	void Drop(bool on, double x, double z, PlayerPawn mo)
	{
		if (shade) shade.Destroy();
		shade = null;
		bool grid = on && z + offz > GRIDTOP - ROWS * CELL - 0.6;
		if (grid)
		{
			bool ok; int gx, gy; [ok, gx, gy] = Aim(x, z);
			let v = fromBag ? mo.FindInventory(held.Kind()) : null;
			if (ok && (!fromBag || (v && v.Amount > 0)))
			{
				if (fromBag) mo.TakeInventory(held.Kind(), 1);
				held.x = gx; held.y = gy; held.many = 1;
				kept.Push(held);
				Show(held, false, sign);
				held = null;
				Say("rsqas/switch_lamp", door[cur]);
				Save(); Tray(mo);
				return;
			}
			bool any; int ax, ay; [any, ax, ay] = Room(kept, held.w, held.h, ROWS);
			if (fromBag && !any) full = 70;
			Say("rsqas/switch_no", door[cur]);
			Back(mo); Tray(mo);
			if (full) Tell("LOCKER MAXX'D");
			return;
		}
		if (fromBag) { Back(mo); Tray(mo); return; }
		// out of the locker: his again, if he can carry one more
		let c = held.Kind();
		let v = mo.FindInventory(c);
		if (v && v.Amount >= v.MaxAmount) { Say("rsqas/switch_no", door[cur]); Back(mo); return; }
		int before = v ? v.Amount : 0;
		mo.GiveInventory(c, 1);
		v = mo.FindInventory(c);
		if (!v || v.Amount <= before) { Say("rsqas/switch_no", door[cur]); Back(mo); return; }
		held.Gone(); held = null;
		Say("rsqas/bench", door[cur]);
		Save(); Tray(mo);
	}

	override void Step(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		if (!door[0]) return;
		bool here = abs(mo.pos.x - FIRSTX - APART * 1.5) < 100 && mo.pos.y < FRONTY + 90;
		if (!here && cur >= 0) { grab = -1; Say("rsqas/switch_throw", door[cur]); Shut(mo); }
		for (int i = 0; i < COUNT; i++)
		{
			if (grab >= 0 && grabbed == i) continue;
			if (abs(to[i] - swing[i]) < 0.3) swing[i] = to[i]; else swing[i] += (to[i] - swing[i]) * 0.22;
			door[i].angle = -swing[i];
		}
		if (wait > 0) wait--;
		if (full > 0 && --full == 0 && cur >= 0) Tray(mo);
		if (!here || shut || taken) return;

		// a door in his hand
		if (grab >= 0)
		{
			int i = grabbed;
			if (h.good[grab] && h.grip[grab])
			{
				h.Want(grab);
				Vector2 d = h.palm[grab].xy - (DoorX(i) + WIDE / 2, FRONTY);
				double a = atan2(d.y, -d.x);
				if (a < -90) a = FULLOPEN;
				swing[i] = clamp(a, 0, FULLOPEN); to[i] = swing[i];
				door[i].angle = -swing[i];
				if (swing[i] > 30 && cur != i) Open(i, mo);
				h.Hold(grab, "grip", Handle(i), true);
				return;
			}
			grab = -1;
			if (swing[i] > (cur == i ? 60 : 30)) { Open(i, mo); to[i] = FULLOPEN; }
			else { if (cur == i) Shut(mo); to[i] = 0; Say("rsqas/switch_throw", door[i]); }
			return;
		}

		// a part in his hand
		if (held)
		{
			bool on; double x, z; [on, x, z] = Over(h, hand);
			if (held.mo)
			{
				if (on) held.mo.SetOrigin(Stand(held, x + offx, z + offz, PARTY + 1.6), true);
				else if (h.vr) held.mo.SetOrigin(h.palm[hand] + (held.mx * held.sc - offx, 0, offz - held.mz * held.sc), true);
			}
			bool ok; int gx, gy; [ok, gx, gy] = Aim(x, z);
			if (shade) shade.Destroy();
			shade = null;
			if (on && z + offz > GRIDTOP - ROWS * CELL - 0.6)
				shade = page.Flat(ok ? "graphics/rsqas/lockers/ok.png" : "graphics/rsqas/lockers/no.png", LEFT + gx * CELL, GRIDTOP - clamp(gy, 0, ROWS - held.h) * CELL, 0.5, held.w * CELL, held.h * CELL);
			h.Want(hand);
			if (h.vr) h.Hold(hand, "grip");
			if (h.vr ? !h.good[hand] || !h.grip[hand] : h.press[hand]) Drop(on, x, z, mo);
			return;
		}

		for (int i = 0; i < 2; i++)
		{
			if (!h.good[i]) continue;
			if (cur >= 0 && swing[cur] > 45)
			{
				if (nextKey && wait == 0 && h.Off(i, nextKey.pos + (0, 0, 1)) < 3)
				{
					h.Want(i);
					if (h.vr || h.press[i]) { wait = 18; page0 = (page0 + 1) % max(1, pages); Say("rsqas/switch_lamp", door[cur]); Tray(mo); return; }
				}
				bool on; double x, z; [on, x, z] = Over(h, i);
				if (on && (Which(kept, x, z, GRIDTOP) >= 0 || Which(bag, x, z, TRAYTOP) >= 0))
				{
					h.Want(i);
					if (h.press[i] && Pick(i, x, z, mo)) return;
					continue;
				}
			}
			for (int k = 0; k < COUNT; k++)
			{
				if (h.vr)
				{
					if (h.Off(i, Handle(k)) > 6) continue;
					h.Want(i);
					if (!h.press[i]) continue;
					grab = i; grabbed = k;
					Say("rsqas/switch_take", door[k]);
					return;
				}
				// use: on a shut door anywhere on it; on the open one, on its handle's side or on the locker where there is no part
				if (!h.press[i] || h.way[i].y > -0.05) continue;
				Vector3 e = (mo.pos.xy, mo.player.viewz);
				double far = (FRONTY - e.y) / h.way[i].y;
				if (far < 0 || far > 90 || abs(e.x + h.way[i].x * far - DoorX(k)) > WIDE / 2 || abs(e.z + h.way[i].z * far - H2) > H2) continue;
				Say("rsqas/switch_take", door[k]);
				if (cur == k) Shut(mo);
				else { Open(k, mo); to[k] = FULLOPEN; }
				return;
			}
		}
	}
	const H2 = 31.0;            // half a locker's height
	override void Wipe()
	{
		Shut(players[consoleplayer].mo);
		Super.Wipe();
	}
}
