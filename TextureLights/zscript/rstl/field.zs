// RSQ Texture Lights: THE FIELD (experimental, 2026-12-18). The same light, worked out the same way (sheets.zs), but
// shown without a single sheet: the walls, floors, ceilings and things read it themselves.
//
// WHY. A sheet is a flat model drawn ADDITIVE over the floor: it can only add a colour on top of what is there. So
// the light lies on the floor like a grey film instead of lighting the floor's own picture, it has the sheet's edges,
// and nothing but floors (and a lamp's own wall) can have it. A light has to MULTIPLY the surface, and only the
// surface's own shader can do that.
//
// HOW. Every wall, flat and sprite of the IWAD gets one small material shader (shaders/rstl/field_*.fp, GLDEFS.field).
// The engine hands every shader the pixel's place in the map (pixelpos, main.vp:70). The shader turns that place into
// a texel of ONE canvas, RSTLFLD: 256 x 256 texels, 16 map units each, the map wrapped round it every 4096 units
// (no origin to pass, so no uniform is needed; past 1536 units from the eye the light fades out, so a far copy is
// never seen). What it reads there goes into the material's Bright, the slot a brightmap uses (main.fp:756): the engine
// adds it to the room's light and multiplies the texture by the sum. Brightmaps survive the lite shader, so this does.
//   RSTLFLD  the light on the floor at that spot (its square root, as the sheets keep it)
//   RSTLFLZ  how high the strongest lamp over that spot hangs: a wall, a ceiling or a monster takes the floor's light
//            times 2 h^2 / (h^2 + dz^2), h the lamp's height over the floor, dz how far above or below the lamp it is
//   RSTLHDR  (rows 250 to 253) up to 4 MOVING lights (a missile, a blast, a gun's flash): 4 texels each, painted every tic. The shader
//            lights every pixel from them itself. The game's dynamic lights stay OFF.
// The canvases are painted with the scissored fills of paint.zs, a row of a cell at a time, so a cell is never seen
// half black.

extend class RSTL_Handler
{
	const FCELLS = 8;               // the canvas is 8 x 8 sheets
	const DYN_MAX = 4;
	const DYN_TRACK = 48;

	int fldSerial;                  // goes up whenever a sheet's picture changes

	// IS THE FIELD'S WALL SHADER THE ONE THAT WON? This pack and the merged Glow In The Dark carry the same
	// shaders/rsqne/wall.fp, so any order of those two is right. But a Glow In The Dark WITHOUT the field, loaded after
	// this pack, puts its own wall.fp and materials on top: then no wall or floor reads the field, and the light is shown
	// on the sheets instead, as before, with one line in the console to say so.
	transient int fldWorld;         // 1 yes, 2 no
	clearscope bool FieldMode() { return rstl_field && fldWorld == 1; }

	void FieldAsk()
	{
		int l = Wads.CheckNumForFullName("shaders/rsqne/wall.fp");
		String t = l >= 0 ? Wads.ReadLump(l) : "";
		fldWorld = t.IndexOf("RF_Field") >= 0 ? 1 : 2;
		if (fldWorld == 2 && rstl_field)
			Console.Printf("RSQ Texture Lights: Surfaces Read The Light needs RSQ_GlowInTheDark_FIELD_EXPERIMENTAL in place of RSQ_GlowInTheDark_EXPERIMENTAL (a wall shader without the field was loaded after this pack). Showing the lit sheets instead.");
	}

	// ---- the moving lights: what could shine (saved with the game; which 4 are shown is each machine's own) ----
	// A MOVING LIGHT IS SOMETHING YOU CAN SEE GLOWING. The first build took every +MISSILE actor, and mods fire
	// invisible ones all day: LiveReverb's DistanceCheckerCeiling (8 from the player every 18 tics, to measure the room),
	// Brutal Doom's Headkicking and BrutalTeleportDest, smoke and flame trails. Each became a gold light, and its "blast"
	// when it stopped: the whole view flashed gold twice a second (owner 2026-12-18, Maps of Chaos E1M1; found with his
	// own load order on the rig). Now a thing is tracked only if it can do damage, and shines only while it is drawn,
	// bright (a fullbright frame, +BRIGHT or additive) and no faster than a rocket; its blast only if it shone in flight.
	Array<Actor> mAct;
	Array<int> mBoom;               // tics since it stopped being a missile (its blast)
	Array<int> mLit;                // 1: it shone while it flew
	int mTnt;                       // the empty sprite's index + 1 (0: not asked yet)

	// The nearest floor sheet in range that has no picture is worked out next. No canvas count to respect here.
	void GiveField()
	{
		for (int k = 0; k < SMAX; k++) if (tSheet[k]) Release(k);
		if (jOn || !rstl_pools) return;
		double range = rstl_range + 300; range *= range;
		int best = -1; double bd = range;
		for (int s = 0; s < sKey.Size(); s++)
		{
			if (sState[s] || (sKey[s] & WALLBIT)) continue;
			double d = SheetNear2(s);
			if (d < bd) { bd = d; best = s; }
		}
		if (best >= 0) StartJob(best);
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		Actor t = e.Thing;
		if (t && t.GetClassName() == 'RSQGN_Boom') { Boom(t.pos, 1.3, true); return; }
		if (!t || !t.bMissile || mAct.Size() >= DYN_TRACK || t.IsZeroDamage()) return;
		mAct.Push(t); mBoom.Push(0); mLit.Push(0);
	}

	// Drawn, and glowing: a fullbright frame, +BRIGHT, or an additive sprite. Never the empty sprite.
	clearscope bool DynGlows(Actor a)
	{
		if (a.bInvisible || a.alpha < 0.35 || !a.curstate || a.curstate.sprite == mTnt - 1) return false;
		int rs = a.GetRenderStyle();
		if (rs == STYLE_None) return false;
		return a.bBright || a.curstate.bFullbright || rs == STYLE_Add;
	}

	void DynTick()
	{
		if (!mTnt) mTnt = Actor.GetSpriteIndex('TNT1') + 1;
		if (mLit.Size() != mAct.Size()) mLit.Resize(mAct.Size());       // a save from the first build
		GlowTick();
		for (int k = mAct.Size() - 1; k >= 0; k--)
		{
			Actor a = mAct[k];
			if (a && !a.bMissile)
			{
				if (!mBoom[k] && mLit[k] && GoesBoom(a)) Boom(a.pos, 1.0, true);      // events.zs: a rocket going off
				mBoom[k]++;
			}
			else if (a && !mLit[k] && DynGlows(a) && a.vel.Length() < 70) mLit[k] = 1;
			// gone, its blast over, or 2 seconds old and never seen to shine: its place goes to the next one
			if (!a || mBoom[k] > 12 || (mBoom[k] > 0 && !mLit[k]) || (!mLit[k] && a.GetAge() > 70)) { mAct.Delete(k); mBoom.Delete(k); mLit.Delete(k); }
		}
		if (rstl_debug && level.maptime % 35 == 9)
		{
			String ls = "";
			for (int k = 0; k < mAct.Size() && k < 14; k++) if (mAct[k]) ls = ls .. mAct[k].GetClassName() .. (mBoom[k] ? "*" : "") .. (mLit[k] ? "+" : "") .. " ";
			Console.Printf("RSTL moving t%d: %d tracked, extralight %d: %s", level.maptime, mAct.Size(), players[consoleplayer].extralight, ls);
		}
	}

	// ======================================================================================================
	// The painter (ui)
	// ======================================================================================================
	ui transient bool fInit;
	ui transient Canvas fCv, fCz, fCs, fCh, fCr, fCg[3];
	ui transient int fGT, fA5[3];                   // the glow cell being painted, and its next run in each layer
	ui transient Array<int> fPal0, fPal1, fPalH;    // the palette as painted: each sector's floor colour, ceiling colour, heights
	ui transient int fTile, fA4, fSwLast, fSw2Last, fSw3Last, fSw4Last, fSw5Last, fSw6Last, fGrpLast[256], fGrpN;
	ui transient Array<int> fA3;
	ui transient int fDoorLast[256], fSkyLast, fSunLast, fFlashLast;
	ui transient Service fEnv;
	ui transient bool fEnvAsked;
	ui transient int fSig[64], fNow[64];
	ui transient int fCell, fRow;                   // the cell being painted (-1 none) and its next row
	ui transient Array<int> fList, fA1, fA2;        // its sheets, and each one's next run in both layers
	ui transient int fFills, fCellN;

	ui static int DynColor(Actor a)
	{
		String n = a.GetClassName();
		n = n.MakeLower();
		if (n.IndexOf("plasma") >= 0) return 0x4078FF;
		if (n.IndexOf("bfg") >= 0 || n.IndexOf("baron") >= 0 || n.IndexOf("arachno") >= 0) return 0x50FF60;
		if (n.IndexOf("caco") >= 0) return 0xB050FF;
		return 0xFF9838;
	}

	// Switched back to the sheets in mid game: the canvases go black, so no surface reads light twice.
	ui void FieldClear()
	{
		if (!fInit) return;
		fInit = false;
		if (fCv) { fCv.SetTransform(uXf); Fill(fCv, 0, 0, 256, 256, 0xFF000000); fCv.ClearTransform(); }
		if (fCz) { fCz.SetTransform(uXf); Fill(fCz, 0, 0, 256, 256, 0xFF000000); fCz.ClearTransform(); }
		if (fCs) { fCs.SetTransform(uXf); Fill(fCs, 0, 0, 256, 256, 0xFF000000); fCs.ClearTransform(); }
		if (fCh) { fCh.SetTransform(uXf); Fill(fCh, 0, 0, 256, 256, 0xFF000000); fCh.ClearTransform(); }
		if (fCr) { fCr.SetTransform(uXf); Fill(fCr, 0, 0, 256, 256, 0xFF000000); fCr.ClearTransform(); }
		for (int k = 0; k < 3; k++) if (fCg[k]) { fCg[k].SetTransform(uXf); Fill(fCg[k], 0, 0, 256, 256, 0xFF000000); fCg[k].ClearTransform(); }
	}

	// THE NUMBERS (RSTLHDR, 256 x 256), written when they change. Rows 4 to 249 are the glow's palette (glow.zs). Rows 250
	// to 253, x 0 to 15, are the moving lights, the rings and THE MARKER (they had a canvas of their own, RSTLDYN, until
	// the field needed more than the 8 textures a material may be given). Rows 0 to 3, written when they change and read by every surface's shader:
	//   row 0   x 0: the sky's colour times its strength / 4;  x 1: the sun's (or moon's) colour times its strength / 2;
	//           x 2: red = a lightning flash, tics left / 8
	//           x 3: this machine's switches. red = how much of Glow In The Dark's wall band is CUT (0 none of it),
	//                green = the glow round lit pixels / 2, blue = how much of the soft room light is shown
	//           x 4: red = Floor And Ceiling Glow / 2, green = Neon Corners, blue = Neon Ledges
	//   row 1   x = a door's number (door + 1, the first 255 doors): how far it stands open, 0 to 255
	//   row 2   x = a bright room's number (rooms.zs): its lamps' colour (as bright as white is) times its light now over its
	//                light when it was worked out, / 2
	//   row 3   x = the same: red = the light round it, green = how high its ceiling lamps hang (z / 8 + 128; 255 none),
	//                blue = its own light level when it was worked out
	ui void HeaderPaint()
	{
		if (!fEnvAsked)
		{
			fEnvAsked = true;
			let it = ServiceIterator.Find("RSEnv_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSEnv_Service') fEnv = s;
		}
		int sky = 0, sun = 0, flash = 0;
		if (fEnv && rstl_windows && fEnv.GetIntUI("outside") == 1)
		{
			double k = clamp(rstl_winbright, 0.0, 2.0);
			double sp = clamp(fEnv.GetIntUI("spill.strength") / 1000.0, 0.0, 1.0) * 1.6 * k / 4.0;
			double su = clamp(fEnv.GetIntUI("sun.strength") / 1000.0, 0.0, 1.0) * 0.5 * k / 2.0;
			int sc = fEnv.GetIntUI("sky.color"), uc = fEnv.GetIntUI("sun.color");
			sky = (int(((sc >> 16) & 255) * sp) << 16) | (int(((sc >> 8) & 255) * sp) << 8) | int((sc & 255) * sp);
			sun = (int(((uc >> 16) & 255) * su) << 16) | (int(((uc >> 8) & 255) * su) << 8) | int((uc & 255) * su);
			flash = clamp(fEnv.GetIntUI("flash"), 0, 8) * 31;
		}
		fCh.SetTransform(uXf);
		if (sky != fSkyLast) { fSkyLast = sky; Fill(fCh, 0, 0, 1, 1, 0xFF000000 | sky); }
		if (sun != fSunLast) { fSunLast = sun; Fill(fCh, 1, 0, 2, 1, 0xFF000000 | sun); }
		if (flash != fFlashLast) { fFlashLast = flash; Fill(fCh, 2, 0, 3, 1, 0xFF000000 | (flash << 16)); }
		int nd = min(dSec.Size(), 255);
		for (int d = 0; d < nd; d++)
		{
			int v = int(DoorOpen(d) * 255);
			if (v == fDoorLast[d + 1]) continue;
			fDoorLast[d + 1] = v;
			Fill(fCh, d + 1, 1, d + 2, 2, 0xFF000000 | (v << 16) | (v << 8) | v);
		}
		int sw = (int((1.0 - clamp(rstl_gdband, 0.0, 1.0)) * 255) << 16) | (int(clamp(rstl_pixglow, 0.0, 2.0) * 127.5) << 8) | int(clamp(rstl_roomlight, 0.0, 1.0) * 255);
		sw |= int(clamp(rstl_gdplanes, 0.0, 2.0) * 127.5) << 24;
		int sw2 = (int(clamp(rstl_gdcorner, 0.0, 1.0) * 255) << 8) | int(clamp(rstl_gdledge, 0.0, 1.0) * 255);
		if (sw != fSwLast || sw2 != fSw2Last) { fSwLast = sw; fSw2Last = sw2; Fill(fCh, 3, 0, 4, 1, 0xFF000000 | sw); Fill(fCh, 4, 0, 5, 1, 0xFF000000 | (((sw >> 24) & 255) << 16) | sw2); }
		// x5: red = SHADOWS, how dark (field.glsl RF_Shadow)
		// x5: red = SHADOWS, how dark (RF_Shadow); green = Neon Brightness / 2, blue = Neon Pulse (RF_Neon)
		// x6: red = Neon Static, green = Blackout (RF_Blackout)
		int sw3 = (int(clamp(rstl_shadow, 0.0, 1.0) * 255) << 16) | (int(clamp(rstl_neon, 0.0, 2.0) * 127.5) << 8) | int(clamp(rstl_neonpulse, 0.0, 1.0) * 255);
		int sw4 = (int(clamp(rstl_neonstatic, 0.0, 1.0) * 255) << 16) | (int(clamp(rstl_blackout, 0.0, 1.0) * 255) << 8) | int(clamp(rstl_grid, 0.0, 1.0) * 255);
		// x7: red = Wireframe Shows (the look) x 80, green = the kill streak, blue = hurt (frames.zs)
		int sw5 = (clamp(rstl_wfmode, 0, 2) * 80 << 16) | (int(clamp(wfStreak, 0.0, 1.0) * 255) << 8) | int(clamp(wfHurt, 0.0, 1.0) * 255);
		if (sw5 != fSw5Last) { fSw5Last = sw5; Fill(fCh, 7, 0, 8, 1, 0xFF000000 | sw5); }
		// x8: red = Living Sky, green = its stars (RSQ Environment shaders/rsenv/sky.fp)
		int sw6 = (int(clamp(rstl_sky, 0.0, 1.0) * 255) << 16) | (int(clamp(rstl_skystars, 0.0, 1.0) * 255) << 8);
		if (sw6 != fSw6Last) { fSw6Last = sw6; Fill(fCh, 8, 0, 9, 1, 0xFF000000 | sw6); }
		if (sw3 != fSw3Last || sw4 != fSw4Last) { fSw3Last = sw3; fSw4Last = sw4; Fill(fCh, 5, 0, 6, 1, 0xFF000000 | sw3); Fill(fCh, 6, 0, 7, 1, 0xFF000000 | sw4); }
		// the bright rooms: found again (another set of numbers)? then every one is painted again
		if (fGrpN != rmBuildN) { fGrpN = rmBuildN; for (int c = 0; c < 256; c++) fGrpLast[c] = -1; }
		int ng = rmBuilt ? min(rmGL.Size(), 255) : 0;
		double tk = clamp(rstl_roomtint, 0.0, 1.0);
		for (int g = 0; g < ng; g++)
		{
			double f = clamp(level.sectors[rmGSec[g]].lightlevel / double(max(1, rmGL[g])), 0.0, 2.0) * 127.5;
			int col = rmGCol[g];
			if (!rmGL[g])
			{
				// a pool: its own colour (Glow In The Dark's for that liquid when it has one, pulsing with it) at Liquid Light's strength
				Sector ps = level.sectors[rmGSec[g]];
				if (ps.GetGlowHeight(Sector.floor) > 0 && (int(ps.GetGlowColor(Sector.floor)) & 0xFFFFFF)) col = int(ps.GetGlowColor(Sector.floor)) & 0xFFFFFF;
				double k = clamp(rstl_liqlight, 0.0, 2.0) * 0.5;
				int pv = (min(255, int(((col >> 16) & 255) * k)) << 16) | (min(255, int(((col >> 8) & 255) * k)) << 8) | min(255, int((col & 255) * k));
				if (pv == fGrpLast[g + 1]) continue;
				if (fGrpLast[g + 1] == -1) Fill(fCh, g + 1, 3, g + 2, 4, 0xFF000000 | (rmGZ[g] << 8));
				fGrpLast[g + 1] = pv;
				Fill(fCh, g + 1, 2, g + 2, 3, 0xFF000000 | pv);
				continue;
			}
			double cr = 1, cg = 1, cb = 1;
			if (col)
			{
				double m = max(1.0, max((col >> 16) & 255, max((col >> 8) & 255, col & 255)));
				cr = 1 + (((col >> 16) & 255) / m - 1) * tk; cg = 1 + (((col >> 8) & 255) / m - 1) * tk; cb = 1 + ((col & 255) / m - 1) * tk;
				// a colour changes the light's hue, not how bright it is
				double lum = max(0.2, 0.299 * cr + 0.587 * cg + 0.114 * cb);
				cr /= lum; cg /= lum; cb /= lum;
			}
			int v = (min(255, int(cr * f)) << 16) | (min(255, int(cg * f)) << 8) | min(255, int(cb * f));
			if (v == fGrpLast[g + 1]) continue;
			if (fGrpLast[g + 1] == -1) Fill(fCh, g + 1, 3, g + 2, 4, 0xFF000000 | (rmGA[g] << 16) | (rmGZ[g] << 8) | rmGL[g]);
			fGrpLast[g + 1] = v;
			Fill(fCh, g + 1, 2, g + 2, 3, 0xFF000000 | v);
		}
		TorchPaint();     // row 254 (torch.zs)
		DarkPaint();      // row 255 (dark.zs)
		fCh.ClearTransform();
	}

	ui void FieldPaint(int budget)
	{
		let cam = players[consoleplayer].camera;
		if (!cam) return;
		if (!fInit)
		{
			fInit = true;
			fCv = TexMan.GetCanvas("RSTLFLD"); fCz = TexMan.GetCanvas("RSTLFLZ"); 
			fCs = TexMan.GetCanvas("RSTLSKY"); fCh = TexMan.GetCanvas("RSTLHDR"); fCr = TexMan.GetCanvas("RSTLRML");
			fCg[0] = TexMan.GetCanvas("RSTLGLF"); fCg[1] = TexMan.GetCanvas("RSTLGLC"); fCg[2] = TexMan.GetCanvas("RSTLGLS");
			fGT = -1; fPal0.Clear(); fPal1.Clear(); fPalH.Clear();
			for (int k = 0; k < 3; k++) if (fCg[k]) { fCg[k].SetTransform(uXf); Fill(fCg[k], 0, 0, 256, 256, 0xFF000000); fCg[k].ClearTransform(); }
			fSwLast = -1; fSw2Last = -1; fSw3Last = -1; fSw4Last = -1; fSw5Last = -1; fSw6Last = -1; fGrpN = -1; fTile = -1;
			for (int c = 0; c < 256; c++) fDoorLast[c] = -1;
			fSkyLast = -1; fSunLast = -1; fFlashLast = -1;
			if (!uXf) { uXf = new("Shape2DTransform"); uXf.Scale((16, 16)); }
			if (!uWhite.IsValid()) uWhite = TexMan.CheckForTexture("RSTLWHT", TexMan.Type_Any);
			for (int c = 0; c < 64; c++) fSig[c] = 0;
			fCell = -1;
			if (fCv) { fCv.SetTransform(uXf); Fill(fCv, 0, 0, 256, 256, 0xFF000000); fCv.ClearTransform(); }
			if (fCz) { fCz.SetTransform(uXf); Fill(fCz, 0, 0, 256, 256, 0xFF000000); fCz.ClearTransform(); }
			if (fCs) { fCs.SetTransform(uXf); Fill(fCs, 0, 0, 256, 256, 0xFF000000); fCs.ClearTransform(); }
			if (fCh) { fCh.SetTransform(uXf); Fill(fCh, 0, 0, 256, 256, 0xFF000000); fCh.ClearTransform(); }
			if (fCr) { fCr.SetTransform(uXf); Fill(fCr, 0, 0, 256, 256, 0xFF000000); fCr.ClearTransform(); }
		}
		if (!fCv || !fCz || !fCs || !fCh || !fCr || !fCg[0] || !fCg[1] || !fCg[2]) return;
		HeaderPaint();

		// ---- the moving lights: the 4 nearest the eye, every tic ----
		fCh.SetTransform(uXf);
		int want = clamp(rstl_dyn, 0, DYN_MAX);
		Array<double> px, py, pz, pr, pd; Array<int> pc;
		for (int k = 0; k < mAct.Size() && want > 0; k++)
		{
			Actor a = mAct[k];
			if (!a || k >= mLit.Size() || !mLit[k]) continue;
			if (!mBoom[k] && !DynGlows(a)) continue;
			double r = 190 + a.radius * 8, i = 1.0;
			if (mBoom[k] > 0) { r *= 2.4; i = max(0.0, 1.0 - mBoom[k] / 12.0) * 1.5; }
			Vector3 p = a.pos + (0, 0, a.height * 0.5);
			double d = (p - cam.pos).Length();
			if (d > 1500 || i <= 0) continue;
			int at = pd.Size();
			while (at > 0 && pd[at - 1] > d) at--;
			if (at >= want) continue;
			int col = DynColor(a);
			int cr = int(min(255.0, ((col >> 16) & 255) * i)), cg = int(min(255.0, ((col >> 8) & 255) * i)), cb = int(min(255.0, (col & 255) * i));
			pd.Insert(at, d); px.Insert(at, p.x); py.Insert(at, p.y); pz.Insert(at, p.z); pr.Insert(at, r); pc.Insert(at, (cr << 16) | (cg << 8) | cb);
			if (pd.Size() > want) { pd.Pop(); px.Pop(); py.Pop(); pz.Pop(); pr.Pop(); pc.Pop(); }
		}
		// what happened (events.zs): a blast, a shot. Each fades over its life; a blast starts white-hot.
		int rn = 0;
		double rgx[3], rgy[3], rgz[3], rgr[3]; int rgc[3], rgw[3];
		for (int j = gvX.Size() - 1; j >= 0 && want > 0; j--)
		{
			double age = level.maptime - gvT0[j], life = max(1, gvLife[j]);
			if (age > life) continue;
			Vector3 p = (gvX[j], gvY[j], gvZ[j]);
			double d = (p - cam.pos).Length();
			// (a ring is wanted while its SHELL is near, however far away it began: the level-up wave crosses the map)
			if (d > 1700 && !(gvKind[j] == GV_RING && d - gvR[j] * (age + 0.5) / life < 1700)) continue;
			double i = 1.0 - age / life;
			int col = gvCol[j];
			if (gvKind[j] == GV_RING)
			{
				if (rn >= 3) continue;          // the three newest
				double rad = max(8.0, gvR[j] * (age + 0.5) / life);
				// the level-up wave (a long-lived ring) is a wide band that stays strong for most of its run
				bool wave = gvLife[j] > 60;
				double ri = wave ? min(1.0, i * 2.2) : i * 0.9;
				rgw[rn] = wave ? 60 : 0;
				rgx[rn] = p.x; rgy[rn] = p.y; rgz[rn] = p.z; rgr[rn] = rad;
				rgc[rn] = (int(((col >> 16) & 255) * ri) << 16) | (int(((col >> 8) & 255) * ri) << 8) | int((col & 255) * ri);
				rn++;
				continue;
			}
			i *= i;
			if (gvLife[j] >= 10) { i *= 1.6; d *= 0.5; }      // a blast outranks a far missile
			int cr = int(min(255.0, ((col >> 16) & 255) * i)), cg = int(min(255.0, ((col >> 8) & 255) * i)), cb = int(min(255.0, (col & 255) * i));
			if (gvLife[j] >= 10 && age < 3) { cg = max(cg, 235); cb = max(cb, 215); }     // white-hot at first
			int at = pd.Size();
			while (at > 0 && pd[at - 1] > d) at--;
			if (at >= want) continue;
			pd.Insert(at, d); px.Insert(at, p.x); py.Insert(at, p.y); pz.Insert(at, p.z); pr.Insert(at, gvR[j]); pc.Insert(at, (cr << 16) | (cg << 8) | cb);
			if (pd.Size() > want) { pd.Pop(); px.Pop(); py.Pop(); pz.Pop(); pr.Pop(); pc.Pop(); }
		}
		// the rings: columns 4 to 6, the same four rows; a ring's reach is kept in 16s
		for (int k = 0; k < 3; k++)
		{
			if (k >= rn) { Fill(fCh, 4 + k, 250 + 2, 5 + k, 250 + 3, 0xFF000000); continue; }
			int xq = clamp(int(rgx[k]) + 32768, 0, 65535), yq = clamp(int(rgy[k]) + 32768, 0, 65535), zq = clamp(int(rgz[k]) + 16384, 0, 32767);
			Fill(fCh, 4 + k, 250 + 0, 5 + k, 250 + 1, 0xFF000000 | ((xq >> 8) << 16) | ((xq & 255) << 8) | rgw[k]);     // blue: the band's half width / 2 (0: an explosion's own)
			Fill(fCh, 4 + k, 250 + 1, 5 + k, 250 + 2, 0xFF000000 | ((yq >> 8) << 16) | ((yq & 255) << 8));
			Fill(fCh, 4 + k, 250 + 2, 5 + k, 250 + 3, 0xFF000000 | ((zq >> 8) << 16) | ((zq & 255) << 8) | clamp(int(rgr[k] / 16), 1, 255));
			Fill(fCh, 4 + k, 250 + 3, 5 + k, 250 + 4, 0xFF000000 | rgc[k]);
		}
		for (int k = 0; k < DYN_MAX; k++)
		{
			if (k >= pd.Size()) { Fill(fCh, k, 250 + 2, k + 1, 250 + 3, 0xFF000000); continue; }
			int xq = clamp(int(px[k]) + 32768, 0, 65535), yq = clamp(int(py[k]) + 32768, 0, 65535), zq = clamp(int(pz[k]) + 16384, 0, 32767);
			Fill(fCh, k, 250 + 0, k + 1, 250 + 1, 0xFF000000 | ((xq >> 8) << 16) | ((xq & 255) << 8));
			Fill(fCh, k, 250 + 1, k + 1, 250 + 2, 0xFF000000 | ((yq >> 8) << 16) | ((yq & 255) << 8));
			Fill(fCh, k, 250 + 2, k + 1, 250 + 3, 0xFF000000 | ((zq >> 8) << 16) | ((zq & 255) << 8) | clamp(int(pr[k] / 4), 1, 255));
			Fill(fCh, k, 250 + 3, k + 1, 250 + 4, 0xFF000000 | pc[k]);
		}
		// THE MARKER. Whether texelFetch's row 0 is the canvas's top row is the graphics driver's business, and it was
		// only ever looked at on the rig (GLES). So the shader is told: magenta at the top of column 15, green at the
		// bottom. It reads both; anything else there means "no field" and it adds no light at all.
		Fill(fCh, 15, 250 + 0, 16, 250 + 1, 0xFFFF00FF);
		Fill(fCh, 15, 250 + 3, 16, 250 + 4, 0xFF00FF00);
		fCh.ClearTransform();

		// ---- what each cell of the canvas should hold now: the good sheets within 1792 units of the eye ----
		for (int c = 0; c < 64; c++) fNow[c] = 1;
		int n = sKey.Size();
		for (int s = 0; s < n; s++)
		{
			if (sVer[s] <= 0 || (sKey[s] & WALLBIT) || !(sRunCount[s] || (s < sRun3Count.Size() && sRun3Count[s]))) continue;
			if (abs(sOx[s] + SHEET / 2 - cam.pos.x) > 1792 || abs(sOy[s] - SHEET / 2 - cam.pos.y) > 1792) continue;
			int cx = int(floor(sOx[s] / SHEET)) & 7, cy = (int(floor(sOy[s] / SHEET)) - 1) & 7;
			fNow[cy * 8 + cx] += (s + 1) * 7919 + sVer[s] * 104729;
		}
		// ... and the soft room light's pictures (rooms.zs), a cell each
		int nt = rmBuilt ? rmTKey.Size() : 0;
		for (int t = 0; t < nt; t++)
		{
			if (rmTVer[t] <= 0 || !rmTCount[t]) continue;        // (a cell being worked out again keeps its old picture up)
			if (abs((rmTCx[t] + 0.5) * SHEET - cam.pos.x) > 1792 || abs((rmTCy[t] + 0.5) * SHEET - cam.pos.y) > 1792) continue;
			fNow[(rmTCy[t] & 7) * 8 + (rmTCx[t] & 7)] += (t + 1) * 15485863 + rmTVer[t] * 32452843;
		}
		// ... the glow's cells (glow.zs), and THE PALETTE: the glow of every sector in a cell near the eye, as it is this tic
		int ngl = glKey.Size(), nsec = level.sectors.Size();
		if (fPal0.Size() != nsec) { fPal0.Resize(nsec); fPal1.Resize(nsec); fPalH.Resize(nsec); for (int s = 0; s < nsec; s++) { fPal0[s] = -1; fPal1[s] = -1; fPalH[s] = -1; } }
		fCh.SetTransform(uXf);
		for (int t = 0; t < ngl; t++)
		{
			if (glVer[t] <= 0) continue;
			if (abs((glCx[t] + 0.5) * SHEET - cam.pos.x) > 1792 || abs((glCy[t] + 0.5) * SHEET - cam.pos.y) > 1792) continue;
			fNow[(glCy[t] & 7) * 8 + (glCx[t] & 7)] += (t + 1) * 49979687 + glVer[t] * 86028121;
			for (int k = 0; k < glSecCount[t]; k++)
			{
				int si = glSecs[glSecFirst[t] + k];
				if (si >= 20992) continue;
				Sector sec = level.sectors[si];
				int c0 = int(sec.GetGlowColor(Sector.floor)) & 0xFFFFFF, c1 = int(sec.GetGlowColor(Sector.ceiling)) & 0xFFFFFF;
				int hh = (clamp(int(sec.GetGlowHeight(Sector.floor) / 2), 0, 255) << 16) | (clamp(int(sec.GetGlowHeight(Sector.ceiling) / 2), 0, 255) << 8) | (100 + (si < tSec.Size() ? tSec[si] : 0));      // blue: 100 + the monster tier (frames.zs)
				int px = si & 255, py = 4 + (si >> 8) * 3;       // rows 4 and on of the numbers
				if (c0 != fPal0[si]) { fPal0[si] = c0; Fill(fCh, px, py, px + 1, py + 1, 0xFF000000 | c0); }
				if (c1 != fPal1[si]) { fPal1[si] = c1; Fill(fCh, px, py + 1, px + 1, py + 2, 0xFF000000 | c1); }
				if (hh != fPalH[si]) { fPalH[si] = hh; Fill(fCh, px, py + 2, px + 1, py + 3, 0xFF000000 | hh); }
			}
		}
		fCh.ClearTransform();
		if (fCell >= 0 && fNow[fCell] != fSig[fCell]) fCell = -1;       // it changed while being painted: start it again
		fCv.SetTransform(uXf); fCz.SetTransform(uXf); fCs.SetTransform(uXf); fCr.SetTransform(uXf);
		for (int k = 0; k < 3; k++) fCg[k].SetTransform(uXf);
		while (budget > 0)
		{
			if (fCell < 0)
			{
				// the next cell that is not what it should be (an empty cell that should be empty was painted black at the start)
				for (int c = 0; c < 64; c++) if (fNow[c] != fSig[c] && !(fSig[c] == 0 && fNow[c] == 1)) { fCell = c; break; }
				if (fCell < 0) break;
				fSig[fCell] = fNow[fCell]; fRow = 0;
				fList.Clear(); fA1.Clear(); fA2.Clear(); fA3.Clear();
				for (int s = 0; s < n; s++)
				{
					if (sVer[s] <= 0 || (sKey[s] & WALLBIT) || !(sRunCount[s] || (s < sRun3Count.Size() && sRun3Count[s]))) continue;
					if (abs(sOx[s] + SHEET / 2 - cam.pos.x) > 1792 || abs(sOy[s] - SHEET / 2 - cam.pos.y) > 1792) continue;
					int cx = int(floor(sOx[s] / SHEET)) & 7, cy = (int(floor(sOy[s] / SHEET)) - 1) & 7;
					if (cy * 8 + cx == fCell) { fList.Push(s); fA1.Push(0); fA2.Push(0); fA3.Push(0); }
				}
				fTile = -1; fA4 = 0;
				for (int t = 0; t < nt; t++)
				{
					if (rmTVer[t] <= 0 || !rmTCount[t]) continue;        // (a cell being worked out again keeps its old picture up)
					if (abs((rmTCx[t] + 0.5) * SHEET - cam.pos.x) > 1792 || abs((rmTCy[t] + 0.5) * SHEET - cam.pos.y) > 1792) continue;
					if ((rmTCy[t] & 7) * 8 + (rmTCx[t] & 7) == fCell) fTile = t;
				}
				fGT = -1;
				for (int t = 0; t < ngl; t++)
				{
					if (glVer[t] <= 0) continue;
					if (abs((glCx[t] + 0.5) * SHEET - cam.pos.x) > 1792 || abs((glCy[t] + 0.5) * SHEET - cam.pos.y) > 1792) continue;
					if ((glCy[t] & 7) * 8 + (glCx[t] & 7) == fCell) fGT = t;
				}
				for (int k = 0; k < 3; k++) fA5[k] = 0;
				fCellN++;
			}
			if (fTile >= nt) fTile = -1;
			if (fGT >= ngl) fGT = -1;
			// one row of the cell: black, then every sheet's runs on that row, in both layers. A sheet's row jy is the
			// cell's row 31 - jy counted from the south (world y up).
			int x0 = (fCell & 7) * 32, y0 = (fCell >> 3) * 32;
			for (; fRow < G && budget > 0; fRow++)
			{
				int ay = y0 + 31 - fRow;
				Fill(fCv, x0, ay, x0 + 32, ay + 1, 0xFF000000);
				Fill(fCz, x0, ay, x0 + 32, ay + 1, 0xFF000000);
				Fill(fCs, x0, ay, x0 + 32, ay + 1, 0xFF000000);
				Fill(fCr, x0, ay, x0 + 32, ay + 1, 0xFF000000);
				budget -= 4;
				for (int k = 0; k < 3; k++)
				{
					Fill(fCg[k], x0, ay, x0 + 32, ay + 1, 0xFF000000);
					budget--;
					if (fGT < 0) continue;
					int f5 = glFirst[fGT * 3 + k], n5 = glCount[fGT * 3 + k];
					while (fA5[k] < n5 && (glPos[f5 + fA5[k]] >> 12) == fRow)
					{
						int q = glPos[f5 + fA5[k]];
						Fill(fCg[k], x0 + (q & 63), ay, x0 + ((q >> 6) & 63), ay + 1, glCol[f5 + fA5[k]]);
						fA5[k]++; budget--;
					}
				}
				if (fTile >= 0)
				{
					int f4 = rmTFirst[fTile], n4 = rmTCount[fTile];
					while (fA4 < n4 && (rmPos[f4 + fA4] >> 12) == fRow)
					{
						int q = rmPos[f4 + fA4];
						Fill(fCr, x0 + (q & 63), ay, x0 + ((q >> 6) & 63), ay + 1, rmCol[f4 + fA4]);
						fA4++; budget--;
					}
				}
				for (int j = 0; j < fList.Size(); j++)
				{
					int s = fList[j];
					int f1 = sRunFirst[s], n1 = sRunCount[s];
					while (fA1[j] < n1 && (runPos[f1 + fA1[j]] >> 12) == fRow)
					{
						int q = runPos[f1 + fA1[j]];
						Fill(fCv, x0 + (q & 63), ay, x0 + ((q >> 6) & 63), ay + 1, runCol[f1 + fA1[j]]);
						fA1[j]++; budget--;
					}
					int f2 = sRun2First[s], n2 = sRun2Count[s];
					while (fA2[j] < n2 && (run2Pos[f2 + fA2[j]] >> 12) == fRow)
					{
						int q = run2Pos[f2 + fA2[j]];
						Fill(fCz, x0 + (q & 63), ay, x0 + ((q >> 6) & 63), ay + 1, run2Col[f2 + fA2[j]]);
						fA2[j]++; budget--;
					}
					if (s < sRun3Count.Size())
					{
						int f3 = sRun3First[s], n3 = sRun3Count[s];
						while (fA3[j] < n3 && (run3Pos[f3 + fA3[j]] >> 12) == fRow)
						{
							int q = run3Pos[f3 + fA3[j]];
							Fill(fCs, x0 + (q & 63), ay, x0 + ((q >> 6) & 63), ay + 1, run3Col[f3 + fA3[j]]);
							fA3[j]++; budget--;
						}
					}
				}
			}
			if (fRow >= G) fCell = -1;
		}
		fCv.ClearTransform(); fCz.ClearTransform(); fCs.ClearTransform(); fCr.ClearTransform();
		for (int k = 0; k < 3; k++) fCg[k].ClearTransform();
		fFills = uFills;
	}
}
