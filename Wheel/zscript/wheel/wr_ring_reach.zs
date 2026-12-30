// RSQ Wheel -- wr_Rig, continued (zscript.zs holds the class's head; work order item 11, 2026-12-23: the one
// 11,534-line file split by job, moved and not rewritten).
// THE RING, REACHED INTO: the tic, the hands on the ring, taking a card.
extend class wr_Rig
{
	//==========================================================================
	// Reaching in
	//==========================================================================

	override void WorldTick()
	{
		if (mTimeOpenAt > 0)   // RSQ OPEN TIMING (wr_debug): real ms between tics for the 8 tics after an opening
		{
			int nowMs = MSTime();
			Console.Printf("WR open +%d tic: %d ms since the last", level.maptime - mTimeOpenAt, nowMs - mTimeLast);
			mTimeLast = nowMs;
			if (level.maptime - mTimeOpenAt >= 8) mTimeOpenAt = 0;
		}
		mirrorMode();   // the master switch onto the engine's own wheel, on a tic no event did it (wr_ring_open.zs)
		if (level.maptime % 35 == 11) tellOpen();   // the hello to RSQ Melee (wr_ring_open.zs)
		stampUse();   // RSQ WH4
		tickItemUse();   // RSQ ITEMS: an item taken off the ring, once the ring's freeze is off
		tickTools();     // RSQ TOOLS: the flashlight's, the flare gun's and the ShieldSaw's items come and go (wr_q_tools.zs)
		webCycleTick();   // RSQ HOLSTER WEB: next / prev hold to the rotation's pick (wr_web.zs)
		// RSQ HOLD STILL: no sliding while the wheel is up (a push, a grapple's pull, momentum), only gravity
		if (mHeldStill && mOpen) { let hp = players[consoleplayer].mo; if (hp) hp.vel.xy = (0, 0); }
		// RSQ HOLD THE TURN: the stick's snap or smooth turn is handed back while the ring is up -- from wr_TurnBack's
		// WorldTick now, the last handler of the tic (2026-12-12 code read, below holdTurn)

		if (mWantAutoOpen)
		{
			let p = players[consoleplayer];
			if (p.mo != null && p.playerstate == PST_LIVE)
			{
				mWantAutoOpen = false;
				openRig(opensOnHand());   // was always the off hand (1), whatever Opens On said (2026-11-16, owner: "Fix it"; untested)
			}
		}

		// The fold-away outlives the rig being open, so it is ticked down before
		// the early-out rather than after it.
		//
		// TICKED DOWN HERE, but until now never actually APPLIED here. The
		// roll itself was only ever computed and RollBillboard'd inside
		// layout()/layoutExpansion()'s per-card loops -- both gated on
		// mOpen, which commit() has already set false by the time either
		// could run again (closeRig(true), called synchronously right
		// after mFlipCard/mFlipTics are armed, takes the deferred branch
		// and clears mOpen before returning). So the countdown counted
		// down correctly the whole time; the spin it was supposed to
		// drive just never got a single frame to draw. wr_flip has had a
		// working menu slider for a mechanic that could not render.
		//
		// Applied directly here instead of trying to keep layout() alive
		// past mOpen -- that function does a full per-card pass for a
		// ring that is otherwise finished, for the sake of one already-
		// identified card. Same easing curve layout() itself uses.
		if (mDisc) mFlipTics = 0;   // RSQ DISC: a wedge does not spin
		if (mFlipTics > 0)
		{
			--mFlipTics;
			double ft = 1.0 - (double(mFlipTics) / CLOSE_TICS);
			double flipRoll = (1.0 - (1.0 - ft) * (1.0 - ft)) * cv("wr_flip", 360.0);
			if (mFlipCard >= 0 && mFlipCard < mIds.Size())
			{
				// mIds are the alpha-0 hit quads. Rolling one of those is
				// invisible; the visible members are the plate and what
				// sits on it. (Sub-cards roll mSubIds, which ARE the plates.)
				int c = mFlipCard;
				if (c < mPlates.Size())               wr_BB.RollBillboard(mPlates[c],  flipRoll);
				if (c < mFaces.Size()   && mFaces[c])   wr_BB.RollBillboard(mFaces[c],   flipRoll);
				if (c < mIcons.Size()   && mIcons[c])   wr_BB.RollBillboard(mIcons[c],   flipRoll);
				if (c < mLabels.Size()  && mLabels[c])  wr_BB.RollBillboard(mLabels[c],  flipRoll);
				if (c < mAccents.Size() && mAccents[c]) wr_BB.RollBillboard(mAccents[c], flipRoll);
				if (c < mAmmos.Size()   && mAmmos[c])   wr_BB.RollBillboard(mAmmos[c],   flipRoll);
				if (c < mGauges.Size()  && mGauges[c])  wr_BB.RollBillboard(mGauges[c],  flipRoll);
			}
			else if (mSubFlipCard >= 0 && mSubFlipCard < mSubIds.Size())
				wr_BB.RollBillboard(mSubIds[mSubFlipCard], flipRoll);
		}
		if (mClosingTics > 0 && --mClosingTics <= 0) destroyPanels();

		tickInspect();

		if (!mOpen) return;

		let pmo = players[consoleplayer].mo;
		if (pmo == null || players[consoleplayer].playerstate != PST_LIVE)
		{
			// Dying is not a moment for an animation. Take it down now.
			mHardClose = true;
			closeRig();
			mHardClose = false;
			return;
		}

		// The lock expires. A rig that stays up until you deal with it is a modal
		// dialog in a firefight; one that quietly folds away if you did not mean
		// to open it costs nothing. Hovering resets it, because a hand on a card
		// is someone who is still deciding.
		//
		// ONE haptic tick, the instant the countdown crosses into its own
		// warning window -- not a warning if a player never feels it
		// start, so this fires once rather than buzzing continuously.
		// layout()'s own warnFrac (below) does the visual half, fading
		// the whole ring over the same window; this is the felt half.
		//
		// mWarnedThisOpen, not exact equality against warnTics -- both
		// wr_locktics and wr_warn_tics are live menu sliders, and if
		// wr_locktics is ever tuned to start AT OR BELOW wr_warn_tics,
		// a countdown that only steps down could never pass through
		// exact equality with it, so the haptic would silently never
		// fire while the visual half (a `<` comparison, not `==`) ran
		// for the ring's entire lifetime. The guard flag instead fires
		// on the first tic mLockTics is inside the window, however it
		// got there -- including immediately, if the ring opens already
		// inside it -- and resets everywhere mLockTics itself resets.
		//
		// Haptic only, no sound -- there is no dedicated cue for this in
		// sndinfo.txt, and this is a tactile nudge on the hand already
		// wearing the rig, not an audible event, the same reasoning
		// feedback() itself uses to gate its own haptic half on wr_haptics
		// separately from wr_sound.
		int warnTics = int(cv("wr_warn_tics", 25.0));
		if (!mWarnedThisOpen && warnTics > 0 && mLockTics <= warnTics)
		{
			mWarnedThisOpen = true;
			double warnGain = cv("wr_haptics", 1.0);
			if (warnGain > 0.0) wr_VR.VRHaptic(mPokeHand, 0.3 * warnGain, 40);
		}

		if (--mLockTics <= 0)
		{
			closeRig();
			return;
		}

		++mOpenTics;
		// The constellation seam clock. It used to tick only inside
		// updateHover's same-card branch, so moving the pointer off the
		// parent card toward a star froze the lines half-drawn.
		if (mExpanded >= 0) ++mFanTics;

		// Before layout, so the artwork is queued for the same frame the cards
		// are placed in.
		tickItems(pmo);   // RSQ ITEMS: used up or gained while the ring is open
		repaintFaces(pmo);

		// Same reason, and the same frame: rows rebuilt here are positioned by
		// layoutSheet below rather than sitting at the origin for a tic.
		refreshSheet(pmo);

		// RE-ASSERT THE FIST, EVERY TIC.
		//
		// This is not belt and braces. A_WeaponReady runs in the weapon's Ready
		// state every single tic and writes the psprite's sprite and frame back
		// to the real gun, so a swap applied once at open survives for exactly
		// one tic and is then gone. It has to happen HERE, after the playsim has
		// ticked the psprite, which is what WorldTick is -- doing it any earlier
		// just gets overwritten again.
		//
		// The design said so from the start and the call was never wired in,
		// which is why the hand has never once been visible.

		layout(pmo);

		// CURSOR GAIN.
		//
		// The cards sit at a real distance in the world, so reaching them meant
		// physically moving your arm that far -- fine once, exhausting to browse
		// with. Multiplying displacement from where the rig opened means a few
		// inches of hand covers the whole ring, while the cards stay at a size
		// and distance that is comfortable to READ.
		//
		// Measured from the anchor rather than from last tic, so it never drifts:
		// bring your hand back where it started and the cursor is back in the
		// centre, exactly.
		// POINTING, not reaching.
		//
		// Touch made you carry your hand to every card, which is why browsing the
		// ring felt like a mile of arm. A ray costs a wrist rotation instead, and
		// it is the only query of the three that is geometrically sound anyway:
		// AimBillboard resolves its basis at the ray origin but tests the
		// intersection point, so its bounds check is live code. TouchBillboard
		// tests the same vector its basis came from, and on a turning card that
		// term is algebraically zero.
		// One to one, both position and aim.
		//
		// There was hand acceleration here and it is gone. It existed because the
		// ring used to be wrapped around the hand, where reaching a card was a
		// genuine arm move -- once the ring sits a metre out in front, the beam
		// leaves along the barrel and a normal wrist movement already crosses it.
		// Amplifying on top of that only breaks the one thing that makes a laser
		// legible: that it goes where the gun is pointing.
		// RSQ: EITHER HAND POINTS. The hand that has the beam keeps it while it is on a card
		// (or touching one); when it is not, the other hand takes over the moment IT is. So
		// two hands never fight over a card, and moving one hand onto the ring is all it takes.
		if (eitherHand())
		{
			int other = (mPokeHand == 1) ? 0 : 1;
			double tr = 0.0;   // no reach in (2026-11-27): a hand is "on the ring" when its beam is on a card
			if (!handOnRing(pmo, mPokeHand, tr) && handOnRing(pmo, other, tr))
			{
				mPokeHand = other;
				engineLaser(true);
			}
		}

		Vector3 org = handPos(pmo, mPokeHand);

		// Aim is one-to-one. There was an angular gain here and it is gone: it
		// multiplied hand tremor exactly as much as intent, which is what made
		// the beam unusable, and once the ring moved out in front of the hand and
		// reach was amplified it was solving a problem that no longer existed.
		Vector3 dir = handDir(pmo, mPokeHand);
		// the beam POINTS from the hand itself (ringRay), never Laser Sight's line (owner 2026-11-27)
		Vector3 aimO, aimD;
		[aimO, aimD] = ringRay(pmo, mPokeHand);

		int rayHit;
		Vector2 uv;
		double rayT;   // 2026-12-12 code read: how far along the ray the hit is, for the beam's end (was distanceToHit)
		// Finite range on purpose: unlimited means the ray leaves the room and
		// can find another mod's billboard through a wall.
		[rayHit, uv, rayT] = wr_BB.AimBillboardT(aimO, aimD, POINTER_RANGE);

		// THE OFF HAND'S OWN BEAM, every tic, for its alt fire (InputProcess is ui and cannot cast a ray). Not the shared
		// hover: the hand that has the beam keeps it while it is on anything, the data sheet in the middle of the ring
		// included, so a main hand resting on the sheet kept mHovered on the sheet and the off hand's alt fire on a card
		// went to the sheet (rig 2026-11-27, BD22 VR: no pick, no line).
		if (mPokeHand == 1) mOffHit = rayHit;
		else
		{
			Vector3 offO, offD;
			[offO, offD] = ringRay(pmo, 1);
			int offHit; Vector2 offUv;
			[offHit, offUv] = wr_BB.AimBillboard(offO, offD, POINTER_RANGE);
			mOffHit = offHit;
		}

		// KEPT SEPARATELY from the selection below, and that separation is the
		// whole fix. What the RAY hit and what is SELECTED are different
		// questions once the stick and the hand can also answer -- see the beam
		// clamp at the end of this function.
		int hit = rayHit;

		// STICK SELECTION, for anyone who would rather not aim.
		//
		// The ring has fixed bearings, so a stick direction maps straight to a
		// slot: push toward the one you want. No precision, no steadiness, works
		// while you are being shot at. It overrides the ray whenever the stick
		// is actually deflected, and gets out of the way when it is not.
		// THE STICK LIGHTS NO CARD (owner 2026-11-27: "the whole stick lights a card thing is stupid, get that out").
		// stickPick and tickStickPush stay below, unread, with their settings.
		int stickHit = 0;

		// TOUCH WINS OVER BEAM.
		//
		// Two ways in, and they are not rivals: the beam is for reaching a card
		// across the ring, the hand is for the one you are already at. When both
		// answer, the hand is the more deliberate act -- you had to put it there
		// -- so it takes precedence over wherever the beam happened to be
		// pointing past it.
		//
		// THE FINGERTIP IS NOT THE CONTROLLER, and until this was written that
		// was the whole bug (audit finding #20): the query ran from the raw hand
		// position against a 7-unit sphere, while the ring hangs at wr_forward
		// -- 34 units, about a metre -- ahead of where that hand was when it
		// opened. Closing 28 units is not a reach, it is a lunge past arm's
		// extension, so mTouching was never true in open space. Every promise
		// this comment makes was dead: reaching never selected, "TOUCH WINS
		// OVER BEAM" never happened, and +use as the grab did nothing at all --
		// on a vanilla-sized loadout the key fell through every branch of
		// InputProcess and leaked out to open the door behind you.
		//
		// So the point that does the touching is carried out in front of the
		// hand, along the hand's own axis, by mTouchReach -- which was frozen
		// with the anchor to sit just short of the cards. The remaining gap is
		// small and REAL: you close it by physically pushing your hand forward,
		// which is what reaching into something is. Holding your arm where it
		// was still touches nothing.
		//
		// It stays a POSITION test rather than becoming a second beam. You do
		// not aim at the card, you have to be at it -- the sphere finds
		// whatever it is inside of, nearest first, and a hand held out beside
		// the ring finds nothing however well it is pointed.
		//
		// wr_touch 0 turns reaching off outright and leaves the beam as the only
		// way in. Skipped rather than called with a zero radius, because "no
		// radius" and "do not ask" are different things and only one of them is
		// free.
		// NO REACH IN (owner 2026-11-27: "Remove both", reach in and pull): a hand in a card lights nothing; the beam
		// points. The radius is 0, so the test below is skipped and mTouching stays false.
		double touchR = 0.0;
		mTouching = false;

		if (touchR > 0.0)
		{
			Vector3 tip = org + dir * mTouchReach;

			int touched;
			Vector2 tuv;
			double tdist;
			[touched, tuv, tdist] = wr_BB.TouchBillboard(tip, touchR);

			// RSQ (2026-11-15, rig): a fingertip resting in the data sheet (the middle of the ring, where a hand held still
			// often is) no longer outvotes a stick that is choosing a card -- it took the pick off the stick every tic
			if (touched != 0 && touched == mSheetHit && stickHit != 0) touched = 0;
			mTouching = (touched != 0);
			if (mTouching) hit = touched;
		}

		updateHover(hit);
		// RSQ GROUP BY SLOT: PUSH THE STICK INTO A SLOT. The stick held out at its rim on a slot's card (or on BACK) for
		// STICK_PUSH_TICS opens it (or goes back); sweeping round the rim passes each card too quickly to. After that the
		// stick must come back in before it can do it again.
		if (tickStickPush(pmo, stickHit)) return;
		if (mDragging) tickDrag(pmo);   // RSQ WH7
		if (!mDisc) tickTwoHand(pmo);   // RSQ: a card under each hand -> the two side by side
		if (!mOpen) return;
		// (owner 2026-11-27: pulling a card out of the ring and throwing a gun back into it are removed: "Remove both",
		// "Remove it". tickPhysical stays below, uncalled.)
		if (!mOpen) return;

		// The beam, and the dot where it lands.
		//
		// Without them you are aiming something invisible: the ray leaves your
		// hand at an angle you cannot see, and the first feedback would be a card
		// lighting up somewhere you were not looking.
		//
		// MEASURED AGAINST rayHit, NOT against what won the selection. This used
		// to pass `hit`, and distanceToHit works by walking the ray until it
		// stops finding that exact card -- so handed a card the stick or the
		// hand chose, one that the ray never crossed, the search matched nothing,
		// the interval never closed and it returned POINTER_RANGE. A stick push
		// or a reach therefore fired the laser out to its full 200 units into the
		// room, at the exact moment a card off to one side lit up. The beam is
		// physical: it stops where it actually meets something, and it is allowed
		// to meet nothing while another input does the choosing.
		double reach;
		if (rayHit != 0)
		{
			// Stop the beam at the card it found, so it reads as touching rather
			// than passing through.
			// 2026-12-12 code read: the distance the main ray already found. distanceToHit bisected for it with 12 more
			// passes over every billboard, every tic a card was lit, to land on the same number.
			reach = rayT;
		}
		else
		{
			// AS FAR AS THE RING IS, not as far as the ring is WIDE.
			//
			// wr_radius is the orbit radius, not the distance from the hand, and
			// 5 * 1.6 = 8 was "just past the ring" back when the ring was centred
			// on the wrist at radius 5. The ring now hangs at wr_forward -- 34 units
			// -- so between two cards the dusty beam collapsed to a stub near your
			// hand, a quarter of the way there, while the engine's own thin laser
			// carried on to the wall. Two pointers disagreeing about where you are
			// aiming, on every card-to-card crossing, and no beam reaching the ring
			// at exactly the moment you need to see where the pointer is.
			//
			// Measured from the standoff the ring is actually placed at, plus a
			// little so the miss case reads as slightly past the cards rather than
			// stopping short of them. Audit finding #22.
			reach = (cv("wr_forward", 34.0) + cv("wr_radius", 5.0) * ringSc()) * 1.15;
		}

		// Only the dot is ours now; the beam is the engine laser.
		// Tell the engine laser where to stop. Its own trace cannot see a
		// billboard, so without this the beam goes through the card and lands on
		// the wall behind -- which reads as the laser ignoring the thing it is
		// selecting. Republished every tic; a stale value would clamp the
		// player's laser forever.
		wr_VR.SetVRLaserRange(rayHit != 0 ? reach : 0);

		decor(pmo, aimO, aimD, reach, hit != 0);
		cardLight(pmo);
		glMark(rayHit != 0 && rayHit == mHovered, aimO + aimD * reach, aimD);   // RSQ GL: the lock-on mark


		// Committing is driven from InputProcess instead, so the fire press can
		// be swallowed before it reaches the weapon. Reading cmd.buttons here
		// would see the press but not be able to stop the shot.
	}

	// A thin quad lying along the ray, plus a dot on the end.
	//
	// A billboard is a quad with a yaw and a tilt, which is exactly enough to
	// lie one down along a direction: width becomes length, height becomes
	// thickness, and the centre goes at the midpoint.
	// The ENGINE's laser, not one made of billboards.
	//
	// It already draws a proper per-hand beam with glow, width, alpha, taper and
	// colour, all cvar-driven and all tuned by whoever set those defaults. The
	// version built here out of fourteen slivers was strictly worse than the one
	// sitting in the renderer.
	//
	// vr_laser_hide_on_wheel only hides it for the ENGINE's wheel -- it tests
	// VRWheel_ShouldSuppressHandInput, which this mod never sets -- so ours is
	// left alone.
	//
	// The previous value is saved rather than assumed off: plenty of people play
	// with a laser sight on permanently, and switching it off for them when the
	// wheel closed would be its own bug.
	private void engineLaser(bool on)
	{
		// An engine override, not a cvar write. The VM refuses writes to archived
		// cvars outside menu code -- correctly -- and this wants the laser for four
		// seconds, not a change to what the player has saved.
		//
		// Named to the rig hand, so the hand still holding a gun is not given a
		// second beam clamped to the ring's distance. Naming the hand is also what
		// gets a cursor onto an EMPTY off hand at all: the engine skips the laser
		// for a hand with no weapon in it unless a script has claimed that hand.
		// RSQ: on the POINTING hand; with either hand picking, the other hand shows a dimmer
		// beam so it is plain that it can point too.
		wr_VR.ForceVRLaser(on, on ? mPokeHand : -1, on && eitherHand());
		if (!on) wr_VR.SetVRLaserRange(0);
	}

	// RSQ: TWO HANDS, TWO CARDS. With either hand picking, the beam belongs to one hand; when the
	// other hand's beam rests on a different gun's card, the sheet gives way to REMA's comparison
	// card -- the picking hand's gun against the other one, line by line, better values marked --
	// for as long as both stay put. wr_twohand_compare 0 turns it off.
	bool          mTwoCmp;
	Class<Weapon> mTwoA, mTwoB;
	int           mTwoBuilt;

	private void tickTwoHand(PlayerPawn pmo)
	{
		Weapon a, b;
		if (eitherHand() && cvBool("wr_twohand_compare", false) && mPage == PAGE_WEAPONS && mHovered != 0)
		{
			int other = (mPokeHand == 1) ? 0 : 1;
			int oid; Vector2 ouv;
			Vector3 oo, od;
			[oo, od] = ringRay(pmo, other);   // the hand, not the laser
			[oid, ouv] = wr_BB.AimBillboard(oo, od, POINTER_RANGE);
			if (oid != 0 && oid != mHovered && oid != mSheetHit)
			{
				Class<Weapon> ca = HoveredClass();
				int keep = mHovered; mHovered = oid;
				Class<Weapon> cb = HoveredClass();
				mHovered = keep;
				if (ca && cb && ca != cb) { a = Weapon(pmo.FindInventory(ca)); b = Weapon(pmo.FindInventory(cb)); }
			}
		}
		if (!a || !b)
		{
			if (mTwoCmp)
			{
				mTwoCmp = false;
				clearCompare();
				if (mSheetPlate == 0) { buildSheet(); mSheetValid = false; }
			}
			return;
		}
		bool due = level.maptime - mTwoBuilt >= SHEET_TICK;
		if (!mTwoCmp || a.GetClass() != mTwoA || b.GetClass() != mTwoB || due)
		{
			if (!mTwoCmp)
			{
				clearSheet();
				feedback(Sound("wristrig/tick"), 0.25, 30);
				if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: comparing %s with %s (tic %d)", a.GetClassName(), b.GetClassName(), level.maptime);
			}
			mTwoCmp = true; mTwoA = a.GetClass(); mTwoB = b.GetClass(); mTwoBuilt = level.maptime;
			if (mCmpPlate == 0) buildCompare();
			fillCompare(a, b);
		}
		layoutCompare(pmo, true);
	}

	// RSQ: CARDS ARE THINGS. Two gestures with the ring up, both by hand speed:
	//   PULL A CARD OUT -- with a hand in a weapon card, snap the hand back toward you and the gun
	//     comes with it, into that hand (wr_pull_speed).
	//   THROW A GUN BACK -- snap the hand holding a gun toward the ring, not at a card, and the gun
	//     files itself away: that hand goes back to its empty-hand weapon (slot 1 -- fists, or the
	//     off hand's own fist in a VR set) and the gun's card bursts (wr_throw_speed).
	// Speeds are map units per tic along the hand's travel toward or away from the ring's centre
	// (34 units a metre: 1.5 is about 1.5 m/s). 0 turns either off.
	Vector3 mPrevHand[2];
	bool    mHavePrev[2];
	int     mInCard[2];       // the weapon card a hand was in, kept a few tics after it leaves
	int     mInCardTics[2];
	int     mGestureCool;

	private void tickPhysical(PlayerPawn pmo)
	{
		if (mPage != PAGE_WEAPONS || !mHaveAnchor) return;
		if (mGestureCool > 0) mGestureCool--;
		double touchR = cv("wr_touch", 7.0) * ringSc();
		for (int h = 0; h < 2; h++)
		{
			Vector3 hp = handPos(pmo, h);
			// true proportions (trueDelta): a speed in metres a second means the same whether the
			// snap is level or up and down
			Vector3 v = mHavePrev[h] ? trueDelta(hp - mPrevHand[h]) : (0, 0, 0);
			mPrevHand[h] = hp; mHavePrev[h] = true;

			// which weapon card this hand is in (the touch test, from its fingertip)
			int id; Vector2 uv; double td;
			[id, uv, td] = wr_BB.TouchBillboard(hp + handDir(pmo, h) * mTouchReach, touchR);
			if (id != 0 && id != mSheetHit) { mInCard[h] = id; mInCardTics[h] = 6; }
			else if (mInCardTics[h] > 0 && --mInCardTics[h] == 0) mInCard[h] = 0;

			if (mGestureCool > 0) continue;
			Vector3 toRing = trueDelta(mAnchor - hp);
			double dist = toRing.Length();
			if (dist < 1) continue;
			double toward = v dot (toRing / dist);
			// a hand cannot move 12 units (35 cm) in one tic: that is tracking lost and found, or
			// the view jumping, and it must not read as a pull or a throw
			if (v.Length() > 12.0) continue;
			if (cvBool("wr_debug", false) && (abs(toward) > 0.5 || level.maptime % 10 == 0))
				Console.Printf("RSQ Wheel hand %d: in card %d (touch %d, %.1f), toward ring %.2f u/tic, ring %.0f away, reach %.0f",
					h, mInCard[h], id, td, toward, dist, mTouchReach);

			double pull = cv("wr_pull_speed", 1.5);
			if (pull > 0 && mInCard[h] != 0 && -toward > pull)
			{
				int keep = mHovered;
				mHovered = mInCard[h];
				Class<Weapon> want = HoveredClass();
				if (want)
				{
					mPokeHand = h;
					commit(pmo);
					mGestureCool = 12;
					return;
				}
				mHovered = keep;
			}

			double thr = cv("wr_throw_speed", 2.6);
			// not while reaching for a card: a hand on its way to one points at it, so a throw
			// is a snap toward the ring with the hand's beam on no card at all
			int aimed = 0;
			if (thr > 0 && mInCard[h] == 0 && toward > thr && id == 0)
				[aimed, uv] = wr_BB.AimBillboard(hp, handDir(pmo, h), POINTER_RANGE);
			if (thr > 0 && mInCard[h] == 0 && toward > thr && id == 0 && aimed == 0)
			{
				if (fileAway(pmo, h)) { mGestureCool = 12; return; }
			}
		}
	}

	// The gun in that hand goes back on the ring; the hand takes its empty-hand weapon.
	private bool fileAway(PlayerPawn pmo, int h)
	{
		Weapon held = (h == 1) ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon;
		if (!held) return false;
		if (h == 1 && offhandBraced(pmo)) return false;   // a braced off hand takes nothing (offhandBraced)
		Weapon bare = null;
		// the off hand's own fist in a VR weapon set (BD22 VR-Reloaded's RSQ_Hands) first
		if (h == 1)
		{
			Name fcn = 'RSQ_Hands';        // a run-time lookup: null when that set is not loaded
			class<Inventory> fc = fcn;
			if (fc) bare = Weapon(pmo.FindInventory(fc));
		}
		if (!bare)
		{
			Array<Class<Weapon> > ones;
			slotWeapons(pmo, 1, ones);
			for (int i = 0; i < ones.Size() && !bare; i++)
			{
				let w = Weapon(pmo.FindInventory(ones[i]));
				if (!w || w == held) continue;
				if (w.bNoHandSwitch && w.bOffhandWeapon != (h == 1)) continue;
				bare = w;
			}
		}
		if (!bare || bare == held) return false;
		// the burst on the gun's own card, so you see where it went
		for (int i = 0; i < mTypes.Size() && i < mCardColor.Size(); i++)
		{
			if (mTypes[i] && held is mTypes[i])
			{
				sparks(cardPos(i), sparkColor(mCardColor[i]), 0.8);
				break;
			}
		}
		wr_Memory.Remember(held, h);   // a double tap brings it back
		equipInstantly(pmo, bare, h);
		feedback(Sound("wristrig/lock"), 0.6, 70);
		return true;
	}

	// RSQ: is this hand's beam on a card, or its fingertip in one?
	private bool handOnRing(PlayerPawn pmo, int hand, double touchR)
	{
		Vector3 o = handPos(pmo, hand), d = handDir(pmo, hand);
		int h; Vector2 uv;
		Vector3 ao, ad;
		[ao, ad] = ringRay(pmo, hand);   // the hand, not the laser
		[h, uv] = wr_BB.AimBillboard(ao, ad, POINTER_RANGE);
		if (h != 0) return true;
		if (touchR <= 0.0) return false;
		double td;
		[h, uv, td] = wr_BB.TouchBillboard(o + d * mTouchReach, touchR);
		return h != 0;
	}

	// Sound and haptics together, because they are one event.
	//
	// A menu you can only SEE is a menu you have to look at, and in VR looking at
	// your wrist is looking away from the thing shooting you. A tick in the
	// controller and a click in the ear both say "that registered" without
	// costing you the room.
	//
	// The rig has its own sounds rather than borrowing the engine's menu aliases.
	// menu/cursor and menu/choose are the flat beeps of whichever game is loaded
	// and they say "pause menu", which is the one thing this is not. See
	// sndinfo.txt.
	//
	// CHANF_UI keeps them out of the world: no falloff, no occlusion, and not a
	// noise in the level that a monster could be thought to have made.
	//
	// Haptics go to the POKE hand, which is the hand that did the thing. Buzzing
	// the hand wearing the cards when the other one selected would be feedback
	// arriving at the wrong wrist.
	// Takes a Sound, not a string. The conversion from a string LITERAL to a
	// Sound is done by the compiler; handing S_StartSound a runtime string
	// variable is a different question with a worse answer, and every call site
	// here knows its sound at compile time anyway.
	private void feedback(Sound snd, double amp, double ms)
	{
		if (cv("wr_sound", 1.0) > 0.0)
		{
			S_StartSound(snd, CHAN_VOICE, CHANF_UI, cv("wr_volume", 0.65), ATTN_NONE);
		}

		double gain = cv("wr_haptics", 1.0);
		if (amp > 0.0 && gain > 0.0)
		{
			// vr_enable_haptics is still checked engine-side, so someone who has
			// turned haptics off globally is not overridden by a mod cvar.
			wr_VR.VRHaptic(mPokeHand, amp * gain, ms);
		}
	}

	// The slot colour of whatever is under the pointer, or the ring's own idle
	// colour when nothing is.
	private color hoverColor() const
	{
		int card = cardIndexOf(mHovered);
		if (card >= 0 && card < mCardColor.Size()) return color(mCardColor[card]);   // RSQ GL

		// A fan card is still a card the beam is on. Without this the laser,
		// the dust in it, the sweep and the fog all snapped back to idle blue
		// the instant the pointer crossed from the ring into a fan -- the one
		// place the room's colour is doing the most work, because a fan is
		// where several near-identical weapons are being told apart.
		int sub = subIndexOf(mHovered);
		if (sub >= 0 && sub < mSubColor.Size()) return color(mSubColor[sub]);   // RSQ GL

		return COLOR_BEAM_IDLE;
	}

	// THE ROOM REACTS.
	//
	// Everything above this line dresses the CARDS. This dresses the space they
	// are in, which is where the remaining difference was: a ring that lights
	// the wall behind it reads as an object in the room, and a ring that does
	// not reads as a picture pasted over one.
	//
	// All three are SINGLE GLOBAL SLOTS with no getters, so this cannot read
	// what a co-loaded mod put there and politely put it back. What makes that
	// survivable is the engine's own contract for them -- "publish it each tic
	// while the light is on" -- so anything else using them is re-publishing
	// every tic too and recovers by itself the moment the rig lets go. It is
	// still someone else's slot, so every one of these is behind its own cvar.
	private void decor(PlayerPawn pmo, Vector3 org, Vector3 dir, double reach, bool onCard)
	{
		color tint = hoverColor();

		// The same arrival curve the cards ride, so the room and the ring agree
		// about when the rig has finished opening.
		double grow = growFactor();

		// THE ROOM'S OWN LIGHT RIPPLES.
		//
		// This one does not create light -- it modulates the glows a map
		// already has, per pixel, with separate phases for wall top, wall
		// bottom, floor and ceiling so a wave can climb a room rather than
		// pulsing it uniformly. Anchored at the ring, so the level appears to
		// react to the rig being open.
		//
		// Worth knowing before turning it on: in a map with NO glowing surfaces
		// it does exactly nothing. Its whole effect is a function of the level
		// you happen to be standing in, which is why it is off by default and
		// not a bug when it seems dead.
		double wave = cv("wr_wave", 0.0);
		if (wave > 0.0)
		{
			wr_FX.SetGlowWaveOrigin(mAnchor);
			wr_FX.SetGlowWave(cv("wr_wave_len", 120.0),
			                  cv("wr_wave_speed", 1.6),
			                  cv("wr_wave_sharp", 1.4), 1);
			wr_FX.SetGlowWaveDepth(wave, wave * 0.8, wave * 0.5, 0.15, 3.0);

			// Offset per channel so the wave CLIMBS instead of flashing the
			// whole room at once -- which is the entire difference between this
			// and a screen-wide brightness pulse.
			wr_FX.SetGlowWavePhase(0.0, 0.35, 0.7, 1.05);
			mWaveHeld = true;
		}
		else if (mWaveHeld)
		{
			wr_FX.SetGlowWave(0.0, 0.0, 0.0, 0);   // wavelength 0 = off
			mWaveHeld = false;
		}

		// THE LASER GETS AIR IN IT.
		//
		// The engine laser is still the pointer -- it does the hit maths and
		// terminates on the card. This is a raymarched cone laid along the same
		// ray, so the beam has dust drifting through it instead of being a line
		// with nothing between it and the wall.
		if (cv("wr_vbeam", 1.0) > 0.0)
		{
			// inner is the hot core, outer where it has faded to nothing;
			// falloff above 1 concentrates the light near the lens, which is
			// what stops a long beam looking like a strip light.
			wr_FX.SetVolumetricBeam(org, dir, tint,
				cv("wr_vbeam_inner", 1.2),
				cv("wr_vbeam_outer", 5.0),
				reach,
				cv("wr_vbeam_density", 0.55) * (onCard ? 1.35 : 1.0),
				2.2,
				cv("wr_vbeam_dust", 0.5), 0.035, 0.4, VOLBEAM_SLOT);
			mBeamHeld = true;
		}
		else if (mBeamHeld)
		{
			// Switched off with the rig still open. Every cvar here is live, so
			// each of these needs its own way back out.
			wr_FX.ClearVolumetricBeam(VOLBEAM_SLOT);
			mBeamHeld = false;
		}

		// A RING OF LIGHT WASHES THE ROOM WHEN IT OPENS.
		//
		// Mode 1 is a cylinder from the origin, tested per pixel against world
		// position on every surface -- so it crosses floor, wall and ceiling as
		// one unbroken line rather than lighting sectors. Nothing per-sector can
		// do that, and it is the reason this reads as the rig emitting rather
		// than as a screen effect.
		//
		// It runs once, on open, and gets out of the way.
		double sweepTics = cv("wr_sweep", 14.0);
		if (sweepTics > 0.0)
		{
			if (mOpenTics <= sweepTics)
			{
				double t = mOpenTics / sweepTics;

				wr_FX.SetSweepOrigin(1, pmo.Pos + (0, 0, pmo.height * 0.5), 1);
				wr_FX.SetSweepBand(0,
					t * cv("wr_sweep_reach", 340.0),   // radius, outward
					18.0 + t * 40.0,                   // thickness, spreading
					0.55,
					tint,
					(1.0 - t) * (1.0 - t) * cv("wr_sweep_bright", 1.4));
				mSweepHeld = true;
			}
			else if (mSweepHeld)
			{
				// Let go the tic after it finishes rather than holding a dead
				// band at zero intensity for as long as the rig is up.
				wr_FX.ClearSweep();
				mSweepHeld = false;
			}
		}
		else if (mSweepHeld)
		{
			wr_FX.ClearSweep();
			mSweepHeld = false;
		}

		// A MARK ON THE FLOOR UNDER YOU.
		//
		// One shape slot, repeated radially. SetShapeRepeat FOLDS THE
		// COORDINATE rather than drawing N copies -- the engine's own note says
		// eight and eight hundred cost the same -- so a full ring of marks is
		// one shape's worth of work. It spins, and its seam splits each mark
		// down the middle as the rig arrives, which is what ties the floor to
		// the cards instead of just decorating under them.
		double floorSize = cv("wr_floor", 0.0);
		if (floorSize > 0.0)
		{
			if (mShapeSlot < 0)
			{
				mShapeSlot = wr_FX.AddShape(
					int(cv("wr_floor_kind", 5.0)),   // 5 = cross
					0,                                // floors only
					pmo.Pos.X, pmo.Pos.Y, pmo.floorz,
					floorSize, 0.0, cv("wr_floor_thick", 0.18),
					tint, cv("wr_floor_bright", 1.2), 0.0);
			}

			if (mShapeSlot >= 0)
			{
				wr_FX.MoveShape(mShapeSlot, pmo.Pos.X, pmo.Pos.Y, pmo.floorz);
				wr_FX.SetShapeRepeat(mShapeSlot, 1,
					cv("wr_floor_count", 8.0),
					cv("wr_floor_space", 46.0),
					cv("wr_floor_spin", 14.0));

				// Splits open as the ring does, then holds. seamRate 0 keeps
				// the caller owning the animation, same as everything else here.
				wr_FX.SetShapeMotion(mShapeSlot, grow * cv("wr_floor_seam", 0.5), 0.0, 0.0);
			}
		}
		else if (mShapeSlot >= 0)
		{
			wr_FX.RemoveShape(mShapeSlot);
			mShapeSlot = -1;
		}

		// MIST THE CARDS SIT IN, off by default.
		//
		// ON THE OVERRIDE SLAB (engine SetFogSlabOverride), not the standing one:
		// it draws over a map's or RS_Fog's fog while the rig is open and gives
		// theirs back untouched when cleared -- the standing slab used to be
		// taken outright and wiped on close. Still off by default.
		double fog = cv("wr_fog", 0.0);
		if (fog > 0.0)
		{
			wr_FX.SetFogSlabOverride(mAnchor.Z + cv("wr_fog_rise", 6.0), fog, 0.6,
			                 cv("wr_fog_scatter", 0.8), tint);
			mFogHeld = true;
		}
		else if (mFogHeld)
		{
			wr_FX.ClearFogSlabOverride();
			mFogHeld = false;
		}
	}

	// Hands back only what was actually TAKEN.
	//
	// The first version cleared all three unconditionally, which is wrong in a
	// specific and rude way: with wr_sweep off, the rig never touches the sweep
	// slot, and clearing it on close would delete a co-loaded mod's sweep that
	// this had nothing to do with. There is no getter to check with, so the
	// flags are the only record of what is ours.
	private void releaseDecor()
	{
		if (mBeamHeld)  { wr_FX.ClearVolumetricBeam(VOLBEAM_SLOT); mBeamHeld = false; }
		if (mSweepHeld) { wr_FX.ClearSweep();          mSweepHeld = false; }
		if (mFogHeld)   { wr_FX.ClearFogSlabOverride();        mFogHeld = false; }

		// RemoveShape, not ClearShapes: ours is one slot out of a shared pool
		// and clearing the pool would take everyone else's with it.
		if (mShapeSlot >= 0) { wr_FX.RemoveShape(mShapeSlot); mShapeSlot = -1; }
		if (mLight != null)  { mLight.Destroy(); mLight = null; }
		mLightGrace = 0;
		clearCardModels();
		if (mWaveHeld)  { wr_FX.SetGlowWave(0.0, 0.0, 0.0, 0); mWaveHeld = false; }
	}

	// Which payload the ammo bezel is drawn with.
	//
	//   0  BB_SEGMENT -- dark bed, glowing segments. An LED.
	//   1  BB_SEGLCD  -- lit plate with the characters punched out dark. An LCD.
	//   2  BB_WG13    -- GITD's lozenge badge, digits knocked out of the plate.
	//
	// Pick by which reads better against the room rather than by which is more
	// correct: LED wins in the dark, LCD wins against a bright wall.
	private static int readoutKind()
	{
		switch (int(cv("wr_readout", 0.0)))
		{
			case 1:  return wr_BB.BB_SEGLCD;
			case 2:  return wr_BB.BB_WG13;
			default: return wr_BB.BB_SEGMENT;
		}
	}

	// WG13 is DIGITS ONLY -- it takes its number in `data`, not as text -- and
	// it wants a lozenge, not a circle. The original's rule is halfH 46 with
	// halfW = halfH * (0.60 + digits * 0.42); this is that ratio, so a
	// three-digit count gets a wider badge than a one-digit one instead of both
	// being stretched into the same box.
	private static double readoutAspect(string text)
	{
		int chars = max(text.Length(), 1);

		if (readoutKind() == wr_BB.BB_WG13)
		{
			// DIGITS ONLY, and now actually counted that way.
			//
			// The comment below has always said the separator is not counted, and
			// nothing ever stripped it. BB_WG13 reads its number out of `data` and
			// never renders `text` at all, but the WIDTH came from the full string
			// -- so ammoText's "8|112" measured six characters and saturated the
			// 0.90 ceiling, giving a magazine weapon a badge nearly edge to edge
			// with one small digit floating in it, next to a card showing the same
			// count at 0.54. Audit finding #29.
			int digits = 0;
			for (int i = 0; i < int(text.Length()); ++i)
			{
				int c = text.ByteAt(i);
				if (c >= 48 && c <= 57) ++digits;
				else break;   // the badge shows the FIRST number only
			}
			if (digits < 1) digits = 1;
			chars = digits;

			// The lozenge's own rule, and it takes DIGITS -- a badge showing a
			// separator is not a case it has, so the separator is not counted.
			//
			// Capped for the same reason the segment branch below is: nothing
			// here bounded it against a long reserve count, and the plate's
			// corners are rounded, so a box sized to the FULL rectangle bleeds
			// past the actual visible edge before it ever reaches 100%. No
			// floor needed -- the formula's own minimum, at a single digit,
			// never comes close to this ceiling.
			return min(AMMO_H_FRAC * CARD_STRETCH * (0.60 + chars * 0.42) * 2.0, 0.90);
		}

		// The segment payload fits its glyphs to the quad, so a longer string
		// in a fixed box just gets thinner letters. Widening with the text keeps
		// "148|12" as legible as "24" instead of squeezing it.
		//
		// Ceiling is 0.90, not the box's own full width: the plate's corners
		// are rounded (wr_plate_radius), so a readout sized to the flat
		// rectangle's edge draws past the plate's actual visible surface --
		// this is what "glyphs extend off the card" turned out to be.
		return clamp(AMMO_W_FRAC * (0.55 + chars * 0.22), AMMO_W_FRAC, 0.90);
	}

	// Which hand, if any, already has this weapon.
	//
	//   0  nobody
	//   1  this hand -- taking it changes nothing
	//   2  the other hand -- taking it swaps, or finds a free clone
	//
	// Informational ONLY. The card stays fully selectable in both cases: the
	// whole point of the swap and the _2 lookup is that picking your other
	// hand's gun is a reasonable thing to ask for, and a marker that greyed it
	// out would be undoing that.
	static bool sameCard(Class<Weapon> held, Class<Weapon> card)
	{
		if (held == card) return true;
		if (isFistClass(card) && isFistClass(held)) return true;
		return cardOf(held) == cardOf(card);
	}

	private int heldWhere(Class<Weapon> type) const
	{
		if (type == null) return 0;

		let mine  = (mRigHand == 1) ? players[consoleplayer].OffhandWeapon
		                            : players[consoleplayer].ReadyWeapon;
		let other = otherHandWeapon();

		// RSQ: an off-hand version marks its gun's card, any fist the fist's card (one card each, resolvePick)
		if (mine  != null && sameCard(mine.GetClass(), type))  return 1;
		if (other != null && sameCard(other.GetClass(), type)) return 2;
		return 0;
	}

	// What colour the burst comes out.
	//
	//   0  the slot's colour -- the burst names what you just took
	//   1  white hot
	//   2  rainbow, cycling per particle
	//
	// Rainbow is not the default because the slot colour is doing a JOB: it is
	// the same hue as the card, the accent and the beam, so the burst confirms
	// which one you hit. Rainbow is prettier and says nothing. Both are worth
	// having and only one of them is information.
	// Takes the hue, not an index into one particular array. It used to take a
	// ring index, which a fan card cannot supply: a sub-index of 2 IS a valid
	// ring index of 2, so passing one in would have silently burst in some
	// unrelated ring card's colour rather than failing where it could be seen.
	private color sparkColor(color hue)
	{
		int mode = int(cv("wr_spark_color", 0.0));

		if (mode == 1) return 0xFFF0D8;
		if (mode == 2) return 0;              // per-particle, see sparks()

		return hue;
	}

	// Full-saturation hue by index, for the rainbow mode. Six linear ramps
	// rather than a proper HSV conversion -- the endpoints are the only thing
	// the eye reads at this size and this is a fraction of the arithmetic.
	private static color hueOf(int i, int n)
	{
		double h = 6.0 * (double(i % max(n, 1)) / max(n, 1));
		int seg = int(h);
		int t = int((h - seg) * 255.0);

		switch (seg)
		{
			case 0:  return color(255, 255, t, 0);
			case 1:  return color(255, 255 - t, 255, 0);
			case 2:  return color(255, 0, 255, t);
			case 3:  return color(255, 0, 255 - t, 255);
			case 4:  return color(255, t, 0, 255);
			default: return color(255, 255, 0, 255 - t);
		}
	}

	// A burst off the card you just took, in that slot's colour.
	//
	// Thrown along the card's own outward bearing rather than sprayed evenly, so
	// it reads as the card breaking apart in the direction it was sitting rather
	// than as a firework going off in mid-air. Gravity on, so they fall.
	private void sparks(Vector3 at, color tint, double amount)
	{
		int count = int(clamp(cv("wr_sparks", 18.0) * amount, 0.0, 200.0));
		if (count <= 0) return;

		double spread = cv("wr_sparks_speed", 1.4);

		for (int i = 0; i < count; ++i)
		{
			FSpawnParticleParams p;

			// A zero tint is the rainbow flag from sparkColor -- no colour is a
			// value nothing legitimately wants, so it costs no extra argument.
			p.color1     = (tint == 0) ? hueOf(i, count) : tint;
			p.style      = STYLE_Add;
			p.lifetime   = 18 + (i * 7) % 22;
			p.size       = 1.6 + (i % 5) * 0.5;
			p.sizestep   = -0.06;
			p.pos        = at;

			// No Math.Random here -- the rig runs in the playsim and a
			// client-side visual must not touch the shared RNG, or two machines
			// disagree about the game state over a spark.
			double a = i * 137.508;                 // golden angle, so no clumps
			double r = 0.35 + (i % 7) * 0.14;

			p.vel = (cos(a) * r, sin(a) * r, 0.55 + (i % 4) * 0.22) * spread;
			p.accel = (0, 0, -0.06);

			p.startalpha = 1.0;
			p.fadestep   = -1.0;                     // engine picks from lifetime

			level.SpawnParticle(p);
		}
	}

	// A REAL MODEL AT EACH CARD.
	//
	// MODELDEF binds a model to a CLASS -- `Model Vanilla_BFG9000 { ... }` --
	// so there is no way to hand a generic carrier somebody else's model. That
	// is the same wall the hand model hit. The way through it is not to copy
	// anything: spawn the weapon's OWN class and the engine resolves its model
	// by itself, which means this works for any model-based weapon set rather
	// than a list of ones we knew about.
	//
	// A billboard cannot do this at all. There is no model payload -- a
	// billboard is a quad -- and rendering a model into a card via a camera
	// texture costs a full RenderViewpoint per card per frame, doubled again for
	// stereo. A real actor costs one model draw and, unlike a picture of a gun
	// on a flat card, it has actual stereo depth and catches the card light.
	//
	// DEFANGED ON SPAWN, and every one of these matters:
	//   bSpecial off   -- an Inventory actor in the world is picked up on touch,
	//                     and a display prop that vanishes into your backpack
	//                     when you reach for its card is worse than no prop.
	//   NOBLOCKMAP     -- never enters the blockmap, so nothing can collide with
	//                     it or even test against it.
	//   NOGRAVITY      -- it hangs where layout() puts it.
	//   NOTONAUTOMAP   -- eight guns should not appear on the map.
	//
	// NOT +NOINTERACTION, and that was a bug. It stops the actor THINKING, and a
	// weapon set is entitled to make its pickup appearance a decision rather
	// than a sprite. VanillaVRPlus does exactly that:
	//
	//     Spawn:
	//         TNT1 A 0 A_JumpIf(GetCVAR("evw_pickupmodel")==1, "Spawn.Model")
	//         BFUG A 1
	//
	// A frozen actor never runs that jump, so it sat on a zero-duration TNT1
	// forever and drew nothing at all. Letting it tick is also just the honest
	// general answer: whatever a weapon set does for its own world pickup is
	// what its card should show, and that is a state machine, not a lookup.
	//
	// Degrades honestly: a weapon with no MODELDEF entry shows its pickup
	// SPRITE in the world instead, which still has depth and still beats a flat
	// icon.
	private void spawnCardModels(PlayerPawn pmo)
	{
		// Weapons only. An inventory item has no HUD model worth standing on
		// a card, and a model-page card is a NAME -- spawning the same gun
		// once per shelf row would be a dozen copies of one mesh.
		if (mPage != PAGE_WEAPONS) return;

		clearCardModels();
		if (mDisc) return;   // RSQ DISC: pictures, and one model in the lit wedge (dTickProp)

		if (!cvBool("wr_models", true)) return;

		double sc = cv("wr_model_scale", 0.16);

		for (int i = 0; i < mTypes.Size(); ++i)
		{
			// RSQ GROUP BY SLOT: the BACK card has no gun to stand on it
			if (roleOf(i) == ROLE_BACK || roleOf(i) == ROLE_MORE) { pushCardModel(null, 1.0, 0, 0, 0); continue; }
			if (multiplayer) { pushCardModel(null, 1.0, 0, 0, 0); continue; }     // a gun set out on one machine only is a split (wr_shared.zs): its picture stands
			// RSQ: a card with the Wheel's own icon (ownIconOf) has no pickup to show: the saber, the shield saw, the whip
			// and the fist (and the gloves) show their own pack's mesh instead (spawnOwnProp, owner 11-11); the icon
			// stays when that pack is not loaded or the card has no prop (the flare, the torch, the Force hand)
			if (ownIconOf(mTypes[i]).IsValid()) { if (!spawnOwnProp(mTypes[i], pmo)) pushCardModel(null, 1.0, 0, 0, 0); continue; }
			// RSQ ITEMS: an item is spawned only when its voxel can be shown, and never counts toward the map's items
			bool isItem = !(mTypes[i] is 'Weapon');
			if (isItem && !itemMeasured(mTypes[i])) { pushCardModel(null, 1.0, 0, 0, 0); continue; }
			let a = Actor.Spawn(artClass(mTypes[i]), pmo.Pos, NO_REPLACE);   // RSQ: an off-hand copy shows its gun (artClass)
			if (a == null) { pushCardModel(null, 1.0, 0, 0, 0); continue; }
			if (isItem) { a.ClearCounters(); a.bFloatBob = false; }

			// bSpecial is the one that matters: an Inventory actor in the world
			// is picked up on touch, and a prop that vanishes into your backpack
			// when you reach for its card is worse than no prop.
			a.bSpecial      = false;
			a.bNoGravity    = true;
			a.bNoTonAutomap = true;
			a.Vel           = (0, 0, 0);

			// NOT a.bNoBlockmap = true. That field is only writable from inside
			// Actor, because changing it has to unlink the actor from the world
			// and link it back -- setting it from outside would leave the
			// blockmap holding a stale entry. A_ChangeLinkFlags is the mechanism
			// that does both halves.
			//
			// Once it is out of the blockmap nothing can collide with it or even
			// test against it, which is why the thru-actors and no-trigger flags
			// that were here as well are gone: they were guarding against
			// contact that can no longer happen.
			a.A_ChangeLinkFlags(1);

			a.Scale = (sc, sc);
			a.SetStateLabel('Spawn');

			// RSQ: INSIDE THE CARD OR NOT AT ALL (the owner: "must live inside that size of card").
			// The pickup's voxel is measured from its own VOXELDEF scale and KVX size
			// (wr_q_vox.zs) and fitted to the card's width and height; a pickup with no voxel to
			// measure (a sprite, or a model whose size script cannot read) keeps the flat icon.
			double fit = 0;
			TextureID t; bool fl; Vector2 ss;
			if (a.CurState) [t, fl, ss] = a.CurState.GetSpriteTexture(0);
			if (t.IsValid())
			{
				Vector2 vs = wr_VoxSize.Size(TexMan.GetName(t));
				if (vs.x > 0 && vs.y > 0)
					fit = min(panelWNow() * 0.70 / vs.x, panelHNow() * 0.55 / vs.y);
			}
			if (cvBool("wr_debug", false))
				Console.Printf("RSQ Wheel card %s: frame %s voxel %s fit %.3f", a.GetClassName(), t.IsValid() ? TexMan.GetName(t) : "-",
					fit > 0 ? "measured" : "none", fit);
			if (fit <= 0) { a.Destroy(); pushCardModel(null, 1.0, 0, 0, 0); continue; }

			// a voxel stands on its origin, so it drops by half its height to sit centred
			Vector2 vsz = wr_VoxSize.Size(TexMan.GetName(t));
			pushCardModel(a, fit, vsz.y * 0.5, 0, 0);
		}
	}

	private void pushCardModel(Actor a, double fit, double drop, double cx, double cy)
	{
		mModels.Push(a);
		mModelFit.Push(fit);
		mModelDrop.Push(drop);
		mModelCX.Push(cx);
		mModelCY.Push(cy);
	}

	// THE SERIES' OWN HAND WEAPONS ON THE 3D MODEL CARDS (owner 11-11: "the wheel shows no 3d models for saber, shield,
	// whip, or fist. if we set it to 3d model it should show our colored fbx fist"). Their cards wear the Wheel's own
	// icons (ownIconOf), and they have no pickup voxel for wr_VoxSize to measure, so until now the card kept the flat
	// icon. Each now stands its own pack's world mesh, spawned BY NAME from that pack's own class, so its own MODELDEF
	// block draws it (nothing of theirs is copied here):
	//   saber   UBQS_HipSaber, UBSP N    RSQ Saber's saber at the hip (MODELDEF.hip): UBQS_Saber's own pickup block,
	//                                    blades in, the frame the Rig wears
	//   shield  SSQ_Prop, SSQP A         RSQ ShieldSaw's world shield (on your back, and others' view of your hand), closed
	//   whip    RSQWP_Stowed, RSWP A     RSQ Whip's coiled whip (the Rig's whip holster)
	//   fist    RSQ_Glove, RMHF A        RSQ Melee's FBX hand, its fist frame, wearing BD22 VR's Hand Skin Tone
	//                                    (rsq_hand_tone, BD22 VR's own pre-tinted textures by path) exactly as Melee's
	//                                    RSQML_HandLook.Tone puts it on the held hand (A_ChangeModel's skin on slot 0;
	//                                    none in multiplayer, as there); RMHG A, the boxing glove, while the gloves are
	//                                    worn (Melee's RSQML_HandLook.Gloved: Slappers Only or Boxing Gloves on).
	//                                    The fist card and the gloves' card both show it: either draws this hand.
	// A pack not loaded (its class not found) leaves the card its icon.
	// THE SIZES ARE MEASURED, not guessed: ZScript cannot read an MD3, so tools/measure_card_props.py reads each block's
	// Scale and Offset and its mesh frame, as the engine's world path places them, and wr_CardProp holds its numbers.
	private bool spawnOwnProp(Class<Actor> c, PlayerPawn pmo)
	{
		if (pmo == null) return false;
		if (mOwnBase.Size() < OWN_N) ownBases(mOwnBase);
		String lump = ownLump(c, mOwnBase);
		int row = -1;
		if (lump == "WRISABER") row = wr_CardProp.SABER;
		else if (lump == "WRISSAW") row = wr_CardProp.SHIELD;
		else if (lump == "WRIWHIP") row = wr_CardProp.WHIP;
		else if (lump == "WRIFIST" || lump == "WRIGLOVE")
			row = (cvBool("rsqml_slappers", false) || cvBool("rsqml_boxing", false)) ? wr_CardProp.GLOVE : wr_CardProp.FBXFIST;
		if (row < 0) return false;
		let pc = clsNamed(wr_CardProp.ClassOf(row));
		if (pc == null) return false;
		let a = Actor.Spawn(pc, pmo.Pos, NO_REPLACE);
		if (a == null) return false;
		// defanged as a pickup is (the glove is a Weapon; the other three are NOINTERACTION props already)
		a.bSpecial      = false;
		a.bNoGravity    = true;
		a.bNoTonAutomap = true;
		a.Vel           = (0, 0, 0);
		a.A_ChangeLinkFlags(1);
		// the frame its MODELDEF block draws: set here, held (tics -1); each class's Spawn state is a -1 frame already,
		// the glove's a TNT1 one (its looks are Ready states, MODELDEF.txt), so its sprite is chosen here
		a.sprite = Actor.GetSpriteIndex(wr_CardProp.SpriteOf(row));
		a.frame  = wr_CardProp.FrameOf(row);
		a.tics   = -1;
		if (row == wr_CardProp.FBXFIST && !multiplayer)
		{
			let tc = RSQWR_CvKeep.Find("rsq_hand_tone");   // the local value (cv's note on QZD 17.3's per-player copies)
			int tone = tc ? clamp(tc.GetInt(), 0, 17) : 0;
			if (tone > 0 && Wads.CheckNumForFullName(String.Format("models/rsq/fbx/tones/fbx_hand_t%02d.png", tone)) >= 0)
				a.A_ChangeModel('None', 0, "", 'None', 0, "models/rsq/fbx/tones/", Name(String.Format("fbx_hand_t%02d.png", tone)));
		}
		double sc = cv("wr_model_scale", 0.16);
		a.Scale = (sc, sc);
		// fitted inside the card as the voxels are; the mesh's own height is squashed by the pixel stretch, its Offset not
		double ps = level.pixelstretch > 0 ? level.pixelstretch : 1.2;
		double propH = wr_CardProp.Height(row) / ps;
		double fit = min(panelWNow() * 0.70 / wr_CardProp.Across(row), panelHNow() * 0.55 / propH);
		double cz = wr_CardProp.MeshZ(row) / ps + wr_CardProp.OffZ(row);
		if (cvBool("wr_debug", false))
			Console.Printf("RSQ Wheel card %s: prop %s %s %d, fit %.3f, center %.2f %.2f %.2f", c.GetClassName(), a.GetClassName(),
				wr_CardProp.SpriteOf(row), a.frame, fit, wr_CardProp.CX(row), wr_CardProp.CY(row), cz);
		pushCardModel(a, fit, cz, wr_CardProp.CX(row), wr_CardProp.CY(row));
		return true;
	}

	private void clearCardModels()
	{
		for (int i = 0; i < mModels.Size(); ++i)
		{
			if (mModels[i] != null) mModels[i].Destroy();
		}
		mModels.Clear();
		mModelFit.Clear();
		mModelDrop.Clear();
		mModelCX.Clear();
		mModelCY.Clear();
	}

	// Guarded so a zero handle is a no-op rather than a call into nothing --
	// half these billboards are optional and the caller should not have to know
	// which ones this time.
	private void fade(int id, double alpha)
	{
		if (id != 0) wr_BB.SetBillboardAlpha(id, alpha);
	}

	// Reassembles a card's position from the three arrays it has to live in.
	// Bounds-checked because every caller is already asking "is there a card
	// there", and returning a zero vector is a visible wrong answer rather than
	// an abort.
	private Vector3 cardPos(int i) const
	{
		if (i < 0 || i >= mCardX.Size()) return (0, 0, 0);
		return (mCardX[i], mCardY[i], mCardZ[i]);
	}

	// cardPos()'s sub-card counterpart.
	private Vector3 subPos(int i) const
	{
		if (i < 0 || i >= mSubX.Size()) return (0, 0, 0);
		return (mSubX[i], mSubY[i], mSubZ[i]);
	}

	// ONE LIGHT, ON THE CARD YOU ARE POINTING AT.
	//
	// Not one per card, and that is the optimisation that matters: dynamic
	// lights cost per light per surface they touch, so eight of them sitting in
	// a ring a metre from your face is eight overlapping volumes lighting the
	// same wall. Only one card is ever the answer to "which", so only one card
	// needs to say so.
	//
	// The colour is the slot's, so the light, the card, the beam and the burst
	// all agree -- and the radius breathes on the same pulse the card does, so
	// the room brightens and settles with it rather than being a lamp that
	// switched on.
	private void cardLight(PlayerPawn pmo)
	{
		bool want = cv("wr_light", 1.0) > 0.0;
		bool resolved = mHovered != 0;

		// WHERE, AND WHAT COLOUR -- resolved up front from EITHER index space,
		// because the light does not care which of the two a card came from.
		// This used to ask the ring only and switch the room light off outright
		// on a fan card, so unfolding a slot and moving one step darkened the
		// room: the exact opposite of what a fan needs, since telling four
		// near-identical weapons apart is what the light is for.
		Vector3 here = mLightLastPos;
		color lightHue = mLightLastHue;

		if (resolved)
		{
			int card = cardIndexOf(mHovered);
			if (card >= 0 && card < mCardX.Size() && card < mCardColor.Size())
			{
				here = cardPos(card);
				lightHue = color(mCardColor[card]);   // RSQ GL
			}
			else
			{
				int sub = subIndexOf(mHovered);
				if (sub >= 0 && sub < mSubX.Size() && sub < mSubColor.Size())
				{
					here = subPos(sub);
					lightHue = color(mSubColor[sub]);   // RSQ GL
				}
				else resolved = false;
			}
		}

		// GRACED, NOT INSTANT. The gap between two cards is empty space on
		// purpose -- see wr_touch's own note on generous hit-testing -- and the
		// laser crosses it on every single sweep from one card to its neighbour.
		// Treating that crossing as "nothing hovered" destroyed the light and
		// spawned a fresh one on arrival, which is a visible off-then-on for
		// every card-to-card move: the ring never goes dark on purpose, so a
		// light doing it on its own reads as broken. A few graced tics let the
		// light sit at its last known spot through a gap and glide onward the
		// moment a real card answers, rather than blinking each time. Long
		// enough to bridge a gap, short enough that actually looking away still
		// reads as immediate.
		if (!resolved)
		{
			if (mLight == null) want = false;
			else if (++mLightGrace >= int(cv("wr_light_grace", 3.0))) want = false;
		}
		else
		{
			mLightGrace = 0;
			mLightLastPos = here;
			mLightLastHue = lightHue;
		}

		if (!want)
		{
			if (mLight != null) { mLight.Destroy(); mLight = null; }
			mLightGrace = 0;
			return;
		}

		if (mLight == null)
		{
			// Through a local, not straight from the getter: SetOrigin and Spawn
			// want a modifiable value, and a function's return is not one.
			Vector3 lp = here;
			if (multiplayer && RSQWR_FakeLights.On()) return;      // (a fake light is an actor of the world)
			mLight = wr_Shared.Make("WR_CardLight", lp);
			if (mLight == null) return;
		}

		mLight.SetOrigin(here, true);

		// RSQ (2026-11-02): steady -- the lit patch of room no longer swells and shrinks with the hover.
		int r1 = int(cv("wr_light_size", 44.0));

		// Re-attached under the same id every tic, which is how the colour and
		// radius change at all -- A_AttachLight replaces a light with a matching
		// id rather than stacking a second one on top.
		RSQWR_FakeLights.Attach(mLight, 'wrcard', DynamicLight.PointLight,
			lightHue, r1, int(r1 * 0.35),
			DynamicLight.LF_ATTENUATE);
	}


	private void updateHover(int hit)
	{
		// SUBCARDS GET A GRACE PERIOD MAIN CARDS DO NOT NEED.
		//
		// A fan packs several cards into whatever room a busy ring can spare,
		// so landing exactly on one is a much finer aim than picking between
		// nine cards a hand's width apart on the ring proper. "Pointing at
		// nothing" was already free -- the block below never treated hit==0
		// as leaving -- but the ring's OTHER cards are not empty space, and a
		// laser that wobbles a millimetre past the fan's edge used to collapse
		// it on the very first tic, which punished exactly the imprecision a
		// fan is most likely to suffer from.
		//
		// Runs every tic regardless of which branch below fires, because a
		// wobble that settles into a genuine dwell on the wrong card (hit ==
		// mHovered, the early-return branch) has to keep counting too, not
		// just the tic the laser first arrived there.
		if (mExpanded >= 0 && hit != 0 && !belongsToExpansion(hit) && webNode(hit) < 0)   // RSQ: the web is not another card
		{
			if (++mCollapseGrace >= int(cv("wr_subcards_grace", 6.0)))
			{
				collapseSlot();
				mCollapseGrace = 0;
			}
		}
		else
		{
			mCollapseGrace = 0;
		}

		// Dwell, not instant. Sweeping across a row on the way somewhere else
		// would otherwise open and shut four fans in a third of a second.
		if (hit == mHovered)
		{
			if (mHovered == 0) return;

			// A HAND STILL ON A CARD IS STILL DECIDING -- reset the fold-away
			// clock every tic it stays there, not only on the tic it arrives.
			//
			// The only other reset lives below the `hit == mHovered` early return,
			// so it fires when the hovered id CHANGES and never again while it
			// stays the same. Holding one card therefore gave exactly wr_locktics
			// -- four seconds -- from the moment you landed on it, then faded and
			// closed mid-decision. A 28-row DOOM Infinite sheet cannot be read in
			// four seconds, so the only way to finish reading one was to jiggle
			// the pointer off the card and back on to restart the clock.
			//
			// Both this file's own comment and CVARINFO describe continuous-hover
			// behaviour ("Hovering a card resets it"). This is the line that makes
			// that true. Audit finding #19.
			mLockTics = int(cv("wr_locktics", 140.0));

			++mHoverTics;
			++mDwellTics;

			// The constellation's own clock -- only ever ticks while an
			// expansion is actually open, which is exactly when its lines
			// need to know how far along they are.

			// Nothing to unfold when every weapon already has its own card --
			// the fan would be a duplicate of cards already on the ring.
			//
			// mFansEnabled, not a live cv() read: whether fans are enabled is
			// a fact about the cards THIS ring was built with, decided once
			// in gatherWeapons(). Re-reading wr_subcards_max here would let a
			// slider drag mid-hover flip a ring that already committed to
			// being flat into trying to expand a card that has nowhere to
			// expand FROM -- every one of its siblings is already its own
			// card on the ring, not folded behind this one.
			if (mDwellTics == DWELL_TO_EXPAND && !belongsToExpansion(hit)
			    && (mFansEnabled || nadeFan(hit)) && webNode(hit) < 0)   // RSQ: resting on the holster web opens no fan
			{
				let pmo = players[consoleplayer].mo;
				if (pmo != null)
				{
					int before = mSubIds.Size();
					expandSlot(pmo, cardIndexOf(hit));
					// Only if a fan actually opened. A one-weapon slot does not
					// expand, and announcing an event that did not happen is
					// worse than silence.
					if (mSubIds.Size() > before) feedback(Sound("wristrig/tick"), 0.30, 45);
				}
			}
			return;
		}

		// Pointing at NOTHING does not close the fan.
		//
		// This is what made the subcards unreachable: between the parent card and
		// its fan there is empty space, so travelling from one to the other put
		// hit at 0 for a few tics -- and treating 0 as "left the fan" collapsed it
		// before you ever arrived. Only landing on some OTHER card counts as
		// leaving, and even that is graced now -- see the top of this function.
		// Getting bored is handled by the lock timer, which is already the
		// thing that closes a rig you have stopped using.
		mDwellTics = 0;

		// Recolour the PLATE, not the thing that was hit -- the hit quad is
		// invisible, so tinting it changes nothing anyone can see. Subcards are
		// their own visible billboard and recolour directly.
		tintCard(mHovered, false);
		tintCard(hit, true);
		glHoverChanged(cardIndexOf(hit));   // RSQ GL: halo, mark and ring halo take the new card's colour

		// Landing on a card, not leaving one. Firing on the way OUT as well would
		// double every crossing, and sweeping the ring would sound like a zip.
		// RSQ: EACH GUN HAS ITS OWN WEIGHT IN THE HAND. The tick on landing is shaped by the gun
		// under it -- a light short tick on a pistol, a long heavy one on a BFG -- so the ring
		// can be learned by feel. Weight is the slot (1 light .. 9 heavy), the one size measure
		// every weapon set shares. wr_weight_feel 0 gives every card REMA's one tick. The shape only
		// reaches the hand through the quake rumble (vr_quake_haptic_level > 0); at 0 wr_VR.VRHaptic
		// sends the engine's flat LineAttack pulse, the same for every card.
		if (hit != 0)
		{
			double amp = 0.22, ms = 30;
			double wf = cv("wr_weight_feel", 1.0);
			mHovered = hit;
			let hw = HoveredWeapon(players[consoleplayer].mo);
			if (wf > 0 && hw)
			{
				double k = clamp((slotOf(hw) - 1) / 8.0, 0.0, 1.0);
				amp = 0.14 + 0.40 * k * wf;
				ms  = 18 + 50 * k * wf;
			}
			feedback(Sound("wristrig/move"), amp, ms);
		}

		mHovered   = hit;
		mHoverTics = 0;
		if (hit != 0)
		{
			mLockTics = int(cv("wr_locktics", 140));
			if (mLockTics <= 0) mLockTics = 140;
			mWarnedThisOpen = false;
		}
	}

	// Straight into the hand, no lower and no raise.
	//
	// MoveWeaponToHand is the correct engine call and it is NOT usable here: it
	// ends in DropWeapon, which starts the deselect animation, so the gun you
	// asked for arrives half a second after you asked. In a menu you have
	// already spent time in, that reads as the pick not registering.
	//
	// So this does what BringUpWeapon does minus the raise -- sets the hand's
	// weapon and puts its psprite straight into the ready state. The two things
	// MoveWeaponToHand does that actually matter are kept: the hand flag is
	// mirrored onto the sister weapon, or a powered-up Tome variant ends up
	// pointing at the wrong hand; and bNoHandSwitch is honoured rather than
	// quietly overridden.
	// RSQ: returns false when nothing was equipped.
	// A GUN OF OURS, that is known to be fine when it is simply there in the hand: Doom's own, the series', the weapon sets' (Forge 2's make every gun from one abstract class, <SET>_Gun),
	// and Brutal Doom's while BD22 VR Reloaded is loaded, which answers for them. Everything else is somebody else's mod (owner 2026-12-28, the wheel in every game of RS Engine: "the wheel joins
	// only if ready"; Mega Man, Quake Champions, Hideous Destructor): its guns are switched its own way, and its next and previous weapon are left alone.
	static bool oursGun(Weapon w)
	{
		if (!w) return true;
		if (setGun(w) || offSvc() || setAsk(w, "wheel.rounds") > 0 || setAsk(w, "wheel") > 0) return true;
		static const string OWN[] = { "Fist", "Chainsaw", "Pistol", "Shotgun", "SuperShotgun", "Chaingun", "RocketLauncher", "PlasmaRifle", "BFG9000" };
		string n = w.GetClassName();
		for (int i = 0; i < OWN.Size(); ++i) if (n ~== OWN[i]) return true;
		if (n.Left(3) ~== "RSQ" || n.Left(4) ~== "SSQ_") return true;
		for (Class<Object> c = w.GetClass().GetParentClass(); c && c != 'Weapon'; c = c.GetParentClass())
		{
			string p = c.GetClassName();
			int at = int(p.Length()) - 4;
			if (at > 0 && p.Mid(at) ~== "_Gun" && c.isAbstract()) return true;
		}
		return false;
	}
	// Its own way: the engine lowers what that hand holds and raises this one, through the mod's own states. Not for a gun that changes hands: that is two guns at once, and there is one place to
	// say what comes next. False: it was not done
	private bool equipItsWay(PlayerPawn pmo, Weapon weap, int hand)
	{
		let player = pmo.player;
		if (oursGun(weap) || player.PendingWeapon != WP_NOCHANGE) return false;
		if ((hand == 1 ? player.ReadyWeapon : player.OffhandWeapon) == weap) return false;
		weap.bOffhandWeapon = hand == 1;
		if (weap.SisterWeapon != null) weap.SisterWeapon.bOffhandWeapon = hand == 1;
		player.PendingWeapon = weap;
		if (hand == 1) mOffPickAt[pmo.PlayerNumber()] = level.maptime;
		if ((hand == 1 ? player.OffhandWeapon : player.ReadyWeapon) == null) pmo.BringUpWeapon();      // (nothing there to lower first)
		return true;
	}

	// TWO PLAYERS (wr_shared.zs): the pick goes to every machine and is done there, a tic or two later, by the function below
	private bool mShared;        // this is that doing
	private void askPick(class<Weapon> c, int hand) { EventHandler.SendNetworkEvent(String.Format("wr_s_pick:%s", c.GetClassName()), hand); }
	private void sharedPick(int p, String cn, int hand)
	{
		if (p < 0 || p >= MAXPLAYERS || !playeringame[p] || !players[p].mo || players[p].playerstate != PST_LIVE) return;
		class<Weapon> c = cn;
		let mo = players[p].mo;
		if (!c) return;
		let w = Weapon(mo.FindInventory(c));
		if (!w && isFistClass(c)) { mo.GiveInventoryType(c); w = Weapon(mo.FindInventory(c)); }
		if (!w) return;
		mShared = true;
		equipInstantly(mo, w, hand == 1 ? 1 : 0);
		mShared = false;
	}
	private void sharedKind(int p, int kind)
	{
		if (p < 0 || p >= MAXPLAYERS || !playeringame[p] || !players[p].mo) return;
		let sv = RSQWR_Lookup.Find("RSQGN_Service").Next();
		if (sv) sv.GetInt("kind.set", "", p, kind);
	}

	private bool equipInstantly(PlayerPawn pmo, Weapon weap, int hand)
	{
		let player = pmo.player;
		if (player == null || weap == null) return false;

		bool wantOffhand = (hand == 1);

		// heldWhere() == 1: the card is the gun already in this hand, and the
		// marker on it promises that taking it changes nothing. Re-seating it
		// reset the live psprite to Ready -- cutting a state-driven reload or
		// a burst short -- and cancelled a pending slot-key switch.
		let already = wantOffhand ? player.OffhandWeapon : player.ReadyWeapon;
		if (already == weap) return true;

		if (weap.bNoHandSwitch && weap.bOffhandWeapon != wantOffhand) return false;

		// A braced off hand cannot be armed: see offhandBraced.
		if (wantOffhand && offhandBraced(pmo)) return false;

		if (multiplayer && !mShared) { askPick(weap.GetClass(), hand); return true; }

		if (equipItsWay(pmo, weap, hand)) return true;

		// Coming out of the other hand: empty it first, or the same weapon is
		// held twice and the engine's own bookkeeping disagrees with itself.
		if (wantOffhand && player.ReadyWeapon == weap)  player.ReadyWeapon  = null;
		if (!wantOffhand && player.OffhandWeapon == weap) player.OffhandWeapon = null;

		weap.bOffhandWeapon = wantOffhand;
		if (weap.SisterWeapon != null) weap.SisterWeapon.bOffhandWeapon = wantOffhand;

		if (wantOffhand) { player.OffhandWeapon = weap; mOffPickAt[pmo.PlayerNumber()] = level.maptime; }   // RSQ: for ShieldSaw ("offhand.pick")
		else             player.ReadyWeapon   = weap;

		player.PendingWeapon = WP_NOCHANGE;

		int layer = wantOffhand ? PSP_OFFHANDWEAPON : PSP_WEAPON;
		player.SetPsprite(layer, weap.GetReadyState());
		return true;

		// NO SCALE BOOKKEEPING HERE. It is commit()'s job, and it has to happen
		// BEFORE any of this runs -- see the note there. Dropping the flag at
		// this point without putting the scale back is what shrank the weapon by
		// half on every single use.
	}

	// RSQ: THE TWO-HAND BRACE. On a SteamVR build the engine sets WF_TWOHANDSTABILIZED while the
	// off-hand grip is closed near the gun (gl_openvr.cpp:1716-1727). While it is set the off-hand
	// weapon fires nothing (player.zs:393, :426), checks no buttons (p_pspr.cpp:755) and draws
	// nothing (hw_weapon.cpp:832, :917), and SetPsprite puts the flag straight back
	// (p_pspr.cpp:514). A gun handed to a braced off hand would arrive unseen and dead while the
	// ring said the pick had landed. So a pick for that hand goes to the main hand when the gun
	// allows it, and is refused out loud (the dry-pick sound) when it does not. The Quest's
	// OpenXR path never sets the flag, so there this is always false and nothing changes.
	private static bool offhandBraced(PlayerPawn pmo)
	{
		return pmo && pmo.player && (pmo.player.WeaponState & WF_TWOHANDSTABILIZED);
	}

	// Which weapon the OTHER hand is holding, or null.
	private Weapon otherHandWeapon() const
	{
		return (mRigHand == 1) ? players[consoleplayer].ReadyWeapon
		                       : players[consoleplayer].OffhandWeapon;
	}

	// The family root of a cloned weapon: RS_PlasmaRifle_3 -> RS_PlasmaRifle.
	//
	// The convention is a mod one, not an engine one -- a weapon set that wants
	// two of the same gun cannot use the same class twice, so it ships numbered
	// subclasses with their own tags and selection numbers. Stripping the suffix
	// is what lets the rig recognise those as siblings rather than as unrelated
	// weapons that happen to look alike.
	//
	// Not `private` -- the LegenDoom and DRLA compat files need the exact
	// same suffix-stripping rule (a dual-wielded clone's rarity/tier
	// marker is named after the un-suffixed base class) and used to carry
	// byte-identical copies of this function. Unlike those files' own
	// cv() copies, which genuinely differ per file for a real reason,
	// this is pure string logic with zero cvar/mod dependency, so there
	// was no justification for three independent copies of the same
	// convention to drift out of sync.
	clearscope static string familyRoot(string name)
	{
		int n = name.Length();
		if (n < 3) return name;

		// Only a single trailing digit after an underscore. _10 is not a thing
		// anyone ships, and being greedy here would fold BFG_9000 into BFG_900.
		//
		// ByteAt rather than comparing one-character strings: ZScript's string
		// operators are equality only, so '<' on a string is not the ordering
		// test it looks like.
		int last = name.ByteAt(n - 1);
		if (name.ByteAt(n - 2) != 0x5F) return name;   // '_'
		if (last < 0x32 || last > 0x39) return name;   // '2'..'9'

		return name.Left(n - 2);
	}

	// A sibling of this weapon that the player owns and NEITHER hand is holding.
	//
	// This is the good outcome when you pick the gun your other hand already
	// has: a mod that ships _2 through _6 clones did so precisely so you could
	// hold two, and taking the clone gives you what you clearly meant -- one in
	// each hand -- rather than shuffling the single copy back and forth.
	private Weapon freeTwinOf(PlayerPawn pmo, Class<Weapon> want) const
	{
		// Assigned to a string first: GetClassName returns a Name, and relying on
		// an implicit conversion inside an argument list is the kind of thing
		// that reports as an unrelated error two lines away.
		string cn = want.GetClassName();
		string root = familyRoot(cn);

		let inHand  = otherHandWeapon();
		let inMine  = (mRigHand == 1) ? players[consoleplayer].OffhandWeapon
		                              : players[consoleplayer].ReadyWeapon;

		// The root itself first, then _2 upward, so picking a clone can fall back
		// to the original as readily as the other way round.
		for (int i = 0; i <= 8; ++i)
		{
			string candidate = (i == 0) ? root : String.Format("%s_%d", root, i + 1);

			Class<Weapon> cls = (class<Weapon>)(candidate);
			if (cls == null || cls == want) continue;

			let twin = Weapon(pmo.FindInventory(cls));
			if (twin == null) continue;
			if (twin == inHand || twin == inMine) continue;

			// A sibling sitting in a holster or on a hardpoint is not "free":
			// handing it over produces a gun CheckAmmo will not let the player
			// fire. Same rule as slotWeapons(); the reasoning is written out
			// there.
			// RSQ: no bHolsterHidden on QZD 17.3 (a REMA weapon flag); nothing is skipped.

			// No point handing this hand something it is forbidden to hold.
			if (twin.bNoHandSwitch && twin.bOffhandWeapon != (mRigHand == 1)) continue;

			return twin;
		}
		return null;
	}


	// RSQ GROUP BY SLOT: card ci is a slot's card (open that slot) or BACK (the slots again). False: it is a gun's card,
	// which is taken as always. The ring stays up and where it is; only its cards change, and they grow out again from
	// the middle so you see the ring become the other one.
	private bool navigate(PlayerPawn pmo, int ci)
	{
		int role = roleOf(ci);
		if (role == ROLE_GUN || role == ROLE_ITEM || !pmo || !mOpen) return false;
		if (role >= ROLE_PLACE) return takePart(pmo, ci);        // the parts of a gun (wr_q_parts.zs)
		int from = mSlotOpen;
		if (role != ROLE_MORE) mItemOnly = ONLY_ALL;   // RSQ THE SHEET'S TWO RINGS: a card's ring is the whole of it (wr_q_items.zs openOnly)
		if (role == ROLE_SLOT && ci < mCardSlots.Size()) mSlotOpen = mCardSlots[ci] + 1;
		else if (role == ROLE_ITEMS) { mSlotOpen = SLOT_ITEMS + 1; mItemPage = 0; }   // RSQ ITEMS
		else if (role == ROLE_MORE) ++mItemPage;   // past the last lot is the first again (gatherItemRing)
		else mSlotOpen = 0;
		ringTurned(pmo);
		return true;
	}

	// The ring's cards have changed under it (navigate, and the sheet's two rings: wr_q_items.zs openOnly): built again,
	// grown out from the middle, the locks and latches of a ring just opened. (navigate's own lines until 2026-12-24.)
	private void ringTurned(PlayerPawn pmo)
	{
		rebuildPage(pmo);
		mOpenTics = 0;
		int growTics = int(cv("wr_growtics", 6.0));
		if (growTics > 0) for (int i = 0; i < mGroups.Size(); ++i) wr_BB.AnimateBillboardGroup(mGroups[i], 0.0, 1.0, growTics);
		mLockTics = int(cv("wr_locktics", 140.0)); if (mLockTics <= 0) mLockTics = 140;
		mWarnedThisOpen = false;
		mInCard[0] = 0; mInCard[1] = 0; mInCardTics[0] = 0; mInCardTics[1] = 0;
		mStickRimTics = 0;
		mStickLatch = true;   // a stick still pushed out does nothing more until it comes back in
		feedback(Sound("wristrig/open"), 0.30, 45);
		if (cvBool("wr_debug", false))
		{
			string cs = "";
			for (int i = 0; i < mTypes.Size(); ++i)
			{
				int r = roleOf(i);
				string nm = r == ROLE_BACK ? "BACK" : String.Format("%s", mTypes[i].GetClassName());
				if (r == ROLE_SLOT) nm = String.Format("[slot %d: %d weapons, wears %s]", mCardSlots[i], mSlotCount[i], nm);
				cs = cs .. nm .. " ";
			}
			if (mSlotOpen > 0) Console.Printf("RSQ Wheel t%d: into slot %d: %d cards: %s", level.maptime, mSlotOpen - 1, mTypes.Size(), cs);
			else Console.Printf("RSQ Wheel t%d: back to the slots: %d cards: %s", level.maptime, mTypes.Size(), cs);
		}
	}

	// RSQ: the gun goes into the hand that picked it. A gun that only fits one hand
	// (bNoHandSwitch) goes to that hand whichever hand pointed at it.
	// RSQ (owner 2026-11-06, BUGS_1.0 items 1 and 15, and the BD22 VR one-entry rule): resolvePick says what the card
	// gives the hand that picked it -- that hand's fist, a weapon's home hand, or that hand's version of a BD22 VR gun.
	private void commit(PlayerPawn pmo)
	{
		// RSQ GROUP BY SLOT: taking a slot's card opens the slot; taking BACK returns to the slots. Every way of taking a
		// card comes through here (trigger, Use, a pull out of the card), so all of them do it.
		if (mPage == PAGE_WEAPONS && !mTestCard && navigate(pmo, cardIndexOf(mHovered))) return;
		// RSQ ITEMS: an item is used, not held
		if (mPage == PAGE_WEAPONS && !mTestCard && takeItem(pmo, cardIndexOf(mHovered))) return;
		mPickCls = null;
		if (mPage == PAGE_WEAPONS)
		{
			int hand = eitherHand() ? mPokeHand : ((mRigHand == 1) ? 1 : 0);
			Class<Weapon> c;
			[c, hand] = resolvePick(pmo, HoveredClass(), hand);
			mPickCls = c;
			mRigHand = hand;
		}
		commitAs(pmo);
		mPickCls = null;
	}

	Class<Weapon> mPickCls;   // RSQ: what this pick equips (commit: resolvePick); null = the card's own class
	bool mKeepOpen;           // RSQ (owner 2026-11-23 08:08): an off-hand alt-fire pick (wr_web.zs webAlt): the ring stays up
	int mOffPickAt[MAXPLAYERS];   // RSQ: level.maptime the Wheel last put a weapon in that player's off hand
	// tics since then, -1 never (wr_RigService "offhand.pick"). who: that player's own; nobody named: the latest of anybody's, as it was before it was kept for each
	int offPickAgo(PlayerPawn who)
	{
		int at = 0;
		if (who && who.player) at = mOffPickAt[who.PlayerNumber()];
		else for (int p = 0; p < MAXPLAYERS; ++p) at = max(at, mOffPickAt[p]);
		return at > 0 ? level.maptime - at : -1;
	}
	Class<Weapon> mTestCard;  // RSQ TEST: the card wr_test_pick presses

	private void testCards()
	{
		let pmo = players[consoleplayer].mo;
		if (!pmo) return;
		if (!mOpen) gatherWeaponCards(pmo);
		String s = "";
		for (int i = 0; i < mTypes.Size(); ++i) s = s .. (mTypes[i] ? String.Format("%s", mTypes[i].GetClassName()) : "null") .. " ";
		Console.Printf("RSQ Wheel TEST t%d cards: %s", level.maptime, s);
		// RSQ (2026-11-15, the rig's probe for Group by Slot): what each hand holds, the slot on the ring, where each card
		// stands, and where each hand is and points (map units, angles in degrees) -- so a test can aim a hand at a card
		let p = pmo.player;
		Console.Printf("RSQ Wheel TEST t%d hands: main %s, off %s; open %d, on slot %d, size %.2f",
			level.maptime, p.ReadyWeapon ? String.Format("%s", p.ReadyWeapon.GetClassName()) : "none",
			p.OffhandWeapon ? String.Format("%s", p.OffhandWeapon.GetClassName()) : "none", mOpen, mSlotOpen - 1, wallK());
		if (!mOpen) return;
		for (int i = 0; i < mTypes.Size() && i < mCardX.Size(); ++i)
			Console.Printf("RSQ Wheel TEST card %d (%s, role %d) at %.1f %.1f %.1f", i, roleOf(i) == ROLE_BACK ? "BACK" : String.Format("%s", mTypes[i].GetClassName()), roleOf(i), mCardX[i], mCardY[i], mCardZ[i]);
		for (int h = 0; h < 2; ++h)
		{
			Vector3 hp = handPos(pmo, h), hd = handDir(pmo, h);
			int aid; Vector2 auv;
			[aid, auv] = wr_BB.AimBillboard(hp, hd, POINTER_RANGE);
			// the ring's beam (ringRay: the hand itself, what picks) and, for comparison, the line Laser Sight drew that
			// hand's beam on (aimRay), which the ring no longer follows (owner 2026-11-27)
			Vector3 bo, bd, lo, ld;
			[bo, bd] = ringRay(pmo, h);
			[lo, ld] = aimRay(pmo, h);
			int bid, lid; Vector2 buv, luv;
			[bid, buv] = wr_BB.AimBillboard(bo, bd, POINTER_RANGE);
			[lid, luv] = wr_BB.AimBillboard(lo, ld, POINTER_RANGE);
			Console.Printf("RSQ Wheel TEST hand %d at %.1f %.1f %.1f aims yaw %.1f pitch %.1f (player angle %.1f) -> card %d; beam yaw %.1f pitch %.1f -> card %d%s; laser line yaw %.1f pitch %.1f -> card %d",
				h, hp.x, hp.y, hp.z, atan2(hd.y, hd.x), asin(clamp(hd.z, -1.0, 1.0)), pmo.angle, cardIndexOf(aid),
				atan2(bd.y, bd.x), asin(clamp(bd.z, -1.0, 1.0)), cardIndexOf(bid), (bid != 0 && bid == mSheetHit) ? " (the data sheet)" : "",
				atan2(ld.y, ld.x), asin(clamp(ld.z, -1.0, 1.0)), cardIndexOf(lid));
		}
	}

	private void testPick(String cn, int hand)
	{
		let pmo = players[consoleplayer].mo;
		Class<Weapon> c = cn;
		if (!pmo || !c) { Console.Printf("RSQ Wheel TEST: no card %s", cn); return; }
		int page = mPage, rig = mRigHand, poke = mPokeHand;
		mPage = PAGE_WEAPONS;
		mRigHand = hand == 1 ? 1 : 0;
		mPokeHand = mRigHand;
		mTestCard = c;
		Console.Printf("RSQ Wheel TEST t%d: hand %d picks the %s card", level.maptime, mRigHand, cn);
		commit(pmo);
		mTestCard = null;
		if (!mOpen) { mPage = page; mRigHand = rig; mPokeHand = poke; }
	}
	private Class<Weapon> pickClass() const { return mPickCls ? mPickCls : HoveredClass(); }

	// HOME HANDS (owner 2026-11-06: "... same rule for saber and whip and grenade but they go in mainhand."): either hand
	// picks them; RSQ Grenade's grenade always goes to the main hand. By the class tree, names looked up at run time (no
	// mod is needed). -1: no home hand. (The ShieldSaw, the sabers and the whip are no cards at all since 2026-12-14:
	// notOnWheel.)
	clearscope static int homeHandOf(Class<Actor> c)
	{
		if (c == null) return -1;
		if (descends(c, clsNamed('RSQGN_Grenade')))    return 0;
		return -1;
	}
	clearscope static bool isShieldSaw(Class<Actor> c) { return c != null && descends(c, clsNamed('SSQ_ShieldSaw')); }

	// NOT ON THE WHEEL (owner 2026-12-14 13:22: "let's not have the saber or whip or shieldsaw capable of being assigned via
	// wheel / rig, the latter two have their own dedicated holsters and the former has a dedicated button"): RSQ Saber's
	// sabers (UBQS_SaberBase: both blades), RSQ Whip's whip (RSQWP_WhipWeapon) and RSQ ShieldSaw's saw (SSQ_ShieldSaw),
	// and anything built on them, are never a card, never a pick (trigger, off-hand alt fire, the two-hand pick, the
	// double tap's restore). Next / prev does step to them (owner 2026-12-16 12:50: "Why are these weapons still refused
	// on weapnext/prev"; wr_web.zs webCycle).
	clearscope static bool notOnWheel(Class<Actor> c)
	{
		if (c == null) return false;
		return descends(c, clsNamed('UBQS_SaberBase')) || descends(c, clsNamed('RSQWP_WhipWeapon')) || isShieldSaw(c);
	}

	// BD22 VR'S OFF-HAND VERSION OF A GUN (its RSQ_Off_<gun>). Asked by name first (RSQ_BD22OffhandService: "main.of" gives
	// the gun a version belongs to, "off.of" a gun's version; 2.0.3y). Without that service, by the class tree: a weapon
	// that is an off-hand weapon by default and a subclass of a gun that is not. Returns the gun, or null.
	static Service offSvc() { return RSQWR_Lookup.Find("RSQ_BD22OffhandService").Next(); }
	static Class<Weapon> mainOfCopy(Class<Actor> c)
	{
		if (c == null) return null;
		let wc = (Class<Weapon>)(c);
		if (wc == null) return null;
		let sv = offSvc();
		if (sv)
		{
			String cn = wc.GetClassName();
			String m = sv.GetString("main.of", cn);
			if (m == "" || m ~== cn) return null;
			Class<Weapon> mc = m;
			return mc;
		}
		let d = GetDefaultByType(wc);
		if (!d.bOffhandWeapon) return null;
		let pc = (Class<Weapon>)(wc.GetParentClass());
		if (pc == null || pc.GetClassName() == 'Weapon') return null;
		if (GetDefaultByType(pc).bOffhandWeapon) return null;
		return pc;
	}
	// The card a weapon is shown on: an off-hand version shares its gun's card.
	static Class<Weapon> cardOf(Class<Weapon> c) { let m = mainOfCopy(c); return m ? m : c; }

	// The off-hand version of gun c that the player owns, or null.
	private static Weapon offCopyOf(PlayerPawn pmo, Class<Weapon> c)
	{
		if (!pmo || !c) return null;
		let sv = offSvc();
		if (sv)
		{
			String o = sv.GetString("off.of", c.GetClassName());
			if (o == "") return null;
			Class<Weapon> oc = o;
			return oc ? Weapon(pmo.FindInventory(oc)) : null;
		}
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			if (w && w.GetClass() != c && mainOfCopy(w.GetClass()) == c) return w;
		}
		return null;
	}

	// WHAT A CARD GIVES THE HAND THAT PICKED IT, and which hand that ends up being.
	//   the fist's card (one card, owner 2026-11-06: "just one button giving the correct fist to the selecting hand"):
	//     the picking hand's own fist (fistFor)
	//   a weapon with a home hand (homeHandOf): that weapon, in its home hand
	//   a BD22 VR gun with an off-hand version: the main hand takes the gun, the off hand its version (one card each;
	//     the BD22 lane's "whichever hand selects gets its version")
	//   anything else: as before -- a bNoHandSwitch weapon goes to its own hand, a braced off hand passes to the main
	private Class<Weapon>, int resolvePick(PlayerPawn pmo, Class<Weapon> want, int hand)
	{
		if (want == null || pmo == null) return want, hand;
		if (isFistClass(want)) { let f = fistFor(pmo, hand); if (f) want = f; }
		int home = homeHandOf(want);
		if (home >= 0) return want, home;
		Class<Weapon> main = mainOfCopy(want);
		if (main && pmo.FindInventory(main)) want = main;     // a version's card is its gun's
		let w = Weapon(pmo.FindInventory(want));
		let d = GetDefaultByType(want);
		bool fixedHand = w ? w.bNoHandSwitch : d.bNoHandSwitch;
		bool fixedOff  = w ? w.bOffhandWeapon : d.bOffhandWeapon;
		if (hand == 1 && !fixedHand)
		{
			let cp = offCopyOf(pmo, want);
			if (cp && !offhandBraced(pmo)) return cp.GetClass(), 1;
		}
		if (fixedHand) hand = fixedOff ? 1 : 0;
		// braced off hand: the gun goes to the hand that can hold it (offhandBraced)
		else if (hand == 1 && offhandBraced(pmo)) hand = 0;
		return want, hand;
	}

	private void commitAs(PlayerPawn pmo)
	{
		// RSQ: a braced off hand takes nothing (offhandBraced). Said the way a dry pick is said,
		// and nothing is equipped, so the ring never confirms a gun the hand cannot use.
		if (mPage == PAGE_WEAPONS && mRigHand == 1 && offhandBraced(pmo))
		{
			feedback(Sound("wristrig/nope"), 0.35, 60);
			if (!mKeepOpen) closeRig(true);
			return;
		}
		// RSQ: remember what this hand held, for the double tap. 2026-12-12 code read: read here, before any equip, but
		// written only once the pick is really going ahead (below the no-ammo refusal): a refused pick (an empty gun's
		// dry click, no such weapon) left the hand as it was yet overwrote the memory with the gun still in it, so the
		// next double tap "restored" what was already held and the gun before it was lost.
		int prevH = (mRigHand == 1) ? 1 : 0;
		Weapon prevHad = null;
		if (mPage == PAGE_WEAPONS) prevHad = (prevH == 1) ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon;

		// Same resolution HoveredClass() answers for anyone asking from
		// outside -- pulled into one place so the two can never disagree
		// about what a press is about to do.
		// A KIND CARD (the fan of kinds): RSQ Grenade takes the kind (its "kind.set"), then the grenade is equipped as any card
		int pickKind = HoveredKind();
		if (pickKind >= 0 && multiplayer) EventHandler.SendNetworkEvent("wr_s_kind", pickKind);
		else if (pickKind >= 0) { let sv = RSQWR_Lookup.Find("RSQGN_Service").Next(); if (sv) sv.GetInt("kind.set", "", pmo.PlayerNumber(), pickKind); }
		Class<Weapon> want = pickClass();
		if (want == null) return;
		Class<Weapon> cardCls = HoveredClass();   // the card's own class (a slot's remembered pick is the card)
		// NOT ON THE WHEEL (notOnWheel, owner 2026-12-14): the sabers, the whip and the ShieldSaw are never taken here
		if (notOnWheel(want) || notOnWheel(cardCls))
		{
			feedback(Sound("wristrig/nope"), 0.35, 60);
			if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: %s is not picked from the Wheel (its own button or holster)", want.GetClassName());
			if (!mKeepOpen) closeRig(true);
			return;
		}

		let weap = Weapon(pmo.FindInventory(want));
		// RSQ: the fist's card is always on the ring (ensureFistCards); a player without that fist is given it
		if (weap == null && isFistClass(want))
		{
			if (multiplayer) { askPick(want, mRigHand); if (!mKeepOpen) closeRig(true); return; }
			pmo.GiveInventoryType(want);
			weap = Weapon(pmo.FindInventory(want));
		}
		if (weap == null) { if (!mKeepOpen) closeRig(); return; }

		// RSQ WH5 (owner's QoL pick): a gun with no ammo at all is not taken. Doom's dry click, and this hand keeps
		// the gun it has. (Empty magazine with a reserve behind it is still taken, with the dry-pick sound below.)
		if (noAmmo(weap))
		{
			dryClick(weap);
			if (!mKeepOpen) closeRig(true);
			return;
		}
		if (prevHad && !(prevHad is want) && !notOnWheel(prevHad.GetClass())) wr_Memory.Remember(prevHad, prevH);   // (see the top; never a saber, whip or ShieldSaw)

		// PICKING THE GUN YOUR OTHER HAND IS ALREADY HOLDING.
		//
		// It used to be taken literally: the weapon moved across, and the hand it
		// came from was left empty. That is almost never what the ask meant. Two
		// better answers, in order:
		//
		//   1. A FREE TWIN. A weapon set that ships _2 through _6 clones did so
		//      specifically so you could hold two. Take the clone and you end up
		//      with one in each hand, which is the thing you were reaching for.
		//
		//   2. A SWAP. No clone to take, so the hands trade: what you picked
		//      comes here, what was here goes there. Nothing is put down, and
		//      the move is reversible by doing it again -- which is the property
		//      that makes it safe to try mid-fight.
		//
		// Order matters. Swapping first would be a worse outcome reached faster.
		bool swapped = false;
		// RSQ (rig 2026-11-27, Wheel.md row 14): with Brutal Doom 22 VR the other hand holds the gun as ITS version
		// (RSQ_Off_BrutalPistol for BrutalPistol, mainOfCopy), never the very same weapon, so the test below never matched
		// and both hands ended holding the pistol. The same gun is the same card (cardOf): that hand's version counts.
		let otherW = otherHandWeapon();
		bool sameGun = otherW != null && (weap == otherW || cardOf(weap.GetClass()) == cardOf(otherW.GetClass()));
		if (sameGun)
		{
			let twin = freeTwinOf(pmo, want);
			if (twin != null)
			{
				weap = twin;
			}
			else
			{
				// Read BEFORE the first equip: equipInstantly rewrites both
				// hands' pointers, so afterwards there is nothing left to move.
				let mine = (mRigHand == 1) ? players[consoleplayer].OffhandWeapon
				                           : players[consoleplayer].ReadyWeapon;
				int otherHand = mRigHand == 1 ? 0 : 1;

				equipInstantly(pmo, weap, mRigHand);

				// RSQ: what this hand held goes to the other hand as that hand's version (BD22 VR: the off hand's
				// RSQ_Off_ copy, the main hand the gun itself), else as it is. An empty hand (nothing, or the fist)
				// hands over its fist, so the other hand lets go of the gun it was holding.
				Weapon give = mine;
				if (mine != null && mine != weap)
				{
					Class<Weapon> mc = cardOf(mine.GetClass());
					if (otherHand == 1) { let cp = offCopyOf(pmo, mc); if (cp) give = cp; }
					else if (mc) { let mw = Weapon(pmo.FindInventory(mc)); if (mw) give = mw; }
				}
				if ((give == null || give == weap || isFistClass(give.GetClass())) && weap != otherW)
				{
					let fc = fistFor(pmo, otherHand);
					if (fc && !pmo.FindInventory(fc)) { if (multiplayer) askPick(fc, otherHand); else pmo.GiveInventoryType(fc); }
					let fw = fc ? Weapon(pmo.FindInventory(fc)) : null;
					if (fw) give = fw;
				}

				// Not guaranteed to land: a bNoHandSwitch weapon refuses the
				// other hand, and equipInstantly returns without doing anything.
				// That leaves the other hand empty, which is still a better
				// outcome than refusing the pick the player actually made.
				if (give != null && give != weap)
				{
					equipInstantly(pmo, give, otherHand);
				}
				if (cvBool("wr_debug", false))
					Console.Printf("RSQ Wheel t%d: trade: hand %d takes %s, hand %d gets %s", level.maptime, mRigHand,
						weap.GetClassName(), otherHand, give ? give.GetClassName() : 'nothing');
				swapped = true;
			}
		}

		// The confirm, and it is deliberately the biggest thing the rig does:
		// twice the hover pulse and three times as long. This is the one moment
		// worth being unmistakable, because it is the one that changes the game
		// state, and it fires BEFORE closeRig so it is not lost to the teardown.
		//
		// A DRY PICK SOUNDS WRONG ON PURPOSE. It still equips -- you asked for
		// it and you may well have meant it -- but you find out now, from the
		// wrist, rather than at the trigger with something walking at you. The
		// pulse is shorter and weaker too: the hand agrees with the ear.
		bool dry = (ammoLoaded(weap) == 0);
		if (dry) feedback(Sound("wristrig/nope"), 0.35, 60);
		else     feedback(Sound("wristrig/lock"), 0.75, 90);

		// THE CARD COMES APART.
		//
		// Fired from where the card actually is, which is why it happens here
		// and not after closeRig -- the ring is torn down on the next line and
		// the position goes with it.
		//
		// A dry pick gets a smaller, sadder burst. The rig says the same thing
		// three ways at that moment -- a different sound, a weaker pulse, fewer
		// sparks -- because it is the one outcome you might genuinely not have
		// meant.
		int hitCard = cardIndexOf(mHovered);
		if (hitCard >= 0 && hitCard < mCardX.Size() && hitCard < mCardColor.Size())
		{
			Vector3 burstAt = cardPos(hitCard);
			color burstHue = sparkColor(mCardColor[hitCard]);
			sparks(burstAt, burstHue, dry ? 0.4 : 1.0);

			// One-shot ring at the same spot the sparks just fired from,
			// same reasoning as expandSlot()'s own flash -- non-persistent,
			// self-expiring, needs no further script involvement. The take
			// already has a sound and a haptic pulse; this is the visual
			// third that reads even with haptics or sound off.
			if (cvBool("wr_flash", true))
			{
				wr_BB.AddBillboard(burstAt, panelWNow() * 1.3, panelHNow() * 1.3,
					pmo.angle + 180, PANEL_TILT, wr_BB.BBF_FIXED,
					wr_BB.BB_RING, 0, burstHue,
					wr_BB.BBFL_NOHIT, 0.35);
			}

			// And it flips as it folds away. Roll is a real axis now, and the
			// group collapse keeps the billboards alive long enough to see it.
			mFlipCard = hitCard;
			mFlipTics = CLOSE_TICS;
		}
		else
		{
			// A FAN CARD BREAKS APART TOO. Taking one used to be the only quiet
			// pick in the mod -- no burst, no flip -- which read as the take not
			// having registered at the exact moment it had.
			//
			// Safe for the same reason the flip is: closeRig does NOT collapse
			// the fan, it animates mFanGroup to zero over CLOSE_TICS and defers
			// the actual destruction to destroyPanels, so these billboards
			// outlive this call by exactly the window the spin needs.
			int hitSub = subIndexOf(mHovered);
			if (hitSub >= 0 && hitSub < mSubX.Size() && hitSub < mSubColor.Size())
			{
				Vector3 burstAt = subPos(hitSub);
				color burstHue = sparkColor(mSubColor[hitSub]);
				sparks(burstAt, burstHue, dry ? 0.4 : 1.0);

				if (cvBool("wr_flash", true))
				{
					wr_BB.AddBillboard(burstAt, panelWNow() * 1.3, panelHNow() * 1.3,
						pmo.angle + 180, PANEL_TILT, wr_BB.BBF_FIXED,
						wr_BB.BB_RING, 0, burstHue,
						wr_BB.BBFL_NOHIT, 0.35);
				}

				mSubFlipCard = hitSub;
				mFlipTics    = CLOSE_TICS;
			}
		}

		// The swap already did its own equipping, above, because it needed to
		// read the outgoing weapon before anything moved.
		if (!swapped) equipInstantly(pmo, weap, mRigHand);
		if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: pick %s (card %s) -> hand %d%s", weap.GetClassName(), cardCls ? cardCls.GetClassName() : 'none', mRigHand, mKeepOpen ? " (the wheel stays open)" : "");
		if (mKeepOpen) { mFlipCard = -1; mSubFlipCard = -1; mFlipTics = 0; return; }   // no fold-away flip: the ring stays
		closeRig(true);
	}

	const PANEL_TILT  = 12.0;
	const COLOR_IDLE  = 0x2E3440;
	const COLOR_HOVER = 0xEF9F27;
	const COLOR_LABEL = 0xD8DEE9;
	const COLOR_SUB         = 0x4A3A20;
	const HIT_PAD           = 1.12;
	const PULSE_SPEED       = 14.0;   // degrees per tic
	const POINTER_RANGE     = 200.0;
	const DWELL_TO_EXPAND   = 7;    // tics on a slot before its fan opens
	const GLOW_RADIUS   = 3.0;
	const GLOW_STRENGTH = 1.4;

	const LABEL_LIFT        = 0.6;

	// ONE line of the name, as a fraction of the card. 0.34 was set when a name
	// was always one line and the card had nothing else on it; against a slot
	// stripe, artwork, ammo bars and a bezel it reads as shouting.
	const LABEL_HEIGHT_FRAC = 0.22;

	// And how much of the card's HEIGHT the whole name may occupy once wrapped.
	//
	// This was 0.34, which is roughly ONE line's worth of block -- so two lines
	// were squeezed to about two thirds size and a wrapped name ended up
	// markedly smaller than an unwrapped one on the card beside it. The point of
	// wrapping was to STOP long names being small.
	//
	// Two lines should be slightly smaller per line than one, because there are
	// two of them; they should not be half. 0.46 leaves them within about ten
	// percent of a single-line name.
	const LABEL_BLOCK_FRAC  = 0.52;

	// A card with nothing left in it. Dark red rather than grey: grey reads as
	// disabled, and this weapon is not disabled -- you can absolutely select it,
	// it just will not fire.
	// What the beam, the sweep and the mist are tinted when the pointer is on
	// nothing. Cool and dim on purpose: every slot colour is warmer or brighter
	// than this, so landing on a card always reads as a step UP.
	const COLOR_BEAM_IDLE = 0x5A6C7A;

	const COLOR_DRY      = 0x3A2226;
	const COLOR_AMMO     = 0x8C97A8;
	const COLOR_AMMO_DRY = 0xC65C5C;

	// The alt-fire reserve. Cool against the slot colour so the second bar is
	// never mistaken for more of the first.
	const COLOR_ALT_BAR  = 0x4FA3D1;

	// The held-weapon mark. The OTHER hand gets the brighter one: that is the
	// case where taking the card actually does something -- a swap, or a free
	// clone -- and the dim one just says "you are already holding this".
	const COLOR_MARK_MINE  = 0x6E7684;
	const COLOR_MARK_OTHER = 0xEFC94C;

	// Dim on purpose: a reference you glance at, never a thing competing with
	// the weapon name for attention.
	const COLOR_SLOTNUM = 0x5F6874;

	// The stack badge -- "+N", on a collapsed card hiding others behind it.
	// Warmer than COLOR_SLOTNUM on purpose: the slot number is always there
	// and asks for nothing, the badge is telling you dwelling here does
	// something, which earns a little more presence than a bare reference.
	const COLOR_STACK = 0xC98A3A;

	// THE STATS PANEL.
	//
	// 320x240 is a compromise: big enough that SmallFont rows are legible at
	// arm's length, small enough that a raster held that close does not show
	// its pixels the way a wider one would.


	// Billboards render 1.2x taller than authored -- world Z is stretched by the
	// view matrix and the billboard path never unstretches it.
	const CARD_STRETCH = 1.2;

	// CANVAS FACES. Pixel coordinates, matching the ANIMDEFS declarations --
	// change one and the other has to move with it.
	const FACE_W      = 140;
	const FACE_H      = 100;
	const FACE_POOL   = 12;    // how many WRFACEnn textures are declared
	const FACE_BANDS  = 5;     // gradient steps
	const FACE_ACCENT = 6;     // slot stripe height
	const ICON_BOX_W  = 96.0;
	// The artwork band. Sits under the bars and above the readout line, and it
	// is the largest single thing on the card because the picture is what you
	// recognise a weapon by -- the name is confirmation, not identification.
	const ICON_BOX_H  = 40.0;
	const ICON_TOP    = 15.0;
	// CANVAS LAYOUT, top to bottom, and it has to dodge the billboards.
	//
	// The name and the segment readout are drawn as separate field billboards
	// IN FRONT of the canvas, at fixed fractions of the card. So the painted
	// artwork does not get the whole face -- it gets everything above them, and
	// anything it puts in the bottom third lands underneath a label.
	//
	// Hence the ammo bars at the TOP, under the accent, rather than in the
	// natural place at the bottom: the bottom is spoken for.
	const BAR_TOP     = 11;
	const BAR_INSET   = 10;
	const BAR_H       = 8;

	// Where the label and segment land in canvas pixels, from their billboard
	// fractions. Kept as constants so the dim band below tracks them instead of
	// being a number tuned by eye.
	// The dim band has to start high enough to sit behind a TWO-LINE name, not
	// just a one-line one -- otherwise the top line of a wrapped name lands on
	// undimmed artwork and loses its contrast exactly where it got bigger.
	const READOUT_TOP = 32;

	// The box an icon is fitted into, as a fraction of the card.
	const ICON_W_FRAC = 0.72;
	const ICON_H_FRAC = 0.46;
	const AMMO_H_FRAC = 0.22;
	const AMMO_W_FRAC = 0.52;
	const GAUGE_H_FRAC = 0.07;
	const ACCENT_H_FRAC = 0.075;

	// How much of the card's width a name may use before it is shrunk to fit.
	const LABEL_FIT_FRAC = 0.90;

	// The far end of each plate's gradient. Darker than the near end in both
	// cases, so the card has a lit top and a shaded bottom.
	const GRAD_IDLE = 0xFF11141B;
	const GRAD_DRY  = 0xFF1E1013;
	const GRAD_HOVER = 0xFF8A5A12;

	// Neon on the hovered name. radius is a fraction of the atlas spread, so 1
	// is the practical maximum -- past the spread there is no field left and the
	// halo clips square at the glyph cell.
	const GLOW_R = 0.75;
	const GLOW_S = 0.9;

	// The idle shimmer's own clock. Slow on purpose -- a lazy multi-second
	// breathe, not the hover pulse's quick one -- and SHIMMER_PHASE offsets
	// it per card so the ring twinkles as a field of independently breathing
	// lights rather than flashing in lockstep. Degrees per tic, same
	// convention as PULSE_SPEED: ZScript's trig takes degrees, not radians.
	const SHIMMER_SPEED = 3.0;
	const SHIMMER_PHASE = 47.0;

	// Tics the ring takes to fold away. The billboards outlive closeRig by this
	// much so it can collapse rather than blink out.
	const CLOSE_TICS = 7;

	// How far a card tumbles on its way in, in degrees of roll.
	const ARRIVE_ROLL = 26.0;

	// THE DATA SHEET, in card widths so it tracks wr_panel_* and wr_scale
	// instead of being a fixed size that stops matching the moment either is
	// touched. Deliberately much larger than a card -- it is one panel you
	// read, not one of nine you glance at.
	// How often a shown sheet is restrung, in tics. Ten is roughly three times
	// a second -- finer than a countdown printed in whole seconds can show, and
	// nine tics in ten still skip the rebuild entirely.
	const STICK_RIM       = 0.75;  // RSQ GROUP BY SLOT: the stick this share of the way out is pushed into a card...
	const STICK_PUSH_TICS = 6;     // ...for this long (a sixth of a second) to open it...
	const STICK_REARM     = 0.45;  // ...and must come back inside this share before it can push again
	const STICK_FULL_MIN  = 0.3;   // ...all the way out is never taken as less than this
	const WALL_K_MIN = 0.35;   // RSQ KEEP OUT OF WALLS: the smallest the ring shrinks to in a gap
	const WALL_GAP   = 1.0;    // ...and the daylight it keeps from a wall (map units, at full size)
	const COLOR_BACK = 0x5A5A5A;   // RSQ GROUP BY SLOT: the BACK card
	const PICK_BIG   = 2.2;    // RSQ: the picked card's size, then the three either side of it stepping down (owner 11-13; was
	const PICK_NEXT  = 1.75;   // 1.8 / 1.35 / 1.12 with two steps, 11-12)
	const PICK_NEXT2 = 1.45;
	const PICK_NEXT3 = 1.2;
	const SHEET_TICK       = 10;
	const SHEET_W_CARDS    = 2.6;
	// Grown from 3.2 -- the stat tracker (wr_stattracker.zs) added three
	// more possible rows (kills/shots/accuracy, damage/rate of fire,
	// headshots) to what the sheet always had room for. ROW_FRAC and PITCH
	// shrank in the same move, by just enough that an EXISTING row's
	// absolute size on screen is unchanged (sh * ROW_FRAC is the same
	// number as before, sh just got bigger to make room for more of them)
	// -- this is a taller, narrower plate fitting more of the same-size
	// rows, not the same plate with smaller text crammed in.
	// Grown again, 3.9 -> 8.6, for the same reason and by the same technique
	// as the 3.2 -> 3.9 step before it: a fully-loaded DOOM Infinite weapon
	// can emit close to thirty rows (its own dozen supplementary axes, plus
	// the player-side run/health/buff block, plus the universal stat rows on
	// top), and rows past the pool are dropped silently by sheetRow. ROW_FRAC
	// shrinks in exact proportion, so h * ROW_FRAC -- an existing row's real
	// size on screen -- is unchanged. A taller plate holding more of the same
	// size rows, never the same plate with smaller text.
	//
	// It is a big panel now. wr_sheet_scale shrinks the whole thing for
	// anyone who would rather lose rows than height.
	const SHEET_H_CARDS    = 8.6;
	const SHEET_GAP_CARDS  = 0.55;   // daylight between ring and sheet
	const SHEET_TITLE_FRAC = 0.085;  // title height, of sheet height
	const SHEET_ROW_FRAC   = 0.0204; // one row's height
	const LD_TOP_WIDTH     = 26;     // RSQ: LegenDoom's title row and description rows, in characters
	const LD_DESCR_WIDTH   = 24;
	const LD_DESCR_ROWS    = 3;
	const SHEET_ROWS_TOP   = 0.21;   // where the first row starts, from the top
	const SHEET_ROW_PITCH  = 1.30;   // row spacing as a multiple of row height

	// THE COMPARISON CARD, in card widths like the sheet so it tracks
	// wr_panel_* and wr_scale rather than being a fixed size that stops
	// matching the moment either is touched.
	//
	// WIDER AND SHORTER than the data sheet on purpose. The sheet is a
	// column of facts about one weapon and grows downward; this is a table
	// with three columns and a fixed number of rows, so it needs width far
	// more than it needs height.
	const CMP_W_CARDS   = 4.2;
	// Grown from 3.0/0.058/1.30 -- pulling every mod's own supplementary
	// rows for BOTH weapons, merged, can run well past what the original
	// ten-row table held. ROW_FRAC shrank in the same move so an EXISTING
	// row's absolute size on screen is unchanged (h * ROW_FRAC is the same
	// number as before, h just grew to make room for more of them) -- this
	// is a taller table fitting more of the same-size rows, not the same
	// table with smaller text crammed in. Same technique the data sheet's
	// own 9-to-12 row growth used.
	const CMP_H_CARDS   = 6.5;
	const CMP_ROW_FRAC  = 0.027;
	const CMP_ROWS_TOP  = 0.26;
	const CMP_ROW_PITCH = 1.15;

	// Column centres, as fractions of the card's own width from its middle.
	// The label column is wide and sits left of centre; the two value
	// columns are narrower, equal, and straddle the right half so the eye
	// can run down either one.
	const CMP_COL_LABEL = 0.30;
	const CMP_COL_A     = 0.10;
	const CMP_COL_B     = 0.34;
	const CMP_COL_W     = 0.26;

	// Sized for the worst real case: DPS, damage, rate of fire, magazine,
	// pellets, ammo, tier and hands (8, always present) plus up to roughly a
	// dozen merged per-mod rows for two heavily-modded weapons from
	// different mods, where nothing merges and every row doubles up. Rows
	// past this pool are silently dropped, same as the sheet's own pool --
	// not an error, just a card that has genuinely run out of plate.
	// 23, NOT 26 -- the number the PLATE holds, not the number the content
	// estimate wanted.
	//
	// Derived rather than guessed: rows start at CMP_ROWS_TOP from the top and
	// step CMP_ROW_FRAC * CMP_ROW_PITCH each, so the last row that still has its
	// bottom edge on the plate is index 22. Rows 24, 25 and 26 were drawn as
	// free-floating text BELOW the card with no background behind them, which is
	// worse than the honest truncation the pool comment promised ("silently
	// dropped ... a card that has genuinely run out of plate").
	//
	// The data sheet's equivalent numbers were kept in step when SHEET_H_CARDS
	// grew; this pool was picked from a content estimate and never was. Audit
	// finding #26.
	const CMP_ROW_POOL  = 23;

	// How many row billboards the sheet allocates, once, up front.
	//
	// layoutSheet steps rows down on a fixed pitch and bars continue the same
	// cursor, so the plate holds thirteen elements before the fourteenth
	// renders off its bottom edge (12 * ROW_FRAC * PITCH + one bar's worth
	// ~= 0.76 of the 0.79 available below the title, leaving a margin
	// rather than sitting exactly on the edge). Twelve rows plus one bar is
	// that budget. A row past it would not error -- it would silently draw
	// into the room, same as before this grew.
	const SHEET_ROW_POOL   = 28;
	const HOVER_EASE       = 4;      // RSQ: tics the hovered card takes to grow to its steady size

	const SHEET_BG     = 0x0E1016;
	const SHEET_BG2    = 0x1B2030;
	const SHEET_ACCENT = 0x7F77DD;
	const SHEET_TEXT   = 0xE8EAF0;
	const SHEET_LABEL  = 0xD9AE5F;   // RSQ: a data row's words; its numbers keep the row's colour
	const SHEET_DIM    = 0x8D93A3;

	// THE ONLY TWO COLOURS ON THIS SHEET THAT MEAN BETTER OR WORSE. Every
	// other colour here is a category -- masked, measured, hot, dim. These
	// two are a verdict, and they exist so a delta can be read without
	// parsing the sign in front of the number.
	const COLOR_DELTA_UP   = 0x66DD66;
	const COLOR_DELTA_DOWN = 0xDD5555;
	const SHEET_HOT    = 0xEF9F27;
	const SHEET_COOL   = 0x4FA3D1;
	const SHEET_MEAS   = 0x5DCAA5;
	// A masked row. One colour for every kind of hidden, because a curse is a
	// STATE rather than a category -- RS_Screens.zs:624-626 makes the same
	// point about locked rows outranking their stat family's own hue.
	const SHEET_LOCK   = 0xBE3E4E;

	// Where a fan's innermost ring sits, in cells out from its parent card.
	//
	// Not 1. At one cell, three cards need about sixty degrees between them
	// before they stop overlapping (see layoutExpansion), and a sixty-degree
	// fan on a nine-slot ring comes within a card's width of the neighbouring
	// slot. At 1.6 the same three need about thirty-six, which clears the
	// neighbour by roughly two card widths. Trading a little reach for the
	// angle to separate properly is the whole point of the number.
	const FAN_FIRST_RING = 1.6;
	const KIND_FAN_SPREAD = 1.8;    // a fan of grenade kinds: its clearance x this (layoutExpansion); owner 2026-11-25: 1.25 still overlapped

	// How thick a constellation's hub-to-star line draws, in map units.
	// Hairline on purpose and NOT scaled with the cards: a link is meant to
	// be read as a relationship between two things, and a line heavy enough
	// to have visual weight of its own starts competing with the stars it is
	// supposed to be connecting.
	const LINE_THICK = 0.10;

	// The decorative field's own depth and drift. Stars sit FURTHER from the
	// eye than the real cards (STAR_BEHIND, in card widths) so the parallax
	// the ring already applies separates them into a background plane rather
	// than leaving them mixed in among the data. Their shimmer runs slower
	// than the cards' own and is phase-offset per star by STAR_PHASE, the
	// same trick and the same reason SHIMMER_PHASE exists: a field that
	// breathes in lockstep reads as one blinking object, not as a sky.
	const STAR_BEHIND = 2.2;
	const STAR_SPEED  = 1.7;
	const STAR_PHASE  = 61.0;
}
