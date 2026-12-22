// THE COUNTDOWN BAR (owner, 2026-11-03 19:06: "another UI bar ... Horizontal, and count down whenever we slow time outside
// of player choice"; 2026-11-05 03:55: "remove both sidebars, use our new slowdown timer bar for all slowmo, when player
// triggers it, it starts full, and drains for however long the player has set it to").
//
// WHEN (owner 2026-11-06: "RIGHT = the automatic slow-mo countdown, shown ONLY while the game has slowed time by itself"):
// the countdown runs for EVERY slow motion (clock.zs); with Adrenaline on the bar SHOWS only while an automatic trigger
// let it in (clock.cdAuto); with Adrenaline off it shows for every slow motion (ShowsFor).
// The stored slow-mo bar (the adrenaline meter) is drawn here too, at its left. Before 11-06: EVERY slow motion, from any source (clock.zs CountdownStart / CountdownTick): his key, the wrist cross, its burst,
// the Wheel, the shootdodge, and every pulse (a kill moment or shove, the cigarette, the
// Bossfight landing, Score, Gun Bonsai VR, close-call, reload, any mod through rsm_pulse or the named door). It starts
// full and holds the REAL time left until the world is at full speed (the hold, then the ease out), empties evenly to zero
// (level.maptime is never slowed, and the frame's FracTic makes it smooth), then fades. A slow that starts or pushes the end
// later refills it to the new time left, with a glint. A held slow with no end of its own (the key, the Wheel, a dodge in
// the air) drains the adrenaline meter's time with Adrenaline on, and sits full until let go with it off.
// WHERE and SIZE below are the bars' place WITHOUT RSQ Miniboss; with it, Slot() sets both to the Miniboss meter's slot.
// WHERE: centred under RSQ Score's bar and above its combo rows, read by name (RS_ScoreService "hud.cx" /
// "hud.bar.bottom"; Score moves its rows below this slot, asking "countdown.bottom" back). Without Score, the spot Score's
// defaults would put its bar on. Kept inside the series' safe area (rsq_ui_inset).
// SIZE (owner 11-05: "smaller than the score, neatly fitting centered under it score bar"): 0.8 of Score's bar thickness x
// Bar Size / 1.5, 11:112; the row (hourglass + bar) never wider than Score's bar, centred on it; it follows Score's scale. An original pixel-art hourglass (RSQSMHG, gen_gauges.py) at its left, the skull's size.
// LOOK: coldcite's Top HP Bars bar (the gauges' family and their rim and well, VisualRewards/tools/gen_gauges.py; owner 11-05:
// "all four of these bars should be visually consistent"), tinted Green or the chosen colour (Random: a
// fresh one each time it appears), darker as it empties. Alive (Bar Animation): a light band sweeps along the fill, the
// fill's end breathes, a refill glints.
// VR: every piece is a quad cropped from the SOURCE (DTA_SrcX / DTA_SrcWidth + DTA_DestWidthF) or a thick line: no clip
// rectangle, whose scissor misses the projected HUD in VR (the old side gauge's Slab, commit ff21977ce).
// WHERE THE ROWS GO, WORKED OUT ONCE A TIC (structure lane, 2026-12-21). The slot asks RSQ Score for its bar and RSQ Miniboss
// for its meter by name, and was worked out twice a frame: for these bars and for RSQ Score's rows ("countdown.bottom").
// What it reads only changes in a menu or as the hand gauges come and go, so an answer serves KEEP tics (a menu, the map, a
// new screen size or view size ask at once). A Service because it is
// the one kind of object every scope can keep.
class RSQSM_HudKeep : Service
{
	int sAt, sSig, sW, sH; double sk, cx, y, h;      // the kept slot, and the glide it was worked out for
	int bAt, bSig, bW, bH, bottom;                   // the kept "countdown.bottom"
	const KEEP = 6;
	// a picture by name, found once for the session (a look by name costs more than drawing the bar)
	private Map<Name, int> picAt; private Array<TextureID> pics;
	static ui TextureID Pic(Name n)
	{
		let k = Get();
		if (!k) return TexMan.CheckForTexture(n, TexMan.Type_Any);
		int i; bool ok;
		[i, ok] = k.picAt.CheckValue(n);
		if (ok) return k.pics[i];
		TextureID t = TexMan.CheckForTexture(n, TexMan.Type_Any);
		k.picAt.Insert(n, k.pics.Size()); k.pics.Push(t);
		return t;
	}
	static clearscope RSQSM_HudKeep Get() { return RSQSM_HudKeep(Service.Find("RSQSM_HudKeep")); }
	static ui int Sig() { return 1 | (menuactive != Menu.Off ? 2 : 0) | (automapactive ? 4 : 0) | (gamestate == GS_LEVEL ? 8 : 0) | (screenblocks << 4); }
}

class RSQSM_Countdown : StaticEventHandler
{
	const FADE_IN = 5.0;      // tics
	const FADE_OUT = 14.0;    // tics (0.4 s)
	const REFILL = 8.0;       // tics for a refill to climb the whole bar
	const GLINT = 12.0;       // tics a refill's glint lasts
	const SWEEP = 52.0;       // tics for the band to cross the fill (1.5 s)
	const SLICES = 8;
	const RANDOM = 98;
	const GLIDE = 6.0;        // tics for the stored bar to glide aside (or back) as the countdown comes and goes

	ui double shown;          // the fraction drawn (a refill climbs to the clock's; emptying follows it exactly)
	ui double lastT;
	ui int lastStart;

	static clearscope double UCv(Name n, double d) { let c = RSQSM_CvKeep.Get(n, players[consoleplayer]); return c ? c.GetFloat() : d; }
	static clearscope double SCv(Name n, double d) { let c = RSQSM_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static clearscope bool Enabled() { return UCv("rsqsm_cdbar", 1) != 0; }
	// WHICH SLOWS SHOW THE BAR (owner 11-06 07:00): with Adrenaline off, every slow motion, his own too (the key, the wrist
	// cross and its burst, the Wheel, a shootdodge, the cigarette, a shove, a parry or block,
	// Miniboss's Bossfight landing) as well as every automatic one; with Adrenaline on, only an automatic one (his own
	// spends the stored bar, which is then the meter)
	static clearscope bool ShowsFor(RSQSM_Clock clock) { return clock && (clock.cdAuto || (rsqsm_adrenaline ? 1.0 : 0.0) == 0); }

	// ---- where it goes, in screen pixels ------------------------------------------------------------------------------
	// TWO BARS SIDE BY SIDE (owner 2026-11-06, his approved layout): under the SCORE word, then RSQ Miniboss's Bossfight bar,
	// then a pair: LEFT the stored slow-mo (the adrenaline meter, the old charge bar back), RIGHT this countdown, which shows
	// only while the game slowed time by itself. One bar alone is centred; when the second appears the pair glides so the
	// two together are centred. Each is a row: an hourglass (the same icon, its trim recoloured: black for stored, brown
	// for the countdown), a gap, the bar. The two rows are always the same size, so a bar never changes size when the other
	// comes or goes.
	// SIZE (owner 11-05: "smaller than the score, neatly fitting centered under it score bar"): the PAIR is sized from RSQ
	// Score's bar (its thickness x ROWK x Bar Size / 1.5) and never wider than that bar; it follows Score's scale, Text
	// Size and screen shape. Clear of the side gauges' lanes (RSQ Gun Bonsai VR's Berserk gauges stand 2.5 to 3.5 gauge
	// widths in from each side; 4 kept clear): where Score sits near one, the pair shrinks rather than leaving Score's centre.
	// LINED UP WITH THE BOSSFIGHT METER (owner 11-05: "always line up, whatever Meter Size and Bar Size are set to"): while
	// RSQ Miniboss's meter shows above (RSQMB_Service "meter.x" / "meter.w" / "meter.h", ui, by name), each row is the
	// meter's row's size and the row (or pair) is centred under it (owner 11-09, Slot below; before, the pair spanned it).
	const GLASS = 1.6;       // the hourglass: a square GLASS x the bar's thickness (the skull's size) ...
	const KGAP = 0.3;        // ... KGAP left of its bar
	const ROWK = 0.8;        // the bar's thickness against Score's bar (8 of 120): smaller than Score
	const PGAP = 1.2;        // the gap between the two rows, in bar thicknesses
	const PER = 112.0 / 11.0 + 1.6 + 0.3;   // one row's width per pixel of bar thickness (bar + GLASS + KGAP)
	// the slot: the pair's centre x, the bars' top y, their thickness h
	// SAME SIZE AS THE BOSSFIGHT METER (owner 2026-11-09 04:49: "our adrenaline bar, the world slomo bar, and the miniboss
	// bar need to be the same size, and the two timer bars live next to each other, centered under the miniboss bar (when
	// both are drawn); otherwise we only ever see the miniboss bar and our adrenaline bar"). Each row (hourglass + bar) is
	// now exactly the meter's row (skull + bar): the same thickness and bar width. One row alone sits centred under the
	// meter's row; two sit side by side, the pair centred under it (the pair is wider than the meter: that is the point,
	// each bar the meter's size). Was (11-05/11-06): the PAIR spanned the meter's row, so each bar was half its size.
	// While the meter hides (RSQ Miniboss off, or its Bossfight running), the rows keep the size the meter's own
	// formula gives (hud.zs MeterRect: Score's bar x ROWK x Meter Size / 1.5, clear of the side lanes), so nothing
	// jumps when the meter comes back. Bar Size (rsqsm_cdbar_size) only applies without RSQ Miniboss.
	// BESIDE THE SCORE BAR, ON ITS LEFT (owner 2026-11-23 06:54: "we need to move our adrenaline bar and the miniboss bar to
	// the left and right of the score bar"): the row (or the pair) ends a little left of RSQ Score's bar, centred on its
	// height; RSQ Miniboss's meter takes the right side the same way (its hud.zs MeterRect). k is the pair's glide (0 one row,
	// -1 both rows): the rows grow outward, so the row nearest Score never moves. Same size as the Boss meter's row (its
	// "meter.h", by name; without RSQ Miniboss its formula); where the room to the left-hand gauges' lane is short, both
	// rows shrink so the pair fits.
	const SIDE_GAP = 0.8;
	// THE CONTEXTUAL ROW UNDER THE ADRENALINE ROW (owner 2026-11-23 07:52: "the contextual slo mo bar has to live under our
	// adrenaline bar, and always say what is causing the contextual slow mo"): the adrenaline (stored) row sits in the slot
	// beside Score; the contextual (countdown) row is always ROW2 bar thicknesses under it, at the same x, whether or not the
	// adrenaline row shows, and its cause line under it. No side-by-side pair, no glide.
	const ROW2 = 1.9;    // between Score's bar and the rows, in bar thicknesses (Miniboss's the same)
	static ui double, double, double Slot(double k = 0)
	{
		let kp = RSQSM_HudKeep.Get();
		int kw = Screen.GetWidth(), kh = Screen.GetHeight(), sig = RSQSM_HudKeep.Sig();
		if (kp && kp.sSig == sig && gametic - kp.sAt < RSQSM_HudKeep.KEEP && gametic >= kp.sAt && kp.sk == k && kp.sW == kw && kp.sH == kh) return kp.cx, kp.y, kp.h;
		double cx, y, h;
		[cx, y, h] = WorkOutSlot(k);
		if (kp) { kp.sSig = sig; kp.sAt = gametic; kp.sk = k; kp.sW = kw; kp.sH = kh; kp.cx = cx; kp.y = y; kp.h = h; }
		return cx, y, h;
	}
	static ui double, double, double WorkOutSlot(double k)
	{
		double sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double f = clamp(SCv("rsq_ui_inset", 0.04), 0.0, 0.3);
		double sx = sw * f, sy = sh * f, aw = sw * (1 - 2 * f), ah = sh * (1 - 2 * f);
		double cx, below, sbw;
		[cx, below, sbw] = ScoreSpot2();
		double h = 0;
		let mb = RSQSM_Lookup.Find("RSQMB_Service").Next();
		if (mb) h = mb.GetDoubleUI("meter.h", "", 0, 0, null);
		if (h <= 0)
		{
			// the meter's own formula (Miniboss hud.zs MeterRect), with its Meter Size when RSQ Miniboss is loaded
			let ms = RSQSM_CvKeep.Get("rsqmb_bf_hud_size", players[consoleplayer]);
			double size = ms ? ms.GetFloat() : UCv("rsqsm_cdbar_size", 1.5);
			h = sbw * 8.0 / 120.0 * ROWK * (clamp(size, 0.5, 2.5) + 0.3) / 1.5;
		}
		double sbh = sbw * 8.0 / 120.0;
		double midY = below - sbh * 0.5;
		double lane = ah * 0.32 * clamp(SCv("rsq_ui_hud_scale", 1.5), 0.4, 2.5) * 11.0 / 112.0 * 4.0;
		double right = cx - sbw * 0.5 - h * SIDE_GAP;            // the rows' right end
		double need = PER;                                        // one row wide: the contextual row lives UNDER the adrenaline row (owner 2026-11-23 07:52)
		double room = right - (sx + lane);
		if (room < h * need) room = right - sx;
		if (room > 0 && h * need > room) h = room / need;
		right = cx - sbw * 0.5 - h * SIDE_GAP;
		double rw = h * PER;
		double ccx = right - rw * 0.5 + (rw + h * PGAP) * 0.5 * k;
		return ccx, clamp(midY - h * 0.5, sy, sy + ah - h), h;
	}
	// (until 2026-11-23 the rows were centred under the Boss meter, under Score)
	// a row's place: k 0 alone (centred), -1 the pair's left, 1 the pair's right; between (-1..0) while it glides. Answers
	// the BAR's x, y, w, h (the hourglass sits at its left, GlassRect)
	static ui double, double, double, double RowRect(double cx, double y, double h, double k)
	{
		double rw = h * PER;
		double off = (rw + h * PGAP) * 0.5 * k;        // a row's centre moves half a row and half the gap each way
		double rx = cx + off - rw * 0.5;
		return rx + h * (GLASS + KGAP), y, h * 112.0 / 11.0, h;
	}
	static ui double, double, double GlassRect(double x, double y, double h)
	{
		double s = h * GLASS;
		return x - s - h * KGAP, y + (h - s) * 0.5, s;
	}
	// the pixel row under the pair (the hourglass hangs a little under the bar; under the cause line while one shows):
	// RSQSM_Service "countdown.bottom"
	static ui int Bottom()
	{
		let kp = RSQSM_HudKeep.Get();
		int kw = Screen.GetWidth(), kh = Screen.GetHeight(), sig = RSQSM_HudKeep.Sig();
		if (kp && kp.bSig == sig && kp.bAt == gametic && kp.bW == kw && kp.bH == kh) return kp.bottom;
		int b = WorkOutBottom();
		if (kp) { kp.bSig = sig; kp.bAt = gametic; kp.bW = kw; kp.bH = kh; kp.bottom = b; }
		return b;
	}
	static ui int WorkOutBottom()
	{
		double cx, y, h;
		[cx, y, h] = Slot();
		double bot = y + h * (1.0 + (GLASS - 1.0) * 0.5);
		let clock = RSQSM_Clock(RSQSM_CvKeep.Handler("RSQSM_Clock"));
		bool cd = clock && Enabled() && ShowsFor(clock) && (clock.cdOn || CauseShown() != "");
		if (cd) bot = y + h * ROW2 + h * (1.0 + (GLASS - 1.0) * 0.5) + h * (CAUSE_GAP + CAUSE_H);
		return int(ceil(bot));
	}

	// (THE DOWN BAR, v2, IS GONE: v3, owner 2026-11-07, draws DOWN's clock and bars on its own panel, downhud.zs.)

	// THE CAUSE LINE (owner 2026-11-06: "under the right-hand automatic countdown bar, while it runs, one short line naming
	// what caused it ... in the same style as Miniboss's blocker text under its bar"): RSQ Miniboss's wait line's look
	// (hud.zs: NewSmallFont, white on a black drop shadow, letters 0.8 of the bar's thickness, 0.15 of it under the icon,
	// centred on the row from the icon to the bar's end, shrunk to fit it). The clock's cdCause, while the countdown bar shows
	// (it fades with the bar and is gone with it).
	const CAUSE_GAP = 0.15;
	const CAUSE_H = 1.1;     // owner 11-12 01:24: "a little larger to easier to read" (was 0.8)
	static ui String CauseShown()
	{
		if (!Enabled()) return "";
		let clock = RSQSM_Clock(RSQSM_CvKeep.Handler("RSQSM_Clock"));
		if (!clock || !ShowsFor(clock)) return "";
		if (clock.cdOn) return CauseOf(clock);
		double age = level.maptime - clock.cdEndTic;
		return (clock.cdEndTic > 0 && age >= 0 && age < FADE_OUT) ? CauseOf(clock) : "";
	}
	// what the contextual bar says: its cause, never nothing (owner 2026-11-23 07:52: "always say what is causing")
	static ui String CauseOf(RSQSM_Clock clock)
	{
		String c = clock ? clock.cdCause : "";
		String t = c;
		t.Replace(" ", "");
		return t == "" ? "SLOW MOTION" : c;
	}
	// a word in the SOTN look, in screen pixels: hp its height, (x, y) its top left; returns its width. measure: the
	// width only. (The routine of Gun Bonsai VR's legendoom.zs Sotn, in pixels.)
	static ui double SotnLine(String word, double x, double y, double hp, Color top, Color bot, double a, bool measure)
	{
		word = word.MakeUpper();
		double px = hp / 48.0;                    // screen pixels per glyph texel (a glyph cell is 48 texels tall)
		double gap = max(1.0, hp / 12.0), edge = max(1.0, hp / 14.0);
		double cx = x;
		for (int i = 0; i < int(word.Length()); i++)
		{
			int c = word.ByteAt(i);
			TextureID t;
			if (c >= 33 && c <= 96) t = RSQSM_HudKeep.Pic(String.Format("QVW%03d", c));
			if (c < 33 || c > 96 || !t.IsValid()) { cx += hp * 0.5 + gap; continue; }
			Vector2 ts = TexMan.GetScaledSize(t);
			double gw = ts.x * px, gh = ts.y * px, half = ts.y * 0.5;
			if (!measure)
			{
				for (int dx = -1; dx <= 1; dx++) for (int dy = -1; dy <= 1; dy++)
				{
					if (!dx && !dy) continue;
					Screen.DrawTexture(t, false, cx + dx * edge, y + dy * edge, DTA_DestWidthF, gw, DTA_DestHeightF, gh, DTA_TopLeft, true,
						DTA_FillColor, 0xFF08080A, DTA_Alpha, a);
				}
				for (int part = 0; part < 2; part++)
				{
					Color col = part ? bot : top;
					double sy = part ? half : 0;
					double dy2 = y + (part ? gh * 0.5 : 0);
					Screen.DrawTexture(t, false, cx, dy2, DTA_DestWidthF, gw, DTA_DestHeightF, gh * 0.5, DTA_TopLeft, true,
						DTA_SrcY, sy, DTA_SrcHeight, half, DTA_Color, col | 0xFF000000, DTA_Alpha, a);
				}
			}
			cx += gw + gap;
		}
		return max(0.0, cx - x - gap);
	}
	static ui void DrawCause(String why, double x, double y, double w, double h, double alpha)
	{
		if (why == "" || alpha <= 0.01) return;
		double gx, gy, gs;
		[gx, gy, gs] = GlassRect(x, y, h);
		double gl = x, gw = w;     // centred under the BAR itself (owner 11-09: "centered under the green bar"; was the whole row, hourglass included)
		// THE SOTN LOOK (owner 11-12 01:24: "for the world slomo bar i want the reason-text to have our SOTN styling to it,
		// and be a little larger"): the series' two-tone word (RSQ VisualRewards' QVW glyphs, each letter's top half pale
		// gold and its bottom half orange on a near-black outline, as THREAT! and Gun Bonsai VR's card title), at CAUSE_H of
		// the bar's thickness, shrunk to fit the bar. Without RSQ VisualRewards (no QVW glyphs): the plain line below.
		// CODE ONLY, NOT COMPILED OR SHOWN (owner 11-12 01:19: no rig runs).
		if (RSQSM_HudKeep.Pic("QVW065").IsValid())
		{
			double hp = h * CAUSE_H;
			double sw = SotnLine(why, 0, 0, hp, 0, 0, 0, true);
			if (sw > gw && sw > 0) { hp *= gw / sw; sw = gw; }
			double sy0 = max(y + h, gy + gs) + h * CAUSE_GAP;
			SotnLine(why, gl + (gw - sw) * 0.5, sy0, hp, 0xFFFFEC78, 0xFFF09614, alpha, false);
			return;
		}
		Font fnt = NewSmallFont;
		double s = (h * CAUSE_H) / max(1, fnt.GetHeight());
		double tw2 = fnt.StringWidth(why) * s;
		if (tw2 > gw) { s *= gw / tw2; tw2 = gw; }
		double vw = Screen.GetWidth() / s, vh = Screen.GetHeight() / s;
		double tx = (gl + (gw - tw2) * 0.5) / s, ty = (max(y + h, gy + gs) + h * CAUSE_GAP) / s;
		Screen.DrawText(fnt, Font.CR_BLACK, tx + 1, ty + 1, why, DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_Alpha, 0.8 * alpha);
		Screen.DrawText(fnt, Font.CR_WHITE, tx, ty, why, DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_Alpha, alpha);
	}
	// either bar can show: the countdown's row, or the stored bar's (it needs Adrenaline on: without it nothing is stored)
	static clearscope bool StoreOn() { return UCv("rsqsm_storebar", 1) != 0 && (rsqsm_adrenaline ? 1.0 : 0.0) != 0; }
	static clearscope bool AnyOn() { return Enabled() || StoreOn(); }

	// RSQ Score's bar: its centre, its bottom edge and its width, in screen pixels, asked by name; without Score (or an older
	// one that does not answer), where Score's own defaults (x 85, y 10, scale 150, bar 120) put it (Score hud.zs)
	// RSQ MINIBOSS'S BOSSFIGHT METER (owner 11-05: under the score, above this bar) sits between: asked by name
	// (RSQMB_Service "meter.bottom", screen pixels, -1 off; under its wait line while one shows), this row goes under it.
	static ui double, double, double ScoreSpot()
	{
		double cx, bot, bw;
		[cx, bot, bw] = ScoreSpot2();
		let m = RSQSM_Lookup.Find("RSQMB_Service").Next();
		if (m) { int mb = m.GetIntUI("meter.bottom", "", 0, 0, null); if (mb > bot) bot = mb; }
		return cx, bot, bw;
	}
	static ui double, double, double ScoreSpot2()
	{
		let s = RSQSM_Lookup.Find("RS_ScoreService").Next();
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
		return cx * W / scw, (cy + 17) * H / sch, 120.0 * W / scw;     // the bracket (8 tall) is centred 13 under Score's centre
	}
	static ui double Coord(int pos, double range, double padding, double downshift)
	{
		double safe = range - ((range > padding) ? padding : 0.0);
		return safe * (clamp(pos, 0, 100) / 100.0) + (range - safe) * 0.5 - downshift * 0.5;
	}

	// ---- its colour: the palette the series' new colour rows share (VisualRewards tools/gen_dn_art.py PALETTE) ----------
	static ui Color Pal(int i)
	{
		static const int P[] = { 0xFFFFFF, 0xB3BDD1, 0xFFEB38, 0xFFBD2E, 0xFF7A14, 0xFF291A, 0xDB0A42, 0xFF80C2, 0xFF2EF2,
			0xC299FF, 0x943DFF, 0x3D66FF, 0x70C2FF, 0x14F2FF, 0x14CCA3, 0x33FF4D, 0xB8FF24 };
		int v = P[clamp(i, 0, P.Size() - 1)];
		return Color(255, (v >> 16) & 255, (v >> 8) & 255, v & 255);
	}
	static ui Color BarColor(int startTic)
	{
		int i = int(UCv("rsqsm_cdbar_color", 15));
		if (i == RANDOM) i = ((startTic * 7919 + 13) % 17 + 17) % 17;   // a fresh colour each time the bar appears
		return Pal(i);
	}

	ui double pairK;          // 0 the stored bar alone and centred, -1 it has glided left to make room for the countdown

	override void RenderOverlay(RenderEvent e)
	{
		if (gamestate != GS_LEVEL || !playeringame[consoleplayer] || !players[consoleplayer].mo) return;
		if (screenblocks > 11 || automapactive || menuactive != Menu.Off) return;   // nothing over a menu (owner 11-11)
		let clock = RSQSM_Clock(RSQSM_CvKeep.Handler("RSQSM_Clock"));
		if (!clock || (clock.rival && (rsm_yield ? 1.0 : 0.0) != 0)) return;
		if (!AnyOn()) return;
		double t = level.maptime + e.FracTic;
		double dt = clamp(t - lastT, 0.0, 3.0);
		lastT = t;

		// THE COUNTDOWN (right): only while the slow running now (or easing out) was let in by an automatic trigger
		double alpha = 0, target = 0;
		bool cdVis = false;
		if (clock.cdOn)
		{
			double left = max(0.0, clock.cdLeft - e.FracTic);
			target = clock.cdTotal > 0 ? clamp(left / clock.cdTotal, 0.0, 1.0) : 1.0;
			if (clock.cdStartTic != lastStart) { lastStart = clock.cdStartTic; shown = target; }
			if (ShowsFor(clock))
			{
				cdVis = true;
				alpha = clamp((t - max(clock.cdStartTic, clock.cdAutoTic)) / FADE_IN, 0.0, 1.0);
			}
		}
		else
		{
			double age = t - clock.cdEndTic;
			if (ShowsFor(clock) && clock.cdEndTic > 0 && age < FADE_OUT && age >= 0) { cdVis = true; alpha = 1.0 - age / FADE_OUT; }
			target = 0;
			if (!cdVis) shown = 0;
		}
		if (!Enabled()) cdVis = false;
		// emptying follows the clock exactly; a refill climbs to it over REFILL tics
		if (target > shown) shown = min(target, shown + dt / REFILL);
		else shown = target;

		bool stVis = StoreOn();
		// the glide: the stored bar moves aside over GLIDE tics when the countdown appears, and back when it has gone
		double want = 0.0;          // no glide: the contextual row is under the adrenaline row (ROW2)
		if (pairK > want) pairK = max(want, pairK - dt / GLIDE);
		else pairK = min(want, pairK + dt / GLIDE);
		if (!cdVis && !stVis) return;

		TextureID te = RSQSM_HudKeep.Pic("RSQSMHE");
		TextureID tw = RSQSM_HudKeep.Pic("RSQSMHW");
		if (!te.IsValid() || !tw.IsValid()) return;
		double cx, y, h;
		[cx, y, h] = Slot(pairK);   // beside Score: the pair's middle moves with the glide, the row nearest Score stays
		bool anim = UCv("rsqsm_cdbar_anim", 1) != 0;
		double x, w;

		if (stVis)
		{
			// THE STORED SLOW-MO (left; the old charge bar, owner 11-06 "the bar showing how much SlowMo we've built up"): the
			// adrenaline meter 0..100, its old colours (deep blue empty, electric cyan half, near white full). Dim below
			// Adrenaline to Start (a white tick marks that line), pulsing while slow motion spends it.
			double frac = clamp(clock.adr / 100.0, 0.0, 1.0);
			double need = clamp(rsqsm_adr_min, 0, 100) / 100.0;
			bool spending = clock.on;
			for (int n = 0; n < MAXPLAYERS; n++) if (clock.dodgeTic[n] > 0) spending = true;
			double sa = frac < need ? 0.5 : 1.0;
			if (spending) sa *= 0.75 + 0.25 * sin(t * 20.0);
			[x, y, w, h] = RowRect(cx, y, h, pairK);
			Draw(te, tw, x, y, w, h, frac, Color(255, 30, 60, 200), Color(255, 60, 220, 255), Color(255, 225, 250, 255),
				sa, anim, 0, t, 1.0);
			if (need > 0.001)
			{
				int tx = int(x + w * need);
				Screen.DrawThickLine(tx, int(y - h * 0.3), tx, int(y + h * 1.3), max(1.0, w / 112.0), 0xFFFFFFFF, int(255 * 0.8));
			}
			DrawGlass("RSQSMHS", x, y, h, 0.95);
		}
		if (cdVis)
		{
			double y0 = y;
			[x, y, w, h] = RowRect(cx, y0 + h * ROW2, h, 0.0);
			Color mid = BarColor(clock.cdStartTic);
			Color lo = Color(255, int(mid.r * 0.30), int(mid.g * 0.30), int(mid.b * 0.30));
			Color hi = RSQSM_BarLife.Mix(mid, Color(255, 255, 255, 255), 0.6);
			double glint = 0;
			if (anim && clock.cdOn && clock.cdRefillTic > 0)
			{
				double ga = t - clock.cdRefillTic;
				if (ga >= 0 && ga < GLINT) glint = 1.0 - ga / GLINT;
			}
			Draw(te, tw, x, y, w, h, shown, lo, mid, hi, alpha, anim, glint, t, alpha);
			// the hourglass at its left (owner 11-05: "hourglass icon by the slowdown bar"), the meter's skull's size and place
			DrawGlass("RSQSMHG", x, y, h, 0.95 * alpha);
			DrawCause(CauseOf(clock), x, y, w, h, alpha);
		}
	}
	static ui void DrawGlass(Name tex, double x, double y, double h, double a)
	{
		TextureID hg = RSQSM_HudKeep.Pic(tex);
		if (!hg.IsValid()) return;
		double gx, gy, gs;
		[gx, gy, gs] = GlassRect(x, y, h);
		Screen.DrawTexture(hg, false, gx, gy, DTA_DestWidthF, gs, DTA_DestHeightF, gs, DTA_Alpha, a);
	}

	// ONE COLUMN BAND of the bar drawn at x, y, w, h: screen columns a..b, cropped from the source and drawn as its own quad
	static ui void Slab(TextureID tw, double x, double y, double w, double h, double a, double b, Color c, double alpha, bool add)
	{
		a = max(a, x);
		b = min(b, x + w);
		if (b <= a) return;
		Vector2 ts = TexMan.GetScaledSize(tw);
		double srcx = (a - x) / w * ts.x, srcw = (b - a) / w * ts.x;
		if (add)
			Screen.DrawTexture(tw, false, a, y, DTA_DestWidthF, b - a, DTA_DestHeightF, h, DTA_SrcX, srcx, DTA_SrcWidth, srcw,
				DTA_Color, c, DTA_Alpha, alpha, DTA_LegacyRenderStyle, STYLE_Add);
		else
			Screen.DrawTexture(tw, false, a, y, DTA_DestWidthF, b - a, DTA_DestHeightF, h, DTA_SrcX, srcx, DTA_SrcWidth, srcw,
				DTA_Color, c, DTA_Alpha, alpha);
	}

	static ui void Draw(TextureID te, TextureID tw, double x, double y, double w, double h, double frac, Color lo, Color mid, Color hi,
		double alpha, bool anim, double glint, double t, double wellAlpha)
	{
		Screen.DrawTexture(te, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, 0.9 * wellAlpha);
		if (frac <= 0.001) return;
		double right = x + w * frac;
		// the fill in SLICES columns from the left, each tinted by its place: dark at the left end climbing toward light, so a
		// full bar shows the whole range and an emptying one darkens as it shrinks
		for (int i = 0; i < SLICES; i++)
		{
			double s0 = x + w * double(i) / SLICES, s1 = x + w * double(i + 1) / SLICES;
			if (s0 >= right) break;
			double mid01 = (i + 0.5) / SLICES;
			Slab(tw, x, y, w, h, int(s0), int(ceil(min(right, s1))), RSQSM_BarLife.ByLevel(lo, mid, hi, min(mid01, frac)), alpha, false);
		}
		if (glint > 0)
			Slab(tw, x, y, w, h, x, right, hi, 0.9 * glint * alpha, true);
		if (!anim) return;
		// the band: an eighth of the bar wide, sweeping left to right through the fill
		double ph = (t % SWEEP) / SWEEP;
		double bw = w * 0.125;
		double bR = x + (w * frac + bw) * ph;
		double bL = bR - bw;
		if (bL < right)
			Slab(tw, x, y, w, h, int(max(x, bL)), int(min(right, bR)), hi, 0.45 * alpha, true);
		// the edge: a bright line where the fill ends, breathing
		double glow = 0.55 + 0.45 * sin(t * 12.0);
		Screen.DrawThickLine(int(right), int(y), int(right), int(y + h), max(1.0, w / 90.0), hi, int(255 * glow * alpha));
	}
}

// THE FILL'S COLOUR STEPS (kept from the removed side gauge, gauge.zs, 11-05): lo at empty, mid at half, hi at full
class RSQSM_BarLife ui
{
	static Color Mix(Color a, Color b, double k)
	{
		k = clamp(k, 0.0, 1.0);
		return Color(255, int(a.r + (b.r - a.r) * k), int(a.g + (b.g - a.g) * k), int(a.b + (b.b - a.b) * k));
	}
	static Color ByLevel(Color lo, Color mid, Color hi, double f) { return f < 0.5 ? Mix(lo, mid, f * 2.0) : Mix(mid, hi, (f - 0.5) * 2.0); }
}
