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
		int l = Wads.CheckNumForFullName("shaders/rsqne/world.fp");      // (the merged pack: walls, floors and screens in one program, tools/field/merge_programs.py)
		if (l < 0) l = Wads.CheckNumForFullName("shaders/rsqne/wall.fp");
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
	transient int gfIdle, gfIdleN; transient double gfIdleR;
	void GiveField()
	{
		int cells = PlayerCells(64);
		if (gfIdle == cells && gfIdleN == giveN + 1 && gfIdleR == rstl_range + (rstl_pools ? 100000 : 0)) return;
		for (int k = 0; k < SMAX; k++) if (tSheet[k]) Release(k);
		if (jOn || !rstl_pools) return;
		double range = rstl_range + 392; range *= range;      // (300, and as far as one square's walk reaches)
		int best = -1; double bd = range;
		for (int s = 0; s < sKey.Size(); s++)
		{
			if (sState[s] || (sKey[s] & WALLBIT)) continue;
			double d = SheetNear2(s);
			if (d < bd) { bd = d; best = s; }
		}
		if (best >= 0) StartJob(best);
		else { gfIdle = cells; gfIdleN = giveN + 1; gfIdleR = rstl_range + (rstl_pools ? 100000 : 0); }
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		Actor t = e.Thing;
		if (!t) return;
		if (!earsAsked) EarsAsk();
		for (int k = 0; k < ears.Size(); k++) if (ears[k]) ears[k].Spawned(t);
		if (t.bIsMonster && mMonSeeded) { if (mMon.Size() < 8192) mMon.Push(t); else mMonSeeded = false; }      // frames.zs: the monster list (B2; past 8192 it is walked afresh)
		if (rstl_nopaint == 3) return;      // TEST
		DirectorSpawn(t);      // director.zs: a boss is remembered
		Name tn = t.GetClassName();
		if (tn == 'RSQGN_Boom') { Boom(t.pos, 1.3, true); return; }
		// LIGHTNING IS LIGHT (owner 2026-12-18 20:25, the weather plan's 1): RSQ Environment's bolt (RSEnv_Bolt, where a
		// strike hits) is a light of the field's own for a quarter of a second, 1000 units of reach, from 160 up the
		// bolt: it comes through the windows and doorways that face the strike and the map throws shadows in it
		// (RF_Moving, RF_Shadow). The sky's shader is told which way the strike was (RSTLHDR x9; Environment sky.fp).
		if (tn == 'RSEnv_Bolt' && rstl_strikelight && FieldMode())
		{
			AddGlow(GV_FLASH, t.pos + (0, 0, 160), 1000, 0xC8D8FF, 9);
			skStrikeAt = level.maptime; skStrikeXY = t.pos.xy; skStrikeZ = t.pos.z;
			return;
		}
		if (!t.bMissile || mAct.Size() >= DYN_TRACK || t.IsZeroDamage()) return;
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
	ui transient Canvas fCv, fCz, fCh, fCr, fCg[4];      // (the sky's light is the numbers' right half since 2026-12-19: fCh at x + 256)
	ui transient double fEmer;      // the emergency red, eased
	ui transient int fGT, fA5[8];                   // the glow cell being painted, and its next run in each layer
	ui transient Array<int> fPal0, fPal1, fPalH;    // the palette as painted: each sector's floor colour, ceiling colour, heights
	ui transient Array<int> fPalAt;                     // the painting each room's glow was last read in
	ui transient int fPalRun;
	double skStrikeZ;
	int skStrikeAt; Vector2 skStrikeXY;      // the last lightning strike: when and where (for the sky)
	// the corner table (glow.zs OpenTable): what stands in each of its places (0 free), and for
	// each cell of the picture its places, the glow cell (+ 1) and version its corners are from, and the one painted but not yet entered
	// (rows 58 to 185: the ledges' heights, 16384 places; rows 186 to 249: the corners, 8192. The numbers' marker says in its
	// green which of them the map has room for beside the palette: 4 the ledges, 8 the corners.)
	const OP_ROW = 58; const OP_LN = 16384; const OP_CN = 8192; const OP_N = 24576;
	ui transient int opN;
	ui transient Array<int> opKey, opNext;                   // opNext: the next place (+ 1) of the same cell, 0 the last
	ui transient int opT[64], opV[64], opPT[64], opPV[64], opHead[64], opNow, opNowV;
	// PAINTED WHEN THEY CHANGE (rebuild lane 2026-12-22): the numbers of rows 250 to 253, columns 0 to 63 (the moving lights, the rings,
	// the markers, the power, the shafts, the smoke, the things that cast shadows) were painted every tic, each one a draw into the
	// picture, though in a quiet room not one of them changes. fNum keeps what stands there.
	ui transient int fNum[256];
	ui void Num(int x, int row, int col)
	{
		int i = row * 64 + x;
		if (fNum[i] == col) return;
		fNum[i] = col;
		Fill(fCh, x, 250 + row, x + 1, 251 + row, col);
	}
	ui void OpenReset()
	{
		for (int i = 0; i < 256; i++) fNum[i] = 0;      // (a number is never 0: its alpha is full)
		opKey.Resize(OP_N); opNext.Resize(OP_N);
		for (int i = 0; i < OP_N; i++) { opKey[i] = 0; opNext[i] = 0; }
		for (int c = 0; c < 64; c++) { opT[c] = 0; opV[c] = 0; opPT[c] = 0; opPV[c] = 0; opHead[c] = 0; }
	}
	// the canvas's transform is set by the caller. A cell's corners leave BEFORE its picture changes ...
	ui void OpenLeave(int c)
	{
		opPT[c] = 0;
		opT[c] = 0;
		for (int n = opHead[c]; n; n = opNext[n - 1])
		{
			int i = n - 1;
			opKey[i] = 0;
			int x = (i & 127) * 2, y = OP_ROW + (i >> 7);
			Fill(fCh, x, y, x + 2, y + 1, 0xFF000000);
		}
		opHead[c] = 0;
	}
	// ... and enter only once the whole of it is up, a painting later.
	// which of the two tables the palette leaves room for (4 the ledges: up to 4,608 sectors; 8 the corners: 15,360)
	ui int OpenRoom() { int n = level.sectors.Size(); return (n <= 4608 ? 4 : 0) | (n <= 15360 ? 8 : 0); }
	ui void OpenEnter()
	{
		int has = OpenRoom();
		for (int c = 0; c < 64; c++)
		{
			if (!opPT[c]) continue;
			int t = opPT[c] - 1; opPT[c] = 0;
			if (t >= glVer.Size() || t >= glOpCount.Size() || glVer[t] != opPV[c]) continue;      // worked out anew since: its picture comes again
			opT[c] = t + 1; opV[c] = glVer[t];
			for (int j = 0; j < glOpCount[t]; j++)
			{
				int k = glOpKey[glOpFirst[t] + j], v = glOpVal[glOpFirst[t] + j];
				int h, first = 0, size = OP_LN;
				if (k & OP_LED)
				{
					if (!(has & 4)) continue;
					k &= 0xFFFFFF;
					h = (k & 255) * 37 + ((k >> 8) & 255) * 1031 + (k >> 16) * 7919;
				}
				else
				{
					if (!(has & 8)) continue;
					first = OP_LN; size = OP_CN;
					h = (k >> 12) * 613 + (k & 4095) * 1753;
				}
				int at = -1; bool have = false;
				for (int p = 0; p < 4 && !have; p++) { int i = first + ((h + p) & (size - 1)); if (opKey[i] == k) have = true; else if (at < 0 && !opKey[i]) at = i; }
				if (have || at < 0) { opN += have ? 0 : 1; continue; }
				opKey[at] = k; opNext[at] = opHead[c]; opHead[c] = at + 1;
				int x = (at & 127) * 2, y = OP_ROW + (at >> 7);
				Fill(fCh, x + 1, y, x + 2, y + 1, 0xFF000000 | v);
				Fill(fCh, x, y, x + 1, y + 1, 0xFF000000 | k);
			}
		}
	}
	ui transient int fTile, fA4, fSwLast, fSw2Last, fSw3Last, fSw4Last, fSw5Last, fSw6Last, fSk9Last, fSk10Last, fSk11Last, fSk12Last, fSk13Last, fSk14Last, fSk15Last, fSk16Last, fSk17Last, fSk18Last, fEyeLast, fTmN, fGrpLast[256], fGrpN;
	ui transient Array<int> fA3;
	ui transient double fDoorD[256];
	ui transient int fGrpLL[256]; ui transient double fGrpK;      // each bright room's light level as last painted, and Room Tint then
	ui transient int fDoorLast[256], fSkyLast, fSunLast, fFlashLast;
	ui transient Service fEnv;
	ui transient bool fEnvAsked;
	// (a cell is three pictures that change apart: + 0 the lamps' and the sky's light, + 64 the soft room light, + 128 the glow)
	ui transient int fSig[192], fNow[192];
	ui transient int fCell, fRow;                   // the cell's picture being painted (-1 none) and its next row
	ui transient Array<int> fList, fA1, fA2;        // its sheets, and each one's next run in both layers
	ui transient int fFills, fCellN;
	ui transient int fNear;                         // 1 asked, 2 RSQ Ballistics writes "a mark is near" round its marks (RF_Marks)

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
		if (fCv) { fCv.SetTransform(uXf); Fill(fCv, 0, 0, 512, 256, 0xFF000000); fCv.ClearTransform(); }      // (two pictures wide: the light, and since 2026-12-19 its heights in the right half)
		if (fCz) { fCz.SetTransform(uXf); Fill(fCz, 0, 0, 256, 256, 0xFF000000); fCz.ClearTransform(); }
		if (fCh) { fCh.SetTransform(uXf); Fill(fCh, 0, 0, 512, 256, 0xFF000000); fCh.ClearTransform(); }      // (two wide: the numbers, and the sky's light)
		if (fCr) { fCr.SetTransform(uXf); Fill(fCr, 0, 0, 256, 256, 0xFF000000); fCr.ClearTransform(); }
		for (int k = 0; k < 4; k++) if (fCg[k]) { fCg[k].SetTransform(uXf); Fill(fCg[k], 0, 0, 512, 256, 0xFF000000); fCg[k].ClearTransform(); }      // (two pictures wide each: glow.zs, the edges)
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
	// WHAT THE SKY DOES, asked of RSQ Environment by name. Every question costs it a walk through its list of names, and there were
	// twenty a tic (most of what this function cost). Now: a flash and a tear every tic, in one question; everything else moves over
	// seconds and is asked four questions a tic, so each is at most three tics old. (An older Environment has no "now".)
	enum EEnvAsk { EA_SPILL, EA_SUN, EA_SKYCOL, EA_SUNCOL, EA_YAW, EA_PITCH, EA_WET, EA_DAY, EA_HAZE, EA_HAZECOL, EA_FALL, EA_FALLAMT, EA_SNOW, EA_N };
	ui transient int eV[EA_N], eAt, eNew;
	ui void EnvAsk()
	{
		static const String Q[] = { "spill.strength", "sun.strength", "sky.color", "sun.color", "sun.yaw", "sun.pitch", "wet", "day.time", "haze", "haze.color", "fall", "fall.amount", "snow" };
		int m = 4;
		if (!eNew) { eNew = fEnv.GetIntUI("version") >= 5 ? 2 : 1; m = EA_N; }      // the first time: all of them
		for (int k = 0; k < m; k++) { eV[eAt] = fEnv.GetIntUI(Q[eAt]); if (++eAt >= EA_N) eAt = 0; }
	}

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
		int now = 0;
		if (fEnv)
		{
			EnvAsk();
			now = eNew == 2 ? max(0, fEnv.GetIntUI("now")) : (fEnv.GetIntUI("outside") == 1 ? 1 : 0) | (clamp(fEnv.GetIntUI("flash"), 0, 127) << 1) | (clamp(fEnv.GetIntUI("tear"), 0, 0xFFFF) << 8);
		}
		if (rstl_windows && (now & 1))
		{
			double k = clamp(rstl_winbright, 0.0, 2.0);
			double sp = clamp(eV[EA_SPILL] / 1000.0, 0.0, 1.0) * 1.6 * k / 4.0;
			double su = clamp(eV[EA_SUN] / 1000.0, 0.0, 1.0) * 0.5 * k / 2.0;
			int sc = eV[EA_SKYCOL], uc = eV[EA_SUNCOL];
			sky = (int(((sc >> 16) & 255) * sp) << 16) | (int(((sc >> 8) & 255) * sp) << 8) | int((sc & 255) * sp);
			sun = (int(((uc >> 16) & 255) * su) << 16) | (int(((uc >> 8) & 255) * su) << 8) | int((uc & 255) * su);
			flash = clamp((now >> 1) & 127, 0, 8) * 31;
			// THE DEIMOS TEAR AS A REAL LIGHT (the weather plan's 5): while the sky is torn the light it sends through
			// every window and doorway is Hell's red, strong, and it beats (the tear has a heartbeat). The sky's light is
			// one number for the whole map, so this costs one fill a tic for the half second it lasts.
			int tear = now >> 8;
			if (tear > 0)
			{
				double tb = (0.8 + 0.2 * sin(level.maptime * 40.0)) * clamp(k, 0.5, 1.0);      // (about five times a clear day's spill: it floods the room)
				// (a DEEP red, and not at full strength: the shader's light curve bleaches a strong color toward white)
				sky = (int(clamp(170 * tb, 0, 255)) << 16) | (int(clamp(9 * tb, 0, 255)) << 8) | int(clamp(5 * tb, 0, 255));
				flash = max(flash, 62);
			}
		}
		fCh.SetTransform(uXf);
		if (sky != fSkyLast) { fSkyLast = sky; Fill(fCh, 0, 0, 1, 1, 0xFF000000 | sky); }
		if (sun != fSunLast) { fSunLast = sun; Fill(fCh, 1, 0, 2, 1, 0xFF000000 | sun); }
		if (flash != fFlashLast) { fFlashLast = flash; Fill(fCh, 2, 0, 3, 1, 0xFF000000 | (flash << 16)); }
		int nd = min(dSec.Size(), 255);
		for (int d = 0; d < nd; d++)
		{
			Sector ds = level.sectors[dSec[d]];
			double dz = ds.ceilingplane.D * 3.0 + ds.floorplane.D;      // (a door that did not move stands as it stood)
			if (dz == fDoorD[d + 1] && fDoorLast[d + 1] >= 0) continue;
			fDoorD[d + 1] = dz;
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
		int sw6 = (int(clamp(rstl_sky, 0.0, 1.0) * 255) << 16) | (int(clamp(rstl_skystars, 0.0, 1.0) * 255) << 8) | int(clamp(rstl_gdflat, 0.0, 1.0) * 255);      // blue: Neon Floor Edges
		if (sw6 != fSw6Last) { fSw6Last = sw6; Fill(fCh, 8, 0, 9, 1, 0xFF000000 | sw6); }
		// x19: red = Shadows From Your Own Lights off (field.glsl RF_Shadow: a light at the eye skips the walk)
		int eye = rstl_eyeshadow ? 0 : 255;
		if (eye != fEyeLast) { fEyeLast = eye; Fill(fCh, 19, 0, 20, 1, 0xFF000000 | (eye << 16)); }
		// x9: THE STRIKE for the sky: red = which way it was from the eye (the map's angle x 255 / 360), green = how fresh
		// x10: THE SUN: red = its angle x 255 / 360, green = its height x 255 / 90, blue = its strength
		// x11: red = WET GROUND (the weather's "wet" x the slider), green = the time of day x 60 (0 dawn .. 3 night) + 20
		int age = level.maptime - skStrikeAt;
		int sk9 = 0;
		if (rstl_skytest > 0) sk9 = (0 << 16) | (255 << 8) | 255;
		else if (skStrikeAt > 0 && age >= 0 && age < 10)
		{
			let cm9 = players[consoleplayer].camera;
			double az = cm9 ? atan2(skStrikeXY.y - cm9.pos.y, skStrikeXY.x - cm9.pos.x) : 0.0;
			if (az < 0) az += 360;
			sk9 = (clamp(int(az * 255 / 360), 0, 255) << 16) | (clamp(255 - age * 26, 0, 255) << 8) | 255;
		}
		int sk10 = 0, sk11 = 0, sk12 = 0, sk13 = 0;
		if (fEnv)
		{
			double sy = eV[EA_YAW] / 10.0, sp2 = eV[EA_PITCH] / 10.0;
			sy -= floor(sy / 360.0) * 360.0;
			sk10 = (clamp(int(sy * 255 / 360), 0, 255) << 16) | (clamp(int(sp2 * 255 / 90), 0, 255) << 8) | clamp(eV[EA_SUN] * 255 / 1000, 0, 255);
			sk11 = (clamp(int(eV[EA_WET] * clamp(rstl_wet, 0.0, 1.0) * 255 / 1000), 0, 255) << 16) | (clamp(eV[EA_DAY] * 60 + 20, 0, 255) << 8)
				| clamp(int(max(0, eV[EA_HAZE]) * 4 * clamp(rstl_haze, 0.0, 1.0) * 255 / 1000), 0, 255);      // blue: THE AIR's haze (x12: its color)
			sk12 = max(0, eV[EA_HAZECOL]) & 0xFFFFFF;
			// x13: WHAT FALLS under the open sky (RSQ Environment's "fall": 1 rain 2 snow 3 ash 4 blood rain 5 dust) x 40 in
			// red, how much of it in green: each liquid answers each in its own way (field.glsl RF_Wet)
			// blue: how much snow has SETTLED on the open ground (Environment's "snow": it builds and melts slowly)
			sk13 = (clamp(eV[EA_FALL], 0, 6) * 40 << 16) | (clamp(int(max(0, eV[EA_FALLAMT]) * clamp(rstl_wet, 0.0, 1.0) * 255 / 1000), 0, 255) << 8)
				| clamp(int(max(0, eV[EA_SNOW]) * clamp(rstl_wet, 0.0, 1.0) * 255 / 1000), 0, 255);
		}
		if (sk9 != fSk9Last) { fSk9Last = sk9; Fill(fCh, 9, 0, 10, 1, 0xFF000000 | sk9); }
		if (sk10 != fSk10Last) { fSk10Last = sk10; Fill(fCh, 10, 0, 11, 1, 0xFF000000 | sk10); }
		if (sk11 != fSk11Last) { fSk11Last = sk11; Fill(fCh, 11, 0, 12, 1, 0xFF000000 | sk11); }
		if (sk12 != fSk12Last) { fSk12Last = sk12; Fill(fCh, 12, 0, 13, 1, 0xFF000000 | sk12); }
		if (sk13 != fSk13Last) { fSk13Last = sk13; Fill(fCh, 13, 0, 14, 1, 0xFF000000 | sk13); }
		// x14 to x16: A STYLE'S OWN SKY (Environment's sky.fp): which (x 60) and how much, and its two colors
		int sk14 = (clamp(rstl_skymode, 0, 2) * 60 << 16) | (int(clamp(rstl_skyamt, 0.0, 1.0) * 255) << 8);
		int sk15 = HueRGB(rstl_skyhue1), sk16 = HueRGB(rstl_skyhue2);
		// x17 red: BULLET MARKS are painted (RSQ Ballistics is loaded, or the test is on) and wanted; full: with "a mark is near" round them
		// x17 green: PIXEL RELIEF's amount / 2
		if (!fNear) { fNear = 1; let bit = ServiceIterator.Find("RSQBL_Service"); Service bs; while (bs = bit.Next()) if (bs.GetClassName() == 'RSQBL_Service' && bs.GetIntUI("marks.near") == 1) fNear = 2; }
		int sk17 = ((rstl_marks && (HasBallistics() || rstl_markstest > 0)) ? (fNear == 2 && rstl_markstest <= 0 ? 0xFF0000 : 0x800000) : 0) | (clamp(int(rstl_relief * 127.5), 0, 255) << 8)
			| (rstl_shafts ? clamp(int(rstl_dust * 255), 0, 255) : 0);      // blue: DUST IN SUNBEAMS' amount
		if (sk17 != fSk17Last) { fSk17Last = sk17; Fill(fCh, 17, 0, 18, 1, 0xFF000000 | sk17); }
		// x18 red: NEON LINE GLOW's amount / 2 (the light every neon line gives the surface beside it)
		// x18 green: BLEND ROOM COLORS' amount (a wall's glow color runs into the next room's along the wall)
		// x18 blue: MUSIC PULSE (music.zs): how bright the neon stands now, x 200 (1 to 200: 0.005 to 1); 0: no pulse
		int mus = 0;
		if (rstl_musicamt > 0)
		{
			let mh = RSTL_Music.Get();
			double beat = mh ? mh.Now() : -1;
			if (beat >= 0) mus = clamp(int((1.0 - clamp(rstl_musicamt, 0.0, 1.0) * 0.6 * (1.0 - beat)) * 200.0 + 0.5), 1, 200);
		}
		int sk18 = (clamp(int(rstl_lineglow * 127.5), 0, 255) << 16) | (clamp(int(rstl_blend * 255), 0, 255) << 8) | mus;
		if (sk18 != fSk18Last) { fSk18Last = sk18; Fill(fCh, 18, 0, 19, 1, 0xFF000000 | sk18); }
		// TEST (rstl_markstest 1): this mod paints a few marks itself where player 1 looks, in RSQ Ballistics' own code
		if (rstl_markstest > 0 && tmX.Size() != fTmN && fCr)
		{
			fCr.SetTransform(uXf);
			for (int k = fTmN; k < tmX.Size(); k++)
			{
				int cx = int(floor(tmX[k] / 8)), cy = int(floor(tmY[k] / 8)), cz = int(floor(tmZ[k] / 8));
				int ox = clamp(int(tmX[k] - cx * 8), 0, 7), oy = clamp(int(tmY[k] - cy * 8), 0, 7), oz = clamp(int(tmZ[k] - cz * 8), 0, 7);
				int u = (cx & 31) + 32 * (cz & 7), v = (cy & 31) + 32 * ((cz >> 3) & 7);
				int col = (((ox << 5) | (oy << 2) | (1 + k % 3)) << 16) | (((oz << 5) | ((k % 4) << 3) | ((cz >> 6) & 7)) << 8) | ((((cx >> 5) & 15) << 4) | ((cy >> 5) & 15));
				Fill(fCr, 256 + u, v, 257 + u, v + 1, 0xFF000000 | col);
			}
			fCr.ClearTransform();
			fTmN = tmX.Size();
		}
		if (sk14 != fSk14Last || sk15 != fSk15Last || sk16 != fSk16Last)
		{
			fSk14Last = sk14; fSk15Last = sk15; fSk16Last = sk16;
			Fill(fCh, 14, 0, 15, 1, 0xFF000000 | sk14); Fill(fCh, 15, 0, 16, 1, 0xFF000000 | sk15); Fill(fCh, 16, 0, 17, 1, 0xFF000000 | sk16);
		}
		if (sw3 != fSw3Last || sw4 != fSw4Last) { fSw3Last = sw3; fSw4Last = sw4; Fill(fCh, 5, 0, 6, 1, 0xFF000000 | sw3); Fill(fCh, 6, 0, 7, 1, 0xFF000000 | sw4); }
		// the bright rooms: found again (another set of numbers)? then every one is painted again
		if (fGrpN != rmBuildN) { fGrpN = rmBuildN; for (int c = 0; c < 256; c++) fGrpLast[c] = -1; }
		int ng = rmBuilt ? min(rmGL.Size(), 255) : 0;
		double tk = clamp(rstl_roomtint, 0.0, 1.0);
		if (tk != fGrpK) { fGrpK = tk; for (int c = 0; c < 256; c++) fGrpLL[c] = -1; }
		for (int g = 0; g < ng; g++)
		{
			int ll = level.sectors[rmGSec[g]].lightlevel;
			if (rmGL[g] && ll == fGrpLL[g + 1] && fGrpLast[g + 1] != -1) continue;      // (a pool's color is Glow In The Dark's: asked every tic)
			fGrpLL[g + 1] = ll;
			double f = clamp(ll / double(max(1, rmGL[g])), 0.0, 2.0) * 127.5;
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

	// a list's runs from its number `at` on that begin above row `end`; the number of the next. x, y: the cell's left and its foot
	ui int FillRuns(Canvas c, Array<int> pos, Array<int> cols, int first, int at, int n, int x, int y, int end)
	{
		for (; at < n; at++)
		{
			int q = pos[first + at], r = (q >> 12) & 31;
			if (r >= end) break;
			Fill(c, x + (q & 63), y - r - (q >> 17) - 1, x + ((q >> 6) & 63), y - r, cols[first + at]);
		}
		return at;
	}

	// Every picture whose middle is within 1792 units of the eye is wanted (past 1536 nothing is read; a cell is 512 wide). The list
	// is made for the place the eye stood and is good until the eye is NEAR_STEP from there, so it reaches that much farther.
	const NEAR_STEP = 64.0;
	const NEAR_R = 1856.0;
	ui transient bool fNearOk, fHadDyn, fHadSh, fHadTb, fHadSm;
	ui transient int fNearF, fNearR, fNearG, fNearN, fRoll, fLogAt;
	ui transient double fNearX, fNearY;
	ui transient Array<int> fPalList;               // the rooms of the glow cells near the eye
	ui void NearList(Vector2 at, int n, int nt, int ngl, int nsec)
	{
		fNearOk = true; fNearF = fldSerial; fNearR = rmSerial; fNearG = glSerial; fNearN = n + nt * 4099 + ngl * 65537;
		fNearX = at.x; fNearY = at.y;
		for (int c = 0; c < 192; c++) fNow[c] = 1;
		for (int s = 0; s < n; s++)
		{
			if (sVer[s] <= 0 || (sKey[s] & WALLBIT) || !(sRunCount[s] || (s < sRun3Count.Size() && sRun3Count[s]))) continue;
			if (abs(sOx[s] + SHEET / 2 - at.x) > NEAR_R || abs(sOy[s] - SHEET / 2 - at.y) > NEAR_R) continue;
			int cx = int(floor(sOx[s] / SHEET)) & 7, cy = (int(floor(sOy[s] / SHEET)) - 1) & 7;
			fNow[cy * 8 + cx] += (s + 1) * 7919 + sVer[s] * 104729;
		}
		// ... the soft room light's pictures (rooms.zs), a cell each
		for (int t = 0; t < nt; t++)
		{
			if (rmTVer[t] <= 0 || !rmTCount[t]) continue;        // (a cell being worked out again keeps its old picture up)
			if (abs((rmTCx[t] + 0.5) * SHEET - at.x) > NEAR_R || abs((rmTCy[t] + 0.5) * SHEET - at.y) > NEAR_R) continue;
			fNow[64 + (rmTCy[t] & 7) * 8 + (rmTCx[t] & 7)] += (t + 1) * 15485863 + rmTVer[t] * 32452843;
		}
		// ... the glow's cells (glow.zs) and their rooms; a room that was not in the list is read now
		if (fPal0.Size() != nsec) { fPal0.Resize(nsec); fPal1.Resize(nsec); fPalH.Resize(nsec); for (int s = 0; s < nsec; s++) { fPal0[s] = -1; fPal1[s] = -1; fPalH[s] = -1; } }
		if (fPalAt.Size() != nsec) { fPalAt.Resize(nsec); for (int s = 0; s < nsec; s++) fPalAt[s] = 0; fPalRun = 1; }
		fPalRun++;
		fPalList.Clear();
		fCh.SetTransform(uXf);
		for (int t = 0; t < ngl; t++)
		{
			if (glVer[t] <= 0) continue;
			if (abs((glCx[t] + 0.5) * SHEET - at.x) > NEAR_R || abs((glCy[t] + 0.5) * SHEET - at.y) > NEAR_R) continue;
			fNow[128 + (glCy[t] & 7) * 8 + (glCx[t] & 7)] += (t + 1) * 49979687 + glVer[t] * 86028121;
			for (int k = 0; k < glSecCount[t]; k++)
			{
				int si = glSecs[glSecFirst[t] + k];
				if (si >= 20992 || fPalAt[si] == fPalRun) continue;
				bool had = fPalAt[si] == fPalRun - 1 && fPal0[si] >= 0;
				fPalAt[si] = fPalRun;
				fPalList.Push(si);
				if (!had) PalRead(si);
			}
		}
		fCh.ClearTransform();
	}

	// one room's row of the palette (rows 4 and on of the numbers), painted where it differs. The caller sets the transform.
	ui void PalRead(int si)
	{
		Sector sec = level.sectors[si];
		int c0 = int(sec.GetGlowColor(Sector.floor)) & 0xFFFFFF, c1 = int(sec.GetGlowColor(Sector.ceiling)) & 0xFFFFFF;
		int hh = (clamp(int(sec.GetGlowHeight(Sector.floor) / 2), 0, 255) << 16) | (clamp(int(sec.GetGlowHeight(Sector.ceiling) / 2), 0, 255) << 8) | (100 + (si < tSec.Size() ? tSec[si] : 0) + (si < useSec.Size() && useSec[si] ? 20 : 0) + (sec.GetTexture(Sector.ceiling) == skyflatnum ? 50 : 0));      // blue: 100 + the monster tier (frames.zs), + 50 under open sky (RF_Wet)
		int px = si & 255, py = 4 + (si >> 8) * 3;
		if (c0 != fPal0[si]) { fPal0[si] = c0; Fill(fCh, px, py, px + 1, py + 1, 0xFF000000 | c0); }
		if (c1 != fPal1[si]) { fPal1[si] = c1; Fill(fCh, px, py + 1, px + 1, py + 2, 0xFF000000 | c1); }
		if (hh != fPalH[si]) { fPalH[si] = hh; Fill(fCh, px, py + 2, px + 1, py + 3, 0xFF000000 | hh); }
	}

	// THE LOG: every room whose row of the palette may have changed, in the order it happened. Glow In The Dark's WriteSector (the
	// one place that writes a room's glow) and the monster tiers (frames.zs) write in it; the painter reads on from where it was.
	const LOG_N = 4096;
	transient int glowLog[LOG_N], glowLogN;
	void LogGlow(int si) { glowLog[glowLogN & (LOG_N - 1)] = si; glowLogN++; }

	// the moving lights and the rings: RSTLHDR rows 250 to 253, columns 0 to 6
	ui void MovingPaint(Actor cam)
	{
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
			if (d > 1700 && !(gvKind[j] >= GV_RING && d - gvR[j] * (age + 0.5) / life < 1700)) continue;
			double i = 1.0 - age / life;
			int col = gvCol[j];
			if (gvKind[j] >= GV_RING)
			{
				if (rn >= 3) continue;          // the three newest
				double rad = max(8.0, gvR[j] * (age + 0.5) / life);
				// the level-up wave (a long-lived ring) is a wide band that stays strong for most of its run
				bool echo = gvKind[j] == GV_ECHO;
				bool wave = gvLife[j] > 60 || echo;
				double ri = wave ? min(1.0, i * 2.2) : i * 0.9;
				rgw[rn] = echo ? 110 : (wave ? 60 : 0);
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
			if (k >= rn) { Num(4 + k, 2, 0xFF000000); continue; }
			int xq = clamp(int(rgx[k]) + 32768, 0, 65535), yq = clamp(int(rgy[k]) + 32768, 0, 65535), zq = clamp(int(rgz[k]) + 16384, 0, 32767);
			Num(4 + k, 0, 0xFF000000 | ((xq >> 8) << 16) | ((xq & 255) << 8) | rgw[k]);     // blue: the band's half width / 2 (0: an explosion's own)
			Num(4 + k, 1, 0xFF000000 | ((yq >> 8) << 16) | ((yq & 255) << 8));
			Num(4 + k, 2, 0xFF000000 | ((zq >> 8) << 16) | ((zq & 255) << 8) | clamp(int(rgr[k] / 16), 1, 255));
			Num(4 + k, 3, 0xFF000000 | rgc[k]);
		}
		for (int k = 0; k < DYN_MAX; k++)
		{
			if (k >= pd.Size()) { Num(k, 2, 0xFF000000); continue; }
			int xq = clamp(int(px[k]) + 32768, 0, 65535), yq = clamp(int(py[k]) + 32768, 0, 65535), zq = clamp(int(pz[k]) + 16384, 0, 32767);
			Num(k, 0, 0xFF000000 | ((xq >> 8) << 16) | ((xq & 255) << 8));
			Num(k, 1, 0xFF000000 | ((yq >> 8) << 16) | ((yq & 255) << 8));
			Num(k, 2, 0xFF000000 | ((zq >> 8) << 16) | ((zq & 255) << 8) | clamp(int(pr[k] / 4), 1, 255));
			Num(k, 3, 0xFF000000 | pc[k]);
		}
	}

	ui void FieldPaint(int budget)
	{
		let cam = players[consoleplayer].camera;
		if (!cam) return;
		if (!fInit)
		{
			fInit = true;
			fCv = TexMan.GetCanvas("RSTLFLD"); fCz = TexMan.GetCanvas("RSTLFLZ"); 
			fCh = TexMan.GetCanvas("RSTLHDR"); fCr = TexMan.GetCanvas("RSTLRML");
			fCg[0] = TexMan.GetCanvas("RSTLGLF"); fCg[1] = TexMan.GetCanvas("RSTLGLC"); fCg[2] = TexMan.GetCanvas("RSTLGLS"); fCg[3] = TexMan.GetCanvas("RSTLGLX");
			fGT = -1; fPal0.Clear(); fPal1.Clear(); fPalH.Clear(); OpenReset();
			fHadDyn = true; fHadSh = true; fHadTb = true; fHadSm = true; fNearOk = false;
			for (int k = 0; k < 4; k++) if (fCg[k]) { fCg[k].SetTransform(uXf); Fill(fCg[k], 0, 0, 512, 256, 0xFF000000); fCg[k].ClearTransform(); }      // (two pictures wide each: glow.zs, the edges)
			fSwLast = -1; fSw2Last = -1; fSw3Last = -1; fSw4Last = -1; fSw5Last = -1; fSw6Last = -1; fSk9Last = -1; fSk10Last = -1; fSk11Last = -1; fSk12Last = -1; fSk13Last = -1; fSk14Last = -1; fSk15Last = -1; fSk16Last = -1; fSk17Last = -1; fSk18Last = -1; fEyeLast = -1; fTmN = 0; fGrpN = -1; fTile = -1;
			for (int c = 0; c < 256; c++) fDoorLast[c] = -1;
			fSkyLast = -1; fSunLast = -1; fFlashLast = -1;
			if (!uXf) { uXf = new("Shape2DTransform"); uXf.Scale((16, 16)); }
			if (!uWhite.IsValid()) uWhite = TexMan.CheckForTexture("RSTLWHT", TexMan.Type_Any);
			for (int c = 0; c < 192; c++) fSig[c] = 0;
			fCell = -1;
			if (fCv) { fCv.SetTransform(uXf); Fill(fCv, 0, 0, 512, 256, 0xFF000000); fCv.ClearTransform(); }      // (two pictures wide: the light, and since 2026-12-19 its heights in the right half)
			if (fCz) { fCz.SetTransform(uXf); Fill(fCz, 0, 0, 256, 256, 0xFF000000); fCz.ClearTransform(); }
			if (fCh) { fCh.SetTransform(uXf); Fill(fCh, 0, 0, 512, 256, 0xFF000000); fCh.ClearTransform(); }      // (two wide: the numbers, and the sky's light)
			if (fCr) { fCr.SetTransform(uXf); Fill(fCr, 0, 0, 256, 256, 0xFF000000); fCr.ClearTransform(); }
		}
		if (!fCv || !fCz || !fCh || !fCr || !fCg[0] || !fCg[1] || !fCg[2] || !fCg[3]) return;
		HeaderPaint();

		// ---- the moving lights: the 4 nearest the eye, every tic there is one (and once more, to take the last away) ----
		fCh.SetTransform(uXf);
		bool some = mAct.Size() || gvX.Size();
		if (some || fHadDyn) MovingPaint(cam);
		fHadDyn = some;
		// THE MARKER. Whether texelFetch's row 0 is the canvas's top row is the graphics driver's business, and it was
		// only ever looked at on the rig (GLES). So the shader is told: magenta at the top of column 15, green at the
		// bottom. It reads both; anything else there means "no field" and it adds no light at all.
		// THE LIGHTS AS A DIRECTOR (director.zs): column 40. Row 250: where the power went out, x, blue how far the dark
		// has run / 16; row 251: y; row 252: red how dark, green the emergency red (this player nearly dead), blue the surge.
		{
			let pm = players[consoleplayer].mo;
			double want = 0.0;      // NO EMERGENCY RED (owner 2026-12-19 04:54, asked whether the red lamps at 25 health should go too: "yep out."); the shader's side of it is left, unused
			fEmer += (want - fEmer) * 0.08;
			int xq = clamp(int(drX) + 32768, 0, 65535), yq = clamp(int(drY) + 32768, 0, 65535);
			Num(40, 0, 0xFF000000 | (xq << 8) | clamp(int(drFront / 16), 0, 255));
			Num(40, 1, 0xFF000000 | (yq << 8));
			Num(40, 2, 0xFF000000 | (clamp(int(drAmt * 255), 0, 255) << 16) | (clamp(int(fEmer * 255), 0, 255) << 8) | clamp(int(drSurge * 255), 0, 255));
		}
		// LIGHT SHAFTS (air.zs ShaftsTick): the four sunlit openings nearest the eye, two columns each from 48. First
		// column, rows 250 to 253: one end's x (blue: how much of the opening the sun reaches, 0 none and the list ends),
		// its y (blue: 255 if the room is on the left of the way from that end to the other), the other end's x, its y.
		// Second column: the sill's height, the lintel's, the room's floor.
		if (shOn || fHadSh)
		{
			fHadSh = shOn > 0;
			Array<int> ord; Array<double> od;
			for (int j = 0; j < shS.Size(); j++)
			{
				if (shS[j] <= 0) continue;
				double d = (((wAx[j] + wBx[j]) / 2, (wAy[j] + wBy[j]) / 2) - cam.pos.xy).Length();
				if (d > 1400) continue;
				int at = od.Size();
				while (at > 0 && od[at - 1] > d) at--;
				if (at >= 4) continue;
				od.Insert(at, d); ord.Insert(at, j);
				if (od.Size() > 4) { od.Pop(); ord.Pop(); }
			}
			for (int k = 0; k < 4; k++)
			{
				int x = 48 + k * 2;
				if (k >= ord.Size()) { Num(x, 0, 0xFF000000); continue; }
				int j = ord[k];
				int ax = clamp(int(wAx[j]) + 32768, 0, 65535), ay = clamp(int(wAy[j]) + 32768, 0, 65535), bx = clamp(int(wBx[j]) + 32768, 0, 65535), by = clamp(int(wBy[j]) + 32768, 0, 65535);
				bool left = -(wBy[j] - wAy[j]) * wNx[j] + (wBx[j] - wAx[j]) * wNy[j] > 0;
				Num(x, 0, 0xFF000000 | (ax << 8) | clamp(int(shS[j] * 255), 1, 255));
				// blue: + 128 the side, and in the seven bits below it how far from this end the beam can reach at all, / 16 (127: do not
				// ask): RT_Shaft passes over a beam its line stays farther from than that after two numbers of the seven (structure lane
				// 2026-12-21). The opening's width, the shadow's throw at this sun, and the 8 units more the shader gives it, seen along
				// a wall the sun barely meets (air.zs: 0.06 is the least), and 8 for the rounding of the numbers.
				double thr = (wAx[j] - wBx[j], wAy[j] - wBy[j]).Length() + max(shTop[j] - shFz[j] + 2, 0) / max(tan(max(shPitch - 1, 7.0)), 0.1) + 8 / 0.05 + 8;
				Num(x, 1, 0xFF000000 | (ay << 8) | (left ? 128 : 0) | clamp(int(thr / 16) + 1, 1, 127));
				Num(x, 2, 0xFF000000 | (bx << 8));
				Num(x, 3, 0xFF000000 | (by << 8));
				Num(x + 1, 0, 0xFF000000 | (clamp(int(shBot[j]) + 16384, 0, 65535) << 8));
				Num(x + 1, 1, 0xFF000000 | (clamp(int(shTop[j]) + 16384, 0, 65535) << 8));
				Num(x + 1, 2, 0xFF000000 | (clamp(int(shFz[j]) + 16384, 0, 65535) << 8));
			}
		}
		// THINGS CAST SHADOWS (air.zs): the 8 nearest the eye, columns 16 to 23. Row 250: x, blue its radius; 251: y;
		// 252: z of its feet, blue its height / 2 (0: none, and the list ends there).
		if (tbX.Size() || fHadTb)
		{
			fHadTb = tbX.Size() > 0;
			Array<int> ord; Array<double> od;
			for (int j = 0; j < tbX.Size(); j++)
			{
				double d = ((tbX[j], tbY[j]) - cam.pos.xy).Length();
				if (d > 1100) continue;
				int at = od.Size();
				while (at > 0 && od[at - 1] > d) at--;
				if (at >= 8) continue;
				od.Insert(at, d); ord.Insert(at, j);
				if (od.Size() > 8) { od.Pop(); ord.Pop(); }
			}
			for (int k = 0; k < 8; k++)
			{
				if (k >= ord.Size()) { Num(16 + k, 2, 0xFF000000); continue; }
				int j = ord[k];
				int xq = clamp(int(tbX[j]) + 32768, 0, 65535), yq = clamp(int(tbY[j]) + 32768, 0, 65535), zq = clamp(int(tbZ[j]) + 16384, 0, 65535);
				Num(16 + k, 0, 0xFF000000 | (xq << 8) | clamp(int(tbR[j]), 4, 255));
				Num(16 + k, 1, 0xFF000000 | (yq << 8));
				Num(16 + k, 2, 0xFF000000 | (zq << 8) | clamp(int(tbH[j] / 2), 1, 255));
			}
		}
		// THE SMOKE (air.zs): columns 32 to 37. Row 250: x, blue its radius / 2; 251: y; 252: z, blue how thick (0: none,
		// and the list ends there); 253: its color.
		if (smX.Size() || fHadSm)
		{
			fHadSm = smX.Size() > 0;
			double sk = clamp(rstl_smoke, 0.0, 1.0);
			int n = 0;
			for (int j = 0; j < smX.Size() && n < 6; j++)
			{
				int dn = int(smD[j] * sk * 255);
				if (dn < 1) continue;
				int xq = clamp(int(smX[j]) + 32768, 0, 65535), yq = clamp(int(smY[j]) + 32768, 0, 65535), zq = clamp(int(smZ[j]) + 16384, 0, 65535);
				Num(32 + n, 0, 0xFF000000 | (xq << 8) | clamp(int(smR[j] / 2), 1, 255));
				Num(32 + n, 1, 0xFF000000 | (yq << 8));
				Num(32 + n, 2, 0xFF000000 | (zq << 8) | min(dn, 255));
				Num(32 + n, 3, 0xFF000000 | smC[j]);
				n++;
			}
			for (; n < 6; n++) { Num(32 + n, 0, 0xFF000000); Num(32 + n, 2, 0xFF000000); }
		}
		Num(15, 0, 0xFFFF00FF | (OpenRoom() << 8));      // (the green: OpenRoom; the readers of the marker ask for under a tenth)
		// WHAT IS NOT THERE (rebuild lane 2026-12-22): in the second marker's red and blue (0 before; its readers ask for under a
		// tenth), so every pixel knows it from a number it reads anyway and does not ask each of them. A set bit says NONE; 0
		// says look, which is all an older painter ever said. Red: 1 moving lights, 2 rings, 4 flashlight and flares, 8 smoke.
		// Blue: 1 dust in sunbeams, 2 haze, 4 Wireframe World, 8 the power cut and the surge.
		int no = 0;
		if (!((fNum[128] | fNum[129] | fNum[130] | fNum[131]) & 255)) no |= 0x10000;
		if (!((fNum[132] | fNum[133] | fNum[134]) & 255)) no |= 0x20000;
		if (!(tqHead & 0xFFFF00)) no |= 0x40000;
		if (!(fNum[128 + 32] & 255)) no |= 0x80000;
		if (!(fNum[48] & 255) || !(fSk17Last & 255)) no |= 1;
		if (!(fSk11Last & 255)) no |= 2;
		if (!(fSw4Last & 0xFF00)) no |= 4;
		if (!(fNum[128 + 40] & 0xFFFFFF)) no |= 8;
		Num(15, 3, 0xFF00FF00 | no);
		fCh.ClearTransform();

		// ---- what each cell of the canvas should hold now, and THE PALETTE (rebuild 2026-12-22, blueprint step 5: the scripts say what
		//      changed, nobody looks for changes). Until then every lamp sheet, room cell and glow cell of the map was gone over
		//      every tic, and the glow of every room near the eye read again, though most tics nothing had moved.
		int n = sKey.Size(), nt = rmBuilt ? rmTKey.Size() : 0, ngl = glKey.Size(), nsec = level.sectors.Size();
		if (!fNearOk || fNearF != fldSerial || fNearR != rmSerial || fNearG != glSerial || fNearN != n + nt * 4099 + ngl * 65537
			|| abs(cam.pos.x - fNearX) > NEAR_STEP || abs(cam.pos.y - fNearY) > NEAR_STEP) NearList(cam.pos.xy, n, nt, ngl, nsec);
		fCh.SetTransform(uXf);
		if (glowLogN - fLogAt > LOG_N || glowLogN < fLogAt) { for (int k = 0; k < fPalList.Size(); k++) PalRead(fPalList[k]); }
		else for (int q = fLogAt; q < glowLogN; q++) { int si = glowLog[q & (LOG_N - 1)]; if (si < nsec && fPalAt[si] == fPalRun) PalRead(si); }
		fLogAt = glowLogN;
		// (what does not come through the log, a ceiling that turns to sky or a map script's own glow: the list in turn, twice a second)
		for (int k = (fPalList.Size() + 15) >> 4; k > 0; k--) { if (fRoll >= fPalList.Size()) fRoll = 0; PalRead(fPalList[fRoll++]); }
		fCh.ClearTransform();
		if (fCell >= 0 && fNow[fCell] != fSig[fCell]) fCell = -1;       // it changed while being painted: start it again
		fCv.SetTransform(uXf); fCz.SetTransform(uXf); fCh.SetTransform(uXf); fCr.SetTransform(uXf);
		for (int k = 0; k < 4; k++) fCg[k].SetTransform(uXf);
		OpenEnter();
		while (budget > 0)
		{
			if (fCell < 0)
			{
				// the next picture that is not what it should be (an empty cell that should be empty was painted black at the start)
				for (int i = 0; i < 192; i++) { int c = i / 3 + (i % 3) * 64; if (fNow[c] != fSig[c] && !(fSig[c] == 0 && fNow[c] == 1)) { fCell = c; break; } }
				if (fCell < 0) break;
				fSig[fCell] = fNow[fCell]; fRow = 0; fCellN++;
				int part = fCell >> 6, at = fCell & 63;
				if (part == 0)
				{
					fList.Clear(); fA1.Clear(); fA2.Clear(); fA3.Clear();
					for (int s = 0; s < n; s++)
					{
						if (sVer[s] <= 0 || (sKey[s] & WALLBIT) || !(sRunCount[s] || (s < sRun3Count.Size() && sRun3Count[s]))) continue;
						if (abs(sOx[s] + SHEET / 2 - fNearX) > NEAR_R || abs(sOy[s] - SHEET / 2 - fNearY) > NEAR_R) continue;
						int cx = int(floor(sOx[s] / SHEET)) & 7, cy = (int(floor(sOy[s] / SHEET)) - 1) & 7;
						if (cy * 8 + cx == at) { fList.Push(s); fA1.Push(0); fA2.Push(0); fA3.Push(0); }
					}
				}
				else if (part == 1)
				{
					fTile = -1; fA4 = 0;
					for (int t = 0; t < nt; t++)
					{
						if (rmTVer[t] <= 0 || !rmTCount[t]) continue;        // (a cell being worked out again keeps its old picture up)
						if (abs((rmTCx[t] + 0.5) * SHEET - fNearX) > NEAR_R || abs((rmTCy[t] + 0.5) * SHEET - fNearY) > NEAR_R) continue;
						if ((rmTCy[t] & 7) * 8 + (rmTCx[t] & 7) == at) fTile = t;
					}
				}
				else
				{
					fGT = -1;
					for (int t = 0; t < ngl; t++)
					{
						if (glVer[t] <= 0) continue;
						if (abs((glCx[t] + 0.5) * SHEET - fNearX) > NEAR_R || abs((glCy[t] + 0.5) * SHEET - fNearY) > NEAR_R) continue;
						if ((glCy[t] & 7) * 8 + (glCx[t] & 7) == at) fGT = t;
					}
					for (int k = 0; k < 8; k++) fA5[k] = 0;
					opNow = fGT + 1; opNowV = fGT >= 0 ? glVer[fGT] : 0;
					if (opNow != opT[at] || opNowV != opV[at]) OpenLeave(at);
				}
			}
			if (fTile >= nt) fTile = -1;
			if (fGT >= ngl) fGT = -1;
			// a band of the cell's rows at a time: black, then every run that begins in it (RunPut: none reaches out of its band).
			// A sheet's row jy is the cell's row 31 - jy counted from the south (world y up).
			int part = fCell >> 6, at = fCell & 63, x0 = (at & 7) * 32, y0 = (at >> 3) * 32, ye = y0 + 32;
			for (; fRow < G && budget > 0; fRow += BAND)
			{
				int by1 = ye - fRow, by0 = by1 - BAND, end = fRow + BAND;
				if (part == 0)
				{
					Fill(fCv, x0, by0, x0 + 32, by1, 0xFF000000);
					Fill(fCv, 256 + x0, by0, 256 + x0 + 32, by1, 0xFF000000);      // the heights: the light's picture's right half
					Fill(fCh, 256 + x0, by0, 256 + x0 + 32, by1, 0xFF000000);      // the sky's light: the numbers' right half
					budget -= 3;
					for (int j = 0; j < fList.Size(); j++)
					{
						int s = fList[j];
						int was = fA1[j] + fA2[j] + fA3[j];
						fA1[j] = FillRuns(fCv, runPos, runCol, sRunFirst[s], fA1[j], sRunCount[s], x0, ye, end);
						fA2[j] = FillRuns(fCv, run2Pos, run2Col, sRun2First[s], fA2[j], sRun2Count[s], 256 + x0, ye, end);
						if (s < sRun3Count.Size()) fA3[j] = FillRuns(fCh, run3Pos, run3Col, sRun3First[s], fA3[j], sRun3Count[s], 256 + x0, ye, end);
						budget -= fA1[j] + fA2[j] + fA3[j] - was;
					}
				}
				else if (part == 1)
				{
					Fill(fCr, x0, by0, x0 + 32, by1, 0xFF000000);
					int was = fA4;
					if (fTile >= 0) fA4 = FillRuns(fCr, rmPos, rmCol, rmTFirst[fTile], fA4, rmTCount[fTile], x0, ye, end);
					budget -= 1 + fA4 - was;
				}
				else for (int k = 0; k < 8; k++)
				{
					// (layers 3 to 5, the edges of floors and ceilings, are the right halves of the three pictures; 6 and 7,
					// the edges' own heights, are the fourth picture's two halves: glow.zs)
					Canvas cg = fCg[k < 6 ? k % 3 : 3];
					int xg = x0 + ((k < 3 || k == 6) ? 0 : 256);
					Fill(cg, xg, by0, xg + 32, by1, 0xFF000000);
					int was = fA5[k];
					if (fGT >= 0) fA5[k] = FillRuns(cg, glPos, glCol, glFirst[fGT * 8 + k], was, glCount[fGT * 8 + k], xg, ye, end);
					budget -= 1 + fA5[k] - was;
				}
			}
			if (fRow >= G)
			{
				if (part == 2 && opNow && opNow != opT[at]) { opPT[at] = opNow; opPV[at] = opNowV; }
				fCell = -1;
			}
		}
		fCv.ClearTransform(); fCz.ClearTransform(); fCh.ClearTransform(); fCr.ClearTransform();
		for (int k = 0; k < 4; k++) fCg[k].ClearTransform();
		fFills = uFills;
	}
}
