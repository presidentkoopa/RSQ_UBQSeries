// RSEnv_BloomSwitch -- BLOOM BOOST, built in (owner 2026-12-22: "bake these into RSQ environment, give them complete
// rebuilds in zscript if you need to"). Was 3.01-Environmental_BloomBoost.pk3: two screen passes (GLDEFS.rsenv, shaders/rsenv/
// bloom_pre.fp and bloom_post.fp) and a handler that, every UI tic, found eight settings by name, wrote six uniforms and
// switched both passes on again.
// HERE: the uniforms are bound to the settings in GLDEFS ("= cvar", as the palette's strength), so nothing is written from
// script. Only the switch is left, written when it changes (PPShader's switch is the renderer's, one list for the session:
// palette.zs says why this handler is STATIC).
// WHEN THE PASSES RUN: Bloom Boost on, the engine's Bloom on (Bloom Boost's own rule: both), AND a slider off its default.
// At Gamma 1, Contrast 100, Brightness 0 the first pass is pow(c, 1) * 1 + 0 and the second undoes that: the picture is the
// same with them or without, and each enabled pass is a full-screen pass per eye. Bloom Boost ran both at its defaults.
// THE OLD PK3 LEFT IN THE LOAD ORDER (as OpenWindows, LiveReverb and MTO Liquids may be: oldmods.zs): its handler BBHandler
// then runs its own two passes from its own settings, and this one stands down, so nothing is done twice. No stand-in class
// is made for it: two classes of one name stop the game (zcc_compile.cpp:907, "Class name ... already exists"). So a save
// made with BloomBoost loaded holds a BBHandler and loads only while that pk3 is still there (serializer.cpp:696), the same
// as a save made with LiveReverb: finish those saves, then take the old pk3s out.
// UI scope, local: this machine's look only; nothing in the playsim reads it.
class RSEnv_BloomSwitch : StaticEventHandler
{
	private ui bool applied, on;
	private ui CVar cvOn, cvGamma, cvContrast, cvBright, cvBloom;
	private ui bool oldPack;   // BloomBoost's own pk3 is loaded too: it does the work, this stands down

	override void UiTick()
	{
		if (!cvOn)
		{
			cvOn = RSENV_CvKeep.Find('rsenv_bloom');
			cvGamma = RSENV_CvKeep.Find('rsenv_bloom_gamma');
			cvContrast = RSENV_CvKeep.Find('rsenv_bloom_contrast');
			cvBright = RSENV_CvKeep.Find('rsenv_bloom_bright');
			cvBloom = RSENV_CvKeep.Find('gl_bloom');
			Name hn = "BBHandler"; class<StaticEventHandler> hc = hn; oldPack = hc != null;   // by name: without that pk3 there is no such class
		}
		bool want = false;
		if (!oldPack && cvOn && cvGamma && cvContrast && cvBright && cvBloom && cvOn.GetBool() && cvBloom.GetBool())
			want = abs(cvGamma.GetFloat() - 1.0) > 0.0005 || abs(cvContrast.GetFloat() - 100.0) > 0.005 || abs(cvBright.GetFloat()) > 0.005;
		if (applied && want == on) return;
		applied = true;
		on = want;
		PPShader.SetEnabled("RSEnv_BloomPre", want);
		PPShader.SetEnabled("RSEnv_BloomPost", want);
	}
}
