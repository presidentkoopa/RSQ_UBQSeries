// ============================================================================
// RSQ_Miniboss -- THE MINIBOSS BAR on the HUD (owner 2026-11-12, mockup "E - Arrival" on the boss bar canvas, approved 15:07
// "Yes, build it"; its place, owner 05:56: "a hud boss health bar where Be Quick or Be Dead is").
//
// WHERE AND HOW BIG (owner 15:28: "why is the bar where it is and not where we agreed it would be"): where RSQ SlowMo's
// Be Quick or Be Dead panel stands, by the same rule (SlowMo/zscript/rsqsm/downhud.zs EyeMap and its placement): laid out
// in the mockup's own pixels and scaled as one piece to half of what you see in the headset eye, centred under your gaze,
// its foot where that panel's foot is, clear of the status bar and inside the series' safe area. While you are DOWN that
// panel has the spot and this bar steps aside.
// THE LOOK is the mockup's, piece for piece, from the same series art (tools/gen_bossbar.py bakes it):
//   the head     the crowned skull with the red crosshair over it (RSQMBHD), 150 x 150 at 14, 36;
//   the name     gold, the score font (MBFG glyphs), 32 high at 190, 44 ("<NAME> WARLORD", the clean name (BossName, owner 11-16 03:06), owner 14:11: not coloured);
//   the bar      540 x 30 at 186, 90, leaning 26 degrees: a white rim (#e8ecf4, 4), a dark well (#120e1a), the fill in its
//                colour (light at the top, deep at the foot), a dark red trail (#7c1422) where health just went;
//                guarded, a grey fill (#b9bdc8 / #8a8f9c / #6a6e7a); a white flash as it goes live;
//   GUARD        silver (MBFS glyphs), 22 high, ending at 706, over the bar's right end, while it cannot be hurt;
//   X2           gold, 30 high at 744, 90, while it has more than one bar;
//   the clock    96 x 38 at 826, 86: #1a0606 inside a #5a1410 rim, red (#ff3b30) seven-segment SS:hh (RSQ SlowMo's DOWN
//                readout's digits), from the bar's first frame to the fight's start, five seconds (owner 19:20; never in the fight, 15:36);
//   the thralls  a 150 x 16 bar each (rim 3) at y 238, 40 apart, centred under the miniboss bar; over each, side by side
//                and centred, its crosshair (RSQ SlowMo's DOWN crosshairs, RSQMBX, in its colour) and its Champion icon.
// THE ARRIVAL (owner 14:11): the bar appears as a sliver and grows outward, empty (BB_GROW); each thrall's bar and icons pop
// in as it lands; the miniboss lands, its head, name and X2 come in, and its bar charges over 3 seconds while the clock
// counts 03:00 down and nobody in the encounter acts or can be hurt (boss.zs ChargeStart / ChargeEnd); then it flashes into
// its colour. Timings are the mockup's (its 12 s loop).
// VR: boxes and textures only (no clip rectangle, no Screen.Dim).
// ============================================================================

// A BAR'S ROWS, KEPT (rebuild lane 2026-12-22). The leaning bar is rows 2 mockup pixels high, each a step further to the side, and
// every row up to five boxes (rim, well, trail, fill, flash): about 100 a frame with three thralls. The boxes are as they were, in
// the same order; their places are worked out when the bar moves or grows, the rows' colors when the bar's color changes.
// NOT ONE SHAPE A LAYER (Screen.DrawShape), which is less script still: the engine keeps a buffer on the card for every shape and
// makes it again at every change of color (v_2ddrawer.cpp AddShape), while boxes of one picture all go in one draw. It also hands
// a shape's color over with red and blue swapped.
class RSQMB_Bar ui
{
	const LEAN = 0.4877;     // tan 26 degrees
	private double gx, gy, gsx, gsy, gw, gh, gr, gg;      // what the rows were worked out for: place, scale, size, rim, grow
	private Array<double> x, y, k;                        // a row's left end and top, screen pixels; its height inside the rim, 0 to 1
	private int rows, r0, r1;                             // all of them; the first and the last inside the rim
	private double hh, wide, inner, rimX;                 // a row's height; the rim's and the well's width; the rim's own, screen pixels
	private Array<int> tone, tone2;                       // the rows' colors ...
	private int toneOf, tone2Of; private bool tube;       // ... and what they were worked out from (0: not yet)

	// x, y: the bar's own corner on the screen; sx, sy: screen pixels a mockup pixel
	void Place(double ax, double ay, double sx, double sy, double w, double h, double rim, double grow)
	{
		if (rows && ax == gx && ay == gy && sx == gsx && sy == gsy && w == gw && h == gh && rim == gr && grow == gg) return;
		gx = ax; gy = ay; gsx = sx; gsy = sy; gw = w; gh = h; gr = rim; gg = grow;
		rows = max(4, int(h / 2.0)); r0 = rows; r1 = -1;
		x.Clear(); y.Clear(); k.Clear(); toneOf = 0; tone2Of = 0;
		double rh = h / rows, gwide = w * grow, x0 = (w - gwide) * 0.5;
		hh = (rh + 0.4) * sy; wide = gwide * sx; inner = (gwide - 2 * rim) * sx; rimX = rim * sx;
		for (int r = 0; r < rows; r++)
		{
			double ym = r * rh + rh * 0.5;
			x.Push(ax + (x0 + (h * 0.5 - ym) * LEAN) * sx); y.Push(ay + r * rh * sy); k.Push((ym - rim) / max(1.0, h - 2 * rim));
			if (ym < rim || h - ym < rim) continue;
			r0 = min(r0, r); r1 = r;
		}
		if (inner <= 0) r1 = -1;
	}

	// THE SOTN GLASS TUBE (the boss bar in Richter's fight, owner 18:26): round across its height, dark at the edges, a bright
	// streak running its length a little above the middle
	private static Color TubeTone(Color c, double k)
	{
		double hl = (k - 0.3) / 0.13; hl = 1.0 / (1.0 + hl * hl * hl * hl);
		double ed = abs(k - 0.5) * 2.0; ed *= ed;
		return RSQMB_Handler.Mix(RSQMB_Handler.Mix(c, Color(255, 0, 0, 0), 0.55 * ed), Color(255, 255, 255, 255), 0.5 * hl);
	}
	private void Tones(Color c, bool asTube)
	{
		if (toneOf == int(c) && tube == asTube) return;
		toneOf = c; tube = asTube; tone.Resize(rows);
		if (asTube) { for (int r = r0; r <= r1; r++) tone[r] = TubeTone(c, k[r]); return; }
		// a thrall's: light at the top, deep at the foot
		Color top = RSQMB_Handler.Mix(c, Color(255, 255, 255, 255), 0.4), deep = RSQMB_Handler.Mix(c, Color(255, 0, 0, 0), 0.25);
		for (int r = r0; r <= r1; r++)
			tone[r] = k[r] < 0.45 ? RSQMB_Handler.Mix(top, c, k[r] / 0.45) : RSQMB_Handler.Mix(c, deep, (k[r] - 0.45) / 0.55);
	}

	// the trail to lag, the fill to frac, a white flash over it all
	void Draw(TextureID wh, double frac, Color c, double lag, double flash, double a, bool asTube)
	{
		if (a <= 0) return;
		frac = clamp(frac, 0.0, 1.0); lag = min(lag, 1.0);
		if (frac > 0.001) Tones(c, asTube);
		for (int r = 0; r < rows; r++)
		{
			double xx = x[r], yy = y[r];
			Screen.DrawTexture(wh, false, xx, yy, DTA_DestWidthF, wide, DTA_DestHeightF, hh, DTA_Color, 0xFFE8ECF4, DTA_Alpha, a);
			if (r < r0 || r > r1) continue;
			xx += rimX;
			Screen.DrawTexture(wh, false, xx, yy, DTA_DestWidthF, inner, DTA_DestHeightF, hh, DTA_Color, 0xFF120E1A, DTA_Alpha, a);
			if (lag > frac) Screen.DrawTexture(wh, false, xx + inner * frac, yy, DTA_DestWidthF, inner * (lag - frac), DTA_DestHeightF, hh, DTA_Color, 0xFF7C1422, DTA_Alpha, a);
			if (frac > 0.001) Screen.DrawTexture(wh, false, xx, yy, DTA_DestWidthF, inner * frac, DTA_DestHeightF, hh, DTA_Color, tone[r], DTA_Alpha, a);
			if (flash > 0.01) Screen.DrawTexture(wh, false, xx, yy, DTA_DestWidthF, inner, DTA_DestHeightF, hh, DTA_Alpha, a * flash);
		}
	}
	// the guard's gray over the fill, from the left
	void DrawGrey(TextureID wh, double frac, Color c, double a)
	{
		if (frac <= 0.001) return;
		if (tone2Of != int(c)) { tone2Of = c; tone2.Resize(rows); for (int r = r0; r <= r1; r++) tone2[r] = TubeTone(c, k[r]); }
		double w = inner * min(frac, 1.0);
		for (int r = r0; r <= r1; r++) Screen.DrawTexture(wh, false, x[r] + rimX, y[r], DTA_DestWidthF, w, DTA_DestHeightF, hh, DTA_Color, tone2[r], DTA_Alpha, a);
	}
}

// A WORD IN THE SCORE FONT, its letters found once (each was asked for by name, twice a frame). Places and widths are kept for a
// letter 48 high and scaled when drawn.
class RSQMB_BarWord ui
{
	String s, face;
	Array<TextureID> t;
	Array<double> x, w;
	double wide;
	void Say(String word, String set)
	{
		if (word == s && set == face) return;
		s = word; face = set; t.Clear(); x.Clear(); w.Clear(); wide = 0;
		for (int i = 0; i < int(word.Length()); i++)
		{
			int ch = word.ByteAt(i);
			if (ch >= 97 && ch <= 122) ch -= 32;
			TextureID g = TexMan.CheckForTexture(String.Format("%s%03d", set, ch), TexMan.Type_Any);
			if (ch == 32 || !g.IsValid()) { wide += 18; continue; }
			Vector2 z = TexMan.GetScaledSize(g);
			double gs = z.x;
			t.Push(g); x.Push(wide); w.Push(gs);
			wide += gs + 2;
		}
	}
}

extend class RSQMB_Handler
{
	// THE BOSS'S NAME FOR THE PLAYER (owner 2026-11-16 03:06, design/BANNERS_AND_HUD.md section 9): never a code name
	// (DEMON1, PE, CYBIE ...). The vanilla Doom monster the class descends from or replaces (its own class, its ancestors and
	// what each replaces); else what its Species says (Colorful Hell's own codes); else the same words in its class name;
	// else its Tag; else its class name split into words, without RS_ and a colour. Then " WARLORD" (BossName).
	// THE SAME RULE IN TWO PLACES: RSQ Miniboss bossbar.zs (RSQMB_Handler.BossName, the Boss bar) and RSQ VisualRewards
	// bossname.zs (RSQVR_BossName, the BOSS INCOMING! banner): keep them in step.
	static clearscope String VanillaName(String cn)
	{
		cn = cn.MakeLower();
		static const String VC[] = { "doomimp", "spectre", "demon", "cacodemon", "painelemental", "lostsoul", "baronofhell", "hellknight",
			"revenant", "fatso", "arachnotron", "archvile", "cyberdemon", "spidermastermind", "zombieman", "shotgunguy", "chaingunguy" };
		static const String VN[] = { "IMP", "SPECTRE", "DEMON", "CACODEMON", "PAIN ELEMENTAL", "LOST SOUL", "BARON", "HELL KNIGHT",
			"REVENANT", "MANCUBUS", "ARACHNOTRON", "ARCH-VILE", "CYBERDEMON", "SPIDER MASTERMIND", "ZOMBIEMAN", "SHOTGUN GUY", "CHAINGUNNER" };
		for (int i = 0; i < VC.Size(); i++) if (cn == VC[i]) return VN[i];
		return "";
	}
	// a code (a Species, a class name) by the words in it; longest and most particular first
	static clearscope String WordName(String code)
	{
		code = code.MakeLower();
		static const String KW[] = { "mastermind", "mmind", "arachno", "spider", "cyber", "cybie", "painelem", "pain", "lostsoul", "lsoul",
			"soul", "baron", "hellknight", "knight", "revenant", "fatso", "mancubus", "archvile", "vile", "caco", "spectre", "whitesp",
			"chaingun", "cguy", "shotgun", "sguy", "zombie", "imp", "demon" };
		static const String KN[] = { "SPIDER MASTERMIND", "SPIDER MASTERMIND", "ARACHNOTRON", "ARACHNOTRON", "CYBERDEMON", "CYBERDEMON",
			"PAIN ELEMENTAL", "PAIN ELEMENTAL", "LOST SOUL", "LOST SOUL", "LOST SOUL", "BARON", "HELL KNIGHT", "HELL KNIGHT", "REVENANT",
			"MANCUBUS", "MANCUBUS", "ARCH-VILE", "ARCH-VILE", "CACODEMON", "SPECTRE", "SPECTRE", "CHAINGUNNER", "CHAINGUNNER",
			"SHOTGUN GUY", "SHOTGUN GUY", "ZOMBIEMAN", "IMP", "DEMON" };
		if (code == "pe") return "PAIN ELEMENTAL";
		for (int i = 0; i < KW.Size(); i++) if (code.IndexOf(KW[i]) >= 0) return KN[i];
		return "";
	}
	// a class name in words: RS_ and a colour word gone, split at capitals and underscores
	static clearscope String SplitName(String cn)
	{
		if (cn.Left(3) ~== "RS_") cn = cn.Mid(3);
		String res0 = "";
		for (int i = 0; i < int(cn.Length()); i++)
		{
			int c = cn.ByteAt(i);
			if (c == 95) { if (res0.Length() && res0.Mid(res0.Length() - 1) != " ") res0 = res0 .. " "; continue; }
			bool up = c >= 65 && c <= 90;
			if (up && i > 0 && res0.Length() && res0.Mid(res0.Length() - 1) != " ") res0 = res0 .. " ";
			res0.AppendCharacter(c);
		}
		static const String COL[] = { "green", "blue", "purple", "cyan", "brown", "yellow", "fireblu", "gray", "red", "abyss", "black",
			"white", "shipped" };
		Array<String> w;
		res0.Split(w, " ");
		String res = "";
		for (int i = 0; i < w.Size(); i++)
		{
			bool colour = false;
			for (int k = 0; k < COL.Size(); k++) if (w[i] ~== COL[k]) colour = true;
			if (colour || w[i] == "") continue;
			res = res == "" ? w[i] : res .. " " .. w[i];
		}
		return res.MakeUpper();
	}
	static clearscope String CleanName(Actor a)
	{
		if (!a) return "";
		return CleanNameOf(a.GetClass(), a.Species, a.GetTag(""));
	}
	static clearscope String CleanNameOf(class<Actor> cls, Name species, String tag)
	{
		if (!cls) return "";
		for (class<Actor> c = cls; c; c = (class<Actor>)(c.GetParentClass()))
		{
			if (c == 'Actor') break;
			String v = VanillaName(c.GetClassName());
			if (v != "") return v;
			class<Actor> r = Actor.GetReplacee(c);
			if (r && r != c) { v = VanillaName(r.GetClassName()); if (v != "") return v; }
		}
		String v = species != 'None' ? WordName(String.Format("%s", species)) : "";
		if (v == "") v = WordName(cls.GetClassName());
		if (v != "") return v;
		if (tag != "" && !(tag ~== String.Format("%s", cls.GetClassName()))) return tag.MakeUpper();
		return SplitName(cls.GetClassName());
	}
	static clearscope String BossName(Actor a)
	{
		let k = RSQMB_BigKit.LookupActor(a);   // bigkit.zs: a Big Boss by its own name, as on its card
		if (k && k.Card() != "") return k.Card();
		String n = CleanName(a); return (n != "" ? n : "BOSS") .. " WARLORD";
	}
	static clearscope String BossNameOfClass(class<Actor> cls)
	{
		if (!cls) return "BOSS WARLORD";
		let d = GetDefaultByType(cls);
		String n = CleanNameOf(cls, d.Species, d.GetTag(""));
		return (n != "" ? n : "BOSS") .. " WARLORD";
	}

	const BB_GROW = 40.0;       // the sliver growing to the full bar (the mockup: 2% to 12% of 12 s)
	const BB_POP = 13.0;        // a thrall's bar and icons popping in (3% of 12 s)
	const BB_TFILL = 17.0;      // ... then its fill (4%)
	const BB_ARRIVE = 10.0;     // the head, name and X2 coming in (2.5%)
	const BB_FLASH = 18.0;      // the white flash going (4%)
	// the mockup's frame: what is drawn spans x 14..922, y 36..254; its middle goes under the gaze, its foot where Be
	// Quick or Be Dead's foot is
	const BB_MW = 908.0;
	const BB_MCX = 468.0;
	const BB_MFOOT = 254.0;
	const GUARD_SHAKE = 12.0;   // tics GUARD shakes after a blow on the guarded miniboss
	const BB_LIFT = 110.0;
	const TB_STEP = 3.0;        // tics per shade on the live miniboss bar (SOTN's boss bar steps about this fast)      // raised this many mockup px above Be Quick or Be Dead's foot
	const BB_EYE_TAN = 0.91;    // RSQ SlowMo's measured eye (downhud.zs EYE_TAN)

	ui bool   bbWas;
	ui double bbStart;
	ui double bbLag, bbLast, bbMbT;
	ui double bbGuardMax;   // the longest time left seen in this guard (its grey drains from it to nothing)
	ui double bbThrT[8];
	ui double bbThrMax[8];
	ui int    bbThrIc[8];
	ui int    bbIcTic;
	// this frame's mapping, mockup px -> screen px
	ui double bbSx, bbSy, bbFx, bbFy;
	ui double bbA;

	// (kept, 2026-12-22)
	ui transient RSQMB_Bar bbBar, bbThr[8];
	ui transient RSQMB_BarWord bbName, bbLives, bbGuard, bbGuard2, bbTrWord;
	ui transient int bbMapTic, bbMapW, bbMapH, bbLivesN, bbDownTic;
	ui transient bool bbDownNow;
	ui transient int bbThrAsk;                      // the tic the thralls' icons were last asked for
	ui transient Actor bbNameOf; ui transient class<Actor> bbNameCls;
	ui transient TextureID bbXh[8], bbIc[17]; ui transient bool bbPics;

	ui double BX(double mx) { return bbFx + (mx - BB_MCX) * bbSx; }
	ui double BY(double my) { return bbFy - (BB_MFOOT - my) * bbSy; }

	// the HUD in the eye, as RSQ SlowMo's Be Quick or Be Dead panel maps it (downhud.zs EyeMap), and its placement
	// (once a tic: it reads settings and the screen's size)
	ui void BBMap()
	{
		double sw = Screen.GetWidth(), shh = Screen.GetHeight();
		if (bbMapTic == gametic + 1 && bbMapW == int(sw) && bbMapH == int(shh)) return;
		bbMapTic = gametic + 1; bbMapW = int(sw); bbMapH = int(shh);
		double ptx, pty, gx, gy;
		if (vr_mode == 0)
		{
			ptx = sw * 0.5 / BB_EYE_TAN; pty = ptx; gx = sw * 0.5; gy = shh * 0.5;
		}
		else
		{
			let hs = RSQMB_CvKeep.Find("vr_hud_scale");
			let hr = RSQMB_CvKeep.Find("vr_hud_rotate");
			double scale = hs ? max(0.05, hs.GetFloat()) : 0.4;
			double ps = level.pixelstretch > 0 ? level.pixelstretch : 1.2;
			ptx = sw * 0.5 / scale;
			pty = shh * 0.5 / (scale * ps);
			gx = sw * 0.5;
			gy = shh * 0.5 - tan(hr ? hr.GetFloat() : 0.0) * pty;
		}
		double k = BB_EYE_TAN / BB_MW;
		bbSx = k * ptx; bbSy = k * pty;
		bbFx = gx;
		bbFy = gy + 335.0 * (2 * BB_EYE_TAN / 1312.0) * pty;   // Be Quick or Be Dead's foot: 335 of its 1312 view px under the gaze
		double f = clamp(CF('rsq_ui_inset', 0.04), 0.0, 0.3);
		double floorY = shh * (1 - f);
		if (StatusBar && screenblocks <= 10) floorY = min(floorY, StatusBar.GetTopOfStatusBar() - 2.0);
		bbFy = min(bbFy, floorY);
		// RAISED (owner 15:36 "raise the bar some"): its foot BB_LIFT mockup px above Be Quick or Be Dead's, clear of the HUD's
		// health and armour row
		bbFy -= BB_LIFT * bbSy;
		// shrunk, never moved, if it would rise past the gaze
		double tall = (BB_MFOOT - 36.0) * bbSy;
		if (bbFy > gy && tall > bbFy - gy) { double kk = (bbFy - gy) / tall; bbSx *= kk; bbSy *= kk; }
	}

	ui void BBBox(TextureID wh, double mx, double my, double mw, double mh, Color c, double a = 1.0)
	{
		if (mw <= 0 || mh <= 0 || a <= 0) return;
		Screen.DrawTexture(wh, false, BX(mx), BY(my), DTA_DestWidthF, mw * bbSx, DTA_DestHeightF, mh * bbSy,
			DTA_Color, c, DTA_Alpha, a * bbA);
	}

	// a bar at mockup x, y, w, h (leaning 26 degrees about its middle): RSQMB_Bar above
	ui RSQMB_Bar BBPlace(RSQMB_Bar b, double mx, double my, double mw, double mh, double rim, double grow = 1.0)
	{
		if (!b) b = new("RSQMB_Bar");
		b.Place(BX(mx), BY(my), bbSx, bbSy, mw, mh, rim, grow);
		return b;
	}

	// a word (MBFG gold / MBFS silver), hgt mockup px tall, from mockup x (right: ending at x)
	ui RSQMB_BarWord BBSay(RSQMB_BarWord w, String s, String set) { if (!w) w = new("RSQMB_BarWord"); w.Say(s, set); return w; }
	ui void BBWord(RSQMB_BarWord w, double mx, double my, double hgt, double a = 1.0, bool right = false, Color c = 0xFFFFFFFF)
	{
		double k = hgt / 48.0, kx = k * bbSx, y = BY(my), hh = hgt * bbSy;
		double x0 = BX(right ? mx - w.wide * k : mx);
		a *= bbA;
		for (int i = 0; i < w.t.Size(); i++)
			Screen.DrawTexture(w.t[i], false, x0 + w.x[i] * kx, y, DTA_DestWidthF, w.w[i] * kx, DTA_DestHeightF, hh, DTA_Color, c, DTA_Alpha, a);
	}

	// a texture at mockup x, y, w, h, scaled about its middle by sc
	ui void BBTex(TextureID g, double mx, double my, double mw, double mh, double a = 1.0, double sc = 1.0, Color c = 0xFFFFFFFF)
	{
		if (!g.IsValid() || a <= 0) return;
		double cx = mx + mw * 0.5, cy = my + mh * 0.5;
		mw *= sc; mh *= sc;
		Screen.DrawTexture(g, false, BX(cx - mw * 0.5), BY(cy - mh * 0.5), DTA_DestWidthF, mw * bbSx, DTA_DestHeightF, mh * bbSy,
			DTA_Color, c, DTA_Alpha, a * bbA);
	}

	// the LED clock at mockup x, y, w, h: SS:hh, red seven-segment (RSQ SlowMo's DOWN readout's digits)
	ui void BBClock(TextureID wh, double mx, double my, double mw, double mh, double secs, bool blink, double a)
	{
		BBBox(wh, mx, my, mw, mh, Color(255, 0x5A, 0x14, 0x10), a);
		BBBox(wh, mx + 2, my + 2, mw - 4, mh - 4, Color(255, 0x1A, 0x06, 0x06), a);
		secs = clamp(secs, 0.0, 99.99);
		int ss = int(secs), hh = int((secs - ss) * 100);
		static const int MASK[] = { 0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F };   // a b c d e f g
		static const double DX[] = { -3.65, -1.35, 1.35, 3.65 };
		double dw = 1.9, dh = 3.6, th = 0.38;
		double up = (mh * 0.62) / dh;
		double cx = mx + mw * 0.5, cy = my + mh * 0.5;
		Color lit = Color(255, 0xFF, 0x3B, 0x30);
		for (int di = 0; di < 4; di++)
		{
			int dq = di == 0 ? ss / 10 : (di == 1 ? ss % 10 : (di == 2 ? hh / 10 : hh % 10));
			for (int s7 = 0; s7 < 7; s7++)
			{
				double sx = DX[di], sy = 0, sw = th, sh = th;
				switch (s7)
				{
				case 0: sy = dh * 0.5; sw = dw; break;
				case 1: sx = DX[di] + dw * 0.5; sy = dh * 0.25; sh = dh * 0.5; break;
				case 2: sx = DX[di] + dw * 0.5; sy = -dh * 0.25; sh = dh * 0.5; break;
				case 3: sy = -dh * 0.5; sw = dw; break;
				case 4: sx = DX[di] - dw * 0.5; sy = -dh * 0.25; sh = dh * 0.5; break;
				case 5: sx = DX[di] - dw * 0.5; sy = dh * 0.25; sh = dh * 0.5; break;
				case 6: sw = dw; break;
				}
				bool on = (MASK[dq] & (1 << s7)) != 0;
				BBBox(wh, cx + (sx - sw * 0.5) * up, cy - (sy + sh * 0.5) * up, sw * up, sh * up, lit, a * (on ? 1.0 : 0.12));
			}
		}
		for (int q = 0; q < 2; q++)
			BBBox(wh, cx - 0.22 * up, cy + (q != 0 ? 0.85 : -0.85) * up - 0.22 * up, 0.45 * up, 0.45 * up, lit, a * (blink ? 1.0 : 0.12));
	}

	// a Champion power's icon for this monster (graphics/RSQMBC00..16), -1 none
	// (names, not texts put together: a thrall that has none is asked every tic)
	static clearscope int ChampIconOf(Actor a)
	{
		if (!a) return -1;
		static const Name COL[] = { 'champion_DarkRedToken', 'champion_RedToken', 'champion_OrangeToken', 'champion_YellowToken', 'champion_DarkGreenToken',
			'champion_GreenToken', 'champion_CyanToken', 'champion_BlueToken', 'champion_IndigoToken', 'champion_VioletToken', 'champion_PinkToken',
			'champion_BlackToken', 'champion_GreyToken', 'champion_WhiteToken', 'champion_BronzeToken', 'champion_SilverToken', 'champion_GoldToken' };
		for (int i = 0; i < 17; i++) { class<Inventory> c = COL[i]; if (c && a.FindInventory(c)) return i; }
		return -1;
	}

	// a Champion colour (graphics/RSQMBC00..16's order) as a HUD colour
	static ui Color ChampColour(int i)
	{
		static const int RGB[] = { 0xB01818, 0xFF3030, 0xFF9020, 0xFFE030, 0x1E9E3A, 0x40F040, 0x40E8E8, 0x3868FF, 0x6A50D8,
			0xB040E0, 0xFF80B0, 0x505058, 0x9A9AA4, 0xF2F2F2, 0xC08A50, 0xD8DEE6, 0xFFC820 };
		return RGBc(i >= 0 && i < RGB.Size() ? RGB[i] : 0xC8C8C8);
	}

	static clearscope int ChampRGB(int i)
	{
		static const int RGB[] = { 0xB01818, 0xFF3030, 0xFF9020, 0xFFE030, 0x1E9E3A, 0x40F040, 0x40E8E8, 0x3868FF, 0x6A50D8,
			0xB040E0, 0xFF80B0, 0x505058, 0x9A9AA4, 0xF2F2F2, 0xC08A50, 0xD8DEE6, 0xFFC820 };
		return (i >= 0 && i < RGB.Size()) ? RGB[i] : 0xC8C8C8;
	}

	// the console player is DOWN (RSQ SlowMo, by name): Be Quick or Be Dead has the spot
	ui bool BBDown()
	{
		if (bbDownTic == gametic + 1) return bbDownNow;
		bbDownTic = gametic + 1;
		let s = RSQMB_Lookup.Find("RSQSM_Service").Next();
		bbDownNow = s && s.GetIntUI("down", "", consoleplayer, 0, null) > 0;
		return bbDownNow;
	}

	ui void DrawBossBar(RenderEvent e)
	{
		TextureID wh = Tex('RSQMBWH');
		let hd = HD();
		if (!wh.IsValid() || !hd) return;
		if (!bbPics)
		{
			bbPics = true;
			static const int XH[] = { 3, 7, 5, 4, 6, 1, 2, 8 };
			for (int i = 0; i < 8; i++) bbXh[i] = TexMan.CheckForTexture(String.Format("RSQMBX%02d", XH[i]), TexMan.Type_Any);
			for (int i = 0; i < 17; i++) bbIc[i] = TexMan.CheckForTexture(String.Format("RSQMBC%02d", i), TexMan.Type_Any);
		}
		if (BBDown()) return;
		double t = level.maptime + e.FracTic;
		int now = level.maptime;
		RSQMB_Boss b = null;
		if (hd.arrPhase == 0) b = StackBoss(hd);
		bool landing = hd.arrPhase != 0;

		if (!bbWas || t < bbStart)
		{
			bbWas = true;
			bbStart = landing ? t : t - BB_GROW;   // a fight already under way (a save): no grow
			bbLag = 0; bbIcTic = 0; bbMbT = 0;
			for (int i = 0; i < 8; i++) { bbThrT[i] = 0; bbThrMax[i] = 0; bbThrIc[i] = -1; }
		}
		double dt = clamp(t - bbLast, 0.0, 3.0);
		bbLast = t;
		BBMap();
		bbA = 0.97;

		// ---- the bar: a sliver growing outward ----
		double g = clamp((t - bbStart) / BB_GROW, 0.0, 1.0);
		g = 0.02 + 0.98 * (1.0 - (1.0 - g) * (1.0 - g) * (1.0 - g));

		Actor mb = b ? b.mb : (hd.arrMon.Size() ? hd.arrMon[0] : null);
		bool mbIn = b != null || (hd.arrState.Size() && hd.arrState[0] == 2);
		if (mbIn && bbMbT <= 0) bbMbT = landing ? t : t - BB_ARRIVE;
		Color col = b ? b.col : (hd.arrCol.Size() ? RGBc(hd.arrCol[0]) : Color(255, 0xFF, 0x46, 0x32));
		Color g2 = Color(255, 0x8A, 0x8F, 0x9C);      // the guard's gray

		double frac = 0, flash = 0, clock = -1, gLeft = 0;
		bool guard = false;
		if (b)
		{
			double hp = b.mb ? clamp(b.TraitBarHP() / double(max(1, b.maxHP)), 0.0, 1.0) : 0.0;   // traits.zs: a SPLITTER's two halves together
			double left = b.chargeUntil - t;
			if (b.chargeUntil > 0 && left > 0)
			{
				frac = clamp(1.0 - left / max(1, b.chargeLen), 0.0, 1.0);   // charging: grey, filling smoothly, the clock counting down
				clock = left / TICRATE;
				guard = true;
				bbLag = 0;
			}
			else
			{
				frac = hp;
				if (b.chargeUntil > 0) flash = clamp(1.0 - (t - b.chargeUntil) / BB_FLASH, 0.0, 1.0) * 0.9;
				int since = now - b.lifeLostAt;
				if (b.lifeLostAt > 0 && since < REFILL)
				{
					double k = (since + e.FracTic) / REFILL;   // a life lost: the next bar rises, white into its colour
					frac = min(frac, k);
					col = Mix(Color(255, 255, 255, 255), b.col, k);
					bbLag = 0;
				}
				guard = b.Invulnerable() || b.guardUp;   // it cannot be hurt (a lost life; a Big Boss's GUARD, bigacts.zs)
				// THE GUARD DRAINS (owner 2026-12-15 01:32: "grey it out during guard moments and have the bar's grey quickly
				// drain so the player knows when the guard is down"): its time left, against the most seen in this guard
				double gEnd = max(b.invulUntil, b.guardUp ? b.guardUntil : 0);
				gLeft = guard ? max(0.0, gEnd - t) : 0.0;
				if (gLeft > bbGuardMax) bbGuardMax = gLeft;
				if (bbLag < frac) bbLag = frac;
				else bbLag = max(frac, bbLag - dt * 0.012);
			}
		}
		// LIVE, IT CYCLES (owner 18:26: the vertical rainbow boss bar in SOTN's Richter fight, "in shades of the MB color"):
		// the fill steps through shades of the miniboss's colour every few tics, as SOTN's steps through its colours, in the
		// glass-tube look.
		if (!guard)
		{
			static const double SHL[] = { 0.0, 0.34, -0.30, 0.16, -0.46, 0.48 };   // + toward white, - toward black
			double step = t / TB_STEP;
			double sh = SHL[int(step) % SHL.Size()];
			col = sh >= 0 ? Mix(col, Color(255, 255, 255, 255), sh) : Mix(col, Color(255, 0, 0, 0), -sh);
		}
		// a guard with a time on it: the bar in its colour, the grey over its fill shrinking toward the left as the guard runs
		// out; gone, it can be hurt. The landing's charge (no time on its guard here) stays all grey, filling, as before
		bool drain = guard && gLeft > 0 && bbGuardMax > 0;
		if (!guard) bbGuardMax = 0;
		bbBar = BBPlace(bbBar, 186, 90, 540, 30, 4, g);
		bbBar.Draw(wh, frac, guard && !drain ? g2 : col, bbLag, flash, bbA, true);
		if (drain) bbBar.DrawGrey(wh, frac * clamp(gLeft / bbGuardMax, 0.0, 1.0), g2, bbA);

		// ---- GUARD, silver, over the bar's right end while it cannot be hurt; it SHAKES when a blow on it is shrugged off
		// (owner 15:56: "the word GUARD in the healthbar shakes and vibrates when the guarded miniboss is hit ... to help give
		// feedback"): GUARD_SHAKE tics of a fast jitter that dies away, brighter while it lasts ----
		if (guard && g >= 0.999)
		{
			double jx = 0, jy = 0, lit = 0;
			int since = b ? now - b.guardHitTic : 999;
			if (b && b.guardHitTic > 0 && since < GUARD_SHAKE)
			{
				double k = 1.0 - (since + e.FracTic) / GUARD_SHAKE;
				lit = k;
				jx = sin(t * 97.0) * 5.0 * k + sin(t * 151.0) * 2.0 * k; jy = cos(t * 113.0) * 2.5 * k;
			}
			bbGuard = BBSay(bbGuard, "GUARD", "MBFS");
			BBWord(bbGuard, 706 + jx, 94 + jy, 22, 1.0, true);
			if (lit > 0.01) { bbGuard2 = BBSay(bbGuard2, "GUARD", "MBFG"); BBWord(bbGuard2, 706 + jx, 94 + jy, 22, lit * 0.8, true); }
		}

		// ---- its head, its name, X2 and the clock: they come in with it ----
		if (mbIn && mb)
		{
			double ar = clamp((t - bbMbT) / BB_ARRIVE, 0.0, 1.0);
			BBTex(Tex('RSQMBHD'), 14, 36, 150, 150, ar, 1.5 - 0.5 * ar);
			// the clean name (section 9, owner 11-16 03:06; was the internal Species, a code name)
			// (worked out once a Boss: it goes through the class's ancestors and what each replaces)
			if (mb != bbNameOf || mb.GetClass() != bbNameCls || !bbName) { bbNameOf = mb; bbNameCls = mb.GetClass(); bbName = BBSay(bbName, BossName(mb), "MBFG"); }
			double nh = 32;
			double nw = bbName.wide * nh / 48.0;
			if (nw > 530) nh *= 530 / nw;
			BBWord(bbName, 190, 44 + (32 - nh), nh, ar);
			BBTrait(b, hd, ar);    // traits.zs: its one trait word (SUMMONER! ...) under the bar, in the trait's colour
			int lives = b ? b.lives : (clamp(rsqmb_lives, 1, 9) + hd.LifeBonusPreview());
			if (lives > 1)
			{
				if (lives != bbLivesN || !bbLives) { bbLivesN = lives; bbLives = BBSay(bbLives, String.Format("X%d", lives), "MBFG"); }
				BBWord(bbLives, 744, 90, 30, ar);
			}
		}
		// THE LED from the bar's first tic (owner 19:20): the landing counts down to the fight's start too
		if (landing && hd.arrEnd > 0) clock = max(0.0, (hd.arrEnd - t) / TICRATE);
		if (clock >= 0) BBClock(wh, 826, 86, 96, 38, clock, ((now / 17) & 1) == 0, g);

		// ---- the thralls: a small bar each, its crosshair and its power icon over it ----
		// UP TO EIGHT (Thralls 4 and up rolls 6 to 8; bossfight.zs PlanArrival clamps at 8): five fit the mockup's row at
		// full size; more, every bar and its pair narrower (k), the row still the mockup's width, so none is left out
		int n = landing ? max(0, hd.arrState.Size() - 1) : (b ? b.thr.Size() : 0);
		if (n > 8) n = 8;
		if (n <= 0) return;
		bool fresh = bbIcTic == 0 || (now != bbIcTic && now % 10 == 0);
		if (fresh) bbIcTic = now;
		double k = n > 5 ? 910.0 / (n * 190 - 40) : 1.0;
		double tot = (n * 150 + (n - 1) * 40) * k;
		double x0 = 456 - tot * 0.5;
		for (int i = 0; i < n; i++)
		{
			Actor a = null;
			bool shown = false;
			Color tc = col;
			if (landing)
			{
				if (i + 1 < hd.arrMon.Size()) a = hd.arrMon[i + 1];
				shown = i + 1 < hd.arrState.Size() && hd.arrState[i + 1] == 2;
				if (i + 1 < hd.arrCol.Size()) tc = RGBc(hd.arrCol[i + 1]);
			}
			else
			{
				a = i < b.thr.Size() ? b.thr[i] : null;
				shown = true;
				if (bbThrIc[i] < 0) for (int k = 1; k < hd.arrMon.Size() && k < hd.arrCol.Size(); k++) if (a && hd.arrMon[k] == a) { tc = RGBc(hd.arrCol[k]); break; }
			}
			if (!shown) continue;
			if (bbThrT[i] <= 0) bbThrT[i] = landing ? t : t - BB_POP - BB_TFILL;
			double pop = clamp((t - bbThrT[i]) / BB_POP, 0.0, 1.0);
			double fillIn = clamp((t - bbThrT[i] - BB_POP) / BB_TFILL, 0.0, 1.0);
			bool alive = a && a.health > 0;
			if (alive && a.health > bbThrMax[i]) bbThrMax[i] = a.health;
			double hf = alive ? a.health / max(1.0, bbThrMax[i]) : 0.0;
			// every tic until it has one (Champions turns a legendary thrall into a Champion a few tics after it lands), then
			// twice a second
			if (a && (fresh || (bbThrIc[i] < 0 && bbThrAsk != now))) bbThrIc[i] = ChampIconOf(a);
			// IN ITS OWN COLOUR (owner 15:56: "those bars will be the color of the boosted legendary champion thrall"): its
			// Champion colour, else the colour it landed in
			if (bbThrIc[i] >= 0) tc = ChampColour(bbThrIc[i]);
			double tx = x0 + i * 190 * k;
			if (pop > 0)
			{
				bbThr[i] = BBPlace(bbThr[i], tx, 238, 150 * k, 16, 3);
				bbThr[i].Draw(wh, hf * fillIn, tc, 0, 0, pop * bbA, false);
			}
			// the pair, side by side and centred over its bar (the mockup: crosshair 52, the icon 48, 112 in all; x k past five),
			// standing on the bar
			double ia = (alive ? 1.0 : 0.3) * pop, ps = 0.2 + 0.8 * pop;
			bool two = bbThrIc[i] >= 0;
			double px = tx + 75 * k - (two ? 56 : 26) * k;
			BBTex(bbXh[i], px, 228 - 52 * k, 52 * k, 52 * k, ia, ps, tc);
			if (two) BBTex(bbIc[bbThrIc[i]], px + 60 * k, 230 - 52 * k, 48 * k, 48 * k, ia, ps);
		}
		bbThrAsk = now;
	}
}
