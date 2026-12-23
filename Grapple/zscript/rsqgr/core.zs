// RSQGR_Core -- GRAPPLE 2.0 (design/PLANNED_PROJECTS.md "Grapple 2.0": every rule here is the owner's; where the plan is
// silent the simplest thing was chosen, and Grapple/README.md lists those).
//
// THE OFF HAND'S HOOK. One press of Fire Hook, from the off hand, where it points: the claw FLIES out on its chain at
// jpalomo's speed (40 units a tic, about 41 m a second) out to his reach (780 units, about 23 m), and bites where it
// arrives; at the end of its reach it comes back empty (owner 2026-11-13 01:xx: "the claw flies, like the OG mod").
// Three results, decided where it bites:
//   WALL OR FLOOR    you are flung at it: jpalomo's Hook_HitWall thrust, number for number, and your momentum is yours
//   LEDGE LIP        no longer a result of its own (owner 2026-12-07 09:20, "Fling, then assist at lip"): every wall
//                    or floor bite is jp's fling; if the fling brings your feet to a ledge's lip, a quick snap puts you
//                    up and onto it (WatchLip, TickMantle)
//   MONSTER          any live one, on the ground or in the air (owner 2026-11-24 23:23: "just make it so
//                    i fly to everything, no more yank, no more pull monsters to me. if i grapple a monster i fly to it
//                    and kick off"): you are pulled to it, and
//                    arriving IS the kick: 30 damage, knocked back, staggered, the yellow cross, KICK!, slow motion on
//                    contact, then the kick-off: away from it and up about 1.5 m (the ceiling checked every tic)
// THE KICK-CHAIN: in the air after a kick-off the hook fires again (Aim Assist snaps it only to the monsters the double
// jump marked, the one nearest the off hand's line inside ASSIST_CONE; none marked or none near it: the claw flies where
// you aim, owner 2026-11-13 03:56); a monster is a kick again (chain +1, KICK! x2 ...), a wall or a
// lip lands you, nothing in reach lets you fall. Each link's slow motion is 0.3 s shorter (1.5, 1.2, 0.9, 0.6, 0.3 s).
// HANG UNTIL IT BITES (owner 2026-11-13 02:0x): a press in the air during a kick-chain hangs you where you are from the
// press (no falling, full speed in slow motion) until the claw bites; then the bite plays as built. "If fired hook misses
// or does not bite, we drop": the end of its reach or the sky ends the hang. A second press while hanging reels the
// claw in. Either way: CHAIN CANCELLED (owner 03:08): the chain ends, "Chain Cancelled!" under RSQ SlowMo's world bar,
// and you fall in slow motion until you land (g2.slow asked again every tic of the fall, CANCEL_KEEP tics each).
// THE DIZZY STUN (owner 03:56): a kicked monster is stunned for that link's slow motion (at least KICK_STAGGER), with
// RSQ Melee's chicks and stars circling its head (RSQML_Service "dizzy"; without RSQ Melee, the stun alone).
// THE DOUBLE JUMP: one per kick-off; jump in the air for more air and +0.5 s ("DoubleJump!"), and up to 5 monsters in
// reach get a time marker (+0.25 s nearer, +0.5 s farther) that hooking them pays.
// THE AIR SPIKE (back, owner 2026-11-27: "Bring it back": "The spike works again during the fly-to and right after the
// kick. ... The pull-to-you, Scorpion Pull and Yank Picks stay gone, and their unused code is deleted."): while you are
// IN THE AIR and flying to a hooked monster, or within KICK_STAGGER tics after kicking one, both hands swung down hard
// together (3 m/s, anything in them) spike that monster straight down; you hang until it hits the floor; RSQ Grenade's
// Neon Crescent goes off there, with blood, fire and a shockwave, and RSQ SlowMo's Grapple-Slam slows your descent.
// On the ground the swing does nothing. Not on a guarded miniboss (as its kick: nothing moves it).
//
// RUNS AT FULL SPEED IN SLOW MOTION: the claw's flight is stepped in WorldTick; the claw and the effects are "rsq..." classes (RSQ SlowMo runs them in real time),
// monsters on the hook are moved by position (a pushed velocity would be scaled by the world's clock), and every tic the
// hook moves you it asks RSQ SlowMo for full-speed movement ("g2.fullspeed") before it sets your velocity.
//
// NETPLAY: the press carries the off hand's pose (input.zs). The one gesture (the air spike's swing) reads the hands
// in play, which are real only for the machine's own player: single player.
class RSQGR_Core : EventHandler
{
	// THE MODES. Their NUMBERS are what the service answers as "g2.mode", so the three that are left keep the numbers
	// they had; 1, 2, 3 and 7 (GET OVER HERE, the air pull, the air hold, Scorpion Pull's hold)
	// went with the pull-to-you (owner 2026-11-24 "no more yank, no more pull monsters to me"; their code deleted
	// 2026-11-27, "their unused code is deleted") and are never answered now.
	enum EMode
	{
		M_NONE = 0,
		M_SPIKE = 4,      // spiked: it falls, you hang
		M_PULL = 5,       // you on your way to a monster (arriving is the kick)
		M_MANTLE = 6      // the snap up and onto a ledge's lip (owner 2026-12-07: about a quarter second)
	}

	// THE NUMBERS (owner 2026-11-13 00:2x where he gave them; the rest chosen, README "Chosen, not specified")
	const KICK_DAMAGE = 30;        // as RSQ Melee's Ground Pound
	const KICK_STAGGER = 15;       // Ground Pound's stagger, tics
	const KICK_UP_M = 1.5;         // the kick-off's rise, metres
	const WHOOSH_TICS = 4.0;       // the boot's whoosh: this many tics of the pull from its face
	const KICK_OUT = 8.0;          // the kick-off's speed away from the monster, units a tic (chosen)
	const DJ_UP_M = 1.5;           // the double jump's rise, metres (chosen: as the kick-off)
	const SLOW_FIRST = 1.5;        // the first link's slow motion, seconds
	const SLOW_STEP = 0.3;         // each next link's, that much shorter
	const DJ_TICS = 18;            // +0.5 s
	// (The apex hover, a slow asked at the top of a kick-off or double jump, was switched off 2026-11-24, owner: "im not
	// sure we should hover", and removed 2026-12-07 with its console setting rsqgr_apex_hover.)
	const MARK_MAX = 5;
	const MARK_NEAR_TICS = 9;      // +0.25 s
	const MARK_FAR_TICS = 18;      // +0.5 s
	const ASSIST_CONE = 10.0;      // degrees round the off hand's line (chosen)
	const PULL_MIN = 20.0;         // the slowest a pull to a monster goes, units a tic (chosen; jp: distance / 12)
	const PULL_KEEP = 16.0;        // a pull that ends with no kick leaves you at most this fast (about Doom's run speed)
	const PULL_KEEP_UP = 4.0;      // ... rising at most this fast
	const PULL_KEEP_DOWN = 8.0;    // ... and falling at most this fast (under ZDoom's falling-damage 19)
	const LIP = 40.0;              // a wall bite this close under the top of a step is a ledge lip (chosen); the snap's
	                               // feet-under-the-top margin too (owner 2026-12-07 "his feet come within a small margin")
	// THE LIP ASSIST (owner 2026-12-07 09:20, "Fling, then assist at lip" and "Quick snap"; numbers chosen unless said)
	const LIP_AHEAD = 8.0;         // the look for a lip: your radius + this tic's move + this, at your feet
	const LIP_FACE = 0.5;          // ... toward the lip within 60 degrees of head-on (a graze along a lip is not reaching it)
	const LIP_FLOOR = 18;          // on the floor this long (0.5 s) after the fling put you down, or stopped, it is spent
	const SNAP_TICS = 9;           // the snap: "about a quarter second (~8-9 tics)" (owner)
	const SNAP_UP = 4;             // ... its first tics pop you up to the top; the rest carry you in over the lip
	const SNAP_KEEP = 8.0;         // ... and your momentum's direction is given back, at most this fast (KICK_OUT's speed)
	// THE AIR SPIKE IS OFF (owner 2026-12-15 15:32: "air spike doesn't work ... just change it to be a extra strong
	// ground pound because that actually works. let's double the radius and effects when coming down from high"): the
	// same swing, both hands down hard in the air, is RSQ Melee's Ground Pound in the air now (Melee twohand.zs Pound).
	// The spike's code below is not called while this is 0.
	const SPIKE_ON = 0;
	const SPIKE_MPS = 3.0;         // both hands down at least this fast
	const SPIKE_FALL = 30.0;       // the spiked monster's fall, units a tic (chosen)
	const SHOCK_R = 160.0;         // the shockwave's reach (chosen)
	const OG_HOLD = 16;            // jp's claw stays shut 16 tics after a wall bite (CCLW A 16)
	const FLY_SPEED = 40.0;        // jp's HookShot: FastProjectile, Speed 40 (units a tic: about 41 m a second)
	const FLY_RADIUS = 10.0;       // ... Radius 10
	const FLY_HEIGHT = 14.0;       // ... Height 14
	const CANCEL_KEEP = 6;         // Chain Cancelled's fall: each tic's g2.slow ask, tics (the slow ends this long after you land)
	const RGB_KICK = 0xFFC83C;
	const RGB_MARK = 0x60E0FF;

	int mode[MAXPLAYERS];
	int modeAge[MAXPLAYERS];
	RSQGR_Claw claw[MAXPLAYERS];   // the claw whose bite is playing (or was last)
	Array<RSQGR_Claw> flyers;      // claws in flight, every player's
	int clawIds;
	Actor victim[MAXPLAYERS];
	bool vNoGrav[MAXPLAYERS];      // the spiked victim's own NOGRAVITY, given back
	Actor spikeMon[MAXPLAYERS];    // the monster you just kicked: the air spike's window after the kick (owner 2026-11-27)
	int spikeUntil[MAXPLAYERS];    // ... open through this tic (level.maptime)
	double pSpeed[MAXPLAYERS], pBest[MAXPLAYERS];
	bool pWhoosh[MAXPLAYERS];      // this pull's boot whoosh has played (the owner's sounds, 2026-11-16)
	int pStuck[MAXPLAYERS];
	Vector3 lStand[MAXPLAYERS];    // the snap's spot on top (lTop its height)
	double lTop[MAXPLAYERS];
	bool lipWatch[MAXPLAYERS];     // a world bite's fling is under way: watch for a lip at your feet (WatchLip)
	int lipFrom[MAXPLAYERS];       // ... from the tic after this one (the bite's)
	int lipFloor[MAXPLAYERS];      // ... tics on the floor since the fling put you down
	bool lCand[MAXPLAYERS];        // the bitten ledge (LedgeSpot at the bite): the candidate lip
	double lcTop[MAXPLAYERS];      // ... its top
	Vector2 lAim[MAXPLAYERS];      // ... and a point on it to look toward
	Vector2 sDir[MAXPLAYERS];      // the snap: your momentum's direction
	double sKeep[MAXPLAYERS];      // ... the speed given back on top
	double sZ0[MAXPLAYERS];        // ... the height it started from
	bool hanging[MAXPLAYERS];
	double hangZ[MAXPLAYERS];
	bool airWait[MAXPLAYERS];      // hanging for a claw fired in the air in a kick-chain, until it bites (or misses)
	int waitFrom[MAXPLAYERS];
	bool cancelFall[MAXPLAYERS];   // Chain Cancelled: falling in slow motion until you land
	bool flung[MAXPLAYERS];        // the hook sent you into the air: full speed and comfort until you land
	int flingTic[MAXPLAYERS];      // the tic of the last world bite's fling (AirTick: not a landing on that tic)
	// the kick-chain
	int chain[MAXPLAYERS];
	int bestChain[MAXPLAYERS];
	bool airChain[MAXPLAYERS];     // in the air after a kick-off, until you land
	bool djReady[MAXPLAYERS];
	bool djUsed[MAXPLAYERS];       // the plain double jump (DOUBLE JUMP ALWAYS) is spent until you land
	bool rising[MAXPLAYERS];
	bool ceilCut[MAXPLAYERS];
	int lastKick[MAXPLAYERS];
	int kicks[MAXPLAYERS];
	int prevButtons[MAXPLAYERS];
	// the hands, last three tics (map units against the body): main 0..2, off 3..5
	Vector3 hist[MAXPLAYERS * 6];
	int histN[MAXPLAYERS];
	int histAt[MAXPLAYERS];
	// the time markers
	Array<Actor> markOn;
	Array<int> markPn, markTics;
	// what happened (service.zs)
	Array<String> evName;
	Array<int> evTic, evPn;
	int evCount[MAXPLAYERS];
	Array<Actor> recMon;
	Array<int> recKick, recSpike, recBy;
	transient RSQGR_Tracer tracer;

	static RSQGR_Core Get() { return RSQGR_Core(RSQGR_CvKeep.Handler("RSQGR_Core")); }

	override void WorldLoaded(WorldEvent e)
	{
		Migrate();
		for (int i = 0; i < MAXPLAYERS; i++) { lastKick[i] = -1; }
	}

	// SETTINGS GENERATIONS, each once (rsqgr_cfgver; FindCVar, the values the config saves), as RSQ Distance Grab's.
	// 1 (2026-12-14b, owner: the Grapple "fires from the off hand", he wants the MAIN hand): Hook Hand's default is now
	// Main Hand; a saved 0 (the old default, written to every config that ran it) moves to 1, once. Chosen later, it stays.
	static void Migrate()
	{
		let ver = RSQGR_CvKeep.Find("rsqgr_cfgver");
		if (!ver) return;
		if (ver.GetInt() < 1)
		{
			let c = RSQGR_CvKeep.Find("rsqgr_hand"); if (c && c.GetInt() == 0) c.SetInt(1);
			ver.SetInt(1);
		}
	}

	void Log(int pn, String s)
	{
		if (RSQGR_Util.Debug()) Console.Printf("T_G2 t%d p%d %s", level.maptime, pn, s);
	}

	// ---- what happened, for the service ---------------------------------------------------------------------------
	void Event(int pn, String name, Actor about = null)
	{
		evName.Push(name); evTic.Push(level.maptime); evPn.Push(pn);
		if (evName.Size() > 64) { evName.Delete(0); evTic.Delete(0); evPn.Delete(0); }
		if (pn >= 0 && pn < MAXPLAYERS) evCount[pn]++;
		Log(pn, "EVENT " .. name .. (about ? " " .. about.GetClassName() : ""));
	}
	int Rec(Actor a)
	{
		for (int i = 0; i < recMon.Size(); i++) if (recMon[i] == a) return i;
		if (recMon.Size() >= 64)
			for (int i = recMon.Size() - 1; i >= 0; i--)
				if (!recMon[i]) { recMon.Delete(i); recKick.Delete(i); recSpike.Delete(i); recBy.Delete(i); }
		recMon.Push(a); recKick.Push(-1); recSpike.Push(-1); recBy.Push(-1);
		return recMon.Size() - 1;
	}

	// ---- the press: the claw is fired --------------------------------------------------------------------------
	// THE CLAW FLIES, like jpalomo's (owner 2026-11-13 01:xx): his HookShot is a FastProjectile, Speed 40, Radius 10,
	// Height 14, that lives 10 frames x 2 tics (jp_original/decorate.txt) -- 40 units a tic (about 41 m a second) out to
	// the reach (780 units, about 23 m: 20 tics). It bites where it arrives; at the end of its reach it comes back empty.
	// A PRESS WHILE A CLAW FLIES does what jp's does: his Hook_Check (hook.acs) fires a new HookShot on every fresh press
	// with no check for one in the air, so a second claw flies too, and each acts on what it reaches. Here: a claw that
	// arrives while an earlier bite is still playing (a pull, a spike, a ledge) lets go and comes back; a press while
	// the hook is busy is ignored as before.
	void Fire(int pn, Vector3 org, Vector3 dir)
	{
		let pmo = players[pn].mo;
		if (!pmo || pmo.health <= 0) return;
		// CANCEL: a press while you hang for a claw reels it in and cancels the chain (owner 2026-11-13 03:08)
		if (airWait[pn]) { CancelHang(pn, pmo); return; }
		int m = mode[pn];
		// every mode left is busy (the yank a new press let go of went 2026-11-27 with the pull-to-you: owner "no more yank")
		if (m != M_NONE)
		{
			Log(pn, String.Format("press ignored: the hook is busy (mode %d)", m));
			return;
		}

		bool air = !RSQGR_Util.OnGround(pmo);
		double range = RSQGR_Util.Range();
		if (air && rsqgr_aim_assist)
		{
			double off;
			Actor t;
			[t, off] = AssistTarget(pmo, org, dir, range);
			if (t)
			{
				dir = (RSQGR_Util.Mid(t) - org).Unit();
				Log(pn, String.Format("aim assist: snapped %.1f degrees to marked %s", off, t.GetClassName()));
			}
			else Log(pn, "aim assist: no marked monster near your line: the claw flies where you aim");
		}
		pmo.A_StartSound("rsqgr/fire", CHAN_AUTO, CHANF_OVERLAP);
		// 2026-12-12 code read: claws stacked -- every claw already bitten and held or coming back to the hand kept its
		// whole chain laid every tic while the new one flew. Those are only for show by now (a press is ignored while a
		// pull, a snap or a spike plays, so none of them is moving you), so a new press takes them away. Claws still
		// ONE CLAW AT A TIME (owner 2026-12-15: "firing a second cancels the one in play"): a claw still flying goes too, so
		// a new press always replaces the last one (it was jp's "another claw flies as well").
		let ci = ThinkerIterator.Create("RSQGR_Claw");
		Array<RSQGR_Claw> spent;
		RSQGR_Claw oc;
		while ((oc = RSQGR_Claw(ci.Next()))) if (oc.pn == pn) spent.Push(oc);
		for (int i = 0; i < spent.Size(); i++) { if (claw[pn] == spent[i]) claw[pn] = null; spent[i].Destroy(); }
		for (int i = flyers.Size() - 1; i >= 0; i--) if (!flyers[i] || flyers[i].pn == pn) flyers.Delete(i);
		int already = spent.Size();
		let c = RSQGR_Claw.Launch(pmo, pn, org, dir, range, ++clawIds);
		if (!c) return;
		flyers.Push(c);
		Log(pn, String.Format("FIRE claw #%d from (%.0f %.0f %.0f) dir (%.2f %.2f %.2f) %s: flies %.0f a tic out to %.0f%s", c.clawId, org.x, org.y, org.z, dir.x, dir.y, dir.z,
			air ? "in the air" : "on the ground", FLY_SPEED, range, already > 0 ? String.Format(" (%d earlier claw%s canceled)", already, already > 1 ? "s" : "") : ""));
		// HANG UNTIL IT BITES: fired in the air during a kick-chain, you hang where you are from this press
		if (air && airChain[pn])
		{
			c.hangOn = true;
			if (!airWait[pn])
			{
				airWait[pn] = true;
				waitFrom[pn] = level.maptime;
				HangStart(pn);
				rising[pn] = false;
				FullSpeed(pmo);
				pmo.player.keepmomentum = true;
				pmo.vel = (0, 0, 0);
			}
			Log(pn, String.Format("HANG: fired in the air in kick-chain %d: you hang at z %.1f until claw #%d bites", chain[pn], hangZ[pn], c.clawId));
			Event(pn, "hang");
		}
	}

	// THE HANG IS OVER: a claw you were hanging for bit. The bite plays as built from here (a pull, a fling or a ledge
	// moves you); any other claw still flying from the hang no longer holds you up. (A spike's own hang is not ended.)
	void WaitBit(int pn, RSQGR_Claw c)
	{
		if (!c.hangOn) return;
		c.hangOn = false;
		if (!airWait[pn]) return;
		airWait[pn] = false;
		for (int i = 0; i < flyers.Size(); i++) if (flyers[i] && flyers[i].pn == pn) flyers[i].hangOn = false;
		int m = mode[pn];
		if (m != M_SPIKE) HangEnd(pn);
		let pmo = players[pn].mo;
		Log(pn, String.Format("HANG over: claw #%d bit after %d tics of hanging (z %.1f, held at %.1f): the bite plays", c.clawId, level.maptime - waitFrom[pn], pmo ? pmo.Pos.z : 0, hangZ[pn]));
	}

	// NO CLAW YOU HANG FOR IS STILL FLYING (it reached the end of its reach, or the sky, or it is gone): "we drop". The hang
	// ends, you fall, and the kick-chain ends as it does on landing.
	void CheckWait(int pn, PlayerPawn pmo)
	{
		if (!airWait[pn]) return;
		for (int i = 0; i < flyers.Size(); i++)
		{
			let f = flyers[i];
			if (f && !f.bDestroyed && f.pn == pn && f.hangOn && f.Flying()) return;
		}
		airWait[pn] = false;
		HangEnd(pn);
		Log(pn, String.Format("HANG over: no claw bit (a miss) after %d tics of hanging: you fall from z %.1f", level.maptime - waitFrom[pn], pmo.Pos.z));
		ChainCancel(pn, pmo, "MISS IN THE AIR");
	}

	// A PRESS WHILE HANGING: every claw you hang for comes back, the hang ends, the chain is cancelled
	void CancelHang(int pn, PlayerPawn pmo)
	{
		int n = 0;
		for (int i = 0; i < flyers.Size(); i++)
		{
			let f = flyers[i];
			if (!f || f.bDestroyed || f.pn != pn || !f.hangOn) continue;
			f.hangOn = false;
			if (f.Flying()) { f.Back(); n++; }
		}
		airWait[pn] = false;
		HangEnd(pn);
		Log(pn, String.Format("HANG over: a press while hanging (after %d tics): %d claw%s reeled in, you fall from z %.1f", level.maptime - waitFrom[pn], n, n == 1 ? "" : "s", pmo.Pos.z));
		ChainCancel(pn, pmo, "CANCEL PRESS");
	}

	// CHAIN CANCELLED: the chain ends, the words under the world bar, and the fall is in slow motion until you land
	void ChainCancel(int pn, PlayerPawn pmo, String why)
	{
		EndChain(pn, why);
		cancelFall[pn] = true;
		flung[pn] = false;      // the kick-off's full-speed air is over: your fall slows with the world (RSQ SlowMo's Slow Me Too)
		int r = RSQGR_Util.SlowMo("g2.slow", "Chain Canceled!", CANCEL_KEEP, pmo);
		Log(pn, String.Format("CHAIN CANCELED (%s): falling in slow motion from z %.1f (floor %.1f), g2.slow -> %d", why, pmo.Pos.z, pmo.floorz, r));
		Event(pn, "chain.cancel");
	}

	// the kick-chain ends (you landed, or a claw fired from the hang bit nothing)
	void EndChain(int pn, String why)
	{
		if (airChain[pn])
		{
			Log(pn, String.Format("%s: the kick-chain ends at %d", why, chain[pn]));
			Event(pn, "chain.end");
			ClearMarkers(pn);
		}
		chain[pn] = 0;
		airChain[pn] = false;
		TellMelee(pn);
		djReady[pn] = false;
	}

	// ONE TIC OF FLIGHT (every claw in the air, at the top of WorldTick, so a bite's result plays the same tic): jp's
	// FastProjectile, 40 units along its line, stopped by the first wall, floor, ceiling or monster in that step. A monster
	// is touched as his projectile touches one (his claw's radius 10 and height 14 against its box), a wall by the hook's
	// tracer (blocking lines, the floor and ceiling). The sky is a miss. Runs in WorldTick, so at full speed in slow motion.
	void StepFlight()
	{
		for (int i = flyers.Size() - 1; i >= 0; i--)
		{
			let c = flyers[i];
			if (!c || c.bDestroyed || !c.Flying()) { flyers.Delete(i); continue; }
			int pn = c.pn;
			let pmo = players[pn].mo;
			if (!pmo || pmo.health <= 0) { flyers.Delete(i); c.Destroy(); continue; }
			c.flyTics++;
			double step = min(FLY_SPEED, c.flyMax - c.flown);
			Vector3 p0 = c.Pos, dir = c.flyDir;
			if (!tracer) tracer = new("RSQGR_Tracer");
			tracer.shooter = pmo;
			bool hit = tracer.Trace(p0, level.PointInSector(p0.xy), dir, step, TRACE_HitSky, RSQGR_Tracer.WALLMASK, false, pmo);
			int ht = TRACE_HitNone;
			if (hit) ht = tracer.Results.HitType;
			double limit = (hit && ht != TRACE_HitNone) ? tracer.Results.Distance : step;
			// his claw's box against the monsters along this step (a line alone would slip past an edge his claw touches)
			double s;
			Actor mon;
			[mon, s] = SweptBite(pmo, p0, dir, limit);
			if (mon)
			{
				Vector3 at = p0 + dir * s;
				c.flown += s;
				flyers.Delete(i);
				LogFly(pn, c, at, String.Format("BITES %s", mon.GetClassName()));
				ArriveMonster(pn, pmo, c, at, mon);
				continue;
			}
			if (hit && ht == TRACE_HitActor)
			{
				Vector3 at = tracer.Results.HitPos;
				c.flown += tracer.Results.Distance;
				flyers.Delete(i);
				LogFly(pn, c, at, String.Format("BITES %s", tracer.Results.HitActor.GetClassName()));
				ArriveMonster(pn, pmo, c, at, tracer.Results.HitActor);
				continue;
			}
			if (hit && (ht == TRACE_HitWall || ht == TRACE_HitFloor || ht == TRACE_HitCeiling))
			{
				Vector3 at = tracer.Results.HitPos;
				c.flown += tracer.Results.Distance;
				flyers.Delete(i);
				LogFly(pn, c, at, ht == TRACE_HitWall ? "BITES a wall" : ht == TRACE_HitFloor ? "BITES the floor" : "BITES the ceiling");
				ArriveWorld(pn, pmo, c, at, dir, ht, tracer.Results.HitLine, tracer.Results.Side);
				continue;
			}
			if (hit && (ht == TRACE_HasHitSky || ht == TRACE_CrossingPortal))
			{
				c.SetOrigin(tracer.Results.HitPos, true);
				c.flown += tracer.Results.Distance;
				flyers.Delete(i);
				LogFly(pn, c, c.Pos, "the sky (or a portal): a miss");
				Missed(pn, c);
				continue;
			}
			c.SetOrigin(p0 + dir * step, true);
			c.flown += step;
			if (c.flown >= c.flyMax - 0.01)
			{
				flyers.Delete(i);
				LogFly(pn, c, c.Pos, "the end of its reach: nothing bitten");
				Missed(pn, c);
				continue;
			}
			LogFly(pn, c, c.Pos, "flying");
		}
	}

	void LogFly(int pn, RSQGR_Claw c, Vector3 at, String what)
	{
		if (!RSQGR_Util.Debug()) return;   // Log prints nothing then: the line is not built (performance, 2026-11-27: every flight tic)
		Log(pn,String.Format("claw #%d tic %d at (%.1f %.1f %.1f), flown %.1f: %s", c.clawId, c.flyTics, at.x, at.y, at.z, c.flown, what));
	}

	// the first monster his claw's box (radius 10, height 14) touches along from + dir * [0, limit]: the distance along
	Actor, double SweptBite(PlayerPawn pmo, Vector3 p0, Vector3 dir, double limit)
	{
		if (limit <= 0) return null, 0;
		Vector3 mid = p0 + dir * (limit * 0.5);
		let it = BlockThingsIterator.CreateFromPos(mid.x, mid.y, mid.z, limit + 64, limit * 0.5 + FLY_RADIUS + 8, false);
		Actor best = null;
		double bestS = limit;
		double hh = FLY_HEIGHT * 0.5;
		while (it.Next())
		{
			let a = it.thing;
			if (!RSQGR_Util.Biteable(a, pmo)) continue;
			double r = a.radius + FLY_RADIUS;
			// across: where the line is within r of its middle
			Vector2 w = p0.xy - a.Pos.xy;
			Vector2 dxy = dir.xy;
			double qa = dxy dot dxy, qb = 2 * (w dot dxy), qc = (w dot w) - r * r;
			double s0, s1;
			if (qa < 1e-9)
			{
				if (qc > 0) continue;
				s0 = -1e9; s1 = 1e9;
			}
			else
			{
				double disc = qb * qb - 4 * qa * qc;
				if (disc < 0) continue;
				double sq = sqrt(disc);
				s0 = (-qb - sq) / (2 * qa); s1 = (-qb + sq) / (2 * qa);
			}
			// up and down: where his claw's height overlaps its height
			double lo = a.Pos.z - hh, hi = a.Pos.z + a.Height + hh;
			double z0, z1;
			if (abs(dir.z) < 1e-9)
			{
				if (p0.z < lo || p0.z > hi) continue;
				z0 = -1e9; z1 = 1e9;
			}
			else
			{
				z0 = (lo - p0.z) / dir.z; z1 = (hi - p0.z) / dir.z;
				if (z0 > z1) { double t = z0; z0 = z1; z1 = t; }
			}
			double enter = max(max(s0, z0), 0.0), leave = min(min(s1, z1), limit);
			if (enter > leave || enter >= bestS) continue;
			best = a;
			bestS = enter;
		}
		return best, bestS;
	}

	// nothing in reach: it comes back empty
	void Missed(int pn, RSQGR_Claw c)
	{
		c.Back();
		Log(pn, String.Format("MISS: claw #%d reached nothing in %d tics (%.0f units): it comes back", c.clawId, c.flyTics, c.flown));
		Event(pn, "miss");
	}

	// the hook is ready for a press: no bite playing and no hang (input.zs RSQGR_AimDot)
	bool Idle(int pn) { return pn >= 0 && pn < MAXPLAYERS && mode[pn] == M_NONE && !airWait[pn]; }

	// a claw that arrives while an earlier bite still plays lets go (see Fire)
	bool Busy(int pn, RSQGR_Claw c)
	{
		if (mode[pn] == M_NONE) return false;
		c.Back();
		Log(pn, String.Format("claw #%d arrived while the hook is busy (mode %d): it lets go and comes back", c.clawId, mode[pn]));
		return true;
	}

	// the claw that bit is the one the result plays on; an earlier one still held with no timer of its own lets go
	void TakeClaw(int pn, RSQGR_Claw c)
	{
		let old = claw[pn];
		if (old && old != c && old.Held() && old.holdTics <= 0) old.Back();
		claw[pn] = c;
	}

	// IT BIT A MONSTER: you fly to it and kick (one event, bite.monster, since 2026-12-07: light or heavy only named it)
	void ArriveMonster(int pn, PlayerPawn pmo, RSQGR_Claw c, Vector3 at, Actor v)
	{
		WaitBit(pn, c);
		if (Busy(pn, c)) return;
		c.Bite(at, v);
		TakeClaw(pn, c);
		bool air = !RSQGR_Util.OnGround(pmo);
		pmo.A_StartSound("rsqgr/hit/flesh", CHAN_AUTO, CHANF_OVERLAP);
		MarkerHooked(pn, v);
		Log(pn, String.Format("bite %s after %d tics, %.0f units out: you fly to it and kick", v.GetClassName(), c.flyTics, c.flown));
		Event(pn, "bite.monster", v);
		// YOU FLY TO EVERY MONSTER (owner 2026-11-24 23:23: "just make it so i fly to everything, no more yank, no more pull
		// monsters to me. if i grapple a monster i fly to it and kick off"): every bite is a pull to it and a kick, whatever
		// the monster, on the ground or in the air. Scorpion Pull, Yank Picks and GET OVER HERE are gone (their rows too; their
		// code too, owner 2026-11-27: "their unused code is deleted"). The air spike is back, in TickPull and KickSpike.
		StartPull(pn, v);
	}

	// IT BIT THE WORLD: a wall, a floor, a ceiling -- jp's fling, every time. FLING, THEN ASSIST AT LIP (owner 2026-12-07
	// 09:20): the ledge no longer starts at the bite. Before, a bite on a step's face within LIP of its top (or on a high
	// floor's top), at any range, switched to a slow carry: 2 units a tic across and up to 12 up while under the top, then
	// across with no rise above it, so gravity kept dropping you back under and the two alternated -- "it raises me
	// vertically then slowly horizontally" (owner) -- and it gave up after 45 tics. jp's hook (hook.acs Hook_HitWall) has
	// no ledge mode at all: one shove on every bite. Now every bite is that shove, and a bitten ledge is only remembered
	// as the candidate lip the fling may bring you to (WatchLip); the snap happens there, if you get there.
	void ArriveWorld(int pn, PlayerPawn pmo, RSQGR_Claw c, Vector3 at, Vector3 dir, int ht, Line ln, int side)
	{
		WaitBit(pn, c);
		if (Busy(pn, c)) return;
		Vector3 bite = at - dir * 1.0;
		c.Bite(bite, null);
		TakeClaw(pn, c);
		pmo.A_StartSound("rsqgr/hit/terrain", CHAN_AUTO, CHANF_OVERLAP);
		Log(pn, String.Format("bite: %s after %d tics, %.0f units out", ht == TRACE_HitWall ? "a wall" : ht == TRACE_HitFloor ? "the floor" : "the ceiling", c.flyTics, c.flown));
		c.holdTics = c.age + OG_HOLD;
		Fling(pmo, at - dir * 15.0);
		flung[pn] = true;
		flingTic[pn] = level.maptime;
		Event(pn, ht == TRACE_HitWall ? "bite.wall" : ht == TRACE_HitFloor ? "bite.floor" : "bite.ceiling");
		double top;
		Vector3 stand;
		bool ledge;
		[ledge, top, stand] = LedgeSpot(pmo, ht, ln, side, at, dir);
		lipWatch[pn] = true;
		lipFrom[pn] = level.maptime;
		lipFloor[pn] = 0;
		lCand[pn] = ledge;
		if (ledge)
		{
			lcTop[pn] = top;
			lAim[pn] = stand.xy;
			Log(pn, String.Format("bite: a LEDGE, top %.0f (feet at %.0f): the candidate lip, if the fling brings you there", top, pmo.Pos.z));
			Event(pn, "bite.ledge");
		}
	}

	// AIM ASSIST (in the air): the valid target nearest the off hand's line, inside ASSIST_CONE, in sight
	Actor, double AssistTarget(PlayerPawn pmo, Vector3 org, Vector3 dir, double range)
	{
		Actor best = null;
		double bestOff = ASSIST_CONE;
		int pn = pmo.PlayerNumber();
		// only the monsters the double jump marked for this player (owner 2026-11-13 03:56)
		for (int i = 0; i < markOn.Size(); i++)
		{
			let a = markOn[i];
			if (markPn[i] != pn || !a || a.health <= 0) continue;
			if (!RSQGR_Util.Biteable(a, pmo) || !a.bIsMonster || a.bFRIENDLY) continue;
			Vector3 to = RSQGR_Util.Mid(a) - org;
			double l = to.Length();
			if (l < 1 || l > range) continue;
			double off = acos(clamp((to / l) dot dir, -1.0, 1.0));
			if (off > bestOff) continue;
			if (!pmo.CheckSight(a, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			best = a;
			bestOff = off;
		}
		return best, bestOff;
	}

	// A LEDGE LIP WITH ROOM TO STAND: the bite is on the face of a step no more than LIP under its top (or on the top of
	// a floor higher than you can step), the top is above what you can step up, and on top there is floor at that height
	// with room for your whole height. Answers the top's height and a spot on it. Since 2026-12-07 this only names the
	// CANDIDATE lip (ArriveWorld); the snap is WatchLip's. FLOOR TOPS COUNT (owner 2026-12-07, asked and answered: "floor
	// tops count as ledges (it covers waist-to-chest-high platforms he can see the top of; a floor he's standing on
	// never qualifies since it must be above step height)"): Ledge: Floor Tops Count (rsqgr_ledge_tops, On). Off, only a
	// bite on the face under the lip names one.
	bool, double, Vector3 LedgeSpot(PlayerPawn pmo, int ht, Line ln, int side, Vector3 at, Vector3 dir)
	{
		double top;
		Vector2 spot;
		if (ht == TRACE_HitWall)
		{
			if (!ln || !ln.backsector || !ln.frontsector) return false, 0, (0, 0, 0);
			Sector behind = side == 0 ? ln.backsector : ln.frontsector;
			top = behind.floorplane.ZatPoint(at.xy);
			if (at.z > top + 1 || top - at.z > LIP) return false, 0, (0, 0, 0);
			Vector2 n = Inward(ln, side);
			if (n.Length() < 0.5) return false, 0, (0, 0, 0);
			spot = at.xy + n * (pmo.radius + 4);
		}
		else if (ht == TRACE_HitFloor)
		{
			if (!rsqgr_ledge_tops) return false, 0, (0, 0, 0);
			top = at.z;
			spot = at.xy;
		}
		else return false, 0, (0, 0, 0);
		if (top <= pmo.Pos.z + pmo.MaxStepHeight + 1) return false, 0, (0, 0, 0);
		if (NoRoom(pmo, spot, top) != "") return false, 0, (0, 0, 0);
		return true, top, (spot.x, spot.y, top);
	}

	// the unit normal of a line into the sector behind the side that was hit (zero for a line of no length)
	static Vector2 Inward(Line ln, int side)
	{
		Vector2 n = (-ln.delta.y, ln.delta.x);         // into the back sector
		if (side != 0) n = -n;
		double l = n.Length();
		return l < 0.001 ? (0, 0) : n / l;
	}

	// LedgeSpot's standing-room test, shared with the lip assist: floor at the top's height there, and room for your
	// whole height under its ceiling. "" when there is room, else why not.
	String NoRoom(PlayerPawn pmo, Vector2 spot, double top)
	{
		Sector s = level.PointInSector(spot);
		double fz = s.floorplane.ZatPoint(spot), cz = s.ceilingplane.ZatPoint(spot);
		if (abs(fz - top) > 2) return String.Format("the floor there is at %.0f, not the top's %.0f", fz, top);
		if (cz - fz < pmo.Height) return String.Format("the ceiling there is %.0f over the top (you need %.0f)", cz - fz, pmo.Height);
		return "";
	}

	// a solid thing (a monster, a barrel, a pillar) where your body would stand on top
	Actor ThingOnSpot(PlayerPawn pmo, Vector2 spot, double top)
	{
		let it = BlockThingsIterator.CreateFromPos(spot.x, spot.y, top, pmo.Height, pmo.radius, false);
		while (it.Next())
		{
			let a = it.thing;
			if (!a || a == pmo || !a.bSOLID || a.bNOBLOCKMAP) continue;
			if (abs(a.Pos.x - spot.x) >= a.radius + pmo.radius || abs(a.Pos.y - spot.y) >= a.radius + pmo.radius) continue;
			if (a.Pos.z >= top + pmo.Height || a.Pos.z + a.Height <= top) continue;
			return a;
		}
		return null;
	}

	// ---- the lip assist (owner 2026-12-07 09:20: "Fling, then assist at lip", "Quick snap") ------------------------
	// WHILE A WORLD BITE'S FLING IS UNDER WAY (from the tic after the bite, in the air, and on the floor while its slide
	// carries you: until you stop, or LIP_FLOOR tics -- a mostly level fling lands in a few tics and slides the rest of
	// the way to the face, rig 2026-12-07): each tic one short trace at your feet. If
	// it meets the face of a step whose top is no more than LIP over your feet, with room to stand on top, the snap
	// starts. Two looks: along the way you are moving ("a ledge he's moving toward"), and, when the bite named a ledge,
	// toward that ledge (the candidate: hitting a face kills the speed into it, so you can be stalled against the very
	// lip you were thrown at, rising along it). A lip found with no room (a low ceiling over it, a thing on the spot, a
	// line that blocks players) ends the watch: you are left to physics. One trace a tic, only while the watch is on.
	void WatchLip(int pn, PlayerPawn pmo)
	{
		if (!lipWatch[pn] || airWait[pn] || hanging[pn] || level.maptime <= lipFrom[pn]) return;
		double speed = pmo.vel.xy.Length();
		if (speed >= 1 && TryLip(pn, pmo, pmo.vel.xy / speed, speed, false)) return;
		if (lCand[pn])
		{
			Vector2 d = lAim[pn] - pmo.Pos.xy;
			double l = d.Length();
			if (l > 1 && TryLip(pn, pmo, d / l, speed, true)) return;
		}
		// the looks first: stopped dead against the face is the moment the candidate's look is for
		if (!RSQGR_Util.OnGround(pmo)) { lipFloor[pn] = 0; return; }
		if (speed < 1 || ++lipFloor[pn] > LIP_FLOOR)
		{
			lipWatch[pn] = false;
			Log(pn, String.Format("lip watch over: on the floor at z %.1f, %.1f a tic, %d tics down: the fling is spent, no lip reached", pmo.Pos.z, speed, lipFloor[pn]));
		}
	}

	// one look along u: true when it settled something (the snap started, or a blocked lip ended the watch)
	bool TryLip(int pn, PlayerPawn pmo, Vector2 u, double speed, bool cand)
	{
		if (!tracer) tracer = new("RSQGR_Tracer");
		tracer.shooter = pmo;
		double reach = pmo.radius + speed + LIP_AHEAD;
		// lines that block players stop the look as walls do (Tier middle: no lip behind a railing)
		uint mask = Line.ML_BLOCKEVERYTHING | Line.ML_BLOCKING | Line.ML_BLOCK_PLAYERS;
		if (!tracer.Trace(pmo.Pos + (0, 0, 1), pmo.CurSector, (u.x, u.y, 0), reach, TRACE_HitSky, mask, true)) return false;
		if (tracer.Results.HitType != TRACE_HitWall || tracer.Results.Tier != TIER_Lower) return false;
		Line ln = tracer.Results.HitLine;
		if (!ln || !ln.backsector || !ln.frontsector) return false;
		int side = tracer.Results.Side;
		Vector3 hit = tracer.Results.HitPos;
		Sector behind = side == 0 ? ln.backsector : ln.frontsector;
		double top = behind.floorplane.ZatPoint(hit.xy);
		if (cand && abs(top - lcTop[pn]) > 2) return false;
		Vector2 n = Inward(ln, side);
		double facing = u dot n;
		if (facing < LIP_FACE) return false;
		String look = cand ? "toward the bitten ledge" : "ahead";
		double under = top - pmo.Pos.z;
		if (under > LIP)
		{
			if (RSQGR_Util.Debug()) Log(pn, String.Format("lip %s %.0f units off, top %.0f: your feet (z %.1f, vel.z %.2f) are %.1f under it, more than %.0f: not yet", look, tracer.Results.Distance, top, pmo.Pos.z, pmo.vel.z, under, LIP));
			return false;
		}
		Vector2 spot = hit.xy + u * ((pmo.radius + 4) / facing);   // in along your way, radius + 4 past the lip square to it
		String why = NoRoom(pmo, spot, top);
		if (why == "" && pmo.ceilingz < top + pmo.Height) why = String.Format("the ceiling over you (%.0f) is too low to rise to the top", pmo.ceilingz);
		if (why == "")
		{
			let a = ThingOnSpot(pmo, spot, top);
			if (a) why = String.Format("%s stands on the spot", a.GetClassName());
		}
		if (why != "")
		{
			lipWatch[pn] = false;
			Log(pn, String.Format("LIP %s, top %.0f, feet %.1f under it: no snap, %s: left to physics", look, top, under, why));
			Event(pn, "ledge.blocked");
			return true;
		}
		lipWatch[pn] = false;
		lTop[pn] = top;
		lStand[pn] = (spot.x, spot.y, top);
		sDir[pn] = u;
		sKeep[pn] = min(speed, SNAP_KEEP);
		sZ0[pn] = pmo.Pos.z;
		SetMode(pn, M_MANTLE);
		flung[pn] = true;
		Log(pn, String.Format("LIP %s: top %.0f, feet %.1f under it (z %.1f, vel (%.2f %.2f %.2f)), %.0f units off: SNAP to (%.0f %.0f) in %d tics", look, top, under, pmo.Pos.z, pmo.vel.x, pmo.vel.y, pmo.vel.z, tracer.Results.Distance, spot.x, spot.y, SNAP_TICS));
		Event(pn, "ledge.snap");
		return true;
	}

	// JPALOMO'S WALL THRUST (jp_original/scripts/hook.acs Hook_HitWall, measured against his pk3 on the rig 11-03 by the
	// old grapple): vel.xy += (distance / 12) along his 256-step angle to the claw, vel.z += -((round(z - claw z) / 4) / 4).
	// Added, never set: your momentum is kept, and keepmomentum keeps the engine's VR momentum wipe off you.
	void Fling(PlayerPawn pmo, Vector3 hook)
	{
		Vector2 dxy = hook.xy - pmo.Pos.xy;
		int f = int(dxy.Length());
		double ang = atan2(dxy.y, dxy.x);
		if (ang < 0) ang += 360.0;
		int b = (int(ang * (65536.0 / 360.0)) >> 8) & 255;
		int zh = int(floor(pmo.Pos.z - hook.z + 0.5));
		double th = b * (360.0 / 256.0);
		FullSpeed(pmo);
		pmo.player.keepmomentum = true;
		pmo.vel.xy += (cos(th), sin(th)) * (f / 12);
		pmo.vel.z += -((zh / 4) / 4.0);
		Log(pmo.PlayerNumber(), String.Format("FLING (jp): f %d b %d zh %d -> vel (%.2f %.2f %.2f)", f, b, zh, pmo.vel.x, pmo.vel.y, pmo.vel.z));
	}

	// ---- the modes ------------------------------------------------------------------------------------------------
	void SetMode(int pn, int m) { mode[pn] = m; modeAge[pn] = 0; pStuck[pn] = 0; TellMelee(pn); }

	// THE GRAPPLE TELLS RSQ MELEE WHAT ITS HOOK IS DOING (work order item 17, 2026-12-23; Melee core.zs THE GRAPPLE, TOLD).
	// Melee asked this mod two things by name every tic ("g2.mode", "g2.air"), to keep a hand on the hook from being read
	// as a punch. They are said instead, the moment either changes (this machine's player: the one Melee reads hands
	// for), and once a second as a hello: a Melee that has not heard for two seconds asks as before, and one from
	// before this ignores the word. intArg: 1 the hook is working (mode above 0), 2 in the air after a kick-off.
	transient Service meleeSvc;
	transient int meleeLook;
	void TellMelee(int pn)
	{
		if (pn != consoleplayer || pn < 0 || pn >= MAXPLAYERS) return;
		if (!meleeSvc && gametic >= meleeLook)
		{
			meleeLook = gametic + 35;
			let it = RSQGR_Lookup.Find("RSQML_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSQML_Service') { meleeSvc = s; break; }
		}
		if (meleeSvc) meleeSvc.GetInt("told.grapple", "", (mode[pn] > 0 ? 1 : 0) | (airChain[pn] ? 2 : 0));
	}

	// THE AIR SPIKE IS BACK (owner 2026-11-27, "Bring it back": "The spike works again during the fly-to and right after
	// the kick. About 30 new lines using the spike code already there. The pull-to-you, Scorpion Pull and Yank Picks stay
	// gone, and their unused code is deleted."). GET OVER HERE, the air pull and the air hold that used to lead here are
	// deleted (StartYank, YankPoint, StepTo, TickYank, TickAirHold); the spike is now reached from two places, both only
	// while you are IN THE AIR: the fly-to (TickPull) and the window after the kick (KickSpike). The test is the one the
	// air hold had: both hands down together at SPIKE_MPS (DownSpeeds). A guarded miniboss is not spiked (as Kick: a
	// guarded one is not knocked about). On the ground nothing here runs.
	bool SpikeSwing(int pn, PlayerPawn pmo, Actor v)
	{
		if (!v || v.health <= 0 || RSQGR_Util.OnGround(pmo)) return false;
		double m0, m1;
		[m0, m1] = DownSpeeds(pn);
		if (m0 < SPIKE_MPS || m1 < SPIKE_MPS) return false;
		if (RSQGR_Util.MinibossGuarded(v))
		{
			Log(pn, String.Format("both hands down at %.2f / %.2f m/s: %s is guarded (RSQ Miniboss), no spike", m0, m1, v.GetClassName()));
			return false;
		}
		Log(pn, String.Format("AIR SPIKE: both hands down at %.2f and %.2f m/s", m0, m1));
		return true;
	}

	// SPIKED: the monster is ours until it lands (its own gravity kept to give back, as the air pull kept it), you hang
	// where you are (as you hung through the air hold), the claw lets go, and TickSpike takes it down
	void StartSpike(int pn, PlayerPawn pmo, Actor v)
	{
		spikeMon[pn] = null;
		victim[pn] = v;
		vNoGrav[pn] = v.bNOGRAVITY;
		v.bNOGRAVITY = true;
		v.vel = (0, 0, 0);
		int r = Rec(v);
		recSpike[r] = level.maptime; recBy[r] = pn;
		HangStart(pn);
		rising[pn] = false;
		FullSpeed(pmo);
		pmo.player.keepmomentum = true;
		pmo.vel = (0, 0, 0);
		SetMode(pn, M_SPIKE);
		histN[pn] = 0;
		if (claw[pn]) claw[pn].Back();
		Event(pn, "airspike", v);
	}

	// RIGHT AFTER THE KICK (owner 2026-11-27: "The spike works again during the fly-to and right after the kick"): for
	// KICK_STAGGER tics (15, 0.43 s: the least a kicked monster is held in its pain, and the smallest of the numbers
	// already here that a swing fits in) the monster you kicked can still be spiked, while you are in the air, nothing
	// else is playing and you are not hanging for a claw. A kick that killed it, and a guarded bounce, open no window.
	void KickSpike(int pn, PlayerPawn pmo)
	{
		let v = spikeMon[pn];
		if (!v || v.health <= 0 || level.maptime > spikeUntil[pn]) { spikeMon[pn] = null; return; }
		if (airWait[pn]) return;
		if (SPIKE_ON != 0 && SpikeSwing(pn, pmo, v)) StartSpike(pn, pmo, v);
	}

	void TickSpike(int pn, PlayerPawn pmo)
	{
		let v = victim[pn];
		modeAge[pn]++;
		if (!v) { SetMode(pn, M_NONE); HangEnd(pn); return; }
		v.vel = (0, 0, 0);
		v.SetZ(max(v.floorz, v.Pos.z - SPIKE_FALL));
		if (v.Pos.z > v.floorz + 0.5 && modeAge[pn] < 105) return;
		SpikeImpact(pn, pmo, v);
	}

	// ON IMPACT: RSQ Grenade's #10 Neon Crescent (by name, "g2.neon"), blood, fire, a shockwave; RSQ SlowMo's
	// Grapple-Slam for your descent ("g2.slam")
	void SpikeImpact(int pn, PlayerPawn pmo, Actor v)
	{
		Vector3 at = v.Pos;
		EndVictim(pn, "spiked into the floor");
		let spot = Actor.Spawn("RSQGR_Spot", at, NO_REPLACE);
		if (spot) spot.target = pmo;
		let gn = RSQGR_Util.Svc("RSQGN_Service");
		int neon = (gn && spot) ? gn.GetInt("g2.neon", "safe", pn + 1, 0, spot) : -2;
		for (int i = 0; i < 4; i++) v.SpawnBlood(RSQGR_Util.Mid(v), frandom[rsqgr](0, 360), KICK_DAMAGE);
		for (int i = 0; i < 6; i++)
		{
			double a = i * 60 + frandom[rsqgr](-15, 15), r = frandom[rsqgr](16, 48);
			let f = Actor.Spawn("RSQGR_Fire", at + (cos(a) * r, sin(a) * r, 0), NO_REPLACE);
			if (f) f.vel.z = frandom[rsqgr](0.5, 1.5);
		}
		RSQGR_Fx.Ring(at, SHOCK_R, 0xFFA040);
		int pushed = 0;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, 64, SHOCK_R, false);
		while (it.Next())
		{
			let o = it.thing;
			if (!o || o == v || o.player || !o.bIsMonster || o.health <= 0 || o.bFRIENDLY) continue;
			Vector2 d = o.Pos.xy - at.xy;
			double l = d.Length();
			if (l > SHOCK_R + o.radius) continue;
			if (!o.bDONTTHRUST && l > 0.5) { o.vel.xy += d / l * 6.0 * Heft(o); o.vel.z += 3.0 * Heft(o); }
			Stagger(o, KICK_STAGGER);
			pushed++;
		}
		int slam = RSQGR_Util.SlowMo("g2.slam", "", 0, pmo);
		Log(pn, String.Format("SPIKE LANDED at (%.0f %.0f %.0f): Neon Crescent g2.neon -> %d, blood x4, fire x6, shockwave pushed %d, Grapple-Slam g2.slam -> %d", at.x, at.y, at.z, neon, pushed, slam));
		SetMode(pn, M_NONE);
		HangEnd(pn);
		Event(pn, "spike.land", v);
	}

	// YOU TO A MONSTER (the fly-to): straight at its face, walls stopping you as they stop any move (the engine's own
	// collision, every tic); arriving is the kick
	void StartPull(int pn, Actor v)
	{
		let pmo = players[pn].mo;
		victim[pn] = v;
		spikeMon[pn] = null;
		HangEnd(pn);
		double dist = (FacePoint(pmo, v) - pmo.Pos).Length();
		pSpeed[pn] = max(PULL_MIN, dist / 12.0);
		pBest[pn] = dist;
		pWhoosh[pn] = false;
		SetMode(pn, M_PULL);
		flung[pn] = true;
		pmo.A_StartSound("rsqgr/loop", CHAN_AUTO, CHANF_OVERLAP);
		Log(pn, String.Format("PULL to %s: %.0f units at %.1f a tic", v.GetClassName(), dist, pSpeed[pn]));
	}

	// where your body stands to kick it: out from its middle toward you, touching it
	Vector3 FacePoint(PlayerPawn pmo, Actor v)
	{
		Vector2 d = pmo.Pos.xy - v.Pos.xy;
		if (d.Length() < 1) d = (-cos(pmo.Angle), -sin(pmo.Angle));
		Vector2 xy = v.Pos.xy + d.Unit() * (v.radius + pmo.radius + 2);
		double z = v.Pos.z + v.Height * 0.5 - pmo.Height * 0.5;
		return (xy.x, xy.y, max(z, v.floorz));
	}

	bool Touching(PlayerPawn pmo, Actor v)
	{
		if (pmo.Distance2D(v) > pmo.radius + v.radius + 6) return false;
		return pmo.Pos.z < v.Pos.z + v.Height + 8 && pmo.Pos.z + pmo.Height > v.Pos.z - 8;
	}

	void TickPull(int pn, PlayerPawn pmo)
	{
		let v = victim[pn];
		int age = ++modeAge[pn];
		if (!v || v.health <= 0)
		{
			Log(pn, "pull: it is gone before you arrived, you fall");
			victim[pn] = null; SetMode(pn, M_NONE); if (claw[pn]) claw[pn].Back();
			PullLeft(pn, pmo);
			Event(pn, "pull.lost");
			return;
		}
		// THE AIR SPIKE, DURING THE FLY-TO (owner 2026-11-27: "The spike works again during the fly-to and right after the
		// kick"): in the air, both hands down hard together spike the monster you are flying to; the pull ends there.
		// (Yank Picks' test stood here; deleted with the pull-to-you, owner 2026-11-24 "no more yank".)
		if (SPIKE_ON != 0 && SpikeSwing(pn, pmo, v)) { StartSpike(pn, pmo, v); return; }
		Vector3 d = FacePoint(pmo, v) - pmo.Pos;
		double l = d.Length();
		// THE BOOT'S WHOOSH (the owner's sounds, 2026-11-16, design/MELEE_SOUNDS.md): punch10's 108 ms lead-in, once a pull,
		// on the tic you come within WHOOSH_TICS of its face, rounded (the preview he approved began it 4 tics before the
		// kick; the whoosh lasts 3.8, so it runs into the kick); a short pull plays it on its first tic
		if (!pWhoosh[pn] && l <= pSpeed[pn] * (WHOOSH_TICS + 0.5))
		{
			pWhoosh[pn] = true;
			pmo.A_StartSound("rsqgr/whoosh", CHAN_AUTO, CHANF_OVERLAP);
			Log(pn, String.Format("SOUND whoosh: %.0f units from its face (%.1f tics at %.1f a tic)", l, l / max(pSpeed[pn], 0.1), pSpeed[pn]));
		}
		FullSpeed(pmo);
		pmo.player.keepmomentum = true;
		if (Touching(pmo, v) || l <= pSpeed[pn] || pmo.BlockingMobj == v)
		{
			if (l <= pSpeed[pn]) pmo.vel = d; else pmo.vel = (0, 0, 0);
			Log(pn, String.Format("pull arrived after %d tics (%.0f units from its face)", age, l));
			Kick(pn, pmo, v);
			return;
		}
		if (l < pBest[pn] - 0.5) { pBest[pn] = l; pStuck[pn] = 0; }
		else if (++pStuck[pn] >= 6 || age > 70)
		{
			Log(pn, String.Format("pull blocked %.0f units short (a wall in the way): you fall", l));
			victim[pn] = null; SetMode(pn, M_NONE); if (claw[pn]) claw[pn].Back();
			PullLeft(pn, pmo);
			Event(pn, "pull.blocked");
			return;
		}
		pmo.vel = d / l * pSpeed[pn];
	}

	// 2026-12-12 code read: A PULL THAT ENDS WITH NO KICK (the monster died, or a wall stopped you, or the 2 s ran out) left
	// you with the whole pull speed, set every pull tic (dist / 12, up to 65 a tic at the default Range, 170 at 2048), and
	// keepmomentum on: you sailed on past where the monster stood, flew far above a Cacodemon, slammed into the floor
	// under a monster below, then skidded. README: "ends short, and you fall". So the speed left is cut to about Doom's
	// run speed, its direction kept (some momentum, not a dead stop), rising at most PULL_KEEP_UP, falling at most
	// PULL_KEEP_DOWN; gravity does the rest.
	void PullLeft(int pn, PlayerPawn pmo)
	{
		double was = pmo.vel.Length();
		if (was > PULL_KEEP) pmo.vel = pmo.vel / was * PULL_KEEP;
		pmo.vel.z = clamp(pmo.vel.z, -PULL_KEEP_DOWN, PULL_KEEP_UP);
		Log(pn, String.Format("pull ended with no kick: speed %.1f -> vel (%.2f %.2f %.2f)", was, pmo.vel.x, pmo.vel.y, pmo.vel.z));
	}

	// THE KICK (arriving at a monster): 30 damage, knocked back, staggered, the yellow cross, KICK!, slow motion on
	// contact; then the kick-off. A guarded miniboss: the blow goes through RSQ Miniboss's own guard (no damage, its GUARD
	// shakes), no knockback, no stagger, no slow motion, no chain link -- and you bounce off it all the same.
	// THE KICK'S BRACKET (2026-12-07, FINDINGS 2026-11-27 Gun Bonsai VR F3): while the kick's DamageMobj runs, the service
	// answers "hook.dealing" 1 for this player, so RSQ Gun Bonsai VR pays its XP to the player pool and not to whatever gun
	// is in the hand (the kick's inflictor is the player himself). pn + 1; 0 none. Transient: only ever set inside a call.
	transient int dealingPn;
	void KickDamage(int pn, PlayerPawn pmo, Actor v)
	{
		dealingPn = pn + 1;
		v.DamageMobj(pmo, pmo, KICK_DAMAGE, 'Melee', DMG_THRUSTLESS);
		dealingPn = 0;
	}

	void Kick(int pn, PlayerPawn pmo, Actor v)
	{
		victim[pn] = null;
		SetMode(pn, M_NONE);
		if (claw[pn]) claw[pn].Back();
		Vector3 hitAt = RSQGR_Util.Mid(v) + ((pmo.Pos.xy - v.Pos.xy).Unit() * v.radius, 0);
		bool guarded = RSQGR_Util.MinibossGuarded(v);
		int r = Rec(v);
		recKick[r] = level.maptime; recBy[r] = pn;
		if (guarded)
		{
			int hp = v.health;
			KickDamage(pn, pmo, v);
			Log(pn, String.Format("GUARD: %s is guarded (RSQ Miniboss): health %d -> %d, bounce", v.GetClassName(), hp, v ? v.health : -1));
			Event(pn, "guard", v);
			KickOff(pn, pmo, v);
			return;
		}
		chain[pn]++;
		kicks[pn]++;
		bestChain[pn] = max(bestChain[pn], chain[pn]);
		lastKick[pn] = level.maptime;
		int hp = v.health;
		String vn = v.GetClassName();
		KickDamage(pn, pmo, v);
		bool killed = !v || v.health <= 0;
		if (v && !killed)
		{
			if (!v.bDONTTHRUST)
			{
				Vector2 d = v.Pos.xy - pmo.Pos.xy;
				double l = d.Length();
				if (l > 0.5) v.vel.xy += d / l * 4.0 * Heft(v);
				v.vel.z += 3.0 * Heft(v);
			}
			// THE DIZZY STUN: as long as this link's slow motion (at least KICK_STAGGER), chicks and stars by RSQ Melee
			double ss = SLOW_FIRST - SLOW_STEP * (chain[pn] - 1);
			int stun = max(KICK_STAGGER, ss > 0.001 ? int(ss * TICRATE + 0.5) : 0);
			Stagger(v, stun);
			int dz = RSQGR_Util.Melee("dizzy", stun, v);
			Log(pn, String.Format("DIZZY: %s stunned %d tics, RSQ Melee's chicks and stars -> %d", v.GetClassName(), stun, dz));
		}
		// the yellow cross: RSQ Melee's own MLK4 burst by name, gold; without Melee, a puff of gold
		Name bn = 'RSQML_Burst4';
		class<Actor> bc = bn;
		Actor burst = bc ? Actor.Spawn(bc, hitAt, NO_REPLACE) : null;
		if (burst)
		{
			burst.A_SetRenderStyle(1.0, STYLE_AddShaded);
			burst.SetShade(RGB_KICK);
			burst.Scale *= 1.5;
		}
		else RSQGR_Fx.Puff(hitAt);
		String word = chain[pn] > 1 ? String.Format("KICK! x%d", chain[pn]) : "KICK!";
		// KICK! OVER WHAT YOU KICKED (owner 2026-11-24: "the Kick! is now under the slowmo bar, it used to be above what we
		// kicked ... please bring back the first kick!"): since Kick Mass 400 and Yank Picks (11-23) the first kick lands on
		// small ones too, and 30 damage kills them. A word held on a monster goes with it when it dies (gibbed or gone), so
		// only the slow motion's own cause line was left. A kill now gets VisualRewards' world word over where it stood
		// (its "worldword", as RSQ Melee's FATALITY!), which outlives the body; a living one keeps the word on it, as before.
		int said = 0;
		if (killed || !v || v.health <= 0)
		{
			let s = RSQGR_Util.Svc("RSQVR_Service");
			if (s) said = v ? s.GetInt("worldword", word .. "|over", pn, 0, v, 'gold')
				: s.GetInt("worldword", String.Format("%s|at:%.1f,%.1f,%.1f", word, hitAt.x, hitAt.y, hitAt.z + 24), pn, 0, pmo, 'gold');
		}
		else said = RSQGR_Util.Word("word", word, RGB_KICK, 1.0, v);
		// THE KICK'S SOUND (the owner's, 2026-11-16, design/MELEE_SOUNDS.md): punch7 -20% with its soft start cut, so its
		// thump is 9 ms in, + RSQ Melee's thud2 -15% x0.55, one file; the heaviest of the set. It replaces jpalomo's meat
		// hit and Melee's thud here (a hook biting flesh keeps the meat hit).
		pmo.A_StartSound("rsqgr/kick", CHAN_AUTO, CHANF_OVERLAP);
		Log(pn, "SOUND kick");
		// slow motion on contact: 1.5 s, each next link 0.3 s shorter
		double secs = SLOW_FIRST - SLOW_STEP * (chain[pn] - 1);
		int tics = secs > 0.001 ? int(secs * TICRATE + 0.5) : 0;
		// RSQ Gun Bonsai VR's Hang Time card (2026-12-19): 0.2 s more a level, for a player who opted into Expanded Gun Bonsai
		// (it answers 0 otherwise, and without Gun Bonsai VR there is no answer: nothing changes)
		if (tics > 0) { let gb = RSQGR_Util.Svc("RSQGB_Service"); int ht = gb ? clamp(gb.GetInt("perk", "HangTime", 0, 0, pmo), 0, 20) : 0; tics += ht * 7; }
		int slow = tics > 0 ? RSQGR_Util.SlowMo("g2.slow", word, tics, pmo) : 0;
		Log(pn, String.Format("KICK %d: %s health %d -> %d (%s), knockback %s, burst %s, word \"%s\" -> %d, slow %d tics -> %d",
			chain[pn], vn, hp, v ? v.health : 0, killed ? "a kill" : "alive",
			(v && !killed && !v.bDONTTHRUST) ? "yes" : "no", burst ? "MLK4 (RSQ Melee)" : "puff", word, said, tics, slow));
		Event(pn, killed ? "kick.kill" : "kick", v);
		// THE AIR SPIKE'S WINDOW AFTER THE KICK (owner 2026-11-27, "right after the kick"): a living one, KICK_STAGGER tics
		if (v && !killed) { spikeMon[pn] = v; spikeUntil[pn] = level.maptime + KICK_STAGGER; }
		KickOff(pn, pmo, v);
	}

	// THE KICK-OFF: away from the monster (straight out from its middle toward where you hit it) and up about 1.5 m;
	// under a low ceiling the rise is cut to the room there is, and it is checked again every tic (WorldTick)
	void KickOff(int pn, PlayerPawn pmo, Actor v)
	{
		Vector2 d = (0, 0);
		if (v) d = pmo.Pos.xy - v.Pos.xy;
		if (d.Length() < 0.5) d = (-cos(pmo.Angle), -sin(pmo.Angle));
		d = d.Unit();
		double want = RSQGR_Util.MetresUp(KICK_UP_M);
		double room = pmo.ceilingz - (pmo.Pos.z + pmo.Height) - 2;
		double h = clamp(room, 0.0, want);
		double g = max(0.01, pmo.GetGravity());
		FullSpeed(pmo);
		pmo.player.keepmomentum = true;
		pmo.vel = (d.x * KICK_OUT, d.y * KICK_OUT, sqrt(2 * g * h));
		airChain[pn] = true;
		TellMelee(pn);
		djReady[pn] = true;
		rising[pn] = true;
		ceilCut[pn] = h < want - 0.5;
		// THE KICK-OFF'S AIR IS SLOW (owner 2026-12-15 06:27: "why does double jump not slow us, it brings up a context
		// slow mo bar but im moving full speed? i should be moving slow as shit so i have time to get another target").
		// Until then flung was set here and at the chain's double jump, and AirTick asked RSQ SlowMo for full-speed
		// movement every tic until you landed: the world slowed and you did not. Now only the launch itself is at full
		// speed (FullSpeed above, 2 tics, so the velocity set is the one flown); after it your rise and fall slow with the
		// world (RSQ SlowMo's Slow Me Too), which is the time to pick the next monster. A fling to a wall, a ledge or the
		// floor keeps its full-speed flight (flung there, as before).
		flung[pn] = false;
		Log(pn, String.Format("KICK-OFF: out (%.2f %.2f) at %.0f, up %.1f of %.1f units (room %.1f)%s, vel.z %.2f", d.x, d.y, KICK_OUT, h, want, room, ceilCut[pn] ? " CEILING CUT at launch" : "", pmo.vel.z));
	}

	// a monster's push away from you, by its weight (RSQ Melee's Heft: a boss barely moves)
	static double Heft(Actor o)
	{
		double k = clamp(100.0 / max(o.Mass, 1.0), 0.1, 1.5);
		return o.bBOSS ? k * 0.3 : k;
	}
	// RSQ Melee's stagger: its Pain state, held at least this many tics
	static void Stagger(Actor mo, int tics)
	{
		if (!mo || mo.health <= 0 || !mo.bIsMonster) return;
		State p = mo.FindState("Pain");
		if (p) mo.SetState(p);
		if (mo && mo.tics >= 0 && mo.tics < tics) mo.tics = tics;
	}

	// THE SNAP (owner 2026-12-07 09:20, "Quick snap": "about a quarter second (~8-9 tics) to pop up onto the top and a
	// little inward (pmo.radius + 4), keeping horizontal momentum direction; no crawling, no 45-tic give-up loop. If
	// something blocks the snap ... cancel and leave him to physics"). SNAP_TICS tics set your velocity each tic: up to
	// the top in the first SNAP_UP (QZD's P_ZMovement moves by vel.z before gravity takes its share, p_mobj.cpp:2602-2604,
	// so the velocity set is the move made), and across to the spot on top so you arrive on the last; the engine's own
	// collision moves you, so the face holds you back until you are over it. Then your momentum's direction is given
	// back (at most SNAP_KEEP) and you are on the floor up there. Under the top when the rise should be done, or not
	// standing on top at the end (a monster stepped in, a ceiling came down): cancelled, left to physics.
	void TickMantle(int pn, PlayerPawn pmo)
	{
		int age = ++modeAge[pn];
		double top = lTop[pn];
		Vector2 to = lStand[pn].xy - pmo.Pos.xy;
		FullSpeed(pmo);
		pmo.player.keepmomentum = true;
		if (age > SNAP_TICS)
		{
			SetMode(pn, M_NONE);
			if (pmo.Pos.z >= top - 1 && pmo.floorz >= top - 2)
			{
				pmo.vel.xy = sDir[pn] * sKeep[pn];
				Log(pn, String.Format("LEDGE: on top at z %.1f (top %.0f, floor %.0f) after %d tics, %.0f units from the spot; vel.xy (%.2f %.2f) on", pmo.Pos.z, top, pmo.floorz, SNAP_TICS, to.Length(), pmo.vel.x, pmo.vel.y));
				Event(pn, "ledge.land");
			}
			else
			{
				Log(pn, String.Format("ledge: the snap did not put you on top (z %.1f, top %.0f, floor %.0f): left to physics", pmo.Pos.z, top, pmo.floorz));
				Event(pn, "ledge.fail");
			}
			return;
		}
		if (age > SNAP_UP && pmo.Pos.z < top - 2)
		{
			SetMode(pn, M_NONE);
			Log(pn, String.Format("ledge: the snap's rise was stopped at z %.1f (top %.0f, ceiling %.0f): canceled, left to physics", pmo.Pos.z, top, pmo.ceilingz));
			Event(pn, "ledge.fail");
			return;
		}
		int left = SNAP_TICS - age + 1;
		double zt = age >= SNAP_UP ? top + 1 : sZ0[pn] + (top + 1 - sZ0[pn]) * age / SNAP_UP;
		pmo.vel = (to.x / left, to.y / left, zt - pmo.Pos.z);
		if (RSQGR_Util.Debug()) Log(pn, String.Format("SNAP tic %d: at (%.1f %.1f %.1f), top %.0f, %.1f from the spot: vel (%.2f %.2f %.2f)", age, pmo.Pos.x, pmo.Pos.y, pmo.Pos.z, top, to.Length(), pmo.vel.x, pmo.vel.y, pmo.vel.z));
	}

	// the victim given back to the world: its own gravity, no velocity of ours
	void EndVictim(int pn, String why)
	{
		let v = victim[pn];
		victim[pn] = null;
		if (!v) return;
		v.bNOGRAVITY = vNoGrav[pn];
		v.vel = (0, 0, 0);
	}

	void HangStart(int pn) { let pmo = players[pn].mo; hanging[pn] = true; hangZ[pn] = pmo ? pmo.Pos.z : 0; }
	void HangEnd(int pn) { hanging[pn] = false; }

	// RSQ SlowMo: your movement at full speed for the next 2 tics (asked every tic the hook moves you)
	void FullSpeed(PlayerPawn pmo) { RSQGR_Util.SlowMo("g2.fullspeed", "", 2, pmo); }

	// ---- the hands (the one gesture: the air spike's swing; the yank back went 2026-11-27 with the pull-to-you) ----
	void ReadHands(int pn, PlayerPawn pmo)
	{
		if (!RSQGR_Util.PoseGood(pmo)) { histN[pn] = 0; return; }
		int at = (histAt[pn] + 1) % 3;
		histAt[pn] = at;
		hist[pn * 6 + at] = RSQGR_Util.HandOff(pmo, 0);
		hist[pn * 6 + 3 + at] = RSQGR_Util.HandOff(pmo, 1);
		if (histN[pn] < 3) histN[pn]++;
		// the debug line for a swing that can spike nothing: no fly-to and no kicked monster in its window, or on the ground
		if (RSQGR_Util.Debug() && ((mode[pn] != M_PULL && !spikeMon[pn]) || RSQGR_Util.OnGround(pmo)))
		{
			double m0, m1;
			[m0, m1] = DownSpeeds(pn);
			if (m0 >= SPIKE_MPS && m1 >= SPIKE_MPS) Log(pn, String.Format("both hands down at %.2f / %.2f m/s: not the air spike's moment (mode %d, %s), nothing", m0, m1, mode[pn], RSQGR_Util.OnGround(pmo) ? "on the ground" : "no monster to spike"));
		}
	}
	// a hand's velocity over the last two tics, room metres a second
	Vector3 HandVel(int pn, int ctrl)
	{
		if (histN[pn] < 3) return (0, 0, 0);
		int now = histAt[pn], old = (histAt[pn] + 1) % 3;
		Vector3 d = hist[pn * 6 + ctrl * 3 + now] - hist[pn * 6 + ctrl * 3 + old];
		return RSQGR_Util.Metric(d) * (TICRATE / 2.0);
	}
	// both hands' speed DOWN (m/s), counted only when the move is mostly down
	double, double DownSpeeds(int pn)
	{
		return DownOf(HandVel(pn, 0)), DownOf(HandVel(pn, 1));
	}
	static double DownOf(Vector3 v)
	{
		double sp = v.Length();
		return (sp > 0.0001 && -v.z / sp >= 0.5) ? -v.z : 0.0;
	}
	// ---- the time markers -----------------------------------------------------------------------------------------
	int MarkIndex(Actor a, int pn)
	{
		for (int i = 0; i < markOn.Size(); i++) if (markOn[i] == a && markPn[i] == pn) return i;
		return -1;
	}
	void PlaceMarkers(int pn, PlayerPawn pmo)
	{
		double range = RSQGR_Util.Range();
		Array<Actor> c;
		Array<double> dist;
		let it = BlockThingsIterator.Create(pmo, range);
		while (it.Next())
		{
			let a = it.thing;
			if (!RSQGR_Util.Biteable(a, pmo) || !a.bIsMonster || a.bFRIENDLY || MarkIndex(a, pn) >= 0) continue;
			double l = pmo.Distance3D(a);
			if (l > range || !pmo.CheckSight(a, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			int k = 0;
			while (k < dist.Size() && dist[k] <= l) k++;
			c.Insert(k, a);
			dist.Insert(k, l);
		}
		int n = min(c.Size(), MARK_MAX);
		String said = "";
		for (int k = 0; k < n; k++)
		{
			bool near = dist[k] <= range * 0.5;
			markOn.Push(c[k]);
			markPn.Push(pn);
			markTics.Push(near ? MARK_NEAR_TICS : MARK_FAR_TICS);
			int ok = RSQGR_Util.Word("word.hold", near ? "+0.25 sec" : "+0.5 sec", RGB_MARK, 0.8, c[k]);
			said = said .. String.Format(" %s@%.0f=%s%s", c[k].GetClassName(), dist[k], near ? "+0.25" : "+0.5", ok ? "" : "(particles)");
		}
		Log(pn, String.Format("MARKERS: %d of %d in reach:%s", n, c.Size(), said));
		if (n > 0) Event(pn, "markers");
	}
	void MarkerHooked(int pn, Actor a)
	{
		int i = MarkIndex(a, pn);
		if (i < 0) return;
		int tics = markTics[i];
		String text = tics == MARK_NEAR_TICS ? "+0.25 sec" : "+0.5 sec";
		RSQGR_Util.Word("word.clear", text, 0, 0, a);
		markOn.Delete(i); markPn.Delete(i); markTics.Delete(i);
		int r = RSQGR_Util.SlowMo("g2.addtime", text, tics, players[pn].mo);
		Log(pn, String.Format("MARKER HOOKED: %s, %s (%d tics) -> g2.addtime %d", a.GetClassName(), text, tics, r));
		Event(pn, "marker", a);
	}
	void ClearMarkers(int pn)
	{
		for (int i = markOn.Size() - 1; i >= 0; i--)
		{
			if (pn >= 0 && markPn[i] != pn) continue;
			if (markOn[i]) RSQGR_Util.Word("word.clear", markTics[i] == MARK_NEAR_TICS ? "+0.25 sec" : "+0.5 sec", 0, 0, markOn[i]);
			markOn.Delete(i); markPn.Delete(i); markTics.Delete(i);
		}
	}
	void TickMarkers()
	{
		if (markOn.Size() == 0) return;   // 2026-12-15 code review: the service lookup below ran every tic for nothing
		bool vr = RSQGR_Util.Svc("RSQVR_Service") != null;
		for (int i = markOn.Size() - 1; i >= 0; i--)
		{
			let a = markOn[i];
			if (!a || a.health <= 0) { if (a) RSQGR_Util.Word("word.clear", markTics[i] == MARK_NEAR_TICS ? "+0.25 sec" : "+0.5 sec", 0, 0, a); markOn.Delete(i); markPn.Delete(i); markTics.Delete(i); continue; }
			if (!vr) RSQGR_Fx.Marker(a, RGB_MARK);
		}
	}

	// ---- every tic ------------------------------------------------------------------------------------------------
	override void WorldTick()
	{
		if (level.maptime % 35 == 13) TellMelee(consoleplayer);     // the hello to RSQ Melee (TellMelee)
		StepFlight();
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn]) continue;
			let pmo = players[pn].mo;
			if (!pmo || pmo.health <= 0)
			{
				if (mode[pn] != M_NONE || claw[pn]) { EndVictim(pn, "you died"); SetMode(pn, M_NONE); HangEnd(pn); if (claw[pn]) claw[pn].Destroy(); claw[pn] = null; }
				ClearMarkers(pn);   // 2026-12-15 code review: the marks outlived you (a respawn kept snapping to them)
				chain[pn] = 0; airChain[pn] = false; djReady[pn] = false; flung[pn] = false; cancelFall[pn] = false;
				TellMelee(pn);
				lipWatch[pn] = false; lCand[pn] = false;
				spikeMon[pn] = null;
				if (airWait[pn]) { airWait[pn] = false; HangEnd(pn); }
				continue;
			}
			if (SPIKE_ON != 0 || RSQGR_Util.Debug()) ReadHands(pn, pmo);     // (2026-12-21: only the air spike reads the hands, and it is off; the debug line still has them)
			CheckWait(pn, pmo);
			if (hanging[pn])
			{
				// where the last tic left you (before the hold puts you back): the hang's proof, every tic of it
				if (airWait[pn] && RSQGR_Util.Debug()) Log(pn,String.Format("HANG tic %d: z %.2f (held at %.2f), vel (%.2f %.2f %.2f), waiting for the bite", level.maptime - waitFrom[pn], pmo.Pos.z, hangZ[pn], pmo.vel.x, pmo.vel.y, pmo.vel.z));
				pmo.vel = (0, 0, 0);
				if (pmo.Pos.z < hangZ[pn]) pmo.SetZ(hangZ[pn]);
				FullSpeed(pmo);
			}
			// the air spike's window after the kick (owner 2026-11-27); a spike it starts falls from this same tic
			if (mode[pn] == M_NONE && spikeMon[pn]) KickSpike(pn, pmo);
			else if (mode[pn] != M_NONE) spikeMon[pn] = null;
			// the lip assist: only while a world bite's fling is under way and nothing else plays (a fly-to or spike ends it)
			if (mode[pn] == M_NONE) WatchLip(pn, pmo);
			else if (mode[pn] != M_MANTLE) lipWatch[pn] = false;
			switch (mode[pn])
			{
			case M_SPIKE: TickSpike(pn, pmo); break;
			case M_PULL: TickPull(pn, pmo); break;
			case M_MANTLE: TickMantle(pn, pmo); break;
			}
			AirTick(pn, pmo);
			prevButtons[pn] = players[pn].cmd.buttons;
		}
		TickMarkers();
	}

	// the air after a kick-off: the ceiling every tic on the way up, the double jump, the landing that ends a chain
	void AirTick(int pn, PlayerPawn pmo)
	{
		bool ground = RSQGR_Util.OnGround(pmo);
		// 2026-12-15 code review: swimming (waterlevel 2+), flying or noclip never touches a floor, so "Chain Cancelled"
		// asked for slow motion every tic and the kick-chain (marks, aim assist, the hang on every press) never ended.
		// These end a chain as a landing does.
		bool settled = ground || pmo.waterlevel >= 2 || pmo.bFLY || (pmo.player.cheats & CF_NOCLIP2) != 0;
		if (cancelFall[pn])
		{
			if (settled || mode[pn] != M_NONE || airWait[pn])
			{
				cancelFall[pn] = false;
				Log(pn, String.Format("CHAIN CANCELED fall over: %s at z %.1f; the slow ends in %d tics", ground ? "landed" : settled ? "in water or flying" : "the hook took you", pmo.Pos.z, CANCEL_KEEP));
			}
			else RSQGR_Util.SlowMo("g2.slow", "Chain Canceled!", CANCEL_KEEP, pmo);
		}
		if (mode[pn] == M_NONE && flung[pn] && !ground) FullSpeed(pmo);
		if (rising[pn])
		{
			double top = pmo.Pos.z + pmo.Height;
			if (pmo.vel.z <= 0) rising[pn] = false;
			else if (top + pmo.vel.z > pmo.ceilingz - 1)
			{
				double vz = max(0.0, pmo.ceilingz - 1 - top);
				Log(pn, String.Format("CEILING CUT: rising %.2f, %.1f units under the ceiling (z %.0f, ceiling %.0f): vel.z -> %.2f", pmo.vel.z, pmo.ceilingz - top, pmo.Pos.z, pmo.ceilingz, vz));
				pmo.vel.z = vz;
				ceilCut[pn] = true;
				if (vz <= 0) rising[pn] = false;
			}
		}
		if (settled) djUsed[pn] = false;
		// DOUBLE JUMP ALWAYS (owner 2026-11-24 14:51: "maybe we should have a doublejump all the time (no slow mo, just when
		// we do it from kickoff)"): in the air with no kick-off's double jump waiting, a fresh jump press is one double
		// jump until you land: the same rise, no slow motion, no markers (rsqgr_dj_always, On). Not in water or flying.
		if (!ground && !(airChain[pn] && djReady[pn]) && !djUsed[pn] && mode[pn] == M_NONE && !airWait[pn] && !rising[pn]
			&& pmo.waterlevel < 2 && !pmo.bFLY && !(pmo.player.cheats & CF_NOCLIP2) && rsqgr_dj_always)
		{
			int b = players[pn].cmd.buttons;
			if ((b & BT_JUMP) && !(prevButtons[pn] & BT_JUMP))
			{
				djUsed[pn] = true;
				double h = clamp(pmo.ceilingz - (pmo.Pos.z + pmo.Height) - 2, 0.0, RSQGR_Util.MetresUp(DJ_UP_M));
				pmo.player.keepmomentum = true;
				pmo.vel.z = sqrt(2 * max(0.01, pmo.GetGravity()) * h);
				rising[pn] = true;
				Log(pn, String.Format("DOUBLE JUMP (always): up %.1f units (vel.z %.2f), no slow motion", h, pmo.vel.z));
				Event(pn, "doublejump.plain");
			}
		}
		if (airChain[pn] && djReady[pn] && !ground && mode[pn] == M_NONE && !airWait[pn])
		{
			int b = players[pn].cmd.buttons;
			if ((b & BT_JUMP) && !(prevButtons[pn] & BT_JUMP))
			{
				djReady[pn] = false;
				djUsed[pn] = true;         // the kick-off's double jump is the one until you land (FINDINGS 2026-11-27 Grapple F6: kick, jump, jump gave two)
				double h = clamp(pmo.ceilingz - (pmo.Pos.z + pmo.Height) - 2, 0.0, RSQGR_Util.MetresUp(DJ_UP_M));
				FullSpeed(pmo);
				pmo.player.keepmomentum = true;
				pmo.vel.z = sqrt(2 * max(0.01, pmo.GetGravity()) * h);
				rising[pn] = true;
				flung[pn] = false;         // slow with the world from here (the kick-off's note, KickOff)
				int r = RSQGR_Util.SlowMo("g2.addtime", "DoubleJump!", DJ_TICS, pmo);
				Log(pn, String.Format("DOUBLE JUMP: up %.1f units (vel.z %.2f), +0.5 s g2.addtime -> %d", h, pmo.vel.z, r));
				Event(pn, "doublejump");
				PlaceMarkers(pn, pmo);
			}
		}
		// 2026-12-12 code read: a wall or floor bite fired standing flings you in StepFlight at the top of this same
		// WorldTick, before the pawn has moved (the engine moves it in RunThinkers, after us), so you still read as on the
		// ground here and this cleared flung on the bite tic itself: past Fling's 2-tic FullSpeed the throw then ran at
		// RSQ SlowMo's slowed speed and fell short. The bite tic and the next are not a landing.
		if (settled && mode[pn] == M_NONE && !rising[pn] && !airWait[pn] && !(flingTic[pn] > 0 && level.maptime <= flingTic[pn] + 1))
		{
			EndChain(pn, ground ? "LANDED" : "IN WATER OR FLYING");
			flung[pn] = false;
		}
	}
}
