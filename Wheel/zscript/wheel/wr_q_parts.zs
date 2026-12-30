// wr_q_parts.zs -- RSQ Wheel: THE PARTS OF THE GUN IN HIS HAND, on a wheel (owner 2026-12-28: "oh an attachment wheel!!!!", "god that solves everything").
//
//   THE PLACES. A wedge for each place of the gun that has something to change: barrel, sight, stock ... with the picture of what is on it. Taking one opens
//   THE PICK: a wedge for each part he has that goes there (and NOTHING, where the place may be empty). Taking one puts it on; the wheel stays up, so he can go on
//   changing. On the data card the off hand's trigger goes back to the places, the main hand's closes the wheel.
//   THE DATA CARD has the part in light and what it does against the plain gun.
//
// It is the fourth wheel (PARTS, after WEAPONS on the data card's triggers), there only when the gun in the main hand has parts to change. "wr_parts" opens it from
// anywhere, or closes it: a weapon set sends it (Forge 2: the gun brought to the face, and Use). Opened so, it stands before his eyes and not where the hand points.
//
// WHOSE PARTS. The Wheel knows nothing of guns: the set says. Any pack may have a Service whose class name contains "ForgeBenchService" (Forge 2's gun bench service)
// and answers these; objectArg is always the gun:
//     GetInt("wheel")                                 1: this gun is mine, and may be changed on the wheel
//     GetInt("places")                                a bit for each place (0 to 8) that has something to change
//     GetString("wheel.place", intArg: place)         "<place's name>|<class on it, or nothing>|<how many fit>|<short name of what is on>"
//     GetString("wheel.fits",  intArg: place)         "<class, or nothing>|<short name>|<1: it is on>;" for each choice, always in the same order
//     GetString("wheel.rows",  part's class, place)   "<LABEL>|<percent, or a word>|<1 good, 0 not>|<times the plain gun's, or 0>;" what it does. Place -1: all of them together
//     GetInt("wheel.put",      part's class, place)   1: it is on now (no class: taken off)
// The change itself is a net event ("wr_part:<place>:<class>"), done on every machine.
extend class wr_Rig
{
	const ONLY_PARTS = 3;           // mItemOnly
	const ROLE_PLACE = 6;           // a place of the gun: taking it shows what goes there
	const ROLE_PART  = 7;           // a part: taking it puts it on

	int    mPartAt;                 // the place that is open; -1: the places
	bool   mWantParts;              // asked for with the gun at his face
	Weapon mPartGun;                // whose parts are on the wheel
	Array<int>    mPartPlace;       // parallel to mTypes on this wheel: the place,
	Array<string> mPartCls;         // the part's class ("": nothing),
	Array<string> mPartNote;        // and the small line under its name

	// ---- asking the set -----------------------------------------------------------------------------------------------------

	private Service partSvc(Weapon w)
	{
		if (!w) return null;
		let it = RSQWR_Lookup.Find("ForgeBenchService");
		Service s;
		while (s = it.Next()) if (s.GetInt("wheel", "", 0, 0, w) == 1) return s;
		return null;
	}
	private Weapon partGun(PlayerPawn pmo) const { return pmo && pmo.player ? pmo.player.ReadyWeapon : null; }
	private bool partsHas(PlayerPawn pmo)
	{
		if (!discOn()) return false;
		let w = partGun(pmo);
		let s = partSvc(w);
		return s && s.GetInt("places", "", 0, 0, w) != 0;
	}
	private static string partBit(string s, int k)
	{
		Array<string> t;
		s.Split(t, "|");
		return k < t.Size() ? t[k] : "";
	}

	// ---- the wedges ---------------------------------------------------------------------------------------------------------

	private void partCard(int role, int place, string cls, string label, string note)
	{
		Class<Inventory> c = null;
		if (cls != "") c = cls;
		if (!c) { c = 'wr_BackCard'; cls = ""; }
		pushItemCard(c, role, label, COLOR_ITEMS, -1);
		mPartPlace.Push(place); mPartCls.Push(cls); mPartNote.Push(note);
	}
	private bool gatherParts(PlayerPawn pmo)
	{
		mPartPlace.Clear(); mPartCls.Clear(); mPartNote.Clear();
		mPartGun = partGun(pmo);
		let s = partSvc(mPartGun);
		if (!s) { mPartGun = null; return false; }
		mFansEnabled = false;
		int places = s.GetInt("places", "", 0, 0, mPartGun);
		if (mPartAt >= 0 && !(places & (1 << mPartAt))) mPartAt = -1;
		if (mPartAt >= 0)
		{
			string all = s.GetString("wheel.fits", "", mPartAt, 0, mPartGun);
			Array<string> one;
			all.Split(one, ";", TOK_SKIPEMPTY);
			for (int i = 0; i < one.Size(); ++i)
				partCard(ROLE_PART, mPartAt, partBit(one[i], 0), partBit(one[i], 1), partBit(one[i], 2) == "1" ? "On now" : "");
			if (mTypes.Size() > 0) return true;
			mPartAt = -1;
		}
		static const int ORDER[] = { 7, 0, 1, 3, 4, 6, 5, 2, 8 };          // barrel, muzzle, sight, side, stock, charm, magazine, under, front: round the gun
		for (int k = 0; k < 9; ++k)
		{
			int i = ORDER[k];
			if (!(places & (1 << i))) continue;
			string q = s.GetString("wheel.place", "", i, 0, mPartGun), cls = partBit(q, 1);
			partCard(ROLE_PLACE, i, cls, partBit(q, 0), cls == "" ? "Empty" : partBit(q, 3));
		}
		return mTypes.Size() > 0;
	}
	// another gun in his hand while the wheel is up, or none: the wheel is that one's, or the weapons'
	private void tickParts(PlayerPawn pmo)
	{
		if (partGun(pmo) == mPartGun && mPartGun) return;
		mPartAt = -1;
		rebuildPage(pmo);
	}

	// ---- taking one ---------------------------------------------------------------------------------------------------------

	private bool takePart(PlayerPawn pmo, int ci)
	{
		if (ci < 0 || ci >= mPartPlace.Size() || partGun(pmo) != mPartGun) return true;
		if (roleOf(ci) == ROLE_PLACE)
		{
			mPartAt = mPartPlace[ci];
			ringTurned(pmo);
			return true;
		}
		if (mPartNote[ci] ~== "On now") { feedback(Sound("wristrig/nope"), 0.35, 60); return true; }
		EventHandler.SendNetworkEvent(String.Format("wr_part:%d:%s", mPartPlace[ci], mPartCls[ci]));
		return true;
	}
	// on every machine: that player's gun gets it
	private void partEvent(int p, string what)
	{
		if (p < 0 || p >= MAXPLAYERS || !playeringame[p] || !players[p].mo) return;
		int k = what.IndexOf(":");
		if (k < 1) return;
		let w = players[p].ReadyWeapon;
		let s = partSvc(w);
		string cls = what.Mid(k + 1);
		bool ok = s && s.GetInt("wheel.put", cls, what.Left(k).ToInt(), 0, w) == 1;
		if (p != consoleplayer) return;
		if (!ok) { feedback(Sound("wristrig/nope"), 0.35, 60); return; }
		feedback(Sound("wristrig/lock"), 0.6, 80);
		if (!mOpen || wheelNow() != 3) return;
		rebuildPage(players[p].mo);
		for (int i = 0; i < mPartCls.Size(); ++i)                    // its wedge flashes (wr_q_disc.zs dLife)
			if (roleOf(i) == ROLE_PART && mPartCls[i] ~== cls) { mDFlashCard = i; mDFlashTic = D_FLASH; mDSpark = i; }
	}
	// "wr_parts"
	private void partsKey()
	{
		let pmo = players[consoleplayer].mo;
		if (!pmo) return;
		if (mOpen && wheelNow() == 3) { closeRig(); return; }
		if (!partsHas(pmo)) { feedback(Sound("wristrig/nope"), 0.35, 60); return; }
		if (mOpen) { setWheel(3); ringTurned(pmo); return; }
		mWantParts = true;
		openRig(opensOnHand());
		mWantParts = false;
	}

	// ---- the data card ------------------------------------------------------------------------------------------------------

	private void dHoloSet(string cls)
	{
		if (!mDHolo) return;
		string g = cls == "" ? "" : dBook().Holo(cls);
		if (g == mDHolo.s) return;
		mDHolo.s = g;
		mDHolo.w = mDHolo.h = 0;
		if (g == "") return;
		TextureID t = TexMan.CheckForTexture(g, TexMan.Type_Any);
		if (!t.IsValid()) return;
		Vector2 sz = TexMan.GetScaledSize(t);
		if (sz.x < 1 || sz.y < 1) return;
		wr_BB.SetBillboardText(mDHolo.id, g);
		double k = min(0.74 / sz.x, 0.17 / sz.y);
		mDHolo.w = sz.x * k; mDHolo.h = sz.y * k; mDHolo.x = 0; mDHolo.y = 0.075;
	}
	// what a part does, a line each. bars: with how much under it
	private void dPartRows(Service s, Weapon w, string cls, int place, int most, bool bars)
	{
		string all = s.GetString("wheel.rows", cls, place, 0, w);
		Array<string> one;
		all.Split(one, ";", TOK_SKIPEMPTY);
		for (int i = 0; i < one.Size() && i < most && mDRowN < D_ROWS; ++i)
		{
			color c = partBit(one[i], 2) == "1" ? color(D_GREEN) : color(0xFF7A66);
			double times = partBit(one[i], 3).ToDouble();
			int at = mDRowN;
			dRow(partBit(one[i], 0), partBit(one[i], 1), c);
			if (bars && times > 0) { mDBar[at] = times; mDBarCol[at] = c; }
		}
	}
	// WHAT IS ON NOW AGAINST WHAT HE POINTS AT: "-15% > +10%", green where the new one is better; on the bar the white mark is the one that is on
	private static int partLine(Array<string> v, string label)
	{
		for (int i = 0; i < v.Size(); ++i) if (partBit(v[i], 0) ~== label) return i;
		return -1;
	}
	private void dPartVersus(Service s, Weapon w, string now, string then, int place)
	{
		Array<string> a, b, names;
		string t = now == "" ? "" : s.GetString("wheel.rows", now, place, 0, w);
		t.Split(a, ";", TOK_SKIPEMPTY);
		t = then == "" ? "" : s.GetString("wheel.rows", then, place, 0, w);
		t.Split(b, ";", TOK_SKIPEMPTY);
		for (int i = 0; i < b.Size(); ++i) names.Push(partBit(b[i], 0));
		for (int i = 0; i < a.Size(); ++i) if (partLine(b, partBit(a[i], 0)) < 0) names.Push(partBit(a[i], 0));
		for (int i = 0; i < names.Size() && i < 4; ++i)
		{
			int ia = partLine(a, names[i]), ib = partLine(b, names[i]);
			string la = ia < 0 ? "" : a[ia], lb = ib < 0 ? "" : b[ib], any = lb != "" ? lb : la;
			double ta = partBit(la, 3).ToDouble(), tb = partBit(lb, 3).ToDouble();
			bool num = ta > 0 || tb > 0, good = partBit(any, 2) == "1";
			string none = num ? "0%" : "No";
			color c = dHue();
			if (num)
			{
				double ref = lb != "" ? tb : ta;
				bool less = (ref < 1) == good;                       // (kick: less is better)
				if (ta <= 0) ta = 1;
				if (tb <= 0) tb = 1;
				if (abs(ta - tb) > 0.004) c = (tb < ta) == less ? color(D_GREEN) : color(0xFF7A66);
			}
			else if ((la == "") != (lb == "")) c = (lb != "") == good ? color(D_GREEN) : color(0xFF7A66);
			int at = mDRowN;
			dRow(names[i], (la == "" ? none : partBit(la, 1)) .. " > " .. (lb == "" ? none : partBit(lb, 1)), c);
			if (num) { mDBar[at] = tb; mDBarCol[at] = c; mDBarNow[at] = ta; }
		}
	}
	// page two of a gun's own card
	private void dGunParts(Weapon w)
	{
		let s = partSvc(w);
		if (s) dPartRows(s, w, "", -1, 3, false);
	}
	private string, string dPartCard(PlayerPawn pmo, int hc)
	{
		let s = partSvc(mPartGun);
		if (!s) { dHoloSet(""); return "Parts", ""; }
		if (hc < 0 || hc >= mPartPlace.Size())
		{
			if (mPartAt >= 0)
			{
				string q = s.GetString("wheel.place", "", mPartAt, 0, mPartGun);
				dHoloSet(partBit(q, 1));
				return partBit(q, 0), "Pick one";
			}
			dHoloSet("");
			dPartRows(s, mPartGun, "", -1, 4, true);
			if (mDRowN == 0) dRow("As it was made", "");
			return shownTag(mPartGun), "Parts on this gun";
		}
		string cls = mPartCls[hc], q = s.GetString("wheel.place", "", mPartPlace[hc], 0, mPartGun);
		dHoloSet(cls);
		if (roleOf(hc) == ROLE_PLACE)
		{
			dRow("On now", cls == "" ? "Nothing" : partBit(q, 3));
			dRow("To pick from", partBit(q, 2));
			if (cls != "") dPartRows(s, mPartGun, cls, mPartPlace[hc], 2, true);
			return partBit(q, 0), "";
		}
		if (mPartNote[hc] ~== "On now")
		{
			if (cls != "") dPartRows(s, mPartGun, cls, mPartPlace[hc], 4, true);
			if (mDRowN == 0) dRow("As it was made", "");
			return mCardLabel[hc], "On now";
		}
		dPartVersus(s, mPartGun, partBit(q, 1), cls, mPartPlace[hc]);
		if (mDRowN == 0) dRow(cls == "" ? "Takes it off" : "For looks", "");
		return mCardLabel[hc], String.Format("Now: %s", partBit(q, 3));
	}
}
