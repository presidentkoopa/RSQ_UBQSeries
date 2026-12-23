// RSQ FlashFlare -- THE HANDS AND THE BUDGET.
//
// IN VR:
//   1. TAKE: reach the OFF hand across to the pocket on your chest (main-hand side) and grip: a flare is in that hand,
//      unlit, cap on. The main hand keeps its gun. Grip there again with an unlit flare: it goes back in the pocket.
//   2. STRIKE: flick the flare hand sharply DOWN (rsqff_strike m/s, 1.4), as you would strike the cap on a road flare; or
//      pull that hand's trigger (rsqff_light_by: Strike / Trigger / Either). It catches with a burst of sparks,
//      sputters for about two-thirds of a second, then burns.
//   3. HOLD it up to light the way. Its light follows the burning end you see.
//   4. THROW, AS RSQ GRENADE THROWS (owner 11-05 05:14: "still cannot throw flare, needs to throw like grenade does"):
//      the flare hand's TRIGGER is your hold on it. Squeeze it (the squeeze that lit it counts), swing, and LET GO while
//      the hand moves at 2.2 m/s or more: it leaves by the series' ONE STANDARD THROW (throw.zs, 2026-12-07: 3x the
//      hand's speed, at most 30 m/s, the same in every thrower), tumbles, bounces and lies burning. Let go slower:
//      it stays in your hand. The grip does nothing to a lit flare (owner 11-06: "Trigger only"): no throw, no drop.
//   5. It burns rsqff_burn seconds (60) in the hand or on the floor, then dies away; burnt out in the hand, the hand lets
//      the spent flare fall.
// Put away any other way (another mod or key takes the off hand, death): an unlit flare goes back in the pocket; a lit
// one falls where the hand was, still burning. AT A LEVEL EXIT (owner 2026-11-09 20:23, "fix free flare") an unlit flare
// in the hand goes back in the pocket on the new map; a lit one is used up (it used to come back as a fresh flare).
//
// THE OTHER MODS, BY NAME (nothing here links against them):
//   RSQ Tactical Rig: the pocket hangs on its body ("body.yaw", RSQTR_BodyService) so it turns with its holsters; while
//     the off hand is in one of its places ("rig.region") the grip is the rig's, never the pocket's. While its flare
//     holster holds the flares ("flare.home", owner 11-11 15:19) the pocket is off: the flares have one home, the holster.
//   Brutal Doom 22 VR Reloaded: when the flare leaves the off hand it gets BD22's empty hands back (RSQ_Hands) if it had
//     them; its Hand Skin Tone tones the hand holding the flare (MODELDEF.txt).
//
// NETPLAY, the series' way: the hands are read on the console player's machine only; what they decide travels as network
// events (rsqff_take, rsqff_back, rsqff_light, rsqff_at / rsqff_v / rsqff_throw, rsqff_drop). The burn, the light budget and
// everything after run from synced state on every machine.

// THE THROW is the series' ONE STANDARD THROW (throw.zs, RSQFF_Throw; owner approved 2026-12-07).

class RSQFF_Handler : EventHandler
{
	// A SHORT IN-PLAY MESSAGE AS A TOAST (design/PRESENTATION_GUIDE.md 5, owner 2026-11-16 03:11): RSQ VisualRewards, by name,
	// GetInt "toast" "<kind>|<text>" (kind: health, armor, invuln, ammo, lives, up, down, info). True when it took it; no
	// VisualRewards (or one without toasts, answering 0) -> false, and the caller prints as before
	static bool Toast(Actor who, String kind, String text)
	{
		if (!who) return false;
		let it = RSQFF_Lookup.Find("RSQVR_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQVR_Service') return s.GetInt("toast", kind .. "|" .. text, 0, 0, who) > 0;
		return false;
	}

	const WIN = 7;            // tics of hand history (RSQ Grenade's / Distance Grab's window)
	const SPUTTER = 24;       // tics it sputters after the strike
	const STRIKE_HOLD = 3;    // tics a strike waits with RSQ Tactical Rig loaded (a reach to a holster is no strike)
	const PH_NONE = 0;
	const PH_UNLIT = 1;
	const PH_LIT = 2;

	// ---- synced (every machine) ----
	int phase[MAXPLAYERS];
	RSQFF_HeldLight carrier[MAXPLAYERS];
	Vector3 carryBody[MAXPLAYERS];   // THE FIELD: the body when the held light was last placed (its move is told: Keep)
	bool carryOk[MAXPLAYERS];
	String prevOff[MAXPLAYERS];
	int takeTic[MAXPLAYERS];
	const TAKE_WAIT = 6 * TICRATE;   // FF4: how long a take waits for the two-hand steadying to let go
	int takeWant[MAXPLAYERS];         // a take asked for while the engine steadies the gun (level.maptime + 1), done when it lets go
	bool gripDown[MAXPLAYERS];
	int trigKeyTic[MAXPLAYERS];       // when a key bound to +oh_attack last went down with a flare out (InputProcess)
	bool trigKeyHeld[MAXPLAYERS];     // ...and whether it is still down (its key-up sent too: the grenade's release needs it)
	Vector3 throwAt[MAXPLAYERS], throwVel[MAXPLAYERS];
	Array<RSQFF_Burner> lit;          // every burning flare, oldest first (the light budget)
	int lightsPeak;

	// ---- the console player's hands (local) ----
	private transient bool gripPrev, trigPrev;
	private transient bool upKept;	// a trigger let-go that came while a Wait ran, kept for when it ends (2026-12-14)
	private transient int waitUntil, strikeQuiet, strikeAt, trigKeySeen, refusedAt;
	private transient double myBodyYaw;
	private transient bool bodyPrimed;
	private transient bool framePrimed;
	private transient double frameYaw, lastAngle, lastHandYaw[2];
	private transient RSQFF_ThrowRelease rel;	// a let-go waiting (at most a tic) for its pose (ONE STANDARD THROW)
	// ui: the grip arrives as raw key events
	private ui Array<int> keysOff;
	private ui String keysFrom;
	private ui bool keyState;
	private bool gunAltPrev;          // the flare gun's alt fire as last read (this machine)
	private ui bool trigKeyState;     // the +oh_attack key as this machine last sent it

	static RSQFF_Handler Get() { return RSQFF_Handler(RSQFF_CvKeep.Handler("RSQFF_Handler")); }

	static bool On() {  return rsqff_on; }
	static bool PFlag(PlayerInfo p, Name n, bool d) { let c = RSQFF_CvKeep.Get(n, p); return c ? c.GetBool() : d; }
	static double PNum(PlayerInfo p, Name n, double d) { let c = RSQFF_CvKeep.Get(n, p); return c ? c.GetFloat() : d; }
	static double SNum(Name n, double d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static bool Debug(PlayerInfo p) { return p && PFlag(p, "rsqff_debug", false); }

	static bool IsLit(int n)
	{
		let h = Get();
		return h && n >= 0 && n < MAXPLAYERS && h.phase[n] == PH_LIT;
	}

	static int BurnTics() { return int(clamp(double(rsqff_burn), 5, 900) * TICRATE); }

	// ================================================================ input (ui)
	// The off-hand grip as raw keys (RSQ Tactical Rig's way): QuestZDoom sends it as KEY_PAD_RTHUMB (443), or
	// KEY_PAD_DPAD_UP (436) while the main grip is held as a shift. Never eaten.
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		// THE OFF-HAND TRIGGER AS A KEY TOO (torch.zs's way, 11-05): BD22 VR's own off hand can clear it from the command,
		// and a tap shorter than a tic never reaches it, so the key going down counts as well (a flare out only)
		// 11-05 05:14: its key-UP is sent as well, so letting go of the trigger is seen even when the command never held it
		if (consoleplayer >= 0 && consoleplayer < MAXPLAYERS)
		{
			bool kd = e.Type == InputEvent.Type_KeyDown;
			if ((kd && phase[consoleplayer] != PH_NONE) || (!kd && trigKeyState))
			{
				String b = Bindings.GetBinding(e.KeyScan);
				if (b.MakeLower().IndexOf("+oh_attack") >= 0)
				{
					trigKeyState = kd;
					EventHandler.SendNetworkEvent("rsqff_tkey", kd ? 1 : 0);
				}
			}
		}
		let me = players[consoleplayer];
		// WHICH NUMBER IS MY GRIP (FINDINGS 2026-11-27 FnF F9): with Debug Log on, every key going down prints its code,
		// so the number for Off Grip Keys can be read off the console
		let dbgCv = RSQFF_CvKeep.Get("rsqff_debug", me);
		if (e.Type == InputEvent.Type_KeyDown && dbgCv && dbgCv.GetBool()) Console.Printf("RSQFF key down: code %d (Off Grip Keys holds the off grip's codes)", e.KeyScan);
		let cv = RSQFF_CvKeep.Get("rsqff_keys_off", me);
		String s = cv ? cv.GetString() : "443 436";
		if (s != keysFrom)
		{
			keysFrom = s;
			keysOff.Clear();
			Array<String> w;
			s.Split(w, " ", TOK_SKIPEMPTY);
			for (int i = 0; i < w.Size(); i++) keysOff.Push(w[i].ToInt());
		}
		if (keysOff.Find(e.KeyScan) >= keysOff.Size()) return false;
		bool down = e.Type == InputEvent.Type_KeyDown;
		if (down == keyState) return false;
		keyState = down;
		EventHandler.SendNetworkEvent("rsqff_grip", down ? 1 : 0);
		return false;
	}

	// a menu opened with the trigger key down never sees its key-up: let it go here, so the hold is never stuck. The grip
	// the same (FINDINGS 2026-11-27 FnF F10: its key-up lost to a menu left keyState down, and the next grip press was
	// dropped as a repeat).
	override void UiTick()
	{
		if (trigKeyState && menuactive != Menu.Off) { trigKeyState = false; EventHandler.SendNetworkEvent("rsqff_tkey", 0); }
		if (keyState && menuactive != Menu.Off) { keyState = false; EventHandler.SendNetworkEvent("rsqff_grip", 0); }
	}

	// ================================================================ events (every machine)
	override void NetworkProcess(ConsoleEvent e)
	{
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let pmo = players[n].mo;
		if (!pmo) return;
		if (e.Name == "rsqff_grip") { gripDown[n] = e.Args[0] != 0; return; }
		if (e.Name == "rsqff_tkey") { trigKeyHeld[n] = e.Args[0] != 0; if (trigKeyHeld[n]) trigKeyTic[n] = level.maptime; return; }
		if (e.Name == "rsqff_take") { takeWant[n] = level.maptime + 1; return; }
		if (e.Name == "rsqff_back") { Back(pmo, n, true); return; }
		if (e.Name == "rsqff_gunfire") { GunFire(pmo, n, e.Args[0] != 0); return; }
		if (e.Name == "rsqff_gunload") { GunLoad(pmo, n); return; }
		if (e.Name == "rsqff_light") { Light(pmo, n, e.Args[0]); return; }
		if (e.Name == "rsqff_at") { throwAt[n] = (e.Args[0], e.Args[1], e.Args[2]) / 8.0; return; }
		if (e.Name == "rsqff_v") { throwVel[n] = (e.Args[0], e.Args[1], e.Args[2]) / 100.0; return; }
		if (e.Name == "rsqff_throw") { Release(pmo, n, throwAt[n], throwVel[n], e.Args[0] / 100.0, "thrown"); return; }
	}

	// the flare into the off hand (one from the pocket)
	private void Take(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		if (phase[n] != PH_NONE || pmo.health <= 0 || pmo.CountInv("RSQFF_Ammo") <= 0) return;
		if (GunTake(pmo, n)) return;      // gun.zs: Flare Pocket: Flare Gun
		let cur = p.OffhandWeapon;
		prevOff[n] = (cur && !(cur is "RSQFF_Held") && !(cur is "RSQFF_Gun")) ? String.Format("%s", cur.GetClassName()) : "";
		pmo.TakeInventory("RSQFF_Ammo", 1);
		let w = Weapon(pmo.FindInventory("RSQFF_Held"));
		if (!w) { pmo.GiveInventory("RSQFF_Held", 1); w = Weapon(pmo.FindInventory("RSQFF_Held")); }
		if (!w) return;
		RaiseOff(p, w);
		phase[n] = PH_UNLIT;
		RSQFF_Held(w).burning = false;
		RSQFF_Held(w).prevOff = prevOff[n];   // 2026-11-27 (owner, F6: "remember it across maps"): it rides the item too
		takeTic[n] = level.maptime;
		if ((rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.5);   // FF1: Sounds gates it
		RSQFF_Buzzer.Start(pmo, 1, 0.25, 3);
		if (Debug(p)) Console.Printf("RSQFF take t%d: a flare in the off hand (had %s), %d left in the pocket", level.maptime, prevOff[n] == "" ? "nothing" : prevOff[n], pmo.CountInv("RSQFF_Ammo"));
	}

	// an unlit flare back in the pocket (refund); the off hand gets back what it had
	private void Back(PlayerPawn pmo, int n, bool sound)
	{
		if (phase[n] == PH_GUN) { GunBack(pmo, n, sound); return; }      // gun.zs
		if (phase[n] != PH_UNLIT) return;
		phase[n] = PH_NONE;
		pmo.GiveInventory("RSQFF_Ammo", 1);
		OffBack(pmo, n);
		if (sound && (rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.5);
		if (Debug(pmo.player)) Console.Printf("RSQFF back t%d: in the pocket again (%d)", level.maptime, pmo.CountInv("RSQFF_Ammo"));
	}

	private void Light(PlayerPawn pmo, int n, int how)
	{
		if (phase[n] != PH_UNLIT) return;
		phase[n] = PH_LIT;
		let hw = RSQFF_Held(pmo.FindInventory("RSQFF_Held"));
		if (hw) hw.burning = true;
		let c = RSQFF_HeldLight(Actor.Spawn("RSQFF_HeldLight", RSQFF_Geo.Tip(pmo)));
		if (c)
		{
			c.held = true;
			c.target = pmo;
			c.Ignite(BurnTics(), SPUTTER);
			lit.Push(c);
		}
		carrier[n] = c;
		carryOk[n] = false;
		if ((rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/strike", CHAN_AUTO, 0, 0.8);
		RSQFF_Buzzer.Start(pmo, 1, 0.6, 6);
		if (Debug(pmo.player)) Console.Printf("RSQFF light t%d: struck by %s, burns %d s", level.maptime, how == 1 ? "the trigger" : "a flick", BurnTics() / TICRATE);
	}

	// a lit flare leaves the hand: thrown, dropped, or let fall when the hand is taken; it burns on as RSQFF_Flare
	private void Release(PlayerPawn pmo, int n, Vector3 at, Vector3 v, double ms, String why)
	{
		if (phase[n] != PH_LIT) return;
		phase[n] = PH_NONE;
		let c = carrier[n];
		carrier[n] = null;
		// RSQ Grenade hand.zs Throw: a hand never further than an arm's length, and a hand through a wall leaves from where
		// the wall stops it (a missile ignores the player who threw it, so starting inside the player is fine)
		Vector3 mid = pmo.Pos + (0, 0, pmo.Height * 0.6);
		if ((at - mid).Length() > 96) at = mid;
		Vector3 dv = at - mid;
		double dl = dv.Length();
		if (dl > 0.5)
		{
			FLineTraceData tr;
			pmo.LineTrace(VectorAngle(dv.x, dv.y), dl, -atan2(dv.z, dv.xy.Length()), TRF_THRUACTORS, mid.z - pmo.pos.z, 0, 0, tr);
			if (tr.HitType != TRACE_HitNone && tr.Distance < dl) at = mid + dv / dl * max(0, tr.Distance - 4);
		}
		let f = RSQFF_Flare(Actor.Spawn("RSQFF_Flare", at, NO_REPLACE));
		if (f)
		{
			f.target = pmo;
			f.ownerNum = n;
			f.vel = v;
			f.Gravity = RSQFF_Throw.FALL_GRAVITY;	// ONE STANDARD THROW: a falling thing falls at 0.35 of Doom's
			Vector3 ax = RSQFF_Geo.InVR(pmo) ? RSQFF_Geo.Axis(pmo) : (cos(pmo.angle), sin(pmo.angle), 0);
			f.angle = atan2(ax.y, ax.x);
			f.pitch = -asin(clamp(ax.z, -1, 1));
			if (c) { f.TakeOver(c); if (c.spent) f.Spend(); }
			else f.Ignite(BurnTics(), 0);
			int k = c ? lit.Find(c) : lit.Size();
			if (k < lit.Size()) lit[k] = f; else lit.Push(f);
		}
		if (c) c.Destroy();
		OffBack(pmo, n);
		if (ms > 0) RSQFF_Buzzer.Start(pmo, 1, 0.4, 4);
		if (Debug(pmo.player)) Console.Printf("RSQFF %s t%d at (%.0f %.0f %.0f), %.2f m/s, vel (%.1f %.1f %.1f) a tic", why, level.maptime, at.x, at.y, at.z, ms, v.x, v.y, v.z);
	}

	// An off-hand weapon up into the off hand NOW, as the engine's BringUpWeapon does it (RSQ Tactical Rig cig.zs RaiseOff).
	static void RaiseOff(PlayerInfo p, Weapon w)
	{
		if (!w || !w.bOffhandWeapon || p.OffhandWeapon == w) return;
		p.OffhandWeapon = w;
		let psp = p.GetPSprite(PSP_OFFHANDWEAPON);
		if (psp) psp.y = WEAPONBOTTOM;
		p.SetPsprite(PSP_OFFHANDWEAPON, w.GetUpState());
	}

	// the off hand gets back what it had before the flare: that weapon, else Brutal Doom 22 VR's empty hands (RSQ_Hands,
	// by name), else nothing (plain Doom has no off-hand fist)
	// 2026-11-27 (owner, F6: "remember it across maps"): this handler is new on every map, so its prevOff is empty after
	// a level change; the held flare (RSQFF_Held.prevOff, set in Take) travels with the player and is read when the
	// handler has none. A remembered weapon no longer carried: RSQ_Hands or nothing, as before. Code only, not run.
	private void OffBack(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		let hw = RSQFF_Held(pmo.FindInventory("RSQFF_Held"));
		String was = prevOff[n];
		if (was == "" && hw && hw.prevOff != "")
		{
			was = hw.prevOff;
			if (Debug(p)) Console.Printf("RSQFF t%d: the off hand held %s before the flare (kept on the flare from the last map)", level.maptime, was);
		}
		if (hw) hw.prevOff = "";
		let gw = RSQFF_Gun(pmo.FindInventory("RSQFF_Gun"));
		if (was == "" && gw && gw.prevOff != "") was = gw.prevOff;
		if (gw) gw.prevOff = "";
		bool ours = p.OffhandWeapon is "RSQFF_Held" || p.OffhandWeapon is "RSQFF_Gun";
		if (!ours && p.OffhandWeapon) { prevOff[n] = ""; return; }   // something else took the hand already: it stays
		p.SetPSprite(RSQFF_Held.EMBER, null);
		Weapon want = null;
		class<Weapon> pc = was;
		if (pc) want = Weapon(pmo.FindInventory(pc));
		if (!want)
		{
			Name hn = 'RSQ_Hands';      // a String: a quoted class name would be resolved when the script compiles
			class<Weapon> hc = hn;
			if (hc) want = Weapon(pmo.FindInventory(hc));
		}
		prevOff[n] = "";
		if (want && want.bOffhandWeapon) { p.OffhandWeapon = null; RaiseOff(p, want); return; }
		p.SetPsprite(PSP_OFFHANDWEAPON, null);
		p.OffhandWeapon = null;
	}

	// ================================================================ every tic
	override void WorldTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) continue;
			Keep(players[n].mo, n);
		}
		Budget();
		let me = players[consoleplayer];
		if (me && me.mo && On()) Hands(me.mo);
		// FF5 (11-16): what RSQ Tactical Rig answers, kept for the menu (ui code reads it, cannot ask a service): the
		// pocket rows and the clip's place rows grey while the rig holds the flares / hangs the clip
		if ((level.maptime % 17) == 0 && me && me.mo)
		{
			menuRigPocket = RSQFF_Geo.RigFlareHome(me.mo);
			bool says; Vector3 at;
			[says, at] = RSQFF_Geo.RigTorch(me.mo);
			menuRigClip = says;
		}
		// ONE TIC FOR THE THREE (work order item 15, 2026-12-23; codereads/FlashFlare.md step 6, "three level handlers into
		// one"): the engine called this handler, then RSQFF_Torches, then RSQFF_Shown, each tic (MAPINFO's order). It calls
		// this one alone; the other two are called from here, in that order. Each keeps its class, its fields and its other
		// events (a save holds all three).
		if (!ffLooked)
		{
			ffLooked = true;
			ffTorches = RSQFF_Torches(EventHandler.Find("RSQFF_Torches"));
			ffShown = RSQFF_Shown(EventHandler.Find("RSQFF_Shown"));
		}
		if (ffTorches) ffTorches.FfTick();
		if (ffShown) ffShown.FfTick();
	}
	transient bool ffLooked;
	transient RSQFF_Torches ffTorches;
	transient RSQFF_Shown ffShown;
	bool menuRigPocket, menuRigClip;

	// the held flare's state against what the hand really holds; the light kept at the drawn burning end
	private void Keep(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		// THE TAKE WAITS FOR THE ENGINE'S TWO-HAND STEADYING: the off grip with the hands under 0.5 m apart (the pocket is
		// across the chest, near the gun hand) latches it on the grip's rising edge (QuestZDoom VrInputDefault.cpp) and
		// hides whatever the off hand holds until the grip is let go (hw_weapon.cpp); an off-hand weapon raised meanwhile
		// can arrive invisible (RSQ Tactical Rig's finding). So the flare comes up the tic the grip lets go. FF4 (11-16): it
		// waits as long as the grip is held, up to TAKE_WAIT (was 2 s, then dropped without a word); past that a low
		// buzz on the off hand says the take was let go.
		if (takeWant[n] > 0)
		{
			if ((p.WeaponState & WF_TWOHANDSTABILIZED) == 0) { takeWant[n] = 0; Take(pmo, n); }
			else if (level.maptime - takeWant[n] > TAKE_WAIT)
			{
				takeWant[n] = 0;
				RSQFF_Buzzer.Start(pmo, 1, 0.5, 6);
				if (Debug(p)) Console.Printf("RSQFF take t%d: let go (the grip held the gun steady for %d s)", level.maptime, TAKE_WAIT / TICRATE);
			}
		}
		if (phase[n] == PH_NONE)
		{
			// a flare left in the off hand with no state (a level change, a load from before): an unlit one goes back in the
			// pocket; a lit one is used up, no refund
			if (p.OffhandWeapon is "RSQFF_Gun") { OffBack(pmo, n); return; }      // the flare gun carried over a level change: home
			let hw = RSQFF_Held(p.OffhandWeapon);
			if (hw)
			{
				if (hw.burning) { hw.burning = false; OffBack(pmo, n); if (Debug(p)) Console.Printf("RSQFF t%d: the lit flare carried over a level change is used up", level.maptime); }
				else { phase[n] = PH_UNLIT; Back(pmo, n, false); }
			}
			return;
		}
		if (phase[n] == PH_GUN) { GunKeep(pmo, n); return; }      // gun.zs
		bool inHand = p.OffhandWeapon is "RSQFF_Held";
		bool gone = !inHand || pmo.health <= 0 || !On();
		if (gone)
		{
			if (phase[n] == PH_UNLIT) Back(pmo, n, false);
			else Release(pmo, n, carrier[n] ? carrier[n].pos : pmo.pos + (0, 0, pmo.height * 0.5), pmo.vel, 0, "let fall");
			return;
		}
		if (phase[n] != PH_LIT) return;
		let c = carrier[n];
		if (!c) { phase[n] = PH_NONE; OffBack(pmo, n); return; }
		Vector3 tipWas = c.pos;
		if (RSQFF_Geo.InVR(pmo)) c.SetOrigin(RSQFF_Geo.Tip(pmo), true);
		else c.SetOrigin(pmo.Vec3Angle(12, pmo.angle - 25, pmo.height * 0.6), true);
		// THE FIELD (field.zs): the hand's move against the body last tic plus the body's move this tic (as the
		// flashlight's lens is led, torch.zs Beam), so the field carries the light on between tics
		Vector3 bodyNow = RSQFF_HandSync.Body(pmo);
		if (carryOk[n]) c.FieldCarry((c.pos - bodyNow) - (tipWas - carryBody[n]) + (pmo.Vel.x, pmo.Vel.y, bodyNow.z - carryBody[n].z));
		carryBody[n] = bodyNow; carryOk[n] = true;
		// burnt out in the hand: the spent flare falls
		if (c.spent) Release(pmo, n, c.pos, pmo.vel, 0, "burned out in the hand");
	}

	// THE LIGHT BUDGET: at most rsqff_cap flares give light at once. One more lit: the oldest lying flare goes dark (over
	// half a second) and burns on as flame and sparks only; a flare in a hand is the last to go dark. One burns out: the
	// one that went dark last lights again.
	private void Budget()
	{
		int cap = clamp(int(double(rsqff_cap)), 0, 32);
		int live = 0;
		for (int i = lit.Size() - 1; i >= 0; i--)
		{
			let b = lit[i];
			if (!b || b.bDestroyed || b.spent) { lit.Delete(i); continue; }
			if (!b.dark) live++;
		}
		while (live > cap)
		{
			int pick = -1;
			for (int i = 0; i < lit.Size() && pick < 0; i++) if (!lit[i].dark && !lit[i].held) pick = i;
			for (int i = 0; i < lit.Size() && pick < 0; i++) if (!lit[i].dark) pick = i;
			if (pick < 0) break;
			lit[pick].GoDark();
			live--;
			let me = players[consoleplayer];
			if (Debug(me)) Console.Printf("RSQFF budget t%d: cap %d, the oldest (lit t%d) goes dark", level.maptime, cap, lit[pick].litTic);
		}
		// a light freed (one burnt out): the flare that went dark last gets its light back
		while (live < cap)
		{
			int pick = -1;
			for (int i = lit.Size() - 1; i >= 0 && pick < 0; i--) if (lit[i].dark) pick = i;
			if (pick < 0) break;
			lit[pick].dark = false;
			lit[pick].darkFade = 0;
			live++;
		}
		lightsPeak = max(lightsPeak, live);
		let me = players[consoleplayer];
		if (Debug(me) && level.maptime % TICRATE == 0 && lit.Size() > 0)
		{
			int on = 0;
			for (int i = 0; i < lit.Size(); i++) if (lit[i].lightOn) on++;
			Console.Printf("RSQFF lights t%d: %d burning, %d giving light (cap %d, radius %d%s), peak %d", level.maptime, lit.Size(), on, cap,
				int(double(rsqff_radius)), (rsqff_subdued ? 1.0 : 0.0) > 0 ? " subdued" : "", lightsPeak);
		}
	}

	// ================================================================ the console player's hands
	private void Hands(PlayerPawn pmo)
	{
		let p = pmo.player;
		int n = consoleplayer;
		Sample(pmo);
		bool grip = gripDown[n];
		bool gripEdge = grip && !gripPrev;
		bool gripUp = !grip && gripPrev;
		gripPrev = grip;
		// the command's button OR the original command's (BD22 VR's off hand can clear it from cmd), or the key itself
		bool cmdTrig = ((p.cmd.buttons | p.original_cmd.buttons) & BT_OFFHANDATTACK) != 0;
		bool trig = cmdTrig || trigKeyHeld[n];
		bool trigEdge = trig && !trigPrev;
		bool trigUp = !trig && trigPrev;      // RSQ Grenade hand.zs:648: the hold let go
		trigPrev = trig;
		bool tkey = trigKeyTic[n] != trigKeySeen && trigKeyTic[n] >= level.maptime - 1;
		trigKeySeen = trigKeyTic[n];
		if (tkey && !trigEdge && trigPrev) tkey = false;  // the command or the key already held it: the same press
		trigEdge = trigEdge || tkey;
		if (!RSQFF_Geo.InVR(pmo) || pmo.health <= 0) { upKept = false; return; }
		// A LET-GO INSIDE A WAIT IS KEPT (2026-12-14, audit): trigPrev was updated above, then the Wait (after lighting,
		// a take, a throw) returned before the let-go was used, and it was lost: the lit flare stayed in the hand. It is kept
		// until the Wait ends (the trigger squeezed again meanwhile: forgotten) and read then.
		if (trig) upKept = false;
		else if (upKept) trigUp = true;
		if (level.maptime < waitUntil) { if (trigUp) upKept = true; return; }
		upKept = false;
		bool dbg = Debug(p);

		// BodyYaw every tic, as before: without the rig it eases our own body under the head, and the rig's body is brought up
		// to this tic by whichever handler asks first (TacticalRig body.zs RSQTR_Body.Update)
		double by = BodyYaw(pmo);
		// THE POCKET IS OFF WHILE RSQ TACTICAL RIG'S FLARE HOLSTER HOLDS THE FLARES (owner 11-11 15:19: "another diamond
		// holster which seems to spawn a flare, i want that gone, flare has its own"; RSQFF_Geo.RigFlareHome). The flare is
		// taken and put back at the holster only (the rig sends "rsqff_take" / "rsqff_back"). Code only, not shown.
		// THE POCKET IS WORKED OUT ONLY ON A GRIP'S EDGE WITH NO LIT FLARE (performance, 2026-11-27): atPocket, rigHome and d
		// are read below only by the PH_NONE / PH_UNLIT grip tests and the PH_NONE grip debug line, each behind gripEdge, and
		// never with a lit flare. On every other tic the two rig asks and the pocket were worked out for nothing, every tic,
		// with or without the rig. All three only read: "rig.region" is RSQTR_Rig.HoverRegion (a const read), "flare.home" is
		// RSQTR_Rig.FlareHome (cvars and a class by name), neither touches the rig's torch memo (that is GetDouble's), and
		// Pocket reads cvars and the pawn. On a grip's edge they are worked out exactly as before, in the same order. (The
		// earlier pass already skipped Pocket while the rig's holster holds the flares; that stays.)
		bool inRig = false, rigHome = false, atPocket = false;
		double d = 0;
		if (gripEdge && phase[n] != PH_LIT)
		{
			inRig = RigHasHand(pmo);
			rigHome = RSQFF_Geo.RigFlareHome(pmo);
			if (!rigHome || dbg) d = RSQFF_Geo.Metres(pmo, RSQFF_Geo.Pos(pmo, 1) - RSQFF_Geo.Pocket(pmo, by));
			bool nearPocket = !rigHome && d <= clamp(PNum(p, "rsqff_pocket_r", 0.11), 0.04, 0.4);
			atPocket = nearPocket && !inRig;
		}

		if (phase[n] == PH_NONE)
		{
			strikeAt = 0;
			if (gripEdge && atPocket)
			{
				if (pmo.CountInv("RSQFF_Ammo") > 0) { Send("rsqff_take"); Wait(6); }
				else
				{
					if (!Toast(pmo, "ammo", "No flares left")) pmo.A_Print("No flares left", 1);
					if (dbg) Console.Printf("RSQFF take t%d: the pocket is empty", level.maptime);
				}
			}
			else if (gripEdge && dbg) Console.Printf("RSQFF grip t%d: off hand %.2f m from the pocket (needs %.2f)%s", level.maptime, d, PNum(p, "rsqff_pocket_r", 0.11), rigHome ? ", the pocket is off: the flares are in the Tactical Rig's flare holster" : RigHasHand(pmo) ? ", in a Tactical Rig place" : "");
			return;
		}

		double ms, msAll; Vector3 v, vAll; bool ahead, fresh;
		[ms, v, ahead, fresh] = RSQFF_Throw.Read(pmo, 1);
		[msAll, vAll] = RSQFF_Throw.Fastest(pmo, 1);

		if (phase[n] == PH_GUN)
		{
			// the flare gun (gun.zs): the grip at its place puts it back (the rig's holster sends the same event itself),
			// the trigger fires. ONE FLARE IN THE BARREL (owner 2026-12-18 18:39: "the flare should flick to reload, or
			// respond to stock button press"): empty, a sharp flick down of the gun hand (the flare's own strike: Flick
			// Speed) or the engine's reload buttons load the next one.
			if (gripEdge && atPocket) { Send("rsqff_back"); Wait(6); return; }
			if (trigEdge) { Send("rsqff_gunfire"); Wait(2); return; }
			// THE LONG SHOT (owner 2026-12-18 22:32: "can flare gun get an alt fire for double range?"): the off hand's alt
			// attack fires the same flare twice as far
			bool alt = ((p.cmd.buttons | p.original_cmd.buttons) & BT_OFFHANDALTATTACK) != 0;
			if (alt && !gunAltPrev) { gunAltPrev = true; Send("rsqff_gunfire", 1); Wait(2); return; }
			gunAltPrev = alt;
			if (!gunLoaded[n] && level.maptime >= gunNext[n])
			{
				bool btn = ((p.cmd.buttons | p.original_cmd.buttons) & (BT_RELOAD | BT_OFFHANDRELOAD)) != 0;
				double down = -vAll.z * RSQFF_Geo.Ps(pmo) / RSQFF_Geo.Vu() * TICRATE;
				double need = clamp(PNum(p, "rsqff_strike", 1.4), 0.5, 6.0);
				if (btn || (down >= need && down >= 0.6 * msAll))
				{
					if (dbg) Console.Printf("RSQFF gun reload t%d: %s", level.maptime, btn ? "the reload button" : String.Format("a flick, %.2f m/s down", down));
					Send("rsqff_gunload"); Wait(8); ClearSamples();
				}
			}
			return;
		}

		if (phase[n] == PH_UNLIT)
		{
			if (gripEdge && atPocket) { Send("rsqff_back"); Wait(6); return; }
			int by_ = clamp(int(PNum(p, "rsqff_light_by", 2)), 0, 2);
			if (by_ != 0 && trigEdge) { strikeAt = 0; Send("rsqff_light", 1); Wait(4); ClearSamples(); return; }
			// A REACH DOWN TO A HOLSTER IS NO STRIKE (11-03, RSQ Tactical Rig's flare holster on the hip): an unlit flare
			// carried down to the hip to put it back is a fast downward move, and on the rig it read as a 12 m/s strike
			// and lit the flare on its way in. With the rig loaded a strike waits STRIKE_HOLD tics; if the off hand is in
			// one of the rig's places by then (or during), it was a reach, not a strike: dropped, and strikes are ignored
			// for the hand-history window after (WIN), so the same move is not read again. Without the rig: at once.
			bool rig = RigLoaded();
			if (strikeAt > 0 && RigHasHand(pmo))
			{
				strikeAt = 0;
				strikeQuiet = level.maptime + WIN;
				if (dbg) Console.Printf("RSQFF strike t%d: not a strike, the hand went into a Tactical Rig place", level.maptime);
			}
			if (strikeAt > 0 && level.maptime >= strikeAt) { strikeAt = 0; Send("rsqff_light", 0); Wait(4); ClearSamples(); return; }
			if (by_ != 1 && level.maptime - takeTic[n] > 8 && strikeAt <= 0 && level.maptime >= strikeQuiet)
			{
				// the strike: the fastest recent swing of ALL mostly DOWN and fast enough. Not Peak's "ahead" window: that
				// rule is the throw's, and a flick straight down has almost no motion across the ground, so a slow window
				// that drifted forward was tested in its place and the strike was missed (FINDINGS 2026-11-27 FnF F1).
				double down = -vAll.z * RSQFF_Geo.Ps(pmo) / RSQFF_Geo.Vu() * TICRATE;
				double need = clamp(PNum(p, "rsqff_strike", 1.4), 0.5, 6.0);
				if (down >= need && down >= 0.6 * msAll)
				{
					if (dbg) Console.Printf("RSQFF strike t%d: %.2f m/s down (%.2f m/s in all, needs %.2f down)%s", level.maptime, down, msAll, need, rig ? ", lit in a moment unless it was a reach to a holster" : "");
					if (rig && RigHasHand(pmo)) { strikeQuiet = level.maptime + WIN; if (dbg) Console.Printf("RSQFF strike t%d: not a strike, the hand is in a Tactical Rig place", level.maptime); }
					else if (rig) strikeAt = level.maptime + STRIKE_HOLD;
					else { Send("rsqff_light", 0); Wait(4); ClearSamples(); }
				}
			}
			return;
		}
		strikeAt = 0;

		// LIT. THE THROW IS RSQ GRENADE'S (hand.zs:709-727; owner 11-05 05:14: "still cannot throw flare, needs to throw like
		// grenade does"). The cause it fixes: until now only a trigger PRESS while swinging threw (and a grip); the press
		// comes as the swing starts, with the hand still slow, so it was "no throw", and the LET-GO a grenade throws on was
		// never read at all. Now, as the grenade: the flare hand's trigger is your hold on it; let go of it while the hand
		// moves at 2.2 m/s or more and it is thrown at the swing's speed and direction (the fastest 2-tic window of the
		// last 7 tics, measured against the body: Sample / Peak below), with the grenade's launch (LaunchVel); let go with
		// the hand still and it stays in your hand (the grenade cooks there; a flare is already burning). A trigger press
		// does nothing more (the grenade's squeeze). This path asks nothing of the pocket or the Tactical Rig: a let-go
		// trigger is a throw wherever the hand is, as the grenade's is.
		// ONE STANDARD THROW (2026-12-07): the let-go is read when its pose has come (this tic, or the next when it came late);
		// under MIN_MPS (2.2 m/s) the flare stays in the hand.
		if (trigUp || (rel && rel.pending))
		{
			if (!rel) rel = new("RSQFF_ThrowRelease");
			if (trigUp) rel.Begin(pmo, 1);
			if (!rel.Due(pmo)) return;
			[ms, v, ahead, fresh] = RSQFF_Throw.Read(pmo, 1);
			Vector3 at = RSQFF_Geo.Tip(pmo) - RSQFF_Geo.Axis(pmo) * 4.0;
			if (dbg) Console.Printf("RSQFF release t%d: swing %.2f m/s (throws from %.2f)%s", level.maptime, ms, RSQFF_Throw.MIN_MPS, fresh ? "" : " (its pose came late)");
			if (ms >= RSQFF_Throw.MIN_MPS)
			{
				Vector3 tv = LaunchVel(pmo, v, ms, at);
				RSQFF_Throw.Log(pmo, 1, "thrown", ms, RSQFF_Throw.Mps(pmo, tv - pmo.vel));
				SendThrow(at, tv, ms);
				Wait(6);
			}
			else RSQFF_Throw.Log(pmo, 1, "kept", ms, 0);
			return;
		}
		// THE TRIGGER ONLY (owner 11-06: "Trigger only", exactly like the grenade): the grip does nothing to a lit flare --
		// no throw, no drop. Until 11-06 a grip press with the hand still dropped it at your feet, and a hand closing round
		// the flare to wind up does exactly that, so the trigger's let-go never had a flare to throw. A lit flare leaves
		// the hand by a throw, burning out, or something else taking the hand (death, another off-hand weapon: it falls
		// burning); at a level exit it is used up (Keep). It is never put away (owner 11-05).
	}

	// WHAT LEAVES THE HAND (ONE STANDARD THROW, owner 2026-12-07; it was 4x the hand along the hand's motion plus a lift of
	// 0.35 of its ground speed): along the throw's line (the arm's motion, RSQFF_Throw.Line) at the hand's speed x 3 x
	// the weight factor (FLARE_KG), never past 30 m/s, the run on top; no steeper than 40 degrees, falling at 0.35 of
	// Doom's gravity (Release). A monster within 12 degrees of the line turns its heading.
	const FLARE_KG = 0.2;
	static Vector3 LaunchVel(PlayerPawn pmo, Vector3 v, double ms, Vector3 at)
	{
		Vector3 line = RSQFF_Throw.Line(pmo, 1, v);
		Vector3 tv = RSQFF_Throw.LaunchVel(pmo, line, RSQFF_Throw.LeaveMps(ms, FLARE_KG), true);
		return RSQFF_Throw.Bend(pmo, tv, at, RSQFF_Throw.Cone(pmo, at, line));
	}

	private void Send(String nm, int a = 0) { EventHandler.SendNetworkEvent(nm, a); }
	private void Wait(int tics) { waitUntil = level.maptime + tics; }

	private void SendThrow(Vector3 at, Vector3 tv, double ms)
	{
		EventHandler.SendNetworkEvent("rsqff_at", int(at.x * 8), int(at.y * 8), int(at.z * 8));
		EventHandler.SendNetworkEvent("rsqff_v", int(tv.x * 100), int(tv.y * 100), int(tv.z * 100));
		EventHandler.SendNetworkEvent("rsqff_throw", int(ms * 100));
	}

	private bool RigLoaded() { return RSQFF_Lookup.Find("RSQTR_RigService").Next() != null; }

	// RSQ Tactical Rig's off hand in one of its places: the grip is the rig's (asked by name; 0 without the rig)
	private bool RigHasHand(PlayerPawn pmo)
	{
		let it = RSQFF_Lookup.Find("RSQTR_RigService");
		Service s;
		while (s = it.Next()) if (s.GetInt("rig.region", "", 1, 0, pmo) >= 0) return true;
		return false;
	}

	// THE BODY'S YAW: RSQ Tactical Rig's body when it is loaded (so the pocket turns with its holsters); else our own:
	// it turns with every snap or stick turn (the tracking space's yaw, measured by the sampler below) and eases under the
	// head while you look ahead, never while you look down at your chest.
	private double BodyYaw(PlayerPawn pmo)
	{
		let it = RSQFF_Lookup.Find("RSQTR_BodyService");
		Service s;
		while (s = it.Next())
		{
			double y = s.GetDouble("body.yaw", "", 0, 0, pmo);
			if (y != 999) return y;
		}
		if (!bodyPrimed) { myBodyYaw = pmo.angle; bodyPrimed = true; }
		if (pmo.pitch < 20) myBodyYaw += Actor.DeltaAngle(myBodyYaw, pmo.angle) * 0.04;
		return myBodyYaw;
	}
	// THE YAW THE POCKET IS DRAWN AT (stowed.zs, Show Flare): the body BodyYaw last gave for the console player (no easing
	// step here); another player's: the rig's body when it is loaded, else where he faces
	double ShownYaw(PlayerPawn pmo)
	{
		let it = RSQFF_Lookup.Find("RSQTR_BodyService");
		Service s;
		while (s = it.Next())
		{
			double y = s.GetDouble("body.yaw", "", 0, 0, pmo);
			if (y != 999) return y;
		}
		return (pmo.player == players[consoleplayer] && bodyPrimed) ? myBodyYaw : pmo.angle;
	}

	// ================================================================ the body's turn (the hand's speed is RSQFF_Throw's)
	// Each tic: a pawn turn that both hands' yaws followed was a snap or stick turn (the tracking space turned), so our own
	// body (BodyYaw, the pocket) turns with it; a head turn alone does not turn it.
	private void Sample(PlayerPawn pmo)
	{
		double ang = pmo.Angle;
		double hy0 = pmo.AttackAngle, hy1 = pmo.OffhandAngle;
		if (framePrimed)
		{
			double dA = Actor.Normalize180(ang - lastAngle);
			double d0 = Actor.Normalize180(hy0 - lastHandYaw[0]);
			double d1 = Actor.Normalize180(hy1 - lastHandYaw[1]);
			bool followed = abs(d0 - dA) < 1.5 && abs(d1 - dA) < 1.5;
			if (abs(dA) > 0.01 && followed)
			{
				frameYaw = Actor.Normalize180(frameYaw + dA);
				myBodyYaw += dA;     // our own body turns with the tracking space
			}
		}
		else { frameYaw = ang; framePrimed = true; }
		lastAngle = ang;
		lastHandYaw[0] = hy0;
		lastHandYaw[1] = hy1;
	}

	// the off hand's history forgotten (the strike's flick is no throw: a grip let go just after lighting read it as one)
	private void ClearSamples() { let pmo = players[consoleplayer].mo; if (pmo) RSQFF_Throw.Forget(pmo, 1); }

	// ================================================================ start, pocket, boxes
	override void PlayerEntered(PlayerEvent e) { Equip(e.PlayerNumber, false); }
	override void PlayerRespawned(PlayerEvent e) { Equip(e.PlayerNumber, true); }

	// START WITH: at a new game, and after a death. A death without netplay restarts the map with a new player whose inventory
	// is the class's own (RSQFF_Given goes too), so PlayerEntered fills the pocket again (rig, 11-03: 1 left, died with Start
	// With set to 3, back to 3; the owner, 11-03 20:38: "flares come back after death"). A respawn in place (netplay, or a map
	// that allows it) may keep RSQFF_Given, so PlayerRespawned fills it too.
	private void Equip(int n, bool respawn)
	{
		Migrate();
		let pmo = players[n].mo;
		if (!pmo || !On()) return;
		bool first = !pmo.FindInventory("RSQFF_Given");
		if (!first && !respawn) return;
		if (first) pmo.GiveInventory("RSQFF_Given", 1);
		int want = clamp(int(double(rsqff_start)), 0, 24);
		if (pmo.CountInv("RSQFF_Ammo") < want) pmo.SetInventory("RSQFF_Ammo", want);
	}

	// SETTINGS VERSION (rsqff_cfgver, the series' way: RSQ Tactical Rig's rsqtr_cfgver, the Wheel's wr_cfgver). A saved
	// setting outlives a new default, so one still at its OLD default is moved to the new one, once.
	//   1 (owner 11-03 20:26: "start with 2"): Start With 4 -> 2.
	//   2 (owner 11-05 05:14: "needs to throw like grenade does"): RSQ Grenade's throw numbers, Throw Strength 1.25 -> 1.0,
	//     Arc 0.25 -> 0.35.
	//   3 (owner 11-06: the flashlight's colours cut to six): a saved Beam Colour of the old list's 1-16 is moved to the nearest
	//     of the six by its RGB (RSQFF_Torches.Nearest).
	//   4 (owner 11-11 15:19: the flashlight beside the flare, the cigarettes reachable): the clip's grab radius 0.12 -> 0.08
	//     (rsqff_fl_clip_r; a saved 0.12 is the old default). The clip's place itself is the rig's now (RSQFF_Geo.RigTorch),
	//     so no saved place needs moving; without the rig it stays where it was.
	//   5 (owner 2026-11-22: "all the throwing isn't smooth ... it takes too much effort"): the series' one throw feel
	//     (RSQFF_Fling): Throw Speed 2.0 -> the new default (1.5 then, MIN_MPS 2.2 since 11-25). Throw Strength stays 1.0.
	//     Since 11-25 the setting is rsqff_throw_min (it was rsqff_swing). Steps 2 and 5 are gone with their rows (ONE
	//     STANDARD THROW, 2026-12-07: Throw Speed, Throw Strength and Arc are the series' one rule now).
	//   6 (owner 2026-12-15: "our flashlight just needs to be an optimized as hell ... if that means we lose the cool cone
	//     then so be it"): Show Cone on -> off (rsqff_fl_cone; on was the old default). The beam is one small light now.
	//   9 (owner 2026-12-23: "i want that FnF shit on by default"): Show Cone and Beam Hotspot off -> on, once; after that the menu decides.
	const CFG_VERSION = 9;
	private transient bool migrated;
	private void Migrate()
	{
		if (migrated) return;
		migrated = true;
		let ver = RSQFF_CvKeep.Find("rsqff_cfgver");
		if (!ver || ver.GetInt() >= CFG_VERSION) return;
		if (ver.GetInt() < 1)
		{
			let st = RSQFF_CvKeep.Find("rsqff_start");
			if (st && st.GetInt() == 4) st.SetInt(2);
		}
		if (ver.GetInt() < 3)
		{
			let fc = RSQFF_CvKeep.Find("rsqff_fl_color");
			if (fc)
			{
				int was = fc.GetInt(), to = RSQFF_Torches.Nearest(was);
				if (to != was) { fc.SetInt(to); Console.Printf("RSQ Flash and Flare: Beam Color %d is now %d (the nearest of the six)", was, to); }
			}
		}
		if (ver.GetInt() < 4)
		{
			let cr = RSQFF_CvKeep.Find("rsqff_fl_clip_r");
			if (cr && abs(cr.GetFloat() - 0.12) < 0.001) cr.SetFloat(0.08);
		}
		if (ver.GetInt() < 6)
		{
			let sc = RSQFF_CvKeep.Find("rsqff_fl_cone");
			if (sc && sc.GetBool()) sc.SetBool(false);
		}
		// settings version 7 (2026-12-15 16:23, owner: "why is it so hard to grab a flare or flashlight"): the clip's
		// reach is 0.14 m (was 0.08); a saved reach under that grows to it
		if (ver.GetInt() < 7)
		{
			let cr = RSQFF_CvKeep.Find("rsqff_fl_clip_r");
			if (cr && cr.GetFloat() < 0.14) cr.SetFloat(0.14);
		}
		// settings version 8 (2026-12-18 19:02, owner: "change our defaults to have the new features on, why the fuck do you
		// send me experimental with optins i have to go fuckin find"): the flashlight on the helmet (the off hand is the
		// flare gun's) and the flare gun in the pocket, once; after that the menu decides
		if (ver.GetInt() < 8)
		{
			let fm = RSQFF_CvKeep.Find("rsqff_fl_mount");
			if (fm) fm.SetInt(1);
			let fg = RSQFF_CvKeep.Find("rsqff_gun");
			if (fg) fg.SetBool(true);
			Console.Printf("RSQ Flash and Flare: the flashlight is on your helmet (off grip twice) and the flare pocket holds the flare gun. Options > RSQ FnF changes both.");
		}
		if (ver.GetInt() < 9)
		{
			let sc = RSQFF_CvKeep.Find("rsqff_fl_cone");
			if (sc) sc.SetBool(true);
			let sh = RSQFF_CvKeep.Find("rsqff_fl_hot");
			if (sh) sh.SetBool(true);
		}
		ver.SetInt(CFG_VERSION);
	}

	override void WorldLoaded(WorldEvent e)
	{
		Migrate();
		if (e.IsSaveGame || e.IsReopen || !On()) return;
		// THE POCKET (rsqff_pocket, off): topped up at each new level
		if ((rsqff_pocket ? 1.0 : 0.0) > 0)
		{
			int want = clamp(int(double(rsqff_pocket_n)), 1, 24);
			for (int n = 0; n < MAXPLAYERS; n++)
				if (playeringame[n] && players[n].mo && players[n].mo.CountInv("RSQFF_Ammo") < want) players[n].mo.SetInventory("RSQFF_Ammo", want);
		}
		Scatter();
	}

	// BOXES IN THE LEVELS, saegiru's way (the UAC Survival Pack's randomuac.acs, parsed: beside each item lying in the
	// level a roll of random(0, 125); 0-5 drops a box of flares, up to uac_flareamt a map), once per new map. The box
	// lies 15 units to the item's south (the pack's y - 15), or on the item if that spot is in a wall. Deterministic in
	// netplay (the same items, the same synced random table). Not on a save or a revisited hub map.
	private void Scatter()
	{
		if ((rsqff_scatter ? 1.0 : 0.0) <= 0) return;
		int cap = clamp(int(double(rsqff_boxes)), 0, 16);
		Array<Inventory> items;
		let it = ThinkerIterator.Create("Inventory");
		Inventory i;
		while (i = Inventory(it.Next())) if (!i.Owner && i.bSpecial && !(i is "RSQFF_Ammo")) items.Push(i);
		// FF13 (11-16): shuffled first (the synced table, so netplay agrees), so the cap does not fill up beside the items
		// the map happens to list first
		for (int k = items.Size() - 1; k > 0; k--)
		{
			int r = random[RSQFF_Scatter](0, k);
			let tmp = items[k]; items[k] = items[r]; items[r] = tmp;
		}
		int got = 0;
		for (int j = 0; j < items.Size() && got < cap; j++)
		{
			if (random[RSQFF_Scatter](0, 125) > 5) continue;
			let a = Actor.Spawn("RSQFF_Box", items[j].pos + (0, -15, 0), ALLOW_REPLACE);
			if (!a) continue;
			if (!a.TestMobjLocation()) a.SetOrigin(items[j].pos, false);
			a.angle = random[RSQFF_Scatter](0, 359);
			got++;
		}
		let me = players[consoleplayer];
		if (Debug(me)) Console.Printf("RSQFF scatter %s: %d items rolled, %d boxes of flares (cap %d)", level.MapName, items.Size(), got, cap);
	}
}

// WHAT FnF IS DOING, FOR ANY MOD THAT ASKS BY NAME (RSQ Tactical Rig's flare holster, 11-03). intArg: the player.
//   GetInt("flare.phase", "", player)   the flare in that player's off hand: 0 none, 1 unlit, 2 lit (-1 FnF off)
//   GetInt("flare.count", "", player)   flares carried (the pocket's, which the rig's flare holster shares)
// To take one or put an unlit one back, send FnF's own network events "rsqff_take" / "rsqff_back" (the rig does): they
// do exactly what a grip at the pocket does, from the same synced state on every machine.
// WHERE FnF's GRAB ZONES ARE (RSQ Tactical Rig draws its holster sphere there, owner 11-04 19:07). objectArg: the pawn,
// doubleArg: the body's yaw to hang them by (the asker's; FnF follows the rig's body anyway).
//   GetDouble("pocket.x" / ".y" / ".z", "", 0, yaw, pawn)  the flare pocket's centre, map units; ".r" its grab radius in
//   metres (rsqff_pocket_r). "clip.*" the same for the flashlight clip (rsqff_fl_clip_r). 1e9 when that zone is off
//   (FnF off, Flashlight off, the pocket while the rig's flare holster holds the flares: RSQFF_Geo.RigFlareHome, owner
//   11-11) or the pawn is not in VR.
// ONE ASK OF A ZONE'S FOUR NUMBERS, WORKED OUT ONCE (performance, 2026-11-27, measured on the Windows rig with the full load
// order in a fight: these asks were 0.12 ms a tic). RSQ Tactical Rig asks all four of a zone every tic (its rig.zs
// ClutterPass: ".x", ".r", then ".y", ".z", one straight after another, running nothing of its own between), and each ask
// worked the whole zone out again: the pocket from the eyes and the rig's "flare.home", the clip by asking the rig for its
// place. Now ".x" keeps what it worked out (the place, the radius, or that the zone is off), and the asks that follow it
// straight on, in that order (".r", then ".y", then ".z") and for the same zone, pawn, yaw and tic, are answered from it.
// ".z" ends it, and so does ".r" when the zone is off (the rig asks no more then). Any other ask of this service, or one out
// of that order, ends it and is worked out afresh, as before. For an asker that runs nothing between its asks, as the rig,
// that is exactly the old answer: nothing the zone is worked out from (the pawn, the cvars, the rig's answers) can change
// between them.
class RSQFF_Service : Service
{
	private int memoStep;      // 0 nothing kept; else the ask it answers next: 1 ".r", 2 ".y", 3 ".z"
	private int memoZone;      // 1 the pocket, 2 the clip
	private int memoWho;       // the asked pawn's player (players[memoWho].mo was the pawn)
	private int memoTic;
	private double memoYaw;
	private bool memoOff;      // the zone answered 1e9 (off)
	private Vector3 memoAt;
	private double memoR;

	override double GetDouble(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let pmo = PlayerPawn(objectArg);
		int step = memoStep;
		memoStep = 0;
		if (!pmo || !RSQFF_Geo.InVR(pmo) || request.Length() < 3) return 1e9;
		String axis = request.Mid(request.Length() - 1);
		String zone = request.Left(request.Length() - 2);
		int zk = zone == "pocket" ? 1 : (zone == "clip" ? 2 : 0);
		String want = "";
		if (step == 1) want = "r";
		else if (step == 2) want = "y";
		else if (step == 3) want = "z";
		if (step > 0 && axis == want && zk == memoZone && doubleArg == memoYaw && level.maptime == memoTic
			&& pmo.PlayerNumber() == memoWho && players[memoWho].mo == pmo)
		{
			if (memoOff) return 1e9;
			if (step < 3) memoStep = step + 1;
			return step == 1 ? memoR : (step == 2 ? memoAt.y : memoAt.z);
		}
		Vector3 at = (0, 0, 0);
		double r = 0;
		bool off = false;
		if (zk == 1)
		{
			off = !RSQFF_Handler.On() || RSQFF_Geo.RigFlareHome(pmo);
			if (!off)
			{
				at = RSQFF_Geo.Pocket(pmo, doubleArg);
				r = clamp(RSQFF_Handler.PNum(pmo.player, "rsqff_pocket_r", 0.11), 0.04, 0.4);
			}
		}
		else if (zk == 2)
		{
			off = !RSQFF_Torches.FlOn();
			if (!off)
			{
				at = RSQFF_Torches.Clip(pmo, doubleArg);
				r = clamp(RSQFF_Torches.LNum("rsqff_fl_clip_r", 0.08), 0.04, 0.4);
			}
		}
		else return 1e9;
		if (axis == "x")
		{
			memoStep = 1; memoZone = zk; memoWho = pmo.PlayerNumber(); memoTic = level.maptime; memoYaw = doubleArg;
			memoOff = off; memoAt = at; memoR = r;
		}
		if (off) return 1e9;
		if (axis == "x") return at.x;
		if (axis == "y") return at.y;
		if (axis == "z") return at.z;
		if (axis == "r") return r;
		return 1e9;
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		memoStep = 0;     // another ask between: the zone kept by GetDouble's ".x" is worked out afresh (above)
		// RSQ Distance Grab threw a flare into a monster (its throw.zs Strike, which did the impact's damage itself): the
		// monster is the flare's tracer, intArg the thrower. FnF only sets it on fire (fire.zs: Brutal Doom, the kinds that burn).
		if (request == "flare.hit")
		{
			let f = RSQFF_Flare(objectArg);
			if (!f || !f.tracer) return 0;
			Actor src = (intArg >= 0 && intArg < MAXPLAYERS && playeringame[intArg]) ? players[intArg].mo : null;
			RSQFF_Fire.Hit(f, f.tracer, src, false, !f.spent);
			f.tracer = null;
			return 1;
		}
		if (intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg] || !players[intArg].mo) return -1;
		if (request == "flare.count") return players[intArg].mo.CountInv("RSQFF_Ammo");
		if (request == "flare.phase")
		{
			let h = RSQFF_Handler.Get();
			if (!h || !RSQFF_Handler.On()) return -1;
			// the flare gun in the hand (gun.zs) answers 1: like an unlit flare it can go back where it came from, which is
			// all the rig asks this for
			return h.phase[intArg] == RSQFF_Handler.PH_GUN ? 1 : h.phase[intArg];
		}
		return -1;
	}
}

// FF5 (11-16): a Test and Debug slider that greys while RSQ Tactical Rig has taken its job over (which 1: the flare pocket,
// the rig's flare holster holds the flares; 2: the flashlight clip's place, the rig hangs it). Read from the handler's
// copy of the rig's answer (RSQFF_Handler.menuRigPocket / menuRigClip, refreshed twice a second in play).
class OptionMenuItemRSQFFRigSlider : OptionMenuItemSlider
{
	int mWhich;
	OptionMenuItemRSQFFRigSlider Init(String label, Name command, double min, double max, double step, int showval, int which)
	{
		Super.Init(label, command, min, max, step, showval);
		mWhich = which;
		return self;
	}
	override bool IsGrayed()
	{
		if (Super.IsGrayed()) return true;
		let h = RSQFF_Handler(RSQFF_CvKeep.Handler("RSQFF_Handler"));
		if (!h) return false;
		return mWhich == 1 ? h.menuRigPocket : (mWhich == 2 ? h.menuRigClip : false);
	}
}
