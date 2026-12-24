// THE GUN-BUTT SHOVE, THE SLOW-MO AFTER IT, THE F.E.A.R. EFFECT (RSQ Melee). Moved from RSQ Gestures on 2026-11-01
// (gestures.zs ShoveAct / ButtShove / Pulse / FEAR, the owner's #1 and #2 and his F.E.A.R. Effect).
//
// THE SWING IS READ HERE, not asked of RSQ Gestures (the owner's series rule: no mod requires another). The reader is
// Gestures' own punch-and-shove reader, copied for the main hand: a hand ring of the last RING tics of movement from
// the eyes (so walking is not a swing), a swing arms on a slow hand, counts once it has travelled ARM_M on
// consecutive tics at SWING_MPS on average, and is a shove when a GUN is in that hand (not fists, not a blade) and it
// drives forward (not drawn back, not swung down). Then the butt shove needs rsqml_shove_mps (3.0, was BD22 VR Reloaded's
// BUTT_SWING).
//
//   BUTT SHOVE   BD22 VR Reloaded's butt strike (the owner's mod; its zscript/rsvr/melee.zs, 2.0-b1m and 1.99x-lb-r7
//                agree), ported. Every number is theirs or Brutal Doom's, parsed, with the line:
//     swing  BUTT_SWING 3.6 m/s (melee.zs:168; BD22 VR now uses rsq_butt_speed, 2.4): the shove must average this (rsqml_shove_mps; theirs is measured at
//            the stock's tip, ours at the hand: there is no gun model to measure)
//     reach  BUTT_REACH 60 map units ahead along the way the swing moves, padded BUTT_PAD 12 (melee.zs:178-179: BD22's
//            own kick envelope, KickAttack Speed 30 x 2 tics + Radius 12); each body struck once per shove, and only
//            with a clear line from the hand (melee.zs Sweep / Clear)
//     blow   NONE since 2026-11-25 (owner: "gun butt shove isn't supposed to do damage it is supposed to knock back and
//            trigger context slow mo"): ShoveHit pushes and staggers. (It was BD22's KickAttack as plain damage, 14, and
//            62 under the Berserk: brutal22test6 Melee.dec:1727, :1841.)
//     knock  the engine's own damage kickback (inflictor = you, so straight away from you), PLUS what Brutal Doom's
//            monsters do on a Kick (their Pain.Kick: A_FaceTarget, ThrustThing(angle + 180, back), ThrustThingZ up/4).
//            A Brutal Doom monster is sent to that state (ShoveHit); a vanilla one gets the same numbers (KnockOf).
//     sound  the swing: Brutal Doom's Melee/SwingStrong (melee.zs:661), or stock Doom's skeleton/swing without it; a
//            hit: the owner's rsqml/buttshove (2026-11-16; until then Brutal Doom's Kick/flesh, or Doom's *fist)
//     wait   12 tics before the next (melee.zs:663 whooshWait)
//     alert  A_AlertMonsters(200) on a hit (KickAttack's XDeath)
//   STANDS DOWN when BD22 VR Reloaded is loaded (found by class name through a String at run time). Since 2026-11-13
//                (owner: "GET THE MELEE INTO RSQ MELEE") its guns' butt strike and pistol whip are RSQ Melee's own,
//                ported line for line into club.zs (measured on those guns' 3D models), and BD22 VR Reloaded 2.0.4u and
//                later stand theirs down. An older BD22 VR Reloaded (no RSVR_MeleeYield) keeps its own strike, and this
//                watches it for the slow-mo as before (WatchBDButt).
//   SLOW-MO      (on by default) a landed shove -- ours, or BD22 VR Reloaded's own with it loaded -- asks RSQ SlowMo for
//                a short pulse (rsm_pulse <ms> 35). Nothing hears it without SlowMo.
//   F.E.A.R.     while the slow motion that pulse started lasts, every shotgun hit of the shover's on a monster bleeds
//                twice (the hit's own blood again: SpawnBlood + TraceBleed), and a kill by it is RSQ Score's "F.E.A.R.
//                Effect" (Score pays it itself as the combo "shove > gun.shotgun@slow"; the old 200-point award it is still
//                sent is taken at 0). BLOOD MIST (11-09, owner: "kill monster, monster explodes into blood mist";
//                rsqml_fear_mist, on): that kill is made the monster's extreme death (its XDeath: Brutal Doom's gib burst)
//                and the body bursts into a cloud of blood mist (FearMist below).
//
// NETPLAY (QZD has none; do not make it worse): the swing is read on the machine with the hands and leaves as
// rsqml_buttshove (arg0 two hands, arg1 hundredths of m/s, arg2 yaw x 1000 + pitch + 90), applied to e.Player.
class RSQML_Shove : StaticEventHandler
{
	const RING = 9;           // tics of hand movement kept (~250 ms)
	const ARM_M = 0.15;       // metres of travel before a swing counts (SuperPunchOut's)
	const IN_MPS = 0.25;      // m/s that still counts as coming in
	const MAX_TICS = 14;      // longer than this is two motions
	const MAX_STALE = 3;      // tics a hand may repeat its last pose (a late frame) inside one swing
	const SWING_MPS = 2.0;    // a swing (Gestures' rsqg_punch_mps default); the butt shove then needs rsqml_shove_mps
	const REHIT = 6;          // tics before the hand arms again (Gestures' rsqg_punch_rehit default)
	const RISE = 0.5;         // the upward share that would make it an uppercut, not a forward drive (rsqg_punch_rise)
	const TOGETHER = 0.6;     // the other hand moving the same way at this share = two hands on the gun (rsqg_punch_together)

	const BUTT_REACH = 60.0;
	const BUTT_PAD = 12.0;
	const BUTT_WAIT = 12;
	const BUTT_ALERT = 200.0;
	const PULSE_DEPTH = 35;   // % world speed: RSQ Score's PULSE_DEPTH, which ShieldSaw's perfect block also asks

	// the hands (console player): ring of velocities, metres a second on the map's axes
	bool live[2];
	Vector3 prevRel[2];
	double rvx[18], rvy[18], rvz[18];
	int ringAt[2], ringN[2];
	// 2026-12-14 code read: the hand against the body (map units) last tic, and the console player's yaw steps of the last
	// second (RSQML_TurnGuard, core.zs: the snap-turn rule, Read)
	Vector3 prevBody[2];
	RSQML_TurnGuard turnG;
	// the main hand's swing
	bool pArmed;
	double pTravel;
	int pTics, pStale, lastSwing;
	Vector3 pDir;
	int lastButt;
	// BD22 VR Reloaded is loaded (ours stands down); its KickAttacks seen spawning, the last one fired by you, and the
	// last main-hand shove with its butt strike possible (gametics, 0 = none / used)
	bool bdq;
	bool clubOn;   // 2026-11-13: BD22 VR Reloaded hands its butt strike and pistol whip to RSQ Melee (club.zs RSQML_Club.On)
	Array<Actor> bdKicks;
	Array<int> bdKickAt;
	int bdKickTic, bdShoveTic;
	// F.E.A.R.: whose window is open (-1 none), until when at the latest, whether SlowMo has been seen slowing, the
	// monsters already paid for
	int fearPn, fearTill, fearFrom;
	bool fearSlow;
	Array<Actor> fearPaid;
	transient Service svcSlowMo, svcGrapple, svcWheel;
	transient RSQML_Sim simKept;
	int svcLook, quietTill;
	// the award's name low in the view
	String sayName;
	int sayTic;

	static RSQML_Shove Get() { return RSQML_Shove(StaticEventHandler.Find("RSQML_Shove")); }

	static clearscope double Num(Name n, double d) { let c = RSQML_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static clearscope int Opt(Name n, int d) { let c = RSQML_CvKeep.Find(n); return c ? c.GetInt() : d; }
	static int Dbg() { return RSQML.Debug(); }

	override void OnRegister() { bdq = BD22QLoaded(); clubOn = RSQML_Club.On(); fearPn = -1; }
	override void WorldLoaded(WorldEvent e)
	{
		bdq = BD22QLoaded(); clubOn = RSQML_Club.On(); fearPn = -1; fearPaid.Clear(); bdKicks.Clear(); bdKickAt.Clear(); bdKickTic = 0; bdShoveTic = 0;
		live[0] = false; live[1] = false; ringN[0] = 0; ringN[1] = 0; pArmed = false; Reset();
		lastButt = 0; lastSwing = 0; quietTill = 0; svcLook = 0;
	}
	override void WorldUnloaded(WorldEvent e) { fearPn = -1; fearPaid.Clear(); bdKicks.Clear(); bdKickAt.Clear(); }

	// BD22 VR Reloaded (the owner's Brutal Doom VR mod), by class name through a String: RSVR_MeleeHandler owns its butt
	// strike (melee.zs:20), RSQ_Hands is its off-hand fists (hands.zs:138). Both are in 2.0-b1m and 1.99x-lb-r7.
	// AND Brutal Doom itself (BrutalWeapon, every BD22 gun's base): the weapon sets (weaponsets/WoS_Reloaded,
	// GNRC_Reloaded) carry BD22 VR's hands under the same names but no butt strike, so with them this shove is the one
	// (owner 2026-11-13: BD keeps its melee standalone; with a weapon set RSQ Melee's shove works).
	static bool BD22QLoaded()
	{
		if (Object.FindClass("BrutalWeapon") == null) return false;
		static const String names[] = { "RSVR_MeleeHandler", "RSQ_Hands" };
		for (int i = 0; i < names.Size(); i++)
			if (Object.FindClass(names[i]) != null) return true;
		return false;
	}

	// the hand reader runs for the shove (Gun Butt Shove; with BD22 VR, only its slow-mo watch: Shove Slow Mo) AND for the
	// barrel launch, which has its own row (FINDINGS 2026-11-27 Melee F6: with BD22 VR, Shove Slow Mo off stopped the
	// barrel launch and Gun Butt Shove did not)
	bool Wanted() { return (bdq ? Opt("rsqml_shove_slowmo", 1) != 0 : Opt("rsqml_shove", 1) != 0) || (rsqml_barrel_launch ? 1 : 0) != 0; }

	void Reset() { pTravel = 0; pTics = 0; pStale = 0; pDir = (0, 0, 0); }

	PlayerPawn Me()
	{
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !playeringame[consoleplayer]) return null;
		let p = players[consoleplayer];
		return (p && p.mo && p.mo.health > 0) ? p.mo : null;
	}

	override void WorldTick()
	{
		if (Wanted()) Read();
		else if (live[0] || live[1]) { live[0] = false; live[1] = false; ringN[0] = 0; ringN[1] = 0; pArmed = false; Reset(); }
		if (bdq && !clubOn) WatchBDButt();
		if (fearPn >= 0) FearTick();
	}

	// ---- the hands ---------------------------------------------------------------------------------------------
	Vector3 VelAgo(int h, int ago)
	{
		int i = (ringAt[h] - ago + RING * 4) % RING;
		return (rvx[h * RING + i], rvy[h * RING + i], rvz[h * RING + i]);
	}

	void Read()
	{
		let pmo = Me();
		if (!pmo) { live[0] = false; live[1] = false; ringN[0] = 0; ringN[1] = 0; return; }
		// A SNAP TURN IS NOT A SHOVE (2026-12-12, rig: /home/claude/proof/snapfire; 2026-12-14 code read, owner: "snap turn
		// still fires melee attacks when snap-turning rapidly"). The hands are written per rendered frame, so a snap reaches
		// them a tic or more after the pawn's angle, and in a run of snaps several turns arrive in any order; the 12-12 rule
		// wiped the ring on each step and counted the arrivals (each step owed one, a tic the hand moved paid one, at most 3),
		// and a run broke the count. Now every tic's move is read with the turn taken out: RSQML_TurnGuard (core.zs) keeps the
		// yaw steps of the last second and answers the turn, if any, that explains the hand's move round the body; the
		// velocity is what is left. No count, no cap: a still hand reads ~0 whatever the run; a real shove is read as before.
		let tgs = RSQML_Hands.Turn(pmo);   // the hands record: the one yaw-step record this player's punches and shoves share (core.zs)
		if (tgs) turnG = tgs;
		else { if (!turnG) turnG = new('RSQML_TurnGuard'); turnG.Note(pmo.Angle); }
		Vector3 eye = RSQML_Hands.EyePos(pmo);
		double u = RSQML.UnitsPerMetre(), ps = RSQML.Stretch();
		for (int h = 0; h < 2; h++)
		{
			Vector3 hp; bool ok;
			[hp, ok] = RSQML_Hands.Pos(pmo, h);
			if (!ok) { live[h] = false; ringN[h] = 0; continue; }
			Vector3 d = hp - eye;
			Vector3 rel = (d.x, d.y, d.z * ps) / u;
			// the turn is found against the body (HandSync's Body: the pawn and viewz, the axis the hands turn round), not the
			// eye: the eye carries the headset's own height and place, which move on their own every tic
			Vector3 bodyNow = hp - RSQML_HandSync.Body(pmo);
			if (live[h])
			{
				Vector3 step = rel - prevRel[h];
				double ta = turnG.Fit(prevBody[h], bodyNow);
				if (ta != 0)
				{
					Vector3 turned = RSQML_TurnGuard.TurnBy(prevBody[h], ta) - prevBody[h];   // the turn's own move (flat: no z)
					Vector3 left = step - (turned.x, turned.y, 0) / u;
					if (left.Length() < step.Length()) step = left;
				}
				Vector3 v = step * TICRATE;
				int at = (ringAt[h] + 1) % RING;
				ringAt[h] = at;
				rvx[h * RING + at] = v.x; rvy[h * RING + at] = v.y; rvz[h * RING + at] = v.z;
				if (ringN[h] < RING) ringN[h]++;
			}
			prevRel[h] = rel;
			prevBody[h] = bodyNow;
			live[h] = true;
		}
		if (Quiet(pmo)) { pArmed = false; Reset(); return; }
		Swing(pmo);
	}

	// QUIET (Gestures' GE1): in an RSQ Grapple move (its "g2.mode" above 0: the fly-to, the spike, the ledge snap) or
	// air kick-chain ("g2.air" 1), or with RSQ Wheel's ring open, and RING tics after, nothing is a swing. Asked by name;
	// neither mod is touched. (2026-12-07: the Grapple 2.0 has no rope; "climbing", "swinging" and "reeling" answered -1.)
	bool Quiet(PlayerPawn pmo)
	{
		if (gametic >= svcLook)
		{
			if (!svcGrapple) svcGrapple = RSQML.Svc("RSQGR_Service");
			if (!svcWheel) svcWheel = RSQML.Svc("wr_RigService");
			svcLook = gametic + TICRATE;
		}
		// the ring: told by RSQ Wheel when it says so (core.zs THE RING, TOLD), asked by name otherwise
		bool ring;
		if (!simKept) simKept = RSQML_Sim.Get();      // found once: it lives as long as the game
		if (simKept && simKept.WheelTold()) ring = simKept.toldWheel == 2;
		else ring = svcWheel && svcWheel.GetInt("IsOpen", "", 0, 0, pmo) == 1;
		// the hook: told by RSQ Grapple for this machine's player when it says so (core.zs THE GRAPPLE, TOLD), asked otherwise
		bool hookBusy;
		if (simKept && simKept.GrappleTold() && pmo.player == players[consoleplayer]) hookBusy = ((simKept.toldGrapple - 1) & 3) != 0;
		else hookBusy = svcGrapple && (svcGrapple.GetInt("g2.mode", "", 0, 0, pmo) > 0 || svcGrapple.GetInt("g2.air", "", 0, 0, pmo) == 1);
		bool q = hookBusy || ring;
		if (q) quietTill = gametic + RING;
		return gametic < quietTill;
	}

	// THE SWING (Gestures' Punch1 for the main hand, the shove branch)
	void Swing(PlayerPawn pmo)
	{
		if (!live[0] || ringN[0] <= 0) { pArmed = false; Reset(); return; }
		Vector3 v = VelAgo(0, 0);
		// a tic that repeats the last pose exactly is a late frame, not a stop (the hand is written per rendered frame)
		if (v == (0, 0, 0) && pTics > 0 && pStale < MAX_STALE) { pStale++; return; }
		pStale = 0;
		double mps = v.Length();
		if (!pArmed)
		{
			if (gametic - lastSwing >= REHIT && mps < SWING_MPS * 0.6) pArmed = true;
			return;
		}
		if (mps >= IN_MPS && pTics < MAX_TICS) { pTravel += mps / TICRATE; pTics++; pDir += v / TICRATE; }
		else { Reset(); return; }
		if (pTravel < ARM_M) return;
		double avg = pTravel * TICRATE / pTics;
		if (avg < SWING_MPS) return;
		Vector3 swing = pDir;
		Vector3 un = v.Unit();
		pArmed = false; lastSwing = gametic; Reset();
		if (!GunIn(pmo)) return;
		// not a drive forward: drawn BACK (toward you, not rising) or swung DOWN (Brutal Doom VR's butt strike drives
		// forward too: melee.zs rsvr_butt_fwd)
		Vector2 face = (cos(pmo.Angle), sin(pmo.Angle));
		if (((un.xy dot face) < -0.3 && un.z <= RISE) || un.z < -RISE)
		{
			if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: not a shove, %.2f m/s: %s (t%d)", avg, un.z < -RISE ? "swung down" : "drawn back", level.maptime);
			return;
		}
		bool two = (pmo.player.WeaponState & WF_TWOHANDSTABILIZED) != 0
			|| (live[1] && ringN[1] > 0 && (VelAgo(1, 0) dot un) >= mps * TOGETHER);
		if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: shove%s, main hand, %.2f m/s, with %s (t%d)", two ? " (two hands)" : "", avg, pmo.player.ReadyWeapon.GetClassName(), level.maptime);
		ShoveAct(pmo, two, avg, swing);
	}

	// A GUN IN THE MAIN HAND: not fists (Brutal Doom's Melee_Attacks, Brutal Doom VR's RSQ_Hands, vanilla's Fist), not a
	// blade or anything else flagged melee (the gloves, the saber, BD22's axe and chainsaw).
	static bool GunIn(PlayerPawn pmo)
	{
		let w = pmo.player ? pmo.player.ReadyWeapon : null;
		if (!w) return false;
		Name cn = w.GetClassName();
		if (cn == 'Melee_Attacks' || cn == 'RSQ_Hands' || cn == 'Fist' || RSQML.BodyHand(w) != 0) return false;
		if (w.bMeleeWeapon || cn == 'DSweap' || cn == 'Chain_saw' || cn == 'RSQ_Off_BrutalAxe') return false;
		return true;
	}

	void ShoveAct(PlayerPawn pmo, bool two, double avg, Vector3 swing)
	{
		// A SHOVE INTO A BARREL LAUNCHES IT (owner 11-12 05:11; barrelfly.zs; with or without BD22 VR Reloaded, whose own butt
		// strike only hurts a barrel): asked for on every machine, the barrel found there (BarrelShove)
		// 2026-11-27 (owner: "throwing barrels is still all wrong"; finding F7): ONLY A SWING THAT IS A SHOVE launches one.
		// Until now this was sent for any swing the reader counted (0.15 m at SWING_MPS, 2.0), before the shove's own speed
		// test and wait, so a gun raised briskly near a barrel sent it flying. Now the swing must average rsqml_shove_mps
		// (3.0) and BUTT_WAIT tics must have passed since the last shove or launch; the launch starts that wait itself, as
		// this is still sent where the shove proper stands down (BD22 VR Reloaded loaded) and no shove would start it.
		double need = Num("rsqml_shove_mps", 3.0);
		bool fast = avg >= need;
		bool waited = lastButt <= 0 || gametic - lastButt >= BUTT_WAIT;
		if ((rsqml_barrel_launch ? 1 : 0) && fast && waited)
		{
			lastButt = gametic;
			Vector3 bd = (swing.x, swing.y, swing.z / RSQML.Stretch());
			if (bd.Length() < 0.0001) bd = (cos(pmo.Angle), sin(pmo.Angle), 0);
			bd = bd.Unit();
			int byaw = int(round(VectorAngle(bd.x, bd.y))) % 360;
			if (byaw < 0) byaw += 360;
			EventHandler.SendNetworkEvent("rsqml_barrelshove", 0, 0, byaw * 1000 + clamp(int(round(asin(clamp(bd.z, -1, 1)))), -90, 90) + 90);
		}
		if (bdq && clubOn)
		{
			// BD22 VR Reloaded's guns: their butt strike and pistol whip are RSQ Melee's club (club.zs), measured on the gun
			// model; this shove (read at the hand, for any gun) leaves them to it, so one swing is one blow
			if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: the shove leaves BD22 VR Reloaded's guns to RSQ Melee's butt strike and pistol whip (club.zs) (t%d)", level.maptime);
			return;
		}
		if (bdq)
		{
			// an older BD22 VR Reloaded is loaded: ours does nothing. Its own strike is watched for the slow-mo only.
			if (Opt("rsqml_shove_slowmo", 1) && BDButtPossible(pmo)) bdShoveTic = gametic;
			if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: butt shove stands down: BD22 VR Reloaded is loaded (t%d)", level.maptime);
			return;
		}
		if (!Opt("rsqml_shove", 1)) return;
		if (!fast)
		{
			if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: butt shove too slow, %.2f m/s of %.2f (t%d)", avg, need, level.maptime);
			return;
		}
		if (!waited) return;   // (tested at the top, before the barrel's launch started the wait again)
		lastButt = gametic;
		// the swing's direction in map units (the vertical back out of metres: / pixelstretch)
		Vector3 d = (swing.x, swing.y, swing.z / RSQML.Stretch());
		if (d.Length() < 0.0001) d = (cos(pmo.Angle), sin(pmo.Angle), 0);
		d = d.Unit();
		int yaw = int(round(VectorAngle(d.x, d.y))) % 360;
		if (yaw < 0) yaw += 360;
		int pit = clamp(int(round(asin(clamp(d.z, -1, 1)))), -90, 90) + 90;
		EventHandler.SendNetworkEvent("rsqml_buttshove", two ? 1 : 0, int(round(avg * 100)), yaw * 1000 + pit);
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name ~== "rsqml_buttshove") ButtShove(e);
		else if (e.Name ~== "rsqml_barrelshove") BarrelShove(e);
		else if (e.Name ~== "rsqml_fear") FearOpen(e.Player, e.Args[0]);
	}

	// the barrel the shove meets: the nearest one within BARREL_REACH of the gun hand and within 60 degrees of the shove
	// (2026-11-27, owner: "can triggers do targeting for barrel throwing or barrel punching": it flies to the monster the
	// gun hand's held trigger has painted, gloves.zs Painted(pmo, 0); with none, along the shove)
	const BARREL_REACH = 72.0;
	void BarrelShove(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let pmo = players[e.Player].mo;
		if (!pmo || pmo.health <= 0) return;
		double yaw = e.Args[2] / 1000, pit = (e.Args[2] % 1000) - 90;
		Vector3 d = (cos(yaw) * cos(pit), sin(yaw) * cos(pit), sin(pit));
		Vector3 a; bool ok;
		[a, ok] = RSQML_Hands.Pos(pmo, 0);
		if (!ok) a = (pmo.pos.x, pmo.pos.y, pmo.player.viewz);
		// 2026-12-12 (owner: "I'd love a new solution"; his pick: any blow launches a floor barrel, generous reach, at what
		// you look at): with Any Blow Launches Barrels on, the shove's path (the hand, then BUTT_REACH along the shove) is
		// the blow, and the barrel goes to the gaze ring (barrelaim.zs Struck). Off: the barrel it meets, as below.
		if (RSQML_BarrelAim.AnyBlowOn())
		{
			if (!RSQML_BarrelAim.Struck(pmo, a, a + d * BUTT_REACH, "gun-butt shove", 0) && Dbg() >= 1)
				Console.Printf("\c[Gold]rsqml: shove met no barrel within Blow Reach (t%d)", level.maptime);
			return;
		}
		Actor best = null; double bdist = BARREL_REACH;
		let it = BlockThingsIterator.CreateFromPos(a.x, a.y, a.z - BARREL_REACH, 2 * BARREL_REACH, BARREL_REACH, false);
		while (it.Next())
		{
			Actor t = it.thing;
			if (!t || t.health <= 0 || !RSQML_Gloves.IsBarrel(t)) continue;
			Vector3 to = t.pos + (0, 0, t.height * 0.5) - a;
			double dist = to.Length();
			if (dist >= bdist) continue;
			if (dist > t.radius + 8 && (to.xy.Length() < 0.01 || (to.xy.Unit() dot (d.xy.Length() > 0.01 ? d.xy.Unit() : (cos(pmo.angle), sin(pmo.angle)))) < 0.5)) continue;
			best = t; bdist = dist;
		}
		if (best) RSQML_FlyingBarrel.Launch(pmo, best, d, "gun-butt shove", 0);
		else if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: shove met no barrel within %.0f units (t%d)", BARREL_REACH, level.maptime);
	}

	void ButtShove(ConsoleEvent e)
	{
		if (bdq || e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let pmo = players[e.Player].mo;
		if (!pmo || pmo.health <= 0) return;
		double yaw = e.Args[2] / 1000, pit = (e.Args[2] % 1000) - 90;
		Vector3 d = (cos(yaw) * cos(pit), sin(yaw) * cos(pit), sin(pit));
		// the hand (QuestZDoom writes it for the local player; anything else swings from the eyes)
		Vector3 a; bool ok;
		[a, ok] = RSQML_Hands.Pos(pmo, 0);
		if (!ok) a = (pmo.pos.x, pmo.pos.y, pmo.player.viewz);
		Vector3 b = a + d * BUTT_REACH;
		pmo.A_StartSound(RSQML.HasSound("Melee/SwingStrong") ? "Melee/SwingStrong" : "skeleton/swing", CHAN_WEAPON, CHANF_OVERLAP);

		// who is in the envelope: the segment hand -> reach, padded, checked every 4 units (melee.zs Sweep's steps)
		Vector3 c = (a + b) / 2;
		double r = BUTT_REACH / 2 + BUTT_PAD;
		int steps = int(BUTT_REACH / 4) + 1;
		Array<Actor> struck;
		let it = BlockThingsIterator.CreateFromPos(c.x, c.y, c.z - r, 2 * r, r, false);
		while (it.Next())
		{
			Actor t = it.thing;
			if (!t || t == pmo || t.player || !t.bSHOOTABLE || t.bFRIENDLY || t.bDORMANT || t.health <= 0) continue;
			if (struck.Find(t) != struck.Size()) continue;
			for (int i = 0; i <= steps; i++)
			{
				Vector3 q = a + (b - a) * (i / double(steps));
				if (!Touches(t, q, BUTT_PAD)) continue;
				Vector3 at = (t.pos.x, t.pos.y, clamp(q.z, t.pos.z + 1, t.pos.z + max(t.height - 1, 1)));
				if (Clear(pmo, a, at)) struck.Push(t);
				break;
			}
		}

		int dmg = 0;     // the shove lands no damage (ShoveHit; owner 2026-11-25)
		int landed = 0;
		for (int i = 0; i < struck.Size(); i++)
		{
			Actor t = struck[i];
			if (!t || t.health <= 0) continue;
			bool bdPain = t.FindStateByString("Pain.Kick", true) != null;
			// RSQ Score (11-03, its sheet S9 / C15): the blow lands as BD's kick; this names it the shove FIRST (a kill is
			// scored inside the blow), the one tool for the gun-butt shove, BD22 VR's butt strike and the pistol whip, so a
			// kill by it is no Boot and shove > gun has its own rows
			RSQML.Touch("shove", pmo, t);
			// the orange starburst where the stock met it (sparks.zs; owner 11-06)
			RSQML_Spark.Shove(RSQML_Spark.OnSkin(t, a));
			ShoveHit(pmo, t);     // no damage (owner 2026-11-25): knocked back and staggered
			landed++;
			if (t && !t.bDestroyed && t.health > 0) GunHand(pmo, t, e.Args[1] / 100.0);
			if (Dbg() >= 1)
				Console.Printf("\c[Gold]rsqml: butt shove hit %s for %d%s, health %d, vel %.1f %.1f %.1f (t%d)", t.GetClassName(), dmg,
					bdPain ? " (its own Pain.Kick knocks it)" : "", t ? t.health : 0, t ? t.vel.x : 0, t ? t.vel.y : 0, t ? t.vel.z : 0, level.maptime);
		}
		// A SWITCH OR A DOOR in the stock's way, when no body took the blow (owner, BUGS_1.0 item 13): worked as a Use press
		// on that line, the series' one rule (core.zs UseLineAlong), along the shove's own reach
		if (landed == 0 && RSQML.UseLineAlong(pmo, a, d, BUTT_REACH, "butt shove")) RSQ_Buzz.Start(pmo, 0, 0.6, 4);
		if (landed > 0)
		{
			// the owner's sound (2026-11-16, design/MELEE_SOUNDS.md): punch3 + thud, one file (was Brutal Doom's Kick/flesh,
			// or Doom's *fist without it)
			pmo.A_StartSound("rsqml/buttshove", CHAN_AUTO, CHANF_OVERLAP, 1.0);
			if (Dbg() >= 1) Console.Printf("RSQML sound t%d: buttshove", level.maptime);
			pmo.A_AlertMonsters(BUTT_ALERT);
			RSQ_Buzz.Start(pmo, 0, 0.6, 6);
			// SLOW-MO: from the shover's own machine only, so a netgame gets one event
			if (e.Player == consoleplayer) Pulse("our butt shove");
		}
		else if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: butt shove, %.2f m/s%s: nothing in reach (t%d)", e.Args[1] / 100.0, e.Args[0] ? " (two hands)" : "", level.maptime);
	}

	// SLOW-MO: RSQ SlowMo's own pulse door (its README "For other mods"); absent SlowMo hears nothing
	void Pulse(String why)
	{
		if (!Opt("rsqml_shove_slowmo", 1)) return;
		int ms = clamp(Opt("rsqml_shove_slowmo_ms", 1000), 30, 2000);
		EventHandler.SendNetworkEvent("rsm_pulse", ms, PULSE_DEPTH);
		// the F.E.A.R. window opens with it (synced: every machine keeps the same window)
		EventHandler.SendNetworkEvent("rsqml_fear", int(ceil(ms * TICRATE / 1000.0)) + FEAR_CAP);
		if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: rsm_pulse %d ms at %d%% after %s (t%d)", ms, PULSE_DEPTH, why, level.maptime);
	}

	// Brutal Doom's Pain.Kick numbers (brutal22test6 actors/Enemies), on the vanilla monster each one replaces:
	// ThrustThing(angle + 180, back) after A_FaceTarget and ThrustThingZ(up x 4, added; the engine divides by 4,
	// p_lnspec.cpp LS_ThrustThingZ). Pinkies, cacodemons, revenants, mancubi, arachnotrons, archviles, pain elementals
	// and the bosses have no thrust there; they get the engine's kickback only.
	static void KnockOf(Actor t, out double back, out double up)
	{
		back = 0; up = 0;
		if (RSQML.Descends(t, 'ZombieMan') || RSQML.Descends(t, 'ShotgunGuy')) { back = 10; up = 30 / 4.; }   // Zombiemen.dec RifleZombie, Sergeants.dec ShotgunGuy1
		else if (RSQML.Descends(t, 'DoomImp')) { back = 5; up = 20 / 4.; }                                     // Imps.dec Imp
		else if (RSQML.Descends(t, 'Spectre')) up = 30 / 4.;                                                    // Spectre.dec Spectro
		else if (RSQML.Descends(t, 'HellKnight')) up = 5 / 4.;                                                  // Knight.dec HellKnight2 (before the Baron: it inherits from it)
		else if (RSQML.Descends(t, 'ChaingunGuy') || RSQML.Descends(t, 'BaronOfHell') || RSQML.Descends(t, 'WolfensteinSS')) up = 15 / 4.;   // Comando.dec, Baron.dec, BWSS.dec
	}
	// THE SHOVE LANDS NO DAMAGE (owner 2026-11-25: "gun butt shove isn't supposed to do damage it is supposed to knock
	// back and trigger context slow mo so we can get the FEAR Effect score bonus"): a push away from you (heavier, less),
	// Brutal Doom's Pain.Kick numbers on top (Knock), and its Pain state as a stagger. The slow-mo pulse is the caller's.
	static void ShoveHit(PlayerPawn pmo, Actor t)
	{
		if (!t || t.health <= 0) return;
		t.Thrust(clamp(800.0 / max(t.Mass, 50), 1.0, 12.0), pmo.AngleTo(t));
		Knock(pmo, t);
		if (!t.bNOPAIN && !t.bBOSS)
		{
			// a Brutal Doom monster's own Pain.Kick when it has one (its A_FaceTarget and thrust: the knock KnockOf gives a
			// vanilla monster; FINDINGS 2026-11-27 Melee F5: it got the plain Pain and the base push only), else Pain
			State ps = t.FindStateByString("Pain.Kick", true);
			if (!ps) ps = t.FindState("Pain");
			if (ps) { t.target = pmo; t.SetState(ps); }
		}
	}
	static void Knock(PlayerPawn pmo, Actor t)
	{
		double back, up;
		KnockOf(t, back, up);
		if (back > 0) t.Thrust(back, pmo.AngleTo(t));
		if (up > 0) t.vel.z += up;
	}
	static bool Touches(Actor t, Vector3 q, double pad)
	{
		if (q.z < t.pos.z - pad || q.z > t.pos.z + t.height + pad) return false;
		double ddx = q.x - t.pos.x, ddy = q.y - t.pos.y, rr = t.radius + pad;
		return ddx * ddx + ddy * ddy <= rr * rr;
	}
	// nothing solid between the hand and that point (melee.zs Clear)
	static bool Clear(Actor mo, Vector3 from, Vector3 to)
	{
		Vector3 d = to - from;
		double len = d.Length();
		if (len < 1) return true;
		FLineTraceData tr;
		mo.LineTrace(VectorAngle(d.x, d.y), len, -asin(clamp(d.z / len, -1, 1)), TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr);
		return tr.HitType == TRACE_HitNone || tr.HitType == TRACE_HitActor;
	}

	// ---- SLOW-MO with BD22 VR Reloaded's own butt strike ------------------------------------------------------
	// Its strike can be possible only with its rsq_butt on and one of its long guns up (melee.zs KindOf:403-421). It
	// lands as BD22's KickAttack (SuperKickAttack under the Berserk), spawned at the body it struck and fired by you
	// (melee.zs Launch: a.target = you). Its gun bash is RSQ_BashAttack, a different class, so it is not counted. A
	// KickAttack of yours within RING tics of your main-hand shove = its butt strike.
	static bool BDButtPossible(PlayerPawn pmo)
	{
		let cb = RSQML_CvKeep.Find("rsq_butt");
		if (!cb || cb.GetInt() == 0) return false;
		let w = pmo.player ? pmo.player.ReadyWeapon : null;
		if (!w) return false;
		Name n = w.GetClassName();
		return n == 'Rifle' || n == 'Shot_Gun' || n == 'SSG' || n == 'AssaultShotgun' || n == 'MP40' || n == 'BrutalSMG'
			|| n == 'Machinegun' || n == 'MG42';
	}
	// (called by RSQML_Gloves.WorldThingSpawned, the mod's one spawn hook, 2026-12-22; it was a hook of its own)
	void Spawned(Actor thing)
	{
		if (!bdq || clubOn || !thing || !Opt("rsqml_shove_slowmo", 1)) return;
		Name n = thing.GetClassName();
		if (n != 'KickAttack' && n != 'SuperKickAttack') return;
		// its target is set just after it spawns (melee.zs Launch), so it is looked at from the next tic
		bdKicks.Push(thing);
		bdKickAt.Push(gametic);
	}
	void WatchBDButt()
	{
		let pmo = Me();
		for (int i = bdKicks.Size() - 1; i >= 0; i--)
		{
			Actor k = bdKicks[i];
			if (k && pmo && k.target == pmo) bdKickTic = bdKickAt[i];
			if (!k || k.target || gametic - bdKickAt[i] > 2) { bdKicks.Delete(i); bdKickAt.Delete(i); }
		}
		if (bdKickTic > 0 && bdShoveTic > 0 && abs(bdKickTic - bdShoveTic) <= RING)
		{
			if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: BD22 VR Reloaded's butt strike landed (KickAttack t%d, shove t%d)", bdKickTic, bdShoveTic);
			bdKickTic = 0; bdShoveTic = 0;
			Pulse("BD22 VR Reloaded's butt strike");
		}
		if (bdKickTic > 0 && gametic - bdKickTic > RING) bdKickTic = 0;
		if (bdShoveTic > 0 && gametic - bdShoveTic > RING) bdShoveTic = 0;
	}

	// ---- F.E.A.R. EFFECT (owner 2026-11-01: "Butt-shove, slow mo shotgun blasts will produce 2x gore during that window,
	// ensure rs Score recognizes that move and names it 'F.E.A.R. Effect'") ---------------------------------------
	// THE WINDOW is the slow motion the shove's pulse started: open from rsqml_fear (sent with the pulse), closed when
	// RSQ SlowMo says it is no longer slowing or easing ("slowmo.active", RSQSM_Service) after it was, or if it never
	// starts within FEAR_START tics (SlowMo absent, standing down, or its held toggle already on: no pulse, no window),
	// and never longer than the pulse plus FEAR_CAP tics.
	// SHOTGUN = Doom's Shotgun / SuperShotgun and anything inheriting or replacing them, and Brutal Doom's shotguns
	// (Shot_Gun, SSG, AssaultShotgun: brutal22test6 actors/Weapons), all by name at run time.
	const FEAR_CAP = 105;      // tics past the pulse's hold (3 s): the window can never stay open longer
	const FEAR_START = 4;      // tics for SlowMo to start slowing before the window gives up
	const FEAR_POINTS = 200;   // RSQ Score points: Grapple's Indiana Jones pays 150 + more for longer gaps
	const FEAR_LABEL = "F.E.A.R. Effect";
	const SHOW = 52;           // tics the award's name stays low in the view (1.5 s)

	void FearOpen(int pn, int tics)
	{
		if (pn < 0 || pn >= MAXPLAYERS || !playeringame[pn]) return;
		fearPn = pn; fearFrom = gametic; fearTill = gametic + clamp(tics, 1, 175); fearSlow = false;
		fearPaid.Clear();
		MarkAround(players[pn].mo);
		if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: F.E.A.R. window opens (t%d)", level.maptime);
	}
	// BLOOD MIST: every living monster within FEAR_REACH of the shover carries RSQML_FearMark for the window, so a shotgun
	// blow of his that would kill it is made its extreme death before the engine picks a death state (below). Synced: the
	// window opens from a network event on every machine.
	const FEAR_REACH = 2048.0;
	void MarkAround(PlayerPawn pmo)
	{
		if (!pmo || (rsqml_fear_mist ? 1 : 0) == 0) return;
		let it = BlockThingsIterator.Create(pmo, FEAR_REACH);
		while (it.Next())
		{
			let o = it.thing;
			if (!o || !o.bIsMonster || o.player || o.health <= 0 || o.bFriendly) continue;
			if (!o.FindInventory("RSQML_FearMark")) o.GiveInventoryType("RSQML_FearMark");
		}
	}
	void FearClose(String why)
	{
		if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: F.E.A.R. window closes: %s (t%d)", why, level.maptime);
		fearPn = -1; fearPaid.Clear();
	}
	void FearTick()
	{
		if (gametic > fearTill) { FearClose("its cap"); return; }
		if (!svcSlowMo) svcSlowMo = RSQML.Svc("RSQSM_Service");
		int act = svcSlowMo ? svcSlowMo.GetInt("slowmo.active") : -1;
		if (act == 1) fearSlow = true;
		else if (fearSlow) FearClose("slow motion is over");
		else if (gametic - fearFrom > FEAR_START) FearClose("slow motion never started");
	}
	bool FearOn(Actor src) { return fearPn >= 0 && src && players[fearPn].mo == src && gametic <= fearTill; }

	static bool IsShotgun(Weapon w)
	{
		if (!w) return false;
		static const String names[] = { "Shotgun", "SuperShotgun", "Shot_Gun", "SSG", "AssaultShotgun" };
		class<Actor> rep = Actor.GetReplacee(w.GetClass());
		for (int i = 0; i < names.Size(); i++)
		{
			Name n = names[i];
			if (RSQML.Descends(w, n)) return true;
			for (class<Object> c = rep; c; c = c.GetParentClass()) if (c.GetClassName() == n) return true;
		}
		return false;
	}

	// THE GUN HAND (Gun Bonsai VR's Fists tree, GBOVR_TREES.md 4.1 G; the best of either glove): PISTOL WHIP staggers
	// what the shove hit longer and marks it, so the shover's next shot on it inside 2 s lands harder ("whip.mark");
	// RIFLE BUTT: a shove at RifleButt.speed or more with a long gun (slot 3 and up) knocks a non-boss down for a count.
	// mps < 0: Brutal Doom's own strike (BD22 VR Reloaded), whose speed is not ours to read: no Rifle Butt.
	void GunHand(PlayerPawn pmo, Actor t, double mps)
	{
		let gb = RSQML.GB();
		if (!gb || !pmo || !t || t.health <= 0) return;
		int pwLv = gb.GetInt("level", "PistolWhip", 0, 0, pmo);
		if (pwLv <= 0) return;
		RSQML.Stagger(t, int(RSQML.Num("PistolWhip.stagger", pwLv, 0, 10)));
		gb.GetInt("whip.mark", "", pmo.PlayerNumber(), RSQML.Num("PistolWhip.mult", pwLv, 0, 1.5), t);
		RSQML.Touch("whip.pistol", pmo, t);
		int rbLv = gb.GetInt("level", "RifleButt", 0, 0, pmo);
		bool knocked = false;
		if (rbLv > 0 && mps >= RSQML.Num("RifleButt.speed", rbLv, 0, 4.0) && !t.bBoss && LongGun(pmo))
		{
			knocked = gb.GetInt("knockdown", "", int(RSQML.Num("RifleButt.count", rbLv, 0, 3)), 0, t) == 1;
			if (knocked) RSQML.Touch("butt.knockdown", pmo, t);
		}
		if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: gun hand: %s whipped (level %d)%s", t.GetClassName(), pwLv, knocked ? ", knocked down (rifle butt)" : "");
	}
	static bool LongGun(PlayerPawn pmo)
	{
		let w = pmo.player.ReadyWeapon;
		if (!w) return false;
		bool found; int slot, idx;
		[found, slot, idx] = pmo.player.weapons.LocateWeapon(w.GetClass());
		return found && slot >= 3;
	}

	// ONE HIT HOOK (work order item 2; codereads/Melee.md step 6: "one spawn hook, one hit hook, one replacement check").
	// The mod had two listeners for every hit on anything: this one and the Headlock's, called by the engine in that
	// order (MAPINFO's; the two handlers between them listen to no hit). The engine calls this one now and it calls the
	// Headlock's after its own. The spawn hook is one since 2026-12-22 (gloves.zs), the replacement check always was
	// (slappers.zs).
	private transient RSQML_Headlock hitHl;
	private transient bool hitGot;
	override void WorldThingDamaged(WorldEvent e)
	{
		MlDamaged(e);
		if (!hitGot) { hitGot = true; hitHl = RSQML_Headlock.Get(); }
		if (hitHl) hitHl.MlDamaged(e);
	}
	void MlDamaged(WorldEvent e)
	{
		// BD22 VR Reloaded's own butt strike landing (its KickAttack: damage type Kick, from you): Pistol Whip's mark
		if (bdq && e.DamageType == 'Kick' && e.Thing && e.Thing.bIsMonster && e.Thing.health > 0 && PlayerPawn(e.DamageSource))
			GunHand(PlayerPawn(e.DamageSource), e.Thing, -1);
		// RSQ Score: BD22 VR's own butt strike (its KickAttack inside RING tics of your main-hand shove, WatchBDButt) is the
		// same tool as our shove. Named here, after its blow, so it joins the chain for the next kill; a kill by the strike
		// itself still reads as BD's kick (BD22 VR's own code lands it, and the kill is scored inside the blow).
		if (bdq && !clubOn && e.DamageType == 'Kick' && e.Thing && e.Thing.bIsMonster && PlayerPawn(e.DamageSource) && e.Inflictor
			&& (e.Inflictor.GetClassName() == 'KickAttack' || e.Inflictor.GetClassName() == 'SuperKickAttack')
			&& bdShoveTic > 0 && abs(gametic - bdShoveTic) <= RING)
			RSQML.Touch("shove", PlayerPawn(e.DamageSource), e.Thing);
		if (fearPn < 0) return;
		let t = e.Thing;
		if (!t || !t.bIsMonster || e.Damage <= 0 || e.DamageType == 'Kick' || !FearOn(e.DamageSource)) return;
		let pmo = PlayerPawn(e.DamageSource);
		if (!pmo || !pmo.player || !IsShotgun(pmo.player.ReadyWeapon)) return;
		// 2x gore: the hit's own blood, once more
		if (!t.bNoBlood)
		{
			Vector3 at = t.pos + (0, 0, t.height * 0.5);
			if (e.Inflictor && e.Inflictor != pmo && t.Distance3D(e.Inflictor) < t.radius + t.height) at = e.Inflictor.pos;
			t.SpawnBlood(at, pmo.AngleTo(t) + 180, e.Damage);
			Actor bl = pmo;
			if (e.Inflictor && e.Inflictor != pmo) bl = e.Inflictor;
			t.TraceBleed(e.Damage, bl);
		}
		if (Dbg() >= 2) Console.Printf("\c[Gold]rsqml: F.E.A.R. hit %s for %d, health %d (t%d)", t.GetClassName(), e.Damage, t.health, level.maptime);
		if (t.health > 0 || fearPaid.Find(t) != fearPaid.Size()) return;
		fearPaid.Push(t);
		if ((rsqml_fear_mist ? 1 : 0) != 0) FearMist(t, pmo);
		Service sc = RSQML.Svc("RS_ScoreService");
		int got = sc ? sc.GetInt("award", FEAR_LABEL, FEAR_POINTS, 0, pmo) : -1;
		if (fearPn == consoleplayer) { sayName = FEAR_LABEL; sayTic = gametic; }
		if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: F.E.A.R. Effect, %s killed by %s -> RSQ Score %d (t%d)", t.GetClassName(), pmo.player.ReadyWeapon.GetClassName(), got, level.maptime);
	}

	// THE BLOOD MIST (owner 2026-11-09: "buttshove with shotgun, time slows, shoot with shotgun, kill monster, monster
	// explodes into blood mist"). A cloud bursts out of the body's middle, drifting out and up; in the slow motion it hangs.
	// WITH BRUTAL DOOM (brutal22test6 actors/Gore/Blood.dec, by name): its own mist, the colour of the monster's blood --
	//   red    BloodmistXXBig (scale 3.0, speed 12, 2-tic frames GTXZ A-Y) and BloodmistExtraBig (scale 1.5, speed 5), the
	//          puffs its gore groups throw (GoreGroups.dec ZombieXDeath, MuchMeatDeath: BloodMistExtraBig x6 to x14)
	//   green  GreenBloodMistExtraBig, GreenBloodMistBig (GreenGore.dec: Green_Blood, the Baron and Hell Knight)
	//   blue   BlueBloodMistExtraBig, BlueBloodMistBig (BlueGore.dec: Blue_Blood, the Cacodemon)
	// WITHOUT IT (or a colour it does not have): the monster's own blood (GetBloodType), MIST_STOCK of it flung out.
	// A monster with no blood (NOBLOOD: a Lost Soul) gets none. The extreme death (RSQML_FearMark) is separate: on stock
	// Doom it is the XDeath of the zombies, the imp and the SS; a monster with no XDeath dies its normal death in the mist.
	const MIST_BIG = 10;
	const MIST_MID = 10;
	const MIST_STOCK = 24;
	static void FearMist(Actor t, Actor by)
	{
		if (!t || t.bNoBlood) return;
		let def = GetDefaultByType(t.GetClass());
		double tall = max(def.height, 16.0), wide = max(def.radius, 8.0);
		Vector3 mid = t.pos + (0, 0, tall * 0.5);
		class<Actor> blood = t.GetBloodType(0);
		String bn = "";
		if (blood) bn = blood.GetClassName();
		String big = "BloodmistXXBig", small = "BloodmistExtraBig";
		if (bn.IndexOf("Green") >= 0) { big = "GreenBloodMistExtraBig"; small = "GreenBloodMistBig"; }
		else if (bn.IndexOf("Blue") >= 0) { big = "BlueBloodMistExtraBig"; small = "BlueBloodMistBig"; }
		class<Actor> cBig = big, cSmall = small;
		int n = 0;
		if (cBig && cSmall)
		{
			n += MistOut(cBig, mid, wide, tall, MIST_BIG, 2.0, 5.0);
			n += MistOut(cSmall, mid, wide, tall, MIST_MID, 1.0, 3.5);
		}
		else if (blood) n += MistOut(blood, mid, wide, tall, MIST_STOCK, 2.0, 6.0);
		if (Dbg() >= 1) Console.Printf("\c[Gold]rsqml: F.E.A.R. blood mist: %s bursts, %d puffs of %s (t%d)", t.GetClassName(), n,
			(cBig && cSmall) ? big : bn, level.maptime);
	}
	static int MistOut(class<Actor> c, Vector3 mid, double wide, double tall, int count, double vMin, double vMax)
	{
		int n = 0;
		for (int i = 0; i < count; i++)
		{
			double a = frandom[RSQMLMist](0, 360);
			Vector3 at = mid + (cos(a) * frandom[RSQMLMist](0, wide * 0.6), sin(a) * frandom[RSQMLMist](0, wide * 0.6), frandom[RSQMLMist](-tall * 0.3, tall * 0.3));
			let m = Actor.Spawn(c, at, ALLOW_REPLACE);
			if (!m) continue;
			m.angle = a;
			m.Vel3DFromAngle(frandom[RSQMLMist](vMin, vMax), a, -frandom[RSQMLMist](-10, 60));
			n++;
		}
		return n;
	}

	// the award's name, small, grey, half-transparent, low in the view, fading over its last half second
	override void RenderOverlay(RenderEvent e)
	{
		if (sayName == "" || menuactive != Menu.Off) return;   // not over a menu (owner 11-11)
		int age = gametic - sayTic;
		if (age < 0 || age >= SHOW) return;
		double a = 0.55 * min(1.0, (SHOW - age) / 18.0);
		double vw = 640, vh = 400;
		Screen.DrawText(SmallFont, Font.CR_GRAY, (vw - SmallFont.StringWidth(sayName)) / 2, vh * 0.72, sayName,
			DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true, DTA_Alpha, a);
	}
}

// THE F.E.A.R. MARK (11-09, the blood mist; RSQML_Shove.MarkAround gives it for the window). On the monster: a blow from the
// shover's shotgun inside the window that would kill it (with its own damage factor, as the engine applies it next) is
// spent, and the monster takes in its place one blow of damage type 'Extreme' that takes it past its gib health -- the
// engine's own extreme death (AActor::Die: 'Extreme' is always extreme and its damage type is cleared, so a monster's
// Death.Shotgun cannot catch it: its XDeath runs; Brutal Doom's XDeath is its gib burst). The kill keeps the same
// source and inflictor (the pellet's puff), so RSQ Score still reads a shotgun kill. Left alone: a blow whose inflictor
// forces pain (FORCEPAIN: a dead body must never be sent into pain) or refuses extreme deaths (NOEXTREMEDEATH), and a
// monster that cannot die of it (invulnerable, NODAMAGE, Buddha); those still get the mist, over their normal death.
// The pattern is Melee's own Human Shield (guard.zs RSQML_Body): a blow passed on from inside ModifyDamage.
class RSQML_FearMark : Inventory
{
	bool busy;
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.QUIET }

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (!passive || busy || damage <= 0 || damageType == 'Kick' || damageType == 'Extreme') return;
		let mo = owner;
		let pmo = PlayerPawn(source);
		if (!mo || mo.health <= 0 || mo.player || !pmo || !pmo.player) return;
		let sh = RSQML_Shove.Get();
		if (!sh || !sh.FearOn(pmo) || !RSQML_Shove.IsShotgun(pmo.player.ReadyWeapon)) return;
		if ((rsqml_fear_mist ? 1 : 0) == 0) return;
		if (inflictor && (inflictor.bForcePain || inflictor.bNoExtremeDeath)) return;
		if (mo.bInvulnerable || mo.bNoDamage || mo.bBuddha || (flags & DMG_NO_FACTOR)) return;
		int real = mo.ApplyDamageFactor(damageType, damage);
		if (real < mo.health) return;
		busy = true;
		int over = max(real, mo.health - mo.GetGibHealth() + 1);
		mo.DamageMobj(inflictor, source, over, 'Extreme', DMG_THRUSTLESS);
		busy = false;
		if (!mo || mo.health <= 0) newdamage = 0;   // it died of the extreme blow: this one is spent (the engine returns at 0)
		if (RSQML.Debug() >= 1) Console.Printf("\c[Gold]rsqml: F.E.A.R. extreme death for %s (%d -> 'Extreme' %d) (t%d)",
			mo ? mo.GetClassName() : 'gone', damage, over, level.maptime);
	}

	override void DoEffect()
	{
		Super.DoEffect();
		let sh = RSQML_Shove.Get();
		if (!owner || owner.health <= 0 || !sh || sh.fearPn < 0) Destroy();
	}
}
