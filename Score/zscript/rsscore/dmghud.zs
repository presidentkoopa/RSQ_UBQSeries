// ============================================================================
// THE DMG READOUT (owner 2026-12-07, board A of the HUD mockup: "centred above the mugshot"). Two small lines just above
// the status bar's Doomguy face:
//
//   DMG X1.25        "DMG " in Score's white and the multiplier in Score's gold, RSQ Score's small font (RSSCFN2)
//   [====|-----] 22%  the crit bar: Score's own bar art (SCOREBG1 empty, SCOREBR1 fill), half Score's bar wide, the fill
//                    tinted cyan (Score's crit colour), a white tick at the starting chance, full at the cap; the chance
//                    itself at its right end in the same cyan (owner 10:06 addition)
//
// WHAT THE NUMBER IS: the total damage multiplier of the gun in the player's main hand now, read BY NAME from two mods that
// may each be absent:
//   RSQ Miniboss's power (RSQMB_Service "power", permille: the colour's x the comeback's; power.zs). Absent: x1.
//   BD22 VR Reloaded's legendary colour bonus of the gun in hand (RSLDP_Service "ld_scale", the gun's class: "" none,
//   "0.54" = +54%; ld_scale.zs). Absent, or no legendary on that gun: nothing. The two multiply (as ld_scale.zs says).
// Score's own crit is a chance, not a multiplier: it is the bar, not part of the number.
//
// THE STATES:
//   NORMAL    as above.
//   CHAIN     the fill brightens toward pale cyan as the chance climbs from its start to the cap; at the cap the % is bright.
//   COMEBACK  while Miniboss's comeback lasts (RSQMB_Service "power.comeback", tics left) the number is bright gold, and
//             it jumps (a pop that settles in a third of a second) when the comeback starts.
//   RESET     when Crit Boost puts the chance back (tracker critResetTic) the bar and the % flash red, then fade back.
//
// WHERE: centred on the face's x, its bottom just above the face, wherever the face is drawn (FaceSpot): BD22 VR
// Reloaded's VR Row (bd_sbartype 6, its bottomhud.zs Frame), RSQ Gun Bonsai VR's bottom row (its skin_a_hud.zs
// DrawBottom in its HudFrame: rsq_ui_inset, rsq_ui_hud_scale), or BD22's Brutal Simple bar (bd_sbartype 2, SBARINFO.rsq
// drawmugshot at 60,-46 / 8,-46, fullscreenoffsets forcescaled: the engine's clean scale it draws with). The same numbers those
// bars use, so it stays above the face at any screen shape. No face known (another status bar, or BD22's other HUD types):
// bottom centre. Always kept inside the series' safe area (rsq_ui_inset).
// Drawn in Score's virtual space (hud.zs Layout), so its size follows Score's Size like the rest of Score's HUD.
//
// Hidden with Score's HUD (rs_score_hide, a menu, the automap: hud.zs RenderOverlay draws it), while the player is dead
// (the face's row is gone), and by its own rows: Damage Readout (rs_score_dmg), Crit Bar (rs_score_dmg_crit: bar and %).
// UI SCOPE: reads only, writes nothing. Rig only, not headset-confirmed.
// ============================================================================

class RS_ScoreDmgReadout ui
{
	const BAR_W = 60.0;          // half Score's bar (hud.zs BARWIDTH 120), Score's virtual units
	const BAR_H = 6.0;           // SCOREBG1 / SCOREBR1's own height
	const GAP = 2.0;             // between the two lines, and above the face
	const PCT_GAP = 3.0;         // the bar's right end to the %
	const JUMP = 12;             // tics the comeback's jump takes to settle
	const RESET_HOLD = 0.3;      // seconds the reset's red holds, then fades over RESET_FADE
	const RESET_FADE = 0.45;

	int lastComeback, jumpTic;

	static RS_ScoreDmgReadout Make() { return new("RS_ScoreDmgReadout"); }

	void Draw(RS_ScoreTracker tr, int pln, double vw, double vh)
	{
		if (!Bool(pln, "rs_score_dmg", true)) return;
		curVw = vw; curVh = vh;
		let mo = players[pln].mo;
		if (!mo || mo.health <= 0) return;

		Font fnt = Font.GetFont("RSSCFN2");
		if (!fnt) fnt = smallfont;
		double W = Screen.GetWidth(), H = Screen.GetHeight();

		// ---- the number
		double mult = 1.0;
		int comeback = 0;
		let mb = RSSC_Lookup.Find("RSQMB_Service").Next();
		if (mb)
		{
			int p = mb.GetIntUI("power", "", 0, 0, mo);
			if (p > 0) mult = p / 1000.0;
			comeback = max(0, mb.GetIntUI("power.comeback", "", 0, 0, mo));
		}
		let gun = players[pln].ReadyWeapon;   // (not w: ZScript names ignore case, and W is the screen's width)
		if (gun)
		{
			let it = RSSC_Lookup.Find("RSLDP_Service");
			Service s;
			while (s = it.Next())
			{
				String ld = s.GetStringUI("ld_scale", gun.GetClassName(), 0, 0, null);
				if (ld != "") { mult *= 1.0 + max(0.0, ld.ToDouble()); break; }
			}
		}
		if (comeback > lastComeback) jumpTic = level.maptime;   // a comeback started (or started again)
		lastComeback = comeback;

		// ---- the crit chance (Score's own: tracker.zs CritChance, Crit Boost's start and cap, critboost.zs)
		bool critOn = Bool(pln, "rs_score_dmg_crit", true) && rs_score_crit_enabled;
		double c = tr.CritChance();
		double base = clamp(rs_score_crit_random_chance, 0.0, 1.0);
		double cap = clamp(rs_score_crit_boost_cap, 0.0, 1.0);
		if (cap < base) cap = base;
		if (cap <= 0.0) critOn = false;
		String pct = String.Format("%d%%", int(c * 100 + 0.5));

		// ---- the size of it, Score's virtual units
		String label = "DMG ";
		String num = String.Format("X%.2f", mult);
		double lineW = fnt.StringWidth(label .. num);
		double fh = fnt.GetHeight();
		double pctW = critOn ? fnt.StringWidth(pct) : 0.0;
		double rowW = critOn ? BAR_W + PCT_GAP + pctW : 0.0;
		double totalH = fh + (critOn ? GAP + BAR_H : 0.0);
		double totalW = max(lineW, rowW);

		// ---- where: centred on the face, its bottom just above it; else bottom centre. Kept in the safe area.
		double fx, ftop;
		bool face;
		[fx, ftop, face] = FaceSpot(pln, W, H);
		double f = clamp(SF("rsq_ui_inset", 0.04), 0.0, 0.3);
		double cx = fx * vw / W;
		double bottom = (face ? ftop : H * (1.0 - f)) * vh / H - GAP;
		double sl = W * f * vw / W, sr = W * (1.0 - f) * vw / W, st = H * f * vh / H;
		cx = clamp(cx, sl + totalW * 0.5, max(sl + totalW * 0.5, sr - totalW * 0.5));
		bottom = max(bottom, st + totalH);
		double top = bottom - totalH;

		// ---- line 1: DMG X1.25 (the number bright gold while the comeback lasts, and it jumps as it starts)
		double x = cx - lineW * 0.5;
		Screen.DrawText(fnt, Font.FindFontColor("RSScore_White"), x, top, label,
			DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true);
		double nx = x + fnt.StringWidth(label), nw = fnt.StringWidth(num);
		double jage = level.maptime - jumpTic;
		double pop = (jumpTic > 0 && jage >= 0 && jage < JUMP) ? 1.0 - jage / JUMP : 0.0;
		double k = 1.0 + 0.6 * pop * pop;
		Screen.DrawText(fnt, Font.FindFontColor(comeback > 0 ? "RSScore_GoldBright" : "RSScore_Gold"),
			nx + nw * 0.5 - nw * k * 0.5, top + fh * 0.5 - fh * k * 0.5 - 2.0 * pop, num,
			DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_ScaleX, k, DTA_ScaleY, k);

		if (!critOn) return;

		// ---- line 2: the crit bar and the %
		double bl = cx - rowW * 0.5;
		double by = bottom - BAR_H;
		double frac = clamp(c / cap, 0.0, 1.0);
		double climb = cap > base ? clamp((c - base) / (cap - base), 0.0, 1.0) : 1.0;
		double red = RedFlash(tr.critResetTic);
		bool atCap = c >= cap - 0.0005;

		// the empty bar, then the fill cropped to the chance (DTA_WindowRightF in the art's own texels, as hud.zs DrawClipped:
		// a clip rect or Screen.Dim does not reach the projected VR HUD)
		Bar("SCOREBG1", bl, by, 1.0, 1.0, 0, 0);
		int fill = Mix(Color(255, 64, 224, 240), Color(255, 160, 250, 255), climb);   // CHAIN: paler as it climbs
		Bar("SCOREBR1", bl, by, frac, 1.0, fill, 0);
		// RESET: the whole bar red, fading back
		if (red > 0.0)
		{
			Bar("SCOREBG1", bl, by, 1.0, red, Color(255, 255, 70, 50), 0);
			Bar("SCOREBR1", bl, by, frac, red, Color(255, 255, 70, 50), 0);
		}
		// the tick at the starting chance: one texel column of the fill art, white, a unit taller than the bar each side
		if (base > 0.0 && base < cap)
			Bar("SCOREBR1", bl, by, base / cap, 0.85, 0, 0xFFFFFF, true);

		// the %, the bar's cyan; bright at the cap; red with the bar on a reset
		double py = by + BAR_H * 0.5 - fh * 0.5;
		String pc = atCap ? "RSScore_CritMax" : "RSScore_Crit";
		Screen.DrawText(fnt, Font.FindFontColor(pc), bl + BAR_W + PCT_GAP, py, pct,
			DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true);
		if (red > 0.0)
			Screen.DrawText(fnt, Font.FindFontColor("RSScore_CritReset"), bl + BAR_W + PCT_GAP, py, pct,
				DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_Alpha, red);
	}

	// ---- the bar art, BAR_W x BAR_H at (x, y), cropped to [0, frac] of its width. tint: desaturated then multiplied
	// (0: drawn as it is); fill: a solid colour through the art's shape (the tick). tick: only one texel column at frac.
	double curVw, curVh;
	private void Bar(String texName, double x, double y, double frac, double alpha, int tint, int fill, bool tick = false)
	{
		if (frac <= 0.0 || alpha <= 0.0) return;
		TextureID tex = TexMan.CheckForTexture(texName, TexMan.Type_Any);
		if (!tex.IsValid()) return;
		Vector2 ts = TexMan.GetScaledSize(tex);
		if (ts.x <= 0) return;
		double vw = curVw, vh = curVh;
		double wl = 0.0, wr = clamp(frac, 0.0, 1.0) * ts.x;
		double dy = y, dh = BAR_H;
		if (tick)
		{
			wl = clamp(wr - 1.0, 0.0, ts.x - 2.0);
			wr = wl + 2.0;
			dy -= 1.0; dh += 2.0;
		}
		if (wr <= wl) return;
		if (fill)
			Screen.DrawTexture(tex, false, x, dy,
				DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true,
				DTA_DestWidthF, BAR_W, DTA_DestHeightF, dh, DTA_Alpha, alpha,
				DTA_WindowLeftF, wl, DTA_WindowRightF, wr, DTA_FillColor, fill);
		else if (tint)
			Screen.DrawTexture(tex, false, x, dy,
				DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true,
				DTA_DestWidthF, BAR_W, DTA_DestHeightF, dh, DTA_Alpha, alpha,
				DTA_WindowLeftF, wl, DTA_WindowRightF, wr, DTA_Desaturate, 255, DTA_Color, tint);
		else
			Screen.DrawTexture(tex, false, x, dy,
				DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true,
				DTA_DestWidthF, BAR_W, DTA_DestHeightF, dh, DTA_Alpha, alpha,
				DTA_WindowLeftF, wl, DTA_WindowRightF, wr);
	}

	// ---- the face: its centre x and its top, screen pixels; false when no face is known (FaceSpot's own notes above)
	static double, double, bool FaceSpot(int pln, double W, double H)
	{
		TextureID tex = StatusBar ? StatusBar.GetMugshot(5) : TexMan.CheckForTexture("STFST01", TexMan.Type_Any);
		Vector2 ts = (24, 29);   // STFST01's size
		if (tex.IsValid()) { Vector2 s = TexMan.GetScaledSize(tex); if (s.x > 0 && s.y > 0) ts = s; }

		// RSQ Gun Bonsai VR's bottom row (it draws whenever its skin and Bottom Row are on, BD22 or not)
		let gb = CVar.FindCVar("rsq_ui_bottom");
		let sk = CVar.FindCVar("rsq_ui_skin");
		if (gb && gb.GetBool() && (!sk || sk.GetInt() != 0))
		{
			double f = clamp(SF("rsq_ui_inset", 0.04), 0.0, 0.3);
			double gx, gy; bool ok;
			[gx, gy, ok] = RowFace(W, H, f, clamp(SF("rsq_ui_hud_scale", 1.5), 0.4, 2.5), ts);
			return gx, gy, ok;
		}
		let sb = CVar.GetCVar("bd_sbartype", players[pln]);
		if (!sb) return W * 0.5, 0, false;
		// BD22 VR Reloaded's VR Row (bottomhud.zs RSQ_BottomHud: its Frame is a fixed 4% inset, its units x1.5)
		if (sb.GetInt() == 6)
		{
			Name rn = "RSQ_BottomHud";
			class<Object> rc = rn;
			if (rc)
			{
				double rx, ry; bool rok;
				[rx, ry, rok] = RowFace(W, H, 0.04, 1.5, ts);
				return rx, ry, rok;
			}
			return W * 0.5, 0, false;
		}
		// BD22's Brutal Simple (SBARINFO.rsq, statusbar Fullscreen, fullscreenoffsets forcescaled): drawmugshot at 60,-46
		// in its AspectRatio "16:9" branch, else at 8,-46; x from the left edge, y from the bottom. forcescaled draws the
		// bar at the status bar's defaultScale (gzdoom qzd17.3 sbarinfo.cpp _Draw ForceHUDScale, shared_sbar.cpp GetHUDScale
		// returns it while forced; DrawGraphic multiplies the offsets and the size by it). "16:9" is the
		// screen's shape nearest 16:9 or 21:9 of the engine's list (sbarinfo_commands.cpp FindRatio; 17:10 maps to 16:10):
		// from halfway between 17:10 and 16:9 up.
		// The scale is the status bar's defaultScale (CleanXfac / CleanYfac as they were when the bar was made, which the
		// globals no longer are: the rig read 2 from them and drew at 3). Its texture offsets apply (DrawTexture without
		// DTA_TopLeft): STFST01's -5,-2 put the face 5 right and 2 down of the spot.
		if (sb.GetInt() == 2 && StatusBar)
		{
			Vector2 sc = StatusBar.defaultScale;
			if (sc.x <= 0 || sc.y <= 0) sc = (CleanXfac, CleanYfac);
			Vector2 fo = tex.IsValid() ? TexMan.GetScaledOffset(tex) : (-5, -2);
			double ar = W / max(1.0, H);
			double fx = ar >= (1.7 + 16.0 / 9.0) * 0.5 ? 60 : 8;
			return (fx - fo.x + ts.x * 0.5) * sc.x, H + (-46 - fo.y) * sc.y, true;
		}
		return W * 0.5, 0, false;
	}

	// the face in a bottom row drawn like Gun Bonsai VR's (and BD22 VR's copy of it): the screen less f each side, one unit
	// min(safe h / 540, safe w / 660) x scale; the face fitted in the box (centre - 17, H - 36, 34, 32), centred
	static double, double, bool RowFace(double W, double H, double f, double scale, Vector2 ts)
	{
		double sw = W * (1 - 2 * f), sh = H * (1 - 2 * f);
		double u = min(sh / 540.0, sw / 660.0) * scale;
		if (u <= 0) return W * 0.5, 0, false;
		double k = min(34.0 / ts.x, 32.0 / ts.y);
		double dh = ts.y * k;
		double rows = sh / u;
		return W * f + sw * 0.5, H * f + (rows - 36 + (32 - dh) * 0.5) * u, true;
	}

	// RESET: 1 for RESET_HOLD seconds from the reset's tic, then down to 0 over RESET_FADE
	private double RedFlash(int t)
	{
		if (t <= 0) return 0.0;
		double age = (level.maptime - t) / double(TICRATE);
		if (age < 0) return 0.0;
		if (age <= RESET_HOLD) return 1.0;
		double r = 1.0 - (age - RESET_HOLD) / RESET_FADE;
		return r > 0 ? r : 0.0;
	}

	static Color Mix(Color a, Color b, double t)
	{
		return Color(255, int(a.r + (b.r - a.r) * t), int(a.g + (b.g - a.g) * t), int(a.b + (b.b - a.b) * t));
	}
	static double SF(String n, double d) { let c = CVar.FindCVar(n); return c ? c.GetFloat() : d; }
	static bool Bool(int pln, String n, bool d) { let c = CVar.GetCVar(n, players[pln]); return c ? c.GetBool() : d; }
}
