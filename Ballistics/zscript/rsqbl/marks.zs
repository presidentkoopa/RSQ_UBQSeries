// RSQ Ballistics: BULLET HOLES THAT STAY. A hit is kept as three bytes in a data picture (RSQBLIMP, 256 x 264), and the
// surface's own shader (shaders/rsqbl/marks.fp) reads the picture at its own place in the map and draws the damage into
// its own pixels: a dark pit with a chipped pale rim, a bare bright scar on metal, soot where something burned. No decal
// and no actor is made, so the engine's decal limit (19 on a default install) does not apply, and floors and ceilings
// take marks as walls do. Proved on the rig 2026-12-19: 99 marks at once across a wall, a floor, a ceiling and a
// computer panel.
//
// THE PICTURE. One mark for each 8-unit cube of the map; another hit in the same cube makes its hole bigger. The map is
// wrapped every 256 units across and every 512 up, and each texel says which wrap it belongs to (4096 units before one
// repeats), so a far copy never shows: u = (cx & 31) + 32 * (cz & 7), v = (cy & 31) + 32 * ((cz >> 3) & 7). Rows 258
// and 261 hold the marker that tells the shader which way up this driver reads a canvas (the lighting lane's finding,
// TextureLights field.glsl).
//
// WHO DRAWS IT. A texture can carry only one material shader. This pack ships the shader and paints the picture, and
// names no texture itself: filter/doom.id.doom2/GLDEFS.rsqblholes gives Doom 2's walls and flats the shader, for play WITHOUT the
// series' lighting packs (their own wall shader must win where they are loaded). To show holes beside the lighting, the
// lighting lane's shader reads RSQBLIMP the same way (shaders/rsqbl/marks.fp is the whole reader).
//
// HOW A CANVAS IS PAINTED IN VR: Droplets/zscript/rsdr/paint.zs has the engine lines. One very large quad of plain
// color, cut to the exact texels by the clip rectangle, which is a scissor in the canvas's own texels.

extend class RSQBL_Handler
{
	const MK_PIT = 1;
	const MK_SCAR = 2;
	const MK_SCORCH = 3;
	const MK_KEEP = 16384;          // marks kept for a repaint after a load; older ones stay painted until then

	Array<int> mkU, mkV, mkCol;     // the texel and its three bytes
	int mkMade;                     // marks made on this map, ever

	static int MarkSize(int dmg)
	{
		return dmg < 8 ? 0 : dmg < 16 ? 1 : dmg < 40 ? 2 : 3;
	}

	transient Map<int, int> mkCell;     // a texel -> the bytes last written there (not saved: a load only forgets what grew)

	// A hit in a cube that already holds a mark of this place does not replace it: the hole GROWS a size, where it is.
	// A shotgun's tight group chews one bigger hole, and a held trigger widens it, as plaster does.
	void AddMark(Vector3 at, int kind, int size)
	{
		int cx = int(floor(at.x / 8)), cy = int(floor(at.y / 8)), cz = int(floor(at.z / 8));
		int ox = clamp(int(at.x - cx * 8), 0, 7), oy = clamp(int(at.y - cy * 8), 0, 7), oz = clamp(int(at.z - cz * 8), 0, 7);
		int u = (cx & 31) + 32 * (cz & 7), v = (cy & 31) + 32 * ((cz >> 3) & 7);
		int b = (((cx >> 5) & 15) << 4) | ((cy >> 5) & 15);
		int tz = (cz >> 6) & 7;
		// A scorch keeps an EVEN height offset: with kind 3, the offset's lowest bit says "rubble" (AddRubble), the one
		// spare bit the three bytes had. A reader that does not know draws rubble as a small scorch, a unit off.
		if (kind == MK_SCORCH) oz &= 6;
		int key = u | (v << 8);
		if (mkCell.CheckKey(key))
		{
			int old = mkCell.Get(key);
			int og = (old >> 8) & 255;
			if ((old & 255) == b && (og & 7) == tz && ((old >> 16) & 3) != 0)
			{
				int okind = (old >> 16) & 3;
				if (kind == MK_SCORCH || okind == kind || okind != MK_SCORCH)
				{
					// keep its place; a scorch over a hole becomes a scorch
					int nsize = min(3, max(((og >> 3) & 3) + 1, size));
					int r2 = ((old >> 16) & 0xFC) | (kind == MK_SCORCH ? MK_SCORCH : okind);
					int g2 = (og & 0xE0) | (nsize << 3) | tz;
					Put(u, v, 0xFF000000 | (r2 << 16) | (g2 << 8) | b);
					return;
				}
			}
		}
		int r = (ox << 5) | (oy << 2) | (kind & 3), g = (oz << 5) | ((size & 3) << 3) | tz;
		Put(u, v, 0xFF000000 | (r << 16) | (g << 8) | b);
	}

	void Put(int u, int v, int col)
	{
		mkCell.Insert(u | (v << 8), col & 0xFFFFFF);
		int k = mkMade % MK_KEEP;
		if (k < mkU.Size()) { mkU[k] = u; mkV[k] = v; mkCol[k] = col; }
		else { mkU.Push(u); mkV.Push(v); mkCol.Push(col); }
		mkMade++;
	}

	// soot: a burn is wider than one cube, so it is five marks, the middle and four round it on the surface
	// RUBBLE THAT WAS LYING HERE (RSQ Optimization's paint.zs idea: what the ring can no longer hold is painted where
	// it lay, not lost). A fourth look: kind 3 with the height offset's lowest bit set. Only on a spot with no mark yet.
	void AddRubble(Vector3 at)
	{
		if (!rsqbl_holes) return;
		at.z -= 0.4;
		int cx = int(floor(at.x / 8)), cy = int(floor(at.y / 8)), cz = int(floor(at.z / 8));
		int ox = clamp(int(at.x - cx * 8), 0, 7), oy = clamp(int(at.y - cy * 8), 0, 7), oz = clamp(int(at.z - cz * 8), 0, 7) | 1;
		int u = (cx & 31) + 32 * (cz & 7), v = (cy & 31) + 32 * ((cz >> 3) & 7);
		if (mkCell.CheckKey(u | (v << 8))) return;
		int b = (((cx >> 5) & 15) << 4) | ((cy >> 5) & 15);
		int r = (ox << 5) | (oy << 2) | MK_SCORCH, g = (oz << 5) | (1 << 3) | ((cz >> 6) & 7);
		Put(u, v, 0xFF000000 | (r << 16) | (g << 8) | b);
	}

	void AddScorch(Vector3 at, Vector3 n)
	{
		Vector3 a = (0, 0, 1);
		if (abs(n.z) > 0.7) a = (1, 0, 0);
		Vector3 t1 = (n cross a).Unit();
		Vector3 t2 = n cross t1;
		AddMark(at, MK_SCORCH, 3);
		AddMark(at + t1 * 7, MK_SCORCH, 2); AddMark(at - t1 * 7, MK_SCORCH, 2);
		AddMark(at + t2 * 7, MK_SCORCH, 2); AddMark(at - t2 * 7, MK_SCORCH, 2);
	}

	// ---------------------------------------------------------------- the painter (ui)
	// WHERE THE MARKS ARE PAINTED. Alone, into this mod's own canvas RSQBLIMP, with its marker rows. With the series'
	// lighting loaded (the class RSTL_Handler exists and its canvas RSTLRML is there), into the RIGHT HALF of RSTLRML,
	// a mark at (256 + u, v): the lighting's world shader reads them there, so holes and light show on the same wall
	// (the lighting lane's reply, 2026-12-19). Its left half, x 0 to 255, is the soft room light and is never touched;
	// no marker is painted there, the lighting's shader has its own. The class is looked up from a string at run time:
	// a class named outright must exist when this script is compiled.
	ui transient bool uInit;
	ui transient Canvas uCv;
	ui transient TextureID uWhite;
	ui transient Shape2DTransform uXf;
	ui transient int uCur;          // marks painted so far (counted as mkMade counts them)
	ui transient int uOff;          // 256 in the lighting's canvas, 0 in our own
	ui transient Map<int, int> uHas;    // what each texel holds: 1 a mark, 2 "a mark is near"

	// "A MARK IS NEAR" (rebuild lane 2026-12-22): blue 1 and no kind, into the 26 cubes round a mark that hold none. The shader
	// looks at a pixel's own cube first and is done where it is all 0: a hole is wider than its cube, and most walls have none.
	ui int PaintNear(int u, int v)
	{
		int x = u & 31, y = v & 31, z = ((v >> 5) << 3) | (u >> 5), n = 0;
		for (int i = 0; i < 27; i++)
		{
			int nx = (x + i % 3 - 1) & 31, ny = (y + (i / 3) % 3 - 1) & 31, nz = (z + i / 9 - 1) & 63;
			int nu = nx + 32 * (nz & 7), nv = ny + 32 * (nz >> 3), key = nu | (nv << 8);
			if (uHas.CheckKey(key)) continue;
			uHas.Insert(key, 2);
			Fill(uOff + nu, nv, uOff + nu + 1, nv + 1, 0xFF000001);
			n++;
		}
		return n;
	}

	ui void Fill(int x0, int y0, int x1, int y1, Color col)
	{
		uCv.DrawTexture(uWhite, false, -3000, -3000, DTA_DestWidth, 6512, DTA_DestHeight, 6512,
			DTA_ClipLeft, x0, DTA_ClipTop, y0, DTA_ClipRight, x1, DTA_ClipBottom, y1, DTA_Color, col);
	}

	override void UiTick()
	{
		if (automapactive) return;      // with the automap's fixed pitch the HUD plane can turn edge-on to the eye
		if (!uInit)
		{
			uWhite = TexMan.CheckForTexture("RSQBLWHT", TexMan.Type_Any);
			if (!uWhite.IsValid()) return;
			Name ln = 'RSTL_Handler';
			class<Object> lighting = ln;
			Canvas shared = lighting ? TexMan.GetCanvas("RSTLRML") : null;
			uOff = shared ? 256 : 0;
			uCv = shared ? shared : TexMan.GetCanvas("RSQBLIMP");
			if (!uCv) return;
			uInit = true;
			uHas.Clear();
			uXf = new("Shape2DTransform");
			uXf.Scale((16, 16));
			// a new map, or a loaded game: our part of the picture starts black and every kept mark is painted again
			uCv.SetTransform(uXf);
			if (shared) Fill(256, 0, 512, 256, 0xFF000000);
			else
			{
				Fill(0, 0, 256, 264, 0xFF000000);
				Fill(255, 258, 256, 259, 0xFFFF00FF);
				Fill(255, 261, 256, 262, 0xFF00FF00);
			}
			uCv.ClearTransform();
			uCur = max(0, mkMade - MK_KEEP);
			if (rsqbl_debug) Console.Printf("RSQBL: marks are painted into %s", shared ? "the lighting's canvas RSTLRML, right half" : "our own canvas RSQBLIMP");
		}
		if (uCur >= mkMade) return;
		if (mkMade - uCur > MK_KEEP) uCur = mkMade - MK_KEEP;
		uCv.SetTransform(uXf);
		int left = 900;                 // fills a tic: a long burst is caught up over a few tics
		while (uCur < mkMade && left > 0)
		{
			int k = uCur % MK_KEEP;
			Fill(uOff + mkU[k], mkV[k], uOff + mkU[k] + 1, mkV[k] + 1, mkCol[k]);
			uCur++; left--;
			int key = mkU[k] | (mkV[k] << 8);
			if (uHas.GetIfExists(key) != 1) { uHas.Insert(key, 1); left -= PaintNear(mkU[k], mkV[k]); }
		}
		uCv.ClearTransform();
	}
}
