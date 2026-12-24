// ============================================================================
// RSQ_Miniboss -- RANK AND THE DIRECTOR (design/BOSS_REWORK.md 1, Phase C; Battle Garegga's rank, Left 4 Dead's director).
// Owner 2026-11-23 05:0x: "rank leans, not locks"; "meter + call, director times it".
//
//   RANK            one number per game, 0-100 (the server cvar rsqmb_rank: a savegame holds it, as it holds the World
//                   Tier). It replaces the World Tier as the game's difficulty (Difficulty: Rank, rsqmb_rank_on; off: the
//                   World Tier exactly as before). -1 = not started: the first tic with Rank on starts it from the World
//                   Tier as it stands (the middle of that colour), so turning Rank on never drops a game to Common.
//   ITS COLOUR      every RANK_BAND (8) points is the next colour: 0-7 Common, 8-15 Green ... 96-100 White (13 colours, the
//                   ladder's). Rank WRITES RSQ Monsters' World Tier (rsq_mon_worldtier, by name, as tierup.zs does), so
//                   everything that reads the World Tier follows with no change of its own: the colours monsters stand at
//                   (RSQ Monsters moves the living ones with its tier flash), the Boss's colour and its thralls' (fight.zs),
//                   the thrall count (arrival2.zs ThrallWant), Boss health and lives that follow the colour. A change waits
//                   while a fight is landing or on (nothing in a fight changes colour, owner 11-17) and is written after it.
//                   Crossing a colour needs RANK_HYS points past its edge, so Rank sitting on an edge does not flicker the map.
//   IT RISES        a kill (RANK_KILL), more in a chain of kills (RANK_CHAIN a step, up to RANK_CHAIN_MAX steps); every
//                   RANK_CALM_SECS in a fight-free combat (a monster after you within 1536) without being hurt (RANK_CALM);
//                   a Boss won: one colour up from Rank's colour, never below the colour the map stands at (tierup.zs
//                   TierUpNow); won without being hurt in that fight: RANK_CLEAN more; out of DOWN: a REVIVE gives back
//                   what going DOWN cost (RANK_REVIVE), the DOWN's first REVENGE adds RANK_REVENGE (RankComeback).
//   IT FALLS        heavy damage: RANK_HEAVY_FRAC of your health in RANK_HEAVY_SECS (RANK_HEAVY, then once each
//                   RANK_HEAVY_EVERY); going DOWN (RSQ SlowMo "down", by name: RANK_DOWN); a Score life lost (RSQ Score's
//                   "rank.life" 0: Rank Down per Life, once; LUCKY's life costs none, 2026-11-27); dying (RANK_DEATH: a
//                   reload puts the saved Rank back, so this counts only where no save is loaded); a Boss lost: one colour
//                   down from Rank's colour, never above the colour the map stands at (tierup.zs TierDownNow).
//   NO DRIFT        nothing moves it in a quiet stretch (no monster after you), so a long walk neither punishes nor rewards.
//                   (Section 1 said "drifts toward where the player is playing": read here as "only play moves it".)
//   x Rank Speed    (rsqmb_rank_speed) scales every rise and fall from play; a Boss's colour step is always one colour.
//   THE WINDOW      (Rank Ceiling, below) bounds what PLAY does; what the player sets (Rank, Starting Rank, the Monster Tier
//                   slider) stays as set (2026-12-07, RankPlayClamp). A map's kills share RANK_MAP_KILLS (a colour at Speed
//                   1). Shown: rankshow.zs (the HUD line's flash and MAX, RANK UP! / RANK DOWN on a new colour).
//   ALSO DRIVEN     the wind-up's timing (telegraph.zs Interval: 20 s at Rank 0 to 10 s at Rank 100, a straight line,
//                   in place of the World Tier's 13 steps); which monster type the Boss is (PlanArrival: Rank LEANS, the
//                   owner's pick: it sets where on the map's roster the pick centres, and a wide random spread lets any
//                   type come). Score's multiplier from Rank is RSQ Score's (built 2026-11-23: handler.zs RankMult asks RSQMB_Service "rank").
//
//   THE DIRECTOR    (rsqmb_dir) it decides WHEN, not whether. INTENSITY 0..1, every 7 tics, from the damage you took lately
//                   (an average that halves every 4 s), the monsters after you within 1536 and your health under 60.
//     HOLD          a Boss due by itself (or called by netevent rsqmb_callin) waits while intensity is at or over DIR_HOT, for
//                   at most rsqmb_dir_hold seconds ("Boss: Get Ready" under the meter), then comes whatever. A call from
//                   the Start Fight card is NEVER held (the card skips every rule).
//     COASTING      while the meter is full and intensity is under DIR_COAST, every tic counts twice toward the fight
//                   coming by itself (rsqmb_bf_auto), so a player who is coasting gets it about twice as soon.
//     RELAX         after every Boss or Big Boss fight ends (won or lost), rsqmb_dir_relax seconds of relax: the meter does
//                   not fill, and monsters after you fire less from range (their MinMissileChance raised to DIR_RELAX_MMC,
//                   each one's own value put back after; the engine's range roll: at 255 a monster past ~255 units almost
//                   never takes the shot). No new spawns of our own happen in it either (the Boss cooldown already holds).
//
// Code only until the rig runs it; then rig only.
// ============================================================================

extend class RSQMB_Handler
{
	const RANK_BAND = 8.0;          // points per colour
	const RANK_HYS = 1.0;           // points past a colour's edge before the World Tier follows
	const RANK_KILL = 0.05;
	const RANK_CHAIN = 0.03;        // a step of a kill chain (bossfight.zs CHAIN_TICS)
	const RANK_CHAIN_MAX = 6;
	const RANK_CALM = 0.3;
	const RANK_CALM_SECS = 10;
	// UP FASTER, DOWN SLOWER (owner 2026-12-08: "i rank down constantly. ten maps of fighting never made it past rank 3. set
	// it to rank 72 and i was down to rank 0 in a few minutes. we need to rank up faster and rank down slower"). In a Maps of
	// Chaos fight heavy damage came every 3 s at -2 (up to -40 a minute) and a lost Score life cost 8, against +8 for a
	// whole perfect map. Now: kills share 16 a map (RANK_MAP_KILLS), calm 4, a clean Boss win 4, a Boss won 6 / lost 3;
	// heavy damage -0.5 at most once every RANK_HEAVY_EVERY (10) s, DOWN -1.5 (a REVIVE gives it back), dying -3, a Score
	// life lost 3 and a Score life earned (a Score milestone) 6 (rsqmb_rank_life_lost / _won; RankDefaults moves an ini
	// still on the old 8 / 4).
	const RANK_CLEAN = 4.0;
	const RANK_HEAVY = 0.5;
	const RANK_HEAVY_FRAC = 0.5;
	const RANK_HEAVY_SECS = 3;      // the damage counted: RANK_HEAVY_FRAC of your health inside this many seconds
	const RANK_HEAVY_EVERY = 10;    // ... and it costs Rank at most once in this many seconds
	const RANK_DOWN = 1.5;
	const RANK_DEATH = 3.0;
	const RANK_REVIVE = 1.5;        // getting up from DOWN gives back what going DOWN cost (owner 2026-12-07 20:19)
	// 2026-12-19 (design/ECONOMY.md 7.5, owner: "Farms"): 0, was 2.0. Since RSQ SlowMo's DOWN became "one kill owed", every
	// get-up IS a kill of the target by your hand, so every DOWN you got up from paid REVIVE and REVENGE both: -1.5 +1.5
	// +2.0 = +2 Rank for having been killed. A get-up now evens out (REVIVE gives back what DOWN cost) and no more. The
	// Comeback damage (power.zs) on REVENGE and REVIVE is unchanged.
	const RANK_REVENGE = 0.0;       // the DOWN's first REVENGE (its target killed by you): this much more, once a DOWN
	const DIR_HOT = 0.7;
	const DIR_COAST = 0.15;
	const DIR_RELAX_MMC = 255;
	const DIR_BUSY_CAP = 8;         // monsters after you at which the director's intensity is full (DirTick)

	// ---- Rank's state (transient: the number itself is the cvar; these are only this map's counters) ----------------
	transient int rkChain, rkLastKill;
	transient int rkCalmFrom;       // the tic the current unhurt combat stretch began (0: not in combat)
	// RANK PER MAP, NOT PER KILL (owner 2026-11-24 23:28: "i am ranking up way too fast. on moc black metal, im at rank 24
	// halfway through the first map"; his target sets measured, tools: Maps of Chaos OVERKILL 9..549 monsters a map,
	// median 220; The Way id Did (Doom II) median 123; (Ultimate Doom) median 115). A flat +0.05 a kill plus up to +0.18 for
	// a chain was tuned for 30-100 monster maps: half of a 174-monster map with chains running gave ~20 points (3 colours).
	// Now a map's kills share RANK_MAP_KILLS between them (level.total_monsters, which counts what a spawn adjuster or a
	// script adds), a full chain doubling a kill's share; and calm combat gives at most RANK_MAP_CALM a map. A perfect clear
	// of any map is about 2-4 points, half a colour; the colour steps come from Bosses. Losses are as before.
	// RAISED 2026-12-07 (owner: "how do we rank up? i don't see it a lot in game"): 2 points a map was set on 11-24, the day
	// BEFORE the map's ceiling (11-25) took over the pace. Since then the map decides how high Rank may go, and play was
	// meant to decide where inside the window of four colours under it -- but a whole map's kills were worth 2 points (rig
	// l5_base: 20 kills on MAP01, Rank 0 -> 2.5, "RANK 2"), so play never moved it a colour and the HUD number crept. Now a
	// perfect clear is one colour (RANK_BAND) at Rank Speed 1, up to two with chains; the ceiling still stops it where the
	// map says, so the owner's 11-24 "rank 24 halfway through the first map" cannot come back (MAP01's ceiling is Common).
	// Rank Speed scales it: 0.25 is the old 2 points a map, 4 is four colours.
	const RANK_MAP_KILLS = 16.0;    // 2026-12-08: was 8 (see UP FASTER, DOWN SLOWER)
	// SLOW RANK (owner 2026-12-19 06:35: "slow it"; design/ECONOMY.md 6.5). A cleared map gave 35 to 55 Rank (kills 16 to
	// 32, calm 4, a clean miniboss win 10, each Score life 6) against a ceiling that rises a color (8) every map of a
	// 9-map set and every fourth map of a 30-map one: Rank stood on the map's ceiling from its first minutes, so the World
	// Tier followed the map's number, not the play. With Slow Rank on (rsqmb_rank_slow), EVERY move of Rank from play is
	// scaled by one pace, up and down alike (the owner's 12-08 balance of up against down is kept; only the size changes):
	// x0.2, so a clean full map gains about one color (8 to 12) and reaches its ceiling near the map's end, and a rough one
	// (hits, deaths, a lost fight, kills left) ends short of it. A set of fewer than 9 maps, whose ceiling rises more than
	// a color a map, is scaled up to keep that pace (x 7 / (maps - 2)). A miniboss win is then 1.2 of those points (2
	// unhurt), so a miniboss is never what decides the tier (owner: "they can't be the sole arbiter").
	static double RankPace()
	{
		if ((rsqmb_rank_slow ? 1 : 0) == 0) return 1.0;
		double k = 0.2;
		if (CeilOn())
		{
			int i, n;
			[i, n] = MapStep();
			if (n >= 3) k *= max(1.0, 7.0 / (n - 2));
		}
		return k;
	}
	const RANK_MAP_CALM = 4.0;
	transient int rkMapKey;
	transient bool rkMapLifted;     // this map's lift to the window's floor is done (transient: a new map or a load does it again)
	transient double rkMapCalm;
	transient int rkHurtAt;         // the last tic a player was hurt
	transient Array<int> rkHitAt;   // recent damage to players: tic, amount (pairs), for heavy damage
	transient int rkHeavyAt;
	transient bool rkWasDown[MAXPLAYERS];
	transient bool rkRevenged[MAXPLAYERS];   // this DOWN's REVENGE has paid (RankComeback)
	transient bool rkFightHurt;     // a player was hurt during the fight running now (the clean win)
	transient bool rkWasBusy;
	transient int rkPendTier;       // a World Tier change waiting for the fight to end (0: none)
	// ---- the director ----
	transient double drDmg;         // the damage average (halves every 4 s)
	transient double drInt;         // intensity 0..1
	transient int drBusy;
	transient int drHoldFrom;       // the tic the director began holding the due fight (0: not holding)
	transient int drRelaxTill;
	transient Array<Actor> drCalmA;
	transient Array<int> drCalmMmc;

	static clearscope bool RankOn() { return (rsqmb_rank_on ? 1 : 0) != 0; }
	static clearscope bool DirOn() { return (rsqmb_dir ? 1 : 0) != 0; }
	static clearscope double RankNow() {  return rsqmb_rank; }
	// Rank as 0..1, for whatever reads it (the wind-up's timing); the World Tier's place on 1..13 when Rank is off
	static double RankFrac()
	{
		if (RankOn()) { double r = RankNow(); if (r >= 0) return clamp(r / 100.0, 0.0, 1.0); }
		return (clamp(WorldTierNow(), 1, 13) - 1) / 12.0;
	}
	// the ladder's colour (fight.zs LadderRGB, copied: the HUD reads it), Black lifted so the word shows on a dark view
	static clearscope int RankRGB(int t)
	{
		static const int RGB[] = { 0xC8C8C8, 0x3CDC46, 0x3C78FF, 0xAA46E6, 0x3CF0F0, 0x8C5A28, 0xFFC828,
			0x28A0DC, 0x828282, 0xE62828, 0x8A3CD0, 0x909098, 0xFFFFFF };
		return (t >= 1 && t <= 13) ? RGB[t - 1] : 0xFFFFFF;
	}
	static clearscope int TierOfRank(double r) { return clamp(1 + int(floor(clamp(r, 0.0, 100.0) / RANK_BAND)), 1, TOP_TIER); }

	// A SERVER CVAR WRITE LANDS LATER (rig 2026-11-23 rk2: four kills in one tic added once), and not always one tic later:
	// rig l5_osc2 (2026-12-07) saw Rank's World Tier write land 12 tics after it was made, so the old fixed 4-tic read-back
	// (RANK_SHADOW) ran out first, RankTick read the old colour as "someone else set it", put Rank back to that colour's
	// middle and wrote it again: the map flickered Purple, Cyan, Purple, Cyan and Rank jumped 34 -> 28 -> 36. Now each write
	// is PENDING until the cvar reads it back: while the cvar still shows the value from before the write (or one of this
	// side's own earlier writes on the way), this side's last value is the answer; a value that is none of those is someone
	// else's (the Rank slider, a console set) and wins at once; RANK_PEND_MAX tics without landing gives up (never seen).
	const RANK_PEND_MAX = 70;
	// the World Tier as this side last saw or wrote it: a different value is someone else's (the World Tier slider), and
	// Rank follows it (owner 2026-11-24: "adjusting the tier slider does nothing")
	transient int rkTierSeen;
	transient double rkShadow;
	transient int rkShadowAt;           // the tic of the last pending Rank write (0: none pending)
	transient Array<double> rkShadowKnown;   // the value before the first pending write, then every pending write
	transient int rkTierAt;             // the same for the World Tier (rank.zs and tierup.zs writes; 0: none pending)
	transient Array<int> rkTierKnown;
	double RankCur()
	{
		double c = RankNow();
		if (rkShadowAt <= 0) return c;
		if (abs(c - rkShadow) < 0.0005 || gametic - rkShadowAt > RANK_PEND_MAX) { rkShadowAt = 0; return c; }   // landed
		for (int i = 0; i < rkShadowKnown.Size(); i++) if (abs(c - rkShadowKnown[i]) < 0.0005) return rkShadow;   // on its way
		rkShadowAt = 0;   // someone else's value: it wins
		return c;
	}
	// a World Tier write by this mod (RankTick, tierup.zs through RankToTier): pending until the cvar shows it
	void RankTierWrote(int t)
	{
		let wc = TuWorld();
		if (!wc) return;
		if (rkTierAt <= 0) { rkTierKnown.Clear(); rkTierKnown.Push(wc.GetInt()); }
		rkTierKnown.Push(t);
		rkTierAt = gametic;
		rkTierSeen = t;
	}
	// 1: a write of ours is still on its way (wait); 0: none pending (the cvar's value is settled)
	bool RankTierPending(int cur)
	{
		if (rkTierAt <= 0) return false;
		int last = rkTierKnown.Size() ? rkTierKnown[rkTierKnown.Size() - 1] : cur;
		if (cur == last || gametic - rkTierAt > RANK_PEND_MAX) { rkTierAt = 0; return false; }
		if (rkTierKnown.Find(cur) < rkTierKnown.Size()) return true;
		rkTierAt = 0;   // someone else's value
		return false;
	}

	// THE CEILING LIMITS PLAY, NOT THE PLAYER (2026-12-07, owner: "how do we rank up? i don't see it a lot in game and the
	// option for it doesn't work"). Before, RankSet and RankTick clamped EVERY Rank into the map's window, every 7 tics: the
	// Rank slider (rig l5_base: set 50 on MAP01, back to 6.99 seven tics later), Starting Rank (any start over 6 on a first
	// map) and RSQ Monsters' Monster Tier slider (set Yellow on MAP01: Rank and the World Tier were put straight back to
	// Common) all did nothing. Now the window only bounds what PLAY does: a rise never takes Rank over the ceiling (nor
	// higher, when a setting already put it over), a fall never under the floor (nor lower, when it is already under), and a
	// new map lifts Rank to its floor once (RankTick). What the player sets stays.
	double RankPlayClamp(double was, double r)
	{
		if (!CeilOn() || was < 0) return r;
		if (r > was) return min(r, max(was, RankCeil()));
		if (r < was) return max(r, min(was, RankFloor()));
		return r;
	}
	// the colour a Boss won (+1) or lost (-1) goes to: with Rank on, one colour from RANK's colour, but a win never lowers the
	// colour the map stands at and a loss never raises it (rig rk3: Rank fell two colours during a fight, the win stepped up
	// from there and the map went DOWN a colour after a win); off, the World Tier +- 1 as before
	// ONE FIGHT'S WORTH OF RANK A MAP (2026-12-21; design/ECONOMY.md 12). Slow Rank sized a miniboss win (1.2 points, 2
	// unhurt) for one a map, "never what decides the tier" (owner: "they can't be the sole arbiter"). With up to five a map
	// the wins and their lives were 72% of a clean map's Rank. The map's minibosses share that one fight's worth now, as
	// its kills share RANK_MAP_KILLS: a win, a clean win and a loss are each divided by the minibosses the map holds.
	double FightShare() { return (rsqmb_rank_slow ? 1 : 0) != 0 ? 1.0 / max(1, MapCap()) : 1.0; }
	double BossStep(int dir) { return (dir > 0 ? RANK_BOSS_UP : -RANK_BOSS_DOWN) * RankPace() * FightShare(); }
	int RankStepTier(int was, int dir)
	{
		int t = clamp(was + dir, 1, TOP_TIER);
		if (RankOn() && RankCur() >= 0 && CeilOn())
		{
			// the ceiling (above): the colour Rank will stand at after the step, inside the map's window
			t = TierOfRank(clamp(RankPlayClamp(RankCur(), RankCur() + BossStep(dir)), 0.0, 100.0));
			return dir > 0 ? max(t, was) : min(t, was);
		}
		if (RankOn() && RankCur() >= 0)
		{
			t = clamp(TierOfRank(RankCur()) + dir, 1, TOP_TIER);
			t = dir > 0 ? max(t, was) : min(t, was);
		}
		return t;
	}
	// ---- THE CEILING BY THE MAP (owner 2026-11-25: "we need to hit our max tier either in the last map or the second to last
	// map (and it can't be white, it'll take forever)"; picked "the ceiling rises with the map"). Measured on his three target
	// sets (tools: Maps of Chaos, The Way id Did II and Ultimate): no rise per kill or per Boss lands a chosen map in sets of
	// different lengths, because every Boss win counts on every map. So the map decides how high Rank may go and play decides
	// where inside the window under it: the CEILING is a colour from Common on the first map to CEIL_TOP (10, Red) on the
	// second-to-last, evenly; Rank is held between the start of the colour WINDOW - 1 below it and the top of the ceiling's own
	// colour (RankSet, RankTick). A Boss win is RANK_BOSS_UP more Rank, a loss RANK_BOSS_DOWN less (RankToTier), never a whole colour.
	// WHERE THE MAP IS (2026-12-07, owner: "what if our mapset is X maps and not Y maps ... can the mod scan the wad"): read
	// from the WAD's own map order, NextMap by NextMap, one file a set (mapchain.zs RSQMB_MapOrder), so a 7-map set tops out
	// on its map 6 and a 40-map set on its map 39; secret maps stand where the map that leads to them stands; ExMy episodes
	// are one game in episode order. Only a map on no chain (a looping hub) falls back to the old guesses from its name:
	// MAPxx of 30 (MAP31 / MAP32 at MAP15); ExMy of 8 a episode over the episodes the game has (M9 at M4); a name ending in two
	// digits, map NN of its prefix's set. Any other name: no ceiling, Rank as before. Rank Ceiling (rsqmb_rank_ceiling, on).
	const CEIL_TOP = 10;
	const CEIL_START = 3;        // the first map's ceiling (2026-12-08: was 1, Common)
	const CEIL_WINDOW = 8;       // colours under the ceiling play can move Rank in (2026-12-08: was 3)
	const RANK_BOSS_UP = 6.0;       // a Boss won (2026-12-08: was 4 either way)
	const RANK_BOSS_DOWN = 3.0;     // a Boss lost
	// MAP LIMIT BACK, ON/OFF IN THE MENU (owner 2026-12-08: removed it, then "bring back map limit ... raise it to 8 ...
	// toggle on off ... we are ranking up like 9 ranks in the first map now"): the ceiling starts at CEIL_START (3, Blue: 1 Common, 2 Green, 3 Blue) on
	// the first map instead of Common, and play moves Rank in a window of CEIL_WINDOW (8) colours under it instead of 3.
	static bool CeilOn() {  return (rsqmb_rank_ceiling) && MapStep() >= 0; }
	// the map's place in its set: (index from 0, count of maps); -1 when the name says nothing
	// A SET OF ONE OR TWO MAPS HAS NO CLIMB (2026-12-07): -1, no ceiling (the old name rules gave a 2-map set Red's window,
	// and a lone map in the WAD's order would have been lifted into it at once)
	static int, int MapStep()
	{
		int i, n;
		[i, n] = MapStepAny();
		return n >= 3 ? i : -1, n;
	}
	static int, int MapStepAny()
	{
		let mo = RSQMB_MapOrder.Get();
		if (mo)
		{
			int ci, cn;
			[ci, cn] = mo.Where(level.MapName);
			if (ci >= 0) return ci, cn;
		}
		// no chain places it: the old rules by name
		String n = level.MapName.MakeUpper();
		if (n.Left(3) == "MAP" && n.Length() == 5)
		{
			int k = n.Mid(3).ToInt(10);
			if (k < 1) return -1, 0;
			if (k > 30) k = 15;
			return k - 1, 30;
		}
		if (n.Length() == 4 && n.Left(1) == "E" && n.Mid(2, 1) == "M")
		{
			int e = n.Mid(1, 1).ToInt(10), m = n.Mid(3, 1).ToInt(10);
			if (e < 1 || m < 1) return -1, 0;
			if (m > 8) m = 4;
			int eps = 1;
			for (int x = 2; x <= 6; x++) if (LevelInfo.MapExists(String.Format("E%dM1", x))) eps = x;
			return (e - 1) * 8 + m - 1, eps * 8;
		}
		// A HUB OF MANY SETS (owner 2026-11-25, Compendium MegaWAD SuperMix: MM101, TW232, ETE134 ...): a name that ends in
		// two digits is map NN of the set its other letters name (MM1 + 01); the set's count is its highest NN this game
		// has (gaps allowed). Each set climbs to Red as its own megawad.
		int len = n.Length();
		if (len >= 3)
		{
			int d1 = n.ByteAt(len - 2) - 48, d2 = n.ByteAt(len - 1) - 48;
			if (d1 >= 0 && d1 <= 9 && d2 >= 0 && d2 <= 9)
			{
				String pre = n.Left(len - 2);
				int k = d1 * 10 + d2;
				if (k < 1) return -1, 0;
				int top = k, miss = 0;
				int from = k;
				if (k >= 31) { top = 1; from = 1; }     // a secret map (31, 32): the middle of its set, as MAP31 is
				for (int x = from + 1; x <= 40 && miss < 3; x++)
				{
					if (LevelInfo.MapExists(String.Format("%s%02d", pre, x))) { top = x; miss = 0; }
					else miss++;
				}
				if (k >= 31) return max(0, top / 2 - 1), top;
				return k - 1, top;
			}
		}
		return -1, 0;
	}
	// the ceiling's colour on this map: CEIL_START on the first, CEIL_TOP on the second-to-last and after
	static int CeilTier()
	{
		int i, n;
		[i, n] = MapStep();
		// by the maps' size (mapchain.zs HealthShare), when the set was scanned; else by the map's place in the order
		if (i >= 0 && n >= 3 && (rsqmb_rank_ceil_size ? 1 : 0) != 0 && (rsqmb_scan ? 1 : 0) != 0)
		{
			let mo = RSQMB_MapOrder.Get();
			double p = mo ? mo.HealthShare(level.MapName, RSQMB_MapScan.Get()) : -1;
			if (p >= 0) return clamp(CEIL_START + int(round((CEIL_TOP - CEIL_START) * p)), CEIL_START, CEIL_TOP);
		}
		return CeilTierOf(i, n);
	}
	static clearscope int CeilTierOf(int i, int n)
	{
		if (i < 0 || n < 3) return CEIL_TOP;
		double p = clamp(i / double(n - 2), 0.0, 1.0);
		return clamp(CEIL_START + int(round((CEIL_TOP - CEIL_START) * p)), CEIL_START, CEIL_TOP);
	}
	static double RankCeil() { return CeilTier() * RANK_BAND - RANK_HYS - 0.01; }
	static double RankFloor() { return max(0, (CeilTier() - CEIL_WINDOW - 1) * RANK_BAND); }

	// fromPlay: a move from play (kills, calm, hurt, DOWN, a death, a Score life, a Boss's step), held by the map's window
	// (RankPlayClamp); not play: a value the player or the World Tier set, kept as it is
	void RankSet(double r, String why, bool fromPlay = true)
	{
		let c = RSQMB_CvKeep.Find('rsqmb_rank');
		if (!c) return;
		double was = RankCur();
		r = clamp(r, 0.0, 100.0);
		double want = r;
		if (fromPlay) r = RankPlayClamp(was, r);
		if (fromPlay && want > r + 0.0001) RankAtTop(r);   // rankshow.zs: "TOP RANK FOR THIS MAP", once a map
		if (abs(r - was) < 0.0001) return;
		if (rkShadowAt <= 0) { rkShadowKnown.Clear(); rkShadowKnown.Push(c.GetFloat()); }
		c.SetFloat(r);
		rkShadowKnown.Push(r);
		rkShadow = r; rkShadowAt = gametic;
		if (debug) Console.Printf("RSQMB rank t%d %.2f -> %.2f (%s), color %s", level.maptime, was, r, why, TierText(TierOfRank(r)));
	}
	// a Score life earned (+rsqmb_rank_life_won, 6) or lost (-rsqmb_rank_life_lost, 3), RSQ Score
	void RankLife(bool won)
	{
		if (!RankOn() || RankCur() < 0) return;
		double d = (won ? rsqmb_rank_life_won : -rsqmb_rank_life_lost) * RankPace();
		RankSet(RankCur() + d, won ? "a Score life earned" : "a Score life lost");
	}
	// HELD (owner 2026-12-24 07:02, of RSQ Arcade Systems' route: "maybe successive levels introduce higher tier monsters and we step away from the current rank-up-by-combat angle"):
	// "rank.hold" 1 by its service, on every map of a route: what play does moves Rank no more, up or down. The route sets the color (rank.step). Off a route nothing asks for it.
	bool rkHeld;
	void RankAdd(double d, String why)
	{
		if (rkHeld || !RankOn()) return;
		if (d > 0 && level.MapName ~== "RSQAMB") return;   // (2026-12-23) RSQ Arcade Systems' AMBUSHED! is in no set of maps, so it has no ceiling: Rank does not rise there
		double r = RankCur();
		if (r < 0) return;
		RankSet(r + d * clamp(rsqmb_rank_speed, 0.0, 4.0) * RankPace(), why);
	}

	// THE COMEBACK (owner 2026-12-07 20:19, "do both right now"): RSQ SlowMo's DOWN tells power.zs RSQMB_RSQDownJoin.
	// A REVIVE (you got up) gives back RANK_REVIVE, what going DOWN cost; the DOWN's first REVENGE (a target killed by
	// you) adds RANK_REVENGE once (0 since 2026-12-19). So a DOWN you get up from evens out.
	void RankComeback(int pn, bool revenge)
	{
		if (pn < 0 || pn >= MAXPLAYERS) return;
		if (revenge)
		{
			if (rkRevenged[pn]) return;
			rkRevenged[pn] = true;
			if (RANK_REVENGE > 0) RankAdd(RANK_REVENGE, "a REVENGE");
		}
		else RankAdd(RANK_REVIVE, "a REVIVE");
	}

	// tierup.zs: a Boss won or lost moved the World Tier one colour; Rank goes with it (into that colour, just past its edge)
	void RankToTier(int t, bool up)
	{
		// tierup.zs writes the World Tier to t right after this (or leaves it, when t is the colour it stands at): that is
		// this mod's own write, not someone else's, so RankTick must not take it as the slider and move Rank to the middle of
		// t's colour (it did: the Boss's +RANK_BOSS_UP was overwritten whenever the colour changed)
		RankTierWrote(t);
		if (!RankOn()) return;
		double r = RankCur();
		if (r < 0) return;
		if (CeilOn()) { RankSet(r + BossStep(up ? 1 : -1), up ? "a Boss won (inside the map's window)" : "a Boss lost (inside the map's window)"); return; }
		double lo = (t - 1) * RANK_BAND, hi = t * RANK_BAND;
		if (up) RankSet(max(r, lo + RANK_HYS + 0.5), String.Format("a Boss won: color %s", TierText(t)));
		else RankSet(min(r, hi - RANK_HYS - 0.5), String.Format("a Boss lost: color %s", TierText(t)));
	}

	// ONE COLOR BY HAND (2026-12-23; RSQ Arcade Systems' knife switch, "rank.step"; owner 12:50: "some way to raise or lower monster tiers?"). Rank is
	// what moves, one color from where it stands, and the World Tier is written with it, as tierup.zs does for a Boss: a tier set alone would send Rank to
	// that color's middle. It is the player's own setting, so the map's window (RankPlayClamp) does not hold it. With Rank off the World Tier alone moves.
	int RankTierNow()
	{
		let wc = TuWorld();
		if (wc) return clamp(RankTierPending(wc.GetInt()) ? rkTierSeen : wc.GetInt(), 1, TOP_TIER);
		return RankOn() && RankCur() >= 0 ? TierOfRank(RankCur()) : 0;
	}
	int RankStep(int dir)
	{
		int was = RankTierNow(), t = clamp(was + dir, 1, TOP_TIER);
		if (was < 1 || t == was) return 0;
		let wc = TuWorld();
		if (wc) RankTierWrote(t);
		if (RankOn())
		{
			// the same place in the next color, clear of its edges by the hysteresis (the last color is only four points deep)
			double lo = (t - 1) * RANK_BAND + RANK_HYS + 0.5, hi = min(t * RANK_BAND, 100.0) - RANK_HYS - 0.5, r = RankCur();
			RankSet(clamp((r < 0 ? (was - 0.5) * RANK_BAND : r) + dir * RANK_BAND, lo, hi), String.Format("the switch: color %s", TierText(t)), false);
		}
		rkPendTier = 0;
		if (wc) wc.SetInt(t);
		if (debug) Console.Printf("RSQMB rank: the switch, %s -> %s, Rank %.1f", TierText(was), TierText(t), RankCur());
		return t;
	}

	// ---- the hooks (handler.zs) ---------------------------------------------------------------------------------------
	void RankKill(Actor victim, Actor killer)
	{
		if (!RankOn() || !killer || !killer.player || !victim || victim.player || !victim.bISMONSTER || !victim.bCOUNTKILL) return;
		int now = level.maptime;
		rkChain = (now - rkLastKill <= CHAIN_TICS) ? rkChain + 1 : 1;
		rkLastKill = now;
		double share = RANK_MAP_KILLS / max(level.total_monsters, 1);
		double chainK = 1.0 + double(min(rkChain - 1, RANK_CHAIN_MAX)) / RANK_CHAIN_MAX;   // 1x alone .. 2x at a full chain
		RankAdd(share * chainK, rkChain > 1 ? String.Format("kill, chain %d (map of %d)", rkChain, level.total_monsters) : String.Format("kill (map of %d)", level.total_monsters));
	}
	void RankPlayerDied(Actor p)
	{
		if (!p || !p.player) return;
		RankAdd(-RANK_DEATH, "died");
	}
	void RankDamaged(WorldEvent e)
	{
		let p = e.Thing;
		if (!p || !p.player || e.Damage <= 0) return;
		int now = level.maptime;
		rkHurtAt = now;
		rkCalmFrom = 0;
		if (BfBusy()) rkFightHurt = true;
		drDmg += e.Damage;
		if (!RankOn()) return;
		rkHitAt.Push(now); rkHitAt.Push(e.Damage);
		int sum = 0;
		for (int i = 0; i < rkHitAt.Size(); i += 2)
		{
			if (now - rkHitAt[i] > RANK_HEAVY_SECS * TICRATE) { rkHitAt.Delete(i, 2); i -= 2; continue; }
			sum += rkHitAt[i + 1];
		}
		int maxHp = max(1, p.player.mo ? p.player.mo.GetMaxHealth(true) : 100);
		if (sum >= maxHp * RANK_HEAVY_FRAC && (rkHeavyAt <= 0 || now - rkHeavyAt >= RANK_HEAVY_EVERY * TICRATE))
		{
			rkHeavyAt = now;
			RankAdd(-RANK_HEAVY, String.Format("heavy damage, %d in %d s", sum, RANK_HEAVY_SECS));
		}
	}

	// tierup.zs TierUpOnKill: a Boss won without being hurt in its fight
	void RankCleanWin()
	{
		if (!rkFightHurt) RankAdd(RANK_CLEAN * FightShare(), "a clean Boss win");
	}

	// ---- every tic (handler.zs WorldTick) ------------------------------------------------------------------------------
	void RankTick()
	{
		int now = level.maptime;
		bool busy = BfBusy();
		if (busy && !rkWasBusy) rkFightHurt = false;                    // a fight begins
		if (!busy && rkWasBusy && DirOn())                              // a fight ends: relax
		{
			drRelaxTill = now + clamp(rsqmb_dir_relax, 0, 120) * TICRATE;
			if (debug) Console.Printf("RSQMB director t%d: a fight ended, relax %d s", now, rsqmb_dir_relax);
		}
		rkWasBusy = busy;
		DirTick(now, busy);
		if (!RankOn()) { rkPendTier = 0; return; }
		let wc = TuWorld();
		double r = RankCur();
		if (r < 0)
		{
			// first tic with Rank on: start from the World Tier as it stands, the middle of its colour
			int w = wc ? clamp(wc.GetInt(), 1, TOP_TIER) : 1;
			RankSet((w - 1) * RANK_BAND + RANK_BAND * 0.5, String.Format("Rank starts at Monster Tier %s", TierText(w)), false);
			return;
		}
		RankShowTick(r);   // rankshow.zs: the HUD line's flash when the whole number moves, the map's-top flag
		if (now % 7 != 3) return;
		// a new map moves the window up: Rank is lifted to its floor, once a map (never pulled down: a Rank over the ceiling
		// was set by the player, and stays; RankPlayClamp)
		if (!rkMapLifted)
		{
			rkMapLifted = true;
			if (debug)
			{
				int mi, mc; [mi, mc] = MapStepAny();
				String src = (RSQMB_MapOrder.Get() && RSQMB_MapOrder.Get().Where(level.MapName) >= 0) ? "the WAD's map order" : "by its name";
				if (MapStep() < 0) Console.Printf("RSQMB rank: map %s, %d of %d (%s): no ceiling here", level.MapName, mi + 1, mc, src);
				else Console.Printf("RSQMB rank: map %s is %d of %d in its set (%s), ceiling %s, window from %s", level.MapName, mi + 1, mc, src, TierText(CeilTier()), TierText(TierOfRank(RankFloor())));
			}
			if (CeilOn() && r < RankFloor()) RankSet(RankFloor(), String.Format("the map's window (%s up to %s)", TierText(TierOfRank(RankFloor())), TierText(CeilTier())), false);
		}
		// players: DOWN (SlowMo). A Score life is Score's own "rank.life" (RankLife), never counted here (2026-11-27)
		if (!svcChecked) FindServices();
		let sm = smSvc;   // handler.zs FindServices
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			bool dn = sm && sm.GetInt("down", "", pn) == 1;
			if (dn && !rkWasDown[pn]) { RankAdd(-RANK_DOWN, "went DOWN"); rkRevenged[pn] = false; }
			rkWasDown[pn] = dn;
			// GONE 2026-11-27: Rank's own check of RSQ Score's "lives" (RANK_LIFE, 4 a life spent outside a fight). Score
			// reports every life itself ("rank.life", RankLife), so one life cost 12 and LUCKY at the kiosk (Score's
			// "life.spend", no "rank.life") cost 4. Owner: "Yes, cost what the row says": a lost life costs Rank Down per
			// Life once, LUCKY no Rank.
		}
		// calm combat: in combat (the director's count) and not hurt for RANK_CALM_SECS
		if (drBusy > 0 && !busy)
		{
			if (rkCalmFrom == 0) rkCalmFrom = now;
			else if (now - rkCalmFrom >= RANK_CALM_SECS * TICRATE)
			{
				rkCalmFrom = now;
				int mk = level.totaltime - level.maptime + 1;
				if (rkMapKey != mk) { rkMapKey = mk; rkMapCalm = 0; }
				double give = min(RANK_CALM, RANK_MAP_CALM - rkMapCalm);
				if (give > 0) { rkMapCalm += give; RankAdd(give, String.Format("%d s in combat unhurt (%.1f of %.1f this map)", RANK_CALM_SECS, rkMapCalm, RANK_MAP_CALM)); }
			}
		}
		else if (drBusy == 0) rkCalmFrom = 0;
		// the World Tier follows the colour (past the hysteresis), but never during a fight
		if (!wc) return;
		// a Boss's win or loss is about to move the colour (tierup.zs): it writes it, not this
		if (tuAt.Size() || tdAt.Size()) return;
		int cur = clamp(wc.GetInt(), 1, TOP_TIER);
		if (RankTierPending(wc.GetInt())) return;   // a write of ours is on its way: wait for it (RankTierWrote)
		if (rkTierSeen == 0) rkTierSeen = cur;
		else if (cur != rkTierSeen)
		{
			// set from outside (the slider, a Boss won or lost): Rank goes to the middle of that colour, so the two agree
			rkTierSeen = cur;
			rkPendTier = 0;
			RankSet((cur - 1) * RANK_BAND + RANK_BAND * 0.5, String.Format("Monster Tier set to %s", TierText(cur)), false);
			return;
		}
		r = RankCur();
		int want = cur;
		if (r >= cur * RANK_BAND + RANK_HYS) want = TierOfRank(r);
		else if (r < (cur - 1) * RANK_BAND - RANK_HYS) want = TierOfRank(r);
		if (want == cur) { rkPendTier = 0; return; }
		if (busy) { if (rkPendTier != want && debug) Console.Printf("RSQMB rank: color %s waits for the fight to end", TierText(want)); rkPendTier = want; return; }
		RankTierWrote(want);   // pending until the cvar shows it (rkTierSeen = want)
		wc.SetInt(want);
		rkPendTier = 0;
		RankShowColour(cur, want);   // rankshow.zs: RANK UP! / RANK DOWN in the world and a toast (VisualRewards, by name)
		if (debug) Console.Printf("RSQMB rank t%d %.2f: Monster Tier %s -> %s", now, r, TierText(cur), TierText(want));
	}


	// ---- the director ----------------------------------------------------------------------------------------------------
	// THE MAP'S MONSTERS, ONE KEPT LIST (design/codereads/Miniboss.md section 8; design/HANDOFF_2026-12-22_1230.md): every
	// monster as it is born (handler.zs WorldThingSpawned), and the whole map walked afresh every 5 seconds and after a load
	// (the list is not saved), which also finds a thing made a monster after its birth and drops what is gone. The dead
	// stay: a raised one is the same object.
	const DIR_LIST_EVERY = 175;
	transient Array<Actor> dirMon;
	transient int dirMonAt;
	transient bool dirMonHave;
	void DirMonsters(int now)
	{
		if (dirMonHave && now >= dirMonAt && now - dirMonAt < DIR_LIST_EVERY) return;
		dirMonHave = true; dirMonAt = now;
		dirMon.Clear();
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next())) if (a.bISMONSTER) dirMon.Push(a);
	}
	void DirBorn(Actor a) { if (dirMonHave && a && a.bISMONSTER) dirMon.Push(a); }

	void DirTick(int now, bool busy)
	{
		// the damage average halves every 4 s (0.5 ^ (1/140) a tic)
		drDmg *= 0.99506;
		if (now % 7 == 0)
		{
			int n = 0, hp = 100;
			for (int pn = 0; pn < MAXPLAYERS; pn++)
			{
				if (!playeringame[pn] || !players[pn].mo) continue;
				let p = players[pn].mo;
				hp = min(hp, p.health);
				// (performance, 2026-11-27) the count is read only up to DIR_BUSY_CAP (intensity's clamp(n / 8), drBusy as "any"):
				// past it the rest of the 1536-unit block scan changed nothing but the debug line's number, so it stops there
				// (the full count while the debug log is on)
				if (n >= DIR_BUSY_CAP && !debug) continue;
				// (2026-12-22: every thing in the blocks within 1,536 units was looked at here, 0.045 ms a tic on the rig in a
				// fight, all map long. Now the map's monsters only: DirMonsters, below. The same test, so the same count: a
				// monster within 1,536 units was in those blocks, unless it is kept out of the block map, which is asked.)
				DirMonsters(now);
				for (int k = dirMon.Size() - 1; k >= 0; k--)
				{
					let a = dirMon[k];
					if (a && a.target == p && a.bISMONSTER && !a.bFRIENDLY && a.health > 0 && !a.bCORPSE && !a.bNOBLOCKMAP && a.Distance2D(p) < 1536)
					{
						n++;
						if (n >= DIR_BUSY_CAP && !debug) break;
					}
				}
			}
			drBusy = n;
			double d = clamp(drDmg / 60.0, 0.0, 1.0);
			double b = clamp(n / double(DIR_BUSY_CAP), 0.0, 1.0);
			double h = clamp((60 - hp) / 60.0, 0.0, 1.0);
			drInt = clamp(0.5 * d + 0.35 * b + 0.3 * h, 0.0, 1.0);
			if (debug && now % 70 == 0) Console.Printf("RSQMB director t%d: intensity %.2f (damage %.0f, %d after you, health %d)%s", now, drInt, drDmg, n, hp,
				now < drRelaxTill ? " RELAX" : (drInt >= DIR_HOT ? " HOT" : (drInt < DIR_COAST ? " coasting" : "")));
		}
		RelaxTick(now);
	}

	// the meter does not fill in a relax (bossfight.zs Fill)
	clearscope bool DirRelaxing() { return DirOn() && level.maptime < drRelaxTill; }

	// bossfight.zs, the due fight: "" to go, or the line under the meter while the director holds it. Never a card call.
	String DirHold(RSQMB_Meter m, bool big)
	{
		if (!DirOn() || !m || (big ? m.exForce : m.force)) { drHoldFrom = 0; return ""; }
		int now = level.maptime;
		int cap = clamp(rsqmb_dir_hold, 0, 30) * TICRATE;
		if (drInt < DIR_HOT || cap <= 0) { drHoldFrom = 0; return ""; }
		if (drHoldFrom == 0) { drHoldFrom = now; if (debug) Console.Printf("RSQMB director t%d: intensity %.2f, the fight is held (at most %d s)", now, drInt, cap / TICRATE); }
		if (now - drHoldFrom >= cap) return "";
		return big ? "Big Boss: Get Ready" : "Boss: Get Ready";
	}
	void DirHoldDone() { drHoldFrom = 0; }

	// bossfight.zs, the fight coming by itself: tics a full meter has waited, counting double while the player coasts
	transient int drCoast;
	int DirWaited(int readyAt)
	{
		int now = level.maptime;
		if (DirOn() && drInt < DIR_COAST) drCoast++;
		return (now - readyAt) + (DirOn() ? drCoast : 0);
	}
	void DirCoastReset() { drCoast = 0; }

	// RELAX: monsters after a player fire less from range; each one's own MinMissileChance comes back after
	void RelaxTick(int now)
	{
		bool on = now < drRelaxTill;
		if (!on)
		{
			if (drCalmA.Size())
			{
				for (int i = 0; i < drCalmA.Size(); i++) if (drCalmA[i]) drCalmA[i].MinMissileChance = drCalmMmc[i];
				if (debug) Console.Printf("RSQMB director t%d: relax over, %d monster(s) back to their own aim", now, drCalmA.Size());
				drCalmA.Clear(); drCalmMmc.Clear();
			}
			return;
		}
		if (now % 17 != 5) return;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let p = players[pn].mo;
			let bi = BlockThingsIterator.Create(p, 1536);
			while (bi.Next())
			{
				let a = bi.thing;
				if (!a || !a.bISMONSTER || a.bFRIENDLY || a.health <= 0 || a.target != p || drCalmA.Find(a) < drCalmA.Size()) continue;
				drCalmA.Push(a); drCalmMmc.Push(a.MinMissileChance);
				a.MinMissileChance = max(a.MinMissileChance, DIR_RELAX_MMC);
			}
		}
	}
}

// A NEW GAME STARTS AT THE STARTING RANK (owner 2026-11-23 09:13: "sometimes i start a game with a high rank, is that normal
// or does it carry over in ini?"). It carried over: Rank and the World Tier it writes are server cvars, kept in the ini, so
// a new game began where the last one stopped. Now a new game sets Rank to Starting Rank (rsqmb_rank_start, 0) and RSQ
// Monsters' World Tier (by name) to that Rank's colour. A savegame still brings back its own (the engine keeps server
// cvars in a save). Rank off: the World Tier is left as the page sets it, as before.
class RSQMB_RankNewGame : StaticEventHandler
{
	override void NewGame()
	{
		if (!RSQMB_Handler.RankOn()) return;
		double r = clamp(rsqmb_rank_start, 0.0, 100.0);
		let rc = RSQMB_CvKeep.Find('rsqmb_rank');
		if (rc) rc.SetFloat(r);
		let wt = RSQMB_CvKeep.Find('rsq_mon_worldtier');
		if (wt) wt.SetInt(RSQMB_Handler.TierOfRank(r));
		if ((rsqmb_debug ? 1 : 0)) Console.Printf("RSQMB rank: a new game starts at Rank %.0f (Monster Tier %d)", r, RSQMB_Handler.TierOfRank(r));
	}
}
