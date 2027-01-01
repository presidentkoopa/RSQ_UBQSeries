// RSQ Saber -- THE SABER: held, shown, lit and moved; thrown from the hand and caught; the sabers in the world and at the hip.
// (work order item 16, 2026-12-23, codereads/QuestSaber.md section 8: zscript.txt was one file of 7,900 lines. It is
// split into five parts by job, MOVED and not rewritten; zscript.txt keeps the shared small things and the handlers.)


// ==========================================================================================================
// THE SABER
// ==========================================================================================================
class UBQS_SaberBase : Weapon abstract
{
	mixin UBQS_CarryArms;
	int  frameNow;            // the frame on screen (UBQS_Data), which decides the pose and whether it is lit
	bool back;                // the second blade, out of the pommel
	int  slashNo;             // alternates the two slashes
	int  altHold;             // tics the second button has been held (alt = tap: blade / hold: throw)
	UBQS_Thrown thrown;       // out of the hand (in the air, or lying somewhere); null in the hand
	// GUN BONSAI MELEE UPGRADES. The Gun Bonsai VR patch answers RSQ_MeleeUpgradeService by name with
	// this saber's level in each (UBQS_Upg); without the patch every one reads 0 and nothing below
	// changes anything. Read once a second, not per cut.
	int  upgTic, uMomentum, uRiposte, uPierce, uThrow;
	// THE SABER TREE (GBOVR_TREES.md 4.2, 2026-11-02). gbOn: the patch is loaded, so the saber's own options that became
	// upgrades (lock-on targets, hit-stop, blade length) read the levels instead; without it they are what they were.
	bool gbOn;
	int  uBM, uBarrage, uReturning, uStrike, uKyber, uPoint, uRunThrough;
	int  uRtS, uGuided, uPrecog, uDouble, uCross, uClash;
	int  uDeflector;		// Gun Bonsai VR: 0 = the blade STOPS a shot (block, free) but does not send it back (deflect, earned)
	int  crossBoltTic;        // CROSS GUARD: one return bolt a tic
	Actor impaled;            // RUN THROUGH: what is held on the blade, and until when
	int   impaleUntil;
	int  momTics, momQuiet;   // Momentum: tics the blade has kept moving, and tics it has been still
	int  primedUntil;         // Riposte Edge: a block primes the next cut until this tic
	int  lastFastTic;         // the last tic the blade was swung hard (a swung blade blocks surely)
	int  burnQuiet, swingQuiet, flashTics;
	bool humming;
	private Vector3 lastTip, lastBase;
	private Vector3 lastPom;  // the pommel a tic ago: the second blade's base, so its sweep has its own arc
	// THE BLADE AS IT WAS A FULL TIC AGO. lastBase/lastTip are overwritten at the end of DoEffect,
	// and the engine runs every P_PlayerThink before WorldTick and before RunThinkers, so by the
	// time a monster fires they already hold THIS tic's blade -- the muzzle stop had nothing left
	// to sweep against and tested a frozen blade while the shot was tested live. The harder you
	// parried, the less a parry worked. These keep the tic before it.
	// (RS_ShieldSawQ walks its guard plate the same way: guard.zs PlateTravel and StopsHitscan.)
	private Vector3 prevTip, prevBase;
	private bool    prevOk;
	private bool    lastOk;
	private int     lastTic, prevTic;	// level.maptime when lastTip / prevTip were recorded
	// THE BLADE ONE TIC BEFORE THE TIC WE ARE IN, WHOEVER ASKS AND WHENEVER IN THE TIC. Players
	// think first (STAT_PLAYER), so a monster's hitscan, a claw or a missile touching you runs AFTER
	// this saber's DoEffect has already stored this tic's blade in lastTip -- and ParryGain measured
	// the blade's step as now minus now: 0, a block, never a parry, against every real monster
	// (rig 2026-10-31: 0 parries in N real zombieman shots stopped by a thrust that moved the tip
	// 6.9 units a tic toward the shooter). Only the test probe, firing from the WorldTick before
	// the player moves, ever saw the real step. lastTic says which sample is the tic before:
	// lastTip if DoEffect has not run yet this tic, prevTip if it has. Older than one tic is no
	// sample at all (a gap, a load), so a parry is never measured across more than one tic.
	private Vector3 befBase, befTip;
	private int     befTic;
	private bool BladeBefore()
	{
		if (lastTic == level.maptime) { befBase = prevBase; befTip = prevTip; befTic = prevTic; return prevOk && prevTic == level.maptime - 1; }
		befBase = lastBase; befTip = lastTip; befTic = lastTic;
		return lastOk && lastTic == level.maptime - 1;
	}
	String TicOrder() { return lastTic == level.maptime ? "AFTER-player" : "BEFORE-player"; }	// ubqs_diag 3
	// WHAT THE BLADE TELLS ANOTHER MOD (UBQS_SaberService "blade.*", 2026-12-24): this tic's swing as the cut reckons it, and the tip's own step
	double tellEff;
	Vector3 tellStep;
	int tellTic;
	private Array<Actor> cutWho;
	private Array<int>   cutWhen;
	private Array<UBQS_Light> glow;   // the blade's own lights (1-3, ubqs_lights)
	private UBQS_Light flash;         // hits, blocks, clashes, burns: one light, reused

	Default
	{
		Weapon.SlotNumber 1;
		Weapon.SelectionOrder 2100;
		Weapon.Kickback 0;
		Weapon.BobStyle "Smooth";
		+WEAPON.MELEEWEAPON
		+WEAPON.NOALERT
		+WEAPON.AMMO_OPTIONAL
		+WEAPON.NOAUTOAIM
		+WEAPON.NOAUTOFIRE
		+WEAPON.NODEATHINPUT	// TickPSprites still runs CheckWeaponFire on a corpse without this
		// THE ENGINE'S HAND SWITCH IS REFUSED FOR BOTH SABERS (the owner, 2026-11-27 10:22: "moving offhand
		// saber into main hand with keypresses crashes the game anway, it's not supposed to move."; 10:57:
		// "finish the saber fix"). His rule since 10-02 (DoEffect) only put bOffhandWeapon back; nothing
		// stopped the move. The standard controls' double Y / double B are `switchhand 1` / `switchhand 0`,
		// which call PlayerPawn.SwitchWeaponHand (player.zs:2488): it takes the weapon from the hand NOT
		// named, empties BOTH hands, flips that weapon's bOffhandWeapon and raises it in the other hand,
		// then raises PickNextWeapon's choice in the hand it left. The very first thing it tests is this
		// flag on the weapon to be moved (player.zs:2491) -- set, the whole function does nothing: no hand
		// emptied, no flag flipped, no psprite touched, the other hand's weapon left as it was. Nothing else
		// in the engine reads the flag (weapons.zs:99, a ZScript flagdef in qzd17.3).
		// WHY IT CRASHED (read from the code, not reproduced): DoEffect flips the moved saber's flag back the
		// next tic, so A_Raise (weapons.zs:329) picks the layer of the hand it is NOT in -- the other
		// weapon's -- and at the top sets this saber's Ready state on it (weapons.zs:343). That layer's
		// caller is the other weapon, and the engine aborts the first saber action run there
		// (info.cpp:143-145, "Invalid class ... UBQS_SaberBase expected"). With nothing in that hand the
		// raise never finishes instead and the hand is stuck.
		+WEAPON.NOHANDSWITCH
		Inventory.PickupMessage "You got a lightsaber!";
		Inventory.PickupSound "ubqs/catch";
		// The saber's picture where a mod shows the item in your hand (Gun Bonsai VR's status card read the Spawn
		// sprite UBPK A, an empty 8x8 model stand-in, and drew a blank card). Same PNG as RSQ Wheel's saber card.
		Inventory.Icon "WRISABER";
		Tag "Lightsaber";
		Obituary "%o was cut down by %k's lightsaber.";
	}

	// ---- settings --------------------------------------------------------------------------------------
	double UF(Name n, double fb) { return UBQS_Data.F(owner, n, fb); }
	int    UInt(Name n, int fb)  { return UBQS_Data.I(owner, n, fb); }
	// THE SIZE INDEX, RESOLVED ONCE A TIC. UBQS_Data.F is an uncached CVar.GetCVar by string name, and this is
	// the hottest accessor in the file: BladeBase, BeamAlong, FullLen, BladeLen, the glow width, SpriteNow,
	// A_UBShow and A_UBGlow all call it, six or more times a tic. DoEffect fills cSize1 and nothing below
	// reads a cvar per call. cSize1 is SizeIdx() + 1, so a zero-initialised field means "not resolved yet"
	// and the live path still answers before the first DoEffect. This is a NET WIN: today's single read
	// happened once per call, not once per tic.
	// ubqs_size_off -1: the off hand is the same length as the main hand. Above 0 it is its own length (a
	// shoto in the off hand) -- all five sizes are already baked for BOTH saber classes (522 MODELDEF blocks
	// each), so there is no asset work. ubqs_color_off was the only per-hand setting in the mod; this is its
	// sibling.
	private int cSize1;
	int SizeIdx() { return cSize1 > 0 ? cSize1 - 1 : ResolveSizeIdx(); }
	private int ResolveSizeIdx()
	{
		double s = bOffhandWeapon ? UF("ubqs_size_off", -1.0) : -1.0;
		if (s <= 0.0) s = UF("ubqs_size", 1.0);
		int best = 2;
		double d = 99;
		for (int i = 0; i < 5; i++)
		{
			double dd = abs(UBQS_Data.Size(i) - s);
			if (dd < d) { d = dd; best = i; }
		}
		// KYBER ATTUNEMENT (Gun Bonsai VR): the five lengths as levels, the row's length the floor
		if (uKyber > 0) best = max(best, min(uKyber, 4));
		return best;
	}
	int ColIdx() { return clamp(UInt(bOffhandWeapon ? 'ubqs_color_off' : 'ubqs_color', 0), 0, UBQS_Data.NCOL - 1); }
	// THE HAND BEAM'S OVERLAY LAYER, named once because two functions need to agree on it: A_UBShow asks
	// whether the layer is up, A_UBGlow creates and fills it. Drawn AFTER both sabers (the off hand's saber
	// is layer 1000000), so a glow can never black out a blade drawn after it.
	int GlowLayer() { return bOffhandWeapon ? 2000052 : 2000051; }
	int RgbNow() { return UBQS_Data.Rgb(ColIdx()); }
	// THE TUBE (build 50): off by default -- the world glow is the blade, and the hand keeps the hilt and a short
	// hilt only (K). ubqs_blade_tube 1: the solid hand-layer tube instead.
	String SpriteNow()
	{
		// K = the hilt only (the owner, 10-01: "the saber beam must be pure energy"). The solid tube (S) and the hilts with a
		// stub of blade (L, M, N) were never drawn after that; their pictures, model blocks and stub models went 2026-12-22.
		return String.Format("K%d%s%s", SizeIdx() + 1, UBQS_Data.Col(ColIdx()), back ? "D" : "S");
	}

	// ---- what the psprite shows: this saber's size / colour / blades, at frame f -------------------------
	action void A_UBShow(int f)
	{
		if (invoker.thrown) f = 18;   // S: out of the hand, nothing drawn
		invoker.frameNow = f;
		A_UBHand(f);
		let psp = player.FindPSprite(invoker.bOffhandWeapon ? PSP_OFFHANDWEAPON : PSP_WEAPON);
		if (!psp) return;
		// psp.alpha is IGNORED on a layer without these, so HideWhileAway could not hide the hilt
		// without them. Set here rather than once at Select, because the engine recreates the
		// weapon layer on every raise and the flags do not survive that.
		A_OverlayFlags(invoker.bOffhandWeapon ? PSP_OFFHANDWEAPON : PSP_WEAPON,
			PSPF_ALPHA | PSPF_FORCEALPHA, true);
		// THE TWO BEAMS, BOTH KEPT AND BOTH SWITCHABLE (the owner, 10-01: "may as well have a worldsaber and
		// a pspritelayer saber like we do now"). ubqs_hand_glow > 0: the beam is drawn as an additive HUD
		// layer of this saber, from the controller, so it cannot lag by construction. 0 (the default) is what
		// ships today: the beam as world actors (ubqs_blade_glow). Both can be on at once.
		// A_UBGlow, models/ubqs/ubqs_glow.md3, its eight skins, its 160 MODELDEF blocks and its 1680 G*
		// sprite frames were ALL already in the shipped pk3 with no call site at all. This is that one call.
		// CALLED ABOVE THE BLANKING BELOW, not after it: the blanking returns early whenever the hilt is
		// in the world, which would make the hand beam silently unavailable in exactly the configuration
		// it is most useful in -- a world hilt with a zero-lag beam on it.
		// The FindPSprite half is what lets A_UBGlow blank a layer already up the moment the slider hits 0.
		if (1.0 /* fixed: was ubqs_hand_glow, never a setting */ > 0.01 || player.FindPSprite(invoker.GlowLayer())) A_UBGlow(f);
		// THE PSPRITE DRAWS NOTHING WHILE THE SABER IS IN THE WORLD -- but the LAYER STAYS ALIVE.
		// A_WeaponReady, A_Raise and A_Lower drive the whole ready / draw / holster handshake through this
		// psprite, and PoseTick reads its y back out for the draw-and-holster rotation, so deleting the
		// layer would break the weapon and not just the picture. Blanking it by FRAME changes nothing else:
		// frame 18 is this mod's own "nothing drawn" frame, the one A_UBShow already picks for a saber that
		// is thrown, and the layer keeps its states, its ammo and its slot.
		//
		// BUILD 55 USED PSprite.NoDraw HERE AND IT DOES NOT EXIST. It is in E:/DOOMWork/QZD17-engine,
		// which is our own modified copy of the engine, and NOT in the stock QuestZDoom 17.3 this saber
		// actually runs on -- the load died with "Unknown identifier 'NoDraw'" before a map opened. Check
		// PSprite fields against C:/Users/Command/Desktop/qzdoom-17-3-Windows-64bit/qzdoom.pk3, which has
		// Sprite, Frame, x, y, baseScale and processPending, and nothing else this mod can reach.
		//
		// Written every tic, BOTH ways, so ubqs_world_saber 0 -- or losing the VR hand pose, or a dead
		// player -- puts the hand-drawn hilt straight back on the very next tic.
		if (invoker.WorldUp()) { psp.Frame = 18; return; }
		psp.Sprite = GetSpriteIndex(invoker.SpriteNow());
		psp.Frame = f;
		// (the hand beam layer is put up above, behind ubqs_hand_glow -- on by default)
	}
	// HAND ON THE HILT (the owner, 11-03 19:25: "the magazine hold FBX pose for reloading ... put the saber into it. Assume
	// the hand is set to receive a vertical cylinder"). BD22 VR Reloaded's FBX hand in its rifle-magazine hold (the
	// same mesh as the Force hand's Our Hand) wrapped round the hilt: an overlay of this saber, so it is drawn from the
	// same controller, in the same hand (the engine picks the hand by the caller: models.cpp:221), mirrored with it for
	// the off hand and left-handed schemes, and turned with the draw and the holster (the overlay adds the weapon
	// layer's y). The fit is baked per blade size (docs/hilthand/gen_hilthand.py: the hand turned 39.7 deg about its
	// measured grip onto the hilt's measured axis, slid onto the hilt, the palm laid on it): sprite UBHH, frame = size.
	// Shown with the hilt: not while the saber is thrown or drawn in the world (frame 18 / WorldUp), back on the
	// catch. ubqs_hilt_hand 0: no hand, as before. MODELDEF slot 7 + Skin 7 "fbx_hand.png", so BD22's Hand Skin Tone
	// tones it (its handtone.zs finds this class by that text and re-skins slot 7 of the saber).
	int HandLayer() { return bOffhandWeapon ? 2000042 : 2000041; }   // drawn after both sabers, before the glows
	// ON RS ENGINE, ITS OWN BODY WORN (2026-12-29): the hands of this mod have rows in its lists VRHANDS and VRWEAR, and it puts that body's hand in their place. The one that
	// answers "worn" then is the engine's own service, and it is known by its name; QuestZDoom 17.3 has nothing of that name, so there the answer is always no.
	static bool EngineBody(PlayerInfo p)
	{
		if (!p || !p.mo) return false;
		let it = UBQS_Lookup.Find("RSQ_BodyWorn");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSA_RSQ_BodyWorn') return s.GetInt("worn", "", 0, 0, p.mo) == 1;
		return false;
	}
	// WHOSE HAND IS DRAWN ON IT (2026-12-24): RSQ Avatar's, when its body is worn (it answers by a name every pack's copy keeps): sl the Slayer's gauntlet, dg
	// Doomguy's glove, each closed on this piece (Gadgets/tools/forge/others.py). No body worn: the hand it always had
	static Name Hands(PlayerInfo p, Name none, Name sl, Name dg)
	{
		let it = UBQS_Lookup.Find("RSQ_BodyWorn");
		Service s;
		bool worn = false;
		while (!worn && (s = it.Next())) worn = s.GetInt("worn", "", 0, 0, p.mo) == 1;
		if (!worn) return none;
		let c = UBQS_CvKeep.Get("rsqav_body", p);
		return c && c.GetInt() == 1 ? dg : sl;
	}
	action void A_UBHand(int f)
	{
		int hl = invoker.HandLayer();
		bool show = invoker.UInt("ubqs_hilt_hand", 1) != 0 && f != 18 && !invoker.WorldUp();
		let h = player.FindPSprite(hl);
		if (!h)
		{
			if (!show) return;
			A_Overlay(hl, "HiltHand");
			h = player.FindPSprite(hl);
			if (!h) return;
		}
		h.Sprite = GetSpriteIndex(show ? UBQS_SaberBase.Hands(player, 'UBHH', 'UBHS', 'UBHD') : 'TNT1');
		h.Frame = show ? invoker.SizeIdx() : 0;
	}
	// THE GLOW, IN THE HAND: a second layer of this saber, drawn ADDITIVE, its model the glow shell baked onto
	// the blade for every frame (ubqs.py glow_md3) -- drawn with the blade, from the controller, every frame,
	// so it cannot lag (the owner, 10-01). ubqs_hand_glow switches this layer on; ubqs_blade_glow_color is its
	// colour (-1 the blade's own). (ubqs_blade_glow is the WORLD beam's strength, not this one's.)
	action void A_UBGlow(int f)
	{
		// drawn AFTER both sabers (layers are drawn in order; the off hand's saber is layer 1000000), so a glow
		// can never black out a blade drawn after it (the owner, 10-01)
		int gl = invoker.GlowLayer();
		double str = 1.0 /* fixed: was ubqs_hand_glow, never a setting */;   // its OWN 0-1 strength, not the world beam's
		if (!player.FindPSprite(gl))
		{
			if (str <= 0.01) return;
			A_Overlay(gl, "GlowHold");
			A_OverlayFlags(gl, PSPF_RENDERSTYLE | PSPF_ALPHA | PSPF_FORCEALPHA, true);
			A_OverlayRenderStyle(gl, STYLE_Add);
		}
		let g = player.FindPSprite(gl);
		if (!g) return;
		// THE HAND BEAM STEPS ASIDE WHILE THE BLADES ARE LOCKED (the owner, 10-02). It cannot lag, which
		// is what a swing needs, but the hand layer hard-cuts every shell edge at alpha 0.5 and a lock is
		// the one moment you can see that. So during a lock the world beam takes over -- soft, and a tic
		// of lag costs nothing when neither blade is moving. The HILT never swaps: it is a psprite always.
		bool show = str > 0.01 && !invoker.Locked() && f != 18 && f != 17;
		int ci = -1 /* fixed: was ubqs_blade_glow_color, never a setting */;
		int col = (ci < 0) ? invoker.ColIdx() : clamp(ci, 0, UBQS_Data.NCOL - 1);
		g.Sprite = GetSpriteIndex(String.Format("G%d%s%s", invoker.SizeIdx() + 1, UBQS_Data.Col(col), invoker.back ? "D" : "S"));
		g.Frame = show ? f : 18;
		// ONE WRITER, ONE ANSWER. This was unconditional, so a thrown saber had DoEffect setting
		// this layer to 0 and this line setting it straight back to 1 -- the two of them taking
		// turns, every tic, which is the flicker. `show` is already false for a thrown saber
		// (f == 18), the hilt-only frame 17 and a blade lock, and in all of those the frame was being
		// blanked while the layer stayed at full alpha. Now the frame and the alpha agree.
		g.Alpha = show ? clamp(str, 0.0, 1.0) : 0.0;
	}
	// THE WHOOSH, FROM THE BLADE. The emitter is reused while it is alive, so a flurry of swings
	// does not leave a dozen of them following the tip; a fresh swing restarts the sound on it and
	// resets its base pitch. ubqs_swing_spatial 0 puts the sound back on the player.
	// WHERE THE HUM IS COMING FROM. With ubqs_swing_spatial on it is an emitter on the blade; with
	// it off the hum goes back on the player, exactly as it used to be. Everything that touches the
	// hum -- start, volume, pitch, stop -- goes through these two, so the two routes cannot drift.
	Actor HumSrc(bool make, Vector3 mid)
	{
		if (!owner) return null;
		if (1 /* fixed: was ubqs_swing_spatial, never a setting */ == 0) return owner;
		if (!hummer && make)
		{
			hummer = UBQS_Hummer(Actor.Spawn('UBQS_Hummer', mid));
			if (hummer) { hummer.ear = owner; hummer.at = mid; }
		}
		return hummer ? Actor(hummer) : owner;
	}
	int HumChan() { return (1 /* fixed: was ubqs_swing_spatial, never a setting */ != 0 && hummer) ? CHAN_BODY : (bOffhandWeapon ? 21 : 20); }
	void HumOff()
	{
		if (hummer) { hummer.A_StopSound(CHAN_BODY); hummer.Destroy(); hummer = null; }
		if (owner) owner.A_StopSound(bOffhandWeapon ? 21 : 20);
		humming = false;
	}

	void Swing(Vector3 tip, double speed)
	{
		if (!owner) return;
		double vol = clamp(speed / 24.0, 0.5, 1.0) * 1.0 /* fixed: was ubqs_vol_swing, never a setting */;
		double pit = clamp(0.85 + speed / 60.0, 0.85, 1.35);
		if (1 /* fixed: was ubqs_swing_spatial, never a setting */ == 0)
		{
			owner.A_StartSound(UBQS_Font.Swing(), CHAN_AUTO, 0, vol, ATTN_NORM, pit);
			return;
		}
		if (!swish)
		{
			swish = UBQS_Swish(Actor.Spawn('UBQS_Swish', tip));
			if (!swish) { owner.A_StartSound(UBQS_Font.Swing(), CHAN_AUTO, 0, vol, ATTN_NORM, pit); return; }
			swish.ear = owner;
		}
		swish.tip = tip;
		swish.base = pit;
		swish.lastR = 0;
		swish.life = 24;	// longer than any swing sample; the tic loop ends it
		swish.SetOrigin(tip, true);
		swish.A_StartSound(UBQS_Font.Swing(), CHAN_BODY, CHANF_OVERLAP, vol, ATTN_NORM, pit);
	}

	// IDLE: the shimmer, one blade or two (no twirl since 2026-11-18)
	action void A_UBReady(int f)
	{
		A_UBShow(f);
		A_WeaponReady();
	}
	// THE IGNITION IS HEARD WHEN YOU DRAW THE SABER, AND ONLY THEN (the owner, 10-01): once per draw, and
	// the shut-off once per putting away -- not on a throw, a catch, a recall, or the engine re-raising it.
	bool ignited;
	action void A_UBOn()
	{
		if (invoker.thrown || invoker.ignited) return;
		// It always lights when drawn; nothing turns the blade off (owner 2026-12-07: the douse code is gone).
		invoker.ignited = true;
		A_StartSound(UBQS_Font.On(), CHAN_WEAPON, 0, 1.0 /* fixed: was ubqs_vol_ignite, never a setting */);
	}
	action void A_UBOff()
	{
		if (invoker.thrown || !invoker.ignited) return;
		invoker.ignited = false;
		A_StartSound(UBQS_Font.Off(), CHAN_WEAPON, 0, 1.0 /* fixed: was ubqs_vol_ignite, never a setting */);
	}
	// ---- FIRE: LOCK ON, THEN THROW IT WITH YOUR ARM (the owner, 10-01) -------------------------------------
	// There is no button swing: the saber cuts what your real swing passes it through (DoEffect). Fire is the
	// throw. HOLD it and sweep your hand across enemies: each one in a narrow cone of your hand's line is locked
	// (up to ubqs_locks), marked with a gold diamond. THROW with your arm, fire still held, and it flies to each
	// in turn -- or, with none, along your swing. Locked: let go with the arm moving toward the first mark and it
	// is thrown (MarkedRelease); a still or turned-away hand keeps the marks a second. Nothing locked: let go with
	// the hand snapping forward (ThrowRelease), else nothing happens. It lights its second blade
	// as it leaves your hand. With the saber out of your hand, fire calls it back.
	action state A_UBHoldBegin()
	{
		invoker.altHold = 0;
		// ONLY ON A FRESH PRESS -- see TakeFirePress. Taking the press here also means the same hold
		// cannot throw it straight back out on release.
		if (invoker.thrown)
		{
			if (invoker.TakeFirePress()) invoker.thrown.Recall();
			return ResolveState("AltDone");
		}
		invoker.TakeFirePress();
		if (invoker.rel) invoker.rel.Cancel();
		// marks from a hold you let go of a moment ago are picked back up; older ones start fresh
		if (level.maptime > invoker.keepMarksUntil) invoker.ClearLocks();
		invoker.keepMarksUntil = 0;
		return null;
	}
	action state A_UBHold()
	{
		int bit = invoker.bOffhandWeapon ? BT_OFFHANDATTACK : BT_ATTACK;
		bool held = player && (player.cmd.buttons & bit);
		invoker.altHold++;
		// HOLDING FIRE NEVER THROWS (the owner, 10-01): mark, swing, walk, turn -- the saber stays in your hand.
		// THE THROW IS LETTING GO: release fire while the hand snaps FORWARD, out where you are looking. A slash,
		// a chop or a backhand released mid-swing is not a throw. A slow release keeps the marks for a second.
		if (!held)
		{
			// A PAINTED RELEASE IS ALREADY A THROW. Throw() does not read the arm at all when there is a
			// route -- it flies the ringed targets in order -- so demanding a forward snap on top of the
			// marks asked for a gesture that changed nothing, and threw the marks away when it was missed.
			// With nothing marked the snap is still the whole decision, and nothing below this changed.
			// 2026-11-25 (owner: "everything is a gun now ... a middleground"): a painted release throws only when the arm
			// moves toward the first mark (MarkedRelease); a still or turned-away hand keeps the marks, as a slow release did
			// ONE STANDARD THROW (2026-12-07): read when the let-go's pose has come (this tic, or the next when it was late)
			if (!invoker.LetGoDue()) return null;
			invoker.Decide();
			return ResolveState("AltDone");
		}
		invoker.Paint();
		return null;
	}

	// ---- ALT: THE FORCE PUSH (ubqs_alt 1) -------------------------------------------------------------------
	action state A_UBAltFire()
	{
		if (invoker.thrown) { invoker.thrown.Recall(); return ResolveState("AltDone"); }
		// THE OFF HAND'S ALT IS THE FORCE BY GESTURE (UBQS_Force reads it): thrust, yank, or hold on an enemy
		// With the Force off the off hand stops reserving its alt for gestures, and BOTH hands' alt
		// becomes the second-blade toggle -- the same thing ubqs_alt 0 does. Switching the Force off
		// should leave you a working alt button, not a dead one.
		bool force = invoker.UInt("ubqs_force", 1) != 0;
		if (force && invoker.bOffhandWeapon && 1 /* fixed: was ubqs_force_gestures, never a setting */) return ResolveState("AltDone");
		if (!force || invoker.UInt("ubqs_alt", 1) == 0)
		{
			if (invoker.TakeAltPress()) invoker.ToggleBack();
			return ResolveState("AltDone");
		}
		// ONE PRESS, ONE PUSH (owner 2026-11-27: "one press. one push"): held, alt fire pushed again every 1.5 seconds and
		// clicked in between; the push now takes the press as fire and the second blade's toggle do (TakeAltPress).
		if (invoker.TakeAltPress()) invoker.ForcePush();
		return ResolveState("AltDone");
	}
	// THE FORCE PUSH from the saber hand: the Force item (UBQS_Force) does it, so both hands share one cooldown
	void ForcePush()
	{
		if (!owner) return;
		let f = UBQS_Force.Of(owner);
		if (f) f.Push(HandPos(), Aim());
	}

	// BATTLE MEDITATION (Gun Bonsai VR): one mark, one more a level, never more than the Lock-On Targets row (owner 11-04
	// "Row can still turn it off": the row still sets fewer; at its default 5 the node decides); the row without the patch
	int MostLocks()
	{
		int most = clamp(UInt("ubqs_locks", 5), 1, 8);
		if (gbOn) most = min(most, clamp(int(UBQS_Upg.Num("BattleMeditation.locks", uBM, 1 + uBM)), 1, 8));
		return most;
	}
	// HIT-STOP (pick 2, ubqs_hitstop, off by default; 01_MELEE 3.6). STRIKE TRUE (Gun Bonsai VR): the row's three settings
	// as levels under the patch -- the row still decides (owner 11-04 "Row can still turn it off"): Off is off, and Light /
	// Medium cap it (learning sets Heavy once, GBOVR's RowsOnLearn)
	int HitStopTics()
	{
		int hstop = clamp(UInt("ubqs_hitstop", 0), 0, 10);
		if (gbOn) hstop = min(hstop, int(UBQS_Upg.Num("StrikeTrue.tics", uStrike, 0)));
		return hstop;
	}

	// ---- PAINTING: the enemy nearest your hand's line, inside a narrow cone, one every few tics ---------------
	Array<Actor> locks;
	int lastPaintTic;
	void Paint()
	{
		UpgRefresh();
		int most = MostLocks();
		// A DEAD LOCK IS NOT A LOCK. Its mark destroys itself and NextLeg skips it, but it still counted
		// against ubqs_locks -- so killing what you painted mid-hold stopped you painting anything else.
		for (int k = locks.Size() - 1; k >= 0; k--)
			if (!locks[k] || locks[k].health <= 0) locks.Delete(k);
		if (locks.Size() >= most || level.maptime - lastPaintTic < 3) return;
		lastPaintTic = level.maptime;
		Vector3 hp = HandPos();
		double ha = (bOffhandWeapon ? owner.OffhandAngle : owner.AttackAngle) + 90.0;
		double hpit = -(bOffhandWeapon ? owner.OffhandPitch : owner.AttackPitch);
		Actor best = null;
		double bestOff = 14.0 /* fixed: was ubqs_lock_cone, never a setting */;
		double range = 1536.0;
		// 2026-12-12 code read: centred on the hand, the box was 3072 wide for a 14-degree cone that reaches only one
		// way. Half way along the hand's heading, half the radius (+64 for the cone's flare): the whole cone, a quarter the walk.
		double bcx = hp.x + cos(ha) * range * 0.5, bcy = hp.y + sin(ha) * range * 0.5;
		let it = BlockThingsIterator.CreateFromPos(bcx, bcy, hp.z - range, range * 2.0, range * 0.5 + 64.0, false);
		while (it.Next())
		{
			Actor mo = it.thing;
			// ...and painted, for the same reason GazeTarget takes one.
			if (!mo || mo == owner || !mo.bShootable || mo.health <= 0) continue;
			if (!mo.bIsMonster && !(mo.player && deathmatch)) continue;
			if (mo.bFriendly && !deathmatch) continue;
			if (locks.Find(mo) < locks.Size()) continue;
			Vector3 to = level.Vec3Diff(hp, (mo.pos.xy, mo.pos.z + mo.height * 0.5));
			if (to.Length() > range) continue;
			double dAng = absangle(ha, VectorAngle(to.x, to.y));
			double tPit = -atan2(to.z, max(1.0, to.xy.Length()));
			double off = max(dAng, abs(DeltaAngle(hpit, tPit)));
			if (off >= bestOff) continue;
			if (!owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			bestOff = off;
			best = mo;
		}
		if (!best) return;
		locks.Push(best);
		UBQS_LockMark.MarkFor(self, best);
		Buzz();
	}
	// Haptic tick on the saber hand: a short, crisp rumble.
	//
	// It used to be a 1-unit, damage-1 LineAttack, because the engine buzzes the firing hand on any player
	// hitscan. But a player hitscan is seen by EVERY mod that watches the player's shots: the WeaponDepot
	// BD22Q pack's recoil, muzzle flash and tracer (recoil.zs:250, flash.zs:121, ballistics.zs:95) key off
	// ReadyWeapon and filter neither LAF_ISOFFHAND nor the damage type -- so every off-hand Force buzz kicked
	// and flashed the gun in the other hand. The rumble (below) reaches only the controller.
	void Buzz()
	{
		Rumble(0.85, 4);
	}
	// ONE RUMBLE, ON THE RIGHT CONTROLLER, FOR AS LONG AS IT IS WORTH.
	//
	// The comment above is wrong about this engine, and it cost the mod its best channel: A_QuakeEx IS
	// the hook. r_utility.cpp drives vrmode->Vibrate from the quake's intensity -- X is the LEFT
	// controller and Y the RIGHT -- scaled by vr_quake_haptic_level (0.8 by default), while the VIEW
	// shake rides r_quakeintensity, which is 0 for VR. With damrad 0 the whole damage and thrust block
	// is skipped, so this is a pure feedback channel, and a quake is a serialised thinker: the only
	// haptic route on this engine that is net-safe and demo-safe. The spot is an actor following the
	// pawn with a tremor radius of 8, so in co-op only its owner feels it, and walking does not walk
	// you out of your own rumble.
	//
	// strength is 0..3 before ubqs_haptic_power. Every haptic in the saber now comes through here.
	// twice: a DOUBLE KNOCK (pick 3; apply/03 §2.5: the amplitude saturates at 1.0, so a parry or a clash
	// could never be told from a hard cut by strength). On, a gap, on again -- the knock-knock RSQ_ShieldSaw
	// gives a perfect block (its SSQ_Buzzer `twice`), the same idea here with nothing linked.
	int knockQuiet;   // the clash's double knock plays out before the lock's own buzz resumes
	void Rumble(double strength, int tics, bool twice = false)
	{
		if (!owner || !owner.player || !UInt("ubqs_haptics", 1)) return;
		double k = strength * clamp(1.0 /* fixed: was ubqs_haptic_power, never a setting */, 0.0, 3.0);
		if (k <= 0.01) return;
		UBQS_Buzzer.Start(owner, bOffhandWeapon, k, tics, twice);
	}
	const KNOCK_TICS = 10;   // 4 on, 3 off, 3 on: the shield's shape
	void ClearLocks()
	{
		locks.Clear();
		UBQS_LockMark.ClearAll(self);
	}
	// ---- THE WRIST TWIST (owner 11-10, design/KEYBINDS_PLAN.md: no keys; "twist the wrist" lights the second blade) -----------
	// A quick roll of THIS hand's wrist, TWIST_DEG or more within TWIST_TICS, with the hand nearly still (a twist in place,
	// not a slash that rolls the wrist on its way), lights or douses this saber's second blade (ToggleBack, Gun Bonsai VR's
	// Double-Bladed gate included). The hand's pose is this machine's only (HandLive), so the twist is read here, on the
	// owner's machine, and sent as a netevent (ubqs_twist, the hand): every machine toggles the same saber.
	const TWIST_DEG = 75.0;
	const TWIST_TICS = 7;
	const TWIST_STILL = 1.2;     // map units a tic of hand travel: over it, the roll belongs to a swing
	const TWIST_GAP = 21;        // tics before another twist counts
	double twRoll[TWIST_TICS + 1];
	int twAt, twLast;
	void TwistTick()
	{
		if (!owner || !owner.player || owner.player != players[consoleplayer] || !InHand() || thrown || !HandLive()) return;
		// 2026-11-25 (owner: "mainhand saber's second blade is constantly firing when i don't want it to"): the main hand's
		// ordinary swings roll the wrist past TWIST_DEG, so the twist is the OFF hand's only. The main saber's second blade
		// is its alt trigger's, when Alt Fire is set to the second blade (ubqs_alt 0), and the throw's spin.
		if (!bOffhandWeapon) return;
		// 2026-11-27 (owner: "disable flick for second beam. second beam is a cool idea but it fires constantly when we
		// swing it"): the off hand's twist is off too. No twist lights a second blade now. A second blade shows on a thrown
		// saber, and from alt fire where alt fire is the second blade's (Force Push on Alt: Off, or The Force: Off).
		return;
		double r = HR();
		twRoll[twAt] = r;
		int old = (twAt + 1) % (TWIST_TICS + 1);
		twAt = old;
		if (level.maptime - twLast < TWIST_GAP || HandVel().Length() > TWIST_STILL) return;
		if (abs(DeltaAngle(twRoll[old], r)) < TWIST_DEG) return;
		twLast = level.maptime;
		EventHandler.SendNetworkEvent("ubqs_twist", bOffhandWeapon ? 1 : 0);
	}

	void ToggleBack()
	{
		// DOUBLE-BLADED (Gun Bonsai VR): the second blade is an unlock under the patch
		UpgRefresh();
		if (gbOn && uDouble <= 0 && !back)
		{
			Rumble(0.3, 2);
			return;
		}
		back = !back;
		if (owner) owner.A_StartSound(back ? UBQS_Font.On() : UBQS_Font.Off(), CHAN_WEAPON, 0, 1.0 /* fixed: was ubqs_vol_ignite, never a setting */);
	}

	// ---- THE HAND ----------------------------------------------------------------------------------------
	// 2026-11-03 (owner: "strafing left and right causes the melee 'whoosh'"): the frame's hand carried to where the body
	// is this tic (UBQS_HandSync), or a tic with no frame read a still hand as a step-long swing (rig: ubqs/swing on a strafe)
	Vector3 HandPos() { return UBQS_HandSync.Fix(owner, UBQS_Data.HandPosOf(owner, bOffhandWeapon), bOffhandWeapon ? 1 : 0); }
	double HA() { return (bOffhandWeapon ? owner.OffhandAngle : owner.AttackAngle) + 90.0; }
	double HP() { return -(bOffhandWeapon ? owner.OffhandPitch : owner.AttackPitch); }
	double HR() { return bOffhandWeapon ? owner.OffhandRoll : owner.AttackRoll; }
	int keepMarksUntil;
	// a forward throw: fast enough, and moving out the way you face (not across you, down, or back)
	// ---- ONE THROW (owner 11-10: "one throw for everything", "hold trigger, swing, let go") ------------------------------
	// The series' one throw sampler, copied (not linked) the same into RSQ Grenade (hand.zs Sample / Peak), RSQ ShieldSaw
	// (pose.zs ThrowVel) and BD22 VR's axe (rsvr/melee.zs): each tic the hand relative to the pawn, turned by the pawn's
	// yaw; the throw is the fastest 2-tic window over the last 7 tics, in real m/s (the vertical squash, pixelstretch,
	// taken out); a collapsed pose (a menu or a save writes both hands to one point) and over a metre in two tics are no
	// motion. One threshold, 2.2 m/s like the others (ONE STANDARD THROW, UBQS_Throw.MIN_MPS; the ubqs_throw_min row is gone). (It was the fastest single-tic step of the
	// last three, in the tracking space's frame, against 1.5 map units a tic: about 1.5 m/s.) Cuts still read HandVel.
	// ONE STANDARD THROW (owner 2026-12-07): the hand's reading is the series' one (UBQS_Throw.Read: the fastest 2-tic burst of
	// the last 8 tics against the body, late poses skipped, over the real tics between them). Cuts still read HandVel.
	double tPeakMs;
	Vector3 tPeakV;      // the peak's velocity, map units a tic, in the world
	UBQS_ThrowRelease rel;	// a let-go waiting (at most a tic) for its pose
	int HandIdx() { return bOffhandWeapon ? 1 : 0; }
	void ThrowPeak()
	{
		tPeakMs = 0; tPeakV = (0, 0, 0);
		let pp = PlayerPawn(owner);
		if (!pp) return;
		bool ahead, fresh;
		[tPeakMs, tPeakV, ahead, fresh] = UBQS_Throw.Read(pp, HandIdx());
	}
	// the let-go is read now, or on the next tic when this tic's pose came late
	bool LetGoDue()
	{
		let pp = PlayerPawn(owner);
		if (!pp) return true;
		if (!rel) rel = new("UBQS_ThrowRelease");
		if (!rel.pending) rel.Begin(pp, HandIdx());
		return rel.Due(pp);
	}
	// THE LET-GO: painted, it throws when the arm moves toward the first mark; unpainted, at MIN_MPS or more going where
	// you look; else the saber stays in the hand and the marks are kept PAINT_KEEP (3 s)
	void Decide()
	{
		if (locks.Size() > 0) { if (MarkedRelease()) Throw(); else keepMarksUntil = level.maptime + UBQS_Throw.PAINT_KEEP; }
		else if (ThrowRelease(UBQS_Throw.MIN_MPS)) Throw();
		else keepMarksUntil = level.maptime + UBQS_Throw.PAINT_KEEP;
	}
	// A PAINTED RELEASE (2026-11-25, ONE THROW's middle ground): the arm at MARK_MPS or more and
	// heading within 60 degrees of the first live mark. It was any release, so a wrist flick fired the saber like a shot.
	bool MarkedRelease()
	{
		ThrowPeak();
		Actor m = null;
		for (int i = 0; i < locks.Size() && !m; i++) if (locks[i] && locks[i].health > 0) m = locks[i];
		if (!m || !owner) return false;
		Vector3 to = level.Vec3Diff(HandPos(), (m.pos.xy, m.pos.z + m.height * 0.5));
		double need = UBQS_Throw.MARK_MPS;
		bool ok = tPeakMs >= need && UBQS_Throw.TowardMark(UBQS_Throw.MARK_MPS, tPeakV, to);
		if (UBQS_Data.I(owner, "ubqs_diag", 0) > 0)
			Console.Printf("UBQS marked release t%d: hand %.2f m/s (needs %.2f), toward the mark %.2f (needs %.2f): %s", level.maptime, tPeakMs, need,
				tPeakV.Length() > 0 && to.Length() > 0 ? tPeakV.Unit() dot to.Unit() : -1.0, UBQS_Throw.MARK_COS, ok ? "thrown" : "kept");
		return ok;
	}
	bool ThrowRelease(double thr)
	{
		ThrowPeak();
		Vector3 hv = tPeakV;
		double sp = hv.Length();
		if (owner && UBQS_Data.I(owner, "ubqs_diag", 0) > 0) Console.Printf("UBQS throw release t%d: hand %.2f m/s (needs %.2f)", level.maptime, tPeakMs, thr);
		if (sp <= 0 || tPeakMs < thr) return false;
		double p = owner.pitch, a = owner.angle;
		Vector3 fwd = (cos(p) * cos(a), cos(p) * sin(a), -sin(p));
		// ubqs_throw_straight: MIN_MPS says how HARD the throw must be, this says how FORWARD, and only
		// the first was exposed. It is measured against the HEAD (owner.pitch / owner.angle), so a seated or
		// swivel-chair player throwing across his body gets nothing. Exposed as the dot it is, not converted
		// to degrees -- 0.55 is not the cosine of any round number.
		return (hv / sp) dot fwd >= 0.55 /* fixed: was ubqs_throw_straight, never a setting */;
	}
	Vector3 Aim()
	{
		double a = HA(), p = HP();
		return (cos(p) * cos(a), cos(p) * sin(a), -sin(p));
	}
	// THE BLADE'S DIRECTION for the frame on screen: the aim raised `up` about the wrist, swung `yaw` left
	Vector3 BladeDir() { return UBQS_Data.BladeDirOf(HA(), HP(), HR(), frameNow, bOffhandWeapon); }
	double FullLen() { return 26.0 * UBQS_Data.Size(SizeIdx()); }
	double BladeLen() { return max(0.0, BeamAlong(37.940, 45.216) - BeamAlong(5.111, 6.091)) * max(UBQS_Data.Ext(frameNow), 0.0); }
	// THE BEAM STARTS AT THE EMITTER, NOT IN YOUR HAND (the owner, 10-01: "your dots still sit in the handle").
	// How far along the blade's line a point of the model is drawn from the controller: the HUD model's own
	// offsets (MODELDEF Offset, the engine's (0, 5, 30) cm), the model point (md3 x forward, z up in the
	// blade's plane) times its Scale and vr_weaponScale, along the blade drawn `up` above the hand's line.
	double BeamAlong(double mx, double mz) { return UBQS_Data.BeamAlongOf(SizeIdx(), mx, mz); }
	int lastSizeIdx;          // (for the telemetry overlay, which may only read)
	Vector3 BladeBase() { return UBQS_Data.BladeBaseOf(HandPos(), BladeDir(), SizeIdx()); }
	Vector3 Pommel()    { return HandPos() + BladeDir() * BeamAlong(-5.111, -6.091); }
	bool InHand()
	{
		if (!owner || !owner.player) return false;
		return bOffhandWeapon ? (owner.player.OffhandWeapon == self) : (owner.player.ReadyWeapon == self);
	}
	// THE HAND POSE IS LOCAL-ONLY, so a saber whose owner's pose this machine does not have is not a
	// blade. VRMode::SetUp and OpenXRDeviceMode::SetUp both write r_viewpoint.camera->player and nobody
	// else; for every OTHER player here AttackPos is zero, HandPosOf falls back to the chest and
	// BladeDir() is a fixed world direction. Left to run, that phantom blade deflects, burns, clashes
	// and blocks on THIS machine and not on theirs. The same four reads WorldUp() already makes.
	bool HandLive() { return owner && (bOffhandWeapon ? owner.OffhandPos : owner.AttackPos) != (0, 0, 0); }
	// A CORPSE HOLDS NO BLADE. WorldUp() and StopsHitscan already test health; nothing else did,
	// and DeathThink keeps ticking the weapon layer -- so a dead player's blade went on cutting,
	// deflecting and scorching from the floor until the respawn.
	bool Lit() { return !thrown && owner && owner.health > 0 && UBQS_Data.Ext(frameNow) > 0.5 && InHand() && HandLive(); }

	// ---- THE BLADE ON AND OFF ----------------------------------------------------------------------------------
	// THE BLADE IS ALWAYS LIT IN THE HAND (owner 2026-12-07): the wrist flick went 10-01, and the console-only douse
	// (Flick, `doused`, the ubqs_ignite / ubqs_blade2 events and the dousing frames) went 2026-12-07. The ignition
	// frames 13-17 still run from Select, Deselect and Ready.

	// ---- THE STAFF (hilts joined butt to butt) IS GONE ------------------------------------------------------
	// Removed with ubqs_join (the owner, 10-01: "a phantom saber, and no gameplay in it"). DoEffect's call was
	// already cut, so JoinCheck / Join / Unjoin / OffSaber / joinTics / splitTics / backBeforeJoin were
	// unreachable code holding a cvar alive. Do not wire it back up without asking him.
	// EITHER SABER BEING LOCKED LOCKS BOTH, because a lock is between two blades and only the main
	// hand runs Clash() -- so inLock is set on that one alone. Both beams have to swap together or
	// the player sees one soft blade and one hard-edged one in the same crossing.
	bool Locked()
	{
		if (inLock) return true;
		let o = Other();
		return o && o.inLock;
	}
	// ONE PRESS, ONE ACTION. Fire is re-entered every time Ready comes back, so a HELD trigger ran
	// A_UBHoldBegin again and again: each entry recalled a saber that was in the air and each
	// release threw it back out, so the hilt blinked in and out of the hand (the owner, 10-02).
	// +WEAPON.NOAUTOFIRE is set, but in this engine CheckWeaponFire lost the latch that would make
	// it mean anything. So the latch lives here,
	// on the button, per hand. Ticked in DoEffect above every early return so it cannot stick.
	private bool firePressed, altPressed;
	private UBQS_Swish swish;	// the emitter the last swing is coming out of, while it lasts
	private UBQS_Hummer hummer;	// and the one the hum lives on, for as long as the blade is lit
	void TickFireLatch()
	{
		if (!owner || !owner.player) { firePressed = false; altPressed = false; return; }
		int bit = bOffhandWeapon ? BT_OFFHANDATTACK : BT_ATTACK;
		if (!(owner.player.cmd.buttons & bit)) firePressed = false;
		// THE SAME LATCH ON THE SECOND BUTTON. ToggleBack() hangs off alt, and AltFire is re-entered
		// every time AltDone falls back into ReadyLoop -- so a held alt flipped the second blade, with
		// both its sounds, every 8 tics.
		int abit = bOffhandWeapon ? BT_OFFHANDALTATTACK : BT_ALTATTACK;
		if (!(owner.player.cmd.buttons & abit)) altPressed = false;
	}
	bool TakeFirePress()
	{
		if (firePressed) return false;
		firePressed = true;
		return true;
	}
	bool TakeAltPress()
	{
		if (altPressed) return false;
		altPressed = true;
		return true;
	}
	UBQS_SaberBase Other()
	{
		if (!owner) return null;
		UBQS_SaberBase o;
		if (bOffhandWeapon) o = UBQS_SaberBase(owner.FindInventory("UBQS_Saber"));
		else o = UBQS_SaberBase(owner.FindInventory("UBQS_SaberOff"));
		if (o && o.Lit()) return o;
		return null;
	}

	// ---- EVERY TIC ---------------------------------------------------------------------------------------
	// THE HAND'S LAST FOUR POSITIONS, less the body's own motion: how the arm is really moving (the throw)
	Vector3 h0, h1, h2, h3;
	double lastYaw;
	Vector3 lastBodyPos;
	// WHERE THE BODY CARRIES THE HANDS: QuestZDoom puts the hands relative to the EYE, and the eye bobs as you
	// walk -- so the body's own motion is its feet's xy and its eye's height, as they actually moved this tic
	// (the owner, 10-01: "walking around causes the saber to register swings")
	Vector3 bodyNow, bodyStep;
	private double cutPath;	// the decaying sum of the blade's travel: a committed push cuts too
	static Vector3 BodyAt(Actor o) { return (o.pos.x, o.pos.y, o.player ? o.player.viewz : o.pos.z + 41.0); }
	int snapQuiet;
	// a snap turn the frames had not drawn on its tic (2026-12-12, see A SNAP TURN below): the stale pose, until when
	bool turnStale;
	Vector3 turnH;
	int turnTo;
	const STILL_UNITS = 0.5;	// a hand that moved less than this (map units, against the body) in a tic "did not move"
	const TURN_WAIT = 35;		// tics a stale snap tic waits for the frame that turns the hand
	Vector3 HandVel()
	{
		// the fastest of the last three single-tic steps, so a quick flick counts as much as a long swing
		Vector3 a = h0 - h1, b = h1 - h2, c = h2 - h3;
		// ...IN METRIC UNITS. The hand's Z arrives divided by pixelstretch while X and Y do not, so a raw
		// delta is about 17% short in the vertical: a downward or upward throw needed a fifth more arm than
		// a flat one to pass ubqs_throw_min, and left the hand flatter than the throw really was.
		double ps = level.pixelstretch;
		a.z *= ps; b.z *= ps; c.z *= ps;
		Vector3 v = a;
		if (b.Length() > v.Length()) v = b;
		if (c.Length() > v.Length()) v = c;
		// ...AND BACK INTO THE WORLD. h0..h3 are kept in the body's frame so a turn contributes
		// nothing to them, but every caller compares this against world directions -- where the
		// head points, the throw's heading -- so the answer is turned into the frame the player
		// faces now. Magnitude is unchanged; only the heading is restored.
		if (owner)
		{
			double fy = UBQS_FrameKeeper.YawOf(owner);
			double c2 = cos(fy), s2 = sin(fy);
			v = (v.x * c2 - v.y * s2, v.x * s2 + v.y * c2, v.z);
		}
		return v;
	}

	// THE HILT IS NOT IN YOUR HAND, SO IT IS NOT DRAWN. (The owner, 10-02, after reporting it three
	// times: "just hide the fucking hilt until the saber is returned right?")
	// A_UBShow already picks frame 18 for a thrown saber and md3 frame 18 really is collapsed to a
	// point -- but that only hides it while the running state calls A_UBShow, which Select, Deselect
	// and anything the engine drives mid-raise need not do. A convention enforced in one function is
	// the wrong tool for "this must never be visible", so this does not use the frame at all.
	// ALPHA 0 WITH FORCEALPHA has no geometry path that draws it, whatever the frame or the model.
	// Both layers: the hilt, and the hand beam (this owner runs ubqs_hand_glow 1, so his beam is a
	// hand layer too and would otherwise hang in the air where the hilt used to be).
	// Driven from DoEffect, which runs every tic for as long as the weapon is carried, in any state.
	private void HideWhileAway()
	{
		if (!owner || !owner.player) return;
		// THE LAYER BELONGS TO WHATEVER IS ACTUALLY IN THAT HAND. A thrown saber is still the
		// ReadyWeapon, so this does not weaken the hiding it was written for -- but the moment the
		// player switches weapons the layer is someone else's, and DoEffect runs after their psprite
		// states, so stamping frame 18 onto it broke their gun for as long as the hilt lay there.
		if (!InHand()) return;
		bool away = thrown;
		int  main = bOffhandWeapon ? PSP_OFFHANDWEAPON : PSP_WEAPON;
		// RESTORED FROM THE SAME PLACE, so a caught saber cannot stay invisible -- the one way this
		// change could be worse than the bug it fixes.
		for (int k = 0; k < 2; k++)
		{
			int li = (k == 0) ? main : GlowLayer();
			let psp = owner.player.FindPSprite(li);
			if (!psp) continue;
			if (away)
			{
				// psp.alpha is PROVEN reachable on stock QuestZDoom 17.3: A_UBGlow has been setting
				// g.Alpha on a psprite in every shipped build. PSprite.NoDraw is the field that is not
				// there, and it is what killed build 56 -- this is deliberately not that.
				psp.alpha = 0.0;
				psp.Frame = 18;
			}
			else if (psp.alpha <= 0.0)
			{
				// only ever raised back from 0: the glow layer owns its own alpha (ubqs_hand_glow) and
				// must not be stamped to 1 here on every tic it is held at half strength.
				psp.alpha = (k == 0) ? 1.0 : clamp(1.0 /* fixed: was ubqs_hand_glow, never a setting */, 0.0, 1.0);
			}
		}
	}

	// A SABER NOT IN A HAND RESTS (owner's pick 2026-12-23, "Holstered saber rests", written without a run; work order
	// item 16, codereads/QuestSaber.md step 7: "sabers not in a hand asleep"). A saber that was not the weapon in its hand
	// still kept its hand's motion history every tic, read its size and glow settings, and switched its hum, lights, glow
	// and lock off again each tic. It rests when it is not in its hand, not thrown, nothing of it is still running down
	// (kept lock marks, the flash, the burn and swing waits, a run-through, the hum, a world hilt), and that has held for
	// REST_SETTLE tics, so every one of those has been switched off by the full tic first. Resting, a tic is the stamp
	// check, the fire latch, the grip input and the hand flag, as before, and its size is read every eighth tic (the hip
	// shows it). The tic it is back in the hand the full tic runs again, and its motion history starts clean exactly as
	// after a snap turn or a teleport (the wipe below): it is in the hand for the whole draw before the blade is lit, so
	// the history is full again before anything reads it.
	const REST_SETTLE = 3;
	transient int restTics;
	transient bool restWake;
	private bool Resting()
	{
		bool quiet = !thrown && !InHand() && keepMarksUntil <= 0 && flashTics <= 0 && burnQuiet <= 0 && swingQuiet <= 0
			&& !impaled && !humming && !wsaber;
		if (!quiet)
		{
			if (restTics >= REST_SETTLE) restWake = true;
			restTics = 0;
			return false;
		}
		if (restTics < REST_SETTLE) { restTics++; return false; }
		if ((level.maptime & 7) == 0) cSize1 = ResolveSizeIdx() + 1;
		return true;
	}

	override void DoEffect()
	{
		Super.DoEffect();
		StampsCheck();     // 2026-12-12 code read: the clock went backwards (see Travelled)
		TickFireLatch();
		if (!owner || !owner.player) return;
		GrippedInput();
		// EACH SABER BELONGS TO ONE HAND AND STAYS IN IT (the owner, 10-02, twice: "stop letting
		// the sabers switch hands, it fucks them completely" -- both in one hand, a mace windu,
		// and a broken throw). The CLASS decides the hand; bOffhandWeapon is only the engine's
		// copy of it, and the engine will flip it on an off-hand swap or a re-select. That one
		// flag drives HandPos, BladeDir, both psprite layers, the colour and size cvars, the fire
		// button bit and the throw -- so a flip gives two sabers reading one controller.
		// Put back here, every tic, before anything reads it.
		// (2026-11-27: this only ever put the flag back; it never stopped the move. The engine's switchhand
		// is now refused by +WEAPON.NOHANDSWITCH in Default above. This stays for every other path that sets
		// the flag -- a re-select, another mod's own code.)
		bool wantOff = self is "UBQS_SaberOff";
		if (bOffhandWeapon != wantOff) bOffhandWeapon = wantOff;
		// A SABER NOT IN A HAND RESTS (Resting, below): nothing under this line runs for it
		if (Resting()) return;
		if (restWake) { bodyNow = BodyAt(owner); lastYaw = owner.angle; lastBodyPos = owner.pos; }
		// the hilt and its beam are not drawn while the saber is away -- every tic, in any state
		HideWhileAway();
		int ch = bOffhandWeapon ? 21 : 20;
		// EVERY per-tic cvar read that something hot needs is done HERE, once. UBQS_Data.F/I do an uncached
		// CVar.GetCVar by string name, and SizeIdx() is reached from six or more places a tic.
		cSize1 = ResolveSizeIdx() + 1;
		RunThroughTick();
		h3 = h2; h2 = h1; h1 = h0;
		Vector3 bn = BodyAt(owner);
		bodyStep = bn - bodyNow;
		if (bodyStep.Length() > 48.0) bodyStep = (0, 0, 0);
		bodyNow = bn;
		// AND THE BODY'S TURN, NOT ONLY ITS TRAVEL. bn takes the walking out; nothing took the
		// TURN out, and a hand 26 units off the body axis gains about 3.2 units a tic from a
		// smooth turn alone -- 40% of the cut threshold, with the arm perfectly still. The history
		// is kept in the BODY's frame instead (hand relative to the pawn, turned back by the pawn's
		// yaw), so a turn of the body contributes nothing at all and only the arm does.
		// RS_ShieldSawQ and the owner's BD22 Quest pack both difference in the body frame for the
		// same reason; this is the saber catching up with them.
		Vector3 hrel = HandPos() - bn;
		// THE TRACKING SPACE'S YAW, not owner.angle -- which follows the headset (UBQS_FrameKeeper).
		double fyaw = UBQS_FrameKeeper.YawOf(owner);
		double byc = cos(fyaw), bys = sin(fyaw);
		h0 = (hrel.x * byc + hrel.y * bys, hrel.y * byc - hrel.x * bys, hrel.z);
		// A SNAP TURN (or a teleport) jumps the whole world-space arm around the body in one tic. That is not
		// a swing and not a throw (the owner, 10-01: "snap turn registers as an attack"): forget the motion history.
		double turned = abs(DeltaAngle(lastYaw, owner.angle));
		bool jumped = (owner.pos - lastBodyPos).Length() > 48.0;
		lastYaw = owner.angle;
		lastBodyPos = owner.pos;
		// ubqs_snap_turn_deg USED TO BE LOGIC AND IS NOW A SAFETY NET. The comment that stood here said
		// the knob was a workaround and that the real fix was telling a snap from a fast smooth turn;
		// the body-frame history above is that fix, and it does not care how fast you turned, because a
		// turn no longer moves the hand in the frame the history is kept in. What is left is the
		// TELEPORT case -- a jump the body frame cannot absorb -- and a genuine snap, where the whole
		// view changes between two samples and a tip position from before it is not comparable with one
		// after. The threshold is raised well above any smooth-turn rate so it stops firing every tic on
		// a turning player, which is what was killing prediction, swings and throws through a turn.
		// 2026-12-12 (owner: "everything should have this fix", RSQ Melee's rule, rig: /home/claude/proof/snapfire): two
		// holes. (1) 45 exactly: a 45 degree vr_snapTurn reads 44.99..., and a 30 degree one never wiped at all. The cutoff
		// is now 0.6 of vr_snapTurn when it is a snap (over 10, as the turn keepers' ViewJump), still 45 for smooth turning.
		// (2) The hand is written only when a frame is drawn, so on the snap tic it often still holds the pre-turn frame, and
		// the snap's own turn does not reach the tracking-space yaw (UBQS_FrameKeeper moves it only when head and hands step
		// together): the frame that finally turns the hand jumped h0 by the turn, after snapQuiet ran out at a low frame
		// rate (a swing, a cut). So a hand that did not move on the snap tic is wiped again on the first tic it moves (the
		// turn arriving), up to TURN_WAIT tics later.
		let stc = UBQS_CvKeep.Find("vr_snapTurn");
		double snapDeg = (stc && stc.GetFloat() > 10.0) ? 0.6 * stc.GetFloat() : 45.0;
		if (turned >= snapDeg || jumped || restWake)      // (restWake: back in the hand after resting, its history is old)
		{
			restWake = false;
			turnStale = (h0 - h1).Length() < STILL_UNITS;
			turnH = h0; turnTo = level.maptime + TURN_WAIT;
			h1 = h0; h2 = h0; h3 = h0;
			lastOk = false;
			snapQuiet = 2;
		}
		else if (turnStale)
		{
			if (level.maptime > turnTo) turnStale = false;
			else if ((h0 - turnH).Length() >= STILL_UNITS) { turnStale = false; snapQuiet = max(snapQuiet, 1); }
		}
		if (snapQuiet > 0) { snapQuiet--; lastOk = false; h1 = h0; h2 = h0; h3 = h0; }
		TwistTick();       // the wrist twist: the second blade (owner 11-10)
		if (keepMarksUntil > 0 && level.maptime > keepMarksUntil) { keepMarksUntil = 0; ClearLocks(); }
		if (flashTics > 0 && --flashTics == 0 && flash) flash.Dark();
		if (burnQuiet > 0) burnQuiet--;
		if (swingQuiet > 0) swingQuiet--;
		// THE SABER ITSELF, IN THE WORLD -- and the ONE motion prediction of the tic, which the beam further
		// down then shares. Placed here, from the player's own tick, because P_Ticker has already done
		// ClearInterpolation on every actor for this tic (p_tick.cpp:151-163) before the player thinks, so
		// anything written now interpolates from the end-of-last-tic pose for free.
		// DELIBERATELY ABOVE THE !Lit() RETURN: a saber in its ignition frames is still a hilt in your hand
		// and still has to be drawn, and a saber that leaves the hand has to have its hilt
		// destroyed whether it was lit or not. The old code had nothing to do on that path but turn the beam
		// off. Also above every gameplay consumer: `hand`, `dir`, `len` and `pom` are still computed from the
		// UNPREDICTED pose further down, so the prediction stays purely cosmetic.
		// THE PREDICTOR'S TUNABLES, READ BEFORE ITS ONE CALL. GlowPredict leads the HILT as well as the
		// beam and its call site is PoseTick, here -- above BladeGlow, where GlowTunables() sits. Left
		// there it is read a call too late and never at all on the paths BladeGlow returns early from
		// (ubqs_blade_glow 0, a blade under 2 units, an unlit blade); cHitch 0 then throws the sample
		// history away every tic and the world hilt loses its interpolation and its lead entirely.
		GlowTunables();
		PoseTick();
		if (!Lit())
		{
			if (!bOffhandWeapon) EndLock();
			HumOff();
			lastOk = false;
			cutPath = 0;	// a blade out of the hand or retracted starts its path sum clean
			Lights(false);
			BladeGlowOff();
			return;
		}
		// ubqs_hum: the hum runs the whole time a blade is lit and was pinned at 0.45 with no way to turn it
		// down -- the most fatiguing sound in the mod. 0 MUST BE HANDLED HERE, not just passed through: the
		// engine refuses a zero-volume sound outright (SoundEngine::StartSound: `volume <= 0` returns NULL),
		// so starting the loop at 0 and setting humming = true anyway would leave no channel for the per-tic
		// re-assert below to act on -- silence that the slider could never undo until the blade went out.
		double hv = HumVol();
		// THE HUM STARTS ON THE BLADE. BladeBase/BladeDir are a few lines below, so the emitter is
		// placed at the hand for its first tic and carried to the blade's midpoint on the same tic,
		// before anything is heard.
		if (!humming && hv > 0.0)
		{
			let hs = HumSrc(true, BladeBase());
			if (hs) { hs.A_StartSound(UBQS_Font.Hum(), HumChan(), CHANF_LOOPING, hv); humming = true; }
		}

		Vector3 hand = BladeBase(), dir = BladeDir();
		double len = BladeLen();
		Vector3 tip = hand + dir * len;
		Vector3 pom = Pommel();
		// ubqs_diag 1: dots along the blade line the script uses, to check it sits on the blade you see
		if (UInt("ubqs_diag", 0) == 1 && (level.maptime & 1))
		{
			int dc = bOffhandWeapon ? 0x00FF00 : 0xFF00FF;
			for (int i = 0; i <= 8; i++) UBQS_Data.Glow(hand + dir * (len * i / 8.0), dc, 0.03, 1.0, 2);
		}
		// THE BLADE'S OWN SPEED, less the body's: walking is not swinging (the owner, 10-01: "it makes the swing
		// sound every time i take a step"). The hum rises a little with a real swing and stays steady otherwise.
		// THE ENGINE DIVIDES ONLY THE HAND'S Z BY pixelstretch (hw_openxrdevice.cpp:595/608 -- X and Y
		// are multiplied by vr_vunits_per_meter and nothing else), so the hand's own vertical travel
		// arrives at 1/1.2 of its real size while the blade-direction part of the tip is already metric.
		// Undone on the hand term alone -- (h0 - h1) IS that term -- or an overhead chop needs about a
		// fifth more real speed to reach ubqs_swing_cut than a flat slash does.
		// A TURN OF THE TRACKING SPACE IS NOT A SWING. Last tic's tip is carried round the body by
		// however far the space turned this tic (UBQS_FrameKeeper: zero for a head turn, the whole snap
		// for a snap turn), so a snap of ANY size -- 30, 45, or 45 with the head moving against it --
		// leaves the blade where the arm left it. Before, only snaps at or above ubqs_snap_turn_deg were
		// caught, and anything under that was a free full-damage cut.
		Vector3 lastT = lastTip;
		double tturn = UBQS_FrameKeeper.TurnOf(owner);
		if (tturn != 0)
		{
			Vector3 pivot = bn - bodyStep;
			Vector2 rel = Actor.RotateVector(lastT.xy - pivot.xy, tturn);
			lastT = (pivot.x + rel.x, pivot.y + rel.y, lastT.z);
		}
		Vector3 dTip = ((tip - lastT) - bodyStep);
		Vector3 hStep = h0 - h1;	// ZScript will not dereference .z off a parenthesised expression
		dTip.z += hStep.z * (level.pixelstretch - 1.0);
		double speed = lastOk ? dTip.Length() : 0.0;
		// A COMMITTED PUSH IS A CUT TOO. `speed` is ONE TIC of tip travel, so the only motion that ever
		// reached ubqs_swing_cut was a fast ARC: a thrust moves the tip along its own axis, which is the
		// slowest motion the tip ever makes, and a draw-cut and a blade leant into a body move it less
		// still -- all three did nothing at all, for as long as you held them. So the path is INTEGRATED
		// as well as differenced: a decaying sum worth about four tics, counted at ubqs_cut_sustain of
		// itself. Integrating instead of differentiating is also what stops the turnaround of a swing
		// lying to you. 0 restores exactly the old behaviour.
		cutPath = cutPath * 0.75 + speed;
		double eff = max(speed, cutPath * clamp(0.6 /* fixed: was ubqs_cut_sustain, never a setting */, 0.0, 1.0));
		tellEff = eff; tellTic = level.maptime;
		tellStep = (0, 0, 0);
		if (lastOk) tellStep = dTip;
		// the swing's own lift on the hum. On the blade emitter this is the BASE the Doppler ride
		// bends around; on the player it is the whole of it, as before.
		// THE SWOOSH (owner 2026-10-31: "blade hum by speed"): the hum's pitch AND loudness ride the blade's own speed --
		// quieter held still, up to ubqs_hum_swing times louder and a third higher on a hard swing.
		double swingLift = clamp((speed - 3.0) / 40.0, 0.0, 1.0);
		double hpitch = 1.0 + 0.35 * swingLift;
		if (hummer) { hummer.at = hand + dir * (len * 0.5); hummer.base = hpitch; }
		else if (owner) owner.A_SoundPitch(ch, hpitch);
		// THE LINE THAT ACTUALLY WINS: this re-assert runs every tic, so a hum volume set only where the loop
		// starts would appear to work for one tic and then silently revert. Both sites read HumVol(). Dropping
		// to 0 stops the channel and clears `humming`, so raising the slider again starts a fresh loop.
		if (hv <= 0.0) { if (humming) HumOff(); }
		else { let hs = HumSrc(false, hand); if (hs) hs.A_SoundVolume(HumChan(), min(1.0, hv * (0.7 + swingLift * UF("ubqs_hum_swing", 1.1)))); }

		// THE SWING IS YOUR ARM (the owner, 10-01): the blade cuts whatever your real swing passes it through,
		// harder the faster; a real swing whooshes, pitched by its speed, and leaves a glowing trail. The speed
		// is the blade tip's own, less the body's -- walking is not swinging.
		// ubqs_swing_cut IS this mod's most-felt number: below it the blade passes through a monster and nothing
		// happens, and what counts as a hard swing depends on arm length, standing or seated, and the size of
		// the room. Every "walking registers a swing" and every "my slash did nothing" lands here. The TRAIL
		// stays 2 units below it, off the same cvar, so the deliberate "you see the arc just before it bites"
		// tell cannot drift apart from the cut.
		double cut = UF("ubqs_swing_cut", 8.0);
		MomentumTick(eff, cut);
		// THE WHOOSH AND THE BLOCK WINDOW STILL BELONG TO A REAL ARC, and only the CUT uses the
		// integral: lastFastTic buys a third of a second of hitscan immunity, and a slow lean must not
		// be able to buy that.
		if (eff >= cut)
		{
			if (speed >= cut) lastFastTic = level.maptime;
			CutAlong(eff);
			if (speed >= cut && swingQuiet <= 0)
			{
				Swing(tip, speed);
				swingQuiet = max(8 /* fixed: was ubqs_swing_gap, never a setting */, 1);
			}
		}
		if (swish) swish.tip = tip;	// it follows the blade, not the tic it was born on
		if (speed >= cut - 2.0 && lastOk && 1 /* fixed: was ubqs_trail, never a setting */) Trail(hand, tip, speed, cut);
		if (1 /* fixed: was ubqs_deflect, never a setting */)
		{
			Deflect(hand, dir, len);
			if (back) Deflect(pom, -dir, len);
		}
		Burn(hand, dir, len);
		if (back) Burn(pom, -dir, len);
		if (!bOffhandWeapon) Clash(hand, dir, len);
		prevTip = lastTip; prevBase = lastBase; prevOk = lastOk;
		prevTic = lastTic; lastTic = level.maptime;
		lastTip = tip;
		lastBase = hand;
		lastPom = pom;
		lastOk = true;
		Lights(true);
		BladeGlow(hand, dir, len, pom);
	}

	// ---- THE BLADE'S GLOW, IN THE WORLD, AHEAD OF ITSELF -- AND NEVER DRIFTING -------------------------------
	// The volumetric capsule glow (ubqs.py / vgsplit.py), two actors per blade: the white-hot CORE and the
	// coloured HALO. Placed where the blade WILL be, so it does not trail the zero-lag hand-layer saber.
	//
	// THE TIMELINE (QZD 17.3 source). One frame at wall time T (90 Hz):
	//   1. I_SetFrameTime(T). Every tic k with k*TT <= T runs (TT = 1/35 s). P_Ticker first does
	//      ClearInterpolation on EVERY actor (Prev = Pos, PrevAngles = Angles), then the player (STAT_PLAYER)
	//      ticks -> this DoEffect -> Place() below; the glow's own Tick (STAT_DEFAULT, later) moves nothing.
	//   2. The render: OpenXR SetUp writes AttackPos/OffhandPos = the hand NOW -- so the sample a tic reads
	//      is the previous frame's, ~1 frame (GLOW_AGE ms) old. The hand-layer saber is drawn at hand(T);
	//      the glow at lerp(Prev, Pos, f), f = GetTimeFrac() = T/TT - k (angles lerped with deltaangle).
	//   Without prediction Pos_k = hand(T_k - age), Prev = Pos_(k-1): drawn = hand((k-1+f)*TT - age) --
	//   one tic and one frame behind the live blade (28 + 11 ms; ~10 deg at a 565 deg/s swing).
	//   With prediction we place Pos_k = hand((k+1)*TT): extrapolate the newest sample by
	//      tau = lead * ramp * ((1 - f)*TT + age)       (lead = ubqs_glow_lead, 1 = the whole lag)
	//   and leave Prev = Pos_(k-1) ~= hand(k*TT): drawn(f) ~= hand((k+f)*TT) = the live blade.
	//   Rates are per ms of MSTimeF() between tics (samples are 2 or 3 frames apart, not one tic).
	//
	// ZERO DRIFT -- the guarantees (predict/sim.py proves each on the timeline above):
	//   * NO ACCUMULATION: the pose placed is a pure function of the last three samples (pose + MSTimeF)
	//     and GetTimeFrac. Nothing is integrated or filtered. The only carried bit is the deadband's
	//     hysteresis flag, which only switches the lead off. The yaw / yaw+180 choice in Place() is the
	//     SAME beam either way (it only picks the short way round for the engine's angle lerp), and Prev is
	//     the engine's own copy of the last placed pose, which lasts one tic.
	//   * EXACT AT REST: below GLOW_STILLIN (deg/s and units/s, hysteresis to GLOW_STILLOUT) the lead is 0 and
	//     the interpolation is cleared on entry: the glow IS the sample (error 0). Above it the lead ramps in
	//     smoothly (smoothstep to GLOW_RAMP) so tracker noise is never amplified.
	//   * NO OVERSHOOT on a stop or a reversal: angular or linear velocity reversed, or this step's speed
	//     below GLOW_STOP of the last step's -> lead 0 THAT tic and the interpolation cleared (no slide from
	//     a pose placed past the stop). Milder braking: the lead never goes past the stopping distance
	//     (v^2 / 2a at the measured deceleration). What no causal predictor can avoid: an instant stop
	//     between two samples is only seen at the next sample (sim.py reports that worst case).
	//   * THE RESIDUAL IS HIDDEN (ubqs_glow_motionfade): the white core is what reads as "a second blade"
	//     when the glow is off the tube, so it fades out with angular speed (GLOW_FADEW0..1 deg/s) and with
	//     the change of angular velocity (GLOW_FADEA0..1); the halo widens a little -- motion blur round
	//     the exact hand-layer tube. At rest and slow: the full core.
	// A fresh glow, a snap turn or a hitch starts over: placed unpredicted, interpolation cleared.
	//   BUILD 50 (the owner: "the glow lags"; predict/sim_real.py, realistic noisy input): the turn and the hand
	//   are judged APART -- a stopping turn stops the turn's lead, not the base's (the base must sit on the
	//   hilt), and only a real stop from a real speed counts (GLOW_STOP 0.6 of the last step's, from at least
	//   GLOW_STOPMINW / GLOW_STOPMINV): the 0.85 of build 49 fired on 28% of moving tics, over half of them
	//   on noise. The base's extrapolation is held to GLOW_MAXLIN.
	const GLOW_AGE = 11.1;       // ms: AttackPos is a frame old (90 Hz)
	const GLOW_TICMS = 28.5714;  // ms per tic
	const GLOW_MAXANG = 35.0;    // the most one extrapolation turns the beam (deg)
	const GLOW_MAXLIN = 4.0;     // the most it moves the base (map units)
	const GLOW_ACC = 0.5;        // how much of the acceleration term (0 = linear)
	const GLOW_STILLINW = 6.0;   // deg/s  } still below both ...
	const GLOW_STILLINV = 3.0;   // units/s}
	const GLOW_STILLOUTW = 12.0; // deg/s  } ... moving again above either
	const GLOW_STILLOUTV = 6.0;  // units/s}
	const GLOW_RAMPW = 60.0;     // deg/s: the lead fully in
	const GLOW_RAMPV = 30.0;     // units/s
	const GLOW_STOP = 0.6;       // speed below this x the last step's (or reversed): a stop -- lead 0, no slide
	const GLOW_STOPMINW = 90.0;  // ... judged only from a turn this fast (deg/s)
	const GLOW_STOPMINV = 20.0;  // ... or a hand this fast (units/s)
	const GLOW_FADEW0 = 200.0;   // deg/s: the core starts to fade ...
	const GLOW_FADEW1 = 500.0;   // ... and is gone
	const GLOW_FADEA0 = 100.0;   // deg/s of change in angular velocity between samples: the same
	const GLOW_FADEA1 = 300.0;
	UBQS_BeamGlow gCore, gHalo, gCoreB, gHaloB;   // the blade's core and halo, and the back blade's
	UBQS_WorldSaber wsaber;                  // the saber itself, in the world (null on the psprite path)
	private bool wsMirror;                   // ... which parity it was spawned with (UBQS_Data.WorldMirror)
	bool gJump;                              // (PoseTick) no usable history: place it and clear the slide
	private Vector3 gPAx;                    // ... and the turn GlowPredict applied -- unit axis and degrees --
	private double  gPAng;                   // ... so the HILT's whole frame is led by the SAME rotation as the beam
	private Array<UBQS_FX> bglow;            // the old soft dots (GlowDots, gone 2026-12-07): only cleared, for old saves
	private double gT0, gT1, gT2;            // MSTimeF of the last three samples (2 the newest)
	private Vector3 gB0, gB1, gB2;           // the blade's base, relative to the player
	private Vector3 gD0, gD1, gD2;           // the blade's direction
	private int gN;                          // samples held (0-3)
	bool gStill;                             // the deadband (hysteresis): the only carried bit
	private Vector3 gPRel, gPDir;            // GlowPredict's answer: the base (relative) and direction to place
	bool gSnapA, gSnapL;                     // ... no slide this tic: the turn / the base (still / stop / reversal)
	double gFade;                            // ... how far the core is faded (0-1)
	double gTauA, gTauL, gWs;                // ... (telemetry) the turn's and the base's lead (ms), the turn (deg/s)

	// THE PREDICTOR'S TUNABLES, READ ONCE A TIC. UBQS_Data.F does an uncached CVar.GetCVar by string name and
	// GlowPredict runs every tic for BOTH hands, so nothing inside the predictor reads a cvar at its use site:
	// BladeGlow calls GlowTunables() first, and GlowPredict has exactly one call site, below it. EVERY default
	// is the GLOW_* constant it replaces, to the digit, so behaviour is unchanged until he moves something.
	// GlowSS divides by (b - a), so the pairs are forced apart HERE rather than trusting a slider not to invert.
	// NOT exposed, deliberately: the deadband (GLOW_STILLIN/OUT*), GLOW_ACC, the stop minimums, GLOW_TICMS, the
	// 4 ms sample spacing, the 3-sample depth and the dt/epsilon guards. The exact-at-rest guarantee rests on
	// the deadband, the algorithm is written for exactly three samples, and a knob that needs a code clamp to
	// be safe should not exist.
	private double cAge, cMaxA, cMaxL, cRampW, cStop, cHitch, cFadeW0, cFadeW1, cJerk;
	private void GlowTunables()
	{
		cAge    = GLOW_AGE /* fixed: was ubqs_glow_frame_ms, never a setting */;
		cMaxA   = GLOW_MAXANG /* fixed: was ubqs_glow_maxang, never a setting */;
		cMaxL   = GLOW_MAXLIN /* fixed: was ubqs_glow_maxlin, never a setting */;
		cRampW  = max(GLOW_RAMPW /* fixed: was ubqs_glow_ramp_deg, never a setting */, GLOW_STILLOUTW + 1.0);
		cStop   = clamp(GLOW_STOP /* fixed: was ubqs_glow_stop, never a setting */, 0.05, 0.99);
		cHitch  = max(120.0 /* fixed: was ubqs_glow_hitch_ms, never a setting */, 20.0);
		cFadeW0 = GLOW_FADEW0 /* fixed: was ubqs_glow_fade_deg0, never a setting */;
		cFadeW1 = max(GLOW_FADEW1 /* fixed: was ubqs_glow_fade_deg1, never a setting */, cFadeW0 + 1.0);
		cJerk   = 1.0 /* fixed: was ubqs_glow_fade_jerk, never a setting */;
	}
	// THE HUM'S VOLUME, in one place because it is asserted in TWO (where the loop starts, and again every tic
	// below it -- the second one is the line that actually wins). ubqs_hum_off is the off hand's share: dual
	// wield is the default, so a lit pair is two stacked loops, on channels 20 and 21.
	double HumVol()
	{
		double v = 0.45 /* fixed: was ubqs_hum, never a setting */;
		if (bOffhandWeapon) v *= 1.0 /* fixed: was ubqs_hum_off, never a setting */;
		return clamp(v, 0.0, 1.0);
	}

	static Vector3 GlowRot(Vector3 v, Vector3 k, double a)
	{
		// v turned a degrees about the unit axis k (Rodrigues)
		double c = cos(a), s = sin(a);
		return v * c + (k cross v) * s + k * ((k dot v) * (1.0 - c));
	}
	static Vector3 GlowRotVec(Vector3 a, Vector3 b)
	{
		// the rotation (axis * degrees) that takes unit a to unit b
		Vector3 ax = a cross b;
		double sn = ax.Length();
		if (sn < 0.000001) return (0, 0, 0);
		return ax * (atan2(sn, a dot b) / sn);
	}
	static double GlowSS(double a, double b, double x)
	{
		double t = clamp((x - a) / (b - a), 0.0, 1.0);
		return t * t * (3.0 - 2.0 * t);
	}
	// takes this tic's sample; leaves the pose to place in gPRel/gPDir, gSnapA/L and gFade. False: no usable
	// history -- place it and jump. (No `out Vector3`: the JIT cannot pass those.) == sim_real.py pred_b50.
	private bool GlowPredict(Vector3 rel, Vector3 dir)
	{
		gPRel = rel;
		gPDir = dir;
		gPAx = (0, 0, 1);
		gPAng = 0;
		gSnapA = false;
		gSnapL = false;
		gFade = 0;
		gTauA = 0;
		gTauL = 0;
		double now = MSTimeF();
		if (gN > 0 && (now - gT2 > cHitch || now < gT2)) gN = 0;    // a hitch or a pause: start over (ubqs_glow_hitch_ms)
		bool had = gN > 0;
		if (gN == 0 || now - gT2 >= 4.0)
		{
			gT0 = gT1; gB0 = gB1; gD0 = gD1;
			gT1 = gT2; gB1 = gB2; gD1 = gD2;
			gT2 = now; gB2 = rel; gD2 = dir;
			gN = min(gN + 1, 3);
		}
		// (a second tic in the same frame reads the same AttackPos: it keeps the history and predicts again)
		if (gN < 2) return had;
		double dt = max(gT2 - gT1, 1.0);
		Vector3 v = (gB2 - gB1) / dt;               // per ms
		Vector3 w = GlowRotVec(gD1, gD2) / dt;
		double ws = w.Length() * 1000.0, vs = v.Length() * 1000.0;
		gWs = ws;
		// EXACT AT REST
		if (gStill) { if (ws > GLOW_STILLOUTW || vs > GLOW_STILLOUTV) gStill = false; }
		else if (ws < GLOW_STILLINW && vs < GLOW_STILLINV) { gStill = true; gSnapA = true; gSnapL = true; }
		if (gStill) return had;
		gFade = GlowSS(cFadeW0, cFadeW1, ws);       // ubqs_glow_fade_deg0 / ubqs_glow_fade_deg1
		bool pred = 1 /* fixed: was ubqs_glow_predict, never a setting */;
		double lead = pred ? clamp(1.0 /* fixed: was ubqs_glow_lead, never a setting */, 0.0, 2.0) : 0.0;
		double f = clamp(System.GetTimeFrac(), 0.0, 1.0);
		double tn = (1.0 - f) * GLOW_TICMS + cAge;   // ubqs_glow_frame_ms: 90 Hz 11.1, 72 Hz 13.9, 120 Hz 8.3
		double kA = lead * GlowSS(GLOW_STILLOUTW, cRampW, ws);
		double kL = lead * max(GlowSS(GLOW_STILLOUTV, GLOW_RAMPV, vs), GlowSS(GLOW_STILLOUTW, cRampW, ws));
		double linCap = cMaxL, angCap = cMaxA;      // ubqs_glow_maxlin / ubqs_glow_maxang
		if (gN >= 3)
		{
			double dt0 = max(gT1 - gT0, 1.0);
			Vector3 v0 = (gB1 - gB0) / dt0;
			Vector3 w0 = GlowRotVec(gD0, gD1) / dt0;
			double ws0 = w0.Length() * 1000.0, vs0 = v0.Length() * 1000.0;
			// ubqs_glow_fade_jerk: ONE scalar on the acceleration fade instead of exposing GLOW_FADEA0/A1 as two
			// more sliders -- this line takes the max of its result and the speed fade, so a second threshold
			// pair would buy one visible effect. Clamped to 1 so `ac = a * (1 - fade)` can never go negative.
			gFade = max(gFade, min(1.0, GlowSS(GLOW_FADEA0, GLOW_FADEA1, (w - w0).Length() * 1000.0) * cJerk));
			if (!pred) return had;
			// NO OVERSHOOT: a reversal, or nearly stopped from a real speed -- that part's lead 0, no slide
			if (ws0 > GLOW_STOPMINW && ((w dot w0) <= 0 || ws < cStop * ws0)) gSnapA = true;
			if (vs0 > GLOW_STOPMINV && ((v dot v0) <= 0 || vs < cStop * vs0)) gSnapL = true;
			// braking: never lead past the stopping distance at this deceleration; speeding up: half the
			// acceleration term
			double h = 0.5 * (dt + dt0);
			double wn = ws / 1000.0, wn0 = ws0 / 1000.0, vn = vs / 1000.0, vn0 = vs0 / 1000.0;
			if (!gSnapA)
			{
				if (wn < wn0) angCap = min(angCap, wn * wn / (2.0 * (wn0 - wn) / h));
				else w += (w - w0) * (tn * kA * 0.5 * GLOW_ACC / h);
			}
			if (!gSnapL)
			{
				if (vn < vn0) linCap = min(linCap, vn * vn / (2.0 * (vn0 - vn) / h));
				else v += (v - v0) * (tn * kL * 0.5 * GLOW_ACC / h);
			}
		}
		if (!pred) return had;
		if (!gSnapL)
		{
			gTauL = kL * tn;
			Vector3 step = v * gTauL;
			double sl = step.Length();
			if (sl > linCap) step *= linCap / sl;
			gPRel = rel + step;
		}
		if (!gSnapA)
		{
			gTauA = kA * tn;
			Vector3 rv = w * gTauA;
			double a = rv.Length();
			if (a > 0.001)
			{
				// KEEP THE TURN, not just the turned direction. The beam only ever needed its axis; the hilt
				// needs all three degrees of freedom, and leading its whole frame by this very same rotation is
				// what makes the hilt and the beam ONE RIGID BODY instead of two independent guesses -- which is
				// the owner's complaint, 10-01: "the blade detaches from the hilt when i swing".
				gPAx = rv / a;
				gPAng = min(a, angCap);
				gPDir = GlowRot(dir, gPAx, gPAng).Unit();
			}
		}
		return had;
	}
	// ---- THE SABER'S POSE: ONE PREDICTION, ONCE A TIC, ON THE HAND ------------------------------------------
	// IS THE WHOLE SABER DRAWN IN THE WORLD THIS TIC? Any no here puts the psprite saber straight back, with
	// the pose, the beam and every bit of gameplay unchanged -- the fallback is a change of picture and
	// nothing else. The four reasons, in order:
	//   ubqs_world_saber 0 -- the setting.
	//   PlayInVR -- there is no VR hand to follow. The engine sets this from the render mode it actually drew
	//     with (VRMode::SetUp, hw_vrmodes.cpp:437), and ONLY for the local camera's player -- so this one test
	//     also covers flat play, where the drawn psprite is camera-attached and AttackRoll is never written at
	//     all, AND every other player's saber in netplay, whose AttackPos nothing on this machine fills in.
	//     It is keyed on the owner, never on consoleplayer, so it stays netplay-clean.
	//   AttackPos still (0,0,0) -- the first tics of a level, before OpenXR has written a hand pose. Without
	//     this the hilt spawns inside the player's chest (HandPosOf's fallback) and then snaps out of it.
	//   a dead owner -- a hilt left hanging where a corpse's hand was. The psprite was never drawn there.
	// IT MUST BE THE SAME ANSWER A_UBShow GETS, or the hand layer hides itself while nothing takes its place.
	// It is: A_UBShow runs from the state machine inside P_PlayerThink and PoseTick from the pawn's own tick
	// just after, in the same tic, off these same four reads.
	bool WorldUp()
	{
		if (!owner || !owner.player || !owner.player.PlayInVR) return false;
		// THE TWO-HAND BRACE HIDES THE OFF HAND (SteamVR): with the off-hand grip latched the engine stops drawing
		// every layer the off-hand weapon calls (hw_weapon.cpp:832-835), the saber's hilt and blade with them, while
		// the blade went on cutting. The world saber is drawn then, whatever ubqs_world_saber says.
		bool braced = bOffhandWeapon && (owner.player.WeaponState & WF_TWOHANDSTABILIZED) != 0;
		if (UInt("ubqs_world_saber", 0) == 0 && !braced) return false;
		if (owner.health <= 0) return false;
		return (bOffhandWeapon ? owner.OffhandPos : owner.AttackPos) != (0, 0, 0);
	}
	// THE DRAW AND THE HOLSTER. A psprite's y becomes a ROTATION for a model, not a translation:
	// hw_weapon.cpp:108 hands RenderHUDModel rotation.Y = (my - WEAPONTOP) / -4 degrees, applied as
	// rotate(rotation.Y, 1, 0, 0) at models.cpp:263 -- and by then the HUD path has already turned the mesh
	// by rotate(90, 0, 1, 0) (models.cpp:272, applied to the vertex FIRST, because source order is outer to
	// inner), under which the matrix's first axis is md3 +Y. So it is a rotation about the hilt's own LATERAL
	// axis, in its forward-up plane. A_Raise / A_Lower run psp.y from WEAPONBOTTOM 128 down to WEAPONTOP 32
	// (p_pspr.h:39,41), i.e. 0 to -24 degrees, so a world hilt that ignored it would sit a quarter-turn out
	// for the whole draw and the whole holster -- about 13.7 map units at the blade tip at ubqs_size 1.00.
	// 32 = fully up = no rotation, which is where it sits every other tic.
	// The other two terms of hw_weapon.cpp:108 are zero for this weapon and are left out deliberately:
	// huds->mx / 4 is a yaw and psp.x is never written here, and huds->rotation is the 3D weapon bob, which
	// P_BobWeapon3D zeroes outright in VR (p_pspr.cpp:818-829). The engine feeds the INTERPOLATED y
	// (hw_weapon.cpp:409); the world hilt gets that for free, because +INTERPOLATEANGLES lerps the whole pose
	// this rotation is folded into.
	double PspY()
	{
		if (!owner || !owner.player) return 32.0;
		let psp = owner.player.FindPSprite(bOffhandWeapon ? PSP_OFFHANDWEAPON : PSP_WEAPON);
		return psp ? psp.y : 32.0;
	}
	// the hilt is gone and its motion history with it. Nothing may ever slide in from where an out-of-hand
	// or destroyed saber last was.
	private void PoseForget()
	{
		if (wsaber) { wsaber.Destroy(); wsaber = null; }
		gN = 0;
		gStill = false;
		gJump = true;
	}
	// THE ONE GlowPredict CALL OF THE TIC, AND IT IS ON THE HAND.
	// THE OWNER, 10-01: "the blade detaches from the hilt when i swing". It had to. The hilt was a psprite,
	// re-posed from the live controller every frame, per eye, at zero latency (RenderHUDModel, models.cpp:226
	// -> VRMode::GetWeaponTransform -> hw_openxrdevice.cpp:431-459); the beam was UBQS_BeamGlow, a world
	// actor moved once per 35 Hz tic and interpolated between. Two layers drawn at two different moments
	// cannot agree, and no overlap slider was ever going to make them. So the hilt is placed HERE, in the
	// same tic, from the same predicted pose as its beam.
	// WHY ONLY ONE CALL: GlowPredict keeps a rolling three-sample history (gT0..gT2 / gB0..gB2 / gD0..gD2)
	// plus one hysteresis bit. Call it twice in a tic -- once for the hilt and once for the emitter, which is
	// what the obvious version of this change does -- and the second call pushes the FIRST call's
	// extrapolation in as a fresh sample, so the velocity it measures and the lead it applies both COMPOUND
	// and the saber runs away on fast swings. So it is called once, on the HAND, the one thing the hilt and
	// the beam both hang off; the emitter is rigid on it and BladeGlow derives it from this answer.
	// IT IS SAFE TO FEED IT THE FRAME'S OWN BLADE DIRECTION: the states only ever ask for frames 0, 1, 2 and
	// 13-18, and UBQS_Data.Yaw() is 0 and Up() is 50 on every one of those nine -- so across every frame this
	// history can span, BladeDir() is a pure function of the controller pose and there is no frame step for
	// the predictor to mistake for a swing.
	private void PoseTick()
	{
		// NOT IN THE HAND -- thrown, or simply not the ready weapon. Nothing to draw,
		// and the history is stale: a saber caught or re-selected must appear where it IS, not slide in from
		// wherever it last was.
		if (!owner || thrown || !InHand())
		{
			PoseForget();
			return;
		}
		lastSizeIdx = SizeIdx();            // the ui telemetry reads it, so set it even with the beam off
		if (snapQuiet > 0) gN = 0;          // a snap turn / teleport is not a swing
		gJump = !GlowPredict(HandPos() - owner.pos, BladeDir());
		if (!WorldUp())
		{
			// the psprite draws the saber this tic -- but the BEAM still gets its one prediction above, so
			// ubqs_world_saber 0 is exactly the beam the owner has today.
			if (wsaber) { wsaber.Destroy(); wsaber = null; }
			return;
		}
		// THE HILT'S OWN FRAME at the hand's unpredicted pose, in METRIC space: unit vectors built from the
		// three angles, which is exactly what the world renderer's own rotations make before
		// CorrectPixelStretch squashes world Z. md3 +X is the blade axis (BladeDirOf's own fw, and
		// UBQS_Thrown.BladeVec) and md3 +Z is the blade plane's up (UBQS_Data.GlowAxis, which IS the
		// renderer's +Z for an actor at these three angles -- checked numerically against its matrices).
		double wa = HA(), wp = HP(), wr = HR();
		Vector3 fw = (cos(wp) * cos(wa), cos(wp) * sin(wa), -sin(wp));
		Vector3 uz = UBQS_Data.GlowAxis(wa, wp, wr);
		// ... led by the SAME turn GlowPredict gave the beam's axis, which is what makes the two one body
		if (gPAng != 0.0)
		{
			fw = GlowRot(fw, gPAx, gPAng).Unit();
			uz = GlowRot(uz, gPAx, gPAng).Unit();
		}
		// THE ORIGIN'S NUDGE IS TAKEN HERE, BEFORE THE DRAW/HOLSTER ROTATION. In the HUD chain the engine's
		// (0, 5, 30) and the MODELDEF Offset sit OUTSIDE that rotation (models.cpp:230 and :251 against :263)
		// and the pivot is zero (Weapon.BobPivot3D defaults to (0,0,0) and this saber does not set it), so
		// raising or lowering the saber turns the model's AXES and does not move its ORIGIN at all.
		Vector3 at = owner.pos + gPRel + UBQS_Data.WorldNudge(fw, uz, bOffhandWeapon, SizeIdx(), level.pixelstretch);
		// ... then the draw / holster rotation, in the model's own forward-up plane (= about its md3 +Y, see
		// PspY). Done here rather than as a MODELDEF PitchOffset because a MODELDEF key cannot be animated.
		double rho = -(PspY() - 32.0) / 4.0;
		if (rho != 0.0)
		{
			Vector3 f2 = fw * cos(rho) + uz * sin(rho);
			uz = uz * cos(rho) - fw * sin(rho);
			fw = f2;
		}
		// ... and back out the actor's three angles from that frame: the exact inverse of GlowAxis, the same
		// kind of solve UBQS_BeamGlow.Place does from its own. With no lead and no raise/lower rotation this
		// returns exactly (HA(), HP(), HR()), which is the recipe both matrix chains solve to.
		double pa = VectorAngle(fw.x, fw.y);
		double pp = -asin(clamp(fw.z, -1.0, 1.0));
		Vector3 u0 = (sin(pp) * cos(pa), sin(pp) * sin(pa), cos(pp));
		Vector3 l0 = (-sin(pa), cos(pa), 0);
		double pr = atan2(-(uz dot l0), uz dot u0);
		// the same (sprite, frame) pair A_UBShow would have drawn -- SpriteNow() for the size, the colour and
		// one blade or two, frameNow for the animation. MODELDEF is keyed on (class, sprite, frame)
		// (models.cpp:1313) and the world draw reads actor->sprite / actor->frame straight
		// (hw_sprites.cpp:885), so this is how every one of those is chosen, per tic, from ZScript.
		int spr = GetSpriteIndex(SpriteNow());
		bool hj = gJump;
		bool mir = UBQS_Data.WorldMirror(bOffhandWeapon);
		if (wsaber && wsMirror != mir)
		{
			// he changed hands mid-level (vr_control_scheme is CVAR_ARCHIVE|CVAR_GLOBALCONFIG, so he can):
			// the class carries the parity, so the other one has to be built. One tic with no hilt.
			wsaber.Destroy();
			wsaber = null;
		}
		if (!wsaber)
		{
			// THE HANDEDNESS IS THE CLASS. See UBQS_Data.WorldMirror: the engine reflects whichever hand has
			// physical index 0, which is the OFF hand under the default right-handed vr_control_scheme and
			// the MAIN hand under a left-handed one. A world actor is never reflected, so the parity goes
			// back into the MODELDEF yscale sign -- which means two classes, and this is where one is picked.
			wsMirror = mir;
			wsaber = UBQS_WorldSaber(Actor.Spawn(mir ? "UBQS_WorldSaberOff" : "UBQS_WorldSaber", at));
			if (!wsaber) return;
			hj = true;
		}
		wsaber.Place(at, pa, pp, pr, UBQS_Data.WorldScale(SizeIdx()), spr, frameNow, hj, gSnapA, gSnapL);
	}
	private void BladeGlow(Vector3 base, Vector3 dir, double len, Vector3 pom)
	{
		double str = 0.0 /* fixed: was ubqs_blade_glow, never a setting */;
		// retracted (or off): no glow at all -- it comes back fresh, so nothing sweeps in from where it was
		// A LOCK BRINGS THIS ONE UP whatever ubqs_blade_glow says, because it is the half of the swap
		// that looks right when the blades are crossed. 0.6 is its designed strength.
		if (Locked() && str <= 0.01) str = 0.6;
		if (len < 2.0 || str <= 0.01) { BladeGlowOff(); return; }
		GlowTunables();                     // once a tic, never inside GlowPredict
		// ubqs_beam_shift: where along the blade's line the WORLD BEAM starts, for fitting a hilt that is not
		// Wardust's. It is applied HERE and nowhere else -- deliberately NOT in BladeBase(), which is the
		// origin of the cut line (CutAlong), the blade-on-blade contact line (Clash), the block and deflect
		// origin and the dynamic lights. A look slider must not move where the blade cuts. Both base and
		// pommel move together, so the overlap room below and the back blade's offset are unchanged.
		// Note: ubqs_diag 2's telemetry computes the base without the shift, so with a shift set it reports
		// exactly that many units of base error -- which is the truth: the beam IS that far off the blade line.
		double shift = clamp(0.0 /* fixed: was ubqs_beam_shift, never a setting */, -8.0, 8.0);
		if (shift != 0.0) { base += dir * shift; pom += dir * shift; }
		// THE PREDICTION WAS ALREADY DONE THIS TIC, ON THE HAND, IN PoseTick -- never here. GlowPredict keeps
		// a rolling three-sample history (gT0..gT2 / gB0..gB2 / gD0..gD2) plus one hysteresis bit; call it
		// twice in a tic -- once for the hilt and once for the emitter, which is what the obvious version of
		// this change does -- and the second call pushes the FIRST call's extrapolation in as a fresh sample,
		// so the velocity it measures and the lead it applies both COMPOUND, and the saber runs away on fast
		// swings. So it is called once, on the hand, which is the one thing the hilt and the beam both hang
		// off. The emitter is RIGID on it -- EmitAlong straight down the blade -- so it is DERIVED from that
		// one answer here instead of predicted again. That is what makes the hilt the player now sees and this
		// beam physically incapable of disagreeing (the owner, 10-01: "the blade detaches from the hilt when i
		// swing").
		// (snapQuiet and lastSizeIdx moved to PoseTick with the sample. lastSizeIdx has to be set even on the
		// tics the beam is off, because the ui telemetry reads it.)
		bool jump = gJump;
		bool sA = gSnapA, sL = gSnapL;
		Vector3 pDir = gPDir;
		Vector3 nDir = -pDir;
		Vector3 pb = owner.pos + gPRel + pDir * UBQS_Data.EmitAlong(SizeIdx());
		// the pommel rides the same hilt: as far down the (predicted) beam as it is down the real one
		Vector3 pp = pb + pDir * ((pom - base) dot dir);
		int ci = -1 /* fixed: was ubqs_blade_glow_color, never a setting */;
		int col = (ci < 0) ? ColIdx() : clamp(ci, 0, UBQS_Data.NCOL - 1);
		// BUILD 51 (the owner: "far too fat"): the shells are built in world units at the film look (vgface.py:
		// white core out to ~0.33 = the emitter mouth, the colour tight round it, a faint bloom to 2.8), drawn 1:1
		// at ubqs_glow_width 1.2 -- its old default, so a saved setting keeps meaning "the designed width"
		double w = 1.2 /* fixed: was ubqs_glow_width, never a setting */ / 1.2 * UBQS_Data.Size(SizeIdx());
		int q = clamp(3 /* fixed: was ubqs_glow_quality, never a setting */, 1, 4);
		double a = clamp(str / 0.6, 0.0, 1.0);   // the capsule's profile is designed at alpha 1 = the default 0.6
		double fade = 1 /* fixed: was ubqs_glow_motionfade, never a setting */ ? gFade : 0.0;
		// ubqs_glow_fade_widen: the other half of motionfade -- the halo widening that is supposed to read as
		// motion blur. It was an inline literal, and width is the thing he has called out twice.
		double ac = a * (1.0 - fade), wh = w * (1.0 + clamp(0.25 /* fixed: was ubqs_glow_fade_widen, never a setting */, 0.0, 1.0) * fade);
		// THE BEAM REACHES THE HILT (build 54; the owner, 10-01: "give life to that beam thing"). Each
		// shell fades in over a length that grows with its radius (vgface.py), so AT the emitter mouth
		// the glow is only about 13% of full: measured off the shipped meshes with tools/joint51vs52.py,
		// the core reaches full 0.5 units above the mouth and the halo 1.5. That dim band is a dark gap
		// between the hilt and where the beam becomes visible -- it is there with ZERO prediction error,
		// and it is why the beam looks detached even standing still. Start each part its OWN fade-in
		// length below the mouth and lengthen it to match, so the tip does not move and each part is at
		// full strength exactly where it leaves the hilt, with only its faint taper behind.
		// Per part: the halo blooms to 2.8 units against a hilt of 0.62, so a halo overlap big enough to
		// matter sleeves the hilt in light (tried at 4 units; it swallowed the hilt).
		double room = -((pom - base) dot dir);
		double cap = room * (back ? 0.45 : 0.9);
		double ovC = clamp(min(0.5 /* fixed: was ubqs_glow_overlap_core, never a setting */, cap), 0.0, 4.0);
		double ovH = clamp(min(1.5 /* fixed: was ubqs_glow_overlap_halo, never a setting */, cap), 0.0, 4.0);
		gHalo = UBQS_BeamGlow.Put(gHalo, false, pb - pDir * ovH, pDir, len + ovH, wh, col, q, a, jump, sA, sL);
		gCore = UBQS_BeamGlow.Put(gCore, true, pb - pDir * ovC, pDir, len + ovC, w, col, q, ac, jump, sA, sL);
		if (back)
		{
			gHaloB = UBQS_BeamGlow.Put(gHaloB, false, pp + pDir * ovH, nDir, len + ovH, wh, col, q, a, jump, sA, sL);
			gCoreB = UBQS_BeamGlow.Put(gCoreB, true, pp + pDir * ovC, nDir, len + ovC, w, col, q, ac, jump, sA, sL);
		}
		else
		{
			if (gHaloB) gHaloB.Destroy();
			if (gCoreB) gCoreB.Destroy();
			gHaloB = null;
			gCoreB = null;
		}
	}
	private void BladeGlowOff()
	{
		for (int i = 0; i < bglow.Size(); i++) if (bglow[i]) bglow[i].Destroy();
		bglow.Clear();
		if (gCore) gCore.Destroy();
		if (gHalo) gHalo.Destroy();
		if (gCoreB) gCoreB.Destroy();
		if (gHaloB) gHaloB.Destroy();
		gCore = null;
		gHalo = null;
		gCoreB = null;
		gHaloB = null;
		// NOT gN / gStill any more. The motion history belongs to the HILT as well now (PoseTick), and the
		// hilt is drawn whenever the saber is in your hand -- blade retracted, ubqs_blade_glow 0 --
		// so wiping it here would make the hilt JUMP on every one of those tics instead of sliding, which is a
		// 35 Hz staircase on an opaque object in your hand. PoseTick's PoseForget() forgets it when the saber
		// really LEAVES the hand, which is the only moment it is actually stale, and a
		// beam coming back spawns fresh actors, which forces its own jump inside Put().
	}

	// ---- THE SWING TRAIL: the path the blade swept this tic, filled with fading glow (particles, no light) ----
	private void Trail(Vector3 base, Vector3 tip, double speed, double cut)
	{
		// Soft glows of the blade's colour along the arc it swept, evenly spaced: one blob pair at the cut
		// threshold and one more for every 8 units a tic above it, up to ubqs_trail_steps. The ramp is
		// measured from `cut` and not from a bare 8, so the two cannot drift apart -- and at the shipped cap
		// of 2 this is bit-identical to the old `clamp(int(speed / 8.0), 1, 2)` at every speed.
		// The CAP is what the slider sets, and the whole of its range is reachable on a real swing: 2 blobs at
		// cut + 8 units a tic, 3 at cut + 16, 4 at cut + 24. The mod's own idea of a hard swing (where the
		// whoosh saturates) is 24, so 4 is a genuinely hard arc and not a number he can never see.
		// ubqs_trail_life is the knob that turns dots into a streak; it is fully live over its whole range.
		int rgb = RgbNow();
		int most = clamp(2 /* fixed: was ubqs_trail_steps, never a setting */, 1, 4);
		int life = clamp(6 /* fixed: was ubqs_trail_life, never a setting */, 1, 24);
		int steps = clamp(1 + int((speed - cut) / 8.0), 1, most);
		for (int i = 0; i < steps; i++)
		{
			double s = (i + 0.5) / steps;
			Vector3 b = lastBase + (base - lastBase) * s;
			Vector3 e = lastTip + (tip - lastTip) * s;
			UBQS_Data.TrailGlow(b + (e - b) * 0.6, rgb, 0.10, 0.4, life);     // (specks or glows: zscript.txt TrailGlow)
			UBQS_Data.TrailGlow(b + (e - b) * 0.95, rgb, 0.12, 0.5, life);
		}
	}

	// ---- CUT: whatever the blade is in ------------------------------------------------------------------
	// ---- GUN BONSAI MELEE UPGRADES (see the fields) -----------------------------------------------
	void UpgRefresh()
	{
		if (upgTic > 0 && level.maptime >= upgTic && level.maptime - upgTic < 35) return;
		upgTic = max(level.maptime, 1);
		uMomentum = UBQS_Upg.Lv(self, "Momentum");
		uRiposte  = UBQS_Upg.Lv(self, "RiposteEdge");
		uPierce   = UBQS_Upg.Lv(self, "PiercingReturn");
		uThrow    = UBQS_Upg.Lv(self, "SaberThrow");
		gbOn      = UBQS_Upg.Svc() != null;
		uBM       = UBQS_Upg.Lv(self, "BattleMeditation");
		uBarrage  = UBQS_Upg.Lv(self, "SaberBarrage");
		uReturning = UBQS_Upg.Lv(self, "ReturningBlade");
		uStrike   = UBQS_Upg.Lv(self, "StrikeTrue");
		uKyber    = UBQS_Upg.Lv(self, "KyberAttunement");
		uPoint    = UBQS_Upg.Lv(self, "PointTaken");
		uRunThrough = UBQS_Upg.Lv(self, "RunThrough");
		uRtS      = UBQS_Upg.Lv(self, "ReturnToSender");
		uGuided   = UBQS_Upg.Lv(self, "GuidedReturn");
		uDeflector = UBQS_Upg.Lv(self, "Deflector");
		uPrecog   = UBQS_Upg.Lv(self, "Precognition");
		uDouble   = UBQS_Upg.Lv(self, "DoubleBladed");
		uCross    = UBQS_Upg.Lv(self, "CrossGuard");
		uClash    = UBQS_Upg.Lv(self, "Clash");
	}

	// (the cut, the block and the clash stood here: they are ubqs_blade.zs, an `extend class UBQS_SaberBase`)


	// ---- THE THROW -----------------------------------------------------------------------------------------
	void Throw()
	{
		if (thrown || !owner) { ClearLocks(); return; }
		Vector3 hand = HandPos();
		let t = UBQS_Thrown(Actor.Spawn("UBQS_Thrown", hand));
		if (!t) { ClearLocks(); return; }
		t.target = owner;
		t.master = owner;
		t.launcher = self;
		// WHICH SABER THREW IT, for Gun Bonsai's VR patch: the flying blade's tracer is this weapon, which
		// it reads as the weapon's own claim (target and master are the thrower). Nothing else reads it.
		t.tracer = self;
		UpgRefresh();
		t.extraHops = uThrow;
		// SABER BARRAGE / RETURNING BLADE (Gun Bonsai VR): the cut on the way home is an unlock under the patch (-1: no
		// patch, it cuts as it always did), and the extra passes over the marks
		t.barrage = gbOn ? uBarrage : -1;
		t.passes = uReturning;
		t.cutDmg = UF("ubqs_damage", 30.0);
		t.col = ColIdx();
		// THE SECOND BLADE LIGHTS AS IT LEAVES YOUR HAND (ubqs_throw_double): a staff spinning is the throw
		t.dbl = back || 1 /* fixed: was ubqs_throw_double, never a setting */;
		t.bladeLen = FullLen();
		for (int i = 0; i < locks.Size(); i++) if (locks[i]) t.route.Push(locks[i]);
		locks.Clear();
		// THE SPIN PLANE: your wrist decides -- thrown with the hand upright it goes end over end, turned on its side
		// it goes flat (ubqs_throw_plane, which chose 1 always flat / 2 always end over end, is no setting)
		int plane = 0 /* fixed: was ubqs_throw_plane, never a setting */;
		double r = abs(HR());
		bool vert = (plane == 2) || (plane == 0 && (r < 45.0 || r > 135.0));
		// THE ARM'S OWN THROW: its speed and direction at the moment it let go. A hard throw flies fast and far,
		// along your swing (steadied toward where the hand points). Locked enemies are always flown to.
		Vector3 d = Aim();
		double flySpeed = UBQS_Throw.SABER_MIN, range = 512.0 /* fixed: was ubqs_throw_range, never a setting */;
		// ubqs_throw_blend: how much of the throw is the direction the arm actually MOVED and how much is where
		// the hand points. 1 = all arm (honest), 0 = all aim (accurate) -- the classic VR slider.
		// ubqs_throw_speed multiplies the result, so it covers the still-hand base of 26 and the real-throw
		// clamp alike: the cosmetic spin was already a slider and the actual flight speed was not.
		// THE ARM SETS THE SPEED (2026-11-25, ONE THROW's middle ground): the hand's peak, m/s, from the minimum throw
		// (MIN_MPS, 14 map units a tic) to a hard one (MIN_MPS + 2.8, 44); a marked throw too, which leaves along the
		// arm's line and curves into the marks (UBQS_Thrown PH_ROUTE, UBQS_Throw.Turn). It was 22..44 straight out (any
		// throw at 22 at least), and straight at the mark: the saber flew like a shot.
		// ONE STANDARD THROW (owner 2026-12-07): the reading and the line are the series' one (70% the arm, 30% where the
		// hand points). THE SABER KEEPS ITS OWN SPEED (the owner's exception: its fast top speed stays): SABER_MIN (14 map
		// units a tic) at MIN_MPS to SABER_CAP (44, about 45 m/s) at MIN_MPS + 2.8 m/s, a flying weapon with no gravity.
		ThrowPeak();
		let pp = PlayerPawn(owner);
		if (pp && tPeakV.Length() > 0.01)
		{
			d = UBQS_Throw.Line(pp, HandIdx(), tPeakV);
			double k = clamp((tPeakMs - UBQS_Throw.MIN_MPS) / 2.8, 0.0, 1.0);
			flySpeed = UBQS_Throw.SABER_MIN + (UBQS_Throw.SABER_CAP - UBQS_Throw.SABER_MIN) * k;
			range *= 0.8 + 0.8 * k;
		}
		// THE AIM ASSIST (ONE STANDARD THROW): painted, it leaves halfway between the throw's line and the first mark and
		// curves in at 9 degrees a tic (UBQS_Thrown PH_ROUTE); nothing painted, a monster within 12 degrees of the line
		// turns its heading (its height and speed kept)
		if (pp)
		{
			Actor first = null;
			for (int i = 0; i < t.route.Size() && !first; i++) if (t.route[i] && t.route[i].health > 0) first = t.route[i];
			if (first) d = UBQS_Throw.Halfway(d, level.Vec3Diff(hand, first.pos + (0, 0, first.height * 0.5)));
			else { Vector3 bv = UBQS_Throw.Bend(pp, d * flySpeed, hand, UBQS_Throw.Cone(pp, hand, d)); if (bv.Length() > 0.001) d = bv.Unit(); }
			UBQS_Throw.Log(pp, HandIdx(), "thrown", tPeakMs, flySpeed * TICRATE / UBQS_Throw.Vu());
		}
		flySpeed *= clamp(1.0 /* fixed: was ubqs_throw_speed, never a setting */, 0.5, 2.0);
		t.Speed = flySpeed;
		t.range = range;
		t.Launch(d, vert);
		thrown = t;
		Lights(false);
		owner.A_StartSound(UBQS_Font.Swing(), CHAN_WEAPON, 0, 1.0 /* fixed: was ubqs_vol_swing, never a setting */);
	}
	// BACK IN THE HAND: it lights again as it lands
	void Caught()
	{
		thrown = null;
		ignited = true;
		if (owner)
		{
			owner.A_StartSound("ubqs/catch", CHAN_AUTO, 0, 0.8);
		}
	}

	// ---- LIGHT ---------------------------------------------------------------------------------------------
	// ubqs_lights: 0 none; 1 QUEST -- one light per saber, mid-blade;
	// 2 two per blade; 3 three per blade (PC). ubqs_lights_offhand switches the off blade's own light.
	// Every light is one attached light on a reused actor, moved, never respawned.
	private void Lights(bool on)
	{
		int mode = on ? UInt("ubqs_lights", 1) : 0;
		int want = clamp(mode, 0, 3);
		// THE OFF BLADE'S LIGHT IS NOW A SWITCH, NOT A GUESS (ubqs_lights_offhand). This used to be
		// "when your two blades are close together only the main hand's lights them both", written as
		// 40.0 MAP UNITS -- and a map unit is 1/34 m (hw_vrmodes.cpp:94), so the cut-off was 1.17 m.
		// Hands are never that far apart, so the off blade was unlit in every normal dual-wield pose.
		// One answer instead of two: ubqs_lights sets the detail, this sets whether the off hand has one.
		if (bOffhandWeapon && !UInt("ubqs_lights_offhand", 1)) want = 0;
		while (glow.Size() > want)
		{
			let l = glow[glow.Size() - 1];
			if (l) l.Destroy();
			glow.Pop();
		}
		if (want == 0) return;
		Vector3 hand = HandPos(), dir = BladeDir();
		double len = BladeLen();
		hand = BladeBase();
		if (back) { Vector3 pm = Pommel(); double full = (hand + dir * len - (pm - dir * len)).Length(); hand = pm - dir * len; len = full; }   // a staff: the light runs the whole double blade
		int rgb = RgbNow();
		double rad = (want == 1) ? 26.0 + len * 0.85 : ((want == 2) ? 18.0 + len * 0.6 : 14.0 + len * 0.45);
		for (int k = 0; k < want; k++)
		{
			double t = (want == 1) ? 0.45 : ((want == 2) ? 0.25 + 0.5 * k : 0.15 + 0.35 * k);
			Vector3 at = hand + dir * (len * t);
			if (k >= glow.Size()) glow.Push(UBQS_Light(Actor.Spawn("UBQS_Light", at)));
			let l = glow[k];
			if (!l) continue;
			l.SetOrigin(at, true);
			l.Look(rgb, rad);
		}
	}
	// A SHORT FLASH: a hit, a block, a clash, a burn. One light, reused, a few tics.
	void FlashAt(Vector3 at, double rad, int tics)
	{
		// ubqs_flash: dropping ubqs_lights to 0 for frames silently took the hit, block, deflect, clash, guard
		// and burn flashes with it -- the player lost his combat FEEDBACK meaning only to lose the blade light,
		// and could not have one without the other. 1 (the default) is exactly as it shipped; 2 keeps the
		// flashes even with the blade light off; 0 drops them and keeps the light.
		int fl = 1 /* fixed: was ubqs_flash, never a setting */;
		if (fl <= 0 || rad <= 0) return;
		if (!flash) flash = UBQS_Light(Actor.Spawn("UBQS_Light", at));
		if (!flash) return;
		flash.SetOrigin(at, false);
		flash.Look(0xFFF0E0, rad);
		flashTics = max(flashTics, tics);
	}
	private void KillLights()
	{
		BladeGlowOff();
		// the hilt in the world goes with them, and the motion history with it: death, a weapon swap, the end
		// of a level. Nothing should ever slide in from the last place a destroyed saber was. This is also the
		// new home of the gN / gStill reset that BladeGlowOff used to do, because here it means what it says.
		PoseForget();
		for (int k = 0; k < glow.Size(); k++) if (glow[k]) glow[k].Destroy();
		glow.Clear();
		if (flash) flash.Destroy();
		flash = null;
		if (lockCore) lockCore.Destroy();
		if (lockHalo) lockHalo.Destroy();
	}
	override void OnDestroy()
	{
		KillLights();
		ClearLocks();
		// the two sound emitters are ours: nothing else will clean them up
		if (hummer) { hummer.Destroy(); hummer = null; }
		if (swish) { swish.Destroy(); swish = null; }
		if (thrown) thrown.Destroy();
		Super.OnDestroy();
	}
	override void DetachFromOwner()
	{
		KillLights();
		// the blade's hum emitter goes with the saber, or it is left humming in mid air
		HumOff();
		ignited = false;
		Super.DetachFromOwner();
	}
	// 2026-12-12 code read: THE SABER TRAVELS, level.maptime DOES NOT. Every stamp below is a level.maptime from the
	// map it was set on, and the next map starts its clock again at 0 (a hub return at that level's own old time). Nothing
	// reset them, so after a 12-minute map lock-on painted nothing for 12 minutes (now - lastPaintTic < 3 stayed true),
	// a cross guard or a primed Riposte held from the last map stayed on, and a blade lock never timed out. Travelled()
	// is the engine's own hook for this; StampsCheck() in DoEffect catches the clock running backwards by any other
	// way (a stamp ahead of now). Every stamp goes back to what a freshly given saber has.
	private int stampSeen;
	private void ResetStamps()
	{
		upgTic = 0; crossBoltTic = 0; impaled = null; impaleUntil = 0;
		primedUntil = -1; lastFastTic = 0; lastPaintTic = 0; knockQuiet = 0; twLast = 0; keepMarksUntil = 0;
		lastTic = -1; prevTic = -1; lastOk = false; prevOk = false; befTic = -1;
		cutWho.Clear(); cutWhen.Clear(); stopped.Clear(); stoppedTic.Clear();
		gazeTic = -1; gazeMo = null; lastBlockTic = 0; lastDeflectTic = -1;
		guardUntil = -1; lockSince = 0; lastTouch = 0; nextSnap = 0;
		if (inLock) { inLock = false; if (owner) owner.A_StopSound(22); }
		locks.Clear();
		stampSeen = level.maptime;
	}
	private void StampsCheck()
	{
		if (level.maptime < stampSeen) ResetStamps();
		stampSeen = level.maptime;
	}
	override void Travelled()
	{
		ResetStamps();
		Super.Travelled();
	}

	States
	{
	Spawn:
		UBPK A -1;
		Stop;
	Select:
		UBSP R 1 { A_UBShow(17); A_Raise(12); }
		Loop;
	Deselect:
		UBSP Q 1 { A_UBShow(16); A_UBOff(); }
		UBSP P 1 A_UBShow(15);
		UBSP O 1 A_UBShow(14);
		UBSP N 1 A_UBShow(13);
	DeselectLoop:
		UBSP R 1 { A_UBShow(17); A_Lower(12); }
		Loop;
	Ready:
		UBSP N 2 { A_UBOn(); A_UBShow(13); }
		UBSP O 2 A_UBShow(14);
		UBSP P 2 A_UBShow(15);
		UBSP Q 2 A_UBShow(16);
	ReadyLoop:
		UBSP AAA 1 A_UBReady(0);
		UBSP BBB 1 A_UBReady(1);
		UBSP CCC 1 A_UBReady(2);
		Loop;
	// FIRE: hold to lock on, throw with your arm (the swing itself is the attack -- see DoEffect)
	Fire:
		UBSP A 0 { A_UBShow(0); return A_UBHoldBegin(); }
	FireHold:
		UBSP A 1 { A_UBShow(0); return A_UBHold(); }
		Loop;
	// ALT: the Force push (ubqs_alt 1), or the second blade (ubqs_alt 0)
	AltFire:
		UBSP A 0 { A_UBShow(0); return A_UBAltFire(); }
	AltDone:
		UBSP A 8 A_UBShow(0);
		Goto ReadyLoop;
	// NEVER ENTERED. The engine registers a sprite name only when some state uses it, and MODELDEF stops
	// the game on a name it does not know -- so every size x colour x blades name the psprite is switched
	// to, and the thrown saber's, is named here once.
	// (2026-12-22: the S, L, M and N names below have no pictures and no model blocks any more. The names stay, as the 40
	// V names do further down: taking 320 names out would renumber every sprite registered after them, in this mod and in
	// every mod loaded after it, and a script that keeps a sprite as a plain number in a save would then draw the wrong one.)
	GlowHold:
		G3BS A -1 Bright;
		Stop;
	// HAND ON THE HILT's overlay (A_UBHand sets its sprite and frame every tic: UBHH A-E = blade sizes 1-5, TNT1 hidden)
	HiltHand:
		UBHH A -1;
		Stop;
	HiltHandReg:
		UBHH BCDE 0; UBHS ABCDE 0; UBHD ABCDE 0;
		Stop;
	Register:
		UXPD A 0; UXPD B 0; UXPD C 0; UXPD D 0; UXPD E 0; UXPD F 0; UXPD G 0; UXPD H 0; UXPD I 0;
		UXPD J 0; UXPD K 0; UXPD L 0; UXPD M 0; UXPD N 0; UXPD O 0; UXPD P 0; UXPD Q 0; UXPD R 0;
		UXFH A 0; UXFH B 0; UXFH C 0; UXFH D 0; UXFH E 0; UXFH F 0; UXFH G 0; UXFH H 0; UXFH I 0;
		UXFH J 0; UXFH K 0; UXFH L 0; UXFH M 0; UXFH N 0; UXFH O 0; UXFH P 0; UXFH Q 0; UXFH R 0;
		UXFL A 0; UXFL B 0; UXFL C 0; UXFL D 0; UXFL E 0; UXFL F 0; UXFL G 0;
		UXFL H 0; UXFL I 0; UXFL J 0; UXFL K 0; UXFL L 0; UXFL M 0;
		G1BD A 0; G1BS A 0; G1CD A 0; G1CS A 0; G1GD A 0; G1GS A 0; G1OD A 0; G1OS A 0; G1PD A 0; G1PS A 0;
		G1RD A 0; G1RS A 0; G1WD A 0; G1WS A 0; G1YD A 0; G1YS A 0; G2BD A 0; G2BS A 0; G2CD A 0; G2CS A 0;
		G2GD A 0; G2GS A 0; G2OD A 0; G2OS A 0; G2PD A 0; G2PS A 0; G2RD A 0; G2RS A 0; G2WD A 0; G2WS A 0;
		G2YD A 0; G2YS A 0; G3BD A 0; G3BS A 0; G3CD A 0; G3CS A 0; G3GD A 0; G3GS A 0; G3OD A 0; G3OS A 0;
		G3PD A 0; G3PS A 0; G3RD A 0; G3RS A 0; G3WD A 0; G3WS A 0; G3YD A 0; G3YS A 0; G4BD A 0; G4BS A 0;
		G4CD A 0; G4CS A 0; G4GD A 0; G4GS A 0; G4OD A 0; G4OS A 0; G4PD A 0; G4PS A 0; G4RD A 0; G4RS A 0;
		G4WD A 0; G4WS A 0; G4YD A 0; G4YS A 0; G5BD A 0; G5BS A 0; G5CD A 0; G5CS A 0; G5GD A 0; G5GS A 0;
		G5OD A 0; G5OS A 0; G5PD A 0; G5PS A 0; G5RD A 0; G5RS A 0; G5WD A 0; G5WS A 0; G5YD A 0; G5YS A 0;
		K1BD A 0; K1BS A 0; K1CD A 0; K1CS A 0; K1GD A 0; K1GS A 0; K1OD A 0; K1OS A 0; K1PD A 0; K1PS A 0;
		K1RD A 0; K1RS A 0; K1WD A 0; K1WS A 0; K1YD A 0; K1YS A 0; K2BD A 0; K2BS A 0; K2CD A 0; K2CS A 0;
		K2GD A 0; K2GS A 0; K2OD A 0; K2OS A 0; K2PD A 0; K2PS A 0; K2RD A 0; K2RS A 0; K2WD A 0; K2WS A 0;
		K2YD A 0; K2YS A 0; K3BD A 0; K3BS A 0; K3CD A 0; K3CS A 0; K3GD A 0; K3GS A 0; K3OD A 0; K3OS A 0;
		K3PD A 0; K3PS A 0; K3RD A 0; K3RS A 0; K3WD A 0; K3WS A 0; K3YD A 0; K3YS A 0; K4BD A 0; K4BS A 0;
		K4CD A 0; K4CS A 0; K4GD A 0; K4GS A 0; K4OD A 0; K4OS A 0; K4PD A 0; K4PS A 0; K4RD A 0; K4RS A 0;
		K4WD A 0; K4WS A 0; K4YD A 0; K4YS A 0; K5BD A 0; K5BS A 0; K5CD A 0; K5CS A 0; K5GD A 0; K5GS A 0;
		K5OD A 0; K5OS A 0; K5PD A 0; K5PS A 0; K5RD A 0; K5RS A 0; K5WD A 0; K5WS A 0; K5YD A 0; K5YS A 0;
		L1BD A 0; L1BS A 0; L1CD A 0; L1CS A 0; L1GD A 0; L1GS A 0; L1OD A 0; L1OS A 0; L1PD A 0; L1PS A 0;
		L1RD A 0; L1RS A 0; L1WD A 0; L1WS A 0; L1YD A 0; L1YS A 0; L2BD A 0; L2BS A 0; L2CD A 0; L2CS A 0;
		L2GD A 0; L2GS A 0; L2OD A 0; L2OS A 0; L2PD A 0; L2PS A 0; L2RD A 0; L2RS A 0; L2WD A 0; L2WS A 0;
		L2YD A 0; L2YS A 0; L3BD A 0; L3BS A 0; L3CD A 0; L3CS A 0; L3GD A 0; L3GS A 0; L3OD A 0; L3OS A 0;
		L3PD A 0; L3PS A 0; L3RD A 0; L3RS A 0; L3WD A 0; L3WS A 0; L3YD A 0; L3YS A 0; L4BD A 0; L4BS A 0;
		L4CD A 0; L4CS A 0; L4GD A 0; L4GS A 0; L4OD A 0; L4OS A 0; L4PD A 0; L4PS A 0; L4RD A 0; L4RS A 0;
		L4WD A 0; L4WS A 0; L4YD A 0; L4YS A 0; L5BD A 0; L5BS A 0; L5CD A 0; L5CS A 0; L5GD A 0; L5GS A 0;
		L5OD A 0; L5OS A 0; L5PD A 0; L5PS A 0; L5RD A 0; L5RS A 0; L5WD A 0; L5WS A 0; L5YD A 0; L5YS A 0;
		M1BD A 0; M1BS A 0; M1CD A 0; M1CS A 0; M1GD A 0; M1GS A 0; M1OD A 0; M1OS A 0; M1PD A 0; M1PS A 0;
		M1RD A 0; M1RS A 0; M1WD A 0; M1WS A 0; M1YD A 0; M1YS A 0; M2BD A 0; M2BS A 0; M2CD A 0; M2CS A 0;
		M2GD A 0; M2GS A 0; M2OD A 0; M2OS A 0; M2PD A 0; M2PS A 0; M2RD A 0; M2RS A 0; M2WD A 0; M2WS A 0;
		M2YD A 0; M2YS A 0; M3BD A 0; M3BS A 0; M3CD A 0; M3CS A 0; M3GD A 0; M3GS A 0; M3OD A 0; M3OS A 0;
		M3PD A 0; M3PS A 0; M3RD A 0; M3RS A 0; M3WD A 0; M3WS A 0; M3YD A 0; M3YS A 0; M4BD A 0; M4BS A 0;
		M4CD A 0; M4CS A 0; M4GD A 0; M4GS A 0; M4OD A 0; M4OS A 0; M4PD A 0; M4PS A 0; M4RD A 0; M4RS A 0;
		M4WD A 0; M4WS A 0; M4YD A 0; M4YS A 0; M5BD A 0; M5BS A 0; M5CD A 0; M5CS A 0; M5GD A 0; M5GS A 0;
		M5OD A 0; M5OS A 0; M5PD A 0; M5PS A 0; M5RD A 0; M5RS A 0; M5WD A 0; M5WS A 0; M5YD A 0; M5YS A 0;
		N1BD A 0; N1BS A 0; N1CD A 0; N1CS A 0; N1GD A 0; N1GS A 0; N1OD A 0; N1OS A 0; N1PD A 0; N1PS A 0;
		N1RD A 0; N1RS A 0; N1WD A 0; N1WS A 0; N1YD A 0; N1YS A 0; N2BD A 0; N2BS A 0; N2CD A 0; N2CS A 0;
		N2GD A 0; N2GS A 0; N2OD A 0; N2OS A 0; N2PD A 0; N2PS A 0; N2RD A 0; N2RS A 0; N2WD A 0; N2WS A 0;
		N2YD A 0; N2YS A 0; N3BD A 0; N3BS A 0; N3CD A 0; N3CS A 0; N3GD A 0; N3GS A 0; N3OD A 0; N3OS A 0;
		N3PD A 0; N3PS A 0; N3RD A 0; N3RS A 0; N3WD A 0; N3WS A 0; N3YD A 0; N3YS A 0; N4BD A 0; N4BS A 0;
		N4CD A 0; N4CS A 0; N4GD A 0; N4GS A 0; N4OD A 0; N4OS A 0; N4PD A 0; N4PS A 0; N4RD A 0; N4RS A 0;
		N4WD A 0; N4WS A 0; N4YD A 0; N4YS A 0; N5BD A 0; N5BS A 0; N5CD A 0; N5CS A 0; N5GD A 0; N5GS A 0;
		N5OD A 0; N5OS A 0; N5PD A 0; N5PS A 0; N5RD A 0; N5RS A 0; N5WD A 0; N5WS A 0; N5YD A 0; N5YS A 0;
		S1BD A 0; S1BS A 0; S1CD A 0; S1CS A 0; S1GD A 0; S1GS A 0; S1OD A 0; S1OS A 0; S1PD A 0; S1PS A 0;
		S1RD A 0; S1RS A 0; S1WD A 0; S1WS A 0; S1YD A 0; S1YS A 0; S2BD A 0; S2BS A 0; S2CD A 0; S2CS A 0;
		S2GD A 0; S2GS A 0; S2OD A 0; S2OS A 0; S2PD A 0; S2PS A 0; S2RD A 0; S2RS A 0; S2WD A 0; S2WS A 0;
		S2YD A 0; S2YS A 0; S3BD A 0; S3BS A 0; S3CD A 0; S3CS A 0; S3GD A 0; S3GS A 0; S3OD A 0; S3OS A 0;
		S3PD A 0; S3PS A 0; S3RD A 0; S3RS A 0; S3WD A 0; S3WS A 0; S3YD A 0; S3YS A 0; S4BD A 0; S4BS A 0;
		S4CD A 0; S4CS A 0; S4GD A 0; S4GS A 0; S4OD A 0; S4OS A 0; S4PD A 0; S4PS A 0; S4RD A 0; S4RS A 0;
		S4WD A 0; S4WS A 0; S4YD A 0; S4YS A 0; S5BD A 0; S5BS A 0; S5CD A 0; S5CS A 0; S5GD A 0; S5GS A 0;
		S5OD A 0; S5OS A 0; S5PD A 0; S5PS A 0; S5RD A 0; S5RS A 0; S5WD A 0; S5WS A 0; S5YD A 0; S5YS A 0;
		UBC1 A 0; UBC2 A 0; UBC3 A 0; UBC4 A 0; UBDT A 0; UBFH A 0; UBH1 A 0; UBH2 A 0; UBH3 A 0; UBH4 A 0;
		UBPK A 0; UBQL A 0; UBRM A 0; UBSP A 0; UBST A 0; UCDT A 0; UCST A 0; UGDT A 0; UGST A 0; UODT A 0;
		UOST A 0; UPDT A 0; UPST A 0; URDT A 0; URST A 0; UWDT A 0; UWST A 0; UYDT A 0; UYST A 0;
		// THE TWIRL'S OLD SPRITE NAMES, NAMES ONLY (the twirl is gone, 2026-11-18: no art, no MODELDEF, never shown).
		// A save stores sprites by number, and dropping these 40 would renumber every sprite registered after
		// them, in this mod and in every mod loaded after it -- so they stay, to keep old saves drawing right.
		V1BX A 0;
		V1CX A 0; V1GX A 0; V1OX A 0; V1PX A 0; V1RX A 0; V1WX A 0; V1YX A 0; V2BX A 0; V2CX A 0; V2GX A 0;
		V2OX A 0; V2PX A 0; V2RX A 0; V2WX A 0; V2YX A 0; V3BX A 0; V3CX A 0; V3GX A 0; V3OX A 0; V3PX A 0;
		V3RX A 0; V3WX A 0; V3YX A 0; V4BX A 0; V4CX A 0; V4GX A 0; V4OX A 0; V4PX A 0; V4RX A 0; V4WX A 0;
		V4YX A 0; V5BX A 0; V5CX A 0; V5GX A 0; V5OX A 0; V5PX A 0; V5RX A 0; V5WX A 0; V5YX A 0;
		Stop;
	}
}

class UBQS_Saber : UBQS_SaberBase {}
class UBQS_SaberOff : UBQS_SaberBase
{
	Default
	{
		+WEAPON.OFFHANDWEAPON
		Weapon.SelectionOrder 2101;
	}
}

// ---- THE SABER ITSELF, IN THE WORLD -------------------------------------------------------------------------
// THE OWNER, 10-01: "the blade detaches from the hilt when i swing". It had to. The hilt was a psprite, and
// RenderHUDModel re-poses a psprite model from the LIVE controller every frame, per eye, at zero latency
// (models.cpp:226 -> VRMode::GetWeaponTransform -> hw_openxrdevice.cpp:431-459). The beam was UBQS_BeamGlow, a
// world actor moved once per 35 Hz tic and interpolated between. Two layers drawn at two different moments
// cannot agree, and no overlap slider was ever going to make them. So the hilt is a world actor too, placed in
// the SAME tic from the SAME predicted pose as its beam (UBQS_SaberBase.PoseTick). One rigid saber: they
// cannot disagree any more.
//
// WHY THIS IS A SECOND ACTOR AND NOT ONE ACTOR WITH THE BEAM. RenderStyle is per ACTOR and it picks the whole
// draw pass: a translucent or additive model goes to GLDL_TRANSLUCENT, drawn later with depth writes OFF and
// depth-sorted; an opaque one goes to GLDL_MODELS (hw_drawlistadd.cpp:141-152). An opaque hilt and an additive
// beam physically cannot be the same actor. They are instead placed from ONE set of expressions in ONE tic,
// which is what "they cannot disagree" actually requires.
//
// THE TRANSFORM, solved against BOTH matrix chains rather than copied from the HUD block -- copying cannot
// work, because the HUD path adds a 0.01 pre-scale, a translate(0, 5, 30), vr_3dweaponOffset*, a
// rotate(90, Y) and vr_weaponScale, none of which exist in RenderModel, and it pitches about X and rolls
// about Z where the world path pitches about Z and rolls about X:
//     angle = HA()  == (off ? OffhandAngle : AttackAngle) + 90      -- the SAME formula for both hands
//     pitch = HP()  == -(off ? OffhandPitch : AttackPitch)          -- the SAME for both hands
//     roll  = HR()  == +(off ? OffhandRoll  : AttackRoll)           -- the SAME, and NOT negated
//     MODELDEF: UseActorPitch + UseActorRoll + CorrectPixelStretch, no Offset at all, and
//               Scale 1 1 1 on the hand the engine does NOT reflect / Scale 1 -1 1 on the hand it does
//     Scale    = UBQS_Data.WorldScale(sizeIdx)
//     position = the predicted hand + UBQS_Data.WorldNudge(...)
// Built as 4x4 matrices from the engine's own source and compared pose by pose, the two chains agree to
// 1e-15 -- in the rotation AND in the origin, on both hands, at every angle, with vr_3dweaponOffset set and
// with the saber part-raised. This is not a fitted guess.
//
// A FREE WIN THAT FALLS OUT OF THE MOVE: the psprite hilt was OCCLUDING its own glow. HUD models write depth
// into a hacked range of [0, 0.3] (hw_models.cpp:91-97, "hack the depth range to prevent view model from
// poking into walls"), nearer than the entire world, and the additive glow is drawn later in the translucent
// pass with the depth TEST still on -- so the halo was depth-rejected everywhere the hilt's silhouette covered
// it. Both are ordinary world geometry now, depth-sorted against each other properly.
// DO NOT read that as "the dim band at the emitter is fixed". It is not: the beam's base is still pushed
// ubqs_glow_overlap_core / _halo units BELOW the emitter mouth, i.e. INSIDE a hilt of 0.62 radius, and an
// opaque hilt writing depth first can hide MORE of that fade-in tail than the flat near-range hack did, not
// less. Look at the joint standing dead still before deciding, and sweep the two overlap sliders there.
//
// WHAT THE MOVE COSTS, so nobody is surprised in the headset.
//  * THE HILT IS NO LONGER LIVE. The psprite was re-posed every frame; this is a pose sampled between one and
//    two tics ago (P_Ticker snapshots Prev/PrevAngles for EVERY actor before any thinker runs,
//    p_tick.cpp:151-163), which GlowPredict then leads forward. The saber stops detaching from itself and
//    starts swimming as a whole. An opaque hilt also has no ubqs_glow_motionfade to hide the residual the way
//    the beam's translucent core does. ubqs_diag 2 now prints that residual as "hilt vs real hand", in map
//    units, measured at the hand -- read THAT line, not the beam's "base" figure, which is offset by
//    ubqs_glow_overlap_halo and measured a lever-arm up the blade.
//  * IT CAN BE CUT BY WALLS. BeginDrawHUDModel sets SetDepthClamp(true) and compresses the psprite's depth
//    into the near 30% precisely so the view model cannot poke into walls (hw_models.cpp:88-97);
//    BeginDrawModel does neither. Push your hand through a wall or a door frame in a corridor and the hilt
//    will be sliced at the surface. There is no mod-side answer to this; it is the trade, and
//    ubqs_world_saber 0 is the way out.
//  * IT IS LIT BY THE WORLD, deliberately (no +BRIGHT). It will sit inside the blade's own UBQS_Light and be
//    washed in blade colour, and it takes the sector's light level instead of the psprite lighting path -- so
//    in a dark map it may read darker than he is used to. If it reads flat, fake or wrongly tinted, +BRIGHT on
//    this actor is the one-word answer and ubqs_lights 0 isolates whether the blade light is the cause.
class UBQS_WorldSaber : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
		+DONTSPLASH
		+NOTELEPORT
		// WITHOUT THIS THE HILT'S ORIENTATION STEPS AT 35 Hz WHILE ITS POSITION GLIDES: a world model's
		// position is interpolated by default, but its ANGLES only with this flag, and the same interpolated
		// DRotator then feeds the yaw, the UseActorPitch pitch and the UseActorRoll roll (models.cpp:92-95,
		// actor.h:1502-1513). This is the single most important flag on the actor.
		+INTERPOLATEANGLES
	}
	// DELIBERATELY NOT SET:
	//   +NOSECTOR -- an actor is only drawn if the BSP walk reaches a sector it touches
	//     (hw_bsp.cpp:602-626, sec->touching_renderthings); NOSECTOR makes it permanently invisible.
	//   +BRIGHT -- the hilt is metal, and being lit by the world is half the gain of being in the world. See
	//     the note above; UBQS_BeamGlow sets +BRIGHT because it IS the light, and this is not.
	//   +FLOATBOB, SpriteRotation, WorldOffset -- SpriteRotation (models.cpp:150) and WorldOffset
	//     (hw_sprites.cpp:936-938) are read RAW with no interpolation, so either would put the 35 Hz staircase
	//     straight back into a saber we went to this trouble to smooth; FLOATBOB *is* interpolated
	//     (AActor::GetBobOffset takes ticfrac, actorinlines.h) but a hilt in your hand must not bob at all.
	// NOT +NOBLOCKMAP's job but worth saying: every actor search in this mod is a BlockThingsIterator or a
	// ThinkerIterator on a named class, so +NOBLOCKMAP keeps this out of all of them -- the hilt can never be
	// cut, clashed with or deflected off.

	// (telemetry parity with UBQS_BeamGlow, ubqs_diag 2) the angles the engine lerps FROM this tic.
	// PrevAngles is not exposed to ZScript at all, so this shadow copy is the only way to know what the
	// renderer is actually drawing at a given TicFrac.
	double pYaw, pPitch, pRoll;

	// PLACED BY THE SABER, from its DoEffect -- exactly as UBQS_BeamGlow.Place is, and for exactly the same
	// reason: P_Ticker has already done ClearInterpolation on EVERY actor for this tic (Prev = Pos,
	// PrevAngles = Angles, p_tick.cpp:151-163) BEFORE the player thinks, so anything written here is
	// interpolated from the end-of-last-tic pose for free, with no bookkeeping. The saber hands us a
	// PREDICTED pose so that slide lands on the LIVE hand instead of a tic behind it.
	// jump:  no usable history to slide from -- clear the interpolation so nothing ghost-sweeps in.
	// snapA / snapL: no slide this tic for the turn / for the position (a stop, a reversal, or coming to rest).
	// THE HILT TAKES snapA EXACTLY AS THE BEAM DOES, on purpose. A one-frame angular snap on an opaque object
	// is more visible than on a symmetrical glow, and letting the hilt keep its angular slide here was
	// considered -- but the whole point of this change is that the hilt and the beam cannot disagree, and the
	// tics snapA fires on are the hardest swings, which is precisely where a disagreement would show. If the
	// hilt pops at the end of hard swings, lower the glow's lead (the fixed 1.0 in its prediction, below): that shrinks the lead, and
	// therefore any snap, for the hilt and the beam together.
	void Place(Vector3 from, double ya, double pit, double rol, double sc, int spr, int frm, bool jump, bool snapA = false, bool snapL = false)
	{
		// Prev is where the hilt was drawn at the end of last tic -- the engine set it so this tic; said again
		// here so the slide always starts from the last PLACED pose even if this is called twice before a draw.
		Prev = pos;
		Vector3 oldPos = pos;
		pYaw = angle;
		pPitch = pitch;
		pRoll = roll;
		// moving:true, always. SetOrigin(pos, false) calls ClearInterpolation and snaps Prev to here
		// (p_maputl.cpp:563-571), which would delete the slide this whole design is built on.
		SetOrigin(from, true);
		// the default sprite type (RF_FACESPRITE == 0) subtracts Floorclip from a MODEL's z
		// (hw_sprites.cpp:939) and it is read raw with no interpolation, so it has to stay at zero. SetOrigin
		// runs P_FindFloorCeiling, so this is said after it, not before. (A +NOINTERACTION actor should never
		// be floorclipped in the first place; this is one line of insurance against a liquid floor.)
		Floorclip = 0;
		// (ya + 180, -180 - pit, rol + 180) IS THE SAME POSE -- an exact identity of the renderer's full
		// rotate(-angle, Y) rotate(pitch, Z) rotate(-roll, X) chain (models.cpp:169-171), checked numerically
		// over the whole 3x3, not merely of one axis -- so it transfers to a fully oriented hilt and not just
		// to a symmetrical shell. Take whichever is nearer the last pose and the engine's per-axis angle lerp
		// (deltaangle, wrap-safe) never swings the long way round. This is the guard for the near-vertical
		// guard pose, where yaw and roll are ill-conditioned and one tic would otherwise sweep the entire
		// saber round the player.
		double c0 = abs(DeltaAngle(angle, ya)) + abs(DeltaAngle(pitch, pit)) + abs(DeltaAngle(roll, rol));
		double c1 = abs(DeltaAngle(angle, ya + 180.0)) + abs(DeltaAngle(pitch, -180.0 - pit)) + abs(DeltaAngle(roll, rol + 180.0));
		if (c1 < c0) { ya += 180.0; pit = -180.0 - pit; rol += 180.0; }
		angle = Normalize180(ya);
		pitch = Normalize180(pit);
		roll = Normalize180(rol);
		// ONE uniform number is the whole size: Scale.X drives md3 x AND md3 y while Scale.Y drives md3 z
		// (models.cpp:85-87), and the world MODELDEF blocks are Scale 1 1 1 / 1 -1 1, carrying only the
		// handedness sign. NO level.pixelstretch factor here, unlike UBQS_BeamGlow.Place: the world saber
		// blocks declare CorrectPixelStretch, which puts the 1/pixelstretch squash in WORLD space where the
		// hand matrix put it (hw_openxrdevice.cpp:448). BeamGlow's old `* level.pixelstretch` only ever
		// existed to undo a MODEL-space squash its own blocks could not avoid -- and it is deleted in this
		// same change, for the same reason.
		scale = (sc, sc);
		// MODELDEF is keyed on (class, sprite, frame) -- models.cpp:1313 -- and the world draw reads
		// actor->sprite / actor->frame directly (hw_sprites.cpp:885), so this is how the size, the colour, one
		// blade or two and the animation frame are all chosen every tic.
		sprite = spr;
		frame = frm;
		if (jump || snapA)
		{
			// the angles can only be cleared together with the position -- ClearInterpolation is the ONLY
			// handle on PrevAngles, which ZScript cannot see (actorinlines.h:29-35) -- so clear both, then
			// hand the position its slide back unless it is stopping too.
			ClearInterpolation();
			if (!jump && !snapL) Prev = oldPos;
			pYaw = angle;
			pPitch = pitch;
			pRoll = roll;
		}
		else if (snapL) Prev = pos;
		if (jump) { pYaw = angle; pPitch = pitch; pRoll = roll; }
	}
	States
	{
	// A REAL FOUR-CHARACTER SPRITE, NEVER TNT1. Sprite index 0 is rejected at hw_sprites.cpp:793, BEFORE the
	// model lookup is ever reached, so a `TNT1 A -1` parking state draws nothing however correct the MODELDEF
	// is -- it is the one silent way to kill a world model. -1 duration so SetState never runs again and never
	// overwrites the sprite Place() assigns each tic (p_mobj.cpp:575-584). The actor is placed in the same tic
	// it spawns, so it is never actually drawn as UBWS; the name only has to EXIST, because MODELDEF aborts
	// the load on a sprite name no state uses (models.cpp:1199) -- and this state is what registers the one
	// name the world blocks do not share with the psprite saber. It needs no lump of its own: the "sprite has
	// no frames" error at models.cpp:1189-1192 is commented out, and the world draw never reaches the texture
	// path when a model was found (hw_sprites.cpp:958).
	Spawn:
		UBWS A -1;
		Stop;
	}
}
// THE OFF HAND IS USUALLY THE MIRRORED ONE -- but which hand the engine reflects depends on
// vr_control_scheme, so the choice is made per spawn by UBQS_Data.WorldMirror and not by bOffhandWeapon.
// COUNTING THE REFLECTIONS IN THE HUD CHAIN: hw_openxrdevice.cpp:442's scale(vu, vu, -vu) is one; the saber
// block's negative xscale is one; and hw_vrmodes.cpp:468's scale(-1, 1, 1) is a third that fires only for the
// hand whose PHYSICAL index is 0 -- the OFF hand under the default right-handed vr_control_scheme (< 10) and
// the MAIN hand under a left-handed one (hw_vrmodes.cpp:464-465, and the header comment at
// hw_openxrdevice.cpp:425-429 confirms index 0 = left = offhand). So the drawn saber has EVEN parity on the
// hand the engine leaves alone and ODD parity on the hand it reflects. Determinant sign is a rotation
// invariant, so the world copy must match: Scale 1 1 1 on the first, Scale 1 -1 1 on the second.
// THE NEGATIVE IS ON YSCALE, WHICH IS md3 FILE Y, THE HILT'S LATERAL AXIS, and not on xscale: solving the two
// chains against each other, the handedness difference falls on matrix slot 3, which models.cpp:188 feeds
// from scaleFactorY = Scale.X * yscale = md3 file Y. Negating file X instead also verifies, but only with
// angle = HA()+180, pitch = -HP(), roll = -HR(), which splits the angle formulas between the hands for
// nothing. Swapping the two classes puts the hilt's lateral axis 180 degrees out on BOTH hands.
// NEGATIVE ACTOR Scale.X IS NOT AN ESCAPE HATCH: Scale.X feeds BOTH lateral axes (models.cpp:85-86), so it
// gives a 180-degree rotation, not a reflection -- which is why this has to be a second class with its own
// blocks at all.
// KEEPING THE PARITY IS ALSO WHAT KEEPS UBQS_Data.BladeDirOf CORRECT -- its `m` (then `off ? 1.0 : -1.0`,
// now WorldMirror(off) ? 1.0 : -1.0, the same thing right-handed) was validated in the headset on 10-01 against
// the drawn object's net handedness, and this recipe preserves that net handedness.
// MODELDEF DOES NOT INHERIT -- the lookup is exact PClass pointer identity (models.cpp:1313) and a subclass's
// `hasmodel` is memcpy'd from the parent (info.cpp:486) before MODELDEF is parsed (d_main.cpp:3460 before
// :3486) -- so this empty subclass needs its OWN full set of blocks, exactly as UBQS_Saber and UBQS_SaberOff
// already do. See modeldefRule.
class UBQS_WorldSaberOff : UBQS_WorldSaber {}
