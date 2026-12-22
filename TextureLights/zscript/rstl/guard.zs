// RSQ Texture Lights: THE RESET GUARD and THE FRAME RATE TEST (owner 2026-12-19 01:45).
//
// THE RESET GUARD. "Reset All RSQ Mods to Default" crashed the owner's game every time (rsmenu.zs, the row's own note
// has the cause: every setting of the series reset in one tic). The row that shows is the copy of whichever series
// mod loaded LAST, so the fix in this mod's copy would not be the one pressed. This handler, which runs at the title
// screen too, swaps whatever copy is there for this mod's (the same row, the same words, reset one mod a tic).
// Until every mod's menu file is stamped again from tools/rsmenu, this is what stops the crash.
class RSTL_ResetGuard : StaticEventHandler
{
	ui int tick;
	ui OptionMenuItemRSTLResetSeries test;

	override void UiTick()
	{
		// TEST (the rig cannot press a menu row): rstl_resettest 1 presses the row and steps it a mod a tic
		if (rstl_resettest == 1)
		{
			if (!test) { test = new("OptionMenuItemRSTLResetSeries").Init(null, "", ""); test.MenuEvent(Menu.MKEY_MBYes, false); }
			else if (!test.Step()) { test = null; RSTL_CvKeep.Find("rstl_resettest").SetInt(0); }
			return;
		}
		// TEST: 1..99 picks style n - 1 as the row would; 1PP SS takes part P (1 Light, 2 Lines, 3 Sky) of style SS - 1
		// (e.g. 207: the lines of style 6); 901..903 Save My Style 1..3; 910 Random Style; 920 Print This Style.
		if (rstl_looktest > 0)
		{
			int lt = rstl_looktest;
			RSTL_CvKeep.Find("rstl_looktest").SetInt(0);
			if (lt < 100) RSTL_Looks.Choose(lt - 1);
			else if (lt < 400) RSTL_Looks.ChoosePart(lt % 100 - 1, lt / 100);
			else if (lt >= 901 && lt <= 903) Console.Printf("RSTL style test: saved %d settings to slot %d", RSTL_Looks.SaveMine(lt - 901), lt - 900);
			else if (lt == 910) Console.Printf("RSTL style test: Random Style picked %d", RSTL_Looks.Shuffle());
			else if (lt == 920) RSTL_Looks.PrintNow();
			else if (lt == 930) Console.Printf("RSTL style test: now style %d, light from %d, lines from %d, sky from %d", RSTL_Looks.Current(), RSTL_Looks.CurrentPart(1), RSTL_Looks.CurrentPart(2), RSTL_Looks.CurrentPart(3));
		}
		if (++tick % 35 != 3) return;
		let top = OptionMenuDescriptor(MenuDescriptor.GetDescriptor('RSQ_RSOptions'));
		if (!top) return;
		for (int i = 0; i < top.mItems.Size(); i++)
		{
			let it = top.mItems[i];
			if (!it || (it is "OptionMenuItemRSTLResetSeries")) continue;
			String c = it.GetClassName();
			c = c.MakeLower();
			if (c.IndexOf("resetseries") < 0) continue;
			let old = OptionMenuItemSafeCommand(it);
			top.mItems[i] = new("OptionMenuItemRSTLResetSeries").Init(null, it.mLabel, old ? old.mPrompt : "");
		}
	}
}

// THE FRAME RATE TEST ("One-button benchmark": nothing since the fifteenth build had been measured on the owner's
// GPU, and the rig cannot measure it). Stand somewhere busy and press Frame Rate Test (or set rstl_bench 1). It
// measures the frame rate as things are, then with each lighting feature switched off in turn, and puts everything
// back. Each line: the frames a second without that feature, and what the feature costs a frame. In a headset the
// frame rate cannot rise above the display's own: a feature that reads "no cost" there costs less than the headroom.
extend class RSTL_Handler
{
	ui int bnStep, bnTic, bnFrames, bnT0;
	ui double bnKeep, bnBase;

	static clearscope String BenchName(int i)
	{
		static const String N[] = { "(as it is now)", "Shadows", "Things Cast Shadows", "Smoke In The Air", "Neon Floor Edges", "Neon Corners", "Neon Ledges",
			"Lit Pixels Glow", "Soft Room Light", "Floor And Ceiling Glow", "Haze In The Air", "Wet Ground", "Living Sky", "The whole field" };
		return i < N.Size() ? N[i] : "";
	}

	static clearscope String BenchCVar(int i)
	{
		static const String C[] = { "", "rstl_shadow", "rstl_thingshadow", "rstl_smoke", "rstl_gdflat", "rstl_gdcorner", "rstl_gdledge",
			"rstl_pixglow", "rstl_roomlight", "rstl_gdplanes", "rstl_haze", "rstl_wet", "rstl_sky", "rstl_field" };
		return i < C.Size() ? C[i] : "";
	}

	ui void BenchFrame()
	{
		if (bnStep > 0) bnFrames++;
	}

	ui void BenchTick()
	{
		if (bnStep == 0)
		{
			if (rstl_bench < 1) return;      // (2: the rig's short run, a few tics a step)
			bnStep = 1; bnTic = 0;
			Console.Printf("\cfRSTL frame rate test\c-: about %d seconds. Stand still.", 14 * 4);
		}
		int i = bnStep - 1;
		String cn = BenchCVar(i);
		let cv = cn != "" ? RSTL_CvKeep.Find(cn) : null;
		if (bnTic == 0 && cv) { bnKeep = cv.GetFloat(); cv.SetFloat(0); }
		int settle = rstl_bench == 2 ? 3 : 35, meas = rstl_bench == 2 ? 6 : 105;
		if (bnTic == settle) { bnFrames = 0; bnT0 = MSTime(); }      // a second to settle, then three measured
		bnTic++;
		if (bnTic < settle + meas) return;
		double secs = max(1, MSTime() - bnT0) / 1000.0;
		double fps = bnFrames / secs;
		if (cv) cv.SetFloat(bnKeep);
		if (i == 0) { bnBase = fps; Console.Printf("RSTL bench: %-24s %6.1f frames a second", BenchName(i), fps); }
		else if (i > 0 && cn != "" && !cv) Console.Printf("RSTL bench: %-24s (no such setting)", BenchName(i));
		else
		{
			double cost = bnBase > 0 && fps > 0 ? (1000.0 / bnBase - 1000.0 / fps) : 0;
			Console.Printf("RSTL bench: without %-16s %6.1f frames a second: it costs %s", BenchName(i), fps, cost > 0.15 ? String.Format("%.1f ms a frame", cost) : "nothing measurable");
		}
		bnStep++; bnTic = 0;
		if (BenchName(bnStep - 1) == "")
		{
			bnStep = 0;
			RSTL_CvKeep.Find("rstl_bench").SetInt(0);
			Console.Printf("\cfRSTL frame rate test done\c-: everything is back as it was. The lines above are in the log too.");
		}
	}

	// A HUE AS A COLOR (the styles' sky and weather colors are hues: a slider can set one, and a Global Style's table
	// can hold one as a plain number). 0 to 359 round the color wheel, strong and bright; 360 is white.
	static clearscope int HueRGB(int h)
	{
		if (h < 0 || h >= 360) return 0xFFFFFF;
		double c = 0.85, hp = h / 60.0, x = c * (1.0 - abs(hp % 2.0 - 1.0)), m = 1.0 - c;
		double r = 0, g = 0, b = 0;
		switch (int(hp))
		{
		case 0: r = c; g = x; break;
		case 1: r = x; g = c; break;
		case 2: g = c; b = x; break;
		case 3: g = x; b = c; break;
		case 4: r = x; b = c; break;
		default: r = c; b = x; break;
		}
		return (int((r + m) * 255) << 16) | (int((g + m) * 255) << 8) | int((b + m) * 255);
	}
}
