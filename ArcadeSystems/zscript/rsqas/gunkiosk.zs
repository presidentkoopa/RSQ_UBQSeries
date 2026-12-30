// RSQ_ArcadeSystems -- THE GUN KIOSK (owner 2026-12-23 12:50: "how about a kiosk that shows your currently held mainhand and offhand weapon, and you can re-roll
// your GBOVR stats for a price?"). On the east wall between the south corner's rib and the radio, facing west; the model is tools/arcade/forge/gold.py's (guns).
//
//   THE GUNS    the one in each hand turns slowly over its plate, his right one on the right: its own pickup picture or model, and its name
//   THE LIST    under each: what RSQ Gun Bonsai VR has on it, every upgrade by its own name, and its level
//   HE SELLS ONE   a finger stays on a line until it has filled: that upgrade goes, the rest stay, and three others stand in gold in its place. He stays on one
//               of them: it goes on at the same level. The price is over the list: 100 gold, twice as much each time for that gun on this route
// The three wait for him however long he takes: they, and the count, are on Gun Bonsai's own record of the gun (GunBonsaiOffhandVR/rsq/zscript/reroll.zs), which
// goes from map to map and into every save. Without RSQ Gun Bonsai VR it only shows the guns, and without RSQ Score it sells nothing.
class RSQAS_PropGunKiosk : RSQAS_Prop {}

// IS A ROUTE ON? For other mods, asked by name (ServiceIterator.Find("RSQAS_RouteService")): GetInt("route") 1 in the break room, on any of this mod's own maps, and
// on the map the route is playing; else 0. RSQ Gun Bonsai VR (no Respec there) and RSQ Gadgets (no gift there: the machine sells them) ask. It reads the card
// itself, so it is right before any handler has woken up on the map.
class RSQAS_RouteService : Service
{
	static clearscope int On()
	{
		if (level.MapName.Left(4) ~== "rsqa") return 1;
		// ROUTE-3, GOLD-2 (code read 2026-12-24): only a game that has been in the break room is on a route (handler.zs RSQAS_Loaded.route), whatever map an old card names
		let st = RSQAS_Loaded(StaticEventHandler.Find("RSQAS_Loaded"));
		if (st && !st.route) return 0;
		let r = RSQAS_Run.Load();
		return r.valid && r.state == RSQAS_Run.PLAYING && r.Current() ~== level.MapName ? 1 : 0;
	}
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg) { return request ~== "route" ? On() : 0; }
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg) { return request ~== "route" ? On() : 0; }
	override int GetIntData(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg) { return request ~== "route" ? On() : 0; }
}

class RSQAS_GunKioskToy : RSQAS_Toy
{
	const KIX = 447.6; const KIY = -106.0; const FACE = 3.0;
	const MIDS = 19.3; const HALFL = 16.4;                       // a half's middle, and half a line's width
	const ROWS = 7; const ROW0 = 48.9; const ROWSTEP = 3.8;
	const NAMEZ = 55.0; const GUNZ = 59.8;
	const FIRSTCOST = 100;
	const FILLT = 16;                                            // tics a finger stays on a line until it is taken
	Weapon held[2];
	Actor gun[2], pad[2];
	String was[2];
	Array<Actor> bits0, bits1;
	Array<String> cls0, cls1;                                    // the class each line stands for, "" nothing to touch there
	int leaf[2], leaves[2], at[2], since[2];                       // which seven of them are shown; the line a hand is on
	bool used[2], onPad[2], picking[2];
	int cost[2], quiet;
	Actor fill[2];

	static Service Of(String n) { return RSQAS_Toy.Svc(n); }
	int Route() { return room && room.roomH && room.roomH.run ? room.roomH.run.seed : 0; }
	// a half's middle along the page: his main hand's gun is on the side that hand is on
	double Mid(int s)
	{
		let c = CVar.GetCVar("vr_control_scheme", players[consoleplayer]);
		bool left = c && c.GetInt() >= 10;
		return (s == 0) != left ? MIDS : -MIDS;
	}
	static double RowZ(int r) { return ROW0 - r * ROWSTEP; }

	override void Lay()
	{
		Put("RSQAS_PropGunKiosk", (KIX, KIY, 0), 90);
		for (int i = -3; i <= 3; i += 2) Block(KIX - 1, KIY + i * 10, 7, 76);          // (7: his finger reaches the board. It was 10, and 0.79 m)
		Write((KIX - FACE - 0.1, KIY, 0), 180);
		bits0.Clear(); bits1.Clear(); cls0.Clear(); cls1.Clear();
		for (int s = 0; s < 2; s++) { held[s] = null; gun[s] = null; pad[s] = null; fill[s] = null; was[s] = "?"; at[s] = -1; used[s] = onPad[s] = false; }
	}
	override void Wipe()
	{
		for (int s = 0; s < 2; s++) { Clean(s); if (gun[s]) gun[s].Destroy(); if (fill[s]) fill[s].Destroy(); }
		Super.Wipe();
	}
	void Clean(int s)
	{
		if (s == 0) { for (int i = 0; i < bits0.Size(); i++) if (bits0[i]) bits0[i].Destroy(); bits0.Clear(); cls0.Clear(); }
		else { for (int i = 0; i < bits1.Size(); i++) if (bits1[i]) bits1[i].Destroy(); bits1.Clear(); cls1.Clear(); }
	}

	// the gun in the hand, as it lies on a floor, no wider than its bay
	void Show(int s, Weapon w)
	{
		held[s] = w;
		if (gun[s]) gun[s].Destroy();
		gun[s] = null; leaf[s] = 0;
		if (!w || !RSQAS_BenchToy.Shows(w)) return;
		class<Actor> c = w.GetClass();
		let g = Actor.Spawn(c, page.At(Mid(s), GUNZ, 4.6), NO_REPLACE);
		if (!g) return;
		g.bSpecial = false; g.bNoGravity = true; g.bDropped = false; g.bSolid = false; g.vel = (0, 0, 0);
		g.bNoInteraction = true;                                // GOLD-1 (code read 2026-12-24): on show only; no hand of RSQ Distance Grab's takes it
		TextureID x = RSQAS_Toy.ItemPic(w.GetClassName());
		if (x.IsValid())
		{
			int tw, th; [tw, th] = TexMan.GetSize(x);
			double k = min(1.0, min(25.0 / max(1.0, tw * abs(g.scale.x)), 10.5 / max(1.0, th * abs(g.scale.y))));
			g.scale *= k;
		}
		gun[s] = g;
	}

	void Bar(int s, String tex, double x, double z, double w, double t, double al, Array<Actor> into)
	{
		let b = page.Flat(tex, x, z, t, w, 3.2);
		if (!b) return;
		b.A_SetRenderStyle(al, STYLE_Translucent);
		into.Push(b);
	}
	void Fade(Array<Actor> a, int from, double al) { for (int i = from; i < a.Size(); i++) if (a[i]) a[i].A_SetRenderStyle(al, STYLE_Translucent); }

	void Tell(int s, PlayerPawn mo)
	{
		let w = held[s];
		let gb = Of("RSQGB_Service"), b = Of("RS_ScoreService");
		String ups = "", offer = "";
		int sold = 0, gold = -1;
		if (w && gb) { ups = gb.GetString("upgrades", "", 0, 0, w); offer = gb.GetString("reroll.offer", "", 0, 0, w); sold = max(0, gb.GetInt("reroll.count", "", Route(), 0, w)); }
		if (b) gold = max(0, b.GetInt("gold", "", 0, 0, mo));
		cost[s] = FIRSTCOST << min(sold, 14);
		String now = String.Format("%s/%s/%s/%d/%d/%d", w ? String.Format("%s", w.GetTag()) : "", ups, offer, cost[s], gold < 0 ? 2 : gold >= cost[s], leaf[s]);
		if (now == was[s]) return;
		was[s] = now;
		Clean(s);
		Array<Actor> bits; Array<String> cls;
		picking[s] = offer != "";
		leaves[s] = 1;
		double m = Mid(s);
		if (w)
		{
			String nm = w.GetTag();
			double wide = ups != "" && gold >= 0 && !picking[s] ? 23.0 : 32.0, k = min(0.125, wide / (16.0 * max(1, int(nm.Length()))));
			page.Text(nm, "W", k, m - HALFL, NAMEZ, 0.4, bits);
			if (ups != "" && gold >= 0 && !picking[s])
			{
				String c = String.Format("%d", cost[s]);
				page.Text(c, gold >= cost[s] ? "Y" : "R", 0.115, m + HALFL - int(c.Length()) * 1.84, NAMEZ, 0.4, bits);
			}
		}
		Array<String> line;
		if (ups != "") ups.Split(line, "|");
		int r = 0;
		if (picking[s])                                          // the three he picks from, first, in gold
		{
			Array<String> three;
			offer.Split(three, "|");
			for (int i = 0; i < three.Size() && r < 3; i++)
			{
				Array<String> f;
				three[i].Split(f, ":");
				if (f.Size() < 3) continue;
				Bar(s, "graphics/rsqas/RQSC01.png", m - HALFL, RowZ(r), HALFL * 2, 0.15, 0.24, bits);
				PutLine(f[0], f[1], "Y", m, RowZ(r), bits);
				cls.Push(f[2]);
				r++;
			}
		}
		int room4 = ROWS - r;
		leaves[s] = max(1, (line.Size() + room4 - 1) / room4);
		if (leaf[s] >= leaves[s]) leaf[s] = 0;
		for (int i = leaf[s] * room4; i < line.Size() && r < ROWS; i++)
		{
			Array<String> f;
			line[i].Split(f, ":");
			if (f.Size() < 4) continue;
			int from = bits.Size();
			if (!picking[s]) Bar(s, "graphics/rsqas/RQSC01.png", m - HALFL, RowZ(r), HALFL * 2, 0.15, 0.09, bits);
			PutLine(f[0], f[2], "W", m, RowZ(r), bits);
			if (picking[s]) Fade(bits, from, 0.35);
			cls.Push(picking[s] || gold < 0 ? "" : f[3]);
			r++;
		}
		if (s == 0) { bits0.Move(bits); cls0.Move(cls); } else { bits1.Move(bits); cls1.Move(cls); }
		// more than the board holds: a gold pad on the console turns to the next ones
		if (leaves[s] > 1 && !pad[s]) pad[s] = Put("RSQAS_PropPad", PadAt(s), 0);
		else if (leaves[s] <= 1 && pad[s]) { pad[s].Destroy(); pad[s] = null; }
	}
	Vector3 PadAt(int s) { return page.At(Mid(s), 19.2, 5.2); }
	void PutLine(String nm, String lv, String font, double m, double z, Array<Actor> into)
	{
		double k = min(0.10, 27.5 / (16.0 * max(1, int(nm.Length()))));
		page.Text(nm, font, k, m - HALFL + 0.7, z - 1.6 + k * 8, 0.45, into);
		page.Text(lv, "Y", 0.10, m + HALFL - 0.7 - int(lv.Length()) * 1.6, z - 0.8, 0.45, into);
	}
	String ClassAt(int s, int r) { return s == 0 ? (r < cls0.Size() ? cls0[r] : "") : (r < cls1.Size() ? cls1[r] : ""); }

	void Choose(int s, int r, PlayerPawn mo)
	{
		let gb = Of("RSQGB_Service"), b = Of("RS_ScoreService");
		String c = ClassAt(s, r);
		if (!gb || !held[s] || c == "") return;
		if (picking[s])
		{
			if (gb.GetInt("reroll.pick", c, 0, 0, held[s]) > 0) Say("rsqas/kiosk_pick"); else No();
			was[s] = "?";
			return;
		}
		if (!b || b.GetInt("gold", "", 0, 0, mo) < cost[s] || gb.GetInt("reroll.take", c, Route(), 0, held[s]) < 1) { No(); return; }
		b.GetInt("gold.spend", "kiosk", cost[s], 0, mo);
		Say("rsqas/kiosk_sell"); leaf[s] = 0; was[s] = "?";
	}
	void No() { if (quiet <= 0) { Say("rsqas/vend_no"); quiet = 14; } }

	// where hand i is on the board: a half and a line of it, -1 on none
	int, int Row(RSQAS_ToyHands h, int i)
	{
		if (!h.good[i]) return -1, -1;
		double x, z;
		if (h.vr)
		{
			Vector2 d = h.palm[i].xy - page.mid.xy;
			double t = d dot page.near;
			if (t < -4 || t > 4.5) return -1, -1;
			x = d dot page.right; z = h.palm[i].z;
		}
		else
		{
			Vector2 d = h.mo.pos.xy - page.mid.xy;
			double t = d dot page.near, go = -(h.way[i].xy dot page.near);
			if (t < 1 || go < 0.05 || t / go > 72) return -1, -1;
			d += h.way[i].xy * (t / go);
			x = d dot page.right; z = h.mo.player.viewz + h.way[i].z * (t / go);
		}
		int r = int(floor((ROW0 + 0.3 - z) / ROWSTEP));
		if (z > ROW0 + 0.3 || r < 0 || r >= ROWS) return -1, -1;
		for (int s = 0; s < 2; s++) if (abs(x - Mid(s)) < HALFL + 0.6) return s, r;
		return -1, -1;
	}

	override void Step(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		if (mo.pos.x > KIX + 24) return;                         // (he is behind the wall it stands at)
		if (quiet > 0) quiet--;
		for (int s = 0; s < 2; s++)
		{
			Weapon w = s ? mo.player.OffhandWeapon : mo.player.ReadyWeapon;
			if (w && w.bPowered_Up && w.SisterWeapon) w = w.SisterWeapon;
			if (w != held[s]) Show(s, w);
			if (was[s] == "?" || level.maptime % 11 == s * 5) Tell(s, mo);
			if (gun[s]) { gun[s].vel = (0, 0, 0); gun[s].SetOrigin(page.At(Mid(s), GUNZ + 0.5 * sin(level.maptime * 2.2 + s * 90), 4.6), true); gun[s].angle += 1.0; }
		}
		bool here = abs(mo.pos.y - KIY) < 70 && mo.pos.x > KIX - 85;
		for (int i = 0; i < 2; i++)
		{
			int s = -1, r = -1;
			if (here) [s, r] = Row(h, i);
			bool sells = s >= 0 && ClassAt(s, r) != "";
			if (here && h.good[i])                                // the pad that turns the list
				for (int q = 0; q < 2; q++)
				{
					if (!pad[q]) continue;
					bool on = h.Off(i, PadAt(q) + (0, 0, 1.5)) < 4.2;
					if (h.vr ? on && !onPad[i] : on && h.press[i]) { leaf[q] = (leaf[q] + 1) % leaves[q]; was[q] = "?"; Say("rsqas/vend_key"); }
					if (on) { onPad[i] = true; s = -1; break; }
					if (q == 1 || !pad[1]) onPad[i] = false;
				}
			if (!h.vr) { if (sells && h.press[i]) { Choose(s, r, mo); return; } continue; }
			int n = sells ? s * 100 + r : -1;
			if (s >= 0) h.Hold(i, "open");                       // (the gun is out of the finger's way; it is his still)
			if (n != at[i]) { at[i] = n; since[i] = level.maptime; if (n < 0) used[i] = false; if (fill[i]) { fill[i].Destroy(); fill[i] = null; } }
			if (n < 0 || used[i]) continue;
			// THE LINE FILLS while the finger stays on it: nothing is sold by brushing past
			double k = min(1.0, (level.maptime - since[i]) / double(FILLT));
			if (!fill[i]) { fill[i] = page.Flat("graphics/rsqas/RQSC01.png", Mid(s) - HALFL, RowZ(r), 0.25, 1, 3.2); if (fill[i]) fill[i].A_SetRenderStyle(0.5, STYLE_Translucent); }
			if (fill[i]) fill[i].scale.x = max(0.01, HALFL * 2 * k / 8.0);
			if (k < 1) continue;
			used[i] = true;                                     // (one sale a touch: the finger leaves the board before the next)
			if (fill[i]) { fill[i].Destroy(); fill[i] = null; }
			Choose(s, r, mo);
		}
	}
}
