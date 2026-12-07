// WHAT GRAPPLE 2.0 DID, FOR ANY MOD THAT ASKS -- found by name, so nothing links against this pack and an absent grapple
// is simply no answer. Written for RSQ Score's Big Pass (its rows wait for it; owner 2026-11-13: "Grapple 2.0 reports
// its events by name now").
//
//   let s = RSQGR_Lookup.Find("RSQGR_Service").Next();
//   int n = s ? s.GetInt("g2.chain", "", 0, 0, pawn) : -1;
//
// THE PLAYER (objectArg = the player's pawn)
//   "g2.chain"       the kick-chain now: kicks since you last stood on the floor (0: none)
//   "g2.chain.best"  the longest kick-chain this map
//   "g2.kicks"       kicks this map (a guarded miniboss's bounce is not a kick)
//   "g2.lastkick"    the tic (level.maptime) of your last kick, -1 never
//   "g2.mode"        what the hook is doing now: 0 nothing, 4 a spiked monster falling, 5 you on your way to a monster
//                    (the fly-to), 6 the snap up onto a ledge. 1, 2, 3 and 7 (GET OVER HERE, the air pull, the air hold, Scorpion
//                    Pull's hold) are never answered now: those moves are gone (owner 2026-11-24 "no more yank, no more
//                    pull monsters to me"; 2026-11-27 "their unused code is deleted"); the numbers left did not move
//   "g2.air"         1 in the air after a kick-off (until you land), 0 not
//   "g2.doublejump"  1 while this kick-off's double jump is still yours, 0 not
//   "g2.events"      how many events this map (below)
//   "g2.event.tic"   intArg n: the tic of your n-th latest event (0 the latest), -1 none
//   "g2.last"        stringArg an event name: the tic of your latest event of that name, -1 none
//   GetString("g2.event", "", n, 0, pawn)   the name of your n-th latest event (0 the latest), "" none
// THE MONSTER (objectArg = the monster)
//   "g2.kicked"      the tic it was last kicked (or bounced off, guarded), -1 never
//   "g2.spiked"      the tic it was last air-spiked, -1 never
//   "g2.by"          the player number who did the last of those, -1
//   ("g2.yanked" went with the pull-to-you, 2026-11-27: it answers -1, "never", as any name not listed here)
// EVENT NAMES (in the order they happen):
//   miss               the hook reached nothing (or the sky)
//   bite.wall / bite.floor / bite.ceiling   a fling (jpalomo's thrust)
//   bite.ledge                              after bite.wall / bite.floor: the bite named a ledge, the candidate lip
//                                           (since 2026-12-07 every world bite is the fling: owner "Fling, then assist at lip")
//   ledge.snap, ledge.land, ledge.fail      the fling brought your feet to a lip: the quick snap up onto it started; you
//                                           are on top; it was stopped (left to physics)
//   ledge.blocked                           a lip reached with no room (low ceiling, a thing on the spot): no snap
//   bite.monster                            a monster bitten: you fly to it (was bite.light / bite.heavy until 2026-12-07)
//   kick / kick.kill                        you arrived: the kick (kick.kill: the kick killed it)
//   airspike, spike.land                    in the air, during the fly-to or right after the kick, both hands down: it is
//                                           spiked; it hit the floor (Neon Crescent, Grapple-Slam). Back 2026-11-27 (owner:
//                                           "Bring it back"); a spike during the fly-to has no kick before it
//   guard                                   a guarded miniboss: the bounce, no damage
//   pull.lost / pull.blocked                the pull ended short (it died first / a wall)
//   doublejump, markers, marker             the double jump, the time markers placed, a marked monster hooked
//   doublejump.plain                        Double Jump Always' jump (no kick-off before it)
//   hang                                    fired in the air in a kick-chain: you hang where you are until it bites
//   chain.cancel                            the hang ended with no bite (a miss, or a press while hanging)
//   chain.end                               you landed, or the claw you hung for bit nothing: the kick-chain ends
//                                           (g2.chain read just before is its length)
// GONE with the pull-to-you (never sent now): getoverhere, getoverhere.land, airpull, airhold, air.drop, pick.yank,
// pick.kick, scorpion.hold, scorpion.yank, scorpion.timeout.
// "hook.dealing" (an old name, kept for RSQ Gun Bonsai VR): 1 while this player's kick deals its damage (core.zs KickDamage).
// Anything else: -1 (GetInt) or "" (GetString) -- including every other request name of the old RSQ Grapple (hooked, swinging,
// climbing, xp.*, ...), so a mod still asking those reads "no grapple".
class RSQGR_Service : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		// the one old name still answered: is this player's kick dealing the damage now (core.zs KickDamage)? RSQ Gun
		// Bonsai VR asks it to pay the kick to the player pool, not the gun in the hand.
		if (request == "hook.dealing")
		{
			let k = RSQGR_Core.Get();
			let kp = PlayerPawn(objectArg);
			return (k && kp && kp.player && k.dealingPn == kp.PlayerNumber() + 1) ? 1 : 0;
		}
		if (request.Left(3) != "g2.") return -1;
		let c = RSQGR_Core.Get();
		if (!c) return -1;
		let pmo = PlayerPawn(objectArg);
		if (pmo && pmo.player)
		{
			int pn = pmo.PlayerNumber();
			if (pn < 0 || pn >= MAXPLAYERS) return -1;
			if (request == "g2.chain") return c.chain[pn];
			if (request == "g2.chain.best") return c.bestChain[pn];
			if (request == "g2.kicks") return c.kicks[pn];
			if (request == "g2.lastkick") return c.lastKick[pn];
			if (request == "g2.mode") return c.mode[pn];
			if (request == "g2.air") return c.airChain[pn] ? 1 : 0;
			if (request == "g2.doublejump") return (c.airChain[pn] && c.djReady[pn]) ? 1 : 0;
			if (request == "g2.events") return c.evCount[pn];
			if (request == "g2.event.tic") { int i = Nth(c, pn, intArg); return i >= 0 ? c.evTic[i] : -1; }
			if (request == "g2.last")
			{
				for (int i = c.evName.Size() - 1; i >= 0; i--) if (c.evPn[i] == pn && c.evName[i] == stringArg) return c.evTic[i];
				return -1;
			}
			return -1;
		}
		let a = Actor(objectArg);
		if (!a) return -1;
		int r = -1;
		for (int i = 0; i < c.recMon.Size(); i++) if (c.recMon[i] == a) { r = i; break; }
		if (request == "g2.kicked") return r >= 0 ? c.recKick[r] : -1;
		if (request == "g2.spiked") return r >= 0 ? c.recSpike[r] : -1;
		if (request == "g2.by") return r >= 0 ? c.recBy[r] : -1;
		return -1;
	}

	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request != "g2.event") return "";
		let c = RSQGR_Core.Get();
		let pmo = PlayerPawn(objectArg);
		if (!c || !pmo || !pmo.player) return "";
		int i = Nth(c, pmo.PlayerNumber(), intArg);
		return i >= 0 ? c.evName[i] : "";
	}

	// the index of player pn's n-th latest event, -1
	static int Nth(RSQGR_Core c, int pn, int n)
	{
		for (int i = c.evName.Size() - 1; i >= 0; i--)
		{
			if (c.evPn[i] != pn) continue;
			if (n-- <= 0) return i;
		}
		return -1;
	}
}
