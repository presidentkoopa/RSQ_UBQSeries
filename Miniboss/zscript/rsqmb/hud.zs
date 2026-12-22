// ============================================================================
// RSQ_Miniboss -- the BOSSFIGHT METER on the HUD (owner 2026-11-05: "under the SCORE word, above the SlowMo countdown
// bar, above the combos").
// WHERE: centred under RSQ Score's bar, asked by name (RS_ScoreService "hud.cx" / "hud.bar.bottom", screen pixels); without
// Score, where Score's defaults would put its bar (the same maths RSQ SlowMo's countdown uses). It answers
// RSQMB_Service "meter.bottom" (ui): RSQ SlowMo's countdown bar sits under that, and RSQ Score's combo rows below both.
// Each mod still places itself when the others are absent. Kept inside the series' safe area (rsq_ui_inset).
// SIZE (owner 11-05: "smaller than the score, neatly fitting centered under it score bar"): the bar is 0.8 of Score's bar
// thickness x Meter Size / 1.5, 11:112, and the row (skull + bar) is never wider than Score's bar; it follows Score's scale.
// RSQ SlowMo's countdown row under it has the same size and an hourglass where the skull is.
// LOOK (owner 11-05: "i don't want it to say Bossfight ready, just give the meter some life when it fills"): coldcite's Top
// HP Bars bar lying down, his rim and the series' well (VisualRewards/tools/gen_gauges.py: graphics/RSQMBHE empty, RSQMBHW
// the fill in white), the same art as the countdown bar and the side gauges. The fill is tinted in steps along the bar, red
// while it fills, gold when full; a band of light sweeps through it and its end breathes, as on the gauges. At its left the
// crowned skull (RSQMBSK0 dim, RSQMBSK1 lit: original pixel art) fills from the jaw up with the meter. FULL, it comes
// alive: the band runs gold, the fill and the skull swell with a slow beat, and a glint crosses the bar every few seconds.
// No words on the bar; when a due Bossfight has to wait, one small line under it: "No Boss: " and the reason (bfWhy).
// HIDDEN while a Bossfight runs (owner 11-05), from its arrival until its miniboss is dead or done: it shows only while it
// fills, when full, and full and waiting with its line. While a Bossfight runs the miniboss bar is drawn instead, where Be
// Quick or Be Dead is (bossbar.zs; the old HUD stack under Score was cut 2026-11-12).
// VR: every piece is a quad cropped from the SOURCE (DTA_SrcX / DTA_SrcY) or a thick line: no clip rectangle and no
// Screen.Dim (neither shows on the projected HUD in VR).
// ============================================================================

// WHERE THE METER IS, WORKED OUT ONCE A TIC (structure lane, 2026-12-21). RSQ SlowMo, RSQ FnF and RSQ Score ask for its x,
// width, thickness and bottom by name every frame, and each ask worked the whole row out again (7 times a frame with the
// series' full load order, three asks of RSQ Score each). What it reads (settings, the screen's size, the fight, the wait
// and Rank lines) only changes on a tic or in a menu, so the first ask's answer serves the rest until then.
// A Service because it is the one kind of object every scope can keep.
class RSQMB_HudKeep : Service
{
	int rAt, rSig, rW, rH;                    // what the kept rect was worked out for
	double x, y, w, h;
	int bAt, bSig, bW, bH, bottom;            // the kept "meter.bottom"
	int mAt, mSig, mW, mH; double mx, mw2, mh2;   // the kept "meter.x" / "meter.w" / "meter.h" (-1 while it hides)
	static clearscope RSQMB_HudKeep Get() { return RSQMB_HudKeep(Service.Find("RSQMB_HudKeep")); }
	static ui int Sig() { return 1 | (menuactive != Menu.Off ? 2 : 0) | (automapactive ? 4 : 0) | (gamestate == GS_LEVEL ? 8 : 0) | (screenblocks << 4); }
}

extend class RSQMB_Handler
{
	ui double hudShown;
	ui double hudLastT;

	static clearscope double UCv(Name n, double d)
	{
		if (consoleplayer < 0 || !playeringame[consoleplayer]) return d;
		let c = RSQMB_CvKeep.Get(n, players[consoleplayer]);
		return c ? c.GetFloat() : d;
	}
	// HIDDEN WHILE A BOSSFIGHT RUNS (owner 11-05): from the arrival through the landing until its miniboss is dead or done,
	// nothing is drawn (and "meter.bottom" answers -1, so RSQ SlowMo's countdown and Score's rows close up under Score)
	static ui bool MeterShown()
	{
		if (!BfOn() || UCv("rsqmb_bf_hud", 1) == 0) return false;
		let hd = RSQMB_Handler(RSQMB_CvKeep.Handler("RSQMB_Handler"));
		return !(hd && (hd.arrPhase != 0 || (hd.bfBoss && !hd.bfBoss.done)));
	}

	// x, y, width, height in screen pixels (the bar; the skull sits at its left, SkullRect)
	// SIZE AND PLACE (owner 11-05: "i was expecting them to be smaller than the score, neatly fitting centered under it
	// score bar"): the row -- skull, gap, bar -- is sized from RSQ Score's own bar (its thickness x ROWK x Meter Size / 1.5),
	// never wider than that bar, and centred on it as one group, so it follows Score's scale and screen shape.
	// RSQ SlowMo's countdown row under it takes THIS rect's bar left edge, width and thickness while the meter shows
	// (RSQMB_Service "meter.x" / "meter.w" / "meter.h", by name), so the two line up whatever Meter Size and its Bar Size
	// say (owner 11-05); the hourglass is the skull's size.
	// Clear of the side gauges' lanes (RSQ Gun Bonsai VR's Berserk gauges stand 2.5 to 3.5 gauge widths in from each side;
	// 4 kept clear): where Score sits near one, the row shrinks, still centred, rather than moving off Score's centre.
	static ui double, double, double, double MeterRect()
	{
		let k = RSQMB_HudKeep.Get();
		int kw = Screen.GetWidth(), kh = Screen.GetHeight(), sig = RSQMB_HudKeep.Sig();
		if (k && k.rSig == sig && k.rAt == gametic && k.rW == kw && k.rH == kh) return k.x, k.y, k.w, k.h;
		double x, y, w, h;
		[x, y, w, h] = WorkOutMeterRect();
		if (k) { k.rSig = sig; k.rAt = gametic; k.rW = kw; k.rH = kh; k.x = x; k.y = y; k.w = w; k.h = h; }
		return x, y, w, h;
	}
	static ui double, double, double, double WorkOutMeterRect()
	{
		// BESIDE THE SCORE BAR, ON ITS RIGHT (owner 2026-11-23 06:54: "we need to move our adrenaline bar and the miniboss bar
		// to the left and right of the score bar"): the row -- skull, gap, bar -- starts a little right of RSQ Score's bar and
		// is centred on its height; with the Big Boss bar on, that one follows to its right (PairX). The size is as before
		// (Score's bar thickness x ROWK x Meter Size / 1.5); where the room up to the right-hand gauges' lane is short, the
		// row (or the pair) shrinks to fit. RSQ SlowMo's rows take the left side the same way (its countdown.zs Slot).
		double sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double f = clamp(CF('rsq_ui_inset', 0.04), 0.0, 0.3);
		double sx = sw * f, sy = sh * f, aw = sw * (1 - 2 * f), ah = sh * (1 - 2 * f);
		double cx, below, sbw;
		[cx, below, sbw] = ScoreSpot();
		double per = 112.0 / 11.0 + SKULL + KGAP;     // the row's width per pixel of bar thickness
		// RSQ (owner 11-11 23:56: "adrenaline, miniboss, and world slowmo bar, make them .3 larger"): Meter Size + 0.3
		double h = sbw * 8.0 / 120.0 * ROWK * (clamp(UCv("rsqmb_bf_hud_size", 1.5), 0.5, 2.5) + BIGGER) / 1.5;
		double sbh = sbw * 8.0 / 120.0;               // Score's bar (its bracket): 8 of its 120 wide, its bottom at "below"
		double midY = below - sbh * 0.5;
		double lane = ah * 0.32 * clamp(CF('rsq_ui_hud_scale', 1.5), 0.4, 2.5) * 11.0 / 112.0 * 4.0;
		double rowL = cx + sbw * 0.5 + h * SIDE_GAP;  // the row's left edge (its skull)
		double rows = ExShown() ? 2.0 * per + PGAP : per;
		double room = (sx + aw - lane) - rowL;
		if (room < h * rows) room = (sx + aw) - rowL;  // no lane room at all: the screen's edge
		if (room > 0 && h * rows > room) h = room / rows;
		rowL = cx + sbw * 0.5 + h * SIDE_GAP;
		double w = h * 112.0 / 11.0;
		double y = clamp(midY - h * 0.5, sy, sy + ah - h);
		return rowL + h * (SKULL + KGAP), y, w, h;
	}
	const SIDE_GAP = 0.8;    // between Score's bar and the row, in bar thicknesses
	// the crowned skull: a square SKULL x the bar's thickness, KGAP left of the bar, centred on it
	const SKULL = 1.6;
	const BIGGER = 0.3;      // added to Meter Size (owner 11-11); RSQ SlowMo's countdown.zs holds the same number
	const KGAP = 0.3;
	const ROWK = 0.8;        // the bar's thickness against Score's bar (8 of 120): smaller than Score
	static ui double, double, double SkullRect(double x, double y, double h)
	{
		double s = h * SKULL;
		return x - s - h * KGAP, y + (h - s) * 0.5, s;
	}

	// RSQ Score's bar centre, bottom edge and width, screen pixels, asked by name; without Score, where its defaults put it
	// (Score hud.zs Layout: x 85, y 10, scale 150, bar 120 wide)
	static ui double, double, double ScoreSpot()
	{
		let s = RSQMB_Lookup.Find("RS_ScoreService").Next();
		if (s)
		{
			int cx = s.GetIntUI("hud.cx", "", 0, 0, null);
			int bot = s.GetIntUI("hud.bar.bottom", "", 0, 0, null);
			int bw = s.GetIntUI("hud.bar.w", "", 0, 0, null);
			if (cx >= 0 && bot >= 0 && bw > 0) return cx, bot, bw;
		}
		double W = Screen.GetWidth(), H = Screen.GetHeight();
		int d = 150;
		double aspect = W / H;
		double scw = round(640 * 100.0 / d), sch = round(480 * 100.0 / d);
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

	// RSQMB_Service "meter.bottom": the pixel row under the meter's slot (the skull's bottom: it hangs a little under the
	// bar; under the wait line while one shows), -1 when it is off
	static ui int MeterBottom()
	{
		let k = RSQMB_HudKeep.Get();
		int kw = Screen.GetWidth(), kh = Screen.GetHeight(), sig = RSQMB_HudKeep.Sig();
		if (k && k.bSig == sig && k.bAt == gametic && k.bW == kw && k.bH == kh) return k.bottom;
		int b = WorkOutMeterBottom();
		if (k) { k.bSig = sig; k.bAt = gametic; k.bW = kw; k.bH = kh; k.bottom = b; }
		return b;
	}
	static ui int WorkOutMeterBottom()
	{
		if (gamestate != GS_LEVEL) return -1;
		// while a miniboss is on the map its bar stands where Be Quick or Be Dead does (bossbar.zs), not under Score: nothing here
		if (StackShown()) return -1;
		if (!MeterShown()) return -1;
		double x, y, w, h;
		[x, y, w, h] = MeterRect();
		double kx, ky, ks;
		[kx, ky, ks] = SkullRect(x, y, h);
		double bot = max(y + h, ky + ks);
		if (WaitLine() != "" || RankLine() != "") bot += h * (WAIT_GAP + WAIT_H);
		return int(ceil(bot));
	}

	// THE WAIT LINE (owner 11-05: "below it we can say No Miniboss: Low Health / No Room"; the words say "No Boss: " now): bfWhy (bossfight.zs Guard /
	// TryArrive, already in his words) while a due Bossfight waits; "" otherwise
	const WAIT_GAP = 0.15;   // under the skull, x the bar's thickness
	const WAIT_H = 0.8;      // its letters' height, x the bar's thickness
	// RANK (rank.zs; owner 11-22: shown "both, as the tier colour and as its own number"): "RANK 37" in its colour, in the wait
	// line's row whenever no wait line is up. Show Rank (rsqmb_rank_hud, user, on).
	static ui String RankLine()
	{
		if (!RSQMB_Handler.RankOn() || UCv("rsqmb_rank_hud", 1) == 0) return "";
		double r = RSQMB_Handler.RankNow();
		return r >= 0 ? RSQMB_Handler.RankLineText(r) : "";   // rankshow.zs: "RANK nn", "MAX" at the map's top, "+"/"-" as it moves
	}
	static ui String WaitLine()
	{
		let hd = RSQMB_Handler(RSQMB_CvKeep.Handler("RSQMB_Handler"));
		if (!hd || hd.bfWhy == "" || hd.arrPhase != 0 || (hd.bfBoss && !hd.bfBoss.done)) return "";
		if (consoleplayer < 0 || !playeringame[consoleplayer] || !players[consoleplayer].mo) return "";
		let m = RSQMB_Meter(players[consoleplayer].mo.FindInventory("RSQMB_Meter"));
		return (m && (m.ready || ExDue(m))) ? hd.bfWhy : "";
	}

	const SWEEP = 52.0;       // tics for the band to cross the fill (1.5 s), as the countdown bar and the gauges
	const SLICES = 8;         // the fill's colour steps along the bar
	const BEAT = 8.0;         // full: the beat's phase step, degrees per tic (0.8 a second)
	const GLINT_EVERY = 105;  // full: a glint crosses the bar every 3 s ...
	const GLINT_RUN = 12.0;   // ... in 12 tics

	static ui Color Mix(Color a, Color b, double k)
	{
		k = clamp(k, 0.0, 1.0);
		return Color(255, int(a.r + (b.r - a.r) * k), int(a.g + (b.g - a.g) * k), int(a.b + (b.b - a.b) * k));
	}
	static ui Color ByLevel(Color lo, Color mid, Color hi, double f) { return f < 0.5 ? Mix(lo, mid, f * 2.0) : Mix(mid, hi, (f - 0.5) * 2.0); }

	// ONE COLUMN BAND of the bar drawn at x, y, w, h: screen columns a..b, cropped from the source, its own quad
	static ui void Slab(TextureID tw, double x, double y, double w, double h, double a, double b, Color c, double alpha, bool add)
	{
		a = max(a, x);
		b = min(b, x + w);
		if (b <= a || alpha <= 0.0) return;
		Vector2 ts = TexMan.GetScaledSize(tw);
		double srcx = (a - x) / w * ts.x, srcw = (b - a) / w * ts.x;
		Screen.DrawTexture(tw, false, a, y, DTA_DestWidthF, b - a, DTA_DestHeightF, h, DTA_SrcX, srcx, DTA_SrcWidth, srcw,
			DTA_Color, c, DTA_Alpha, alpha, DTA_LegacyRenderStyle, add ? STYLE_Add : STYLE_Translucent);
	}

	// KEPT, NOT FOUND (rebuild lane 2026-12-22): the meter was looked for in the whole inventory and four pictures by name, every frame
	ui transient RSQMB_Meter hudM;
	ui transient Array<Name> txName;
	ui transient Array<TextureID> txId;
	ui RSQMB_Meter HudMeter()
	{
		let mo = players[consoleplayer].mo;
		if (!hudM || hudM.owner != mo) hudM = RSQMB_Meter(mo.FindInventory("RSQMB_Meter"));
		return hudM;
	}
	ui TextureID Tex(Name n)
	{
		for (int i = 0; i < txName.Size(); i++) if (txName[i] == n) return txId[i];
		TextureID t = TexMan.CheckForTexture(n, TexMan.Type_Any);
		txName.Push(n); txId.Push(t);
		return t;
	}
	override void RenderOverlay(RenderEvent e)
	{
		if (gamestate != GS_LEVEL || !playeringame[consoleplayer] || !players[consoleplayer].mo) return;
		if (screenblocks > 11 || automapactive || menuactive != Menu.Off) return;   // nothing over a menu (owner 11-11)
		CardDraw(e);    // bigcard.zs: the Big Boss arrival card
		if (StackShown()) { DrawBossBar(e); return; }   // the miniboss bar (bossbar.zs, owner 11-12)
		bbWas = false;
		if (!MeterShown()) return;
		TextureID te = Tex('RSQMBHE');
		TextureID tw = Tex('RSQMBHW');
		if (!te.IsValid() || !tw.IsValid()) return;
		let m = HudMeter();
		double t = level.maptime + e.FracTic;
		double dt = clamp(t - hudLastT, 0.0, 3.0);
		hudLastT = t;
		double fill = m ? clamp(m.fill / 1000.0, 0.0, 1.0) : 0.0;
		bool ready = m && m.ready;
		if (ready) fill = 1.0;
		if (fill > hudShown) hudShown = min(fill, hudShown + dt / 20.0);
		else hudShown = fill;
		bool full = ready && hudShown >= 0.999;

		double x, y, w, h;
		[x, y, w, h] = MeterRect();
		// ONE BAR (owner 2026-11-25: "after the miniboss fight, and for the rest of that map, we show the big boss bar. when
		// starting next map we show miniboss bar again"): the Boss meter until this map's Boss has come, then the Big Boss bar
		// in its place; a full Big Boss bar (a Big Boss due) shows whenever it is full
		bool exOn = ExShown() && (MapBossDone() || (m && m.exReady));
		if (exOn) DrawExBar(e, te, tw, x, y, w, h, t, dt);
		else
		{
			// the colours: red while it fills, gold when full (owner's mock-up, 11-05)
			Color lo, mid, hi;
			if (ready) { lo = Color(255, 190, 120, 10); mid = Color(255, 255, 190, 30); hi = Color(255, 255, 228, 130); }
			else { lo = Color(255, 90, 10, 8); mid = Color(255, 220, 40, 30); hi = Color(255, 255, 150, 120); }
			BarBody(te, tw, x, y, w, h, hudShown, full, lo, mid, hi, hi, t, e.FracTic);
			BarIcon("RSQMBSK0", "RSQMBSK1", x, y, h, hudShown, full, hi, t);
		}

		// ---- words: one small line under the meter while a due Bossfight waits ("No Boss: Low Health"); none on it ----
		String why = WaitLine();
		int lineRgb = -1;
		if (why == "") { why = RankLine(); if (why != "") lineRgb = RSQMB_Handler.RankLineRgb(RSQMB_Handler.RankNow()); }   // rankshow.zs: its colour, flashing white as it moves
		if (why != "")
		{
			double kx, ky, ks;
			[kx, ky, ks] = SkullRect(x, y, h);
			double gl = kx, gw = x + w - kx;     // the row: skull to the bar's right end (one bar since 2026-11-25)
			Font fnt = NewSmallFont;
			double s = (h * WAIT_H) / max(1, fnt.GetHeight());
			double tw2 = fnt.StringWidth(why) * s;
			if (tw2 > gw) { s *= gw / tw2; tw2 = gw; }
			double vw = Screen.GetWidth() / s, vh = Screen.GetHeight() / s;
			double tx = (gl + (gw - tw2) * 0.5) / s, ty = (max(y + h, ky + ks) + h * WAIT_GAP) / s;
			Screen.DrawText(fnt, Font.CR_BLACK, tx + 1, ty + 1, why, DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_Alpha, 0.8);
			Screen.DrawText(fnt, Font.CR_WHITE, tx, ty, why, DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_Color, lineRgb >= 0 ? RGBc(lineRgb) : Color(255, 255, 255, 255));
		}
	}

	// THE BAR ITSELF (the series' bars, PRESENTATION_GUIDE.md 4): coldcite's well and fill (RSQMBHE / RSQMBHW), the fill
	// tinted in SLICES steps, a beat when full, the band sweeping through the fill, the breathing edge (filling) or the
	// glint (full). Shared by the Boss meter and the Big Boss bar, so the two are drawn exactly alike.
	// glow: the colour of the band, the edge and the beat (the Boss meter: its fill's top colour; the Big Boss bar: its red)
	ui void BarBody(TextureID te, TextureID tw, double x, double y, double w, double h, double shown, bool full, Color lo, Color mid, Color hi, Color glow, double t, double frac)
	{
		double beat = full ? 0.5 + 0.5 * sin(t * BEAT) : 0.0;
		Screen.DrawTexture(te, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, 0.9);
		double right = x + w * shown;
		if (shown <= 0.001) return;
		for (int i = 0; i < SLICES; i++)
		{
			double s0 = x + w * double(i) / SLICES, s1 = x + w * double(i + 1) / SLICES;
			if (s0 >= right) break;
			double k01 = (i + 0.5) / SLICES;
			Slab(tw, x, y, w, h, int(s0), int(ceil(min(right, s1))), ByLevel(lo, mid, hi, min(k01, max(shown, 0.75))), 1.0, false);
		}
		if (full) Slab(tw, x, y, w, h, x, right, glow, 0.28 * beat, true);
		// the band: an eighth of the bar wide, sweeping left to right through the fill (brighter when full)
		double ph = (t % SWEEP) / SWEEP;
		double bw = w * 0.125;
		double bR = x + (w * shown + bw) * ph;
		double bL = bR - bw;
		if (bL < right)
			Slab(tw, x, y, w, h, int(max(x, bL)), int(min(right, bR)), glow, full ? 0.55 : 0.45, true);
		if (!full)
		{
			// the edge: a bright line where the fill ends, breathing
			double ga0 = 0.55 + 0.45 * sin(t * 12.0);
			Screen.DrawThickLine(int(right), int(y), int(right), int(y + h), max(1.0, w / 90.0), glow, int(255 * ga0));
		}
		else
		{
			// the glint: a narrow streak of white light running across the whole bar every few seconds
			double ga = (level.maptime % GLINT_EVERY) + frac;
			if (ga < GLINT_RUN)
			{
				double gw = w * 0.06;
				double gR = x + (w + gw) * (ga / GLINT_RUN);
				Slab(tw, x, y, w, h, int(gR - gw), int(gR), Color(255, 255, 255, 255), 0.85, true);
			}
		}
	}

	// ---- the icon at its left: dim, the lit one rising from the bottom with the fill; full, it beats ----
	ui void BarIcon(Name dim, Name lit, double x, double y, double h, double shown, bool full, Color hi, double t)
	{
		TextureID k0 = Tex(dim);
		TextureID k1 = Tex(lit);
		if (!k0.IsValid() || !k1.IsValid()) return;
		double beat = full ? 0.5 + 0.5 * sin(t * BEAT) : 0.0;
		double kx, ky, ks;
		[kx, ky, ks] = SkullRect(x, y, h);
		Vector2 kz = TexMan.GetScaledSize(k1);
		if (shown < 0.999)
			Screen.DrawTexture(k0, false, kx, ky, DTA_DestWidthF, ks, DTA_DestHeightF, ks, DTA_Alpha, 0.95);
		// the lit one from the bottom up to the fill, cropped from the source in whole texels (crisp pixel art)
		int rows = int(round(kz.y * shown));
		if (rows > 0)
		{
			double top = ky + ks * (1.0 - rows / kz.y);
			Screen.DrawTexture(k1, false, kx, top, DTA_DestWidthF, ks, DTA_DestHeightF, ky + ks - top,
				DTA_SrcY, kz.y - rows, DTA_SrcHeight, double(rows), DTA_Alpha, 0.95);
		}
		if (full)
			Screen.DrawTexture(k1, false, kx, ky, DTA_DestWidthF, ks, DTA_DestHeightF, ks, DTA_Color, hi,
				DTA_Alpha, 0.45 * beat, DTA_LegacyRenderStyle, STYLE_Add);
	}

	// ---- THE BIG BOSS BAR (bigboss.zs; owner 2026-11-16 08:40) -------------------------------------------------------------
	// Beside the Boss meter, the same size and made the same way (BarBody, BarIcon): BLACK WITH A RED EDGE (owner 11-16
	// 09:5x; gold before, provisional); its icon the Big Boss's skull (RSQMBEK0 dim / RSQMBEK1 lit, tools/gen_exbar.py: the
	// crowned skull in black, edged red, a ruby in its crown), filling with it. +25% a Boss won: the fill
	// glides up over 20 tics as the meter's does. Full (a Big Boss due): the beat, the brighter band and the glint, as the
	// Boss meter full. Hidden with the meter (during a fight, Show Meter off), and with Big Boss (rsqmb_ex) off.
	ui double exHud;
	ui double exLastT;            // a new map or a load (its time went back): the bar shows what it holds at once, no glide
	static ui bool ExShown() { return ExOn(); }
	// the pair's x: the Boss meter's bar and the Big Boss bar's, each row (icon, gap, bar) PGAP bar thicknesses apart, the
	// pair centred where the meter alone is drawn, kept inside the safe area
	const PGAP = 1.2;
	// BESIDE SCORE (2026-11-23): the Boss meter keeps its place against Score's bar and the Big Boss bar follows on its right
	// (MeterRect sized the pair to fit); before, the pair was centred where the meter alone would be
	static ui double, double PairX(double x, double w, double h)
	{
		double rw = h * (SKULL + KGAP) + w;
		return x, x + rw + h * PGAP;
	}
	static ui double, double PairXCentred(double x, double w, double h)
	{
		double rw = h * (SKULL + KGAP) + w;
		double off = (rw + h * PGAP) * 0.5;
		double sw = Screen.GetWidth();
		double f = clamp(CF('rsq_ui_inset', 0.04), 0.0, 0.3);
		double sx = sw * f, aw = sw * (1 - 2 * f);
		double left = x - h * (SKULL + KGAP) - off, right = x + w + off;
		double shift = 0;
		if (left < sx) shift = sx - left;
		else if (right > sx + aw) shift = sx + aw - right;
		return x - off + shift, x + off + shift;
	}
	ui void DrawExBar(RenderEvent e, TextureID te, TextureID tw, double x, double y, double w, double h, double t, double dt)
	{
		let m = RSQMB_Meter(players[consoleplayer].mo.FindInventory("RSQMB_Meter"));
		double fill = m ? clamp(m.exFill / 1000.0, 0.0, 1.0) : 0.0;
		bool ready = m && m.exReady;
		if (ready) fill = 1.0;
		if (t < exLastT) exHud = fill;
		exLastT = t;
		if (fill > exHud) exHud = min(fill, exHud + dt / 20.0);
		else exHud = fill;
		bool full = ready && exHud >= 0.999;
		// BLACK WITH A RED EDGE (owner 11-16 09:5x; was gold, provisional): the fill near black in its steps (the blocks still
		// read), the band, the breathing edge and the beat in red, and a red border round the bar, so it never reads as the
		// Boss meter beside it (red while it fills, gold when full)
		Color lo = Color(255, 8, 6, 8), mid = Color(255, 26, 20, 24), hi = Color(255, 54, 40, 46);
		Color red = ready ? Color(255, 255, 44, 30) : Color(255, 230, 28, 22);
		BarBody(te, tw, x, y, w, h, exHud, full, lo, mid, hi, red, t, e.FracTic);
		// the red border (thick lines: no clip rectangle, it shows on the projected HUD in VR)
		double bt = max(1.0, h / 7.0);
		int ba = int(255 * (full ? 0.75 + 0.25 * sin(t * BEAT) : 0.85));
		Screen.DrawThickLine(x, y, x + w, y, bt, red, ba);
		Screen.DrawThickLine(x, y + h, x + w, y + h, bt, red, ba);
		Screen.DrawThickLine(x, y, x, y + h, bt, red, ba);
		Screen.DrawThickLine(x + w, y, x + w, y + h, bt, red, ba);
		BarIcon("RSQMBEK0", "RSQMBEK1", x, y, h, exHud, full, red, t);
	}

	// ============================================================================
	// WHAT THE MINIBOSS BAR (bossbar.zs) TAKES FROM HERE. The fight's old HUD stack under RSQ Score (the thrall row, the
	// window bar, its bar with the skull and tier/Champion icons, the life bars: DrawStack, StackParts, StackRows,
	// StackRect, Box, Bar and their sizes) was replaced by the miniboss bar on 2026-11-12 and was called by nothing in
	// any pack; it was cut on 2026-11-12 (design/MINIBOSS_CLEANUP_AUDIT.md 3.2). Kept: who is being fought (StackBoss),
	// whether a fight is on the HUD (StackShown, also RSQMB_Service "meter.bottom" / "meter.x"), HD, RGBc and REFILL.
	// ============================================================================
	const REFILL = 20;      // tics a lost life's refill takes (bossbar.zs)

	static ui RSQMB_Handler HD() { return RSQMB_Handler(RSQMB_CvKeep.Handler("RSQMB_Handler")); }

	// whose bar is drawn once nothing is landing: the called-in miniboss being fought (the classic pick's nearest-miniboss
	// branch went with it, 2026-11-12)
	static ui RSQMB_Boss StackBoss(RSQMB_Handler hd)
	{
		if (hd.bfBoss && !hd.bfBoss.done && hd.bfBoss.mb) return hd.bfBoss;
		return null;
	}

	// a miniboss fight on the HUD now (landing or bound): the miniboss bar is drawn (bossbar.zs) and the meter hides
	static ui bool StackShown()
	{
		// (Show Meter, rsqmb_bf_hud, hides the METER only: the Boss bar of a fight on is always drawn, MB10 2026-11-16; screen
		// size 12 still hides it, as it hides Score's HUD: RenderOverlay)
		if (!BfOn()) return false;
		let hd = HD();
		if (!hd) return false;
		if (hd.arrPhase != 0) return true;   // from the call-in: the bar grows from a sliver before anyone lands (owner 11-12 14:11)
		return StackBoss(hd) != null;
	}

	static ui Color RGBc(int rgb) { return Color(255, (rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255); }
}
