// THE REAL WHIP (2026-12-23; the owner: "replace RSQ Whip mesh logic and sound with RSQ Castlevania whip, the chain
// form", and of its numbers: "Castlevania's, all of them"). This file is RSQ Castlevania's zscript/rcvw/real.zs of
// 2026-12-21 (its vr/WHIP_REAL.md has every number's measurement) under this mod's names. What is different here is
// said where it is: no levels (the whip is its third, the holy chain: chain.zs CHAIN_LEN, CHAIN_DMG), a barrel offered to RSQ
// Melee first, settings read directly, the crack's light through the Series' stand-in for lights.
//
// The simulated thong is the weapon (Real Whip, rsqwp_real, on):
//
//   THE TRIGGER   held, the thong runs out of the coil; let go, it gathers back (whip.zs CoilTic).
//   THE CRACK     the tip's fastest moment once the wave has run out to it, past CRACK_MIN, is the crack: its sound, a
//                 flash, and the lash's damage where the tip IS, all by how fast it went. Brought down onto the floor it
//                 is the Ground Crack's shockwave, there; against a wall it cracks on the wall. A lazy swing makes none;
//                 what the thong touches it still cuts (chain.zs Touch).
//   THE HUM       the hand hums as the wave runs down the thong, louder the faster and the nearer the tip; the crack kicks.
//   THE SHIELD    the wrist circling carries the thong round, and what it swept in the last half second knocks out of
//                 the air any projectile that can be shot (Castlevania's own rule: its bones and fireballs can). Stock
//                 Doom's and Brutal Doom's shots cannot be shot, so for the Series (the owner, 2026-12-23: "stop doom
//                 fireballs, drop any attack, maybe if you swing slow it deflects but if you swing faster it will
//                 return to sender") the spun chain also STOPS EVERY MONSTER'S SHOT it sweeps: spun slowly the shot is
//                 knocked aside, spun fast it goes back to whoever fired it (Shots, below).
//   THE PERFECT   a crack at PERFECT speed: half as hard again, and the world holds its breath for half a second.
//
// Real Whip off: none of this runs, and the moves are read off the hand as before (lash.zs: the Wide Swing, the Ground
// Crack, and Castlevania's Forward Lash).
//
// IN STEP: everything here runs in the world's tic (35 a second) from what the thong did in that tic and from the
// player's own buttons (player.cmd, which a netgame carries). No clock, no frame, no random number decides anything.
extend class RSQWP_Whip
{
	// ---- the crack (room units a tic: 1 is 1.03 m/s). Chosen on the rig, WHIP_REAL.md ---------------------------------
	const CRACK_MIN = 26.0;       // the tip this fast is a crack (x rsqwp_crack_speed)
	const CRACK_FULL = 42.0;      // and this fast it is as loud, as bright and as hard in the hand as it gets
	const CRACK_PERFECT = 50.0;   // the perfect crack
	const CRACK_REARM = 13.0;     // the tip must fall under this before it can crack again ...
	const CRACK_GAP = 12;         // ... and this many tics pass (lash.zs LASH_COOL: the original's whip rate)
	const CRACK_PAST = 0.97;      // the tip ending a tic at this share of its fastest in it, or less: it has passed its peak
	const CRACK_FREE = 12;        // links out of the coil at least: a coiled whip does not crack
	const CRACK_R = 16.0;         // map units round the tip (0.47 m) that the crack reaches
	const CRACK_PUSH = 5.0;       // map units a tic, along the tip's way
	const CRACK_REAL = 0.5;       // the tip's mean speed over the tic at least this share of its fastest in it, or that fastest
	                              // was one sub-step's jolt and the mean is what counts
	const WAVE_BACK = 3;          // (only said in the log) the fastest link this many links short of the tip, or more, at
	const WAVE_SPEED = 0.6;       // this share of CRACK_MIN, no more than WAVE_TICS before the crack: it was a wave that ran
	const WAVE_TICS = 4;          // off the end; otherwise the tip led all the way (a sweep)
	const PERFECT_DMG = 1.5;      // a perfect crack's damage, times the full lash
	const GROUND_NEAR = 16.0;     // the tip this close over the floor (map units) ...
	const GROUND_DOWN = 0.25;     // ... going down by at least this share of its speed: a crack ON the ground
	// ---- the hand ---------------------------------------------------------------------------------------------------
	const HUM_MIN = 5.0;          // no link faster than this: no hum (a thong that only hangs and sways is silent)
	const HUM_BASE = 0.3;         // the wave at the handle hums this share of what it does at the tip
	const HUM_AMP = 0.55;         // the hum at its loudest, against Buzz's 1.0
	const HUM_FADE = 0.55;        // it dies away by this a tic
	const HUM_KICK = 8;           // no hum for this many tics from a crack: the kick has the hand to itself
	const KICK_MIN = 1.0;         // the crack's kick, at CRACK_MIN ...
	const KICK_FULL = 1.8;        // ... and at CRACK_FULL
	const KICK_PERFECT = 2.6;
	const SWISH_MIN = 14.0;       // a link this fast and the air is heard
	const SWISH_GAP = 14;
	// ---- the shield -------------------------------------------------------------------------------------------------
	const SPIN_FREE = 12;         // links out at least
	const SPIN_ARM = 8.0;         // the outer third at least this far from the handle's tip (room units)
	const SPIN_MIN = 6.0;         // degrees a tic round the hand or it is not spinning
	const SPIN_SAME = 0.3;        // each tic's turn must be the same way round as the spin's (cos between the two axes)
	const SPIN_ON = 180.0;        // half a turn, and only counted while the wrist drives it (Twirl: a lash's thong goes on round
	                              // a hand that has stopped, and that is no shield): the shield is up
	const SPIN_OFF = 90.0;
	const SPIN_CAP = 540.0;       // a spin is worth no more than this ...
	const SPIN_DECAY = 30.0;      // ... and is lost at this a tic once it stops: the shield stays 15 tics (0.43 s)
	const SPOKES = 18;            // the thong's places of the last 18 tics (0.51 s) are the shield
	const TW_N = 24;              // THE HAND'S TWIRL: the handle's direction over the last 24 tics ...
	const TW_CONE = 12.0;         // ... stands on average at least this far off the middle of them (degrees: a cone, not a tremble) ...
	const TW_STEP = 90.0;         // ... goes round that middle in steps no bigger than this (a swing straight through it is no circle) ...
	const TW_TURN = 270.0;        // ... and has gone this far round in those tics (1.1 turns a second and up): the wrist is circling
	const TW_RAMP = 0.2;          // the thong's stiffness gained a tic while it does (whip.zs stiff: it follows the handle like a rod)
	const SHIELD_T = 9.0;         // room units round each of them
	const SHIELD_DMG = 30;        // what a knocked projectile takes (they have 1 health)
	const TWIRL_DMG = 0.35;       // what the spun thong's own touch deals, times a touch's (chain.zs Touch): it is a shield; a
	                              // spin held in a boss's face must not out-hit the lash (measured, WHIP_REAL.md)
	// ---- the perfect crack's moment ---------------------------------------------------------------------------------
	const SLOW_HOLD = 3;          // tics the world stands still
	const SLOW_TICS = 19;         // the whole moment (0.54 s): after the hold the world moves every other tic
	const SLOW_BIT = 1 << 20;     // this mod's own mark in player.timefreezer (the engine's freezer uses 1 << the player)

	bool    realOn;               // rsqwp_real, read once a tic (whip.zs WorldTick2)
	bool    rlTrig[NW];           // the whip hand's trigger is held
	double  tipEnd[NW];           // the tip's speed in the tic's last sub-step (whip.zs Sim) ...
	double  tipMean[NW];          // ... and its mean over the tic's sub-steps
	double  rlPk[NW];             // the fastest the tip has gone in this rise
	Vector3 rlPkAt[NW], rlPkVel[NW];   // where (map) and which way (room units a tic)
	bool    rlArmed[NW];
	int     rlWave[NW];           // the last tic the wave was still in the thong
	bool    rlWall[NW];           // the tip rested on a wall last tic
	int     rlLast[NW];           // the tic of the last crack
	int     rlQuietTo[NW];        // no crack and no spin before this tic (a thong just laid out, a turn)
	double  rlHum[NW];
	int     rlSwish[NW];
	Vector3 spU[NW];              // the way from the handle's tip to the thong's outer third, last tic (room, unit)
	bool    spHave[NW];
	Vector3 spAx[NW];             // the axis it is going round
	double  spRate[NW];           // how fast it is going round, degrees a tic (the last counted tic's; fades)
	double  spAng[NW];            // how far it has gone round lately, degrees
	bool    spOn[NW];             // the shield is up
	Vector3 spTip[NW * SPOKES], spMid[NW * SPOKES];    // the thong's tip and middle from the handle's tip (room), a ring
	int     spAt[NW * SPOKES];
	int     spN[NW];
	Vector3 twD[NW * TW_N];       // the handle's direction, a ring
	int     twN[NW];
	bool    twOn[NW];
	int     slowLeft, slowAge, slowHeld;

	// the speeds a crack needs: the setting, and the whip's own length (a longer thong's tip goes faster for the same arm:
	// Castlevania measured 41, 47, 53 for one snap at its levels 1, 2, 3, so it asks as much of the arm at every level;
	// the holy chain is its level 3)
	double CrackK(PlayerPawn pmo) { return clamp(rsqwp_crack_speed, 0.4, 2.5) * CHAIN_LEN; }
	// how strongly this player wants to feel it (his own setting, read the way a netgame reads it)
	static double Feel(PlayerPawn pmo)
	{
		let c = pmo && pmo.player ? RSQWP_CvKeep.Get("rsqwp_feel", pmo.player) : null;
		return c ? clamp(c.GetFloat(), 0.0, 4.0) : 1.0;
	}

	void RealReset(int i)
	{
		rlTrig[i] = false; rlPk[i] = 0; rlArmed[i] = true; rlLast[i] = -1000; rlHum[i] = 0; rlSwish[i] = -1000; rlWave[i] = -1000;
		SpinDrop(i);
	}
	void RealQuiet(int i, int tics)
	{
		rlQuietTo[i] = max(rlQuietTo[i], level.maptime + tics);
		rlPk[i] = 0;
		SpinDrop(i);
	}
	void SpinDrop(int i)
	{
		twN[i] = 0; twOn[i] = false;
		spHave[i] = false; spAng[i] = 0; spOn[i] = false;
		for (int s = 0; s < SPOKES; s++) spAt[i * SPOKES + s] = -1000;
	}

	// ---- 2. THE TRIGGER ---------------------------------------------------------------------------------------------
	void RealTrig(int i, PlayerPawn pmo, int hand)
	{
		bool t = pmo.player && (pmo.player.cmd.buttons & (hand ? BT_OFFHANDATTACK : BT_ATTACK));
		if (t && !rlTrig[i] && wstate[i] == ST_OUT) Count(pmo, TL_OUT);
		if (t != rlTrig[i] && wstate[i] == ST_OUT && (rsqwp_debug != 0))
			Console.Printf("T_WPW %d TRIGGER t%d: %s (%.1f links coiled)", i, level.maptime, t ? "held, the thong runs out" : "let go, it gathers into the coil", cp[i]);
		rlTrig[i] = t;
	}

	// ---- every tic, after the thong has moved (whip.zs WorldTick2) ----------------------------------------------------
	void RealTick(int i, PlayerPawn pmo, int hand, Vector3 pkAt, Vector3 pkVel)
	{
		int o = i * NP, kc = Pinned(i), free = NN - kc;
		double sp = tipSpd[i], kk = CrackK(pmo);
		if (tipMean[i] < sp * CRACK_REAL) sp = tipMean[i];
		// THE WAVE: the fastest link out of the coil this tic, and how far down the thong it is
		double smax = 0; int kmax = kc;
		for (int k = kc + 1; k < NP; k++)
		{
			double s = (wp[o + k] - ToRoom(wt[o + k])).Length();
			if (s > smax) { smax = s; kmax = k; }
		}
		bool calm = level.maptime >= rlQuietTo[i] && level.maptime - turnTic[i / 2] > 2;
		// 1. THE CRACK. A lash sends a wave down the thong: while it travels, the fastest link is somewhere along it and
		// the tip lags (measured: the tip's fastest moment of all is then over the head, the thong still going round like a
		// rod, two tics before it comes out straight in front). When the wave has run off the end the tip leads: it is the
		// fastest link of all. THE CRACK IS THE TIP'S FASTEST MOMENT WHILE IT LEADS, if that is past CRACK_MIN, where the
		// tip is then. It is made the tic that moment has passed: the same tic when the tip ends it slower than it was at
		// its fastest in it (CRACK_PAST), otherwise the first tic that does not beat it (the tic the eye sees it: the thong
		// is drawn a tic behind).
		bool lead = kmax >= NN - 1;
		if (!lead && kmax <= NN - WAVE_BACK && smax >= CRACK_MIN * kk * WAVE_SPEED) rlWave[i] = level.maptime;
		if (wstate[i] != ST_OUT || free < CRACK_FREE || cps[i] > 0.001 || !calm) { rlPk[i] = 0; rlWave[i] = -1000; }
		else
		{
			if (!rlArmed[i] && sp < CRACK_REARM * kk && level.maptime - rlLast[i] >= CRACK_GAP) rlArmed[i] = true;
			// ON THE FLOOR FIRST: a lash thrown down lands its tip before the wave gets there. The tip coming down onto the
			// floor this tic at a crack's speed is the crack, on the ground.
			Vector3 tipNow = wp[o + NN];
			bool landed = tipNow.z - flo[o + NN] < 1.0 && wt[o + NN].z * RSQWP_Util.PS() - flo[o + NN] >= 1.0
				&& pkVel.z < 0 && -pkVel.z >= GROUND_DOWN * pkVel.Length();
			// ... AND ON A WALL: the tip stopped by a wall this tic (whip.zs Collide gave it the wall it now rests on) at a
			// crack's speed cracks against it, there. (Measured: without this a lash at a wall 60 ahead was silent, the tip
			// stopped before the wave reached it.)
			bool walled = wln[o + NN] != null && !rlWall[i];
			rlWall[i] = wln[o + NN] != null;
			if (rlArmed[i] && landed && sp >= CRACK_MIN * kk)
			{
				Crack(i, pmo, hand, sp, ToMap(tipNow), pkVel, "the tip struck the floor");
				rlPk[i] = 0;
			}
			else if (rlArmed[i] && walled && sp >= CRACK_MIN * kk)
			{
				Crack(i, pmo, hand, sp, ToMap(tipNow), pkVel, "the tip struck a wall");
				rlPk[i] = 0;
			}
			else if (!rlArmed[i] || !lead) rlPk[i] = 0;
			else
			{
				bool rose = sp > rlPk[i];
				if (rose) { rlPk[i] = sp; rlPkAt[i] = pkAt; rlPkVel[i] = pkVel; }
				if (rlPk[i] > 0 && (!rose || tipEnd[i] < rlPk[i] * CRACK_PAST))
				{
					if (rlPk[i] >= CRACK_MIN * kk)
						Crack(i, pmo, hand, rlPk[i], rlPkAt[i], rlPkVel[i], level.maptime - rlWave[i] <= WAVE_TICS ? "the wave ran off the end" : "a sweep, the tip leading");
					rlPk[i] = 0;
				}
			}
		}
		// 4. THE SHIELD
		Spin(i, pmo, hand, calm);
		// 3. THE HUM: by the fastest link's speed (nothing under HUM_MIN, all of it at the speed of a crack), by how far
		// down the thong that link is (it builds as the wave runs out to the tip), and by how much of the thong is out
		double wave = free > 0 ? double(kmax - kc) / free : 0.0;
		double lv = clamp((smax - HUM_MIN) / max(1.0, CRACK_MIN * kk - HUM_MIN), 0.0, 1.0) * (HUM_BASE + (1.0 - HUM_BASE) * wave) * (0.3 + 0.7 * free / NN);
		if (wstate[i] != ST_OUT || !calm || level.maptime - rlLast[i] < HUM_KICK) lv = 0;     // after a crack the kick has the hand
		rlHum[i] = max(lv, rlHum[i] * HUM_FADE);
		if (rlHum[i] > 0.03) Hum(pmo, hand, rlHum[i] * HUM_AMP);
		// the air: the thong going fast is heard, once a swing
		if (calm && free >= CRACK_FREE && smax >= SWISH_MIN && level.maptime - rlSwish[i] >= SWISH_GAP && level.maptime - rlLast[i] >= 4)
		{
			rlSwish[i] = level.maptime;
			Snd(ToMap(wp[o + kmax]), "rsqwp/whip/swish", clamp(smax / 45.0, 0.3, 0.85));
		}
		int dbg = rsqwp_debug;
		Vector3 tipM = ToMap(wp[o + NN]);
		if (dbg >= 4 || (dbg >= 2 && (rlHum[i] > 0.03 || sp > 8)))
			Console.Printf("T_WPT %d t%d tip %.1f end %.1f mean %.1f | wave %.1f at link %d of %d out | hum %.2f | spin %.0f%s%s | hand %.1f coil %.1f stiff %.2f trig %d | pitch %.0f yaw %.0f | tip at %.0f %.0f %.0f",
				i, level.maptime, sp, tipEnd[i], tipMean[i], smax, kmax, free, rlHum[i] * HUM_AMP * Feel(pmo), spAng[i], twOn[i] ? " twirl" : "", spOn[i] ? " SHIELD" : "", handSpd[i], cp[i], stiff[i], rlTrig[i],
				asin(clamp(ad[i].z, -1.0, 1.0)), atan2(ad[i].y, ad[i].x), tipM.x - pmo.pos.x, tipM.y - pmo.pos.y, tipM.z - pmo.pos.z);
	}

	// ---- 1. THE CRACK -------------------------------------------------------------------------------------------------
	// sp: the tip's fastest (room units a tic); at: where it was then (map); vel: its velocity there (room units a tic)
	void Crack(int i, PlayerPawn pmo, int hand, double sp, Vector3 at, Vector3 vel, String why)
	{
		double kk = CrackK(pmo);
		double pw = clamp((sp - CRACK_MIN * kk) / ((CRACK_FULL - CRACK_MIN) * kk), 0.0, 1.0);
		bool perfect = sp >= CRACK_PERFECT * kk;
		rlArmed[i] = false; rlLast[i] = level.maptime;
		// a wall between the handle and that place: the crack is on this side of it
		Vector3 from = ToMap(wp[i * NP]), d = at - from;
		double l = d.Length();
		let tr = GetTracer();
		tr.shooter = pmo;
		if (l > 1 && tr.Trace(from, level.PointInSector(from.xy), d / l, l, 0, RSQWP_Tracer.WALLMASK, true, pmo) && tr.Results.HitType == TRACE_HitWall)
			at = from + d / l * max(0.0, tr.Results.Distance - 2);
		double fz = level.PointInSector(at.xy).floorplane.ZatPoint(at.xy);
		double vl = vel.Length();
		bool ground = at.z - fz <= GROUND_NEAR && vel.z < 0 && -vel.z >= GROUND_DOWN * vl;
		GrTry(i, pmo, hand, at, sp);     // THE GRAPPLE (grapple.zs): a crack landing on a hook point that glints catches it
		// by its speed, on the one scale the thong's touch already uses (chain.zs: TOUCH_FULL is the whole lash)
		int dmg = int(LASH_DMG * CHAIN_DMG * clamp(sp / TOUCH_FULL, 0.25, 1.0) * (perfect ? PERFECT_DMG : 1.0));
		// HEARD: the light crack up to half way, the heavy one past it, louder and sharper the faster; a perfect crack is both
		Sound cs = "rsqwp/whip/cracklight";
		if (pw >= 0.45) cs = "rsqwp/whip/crackheavy";
		Snd(at, cs, 0.6 + 0.4 * pw, 0.94 + 0.16 * pw);
		if (perfect) Snd(at, "rsqwp/whip/cracklight", 1.0, 1.3);
		// SEEN: sparks and a flash of light where the tip is, bigger the faster; the holy chain's is white-blue
		RSQWP_Looks.Spark(at, 'crack');
		if (perfect) { RSQWP_Looks.Spark(at, 'crack'); RSQWP_Looks.Spark(at, 'crack'); }
		let f = RSQWP_CrackFlash(Actor.Spawn("RSQWP_CrackFlash", at, NO_REPLACE));
		if (f) { f.size = (perfect ? 150 : 56 + 56 * pw) * 1.25; f.col = 0xBFD8FF; f.total = perfect ? 6 : 3; f.left = f.total; }
		// FELT: the kick
		Buzz(pmo, hand, (perfect ? KICK_PERFECT : KICK_MIN + (KICK_FULL - KICK_MIN) * pw) * Feel(pmo), perfect ? 9 : 4 + int(3 * pw));
		rlHum[i] = 0;
		// ON THE GROUND: the Ground Crack's shockwave from where the tip struck (lash.zs GroundImpact: it throws monsters
		// and hurts none), as big as the crack was hard. Before the crack's own damage, so what stands there takes both.
		if (ground) GroundImpact(i, pmo, hand, (at.xy, fz), 0.55 + 0.45 * pw);
		// DEALT: the lash's damage to whatever the tip is at. One lash is still one lash: what the thong's own touch took from
		// a thing in the last TOUCH_GAP tics comes off what the crack gives it (chain.zs hitDmg).
		int n = 0;
		Vector3 way = vl > 0.01 ? vel / vl : (0, 0, 0);
		bool met = false;
		// ITS TARGETS (2026-12-24, as Castlevania's): every shootable thing. One that is no monster and no shot is struck after
		// the walk (lash.zs Things): the nearest is offered to RSQ Melee first, which launches a barrel.
		Actor bar = null;
		double barD = 1e9;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, 64, CRACK_R + 64, false);
		while (it.Next())
		{
			let v = it.thing;
			if (!v || v == pmo || v.player || v.Health <= 0 || !v.bSHOOTABLE || v.bNONSHOOTABLE || v.bFRIENDLY || NotATarget(v)) continue;
			if (GrSpares(i, v)) continue;     // what the whip has just caught, or could catch, is not struck (grapple.zs)
			if (v.bMISSILE && v.target == pmo) continue;
			if (abs(at.x - v.pos.x) > v.radius + CRACK_R || abs(at.y - v.pos.y) > v.radius + CRACK_R) continue;
			if (at.z < v.pos.z - CRACK_R || at.z > v.pos.z + v.height + CRACK_R) continue;
			if (!pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			if (!v.bISMONSTER && !v.bMISSILE)
			{
				double db = (v.pos.xy - at.xy).Length();
				int rest = dmg - Dealt(i, v);
				met = true;
				if (rest <= 0) continue;
				ThingAdd(v, rest);
				if (db < barD) { bar = v; barD = db; }
				continue;
			}
			int give = dmg - Dealt(i, v);
			met = true;
			if (give <= 0) continue;
			Note(i, v, give); RSQWP_Events.Whipped(v, pmo);
			if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d CRACK HIT t%d: %s (health %d) for %d", i, level.maptime, v.GetClassName(), v.Health, give);
			RSQWP_Perks.Hurt(v, pmo, pmo, give, DmgType(), DMG_THRUSTLESS);
			n++;
			if (!v || v.bDestroyed || v.Health <= 0) continue;
			if (!v.bDONTTHRUST && !v.bMISSILE && v.Mass < HEAVY_MASS && way.xy.Length() > 0.01) v.vel.xy += way.xy.Unit() * CRACK_PUSH * clamp(400.0 / max(v.Mass, 50), 0.3, 2.0);
			Stagger(v);
		}
		n += Things(i, pmo, hand, bar, "whip lash");
		Count(pmo, TL_CRACK);
		if (met) Count(pmo, TL_HIT);     // (the tip was on something, even if the thong had taken all of it on the way)
		if (perfect) Count(pmo, TL_PERFECT);
		if (ground) Count(pmo, TL_GROUND);
		bool slow = perfect && rsqwp_perfect && SlowStart(pmo);
		if ((rsqwp_debug != 0))
			Console.Printf("T_WPW %d CRACK t%d (%s): tip %.1f (%.0f m/s) at (%.0f %.0f %.0f), %.0f over the floor, power %.2f, damage %d, kick %.2f, %d struck%s%s%s", i, level.maptime, why, sp, sp * TICRATE / M2U(), at.x, at.y, at.z, at.z - fz, pw, dmg,
				(perfect ? KICK_PERFECT : KICK_MIN + (KICK_FULL - KICK_MIN) * pw) * Feel(pmo), n, ground ? ", ON THE GROUND" : "", perfect ? ", PERFECT" : "", slow ? ", slow motion" : "");
	}

	// what this whip has taken from a thing in the last TOUCH_GAP tics
	int Dealt(int i, Actor v)
	{
		int d = 0;
		for (int k = 0; k < 8; k++) if (hitWho[i * 8 + k] == v && level.maptime - hitAt[i * 8 + k] < TOUCH_GAP) d += hitDmg[i * 8 + k];
		return d;
	}

	// a sound at a point (whip.zs Noise, with its loudness and pitch)
	static void Snd(Vector3 at, Sound s, double vol, double pitch = 0.0)
	{
		let c = Actor.Spawn("RSQWP_WhipTip", at, NO_REPLACE);
		if (c) c.A_StartSound(s, CHAN_VOICE, 0, vol, ATTN_NORM, pitch);
	}

	// what the thong lands on (chain.zs Touch), by its speed: the chain's own hit sound, as in Castlevania (its CWHIPHIT,
	// from the game it is built on; here SNDINFO rsqwp/hit, the same two recordings: the owner, "bring it in").
	void TouchSound(PlayerPawn pmo, Vector3 at, double speed)
	{
		Snd(at, "rsqwp/hit", clamp(0.4 + speed / 60.0, 0.4, 1.0));
	}

	// ---- 3. THE HUM -----------------------------------------------------------------------------------------------------
	// One tic of it in the whip hand's controller, by Buzz's own route (a QF_WAVE quake: X the left, Y the right; felt with
	// vr_quake_haptic_level > 0). Made on the player himself, in every machine alike: nobody else stands within its 8 units.
	void Hum(PlayerPawn pmo, int hand, double amp)
	{
		if (!pmo || !pmo.player) return;
		double a = amp * Feel(pmo) / 3.2;
		if (a <= 0.001) return;
		bool leftHanded = vr_control_scheme >= 10;
		bool left = (hand == 0) == leftHanded;
		pmo.A_QuakeEx(left ? a : 0.0, left ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}

	// ---- 4. THE SHIELD --------------------------------------------------------------------------------------------------
	// THE HAND'S TWIRL (whip.zs WorldTick2, before the wind-up is read). A thong hung from a hand that makes small fast
	// circles does not spin up by itself: measured, a 10 cm circle twice a second leaves it hanging (it is a 1.8 m pendulum
	// driven five times faster than it swings). A real whip is spun by its handle, held out along the cone the wrist
	// makes. So the handle circling stiffens the thong the way the wind-up does (stiff: each link drawn to the line out of
	// the handle, the tip least), and it follows the handle round like a rod with the tip trailing. True while it circles.
	bool Twirl(int i, Vector3 d)
	{
		int o = i * TW_N;
		twD[o + (twN[i] % TW_N)] = d;
		twN[i]++;
		twOn[i] = false;
		if (twN[i] < TW_N || wstate[i] != ST_OUT || NN - Pinned(i) < SPIN_FREE || level.maptime < rlQuietTo[i] || !rsqwp_shield) return false;
		Vector3 m = (0, 0, 0);
		for (int k = 0; k < TW_N; k++) m += twD[o + k];
		if (m.Length() < 0.01) return false;
		m = m.Unit();
		Vector3 e1 = abs(m.z) < 0.9 ? ((0, 0, 1) cross m).Unit() : ((1, 0, 0) cross m).Unit();
		Vector3 e2 = m cross e1;
		double turn = 0, off = 0, was = 0;
		bool have = false;
		for (int k = 0; k < TW_N; k++)
		{
			Vector3 dk = twD[o + ((twN[i] + k) % TW_N)];      // oldest first
			double x = dk dot e1, y = dk dot e2, r = sqrt(x * x + y * y);
			off += atan2(r, dk dot m);
			if (r < 0.05) { have = false; continue; }
			double ph = atan2(y, x);
			if (have)
			{
				double st = Actor.DeltaAngle(was, ph);
				if (abs(st) > TW_STEP) turn = 0;
				else turn += st;
			}
			was = ph; have = true;
		}
		twOn[i] = off / TW_N >= TW_CONE && abs(turn) >= TW_TURN;
		return twOn[i];
	}

	// SPUN: the wrist circling (Twirl) and the way from the handle's tip to the thong's outer third turning at least SPIN_MIN
	// degrees a tic, always the same way round. SPIN_ON degrees of that and the shield is up; it stays up while the spin lasts and SPIN_DECAY runs it down
	// after. THE SHIELD is what the thong really swept: its tip and middle against the handle's tip, the last SPOKES tics.
	// A shootable projectile whose way this tic comes within SHIELD_T of one of those lines is knocked out of the air.
	void Spin(int i, PlayerPawn pmo, int hand, bool calm)
	{
		int o = i * NP, kc = Pinned(i), free = NN - kc;
		if (!rsqwp_shield || wstate[i] != ST_OUT || free < SPIN_FREE || !calm)
		{
			if (spOn[i] && (rsqwp_debug != 0)) Console.Printf("T_WPW %d SHIELD DOWN t%d: the thong is not out", i, level.maptime);
			SpinDrop(i);
			return;
		}
		Vector3 hub = wp[o], c = (0, 0, 0);
		int n = 0;
		for (int k = NN - NN / 3; k < NP; k++) { c += wp[o + k]; n++; }
		Vector3 r = c / n - hub;
		double rl = r.Length();
		if (rl < SPIN_ARM) { spHave[i] = false; spAng[i] = max(0.0, spAng[i] - SPIN_DECAY); }
		else
		{
			Vector3 u = r / rl;
			if (spHave[i])
			{
				Vector3 cr = spU[i] cross u;
				double s = cr.Length(), dth = atan2(s, spU[i] dot u);
				if (dth >= SPIN_MIN && twOn[i] && s > 0.0001 && (spAng[i] <= 0 || ((cr / s) dot spAx[i]) > SPIN_SAME))
				{
					Vector3 ax = cr / s;
					spAx[i] = spAng[i] <= 0 ? ax : (spAx[i] * 0.8 + ax * 0.2).Unit();
					spAng[i] = min(SPIN_CAP, spAng[i] + dth);
					spRate[i] = dth;
				}
				else { spAng[i] = max(0.0, spAng[i] - SPIN_DECAY); spRate[i] *= 0.8; }
			}
			spU[i] = u; spHave[i] = true;
		}
		int sl = i * SPOKES + (spN[i]++ % SPOKES);
		spTip[sl] = wp[o + NN] - hub; spMid[sl] = wp[o + kc + (free + 1) / 2] - hub; spAt[sl] = level.maptime;
		if (!spOn[i] && spAng[i] >= SPIN_ON)
		{
			spOn[i] = true;
			Count(pmo, TL_SHIELD);
			Snd(ToMap(hub), "rsqwp/whip/swish", 0.6, 0.8);
			Buzz(pmo, hand, 0.5 * Feel(pmo), 3);
			if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d SHIELD UP t%d: spun %.0f degrees, the tip %.0f from the hand", i, level.maptime, spAng[i], spTip[sl].Length());
		}
		else if (spOn[i] && spAng[i] < SPIN_OFF)
		{
			spOn[i] = false;
			if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d SHIELD DOWN t%d: the spin stopped", i, level.maptime);
		}
		if (!spOn[i]) return;
		double reach = 0;
		for (int s = 0; s < SPOKES; s++) if (level.maptime - spAt[i * SPOKES + s] < SPOKES) reach = max(reach, spTip[i * SPOKES + s].Length());
		Vector3 hm = ToMap(hub);
		// the world's tic comes before the things': each is where it was, and goes on by its vel this tic
		let it = BlockThingsIterator.CreateFromPos(hm.x, hm.y, hm.z - reach, reach * 2, reach + 96, false);
		while (it.Next())
		{
			let v = it.thing;
			if (!v || !v.bMISSILE || !v.bSHOOTABLE || v.bNONSHOOTABLE || v.Health <= 0 || v.target == pmo || JustHit(i, v)) continue;
			Vector3 p0 = ToRoom(v.pos + (0, 0, v.height * 0.5)) - hub, pv = ToRoom(v.vel);
			double tol = SHIELD_T + v.radius;
			bool hit = false;
			for (int f = 0; f <= 4 && !hit; f++)
			{
				Vector3 p = p0 + pv * (f * 0.25);
				if (p.Length() > reach + tol) continue;
				for (int s = 0; s < SPOKES && !hit; s++)
				{
					int q = i * SPOKES + s;
					if (level.maptime - spAt[q] >= SPOKES) continue;
					hit = SegDist(p, (0, 0, 0), spMid[q]) <= tol || SegDist(p, spMid[q], spTip[q]) <= tol;
				}
			}
			if (!hit) continue;
			Vector3 at = v.pos + (0, 0, v.height * 0.5);
			Note(i, v, SHIELD_DMG);
			Count(pmo, TL_ASIDE);
			if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d SHIELD t%d: %s knocked out of the air, %.0f from the hand", i, level.maptime, v.GetClassName(), p0.Length());
			RSQWP_Looks.Spark(at, 'crack');
			TouchSound(pmo, at, 20);
			Buzz(pmo, hand, 0.6 * Feel(pmo), 3);
			RSQWP_Perks.Hurt(v, pmo, pmo, SHIELD_DMG, DmgType(), DMG_THRUSTLESS);
			// one that somehow lives is sent back the way it came
			if (v && !v.bDestroyed && v.Health > 0 && v.bMISSILE) v.vel = -v.vel * 0.5;
		}
		Shots(i, pmo, hand, hub, reach);
	}

	// ---- 4b. THE SHIELD AGAINST THE SERIES' MONSTERS (2026-12-23, the owner's words above) ---------------------------
	// A Doom shot cannot be shot and is in no block of the map (Projectile is +NOBLOCKMAP: the search above never finds
	// one). So every monster's shot is noted as it is made (WorldThingSpawned: one flag read a thing) and, only while a
	// shield is up, each one near is tried against the same swept spokes. Caught slowly spun: KNOCKED ASIDE, out along the
	// line from the hand through it at SHOT_ASIDE of its speed. Caught spun at SPIN_RETURN degrees a tic or faster: SENT
	// BACK at whoever fired it, at its own speed. Either way it is the player's shot from then on (it cannot hurt him, it
	// can hurt them). A shot too fast to be an actor in flight (a hitscan) is nobody's to catch.
	// ASSUMED (no number of his): SPIN_RETURN 11 degrees a tic of the chain's outer third round the hand, SHOT_ASIDE 0.6.
	// Measured on the rig with Castlevania's scripted twirls (2026-12-23): the wrist at 2 turns a second carries the chain
	// round at 13 degrees a tic, at 1.25 turns a second at 8 (the chain trails the wrist). So 11 parts the two.
	const SPIN_RETURN = 11.0;
	const SHOT_ASIDE = 0.6;
	Array<Actor> shotList;           // the monsters' shots in flight (dead ones are dropped once a second)

	override void WorldThingSpawned(WorldEvent e)
	{
		let t = e.Thing;
		if (t && t.bMISSILE && !t.bNOINTERACTION) shotList.Push(t);
	}

	void ShotsTidy()
	{
		int n = 0;
		for (int k = 0; k < shotList.Size(); k++)
		{
			let v = shotList[k];
			if (v && !v.bDestroyed && v.bMISSILE) shotList[n++] = v;
		}
		shotList.Resize(n);
	}

	void Shots(int i, PlayerPawn pmo, int hand, Vector3 hub, double reach)
	{
		bool back = spRate[i] >= SPIN_RETURN;
		Vector3 hm = ToMap(hub);
		for (int k = 0; k < shotList.Size(); k++)
		{
			let v = shotList[k];
			if (!v || v.bDestroyed || !v.bMISSILE || v.bSHOOTABLE) continue;        // (one that can be shot is the search's, above)
			let maker = v.target;
			if (maker == pmo || (maker && (maker.player || maker.bFRIENDLY))) continue;  // a player's or a friend's
			if (abs(v.pos.x - hm.x) > reach + 128 || abs(v.pos.y - hm.y) > reach + 128 || JustHit(i, v)) continue;
			Vector3 p0 = ToRoom(v.pos + (0, 0, v.height * 0.5)) - hub, pv = ToRoom(v.vel);
			double tol = SHIELD_T + v.radius, sp = pv.Length();
			int steps = clamp(int(sp / 8.0) + 1, 4, 24);
			bool hit = false;
			for (int f = 0; f <= steps && !hit; f++)
			{
				Vector3 p = p0 + pv * (double(f) / steps);
				if (p.Length() > reach + tol) continue;
				for (int s = 0; s < SPOKES && !hit; s++)
				{
					int q = i * SPOKES + s;
					if (level.maptime - spAt[q] >= SPOKES) continue;
					hit = SegDist(p, (0, 0, 0), spMid[q]) <= tol || SegDist(p, spMid[q], spTip[q]) <= tol;
				}
			}
			if (!hit) continue;
			Vector3 at = v.pos + (0, 0, v.height * 0.5);
			Note(i, v);
			double spd = v.vel.Length();
			Vector3 way = (0, 0, 0);
			if (back && maker && maker.Health > 0) way = maker.pos + (0, 0, maker.height * 0.5) - at;
			else { way = at - hm; spd *= SHOT_ASIDE; }
			if (way.Length() < 0.01) way = -v.vel;
			if (way.Length() < 0.01) way = (cos(pmo.angle), sin(pmo.angle), 0);
			v.vel = way.Unit() * spd;
			v.angle = atan2(v.vel.y, v.vel.x);
			v.target = pmo;
			Count(pmo, back ? TL_BACK : TL_ASIDE);
			if (back) v.tracer = maker;                                           // one that homes, homes on its maker
			RSQWP_Looks.Spark(at, 'crack');
			TouchSound(pmo, at, 20);
			Buzz(pmo, hand, 0.6 * Feel(pmo), 3);
			if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d SHIELD t%d: %s %s, %.0f from the hand, the spin at %.0f degrees a tic", i, level.maptime, v.GetClassName(), back ? "sent back" : "knocked aside", p0.Length(), spRate[i]);
		}
	}

	static double SegDist(Vector3 p, Vector3 a, Vector3 b)
	{
		Vector3 ab = b - a;
		double l2 = ab dot ab;
		double t = l2 > 0.0001 ? clamp(((p - a) dot ab) / l2, 0.0, 1.0) : 0.0;
		return (p - (a + ab * t)).Length();
	}

	// ---- 6. THE PERFECT CRACK'S MOMENT -----------------------------------------------------------------------------------
	// The world stands still for SLOW_HOLD tics and then moves every other tic, to SLOW_TICS in all; the players and their
	// whips go on at their own speed. It is the engine's own time freeze (level.SetFrozen, player.timefreezer), switched by
	// the tic. RSQ SlowMo, when it is loaded, is asked instead (as lash.zs AskSlow asks it). Never while a stopwatch holds the world,
	// and a stopwatch thrown during it takes the world over.
	static bool Freezer()
	{
		for (int p = 0; p < MAXPLAYERS; p++)
			if (playeringame[p] && players[p].mo && players[p].mo.FindInventory("PowerTimeFreezer", true)) return true;
		return false;
	}

	bool SlowStart(PlayerPawn pmo)
	{
		let it = RSQWP_Lookup.Find("RSQSM_Service");
		Service s;
		while (s = it.Next()) { if (s.GetInt("start", "whip", 600, 0, null) >= 0) return true; }
		if (slowLeft > 0 || level.isFrozen() || Freezer()) return false;
		slowLeft = SLOW_TICS; slowAge = 0; slowHeld = 0;
		SlowTick();          // from this very tic: what the crack struck hangs there
		return true;
	}

	void SlowTick()
	{
		if (slowLeft <= 0) return;
		if (Freezer())       // the stopwatch's world now: hand it over untouched
		{
			slowLeft = 0;
			for (int p = 0; p < MAXPLAYERS; p++) if (playeringame[p]) players[p].timefreezer &= ~SLOW_BIT;
			return;
		}
		slowLeft--;
		bool hold = slowLeft > 0 && (slowAge < SLOW_HOLD || (slowAge & 1));
		slowAge++;
		if (hold) slowHeld++;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p]) continue;
			if (slowLeft > 0) players[p].timefreezer |= SLOW_BIT;
			else players[p].timefreezer &= ~SLOW_BIT;
		}
		level.SetFrozen(hold);
		if (slowLeft == 0 && (rsqwp_debug != 0))
			Console.Printf("T_WPW SLOW t%d: over, the world stood still for %d of %d tics", level.maptime, slowHeld, SLOW_TICS);
	}

	void SlowEnd()
	{
		if (slowLeft <= 0) return;
		slowLeft = 0;
		for (int p = 0; p < MAXPLAYERS; p++) if (playeringame[p]) players[p].timefreezer &= ~SLOW_BIT;
		if (!Freezer()) level.SetFrozen(false);
	}
}

// The crack's light: a point of light at the tip that is gone in a few tics. It keeps its own time (a perfect crack
// holds the world, not its own flash).
class RSQWP_CrackFlash : Actor
{
	double size;
	Color col;
	int total, left;
	Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +NOTIMEFREEZE }
	override void Tick()
	{
		if (left <= 0 || total <= 0) { Destroy(); return; }
		// (the Series plays with the game's lights off: its stand-in, fakelight.zs, draws the flash then)
		RSQWP_FakeLights.Attach(self, 'crack', DynamicLight.PointLight, col, int(size * left / total), 0, DynamicLight.LF_ATTENUATE);
		left--;
	}
	States { Spawn: TNT1 A -1; Stop; }
}
