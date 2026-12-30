// wr_q_shim.zs -- RSQ Wheel: what REMA's engine gave the ring, done in ZScript on stock
// QuestZDoom 17.3. The ring's own code calls these exactly where it called the engine
// (level.AddBillboardPersistent became wr_BB.AddBillboardPersistent, and so on), so the ring
// file stays a near line-for-line copy of REMA's and a fix on one side can be carried across.
//
// THREE PARTS:
//   wr_BB      the billboard system: world quads with yaw/tilt/roll, groups that scale about an
//              origin, text, bars, ray and touch hit tests. Drawn with model actors.
//   wr_Field   REMA's field reflection (read another mod's field by name). Stock ZScript has
//              none, so every read answers "not there" and the compat readers stay quiet.
//   wr_VR      input suppression, the pointing laser, haptics and the raw stick.
//
// WHY ACTORS AND NOT CANVAS TEXTURES. A canvas is the obvious way to paint a card, and REMA's
// wheel had that path (wr_canvas). It does not work here: QZD 17.3's Draw2D skips its viewport
// and its 2D projection whenever a VR mode is on (hw_draw2d.cpp, "In vr mode viewport setting
// ... is already done in FGLRenderer::Flush()"), so a canvas drawn in a headset comes out
// black. Measured on the 17.3 rig: canvas black, camera texture fine. So every billboard is a
// unit quad model (models/wrq/quad.obj) placed, turned and scaled each tic, and text is a strip
// of cells (models/wrq/strip4/8/12/24.obj), one per character, skinned per surface.
//
// EVERYTHING IS THE WAD'S OWN ART (the owner: "wad based fonts and textures, we want it to look
// natural"; WHEEL_WORK_QUEUE.md item 3). Through TEXTURES, by lump name, never copied:
//   cards and the sheet   STBAR's health box, the recessed rounded stone panel   WRPLATE
//   bars, accents         plain stone from the same box                          WRSTONE
//   words                 DoomFont, STCFN033..095, in 9x7 cells                  WRGxxx
//   numbers               the status bar's big numerals, STTNUM0..9 and friends   WRDxxx
// Colour is a palette translation built at run time from each colour, mapping every palette
// entry's brightness onto it -- Doom's own way of colouring fonts -- so the stone keeps its grain
// and a glyph its edge. The brightness of each entry is read from the PLAYPAL actually loaded
// (wr_BB.Lum), so a mapset's own palette colours the same; tools/gen_assets.py writes the
// TEXTURES, the models and Doom 2's table (wr_q_pallum.zs), now only the fallback. A WAD font
// bigger than its cells is drawn fitted, not cropped (wr_BB.FontFits / buildFitted).
//
// GEOMETRY MATCHES REMA's BillboardBasis exactly (g_levellocals.h):
//   face  F = ( cos y,  sin y, 0)          right R = (-sin y, cos y, 0)
//   up    U = (-cos y sin t, -sin y sin t, cos t)    normal N = R x U
//   roll turns R toward U:  R' = R cos r + U sin r,  U' = U cos r - R sin r
// On the actor that is angle = yaw, pitch = -tilt, roll = roll (checked on the rig with an
// asymmetric test texture: upright, unmirrored, roll counter-clockwise).
//
// NETPLAY: these are real actors, so they exist on every machine; the ring builds them from
// players[consoleplayer] exactly as REMA's ring does. Single player is what this is built for.

//==========================================================================
// One billboard.
//==========================================================================
class wr_BBRec play
{
	string  mesh;           // RSQ DISC: BB_MESH: its shape
	bool    bright;         // RSQ DISC: drawn at full light
	double  secR0, secR1, secAt, secSpan;   // RSQ DISC: secR1 > 0: a hand finds only this part of it: from r0 to r1 (of half its width), secSpan degrees round secAt (clockwise from the top)
	int     id;
	Vector3 pos;
	double  w, h, yaw, tilt, roll;
	int     facing, payload, data, flags, group, order;
	color   col, col2;
	double  alpha;
	string  text;
	int     expire;          // maptime it dies at, 0 = never
	int     layer;           // RSQ GL: its step toward the viewer, when set (>= 0) instead of order % 64
	bool    grade;           // RSQ GL: the graded plate, lit in its colour at the top and cool at the bottom (TransGrad)

	// What the parts are showing; rebuilt when payload/data/text/colour change.
	bool    lookDirty;
	Array<Actor> parts;
	// per part: offset in the quad's plane as a fraction of half-size (x right, y up), and its
	// own half-extent as a fraction of the billboard's -- or, for a glyph strip, cell size
	Array<double> pOX, pOY, pSX, pSY;
	Array<int>    pKind;     // 0 quad, 1 glyph strip
	Array<int>    pLab;      // 1: a strip of label words, drawn in labelCol (SetBillboardTextStyle)

	// RSQ (owner 2026-11-24: "maybe some of the words should be color coded because all this white font can be hard to
	// read, since not all rows are the same size"): a data row's words in labelCol and its numbers in col, and every
	// row of one sheet at one letter size (fixCells: the widest row's halves), left-aligned.
	int     fixCells;
	bool    hasLabel;
	color   labelCol;

	// THE BASIS, RESOLVED ONCE A TIC (pick 40 "smoother"; Quest teardown apply/07 8.3). A fixed-facing billboard's
	// centre, half-extents and basis depend only on its own fields, its group and the tic (a group's grow/fold curve
	// is a function of level.maptime), so the first resolve() of a tic is kept here and every later one that tic --
	// the hit tests, then place() -- reads it back unchanged. cDirty: a setter touched pos/size/angles/group since.
	// Camera-facing ones still resolve per call (they turn to the caller's eye, as before).
	bool    cDirty;
	int     cTic, cGver;
	Vector3 cC, cR, cU, cN;
	double  cHW, cHH, cYaw, cTilt, cRoll;

	// 2026-12-12 code read: WHAT place() LAST WROTE, so a fixed-facing billboard nothing touched is not re-placed.
	// place() re-styled, re-coloured and SetOrigin'd (a sector relink) every part of every record every tic, 35 times a
	// second, changed or not. pDirty: a setter really changed pos/size/angles/group, or the parts were rebuilt, since
	// the last place (cDirty cannot say it: resolve() clears that for the hit tests before place() runs).
	bool    pDirty, pDone;
	int     pGver, pLayer;
	double  pS, pAlpha;
	color   pC1, pC2;
}

class wr_BBGroup play
{
	int     id;
	Vector3 origin;
	double  from, to;
	int     startTic, durTics;
	int     ver;             // bumped by every change to origin or scale (the records' basis caches key on it)
	int     sTic;            // groupScale()'s answer for tic sTic, while sOk
	double  sVal;
	bool    sOk;
	double  mul;             // RSQ: a size of the group's own on top of its grow-in (the picked card and its neighbours)
}

class wr_BBQuad : Actor
{
	Default
	{
		+NOINTERACTION
		+NOGRAVITY
		+NOBLOCKMAP
		+DONTSPLASH
		+NOTONAUTOMAP
		+INTERPOLATEANGLES
		+NOTIMEFREEZE
		RenderStyle "Translucent";
		Alpha 1.0;
		Radius 1;
		Height 1;
	}
	States { Spawn: WRBQ A -1; Stop; }
}
class wr_BBStrip : wr_BBQuad {}
class wr_BBShape : wr_BBQuad {}                              // RSQ DISC: a shape of the wheel (MODELDEF says why it has a class)
class wr_BBShapeGlow : wr_BBQuad { Default { +BRIGHT } }
// RSQ GL: a glow quad (BBFL_SHADED), lit the same in a dark room as in a bright one.
class wr_BBGlow : wr_BBQuad { Default { +BRIGHT } }

//==========================================================================
// The host: one EventHandler holding every billboard, registered AFTER wr_Rig so its
// WorldTick (front-to-back) lays the quads out after the ring has moved them this tic.
//==========================================================================
class wr_BB : EventHandler
{
	// REMA's payload / facing / flag numbers (doombase.zs EBillboard*), so call sites keep
	// their meaning.
	enum EPayload
	{
		BB_PANEL = 0, BB_TEXTURE = 1, BB_DIGITS = 2, BB_GLYPH = 3, BB_RING = 4, BB_BAR = 5,
		BB_TEXT = 6, BB_SEGMENT = 7, BB_SEGLCD = 8, BB_SEAM = 9, BB_WG13 = 10,
		BB_SDFPANEL = 11, BB_SDFHEX = 12, BB_SDFSTAR = 13, BB_NEON = 14,
		BB_SKIN = 15,             // RSQ GL: one quad skinned with the texture named in text, coloured like a plate
		BB_MESH = 16            // RSQ DISC: a shape out of models/wrd (SetBillboardMesh) wearing the texture the text names
	}
	enum EFacing { BBF_FIXED = 0, BBF_CAMERAYAW = 1, BBF_CAMERA = 2 }
	enum EFlags
	{
		BBFL_PERSISTENT = 1, BBFL_ATTACHED = 2, BBFL_NODEPTH = 4, BBFL_VIEWLOCKED = 8,
		BBFL_FOLLOWANGLE = 16, BBFL_NOHIT = 32, BBFL_VOID = 64, BBFL_HANDMAIN = 128,
		BBFL_HANDOFF = 256, BBFL_FLIPU = 512, BBFL_STEREO = 1024, BBFL_AGED = 2048, BBFL_STEADY = 4096,
		// RSQ GL: a glow -- drawn AddShaded in the billboard's colour (the texture's grey is its strength, so a
		// soft edge stays soft and a colour change costs no translation)
		BBFL_SHADED = 8192,
		// RSQ Wheel web (2026-11-07): BRIGHT, lit at full strength whatever the room's light; SOLID, drawn in the
		// opaque pass (STYLE_Normal, alpha-tested), so it hides what is behind it whatever the translucent sort does
		BBFL_BRIGHT = 16384,
		BBFL_SOLID = 32768
	}

	const STRIP_CELLS = 24;
	const CELL_ASPECT = 9.0 / 7.0;      // a WRGxxx DoomFont cell is 9 x 7 pixels
	const NUM_ASPECT  = 14.0 / 16.0;    // a WRDxxx status bar numeral cell is 14 x 16
	const LAYER_STEP  = 0.03;           // map units toward the viewer per creation order step

	Map<int, wr_BBRec>   mRecs;
	Array<wr_BBRec>      mList;         // same records, in creation order, for iteration
	Map<int, wr_BBGroup> mGroupMap;     // by id (was the Array mGroups, scanned from inside resolve(): apply/07 8.2a; a new name so an old save's array is not read as a map)
	int mNextId, mNextGid, mOrder;

	//----------------------------------------------------------------------
	static wr_BB Get() { return wr_BB(EventHandler.Find("wr_BB")); }

	private wr_BBRec rec(int id)
	{
		if (id <= 0 || !mRecs.CheckKey(id)) return null;
		return mRecs.Get(id);
	}
	private wr_BBGroup grp(int gid)
	{
		if (gid <= 0 || !mGroupMap.CheckKey(gid)) return null;
		return mGroupMap.Get(gid);
	}

	//======================================================================
	// The REMA API, static, same names and arguments.
	//======================================================================
	static int AddBillboardPersistent(Vector3 pos, double w, double h, double yaw, double tilt, int facing, int payload, int data, color col, int flags = 0, double lifetime = 0, string text = "")
	{
		let b = Get(); if (!b) return 0;
		return b.add(pos, w, h, yaw, tilt, facing, payload, data, col, flags, 0, text);
	}
	static void AddBillboard(Vector3 pos, double w, double h, double yaw, double tilt, int facing, int payload, int data, color col, int flags = 0, double lifetime = 0, string text = "")
	{
		let b = Get(); if (!b) return;
		// A transient billboard: REMA draws it for its lifetime (or one frame at 0). Here it
		// lives that many tics, and at least one so it is ever seen.
		int tics = max(1, int(lifetime * TICRATE + 0.5));
		b.add(pos, w, h, yaw, tilt, facing, payload, data, col, flags | BBFL_NOHIT, level.maptime + tics, text);
	}
	static void UpdateBillboard(int id, int data, color col)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (!r) return;
		if (r.data != data || r.col != col) { r.data = data; r.col = col; r.lookDirty = true; }
	}
	static void SetBillboardTextStyle(int id, int fixCells, bool labels, color labelCol)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (!r) return;
		if (r.fixCells != fixCells || r.hasLabel != labels || r.labelCol != labelCol)
		{ r.fixCells = fixCells; r.hasLabel = labels; r.labelCol = labelCol; r.lookDirty = true; }
	}
	static void SetBillboardText(int id, string text)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (!r) return;
		if (r.text != text) { r.text = text; r.lookDirty = true; }
	}
	// Neon halo, a second gradient colour, a reveal: shader effects with no stand-in here.
	static void SetBillboardGlow(int id, double radius, double strength) {}
	static void SetBillboardGradient(int id, color col2)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (r) r.col2 = col2;
	}
	static void SetBillboardProgress(int id, double t) {}
	// RSQ GL: LAYERING THAT DOES NOT WRAP. A billboard sits LAYER_STEP x (order % 64) toward the viewer, so the
	// 64th quad made lands behind the first. A glow or a box that must sit just behind or in front of one part of
	// a card takes that part's step plus `steps` instead (no wrap between the two); SetBillboardLayer sets it outright.
	static void SetBillboardLayerFrom(int id, int other, int steps)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); let o = b.rec(other); if (!r || !o) return;
		r.layer = max(0, (o.layer >= 0 ? o.layer : o.order % 64) + steps);
	}
	static void SetBillboardLayer(int id, int layer)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (r) r.layer = max(0, layer);
	}
	// RSQ GL: the graded plate on (or off) for a plate billboard.
	static void SetBillboardGrade(int id, bool on)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (!r) return;
		if (r.grade != on) { r.grade = on; r.lookDirty = true; }
	}
	static void SetBillboardMesh(int id, string shape)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (r && r.mesh != shape) { r.mesh = shape; r.lookDirty = true; }
	}
	static void SetBillboardBright(int id)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (r) { r.bright = true; r.lookDirty = true; }
	}
	static void SetBillboardSector(int id, double r0, double r1, double at, double span)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (r) { r.secR0 = r0; r.secR1 = r1; r.secAt = at; r.secSpan = span; }
	}
	// ac right and dn up of its middle: inside the part of it a hand can find
	private static bool inSector(wr_BBRec r, double ac, double dn, double hw)
	{
		if (r.secR1 <= 0) return true;
		dn *= wr_Rig.dStretch();     // (as it is drawn: wr_q_disc.zs dPoint)
		double d = sqrt(ac * ac + dn * dn) / max(hw, 0.0001);
		if (d < r.secR0 || d > r.secR1) return false;
		return r.secSpan >= 360 || abs(Actor.deltaangle(r.secAt, atan2(ac, dn))) <= r.secSpan * 0.5;
	}
	static void SetBillboardFont(int id, int slot) {}

	// Width a single line draws at this height: one cell a character, or with a "halves" font set (JFO) the halves
	// that line takes (buildHalves), trailing spaces not counted.
	static double LineCells(string ln)
	{
		if (AllNumeral(ln) || !wr_Look.WordHalves()) return ln.CodePointCount();
		let b = Get();
		if (!b) return ln.CodePointCount() * 2;
		string pfx = wr_Look.WordPrefix();
		if (!(pfx ~== b.mHalfPfx)) { b.mHalfN.Clear(); b.mHalfPfx = pfx; }
		string up = ln.MakeUpper();
		int n = 0, lastInk = 0;
		for (int i = 0; i < int(up.Length()); i++)
		{
			int ch = up.ByteAt(i);
			int hn = (ch == 32) ? 0 : b.halvesOf(pfx, ch);
			n += max(hn, 1);
			if (hn > 0) lastInk = n;
		}
		return lastInk;
	}
	static double MeasureBillboardText(string text, double height, int fontSlot = 0)
	{
		Array<string> lines;
		text.Split(lines, "\n");
		double widest = 0;
		for (int i = 0; i < lines.Size(); i++) widest = max(widest, LineCells(lines[i]));
		return widest * height * (AllNumeral(text) ? wr_Look.NumAspect() : wr_Look.WordAspect());
	}
	static Vector2 MeasureBillboardTextBlock(string text, double height, int fontSlot = 0)
	{
		Array<string> lines;
		text.Split(lines, "\n");
		double widest = 0;
		for (int i = 0; i < lines.Size(); i++) widest = max(widest, LineCells(lines[i]));
		return (widest * height * (AllNumeral(text) ? wr_Look.NumAspect() : wr_Look.WordAspect()), max(1, lines.Size()) * height);
	}

	static void MoveBillboard(int id, Vector3 pos)
	{
		// (2026-12-12 code read: dirty only on a real change; layout() sends every value every tic)
		let b = Get(); if (!b) return; let r = b.rec(id); if (r && !(r.pos == pos)) { r.pos = pos; r.cDirty = true; r.pDirty = true; }
	}
	static void OrientBillboard(int id, double yaw, double tilt, int facing)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (!r) return;
		if (r.yaw == yaw && r.tilt == tilt && r.facing == facing) return;
		r.yaw = yaw; r.tilt = tilt; r.facing = facing; r.cDirty = true; r.pDirty = true;
	}
	static void RollBillboard(int id, double roll)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (r && r.roll != roll) { r.roll = roll; r.cDirty = true; r.pDirty = true; }
	}
	static void ResizeBillboard(int id, double w, double h)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (!r) return;
		if (r.w == w && r.h == h) return;
		r.w = w; r.h = h; r.cDirty = true; r.pDirty = true;
	}
	static void SetBillboardAlpha(int id, double alpha)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (r) r.alpha = clamp(alpha, 0.0, 1.0);
	}
	static void RemoveBillboard(int id)
	{
		let b = Get(); if (!b) return; b.remove(id);
	}

	static int AddBillboardGroup(Vector3 origin)
	{
		let b = Get(); if (!b) return 0;
		let g = new("wr_BBGroup");
		g.id = ++b.mNextGid; g.origin = origin; g.from = 1; g.to = 1; g.durTics = 0; g.mul = 1;
		b.mGroupMap.Insert(g.id, g);
		return g.id;
	}
	static void SetBillboardGroup(int id, int gid)
	{
		let b = Get(); if (!b) return; let r = b.rec(id); if (r && r.group != gid) { r.group = gid; r.cDirty = true; r.pDirty = true; }
	}
	static void SetBillboardGroupScale(int gid, double scale)
	{
		let b = Get(); if (!b) return; let g = b.grp(gid); if (!g) return;
		g.from = scale; g.to = scale; g.durTics = 0; g.ver++; g.sOk = false;
	}
	static void AnimateBillboardGroup(int gid, double from, double to, int tics)
	{
		let b = Get(); if (!b) return; let g = b.grp(gid); if (!g) return;
		g.from = from; g.to = to; g.startTic = level.maptime; g.durTics = max(0, tics); g.ver++; g.sOk = false;
	}
	static void SetBillboardGroupMul(int gid, double mul)
	{
		let b = Get(); if (!b) return; let g = b.grp(gid); if (!g) return;
		if (abs(g.mul - mul) < 0.001) return;
		g.mul = mul; g.ver++; g.sOk = false;
	}
	static void SetBillboardGroupOrigin(int gid, Vector3 origin)
	{
		let b = Get(); if (!b) return; let g = b.grp(gid); if (g) { g.origin = origin; g.ver++; }
	}
	static void RemoveBillboardGroup(int gid)
	{
		let b = Get(); if (!b) return;
		if (gid > 0 && b.mGroupMap.CheckKey(gid)) b.mGroupMap.Remove(gid);
	}

	// Ray versus billboard: the nearest hittable one the ray crosses, and where (u left to
	// right, v top to bottom) -- REMA's AimBillboard, same rules.
	static int, Vector2 AimBillboard(Vector3 start, Vector3 dir, double maxDist = 0)
	{
		int id; Vector2 uv; double t;
		[id, uv, t] = AimBillboardT(start, dir, maxDist);
		return id, uv;
	}

	// The same, with how far along the ray the hit is (0 on a miss). RSQ's own, for the beams.
	static int, Vector2, double AimBillboardT(Vector3 start, Vector3 dir, double maxDist = 0)
	{
		let b = Get(); if (!b) return 0, (0, 0), 0;
		double dl = dir.Length();
		if (dl <= 0) return 0, (0, 0), 0;
		dir /= dl;
		int best = 0; double bestT = maxDist > 0 ? maxDist : 1e30; Vector2 bestUV = (0, 0);
		for (int i = 0; i < b.mList.Size(); i++)
		{
			let r = b.mList[i];
			if (!b.hittable(r)) continue;
			Vector3 c, vR, vU, vN; double hw, hh;
			[c, hw, hh] = b.resolve(r, start);
			vR = b.mR; vU = b.mU; vN = b.mN;
			double den = vN dot dir;
			if (abs(den) < 1e-9) continue;
			double t = (vN dot (c - start)) / den;
			if (t <= 0 || t >= bestT) continue;
			Vector3 rel = (start + dir * t) - c;
			double ac = rel dot vR, dn = rel dot vU;
			if (abs(ac) > hw || abs(dn) > hh) continue; if (!inSector(r, ac, dn, hw)) continue;
			bestT = t; best = r.id;
			bestUV = ((ac + hw) / (hw * 2), (hh - dn) / (hh * 2));
		}
		return best, bestUV, best ? bestT : 0;
	}

	// Point versus billboard: the nearest whose face the point is within maxRange of and inside
	// the bounds of -- REMA's TouchBillboard.
	static int, Vector2, double TouchBillboard(Vector3 point, double maxRange = 0)
	{
		let b = Get(); if (!b) return 0, (0, 0), 0;
		int best = 0; double bestD = maxRange > 0 ? maxRange : 1e30; Vector2 bestUV = (0, 0);
		for (int i = 0; i < b.mList.Size(); i++)
		{
			let r = b.mList[i];
			if (!b.hittable(r)) continue;
			Vector3 c; double hw, hh;
			[c, hw, hh] = b.resolve(r, point);
			Vector3 vR = b.mR, vU = b.mU, vN = b.mN;
			Vector3 rel = point - c;
			double d = abs(rel dot vN);
			if (d > bestD) continue;
			double ac = rel dot vR, dn = rel dot vU;
			if (abs(ac) > hw || abs(dn) > hh) continue; if (!inSector(r, ac, dn, hw)) continue;
			bestD = d; best = r.id;
			bestUV = ((ac + hw) / (hw * 2), (hh - dn) / (hh * 2));
		}
		return best, bestUV, best ? bestD : 0;
	}

	//======================================================================
	// Implementation
	//======================================================================
	private int add(Vector3 pos, double w, double h, double yaw, double tilt, int facing, int payload, int data, color col, int flags, int expire, string text)
	{
		let r = new("wr_BBRec");
		r.id = ++mNextId;
		r.pos = pos; r.w = w; r.h = h; r.yaw = yaw; r.tilt = tilt; r.roll = 0;
		r.facing = facing; r.payload = payload; r.data = data; r.col = col; r.col2 = col;
		r.flags = flags; r.text = text; r.alpha = 1.0; r.expire = expire;
		r.order = ++mOrder;
		r.layer = -1;
		r.lookDirty = true;
		r.cDirty = true;
		r.pDirty = true;
		mRecs.Insert(r.id, r);
		mList.Push(r);
		return r.id;
	}

	private void remove(int id)
	{
		let r = rec(id);
		if (!r) return;
		clearParts(r);
		mRecs.Remove(id);
		int i = mList.Find(r);
		if (i < mList.Size()) mList.Delete(i);
	}

	private void clearParts(wr_BBRec r)
	{
		for (int i = 0; i < r.parts.Size(); i++) if (r.parts[i]) r.parts[i].Destroy();
		r.parts.Clear(); r.pOX.Clear(); r.pOY.Clear(); r.pSX.Clear(); r.pSY.Clear(); r.pKind.Clear(); r.pLab.Clear();
	}

	private bool hittable(wr_BBRec r)
	{
		if (r.flags & BBFL_NOHIT) return false;
		if (r.group && groupScale(r.group) <= 0) return false;
		return true;
	}

	// The group's scale this tic. REMA's curves: growth eases out with a slight overshoot,
	// collapse eases in (g_levellocals.h BillboardGroupScale), evaluated at tic rate here.
	double groupScale(int gid, Vector3 o = (0, 0, 0))
	{
		let g = grp(gid);
		if (!g) return 1.0;
		if (g.sOk && g.sTic == level.maptime) return g.sVal;   // once a tic (a pure function of the group and the tic)
		double v = groupScaleAt(g) * g.mul;
		g.sTic = level.maptime; g.sVal = v; g.sOk = true;
		return v;
	}
	private double groupScaleAt(wr_BBGroup g)
	{
		if (g.durTics <= 0) return g.to;
		double t = (level.maptime - g.startTic) / double(g.durTics);
		if (t <= 0) return g.from;
		if (t >= 1) return g.to;
		double e;
		if (g.to >= g.from) { double c = 0.6, u = t - 1; e = 1 + (c + 1) * u * u * u + c * u * u; }
		else e = t * t;
		double s = g.from + (g.to - g.from) * e;
		return s > 0 ? s : 0;
	}

	// The basis of the last resolve(): its right, up and normal.
	Vector3 mR, mU, mN;

	// Where a billboard is and how it is turned, seen from `eye` (camera-facing ones turn to
	// it). Returns centre and half-extents and leaves the basis in mR/mU/mN.
	private Vector3, double, double resolve(wr_BBRec r, Vector3 eye)
	{
		bool fixed = r.facing != BBF_CAMERAYAW && r.facing != BBF_CAMERA;
		int gver = 0;
		if (r.group) { let g0 = grp(r.group); gver = g0 ? g0.ver : -1; }
		if (fixed && !r.cDirty && r.cTic == level.maptime && r.cGver == gver)
		{
			mR = r.cR; mU = r.cU; mN = r.cN;
			mYaw = r.cYaw; mTilt = r.cTilt; mRoll = r.cRoll;
			return r.cC, r.cHW, r.cHH;
		}
		Vector3 c = r.pos;
		double s = 1.0;
		if (r.group)
		{
			let g = grp(r.group);
			if (g)
			{
				s = groupScale(r.group);
				c = g.origin + (r.pos - g.origin) * s;
			}
		}
		double useYaw = r.yaw, useTilt = r.tilt, useRoll = r.roll;
		if (r.facing == BBF_CAMERAYAW || r.facing == BBF_CAMERA)
		{
			Vector3 d = eye - c;
			useYaw = atan2(d.y, d.x);
			if (r.facing == BBF_CAMERA) useTilt = atan2(d.z, d.xy.Length());
		}
		double cy = cos(useYaw), sy = sin(useYaw), ct = cos(useTilt), st = sin(useTilt);
		Vector3 bR = (-sy, cy, 0);
		Vector3 bU = (-cy * st, -sy * st, ct);
		if (useRoll != 0)
		{
			double cr = cos(useRoll), sr = sin(useRoll);
			Vector3 r0 = bR, u0 = bU;
			bR = r0 * cr + u0 * sr;
			bU = u0 * cr - r0 * sr;
		}
		mR = bR; mU = bU; mN = bR cross bU;
		mYaw = useYaw; mTilt = useTilt; mRoll = useRoll;
		double g = max(s, 0.01);
		double hw = r.w * 0.5 * g, hh = r.h * 0.5 * g;
		if (fixed)
		{
			r.cC = c; r.cHW = hw; r.cHH = hh; r.cR = bR; r.cU = bU; r.cN = mN;
			r.cYaw = useYaw; r.cTilt = useTilt; r.cRoll = useRoll;
			r.cTic = level.maptime; r.cGver = gver; r.cDirty = false;
		}
		return c, hw, hh;
	}
	double mYaw, mTilt, mRoll;

	//----------------------------------------------------------------------
	// Building what a billboard shows.
	//----------------------------------------------------------------------
	private Actor newPart(wr_BBRec r, class<Actor> cls, double ox, double oy, double sx, double sy, int kind)
	{
		let a = wr_Shared.Make(cls, r.pos);
		if (!a) return null;
		r.parts.Push(a); r.pOX.Push(ox); r.pOY.Push(oy); r.pSX.Push(sx); r.pSY.Push(sy); r.pKind.Push(kind); r.pLab.Push(0);
		if (r.bright) a.bBright = true;   // RSQ DISC
		return a;
	}

	// Turn a quad actor so its face normal is n and its width runs along w (both unit). The
	// basis above inverted: N = (cy ct, sy ct, st), so yaw and tilt come from n, and roll is
	// whatever turns R onto w.
	static void OrientQuad(Actor a, Vector3 n, Vector3 w)
	{
		double yaw = atan2(n.y, n.x), tilt = asin(clamp(n.z, -1.0, 1.0));
		double cy = cos(yaw), sy = sin(yaw), ct = cos(tilt), st = sin(tilt);
		Vector3 bR = (-sy, cy, 0), bU = (-cy * st, -sy * st, ct);
		a.angle = yaw;
		a.pitch = -tilt;
		a.roll = atan2(w dot bU, w dot bR);
	}

	// COLOUR THE DOOM WAY: a palette translation that maps each palette entry's brightness onto
	// the wanted colour (TRNSLATE's %[0,0,0]:[r,g,b] ramp, built at run time), so a WAD graphic
	// keeps its own shading -- the stone's grain, a glyph's edge -- and only its hue changes.
	// Doom colours its fonts the same way. One translation per colour, kept for the session.
	Map<int, int>         mTransAt;     // packed colour -> index into mTransId (was a linear scan per part per tic: 8.2b)
	Array<TranslationID>  mTransId;

	// RSQ (owner 2026-11-18: "why does my wheel have garbled text when i load any other mapset?"): THE LOADED
	// PALETTE'S BRIGHTNESS. A translation works on palette indices, and so does a truecolour PNG under one: the
	// engine first turns each pixel into the nearest entry of the palette in play (FImageSource::CopyTranslatedPixels),
	// then the translation maps that entry. The brightness table was baked from Doom 2's PLAYPAL (wr_q_pallum.zs), so
	// with a mapset's own PLAYPAL the entries no longer meant the brightness the table said: glyphs and plates came
	// out as noise (rig, a shuffled PLAYPAL). It is read here from the PLAYPAL the engine loaded (the last one, as
	// v_palette.cpp reads it); the baked table is only the fallback when that lump cannot be read.
	transient int  mLum[256];
	transient bool mLumBuilt;

	int Lum(int k)
	{
		if (!mLumBuilt)
		{
			mLumBuilt = true;
			int lump = Wads.CheckNumForName("PLAYPAL", Wads.ns_global);
			string pal = lump >= 0 ? Wads.ReadLump(lump) : "";
			bool ok = pal.Length() >= 768;
			for (int i = 0; i < 256; i++)
			{
				if (ok) mLum[i] = int(0.299 * pal.ByteAt(i * 3) + 0.587 * pal.ByteAt(i * 3 + 1) + 0.114 * pal.ByteAt(i * 3 + 2) + 0.5);
				else mLum[i] = wr_PalLum.LUM[i];
			}
			let dbg = RSQWR_CvKeep.Find('wr_debug');
			if (dbg && dbg.GetBool())
			{
				int same = 0;
				for (int i = 0; i < 256; i++) if (mLum[i] == wr_PalLum.LUM[i]) same++;
				Console.Printf("RSQ Wheel palette: %s (lump %d, %d bytes); %d of 256 entries as bright as Doom 2's",
					ok ? "brightness read from the loaded PLAYPAL" : "PLAYPAL unreadable, Doom 2's table", lump, pal.Length(), same);
			}
		}
		return mLum[clamp(k, 0, 255)];
	}

	TranslationID TransFor(color c)
	{
		int key = (c.r << 16) | (c.g << 8) | c.b;
		if (mTransAt.CheckKey(key)) return mTransId[mTransAt.Get(key)];
		Translation t;
		for (int k = 0; k < 256; k++)
		{
			// brightness 0..1, lifted so a mid-grey stone reads as the colour rather than as
			// its shadow (the status bar's stone sits around 60-90 of 255), plus a little of the
			// stone's own grey so a dark card colour still shows the grain instead of going flat
			double l = Lum(k) / 255.0;
			double v = min(1.0, l * 2.2);
			double g = min(255.0, l * 255.0 * 0.45);
			t.colors[k] = color(255, int(min(255.0, c.r * v + g)), int(min(255.0, c.g * v + g)), int(min(255.0, c.b * v + g)));
		}
		t.colors[0] = color(0, 0, 0, 0);   // index 0 is a patch's transparency; it must stay clear
		TranslationID id = t.AddTranslation();
		mTransAt.Insert(key, mTransId.Size());
		mTransId.Push(id);
		return id;
	}

	void Tint(Actor a, color c, double alpha, bool recolour)
	{
		a.A_SetRenderStyle(alpha, STYLE_Translucent);
		if (recolour) a.Translation = TransFor(wr_Look.Col(c));   // the palette in force (wr_q_look.zs)
	}

	// RSQ GL: THE GRADED PLATE'S COLOUR. TransFor's ramp for the lit part of the plate, sliding into a cool dark
	// blue as the plate's own grey falls toward its shaded bottom (WREPLATG / WRPLATG are graded top to bottom),
	// so one translation gives a card lit warm from the top in its colour and cool toward the bottom (mock-up C).
	// One per colour, kept for the session, like TransFor's.
	const COOL_R = 16; const COOL_G = 28; const COOL_B = 60;
	Map<int, int>         mGradAt;
	Array<TranslationID>  mGradId;
	TranslationID TransGrad(color c)
	{
		int key = (c.r << 16) | (c.g << 8) | c.b;
		if (mGradAt.CheckKey(key)) return mGradId[mGradAt.Get(key)];
		Translation t;
		for (int k = 0; k < 256; k++)
		{
			double l = Lum(k) / 255.0;
			double v = min(1.0, l * 2.2);
			double g = min(255.0, l * 255.0 * 0.45);
			double u = clamp((l - 0.10) / 0.42, 0.0, 1.0);
			u = u * u * (3 - 2 * u);
			double r0 = min(255.0, c.r * v + g), g0 = min(255.0, c.g * v + g), b0 = min(255.0, c.b * v + g);
			t.colors[k] = color(255, int(COOL_R + (r0 - COOL_R) * u), int(COOL_G + (g0 - COOL_G) * u), int(COOL_B + (b0 - COOL_B) * u));
		}
		t.colors[0] = color(0, 0, 0, 0);
		TranslationID id = t.AddTranslation();
		mGradAt.Insert(key, mGradId.Size());
		mGradId.Push(id);
		return id;
	}

	private void setSkin(Actor a, string tex)
	{
		a.A_ChangeModel(wr_Shared.Wears(a), 0, "", "", 0, "", tex);
	}

	// RSQ (owner 2026-11-18): WAD FONTS AT ANY SIZE. The DoomFont-based font sets (StatusBar, SmallGold, SmallGrey,
	// DoomFont, Ermac's words, JFO's stand-ins) draw the WAD's own lumps (STCFN, STTNUM, STYSNUM, STGNUM) through
	// fixed TEXTURES cells sized for Doom 2's (WRG 9x7, WRD 14x16 ...). A mapset whose font is bigger had its glyphs
	// CROPPED to the cell's corner: blocks, not letters (rig: STCFN / STTNUM at twice Doom 2's size). So the cells a
	// font set names are read back from the TEXTURES lumps once (which lump each cell shows, where, in what box),
	// and when the loaded lumps no longer fit their cells (by more than Doom 2's own 1-pixel descenders), that font
	// set's text is drawn FITTED instead: each glyph its own quad, the whole lump, laid out at the lump's own size
	// and scaled into the box like any text. Fonts that still fit, and the Wheel's own PNG fonts, are untouched.
	transient Map<string, int> mCellAt;       // cell name (upper case) -> index into the arrays below
	transient Array<string>    mCellPatch;    // the first patch the cell shows ("" none)
	transient Array<int>       mCellW, mCellH, mCellOX, mCellOY;
	transient Map<string, int> mCellsRead;    // prefixes already read
	transient Map<string, int> mFontFit;      // prefix (+ "/H" for halves) -> 1 fits its cells, 2 drawn fitted

	private void readCells(string pfx)
	{
		string up = pfx; up.MakeUpper();
		if (mCellsRead.CheckKey(up)) return;
		mCellsRead.Insert(up, 1);
		string key = String.Format("Graphic \"%s", pfx);
		int lump = -1;
		while ((lump = Wads.FindLump("TEXTURES", lump + 1)) != -1)
		{
			string txt = Wads.ReadLump(lump);
			int at = txt.IndexOf(key);
			while (at >= 0)
			{
				int eol = txt.IndexOf("\n", at);
				if (eol < 0) eol = txt.Length();
				string ln = txt.Mid(at, eol - at);
				ln.Replace("\"", " "); ln.Replace(",", " "); ln.Replace("{", " "); ln.Replace("}", " ");
				ln.Replace("\t", " "); ln.Replace("\r", " ");
				Array<string> t;
				ln.Split(t, " ", TOK_SKIPEMPTY);
				if (t.Size() >= 4)
				{
					string nm = t[1]; nm.MakeUpper();
					bool hasPatch = t.Size() >= 8 && t[4] ~== "Patch";
					int i;
					if (mCellAt.CheckKey(nm)) i = mCellAt.Get(nm);   // a later lump's cell wins, as it does in the engine
					else
					{
						i = mCellPatch.Size();
						mCellAt.Insert(nm, i);
						mCellPatch.Push(""); mCellW.Push(0); mCellH.Push(0); mCellOX.Push(0); mCellOY.Push(0);
					}
					mCellPatch[i] = hasPatch ? t[5] : "";
					mCellW[i] = t[2].ToInt(); mCellH[i] = t[3].ToInt();
					mCellOX[i] = hasPatch ? t[6].ToInt() : 0; mCellOY[i] = hasPatch ? t[7].ToInt() : 0;
				}
				at = txt.IndexOf(key, eol);
			}
		}
	}

	private int cellIndex(string cell)
	{
		string nm = cell; nm.MakeUpper();
		return mCellAt.CheckKey(nm) ? mCellAt.Get(nm) : -1;
	}

	// Do the loaded lumps fit the cells of this font set? One answer per prefix for the session.
	bool FontFits(string pfx, bool halves)
	{
		string key = String.Format("%s%s", pfx, halves ? "/H" : ""); key.MakeUpper();
		if (mFontFit.CheckKey(key)) return mFontFit.Get(key) == 1;
		readCells(pfx);
		static const string L[] = { "a", "b", "c" };
		bool fits = true;
		string why = "";
		for (int ch = 33; ch <= 95 && fits; ch++)
		{
			int n = 1;
			string cell = String.Format("%s%03d", pfx, ch);
			if (halves)
			{
				n = 0;
				for (int k = 0; k < 3; k++) if (cellIndex(String.Format("%s%03d%s", pfx, ch, L[k])) >= 0) n = k + 1;
				if (n == 0) continue;
				cell = String.Format("%s%03da", pfx, ch);
			}
			int i = cellIndex(cell);
			if (i < 0 || mCellPatch[i] == "") continue;
			// the Wheel's own art (WR..., e.g. the Score digits, trimmed to their cells on purpose) is not a WAD's
			if (mCellPatch[i].Left(2) ~== "WR") continue;
			TextureID t = TexMan.CheckForTexture(mCellPatch[i], TexMan.Type_Any);
			if (!t.IsValid()) continue;
			int pw, ph;
			[pw, ph] = TexMan.GetSize(t);
			int cw = mCellW[i] * n, chh = mCellH[i], ox = mCellOX[i], oy = mCellOY[i];
			// what the cell cuts off, either side. Doom 2's own $, @ and Q are a pixel taller than the 7-pixel DoomFont
			// cell, and the Score digits are trimmed a few pixels to centre them (both by design): up to a pixel or 15% of
			// the cell is still the cell's font
			int overX = max(0, -ox) + max(0, ox + pw - cw), overY = max(0, -oy) + max(0, oy + ph - chh);
			if (overX > max(1.0, cw * 0.15) || overY > max(1.0, chh * 0.15))
			{
				fits = false;
				why = String.Format(": %s is %dx%d, its cell %s %dx%d at %d,%d", mCellPatch[i], pw, ph, cell, cw, chh, ox, oy);
			}
		}
		mFontFit.Insert(key, fits ? 1 : 2);
		let dbg = RSQWR_CvKeep.Find('wr_debug');
		if (dbg && dbg.GetBool())
			Console.Printf("RSQ Wheel font %s%s: %s%s", pfx, halves ? " (halves)" : "", fits ? "the lumps fit its cells" : "drawn fitted", why);
		return fits;
	}

	// The text with each glyph its own quad: the whole lump each cell shows (a halves font: its first half's,
	// which is the whole glyph), at the lumps' own sizes, a pixel of the tallest's seventh between letters as
	// DoomFont's cells leave, tops aligned, every line centred and the block fitted into the box.
	private void buildFitted(wr_BBRec r, string text, string pfx, bool halves)
	{
		Array<string> lines;
		text.Split(lines, "\n");
		int n = lines.Size();
		if (n == 0) return;
		Array<string> gTex;
		Array<int> gW, gH, gLine;
		int rowH = 1;
		for (int li = 0; li < n; li++)
		{
			string ln = lines[li];
			int len = ln.Length();
			for (int k = 0; k < len; k++)
			{
				int ch = ln.ByteAt(k);
				string g = "";
				int pw = 0, ph = 0;
				if (ch >= 33 && ch <= 95)
				{
					int ci = cellIndex(String.Format(halves ? "%s%03da" : "%s%03d", pfx, ch));
					if (ci >= 0) g = mCellPatch[ci];
					if (g != "")
					{
						TextureID t = TexMan.CheckForTexture(g, TexMan.Type_Any);
						if (t.IsValid()) { [pw, ph] = TexMan.GetSize(t); }
						if (pw <= 0 || ph <= 0) g = "";
					}
				}
				gTex.Push(g); gW.Push(pw); gH.Push(ph); gLine.Push(li);
				if (g != "") rowH = max(rowH, ph);
			}
		}
		double gap = rowH / 7.0, space = rowH * 4.0 / 7.0;
		Array<double> lineW;
		for (int li = 0; li < n; li++) lineW.Push(0);
		for (int i = 0; i < gTex.Size(); i++) lineW[gLine[i]] += (gTex[i] == "") ? space : gW[i] + gap;
		double widest = 1;
		for (int li = 0; li < n; li++) { lineW[li] = max(0.0, lineW[li] - gap); widest = max(widest, lineW[li]); }
		double asp = r.w / max(r.h, 0.001);
		double u = min(1.0 / (n * rowH), asp / widest);   // box heights per pixel
		double ux = u / asp;                               // box widths per pixel
		double x = 0;
		int cur = -1;
		for (int i = 0; i < gTex.Size(); i++)
		{
			int li = gLine[i];
			if (li != cur) { cur = li; x = -lineW[li] * 0.5; }
			if (gTex[i] == "") { x += space; continue; }
			double top = n * rowH * 0.5 - li * rowH;
			let a = newPart(r, "wr_BBQuad", (x + gW[i] * 0.5) * ux * 2.0, (top - gH[i] * 0.5) * u * 2.0, gW[i] * ux, gH[i] * u, 0);
			if (a) setSkin(a, gTex[i]);
			x += gW[i] + gap;
		}
	}

	// Text: the string fitted into the box the way REMA's bitmap glyphs are (centred, scaled to
	// whichever of width or height runs out first), one strip of 24 cells per line or part line.
	// Numbers -- the ammo count, a percentage -- in the status bar's own numerals, as Doom draws
	// them; anything with a letter in it in DoomFont.
	static bool AllNumeral(string t)
	{
		int n = t.Length();   // (int: Length() is unsigned, and the compare below warned on every compile)
		if (n == 0) return false;
		for (int i = 0; i < n; i++)
		{
			int c = t.ByteAt(i);
			if (!((c >= 48 && c <= 57) || c == 37 || c == 45)) return false;
		}
		return true;
	}

	// RSQ (owner 2026-11-06: "the nice font", JFO; "some of the kerning is off"): WORDS IN HALF CELLS. A font set
	// marked "halves" (WRFONTS) draws each character as the halves it has -- <pfx><code>a, b, c, as many as exist
	// (tools/gen_jfo.py: a JFO glyph two, a narrow one (I :) one, a DoomFont stand-in one to three) -- and a space as
	// one blank half, so a name is spaced by its letters' own widths, as Gun Cards lays JFO out, instead of one fixed
	// cell a letter. Each half is one surface of a strip, as a cell was. The halves a code has are looked up once.
	Map<int, int> mHalfN;
	int halvesOf(string pfx, int ch)
	{
		// RSQ (11-09): a code no font set has cells for (a byte of a UTF-8 letter, { | } ~) is one BLANK half. It was
		// "1", which made buildHalves skin the half with a cell name that does not exist (a missing texture).
		if (ch < 33 || ch > 95) return 0;
		int key = ch;
		if (mHalfN.CheckKey(key)) return mHalfN.Get(key);
		int n = 0;
		static const string L[] = { "a", "b", "c" };
		for (int k = 0; k < 3; k++)
			if (TexMan.CheckForTexture(String.Format("%s%03d%s", pfx, ch, L[k]), TexMan.Type_Any).IsValid()) n = k + 1;
		mHalfN.Insert(key, n);
		return n;
	}
	string mHalfPfx;

	private void buildHalves(wr_BBRec r, string text, string pfx, double aspect)
	{
		if (!(pfx ~== mHalfPfx)) { mHalfN.Clear(); mHalfPfx = pfx; }
		static const string L[] = { "a", "b", "c" };
		string blank = String.Format("%sBLNK", pfx);
		Array<string> lines;
		text.Split(lines, "\n");
		if (lines.Size() == 0) return;
		// every line as its run of half cells (texture names; "" a blank half)
		Array<string> cells;
		Array<int> cellLab;   // per cell: 1 in a label word (no digit, %, / or ?), 0 in a number
		Array<int> lineStart, lineLen;
		int widest = 1;
		for (int li = 0; li < lines.Size(); li++)
		{
			string ln = lines[li];
			lineStart.Push(cells.Size());
			int len = ln.Length();
			int wordLab = 1;
			for (int i = 0; i < len; i++)
			{
				int ch = ln.ByteAt(i);
				if (ch != 32 && (i == 0 || ln.ByteAt(i - 1) == 32))
				{
					wordLab = 1;
					for (int j = i; j < len && ln.ByteAt(j) != 32; j++)
					{
						int cj = ln.ByteAt(j);
						if ((cj >= 48 && cj <= 57) || cj == 37 || cj == 47 || cj == 63) { wordLab = 0; break; }
					}
				}
				int hn = (ch == 32) ? 0 : halvesOf(pfx, ch);
				// a space takes the label colour of the word after it, so a strip breaks only where the colour does
				if (hn <= 0) { cells.Push(""); cellLab.Push(-1); continue; }
				for (int k = 0; k < hn; k++) { cells.Push(String.Format("%s%03d%s", pfx, ch, L[k])); cellLab.Push(wordLab); }
			}
			// trailing blanks do not count toward the width (a centred name stays centred)
			int e = cells.Size();
			while (e > lineStart[li] && cells[e - 1] == "") e--;
			lineLen.Push(e - lineStart[li]);
			widest = max(widest, lineLen[li]);
		}
		int n = lines.Size();
		if (r.fixCells > widest) widest = r.fixCells;
		double cellH = min(1.0 / n, (r.w / max(r.h, 0.001)) / (widest * aspect));
		double cellW = cellH * aspect * (r.h / max(r.w, 0.001));
		// blanks take the colour of the cell before them (a strip breaks only where the ink's colour does)
		for (int i = 0; i < cellLab.Size(); i++) if (cellLab[i] < 0) cellLab[i] = i > 0 ? cellLab[i - 1] : 1;
		for (int li = 0; li < n; li++)
		{
			int len = lineLen[li], at = lineStart[li];
			double rowY = (n - 1) * 0.5 - li;
			double x0 = r.fixCells > 0 ? -widest * cellW * 0.5 : -len * cellW * 0.5;
			int k0 = 0;
			while (k0 < len)
			{
				int need = min(STRIP_CELLS, len - k0);
				if (r.hasLabel)
					for (int q = 1; q < need; q++)
						if (cellLab[at + k0 + q] != cellLab[at + k0]) { need = q; break; }
				int lab = (r.hasLabel && cellLab[at + k0] == 1) ? 1 : 0;
				let a = newPart(r, "wr_BBStrip", (x0 + k0 * cellW) * 2.0, rowY * cellH * 2.0, cellW * 2.0, cellH * 2.0, 1);
				int k0was = k0;
				k0 += need;
				if (!a) continue;
				r.pLab[r.pLab.Size() - 1] = lab;
				int sc = need <= 4 ? 4 : need <= 8 ? 8 : need <= 12 ? 12 : STRIP_CELLS;
				if (sc != STRIP_CELLS)
					a.A_ChangeModel(wr_Shared.Wears(a), 0, "models/wrq", String.Format("strip%d.obj", sc), 0, "", "", 0);
				for (int k = 0; k < sc; k++)
				{
					string g = (k < need && cells[at + k0was + k] != "") ? cells[at + k0was + k] : blank;
					a.A_ChangeModel(wr_Shared.Wears(a), 0, "", "", k, "", g, CMDL_USESURFACESKIN);
				}
			}
		}
	}

	private void buildText(wr_BBRec r, string text)
	{
		text = text.MakeUpper();
		bool num = AllNumeral(text);
		if (!num && wr_Look.WordHalves())
		{
			string hp = wr_Look.WordPrefix();
			if (FontFits(hp, true)) buildHalves(r, text, hp, wr_Look.WordAspect());
			else buildFitted(r, text, hp, true);
			return;
		}
		// the font set in force (wr_q_look.zs): which cells draw words and which draw numbers
		double aspect = num ? wr_Look.NumAspect() : wr_Look.WordAspect();
		string pfx = num ? wr_Look.NumPrefix() : wr_Look.WordPrefix();
		if (!FontFits(pfx, false)) { buildFitted(r, text, pfx, false); return; }
		string blank = "WRGBLNK";
		Array<string> lines;
		text.Split(lines, "\n");
		if (lines.Size() == 0) return;
		int widest = 1;
		for (int i = 0; i < lines.Size(); i++) widest = max(widest, lines[i].CodePointCount());
		// cell size as a fraction of the box: fit widest x lines cells into w x h
		double cellH = min(1.0 / lines.Size(), (r.w / max(r.h, 0.001)) / (widest * aspect));
		double cellW = cellH * aspect * (r.h / max(r.w, 0.001));   // as a fraction of w
		int n = lines.Size();
		for (int li = 0; li < n; li++)
		{
			string ln = lines[li];
			int len = ln.CodePointCount();
			double rowY = (n - 1) * 0.5 - li;          // in cells, +up
			double x0 = -len * cellW * 0.5;            // left edge, fraction of w
			for (int k0 = 0; k0 < max(len, 1); k0 += STRIP_CELLS)
			{
				let a = newPart(r, "wr_BBStrip", (x0 + k0 * cellW) * 2.0, rowY * cellH * 2.0, cellW * 2.0, cellH * 2.0, 1);
				if (!a) continue;
				// the shortest strip that holds this piece (every cell is drawn, glyph or not)
				int need = min(STRIP_CELLS, len - k0);
				int cells = need <= 4 ? 4 : need <= 8 ? 8 : need <= 12 ? 12 : STRIP_CELLS;
				if (cells != STRIP_CELLS)
					a.A_ChangeModel(wr_Shared.Wears(a), 0, "models/wrq", String.Format("strip%d.obj", cells), 0, "", "", 0);
				for (int k = 0; k < cells; k++)
				{
					string g = blank;
					int ci = k0 + k;
					if (ci < len)
					{
						int ch = ln.ByteAt(ci);
						if (ch >= 33 && ch <= 95) g = String.Format("%s%03d", pfx, ch);
					}
					a.A_ChangeModel(wr_Shared.Wears(a), 0, "", "", k, "", g, CMDL_USESURFACESKIN);
				}
			}
		}
	}

	// RSQ (owner 2026-11-18): WRPLATE, WRPLATG and WRSTONE are cut from STBAR at Doom's 320 x 32 places. A mapset's
	// STBAR of another size (a widescreen bar) would put other art there, so then the ring's own plates stand in.
	static bool SbarFits()
	{
		TextureID t = TexMan.CheckForTexture("STBAR", TexMan.Type_Any);
		if (!t.IsValid()) return false;
		int w, h;
		[w, h] = TexMan.GetSize(t);
		return w == 320 && h == 32;
	}
	static string SbarStone() { return SbarFits() ? "WRSTONE" : "WRESTONE"; }

	static string Stone() { let c = RSQWR_CvKeep.Find("wr_ring_art"); return (c && c.GetInt() == 1 && SbarFits()) ? "WRSTONE" : "WRESTONE"; }

	static string PlateFor(wr_BBRec r)
	{
		double ar = r.w / max(r.h, 0.001);
		// wr_ring_art 0: the ring's own Ermac-style plates (tools/gen_ring_art.py); 1: the status bar's
		let c = RSQWR_CvKeep.Find("wr_ring_art");
		bool sbar = c && c.GetInt() == 1 && SbarFits();
		if (ar > 4.0 || ar < 0.25) return sbar ? "WRSTONE" : "WRESTONE";
		if (r.grade) return sbar ? "WRPLATG" : "WREPLATG";   // RSQ GL (tools/gen_glow_art.py, TEXTURES)
		return sbar ? "WRPLATE" : "WREPLATE";
	}

	private void build(wr_BBRec r)
	{
		clearParts(r);
		r.pDirty = true;   // new parts: place them all (2026-12-12 code read)
		switch (r.payload)
		{
		case BB_TEXTURE:
		{
			// REMA passes TextureID.GetIndex() in data; the ring's call sites here pass the
			// texture's NAME in text as well, since an index cannot be turned back into one.
			let a = newPart(r, (r.flags & BBFL_BRIGHT) ? "wr_BBGlow" : "wr_BBQuad", 0, 0, 1, 1, 0);
			if (a && r.text != "") setSkin(a, r.text);
			break;
		}
		case BB_SKIN:
		{
			let a = newPart(r, (r.flags & (BBFL_SHADED | BBFL_BRIGHT)) ? "wr_BBGlow" : "wr_BBQuad", 0, 0, 1, 1, 0);
			if (a && r.text != "") setSkin(a, r.text);
			break;
		}
		case BB_MESH:   // RSQ DISC
		{
			let a = newPart(r, (r.flags & BBFL_SHADED) ? "wr_BBShapeGlow" : "wr_BBShape", 0, 0, 1, 1, 0);
			if (a && r.mesh != "")
			{
				a.A_ChangeModel(wr_Shared.Wears(a), 0, "models/wrd", r.mesh .. ".obj", 0, "", "", 0);
				if (r.text != "") setSkin(a, r.text);
			}
			break;
		}
		case BB_BAR:
		{
			let tr = newPart(r, "wr_BBQuad", 0, 0, 1, 1, 0);           // track
			if (tr) setSkin(tr, Stone());
			double fill = clamp(r.data, 0, 100) / 100.0;
			if (fill > 0) { let fl = newPart(r, "wr_BBQuad", -(1.0 - fill), 0, fill, 1, 0); if (fl) setSkin(fl, Stone()); }
			break;
		}
		case BB_TEXT:
		case BB_SEGMENT:
		case BB_SEGLCD:
			buildText(r, r.text);
			break;
		case BB_DIGITS:
		case BB_WG13:
			buildText(r, String.Format("%d", r.data));
			break;
		case BB_GLYPH:
			buildText(r, String.Format("%c", clamp(r.data, 1, 255)));
			break;
		default:
			// PANEL, SDFPANEL, RING, SEAM, SDFHEX, SDFSTAR, NEON: the status bar's stone in the
			// billboard's colour -- its bevelled health box for a card, plain stone for a strip.
			{ let a = newPart(r, "wr_BBQuad", 0, 0, 1, 1, 0); if (a) setSkin(a, PlateFor(r)); break; }
		}
		r.lookDirty = false;
	}

	//----------------------------------------------------------------------
	// Every tic: expire, build, place.
	//----------------------------------------------------------------------
	override void WorldTick()
	{
		let pp = players[consoleplayer];
		if (!pp.mo) return;
		Vector3 eye = (pp.mo.pos.xy, pp.viewz);

		for (int i = mList.Size() - 1; i >= 0; i--)
		{
			let r = mList[i];
			if (r.expire > 0 && level.maptime >= r.expire) { remove(r.id); continue; }
		}

		for (int i = 0; i < mList.Size(); i++)
		{
			let r = mList[i];
			if (r.lookDirty) build(r);
			place(r, eye);
		}
	}

	private void place(wr_BBRec r, Vector3 eye)
	{
		// 2026-12-12 code read: a fixed-facing billboard whose geometry, group (origin/scale version and this tic's
		// grow or fold scale), alpha, layer and palette colours are all as they were at its last place is left where it
		// is. Camera-facing ones turn to the eye and are placed every tic, as before.
		bool fixed = r.facing != BBF_CAMERAYAW && r.facing != BBF_CAMERA;
		double s = r.group ? groupScale(r.group) : 1.0;
		int gver = 0;
		if (r.group) { let g0 = grp(r.group); gver = g0 ? g0.ver : -1; }
		color c1 = wr_Look.Col(r.col);
		color c2 = wr_Look.Col(r.labelCol);
		if (fixed && r.pDone && !r.pDirty && r.pGver == gver && r.pS == s && r.pAlpha == r.alpha
			&& r.pLayer == r.layer && r.pC1 == c1 && r.pC2 == c2)
			return;
		r.pDone = true; r.pDirty = false; r.pGver = gver; r.pS = s; r.pAlpha = r.alpha; r.pLayer = r.layer;
		r.pC1 = c1; r.pC2 = c2;

		Vector3 c; double hw, hh;
		[c, hw, hh] = resolve(r, eye);
		bool hide = (s <= 0) || (r.alpha <= 0.001) || (hw <= 0.0005) || (hh <= 0.0005);
		// later-made quads sit a hair nearer the viewer, so the label always wins over its plate
		Vector3 lift = mN * (LAYER_STEP * (r.layer >= 0 ? r.layer : r.order % 64));
		bool recolour = (r.payload != BB_TEXTURE && r.payload != BB_MESH);   // a weapon sprite keeps its own colours
		bool shaded = (r.flags & BBFL_SHADED) != 0;  // RSQ GL: a glow
		for (int p = 0; p < r.parts.Size(); p++)
		{
			let a = r.parts[p];
			if (!a) continue;
			if (hide) { a.bInvisible = true; continue; }
			a.bInvisible = false;
			color pc = r.col;
			if (r.hasLabel && p < r.pLab.Size() && r.pLab[p]) pc = r.labelCol;
			if (r.payload == BB_BAR && p == 0) pc = color(r.col.r / 4, r.col.g / 4, r.col.b / 4);
			if (r.flags & BBFL_SOLID) a.A_SetRenderStyle(1.0, STYLE_Normal);
			else if (shaded)
			{
				a.A_SetRenderStyle(r.alpha, STYLE_AddShaded);
				a.SetShade(wr_Look.Col(pc));
			}
			else if (r.grade)
			{
				a.A_SetRenderStyle(r.alpha, STYLE_Translucent);
				a.Translation = TransGrad(wr_Look.Col(pc));
			}
			else Tint(a, pc, r.alpha, recolour);
			Vector3 at;
			if (r.pKind[p] == 1)
			{
				// glyph strip: origin is its left edge, cells run right; scale is one cell
				at = c + mR * (r.pOX[p] * hw) + mU * (r.pOY[p] * hh) + lift;
				a.scale = (r.pSX[p] * hw, r.pSY[p] * hh);
			}
			else
			{
				at = c + mR * (r.pOX[p] * hw) + mU * (r.pOY[p] * hh) + lift;
				a.scale = (r.pSX[p] * hw * 2, r.pSY[p] * hh * 2);
			}
			// the plate under a bar's fill sits behind it
			if (r.payload == BB_BAR && p == 1) at += mN * (LAYER_STEP * 0.5);
			a.SetOrigin(at, true);
			a.angle = mYaw;
			a.pitch = -mTilt;
			a.roll = mRoll;
		}
	}

	// A level change destroys every actor; the records go with them.
	override void WorldUnloaded(WorldEvent e)
	{
		mRecs.Clear(); mList.Clear(); mGroupMap.Clear();
	}
}

//==========================================================================
// wr_Field -- REMA's field reflection, absent on stock QZD. Every read reports "no such field",
// which is exactly what the compat readers already do when the mod they read is not loaded:
// the data card shows the universal rows (tracker, stats) and no mod-specific ones.
//==========================================================================
class wr_Field
{
	static clearscope bool GetFieldInt(Object o, string field, out int value) { return false; }
	static clearscope bool GetFieldIntArray(Object o, string field, int index, out int value) { return false; }
	static clearscope bool GetFieldBool(Object o, string field, out int value) { return false; }
	static clearscope bool GetFieldFloat(Object o, string field, out double value) { return false; }
	static clearscope bool GetFieldString(Object o, string field, out string value) { return false; }
	static clearscope bool GetFieldName(Object o, string field, out name value) { return false; }
	static clearscope bool GetFieldObject(Object o, string field, out Object value) { return false; }
}

//==========================================================================
// wr_VR -- the VR hooks REMA's engine had for the ring, on stock QZD 17.3.
//==========================================================================
class wr_Buzz : Actor
{
	Actor feels;
	bool left;
	double amp;
	int total, tleft;
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +NOTIMEFREEZE }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!feels) { Destroy(); return; }
		SetOrigin(feels.pos, true);
		if (tleft <= 0) { Destroy(); return; }
		// The series' one route to the controllers (RSQ ShieldSaw's SSQ_Buzzer): a QF_WAVE
		// quake whose X jiggle drives the left controller and Y the right, felt only with
		// vr_quake_haptic_level > 0. Faded over its length.
		double a = amp * tleft / double(total) / 3.2;
		tleft--;
		A_QuakeEx(left ? a : 0.0, left ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}
	States { Spawn: TNT1 A 40; Stop; }
}

// THE LINEATTACK PULSE'S PUFF. LAF_NOINTERACT guarantees a puff and hands it back (p_map.cpp:4930-4937), so it must
// be inert: one state, nothing drawn, nothing touched (RSQ DistanceGrab's RSQDG_NullPuff).
class wr_NullPuff : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP RenderStyle "None"; Radius 1; Height 1; }
	States { Spawn: TNT1 A 1; Stop; }
}

class wr_VR play
{
	const PULSE_MS = 150;      // the LineAttack pulse's length (p_map.cpp:4764-4769)

	// LEFT-HANDED IS THE ENGINE'S SETTING: vr_control_scheme >= 10 (as RSQ ShieldSaw reads it).
	static clearscope bool LeftHanded()
	{
		return vr_control_scheme >= 10;
	}

	// REMA: level.VRHaptic(hand, intensity, ms). hand 0 main, 1 off.
	static void VRHaptic(int hand, double intensity, double durationMs)
	{
		let mo = players[consoleplayer].mo;
		if (!mo || intensity <= 0) return;
		// THE QUAKE ROUTE NEEDS vr_quake_haptic_level > 0 (r_utility.cpp:1085, a user cvar, 0.8 by default). Zeroed,
		// every click, thump and warning of the ring went silent (Quest teardown apply/07 7.3, owner's pick 39). Then
		// the other route: P_LineAttack buzzes the firing hand off its damage argument alone, gated only on
		// vr_enable_haptics, before it traces anything (p_map.cpp:4762-4769; 99_OVERLOOKED 1a, "The other route").
		// A flat 150 ms at 0.8 (literals in the engine) -- not shaped by the gun's weight, but felt. Hand 0/1 is the
		// engine's main/off: LAF_ISOFFHAND, and the engine applies vr_control_scheme itself (p_map.cpp:4765-4767), as
		// RSQ DistanceGrab's feel.zs Fire() does. While the channel is still busy a new pulse is not sent (the Quest
		// runtime drops it anyway), so a fast sweep across the cards ticks in rhythm instead of one long buzz.
		let qc = RSQWR_CvKeep.Find('vr_quake_haptic_level');
		if (!qc || qc.GetFloat() <= 0.0)
		{
			if (multiplayer) return;       // (its puff would stand on one machine only)
			int hd = hand == 1 ? 1 : 0;
			let st = wr_VRState.Get();
			int now = MSTime();
			if (st && now < st.mPulseBusy[hd]) return;
			mo.LineAttack(mo.angle, 0.1, 0, 1, 'None', "wr_NullPuff", LAF_NOINTERACT | (hd == 1 ? LAF_ISOFFHAND : 0));
			if (st) st.mPulseBusy[hd] = now + PULSE_MS;
			if (st) st.mPulses++;
			return;
		}
		if (multiplayer)                   // no actor of its own (wr_shared.zs): the quake straight from him, not faded
		{
			bool lefty = ((hand == 0) == LeftHanded());
			double am = clamp(intensity, 0.05, 1.0) * 0.6 / 3.2;
			mo.A_QuakeEx(lefty ? am : 0.0, lefty ? 0.0 : am, 0, clamp(int(durationMs * TICRATE / 1000.0 + 0.5), 1, 16), 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
			return;
		}
		let q = wr_Buzz(Actor.Spawn("wr_Buzz", mo.pos));
		if (!q) return;
		bool mainIsRight = !LeftHanded();
		q.feels = mo;
		q.left = (hand == 0) ? !mainIsRight : mainIsRight;
		q.amp = clamp(intensity, 0.05, 1.0);
		q.total = clamp(int(durationMs * TICRATE / 1000.0 + 0.5), 1, 16);
		q.tleft = q.total;
	}

	// REMA: level.SuppressVRInput -- stops locomotion, turning and the weapons. Here: the player
	// is frozen (CF_TOTALLYFROZEN keeps only Use; PlayerPawn.MovePlayer/TickPSprites honour it),
	// and the trigger presses the ring wants are taken in its InputProcess before a weapon sees
	// them, as before. Who froze is remembered so this never thaws a freeze it did not make.
	static void SuppressVRInput(bool on, int claim = 0)
	{
		let p = players[consoleplayer];
		let h = wr_VRState.Get();
		if (!h) return;
		if (multiplayer)       // every machine holds him, on the same tic (wr_shared.zs)
		{
			if (on != h.mAsked && gamestate == GS_LEVEL) EventHandler.SendNetworkEvent("wr_s_hold", on);
			h.mAsked = on;
			return;
		}
		if (on && !h.mFroze)
		{
			if (!(p.cheats & CF_TOTALLYFROZEN)) { p.cheats |= CF_TOTALLYFROZEN; h.mFroze = true; }
		}
		else if (!on && h.mFroze)
		{
			p.cheats &= ~CF_TOTALLYFROZEN;
			h.mFroze = false;
		}
	}

	// REMA: level.GetRawStickMove -- the locomotion stick, read before suppression zeroes it.
	// original_cmd is the command before PlayerThink's freeze stripped it. -1..1 each axis,
	// x right, y forward.
	static Vector2 GetRawStickMove()
	{
		let p = players[consoleplayer];
		double f = p.original_cmd.forwardmove / 12800.0;
		double s = p.original_cmd.sidemove / 10240.0;
		return (clamp(s, -1.0, 1.0), clamp(f, -1.0, 1.0));
	}

	// REMA: level.ForceVRLaser / SetVRLaserRange -- the engine's laser, drawn on demand and
	// stopped at a range the script gives it (the engine's trace cannot see billboards). Here
	// it is the ring's own beam: a thin quad from the hand.
	static void ForceVRLaser(bool on, int hand = -1, bool both = false)
	{
		let h = wr_VRState.Get(); if (!h) return;
		h.mLaserOn = on; h.mLaserHand = (hand == 1) ? 1 : 0; h.mBoth = on && both;
		if (!on) h.hideBeams();
	}
	static void SetVRLaserRange(double range, int hand = -1)
	{
		let h = wr_VRState.Get(); if (h) h.mLaserRange = range;
	}
}

class wr_Beam : wr_BBQuad
{
	Default { RenderStyle "AddStencil"; }
}

// Per-session state for wr_VR, and the beam it draws. Registered after wr_Rig.
class wr_VRState : EventHandler
{
	bool   mFroze;
	bool   mAsked;                 // a netgame: what this machine last asked for (wr_shared.zs)
	bool   mLaserOn;
	int    mLaserHand;
	bool   mBoth;            // RSQ: the other hand shows a dimmer beam too (either-hand picking)
	double mLaserRange;
	Actor  mBeam[2];
	wr_LookState mLook;      // the palette and font set in force (wr_q_look.zs)
	transient int mPulseBusy[2];   // MSTime a LineAttack pulse on that hand ends (wr_VR.VRHaptic, quake haptics at 0)
	transient int mPulses;         // LineAttack pulses sent (the rig probe reads it)

	static wr_VRState Get() { return wr_VRState(EventHandler.Find("wr_VRState")); }

	void hideBeams() { for (int i = 0; i < 2; i++) if (mBeam[i]) mBeam[i].bInvisible = true; }

	// THE EYES FOLLOW THE HEAD WHILE THE WHEEL HOLDS THE PLAYER (2026-12-28, found by the avatar lane by reading). A totally
	// frozen player's crouch step is left out (PlayerPawn.CheckCrouch), and with real ducking (vr_crouch_use_button 0) that
	// step is what puts the headset's height into the view: the view stood still while the head went up or down. The total
	// freeze stays, for it is what holds the gun, the jump and the walking; the step it left out is done here, in the
	// player's own function, so a mod's own crouch counts. The buttons are the ones really held: the freeze has taken
	// them out of cmd. Only for a freeze of ours.
	static void HeadStep(int who)
	{
		let p = players[who];
		let mo = p.mo;
		if (!mo || mo.health <= 0 || p.playerstate != PST_LIVE || !(p.cheats & CF_TOTALLYFROZEN)) return;
		double was = p.viewheight;
		int held = p.cmd.buttons;
		p.cmd.buttons = (held & ~BT_CROUCH) | (p.original_cmd.buttons & BT_CROUCH);
		mo.CheckCrouch(false);
		p.cmd.buttons = held;
		// this tic's eye was worked out before the step
		if (p.viewheight != was) p.viewz = max(min(p.viewz + p.viewheight - was, mo.ceilingz - 4), mo.floorz + 4);
	}

	override void WorldTick()
	{
		if (mFroze) HeadStep(consoleplayer);
		if (!mLaserOn) { hideBeams(); return; }
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		for (int hand = 0; hand < 2; hand++)
		{
			bool active = (hand == mLaserHand);
			if (!active && !mBoth) { if (mBeam[hand]) mBeam[hand].bInvisible = true; continue; }
			// THE RING'S BEAM COMES FROM THE HAND, ALWAYS (owner 2026-11-27: "Wheel uses the hand, not the laser"): it is
			// drawn on every hand, one holding a Laser Sight gun too, along the ray that picks (wr_Rig.ringRay). Until then
			// (owner 11-05, one beam per hand) a hand with Laser Sight's beam got none from the ring and picked along the
			// laser's line, which lagged and stood still while the ring froze time. Laser Sight's own beam still draws.
			Vector3 org, dir;
			[org, dir] = wr_Rig.ringRay(PlayerPawn(mo), hand);
			double len = active ? mLaserRange : 0;
			if (!active)
			{
				// the idle hand's beam stops at whatever card it crosses, as the active one does
				int id; Vector2 uv; double t;
				[id, uv, t] = wr_BB.AimBillboardT(org, dir, 200);
				len = t;
			}
			if (len <= 0)
			{
				// no card under it: run to whatever it hits, as the engine's laser would
				FLineTraceData tr;
				mo.LineTrace(atan2(dir.y, dir.x), 1024, -asin(clamp(dir.z, -1.0, 1.0)), TRF_THRUACTORS | TRF_ABSPOSITION, org.z, org.x, org.y, tr);
				len = (tr.HitType != TRACE_HitNone) ? tr.Distance : 1024;
			}
			drawBeam(mo, hand, org, dir, len, active ? 0.8 : 0.3);
		}
	}

	// RSQ: RSQ_LaserSight draws its own beam from a hand holding a gun. With both loaded and the
	// ring up, the idle hand had two beams coming out of it, and only the laser's means anything
	// there. Asked by name through its service (RSQLS_SightService "laser.beam": 1 when its beam
	// drew on that hand last tic), so nothing links against LaserSight and without it nothing
	// changes. The pointing hand keeps the ring's beam: that one picks.
	transient Service mSight;
	transient bool mSightLooked;
	private bool laserBeamOn(int hand)
	{
		if (!mSightLooked)
		{
			mSightLooked = true;
			let it = RSQWR_Lookup.Find("RSQLS_SightService");
			mSight = it.Next();
		}
		return mSight && mSight.GetInt("laser.beam", "", hand) > 0;
	}
	// The line Laser Sight drew that hand's beam on (GetDouble "laser.line"); false when it drew none there, or an
	// older Laser Sight without the request answers a zero direction.
	bool, Vector3, Vector3 laserLine(int hand)
	{
		if (!laserBeamOn(hand)) return false, (0, 0, 0), (0, 0, 0);
		Vector3 d = (mSight.GetDouble("laser.line", "dx", hand), mSight.GetDouble("laser.line", "dy", hand), mSight.GetDouble("laser.line", "dz", hand));
		if (d.Length() < 0.5) return false, (0, 0, 0), (0, 0, 0);
		Vector3 o = (mSight.GetDouble("laser.line", "x", hand), mSight.GetDouble("laser.line", "y", hand), mSight.GetDouble("laser.line", "z", hand));
		return true, o, d.Unit();
	}

	private void drawBeam(Actor mo, int hand, Vector3 org, Vector3 dir, double len, double alpha)
	{
		if (!mBeam[hand])
		{
			mBeam[hand] = wr_Shared.Make("wr_Beam", org);
			if (!mBeam[hand]) return;
			mBeam[hand].A_ChangeModel(wr_Shared.Wears(mBeam[hand]), 0, "", "", 0, "", wr_BB.SbarStone());
			mBeam[hand].SetShade(wr_Look.Laser());
		}
		let b = mBeam[hand];
		b.A_SetRenderStyle(alpha, STYLE_AddStencil);
		b.bInvisible = false;
		// A ribbon along the ray, turned about it to face the eye.
		Vector3 eye = (mo.pos.xy, wr_Rig.eyeZ(PlayerPawn(mo)));
		Vector3 mid = org + dir * (len * 0.5);
		Vector3 toEye = eye - mid;
		Vector3 nrm = toEye - dir * (toEye dot dir);
		if (nrm.Length() < 1e-6) nrm = (0, 0, 1);
		b.SetOrigin(mid, true);
		wr_BB.OrientQuad(b, nrm.Unit(), dir);
		// A BEAM YOU CAN SEE (owner 2026-11-27: "many bd22 weapons do not cast a beam in the wheel, sabers, whip, hands,
		// chainsaw, axe, maybe shieldsaw"; his pick: "Make the Wheel's beam thick"). RSQ LaserSight draws no beam for a melee
		// weapon, so those hands get only this ribbon, and it was 0.12 units wide (about 3.5 mm). 0.4 is about 1.2 cm.
		// Not yet seen in the headset: set the width there.
		b.scale = (len, 0.4);
	}

	override void WorldUnloaded(WorldEvent e)
	{
		let p = players[consoleplayer];
		if (mFroze) { p.cheats &= ~CF_TOTALLYFROZEN; mFroze = false; }
		mLaserOn = false;
		mBeam[0] = null; mBeam[1] = null;
	}
}

//==========================================================================
// wr_FX -- REMA's renderer effects the ring dressed itself in: the volumetric pointer cone,
// the fog slab under the ring, the sweep rings, the glow wave and the shape slots. All are
// shaders that do not exist on stock QZD, and none carries information, so each is a no-op.
//==========================================================================
class wr_FX
{
	static clearscope void SetGlowWave(double wavelength, double speed, double sharpness, int shape) {}
	static clearscope void ClearSweep() {}
	static void RemoveShape(int slot) {}
	static clearscope void ClearVolumetricBeam(int slot = 0) {}
	static clearscope void ClearFogSlabOverride() {}
	static clearscope void SetVolumetricBeam(Vector3 pos, Vector3 dir, color col, double inner, double outer, double length, double density, double falloff, double dust = 0, double dustScale = 0.04, double dustDrift = 0, int slot = 0) {}
	static clearscope void SetSweepOrigin(int mode, Vector3 origin, int count) {}
	static clearscope void SetSweepBand(int index, double radius, double thickness, double softness, color col, double intensity) {}
	static void SetShapeRepeat(int slot, int mode, double count, double space, double spin) {}
	static void SetShapeMotion(int slot, double seam, double seamRate, double grow) {}
	static clearscope void SetGlowWavePhase(double wallTop, double wallBottom, double floorPhase, double ceilPhase) {}
	static clearscope void SetGlowWaveOrigin(Vector3 origin) {}
	static clearscope void SetGlowWaveDepth(double reach, double bright, double colour, double detune, double seed) {}
	static clearscope void SetFogSlabOverride(double topZ, double density, double softness, double scatter, color col, double bottomZ = -32768) {}
	static void MoveShape(int slot, double x, double y, double z) {}
	// -1: no slot was taken, so the ring's release path has nothing to free.
	static int AddShape(int kind, int orient, double x, double y, double z, double size, double angle, double thick, color col, double intensity, double life) { return -1; }
}
