// RSQ_ArcadeSystems -- THE TITLE SCREEN: our own main menu, drawn over the title map (maps/TITLEMAP.wad).
// The owner's layout (2026-12-21, the mock-up he was shown and his choice of rows at 20:02): the scene on the left
// falling to pure black on the right, the game's name in the thin letters over one white line, the rows on the black
// side with a solid block cursor. The title screen says DOOM ARCADE (owner 2026-12-22 23:24; it said RADIANT SILVERGUN).
// Nothing here blinks or flashes: letters type in once, the chosen row slides out, the cursor is a solid block.
//
// The screen is one flat panel in the headset, taller than wide (4.0 : 4.5), so everything is laid out on an 800 x 900
// page and stretched to the panel. The letters are textures (tools/arcade/gen_art.py thin_letters): RQTBnnn the big
// alphabet, RQTSnnn the small one, nnn the ASCII code.
// Nothing stands in the black half (owner 20:24: no monster there).
//
// THE ROWS. GAME START is Doom's own New Game (class, episode, skill); Arcade Route is one of its episodes, so it has no row of
// its own (owner 2026-12-22 22:53: "they're the same thing"). TRAINING ROOM starts its episode at once, with no skill question (Straight below; owner 2026-12-24 15:12),
// found by name in the game's own episode list; it shows only when RSQ Controls (its map's home) is loaded. MEMORY CARD is the
// load screen. RANKING opens the table of the best five routes (RSQAS_RankMenu below; tally.zs fills it). STAFF ROLL plays the
// credits (rollmenu.zs); it stands where RADIO did (same message: "take radio off of title, put Staff Roll on there").
//
// THE DEMO (owner 2026-12-23 08:29: "it's called a demo. yes"): the menu left alone for DEMO_WAIT shows the ranking, then the staff roll, then stands again, and
// so on for as long as nobody touches it. Any press ends it, and that press does nothing else. Only on the title, never over a game.
class RSQAS_MainMenu : ListMenu
{
	const PW = 800.0;
	const PH = 900.0;
	const ROW_X = 480.0;
	const ROW_Y = 614.0;
	const ROW_H = 29.0;
	const SLIDE_OUT = 14.0;
	// the marine: his pictures' left and top, and their size; how many there are to a breath, and tics each (tools/arcade/title_marine.py)
	const HIM_X = -10.0; const HIM_Y = 56.0; const HIM_K = 0.82; const HIM_N = 48; const HIM_TICS = 3;

	enum ERow { R_START, R_TRAIN, R_CARD, R_PASS, R_ROLL, R_RANK, R_OPTION, R_QUIT };

	Array<String> label;
	Array<int> kind;
	Array<bool> live;
	int sel;
	int age;			// tics since the menu opened: the type-in runs on it
	double slide[64];	// each row's slide, eased
	int trainEp, mapCount;
	int credits;		// THE CONTINUES HE HOLDS on the route on the card; a new game's one when there is none
	bool boot;			// the boot screen runs first, once a session (render 54)
	RSQAS_Session session;
	const DEMO_WAIT = 35 * 30;	// tics without a press before the demo
	const DEMO_RANK = 35 * 10;	// and how long it shows the ranking
	int idle;			// tics since the last press; on the menu itself only while it is the one in front
	bool demo;			// this page (the ranking, the roll) was opened by the demo
	bool wasDemo;		// the menu has just come back from it
	// THE START (owner 2026-12-23 13:28: "statuc. dots. music starts. this screen, the fbi screen. black screen. splash screen. main menu,"; "this screen" is his picture of a
	// board's check sum; 13:26: "i expected a cacophony of noise and static and letters appearing in different places"). Its clock is the session's (title.zs), since its first
	// tics come before this menu is up.
	const NOISE = 50; const DOTGAP = 14; const DOTS_END = NOISE + 56;		// the noise; from one dot to the next; and where the dots end and the song begins
	const SUM_END = DOTS_END + 105; const PAGE_END = SUM_END + 105; const SPLASH = PAGE_END + 18;		// the board check (its own clock: boardcheck.zs), his own page, the black, the splash
	// HIS OWN PAGE (13:39: "i'll do it my fucking self"): graphics/rsqas/title/RQPAGE.png in any pack loaded after this one is shown on black after the check sum. No file, no page
	const PAGE = "graphics/rsqas/title/RQPAGE.png";
	const BOOT_END = SPLASH + 120;	// tics till the splash has stood
	const BOOT_FADE = 14;	// and the tics it takes to go

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		DontDim = true;
		DontBlur = true;
		trainEp = FindEpisode("RSQ Arcade Tutorial");
		Add("GAME START", R_START, true);
		if (trainEp >= 0) Add("TRAINING ROOM", R_TRAIN, true);
		Add("MEMORY CARD", R_CARD, true);
		Add("PASSWORD", R_PASS, true);
		Add("STAFF ROLL", R_ROLL, true);
		Add("RANKING", R_RANK, true);
		Add("OPTION", R_OPTION, true);
		Add("QUIT", R_QUIT, true);		// (owner 2026-12-24 07:24: "our main menu (which has no quit button!!!!)")
		sel = (desc && desc.mSelectedItem >= 0 && desc.mSelectedItem < label.Size() && live[desc.mSelectedItem]) ? desc.mSelectedItem : 0;
		mapCount = CountMaps();
		let run = RSQAS_Run.Load();
		credits = run.valid && run.state != RSQAS_Run.FINISHED ? run.held : RSQAS_Run.STARTWITH;
		session = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session"));
		if (session) { demo = session.demo; session.demo = false; }
		boot = session && !session.booted && gamestate == GS_TITLELEVEL;		// (never over a game: it takes every press while it stands)
		if (boot) age = session.clock;
		else age = 200;		// the name types in once a session, after the boot screen
	}

	void Add(String s, int k, bool on) { label.Push(s); kind.Push(k); live.Push(on); }

	// SCREENS-X1 (code read 2026-12-24): the engine fills its episode list only when that menu is opened (doommenu.cpp 211), so from a cold start no password was
	// taken and TRAINING ROOM was missing. Opened and closed again in one tic: nothing of it is drawn
	static void MakeEpisodes()
	{
		let was = Menu.GetCurrentMenu();
		Menu.SetMenu('EpisodeMenu', -1000);     // (-1000: no class was chosen, the engine's own value)
		let m = Menu.GetCurrentMenu();
		if (m && m != was) m.Close();
	}

	// The episode's number in the game's own list, by its name on the episode menu. -1: not loaded.
	static int FindEpisode(String want)
	{
		// SCREENS-8 (code read 2026-12-24): with ten episodes or more the engine makes its list an option menu instead (doommenu.cpp 777)
		let od = OptionMenuDescriptor(MenuDescriptor.GetDescriptor('EpisodeMenu'));
		if (od) for (int i = 0; i < od.mItems.Size(); i++)
		{
			let o = OptionMenuItemSubmenu(od.mItems[i]);
			if (o && StringTable.Localize(o.mLabel) ~== want) return o.mParam;
		}
		let d = ListMenuDescriptor(MenuDescriptor.GetDescriptor('EpisodeMenu'));
		if (!d) return -1;
		for (int i = 0; i < d.mItems.Size(); i++)
		{
			let t = ListMenuItemTextItem(d.mItems[i]);
			if (!t || !(StringTable.Localize(t.mText) ~== want)) continue;
			Name a; int p;
			[a, p] = t.GetAction();
			return p;
		}
		return -1;
	}

	// AN EPISODE BEGUN AT ONCE (owner 2026-12-24 15:12: "training room and password go to choose skill level in menu, make fix"). The engine takes the episode only by way of its skill
	// menu (doommenu.cpp M_SetSpecialMenu), so that is opened and answered in the same tic, with the row it would have stood on: the last skill he chose, or the game's default.
	static void Straight(int ep)
	{
		Menu.SetMenu('Skillmenu', ep);
		int skill = 2;
		let d = ListMenuDescriptor(MenuDescriptor.GetDescriptor('SkillMenu'));
		if (d && d.mSelectedItem >= 0 && d.mSelectedItem < d.mItems.Size())
		{
			Name a; int p;
			[a, p] = d.mItems[d.mSelectedItem].GetAction();
			if (a == 'Startgame' || a == 'StartgameConfirm') skill = p;
		}
		Menu.SetMenu('Startgame', skill);
	}

	// Maps a player can be sent to: everything loaded but our own rooms, the title and the training room.
	static int CountMaps()
	{
		int n = 0;
		for (int i = 0; i < LevelInfo.GetLevelInfoCount(); i++)
		{
			let li = LevelInfo.GetLevelInfo(i);
			if (!li) continue;
			String m = li.MapName;
			if (RSQAS_Names.Counts(m)) n++;
		}
		return n;
	}

	// the demo's next page
	void ShowDemo(Name page)
	{
		if (!session) return;
		session.demo = true;
		Menu.SetMenu(page);
	}
	// a press on one of the demo's pages: back to the menu
	bool Wake() { MenuSound("rsqas/pass_move2"); Close(); return true; }

	override bool OnUIEvent(UIEvent ev)
	{
		if (ev.Type == UIEvent.Type_KeyDown || ev.Type == UIEvent.Type_LButtonDown || ev.Type == UIEvent.Type_RButtonDown)
		{
			idle = 0;
			if (demo) return Wake();
		}
		// SCREENS-1 (code read 2026-12-24): this page has no engine rows, and the list menu's own hotkey search read row 0 of the empty list: a letter key stopped the scripts
		if (ev.Type == UIEvent.Type_KeyDown) return false;
		return Super.OnUIEvent(ev);
	}

	override void Ticker()
	{
		Super.Ticker();
		if (GetClass() == 'RSQAS_MainMenu') { let tv = CVar.FindCVar("rsqas_typing"); if (tv && tv.GetInt()) tv.SetInt(0); }      // (he came back from the skill question)
		age++;
		idle++;
		// the board check takes as long as it takes: the start's clock waits for it
		if (boot && session && age >= DOTS_END && age < SUM_END)
		{
			if (!session.check) session.check = RSQAS_BoardCheck.Make();
			session.check.Work();
			age = session.check.over ? SUM_END : DOTS_END + 1;
		}
		if (boot && age == SUM_END && !TexMan.CheckForTexture(PAGE, TexMan.Type_Any).IsValid()) age = PAGE_END;
		if (boot && session) { if (age >= DOTS_END) session.song = true; }
		if (boot || gamestate != GS_TITLELEVEL) idle = 0;
		if (idle > 10) wasDemo = false;
		if (idle > DEMO_WAIT && GetClassName() == 'RSQAS_MainMenu') { idle = 0; wasDemo = true; ShowDemo('RSQAS_Ranking'); return; }
		if (boot && age >= BOOT_END + BOOT_FADE) { boot = false; age = 0; if (session) session.booted = session.song = true; if (session) session.check = null; }
		for (int i = 0; i < min(64, label.Size()); i++)
		{
			double want = (i == sel) ? SLIDE_OUT : 0;
			slide[i] += (want - slide[i]) * 0.35;
		}
		if (mDesc) mDesc.mSelectedItem = sel;
	}

	void Step(int d)
	{
		int n = label.Size();
		for (int k = 0; k < n; k++)
		{
			sel = (sel + d + n) % n;
			if (live[sel]) break;
		}
		MenuSound("rsqas/pass_move1");
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (boot)
		{
			if (mkey == MKEY_Enter && age < BOOT_END) age = BOOT_END;		// a press skips the boot screen
			return true;
		}
		if (wasDemo) return true;		// (one trigger can come as two presses: the second is not to start a game)
		idle = 0;
		if (mkey == MKEY_Up) { Step(-1); return true; }
		if (mkey == MKEY_Down) { Step(1); return true; }
		if (mkey == MKEY_Enter)
		{
			MenuSound("rsqas/pass_select");
			int k = kind[sel];
			if (k == R_START) Menu.SetMenu('PlayerclassMenu');
			else if (k == R_TRAIN) Straight(trainEp);
			else if (k == R_CARD) Menu.SetMenu('LoadGameMenu');
			else if (k == R_PASS && RSQAS_KeyRoom.Headset() && RSQAS_NameMenu.Route() >= 0)      // he points at the keys, and a hand is only there in a level (keyroom.zs)
			{
				let tv = CVar.FindCVar("rsqas_typing"); if (tv) tv.SetInt(1);
				Straight(RSQAS_NameMenu.Route());                 // the keyboard first; the skill is asked when the password and the name are in (keyroom.zs)
			}
			else if (k == R_PASS) Menu.SetMenu('RSQAS_Password');
			else if (k == R_ROLL) Menu.SetMenu('RSQAS_StaffRoll');
			else if (k == R_RANK) Menu.SetMenu('RSQAS_Ranking');
			else if (k == R_OPTION) Menu.SetMenu('OptionsMenu');
			else if (k == R_QUIT) Menu.SetMenu('QuitMenu');
			return true;
		}
		if (mkey == MKEY_Back)
		{
			// over a game, back returns to it. On the title there is nothing to go back to. (It was swallowed in both, and a player who
			// opened the menu in a game could not leave it.)
			return gamestate == GS_LEVEL ? Super.MenuEvent(mkey, fromcontroller) : true;
		}
		return Super.MenuEvent(mkey, fromcontroller);
	}

	// The headset's menu button comes as a raw Escape, which this engine's menus do not answer: the button that opened the menu
	// over a game closes it too.
	override bool OnInputEvent(InputEvent ev)
	{
		if (ev.Type == InputEvent.Type_KeyDown) { idle = 0; if (demo) return Wake(); }
		if (ev.Type == InputEvent.Type_KeyDown && ev.KeyScan == InputEvent.Key_Escape && gamestate == GS_LEVEL) return MenuEvent(MKEY_Back, true);
		return Super.OnInputEvent(ev);
	}

	// One line in the thin letters. big: the game's name alphabet. n: letters typed so far (-1 all).
	ui double Txt(String s, double x, double y, bool big, Color c, int n = -1, bool right = false)
	{
		double a = big ? 42.0 : 21.0;		// the advance: round(6k) + spacing (gen_art.py THIN)
		double w = s.Length() * a;
		if (right) x -= w - (big ? 4 : 3);
		if (n < 0 || n > s.Length()) n = s.Length();
		for (int i = 0; i < n; i++)
		{
			int ch = s.ByteAt(i);
			if (ch == 32) continue;
			let tx = TexMan.CheckForTexture(String.Format("RQT%s%03d", big ? "B" : "S", ch), TexMan.Type_Any);
			if (!tx.IsValid()) continue;
			Screen.DrawTexture(tx, false, x + i * a, y, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_Color, c);
		}
		return x + n * a;
	}

	// A solid box on the page.
	ui void Box(double x, double y, double w, double h, Color c, double alpha = 1.0)
	{
		double sx = Screen.GetWidth() / PW, sy = Screen.GetHeight() / PH;
		Screen.Dim(c, alpha, int(x * sx), int(y * sy), int(ceil(w * sx)), int(ceil(h * sy)));
	}

	// The page's shadowed letters (render 53): the same line once in the shadow colour, down and right, then on top.
	ui void Shadowed(String s, double x, double y, int typed)
	{
		Txt(s, x + 4, y + 4, true, Color(255, 96, 72, 168), typed);
		Txt(s, x, y, true, Color(255, 255, 255, 255), typed);
		// the second word in the light SILVER had
		int a = s.IndexOf(" ") + 1;
		if (a > 0 && typed > a) Txt(s.Mid(a), x + a * 42.0, y, true, Color(255, 190, 236, 255), typed - a);
	}

	// THE BOOT SCREEN (render 54): the off-white page, the coin going into the cartridge, the series' name typed in.
	// one line in the small letters, 8 dots each as on an old board; a letter is `k` wide
	static ui void Old(String s, double x, double y, double k, Color c, int n = 999)
	{
		for (int i = 0; i < s.Length() && i < n; i++)
		{
			let tx = TexMan.CheckForTexture(String.Format("RQCW%03d", s.ByteAt(i)), TexMan.Type_Any);
			if (s.ByteAt(i) != 32 && tx.IsValid()) Screen.DrawTexture(tx, false, x + i * k, y, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_DestWidthF, k, DTA_DestHeightF, k, DTA_Color, c);
		}
	}
	// everything before the splash; false once the splash is due
	static ui bool DrawStart(int t)
	{
		if (t >= SPLASH) return false;
		int w = Screen.GetWidth(), h = Screen.GetHeight();
		Screen.Dim(Color(255, 0, 0, 0), 1.0, 0, 0, w, h);
		if (t < NOISE)
		{
			let tx = TexMan.CheckForTexture(String.Format("graphics/rsqas/title/RQSCR%02d.png", (t * 5 + t / 16) & 15), TexMan.Type_Any);
			if (tx.IsValid()) Screen.DrawTexture(tx, false, 0, 0, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_DestWidthF, PW, DTA_DestHeightF, PH, DTA_FlipX, t >= 16 && t < 32);
		}
		else if (t < DOTS_END)
		{
			int side = max(4, h / 64);
			for (int i = 0; i < 3 && t >= NOISE + (i + 1) * DOTGAP - 4; i++) Screen.Dim(Color(255, 236, 236, 236), 1.0, w / 2 + (i - 1) * side * 3 - side / 2, h / 2 - side / 2, side, side);
		}
		else if (t < SUM_END)
		{
			let ss = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session"));
			if (ss && ss.check) ss.check.Draw();                                                // THE BOARD CHECK (boardcheck.zs)
		}
		else if (t < PAGE_END)
		{
			let tx = TexMan.CheckForTexture(PAGE, TexMan.Type_Any);
			if (tx.IsValid())
			{
				Vector2 sz = TexMan.GetScaledSize(tx);
				double k = min(w * 0.8 / max(sz.x, 1), h * 0.8 / max(sz.y, 1)), a = clamp((t - SUM_END) / 8.0, 0, 1) * clamp((PAGE_END - t) / 8.0, 0, 1);
				Screen.DrawTexture(tx, false, (w - sz.x * k) / 2, (h - sz.y * k) / 2, DTA_DestWidthF, sz.x * k, DTA_DestHeightF, sz.y * k, DTA_TopLeft, true, DTA_Alpha, a);
			}
		}
		return true;
	}

	ui void DrawBoot()
	{
		if (DrawStart(age)) return;
		int age = self.age - SPLASH;
		double a = clamp(1.0 - double(self.age - BOOT_END) / BOOT_FADE, 0, 1);
		Box(0, 0, PW, PH, Color(255, 0, 0, 0));
		Box(0, 0, PW, PH, Color(255, 236, 234, 228), a);
		if (age < 10 || a < 1) return;
		let tx = TexMan.CheckForTexture("RQABOOT", TexMan.Type_Any);
		double ma = clamp((age - 10) / 16.0, 0, 1);
		if (tx.IsValid())
			Screen.DrawTexture(tx, false, 290, 290 + (1 - ma) * 10, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true,
				DTA_DestWidthF, 220.0, DTA_DestHeightF, 153.0, DTA_Alpha, ma);
		String s = "RS DOOM SERIES";
		Txt(s, 400 - s.Length() * 21.0 * 0.5, 500, false, Color(255, 58, 58, 66), clamp((age - 30) / 3, 0, s.Length()));
		if (age > 68) Txt("20XX", 400 - 42, 552, false, Color(255, 58, 58, 66));
	}

	// the sky and the marine
	ui void Scene()
	{
		// On the title only: over a game this menu shows the game. The sky goes dark before its edge at the marine's hips, then the
		// marine: the owner's picture, breathing.
		if (gamestate == GS_TITLELEVEL)
		{
			int y0 = int(230 * Screen.GetHeight() / PH), y1 = int(455 * Screen.GetHeight() / PH), ys = max(2, (y1 - y0) / 64);
			for (int y = y0; y < y1; y += ys)
				Screen.Dim(Color(255, 0, 0, 0), double(y + ys - y0) / (y1 - y0), 0, y, Screen.GetWidth(), min(ys, y1 - y));
			Screen.Dim(Color(255, 0, 0, 0), 1.0, 0, y1, Screen.GetWidth(), Screen.GetHeight() - y1);
			let him = TexMan.CheckForTexture(String.Format("graphics/rsqas/title/RQTM%02d.png", (age / HIM_TICS) % HIM_N), TexMan.Type_Any);
			if (him.IsValid()) Screen.DrawTexture(him, false, HIM_X, HIM_Y, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_DestWidthF, 590 * HIM_K, DTA_DestHeightF, 720 * HIM_K);
		}
	}

	override void Drawer()
	{
		if (boot) { DrawBoot(); return; }
		Scene();

		// the scene falls to black on the right
		int x0 = int(470 * Screen.GetWidth() / PW), x1 = int(600 * Screen.GetWidth() / PW), step = max(2, (x1 - x0) / 48);
		for (int x = x0; x < x1; x += step)
			Screen.Dim(Color(255, 0, 0, 0), double(x + step - x0) / (x1 - x0), x, 0, min(step, x1 - x), Screen.GetHeight());
		Screen.Dim(Color(255, 0, 0, 0), 1.0, x1, 0, Screen.GetWidth() - x1, Screen.GetHeight());

		// the name types in, then the line is drawn under it from the left
		String name = "DOOM ARCADE";
		Shadowed(name, 36, 522, min(name.Length(), age / 2));
		double ln = clamp((age - 34) / 14.0, 0, 1);
		Box(0, 596, PW * ln, 3, Color(255, 255, 255, 255));
		if (ln < 1) return;

		Txt("VER 2.83", 36, 612, false, Color(255, 255, 96, 72));

		for (int i = 0; i < label.Size(); i++)
		{
			double y = ROW_Y + i * ROW_H;
			double x = ROW_X + slide[i];
			if (i == sel)
			{
				Box(ROW_X - 10, y, 8, 24, Color(255, 255, 80, 64));
				double e = Txt(label[i], x, y, false, Color(255, 255, 255, 255));
				Box(e + 2, y, 17, 23, Color(255, 255, 255, 255));
			}
			else Txt(label[i], x, y, false, live[i] ? Color(255, 150, 150, 160) : Color(255, 70, 70, 78));
		}

		Txt(String.Format("TOTAL MAPS: %04d", mapCount), 36, 860, false, Color(255, 255, 255, 255));
		Txt(String.Format("CREDITS %02d", credits), PW - 36, 860, false, Color(255, 255, 208, 64), -1, true);
	}
}

// THE EPISODES AND THE SKILLS, in the title's own look (owner 2026-12-24 07:24: "we need to style our episode and skill menus like our main menu"). The engine fills both lists itself
// (doommenu.cpp M_StartupEpisodeMenu, M_StartupSkillMenu), whatever packs are loaded; here they are only drawn, and a press is given to the engine's own row. MENUDEF's
// ForceList keeps a long list a list. The words over them are the game's own.
class RSQAS_ListPage : RSQAS_MainMenu
{
	const TOPY = 214.0; const RIGHT = 772.0; const MOST = 20;
	Array<int> item;			// each row's place in the engine's list
	double size, wide;			// the letters' size; the widest row
	int first;					// the row at the top, when there are more than fit

	// a picture's words: a pack may give only the picture
	static String Said(ListMenuItem it)
	{
		let t = ListMenuItemTextItem(it);
		if (t) return StringTable.Localize(t.mText);
		let p = ListMenuItemPatchItem(it);
		if (!p) return "";
		String n = TexMan.GetName(p.mTexture); n = n.MakeUpper();
		if (n == "M_JKILL") return StringTable.Localize("$SKILL_BABY");
		if (n == "M_ROUGH") return StringTable.Localize("$SKILL_EASY");
		if (n == "M_HURT") return StringTable.Localize("$SKILL_NORMAL");
		if (n == "M_ULTRA") return StringTable.Localize("$SKILL_HARD");
		if (n == "M_NMARE") return StringTable.Localize("$SKILL_NIGHTMARE");
		for (int i = 1; i < 5; i++) if (n == String.Format("M_EPI%d", i)) return StringTable.Localize(String.Format("$TXT_D1E%d", i));
		return n;
	}
	// (owner 2026-12-24 07:39: "which episode can go"; 2026-12-29, of three pages in a row, map pack, episode, skill: "What is your plan with no title on the middle menu?")
	virtual String Head() { return "CHOOSE EPISODE:"; }
	virtual bool Marine() { return true; }		// the title's scene stands on the left
	virtual ui void Beside(double edge) {}		// what stands there else
	// a row's words as they are shown; "" and the row is not shown at all
	virtual String Shown(String s) { return s; }

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		int was = desc ? desc.mSelectedItem : 0;
		Super.Init(parent, desc);
		boot = false; age = 0; sel = 0; first = 0;
		label.Clear(); kind.Clear(); live.Clear(); item.Clear();
		int most = 10;
		for (int i = 0; desc && i < desc.mItems.Size() && item.Size() < 64; i++)
		{
			if (!desc.mItems[i].Selectable()) continue;
			String s = Shown(Said(desc.mItems[i])); s = s.MakeUpper();
			if (s == "") continue;
			if (i == was) sel = item.Size();
			Add(s, 0, true); item.Push(i); slide[item.Size() - 1] = 0;
			most = max(most, s.Length());
		}
		size = clamp(500.0 / (most * 21.0), 0.60, 1.0);
		wide = most * 21.0 * size;
	}
	override void Ticker()
	{
		Super.Ticker();
		if (mDesc && sel < item.Size()) mDesc.mSelectedItem = item[sel];
		if (sel < first) first = sel;
		if (sel >= first + MOST) first = sel - MOST + 1;
	}
	override bool MouseEvent(int type, int x, int y) { return true; }		// (its rows are not where the engine thinks they are)
	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		idle = 0;
		if (label.Size() == 0) { Close(); return true; }
		if (mkey == MKEY_Up || mkey == MKEY_Down) { Step(mkey == MKEY_Up ? -1 : 1); return true; }
		if (mkey == MKEY_Enter)
		{
			MenuSound("rsqas/pass_select");
			mDesc.mSelectedItem = item[sel];
			// the first time on a route: his three letters first (pass.zs)
			if (label[sel] ~== "ARCADE ROUTE" && RSQAS_Pass.Signed() == "") { Menu.SetMenu('RSQAS_Name'); return true; }
			mDesc.mItems[item[sel]].Activate();
			return true;
		}
		if (mkey == MKEY_Back) { MenuSound("rsqas/pass_move2"); Close(); return true; }
		return true;
	}
	// the thin letters at any size
	ui double Thin(String s, double x, double y, bool big, double k, Color c, int n = 999)
	{
		double a = (big ? 42.0 : 21.0) * k;
		for (int i = 0; i < s.Length() && i < n; i++)
		{
			int ch = s.ByteAt(i);
			let tx = TexMan.CheckForTexture(String.Format("RQT%s%03d", big ? "B" : "S", ch), TexMan.Type_Any);
			if (ch == 32 || !tx.IsValid()) continue;
			Vector2 z = TexMan.GetScaledSize(tx);
			Screen.DrawTexture(tx, false, x + i * a, y, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_DestWidthF, z.x * k, DTA_DestHeightF, z.y * k, DTA_Color, c);
		}
		return x + min(n, s.Length()) * a;
	}
	override void Drawer()
	{
		double left = min(RIGHT - 380, RIGHT - 24 - wide);
		int w = Screen.GetWidth(), h = Screen.GetHeight();
		if (!Marine())
		{
			Screen.Dim(Color(255, 0, 0, 0), 1.0, 0, 0, w, h);
			Beside(left);
		}
		else
		{
		Scene();
		// the scene falls to black on the right, as far over as the rows need
		int x0 = int((left - 150) * w / PW), x1 = int((left - 26) * w / PW), step = max(2, (x1 - x0) / 48);
		for (int x = x0; x < x1; x += step) Screen.Dim(Color(255, 0, 0, 0), double(x + step - x0) / (x1 - x0), x, 0, min(step, x1 - x), h);
		Screen.Dim(Color(255, 0, 0, 0), 1.0, x1, 0, w - x1, h);
		}

		String s = Head(); s = s.MakeUpper();
		int n = label.Size();
		double each = min(44.0, 640.0 / max(1, min(n, MOST))), tall = 27 * size, top = TOPY;
		if (s == "") top = 450 - each * min(n, MOST) * 0.5;		// no line over them: the rows stand in the middle
		else
		{
		// over the rows and no wider than they are: it ran across the marine's face
		double k = min(0.565, (RIGHT - left) / (s.Length() * 42.0));		// (one size on all three pages)
		Thin(s, left + 3, 172 - 57 * k + 3, true, k, Color(255, 96, 72, 168), age);
		Thin(s, left, 172 - 57 * k, true, k, Color(255, 255, 255, 255), age);
		double ln = clamp((age - 8) / 12.0, 0, 1);
		Box(left - 10, 184, (PW - left + 10) * ln, 3, Color(255, 255, 255, 255));
		if (ln < 1) return;
		}
		for (int i = first; i < n && i < first + MOST; i++)
		{
			double y = top + (i - first) * each, x = left + slide[i];
			if (i == sel)
			{
				Box(left - 10, y, 8, tall, Color(255, 255, 80, 64));
				double e = Thin(label[i], x, y, false, size, Color(255, 255, 255, 255));
				Box(e + 2, y, 17 * size, tall, Color(255, 255, 255, 255));
			}
			else Thin(label[i], x, y, false, size, Color(255, 150, 150, 160));
		}
	}
}
// WHICH MAP PACK (owner 2026-12-29: "we may need a new menu screen a la CHOOSE SKILL and EPISODE SELECTION or whatever, a WAD / PK SELECTION based on what has map data in it";
// of the mock-up: "just remove the doom marine in the wad selection, nmake it black, and put the map where the doom marine would have been"). RS_Engine opens it before the
// episodes when more than one pack is loaded, and fills it (MENUDEF MapPackMenu); an engine that knows no such page never does. What it tells of a pack is asked by name
// (MapPackService), so this file needs nothing of that engine's.
class RSQAS_PackPage : RSQAS_ListPage
{
	const PACK = 100000;				// a row's number: this and the pack's
	Service asked;
	int shownFor, waited;				// the pack whose map is drawn; how long the cursor stands on another
	RSQAS_MapData plan;
	double px0, py0, px1, py1;			// the plan's edges, in the map's units
	String firstMap; int maps;

	override String Head() { return "CHOOSE MAP PACK:"; }
	override bool Marine() { return false; }

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		shownFor = -1;
		let it = ServiceIterator.Find("MapPackService");
		asked = it ? it.Next() : null;
		// the route goes through all of them: it stands on top
		int at = label.Find("ARCADE ROUTE");
		if (at > 0 && at < label.Size())
		{
			String s = label[at]; int i = item[at];
			label.Delete(at); item.Delete(at);
			label.Insert(0, s); item.Insert(0, i);
			if (sel == at) sel = 0; else if (sel < at) sel++;
		}
		Show();
	}

	int PackOf(int row)
	{
		if (row < 0 || row >= item.Size()) return -1;
		Name a; int p;
		[a, p] = mDesc.mItems[item[row]].GetAction();
		return p >= PACK ? p - PACK : -1;
	}

	void Show()
	{
		int pack = PackOf(sel);
		if (pack == shownFor) { waited = 0; return; }
		shownFor = pack; waited = 0; plan = null; firstMap = ""; maps = 0;
		if (pack < 0 || !asked) return;
		maps = asked.GetIntUI("maps", "", pack);
		String m = asked.GetStringUI("first", "", pack);
		if (m == "") return;
		let li = LevelInfo.FindLevelInfo(m);
		firstMap = li ? li.LookupLevelName() : m;
		firstMap = firstMap.MakeUpper();
		if (label[sel] ~== "ARCADE ROUTE") { firstMap = ""; return; }		// (its first map is our room)
		// a big map in text form takes seconds to read: it has its name and no plan
		int l = max(Wads.CheckNumForName(m, Wads.ns_global), Wads.CheckNumForFullName(String.Format("maps/%s.wad", m)));
		if (l < 0 || Wads.GetLumpLength(l) > 3000000 || (Wads.GetLumpName(l + 1) ~== "TEXTMAP" && Wads.GetLumpLength(l + 1) > 600000)) return;
		plan = RSQAS_MapData.Read(m, 2);
		if (!plan || plan.la.Size() == 0 || plan.vx.Size() == 0) { plan = null; return; }
		px0 = py0 = 1e9; px1 = py1 = -1e9;
		for (int i = 0; i < plan.la.Size(); i++) for (int e = 0; e < 2; e++)
		{
			int v = e ? plan.lb[i] : plan.la[i];
			if (v < 0 || v >= plan.vx.Size() || v >= plan.vy.Size()) continue;
			px0 = min(px0, plan.vx[v]); px1 = max(px1, plan.vx[v]);
			py0 = min(py0, plan.vy[v]); py1 = max(py1, plan.vy[v]);
		}
		if (px1 <= px0 || py1 <= py0) plan = null;
	}

	override void Ticker()
	{
		Super.Ticker();
		if (PackOf(sel) != shownFor && ++waited >= 5) Show();		// (not for every row he runs past)
	}

	override void Beside(double edge)
	{
		if (PackOf(sel) != shownFor) return;
		double bx = 36, across = edge - 44 - bx, tall = 400, y = TOPY;
		if (plan)
		{
			double k = min(across / (px1 - px0), tall / (py1 - py0)), ox = bx + (across - (px1 - px0) * k) / 2;
			double sx = Screen.GetWidth() / PW, sy = Screen.GetHeight() / PH, th = max(1.0, sx * 1.6);
			int n = plan.la.Size();
			for (int two = 1; two >= 0; two--) for (int i = 0; i < n; i++)		// the steps first, the walls over them
			{
				bool open = plan.lback[i] >= 0 && plan.lback[i] != 65535;
				if (open != (two == 1)) continue;
				int a = plan.la[i], b = plan.lb[i];
				if (min(a, b) < 0 || max(a, b) >= min(plan.vx.Size(), plan.vy.Size())) continue;
				Screen.DrawThickLine(int((ox + (plan.vx[a] - px0) * k) * sx), int((TOPY + (py1 - plan.vy[a]) * k) * sy), int((ox + (plan.vx[b] - px0) * k) * sx), int((TOPY + (py1 - plan.vy[b]) * k) * sy),
					open ? th * 0.6 : th, open ? Color(255, 96, 72, 168) : Color(255, 255, 255, 255));
			}
			y += (py1 - py0) * k + 34;
		}
		if (firstMap != "")
		{
			Thin("FIRST MAP", bx, y, false, 0.8, Color(255, 150, 150, 160));
			Thin(firstMap, bx, y + 30, false, min(1.0, (across + 20) / (max(1, firstMap.Length()) * 21.0)), Color(255, 255, 255, 255));
			y += 76;
		}
		else if (label.Size() && label[sel] ~== "ARCADE ROUTE")
		{
			Thin("THROUGH ALL OF THEM", bx, y, false, 0.72, Color(255, 150, 150, 160));
			return;
		}
		if (maps > 0) Thin(String.Format(maps == 1 ? "%d MAP" : "%d MAPS", maps), bx, y, false, 0.8, Color(255, 255, 208, 64));
	}
}
class RSQAS_SkillPage : RSQAS_ListPage
{
	override String Head() { return StringTable.Localize("$MNU_CHOOSESKILL"); }
	// BRUTAL DIFFICULTIES (owner 2026-12-24 07:39: "remove (easier) modes, keep Hard Relaism mode but rename to DEATH WISH"): its pack is not touched, its rows are only not
	// shown, or shown by his name. The skill itself is the pack's, with all it does.
	override String Shown(String s)
	{
		if (s.Left(8) ~== "(easier)") return "";
		if (s ~== "Hard Realism Mode") return "DEATH WISH";
		return s.MakeLower().IndexOf("realism mode") >= 0 ? "" : s;
	}
}

// What must outlive a map change but not the session: whether the boot screen has run. And the word from the menu to the page it opens: this is the demo.
class RSQAS_Session : StaticEventHandler
{
	ui bool booted, demo, song;		// (song: the start has come to the splash, the title's song may play)
	ui RSQAS_BoardCheck check;			// the start's board check, while it runs
	ui int clock;						// tics since the title first stood
}

// THE RANKING, from the title: the best five finished routes (run.zs Ranking; a route goes onto it at its tally,
// tally.zs). The columns are Radiant Silvergun's own table's: RANK NAME SCORE ROUTE. ROUTE is the goal the route
// ended at and its seed. Any press goes back.
class RSQAS_RankMenu : RSQAS_MainMenu
{
	Array<String> rkName;
	Array<int> rkScore, rkSeed, rkGoal, rkCol;

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		boot = false;
		RSQAS_Run.Ranking(rkName, rkScore, rkSeed, rkGoal, rkCol);
	}

	override void Ticker()
	{
		Super.Ticker();
		if (demo && age > 200 + DEMO_RANK) { Close(); ShowDemo('RSQAS_StaffRoll'); }
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (demo) return Wake();
		if (mkey == MKEY_Enter || mkey == MKEY_Back) { MenuSound("rsqas/pass_move2"); Close(); return true; }
		return true;
	}

	override void Drawer()
	{
		Box(0, 0, PW, PH, Color(255, 0, 0, 0));
		Txt("RANKING", 36, 120, true, Color(255, 255, 255, 255));
		Box(0, 194, PW, 3, Color(255, 255, 255, 255));
		Txt("RANK  NAME     SCORE  ROUTE", 36, 230, false, Color(255, 255, 176, 64));
		if (rkName.Size() == 0) Txt("NO RECORD", 36, 290, false, Color(255, 150, 150, 160));
		for (int i = 0; i < rkName.Size(); i++)
			Txt(String.Format("%d     %s  %8d  %s", i + 1, rkName[i], rkScore[i], RSQAS_Run.Reached(rkGoal[i], rkCol[i])), 36, 290 + i * 44, false, Color(255, 255, 255, 255));
		// whoever's password he plays, when that line did not make the table (pass.zs)
		let v = RSQAS_Rival.Get();
		if (v.on && !v.Listed()) Txt(String.Format("      %s  %8d  %s", v.who, v.score, RSQAS_Run.Reached(v.beat, v.color1)), 36, 312 + rkName.Size() * 44, false, Color(255, 255, 176, 64));
		Txt("PRESS ANY BUTTON", PW - 36, 860, false, Color(255, 150, 150, 160), -1, true);
	}
}
