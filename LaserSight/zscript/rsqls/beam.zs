// THE BEAM RIDES THE GUN.
//
// The old beam was a world actor the playsim moved 35 times a second; the headset draws
// the hands and guns 72-90 times a second, so the beam always trailed the gun. This one is
// a PSPRITE LAYER, so the renderer places it with the controller every rendered frame,
// exactly as it places the gun model:
//
//   - which controller: models.cpp RenderHUDModel, hand = (caller == OffhandWeapon). The OFF hand's layer is called by
//     the gun in that hand, so a gun moved to the off hand by switchhand, or Brutal Doom Quest's off-hand dual copy,
//     carries its beam there. The MAIN hand's layer is called by our item, RSQLS_BeamLayer: an item is never the
//     off-hand weapon, so the engine puts its layer on the main controller (as BD22 VR Reloaded's RSQ_GunSide hands).
//     It is ours because its md3 rod is a MODELDEF block, and a block is found by the CALLER's class (its model, below).
//   - how it turns with the gun layer (raised, lowered, kicked by Offset): hw_weapon.cpp turns a layer by its offset,
//     (x / 4, (y - WEAPONTOP) / -4), about the model's Offset, and the gun's own MODELDEF Offset is the rod's Offset, so
//     both turn about the same point. The off hand's layer is PSPF_ADDWEAPON (the engine adds its gun layer's offset);
//     the main hand's copies its gun layer's offset itself every tic (ADDWEAPON would add the OFF hand's: an item caller
//     is not the ReadyWeapon, hw_weapon.cpp GetWeaponPosition3D). A gun mirrored by its MODELDEF (Scale -1) turns
//     sideways the other way: the beam layer's x is the gun's, negated. Players' psprites tick in P_PlayerThink, before
//     WorldTick, so the gun layer's x / y and oldx / oldy are this tic's.
//   - how it is made: by an item of ours (so its first state's action may set it additive); the off hand's is then
//     handed to its gun by PSprite.Caller -- see RSQLS_BeamLayer in muzzles.zs.
//   - its model: the MAIN hand's an md3 rod per placement, a frame per length (MODELDEF.rods, tools/gen_beams.py THE MD3
//     ROD), keyed to RSQLS_BeamLayer. The OFF hand's the voxel rods on the same sprite frames (VOXELDEF.*): a voxel is
//     found by sprite frame alone, for any caller (models.cpp FindModelFrameRaw), where a MODELDEF block keyed to a gun
//     class would be a fatal error with that gun's mod absent. For our item the md3 wins: MODELDEF is looked up first.
//   - it hides with the gun: a layer called by the off-hand weapon is skipped while the engine steadies the gun in two
//     hands (hw_weapon.cpp), and TickPSprites destroys a layer whose weapon caller is in neither hand. The main hand's
//     layer (our item's) is taken away by sight.zs whenever that hand draws no beam (a switch, an empty hand, a blade).
//
// LAYER IDS (one psprite id holds one caller): 2140 main hand, 1000140 off hand. Checked
// against everything in the load order on 2026-10-27: BD22 VR Reloaded hands out 2100-2131,
// 2200-2210 and 2300-2301 (rsq/hands.zs RSQ_Layers.Taken, scope 2112, M203 2130-2131),
// the QuestSaber 2000051-2000052; Brutal Doom and the rest of the suite use none. The
// off-hand id is above PSP_OFFHANDWEAPON (1000000) so it draws after the off-hand gun.
//
// THE FADE is a translation, drawn additive (black is clear). The voxel rod's palette indices are distance from the
// muzzle (1 at the muzzle .. 254 at FADE_MAX), so one rod per length serves every colour and fade. The md3 rod's strip
// runs muzzle to end whatever its length (texel j at j / 253 of the rod), so its translation is per length too (k).
//
// VISUAL FLAIR ON BEAM (owner 2026-12-15 13:58: "for laser sight i like the pulses and low ammo, the elements are nice
// too, yeah, these are all cool. same deal in options 'Visual Flair on Beam: On / Off' and a tooltip explaining"): the
// md3 rod's two surfaces wear a look's skins (TEXTURES.rsqls, each with its shader: shaders/rsqls). Low ammo's glitch
// over Gun Bonsai VR's elements (taking turns every 2 seconds) over the pulses. The main hand's: the off hand's voxel
// rod has no skin to swap (tools/gen_beams.py THE MD3 ROD says why it is still a voxel).
class RSQLS_Beams : StaticEventHandler
{
	const LAYER_MAIN = 2140;
	const LAYER_OFF = 1000140;
	// 2026-12-12 code read: was 32. With Cycle Colours on the two hands walk 36 hues half a turn apart (more keys still
	// with the light-stepped brightness), so a 32-slot FIFO missed on every hue step and rebuilt a 254-entry table each
	// time. 128 holds a full cycle for both hands.
	const TINTS = 128;
	// 2026-12-15: the md3 rod's tables are per length as well (up to 72 a colour and brightness), so the main hand keeps
	// its own cache beside the voxel's (TINTS), sized for a sweep through every length at a few brightness steps
	const ROD_TINTS = 512;
	// (Laser: PC VR, the whiter core inside a halo rod on its own layer, switched off 2026-11-12 for the sprite-frame cap,
	// went from the code 2026-12-07 with its texture and MODELDEF block.)

	private bool built;
	private Array<String> cname;
	private Array<int> cplace, cmirror, cfirst, ccount;
	private Array<int> rkeys;        // sprite index * 64 + frame, ready-pose frames, per class
	private Array<int> sprIdx;       // the rods' sprite indices
	private Array<int> setIdx;       // the weapon sets' own rods' sprite indices (sets.zs)
	private Array<int> bwIdx;        // RSQ Brutal Wolf VR's rods' sprite indices (rsqbw.zs)
	private Array<String> fKey;      // Find's answers by class name (a set gun resolved through RSQLS_Sets)
	private Array<int> fVal;
	private State beamState;

	// Translation cache: (colour, fade cm, brightness step) -> id
	private int tKey[TINTS], tFade[TINTS];
	private TranslationID tId[TINTS];
	private int tN, tNext;
	// the md3 rod's: (colour, brightness step) and (fade cm, length) -> id
	private int rKey[ROD_TINTS], rFade[ROD_TINTS];
	private TranslationID rId[ROD_TINTS];
	private int rN, rNext;
	// the look each hand's rod wears (LK_*), and on which item: put on again when either changes, and after a load
	private int lookOn[2];
	private Actor lookAt[2];

	// 2026-12-12 code read: the cached ids are slot numbers in the engine's scripted translation list, and a loaded
	// savegame puts its own tables back over those slots, so a kept id could draw the beam in the save's colour or fade.
	// Forget them on a save load; the next miss stores the table again.
	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame) { tN = 0; tNext = 0; rN = 0; rNext = 0; lookAt[0] = lookAt[1] = null; }
	}

	private void Build()
	{
		built = true;
		int n = RSQLS_Muzzles.CLASSES.Size() / 4;
		for (int i = 0; i < n; i++)
		{
			cname.Push(RSQLS_Muzzles.CLASSES[i * 4]);
			cplace.Push(RSQLS_Muzzles.CLASSES[i * 4 + 1].ToInt());
			cmirror.Push(RSQLS_Muzzles.CLASSES[i * 4 + 2].ToInt());
			cfirst.Push(rkeys.Size());
			Array<String> codes;
			RSQLS_Muzzles.CLASSES[i * 4 + 3].Split(codes, " ", TOK_SKIPEMPTY);
			for (int k = 0; k < codes.Size(); k++)
			{
				int si = Actor.GetSpriteIndex(codes[k].Left(4));
				if (si >= 0) rkeys.Push(si * 64 + codes[k].Mid(4).ToInt());
			}
			ccount.Push(rkeys.Size() - cfirst[i]);
		}
		// THE WEAPON SETS' OWN ROWS (sets.zs, tools/gen_sets.py: a set gun whose drawn muzzle is off every BD22
		// placement, the WoS 1911): appended as rows of their own, their placements numbered after muzzles.zs's
		int np = RSQLS_Muzzles.PLACE.Size() / 10;
		for (int i = 0; i + 3 < RSQLS_Sets.CLASSES.Size(); i += 4)
		{
			if (RSQLS_Sets.CLASSES[i] == "") continue;
			cname.Push(RSQLS_Sets.CLASSES[i]);
			cplace.Push(np + RSQLS_Sets.CLASSES[i + 1].ToInt());
			cmirror.Push(RSQLS_Sets.CLASSES[i + 2].ToInt());
			cfirst.Push(rkeys.Size());
			Array<String> codes;
			RSQLS_Sets.CLASSES[i + 3].Split(codes, " ", TOK_SKIPEMPTY);
			for (int k = 0; k < codes.Size(); k++)
			{
				int si = Actor.GetSpriteIndex(codes[k].Left(4));
				if (si >= 0) rkeys.Push(si * 64 + codes[k].Mid(4).ToInt());
			}
			ccount.Push(rkeys.Size() - cfirst[cfirst.Size() - 1]);
		}
		// RSQ BRUTAL WOLF VR'S GUNS (rsqbw.zs, tools/gen_rsqbw.py: their own meshes, their own placements): rows of
		// their own, their placements numbered after sets.zs's
		int nb = np + NSets();
		for (int i = 0; i + 3 < RSQLS_RSQBW.CLASSES.Size(); i += 4)
		{
			if (RSQLS_RSQBW.CLASSES[i] == "") continue;
			cname.Push(RSQLS_RSQBW.CLASSES[i]);
			cplace.Push(nb + RSQLS_RSQBW.CLASSES[i + 1].ToInt());
			cmirror.Push(RSQLS_RSQBW.CLASSES[i + 2].ToInt());
			cfirst.Push(rkeys.Size());
			Array<String> codes;
			RSQLS_RSQBW.CLASSES[i + 3].Split(codes, " ", TOK_SKIPEMPTY);
			for (int k = 0; k < codes.Size(); k++)
			{
				int si = Actor.GetSpriteIndex(codes[k].Left(4));
				if (si >= 0) rkeys.Push(si * 64 + codes[k].Mid(4).ToInt());
			}
			ccount.Push(rkeys.Size() - cfirst[cfirst.Size() - 1]);
		}
		for (int i = 0; i < RSQLS_RSQBW.SPRITES.Size(); i++)
			bwIdx.Push(Actor.GetSpriteIndex(RSQLS_RSQBW.SPRITES[i]));
		for (int i = 0; i < RSQLS_Sets.SPRITES.Size(); i++)
			setIdx.Push(Actor.GetSpriteIndex(RSQLS_Sets.SPRITES[i]));
		for (int i = 0; i < RSQLS_Muzzles.SPRITES.Size(); i++)
			sprIdx.Push(Actor.GetSpriteIndex(RSQLS_Muzzles.SPRITES[i]));
		let d = GetDefaultByType("RSQLS_BeamLayer");
		beamState = d ? d.FindState("Beam") : null;
	}

	static RSQLS_Beams Get()
	{
		let me = RSQLS_Beams(StaticEventHandler.Find("RSQLS_Beams"));
		if (me && !me.built) me.Build();
		return me;
	}

	// The measured class's first row, or -1: no measurement, no beam.
	// A WEAPON SET'S GUN (owner 2026-11-13 01:42: "the weapon set guns don't use those names, so the dot follows the plain
	// hand line"): its own rows when it has them (sets.zs CLASSES: the WoS 1911), else the rows of the BD22 class its set
	// draws it as (RSQLS_Sets.BeamOf: alias.zs's Exact, so an off-hand copy gets BD22's off-hand copy's rows). Checked by
	// tools/gen_sets.py: each such gun's Ready frame is drawn within REUSE_MM / REUSE_DEG of that row's placement. A class
	// name matched exactly first, so Brutal Doom's own guns resolve as they always have.
	int Find(Weapon w)
	{
		if (!w) return -1;
		String n = w.GetClassName();
		for (int i = 0; i < fKey.Size(); i++) if (fKey[i] == n) return fVal[i];
		int r = Row(n);
		if (r < 0)
		{
			String b = RSQLS_Sets.BeamOf(n);
			if (b != "") r = Row(b);
		}
		fKey.Push(n); fVal.Push(r);
		return r;
	}
	private int Row(String n)
	{
		for (int i = 0; i < cname.Size(); i++) if (cname[i] ~== n) return i;
		return -1;
	}
	// the class whose rows a row belongs to (debug)
	String RowClass(int ci) { return (ci >= 0 && ci < cname.Size()) ? cname[ci] : "none"; }

	int Place(int ci) { return cplace[ci]; }

	// Which measured pose is the gun layer drawing the gun in? A class that rests in more than
	// one pose (BD's pistol with and without a round chambered, its SSG on SHTN or SHT2) has a
	// row per pose, adjacent, starting at Find's row. -1: none measured for this frame (sight.zs
	// then keeps the gun's last measured pose: the beam stays on, owner 11-09).
	int PoseRow(int ci, PSprite gp)
	{
		if (!gp || ci < 0) return -1;
		int key = int(gp.Sprite) * 64 + gp.Frame;
		for (int r = ci; r < cname.Size() && cname[r] ~== cname[ci]; r++)
			for (int k = cfirst[r], e = cfirst[r] + ccount[r]; k < e; k++)
				if (rkeys[k] == key) return r;
		return -1;
	}

	// Placement numbers (tools/gen_beams.py): turning point, muzzle from it, barrel, layer y. Past muzzles.zs's own: the
	// weapon sets' own placements (sets.zs, tools/gen_sets.py).
	// Past those: RSQ Brutal Wolf VR's (rsqbw.zs, tools/gen_rsqbw.py).
	static double P(int pi, int j)
	{
		int np = RSQLS_Muzzles.PLACE.Size() / 10;
		if (pi < np) return RSQLS_Muzzles.PLACE[pi * 10 + j];
		int ns = NSets();
		if (pi < np + ns) return RSQLS_Sets.PLACE[(pi - np) * 10 + j];
		return RSQLS_RSQBW.PLACE[(pi - np - ns) * 10 + j];
	}
	// sets.zs's real placements (its PLACE holds one placeholder row when it has none)
	static int NSets() { return (RSQLS_Sets.SPRITES[0] == "TNT1") ? 0 : RSQLS_Sets.PLACE.Size() / 10; }
	static Vector3 Offset(int pi) { return (P(pi, 0), P(pi, 1), P(pi, 2)); }
	static Vector3 Muzzle(int pi) { return (P(pi, 3), P(pi, 4), P(pi, 5)); }
	static Vector3 Barrel(int pi) { return (P(pi, 6), P(pi, 7), P(pi, 8)); }
	static double LayerY(int pi) { return P(pi, 9); }

	// The fade: colour rgb, brightness a (0..1, stepped), gone by fadeCm from the muzzle. k: the md3 rod's length (its
	// strip runs muzzle to end: texel j, palette index j + 1, at j / 253 of LENGTHS[k]); -1 the voxel rod's indices.
	TranslationID Tint(int rgb, double a, double fadeCm, int k = -1)
	{
		if (k >= 0) return RodTint(rgb, a, fadeCm, k);
		int step = int(clamp(a, 0.0, 1.0) * 32 + 0.5);
		int fc = int(clamp(fadeCm, 10.0, RSQLS_Muzzles.FADE_MAX));
		int key = (rgb & 0xFFFFFF) | (step << 24);
		for (int k = 0; k < tN; k++)
			if (tKey[k] == key && tFade[k] == fc) return tId[k];
		int cr = (rgb >> 16) & 255, cg = (rgb >> 8) & 255, cb = rgb & 255;
		double b0 = step / 32.0;
		Translation t;
		t.colors[0] = Color(255, 0, 0, 0);
		t.colors[255] = Color(255, 0, 0, 0);
		for (int i = 1; i < 255; i++)
		{
			double d = (i - 0.5) / 254.0 * RSQLS_Muzzles.FADE_MAX;   // the middle of index i's band
			double u = d / fc;
			double b = (u < 1.0) ? b0 * (1.0 - u) : 0.0;     // linear: gone exactly at the fade length
			t.colors[i] = Color(255, int(cr * b), int(cg * b), int(cb * b));
		}
		TranslationID id = t.AddTranslation();
		int slot;
		if (tN < TINTS) slot = tN++;
		else { slot = tNext; tNext = (tNext + 1) % TINTS; }
		tKey[slot] = key; tFade[slot] = fc; tId[slot] = id;
		return id;
	}

	// the md3 rod's table: as Tint's, but texel j of the strip (index j + 1) is j / 253 of rod k from the muzzle
	private TranslationID RodTint(int rgb, double a, double fadeCm, int k)
	{
		int step = int(clamp(a, 0.0, 1.0) * 32 + 0.5);
		int fc = int(clamp(fadeCm, 10.0, RSQLS_Muzzles.FADE_MAX));
		int key = (rgb & 0xFFFFFF) | (step << 24);
		int fk = fc * 128 + k;
		for (int i = 0; i < rN; i++)
			if (rKey[i] == key && rFade[i] == fk) return rId[i];
		int cr = (rgb >> 16) & 255, cg = (rgb >> 8) & 255, cb = rgb & 255;
		double b0 = step / 32.0;
		double len = RSQLS_Muzzles.LENGTHS[k];
		Translation t;
		t.colors[0] = Color(255, 0, 0, 0);
		t.colors[255] = Color(255, 0, 0, 0);
		for (int i = 1; i < 255; i++)
		{
			double d = min(i - 1, 253) / 253.0 * len;       // texel i - 1's centre, cm from the muzzle
			double u = d / fc;
			double b = (u < 1.0) ? b0 * (1.0 - u) : 0.0;     // linear: gone exactly at the fade length
			t.colors[i] = Color(255, int(cr * b), int(cg * b), int(cb * b));
		}
		TranslationID id = t.AddTranslation();
		int slot;
		if (rN < ROD_TINTS) slot = rN++;
		else { slot = rNext; rNext = (rNext + 1) % ROD_TINTS; }
		rKey[slot] = key; rFade[slot] = fk; rId[slot] = id;
		return id;
	}

	// The rod for placement pi that is as long as possible without passing `cm` (or, given
	// cm < 0, the shortest that reaches past the fade). -1: shorter than the shortest.
	static int Length(double cm, double fadeCm, double ws)
	{
		int n = RSQLS_Muzzles.NLEN;
		if (cm < 0 || cm >= fadeCm)
		{
			for (int k = 0; k < n; k++) if (RSQLS_Muzzles.LENGTHS[k] * ws >= fadeCm) return k;
			return n - 1;
		}
		int best = -1;
		for (int k = 0; k < n; k++) if (RSQLS_Muzzles.LENGTHS[k] * ws <= cm) best = k;
		return best;
	}

	// Put the beam layer on hand h's gun: placement pi, rod k, tint (the main hand's per length: Tint's k), following gun
	// layer gp; look: LK_*, worn by the main hand's rod.
	void Show(PlayerInfo p, int h, Weapon w, int ci, PSprite gp, int k, TranslationID tint, int look = LK_PLAIN, bool offMd3 = false)
	{
		int id = (h == 0) ? LAYER_MAIN : LAYER_OFF;
		if (!beamState || !p.mo) return;
		let psp = p.FindPSprite(id);
		let holder = p.mo.FindInventory("RSQLS_BeamLayer");
		// the main hand's layer is the item's own; the off hand's is handed to its gun
		Actor want = (h == 0) ? Actor(holder) : Actor(w);
		if (!psp || !holder || psp.Caller != want)
		{
			// MADE by the item, HANDED to the off hand's gun: see RSQLS_BeamLayer (muzzles.zs). Setting
			// Caller directly keeps the flags the item's action set -- SetPsprite with a new
			// caller would reset them (p_pspr.cpp GetPSprite).
			if (!holder)
			{
				p.mo.GiveInventory("RSQLS_BeamLayer", 1);
				holder = p.mo.FindInventory("RSQLS_BeamLayer");
				if (!holder) return;
			}
			p.SetPsprite(id, beamState, false, holder);
			psp = p.FindPSprite(id);
			if (!psp) return;
			if (h != 0) psp.Caller = w;
			psp.firstTic = true;
		}
		// the rod's sprite frame: its placement's own numbering, from that table's first sprite (VOXELDEF.*, MODELDEF.rods)
		int pi = cplace[ci];
		int np = RSQLS_Muzzles.PLACE.Size() / 10;
		int ns = NSets();
		int si, g;
		if (pi >= np + ns)
		{	// RSQ Brutal Wolf VR's rods (LW..)
			g = (pi - np - ns) * RSQLS_Muzzles.NLEN + k;
			si = (g / 26 < bwIdx.Size()) ? bwIdx[g / 26] : -1;
		}
		else if (pi >= np)
		{	// a weapon set's own rods (LY..)
			g = (pi - np) * RSQLS_Muzzles.NLEN + k;
			si = (g / 26 < setIdx.Size()) ? setIdx[g / 26] : -1;
		}
		else
		{
			g = pi * RSQLS_Muzzles.NLEN + k;
			si = sprIdx[g / 26];
		}
		if (si < 0) return;
		psp.Sprite = si;
		psp.Frame = g % 26;
		psp.Translation = tint;
		bool mir = cmirror[ci] != 0 && gp;
		if (h != 0)
		{
			psp.bAddWeapon = true;
			psp.bAddBob = true;
			// The rod's pitch off level is the layer's own turn (tools/gen_beams.py rod_angles)
			psp.y = LayerY(pi);
			psp.oldy = psp.y;
			// A mirrored gun model turns the other way sideways: cancel the gun layer's x twice
			if (mir) { psp.x = -2 * gp.x; psp.oldx = -2 * gp.oldx; }
			else { psp.x = 0; psp.oldx = 0; }
			// the off hand's md3 rod (its pack carries it in model slot OFF_SLOT: OffRod) wears the looks on the gun itself
			if (offMd3) Wear(1, w, look, OFF_SLOT);
			return;
		}
		// THE MAIN HAND: the gun layer's offset copied (the sum ADDWEAPON makes for a gun's own layer, see the top) with the
		// rod's own pitch on it. No ADDBOB: in VR the engine's bob is nothing (p_pspr.cpp P_BobWeapon3D), and Brutal
		// Doom's guns are DECORATE classes that change no layer's place, so the gun layer is not moved by either.
		psp.bAddWeapon = false;
		psp.bAddBob = false;
		double gx = gp ? gp.x : 0, gy = gp ? gp.y : WEAPONTOP;
		double gox = gx, goy = gy;
		if (gp && !gp.firstTic) { gox = gp.oldx; goy = gp.oldy; }
		psp.x = mir ? -gx : gx;
		psp.oldx = mir ? -gox : gox;
		psp.y = gy + LayerY(pi);
		psp.oldy = goy + LayerY(pi);
		Wear(0, holder, look);
	}

	// ---- VISUAL FLAIR ON BEAM ----------------------------------------------------------------------------------------
	// The looks, in tools/gen_beams.py LOOKS order: the core's skin RSLB<c>C, the flair's RSLB<c>F (TEXTURES.rsqls)
	const LK_PLAIN = 0;
	const LK_PULSE = 1;
	const LK_GLITCH = 2;
	const LK_FIRE = 3;      // LK_FIRE + the element's bit: fire, lightning, acid, poison
	const LK_BOLT = 4;
	const LK_ACID = 5;
	const LK_POISON = 6;
	static const Name CORE[] = { 'RSLB0C', 'RSLBPC', 'RSLBGC', 'RSLBFC', 'RSLBLC', 'RSLBAC', 'RSLBXC' };
	static const Name FLAIR[] = { 'RSLB0F', 'RSLBPF', 'RSLBGF', 'RSLBFF', 'RSLBLF', 'RSLBAF', 'RSLBXF' };

	// the look on the rod's two surfaces, by name, one surface at a time (CMDL_USESURFACESKIN: the item's MODELDEF surface
	// skins are replaced each, r_data/models.cpp CalcModelOverrides), only when it changes. The item draws nothing else,
	// so nothing else swaps its skins (RSQ FX Lab: Guns swaps the GUNS').
	// NO FLAIR SHEETS (owner 2026-12-15 15:11: the beam showed a rectangle on one side and not the other): the rod's second
	// surface, two flat sheets along the beam the looks used to paint tears, sparks, flames and drips on, always wears
	// the clear skin (RSLB0F, shaders/rsqls/clear.fp: never a pixel). Every look is drawn on the beam's own core.
	// slot: the rod's model slot on `on` (0 the main hand's item; the off hand's gun: OFF_SLOT).
	private void Wear(int h, Actor on, int look, int slot = 0)
	{
		look = clamp(look, LK_PLAIN, LK_POISON);
		if (!on || (lookAt[h] == on && lookOn[h] == look)) return;
		on.A_ChangeModel("", slot, "", "", 0, "", CORE[look], CMDL_USESURFACESKIN);
		on.A_ChangeModel("", slot, "", "", 1, "", FLAIR[LK_PLAIN], CMDL_USESURFACESKIN);
		lookAt[h] = on; lookOn[h] = look;
	}

	// THE OFF HAND'S MD3 ROD (owner 2026-12-15 15:08: "get the fucking other laser sight"; 15:09 "what part of vr means one
	// fucking controller"). A layer on the off controller must be called by the off-hand gun, and MODELDEF finds its model
	// by that gun's class, so the pack that defines the guns carries the blocks (tools/gen_offrods.py: BD22 VR Reloaded's
	// MODELDEF.rsqls, model slot 4) and lists the classes in a lump RSQLSOFF. A listed off-hand gun gets the md3 rod, its
	// rod tint and the looks, as the main hand; any other keeps the voxel rod (VOXELDEF), its own block winning over the
	// voxel on the same sprite frame (models.cpp FindModelFrameRaw).
	const OFF_SLOT = 4;
	private transient Array<Name> offRods;
	private transient bool offRead;
	bool OffRod(Weapon w)
	{
		if (!w) return false;
		if (!offRead)
		{
			offRead = true;
			int lump = -1;
			while ((lump = Wads.FindLump("RSQLSOFF", lump + 1)) >= 0)
			{
				Array<String> lines;
				String txt = Wads.ReadLump(lump);
				txt.Replace("\r", "");
				txt.Split(lines, "\n");
				for (int i = 0; i < lines.Size(); i++)
				{
					String l = lines[i];
					l.StripRight();
					if (l.Length() > 0 && l.Left(2) != "//" && l.Left(1) != "#") offRods.Push(Name(l));
				}
			}
		}
		// ROWS FOUND ONCE A GUN (work order item 8; codereads/LaserSight.md step 4): the list of off-hand guns was walked
		// for the gun in the off hand every tic; the answer for the gun last asked about is kept (it changes only when
		// the gun's class does: the list is read once a session)
		Name c = w.GetClassName();
		if (offAskGot && offAskCls == c) return offAskYes;
		bool yes = false;
		for (int i = 0; i < offRods.Size(); i++) if (offRods[i] == c) { yes = true; break; }
		offAskGot = true; offAskCls = c; offAskYes = yes;
		return yes;
	}
	private transient bool offAskGot, offAskYes;
	private transient Name offAskCls;

	// Which look hand h's beam wears now: low ammo's glitch over the elements over the pulses; plain with Visual Flair on
	// Beam Off (rsqls_beam_flair).
	private int elTic[2], elBits[2];
	private transient Service gbSvc;
	private transient bool gbLooked;
	int LookFor(PlayerInfo p, int h, Weapon w)
	{
		if (!rsqls_beam_flair) return LK_PLAIN;
		if (LowAmmo(p, w)) return LK_GLITCH;
		int el = Elements(p, h);
		if (el)
		{
			// more than one: they take turns every 2 seconds (as RSQ FX Lab: Guns' elements do)
			int n = 0;
			for (int b = 0; b < 4; b++) if (el & (1 << b)) n++;
			int pick = (level.maptime / 70) % n;
			for (int b = 0; b < 4; b++)
			{
				if (!(el & (1 << b))) continue;
				if (pick-- == 0) return LK_FIRE + b;
			}
		}
		return LK_PULSE;
	}

	// GUN BONSAI VR'S ELEMENTS on hand h's gun, asked as RSQ FX Lab: Guns asks (its handler's Element(), source of truth
	// out/fxguns/src zscript/rsqfxg_handler.zs): RSQGB_Service "upgrades" (stringArg "", intArg the hand, objectArg the
	// pawn) answers "Name:level:max:Class:on:Colour|..."; the four element bases (Gun Bonsai 0.10.6
	// ca.ancilla.bonsai/upgrades) learned and switched on make a bitmask: 1 fire (IncendiaryShots), 2 lightning
	// (ShockingInscription), 4 acid (CorrosiveShots), 8 poison (PoisonShots). Asked once a second a hand; without Gun
	// Bonsai VR, 0.
	int Elements(PlayerInfo p, int h)
	{
		if (elTic[h] > 0 && level.maptime - elTic[h] < 35 && level.maptime >= elTic[h]) return elBits[h];
		elTic[h] = max(1, level.maptime);
		elBits[h] = 0;
		if (!gbLooked) { gbLooked = true; gbSvc = RSQLS_Lookup.Find("RSQGB_Service").Next(); }
		if (!gbSvc || !p.mo) return 0;
		String s = gbSvc.GetString("upgrades", "", h, 0, p.mo);
		if (s == "") return 0;
		static const Name EL[] = { 'TFLV_Upgrade_IncendiaryShots', 'TFLV_Upgrade_ShockingInscription',
			'TFLV_Upgrade_CorrosiveShots', 'TFLV_Upgrade_PoisonShots' };
		Array<String> ups;
		s.Split(ups, "|");
		for (int i = 0; i < ups.Size(); i++)
		{
			Array<String> f;
			ups[i].Split(f, ":");
			if (f.Size() < 5 || f[4] != "1" || f[1].ToInt() < 1) continue;
			Name c = f[3];
			for (int b = 0; b < 4; b++) if (c == EL[b]) elBits[h] |= 1 << b;
		}
		return elBits[h];
	}

	// LOW AMMO: 3 shots or fewer left (owner 2026-12-15 15:22), any gun when it is empty. The magazine is read as RSQ Gun
	// Cards reads it (its zscript/rsqgc/card.zs RealMag, MagFrom, NoMag, Loaded, LoadedCap): BD22 VR Reloaded's real
	// magazine (RSQ_Mag_<gun>, with its hand reload on), else a second ammo pile (Brutal Doom keeps the magazine in Ammo2)
	// outside Brutal Doom's no-reloading play; a gun with no magazine counts its one pile.
	static bool LowAmmo(PlayerInfo p, Weapon w)
	{
		if (!w || !w.Ammo1 || !p || !p.mo) return false;
		int loaded = w.Ammo1.Amount, cap = 0;
		bool has = false;
		class<Inventory> mag = "RSQ_Mag_" .. w.GetClassName();
		class<Inventory> lent = "RSQ_Lent_" .. w.GetClassName();
		bool real = false;
		if (mag && lent)
		{
			let rr = RSQLS_CvKeep.Get("rsr_reload", p), ns = RSQLS_CvKeep.Get("rsq_reload_nonstd", p);
			real = rr && rr.GetInt() == 1 && (!ns || ns.GetInt() != 0) && p.PlayInVR && p.mo.OverrideAttackPosDir;
		}
		if (real)
		{
			let d = GetDefaultByType(mag);
			loaded = p.mo.CountInv(mag); cap = d ? d.MaxAmount : 0; has = true;
		}
		else if (w.Ammo2 && w.Ammo2 != w.Ammo1 && !NoMag(p, w))
		{
			loaded = w.Ammo2.Amount; cap = w.Ammo2.MaxAmount; has = true;
		}
		// 3 SHOTS LEFT (owner 2026-12-15 15:22: "the lasser needs to start breaking up / reloading warning with 3 shots
		// left"): the rounds loaded (the magazine, or the gun's one pile when it has none) over what a shot takes
		if (loaded <= 0) return true;
		return loaded / max(1, w.AmmoUse1) <= 3;
	}
	// Brutal Doom's no-reloading play (Gun Cards' NoMag): NoReloading, or IsPlayingAsPurist on any gun but the SSG and the
	// grenade launcher (those keep their magazine)
	static bool NoMag(PlayerInfo p, Weapon w)
	{
		if (Has(p, "NoReloading")) return true;
		if (!Has(p, "IsPlayingAsPurist")) return false;
		for (class<Object> c = w.GetClass(); c; c = c.GetParentClass())
		{
			String cn = c.GetClassName();
			if (cn ~== "SSG" || cn ~== "GrenadeLauncher" || cn ~== "RSQ_Off_SSG" || cn ~== "RSQ_Off_GrenadeLauncher") return false;
		}
		return true;
	}
	static bool Has(PlayerInfo p, Name cn)
	{
		class<Inventory> c = cn;
		return c && p.mo && p.mo.CountInv(c) > 0;
	}

	static void Hide(PlayerInfo p, int h)
	{
		int id = (h == 0) ? LAYER_MAIN : LAYER_OFF;
		if (p.FindPSprite(id)) p.SetPsprite(id, null);
	}
}
