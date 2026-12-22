// RSQ Texture Lights: the painter (ui): one fill, and what runs once a tic. What is painted: field.zs.
//
// HOW A CANVAS IS PAINTED IN VR (found for RSQ Droplets, Droplets/zscript/rsdr/paint.zs has the engine lines): the
// canvas pass sets no projection of its own while a headset is on, so a drawing lands wherever last frame's HUD matrix
// puts it; but a clip rectangle is a scissor in the canvas's own texels. So one very large quad of plain colour is
// drawn, and the clip rectangle cuts the exact texels. A run of light is one such fill.

extend class RSTL_Handler
{
	ui transient bool uInit;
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
			uWhite = TexMan.CheckForTexture("RSTLWHT", TexMan.Type_Any);
			uXf = new("Shape2DTransform");
			uXf.Scale((16, 16));
		}
		BenchTick();      // guard.zs: the frame rate test
		if (automapactive) return;      // with the automap's fixed pitch the HUD plane can turn edge-on to the eye
		if (FieldMode()) FieldPaint(clamp(rstl_fills, 40, 4000) * 3);      // (x 3: the field has seven canvases to fill; x 6 until its fills were joined, 2026-12-22)
	}
}
