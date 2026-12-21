// THE FIRST-LOAD QUESTION (design/TRAINING_CONCEPT.md "Ways in": "PLAY THE TUTORIAL? 10 MINUTES"; 2026-12-12, phase 2; the
// Training Room is the Tutorial since 2026-12-14).
// Once, the first time RSQ Controls loads: a yes / no screen (OptionMenu "RSQCT_TrainAsk", RSQ Controls' MENUDEF). Yes
// starts the map RSQCLASS; No (or Back) changes nothing: the room is always one press away on F1's TUTORIAL tab and on
// the Tutorial row of Options > Radiant Silvergun Options (OptionMenuItemRSQCTTutorial, below). The
// CVar rsqct_train_asked (Controls/CVARINFO.txt, saved) is set as the screen opens, so it never asks again.
// It waits its turn: RSQoopaControls' first-launch screen (RSQCT_FirstRun, howto.zs) asks first, and this one opens only
// once that has been answered and no menu is open, on the title screen or in a game (never on the room's own map).
// The hook is RSQCT_FirstRun's: a StaticEventHandler's UiTick runs in every game state, the title screen included.
class RSQCT_TrainAsk : StaticEventHandler
{
	const WAIT = 35;
	const ASKED = "rsqct_train_asked";
	ui int mTics;
	ui bool mDone;

	// THE OFFERS COME AGAIN ONCE (owner 2026-12-14 09:21: the new Tutorial and RSQ Controls must be offered on the first load
	// with them, also to a player who answered the old questions): rsqct_offer_gen (Controls/CVARINFO.txt, saved) below
	// OFFER_GEN puts both questions back to "not asked" (the layout's to -1: asked, not told, his own buttons are kept
	// unless he says Yes) and wakes the layout's screen, which had already stood down this session.
	const OFFER_GEN = 2;
	ui bool mGenSeen;

	override void UiTick()
	{
		if (!mGenSeen)
		{
			mGenSeen = true;
			let g = CVar.FindCVar("rsqct_offer_gen");
			if (g && g.GetInt() < OFFER_GEN)
			{
				g.SetInt(OFFER_GEN);
				let t = CVar.FindCVar(ASKED);
				if (t) t.SetInt(0);
				let l = CVar.FindCVar("rsqct_layout_asked");
				if (l && l.GetInt() != 0) l.SetInt(-1);
				let fr = RSQCT_FirstRun.Get();
				if (fr) { fr.mDone = false; fr.mTics = 0; }
				mDone = false; mTics = 0;
			}
		}
		if (mDone) return;
		let cv = CVar.FindCVar(ASKED);
		if (!cv || cv.GetInt() != 0) { mDone = true; return; }
		// RSQoopaControls' question first (it is open, or still to come)
		let lay = CVar.FindCVar("rsqct_layout_asked");
		if (lay && lay.GetInt() != OptionMenuItemRSQCTStdControls.LAYOUT_ID) return;
		// ...then the VR HUD's (hudset.zs)
		let hud = CVar.FindCVar("rsqct_hud_asked");
		if (hud && hud.GetInt() == 0) return;
		if (++mTics < WAIT) return;
		if (gamestate != GS_DEMOSCREEN && gamestate != GS_TITLELEVEL && gamestate != GS_LEVEL) return;
		if (gamestate == GS_LEVEL && level.MapName ~== RSQCT_Classes.MAPNAME) { cv.SetInt(1); mDone = true; return; }
		if (Menu.GetCurrentMenu()) { mTics = WAIT - 10; return; }   // a menu is open: a moment after it closes
		mDone = true;
		cv.SetInt(1);
		Menu.SetMenu('RSQCT_TrainAsk');
	}
}

// the question's two rows: RSQCTTrainAnswer "Yes ...", 1  and  RSQCTTrainAnswer "No ...", 0  (RSQ Controls' MENUDEF).
// Yes runs "map RSQCLASS" as How To Play's PLAY THE TRAINING row does (RSQCT_HowToMenu.RunTraining: the engine's own
// OptionMenuItemSafeCommand, the one item allowed to run a console command from outside its own menu's rows), then every
// menu closes.
class OptionMenuItemRSQCTTrainAnswer : OptionMenuItemSubmenu
{
	bool mYes;

	OptionMenuItemRSQCTTrainAnswer Init(String label, int yes)
	{
		Super.Init(label, 'None');
		mYes = yes != 0;
		return self;
	}

	override bool Activate()
	{
		if (mYes)
		{
			Menu.MenuSound("menu/choose");
			let c = new("OptionMenuItemSafeCommand");
			c.Init("PLAY THE TUTORIAL", "map " .. RSQCT_Classes.MAPNAME);
			c.MenuEvent(Menu.MKEY_MBYes, false);
		}
		else Menu.MenuSound("menu/backup");
		for (int i = 0; i < 16; i++)
		{
			let m = Menu.GetCurrentMenu();
			if (!m) break;
			m.Close();
		}
		return true;
	}
}

// THE TUTORIAL'S ROW in Options > Radiant Silvergun Options (2026-12-14, owner's note 4: "He exited to the main menu and
// couldn't get back into the room. A way back in is needed: menu row, F1, or similar"). The engine's own SafeCommand: the
// yes / no it asks ("$SAFEMESSAGE": the game you are in is left), then "map RSQCLASS". Its own class only so How To
// Play's row can find it (by the name "RSQCTTutorial") and put it under Controls; Radiant Silvergun Options would sort it
// last otherwise (rsmenu Arrange: a row that opens no page it knows goes to the end).
// 2026-12-14b (the owner's note 15: "a row like 'Go to Training Room'"): labelled so in MENUDEF, put FIRST in Radiant
// Silvergun Options by How To Play's row (howto.zs OptionMenuItemRSQCTHowToLink.Ticker), and drawn in gold.
class OptionMenuItemRSQCTTutorial : OptionMenuItemSafeCommand
{
	OptionMenuItemRSQCTTutorial Init(String label)
	{
		Super.Init(label, "map " .. RSQCT_Classes.MAPNAME);
		return self;
	}

	// One press starts it (owner 2026-12-14 09:21: the row "does not change levels to anything": the engine's yes / no box
	// stood between the press and the map, and a Quest stick closes that box unanswered). The command is run as the
	// first-load question's Yes runs it, then every menu closes.
	override bool Activate()
	{
		Menu.MenuSound("menu/choose");
		Super.MenuEvent(Menu.MKEY_MBYes, false);
		for (int i = 0; i < 16; i++)
		{
			let m = Menu.GetCurrentMenu();
			if (!m) break;
			m.Close();
		}
		return true;
	}

	override int Draw(OptionMenuDescriptor desc, int y, int indent, bool selected)
	{
		drawLabel(indent, y, selected ? OptionMenuSettings.mFontColorSelection : Font.CR_GOLD);
		return indent;
	}
}

// THE BIG QUESTION SCREENS (2026-12-14b, the owner's playtest note 16: "can't read shit when you ask about controls"):
// RSQ Controls' two first-launch screens, OptionMenu "RSQCT_FirstRun" (RSQoopaControls) and "RSQCT_TrainAsk" (the
// Tutorial), drawn big: the title in the big font, every StaticText row a line of large text, and each answer row a wide
// plate, the selected one lit gold. The rows are still the MENUDEF's own (their Activate does the work); Up / Down /
// Enter / Back are the option menu's, a pointer (a VR controller's laser, a mouse) selects a plate and a click presses it.
// On RSQCT_FirstRun the screen may TELL rather than ask (RSQCT_FirstRun.Tells, howto.zs: a fresh config): its own words
// then, and the first input of any kind writes RSQoopaControls (RSQCT_FirstRun.ApplyNow: only inside a menu's input or
// event call may a key be bound).
class RSQCT_BigAsk : OptionMenu
{
	const VW = 640;
	const VH = 400;
	const BODY_K = 1.6;      // the body's lines: Doom's small font, x 1.6 of a 640 x 400 screen (twice the option rows)
	const ROW_K = 2.0;       // the answer plates' words
	const ROW_W = 560;
	const ROW_H = 34;
	const ROW_GAP = 10;
	double s, ox, oy;

	static const String TELL[] = {
		"YOUR BUTTONS ARE NOW THE SERIES LAYOUT,",
		"RSQOOPACONTROLS (AND YOU CROUCH BY CROUCHING).",
		"THE LAYOUT: F1 > HOW TO PLAY > CONTROLS.",
		" ",
		"PICK YOUR MAIN HAND BELOW, OR NO FOR YOUR OWN BUTTONS.",
		"LATER: OPTIONS > RADIANT SILVERGUN OPTIONS",
		"> CONTROLS (RIGHT HAND / LEFT HAND / MY OWN)." };

	bool IsFirstRun() { return mDesc && mDesc.mMenuName == 'RSQCT_FirstRun'; }
	bool Telling() { return IsFirstRun() && RSQCT_FirstRun.Tells(); }

	void Frame()
	{
		double w = Screen.GetWidth(), h = Screen.GetHeight();
		s = min(w / VW, h / VH);
		ox = (w - VW * s) / 2;
		oy = (h - VH * s) / 2;
	}

	// one line, centred at y (virtual), shrunk to fit the screen's width
	void Line(Font f, int col, double y, String t, double k)
	{
		double tw = f.StringWidth(t) * k;
		if (tw > VW - 40) { k *= (VW - 40) / tw; tw = VW - 40; }
		Screen.DrawText(f, col, ox + (VW - tw) / 2 * s, oy + y * s, t, DTA_ScaleX, s * k, DTA_ScaleY, s * k);
	}

	// the body's lines and the plates, as drawn: the plates' items and their tops (virtual y)
	void Layout(out Array<int> rows, out Array<double> tops, out double bodyTop)
	{
		rows.Clear(); tops.Clear();
		int lines = 0;
		if (Telling()) lines = TELL.Size();
		else for (int i = 0; i < mDesc.mItems.Size(); i++) if (mDesc.mItems[i] is "OptionMenuItemStaticText") lines++;
		for (int i = 0; i < mDesc.mItems.Size(); i++) if (mDesc.mItems[i].Selectable()) rows.Push(i);
		double lh = smallfont.GetHeight() * BODY_K * 1.25;
		double tall = lines * lh + 16 + rows.Size() * (ROW_H + ROW_GAP);
		bodyTop = max(78.0, (VH + 70 - tall) / 2);
		double y = bodyTop + lines * lh + 16;
		for (int r = 0; r < rows.Size(); r++) { tops.Push(y); y += ROW_H + ROW_GAP; }
	}

	override void Drawer()
	{
		Frame();
		Screen.Clear(0, 0, Screen.GetWidth(), Screen.GetHeight(), Color(10, 10, 10));   // (solid: Screen.Dim reads much darker under Brutal Doom, howto.zs Box)
		String title = Telling() ? "RSQOOPACONTROLS ARE ON" : StringTable.Localize(mDesc.mTitle);
		Line(bigfont, Font.CR_GOLD, 24, title.MakeUpper(), 1.5);
		Array<int> rows;
		Array<double> tops;
		double y;
		Layout(rows, tops, y);
		double lh = smallfont.GetHeight() * BODY_K * 1.25;
		if (Telling()) for (int i = 0; i < TELL.Size(); i++) { Line(smallfont, Font.CR_WHITE, y, TELL[i], BODY_K); y += lh; }
		else for (int i = 0; i < mDesc.mItems.Size(); i++)
		{
			let it = mDesc.mItems[i];
			if (!(it is "OptionMenuItemStaticText")) continue;
			String t = StringTable.Localize(it.mLabel);
			Line(smallfont, Font.CR_WHITE, y, t.MakeUpper(), BODY_K);
			y += lh;
		}
		for (int r = 0; r < rows.Size(); r++)
		{
			let it = mDesc.mItems[rows[r]];
			bool on = rows[r] == mDesc.mSelectedItem;
			double x0 = (VW - ROW_W) / 2;
			int bx = int(ox + x0 * s), by = int(oy + tops[r] * s), bw = int(ROW_W * s), bh = int(ROW_H * s);
			Screen.Clear(bx, by, bx + bw, by + bh, on ? Color(255, 208, 48) : Color(70, 70, 70));
			int e = max(2, int(2 * s));
			Screen.Clear(bx + e, by + e, bx + bw - e, by + bh - e, on ? Color(110, 80, 10) : Color(28, 28, 28));
			String t = StringTable.Localize(it.mLabel);
			if (Telling() && it is "OptionMenuItemRSQCTAnswer")
			{
				// (a plate for each hand, owner 2026-12-15 03:22)
				int ans = OptionMenuItemRSQCTAnswer(it).mAns;
				t = ans == 2 ? "OK: RSQ CONTROLS, LEFT-HANDED" : (ans == 1 ? "OK: RSQ CONTROLS, RIGHT-HANDED" : "NO: MY OWN BUTTONS BACK");
			}
			Line(smallfont, on ? Font.CR_GOLD : Font.CR_WHITE, tops[r] + (ROW_H - smallfont.GetHeight() * ROW_K) / 2, t.MakeUpper(), ROW_K);
		}
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (IsFirstRun()) RSQCT_FirstRun.ApplyNow();
		return Super.MenuEvent(mkey, fromcontroller);
	}

	override bool MouseEvent(int type, int x, int y)
	{
		if (IsFirstRun()) RSQCT_FirstRun.ApplyNow();
		Frame();
		double vx = (x - ox) / s, vy = (y - oy) / s;
		Array<int> rows;
		Array<double> tops;
		double bt;
		Layout(rows, tops, bt);
		for (int r = 0; r < rows.Size(); r++)
		{
			if (vx < (VW - ROW_W) / 2 || vx > (VW + ROW_W) / 2 || vy < tops[r] || vy > tops[r] + ROW_H) continue;
			if (mDesc.mSelectedItem != rows[r]) { mDesc.mSelectedItem = rows[r]; MenuSound("menu/cursor"); }
			if (type == MOUSE_Release) mDesc.mItems[rows[r]].Activate();
			return true;
		}
		return true;
	}
}
