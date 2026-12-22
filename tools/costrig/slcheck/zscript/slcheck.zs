// SLCheck: TEST ONLY. Every frame: each kept HUD answer against the same answer worked out afresh. Any difference is printed.
class SLCheck : EventHandler
{
	ui int frames, bad, drawn[8]; ui bool said; ui TFLV_HUD g; ui int same, moved; ui double pcx, pcy;
	ui void Cmp(String n, double a, double b) { if (a != b) { bad++; if (bad < 40) Console.Printf("SLCHECK DIFF t%d %s kept %f fresh %f", level.maptime, n, a, b); } }
	override void RenderOverlay(RenderEvent e)
	{
		if (gamestate != GS_LEVEL || !players[consoleplayer].mo) return;
		frames++;
		double a, b, c, d, a2, b2, c2, d2;
		[a, b, c, d] = RS_ScoreHUD.Layout(consoleplayer); [a2, b2, c2, d2] = RS_ScoreHUD.WorkOutLayout(consoleplayer);
		Cmp("score.cx", a, a2); Cmp("score.cy", b, b2); Cmp("score.vw", c, c2); Cmp("score.vh", d, d2);
		if (a != pcx || b != pcy) { moved++; pcx = a; pcy = b; }
		[a, b, c, d] = RSQMB_Handler.MeterRect(); [a2, b2, c2, d2] = RSQMB_Handler.WorkOutMeterRect();
		Cmp("meter.x", a, a2); Cmp("meter.y", b, b2); Cmp("meter.w", c, c2); Cmp("meter.h", d, d2);
		Cmp("meter.bottom", RSQMB_Handler.MeterBottom(), RSQMB_Handler.WorkOutMeterBottom());
		bool up = !RSQMB_Handler.StackShown() && RSQMB_Handler.MeterShown();
		Cmp("svc meter.x", RSQMB_Service.MeterBar("meter.x"), up ? a2 : -1); Cmp("svc meter.w", RSQMB_Service.MeterBar("meter.w"), up ? c2 : -1); Cmp("svc meter.h", RSQMB_Service.MeterBar("meter.h"), up ? d2 : -1);
		if (up) drawn[0]++; if (RSQMB_Handler.StackShown()) drawn[1]++;
		[a, b, c] = RSQSM_Countdown.Slot(); [a2, b2, c2] = RSQSM_Countdown.WorkOutSlot(0);
		Cmp("slot.cx", a, a2); Cmp("slot.y", b, b2); Cmp("slot.h", c, c2);
		Cmp("countdown.bottom", RSQSM_Countdown.Bottom(), RSQSM_Countdown.WorkOutBottom());
		let ff = RSQFF_Meter(EventHandler.Find("RSQFF_Meter"));
		if (ff && ff.plAt == gametic) { drawn[2]++; double mx, mw; [a, b, c, d, mx, mw] = ff.Place(); Cmp("ff.x", ff.plBx, a); Cmp("ff.y", ff.plY, b); Cmp("ff.w", ff.plBw, c); Cmp("ff.h", ff.plBh, d); }
		let gb = TFLV_EventHandler(StaticEventHandler.Find("TFLV_EventHandler"));
		if (gb && gb.hud && gb.ShouldDrawHUD(consoleplayer))
		{
			if (!g) g = new("TFLV_HUD");
			for (int h = 0; h < 2; h++)
			{
				if (!gb.gaugeOn[h]) continue;
				drawn[3 + h]++;
				gb.hud.CalibrateForHand(h); g.WorkOutBox(h);
				Cmp("gauge.x", gb.hud.hudx, g.hudx); Cmp("gauge.y", gb.hud.hudy, g.hudy); Cmp("gauge.w", gb.hud.hudw, g.hudw); Cmp("gauge.fbw", gb.hud.fbw, g.fbw); Cmp("gauge.scale", gb.hud.scale, g.scale); Cmp("gauge.mirror", gb.hud.mirror, g.mirror); Cmp("gauge.alpha", gb.hud.alpha, g.alpha); Cmp("gauge.ss", gb.hud.screenscale, g.screenscale);
				TFLV_CurrentStats s; let st = gb.playerstats[consoleplayer];
				if (st.GetCurrentStatsForHand(h, s))
				{
					String w = String.Format(StringTable.Localize("$TFLV_HUD_LVXP"), s.wlvl, s.wxp, s.wmax);
					if (w != gb.hud.saidWxp[h]) { bad++; Console.Printf("SLCHECK DIFF t%d gauge words %s / %s", level.maptime, gb.hud.saidWxp[h], w); }
					if (String.Format("%d/%d", s.pxp, s.pmax) != gb.hud.saidPxp[h]) { bad++; Console.Printf("SLCHECK DIFF player words"); }
				}
				else { bad++; Console.Printf("SLCHECK DIFF gauge on without stats"); }
				// the letters' colour against Tint, over the range it is given
				let lf = gb.hud.Life(h); double r0, g0, b0, am, hot; double t = gametic + e.FracTic;
				for (int q = 0; q < 6; q++)
				{
					double fr = q / 5.0, ph = (frames * 37 + q * 55) % 360; bool rd = q == 5, cy = q == 3; double kick = t - (frames % 12), fl = t - (frames % 30);
					uint base = 0xFF000000 | (frames * 7919 & 0xFFFFFF);
					uint want = lf.Tint(base, fr, ph, kick, fl, t, rd, cy);
					[r0, g0, b0, am, hot] = lf.TintLine(base, fr, kick, fl, t, rd, cy);
					double k = 1.0 - am + am * (0.5 + 0.5 * sin(ph)); double cr = r0 * k, cg = g0 * k, cb = b0 * k;
					cr += (255 - cr) * hot; cg += (255 - cg) * hot; cb += (255 - cb) * hot;
					uint got = 0xFF000000 | (uint(clamp(cr, 0, 255)) << 16) | (uint(clamp(cg, 0, 255)) << 8) | uint(clamp(cb, 0, 255));
					if (got != want) { bad++; if (bad < 40) Console.Printf("SLCHECK DIFF tint %x %x", got, want); }
				}
			}
		}
		if (frames % 50 == 0) Console.Printf("SLCHECK t%d %d frames, %d differences; layout moved %d times; seen: meter %d, boss bar %d, bulb %d, gauges %d %d", level.maptime, frames, bad, moved, drawn[0], drawn[1], drawn[2], drawn[3], drawn[4]);
		if (level.maptime > 700 && !said) { said = true; Times(); }
	}
	ui void T(String n, double t0, int r) { Console.Printf("SLTIME %-34s %.2f us", n, (MSTimeF() - t0) * 1000.0 / r); }
	ui void Times()
	{
		int R = 200; double t, a, b, c, d; int k; let p = players[consoleplayer];
		t = MSTimeF(); for (int i = 0; i < R; i++) [a, b, c, d] = RS_ScoreHUD.WorkOutLayout(consoleplayer); T("Score WorkOutLayout", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) [a, b, c, d] = RS_ScoreHUD.Layout(consoleplayer); T("Score Layout (kept)", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) k += RS_ScoreHUD.LayoutPx("hud.bar.w"); T("Score LayoutPx", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) [a, b, c, d] = RSQMB_Handler.WorkOutMeterRect(); T("Miniboss WorkOutMeterRect", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) k += RSQMB_Handler.StackShown(); T("Miniboss StackShown", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) k += RSQMB_Handler.MeterShown(); T("Miniboss MeterShown", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) k += RSQMB_Handler.WaitLine().Length(); T("Miniboss WaitLine", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) k += RSQMB_Handler.RankLine().Length(); T("Miniboss RankLine", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) k += RSQMB_Handler.ExShown(); T("Miniboss ExShown", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) [a, b, c] = RSQSM_Countdown.WorkOutSlot(0); T("SlowMo WorkOutSlot", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) k += RSQSM_Countdown.WorkOutBottom(); T("SlowMo WorkOutBottom", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) k += RSQSM_Countdown.StoreOn(); T("SlowMo StoreOn", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) a += RSQSM_Countdown.SCv("rsqsm_adr_min", 25); T("SlowMo SCv (CvKeep.Find)", t, R);
		t = MSTimeF(); for (int i = 0; i < R; i++) a += RSQSM_Countdown.UCv("rsqsm_cdbar", 1); T("SlowMo UCv (CvKeep.Get)", t, R);
		TextureID te = TexMan.CheckForTexture("RSQSMHE", TexMan.Type_Any), tw = TexMan.CheckForTexture("RSQSMHW", TexMan.Type_Any);
		t = MSTimeF(); for (int i = 0; i < 40; i++) RSQSM_Countdown.Draw(te, tw, 1, 1, 100, 10, 1.0, 0xFF101010, 0xFF101010, 0xFF101010, 0.01, true, 0, 5, 0.01); T("SlowMo Draw (a full bar)", t, 40);
		t = MSTimeF(); for (int i = 0; i < 40; i++) RSQSM_Countdown.DrawCause("SLOW MOTION", 1, 1, 100, 10, 0.02); T("SlowMo DrawCause", t, 40);
		let hd = RS_ScoreHUD(EventHandler.Find("RS_ScoreHUD")); let tr = RS_ScoreTracker(p.mo.FindInventory("RS_ScoreTracker"));
		if (hd && hd.dmg && tr) { t = MSTimeF(); for (int i = 0; i < 40; i++) hd.dmg.Draw(tr, consoleplayer, 640, 480); T("Score DMG Draw (kept)", t, 40);
			t = MSTimeF(); for (int i = 0; i < 40; i++) { hd.dmg.rAt = 0; hd.dmg.Draw(tr, consoleplayer, 640, 480); } T("Score DMG Draw + Reckon", t, 40); }
		let gb = TFLV_EventHandler(StaticEventHandler.Find("TFLV_EventHandler")); TFLV_CurrentStats s;
		if (gb && gb.hud) { let st = gb.playerstats[consoleplayer];
			t = MSTimeF(); for (int i = 0; i < R; i++) k += st.GetCurrentStatsForHand(0, s); T("Bonsai GetCurrentStatsForHand", t, R);
			t = MSTimeF(); for (int i = 0; i < R; i++) gb.hud.WorkOutBox(0); T("Bonsai WorkOutBox", t, R);
			t = MSTimeF(); for (int i = 0; i < R; i++) gb.hud.Said(0, gb.gaugeMain); T("Bonsai Said", t, R);
			t = MSTimeF(); for (int i = 0; i < 40; i++) if (gb.gaugeOn[0]) gb.hud.DrawForHand(gb.gaugeMain, 0); T("Bonsai DrawForHand 0 (kept)", t, 40);
			Console.Printf("SLTIME words: '%s' '%s' '%s' '%s'", gb.hud.saidLv[0], gb.hud.saidPxp[0], gb.hud.saidName[0], gb.hud.saidWxp[0]);
			let lf = gb.hud.Life(0);
			t = MSTimeF(); for (int i = 0; i < 40; i++) gb.hud.TextLive("0123456789", 0xFFFFFFFF, 1, 1, 0, lf, 0.5, 10, 100, 100, 105, false, false); T("Bonsai TextLive 10 letters", t, 40);
			t = MSTimeF(); for (int i = 0; i < 40; i++) for (int j = 0; j < 10; j++) Screen.DrawChar(NewSmallFont, Font.CR_WHITE, 1, 1, 65, DTA_VirtualWidth, 500, DTA_VirtualHeight, 500, DTA_KeepRatio, true, DTA_Color, 0xFF101010, DTA_Alpha, 0.01); T("10 x DrawChar", t, 40); }
	}
}
