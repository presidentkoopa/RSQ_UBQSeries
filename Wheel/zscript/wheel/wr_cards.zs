// RSQ Wheel -- wr_Rig, continued (zscript.zs holds the class's head; work order item 11, 2026-12-23: the one
// 11,534-line file split by job, moved and not rewritten).
// THE CARDS: what goes on the ring (weapons, items), each card's art, color and label.
extend class wr_Rig
{
	//==========================================================================
	// What goes on the rig
	//==========================================================================

	// Walked straight off WeaponSlots rather than sorted out of AllActorClasses.
	// Slots 1..9 then 0 is already the order the player thinks in, so there is
	// nothing to sort.
	// ONE CARD PER SLOT, at a FIXED cell.
	//
	// Filling cells left to right in pickup order meant the shotgun moved every
	// time you found something new, so nothing could ever be learned by feel.
	// Binding a slot to a cell fixes that: slot 1 is top left forever, whether
	// or not you own anything in slots 2 through 7.
	//
	// The card's face is the slot's first admissible weapon -- what you would
	// get by taking the slot outright. The rest of that slot lives behind it.
	// Total admissible weapons across every slot -- the number gatherWeapons()
	// needs BEFORE it can decide flat or collapsed. Built by summing
	// slotWeapons() rather than re-filtering inventory a third time: that
	// function is already the one place the admissibility test (owned, not
	// forbidden to this hand) lives, and this and the card-building loop
	// below both defer to it so neither can disagree with the other about
	// how many weapons there are.
	private int countAdmissible(PlayerPawn pmo)
	{
		int total = 0;
		for (int pass = 0; pass < 10; ++pass)
		{
			int slot = (pass == 9) ? 0 : pass + 1;
			Array<Class<Weapon> > variants;
			slotWeapons(pmo, slot, variants);
			total += variants.Size();
		}
		return total;
	}

	// WHAT GOES ON THE RING, for whichever page is showing. The weapon body
	// below is untouched and still the default -- the other two are additions
	// beside it, not a rewrite of it.
	private void gatherWeapons(PlayerPawn pmo)
	{
		if (mPage == PAGE_MODELS)    { gatherModels(pmo);    return; }
		gatherWeaponCards(pmo);
	}


	// MODELSWAPPER'S SHELF FOR THE GUN IN YOUR HAND.
	//
	// The ring shows the RECOMMENDED models -- the ones on that weapon's own
	// archetype shelf, so a shotgun offers shotguns. ModelSwapper's "any"
	// shelf (every model it has, for putting a chainsaw on a rocket launcher)
	// is the deliberate escape hatch and is not what a first look should be
	// crowded with.
	//
	// The card CLASS is the held weapon itself, repeated -- a model is not an
	// actor and has no class of its own. Only the label differs per card,
	// which is the whole reason mCardLabel exists.
	private void gatherModels(PlayerPawn pmo)
	{
		// NO FANS ON THIS PAGE. mFansEnabled is written in exactly one place --
		// gatherWeaponCards -- so a ring opened on the weapons page with a big
		// loadout carried it true straight across a page flip. The dwell trigger
		// is gated on mFansEnabled and not on mPage, so resting on an INVENTORY
		// card unfolded a fan of weapon cards out of it: both non-weapon gatherers
		// push slot 0 for every card, so expandSlot resolved slot 0's weapons.
		// Pressing fire on one of those is then swallowed and dropped, so the
		// trigger is consumed and nothing happens. Audit finding #23 / #28.
		mFansEnabled = false;

		let held = (mRigHand == 1) ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon;
		if (held == null) return;

		int hand = (mRigHand == 1) ? 1 : 0;

		bool ok; string arche, donor; int pick, count;
		[ok, arche, pick, count, donor] = wr_CompatModelSwapper.StateOf(hand);
		if (!ok || count <= 0) return;

		for (int i = 0; i < count; ++i)
		{
			mTypes.Push(held.GetClass());
			mCardLabel.Push(wr_CompatModelSwapper.NameAt(hand, i));
			mCardSlots.Push(0);

			// The one you are wearing reads differently from the rest, which
			// is the only state a model card has.
			mCardColor.Push(i == pick ? COLOR_HOVER : COLOR_IDLE);
			mSlotCount.Push(1);
			mSlotAllDry.Push(false);
		}
	}

	private void gatherWeaponCards(PlayerPawn pmo)
	{
		mTypes.Clear();
		mCardLabel.Clear();
		mCardSlots.Clear();
		mCardColor.Clear();
		mSlotCount.Clear();
		mSlotAllDry.Clear();
		mCardRole.Clear();

		// RSQ GROUP BY SLOT (owner 2026-11-15, his pick 1 of "what do we do about our massive wheel"; Always Group): the
		// ring is the slots, and a slot opens into a ring of its own guns. No fans while it is on: a slot's guns have their ring.
		bool group = groupBySlots();
		// RSQ ITEMS: the ITEMS ring, in every Ring Layout; with nothing left for it, the slots
		if (onItems()) { if (gatherItemRing(pmo)) return; mSlotOpen = 0; }
		if (group && mSlotOpen > 0 && gatherOneSlot(pmo, mSlotOpen - 1)) return;
		if (group) mSlotOpen = 0;   // the slot it was in has fewer than two guns now: the slots

		// FLAT WHILE IT CAN AFFORD TO, COLLAPSED ONCE IT HAS TO.
		//
		// This used to be wr_subcards, a plain on/off switch for the whole
		// game: either every slot always fanned, or every weapon always got
		// its own card. Counting first and comparing to wr_subcards_max makes
		// it a per-loadout decision instead -- nine weapons stays flat and
		// readable, fifty collapses to the same nine learnable bearings it
		// always would have, and nothing has to be reconfigured crossing that
		// line because the ring crosses it by itself.
		// RSQ (owner 2026-11-17): only Group When Crowded counts. Every Weapon Its Own Card never collapses, whatever
		// wr_subcards_max says; Always Group has its slots instead of fans.
		mFansEnabled = !group && ringLayout() == LAYOUT_CROWDED && countAdmissible(pmo) > max(0, int(cv("wr_subcards_max", 10)));

		// Every slot Doom has, not the eight a 3x3 happened to hold. Slot 0 is
		// walked last because that is where the engine's own cycling puts it.
		for (int pass = 0; pass < 10; ++pass)
		{
			int slot = (pass == 9) ? 0 : pass + 1;

			Array<Class<Weapon> > variants;
			slotWeapons(pmo, slot, variants);
			dropFists(variants);   // RSQ: the fist has its one card (ensureFistCards), fanned or flat
			if (variants.Size() == 0) continue;

			// COLLAPSED ONLY: move the remembered pick to the front. The test
			// and the swap now live in promoteLastPicked() -- unchanged, but
			// in ONE place, because expandSlot() decides what to leave out of
			// a fan from this same ordering and was reading the unpromoted
			// list. See the note on the helper for what that cost.
			promoteLastPicked(slot, variants);

			// RSQ GROUP BY SLOT: a slot of two or more guns is ONE card that opens the slot (ROLE_SLOT). It wears the gun
			// you last had in a hand from that slot (the slot's first, in its own order, if none yet) and says how many
			// guns it holds. A slot of one gun is that gun's own card, taken directly, as on the flat ring.
			if (group && variants.Size() > 1)
			{
				Class<Weapon> face = variants[0];
				int faceAt = usedAt(face);
				for (int vi = 1; vi < variants.Size(); ++vi)
				{
					int at = usedAt(variants[vi]);
					if (at > faceAt) { face = variants[vi]; faceAt = at; }
				}
				let fheld = Weapon(pmo.FindInventory(face));
				mTypes.Push(face);
				mCardSlots.Push(slot);
				mCardColor.Push(cardColorFor(fheld, slot));
				mSlotCount.Push(variants.Size());
				bool sDry = true;
				for (int vi = 0; vi < variants.Size(); ++vi)
				{
					let vHeld = Weapon(pmo.FindInventory(variants[vi]));
					if (vHeld != null && ammoLoaded(vHeld) != 0) { sDry = false; break; }
				}
				mSlotAllDry.Push(sDry);
				mCardRole.Push(ROLE_SLOT);
				continue;
			}

			// FANS, OR EVERYTHING ON THE RING -- decided once, above, for the
			// whole ring, so two slots can never disagree about which mode
			// the ring is in.
			//
			// Collapsed: one card, this slot's first admissible weapon, and
			// the rest fan out of it on dwell -- the ring stays one card per
			// slot, which is what makes its bearings learnable by feel, slot 4
			// in the same direction whether you own one weapon there or five.
			//
			// Flat: every weapon in the slot gets its own card and the ring
			// grows to fit. It can afford to -- the radius already scales
			// with the count so the chord between neighbours stays above a
			// card width. What it gives up is the fixed bearing: picking up a
			// second plasma rifle moves everything after it round the ring.
			int show = mFansEnabled ? 1 : variants.Size();

			for (int k = 0; k < show; ++k)
			{
				Class<Weapon> type = variants[k];
				let held = Weapon(pmo.FindInventory(type));
				if (held == null) continue;

				mTypes.Push(type);
				mCardSlots.Push(slot);

				// RESOLVED ONCE, HERE, NOT PER FRAME. paintFace repaints
				// every tic in canvas mode -- see the note above
				// repaintFaces -- and cardColorFor's tier branch is a
				// cross-mod Service round trip, which belongs at build
				// time once per weapon, not multiplied by every card
				// every tic.
				mCardColor.Push(cardColorFor(held, slot));

				// PARALLEL TO mTypes, ONE PUSH PER CARD -- not one per slot.
				// A flat ring puts several cards on one slot, and each of
				// them needs its own entry here or every array after this
				// point in the file drifts out of index with mTypes. The
				// value itself only matters on a collapsed card (the stack
				// badge below reads it); on a flat one it is always
				// variants.Size() == 1, since nothing is left behind a card
				// that already has its own.
				mSlotCount.Push(variants.Size());

				// Checked across EVERY variant in the slot, not just this
				// shown one -- the point is telling a player, before they
				// spend the dwell to expand a fan, whether any of what is
				// hidden behind this card is actually worth reaching. A
				// flat card (variants.Size() == 1) never has anything
				// hidden, so it is never marked dry here regardless of its
				// own ammo -- that is what the card's own ammo readout is
				// for.
				bool allDry = variants.Size() > 1;
				if (allDry)
				{
					for (int vi = 0; vi < variants.Size(); ++vi)
					{
						let vHeld = Weapon(pmo.FindInventory(variants[vi]));
						if (vHeld != null && ammoLoaded(vHeld) != 0) { allDry = false; break; }
					}
				}
				mSlotAllDry.Push(allDry);
				mCardRole.Push(ROLE_GUN);
			}
		}

		ensureFistCards(pmo);
		addItemsCard(pmo);   // RSQ ITEMS: last, after every weapon
	}

	// RSQ GROUP BY SLOT: THE WEAPON LEVEL. The BACK card first (always at the ring's first bearing, top left), then every
	// gun of this slot this hand may take, in the slot's own order (a dragged order, wr_slot_order, when there is one), so
	// each gun keeps its bearing from one opening to the next. False (nothing built) when the slot has fewer than two guns.
	private bool gatherOneSlot(PlayerPawn pmo, int slot)
	{
		Array<Class<Weapon> > variants;
		slotWeapons(pmo, slot, variants);
		dropFists(variants);   // the fist keeps its one card, on the slots
		if (variants.Size() < 2) return false;
		promoteLastPicked(slot, variants);   // with fans off: the saved order only

		mFansEnabled = false;
		mTypes.Push((class<Inventory>)('wr_BackCard'));
		mCardSlots.Push(slot);
		mCardColor.Push(COLOR_BACK);
		mSlotCount.Push(variants.Size());
		mSlotAllDry.Push(false);
		mCardRole.Push(ROLE_BACK);

		for (int k = 0; k < variants.Size(); ++k)
		{
			let held = Weapon(pmo.FindInventory(variants[k]));
			if (held == null) continue;
			mTypes.Push(variants[k]);
			mCardSlots.Push(slot);
			mCardColor.Push(cardColorFor(held, slot));
			mSlotCount.Push(1);
			mSlotAllDry.Push(false);
			mCardRole.Push(ROLE_GUN);
		}
		return true;
	}

	// Every weapon of one slot this hand may take, in slot order.
	private void slotWeapons(PlayerPawn pmo, int slot, out Array<Class<Weapon> > into)
	{
		into.Clear();

		let slots = players[consoleplayer].weapons;
		if (slots == null) return;

		int n = slots.SlotSize(slot);
		for (int j = 0; j < n; ++j)
		{
			Class<Weapon> type = slots.GetWeapon(slot, j);
			if (type == null) continue;

			let held = Weapon(pmo.FindInventory(type));
			if (held == null) continue;

			// STOWED IS NOT A CANDIDATE. Weapon.CheckAmmo refuses a
			// bHolsterHidden weapon outright, but this wheel equips by handing
			// the gun to a hand without ever going through CheckAmmo -- so
			// offering a stowed weapon here gives the player one that can never
			// fire, while whatever mount it came off still believes it is
			// seated. The engine's own VR wheel already drops these
			// (IsWheelWeaponUsable, hw_vrwheel.cpp) and this list has to agree
			// with it, or the two wheels disagree about what the player owns.
			//
			// bHolsterHidden ONLY. A stow usually sets bNoAutoSwitchTo as well,
			// but that flag is also a legitimate authored statement about
			// AUTOMATIC switching, and a deliberate pick off the ring is not
			// that -- filtering on it would hide guns nothing has stowed.
			// RSQ: no bHolsterHidden on QZD 17.3 (a REMA weapon flag); nothing is skipped.

			// RSQ (owner 2026-12-14, notOnWheel): the sabers, the whip and the ShieldSaw are no cards
			if (notOnWheel(type)) continue;
			// RSQ ITEMS: a gadget's card is on the ITEMS ring instead
			if (isGadget(type) && itemsOn()) continue;
			// RSQ (BD22 VR one entry): an off-hand version is not a card of its own while you own its gun
			Class<Weapon> mainGun = mainOfCopy(type);
			if (mainGun && pmo.FindInventory(mainGun)) continue;
			// RSQ (owner 2026-11-06): a weapon with a home hand (homeHandOf) is offered to either hand
			if (!eitherHand() && held.bNoHandSwitch && held.bOffhandWeapon != (mRigHand == 1) && homeHandOf(type) < 0) continue;

			into.Push(type);
		}
	}

	// THE CARD'S FACE WEAPON, FIRST IN THE LIST.
	//
	// Split out of gatherWeaponCards because expandSlot() needs the SAME
	// ordering and was reading the raw one. Both call slotWeapons(), and both
	// then treat entry 0 as "the one already on the card" -- gatherWeaponCards
	// to decide what to paint on it, expandSlot to decide what to leave OUT of
	// the fan. A promotion applied in one and not the other means the fan hides
	// the wrong weapon, and it did: one ordinary fan pick sets mLastPicked, so
	// the next open promoted that weapon to the front of the CARD's list while
	// the fan still skipped the RAW slot's first entry. The picked weapon then
	// appeared twice (on the card and in its own fan) and the raw first weapon
	// appeared nowhere at all -- unreachable from the ring entirely, from one
	// perfectly normal selection.
	//
	// COLLAPSED ONLY, exactly as it always was: a flat ring shows every variant
	// anyway (order becomes which bearing each sits at, not which one leads),
	// and both expandSlot call sites are already gated on mFansEnabled, so this
	// check reads the same answer for both callers rather than changing either.
	//
	// in out, not out: this REORDERS what the caller already filled rather than
	// filling it. Precedent for the shape -- an array parameter declared in out
	// and handed a plain local -- is wadsrc statscreen.zs:1036
	// GetSortedPlayers(in out Array<int>), called from statscreen_dm.zs:203.
	// RSQ QoL (owner's picks WH4, WH7, 2026-10-31): the whole order, not only the front. A slot the player has arranged
	// by dragging (WH7, wr_slot_order) keeps that order, fanned or flat. Otherwise a fan is LAST-USED FIRST (WH4): the
	// card shows the gun last in a hand (the one you hold, usually) and the fan the rest by how recently each was
	// held; guns never held keep slot order behind them. A flat ring keeps slot order, so its bearings stay put.
	private void promoteLastPicked(int slot, in out Array<Class<Weapon> > variants)
	{
		if (variants.Size() < 2) return;
		if (savedOrder(slot, variants)) return;
		if (!mFansEnabled) return;
		Array<int> at;
		for (int i = 0; i < variants.Size(); ++i) at.Push(usedAt(variants[i]));
		for (int i = 1; i < variants.Size(); ++i)    // stable insertion sort, newest first
		{
			Class<Weapon> c = variants[i];
			int t = at[i];
			int j = i - 1;
			while (j >= 0 && at[j] < t) { variants[j + 1] = variants[j]; at[j + 1] = at[j]; j--; }
			variants[j + 1] = c;
			at[j + 1] = t;
		}
	}

	// WH4: every tic, the guns in the hands are stamped as used now.
	private void stampUse()
	{
		let p = players[consoleplayer];
		let mem = wr_Memory.Get();
		if (!mem) return;
		for (int h = 0; h < 2; ++h)
		{
			let w = (h == 1) ? p.OffhandWeapon : p.ReadyWeapon;
			if (!w) continue;
			Class<Weapon> c = w.GetClass();
			int i = 0;
			while (i < mem.mUseCls.Size() && mem.mUseCls[i] != c) i++;
			if (i == mem.mUseCls.Size()) { mem.mUseCls.Push(c); mem.mUseAt.Push(level.totaltime); }
			else mem.mUseAt[i] = level.totaltime;
		}
	}

	private int usedAt(Class<Weapon> c) const
	{
		let mem = wr_Memory.Get();
		if (!mem) return -1;
		for (int i = 0; i < mem.mUseCls.Size(); ++i) if (mem.mUseCls[i] == c) return mem.mUseAt[i];
		return -1;
	}

	// WH7: wr_slot_order holds each arranged slot as "slot:Class,Class,...;" (class names, first = the slot's card).
	static clearscope string slotOrderStr()
	{
		let c = RSQWR_CvKeep.Find("wr_slot_order");
		return c ? c.GetString() : "";
	}

	private static bool slotOrderOf(int slot, out Array<String> names)
	{
		names.Clear();
		Array<String> parts;
		slotOrderStr().Split(parts, ";", TOK_SKIPEMPTY);
		for (int i = 0; i < parts.Size(); ++i)
		{
			Array<String> kv;
			parts[i].Split(kv, ":");
			if (kv.Size() == 2 && kv[0].ToInt() == slot)
			{
				kv[1].Split(names, ",", TOK_SKIPEMPTY);
				return names.Size() > 0;
			}
		}
		return false;
	}

	// the saved order applied: named guns first, in their saved order; any gun picked up since keeps slot order after
	private bool savedOrder(int slot, in out Array<Class<Weapon> > v)
	{
		Array<String> names;
		if (!slotOrderOf(slot, names)) return false;
		Array<Class<Weapon> > res;
		for (int n = 0; n < names.Size(); ++n)
		{
			for (int i = 0; i < v.Size(); ++i)
			{
				if (!v[i]) continue;
				string cn = v[i].GetClassName();
				if (cn ~== names[n]) { res.Push(v[i]); v[i] = null; break; }
			}
		}
		for (int i = 0; i < v.Size(); ++i) if (v[i]) res.Push(v[i]);
		v.Move(res);
		return true;
	}

	private static void saveSlotOrder(int slot, Array<Class<Weapon> > v)
	{
		Array<String> parts;
		slotOrderStr().Split(parts, ";", TOK_SKIPEMPTY);
		string res = "";
		for (int i = 0; i < parts.Size(); ++i)
		{
			Array<String> kv;
			parts[i].Split(kv, ":");
			if (kv.Size() == 2 && kv[0].ToInt() == slot) continue;
			res = res .. parts[i] .. ";";
		}
		res = res .. slot .. ":";
		for (int i = 0; i < v.Size(); ++i) res = res .. (i ? "," : "") .. v[i].GetClassName();
		res = res .. ";";
		let c = RSQWR_CvKeep.Find("wr_slot_order");
		if (c) c.SetString(res);
	}

	// WH7, every tic of a drag: over another fan card, the held gun takes that card's place (the fan is rebuilt in the
	// new order at once, so the gun moves under the hand).
	private void tickDrag(PlayerPawn pmo)
	{
		if (mExpanded < 0) { mDragging = false; return; }
		int to = subIndexOf(mHovered);
		if (to < 0 || to >= mSubTypes.Size() || mSubTypes[to] == mDragType) return;
		dragTo(pmo, to + 1);
		mDragMoved = true;
	}

	// WH7: the held gun to place `place` of its slot (0 = the slot's own card), saved; what shows it is rebuilt.
	private void dragTo(PlayerPawn pmo, int place)
	{
		int ci = mExpanded;
		if (ci < 0 || ci >= mCardSlots.Size() || ci >= mTypes.Size()) return;
		int slot = mCardSlots[ci];
		Array<Class<Weapon> > v;
		v.Push((class<Weapon>)(mTypes[ci]));
		for (int i = 0; i < mSubTypes.Size(); ++i) v.Push(mSubTypes[i]);
		int from = -1;
		for (int i = 0; i < v.Size(); ++i) if (v[i] == mDragType) from = i;
		if (from < 0) return;
		v.Delete(from);
		place = clamp(place, 0, v.Size());
		v.Insert(place, mDragType);
		saveSlotOrder(slot, v);
		if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: %s to place %d of slot %d", mDragType.GetClassName(), place + 1, slot);
		mFanQuiet = true;
		if (place == 0) rebuildPage(pmo);   // the slot's card changes face
		expandSlot(pmo, ci);
		mFanQuiet = false;
		feedback(Sound("wristrig/tick"), 0.25, 30);
	}

	// ONE FAN CARD, lifted out of expandSlot (11-02) so a card for a grenade KIND -- RSQ Grenade's, the owner's "fan of
	// kinds" -- is built exactly as a weapon's: vcls the weapon it equips; kind -1 a plain weapon card, else RSQ Grenade's
	// kind number (the card in that kind's colour and name; commitAs sets the kind).
	private void addSubCard(PlayerPawn pmo, int cardIndex, Class<Weapon> vcls, int kind)
	{
		let held = Weapon(pmo.FindInventory(vcls));
		if (held == null) return;

		mSubTypes.Push(vcls);
		mSubKind.Push(kind);

		// A SUBCARD IS A CARD. It was not being treated as one.
		//
		// Everything the ring cards gained -- the solved plate, the dry
		// colour, the slot stripe, the held marker, a fitted name -- the fan
		// kept missing, so opening one dropped you from an instrument back
		// to the flat panels this started as. And a fan is exactly where the
		// extra information matters most: its entries are the SAME GUN in
		// different states, so which one is dry and which one your other
		// hand is holding is the entire question being asked.
		// A CLONE CAN OUTRANK ITS SIBLING. Two _2-family instances of
		// the same class can hold different RS tiers -- that is the
		// entire point of owning more than one -- so this resolves
		// PER INSTANCE rather than reusing the parent card's colour.
		// Dry still overrides tier: which one is empty is the more
		// urgent fact when the question is which to grab.
		// shue COMPUTED UNCONDITIONALLY, not inside the ternary.
		//
		// The line this replaced was `srest = sdry ? COLOR_DRY :
		// int(cardColorFor(...))` -- a ternary short-circuits, so on a
		// dry weapon cardColorFor() never ran at all and there was no
		// raw hue left anywhere to give a light or a spark burst. Main
		// cards keep exactly this pair (mBaseColor the dry-aware resting
		// fill, mCardColor the raw hue underneath it) for the same
		// reason: a dry card's light still glows the weapon's true
		// colour even though its plate reads COLOR_DRY.
		bool sdry = (cv("wr_ammo", 1.0) > 0.0 && ammoLoaded(held) == 0);
		int shue  = kind >= 0 ? KindColour(kind) : int(cardColorFor(held, mCardSlots[cardIndex]));
		int srest = sdry ? COLOR_DRY : (mGL ? int(glRest(shue)) : shue);   // RSQ GL
		mSubColor.Push(shue);

		// THE DROP SHADOW, same reason a main card has one: a dark plate
		// against a dark wall has almost no edge, and a fan sits in front
		// of whatever the room happens to be exactly as much as the ring
		// does.
		int sshad = 0;
		if (cv("wr_shadow", 0.5) > 0.0)
		{
			sshad = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 2.5, 0, 0,
				wr_BB.BBF_FIXED, plateKind(), plateShape(),
				0x000000, wr_BB.BBFL_NOHIT, 0, "");
			wr_BB.SetBillboardGroup(sshad, mFanGroup);
		}
		mSubShadows.Push(sshad);

		// THE HIT QUAD IS NOT THE PICTURE -- the rule spawnPanels states and the
		// ring obeys, which the fan never got.
		//
		// A billboard draws 1.2x taller than it is authored, so a quad that is
		// both the plate and the target answers across only the middle 83% of
		// what you can see: 8% dead at the top of every fan card and 8% at the
		// bottom, with no horizontal margin at all where a ring card gets a
		// twelfth of its width each side.
		//
		// Worse than merely missing, because InputProcess early-returns on
		// mHovered == 0 WITHOUT consuming the press -- so aiming at a dead band
		// and pulling the trigger fires the gun in your hand instead of taking
		// the weapon. Audit finding #15 / #27.
		//
		// Created BEFORE the plate so it sits behind it in the billboard order,
		// same as the ring's.
		int shit = wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 2.5, 0, 0,
			wr_BB.BBF_FIXED, plateKind(), plateShape(),
			srest, 0, 0, "");
		wr_BB.SetBillboardAlpha(shit, 0.0);
		wr_BB.SetBillboardGroup(shit, mFanGroup);
		mSubHits.Push(shit);

		int sid = wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 2.5, 0, 0,
			wr_BB.BBF_FIXED, plateKind(), plateShape(),
			srest, wr_BB.BBFL_NOHIT, 0, "");
		wr_BB.SetBillboardGradient(sid, sdry ? GRAD_DRY : GRAD_IDLE);
		if (mGL) wr_BB.SetBillboardGrade(sid, true);   // RSQ GL
		wr_BB.SetBillboardGroup(sid, mFanGroup);
		mSubIds.Push(sid);
		mSubBase.Push(srest);

		// Position written every tic in layoutExpansion(); pre-sized here so
		// the array exists before the first layout pass touches it.
		mSubX.Push(0); mSubY.Push(0); mSubZ.Push(0);

		// The parent slot's colour, so a fan reads as belonging to the card
		// it came out of rather than as loose panels near it.
		int sacc = wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 0.3, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0,
			mCardColor[cardIndex], wr_BB.BBFL_NOHIT, 0, "");
		wr_BB.SetBillboardGroup(sacc, mFanGroup);
		mSubAccents.Push(sacc);

		// Which hand already holds this one -- and in a fan of _2 clones
		// that is the difference between "take it" and "swap hands".
		int swhere = kind >= 0 ? 0 : heldWhere(vcls);   // a kind card is not a weapon you hold
		int smid = 0;
		if (swhere != 0 && cv("wr_marker", 1.0) > 0.0)
		{
			smid = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 0.6, 0.6, 0, 0,
				wr_BB.BBF_FIXED, plateKind(), 15,
				(swhere == 2) ? COLOR_MARK_OTHER : COLOR_MARK_MINE,
				wr_BB.BBFL_NOHIT, 0, "");
			wr_BB.SetBillboardGroup(smid, mFanGroup);
		}
		mSubMarks.Push(smid);

		TextureID icon = iconFor(held);
		double sw = ICON_W_FRAC, sh = ICON_H_FRAC;
		// Braced deliberately: a bracketed multi-assign as an unbraced if body
		// starts a statement with '[', which the parser reads as the start of
		// an array rather than as a destructuring assignment.
		if (icon.IsValid())
		{
			[sw, sh] = fitIcon(icon, ICON_W_FRAC, ICON_H_FRAC);
		}

		mSubIconW.Push(sw);
		mSubIconH.Push(sh);

		int siid = 0;
		if (icon.IsValid())
		{
			siid = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 2.5, 0, 0,
				wr_BB.BBF_FIXED, wr_BB.BB_TEXTURE, 0,
				0xFFFFFF, wr_BB.BBFL_NOHIT, 0, TexMan.GetName(icon));
			wr_BB.SetBillboardGroup(siid, mFanGroup);
		}
		mSubIcons.Push(siid);

		// The variants in a slot are the same GUN in different states, so the
		// count under each is often the only thing telling them apart.
		int srounds = ammoLoaded(held);
		int said = 0;
		double saw = AMMO_W_FRAC;
		if (cv("wr_ammo", 1.0) > 0.0 && srounds >= 0)
		{
			// Same payload and same text rule as a ring card. A subcard is a
			// weapon like any other and there is no reason for its readout
			// to be a different thing.
			string stext = ammoText(held, srounds);
			saw = readoutAspect(stext);

			said = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 2.5, 0, 0,
				wr_BB.BBF_FIXED, readoutKind(), srounds,
				srounds > 0 ? COLOR_AMMO : COLOR_AMMO_DRY,
				wr_BB.BBFL_NOHIT, 0, stext);
			wr_BB.SetBillboardGroup(said, mFanGroup);
		}
		mSubAmmos.Push(said);
		mSubAmmoW.Push(saw);


		// The same proportion as a bar. A subcard is never canvas-painted
		// (item 2 of the parity pass, deferred -- wr_canvas is off by
		// default and this is the wr_canvas-off path either way), so
		// there is no canvasFace flag to guard against here the way the
		// main build's gauge does.
		//
		// shue, not srest -- a dry weapon's gauge still reads its true
		// colour, matching cardLight()'s own choice for the same reason:
		// the plate says "empty" already, the gauge saying it a second
		// time in the wrong colour would just be noise.
		int sgau = 0;
		double sfrac = ammoLoadedFrac(held);
		if (cv("wr_ammo", 1.0) > 0.0 && sfrac >= 0.0)
		{
			sgau = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 0.35, 0, 0,
				wr_BB.BBF_FIXED, wr_BB.BB_BAR, int(sfrac * 100.0 + 0.5),
				shue, wr_BB.BBFL_NOHIT, 0, "");
			wr_BB.SetBillboardGroup(sgau, mFanGroup);
		}
		mSubGauges.Push(sgau);

		// Measured, like a ring card's. Clones tend to have the LONGEST
		// names in a set -- "Plasma Rifle" becomes "Plasma Rifle Mk II" --
		// so the fan is where an unfitted label overflows first.
		string stag = wrapLabel(kind >= 0 ? KindName(kind) : shownTag(held), panelWNow() * LABEL_FIT_FRAC, panelHNow());
		int slid = wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 2.5, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_TEXT, 0,
			COLOR_LABEL, wr_BB.BBFL_NOHIT, 0, stag);
		wr_BB.SetBillboardGroup(slid, mFanGroup);
		mSubLabels.Push(slid);
		mSubLabelH.Push(fitLabel(stag, panelWNow() * LABEL_FIT_FRAC, panelHNow()));
	}

	// RSQ GRENADE'S KINDS, asked by name (its RSQGN_Service; nothing without RSQ Grenade): every kind you own but the one
	// in hand, and each kind's colour and name
	static void GrenadeKinds(PlayerPawn pmo, out Array<int> kinds)
	{
		kinds.Clear();
		let sv = RSQWR_Lookup.Find("RSQGN_Service").Next();
		if (!sv || !pmo || !pmo.player) return;
		int n = pmo.PlayerNumber();
		int mask = sv.GetInt("kinds.owned", "", n), cur = sv.GetInt("kind", "", n);
		for (int k = 0; k < 16; ++k) if ((mask & (1 << k)) && k != cur) kinds.Push(k);
	}
	static int KindColour(int k)
	{
		let sv = RSQWR_Lookup.Find("RSQGN_Service").Next();
		int c = sv ? sv.GetInt("kind.colour.of", "", k) : -1;
		return c >= 0 ? c : 0xC83C28;   // the frag: its own red
	}
	static String KindName(int k)
	{
		let sv = RSQWR_Lookup.Find("RSQGN_Service").Next();
		return sv ? sv.GetString("kind.name", "", k) : "Grenade";
	}
	// the kind on the hovered fan card (-1: a weapon card, or none)
	int HoveredKind() const
	{
		if (!mOpen || mHovered == 0) return -1;
		int sub = subIndexOf(mHovered);
		return (sub >= 0 && sub < mSubKind.Size()) ? mSubKind[sub] : -1;
	}

	// Fans a slot's other weapons out of its card.
	//
	// OVERLAYS rather than replaces: the eight slot cards stay where they are,
	// so the thing you opened is still visibly the thing you opened, and moving
	// away is the whole of backing out -- no gesture to learn, nothing to undo.
	//
	// A slot holding one weapon never expands. A submenu with a single entry is
	// a step that exists only to be dismissed.
	// the grenade's own card (RSQ Grenade, by name), a gun's card and not a slot's: the one card that may fan its kinds on a
	// ring built without fans (expandSlot below)
	private bool nadeCard(int cardIndex) const
	{
		if (cardIndex < 0 || cardIndex >= mTypes.Size() || mTypes[cardIndex] == null) return false;
		if (mTypes[cardIndex].GetClassName() != 'RSQGN_Grenade') return false;
		return roleOf(cardIndex) == ROLE_GUN;   // a gun's own card: never a slot's card, never BACK
	}
	private bool nadeFan(int id) const { return id != 0 && id != mSheetHit && nadeCard(cardIndexOf(id)); }

	private void expandSlot(PlayerPawn pmo, int cardIndex)
	{
		collapseSlot();
		if (cardIndex < 0 || cardIndex >= mCardSlots.Size()) return;
		if (roleOf(cardIndex) != ROLE_GUN) return;   // RSQ ITEMS: the ITEMS card stands among fanning ones and never fans

		// RSQ: the fist's own card (ensureFistCards) never fans, and no fan repeats it
		if (cardIndex < mTypes.Size() && isFistClass(mTypes[cardIndex])) return;
		Array<Class<Weapon> > variants;
		slotWeapons(pmo, mCardSlots[cardIndex], variants);
		dropFists(variants);

		// THE GRENADE'S KINDS ON A RING BUILT WITHOUT FANS (2026-11-16, owner: "try to fix it"; UNTESTED on the rig). Fans
		// are on only with Group When Crowded and more guns than its limit (wr_subcards_max), so on the default ring the grenade's
		// fan of kinds could never open. Here the ring has no fans: only the grenade's own single-gun card may open, and
		// only its kinds (never its slot's other guns, which are already cards or behind the slot card).
		if (!mFansEnabled)
		{
			if (!nadeCard(cardIndex)) return;
			let nadeOnly = (Class<Weapon>)(mTypes[cardIndex]);
			if (!nadeOnly) return;
			variants.Clear();
			variants.Push(nadeOnly);
		}

		// THE SAME ORDER THE CARD WAS BUILT FROM. slotWeapons() answers in raw
		// slot order; the card's face came from the PROMOTED order, and the
		// loop below skips entry 0 on the strength of it already being on the
		// card. Fanning the raw list therefore duplicated the promoted weapon
		// and dropped the raw first one out of the ring altogether.
		promoteLastPicked(mCardSlots[cardIndex], variants);

		// RSQ Grenade's kinds (owner 11-02): the grenade's card opens a fan of the other kinds you own, alone in its slot too
		Array<int> kinds;
		Class<Weapon> nadeCls = null;
		if (variants.Size() > 0 && variants[0].GetClassName() == 'RSQGN_Grenade') { nadeCls = variants[0]; GrenadeKinds(pmo, kinds); }
		if (variants.Size() < 2 && kinds.Size() == 0) return;

		mExpanded = cardIndex;

		// A one-shot flash at the card that just opened, distinct from
		// plain hover-tint -- DWELL_TO_EXPAND is fast enough that a
		// fan popping open otherwise reads as the ring having glitched,
		// not as something the player caused. Non-persistent with its own
		// lifetime, not tracked in any array -- it needs no further
		// script involvement after this call, the engine ages it out on
		// its own (p_tick.cpp: lifetime is SECONDS, checked against
		// spawntic/TICRATE, not tics). Sized a shade past the card itself
		// so it reads as a burst FROM the card rather than another plate
		// sitting on it. faceYaw matches layout()'s own formula
		// (viewYaw + 180) since this fires before that tic's layout() has
		// run and there is nothing else here to read it from.
		if (cvBool("wr_flash", true) && !mFanQuiet)
		{
			wr_BB.AddBillboard(cardPos(cardIndex), panelWNow() * 1.15, panelHNow() * 1.15,
				pmo.angle + 180, PANEL_TILT, wr_BB.BBF_FIXED,
				wr_BB.BB_RING, 0, COLOR_STACK,
				wr_BB.BBFL_NOHIT, 0.3);
		}

		// The face weapon is already on the slot card, so the fan is everything
		// after it.
		// The whole fan is ONE group, so it unfolds as a unit out of the card
		// that opened it rather than as four independent things that happen to
		// appear together.
		if (mFanGroup != 0) wr_BB.RemoveBillboardGroup(mFanGroup);
		mFanGroup = wr_BB.AddBillboardGroup((0, 0, 0));

		for (int i = 1; i < variants.Size(); ++i) addSubCard(pmo, cardIndex, variants[i], -1);
		// THE FAN OF KINDS (owner 11-02): the grenade's card fans out every other kind of RSQ Grenade you own
		for (int k = 0; k < kinds.Size(); ++k) addSubCard(pmo, cardIndex, nadeCls, kinds[k]);

		// THE CONSTELLATION'S LINES, one per star, hub to satellite.
		//
		// Built here rather than in the layout pass for the same reason every
		// other billboard in this file is: layout runs every tic and must only
		// ever move what already exists. Only under wr_constellation -- a plain
		// fan has nothing to connect, its cards being a list rather than a
		// shape -- so in ring/fan mode this array simply stays empty and the
		// layout block that would draw them never has an id to draw.
		//
		// NOT in mFanGroup. The group applies one eased transform to the whole
		// fan about the hub's origin, which is right for cards that arrive as a
		// unit; a line has to be measured and re-laid between two moving points
		// every tic instead, so it is positioned directly.
		if (cv("wr_constellation", 0.0) > 0.0)
		{
			for (int i = 0; i < mSubIds.Size(); ++i)
			{
				mSubLines.Push(wr_BB.AddBillboardPersistent(
					(0, 0, 0), 0.1, LINE_THICK, 0, 0,
					wr_BB.BBF_FIXED, wr_BB.BB_SEAM, 0,
					mCardColor[cardIndex], wr_BB.BBFL_NOHIT, 0, ""));
			}
		}

		// Unfold. Same declaration-not-a-state-machine deal as the ring.
		mFanTics = 0;
		int fanTics = int(cv("wr_growtics", 6.0));
		if (fanTics > 0 && mSubIds.Size() > 0 && !mFanQuiet)
		{
			wr_BB.AnimateBillboardGroup(mFanGroup, 0.0, 1.0, fanTics);
		}
	}

	// How far this star's connecting line has drawn, 0..1.
	//
	// Staggered per index off the same wr_growtics the cards themselves ease
	// over, so the web traces outward one link at a time rather than every
	// line snapping taut at once -- the difference between a diagram appearing
	// and a constellation being drawn in front of you.
	private double lineGrow(int i) const
	{
		double span = max(cv("wr_growtics", 6.0), 1.0);
		int stagger = int(cv("wr_star_stagger", 2.0));
		if (stagger <= 0) return clamp(double(mFanTics) / span, 0.0, 1.0);

		double lead = double(i * stagger);
		return clamp((double(mFanTics) - lead) / span, 0.0, 1.0);
	}

	private void collapseSlot()
	{
		webDecorClear(true);   // RSQ HOLSTER WEB: the fan cards' borders and outlines
		// The constellation's lines, freed the same as everything else the
		// expansion owns. Empty in fan mode, so this costs nothing there.
		for (int i = 0; i < mSubLines.Size(); ++i)
		{
			if (mSubLines[i]) wr_BB.RemoveBillboard(mSubLines[i]);
		}
		mSubLines.Clear();
		mFanTics = 0;

		for (int i = 0; i < mSubIds.Size(); ++i)
		{
			if (mSubIds[i]) wr_BB.RemoveBillboard(mSubIds[i]);
			if (i < mSubHits.Size() && mSubHits[i]) wr_BB.RemoveBillboard(mSubHits[i]);
		}
		for (int i = 0; i < mSubIcons.Size(); ++i)
		{
			if (mSubIcons[i]) wr_BB.RemoveBillboard(mSubIcons[i]);
		}
		for (int i = 0; i < mSubAmmos.Size(); ++i)
		{
			if (mSubAmmos[i]) wr_BB.RemoveBillboard(mSubAmmos[i]);
		}
		for (int i = 0; i < mSubLabels.Size(); ++i)
		{
			if (mSubLabels[i]) wr_BB.RemoveBillboard(mSubLabels[i]);
		}
		for (int i = 0; i < mSubAccents.Size(); ++i)
		{
			if (mSubAccents[i]) wr_BB.RemoveBillboard(mSubAccents[i]);
		}
		for (int i = 0; i < mSubMarks.Size(); ++i)
		{
			if (mSubMarks[i]) wr_BB.RemoveBillboard(mSubMarks[i]);
		}
		for (int i = 0; i < mSubShadows.Size(); ++i)
		{
			if (mSubShadows[i]) wr_BB.RemoveBillboard(mSubShadows[i]);
		}
		for (int i = 0; i < mSubGauges.Size(); ++i)
		{
			if (mSubGauges[i]) wr_BB.RemoveBillboard(mSubGauges[i]);
		}
		// The group goes with its members, or the next fan inherits a live
		// animation from the last one.
		if (mFanGroup != 0) wr_BB.RemoveBillboardGroup(mFanGroup);
		mFanGroup = 0;

		mSubIds.Clear();
		mSubHits.Clear();
		mSubIcons.Clear();
		mSubAmmos.Clear();
		mSubLabels.Clear();
		mSubIconW.Clear();
		mSubIconH.Clear();
		mSubAccents.Clear();
		mSubMarks.Clear();
		mSubBase.Clear();
		mSubColor.Clear();
		mSubX.Clear(); mSubY.Clear(); mSubZ.Clear();
		mSubShadows.Clear();
		mSubGauges.Clear();
		mSubAmmoW.Clear();
		mSubLabelH.Clear();
		mSubTypes.Clear();
		mSubKind.Clear();
		mExpanded = -1;
		mCollapseGrace = 0;
	}

	// True when this billboard belongs to the open fan or to the card that
	// opened it -- i.e. hovering it should NOT collapse the fan.
	// Which card the stick is pointing at, or 0 if it is near centre.
	//
	// The ring's bearings are laid out in the view plane -- x across, z up --
	// which is exactly the plane a thumbstick lives in, so the mapping is one
	// atan2 and a nearest-bearing search. No cursor to steer and nothing to
	// overshoot: a direction IS a slot.
	private int stickPick(PlayerPawn pmo)
	{
		int n = mIds.Size();
		if (n == 0) return 0;

		// GetRawStickMove(), not cmd.sidemove/forwardmove. Those fields are
		// zeroed at the source by the same SuppressVRInput(true) openRig()
		// calls to stop the stick also walking and turning the player --
		// which meant stick-select was reading a channel this ring had
		// itself just cut off, and returned 0 every tic for as long as the
		// ring was open. GetRawStickMove reads the locomotion stick BEFORE
		// that suppression point, so it still reports real deflection.
		//
		// -1..1, not cmd's old thousands-scale ticcmd units -- the engine
		// already applies its own 0.15 deadzone and a curve before this
		// value ever reaches script, so wr_stickdead only needs to add
		// margin on top of that, not define the deadzone from scratch.
		Vector2 stick = wr_VR.GetRawStickMove();
		// RSQ (2026-11-15, rig): x across, y up, as the ring's bearings are (0 right, 90 up). The stick's X is its
		// sideways push and Y its forward push (wr_VR.GetRawStickMove); the two were swapped here, so the stick chose
		// the card a quarter turn round from where it pointed (forward picked the card on the right).
		double sx = stick.X;
		double sy = stick.Y;

		double dead = cv("wr_stickdead", 0.2);
		if (sx * sx + sy * sy < dead * dead) return 0;

		// layout() adds the wrist roll to every bearing (wr_roll); match
		// against the same rotated bearing or the pick is off by the roll.
		double roll = handRollOf(pmo, mRigHand) * cv("wr_roll", 0.0);

		double want = atan2(sy, sx);

		int best = 0;
		double bestOff = 999;


		for (int i = 0; i < n; ++i)
		{
			double d = want - (bearingForIndex(i, n) + roll);
			while (d >  180) d -= 360;
			while (d < -180) d += 360;
			d = abs(d);

			if (d < bestOff) { bestOff = d; best = mIds[i]; }
		}
		return best;
	}

	// RSQ GROUP BY SLOT: the stick pushed into a slot's card (see WorldTick). True when it opened or left a slot.
	private bool tickStickPush(PlayerPawn pmo, int stickHit)
	{
		Vector2 st = wr_VR.GetRawStickMove();
		double len = st.Length();
		if (len > 0.2 && level.maptime % 10 == 0 && cvBool("wr_debug", false))
			Console.Printf("RSQ Wheel t%d: stick (%.2f, %.2f) on card %d%s", level.maptime, st.x, st.y, cardIndexOf(stickHit), mStickLatch ? ", waiting for it to come back in" : "");
		if (mStickLatch)
		{
			if (len < STICK_REARM * max(mStickFull, STICK_FULL_MIN)) mStickLatch = false;
			mStickRimTics = 0;
			return false;
		}
		// "All the way out" is learned: the engine scales the stick by walk or run and by the player class's speed before
		// script sees it (rig: about 0.38 forward, 0.45 sideways at full deflection), so the rim is a share of the
		// farthest push seen yet, never less than STICK_FULL_MIN
		mStickFull = max(mStickFull, max(len, STICK_FULL_MIN));
		if (stickHit == 0 || len < STICK_RIM * mStickFull || roleOfId(stickHit) == ROLE_GUN) { mStickRimTics = 0; mStickRimCard = 0; return false; }
		if (stickHit != mStickRimCard) { mStickRimCard = stickHit; mStickRimTics = 0; }
		if (++mStickRimTics < STICK_PUSH_TICS) return false;
		if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel t%d: stick pushed into card %d (%.2f, %.2f) for %d tics", level.maptime, cardIndexOf(stickHit), st.x, st.y, mStickRimTics);
		return navigate(pmo, cardIndexOf(stickHit));
	}

	// BulletTimeX, if it happens to be loaded.
	//
	// Deliberately fire-and-forget: sending its netevent by name means no class
	// reference, so this compiles and runs identically whether or not the mod is
	// present -- a hard type reference would make BulletTimeX a dependency of
	// the wheel, which is exactly what a hook should not do.
	//
	// bt_activate is a TOGGLE and there is nothing to read back, so this cannot
	// tell "start it" from "stop it" -- it can only flip whatever is currently
	// true. Open the rig during a bullet time you started yourself and the flip
	// CANCELS it: the world runs at full speed for the whole of your choice,
	// which is the exact opposite of the point, and closing flips it back on.
	//
	// ON by default anyway, because the case it is wrong for needs you to have
	// already been in bullet time when you opened the wheel, and the case it is
	// right for is every other time. Scoping it properly means asking
	// BulletTimeX what state it is in, and it publishes no way to ask.
	//
	// THE CVAR GATES THE ON DIRECTION ONLY.
	//
	// It used to guard both, as an unqualified early return at the top of this
	// function. Untick the option while the ring is up and the DISABLE was the
	// call that got refused: the world stayed in slow motion with the wheel
	// gone and nothing left on screen to explain it, and the only way back was
	// finding BulletTimeX's own key. A switch may refuse to turn something on.
	// It must never be able to block the turning off of what it already
	// started. mBtOn is the record of what this mod actually did, and the off
	// path answers to that and to nothing else.
	private void bulletTime(bool on)
	{
		if (on == mBtOn) return;
		// TIME WHILE OPEN (wr_time; owner 2026-11-27: one row, "the wheel can freeze or slow time"): 0 Normal, the ring
		// leaves time alone; 1 Slow, through RSQ SlowMo (below), and with SlowMo not loaded the ring stops the world
		// instead; 2 Frozen (the default), the ring stops the world itself (Level.SetFrozen) and asks SlowMo for nothing.
		// It took the place of Slow Time (wr_bullettime), Freeze Time (wr_freeze) and Freeze Without SlowMo
		// (wr_own_freeze): with Freeze Time on, as shipped, the other two were never read.
		int mode = int(cv("wr_time", TIME_FROZEN));
		if (on && mode == TIME_FROZEN)
		{
			Level.SetFrozen(true);
			players[consoleplayer].timefreezer = 1;
			mFroze = true;
			mBtOn = true;
			if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: Time While Open, Frozen: the world stops (t%d)", level.maptime);
			return;
		}
		if (!on && mFroze && !mSlowSent)
		{
			Level.SetFrozen(false);
			players[consoleplayer].timefreezer = 0;
			mFroze = false;
			mBtOn = false;
			if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: the ring closed: the world runs (t%d)", level.maptime);
			return;
		}
		// RSQ: Slow goes through RSQ SlowMo when it is loaded -- its own on/off events, which it holds until told
		// otherwise -- and without it, the ring's own freeze (below).
		//
		// SLOW MOTION THAT WAS ALREADY RUNNING when the ring opened (the player's own SlowMo key, the
		// cigarette, adrenaline) is the player's, not the ring's. wr_slowmo_cancel decides what
		// closing the ring does to it: off (the default) leaves it running; on ends it, as before.
		// Slow motion the ring started itself always ends with the ring.
		let it = RSQWR_Lookup.Find("RSQSM_Service");
		let sm = it.Next();
		if (sm)
		{
			if (on)
			{
				if (mode != TIME_SLOW) return;
				// SlowMo already running for something else (held, a pulse) is the player's; only EASING BACK is not, so
				// the ring slows time again then (owner 2026-10-31). An older SlowMo without "running" answers -1.
				int running = sm.GetInt("running");
				mSlowWasOn = running >= 0 ? running > 0 : sm.GetInt("active") > 0;
				if (!mSlowWasOn) EventHandler.SendNetworkEvent("rsm_on");
				mSlowSent = true;
			}
			else
			{
				if (mSlowSent && (!mSlowWasOn || cvBool("wr_slowmo_cancel", false))) EventHandler.SendNetworkEvent("rsm_off");
				mSlowSent = false;
			}
		}
		else if (on)
		{
			// SLOW WITH NO RSQ SLOWMO LOADED: THE RING STOPS THE WORLD ITSELF (Quest teardown apply/07 5.5; it was the
			// option Freeze Without SlowMo until 2026-11-27). Normal leaves time alone and sends nothing. Level.SetFrozen
			// stops everything but the player who holds timefreezer; WorldTick, the ring's +NOTIMEFREEZE quads and its
			// quake clicks all go on (p_tick.cpp:172, a_quake.cpp:115).
			if (mode != TIME_SLOW) return;
			Level.SetFrozen(true);
			players[consoleplayer].timefreezer = 1;
			mFroze = true;
		}
		// The off path answers to what this ring did, never to the switch: untick it with the ring up and the world
		// still starts again when it closes.
		if (!on && mFroze)
		{
			Level.SetFrozen(false);
			players[consoleplayer].timefreezer = 0;
			mFroze = false;
		}
		mBtOn = on;
	}
	bool mFroze;       // RSQ: this ring stopped the world itself (Time While Open: Frozen, or Slow with no RSQ SlowMo)
	const TIME_NORMAL = 0;
	const TIME_SLOW = 1;
	const TIME_FROZEN = 2;
	bool mSlowWasOn;   // RSQ: RSQ SlowMo was already running when the ring opened
	bool mSlowSent;    // RSQ: this opening went through RSQ SlowMo (so its close does too)

	private void tintCard(int id, bool lit)
	{
		if (id == 0) return;

		int card = cardIndexOf(id);
		if (card >= 0 && card < mPlates.Size())
		{
			// Unlit goes back to the card's OWN resting colour, not the shared
			// one -- otherwise hovering a dry weapon and moving off it quietly
			// repaints it as a full one, and the warning is gone for good.
			int rest = (card < mBaseColor.Size()) ? mBaseColor[card] : COLOR_IDLE;
			// plateShape(), never 0: UpdateBillboard writes its data argument
			// straight into the billboard, and for an SDF plate that word IS
			// the corner radius and border width. Passing 0 on the first hover
			// turned the card into a sharp, rimless rectangle for good.
			wr_BB.UpdateBillboard(mPlates[card], plateShape(), lit ? int(glLit(mCardColor[card])) : rest);   // RSQ GL
			if (mGL && card < mLabels.Size()) wr_BB.UpdateBillboard(mLabels[card], 0, lit ? 0xFFFFFF : COLOR_LABEL);

			// The gradient's far end moves with the near end, or a lit card gets
			// a gold top fading into the resting card's dark blue bottom.
			wr_BB.SetBillboardGradient(mPlates[card],
				lit ? GRAD_HOVER : (rest == COLOR_DRY ? GRAD_DRY : GRAD_IDLE));
			return;
		}

		int sub = subIndexOf(id);
		if (sub >= 0 && sub < mSubIds.Size())
		{
			// subIndexOf matches the alpha-0 hit quad (mSubHits); the plate
			// the player sees is mSubIds[sub]. Recolouring the hit quad was
			// invisible, so fan cards never lit on hover.
			int plate = mSubIds[sub];
			// Back to the subcard's OWN resting colour, not the shared one --
			// the same fix the ring cards needed, and it matters more here:
			// hovering a dry clone and moving off it would repaint it as a
			// loaded one, in the exact place you are trying to tell clones
			// apart.
			int srest = (sub < mSubBase.Size()) ? mSubBase[sub] : COLOR_SUB;
			wr_BB.UpdateBillboard(plate, plateShape(), lit ? int(glLit(sub < mSubColor.Size() ? color(mSubColor[sub]) : color(COLOR_HOVER))) : srest);   // RSQ GL
			wr_BB.SetBillboardGradient(plate,
				lit ? GRAD_HOVER : (srest == COLOR_DRY ? GRAD_DRY : GRAD_IDLE));
		}
	}

	private int cardIndexOf(int id) const
	{
		for (int i = 0; i < mIds.Size(); ++i)
		{
			if (mIds[i] == id) return i;
		}
		return -1;
	}

	private int subIndexOf(int id) const
	{
		// THE HIT QUAD IS WHAT THE POINTER FINDS, so that is what an id resolves
		// against now. The plate is BBFL_NOHIT and can never be hovered.
		for (int i = 0; i < mSubHits.Size(); ++i)
		{
			if (mSubHits[i] == id) return i;
		}
		return -1;
	}

	// Where a fan hangs: outward from the grid's centre, through the card that
	// opened it, and onward. That keeps it clear of the other seven slots, and
	// it means the fan always grows away from your hand rather than back across
	// the cards you were choosing between.
	// The fan's group origin is its PARENT CARD, so the unfold happens out of
	// the card you opened rather than out of the middle of the fan.
	private void layoutExpansion(double base, double spread, Vector3 cardPos, Vector3 viewRight,
	                             double faceYaw, double tilt, double panelW, double panelH,
	                             double cellW)
	{
		if (mExpanded < 0 || mSubIds.Size() == 0) return;

		if (mFanGroup != 0) wr_BB.SetBillboardGroupOrigin(mFanGroup, cardPos);

		// Three bearings fanned about the slot's own -- outward and to either
		// side. Outward IS the free space, so a fan can never cross a neighbour.
		Vector3 lift = (cos(faceYaw), sin(faceYaw), 0) * LABEL_LIFT;

		// Same fix as the main ring's layout() loop: none of these vary per
		// subcard within a single tic, so hoisting them out of the loop
		// below turns N re-reads (plus wr_glow's own double-read, once for
		// the plate and once for the label) into one.
		double hSubDim        = cv("wr_dim", 0.55);
		double hSubShadowOff  = cv("wr_shadow_offset", 0.35) * ringSc() * 0.55;
		double hSubShadow     = clamp(cv("wr_shadow", 0.5), 0.0, 1.0);
		double hSubGlow       = cv("wr_glow", 1.0);
		bool   cStellar       = cv("wr_constellation", 0.0) > 0.0;

		// Same idle-close warning fade layout() applies to the main ring
		// -- computed fresh here rather than passed in, since this is a
		// separate function with its own hoisting block already. Without
		// this, a fan's own sub-cards -- the ones a player is actually
		// looking at while it's open -- stayed at full brightness right
		// through the ring's idle-close warning window while the rest of
		// the ring visibly dimmed.
		// RSQ GRENADE'S FAN OF KINDS, SPREAD WIDER (owner 2026-11-23 06:54: "the grenades in the wheel don't fan out enough to be
		// read their names"): each kind's name is on its own card, so a card overlapped is a name lost. The spacing below
		// clears one cell WIDTH (cellW), but the three cards of a ring stack along an arc that runs up and down as much as
		// across, where a card's HEIGHT is what must clear. For a fan of kinds the clearance is the larger of the two, times
		// KIND_FAN_SPREAD; every other fan is spaced as before. Code only until the rig shows it.
		bool kindFan = false;
		for (int k = 0; k < mSubKind.Size(); ++k) if (mSubKind[k] >= 0) { kindFan = true; break; }
		double clearW = kindFan ? max(cellW, panelH * 1.1) * KIND_FAN_SPREAD : cellW;

		double subWarnFrac = 1.0;
		int subWarnTics = int(cv("wr_warn_tics", 25.0));
		if (subWarnTics > 0 && mLockTics < subWarnTics)
			subWarnFrac = clamp(double(mLockTics) / subWarnTics, 0.15, 1.0);

		for (int i = 0; i < mSubIds.Size(); ++i)
		{
			// Which ring out, and which of the three bearings on it.
			int ring = i / 3;
			int lane = i % 3;

			// Anything past the first three stacks further out along the same
			// bearing rather than wrapping back into the grid.
			//
			// FAN_FIRST_RING, not 1. The first ring used to sit one cell out,
			// and at that radius three cards cannot be far enough apart in
			// ANGLE without swinging so wide they reach a neighbouring slot --
			// see the separation below. Starting a little further out buys the
			// room to separate them properly, and costs a couple of units of
			// reach.
			double reach = clearW * (FAN_FIRST_RING + ring);

			// THE ANGLE COMES FROM THE CARD'S OWN SIZE, not from the slot count.
			//
			// This is what made a fan draw as a tight overlapping grid. Two
			// cards `sep` apart on a circle of radius `reach` are
			// 2*reach*sin(sep/2) apart, so the angle that actually clears a
			// card falls straight out of its width -- invert that and it is an
			// asin. The old code used fanSpread() alone, which answers a
			// completely different question: how much room is there before the
			// next SLOT. On a nine-slot ring that is 18 degrees, and 18 degrees
			// at one card of reach puts 4.2-unit-wide cards 1.6 units apart.
			// They could not not overlap.
			//
			// fanSpread is still the FLOOR: on a sparse ring there is room to
			// spare, and opening the fan wider than the minimum reads better
			// than pinching it to exactly one card of clearance. It just can no
			// longer push the cards into each other.
			double need = 2.0 * asin(clamp(clearW / (2.0 * reach), 0.0, 1.0));
			double sep  = max(spread, need);

			// lane 0 above the bearing, 1 on it, 2 below -- the same order the
			// single-expression version produced.
			double a = base + (1 - lane) * sep;

			// THE CONSTELLATION, an alternative expansion rather than a
			// replacement -- wr_constellation picks, and the fan above is
			// still the default and still untouched.
			//
			// A fan answers "what else is in this slot" as a tidy list. A
			// constellation answers the same question as a SHAPE: the card
			// you opened is the hub, its siblings are stars scattered around
			// it, and a line is drawn from hub to each one as it arrives. The
			// arrangement is what carries the meaning -- which is why the
			// scatter below is DETERMINISTIC (hashed off the sub-card's own
			// index, never frandom) rather than re-rolled every tic. A
			// constellation that reshuffles while you look at it is a lava
			// lamp; one that is the same shape every time you open that slot
			// is something you can come to recognise.
			if (cStellar)
			{
				// Stars ride the same outward bearing the fan uses -- the
				// slot's own direction is still free space, so this can no
				// more cross a neighbour than a fan can -- but spread over a
				// full even sweep rather than three fixed lanes, with each
				// star pushed in or out by its own hashed jitter.
				int sn = mSubIds.Size();
				double swing = max(sep * 1.15, 18.0);
				double frac  = (sn > 1) ? (double(i) / double(sn - 1) - 0.5) : 0.0;

				// Hash the index into two stable 0..1 values -- one for the
				// angular wobble, one for the reach. Cheap integer mixing
				// rather than a table, and identical every open.
				int h  = (i * 2654435761) & 0x7FFFFFFF;
				double jA = double((h >> 7)  & 255) / 255.0 - 0.5;
				double jR = double((h >> 17) & 255) / 255.0;

				a     = base + frac * swing * 2.0 + jA * swing * 0.35;
				reach = cellW * (FAN_FIRST_RING + 0.35 + jR * 1.15);
			}

			Vector3 pos = cardPos
			            + viewRight * (cos(a) * reach)
			            + (0, 0, sin(a) * reach);
			// RSQ HOLSTER WEB (11-07): a holster-assigned gun's card sits back (wr_web.zs)
			int wst = (mPage == PAGE_WEAPONS && i < mSubTypes.Size()) ? webState(mSubTypes[i]) : -1;
			Vector3 subEye = players[consoleplayer].mo ? players[consoleplayer].mo.Pos + (0, 0, players[consoleplayer].viewheight) : pos;
			if (wst == WST_HOLSTER) pos = webSitBack(pos, subEye, ringSc());

			if (i < mSubX.Size()) { mSubX[i] = pos.X; mSubY[i] = pos.Y; mSubZ[i] = pos.Z; }

			// THE LINE DRAWS ITSELF, HUB TO STAR.
			//
			// A seam laid along the hub-to-star vector: parked at the midpoint,
			// as wide as the gap is long, and ROLLED to that angle -- roll is
			// the quad's own in-plane spin, which is exactly the axis that
			// turns a horizontal slit into a line pointing anywhere in the
			// view plane. Height stays hairline whatever the length.
			//
			// It grows rather than appearing: the width is scaled by this
			// star's own arrival progress, so the line reaches out from the
			// hub and lands on the star at the moment the star itself does.
			// Staggered per index, so they trace outward one at a time instead
			// of all snapping taut together.
			if (cStellar && i < mSubLines.Size() && mSubLines[i] != 0)
			{
				Vector3 span = pos - cardPos;
				double  len  = span.Length();

				// The card's own half-width is subtracted from each end so the
				// line runs BETWEEN the two plates rather than under them --
				// a line that passes beneath the hub reads as one long streak
				// crossing the whole constellation rather than as a link.
				double inset = panelW * 0.5;
				double draw  = max(len - inset * 2.0, 0.0) * lineGrow(i);

				double along = viewRight dot span;
				double up    = span.Z;
				double ang   = atan2(up, along);

				wr_BB.MoveBillboard(mSubLines[i], cardPos + span * 0.5 + lift);
				wr_BB.ResizeBillboard(mSubLines[i], draw, LINE_THICK);
				wr_BB.OrientBillboard(mSubLines[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubLines[i], ang);
				wr_BB.SetBillboardAlpha(mSubLines[i], draw > 0.01 ? subWarnFrac : 0.0);
			}

			// A SUBCARD IS A CARD, PART THREE -- the same four live values a
			// main card computes for itself once per tic (spawnPanels'
			// layout loop: lit/pulse/cardAlpha/roll), computed once here
			// instead of never. Everything below threads these four through,
			// same shape as the main loop.
			bool slit = (i < mSubHits.Size() && mSubHits[i] == mHovered);

			double spulse = 1.0;
			if (slit)
			{
				// A REDUCED amplitude, not main's straight wr_pulse. Main's
				// default (~1.20x at peak) is tuned against cellW's own
				// static margin; a fan's spacing (`need`, above) already
				// solves for a card at its BASE size with the same margin a
				// slot enjoys on the ring, and inflating the hovered one by
				// a fifth on top of that is what closes the gap the spacing
				// math just opened. Half the amplitude keeps the breathe
				// readable without eating its own clearance.
				// RSQ (2026-11-02): steady, eased in over HOVER_EASE tics -- no breathing (owner: the size change on
				// hover was "very jarring").
				double amp = cv("wr_pulse", 0.06) * 0.5;
				spulse = 1.0 + amp * min(1.0, (mHoverTics + 1) / double(HOVER_EASE));
			}

			double subAlpha = 1.0;
			if (mHovered != 0 && !slit) subAlpha = clamp(hSubDim, 0.05, 1.0);
			subAlpha *= subWarnFrac;
			if (wst == WST_HOLSTER) { spulse *= WEB_SHRINK; subAlpha *= WEB_FADE; }   // RSQ HOLSTER WEB

			// The take-confirmation flip is applied in WorldTick, not here
			// -- same reason as the main ring's own version of this note.
			// mSubFlipCard (commit()'s own field, separate from mFlipCard
			// since a main card and a sub-card index space overlap) is
			// still what WorldTick reads to know which subcard's billboard
			// to roll.
			double subRoll = 0.0;

			// THE SHADOW. wr_shadow_offset scaled to about half main's --
			// confirmed necessary, not just cautious: `need` above solves
			// clearance for a card's WIDTH only, with no margin held back
			// for a shadow bleeding sideways at FAN_FIRST_RING, where up to
			// three cards already sit at the minimum separation that keeps
			// them off each other.
			if (i < mSubShadows.Size() && mSubShadows[i] != 0)
			{
				double sso = hSubShadowOff;

				wr_BB.MoveBillboard(mSubShadows[i],
					pos - lift * 0.6 + viewRight * sso - (0, 0, sso));
				wr_BB.ResizeBillboard(mSubShadows[i], panelW * spulse * 1.06,
				                                      panelH * spulse * 1.06);
				wr_BB.OrientBillboard(mSubShadows[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubShadows[i], subRoll);
				wr_BB.SetBillboardAlpha(mSubShadows[i], hSubShadow * subAlpha);
			}

			// The hit quad tracks the plate but is sized to what is DRAWN, plus the
			// same forgiving pad a ring card gets. Not scaled by spulse: the pulse
			// is the card breathing, and a target that breathes with it would drift
			// in and out from under a steady pointer.
			if (i < mSubHits.Size() && mSubHits[i] != 0)
			{
				wr_BB.MoveBillboard(mSubHits[i], pos);
				wr_BB.ResizeBillboard(mSubHits[i], panelW * HIT_PAD,
				                                   panelH * CARD_STRETCH * HIT_PAD);
				wr_BB.OrientBillboard(mSubHits[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubHits[i], subRoll);
			}

			wr_BB.MoveBillboard(mSubIds[i], pos);
			wr_BB.ResizeBillboard(mSubIds[i], panelW * spulse, panelH * spulse);
			wr_BB.OrientBillboard(mSubIds[i], faceYaw, tilt, wr_BB.BBF_FIXED);
			wr_BB.RollBillboard(mSubIds[i], subRoll);

			// THE PLATE GLOWS. Same call, same defaults as a main card's --
			// on BB_PANEL (wr_sdf off) the engine ignores it, so this needs
			// no branch for that case either.
			double sg = hSubGlow;
			wr_BB.SetBillboardGlow(mSubIds[i], slit ? clamp(GLOW_R * sg, 0.0, 1.0) : 0.0,
			                                   slit ? GLOW_S * sg : 0.0);

			if (i < mSubIcons.Size() && mSubIcons[i] != 0)
			{
				wr_BB.MoveBillboard(mSubIcons[i], pos + lift + (0, 0, panelH * 0.20 * spulse));
				wr_BB.ResizeBillboard(mSubIcons[i], panelW * mSubIconW[i] * spulse,
				                                    panelH * mSubIconH[i] * spulse);
				wr_BB.OrientBillboard(mSubIcons[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubIcons[i], subRoll);
			}
			// The parent slot's stripe along the top edge.
			if (i < mSubAccents.Size() && mSubAccents[i] != 0)
			{
				wr_BB.MoveBillboard(mSubAccents[i],
					pos + lift + (0, 0, panelH * (0.5 - ACCENT_H_FRAC * 0.5) * spulse));
				wr_BB.ResizeBillboard(mSubAccents[i], panelW * spulse, panelH * ACCENT_H_FRAC * spulse);
				wr_BB.OrientBillboard(mSubAccents[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubAccents[i], subRoll);
			}

			if (i < mSubLabels.Size() && mSubLabels[i] != 0)
			{
				wr_BB.MoveBillboard(mSubLabels[i], pos + lift - (0, 0, panelH * 0.07 * spulse));
				wr_BB.ResizeBillboard(mSubLabels[i], panelW * spulse,
				                                     panelH * mSubLabelH[i] * spulse);
				wr_BB.OrientBillboard(mSubLabels[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubLabels[i], subRoll);

				// The same neon the ring gets. A fan is a place you are choosing
				// between near-identical things, so "which one is under the
				// pointer" is worth more here than anywhere else.
				//
				// Default unified to 1.0, matching main's own label AND plate
				// glow (both cv("wr_glow", 1.0)) -- this line previously read
				// 1.6, a mismatch that only mattered if the cvar were ever
				// missing from a config, which it never validly is.
				double slg = hSubGlow;
				wr_BB.SetBillboardGlow(mSubLabels[i], slit ? clamp(GLOW_R * slg, 0.0, 1.0) : 0.0,
				                                      slit ? GLOW_S * slg : 0.0);
			}

			if (i < mSubAmmos.Size() && mSubAmmos[i] != 0)
			{
				wr_BB.MoveBillboard(mSubAmmos[i], pos + lift - (0, 0, panelH * 0.41 * spulse));
				wr_BB.ResizeBillboard(mSubAmmos[i], panelW * mSubAmmoW[i] * spulse,
				                                    panelH * AMMO_H_FRAC * spulse);
				wr_BB.OrientBillboard(mSubAmmos[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubAmmos[i], subRoll);
			}

			// The proportion, as a bar -- read before the number is.
			if (i < mSubGauges.Size() && mSubGauges[i] != 0)
			{
				wr_BB.MoveBillboard(mSubGauges[i], pos + lift - (0, 0, panelH * 0.26 * spulse));
				wr_BB.ResizeBillboard(mSubGauges[i], panelW * 0.76 * spulse,
				                                     panelH * GAUGE_H_FRAC * spulse);
				wr_BB.OrientBillboard(mSubGauges[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubGauges[i], subRoll);
			}

			// The held mark, same corner as a ring card's.
			if (i < mSubMarks.Size() && mSubMarks[i] != 0)
			{
				wr_BB.MoveBillboard(mSubMarks[i],
					pos + lift * 1.5
					    + viewRight * (panelW * 0.40 * spulse)
					    + (0, 0, panelH * 0.34 * spulse));
				wr_BB.ResizeBillboard(mSubMarks[i], panelW * 0.10 * spulse, panelH * 0.13 * spulse);
				wr_BB.OrientBillboard(mSubMarks[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSubMarks[i], subRoll);
			}

			// FOCUS, LAST -- fading every element by the SAME subAlpha this
			// card just computed, mirroring the order main's own loop fades
			// in (after every element's move/resize, so nothing here can be
			// touched by a call that has not run yet).
			fade(mSubIds[i], subAlpha);
			if (i < mSubShadows.Size()) fade(mSubShadows[i], subAlpha);
			if (i < mSubIcons.Size())   fade(mSubIcons[i], subAlpha);
			if (i < mSubAccents.Size()) fade(mSubAccents[i], subAlpha);
			if (i < mSubLabels.Size())  fade(mSubLabels[i], subAlpha);
			if (i < mSubAmmos.Size())   fade(mSubAmmos[i], subAlpha);
			if (i < mSubGauges.Size())  fade(mSubGauges[i], subAlpha);
			if (i < mSubMarks.Size())   fade(mSubMarks[i], subAlpha);
			webDecorCard(true, i, mSubIds[i], pos, faceYaw, tilt, subRoll, panelW * spulse, panelH * spulse, subAlpha, wst);   // RSQ HOLSTER WEB
		}
	}

	private bool belongsToExpansion(int id) const
	{
		if (mExpanded < 0) return false;
		if (mExpanded < mIds.Size() && mIds[mExpanded] == id) return true;

		for (int i = 0; i < mSubHits.Size(); ++i)
		{
			if (mSubHits[i] == id) return true;
		}
		return false;
	}

	// Slot number to grid cell, CLOCKWISE around the ring:
	//
	//   1 2 3
	//   8 . 4
	//   7 6 5
	//
	// Row-major numbering would put slot 4 on the left and slot 5 on the right,
	// which reads as two half-rows rather than one ring. Going round means every
	// slot has a compass bearing, and that bearing is what its variant fan grows
	// along -- so a fan can never cross another slot.
	// A RING OF N, not a 3x3 of eight.
	//
	// Eight slots on a 3x3 was the shape that fit, not the shape that is right:
	// it caps at eight, and its corners sit 1.41x further out than its edges, so
	// the "ring" is really a squashed box. Spacing them evenly round a circle
	// costs nothing, holds any number, and puts every card the same reach away.
	//
	// At eight it lands on the same compass bearings as before -- 135 for the
	// first, 45 degrees apart, clockwise -- so nothing about the feel changes at
	// the count you have been testing.
	// RSQ WH6: the ring card of the gun this hand holds (its own card, or its slot's when the slot is collapsed)
	private int heldCardIndex(PlayerPawn pmo) const
	{
		let held = (mRigHand == 1) ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon;
		if (!held) return -1;
		for (int i = 0; i < mTypes.Size(); ++i) if (mTypes[i] == held.GetClass()) return i;
		let slots = pmo.player.weapons;
		if (!slots) return -1;
		bool found; int slot, idx;
		[found, slot, idx] = slots.LocateWeapon(held.GetClass());
		if (!found) return -1;
		for (int i = 0; i < mCardSlots.Size(); ++i) if (mCardSlots[i] == slot) return i;
		return -1;
	}

	private static double bearingForIndex(int i, int count)
	{
		if (count < 1) count = 1;
		return 135.0 - i * (360.0 / count);
	}


	// How far a fan spreads either side of its slot's bearing. Capped at 45, but
	// squeezed as the ring gets crowded so a fan cannot reach into the next
	// slot's territory.
	// The fan's MINIMUM spread, not its actual one. layoutExpansion widens
	// past this whenever the cards would otherwise touch -- which on a busy
	// ring is always, since this narrows exactly when the fan needs more
	// room, not less. Kept because a sparse ring has space to spare and a
	// fan opened wider than the bare minimum reads better than one pinched
	// to a single card of clearance.
	private static double fanSpread(int count)
	{
		if (count < 1) count = 1;
		double half = (360.0 / count) * 0.5;
		return min(45.0, half * 0.9);
	}

	// The centre cell: what this hand is already holding.
	//
	// BBFL_NOHIT throughout -- it is a readout, not a choice. Reaching into the
	// middle is how you say "never mind", and it should not be possible to
	// re-select what you already have by accident.
	// AltHUDIcon first, pickup Icon second.
	//
	// That is what BaseStatusBar.GetInventoryIcon(DI_ALTICONFIRST) does, but the
	// native is ui-scoped and everything here runs in the playsim -- so it reads
	// the two fields off Inventory itself, which are plain TextureIDs and carry
	// no scope restriction at all.
	// Pull the graphic a named state actually draws. GetSpriteTextureID() reads
	// the actor's LIVE sprite, and a weapon sitting in your backpack is not
	// animating -- so for most of them that call returns nothing and the card
	// comes out blank. The state's own sprite/frame pair is fixed at compile
	// time and does not care what the actor is doing.
	// THE FRAME A PICKUP SHOWS (owner 11-11 19:24: "use BD pistol pickup model in wheel for pistol"): the first state of
	// its Spawn sequence that lasts (tics != 0) and draws something (not TNT1). BD22's BrutalPistol starts "PIST A 0" --
	// a zero-tic frame of vanilla Doom's pistol that is never seen -- then "P3ST K -1", its own pickup; the card drew the
	// vanilla pistol. Every other gun whose Spawn starts on its real frame is unchanged.
	clearscope static State shownState(State st)
	{
		State first = st;
		for (int i = 0; i < 16 && st; i++)
		{
			if (st.Tics != 0 && st.ValidateSpriteFrame())
			{
				TextureID t; bool m; Vector2 sc;
				[t, m, sc] = st.GetSpriteTexture(0);
				if (t.IsValid() && !(TexMan.GetName(t).Left(4) ~== "TNT1")) return st;
			}
			st = st.NextState;
		}
		return first;
	}

	private static TextureID spriteOf(Actor a, StateLabel which)
	{
		TextureID none;
		none.SetInvalid();
		if (a == null) return none;

		State st = a.FindState(which);
		if (which == 'Spawn') st = shownState(st);
		if (st == null || !st.ValidateSpriteFrame()) return none;

		TextureID tex;
		bool mirror;
		Vector2 scale;
		[tex, mirror, scale] = st.GetSpriteTexture(0);
		return tex;
	}

	// RSQ (owner 11-05, "Off-hand axe wheel needs to use axe art"): AN OFF-HAND COPY SHOWS ITS GUN'S ART. BD22
	// VR-Reloaded's off-hand copies (RSQ_Off_BrutalAxe : BrutalAxe and the RSQ_Off_* guns) share their gun's pickup
	// sprite but not its pickup model (MODELDEF is per class), so the card's prop drew the wrong picture. An off-hand
	// weapon derived from a gun with the same pickup sprite, or a weapon whose Spawn state draws nothing at all, takes
	// the art (pickup model, sprite, icon) of that parent gun. By the class tree only: no mod is named, and any other
	// weapon is untouched.
	clearscope static bool spawnShows(Class<Actor> c)
	{
		if (c == null) return false;
		State st = shownState(GetDefaultByType(c).FindState('Spawn'));
		if (st == null || !st.ValidateSpriteFrame()) return false;
		TextureID t; bool m; Vector2 sc;
		[t, m, sc] = st.GetSpriteTexture(0);
		return t.IsValid() && !(TexMan.GetName(t).Left(4) ~== "TNT1");
	}
	clearscope static TextureID spawnTex(Class<Actor> c)
	{
		TextureID t; t.SetInvalid();
		State st = c ? shownState(GetDefaultByType(c).FindState('Spawn')) : null;
		if (st == null || !st.ValidateSpriteFrame()) return t;
		bool m; Vector2 sc;
		[t, m, sc] = st.GetSpriteTexture(0);
		return t;
	}
	clearscope static Class<Actor> artClass(Class<Actor> c)
	{
		if (c == null || !(c is 'Weapon')) return c;
		// AN OFF-HAND COPY OF A GUN (+WEAPON.OFFHANDWEAPON, derived from that gun, same pickup sprite): the gun's own
		// art. Its pickup MODEL is defined for the gun's class only (MODELDEF is per class; the copy's block holds just
		// the held model), so a prop spawned as the copy drew the wrong picture on its card.
		let wd = Weapon(GetDefaultByType(c));
		let pc = (Class<Actor>)(c.GetParentClass());
		if (wd && wd.bOffhandWeapon && pc && pc is 'Weapon' && pc != 'Weapon')
		{
			let pd = Weapon(GetDefaultByType(pc));
			TextureID a = spawnTex(c), b = spawnTex(pc);
			if (pd && !pd.bOffhandWeapon && (!spawnShows(c) || (a.IsValid() && a == b))) return pc;
		}
		if (spawnShows(c)) return c;
		for (Class<Actor> k = (Class<Actor>)(c.GetParentClass()); k != null && k is 'Weapon' && k != 'Weapon'; k = (Class<Actor>)(k.GetParentClass()))
			if (spawnShows(k)) return k;
		return c;
	}

	private TextureID iconFor(Inventory it)
	{
		TextureID none;
		none.SetInvalid();
		if (it == null) return none;

		// RSQ (owner 2026-11-03): the fist, the lightsaber and the whip wear the Wheel's own icons (ownIcon, cached).
		TextureID own = ownIconOf(it.GetClass());
		if (own.IsValid()) return own;

		// RSQ ITEMS: an item's inventory bar icon leads, and a gadget's (its pickup is a mesh, no sprite worth showing)
		if (!(it is 'Weapon') || isGadget(it.GetClass()))
		{
			TextureID pic = itemIcon(it);
			if (pic.IsValid() || !(it is 'Weapon')) return pic;
		}

		// RSQ: an off-hand copy with no picture of its own: its gun's pickup sprite and icon (artClass)
		Class<Actor> art = artClass(it.GetClass());
		if (art != it.GetClass())
		{
			let d = Inventory(GetDefaultByType(art));
			State ast = d ? shownState(d.FindState('Spawn')) : null;
			if (ast && ast.ValidateSpriteFrame())
			{
				TextureID at; bool am; Vector2 asc;
				[at, am, asc] = ast.GetSpriteTexture(0);
				if (at.IsValid()) return at;
			}
			if (d && d.AltHUDIcon.IsValid()) return d.AltHUDIcon;
			if (d && d.Icon.IsValid()) return d.Icon;
		}

		// The pickup sprite -- the thing you'd see lying on the floor. This is
		// what a weapon is recognisable AS, so it leads.
		TextureID pickup = spriteOf(it, 'Spawn');
		if (pickup.IsValid()) return pickup;

		// Mods that bothered to author a real icon get it honoured next.
		if (it.AltHUDIcon.IsValid()) return it.AltHUDIcon;
		if (it.Icon.IsValid())       return it.Icon;

		// Fist and friends never spawn in the world and have no pickup sprite at
		// all. Their held graphic is the only picture of them that exists.
		TextureID ready = spriteOf(it, 'Ready');
		if (ready.IsValid()) return ready;

		// RSQ: GetSpriteTextureID is REMA's; the current frame's sprite is the same answer.
		if (it.CurState)
		{
			TextureID cur;
			bool flip;
			Vector2 sc;
			[cur, flip, sc] = it.CurState.GetSpriteTexture(0);
			return cur;
		}
		return none;
	}

	// RSQ (owner 2026-11-03, 11-05): THE WHEEL'S OWN ICONS for the cards whose own art says little on a card --
	//   the fist         WRIFIST   LegenDoom 3.0's brass knuckles (its LDFists' icon, SFISZ0)
	//   the lightsaber   WRISABER  "Jedi Lightsaber (Star Wars)" by danger_doughnut52, dinopixel.com
	//   the whip         WRIWHIP   drawn for the Wheel (sources/icons/gen_whip_icon.py)
	//   the shield saw   WRISSAW   drawn for the Wheel (sources/icons/gen_shieldsaw_icon.py; owner 2026-11-05)
	//   the road flare   WRIFLARE  drawn (sources/icons/gen_item_icons.py; owner 2026-11-05 "Build them now"): RSQ FnF's RSQFF_Held
	//   the flashlight   WRITORCH  drawn (gen_item_icons.py): RSQ FnF's RSQFF_Torch
	//   the Force hand   WRIFORCE  drawn (gen_item_icons.py): RSQ Saber's UBQS_ForceHand
	//   the gloves       RSQ Melee's own RMICA0 (RSQ_Glove) / RMICB0 (RSQ_GloveOff), by name (owner 11-10: "Melee's new
	//                    icons"); WRIGLOVE, drawn (gen_item_icons.py), only when those are not found
	// Sources and credits: sources/icons/SOURCES.md, CREDITS.txt. The series' classes are looked up by name
	// at run time, so none of their mods has to be loaded.
	clearscope static Class<Actor> clsNamed(Name n) { Class<Actor> c = n; return c; }
	clearscope static bool descends(Class<Object> c, Class<Object> base)
	{
		if (base == null) return false;
		for (Class<Object> k = c; k != null; k = k.GetParentClass()) if (k == base) return true;
		return false;
	}

	// Doom's fist, whatever replaces it (Brutal Doom's Melee_Attacks), and the off hand's fist in a VR set
	// (BD22 VR-Reloaded's RSQ_Hands).
	clearscope static bool isFistClass(Class<Actor> c)
	{
		if (c == null) return false;
		return isFistWith(c, Actor.GetReplacement('Fist'), clsNamed('RSQ_Hands'));
	}

	// isFistClass with Doom's Fist's replacement and RSQ_Hands already looked up (ownIconOf resolves them once)
	clearscope static bool isFistWith(Class<Actor> c, Class<Actor> rep, Class<Actor> off)
	{
		if (c == null) return false;
		if (c is 'Fist') return true;
		if (descends(c, rep)) return true;
		Name n = c.GetClassName();
		if (n == 'Melee_Attacks') return true;
		// RSQ Melee's gloves (RSQ_Glove, RSQ_GloveOff : RSQ_Glove) are the melee hands too: they join the ONE fist card
		// (owner 11-11: "the Fist is the melee hand... we only need one because either hand can select from the wheel")
		if (n == 'RSQ_Glove' || n == 'RSQ_GloveOff') return true;
		return descends(c, off);
	}

	// THE WHEEL'S OWN ICONS' CLASSES, by name (no mod required), in ownLump's order. Until 11-05 ownIcon looked all
	// nine up on every call; ownIconOf looks them up once per ring opening (owner 11-05: "Fix the Wheel's icon lookup cost").
	enum EOwnBase { OWN_GLOVE, OWN_SABER, OWN_WHIP, OWN_SSAW, OWN_FLARE, OWN_TORCH, OWN_FORCE, OWN_FISTREP, OWN_HANDS, OWN_N }
	clearscope static void ownBases(out Array<Class<Actor> > b)
	{
		b.Clear();
		b.Push(clsNamed('RSQ_Glove'));
		b.Push(clsNamed('UBQS_SaberBase'));
		b.Push(clsNamed('RSQWP_WhipWeapon'));
		b.Push(clsNamed('SSQ_ShieldSaw'));
		b.Push(clsNamed('RSQFF_Held'));
		b.Push(clsNamed('RSQFF_Torch'));
		b.Push(clsNamed('UBQS_ForceHand'));
		b.Push(Actor.GetReplacement('Fist'));
		b.Push(clsNamed('RSQ_Hands'));
	}

	clearscope static String ownLump(Class<Actor> c, Array<Class<Actor> > b)
	{
		if (c == null || b.Size() < OWN_N) return "";
		if (descends(c, b[OWN_GLOVE]))                          return "WRIGLOVE";   // before the fist: a glove is its own card
		if (isFistWith(c, b[OWN_FISTREP], b[OWN_HANDS]))        return "WRIFIST";
		if (descends(c, b[OWN_SABER]))                          return "WRISABER";
		if (descends(c, b[OWN_WHIP]))                           return "WRIWHIP";
		if (descends(c, b[OWN_SSAW]))                           return "WRISSAW";
		if (descends(c, b[OWN_FLARE]))                          return "WRIFLARE";
		if (descends(c, b[OWN_TORCH]))                          return "WRITORCH";
		if (descends(c, b[OWN_FORCE]))                          return "WRIFORCE";
		return "";
	}

	// ownIcon, cached (owner 11-05: "Fix the Wheel's icon lookup cost"): the nine classes by name once per ring opening
	// (resetOwnIcons, before gatherWeapons), then one answer per weapon class -- its texture looked up once, the first
	// time a card, a fan's card or a canvas face asks; every later ask (spawnPanels asks twice a card, spawnCardModels
	// once, repaintFaces every tic with wr_canvas on) is a pointer search of this list. Same answers as the old ownIcon.
	transient Array<Class<Actor> > mOwnBase;
	transient Array<Class<Actor> > mOwnCls;
	transient Array<TextureID> mOwnTex;

	private void resetOwnIcons()
	{
		mOwnBase.Clear();
		mOwnCls.Clear();
		mOwnTex.Clear();
	}

	private TextureID ownIconOf(Class<Actor> c)
	{
		TextureID none;
		none.SetInvalid();
		if (c == null) return none;
		int k = mOwnCls.Find(c);
		if (k < mOwnCls.Size()) return mOwnTex[k];
		if (mOwnBase.Size() < OWN_N) ownBases(mOwnBase);
		String lump = ownLump(c, mOwnBase);
		TextureID t = none;
		// THE GLOVES' OWN ICONS (owner 11-10: "Melee's new icons"): RSQ Melee's RMICA0 (the main glove) and RMICB0 (the off
		// glove), by name; the Wheel's own WRIGLOVE only when Melee is not loaded or the graphic is not there
		if (lump == "WRIGLOVE")
		{
			String ml = descends(c, clsNamed('RSQ_GloveOff')) ? "RMICB0" : "RMICA0";
			t = TexMan.CheckForTexture(ml, TexMan.Type_Any);
		}
		if (lump.Length() > 0 && !t.IsValid()) t = TexMan.CheckForTexture(lump, TexMan.Type_Any);
		mOwnCls.Push(c);
		mOwnTex.Push(t);
		return t;
	}

	// THE FIST THIS HAND TAKES: the off hand's own fist first (RSQ_Hands, off hand only), then whatever replaces
	// Doom's Fist (Brutal Doom: Melee_Attacks), then Doom's Fist. One the player owns and the hand may hold wins;
	// owning none, the first the hand may hold by its defaults (the pick gives it: commitAs).
	private Class<Weapon> fistFor(PlayerPawn pmo, int hand)
	{
		Array<Class<Weapon> > cand;
		// RSQ Melee's own glove for this hand first, when the player has them (Start With Melee Hands / a pickup):
		// the main hand's RSQ_Glove, the off hand's RSQ_GloveOff. Only owned gloves count (the owned pass below);
		// without them the hand gets its fist as before.
		let gm = (Class<Weapon>)(clsNamed(hand == 1 ? 'RSQ_GloveOff' : 'RSQ_Glove'));
		if (gm && pmo.FindInventory(gm)) cand.Push(gm);
		if (hand == 1) { let o = (Class<Weapon>)(clsNamed('RSQ_Hands')); if (o) cand.Push(o); }
		let rep = (Class<Weapon>)(Actor.GetReplacement('Fist'));
		if (rep) cand.Push(rep);
		let vf = (Class<Weapon>)(clsNamed('Fist'));
		if (vf && cand.Find(vf) == cand.Size()) cand.Push(vf);
		for (int i = 0; i < cand.Size(); ++i)
		{
			let w = Weapon(pmo.FindInventory(cand[i]));
			if (w && !(w.bNoHandSwitch && w.bOffhandWeapon != (hand == 1))) return cand[i];
		}
		for (int i = 0; i < cand.Size(); ++i)
		{
			if (pmo.FindInventory(cand[i])) continue;   // owned, and refused this hand above
			let d = GetDefaultByType(cand[i]);
			if (!(d.bNoHandSwitch && d.bOffhandWeapon != (hand == 1))) return cand[i];
		}
		return null;
	}

	// THE FIST IS ALWAYS ON THE RING (owner 2026-11-03), first, as slot 1's card: also when a fan would have hidden
	// it behind another slot-1 weapon, when a mod keeps it out of the weapon slots, and when the player has none.
	// Each hand that picks from this ring gets its fist (both with wr_either_hand), unless a card already has it.
	private void ensureFistCards(PlayerPawn pmo)
	{
		// ONE FIST CARD (owner 2026-11-06: "i do not need two selectable fists... just one button giving the correct
		// fist to the selecting hand"). The card wears the main hand's fist (the off hand's if only it has one, or the
		// ring's hand with Either Hand Picks off); taking it gives the picking hand its own fist (resolvePick).
		int h0 = eitherHand() ? 0 : ((mRigHand == 1) ? 1 : 0);
		Class<Weapon> f = fistFor(pmo, h0);
		if (f == null && eitherHand()) f = fistFor(pmo, 1);
		if (f == null) return;
		for (int i = 0; i < mTypes.Size(); ++i) if (isFistClass(mTypes[i])) return;
		let held = Weapon(pmo.FindInventory(f));
		mTypes.Insert(0, f);
		if (mCardRole.Size() > 0) mCardRole.Insert(0, ROLE_GUN);   // RSQ GROUP BY SLOT: parallel to mTypes
		mCardSlots.Insert(0, 1);
		mCardColor.Insert(0, cardColorFor(held, 1));
		mSlotCount.Insert(0, 1);
		mSlotAllDry.Insert(0, false);
	}

	// A fanned slot keeps its fists out of the fan: they have their own card (ensureFistCards).
	private static void dropFists(in out Array<Class<Weapon> > variants)
	{
		for (int i = variants.Size() - 1; i >= 0; --i)
			if (isFistClass(variants[i])) variants.Delete(i);
	}


	// THE SECONDARY PILE, when there is a separate one.
	//
	// Every reading in this mod went through Ammo1, so a weapon whose alt fire
	// draws from its own reserve showed nothing about it -- you could take a
	// grenade launcher with a full primary and no grenades and the ring would
	// have said it was fine.
	//
	// Only when the two are DIFFERENT ACTORS. A weapon that spends the same pool
	// faster on alt fire has Ammo2 pointing at the same Ammo instance as Ammo1,
	// and printing that number twice would be a readout that says nothing and
	// costs a row.
	// A MAGAZINE IS NOT AN ALT FIRE, and the same field carries both.
	//
	// Weapon.Ammo2 means "the second ammo type", and two completely different
	// systems use it. A weapon with a real alt fire keeps a separate pile for
	// it. A weapon with a magazine keeps its LOADED ROUNDS there and refills
	// them from Ammo1, which is then the reserve -- that is exactly what
	// RS_Main does: `needed = Capacity - CountInv(AmmoType2)`, filled from
	// `reserve = AmmoType1`.
	//
	// Reading Ammo2 as alt fire on a magazine weapon gets the numbers right and
	// the meaning backwards, and worse, it means the FIRST number -- the one
	// with all the emphasis -- is your backpack rather than what is in the gun.
	//
	// Told apart by asking whether an alt fire exists at all. No AltFire state
	// means Ammo2 cannot be feeding one, whatever else it is for.
	//
	// Not `private` -- wr_gunhud.zs's own hasMagazine() used to carry a
	// byte-identical inline copy of this exact check, which is how it
	// missed the alt-fire exclusion fix landing here without a matching
	// edit there. Same pk3, same load unit, so calling wr_Rig.hasAltFire
	// from another class in this mod is a same-mod call, not a real
	// external dependency.
	clearscope static bool hasAltFire(Weapon w)
	{
		return w != null && w.FindState('AltFire') != null;
	}

	// RSQ (2026-12-05): THE WEAPON SETS' GUNS (WoS Reloaded RSQWS_, GNRC Reloaded RSQGW_, and their RSQ_Off_ copies) are
	// magazine guns WITH an alt fire. Each keeps its loaded rounds in Ammo2, a magazine class of its own (WoS
	// og_actors.gen.zs RSQWS_9mm / _Magazine / _LoadedShell..., GNRC ammo.zs RSQGW_PistolMag / _RifleMag...), refilled from
	// Ammo1, and its alt fire (a kick, the charge shot, the lock-on, the M203, a mode switch) never has a pile of its own:
	// the alt-fire test above read every one of them as a second-ammo gun, the reserve as "loaded". By class name, so the
	// ring loads without a set.
	clearscope static bool setGun(Weapon w)
	{
		if (w == null) return false;
		String n = w.GetClassName();
		if (n.Left(8) ~== "RSQ_Off_") n = n.Mid(8);
		String pre = n.Left(6);
		if (n.Left(10) ~== "RSQBW_Off_") n = n.Mid(10);
		return pre ~== "RSQWS_" || pre ~== "RSQGW_" || n.Left(6) ~== "RSQBW_"	// + RSQ Brutal Wolf VR (its magazine is Ammo2, RSQBW_MagCount)
			|| n.Left(5) ~== "RSVP_";	// + Vanilla+ (weaponsets/VanillaPlus: its magazine is Ammo2, RSVP_<gun>Mag)
	}

	// Ammo2 as a magazine: a second pile, no alt fire to spend it, and a
	// capacity meaningfully smaller than the reserve it is drawn from.
	private static bool hasMagazine(Weapon w)
	{
		if (w == null || w.Ammo2 == null || w.Ammo2 == w.Ammo1) return false;
		if (hasAltFire(w) && !setGun(w)) return false;
		return true;
	}

	private static bool hasSecondAmmo(Weapon w)
	{
		return w != null && w.Ammo2 != null && w.Ammo2 != w.Ammo1 && hasAltFire(w) && !setGun(w);
	}

	// What the bezel reads. "24" normally, "24|3" when alt fire has its own
	// reserve.
	//
	// A separator rather than a second billboard: the readout is already a
	// bordered plate the width of half a card, and hanging another one under it
	// would cost a row the card has not got. The bar is one glyph in the
	// 16-segment alphabet, so it costs nothing to draw.
	//
	// BB_WG13 is the exception and cannot show this -- it takes a NUMBER in
	// `data`, not text, so it can only ever report the primary. Documented
	// rather than worked around; picking the lozenge is picking that trade.
	private static string ammoText(Weapon w, int rounds)
	{
		// Loaded first, reserve second -- the order the gun cares about. A
		// magazine weapon reads "8|112": eight in it, a hundred and twelve
		// behind it.
		int res = ammoReserve(w);
		if (res >= 0) return String.Format("%d|%d", rounds, res);

		int alt = ammoLeft2(w);
		if (alt < 0) return String.Format("%d", rounds);
		return String.Format("%d|%d", rounds, alt);
	}

	private static int ammoLeft2(Weapon w)
	{
		if (!hasSecondAmmo(w)) return -1;
		return w.Ammo2.Amount;
	}

	private static double ammoFrac2(Weapon w)
	{
		if (!hasSecondAmmo(w)) return -1.0;

		int cap = w.Ammo2.MaxAmount;
		if (cap <= 0) return -1.0;
		return clamp(double(w.Ammo2.Amount) / cap, 0.0, 1.0);
	}

	// How many rounds this weapon can fire right now, or -1 for one that does not
	// use ammo at all.
	//
	// Ammo1 is the field, and it is only populated once the weapon has been
	// picked up -- which every weapon on a card has been, since the card only
	// exists because FindInventory returned it.
	// WHAT IS IN THE GUN, not what is in the backpack.
	//
	// On a magazine weapon the loaded rounds live in Ammo2 and Ammo1 is the
	// reserve, so reading Ammo1 as the headline number reported the pile you
	// are NOT currently able to fire. Every card, every ammo bar and every dry
	// warning was answering the wrong question for those weapons -- including
	// the dry test, which called a gun with an empty reserve and a full
	// magazine "dry".
	private static int ammoLoaded(Weapon w)
	{
		if (hasMagazine(w)) return w.Ammo2.Amount;
		return ammoLeftRaw(w);
	}

	private static int ammoLoadedCap(Weapon w)
	{
		if (hasMagazine(w)) return w.Ammo2.MaxAmount;
		return ammoCapRaw(w);
	}

	private static double ammoLoadedFrac(Weapon w)
	{
		int cap = ammoLoadedCap(w);
		if (cap <= 0) return -1.0;
		return clamp(double(ammoLoaded(w)) / cap, 0.0, 1.0);
	}

	// The reserve behind a magazine, or -1 when there is not one.
	private static int ammoReserve(Weapon w)
	{
		if (!hasMagazine(w) || w.Ammo1 == null) return -1;
		return w.Ammo1.Amount;
	}

	private static int ammoLeftRaw(Weapon w)
	{
		if (w == null || w.Ammo1 == null) return -1;
		return w.Ammo1.Amount;
	}

	// The size to draw an icon at so it keeps its shape inside a box, returned as
	// FRACTIONS of the card so it survives wr_scale changing under it.
	//
	// Every icon used to be stretched to the same rectangle, so a rocket launcher
	// and a pistol came out identically proportioned -- which defeats the point
	// of showing a picture at all, on a ring whose whole premise is being
	// readable at a glance.
	//
	// The 1.2 is the billboard vertical stretch: the view matrix stretches world
	// Z and the billboard path never unstretches it, so an authored square
	// renders as a tall rectangle. Undo it here or "keeps its shape" is a lie.
	private static double, double fitIcon(TextureID tex, double boxWFrac, double boxHFrac)
	{
		Vector2 sz = TexMan.GetScaledSize(tex);
		if (sz.X <= 0.0 || sz.Y <= 0.0) return boxWFrac, boxHFrac;

		// Card aspect in the same units the fractions are in.
		double aspect = sz.X / sz.Y;

		// The live card ratio (wr_panel_w / wr_panel_h), not PANEL_W/PANEL_H:
		// those constants are no longer what the card is drawn at, and every
		// icon was squashed by the difference -- more so with tuned panels.
		double cardAspect = panelWNow() / panelHNow();
		if (cardAspect <= 0.0) cardAspect = PANEL_W / PANEL_H;

		double w = boxWFrac;
		double h = (w * cardAspect) / (aspect * CARD_STRETCH);

		if (h > boxHFrac)
		{
			h = boxHFrac;
			w = h * aspect * CARD_STRETCH / cardAspect;
		}
		return w, h;
	}

	// One colour per slot, matching the engine's own vr_laser_color_slotN idea.
	//
	// A slot's bearing is already fixed so the ring can be learned by feel; a
	// fixed colour is the same promise made to the eye. It also means the beam
	// and the card it lands on can agree, which is the difference between a
	// pointer that indicates and one that merely reaches.
	private static color slotColor(int slot)
	{
		switch (slot)
		{
			case 1: return 0x8A8F98;   // fist, chainsaw -- no ammo, so no hue
			case 2: return 0xE8C547;
			case 3: return 0xE07A3E;
			case 4: return 0x4FA3D1;
			case 5: return 0xD1503F;
			case 6: return 0x7B5FD1;
			case 7: return 0x3FBF6F;
			case 8: return 0xD14F9B;
			case 9: return 0x46C6C0;
		}
		return 0x8A8F98;              // slot 0 and anything a mod invented
	}

	// -----------------------------------------------------------------
	// THE REAL COLOUR FOR A CARD, tier first. Owner's ask: "can all the
	// cards for all the sets be colored, even if they're colored by
	// their rarity tier? otherwise if they don't have one can't the
	// slots themselves get fun colors?" -- both halves of that, in order.
	//
	// 1. TIER, if the weapon has one AND wr_tier_color wants it. Asked of
	//    RS_Main's own tier table through RS_TierColorService rather than
	//    by naming RS_Weapon or RS_TierPalette directly -- the same bridge
	//    wr_RigService opened going the other way, and for the identical
	//    reason: a direct class reference needs that class to exist AT
	//    COMPILE TIME, and this mod is meant to stand alone without
	//    RS_Main installed. Service.Find returns null and this falls
	//    through cleanly if RS_Main is not loaded, or is an older build
	//    without the Service.
	//
	//    Off by default reason for wr_tier_color existing at all: RS_Main's
	//    ladder runs Cursed/Trash/BASIC/Common/Uncommon/Advanced/Designer/
	//    Prototype, and Basic -- third of eight, not an edge case, the tier
	//    most drops and every fresh grant actually land on -- is white BY
	//    DESIGN (RS_TierPalette.zs). A ring built mostly from starting gear
	//    is a ring built mostly from white cards, correctly, which is not
	//    the same as being wrong. wr_tier_color 0 skips the tier lookup
	//    entirely so testing (or anyone who would rather have variety than
	//    rarity-at-a-glance) gets the palette below instead.
	//
	// 2. THE CLASSIC SLOT PALETTE, for the nine weapons that actually
	//    have one -- unchanged, this is why Rig Test was already
	//    colourful.
	//
	// 3. A FUN COLOUR, HASHED FROM THE CLASS NAME, for everything left --
	//    a modded weapon with no RS tier and no classic slot, which
	//    previously fell through to the same flat grey as every other
	//    such weapon. Hashed rather than random so the SAME weapon is
	//    always the SAME colour, tic to tic and session to session, the
	//    same promise slotColor already makes for the nine stock guns.
	// -----------------------------------------------------------------
	private static color cardColorFor(Weapon held, int slot)
	{
		if (held && cv("wr_tier_color", 1.0) > 0.0)
		{
			bool found; color tier;
			[found, tier] = rsTierLookup(held);
			if (found) return tier;

			[found, tier] = wr_CompatLegenDoom.TierOf(held);
			if (found) return tier;

			[found, tier] = wr_CompatDRLA.ColorOf(held);
			if (found) return tier;

			[found, tier] = wr_CompatDoomablo.TierOf(held);
			if (found) return tier;
		}

		// RSQ GL: Colour by Gun -- the colour RSQ Gun Cards gives this gun (wr_q_gunlook.zs)
		if (wr_GunLook.On()) return wr_GunLook.GunColour(held, slot);

		if (slot >= 1 && slot <= 9) return slotColor(slot);

		return hueOf(classNameHash(held), 16);
	}

	// THE RAW RS_MAIN LOOKUP, pulled out of cardColorFor so the sheet's own
	// tierColorOf() (below slotOf(), near line 943) can ask for it
	// unconditionally. That function used to just forward to cardColorFor,
	// which meant the TIER stat row lost its colour the instant wr_tier_color
	// went off -- the same bug this session already found and fixed for the
	// sheet's title, one call site over.
	private static bool, color rsTierLookup(Weapon held)
	{
		color none;
		if (!held) return false, none;

		// ServiceIterator.Find, NOT Service.Find -- Service's own Find
		// takes class<Service>, an actual TYPE, so a string literal there
		// still makes the compiler resolve RS_TierColorService at compile
		// time and fail to build without RS_Main loaded. ServiceIterator.
		// Find(String) is the real runtime lookup.
		let svc = RSQWR_Lookup.Find("RS_TierColorService").Next();
		if (!svc) return false, none;

		int packed = svc.GetInt("TierColorOf", "", 0, 0, held);
		if (packed < 0) return false, none;

		return true, color(255, (packed >> 16) & 0xFF, (packed >> 8) & 0xFF, packed & 0xFF);
	}

	// A simple mixing hash over the class name's bytes -- this owes
	// nothing to cryptographic quality, only to spreading different
	// names across hueOf's sixteen steps instead of clumping them.
	private static int classNameHash(Weapon w)
	{
		if (!w) return 0;
		// GetClassName() returns a Name, not a String -- concatenation is
		// the conversion ZScript actually offers between the two.
		string nm = "" .. w.GetClassName();
		int h = 0;
		int len = int(nm.Length());   // Length() is unsigned; the raw
		                               // comparison against a signed loop
		                               // counter is what the warning flagged.
		for (int i = 0; i < len; ++i)
			h = (h * 131 + nm.ByteAt(i)) & 0x7FFFFFFF;
		return h;
	}

	// Ammo as a fraction of capacity, or -1 for a weapon that uses none.
	private static double ammoFrac(Weapon w)
	{
		if (w == null || w.Ammo1 == null) return -1.0;
		int cap = w.Ammo1.MaxAmount;
		if (cap <= 0) return -1.0;
		return clamp(double(w.Ammo1.Amount) / cap, 0.0, 1.0);
	}

	// The label height, as a fraction of the card, that keeps the name INSIDE
	// the card.
	//
	// Names are not a fixed length -- "Fist" and "Super Shotgun" were being
	// drawn at the same size in the same box, so one floated in space and the
	// other ran off both edges. MeasureBillboardText knows the real advance of
	// the face it will actually draw in, which is the only way to get this
	// right: counting characters is correct for a monospace atlas and silently
	// wrong for every other, and the roster is reshuffled per game.
	//
	// Returns 0 from the engine when no SDF atlas is loaded. That means
	// "estimate it yourself", not "the string is empty", so it is left alone.
	// BREAK A NAME OVER TWO LINES RATHER THAN SHRINKING IT.
	//
	// A long name used to be scaled down until it fitted one line, so "Rocket
	// Launcher" ended up drawn at half the size of "Fist" on the same ring --
	// the cards that need reading most became the hardest to read.
	//
	// BB_TEXT stacks a string containing '\n' as centred lines by itself, so
	// this only has to choose WHERE. The split goes at the space nearest the
	// middle, which keeps two lines of roughly equal length instead of a long
	// one over a stub.
	//
	// One break only. Three lines in a card this size is smaller than the
	// shrink it was avoiding.
	private static string wrapLabel(string text, double boxW, double panelH)
	{
		double h = panelH * LABEL_HEIGHT_FRAC;
		if (h <= 0.0) return text;

		double w = wr_BB.MeasureBillboardText(text, h, 0);

		// 0 means no SDF atlas is loaded and the measure is unavailable -- that
		// is "estimate it yourself", not "the string is empty", so leave it be.
		if (w <= 0.0 || w <= boxW) return text;

		int best = -1;
		// Length() is unsigned; cast once rather than compare a signed loop
		// counter against it every iteration -- same fix as classNameHash.
		int len = int(text.Length());
		int mid = len / 2;
		for (int i = 0; i < len; ++i)
		{
			if (text.ByteAt(i) != 0x20) continue;          // ' '
			if (best < 0 || abs(i - mid) < abs(best - mid)) best = i;
		}

		// Nothing to break on. A single long word gets the old shrink, which is
		// the correct answer for it.
		if (best <= 0) return text;

		return text.Left(best) .. "\n" .. text.Mid(best + 1);
	}

	private static double fitLabel(string text, double boxW, double panelH)
	{
		double h = panelH * LABEL_HEIGHT_FRAC;
		if (h <= 0.0) return LABEL_HEIGHT_FRAC;

		// MeasureBillboardText reports the WIDEST line of a wrapped string, so
		// this works unchanged on one line or two -- which is the whole reason
		// wrapLabel can hand its result straight here.
		double w = wr_BB.MeasureBillboardText(text, h, 0);
		if (w <= 0.0) return LABEL_HEIGHT_FRAC;

		if (w > boxW) h *= boxW / w;

		// A WRAPPED NAME STILL RETURNS THE PER-LINE HEIGHT.
		//
		// BB_TEXT's height is the height of ONE line -- it stacks the rest
		// itself. Returning the whole block's height made every line that tall,
		// so a two-line name drew at double size and ran off both edges of its
		// card, which is exactly what it did.
		//
		// The block measurement is still needed, but to SHRINK with: if two
		// lines at this size are taller than the name's share of the card, the
		// per-line height comes down until they fit.
		if (text.IndexOf("\n") >= 0)
		{
			Vector2 blk = wr_BB.MeasureBillboardTextBlock(text, h, 0);
			double room = panelH * LABEL_BLOCK_FRAC;

			if (blk.Y > room && blk.Y > 0.0) h *= room / blk.Y;
		}

		return h / panelH;
	}

	// Which plate payload the cards are built from, and the shape numbers that
	// only the solved one reads.
	// The live card size, for the places that need it OUTSIDE layout() -- the
	// label fitter runs at spawn, before layout has computed anything.
	private static double panelWNow() { return cv("wr_panel_w", 4.2) * ringSc(); }
	private static double panelHNow() { return cv("wr_panel_h", 3.0) * ringSc(); }

	private static int plateKind()
	{
		return (cv("wr_sdf", 1.0) > 0.0) ? wr_BB.BB_SDFPANEL
		                                 : wr_BB.BB_PANEL;
	}

	// Corner radius in byte 0, border width in byte 1, each 0-15 across the
	// half-extent. BB_PANEL ignores it, which is why this can be handed to
	// both without a branch at every call site.
	private static int plateShape()
	{
		int rad = int(clamp(cv("wr_plate_radius", 4.0), 0.0, 15.0));
		int bor = int(clamp(cv("wr_plate_border", 2.0), 0.0, 15.0));
		return rad | (bor << 8);
	}

	// PAINT A CARD'S FACE INTO A CANVAS TEXTURE.
	//
	// The other way to build a card is the way this mod already does it: one
	// billboard per element, each positioned, oriented, rolled and scaled in
	// MAP UNITS every tic, with the layout expressed as fractions of the panel
	// tuned by eye. That works and it stays sharp, because the text payloads are
	// distance fields.
	//
	// This is the other option. Compose the face as an image, in ordinary 2D
	// pixel coordinates where "the bar sits eight pixels under the icon" is
	// eight pixels, and hand the card one texture. Anything drawable becomes a
	// card: a dial instead of a bar, a silhouette with marks over it, pips
	// instead of a number.
	//
	// The trade is real and it is why BOTH exist. A canvas is a RASTER -- held
	// close in VR it shows its pixels, where BB_SEGMENT never will. So the name
	// and the count stay as field billboards on top, and the canvas carries the
	// artwork underneath them.
	//
	// REPAINTED EVERY TIC, and that is not a choice.
	//
	// A canvas is a COMMAND QUEUE, not a picture. hw_entrypoint's update loop
	// does exactly this:
	//
	//     Draw2D(&canvas->Drawer, ...);
	//     canvas->Drawer.Clear();
	//
	// -- it plays the queue into the texture and then empties it. Meanwhile
	// binding the texture to draw a card re-flags it as needing an update. So a
	// canvas that stays on screen is re-rendered every frame from a queue that
	// is empty after the first one, and since these are translucent canvases the
	// engine clears them to transparent when there is nothing to draw.
	//
	// Painting once therefore gave exactly one good frame and then bare plates
	// for the rest of the ring's life, with the odd card catching whatever was
	// left in the framebuffer.
	//
	// Cheap enough: a few dozen queued 2D ops per card at 35Hz, for at most
	// twelve cards, and nothing here touches the playsim.
	// THE CANVAS SAMPLES UPSIDE DOWN.
	//
	// A canvas texture is rendered into an FBO and then read back as an ordinary
	// texture, and the V axis flips somewhere between those two -- so a face
	// painted the obvious way arrives on the card mirrored top to bottom. It is
	// invisible until there is content: an empty canvas looks identical either
	// way up, which is why this survived the first two passes and only showed
	// itself as an upside-down revolver.
	//
	// Everything below authors in NATURAL coordinates -- y=0 is the top of the
	// card as you look at it -- and these three convert. Doing it here rather
	// than pre-flipping every number means the layout still reads as the layout.
	private static int fy(int y) { return FACE_H - y; }

	// Clear takes a top and a bottom, and flipping swaps which is which.
	private void clearFlipped(Canvas c, int l, int t, int r, int b, color col)
	{
		c.Clear(l, fy(b), r, fy(t), col);
	}

	// Dim takes a top-left and a size, so only the origin moves.
	private void dimFlipped(Canvas c, color col, double amt, int x, int y, int w, int h)
	{
		c.Dim(col, amt, x, fy(y + h), w, h);
	}

	// AMMO AS A BAR, not pips any more.
	//
	// Pips had a real fault, not a cosmetic one: PIP_LITERAL_MAX drew one
	// pip per round below twelve and ten pips as tenths above it, so a
	// magazine draining PAST that line changed how many pips were on
	// screen and which ones were lit -- a 30-round mag went from ten
	// tenths-pips straight to twelve literal ones at the exact moment it
	// crossed 12 rounds. Nothing reloaded; the display just reflowed
	// mid-drain, and from across a ring that reads as a refill. Reported
	// exactly that way: "the pips count down, then resize/refill, then
	// count down again". A bar has one state, always -- it shrinks
	// monotonically as you fire and grows only on an actual reload.
	private void barRow(Canvas c, int top, double frac, color tint)
	{
		if (frac < 0.0) return;

		int left  = BAR_INSET;
		int right = FACE_W - BAR_INSET;
		int bot   = top + BAR_H;

		// The trough, always drawn -- an empty bar still says "there is a
		// gauge here", the same reason a token card's trough draws at
		// zero fill instead of vanishing.
		clearFlipped(c, left, top, right, bot, dim(tint, 0.18));

		int fillR = left + int((right - left) * clamp(frac, 0.0, 1.0));
		if (fillR > left)
			clearFlipped(c, left, top, fillR, bot, tint);
	}

	// faceColor used to be a raw slot number, resolved to a colour inside
	// this function -- moved to cardColorFor(), called ONCE per card at
	// build time (gatherWeapons), because this function itself repaints
	// every tic in canvas mode and a per-tic cross-mod Service round trip
	// for every card was not a cost worth paying four times over below.
	private TextureID paintFace(int pool, Weapon held, color faceColor, bool dry, bool dbg = false)
	{
		TextureID none;
		none.SetInvalid();

		string name = String.Format("WRFACE%02d", pool);

		let canvas = TexMan.GetCanvas(name);
		if (canvas == null) return none;   // not declared, or not a canvas

		// Without this the untouched corners come out opaque black instead of
		// letting the plate behind show through.
		// RSQ: SetCanvasTextureTranslucent is REMA's; canvases do not draw in VR on QZD 17.3 anyway.

		int bg = dry ? COLOR_DRY : COLOR_IDLE;

		// The gradient, as bands. A canvas has no gradient primitive, and five
		// steps across a hundred pixels is under the eye's threshold at the size
		// a card is ever seen.
		for (int b = 0; b < FACE_BANDS; ++b)
		{
			int y0 = FACE_H * b / FACE_BANDS;
			int y1 = FACE_H * (b + 1) / FACE_BANDS;

			double k = 1.0 - 0.55 * (double(b) / (FACE_BANDS - 1));
			clearFlipped(canvas, 0, y0, FACE_W, y1, dim(bg, k));
		}

		// The card's colour along the top edge, same promise the accent
		// bar makes on the composed card.
		clearFlipped(canvas, 0, 0, FACE_W, FACE_ACCENT, faceColor);

		// THE GUN RUNS OFF THE EDGES.
		//
		// This is the one thing the billboard path cannot do at all. A billboard
		// has no clip -- a quad draws its whole texture -- so the composed card
		// can only ever SHRINK a sprite until it fits inside a box, which is why
		// every icon there sits politely in the middle looking like a catalogue
		// photo. A canvas crops. Draw the shotgun at 130% and its stock and
		// muzzle leave the card, and it reads as a weapon rather than a picture
		// of one.
		TextureID icon = iconFor(held);

		if (dbg)
		{
			Console.Printf("\c[Cyan]RSVR HUD face[%d]:\c- %s icon.valid=%d idx=%d",
				pool, held ? (held.GetClassName() .. "") : "null",
				int(icon.IsValid()), 0);
		}

		if (icon.IsValid())
		{
			Vector2 sz = TexMan.GetScaledSize(icon);
			double aspect = (sz.X > 0 && sz.Y > 0) ? (sz.X / sz.Y) : 1.6;

			double bleed = clamp(cv("wr_canvas_bleed", 1.30), 0.6, 2.5);
			double iw = FACE_W * bleed;
			double ih = iw / aspect;

			// Bleeding sideways is the good version; bleeding through the top
			// and bottom takes the whole silhouette away, so height is capped
			// and the width follows it back down.
			// Capped to the artwork band, not the whole canvas: the lower third is
			// the readouts and a sprite that reaches it is a sprite behind a label.
			// The sprite may use the whole artwork band. It was capped to the gap
			// between the ammo bars and the readout line, which is a smaller number and
			// left every gun drawn as a thin strip.
			double hcap = ICON_BOX_H * 1.35;
			if (ih > hcap) { ih = hcap; iw = ih * aspect; }

			// DTA_CENTEROFFSET IS THE WHOLE REASON THE SPRITES WERE MISSING.
			//
			// A Doom sprite carries baked-in offsets, and a pickup's put its
			// origin at the item's FEET -- so the draw position is not the
			// top-left of the image, it is a point somewhere below and left of
			// it. Drawing at y=11 with an offset like that puts the entire
			// sprite off the top of a hundred-pixel canvas, silently, with the
			// call succeeding.
			//
			// Overriding to the texture's middle makes the position mean what it
			// looks like it means, and lets the same coordinate work for sprites
			// whose offsets disagree with each other -- which, across a weapon
			// set, they always do.
			double cx = FACE_W * 0.5;
			double cy = ICON_TOP + ICON_BOX_H * 0.5;

			if (dbg) Console.Printf(
				"\c[Cyan]RSVR HUD draw[%d]:\c- sz=(%.1f,%.1f) aspect=%.2f iw=%.1f ih=%.1f "
				"pos=(%.1f,%.1f) canvas=%dx%d",
				pool, sz.X, sz.Y, aspect, iw, ih, cx, fy(int(cy)), FACE_W, FACE_H);

			// A dark twin, offset, underneath. Weapon sprites are lit every
			// which way across a weapon set; a shadow gives all of them the same
			// weight and lifts them off the plate.
			//
			// DTA_AlphaChannel with DTA_FillColor is the pair that gives a
			// silhouette; DTA_FillColor alone stencils the colour but keeps the
			// source's own shading, which is not a shadow.
			// DTA_FLIPY AS WELL AS A FLIPPED POSITION.
			//
			// Two separate corrections and both are needed. Moving the sprite to
			// fy(cy) puts it in the right PLACE on a canvas that samples upside
			// down; flipping the image is what stops the revolver arriving
			// barrel-up once it gets there. Fix only one and it is still wrong,
			// just wrong differently.
			//
			// The shadow is offset DOWNWARD on screen, which is upward here.
			if (cv("wr_canvas_shadow", 1.0) > 0.0)
			{
				canvas.DrawTexture(icon, false, cx + 3, fy(int(cy)) - 3,
					DTA_CenterOffset, true, DTA_FlipY, true,
					DTA_DestWidth, int(iw), DTA_DestHeight, int(ih),
					DTA_FillColor, 0x000000, DTA_AlphaChannel, true,
					DTA_Alpha, 0.5);
			}

			canvas.DrawTexture(icon, false, cx, fy(int(cy)),
				DTA_CenterOffset, true, DTA_FlipY, true,
				DTA_DestWidth, int(iw), DTA_DestHeight, int(ih));
		}

		// A band behind the lower third, where the name and the count are about
		// to be drawn as billboards. Without it a bled sprite runs straight
		// under the text and the text becomes unreadable on exactly the weapons
		// whose artwork works best.
		dimFlipped(canvas, 0x000000, 0.62, 0, READOUT_TOP, FACE_W, FACE_H - READOUT_TOP);

		// AMMO AS A BAR. See the note on barRow() for why pips came out --
		// this reads "how much is left", monotonically, whatever the count.
		if (cv("wr_ammo", 1.0) > 0.0)
		{
			barRow(canvas, BAR_TOP, ammoLoadedFrac(held), faceColor);

			// The second row is the RESERVE on a magazine weapon and the alt
			// fire pile on one with a real alt fire -- never both, since a
			// weapon cannot use Ammo2 for two things at once. Cooler tint
			// either way so it is never mistaken for more of the first row.
			if (hasMagazine(held) && held.Ammo1 != null && held.Ammo1.MaxAmount > 0)
			{
				double rfrac = clamp(double(held.Ammo1.Amount) / held.Ammo1.MaxAmount, 0.0, 1.0);
				barRow(canvas, BAR_TOP + BAR_H + 3, rfrac, COLOR_ALT_BAR);
			}
			else
			{
				barRow(canvas, BAR_TOP + BAR_H + 3, ammoFrac2(held), COLOR_ALT_BAR);
			}
		}

		// SCANLINES, over everything.
		//
		// One dimmed row every three. It is the cheapest possible trick and it
		// does more than any of the above to stop the face reading as a picture
		// pasted on a card and start it reading as a lit display.
		// The phase CRAWLS, one row every few tics. A static scanline pattern is
		// a texture; a drifting one is a signal. The face is already repainted
		// every tic -- it has to be, a canvas is a queue -- so animating this
		// costs one modulo.
		double scan = cv("wr_canvas_scan", 0.22);
		if (scan > 0.0)
		{
			int phase = 0;
			double crawl = cv("wr_scan_crawl", 1.0);
			if (crawl > 0.0) phase = int(level.maptime * crawl * 0.25) % 3;

			for (int y = -3 + phase; y < FACE_H; y += 3)
			{
				if (y < 0) continue;
				dimFlipped(canvas, 0x000000, scan, 0, y, FACE_W, 1);
			}
		}

		// The card's colour as a corner chevron as well as the top stripe,
		// so the ring is eight distinguishable SHAPES and not only eight
		// hues -- which is what survives being in the corner of your eye.
		canvas.DrawThickLine(-4, fy(26), 30, fy(-8), 9, faceColor, 255);

		// A hairline round the outside, so the artwork has an edge even when the
		// plate behind it is switched off.
		canvas.DrawLineFrame(dim(faceColor, 0.45), 0, 0, FACE_W, FACE_H);

		return TexMan.CheckForTexture(name, TexMan.Type_Any);
	}

	// Re-queue every card's artwork. See the note on paintFace for why this
	// cannot be done once at open.
	private void repaintFaces(PlayerPawn pmo)
	{
		if (cv("wr_canvas", 0.0) <= 0.0) return;

		// TEMPORARY -- one tic's worth of paintFace's own debug prints, not
		// one tic's worth PER CARD FOREVER. This runs every tic the ring is
		// open; unthrottled, wr_debug turned this into hundreds of lines a
		// second and nothing was readable.
		bool dumpNow = cv("wr_debug", 0.0) > 0.0 && !mDebugPainted;

		for (int i = 0; i < mFaces.Size() && i < mTypes.Size(); ++i)
		{
			if (mFaces[i] == 0) continue;

			let held = Weapon(pmo.FindInventory(mTypes[i]));
			if (held == null) continue;

			// The card's resolved resting colour already folds wr_ammo in;
			// asking ammoLoaded directly painted a dry face under an idle plate.
			bool dry = (i < mBaseColor.Size()) && mBaseColor[i] == COLOR_DRY;
			paintFace(i, held, mCardColor[i], dry, dumpNow);
		}

		if (dumpNow) mDebugPainted = true;
	}

	// Magazine size. Read by ammoLoadedFrac, which turns a round count into the
	// fraction the bar fills.
	private static int ammoCapRaw(Weapon w)
	{
		if (w == null || w.Ammo1 == null) return -1;
		return w.Ammo1.MaxAmount;
	}

	// Scale a colour's channels without touching its alpha. Canvas.Clear wants
	// a packed ARGB and there is no multiply on a colour in ZScript.
	private static color dim(color c, double k)
	{
		k = clamp(k, 0.0, 1.0);
		int r = int(((c >> 16) & 0xFF) * k);
		int g = int(((c >>  8) & 0xFF) * k);
		int b = int(( c        & 0xFF) * k);
		return color(255, r, g, b);
	}

	private void spawnPanels()
	{
		mIds.Clear();
		mLabels.Clear();
		mIcons.Clear();
		mAmmos.Clear();
		mAccents.Clear();
		mFaces.Clear();
		mGauges.Clear();
		mGroups.Clear();
		mBaseColor.Clear();
		mIconW.Clear();
		mIconH.Clear();
		mLabelH.Clear();
		mAmmoW.Clear();

		double panelW = cv("wr_panel_w", 4.2) * ringSc();
		double panelH = cv("wr_panel_h", 3.0) * ringSc();

		// PAINTED FACES ARE ALL OR NOTHING, decided here for the whole ring
		// rather than per card in the loop.
		//
		// The pool is a fixed twelve -- canvas textures have to be declared up
		// front in animdefs and there is no allocate-on-demand -- and this used
		// to let card thirteen quietly fall back to a composed face on its own.
		// That is fine as failure handling and wrong as a picture: painted and
		// composed cards do not look like variants of one card, they look like
		// two different menus, and the ring's whole job is to be read at a
		// glance. It only ever happened on a FLAT ring, which grows a card per
		// weapon instead of per slot, so the sets that tripped it were the
		// crowded ones that could least afford the noise.
		//
		// One uniform ring of composed cards beats twelve good ones and a
		// remainder. Lowering wr_subcards_max is also the way out, since a
		// collapsed ring of slots cannot exceed nine.
		bool canvasRing = cv("wr_canvas", 0.0) > 0.0 && mTypes.Size() <= FACE_POOL;
		glBegin();   // RSQ GL: the look, read once for this ring

		for (int i = 0; i < mTypes.Size(); ++i)
		{
			// Position and yaw are set properly by layout() on the same tic;
			// these are placeholders so the handle exists.
			// THE HIT QUAD IS NOT THE PICTURE.
			//
			// Billboards draw 1.2x taller than they are authored -- the view
			// matrix stretches world Z and the billboard path never unstretches
			// it -- so a quad that is both the picture and the target is hittable
			// across only the middle 83% of what you can see. Add the gap the
			// text and icon need to sit inside, and the live band ends up being
			// roughly where the name is, which is exactly the complaint.
			//
			// So: an invisible quad does the hitting, generously sized, and the
			// visible plate is BBFL_NOHIT. Alpha 0 is still hittable -- documented
			// as a trap, used here on purpose.
			int id = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 2.5, 0, 0,
				wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0,
				COLOR_IDLE, 0, 0, "");
			wr_BB.SetBillboardAlpha(id, 0);
			mIds.Push(id);

			// A DRY WEAPON RESTS A DIFFERENT COLOUR.
			//
			// Picking an empty gun looked exactly like picking a loaded one right
			// up until the trigger did nothing, and in a firefight that is the
			// worst possible moment to find out. The colour is the resting state,
			// not a hover state, so it is readable without pointing at anything.
			let heldNow = Weapon(players[consoleplayer].mo.FindInventory(mTypes[i]));
			if (roleOf(i) == ROLE_ITEMS) heldNow = null;   // RSQ ITEMS: a gadget is only its face
			int rest = (cv("wr_ammo", 1.0) > 0.0 && ammoLoaded(heldNow) == 0)
			         ? COLOR_DRY : int(glRest(mCardColor[i]));   // RSQ GL: washed in the gun's colour
			mBaseColor.Push(rest);

			// SAMPLED PLATE OR SOLVED ONE, and the caller picks.
			//
			// BB_PANEL stretches one small rounded-rect texture, which is cheap
			// and blurs when a card is held close in VR. BB_SDFPANEL solves the
			// same rectangle per pixel: crisp at any size, and it can take a
			// halo, which a sampled plate structurally cannot -- a glow needs a
			// distance field to read past the shape's edge and a texture has
			// none. That is why the label could glow and the card under it
			// could not.
			//
			// Not free. Two distance tests against one texture sample, times
			// every card, so the switch stays a switch.
			// A SHADOW BEHIND THE CARD.
			//
			// Not decoration -- a legibility fix. The ring floats in front of
			// whatever the room happens to be, and a dark plate against a dark
			// brick wall has almost no edge. One offset black quad behind each
			// card separates it from ANY background, however busy, without
			// having to know anything about the background.
			//
			// Behind everything else on the card and slightly larger, so it
			// reads as the card's own shadow rather than as a border.
			int shad = 0;
			if (cv("wr_shadow", 0.5) > 0.0)
			{
				shad = wr_BB.AddBillboardPersistent(
					(0, 0, 0), 3.5, 2.5, 0, 0,
					wr_BB.BBF_FIXED, plateKind(), plateShape(),
					0x000000, wr_BB.BBFL_NOHIT, 0, "");
			}
			mShadows.Push(shad);

			int plate = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 2.5, 0, 0,
				wr_BB.BBF_FIXED, plateKind(), plateShape(),
				rest, wr_BB.BBFL_NOHIT, 0, "");

			// A gradient, not a flat swatch. Two colours cost one extra setter
			// and give the card a top and a bottom -- which is most of what
			// makes a rectangle read as a surface rather than as a hole.
			wr_BB.SetBillboardGradient(plate, rest == COLOR_DRY ? GRAD_DRY : GRAD_IDLE);
			if (mGL) wr_BB.SetBillboardGrade(plate, true);   // RSQ GL: lit warm from the top, cool toward the bottom
			mPlates.Push(plate);

			// The slot's colour, as a bar along the top edge.
			//
			// Bearings are already fixed so the ring can be learned by feel.
			// This is the same promise to the eye: slot 4 is always blue and
			// always at the same angle, so it can be found two ways.
			mAccents.Push(wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 0.3, 0, 0,
				wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0,
				mCardColor[i], wr_BB.BBFL_NOHIT, 0, ""));

			// The weapon's name, floated just off the panel face.
			//
			// BBFL_NOHIT is not optional here: the queries return the NEAREST
			// billboard, and the label sits in front of the panel it belongs to.
			// Without it every reach would come back holding a word, and the
			// panel behind it would be permanently unreachable.
			string rawTag = (i < mCardLabel.Size() && mCardLabel[i].Length() > 0)
			                  ? mCardLabel[i]
			                  : (heldNow != null ? shownTag(heldNow)
			                                     : ("" .. GetDefaultByType(mTypes[i]).GetTag()));
			// RSQ GROUP BY SLOT: a slot's card says how many weapons it holds, "3 WEAPONS" (owner 2026-11-17: "weapons", not
			// "guns"; "1 WEAPON" should one ever show), its picture the one you last had from it, its corner the slot
			// number, as on every card; the open slot's way back says BACK
			int role = roleOf(i);
			if (role == ROLE_SLOT && i < mSlotCount.Size())
			{
				if (mSlotCount[i] == 1) rawTag = "1 WEAPON";
				else rawTag = String.Format("%d WEAPONS", mSlotCount[i]);
			}
			else if (role == ROLE_BACK) rawTag = "BACK";
			else if (role == ROLE_ITEMS) rawTag = mSlotCount[i] == 1 ? "1 ITEM" : String.Format("%d ITEMS", mSlotCount[i]);
			string tag = wrapLabel(rawTag, panelW * LABEL_FIT_FRAC, panelH);
			int lid = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 2.5, 0, 0,
				wr_BB.BBF_FIXED, wr_BB.BB_TEXT, 0,
				COLOR_LABEL, wr_BB.BBFL_NOHIT, 0, tag);
			mLabels.Push(lid);
			mLabelH.Push(fitLabel(tag, panelW * LABEL_FIT_FRAC, panelH));

			// The weapon's own icon. One engine call resolves it -- DI_ALTICONFIRST
			// prefers AltHudIcon and falls back to the pickup icon by itself, which
			// is the entire resolution chain, already written and native.
			//
			// applyscale is the second return and says whether the icon's own scale
			// should be honoured. It is dropped by nearly everyone -- including
			// Gearbox, which is why its icons are subtly wrong -- so it is kept
			// here and used at layout time.
			// CANVAS FACE, or the composed one.
			//
			// When the canvas carries the artwork, the separate icon and gauge
			// billboards are not created at all -- they are already painted into
			// it, and drawing both would stack two icons on one card.
			//
			// Per RING, not per card -- canvasRing is decided once above, and
			// the note there says why a mixed ring was the worse answer.
			int fid = 0;
			bool canvasFace = false;

			if (canvasRing && heldNow != null)
			{
				TextureID face = paintFace(i, heldNow, mCardColor[i], rest == COLOR_DRY);
				if (face.IsValid())
				{
					fid = wr_BB.AddBillboardPersistent(
						(0, 0, 0), 3.5, 2.5, 0, 0,
						wr_BB.BBF_FIXED, wr_BB.BB_TEXTURE, 0,
						0xFFFFFF, wr_BB.BBFL_NOHIT, 0, TexMan.GetName(face));
					canvasFace = true;
				}
			}
			mFaces.Push(fid);

			int iid = 0;
			double iw = ICON_W_FRAC, ih = ICON_H_FRAC;
			let held = heldNow;
			// iconFor is Inventory-typed on purpose (AltHUDIcon/Icon), but
			// heldNow is the Weapon cast -- null for every inventory-page item,
			// which is why those cards were blank plates with a name.
			let heldItem = players[consoleplayer].mo.FindInventory(mTypes[i]);
			// RSQ: a fist the player does not own yet still shows its icon (ensureFistCards, ownIconOf)
			if ((heldItem != null || ownIconOf(mTypes[i]).IsValid()) && !canvasFace)
			{
				TextureID icon = heldItem ? iconFor(heldItem) : ownIconOf(mTypes[i]);

				if (icon.IsValid())
				{
					// Worked out once, here, rather than every tic in layout:
					// the texture cannot change while the rig is up, and this is
					// a texture lookup per card per frame otherwise.
					[iw, ih] = fitIcon(icon, ICON_W_FRAC, ICON_H_FRAC);

					iid = wr_BB.AddBillboardPersistent(
						(0, 0, 0), 3.5, 2.5, 0, 0,
						wr_BB.BBF_FIXED, wr_BB.BB_TEXTURE, 0,
						0xFFFFFF, wr_BB.BBFL_NOHIT, 0, TexMan.GetName(icon));
				}
			}
			mIcons.Push(iid);
			mIconW.Push(iw);
			mIconH.Push(ih);

			// The count, under the name. Blank for a weapon that uses no ammo --
			// a fist with "0" under it would be a lie, and one with "--" is a
			// question nobody asked.
			// BB_SEGMENT, not BB_TEXT.
			//
			// The 16-segment readout is built from arithmetic in the shader, so
			// it needs no font lump, cannot be broken by a missing atlas, and
			// stays sharp at any size -- and it draws its own bordered plate.
			// The point is not legibility, which BB_TEXT already had: it is that
			// a number in a lit bezel reads as an INSTRUMENT, which is what a
			// thing strapped to your arm should look like.
			int aid = 0;
			double aw = AMMO_W_FRAC;
			int rounds = ammoLoaded(held);
			bool counted = itemCounted(i);   // RSQ ITEMS: how many, not how many rounds
			if (counted) rounds = itemCount(heldItem);
			if (cv("wr_ammo", 1.0) > 0.0 && rounds >= 0)
			{
				// WG13 reads its number from `data`; the other two read `text`.
				// Passing both costs nothing and means the payload can be
				// switched at spawn without a branch here.
				string atext = counted ? String.Format("%d", rounds) : ammoText(heldNow, rounds);
				aw = readoutAspect(atext);

				aid = wr_BB.AddBillboardPersistent(
					(0, 0, 0), 3.5, 2.5, 0, 0,
					wr_BB.BBF_FIXED, readoutKind(), rounds,
					glAmmo(heldNow, rounds),   // RSQ GL: the ammo type's colour
					wr_BB.BBFL_NOHIT, 0, atext);
			}
			mAmmoW.Push(aw);

			// THE MARKER, and it does not lock anything.
			//
			// Two states worth telling apart: this weapon is in the hand you are
			// pointing WITH, or it is in your other one. The second is the
			// interesting case -- taking it swaps the hands, or finds a free _2
			// clone -- so it gets the brighter mark. Neither stops the card
			// being selected, because in both cases picking it is a reasonable
			// thing to ask for.
			// "You are already holding this" is a WEAPON fact -- which hand
			// has it. An inventory item is not held in a hand, and a model
			// card's class is the gun you are already carrying, so asking
			// here would mark every card on that page.
			let wcls = (class<Weapon>)(mTypes[i]);
			if (role == ROLE_ITEMS) wcls = null;   // RSQ ITEMS
			// Weapons page only. A model card's class IS the gun in hand (the
			// cast succeeds for every shelf row), so asking there marked and
			// glowed every card on the page.
			int where = (wcls && mPage == PAGE_WEAPONS) ? heldWhere(wcls) : 0;
			int mid = 0;
			if (where != 0 && cv("wr_marker", 1.0) > 0.0)
			{
				mid = wr_BB.AddBillboardPersistent(
					(0, 0, 0), 0.6, 0.6, 0, 0,
					wr_BB.BBF_FIXED, plateKind(), 15,
					(where == 2) ? COLOR_MARK_OTHER : COLOR_MARK_MINE,
					wr_BB.BBFL_NOHIT, 0, "");

				// A STANDING GLOW, unlike every other glow on this ring --
				// those all answer "which one is hovered" and go dark the
				// moment you look away. This one is a fact about the card
				// (you are already holding this), not about attention, so
				// it does not compete with the hover halo for the same
				// signal. Set once at creation, not per tic in the main
				// loop -- where does not change within a card's lifetime,
				// and on BB_PANEL (wr_sdf off) the engine ignores glow
				// entirely, so this needs no branch either way. Distinct
				// hue from COLOR_HOVER's gold specifically so a held
				// weapon stays identifiable even buried in a collapsed
				// fan, where the mark itself is small and easy to miss.
				if (mid) wr_BB.SetBillboardGlow(mid, 0.5, 0.6);
			}
			mMarks.Push(mid);

			// RSQ: the 11-06 holster padlock is gone (owner 2026-11-07: holster assignment replaces it; the card's own
			// state shows it, wr_web.zs). The slot stays so the arrays keep their shape.
			int lkid = 0;
			mLockMarks.Push(lkid);

			// THE SLOT NUMBER, in the corner opposite the marker.
			//
			// The ring's bearings are fixed per slot precisely so it can be
			// learned by feel, and this is the same promise written down: the
			// number you would press on the keyboard, on the card it maps to.
			// It also survives the flatten -- with fans off, several cards share
			// a slot and the digit is the only thing that still says so.
			//
			// BB_DIGITS rather than BB_TEXT: it takes the value in `data` and
			// needs no string, which is the entire payload for a single number.
			int nid = 0;
			if (cv("wr_slotnum", 1.0) > 0.0 && mCardSlots[i] > 0 && role != ROLE_BACK)
			{
				nid = wr_BB.AddBillboardPersistent(
					(0, 0, 0), 0.8, 0.8, 0, 0,
					wr_BB.BBF_FIXED, wr_BB.BB_DIGITS, mCardSlots[i],
					mGL ? glTone(mCardColor[i]) : color(COLOR_SLOTNUM), wr_BB.BBFL_NOHIT, 0, "");   // RSQ GL
			}
			mSlotNums.Push(nid);

			// THE STACK BADGE -- "this card is hiding others."
			//
			// Before wr_subcards_max could pick flat OR collapsed per loadout,
			// a card's shape said everything: collapsed meant every card had
			// a fan behind it and flat meant none did, and either was true of
			// the whole ring at a glance. Now the two coexist card by card --
			// nothing on a collapsed card's FACE otherwise says whether it is
			// a slot of one weapon or five, and dwelling on the wrong
			// assumption either way costs a beat you should not have had to
			// spend finding out.
			//
			// BB_TEXT, not BB_DIGITS, because the count alone reads as a
			// second slot number in the same corner family -- "+3" can only
			// mean one thing. Only mFansEnabled cards carry siblings to hide
			// at all; a flat card's own mSlotCount is always 1 (nothing is
			// left behind a card that already has its own), so the >1 test
			// below is what actually gates this, mFansEnabled is what makes
			// that test possible to fail safely.
			int bid = 0;
			if (mFansEnabled && role == ROLE_GUN && i < mSlotCount.Size() && mSlotCount[i] > 1)
			{
				// Red instead of the neutral stack colour when every
				// hidden variant is dry -- computed once, in gatherWeapons,
				// across the whole slot rather than just the shown card.
				bool allDry = (i < mSlotAllDry.Size()) && mSlotAllDry[i];
				bid = wr_BB.AddBillboardPersistent(
					(0, 0, 0), 3.5, 2.5, 0, 0,
					wr_BB.BBF_FIXED, wr_BB.BB_TEXT, 0,
					allDry ? color(COLOR_AMMO_DRY) : (mGL ? glTone(mCardColor[i]) : color(COLOR_STACK)),   // RSQ GL
					wr_BB.BBFL_NOHIT, 0,
					String.Format("+%d", mSlotCount[i] - 1));
			}
			mStackBadges.Push(bid);

			// The same number as a proportion, which is the reading you actually
			// take at a glance. "148" needs parsing; a bar that is nearly gone
			// does not. BB_BAR's data is a fill PERCENT, 0..100, and it grows
			// from the left edge so only the right end moves.
			int gid = 0;
			double frac = ammoLoadedFrac(held);
			if (cv("wr_ammo", 1.0) > 0.0 && frac >= 0.0 && !canvasFace)
			{
				gid = wr_BB.AddBillboardPersistent(
					(0, 0, 0), 3.5, 0.35, 0, 0,
					wr_BB.BBF_FIXED, wr_BB.BB_BAR, int(frac * 100.0 + 0.5),
					mCardColor[i], wr_BB.BBFL_NOHIT, 0, "");
			}
			mGauges.Push(gid);
			mAmmos.Push(aid);

			// THE CARD IS ONE OBJECT NOW.
			//
			// The header of this file used to say groups were unusable because
			// group scale moved the picture and not the hit box, and a group
			// scaled to zero stayed clickable. Both of those were real, both
			// were found BY this mod, and both are fixed -- FORK_CHANGES.md
			// section 22. The note outlived the bugs by about a fortnight.
			//
			// What it buys: the scale animation is DECLARED once and resolved by
			// the engine per FRAME. The hand-rolled version stepped at script's
			// 35Hz, which is what made it look like a value being animated
			// rather than a thing arriving.
			int grp = wr_BB.AddBillboardGroup((0, 0, 0));
			wr_BB.SetBillboardGroup(id, grp);
			wr_BB.SetBillboardGroup(plate, grp);
			wr_BB.SetBillboardGroup(mAccents[i], grp);
			wr_BB.SetBillboardGroup(lid, grp);
			if (iid != 0) wr_BB.SetBillboardGroup(iid, grp);
			if (gid != 0) wr_BB.SetBillboardGroup(gid, grp);
			if (fid != 0) wr_BB.SetBillboardGroup(fid, grp);
			if (mid != 0) wr_BB.SetBillboardGroup(mid, grp);
			if (shad != 0) wr_BB.SetBillboardGroup(shad, grp);
			if (nid != 0) wr_BB.SetBillboardGroup(nid, grp);
			if (bid != 0) wr_BB.SetBillboardGroup(bid, grp);
			if (aid != 0) wr_BB.SetBillboardGroup(aid, grp);
			glCardParts(i, grp, nid, plate);   // RSQ GL: slot box, edge spark, idle halo
			mCardX.Push(0); mCardY.Push(0); mCardZ.Push(0);
			mGroups.Push(grp);
		}
		glRingParts();   // RSQ GL: hover halo, ring halo, lock-on mark, the light on the ring
	}

}
