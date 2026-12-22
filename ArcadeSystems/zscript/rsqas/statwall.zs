// RSQ_ArcadeSystems -- THE STAT WALL (owner 2026-12-22 09:05, of his render 02: "the room can track player stats, stuff per
// weapon, damage taken, lots of fun stuff we can track. consider this an art project, we want something cool and fun ... we
// could spawn the player in front of it, animate it filling bars with stats and bars and numbers, and the icons at the botom
// could be our babel or bdxmve monsters seeing which ones we've killed and how many?").
//
// On the break room's south wall, behind the stand. He comes back from a map facing it, and the map he has just played is
// told on it, once, in about eight seconds, with hardly a word: the map's lines and its name, the time, the kills;
//   LEFT     every gun that did anything: a bar for the damage it did, the number of its kills
//   MIDDLE   the marine from behind in a ring: each of its bars is a side he was hit from, ahead of him at the top, and what
//            hit him comes flying in from there; under him, what it all came to
//   RIGHT    the four that hurt him most
//   BELOW    his health from the map's start to its end; then every kind of monster that was there, first a dark shape, then,
//            if he killed any, lit up in its own color with how many
// What is told was counted on the map by stats.zs (Record). Nothing flashes. With no map behind him there is no wall.
class RSQAS_Shape : RSQAS_CardGlyph { Default { RenderStyle "Translucent"; } }

class RSQAS_StatWall : EventHandler
{
	const HW = 152.0;           // half its width
	const TOP = 200.0; const FOOT = 22.0;
	const Y = -251.0;
	const SHRINK = 0.82;        // of all these measures, toward the middle of the wall: he can take it in without turning his head
	const RING = 23.0; const RCZ = 139.0;
	const DIRS = RSQAS_Stats.DIRS;
	const LAST = 330;

	RSQAS_Page page;
	Array<Actor> all;
	int t;
	bool up;
	// what is told
	String mapLump, mapTitle;
	int tics, kills, total, tookAll;
	Array<String> gunN; Array<int> gunK, gunD;
	int took[DIRS];
	Array<String> hurtN; Array<int> hurtT, hurtD;
	Array<int> life;
	Array<String> foeN; Array<int> foeT, foeK, foeA;
	// what moves
	RSQAS_Figures fTime, fKill, fTook;
	Array<Object> fGun, fHurt, fFoe;
	Array<Actor> bar; Array<double> barW;
	Array<Actor> dir; Array<double> dirL;
	Array<Actor> shot; Array<int> shotAt, shotDir;
	Array<Actor> foe, foeLine; Array<double> foeX;
	Array<int> foeWhen;

	static void Three(String s, out Array<String> n, out Array<int> a, out Array<int> b, out Array<int> c)
	{
		Array<String> f;
		s.Split(f, ",");
		for (int i = 0; i < f.Size(); i++)
		{
			Array<String> g;
			f[i].Split(g, ":");
			if (g.Size() < 3) continue;
			n.Push(g[0]); a.Push(g[1].ToInt(10)); b.Push(g[2].ToInt(10)); c.Push(g.Size() > 3 ? g[3].ToInt(10) : 0);
		}
	}

	String told;                // the record itself: a savegame carries it
	bool Read(bool saved = false)
	{
		let cv = CVar.FindCVar(RSQAS_Stats.WALL);
		if (!cv) return false;
		if (!saved) told = cv.GetString();
		Array<String> f;
		told.Split(f, "|");
		if (f.Size() != 11) return false;
		mapLump = f[0]; mapTitle = f[1]; tics = f[2].ToInt(10); kills = f[3].ToInt(10); total = f[4].ToInt(10);
		Array<int> none;
		gunN.Clear(); gunK.Clear(); gunD.Clear(); hurtN.Clear(); hurtT.Clear(); hurtD.Clear(); foeN.Clear(); foeT.Clear(); foeK.Clear(); foeA.Clear(); life.Clear();
		Three(f[5], gunN, gunK, gunD, none);
		tookAll = f[6].ToInt(10);
		Array<String> g;
		f[7].Split(g, ",");
		for (int i = 0; i < DIRS; i++) took[i] = i < g.Size() ? g[i].ToInt(10) : 0;
		Three(f[8], hurtN, hurtT, hurtD, none);
		g.Clear(); f[9].Split(g, ",");
		for (int i = 0; i < g.Size(); i++) if (g[i] != "") life.Push(g[i].ToInt(10));
		Three(f[10], foeN, foeT, foeK, foeA);
		// the most first
		for (int i = 0; i < gunN.Size(); i++) for (int j = i + 1; j < gunN.Size(); j++) if (gunD[j] > gunD[i])
			{ String s = gunN[i]; gunN[i] = gunN[j]; gunN[j] = s; int v = gunK[i]; gunK[i] = gunK[j]; gunK[j] = v; v = gunD[i]; gunD[i] = gunD[j]; gunD[j] = v; }
		for (int i = 0; i < hurtN.Size(); i++) for (int j = i + 1; j < hurtN.Size(); j++) if (hurtD[j] > hurtD[i])
			{ String s = hurtN[i]; hurtN[i] = hurtN[j]; hurtN[j] = s; int v = hurtT[i]; hurtT[i] = hurtT[j]; hurtT[j] = v; v = hurtD[i]; hurtD[i] = hurtD[j]; hurtD[j] = v; }
		for (int i = 0; i < foeN.Size(); i++) for (int j = i + 1; j < foeN.Size(); j++) if (foeK[j] > foeK[i] || (foeK[j] == foeK[i] && foeA[j] > foeA[i]))
			{ String s = foeN[i]; foeN[i] = foeN[j]; foeN[j] = s; int v = foeT[i]; foeT[i] = foeT[j]; foeT[j] = v; v = foeK[i]; foeK[i] = foeK[j]; foeK[j] = v; v = foeA[i]; foeA[i] = foeA[j]; foeA[j] = v; }
		return true;
	}

	// a thing's own picture: a monster's first frame from the front (in its painted color, where the color's pack is
	// loaded), a gun as it lies on the floor, or as it is held if it never lies there
	static play TextureID Picture(String cls, int tier)
	{
		TextureID x;
		class<Actor> c = cls;
		if (!c) return x;
		let def = GetDefaultByType(c);
		if (def && def.SpawnState) x = RSQAS_Look.Of(def.SpawnState, tier);
		int w = 0, h = 0;
		if (x.IsValid()) [w, h] = TexMan.GetSize(x);
		if (w < 4 && c is "Weapon")
		{
			x = GetDefaultByType((class<Weapon>)(c)).Icon;
			w = 0;
			if (x.IsValid()) [w, h] = TexMan.GetSize(x);
			if (w < 4) { let st = def.FindState("Ready"); if (st) x = st.GetSpriteTexture(0); }
		}
		return x;
	}
	// it, made to fit a box, its foot in the middle of the box's foot
	Actor Stood(class<Actor> cls, TextureID x, double cx, double foot, double near, double w, double h)
	{
		if (!x.IsValid()) return null;
		int tw, th; [tw, th] = TexMan.GetSize(x);
		if (tw < 1 || th < 1) return null;
		double k = min(w / tw, h / th);
		Vector2 o = TexMan.GetScaledOffset(x);
		let g = Actor.Spawn(cls, page.At(cx - tw * k * 0.5 + o.x * k, foot + th * k - o.y * k, near), NO_REPLACE);
		if (!g) return null;
		g.angle = page.facing; g.picnum = x; g.scale = (k * SHRINK, k * SHRINK);
		all.Push(g);
		return g;
	}
	// a strip of plain color: RQSCnn (tools/arcade/gameover_art.py): 0 to 6 the guns', 7 dark, 8 the room's violet, 9 green,
	// 20 and on the tiers'. (Pictures, not a stencil's shade: on this engine a stencil sprite's look runs over into the next ones.)
	Actor Strip(double x, double z, double w, double h, double near, int c)
	{
		let g = page.Flat(String.Format("graphics/rsqas/RQSC%02d.png", c), x, z, near, w, h);
		if (g) all.Push(g);
		return g;
	}
	Actor Pic(String tex, double x, double z, double near, double w, double h) { let g = page.Flat("graphics/rsqas/" .. tex .. ".png", x, z, near, w, h); if (g) all.Push(g); return g; }

	void Wipe()
	{
		for (int i = 0; i < all.Size(); i++) if (all[i]) all[i].Destroy();
		all.Clear(); bar.Clear(); barW.Clear(); dir.Clear(); dirL.Clear(); shot.Clear(); shotAt.Clear(); shotDir.Clear(); foe.Clear(); foeLine.Clear(); foeX.Clear(); foeWhen.Clear();
		for (int i = 0; i < fGun.Size(); i++) RSQAS_Figures(fGun[i]).Wipe();
		for (int i = 0; i < fHurt.Size(); i++) RSQAS_Figures(fHurt[i]).Wipe();
		for (int i = 0; i < fFoe.Size(); i++) RSQAS_Figures(fFoe[i]).Wipe();
		fGun.Clear(); fHurt.Clear(); fFoe.Clear();
		if (fTime) fTime.Wipe(); if (fKill) fKill.Wipe(); if (fTook) fTook.Wipe();
		up = false;
	}

	void Lay()
	{
		page = new("RSQAS_Page");
		page.mid = (0, Y, 0); page.right = (-1, 0); page.near = (0, 1); page.facing = 90; page.size = SHRINK; page.eye = 112; page.stretch = level.pixelstretch;
		// (the black behind it is the room's own: a board in the wall, tools/arcade/mkroom.py)
		// a line of the room's own light round it
		Actor l;
		l = Strip(-HW, TOP, HW * 2, 0.8, 0.4, 8); l = Strip(-HW, FOOT + 0.8, HW * 2, 0.8, 0.4, 8); l = Strip(-HW, TOP, 0.8, TOP - FOOT, 0.4, 8); l = Strip(HW - 0.8, TOP, 0.8, TOP - FOOT, 0.4, 8);
		// ITS HEAD
		let d = RSQAS_MapData.Read(mapLump, RSQAS_RoomArt.SkillBit());
		if (d && d.ok) RSQAS_Plan.Draw(page, d, 7, -HW + 16, TOP - 13, 1, 24, 18, 0.45, 90, all);
		double sc = min(0.42, 170.0 / (32 * max(1, int(mapTitle.Length()))));
		page.Text(mapTitle, "G", sc, -HW + 32, TOP - 13 + 16 * sc, 1, all);
		fTime = RSQAS_Figures.Make(page, "W", 0.50, HW - 5, TOP - 4, 1, 7);
		fKill = RSQAS_Figures.Make(page, "Y", 0.32, HW - 5, TOP - 14.5, 1, 11);
		l = Strip(-HW + 4, TOP - 22, HW * 2 - 8, 0.6, 1, 9);
		// THE GUNS
		int n = min(gunN.Size(), 7), best = 1;
		for (int i = 0; i < n; i++) best = max(best, gunD[i]);
		for (int i = 0; i < n; i++)
		{
			double z = TOP - 27 - i * 11.4;
			Stood("RSQAS_CardGlyph", Picture(gunN[i], 0), -HW + 17, z - 10, 1, 23, 10);
			l = Strip(-HW + 32, z - 1.5, 56, 7, 0.8, 7);
			bar.Push(Strip(-HW + 32, z - 1.5, 0.01, 7, 1.0, i)); barW.Push(56.0 * gunD[i] / best);
			Pic("RQSWG", -HW + 32, z - 1.5, 1.2, 56, 7);
			fGun.Push(RSQAS_Figures.Make(page, "W", 0.36, -HW + 108, z - 2, 1, 4));
		}
		// WHAT HE TOOK
		let him = Actor.Spawn("RSQAS_TitleMarine", page.At(0, RCZ - 21.5, 3), NO_REPLACE);
		if (him) { him.angle = page.facing + 180; him.scale = (0.60 * SHRINK, 0.60 * SHRINK); all.Push(him); }
		int most = 1;
		for (int i = 0; i < DIRS; i++) most = max(most, took[i]);
		for (int i = 0; i < DIRS; i++)
		{
			double a = i * 360.0 / DIRS, s = sin(a), c = cos(a);
			let g = page.Stroke(took[i] * 3 > most * 2 ? 3 : took[i] > 0 ? 8 : 2, s * RING, RCZ + c * RING, s * (RING + 2), RCZ + c * (RING + 2), 1, 4.6);
			if (g) all.Push(g);
			dir.Push(g); dirL.Push(2 + 13.0 * took[i] / most);
			for (int q = 0; took[i] > 0 && q < 1 + 3 * took[i] / most; q++) { shotAt.Push(78 + Random[rsqaswall](0, 90)); shotDir.Push(i); shot.Push(null); }
		}
		fTook = RSQAS_Figures.Make(page, "R", 0.44, 0.5 * 7.04 * RSQAS_Stats.Commas(tookAll).Length(), RCZ - RING - 15.5, 1, 7);
		// WHO DID IT
		for (int i = 0; i < min(4, hurtN.Size()); i++)
		{
			double z = TOP - 25 - i * 20.0;
			Stood("RSQAS_CardGlyph", Picture(hurtN[i], hurtT[i]), HW - 62, z - 19, 1, 24, 18);
			fHurt.Push(RSQAS_Figures.Make(page, "R", 0.36, HW - 5, z - 9, 1, 7));
		}
		// WHO WAS THERE
		int m = min(foeN.Size(), 28), per = m > 14 ? (m + 1) / 2 : max(m, 7);
		double cell = (HW * 2 - 8) / per, high = m > 14 ? 25.0 : 44.0;
		for (int i = 0; i < m; i++)
		{
			double cx = -HW + 4 + cell * (i % per + 0.5), foot = (m > 14 ? 50.5 - (i / per) * 26.0 : 37.0);
			let x = Picture(foeN[i], foeT[i]);
			let g = Stood("RSQAS_Shape", x, cx, foot + 4.5, 1, cell * 0.9, m > 14 ? 19 : 30);
			if (g) g.alpha = 0;
			foe.Push(g); foeX.Push(g ? g.pos.x : 0);
			let ln = Strip(cx - cell * 0.42, foot + 4, cell * 0.84, 0.7, 1.2, 20 + max(1, foeT[i])); if (ln) ln.bInvisible = true;
			foeLine.Push(ln);
			double fs = m > 14 ? 0.2 : 0.3;
			fFoe.Push(RSQAS_Figures.Make(page, "W", fs, cx + 0.5 * 16 * fs * String.Format("%d", foeK[i]).Length(), foot + 3, 1.2, 4));
			foeWhen.Push(195 + i * 4);
		}
		up = true; t = 0;
		Console.Printf("RSQAS stat wall: %s, %d guns, %d hurt him, %d kinds, %d pieces", mapLump, gunN.Size(), hurtN.Size(), foeN.Size(), all.Size());
	}

	static double Settle(double x) { x = 1 - clamp(x, 0, 1); return 1 - x * x * x; }

	void Tell()
	{
		t++;
		if (t > LAST + 4) return;
		double e = Settle((t - 12) / 50.0);
		int s = int(tics / 35 * e);
		fTime.Show(String.Format("%d:%02d", s / 60, s % 60));
		fKill.Show(String.Format("%d/%d", int(kills * Settle((t - 195) / 110.0)), total));
		for (int i = 0; i < bar.Size(); i++)
		{
			double u = Settle((t - 30 - i * 6) / 45.0);
			if (bar[i]) bar[i].scale.x = max(0.001, barW[i] * u * SHRINK / 8);
			if (t > 30 + i * 6) RSQAS_Figures(fGun[i]).Show(String.Format("%d", int(gunK[i] * u)));
		}
		// the hits come in, and the side they came from grows
		double got = Settle((t - 84) / 100.0);
		for (int i = 0; i < dir.Size(); i++) if (dir[i]) dir[i].scale.x = (2 + (dirL[i] - 2) * got) * SHRINK / 64.0;
		if (t > 80) fTook.Show(RSQAS_Stats.Commas(int(tookAll * got)));
		for (int i = 0; i < shot.Size(); i++)
		{
			int n = t - shotAt[i];
			if (n == 0) { shot[i] = Actor.Spawn("RSQAS_HoloDot", page.At(0, RCZ, 5), NO_REPLACE); if (shot[i]) { shot[i].picnum = TexMan.CheckForTexture("BAL1A0", TexMan.Type_Any); shot[i].scale = (0.36, 0.36); all.Push(shot[i]); } }
			if (n < 0 || !shot[i]) continue;
			if (n > 13) { shot[i].Destroy(); continue; }
			double a = shotDir[i] * 360.0 / DIRS, r = 58 - n * 4.0;
			shot[i].SetOrigin(page.At(sin(a) * r, RCZ + cos(a) * r, 5), n > 0);
			shot[i].alpha = clamp(n / 4.0, 0, 1);
		}
		for (int i = 0; i < fHurt.Size(); i++) if (t > 90 + i * 8) RSQAS_Figures(fHurt[i]).Show(RSQAS_Stats.Commas(int(hurtD[i] * Settle((t - 90 - i * 8) / 70.0))));
		// his health
		int n = life.Size(), k = n > 1 ? int((n - 1) * clamp((t - 110) / 80.0, 0, 1)) : 0;
		for (; drawn < k; drawn++)
		{
			double w = (HW * 2 - 8) / (n - 1), x = -HW + 4 + drawn * w;
			int h0 = min(life[drawn], 100), h1 = min(life[drawn + 1], 100);
			let g = page.Stroke(h1 > 60 ? 7 : h1 > 30 ? 3 : 8, x, 76.5 + h0 * 0.115, x + w, 76.5 + h1 * 0.115, 1, 0.9);
			if (g) all.Push(g);
		}
		// they come in from the right as dark shapes, and each one killed lights up
		for (int i = 0; i < foe.Size(); i++)
		{
			let g = foe[i];
			if (!g) continue;
			double u = Settle((t - 130 - i * 1.5) / 40.0);
			if (t <= 180 + foe.Size() * 2) { g.SetOrigin((foeX[i] - (1 - u) * 90, g.pos.y, g.pos.z), t > 1); g.alpha = t < foeWhen[i] || foeK[i] <= 0 ? u * 0.17 : 1; }
			if (foeK[i] <= 0) continue;
			int since = t - foeWhen[i];
			if (since == 0) { g.alpha = 1; g.SetOrigin((foeX[i], g.pos.y, g.pos.z), false); if (foeLine[i]) foeLine[i].bInvisible = false; }
			if (since >= 0) RSQAS_Figures(fFoe[i]).Show(String.Format("%d", max(1, int(foeK[i] * Settle(since / 22.0)))));
		}
	}
	int drawn;

	override void WorldLoaded(WorldEvent e) { if (!e.IsSaveGame) { up = false; page = null; all.Clear(); } }

	// a saved room comes back with the wall told
	void Again() { Wipe(); drawn = 0; if (Read(true)) { Lay(); while (t < LAST) Tell(); } }

	override void WorldTick()
	{
		if (level.maptime == 2 && !multiplayer)
		{
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			if (!h || !h.inRoom || h.leaving || !h.run || !h.run.valid || h.run.state != RSQAS_Run.CHOOSING || h.run.row == 0) return;
			if (!Read()) return;
			drawn = 0;
			Lay();
			let mo = players[consoleplayer].mo;         // he comes in facing it
			if (mo) mo.A_SetAngle(270);
		}
		if (up) Tell();
	}
}
