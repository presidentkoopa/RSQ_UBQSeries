// ============================================================================
// RSQ_Miniboss -- two menu rows of its own (2026-11-16 bug check E: MB7, MB8, NEW-MB-B). The series' shared rows are in
// rsmenu.zs (generated from tools/rsmenu: not edited here).
// ============================================================================

// SLOW DEPTH (rsqmb_slow_depth): 0 or below is RSQ SlowMo's own depth (rsm_depth; handler.zs Refresh treats dp <= 0 so), shown
// in words; above it, 5..90 in steps of 5 on the step grid. A plain Slider from -1 stepped -1, 4, 9 ... 89, 90 (4 read as 5).
// The saved default -1 is left as it ships: it reads "SlowMo's" and the first step right is 5.
class OptionMenuItemRSQMBDepthSlider : OptionMenuItemSlider
{
	String mZero;

	OptionMenuItemRSQMBDepthSlider Init(String label, Name command, double min, double max, double step, int showval, String zero)
	{
		Super.Init(label, command, min, max, step, showval);
		mZero = zero;
		return self;
	}

	override int Draw(OptionMenuDescriptor desc, int y, int indent, bool selected)
	{
		if (GetSliderValue() > 0) return Super.Draw(desc, y, indent, selected);
		drawLabel(indent, y, selected ? OptionMenuSettings.mFontColorSelection : OptionMenuSettings.mFontColor, IsGrayed());
		drawValue(indent, y, OptionMenuSettings.mFontColorValue, mZero, IsGrayed());
		return indent;
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (mkey != Menu.MKEY_Left && mkey != Menu.MKEY_Right) return Super.MenuEvent(mkey, fromcontroller);
		double st = max(1.0, mStep);
		double v = round(max(0.0, GetSliderValue()) / st) * st;
		v += (mkey == Menu.MKEY_Right) ? st : -st;
		SetSliderValue(clamp(v, max(0.0, mMin), mMax));
		Menu.MenuSound("menu/change");
		return true;
	}

}

// GRAVES RADIUS (rsqmb_bf_graves_radius): used only by the two "Within Radius" modes (bossfight.zs Graves: mode 1 or 3), and only
// with Graves Rise on: greyed otherwise.
class OptionMenuItemRSQMBGraveRadius : OptionMenuItemSlider
{
	OptionMenuItemRSQMBGraveRadius Init(String label, Name command, double min, double max, double step, int showval)
	{
		Super.Init(label, command, min, max, step, showval);
		return self;
	}

	override bool IsGrayed()
	{
		let on = RSQMB_CvKeep.Find("rsqmb_bf_graves"), md = RSQMB_CvKeep.Find("rsqmb_bf_graves_mode");
		if (on && !on.GetBool()) return true;
		int m = md ? md.GetInt() : 0;
		return m != 1 && m != 3;
	}
}

// ---- 2026-12-07 (owner: "why don't the options work?") -------------------------------------------------------------

// A LINK TO ANOTHER MOD'S PAGE (LegenDoom Lite's own links, MENUDEF.ldlite via tools/gen_ldlite.py: DRLA, Final Doomer,
// Colourful Hell, Shades of Doom): a Submenu row that takes itself off the open page when the page it opens is not
// loaded, so no row opens nothing. A link to a page of such links counts as loaded only while one of them does.
// (Before: DRLA's and Final Doomer's were renamed to RSQMB_LDL* pages that never existed; the others opened only with
// their mod loaded.) Taken off as RSQMBGbLine takes itself off (rsmenu.zs): the menu ticks every row before it draws.
class OptionMenuItemRSQMBLinkIf : OptionMenuItemSubmenu
{
	OptionMenuItemRSQMBLinkIf Init(String label, Name command)
	{
		Super.Init(label, command);
		return self;
	}

	static bool Live(Name n, int depth = 0)
	{
		let d = MenuDescriptor.GetDescriptor(n);
		if (!d) return false;
		let od = OptionMenuDescriptor(d);
		if (!od || depth > 3) return true;
		// a page of links only (his two) is loaded while one of its links is; any other row it can select makes it a page
		// of its own. A page with nothing to select (its dead links already gone) is not.
		for (int i = 0; i < od.mItems.Size(); i++)
		{
			let l = OptionMenuItemRSQMBLinkIf(od.mItems[i]);
			if (!l) { if (od.mItems[i].Selectable()) return true; continue; }
			if (Live(l.mAction, depth + 1)) return true;
		}
		return false;
	}

	override void Ticker()
	{
		if (Live(mAction)) return;
		let m = OptionMenu(Menu.GetCurrentMenu());
		if (!m || !m.mDesc) return;
		let d = m.mDesc;
		for (int i = 0; i < d.mItems.Size(); i++)
		{
			if (d.mItems[i] != self) continue;
			d.mItems.Delete(i);
			if (d.mSelectedItem >= d.mItems.Size()) d.mSelectedItem = d.mItems.Size() - 1;
			else if (d.mSelectedItem > i) d.mSelectedItem--;
			return;
		}
	}
}

// LEGENDOOM LITE'S ROW on RSQ Boss's page: greyed, "Off: LegenDoom", and opening nothing while LegenDoom itself is
// loaded. Lite stands down then (ldlite.zs: no chooser is spawned), so not one of its settings does anything; the
// legendaries are LegenDoom's, set on its own page. The same test as RSQMB_LDL.LegenDoomHere (play scope there).
class OptionMenuItemRSQMBLDLiteLink : OptionMenuItemSubmenu
{
	OptionMenuItemRSQMBLDLiteLink Init(String label, Name command)
	{
		Super.Init(label, command);
		return self;
	}

	static bool LegenDoomHere()
	{
		if (RSQMB_CvKeep.Find("LD_legendarymonsters")) return true;
		Name n = 'LDPistol';
		class<Actor> c = n;
		return c != null;
	}

	override bool IsGrayed() { return LegenDoomHere(); }

	override int Draw(OptionMenuDescriptor desc, int y, int indent, bool selected)
	{
		if (!IsGrayed()) return Super.Draw(desc, y, indent, selected);
		drawLabel(indent, y, selected ? OptionMenuSettings.mFontColorSelection : mColor, true);
		drawValue(indent, y, OptionMenuSettings.mFontColorValue, "Off: LegenDoom", true);
		return indent;
	}

	override bool Activate()
	{
		if (!IsGrayed()) return Super.Activate();
		Menu.MenuSound("menu/invalid");
		return true;
	}
}
