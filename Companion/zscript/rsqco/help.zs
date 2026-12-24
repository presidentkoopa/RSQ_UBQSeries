// RSQ Companion: HOW TO USE HIM, a page of his own (RSQCO_Help). NOT RUN YET.
//
// THE OWNER, 2026-12-24 13:31: "design sopme F1 menus listing how to interact with him".
//
// F1 IS RSQ CONTROLS' HOW TO PLAY PAGE, and he has a tab on it, RIP (design/controls/F1_CORE.md, tab RIP). This page is the same five
// lists with a line of plain words to each. It opens from his own options page (Help) always, and from F1 / Read This! when RSQ Controls
// is NOT loaded: with it, F1 is handed straight to How To Play, whichever of the two packs was loaded last.
// Drawn as that page is (Controls/zscript/rsqct/howto.zs): 640 x 400, RSQ Score's letters and colours when it is loaded, the game's when not.
// ONLY WHAT HE REALLY DOES IS ON IT, in capitals, ASCII 32 to 96 (all that RSQ Score's letters have).

class RSQCO_HelpMenu : ListMenu
{
	const HVW = 640;
	const HVH = 400;
	const HROW = 26;
	const HSECS = 5;

	static const String HSEC[] = { "TELL HIM", "GRIP SHUT", "DOWN", "READ HIM", "VERSUS" };
	static const String HART[] = { "RQCICM", "RQCIST", "RQCIGO", "RQCITG", "RQCIVS" };

	// which list | what you do or see | in plain words
	static const String HTEXT[] =
	{
		"0|USE ON HIM: STAY OR COME|WALK UP AND PRESS USE. HE PUTS A HAND UP AND STAYS. PRESS USE AGAIN AND HE NODS AND COMES ALONG.",
		"0|USE TWICE: HIS GUNS AND LEVELS|TWO QUICK PRESSES OPEN HIS SCREEN: EVERY GUN OF HIS, ITS LEVEL, ITS UPGRADES AND THE CARD TO PICK. WITH RSQ GUN BONSAI VR.",
		"0|WHEEL, MIDDLE SHEET: HIS ORDERS|WITH RSQ WHEEL: OPEN IT, POINT AT THE SHEET IN THE MIDDLE AND PULL THE TRIGGER. THE RING IS THEN HIS ORDERS ALONE. WITHOUT IT THEY ARE IN YOUR INVENTORY BAR.",
		"0|THAT ONE: HE KILLS IT|POINT AT A MONSTER AND GIVE THE ORDER. IT IS HIS, FIRST AND TO THE FINISH.",
		"0|USE THIS: HE CARRIES ONE TOO|HOLD A GUN AND GIVE THE ORDER. HE CARRIES THE SAME GUN FROM THEN ON. HE HAS ROOM FOR A PISTOL, A MAIN GUN AND A HEAVY ONE.",
		"0|HOLD FIRE: UNTIL YOU ASK AGAIN|HE STOPS SHOOTING. THE SAME ORDER AGAIN AND HE FIRES AT WILL.",
		"0|FRAG OUT: GRENADE WHERE YOU POINT|WITH RSQ GRENADE. NEVER WHERE THE BLAST WOULD REACH YOU.",
		"1|FIST OVER YOUR EYES: STAY|IN THE HEADSET, WITH AN EMPTY HAND AND ITS GRIP SHUT: HOLD THE FIST UP OVER YOUR EYES.",
		"1|FIST TO YOUR CHEST: COME|EMPTY HAND, GRIP SHUT: DRAW IT IN TO YOUR CHEST AND HE COMES ALONG.",
		"1|ARM OUT, POINT: GO THERE|EMPTY HAND, GRIP SHUT: HOLD YOUR ARM OUT AT A PLACE. HE GOES THERE, OR SHAKES HIS HEAD IF HE SEES NO WAY.",
		"1|HAND ON HIS SHOULDER: WAIT|PUT AN EMPTY HAND ON HIS SHOULDER AND SHUT THE GRIP. HE WAITS UNTIL YOU LET GO.",
		"1|HOLD YOUR FIST OUT: BUMP|WITH NOTHING TO FIGHT, HOLD A FIST OUT NEAR HIM. HE HOLDS OUT HIS. PUT YOURS ON IT.",
		"1|BOTH FISTS UP: HE POSES|HE STRIKES A POSE FOR YOUR PHOTO.",
		"2|HE IS DOWN: PRESS USE|HE KNEELS WITH A HAND OUT. REACH HIM AND PRESS USE: HE IS UP AT FULL HEALTH. YOU HAVE 20 SECONDS, LESS EACH TIME ON THE SAME MAP.",
		"2|OR KILL WHAT DROPPED HIM|KILL THE MONSTER THAT PUT HIM DOWN AND HE IS UP AT ONCE, WHEREVER YOU ARE.",
		"2|YOU ARE DOWN: HE COMES|WITH RSQ SLOWMO: HE DROPS WHAT HE IS DOING, RUNS TO YOU AND GETS YOU UP. THE CLOCK STANDS STILL WHILE HE IS ON YOU.",
		"2|BOTH DOWN: SHOOT HIS TARGET|KILL WHAT PUT HIM DOWN: HE IS UP AND COMES FOR YOU. HE SHOOTS AT IT TOO, FROM HIS KNEE.",
		"3|HIS HEAD TURNS: LOOK THERE|HE LOOKS AT WHAT HE NOTICES BEFORE HIS GUN COMES ROUND. IN THE DARK HIS HELMET LAMP SHOWS YOU WHERE.",
		"3|LASER: WHAT HE SHOOTS NEXT|A THIN LINE FROM HIS GUN TO THE MONSTER HE IS ABOUT TO SHOOT. SHOOT ANOTHER ONE.",
		"3|TWO KNOCKS: ONE BEHIND YOU|A MONSTER COMES FROM WHERE YOU ARE NOT LOOKING. THE CONTROLLER ON THAT SIDE KNOCKS TWICE AND HIS LASER IS ON IT.",
		"3|THREE KNOCKS: HE IS DOWN|BOTH CONTROLLERS KNOCK THREE TIMES. TURN ROUND.",
		"3|HAND UP, LASER BACK: RETREAT|YOU ARE LOSING. HIS LASER IS ON THE WAY OUT. GO AND HE COVERS YOU. STAY AND HE STAYS WITH YOU.",
		"4|1 V 1: BEAT HIM DOWN|AN ORDER. THREE SECONDS, THEN HE FIGHTS YOU. LOSE AND HE GETS YOU UP. A MONSTER THAT HURTS EITHER OF YOU ENDS IT.",
		"4|HUNT ME: HIDE AND LISTEN|AN ORDER. HE IS GONE, AND COMES LOOKING FOR YOU. HE HAS TO SEE OR HEAR YOU: STAY LOW, STAY QUIET.",
		"4|AGAINST ME: ROUND AFTER ROUND|AN ORDER. THE SAME HUNT, AGAIN AND AGAIN.",
		"4|ASK AGAIN: HE STOPS|THE SAME ORDER CALLS IT OFF. LEAVING THE MAP DOES TOO.",
		"4|LEFT DOWN OFTEN: HE TURNS|LEAVE HIM DOWN TOO MANY TIMES AND HE TURNS AGAINST YOU BY HIMSELF. BEAT HIM, THEN GET HIM UP WITH YOUR OWN HAND."
	};

	int hTab, hSel;
	bool hLooked;
	Font hBig, hSmall;
	double hs, hx, hy;
	Array<String> hDo, hSay;

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		DontDim = false;
		hBig = Font.GetFont("RSSCFON");   if (!hBig) hBig = bigfont;
		hSmall = Font.GetFont("RSSCFN2"); if (!hSmall) hSmall = smallfont;
		HFill(0);
	}

	void HFill(int tab)
	{
		hTab = (tab + HSECS) % HSECS;
		hSel = 0;
		hDo.Clear(); hSay.Clear();
		for (int i = 0; i < HTEXT.Size(); i++)
		{
			Array<String> p;
			String line = HTEXT[i];
			line.Split(p, "|");
			if (p.Size() == 3 && p[0].ToInt() == hTab) { hDo.Push(p[1]); hSay.Push(p[2]); }
		}
	}

	override void Ticker()
	{
		Super.Ticker();
		if (hLooked) return;
		hLooked = true;
		// F1 with RSQ Controls loaded is its How To Play page, where he has a tab
		if (mDesc != null && mDesc.mMenuName == 'ReadThisMenu' && MenuDescriptor.GetDescriptor('RSQCT_HowTo') != null)
		{
			Close();
			Menu.SetMenu('RSQCT_HowTo');
		}
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		switch (mkey)
		{
		case MKEY_Up:    hSel = (hSel + hDo.Size() - 1) % max(1, hDo.Size()); MenuSound("menu/cursor"); return true;
		case MKEY_Down:  hSel = (hSel + 1) % max(1, hDo.Size()); MenuSound("menu/cursor"); return true;
		case MKEY_Left:  HFill(hTab - 1); MenuSound("menu/cursor"); return true;
		case MKEY_Right: HFill(hTab + 1); MenuSound("menu/cursor"); return true;
		case MKEY_Enter: return true;
		}
		return Super.MenuEvent(mkey, fromcontroller);           // Back: it closes
	}

	override bool MouseEvent(int type, int mx, int my)
	{
		HFrame();
		double x = (mx - hx) / hs, y = (my - hy) / hs;
		if (type != MOUSE_Release) return true;
		if (y >= 52 && y < 86 && x >= 16 && x < 624) { HFill(int((x - 16) / (608.0 / HSECS))); MenuSound("menu/cursor"); }
		else if (x >= 16 && x < 302 && y >= 104)
		{
			int r = int((y - 104) / HROW);
			if (r < hDo.Size()) { hSel = r; MenuSound("menu/cursor"); }
		}
		return true;
	}

	void HFrame()
	{
		double w = Screen.GetWidth(), h = Screen.GetHeight();
		hs = min(w / HVW, h / HVH);
		hx = (w - HVW * hs) / 2;
		hy = (h - HVH * hs) / 2;
	}

	static int HCol(String nm, int plain)
	{
		int c = Font.FindFontColor(nm);
		return c != Font.FindFontColor('RSQCO_NoSuchColour') ? c : plain;
	}

	void HTxt(Font f, int col, double x, double y, String t, double k, double wide = 0, double alpha = 1.0)
	{
		double kx = k;
		if (wide > 0) kx = min(k, wide / max(1, f.StringWidth(t)));      // (narrowed to fit)
		Screen.DrawText(f, col, hx + x * hs, hy + y * hs, t, DTA_ScaleX, hs * kx, DTA_ScaleY, hs * k, DTA_Alpha, alpha);
	}

	void HBox(int grey, double x, double y, double w, double h)
	{
		int x0 = int(hx + x * hs), y0 = int(hy + y * hs);
		Screen.Clear(x0, y0, x0 + int(w * hs), y0 + int(h * hs), Color(255, grey, grey, grey));
	}

	override void Drawer()
	{
		HFrame();
		int white = HCol("RSScore_White", Font.CR_WHITE), gold = HCol("RSScore_Gold", Font.CR_GOLD), his = HCol("RSScore_Efficiency", Font.CR_RED);
		Screen.Clear(0, 0, Screen.GetWidth(), Screen.GetHeight(), Color(255, 8, 8, 8));
		String title = "RIP VAN TEAR";
		HTxt(hBig, gold, (HVW - hBig.StringWidth(title) * 1.4) / 2, 12, title, 1.4);
		double tw = 608.0 / HSECS;
		for (int i = 0; i < HSECS; i++)
		{
			double x = 16 + i * tw;
			HBox(i == hTab ? 60 : 28, x + 2, 52, tw - 4, 34);
			if (i == hTab) HBox(200, x + 2, 84, tw - 4, 2);
			String nm = HSEC[i];
			double sw = min(hSmall.StringWidth(nm) * 1.35, tw - 12);
			HTxt(hSmall, his, x + (tw - sw) / 2, 69 - hSmall.GetHeight() * 0.675, nm, 1.35, tw - 12, i == hTab ? 1.0 : 0.55);
		}
		HBox(22, 16, 96, 286, 270);
		HBox(22, 312, 96, 312, 270);
		for (int i = 0; i < hDo.Size(); i++)
		{
			if (i == hSel) HBox(60, 18, 102 + i * HROW, 282, HROW - 2);
			HTxt(hSmall, i == hSel ? white : his, 24, 102 + i * HROW + (HROW - hSmall.GetHeight() * 1.2) / 2, hDo[i], 1.2, 270);
		}
		if (hSel < hDo.Size())
		{
			HTxt(hSmall, gold, 322, 106, hDo[hSel], 1.35, 292);
			BrokenLines bl = hSmall.BreakLines(hSay[hSel], int(292 / 1.35));
			for (int i = 0; i < bl.Count(); i++) HTxt(hSmall, white, 322, 136 + i * (hSmall.GetHeight() * 1.35 + 4), bl.StringAt(i), 1.35);
		}
		TextureID t = TexMan.CheckForTexture(HART[hTab], TexMan.Type_Any);
		if (t.IsValid())
		{
			Vector2 sz = TexMan.GetScaledSize(t);
			double k = min(72.0 / max(1.0, sz.x), 72.0 / max(1.0, sz.y));
			Vector2 of = TexMan.GetScaledOffset(t);
			Screen.DrawTexture(t, true, hx + (468 - sz.x * k / 2 + of.x * k) * hs, hy + (284 + of.y * k) * hs, DTA_ScaleX, k * hs, DTA_ScaleY, k * hs);
		}
		String foot = "UP/DOWN: CHOOSE     LEFT/RIGHT: PAGE     BACK: CLOSE";
		HTxt(hSmall, white, (HVW - hSmall.StringWidth(foot)) / 2, 376, foot, 1.0, 0, 0.8);
	}
}
