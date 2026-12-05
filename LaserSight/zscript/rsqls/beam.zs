// THE BEAM RIDES THE GUN.
//
// The old beam was a world actor the playsim moved 35 times a second; the headset draws
// the hands and guns 72-90 times a second, so the beam always trailed the gun. This one is
// a PSPRITE LAYER CALLED BY THE GUN ITSELF, so the renderer places it with the controller
// every rendered frame, exactly as it places the gun model:
//
//   - which controller: models.cpp RenderHUDModel, hand = (caller == OffhandWeapon). The
//     caller is the gun in that hand, so a gun moved to the off hand by switchhand, or
//     Brutal Doom Quest's off-hand dual copy, carries its beam there.
//   - how it turns with the gun layer (raised, lowered, kicked by Offset): hw_weapon.cpp
//     adds the CALLER's weapon layer offset to a PSPF_ADDWEAPON layer, and the turn is
//     (x / 4, (y - WEAPONTOP) / -4). The gun's own MODELDEF Offset is the rod's Offset, so
//     both turn about the same point. A gun mirrored by its MODELDEF (Scale -1) turns
//     sideways the other way: the layer's x is set to -2 x the gun's, every tic, from the
//     gun layer's own x and oldx (players' psprites tick in P_PlayerThink, before WorldTick,
//     so they are this tic's).
//   - how it is made: by an item of ours (so its first state's action may set it additive),
//     then handed to the gun by PSprite.Caller -- see RSQLS_BeamLayer in muzzles.zs.
//   - its model: a voxel rod per gun and length (VOXELDEF, tools/gen_beams.py). A voxel is
//     found by sprite frame alone, for any caller (models.cpp FindModelFrameRaw), where a
//     MODELDEF block keyed to a gun class would be a fatal error with that gun's mod absent.
//   - it hides with the gun: a layer called by the off-hand weapon is skipped while the
//     engine steadies the gun in two hands (hw_weapon.cpp), and TickPSprites destroys a
//     layer whose weapon caller is in neither hand.
//
// LAYER IDS (one psprite id holds one caller): 2140 main hand, 1000140 off hand. Checked
// against everything in the load order on 2026-10-27: BD22 VR Reloaded hands out 2100-2131,
// 2200-2210 and 2300-2301 (rsq/hands.zs RSQ_Layers.Taken, scope 2112, M203 2130-2131),
// the QuestSaber 2000051-2000052; Brutal Doom and the rest of the suite use none. The
// off-hand id is above PSP_OFFHANDWEAPON (1000000) so it draws after the off-hand gun.
//
// THE FADE is a translation: the rod's palette indices are distance from the muzzle (1 at
// the muzzle .. 254 at FADE_MAX), and the translation built here maps each index to the
// beam colour times its brightness at that distance for the fade length chosen. Drawn
// additive, black is clear. One rod per length serves every colour and fade.
class RSQLS_Beams : StaticEventHandler
{
	const LAYER_MAIN = 2140;
	const LAYER_OFF = 1000140;
	const TINTS = 32;
	// Laser: PC VR (owner 2026-11-06): the halo rod is drawn on its own layer just after the core.
	const HALO_MAIN = 2141;
	const HALO_OFF = 1000141;
	// The Glow look (the numbers of the 2026-11-06 glow test frames): core colour 60% toward
	// white, x1.5 brightness, quadratic fade to the fade length; halo beam colour x1.0, linear fade.
	const GLOW_WHITE = 0.6;
	const GLOW_CORE = 1.5;
	const GLOW_HALO = 1.0;

	private bool built;
	private Array<String> cname;
	private Array<int> cplace, cmirror, cfirst, ccount;
	private Array<int> rkeys;        // sprite index * 64 + frame, ready-pose frames, per class
	private Array<int> sprIdx;       // the rods' sprite indices
	private Array<int> haloIdx;      // the halo rods' sprite indices (Laser: PC VR)
	private Array<int> setIdx;       // the weapon sets' own rods' sprite indices (sets.zs)
	private Array<int> bwIdx;        // RSQ Brutal Wolf VR's rods' sprite indices (rsqbw.zs)
	private Array<String> fKey;      // Find's answers by class name (a set gun resolved through RSQLS_Sets)
	private Array<int> fVal;
	private State beamState;

	// Translation cache: (colour, fade cm, brightness step) -> id
	private int tKey[TINTS], tFade[TINTS];
	private TranslationID tId[TINTS];
	private int tN, tNext;
	// Laser: PC VR: the same bounded cache for the core and halo translations
	private int cKey[TINTS], cFade[TINTS];
	private TranslationID cId[TINTS];
	private int cN, cNext;
	private int hKey[TINTS], hFade[TINTS];
	private TranslationID hId[TINTS];
	private int hN, hNext;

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
		for (int i = 0; i < RSQLS_HaloSprites.SPRITES.Size(); i++)
			haloIdx.Push(Actor.GetSpriteIndex(RSQLS_HaloSprites.SPRITES[i]));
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

	// The fade: colour rgb, brightness a (0..1, stepped), gone by fadeCm from the muzzle.
	TranslationID Tint(int rgb, double a, double fadeCm)
	{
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

	// Put the beam layer on hand h's gun: placement pi, rod k, tint, following gun layer gp.
	void Show(PlayerInfo p, int h, Weapon w, int ci, PSprite gp, int k, TranslationID tint, bool halo = false)
	{
		int id = halo ? ((h == 0) ? HALO_MAIN : HALO_OFF) : ((h == 0) ? LAYER_MAIN : LAYER_OFF);
		let psp = p.FindPSprite(id);
		if (!psp || psp.Caller != w)
		{
			// MADE by the item, HANDED to the gun: see RSQLS_BeamLayer (muzzles.zs). Setting
			// Caller directly keeps the flags the item's action set -- SetPsprite with a new
			// caller would reset them (p_pspr.cpp GetPSprite).
			if (!beamState || !p.mo) return;
			let holder = p.mo.FindInventory("RSQLS_BeamLayer");
			if (!holder)
			{
				p.mo.GiveInventory("RSQLS_BeamLayer", 1);
				holder = p.mo.FindInventory("RSQLS_BeamLayer");
				if (!holder) return;
			}
			p.SetPsprite(id, beamState, false, holder);
			psp = p.FindPSprite(id);
			if (!psp) return;
			psp.Caller = w;
			psp.firstTic = true;
		}
		int pi = cplace[ci];
		int np = RSQLS_Muzzles.PLACE.Size() / 10;
		int g = pi * RSQLS_Muzzles.NLEN + k;
		int si;
		int ns = NSets();
		if (pi >= np + ns)
		{	// RSQ Brutal Wolf VR's rods (LW..): numbered from their own first sprite; no halo made for them
			int gb = (pi - np - ns) * RSQLS_Muzzles.NLEN + k;
			si = (!halo && gb / 26 < bwIdx.Size()) ? bwIdx[gb / 26] : -1;
		}
		else if (pi >= np)
		{	// a weapon set's own rods (LY..): numbered from their own first sprite; no halo was ever made for them
			int gs = (pi - np) * RSQLS_Muzzles.NLEN + k;
			si = (!halo && gs / 26 < setIdx.Size()) ? setIdx[gs / 26] : -1;
		}
		else si = halo ? ((g / 26 < haloIdx.Size()) ? haloIdx[g / 26] : -1) : sprIdx[g / 26];
		if (si < 0) { if (halo) p.SetPsprite(id, null); return; }
		psp.Sprite = si;
		psp.Frame = g % 26;
		psp.Translation = tint;
		psp.bAddWeapon = true;
		psp.bAddBob = true;
		// The rod's pitch off level is the layer's own turn (tools/gen_beams.py rod_angles)
		psp.y = LayerY(pi);
		psp.oldy = psp.y;
		// A mirrored gun model turns the other way sideways: cancel the gun layer's x twice
		if (cmirror[ci] != 0 && gp) { psp.x = -2 * gp.x; psp.oldx = -2 * gp.oldx; }
		else { psp.x = 0; psp.oldx = 0; }
	}

	static void Hide(PlayerInfo p, int h)
	{
		int id = (h == 0) ? LAYER_MAIN : LAYER_OFF;
		if (p.FindPSprite(id)) p.SetPsprite(id, null);
		HideHalo(p, h);
	}

	// Laser: Quest draws no halo layer: one left over from PC VR goes.
	static void HideHalo(PlayerInfo p, int h)
	{
		int id = (h == 0) ? HALO_MAIN : HALO_OFF;
		if (p.FindPSprite(id)) p.SetPsprite(id, null);
	}

	// ---- Laser: PC VR, core + halo -------------------------------------------------------------
	// The core: today's rod, its colour pushed GLOW_WHITE toward white, brightness a x GLOW_CORE,
	// fading (quadratic: holds bright longer, then goes) over the fade length. The halo: the
	// hollow 8-arm rod around it (tools: gen_halo.py), beam colour, brightness a x GLOW_HALO x
	// ring falloff, linear fade over the fade length. Both caches bounded like Tint().
	TranslationID CoreTint(int rgb, double a, double fadeCm)
	{
		int step = int(clamp(a * GLOW_CORE, 0.0, 1.0) * 32 + 0.5);
		int fc = int(clamp(fadeCm, 10.0, RSQLS_Muzzles.FADE_MAX));
		int key = (rgb & 0xFFFFFF) | (step << 24);
		for (int k = 0; k < cN; k++)
			if (cKey[k] == key && cFade[k] == fc) return cId[k];
		double wf = int(GLOW_WHITE * 16 + 0.5) / 16.0;
		double cr = ((rgb >> 16) & 255) * (1 - wf) + 255 * wf;
		double cg = ((rgb >> 8) & 255) * (1 - wf) + 255 * wf;
		double cb = (rgb & 255) * (1 - wf) + 255 * wf;
		double b0 = step / 32.0;
		Translation t;
		t.colors[0] = Color(255, 0, 0, 0);
		t.colors[255] = Color(255, 0, 0, 0);
		for (int i = 1; i < 255; i++)
		{
			double d = (i - 0.5) / 254.0 * RSQLS_Muzzles.FADE_MAX;
			double u = d / fc;
			double b = (u < 1.0) ? b0 * (1.0 - u * u) : 0.0;
			t.colors[i] = Color(255, int(min(255, cr * b)), int(min(255, cg * b)), int(min(255, cb * b)));
		}
		TranslationID id = t.AddTranslation();
		int slot;
		if (cN < TINTS) slot = cN++;
		else { slot = cNext; cNext = (cNext + 1) % TINTS; }
		cKey[slot] = key; cFade[slot] = fc; cId[slot] = id;
		return id;
	}

	TranslationID HaloTint(int rgb, double a, double fadeCm)
	{
		int step = int(clamp(a * GLOW_HALO, 0.0, 1.0) * 32 + 0.5);
		int fc = int(clamp(fadeCm, 10.0, RSQLS_Muzzles.FADE_MAX));
		int key = (rgb & 0xFFFFFF) | (step << 24);
		for (int k = 0; k < hN; k++)
			if (hKey[k] == key && hFade[k] == fc) return hId[k];
		int cr = (rgb >> 16) & 255, cg = (rgb >> 8) & 255, cb = rgb & 255;
		double b0 = step / 32.0;
		static const double FALL[] = { 1.0, 0.55, 0.28, 0.10 };
		Translation t;
		t.colors[0] = Color(255, 0, 0, 0);
		t.colors[255] = Color(255, 0, 0, 0);
		for (int i = 1; i < 255; i++)
		{
			// halo palette index = 1 + (ring - 1) * DB + distance bin (gen_halo.py)
			int r = (i - 1) / RSQLS_HaloSprites.DB, bin = (i - 1) % RSQLS_HaloSprites.DB;
			if (r >= RSQLS_HaloSprites.RINGS) { t.colors[i] = Color(255, 0, 0, 0); continue; }
			double d = (bin + 0.5) / RSQLS_HaloSprites.DB * RSQLS_Muzzles.FADE_MAX;
			double u = d / fc;
			double b = (u < 1.0) ? b0 * (1.0 - u) * FALL[r] : 0.0;
			t.colors[i] = Color(255, int(cr * b), int(cg * b), int(cb * b));
		}
		TranslationID id = t.AddTranslation();
		int slot;
		if (hN < TINTS) slot = hN++;
		else { slot = hNext; hNext = (hNext + 1) % TINTS; }
		hKey[slot] = key; hFade[slot] = fc; hId[slot] = id;
		return id;
	}

	// The beam with the glow: the core on the beam layer, the halo on the layer after it.
	void ShowGlow(PlayerInfo p, int h, Weapon w, int ci, PSprite gp, int k, int rgb, double a, double fadeCm)
	{
		Show(p, h, w, ci, gp, k, CoreTint(rgb, a, fadeCm));
		Show(p, h, w, ci, gp, k, HaloTint(rgb, a, fadeCm), true);
	}
}
