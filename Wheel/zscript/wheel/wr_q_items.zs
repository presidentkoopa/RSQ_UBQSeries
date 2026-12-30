// wr_q_items.zs -- RSQ Wheel: the ITEMS ring (owner 2026-12-23: "maybe we do an item wheel ... what do you think of an
// inventory wheel", then "what about ... the wheel expansion").
//
// One card more on the first ring, its last: ITEMS, there only while he carries something that belongs behind it. It opens
// exactly as a slot does (ROLE_ITEMS in zscript.zs navigate): the ring becomes BACK and the items, Open Wheel or BACK returns.
//
// WHAT IS BEHIND IT, oldest first, so a card keeps its place when something new is picked up:
//   RSQ Gadgets' tools   weapons whose class name starts with RSQGA_ (isGadget; by name only, the mod may be absent).
//                        Their cards stand here instead of in a weapon slot, and one is taken like any gun (ROLE_GUN).
//   the inventory bar    everything he carries with INVENTORY.INVBAR, from any mod (barItem). Taking one closes the ring
//                        and uses one (ROLE_ITEM). The series' own tools are among them: the flashlight, the flare gun
//                        and the ShieldSaw, each as an item of the Wheel's (wr_q_tools.zs).
// MORE THAN FIT: ITEM_CARDS a ring; past that the last card is MORE, which turns to the next lot and round again.
//
// USING ONE IS A NET EVENT OF ITS OWN ("wr_useitem:<class>"), read for every player (zscript.zs NetworkProcess, before the
// ring's own-player gate): the ring lives on one machine, the item is used on all of them. QuestZDoom refuses an item
// while the player or the world is frozen (player_inventory.zs UseInventory), and the ring freezes both, so the use waits
// for the thaw (tickItemUse), ITEM_WAIT tics at most.
extend class wr_Rig
{
	const SLOT_ITEMS  = 10;         // the ITEMS ring, as mSlotOpen counts slots (0..9 are the weapon slots)
	const ITEM_CARDS  = 12;         // items on one ring, when there are more than one ring of them
	const ITEM_WAIT   = 35;
	const ITEM_ROWS   = 12;         // the ITEMS card's list on the data sheet
	const COLOR_ITEMS = 0x5DCAA5;
	const COLOR_RIP   = 0x40FFC0;   // his own colour: his laser's, his mark's

	int mItemPage;                          // which lot of items is on the ring (MORE)
	Array<Class<Inventory> > mItemCls;      // everything the open ITEMS ring was built from, all lots
	int mSheetItem;                         // the card the data sheet describes as an item (0: a gun, as ever)
	Class<Inventory> mItemUse[MAXPLAYERS];  // what each player is about to use
	int mItemWait[MAXPLAYERS];

	// THE SHEET'S TWO RINGS (owner 2026-12-24 04:07: "we change the data card, we pull trigger on it with mainhand, and we go
	// to companion wheel, we pull trigger with offhand, we go to gadget wheel"). The ITEMS ring showing one kind only:
	// RSQ Gadgets' tools, or RSQ Companion's orders (his items, class names beginning RSQCO_Cmd; by name only, the mod
	// may be absent). Opened by a trigger on the data sheet (wr_ring_open.zs InputProcess -> "wr_only" -> openOnly); the
	// same trigger on the sheet again, BACK or Open Wheel returns to the first ring. The ITEMS ring itself still holds
	// everything. Switch: Sheet Rings (wr_sheetrings).
	const ONLY_ALL = 0;
	const ONLY_GADGETS = 1;
	const ONLY_COMPANION = 2;
	int mItemOnly;                          // which kind the open ITEMS ring is kept to (ONLY_ALL: the ITEMS ring as ever)

	clearscope static bool isCompanionOrder(Class<Actor> c)
	{
		if (c == null) return false;
		String n = c.GetClassName();
		return n.Left(9) ~== "RSQCO_Cmd";
	}

	// THREE WHEELS (owner 2026-12-24 18:55: "he was mxied with the gadget wheel. the wheel opens weapon wheel but offhand fire on the datapad cycnes prev wheel and mainhand fire on datapad goes to
	// companion command wheel ... option in wheel to say keybind opens : Weapon Wheel / Companion Wheel / Gadget Wheel"). They stand in a round: WEAPONS, RIP, GADGETS. On the data sheet the main
	// hand's trigger goes on to the next, the off hand's back to the one before; one with nothing in it is passed over. The key (Open Wheel) opens the one wr_opens says, and closes any.
	// Each holds its own and nothing else: his orders are on his wheel alone, the gadgets and the series' tools on theirs, and the ITEMS card is what is left of the inventory bar.
	// With Sheet Rings off there is one wheel, as before, and everything is behind ITEMS.
	const WHEELS = 4;                       // (and the parts of the gun in his hand: wr_q_parts.zs)
	private bool threeWheels() const { return itemsOn() && cvBool("wr_sheetrings", true); }
	private int kindOf(int wheel) const { return wheel == 1 ? ONLY_COMPANION : wheel == 2 ? ONLY_GADGETS : wheel == 3 ? ONLY_PARTS : ONLY_ALL; }
	private int wheelNow() const { return !onItems() || mItemOnly == ONLY_ALL ? 0 : mItemOnly == ONLY_COMPANION ? 1 : mItemOnly == ONLY_PARTS ? 3 : 2; }
	static string wheelName(int wheel) { return wheel == 1 ? "RIP" : wheel == 2 ? "ITEMS" : wheel == 3 ? "PARTS" : "WEAPONS"; }

	// HIS WHEEL'S CARDS ARE TALL, as a playing card is, and he fills them: his own ten poses (RSQ Companion's order icons, 256 high), the order's name under his feet
	const RIP_W = 1.12; const RIP_H = 2.10;          // of a gun card's own width and height
	const RIP_ICON_W = 1.30; const RIP_ICON_H = 0.74; const RIP_ICON_AT = 0.10; const RIP_LABEL = 0.62; const RIP_LABEL_AT = 0.31;
	static bool ripUp() { let r = wr_Rig(EventHandler.Find("wr_Rig")); return r && r.mItemOnly == ONLY_COMPANION && r.mSlotOpen == SLOT_ITEMS + 1; }
	static double cardW() { double w = cv("wr_panel_w", 4.2); if (w < 0.5) w = 4.2; return ripUp() ? w * RIP_W : w; }
	static double cardH() { double h = cv("wr_panel_h", 3.0); if (h < 0.5) h = 3.0; return ripUp() ? h * RIP_H : h; }
	static double cellOf() { return ripUp() ? max(1.25, cardH() * 1.08 / cardW()) : 1.25; }      // the room a card needs beside the next, in card widths: at the ring's sides they stand one over the other
	static double sheetBy() { return ripUp() ? 1.2 / RIP_W : 1.0; }                              // (his data sheet is a fifth wider: room for what an order does)

	// Nothing pointed at on his wheel: the sheet is about him
	private bool ripSheet(PlayerPawn pmo)
	{
		if (!ripUp()) { mRipSheet = false; return false; }
		if (mRipSheet && level.maptime - mSheetBuiltTic < SHEET_TICK) return true;
		mRipSheet = true; mSheetBuiltTic = level.maptime; mSheetValid = false; mSheetItem = 0; mSheetUsed = 0;
		if (mSheetTitle != 0) { wr_BB.SetBillboardText(mSheetTitle, "RIP VAN TEAR"); wr_BB.UpdateBillboard(mSheetTitle, 0, mGL ? color(0xFFF8EC) : color(COLOR_RIP)); }
		if (mGLSheetShadow != 0) wr_BB.SetBillboardText(mGLSheetShadow, "RIP VAN TEAR");
		if (mSheetAccent != 0) wr_BB.UpdateBillboard(mSheetAccent, 0, mGL ? wr_GunLook.Scale(color(COLOR_RIP), 0.62) : color(COLOR_RIP));
		let sv = RSQWR_Lookup.Find("RSQCO_Service").Next();
		if (sv)
		{
			bool down = sv.GetInt("down") == 1;
			sheetRow(String.Format("HEALTH  %d", sv.GetInt("health")), SHEET_HOT);
			if (down) ripRows("DOWN: GREEN WARRIOR IS ABOUT TO DIE");
			else sheetRow(sv.GetInt("fighting") == 1 ? "FIGHTING" : sv.GetInt("staying") == 1 ? "WAITING" : "FOLLOWING", SHEET_TEXT);
			string g = sv.GetString("gun");
			if (g.Length()) sheetRow(g.MakeUpper(), SHEET_TEXT);
		}
		sheetRingsRow();
		setSheetBar(0, SHEET_MEAS, false);
		blankRestOfSheet();
		return true;
	}
	bool mRipSheet;

	// is there anything on it? (The weapons always count)
	private bool wheelHas(PlayerPawn pmo, int wheel)
	{
		if (wheel == 0) return true;
		if (wheel == 3) return partsHas(pmo);
		int wasOpen = mSlotOpen, wasOnly = mItemOnly;
		mSlotOpen = SLOT_ITEMS + 1; mItemOnly = kindOf(wheel);
		Array<Class<Inventory> > list;
		itemList(pmo, list);
		mSlotOpen = wasOpen; mItemOnly = wasOnly;
		return list.Size() > 0;
	}
	private int wheelBy(PlayerPawn pmo, int from, int way)
	{
		static const int TURNS[] = { 0, 3, 1, 2 };              // weapons, the parts of the one in his hand, his orders, gadgets
		int at = 0;
		for (int i = 0; i < WHEELS; ++i) if (TURNS[i] == from) at = i;
		for (int i = 1; i < WHEELS; ++i) { int w = TURNS[(at + way * i + WHEELS * 2) % WHEELS]; if (wheelHas(pmo, w)) return w; }
		return from;
	}
	private void setWheel(int wheel)
	{
		mItemOnly = kindOf(wheel);
		mSlotOpen = wheel == 0 ? 0 : SLOT_ITEMS + 1;
		mItemPage = 0;
		mPartAt = -1;
	}
	// A trigger on the data sheet. way: 1 the main hand's, -1 the off hand's
	private void turnWheel(PlayerPawn pmo, int way)
	{
		if (!pmo || !mOpen || mPage != PAGE_WEAPONS || mTestCard) return;
		if (wheelNow() == 3 && mPartAt >= 0) { if (way < 0) { mPartAt = -1; ringTurned(pmo); } else closeRig(); return; }
		if (!threeWheels()) return;
		int was = wheelNow(), to = wheelBy(pmo, was, way);
		if (to == was) { feedback(Sound("wristrig/nope"), 0.35, 60); return; }
		setWheel(to);
		ringTurned(pmo);
	}

	private bool itemsOn() const { return cvBool("wr_items", true); }
	private bool onItems() const { return mSlotOpen == SLOT_ITEMS + 1; }

	// ---- what belongs here ----------------------------------------------------------------------------------
	clearscope static bool isGadget(Class<Actor> c)
	{
		if (c == null || !(c is 'Weapon')) return false;
		String n = c.GetClassName();
		return n.Left(6) ~== "RSQGA_";
	}

	// The same rules a slot's guns pass (slotWeapons): not one of the never-on-the-wheel weapons, not an off-hand copy of
	// one he owns, and with Either Hand off only what the ring's hand may hold.
	private bool gadgetFits(PlayerPawn pmo, Weapon w)
	{
		if (!w || !isGadget(w.GetClass()) || notOnWheel(w.GetClass())) return false;
		Class<Weapon> mainGun = mainOfCopy(w.GetClass());
		if (mainGun && pmo.FindInventory(mainGun)) return false;
		return eitherHand() || !w.bNoHandSwitch || w.bOffhandWeapon == (mRigHand == 1);
	}

	// Not a running powerup, a key or ammo, whatever flags a mod left on them: none of those can be used. Nor a mod's
	// hidden marker: no picture and no name.
	private bool barItem(Inventory it)
	{
		if (!it || !it.bInvBar || it.Amount <= 0) return false;
		if (it is 'Weapon' || it is 'Powerup' || it is 'Key' || it is 'Ammo') return false;
		String t = it.GetTag();
		String cn = it.GetClassName();
		return itemIcon(it).IsValid() || !(t ~== cn);
	}

	private void itemList(PlayerPawn pmo, out Array<Class<Inventory> > into)
	{
		into.Clear();
		if (!pmo || !itemsOn()) return;
		Array<Class<Inventory> > bag;
		int only = onItems() ? mItemOnly : ONLY_ALL;   // RSQ THE SHEET'S TWO RINGS: one kind only while such a ring is up
		for (let it = pmo.Inv; it; it = it.Inv)   // newest first, so each goes in at the front
		{
			Class<Inventory> c = (class<Inventory>)(it.GetClass());
			bool rip = isCompanionOrder(c), tool = it is 'RSQWR_Tool';
			// with three wheels each has its own; with one, ITEMS has everything
			bool here = !threeWheels() ? only == ONLY_ALL : only == ONLY_COMPANION ? rip : only == ONLY_GADGETS ? (tool || isGadget(c) || (discOn() && !rip)) : (!discOn() && !(rip || tool || isGadget(c)));
			if (!here) continue;
			if (it is 'Weapon')
			{
				if (gadgetFits(pmo, Weapon(it)) && into.Find(c) == into.Size()) into.Insert(0, c);
			}
			else if (barItem(it) && bag.Find(c) == bag.Size()) bag.Insert(0, c);
		}
		if (only == ONLY_COMPANION) ripOrder(bag);
		for (int i = 0; i < bag.Size(); ++i) into.Push(bag[i]);
		if (discOn() && only == ONLY_GADGETS) dSort(into);   // RSQ DISC: by kind; the bar's own items stand on this wheel too, after the gadgets
	}

	// His orders always stand in the same places, whatever order they came to your pockets in
	private void ripOrder(out Array<Class<Inventory> > bag)
	{
		static const String STAND[] = { "RSQCO_CmdCome", "RSQCO_CmdStay", "RSQCO_CmdGo", "RSQCO_CmdThat", "RSQCO_CmdFrag", "RSQCO_CmdFire", "RSQCO_CmdGun", "RSQCO_CmdDuel", "RSQCO_CmdHunt", "RSQCO_CmdAgainst" };
		Array<Class<Inventory> > was; was.Copy(bag);
		bag.Clear();
		for (int i = 0; i < STAND.Size(); ++i) for (int k = 0; k < was.Size(); ++k) if (was[k].GetClassName() == STAND[i]) bag.Push(was[k]);
		for (int k = 0; k < was.Size(); ++k) if (bag.Find(was[k]) == bag.Size()) bag.Push(was[k]);
	}

	// ---- its picture, its name, its count -------------------------------------------------------------------
	clearscope static bool drawsSomething(TextureID t)
	{
		return t.IsValid() && !(TexMan.GetName(t).Left(4) ~== "TNT1");
	}

	// The icon its mod drew for the inventory bar first, then what it looks like on the floor.
	private TextureID itemIcon(Inventory it)
	{
		TextureID none;
		none.SetInvalid();
		if (!it) return none;
		TextureID own = ownIconOf(it.GetClass());
		if (own.IsValid()) return own;
		if (drawsSomething(it.AltHUDIcon)) return it.AltHUDIcon;
		if (drawsSomething(it.Icon)) return it.Icon;
		TextureID t = spawnTex(it.GetClass());
		return drawsSomething(t) ? t : none;
	}

	// How many: an item's amount; a gadget's count as RSQ Gadgets tells it ("count"), else its ammo, else its amount.
	private int itemCount(Inventory it)
	{
		if (!it) return 0;
		let w = Weapon(it);
		if (!w) return it.Amount;
		let sv = RSQWR_Lookup.Find("RSQGA_Service").Next();
		int n = sv ? sv.GetInt("count", w.GetClassName(), 0, 0, players[consoleplayer].mo) : 0;
		if (n > 0) return n;
		n = ammoLoaded(w);
		return n >= 0 ? n : w.Amount;
	}

	// Many mods write a Tag as "Name - what it does": the name, and the rest as its line on the data sheet. No Tag at all:
	// the class name made readable. Color codes are dropped.
	static string, string itemWords(Inventory it)
	{
		if (!it) return "", "";
		string raw = it.GetTag();
		string cn = it.GetClassName();
		if (raw.Length() == 0 || raw ~== cn) return readable(cn), "";
		string order = ripName(cn, raw);
		if (order.Length()) return "Rip: " .. order, "";
		string t = "";
		int n = int(raw.Length());
		for (int i = 0; i < n; ++i)
		{
			if (raw.ByteAt(i) != 0x1C) { t = t .. raw.Mid(i, 1); continue; }
			++i;
			if (i < n && raw.ByteAt(i) == 0x5B) { while (i < n && raw.ByteAt(i) != 0x5D) ++i; }   // [name]
		}
		t.StripLeftRight();
		int cut = t.IndexOf(" - ");
		if (cut > 0) return t.Left(cut), t.Mid(cut + 3);
		return t, "";
	}

	// RSQGA_SentryGun -> Sentry Gun: a mod's capitals before the first _ go, a _ is a space, and so is a new capital.
	static string readable(string cn)
	{
		string s = cn;
		int u = s.IndexOf("_");
		if (u > 0 && u < int(s.Length()) - 1)
		{
			string pre = s.Left(u);
			string up = pre.MakeUpper();
			if (pre == up) s = s.Mid(u + 1);
		}
		string res = "";
		int was = 0;
		for (int i = 0; i < int(s.Length()); ++i)
		{
			int ch = s.ByteAt(i);
			if (ch >= 0x41 && ch <= 0x5A && was >= 0x61 && was <= 0x7A) res = res .. " ";
			if (ch == 0x5F) res = res .. " ";
			else res = res .. s.Mid(i, 1);
			was = ch;
		}
		return res;
	}

	// A weapon's name wherever the Wheel writes one: its Tag, and for a gadget the name part only.
	static string shownTag(Weapon w)
	{
		if (!w) return "";
		if (!isGadget(w.GetClass())) return "" .. w.GetTag();
		string nm, about;
		[nm, about] = itemWords(w);
		return nm;
	}

	// ---- the cards ------------------------------------------------------------------------------------------
	private void pushItemCard(Class<Inventory> c, int role, string label, int col, int slot)
	{
		mTypes.Push(c);
		mCardLabel.Push(label);
		mCardSlots.Push(slot);
		mCardColor.Push(col);
		mSlotCount.Push(1);
		mSlotAllDry.Push(false);
		mCardRole.Push(role);
	}

	// The first ring's ITEMS card, after every weapon: it wears the first thing behind it and says how many there are, as
	// a slot's card does. Slot -1: no weapon slot, so no number and nothing to fan.
	private void addItemsCard(PlayerPawn pmo)
	{
		Array<Class<Inventory> > list;
		itemList(pmo, list);
		if (list.Size() == 0) return;
		while (mCardRole.Size() < mTypes.Size()) mCardRole.Push(ROLE_GUN);   // ensureFistCards alone pushes no role
		mTypes.Push(list[0]);
		mCardSlots.Push(-1);
		mCardColor.Push(COLOR_ITEMS);
		mSlotCount.Push(list.Size());
		mSlotAllDry.Push(false);
		mCardRole.Push(ROLE_ITEMS);
	}

	// The ITEMS ring. False, and nothing built, when he carries nothing for it (any more): the ring is the slots again.
	private bool gatherItemRing(PlayerPawn pmo)
	{
		itemList(pmo, mItemCls);
		int n = mItemCls.Size();
		if (n == 0) return false;
		mFansEnabled = false;
		// one over is no reason for a MORE card: it would stand where that one item can
		int per = n <= (mDisc ? D_MOST : ITEM_CARDS + 1) ? n : (mDisc ? D_MOST - 1 : ITEM_CARDS);
		if (mItemPage < 0 || mItemPage * per >= n) mItemPage = 0;
		int whl = wheelNow();
		if (whl == 0) pushItemCard((class<Inventory>)('wr_BackCard'), ROLE_BACK, "BACK", COLOR_BACK, -1);      // (a wheel of its own has no way back but the data sheet's)
		for (int i = mItemPage * per; i < n && i < (mItemPage + 1) * per; ++i)
		{
			let it = pmo.FindInventory(mItemCls[i]);
			if (!it) continue;
			string nm, about;
			[nm, about] = itemWords(it);
			let w = Weapon(it);
			if (w) pushItemCard(mItemCls[i], ROLE_GUN, nm, int(cardColorFor(w, glSlotOf(w))), glSlotOf(w));
			else
			{
				if (whl == 1 && nm.Left(5) ~== "Rip: ") nm = nm.Mid(5);
				pushItemCard(mItemCls[i], ROLE_ITEM, nm, whl == 1 ? COLOR_RIP : COLOR_ITEMS, -1);
			}
		}
		if (per < n) pushItemCard((class<Inventory>)('wr_BackCard'), ROLE_MORE, "MORE", COLOR_BACK, -1);
		return true;
	}

	// The card shows a count of its own (an item, or a gadget on this ring), not a gun's rounds.
	private bool itemCounted(int i) const
	{
		return roleOf(i) == ROLE_ITEM || (onItems() && roleOf(i) == ROLE_GUN);
	}

	// Can the Wheel stand this item's voxel on its card? Asked before it is spawned: a gun's pickup is spawned to find
	// out, but an item's may count toward the map's items or do something as it appears.
	private static bool itemMeasured(Class<Actor> c)
	{
		TextureID t = spawnTex(c);
		if (!drawsSomething(t)) return false;
		Vector2 vs = wr_VoxSize.Size(TexMan.GetName(t));
		return vs.x > 0 && vs.y > 0;
	}

	// ---- while it is open -----------------------------------------------------------------------------------
	// Five times a second or so: counts follow what he has, and a ring whose item is used up (or that gained one) is
	// built again; the last one gone, that is the slots.
	private void tickItems(PlayerPawn pmo)
	{
		if (!onItems() || mPage != PAGE_WEAPONS || level.maptime % 7 != 0) return;
		if (mItemOnly == ONLY_PARTS) { tickParts(pmo); return; }
		Array<Class<Inventory> > list;
		itemList(pmo, list);
		bool same = list.Size() == mItemCls.Size();
		for (int i = 0; same && i < list.Size(); ++i) if (list[i] != mItemCls[i]) same = false;
		if (!same) { rebuildPage(pmo); return; }
		for (int i = 0; i < mTypes.Size() && i < mAmmos.Size(); ++i)
		{
			if (mAmmos[i] == 0 || !itemCounted(i)) continue;
			let it = pmo.FindInventory(mTypes[i]);
			int n = itemCount(it);
			wr_BB.SetBillboardText(mAmmos[i], String.Format("%d", n));
			wr_BB.UpdateBillboard(mAmmos[i], n, glAmmo(Weapon(it), n));
		}
	}

	// ---- the data sheet -------------------------------------------------------------------------------------
	// True while the lit card is an item, ITEMS or MORE: the sheet is this file's.
	private bool itemSheetUp(PlayerPawn pmo)
	{
		int i = cardIndexOf(mHovered);
		int role = roleOf(i);
		if (i < 0 || (role != ROLE_ITEM && role != ROLE_ITEMS && role != ROLE_MORE)) { mSheetItem = 0; return ripSheet(pmo); }
		mRipSheet = false;
		if (mSheetItem == mHovered && level.maptime - mSheetBuiltTic < SHEET_TICK) return true;
		mSheetItem = mHovered;
		mSheetBuiltTic = level.maptime;
		mSheetValid = false;   // the next gun's rows are written whatever the sheet showed before
		itemSheet(pmo, i, role);
		return true;
	}

	private void itemSheet(PlayerPawn pmo, int i, int role)
	{
		mSheetUsed = 0;
		Inventory it = null;
		if (role == ROLE_ITEM) it = pmo.FindInventory(mTypes[i]);
		string title, about;
		title = role == ROLE_MORE ? "MORE" : "ITEMS";
		if (role == ROLE_ITEM) [title, about] = itemWords(it);
		if (ripUp() && title.Left(5) ~== "Rip: ") title = title.Mid(5);
		color tint = color(mCardColor[i]);
		if (mSheetTitle != 0)
		{
			wr_BB.SetBillboardText(mSheetTitle, title);
			wr_BB.UpdateBillboard(mSheetTitle, 0, mGL ? color(0xFFF8EC) : tint);
		}
		if (mGLSheetShadow != 0) wr_BB.SetBillboardText(mGLSheetShadow, title);
		if (mSheetAccent != 0) wr_BB.UpdateBillboard(mSheetAccent, 0, mGL ? wr_GunLook.Scale(tint, 0.62) : tint);

		if (role == ROLE_ITEM)
		{
			if (isCompanionOrder(it ? it.GetClass() : null)) ripRows(ripAbout(it.GetClassName(), it.GetTag()));
			else { sheetRow(String.Format("HAVE %d", itemCount(it)), SHEET_HOT); aboutRows(about); }
		}
		else
		{
			// what is behind the card: all of it for ITEMS, the next lot for MORE
			Array<Class<Inventory> > list;
			itemList(pmo, list);
			int from = role == ROLE_MORE ? (mItemPage + 1) * ITEM_CARDS : 0;
			if (from >= list.Size()) from = 0;
			for (int k = from; k < list.Size(); ++k)
			{
				if (k - from >= ITEM_ROWS) { sheetRow(String.Format("+%d MORE", list.Size() - k), SHEET_DIM); break; }
				let li = pmo.FindInventory(list[k]);
				string nm, ab;
				[nm, ab] = itemWords(li);
				nm = nm.MakeUpper();
				if (nm.CodePointCount() > 20) nm = nm.Left(19) .. ".";
				sheetRow(String.Format("%s  %d", nm, itemCount(li)), SHEET_TEXT);
			}
		}
		sheetRingsRow();
		setSheetBar(0, SHEET_MEAS, false);
		blankRestOfSheet();
	}

	// A gadget's own rows on a gun's sheet (buildSheetRows): how many when it has no ammo to say it, and what it does.
	private void gadgetRows(Weapon w)
	{
		if (!isGadget(w.GetClass())) return;
		if (w.Ammo1 == null && w.Ammo2 == null) sheetRow(String.Format("HAVE %d", itemCount(w)), SHEET_HOT);
		string nm, about;
		[nm, about] = itemWords(w);
		aboutRows(about);
	}

	// HIS ORDERS' NAMES AND LINES ON THE WHEEL: the owner's own words (2026-12-29). Change none of them without his say.
	// HOLD FIRE and FIRE AT WILL are one order that changes its tag (RSQ Companion, commands.zs), so the tag is asked which it is.
	static bool ripHeld(string tag) { return tag.IndexOf("Fire At Will") >= 0; }
	static string ripName(string cn, string tag)
	{
		if (cn == "RSQCO_CmdCome") return "Follow Me!";
		if (cn == "RSQCO_CmdStay") return "Wait here!";
		if (cn == "RSQCO_CmdGo") return "Go Where I Point";
		if (cn == "RSQCO_CmdThat") return "Sic 'em!";
		if (cn == "RSQCO_CmdFrag") return "Frag Out!";
		if (cn == "RSQCO_CmdFire") return ripHeld(tag) ? "Fire At Will" : "Hold Fire!";
		if (cn == "RSQCO_CmdGun") return "Boom Brothers";
		if (cn == "RSQCO_CmdDuel") return "Duel";
		if (cn == "RSQCO_CmdHunt") return "Hunt Me";
		if (cn == "RSQCO_CmdAgainst") return "Against Me";
		return "";
	}
	static string ripAbout(string cn, string tag)
	{
		if (cn == "RSQCO_CmdCome") return "Stop waiting / Come find me.";
		if (cn == "RSQCO_CmdStay") return "Stay here / Defend here";
		if (cn == "RSQCO_CmdGo") return "Aim your gun hand at a spot, then pick this. He walks there and waits.";
		if (cn == "RSQCO_CmdThat") return "Good dawg.";
		if (cn == "RSQCO_CmdFrag") return "The people's pineapple.";
		if (cn == "RSQCO_CmdFire") return ripHeld(tag) ? "" : "Violence never solved anything.";
		if (cn == "RSQCO_CmdGun") return "Use the same weapon as me.";
		if (cn == "RSQCO_CmdDuel") return "First one down loses. Pick again to cancel.";
		if (cn == "RSQCO_CmdHunt") return "Runs off, waits, then tracks you down.";
		if (cn == "RSQCO_CmdAgainst") return "We're not friends anymore. Pick again to cancel.";
		return "";
	}
	private void ripRows(string about)
	{
		Array<string> words; about.Split(words, " ", TOK_SKIPEMPTY);
		string line = "";
		for (int i = 0; i < words.Size(); ++i)
		{
			string next = line.Length() ? line .. " " .. words[i] : words[i];
			if (int(next.Length()) > RIP_TEXT && line.Length()) { sheetRow(line.MakeUpper(), SHEET_HOT); line = words[i]; }
			else line = next;
		}
		if (line.Length()) sheetRow(line.MakeUpper(), SHEET_HOT);
	}
	const RIP_TEXT = 23;            // letters a row on his sheet, in its bigger type
	static double sheetBig() { return ripUp() ? 1.5 : 1.0; }      // (his orders are read, not compared: bigger rows)

	// The item's own line, wrapped as LegenDoom's descriptions are, on up to six rows.
	private void aboutRows(string about)
	{
		if (about.Length() == 0) return;
		Array<string> words;
		about.Split(words, " ", TOK_SKIPEMPTY);
		string cur = "";
		int rows = 0;
		for (int i = 0; i < words.Size() && rows < 6; ++i)
		{
			string next = cur.Length() ? (cur .. " " .. words[i]) : words[i];
			if (int(next.Length()) <= LD_DESCR_WIDTH || cur.Length() == 0) { cur = next; continue; }
			sheetRow(cur.MakeUpper(), SHEET_TEXT);
			++rows;
			cur = words[i];
		}
		if (rows < 6 && cur.Length()) sheetRow(cur.MakeUpper(), SHEET_TEXT);
	}

	// ---- taking one -----------------------------------------------------------------------------------------
	// Card ci is an item: use one. False: it is not, and is taken as always (a gadget is a gun's card).
	private bool takeItem(PlayerPawn pmo, int ci)
	{
		if (roleOf(ci) != ROLE_ITEM || !pmo || !mOpen) return false;
		let it = pmo.FindInventory(mTypes[ci]);
		if (!it || it.Amount <= 0)   // gone since the ring was built
		{
			feedback(Sound("wristrig/nope"), 0.35, 60);
			rebuildPage(pmo);
			return true;
		}
		string cn = it.GetClassName();
		feedback(Sound("wristrig/lock"), 0.75, 90);
		// the card comes apart as a taken gun's does (commitAs)
		if (ci < mCardX.Size())
		{
			Vector3 burstAt = cardPos(ci);
			color hue = sparkColor(color(mCardColor[ci]));
			sparks(burstAt, hue, 1.0);
			if (cvBool("wr_flash", true))
			{
				wr_BB.AddBillboard(burstAt, panelWNow() * 1.3, panelHNow() * 1.3,
					pmo.angle + 180, PANEL_TILT, wr_BB.BBF_FIXED,
					wr_BB.BB_RING, 0, hue,
					wr_BB.BBFL_NOHIT, 0.35);
			}
			mFlipCard = ci;
			mFlipTics = CLOSE_TICS;
		}
		closeRig(true);   // hands back the freeze, which the use waits for
		EventHandler.SendNetworkEvent("wr_useitem:" .. cn);
		if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel t%d: item %s taken", level.maptime, cn);
		return true;
	}

	private void useItemEvent(int p, string cn)
	{
		if (p < 0 || p >= MAXPLAYERS || !playeringame[p]) return;
		Class<Inventory> c = cn;
		if (!c) return;
		mItemUse[p] = c;
		mItemWait[p] = ITEM_WAIT;
	}

	// Every player's waiting use, on every machine the same. One that does nothing (full health, a dead item) is a dull
	// sound in his own hand, and the item is kept, as the engine has it.
	private void tickItemUse()
	{
		for (int p = 0; p < MAXPLAYERS; ++p)
		{
			if (mItemWait[p] <= 0) continue;
			let mo = playeringame[p] ? players[p].mo : null;
			let it = mo ? mo.FindInventory(mItemUse[p]) : null;
			bool can = mo && mo.health > 0 && it && it.bInvBar && it.Amount > 0;
			if (can && (mo.isFrozen() || (players[p].cheats & CF_TOTALLYFROZEN)) && --mItemWait[p] > 0) continue;
			mItemWait[p] = 0;
			// a tool of the series (wr_q_tools.zs) is never used up: its use sends its own event and answers no, which is no dud
			if (can && it is 'RSQWR_Tool') { mo.UseInventory(it); continue; }
			if (can && mo.UseInventory(it)) continue;
			if (p == consoleplayer) feedback(Sound("wristrig/nope"), 0.35, 60);
		}
	}
}
