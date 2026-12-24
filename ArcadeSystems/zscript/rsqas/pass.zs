// RSQ_ArcadeSystems -- THE PASSWORD (owner 2026-12-22 22:53: "or the password screen, i like that idea it sounds badass"; 2026-12-24 09:59: "the password is the seed plus a
// small bit of seperate data issued out whenever we generate a password in the break room. we need something next to the memory card [...] that we can smack to generate our
// password. we send it to our friends, we enter it in main menu, it asks for our name and it loads us in the break room with their score and name on the scoreboard";
// 10:14, on where the friend starts: "in break room, with the correct seed, as normla").
//
// HOW IT WORKS BETWEEN PLAYERS. Nothing is sent. A route is drawn from its seed by this mod's own dice, so two players with the same maps loaded and the same seed
// have the same maps. The password is that seed, and whose it is: his three letters, his score, how many maps he had beaten and the highest color. Whoever types it
// begins THE SAME ROUTE FROM ITS START, with nothing given; the other's line is the one to beat (RSQAS_Rival, below).
// It also holds a mark of which maps are loaded (their names, in order): with other maps it is not taken. The last two letters are a check, so a letter typed wrong is not
// taken either. (It stops a slip, not a cheat: this file is open to read.)
//
// 80 bits, five to a letter, from 32 that cannot be misread (no I, O, 0, 1): name 16, score / 10 20, seed 20, maps' mark 10, maps beaten 8, color 4, 2 not used.
class RSQAS_Pass
{
	const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
	const LETTERS = 18; const HELD = 16; const ROWOF = 6;       // written in three rows of six
	bool good, sameMaps;
	int seed, score, beat, color1;
	String who;

	static clearscope int MapMark()
	{
		Array<String> all;
		RSQAS_Handler.MapList(all);
		int n = 5381;
		for (int i = 0; i < all.Size(); i++)
			for (int k = 0; k < int(all[i].Length()) + 1; k++)
				n = ((n * 33) ^ (k < int(all[i].Length()) ? all[i].ByteAt(k) : 47)) & 0xFFFFFF;
		return (n ^ (n >> 11)) & 1023;
	}
	// THE THREE LETTERS HE SIGNS WITH (rsqas_name, which GAME OVER and the title's page write); "" none yet
	static clearscope String Signed()
	{
		let cv = CVar.FindCVar("rsqas_name");
		String n = cv ? cv.GetString() : ""; n = n.MakeUpper();
		if (n.Length() != 3) return "";
		for (int i = 0; i < 3; i++) if (Digit(n.ByteAt(i)) < 0) return "";
		return n;
	}
	static clearscope int Digit(int ch) { return ch >= 65 && ch <= 90 ? ch - 65 : ch >= 48 && ch <= 57 ? 26 + ch - 48 : -1; }
	static clearscope int Letter(int d) { return d < 26 ? 65 + d : 48 + d - 26; }

	// n bits of a number, into the row of fives, the highest first; and out of it
	static clearscope void Put(out Array<int> v, out int at, int x, int n) { for (int b = n - 1; b >= 0; b--, at++) if ((x >> b) & 1) v[at / 5] |= 16 >> (at % 5); }
	static clearscope int Take(out Array<int> v, out int at, int n) { int x = 0; for (int b = 0; b < n; b++, at++) x = x * 2 + ((v[at / 5] >> (4 - at % 5)) & 1); return x; }
	static clearscope int Check(out Array<int> v) { int c = 77; for (int i = 0; i < HELD; i++) c = (c * 37 + v[i] * (i * 6 + 5) + i) & 0xFFFF; return (c ^ (c >> 7)) & 1023; }

	static clearscope String Make(String who, int score, int seed, int beat, int color1)
	{
		if (seed <= 0) return "";
		Array<int> v; for (int i = 0; i < HELD; i++) v.Push(0);
		int at = 0, w = 0;
		for (int i = 0; i < 3; i++) w = w * 36 + max(0, i < int(who.Length()) ? Digit(who.ByteAt(i)) : 0);
		Put(v, at, w, 16); Put(v, at, clamp(score / 10, 0, 0xFFFFF), 20); Put(v, at, seed & 0xFFFFF, 20);
		Put(v, at, MapMark(), 10); Put(v, at, clamp(beat, 0, 255), 8); Put(v, at, clamp(color1, 0, 13), 4);
		int c = Check(v);
		String o = "", abc = ALPHABET;
		for (int i = 0; i < HELD; i++) o = o .. abc.Mid(v[i] ^ ((c + i * 11) & 31), 1);        // (so that two runs near each other do not look alike)
		return o .. abc.Mid(c >> 5, 1) .. abc.Mid(c & 31, 1);
	}
	static clearscope RSQAS_Pass Open(String s)
	{
		let p = new("RSQAS_Pass");
		s = s.MakeUpper();
		if (s.Length() != LETTERS) return p;
		String abc = ALPHABET;
		Array<int> v;
		for (int i = 0; i < LETTERS; i++) { int q = abc.IndexOf(s.Mid(i, 1)); if (q < 0) return p; v.Push(q); }
		int c = (v[16] << 5) | v[17], at = 0;
		for (int i = 0; i < HELD; i++) v[i] ^= (c + i * 11) & 31;
		if (Check(v) != c) return p;
		int w = Take(v, at, 16);
		p.score = Take(v, at, 20) * 10; p.seed = Take(v, at, 20);
		int mark = Take(v, at, 10);
		p.beat = Take(v, at, 8); p.color1 = Take(v, at, 4);
		p.who = String.Format("%c%c%c", Letter(w / 1296 % 36), Letter(w / 36 % 36), Letter(w % 36));
		p.good = p.seed > 0;
		p.sameMaps = MapMark() == mark;
		return p;
	}
}

// THE ONE TO BEAT: whose password this route came from. Kept in the config beside the ranking, "NAME,score,seed,maps,color", and shown while the route on the card is that seed's:
// under the password in the break room, and on the ranking, below the table when it did not make the table.
class RSQAS_Rival
{
	bool on; String who; int score, seed, beat, color1;
	static clearscope RSQAS_Rival Get()
	{
		let r = new("RSQAS_Rival");
		let cv = CVar.FindCVar("rsqas_rival");
		Array<String> f;
		if (cv) cv.GetString().Split(f, ",");
		if (f.Size() != 5) return r;
		r.who = f[0]; r.score = f[1].ToInt(10); r.seed = f[2].ToInt(10); r.beat = f[3].ToInt(10); r.color1 = clamp(f[4].ToInt(10), 0, 13);
		r.on = r.who.Length() == 3 && r.seed > 0;
		return r;
	}
	// a password was taken: its line goes on the ranking, once. One made before anything was beaten is only a route: there is nothing to beat in it
	static play void Set(RSQAS_Pass p)
	{
		let cv = CVar.FindCVar("rsqas_rival");
		if (!cv) return;
		cv.SetString("");
		if (p.beat <= 0 && p.score <= 0) return;
		cv.SetString(String.Format("%s,%d,%d,%d,%d", p.who, p.score, p.seed, p.beat, p.color1));
		if (!Get().Listed()) RSQAS_Run.Rank(p.who, p.score, p.seed, p.beat, p.color1);
		CVar.SaveConfig();
	}
	clearscope bool Listed()
	{
		Array<String> n; Array<int> sc, sd, g, k;
		RSQAS_Run.Ranking(n, sc, sd, g, k);
		for (int i = 0; i < n.Size(); i++) if (n[i] == who && sc[i] == score && sd[i] == seed && g[i] == beat) return true;
		return false;
	}
}

// ---- IN THE BREAK ROOM, beside the memory card: a board like the card's own slots (the same picture). SMACK IT: the letters race and lock, one after the other. Under the
// line, whoever's password this route came from. The one shown is kept (rsqas_mypass), so the title's PASSWORD page has it too, to be read off a flat screen.
class RSQAS_PassToy : RSQAS_Toy
{
	const BX = 108.0; const BY = -84.0; const FOOT = 18.0; const TURNED = 160.0;
	const WIDE = 38.0; const TALL = 38.0; const SC = 0.245;            // (the picture's own line lies at 16.9)
	const FAST = 1.25; const LOCK = 3; const KEYZ = 6.4;      // the button's upper edge
	RSQAS_Page bd;
	Array<Actor> cell, under;
	Array<Actor> key; String code; int t0; int cool[2]; bool said; bool onKey[2];
	override void Lay()
	{
		bd = new("RSQAS_Page");
		bd.mid = (BX, BY, FOOT); bd.facing = TURNED; bd.near = (cos(TURNED), sin(TURNED)); bd.right = (-sin(TURNED), cos(TURNED)); bd.size = 1; bd.eye = 0; bd.stretch = level.pixelstretch;
		let g = bd.Flat("graphics/rsqas/slots/RQSLPAN.png", -WIDE * 0.5, TALL, 0, WIDE, TALL); if (g) all.Push(g);
		bd.Text("PASSWORD", "A", 0.2, -8 * 16 * 0.2 * 0.5, TALL - 1.6, 1.0, all);
		cell.Clear(); under.Clear(); key.Clear(); code = ""; t0 = -999; said = true;
		String q = "??????";
		for (int r = 0; r < 3; r++) bd.Text(q, "W", SC, -3 * 16 * SC, TALL - 6.3 - r * 4.9, 1.0, cell);
		seedOf = -1;
	}
	int seedOf;                 // the route the line under it was written for. (As the room is laid the route is not drawn yet)
	void Line1(int seed)
	{
		seedOf = seed;
		for (int i = 0; i < under.Size(); i++) if (under[i]) under[i].Destroy();
		under.Clear();
		let v = RSQAS_Rival.Get();
		if (!v.on || seed != v.seed) return;
		bd.Text(v.who, "Y", 0.25, -WIDE * 0.5 + 2.4, 15.8, 1.0, under);
		String s = RSQAS_SlotBoard.Commas(v.score);
		bd.Text(s, "Y", 0.17, WIDE * 0.5 - 2.4 - s.Length() * 16 * 0.17, 14.9, 1.0, under);
		bd.Text(RSQAS_Run.Reached(v.beat, v.color1), "W", 0.2, -WIDE * 0.5 + 2.4, 10.6, 1.0, under);
	}
	override void Wipe()
	{
		for (int i = 0; i < cell.Size(); i++) if (cell[i]) cell[i].Destroy();
		for (int i = 0; i < under.Size(); i++) if (under[i]) under[i].Destroy();
		for (int i = 0; i < key.Size(); i++) if (key[i]) key[i].Destroy();
		cell.Clear(); under.Clear(); key.Clear();
		Super.Wipe();
	}
	void Smack(double loud)
	{
		let run = room && room.roomH ? room.roomH.run : null;
		if (!run || !run.valid || run.state == RSQAS_Run.FINISHED || run.state == RSQAS_Run.NEXT || !cell.Size()) return;
		int score = RSQAS_Handler.ScoreNow();
		if (score < 0) score = run.tScore;
		code = RSQAS_Pass.Make(RSQAS_Tally.Initials(players[consoleplayer]), score, run.seed, run.Beaten(), run.top);
		let cv = CVar.FindCVar("rsqas_mypass");
		if (cv) { cv.SetString(code); CVar.SaveConfig(); }
		t0 = level.maptime; said = false;
		cell[0].A_StartSound("rsqas/cardslap", CHAN_AUTO, 0, loud);
		Console.Printf("RSQAS password: %s", code);
	}
	void Show(int i, String s) { if (cell[i]) cell[i].picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQCW%03d.png", s.ByteAt(0)), TexMan.Type_Any); }
	override void Step(RSQAS_ToyHands h)
	{
		let run = room && room.roomH ? room.roomH.run : null;
		if (run && run.valid && !room.roomH.building && run.seed != seedOf) Line1(run.seed);
		for (int i = 0; i < 2; i++)
		{
			if (cool[i] > 0) { cool[i]--; continue; }
			if (!h.good[i]) continue;
			if (!h.vr)
			{
				if (!h.press[i]) continue;
				Vector3 e = (h.mo.pos.xy, h.mo.player.viewz);
				double toward = -(h.way[i].xy dot bd.near), far = toward < 0.2 ? -1 : ((e.xy - bd.mid.xy) dot bd.near) / toward;
				if (far < 0 || far > 80 || !Over(e + h.way[i] * far)) continue;
				Vector3 p = e + h.way[i] * far;
				cool[i] = 20; if (OnKey1(p)) Open1(); else Smack(0.8); continue;
			}
			// the palm or the fingers, at its face and going into it
			Vector3 a = h.palm[i], b = a + h.way[i] * 5.5;
			double into = -(h.going[i].xy dot bd.near), d = min((a.xy - bd.mid.xy) dot bd.near, (b.xy - bd.mid.xy) dot bd.near);
			// THE BUTTON under it, when there is a password: a finger or the palm that comes onto it
			bool there = key.Size() && d < 2.5 && d > -8 && (OnKey1(b) || OnKey1(a));
			if (there && !onKey[i] && level.maptime > t0 + 70) { onKey[i] = true; cool[i] = 20; Open1(); continue; }
			onKey[i] = there;
			if (there || OnKey1(b)) continue;
			if (h.going[i].Length() < FAST || into < 0.6 || d > 3 + into || d < -10 || !(Over(a) || Over(b))) continue;
			cool[i] = 20; Smack(clamp(0.55 + h.going[i].Length() * 0.12, 0.6, 1.0));
		}
		if (code == "" || said || cell.Size() != RSQAS_Pass.LETTERS) return;
		int t = level.maptime - t0, locked = (t - 8) / LOCK;
		String abc = RSQAS_Pass.ALPHABET;
		for (int i = 0; i < RSQAS_Pass.LETTERS; i++) if (i <= locked) Show(i, code.Mid(i, 1)); else if (t % 2 == 0) Show(i, abc.Mid(Random[rsqasfx](0, 31), 1));
		if (locked >= RSQAS_Pass.LETTERS - 1) {
			said = true;
			if (!key.Size())
			{
				let g = bd.Flat("graphics/rsqas/slots/RQSLMARK.png", -WIDE * 0.5 + 3, KEYZ, 0.9, WIDE - 6, KEYZ - 1.2); if (g) key.Push(g);
				bd.Text("SCREENSHOT", "A", 0.17, -10 * 16 * 0.17 * 0.5, KEYZ - 0.95, 1.4, key);
			}
			if (cell[0]) cell[0].A_StartSound("rsqas/cardsaved", CHAN_AUTO); }
		else if (t >= 8 && (t - 8) % LOCK == 0 && cell[0]) cell[0].A_StartSound("rsqas/boardtouch", CHAN_AUTO, 0, 0.5);
	}
	bool OnKey1(Vector3 p) { return key.Size() && Over(p) && p.z < FOOT + KEYZ + 0.4; }
	void Open1() { if (cell.Size() && cell[0]) cell[0].A_StartSound("rsqas/boardgo", CHAN_AUTO); EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_passpage"); }
	bool Over(Vector3 p) { return abs((p.xy - bd.mid.xy) dot bd.right) < WIDE * 0.5 + 1 && p.z > FOOT - 2 && p.z < FOOT + TALL + 2; }
}

// THE SCREEN, from the title's PASSWORD row. On the left his own last one, when he has one, under it the one he writes. Up and down change a letter, left and right go along, A takes
// it and, at the last, tries the whole; a keyboard types it straight in. Not taken: it goes red. Taken: his three letters, then the game's own skill question.
class RSQAS_PassMenu : RSQAS_MainMenu
{
	String mine;
	int letter[18], at, no, other;          // at -1: on SCREENSHOT; other: tics left to say that the maps are not the same

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		boot = false;
		let cv = CVar.FindCVar("rsqas_mypass");
		mine = cv ? cv.GetString() : "";
		if (mine.Length() != RSQAS_Pass.LETTERS) mine = "";
	}
	override void Ticker()
	{
		Super.Ticker();
		if (no > 0) no--;
		if (other > 0) other--;
		// ROUTE-7, SCREENS-3 (code read 2026-12-24): only the page in front is ticked. This one in front again means the next page was left: the password
		// is not on its way to the room any more (it stayed armed, and replaced the next route that came into the room)
		let cv = CVar.FindCVar("rsqas_pass");
		if (cv && cv.GetString() != "") cv.SetString("");
	}
	override bool OnUIEvent(UIEvent ev)
	{
		if (ev.Type == UIEvent.Type_Char)
		{
			String c = String.Format("%c", ev.KeyChar), abc = RSQAS_Pass.ALPHABET;
			c = c.MakeUpper();
			int k = ev.KeyChar > 32 && ev.KeyChar < 127 ? abc.IndexOf(c) : -1;
			if (k >= 0) { at = max(0, at); letter[at] = k; at = min(RSQAS_Pass.LETTERS - 1, at + 1); MenuSound("menu/cursor"); }
			return true;
		}
		return Super.OnUIEvent(ev);
	}
	String Written() { String s = "", abc = RSQAS_Pass.ALPHABET; for (int i = 0; i < RSQAS_Pass.LETTERS; i++) s = s .. abc.Mid(letter[i], 1); return s; }

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (mkey == MKEY_Back) { MenuSound("menu/clear"); Close(); return true; }
		if (at < 0 && (mkey == MKEY_Up || mkey == MKEY_Down || mkey == MKEY_Right)) { at = 0; MenuSound("menu/cursor"); }
		else if (at < 0 && mkey == MKEY_Enter) { MenuSound("menu/choose"); Menu.SetMenu('RSQAS_PassShot'); }
		else if (mkey == MKEY_Up || mkey == MKEY_Down) { letter[at] = (letter[at] + (mkey == MKEY_Up ? 1 : 31)) % 32; MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Left) { at = max(mine != "" ? -1 : 0, at - 1); MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Right) { at = min(RSQAS_Pass.LETTERS - 1, at + 1); MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Enter)
		{
			if (at < RSQAS_Pass.LETTERS - 1) { at++; MenuSound("menu/choose"); return true; }
			String s = Written();
			let p = RSQAS_Pass.Open(s);
			let cv = CVar.FindCVar("rsqas_pass");
			if (!p.good || !p.sameMaps || !cv || RSQAS_NameMenu.Route() < 0)
			{
				no = 40; at = 0; other = p.good && !p.sameMaps ? 175 : 0;
				MenuSound("menu/invalid");
				if (p.good) Console.Printf("RSQAS password: made with other maps than are loaded here");
				else Console.Printf("RSQAS password: a letter is wrong");
				return true;
			}
			cv.SetString(s);                        // the break room takes it from here (handler.zs Enter)
			MenuSound("menu/choose");
			Menu.SetMenu('RSQAS_Name');
		}
		return true;
	}

	void Three(String s, double x, double y, double step, Color c, int cursor)
	{
		for (int i = 0; i < RSQAS_Pass.LETTERS; i++)
		{
			double cx = x + (i % RSQAS_Pass.ROWOF) * 52, cy = y + i / RSQAS_Pass.ROWOF * step;
			if (i == cursor) Box(cx - 5, cy + 48, 40, 4, Color(255, 255, 80, 64));
			Txt(s.Mid(i, 1), cx, cy, true, i == cursor ? Color(255, 255, 255, 255) : c);
		}
	}
	override void Drawer()
	{
		Box(0, 0, PW, PH, Color(255, 0, 0, 0));
		Txt("PASSWORD", 36, 120, true, Color(255, 255, 255, 255));
		Box(0, 194, PW, 3, Color(255, 255, 255, 255));
		if (mine != "") { Three(mine, 250, 240, 66, Color(255, 255, 176, 64), -1); Box(250, 452, 300, 2, Color(255, 96, 72, 168)); Txt("SCREENSHOT", 578, 402, false, at < 0 ? Color(255, 255, 255, 255) : Color(255, 150, 150, 160)); if (at < 0) Box(578, 430, 206, 3, Color(255, 255, 80, 64)); }
		if (other) Txt("SAME MAPSET", 250 + 32, 760, false, Color(255, 255, 60, 48));
		Three(Written(), 250, 500, 76, no > 0 ? Color(255, 255, 60, 48) : Color(255, 190, 236, 255), no > 0 ? -1 : at);
	}
}

// HIS THREE LETTERS (owner 2026-12-24 09:59: "what if we enter a player name at start?"). Asked the first time he goes to ARCADE ROUTE, and after a password; the letters of last time
// stand there already. The same three GAME OVER asks for. Then the game's own skill question.
class RSQAS_NameMenu : RSQAS_MainMenu
{
	int ch[3]; int at;
	static int Route()
	{
		int ep = FindEpisode("Arcade Route");
		if (ep < 0) { MakeEpisodes(); ep = FindEpisode("Arcade Route"); }       // (SCREENS-X1)
		return ep;
	}
	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		boot = false; at = 0;
		String s = RSQAS_Pass.Signed();
		for (int i = 0; i < 3; i++) ch[i] = s == "" ? 65 : s.ByteAt(i);
	}
	override bool OnUIEvent(UIEvent ev)
	{
		if (ev.Type == UIEvent.Type_Char)
		{
			int c = ev.KeyChar; if (c >= 97 && c <= 122) c -= 32;
			if (RSQAS_Pass.Digit(c) >= 0) { ch[at] = c; at = min(2, at + 1); MenuSound("menu/cursor"); }
			return true;
		}
		return Super.OnUIEvent(ev);
	}
	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (mkey == MKEY_Back) { MenuSound("menu/clear"); Close(); return true; }
		if (mkey == MKEY_Up || mkey == MKEY_Down) { ch[at] = RSQAS_Pass.Letter((RSQAS_Pass.Digit(ch[at]) + (mkey == MKEY_Up ? 1 : 35)) % 36); MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Left) { at = max(0, at - 1); MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Right) { at = min(2, at + 1); MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Enter)
		{
			MenuSound("menu/choose");
			if (at < 2) { at++; return true; }
			let cv = CVar.FindCVar("rsqas_name");
			if (cv) cv.SetString(String.Format("%c%c%c", ch[0], ch[1], ch[2]));
			int ep = Route();
			if (ep >= 0) Menu.SetMenu('Skillmenu', ep); else Close();
		}
		return true;
	}
	override void Drawer()
	{
		Box(0, 0, PW, PH, Color(255, 0, 0, 0));
		Txt("NAME", 36, 120, true, Color(255, 255, 255, 255));
		Box(0, 194, PW, 3, Color(255, 255, 255, 255));
		for (int i = 0; i < 3; i++)
		{
			double x = 330 + i * 52;
			if (i == at) Box(x - 5, 468, 40, 4, Color(255, 255, 80, 64));
			Txt(String.Format("%c", ch[i]), x, 420, true, i == at ? Color(255, 255, 255, 255) : Color(255, 190, 236, 255));
		}
	}
}

// A PICTURE OF THE PASSWORD (owner 2026-12-24 10:30: "a button to take a screenshot of the password and copy it to clipboard"; "either as a textstring or a pasteable image").
// This engine lets no mod write to the clipboard, neither words nor a picture; what a mod's menu may have is the engine's own screenshot command, as a row he presses and says yes to. So: his password
// alone on a black page, SCREENSHOT under it. The picture lands where all the game's screenshots do.
class RSQAS_PassShot : OptionMenu
{
	const PW = 800.0; const PH = 900.0;
	String mine; int took;
	override void Init(Menu parent, OptionMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		let cv = CVar.FindCVar("rsqas_mypass"); mine = cv ? cv.GetString() : "";
		mDesc.mSelectedItem = 0; DontDim = true;
	}
	override void Ticker() { Super.Ticker(); if (took) took++; }
	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (mkey == MKEY_Enter) { took = 0; return mDesc.mItems[0].Activate(); }         // (the engine asks first, yes or no: its own rule for a command like this)
		if (mkey == MKEY_MBYes) { took = 1; return Super.MenuEvent(mkey, fromcontroller); }
		if (mkey == MKEY_Back) { MenuSound("menu/clear"); Close(); }
		return true;
	}
	override bool MouseEvent(int type, int x, int y) { return true; }
	override bool OnInputEvent(InputEvent ev)       // (over a game the headset's menu button comes as a raw Escape, mainmenu.zs)
	{
		if (ev.Type == InputEvent.Type_KeyDown && ev.KeyScan == InputEvent.Key_Escape && gamestate == GS_LEVEL) return MenuEvent(MKEY_Back, true);
		return Super.OnInputEvent(ev);
	}
	void Thin(String s, double x, double y, bool big, Color c)
	{
		for (int i = 0; i < int(s.Length()); i++)
		{
			let tx = TexMan.CheckForTexture(String.Format("RQT%s%03d", big ? "B" : "S", s.ByteAt(i)), TexMan.Type_Any);
			if (s.ByteAt(i) > 32 && tx.IsValid()) Screen.DrawTexture(tx, false, x + i * (big ? 42 : 21), y, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_Color, c);
		}
	}
	override void Drawer()
	{
		Screen.Dim(Color(255, 0, 0, 0), 1.0, 0, 0, Screen.GetWidth(), Screen.GetHeight());
		Thin("PASSWORD", 36, 120, true, Color(255, 255, 255, 255));
		Screen.Dim(Color(255, 255, 255, 255), 1.0, 0, int(194 * Screen.GetHeight() / PH), Screen.GetWidth(), max(1, int(3 * Screen.GetHeight() / PH)));
		for (int i = 0; i < int(mine.Length()); i++) Thin(mine.Mid(i, 1), 250 + (i % 6) * 52, 226 + i / 6 * 62, true, Color(255, 255, 176, 64));
		if (took && took < 12) return;                       // (the picture is taken now: only the password is on it)
		if (took) Thin("SAVED", 36, 760, false, Color(255, 190, 236, 255));
		Thin("SCREENSHOT", 295, 700, false, Color(255, 255, 255, 255));
	}
}
