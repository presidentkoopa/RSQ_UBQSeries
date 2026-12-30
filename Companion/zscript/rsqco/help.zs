// RSQ Companion: HOW TO USE HIM, a page of his own (RSQCO_Help). Run on the rig: notes/TO_TEST.md.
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

	static const String HSEC[] = { "ORDERS", "HAND SIGNS", "GOING DOWN", "HIS SIGNALS", "FIGHT HIM" };

	// which list | what you do or see | in plain words
	static const String HTEXT[] =
	{
		"0|MAKE HIM WAIT|WALK UP TO RIP AND PRESS USE, OR USE THE ORDER WAIT HERE! HE STOPS AND WAITS THERE. PRESS USE ON HIM AGAIN, OR USE THE ORDER FOLLOW ME!, AND HE FOLLOWS YOU.",
		"0|WHERE HIS ORDERS ARE|THEY ARE ITEMS YOU CARRY. PICK ONE IN YOUR INVENTORY AND USE IT. WITH RS WHEEL: OPEN THE WHEEL, POINT AT THE SHEET IN THE MIDDLE AND PULL THE TRIGGER. NOW THE WHEEL SHOWS ONLY HIS ORDERS.",
		"0|SEND HIM SOMEWHERE|PICK GO WHERE I POINT ON THE WHEEL, POINT AT A SPOT AND PULL THAT HAND'S TRIGGER. HE WALKS THERE. IF HE CAN'T WALK STRAIGHT THERE HE FINDS A WAY ROUND, AND OPENS THE DOORS ON IT. IF HE KNOWS NO WAY HE SHAKES HIS HEAD.",
		"0|PICK HIS TARGET|PICK SIC 'EM! ON THE WHEEL, POINT AT A MONSTER AND PULL THAT HAND'S TRIGGER. HE ATTACKS IT UNTIL IT IS DEAD.",
		"0|SAME GUN AS YOU|USE THE ORDER BOOM BROTHERS. HE USES THE GUN YOU HOLD, AND CHANGES WHEN YOU CHANGE. USE IT AGAIN AND HE GOES BACK TO HIS OWN GUNS.",
		"0|GIVE HIM A GUN|PICK A GUN UP WITH RSQ DISTANCE GRAB AND HOLD IT OUT TO HIS CHEST. YOU KEEP YOURS AND HE HAS THE SAME ONE FROM THEN ON.",
		"0|STOP HIM SHOOTING|USE THE ORDER HOLD FIRE! THE ORDER THEN SAYS FIRE AT WILL. USE IT AGAIN AND HE STARTS SHOOTING AGAIN.",
		"0|MAKE HIM THROW A GRENADE|PICK FRAG OUT! ON THE WHEEL, POINT WHERE YOU WANT IT AND PULL THAT HAND'S TRIGGER. NEEDS RSQ GRENADE. HE WON'T THROW IT IF IT WOULD HURT YOU.",
		"0|UPGRADE HIS GUNS|PRESS USE ON HIM TWICE, QUICKLY. A SCREEN OPENS WITH HIS GUNS, THEIR LEVELS AND THEIR UPGRADES. PICK RESPEC UNDER A GUN'S UPGRADES TO CHOOSE THEM AGAIN. NEEDS RSQ GUN BONSAI VR.",
		"0|TAKE A DOOR TOGETHER|STAND STILL IN FRONT OF A SHUT DOOR AND LOOK AT IT. HE STANDS TO ONE SIDE OF IT WITH HIS GUN UP AND NODS WHEN HE IS READY. OPEN IT AND GO IN. HE COMES IN RIGHT BEHIND YOU. WITH A SQUAD OF THREE, ONE MAY GO ROUND TO ANOTHER DOOR OF THAT ROOM.",
		"0|PLAY A GAME WITH HIM|IN THE BREAK ROOM OF RSQ ARCADE SYSTEMS, TAKE A PADDLE AT THE AIR HOCKEY OR A CUE AT THE POOL TABLE. HE COMES OVER AND TAKES THE OTHER ONE.",
		"0|LEAVE HIM BEHIND|TELL HIM TO WAIT IN THE BREAK ROOM OF RSQ ARCADE SYSTEMS AND PICK A MAP. HE SITS THAT MAP OUT. COME BACK AND HE IS ON A COUCH, SOMETIMES PASSED OUT. PRESS USE ON HIM TO WAKE HIM.",
		"1|STOP AND WAIT|HEADSET ONLY. WITH AN EMPTY HAND, HOLD THE GRIP AND RAISE YOUR FIST ABOVE YOUR EYES. HE STOPS AND WAITS.",
		"1|COME WITH ME|HEADSET ONLY. WITH AN EMPTY HAND, HOLD THE GRIP AND PULL YOUR FIST IN TO YOUR CHEST. HE FOLLOWS YOU.",
		"1|GO OVER THERE|HEADSET ONLY. WITH AN EMPTY HAND, HOLD THE GRIP AND POINT AT A SPOT WITH YOUR ARM STRAIGHT OUT. HE WALKS THERE.",
		"1|WAIT A SECOND|HEADSET ONLY. PUT YOUR EMPTY HAND ON HIS SHOULDER AND HOLD THE GRIP. HE STANDS STILL UNTIL YOU LET GO.",
		"1|FIST BUMP|HEADSET ONLY, WHEN NOTHING IS ATTACKING. STAND CLOSE, HOLD THE GRIP AND HOLD YOUR FIST OUT TO HIM. HE HOLDS HIS OUT. TOUCH FISTS.",
		"1|HIGH FIVE|AFTER A HARD FIGHT HE HOLDS HIS HAND UP. TOUCH IT WITH YOURS, OR PRESS USE ON HIM ON A FLAT SCREEN. IN THE HEADSET YOU CAN ALSO HOLD AN OPEN HAND UP TO HIM FIRST.",
		"1|POSE FOR A PHOTO|HEADSET ONLY. HOLD BOTH GRIPS AND RAISE BOTH FISTS ABOVE YOUR EYES. HE STRIKES A POSE.",
		"2|HOW TO REVIVE HIM|HE NEVER DIES. WHEN HE IS BADLY HURT HE DROPS TO ONE KNEE. WALK UP TO HIM AND PRESS USE. HE GETS UP WITH FULL HEALTH.",
		"2|REVIVE HIM FROM FAR AWAY|KILL THE MONSTER THAT TOOK HIM DOWN. HE GETS UP RIGHT AWAY, WHEREVER YOU ARE.",
		"2|IF YOU DON'T HELP HIM|YOU HAVE 20 SECONDS THE FIRST TIME, LESS EACH TIME AFTER THAT ON THE SAME MAP. TOO LATE, AND HE IS OUT FOR 20 SECONDS, THEN GETS UP WITH A QUARTER OF HIS HEALTH.",
		"2|MARINES HELP EACH OTHER|WITH A SQUAD OF TWO OR THREE: WHEN ONE GOES DOWN, ANOTHER RUNS TO HIM AND GETS HIM UP. YOU CAN STILL DO IT YOURSELF, AND THEN HE GETS UP WITH FULL HEALTH.",
		"2|HE REVIVES YOU|NEEDS RSQ SLOWMO. WHEN YOU GO DOWN HE RUNS TO YOU AND GETS YOU UP. YOUR COUNTDOWN STOPS WHILE HE IS WORKING ON YOU.",
		"2|WHEN YOU ARE BOTH DOWN|KEEP SHOOTING. KILL THE MONSTER THAT TOOK HIM DOWN AND HE GETS UP AND COMES FOR YOU.",
		"3|HIS LASER|THE THIN LINE FROM HIS GUN ENDS ON THE MONSTER HE WILL SHOOT NEXT. PICK A DIFFERENT ONE SO YOU DON'T BOTH SHOOT THE SAME MONSTER.",
		"3|TWO BUZZES: BEHIND YOU|ONE CONTROLLER BUZZES TWICE. A MONSTER IS COMING FROM THAT SIDE AND YOU ARE NOT LOOKING AT IT. HIS LASER POINTS AT IT.",
		"3|THREE BUZZES: HE IS DOWN|BOTH CONTROLLERS BUZZ THREE TIMES WHEN HE GOES DOWN. FIND HIM AND PRESS USE ON HIM.",
		"3|HE SAYS FALL BACK|WHEN YOU ARE LOSING HE RAISES A HAND AND POINTS HIS LASER BACK THE WAY YOU CAME. GO THAT WAY AND HE COVERS YOU. IF YOU STAY, HE STAYS TOO.",
		"3|WHERE HE IS LOOKING|WHEN HE SUDDENLY TURNS HIS HEAD, HE HAS NOTICED A MONSTER THERE. IN DARK ROOMS THE LAMP ON HIS HELMET LIGHTS UP WHAT HE IS LOOKING AT.",
		"3|SEE WHAT HE SEES|IN THE HEADSET, LOOK AT YOUR FREE WRIST LIKE A WATCH. A SMALL SCREEN SHOWS WHAT HE SEES. ON A FLAT SCREEN IT COMES UP IN A CORNER WHEN HE FIGHTS OUT OF YOUR SIGHT.",
		"3|THE NUMBER ON HIS GUN|THAT IS HOW MANY SHOTS HE HAS LEFT BEFORE HE RELOADS. GREEN IS PLENTY, RED IS NEARLY EMPTY.",
		"3|HE STANDS AT A DOOR|WHEN YOU HAVE BEEN LOST FOR A WHILE HE WALKS TO A DOOR YOU HAVE NOT OPENED AND LOOKS AT IT, THEN AT YOU. IF HE LOOKS AT A PLAIN WALL, THERE IS A SECRET BEHIND IT.",
		"3|HE GOES AROUND THE SIDE|HE NODS AND HIS LASER SHOWS THE WAY ON THE FLOOR. HE IS GOING TO SHOOT THEM FROM THE SIDE. STAY IN FRONT AND KEEP THEM BUSY. OR GO AROUND YOURSELF, AND HE KEEPS THEM BUSY FOR YOU.",
		"3|HE TAKES COVER|IN A FIGHT HE STANDS BEHIND A WALL OR A LEDGE. HE COMES OUT TO SHOOT AND GOES BACK TO RELOAD. TURN THIS OFF IN HIS OPTIONS AND HE STAYS BESIDE YOU.",
		"3|HE WATCHES A DOOR|YOU BOTH LOST SIGHT OF A MONSTER. HE POINTS HIS GUN AT A WAY OUT OF THE ROOM IT WAS IN. WATCH ANOTHER ONE.",
		"3|HE GRABS A MONSTER|SOMETIMES HE TAKES A SMALL MONSTER ROUND THE NECK AND HOLDS IT STILL. IT IS FOR YOU. SHOOT IT.",
		"4|DUEL|USE THE ORDER DUEL. YOU GET THREE SECONDS, THEN HE FIGHTS YOU. THE FIRST ONE DOWN LOSES. IF A MONSTER HURTS EITHER OF YOU, THE FIGHT IS OFF.",
		"4|HUNT ME|USE THE ORDER HUNT ME. HE LEAVES, THEN COMES LOOKING FOR YOU, DOWN YOUR TRAIL OR ROUND TO CUT YOU OFF. HE HAS TO SEE OR HEAR YOU, SO HIDE AND KEEP QUIET, OR SHOOT HIM FIRST.",
		"4|AGAINST ME|USE THE ORDER AGAINST ME. HE HUNTS YOU OVER AND OVER UNTIL YOU CALL IT OFF OR LEAVE THE MAP.",
		"4|TEAMS|SET SQUAD SIZE TO 2 OR 3 AND PICK AGAINST ME TEAMS IN HIS OPTIONS. THEN AGAINST ME IS YOUR SIDE AGAINST RIP'S. A MAN WHO IS DOWN IS GOT UP BY HIS OWN SIDE, AND SO ARE YOU. A SIDE WITH NOBODY STANDING LOSES.",
		"4|CALL IT OFF|USE THE SAME ORDER AGAIN AND HE IS ON YOUR SIDE AGAIN.",
		"4|IF HE TURNS ON YOU|LEAVE HIM DOWN TOO MANY TIMES AND HE STARTS HUNTING YOU ON HIS OWN. BEAT HIM, THEN PRESS USE ON HIM TO MAKE UP. YOU CAN TURN THIS OFF IN HIS OPTIONS."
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
			BrokenLines bl = hSmall.BreakLines(hSay[hSel], int(292 / 1.7));
			for (int i = 0; i < bl.Count(); i++) HTxt(hSmall, white, 322, 136 + i * (hSmall.GetHeight() * 1.7 + 4), bl.StringAt(i), 1.7);
		}
		String foot = "UP/DOWN: CHOOSE     LEFT/RIGHT: PAGE     BACK: CLOSE";
		HTxt(hSmall, white, (HVW - hSmall.StringWidth(foot)) / 2, 376, foot, 1.0, 0, 0.8);
	}
}

// GO TO RIP'S ROOMS (owner 2026-12-24 19:27): his wing of RSQ Controls' Tutorial (map RSQCLASS, its room ORDERS), in one press. In the Tutorial already, you are taken there and the map goes on.
// RSQ Controls is asked by name; without it the row says what is missing.
class OptionMenuItemRSQCORooms : OptionMenuItemSafeCommand
{
	const ROOM = 24;                // RSQ Controls classes.zs R_ORDERS
	String myName;
	OptionMenuItemRSQCORooms Init(String label) { Super.Init(label, "map RSQCLASS"); myName = label; return self; }
	bool Has() { return CVar.FindCVar("rsqct_goto") != null; }
	override void Ticker() { Super.Ticker(); mLabel = Has() ? myName : myName .. ": Load RSQ Controls"; }
	override bool Activate()
	{
		let c = CVar.FindCVar("rsqct_goto");
		if (c == null) { Menu.MenuSound("menu/invalid"); return true; }
		Menu.MenuSound("menu/choose");
		c.SetInt(ROOM);
		if (gamestate != GS_LEVEL || !(level.MapName ~== "RSQCLASS")) Super.MenuEvent(Menu.MKEY_MBYes, false);
		for (int i = 0; i < 16; i++) { let m = Menu.GetCurrentMenu(); if (!m) break; m.Close(); }
		return true;
	}
}
