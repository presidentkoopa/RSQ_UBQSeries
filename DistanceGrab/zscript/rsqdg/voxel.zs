// WHICH THINGS ARE DRAWN AS VOXELS OR MODELS (G7).
//
// The glow twin (glow.zs) wears its host's SPRITE. A host drawn as a voxel or a
// model -- BD_VoxelPack's barrels, ammo and guns -- has a sprite too, but what you
// see is the 3D thing, so the twin came out as a thin green card standing in front
// of a solid model. For those hosts the colour flash (tell.zs: the host's own
// translation, which a voxel and a model honour) is the honest cue instead, and the
// carry's turn and the pull's tumble turn the model (SetModelFlag), not the sprite.
//
// There is no engine call that says "this actor draws as a voxel or a model", so it
// is read from the same data the engine reads:
//   - every VOXELDEF lump: `spritframe = "lump"` lines (key = 4-letter sprite +
//     frame letter, sometimes + angle digit), and
//   - every lump in the voxels/ namespace, which the engine maps by its own name
//     (SPRTF or SPRTF0) without a VOXELDEF entry;
//     kept as (SpriteID, frame) pairs, so the per-actor test is two compares;
//   - every MODELDEF lump (2026-12-15): which classes have which sprite frames as a
//     model. See the MODELS part below for how, and for BD22 VR Reloaded's voxels.
class RSQDG_Voxels : StaticEventHandler
{
	private Array<int> sprites;
	private Array<int> frames;
	private transient Map<int, int> pairSeen;		// sprite * 32 + frame + 1, while the tables are built
	private bool built;

	// THE SAME PAIRS AS ONE MASK PER SPRITE (performance, 2026-11-27). Drawn used to walk every pair -- with BD_VoxelPack
	// hundreds -- and it is asked several times a tic while a hand aims at, locks, carries or pulls something (the glow,
	// the colour flash, the carry's turn). masks[sprite] has bit f set for a pair (sprite, frame f) and bit 31 for a pair
	// naming every frame (frame -1). Add only keeps frames 0..28 and sprites above 0, so "a pair with this sprite whose frame
	// is f or -1" is exactly "bit f or bit 31 of masks[sprite]"; a frame past 30 can only match the every-frame bit, as before.
	private Array<int> masks;
	const ALL_FRAMES = 1 << 31;

	// p: the player whose Voxel Options decide BD22 VR Reloaded's voxels (see Lent): the one looking (tell.zs), or
	// the one holding or pulling it (hold.zs, flight.zs, throw.zs), whose user settings every machine reads the same.
	static bool Drawn(Actor a, PlayerInfo p = null)
	{
		if (!a) return false;
		let me = RSQDG_Voxels(StaticEventHandler.Find("RSQDG_Voxels"));
		if (!me) return false;
		if (!me.built) me.Build();
		int s = a.sprite, f = a.frame;
		int m = (s > 0 && s < me.masks.Size()) ? me.masks[s] : 0;
		if (m & ALL_FRAMES) return true;
		if (f >= 0 && f < 31 && (m & (1 << f)) != 0) return true;
		return me.ByModel(a, s, f, p);
	}

	private void BuildMasks()
	{
		masks.Clear();
		int top = 0;
		for (int i = 0; i < sprites.Size(); i++) top = max(top, sprites[i]);
		for (int i = 0; i <= top; i++) masks.Push(0);
		for (int i = 0; i < sprites.Size(); i++)
			masks[sprites[i]] |= (frames[i] < 0) ? ALL_FRAMES : (1 << frames[i]);
	}

	// Built at the first level load, not the first time something is aimed at:
	// a pass over every lump is a hitch, and a load is where a hitch belongs.
	override void WorldLoaded(WorldEvent e) { if (!built) Build(); }

	private void Add(String key)
	{
		// "BAR1A", "bar1a0", "BAR1A1" ...: four letters of sprite, then the frame.
		// Four letters alone ("BAR1") is every frame of that sprite (voxeldef.cpp).
		if (key.Length() < 4) return;
		key = key.MakeUpper();
		int f = -1;
		if (key.Length() >= 5)
		{
			f = key.ByteAt(4) - 65;   // 'A'
			if (f < 0 || f > 28) return;
		}
		int s = Actor.GetSpriteIndex(key.Left(4));
		if (s <= 0) return;
		// seen before (structure lane 2026-12-21: asked of a map; the walk over every one found so far cost 3 of the 29 seconds
		// a start takes on the rig, again on every new map)
		int key2 = s * 32 + f + 1;
		if (pairSeen.CheckKey(key2)) return;
		pairSeen.Insert(key2, 1);
		sprites.Push(s);
		frames.Push(f);
	}

	private void Build()
	{
		built = true;
		// 1. the voxels/ namespace
		int n = Wads.GetNumLumps();
		for (int i = 0; i < n; i++)
			if (Wads.GetLumpNamespace(i) == Wads.ns_voxels)
				Add(Wads.GetLumpName(i));
		// 2. VOXELDEF: the key before each '=' at the start of a statement
		int lump = -1;
		while ((lump = Wads.FindLump("VOXELDEF", lump + 1)) >= 0)
		{
			String txt = Wads.ReadLump(lump);
			Array<String> lines;
			txt.Split(lines, "\n");
			int depth = 0;
			for (int k = 0; k < lines.Size(); k++)
			{
				String ln = lines[k];
				int c = ln.IndexOf("//");
				if (c >= 0) ln = ln.Left(c);
				if (depth == 0)
				{
					int eq = ln.IndexOf("=");
					if (eq > 0)
					{
						// One voxel can serve several sprites: `BAR1A BAR1B = "x"`.
						String keys = ln.Left(eq);
						keys.Replace("\"", " ");
						keys.Replace(",", " ");
						keys.Replace("\t", " ");
						Array<String> parts;
						keys.Split(parts, " ", TOK_SKIPEMPTY);
						for (int q = 0; q < parts.Size(); q++) Add(parts[q]);
					}
				}
				for (int j = 0; j < int(ln.Length()); j++)
				{
					int ch = ln.ByteAt(j);
					if (ch == 123) depth++;          // {
					else if (ch == 125 && depth > 0) depth--;   // }
				}
			}
		}
		pairSeen.Clear();
		BuildMasks();
		IndexModels();
	}

	// ---- MODELS (2026-12-15) ---------------------------------------------------------------------------------------
	//
	// WHY THIS IS NEEDED. BD22 VR Reloaded 3.0.5.4+ draws the BD voxel pack's KVX files as MODELS: its copy of the pack has
	// no VOXELDEF (the KVX live in models/bdvox/), and its RSQ_Voxels (zscript/rsq/voxels.zs) lends a holder class's
	// MODELDEF to each pickup by A_ChangeModel(holder) -- RSV_Weapons, RSV_Ammo, RSV_Health, RSV_Armor, RSV_Keys,
	// RSV_Powerups, RSV_Decorations (the barrel), RSV_Casings; MODELDEF.rsqvox maps 233 frames. The VOXELDEF read above
	// never sees them, so a carried barrel got the sprite treatment: a flat green glow card in front of the 3D barrel, no
	// tip with the wrist, no tumble in the pull.
	//
	// WHAT THE ENGINE DOES (QZD 17.3 r_data/models.cpp FindModelFrame): the model is looked up under the actor's
	// modelData->modelDef when something lent one (A_ChangeModel), otherwise under the actor's OWN class (exact class, no
	// parents), by (sprite, frame); a decoupled-animation actor uses its class's BaseFrame whatever the frame.
	//
	// WHAT SCRIPT CAN READ: none of that. Stock QZD 17.3 exposes no modelData, no hasmodel and no FindModelFrame to
	// ZScript (actor.zs has only A_ChangeModel, SetModelFlag/ClearModelFlag/ResetModelFlags and the animation setters, all
	// writes), and A_ChangeModel must NOT be used to probe: every call rewrites modelData->modelDef
	// (p_actionfunctions.cpp:5484), which wipes BD22 VR's holder and turns the item back into a sprite. So the answer is
	// read from MODELDEF itself, as VOXELDEF is above:
	//   1. its OWN class: any MODELDEF `Model <class>` block with a Frame/FrameIndex line for the actor's sprite and frame
	//      (or a BaseFrame, for a decoupled actor) -- every mod that models its own things;
	//   2. a LENT holder: a lend is known only to the mod that lends, so the one lender in the series is read by its
	//      names. Classes whose name starts with RSV_ are BD22 VR's holders. A holder with a frame of this sprite is lent
	//      to it the way RSQ_Voxels.Apply decides: not to players or monsters, not to an owned item, and only while that
	//      holder's Voxel Options row (rsq_vox_ + the holder's name after RSV_: rsq_vox_decorations) is on -- or, with it
	//      off, to a frame that has no sprite to draw instead (RSQ_Voxels.HasSprite). Then the holder alone decides: the
	//      engine never looks at the own class of an actor with a lent modelDef.
	//      One case is not followed: with a row off, BD22 VR also keeps the voxel on every frame of a CLASS once one of its
	//      things showed a frame with no sprite (FoundGap). Here only that frame reads as a model.
	//
	// COST. BD22 VR's MODELDEF is 4 MB (138,000 Frame lines, mostly HUD guns), too much to parse in script at a level
	// load. So the load only INDEXES it: each `Model <class> { ... }` block found by its braces (3,600 in BD22 VR), its
	// body's place kept per class. A class's frames for ONE sprite are read the first time a thing of that class shows
	// that sprite, by searching that class's blocks for the sprite's name (a handful of lines), and kept. A thing with no
	// MODELDEF block costs one map look-up. Block comments (/* */) are not skipped; no MODELDEF in the series has one.
	private Map<Name, int> mdlCls;		// class name -> 1 + its slot
	private Array<int> slotFirst;		// slot -> its first block + 1 (0: none)
	private Array<int> slotLast;
	private Array<int> slotBase;		// slot -> 0 not looked for, 1 has a BaseFrame, 2 has none
	private Array<int> bLump, bFrom, bTo, bNext;	// one per block: its lump, its body (after { up to }), next block of the class + 1
	private Map<int, int> mdlMask;		// slot * 65536 + sprite -> SEEN | bit f for each frame f the class has a model for
	const SEEN = 1 << 30;
	private Array<int> lendSlot;		// BD22 VR's holders (RSV_*) ...
	private Array<String> lendCVar;		// ... and the Voxel Options row of each
	private Map<int, int> sprHas;		// sprite * 32 + frame -> 1 a sprite exists to draw, 2 none

	private bool ByModel(Actor a, int s, int f, PlayerInfo p)
	{
		if (s <= 0 || slotFirst.Size() == 0) return false;
		int bit = (f >= 0 && f <= 28) ? (1 << f) : 0;
		// 2. a holder BD22 VR lends to this sprite
		if (lendSlot.Size() && !a.player && !a.bIsMonster)
		{
			let inv = Inventory(a);
			if (!inv || !inv.Owner)
			{
				for (int i = 0; i < lendSlot.Size(); i++)
				{
					int hm = Mask(lendSlot[i], s, a);
					if (hm == SEEN) continue;		// not this holder's sprite
					bool on = p ? RSQDG_Reach.Flag(lendCVar[i], p, true) : true;
					if (on || (bit && !HasSprite(a, s, f))) return (hm & bit) != 0;
					break;						// its row is off: not lent, its own class decides
				}
			}
		}
		// 1. its own class
		int slot = mdlCls.GetIfExists(a.GetClassName()) - 1;
		if (slot < 0) return false;
		if (a.bDECOUPLEDANIMATIONS && HasBase(slot)) return true;
		return bit && (Mask(slot, s, a) & bit) != 0;
	}

	// RSQ_Voxels.HasSprite, the same test: a sprite lump of that frame, rotated (SPRTF1) or not (SPRTF0)
	private bool HasSprite(Actor a, int s, int f)
	{
		int key = s * 32 + f;
		int v = sprHas.GetIfExists(key);
		if (v) return v == 1;
		String n = String.Format("%s%c", "" .. a.sprite, 65 + f);
		bool has = TexMan.CheckForTexture(n .. "0", TexMan.Type_Sprite, 0).IsValid()
			|| TexMan.CheckForTexture(n .. "1", TexMan.Type_Sprite, 0).IsValid();
		sprHas.Insert(key, has ? 1 : 2);
		return has;
	}

	// The frames a class has a model for, of one sprite: its blocks searched for the sprite's name where a Frame or
	// FrameIndex line names it. Read once per (class, sprite).
	private int Mask(int slot, int s, Actor a)
	{
		int key = slot * 65536 + s;
		int m = mdlMask.GetIfExists(key);
		if (m & SEEN) return m;
		m = SEEN;
		String spr = "" .. a.sprite;		// SpriteID to string: the sprite's own 4-letter name
		spr = spr.MakeLower();
		int lump = -1;
		String t;
		for (int k = slotFirst[slot] - 1; k >= 0; k = bNext[k] - 1)
		{
			if (bLump[k] != lump) { lump = bLump[k]; t = Text(lump); }
			String body = t.Mid(bFrom[k], bTo[k] - bFrom[k]);	// searched alone: a search of the lump runs on past the block
			int at = 0;
			while ((at = body.IndexOf(spr, at)) >= 0)
			{
				m |= FramesAt(body, at, body.Length());
				at += 4;
			}
		}
		mdlMask.Insert(key, m);
		return m;
	}

	// A lump's text, lowered. The last one is kept when it is small: BD22 VR's holders all live in MODELDEF.rsqvox (60 KB),
	// asked 8 times for each new sprite; a 2 MB lump of HUD guns is read again rather than kept for the session.
	private int keptLump;
	private String keptText;
	const KEEP_BYTES = 262144;
	private String Text(int lump)
	{
		if (lump == keptLump && keptText.Length()) return keptText;
		String t = Wads.ReadLump(lump);
		t = t.MakeLower();
		if (t.Length() <= KEEP_BYTES) { keptLump = lump; keptText = t; }
		return t;
	}

	// `frame[index] <sprite> <frames> ...` with the sprite's name at `at`: the frame letters as bits (models.cpp: each
	// letter A..Z [ \ ] of the token is one frame). 0 when `at` is not the token after a Frame or FrameIndex keyword.
	private static int FramesAt(String t, int at, int to)
	{
		if (at > 0 && !IsGap(t.ByteAt(at - 1))) return 0;		// inside a longer word or a path
		String kw; int i;
		[kw, i] = TokenBack(t, at - 1);
		if (kw != "frame" && kw != "frameindex") return 0;
		if (InComment(t, at)) return 0;
		int j = at;
		while (j < to && !IsGap(t.ByteAt(j))) j++;		// past the sprite
		while (j < to && IsGap(t.ByteAt(j))) j++;
		int bits = 0;
		for (; j < to && !IsGap(t.ByteAt(j)); j++)
		{
			int c = t.ByteAt(j);
			if (c >= 97 && c <= 122) bits |= 1 << (c - 97);		// a..z (the text is lowered)
			else if (c >= 91 && c <= 93) bits |= 1 << (c - 65);	// [ \ ]: frames 26..28
		}
		return bits;
	}

	private bool HasBase(int slot)
	{
		if (slotBase[slot]) return slotBase[slot] == 1;
		slotBase[slot] = 2;
		int lump = -1;
		String t;
		for (int k = slotFirst[slot] - 1; k >= 0; k = bNext[k] - 1)
		{
			if (bLump[k] != lump) { lump = bLump[k]; t = Text(lump); }
			String body = t.Mid(bFrom[k], bTo[k] - bFrom[k]);
			int at = 0;
			while ((at = body.IndexOf("baseframe", at)) >= 0)
			{
				if ((at == 0 || IsGap(body.ByteAt(at - 1))) && !InComment(body, at)) { slotBase[slot] = 1; return true; }
				at += 9;
			}
		}
		return false;
	}

	private static bool IsGap(int c) { return c <= 32 || c == 34 || c == 123 || c == 125 || c == 44 || c == 59; }

	// the token that ends at or before i (quotes and spaces skipped), and the index before it
	private static String, int TokenBack(String t, int i)
	{
		while (i >= 0 && IsGap(t.ByteAt(i))) i--;
		int end = i;
		while (i >= 0 && !IsGap(t.ByteAt(i))) i--;
		return t.Mid(i + 1, end - i), i;
	}

	// after a `//` on the same line (what FScanner skips). Only that line is searched: a search from it runs on to the
	// next `//` anywhere in the lump.
	private static bool InComment(String t, int i)
	{
		int ls = (i > 0) ? t.RightIndexOf("\n", i - 1) + 1 : 0;
		if (i - ls < 2) return false;
		String ln = t.Mid(ls, i - ls);
		return ln.IndexOf("//") >= 0;
	}

	// Every `Model <class> { ... }` block of every MODELDEF lump, by its braces: where its body is, per class.
	private void IndexModels()
	{
		int lump = -1;
		while ((lump = Wads.FindLump("MODELDEF", lump + 1)) >= 0)
		{
			String txt = Wads.ReadLump(lump);
			int len = txt.Length();
			int b = 0;
			while ((b = txt.IndexOf("{", b)) >= 0)
			{
				if (InComment(txt, b)) { b++; continue; }
				int e = txt.IndexOf("}", b + 1);
				if (e < 0) e = len;
				String cls, kw; int i;
				[cls, i] = TokenBack(txt, b - 1);
				[kw, i] = TokenBack(txt, i);
				if (cls.Length() && kw ~== "model") AddBlock(cls, lump, b + 1, e);
				b = e + 1;
			}
		}
	}

	private void AddBlock(String cls, int lump, int from, int to)
	{
		Name cn = cls;
		int slot = mdlCls.GetIfExists(cn) - 1;
		if (slot < 0)
		{
			slot = slotFirst.Size();
			mdlCls.Insert(cn, slot + 1);
			slotFirst.Push(0);
			slotLast.Push(0);
			slotBase.Push(0);
			String up = cls.MakeUpper();
			if (up.Left(4) == "RSV_" && cls.Length() > 4)
			{
				lendSlot.Push(slot);
				String row = cls.Mid(4);
				lendCVar.Push("rsq_vox_" .. row.MakeLower());
			}
		}
		int k = bLump.Size();
		bLump.Push(lump);
		bFrom.Push(from);
		bTo.Push(to);
		bNext.Push(0);
		if (slotLast[slot]) bNext[slotLast[slot] - 1] = k + 1;
		else slotFirst[slot] = k + 1;
		slotLast[slot] = k + 1;
	}
}
