// RSQ_ArcadeSystems -- GAME OVER, AS THREE PANELS (owner 2026-12-22 09:16, of his render 33: "when the continue runs out and the
// game over appears and we fade to white, let's have the GAME OVER smoothly move to the top center of the screen ... and we
// have this tryptch thing appear where the left side counts up total stats like time, kills, damamge, shots, jumps,
// crouches, all sorts of wacky shit ... and we pick four or five goofy ones in addition to the ones that matter. on the right
// side we enter a 3 character handle for our score, which is tallied above it from 0 smoothly up to where it ended. instead
// of the cyberdemon, we can have our Avatar standing looking solemn.").
//
//   out of the white   GAME OVER, big, then on its way up to the top as the white goes
//   LEFT               what he did over the whole route (stats.zs): the six that matter, then the five that stand out most
//   MIDDLE             THE ENEMY THAT KILLED HIM (owner 10:24, of the marine that stood there first: "the middle screen is bad ...
//                      can we do a tiered sprite of the last enemy that killed you, complete with it's shader fx, against a
//                      black background with flames in the distance?"): walking on the spot in its own tier's picture and
//                      shader, now and then at its attack, and the series' flames small and far behind it. Killed by nothing
//                      alive and never hurt by an enemy: the marine, his head down (marinelow.md3)
//   RIGHT              the score, counted up from nothing; three letters; the ranking with this run's row in it
// The letters: forward and back change one, left and right go along, fire (or use) takes it. His last three stand there to
// begin with. With no place on the ranking there is nothing to write.
// It stands on continue.zs's page and is stepped by it. Nothing flashes, the camera is never touched.
class RSQAS_LowMarine : Actor
{
	Default { +NOGRAVITY +NOBLOCKMAP +NOINTERACTION +BRIGHT +NOSAVEGAME +NOTONAUTOMAP }
	States { Spawn: BAL1 ABCDEF 15; Loop; }
}

// a number (or any short line) whose letters change: a fixed row of places, filled from the right
class RSQAS_Figures play
{
	Array<Actor> slot;
	String font, cur;
	static RSQAS_Figures Make(RSQAS_Page p, String font, double sc, double rightX, double z, double t, int n)
	{
		let f = new("RSQAS_Figures");
		f.font = font;
		for (int i = 0; i < n; i++)
		{
			let g = Actor.Spawn("RSQAS_CardGlyph", p.At(rightX - (i + 1) * 16 * sc, z, t), NO_REPLACE);
			if (g) { g.angle = p.facing; g.scale = (sc * p.size, sc * p.size); g.bInvisible = true; }
			f.slot.Push(g);
		}
		return f;
	}
	void Show(String s)
	{
		if (s == cur) return;
		cur = s;
		int n = s.Length();
		for (int i = 0; i < slot.Size(); i++)
		{
			let g = slot[i];
			if (!g) continue;
			int ch = i < n ? s.ByteAt(n - 1 - i) : 32;
			g.bInvisible = ch <= 32;
			if (ch > 32) g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", font, ch), TexMan.Type_Any);
		}
	}
	void Wipe() { for (int i = 0; i < slot.Size(); i++) if (slot[i]) slot[i].Destroy(); slot.Clear(); }
}

class RSQAS_GameOver play
{
	const RISE = 38;            // tics GAME OVER stands alone in the white
	const GLIDE = 40;           // tics it takes to the top
	const PANEL = 58;           // the panels start to come in
	const COMEIN = 26;
	const ROWS_AT = 92;         // the first line of the count
	const ROW_EVERY = 11;       // tics from one line to the next
	const ROW_ROLL = 24;        // tics a line's figure takes to its number
	const SCORE_TICS = 110;
	const HOLD = 35 * 5;        // after the last letter
	const PATIENCE = 35 * 60;   // and with nobody at the buttons
	const GOOFY = 5;
	const L0 = -105.0; const L1 = -34.0; const M1 = 32.0; const R0 = 34.0; const R1 = 105.0;
	const RC = 69.5;            // the right panel's middle
	const TOPZ = 103.0; const PH = 100.0;

	RSQAS_Page page;
	int who, t, idle, done, place, score, cursor, repeat, lastDir, seedNo, goal, topCol;
	int letters[3];
	bool ready, wrote;
	Array<Actor> title, all;
	Actor pan[3], back, him, ruleTop;
	Actor ground;
	String foe; int tier;       // the enemy, and its color
	Actor beast; State act; int actTics, acts; double beastK;
	Array<Actor> far;           // the flames behind it
	Actor cell[3], glyph[3];
	Array<int> stat; Array<double> want; Array<int> from;
	Array<Object> figs;
	RSQAS_Figures total;
	Array<String> rkName; Array<int> rkScore, rkSeed, rkGoal, rkCol;
	Array<Object> rows;         // the ranking's lines
	int shown;
	int prevButtons;

	static RSQAS_GameOver Begin(RSQAS_Page p, int who, RSQAS_Run run, String killer, int killerTier)
	{
		let g = new("RSQAS_GameOver");
		g.page = p; g.who = who; g.done = -1;
		g.prevButtons = -1;
		g.seedNo = run ? run.seed : 0;
		g.goal = run ? run.Beaten() : 0; g.topCol = run ? run.top : 0;
		let st = RSQAS_Stats(EventHandler.Find("RSQAS_Stats"));
		g.foe = killer; g.tier = killerTier;
		if (g.foe == "" && st) { g.foe = st.foeLast; g.tier = st.foeLastTier; }
		int s = RSQAS_Handler.ScoreNow();
		g.score = s >= 0 ? s : (st ? int(st.Total(RSQAS_Stats.KILLS)) : 0);
		if (st)
		{
			for (int i = 0; i < RSQAS_Stats.CORE; i++) g.stat.Push(i);
			Array<int> odd;
			st.Pick(GOOFY, odd);
			for (int i = 0; i < odd.Size(); i++) g.stat.Push(odd[i]);
			for (int i = 0; i < g.stat.Size(); i++) g.want.Push(st.Total(g.stat[i]));
		}
		RSQAS_Run.Ranking(g.rkName, g.rkScore, g.rkSeed, g.rkGoal, g.rkCol);
		int at = RSQAS_Run.Place(g.goal, g.topCol, g.score);
		g.place = at < RSQAS_Run.RANK_ROWS ? at : -1;
		if (g.place >= 0)
		{
			g.rkName.Insert(at, "   "); g.rkScore.Insert(at, g.score); g.rkGoal.Insert(at, g.goal);
			if (g.rkName.Size() > RSQAS_Run.RANK_ROWS) { g.rkName.Pop(); g.rkScore.Pop(); g.rkGoal.Pop(); }
		}
		let cv = CVar.FindCVar("rsqas_name");
		String n = cv ? cv.GetString() : "";
		if (n.Length() != 3) n = RSQAS_Tally.Initials(players[who]);
		for (int i = 0; i < 3; i++) g.letters[i] = n.ByteAt(i);
		String w = "GAME OVER";
		for (int i = 0; i < w.Length(); i++)
		{
			Actor a = null;
			if (w.ByteAt(i) > 32)
			{
				a = Actor.Spawn("RSQAS_CardGlyph", p.At(0, 60, 0), NO_REPLACE);
				if (a) { a.angle = p.facing; a.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQCG%03d.png", w.ByteAt(i)), TexMan.Type_Any); }
			}
			g.title.Push(a);
		}
		g.PlaceTitle(false);
		String log = "";
		for (int i = 0; i < g.stat.Size(); i++) log = log .. (i ? ", " : "") .. RSQAS_Stats.NameOf(g.stat[i]) .. " " .. RSQAS_Stats.Say(g.stat[i], g.want[i]);
		Console.Printf("RSQAS game over: score %d, place %d: %s", g.score, g.place, log);
		return g;
	}

	static double Ease(double x) { x = clamp(x, 0, 1); return x * x * (3 - 2 * x); }
	static double Settle(double x) { x = 1 - clamp(x, 0, 1); return 1 - x * x * x; }

	void PlaceTitle(bool smooth)
	{
		double k = Ease(double(t - RISE) / GLIDE);
		double grow = 0.72 + 0.28 * Settle(t / 26.0);
		double sc = (0.50 * grow) * (1 - k) + 0.52 * k, z = 54 * (1 - k) + 123 * k, near = 82 * (1 - k) + 1.5 * k;      // (first well inside the white ring)
		int n = title.Size();
		for (int i = 0; i < n; i++)
		{
			let a = title[i];
			if (!a) continue;
			a.SetOrigin(page.At((i - n * 0.5) * 32 * sc, z + 10 * (1 - k) * (grow - 1), near), smooth);
			a.scale = (sc * page.size, sc * page.size);
			a.alpha = clamp(t / 10.0, 0, 1);
		}
	}

	Actor Card(String tex, double x, double z, double near, double w, double h) { let g = page.Flat("graphics/rsqas/" .. tex .. ".png", x, z, near, w, h); if (g) all.Push(g); return g; }

	const FEET = 13.0;          // where it stands on the page
	bool StandIt()
	{
		class<Actor> c = foe;
		if (!c) return false;
		act = Of("See");
		if (!act) act = GetDefaultByType(c).SpawnState;
		TextureID x = RSQAS_Look.Of(act, tier);
		if (!x.IsValid()) return false;
		int w, h; [w, h] = TexMan.GetSize(x);
		if (w < 4) return false;
		beastK = min(62.0 / w, 82.0 / h);
		beast = Actor.Spawn("RSQAS_CardGlyph", page.At(0, FEET, 7), NO_REPLACE);
		if (!beast) return false;
		beast.angle = page.facing; beast.scale = (beastK * page.size, beastK * page.size);
		all.Push(beast);
		actTics = 0;
		Console.Printf("RSQAS game over: killed by %s, tier %d, drawn as %s", foe, tier, TexMan.GetName(x));
		return true;
	}
	State Of(StateLabel l) { class<Actor> c = foe; return c ? GetDefaultByType(c).FindState(l) : null; }
	// its own frames, one after another: its walk, and after every few steps of it its attack once
	void Move()
	{
		if (!beast) return;
		if (--actTics > 0) return;
		State nx = act ? act.NextState : null;
		acts++;
		State see = Of("See");
		if (acts > 0 && acts > 34 && see) { State m = Of("Missile"); if (!m) m = Of("Melee"); if (m) { nx = m; acts = -30; } else acts = 0; }
		else if (acts < 0 && nx && see && nx.InStateSequence(see)) acts = 0;           // (the attack is over)
		else if (acts == -1) nx = see;
		for (int i = 0; i < 12; i++)                                                   // past frames that last no time or show nothing
		{
			if (!nx) { nx = see; acts = max(acts, 0); }
			if (!nx) return;
			TextureID x; bool fl;
			[x, fl] = RSQAS_Look.Of(nx, tier);
			int w = 0, h = 0;
			if (x.IsValid()) [w, h] = TexMan.GetSize(x);
			if (nx.Tics != 0 && w > 4)
			{
				beast.picnum = x; beast.bXFlip = fl;
				break;
			}
			nx = nx.NextState;
		}
		act = nx;
		actTics = act.Tics < 0 ? 20 : clamp(act.Tics, 2, 20);
	}
	// the flames far off, along the panel's horizon: three rows, the furthest the smallest and dimmest
	void Kindle()
	{
		for (int i = 0; i < 45; i++)
		{
			let g = Actor.Spawn("RSQAS_White", page.At(0, 20, 0.5), NO_REPLACE);
			if (!g) continue;
			g.angle = page.facing; g.bWallSprite = true; g.bInvisible = true;
			far.Push(g); all.Push(g);
		}
	}
	void Flicker(double lift, double show)
	{
		for (int i = 0; i < far.Size(); i++)
		{
			let g = far[i];
			if (!g) continue;
			int row = i % 3, kind = 1 + int(RSQAS_Continue.Chance(i, 3) * 6);
			g.bInvisible = show < 0.3;
			g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQPF%d%02d.png", kind, (t / 2 + int(RSQAS_Continue.Chance(i, 4) * 16)) % 16), TexMan.Type_Any);
			double tall = (row == 0 ? 6 : row == 1 ? 9 : 13) * (0.7 + 0.6 * RSQAS_Continue.Chance(i, 2)), k = tall / RSQAS_Continue.PicTall(kind);
			double x = (L1 + 5) + (M1 - L1 - 10) * ((i / 3) + RSQAS_Continue.Chance(i, 1)) / 15.0;
			g.scale = (k * 1.25 * page.size, k * page.size);
			g.alpha = show * (row == 0 ? 0.35 : row == 1 ? 0.6 : 0.9);
			g.SetOrigin(page.At(x, (row == 0 ? 24.5 : row == 1 ? 22.5 : 19.5) + lift, 0.4 + row * 0.5), true);
		}
	}

	// the three panels, coming in from the left, from below and from the right
	void Panels()
	{
		if (t == PANEL)
		{
			back = Card("RQGOB", -114, 132, -10, 228, 134);
			if (back) back.alpha = 0;
			pan[0] = Card("RQGOL", L0, TOPZ, 0, L1 - L0, PH);
			pan[1] = Card("RQGOM", L1 + 2, TOPZ, 0, M1 - L1 - 2, PH);
			pan[2] = Card("RQGOR", R0, TOPZ, 0, R1 - R0, PH);
			if (!StandIt())
			{
				him = Actor.Spawn("RSQAS_LowMarine", page.At(0, 7, 9), NO_REPLACE);
				if (him) { him.angle = page.facing; him.scale = (1.42 * page.size, 1.42 * page.size); all.Push(him); }
			}
			Kindle();
			ground = Card("RQGOG", L1 + 2.7, 26, 2.4, M1 - L1 - 3.4, 22.3);         // the near ground, over the flames' feet
		}
		if (t < PANEL) return;
		double u = Settle(double(t - PANEL) / COMEIN), v = 1 - u;
		Move();
		Flicker(-60 * v, u);
		if (t > PANEL + COMEIN + 1) return;
		if (ground) { ground.SetOrigin(page.At(L1 + 2.7, 26 - 60 * v, 2.4), t > PANEL); ground.alpha = u; }
		if (beast) { beast.SetOrigin(page.At(0, FEET - 60 * v, 7), t > PANEL); beast.bInvisible = u < 0.35; }
		if (back) back.alpha = 0.92 * u;
		if (pan[0]) { pan[0].SetOrigin(page.At(L0 - 90 * v, TOPZ, 0), t > PANEL); pan[0].alpha = u; }
		if (pan[1]) { pan[1].SetOrigin(page.At(L1 + 2, TOPZ - 60 * v, 0), t > PANEL); pan[1].alpha = u; }
		if (pan[2]) { pan[2].SetOrigin(page.At(R0 + 90 * v, TOPZ, 0), t > PANEL); pan[2].alpha = u; }
		if (him) { him.SetOrigin(page.At(0, 7 - 60 * v, 9), t > PANEL); him.bInvisible = u < 0.35; }
	}

	// the count: a line every so often, its figure running up to its number
	void Count()
	{
		if (shown < stat.Size() && t >= ROWS_AT + shown * ROW_EVERY)
		{
			int i = shown++;
			bool core = i < RSQAS_Stats.CORE;
			double z = 98.5 - i * 8.4 - (core ? 0 : 2.6);
			String nm = RSQAS_Stats.NameOf(stat[i]);
			String font = core ? "W" : "A";
			int cut = -1;
			if (nm.Length() > 13)                               // two lines: cut at the space nearest the middle
				for (int c = 0; c < nm.Length(); c++) if (nm.ByteAt(c) == 32 && (cut < 0 || abs(c - int(nm.Length()) / 2) < abs(cut - int(nm.Length()) / 2))) cut = c;
			if (cut < 0) page.Text(nm, font, 0.17, L0 + 3.5, z, 1.2, all);
			else
			{
				page.Text(nm.Left(cut), font, 0.17, L0 + 3.5, z + 1.7, 1.2, all);
				page.Text(nm.Mid(cut + 1), font, 0.17, L0 + 3.5, z - 1.7, 1.2, all);
			}
			figs.Push(RSQAS_Figures.Make(page, core ? "W" : "Y", 0.225, L1 - 3.5, z + 0.5, 1.2, 9));
			from.Push(t);
			if (i == RSQAS_Stats.CORE) { let l = page.Stroke(7, L0 + 4, z + 3.2, L1 - 4, z + 3.2, 1.1, 0.35); if (l) all.Push(l); }
		}
		for (int i = 0; i < figs.Size(); i++)
		{
			double u = Settle(double(t - from[i]) / ROW_ROLL);
			if (t <= from[i] + ROW_ROLL + 1) RSQAS_Figures(figs[i]).Show(RSQAS_Stats.Say(stat[i], want[i] * u));
		}
	}

	void Tot()
	{
		if (t == ROWS_AT)
		{
			page.Text("SCORE", "A", 0.22, RC - 5 * 16 * 0.22 * 0.5, 98.5, 1.2, all);
			total = RSQAS_Figures.Make(page, "Y", 0.42, RC + 0.5 * 16 * 0.42 * RSQAS_Stats.Commas(score).Length(), 93, 1.2, 11);
		}
		if (t >= ROWS_AT && total) total.Show(RSQAS_Stats.Commas(int(score * Ease(double(t - ROWS_AT) / SCORE_TICS))));
		int up = ROWS_AT + SCORE_TICS + 4;
		if (t == up)
		{
			for (int i = 0; i < rkName.Size(); i++)
			{
				double z = (place >= 0 ? 46 : 74) - i * 8;
				String f = i == place ? "Y" : "W";
				page.Text(String.Format("%d", i + 1), f, 0.24, R0 + 5, z, 1.2, all);
				let nm = RSQAS_Figures.Make(page, f, 0.24, R0 + 14 + 3 * 16 * 0.24, z, 1.2, 3);
				let sc = RSQAS_Figures.Make(page, f, 0.24, R1 - 5, z, 1.2, 10);
				page.Text(String.Format("%d", rkGoal[i]), f, 0.24, R0 + 14 + 6.4 * 16 * 0.24, z, 1.2, all);          // the maps he beat: the table goes by them
				nm.Show(rkName[i]); sc.Show(RSQAS_Stats.Commas(rkScore[i]));
				rows.Push(nm); rows.Push(sc);
			}
			if (place >= 0)
				for (int i = 0; i < 3; i++)
				{
					cell[i] = Card("RQGOC", RC + (i - 1.5) * 20 + 1, 78, 1, 18, 24);
					glyph[i] = Actor.Spawn("RSQAS_CardGlyph", page.At(RC + (i - 1) * 20 - 7.6, 73.4, 1.8), NO_REPLACE);
					if (glyph[i]) { glyph[i].angle = page.facing; glyph[i].scale = (0.46 * page.size, 0.46 * page.size); all.Push(glyph[i]); }
				}
			else done = t;
			ready = true;
			Spell();
		}
	}

	void Spell()
	{
		if (place < 0) return;
		String s = "";
		for (int i = 0; i < 3; i++)
		{
			s.AppendCharacter(letters[i]);
			if (glyph[i]) glyph[i].picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", "G", letters[i]), TexMan.Type_Any);
			if (cell[i]) cell[i].picnum = TexMan.CheckForTexture(!wrote && i == cursor ? "graphics/rsqas/RQGOS.png" : "graphics/rsqas/RQGOC.png", TexMan.Type_Any);
		}
		if (place * 2 < rows.Size()) RSQAS_Figures(rows[place * 2]).Show(s);
	}

	void Sign()
	{
		wrote = true; done = t;
		String s = "";
		for (int i = 0; i < 3; i++) s.AppendCharacter(letters[i]);
		let cv = CVar.FindCVar("rsqas_name");
		if (cv) cv.SetString(s);
		RSQAS_Run.Rank(s, score, seedNo, goal, topCol);
		Spell();
		Console.Printf("RSQAS game over: %s signs for place %d with %d", s, place + 1, score);
	}

	static int Turn(int ch, int d)          // A to Z, then 0 to 9, and round
	{
		int k = ch >= 65 ? ch - 65 : 26 + ch - 48;
		k = (k + d + 36) % 36;
		return k < 26 ? 65 + k : 48 + k - 26;
	}

	void Buttons()
	{
		let p = players[who];
		int b = p.cmd.buttons, fresh = prevButtons < 0 ? 0 : b & ~prevButtons;
		prevButtons = b;
		if (!ready || wrote || place < 0) return;
		idle++;
		int f = p.cmd.forwardmove, s = p.cmd.sidemove;
		// (a key comes as a button, a headset's stick as the move)
		if (b & BT_FORWARD) f = 12800; else if (b & BT_BACK) f = -12800;
		if (b & BT_MOVERIGHT) s = 12800; else if (b & BT_MOVELEFT) s = -12800;
		int dir = abs(f) > abs(s) ? (f > 2000 ? 1 : f < -2000 ? 2 : 0) : (s > 2000 ? 3 : s < -2000 ? 4 : 0);
		repeat = dir == lastDir ? repeat + 1 : 0;
		lastDir = dir;
		bool go = dir && (repeat == 0 || (repeat > 12 && repeat % (dir < 3 ? 4 : 9) == 0));
		if (go)
		{
			idle = 0;
			if (dir == 1) letters[cursor] = Turn(letters[cursor], 1);
			else if (dir == 2) letters[cursor] = Turn(letters[cursor], -1);
			else cursor = clamp(cursor + (dir == 3 ? 1 : -1), 0, 2);
			if (p.mo) p.mo.A_StartSound("rsqas/pass_move1", CHAN_AUTO, CHANF_UI);
			Spell();
		}
		if (fresh & (BT_ATTACK | BT_OFFHANDATTACK | BT_USE))
		{
			idle = 0;
			if (p.mo) p.mo.A_StartSound("rsqas/pass_select", CHAN_AUTO, CHANF_UI);
			if (cursor < 2) { cursor++; Spell(); } else Sign();
		}
		if (idle > PATIENCE) Sign();
	}

	// one tic; false when it is over
	bool Step()
	{
		t++;
		if (t <= RISE + GLIDE + 2) PlaceTitle(true);
		if (t == RISE + GLIDE + 2) { ruleTop = page.Stroke(3, L0, 104.8, R1, 104.8, 0.5, 0.7); if (ruleTop) all.Push(ruleTop); }
		Panels();
		if (t >= ROWS_AT) { Count(); Tot(); }
		Buttons();
		return done < 0 || t < max(done, ROWS_AT + stat.Size() * ROW_EVERY) + HOLD;
	}

	void Wipe()
	{
		for (int i = 0; i < title.Size(); i++) if (title[i]) title[i].Destroy();
		for (int i = 0; i < all.Size(); i++) if (all[i]) all[i].Destroy();
		for (int i = 0; i < figs.Size(); i++) RSQAS_Figures(figs[i]).Wipe();
		for (int i = 0; i < rows.Size(); i++) RSQAS_Figures(rows[i]).Wipe();
		if (total) total.Wipe();
	}
}
