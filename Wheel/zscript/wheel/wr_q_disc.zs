// wr_q_disc.zs -- RSQ Wheel: THE WHEEL LOOK (wr_disc, on; owner 2026-12-28: "i like c but the datacard is important, plus we
// have RSQ Companion and his wheel, and the inventory/gadget wheel"; the card "in the middle, never covers a gun; holster, head
// shots and Bonsai list go on a second page").
//
//   A SOLID WHEEL. Every gun, order and gadget is a wedge of it (models/wrd, tools/gen_disc.py), the lit one slides out. The hand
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
//     theme <0 weapons | 1 orders | 2 gadgets> <T>                 plates WRO<T>I, WRO<T>L, WRO<T>H (T: one to three letters)
//     pic   <Class> <GRAPHIC>                                      its picture on the wheel
//     model <Class> <across> <tall> <x> <y> <z>                    its model as it lies on the floor, in map units, and its middle:
//                                                                  it turns in its wedge while a hand points at it
class wr_DiscBook play
{
	string mTheme[3];
	Map<String, String> mPic;     // by class name, small letters
	Map<String, int> mAt;
	Array<double> mNum;

	static wr_DiscBook Read()
	{
		let b = new("wr_DiscBook");
		b.mTheme[0] = "A"; b.mTheme[1] = "G"; b.mTheme[2] = "B";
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
				if (t[0] ~== "theme") b.mTheme[clamp(t[1].ToInt(), 0, 2)] = t[2];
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
	const D_RADIUS = 12.5;          // the wheel's radius in map units at Wheel Size 1: some 40 degrees of the view at 34 units
	const D_ONE_RING = 12;          // more than this many: two rings
	const D_MOST = 40;              // more guns than this: a card for each slot, as the old ring groups them
	const D_ARC = 240;              // degrees of the arc round the middle
	const D_ROWS = 8;
	const D_BODY = 6;
	const D_LABEL = 0xB9A998;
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
	Array<int> mDNum, mDNumCol;             // its number's place there, and the colour it has at rest (on the lit wedge it is white)
	Array<int> mDPic;                       // its picture's place in mDBits, -1 none
	int mDHubGrp, mDArcBit;
	wr_DiscBit mDTitle, mDSub, mDBig, mDBigLab, mDCapL, mDCapR, mDNavL, mDNavR, mDPg;
	Array<wr_DiscBit> mDRowL, mDRowR, mDLine;
	int mDRowN, mDLineN;
	int mDShownCard, mDShownPage, mDShownTic;
	Class<Actor> mDShownCls;
	Actor mDProp; int mDPropCard; int mDPropNum;

	clearscope static bool discOn() { let c = RSQWR_CvKeep.Find("wr_disc"); return !c || c.GetBool(); }
	static double discR(double sc) { return D_RADIUS * sc; }
	private wr_DiscBook dBook() { if (!mDBook) mDBook = wr_DiscBook.Read(); return mDBook; }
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
		mDAt2.Clear(); mDSpan.Clear(); mDKind.Clear(); mDOut.Clear(); mDPic.Clear(); mDNum.Clear(); mDNumCol.Clear();
		for (int i = 0; i < n; ++i) { mDAt2.Push(0); mDSpan.Push(0); mDKind.Push(0); mDOut.Push(0); mDPic.Push(-1); mDNum.Push(-1); mDNumCol.Push(0); }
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
				b.w = b.h = 2.0 * 1.065;
				b.roll = -(at + deg * 0.5);
			}
			first = last + 1;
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
	private void dClear()
	{
		dDropProp();
		for (int i = 0; i < mDBits.Size(); ++i) if (mDBits[i]) wr_BB.RemoveBillboard(mDBits[i].id);
		mDBits.Clear();
		mDTitle = null; mDSub = null; mDBig = null; mDBigLab = null; mDCapL = null; mDCapR = null; mDNavL = null; mDNavR = null; mDPg = null;
		mDLast = -1;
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
		bool rip = wheelNow() == 1;
		for (int i = 0; i < n; ++i)
		{
			int kind = mDKind[i], span = mDSpan[i], role = roleOf(i);
			double at = mDAt2[i] * 0.5, sn = sin(at), cs = cos(at);
			double r0 = kind == 1 ? 0.79 : 0.56, r1 = kind == 2 ? 0.78 : 1.0;

			// what the hand finds: the wedge, and a little past the rim
			int hid = wr_BB.AddBillboardPersistent((0, 0, 0), 1, 1, 0, 0, wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0, COLOR_IDLE, 0, 0, "");
			wr_BB.SetBillboardSector(hid, r0 / 1.08, kind == 2 ? r1 / 1.08 : 1.0, at, span);
			let hb = dBit(hid, -2, 0, false);
			hb.w = hb.h = 2.16; hb.alpha = 0;
			mIds.Push(hid);

			let pb = dMesh(dShape(kind, span), dSkin("I"), i, 3, D_WHITE, false, true);
			pb.w = pb.h = 2.0; pb.roll = -at;
			mPlates.Push(pb.id);

			let it = pmo.FindInventory(mTypes[i]);
			let held = Weapon(it);
			if (role == ROLE_ITEMS || role == ROLE_BACK || role == ROLE_MORE) held = null;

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
			double mid = kind == 0 ? 0.78 : (r0 + r1) * 0.5;
			double chord = 2.0 * mid * tan(min(span, 100) * 0.5), room = min(chord / max(abs(cs), 0.05), (r1 - r0) / max(abs(sn), 0.05)) * (kind == 0 ? 0.88 : 0.84);
			double cx = sn * mid, cy = cs * mid;
			bool own = false;
			if (it && mPage == PAGE_WEAPONS && held && cv("wr_marker", 1.0) > 0.0) own = heldWhere(held.GetClass()) != 0;
			color ncol = own ? color(D_GOLD) : color(0xF3E9DC);

			double bw, bh, py;
			if (kind != 0)      { bw = 0.18; bh = 0.108; py = 0.034; }
			else if (rip)       { bw = 0.34; bh = 0.27;  py = 0.035; }
			else                { bw = 0.33; bh = 0.17;  py = 0.068; }
			bw = min(bw, room);
			TextureID pic = dPicture(i, it);
			if (role == ROLE_BACK || role == ROLE_MORE) pic.SetInvalid();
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
				}
			}
			if (kind != 0)
			{
				string all = rounds >= 0 ? String.Format("%s %d", nm, rounds) : nm;
				int gap = nm.IndexOf(" ");
				bool two = gap > 0 && wr_BB.MeasureBillboardText(all, 0.040) > room;      // too long for its wedge: two lines
				if (two) all = all.Left(gap) .. "\n" .. all.Mid(gap + 1);
				let t = dText(i, 16, cx, cy - (two ? 0.062 : 0.056), two ? 0.074 : 0.040, room);
				dSay(t, all, rounds == 0 ? acol : ncol);
			}
			else
			{
				let t = dText(i, 16, cx, cy - (rip ? 0.145 : 0.062), 0.052, room);
				dSay(t, nm, ncol);
				if (rounds >= 0) { mDNum[i] = mDBits.Size(); mDNumCol[i] = int(acol); let a = dText(i, 16, cx, cy - 0.117, 0.056, room); dSay(a, held && !itemCounted(i) ? ammoText(held, rounds) : String.Format("%d", rounds), acol); }
			}

			// the line at its rim: how full
			double frac = rounds >= 0 && held && !itemCounted(i) ? ammoLoadedFrac(held) : -1;     // (a gadget's count says it)
			if (frac > 0)
			{
				int most = clamp(span - 4, 1, 120), deg = clamp(int(most * min(frac, 1.0) + 0.5), 1, most);
				let g = dMesh(String.Format("a%d", deg), "WROWHT", i, 7, acol, true);
				g.w = g.h = kind == 2 ? 2.0 * 0.79 : 2.0;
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
		if (!mDProp && mHoverTics == 3 && cvBool("wr_models", true))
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
			v += mDR * (sin(at) * 0.045 * e * mDRad) + dUp(cos(at) * 0.045 * e * mDRad) + mDN * (0.05 * e * mDRad);
		}
		return v;
	}

	private void discLayout(PlayerPawn pmo, Vector3 wrist, double sc)
	{
		double viewYaw = pmo.angle, rise = cv("wr_rise", 2.0) * sc;
		mDTilt = cv("wr_tilt", 12.0); mDYaw = viewYaw + 180; mDRad = discR(sc);
		double cy = cos(mDYaw), sy = sin(mDYaw), ct = cos(mDTilt), st = sin(mDTilt);
		mDR = (-sy, cy, 0); mDU = (-cy * st, -sy * st, ct); mDN = mDR cross mDU;
		mDC = wrist + (0, 0, rise + sin(level.maptime * cv("wr_idle_speed", 1.7)) * cv("wr_idle", 0.35) * sc);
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
			double at = mDAt2[i] * 0.5, mid = mDKind[i] == 0 ? 0.78 : mDKind[i] == 1 ? 0.895 : 0.67;
			Vector3 p = dPoint(sin(at) * mid, cos(at) * mid, i);
			mCardX[i] = p.x; mCardY[i] = p.y; mCardZ[i] = p.z;
		}
		for (int i = 0; i < mGroups.Size(); ++i) wr_BB.SetBillboardGroupOrigin(mGroups[i], mDC);
		for (int i = 0; i < mDBits.Size(); ++i)
		{
			let b = mDBits[i];
			bool gone = mWebOpen && b.card == -1;                 // RSQ Tactical Rig's holsters are up: they stand where the card does
			wr_BB.MoveBillboard(b.id, dPoint(b.x, b.y, b.card));
			wr_BB.ResizeBillboard(b.id, gone ? 0 : b.w * mDRad, gone ? 0 : b.h * mDRad);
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
		mDTitle  = dText(-1, 14, 0, 0.300, 0.120, 0.70);
		mDSub    = dText(-1, 14, 0, 0.215, 0.050, 0.74);
		mDBig    = dText(-1, 14, 0, 0.118, 0.140, 0.40, -1);
		mDBigLab = dText(-1, 14, 0, 0.104, 0.056, 0.36, -1);
		for (int i = 0; i < D_ROWS; ++i)
		{
			mDRowL.Push(dText(-1, 14, -0.335, 0, 0.056, 0.31, -1));
			mDRowR.Push(dText(-1, 14, 0.335, 0, 0.056, 0.36, 1));
		}
		for (int i = 0; i < D_BODY; ++i) mDLine.Push(dText(-1, 14, 0, 0, 0.064, 0.84));
		mDCapL = dText(-1, 14, -0.025, -0.318, 0.034, 0.30, 1);
		mDCapR = dText(-1, 14, 0.025, -0.318, 0.034, 0.30, -1);
		mDNavL = dText(-1, 14, -0.025, -0.362, 0.050, 0.30, 1);
		mDNavR = dText(-1, 14, 0.025, -0.362, 0.050, 0.30, -1);
		mDPg   = dText(-1, 14, 0, -0.432, 0.036, 0.42);
		mSheetShown = null; mSheetValid = false; mSheetItem = 0; mSheetUsed = 0;
		mDShownTic = -1000; mDShownCard = -2;
	}

	private void dRow(string label, string value, color col = 0xFFFFFF)
	{
		if (mDRowN >= D_ROWS) return;
		dSay(mDRowL[mDRowN], label.MakeUpper(), D_LABEL);
		dSay(mDRowR[mDRowN], value.MakeUpper(), col);
		++mDRowN;
	}
	// words over as many lines as they need
	private void dWords(string text)
	{
		Array<string> w;
		text.Split(w, " ", TOK_SKIPEMPTY);
		string cur = "";
		for (int i = 0; i < w.Size() && mDLineN < D_BODY; ++i)
		{
			string next = cur == "" ? w[i] : cur .. " " .. w[i];
			if (cur != "" && wr_BB.MeasureBillboardText(next, mDLine[0].th) > 0.80) { dSay(mDLine[mDLineN], cur); ++mDLineN; cur = w[i]; }
			else cur = next;
		}
		if (cur != "" && mDLineN < D_BODY) { dSay(mDLine[mDLineN], cur); ++mDLineN; }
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
		if (hc == mDShownCard && mDPage == mDShownPage && cls == mDShownCls && level.maptime - mDShownTic < SHEET_TICK) return;
		mDShownCard = hc; mDShownPage = mDPage; mDShownCls = cls; mDShownTic = level.maptime;

		mDRowN = 0; mDLineN = 0;
		string title = "", sub = "", big = "", bigLab = "", about = "";
		color bigCol = D_WHITE;
		double frac = 0; color fcol = D_WHITE;
		int pages = 1;
		bool small = false;                    // rows under words, not under a number

		if (w && !isGadget(cls))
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
				if (it) about = ripAbout(it.GetClassName());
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
		else if (whl == 2) { title = "Gadgets"; about = "Point at one to see what it does."; }
		else title = "Empty hand";

		if (about != "") dWords(about);
		if (small) [frac, fcol] = dRipNow();

		dSay(mDTitle, title.MakeUpper());
		dSay(mDSub, sub.MakeUpper(), 0xFFB066);
		dSay(mDBig, big, bigCol); dSay(mDBigLab, bigLab.MakeUpper(), D_LABEL);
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
			for (int i = 0; i < mDLineN; ++i) mDLine[i].y = top - i * 0.070;
			top -= mDLineN * 0.070 + 0.015;
		}
		for (int i = 0; i < D_ROWS; ++i)
		{
			if (i >= mDRowN) { dSay(mDRowL[i], ""); dSay(mDRowR[i], ""); }
			mDRowL[i].y = mDRowR[i].y = top - i * 0.056;
		}
		for (int i = mDLineN; i < D_BODY; ++i) dSay(mDLine[i], "");
		dArc(frac, fcol);

		string l = "", r = "";
		if (mPage == PAGE_WEAPONS && threeWheels())
		{
			int next = wheelBy(pmo, whl, 1), prev = wheelBy(pmo, whl, -1);
			if (next != whl) { l = "< " .. wheelName(prev); r = wheelName(next) .. " >"; }
		}
		dSay(mDCapL, l == "" ? "" : "OFF TRIGGER", D_LABEL); dSay(mDCapR, r == "" ? "" : "TRIGGER", D_LABEL);
		dSay(mDNavL, l); dSay(mDNavR, r);
		dSay(mDPg, pages > 1 ? String.Format("ALT FIRE: PAGE %d OF %d", mDPage + 1, pages) : "", D_LABEL);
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
			big = String.Format("%d", loaded); lab = ammoLabel(w);
			col = loaded == 0 ? color(COLOR_AMMO_DRY) : dAmmoColour(w);
			if (hasMagazine(w) && w.Ammo1) dRow("Reserve", String.Format("%d", w.Ammo1.Amount));
			int use = w.default.AmmoUse1;
			if (use > 1) dRow("Shots left", String.Format("%d", loaded / use));
		}
		if (cv("wr_sheet_stats", 1.0) > 0.0)
		{
			int src; double c;
			[src, c] = wr_Stats.Condition(w);
			int pct = src == wr_Stats.SRC_DECLARED ? int(c) : wr_Stats.GunCardsCondition(w);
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
			dRow("Holster", r >= 0 ? svc.GetString("rig.regionname", "", r) : "None", r >= 0 ? color(0xFFC27A) : color(D_LABEL));
			break;
		}
		bool ok; int k, s, h, hs;
		[ok, k, s, h] = wr_StatTracker.BasicsOf(w);
		if (ok) dRow("Fired", String.Format("%d", s));
		[ok, hs] = wr_StatTracker.HeadshotsOf(w);
		if (ok) dRow("Head shots", h > 0 ? String.Format("%d (%d%%)", hs, min(100, hs * 100 / h)) : String.Format("%d", hs));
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
					if (mDRowN == D_ROWS - 1 && i < n - 1) { dRow("", String.Format("+%d more", n - i), D_LABEL); break; }
					dRow(names[i], WR_Bonsai.Numeral(levels[i]), on[i] ? color(0xA8E890) : color(D_LABEL));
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
		string now = down ? "Down" : s.GetInt("fighting") == 1 ? "Fighting" : s.GetInt("staying") == 1 ? "Staying put" : "Following you";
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
