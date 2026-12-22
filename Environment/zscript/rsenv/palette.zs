// RSEnv_PaletteSwitch -- turns the 30th-anniversary grade pass (GLDEFS.rsenv "RSEnv_Palette") on and off from the menu.
// Its strength needs no script: GLDEFS binds the uniform to rsenv_palette_amt (gldefs.cpp:1593-1730, "= cvar"). Only the
// switch is here, because a pass that is enabled costs a full-screen pass per eye even at strength 0 (hw_postprocess.cpp:
// 905-919, 12_MODEL_LOOKS 12), so Off or a strength near 0 disables it.
// PPShader's switch is the renderer's, one global list that outlives levels and handlers (RSQ SlowMo body.zs:193-198
// learned this the hard way): this handler is STATIC, lives for the session, and writes the switch only when it changes.
// UI scope, local: the palette is this machine's look only; nothing in the playsim reads it.
class RSEnv_PaletteSwitch : StaticEventHandler
{
	private ui bool applied, on;
	private ui CVar cvOn, cvAmt;

	override void UiTick()
	{
		if (!cvOn) { cvOn = RSENV_CvKeep.Find('rsenv_palette'); cvAmt = RSENV_CvKeep.Find('rsenv_palette_amt'); }
		bool want = cvOn && cvOn.GetBool() && cvAmt && cvAmt.GetFloat() > 0.003;
		if (applied && want == on) return;
		applied = true;
		on = want;
		PPShader.SetEnabled("RSEnv_Palette", want);
	}
}
