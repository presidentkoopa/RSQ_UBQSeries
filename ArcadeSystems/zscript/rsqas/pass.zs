// RSQ_ArcadeSystems -- THE PASSWORD (owner 2026-12-22 22:53: "or the password screen, i like that idea it sounds badass but i've no idea how it would
// work between players").
//
// HOW IT WORKS BETWEEN PLAYERS. Nothing is sent. A route is drawn from its seed by this mod's own dice, so two players with the same maps loaded
// and the same seed already have the same fifteen maps. The password is that seed and how far the run had come, written in eleven letters: the stage,
// left or right at each fork, the continues used. The other player types it and stands in the break room at that stage, before the same two maps.
// It also holds a mark of which maps are loaded (their names, in order): with other maps it is not taken. The last two letters are a check, so a letter
// typed wrong is not taken either. Not in it: guns, ammo, score, and a map pulled off the route map by hand.
//
// 45 bits: seed 20, stage 3, forks 4, continues 3, maps 10, boards behind him 5. Five to a letter, from 32 that cannot be misread (no I, O, 0, 1).
class RSQAS_Pass
{
	const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
	const LETTERS = 11;
	bool good, sameMaps;
	int seed, row, cont, board;
	int path[5];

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
	static clearscope int Check(int a, int b, int c, int d, int e, int f, int g, int h, int b)
	{
		return (a * 3 + b * 37 + c * 101 + d * 211 + e * 307 + f * 401 + g * 503 + h * 607 + b * 709 + 77) & 1023;
	}

	static clearscope String Make(RSQAS_Run r)
	{
		if (!r || !r.valid || r.state == RSQAS_Run.FINISHED || r.state == RSQAS_Run.NEXT) return "";
		int forks = 0;
		for (int i = 1; i < r.row; i++) if (r.path[i] > r.path[i - 1]) forks |= 1 << (i - 1);
		int more = r.row | (forks << 3) | (clamp(r.tCont, 0, 7) << 7), mark = MapMark();
		int v[9];
		v[8] = clamp(r.board, 0, 31);
		v[0] = (r.seed >> 15) & 31; v[1] = (r.seed >> 10) & 31; v[2] = (r.seed >> 5) & 31; v[3] = r.seed & 31;
		v[4] = (more >> 5) & 31; v[5] = more & 31; v[6] = (mark >> 5) & 31; v[7] = mark & 31;
		int c = Check(v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8]);
		String o = "", abc = ALPHABET;
		for (int i = 0; i < 9; i++) o = o .. abc.Mid(v[i] ^ ((c + i * 11) & 31), 1);        // (so that two runs near each other do not look alike)
		return o .. abc.Mid(c >> 5, 1) .. abc.Mid(c & 31, 1);
	}

	static clearscope RSQAS_Pass Open(String s)
	{
		let p = new("RSQAS_Pass");
		s = s.MakeUpper();
		if (s.Length() != LETTERS) return p;
		String abc = ALPHABET;
		int q[11];
		for (int i = 0; i < LETTERS; i++) { q[i] = abc.IndexOf(s.Mid(i, 1)); if (q[i] < 0) return p; }
		int c = (q[9] << 5) | q[10];
		int v[9];
		for (int i = 0; i < 9; i++) v[i] = q[i] ^ ((c + i * 11) & 31);
		if (Check(v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8]) != c) return p;
		int more = (v[4] << 5) | v[5];
		p.seed = (v[0] << 15) | (v[1] << 10) | (v[2] << 5) | v[3];
		p.board = v[8]; p.row = more & 7; p.cont = (more >> 7) & 7;
		int forks = (more >> 3) & 15, col = 0;
		for (int i = 0; i < 5; i++)
		{
			if (i > 0 && (forks & (1 << (i - 1)))) col++;
			p.path[i] = i < p.row ? col : -1;
		}
		p.good = p.row < RSQAS_Run.ROWS && p.seed > 0;
		p.sameMaps = MapMark() == ((v[6] << 5) | v[7]);
		return p;
	}
}

// THE SCREEN, from the title's PASSWORD row. Over the line the password of his own run, when he has one; under it the one he writes. Up and down
// change a letter, left and right go along, A takes it and, at the last, tries the whole. Not taken: it goes red.
class RSQAS_PassMenu : RSQAS_MainMenu
{
	String mine;
	int letter[10], at, no;

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		boot = false;
		mine = RSQAS_Pass.Make(RSQAS_Run.Load());
	}
	override void Ticker()
	{
		Super.Ticker();
		if (no > 0) no--;
		// ROUTE-7, SCREENS-3 (code read 2026-12-24): only the page in front is ticked. This one in front again means the skill question was left: the password
		// is not on its way to the room any more (it stayed armed, and replaced the next route that came into the room)
		let cv = CVar.FindCVar("rsqas_pass");
		if (cv && cv.GetString() != "") cv.SetString("");
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (mkey == MKEY_Back) { MenuSound("menu/clear"); Close(); return true; }
		if (mkey == MKEY_Up || mkey == MKEY_Down) { letter[at] = (letter[at] + (mkey == MKEY_Up ? 1 : 31)) % 32; MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Left) { at = max(0, at - 1); MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Right) { at = min(RSQAS_Pass.LETTERS - 1, at + 1); MenuSound("menu/cursor"); }
		else if (mkey == MKEY_Enter)
		{
			if (at < RSQAS_Pass.LETTERS - 1) { at++; MenuSound("menu/choose"); return true; }
			String s = "", abc = RSQAS_Pass.ALPHABET;
			for (int i = 0; i < RSQAS_Pass.LETTERS; i++) s = s .. abc.Mid(letter[i], 1);
			let p = RSQAS_Pass.Open(s);
			let cv = CVar.FindCVar("rsqas_pass");
			int ep = FindEpisode("Arcade Route");
			if (ep < 0) { MakeEpisodes(); ep = FindEpisode("Arcade Route"); }       // (SCREENS-X1)
			if (!p.good || !p.sameMaps || !cv || ep < 0)
			{
				no = 40; at = 0;
				MenuSound("menu/invalid");
				if (p.good) Console.Printf("RSQAS password: made with other maps than are loaded here");
				else Console.Printf("RSQAS password: a letter is wrong");
				return true;
			}
			cv.SetString(s);                        // the break room takes it from here (handler.zs Enter)
			MenuSound("menu/choose");
			Menu.SetMenu('Skillmenu', ep);
		}
		return true;
	}

	void Ten(String s, double y, Color c, int cursor)
	{
		for (int i = 0; i < RSQAS_Pass.LETTERS; i++)
		{
			double x = 158 + i * 46 + (i > 4 ? 26 : 0);
			if (i == cursor) Box(x - 5, y + 48, 40, 4, Color(255, 255, 80, 64));
			Txt(s.Mid(i, 1), x, y, true, i == cursor ? Color(255, 255, 255, 255) : c);
		}
	}
	override void Drawer()
	{
		Box(0, 0, PW, PH, Color(255, 0, 0, 0));
		Txt("PASSWORD", 36, 120, true, Color(255, 255, 255, 255));
		Box(0, 194, PW, 3, Color(255, 255, 255, 255));
		if (mine != "") Ten(mine, 280, Color(255, 255, 176, 64), -1);
		Box(158, 400, 532, 2, Color(255, 96, 72, 168));
		String s = "", abc = RSQAS_Pass.ALPHABET;
		for (int i = 0; i < RSQAS_Pass.LETTERS; i++) s = s .. abc.Mid(letter[i], 1);
		Ten(s, 470, no > 0 ? Color(255, 255, 60, 48) : Color(255, 190, 236, 255), no > 0 ? -1 : at);
	}
}
