// ============================================================================
// RS_ScoreHandler -- the driver. Counts the map, scores the kills, pays the
// rewards. Everything here is play scope.
//
// WHAT REPLACED WHAT, so nobody goes looking for the old machinery:
//   the ACS `kill` script + TID juggling      -> WorldThingDied and real references
//   A_RadiusGive(16383, RGF_NOSIGHT) census   -> ThinkerIterator
//   the 19-name Zandronum monster table       -> gone; the iterator sees everything
//   the Sender_/SToC_ client data channel     -> gone; play state is already shared
//   warping the corpse to test line of sight  -> three LineTraces (see event.zs)
//
// THE ONE RULE: nothing in this file may read consoleplayer, a user cvar, or
// anything else that is one machine's opinion. Scoring has to come out identical
// everywhere. The HUD is the only place that is allowed to care whose screen it is.
// ============================================================================

class RS_ScoreHandler : EventHandler
{
	// ---- this map ----------------------------------------------------------
	int threshold;          // points for one reward
	int utKillsNeeded;      // Untouchable's two thresholds, off the census
	int utHPNeeded;
	int totalMonsters;
	int totalPoints;

	// Monsters that were standing here when the map loaded. A kill of anything not
	// in this list pays reduced base -- that is the anti-farming rule, and because a
	// monster is REMOVED from the list when it dies, an Arch-vile raising the same
	// corpse five times cannot pay five times either.
	private Array<Actor> m_counted;

	private Array<RS_ScoreBonus> m_bonuses;

	// The breakdown's labels and colours, as PLAIN STRINGS, index 0 being the Base
	// row. The HUD is ui scope: it may READ play data but it may not CALL a play
	// function, so asking a bonus for its own name at draw time is not allowed.
	// Resolving them once here, in play scope, is what makes them readable there.
	Array<String> rowName;
	Array<String> rowColor;
	Array<int> rowIcon;     // a Champion row's icon (graphics/RSSCCH00-21, design/icons style B, owner 11-10), -1 none
	// the first breakdown row of each bonus (a bonus may have several: RowCount, bonus.zs)
	private Array<int> m_rowBase;

	// ------------------------------------------------------------- map start

	override void WorldLoaded(WorldEvent e)
	{
		RS_ScoreRegistry.GetBonuses(m_bonuses);
		BuildRowLabels();

		Census();
		ComputeThreshold();
		m_censusAgain = true;   // and once more after the first tic (CensusAfterFirstTic)
		m_censusLate = true;    // and a second in

		// Score_CalcMapPoints' tail: rescale each player's progress against the new
		// map's threshold, so 40% of the way there stays 40% of the way there even
		// though the number itself has changed. scorePercent is kept current every
		// tic, so there is nothing to stash at map exit.
		//
		// The original adds one fixed-point unit here (`percent + 1`) purely because
		// FixedMul truncates. Doubles do not, so there is nothing to counter.
		if (!e.IsSaveGame)
		{
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				if (!playeringame[i] || !players[i].mo) { continue; }

				let tr = GetTracker(players[i].mo);
				if (!tr) { continue; }

				tr.score = int(threshold * tr.scorePercent);
			}
		}

		if (DebugOn())
		{
			Console.Printf("RS_Score: %d monsters, %d points, threshold %d (UT %d kills / %d hp)",
				totalMonsters, totalPoints, threshold, utKillsNeeded, utHPNeeded);
		}
	}

	// Every monster standing on the map, counted exactly. ACS could not do this: it
	// spawned a dummy and fired A_RadiusGive across the whole map so that every
	// monster would pick up a trigger item that called back, and where the engine
	// lacked RGF_NOSIGHT it fell back to a hardcoded list of nineteen Doom 2 monsters
	// -- which means our own monster pack would have been invisible to it.
	// WHAT IS A KILL. A monster the level counts toward its kills (+COUNTKILL) -- not any actor
	// flagged a monster. Brutal Doom spawns helper actors that carry ISMONSTER and big health
	// and "die" as effects play out: one Brutal Doom imp (80 health) scored 1305, because a
	// blood smear (BootSmearerRed, 1000 health) died too and was paid as a kill (measured on
	// QZD 17.3 with brutal22test6; the engine's own kill count said 1). Lost Souls are the one
	// real monster Doom leaves uncounted, and Dakka paid for them, so they still count.
	//
	// AND A REPLACEMENT OF A REAL MONSTER, whatever its flags say. A monster set may rename a stock
	// monster and drop its COUNTKILL: Brutal Doom's WolfensteinSS is EvilMarine, a real soldier that
	// the level does not count (measured, rig B: five killed, none in killed_monsters, so none were
	// paid). Its replacee is a counted monster, so it is a kill. Brutal Doom's helpers (the smears,
	// Dying_Headshot, DyingSergeant, PoorPinkyLostHisArm) are spawned by name and replace nothing,
	// so they stay out.
	static bool IsScorable(Actor a)
	{
		if (!a || !a.bIsMonster) return false;
		if (a.bCountKill) return true;
		// AN EXTRA BODY ANOTHER MOD SPAWNED is not a kill whatever it replaces (boost.zs NOT_A_KILL):
		// Champions' Indigo clones keep the parent's class and lose COUNTKILL, so with Brutal Doom (whose
		// classes replace counted monsters) every clone paid a full base, and in vanilla none did.
		if (RS_Boost.NotAKill(a)) return false;
		class<Actor> ls = "LostSoul";
		class<Actor> mine = a.GetClass();
		class<Actor> was = Actor.GetReplacee(mine);
		if (ls && (a is ls || was == ls)) return true;
		if (!was || was == mine) return false;
		let def = GetDefaultByType(was);
		return def && def.bIsMonster && def.bCountKill;
	}

	private void Census()
	{
		m_counted.Clear();
		totalMonsters = 0;
		totalPoints   = 0;

		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor a;

		while (a = Actor(it.Next()))
		{
			if (!IsScorable(a) || a.bFriendly || a.health <= 0) { continue; }

			totalMonsters += 1;
			totalPoints   += a.GetSpawnHealth();
			m_counted.Push(a);
		}
	}

	// [11-09 score-fix] THE CENSUS AGAIN, AFTER THE MAP'S FIRST TIC (design/SCORE_EXPANSION.md A2). WorldLoaded runs
	// before any thinker has ticked (QZD 17.3's own source, tag qzd17.3: g_level.cpp:1455 P_SetupLevel, then
	// :1525-1527 WorldLoaded; the first P_Ticker comes after). A map thing that is a RandomSpawner only makes its
	// monster in PostBeginPlay (randomspawner.zs:153-183), and PostBeginPlay runs on the first RunThinkers
	// (dthinker.cpp:602-610) -- so every RSQ Monsters ColorfulHell map spawn (RS_<Fam>Colourset, a RandomSpawner,
	// RS_Roster.zs CHDial) and every rare-colour stub (RS_BrownImp etc.: a plain Actor whose first states
	// A_SpawnItemEx the colourset or the real class) was missing from the census, so every CH kill paid
	// rs_score_farmpercent (Raised Monster Pay: full at its default 100, the fraction once lowered) and the map's
	// threshold was worked out from almost no monsters. Children spawned during that first RunThinkers are ticked
	// in the same call (the FreshThinkers loop, dthinker.cpp:152-160), so by the WorldTick of maptime 1 (P_Ticker:
	// WorldTick, then RunThinkers, then maptime++, p_tick.cpp:171-183) the map's monsters all stand. The census is taken
	// again there, whole, which is O(monsters) and stays exact: anything that died in tic 0 was already taken off.
	// What this also counts: monsters an ACS OPEN script spawned in that first tic (map population, not farming).
	// THE CENSUS ONCE MORE, A SECOND IN (2026-12-19, found on the rig in the owner's load order; design/ECONOMY.md 7.21, owner:
	// "Yes, fix default play"): Brutal Doom 22's and XMVE's monsters are put on the map by spawner actors that take longer
	// than one tic, so the census after the first tic still misses nearly all of them: Doom II MAP08 stood at 144 monsters
	// and 54,645 spawn health by tic 18, and both censuses read 5 monsters, 800 points. The bar was then its least size
	// (Round To, 10000) on every map of that load order, whatever the map held (a full MAP08 paid about 17 lives), and
	// Untouchable began at its least sizes. The census is taken a third time at one second, for every bar.
	private bool m_censusAgain;
	private bool m_censusLate;
	private void CensusAfterFirstTic()
	{
		if (m_censusLate && level.maptime >= 35)
		{
			m_censusLate = false;
			int was = threshold;
			Census();
			ComputeThreshold();
			if (threshold != was)
				for (int i = 0; i < MAXPLAYERS; i++)
				{
					if (!playeringame[i] || !players[i].mo) { continue; }
					let tr = GetTracker(players[i].mo);
					if (tr) tr.score = int(threshold * tr.scorePercent);
				}
			if (DebugOn()) Console.Printf("RS_Score: census one second in: %d monsters, %d points, threshold %d", totalMonsters, totalPoints, threshold);
		}
		if (!m_censusAgain || level.maptime < 1) return;
		m_censusAgain = false;
		int before = threshold;
		// (a monster another mod added in tic 0 is alive and scorable, so the new census has it too)
		Census();
		ComputeThreshold();
		// the same rescale WorldLoaded does: the share of the way to the next reward is kept, not the number
		if (threshold != before)
		{
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				if (!playeringame[i] || !players[i].mo) { continue; }
				let tr = GetTracker(players[i].mo);
				if (tr) tr.score = int(threshold * tr.scorePercent);
			}
		}
		if (DebugOn())
		{
			Console.Printf("RS_Score: census after the first tic: %d monsters, %d points, threshold %d (UT %d kills / %d hp)",
				totalMonsters, totalPoints, threshold, utKillsNeeded, utHPNeeded);
		}
	}

	// [11-09 score-fix] THE CENSUS FROM OUTSIDE (RS_ScoreService "census.take" / "census.add", awards.zs).
	// A monster on this list pays its full base ONCE (it comes off when it dies, WorldThingDied); anything else
	// pays rs_score_farmpercent. Two uses:
	//   a RETIER that swaps the body for a new actor (RSQ Monsters' RS_Retier.Swap): "census.take" the old body
	//     (1 = it was counted, and it is off the list now), then, only on 1, "census.add" the new one. One slot moves,
	//     so a monster counted at load still pays in full after a colour change, and one that was not still pays the
	//     fraction: no new payout is made.
	//   an ENCOUNTER / set piece that spawns monsters meant to be fought (not farmed): "census.add" each one.
	//     The map's threshold is not changed by it.
	private Array<Actor> m_paidFull;   // bodies that came off the census by dying (this map)
	private int FindCounted(Actor a)
	{
		// by hand, not Array.Find: see WorldThingDied's note on Find and object references
		for (int i = 0; i < m_counted.Size(); i++) if (m_counted[i] == a) return i;
		return -1;
	}
	int TakeFromCensus(Actor a)
	{
		if (!a) return -1;
		int at = FindCounted(a);
		if (at < 0) return 0;
		m_counted.Delete(at);
		return 1;
	}
	int AddToCensus(Actor a)
	{
		if (!a || a.health <= 0 || !IsScorable(a)) return -1;
		// ONE FULL PAYOUT PER MONSTER: a body that already paid in full (then was raised) is refused
		for (int i = 0; i < m_paidFull.Size(); i++) if (m_paidFull[i] == a) return -1;
		// a destroyed body leaves a null behind (the retier's old one, when nobody took it): dropped as we go
		for (int i = m_counted.Size() - 1; i >= 0; i--) if (!m_counted[i]) m_counted.Delete(i);
		if (FindCounted(a) >= 0) return 0;
		m_counted.Push(a);
		return 1;
	}

	// The formula, from score_levelstart.h. The average monster is worth the
	// same everywhere; what changes is how many of them a map asks you to get
	// through before a reward.
	// POINTS PER LIFE CHANGED MID-MAP (owner 2026-12-15): the front page's Points per Life takes effect at once, not at
	// the next map. Checked once a second; the share of the way to the next life is kept, as at a new map.
	private int lastLifePts;
	private void LifePointsChanged()
	{
		if (CvarInt("rs_score_life_points", 0) == lastLifePts) return;
		int before = threshold;
		ComputeThreshold();
		if (threshold == before) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) { continue; }
			let tr = GetTracker(players[i].mo);
			if (tr) tr.score = int(threshold * tr.scorePercent);
		}
	}

	// RSQ Gun Bonsai VR's Expanded Gun Bonsai, by name (absent: off)
	static bool ExpandedOn() { let c = RSSC_CvKeep.Find("rsq_gb_expanded1"); return c && c.GetInt() != 0; }
	// the tier row every kill on the map gets at the World Tier now (RSQ Monsters' rsq_mon_worldtier, by name; its Tiers
	// off or absent: none). The same numbers as rows_roster.zs's tier rows.
	static double WorldTierRow()
	{
		static const double ROW[] = { 0, 0, 0.10, 0.15, 0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50 };
		let on = RSSC_CvKeep.Find("rsq_mon_bdtier");
		let wt = RSSC_CvKeep.Find("rsq_mon_worldtier");
		if (!wt || (on && !on.GetBool())) return 0;
		return ROW[clamp(wt.GetInt(), 1, 10)];
	}
	bool expandedBar;   // this map's bar was sized the Expanded way (ComputeThreshold)

	private void ComputeThreshold()
	{
		int avg = (totalMonsters > 0) ? (totalPoints / totalMonsters) : 0;

		// 2026-12-19 (design/ECONOMY.md 7.15): Fewest Monsters defaults to 1, was 140. Under 140 monsters the bar was sized as
		// if the map had 140 of its average monster, so a small map of big monsters asked for several times what it holds
		// (Doom II MAP07: 19 monsters, about 20,000 points, a bar of 70,000-80,000). Now it is half the map's own points
		// there too, never under Round To.
		int monMin   = CvarInt("rs_score_monstermin",      1);
		int monMax   = CvarInt("rs_score_monstermax",    800);
		int scalar   = CvarInt("rs_score_monsterscalar",  50);
		int interval = max(CvarInt("rs_score_interval", 10000), 1);

		double mult = (scalar / 100.0) * clamp(totalMonsters, monMin, monMax);
		int    pts  = int(round(avg * mult));

		threshold = max(interval, ((pts + interval / 2) / interval) * interval);
		int fixedPts = CvarInt("rs_score_life_points", 0);   // Points per Life, the front page (owner 2026-12-15)
		// EXPANDED GUN BONSAI: THE BAR IS SIZED FROM WHAT THE MAP WILL PAY (2026-12-19, design/ECONOMY.md 6.1, owner: "1 a
		// map"). The bar above is half the map's BASE points, but a kill pays base x (1 + its bonus rows + its tier row) x
		// Rank's multiplier, so from Doom II MAP05 on a full map filled it 3 to 6 times (each life +6 Rank), while MAP01-04
		// filled it under once. With Lives per Map above 0 (1 by default; game balance, not behind Gun Bonsai VR's switch:
		// owner 2026-12-19 06:30) the bar is
		//   the map's points x (1 + 0.4 + the World Tier's row) x Rank's multiplier now / Lives per Map (1)
		// rounded to 5000, never under 5000: 0.4 is an average kill's bonus rows (a plain player gets about 0.8 of a life
		// from a full map, a stylish one 1), the tier row is the one every kill on the map will get (rows_roster.zs), and
		// Rank's multiplier is the one every payment gets (RankMult). About one life a full map at every tier and map size;
		// the Boss's life crate is on top. Fewest / Most Monsters, Target Size and Round To are not used then.
		expandedBar = false;
		let lc = RSSC_CvKeep.Find("rs_score_lives_per_map");
		double lives = lc ? clamp(lc.GetFloat(), 0.0, 4.0) : 1.0;   // 0: the bar above (half the map's base points), as before
		if (fixedPts <= 0 && lives > 0 && totalPoints > 0)
		{
			double expect = double(totalPoints) * (1.0 + 0.4 + WorldTierRow()) * RankMult();
			int stp = 5000;
			threshold = max(stp, int((expect / lives + stp / 2) / stp) * stp);
			expandedBar = true;
		}
		if (fixedPts > 0) threshold = fixedPts;
		lastLifePts = fixedPts;

		utKillsNeeded = clamp(totalMonsters / 10,   20,    100);
		utHPNeeded    = clamp(totalPoints   / 10, 2000,  10000);
	}

	// ---------------------------------------------------------------- players

	override void PlayerEntered(PlayerEvent e)
	{
		GiveTracker(e.PlayerNumber);
		ScoreReset(e.PlayerNumber);
		StartLives(e.PlayerNumber);
	}

	// A NEW GAME STARTS WITH A LIFE (owner 2026-11-23 09:29: "we need to start a new game with one life already (regardless
	// of what we decide)"): on the first map of a new game (RS_ScoreNewGame saw the engine's NewGame) each player holds
	// rs_score_start_lives (1) Score lives, quietly (no reward cue). A save or a later map: untouched.
	// 2026-11-27 (owner: "Keep lives and total"): with New Map Keeps at its default, Plus Rewards, ScoreReset leaves
	// extraLives alone on every later map, so the starting life is still held on map 2 unless it was spent.
	// LIVES FEED RANK (owner 2026-11-23 09:32, "yes" to: a Score life lost knocks RSQ Miniboss's Rank down, one earned bumps
	// it up; the tier follows Rank as before). RSQMB_Service "rank.life" by name: 1 earned, 0 lost. Nothing without Miniboss.
	static void RankLife(bool won)
	{
		let s = RSSC_Lookup.Find("RSQMB_Service").Next();
		if (s) s.GetInt("rank.life", "", won ? 1 : 0, 0, null);
	}

	private void StartLives(int pln)
	{
		let ng = RS_ScoreNewGame(StaticEventHandler.Find("RS_ScoreNewGame"));
		if (!ng || !ng.fresh[pln] || pln < 0 || pln >= MAXPLAYERS || !players[pln].mo) { return; }
		ng.fresh[pln] = false;
		let tr = GetTracker(players[pln].mo);
		if (!tr) { return; }
		int n = clamp(CvarInt("rs_score_start_lives", 1), 0, 9);
		if (tr.extraLives < n) { tr.extraLives = n; }
		if (DebugOn()) { Console.Printf("RS_Score: a new game: player %d starts with %d Score lives", pln, tr.extraLives); }
	}

	// Score_Reset, reading rs_score_startmode, with the original's four masks.
	//
	//   SMASK_ONLYREWARDS = REGENTIMER | REGENSPENT | EXTRALIVES | HASLIVES
	//   0  SMASK_ALL                            -- wipe everything
	//   1  SMASK_NOTDISPLAY                     -- keep the running total only
	//   2  SMASK_NOTDISPLAY & SMASK_NOTREWARDS  -- keep the total and the rewards
	//   3  0                                    -- keep everything
	//
	// HASLIVES IS NEVER CLEARED. The original says why in a comment worth repeating:
	// it is what stops the player being left in buddha at the start of a map.
	private void ScoreReset(int pln)
	{
		if (pln < 0 || pln >= MAXPLAYERS || !playeringame[pln]) { return; }

		let mo = players[pln].mo;
		if (!mo) { return; }

		let tr = GetTracker(mo);
		if (!tr) { return; }

		int mode = CvarInt("rs_score_startmode", 3);   // the default is Everything since 2026-12-14 (the owner's own setting became the series default); it was Plus Rewards (2) from 2026-11-27

		// every tic the tracker keeps is a map tic, and a new map's clock starts again at 0: all of them start clean
		// (tracker.zs NewMap: the HUD's glows, slow motion's cooldown, Spree, the breakdown, the chains, Rainbow)
		tr.NewMap(mode >= 2);
		let pn = RS_PhysicalNotes.Of(mo);   // physical.zs: its map tics too (Powder Keg, Hot Swap, Two Guns)
		if (pn) pn.NewMap();

		if (mode == 3) { return; }

		bool keepDisplay = (mode == 1 || mode == 2);
		bool keepRewards = (mode == 2);

		tr.score       = 0;
		tr.rewardCount = 0;
		tr.scorePercent = 0.0;

		if (!keepDisplay) { tr.displayScore = 0; }

		if (!keepRewards)
		{
			tr.regenTimer = 0;
			tr.regenSpent = 0;
			tr.extraLives = 0;
		}
	}

	override void PlayerRespawned(PlayerEvent e)
	{
		GiveTracker(e.PlayerNumber);
	}

	private void GiveTracker(int pln)
	{
		if (pln < 0 || pln >= MAXPLAYERS || !playeringame[pln]) { return; }

		let mo = players[pln].mo;
		if (!mo) { return; }

		if (!mo.FindInventory("RS_ScoreTracker"))
		{
			mo.GiveInventory("RS_ScoreTracker", 1);
		}
	}

	static RS_ScoreTracker GetTracker(Actor mo)
	{
		if (!mo) { return null; }
		return RS_ScoreTracker(mo.FindInventory("RS_ScoreTracker"));
	}

	// Taking a hit ends an Untouchable run (WorldThingDamaged, below with the boost marks). A NODAMAGE player keeps it,
	// which is what stops a scripted hit or a cutscene from wiping the streak.

	// ------------------------------------------------------------------ kills

	// ONE DEATH HOOK, ONE BLOW HOOK (work order item 4). The engine called four of Score's handlers one after another
	// for every blow (this one, RS_ScoreShots, RS_ComboLedger, RS_ScorePanels) and two for every death (this one,
	// RS_ScoreShots). They stand side by side in MAPINFO with the same order number, and no other mod's handler can come
	// between them, so this handler is the one the engine calls now and it calls the others itself, in that order.
	private transient RS_ScoreShots m_hShots;
	private transient RS_ComboLedger m_hLedger;
	private transient RS_ScorePanels m_hPanels;
	private transient bool m_hGot;
	private transient RS_Blow m_blow;
	private transient int m_blowDeep;
	private void ScGet()
	{
		if (m_hGot) return;
		m_hGot = true;
		m_hShots = RS_ScoreShots.Get();
		m_hLedger = RS_ComboLedger.Get();
		m_hPanels = RS_ScorePanels.Get();
	}
	override void WorldThingDied(WorldEvent e)
	{
		ScDiedOwn(e);
		ScGet();
		if (m_hShots) m_hShots.ScDied(e);
	}
	private void ScDiedOwn(WorldEvent e)
	{
		Actor victim = e.Thing;
		RS_Boost.NoteDeath(self, victim);   // boost.zs: an Undying champion's heart, before its master
		if (!victim || !IsScorable(victim)) { return; }

		// ONE BODY, ONE KILL. A morphed monster's death kills its original first (AActor::Die calls
		// the original's Die before its own WorldThingDied, p_interaction.cpp), and both are
		// monsters: the original is paid and names its morph (Alternative) as paid with it, so the
		// morph's own death on the same tic is not paid again. Measured, rig B: an imp morphed into a
		// counted monster and killed paid 63 + 11 before this.
		if (WasScored(victim) || (victim.Alternative && WasScored(victim.Alternative))) { return; }

		// Who gets the credit: the killing blow's damage source (RS_ScoreShots heard it in
		// WorldThingDamaged, just before Die), walked up out of any projectile to the thing that
		// fired it. NOT victim.target alone: Die() sets the target to the source only when there IS
		// a source (p_interaction.cpp), so a monster that was chasing you and died in a crusher still
		// had you as its target -- and was paid to you as your kill (measured, rig B: an imp crushed
		// with no source paid 60 + Spree). The target is the fallback for a death that came some
		// other way than a blow.
		Actor src; bool known;
		[src, known] = RS_ScoreShots.KillSource(victim);
		Actor killer = known ? src : victim.target;
		int guard = 0;
		while (killer && killer.bMissile && killer.target && guard < 8)
		{
			killer = killer.target;
			guard += 1;
		}

		bool playerKill = killer && killer.player != null;

		// BORN DEAD. A Pain Elemental's Lost Soul that has no room is killed in the tic it was
		// spawned, by the Elemental itself (painelemental.zs A_PainShootSkull: ClearCounters, then
		// DamageMobj(self, self, TELEFRAG_DAMAGE)). Lost Souls count, so each of those paid every
		// player as Infighter (measured, rig B: 8 of 13 Lost Soul deaths in a vanilla sweep). No
		// player did anything: a monster that never lived a tic pays nothing unless a player killed it.
		if (!playerKill && victim.GetAge() <= 1) { return; }

		// RING OUT. The level (a crusher, a pit) or another monster finished it, but a player's
		// Force, kick, punch or bash had just sent it there: that player earned it (melee.zs).
		Actor pusher = null;
		if (!playerKill && victim.GetAge() > 1)
		{
			pusher = RS_ScoreShots.LaunchedBy(victim);
			if (pusher && pusher == killer) pusher = null;
		}

		if (!pusher)
		{
			// Killed by the level itself -- a crusher, a damaging floor, a script. These
			// pay nothing.
			if (!killer) { return; }
		}

		bool selfKill  = killer && (killer == victim);
		bool monsterOn = killer && !selfKill && !killer.player && killer.bIsMonster && !killer.bFriendly;
		// CIVIL WAR / TURNCOAT (11-03, sheet N13, N14): a monster the player's Infight or Charm grenade turned made the
		// kill: his, not everyone's Infighter (a charmed one is friendly, so it reads as a friendly monster's kill)
		Actor turner = null;
		if (killer && !selfKill && !killer.player && killer.bIsMonster)
		{
			int by = RS_Svc.Int(RS_Svc.GRENADE, "turned.by", 0, killer);
			if (by >= 0 && by < MAXPLAYERS && playeringame[by] && players[by].mo) turner = players[by].mo;
		}
		bool turncoat = false;
		if (turner && !pusher) { pusher = turner; turncoat = true; }

		if (pusher) { selfKill = false; monsterOn = false; playerKill = true; killer = pusher; }

		if (!selfKill && !monsterOn && !playerKill) { return; }

		let ev = RS_ScoreEvent.Create(victim, playerKill ? killer : null, e.Inflictor, victim.DamageTypeReceived);
		ev.selfInflicted    = selfKill;
		ev.monsterOnMonster = monsterOn;
		ev.ringOut          = pusher != null && !turncoat;
		ev.turncoat         = turncoat;
		ev.utKillsNeeded    = utKillsNeeded;
		ev.utHPNeeded       = utHPNeeded;

		NoteScored(victim);
		if (victim.Alternative) NoteScored(victim.Alternative);

		// Anti-farming. A monster that was not on the map at load -- spawned by a
		// script, raised from the dead, a Lost Soul thrown by a Pain Elemental --
		// pays rs_score_farmpercent percent (100 by default: full; lower it to stop farming). Taking it off the list here is what stops the same
		// corpse being farmed by an Arch-vile.
		// Compared by hand rather than with Array.Find: Find on an array of object
		// references does not reliably report a miss, which quietly turned this whole
		// rule off -- a dummy spawned after the census still paid full base.
		int at = -1;
		for (int i = 0; i < m_counted.Size(); i++)
		{
			if (m_counted[i] == victim) { at = i; break; }
		}

		if (at < 0)
		{
			int pct = clamp(CvarInt("rs_score_farmpercent", 100), 0, 100);
			// A MONSTER THAT ALREADY PAID AND ROSE AGAIN (owner 2026-12-19 06:38, design/ECONOMY.md 6.9): an Arch-vile's
			// raise, or an Abyss monster's own second life, is the same body dying twice, and with Raised Monster Pay at
			// its default 100 it paid in full each time: an Arch-vile left alive was a Score tap. A body on the paid list
			// (m_paidFull) pays Risen Monster Pay (rs_score_risenpercent, 25) the next times. A monster that only came late
			// (a script's, a Pain Elemental's Lost Soul, a miniboss's thrall) is not on that list: Raised Monster Pay, as before.
			bool risen = false;
			for (int i = 0; i < m_paidFull.Size() && !risen; i++) risen = m_paidFull[i] == victim;
			if (risen) pct = min(pct, clamp(CvarInt("rs_score_risenpercent", 25), 0, 100));
			else m_paidFull.Push(victim);   // a late monster has now paid too: raised, it is risen like any other (rig: a monster spawned after the census paid 75, 60, 84 over three lives)
			ev.basePoints = (ev.basePoints * pct) / 100;
		}
		else
		{
			m_counted.Delete(at);
			m_paidFull.Push(victim);   // [11-09 score-fix] so "census.add" cannot put it back (AddToCensus)
		}

		if (selfKill || monsterOn)
		{
			AwardEveryone(ev);
			return;
		}

		AwardKiller(ev);
	}

	// BOOST MARKS (boost.zs): a fact about a monster noted when something ELSE died first (an Undying
	// champion's heart names its master). Saved with the level; dead entries are dropped as it grows.
	Array<Actor> m_markV;
	Array<Name>  m_markWhy;
	Array<int>   m_markTic;
	void Mark(Actor v, Name why)
	{
		if (!v || Marked(v, why)) return;
		for (int i = m_markV.Size() - 1; i >= 0; i--) if (!m_markV[i]) { m_markV.Delete(i); m_markWhy.Delete(i); m_markTic.Delete(i); }
		m_markV.Push(v);
		m_markWhy.Push(why);
		m_markTic.Push(level.maptime);
	}
	bool Marked(Actor v, Name why)
	{
		for (int i = 0; i < m_markV.Size(); i++) if (m_markV[i] == v && m_markWhy[i] == why) return true;
		return false;
	}
	// tics since the mark, or -1
	int MarkedSince(Actor v, Name why)
	{
		for (int i = 0; i < m_markV.Size(); i++) if (m_markV[i] == v && m_markWhy[i] == why) return level.maptime - m_markTic[i];
		return -1;
	}
	static RS_ScoreHandler Get() { return RS_ScoreHandler(EventHandler.Find("RS_ScoreHandler")); }

	// A LEGENDARY'S RISE (rows.zs Strike While It Rises): the first blow seen on a risen legendary marks the rise -- the
	// refill and the transform come together, and the next hit is soon after. A kill within 2 s of the mark pays.
	// LegenDoom's "risen" token, looked up by name ONCE (performance, 2026-11-27): this event runs for every blow on every
	// monster, and RS_Boost.Transformed turned the name into a class on each one. The class a name names cannot change in
	// a session, so the answer is the same; null without LegenDoom, as Has() reads it then. Transient: found again after a load.
	private transient bool m_ldReady;
	private transient class<Inventory> m_ldRisen;
	override void WorldThingDamaged(WorldEvent e)
	{
		ScGet();
		// the blow, read once for the four (event.zs RS_Blow). A blow dealt from inside a listener would come back in
		// here before this one is done: that one gets a record of its own.
		RS_Blow b = m_blow;
		if (!b || m_blowDeep > 0) b = new("RS_Blow");
		if (!m_blow) m_blow = b;
		m_blowDeep++;
		b.Read(e);
		ScBlowOwn(e);
		if (m_hShots) m_hShots.ScBlow(b);
		if (m_hLedger) m_hLedger.ScBlow(b);
		if (m_hPanels) m_hPanels.ScBlow(b);
		m_blowDeep--;
	}
	private void ScBlowOwn(WorldEvent e)
	{
		let v = e.Thing;
		if (!m_ldReady) { m_ldReady = true; String n = "LDLegendaryMonsterTransformed"; m_ldRisen = n; }
		if (v && v.bIsMonster && !v.player && m_ldRisen && v.FindInventory(m_ldRisen) && !Marked(v, 'risen')) Mark(v, 'risen');
		if (!v || !v.player) { return; }
		if (e.Damage <= 0) { return; }
		if (v.bNoDamage) { return; }
		let tr = GetTracker(v);
		if (tr) { tr.ResetUntouchable(); tr.NoteHit(e.Damage); }   // NoteHit: would this hit have killed (RunExtraLives)
		if (tr) RS_ScoreCritBoost.Hurt(v, tr, e.Damage);           // Crit Boost: a heavy hit puts the crit chance back (critboost.zs)
	}

	// The bodies paid this tic (the morph pair above). Cleared on the next tic that pays.
	private Array<Actor> m_scoredNow;
	private int m_scoredTic;
	private bool WasScored(Actor a)
	{
		if (m_scoredTic != level.maptime) return false;
		for (int i = 0; i < m_scoredNow.Size(); i++) if (m_scoredNow[i] == a) return true;
		return false;
	}
	private void NoteScored(Actor a)
	{
		if (m_scoredTic != level.maptime) { m_scoredNow.Clear(); m_scoredTic = level.maptime; }
		m_scoredNow.Push(a);
	}

	// A monster killed itself, or killed another monster. Nobody earned it, so
	// everybody is paid: base plus the one bonus that applies. These used to live in
	// separate scripts; here they are ordinary bonuses that simply cannot fire on a
	// player kill, which keeps them visible in the breakdown like any other.
	private void AwardEveryone(RS_ScoreEvent ev)
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) { continue; }

			let tr = GetTracker(players[i].mo);
			if (!tr) { continue; }

			ev.tracker   = tr;
			ev.killerNum = i;

			int total = ev.basePoints;
			EnsureRows(tr);
			AddRow(tr, -1, ev.basePoints);

			Array<double> ms;
			double sum = 0.0;
			for (int b = 0; b < m_bonuses.Size(); b++)
			{
				double m = max(0.0, EvalGated(b, ev));
				ms.Push(m);
				sum += m;
			}
			// the total cap holds here too (Darwin alone is 2.0, on top of Spree and Untouchable)
			double totalCap = CvarInt("rs_score_cap_kill", 300) / 100.0;
			double scale = (totalCap > 0.0 && sum > totalCap) ? totalCap / sum : 1.0;

			for (int b = 0; b < m_bonuses.Size(); b++)
			{
				double m = ms[b] * scale;
				if (m <= 0.0) { continue; }

				total += PayRows(tr, b, ev.basePoints, m);
			}

			Array<double> everyMults;
			for (int b = 0; b < m_bonuses.Size(); b++) { everyMults.Push(0.0); }
			DebugAward("everyone", ev, everyMults);

			Pay(tr, total, OfFight(ev.victim));
		}
	}

	// The full pass, for a kill a player earned.
	// SORTED BY KIND OF KILL (work order item 4; bonus.zs GateFor). What each bonus's first test is, read from the bonuses
	// once (again after a load, and if the list's length changes), and EvalGated: the bonus is called only if the kill is
	// of a kind, by a tool, or with the fact its Evaluate begins by asking for. The kind and the tool are asked of the
	// kill record at the bonus's own place in the order, where its Evaluate would have asked.
	private transient Array<int> m_gKinds, m_gFlag;
	private transient Array<String> m_gTool;
	private void GatesBuild()
	{
		m_gKinds.Clear(); m_gFlag.Clear(); m_gTool.Clear();
		for (int b = 0; b < m_bonuses.Size(); b++)
		{
			let bon = m_bonuses[b];
			bool own = bon && bon.GateFor() == bon.GetClassName();
			m_gKinds.Push(own ? bon.GateKinds() : -1);
			m_gFlag.Push(own ? bon.GateFlag() : RS_ScoreBonus.GF_NONE);
			String gt = "";
			if (own) gt = bon.GateTool();
			m_gTool.Push(gt);
		}
	}
	private double EvalGated(int b, RS_ScoreEvent ev)
	{
		if (m_gKinds.Size() != m_bonuses.Size()) GatesBuild();
		int gk = m_gKinds[b];
		if (gk != -1 && ((1 << RS_Melee.Kind(ev)) & gk) == 0) return 0.0;
		if (m_gTool[b] != "" && RS_Melee.KillTool(ev) != m_gTool[b]) return 0.0;
		int gf = m_gFlag[b];
		if (gf != RS_ScoreBonus.GF_NONE)
		{
			bool yes = false;
			if (gf == RS_ScoreBonus.GF_RINGOUT) yes = ev.ringOut;
			else if (gf == RS_ScoreBonus.GF_TURNCOAT) yes = ev.turncoat;
			else if (gf == RS_ScoreBonus.GF_MONSTER) yes = ev.monsterOnMonster;
			else if (gf == RS_ScoreBonus.GF_SELF) yes = ev.selfInflicted;
			else if (gf == RS_ScoreBonus.GF_TELEFRAG) yes = ev.telefragged;
			if (!yes) return 0.0;
		}
		return m_bonuses[b].Evaluate(ev);
	}

	private void AwardKiller(RS_ScoreEvent ev)
	{
		let tr = ev.tracker;
		if (!tr) { return; }

		EnsureRows(tr);

		// 1. Ask everyone. Nothing is written yet, so no bonus can change another
		//    bonus's answer.
		Array<double> mults;
		for (int b = 0; b < m_bonuses.Size(); b++)
		{
			mults.Push(EvalGated(b, ev));
		}

		// 2. Drop anything a firing bonus supersedes. Swan Song over Redline.
		for (int b = 0; b < m_bonuses.Size(); b++)
		{
			if (mults[b] <= 0.0) { continue; }

			for (int o = 0; o < m_bonuses.Size(); o++)
			{
				if (o == b || mults[o] <= 0.0) { continue; }
				if (m_bonuses[b].Supersedes(m_bonuses[o])) { mults[o] = 0.0; }
			}
		}

		// 2b. The bonuses that read the others' answers (Bullet Time). Taken from a copy, so the order
		//     two of them run in can never matter.
		Array<double> asked;
		asked.Copy(mults);
		for (int b = 0; b < m_bonuses.Size(); b++)
		{
			mults[b] = m_bonuses[b].AfterOthers(ev, m_bonuses, asked, b);
		}

		// 3. Cap per family, then in total. The family caps default to off; the total cap (rs_score_cap_kill) defaults
		//    to 300, so out of the box no single kill runs away.
		Array<double> famSum;
		famSum.Resize(RS_ScoreBonus.FAM_COUNT);

		for (int b = 0; b < m_bonuses.Size(); b++)
		{
			if (mults[b] > 0.0) { famSum[m_bonuses[b].Family()] += mults[b]; }
		}

		Array<double> famCap;
		famCap.Resize(RS_ScoreBonus.FAM_COUNT);
		famCap[RS_ScoreBonus.FAM_EFFICIENCY] = CvarInt("rs_score_cap_efficiency", 0) / 100.0;
		famCap[RS_ScoreBonus.FAM_STYLE]      = CvarInt("rs_score_cap_style",      0) / 100.0;
		famCap[RS_ScoreBonus.FAM_DARING]     = CvarInt("rs_score_cap_daring",     0) / 100.0;
		famCap[RS_ScoreBonus.FAM_MELEE]      = CvarInt("rs_score_cap_melee",      0) / 100.0;
		famCap[RS_ScoreBonus.FAM_COUNTER]    = CvarInt("rs_score_cap_counter",    0) / 100.0;

		for (int f = 0; f < RS_ScoreBonus.FAM_COUNT; f++)
		{
			if (famCap[f] <= 0.0 || famSum[f] <= famCap[f]) { continue; }

			double scale = famCap[f] / famSum[f];
			for (int b = 0; b < m_bonuses.Size(); b++)
			{
				if (mults[b] > 0.0 && m_bonuses[b].Family() == f) { mults[b] *= scale; }
			}
		}

		double totalMult = 0.0;
		for (int b = 0; b < m_bonuses.Size(); b++) { totalMult += max(0.0, mults[b]); }

		double totalCap = CvarInt("rs_score_cap_kill", 300) / 100.0;
		if (totalCap > 0.0 && totalMult > totalCap)
		{
			double scale = totalCap / totalMult;
			for (int b = 0; b < m_bonuses.Size(); b++) { mults[b] *= scale; }
		}

		// 4. Pay. Base, then each surviving bonus as its own row so the breakdown
		//    can show what earned what.
		DebugAward("killer", ev, mults);

		int total = ev.basePoints;
		AddRow(tr, -1, ev.basePoints);

		for (int b = 0; b < m_bonuses.Size(); b++)
		{
			if (mults[b] <= 0.0) { continue; }

			total += PayRows(tr, b, ev.basePoints, mults[b]);
		}

		Pay(tr, total, OfFight(ev.victim));
		RecordKill(ev, total);
		BigMomentPulse(ev, mults);

		// 5. Only now does anything remember this kill -- and EVERY bonus is told,
		//    not just the ones that paid. The original called AddKillstreak after every
		//    kill for a reason: a streak bonus pays nothing on the first kill, so if
		//    only paying bonuses were committed the streak could never start and
		//    Spree would silently read zero forever. A bonus decides for itself
		//    whether this kill was worth remembering.
		for (int b = 0; b < m_bonuses.Size(); b++)
		{
			m_bonuses[b].Commit(ev);
		}

		tr.AddUntouchable(ev.victimSpawnHealth);
		RS_MeleeMemory.Note(ev);	// Combo remembers every melee kill (melee.zs)
	}

	// ----------------------------------------------------- slow motion, for a big moment
	//
	// The owner: "recontextualize all existing point-reward events ... as taking place in slow
	// motion". A kill that a bonus calls a big moment (BigMoment, bonus.zs; the melee family's list
	// in RS_Melee.BigMoment) asks RSQ_SlowMo for a short pulse through its own door,
	// `netevent rsm_pulse <hold ms> <depth %>`. Nothing hears it when SlowMo is not loaded.
	//
	// THE DECISION IS GAME STATE, THE SEND IS ONE MACHINE'S. Which kill is a big moment and the
	// cooldown are play-scope facts, the same everywhere; only the machine of the player who earned
	// it sends, so a co-op game gets the event once (the Gun Bonsai VR patch's RSQM.Pulse does the
	// same). rs_score_slowmo turns it off; rs_score_slowmo_cooldown (seconds) keeps a spree from
	// being one long slow motion.
	const PULSE_MS    = 600;     // the hold; SlowMo eases in (rsm_ramp_in 0.15 s) and out (0.4 s) round it
	const PULSE_DEPTH = 35;      // percent of full speed
	private void BigMomentPulse(RS_ScoreEvent ev, Array<double> mults)
	{
		let tr = ev.tracker;
		if (!tr || ev.killerNum < 0) return;

		RS_ScoreBonus why = null;
		for (int b = 0; b < m_bonuses.Size() && !why; b++)
		{
			if (mults[b] <= 0.0) continue;
			if (m_bonuses[b].BigMoment(ev, mults[b]) || RS_Melee.BigMoment(m_bonuses[b], mults[b])) why = m_bonuses[b];
		}
		// the kill's record says so (RecordKill ran just before this)
		if (why) for (int k = kVictim.Size() - 1; k >= 0; k--) if (kVictim[k] == ev.victim) { kBig[k] = 1; break; }

		// HIT-STOP ON BIG KILLS (owner's pick 57, an option, off: rs_score_hitstop). A big kill -- a big moment as
		// above, or a monster of 400 spawn health or more (the Gun Bonsai VR patch's Adrenaline draws the "big
		// monster" line at 400 too) -- stops the world for a beat: a very short, very deep RSQ_SlowMo pulse
		// (rsm_pulse HITSTOP_MS at HITSTOP_DEPTH %, SlowMo's floor is 5 %). Nothing happens without SlowMo. Not while
		// the world is already slowed (a deep pulse would deepen that slow motion for the rest of its hold: SlowMo's
		// pulses merge, deeper wins), and at most once a second. When the same kill also earns the slow-motion
		// moment, that pulse is sent once the hit-stop's hold is over (WorldTick), so it reads as stop, then slow.
		bool stopped = false;
		bool big = why || ev.victimSpawnHealth >= HITSTOP_HEALTH;
		if (big && CvarInt("rs_score_hitstop", 0) != 0 && level.maptime >= hitstopReady[ev.killerNum]
			&& level.maptime > tr.slowmoUntil && RS_Physical.AskSlowMo("slowmo.active") != 1)
		{
			stopped = true;
			hitstopReady[ev.killerNum] = level.maptime + HITSTOP_COOLDOWN;
			// our own slow motion is not Bullet Time's (sheet C3): remembered here for a SlowMo that cannot say whose
			// pulse runs (physical.zs RS_Bonus_BulletTime asks "trigger.score" first)
			tr.slowmoUntil = max(tr.slowmoUntil, level.maptime + (HitStopMs() * 35) / 1000 + 20);
			if (DebugOn()) Console.Printf("RS_Score: big kill (%s) -> hit-stop pulse %d ms at %d%%%s", why ? why.DisplayName() : "big monster", HitStopMs(), HITSTOP_DEPTH, RS_Physical.AskSlowMo("slowmo.active") < 0 ? " (no RSQ_SlowMo: nothing hears it)" : "");
			if (ev.killerNum == consoleplayer) EventHandler.SendNetworkEvent("rsm_pulse", HitStopMs(), HITSTOP_DEPTH);
		}

		if (!why) return;
		if (CvarInt("rs_score_slowmo", 1) == 0) return;
		if (level.maptime < tr.slowmoReady) return;

		int delay = stopped ? (HitStopMs() * 35 + 999) / 1000 + 1 : 0;
		tr.slowmoReady = level.maptime + 35 * clamp(CvarInt("rs_score_slowmo_cooldown", 6), 1, 120);
		tr.slowmoUntil = level.maptime + delay + (PULSE_MS * 35) / 1000 + 20;
		if (DebugOn()) Console.Printf("RS_Score: big moment (%s) -> slow-motion pulse %d ms at %d%%%s", why.DisplayName(), PULSE_MS, PULSE_DEPTH, delay ? String.Format(" in %d tics", delay) : "");
		if (delay) pulseAt[ev.killerNum] = level.maptime + delay;   // game state everywhere; only its machine sends
		else if (ev.killerNum == consoleplayer) EventHandler.SendNetworkEvent("rsm_pulse", PULSE_MS, PULSE_DEPTH);
	}
	const HITSTOP_MS       = 115;    // 4 tics at the bottom (the teardown's hit-stop: 3 a tap, 4 the default, 6 heavy)
	// SlowMo eases every pulse in over its rsm_ramp_in (0.15 s by default) and the hold counts from the ask, so a bare
	// 115 ms pulse touched 5 % for one tic on the rig (2026-11-01). The ease is added, so the bottom lasts the 4 tics.
	static int HitStopMs()
	{
		let c = RSSC_CvKeep.Find("rsm_ramp_in");
		return HITSTOP_MS + int(clamp(c ? c.GetFloat() : 0.0, 0.0, 1.0) * 1000);
	}
	const HITSTOP_DEPTH    = 5;      // percent of full speed: SlowMo's floor
	const HITSTOP_HEALTH   = 400;
	const HITSTOP_COOLDOWN = 35;
	int hitstopReady[MAXPLAYERS];
	int pulseAt[MAXPLAYERS];         // a slow-motion pulse waiting for a hit-stop to end (this machine's player)

	// ---------------------------------------------------------------- payment

	// RANK'S MULTIPLIER (design/BOSS_REWORK.md 5, "Rank adds a gold and Score multiplier"; owner 2026-11-23: "up to x2"):
	// x1 at Rank 0 to x rs_score_rank_top (2.0) at Rank 100, in a straight line. Rank is RSQ Miniboss's (RSQMB_Service
	// "rank", by name: -1 with Rank off or without Miniboss, then x1). Every Score payment gets its extra on its own "Rank"
	// row (awards.zs RS_Award_Rank), so the rows still add up to the total; gold deposits are multiplied (gold.zs Add).
	static double RankMult()
	{
		double top = 2.0;
		let c = RSSC_CvKeep.Find("rs_score_rank_top");
		if (c) top = clamp(c.GetFloat(), 1.0, 5.0);
		if (top <= 1.0) return 1.0;
		let s = RSSC_Lookup.Find("RSQMB_Service").Next();
		int r = s ? s.GetInt("rank", "", 0, 0, null) : -1;
		if (r < 0) return 1.0;
		return 1.0 + (top - 1.0) * clamp(r, 0, 100) / 100.0;
	}

	// A MINIBOSS FIGHT'S POINTS ARE SCORE, NOT 1UP BAR (2026-12-21; design/ECONOMY.md 12). The bar is sized from the map's
	// own monsters to pay Lives per Map (1), and a fight has its own life, the crate. But the miniboss (its row pays 3x its
	// health) and its thralls filled the bar too: about 17,000 points on MAP01, whose bar is 5,000, so one fight there
	// paid three to four lives before its crate (rig). They count on the total and not toward the bar now, unless Boss
	// Fight Points Fill the Bar (rs_score_fight_fills) is on or the bar is sized the old way (Lives per Map 0).
	static bool OfFight(Actor a)
	{
		Name cn = 'RSQMB_Called'; class<Inventory> c = cn;   // RSQ Miniboss's mark on its fights' monsters, by name
		return c && a && a.FindInventory(c);
	}
	private void Pay(RS_ScoreTracker tr, int points, bool fight = false)
	{
		if (points == 0) { return; }
		if (points > 0)
		{
			double rm = RankMult();
			int extra = rm > 1.0 ? int(round(points * (rm - 1.0))) : 0;
			if (extra > 0)
			{
				EnsureRows(tr);
				for (int k = 1; k < rowName.Size(); k++) if (rowName[k] ~== "Rank") { AddRowAt(tr, k, extra); break; }
				if (DebugOn()) Console.Printf("RS_Score: Rank x%.2f: +%d on the Rank row", rm, extra);
				points += extra;
			}
		}

		int before = tr.score;
		if (fight && expandedBar && CvarInt("rs_score_fight_fills", 0) == 0) tr.displayScore += points;
		else tr.AddScore(points);
		tr.flashTic = level.maptime;

		// PUBLISH GAINS TO THE NATIVE SCORE FIELD, AND ONLY GAINS. Actor.Score is a field
		// the engine never uses for anything itself ("The engine doesn't use this itself
		// for anything", src/playsim/actor.h:2372) -- it exists as a convention between
		// mods, and a mod reading it is the whole point. Our own total stays on the
		// tracker; this is a one-way mirror of what was earned, not a second copy that has
		// to be kept in step with ours.
		//
		// NEVER SUBTRACT FROM IT, and the reason is that the readers of this convention
		// take a RISE, not a total. Gun Bonsai baselines the field and pays weapon XP for
		// the increase alone, once a tic
		// (GunBonsai-Offhand-VR/ca.ancilla.bonsai/PerPlayerStats.zsc:1237-1270: `prevScore`,
		// then `owner.score > prevScore`). A fall is invisible to it, so the points are
		// simply lost; and to a reader that does hold a total, clawing points back makes XP
		// it has already SPENT look like it vanished, or drives the field negative and
		// poisons every other reader. So a negative payment, if a bonus ever manages to
		// produce one, is ours to absorb on the tracker and is not published.
		//
		// DO NOT MISTAKE THIS FOR OUR RUNNING TOTAL, AND DO NOT READ IT BACK AS ONE. The
		// engine hands the player a fresh pawn on every map and nothing in C++ copies Score
		// onto it -- the only two writes are ACS SetActorProperty (src/playsim/p_acs.cpp:4268)
		// and the mapthing's own score (src/playsim/p_mobj.cpp:7170) -- so the field is zero
		// at every map start no matter what ScoreReset does, and ScoreReset has nothing to
		// undo here. It outlives only a savegame and hub travel, where the pawn itself
		// does. tr.displayScore is the total a player reads.
		//
		// The owner check is because an Inventory token in flight has none; the tracker is
		// only ever given straight to a pawn, but a null here would be a VM abort.
		if (points > 0 && tr.owner) { tr.owner.score += points; }

		if (DebugOn())
		{
			Console.Printf("RS_Score: +%d -> %d (threshold %d) | rewards %d lives %d buddha %d regen %d",
				points, tr.displayScore, threshold,
				tr.rewardCount, tr.extraLives, tr.hasLives ? 1 : 0, tr.regenTimer);
		}

		CheckRewards(tr, before, tr.score);
	}

	// Debug only: says which path paid, what the base was, and which bonuses fired.
	// A scorer that pays the right-looking total down the wrong path is the failure
	// mode that survives a smoke test, so the path is named out loud.
	private void DebugAward(String path, RS_ScoreEvent ev, Array<double> mults)
	{
		if (!DebugOn()) { return; }

		String line = String.Format("RS_Score[%s]: %s spawnhp %d base %d counted %d | spree n=%d exp=%d t=%d | ut k=%d hp=%d st=%d",
			path, ev.victim.GetClassName(), ev.victimSpawnHealth, ev.basePoints, m_counted.Size(),
			ev.tracker ? ev.tracker.spreeCount : -1,
			ev.tracker ? ev.tracker.spreeExpire : -1,
			level.maptime,
			ev.tracker ? ev.tracker.utKills : -1,
			ev.tracker ? ev.tracker.utHP : -1,
			ev.tracker ? ev.tracker.utStacks : -1);

		for (int b = 0; b < m_bonuses.Size(); b++)
		{
			if (b < mults.Size() && mults[b] > 0.0)
			{
				line = line .. String.Format(" | %s %.3f", m_bonuses[b].DebugName(), mults[b]);
			}
		}

		Console.Printf("%s", line);
	}

	// ---- the breakdown rows the HUD reads ----------------------------------
	// Index -1 is the Base row; 0..n-1 are the bonuses in registry order.

	private void EnsureRows(RS_ScoreTracker tr)
	{
		int want = rowName.Size();
		if (tr.rowValue.Size() == want) { return; }

		tr.rowValue.Resize(want);
		tr.rowTic.Resize(want);
	}

	// ---------------------------------------------------- awards from other mods
	//
	// THE ONE CALL ANOTHER MOD MAKES TO PAY POINTS FOR SOMETHING THAT IS NOT A KILL (a deflected
	// training-remote bolt, a stunt), through RS_ScoreService so nothing links:
	//   GetInt("award", "<row label>", points, 0, playerPawn)  -> the points paid, or -1
	// The label must be the DisplayName of a registered bonus (an award row: a bonus whose Evaluate
	// is always 0, see awards.zs), so it shows in the breakdown in its family's colour like any
	// other; an unknown label pays onto the Base row. Play scope: call it from the playsim (a
	// network event, an actor's Tick), never from ui code.
	int AwardExternal(Actor who, String label, int points)
	{
		if (!who || !who.player || points <= 0) return -1;
		// ROWS SCORE PAYS ITSELF NOW, on the kill's base (11-03): the flat award a mod still sends for one of them is
		// taken (0) and not paid, so the move pays once. F.E.A.R. Effect: RSQ Melee's 200 -> the combo
		// "shove > gun.shotgun@slow" (combo.zs).
		if (label ~== "F.E.A.R. Effect") return 0;
		// RSQ MINIBOSS'S AWARDS AS MULTIPLIERS (sheet C6): the Boss's 500 was the same on an imp and a Cyberdemon and
		// sat outside the per-kill cap. The award comes on the tic of the kill it is for: it pays a share of THAT kill's
		// base instead (1.0), on its own row as before (Greedy, 1.5, retired 11-10; Thrall Slow Kill, 0.3, went
		// 2026-11-27 with its row: Miniboss no longer sends it. Owner: "Remove, keep Chain Gang").
		// THE ROW IS "Boss" (BOSS_ROW; owner, 2026-11-16: player-facing text says Boss, never Miniboss). The labels RSQ
		// Miniboss sends are unchanged ("Miniboss Called"; the older "Miniboss") and are taken here, with "Boss" and
		// "Boss Called", and paid to that row: a label PayLabel cannot find goes to the Base row.
		double mult = 0;
		if (label ~== "Miniboss" || label ~== BOSS_ROW) { mult = 1.0; label = BOSS_ROW; }
		// the called-in Boss: ONE row, "Boss", at 3x (owner 11-10: "one reward"; was 1x + Bossfight 2x)
		else if (label ~== "Miniboss Called" || label ~== "Boss Called") { mult = 3.0; label = BOSS_ROW; }
		// RSQ SLOWMO'S DOWN v2 (owner 11-06 19:51): "Revenge", the marked monster killed, is sent from its killing blow,
		// before that kill is recorded here: it waits for it (a kill already recorded this tic is another one) and pays
		// 1x its base (flat 100 with no kill by the next tic). ("Revive", the crate taken, paid 3x that base from a
		// remembered revengeBase; SlowMo no longer sends it, and the row and the memory went 2026-11-27.)
		bool waits = false;
		if (label ~== "Revenge") { mult = 1.0; waits = true; points = 100; }
		if (mult > 0)
		{
			int pn = who.PlayerNumber();
			int k = KillIndex(LastKill(pn));
			if (waits)
			{
				pendWho.Push(who); pendLabel.Push(label); pendMult.Push(mult); pendFlat.Push(points); pendTic.Push(level.maptime);
				return points;
			}
			if (k >= 0 && kTic[k] == level.maptime) points = max(1, int(round(kBase[k] * mult)));
			// THE BOSS COMES BEFORE ITS KILL IS RECORDED (owner 11-05): RSQ Miniboss pays them as the
			// Boss dies, before Score's WorldThingDied records that kill, so there was no base yet and they paid
			// a flat 500 / 1000 on any monster. They wait now for the kill this tic (RecordKill: that kill's base
			// times 1.0, or 3.0 for the called-in one, like every other award); with no kill recorded by the next tic, the flat points.
			else if (label ~== BOSS_ROW)
			{
				pendWho.Push(who); pendLabel.Push(label); pendMult.Push(mult); pendFlat.Push(points); pendTic.Push(level.maptime);
				return points;
			}
		}
		return PayLabel(who, label, points);
	}

	// an award's points onto its row (the Base row for an unknown label) and into the score
	private int PayLabel(Actor who, String label, int points)
	{
		let tr = GetTracker(who);
		if (!tr) return -1;
		EnsureRows(tr);
		int row = 0;
		for (int k = 1; k < rowName.Size(); k++) if (rowName[k] ~== label) { row = k; break; }
		AddRowAt(tr, row, points);
		Pay(tr, points, label ~== BOSS_ROW);
		if (DebugOn()) Console.Printf("RS_Score: award %s paid %d", label, points);
		return points;
	}

	// the Boss award's row, as the player reads it (awards.zs RS_Award_Miniboss; AwardExternal maps RSQ Miniboss's labels to it)
	const BOSS_ROW = "Boss";
	// awards waiting for their kill (Boss, Revenge: AwardExternal)
	Array<Actor> pendWho;
	Array<String> pendLabel;
	Array<double> pendMult;
	Array<int> pendFlat, pendTic;

	// a kill recorded: the awards waiting for it this tic are paid on its base. Called with pn -1 (WorldTick): the ones
	// left from an earlier tic, whose kill never came, are paid their flat points.
	private void SettleAwards(int pn, int base)
	{
		for (int i = pendWho.Size() - 1; i >= 0; i--)
		{
			Actor who = pendWho[i];
			bool mine = pn >= 0 && who && who.player && who.PlayerNumber() == pn && pendTic[i] == level.maptime;
			bool stale = pn < 0 && pendTic[i] < level.maptime;
			if (!mine && !stale) continue;
			int points = mine ? max(1, int(round(base * pendMult[i]))) : pendFlat[i];
			String label = pendLabel[i];
			pendWho.Delete(i); pendLabel.Delete(i); pendMult.Delete(i); pendFlat.Delete(i); pendTic.Delete(i);
			if (who && who.player) PayLabel(who, label, points);
		}
	}

	// A bonus's pay onto its row (or rows: a bonus with several splits what it paid by its shares for
	// this kill). The points paid.
	private int PayRows(RS_ScoreTracker tr, int b, int basePoints, double mult)
	{
		let bon = m_bonuses[b];
		int n = bon.RowCount();
		if (n <= 1)
		{
			int points = int(round(basePoints * mult));
			AddRow(tr, b, points);
			return points;
		}
		int paid = 0;
		for (int i = 0; i < n; i++)
		{
			double sh = bon.RowShare(i);
			if (sh <= 0) continue;
			int points = int(round(basePoints * mult * sh));
			AddRowAt(tr, m_rowBase[b] + i, points);
			paid += points;
		}
		return paid;
	}

	private void AddRow(RS_ScoreTracker tr, int bonusIndex, int points)
	{
		AddRowAt(tr, bonusIndex < 0 ? 0 : m_rowBase[bonusIndex], points);
	}

	private void AddRowAt(RS_ScoreTracker tr, int row, int points)
	{
		if (points <= 0) { return; }

		if (row < 0 || row >= tr.rowValue.Size()) { return; }

		// A row accumulates while it is still on screen rather than being replaced, so
		// three quick point-blank kills read as one growing number. Only while it is still
		// SHOWN (README: "growing while it is still shown"): a row whose display time is over
		// starts again from this kill (2026-11-27 rig check, Score line 26: a kill 115 tics
		// after the last showed both kills' Base and Rank summed).
		if (tr.rowTic[row] <= 0 || level.maptime - tr.rowTic[row] >= ShownTics(tr)) { tr.rowValue[row] = 0; }

		tr.rowValue[row] += points;
		tr.rowTic[row]    = level.maptime;
	}

	// ---------------------------------------------------------------- rewards

	private void CheckRewards(RS_ScoreTracker tr, int before, int after)
	{
		if (threshold <= 0) { return; }
		if (CvarInt("rs_score_rewardtypes", 0) == 4) { return; }

		int crossings = (after / threshold) - (before / threshold);
		if (crossings <= 0) { return; }

		int newLives = 0;

		for (int i = 0; i < crossings; i++)
		{
			bool giveLife;

			switch (CvarInt("rs_score_rewardtypes", 0))
			{
				default: giveLife = (tr.rewardCount % 2) == 1; break;
				case 1:  giveLife = (tr.rewardCount % 2) == 0; break;
				case 2:  giveLife = false; break;   // lives off
				case 3:  giveLife = true;  break;   // regen off
			}

			if (giveLife)
			{
				tr.extraLives += 1;
				newLives += 1;
				RankLife(true);   // lives feed Rank (owner 2026-11-23 09:32)
			}
			else
			{
				// 20 seconds, plus the tic it is consumed on.
				tr.regenTimer += (35 * 20) + 1;
			}

			tr.rewardCount += 1;
		}

		// Score_Award's presentation, transcribed.
		//
		//   LocalAmbientSound("dakka/pointreward", 127)
		//   FadeRange(128,212,255, 1.0 - 0.65^n, 128,212,255, 0, 0.75)
		//   and if any of them was a life, after a 24 tic delay:
		//   LocalAmbientSound("dakka/fullheal", 127)
		//   FadeRange(192,224,255, 1.0 - 0.5^n, 192,124,255, 0.0, 0.75)
		//
		// CHANF_LOCAL is what LocalAmbientSound meant: heard only by the player who
		// earned it, which is also what keeps it out of everyone else's ears in co-op.
		//
		// THE CUE IS THE SOUND AND THE BAR, NOT THE WHOLE VIEW (owner 11-05: "can we optimize that effect? it slows down
		// my game"). In VR the engine draws a player blend as a full-eye quad that each eye adds and each eye then draws
		// all of (hw_entrypoint.cpp V_DrawBlend per eye -> v_draw.cpp DoDim outside2D -> gles_postprocess.cpp
		// Draw2D(true) per eye): two full-eye blended passes per eye for 26 tics, 52 with a life, and the 0.6 test tint
		// covered the rig's eye at ~0.9. The reward now lights Score's own bar and life pips instead (hud.zs
		// RewardGlow / DrawLives, off rewardTic and lifeCueTic): a few small HUD quads. The whole-view tint is still
		// there as an option, off ("Reward Tint", rs_score_rewardflash, under the Screen Flash switch).
		if (tr.owner)
		{
			tr.owner.A_StartSound("rsscore/pointreward", CHAN_VOICE, CHANF_LOCAL, 1.0, ATTN_NONE);

			double a = 1.0 - (0.65 ** crossings);
			if (RewardFlash(tr.owner)) tr.owner.A_SetBlend("80 D4 FF", a, 26, "80 D4 FF", 0.0);
		}

		tr.rewardTic = level.maptime;
		tr.rewardKind = newLives > 0 ? 1 : 0;   // what the bar glows as (hud.zs): blue for a life, orange for ammo

		if (newLives > 0)
		{
			// The 24 tic Delay before the second cue. Scheduled rather than slept on,
			// and picked up in WorldTick.
			tr.rewardLifeTic  = level.maptime + 24;
			tr.pendingLives   = newLives;
			tr.lifeCueSlow    = true;      // earned by Score's target: its +1UP pays world slow motion (RunRewardCue)
		}
	}

	// The delayed half of Score_Award.
	private void RunRewardCue(Actor mo, RS_ScoreTracker tr)
	{
		if (tr.rewardLifeTic <= 0 || level.maptime < tr.rewardLifeTic) { return; }

		int n = max(1, tr.pendingLives);

		mo.A_StartSound("rsscore/fullheal", CHAN_VOICE, CHANF_LOCAL, 1.0, ATTN_NONE);

		double a = 1.0 - (0.5 ** n);
		if (RewardFlash(mo)) mo.A_SetBlend("C0 E0 FF", a, 26, "C0 7C FF", 0.0);
		tr.lifeCueTic = level.maptime;   // the life pips pop and light (hud.zs DrawLives)

		// +1UP (BANNERS_AND_HUD.md 3, 4 and 6, owner 2026-11-16): RSQ VisualRewards' LIFEUP banner, by name, for every life
		// gained (Score's target, the life crate, another mod's "givelife"); a life EARNED by Score's target also gets world
		// slow motion for as long as the +1UP shows (RSQ SlowMo "start.reward" "life.up", ~2.5 s, its reason word 1UP)
		Banner(String.Format("LIFEUP|lives:%d", tr.extraLives), mo);
		// 1UP IN THE WORLD (owner 2026-11-17): RSQ VisualRewards' world word, by name ("worldword"): it rises from the life
		// crate he just took, else in front of him at chest height. His Reward Words row decides whether it or the +1UP
		// banner shows (VisualRewards); without VisualRewards nothing.
		String ww = "1UP|ahead";
		int since = level.maptime - tr.lifeFromTic;
		if (tr.lifeFromTic > 0 && since >= 0 && since <= 35) ww = String.Format("1UP|at:%.2f,%.2f,%.2f", tr.lifeFrom.x, tr.lifeFrom.y, tr.lifeFrom.z);
		tr.lifeFromTic = 0;
		WorldWord(ww, 'gold', mo);
		if (tr.lifeCueSlow) SlowMoReward(mo, "life.up", LIFEUP_SLOW_MS);
		tr.lifeCueSlow   = false;
		tr.rewardLifeTic = 0;
		tr.pendingLives  = 0;
	}

	// ---- a life's moments for the other packs, all by name (each loads alone) -------------------------------------------
	const LIFEUP_SLOW_MS   = 2500;   // the +1UP's world slow motion: as long as its banner shows (~2.5 s)
	const LIFEUSED_SLOW_MS = 5000;   // a life spent: 5 s of slow motion (rule doc section 3)
	const LIFE_INVUL_TICS  = 175;    // a life spent: 5 s of invulnerability (RSQ_ScoreLifeInvul, revive.zs)
	const LIFE_FLASH_SECS  = 5.0;    // a life spent: Glow In The Dark's flash, 3 s grey and white then 2 s of the map's own colours

	static Service SvcNamed(String n)
	{
		let it = ServiceIterator.Find(n);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == n) return s;
		return null;
	}
	// RSQ VisualRewards' Arcade Gold banners (RSQVR_Service "banner", the contract in design/BANNERS_AND_HUD.md): nothing
	// without it
	static void Banner(String what, Actor mo)
	{
		let s = SvcNamed("RSQVR_Service");
		int r = s ? s.GetInt("banner", what, 0, 0, mo) : -9;
		if (DebugOn()) Console.Printf("RS_Score: banner \"%s\" -> %s", what, s ? String.Format("%d", r) : "no RSQ VisualRewards");
	}
	// RSQ VisualRewards' toast (RSQVR_Service "toast": "<kind>|<text>", low in the view, ~1.5 s)
	static void Toast(String what, Actor mo)
	{
		let s = SvcNamed("RSQVR_Service");
		int r = s ? s.GetInt("toast", what, 0, 0, mo) : -9;
		if (DebugOn()) Console.Printf("RS_Score: toast \"%s\" -> %s", what, s ? String.Format("%d", r) : "no RSQ VisualRewards");
	}
	// RSQ VisualRewards' world word (RSQVR_Service "worldword": "<WORD>|<place>", the colour family, the player's pawn)
	static void WorldWord(String what, Name fam, Actor mo)
	{
		let s = SvcNamed("RSQVR_Service");
		int r = s ? s.GetInt("worldword", what, mo && mo.player ? mo.PlayerNumber() : -1, 0, mo, fam) : -9;
		if (DebugOn()) Console.Printf("RS_Score: world word \"%s\" -> %s", what, s ? String.Format("%d", r) : "no RSQ VisualRewards");
	}
	// RSQ SlowMo's world slow motion for a life (RSQSM_Service "start.reward"): nothing without it
	static void SlowMoReward(Actor mo, String what, int ms)
	{
		let s = SvcNamed("RSQSM_Service");
		int r = s ? s.GetInt("start.reward", what, ms, 0, mo) : -9;
		if (DebugOn()) Console.Printf("RS_Score: slow motion \"%s\" %d ms -> %s", what, ms, s ? String.Format("%d", r) : "no RSQ SlowMo");
	}
	// RSQ Glow In The Dark's life flash (RSQGD_Service "event.lifeflash"): nothing without it
	static void GlowFlash(Actor mo)
	{
		let s = SvcNamed("RSQGD_Service");
		int r = s ? s.GetInt("event.lifeflash", "", 0, LIFE_FLASH_SECS, mo) : -9;
		if (DebugOn()) Console.Printf("RS_Score: Glow In The Dark's life flash -> %s", s ? String.Format("%d", r) : "no RSQ Glow In The Dark");
	}

	// MAGAZINES REFILLED (rule doc section 3): both held guns' magazines filled for free, never from the reserve -- RSQ SlowMo
	// DOWN's own rule (down.zs ReloadHeld), copied so Score keeps it alone: a weapon's Ammo2 is a magazine when it is not
	// its Ammo1 and no weapon anywhere uses it as its first ammo (BD22 VR); a gun without one has nothing to refill.
	private transient Array<Name> magReserves;
	private transient bool magReservesBuilt;
	int RefillMags(Actor mo)
	{
		if (!mo || !mo.player) return 0;
		// A MAGAZINE IS A HELD GUN'S SECOND AMMO THAT NO GUN YOU CARRY USES AS ITS FIRST (2026-11-25). It was judged against
		// every weapon class in the game, and BD22's meat shields and XMVE's shields list BDPistolAmmo, the pistol's
		// magazine, as their first ammo: the main pistol's magazine was never refilled (rig: 13/16 stayed 13).
		Array<Name> res;
		for (let it = mo.Inv; it; it = it.Inv)
		{
			let cw = Weapon(it);
			if (cw && cw.Ammo1 && !(cw.Ammo2 && cw.Ammo1 == cw.Ammo2)) { Name nm = cw.Ammo1.GetClassName(); if (res.Find(nm) == res.Size()) res.Push(nm); }
		}
		int n = 0;
		for (int h = 0; h < 2; h++)
		{
			let w = h == 0 ? mo.player.ReadyWeapon : mo.player.OffhandWeapon;
			if (!w || (h == 1 && w == mo.player.ReadyWeapon)) continue;
			if (!w.Ammo1 || !w.Ammo2 || w.Ammo1.GetClass() == w.Ammo2.GetClass() || res.Find(w.Ammo2.GetClassName()) < res.Size()) continue;
			int was = w.Ammo2.Amount;
			w.Ammo2.Amount = w.Ammo2.MaxAmount;
			if (w.Ammo2.Amount > was) n++;
			if (DebugOn()) Console.Printf("RS_Score: magazine %s %s %d -> %d", w.GetClassName(), w.Ammo2.GetClassName(), was, w.Ammo2.Amount);
		}
		return n;
	}

	// ------------------------------------------------------------------- tick

	override void WorldTick()
	{
		CensusAfterFirstTic();   // [11-09 score-fix] once, at maptime 1, before the percentage below is re-read
		if (level.maptime % 35 == 17) LifePointsChanged();   // Points per Life changed in the menu mid-map
		if (pendWho.Size() > 0) SettleAwards(-1, 0);
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) { continue; }

			let tr = GetTracker(players[i].mo);
			if (!tr) { continue; }

			// Score_DoRewards recalculated the percentage every tic. Keep that: it is
			// what the next map's threshold is scaled against.
			tr.CalcScorePercent(threshold);

			if (pulseAt[i] > 0 && level.maptime >= pulseAt[i])
			{
				pulseAt[i] = 0;
				if (i == consoleplayer) EventHandler.SendNetworkEvent("rsm_pulse", PULSE_MS, PULSE_DEPTH);
			}
			ExpireRows(tr);
			RunRewardCue(players[i].mo, tr);
			RunAmmoRegen(players[i].mo, tr);
			RunExtraLives(players[i].mo, tr);
			RS_ScoreCritBoost.Tick(players[i].mo, tr, i);   // Crit Boost: the head-shot run, a death, RSQ SlowMo's DOWN (critboost.zs)
			// the life hold's test (tracker.zs NoteHit): this tic's health is the next hit's "before"; a killing hit
			// counts until he is above 1 HP again or no life is held (a life earned at 1 HP is not spent by it)
			tr.hpSeen = players[i].mo.health;
			tr.preFresh = false;
			if (players[i].mo.health > 1 || tr.extraLives <= 0) tr.lethalHit = false;
		}
	}

	// THE TICS A ROW IS SHOWN on its player's own HUD (2026-11-27 fix, rig check Score line 26): Bonus Time
	// (rs_score_bonustime, a USER cvar: it travels in the player's userinfo, so every machine reads the same value here,
	// no desync) as hud.zs DrawBreakdown uses it: clamp 7..196, held (t/35 - 0.5) s, then a 0.5 s fade, so a row is
	// gone after max(t, 18) tics. A row past that holds no value and no slot: the next kill's rows start from 0 and
	// take the top slots (until 2026-11-27 rows were cleared only at 196 tics: a later kill added onto hidden rows and
	// its new rows were drawn below the hidden ones' kept slots).
	static int ShownTics(RS_ScoreTracker tr)
	{
		int t = 35;
		if (tr && tr.owner && tr.owner.player)
		{
			let cv = RSSC_CvKeep.Get("rs_score_bonustime", tr.owner.player);
			if (cv) t = cv.GetInt();
		}
		return max(clamp(t, 7, 196), 18);
	}

	// A row leaves the breakdown after its display time: the owning player's own Bonus Time
	// (ShownTics: a user cvar, read through his userinfo, the same on every machine).
	private void ExpireRows(RS_ScoreTracker tr)
	{
		int shown = ShownTics(tr);
		for (int r = 0; r < tr.rowTic.Size(); r++)
		{
			if (tr.rowTic[r] <= 0) { continue; }

			// The original read the viewer's own dakka_cl_bonustime here, a client setting (a desync); this reads the
			// row's own player's userinfo copy instead. Until 2026-11-27 rows were cleared at 196 tics (the slider's top)
			// whatever the setting: see ShownTics.
			if (level.maptime - tr.rowTic[r] >= shown)
			{
				tr.rowTic[r]   = 0;
				tr.rowValue[r] = 0;
			}
		}
	}

	// GENERALISED ON PURPOSE. The original regenerated a hardcoded list of its own
	// eight ammo classes at fixed rates per 20 seconds, which does nothing for any
	// other weapon set. This gives back a percentage of each ammo type the player
	// actually carries, so it works for Vanilla, Modern, BD22 and anything else.
	// The amounts therefore cannot be the original's, and the percentage is a cvar.
	private void RunAmmoRegen(Actor mo, RS_ScoreTracker tr)
	{
		if (tr.regenTimer <= 0)
		{
			if (tr.regenSpent > 0) { tr.regenSpent = 0; }
			return;
		}

		int pct = clamp(CvarInt("rs_score_regenpercent", 40), 0, 400);
		int step = tr.regenSpent;

		for (let item = mo.Inv; item != null; item = item.Inv)
		{
			let am = Ammo(item);
			if (!am || am.MaxAmount <= 0) { continue; }

			// The whole burst is 700 tics; hand out the slice that falls on this one,
			// computed from the running totals so rounding cannot drift.
			int perBurst = (am.MaxAmount * pct) / 100;
			int had  = (step       * perBurst) / 700;
			int now  = ((step + 1) * perBurst) / 700;

			// GiveInventory spawns an item and runs every handler's WorldThingSpawned and the pickup chain for it: not for
			// an ammo already full, where it gives nothing (Ammo.HandlePickup) -- the 20 s burst kept spawning for those.
			if (now > had && (am.Amount < am.MaxAmount || sv_unlimited_pickup)) { mo.GiveInventory(am.GetClass(), now - had); }
		}

		tr.regenSpent += 1;
		tr.regenTimer -= 1;
	}

	// A LIFE SPENT IS A DEATH (owner 11-06 19:58 / 19:59): RSQ Graveyard (by name, its service) places its gold tombstone
	// where this player stood. Play scope, on every machine on the same tic (the stone is spawned, not sent).
	static void TellGraveyard(Actor mo)
	{
		let it = RSSC_Lookup.Find("gy_RSQService");
		Service s;
		while (s = it.Next())
		{
			if (s.GetClassName() != 'gy_RSQService') continue;
			int r = s.GetInt("stone.life", "", mo.PlayerNumber(), 0, mo);
			if (DebugOn()) Console.Printf("RS_Score: a life spent -- RSQ Graveyard's gold tombstone: %d", r);
		}
	}

	// RSQ SlowMo's DOWN holds this player now (RSQSM_Service "down.hold", by name; 0 without SlowMo)
	static bool DownHolds(Actor mo)
	{
		let it = RSSC_Lookup.Find("RSQSM_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQSM_Service') return s.GetInt("down.hold", "", mo.PlayerNumber()) == 1;
		return false;
	}

	// Extra lives hold the player in buddha and catch them at 1 hp. A life spent plays the original's revival:
	// the blast and the column of fire, from a fixed pool (revive.zs, owner 11-05).
	private void RunExtraLives(Actor mo, RS_ScoreTracker tr)
	{
		let p = mo.player;
		if (!p) { return; }

		if (tr.extraLives > 0)
		{
			if (!tr.hasLives)
			{
				tr.hasLives = true;
				p.cheats |= CF_BUDDHA;

				if (DebugOn())
				{
					Console.Printf("RS_Score: buddha ON (%d lives held)", tr.extraLives);
				}
			}
			// THE HOLD IS KEPT ON EVERY TIC, not only when hasLives turns on (bugfix NEW-SC-A, 2026-11-16): the map change
			// takes the player's buddha cheat off while hasLives travels on this token as true, so with New Map Keeps on
			// "Total and Rewards" or "Everything" the lives carried to map 2 and later caught nothing (rig: MAP02 t2 lives
			// 1, buddha 0, and a failed DOWN killed him). Only the player's own cheat bit (CF_BUDDHA) is Score's: RSQ
			// SlowMo's DOWN holds with the actor's flag (bBUDDHA, down.zs Hold), which Score never touches, so neither
			// clears the other's hold.
			else if (mo.health > 0 && !(p.cheats & CF_BUDDHA))
			{
				p.cheats |= CF_BUDDHA;

				if (DebugOn())
				{
					Console.Printf("RS_Score: buddha back ON (%d lives held; the map change or a load had it off)", tr.extraLives);
				}
			}

			// DIED ANYWAY: buddha does not stop forced damage, a telefrag, or the kill cheat.
			// LOSE ONE LIFE, KEEP THE REST (owner 2026-11-16 16:5x, check E SC10): the death spends ONE life, once
			// (diedSpent, cleared when he is alive again), and the lives left are kept, with the hold (the per-tic
			// re-apply above puts it back once he is alive: a respawn, this map or a later one). Dakka's
			// Score_CheckRevival cleared every life here. The last life gone takes the hold off, as before.
			if (mo.health <= 0)
			{
				if (!tr.diedSpent)
				{
					tr.diedSpent = true;
					tr.extraLives -= 1;
					RankLife(false);   // lives feed Rank
					RS_ScoreCritBoost.Reset(mo, tr, "a Score life lost (died through the hold)");
					if (tr.extraLives <= 0)
					{
						tr.extraLives = 0;
						tr.hasLives   = false;
						p.cheats &= ~CF_BUDDHA;
					}

					if (DebugOn())
					{
						Console.Printf("RS_Score: died through the hold -- one life lost, %d kept%s", tr.extraLives, tr.extraLives > 0 ? "" : ", buddha OFF");
					}
				}

				return;
			}
			tr.diedSpent = false;

			// RSQ SLOWMO'S DOWN COMES FIRST (design/DOWN_LIVES_MINIBOSS_TIERS.md 1, 2026-11-16): a monster's killing hit is a
			// DOWN whether or not lives are held, and no life is spent while DOWN holds him. A life is spent only if the
			// DOWN then fails (its killing blow is held at 1 HP by the hold above, and caught here), or for a killing hit
			// that is no monster's (a fall, a crusher, his own shot: SlowMo lets that through to this hold)
			if (mo.health == 1 && DownHolds(mo))
			{
				if (DebugOn() && !tr.downNoted) Console.Printf("RS_Score: at 1 HP while RSQ SlowMo's DOWN holds him -- no life spent (%d held)", tr.extraLives);
				tr.downNoted = true;
				return;
			}
			tr.downNoted = false;

			// ONLY A HIT THAT WOULD HAVE KILLED SPENDS A LIFE (bugfix SC4, 2026-11-16): 1 HP from a hit that left 1 HP,
			// or a life earned while at 1 HP, is not a caught death (tracker.zs NoteHit)
			if (mo.health == 1 && tr.lethalHit)
			{
				tr.lethalHit = false;
				mo.health = mo.GetMaxHealth(true);
				p.health  = mo.health;

				tr.extraLives -= 1;
				RankLife(false);          // lives feed Rank
				RS_ScoreCritBoost.Reset(mo, tr, "a Score life lost");   // Crit Boost (critboost.zs)
				tr.reviveTic = level.maptime;
				// THE REVIVAL (owner 11-05: "the score, it fires off a column of fire like in the original when we use a
				// life, right? ... i wanted an optimized version of that"). Dakka's Score_CheckRevival, parsed: the
				// revive sound, DakkaReviveExplosion (A_Explode(384, 256), no self-damage, and its ring and column of
				// fire) and RevivalIntervention (no damage while it plays). Here: the same sound, the same blast and
				// the guard, and the fire (12-14: PSX Doom fire tongues spiraling out from the feet, a fixed pool
				// spawned once, revive.zs; blue soul fire when this spends the last life, so the lives left go with
				// it). "Revival Fire" (rs_score_revivefire, on) turns the fire off; the blast and the guard stay,
				// they are the revival.
				// THE WHOLE-VIEW TINT is off by default, like the reward's (396300e8e: a blend is two full-eye passes
				// per eye in VR): "Revival Tint" (rs_score_reviveflash), under Screen Flash.
				mo.A_StartSound("rsscore/revive", CHAN_VOICE, CHANF_LOCAL, 1.0, ATTN_NONE);
				RS_ScoreReviveFire.Begin(mo, ReviveFire(mo), tr.extraLives);
				mo.GiveInventory("RS_ScoreReviveGuard", 1);
				if (ReviveFlash(mo)) mo.A_SetBlend("FF C0 60", 0.45, 20, "FF 60 20", 0.0);
				// TIME TO FIND YOUR FEET (design/DOWN_LIVES_MINIBOSS_TIERS.md 3, owner 2026-11-16 00:58-01:00): on top of the
				// revival, both held guns' magazines refilled, 5 s invulnerable (a PowerInvulnerable: the HUD's bar reads
				// it), 5 s of world slow motion (RSQ SlowMo, reason -1UP), the world's grey-and-white flash (RSQ Glow In The
				// Dark), and the -1UP banner (RSQ VisualRewards LIFEUSED). Every life spent gets it: a failed DOWN's, and a
				// killing hit that was no monster's (my reading of the rule's section 1 "a Score life catches it (section 3)")
				int mags = RefillMags(mo);
				RSQ_ScoreLifeInvul.Grant(mo, LIFE_INVUL_TICS);
				SlowMoReward(mo, "life.used", LIFEUSED_SLOW_MS);
				GlowFlash(mo);
				String chips = String.Format("LIFEUSED|lives:%d|health:+%d|invuln:%d", tr.extraLives, mo.health - 1, LIFE_INVUL_TICS / TICRATE);
				if (mags > 0) chips = chips .. "|mags:";
				Banner(chips, mo);
				// owner 2026-11-25: "we need our mags refilled and a message down there saying so in the same style" (the
				// low toast, RSQ VisualRewards' "toast")
				if (mags > 0) Toast("mags|MAGS REFILLED", mo);

				if (DebugOn())
				{
					Console.Printf("RS_Score: REVIVED at tic %d -- health %d, %d lives left; %d magazine(s) refilled, invulnerable %d tics",
						level.maptime, mo.health, tr.extraLives, mags, LIFE_INVUL_TICS);
				}
				TellGraveyard(mo);

				if (tr.extraLives <= 0)
				{
					tr.hasLives = false;
					p.cheats &= ~CF_BUDDHA;
				}
			}
		}
		else if (tr.hasLives)
		{
			tr.hasLives = false;
			p.cheats &= ~CF_BUDDHA;
		}
	}

	// ------------------------------------------------------- read by the HUD

	// Row 0 is Base; rows 1..n are the bonuses in registry order, which is the same
	// order tracker.rowValue uses.
	// THE CHAMPION ROWS' ICONS (owner 11-10: Champion icons on "Score kill line"): by the row's Champions token, in
	// Champions' own icon order (0 Dark Red .. 16 Gold), then 17 Hybrid, 18 Titan, 19 Undying, 20 Ghost, 21 Balloon
	static int ChampIconOf(RS_ScoreBonus b)
	{
		let t = RS_ScoreTierRow(b);
		if (!t) return -1;
		if (b is "RS_Bonus_MutHybrid") return 17;
		static const String TOK[] = { "DarkRed", "Red", "Orange", "Yellow", "DarkGreen", "Green", "Cyan", "Blue", "Indigo",
			"Violet", "Pink", "Black", "Grey", "White", "Bronze", "Silver", "Gold", "", "Titan", "Undying", "Ghost", "Balloon" };
		String tk = t.Token();
		for (int i = 0; i < TOK.Size(); i++) if (TOK[i] != "" && tk ~== "champion_" .. TOK[i] .. "Token") return i;
		return -1;
	}

	private void BuildRowLabels()
	{
		rowName.Clear();
		rowColor.Clear();
		rowIcon.Clear();

		rowName.Push("Base");
		rowColor.Push("RSScore_Base");
		rowIcon.Push(-1);

		m_rowBase.Clear();
		for (int i = 0; i < m_bonuses.Size(); i++)
		{
			m_rowBase.Push(rowName.Size());
			int n = max(1, m_bonuses[i].RowCount());
			for (int r = 0; r < n; r++)
			{
				rowName.Push(m_bonuses[i].RowName(r));
				rowColor.Push(m_bonuses[i].FamilyColor());
				rowIcon.Push(ChampIconOf(m_bonuses[i]));
			}
		}
	}

	// ---------------------------------------------------- the last kills, for Gun Bonsai
	//
	// WHAT A KILL EARNED IN STYLE, read by name by the Gun Bonsai VR patch's "XP Source: Style"
	// (RS_ScoreService "kill.serial" / "kill.style" / "kill.base" / "kill.chain", awards.zs): a running
	// serial per kill a player earned, the base, the style (every bonus row: the total less the base --
	// Champions' and LegenDoom's rows included), and the chain of tools, finishing blow last. The last
	// sixteen are kept; a reader looks once a tic.
	int killSerial;
	Array<int> kSerial, kPn, kBase, kStyle, kTic;
	Array<int> kBig;    // 1: this kill was a big moment (BigMomentPulse's own call), for "kill.big" (Gun Bonsai VR's Lucky Kill)
	Array<String> kChain;
	Array<Actor> kVictim;

	private void RecordKill(RS_ScoreEvent ev, int total)
	{
		if (ev.killerNum < 0) return;
		RS_Combo.ChainOf(ev);
		String c = "";
		for (int k = 0; k < ev.chain.Size(); k++) c = c .. (k ? ">" : "") .. ev.chain[k];
		killSerial++;
		if (kSerial.Size() >= 16) { kSerial.Delete(0); kPn.Delete(0); kBase.Delete(0); kStyle.Delete(0); kChain.Delete(0); kVictim.Delete(0); kBig.Delete(0); kTic.Delete(0); }
		kSerial.Push(killSerial); kPn.Push(ev.killerNum); kBase.Push(ev.basePoints); kStyle.Push(max(0, total - ev.basePoints)); kChain.Push(c); kVictim.Push(ev.victim); kBig.Push(0); kTic.Push(level.maptime);
		if (DebugOn()) Console.Printf("RS_Score: kill #%d p%d base %d style %d chain %s", killSerial, ev.killerNum, ev.basePoints, max(0, total - ev.basePoints), c);
		if (pendWho.Size() > 0) SettleAwards(ev.killerNum, ev.basePoints);
	}

	// the newest kill serial of player pn (0: none this map)
	int LastKill(int pn)
	{
		for (int k = kSerial.Size() - 1; k >= 0; k--) if (kPn[k] == pn) return kSerial[k];
		return 0;
	}
	int KillIndex(int serial)
	{
		for (int k = kSerial.Size() - 1; k >= 0; k--) if (kSerial[k] == serial) return k;
		return -1;
	}

	// ----------------------------------------------------------------- helpers

	// A whole-view colour flash is the one effect that can be unpleasant in a headset; it is the
	// player's own choice (a user cvar, read through their replicated userinfo, so every machine
	// agrees and it only changes that player's view).
	static bool ScreenFlash(Actor mo)
	{
		if (!mo || !mo.player) return false;
		let cv = RSSC_CvKeep.Get("rs_score_screenflash", mo.player);
		return !cv || cv.GetBool();
	}

	// The reward's whole-view tint, the old cue (off since 11-05, see CheckRewards): only with Screen Flash on too.
	static bool RewardFlash(Actor mo)
	{
		if (!ScreenFlash(mo)) return false;
		let cv = RSSC_CvKeep.Get("rs_score_rewardflash", mo.player);
		return cv && cv.GetBool();
	}

	// The revival's column of fire (revive.zs): on unless this player turned it off.
	static bool ReviveFire(Actor mo)
	{
		if (!mo || !mo.player) return false;
		let cv = RSSC_CvKeep.Get("rs_score_revivefire", mo.player);
		return !cv || cv.GetBool();
	}

	// The revival's whole-view tint (off since 11-05): only with Screen Flash on too.
	static bool ReviveFlash(Actor mo)
	{
		if (!ScreenFlash(mo)) return false;
		let cv = RSSC_CvKeep.Get("rs_score_reviveflash", mo.player);
		return cv && cv.GetBool();
	}

	static int CvarInt(Name name, int fallback)
	{
		// A server cvar read from play scope is the same on every machine. Looking
		// one up that does not exist returns null, and GetInt on null aborts the VM
		// and takes the map with it -- so the fallback is not politeness.
		let cv = RSSC_CvKeep.Find(name);
		return cv ? cv.GetInt() : fallback;
	}

	static bool DebugOn()
	{
		return rs_score_debug;
	}
}

// the engine's NewGame, kept for each player's first PlayerEntered (handler.zs StartLives)
class RS_ScoreNewGame : StaticEventHandler
{
	bool fresh[MAXPLAYERS];
	override void NewGame() { for (int i = 0; i < MAXPLAYERS; i++) fresh[i] = true; }
}
