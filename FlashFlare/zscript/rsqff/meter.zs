// RSQ FlashFlare -- THE FLASHLIGHT'S METER ON THE HUD (owner 2026-12-18 17:19: "can we mock up a lightbulb icon and a
// drain meter for it in the same style as our other meters, and ca we locate it to the right of the boss meter?";
// 17:58: "why the hell is flashlight shit in miniboss": it was there for an hour, to borrow the Boss meter's drawing code;
// it lives HERE now, the way RSQ SlowMo owns its own rows, and RSQ Miniboss is untouched).
//
// A light bulb (RSQFFLB1; RSQFFLB0, the dim one, is not drawn since 2026-12-21) and a bar, drawn as the series' bars are (RSQ Miniboss
// hud.zs BarBody / BarIcon, PRESENTATION_GUIDE.md 4: coldcite's well and fill, the fill tinted in 8 steps, the band
// sweeping through it, the breathing edge). Gold; red under a quarter.
// WHERE: on the Boss meter's row beside RSQ Score's bar, straight after the Boss meter's bar (the Big Boss bar is drawn
// in that same bar's place: owner 2026-11-25 "ONE BAR", and 12-18 17:58 "i thought big boss bar and miniboss bar share
// the same realestate?": they do; the first cut left a second bar's width empty before this one). The row's size is
// the Boss meter's own (RSQMB_Service "meter.x" / "meter.w" / "meter.h", ui, by name); while that meter hides (its
// Bossfight) the same place from its formula, so this one does not jump; without RSQ Miniboss this row takes the Boss
// meter's place. Its bar is WIDE of the Boss meter's. Short of room at the screen's edge, the bar shortens.
// WHEN: THE LIGHT IS ON (owner 2026-12-21 15:08: "the flashlight icon needs to only be there when the flashlight is in use, not
// all the time"), a battery in use (Battery Life above 0, Battery Never Drains off) and Flashlight Meter (rsqff_fl_meter) not
// Off: 1 only with the flashlight on the helmet (in the hand its own LED meter is on its body), 2 hand or helmet.
// Read-only ui code: it draws what torch.zs and battery.zs hold.
class RSQFF_Meter : EventHandler
{
	const WIDE = 0.4;         // its bar against the Boss meter's
	const ICON = 1.6;         // the bulb: a square ICON x the bar's thickness (the skull's size) ...
	const KGAP = 0.3;         // ... KGAP left of its bar
	const PGAP = 1.2;         // between the Boss meter's bar and this row
	const SIDE_GAP = 0.8;     // between Score's bar and the row (Miniboss hud.zs, SlowMo countdown.zs: the same numbers)
	const ROWK = 0.8;
	const SWEEP = 52.0;
	const SLICES = 8;

	ui Service mb, sc;
	// the row's place, worked out once a tic (structure lane, 2026-12-21): it asked RSQ Score for its bar and RSQ Miniboss
	// for its meter by name, six asks a frame. What they answer only changes on a tic or in a menu.
	transient ui int plAt, plSig, plW, plH;
	transient ui double plBx, plY, plBw, plBh, plMx, plMw;
	transient ui TextureID tE, tW, tK1;   // its three pictures, found once
	ui bool looked;
	ui int said;

	static ui double UF(Name n, double d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetFloat() : d; }

	// RSQ Score's bar: centre x, bottom edge, width (its service by name; without Score, where its defaults put it)
	ui double, double, double ScoreSpot()
	{
		if (sc)
		{
			int cx = sc.GetIntUI("hud.cx", "", 0, 0, null);
			int bot = sc.GetIntUI("hud.bar.bottom", "", 0, 0, null);
			int bw = sc.GetIntUI("hud.bar.w", "", 0, 0, null);
			if (cx >= 0 && bot >= 0 && bw > 0) return cx, bot, bw;
		}
		double W = Screen.GetWidth(), H = Screen.GetHeight();
		double aspect = W / H;
		double scw = round(640 * 100.0 / 150), sch = round(480 * 100.0 / 150);
		double wide = sch * aspect;
		scw *= max(1.0, aspect / (16.0 / 9.0));
		double cx = Coord(85, wide, 140, wide - scw), cy = Coord(10, sch, 40, 0);
		return cx * W / scw, (cy + 17) * H / sch, 120.0 * W / scw;
	}
	static ui double Coord(int pos, double range, double padding, double downshift)
	{
		double safe = range - ((range > padding) ? padding : 0.0);
		return safe * (clamp(pos, 0, 100) / 100.0) + (range - safe) * 0.5 - downshift * 0.5;
	}

	static ui Color Mix(Color a, Color b, double k)
	{
		k = clamp(k, 0.0, 1.0);
		return Color(255, int(a.r + (b.r - a.r) * k), int(a.g + (b.g - a.g) * k), int(a.b + (b.b - a.b) * k));
	}
	static ui void Slab(TextureID tw, double x, double y, double w, double h, double a, double b, Color c, double alpha, bool add)
	{
		a = max(a, x);
		b = min(b, x + w);
		if (b <= a || alpha <= 0.0) return;
		Vector2 ts = TexMan.GetScaledSize(tw);
		Screen.DrawTexture(tw, false, a, y, DTA_DestWidthF, b - a, DTA_DestHeightF, h, DTA_SrcX, (a - x) / w * ts.x, DTA_SrcWidth, (b - a) / w * ts.x,
			DTA_Color, c, DTA_Alpha, alpha, DTA_LegacyRenderStyle, add ? STYLE_Add : STYLE_Translucent);
	}

	// the bar's x, y, width and thickness, and the Boss meter's bar (x, width) it was placed by
	ui double, double, double, double, double, double Place()
	{
		double sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double f = clamp(UF("rsq_ui_inset", 0.04), 0.0, 0.3);
		double sy = sh * f, ah = sh * (1 - 2 * f);
		double cx, below, sbw;
		[cx, below, sbw] = ScoreSpot();
		double sbh = sbw * 8.0 / 120.0;
		double h = mb ? mb.GetDoubleUI("meter.h", "", 0, 0, null) : -1.0;
		double mx = -1, mw = -1;
		if (h > 0) { mx = mb.GetDoubleUI("meter.x", "", 0, 0, null); mw = mb.GetDoubleUI("meter.w", "", 0, 0, null); }
		if (h <= 0 || mx < 0 || mw <= 0)
		{
			// the Boss meter's own formula (Miniboss hud.zs MeterRect), its Meter Size where RSQ Miniboss is loaded
			h = sbw * 8.0 / 120.0 * ROWK * (clamp(UF("rsqmb_bf_hud_size", 1.5), 0.5, 2.5) + 0.3) / 1.5;
			mx = cx + sbw * 0.5 + h * (SIDE_GAP + ICON + KGAP);
			mw = h * 112.0 / 11.0;
		}
		double y = clamp(below - sbh * 0.5 - h * 0.5, sy, sy + ah - h);
		double bx = mb ? mx + mw + h * (PGAP + ICON + KGAP) : mx;        // without RSQ Miniboss: the Boss meter's own place
		double bw = min(mw * WIDE, sw * (1 - f) - bx);
		return bx, y, bw, h, mx, mw;
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (gamestate != GS_LEVEL || !playeringame[consoleplayer] || !players[consoleplayer].mo) return;
		if (screenblocks > 11 || automapactive || menuactive != Menu.Off) return;
		int mode = int(double(rsqff_fl_meter));
		if (mode <= 0 || (rsqff_fl_on ? 1.0 : 0.0) == 0 || double(rsqff_fl_batt) <= 0 || (rsqff_fl_batt_inf ? 1.0 : 0.0) != 0) return;
		bool helm = int(double(rsqff_fl_mount)) >= 1;
		if (mode == 1 && !helm) return;
		let th = RSQFF_Torches(RSQFF_CvKeep.Handler("RSQFF_Torches"));
		if (!th) return;
		int n = consoleplayer;
		if (th.phase[n] != RSQFF_Torches.T_ON) return;      // off: nothing on screen
		double c = th.battOk[n] ? clamp(th.charge[n], 0.0, 1.0) : 1.0;
		if (!tK1.IsValid())
		{
			tE = TexMan.CheckForTexture("RSQFFHE", TexMan.Type_Any);
			tW = TexMan.CheckForTexture("RSQFFHW", TexMan.Type_Any);
			tK1 = TexMan.CheckForTexture("RSQFFLB1", TexMan.Type_Any);
		}
		TextureID te = tE, tw = tW, k1 = tK1;
		if (!te.IsValid() || !tw.IsValid() || !k1.IsValid()) return;
		if (!looked)
		{
			looked = true;
			let it = ServiceIterator.Find("RSQMB_Service");
			mb = it ? it.Next() : null;
			it = ServiceIterator.Find("RS_ScoreService");
			sc = it ? it.Next() : null;
		}

		// ---- the place ----
		double bx, y, bw, h, mx, mw;
		int pw = Screen.GetWidth(), ph = Screen.GetHeight(), sig = 1 | (screenblocks << 1);
		if (plSig != sig || plAt != gametic || plW != pw || plH != ph)
		{
			[plBx, plY, plBw, plBh, plMx, plMw] = Place();
			plSig = sig; plAt = gametic; plW = pw; plH = ph;
		}
		bx = plBx; y = plY; bw = plBw; h = plBh; mx = plMx; mw = plMw;
		if (bw < h) return;
		double t = level.maptime + e.FracTic;
		if (UF("rsqff_debug", 0) != 0 && level.maptime >= said + 70)
		{
			said = level.maptime;
			Console.Printf("RSQFF meter t%d: %.1f%%, bar at %d %d, %d x %d (the Boss meter's bar: %d, %d wide%s)", level.maptime, c * 100, bx, y, bw, h, mx, mw, mb ? "" : "; no RSQ Miniboss");
		}

		// ---- the bar (Miniboss hud.zs BarBody, never full's beat or glint: a battery has no "ready") ----
		Color lo, mid, hi;
		if (c < 0.25) { lo = Color(255, 110, 14, 10); mid = Color(255, 230, 50, 36); hi = Color(255, 255, 150, 120); }
		else { lo = Color(255, 150, 110, 30); mid = Color(255, 240, 200, 80); hi = Color(255, 255, 246, 200); }
		Screen.DrawTexture(te, false, bx, y, DTA_DestWidthF, bw, DTA_DestHeightF, h, DTA_Alpha, 0.9);
		double right = bx + bw * c;
		if (c > 0.001)
		{
			for (int i = 0; i < SLICES; i++)
			{
				double s0 = bx + bw * double(i) / SLICES, s1 = bx + bw * double(i + 1) / SLICES;
				if (s0 >= right) break;
				double k01 = min((i + 0.5) / SLICES, max(c, 0.75));
				Slab(tw, bx, y, bw, h, int(s0), int(ceil(min(right, s1))), k01 < 0.5 ? Mix(lo, mid, k01 * 2.0) : Mix(mid, hi, (k01 - 0.5) * 2.0), 1.0, false);
			}
			{
				// alive while it drains: the band through the fill and the breathing edge
				double ph = (t % SWEEP) / SWEEP;
				double band = bw * 0.125;
				double bR = bx + (bw * c + band) * ph, bL = bR - band;
				if (bL < right) Slab(tw, bx, y, bw, h, int(max(bx, bL)), int(min(right, bR)), hi, 0.45, true);
				Screen.DrawThickLine(int(right), int(y), int(right), int(y + h), max(1.0, bw / 36.0), hi, int(255 * (0.55 + 0.45 * sin(t * 12.0))));
			}
		}
		// ---- the bulb, lit ----
		double ks = h * ICON, kx = bx - ks - h * KGAP, ky = y + (h - ks) * 0.5;
		Screen.DrawTexture(k1, false, kx, ky, DTA_DestWidthF, ks, DTA_DestHeightF, ks, DTA_Alpha, 0.95);
		Screen.DrawTexture(k1, false, kx, ky, DTA_DestWidthF, ks, DTA_DestHeightF, ks, DTA_Color, hi, DTA_Alpha, 0.25 + 0.15 * sin(t * 8.0), DTA_LegacyRenderStyle, STYLE_Add);
	}
}
