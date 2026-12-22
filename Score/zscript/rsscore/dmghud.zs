// ============================================================================
// THE DMG READOUT (owner 2026-12-07, board A of the HUD mockup: "centred above the mugshot"). Two small lines just above
// the status bar's Doomguy face:
//
//   DMG: X1.25       "DMG: " in Score's white and the multiplier in Score's gold, RSQ Score's small font (RSSCFN2)
//   CRIT: 22%        "CRIT: " in white and the crit chance in cyan (Score's crit colour). Numbers only, no bar (owner
//                    10:37: "just DMG: and CRIT: ... we have bars at the top, just do number readout")
//
// WHAT THE NUMBER IS: the total damage multiplier of the gun in the player's main hand now (and, after a slash, the off
// hand's gun when its number differs: 2026-12-19), read BY NAME from two mods that may each be absent:
//   RSQ Miniboss's power (RSQMB_Service "power", permille: the colour's x the comeback's; power.zs). Absent: x1.
//   BD22 VR Reloaded's legendary colour bonus of the gun in hand (RSLDP_Service "ld_scale", the gun's class: "" none,
//   "0.54" = +54%; ld_scale.zs). Absent, or no legendary on that gun: nothing. The two multiply (as ld_scale.zs says).
// Score's own crit is a chance, not a multiplier: it is its own line, not part of the number.
//
// THE STATES:
//   NORMAL    as above.
//   CHAIN     the chance climbs as kills chain and head shots land; at the cap it is bright.
//   COMEBACK  while Miniboss's comeback lasts (RSQMB_Service "power.comeback", tics left) the number is bright gold, and
//             it pops (growing right and up from its own corner, settling in a third of a second) when the comeback starts.
//   RESET     when Crit Boost puts the chance back (tracker critResetTic) the % flashes red, then fades back.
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
// (the face's row is gone), and by its own rows: Damage Readout (rs_score_dmg), Crit Readout (rs_score_dmg_crit: the CRIT: line).
// UI SCOPE: reads only, writes nothing.
// ============================================================================

class RS_ScoreDmgReadout ui
{
	const GAP = 2.0;             // between the two lines, and above the face
	const JUMP = 12;             // tics the comeback's jump takes to settle
	const RESET_HOLD = 0.3;      // seconds the reset's red holds, then fades over RESET_FADE
	const RESET_FADE = 0.45;

	int lastComeback, jumpTic;
	int topPx, drawnTic;      // where it was last drawn (its top, screen px) and when: RS_ScoreService "hud.dmg.top"

	static RS_ScoreDmgReadout Make() { return new("RS_ScoreDmgReadout"); }

	// WORKED OUT ONCE A TIC, DRAWN EVERY FRAME (structure lane, 2026-12-21): the numbers, their words and widths, the face's
	// place and every animation here run on the tic clock, so nothing in this readout can differ between two frames of one
	// tic. Reckon works it all out on the first frame of a tic (or when the screen or Score's Size changes); Draw only draws.
	// (12-22: with nothing moving in it, the comeback's pop or the reset's red, every REST tics; a gun change at once.)
	const REST = 5;
	transient Weapon rGun, rOffGun;
	transient int rCritTic;
	transient int rAt, rW, rH;
	transient bool rOk, rCrit;
	transient double rVw, rVh, rX, rTop, rNx, rK, rFh, rX2, rY2, rPx, rRed;
	transient String rDn, rPct;
	transient int rcWhite, rcNum, rcCrit, rcReset;
	transient Font rFnt;

	void Draw(RS_ScoreTracker tr, int pln, double vw, double vh)
	{
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		int age = gametic + 1 - rAt;
		let gun = players[pln].ReadyWeapon; let offGun = players[pln].OffhandWeapon;
		if (rAt == 0 || age < 0 || age >= REST || (age > 0 && (rK != 1.0 || rRed > 0.0)) || rGun != gun || rOffGun != offGun || rCritTic != tr.critResetTic
			|| rW != sw || rH != sh || rVw != vw || rVh != vh)
		{
			rGun = gun; rOffGun = offGun; rCritTic = tr.critResetTic;
			rAt = gametic + 1; rW = sw; rH = sh; rVw = vw; rVh = vh;   // + 1: a fresh object's zeros never pass for tic 0
			rOk = Reckon(tr, pln, vw, vh);
		}
		if (!rOk) return;
		drawnTic = gametic;
		Screen.DrawText(rFnt, rcWhite, rX, rTop, "DMG: ", DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true);
		Screen.DrawText(rFnt, rcNum, rNx, rTop + rFh - rFh * rK, rDn,
			DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_ScaleX, rK, DTA_ScaleY, rK);
		if (!rCrit) return;
		Screen.DrawText(rFnt, rcWhite, rX2, rY2, "CRIT: ", DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true);
		Screen.DrawText(rFnt, rcCrit, rPx, rY2, rPct, DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true);
		if (rRed > 0.0)
			Screen.DrawText(rFnt, rcReset, rPx, rY2, rPct,
				DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_Alpha, rRed);
	}

	// false: nothing to draw this tic
	private bool Reckon(RS_ScoreTracker tr, int pln, double vw, double vh)
	{
		if (!Bool(pln, "rs_score_dmg", true)) return false;
		curVw = vw; curVh = vh;
		let mo = players[pln].mo;
		if (!mo || mo.health <= 0) return false;

		Font fnt = Font.GetFont("RSSCFN2");
		if (!fnt) fnt = smallfont;
		rFnt = fnt;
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
		// BOTH HANDS (2026-12-19, design/ECONOMY.md 7.14): legendaries are per hand since BD22 VR Reloaded 3.0.6.2, and this
		// read the main hand's gun only, so an off-hand legendary never showed. The off hand's number is added after a slash
		// ("X2.41 / X1.90", main then off) only when the off hand holds a gun and its number differs from the main hand's.
		double base = mult, multOff = mult;
		bool offDiffers = false;
		let gun = players[pln].ReadyWeapon;   // (not w: ZScript names ignore case, and W is the screen's width)
		let offGun = players[pln].OffhandWeapon;
		{
			let it = RSSC_Lookup.Find("RSLDP_Service");
			Service s;
			while (s = it.Next())
			{
				if (gun)
				{
					String ld = s.GetStringUI("ld_scale", gun.GetClassName(), 0, 0, null);
					if (ld != "") mult = base * (1.0 + max(0.0, ld.ToDouble()));
				}
				if (offGun)
				{
					String lo = s.GetStringUI("ld_scale", offGun.GetClassName(), 0, 0, null);
					if (lo != "") multOff = base * (1.0 + max(0.0, lo.ToDouble()));
				}
				break;
			}
		}
		offDiffers = offGun && abs(multOff - mult) >= 0.005;
		if (comeback > lastComeback) jumpTic = level.maptime;   // a comeback started (or started again)
		lastComeback = comeback;

		// ---- the crit chance (Score's own: tracker.zs CritChance, Crit Boost's start and cap, critboost.zs)
		bool critOn = Bool(pln, "rs_score_dmg_crit", true) && rs_score_crit_enabled;
		double c = tr.CritChance();
		double cbase = RS_ScoreTracker.CritStart();
		double cap = tr.CritCap();
		if (cap < cbase) cap = cbase;
		if (cap <= 0.0) critOn = false;
		String pct = String.Format("%d%%", int(c * 100 + 0.5));

		// ---- two numbers, no bars (owner 10:37: "just DMG: and CRIT:, ... we have bars at the top, just do number readout")
		String dl = "DMG: ", dn = offDiffers ? String.Format("X%.2f / X%.2f", mult, multOff) : String.Format("X%.2f", mult);
		String cl = "CRIT: ";
		double fh = fnt.GetHeight();
		double dW = fnt.StringWidth(dl .. dn), cW = critOn ? fnt.StringWidth(cl .. pct) : 0.0;
		double totalW = max(dW, cW);
		double totalH = fh + (critOn ? GAP + fh : 0.0);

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
		topPx = int(floor(top * H / vh));

		// ---- line 1: DMG: X1.25 (bright gold while the comeback lasts; it pops as it starts, growing right and up from its
		// own corner so it never covers the label)
		rcWhite = Font.FindFontColor("RSScore_White");
		rX = cx - dW * 0.5; rTop = top; rFh = fh;
		rNx = rX + fnt.StringWidth(dl);
		double jage = level.maptime - jumpTic;
		double pop = (jumpTic > 0 && jage >= 0 && jage < JUMP) ? 1.0 - jage / JUMP : 0.0;
		rK = 1.0 + 0.35 * pop * pop;
		rDn = dn;
		rcNum = Font.FindFontColor(comeback > 0 ? "RSScore_GoldBright" : "RSScore_Gold");

		rCrit = critOn;
		if (!critOn) return true;

		// ---- line 2: CRIT: 22% (cyan; bright at the cap; red on a reset, fading back)
		rRed = RedFlash(tr.critResetTic);
		bool atCap = c >= cap - 0.0005;
		rY2 = top + fh + GAP;
		rX2 = cx - cW * 0.5;
		rPx = rX2 + fnt.StringWidth(cl);
		rPct = pct;
		rcCrit = Font.FindFontColor(atCap ? "RSScore_CritMax" : "RSScore_Crit");
		rcReset = Font.FindFontColor("RSScore_CritReset");
		return true;
	}

	double curVw, curVh;

	// ---- the face: its centre x and its top, screen pixels; false when no face is known (FaceSpot's own notes above)
	static double, double, bool FaceSpot(int pln, double W, double H)
	{
		TextureID tex = StatusBar ? StatusBar.GetMugshot(5) : TexMan.CheckForTexture("STFST01", TexMan.Type_Any);
		Vector2 ts = (24, 29);   // STFST01's size
		if (tex.IsValid()) { Vector2 s = TexMan.GetScaledSize(tex); if (s.x > 0 && s.y > 0) ts = s; }

		// RSQ Gun Bonsai VR's bottom row (it draws whenever its skin and Bottom Row are on, BD22 or not)
		let gb = RSSC_CvKeep.Find("rsq_ui_bottom");
		let sk = RSSC_CvKeep.Find("rsq_ui_skin");
		if (gb && gb.GetBool() && (!sk || sk.GetInt() != 0))
		{
			double f = clamp(SF("rsq_ui_inset", 0.04), 0.0, 0.3);
			double gx, gy; bool ok;
			[gx, gy, ok] = RowFace(W, H, f, clamp(SF("rsq_ui_hud_scale", 1.5), 0.4, 2.5), ts);
			return gx, gy, ok;
		}
		let sb = RSSC_CvKeep.Get("bd_sbartype", players[pln]);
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

	static double SF(Name n, double d) { let c = RSSC_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static bool Bool(int pln, Name n, bool d) { let c = RSSC_CvKeep.Get(n, players[pln]); return c ? c.GetBool() : d; }
}
