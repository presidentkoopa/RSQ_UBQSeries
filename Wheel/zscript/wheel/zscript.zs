// RSQ NOTE (2026-11-09): the compat readers listed below came across from REMA. On QuestZDoom 17.3 they are PARKED
// (wr_modsupport.zs) and most could not answer anyway: they read other mods' fields by name, which the shim's wr_Field
// cannot do here (it answers false). LegenDoom is the one reader still live.
//

// wr_compat_legendoom.zs -- reading LegenDoom's own rarity for the data
// card. Its own file, one per compat target going forward, so any one mod's
// integration can be diffed, reverted or dropped without touching another's
// or the ring's own code.

// wr_compat_drla.zs -- reading DoomRL Arsenal's assembly tier the same way.

// wr_compat_doomablo.zs -- reading Doomablo's own rarity field.

// wr_compat_pandemonia.zs -- reading base Pandemonia's own durability/
// magazine/sidegrade fields and its player-wide Game Level counter. No
// rarity/tier concept in this one, so unlike the first three compat files
// it never touches the title row.

// wr_compat_pandemonia_anarchy.zs -- reading the Anarchic Sigil, the one
// real player-leveling item in the Anarchy addon. Independent of whichever
// Pandemonia-family weapon is in hand, so read off the OWNER.

// wr_compat_pandemonia_insurrection.zs -- reading the Insurrection addon's
// augment/durability/combo-bar/color-tag fields (formerly named
// wr_compat_pandemonium.zs -- "Pandemonium" was this fork's own misnomer
// for the mod family, corrected once the whole family was surveyed). No
// rarity/tier concept in this one either.

// wr_compat_guncaster.zs -- reading Guncaster's player-side resource pools
// (spell cooldown, charge/hover/glide/stomp/curse). No per-weapon tier
// here at all -- Guncaster is one class with no rarity system -- so this
// reads the WEAPON'S OWNER, not the weapon, and never touches the title row.

// wr_compat_metadoom.zs -- reading MetaDoom's two real per-weapon
// escalation mechanics (plasma rifle heat, Unmaker demon keys). No tier
// ladder in this mod either, so this never touches the title row.

// wr_compat_borderdoom.zs -- reading BorderDoom's cached per-weapon stat
// arrays via array-element field reflection, NOT the mutating ACS
// GetCurrentDamage family. No tier row, purely supplementary.

// wr_compat_combinedarms.zs -- reading Combined Arms' four classes and all
// of their meters. DECORATE + ACS with no ZScript, so no field reflection
// applies at all -- everything is an inventory item Amount instead, read by
// the owned-item walk, and not one of its ACS scripts is ever called.

// wr_compat_doominfinite.zs -- reading DOOM Infinite's procedural weapon
// generator: rolled damage/rate/spread/pellets/crit, exotic ammo, fire
// modes, alt modules, quirks, overheat and the run's own progression. The
// flagship compat target -- real ZScript, and the only mod here whose rolls
// are fully populated on a weapon still lying on the floor.

// wr_compat_finaldoomer.zs -- reading Final Doomer's nine weapon sets. Pure
// DECORATE + ACS like Combined Arms, so the same owned-item walk rather than
// field reflection. No rarity ladder anywhere across all nine sets, so this
// never touches the title row either.

// wr_compat_modelswapper.zs -- reading OUR OWN ModelSwapper mod, not a
// third-party one. Still zero compile-time dependency, same reflection
// natives as everything else here, but ModelSwapper's own code publishes a
// small bridge of plain fields specifically for this, since we control
// both sides.

// wr_compat_lithium.zs -- reading Lithium's seven characters and 48 weapons.
// Real ZScript, so most of it is ordinary field reflection; armour needs a
// two-level walk through that mod's IDOL container and status effects need a
// ThinkerIterator. No rarity ladder, so no title row.
//
// It is also the only compat file here that CALLS another mod's ACS, behind
// its own off-by-default switch and an exact-version gate -- see the fence
// comment at the bottom of that file for why this one is allowed where
// BorderDoom's equivalent is not.

// wr_stats.zs -- the universal stat resolver. Asks one question per stat
// (damage, rate of fire, accuracy, pellets, magazine) of ANY weapon from any
// mod, and takes the best answer available: the mod's own field, the
// tracker's observation, a curse mask, or nothing. What used to be rsRows().

// wr_stattracker.zs -- kills, shots fired, accuracy, headshots (if that mod
// is loaded), and an observed damage/rate-of-fire estimate for weapons that
// don't already expose a real one. Not a compat file -- nothing else
// computes any of this, so it's tracked from scratch, per weapon INSTANCE,
// off this wheel's own EventHandler.

// Wrist rig -- weapon cards in a ring around one hand, taken by pointing at
// one and pulling the trigger, or by reaching into it.
//
// TWO WAYS IN, and they are not rivals. The beam is for a card across the
// ring; the hand is for the one you are already at. When both answer, the hand
// wins -- you had to put it there, so it is the more deliberate act. Reaching
// is switched off with wr_touch 0, which leaves the beam alone.
//
// BBF_FIXED only, still. Camera-facing panels are tested against the wrong
// orientation and TouchBillboard on one reports a hit from anywhere in the
// room, so cards are oriented by hand every tic instead.
//
// (REMA's note:) THIS NEEDS ENGINE CHANGES -- here on QuestZDoom 17.3 the RSQ shim (wr_q_shim.zs) stands in for those
// engine hooks. The note used to say it did not. It also
// used to say groups were unusable because group scale moved the picture
// without moving the hit box and a group scaled to zero stayed clickable --
// both true, both found by this mod, and both fixed in the fork (see its
// FORK_CHANGES.md section 22). The cards are grouped objects now, and the
// billboard roll axis, the VR input suppression, the borrowed laser and the
// haptics were all added for this.

// Lives outside the EventHandler on purpose.
//
// Everything declared inside an EventHandler inherits play scope, and
// InputProcess is ui -- so a helper it needs cannot live there, whatever
// qualifiers you decorate it with. A plain class is data scope and callable
// from either side. This is the same shape Gearbox uses for the same reason.
class wr_Keybind
{
	static bool isKeyFor(int key, string command)
	{
		Array<int> keys;
		bindings.GetAllKeysForCommand(keys, command);

		uint nKeys = keys.Size();
		for (uint i = 0; i < nKeys; ++i)
		{
			if (keys[i] == key) return true;
		}
		return false;
	}
}

// =====================================================================
// wr_RigService -- the SAME public door as wr_Rig's own block below,
// reachable by a caller that does not know wr_Rig exists.
//
// wr_Rig itself cannot BE this: it is already an EventHandler, and
// ZScript has no multiple inheritance. Without this adapter, another
// mod's only way to reach the rig would be `wr_Rig(EventHandler.Find(
// "wr_Rig"))` -- a CAST, which needs the wr_Rig CLASS NAME at compile
// time, not just at runtime. That line compiles fine here, where this
// file defines wr_Rig, and fails EVERYWHERE ELSE the moment
// the wheel's pk3 (REMA's RS_WeaponWheel.pk3, here RSQ_Wheel.pk3) is not loaded -- which is exactly the situation
// this mod being split into its own repo was supposed to make normal.
// A soft runtime dependency would have quietly become a hard
// compile-time one.
//
// Service is the engine's own answer (wadsrc/static/zscript/engine/
// service.zs): declaring a subclass is enough -- InitServices() walks
// every loaded class once and auto-instantiates every Service
// descendant, keyed by class name, so a caller reaches this through
// RSQWR_Lookup.Find("wr_RigService").Next() and never writes the
// word wr_Rig at all. That file compiles whether or not this pk3 is
// present. (Not Service.Find -- that overload takes class<Service>, an
// actual type, so a string literal there still needs the class to
// exist at compile time.)
//
// Requests answered:
//   GetInt("IsOpen")            -- 1 if the wheel is open, 0 otherwise
//   GetInt("OpenHand")          -- 0 main / 1 off; meaningless if closed
//   GetDouble("RingClearance")  -- map units; live wr_radius/wr_scale,
//                                  not a guess
//   GetObject("HoveredWeapon", objectArg: PlayerPawn) -- the Weapon the
//                                  wheel is pointed at for that pawn, or
//                                  null
// =====================================================================
class wr_RigService : Service
{
	// (work order item 11, 2026-12-23: every ask from another mod searched for the ring by name. It is found once and
	// found again only when it is gone: a map's ring goes with its map, and a gone object reads as none.)
	private wr_Rig mRig;
	private wr_Rig Rig()
	{
		if (!mRig) mRig = wr_Rig(EventHandler.Find("wr_Rig"));
		return mRig;
	}

	// Neither the scope keyword nor the parameter defaults are restated
	// on an override -- both are inherited from Service's own virtual
	// declaration, and repeating either is a compile error, not a
	// harmless echo of it.
	override int GetInt(String request, string stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let rig = Rig();
		if (!rig) return 0;
		if (request == "IsOpen")   return rig.IsOpen() ? 1 : 0;
		if (request == "OpenHand") return rig.OpenHand();
		// Separate from IsOpen on purpose: the wheel can report open
		// before it has resolved WHERE it is. mAnchor is set once, lazily,
		// the first WorldTick after opening (wr_Rig: "if (!mHaveAnchor)
		// {...}") -- so a caller building on the SAME tic the wheel just
		// opened can read a real IsOpen=1 alongside a still-placeholder
		// (0,0,0) anchor, if the caller's own WorldTick happens to run
		// before the wheel's in that tic's handler order. A card built on
		// that placeholder bakes itself at the wrong point forever, since
		// nothing else triggers a rebuild afterward -- confirmed as the
		// actual cause of "the card never shows up at all".
		if (request == "HasAnchor") return rig.HasAnchor() ? 1 : 0;
		// RSQ (owner 11-13: "when we have the shieldsaw in hand i want to be able to select from the wheel with my offhand and
		// have it equip, the saw is fighting me"): tics since the Wheel last put a weapon in the OFF hand (-1 never). RSQ
		// ShieldSaw reads it, so a Wheel pick is the player putting the shield down, not a hand to pin back.
		if (request == "offhand.pick") return rig.mOffPickTic > 0 ? level.maptime - rig.mOffPickTic : -1;
		return 0;
	}

	override double GetDouble(String request, string stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let rig = Rig();
		if (!rig) return 0.0;
		if (request == "RingClearance") return rig.RingClearance();

		// The anchor's three components, not a Vector3 -- Service's typed
		// getters do not have one. AnchorX/Y/Z answer 0 together when the
		// wheel is closed (wr_Rig.Anchor() already folds that in), so a
		// caller checking IsOpen first never has to special-case "the
		// anchor is not real yet" a second time here.
		//
		// Stored in a local first -- ZScript will not dereference a field
		// straight off a function call's return value ("Unable to
		// dereference left side of X"), only off an actual variable.
		if (request == "AnchorX" || request == "AnchorY" || request == "AnchorZ")
		{
			Vector3 a = rig.Anchor();
			if (request == "AnchorX") return a.X;
			if (request == "AnchorY") return a.Y;
			return a.Z;
		}
		if (request == "AnchorYaw") return rig.AnchorYaw();
		return 0.0;
	}

	override Object GetObject(String request, string stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let rig = Rig();
		if (!rig) return null;
		if (request == "HoveredWeapon") return rig.HoveredWeapon(PlayerPawn(objectArg));
		return null;
	}
}

class wr_Rig : EventHandler
{
	// Geometry, all in map units.
	const RING_RADIUS   = 26.0;   // how far the panels orbit the wrist
	const RING_RISE     = 10.0;   // how far above it they sit
	const PANEL_W       = 15.0;
	const PANEL_H       = 11.0;
	const SPREAD_DEG    = 26.0;   // angle between adjacent panels
	const MAX_PANELS    = 9;
	// The pointer's volumetric cone lives on its OWN slot. Unslotted it took 0 and fought
	// RS_Lance there; the torch holds 1, the Lance keeps 0 (its fog look), the wheel 2.
	const VOLBEAM_SLOT  = 2;
	const TOUCH_RANGE   = 9.0;    // fingertip radius
	const HOVER_REPEAT  = 6;      // tics before a held hand re-triggers

	bool  mOpen;
	int   mRigHand;               // hand wearing the rig (1 = off)
	int   mPokeHand;              // hand doing the reaching (0 = main)

	Array<int>   mIds;
	Array<int>   mPlates;         // the visible card; mIds are the invisible hit quads
	Array<int>   mLabels;
	Array<int>   mIcons;
	Array<int>   mAmmos;          // the count under the name
	// CLASS<INVENTORY>, NOT CLASS<WEAPON>, since the ring stopped being only
	// weapons. Every Weapon IS an Inventory, so the weapon page pushes the
	// same values it always did and every downstream read still resolves --
	// the widening only costs a cast in the one place that genuinely needs a
	// Weapon back out (see HoveredClass).
	Array<Class<Inventory> > mTypes;

	// PARALLEL TO mTypes. Empty means "ask the class for its tag", which is
	// every weapon and every inventory item. The model page fills it, because
	// a model is not an actor at all and has no class to ask -- it is a row
	// on ModelSwapper's shelf, and its name is the only thing it has.
	Array<string> mCardLabel;
	Array<int>   mCardSlots;      // which slot each card stands for
	// Decided ONCE, in gatherWeapons(), from the weapon count against
	// wr_subcards_max -- not re-read as a live cvar elsewhere, because
	// whether THIS build of the ring collapsed is a fact about the cards
	// already spawned, not a setting that can change out from under them
	// mid-ring. expandSlot()'s dwell trigger reads this, not the cvar.
	bool         mFansEnabled;

	// RSQ WEAPONS AROUND THE WHEEL (owner 2026-11-17, wr_ring_layout): the three ways the weapons go round the ring.
	const LAYOUT_OWN     = 0;   // Every Weapon Its Own Card: no grouping, no limit
	const LAYOUT_CROWDED = 1;   // Group When Crowded: own cards up to wr_subcards_max weapons, past it slots with fans
	const LAYOUT_GROUP   = 2;   // Always Group (the default): the slots, a slot opens into a ring of its own weapons
	// RSQ GROUP BY SLOT (owner 2026-11-15; Always Group). Parallel to mTypes: what taking the card does.
	const ROLE_GUN  = 0;   // a gun: taking it puts it in the hand, as always
	const ROLE_SLOT = 1;   // a slot of two or more guns: taking it opens the slot (its guns on the ring)
	const ROLE_BACK = 2;   // the open slot's way back to the slots
	// RSQ ITEMS (owner 2026-12-23: "maybe we do an item wheel"; wr_q_items.zs)
	const ROLE_ITEMS = 3;  // the first ring's ITEMS card: taking it opens the ITEMS ring
	const ROLE_ITEM  = 4;  // an item: taking it uses one
	const ROLE_MORE  = 5;  // the ITEMS ring's next lot
	Array<int>   mCardRole;
	int          mSlotOpen;        // 0: the slots (or grouping off); else the slot on the ring, plus one
	int          mStickRimCard;    // the card the stick has been pushed to the rim on...
	int          mStickRimTics;    // ...for this many tics
	bool         mStickLatch;      // a push just opened or left a slot: nothing more until the stick comes back in
	double       mStickFull;       // the farthest the stick has been pushed yet (its "all the way out")
	// RSQ KEEP OUT OF WALLS (owner 2026-11-15, his pick 3, wr_walls): the ring's size against the walls round it (1 full
	// size; 0 before the first fit, read as 1), and where it would stand with no walls at all (the fit starts from there).
	double       mWallK;
	Vector3      mBaseAnchor;
	Array<int>   mCardColor;      // resolved once at build -- see cardColorFor()

	// The card's colour when nothing is happening to it. Not a constant, because
	// a dry weapon rests a different colour from a loaded one -- and hovering off
	// a card has to put back THAT colour rather than the one every card shares.
	Array<int>   mBaseColor;

	// Icon dimensions as fractions of the card, worked out once at spawn from the
	// texture's real shape. Two arrays because ZScript's dynamic arrays do not
	// take a Vector2.
	Array<double> mIconW;
	Array<double> mIconH;
	Array<double> mLabelH;        // measured so the name fits its card
	Array<double> mAmmoW;         // bezel width, from what the readout says
	// (The low-ammo flag, mLowAmmo / mSubLowAmmo, and its rows Low Ammo Below / Low Ammo Pulse went 2026-12-07: its
	// only use was SetBillboardGlow, which draws nothing on QuestZDoom, wr_q_shim.zs.)

	int mOpenTics;                // drives the grow-in

	Array<int> mAccents;          // the slot-coloured bar along the card's top
	Array<int> mGauges;           // BB_BAR: ammo as a proportion
	Array<int> mFaces;            // one painted canvas texture per card
	Array<int> mShadows;          // one dark quad behind each card
	Array<int> mSlotNums;         // the key you would press, on the card it maps to
	Array<int> mMarks;            // "you already have this", per card
	Array<int> mLockMarks;        // RSQ: the padlock on a card whose gun is locked to its holster (RSQ Tactical Rig)
	Array<int> mStackBadges;      // "+N", when this card is hiding others behind it
	Array<int> mSlotCount;        // how many weapons TOTAL share this card's slot
	// Parallel to mStackBadges/mSlotCount: true when a collapsed card's
	// slot has more than one weapon AND every one of them is dry. Read
	// once at badge-creation time to colour the "+N" red instead of its
	// usual neutral -- a player can see, before spending the dwell to
	// expand a fan, whether there is any point.
	Array<bool> mSlotAllDry;
	Actor      mLight;            // one dynamic light, on the hovered card
	int        mLightGrace;       // tics spent pointing at nothing, before the light actually goes out
	Vector3    mLightLastPos;     // where it was, so a graced tic has somewhere to sit
	color      mLightLastHue;
	Array<Actor> mModels;         // a real weapon model per card, when enabled
	Array<double> mCardMul;       // RSQ: each card's size now, easing to PICK_BIG / PICK_NEXT / PICK_NEXT2 / PICK_NEXT3 around the picked card
	Array<double> mModelFit;      // RSQ: per model, the scale that fits it on its card
	Array<double> mModelDrop;     // RSQ: ...and how far below the card's centre its base sits, at that scale
	Array<double> mModelCX;       // RSQ: a mesh prop's middle off its origin, forward and left at scale 1 (wr_CardProp)
	Array<double> mModelCY;

	// ONE GROUP PER CARD, so a card is an object rather than six loose quads.
	//
	// The group carries an origin and a scale, and the ENGINE resolves the
	// animation per frame -- not at script's 35Hz, which is what the hand-rolled
	// grow was doing and why it stepped. Growth eases out with a slight
	// overshoot and collapse eases in; that curve belongs to the engine and is
	// not a parameter, which is fine, because it is a better curve than the one
	// that was here.
	Array<int> mGroups;
	int mFanGroup;

	// Tics left in the collapse. The billboards outlive closeRig by exactly this
	// long so the ring can fold away instead of blinking out; everything else --
	// the weapon, the laser, the sticks, bullet time -- is handed back
	// immediately, because none of that should wait on an animation.
	int mClosingTics;

	// Set for the closes that cannot afford to linger -- death, level end, and
	// re-opening on the other hand. A ring folding away while the next one is
	// already growing would leave two rings on screen and two sets of handles
	// racing each other to be freed.
	bool mHardClose;

	// Whether the fog slab is ours right now. Tracked rather than assumed,
	// because there is no getter and clearing one we never took would wipe a
	// map's own mist.
	bool mFogHeld;
	bool mBeamHeld;
	bool mSweepHeld;

	// Shapes are a slot allocator, not a global slot, so this one is genuinely
	// ours and -1 means we hold none. Still released explicitly: the allocator
	// wraps and overwrites rather than refusing when it runs out, so a leaked
	// slot is a slot somebody else silently loses later.
	int mShapeSlot;
	bool mWaveHeld;

	// Where each card ended up this tic, so the commit burst can be thrown from
	// the card rather than from the hand. Recorded during layout because that is
	// the only place the position exists -- and read during commit, which
	// happens before the ring is torn down.
	// THREE ARRAYS, NOT ONE OF VECTOR3.
	//
	// ZScript's dynamic arrays take integral base types only -- Array<Vector3>
	// is rejected outright, exactly as Array<Vector2> is for the icon sizes
	// twenty lines up. Read cardPos() rather than indexing these directly.
	Array<double> mCardX;
	Array<double> mCardY;
	Array<double> mCardZ;

	// Which card is flipping as the ring folds, and how long is left of it.
	// Two indices, one clock: a ring index and a fan index are both just
	// "0, 1, 2...", so one field could not say WHICH 2 was taken. Only one
	// thing is ever taken per ring-open, so the clock stays shared.
	int mFlipCard;
	int mSubFlipCard;
	int mFlipTics;

	// THE DATA SHEET -- FAKE, ON PURPOSE, FOR NOW.
	//
	// A single larger panel parked beside the ring. Every value on it is a
	// hardcoded string: this exists to be LOOKED AT in a headset, so the
	// border, the row spacing, the colours and the text size can be judged
	// before any of it is wired to a real weapon. Nothing here reads the
	// hovered card yet.
	int          mSheetPlate;

	// THE SHEET'S OWN HIT TARGET. The visible plate is BBFL_NOHIT and must
	// stay that way -- it sits in the middle of the ring and would otherwise
	// steal reaches meant for cards. So the same trick the cards already use:
	// an invisible quad does the hitting, the visible plate stays unhittable.
	int          mSheetHit;

	// WHICH PAGE THE RING IS SHOWING. Point at the sheet and pull to go
	// forward, alt-fire to go back -- one hand owns the whole interaction,
	// which is why neither is a new keybind: both read the fire buttons you
	// have already bound, the same way selecting a card does.
	int          mPage;
	int          mSheetAccent;
	int          mSheetTitle;
	Array<int>   mSheetRows;
	Array<string> mSheetText;   // RSQ: what each used row says this pass (blankRestOfSheet sizes them all to the widest)
	Array<bool>   mSheetLab;    // RSQ: that row's words go gold
	Array<int>   mSheetBars;
	// Which weapon the rows currently describe, so the sheet is rebuilt when
	// the selector moves and NOT every tic. BB_TEXT carries its string at
	// creation and UpdateBillboard cannot change it, so a text change means
	// destroying and recreating the row billboards -- cheap once per hover,
	// wasteful thirty-five times a second.
	Class<Weapon> mSheetShown;
	bool          mSheetValid;
	// Last tic the sheet's rows were restrung, so live countdowns can be
	// refreshed on a cadence instead of only when the weapon changes.
	int           mSheetBuiltTic;
	// The same, for the inspect card, which has no lock timer at all.
	int           mInspectBuiltTic;
	// What the card was last filled AGAINST, so switching the held weapon or
	// flipping between sheet and compare rebuilds it -- see tickInspect.
	Weapon        mInspectMine;
	bool          mInspectCompare;
	int           mSheetUsed;     // pool slots carrying a row this pass

	// The fan that opens out of a multi-weapon slot.
	Array<int>   mSubIds;
	// The fan's hit quads, one per sub-card. Separate from the plate for the
	// reason spawnPanels states: a billboard draws taller than it is authored,
	// so a quad that is both picture and target has dead bands you can see.
	Array<int>   mSubHits;
	Array<int>   mSubIcons;
	Array<int>   mSubAmmos;
	Array<int>   mSubLabels;
	Array<double> mSubIconW;
	Array<double> mSubIconH;
	Array<int>    mSubAccents;
	Array<int>    mSubMarks;
	Array<int>    mSubBase;      // resting colour, so hover-off restores the right one
	Array<double> mSubAmmoW;
	Array<double> mSubLabelH;
	Array<Class<Weapon> > mSubTypes;
	Array<int> mSubKind;          // RSQ Grenade's kind on a fan card (-1 a weapon card): addSubCard
	// A SUBCARD IS A CARD, PART TWO. mSubBase is the DRY-AWARE resting colour
	// (COLOR_DRY when empty) -- correct for the plate, wrong for a light or a
	// spark burst, which should glow the weapon's true hue even when the gun
	// they belong to is empty. mCardColor is main's equivalent raw array;
	// this is that array's sub-card counterpart.
	Array<int>    mSubColor;
	// Reassembled the same way cardPos() reassembles mCardX/mCardY/mCardZ --
	// ZScript dynamic arrays take integral base types only, so Array<Vector3>
	// does not compile here any more than Array<Vector2> does for icon sizes.
	Array<double> mSubX, mSubY, mSubZ;

	// THE CONSTELLATION'S OWN TWO EXTRAS, both empty and untouched unless
	// wr_constellation is on -- see layoutExpansion's constellation block.
	//
	// mSubLines: one BB_SEAM per satellite, drawn hub-to-star. A seam is a
	// glowing slit whose shader deliberately has no progress term of its own
	// ("the easing, the pause and the reverse all belong to the caller",
	// doombase.zs), which is exactly what a line that draws ITSELF outward
	// from the hub needs -- the width is animated by this file, per tic.
	Array<int>    mSubLines;

	// mStars: the decorative background field. Not cards, not selectable,
	// never hit-tested -- they exist to make the expansion read as a piece of
	// sky rather than a scatter plot. Their count is wr_stars.
	Array<int>    mStars;
	Array<double> mStarX, mStarY;   // fixed offsets in the view plane, per star
	Array<int>    mStarHue;

	//==========================================================================
	// INSPECT MODE -- the data card WITHOUT the ring.
	//
	// The sheet has only ever existed inside the wheel, which makes it
	// useless for the thing it is best at: deciding whether the gun on the
	// floor is better than the one in your hand. You cannot open the wheel
	// AT a weapon in the world -- the wheel shows what you already own.
	//
	// So this is the same sheet, summoned by pointing at a weapon instead.
	// The engine already tracks what each hand's laser is resting on, per
	// hand, every frame (LaserTraceTargetMain/Off -- the same fields
	// RS_Headshots reads to tint the beam), so no new trace is cast and no
	// new engine work was needed.
	//
	// DWELL, NOT INSTANT. Sweeping an arm across a room full of pickups
	// would otherwise flash a card at every one. wr_inspect_dwell tics of
	// rest on the same weapon before it appears -- the same reasoning, and
	// the same shape, as the fan's own dwell.
	// THE COMPARISON CARD'S OWN BILLBOARDS.
	//
	// A separate, wider plate rather than the ordinary sheet with extra rows,
	// because a comparison is a different SHAPE of information: two values
	// per line, which one string per row cannot lay out. Text billboards
	// centre their text and offer no alignment control, so real columns mean
	// real separate billboards -- three pools, each centred within its own
	// narrow strip, which reads as aligned columns.
	Array<int> mCmpLabel;    // stat name, left column
	Array<int> mCmpA;        // the weapon being inspected, middle column
	Array<int> mCmpB;        // what that hand is holding, right column
	int mCmpPlate, mCmpAccent, mCmpTitle, mCmpSub, mCmpHeadA, mCmpHeadB;
	int mCmpUsed;

	// ACTOR, NOT WEAPON, and that is the whole point of the pickup path
	// below: some mods never leave a real weapon lying on the floor. Lithium
	// deletes any unowned weapon actor outright and drops a slot-generic
	// stand-in instead, so a Weapon-typed target could never see one.
	Actor mInspectWpn;       // what is currently being inspected, if anything
	Actor mInspectCand;      // what the laser is resting on right now
	int    mInspectTics;     // how long it has rested there
	int    mInspectHand;     // which hand is pointing (0 main, 1 off)

	// Tics since the current expansion opened. The fan itself needs no such
	// counter -- AnimateBillboardGroup hands its whole easing job to the
	// engine -- but the constellation's lines are drawn by THIS file, one
	// ResizeBillboard per tic, so they need to know how far along the opening
	// actually is. Reset by expandSlot, cleared by collapseSlot.
	int mFanTics;
	int mRebuildTics;             // commitModel: rebuild the page this many tics from now
	Array<int>    mSubShadows;
	Array<int>    mSubGauges;
	int mExpanded;                // index into mIds, or -1
	// (2026-12-12 code read: mLastPicked[10], the per-slot last pick, went: it was written on every pick and never
	// read. The card's face comes from the last-used order (WH4, promoteLastPicked), now kept in wr_Memory.)
	int mDwellTics;               // how long the hover has sat on one card
	int mCollapseGrace;           // consecutive tics on a genuine off-fan
	                               // hit -- see updateHover's own comment

	// TEMPORARY -- paintFace's own wr_debug prints, throttled to the first
	// tic after each ring-open instead of every tic repaintFaces runs (which
	// is every tic the ring is open, one call per card -- unthrottled this
	// flooded the console past readable, which is why the first debug pass
	// asking for these numbers came back as "WHERE").
	bool mDebugPainted;

	bool  mWantAutoOpen;
	Vector3 mAnchor;              // the ring centre, out in front of the hand
	double  mAnchorYaw;
	bool    mHaveAnchor;
	// A ceiling on ringR (below), set once alongside mAnchor from side
	// traces the forward-only wall check can't see -- a wall to the
	// player's LEFT or RIGHT of where the ring opened. -1 means "no cap
	// found"; 0 is a real, reachable cap (a wall close enough that the
	// margin-adjusted distance floors to zero), so it cannot double as
	// the sentinel. ringR only ever shrinks toward this value, never
	// grows past its own count-driven sizing because of it.
	double  mMaxRingR;
	// The ring's ACTUAL current radius, written once per layout() pass --
	// see the note there ("Ring radius grows with the count so the cards
	// never crowd"). RingClearance() reads this instead of wr_radius
	// alone, so a caller parking something beside the ring gets the
	// count-grown extent, not just the tuned base value. 0 until the
	// first layout() runs, which RingClearance() treats as "use the base
	// radius" rather than as a real, collapsed ring.
	double  mLastRingR;
	// mAimYaw/mAimPitch/mHaveAim went with the angular gain that used them.
	int mHovered;                 // billboard id under the poking hand, 0 = none
	int mOffHit;                  // billboard id under the OFF hand's own beam, 0 = none (its alt fire: InputProcess)
	int mHoverTics;
	Vector3 mLastPoke;
	bool mHavePoke;
	int  mLockTics;
	// One-shot guard for the idle-close warning haptic (WorldTick).
	// NOT compared against mLockTics by equality -- wr_locktics and
	// wr_warn_tics are both live-tunable sliders, and a countdown that
	// can start AT OR BELOW its own warning threshold would never pass
	// through exact equality with it. This flag instead fires once the
	// first tic mLockTics is inside the window, however it got there,
	// and resets everywhere mLockTics itself resets.
	bool mWarnedThisOpen;
	bool    mTouching;            // hand is physically inside a card
	// HOW FAR IN FRONT OF THE HAND THE REACHING FINGERTIP SITS, frozen with
	// the anchor. See the touch query in WorldTick for why this exists.
	double  mTouchReach;
	bool    mBtOn;                // we are the ones holding bullet time on

	//==========================================================================
	// THE ONLY THING ANOTHER MOD IS INVITED TO ASK.
	//
	// A weapon stat card -- or anything else that wants "what is the
	// player looking at right now" -- reaches the rig through
	// EventHandler.Find("wr_Rig"), the same way every RS_Main handler
	// finds every other one, and gets exactly three answers: is it open,
	// which hand, and what would commit() equip if pressed right now.
	// Every field above this line stays exactly as unowned as it was --
	// this is the one door, not a hole in the wall.
	//==========================================================================
	bool IsOpen() const   { return mOpen; }
	int  OpenHand() const { return mRigHand; }   // 0 = main, 1 = off -- same as mHand elsewhere in RS

	// Where the ring itself actually is. Resolved ONCE at open and held
	// fixed for as long as the wheel stays open -- see the gate at
	// "if (!mHaveAnchor)" below -- so a caller reading this every tic is
	// not fighting a moving target, only a closed-wheel one (mHaveAnchor
	// false, both calls return the zero vector / zero yaw).
	Vector3 Anchor() const     { return mHaveAnchor ? mAnchor : (0, 0, 0); }
	// Whether Anchor()/AnchorYaw() are answering real data or the
	// placeholder. Open and anchored are NOT the same tic: mHaveAnchor is
	// set lazily on the first WorldTick after the wheel opens, so IsOpen
	// can read true for one tic before this does.
	bool    HasAnchor() const { return mHaveAnchor; }
	double  AnchorYaw() const  { return mHaveAnchor ? mAnchorYaw : 0.0; }

	// The class a press would equip right now -- pulled out of commit()
	// rather than duplicated next to it, so this can never answer a
	// question commit() itself would answer differently. A card from an
	// open fan names one specific weapon; the slot's own card names its
	// first, checked second because a fan's parent card stays hittable
	// while the fan is open and the fan is the more specific answer.
	Class<Weapon> HoveredClass() const
	{
		if (mTestCard) return mTestCard;   // RSQ TEST: wr_test_pick
		if (!mOpen || mHovered == 0) return null;

		int sub = subIndexOf(mHovered);
		if (sub >= 0 && sub < mSubTypes.Size())
			return mSubTypes[sub];

		int index = cardIndexOf(mHovered);
		if (index < 0 || index >= mTypes.Size()) return null;
		if (roleOf(index) == ROLE_ITEMS) return null;   // RSQ ITEMS: a gadget may be the card's face; it is no one gun

		// Null on a non-weapon page, and that is the useful answer rather
		// than a limitation: every weapon-shaped path downstream (the sheet's
		// stat rows, commit's equip) asks this first, so an inventory item or
		// a model simply never reaches code that would not know what to do
		// with it.
		return (class<Weapon>)(mTypes[index]);
	}

	// The actual instance, resolved against the asking player's own
	// inventory -- the ring only ever shows what pmo already carries, so
	// null here means the wheel is closed or nothing is hovered, not
	// "hovering something they don't own".
	Weapon HoveredWeapon(PlayerPawn pmo) const
	{
		let want = HoveredClass();
		if (!want || !pmo) return null;
		return Weapon(pmo.FindInventory(want));
	}

	// How far the ring's own geometry actually reaches from the hand,
	// right now -- not the RING_RADIUS constant above, which nothing at
	// runtime reads any more. A caller parking something beside the ring
	// (a stat card, say) needs the LIVE number: wr_radius and wr_scale
	// are both player-tunable, so a fixed guess is correct for exactly
	// one setting and wrong for every other.
	//
	// Includes half a panel's own width, because the ring's edge is
	// where the PANELS end, not where their centres orbit.
	// "Ensure the data card can dynamically shift further away in the
	// event the wheel populates with more cards." mLastRingR IS that --
	// layout()'s own live radius, grown past the tuned base whenever the
	// count needs it (see the note there: "eight fit at the tuned
	// distance, twelve push out to keep the same gap between them"). The
	// static wr_radius*wr_scale is only the FLOOR that formula starts
	// from, so reading it alone under-clears a ring that has grown.
	// Falls back to that floor before the first layout() has ever run
	// (mLastRingR still 0), which is the correct answer for an
	// as-yet-unbuilt ring anyway.
	double RingClearance() const
	{
		double baseRadius = cv("wr_radius", 5.0) * ringSc();
		double radius = (mLastRingR > 0.0) ? mLastRingR : baseRadius;
		double panelHalfW = cv("wr_panel_w", 4.2) * ringSc() * 0.5;
		return radius + panelHalfW;
	}

	// RSQ GROUP BY SLOT helpers
	int ringLayout() const { return clamp(int(cv("wr_ring_layout", LAYOUT_GROUP)), LAYOUT_OWN, LAYOUT_GROUP); }
	bool groupBySlots() const { return mPage == PAGE_WEAPONS && ringLayout() == LAYOUT_GROUP; }
	int roleOf(int i) const { return (i >= 0 && i < mCardRole.Size()) ? mCardRole[i] : ROLE_GUN; }
	int roleOfId(int id) const { return id == 0 ? ROLE_GUN : roleOf(cardIndexOf(id)); }
	// the slot on the ring (-1: the slots)
	int OpenSlot() const { return mSlotOpen - 1; }
	int backCardIndex() const { for (int i = 0; i < mCardRole.Size(); ++i) if (mCardRole[i] == ROLE_BACK) return i; return -1; }

	// RSQ KEEP OUT OF WALLS: Size (wr_scale) times the ring's fit to the walls round it. Everything the ring sizes by
	// Size reads this instead, so a ring shrunk to a gap is the same ring, smaller: cards, sheet, models and reach.
	static double wallK()
	{
		let r = wr_Rig(EventHandler.Find("wr_Rig"));
		return (r && r.mWallK > 0.0) ? r.mWallK : 1.0;
	}
	static double ringSc() { return cv("wr_scale", 1.0) * wallK(); }


	// (work order item 11, 2026-12-23, codereads/Wheel.md section 8: this file was 11,534 lines and one class. The class is
	// split by job, MOVED and not rewritten; each part is an `extend class wr_Rig` in its own file, in this order:
	//   wr_ring_open.zs    THE RING, OPENED AND CHOSEN FROM: open and close, the pages, the buttons and keys.
	//   wr_sheet.zs        THE SHEET: the data card's rows, from the readers (Doom, Gun Bonsai, LegenDoom, the series) and the stat rows.
	//   wr_cards.zs        THE CARDS: what goes on the ring (weapons, items), each card's art, color and label.
	//   wr_ring_place.zs   THE RING, PLACED: following the wrist, its size, keeping out of walls, the layout.
	//   wr_inspect.zs      INSPECT AND COMPARE: the sheet without the ring, pickup stand-ins, the comparison card.
	//   wr_ring_reach.zs   THE RING, REACHED INTO: the tic, the hands on the ring, taking a card.
	// What stays here: the constants and fields, inspect mode's fields, and what another mod may ask.)
}

// WR_TestPlayer lived here and now lives in RS_WeaponWheel_dev, because
// AddPlayerClasses is global: registering a debug pawn put "Rig Test" in the
// New Game class list of every game this mod was loaded with.


// Carrier for the hovered card's light.
//
// An actor only because A_AttachLight is an actor method -- there is no way to
// hang a dynamic light on a billboard, which is what this actually wants to be.
// Nothing about it participates in the world: no collision, no gravity, no
// thinking, nothing drawn.
class WR_CardLight : Actor
{
	Default
	{
		+NOINTERACTION;
		+NOBLOCKMAP;
		+NOGRAVITY;
		+NOTONAUTOMAP;
		+DONTSPLASH;
		RenderStyle "None";
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

// RSQ KEEP OUT OF WALLS: the ring's wall rays (wr_Rig.wallRoom). Walls, floors and ceilings stop them, actors do not.
// A copy of RSQ VisualRewards' RSQVR_WallTracer (words.zs), not a link: the Wheel loads and plays alone.
class wr_WallTracer : LineTracer
{
	override ETraceStatus TraceCallback()
	{
		if (Results.HitType == TRACE_HitActor) return TRACE_Skip;
		return TRACE_Stop;
	}
}

// RSQ GROUP BY SLOT: the BACK card's class. Never given to anyone; it only gives the card a class to stand for, so the
// card code that asks a card's class (and casts it to a weapon, getting none) has one.
class wr_BackCard : Inventory
{
	Default
	{
		Tag "BACK";
		+INVENTORY.UNDROPPABLE
	}
}

// 2026-12-12 code read: THE WHEEL'S PER-SESSION MEMORY. WH4's last-used order (a slot card's face in Always Group is the
// gun last in a hand) and the double tap's "gun before the last pick" lived on wr_Rig, a level handler, so every map
// change wiped them: slot cards went back to the slot's first gun and a double tap did nothing until a new pick. A
// StaticEventHandler outlives the map. It is not saved, so it forgets on a new game and on a load: the order is stamped
// in level.totaltime, which a load or new game winds back (a stamp from the future would outrank every real one), and
// the weapons it points at belong to the pawn that was there (a destroyed one reads null; swapToPrevious also checks
// the owner). WorldLoaded's backwards check covers any other wind-back (a death's restart).
class wr_Memory : StaticEventHandler
{
	Array<Class<Weapon> > mUseCls;   // WH4: each gun that has been in a hand, and the last time it was (totaltime)
	Array<int>            mUseAt;
	Weapon mPrevWeap[2];             // what each hand held before its last pick off the ring
	int    mLastPickHand;

	static wr_Memory Get() { return wr_Memory(StaticEventHandler.Find("wr_Memory")); }

	static void Remember(Weapon held, int hand)
	{
		let m = Get();
		if (!m || hand < 0 || hand > 1) return;
		m.mPrevWeap[hand] = held;
		m.mLastPickHand = hand;
	}

	void Forget()
	{
		mUseCls.Clear(); mUseAt.Clear();
		mPrevWeap[0] = null; mPrevWeap[1] = null; mLastPickHand = 0;
	}

	override void NewGame() { Forget(); }

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame) { Forget(); return; }
		for (int i = 0; i < mUseAt.Size(); ++i) if (mUseAt[i] > level.totaltime) { Forget(); return; }
	}
}

// RSQ HOLD THE TURN, LAST (2026-12-12 code read; wr_Rig.turnTick): the ring's hand-back of a stick turn runs here, after
// every other handler's WorldTick, so every hand reader in the series sees the snap and the hand-back as two plain yaw steps.
// Only WorldTick: the ring's input, drawing and the rest stay in wr_Rig's own place in the order.
class wr_TurnBack : EventHandler
{
	override void OnRegister() { SetOrder(1000000); }

	// (work order item 11, 2026-12-23: the ring is found once a map, not searched for by name every tic. Both handlers are
	// this map's and go together with it.)
	transient wr_Rig mRig;
	override void WorldTick()
	{
		if (!mRig) mRig = wr_Rig(EventHandler.Find("wr_Rig"));
		if (mRig) mRig.turnTick();
	}
}
