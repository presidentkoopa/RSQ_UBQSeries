// RS_ShieldSawQ -- the three states, the loadout swap, and the input.
//
// 2026-11-27 (owner: "the saw is a weapon we start with available in the wheel. it lives in the offhand. it gets there
// with a button press. we can optionally mount it on the offhand shoulder ... it does not live anywhere by default"):
//   STOWED   away: not in a hand and not on the body. (2026-12-14, owner: the ShieldSaw takes no Tactical Rig holster;
//            the key is enough. The off shoulder mount is gone: MountTick.)
//   DRAWN    in your off hand: SSQ_ShieldSaw is the off-hand weapon
//   FLYING   thrown. Your previous off-hand weapon is already back, so you are never
//            empty-handed. The disc comes home along the way it went; a hand near it on the
//            way back catches it (DRAWN), otherwise it goes to the shoulder (mounted) or away (STOWED).
//
// THE INPUT (owner 2026-11-27: "ONE BUTTON TO PUT SAW IN OFFHAND OR SWAP FOR PREVIOUS WEAPON. MAINHAND FIRE TO PAINT
// TARGET, HARDER THROW TO THROW HARDER AND MORE DAMAGE. OFFHAND FIRE REV / UNLOCK TARGET."; 2026-12-14, over his 11-27
// "no throw button": HOLD, LET GO MID-SWING TO THROW, as Half-Life: Alyx / Boneworks / Blade & Sorcery; later on 2026-12-14,
// off the grip and onto the OFF TRIGGER: "what happens when we offhand grip anywhere near the mainhand gun?" -- the off
// grip near the main gun is the engine's two-hand brace, so the grip does nothing special with the saw out):
//   the key (ssq_draw, netevent ssq-draw)             -> away: into the off hand. In the off hand: away, and the off
//                                                        hand gets the weapon it held before. In flight: it comes home
//   MAIN hand primary fire held, saw in the off hand  -> rings over what the MAIN hand aims at (LocksTick; the gun fires too)
//   OFF hand primary fire held                        -> the saw revs (shield.zs) and is held ready
//   OFF TRIGGER let go with the arm swinging (1.5 m/s) -> throw, at the ringed targets in order, else along the swing
//                                                        (ReleaseTick). Moving with the trigger held never throws; a
//                                                        slow let-go only stops the rev, the saw stays in the hand
//   OFF grip                                          -> nothing of the saw's (the engine's two-hand brace)
//   hand near the returning disc (Catch on Return)    -> caught
// The decision runs here, in WorldTick, from the SYNCED pose (pose.zs).

class SSQ_Handler : EventHandler
{
	enum EState { SS_STOWED = 0, SS_DRAWN, SS_FLYING }

	int   mState[MAXPLAYERS];
	SSQ_Pose mPose[MAXPLAYERS];
	Actor mProp[MAXPLAYERS];		// the shield as a world actor: on the shoulder (mounted), or in the hand for others
	Actor mDisc[MAXPLAYERS];
	class<Weapon> mPrevOff[MAXPLAYERS];	// what the draw displaced (null: nothing)
	class<Weapon> mPrevMain[MAXPLAYERS];	// the main-hand weapon a two-handed conflict lowered
	bool  mTrigWas[MAXPLAYERS];		// the off trigger (BT_OFFHANDATTACK) last tic: its let-go is the throw (2026-12-14)
	// no throw for the first tics after the saw comes into the hand (Draw)
	int   mThrowHold[MAXPLAYERS];
	// the first tic whose pose samples the shove may be read from (ShoveAtBody): the draw's motion is not a shove
	int   mSwingFrom[MAXPLAYERS];
	// HOLD AND RELEASE (2026-12-14): a menu open on the player's own machine (netevent ssq-menu, UiTick: a let-go then
	// never throws), and a let-go waiting for its pose (ReleaseTick)
	bool  mMenu[MAXPLAYERS];
	SSQ_ThrowRelease mRelease[MAXPLAYERS];
	// 2026-11-27 (owner: "MAINHAND FIRE TO PAINT TARGET"): where the MAIN hand is and points, as the player's own machine
	// last said (netevent ssq-aim, SendAim), and when (maptime + 1; 0 never)
	Vector3 mMainFrom[MAXPLAYERS], mMainAim[MAXPLAYERS];
	int   mMainTic[MAXPLAYERS];
	// 2026-11-27 (owner: "we can optionally mount it on the offhand shoulder"): mounted on RSQ Tactical Rig's off shoulder
	// holster, and where that is (MountTick, asked by name every tic)
	bool  mMounted[MAXPLAYERS];
	Vector3 mMountAt[MAXPLAYERS];
	int   mDrawGrace[MAXPLAYERS];	// tics after a draw before an empty off hand counts as eviction
	int   mCycleTic[MAXPLAYERS];	// the last Next / Prev Offhand Weapon press (ssq_offhand_cycle), gametic + 1; 0 none
	int   mCycleAway[MAXPLAYERS];	// a cycle put the shield away with nothing else to raise: until this gametic the engine's
									// own switch for the same press (back to the shield, its only off-hand weapon) is cancelled
	int   mStartDrawn[MAXPLAYERS];	// countdown to the draw at spawn (ssq_start_drawn)
	// THE LOCK-ON YOU SEE. While the shield is held, a cone from where the off hand points picks
	// the targets every tic; a ring hangs over each, biggest over the first the disc will visit.
	// Let go and this list is what flies, in this order.
	Array<Actor> mLocks[MAXPLAYERS];
	Array<Actor> mLockMarks[MAXPLAYERS];
	Array<int>   mLockMiss[MAXPLAYERS];	// tics each lock has been out of the keep cone or out of sight
	int   mLastPaint[MAXPLAYERS];	// the tic the last target was painted: they go on one at a time
	int   mKeepMarks[MAXPLAYERS];	// let go for less than this long and your marks are still there
	bool  mLockWas[MAXPLAYERS];	// the lock input last tic
	SSQ_ScoreMemory score;		// what a scorer may ask about blocks and turned shots (score.zs)
	// SABER OVER SHIELD (pick 15): the stance, as the player's own machine last said (netevent ssq-brace)
	bool  mBraced[MAXPLAYERS];
	int   mSpartan[MAXPLAYERS];	// SPARTAN (Gun Bonsai VR patch): each player's level, kept for SSQ_Guard.Spartan (clearscope)
	transient int mBraceSent;	// this machine's last sent value + 1 (0 = nothing sent yet)
	// THE BODY THE MOUNTED SAW FACES WITH (owner's headset, 11-02: "attached to helmet and not body"): the body's yaw,
	// synced from each player's own machine (netevent ssq-body, BodyKeep). Until one arrives (or off VR): the
	// pawn's angle, as before. (2026-11-27: its height, the standing eyes, went with the spots on the body.)
	double mBodyYaw[MAXPLAYERS];
	bool   mBodyHave[MAXPLAYERS];
	// ...and the keeper on this machine, for its own console player only (re-primed from mBodyYaw on load)
	transient double kYaw, kLastA, kLastH0, kLastH1, kSentYaw;
	transient SSQ_TurnKeeper kTurns;	// the body's turns with the tracking space (turnkeep.zs)
	transient bool kPrimed, kSent;
	// (2026-11-27: the chest gesture and the recenter command are gone with the spot on the body; these two stay declared
	// for TacticalRig/tools/rigtest/turnprobe, which reads them: kRecentered counts the keeper's own starts, kRecGap is 0)
	transient int kRecentered;
	transient double kRecGap[2];
	transient Actor kMo;
	// WALL SLAM (pick 12): bodies a bash threw, watched for the wall that stops them
	Array<Actor>  mSlamWho;
	Array<int>    mSlamBy, mSlamUntil;
	Array<double> mSlamVX, mSlamVY;


	// ---- lookups -------------------------------------------------------------------
	static clearscope SSQ_Handler Get() { return SSQ_Handler(SSQ_CvKeep.Handler('SSQ_Handler')); }

	static clearscope double SV(Name n, double def)
	{
		let cv = SSQ_CvKeep.Find(n);
		return cv ? cv.GetFloat() : def;
	}
	static clearscope int SVI(Name n, int def)
	{
		let cv = SSQ_CvKeep.Find(n);
		return cv ? cv.GetInt() : def;
	}
	static clearscope double UV(PlayerInfo p, Name n, double def)
	{
		let cv = SSQ_CvKeep.Get(n, p);
		return cv ? cv.GetFloat() : def;
	}
	static clearscope int UVI(PlayerInfo p, Name n, int def)
	{
		let cv = SSQ_CvKeep.Get(n, p);
		return cv ? cv.GetInt() : def;
	}
	// cm -> map units
	static clearscope double CM(double cm) { return cm * SSQ_Hand.VU() / 100.0; }

	clearscope int StateOf(int pnum) { return mState[pnum]; }
	double mSizeK[MAXPLAYERS];	// SHIELD SIZE: each player's scale from the patch (1 without it)
	clearscope SSQ_Pose PoseOf(int pnum) { return mPose[pnum]; }

	// LEFT-HANDED IS THE ENGINE'S SETTING, not ours: vr_control_scheme >= 10 (gl_openxrdevice.cpp:639).
	// It is a local cvar, so it travels in the pose event (arg3 bit 0) and every machine reads it
	// from the sender's pose; before any pose has arrived the local cvar stands in.
	static clearscope bool LocalLeftHanded()
	{
		return vr_control_scheme >= 10;
	}
	static clearscope bool LeftHanded(PlayerInfo p)
	{
		let h = Get();
		if (h && p && p.mo)
		{
			int n = p.mo.PlayerNumber();
			if (n >= 0 && n < MAXPLAYERS && h.mPose[n].count > 0) return h.mPose[n].left;
		}
		return LocalLeftHanded();
	}

	// ---- the body the mounted saw faces with ------------------------------------------------
	// 2026-11-27 (owner: "it does not live anywhere by default"; "we can optionally mount it on the offhand shoulder. when
	// doing so, it takes the left shoulder slot"): ShieldSaw has no spot of its own on the body any more (the lower back,
	// the neck, the shoulder, their grab with Use, their marker, the chest gesture and the recenter command are gone).
	// MOUNTED, the saw away hangs at RSQ Tactical Rig's off shoulder holster (MountTick asks the Rig by name), and faces
	// with the body:
	//   YAW   the body's (BodyKeep below): the Rig's own body when it answers and Turn With the Rig is on (ssq_rig_body),
	//         else the keeper copied from the Rig (turnkeep.zs: snap and smooth turns turn it, a head turn does not).
	// Off VR the body is the pawn.
	static clearscope double BodyYaw(PlayerPawn mo)
	{
		let h = Get();
		int n = mo.PlayerNumber();
		if (h && n >= 0 && n < MAXPLAYERS && h.mBodyHave[n]) return h.mBodyYaw[n];
		return mo.angle;
	}

	// THE BODY KEEPER: this machine's console player only (the controller yaws are written for the camera player
	// alone), sent to every machine as netevent ssq-body so every sim turns the mounted saw the same way.
	void BodyKeep()
	{
		if (consoleplayer < 0 || !playeringame[consoleplayer]) return;
		let p = players[consoleplayer];
		let mo = p.mo;
		if (!mo || !SSQ_Hand.InVR(mo)) return;
		double a = mo.angle, h0 = mo.AttackAngle, h1 = mo.OffhandAngle;
		// ON THE RIG'S BODY (ssq_rig_body, on; 11-03): with RSQ TacticalRig loaded the shield hangs on the rig's own body
		// (asked by name, RSQTR_BodyService "body.yaw"), so the shield and the holsters turn together, every snap and
		// every smooth turn, and never apart. Without the rig (or the row off) the keeper below, the rig's rule copied.
		double rigYaw = 999;
		if (UVI(p, 'ssq_rig_body', 1) != 0)
		{
			let it = SSQ_Lookup.Find('RSQTR_BodyService');
			Service sv;
			while (sv = it.Next()) { rigYaw = sv.GetDouble('body.yaw', '', 0, 0, mo); if (rigYaw != 999) break; }
		}
		if (rigYaw != 999)
		{
			kYaw = Actor.Normalize180(rigYaw);
			kPrimed = false;	// the keeper starts again from here if the rig's body stops answering
			kMo = mo;	// (and then faces the head, as after a recenter)
		}
		else if (!kPrimed || kMo != mo)
		{
			// map start, a level change, a loaded save (the keeper is transient) and a new pawn (respawn) start the body
			// facing where the head faces
			kYaw = a;
			kRecentered++;
			kLastA = a; kLastH0 = h0; kLastH1 = h1;
			if (!kTurns) kTurns = new('SSQ_TurnKeeper');
			kTurns.Prime(a, h0, h1);
			kPrimed = true; kMo = mo;
			kSent = false;
		}
		else
		{
			// THE TRACKING SPACE TURNED (snap, smooth, a teleport's facing): SSQ_TurnKeeper, the rig's rule (11-03). The
			// controller yaws reach the script 0, 1 or 2 tics after the pawn's angle (measured on the rig).
			if (!kTurns) { kTurns = new('SSQ_TurnKeeper'); kTurns.Prime(kLastA, kLastH0, kLastH1); }
			kYaw += kTurns.Step(a, h0, h1, mo.AttackPitch, mo.OffhandPitch, Level.maptime, vr_snapTurn);
			kLastA = a; kLastH0 = h0; kLastH1 = h1;
			// 2026-11-27 (owner: "it does not live anywhere by default"): Body Turns With Hands and Body Catches Up are gone
			// (they only moved the spot on the body); the keeper's own bookkeeping for them is kept in step, never allowed
			kYaw += kTurns.With(kYaw, a, h0, h1, mo.AttackPitch, mo.OffhandPitch, false);
			kYaw = Actor.Normalize180(kYaw);
		}
		if (kSent && abs(Actor.DeltaAngle(kSentYaw, kYaw)) < 0.25) return;
		kSent = true;
		kSentYaw = kYaw;
		// args: the body's yaw in hundredths of a degree
		EventHandler.SendNetworkEvent("ssq-body", int(round((kYaw % 360.0 + 360.0) % 360.0 * 100.0)));
	}

	// THE SHIELD ON THE BODY IS GONE (2026-12-22, the owner's call 1 of the code read: "Yes, take it out"; he had ended it on
	// 11-27: "it does not live anywhere by default"). MountTick, MountPos, the mounted plate and the mounted prop's pose went
	// with their settings (ssq_show, ssq_back_yaw / _pitch / _roll, ssq_mount_scale, ssq_back_* and ssq_neck_* spots,
	// ssq_body_hands). A shield that is away is nowhere, is not drawn and blocks nothing. mMounted and mMountAt stay declared
	// (a save holds them) and are never set.

	// ---- LIVING WITH OTHER OFF-HAND MODS ------------------------------------------------
	//
	// Two mods we load beside are built to never leave the off hand empty: the weapon pack's
	// RSQ_Hands re-gives itself whenever the slot is null, and RSQ_Saber's bridge
	// gives UBQS_SaberOff to an empty off hand every tic when dual is on. Both are right to
	// do it and neither knows about us. The consequence is that an off-hand slot we leave
	// null for even one tic gets filled by somebody, and whatever we do next fights them.
	//
	// So: a weapon that appears in the off hand BY ITSELF is not the player taking the hand
	// away from us. This names those -- by class name, at run time, so neither mod has to be
	// present and nothing links against them.
	static clearscope bool IsFiller(Weapon w)
	{
		if (!w) return false;
		String n = w.GetClassName();
		return n.IndexOf('Hands') >= 0 || n.IndexOf('UBQS_') == 0 || IsSetHand(n);
	}
	// the empty hand, or the other fist, of a set RS Forge made (Vanilla Doom VR's VDVR_FreeHand, VDVR_FistTwin): the set puts them there by itself (2026-12-24)
	static clearscope bool IsSetHand(String n)
	{
		int l = n.Length();
		return l > 9 && (n.Mid(l - 9) == "_FreeHand" || n.Mid(l - 9) == "_FistTwin");
	}

	// the off-hand weapon another mod would hand back when we let go, if there is one: the pack's empty hands
	// (Brutal Doom Quest's RSQ_Hands), else RSQ Saber's off blade, found by name
	static clearscope Weapon HandBack(PlayerPawn mo)
	{
		// the empty hand first (2026-11-28): with nothing remembered, a fist, never a saber the player did not pick
		static const Name fillers[] = { 'RSQ_Hands', 'UBQS_SaberOff' };
		for (int k = 0; k < 2; k++)
		{
			let w = Weapon(mo.FindInventory(fillers[k]));
			if (w) return w;
			// (a set's own free hand, before a saber nobody picked)
			for (let i = mo.Inv; i && k == 0; i = i.Inv)
			{
				let f = Weapon(i);
				if (!f) continue;
				String n = f.GetClassName();
				if (n.Length() > 9 && n.Mid(n.Length() - 9) == "_FreeHand") return f;
			}
		}
		return null;
	}

	// 2026-11-27 (owner: "there should not be a throw button (maybe for rsq access)"; "OFFHAND REVS AND UNLOCKS"): the
	// Throw Button and Lock On With choices (SecHeld, LockHeld) and MigrateLocks are gone. The rings go on with the MAIN
	// hand's primary fire (LocksTick), the throw is the off trigger let go mid-swing (ReleaseTick), and off primary fire revs
	// (shield.zs) and, on its press, clears the rings (WorldTick).

	// ---- lifecycle ----------------------------------------------------------------
	override void OnRegister()
	{
		for (int i = 0; i < MAXPLAYERS; i++) { mPose[i] = new('SSQ_Pose'); mRelease[i] = new('SSQ_ThrowRelease'); }
		Migrate();
	}

	// SETTINGS GENERATIONS, each once (ssq_cfgver; FindCVar, the values the config saves).
	// 1 (2026-10-31, owner: "tighten up the block to plate size"): the guard margin, the slab's depth and the early
	// turn come down to the plate itself, from whatever an older config saved.
	static void Migrate()
	{
		let ver = SSQ_CvKeep.Find('ssq_cfgver');
		if (!ver || ver.GetInt() >= 7) return;
		if (ver.GetInt() < 5)
		{
			MigrateTo4(ver);
			// 5 (2026-11-10, owner, design/KEYBINDS_PLAN.md): the Lock key is gone; locking is "hold the trigger", like the whip
			// and the saber: Lock On With moves to Hold the Trigger (2) whatever was saved (Use stays a choice on the menu)
			let li = SSQ_CvKeep.Find('ssq_lock_input'); if (li) li.SetInt(2);
			ver.SetInt(5);
		}
		// 6 (2026-11-22, owner: "all the throwing isn't smooth ... it takes too much effort"): the series' one throw feel
		// (pose.zs SSQ_Fling, gone: ONE STANDARD THROW): Throw Hand Speed 2.5 -> 1.5 m/s, only off the old default (a value chosen is kept)
		// (its row went with ONE STANDARD THROW, 2026-12-07: the line is SSQ_Throw.MIN_MPS)
		// 7 [RS_ENGINE] (2026-12-28, owner: "it could be fly a little faster"): Disc Top Speed 34 -> 44 and Return Speed
		// 22 -> 29, only off the old defaults (a value chosen is kept)
		let tp = SSQ_CvKeep.Find('ssq_cruise_max'); if (tp && tp.GetFloat() == 34.0) tp.SetFloat(44.0);
		let rt = SSQ_CvKeep.Find('ssq_return_speed'); if (rt && rt.GetFloat() == 22.0) rt.SetFloat(29.0);
		ver.SetInt(7);
	}
	static void MigrateTo4(CVar ver)
	{
		if (ver.GetInt() >= 4) return;
		int from = ver.GetInt();
		// 4 (2026-11-03 18:56, "Stick turns + recenter"): the body never guesses a turn from the head or hands, so
		// "Body Turns With Head and Hands" goes off (it was on from 11-03 13:00) whatever was saved
		if (from >= 3) { ver.SetInt(4); return; }
		if (from < 2)
		{
			// 2 (2026-10-31, owner: "it sends the projectile directly back to the attacker"): turned shots glance off the
			// plate and follow your swing, unless an older config chose something other than the old default
			let am = SSQ_CvKeep.Find('ssq_deflect_aim'); if (am && am.GetInt() == 1) am.SetInt(3);
			if (from < 1)
			{
				let pad = SSQ_CvKeep.Find('ssq_sweep_pad'); if (pad) pad.SetFloat(0.0);
				let th = SSQ_CvKeep.Find('ssq_plate_thick'); if (th) th.SetFloat(4.0);
				let ld = SSQ_CvKeep.Find('ssq_sweep_lead'); if (ld) ld.SetFloat(1.0);
			}
		}
		// 3 (2026-11-02, owner: "cannot reach small of back or neck"): the back spots are room centimetres on the body
		// now, with far larger grabs; whatever an older config saved under the old meaning goes back to the new defaults
		ver.SetInt(4);
	}

	override void PlayerEntered(PlayerEvent e) { Give(e.PlayerNumber); }
	override void PlayerRespawned(PlayerEvent e) { Give(e.PlayerNumber); }

	void Give(int pnum)
	{
		if (pnum < 0 || pnum >= MAXPLAYERS || !playeringame[pnum]) return;
		let p = players[pnum];
		let mo = p.mo;
		if (!mo) return;
		mState[pnum] = SS_STOWED;
		mPrevOff[pnum] = null; mPrevMain[pnum] = null;
		if (!mo.FindInventory('SSQ_Guard')) mo.GiveInventory('SSQ_Guard', 1);
		if ((ssq_start ? 1 : 0) == 0) return;
		if (!mo.FindInventory('SSQ_ShieldSaw'))
		{
			mo.GiveInventory('SSQ_ShieldSaw', 1);
			// the give sets PendingWeapon unless the weapon carries NO_AUTO_SWITCH; make sure
			let saw = Weapon(mo.FindInventory('SSQ_ShieldSaw'));
			if (saw && p.PendingWeapon == saw) p.PendingWeapon = WP_NOCHANGE;
			WeaponSlots.SetupWeaponSlots(mo);
		}
		mStartDrawn[pnum] = UVI(p, 'ssq_start_drawn', 0) != 0 ? 3 : 0;
	}

	// THE MISSILES IN FLIGHT, for the sweep. A projectile is +NOBLOCKMAP (the PROJECTILE combo), so a
	// BlockThingsIterator never returns one -- measured on QZD 17.3: an imp ball crossing the plate
	// was absent from the iterator around it, and the sweep (SSQ_Guard.DoEffect) had never turned a
	// single shot; only the block on contact ever did. So every missile is noted as it spawns and the
	// sweep walks this list instead (pruned each tic; a few dozen entries in a firefight).
	//
	// ONE EAR FOR THE SERIES (work order item 12, 2026-12-23; codereads/ShieldSaw.md step 2, "one missile list for the
	// series"). This handler heard every spawn in the game only to note the missiles, and so do the Saber and Melee, which
	// hear every spawn for other work too. The noting is now SSQ_MissileEar's (below), a handler of its own that takes
	// itself off the engine's list for the map when the Saber or Melee is loaded and says it tells (their services answer
	// "tells.missile" 1): they then hand this mod each missile as it spawns (SSQ_ScoreService "told.missile"), and only
	// while this mod says it is awake ("ssq.awake", TellAwake). No mod needs another: alone, the ear stays and hears as
	// before. A save from before this holds no ear; with no teller either the list is then gathered from the game's own
	// list every tic the shield is out (mEarLess), until the next map.
	Array<Actor> mMissiles;
	void MissileNoted(Actor a)
	{
		if (mPhase == 2 || !a || !a.bMissile || a is 'SSQ_Disc') return;     // asleep: Wake gathers what is in flight
		int n = mMissiles.Size();
		for (int k = n - 1; k >= 0 && k >= n - 4; k--) if (mMissiles[k] == a) return;   // two tellers, one missile
		mMissiles.Push(a);
	}
	void PruneMissiles()
	{
		for (int k = mMissiles.Size() - 1; k >= 0; k--)
		{
			let a = mMissiles[k];
			if (!a || !a.bMissile) mMissiles.Delete(k);
		}
	}
	// every missile in flight now, from the game's own list (once at each waking; every tic only with no ear at all)
	void MissilesGather()
	{
		mMissiles.Clear();
		let it = ThinkerIterator.Create('Actor');
		Actor a;
		while (a = Actor(it.Next())) if (a.bMissile && !(a is 'SSQ_Disc')) mMissiles.Push(a);
	}
	static bool TellersPromise()
	{
		static const String T[] = { "UBQS_SaberService", "RSQML_Service" };
		for (int i = 0; i < 2; i++)
		{
			Name tn = T[i];
			let it = SSQ_Lookup.Find(tn);
			Service s;
			while (s = it.Next()) if (s.GetClassName() == tn && s.GetInt("tells.missile") == 1) return true;
		}
		return false;
	}
	static void TellAwake(int on)
	{
		static const String T[] = { "UBQS_SaberService", "RSQML_Service" };
		for (int i = 0; i < 2; i++)
		{
			Name tn = T[i];
			let it = SSQ_Lookup.Find(tn);
			Service s;
			while (s = it.Next()) if (s.GetClassName() == tn) s.GetInt("ssq.awake", "", on);
		}
	}

	// ---- ASLEEP WHILE THE SHIELD IS AWAY AND NO DISC FLIES (work order item 12, 2026-12-23; codereads/ShieldSaw.md 8:
	// "all asleep while the shield is away and no disc flies") ----
	// Every tic, shield out or not, this handler looked the saw up in each player's inventory three times, kept the body's
	// direction, cleaned the missile list, asked whether to brace, and walked each player's whole state. A player's shield
	// is AWAY when it is put away, nothing has asked for it (it is not in the off hand, no cycle to it is pending, it is
	// not due to start drawn, no throw is cooling down, no ring stands, no disc of his flies), and that has held for
	// AWAY_SETTLE tics, so the full tic has already hidden his prop, dropped his rings and cancelled a let-go. While every
	// player's is away and no slam is running, the tic is AwayTick alone: the triggers' last state, kept so the first tic
	// awake reads a press or a let-go as it is. The moment any of it changes the whole tic runs again, that same tic.
	// The body's direction is kept only while awake (the report's step 1): on waking it starts from where the head
	// faces, as after a map start (with RSQ Avatar's body answering, it is the rig's and nothing changes).
	const AWAY_SETTLE = 3;
	transient int mAwayTics[MAXPLAYERS];
	transient int mPhase;          // 0 neither yet (a new map, a load), 1 awake, 2 asleep
	transient bool mEarLess;       // no ear and no teller in this map: the list is gathered every tic awake
	bool AllAway()
	{
		bool all = mSlamWho.Size() == 0;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) { mAwayTics[i] = 0; continue; }
			let p = players[i];
			bool away = mState[i] == SS_STOWED && mStartDrawn[i] <= 0 && mThrowHold[i] <= 0 && mLocks[i].Size() == 0
				&& !mDisc[i] && !CycledLately(i) && mCycleAway[i] < gametic
				&& !(p.OffhandWeapon && p.OffhandWeapon is 'SSQ_ShieldSaw');
			if (!away) { mAwayTics[i] = 0; all = false; }
			else if (mAwayTics[i] < AWAY_SETTLE) { mAwayTics[i]++; all = false; }
		}
		return all;
	}
	void AwayTick()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let p = players[i];
			if (p.playerstate != PST_LIVE || p.mo.health <= 0) continue;
			mTrigWas[i] = OffTrigger(p, mTrigWas[i]);
			mLockWas[i] = mTrigWas[i];
		}
	}
	void GoAway()
	{
		mPhase = 2;
		mMissiles.Clear();
		TellAwake(0);
	}
	void Wake()
	{
		mPhase = 1;
		kPrimed = false;       // the body's direction starts again from the head (BodyKeep)
		mEarLess = !SSQ_CvKeep.Handler('SSQ_MissileEar') && !TellersPromise();
		MissilesGather();
		TellAwake(1);
	}

	override void WorldUnloaded(WorldEvent e)
	{
		mMissiles.Clear();
		for (int i = 0; i < MAXPLAYERS; i++) { mProp[i] = null; mDisc[i] = null; }
	}

	// ---- the sim, once a tic, every machine ------------------------------------------
	// THE MENU'S GUN BONSAI VR GATING (SSQ_ScoreService GetIntUI "menu.locked", score.zs): the console player's levels of
	// the upgrades that replace a row (0 BackPlate, 1 ShieldWall, 2 BashHitStop), asked once a second here in play. -1:
	// Gun Bonsai VR not loaded.
	transient int menuLv[3];
	transient int menuTic;
	void MenuRefresh()
	{
		if (menuTic > 0 && level.maptime >= menuTic && level.maptime < menuTic + 35) return;
		menuTic = max(level.maptime, 1);
		let mo = players[consoleplayer].mo;
		bool on = SSQ_Upg.On();
		let saw = mo ? mo.FindInventory('SSQ_ShieldSaw') : null;
		static const String U[] = { "BackPlate", "ShieldWall", "BashHitStop" };
		for (int i = 0; i < 3; i++) menuLv[i] = on ? SSQ_Upg.Lv(saw, U[i]) : -1;
	}

	// the lock-on rings told to the bars every tic they stand, and the hello (score.zs TOLD, NOT ASKED)
	private void TellLocks()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			for (int k = 0; k < mLocks[i].Size(); k++) if (mLocks[i][k]) SSQ_ScoreMemory.TellLock(mLocks[i][k]);
		}
		if (Level.maptime % 35 == 5) { SSQ_ScoreMemory.TellScore("", null); SSQ_ScoreMemory.TellLock(null); }
	}

	override void WorldTick()
	{
		TellLocks();
		MenuRefresh();
		if (!score) score = new('SSQ_ScoreMemory');
		// asleep while the shield is away and no disc flies (AllAway, above)
		if (AllAway()) { if (mPhase != 2) GoAway(); AwayTick(); return; }
		if (mPhase != 1) Wake();
		else if (Level.maptime % 35 == 5) TellAwake(1);     // the hello: the tellers believe "awake" for two of these
		// SHIELD SIZE (Gun Bonsai VR patch): each player's shield scale, kept here for SSQ_Guard.Scale (clearscope)
		for (int sk = 0; sk < MAXPLAYERS; sk++)
		{
			bool here = playeringame[sk] && players[sk].mo;
			mSizeK[sk] = here ? SSQ_Guard.SizeFor(players[sk].mo) : 1.0;
			mSpartan[sk] = here ? SSQ_Upg.Lv(players[sk].mo.FindInventory('SSQ_ShieldSaw'), "Spartan") : 0;
		}
		if (mEarLess) MissilesGather(); else PruneMissiles();
		BodyKeep();
		SendPose();
		SendBrace();
		SlamTick();
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let p = players[i];
			let mo = p.mo;
			if (p.playerstate != PST_LIVE || mo.health <= 0)
			{
				if (mState[i] == SS_DRAWN) Stow(i, false);
				continue;
			}
			let saw = SSQ_ShieldSaw(mo.FindInventory('SSQ_ShieldSaw'));
			if (!saw) { HideProps(i); continue; }
			if (mState[i] != SS_DRAWN) mBraced[i] = false;

			// nothing but Draw() puts the shield in the hand: undo the engine filling an empty
			// off hand with it, or a level change re-raising it
			// ... unless the player cycled to it (Next / Prev Offhand Weapon, ssq_offhand_cycle): then it is drawn
			if (mState[i] == SS_STOWED && p.PendingWeapon == saw && mCycleAway[i] >= gametic) p.PendingWeapon = WP_NOCHANGE;
			if (mState[i] == SS_STOWED && (p.OffhandWeapon == saw || p.PendingWeapon == saw) && CycledLately(i)) { mCycleTic[i] = 0; Draw(i); }
			if (mState[i] != SS_DRAWN && p.OffhandWeapon == saw) Unstow(i);
			// A WHEEL PICK IN THE OFF HAND IS THE PLAYER PUTTING THE SHIELD DOWN (owner 11-13: "when we have the shieldsaw in hand
			// i want to be able to select from the wheel with my offhand and have it equip, the saw is fighting me"): RSQ Wheel
			// put a weapon in the off hand in the last 2 tics (wr_RigService "offhand.pick", by name). The shield goes away
			// (to the shoulder when mounted) and the picked weapon stays, under either Off-Hand Switch setting.
			if (mState[i] == SS_DRAWN && p.OffhandWeapon && p.OffhandWeapon != saw && WheelPickedOff()) YieldToPick(i, saw);
			if (mState[i] == SS_DRAWN) { if (ssq_yield_offhand != 0) HoldOrYield(i, saw); else PinHands(i, saw); }
			if (mState[i] == SS_FLYING && !mDisc[i]) { mState[i] = SS_STOWED; }
			if (mStartDrawn[i] > 0 && mState[i] == SS_STOWED && --mStartDrawn[i] == 0) Draw(i);

			// 2026-11-27 (owner: "OFFHAND FIRE REV / UNLOCK TARGET"; "OFFHAND REVS AND UNLOCKS"): the PRESS of off primary
			// fire clears every ring (holding it revs: shield.zs). It rings nothing, letting it go throws nothing, and in
			// flight it does not recall: only the key does (owner: "if i want to recall shieldsaw, i press the bind").
			// Use is not read at all: no drawing or putting back at a spot on the body ("it does not live anywhere").
			// 2026-11-27 17:00 (owner: the saw is in the OFF hand, so the OFF hand's trigger locks on): the press no longer
			// clears the rings; holding off primary fire revs the saw AND rings targets along the off hand's line (LocksTick).
			// HOLD AND RELEASE (2026-12-14, on the off trigger from 14:2x): the off trigger let go mid-swing throws. Read from
			// the synced usercmd, exactly as the rev reads it (shield.zs A_SSQ_Held), against its own last tic, every tic
			// whatever the state, so no let-go is missed. A press forgets a let-go still waiting for its pose (the series'
			// "squeezed again meanwhile: forgotten"); a let-go is begun only with the saw in the hand and no menu open.
			// the off controller's trigger: QZD sends it as alt fire (ltrigger +altattack, the stock and the owner's bind);
			// BT_OFFHANDATTACK only came with the grip held (owner 15:16: "why am i still needing to use grip to throw")
			bool off = OffTrigger(p, mTrigWas[i]);
			bool offUp = !off && mTrigWas[i];
			mTrigWas[i] = off;
			if (!mRelease[i]) mRelease[i] = new('SSQ_ThrowRelease');
			if (off) mRelease[i].Cancel();
			else if (offUp && mState[i] == SS_DRAWN)
			{
				if (mMenu[i]) { if (UVI(p, 'ssq_debug', 0)) Console.Printf("ssq: p%d off trigger let go with a menu open: no throw (t%d)", i, Level.maptime); }
				else mRelease[i].Begin(mo, 1);
			}
			if (mThrowHold[i] > 0) mThrowHold[i]--;
			ReleaseTick(i);

			if (mState[i] == SS_DRAWN && UVI(p, 'ssq_debug', 0) != 0 && (Level.maptime % 35) == 0)
			{
				let ps = mPose[i];
				Vector3 C = SSQ_Guard.PlateCentre(mo, ps);
				Vector3 n = SSQ_Guard.PlateNormal(mo, ps);
				Console.Printf("ssq: pose F(%.2f %.2f %.2f) L(%.2f %.2f %.2f) U(%.2f %.2f %.2f) hand(%.0f %.0f %.0f) C(%.0f %.0f %.0f) n(%.2f %.2f %.2f) R %.1f fresh %d",
					ps.F.x, ps.F.y, ps.F.z, ps.L.x, ps.L.y, ps.L.z, ps.U.x, ps.U.y, ps.U.z,
					ps.pos[0].x, ps.pos[0].y, ps.pos[0].z, C.x, C.y, C.z, n.x, n.y, n.z, SSQ_Guard.PlateRadius(false, SSQ_Guard.GrowFor(mo), mo.PlayerNumber()), ps.Fresh(Level.maptime));
			}
			LocksTick(i);
			Props(i);
		}
	}

	// [RS_ENGINE] THE OFF HAND'S TRIGGER, AND ONLY ITS. ltrigger is bound to +altattack, and so is the main gun's alt fire: by
	// the button alone the gun's alt fire revved the saw, ringed targets, and threw it when let go in a swing. The engine sends
	// each hand's own trigger in the command (PlayerInfo.GetVRHandInput: the same on every machine), so alt fire counts only
	// while the off hand's trigger is the one that is down. BT_OFFHANDATTACK is the off hand's by name and always counts.
	// No hands at all (a flat screen): the button is all there is. The off hand lost for a moment: as it was (`was`), so
	// losing sight of a controller is never a let-go.
	static bool OffTrigger(PlayerInfo p, bool was)
	{
		int b = p.cmd.buttons;
		if (b & BT_OFFHANDATTACK) return true;
		if (!(b & BT_ALTATTACK)) return false;
		int g, t, main, off, x, y;
		[g, t, main, x, y] = p.GetVRHandInput(0);
		[g, t, off, x, y] = p.GetVRHandInput(1);
		if (off & 1) return (off & 4) != 0;		// 1 tracked, 4 trigger
		return (main & 1) ? was : true;
	}

	bool CycledLately(int i) { return mCycleTic[i] > 0 && gametic - mCycleTic[i] <= 20; }

	// NEXT / PREV OFFHAND WEAPON, as a key (ssq_offhand_cycle): a key whose binding is QuestZDoom's off-hand weapon cycle
	// ("weapnext 1" / "weapprev 1") going down sends one network event (the way RSQ Tactical Rig's cigarette reads the same
	// keys). The key is never eaten: the engine's own switch still runs.
	// (The off grip, read raw here on the morning of 2026-12-14 with its ssq_keys_off cvar and ssq-grip event, went the
	// same day: the throw is the off trigger, read from the synced usercmd in WorldTick.)
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown) return false;
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !playeringame[consoleplayer]) return false;
		if (UVI(players[consoleplayer], 'ssq_offhand_cycle', 0) == 0) return false;
		String b = Bindings.GetBinding(e.KeyScan);
		b = b.MakeLower();
		if (b.IndexOf("weapnext 1") >= 0) EventHandler.SendNetworkEvent("ssq-cycle", 1);
		else if (b.IndexOf("weapprev 1") >= 0) EventHandler.SendNetworkEvent("ssq-cycle", -1);
		return false;
	}
	// A MENU EATS THE LET-GO: an open menu takes the buttons (the engine lets them all go), so a trigger let go while a menu
	// is open is never a throw. Whether a menu is open is known only to ui code (menuactive): this machine tells the sim by
	// a network event when it changes (RSQ Score's wrist does the same), and the opening forgets a let-go still waiting.
	transient ui int menuSent;	// 0 not sent yet, 1 closed, 2 open
	override void UiTick()
	{
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !playeringame[consoleplayer]) return;
		int m = menuactive != Menu.Off ? 2 : 1;
		if (m == menuSent) return;
		menuSent = m;
		EventHandler.SendNetworkEvent("ssq-menu", m == 2 ? 1 : 0);
	}

	// HOLD AND RELEASE (owner 2026-12-14, over his 2026-11-27 "there should not be a throw button": "flies out of my hand at
	// the slightest movement ... I was simply raising my hand and it launched out"). As Half-Life: Alyx, Boneworks and Blade
	// & Sorcery: with the saw in the off hand you hold the OFF TRIGGER (the saw revs, held ready), and letting go of it
	// during a swing throws. (It was the off grip that morning; that afternoon the trigger: "what happens when we offhand grip
	// anywhere near the mainhand gun?" -- that grip is the engine's two-hand brace.)
	//   - a hand moving with the trigger held never throws, however fast (a raise, a block, a bash, a snap turn);
	//   - the trigger never held: the saw stays in the hand and is never thrown;
	//   - a let-go while a menu is open never throws (UiTick, ssq-menu);
	//   - the let-go is read as the series' release velocity (SSQ_Throw.Read, a tic after the let-go: the hand's velocity AT
	//     the release, a let-go a tic or two after the peak still reading the swing, late poses skipped, snap turns and
	//     travel taken out); under RELEASE_MPS (1.5 m/s) the let-go is ignored and the saw stays in the hand. A pose that comes late
	//     waits at most a tic (SSQ_ThrowRelease);
	//   - a let-go in the first THROW_HOLD tics after the saw comes into the hand is ignored;
	//   - A BASH NEVER THROWS: a let-go while a landed bash's cooldown runs (bashCool), or with the plate's face leading
	//     into a body in reach (ShoveAtBody: the bash's, which lands this tic or the next), is ignored;
	//   - a let-go with the off hand inside an RSQ Tactical Rig place (a holster, the pouch, the belt; the pose says, bit 1)
	//     is never a throw;
	//   - a throw goes away from you (the series' rule): overhand, underhand, sidearm count; a let-go while lifting,
	//     dropping or pulling the arm back reads 0 and the saw stays in the hand.
	// The throw then goes at the ringed targets in order, else along the swing, its line the arm's own motion (disc.zs
	// Launch; 70% the arm and 30% where the hand pointed until 2026-12-14 evening); a harder swing throws faster and hits harder.
	const THROW_HOLD = 10;
	void ReleaseTick(int i)
	{
		if (!mRelease[i]) mRelease[i] = new('SSQ_ThrowRelease');
		let rel = mRelease[i];
		if (mState[i] != SS_DRAWN) { rel.Cancel(); return; }
		let p = players[i];
		let mo = p.mo;
		bool dbg = UVI(p, 'ssq_debug', 0) != 0;
		if (!rel.Due(mo)) return;
		if (mThrowHold[i] > 0)
		{
			if (dbg) Console.Printf("ssq: p%d trigger let go in the draw's first tics: no throw", i);
			return;
		}
		let g = SSQ_Guard(mo.FindInventory('SSQ_Guard'));
		if (g && g.bashCool > 0)
		{
			if (dbg) Console.Printf("ssq: p%d trigger let go in a bash: no throw", i);
			return;
		}
		let pose = mPose[i];
		if (pose.inRig)
		{
			if (dbg) Console.Printf("ssq: p%d trigger let go in a Tactical Rig place: no throw", i);
			return;
		}
		double ms; Vector3 hv; bool ahead, fresh;
		// [RS_ENGINE] THE ENGINE SAYS WHAT THE HAND THREW WITH (VRThrow, src/vr_throw.h: Quake VR's method): the controller's own speed at
		// its fastest just before the finger opened, noted every picture. Without it (a flat screen): worked out from the hand's places, as before.
		int age; Vector3 tv, spin;
		[age, tv, spin] = VRThrow.Last(i, 1, VRThrow.TRIGGER);
		if (age >= 0 && age <= SSQ_Throw.LOOK_TICS)
		{
			double c = cos(mo.angle), s = sin(mo.angle), u = SSQ_Throw.Vu() / TICRATE;
			ms = SSQ_Throw.Throwing((tv.x * c + tv.y * s, tv.y * c - tv.x * s, tv.z)) ? tv.Length() : 0;
			hv = (tv.x * u, tv.y * u, tv.z * u / SSQ_Throw.Ps(mo));
		}
		else [ms, hv, ahead, fresh] = SSQ_Throw.Read(mo, 1);
		if (ms < SSQ_Throw.RELEASE_MPS)
		{
			if (dbg) Console.Printf("ssq: p%d trigger let go at %.2f m/s (under %.1f, or not away from you): the saw stays in the hand", i, ms, SSQ_Throw.RELEASE_MPS);
			return;
		}
		int shove = ShoveAtBody(i, mo, pose);
		if (shove != 0)
		{
			if (dbg) Console.Printf("ssq: p%d trigger let go face first into %s in reach: a shove, no throw", i, shove == 1 ? "a body" : "an ally");
			return;
		}
		if (dbg) Console.Printf("ssq: p%d trigger let go at %.2f m/s: THROW (%d locked, t%d)", i, ms, mLocks[i].Size(), Level.maptime);
		Throw(i, ms, hv);
	}

	// THE SHOVE'S TARGET: the swing (ThrowVel) leads with the plate's face (within 60 degrees of its normal) and a live
	// body in sight lies in front of the face, within the bash's reach of the plate (guard.zs HeldTick: the disc's radius
	// x ssq_bash_reach across, the body's depth x ssq_bash_reach ahead) plus how far this swing carries the plate in the
	// next SHOVE_LEAD tics. A trigger let go on such a swing is the bash's, not a throw (ReleaseTick). Shield Bash off: never.
	const SHOVE_LEAD = 3;
	// 0 nobody in reach, 1 a foe (wait for the bash), 2 only allies (a shove that does nothing)
	int ShoveAtBody(int i, PlayerPawn mo, SSQ_Pose pose)
	{
		if ((ssq_bash ? 1 : 0) == 0) return 0;
		Vector3 hv = pose.ThrowVel(SSQ_Hand.PS(mo), mSwingFrom[i]);
		double sp = hv.Length();
		if (sp <= 0) return 0;
		Vector3 C = SSQ_Guard.PlateCentre(mo, pose);
		Vector3 n = SSQ_Guard.PlateNormal(mo, pose);
		Vector3 u = hv / sp;
		if (u dot n < 0) n = -n;			// the face that leads
		if (u dot n < 0.5) return 0;	// edge first: a throw, not a shove
		double bashK = max(ssq_bash_reach, 1.0);
		double R = SSQ_Guard.PlateRadius(false, 1.0, i) * bashK;
		double lead = (u dot n) * sp * SHOVE_LEAD;
		bool ally = false;
		let it = BlockThingsIterator.Create(mo, R + lead + 64);
		while (it.Next())
		{
			let t = it.thing;
			if (!t || t == mo || !t.bShootable || t.health <= 0) continue;
			if (t.player && !deathmatch) continue;
			Vector3 d = t.pos + (0, 0, t.height * 0.5) - C;
			double al = d dot n;
			if (al < -t.radius || al > (t.radius + 10) * bashK + lead) continue;
			if ((d - n * al).Length() > R + t.radius) continue;
			if (!mo.CheckSight(t, SF_IGNOREVISIBILITY)) continue;
			if (t.bFriendly && !deathmatch) { ally = true; continue; }	// 2026-12-12: an ally is in reach but no bash's target
			return 1;
		}
		return ally ? 2 : 0;
	}

	// WE STOPPED FIGHTING THE ENGINE FOR THE OFF HAND.
	//
	// v0.6 pinned both hands every single tic: if anything moved a weapon it was put back the
	// same tic, forever. That was aimed at QZD's `switchhand`, which an off-hand button is
	// bound to by default (engine/vr/defbind1.txt:6-7, defbind3.txt:12,21). Reading the stock
	// source settles what it actually does (g_game.cpp:347-361 -> player.zs:2488-2502): the
	// argument is the DESTINATION hand, so it moves the weapon in the OTHER one.
	//
	//   switchhand 0  moves the OFF-hand weapon -- the shield -- into the main hand.
	//                 +WEAPON.NOHANDSWITCH on the shield blocks this outright. Already set.
	//   switchhand 1  moves the MAIN-hand gun into the off hand. It tests NoHandSwitch on the
	//                 GUN, not on us, then nulls BOTH slots -- so the shield can always be
	//                 evicted and no flag we carry can prevent it.
	//
	// So eviction is not an error to undo, it is the player putting the shield down. We take
	// it as exactly that: the shield goes back to the shoulder, the loadout is restored once,
	// and the hand is theirs. Nothing is forced, nothing is re-raised behind their back, and
	// the engine's own command keeps working the way its own menu says it does.
	//
	// The two-hand grab needs no handling here at all. It never nulls OffhandWeapon and never
	// touches the hand pose; it only disables the off-hand weapon's ready/fire/button
	// machinery (weapons.zs:415-418, player.zs:393-396, p_pspr.cpp:847-850) -- and the shield
	// does not use any of it. Every input it has is read straight off p.cmd.buttons, which is
	// in the replicated ticcmd and which the grab cannot gate. The one thing the grab does
	// take is the drawn psprite, and the world prop covers that (see the prop block).
	// THE PIN. This is what v0.6 did and what the shield is known to work with: if anything
	// moves a weapon out of the off hand, put the shield straight back the same tic. It is a
	// fight with the engine, but it is a fight the shield wins, and the weapon pack re-giving
	// its hands weapon to an 'empty' off hand is a real thing that happens every tic.
	// ssq_yield_offhand 1 picks HoldOrYield below instead.
	void PinHands(int i, SSQ_ShieldSaw saw)
	{
		let p = players[i];
		let mo = p.mo;
		bool fix = false;
		// What took the off hand this tic, if anything -- switchhand's fingerprint (below).
		Weapon took = p.OffhandWeapon;
		// Only a hand that actually LOST the shield is put back. A raise merely ASKED FOR while
		// the shield is still in the hand is cancelled below, not answered with a re-raise:
		// with BD22Q loaded the off trigger asks for its hands weapon every tic, and re-raising
		// the shield ran its Select every tic, which zeroed the rev -- it never wound up, so the
		// blades never deployed (the owner's headset, 10-27: "the animations are gone").
		if (p.OffhandWeapon != saw) fix = true;
		if (fix)
		{
			saw.bOffhandWeapon = true;
			// IT MUST NOT MATTER WHO RAN FIRST THIS TIC. Event handlers tick in registration
			// order, which is LOAD order, so whether the saber's bridge or this handler sees the
			// off hand first depends on which pk3 the launcher listed first. Setting only
			// PendingWeapon makes us one voice among several and the last writer in the tic wins.
			// Writing the slot itself does not: whoever ran before us is overridden, and whoever
			// runs after us finds a hand that is not empty and leaves it alone -- which is all
			// either of those mods was ever waiting for. Load order stops mattering.
			p.OffhandWeapon = saw;
			p.PendingWeapon = saw;
			mo.BringUpWeapon();
			if (UVI(p, 'ssq_debug', 0)) Console.Printf("ssq: pin off -> shield");
		}
		// and cancel a raise somebody else asked for while the shield is the one in the hand
		if (p.PendingWeapon && p.PendingWeapon != WP_NOCHANGE && p.PendingWeapon != saw && p.PendingWeapon.bOffhandWeapon)
			p.PendingWeapon = WP_NOCHANGE;
		// THE MAIN HAND IS UNDONE ONLY WHEN switchhand DID IT. switchhand moves the main gun
		// INTO the off hand (sets its bOffhandWeapon, player.zs:2488-2502) -- so that gun is
		// either what took the off hand this tic or still carries the off-hand flag. Any other
		// change to the main hand is the player's own (a slot key, weapnext, running dry, a
		// pickup's auto-switch), and the shield follows it: the remembered gun becomes the one
		// now in hand. Before this, EVERY main-hand switch was put back ~12 tics later, and a
		// gun that ran dry looped forever (rig, 2026-10-26, with BD22).
		if (mPrevMain[i])
		{
			let back = Weapon(mo.FindInventory(mPrevMain[i]));
			bool switchhand = back && back != saw && (took == back || back.bOffhandWeapon);
			if (!switchhand && p.PendingWeapon == WP_NOCHANGE && p.ReadyWeapon && p.ReadyWeapon != saw && !p.ReadyWeapon.bOffhandWeapon)
				mPrevMain[i] = p.ReadyWeapon.GetClass();
			if (switchhand && p.ReadyWeapon != back && !back.bTwoHanded)
			{
				back.bOffhandWeapon = false;
				p.PendingWeapon = back;
				mo.BringUpWeapon();
				if (UVI(p, 'ssq_debug', 0)) { String rw = "-"; if (p.ReadyWeapon) rw = p.ReadyWeapon.GetClassName(); Console.Printf("ssq: pin main -> %s (now %s)", mPrevMain[i].GetClassName(), rw); }
			}
		}
	}

	// THE YIELD, off by default (ssq_yield_offhand 1). Reads an off hand taken by switchhand or
	// by a pickup as the player putting the shield down, instead of undoing it. Correct in
	// principle -- and it took the shield out of the hand entirely on a pack that re-gives its
	// hands weapon, which is why it is not the default until it has been seen to work.
	void HoldOrYield(int i, SSQ_ShieldSaw saw)
	{
		let p = players[i];
		if (mDrawGrace[i] > 0) { mDrawGrace[i]--; return; }
		if (p.OffhandWeapon == saw) return;
		if (p.PendingWeapon != WP_NOCHANGE && p.PendingWeapon == saw) return;	// mid-raise
		// A WEAPON THAT PUT ITSELF THERE IS NOT THE PLAYER TAKING THE HAND. The pack's hands and
		// the saber's off-hand blade both appear in an empty off hand on their own; yielding to
		// those would have the shield stow itself a tic after every draw. Only a real weapon
		// arriving -- a switchhand, a pickup -- counts, and anything else gets pinned back.
		if (IsFiller(p.OffhandWeapon) || !p.OffhandWeapon) { PinHands(i, saw); return; }
		if (UVI(p, 'ssq_debug', 0)) Console.Printf("ssq: p%d off hand taken -- the shield goes away", i);
		// the player has just arranged their own hands: forget what the draw displaced, so
		// Unstow does not hand it straight back and start the fight over.
		mPrevOff[i] = null; mPrevMain[i] = null;
		Stow(i, true);
	}
	static bool WheelPickedOff()
	{
		let it = SSQ_Lookup.Find("wr_RigService");
		Service sv;
		while (sv = it.Next())
		{
			int ago = sv.GetInt("offhand.pick");
			if (ago >= 0 && ago <= 2) return true;
		}
		return false;
	}

	// the Wheel's pick keeps the off hand; the shield only leaves (no slot handed back, unlike Stow / Unstow)
	void YieldToPick(int i, SSQ_ShieldSaw saw)
	{
		let p = players[i];
		if (p.PendingWeapon == saw) p.PendingWeapon = WP_NOCHANGE;
		saw.StopRev();
		ClearLocks(i);
		mPrevOff[i] = null; mPrevMain[i] = null;
		mState[i] = SS_STOWED;
		p.mo.A_StartSound("ssq/stow", CHAN_6);
		if (UVI(p, 'ssq_debug', 0)) Console.Printf("ssq: p%d the Wheel put %s in the off hand -- the shield goes away", i, p.OffhandWeapon.GetClassName());
	}

	void ShownLocks(int i, out Array<Actor> found)
	{
		found.Clear();
		if (i < 0 || i >= MAXPLAYERS) return;
		for (int k = 0; k < mLocks[i].Size(); k++) if (mLocks[i][k] && mLocks[i][k].health > 0) found.Push(mLocks[i][k]);
	}

	void ClearLocks(int i)
	{
		if (mLocks[i].Size() > 0 && i >= 0 && i < MAXPLAYERS && playeringame[i] && UVI(players[i], 'ssq_debug', 0)) Console.Printf("ssq: p%d %d rings cleared (state %d, fresh %d, held %d, keep %d, t%d)", i, mLocks[i].Size(), mState[i], mPose[i].Fresh(Level.maptime), (players[i].cmd.buttons & BT_OFFHANDATTACK) != 0, mKeepMarks[i], Level.maptime);
		mLocks[i].Clear();
		mLockMiss[i].Clear();
		mKeepMarks[i] = 0;
		mLastPaint[i] = 0;
		for (int k = 0; k < mLockMarks[i].Size(); k++) if (mLockMarks[i][k]) mLockMarks[i][k].Destroy();
		mLockMarks[i].Clear();
	}

	// IS THIS ONE STILL MINE? The keep test, deliberately looser than the acquire test:
	// alive, inside ssq_lock_keep of where the hand points, in range, in sight.
	static bool LockHolds(PlayerPawn mo, Vector3 from, Vector3 aim, Actor t)
	{
		if (!t || t.health <= 0 || !t.bShootable) return false;
		Vector3 d = t.pos + (0, 0, t.height * 0.5) - from;
		double dist = d.Length();
		if (dist < 1 || dist > ssq_lock_range) return false;
		if (acos(clamp((d / dist) dot aim, -1, 1)) > ssq_lock_keep) return false;
		return mo.CheckSight(t);
	}

	// once a tic while held: keep what is locked, add what is newly aimed at, and show it.
	//
	// STICKY. v0.6 rebuilt this list from the acquire cone every single tic and re-sorted it
	// by angle, so a target fell out the moment the hand drifted 25 degrees and the disc's
	// visit order churned under the player's eyes -- "lock-on does not stay locked on".
	// Now a lock is acquired inside ssq_lock_cone and KEPT until it dies, leaves the much
	// wider ssq_lock_keep cone, goes out of sight or out of range for ssq_lock_grace tics in
	// a row, or the button comes up. Order is the order you ringed them in, which is the
	// order the disc will visit them -- it never re-sorts behind you.
	void LocksTick(int i)
	{
		let p = players[i];
		let mo = p.mo;
		let pose = mPose[i];
		// 2026-11-27 (owner: "MAINHAND FIRE TO PAINT TARGET"): with the saw in the off hand, holding the MAIN hand's primary
		// fire rings targets, the one nearest the MAIN hand's aim line (mMainFrom / mMainAim: the player's own machine sends
		// them, SendAim). The button is only read, never taken: the main hand's gun fires as it always does. It was the off
		// hand's throw button (or Use), along the off hand's line.
		// 2026-11-27 17:00 (owner): the OFF hand's trigger held rings targets, nearest the OFF hand's line (the saw's own
		// hand, mPose). Main fire no longer rings anything: it is the main gun's alone.
		// (2026-12-24: by either name it comes under, as the rev and the throw read it. RSQ Controls sends the left trigger as alt fire: the saw revved and nothing was ringed)
		bool aiming = mTrigWas[i];	// this tic's, read just above in WorldTick
		mMainFrom[i] = pose.pos[0];
		mMainAim[i] = pose.F;
		// let go of the lock: the rings stay ssq_keep_marks tics (5 s), long enough to rev and throw
		if (!aiming && mLockWas[i]) mKeepMarks[i] = Level.maptime + ssq_keep_marks;
		mLockWas[i] = aiming;
		// A BRIEF RELEASE DOES NOT COST YOU YOUR MARKS. Let go for under ssq_keep_marks tics --
		// to re-grip, to steady yourself -- and the list is still there when you take hold again.
		// Longer than that, or the shield leaving your hand, and it starts fresh.
		if (mState[i] != SS_DRAWN)
		{
			if (mLocks[i].Size() > 0) ClearLocks(i);
			return;
		}
		// A LATE POSE IS NOT THE SHIELD LEAVING YOUR HAND (2026-11-27 17:03, rig with the owner's load order: one tic whose
		// hand pose came late cleared every ring mid-sweep, LOCKON_OFF2.log "4 rings cleared ... fresh 0"). That tic only
		// paints nothing; the rings stay.
		if (!pose.Fresh(Level.maptime)) return;
		if (!aiming)
		{
			if (mLocks[i].Size() > 0 && Level.maptime > mKeepMarks[i]) ClearLocks(i);
			return;
		}

		// LOCKSTEP (Gun Bonsai VR patch, asked by name): the same count the throw uses
		int want = SSQ_Disc.WantLocks(mo);
		int grace = ssq_lock_grace;
		while (mLockMiss[i].Size() < mLocks[i].Size()) mLockMiss[i].Push(0);

		// hold what is already locked
		for (int k = mLocks[i].Size() - 1; k >= 0; k--)
		{
			if (LockHolds(mo, mMainFrom[i], mMainAim[i], mLocks[i][k])) { mLockMiss[i][k] = 0; continue; }   // the main hand's aim
			bool dead = !mLocks[i][k] || mLocks[i][k].health <= 0;
			mLockMiss[i][k] = mLockMiss[i][k] + 1;
			if (dead || mLockMiss[i][k] > grace) { mLocks[i].Delete(k); mLockMiss[i].Delete(k); }
		}

		// ONE AT A TIME, AS YOU SWEEP. Taking every target in the cone at once turns lock-on into
		// a scan: you point roughly at a crowd and five rings appear. Painting the best one every
		// ssq_paint_every tics makes it aiming -- you drag the hand across them and feel each one
		// go on, which is how the owner's lightsaber does it.
		int added = 0;
		if (mLocks[i].Size() < want && Level.maptime - mLastPaint[i] >= ssq_paint_every)
		{
			Array<Actor> fresh;
			SSQ_Disc.FindTargets(mo, mMainFrom[i], mMainAim[i], fresh);   // the main hand's aim
			// 2026-12-12 code read: the stamp used to be set only when a ring was added, so a
			// search that found nothing new left the gate open and the 1200-unit blockmap walk
			// (sight checks and all) ran EVERY tic while the off trigger was held to rev/grind.
			// Stamping every search restores "one search per ssq_paint_every tics".
			mLastPaint[i] = Level.maptime;
			for (int k = 0; k < fresh.Size(); k++)
			{
				let t = fresh[k];
				if (!t) continue;
				bool have = false;
				for (int j = 0; j < mLocks[i].Size(); j++) if (mLocks[i][j] == t) { have = true; break; }
				if (have) continue;
				mLocks[i].Push(t); mLockMiss[i].Push(0); added++;
				mLastPaint[i] = Level.maptime;
				break;		// the nearest to the main hand's line, and only that one, this time
			}
		}
		if (added > 0)
		{
			mo.A_StartSound("ssq/lock", CHAN_6, 0, 0.8);
			SSQ_FX.Buzz(mo, 0.35, 3);	// you feel each one land, the way the saber does
		}

		// one ring per target, sized by rank: biggest over the one the disc visits first
		while (mLockMarks[i].Size() < mLocks[i].Size())
		{
			let m = Actor.Spawn('SSQ_LockMark', mo.pos);
			mLockMarks[i].Push(m);
		}
		for (int k = 0; k < mLockMarks[i].Size(); k++)
		{
			let m = mLockMarks[i][k];
			if (!m) continue;
			if (k >= mLocks[i].Size()) { m.bInvisible = true; continue; }
			let t = mLocks[i][k];
			if (!t) { m.bInvisible = true; continue; }
			// BIG ENOUGH TO SEE. These were 1.6 / 1.1 / 0.8 at 60% alpha over a monster's head,
			// which in a headset at ten metres is nothing. The one the disc visits first is twice
			// the size of the rest and fully lit, and it breathes so it reads as alive.
			double pulse = 1.0 + 0.12 * sin(Level.maptime * 9.0 + k * 40);
			m.bInvisible = false;
			m.SetOrigin(t.pos + (0, 0, t.height + 12), true);
			// around the actor's own 0.35, not around 1: the one the disc visits first is a
			// little under twice the others, which is plenty to read at range without
			// magnifying a 48-pixel picture into a dinner plate.
			m.A_SetScale(0.35 * (k == 0 ? 1.8 : (k == 1 ? 1.3 : 1.0)) * pulse * ssq_lock_mark_scale);
			m.A_SetRenderStyle(k == 0 ? 1.0 : 0.85, STYLE_AddShaded);	// the ring; its centre copies the alpha
			m.angle += (k == 0 ? 14 : 8);
		}
	}

	// ---- the loadout swap -------------------------------------------------------------
	void Draw(int i)
	{
		let p = players[i];
		let mo = p.mo;
		let saw = Weapon(mo.FindInventory('SSQ_ShieldSaw'));
		if (!saw) return;
		let cur = p.OffhandWeapon;
		// whatever the off hand held is remembered, the pack's hands (the fist) too: 2026-11-28 (owner: a shield drawn
		// from a fist and thrown brought RSQ Saber's off blade up). Not remembering the hands left Unstow to HandBack,
		// which picked the saber's blade first.
		mPrevOff[i] = (cur && cur != saw) ? cur.GetClass() : null;
		let rw = p.ReadyWeapon;
		mPrevMain[i] = (rw && rw != saw) ? rw.GetClass() : null;	// pinned while held (switchhand undone)
		saw.bOffhandWeapon = true;
		p.OffhandWeapon = saw;	// the slot is ours THIS tic: no window for anyone to fill
		p.PendingWeapon = saw;
		// BRING IT UP OURSELVES. A switch normally happens inside the old weapon's ready state
		// (it sees PendingWeapon, lowers, raises the next) -- and the zone took that layer away.
		mo.BringUpWeapon();
		mDrawGrace[i] = 8;	// the raise takes a few tics; do not read an empty slot as eviction
		mThrowHold[i] = THROW_HOLD;	// no let-go throws it in its first tics in the hand (ReleaseTick)
		mSwingFrom[i] = Level.maptime + THROW_HOLD;
		if (mRelease[i]) mRelease[i].Cancel();
		mState[i] = SS_DRAWN;
		mo.A_StartSound("ssq/draw", CHAN_6);
		SSQ_FX.Buzz(mo, 0.5, 6);
		if (UVI(p, 'ssq_debug', 0))
		{
			String po = "-", pm = "-";
			if (mPrevOff[i]) po = mPrevOff[i].GetClassName();
			if (mPrevMain[i]) pm = mPrevMain[i].GetClassName();
			Console.Printf("ssq: p%d DRAW (prev off %s, prev main %s)", i, po, pm);
		}
	}

	// put the previous weapons back; the shield is out of the hand either way
	void Unstow(int i)
	{
		let p = players[i];
		let mo = p.mo;
		let saw = SSQ_ShieldSaw(mo.FindInventory('SSQ_ShieldSaw'));
		if (p.OffhandWeapon == saw)
		{
			p.SetPsprite(PSP_OFFHANDWEAPON, null);
			p.OffhandWeapon = null;
		}
		if (p.PendingWeapon == saw) p.PendingWeapon = WP_NOCHANGE;
		if (saw) saw.StopRev();
		// THE MAIN HAND FIRST, if raising the shield emptied it (BringUpWeapon nulls a two-handed
		// main gun). This used to sit in an `else` that tested the opposite of its own `if`, so it
		// never ran and the main hand stayed empty. BringUpWeapon raises it at once and leaves
		// PendingWeapon free for the off-hand handover below.
		if (mPrevMain[i] && !p.ReadyWeapon && p.PendingWeapon == WP_NOCHANGE)
		{
			let mainBack = Weapon(mo.FindInventory(mPrevMain[i]));
			if (mainBack && mainBack != saw) { mainBack.bOffhandWeapon = false; p.PendingWeapon = mainBack; mo.BringUpWeapon(); }
		}
		// HAND THE SLOT OVER, DO NOT DROP IT. Leaving OffhandWeapon null even for one tic is an
		// invitation: the pack and the saber both fill an empty off hand on their own schedule,
		// and then two mods are writing PendingWeapon in the same tic and the last one wins.
		// Whatever we displaced goes back here and now; if we displaced nothing, we give the
		// slot to whoever would have claimed it anyway, deliberately, instead of racing them.
		// NOT INTO A TWO-HANDED MAIN: BringUpWeapon nulls a two-handed ReadyWeapon whenever an
		// off-hand weapon comes up (player.zs), which would empty the hand just restored above.
		if (p.PendingWeapon == WP_NOCHANGE && !(p.ReadyWeapon && p.ReadyWeapon.bTwoHanded))
		{
			Weapon back = mPrevOff[i] ? Weapon(mo.FindInventory(mPrevOff[i])) : null;
			if (!back) back = HandBack(mo);
			if (back && back != p.ReadyWeapon && back != saw)
			{
				back.bOffhandWeapon = true;
				p.OffhandWeapon = back;	// the slot is filled THIS tic, not after a raise
				p.PendingWeapon = back;
				mo.BringUpWeapon();
			}
		}
		mPrevOff[i] = null; mPrevMain[i] = null;
	}

	void Stow(int i, bool sound)
	{
		// 2026-11-27 (owner: "ONE BUTTON TO PUT SAW IN OFFHAND OR SWAP FOR PREVIOUS WEAPON"): putting the saw away always
		// hands the off hand the weapon it held before the saw (Unstow). The On Manual Store choice (ssq_store_to: the
		// fist, or that weapon) is gone.
		Unstow(i);
		ClearLocks(i);
		mState[i] = SS_STOWED;
		if (sound) players[i].mo.A_StartSound("ssq/stow", CHAN_6);
		if (UVI(players[i], 'ssq_debug', 0)) Console.Printf("ssq: p%d STOW", i);
	}

	// handMps / hv: the let-go's reading (ReleaseTick: SSQ_Throw.Read), real m/s and its world map velocity
	void Throw(int i, double handMps, Vector3 hv)
	{
		let p = players[i];
		let mo = p.mo;
		let saw = SSQ_ShieldSaw(mo.FindInventory('SSQ_ShieldSaw'));
		let pose = mPose[i];
		Unstow(i);
		let d = SSQ_Disc(Actor.Spawn('SSQ_Disc', pose.pos[0]));
		if (!d) { mState[i] = SS_STOWED; ClearLocks(i); return; }
		d.A_SetScale(SSQ_Guard.Scale(i));	// [RS_ENGINE] as big as the shield that left the hand (it flew at 1.0 whatever Shield Size said)
		d.Claim(saw);
		d.Launch(mo, pose, handMps, hv);	// (2026-11-27: the rev no longer goes with it; the swing is the bonus, disc.zs Launch)
		ClearLocks(i);
		mDisc[i] = d;
		mState[i] = SS_FLYING;
		mo.A_StartSound("ssq/throw", CHAN_6);
		SSQ_FX.Buzz(mo, 0.8, 8);
		if (UVI(p, 'ssq_debug', 0)) Console.Printf("ssq: p%d THROW speed %.1f/tic swing bonus %.2f locks %d", i, d.vel.Length(), d.revFrac, d.locks.Size());
	}

	// the disc is home: caught (into the hand), or not: MOUNTED it goes to the shoulder, else it goes away (owner
	// 2026-11-27: "it does not live anywhere by default"). Both are SS_STOWED; Props draws it only when mounted.
	void DiscHome(int i, bool caught)
	{
		mDisc[i] = null;
		if (i < 0 || i >= MAXPLAYERS || !playeringame[i]) return;
		mState[i] = SS_STOWED;
		if (UVI(players[i], 'ssq_debug', 0)) Console.Printf("ssq: p%d disc home, %s", i, caught ? "CAUGHT" : (mMounted[i] ? "to the shoulder" : "away"));
		let mo = players[i].mo;
		if (!mo || mo.health <= 0) return;
		if (caught)
		{
			Draw(i);
			mo.A_StartSound("ssq/catch", CHAN_6);
			SSQ_FX.Buzz(mo, 1.0, 10);
		}
	}

	// ---- the world props -------------------------------------------------------------
	void HideProps(int i)
	{
		if (mProp[i]) mProp[i].bInvisible = true;
	}

	void Props(int i)
	{
		let p = players[i];
		let mo = p.mo;
		if (!mProp[i]) mProp[i] = Actor.Spawn('SSQ_Prop', mo.pos);
		let prop = mProp[i];
		let saw = SSQ_ShieldSaw(mo.FindInventory('SSQ_ShieldSaw'));
		let pose = mPose[i];
		// (2026-11-27, owner: "it does not live anywhere by default": the mount's marker is gone with the grab it marked)

		// THE SHIELD YOU CAN SEE: drawn only in the hand (below).
		if (mState[i] == SS_STOWED) prop.bInvisible = true;     // away is nowhere: nothing is drawn (the mounted shield is gone, 2026-12-22)
		else if (mState[i] == SS_DRAWN)
		{
			// 0 never, 1 always, 2 only for other players' eyes. PLUS: while QZD's two-hand
			// grab is held the engine stops drawing every off-hand psprite in C++
			// (hw_weapon.cpp:833,919) -- script cannot prevent it -- so the shield would
			// vanish out of your own hand. The world prop stands in for exactly that long.
			int hw = UVI(p, 'ssq_held_world', 2);
			bool grabbed = (p.WeaponState & WF_TWOHANDSTABILIZED) != 0;
			// AND THE GRAB IS NOT A PREFERENCE. hw == 0 is "never draw the world copy", which is
			// a choice about what you and others see while the shield is in a normal grip -- but
			// the grab is not a matter of taste: the engine draws NO off-hand psprite at all
			// while it is held (hw_weapon.cpp:832-835 and :916-919, both keyed on the global
			// weaponStabilised that also raises WF_TWOHANDSTABILIZED at p_pspr.cpp:512-515), and
			// script cannot prevent it. So `hw != 0 && grabbed` meant a player who had turned the
			// world copy off in the options menu lost the shield out of his own hand the instant
			// the grip latched -- the exact failure this clause exists to prevent, with the
			// setting that reopens it one menu line away. The stand-in is unconditional now;
			// hw still decides the ordinary, ungrabbed case.
			bool want = hw == 1 || (hw == 2 && multiplayer) || grabbed;
			prop.bInvisible = !want || !pose.Fresh(Level.maptime);
			if (!prop.bInvisible)
			{
				// THE PROP'S ORIGIN IS THE GRIP, not the disc. shield.md3's origin sits in the
				// hand (hand_ssq straddles it, the handle bar is 1.3 cm off it) and the world
				// block carries no Offset, so the actor goes AT THE CONTROLLER and the mesh
				// puts the disc 15.4 cm back along the forearm by itself. Placing it at the
				// plate centre, as this did, pushed the drawn shield a whole radius off the
				// hand -- the guard was right and the picture was not.
				// AND IT CARRIES THE HELD OFFSETS. ModifyBobLayer3D adds ssq_held_x/y/z and
				// ssq_held_yaw/pitch/roll to the held layer every frame (shield.zs:176-177) --
				// the placement the owner dials in with the headset on -- and this prop, which
				// stands in for that layer whenever it is not drawn, was posed from the raw hand
				// with none of them. So on anyone who had touched those sliders the shield JUMPED
				// by the dialled-in offset the moment the two-hand grab started, and jumped back
				// on release. Same pose basis, same numbers.
				//
				// THE LAYER'S AXES, followed through stock QZD 17.3. The translation and the
				// three rotations are applied INSIDE the MODELDEF mesh scale (models.cpp
				// RenderHUDModel: the S(xscale,zscale,yscale) node, then T(pivot) . R(rotation.X
				// about Y) . R(rotation.Y about X) . R(rotation.Z about Z) . T(-pivot) .
				// T(translation)), and hw_vrmodes.cpp MapWeaponDir makes the layer frame
				// X = -L, Y = U, Z = -F -- which is why shield.zs packs the sliders as
				// (x, z, -y): x is the hand's right, y its forward, z its up.
				//
				// The held blocks of MODELDEF MIRROR the mesh for the other hand (SSQH is
				// Scale -1 1 1, SSQJ is Scale 1 1 1), and the nodes above sit inside that scale,
				// so the mirror conjugates them: the lateral slide and the rotations about Y and
				// Z change sign with the hand, the rotation about X does not. SSQ_Guard.Side() is
				// already exactly that sign (+1 when the off hand is the left controller, which
				// is the mirrored SSQH block), which is why the plate measurement uses it too.
				// SSQ_Prop's own mesh is NOT mirrored (Scale 0.34 0.34 0.34), so what is applied
				// here is the effective, post-mirror motion. ssq_shield_scale does not scale it:
				// it swaps the held model for a larger one rather than scaling one (MODELDEF:143)
				// and the layer translation is in mesh units either way. The one term not
				// reproduced is the rotation pivot, which this mod never sets
				// (ModifyBobPivotLayer3D is not overridden).
				double hs = SSQ_Guard.Side(p);
				double ry1 = -UV(p, 'ssq_held_yaw', 0) * hs;	// about the hand's up
				double rp1 = UV(p, 'ssq_held_pitch', 0);		// about its lateral axis
				double rr1 = -UV(p, 'ssq_held_roll', 0) * hs;	// about its forward
				double c1 = cos(ry1), s1 = sin(ry1);
				double c2 = cos(rp1), s2 = sin(rp1);
				double c3 = cos(rr1), s3 = sin(rr1);
				// the hand's axes turned by those three, written out in the hand's own basis so
				// that no function has to hand a Vector3 back: pose.zs:29-31 and guard.zs:136
				// both record that this VM drops those.
				Vector3 hF = pose.F * (c1 * c2) + pose.L * (s1 * c2) + pose.U * s2;
				Vector3 hL = pose.F * (-s1 * c3 + c1 * s2 * s3) + pose.L * (c1 * c3 + s1 * s2 * s3) + pose.U * (-c2 * s3);
				Vector3 hU = pose.F * (-s1 * s3 - c1 * s2 * c3) + pose.L * (c1 * s3 - s1 * s2 * c3) + pose.U * (c2 * c3);
				// and the slide, along the TURNED axes, because the layer's translation node sits
				// inside its rotation node (so the layer's own offset is rotated with it)
				Vector3 hoff = hF * CM(UV(p, 'ssq_held_y', 0))
					+ hL * (CM(UV(p, 'ssq_held_x', 0)) * hs)
					+ hU * CM(UV(p, 'ssq_held_z', 0));
				prop.SetOrigin(pose.pos[0] + hoff, true);
				prop.angle = atan2(hF.y, hF.x);
				prop.pitch = -asin(clamp(hF.z, -1, 1));
				prop.roll = SSQ_Hand.RollOf(hF, hL);
				prop.A_SetScale(SSQ_Guard.Scale(p.mo.PlayerNumber()));	// the world copy grows with the plate
				prop.frame = saw ? saw.Frame() : 0;
			}
		}
		else prop.bInvisible = true;
	}

	// ---- the muzzle: every hitscan in the level passes through here first ----------------
	//
	// Stock QZD calls this before P_LineAttack traces anything (p_map.cpp:4718) and true
	// cancels the shot outright. It is the only place a bullet can be stopped, because by the
	// time AbsorbDamage sees one it has already hit. Cheap by construction: it returns on the
	// first line for every shot in the game unless a player actually has a shield up.
	//
	// A PLAYER'S OWN SHOTS ARE NEVER TESTED. Not the gun in their hand, not the shield's own
	// return trace, not another mod's -- a shield stops what is fired AT you.
	override bool WorldHitscanPreFired(WorldEvent e)
	{
		if ((SSQ_CvKeep.Find('ssq_guard').GetBool() ? 1 : 0) == 0 || ssq_hitscan_guard == 0) return false;
		Actor shooter = e.Thing;
		if (!shooter || shooter.player) return false;
		// 2026-12-12 code read: an ally's bullets are not eaten and returned at it (or mirrored) either
		if (shooter.bFriendly && !deathmatch) return false;
		// our own return shot comes off the plate from a helper (guard.zs): never eat it
		if (shooter is 'SSQ_Ricochet') return false;
		double ca = cos(e.AttackPitch);
		Vector3 dir = (cos(e.AttackAngle) * ca, sin(e.AttackAngle) * ca, -sin(e.AttackPitch));
		if (dir.Length() <= 0) return false;
		// WHERE THE SHOT REALLY STARTS, by P_LineAttack's own formula (p_map.cpp on stock QZD
		// 17.3): shootz = Center() - Floorclip + AttackOffset() + sz, and AttackOffset() is a flat
		// 8 for anything that is not a player. sz is the attack's own z offset, which the event
		// hands us as AttackZ and this never read. height * 0.75 was a guess sitting 6 units high
		// on an imp and 14 on a Cyberdemon -- against a 29 cm plate at twenty metres that is most
		// of the guard, which is why bullets that looked blockable were not.
		// LAF_OVERRIDEZ measures from the actor's feet instead.
		double mz = ((e.AttackLineFlags & LAF_OVERRIDEZ) ? 0.0 : (shooter.height * 0.5 - shooter.Floorclip + 8.0)) + e.AttackZ;
		Vector3 A = shooter.pos + (0, 0, mz);
		// 2026-12-12 code read: LAF_ABSPOSITION (RSQ Optimization's Hitscans Become Rounds re-fires monster shots with it,
		// on by default) hands the start as MAP coordinates -- forward = x, side = y, AttackZ = z (p_map.cpp P_LineAttack).
		// Read as offsets they put the ray the floor's height (and the shooter's walk) off: those bullets went through.
		if (e.AttackLineFlags & LAF_ABSPOSITION) A = (e.AttackOffsetForward, e.AttackOffsetSide, e.AttackZ);
		double dist = e.AttackDistance > 0 ? e.AttackDistance : 2048.0;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			let p = players[i];
			if (!p.mo || p.mo == shooter) continue;
			if (mState[i] == SS_FLYING) continue;	// it is not in your hand to block with
			let g = SSQ_Guard(p.mo.FindInventory('SSQ_Guard'));
			if (!g) continue;
			if (g.StopsHitscan(shooter, A, dir, dist, e.Damage))
			{
				if (UVI(p, 'ssq_debug', 0)) Console.Printf("ssq: p%d ATE a hitscan from %s", i, shooter.GetClassName());
				return true;
			}
		}
		return false;
	}

	// ---- events ------------------------------------------------------------------
	// the live state in the corner, for a screenshot (Debug Log)
	override void RenderOverlay(RenderEvent e)
	{
		if (consoleplayer < 0 || !playeringame[consoleplayer]) return;
		let p = players[consoleplayer];
		if (!p.mo || UVI(p, 'ssq_debug', 0) == 0 || menuactive != Menu.Off) return;   // the debug lines: not over a menu (owner 11-11)
		int i = consoleplayer;
		String off = "-", main = "-";
		if (p.OffhandWeapon) off = p.OffhandWeapon.GetClassName();
		if (p.ReadyWeapon) main = p.ReadyWeapon.GetClassName();
		String pend = (p.PendingWeapon == WP_NOCHANGE) ? "-" : (p.PendingWeapon ? String.Format("%s", p.PendingWeapon.GetClassName()) : "null");
		let saw = SSQ_ShieldSaw(p.mo.FindInventory('SSQ_ShieldSaw'));
		int b = p.cmd.buttons;
		String line1 = String.Format("SSQ state %d  off %s  main %s  pending %s", mState[i], off, main, pend);
		String line2 = String.Format("buttons: atk %d alt %d ohatk %d ohalt %d   stabilized %d   rev %d  locks %d",
			(b & BT_ATTACK) != 0, (b & BT_ALTATTACK) != 0, (b & BT_OFFHANDATTACK) != 0, (b & BT_OFFHANDALTATTACK) != 0,
			(p.WeaponState & WF_TWOHANDSTABILIZED) != 0, saw ? saw.rev : -1, mLocks[i].Size());
		let pose = mPose[i];
		String line3 = String.Format("pose fresh %d  mounted %d  body yaw %.0f head %.0f", pose.Fresh(Level.maptime), mMounted[i], BodyYaw(p.mo), p.mo.angle);
		Screen.DrawText(SmallFont, Font.CR_GOLD, 8, 40, line1, DTA_VirtualWidth, 640, DTA_VirtualHeight, 400, DTA_KeepRatio, true);
		Screen.DrawText(SmallFont, Font.CR_GOLD, 8, 50, line2, DTA_VirtualWidth, 640, DTA_VirtualHeight, 400, DTA_KeepRatio, true);
		Screen.DrawText(SmallFont, Font.CR_GOLD, 8, 60, line3, DTA_VirtualWidth, 640, DTA_VirtualHeight, 400, DTA_KeepRatio, true);
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		int i = e.Player;
		if (i < 0 || i >= MAXPLAYERS || !playeringame[i] || !players[i].mo) return;
		let mo = players[i].mo;
		if (e.Name == "ssq-pose")
		{
			double yaw, pitch, roll; int grip;
			[yaw, pitch, roll, grip] = SSQ_Hand.UnpackAng(e.Args[1]);
			Vector3 bodyNow = SSQ_HandSync.Body(mo);	// the pawn's X/Y and the view's height (SSQ_HandSync)
			// 2026-12-12 code read: the frame the pose's velocities are taken in turns with the BODY, not the head.
			// mo.angle is the headset's yaw, so a plain head turn swept the de-rotated hand round at the head's rate (a
			// 3 deg/tic glance with the hand 0.5 m out is ~31 u/s, over ssq_perfect_speed; 6 deg/tic is over ssq_bash_speed):
			// false bashes and perfect blocks on a look. BodyYaw turns only with snap / smooth turns (the keeper, or the
			// Rig's body, brought up to date the same tic), and on a snap it turns when the controllers' step arrives,
			// which is when the hand offset turns too -- so the old one-tic snap mismatch goes as well. It is synced:
			// BodyKeep sends ssq-body before SendPose in the same WorldTick, so this tic's yaw is already in mBodyYaw here
			// on every machine; off VR (and before the first ssq-body) it is mo.angle, as before.
			mPose[i].Push(bodyNow + SSQ_Hand.UnpackPos(e.Args[0]), bodyNow, BodyYaw(mo), yaw, pitch, roll, grip != 0, Level.maptime);
			// Args[2]: bit 0 left-handed, bit 1 the off hand is in a Tactical Rig place
			mPose[i].left = (e.Args[2] & 1) != 0;
			mPose[i].inRig = (e.Args[2] & 2) != 0;
		}
		else if (e.Name == "ssq-menu")
		{
			// A MENU EATS THE LET-GO (UiTick): while a menu is open on the player's machine no let-go throws, and the opening
			// forgets one still waiting for its pose
			mMenu[i] = e.Args[0] != 0;
			if (mMenu[i] && mRelease[i]) mRelease[i].Cancel();
			if (UVI(players[i], 'ssq_debug', 0)) Console.Printf("ssq: p%d menu %s (t%d)", i, mMenu[i] ? "open" : "closed", Level.maptime);
		}
		else if (e.Name == "ssq-aim")
		{
			// 2026-11-27 (owner: "MAINHAND FIRE TO PAINT TARGET"): the MAIN hand's place and aim from the player's own
			// machine (SendAim), packed as the pose is
			double yaw, pitch, roll; int grip;
			[yaw, pitch, roll, grip] = SSQ_Hand.UnpackAng(e.Args[1]);
			mMainFrom[i] = SSQ_HandSync.Body(mo) + SSQ_Hand.UnpackPos(e.Args[0]);
			mMainAim[i] = (cos(pitch) * cos(yaw), cos(pitch) * sin(yaw), sin(pitch));
			mMainTic[i] = Level.maptime + 1;
		}
		else if (e.Name == "ssq-body")
		{
			// the body's yaw from the player's own machine (BodyKeep), in hundredths of a degree
			mBodyYaw[i] = Actor.Normalize180(e.Args[0] / 100.0);
			mBodyHave[i] = true;
		}
		else if (e.Name == "ssq-draw")
		{
			// THE ONE BUTTON (owner 2026-11-27: "ONE BUTTON TO PUT SAW IN OFFHAND OR SWAP FOR PREVIOUS WEAPON"; "if i want
			// to recall shieldsaw, i press the bind for 'shieldsaw'"): away, it comes into the off hand; in the off hand,
			// it goes away and the off hand gets the weapon it held before (Stow); in flight, it is called home. RSQ Wheel's
			// card and RSQ Tactical Rig's off shoulder grip (mounted) send this same event.
			if (mState[i] == SS_STOWED) Draw(i);
			else if (mState[i] == SS_DRAWN) Stow(i, true);
			else if (mDisc[i]) SSQ_Disc(mDisc[i]).Recall();
		}
		else if (e.Name == "ssq-cycle")
		{
			// NEXT / PREV OFFHAND WEAPON (ssq_offhand_cycle, off; owner, BUGS_1.0 item 17): the shield is one of the off
			// hand's weapons in the cycle (slot 1), as well as everything else that draws it. The engine's own switch for
			// the same key press arrives as its own command; this decides, from the engine's own pick (player.zs
			// PickNextWeapon / PickPrevWeapon, hand 1), whether the press lands on the shield or leaves it.
			if (UVI(players[i], 'ssq_offhand_cycle', 0) == 0) return;
			let saw = SSQ_ShieldSaw(mo.FindInventory('SSQ_ShieldSaw'));
			if (!saw) return;
			mCycleTic[i] = gametic + 1;
			if (mState[i] == SS_STOWED)
			{
				Weapon pick = e.Args[0] > 0 ? mo.PickNextWeapon(1) : mo.PickPrevWeapon(1);
				if (pick == saw || players[i].PendingWeapon == saw || players[i].OffhandWeapon == saw) { mCycleTic[i] = 0; Draw(i); }
				if (UVI(players[i], 'ssq_debug', 0)) { String pn = "nothing"; if (pick) pn = pick.GetClassName(); Console.Printf("ssq: p%d cycle %s while stowed: the pick is %s", i, e.Args[0] > 0 ? "next" : "prev", pn); }
			}
			else if (mState[i] == SS_DRAWN)
			{
				// the pick from the shield (it is the off hand's weapon now), then the shield goes away and the
				// pick comes up in the off hand
				Weapon pick = e.Args[0] > 0 ? mo.PickNextWeapon(1) : mo.PickPrevWeapon(1);
				// THE SHIELD THE ONLY OFF-HAND WEAPON (rig check 2026-11-27 ShieldSaw #31: the key did nothing in the hand):
				// the engine's cycle comes back round to the shield, and this returned. It goes away all the same, as the
				// ShieldSaw key puts it away (Stow: the weapon the off hand held before, else RSQ Saber's off blade or BD22
				// VR's empty hand), and the engine's own switch for this press, back to the shield, is cancelled.
				if (!pick || pick == saw)
				{
					mCycleTic[i] = 0;
					mCycleAway[i] = gametic + 3;
					if (UVI(players[i], 'ssq_debug', 0)) Console.Printf("ssq: p%d cycle %s while drawn: no other off-hand weapon, the shield goes away", i, e.Args[0] > 0 ? "next" : "prev");
					Stow(i, true);
					return;
				}
				mPrevOff[i] = pick.GetClass();
				Unstow(i);
				ClearLocks(i);
				mState[i] = SS_STOWED;
				mo.A_StartSound("ssq/stow", CHAN_6);
				if (UVI(players[i], 'ssq_debug', 0)) Console.Printf("ssq: p%d cycle %s while drawn: the shield goes away, %s to the off hand", i, e.Args[0] > 0 ? "next" : "prev", pick.GetClassName());
			}
		}
		else if (e.Name == "ssq-brace")
		{
			bool b = e.Args[0] != 0 && mState[i] == SS_DRAWN;
			if (b != mBraced[i] && UVI(players[i], 'ssq_debug', 0))
				Console.Printf("ssq: p%d saber over shield %s (block x%.2f)", i, b ? "ON" : "off", b ? clamp(ssq_brace_widen, 1.0, 2.0) : 1.0);
			mBraced[i] = b;
		}
	}

	// ---- WALL SLAM (owner's pick 12; Quest teardown surveys/01_MELEE.md 4.7) -----------------------
	// A bashed body is watched for 12 tics (longer while a hit-stop holds it). The engine stops a monster
	// that walks into a wall dead: P_XYMovement zeroes its XY velocity and leaves the line in
	// MovementBlockingLine (p_mobj.cpp:2231, :2400-2402), and clears that field at the start of each move
	// (:4338). WorldTick runs before the thinkers (p_tick.cpp:171-173), so here we see the result of last
	// tic's move against the velocity we saw before it: struck a line, and was going INTO it at
	// ssq_slam_min or more, is a slam. Once per bash.
	void ArmSlam(Actor t, int pnum)
	{
		if (!t || (ssq_slam ? 1 : 0) == 0) return;
		t.MovementBlockingLine = null;	// a stale line from its own walking is not this shove's wall
		int k = mSlamWho.Find(t);
		if (k >= mSlamWho.Size())
		{
			if (mSlamWho.Size() >= 32) { mSlamWho.Delete(0); mSlamBy.Delete(0); mSlamUntil.Delete(0); mSlamVX.Delete(0); mSlamVY.Delete(0); }
			mSlamWho.Push(t); mSlamBy.Push(pnum); mSlamUntil.Push(0); mSlamVX.Push(0); mSlamVY.Push(0);
			k = mSlamWho.Size() - 1;
		}
		mSlamBy[k] = pnum;
		mSlamUntil[k] = Level.maptime + 12 + max(t.freezetics, 0);
		mSlamVX[k] = t.vel.x; mSlamVY[k] = t.vel.y;
	}

	void SlamTick()
	{
		for (int k = mSlamWho.Size() - 1; k >= 0; k--)
		{
			Actor v = mSlamWho[k];
			if (!v || v.health <= 0 || v.bMissile || Level.maptime > mSlamUntil[k] || (ssq_slam ? 1 : 0) == 0)
			{
				mSlamWho.Delete(k); mSlamBy.Delete(k); mSlamUntil.Delete(k); mSlamVX.Delete(k); mSlamVY.Delete(k);
				continue;
			}
			if (v.freezetics > 0) { mSlamUntil[k] = max(mSlamUntil[k], Level.maptime + v.freezetics + 2); continue; }
			Line ln = v.MovementBlockingLine;
			if (ln)
			{
				// the wall's normal, toward the side the body is on
				Vector2 d = ln.delta;
				Vector2 nrm = (d.y, -d.x);
				double nl = nrm.Length();
				if (nl > 0)
				{
					nrm /= nl;
					if ((v.pos.xy - ln.v1.p) dot nrm < 0) nrm = -nrm;
					double impact = -((mSlamVX[k], mSlamVY[k]) dot nrm);
					if (impact >= ssq_slam_min)
					{
						Slam(v, mSlamBy[k], nrm, impact);
						mSlamWho.Delete(k); mSlamBy.Delete(k); mSlamUntil.Delete(k); mSlamVX.Delete(k); mSlamVY.Delete(k);
						continue;
					}
				}
			}
			mSlamVX[k] = v.vel.x; mSlamVY[k] = v.vel.y;
		}
	}

	void Slam(Actor v, int pnum, Vector2 nrm, double impact)
	{
		PlayerPawn mo = (pnum >= 0 && pnum < MAXPLAYERS && playeringame[pnum]) ? players[pnum].mo : null;
		// WALL SLAM (Gun Bonsai VR patch): +50% a level, and stunned 10 + 10 tics a level longer
		int wsl = mo ? SSQ_Upg.Lv(mo.FindInventory('SSQ_ShieldSaw'), "WallSlam") : 0;
		int dmg = int(clamp(impact * 2.0, 5, 40) * ssq_slam_damage * (wsl > 0 ? SSQ_Upg.Num("WallSlam.mult", wsl, 1.0) : 1.0));
		if (wsl > 0) SSQ_Upg.Touch("slam.saw", mo, v);
		if (mo) SSQ_Upg.Touch("shield.slam", mo, v);   // RSQ Score (11-03): the wall slam is its own tool, named before its blow
		Vector3 at = v.pos + (-nrm.x * v.radius, -nrm.y * v.radius, v.height * 0.5);
		int hp = v.health;
		if (dmg > 0)
		{
			let saw = mo ? mo.FindInventory('SSQ_ShieldSaw') : null;
			let upg = SSQ_Upg.Any();
			if (upg && saw) upg.GetInt("credit.push", "", 2, 0, saw);
			SSQ_FX.Hit(v, mo, mo, dmg, 'Melee');
			if (upg && saw) upg.GetInt("credit.pop", "", 0, 0, saw);
		}
		if (mo && mo.player && UVI(mo.player, 'ssq_debug', 0))
			Console.Printf("ssq: WALL SLAM %s at %.1f u/tic into the wall, dmg %d (hp %d -> %d), stun %d", v ? v.GetClassName() : 'gone', impact, dmg, hp, v ? v.health : 0, ssq_slam_stun);
		if (mo) SSQ_FX.At(mo, at, "ssq/bash", CHAN_5, 0.9, 0.8);
		if (mo && mo.player && UVI(mo.player, 'ssq_feedback', 1) != 0) SSQ_FX.Sparks(mo, at, (nrm.x, nrm.y, 0.2), 10);
		if (!v || v.health <= 0) return;
		// stunned: the pain state, held, and a small rebound off the wall once it thaws (01_MELEE 4.7: 0.45)
		// The PLAIN pain state, not Pain.Melee: Brutal Doom's Pain.Melee sends an unaware monster into its
		// stealth-kill cutscene (brutal22test6 actors/Enemies/Imps.dec Pain.Melee -> GotoStealthKill; on the rig
		// a bash on an idle BD imp already does this, old pk3 and new, and the camera leaves the player). A wall
		// must not add a second way in. Plain Pain also takes the stealth flag away.
		v.TriggerPainChance('None', true);
		v.freezetics = max(v.freezetics, clamp(ssq_slam_stun, 0, 35) + (wsl > 0 ? int(SSQ_Upg.Num("WallSlam.stun", wsl, 0)) : 0));
		if (!v.bDontThrust && v.Mass < 0x7FFFFFFF) v.vel.xy = nrm * impact * 0.45;
	}

	// ---- SABER OVER SHIELD: decided here, on the player's own machine (pick 15) --------------------
	// Read only through what is public: the main-hand weapon's class name (RSQ Saber's are UBQS_*, the Force
	// hand excepted), its blade lit (UBQS_SaberService "saber.lit", hand 0, when it answers), and the raw hand
	// fields. The blade's line is the saber's resting frame worked through from its own code: the blade leaves
	// the hand's forward 50 degrees toward the hand's up (QuestSaber zscript.txt UBQS_Data.Up(0) = 50, Yaw(0) = 0)
	// and runs from BeamAlong(5.111, 6.091) to BeamAlong(37.940, 45.216) along it (3.3 to 31.3 units at
	// ubqs_size 1, vr_weaponScale 1). The plate is the synced one. Braced = two or more of nine points along
	// the blade lie over the plate's face (within its rim) and within ssq_brace_gap of the front.
	static double SaberAlong(double sz, double mx, double mz)
	{
		double k = 1.6080 * sz * (vr_weaponScale);
		return SSQ_Hand.VU() * 0.01 * ((5.0 - 8.0 + k * mz) * sin(50.0) - (30.0 - 29.0 - k * mx) * cos(50.0));
	}

	bool BraceNow()
	{
		if (consoleplayer < 0 || !playeringame[consoleplayer]) return false;
		if ((ssq_brace ? 1 : 0) == 0) return false;
		let p = players[consoleplayer];
		let mo = p.mo;
		if (!mo || mo.health <= 0 || !SSQ_Hand.InVR(mo) || mState[consoleplayer] != SS_DRAWN) return false;
		let pose = mPose[consoleplayer];
		if (!pose || !pose.Fresh(Level.maptime)) return false;
		let w = p.ReadyWeapon;
		if (!w) return false;
		String cn = w.GetClassName();
		if (!(cn.Left(5) ~== "UBQS_") || cn ~== "UBQS_ForceHand") return false;
		let svc = SSQ_Lookup.Find("UBQS_SaberService").Next();
		if (svc && svc.GetInt("saber.lit", "", 0, 0, mo) != 1) return false;
		let szc = SSQ_CvKeep.Get('ubqs_size', p);
		double sz = szc ? clamp(szc.GetFloat(), 0.7, 1.3) : 1.0;
		// 2026-12-12 code read: the blade carried to this tic's body (SSQ_HandSync), as the plate it is tested against is.
		// The raw AttackPos hangs off the last frame's eye, so walking, a stair or a tic with no frame put it a step off a
		// 15 cm gap and the brace flickered out whenever you moved with the saber on the shield.
		Vector3 hand = SSQ_HandSync.Fix(mo, mo.AttackPos, 0);
		Vector3 F = SSQ_Hand.MainDir(mo, 0, 0);
		Vector3 U = SSQ_Hand.MainDir(mo, 0, 90);
		Vector3 bd = F * cos(50.0) + U * sin(50.0);
		double a0 = SaberAlong(sz, 5.111, 6.091), a1 = SaberAlong(sz, 37.940, 45.216);
		Vector3 C = SSQ_Guard.PlateCentre(mo, pose);
		Vector3 n = SSQ_Guard.PlateNormal(mo, pose);
		double R = SSQ_Guard.PlateRadius(false, 1.0, mo.PlayerNumber());
		double gap = CM(ssq_brace_gap);
		int over = 0;
		for (int s = 0; s <= 8; s++)
		{
			Vector3 q = hand + bd * (a0 + (a1 - a0) * s / 8.0) - C;
			double al = q dot n;
			if (al < -CM(2.0) || al > gap) continue;
			if ((q - n * al).Length() <= R) over++;
		}
		if (UVI(p, 'ssq_debug', 0) && (Level.maptime % 35) == 0)
		{
			Vector3 b0 = hand + bd * a0, b1 = hand + bd * a1;
			Console.Printf("ssq: brace test %s over %d/9 blade (%.0f %.0f %.0f)->(%.0f %.0f %.0f) dir(%.2f %.2f %.2f) plate C(%.0f %.0f %.0f) n(%.2f %.2f %.2f)", cn, over,
				b0.x, b0.y, b0.z, b1.x, b1.y, b1.z, bd.x, bd.y, bd.z, C.x, C.y, C.z, n.x, n.y, n.z);
		}
		return over >= 2;
	}

	void SendBrace()
	{
		if (consoleplayer < 0 || !playeringame[consoleplayer]) return;
		int now = BraceNow() ? 2 : 1;
		if (now == mBraceSent) return;
		if (mBraceSent == 0 && now == 1) { mBraceSent = 1; return; }
		mBraceSent = now;
		EventHandler.SendNetworkEvent("ssq-brace", now - 1);
	}

	// ---- the console player's side: the pose --------------------------------------------
	// SendPose runs in WorldTick on every machine, for that machine's own console player only:
	// it reads the renderer-written fields (console pawn only) and sends them. The sim never
	// reads those fields anywhere else. OffhandDir is play-scope, so this cannot live in UiTick.
	void SendPose()
	{
		if (consoleplayer < 0 || !playeringame[consoleplayer]) return;
		let p = players[consoleplayer];
		let mo = p.mo;
		if (!mo || !SSQ_Hand.InVR(mo)) return;
		// 2026-11-27 (owner: "it does not live anywhere by default"): the pose is wanted only while the saw is in the hand
		// or in flight (the block, the bash, the swing, the catch). Away, no hand reaches for it: the pose near the spot on
		// the body and Use are gone with that spot.
		if (mState[consoleplayer] == SS_STOWED) return;
		Vector3 hand = mo.OffhandPos;
		Vector3 F = SSQ_Hand.OffDir(mo, 0, 0);
		Vector3 L = SSQ_Hand.OffDir(mo, 90, 0);
		double yaw = atan2(F.y, F.x);
		double pitch = asin(clamp(F.z, -1, 1));
		double roll = SSQ_Hand.RollOf(F, L);
		int extra = LocalLeftHanded() ? 1 : 0;
		// bit 1 (2026-12-14, HOLD AND RELEASE): the off hand is inside an RSQ Tactical Rig place (asked by name; the hands
		// are this machine's own): an off trigger let go there is never a throw (ReleaseTick)
		if (mState[consoleplayer] == SS_DRAWN)
		{
			let rit = SSQ_Lookup.Find("RSQTR_RigService");
			Service rs;
			while (rs = rit.Next()) if (rs.GetInt("rig.region", "", 1, 0, mo) >= 0) { extra |= 2; break; }
		}
		// 2026-11-03 (owner: "strafing left and right causes the melee 'whoosh'"): the frame's hand carried to where the body
		// is this tic, measured from the body at the VIEW's height (SSQ_HandSync): a tic with no frame read a still hand as
		// a step-long swing, and a stair's view dip as a drop of the hand
		hand = SSQ_HandSync.Fix(mo, hand, 1);
		EventHandler.SendNetworkEvent("ssq-pose", SSQ_Hand.PackPos(hand - SSQ_HandSync.Body(mo)), SSQ_Hand.PackAng(yaw, pitch, roll, false), extra);
	}


}

// THE MISSILES' EAR (work order item 12, 2026-12-23; SSQ_Handler ONE EAR FOR THE SERIES has the why). The only handler of
// this mod that hears spawns. It is off the engine's list for the map when another mod of the series tells; every new map
// makes it anew. (The engine sends WorldLoaded to a map's handlers at a map's start, not at a loaded save: a save keeps
// whichever of the two it was made with.)
class SSQ_MissileEar : EventHandler
{
	transient SSQ_Handler h;
	override void WorldLoaded(WorldEvent e)
	{
		if (!e.IsSaveGame && SSQ_Handler.TellersPromise()) Destroy();
	}
	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (!a || !a.bMissile) return;
		if (!h) h = SSQ_Handler.Get();
		if (h) h.MissileNoted(a);
	}
}
