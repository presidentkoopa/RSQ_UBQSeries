// RSQ Looks Test: the hit flash on every monster, and the switches for the tier shaders.
//
// HIT FLASH (any monster of any set, Brutal Doom's included; nothing in their states is touched)
//   hit:  tic 0 white stencil + squash, tic 1 its own art + squash, tics 2-3 its tier colour as a stencil
//         (when RSQ Monsters names a tier for it), then exactly what was there before
//   head shot (RSQ Score's verdict, asked by name through RSQ Monsters): tic 0-1 cyan instead of white
//   kill: tics 0-1 white, squash on tic 0 (the killing hit only; a corpse, or a piece out of a dead body, never flashes)
//   One list in this handler, no thinker per hit. A new hit on a flashing monster restarts its flash and keeps the
//   look saved from before the first one. The style is changed only on a monster drawn Normal: a spectre (fuzzy),
//   a translucent or additive monster, or one another mod has restyled, gets the squash only. If anything else
//   changes its style or scale during the flash, that change wins and the flash lets go of it.
//
// EXPERIMENTAL: the RS sprite bus (zscript/rsqlt_bus.zs) gives each near tier monster its own number in its shader:
//   its own clock, a state look, the hit flash drawn by the shader (then this handler keeps only the squash) and a
//   tier-up wipe. Switches rsqlt_x_*.
//
// SWITCHES: rsqlt_on (master), rsqlt_flash, rsqlt_t_<colour>. Arcade Finish and Channel Debug ride the bus. A material shader cannot read a cvar, so the tier
// switches go to the shaders as a code in every sector's additive sprite colour (0..15 per channel; see
// shaders_src/common.glsl LT_On). All on = 0 = untouched. Written only when a switch changes and on a map's start.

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

class RSQLT_Handler : EventHandler
{
	Array<RSQLT_Hit> flashes;
	int lastCode;           // the switch code last written to the sectors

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

	// colour ladder 2..13: green blue purple cyan brown yellow fireblu gray red abyss black white
	static const int TIERRGB[] = {
		0, 0,
		0x50FF50, 0x5A8CFF, 0xC060FF, 0x50F0FF, 0xD09050, 0xFFDC40,
		0xFF7A28, 0xC8C8D2, 0xFF3C32, 0x7A50FF, 0x6A3C8C, 0xFFF0C8 };

	override void OnRegister()
	{
		lastCode = 0;
	}

	// ---------------------------------------------------------------- switches
	static int SwitchCode()
	{
		// the twelve tier switches only, as FX Lab Enemies sends them (Arcade Finish and Channel Debug ride each
		// monster's lean instead: zscript/rsqlt_bus.zs BusWrite)
		return TierBits();
	}

	static int TierBits()
	{
		if (!rsqlt_on) return 0xFFF;
		int b = 0;
		if (!rsqlt_t_green)   b |= 1 << 0;
		if (!rsqlt_t_blue)    b |= 1 << 1;
		if (!rsqlt_t_purple)  b |= 1 << 2;
		if (!rsqlt_t_cyan)    b |= 1 << 3;
		if (!rsqlt_t_brown)   b |= 1 << 4;
		if (!rsqlt_t_yellow)  b |= 1 << 5;
		if (!rsqlt_t_fireblu) b |= 1 << 6;
		if (!rsqlt_t_gray)    b |= 1 << 7;
		if (!rsqlt_t_red)     b |= 1 << 8;
		if (!rsqlt_t_abyss)   b |= 1 << 9;
		if (!rsqlt_t_black)   b |= 1 << 10;
		if (!rsqlt_t_white)   b |= 1 << 11;
		return b;
	}

	void WriteCode(int code)
	{
		Color c = Color(255, code & 15, (code >> 4) & 15, (code >> 8) & 15);
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			let s = level.Sectors[i];
			Color cur = s.AdditiveColors[4];         // 4 = Sector.sprites
			if (cur.r > 15 || cur.g > 15 || cur.b > 15) continue;   // the map's own sprite colour: left alone
			s.SetAdditiveColor(4, c);
		}
		lastCode = code;
	}

	override void WorldLoaded(WorldEvent e)
	{
		// a saved game keeps the sectors' colours; a new map starts at 0
		if (!e.IsSaveGame) lastCode = 0;
		int code = SwitchCode();
		if (code != lastCode) WriteCode(code);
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
			f.styleOwned = f.oStyle == STYLE_Normal && !mo.bInvisible && !mo.bShadow;
			f.scaleOwned = !mo.bInvisible;
			f.hasTier = false;
			let rs = Roster();
			if (rs)
			{
				int t = rs.GetInt("tier", "", 0, 0, mo);
				if (t >= 2 && t <= 13) { f.hasTier = true; f.tierCol = TIERRGB[t]; }
			}
			flashes.Push(f);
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
		if ((level.maptime & 3) == 0)
		{
			int code = SwitchCode();
			if (code != lastCode) WriteCode(code);
		}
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
		f.mo.A_SetRenderStyle(1.0, STYLE_Stencil);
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
