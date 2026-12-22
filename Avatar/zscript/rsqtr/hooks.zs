// THE REST OF THE SERIES, FOUND BY NAME.
//
// Nothing here links against another mod: a class name looked up at run time is
// null when that mod is absent, and the hook simply never fires.
//
//   RS_ShieldSawQ  2026-12-14 (owner: "the ShieldSaw must NOT occupy a Tactical Rig holster slot; the
//                  quick equip/put-away button is enough"): the saw takes NO holster. SawSlot is -1
//                  for everyone, so it can never be mounted (it could be assigned to the off shoulder
//                  from 2026-11-27): ShieldHolster, "rig.claim", "rig.locked" and "rig.lockable" never
//                  name it, and a mount saved by an older build is dropped on load (rig.zs
//                  RestoreLoadout). Shoulder for Shield (rsqtr_yield_shield) is read by nothing.
//
// Other mods can ask the rig what it holds, through RSQTR_RigService:
//   GetInt("rig.region", "", hand)          region the hand is in, or -1
//   GetInt("pouch.at", "", hand, 0, pawn)   1 the hand is in the ammo pouch, 0 not, -1 no pouch (BD22 VR's reloads)
//   GetInt("nade.at", "", hand, 0, pawn)    1 the hand is at the grenade spot, 0 not, -1 no grenade spot (BD22 VR's
//                                           under-barrel launchers load a grenade of the player's kind from it)
//   GetInt("rig.busy", "", hand, 0, pawn)   1 while the hand is in a holster,
//                                           holds an RSQ Melee door, the cigarette or the Zippo
// The hands are known on the console player's own machine only, so both answers are
// for that player (a pawn passed as objectArg that is someone else's gets 0 / -1).
//   GetInt("rig.drawtic", "", 0, 0, pawn)   level.maptime of that player's last draw from
//                                           a holster this map, or -1 (RSQ_Score's Quick Draw)
//   GetString("rig.drawn", "", 0, 0, pawn)  the weapon class that draw brought up, or ""
//   GetInt("rig.holster", "<weapon class>", 0, 0, pawn)  the region that gun is holstered in, or -1 (RSQ Whip's
//                                           whip: 11, its own holster, while that is on and it is not in a hand)
//   GetString("rig.regionname", "", region)              that region's name ("Left hip" ...)
// (RSQ Wheel badges a holstered gun's card with where it hangs.)
//   GetDouble("region.x" / ".y" / ".z", "", region, 0, pawn)  that place's centre, world coordinates (1e9: unknown)
// And the rig asks a pack's own grenade of a Service named RSQTR_NadeService (rig.zs NadeService): "nade.weapon",
// "nade.ammo".
// rig.drawtic, rig.drawn and rig.holster are synced play state (the draw is a network event), so they answer for any
// player, not only the console player. More requests are answered below (rig.locked, rig.regionname, ...): each is
// described where it is answered.
class RSQTR_Hooks play
{
	// (2026-11-27: nothing claims a place any more. It was the ShieldSaw's shoulder while its shield hung there, left to
	// the ShieldSaw's own Use; the grip there is handled by the Rig now, rig.zs Press.)
	static bool Claimed(PlayerPawn pmo, int r)
	{
		return false;
	}

	// THE HOLSTER THE SHIELDSAW MAY BE MOUNTED ON (owner 2026-11-27: "CAN BE ASSIGNED BUT ONLY TO OFFHAND SHOULDER"): the
	// off shoulder gun holster -- the left shoulder (4) for a right-handed player, the right (5) left-handed, as the
	// ShieldSaw follows handedness (the engine's vr_control_scheme) -- while RSQ
	// ShieldSaw is loaded, this player carries the saw, and Shoulder for Shield is on. -1: none. By name only.
	// 2026-12-14 (owner): the ShieldSaw takes no holster: never a slot (the rest is kept, read by nothing)
	static int SawSlot(PlayerPawn pmo) { return -1; }     // (2026-12-21: the code it guarded is gone; "rig.lockable" still asks)

	// THE SHIELDSAW'S HOLSTER (owner 2026-11-07 10:31; 2026-11-27: "we can optionally mount it on the offhand shoulder.
	// when doing so, it takes the left shoulder slot"): while the saw is MOUNTED (assigned from RSQ Wheel's holster
	// assignment screen, rig.zs sawMount), the off shoulder gun holster is the ShieldSaw's. No gun goes in it by hand or by
	// the Wheel, whether the saw hangs there, is in the hand or is thrown; a gun that had it loses it (rig.zs ShieldTick).
	// Clear on the assignment screen gives it back. -1: none. It followed the ShieldSaw's own "Take It From: Shoulder"
	// setting (ssq_mount_spot 0) until 2026-11-27; that setting is gone.
	// 2026-12-21: always -1 since 2026-12-14 (SawSlot); it was SawSlot while rig.sawMount was set. SawState, which answered
	// the grip at that shoulder, went with the code that could never run.
	static int ShieldHolster(PlayerPawn pmo) { return -1; }
}

// THE MIRROR'S API (2026-12-14, owner's notes 4, 9, 13: the Tutorial's mirror "keeps appearing and disappearing" and
// "must stay until the room's task is done"). The mirror (mirror.zs) is local: it is the console player's, on his own
// machine. One show, held steadily until one hide:
//   GetInt("mirror.show", "<PLACE>", holdTics, 0, pawn)  play scope, acts at once. holdTics -1: UNTIL HIDDEN (no timer;
//                         a later show of any kind only changes the lit place, never restarts or blinks it; a tic with
//                         the rig not live does not drop it; it stands where it first stood and is not moved when you
//                         turn away, only after you walk 3 m from it for a second). 0: the old 10 s Show On My Body.
//                         >0: that many tics (a later timed show only ever lengthens it). Returns 1 taken, 0 not (another
//                         player's pawn, an unknown place, or a timed show while the rig is not live). <PLACE>: MOUTH,
//                         LSH, RSH, CHEST, BELT, LHIP, RHIP, OFF, MAIN, BOTH (what is lit on the copy).
//   GetInt("mirror.hide", "", 0, 0, pawn)                ends a held or timed show at once. Returns 1.
//   GetInt("mirror.up", "", 0, 0, pawn)                  2 held, 1 a timed show is up, 0 none.
//   GetInt("mirror.at", "", 0, 0, thing)                 your copy stands on that thing, facing you, wherever you walk;
//                         null: the mirror is placed in front of you again, as ever. Returns 1.
//   The menu's ui route is unchanged for existing callers: GetIntUI / GetStringUI("mirror.show", "<PLACE>") with intArg 0
//   is the old 10 s event "rsqtr_mirrorshow:<PLACE>"; intArg -1 (or tics) gives "rsqtr_mirrorshow:<PLACE>:-1";
//   GetStringUI("mirror.hide") gives "rsqtr_mirrorhide". Send the event with EventHandler.SendNetworkEvent.
// Pawn: the asker's player (null = the console player). Settings still apply: Mirror (rsqtr_mirror) Off does not stop a
// show (a show stands "whatever Mirror says", as Show On My Body always did); Tactical Rig off, or death, keeps it from
// being drawn, and a held show comes back when the rig is on again.
class RSQTR_RigService : Service
{
	// ONE ANSWER (2026-12-22): beside RSQ Tactical Rig or RSQ Avatar this copy stands down (rig.zs Outranked), and whoever
	// asked it by name -- they ask for any service whose name contains this one's -- gets the loaded rig's answer.
	private static clearscope Service Loaded()
	{
		let r = RSQTR_Rig(RSQTR_CvKeep.Handler("RSQTR_Rig"));
		if (!r || r.outrank != 2) return null;
		let it = ServiceIterator.Find(/*keep*/"RSQTR_RigService");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == /*keep*/'RSQTR_RigService') return s;
		return null;
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let ld = Loaded();
		if (ld) return ld.GetInt(request, stringArg, intArg, doubleArg, objectArg, nameArg);
		let rig = RSQTR_Rig.Get();
		if (!rig) return -1;
		int h = intArg & 1;
		let who = PlayerPawn(objectArg);
		bool local = !who || (who.player && who.player == players[consoleplayer]);
		if (request == "rig.region") return local ? rig.HoverRegion(h) : -1;
		// THE MIRROR, SHOWN UNTIL HIDDEN (2026-12-14; the API is described above the class, THE MIRROR'S API). The mirror
		// is this machine's own (local, as the rings): a pawn that is not the console player's is answered 0 and changes
		// nothing, so a play-scope caller that runs on every machine may simply ask for its player.
		// (2026-12-14) "mirror.at", objectArg a thing: your copy stands on it, facing you, until asked with no thing
		if (request == "mirror.at")
		{
			let mr = RSQTR_Mirror(EventHandler.Find("RSQTR_Mirror"));
			if (!mr) return 0;
			mr.FixAt(Actor(objectArg));
			return 1;
		}
		if (request == "mirror.show" || request == "mirror.hide" || request == "mirror.up")
		{
			if (!local) return 0;
			if (!rig.ghost) rig.ghost = new("RSQTR_Ghost");
			let g = rig.ghost;
			let mp = players[consoleplayer];
			if (request == "mirror.hide") { g.HideMirror(mp); return 1; }
			if (request == "mirror.up") return g.litHold ? 2 : (g.MirrorLit() ? 1 : 0);
			return g.ShowMirror(RSQTR_Ghost.PlaceIndex(stringArg), intArg, mp) ? 1 : 0;
		}
		// THE FLARES' ONE HOME (owner 11-11 15:19, rig.zs FlareHome): 1 this player's flares live in the flare holster and RSQ
		// FnF's chest pocket is off, 0 FnF's pocket is their home. objectArg: the pawn.
		if (request == "flare.home")
		{
			let pm = who ? who : players[consoleplayer].mo;
			return (pm && RSQTR_Rig.FlareHome(pm.player)) ? 1 : 0;
		}
		// THE AMMO POUCH (11-03): 1 that hand is in the pouch, 0 it is not, -1 no pouch (Ammo Pouch off, no BD22 VR, the rig
		// off or out of VR, or another player's pawn: the hands are known here only) -- Brutal Doom 22 VR's reloads ask it
		if (request == "pouch.at")
		{
			if (!local) return -1;
			let pm = who ? who : players[consoleplayer].mo;
			return rig.PouchAt(pm, h);
		}
		// THE GRENADE SPOT FOR AN UNDER-BARREL LAUNCHER (2026-11-17, owner: "we grab grenade, alt fire cycle to the one we want
		// ... and we load it into the launcher"): 1 that hand is at the grenade spot, 0 it is not, -1 no grenade spot (off, no
		// hand grenade, the rig off or out of VR, another player's pawn) -- BD22 VR Reloaded's launcher loading asks it (its
		// rsr/rsr_m203.zs), as its reloads ask "pouch.at"
		if (request == "nade.at")
		{
			if (!local) return -1;
			let pm = who ? who : players[consoleplayer].mo;
			return rig.NadeAt(pm, h);
		}
		// the last holster draw of that hand (intArg 0 main, 1 off), for a scorer's Quick Draw
		if (request == "rig.drawtic")
		{
			int n = who ? who.PlayerNumber() : -1;
			return (n >= 0 && n < MAXPLAYERS && rig.drawTic[n * 2 + h] > 0) ? rig.drawTic[n * 2 + h] - 1 : -1;
		}
		if (request == "rig.busy")
		{
			if (!local) return 0;
			if (rig.HandBusy(h)) return 1;
			// THE MAIN HAND AT THE CIGARETTE POCKET (owner 11-11 15:19: "i cant get to the cigarettes") is the pocket's, as a
			// hand in a holster is the rig's: no other mod's grab (RSQ Distance Grab) arms there
			let cpm = who ? who : players[consoleplayer].mo;
			if (h == 0 && cpm && RSQTR_Cig.AtPocket(cpm)) return 1;
			let cig = RSQTR_Cig.Get();
			// the cigarette in the main hand; the off hand the whole time the cigarette is out (the Zippo is there or on
			// its way: cig.zs rule B)
			if (cig && ((h == 0 && cig.phase[consoleplayer] == RSQTR_Cig.PH_HAND)
				|| (h == 1 && cig.phase[consoleplayer] != RSQTR_Cig.PH_NONE))) return 1;
			// a hand lifting a door (RSQ Melee's door lift since 2026-12-12, Distance Grab's before; asked by name)
			let dit = RSQTR_Lookup.Find("RSQML_DoorService");
			Service ds;
			while (ds = dit.Next()) if (ds.GetInt("door.holding", "", h, 0, null) >= 0) return 1;
			return 0;
		}
		// HOLSTER ASSIGNMENT (rig.zs lockCls): the holster this gun is assigned to, or -1; and whether gun holster intArg takes a lock
		// THE SHIELDSAW (owner 2026-11-27: "CAN BE ASSIGNED BUT ONLY TO OFFHAND SHOULDER"): asked for "SSQ_ShieldSaw",
		// "rig.locked" is the shoulder it is mounted on (-1 not mounted) and "rig.lockable" is 1 only for the off shoulder
		// (hooks.zs SawSlot). RSQ ShieldSaw and RSQ Wheel ask both by name.
		// "rig.assign" (2026-12-14, RSQ Controls' Tutorial, owner 15:49: "lets have the target test holster be one of the
		// shoulders"): stringArg a gun class is assigned to gun holster intArg (-1: the main hand's shoulder), as a hand puts it
		// there the first time (rig.zs Assign). Returns the holster it is assigned to now, -1 none (the holster web off)
		if (request == "rig.assign")
		{
			int n = who ? who.PlayerNumber() : consoleplayer;
			if (n < 0 || n >= MAXPLAYERS || !playeringame[n] || stringArg == "") return -1;
			int r = intArg >= 0 ? intArg : (RSQTR_Body.LeftHanded() ? 4 : 5);
			rig.Assign(n, stringArg, r, false);
			return rig.LockedTo(n, stringArg);
		}
		// "ghost.home" (2026-12-15, RSQ Controls' Tutorial, owner 02:58): the holster the ghost's holster, draw and off draw
		// show: intArg a gun holster, -1 the main hand's shoulder, -2 back to their own rule. Returns the holster, -1 none
		if (request == "ghost.home")
		{
			if (!rig.ghost) rig.ghost = new("RSQTR_Ghost");
			int r = intArg == -1 ? (RSQTR_Body.LeftHanded() ? 4 : 5) : intArg;
			rig.ghost.homeR1 = (r >= 0 && r < RSQTR_Region.N) ? r + 1 : 0;
			return rig.ghost.homeR1 - 1;
		}
		// "rig.clear" (2026-12-15, RSQ Controls' Tutorial, owner 03:19: "just reset the inventory between rooms"): every gun
		// holster of this player is empty and unassigned again (lockCls, lastPut, lastPair), as a fresh rig. The ShieldSaw's
		// mount and the saber spots are not touched. Returns how many holsters held or owned something
		if (request == "rig.clear")
		{
			int n = who ? who.PlayerNumber() : consoleplayer;
			if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return -1;
			int c = 0;
			for (int r = 0; r < RSQTR_Region.N; r++)
			{
				if (!RSQTR_Rig.IsGunRegion(r)) continue;
				int k = n * RSQTR_Region.N + r;
				if (rig.lockCls[k] != "" || rig.lastPut[k] != "") c++;
				rig.lockCls[k] = ""; rig.lastPut[k] = ""; rig.lastPair[k] = false;
			}
			return c;
		}
		if (request == "rig.locked")
		{
			int n = who ? who.PlayerNumber() : consoleplayer;
			if (stringArg ~== "SSQ_ShieldSaw") return RSQTR_Hooks.ShieldHolster(who ? who : players[consoleplayer].mo);
			return rig.LockedTo(n, stringArg);
		}
		if (request == "rig.lockable")
		{
			int n = who ? who.PlayerNumber() : consoleplayer;
			if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return 0;
			if (stringArg ~== "SSQ_ShieldSaw") return (intArg >= 0 && intArg == RSQTR_Hooks.SawSlot(players[n].mo)) ? 1 : 0;
			return (RSQTR_Rig.LockOn(players[n]) && RSQTR_Rig.IsGunRegion(intArg)) ? 1 : 0;
		}
		// THE HOLSTER WEB (RSQ Wheel, 11-07): the active holster profile (1..4, its ring colour)
		if (request == "rig.profile")
		{
			int n = who ? who.PlayerNumber() : consoleplayer;
			if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return 1;
			return clamp(RSQTR_Rig.Opt("rsqtr_profile_active", players[n], 1), 1, 4);
		}
		if (request == "rig.holster")
		{
			int n = who ? who.PlayerNumber() : consoleplayer;
			if (n < 0 || n >= MAXPLAYERS || stringArg == "") return -1;
			// the whip lives in its own holster while that is on (rig.zs WhipApply)
			if (stringArg ~== RSQTR_Rig.WHIP_CLASS && playeringame[n] && players[n].mo && RSQTR_Rig.WhipHolsterOn(players[n]))
				return (!RSQTR_Rig.WhipOf(players[n].mo) || RSQTR_Rig.WhipInHand(players[n].mo)) ? -1 : RSQTR_Region.WHIP;
			// (bugfix 2026-11-27: what the body really holds, not the raw record -- the Wheel listed a holster whose gun was gone;
			// a card asking with BD22 VR's off-hand copy name is read as its gun)
			if (!playeringame[n] || !players[n].mo) return -1;
			String want = RSQTR_Rig.MainOf(stringArg);
			for (int r = 0; r < RSQTR_Region.N; r++)
				if (rig.Content(players[n].mo, r) ~== want) return r;
			return -1;
		}
		return -1;
	}

	// RSQ FnF'S FLASHLIGHT CLIP, BESIDE THE FLARE HOLSTER (owner 11-11 15:19, rig.zs RSQTR_Region.TORCH_F): "torch.x" / ".y" /
	// ".z", the clip's centre in map units for the pawn in objectArg, while the rig is on for that player; 1e9 otherwise (FnF
	// then hangs it at its own place). FnF keeps the grab and its radius.
	// "torch.y.last" / "torch.z.last" (performance, 2026-11-27): the y / z of the place the last "torch.x" worked out, for an
	// asker that wants the whole point and asks them straight after its "torch.x", with nothing run between (FnF's geo.zs
	// RigTorch). FnF asked "torch.y" and "torch.z", and each worked TorchAt out again: the same place three times, several
	// times a tic. TorchAt worked out twice in a row is the same place (its Settings cache is filled by the first and only
	// read by the second; the rest only reads the pawn, the body and cvars), so these are exactly what "torch.y" / ".z"
	// would answer then. Asked for another pawn or tic than the last "torch.x", after that "torch.x" answered 1e9, or after
	// "torch.z.last" has handed it out, they work the place out afresh, exactly as "torch.y" / ".z".
	private Vector3 torchLast;
	private int torchLastWho, torchLastTic;
	private bool torchLastOk;
	override double GetDouble(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let ld = Loaded();
		if (ld) return ld.GetDouble(request, stringArg, intArg, doubleArg, objectArg, nameArg);
		String req = request;
		if (req == "torch.y.last" || req == "torch.z.last")
		{
			bool zl = req == "torch.z.last";
			let lp = PlayerPawn(objectArg);
			if (torchLastOk && lp && lp.player && torchLastTic == level.maptime && lp.PlayerNumber() == torchLastWho && players[torchLastWho].mo == lp)
			{
				if (zl) torchLastOk = false;
				return zl ? torchLast.z : torchLast.y;
			}
			torchLastOk = false;
			req = zl ? "torch.z" : "torch.y";
		}
		// A PLACE'S CENTRE (2026-11-13, Selaco VR draws its own grenade at the grenade spot): "region.x" / ".y" / ".z" for
		// place intArg (RSQTR_Region), world coordinates, that player (objectArg); 1e9 when the rig cannot say
		if (req == "region.x" || req == "region.y" || req == "region.z")
		{
			torchLastOk = false;      // another ask between: "torch.y.last" / ".z.last" work the place out afresh
			let rg = RSQTR_Rig.Get();
			let pw = PlayerPawn(objectArg);
			if (!rg || !pw || !pw.player || intArg < 0 || intArg >= RSQTR_Region.N || !RSQTR_Rig.Flag("rsqtr_on", pw.player, true)) return 1e9;
			Vector3 at = rg.RegionAt(pw, intArg);
			return req == "region.x" ? at.x : req == "region.y" ? at.y : at.z;
		}
		if (req != "torch.x" && req != "torch.y" && req != "torch.z") return 1e9;
		bool keep = req == "torch.x";
		if (keep) torchLastOk = false;
		let rig = RSQTR_Rig.Get();
		let pm = PlayerPawn(objectArg);
		if (!rig || !pm || !pm.player || !RSQTR_Rig.Flag("rsqtr_on", pm.player, true)) return 1e9;
		Vector3 at = rig.TorchAt(pm);
		if (keep)
		{
			torchLast = at;
			torchLastWho = pm.PlayerNumber();
			torchLastTic = level.maptime;
			torchLastOk = players[torchLastWho].mo == pm;
		}
		return req == "torch.x" ? at.x : req == "torch.y" ? at.y : at.z;
	}

	// HOW TO PLAY (2026-11-27, design/HOWTOPLAY_BUILD.md), asked from the menu (ui) by the series' shared How To Play page:
	//   GetIntUI("ghost.demo", "<move>")     1 the ghost hand can show that move now (ghost.zs DEMO_NAMES: holster, draw,
	//                                        offdraw, nade, cig, mouth, recenter, saber, offsaber, whip, flare, keyring,
	//                                        watch, pulse, shield), else 0: the rig off, dead, out of VR, not in a game, the
	//                                        place not there (no saber, no whip holster ...), or no hand mesh for a move with
	//                                        no ring
	//   GetStringUI("ghost.demo", "<move>")  the network event that plays it once ("" when it cannot)
	//   GetIntUI / GetStringUI("mirror.show", "<place>")  the same for Show On My Body: the mirror stands up for 10 s with
	//                                        that place lit (MOUTH, LSH, RSH, CHEST, BELT, LHIP, RHIP, OFF, MAIN, BOTH);
	//                                        intArg -1 holds it until "mirror.hide" (THE MIRROR'S API, above the class)
	// Answered from what the rig cached on its last tic (ghost.zs Avail); ui code reads it and never calls play code.
	// (2026-12-14) intArg on "mirror.show" is the hold: 0 (what every existing caller passes) the old 10 s, -1 until
	// "mirror.hide", more than 0 that many tics. "mirror.hide": GetIntUI 1, GetStringUI the event that hides it.
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let ld = Loaded();
		if (ld) return ld.GetIntUI(request, stringArg, intArg, doubleArg, objectArg, nameArg);
		if (request == "ghost.demo") return RSQTR_Ghost.CanDemo(stringArg) ? 1 : 0;
		if (request == "mirror.show") return (intArg < 0 ? RSQTR_Ghost.CanHold(stringArg) : RSQTR_Ghost.CanLight(stringArg)) ? 1 : 0;
		if (request == "mirror.hide") return RSQTR_Rig(RSQTR_CvKeep.Handler("RSQTR_Rig")) ? 1 : 0;
		return 0;
	}

	override String GetStringUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let ld = Loaded();
		if (ld) return ld.GetStringUI(request, stringArg, intArg, doubleArg, objectArg, nameArg);
		if (request == "ghost.demo") return RSQTR_Ghost.CanDemo(stringArg) ? "rsqtr_ghostdemo:" .. stringArg.MakeLower() : "";
		if (request == "mirror.show")
		{
			if (!(intArg < 0 ? RSQTR_Ghost.CanHold(stringArg) : RSQTR_Ghost.CanLight(stringArg))) return "";
			String ev = "rsqtr_mirrorshow:" .. stringArg.MakeUpper();
			return intArg == 0 ? ev : ev .. String.Format(":%d", intArg);
		}
		if (request == "mirror.hide") return RSQTR_Rig(RSQTR_CvKeep.Handler("RSQTR_Rig")) ? "rsqtr_mirrorhide" : "";
		return "";
	}

	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let ld = Loaded();
		if (ld) return ld.GetString(request, stringArg, intArg, doubleArg, objectArg, nameArg);
		if (request == "rig.regionname") return (intArg >= 0 && intArg < RSQTR_Region.N) ? RSQTR_Region.NAMES[intArg] : "";
		// THE HOLSTER WEB (11-07): the gun gun holster intArg is assigned to ("" none)
		if (request == "rig.owner")
		{
			let rg = RSQTR_Rig.Get();
			let pw = PlayerPawn(objectArg);
			int n = pw ? pw.PlayerNumber() : consoleplayer;
			if (!rg || n < 0 || n >= MAXPLAYERS || intArg < 0 || intArg >= RSQTR_Region.N) return "";
			return rg.lockCls[n * RSQTR_Region.N + intArg];
		}
		// THE HOLSTER WEB (11-07 10:31): the item another mod holds gun holster intArg with ("SSQ_ShieldSaw": the shoulder
		// RSQ ShieldSaw's saw is mounted on, ShieldHolster; 2026-11-27), "" none
		if (request == "rig.claim")
		{
			let pw = PlayerPawn(objectArg);
			if (!pw) pw = players[consoleplayer].mo;
			return (intArg >= 0 && intArg == RSQTR_Hooks.ShieldHolster(pw)) ? "SSQ_ShieldSaw" : "";
		}
		// THE HOLSTER WEB'S MIRROR VIEW (RSQ Wheel's "Web View: Mirror", 11-07 10:32): this mirror (mirror.zs) drawn small
		// on the web's panel. stringArg "cx cy cz yaw tilt top bottom" (the panel's middle, its turn, and where on it, up
		// from its middle, the highest and the lowest gun holster go); intArg 1 show (every tic it is wanted), 0 hide.
		// Answers "back x y z s x y z s ..." (how far behind the panel's middle the mirror reaches, then every place's spot in
		// the copy by place index, s 1 when the copy shows that place's item), or "" when the mirror cannot be shown.
		if (request == "mirror.web")
		{
			let mh = RSQTR_Mirror(RSQTR_CvKeep.Handler("RSQTR_Mirror"));
			if (!mh) return "";
			return mh.WebShow(stringArg, intArg != 0);
		}
		let rig = RSQTR_Rig.Get();
		let who = PlayerPawn(objectArg);
		if (!rig || !who || request != "rig.drawn") return "";
		int n = who.PlayerNumber();
		return (n >= 0 && n < MAXPLAYERS) ? rig.drawClass[n * 2 + (intArg & 1)] : "";
	}
}

// RSQ SLOWMO'S DOWN (owner 11-06, design/NEAR_DEATH.md 4): getting up (REVIVE) puts one cigarette back in the pocket, up to
// its normal carry (Pack Size, rsqtr_cig_count, plus Gun Bonsai VR's Chain Smoker), while Cigarettes is on. SlowMo tells
// every service named "...RSQDownJoin" by name (its down.zs Tell); nothing links.
class RSQTR_RSQDownJoin : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request != "down.revive" || RSQTR_Rig.StandDown()) return 0;
		let pmo = PlayerPawn(objectArg);
		if (!pmo || !pmo.player) return 0;
		let p = pmo.player;
		let dc = RSQTR_CvKeep.Find("rsqsm_debug");     // RSQ SlowMo's debug log
		bool msg = dc && dc.GetBool();
		if (!RSQTR_Rig.Flag("rsqtr_cig", p, false))
		{
			if (msg) Console.Printf("RSQ Tactical Rig: REVIVE: Cigarettes is off, no cigarette");
			return 0;
		}
		int cap = RSQTR_Rig.Opt("rsqtr_cig_count", p, 3) + max(RSQTR_Rig.Gb(p, 'ChainSmoker'), 0);
		int had = RSQTR_Cig.Packs(pmo);
		if (had < cap) pmo.SetInventory("RSQTR_CigPack", had + 1);
		if (msg) Console.Printf("RSQ Tactical Rig: REVIVE: cigarettes %d -> %d (carry %d)", had, RSQTR_Cig.Packs(pmo), cap);
		return 1;
	}
}
