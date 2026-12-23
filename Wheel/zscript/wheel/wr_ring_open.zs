// RSQ Wheel -- wr_Rig, continued (zscript.zs holds the class's head; work order item 11, 2026-12-23: the one
// 11,534-line file split by job, moved and not rewritten).
// THE RING, OPENED AND CHOSEN FROM: open and close, the pages, the buttons and keys.
extend class wr_Rig
{
	//==========================================================================
	// Open / close
	//==========================================================================

	// PAGES. Weapons is what the ring has always been. Inventory is every
	// bInvBar item you are carrying -- vanilla's own flag, so it works with
	// no mods at all. Models is ModelSwapper's shelf for the gun in your
	// hand, and exists ONLY when that mod is loaded (see pageCount).
	const PAGE_WEAPONS   = 0;
	const PAGE_INVENTORY = 1;    // RSQ: removed; kept as a number so nothing else renumbers
	const PAGE_MODELS    = 2;

	// Two pages, or three when ModelSwapper is loaded. Asked every time
	// rather than latched: a pk3 cannot appear mid-session, but the compat
	// switch behind it can be turned off from the menu at any point, and a
	// page that is off should stop being reachable immediately rather than
	// at the next level load.
	private int pageCount()
	{
		bool ms; string arche, donor; int pick, cnt;
		// THIS RIG'S HAND, not hand 0. Every other consumer of this shim resolves
		// the hand from the rig -- gatherModels and commitModel both do
		// `(mRigHand == 1) ? 1 : 0`, and the sheet's MODEL row resolves it from
		// whichever hand actually holds the weapon. Only this one asked the main
		// hand and then answered for both.
		//
		// Both ways round were wrong. Off hand has a shelf and the main does not:
		// two pages, so the Models page for the gun actually in that hand is
		// unreachable. Main has one and the off hand does not: three pages, the
		// player pages to Models, gatherModels asks hand 1, gets nothing, and the
		// ring comes up completely empty with no explanation and no fallback.
		// Audit finding #38.
		[ms, arche, pick, cnt, donor] = wr_CompatModelSwapper.StateOf((mRigHand == 1) ? 1 : 0);
		// RSQ: the inventory page is gone (WHEEL_WORK_QUEUE.md item 1, the owner: "i will remove
		// the inventory wheel"). Weapons, plus ModelSwapper's shelf when it is loaded.
		return (ms && cnt > 0) ? 2 : 1;   // a shelf to pick from, not just a model worn
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		// RSQ ITEMS: an item off the ITEMS ring is used on every machine, whoever took it (wr_q_items.zs tickItemUse)
		if ((e.Name.ByteAt(0) | 0x20) == 0x77 && e.Name.Left(11) ~== "wr_useitem:") { useItemEvent(e.Player, e.Name.Mid(11)); return; }

		// Every peer's handler receives every player's netevents. This rig
		// drives consoleplayer's pawn, so anyone else's wheel binds must not
		// reach it -- the constellation and honeycomb already guard the same
		// way.
		if (e.Player != consoleplayer) return;

		bool blockOpen = false;

		// THE MASTER SWITCH, and it is enforced HERE rather than at every toggle
		// site because this is the single door the ring opens through -- all
		// three binds below land on it.
		//
		//   1  this wheel   (default)
		//   2  the engine's own native wheel
		//   0  neither
		//
		// The mirror onto wr_suppress_native_wheel is (mode != 2), NOT (== 1).
		// The engine reads that cvar by name when its wheel button is pressed
		// (hw_vrwheel.cpp, OpenWheel) and absent means "not suppressed", so
		// mirroring on == 1 would hand you the engine's ring the moment you
		// picked "neither".
		//
		// Written every time rather than latched: it is one cvar assignment on
		// a button press, and a latch would need somewhere to live and a reason
		// to trust it after a save load.
		{
			// (performance, 2026-11-27, owner's pick: every handler is handed every event, ~10 a tic in a fight, so this
			// wrote the cvar ~350 times a second; it was then checked on every event and written only when it differed.
			// Work order item 11, 2026-12-23, codereads/Wheel.md step 6, "the setting mirrored once a tic": it is checked
			// by the first event of a tic, as early as before, and by WorldTick on a tic with no event; the rest of the
			// tic's events skip it. Both settings are found once, wr_inspect.zs cvAt.)
			int mode = mirrorMode();

			// Gate ONLY the three open binds. The rest of this handler is the
			// ModelSwapper cycle and the ring's own interaction events; the
			// cycle binds have nothing to do with whether the ring opens, and
			// swallowing them here would turn the master switch into something
			// wider than it says it is.
			if (mode != 1) blockOpen = true;
		}

		// EVERY EVENT THIS HANDLER ANSWERS IS NAMED "wr_..." (here and webNetwork), so one that does not start with a w is
		// nobody's business below: it used to be tested against all twenty names (and cut with Left) first. The other
		// mods' events are most of the ~10 a tic (performance, 2026-11-27). The mirror above still runs for every event.
		int c0 = e.Name.ByteAt(0);
		if (c0 != 0x77 && c0 != 0x57) return;   // 'w', 'W' (the names below are matched ignoring case)

		// A wheel per hand. Whichever hand you summon it on is the hand that
		// wears it, points at it, and receives what you pick -- so the bind you
		// press already says which hand you meant.
		// RSQ 11-10: console only now (the rig's probes); no key sends them. Each opens on the hand its name says.
		// RSQ TEST (the rig's probes, wr_debug 1 only; 2026-11-12, BD22 VR's one axe): the weapon cards as the ring builds
		// them, and a pick of a card by its class into hand Args[0] through the ring's own commit (resolvePick, commitAs) --
		// the same path a hand pointing at the card takes, without the hand
		if (e.Name ~== "wr_test_cards" && cvBool("wr_debug", false)) { testCards(); return; }
		if (e.Name.Left(13) ~== "wr_test_pick:" && cvBool("wr_debug", false)) { testPick(e.Name.Mid(13), e.Args[0]); return; }
		if (e.Name ~== "wr_toggle_off")  { if (blockOpen) return; toggle(1); return; }
		if (e.Name ~== "wr_toggle_main") { if (blockOpen) return; toggle(0); return; }
		if (e.Name ~== "wr_toggle")      { if (blockOpen) return; toggle(1); return; }
		// RSQ: opens the ring in front of the Opens On hand (wr_toggle_prefer_hand); with wr_either_hand on, both hands pick from it.
		if (e.Name ~== "wr_toggle_any")  { if (blockOpen) return; toggle(opensOnHand()); return; }
		// RSQ: HOLD, POINT, RELEASE. The +wr_wheel bind sends its press and its release. Held,
		// the ring is up while the button is down and the release picks whatever is under a hand
		// (or just closes it). Tapped, the ring stays up and works as before. Tapped twice, the
		// last pick's hand goes back to the gun it held before (wr_doubletap).
		if (e.Name ~== "wr_press")       { if (blockOpen && !mOpen) return; pressWheel(e.Args[0] != 0); return; }

		// (the ModelSwapper model cycle's two events, wr_ms_cycle_main / _off, went 2026-12-07 with their console
		// commands: RS_ModelSwapper is gone and its support parked)


		if (e.Name ~== "wr_drag")
		{
			let pmo = players[consoleplayer].mo;
			if (pmo == null || !mOpen) { mDragging = false; return; }
			if (e.Args[0] != 0)
			{
				int sub = subIndexOf(mHovered);
				if (sub >= 0 && sub < mSubTypes.Size())
				{
					mDragging = true; mDragType = mSubTypes[sub]; mDragMoved = false;
					if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: holding %s (place %d in its slot)", mDragType.GetClassName(), sub + 2);   // place 1 is the slot's card
				}
				return;
			}
			if (!mDragging) return;
			mDragging = false;
			// dropped on the slot's own card: first in its slot, so the card shows it from now on
			if (mExpanded >= 0 && cardIndexOf(mHovered) == mExpanded) { dragTo(pmo, 0); mDragMoved = true; }
			if (mDragMoved)
			{
				feedback(Sound("wristrig/lock"), 0.45, 60);
				if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: dropped %s, wr_slot_order \"%s\"", mDragType.GetClassName(), slotOrderStr());
				return;
			}
			// not moved: a pick, the gun it was pressed on
			int at = -1;
			for (int i = 0; i < mSubTypes.Size(); ++i) if (mSubTypes[i] == mDragType) at = i;
			if (at >= 0 && at < mSubHits.Size()) { mHovered = mSubHits[at]; commit(pmo); }
			return;
		}

		// RSQ HOLSTER WEB (owner 2026-11-07; replaces 11-06's alt-fire padlock): alt-fire on a card, a pick on the web,
		// next / prev by the shared rotation. wr_web.zs.
		if (webNetwork(e)) return;

		if (e.Name ~== "wr_grab")
		{
			let pmo = players[consoleplayer].mo;
			if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel t%d: take: card %d under hand %d", level.maptime, cardIndexOf(mHovered), mPokeHand);
			if (pmo != null && mOpen && mHovered != 0) commit(pmo);
			return;
		}

		if (e.Name ~== "wr_page")
		{
			let pmo = players[consoleplayer].mo;
			if (pmo == null || !mOpen) return;

			// WRAPS. With only two or three pages there is nowhere far to
			// get lost, and a hard stop at either end would leave the
			// forward-only case (no alt-fire bound at all) unable to come
			// back at all.
			// RSQ: with the inventory page gone the pages are WEAPONS and, with ModelSwapper,
			// MODELS -- so paging is a swap between the two, or nothing with one page.
			int n = pageCount();
			if (n < 2) return;
			mPage = (mPage == PAGE_WEAPONS) ? PAGE_MODELS : PAGE_WEAPONS;

			// A fan belongs to the page that opened it.
			collapseSlot();
			rebuildPage(pmo);
			feedback(Sound("wristrig/tick"), 0.30, 45);
			return;
		}

		if (e.Name ~== "wr_expand")
		{
			// Re-checked server-side, same gates InputProcess already
			// applied client-side, INCLUDING mTouching now -- an event in
			// flight can arrive after state that made it valid has
			// already changed (e.g. the hand drifted onto the card
			// between the client send and this running), and the client
			// gate is specifically the "aiming at range" gesture, not the
			// touch-grab one; missing this check let the at-range gesture
			// fire even after the player was already touching the card.
			let pmo = players[consoleplayer].mo;
			if (pmo != null && mOpen && !mTouching && mHovered != 0 && (mFansEnabled || nadeFan(mHovered))
				&& !belongsToExpansion(mHovered))
			{
				int cardIndex = cardIndexOf(mHovered);
				// The sheet's hit quad hovers but is no card: cardIndexOf gives
				// -1, expandSlot(-1) would collapse whatever fan is open and
				// return, and the success test below would then read -1 == -1.
				if (cardIndex < 0) return;
				expandSlot(pmo, cardIndex);
				// mExpanded == cardIndex, not a before/after mSubIds.Size()
				// comparison -- expandSlot() unconditionally collapses any
				// existing fan FIRST, so swapping from an open 4-variant
				// fan to a different 2-variant slot shrinks mSubIds even
				// on a genuine success, and the old size check reported
				// that as failure. expandSlot() only ever sets mExpanded
				// to the index it was asked for once it actually built a
				// fan for it (collapseSlot() resets mExpanded to -1 on
				// every early-return path), so this is the real success
				// signal regardless of the old and new fan's relative size.
				if (mExpanded == cardIndex)
				{
					feedback(Sound("wristrig/tick"), 0.30, 45);
					// The dwell timer would otherwise still be counting
					// toward the same expansion this gesture just did --
					// not wrong, just a wasted tic count sitting there
					// for no reason once the fan is already open.
					mDwellTics = 0;
				}
			}
			return;
		}
	}

	// Fire commits, and never reaches the gun.
	//
	// This has to happen here rather than by reading cmd.buttons in WorldTick:
	// by the time the playsim sees the button the shot is already going to
	// happen, and the only place to stop it is before the press becomes a
	// command at all. Returning true consumes the event.
	//
	// Narrow on purpose -- only while the rig is open AND a card is actually
	// under the hand. Any wider and opening the rig would deaden your trigger.
	override bool InputProcess(InputEvent e)
	{
		// RSQ HOLSTER WEB (11-07): next / prev weapon (either hand's bind) follow the shared rotation (wr_web.zs)
		if (webCycleKey(e)) return true;
		// RSQ WH7: a trigger let go while a fan is up ends a drag. Sent whenever a fan is up, not only while a drag
		// is known here: a press and its release can both land before the press's event has been processed.
		// NetworkProcess ignores it when nothing is held. Not consumed: the press may not have been ours.
		if (e.Type == InputEvent.Type_KeyUp && mOpen && (mDragging || mExpanded >= 0)
			&& (wr_Keybind.isKeyFor(e.KeyScan, "+attack") || wr_Keybind.isKeyFor(e.KeyScan, "+oh_attack")))
		{
			EventHandler.SendNetworkEvent("wr_drag", 0);
			return false;
		}
		if (!mOpen) return false;
		if (e.Type != InputEvent.Type_KeyDown) return false;
		// NOTHING IN THE WORLD WHILE THE RING IS UP (owner 2026-11-27: "when the wheel is open i don't want to be opening
		// doors or throwing grenades"): Use and the grenade keys (Brutal Doom's Toss Grenade, +user1; RSQ Grenade's Quick
		// Grenade) are eaten here for as long as the ring is up, lit card or not. The total freeze let Use through.
		bool world = wr_Keybind.isKeyFor(e.KeyScan, "+use") || wr_Keybind.isKeyFor(e.KeyScan, "+user1")
		          || wr_Keybind.isKeyFor(e.KeyScan, "rsqgn_quickthrow");
		// 2026-12-12 code read: with Hold Still While Open off the ring no longer sets CF_TOTALLYFROZEN (openRig), which
		// was what kept a trigger off the cards from firing. The weapon keys are eaten here instead, ring up, lit card or
		// not; the presses the ring wants are still read below before this answer is returned.
		world = world || wr_Keybind.isKeyFor(e.KeyScan, "+attack") || wr_Keybind.isKeyFor(e.KeyScan, "+oh_attack")
		      || wr_Keybind.isKeyFor(e.KeyScan, "+altattack") || wr_Keybind.isKeyFor(e.KeyScan, "+oh_altatk")
		      || wr_Keybind.isKeyFor(e.KeyScan, "+reload") || wr_Keybind.isKeyFor(e.KeyScan, "+zoom");
		// THE OFF HAND'S ALT FIRE ON A CARD PUTS THAT GUN IN THE OFF HAND AND THE RING STAYS UP (owner 2026-11-23, and
		// 2026-11-27: "this should be default behavior with no way to change"). It goes by the off hand's OWN beam
		// (mOffHit), not by the shared hover: with the main hand's beam on the data sheet, mHovered was the sheet and the
		// press went to the sheet below (a page turn) and nothing was picked (rig 2026-11-27, BD22 VR). The key bound to
		// both alt fires stays the main hand's, as webInput reads it. The sheet and the web keep their own presses below.
		if (mPage == PAGE_WEAPONS && mOffHit != 0 && mOffHit != mSheetHit && webNode(mOffHit) < 0
			&& wr_Keybind.isKeyFor(e.KeyScan, "+oh_altatk") && !wr_Keybind.isKeyFor(e.KeyScan, "+altattack"))
		{
			EventHandler.SendNetworkEvent("wr_alt", 1);
			return true;
		}
		if (mHovered == 0) return world;

		// +use WHILE HOVERING, NOT TOUCHING -- pop a fan instantly instead
		// of waiting out DWELL_TO_EXPAND. Deliberately the opposite reach
		// of the grab's own +use case three lines down: that one fires
		// only WHEN mTouching (a hand already on the card), this one only
		// when NOT touching (aiming at range) -- so the same key means two
		// different, non-overlapping things depending on how you are
		// pointing, rather than needing a second bind. Gated identically
		// to the dwell path itself (mFansEnabled, not already expanded)
		// so this can never open something the dwell timer couldn't.
		if (!mTouching && wr_Keybind.isKeyFor(e.KeyScan, "+use")
			&& (mFansEnabled || nadeFan(mHovered)) && !belongsToExpansion(mHovered)
			&& mHovered != mSheetHit)
		{
			EventHandler.SendNetworkEvent("wr_expand");
			return true;
		}

		// EITHER trigger. The rig is worn and worked by one hand, and which hand
		// that is depends on which key opened it -- so insisting on the main
		// trigger made the off-hand rig unusable with the off-hand controller.
		// Trigger takes it from any distance. USE TAKES NOTHING (owner 2026-11-27: "why would use take a card? it is
		// primary fire on either hand to choose and close, offhand secondary fire to choose and keep open, and mainhand
		// secondary fire to open rig assignment"): until then Use with the hand in a card took it, as the trigger does.
		bool fire = wr_Keybind.isKeyFor(e.KeyScan, "+attack")
		         || wr_Keybind.isKeyFor(e.KeyScan, "+oh_attack");
		bool alt  = wr_Keybind.isKeyFor(e.KeyScan, "+altattack")
		         || wr_Keybind.isKeyFor(e.KeyScan, "+oh_altatk");   // the fork's button name (d_main.cpp); "+oh_altattack" does not exist

		// THE SHEET PAGES, THE CARDS SELECT. Both read the fire buttons you
		// already have bound rather than taking binds of their own -- binding
		// alt-fire to a wheel action would COST you alt-fire, since a key
		// does one thing, and the wheel is not worth a weapon function.
		//
		// Consumed either way (return true), so neither shoots through the
		// open ring.
		if (mHovered != 0 && mHovered == mSheetHit)
		{
			if (fire) { EventHandler.SendNetworkEvent("wr_page", 1);  return true; }
			if (alt)  { EventHandler.SendNetworkEvent("wr_page", -1); return true; }
			return world;
		}

		// RSQ HOLSTER WEB (owner 2026-11-07): a press on the web (a holster ring, Clear, or the panel itself), and alt-fire
		// on a card -- the main hand's opens the web, the off hand's puts the card in the off hand (the ring stays up).
		// Consumed: neither ever fires. wr_web.zs.
		if (webInput(e, fire, alt)) return true;

		if (!fire) return world;

		// RSQ WH7: the trigger on a FAN card holds it. Let go without moving and it is picked, as a press on a fan
		// card always was; move onto another place in the fan, or onto the slot's own card, and the gun takes that
		// place in its slot (saved).
		if (fire && subIndexOf(mHovered) >= 0)
		{
			EventHandler.SendNetworkEvent("wr_drag", 1);
			return true;
		}

		EventHandler.SendNetworkEvent("wr_grab");
		return true;
	}


	// RSQ: the hold / tap / double-tap bind. See NetworkProcess "wr_press".
	int    mPressTic;        // when the button went down
	bool   mPressOpened;     // this press opened the ring (so its release may pick)
	int    mTapTic;          // when the last quick tap opened the ring, for the double tap
	// (2026-12-12 code read: mPrevWeap / mLastPickHand, what each hand held before its last pick, live in wr_Memory
	// now, so the double tap works across a map change.)

	// RSQ QoL ROUND (owner's picks, 2026-10-31). On: WH2 the sheet names the other guns on this gun's ammo
	// (sharedAmmoRow), WH3 one hand on each card at the release and each hand takes its gun (otherHandPick,
	// secondPick), WH4 a fan last-used first (promoteLastPicked), WH5 a gun with no ammo is not taken: Doom's dry
	// click and the hand keeps its gun (noAmmo, dryClick), WH7 the trigger held on a fan card drags it to a new
	// place in its slot, saved in wr_slot_order (wr_drag, tickDrag, dragTo). Options: WH6 wr_centre_held (layout),
	// WH8 wr_level_stats (the THIS LEVEL row; wr_stattracker.zs).
	// (WH4's last-used order, mUseCls / mUseAt, is in wr_Memory: 2026-12-12 code read)
	bool          mDragging;          // WH7: a fan card is held by the trigger
	Class<Weapon> mDragType;          // ...which gun
	bool          mDragMoved;         // ...and whether it has moved yet (a release without a move is a pick)
	bool          mFanQuiet;          // WH7: a fan rebuilt by a drag comes back without its grow-in or flash
	bool          mCentrePending;     // WH6: move the anchor once the ring's radius is known

	private void pressWheel(bool down)
	{
		let pmo = players[consoleplayer].mo;
		if (!pmo) return;
		int now = level.maptime;
		if (down)
		{
			mPressTic = now;
			// RSQ GROUP BY SLOT: a press while a slot is open goes back to the slots (the ring stays up)
			if (mOpen && mSlotOpen > 0)
			{
				mPressOpened = false;
				mTapTic = 0;
				navigate(pmo, backCardIndex());
				return;
			}
			if (mOpen)
			{
				// a second quick press on a ring a quick tap just opened: back to the last gun
				int dbl = int(cv("wr_doubletap", 10.0));
				bool doubled = dbl > 0 && mTapTic > 0 && now - mTapTic <= dbl;
				mPressOpened = false;
				closeRig(doubled);
				if (doubled) swapToPrevious(pmo);
				mTapTic = 0;
				return;
			}
			openRig(opensOnHand());
			mPressOpened = mOpen;
			return;
		}
		// released. LETTING GO TAKES NOTHING (owner 2026-11-27: "i've never known what hold, point, release ever meant so
		// remove it as an option"): the key opens the ring and closes it; a card is chosen with primary fire (either hand,
		// and the ring closes) or the off hand's secondary fire (the ring stays up). Until then a hold of Hold Time or
		// longer took the card under the pointing hand on the release, and each hand its own card (WH3).
		if (mPressOpened && mOpen) mTapTic = mPressTic;   // the ring stays up, and a second press soon after may follow
		mPressOpened = false;
	}

	// RSQ WH3: the gun whose card is under the OTHER hand (the one not driving the beam), when it is a different gun
	// from the first hand's card -- the same aim (and reach-in) the two-hand compare reads.
	private Weapon, int otherHandPick(PlayerPawn pmo)
	{
		if (!eitherHand() || mPage != PAGE_WEAPONS || mHovered == 0) return null, 0;
		int other = (mPokeHand == 1) ? 0 : 1;
		int oid; Vector2 ouv;
		Vector3 oo, od;
		[oo, od] = ringRay(pmo, other);   // the hand, not the laser
		[oid, ouv] = wr_BB.AimBillboard(oo, od, POINTER_RANGE);
		double touchR = cv("wr_touch", 7.0) * ringSc();
		if (touchR > 0.0)
		{
			int tid; Vector2 tuv; double td;
			[tid, tuv, td] = wr_BB.TouchBillboard(handPos(pmo, other) + handDir(pmo, other) * mTouchReach, touchR);
			if (tid != 0) oid = tid;
		}
		if (oid == 0 || oid == mHovered || oid == mSheetHit) return null, 0;
		if (roleOfId(oid) != ROLE_GUN || roleOfId(mHovered) != ROLE_GUN) return null, 0;   // RSQ GROUP BY SLOT: no gun there
		Class<Weapon> ca = HoveredClass();
		int keep = mHovered; mHovered = oid;
		Class<Weapon> cb = HoveredClass();
		mHovered = keep;
		if (!ca || !cb || ca == cb) return null, 0;
		// RSQ: that hand's own version of the card (resolvePick); a card whose home is the first hand is not a second pick
		Class<Weapon> rc; int rh;
		[rc, rh] = resolvePick(pmo, cb, other);
		if (rh != other || !rc) return null, 0;
		return Weapon(pmo.FindInventory(rc)), other;
	}

	// RSQ WH3: the second hand's gun, after commit() has given the first hand its own (and closed the ring).
	private void secondPick(PlayerPawn pmo, Weapon w, int hand, int firstHand)
	{
		if (mRigHand != firstHand) return;      // the first gun went to the other hand (one-handed): no second pick
		if (w.bNoHandSwitch && w.bOffhandWeapon != (hand == 1)) return;
		if (hand == 1 && offhandBraced(pmo)) { feedback(Sound("wristrig/nope"), 0.35, 60); return; }
		let first = (firstHand == 1) ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon;
		if (w == first) return;                 // never taken out of the first hand
		if (noAmmo(w)) { dryClick(w); return; } // WH5 for this hand too: it keeps its gun
		let had = (hand == 1) ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon;
		if (had == w) return;
		if (notOnWheel(w.GetClass())) return;   // (notOnWheel: never a second pick either)
		equipInstantly(pmo, w, hand);
		feedback(Sound("wristrig/lock"), 0.6, 70);
		if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: two-hand pick: hand %d takes %s", hand, w.GetClassName());
	}

	// RSQ WH5: nothing to fire at all -- nothing loaded, nothing in reserve, nothing for its own alt fire. A gun with
	// no ammo type always has something. Read from the amounts, not AmmoUse: Brutal Doom's guns declare AmmoUse 0 and
	// take their rounds themselves (the rig's slot list: every BD gun reads "use 0/0").
	private static bool noAmmo(Weapon w)
	{
		if (!w || (w.Ammo1 == null && w.Ammo2 == null)) return false;
		int loaded = ammoLoaded(w);
		if (loaded < 0 && w.Ammo2 != null) loaded = w.Ammo2.Amount;
		return loaded <= 0 && ammoReserve(w) <= 0 && ammoLeft2(w) <= 0;
	}

	// RSQ WH5: Doom's dry click -- Brutal Doom's own dry-fire click (Weapon/Empty, its DRYFIRE lump) when it is
	// loaded, the stock switch click (switches/normbutn) without it. The same weak pulse as a refused pick.
	private void dryClick(Weapon w)
	{
		bool bd = Wads.CheckNumForName("DRYFIRE", Wads.ns_sounds) >= 0;
		feedback(bd ? Sound("Weapon/Empty") : Sound("switches/normbutn"), 0.35, 60);
		if (cvBool("wr_debug", false))
			Console.Printf("RSQ Wheel: %s has no ammo: dry click (%s), the hand keeps its gun", w ? w.GetClassName() : 'none', bd ? "Weapon/Empty" : "switches/normbutn");
	}

	private void swapToPrevious(PlayerPawn pmo)
	{
		let mem = wr_Memory.Get();
		if (!mem) return;
		int hand = mem.mLastPickHand;
		let w = mem.mPrevWeap[hand];
		if (!w || w.Owner != pmo) return;
		let now = (hand == 1) ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon;
		if (hand == 1 && offhandBraced(pmo)) { feedback(Sound("wristrig/nope"), 0.35, 60); return; }
		// (notOnWheel: the double tap never brings back a saber, the whip or the ShieldSaw)
		if (notOnWheel(w.GetClass())) { feedback(Sound("wristrig/nope"), 0.35, 60); return; }
		equipInstantly(pmo, w, hand);
		mem.mPrevWeap[hand] = notOnWheel(now ? now.GetClass() : null) ? null : now;
		feedback(Sound("wristrig/lock"), 0.5, 60);
	}

	// RSQ: both hands point at and pick from the one ring (wr_either_hand, on by default).
	// Off, it is REMA's wheel per hand: the hand that opened it is the only one that picks.
	private bool eitherHand() const { return cvBool("wr_either_hand", true); }

	// RSQ 11-10 (one key): the hand the Open Wheel key opens the ring on, the Opens On row (0 main, 1 off).
	private int opensOnHand() const
	{
		return (int(cv("wr_toggle_prefer_hand", 0.0)) == 1) ? 1 : 0;
	}

	// Pressing the OTHER hand's toggle while one is open moves the rig across rather than closing it.
	// RSQ 11-10: the same toggle again closes it. The re-centre window (a quick repress re-anchored the ring) went
	// with the toggle keys: with the one key, a quick second press is the double tap (back to the last gun), and
	// a ring you turned away from swings back on its own (wr_follow).
	// The two alternate layouts have to reach back here when they commit, to
	// hand the session in. Same shape as their own Get().
	static wr_Rig Get()
	{
		return wr_Rig(EventHandler.Find("wr_Rig"));
	}

	private void toggle(int hand)
	{
		// RSQ: with either hand picking, the ring is not "that hand's" ring -- whichever bind
		// is pressed while it is open closes it.
		if (mOpen && eitherHand()) hand = mRigHand;

		if (mOpen && mRigHand == hand)
		{
			closeRig();
			return;
		}

		// Moving across hands takes the old ring down HARD. Letting it fold while
		// the new one grows would put two rings in the air at once, each holding
		// handles the other is about to clear.
		if (mOpen) { mHardClose = true; closeRig(); mHardClose = false; }

		openRig(hand);
	}

	transient int mTimeOpenAt, mTimeLast;   // RSQ OPEN TIMING (wr_debug): the tics after an opening
	private void openRig(int hand)
	{
		let pmo = players[consoleplayer].mo;
		if (pmo == null || players[consoleplayer].playerstate != PST_LIVE) return;

		// A ring still folding away from the last open is finished off now, or
		// its handles leak the moment the arrays below are cleared.
		if (mClosingTics > 0) { destroyPanels(); mClosingTics = 0; }


		// Same hand wears the cards and catches them. Reaching across with your
		// gun hand to arm your other one was backwards: it occupies the hand you
		// need, to fill the hand you do not.
		mRigHand    = hand;
		mPokeHand   = hand;
		mHaveAnchor = false;
		mTwoCmp     = false;
		mPage       = PAGE_WEAPONS;
		mSlotOpen   = 0;      // RSQ GROUP BY SLOT: every opening starts on the slots
		mStickLatch = false;
		mStickRimTics = 0;
		mWallK      = 1.0;    // RSQ KEEP OUT OF WALLS: fitted below, before the cards are made at that size

		// RSQ OPEN TIMING (2026-11-23, owner: "how do we stop it from lagging hard on opening?"): with wr_debug on, each
		// step's milliseconds and the real time between the next tics (the render's part: textures and models first drawn)
		bool tm = cvBool("wr_debug", false);
		int t0 = MSTime(), tA, tB, tC, tD, tE, tF, tG;
		resetOwnIcons();   // RSQ 11-05: the own-icon cache, resolved again once for this opening
		gatherWeapons(pmo);
		tA = MSTime();
		if (mTypes.Size() == 0) return;

		// RSQ: where it stands and how big, now that the card count is known (it was the first layout()'s job)
		solveAnchor(pmo);
		tB = MSTime();

		spawnPanels();
		tC = MSTime();
		spawnCardModels(pmo);
		tD = MSTime();
		buildSheet();
		tE = MSTime();
		buildStars();
		tF = MSTime();

		mOpen      = true;
		tellOpen();
		mHovered   = 0;
		mOffHit    = 0;
		mHoverTics = 0;
		mHavePoke  = false;
		mShapeSlot = -1;
		mExpanded  = -1;   // int fields start at 0, and 0 is card 0, not "no fan"
		mOpenTics  = 0;

		// NOT mCardPos.Clear() -- spawnPanels has already sized it, one entry
		// per card, five lines above. Clearing it here emptied it for the ring's
		// whole life, and everything that asks "where is that card" is guarded
		// by its size, so the hovered-card light and the commit sparks both
		// silently did nothing. Reset lives in destroyPanels, next to the arrays
		// it was built alongside.
		mFlipCard  = -1;
		mSubFlipCard = -1;
		mFlipTics  = 0;
		// Same guard idiom as wr_forward: an unset or fat-fingered value
		// resets to the shipped default rather than doing something with 0
		// or negative. Unguarded, 0 (or less) made WorldTick's
		// --mLockTics <= 0 check true on the very first tic, so the ring
		// flashed open and immediately auto-closed on every single summon
		// -- indistinguishable from the mod being completely broken, and a
		// player reasonably expecting "0 = no idle-close timer" got
		// exactly the opposite. The idle-close is a deliberate safety
		// feature (see the comment at its own check site, WorldTick) --
		// giving 0 a real "never expire" meaning would be removing that
		// safety net by config typo, so this floors instead of disabling.
		mLockTics  = int(cv("wr_locktics", 140));
		if (mLockTics <= 0) mLockTics = 140;
		mWarnedThisOpen = false;
		mDebugPainted = false;


		// Claim the sticks. Snap turn and stick movement are decided in the VR
		// input path before any script sees a button, so without this the same
		// thumbstick that is picking a card also spins and walks you.
		// 2026-12-12 code read: SuppressVRInput sets CF_TOTALLYFROZEN, which zeroes the stick's walking whatever Hold
		// Still While Open says, so Off could never walk as the README promises. The total freeze is now only taken with
		// Hold Still on; with it off the fire, alt fire, reload and zoom presses are eaten in InputProcess instead
		// (world, below), so a trigger off the cards still fires nothing.
		if (cvBool("wr_hold_still", true)) wr_VR.SuppressVRInput(true);
		holdStill(pmo, true);       // RSQ (owner 2026-11-23 08:08): no moving in the game while the wheel is up
		engineLaser(true);

		bulletTime(true);

		// spawnCentre went with the centre cell -- the data sheet stands there
		// now. See the note in layout() where its positioning used to be.
		layout(pmo);
		tG = MSTime();
		if (tm)
		{
			Console.Printf("WR open t%d: %d cards: gather %d ms, anchor %d, panels %d, models %d, sheet %d, stars %d, layout %d, total %d",
				level.maptime, mTypes.Size(), tA - t0, tB - tA, tC - tB, tD - tC, tE - tD, tF - tE, tG - tF, tG - t0);
			mTimeOpenAt = level.maptime;
			mTimeLast = MSTime();
		}

		// Declared once, resolved per frame. The engine's growth curve eases out
		// with a slight overshoot, which is the little bounce a card gets as it
		// settles -- and it is not a parameter, which is fine: it is a better
		// curve than the cubic that used to be here and it runs at the
		// renderer's rate rather than at script's 35Hz.
		int growTics = int(cv("wr_growtics", 6.0));
		if (growTics > 0)
		{
			for (int i = 0; i < mGroups.Size(); ++i)
			{
				wr_BB.AnimateBillboardGroup(mGroups[i], 0.0, 1.0, growTics);
			}
		}

		feedback(Sound("wristrig/open"), 0.40, 55);

		// WHAT ACTUALLY GOT BUILT, in one line.
		//
		// Deliberately narrow. Anything that fails LOUDLY -- a ring that does
		// not appear, a card in the wrong place -- needs no print, and a print
		// per event is how the console became noise the first time.
		//
		// These are the failures you cannot see. A canvas face falls back to a
		// composed one without a word, so "wr_canvas on and it looks identical"
		// reads exactly like "on and working subtly". An icon that resolves to
		// nothing leaves a blank card with no clue whether the weapon has no
		// pickup sprite or the lookup broke. Counting them is the difference
		// between a diagnosis and another round of guessing.
		if (cv("wr_debug", 0.0) > 0.0)
		{
			int faces = 0, icons = 0;
			for (int i = 0; i < mFaces.Size(); ++i)  { if (mFaces[i] != 0) ++faces; }
			for (int i = 0; i < mIcons.Size(); ++i)  { if (mIcons[i] != 0) ++icons; }

			bool wantCanvas = cv("wr_canvas", 0.0) > 0.0;
			// The ring is over the pool, so nothing was painted BY DESIGN --
			// reported separately below, and kept out of the NONE PAINTED
			// alarm, which means the canvas machinery is broken.
			bool overPool  = wantCanvas && mIds.Size() > FACE_POOL;

			Console.Printf(
				"\c[Gold]RSVR HUD\c- %d cards | plate %s | faces %d/%d%s | icons %d | hand %s",
				mIds.Size(),
				(plateKind() == wr_BB.BB_SDFPANEL) ? "sdf" : "sampled",
				faces, (wantCanvas && !overPool) ? mIds.Size() : 0,
				(wantCanvas && !overPool && faces == 0) ? " \c[Red]NONE PAINTED\c-" : "",
				icons,
				(mRigHand == 1) ? "off" : "main");

			// Named separately because it is the one with a known cause and a
			// known fix, rather than a number to interpret.
			if (wantCanvas && !overPool && faces == 0)
			{
				Console.Printf("\c[Gold]RSVR HUD\c- canvas returned nothing: "
					"WRFACEnn undeclared, or animdefs.txt not loaded");
			}
			if (overPool)
			{
				Console.Printf("\c[Gold]RSVR HUD\c- %d cards over the pool of %d, "
					"whole ring composed -- lower wr_subcards_max to keep it under",
					mIds.Size(), FACE_POOL);
			}
		}
	}


	// quiet is for the close that follows a commit, which has already made the
	// louder noise of its own -- two sounds a frame apart read as a stutter.
	// RSQ HOLD STILL (owner 2026-11-23 08:08: "i don't think we should move at all really since time is frozen. it's one
	// thing if i want to walk around my playspace but not moving in game at doom speeds"): while the wheel is up the body
	// is frozen in place (CF_FROZEN: no stick or key movement, no jumping; looking and walking your room still work) and
	// its sliding stopped; handed back when it closes. Hold Still While Open (wr_hold_still, on).
	bool mHeldStill;
	void holdStill(PlayerPawn pmo, bool on)
	{
		let p = pmo ? pmo.player : null;
		if (!p) return;
		if (on)
		{
			if (!cvBool("wr_hold_still", true)) return;
			if (!(p.cheats & CF_FROZEN)) { p.cheats |= CF_FROZEN; mHeldStill = true; }
			pmo.vel.xy = (0, 0);
			if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel t%d: hold still on (frozen %d)", level.maptime, (p.cheats & CF_FROZEN) != 0);
			return;
		}
		if (mHeldStill) { p.cheats &= ~CF_FROZEN; mHeldStill = false; }
		mTurnHeld = false;
		if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel t%d: hold still off (frozen %d)", level.maptime, (p.cheats & CF_FROZEN) != 0);
	}

	// RSQ HOLD THE TURN (rig 2026-11-27, Wheel.md row 6: the right stick's snap turn still turned the player with the ring
	// up). QuestZDoom turns the player for the stick in its VR input code, before any script, and folds it into the
	// same view-angle change a head turn makes (QzDoom/VrInputDefault.cpp, snapTurn; CF_TOTALLYFROZEN no longer zeroes
	// cmd.yaw in QuestZDoom's player.zs, and a mod may not set vr_snapTurn outside a menu). So the turn is handed back:
	// the angle goes back by it and player.resetDoomYaw makes QuestZDoom take its view yaw from the player again, as the
	// engine's own scripts do after they set a player's angle. Which turns are the stick's:
	//   SNAP (vr_snapTurn over 10): the view jumps by exactly vr_snapTurn in one tic. No head turns 45 degrees in 1/35 s.
	//   SMOOTH (10 or less): the stick turns the tracking space, so both hands' headings repeat the view's turn, a tic
	//     later (QuestZDoom builds them on its view yaw in the frame after; rig F3_W6: view -5 at t75, hands -5 at t76),
	//     plus the hands coming back after a turn handed back (mTurnBack). A head turn leaves the hands alone, except one
	//     tic as it starts or stops (rig F3_W6 t100 / t110: hands -4 then +4), so two tics in a row must agree before
	//     anything is handed back (then both are).
	// Looking round is untouched. Under Hold Still While Open, as the walking is.
	bool   mTurnHeld;
	double mTurnA, mTurnH0, mTurnH1;
	double mTurnPend;          // the view's turn last tic, waiting for the hands to show whether it was the stick's
	double mTurnRun;           // smooth: the view's turns of the agreeing tics not yet handed back
	int    mTurnStreak;        // smooth: tics in a row the hands repeated the view's turn
	int    mTurnQuiet;         // tics after a snap was handed back, while the hands settle
	Array<double> mTurnBack;   // smooth: the hands' coming back after a turn handed back (+amount), oldest first
	Array<int> mTurnBackAt;
	const TURN_SHARED = 0.6;   // degrees: how closely both hands must repeat the view's turn for it to be the stick's
	private void turnBack(PlayerPawn pmo, double by)
	{
		pmo.angle -= by;
		pmo.player.resetDoomYaw = true;
		if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel t%d: stick turn %.1f handed back (ring up)", level.maptime, by);
	}
	void holdTurn(PlayerPawn pmo)
	{
		if (!pmo || !pmo.player) return;
		double a = pmo.angle, h0 = pmo.AttackAngle, h1 = pmo.OffhandAngle;
		if (!mTurnHeld)
		{
			mTurnHeld = true; mTurnA = a; mTurnH0 = h0; mTurnH1 = h1; mTurnPend = 0; mTurnRun = 0; mTurnStreak = 0;
			mTurnQuiet = 0; mTurnBack.Clear(); mTurnBackAt.Clear();
			return;
		}
		double dA = Actor.DeltaAngle(mTurnA, a);
		double d0 = Actor.DeltaAngle(mTurnH0, h0), d1 = Actor.DeltaAngle(mTurnH1, h1);
		double snap = vr_snapTurn;
		if (cvBool("wr_debug", false) && (abs(dA) > 0.05 || abs(d0) > 0.05 || abs(d1) > 0.05))
			Console.Printf("RSQ Wheel t%d: turn view %.1f, hands %.1f %.1f, last tic's view turn %.1f", level.maptime, dA, d0, d1, mTurnPend);
		if (snap > 10.0)
		{
			if (abs(abs(dA) - snap) < 1.0) { turnBack(pmo, dA); dA = 0; mTurnQuiet = 4; }
		}
		else if (mTurnQuiet <= 0 && abs(d0 - d1) < TURN_SHARED)
		{
			double d = (d0 + d1) * 0.5, back = 0;
			bool agree = false;
			for (int k = 0; k <= mTurnBack.Size(); k++)
			{
				if (k > 0) back += mTurnBack[k - 1];
				if (abs(d - back - mTurnPend) >= TURN_SHARED) continue;
				for (int c = 0; c < k; c++) { mTurnBack.Delete(0); mTurnBackAt.Delete(0); }
				agree = abs(mTurnPend) > 0.05;
				break;
			}
			if (agree)
			{
				mTurnStreak++;
				mTurnRun += mTurnPend;
				if (mTurnStreak >= 2) { turnBack(pmo, mTurnRun); mTurnBack.Push(-mTurnRun); mTurnBackAt.Push(level.maptime); mTurnRun = 0; }
			}
			else { mTurnStreak = 0; mTurnRun = 0; }
		}
		else { mTurnStreak = 0; mTurnRun = 0; }
		if (mTurnQuiet > 0) mTurnQuiet--;
		while (mTurnBackAt.Size() > 0 && level.maptime - mTurnBackAt[0] > 6) { mTurnBack.Delete(0); mTurnBackAt.Delete(0); }
		mTurnPend = dA;
		mTurnA = pmo.angle; mTurnH0 = h0; mTurnH1 = h1;
	}

	// 2026-12-12 code read (combined rig check: with the ring up, 22/40 snaps at 90 and 72 Hz threw a free-fist punch,
	// "RSQML punch L swing 9.78 m/s"). The hand-back ran in this handler's WorldTick, in load order: after the readers loaded
	// before RSQ Wheel (they saw the snap, then the hand-back as a second step a tic later) and BEFORE those loaded after it
	// (they never saw the pawn turn at all, while the frames drawn in between still turned the hands: a swing out of
	// nothing). It now runs from wr_TurnBack, ordered after every other handler, so every reader of the series sees the
	// same two yaw steps -- the snap, and the hand-back the tic after -- and each step is the snap rule's to take out
	// (RSQ Melee gloves/shove/club, the throw and gesture templates, Distance Grab: every step owes one hand arrival).
	// THE RING TELLS RSQ MELEE WHEN IT OPENS AND CLOSES (work order item 11, 2026-12-23; Melee core.zs THE RING, TOLD).
	// Melee asked this mod "is the ring open" by name every tic, to keep a hand on the ring from being read as a punch.
	// The ring says it instead, the moment it changes, and says where it stands once a second (the hello: a Melee that
	// has not heard from the ring for two seconds asks as before, so a Wheel from before this, or none, changes nothing).
	// A Melee from before this ignores the word. Asked by name: neither mod needs the other.
	transient Service mMeleeSvc;
	transient int mMeleeLook;
	void tellOpen()
	{
		if (!mMeleeSvc && gametic >= mMeleeLook)
		{
			mMeleeLook = gametic + 35;
			let it = RSQWR_Lookup.Find("RSQML_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSQML_Service') { mMeleeSvc = s; break; }
		}
		if (mMeleeSvc) mMeleeSvc.GetInt("told.wheel", "", mOpen ? 1 : 0);
	}

	// THE MASTER SWITCH MIRRORED ONTO wr_suppress_native_wheel, ONCE A TIC (NetworkProcess has the why). Answers the mode.
	transient CVar pcSup;
	transient int mMirrorTic;
	int mirrorMode()
	{
		if (!pcMode) pcMode = RSQWR_CvKeep.Find("wr_wheel_mode");
		int mode = pcMode ? pcMode.GetInt() : 1;
		if (mMirrorTic == gametic + 1) return mode;
		mMirrorTic = gametic + 1;
		if (!pcSup) pcSup = RSQWR_CvKeep.Find("wr_suppress_native_wheel");
		if (pcSup && pcSup.GetBool() != (mode != 2)) pcSup.SetBool(mode != 2);
		return mode;
	}

	void turnTick()
	{
		if (!mOpen) { mTurnHeld = false; return; }     // (closed: no setting is read)
		if (!pcHoldStill) pcHoldStill = RSQWR_CvKeep.Find("wr_hold_still");   // found once (wr_inspect.zs cvAt)
		if (cvAt(pcHoldStill, 1.0) > 0.0) { let hp = players[consoleplayer].mo; if (hp && hp.player.playerstate == PST_LIVE) holdTurn(hp); }
		else mTurnHeld = false;
	}

	private void closeRig(bool quiet = false)
	{
		mDragging = false;   // RSQ WH7
		{ let hp = players[consoleplayer].mo; if (hp) holdStill(hp, false); }   // RSQ HOLD STILL: the body is handed back

		// Only if there is a ring to fold: PlayerDied and WorldUnloaded call
		// this unconditionally, and a click plus a buzz on every death and
		// every level exit with nothing on screen is noise.
		if (!quiet && (mOpen || mClosingTics > 0)) feedback(Sound("wristrig/close"), 0.18, 35);

		// THE RING FOLDS AWAY RATHER THAN BLINKING OUT.
		//
		// Everything that belongs to the PLAYER is handed back on this tic --
		// the weapon, the laser, the sticks, bullet time. None of that may wait
		// on an animation; a gun you cannot fire for a fifth of a second because
		// a menu is still playing is a menu that got you killed.
		//
		// Only the billboards linger. The group is told to collapse to zero and
		// the handles are destroyed CLOSE_TICS later by the tick, which is what
		// a group scaled to zero is for: it draws nothing, so the last frame is
		// empty whether or not the destroy has landed yet.
		if (!mHardClose && mIds.Size() > 0 && CLOSE_TICS > 0)
		{
			for (int i = 0; i < mGroups.Size(); ++i)
			{
				wr_BB.AnimateBillboardGroup(mGroups[i], 1.0, 0.0, CLOSE_TICS);
			}
			if (mFanGroup != 0)    wr_BB.AnimateBillboardGroup(mFanGroup,    1.0, 0.0, CLOSE_TICS);
			glFold();   // RSQ GL
			webClose(); webDecorClear(false); webDecorClear(true);   // RSQ HOLSTER WEB: not in the cards' groups, gone at once

			mClosingTics = CLOSE_TICS;

			// The playsim half of the close happens now regardless.
			let pmoNow = players[consoleplayer].mo;
			engineLaser(false);
			wr_VR.SuppressVRInput(false);
			bulletTime(false);
			releaseDecor();

			mOpen     = false;
			tellOpen();
			mHovered  = 0;
			mOffHit   = 0;
			mTouching = false;
			return;
		}

		clearCardModels();
		destroyPanels();
	}

}
