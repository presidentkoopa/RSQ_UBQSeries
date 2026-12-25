// A FRIEND'S STATUS SCREEN (2026-12-24, RSQ Companion's marine; the owner 02:55: "he will need his own GBOVR status screen that can
// be seen"; 08:40: "code that screen"). The Mockup's status screen with a friend's records in it (WeaponInfo rsqFriend) in place of
// the two hands: the same 960x540 box, colours, fonts and drawing kit (skin_a_menus.zs, draw.zs), and no picture of its own.
//   left     the friend: his own level (one for every N levels his guns gain, as yours), and every gun he has a record for
//   middle   the gun the cursor is on: picture, level, XP
// NO WORDS OF ITS OWN (the owner 08:48: "stop inventing dialogue"): every word is one the player's screen or Gun Bonsai already uses.
//   right    all its upgrades (14 rows; the player's own panels show 3)
//   bottom   what the cursor is on, in Gun Bonsai's words
// CONTROLS, those of the player's screen: up/down move, right or Enter go into the gun's upgrades, there left/right change a level
// and Enter switches it off or on; up from the first upgrade, or Back, goes to the guns; Back there closes. Enter on a gun with a level
// waiting closes this and opens its cards (Gun Bonsai's own, WeaponInfo StartLevelUp; the giver needs the game to run).
// RESPEC (2026-12-25): the row under a gun's last upgrade. Enter asks Yes / No first, as the player's own Respec does (growth.zs RespecFriend).
// OPENED BY RSQGB_Service "friend.screen" (PerPlayerStats RsqOpenFriend), which says whose guns and which one is in his hands.
// What it changes goes by the net event "rsqui-friend" (dispatch.zs), by the record's place in the player's list: a menu only reads.
class RSQUI_A_FriendMenu : RSQUI_Menu
{
	const ROWS_GUNS = 12;
	const GUNS_Y = 162;
	const ROWS_UPS = 14;
	const STEP = 18;

	Array<int> recs;        // the friend's records: their places in the player's list (PerPlayerStats weapons)
	int gun;                // which of them the cursor is on
	int upg;                // which upgrade of that gun
	bool inBag;             // the cursor is among the upgrades

	override void Init(Menu parent)
	{
		super.Init(parent);
		Gather();
		gun = 0;
		for (int i = 0; i < recs.Size(); i++) if (IsHeld(Rec(i))) gun = i;
	}

	void Gather()
	{
		recs.Clear();
		if (!data.stats) return;
		for (int i = 0; i < data.stats.weapons.Size(); i++)
		{
			let w = data.stats.weapons[i];
			if (w && w.rsqFriend && w.rsqFriendName == data.stats.rsqMenuFriend) recs.Push(i);
		}
	}

	TFLV_WeaponInfo Rec(int k)
	{
		if (!data.stats || k < 0 || k >= recs.Size() || recs[k] >= data.stats.weapons.Size()) return null;
		return data.stats.weapons[recs[k]];
	}
	bool IsHeld(TFLV_WeaponInfo w) { return w && w.wpn && data.stats && w.wpn == data.stats.rsqMenuHeld; }
	bool Waiting(TFLV_WeaponInfo w) { return w && w.wpn && !w.IsIgnored() && w.XP >= w.maxXP; }
	String GunName(TFLV_WeaponInfo w) { return w.wpn ? w.wpn.GetTag() : w.wpnClass; }
	int UpCount(TFLV_WeaponInfo w) { return w && w.upgrades ? w.upgrades.upgrades.Size() : 0; }

	override void Ticker()
	{
		super.Ticker();
		data.Read();
		if (!data.stats) { Close(); return; }
		Gather();
		gun = clamp(gun, 0, max(0, recs.Size() - 1));
		int n = UpCount(Rec(gun));
		if (n == 0) inBag = false;
		upg = clamp(upg, 0, n);                 // (n: the row under them, RESPEC)
	}

	void Send(int what)
	{
		if (gun < recs.Size()) EventHandler.SendNetworkEvent("rsqui-friend", what, recs[gun], upg);
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		let w = Rec(gun);
		int n = UpCount(w);
		switch (mkey)
		{
		case MKEY_Up:
		case MKEY_Down:
		{
			int d = mkey == MKEY_Up ? -1 : 1;
			if (inBag)
			{
				if (upg + d < 0) inBag = false;
				else upg = min(upg + d, n);
			}
			else if (recs.Size() > 0) { gun = (gun + d + recs.Size()) % recs.Size(); upg = 0; }
			MenuSound("rsqgb/menu/cursor");
			return true;
		}
		case MKEY_Left:
		case MKEY_Right:
			if (inBag && upg >= n) return true;
			if (inBag) Send(mkey == MKEY_Left ? 1 : 2);
			else if (mkey == MKEY_Right && n > 0) { inBag = true; upg = 0; }
			else return true;
			MenuSound("rsqgb/menu/cursor");
			return true;
		case MKEY_Enter:
			// (the button that is Use in the game is Enter in a menu: the press that opened this must not act in it)
			if (MenuTime() - openTic < 8) return true;
			if (inBag && upg >= n) { Menu.StartMessage(String.Format("RESPEC: %s?", GunName(w)), 0); return true; }
			if (inBag) { Send(0); MenuSound("rsqgb/menu/toggle"); }
			else if (Waiting(w)) { Send(3); MenuSound("rsqgb/menu/choose"); Close(); }
			else if (n > 0) { inBag = true; upg = 0; MenuSound("rsqgb/menu/cursor"); }
			return true;
		case MKEY_MBYes:
			if (inBag && upg >= n) { Send(4); inBag = false; MenuSound("rsqgb/menu/choose"); }
			return true;
		case MKEY_Back:
			if (inBag) { inBag = false; MenuSound("rsqgb/menu/cursor"); return true; }
			break;
		}
		return super.MenuEvent(mkey, fromcontroller);
	}

	// ---- drawing: the Mockup's own places (skin_a_menus.zs RSQUI_A_StatusMenu) ----
	void Label(String s, double x, double capTop, double capH, Color c, int align = 0) { pen.Cap(pen.fOrb, capH / 0.72, s, x, capTop, c, align); }
	void Body(String s, double x, double capTop, double size, Color c, int align = 0) { pen.Cap(pen.fTerm, size, s, x, capTop, c, align); }
	// as Body, made smaller until it fits in w
	void Fit(String s, double x, double capTop, double size, double w, Color c)
	{
		double have = pen.Width(pen.fTerm, size, s);
		if (have > w) size *= w / have;
		Body(s, x, capTop, size, c);
	}
	void RowGlow(double x, double y, double w, Color edge)
	{
		pen.Rect(x, y - 2, w, STEP - 1, 0xFFFFFFFF, 0.10 + 0.08 * Pulse());
		pen.Frame(x, y - 2, w, STEP - 1, 1, edge, 0.9);
	}

	override void Drawer()
	{
		if (!data.stats) return;
		pen.FitBox(960, 540);
		pen.Rect(75, 54, 809, 423, RSQUI_A_Look.NAVY, 0.90);
		pen.Frame(75, 54, 809, 423, 2, RSQUI_A_Look.EDGE);
		pen.Rect(77, 56, 805, 30, RSQUI_A_Look.BAND, 0.95);
		Label(data.stats.rsqMenuFriend.MakeUpper(), 85, 64, 11, RSQUI_A_Look.STEEL);
		Label("STATUS", 874, 64, 11, RSQUI_A_Look.STEEL, 2);
		DrawFriend();
		DrawGun(Rec(gun));
		DrawUpgrades(Rec(gun));
		DrawWords(Rec(gun));
	}

	// left: the friend, and his guns
	void DrawFriend()
	{
		pen.Rect(84, 87, 267, 297, RSQUI_A_Look.BLUE_FILL, 0.95);
		pen.Neon(84, 87, 267, 297, RSQUI_A_Look.BLUE_EDGE, 2, inBag ? 0.3 : 0.5);
		int sum = 0, per = TFLV_WeaponInfo.RSQ_PlayerLevels();
		for (int i = 0; i < recs.Size(); i++) { let w = Rec(i); if (w) sum += int(w.level); }
		Body("Level", 95, 100, 16, RSQUI_A_Look.WHITE);
		Body(String.Format("%d", sum / per), 343, 100, 16, RSQUI_A_Look.WHITE, 2);
		Body("XP", 95, 121, 16, RSQUI_A_Look.WHITE);
		Body(String.Format("%d / %d", sum % per, per), 343, 121, 16, RSQUI_A_Look.XP_GREEN, 2);
		pen.Rect(94, 139, 249, 4, RSQUI_A_Look.TRACK, 1.0);
		pen.Rect(94, 139, 249 * clamp(double(sum % per) / per, 0, 1), 4, RSQUI_A_Look.BLUE_EDGE, 1.0);
		pen.Rect(94, 150, 249, 1, RSQUI_A_Look.BLUE_DIM, 1.0);
		if (recs.Size() == 0) return;
		int first = gun >= ROWS_GUNS ? gun - ROWS_GUNS + 1 : 0;
		for (int i = first; i < recs.Size() && i < first + ROWS_GUNS; i++)
		{
			let w = Rec(i);
			if (!w) continue;
			double y = GUNS_Y + (i - first) * STEP;
			if (i == gun)
			{
				if (!inBag) RowGlow(94, y, 249, RSQUI_A_Look.BLUE_EDGE);
				else pen.Rect(94, y - 2, 249, STEP - 1, 0xFFFFFFFF, 0.08);
			}
			if (IsHeld(w)) pen.Rect(98, y + 4, 5, 5, RSQUI_A_Look.XP_GREEN, 1.0);
			bool up = Waiting(w);
			Fit(GunName(w), 109, y, 16, up ? 150 : 180, up ? RSQUI_A_Look.GOLD : RSQUI_A_Look.WHITE);
			Body(w.IsIgnored() ? "-" : up ? "LEVEL UP" : String.Format("LV %d", w.level), 338, y, 16, up ? RSQUI_A_Look.GOLD : RSQUI_A_Look.WHITE, 2);
		}
		if (first > 0) Body("↑", 345, GUNS_Y - 5, 12, RSQUI_A_Look.GREY, 2);
		if (first + ROWS_GUNS < recs.Size()) Body("↓", 345, GUNS_Y + (ROWS_GUNS - 1) * STEP + 6, 12, RSQUI_A_Look.GREY, 2);
	}

	// middle: the gun the cursor is on
	void DrawGun(TFLV_WeaponInfo w)
	{
		Color edge = RSQUI_A_Look.MAIN_EDGE;
		pen.Rect(352, 80, 214, 304, RSQUI_A_Look.CARD_DARK, 0.92);
		pen.Rect(363, 89, 198, 86, RSQUI_A_Look.PIC_DARK, 1.0);
		pen.Rect(363, 89, 198, 30, 0xFF14203A, 0.9);
		if (w && w.wpn && !pen.Picture(RSQUI_GunPic.Get(w.wpn), 372, 100, 180, 70)) Body("?", 462, 120, 24, RSQUI_A_Look.DIMGREY, 1);
		pen.Neon(361, 87, 202, 90, edge, 2, 0.4);
		pen.Frame(364, 90, 196, 84, 1, edge, 0.45);
		if (!w) { Body("(empty hand)", 363, 190, 16, RSQUI_A_Look.DIMGREY); return; }
		if (IsHeld(w)) Label("MAIN", 365, 90, 9, edge);

		Fit(GunName(w), 363, 184, 20.5, 198, RSQUI_A_Look.WHITE);
		if (w.IsIgnored()) { pen.Cap(pen.fPix, 13, "LV -", 363, 208, RSQUI_A_Look.MAIN_LV); return; }
		bool up = Waiting(w);
		double need = max(1.0, double(w.maxXP)), got = floor(w.XP);
		pen.Cap(pen.fPix, 13, String.Format("LV %d", w.level), 363, 208, RSQUI_A_Look.MAIN_LV);
		Body(String.Format("%d/%d", int(got), int(need)), 561, 212, 16.5, up ? RSQUI_A_Look.GOLD : RSQUI_A_Look.XP_GREEN, 2);
		pen.Rect(363, 232, 198, 4, RSQUI_A_Look.TRACK, 1.0);
		pen.Rect(363, 232, 198 * clamp(got / need, 0, 1), 4, up ? RSQUI_A_Look.GOLD : RSQUI_A_Look.XP_GREEN, 1.0);
	}

	// right: all its upgrades (as RSQUI_A_StatusMenu DrawList)
	void DrawUpgrades(TFLV_WeaponInfo w)
	{
		pen.Rect(565, 87, 310, 297, RSQUI_A_Look.PURP_FILL, 0.95);
		pen.Neon(565, 87, 310, 297, RSQUI_A_Look.PURP_EDGE, 2, inBag ? 0.7 : 0.35);
		Label("WEAPON STATUS", 575, 95, 10, RSQUI_A_Look.LAVENDER);
		int n = UpCount(w);
		if (n == 0) { Body("(no upgrades yet)", 578, 113, 16, RSQUI_A_Look.GREY); return; }
		let bag = w.upgrades;
		if (bag.rsqBonus > 0) Label(String.Format("+%d OVERCHARGE", bag.rsqBonus), 864, 96, 8, RSQUI_A_Look.OVERCHG, 2);
		double x = 576, wide = 290;
		int first = (inBag && upg >= ROWS_UPS) ? upg - ROWS_UPS + 1 : 0;
		for (int i = first; i < n && i < first + ROWS_UPS; i++)
		{
			let up = bag.upgrades[i];
			double y = 114 + (i - first) * STEP;
			if (inBag && i == upg) RowGlow(x - 4, y, wide, RSQUI_A_Look.PURP_EDGE);
			String nm = RSQUI_Pen.Plain(up.GetName());
			if (!up.enabled) nm = "[OFF] " .. nm;
			Fit(nm, x + 2, y, 16, 225, up.enabled ? RSQUI_A_Look.WHITE : RSQUI_A_Look.DIMGREY);
			uint tl = bag.TunedOf(i);
			String lv = tl == up.max_level ? String.Format("%d", tl) : String.Format("%d/%d", tl, up.max_level);
			bool oc = up.enabled && up.level > tl;
			Body(lv, x + wide - (oc ? 40 : 12), y, 16, up.enabled ? RSQUI_A_Look.GOLD : RSQUI_A_Look.DIMGREY, 2);
			if (oc) Body(String.Format("+%d", up.level - tl), x + wide - 12, y, 16, RSQUI_A_Look.OVERCHG, 2);
		}
		if (first > 0) Body("↑", x + wide - 2, 109, 12, RSQUI_A_Look.GREY, 2);
		if (n - first < ROWS_UPS)
		{
			double y = 114 + (n - first) * STEP;
			if (inBag && upg >= n) RowGlow(x - 4, y, wide, RSQUI_A_Look.PURP_EDGE);
			Body("RESPEC", x + 2, y, 16, RSQUI_A_Look.LAVENDER);
		}
		if (first + ROWS_UPS <= n) Body("↓", x + wide - 2, 114 + (ROWS_UPS - 1) * STEP + 6, 12, RSQUI_A_Look.GREY, 2);
	}

	// bottom: what the cursor is on, and what the button does there
	void DrawWords(TFLV_WeaponInfo w)
	{
		pen.Rect(84, 390, 791, 86, RSQUI_A_Look.DESC_FILL, 0.96);
		pen.Frame(84, 390, 791, 86, 1, RSQUI_A_Look.DESC_EDGE);
		Label("DESCRIPTION", 94, 396, 10, RSQUI_A_Look.MAGENTA);
		int n = UpCount(w);
		String d = "";
		if (inBag && upg < n)
		{
			let up = w.upgrades.upgrades[upg];
			d = up.GetDesc();
			String tt = up.GetTooltip(up.level);
			if (tt != "") d = d .. "\n" .. tt;
		}
		// (Gun Bonsai's own line for a gun with a level waiting; else what the player's screen says of a gun: its name and class)
		else if (Waiting(w)) d = w.RsqSay(String.Format(StringTable.Localize("$TFLV_MSG_WEAPON_LEVELUP_READY"), w.RsqTag()));
		else if (w && w.wpn) d = String.Format("%s (%s)", GunName(w), w.wpn.GetClassName());
		if (d != "") pen.Para(pen.fTerm, 15.6, d, 96, 413 - pen.CapTop(pen.fTerm, 15.6), 770, 17, RSQUI_A_Look.GREY, 2);
		if (inBag && upg >= n) Body("↵ RESPEC", 94, 453, 15.6, RSQUI_A_Look.WHITE);
		else if (inBag)
		{
			Body("↵ Toggle upgrade", 94, 453, 15.6, RSQUI_A_Look.WHITE);
			Body("←→ Adjust upgrade level", 290, 453, 15.6, RSQUI_A_Look.WHITE);
		}
		else if (w)
		{
			if (Waiting(w)) Body("↵ LEVEL UP!", 94, 453, 15.6, RSQUI_A_Look.GOLD);
			else if (n > 0) Body("↵ Abilities", 94, 453, 15.6, RSQUI_A_Look.WHITE);
			Body("↑↓ Select gun", 290, 453, 15.6, RSQUI_A_Look.WHITE);
			if (Waiting(w) && n > 0) Body("→ Abilities", 480, 453, 15.6, RSQUI_A_Look.WHITE);
		}
	}
}
