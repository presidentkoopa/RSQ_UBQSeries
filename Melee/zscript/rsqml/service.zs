// RSQML_Service -- what RSQ Melee answers any mod that asks by name (no compile dependency):
//     let it = RSQML_Lookup.Find("RSQML_Service"); Service s = it.Next();
// With RSQ Melee absent there is no such service and nothing to read.
//
//   GetInt "loaded"           1
//   GetInt "punch.glove"      objectArg = a damage inflictor: 1 when it is one of the boxing gloves (a punch), else 0
//   (11-09) every "punch.*" below but punch.glove also answers for an RSQ_GloveFist, the blow of any other fist (Brutal
//   Doom's fists, BD22 VR's free off fist, Doom's Fist, an empty hand: gloves.zs FistInflictor), with the same record
//   GetInt "punch.kind"       the glove's last punch: 0 jab, 1 hook, 2 uppercut; -1 not a glove
//   GetInt "punch.body"       1 landed below the chest            GetInt "punch.counter"  1 into an attack wind-up
//   GetInt "punch.chain"    One-Two: alternating hits in a row
//   GetInt "punch.hand"       0 main, 1 off
//   GetInt "punch.height"     where the glove met it, permille of the body's height from its feet (Headshot)
//   GetInt "punch.kinds"      this player's punches inside 1 s, oldest first, digits kind + 1 (jab, jab, hook = 112)
//   GetInt "punch.run"        Dempsey: alternating hooks in a row, this one included (0 not a hook)
//   GetDouble "punch.power"   0..1 between Punch Min Speed and Punch Full Speed; -1 not a glove
//   GetDouble "punch.speed"   the swing's average, m/s; -1 not a glove
//   GetInt "guard"            objectArg = the pawn: tics the Guard has been up (0 down)
//   GetInt "headlock.claim"   objectArg = the pawn: 1 while the off-hand grip press is the Headlock's (Distance Grab
//                             stands down for it); 0 not
//   GetInt "headlock.holding" objectArg = a monster: 1 while a Headlock holds it
//   GetInt "returned.by"      objectArg = a missile: which hand sent it back at its shooter: 0 a punch (Hadouken, a punched
//                             bullet), 3 a plain swat (aside; since 2026-11-27 any fist's, it was the open palm's); -1 not one of ours (RSQ Score, 11-03)
//   GetInt "launch.age"       objectArg = a monster, intArg = a player number: tics since that player's uppercut launched
//                             it, while it is still off the floor; -1 not (RSQ Score's Air Combo, launch.zs)
//   GetInt "launch.mark"      (play; 2026-12-24, the owner: "fix it") objectArg = a monster, intArg = a player number: a
//                             FRIEND of that player has knocked it into the air FOR him (RSQ Companion's uppercut). It is
//                             written down as that player's launch, exactly as his own uppercut is (RSQML_Launched.Mark),
//                             so "launch.age" answers for it and RSQ Score's Air Combo pays him. 1 written, 0 no such
//                             monster or player. Nothing else of a launch is done here: the caller lifts it itself.
//   GetInt "autopunch"        objectArg = a monster, intArg = a player number, doubleArg = a damage share: that player's
//                             empty fist punches it now, full power, as a counter (1 done, 0 no empty fist; RSQ Grapple's
//                             Scorpion)
//   GetInt "returned.by" 3     (11-09) a plain swat knocked that missile ASIDE (not back at its shooter)
// THE 11-09 ANSWERS (RSQ Score's melee rows, design/SCORE_EXPANSION.md E). 0 MEANS NO, so an older Melee (which answers 0
// to any request it does not know) can never be read as a yes:
//   GetInt "guarded"          objectArg = a monster, intArg = a player number: tics + 1 since that player's Guard soaked
//                             a blow of its (within 3 s), 0 none (Rope-a-Dope)
//   GetInt "barrel.kicked"    objectArg = a barrel, intArg = a player number: tics + 1 since that player's uppercut kicked
//                             it (within 5 s), 0 none (Field Goal)
//   GetInt "headlock.by"      objectArg = a monster: player number + 1 of the Headlock holding it, 0 none (Meat Shield)
//   GetInt "headlock.shield"  objectArg = the pawn: 2 holding a monster as a Human Shield, 1 holding one (no shield),
//                             0 holding nothing (Human Shield)
//   GetInt "fear"             objectArg = the pawn: 1 while that player's F.E.A.R. window is open, 0 not (Red Mist)
// 2026-11-13 (owner: "GET THE MELEE INTO RSQ MELEE"), asked by BD22 VR Reloaded 2.0.4u and later:
//   GetInt/GetIntUI "owns"    stringArg "club": 1 while RSQ Melee does BD22 VR's butt strike and pistol whip (club.zs; its
//                             own then stand down); "punch": 1 while RSQ Melee does BD22 VR's VR punch. 0 otherwise.
//   GetInt "dizzy"            objectArg = a monster, intArg = tics: Heavy Hands' chicks and stars circle its head that long
//                             (sparks.zs RSQML_Spark.Dizzy); 1 done, 0 no monster. RSQ Grapple's kick stun (owner 2026-11-13).
// 2026-11-27 (owner: "i feel like melee should have throwing barrels, they have punching barrels and gun-butt-shove
// barrels and pistol-whip-to-launch-barrels??"), asked by RSQ Distance Grab as a carried barrel is thrown (its hold.zs):
//   GetInt "barrel.throw"     objectArg = the barrel, intArg = player number x 2 + hand (0 main, 1 off), doubleArg = the
//                             throw's direction packed as the shove packs its own (shove.zs: yaw in whole degrees x 1000
//                             + pitch + 90), stringArg "" or "painted", and " v=<u/tic>" the throw's speed (a hand
//                             throw follows the arm, ONE STANDARD THROW). With Barrel Launch on and the thing a barrel
//                             (gloves.zs IsBarrel) it is launched as a punched one is (barrelfly.zs Launch): to the
//                             monster that hand's trigger has painted, else along that direction. 1 launched (the barrel
//                             actor is gone: the flying one took its place), 0 not (the asker throws it itself).
//                             "painted": launched only when that hand has painted a monster (the asker has a target of
//                             its own to use otherwise: Distance Grab's Barrel Lock-On).
// 2026-12-12 (owner: "Barrel throwing was never satisfying ... Our punch hook or uppercut never reliably launched a
// barrel. I'd love a new solution to this"): POINT AND THROW and ANY BLOW (barrelaim.zs RSQML_BarrelAim):
//   GetInt "barrel.point"     intArg = a player number: 1 while RSQ Melee throws that player's carried barrels by the
//                             trigger (Barrel Launch and Point And Throw Barrels on): RSQ Distance Grab then sets a let-go
//                             barrel down instead of throwing it and its Barrel Lock-On stands down (its hold.zs
//                             MeleePoints). 0 otherwise (and from an older Melee: Distance Grab throws as before).
//   GetInt "barrel.struck"    ANOTHER MOD'S BLOW MET A BARREL (the Whip's lash, BD22 VR's axe): objectArg = the barrel its
//                             own hit met (or null: the nearest one within Blow Reach of the point, below), intArg =
//                             player number x 2 + hand (0 main, 1 off), stringArg = what struck it ("whip lash", "axe")
//                             and, with no barrel given, " at=<x>,<y>,<z>" the striking point (map units; none: that
//                             hand), doubleArg = a reach in map units (0: Blow Reach). With Any Blow Launches Barrels on,
//                             the barrel flies to what that player looks at (the gaze ring), as a punched one does:
//                             1 launched (the barrel actor is gone: a flying one took its place), 0 not (the asker deals
//                             its own blow as before). One launch per hand per 8 tics.
// 2026-12-14 (owner: "melee needs to take over from bd22 and legendoompatch needs to be aware of it"; "fists are fists"),
// asked by BD22 VR Reloaded 3.0.5.4 and later (its rsq/fists.zs RSQ_Fists.TakeOver):
//   GetInt "fists"            1: Melee's hands are the fists. BD22 VR then takes Brutal Doom's fists (Melee_Attacks) from the
//                             inventory and the main hand's fist is Melee's glove (RSQ_Glove, "Melee Hands", slot 1); its
//                             LegenDoom mode carries the fists' legendary on both gloves and on its free off fist, and
//                             reads a glove's punch ("punch.hand") as a punch of that hand's fist. 0 from an older Melee.
// RSQ Gun Bonsai VR's glove upgrades read "punch.*" in ModifyDamageDealt (the glove is the inflictor there).
class RSQML_Service : Service
{
	// the moves RSQ Melee took over from BD22 VR Reloaded (club.zs): only while it runs them (that pack loaded and yielding)
	static clearscope int Owns(String what)
	{
		if (!RSQML_Club.On()) return 0;
		return (what ~== "club" || what ~== "punch") ? 1 : 0;
	}

	// THE MENU (MENU_PASS_BRIEF.md, owner 11-04): GetIntUI("menu.locked", <upgrade>) 1 while that Gun Bonsai VR upgrade is
	// not learned by the console player (the row then does nothing), 0 learned. Asked by the RSQMLGbOption rows only while
	// Gun Bonsai VR is loaded; read from RSQML_Sim's once-a-second cache (core.zs). Not in a game: 1.
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "owns") return Owns(stringArg);
		if (!(request ~== "menu.locked")) return 0;
		let sim = RSQML_Sim(StaticEventHandler.Find("RSQML_Sim"));
		if (!sim || !players[consoleplayer].mo) return 1;
		static const String F[] = { "Guard", "WallSplat", "GroundPound", "ClearOut", "HumanShield" };
		for (int i = 0; i < F.Size(); i++)
		{
			if (!(stringArg ~== F[i])) continue;
			// Start With Guard gives Guard at level 1 before it is learned: the Guard row then acts, so it is open
			if (i == 0 && sim.menuLv[0] >= 0 && RSQML.MV((rsqml_guard_start ? 1 : 0)) != 0) return 0;
			return sim.menuLv[i] < 0 ? 0 : (sim.menuLv[i] >= 1 ? 0 : 1);
		}
		return 0;
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request == "loaded") return 1;
		// "told.hold"   intArg a hand (0 main, 1 off), objectArg what RSQ Distance Grab's hand carries now (null: nothing).
		//               Said by Distance Grab when it changes (its hold.zs TellHeld); kept on RSQML_Sim (core.zs).
		if (request == "told.hold")
		{
			let tsim = RSQML_Sim.Get();
			if (tsim && (intArg == 0 || intArg == 1)) { tsim.toldThing[intArg] = Actor(objectArg); tsim.toldKnown[intArg] = true; }
			return 1;
		}
		// "tells.missile" -> 1: this mod hands RSQ ShieldSaw each missile as it spawns while ShieldSaw is awake
		// "ssq.awake"   intArg 1 RSQ ShieldSaw's shield is out (said at the change and once a second), 0 away
		//               (gloves.zs ONE EAR FOR THE SERIES)
		if (request == "tells.missile") return 1;
		if (request == "ssq.awake")
		{
			let gl = RSQML_Gloves(StaticEventHandler.Find("RSQML_Gloves"));
			if (gl) gl.ShieldAwake(intArg != 0);
			return 1;
		}
		// "told.grapple" intArg bits: 1 RSQ Grapple's hook is working, 2 in the air after its kick-off (this machine's
		//               player). Said by the Grapple when either changes and once a second (its core.zs TellMelee).
		if (request == "told.grapple")
		{
			let gsim = RSQML_Sim.Get();
			if (gsim) { gsim.toldGrapple = 1 + (intArg & 3); gsim.toldGrappleTic = gametic; }
			return 1;
		}
		// "told.wheel"  intArg 1 the ring of RSQ Wheel is open, 0 closed. Said by the Wheel when it changes and once a second
		//               (its wr_ring_open.zs tellOpen); kept on RSQML_Sim (core.zs THE RING, TOLD).
		if (request == "told.wheel")
		{
			let wsim = RSQML_Sim.Get();
			if (wsim) { wsim.toldWheel = intArg ? 2 : 1; wsim.toldWheelTic = gametic; }
			return 1;
		}
		// "pound.high"  objectArg a player's pawn -> the tic (level.maptime) of that player's last Ground Pound made in the air
		//               (twohand.zs Pound), -1 never
		if (request == "pound.high")
		{
			let pw = PlayerPawn(objectArg);
			let th = RSQML_TwoHand.Get();
			if (!pw || !pw.player || !th) return -1;
			int ht = th.highTic[pw.PlayerNumber()];
			return ht > 0 ? ht : -1;
		}
		if (request ~== "fists") return 1;
		if (request ~== "owns") return Owns(stringArg);
		if (request.Left(6) == "punch.")
		{
			let g = RSQ_Glove(objectArg);
			// "punch.glove" stays the GLOVES only: Gun Bonsai VR applies its glove upgrades on it (up_gloves.zs IsGlove),
			// and those are learned by the gloves alone
			if (request == "punch.glove") return g ? 1 : 0;
			if (g)
			{
				if (request == "punch.kind") return g.lastKind;
				if (request == "punch.body") return g.lastBody ? 1 : 0;
				if (request == "punch.counter") return g.lastCounter ? 1 : 0;
				if (request == "punch.chain") return g.lastChain;
				if (request == "punch.hand") return g.lastHand;
				if (request == "punch.kinds") return g.lastKinds;
				if (request == "punch.height") return g.lastHeight;
				if (request == "punch.run") return g.lastRun;
				return -1;
			}
			// any other fist's blow (11-09: Brutal Doom's fists, BD22 VR's free off fist, Doom's Fist, an empty hand):
			// its RSQ_GloveFist carries the same record (gloves.zs FistInflictor)
			let f = RSQ_GloveFist(objectArg);
			if (!f) return -1;
			if (request == "punch.kind") return f.lastKind;
			if (request == "punch.body") return f.lastBody ? 1 : 0;
			if (request == "punch.counter") return f.lastCounter ? 1 : 0;
			if (request == "punch.chain") return f.lastChain;
			if (request == "punch.hand") return f.lastHand;
			if (request == "punch.kinds") return f.lastKinds;
			if (request == "punch.height") return f.lastHeight;
			if (request == "punch.run") return f.lastRun;
			return -1;
		}
		// "autopunch": objectArg = a monster, intArg = a player number, doubleArg = the damage share: that player's empty fist
		// punches it now at full power, as a counter (RSQML_Gloves.AutoPunch). 1 done, 0 no empty fist. RSQ Grapple's
		// Scorpion asks it.
		if (request == "autopunch")
		{
			let v = Actor(objectArg);
			let gl = RSQML_Gloves.Get();
			if (!gl || !v || intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg]) return 0;
			return gl.AutoPunch(players[intArg].mo, v, doubleArg) ? 1 : 0;
		}
		// 2026-11-27 (owner: "i feel like melee should have throwing barrels"): a barrel thrown from the hand is launched
		// here, as a punched or shoved one is. A Service cannot answer with an actor, so this is the launch itself and
		// not a "who is painted" question. The direction is the shove's packing (shove.zs BarrelShove unpacks the same).
		if (request == "barrel.throw")
		{
			let b = Actor(objectArg);
			int pn = intArg >> 1, h = intArg & 1;
			if (!b || intArg < 0 || pn >= MAXPLAYERS || !playeringame[pn] || !players[pn].mo) return 0;
			if (RSQML.MV((rsqml_barrel_launch ? 1 : 0)) == 0 || !RSQML_Gloves.IsBarrel(b)) return 0;
			let pmo = players[pn].mo;
			if (pmo.health <= 0) return 0;
			// stringArg: "painted" and/or " v=<map units a tic>", the throw's own speed (ONE STANDARD THROW, 2026-12-07:
			// a hand-thrown barrel follows the arm; an asker without it gets the old fixed speed)
			if (stringArg.IndexOf("painted") >= 0 && !RSQML_Gloves.Painted(pmo, h)) return 0;
			double sp = 0;
			int vi = stringArg.IndexOf("v=");
			if (vi >= 0) sp = stringArg.Mid(vi + 2).ToDouble();
			int pk = int(doubleArg);
			double yaw = pk / 1000, pit = (pk % 1000) - 90;
			Vector3 d = (cos(yaw) * cos(pit), sin(yaw) * cos(pit), sin(pit));
			// "toward": a let-go under 2.2 m/s, thrown only when the arm went toward the painted monster (ONE STANDARD THROW)
			if (stringArg.IndexOf("toward") >= 0)
			{
				let pt = RSQML_Gloves.Painted(pmo, h);
				if (!pt || !RSQML_Throw.TowardMark(RSQML_Throw.MARK_MPS, d, pt.pos + (0, 0, pt.height * 0.5) - b.pos)) return 0;
			}
			return RSQML_FlyingBarrel.Launch(pmo, b, d, "throw", h, sp) ? 1 : 0;
		}
		if (request == "barrel.point")
		{
			if (intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg]) return 0;
			return RSQML_BarrelAim.PointOn() ? 1 : 0;
		}
		if (request == "barrel.struck")
		{
			int pn = intArg >> 1, h = intArg & 1;
			if (intArg < 0 || pn >= MAXPLAYERS || !playeringame[pn] || !players[pn].mo) return 0;
			let pmo = players[pn].mo;
			String what = stringArg;
			Vector3 at = (0, 0, 0);
			bool haveAt = false;
			int ai = stringArg.IndexOf(" at=");
			if (ai >= 0)
			{
				what = stringArg.Left(ai);
				Array<String> xyz;
				String rest = stringArg.Mid(ai + 4);
				rest.Split(xyz, ",");
				if (xyz.Size() >= 3) { at = (xyz[0].ToDouble(), xyz[1].ToDouble(), xyz[2].ToDouble()); haveAt = true; }
			}
			if (!haveAt)
			{
				bool ok;
				[at, ok] = RSQML_Hands.Pos(pmo, h);
				if (!ok) at = pmo.pos + (0, 0, pmo.height * 0.5);
			}
			return RSQML_BarrelAim.Struck(pmo, at, at, "mod: " .. what, h, Actor(objectArg), doubleArg) ? 1 : 0;
		}
		if (request == "dizzy")
		{
			let v = Actor(objectArg);
			if (!v || v.health <= 0 || intArg <= 0) return 0;
			RSQML_Spark.Dizzy(v, intArg);
			return 1;
		}
				if (request == "guard")
		{
			let a = Actor(objectArg);
			let gd = RSQML_Guard.Get();
			if (!a || !a.player || !gd) return 0;
			int pn = a.PlayerNumber();
			return (pn >= 0 && pn < MAXPLAYERS) ? gd.guardTics[pn] : 0;
		}
		if (request == "headlock.claim")
		{
			let hl = RSQML_Headlock.Get();
			return (hl && hl.ClaimNow(PlayerPawn(objectArg))) ? 1 : 0;
		}
		if (request == "launch.age") return RSQML_Launched.AgeFor(Actor(objectArg), intArg);
		if (request == "launch.mark")
		{
			let lm = Actor(objectArg);
			if (!lm || lm.health <= 0 || intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg] || !players[intArg].mo) return 0;
			RSQML_Launched.Mark(lm, players[intArg].mo);
			return 1;
		}
		if (request == "returned.by")
		{
			let gl = RSQML_Gloves.Get();
			let m = Actor(objectArg);
			return (gl && m) ? gl.ReturnedHow(m) : -1;
		}
		// ---- 11-09, RSQ Score's melee rows: 0 is always "no" ----
		if (request == "guarded")
		{
			let gd = RSQML_Guard.Get();
			int t = gd ? gd.GuardedAge(Actor(objectArg), intArg) : -1;
			return t >= 0 ? t + 1 : 0;
		}
		if (request == "barrel.kicked")
		{
			let gl = RSQML_Gloves.Get();
			int t = gl ? gl.KickedAge(Actor(objectArg), intArg) : -1;
			return t >= 0 ? t + 1 : 0;
		}
		if (request == "headlock.by")
		{
			let hl = RSQML_Headlock.Get();
			int n = hl ? hl.HolderOf(Actor(objectArg)) : -1;
			return n >= 0 ? n + 1 : 0;
		}
		if (request == "headlock.shield")
		{
			let pmo = PlayerPawn(objectArg);
			let hl = RSQML_Headlock.Get();
			if (!pmo || !hl || !pmo.player) return 0;
			int pn = pmo.PlayerNumber();
			if (!hl.HoldsAny(pn) || !hl.collar[pn] || hl.collar[pn].health <= 0) return 0;
			return RSQML_Headlock.ShieldOn(pmo) ? 2 : 1;
		}
		if (request == "fear")
		{
			let sh = RSQML_Shove.Get();
			return (sh && sh.FearOn(Actor(objectArg))) ? 1 : 0;
		}
		if (request == "headlock.holding")
		{
			let hl = RSQML_Headlock.Get();
			return (hl && hl.IsHolding(Actor(objectArg))) ? 1 : 0;
		}
		return 0;
	}

	override double GetDouble(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let g = RSQ_Glove(objectArg);
		let f = RSQ_GloveFist(objectArg);
		if (request == "punch.power") return g ? g.lastPower : (f ? f.lastPower : -1.0);
		if (request == "punch.speed") return g ? g.lastSpeed : (f ? f.lastSpeed : -1.0);
		return 0;
	}
}
