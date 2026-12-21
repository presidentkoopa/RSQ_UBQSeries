// RSQ Droplets: the painter (ui). It draws the log's marks into the tiles' canvases.
//
// HOW A CANVAS IS PAINTED IN VR. On QuestZDoom 17.3 the canvas pass sets no viewport and no projection of its own
// while a headset is on (hw_draw2d.cpp:66-72): a drawing lands wherever last frame's HUD matrix puts it, at a size
// that depends on the headset. But a clip rectangle is not drawn through that matrix: it is a scissor, and during the
// canvas pass the scissor is in the canvas's own texels (hw_entrypoint.cpp:377-389 sets the viewport rectangles to the
// canvas; hw_draw2d.cpp:140-150 turns the clip into the scissor with them). So the painter draws one very large quad
// of plain colour, which covers the canvas whatever the matrix is, and lets the clip rectangle cut the exact pixels.
// Every mark is a few such rectangles (zscript/rsdr/stamps.zs). Proved on the rig in VR mode; it is the same on a
// flat screen. A quad's corner must stay inside +-16383 (v_draw.cpp:864), so the quad is scaled up by a transform.

extend class RSDR_Handler
{
	ui transient bool uInit;
	ui transient int uCur;                  // the next mark to look at
	ui transient int uGen[TMAX];
	ui transient Canvas uCv[TMAX];
	ui transient Array<int> uPend;          // marks seen before their tic
	ui transient TextureID uWhite;
	ui transient Shape2DTransform uXf;
	ui transient int uFills, uSaid;
	ui transient double uMs;
	ui transient int uDry;                  // the next mark to dry (Fresh and Dried)

	ui Canvas Cv(int k)
	{
		if (!uCv[k]) uCv[k] = TexMan.GetCanvas(String.Format("RSDRC%02d", k));
		return uCv[k];
	}

	ui void Fill(Canvas c, int x0, int y0, int x1, int y1, Color col)
	{
		if (x0 < 0) x0 = 0;
		if (y0 < 0) y0 = 0;
		if (x1 > TSIZE) x1 = TSIZE;
		if (y1 > TSIZE) y1 = TSIZE;
		if (x0 >= x1 || y0 >= y1) return;
		c.DrawTexture(uWhite, false, -3000, -3000, DTA_DestWidth, 6512, DTA_DestHeight, 6512,
			DTA_ClipLeft, x0, DTA_ClipTop, y0, DTA_ClipRight, x1, DTA_ClipBottom, y1, DTA_Color, col);
		uFills++;
	}

	// FRESH AND DRIED. A mark that has lain for rsdr_dry seconds is painted again, rectangle for rectangle, in white
	// with STYLE_Multiply at half alpha: that blend is glBlendFunc(DST_COLOR, ZERO) (renderstyle.cpp STYLE_Multiply,
	// gl_renderstate.cpp), so each texel keeps its colour and only its alpha halves. The tile's shader reads that alpha
	// as dried (blood.fp): darker, matte, no glint, no ripple. A newer mark lying over an old one keeps its colour; a
	// new mark on dried blood writes alpha 1 again (the normal blend) and is fresh.
	ui void Dry(Canvas c, int x0, int y0, int x1, int y1)
	{
		if (x0 < 0) x0 = 0;
		if (y0 < 0) y0 = 0;
		if (x1 > TSIZE) x1 = TSIZE;
		if (y1 > TSIZE) y1 = TSIZE;
		if (x0 >= x1 || y0 >= y1) return;
		c.DrawTexture(uWhite, false, -3000, -3000, DTA_DestWidth, 6512, DTA_DestHeight, 6512,
			DTA_ClipLeft, x0, DTA_ClipTop, y0, DTA_ClipRight, x1, DTA_ClipBottom, y1,
			DTA_LegacyRenderStyle, STYLE_Multiply, DTA_Alpha, 0.5);
		uFills++;
	}

	ui void PaintMark(int i, bool dry = false)
	{
		int a = lgA[i], b = lgB[i];
		int k = a & 63;
		if (k >= TMAX || !tAct[k] || ((a >> 6) & 255) != tGen[k]) return;      // its tile has moved on
		Canvas c = Cv(k);
		if (!c) return;
		int cx = (a >> 14) & 511, cy = (a >>> 23) & 511;
		int shape = b & 255, orient = (b >> 8) & 7;
		int col = lgC[i];
		Color body = col | 0xFF000000;
		Color rim = Color(255, ((col >> 16) & 255) * 5 / 8, ((col >> 8) & 255) * 5 / 8, (col & 255) * 5 / 8);
		// a rim darker than the tile's shader calls blood would be a hole
		if (rim.r < 12 && rim.g < 12 && rim.b < 12) rim = Color(255, 12, 10, 9);
		int sz = RSDR_Stamps.size[shape];
		int sw = sz & 255, sh = sz >> 8;
		int bw = (orient & 4) ? sh : sw, bh = (orient & 4) ? sw : sh;
		int left = cx - bw / 2, top = cy - bh / 2;
		int r0 = RSDR_Stamps.start[shape], r1 = r0 + RSDR_Stamps.count[shape];
		for (int r = r0; r < r1; r++)
		{
			int q = RSDR_Stamps.rect[r];
			int x = q & 63, y = (q >> 6) & 63, w = ((q >> 12) & 63) + 1, h = ((q >> 18) & 63) + 1;
			if (orient & 1) x = sw - x - w;
			if (orient & 2) y = sh - y - h;
			if (orient & 4) { int t = x; x = y; y = t; t = w; w = h; h = t; }
			if (dry) Dry(c, left + x, top + y, left + x + w, top + y + h);
			else Fill(c, left + x, top + y, left + x + w, top + y + h, (q >> 24) ? body : rim);
		}
	}

	override void UiTick()
	{
		if (!rsdr_debug) { Paint(); return; }
		double t0 = MSTimeF();
		Paint();
		uMs += MSTimeF() - t0;
		if (level.maptime % 350 == 349 && uSaid != level.maptime)
		{
			uSaid = level.maptime;
			Console.Printf("RSDR painter: %d fills, %.2f ms so far", uFills, uMs);
		}
	}

	// THE LOOK SWITCHES (owner 2026-12-16 18:21, "agreed, engage": wet blood and neon blood). A material shader cannot
	// read a setting, so the two switches go into a 4 x 4 canvas (RSDRFLG) that every tile's material reads beside its
	// own blood (GLDEFS.rsdr, tools/gen_data.py): red = Wet Blood, green = Neon Blood, blue = Living Pools. Painted once at the start and
	// whenever either changes, so it costs nothing a tic. Neon Blood "With GITD" (1) is on while RSQ GlowInTheDark's
	// Neon Walls are (its rsqne_neon), so blood glows in the dark exactly when the walls do.
	ui transient int uLooks;
	ui transient Canvas uFlags;
	ui void Looks()
	{
		let wv = RSDR_CvKeep.Get("rsdr_wet", players[consoleplayer]);
		let nv = RSDR_CvKeep.Get("rsdr_neon", players[consoleplayer]);
		let rv = RSDR_CvKeep.Get("rsdr_ripple", players[consoleplayer]);
		bool wet = !wv || wv.GetBool();
		bool ripple = !rv || rv.GetBool();
		int nm = nv ? nv.GetInt() : 1;
		bool neon = nm >= 2;
		if (nm == 1)
		{
			// GITD loaded (its own graphic RSQNEDOT is there: a config keeps rsqne_neon after GITD is gone; a class name
			// would not compile without GITD) and its Neon Walls on
			let gv = RSDR_CvKeep.Find("rsqne_neon");
			neon = gv && gv.GetBool() && TexMan.CheckForTexture("RSQNEDOT", TexMan.Type_Any).IsValid();
		}
		int want = 1 | (wet ? 2 : 0) | (neon ? 4 : 0) | (ripple ? 8 : 0);
		if (want == uLooks) return;
		if (!uFlags) uFlags = TexMan.GetCanvas("RSDRFLG");
		if (!uFlags) return;
		uFlags.SetTransform(uXf);
		Fill(uFlags, 0, 0, 4, 4, Color(255, wet ? 255 : 0, neon ? 255 : 0, ripple ? 255 : 0));
		uFlags.ClearTransform();
		uLooks = want;
	}

	ui void Paint()
	{
		if (!uInit)
		{
			uInit = true;
			for (int k = 0; k < TMAX; k++) uGen[k] = -1;
			uCur = max(0, lgHead - lgA.Size());         // a loaded game: everything the log still holds is painted again
			uDry = uCur;                                 // and dried again, where it has lain long enough
			uWhite = TexMan.CheckForTexture("RSDRWHT", TexMan.Type_Any);
			uXf = new("Shape2DTransform");
			uXf.Scale((16, 16));
		}
		if (automapactive) return;      // with the automap's fixed pitch the HUD plane can turn edge-on to the eye
		Looks();
		int n = Budget(), now = level.maptime;
		bool open = false;

		// a tile that was given a new place is wiped before anything of the new place is painted
		for (int k = 0; k < n; k++)
		{
			if (!tAct[k] || uGen[k] == tGen[k]) continue;
			Canvas c = Cv(k);
			if (!c) continue;
			c.SetTransform(uXf);
			Fill(c, 0, 0, TSIZE, TSIZE, 0xFF000000);
			c.ClearTransform();
			uGen[k] = tGen[k];
		}

		// Each fill is a draw call into the canvas, and draw calls are what a Quest runs short of: a tic paints at most
		// rsdr_fills of them, and the marks left over wait a tic (a mark may show a moment after its drop lands).
		int stopAt = uFills + clamp(rsdr_fills, 20, 4000);
		for (int i = uPend.Size() - 1; i >= 0 && uFills < stopAt; i--)
		{
			int idx = uPend[i] % LOGCAP;
			if (lgT[idx] > now) continue;
			Canvas c = Cv(lgA[idx] & 63);
			if (c) { c.SetTransform(uXf); PaintMark(idx); c.ClearTransform(); }
			uPend.Delete(i);
		}
		if (lgHead - uCur > LOGCAP) uCur = lgHead - LOGCAP;
		while (uCur < lgHead && uFills < stopAt)
		{
			int idx = uCur % LOGCAP;
			if (lgT[idx] > now) uPend.Push(uCur);
			else
			{
				Canvas c = Cv(lgA[idx] & 63);
				if (c) { c.SetTransform(uXf); PaintMark(idx); c.ClearTransform(); }
			}
			uCur++;
		}

		// Fresh and Dried: marks that have lain long enough, oldest first, with what is left of the tic's fills
		let dv = RSDR_CvKeep.Get("rsdr_dry", players[consoleplayer]);
		int dry = (dv ? dv.GetInt() : 45) * TICRATE;
		if (dry <= 0) return;
		if (lgHead - uDry > LOGCAP) uDry = lgHead - LOGCAP;
		while (uDry < uCur && uFills < stopAt)
		{
			int idx = uDry % LOGCAP;
			if (lgT[idx] + dry > now) break;
			Canvas c = Cv(lgA[idx] & 63);
			if (c) { c.SetTransform(uXf); PaintMark(idx, true); c.ClearTransform(); }
			uDry++;
		}
	}
}
