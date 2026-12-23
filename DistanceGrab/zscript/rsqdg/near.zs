// THE GRIP, UP CLOSE (the owner, 10-29). What a grip does with a hand that is touching
// something, and while it does it it comes first -- before the engine's two-hand steadying, before
// the distance reach -- so the grip press is EATEN (InputProcess returns true) whenever one of them
// takes it. A hand in a Tactical Rig holster is the rig's: holsters come before all of this.
//
//   (SWAP HANDS was here until 11-01: controllers together + grip is exactly QuestZDoom's own two-hand
//   latch on PCVR, which takes the press first, so it never worked in the owner's headset. Removed on his
//   order: the Tactical Rig moves a gun between hands -- holster with one, draw with the other.)
//   WALK-UP GRAB the grip with the palm within rsqdg_near_m of a thing takes it straight into the
//                hand: a pickup is used (as a caught pull is, rsqdg_catch_takes), a barrel or corpse
//                is carried until the grip is let go (a barrel moving: thrown; anything else: set down). A hand on a door face is RSQ Melee's door
//                lift's (moved there 2026-12-12; asked by name, MeleeDoor): we leave that press alone.
//   GRIP TAKES A CARRY (owner 11-07) the grip squeezed while the hand carries a thing the palm caught makes
//                it the grip's, as a walk-up grab: held until the grip is let go (a barrel moving: thrown; only a barrel is ever
//                thrown, owner 2026-12-14, hold.zs Throwable: anything else is set down).
//   (HEADLOCK, the off hand's grip on a living monster, moved to RSQ Melee on 2026-11-01: its headlock.zs.
//                ONE MOD DECIDES each off-grip press: Melee takes it when a holdable monster is nearer the palm
//                than anything this grab would take and this hand is not already ours. We ask Melee
//                ("headlock.claim", RSQML_Service) and stand down for that press; Melee asks us how near our
//                nearest is ("near.dist", RSQDG_ThrowService). A monster thrown out of the Headlock comes back
//                here to fly (throw.zs, "headlock.throw").)
//
// THE GRIP KEYS are read raw, as the rig reads them: QuestZDoom sends the off-hand grip as
// KEY_PAD_RTHUMB (443), or KEY_PAD_DPAD_UP (436) while the main grip is held as a shift; the main
// grip is KEY_PAD_LTRIGGER (446) only when vr_secondary_button_mappings is off. Both are cvars.
//
// NETPLAY: the hand poses exist only on the camera player's machine, so that machine decides and
// sends one network event per press; the act is applied from it. In a netgame the target is found
// again from the pawn's synced fields on each machine -- single player is the target here.
class RSQDG_Near : EventHandler
{
	// ---- synced (NetworkProcess) ----------------------------------------------------------
	bool gripDown[MAXPLAYERS * 2];
	bool owns[MAXPLAYERS * 2];          // this hand's held object was taken by the walk-up grip

	// ---- local (console player): read by InputProcess --------------------------------------
	transient bool ready[2];
	// this hand carries a thing the grip does not own (a pulled carry the palm caught): a grip ALREADY closed takes it
	// over (UiTick, owner 2026-11-22)
	transient bool carryFree[2];
	private transient ui bool eaten[2];
	private transient ui bool lateEat[2];   // eaten by UiTick after the engine saw the press: the engine sees the let-go too
	private transient ui bool keyState[2];
	private transient ui Array<int> keysMain, keysOff;
	private transient ui String keysMainFrom, keysOffFrom;

	static RSQDG_Near Get() { return RSQDG_Near(RSQDG_CvKeep.Handler("RSQDG_Near")); }

	// The grab asks these.
	static bool IsGripDown(int h)
	{
		let n = Get();
		return n && (h == 0 || h == 1) && n.gripDown[consoleplayer * 2 + h];
	}
	static bool OwnsHand(PlayerInfo p, int h)
	{
		let n = Get();
		if (!n || !p || !p.mo || (h != 0 && h != 1)) return false;
		return n.owns[p.mo.PlayerNumber() * 2 + h];
	}

	// A PULLED THING CAUGHT WITH THE GRIP HELD IS THE GRIP'S (owner 2026-11-22: "distance grabbing barrels they seem like
	// they come to my hand and are ready to be thrown but they just fly off in a given direction, if i set them down and
	// then pick them up i can throw much better"). The grip takes a carry over only on its PRESS (NetworkProcess), and a
	// grip squeezed before or during the pull had pressed long before the catch, onto an empty hand: the barrel arrived
	// in a hand whose grip was closed on it, yet the grip did not own it, its let-go did nothing, and the carry was the
	// palm's -- let go the moment the wrist left the palm-out pose in the wind-up, along the wind-up. Called by the
	// flight's catch (flight.zs Catch): a grip already down owns it from the catch, exactly as a walk-up grab.
	static void TakeOnCatch(PlayerInfo p, int h)
	{
		let n = Get();
		if (!n || !p || !p.mo || (h != 0 && h != 1)) return;
		int k = p.mo.PlayerNumber() * 2 + h;
		if (k < 0 || k >= MAXPLAYERS * 2 || !n.gripDown[k] || n.owns[k]) return;
		n.owns[k] = true;
		if (RSQDG_Reach.Flag("rsqdg_debug", p, false))
			Console.Printf("[RSQDG] t%d hand %d: caught with the grip held -- the grip holds it, as a walk-up", level.maptime, h);
	}

	// ---- the switches --------------------------------------------------------------------
	static bool On(Name n, PlayerInfo p, bool d) { return RSQDG_Reach.Flag(n, p, d); }

	// ---- input ----------------------------------------------------------------------------
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		let me = players[consoleplayer];
		Refresh("rsqdg_keys_main", "446", me, keysMain, keysMainFrom);
		Refresh("rsqdg_keys_off", "443 436", me, keysOff, keysOffFrom);
		bool down = e.Type == InputEvent.Type_KeyDown;
		for (int h = 0; h < 2; h++)
		{
			bool mine = h == 0 ? keysMain.Find(e.KeyScan) < keysMain.Size() : keysOff.Find(e.KeyScan) < keysOff.Size();
			if (!mine) continue;
			if (keyState[h] == down) return eaten[h];
			keyState[h] = down;
			if (down)
			{
				lateEat[h] = false;
				eaten[h] = ready[h];
				if (eaten[h]) EventHandler.SendNetworkEvent("rsqdg_ngrip", h, 1);
				return eaten[h];
			}
			bool was = eaten[h], late = lateEat[h];
			eaten[h] = false;
			lateEat[h] = false;
			if (was) EventHandler.SendNetworkEvent("rsqdg_ngrip", h, 0);
			return was && !late;
		}
		return false;
	}

	// A GRIP ALREADY CLOSED WHEN THE CARRY ARRIVES (owner 2026-11-22, the pulled barrel: TakeOnCatch says why). The grip
	// is read only on its press, so a grip squeezed during the pull -- with nothing yet to take, so not ours, and left
	// to the engine -- never took the barrel that then landed in that hand. Now a grip still held while the hand carries
	// a thing the grip does not own presses for us: the grip owns it from here, exactly as a walk-up grab, and letting the
	// grip go throws it (a barrel) or sets it down. The engine saw that press, so it sees the let-go too (lateEat).
	override void UiTick()
	{
		for (int h = 0; h < 2; h++)
		{
			// 2026-12-12 code read: A MENU EATS THE LET-GO. While a menu is open the key events go to it, never to
			// InputProcess, so a grip let go there was never seen: keyState stayed down, the grip kept the carry (and
			// the palm's let-go skips a grip-owned hand), and the next squeeze returned early -- the carry stuck to the
			// hand. So a grip held when a menu opens counts as let go, as the key-up branch would: a grip that is still
			// held when the menu closes only needs squeezing again.
			if (keyState[h] && menuactive != Menu.Off)
			{
				bool was = eaten[h];
				keyState[h] = false;
				eaten[h] = false;
				lateEat[h] = false;
				if (was) EventHandler.SendNetworkEvent("rsqdg_ngrip", h, 0);
				continue;
			}
			if (!keyState[h] || eaten[h] || !carryFree[h]) continue;
			eaten[h] = true;
			lateEat[h] = true;
			EventHandler.SendNetworkEvent("rsqdg_ngrip", h, 1);
		}
	}

	private ui void Refresh(Name cvn, String def, PlayerInfo me, out Array<int> keys, out String from)
	{
		let cv = RSQDG_CvKeep.Get(cvn, me);
		String s = cv ? cv.GetString() : def;
		if (s == from) return;
		from = s;
		keys.Clear();
		Array<String> w;
		s.Split(w, " ", TOK_SKIPEMPTY);
		for (int i = 0; i < w.Size(); i++) keys.Push(w[i].ToInt());
	}

	// ---- what a hand could do right now ------------------------------------------------------
	static bool RigBusy(PlayerPawn pmo, int h)
	{
		let rit = RSQDG_Lookup.Find("RSQTR_RigService");
		Service rs;
		while (rs = rit.Next())
			if (rs.GetInt("rig.region", "", h, 0, pmo) >= 0) return true;
		return false;
	}

	// The nearest thing the palm is touching: a pickup, barrel or corpse the grab's table allows (a living
	// monster is RSQ Melee's Headlock now, never ours), and its distance in map units (-1 none).
	static Actor FindNear(PlayerPawn pmo, PlayerInfo p, int h)
	{
		Actor a; double d;
		[a, d] = FindNearDist(pmo, p, h);
		return a;
	}
	static Actor, double FindNearDist(PlayerPawn pmo, PlayerInfo p, int h)
	{
		if (!On("rsqdg_near", p, true)) return null, -1;
		Vector3 hp = RSQDG_Reach.Palm(pmo, h);
		double nearU = RSQDG_Reach.MetresToUnits(RSQDG_Reach.Num("rsqdg_near_m", p, 0.30));
		let pol = RSQDG_Policy.Get();
		let fl = RSQDG_Flight.Get();
		let hold = RSQDG_Hold.Get();
		Actor best = null;
		double bestD = 1e9;
		// THE SWEEP IS THE REACH, NOT A BLOCKMAP CELL. checkradius is a half-extent, not a
		// diameter: the constructor keeps it as checkpoint.Z (p_maputl.cpp:1084) and the box is
		// setBox(x, y, that) (:1142), so 128 was a 256-unit box -- a 2x2 to 3x3 walk of 128-unit
		// cells, per hand, per tic, to find things 10.2 units away. nearU is enough on its own,
		// because an actor is linked into EVERY cell its radius touches and not just its centre
		// cell (p_maputl.cpp:518-529, "[RH] Link into every block this actor touches") and the test
		// below subtracts the radius -- so anything whose cylinder comes within nearU of the palm
		// already shares a cell with the box, whatever its radius, up to a Spider Mastermind
		// corpse. The + 8 is slack against the rounding in a diagonal corner and costs one cell at
		// most. checkh is left at 128: it is not the box, only the height the portal groups are
		// collected over (checkz + checkh, :1083).
		// ONE SEARCH (aim.zs): the shared list when it was made this tic, else this small walk of its own
		let aimG = RSQDG_Aim.Get();
		bool shared = aimG && aimG.GatherHave(pmo);
		BlockThingsIterator it = shared ? null : BlockThingsIterator.CreateFromPos(hp.x, hp.y, hp.z, 128, nearU + 8, false);
		int gi = 0;
		while (true)
		{
			Actor a;
			if (shared) { if (gi >= aimG.gAll.Size()) break; a = aimG.gAll[gi++]; }
			else { if (!it.Next()) break; a = it.thing; }
			if (!a || a == pmo || a.player) continue;
			// TURNED AWAY BEFORE THE DISTANCE (performance, 2026-11-27): this walk runs per hand every tic. A living monster
			// was skipped below anyway, and RSQDG_Policy.Decide refuses NOINTERACTION, MISSILE and INVISIBLE things before it
			// reads anything else; each of these ends in `continue` without touching best or bestD, so the same thing wins.
			if (a.bNOINTERACTION || a.bMISSILE || a.bINVISIBLE || (a.bISMONSTER && a.Health > 0)) continue;
			// the room distance from the palm to the thing's cylinder
			Vector2 dxy = a.Pos.xy - hp.xy;
			double hz = max(0.0, dxy.Length() - a.Radius);
			double vz = 0;
			if (hp.z < a.Pos.z) vz = a.Pos.z - hp.z;
			else if (hp.z > a.Pos.z + a.Height) vz = hp.z - (a.Pos.z + a.Height);
			double d = sqrt(hz * hz + (vz * RSQDG_Reach.PIXELSTRETCH) ** 2);
			if (d > nearU || d >= bestD) continue;
			if ((fl && fl.IsFlying(a)) || (hold && hold.IsHeld(a))) continue;
			if (a.bISMONSTER && a.Health > 0) continue;
			if (!pol || pol.Decide(a, pmo, p) == null) continue;
			best = a;
			bestD = d;
		}
		return best, best ? bestD : -1;
	}

	// FOR RSQ MELEE'S HEADLOCK ("near.dist", throw.zs RSQDG_ThrowService): -2 while this hand is ours already
	// (its grip pressed for us, carrying, on a door, in a rig holster), else how near the palm our nearest
	// walk-up thing is in map units, -1 none.
	static double NearDist(PlayerPawn pmo, int h)
	{
		if (!pmo || !pmo.player || (h != 0 && h != 1)) return -1;
		let p = pmo.player;
		let n = Get();
		if (n && n.gripDown[pmo.PlayerNumber() * 2 + h]) return -2;
		if (!On("rsqdg_on", p, true) || RigBusy(pmo, h)) return -2;
		let hold = RSQDG_Hold.Get();
		if (hold && hold.HandIsFull(h)) return -2;
		if (MeleeDoor(h)) return -2;   // RSQ Melee's door lift has this hand (2026-12-12: the door left Distance Grab)
		Actor a; double d;
		[a, d] = FindNearDist(pmo, p, h);
		return d;
	}

	// RSQ Melee's door lift has this hand: on a door face with its grip taking doors, or holding a door (asked by name,
	// RSQML_DoorService; false without Melee). The door lift was ours until 2026-12-12 (owner: "door lift moves to RSQ
	// Melee"); a hand on a door face still does not walk-up grab, and its grip press is the door's.
	static bool MeleeDoor(int h)
	{
		let it = RSQDG_Lookup.Find("RSQML_DoorService");
		Service s;
		while (s = it.Next())
			if (s.GetInt("door.touching", "", h) == 1 || s.GetInt("door.holding", "", h) == 1) return true;
		return false;
	}

	// RSQ Melee's Headlock takes this hand's press now (asked by name; 0 without Melee)
	static bool MeleeClaims(PlayerPawn pmo, int h)
	{
		if (h != 1) return false;
		let it = RSQDG_Lookup.Find("RSQML_Service");
		Service s = it.Next();
		return s && s.GetInt("headlock.claim", "", h, 0, pmo) == 1;
	}

	// ---- the local loop ----------------------------------------------------------------------
	void DgTick()
	{
		// (the hold handler found once, not once per player slot: the same handler every time, performance 2026-11-27)
		let holdAll = RSQDG_Hold.Get();
		if (afterLoad)
		{
			afterLoad = false;
			for (int i = 0; i < MAXPLAYERS * 2; i++) { gripDown[i] = false; owns[i] = false; }
		}
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			// a held object the hold let go of (a break, a death) is no longer ours
			for (int h = 0; h < 2; h++)
				if (owns[n * 2 + h] && (!holdAll || n != consoleplayer || !holdAll.HandIsFull(h))) owns[n * 2 + h] = false;
		}
		let p = players[consoleplayer];
		ready[0] = false; ready[1] = false;
		carryFree[0] = false; carryFree[1] = false;
		if (!p || !p.mo || p.mo.health <= 0 || !On("rsqdg_on", p, true)) return;
		let pmo = p.mo;
		let hold = RSQDG_Hold.Get();
		bool two = RSQDG_Reach.TwoHanding(p);
		for (int h = 0; h < 2; h++)
		{
			int k = consoleplayer * 2 + h;
			bool full = hold && hold.HandIsFull(h);
			if (!full && !gripDown[k])
			{
				// an empty hand with no grip held: is there anything to take? The cheap answers first, the other mods last
				// (nearly every tic there is nothing, and none of them is asked)
				// TWO-HANDING (reach.zs TwoHanding): the off grip is steadying the gun, not reaching for
				// what is next to it. A grip already held, or a hand already carrying, keeps what it has.
				if (two) continue;
				// THE OFF GRIP HOLDS RSQ SHIELDSAW'S SAW (2026-12-14: hold the grip, let go mid-swing to throw): with the saw in
				// the off hand a squeeze there is the saw's, never a walk-up grab (by class name: no link to ShieldSaw)
				if (h == 1 && p.OffhandWeapon)
				{
					String own = p.OffhandWeapon.GetClassName();
					if (own.MakeLower().IndexOf("ssq_") == 0) continue;
				}
				if (!FindNear(pmo, p, h)) continue;
				// holsters first; a hand on a door is RSQ Melee's door lift's (2026-12-12); a press RSQ Melee's Headlock takes
				// is not ours (one mod decides; see the header)
				ready[h] = !RigBusy(pmo, h) && !MeleeDoor(h) && !MeleeClaims(pmo, h);
				continue;
			}
			if (RigBusy(pmo, h)) continue;     // holsters first
			// a pulled carry the palm caught: the grip takes it over (owner 11-07)
			carryFree[h] = full && !owns[k];
			ready[h] = gripDown[k] || carryFree[h];
		}
	}

	// 2026-12-12 code read: A LOAD STARTS WITH EVERY GRIP OPEN. gripDown/owns come back from the save, but the key state
	// (ui, transient) starts released, so a carry saved mid-grip could only be let go by a second squeeze and release.
	// Not owned by the grip, it is a carry the palm holds, as a pulled one the grip never took. Noticed as the old door.zs did
	// notices a load: OnRegister runs after the synced fields are read back, and a level handler gets no WorldLoaded
	// on a load, so a new level clears the mark and a load is handled on its first tic (WorldTick).
	private transient bool afterLoad;
	override void OnRegister() { afterLoad = true; }
	void DgLoaded(WorldEvent e) { afterLoad = false; }

	// ---- the act (every machine) -----------------------------------------------------------
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name != "rsqdg_ngrip") return;
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let p = players[n];
		let pmo = p.mo;
		int h = e.Args[0];
		if (!pmo || (h != 0 && h != 1)) return;
		int k = n * 2 + h;
		bool down = e.Args[1] != 0;
		// 2026-12-12 code read (netplay): RSQDG_Hold's slots are the console player's, so another player's grip must not
		// take into or throw out of them (and every machine would disagree on whose carry it was). No netplay on QZD 17.3.
		if (n != consoleplayer) return;
		let hold = RSQDG_Hold.Get();
		if (!down)
		{
			gripDown[k] = false;
			if (owns[k] && hold && hold.HandIsFull(h)) hold.Release(h, p);
			owns[k] = false;
			return;
		}
		gripDown[k] = true;
		if (pmo.health <= 0) return;
		// A CARRY THE PALM CAUGHT IS TAKEN OVER BY THE GRIP (owner 2026-11-07): squeeze while a pulled thing is in
		// this hand and the grip owns it, exactly as a walk-up grab: the palm no longer matters (grab.zs skips a
		// hand we own), and letting the grip go throws a barrel at the hand's speed or, gently or anything else, sets it down.
		if (hold && hold.HandIsFull(h))
		{
			if (!owns[k] && RSQDG_Reach.Flag("rsqdg_debug", p, false))
				Console.Printf("[RSQDG] t%d hand %d: the grip takes over the carry", level.maptime, h);
			owns[k] = true;
			return;
		}
		if (n == consoleplayer && MeleeDoor(h)) return;   // RSQ Melee's door lift takes the grip (2026-12-12)
		let a = FindNear(pmo, p, h);
		if (!a) return;
		let feel = RSQDG_Feel.Get();
		let inv = Inventory(a);
		if (inv && On("rsqdg_catch_takes", p, true))
		{
			double heft = RSQDG_Mass.Heft(a);
			// through the flight's TakeInto, as a caught pull: a gun the walk-up grip takes goes to THIS hand
			// (the first pass only did that for the distance catch, so an off-hand walk-up grab of a gun went
			// to the main hand by the pickup's own auto-switch)
			let fl = RSQDG_Flight.Get();
			bool took = false;
			if (fl) took = fl.TakeInto(h, inv, pmo, p, true);   // true: a walk-up (its console line says "left where it is")
			else { Actor res; [took, res] = inv.CallTryPickup(pmo); }
			if (took) { if (feel) feel.OnCatch(h, null, p, true, heft); return; }
			// AMMO / HEALTH / ARMOR FULL (owner 2026-11-12): what you cannot use is not carried off either; the word over it
			String fw = fl ? fl.RefusedWord() : "";
			// A FULL GUN WALKED UP TO IS LEFT WHERE IT IS TOO (2026-11-16, owner: "Fix the behaviour"; untested on the rig). Until
			// then a gun you own with its ammo full was carried off by the walk-up grip (the 11-12 rule: "keeps today's rule")
			// while a pulled one is left at your feet with AMMO FULL over it. Now both say AMMO FULL and leave it.
			// (a pack's own refusal -- 10 axes, "pickup.first" -- is left too)
			if (fw == "AMMO FULL" || fw == "HEALTH FULL" || fw == "ARMOR FULL" || (fl && fl.RefusedByPack()))
			{
				fl.SayFull(h, a, p, pmo, fw);
				if (On("rsqdg_trace", p, false)) Console.Printf("[RSQDG] walk-up hand %d: %s -- %s, left where it is", h, a.GetClassName(), fw);
				return;
			}
		}
		if (hold && hold.Take(h, a, p))
		{
			owns[k] = true;
			if (feel) feel.OnCatch(h, a, p, false, RSQDG_Mass.Heft(a));
		}
	}

	// (The HEADLOCK -- StartCollar, EndCollar, TickCollars, the throw and the release-on-load -- moved to RSQ
	// Melee's headlock.zs on 2026-11-01. The flight of a monster it throws is still ours: throw.zs "headlock.throw".)
}
