// wr_q_disc.zs -- RSQ Wheel: THE WHEEL LOOK (wr_disc, on; owner 2026-12-28: "i like c but the datacard is important, plus we
// have RSQ Companion and his wheel, and the inventory/gadget wheel"; the card "in the middle, never covers a gun; holster, head
// shots and Bonsai list go on a second page").
//
//   ONE LOOK with the guns' attachment screens (owner 2026-12-28: "it is a little clinical ... we need a unified presentation"): black glass in a metal frame, letters of light in RSQ Score's font.
//   A SOLID WHEEL. Every gun, order and gadget is a wedge of it (models/wrd, tools/gen_disc.py), the lit one glows. The hand
//   is tested against the wedge itself, not a square round it (wr_BB.SetBillboardSector).
//   THE DATA CARD is the middle. Two pages for a gun; alt fire on it turns the page. Its triggers turn the wheels as before.
//   MORE THAN 12: two rings, sorted by slot (guns) or by kind (gadgets), so nothing waits behind another card.
//   PICTURES AND COLOURS come from any pack that carries a WRSETS lump (wr_DiscBook): a weapon set brings its own.
//
// Off (wr_disc 0): the ring of cards, untouched. Everything here is placed from one list of bits (wr_DiscBit), in wheel radii from
// the middle, right and up; the old ring's arrays are filled with the same length and nothing in them, so its other code runs on.

// ONE THING ON THE WHEEL: a wedge, an arc, a picture or a line of type.
class wr_DiscBit play
{
	int    id;
	int    card;            // the card it moves with; -1 the middle; -2 the wheel itself
	double x, y, w, h, roll, alpha;
	string s;               // a line of type: what it says,
	double cells;           // how wide that is at height 1,
	double tx, th, maxw;    // where it hangs, how tall and how wide it may be,
	int    al;              // and by which end: -1 its left, 0 its middle, 1 its right
}

// WHAT THE PACKS SAY OF THEIR GUNS. Lump WRSETS, any number of them, later packs over earlier ones:
//     theme <0 weapons | 1 orders | 2 gadgets | 3 parts> <T>                 plates WRO<T>I, WRO<T>L, WRO<T>H (T: one to three letters)
//     pic   <Class> <GRAPHIC>                                      its picture on the wheel
//     holo  <Class> <GRAPHIC>                                      its picture in light, on the data card (a part of a gun: wr_q_parts.zs)
//     model <Class> <across> <tall> <x> <y> <z>                    its model as it lies on the floor, in map units, and its middle:
//                                                                  it turns in its wedge while a hand points at it
class wr_DiscBook play
{
	string mTheme[4];
	Map<String, String> mHolo;
	Map<String, String> mPic;     // by class name, small letters
	Map<String, int> mAt;
	Array<double> mNum;

	static wr_DiscBook Read()
	{
		let b = new("wr_DiscBook");
		b.mTheme[0] = "A"; b.mTheme[1] = "G"; b.mTheme[2] = "B"; b.mTheme[3] = "A";
		int lump = -1;
		while ((lump = Wads.FindLump("WRSETS", lump + 1)) != -1)
		{
			string txt = Wads.ReadLump(lump);
			txt.Replace("\r", " "); txt.Replace("\t", " ");
			Array<string> lines;
			txt.Split(lines, "\n");
			for (int i = 0; i < lines.Size(); ++i)
			{
				string ln = lines[i];
				int c = ln.IndexOf("//");
				if (c >= 0) ln = ln.Left(c);
				Array<string> t;
				ln.Split(t, " ", TOK_SKIPEMPTY);
				if (t.Size() < 3) continue;
				if (t[0] ~== "theme") b.mTheme[clamp(t[1].ToInt(), 0, 3)] = t[2];
				else if (t[0] ~== "holo") { string k = t[1].MakeLower(); b.mHolo.Insert(k, t[2]); }
				else if (t[0] ~== "pic") { string k = t[1].MakeLower(); b.mPic.Insert(k, t[2]); }
				else if (t[0] ~== "model" && t.Size() >= 7)
				{
					string k = t[1].MakeLower();
					b.mAt.Insert(k, b.mNum.Size());
					for (int q = 2; q < 7; ++q) b.mNum.Push(t[q].ToDouble());
				}
			}
		}
		return b;
	}
	// a class, or what it was made from
	TextureID Pic(Class<Actor> c)
	{
		TextureID none; none.SetInvalid();
		for (Class<Actor> k = c; k != null && k != 'Actor'; k = (Class<Actor>)(k.GetParentClass()))
		{
			string n = k.GetClassName();
			n = n.MakeLower();
			if (mPic.CheckKey(n)) return TexMan.CheckForTexture(mPic.Get(n), TexMan.Type_Any);
		}
		return none;
	}
	string Holo(string cls) { cls = cls.MakeLower(); return mHolo.CheckKey(cls) ? mHolo.Get(cls) : ""; }
	int Model(Class<Actor> c)
	{
		if (!c) return -1;
		string n = c.GetClassName();
		n = n.MakeLower();
		return mAt.CheckKey(n) ? mAt.Get(n) : -1;
	}
}

extend class wr_Rig
{
	const D_RADIUS = 14.0;          // the wheel's radius in map units at Wheel Size 1: some 45 degrees of the view at 34 units
	const D_CARD = 0.893;           // the data card is laid out for a wheel of 12.5, and is still that big: what the wheel grew by went to the wedges (owner 2026-12-28: "largen the wedges a little?")
	const D_ONE_RING = 12;          // more than this many: two rings
	const D_MOST = 40;              // more guns than this: a card for each slot, as the old ring groups them
	const D_ARC = 240;              // degrees of the arc round the middle
	const D_ROWS = 8;
	const D_BODY = 8;
	const D_WHITE = 0xFFFFFF;
	const D_GREEN = 0x8BE07A;
	const D_GOLD = 0xFFD257;

	bool mDisc;                     // this wheel wears the look (read as it is gathered)
	bool mDMany;                    // too many guns for a wedge each
	int  mDPage;                    // the data card's page
	int  mDLast;                    // the wedge last pointed at: the card stays on it while a hand is on the card itself
	transient wr_DiscBook mDBook;
	Array<wr_DiscBit> mDBits;
	Array<int> mDAt2, mDSpan, mDKind;       // each wedge: its middle in half degrees clockwise from the top, how wide, which ring (0 full, 1 outer, 2 inner)
	Array<double> mDOut;                    // how far out it has slid, 0 to 1
	Array<int> mDName, mDNameCol;           // its name's place, and its colour at rest
	Array<int> mDNum, mDNumCol;             // its number's place there, and the colour it has at rest (on the lit wedge it is white)
	Array<int> mDPic;                       // its picture's place in mDBits, -1 none
	int mDHubGrp, mDArcBit;
	wr_DiscBit mDTitle, mDSub, mDBig, mDBigLab, mDCapL, mDCapR, mDNavL, mDNavR, mDPg;
	Array<wr_DiscBit> mDRowL, mDRowR, mDLine;
	wr_DiscBit mDHolo;                      // the picture in light on the data card
	wr_DiscBit mDRun, mDGlow;               // the light that runs round the rim, and the one over the lit wedge (dLife)
	double mDRunAt;
	int mDFlashCard, mDFlashTic, mDSpark;   // a part has just gone on: its wedge flashes
	const D_FLASH = 16;
	Array<wr_DiscBit> mDRowM;               // two guns side by side: what is compared, between the two
	int mDCmpTics; Class<Weapon> mDCmpB, mDShownCmp;
	Array<wr_DiscBit> mDBarN;               // where the one that is on now stands on that bar
	double mDBarNow[8];
	Array<wr_DiscBit> mDBarT, mDBarF;       // and under a row, a bar: how much against the plain one
	double mDBar[8];
	color mDBarCol[8];
	int mDRowN, mDLineN;
	double mDPitch;                 // from one line of the words to the next
	int mDShownCard, mDShownPage, mDShownTic;
	Class<Actor> mDShownCls;
	Actor mDProp; int mDPropCard; int mDPropNum;

	clearscope static bool discOn() { let c = RSQWR_CvKeep.Find("wr_disc"); return !c || c.GetBool(); }
	static double discR(double sc) { return D_RADIUS * sc; }
	private wr_DiscBook dBook() { if (!mDBook) mDBook = wr_DiscBook.Read(); return mDBook; }
	// LIGHT ON GLASS: each wheel has its own (weapons and parts amber, his orders green, gadgets blue), bright for what matters and dim for what names it
	private color dHue() const { int w = wheelNow(); return w == 1 ? color(0x98F284) : w == 2 ? color(0x7CDCFF) : color(0xFFB04C); }
	private color dDim() const { int w = wheelNow(); return w == 1 ? color(0x5CA850) : w == 2 ? color(0x4A9CC0) : color(0xC87A34); }
	private string dSkin(string which) { return "WRO" .. dBook().mTheme[wheelNow()] .. which; }

	// ---- the plan: where every wedge stands ---------------------------------------------------------------------------------

	// a gadget's kind; the bar's own items after them
	clearscope static int dKindOf(Class<Actor> c)
	{
		if (c == null) return 4;
		string n = c.GetClassName();
		n = n.MakeLower();
		if (n.Left(6) != "rsqga_") return c is 'RSQWR_Tool' ? 3 : 4;
		if (n.IndexOf("sentry") >= 0 || n.IndexOf("head") >= 0) return 0;
		return n.IndexOf("mine") >= 0 ? 1 : 2;
	}
	private static int dKindColour(int k)
	{
		static const int C[] = { 0xFFD257, 0xFF6C5C, 0x5FE0FF, 0xD6A5FF, 0xE8E8E8 };
		return C[clamp(k, 0, 4)];
	}
	// the gadget wheel's cards, by kind (a stable sort: within a kind they keep the order they came in)
	static void dSort(out Array<Class<Inventory> > v)
	{
		Array<Class<Inventory> > was;
		was.Copy(v);
		v.Clear();
		for (int k = 0; k < 5; ++k)
			for (int i = 0; i < was.Size(); ++i) if (dKindOf(was[i]) == k) v.Push(was[i]);
	}
	private int dFam(int i) const
	{
		if (mItemOnly == ONLY_GADGETS && onItems()) return dKindOf(mTypes[i]);
		return i < mCardSlots.Size() ? mCardSlots[i] : 0;
	}
	private void dPlan()
	{
		int n = mTypes.Size();
		mDAt2.Clear(); mDSpan.Clear(); mDKind.Clear(); mDOut.Clear(); mDPic.Clear(); mDNum.Clear(); mDNumCol.Clear(); mDName.Clear(); mDNameCol.Clear();
		for (int i = 0; i < n; ++i) { mDName.Push(-1); mDNameCol.Push(0); mDAt2.Push(0); mDSpan.Push(0); mDKind.Push(0); mDOut.Push(0); mDPic.Push(-1); mDNum.Push(-1); mDNumCol.Push(0); }
		if (n == 0) return;
		double unit = 360.0 / n;
		if (n <= D_ONE_RING)
		{
			double from = -unit * 0.5;                         // the first one stands at the top
			for (int i = 0; i < n; ++i) dWedge(i, int(floor(from + unit * i + 0.5)), int(floor(from + unit * (i + 1) + 0.5)), 0);
			return;
		}
		int first = 0;
		double off = 0;
		while (first < n)
		{
			int fam = dFam(first), last = first;
			while (last + 1 < n && dFam(last + 1) == fam) ++last;
			int k = last - first + 1;
			if (first == 0) off = -unit * k * 0.5;
			int a0 = int(floor(off + unit * first + 0.5)), a1 = int(floor(off + unit * (last + 1) + 0.5));
			if (k == 1) dWedge(first, a0, a1, 0);
			else
			{
				int outer = (k + 1) / 2, inner = k - outer;
				for (int j = 0; j < outer; ++j) dWedge(first + j, a0 + (a1 - a0) * j / outer, a0 + (a1 - a0) * (j + 1) / outer, 1);
				for (int j = 0; j < inner; ++j) dWedge(first + outer + j, a0 + (a1 - a0) * j / inner, a0 + (a1 - a0) * (j + 1) / inner, 2);
			}
			int col = (mItemOnly == ONLY_GADGETS && onItems()) ? dKindColour(fam) : int(slotColor(fam));
			for (int at = a0 + 1; at < a1 - 1; at += 120)      // the kind's own line outside the rim
			{
				int deg = min(120, a1 - 1 - at);
				let b = dMesh(String.Format("a%d", deg), "WROWHT", -2, 4, color(col), true);
				b.w = b.h = 2.0 * 1.125;             // (outside the metal)
				b.roll = -(at + deg * 0.5);
			}
			first = last + 1;
		}
	}
	// THE FRAME: a black back, the metal round the wheel and round the card, and a bar with its bolt between every two wedges. It has a height of its own, so it stands out of the glass
	private void dFrame()
	{
		let b = dMesh("hub", "WROBLK", -2, 1, D_WHITE, false, true);
		b.w = b.h = 2.0 / 0.545;
		b = dMesh("rim", "WROFRM", -2, 5, D_WHITE, false, true); b.w = b.h = 2.0;
		b = dMesh("ring", "WROFRM", -2, 10, D_WHITE, false, true); b.w = b.h = 2.0 * D_CARD;
		mDRun = dMesh("a20", "WROWHT", -2, 13, dHue(), true); mDRun.w = mDRun.h = 2.117;      // (in the groove of the rim)
		mDGlow = dMesh("f40", "WROWHT", -2, 8, dHue(), true); mDGlow.w = mDGlow.h = 2.0; mDGlow.alpha = 0;
		int n = mDAt2.Size();
		if (n < 2) return;
		for (int i = 0; i < n; ++i)                         // each wedge has the bar at its far side
		{
			b = dMesh(mDKind[i] == 1 ? "so" : mDKind[i] == 2 ? "si" : "sf", "WROSPK", -2, 5, D_WHITE, false, true);
			b.w = b.h = 2.0;
			b.roll = -(mDAt2[i] + mDSpan[i]) * 0.5;
		}
	}
	private void dWedge(int i, int a0, int a1, int kind)
	{
		mDAt2[i] = a0 + a1; mDSpan[i] = a1 - a0; mDKind[i] = kind;
	}
	// the nearest shape there is
	private static string dShape(int kind, int span)
	{
		if (kind == 1) return String.Format("o%d", clamp(span, 8, 60));
		if (kind == 2) return String.Format("i%d", clamp(span, 8, 90));
		if (span > 72) span = span > 270 ? 360 : span > 150 ? 180 : span > 105 ? 120 : 90;
		return String.Format("f%d", max(span, 8));
	}

	// ---- bits ---------------------------------------------------------------------------------------------------------------

	private wr_DiscBit dBit(int id, int card, int layer, bool bright = true)
	{
		let b = new("wr_DiscBit");
		b.id = id; b.card = card; b.alpha = 1.0; b.w = b.h = 1.0;
		wr_BB.SetBillboardLayer(id, layer);
		if (bright) wr_BB.SetBillboardBright(id);
		wr_BB.SetBillboardGroup(id, card >= 0 && card < mGroups.Size() ? mGroups[card] : mDHubGrp);
		mDBits.Push(b);
		return b;
	}
	private wr_DiscBit dMesh(string shape, string skin, int card, int layer, color col = 0xFFFFFF, bool glow = false, bool solid = false)
	{
		int id = wr_BB.AddBillboardPersistent((0, 0, 0), 1, 1, 0, 0, wr_BB.BBF_FIXED, wr_BB.BB_MESH, 0, col,
			wr_BB.BBFL_NOHIT | (glow ? wr_BB.BBFL_SHADED : 0) | (solid ? wr_BB.BBFL_SOLID : 0), 0, skin);
		wr_BB.SetBillboardMesh(id, shape);
		return dBit(id, card, layer);
	}
	private wr_DiscBit dText(int card, int layer, double x, double y, double h, double maxw, int al = 0)
	{
		int id = wr_BB.AddBillboardPersistent((0, 0, 0), 0, 0, 0, 0, wr_BB.BBF_FIXED, wr_BB.BB_TEXT, 0, D_WHITE, wr_BB.BBFL_NOHIT | wr_BB.BBFL_SHADED, 0, "");   // (shaded: soft edges; a recoloured picture has hard ones)
		let b = dBit(id, card, layer);
		b.tx = x; b.y = y; b.th = h; b.maxw = maxw; b.al = al; b.w = b.h = 0;
		return b;
	}
	private void dSay(wr_DiscBit b, string s, color col = 0xFFFFFF)
	{
		if (!b) return;
		wr_BB.UpdateBillboard(b.id, 0, col);
		if (b.s == s) return;
		b.s = s;
		wr_BB.SetBillboardText(b.id, s);
		b.cells = s == "" ? 0 : wr_BB.MeasureBillboardText(s, 1.0);
		if (s.IndexOf("\n") >= 0) b.cells *= 0.5;           // (two lines share its height)
		dFit(b);
	}
	private void dFit(wr_DiscBit b)
	{
		b.h = b.s == "" ? 0 : b.th;
		b.w = b.cells * b.h;
		if (b.maxw > 0 && b.w > b.maxw) { b.h *= b.maxw / b.w; b.w = b.maxw; }
		b.x = b.tx - b.al * b.w * 0.5;
	}
	// Score's letters are wide (a letter is 1.3 of its height), so a name of two words stands on two lines: broken at the space nearest its middle
	private static string dTwo(string s)
	{
		int best = -1, n = int(s.Length());
		for (int i = 1; i < n - 1; ++i)
			if (s.ByteAt(i) == 32 && (best < 0 || abs(i * 2 + 1 - n) < abs(best * 2 + 1 - n))) best = i;
		return best < 0 ? s : s.Left(best) .. "\n" .. s.Mid(best + 1);
	}
	// HOW MUCH ROOM THERE IS AT ONE HEIGHT. A wedge that stands aslant is not as wide where the numbers are as in its middle, so what was fitted to the middle ran over the frame (owner 2026-12-28:
	// "some numbers are clipping like plasma rifle and rifle ammo"). From left to right, between the bars and between the rings, for the whole height of the line
	private static double, double dSpanAt(double cx, double y, double h, double at, double span, int kind)
	{
		double r0 = kind == 1 ? 0.775 : 0.532, r1 = kind == 2 ? 0.746 : 0.928, lo = cx, hi = cx;
		for (int way = -1; way <= 1; way += 2)
		{
			double last = cx;
			for (int k = 0; k < 40; ++k)
			{
				double x = cx + way * k * 0.0125;
				bool good = true;
				for (int e = -1; e <= 1 && good; ++e)
				{
					double yy = y + e * h * 0.42, r = sqrt(x * x + yy * yy);
					if (r < r0 || r > r1) good = false;
					else if (span < 360 && abs(Actor.deltaangle(at, atan2(x, yy))) > span * 0.5 - asin(min(0.022 / r, 1.0))) good = false;
				}
				if (!good) break;
				last = x;
			}
			if (way < 0) lo = last; else hi = last;
		}
		return lo, hi;
	}
	// a line of type in its wedge: moved over a little if that is enough, and else made smaller
	private void dSeat(wr_DiscBit t, double cx, double at, double span, int kind)
	{
		if (!t || t.h <= 0) return;
		for (int pass = 0; pass < 2; ++pass)                 // (smaller is also lower, so there may be more room than it seemed)
		{
			double lo, hi;
			[lo, hi] = dSpanAt(cx, t.y, t.h, at, span, kind);
			double wide = hi - lo;
			if (wide < 0.05) return;
			if (t.w > wide) { t.maxw = wide; dFit(t); }
			t.tx = clamp(cx, lo + t.w * 0.5, max(lo + t.w * 0.5, hi - t.w * 0.5));
			dFit(t);
		}
	}
	private static bool dWants2(string s, double h, double room) { return s.IndexOf(" ") > 0 && wr_BB.MeasureBillboardText(s, h) > room; }
	private void dClear()
	{
		dDropProp();
		for (int i = 0; i < mDBits.Size(); ++i) if (mDBits[i]) wr_BB.RemoveBillboard(mDBits[i].id);
		mDBits.Clear();
		mDTitle = null; mDSub = null; mDBig = null; mDBigLab = null; mDHolo = null; mDBarT.Clear(); mDBarF.Clear(); mDBarN.Clear(); mDRowM.Clear(); mDRun = null; mDGlow = null; mDCapL = null; mDCapR = null; mDNavL = null; mDNavR = null; mDPg = null;
		mDLast = -1; mDSpark = -1; mDFlashTic = 0; mDFlashCard = -1; mDCmpTics = 0; mDCmpB = null;
		mDRowL.Clear(); mDRowR.Clear(); mDLine.Clear();
		mDAt2.Clear(); mDSpan.Clear(); mDKind.Clear(); mDOut.Clear(); mDPic.Clear();
		if (mDHubGrp) wr_BB.RemoveBillboardGroup(mDHubGrp);
		mDHubGrp = 0;
	}

	// ---- the wedges ---------------------------------------------------------------------------------------------------------

	private TextureID dPicture(int i, Inventory it)
	{
		TextureID t = dBook().Pic(mTypes[i]);
		if (t.IsValid()) return t;
		if (it) return iconFor(it);
		return ownIconOf(mTypes[i]);
	}

	private void discSpawn()
	{
		dClear();
		glClear(); mGL = false;            // the cards' own glows, halos and boxes
		let pmo = players[consoleplayer].mo;
		int n = mTypes.Size();
		mDHubGrp = wr_BB.AddBillboardGroup((0, 0, 0));
		for (int i = 0; i < n; ++i) mGroups.Push(wr_BB.AddBillboardGroup((0, 0, 0)));
		mGroups.Push(mDHubGrp);            // opened and folded with the rest
		dPlan();
		dFrame();
		bool rip = wheelNow() == 1;
		for (int i = 0; i < n; ++i)
		{
			int kind = mDKind[i], span = mDSpan[i], role = roleOf(i);
			double at = mDAt2[i] * 0.5, sn = sin(at), cs = cos(at);
			double r0 = kind == 1 ? 0.765 : 0.50, r1 = kind == 2 ? 0.755 : 1.0;

			// what the hand finds: the wedge, and a little past the rim
			int hid = wr_BB.AddBillboardPersistent((0, 0, 0), 1, 1, 0, 0, wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0, COLOR_IDLE, 0, 0, "");
			wr_BB.SetBillboardSector(hid, r0 / 1.08, kind == 2 ? r1 / 1.08 : 1.0, at, span);
			if (kind == 0) { r0 = 0.525; r1 = 0.965; }           // (between the metal)
			let hb = dBit(hid, -2, 0, false);
			hb.w = hb.h = 2.16; hb.alpha = 0;
			mIds.Push(hid);

			let pb = dMesh(dShape(kind, span), dSkin("I"), i, 3, D_WHITE, false, true);
			pb.w = pb.h = 2.0; pb.roll = -at;
			mPlates.Push(pb.id);

			let it = pmo.FindInventory(mTypes[i]);
			let held = Weapon(it);
			if (role == ROLE_ITEMS || role == ROLE_BACK || role == ROLE_MORE || role >= ROLE_PLACE) held = null;

			// its name
			string nm = (i < mCardLabel.Size() && mCardLabel[i].Length() > 0) ? mCardLabel[i]
				: held ? shownTag(held) : "" .. GetDefaultByType(mTypes[i]).GetTag();
			if (role == ROLE_SLOT && i < mSlotCount.Size()) nm = String.Format("%d WEAPONS", mSlotCount[i]);
			else if (role == ROLE_BACK) nm = "BACK";
			else if (role == ROLE_MORE) nm = "MORE";
			else if (role == ROLE_ITEMS) nm = String.Format("%d ITEMS", mSlotCount[i]);

			// what is left
			int rounds = itemCounted(i) ? (rip ? -1 : itemCount(it)) : ammoLoaded(held);
			if (cv("wr_ammo", 1.0) <= 0.0) rounds = -1;
			color acol = rounds == 0 ? color(COLOR_AMMO_DRY) : dAmmoColour(held);
			if (onItems() && mItemOnly == ONLY_GADGETS && rounds > 0) acol = dKindColour(dFam(i));

			// how much room there is for things that stand upright in it
			double mid = kind == 0 ? 0.745 : (r0 + r1) * 0.5;
			double chord = 2.0 * mid * tan(min(span, 100) * 0.5), room = min(chord / max(abs(cs), 0.05), (r1 - r0) / max(abs(sn), 0.05)) * (kind == 0 ? 0.88 : 0.84);
			double cx = sn * mid, cy = cs * mid;
			if (kind == 0 && cs < 0) cy -= cs * 0.025;         // (at the bottom the numbers are next to the rim: a little up)
			bool own = false;
			if (it && mPage == PAGE_WEAPONS && held && cv("wr_marker", 1.0) > 0.0) own = heldWhere(held.GetClass()) != 0;
			color ncol = own ? color(0xFFF3D8) : dHue();
			string note = i < mPartNote.Size() && role >= ROLE_PLACE ? mPartNote[i] : "";       // (parts of a gun: what is on, how many fit)
			bool bare = role >= ROLE_PLACE && mPartCls[i] == "";
			if (bare) ncol = dDim();

			double bw, bh, py;
			if (kind != 0)      { bw = 0.19; bh = 0.112; py = 0.036; }
			else if (rip)       { bw = 0.36; bh = 0.30;  py = 0.040; }
			else                { bw = 0.36; bh = 0.19;  py = 0.078; }
			bw = min(bw, room);
			if (rip) room *= 0.72;             // (his orders' names stand further in, where a wedge is narrower)
			bool twice = kind == 0 && dWants2(nm, 0.050, room);
			if (twice && !rip) { bh = 0.17; py = 0.092; }
			TextureID pic = dPicture(i, it);
			if (role == ROLE_BACK || role == ROLE_MORE || bare) pic.SetInvalid();
			if (pic.IsValid())
			{
				Vector2 sz = TexMan.GetScaledSize(pic);
				if (sz.x > 0 && sz.y > 0)
				{
					double k = min(bw / sz.x, bh / sz.y);
					int pid = wr_BB.AddBillboardPersistent((0, 0, 0), 1, 1, 0, 0, wr_BB.BBF_FIXED, wr_BB.BB_TEXTURE, 0, D_WHITE, wr_BB.BBFL_NOHIT, 0, TexMan.GetName(pic));
					mDPic[i] = mDBits.Size();
					let b = dBit(pid, i, 12);
					b.w = sz.x * k; b.h = sz.y * k; b.x = cx; b.y = cy + py;
					double lo, hi;
					[lo, hi] = dSpanAt(cx, b.y, b.h, at, span, kind);
					if (hi - lo > 0.05)
					{
						if (b.w > hi - lo) { b.h *= (hi - lo) / b.w; b.w = hi - lo; }
						b.x = clamp(cx, lo + b.w * 0.5, max(lo + b.w * 0.5, hi - b.w * 0.5));
					}
				}
			}
			if (kind != 0)
			{
				string all = rounds >= 0 ? String.Format("%s %d", nm, rounds) : nm;
				bool two = dWants2(all, 0.038, room);
				let t = dText(i, 16, cx, cy - (two ? 0.062 : 0.056), two ? 0.076 : 0.038, room);
				mDName[i] = mDBits.Size() - 1; mDNameCol[i] = rounds == 0 ? int(acol) : int(ncol);
				dSay(t, two ? dTwo(all) : all, rounds == 0 ? acol : ncol);
				dSeat(t, cx, at, span, kind);
			}
			else
			{
				let t = dText(i, 16, cx, cy - (rip ? 0.162 : twice ? 0.068 : 0.064), twice ? 0.096 : 0.050, room);
				mDName[i] = mDBits.Size() - 1; mDNameCol[i] = int(ncol);
				if (note != "")
				{
					bool now = note ~== "On now" || note ~== "Empty";
					mDNum[i] = mDBits.Size(); mDNumCol[i] = now ? D_GREEN : int(dDim());
					let a = dText(i, 16, cx, cy - (twice ? 0.150 : 0.124), 0.044, room);
					dSay(a, note.MakeUpper(), color(mDNumCol[i]));
					dSeat(a, cx, at, span, kind);
				}
				dSay(t, twice ? dTwo(nm) : nm, ncol);
				dSeat(t, cx, at, span, kind);
				if (rounds >= 0) { mDNum[i] = mDBits.Size(); mDNumCol[i] = int(acol); let a = dText(i, 16, cx, cy - (twice ? 0.152 : 0.127), 0.056, room); string say = held && !itemCounted(i) ? ammoText(held, rounds) : String.Format("%d", rounds); say.Replace("|", "/"); dSay(a, say, acol); dSeat(a, cx, at, span, kind);
					int cut = say.IndexOf("/");
					if (cut > 0 && a.h < 0.042) { a.maxw = room; dSay(a, say.Left(cut), acol); dFit(a); dSeat(a, cx, at, span, kind); }      // (no room for both on a full wheel: what is in the gun, to be read; the card has the rest)
 }
			}

			// the line at its rim: how full
			double frac = rounds >= 0 && held && !itemCounted(i) ? ammoLoadedFrac(held) : -1;     // (a gadget's count says it)
			if (frac > 0)
			{
				int most = clamp(span - 4, 1, 120), deg = clamp(int(most * min(frac, 1.0) + 0.5), 1, most);
				let g = dMesh(String.Format("a%d", deg), "WROWHT", i, 7, acol, true);
				g.w = g.h = kind == 2 ? 2.0 * 0.778 : 2.0;
				g.roll = -(at - span * 0.5 + 2 + deg * 0.5);
			}

			mBaseColor.Push(COLOR_IDLE);
			mShadows.Push(0); mAccents.Push(0); mLabels.Push(0); mLabelH.Push(1); mFaces.Push(0); mIcons.Push(0); mIconW.Push(1); mIconH.Push(1);
			mAmmoW.Push(1); mMarks.Push(0); mLockMarks.Push(0); mSlotNums.Push(0); mStackBadges.Push(0); mGauges.Push(0); mAmmos.Push(0);
			mCardX.Push(0); mCardY.Push(0); mCardZ.Push(0);
		}
	}
	private static color dAmmoColour(Weapon w)
	{
		int a = wr_GunLook.AmmoColour(w);
		return a >= 0 ? wr_GunLook.Rgb(a) : color(wr_GunLook.AMMO_NEUTRAL);
	}
	private void discTint(int card, bool lit)
	{
		if (card < 0 || card >= mPlates.Size()) return;
		wr_BB.SetBillboardText(mPlates[card], dSkin(lit ? "L" : "I"));
		if (card < mDName.Size() && mDName[card] >= 0) wr_BB.UpdateBillboard(mDBits[mDName[card]].id, 0, lit ? D_WHITE : mDNameCol[card]);
		if (card < mDNum.Size() && mDNum[card] >= 0) wr_BB.UpdateBillboard(mDBits[mDNum[card]].id, 0, lit ? D_WHITE : mDNumCol[card]);
		if (!lit) dDropProp();
	}

	// ---- the model that turns in the lit wedge ------------------------------------------------------------------------------

	private void dDropProp()
	{
		if (mDProp) mDProp.Destroy();
		mDProp = null; mDPropCard = -1;
	}
	private void dTickProp(PlayerPawn pmo, int hc, double R)
	{
		if (hc < 0 || mDPic[hc] < 0) return;
		let pb = mDBits[mDPic[hc]];
		if (!mDProp && !multiplayer && mHoverTics == 3 && cvBool("wr_models", true))
		{
			Class<Actor> c = mTypes[hc];
			int m = dBook().Model(c);
			if (m < 0) return;
			let a = Actor.Spawn(c, pmo.pos, NO_REPLACE);
			if (!a) return;
			a.bSpecial = false; a.bNoGravity = true; a.bNoTonAutomap = true; a.bBright = true; a.bNoInteraction = true;
			a.vel = (0, 0, 0);
			a.A_ChangeLinkFlags(1);
			a.SetStateLabel('Spawn');
			mDProp = a; mDPropCard = hc; mDPropNum = m;
		}
		if (!mDProp || mDPropCard != hc) return;
		let k = dBook();
		double wide = max(k.mNum[mDPropNum], 0.1), tall = max(k.mNum[mDPropNum + 1], 0.1);
		double cx = k.mNum[mDPropNum + 2], cy = k.mNum[mDPropNum + 3], cz = k.mNum[mDPropNum + 4];
		double big = mDKind[hc] ? 0.17 : 0.32, high = mDKind[hc] ? 0.115 : 0.18;
		double s = min(big * R / wide, high * R / tall);
		double ma = mDYaw + 90 + mHoverTics * cv("wr_model_spin", 1.5);
		Vector3 at = dPoint(pb.x, pb.y, hc) + mDN * (wide * s * 0.5 + 0.5);
		at.x -= (cx * cos(ma) - cy * sin(ma)) * s;
		at.y -= (cx * sin(ma) + cy * cos(ma)) * s;
		at.z -= cz * s;
		mDProp.SetOrigin(at, mHoverTics > 3);
		mDProp.scale = (s, s);
		mDProp.angle = ma;
		wr_BB.SetBillboardAlpha(pb.id, 0);
	}

	// ---- placed, every tic --------------------------------------------------------------------------------------------------

	Vector3 mDC, mDR, mDU, mDN;       // the wheel's middle, its right, its up and the way it faces
	double mDYaw, mDTilt, mDRad;

	static double dStretch() { return level.pixelstretch > 0 ? level.pixelstretch : 1.2; }
	private Vector3 dUp(double by) const { Vector3 u = mDU * by; u.z /= dStretch(); return u; }
	private Vector3 dPoint(double x, double y, int card)
	{
		// The world is drawn 1.2 times as tall as it is; a model's own shape is not. So a wedge comes out round, and what is set on
		// it has to be set that much lower (the launch of 2026-12-28: Rip stood on the rim).
		Vector3 v = mDC + mDR * (x * mDRad) + dUp(y * mDRad);
		if (card >= 0 && card < mDOut.Size() && mDOut[card] > 0)
		{
			double at = mDAt2[card] * 0.5, e = mDOut[card];
			v += mDN * (0.012 * e * mDRad);                    // (a little nearer: it lights up inside its frame, and does not leave it)
		}
		return v;
	}

	// LIFE (owner 2026-12-28: "yeah we need some life to the menu"). The wheel itself never moves; the light does. It runs round the rim, fast as the wheel opens and then slowly; the lit wedge
	// breathes; the picture in light flickers as such a thing would; and a part that goes on flashes its wedge white, with sparks.
	private void dLife(int hc)
	{
		double t = level.maptime;
		bool fresh = mOpenTics < 16;
		if (mDFlashTic > 0) --mDFlashTic;
		if (mDRun)
		{
			mDRunAt += fresh || mDFlashTic > 0 ? 22 : 2.5;
			if (mDRunAt >= 360) mDRunAt -= 360;
			mDRun.roll = -mDRunAt;
			mDRun.alpha = fresh || mDFlashTic > 0 ? 1.0 : 0.6;
		}
		if (mDHolo) mDHolo.alpha = (level.maptime * 7) % 97 < 3 ? 0.45 : 0.88 + 0.12 * sin(t * 11);
		if (mDSpark >= 0 && mDSpark < mCardX.Size()) sparks(cardPos(mDSpark), dHue(), 0.8);
		mDSpark = -1;
		if (!mDGlow) return;
		bool flash = mDFlashTic > 0 && mDFlashCard >= 0 && mDFlashCard < mDSpan.Size();
		int card = flash ? mDFlashCard : hc;
		if (card < 0 || card >= mDSpan.Size()) { mDGlow.alpha = 0; return; }
		if (card != mDGlow.card)
		{
			mDGlow.card = card;
			wr_BB.SetBillboardMesh(mDGlow.id, dShape(mDKind[card], mDSpan[card]));
			mDGlow.roll = -mDAt2[card] * 0.5;
		}
		wr_BB.UpdateBillboard(mDGlow.id, 0, flash ? color(D_WHITE) : dHue());
		mDGlow.alpha = flash ? 0.9 * mDFlashTic / D_FLASH : 0.08 + 0.06 * sin(t * 9);
	}

	// ---- two guns side by side ----------------------------------------------------------------------------------------------

	// The other hand rests on another gun's wedge while this one points at a gun: that gun, else null. (The old ring's two-hand compare, tickTwoHand; a third of a second, so a hand passing by is not one)
	private Weapon dOtherGun(PlayerPawn pmo, int hc)
	{
		Class<Weapon> b = null;
		if (hc >= 0 && roleOf(hc) == ROLE_GUN && eitherHand() && mPage == PAGE_WEAPONS && wheelNow() == 0)
		{
			int oid; Vector2 uv; Vector3 o, dir;
			[o, dir] = ringRay(pmo, mPokeHand == 1 ? 0 : 1);
			[oid, uv] = wr_BB.AimBillboard(o, dir, POINTER_RANGE);
			int oc = oid == 0 || oid == mSheetHit ? -1 : cardIndexOf(oid);
			if (oc >= 0 && oc != hc && roleOf(oc) == ROLE_GUN) b = (Class<Weapon>)(mTypes[oc]);
		}
		if (b != mDCmpB) mDCmpTics = 0;
		mDCmpB = b;
		if (!b || ++mDCmpTics < 12) return null;
		return Weapon(pmo.FindInventory(b));
	}
	// a line of the two: more: more is better. A number under 0: it has none
	private void dVs(string label, double a, double b, string fa, string fb, bool more = true)
	{
		if (mDRowN >= D_ROWS || mDRowN >= mDRowM.Size() || (a < 0 && b < 0)) return;
		mDBar[mDRowN] = -1;
		let l = mDRowL[mDRowN]; let r = mDRowR[mDRowN]; let m = mDRowM[mDRowN];
		bool one = a >= 0 && b >= 0 && a != b, left = (a > b) == more;
		dSay(l, a < 0 ? "-" : fa, one && left ? color(D_GREEN) : dHue());
		dSay(r, b < 0 ? "-" : fb, one && !left ? color(D_GREEN) : dHue());
		dSay(m, label.MakeUpper(), dDim());
		l.maxw = r.maxw = 0.25; m.maxw = 0.28;
		dFit(l); dFit(r); dFit(m);
		++mDRowN;
	}
	private void dVersus(Weapon a, Weapon b)
	{
		let l = mDRowL[0]; let r = mDRowR[0];
		dSay(l, shownTag(a).MakeUpper(), color(D_WHITE)); dSay(r, shownTag(b).MakeUpper(), color(D_WHITE));
		l.maxw = r.maxw = 0.38; dFit(l); dFit(r);
		mDBar[0] = -1; mDRowN = 1;
		int x = ammoLoaded(a), y = ammoLoaded(b);
		dVs("Loaded", x, y, String.Format("%d", x), String.Format("%d", y));
		x = ammoReserve(a); y = ammoReserve(b);
		dVs("Spare", x, y, String.Format("%d", x), String.Format("%d", y));
		bool oa, ob; int ka, sa, ha, kb, sb, hb;
		[oa, ka, sa, ha] = wr_StatTracker.BasicsOf(a);
		[ob, kb, sb, hb] = wr_StatTracker.BasicsOf(b);
		dVs("Kills", oa ? ka : -1, ob ? kb : -1, String.Format("%d", ka), String.Format("%d", kb));
		x = oa && sa > 0 ? ha * 100 / sa : -1; y = ob && sb > 0 ? hb * 100 / sb : -1;
		dVs("Hits", x, y, String.Format("%d%%", x), String.Format("%d%%", y));
		int la, ta, lb, tb;
		[oa, la, ta] = wr_StatTracker.DamageOf(a);
		[ob, lb, tb] = wr_StatTracker.DamageOf(b);
		dVs("Damage", oa ? ta : -1, ob ? tb : -1, la == ta ? String.Format("%d", ta) : String.Format("%d-%d", la, ta), lb == tb ? String.Format("%d", tb) : String.Format("%d-%d", lb, tb));
		double ra, rb;
		[oa, ra] = wr_StatTracker.RofOf(a);
		[ob, rb] = wr_StatTracker.RofOf(b);
		dVs("Shots/sec", oa ? ra : -1, ob ? rb : -1, String.Format("%.1f", ra), String.Format("%.1f", rb));
	}

	private void discLayout(PlayerPawn pmo, Vector3 wrist, double sc)
	{
		// IT STAYS WHERE IT OPENED, facing as it did then (owner 2026-12-28: "the wheel pivots when drawn, it needs to lock us in place"). It was turned to his eyes every tic, so it swung with his head.
		// The old ring's own rule still brings it round when he has turned well away (Follow: layout moves mAnchor and mAnchorYaw together). And it does not bob: what is pointed at holds still
		double viewYaw = mHaveAnchor ? mAnchorYaw : pmo.angle, rise = cv("wr_rise", 2.0) * sc;
		mDTilt = cv("wr_tilt", 12.0); mDYaw = viewYaw + 180; mDRad = discR(sc);
		double cy = cos(mDYaw), sy = sin(mDYaw), ct = cos(mDTilt), st = sin(mDTilt);
		mDR = (-sy, cy, 0); mDU = (-cy * st, -sy * st, ct); mDN = mDR cross mDU;
		mDC = wrist + (0, 0, rise);
		mLastRingR = mDRad * 0.78;

		double warn = 1.0;
		int warnTics = int(cv("wr_warn_tics", 25.0));
		if (warnTics > 0 && mLockTics < warnTics) warn = clamp(double(mLockTics) / warnTics, 0.15, 1.0);

		int hc = cardIndexOf(mHovered), n = mIds.Size();
		for (int i = 0; i < n && i < mDOut.Size(); ++i)
		{
			double want = i == hc ? 1.0 : 0.0;
			mDOut[i] += (want - mDOut[i]) * 0.45;
			if (abs(want - mDOut[i]) < 0.01) mDOut[i] = want;
			double at = mDAt2[i] * 0.5, mid = mDKind[i] == 0 ? 0.745 : mDKind[i] == 1 ? 0.8825 : 0.6275;
			Vector3 p = dPoint(sin(at) * mid, cos(at) * mid, i);
			mCardX[i] = p.x; mCardY[i] = p.y; mCardZ[i] = p.z;
		}
		dLife(hc);
		for (int i = 0; i < mGroups.Size(); ++i) wr_BB.SetBillboardGroupOrigin(mGroups[i], mDC);
		for (int i = 0; i < mDBits.Size(); ++i)
		{
			let b = mDBits[i];
			bool gone = mWebOpen && b.card == -1;                 // RSQ Tactical Rig's holsters are up: they stand where the card does
			double q = b.card == -1 ? D_CARD : 1.0;
			wr_BB.MoveBillboard(b.id, dPoint(b.x * q, b.y * q, b.card));
			wr_BB.ResizeBillboard(b.id, gone ? 0 : b.w * q * mDRad, gone ? 0 : b.h * q * mDRad);
			wr_BB.OrientBillboard(b.id, mDYaw, mDTilt, wr_BB.BBF_FIXED);
			wr_BB.RollBillboard(b.id, b.roll);
			wr_BB.SetBillboardAlpha(b.id, b.alpha * warn);
		}
		dTickProp(pmo, hc, mDRad);

		Vector3 eye = pmo.pos + (0, 0, pmo.player.viewheight);
		double pw = 4.2 * sc, ph = 3.0 * sc;
		if (mExpanded >= 0 && mExpanded < n)                       // RSQ Grenade's kinds, fanned out of its wedge as from its card
			layoutExpansion(90 - mDAt2[mExpanded] * 0.5, fanSpread(n), cardPos(mExpanded) + mDN * 1.5, mDR, mDYaw, mDTilt, pw, ph, pw * 1.25);
		webLayout(pmo, wrist, viewYaw, mDTilt, rise, mDRad * 0.78, pw, ph, eye);
	}

	// ---- the data card ------------------------------------------------------------------------------------------------------

	private void discBuildSheet()
	{
		let hub = dMesh("hub", dSkin("H"), -1, 9, D_WHITE, false, true);
		hub.w = hub.h = 2.0;
		mSheetPlate = hub.id;
		mSheetHit = wr_BB.AddBillboardPersistent((0, 0, 0), 1, 1, 0, 0, wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0, COLOR_IDLE, 0, 0, "");
		wr_BB.SetBillboardSector(mSheetHit, 0, 1, 0, 360);
		let hb = dBit(mSheetHit, -1, 0, false);
		hb.w = hb.h = 2.0 * 0.545; hb.alpha = 0;
		let tr = dMesh(String.Format("h%d", D_ARC), "WROWHT", -1, 10, D_WHITE, true);
		tr.w = tr.h = 2.0; tr.alpha = 0.10;
		mDArcBit = mDBits.Size();
		let arc = dMesh("h4", "WROWHT", -1, 11, D_WHITE, true);
		arc.w = arc.h = 2.0;
		mDTitle  = dText(-1, 14, 0, 0.300, 0.100, 0.70);
		mDSub    = dText(-1, 14, 0, 0.205, 0.040, 0.80);
		mDBig    = dText(-1, 14, 0, 0.112, 0.124, 0.44, -1);
		mDBigLab = dText(-1, 14, 0, 0.096, 0.046, 0.36, -1);
		for (int i = 0; i < D_ROWS; ++i)
		{
			mDRowL.Push(dText(-1, 14, -0.40, 0, 0.042, 0, -1));
			mDRowR.Push(dText(-1, 14, 0.40, 0, 0.042, 0, 1));
			mDRowM.Push(dText(-1, 14, 0, 0, 0.034, 0.28));
		}
		int hid = wr_BB.AddBillboardPersistent((0, 0, 0), 1, 1, 0, 0, wr_BB.BBF_FIXED, wr_BB.BB_TEXTURE, 0, dHue(), wr_BB.BBFL_NOHIT | wr_BB.BBFL_SHADED, 0, "WROBLK");
		mDHolo = dBit(hid, -1, 14); mDHolo.w = mDHolo.h = 0; mDHolo.s = "";
		for (int i = 0; i < 4 && wheelNow() == 3; ++i)
		{
			for (int k = 0; k < 3; ++k)
			{
				int q = wr_BB.AddBillboardPersistent((0, 0, 0), 1, 1, 0, 0, wr_BB.BBF_FIXED, wr_BB.BB_TEXTURE, 0, k == 1 ? color(D_GREEN) : k == 2 ? color(D_WHITE) : dDim(), wr_BB.BBFL_NOHIT | wr_BB.BBFL_SHADED, 0, "WROWHT");
				let bb = dBit(q, -1, 13 + k); bb.w = bb.h = 0;
				if (k == 1) mDBarF.Push(bb); else if (k == 2) mDBarN.Push(bb); else mDBarT.Push(bb);
			}
		}
		for (int i = 0; i < D_BODY; ++i) mDLine.Push(dText(-1, 14, 0, 0, 0.048, 0.84));
		mDCapL = dText(-1, 14, -0.025, -0.320, 0.028, 0.33, 1);
		mDCapR = dText(-1, 14, 0.025, -0.320, 0.028, 0.33, -1);
		mDNavL = dText(-1, 14, -0.025, -0.364, 0.038, 0.32, 1);
		mDNavR = dText(-1, 14, 0.025, -0.364, 0.038, 0.32, -1);
		mDPg   = dText(-1, 14, 0, -0.432, 0.030, 0.44);
		mSheetShown = null; mSheetValid = false; mSheetItem = 0; mSheetUsed = 0;
		mDShownTic = -1000; mDShownCard = -2;
	}

	private void dRow(string label, string value, color col = 0xFFFFFF)
	{
		if (mDRowN >= D_ROWS) return;
		mDBar[mDRowN] = -1; mDBarNow[mDRowN] = -1;
		if (col == color(D_WHITE)) col = dHue();
		dSay(mDRowL[mDRowN], label.MakeUpper(), dDim());
		dSay(mDRowR[mDRowN], value.MakeUpper(), col);
		// the two share the line: too long together, both get smaller by as much
		let l = mDRowL[mDRowN]; let r = mDRowR[mDRowN];
		l.maxw = r.maxw = 0; dFit(l); dFit(r);
		if (l.w + r.w > 0.77) { double k = 0.77 / (l.w + r.w); l.maxw = l.w * k; r.maxw = r.w * k; dFit(l); dFit(r); }
		++mDRowN;
	}
	// words over as many lines as they need, as big as leaves room for them
	private void dWords(string text, double high)
	{
		Array<string> w, l;
		text.Split(w, " ", TOK_SKIPEMPTY);
		double h = 0.048;
		for (int q = 0; q < 7; ++q)
		{
			h = 0.048 - q * 0.003;
			l.Clear();
			string cur = "";
			for (int i = 0; i < w.Size(); ++i)
			{
				string next = cur == "" ? w[i] : cur .. " " .. w[i];
				if (cur != "" && wr_BB.MeasureBillboardText(next, h) > 0.82) { l.Push(cur); cur = w[i]; }
				else cur = next;
			}
			if (cur != "") l.Push(cur);
			if (l.Size() <= D_BODY && l.Size() * h * 1.18 <= high) break;
		}
		mDPitch = h * 1.18;
		mDLineN = min(l.Size(), D_BODY);
		for (int i = 0; i < mDLineN; ++i) { mDLine[i].th = h; dSay(mDLine[i], l[i], dHue()); dFit(mDLine[i]); }
	}
	private void dArc(double frac, color col)
	{
		int deg = frac <= 0 ? 0 : clamp(int(D_ARC * min(frac, 1.0) / 4 + 0.5), 1, D_ARC / 4) * 4;
		let b = mDBits[mDArcBit];
		b.alpha = deg ? 1.0 : 0.0;
		if (!deg) return;
		wr_BB.SetBillboardMesh(b.id, String.Format("h%d", deg));
		wr_BB.UpdateBillboard(b.id, 0, col);
		b.roll = -(-D_ARC * 0.5 + deg * 0.5);
	}

	// the gun the card is about: the one under the hand as that hand would get it, else the one in the hand
	private Weapon dShownGun(PlayerPawn pmo, int hc)
	{
		Class<Weapon> want = HoveredClass();
		if (hc >= 0 && hc < mTypes.Size()) want = (Class<Weapon>)(mTypes[hc]);
		int hand = eitherHand() ? mPokeHand : ((mRigHand == 1) ? 1 : 0);
		Weapon shown = null;
		if (want)
		{
			Class<Weapon> rc; int rh;
			[rc, rh] = resolvePick(pmo, want, hand);
			if (rc) shown = Weapon(pmo.FindInventory(rc));
			if (!shown) shown = Weapon(pmo.FindInventory(want));
		}
		return shown ? shown : (hand == 1 ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon);
	}

	private void discSheet(PlayerPawn pmo)
	{
		if (!mDTitle) return;
		int hc = cardIndexOf(mHovered), whl = wheelNow();
		if (hc >= 0) mDLast = hc;
		else if (mHovered != 0 && mHovered == mSheetHit && mDLast < mTypes.Size()) hc = mDLast;
		int role = hc >= 0 ? roleOf(hc) : ROLE_GUN;
		Weapon w = (hc < 0 && whl != 0) ? null : role == ROLE_GUN ? dShownGun(pmo, hc) : null;
		Class<Actor> cls = w ? w.GetClass() : null;
		Weapon other = w ? dOtherGun(pmo, hc) : null;
		if (!w) mDCmpTics = 0;
		Class<Weapon> otherCls = other ? other.GetClass() : null;
		if (hc == mDShownCard && otherCls == mDShownCmp && mDPage == mDShownPage && cls == mDShownCls && level.maptime - mDShownTic < SHEET_TICK) return;
		mDShownCard = hc; mDShownPage = mDPage; mDShownCls = cls; mDShownTic = level.maptime; mDShownCmp = otherCls;
		for (int i = 0; i < mDRowM.Size(); ++i) dSay(mDRowM[i], "");

		mDRowN = 0; mDLineN = 0;
		string title = "", sub = "", big = "", bigLab = "", about = "";
		color bigCol = D_WHITE;
		double frac = 0; color fcol = D_WHITE;
		int pages = 1;
		bool small = false;                    // rows under words, not under a number

		if (whl == 3) [title, sub] = dPartCard(pmo, hc);          // the parts of a gun (wr_q_parts.zs)
		else if (other && w && !isGadget(cls)) { title = "Compare"; dVersus(w, other); }
		else if (w && !isGadget(cls))
		{
			pages = 2;
			title = shownTag(w);
			int hk = HoveredKind();
			if (hk >= 0) title = KindName(hk);
			sub = dSubOf(w);
			frac = ammoLoadedFrac(w); fcol = dAmmoColour(w);
			if (mDPage == 0) [big, bigLab, bigCol] = dGunFront(w);
			else dGunBack(pmo, w);
		}
		else if (w || role == ROLE_ITEM)
		{
			Inventory it = w ? Inventory(w) : pmo.FindInventory(mTypes[hc]);
			[title, about] = itemWords(it);
			if (whl == 1)
			{
				if (title.Left(5) ~== "Rip: ") title = title.Mid(5);
				if (it) about = ripAbout(it.GetClassName(), it.GetTag());
				small = true;
			}
			else
			{
				int have = itemCount(it);
				sub = String.Format("YOU HAVE %d", have);
				if (it && it.MaxAmount > 0) { frac = double(have) / max(have, w && w.Ammo1 ? w.Ammo1.MaxAmount : it.MaxAmount); fcol = dKindColour(dKindOf(it.GetClass())); }
			}
		}
		else if (hc >= 0) { title = role == ROLE_BACK ? "Back" : role == ROLE_MORE ? "More" : role == ROLE_ITEMS ? "Items" : "Weapons"; }
		else if (whl == 1) { title = "Rip"; about = "Point at an order."; small = true; }
		else if (whl == 2) { title = "Items"; about = "Point at one to see what it does."; }
		else title = "Empty hand";

		if (about != "") dWords(about.MakeUpper(), small ? 0.31 : 0.40);
		if (small) [frac, fcol] = dRipNow();

		title = title.MakeUpper();
		bool two = dWants2(title, 0.082, 0.70);
		mDTitle.th = two ? 0.150 : 0.100; mDTitle.y = two ? 0.312 : 0.300;
		dSay(mDTitle, two ? dTwo(title) : title); dFit(mDTitle);
		dSay(mDSub, sub.MakeUpper(), dDim());
		if (whl != 3) dHoloSet("");
		dSay(mDBig, big, bigCol); dSay(mDBigLab, bigLab.MakeUpper(), dDim());
		if (big != "")                          // the number and its word, as one thing in the middle
		{
			double wide = mDBig.w + 0.025 + mDBigLab.w;
			mDBig.tx = -wide * 0.5; dFit(mDBig);
			mDBigLab.tx = mDBig.tx + mDBig.w + 0.025; dFit(mDBigLab);
		}
		double top = big != "" ? 0.020 : 0.140;
		if (mDLineN)
		{
			top = sub != "" ? 0.125 : 0.180;
			for (int i = 0; i < mDLineN; ++i) mDLine[i].y = top - i * mDPitch;
			top -= mDLineN * mDPitch + 0.015;
		}
		double step = 0.052;
		if (whl == 3) { step = 0.060; top = -0.055; }
		else if (other) { step = 0.060; top = 0.195; }
		for (int i = 0; i < mDRowM.Size(); ++i) mDRowM[i].y = top - i * step;
		for (int i = 0; i < D_ROWS; ++i)
		{
			if (i >= mDRowN) { dSay(mDRowL[i], ""); dSay(mDRowR[i], ""); }
			mDRowL[i].y = mDRowR[i].y = top - i * step;
		}
		for (int i = 0; i < mDBarT.Size() && i < mDBarF.Size(); ++i)
		{
			bool on = i < mDRowN && mDBar[i] >= 0;
			let t = mDBarT[i]; let f = mDBarF[i];
			let now = mDBarN[i];
			t.w = f.w = now.w = 0;
			if (!on) continue;
			t.w = 0.80; t.h = 0.004; t.y = f.y = top - i * step - 0.029;
			f.w = 0.80 * clamp(mDBar[i] * 0.5, 0.02, 1.0); f.h = 0.013; f.x = -0.40 + f.w * 0.5;      // (the plain one is the middle)
			wr_BB.UpdateBillboard(f.id, 0, mDBarCol[i]);
			if (mDBarNow[i] >= 0) { now.w = 0.010; now.h = 0.024; now.x = -0.40 + 0.80 * clamp(mDBarNow[i] * 0.5, 0.0, 1.0); now.y = t.y; }
		}
		for (int i = mDLineN; i < D_BODY; ++i) dSay(mDLine[i], "");
		dArc(frac, fcol);

		string l = "", r = "";
		if (whl == 3 && mPartAt >= 0) { l = "BACK"; r = "DONE"; }
		else if (mPage == PAGE_WEAPONS && threeWheels())
		{
			int next = wheelBy(pmo, whl, 1), prev = wheelBy(pmo, whl, -1);
			if (next != whl) { l = wheelName(prev); r = wheelName(next); }
		}
		dSay(mDCapL, l == "" ? "" : "OFF HAND", dDim()); dSay(mDCapR, r == "" ? "" : "MAIN HAND", dDim());
		dSay(mDNavL, l, dHue()); dSay(mDNavR, r, dHue());
		dSay(mDPg, pages > 1 ? String.Format("ALT FIRE: %d/%d", mDPage + 1, pages) : "", dDim());
	}

	private string dSubOf(Weapon w)
	{
		string s = "";
		bool isLD; int rarity;
		[isLD, rarity] = wr_CompatLegenDoom.RarityOf(w);
		if (isLD) s = wr_CompatLegenDoom.RarityWord(rarity);
		int slot = glSlotOf(w);
		if (slot >= 0 && slot <= 9) s = s == "" ? String.Format("SLOT %d", slot) : String.Format("%s  SLOT %d", s, slot);
		let p = players[consoleplayer];
		if (p.ReadyWeapon == w) s = s .. "  IN MAIN HAND";
		else if (p.OffhandWeapon == w) s = s .. "  IN OFF HAND";
		return s;
	}

	// PAGE ONE: what is in it and how it does
	private string, string, color dGunFront(Weapon w)
	{
		string big = "", lab = "";
		color col = D_WHITE;
		if (w.Ammo1 || w.Ammo2)
		{
			int loaded = ammoLoaded(w);
			if (loaded < 0 && w.Ammo2) loaded = w.Ammo2.Amount;
			loaded = max(loaded, 0);
			big = String.Format("%d", loaded); lab = hasMagazine(w) ? "Loaded" : ammoLabel(w);
			col = loaded == 0 ? color(COLOR_AMMO_DRY) : dAmmoColour(w);
			int back = ammoReserve(w);
			if (back >= 0) dRow("Reserve", String.Format("%d", back));
			int use = w.default.AmmoUse1;
			if (use > 1) dRow("Shots left", String.Format("%d", loaded / use));
		}
		if (cv("wr_sheet_stats", 1.0) > 0.0)
		{
			int src; double c;
			[src, c] = wr_Stats.Condition(w);
			int pct = src == wr_Stats.SRC_DECLARED ? int(c) : -1;       // (a set that keeps it itself. RSQ Gun Cards is gone: owner 2026-12-28)
			if (pct >= 0) dRow("Condition", String.Format("%d%%", pct), pct < 20 ? color(0xFF6C5C) : pct < 50 ? color(D_GOLD) : color(D_GREEN));
			string mode = wr_Stats.FireMode(w);
			if (mode != "") dRow("Fire mode", mode);
		}
		bool ok; int k, s, h;
		[ok, k, s, h] = wr_StatTracker.BasicsOf(w);
		if (ok) dRow("Kills / hit", String.Format("%d / %d%%", k, s > 0 ? h * 100 / s : 0));
		if (mDRowN < 5 && cvBool("wr_level_stats", false))
		{
			[ok, k, s, h] = wr_StatTracker.LevelBasicsOf(w);
			if (ok) dRow("This level", String.Format("%d / %d%%", k, s > 0 ? h * 100 / s : 0));
		}
		return big, lab, col;
	}

	// PAGE TWO (owner 2026-12-28): the holster, the head shots, Gun Bonsai's list; and LegenDoom's effect
	private void dGunBack(PlayerPawn pmo, Weapon w)
	{
		Service svc;
		let it = RSQWR_Lookup.Find("RSQTR_RigService");
		while (svc = it.Next())
		{
			int r = svc.GetInt("rig.holster", w.GetClassName(), 0, 0, pmo);
			dRow("Holster", r >= 0 ? svc.GetString("rig.regionname", "", r) : "None", r >= 0 ? dHue() : dDim());
			break;
		}
		bool ok; int k, s, h, hs;
		[ok, k, s, h] = wr_StatTracker.BasicsOf(w);
		if (ok) dRow("Fired", String.Format("%d", s));
		[ok, hs] = wr_StatTracker.HeadshotsOf(w);
		if (ok) dRow("Head shots", h > 0 ? String.Format("%d (%d%%)", hs, min(100, hs * 100 / h)) : String.Format("%d", hs));
		dGunParts(w);                                       // what its attachments do to it, all together
		string fx = wr_CompatLegenDoom.EffectsOf(w);
		if (fx.Length() > 0) dRow("Effect", fx, D_GOLD);
		if (cv("wr_sheet_bonsai", 1.0) > 0.0)
		{
			int lv = WR_Bonsai.Level(pmo, w);
			if (lv >= 0)
			{
				dRow("Gun Bonsai", String.Format("LV %d  %d%%", lv, clamp(WR_Bonsai.Progress(pmo, w) / 10, 0, 100)), D_GREEN);
				Array<String> names, classes; Array<int> levels, maxes; Array<bool> on;
				int n = WR_Bonsai.UpgradesFull(pmo, w, names, levels, maxes, classes, on);
				for (int i = 0; i < n; ++i)
				{
					if (mDRowN == D_ROWS - 1 && i < n - 1) { dRow("", String.Format("+%d more", n - i), dDim()); break; }
					dRow(names[i], WR_Bonsai.Numeral(levels[i]), on[i] ? color(0xA8E890) : dDim());
				}
			}
		}
		if (mDRowN == 0) dRow("Nothing more yet", "");
	}

	// RSQ Companion, asked by name: what he is doing, how he is, what he carries. Back: his health, for the arc
	private double, color dRipNow()
	{
		let it = RSQWR_Lookup.Find("RSQCO_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQCO_Service') break;
		if (!s || s.GetInt("here") != 1) return 0, D_WHITE;
		bool down = s.GetInt("down") == 1;
		string now = down ? "Down" : s.GetInt("fighting") == 1 ? "Fighting" : s.GetInt("staying") == 1 ? "Staying" : "Following";
		int hp = clamp(s.GetInt("health"), 0, 100);
		color c = down || hp < 30 ? color(0xFF6C5C) : hp < 60 ? color(D_GOLD) : color(D_GREEN);
		dRow("Right now", now, down ? c : color(D_WHITE));
		dRow("Health", String.Format("%d", hp), c);
		string gun = s.GetString("gun.class", "", 0);
		class<Actor> gc = gun;
		if (gc) dRow("His gun", GetDefaultByType(gc).GetTag());
		return hp / 100.0, c;
	}

	private void discPage()
	{
		if (!mOpen || !mDisc) return;
		if (!mDShownCls || isGadget(mDShownCls)) { feedback(Sound("wristrig/nope"), 0.35, 60); return; }
		mDPage = 1 - mDPage;
		feedback(Sound("wristrig/move"), 0.30, 40);
	}
}
