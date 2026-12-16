// ============================================================================
// RSQGO_FloorPaint -- the oldest floor blood is painted onto the floor, not removed.
//
// WHAT IT CHANGES. The floor ring keeps rsqgo_floor_* spots as BD's own models (160 on Quest at All). When it was
// full, the oldest spot was destroyed and its blood was gone; the engine's corpse queue (sv_corpsequeuesize) did the
// same to a queued spot. Now that spot is first PAINTED where it lies: the picture BD's model showed (its skin, at
// its size, in its colour, generated as rectangles by tools/paint_gen.py) goes into a canvas texture, and one flat
// model shows that canvas for a whole 512-unit stretch of floor. A painted mark is no actor and runs no code; a
// thousand of them on one tile draw as one quad. The ring's spots are untouched: the newest blood is BD's, to the
// pixel; what the ring can no longer hold stays as paint.
//
// HOW A CANVAS IS PAINTED IN VR (found for RSQ Droplets, zscript/rsdr/paint.zs there). On QuestZDoom 17.3 the
// canvas pass sets no viewport and no projection of its own while a headset is on (hw_draw2d.cpp:66-72): a drawing
// lands wherever last frame's HUD matrix puts it. But a clip rectangle is a scissor, and during the canvas pass the
// scissor is in the canvas's own texels (hw_entrypoint.cpp:377-389, hw_draw2d.cpp:140-150). So the painter draws one
// very large quad of plain colour, which covers the canvas whatever the matrix is, and lets the clip rectangle cut
// the exact texels. A quad's corner must stay inside +-16383 (v_draw.cpp:864), so the quad is scaled by a transform.
// A canvas shown directly is always opaque, so the tile's skin is a clear picture whose material shader reads the
// canvas (GLDEFS.paint): black is no blood. The tile is an ordinary solid model: drawn in the opaque pass, with
// depth, under BD's own spots (their ZOffset is 0.6 and up, the tile's 0.3).
//
// THE TWO TIERS (design 2.1). Which spot is painted, where, and which tile holds it are play: geometry, the ring,
// the nosave cvars every rsqgo budget uses. The painting itself is ui, on this machine. The marks are kept in a log
// (saved), so a loaded game paints its floors again.
//
// NOT PAINTED: Blood That Stays None (its spots fade, as before); a spot on a slope or off its sector's floor (a 3D
// floor, a spot still falling); SplatteredSmall's coloured kin, which BD draws as sprites. Those go as they did.
// ============================================================================

class RSQGO_PaintTile : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+THRUACTORS
		+MOVEWITHSECTOR
		Radius 1;
		Height 1;
		RenderRadius 364;       // drawn whenever any sector its 512 units reach is in view, not only its own
	}
	States
	{
	Spawn:
		RGPT A -1;
		Stop;
	}
}

class RSQGO_FloorPaint : EventHandler
{
	const TMAX = 16;                // canvases declared (ANIMDEFS.paint); 4 bits in a mark
	const TSIZE = 512;
	const THALF = 256;
	const LOGCAP = 2048;            // marks kept for painting again after a load
	const FILLS = 160;              // rectangles painted a tic; four times that while it is catching up

	// ---- tiles (saved)
	Actor tAct[TMAX];
	int tGen[TMAX];                 // bumped when a tile is given a new place: its old marks are skipped
	int tLast[TMAX];
	int tSec[TMAX];                 // a floor with a tag keeps its own tile (it may move); -1 any floor at this height
	double tOx[TMAX], tOy[TMAX];    // the canvas's top left corner in the map (canvas +y runs south)

	// ---- the mark log, a ring (saved)
	Array<int> lgA;                 // tile | gen << 4 | cx << 12 | cy << 21
	Array<int> lgB;                 // skin | orient << 5 | size << 8 | colour << 17
	int lgHead;

	// ---- which skin and scale a card's frame draws (transient: rebuilt)
	transient Array<int> cdRow;     // card -> row of RSQGO_PaintData.cls* + 1 (0 not painted)
	transient bool unloading;
	int stMarks, stTiles;

	static RSQGO_FloorPaint Get() { return RSQGO_FloorPaint(EventHandler.Find("RSQGO_FloorPaint")); }

	override void WorldUnloaded(WorldEvent e) { unloading = true; }

	clearscope int Budget() { return clamp(rsqgo_paint_tiles, 2, TMAX); }

	int Row(RSQGO_ResData d, int c)
	{
		if (cdRow.Size() != d.cName.Size())
		{
			cdRow.Resize(d.cName.Size());
			for (int i = 0; i < cdRow.Size(); i++)
			{
				cdRow[i] = 0;
				for (int k = 0; k < RSQGO_PaintData.clsName.Size(); k++)
					if (RSQGO_PaintData.clsName[k] ~== d.cName[i]) { cdRow[i] = k + 1; break; }
			}
		}
		return cdRow[c] - 1;
	}

	int TakeTile()
	{
		int n = Budget(), best = 0, old = int.max;
		for (int k = 0; k < n; k++)
		{
			if (!tAct[k]) { best = k; old = -1; break; }
			if (tLast[k] < old) { old = tLast[k]; best = k; }
		}
		tGen[best] = (tGen[best] + 1) & 255;
		if (!tAct[best])
		{
			tAct[best] = Actor.Spawn("RSQGO_PaintTile", (0, 0, 0), NO_REPLACE);
			tAct[best].frame = best;
		}
		stTiles++;
		return best;
	}

	// The tile that holds a mark of this size at p on this floor: one that is there already, or the oldest, moved.
	int FlatTile(Sector sec, Vector3 p, int margin)
	{
		int n = Budget();
		int key = sec.CountTags() > 0 ? sec.Index() : -1;
		for (int k = 0; k < n; k++)
		{
			let a = tAct[k];
			if (!a || tSec[k] != key || abs(a.pos.z - p.z) > 0.6) continue;
			double cx = p.x - tOx[k], cy = tOy[k] - p.y;
			if (cx < margin || cy < margin || cx > TSIZE - margin || cy > TSIZE - margin) continue;
			return k;
		}
		int k = TakeTile();
		tSec[k] = key;
		tOx[k] = floor(p.x) - THALF; tOy[k] = floor(p.y) + THALF;
		tAct[k].SetOrigin((tOx[k] + THALF, tOy[k] - THALF, p.z), false);
		tAct[k].angle = 0;
		tAct[k].ClearInterpolation();
		return k;
	}

	// A floor spot of the residue is about to go (the ring is full, or the engine's corpse queue took it): its blood
	// is painted where it lies. a is the slot's actor, c its card, frame its V label.
	void Bake(RSQGO_ResData d, Actor a, int c, int frame)
	{
		if (unloading || !a || !d || !rsqgo_paint || rsqgo_residue <= 0) return;
		int row = Row(d, c);
		if (row < 0) return;
		Sector sec = a.CurSector;
		if (!sec || sec.floorplane.isSlope()) return;
		if (abs(sec.floorplane.ZatPoint(a.pos.xy) - a.pos.z) > 1) return;
		int fr = RSQGO_PaintData.clsFirst[row] + clamp(frame, 0, RSQGO_PaintData.clsCount[row] - 1);
		double half = RSQGO_PaintData.HALF * RSQGO_PaintData.frScale[fr] * a.scale.x;
		int size = clamp(int(half * 2 + 0.5), 4, 400);
		int k = FlatTile(sec, a.pos, size / 2 + 2);
		int cx = int(a.pos.x - tOx[k]), cy = int(tOy[k] - a.pos.y);
		// the model turns with the actor; the paint has eight ways to lie, picked from the same angle
		int orient = (int(floor((a.angle % 360 + 360) % 360 / 45.0)) * 5) & 7;
		int ma = k | (tGen[k] << 4) | (cx << 12) | (cy << 21);
		int mb = RSQGO_PaintData.frSkin[fr] | (orient << 5) | (size << 8) | (d.cColour[c] << 17);
		if (lgA.Size() < LOGCAP) { lgA.Push(ma); lgB.Push(mb); }
		else { int i = lgHead % LOGCAP; lgA[i] = ma; lgB[i] = mb; }
		lgHead++;
		tLast[k] = level.maptime;
		stMarks++;
	}

	override void WorldTick()
	{
		if (rsqgo_debug && level.maptime % 350 == 174 && (stMarks || stTiles))
		{
			int live = 0;
			for (int k = 0; k < TMAX; k++) if (tAct[k]) live++;
			Console.Printf("\cfRSQ Gore paint\c- t%d: %d spots painted, %d tile moves, %d tiles live, %d marks in the log", level.maptime, stMarks, stTiles, live, min(lgHead, LOGCAP));
			stMarks = stTiles = 0;
		}
	}

	// ================================================================ the painter (ui, this machine)
	ui transient bool uInit;
	ui transient int uCur;                  // the next mark to paint
	ui transient int uRect;                 // ... and the next rectangle of it (a big mark may take more than one tic)
	ui transient int uGen[TMAX];
	ui transient Canvas uCv[TMAX];
	ui transient TextureID uWhite;
	ui transient Shape2DTransform uXf;
	ui transient int uFills, uSaid;
	ui transient double uMs;

	ui Canvas Cv(int k)
	{
		if (!uCv[k]) uCv[k] = TexMan.GetCanvas(String.Format("RSQGPC%02d", k));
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

	// BD's blood colours: red is the skins' own; the others are what each class's Translation makes of it.
	// (red, green and blue measured against BD's models in the same room on the rig)
	static const int bodyCol[] = { 0xFF7C0000, 0xFF1C4A10, 0xFF00009A, 0xFF523A67 };
	static const int rimCol[] = { 0xFF560000, 0xFF12300A, 0xFF000068, 0xFF382846 };

	// Paints mark i from rectangle uRect on, until the tic's fills run out. True when the mark is done.
	ui bool PaintMark(int i, int stopAt)
	{
		int a = lgA[i], b = lgB[i];
		int k = a & 15;
		if (k >= TMAX || !tAct[k] || ((a >> 4) & 255) != tGen[k]) return true;      // its tile has moved on
		Canvas c = Cv(k);
		if (!c) return true;
		int cx = (a >> 12) & 511, cy = (a >>> 21) & 511;
		int skin = b & 31, orient = (b >> 5) & 7, size = (b >> 8) & 511, colour = (b >> 17) & 3;
		// the size whose cells are nearest a texel, never finer than one
		int lod = 0;
		while (lod < RSQGO_PaintData.NLOD - 1 && RSQGO_PaintData.lodN[lod + 1] <= size) lod++;
		int n = RSQGO_PaintData.lodN[lod];
		int s = skin * RSQGO_PaintData.NLOD + lod;
		int r0 = RSQGO_PaintData.first[s], r1 = r0 + RSQGO_PaintData.count[s];
		int left = cx - size / 2, top = cy - size / 2;
		Color body = bodyCol[colour], rim = rimCol[colour];
		c.SetTransform(uXf);
		int r = r0 + uRect;
		for (; r < r1 && uFills < stopAt; r++)
		{
			int q = RSQGO_PaintData.rect[r];
			int x = q & 63, y = (q >> 6) & 63, w = ((q >> 12) & 63) + 1, h = ((q >> 18) & 63) + 1;
			if (orient & 1) x = n - x - w;
			if (orient & 2) y = n - y - h;
			if (orient & 4) { int t = x; x = y; y = t; t = w; w = h; h = t; }
			Fill(c, left + x * size / n, top + y * size / n, left + (x + w) * size / n, top + (y + h) * size / n, (q >> 24) ? body : rim);
		}
		c.ClearTransform();
		if (r < r1) { uRect = r - r0; return false; }
		uRect = 0;
		return true;
	}

	override void UiTick()
	{
		if (!rsqgo_debug) { Paint(); return; }
		double t0 = MSTimeF();
		Paint();
		uMs += MSTimeF() - t0;
		if (level.maptime % 350 == 175 && uSaid != level.maptime && uFills)
		{
			uSaid = level.maptime;
			Console.Printf("\cfRSQ Gore painter\c-: %d rectangles, %.2f ms so far", uFills, uMs);
		}
	}

	ui void Paint()
	{
		if (!uInit)
		{
			uInit = true;
			for (int k = 0; k < TMAX; k++) uGen[k] = -1;
			uCur = max(0, lgHead - lgA.Size());         // a loaded game: everything the log still holds is painted again
			uRect = 0;
			uWhite = TexMan.CheckForTexture("RSQGPWHT", TexMan.Type_Any);
			uXf = new("Shape2DTransform");
			uXf.Scale((16, 16));
		}
		if (automapactive) return;      // with the automap's fixed pitch the HUD plane can turn edge-on to the eye
		// a tile that was given a new place is wiped before anything of the new place is painted
		for (int k = 0; k < TMAX; k++)
		{
			if (!tAct[k] || uGen[k] == tGen[k]) continue;
			Canvas c = Cv(k);
			if (!c) continue;
			c.SetTransform(uXf);
			Fill(c, 0, 0, TSIZE, TSIZE, 0xFF000000);
			c.ClearTransform();
			uGen[k] = tGen[k];
		}
		if (lgHead - uCur > LOGCAP) { uCur = lgHead - LOGCAP; uRect = 0; }
		// each rectangle is a draw call into the canvas: a tic paints FILLS of them, more while many marks wait
		int stopAt = uFills + (lgHead - uCur > 24 ? FILLS * 4 : FILLS);
		while (uCur < lgHead && uFills < stopAt)
		{
			if (!PaintMark(uCur % LOGCAP, stopAt)) break;
			uCur++;
		}
	}
}
