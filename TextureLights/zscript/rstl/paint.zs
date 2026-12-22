// RSQ Texture Lights: the painter (ui). It paints each shown sheet's runs into the sheet's canvas.
//
// HOW A CANVAS IS PAINTED IN VR (found for RSQ Droplets, Droplets/zscript/rsdr/paint.zs has the engine lines): the
// canvas pass sets no projection of its own while a headset is on, so a drawing lands wherever last frame's HUD matrix
// puts it; but a clip rectangle is a scissor in the canvas's own texels. So one very large quad of plain colour is
// drawn, and the clip rectangle cuts the exact texels. A run of light is one such fill.

extend class RSTL_Handler
{
	ui transient bool uInit;
	ui transient int uGen[SMAX], uAt[SMAX];
	ui transient Canvas uCv[SMAX];
	ui transient TextureID uWhite;
	ui transient Shape2DTransform uXf;
	ui transient int uFills;

	ui void Fill(Canvas c, int x0, int y0, int x1, int y1, Color col)
	{
		c.DrawTexture(uWhite, false, -3000, -3000, DTA_DestWidth, 6512, DTA_DestHeight, 6512,
			DTA_ClipLeft, x0, DTA_ClipTop, y0, DTA_ClipRight, x1, DTA_ClipBottom, y1, DTA_Color, col);
		uFills++;
	}

	override void UiTick()
	{
		if (rstl_nopaint == 1 || rstl_nopaint == 3) return;      // TEST: no canvas is touched at all
		if (!uInit)
		{
			uInit = true;
			for (int k = 0; k < SMAX; k++) uGen[k] = -1;     // a loaded game: every shown sheet is painted again
			uWhite = TexMan.CheckForTexture("RSTLWHT", TexMan.Type_Any);
			uXf = new("Shape2DTransform");
			uXf.Scale((16, 16));
		}
		BenchTick();      // guard.zs: the frame rate test
		if (automapactive) return;      // with the automap's fixed pitch the HUD plane can turn edge-on to the eye
		if (FieldMode()) { FieldPaint(clamp(rstl_fills, 40, 4000) * 3); return; }     // (x 3: the field has seven canvases to fill; x 6 until its fills were joined, 2026-12-22)     // field.zs: no sheets, the surfaces read the light
		FieldClear();
		// Each fill is a draw call into a canvas: a tic paints at most rstl_fills of them, nearest canvases first
		// come first served; a sheet fades in over the next third of a second, so a late row is not seen arriving.
		int left = clamp(rstl_fills, 40, 4000);
		for (int k = 0; k < SMAX && left > 0; k++)
		{
			if (!tSheet[k]) continue;
			int s = tSheet[k] - 1;
			bool fresh = uGen[k] != tGen[k];
			if (!fresh && uAt[k] >= sRunCount[s]) continue;
			if (!uCv[k]) uCv[k] = TexMan.GetCanvas(String.Format("RSTLC%02d", k));
			Canvas c = uCv[k];
			if (!c) continue;
			c.SetTransform(uXf);
			if (fresh) { Fill(c, 0, 0, G, G, 0xFF000000); uGen[k] = tGen[k]; uAt[k] = 0; left--; }
			int first = sRunFirst[s], n = sRunCount[s];
			while (uAt[k] < n && left > 0)
			{
				int q = runPos[first + uAt[k]];
				int qy = (q >> 12) & 31;
				Fill(c, q & 63, qy, (q >> 6) & 63, qy + (q >> 17) + 1, runCol[first + uAt[k]]);
				uAt[k]++; left--;
			}
			c.ClearTransform();
		}
	}
}
