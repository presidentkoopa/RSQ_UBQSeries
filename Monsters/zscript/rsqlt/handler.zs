// RSQ Looks Test: the hit flash on every monster, and the switches for the tier shaders.
//
// HIT FLASH (any monster of any set, Brutal Doom's included; nothing in their states is touched)
//   hit:  tic 0 white stencil + squash, tic 1 its own art + squash, tics 2-3 its tier colour as a stencil
//         (when RSQ Monsters names a tier for it), then exactly what was there before
//   head shot (RSQ Score's verdict, asked by name through RSQ Monsters): tic 0-1 cyan instead of white
//   kill: tics 0-1 white, squash on tic 0 (the killing hit only; a corpse, or a piece out of a dead body, never flashes)
//   One list in this handler, no thinker per hit. A new hit on a flashing monster restarts its flash and keeps the
//   look saved from before the first one. The style is changed only on a monster drawn plainly (Plain: Normal, or
//   Translucent at full alpha, as RSQ Miniboss's Champions leaves every monster): a spectre (fuzzy),
//   a translucent or additive monster, or one another mod has restyled, gets the squash only. If anything else
//   changes its style or scale during the flash, that change wins and the flash lets go of it without writing.
//   The squash never puts back a stale scale: a new hit takes the scale it finds when the flash no longer holds it.
//   A live RSQ Miniboss Boss (it carries RSQMB_Ward) gets no squash: Miniboss resizes it from its current scale (the
//   ceiling fit, SPLITTER's split), which would bake a squash in.
//
// EXPERIMENTAL: the RS sprite bus (zscript/rsqlt_bus.zs) gives each near tier monster its own number in its shader:
//   its own clock, a state look, the hit flash drawn by the shader (then this handler keeps only the squash) and a
//   tier-up wipe. Switches rsqlt_x_*. The shader draws a flash only while the monster's frame carries a tier material
//   (RSQ Monsters' painted art, FrameTier); any other monster, frame or tic (Colourful Hell bodies, EX bosses, kit frames
//   with no art) gets the stencil flash, checked after RSQ Monsters has picked the frame (RSQLT_Late).
//
// SWITCHES: rsqlt_on (master), rsqlt_flash, rsqlt_t_<colour>. Arcade Finish and Channel Debug ride the bus. A material shader cannot read a cvar, so the tier
// switches go to the shaders through four 4x4 canvas textures, RSLTS0-3, that the tier packs declare (ANIMDEFS); each tier
// material binds the one holding its own switch (GLDEFS "texture LTSWITCH"): tier bit b is canvas b / 3, channel b % 3,
// full on (255) or full off (0), read with a halfway threshold (shaders_src/common.glsl LT_On). One bit a channel at full
// range, because the canvas pass does not hand back exact values (measured on the rig 2026-12-16: red came back at 0.78
// of what was filled). Each canvas is filled whole with one colour, from a rectangle far larger than the canvas, so it is
// covered even where the VR canvas pass puts 2D drawing at another size or place (survey 12_MODEL_LOOKS section 11).
// Black (nothing drawn: Tier Looks off, RSQ Monsters not loaded) draws stock. Drawn from UiTick when the code changes,
// and again once a second in case the engine let a texture go.
// IT USED TO BE every sector's additive sprite colour (owner 2026-12-16 06:51: "what is this awful halo with the border?"):
// up to 15/255 grey added to EVERY sprite in the level, which lit up the near-black pixels inside Brutal Doom's rocket
// flare (LEYSO0: black is its see-through colour, everything inside the circle is drawn) into a flat disc with a
// stair-stepped rim, and greyed every other sprite a little. A map loaded from a save or played before still carries
// that code: WorldLoaded takes it off (ClearOldCodes).

class RSQLT_Hit play
{
	Actor mo;
	int step;
	int kind;               // 0 hit, 1 head shot, 2 kill
	bool styleOwned;        // the flash may still set its render style
	bool scaleOwned;        // the flash may still set its scale
	bool styleSet;          // the style on it now is the flash's
	bool scaleSet;          // the scale on it now is the flash's
	int oStyle;
	double oAlpha;
	Color oFill;
	vector2 oScale;
	int sStyle;
	double sAlpha;
	vector2 sScale;
	Color tierCol;
	bool hasTier;
	bool shader;            // this flash is drawn by the tier shader through the bus: no stencil, the squash only
}

// Runs after every actor and after RSQ Monsters' painted-art driver (RS_BDArt, statnum 120), so it sees the frame this tic
// will draw: a shader flash on a frame with no tier material goes over to the stencil at once.
class RSQLT_Late : Thinker
{
	const STAT_LATE = 121;
	transient RSQLT_Handler h;

	override void Tick()
	{
		if (!h) h = RSQLT_Handler(EventHandler.Find("RSQLT_Handler"));
		if (h) h.LateCheck();
	}
}

class RSQLT_Handler : EventHandler
{
	Array<RSQLT_Hit> flashes;
	int lastCode;           // (unused since the switch canvas; kept so older saves load)

	// the RS sprite bus (zscript/rsqlt_bus.zs)
	const BUS_MAX = 0;           // monsters owned at once, nearest first; 0 = no cap (owner 2026-12-15: performance later)
	const BUS_RANGE = 8192.0;    // and no farther than this from a player
	const BUS_YIELD = 105;       // tics of hands-off after another mod rolled a monster
	const BUS_STEP = 0.15;       // degrees per step (the shader's RS_BUS_STEP): |lean| = (1 + code) steps, + 0.5 for debug
	const BUS_SIGN = 1.0;        // the side a lean goes to for Arcade Finish ON (matches the shader's RS_BUS_SIGN)
	Array<RSQLT_BusMon> bus;
	int busFlashTic;             // the tic a shader hit flash last started (a hitscan then places it)
	transient Service rosterSvc;
	transient bool rosterLooked;
	transient Map<int, int> matTier;          // texture index -> the tier whose material draws it (FrameTier), 0 none
	transient Map<String, String> deadOnly;   // painted sprite (lower case) -> its death-only frame letters
	transient bool deadBuilt;
	static const String MATCOL[] = { "green", "blue", "purple", "cyan", "brown", "yellow", "fireblu", "gray", "red",
		"abyss", "black", "white" };          // build.py TIERS: ladder tiers 2..13

	// colour ladder 2..13: green blue purple cyan brown yellow fireblu gray red abyss black white, RSQ Monsters' own
	// palette (Monsters/TRNSLATE.txt rs_tier_flashNN, RSQ Miniboss fight.zs LadderRGB); build.py COL is the same table
	static const int TIERRGB[] = {
		0, 0,
		0x3CDC46, 0x3C78FF, 0xAA46E6, 0x3CF0F0, 0x8C5A28, 0xFFC828,
		0x28A0DC, 0x828282, 0xE62828, 0x46146E, 0x505058, 0xFFFFFF };

	override void OnRegister()
	{
	}

	// ---------------------------------------------------------------- switches
	clearscope static int SwitchCode()
	{
		// the twelve tier switches only, as Tier Looks sends them (Arcade Finish and Channel Debug ride each
		// monster's lean instead: zscript/rsqlt_bus.zs BusWrite)
		return TierBits();
	}

	clearscope static int TierBits()
	{
		if (!rsqlt_on) return 0;
		int b = 0;
		if (rsqlt_t_green)   b |= 1 << 0;
		if (rsqlt_t_blue)    b |= 1 << 1;
		if (rsqlt_t_purple)  b |= 1 << 2;
		if (rsqlt_t_cyan)    b |= 1 << 3;
		if (rsqlt_t_brown)   b |= 1 << 4;
		if (rsqlt_t_yellow)  b |= 1 << 5;
		if (rsqlt_t_fireblu) b |= 1 << 6;
		if (rsqlt_t_gray)    b |= 1 << 7;
		if (rsqlt_t_red)     b |= 1 << 8;
		if (rsqlt_t_abyss)   b |= 1 << 9;
		if (rsqlt_t_black)   b |= 1 << 10;
		if (rsqlt_t_white)   b |= 1 << 11;
		return b;
	}

	// the old channel's code (every sector's additive sprite colour, 0..15 a channel) taken off: a save from before, or a
	// map this ran on before the change. A channel above 15 is the map's own colour and was never touched.
	void ClearOldCodes()
	{
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			let s = level.Sectors[i];
			Color cur = s.AdditiveColors[4];         // 4 = Sector.sprites
			if (cur.r > 15 || cur.g > 15 || cur.b > 15) continue;
			if (cur.r || cur.g || cur.b) s.SetAdditiveColor(4, 0);
		}
	}

	// THE SWITCH CANVASES (see SWITCHES above): four fills, only when the code changes or once a second
	static const String SWCANVAS[] = { "RSLTS0", "RSLTS1", "RSLTS2", "RSLTS3" };
	ui int uiDrawn, uiAge;
	override void UiTick()
	{
		int code = SwitchCode();
		if (code == uiDrawn && ++uiAge < TICRATE) return;
		uiAge = 0;
		for (int k = 0; k < 4; k++)
		{
			let cv = TexMan.GetCanvas(SWCANVAS[k]);
			if (!cv) return;                     // no tier pack loaded: nothing reads them
			int b = code >> (k * 3);
			cv.Clear(-2048, -2048, 2048, 2048, Color(255, (b & 1) ? 255 : 0, (b & 2) ? 255 : 0, (b & 4) ? 255 : 0));
		}
		uiDrawn = code;
	}

	override void WorldLoaded(WorldEvent e)
	{
		// THE NEW DEFAULT, ONCE (owner 2026-12-16 06:12 and 06:37: "why is arcade look off by default"): Arcade Finish
		// is on by default now; an install that still holds the old default is turned on one time, then it is the
		// player's row again.
		let ao = RSQMN_CvKeep.Find("rsqlt_x_arcade_once"), am = RSQMN_CvKeep.Find("rsqlt_x_arcade");
		if (ao && am && !ao.GetBool()) { am.SetBool(true); ao.SetBool(true); }
		ClearOldCodes();
		let lit = ThinkerIterator.Create("RSQLT_Late", RSQLT_Late.STAT_LATE);
		if (!lit.Next())
		{
			let lt = new("RSQLT_Late");
			lt.ChangeStatNum(RSQLT_Late.STAT_LATE);
		}
		// a hub map came back, or the bus has nothing yet: find the monsters already there (once)
		if (bus.Size() == 0)
		{
			let it = ThinkerIterator.Create("Actor");
			Actor mo;
			while (mo = Actor(it.Next())) if (mo.bIsMonster && !mo.player) BusAdd(mo);
		}
	}

	override void WorldUnloaded(WorldEvent e)
	{
		for (int i = flashes.Size() - 1; i >= 0; i--) Finish(flashes[i]);
		flashes.Clear();
		BusReleaseAll();
		bus.Clear();
	}

	// ---------------------------------------------------------------- which frames the tier shaders draw
	// The tier (2..13) whose material shader draws the frame mo shows now, else 0. Only RSQ Monsters' painted art carries
	// one: picnum at rsrecolour/<colour>/<LUMP>.png (RS_BDArt), a living frame (build.py gives death-only frames no
	// material block: rsqlt/dead.zs, generated from death_frames.txt). One answer per texture, kept.
	int FrameTier(Actor mo)
	{
		if (!mo || !mo.picnum.IsValid()) return 0;
		int key = int(mo.picnum);
		int v; bool ok;
		[v, ok] = matTier.CheckValue(key);
		if (ok) return v;
		v = 0;
		String nm = TexMan.GetName(mo.picnum).MakeLower();
		if (nm.Left(11) == "rsrecolour/")
		{
			int sl = nm.IndexOf("/", 11);
			int ext = nm.RightIndexOf(".");
			if (sl > 11 && ext > sl)
			{
				String col = nm.Mid(11, sl - 11);
				String lump = nm.Mid(sl + 1, ext - sl - 1);
				for (int i = 0; i < MATCOL.Size(); i++) if (MATCOL[i] == col) { v = i + 2; break; }
				if (v && !LivingLump(lump)) v = 0;
			}
		}
		matTier.Insert(key, v);
		return v;
	}

	// build.py living(): a painted lump (SPRTFR or SPRTFRFR) has a material unless every frame letter in it is death-only
	bool LivingLump(String lump)
	{
		if (lump.Length() < 5) return false;
		if (!deadBuilt)
		{
			deadBuilt = true;
			for (int i = 0; i < RSQLT_Dead.LIST.Size(); i++)
			{
				String ln = RSQLT_Dead.LIST[i];
				int sp = ln.IndexOf(" ");
				if (sp > 0) deadOnly.Insert(ln.Left(sp).MakeLower(), ln.Mid(sp + 1).MakeLower());
			}
			// Another monster set's tier packs carry their own table, which wins sprite by sprite: Project Babel draws on
			// Doom's sprite names with its own death letters (owner 2026-12-16 04:24: "the full RSQ Treatment, for use
			// with the WoS, GNRC, and Vanilla+ Sets"; tools/build_babel_art.py writes rsrecolour/deadframes.txt).
			int dl = Wads.CheckNumForFullName("rsrecolour/deadframes.txt");
			if (dl >= 0)
			{
				Array<String> rows;
				Wads.ReadLump(dl).Split(rows, "\n", TOK_SKIPEMPTY);
				for (int i = 0; i < rows.Size(); i++)
				{
					String ln = rows[i];
					ln.Replace("\r", "");
					if (ln.Left(1) == "#" || ln.Length() < 4) continue;
					int sp = ln.IndexOf(" ");
					if (sp < 0) deadOnly.Insert(ln.MakeLower(), "");
					else deadOnly.Insert(ln.Left(sp).MakeLower(), ln.Mid(sp + 1).MakeLower());
				}
			}
		}
		String dead; bool ok;
		[dead, ok] = deadOnly.CheckValue(lump.Left(4));
		if (!ok) return true;
		if (dead.IndexOf(lump.Mid(4, 1)) < 0) return true;
		return lump.Length() >= 8 && dead.IndexOf(lump.Mid(6, 1)) < 0;
	}

	// whether the tier shader draws mo's frame now (its tier's row on)
	bool ShaderDraws(Actor mo)
	{
		int t = FrameTier(mo);
		return t && TierOn(t);
	}

	// RSQLT_Late, every tic after RS_BDArt: a shader flash whose monster shows a frame with no tier material now (a
	// pain frame with no painted art, art switched off) goes over to the stencil for the rest of its flash
	void LateCheck()
	{
		for (int i = 0; i < flashes.Size(); i++)
		{
			let f = flashes[i];
			if (!f.shader || !f.mo || ShaderDraws(f.mo)) continue;
			f.shader = false;
			let b = BusFind(f.mo);
			if (b && b.flashOn) { b.flashOn = false; if (b.owned) BusApply(b); }
			Frame(f);       // this tic's step again, as the stencil (the squash is already where it is)
		}
	}

	// Drawn plainly: Normal, or Translucent at full alpha. RSQ Miniboss's built-in Champions puts EVERY monster on
	// Translucent at its own alpha as it spawns (champions/handler.txt, "changes spectres from fuzz to trans"); at alpha 1
	// that draws exactly as Normal, and counting only Normal left every monster with no colour flash and no channel
	// whenever Miniboss was loaded. A spectre (alpha under 1) still is not plain.
	static bool Plain(Actor mo)
	{
		int st = mo.GetRenderStyle();
		return st == STYLE_Normal || (st == STYLE_Translucent && mo.Alpha >= 1.0);
	}

	// RSQ Miniboss resizes a live Boss from its current scale (boss.zs FitCeiling, traits.zs SPLITTER): asked by name
	static bool ScaledByMiniboss(Actor mo)
	{
		for (let i = mo.Inv; i; i = i.Inv) if (i.GetClassName() == 'RSQMB_Ward') return true;
		return false;
	}

	// ---------------------------------------------------------------- hit flash
	Service Roster()
	{
		if (!rosterLooked)
		{
			rosterLooked = true;
			let it = ServiceIterator.Find("RSQMN_RosterService");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSQMN_RosterService') { rosterSvc = s; break; }
		}
		return rosterSvc;
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		let mo = e.Thing;
		if (!mo || mo.player || !mo.bIsMonster || e.Damage <= 0) return;
		if (!rsqlt_on || !rsqlt_flash) return;
		// never a corpse: a body that was dead before this hit (Brutal Doom's shootable corpses), or a piece that came
		// out of a dead body (RSQ Monsters puts an RS_BDHue on those: crawlers, last stands, slumped bodies), asked by name
		if (mo.health + e.Damage <= 0) return;
		for (let i = mo.Inv; i; i = i.Inv) if (i.GetClassName() == 'RS_BDHue') return;
		int kind = 0;
		let rs = Roster();
		if (mo.health <= 0) kind = 2;
		else if (rs && rs.GetInt("headshot", "", 0, 0, mo) == 1) kind = 1;
		Start(mo, kind, e);
	}

	void Start(Actor mo, int kind, WorldEvent e)
	{
		RSQLT_Hit f = null;
		for (int i = 0; i < flashes.Size(); i++) if (flashes[i].mo == mo) { f = flashes[i]; break; }
		if (!f)
		{
			f = new("RSQLT_Hit");
			f.mo = mo;
			f.oStyle = mo.GetRenderStyle();
			f.oAlpha = mo.Alpha;
			f.oFill = mo.fillcolor;
			f.oScale = mo.Scale;
			// only a plainly drawn, visible monster is restyled; the rest get the squash only
			f.styleOwned = Plain(mo) && !mo.bInvisible && !mo.bShadow;
			f.scaleOwned = !mo.bInvisible && !ScaledByMiniboss(mo);
			f.hasTier = false;
			let rs = Roster();
			if (rs)
			{
				int t = rs.GetInt("tier", "", 0, 0, mo);
				if (t >= 2 && t <= 13) { f.hasTier = true; f.tierCol = TIERRGB[t]; }
			}
			flashes.Push(f);
		}
		else if (!f.scaleSet)
		{
			// the squash does not hold its scale now (put back, or let go): what is on it now is its own, never the
			// scale saved at an earlier hit (someone may have resized it since)
			f.oScale = mo.Scale;
			f.scaleOwned = !mo.bInvisible && !ScaledByMiniboss(mo);
		}
		f.kind = max(f.kind, kind);   // a kill beats a head shot beats a hit
		f.step = 0;
		// the tier shader draws it when the bus owns this monster (never a kill: its death frames are drawn stock)
		f.shader = BusFlash(mo, f.kind, e);
		if (f.shader) Unstyle(f);   // a stencil from an earlier hit, when the bus did not own it yet, goes now
		Frame(f);
	}

	override void WorldTick()
	{
		BusTick();
		if (flashes.Size() == 0) return;
		bool off = !rsqlt_on || !rsqlt_flash;
		for (int i = flashes.Size() - 1; i >= 0; i--)
		{
			let f = flashes[i];
			if (!f.mo || off) { Finish(f); flashes.Delete(i); continue; }
			// died since a hit or head-shot flash began without a killing hit (A_Die, a script): let go at once
			if (f.kind != 2 && f.mo.health <= 0) { Finish(f); flashes.Delete(i); continue; }
			f.step++;
			if (!Frame(f)) { Finish(f); flashes.Delete(i); }
		}
	}

	// Puts this tic's look on the monster. False when the flash is over.
	bool Frame(RSQLT_Hit f)
	{
		int s = f.step;
		if (f.kind == 2)
		{
			if (s > 1) return false;
			Stencil(f, 0xFFFFFF);
			if (s == 0) Squash(f); else Unsquash(f);
			return true;
		}
		int last = f.hasTier ? 3 : 1;
		if (s > last) return false;
		if (s == 0 || (s == 1 && f.kind == 1)) Stencil(f, f.kind == 1 ? 0x40F0FF : 0xFFFFFF);
		else if (s >= 2) Stencil(f, f.tierCol);
		else Unstyle(f);
		if (s <= 1) Squash(f); else Unsquash(f);
		return true;
	}

	// whether someone else changed the style since the flash set it: then theirs wins
	bool StyleTaken(RSQLT_Hit f)
	{
		if (!f.styleSet) return false;
		if (f.mo.GetRenderStyle() != f.sStyle || f.mo.Alpha != f.sAlpha)
		{
			f.styleOwned = false;
			f.styleSet = false;
			return true;
		}
		return false;
	}

	void Stencil(RSQLT_Hit f, Color c)
	{
		if (f.shader) return;        // the tier shader draws this one
		if (!f.styleOwned || StyleTaken(f)) return;
		f.mo.A_SetRenderStyle(0.99, STYLE_TranslucentStencil);   // (a solid one turns the models after it white: RS_Solid.zs)
		f.mo.SetShade(c);
		f.sStyle = f.mo.GetRenderStyle();
		f.sAlpha = f.mo.Alpha;
		f.styleSet = true;
	}

	void Unstyle(RSQLT_Hit f)
	{
		if (!f.styleSet || StyleTaken(f)) return;
		f.mo.A_SetRenderStyle(f.oAlpha, f.oStyle);
		f.mo.SetShade(Color(0, f.oFill.r, f.oFill.g, f.oFill.b));
		f.styleSet = false;
	}

	void Squash(RSQLT_Hit f)
	{
		if (!f.scaleOwned) return;
		if (f.scaleSet && f.mo.Scale != f.sScale) { f.scaleOwned = false; f.scaleSet = false; return; }
		f.mo.Scale = (f.oScale.x * 1.08, f.oScale.y * 0.92);
		f.sScale = f.mo.Scale;
		f.scaleSet = true;
	}

	void Unsquash(RSQLT_Hit f)
	{
		if (!f.scaleSet) return;
		if (f.mo.Scale == f.sScale) f.mo.Scale = f.oScale;
		f.scaleSet = false;
	}

	// Puts back what was there (only what the flash still holds).
	void Finish(RSQLT_Hit f)
	{
		if (!f.mo) return;
		Unstyle(f);
		Unsquash(f);
	}
}
