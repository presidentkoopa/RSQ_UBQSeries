// THE VR HUD, IF HE WANTS IT (owner 2026-12-21 14:49, with a picture of his VR HUD Options page: "RSQ Controls needs to have
// these hud settings as part of RSQ Controls if the player opts in for them"). His eight values of the engine's own page
// Options > VR Options > VR HUD/Automap Options, the HUD half (QuestZDoom 17.3 wadsrc/static/menudef.txt, VRHUDOptions). Opt in:
// never written with the buttons, only by a yes of their own -- once on a screen after the buttons' (RSQCT_HudAsk), and any
// time on the row "VR HUD" of Radiant Silvergun Options, right under Controls, which also puts his own back.
//   LINES: name=value as OptionMenuItemRSQCTStdControls.SetCVar writes them. hud_scale -1 is the page's "Scale to
//     fullscreen", hud_althudscale 0 its "Use default scale" (OptionMenuItemScaleSlider: zero, then minus one).
//   THE SAVE: what each of the eight was, into rsqct_own_hud (CVARINFO.txt, nosave), whenever ours are put on over
//     something else; the format of rsqct_own_controls, "v1|name=value|".
//   These are engine settings: only a menu's own event call may set them (howto.zs, "THE CVARS"), so every write below is
//     reached from a MenuEvent or an Activate.
class RSQCT_HudSet ui
{
	const SAVED = "rsqct_own_hud";
	const TAG = "v1|";

	static const String LINES[] =
	{
		"vr_hud_scale=0.5",
		"hud_scale=-1",
		"hud_althudscale=0",
		"vr_hud_stereo=1.4",
		"vr_hud_distance=1",
		"vr_hud_rotate=10",
		"vr_hud_fixed_pitch=false",
		"vr_hud_fixed_roll=true"
	};

	// all eight are as ours now
	static bool IsOurs()
	{
		for (int i = 0; i < RSQCT_HudSet.LINES.Size(); i++) if (!OptionMenuItemRSQCTStdControls.CVarIs(RSQCT_HudSet.LINES[i])) return false;
		return true;
	}

	static bool HasSaved()
	{
		let cv = CVar.FindCVar(SAVED);
		return cv && cv.GetString().Left(TAG.Length()) == TAG;
	}

	static void UseOurs()
	{
		if (IsOurs()) return;
		let cv = CVar.FindCVar(SAVED);
		if (cv)
		{
			String s = TAG;
			for (int i = 0; i < RSQCT_HudSet.LINES.Size(); i++)
			{
				String name = RSQCT_HudSet.LINES[i].Left(RSQCT_HudSet.LINES[i].IndexOf("="));
				let c = CVar.FindCVar(name);
				if (c) s.AppendFormat("%s=%s|", name, c.GetString());
			}
			cv.SetString(s);
			Console.PrintfEx(PRINT_LOG, "RSQ Controls: your own VR HUD saved: %s", s);
		}
		for (int i = 0; i < RSQCT_HudSet.LINES.Size(); i++) OptionMenuItemRSQCTStdControls.SetCVar(RSQCT_HudSet.LINES[i]);
		Console.PrintfEx(PRINT_LOG, "RSQ Controls: VR HUD on");
	}

	// his own back; none saved (the eight were already so before he ever pressed the row): the engine's own defaults
	static void UseOwn()
	{
		if (HasSaved())
		{
			Array<String> parts;
			CVar.FindCVar(SAVED).GetString().Split(parts, "|");
			for (int i = 1; i < parts.Size(); i++) if (parts[i].IndexOf("=") > 0) OptionMenuItemRSQCTStdControls.SetCVar(parts[i]);
		}
		else for (int i = 0; i < RSQCT_HudSet.LINES.Size(); i++)
		{
			let c = CVar.FindCVar(RSQCT_HudSet.LINES[i].Left(RSQCT_HudSet.LINES[i].IndexOf("=")));
			if (c) c.ResetToDefault();
		}
		Console.PrintfEx(PRINT_LOG, "RSQ Controls: VR HUD off (%s)", HasSaved() ? "your own put back" : "QuestZDoom's defaults");
	}
}

// the row "VR HUD": which of the two is on, in the value color; one press and a yes switches. It keeps itself right under the
// Controls row (howto.zs' How To Play row puts that one second; rsmenu's Arrange sorts rows it does not know to the end each
// time the page opens), and keeps the cursor on the row it was on.
class OptionMenuItemRSQCTHudRow : OptionMenuItemSubmenu
{
	bool mOurs;
	int mTics;

	OptionMenuItemRSQCTHudRow Init(String label)
	{
		Super.Init(label, 'None');
		mOurs = RSQCT_HudSet.IsOurs();
		return self;
	}

	override int Draw(OptionMenuDescriptor desc, int y, int indent, bool selected)
	{
		drawLabel(indent, y, selected ? OptionMenuSettings.mFontColorSelection : OptionMenuSettings.mFontColor);
		drawValue(indent, y, OptionMenuSettings.mFontColorValue, mOurs ? "RSQ Controls" : "My Own", false, false);
		return indent;
	}

	override void Ticker()
	{
		if (mTics++ % 10 == 0) mOurs = RSQCT_HudSet.IsOurs();
		let m = OptionMenu(Menu.GetCurrentMenu());
		if (!m || !m.mDesc) return;
		let d = m.mDesc;
		int at = -1, sc = -1;
		for (int i = 0; i < d.mItems.Size(); i++)
		{
			if (d.mItems[i] == self) at = i;
			else if (d.mItems[i] is "OptionMenuItemRSQCTStdControls") sc = i;
		}
		if (at < 0 || sc < 0 || at == sc + 1) return;
		OptionMenuItem cur;
		if (d.mSelectedItem >= 0 && d.mSelectedItem < d.mItems.Size()) cur = d.mItems[d.mSelectedItem];
		d.mItems.Delete(at);
		// the gap it leaves: two blanks one under the other are one
		if (at > 0 && at < d.mItems.Size() && OptionMenuItemRSQCTHowToLink.IsBlank(d.mItems[at]) && OptionMenuItemRSQCTHowToLink.IsBlank(d.mItems[at - 1])) d.mItems.Delete(at);
		for (int i = 0; i < d.mItems.Size(); i++) if (d.mItems[i] is "OptionMenuItemRSQCTStdControls") { d.mItems.Insert(i + 1, self); break; }
		for (int i = 0; cur && i < d.mItems.Size(); i++) if (d.mItems[i] == cur) { d.mSelectedItem = i; break; }
	}

	override bool Activate()
	{
		mOurs = RSQCT_HudSet.IsOurs();
		String t = mOurs ? (RSQCT_HudSet.HasSaved() ? "Put your own VR HUD back?" : "Put the VR HUD back to QuestZDoom's defaults?") : "Set the VR HUD to RSQ Controls' size and place?\nYour own is saved first.";
		Menu.StartMessage(t, 0);
		return true;
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (mkey == Menu.MKEY_MBYes)
		{
			if (RSQCT_HudSet.IsOurs()) RSQCT_HudSet.UseOwn(); else RSQCT_HudSet.UseOurs();
			mOurs = RSQCT_HudSet.IsOurs();
			Menu.MenuSound("menu/choose");
			return true;
		}
		return Super.MenuEvent(mkey, fromcontroller);
	}
}

// THE QUESTION, once: after the buttons' screen (howto.zs RSQCT_FirstRun) and before the Tutorial's (trainask.zs waits for this
// one). No is the row first selected and Back is No: it is an opt in. Not asked where the eight are already so.
class RSQCT_HudAsk : StaticEventHandler
{
	const WAIT = 35;
	const ASKED = "rsqct_hud_asked";
	ui int mTics;
	ui bool mDone;

	override void UiTick()
	{
		if (mDone) return;
		let cv = CVar.FindCVar(ASKED);
		if (!cv || cv.GetInt() != 0) { mDone = true; return; }
		let lay = CVar.FindCVar("rsqct_layout_asked");
		if (lay && lay.GetInt() != OptionMenuItemRSQCTStdControls.LAYOUT_ID) return;
		if (++mTics < WAIT) return;
		if (gamestate != GS_DEMOSCREEN && gamestate != GS_TITLELEVEL && gamestate != GS_LEVEL) return;
		if (Menu.GetCurrentMenu()) { mTics = WAIT - 10; return; }
		mDone = true;
		cv.SetInt(1);
		if (!RSQCT_HudSet.IsOurs()) Menu.SetMenu('RSQCT_HudAsk');
	}
}

class OptionMenuItemRSQCTHudAnswer : OptionMenuItemSubmenu
{
	bool mYes;

	OptionMenuItemRSQCTHudAnswer Init(String label, int yes)
	{
		Super.Init(label, 'None');
		mYes = yes != 0;
		return self;
	}

	override bool Activate()
	{
		if (mYes) RSQCT_HudSet.UseOurs();
		Menu.MenuSound(mYes ? "menu/choose" : "menu/backup");
		let m = Menu.GetCurrentMenu();
		if (m) m.Close();
		return true;
	}
}
