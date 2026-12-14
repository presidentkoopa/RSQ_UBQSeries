// THE FIRST-LOAD QUESTION (design/TRAINING_CONCEPT.md "Ways in": "PLAY THE TUTORIAL? 10 MINUTES"; 2026-12-12, phase 2; the
// Training Room is the Tutorial since 2026-12-14).
// Once, the first time RSQ Controls loads: a yes / no screen (OptionMenu "RSQCT_TrainAsk", RSQ Controls' MENUDEF). Yes
// starts the map RSQTRAIN; No (or Back) changes nothing: the room is always one press away on F1's TUTORIAL tab and on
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

	override void UiTick()
	{
		if (mDone) return;
		let cv = CVar.FindCVar(ASKED);
		if (!cv || cv.GetInt() != 0) { mDone = true; return; }
		// RSQoopaControls' question first (it is open, or still to come)
		let lay = CVar.FindCVar("rsqct_layout_asked");
		if (lay && lay.GetInt() != OptionMenuItemRSQCTStdControls.LAYOUT_ID) return;
		if (++mTics < WAIT) return;
		if (gamestate != GS_DEMOSCREEN && gamestate != GS_TITLELEVEL && gamestate != GS_LEVEL) return;
		if (gamestate == GS_LEVEL && level.MapName ~== RSQCT_Training.MAPNAME) { cv.SetInt(1); mDone = true; return; }
		if (Menu.GetCurrentMenu()) { mTics = WAIT - 10; return; }   // a menu is open: a moment after it closes
		mDone = true;
		cv.SetInt(1);
		Menu.SetMenu('RSQCT_TrainAsk');
	}
}

// the question's two rows: RSQCTTrainAnswer "Yes ...", 1  and  RSQCTTrainAnswer "No ...", 0  (RSQ Controls' MENUDEF).
// Yes runs "map RSQTRAIN" as How To Play's PLAY THE TRAINING row does (RSQCT_HowToMenu.RunTraining: the engine's own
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
			c.Init("PLAY THE TUTORIAL", "map " .. RSQCT_Training.MAPNAME);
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
// yes / no it asks ("$SAFEMESSAGE": the game you are in is left), then "map RSQTRAIN". Its own class only so How To
// Play's row can find it (by the name "RSQCTTutorial") and put it under Controls; Radiant Silvergun Options would sort it
// last otherwise (rsmenu Arrange: a row that opens no page it knows goes to the end).
class OptionMenuItemRSQCTTutorial : OptionMenuItemSafeCommand
{
	OptionMenuItemRSQCTTutorial Init(String label)
	{
		Super.Init(label, "map " .. RSQCT_Training.MAPNAME);
		return self;
	}
}
