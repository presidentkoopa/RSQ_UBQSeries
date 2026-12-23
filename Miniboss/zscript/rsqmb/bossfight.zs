// ============================================================================
// RSQ_Miniboss -- BOSSFIGHT (owner 2026-11-05): the miniboss is CALLED IN, never picked at level load (the old pick,
// "Classic Pick at Level Load", was cut 2026-11-12).
//
//   THE METER  0..1000, kept on the player (RSQMB_Meter: it rides the save and the next map). It fills from
//              RSQ Score's style points (each kill's style bonuses and combos, read by name: RS_ScoreService
//              "kill.serial" / "kill.style": the most), kill chains (kills within 3 s), Gun Bonsai XP (RSQ Gun Bonsai
//              VR's RSQGB_Service "xp" on the hand's gun) and, slowly, time spent pushing into the map (2 points a
//              2 s in which you moved). Without RSQ Score each kill counts more (10 + spawn health / 50, at most 30).
//              x Meter Speed. Frozen while a Bossfight is arriving or alive.
//              FILLS FROM (owner 11-05: "GBOVR fills the miniboss meter? what about the Score? can we have option to toggle
//              one, the other, or both?"): rsqmb_bf_from 0 Score, 1 Gun Bonsai, 2 Both (default). Kills, chains and time
//              fill it in every setting, so it fills with neither mod. A choice whose mod is not loaded falls back to the
//              other one when that is loaded (Score chosen, no Score: Gun Bonsai XP fills it; and the other way), else to
//              kills and time alone (FillSources). A kill counts 4 while Score's style fills it, else the bigger plain value.
//   FULL       telegraphed: the meter turning gold and alive (hud.zs; no words, owner 11-05; no sting since 11-12), and RSQ Glow In The Dark's
//              map glow beating red (RSQGD_Service "event.tint", by name) while it waits.
//   CALL IT IN Use on the gold Start Fight card (WristCard below), only while Call It In (rsqmb_bf_callin) is on. Or it
//              comes by itself rsqmb_bf_auto s after the meter filled. 2026-11-27, owner: "the Start Fight card was
//              created because Use on Watch Check was totally unresponsive. disable use on watch check so we ONLY use on
//              Start Fight (if call it in is on)": the watch check + Use calls nothing any more (CallInput, WatchCheck
//              and WATCH_GRACE are gone).
//   GUARDRAILS it waits (and says why under the bar) while: the first rsqmb_bf_first s of a map; within
//              rsqmb_bf_exit of an exit line; rsqmb_bf_cooldown s after the last one; rsqmb_bf_cap1 a map reached; your
//              health under rsqmb_bf_minhp; more than rsqmb_bf_busy awake monsters after you within 1536; no spot.
//   THE SPOT   in view and at a distance (rsqmb_bf_near..rsqmb_bf_far, within 55 degrees of where you face), from the
//              map's own monster start spots and points along your view (the idea of Dynamic Enemy Reinforcements v3:
//              monster start spots are places a monster fits). Each is tested with a probe the size of the monster
//              that will stand there (its floor and ceiling, TestMobjLocation against walls and things), the miniboss's
//              spot must be in your sight (CheckSight), and its thralls must fit round it (at least half of them).
//   WHO        types already in this map (its own monsters' classes, as Brutal Doom / XMVE / LegenDoom left them),
//              sorted by spawn health. A tier 0..4 picks how strong, from the WORLD TIER only since 2026-11-16 (Tier(); the
//              colours: the miniboss at world tier + 2, its thralls at + 1, fight.zs ApplyFrom; Tier From is gone, rule doc
//              DOWN_LIVES_MINIBOSS_TIERS.md 4). Tier 0 sends a middling type, tier 4
//              the strongest; thralls are weaker types (the same type when none is).
//   ARRIVAL    (reworked 2026-11-09, StartArrival below) STAGGERED: the thralls one at a time about 0.3 s apart, each on
//              an RSQ VisualRewards arrival beam (V1 or V2, the miniboss V3 or V4: a set picked at random per Bossfight) in its
//              ladder colour, held until its beam reveals it, RSQ SlowMo's edge arrows on each while out of view; then the
//              miniboss's entrance; all inside the landing's slow motion (RSQ SlowMo "start.bossfight", 4 s). Each arrives a
//              Boosted Legendary Champion (SlowMo DOWN's boost), the miniboss 1.25x with its hitbox (capped to the room
//              under the ceiling where it lands, never under 1.0x: CapScale), x1.25 speed and MISSILEEVENMORE's attack chance. Without VisualRewards' beams: the original Minibosses!' teleport fog (fx.zs art)
//              and Doom's teleport sound. BIND_TICS after the last one landed (Champions has dressed them) they are bound
//              as a set piece (handler.zs Bind: lives, colours, the thralls' damage cut, FX, Boss Kill Rewards, LegenDoom /
//              Champions inheritance; fight.zs runs the fight).
//   PAYOFF     its miniboss killed: a win counted (BfPayoff) and RSQ Score's "Miniboss Called" row (handler.zs BossDied).
//              The drops are other mods' (owner 2026-11-12): BD22 VR Reloaded's RSLD legendary weapon (50/30/15/5, it asks
//              this mod's service "bossfight" / "tier" / "wasboss"), RSQ VisualRewards' boss bits (it counts as a boss),
//              Champions' own bundle and RSQ Tactical Rig's one cigarette ("wasboss"). This mod's own gun / power-up
//              drop was cut 2026-11-12 (design/MINIBOSS_CLEANUP_AUDIT.md 3.3).
// ============================================================================

// ON THE PLAYER: the meter.
class RSQMB_Meter : RSQMB_Token
{
	double fill;           // 0..1000
	bool   ready;
	int    readyAt;        // level.maptime it filled (re-stamped on a new map)
	int    beaten;         // Bossfights won
	bool   called;         // the player called it in (this map)
	bool   force;          // called from the inner-wrist card: no guardrail holds it back (owner 11-12 05:37)
	int    seenSerial;     // RSQ Score's kill serial read last
	int    chain, lastKill;
	double lastX, lastY;   // where you were at the last time sample
	int    gbLvl, gbXp, gbNext;
	Weapon gbGun;
	int    scoreBase;      // RSQ Score's total when this map began (-1 unknown)
	int    mapStamp;       // the map entry it last saw (RSQMB_Handler.MapKey; was level.levelnum + 1 until 2026-12-12)
	int    lossTier;       // a fight lost by leaving the map: the world tier it went down to (-1 unchanged), shown on the next map (tierup.zs)
	int    goldMark;       // RSQ Score's gold earned at the last Boss win (the kiosk's log: gold between Bosses; tierup.zs DropKiosk)
	double exFill;         // THE BIG BOSS BAR (bigboss.zs), 0..1000: +250 a Boss won
	bool   exReady;        // ...full: a Big Boss is due (it comes by itself)
	int    exReadyAt;      // level.maptime it filled
	bool   lossBig;        // the fight lost by leaving the last map was a Big Boss's (the next map's banner: BIG BOSS WINS!)
	bool   exCalled;       // the player called the due Big Boss in (the Start Fight card; bigboss.zs)
	bool   exForce;        // ...from the Start Fight card: no guardrail holds it back (as a Boss called from the card)
}

// ON EVERY MONSTER A BOSSFIGHT BROUGHT (miniboss and thralls, dead or alive, for good): RSQMB_Service "bossfight".
class RSQMB_Called : RSQMB_Token {}

// The space test: the size of the monster asked about, never in the blockmap (nothing bumps it), never drawn.
class RSQMB_Probe : Actor
{
	Default
	{
		+SOLID
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTELEPORT
		+NOTONAUTOMAP
		+INVISIBLE
		Radius 20;
		Height 56;
	}
	States { Spawn: TNT1 A -1; Stop; }
}

extend class RSQMB_Handler
{
	const BIND_TICS = 6;          // the last one landed -> bound (Champions dresses a new monster within 3 tics)
	const CHAIN_TICS = 105;       // kills within 3 s chain
	const HEART = 45;             // the glow's heartbeat period while full

	// ---- what the map holds (scanned once at SELECT_AT; in the save) ----------------------------------------------
	bool   bfScanned;
	Array<String> rosterCls;      // distinct monster types, weakest first
	Array<int>    rosterHP;
	Array<double> spX, spY, spZ;  // monster start spots (at most 400)
	Array<double> exX, exY;       // exit lines' middles
	Array<String> mapWeapons;     // unused since this mod's own drop was cut (2026-11-12); kept so old saves read the same

	// ---- the Bossfight now (in the save) ----------------------------------------------------------------------------
	int    bfCount;               // Bossfights this map
	int    bfLastTic;             // the last one ended (or began) at
	bool   bfAny;                 // one has run this map (the cooldown applies)
	RSQMB_Boss bfBoss;            // the called set piece alive now
	int    arrPhase;              // 0 none, 1 landing (StartArrival .. Bind)
	bool   arrQuiet;              // a landing failed and is being retried: its slow, dark and music already played (owner 11-10: once)
	int    arrTic, arrPn, arrTier;
	// THE ARRIVAL IS FIVE SECONDS, COUNTED ON THE LED (owner 2026-11-12 19:20: "the time extended to maybe 5 seconds and have
	// it begin once the bar begins ... if we're drawing attention away from the center of action i want there to be a
	// countdown to when player can refocus on the action, that's how our worldslomo and adrenaline bars function"): from the
	// tic the bar appears the LED counts 05:00 down to the fight; the landings happen inside it and the charge fills the
	// rest. A landing that runs late still gets a one-second charge, and the clock follows it.
	const ARRIVE_TOTAL = 175;
	int    arrEnd;
	Array<double> arrX, arrY, arrZ;
	Array<String> arrCls;
	Array<Actor>  arrMon;         // [0] the miniboss, then the thralls (null until landed)
	Array<int>    arrAt;          // tics after arrTic each one lands
	Array<int>    arrState;       // 0 waiting, 1 landed and held, 2 revealed, 3 did not land (ArrivalStep)
	Array<int>    arrReveal;      // the tic its beam reveals it
	Array<int>    arrCol;         // its colour, 0xRRGGBB (its ladder colour, else the set piece's palette)
	Array<int>    arrTics;        // its state's tics when it was held (put back at the reveal)
	Array<int>    arrBorn;        // the tic it landed
	Array<bool>   arrOwnInv;      // its own INVULNERABLE, read at its reveal (Reveal)
	Array<int>    arrTries;       // times this thrall was landed again for a Champion power of its own (RerollThrall)
	Array<String> arrKind;        // its beam, asked for once Champions has dressed it (BeamNow)
	int    arrBeamSet;            // 0: V1 thralls + V3 miniboss, 1: V2 thralls + V4 miniboss (owner 11:20, random per Bossfight)
	Actor  arrProbe;              // the arrival's sound source
	bool   arrForce;              // Ignore Spawn Restrictions set this one down untested: the landing keeps what lands
	double arrMbK;                // the miniboss's scale at its spot (CapScale: 1.25x capped under the ceiling, at least 1.0x)

	// ---- for the HUD (transient) -------------------------------------------------------------------------------------
	transient String bfWhy;       // why a due Bossfight waits, the HUD's line ("No Boss: Low Health"; "" none)
	transient int bfNextTry;
	transient Service gdSvc, gbService;
	transient bool gdChecked;

	// (2026-12-23) never in RSQ Arcade Systems' AMBUSHED! (map RSQAMB): no meter, no call, no Boss or Big Boss; a full meter waits for the next map
	static clearscope bool BfOn() { return (rsqmb_enabled ? 1 : 0) != 0 && !(level.MapName ~== "RSQAMB"); }

	// ---- the scan ---------------------------------------------------------------------------------------------------
	void BfScan()
	{
		bfScanned = true;
		rosterCls.Clear(); rosterHP.Clear(); spX.Clear(); spY.Clear(); spZ.Clear(); exX.Clear(); exY.Clear(); mapWeapons.Clear();
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (!Eligible(a) || a.bBOSS || Has(a, "champion_DarkRedToken") || Has(a, "champion_UndyingToken")) continue;
			// never Wolfenstein's SS soldier or whatever stands in for it (owner 11-12 14:11: "one of them is a ss soldier?")
			class<Actor> rpl = Actor.GetReplacee(a.GetClass());
			if (a is "WolfensteinSS" || (rpl && rpl is "WolfensteinSS")) continue;
			if (a.Speed <= 0 && !a.MissileState && !a.MeleeState) continue;
			if (spX.Size() < 400) { spX.Push(a.pos.x); spY.Push(a.pos.y); spZ.Push(a.pos.z); }
			String cn = a.GetClassName();
			if (rosterCls.Find(cn) < rosterCls.Size()) continue;
			int hp = GetDefaultByType(a.GetClass()).health;
			int k = rosterCls.Size();
			rosterCls.Push(cn); rosterHP.Push(hp);
			while (k > 0 && rosterHP[k - 1] > hp) { rosterCls[k] = rosterCls[k - 1]; rosterHP[k] = rosterHP[k - 1]; k--; }
			rosterCls[k] = cn; rosterHP[k] = hp;
		}
		for (int i = 0; i < level.lines.Size(); i++)
		{
			let l = level.lines[i];
			if (l.special != 243 && l.special != 244 && l.special != 74) continue;   // Exit_Normal, Exit_Secret, Teleport_NewMap
			exX.Push((l.v1.p.x + l.v2.p.x) * 0.5); exY.Push((l.v1.p.y + l.v2.p.y) * 0.5);
		}
		if (debug)
		{
			String r = "";
			for (int i = 0; i < rosterCls.Size(); i++) r = r .. (i ? ", " : "") .. rosterCls[i] .. " " .. rosterHP[i];
			Console.Printf("RSQMB miniboss fight scan: %d types [%s], %d spots, %d exits", rosterCls.Size(), r, spX.Size(), exX.Size());
		}
	}

	// ---- the meter --------------------------------------------------------------------------------------------------
	// THE METER IS KEPT PER PLAYER (2026-12-22, design/codereads/Miniboss.md step 3): it was looked for by name in his whole
	// inventory at every ask, several times a tic all map long (the fill, the call, the lost-life check, the card, the Big
	// Boss). The one found is good for as long as it is his (RSQMB_MeterKeep, below); "he has none" is still asked each time.
	static RSQMB_Meter MeterOf(Actor p, bool make = false)
	{
		if (!p || !p.player) return null;
		let k = RSQMB_MeterKeep(Service.Find("RSQMB_MeterKeep"));
		int pn = p.PlayerNumber();
		if (pn < 0 || pn >= MAXPLAYERS) k = null;
		if (k && k.m[pn] && k.m[pn].Owner == p) return k.m[pn];
		let m = RSQMB_Meter(p.FindInventory("RSQMB_Meter"));
		if (!m && make)
		{
			m = RSQMB_Meter(p.GiveInventoryType("RSQMB_Meter"));
			if (m) { m.scoreBase = -1; m.lastX = p.pos.x; m.lastY = p.pos.y; }
		}
		if (k) k.m[pn] = m;
		return m;
	}

	bool BfBusy() { return arrPhase != 0 || (bfBoss && !bfBoss.done); }

	// this map has had its Boss (Per Map Cap reached) and no fight is on or landing
	clearscope bool MapBossDone() const { return bfCount >= MapCap() && !arrPhase && !(bfBoss && !bfBoss.done); }
	// HOW MANY MINIBOSSES THIS MAP MAY HAVE (owner 2026-12-19 06:57): with Minibosses by the Map Pack on, the map's own
	// monsters / the pack's monsters a fight (mapscan.zs RSQMB_MapScan.MapFights), 1 to Most Minibosses a Map; off, or
	// with Map Set Scan off, Per Map Cap as before
	clearscope int MapCap() const
	{
		if ((rsqmb_bf_dynamic ? 1 : 0) != 0 && (rsqmb_scan ? 1 : 0) != 0)
		{
			let sc = RSQMB_MapScan.Get();
			if (sc) return sc.MapFights();
		}
		return max(1, rsqmb_bf_cap1);
	}

	// HOW FAST THE METER FILLS ON THIS MAP (Meter Follows Map Size). The map's first miniboss as before: 117 x the map's
	// minibosses / its monsters, x0.1 to x2. EACH LATER ONE WAITS ITS PART OF WHAT IS LEFT (2026-12-21; design/ECONOMY.md
	// 12): at the first one's rate a map's fights all came one behind the other, in its first sixth whatever their number
	// (rig, five on MAP19: at 3, 7, 10, 12 and 14% of the kills, and nothing after). Now a full meter takes
	// (monsters left) / (minibosses left + 1) kills, so two come near the start and the middle, five spread to about
	// three quarters, and the end of the map is always left without one. Monsters killed while a meter waits or a fight
	// is on are out of the count by themselves. FILL_KILLS: the kills a full meter takes at x1 (12 to 25).
	const FILL_KILLS = 18.5;
	double MapPace()
	{
		int cap = MapCap(), more = cap - bfCount;
		if (bfCount <= 0 || more <= 0) return clamp(117.0 * cap / max(1, level.total_monsters), 0.1, 2.0);
		return clamp(FILL_KILLS * (more + 1) / max(1, level.total_monsters - level.killed_monsters), 0.02, 2.0);
	}

	void Fill(RSQMB_Meter m, double pts, String why)
	{
		if (!m || m.ready || pts <= 0 || BfBusy() || !BfOn() || DirRelaxing()) return;   // rank.zs: not in the director's relax
		// THE TUTORIAL (owner 2026-12-15 17:58: "why does the miniboss bar fill during the trial map. why do i get a boss
		// fight outside of the tutorial one"): in RSQCLASS nothing you do fills the meter. Its BOSS room sets it by the
		// meter's own door (netevent rsqmb_fill, handler.zs), which does not come through here.
		if (level.MapName ~== "RSQCLASS") return;
		// ONE BOSS A MAP, THEN THE BIG BOSS BAR (owner 2026-11-25): once this map's Boss has come (Per Map Cap reached), the
		// meter fills no more this map (the HUD shows the Big Boss bar in its place, hud.zs); it starts again on the next map
		if (MapBossDone()) return;
		double sp = clamp(rsqmb_bf_speed, 0.0, 8.0);
		// THE METER FOLLOWS THE MAP'S SIZE (owner 2026-12-19 06:22: "address 3", one miniboss a map kept): the meter fills
		// in 12 to 25 kills whatever the map holds, which is a fifth of an average Doom II map (117 monsters) but the first
		// twentieth of a 500-monster one, and most of a 27-monster one. Its fill is scaled by 117 / the map's own monsters
		// (level.total_monsters, which has what Brutal Doom and XMVE spawned), from x0.25 on the biggest maps to x2 on the
		// smallest, so the miniboss comes about as far into any map as it does on Doom II's.
		// (2026-12-19 06:57: x the map's minibosses, MapCap, so each of a big map's fights comes as far into its own share
		// of the map; and down to x0.1, so a map of several hundred a fight is not read as 470)
		if (rsqmb_bf_mapsize && level.total_monsters > 0) sp *= MapPace();
		m.fill = min(1000.0, m.fill + pts * sp);
		if (debug) Console.Printf("RSQMB meter +%.1f (%s) -> %.0f", pts * sp, why, m.fill);
		if (m.fill >= 1000.0) Ready(m);
	}

	void Ready(RSQMB_Meter m)
	{
		m.ready = true;
		m.readyAt = level.maptime;
		m.called = false; m.force = false;
		DirCoastReset();   // rank.zs: the coasting count starts with the full meter
		let p = m.Owner;
		// (no sound: it was Doom's Icon of Sin cube, "brain/spit" -- owner 11-12 14:11: "that is not needed")
		Glow(0xFF2010, 0.6);
		if (debug) Console.Printf("RSQMB MINIBOSS FIGHT READY (auto in %d s)", rsqmb_bf_auto);
	}

	Service GdService()
	{
		if (!gdChecked)
		{
			gdChecked = true;
			let it = RSQMB_Lookup.Find("RSQGD_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSQGD_Service') { gdSvc = s; break; }
		}
		return gdSvc;
	}
	void Glow(int col, double secs)
	{
		let g = GdService();
		if (g) g.GetInt("event.tint", "", col, secs);
	}

	// WHAT FILLS THE METER besides kills, chains and time (rsqmb_bf_from: 0 Score, 1 Gun Bonsai, 2 Both): RSQ Score's style
	// points, Gun Bonsai XP (RSQ Gun Bonsai VR), each only when its mod answers by name. A choice whose mod is absent falls
	// back to the other when that one is loaded. The debug log says the sources whenever they change.
	transient int fillSaid;
	bool, bool FillSources()
	{
		if (!svcChecked) FindServices();
		int pick = rsqmb_bf_from;
		bool sc = scoreSvc != null, gb = GbSvc() != null;
		bool useScore = sc && (pick != 1 || !gb);
		bool useGb = gb && (pick != 0 || !sc);
		int said = 1 + pick * 4 + (useScore ? 1 : 0) * 16 + (useGb ? 1 : 0) * 32;
		if (debug && said != fillSaid)
			Console.Printf("RSQMB meter fills from: kills, chains, time%s%s (chosen %s; Score %s, Gun Bonsai VR %s)",
				useScore ? ", Score style" : "", useGb ? ", Gun Bonsai XP" : "",
				pick == 0 ? "Score" : (pick == 1 ? "Gun Bonsai" : "Both"), sc ? "loaded" : "absent", gb ? "loaded" : "absent");
		fillSaid = said;
		return useScore, useGb;
	}

	Service GbSvc()
	{
		if (!gbService) { let it = RSQMB_Lookup.Find("RSQGB_Service"); gbService = it.Next(); }
		return gbService;
	}

	// A monster died: the kill and the chain (never a Bossfight's own monsters, never while one runs).
	void BfKill(Actor victim, Actor killer)
	{
		if (!BfOn() || !killer || !killer.player || !victim || victim.player || !victim.bISMONSTER || !victim.bCOUNTKILL) return;
		if (victim.FindInventory("RSQMB_Called") || BfBusy()) return;
		let m = MeterOf(killer, true);
		if (!m || m.ready) return;
		if (!svcChecked) FindServices();
		int now = level.maptime;
		m.chain = (now - m.lastKill <= CHAIN_TICS) ? m.chain + 1 : 1;
		m.lastKill = now;
		bool useScore, useGb;
		[useScore, useGb] = FillSources();
		double pts = useScore ? 4 : min(30.0, 10 + victim.SpawnHealth() / 50.0);
		if (m.chain > 1) pts += min(30, 6 * (m.chain - 1));
		Fill(m, pts, m.chain > 1 ? String.Format("kill, chain %d", m.chain) : "kill");
	}

	// THIS MAP ENTRY'S KEY: the game tic it was entered (+1, never 0), as rank.zs's calm-combat cap keys it. It differs on
	// every new map whatever its name (level.levelnum does not: 0 for any map not named MAPxx/ExMy), and a savegame keeps it
	// (totaltime and maptime are both in the save).
	static clearscope int MapKey() { return level.totaltime - level.maptime + 1; }

	// Every tic: Score's style, Gun Bonsai XP, time, the telegraph, the call-in, the arrival.
	void BfTick()
	{
		if (!bfScanned) return;
		if (!svcChecked) FindServices();
		int now = level.maptime;
		bool on = BfOn();
		bool useScore, useGb;
		[useScore, useGb] = FillSources();
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let p = players[pn].mo;
			let m = MeterOf(p, on);
			if (!m) continue;
			// 2026-12-12 code read: keyed on level.levelnum + 1 until now, but levelnum is 0 on every map not named MAPxx/ExMy
			// (and with no levelnum in MAPINFO), so between two such maps this never fired and the last map's readyAt, called
			// and force carried over (the auto-arrival held back by the last map's length). MapKey is the tic the map was entered.
			if (m.mapStamp != MapKey())
			{
				// a new map: the wait for auto-arrival starts again, nothing called yet, this map's score from here
				m.mapStamp = MapKey();
				m.readyAt = now; m.called = false; m.force = false; m.exReadyAt = now; m.exCalled = false; m.exForce = false; m.scoreBase = -1; m.seenSerial = 0; m.chain = 0; m.lastKill = -1000;
				m.lastX = p.pos.x; m.lastY = p.pos.y; m.gbGun = null;
			}
			// 2026-12-12 code read: only WristCard fades the card and takes its layers or quad away, and with Bosses off it is
			// never reached: switched off while the card showed, it stayed drawn on the wrist. Take it away here.
			if (!on && pn == consoleplayer && wcAlpha > 0)
			{
				wcAlpha = 0;
				WcRemove(p.player);
				if (wcCard) wcCard.bInvisible = true;
			}
			if (!on) continue;
			if (scoreSvc && m.scoreBase < 0) m.scoreBase = scoreSvc.GetInt("score", "", 0, 0, p);
			// RSQ Score's style points, kill by kill (when Score is a fill source, FillSources)
			if (useScore)
			{
				int serial = scoreSvc.GetInt("kill.serial", "", pn);
				if (serial >= 0)
				{
					if (serial < m.seenSerial) m.seenSerial = 0;
					for (int k = max(m.seenSerial + 1, serial - 15); k <= serial; k++)
					{
						int style = scoreSvc.GetInt("kill.style", "", pn, k);
						let vic = Actor(scoreSvc.GetObject("kill.victim", "", pn, k));
						if (vic && vic.FindInventory("RSQMB_Called")) continue;     // a Bossfight's own monsters never fill it
						if (style > 0) Fill(m, min(120.0, style * clamp(rsqmb_bf_style, 0.0, 4.0)), String.Format("Score style %d", style));
					}
					m.seenSerial = serial;
				}
			}
			// (not a source now: keep the place, so switching it back on never counts what came meanwhile)
			else if (scoreSvc) { int ser = scoreSvc.GetInt("kill.serial", "", pn); if (ser >= 0) m.seenSerial = ser; }
			// Gun Bonsai XP on the main hand's gun, every 8 tics (not a source now: start afresh when it is again)
			if ((now + pn) % 8 == 0 && useGb) GbStep(p, m);
			else if (!useGb) m.gbGun = null;
			// pushing into the map: every 2 s you moved
			if ((now + pn) % 70 == 0)
			{
				double dx = p.pos.x - m.lastX, dy = p.pos.y - m.lastY;
				m.lastX = p.pos.x; m.lastY = p.pos.y;
				if (dx * dx + dy * dy >= 96.0 * 96.0) Fill(m, 2, "time");
			}
			if (pn == consoleplayer) WristCard(p, m);
			// A BIG BOSS DUE (bigboss.zs): called in the same way as a Boss (owner 11-16 09:5x: "both, same rules. on a timer or
			// we call"); it goes first, so while it is due the call is the Big Boss's
			bool exDue = ExDue(m);
			if (!m.ready && !exDue) continue;
			// the telegraph: the glow's heartbeat (lub-dub) while it waits
			if (!BfBusy())
			{
				int ph = (now - (exDue ? m.exReadyAt : m.readyAt)) % HEART;
				if (ph == 0) HeartBeat(0xFF1810, 0.25);
				else if (ph == 9) HeartBeat(0xC01008, 0.2);
			}
			// (the watch check + Use called it here until 2026-11-27: only Use on the Start Fight card calls now, WristCard)
		}
		if (!on) { bfWhy = ""; if (arrPhase || FightOn()) BfSwitchedOff(); return; }
		if (arrPhase) { ArrivalStep(); return; }
		if (bfBoss && bfBoss.done) bfBoss = null;
		// A DUE BIG BOSS (bigboss.zs) comes by itself, first: the Boss meter waits for it
		if (ExTick()) return;
		// a due Bossfight: called, or the meter full long enough
		bool anyDue = false;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let m = MeterOf(players[pn].mo);
			if (!m || !m.ready) continue;
			int autoS = rsqmb_bf_auto;
			// rank.zs DirWaited: a coasting player's wait counts double (the director brings the fight in sooner)
			bool due = m.called || (autoS > 0 && DirWaited(m.readyAt) >= autoS * TICRATE);
			if (!due) continue;
			anyDue = true;
			if (now >= bfNextTry) { bfNextTry = now + 10; TryArrive(players[pn].mo, m); }
			break;
		}
		if (!anyDue) bfWhy = "";
	}

	void GbStep(PlayerPawn p, RSQMB_Meter m)
	{
		let w = p.player.ReadyWeapon;
		int lv = gbService.GetInt("level", "", 0, 0, p), xp = gbService.GetInt("xp", "", 0, 0, p), nx = gbService.GetInt("xp.next", "", 0, 0, p);
		if (lv < 0 || xp < 0) { m.gbGun = null; return; }
		if (w == m.gbGun)
		{
			int d = 0;
			if (lv == m.gbLvl) d = xp - m.gbXp;
			else if (lv > m.gbLvl) d = max(0, m.gbNext - m.gbXp) + xp;
			if (d > 0) Fill(m, min(40.0, d * clamp(rsqmb_bf_xp, 0.0, 4.0)), String.Format("Gun Bonsai XP %d", d));
		}
		m.gbGun = w; m.gbLvl = lv; m.gbXp = xp; m.gbNext = nx;
	}

	// ---- the call-in: GONE 2026-11-27, the watch check + Use (CallInput, WatchCheck, WATCH_GRACE). Owner: "disable use on
	// watch check so we ONLY use on Start Fight (if call it in is on)". The card (below) is the only call. ----------------

	// ---- THE START FIGHT CARD (owner 2026-11-12 05:06: "We need an mainhand / offhand inner watch card (inside of wrist)
	// that was Start (icon) Fight? So when we offhand inner wrist check we can Use to call in miniboss fight"; moved onto the
	// off-hand watch, taking turns with Gun Cards' watch card, 11-13: WristCard below). Drawn with the off hand, flat on the
	// inside of its wrist, as Gun Cards draws its watch card (2026-11-17, below); this machine only. Start Fight Card
	// (rsqmb_wristcard, user, on).
	const WC_WIDE = 6.0;        // the card's width, map units (about 18 cm): the baked card's too (tools/gen_wristcard.py)
	// the world quad, ONLY when the off hand holds no weapon to own the card's layers (WcQuad)
	const WC_LIFT = 8.0;        // how far toward your eyes from the wrist it floats, map units
	transient Actor wcCard;
	transient String wcSkin;
	const WC_BACK = 5.0;        // how far down the forearm from the hand it sits, map units
	const WC_OFF = 1.5;         // and how far off the inside of the wrist
	transient double wcAlpha;
	transient int wcHand;
	transient bool wcUse;
	static double InnerDot(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir || !pmo.player) return -1;
		double y = ((hand == 1) ? pmo.OffhandAngle : pmo.AttackAngle) + 90;
		double p = (hand == 1) ? pmo.OffhandPitch : pmo.AttackPitch;
		Vector3 f = (cos(p) * cos(y), cos(p) * sin(y), sin(p));
		Vector3 r0 = (sin(y), -cos(y), 0);
		Vector3 u0 = r0 cross f;
		double rl = Actor.Normalize180(hand == 1 ? pmo.OffhandRoll : pmo.AttackRoll);
		// the inside of the wrist, as the wrist check works it out (gestcopy.zs FaceOff): the controller's left side for a
		// right hand, its right side for a left hand. (2026-11-27: until now the left hand's sideways part had the wrong
		// sign, right only at a full 90 degree turn: with the left hand's gun upright it took the back of that wrist for
		// the inside.)
		Vector3 n = u0 * sin(rl) - r0 * cos(rl);
		if (RSQMB_GPose.IsLeft(hand)) n = -n;
		// 2026-12-12 code read: was the raw pose against this tic's eye. The pose is the last frame's (frame-anchored), the eye
		// this tic's, so walking or on a lift the 20-unit line was off by a tic's travel and Always On flickered. Both now
		// through RSQMB_HandSync, as the pulse check itself (gestcopy.zs ToWrist).
		Vector3 to = RSQMB_HandSync.Body(pmo) - RSQMB_HandSync.Fix(pmo, (hand == 1) ? pmo.OffhandPos : pmo.AttackPos, hand);
		to.z *= level.pixelstretch;
		double d = to.Length();
		return d > 0.01 ? (n dot to) / d : -1;
	}
	static double GazeOff(PlayerPawn pmo, int hand)
	{
		Vector3 to = RSQMB_HandSync.Fix(pmo, (hand == 1) ? pmo.OffhandPos : pmo.AttackPos, hand) - RSQMB_HandSync.Body(pmo);   // (2026-12-12: HandSync, as InnerDot)
		to.z *= level.pixelstretch;
		double d = to.Length();
		if (d < 0.01) return 0;
		Vector3 look = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
		return acos(clamp((to / d) dot look, -1.0, 1.0));
	}
	// THE START FIGHT CARD ON THE INSIDE OF THE OFF-HAND WRIST (owner 2026-11-15 07:33-07:35: "always shown, but greyed
	// until it can be used", "always shown on off hand inside watch check", "like looking at pulse"; 16:08: "it's literally
	// the same logic as the watch card just inside the wrist"; 2026-11-17: "why the fuck can you not put the god damn start
	// fight card on the inside of the player wrist? it's the exact same fucking logic as the fucking guncards").
	// WHY IT WAS NOT ON THE WRIST (11-15 to 11-17): it was a quad in the WORLD (RSQMB_WQuad), moved to the controller's point
	// once a tic, 15 cm back from it and 4 cm off the palm side, then pulled 24 cm (WC_LIFT, 8 units) toward the eyes and
	// turned to face them upright: a strip floating in the air between the hand and the face, a tic behind the hand, never
	// on the wrist. Gun Cards' watch card is not in the world at all: it is voxel pieces on weapon layers owned by the
	// off-hand weapon, so the engine draws them with the hand itself, every frame, flat on the wrist measured from Brutal
	// Doom VR's hand mesh.
	// NOW THE SAME ANCHOR AND THE SAME FOLLOW: the card is baked as Gun Cards bakes its watch card (tools/gen_wristcard.py,
	// which imports Gun Cards' gen_side.py numbers and piece writer) and laid on layers owned by the off-hand weapon
	// (WcDraw, as Gun Cards' RSQGC_SideCard.Sync), flat on the inside of the wrist: Gun Cards' card is at model X -4.5 (the
	// back of the wrist), this one the same distance off the wrist's centre on the other side (X +5.3, the palm side), from
	// 1 cm over the wrist up the forearm. The two never overlap: the wrist lies between them, and each is only seen while
	// its own face is turned to your eyes. Which way up and which twin: Gun Cards' SideRot and Mirrored (WcRot, WcMirrored).
	// THE CHECK (2026-11-27; owner: "Look at it, it shows"; "both watch cards and the pulse start fight card are WILDILY
	// unreliable in when and how they showup, and it makes me LIVID"; "i want them to be fuckin reliable"): the inside of
	// the off wrist turned toward your eyes while you look toward it (PulseCheck below; the rule and its angles are in
	// gestcopy.zs, THE WRIST CHECK). No box, no stillness, no hold. Not while the off hand steadies a gun (TwoHanding). It
	// stays 2 s after (owner: "It stays 2 s after"; Gun Cards' Stays After, rsqgc_linger, never under 70 tics), and with
	// Gun Cards' Watch Card: Always On (rsqgc_watch 2) it is shown too whenever its face is turned to your eyes and you
	// look its way (WC_FACE_MIN, WC_GAZE_MAX, as Gun Cards' FACE_MIN and GAZE_MAX).
	// THE CARD ITSELF IS AS IT WAS: gold (RSQMBWC1, START FIGHT?) when Use would call the fight in (the meter full, nothing
	// called, running or on its way), grey (RSQMBWC0) otherwise, BIG BOSS! (RSQMBWC2) while a Big Boss is due; Use on the gold
	// card while the pose is held (or lingers) calls the fight in with no rules (CallIn's card call), Use on the grey card
	// does nothing. Gun Cards asks "fightcard.up" (service.zs): true while this card is shown with its face to your eyes.
	// The off hand with no weapon to own the layers (Gun Cards draws no watch card there): the old world quad (WcQuad).
	// Code only, not run (owner's call, 2026-11-17: no rig checks).
	transient bool wcUp;          // the card is shown this tic (Gun Cards' "fightcard.up")
	transient int wcTill;         // the pose's linger: shown until this tic
	const WC_LINGER = 70;         // as Gun Cards' rsqgc_linger (70 since 2026-11-27, owner: "It stays 2 s after")
	transient int wcIns;          // the rule used directly (no reader answered): 0 not, 2 checked
	// THE PULSE CHECK (2026-11-27). Asked of RSQ Gun Cards' reader when Gun Cards is loaded (RSQGC_GCopyService "pulse",
	// off hand: 0 not, 2 checked), else of this mod's own copy of that reader (gestcopy.zs RSQMB_GCopy), the same rule:
	// the inside of the off wrist turned toward your eyes while you look toward it. A Gun Cards too old to know "pulse"
	// answers -1: the own copy. Without the own copy's handler the rule is used directly on the inside of the off wrist,
	// so the card can still be called up.
	// GONE 2026-11-27: InsidePose / InsideCheck (the watch check's box, pitch limit, stillness and 6 tic hold with the
	// roll the other way).
	// Code only, not run.
	bool PulseCheck(PlayerPawn p)
	{
		let it = RSQMB_Lookup.Find("RSQGC_GCopyService");
		Service sv;
		while (sv = it.Next())
		{
			int g = sv.GetInt("pulse", "", 1, 0, p);
			if (g >= 0) { wcIns = 0; return g >= 2; }
			break;
		}
		let own = RSQMB_GCopy.Get();
		int g2 = own ? own.Pulse(p.PlayerNumber(), 1) : -1;
		if (g2 >= 0) { wcIns = 0; return g2 >= 2; }
		wcIns = RSQMB_GCopy.Checked(p, 1, RSQMB_GCopy.SIDE_IN, wcIns == 2) ? 2 : 0;
		return wcIns == 2;
	}
	// ---- Gun Cards' rules, copied (GunCards/zscript/rsqgc/card.zs; every mod works alone, owner 11-05) ----------------
	const WC_FACE_MIN = 0.50;     // Gun Cards' FACE_MIN: 60 degrees off square
	const WC_GAZE_MAX = 45.0;     // Gun Cards' GAZE_MAX
	const WC_TWOHAND_NEAR = 16.0; // Gun Cards' TWOHAND_NEAR
	const WC_TWOHAND_OFF = 8.0;   // Gun Cards' TWOHAND_OFF
	static int WcCvar(Name n, int f) { let c = RSQMB_CvKeep.Find(n); return c ? c.GetInt() : f; }
	// Gun Cards' TwoHanding: the off hand steadying the gun (the engine says so, or it lies on the gun's line near the grip)
	static bool TwoHanding(PlayerInfo p, PlayerPawn pmo)
	{
		if (!p.ReadyWeapon) return false;
		if ((p.WeaponState & WF_TWOHANDSTABILIZED) != 0) return true;
		if (!pmo.OverrideAttackPosDir) return false;
		Vector3 d = pmo.OffhandPos - pmo.AttackPos;
		d.z *= level.pixelstretch;
		if (d.Length() >= WC_TWOHAND_NEAR) return false;
		double y = pmo.AttackAngle + 90, pt = pmo.AttackPitch;
		Vector3 f = (cos(pt) * cos(y), cos(pt) * sin(y), sin(pt));
		double along = d dot f;
		return (d - f * along).Length() < WC_TWOHAND_OFF;
	}
	// Gun Cards' Mirrored, the off hand: the physical left hand is drawn mirrored unless its gun says NoAutoReverse
	static bool WcMirrored(PlayerInfo p)
	{
		bool physLeft = vr_control_scheme < 10;
		if (!physLeft) return false;
		Weapon w = p.OffhandWeapon;
		return !(w && w.bNoAutoReverse);
	}
	// Gun Cards' SideRot, the off hand: 1 (the card turned half round) when the gun's top points up the screen, 0 when down,
	// kept as it was in between. The card is baked with its text's up along the gun's top's opposite, as Gun Cards' is.
	transient int wcTurn;
	int WcRot(PlayerPawn pmo)
	{
		if (!pmo.OverrideAttackPosDir || !pmo.player) return wcTurn;
		double hYaw = pmo.OffhandAngle, hPitch = pmo.OffhandPitch, rl = pmo.OffhandRoll;
		Vector3 rt0 = (cos(hYaw), sin(hYaw), 0);
		Vector3 up0 = (sin(hPitch) * sin(hYaw), -sin(hPitch) * cos(hYaw), cos(hPitch));
		Vector3 up = rt0 * sin(rl) + up0 * cos(rl);
		Vector3 v = pmo.OffhandPos - (pmo.pos.xy, pmo.player.viewz);
		v.z *= level.pixelstretch;
		double d = v.Length();
		if (d < 1) return wcTurn;
		v /= d;
		Vector3 sUp = (0, 0, 1) - v * v.z;
		double l = sUp.Length();
		if (l < 0.05) return wcTurn;
		double k = (up dot sUp) / l;
		if (k > 0.15) wcTurn = 1;
		else if (k < -0.15) wcTurn = 0;
		return wcTurn;
	}

	// ---- the card on the hand ----------------------------------------------------------------------------------------
	// Layer ids: below PSP_TARGETCENTER, clear of Gun Cards' (1000299-1000359, 1001200-1001599) and LaserSight's.
	const WC_L_FX = 1001700;      // RSQMB_WCItem's helper layer: gives the card's layers their alpha and style
	const WC_L0 = 1001701;        // the card's pieces, RSQMB_WCStates.TILES of them
	void WcDraw(PlayerPawn pmo, Actor owner, int card)
	{
		let p = pmo.player;
		let it = RSQMB_WCItem(pmo.FindInventory("RSQMB_WCItem"));
		if (!it) it = RSQMB_WCItem(pmo.GiveInventoryType("RSQMB_WCItem"));
		if (it && !p.FindPSprite(WC_L_FX)) p.SetPSprite(WC_L_FX, it.FindState("Fx"), false, it);
		bool mir = WcMirrored(p);
		int rot = WcRot(pmo);
		// the half turn is the layer's y: (y - 32) / -4 degrees about the card's normal, through the card's centre (VOXELDEF
		// offsets), so the card turns in place (hw_weapon.cpp; Gun Cards turns its rows the same way)
		double ny = rot == 1 ? 32 - 4 * 180 : 32;
		for (int t = 0; t < RSQMB_WCStates.TILES; t++)
		{
			State st = RSQMB_WCStates.Piece(card, mir, t);
			int id = WC_L0 + t;
			if (!st) { if (p.FindPSprite(id)) p.SetPSprite(id, null); continue; }
			let ps = p.FindPSprite(id);
			if (!ps || ps.Caller != owner || ps.CurState != st)
			{
				bool fresh = !ps || ps.Caller != owner;
				p.SetPSprite(id, st, false, owner);
				ps = p.FindPSprite(id);
				if (fresh && it) it.pending.Push(id);
			}
			if (!ps) continue;
			ps.bAddBob = false;
			ps.bAddWeapon = false;
			ps.x = 0;
			if (ps.y != ny) { ps.y = ny; ps.oldy = ny; }
			ps.alpha = wcAlpha;
		}
		if (debug && level.maptime % 35 == 0) Console.Printf("RSQMB start fight card: on the off hand (%s), card %d, %s, turn %d, alpha %.2f", owner.GetClassName(), card, mir ? "mirrored" : "not mirrored", rot, wcAlpha);
	}
	void WcRemove(PlayerInfo p)
	{
		for (int t = 0; t < RSQMB_WCStates.TILES; t++) if (p.FindPSprite(WC_L0 + t)) p.SetPSprite(WC_L0 + t, null);
	}
	// the old world quad, kept only for an off hand with no weapon to own the layers
	transient String wcqTn;       // PICTURES KEPT (work order item 3): the card picture last asked for, and what the
	transient TextureID wcqTx;    // search by name answered (it was searched every tic the quad showed)
	void WcQuad(PlayerPawn p, String tn)
	{
		if (tn != wcqTn || !wcqTx.IsValid()) { wcqTn = tn; wcqTx = TexMan.CheckForTexture(tn, TexMan.Type_Any); }
		TextureID tx = wcqTx;
		if (!tx.IsValid()) return;
		int tw, th; [tw, th] = TexMan.GetSize(tx);
		double hy = p.OffhandAngle + 90;
		double hpt = p.OffhandPitch;
		Vector3 f = (cos(hpt) * cos(hy), cos(hpt) * sin(hy), sin(hpt));
		Vector3 r0 = (sin(hy), -cos(hy), 0);
		Vector3 u0 = r0 cross f;
		double rl = Actor.Normalize180(p.OffhandRoll);
		double bb = RSQMB_GPose.IsLeft(1) ? rl : -rl;
		Vector3 n = -(r0 * cos(bb) + u0 * sin(bb));    // the inside of the wrist
		Vector3 at = p.OffhandPos - f * WC_BACK + n * WC_OFF;
		Vector3 e = (p.pos.xy, p.player.viewz) - at;
		e.z *= level.pixelstretch;
		double el = e.Length();
		if (el > WC_LIFT * 2) { Vector3 eu = e / el; at += (eu.x, eu.y, eu.z / level.pixelstretch) * WC_LIFT; e -= eu * WC_LIFT; }
		double qy = atan2(e.y, e.x), qt = atan2(e.z, e.xy.Length());
		if (!wcCard) { class<Actor> qc = "RSQMB_WQuad"; if (qc) wcCard = Actor.Spawn(qc, at, NO_REPLACE); if (!wcCard) return; wcSkin = ""; }
		if (wcSkin != tn) { wcCard.A_ChangeModel("", 0, "", "", 0, "", tn); wcSkin = tn; }
		wcCard.SetOrigin(at, true);
		wcCard.angle = qy; wcCard.pitch = -qt; wcCard.roll = 0;
		wcCard.scale = (WC_WIDE, WC_WIDE * th / max(1, tw));
		wcCard.bInvisible = false;
		wcCard.A_SetRenderStyle(wcAlpha, STYLE_Translucent);
	}

	void WristCard(PlayerPawn p, RSQMB_Meter m)
	{
		let wc = RSQMB_CvKeep.Get('rsqmb_wristcard', p.player);
		int now = level.maptime;
		// usable: the meter full, nothing running or on its way, and not already called from this card; or a Big Boss due and
		// not yet called from it (then the card is the Big Boss's: BIG (skull) BOSS!, black and red, RSQMBWC2: bigboss.zs).
		// A held console call (netevent rsqmb_callin) still leaves the card gold: the card is what forces a held call through
		// (CallIn's card call: called && !force is taken; MB3, 2026-11-16). Never gold with Call It In off (2026-11-27,
		// owner: "ONLY use on Start Fight (if call it in is on)"): the card then shows grey and Use on it calls nothing.
		bool exCard = ExDue(m);
		bool gold = (rsqmb_bf_callin ? 1 : 0) && !BfBusy() && (exCard ? !(m.exCalled && m.exForce) : (m.ready && !(m.called && m.force)));
		bool want = (!wc || wc.GetBool()) && BfOn() && p.health > 0;
		// the pose, as Gun Cards reads its watch check: never while the off hand steadies the gun
		bool pose = want && PulseCheck(p) && !TwoHanding(p.player, p);
		// "It stays 2 s after" (owner 2026-11-27): Gun Cards' Stays After, never under 70 tics, so a wrist that turns away
		// while you reach for Use keeps it. (Earlier the same day it was twice Stays After, at least 70; Stays After is 70
		// itself now, and twice that would be 4 s.)
		if (pose) wcTill = now + max(WcCvar("rsqgc_linger", WC_LINGER), 70);
		bool shown = want && now < wcTill;          // held or lingering: Use on the gold card calls the fight in
		// Gun Cards' Watch Card: Always On (rsqgc_watch 2): shown too while its face is turned to your eyes and you look its way
		// (2026-12-22, design/codereads/Miniboss.md step 3: the two angles were worked out every tic, card or no card. They
		// are asked only while the card is held or lingering, or Gun Cards' Watch is "always": in every other case nothing
		// below reads them, so the same card shows at the same tics)
		bool watch2 = want && WcCvar("rsqgc_watch", 1) == 2;
		bool faces = (shown || watch2) && InnerDot(p, 1) >= WC_FACE_MIN && GazeOff(p, 1) <= WC_GAZE_MAX;
		bool always = watch2 && faces;
		bool drawn = shown || always;
		wcUp = drawn && faces;
		wcHand = 1;
		wcAlpha = clamp(wcAlpha + (drawn ? 0.25 : -0.25), 0.0, 1.0);
		if (debug && now % 35 == 0)
			Console.Printf("RSQMB start fight card: off-hand inside check %s, %s%s, meter %s", pose ? "HELD" : "no", drawn ? (gold ? "SHOWN GOLD (Use calls it in)" : "SHOWN GRAY") : "not shown", always && !shown ? " (Always On)" : "", m.called ? "called" : (m.ready ? "READY" : String.Format("%d%%", int(m.fill / 10))));
		if (wcAlpha <= 0)
		{
			WcRemove(p.player);
			if (wcCard) wcCard.bInvisible = true;
			wcUse = (p.player.cmd.buttons & BT_USE) != 0;
			return;
		}
		int card = gold ? (exCard ? 2 : 1) : 0;
		// on the hand, as Gun Cards' watch card: the layers are the off-hand weapon's
		Actor owner = p.player.OffhandWeapon;
		if (owner)
		{
			if (wcCard) wcCard.bInvisible = true;
			WcDraw(p, owner, card);
		}
		else
		{
			WcRemove(p.player);
			WcQuad(p, card == 2 ? "RSQMBWC2" : card == 1 ? "RSQMBWC1" : "RSQMBWC0");
		}
		bool use = (p.player.cmd.buttons & BT_USE) != 0;
		if (debug && use && !wcUse) Console.Printf("RSQMB start fight card: Use pressed, card %s, alpha %.2f", shown ? (gold ? "gold" : "grey") : "not shown", wcAlpha);
		if (shown && gold && wcAlpha >= 0.5 && use && !wcUse) EventHandler.SendNetworkEvent("rsqmb_callin", 1);
		wcUse = use;
	}

	void CallIn(int pn, bool card = false)
	{
		if (pn < 0 || pn >= MAXPLAYERS || !playeringame[pn]) return;
		let m = MeterOf(players[pn].mo);
		// the card calls only while Call It In is on (2026-11-27); the console door (card 0) is a test call, as before
		if (card && !(rsqmb_bf_callin ? 1 : 0)) return;
		// a Big Boss due: the call is its (bigboss.zs ExCallIn), by the same rules
		if (ExDue(m)) { ExCallIn(pn, m, card); return; }
		if (card)
		{
			// the inner-wrist card: THE METER MUST BE FULL (owner 11-12 05:44; it is the meter's own button), and then no
			// rule holds the fight back; never on top of a running one
			if (!m || !m.ready || BfBusy() || (m.called && m.force)) return;
			m.force = true;
			if (debug) Console.Printf("RSQMB MINIBOSS FIGHT CALLED IN (the fight card: no rules) by player %d", pn);
		}
		if (!m || !m.ready || (m.called && !card)) return;
		m.called = true;
		bfNextTry = 0;
		players[pn].mo.A_StartSound("misc/chat", CHAN_AUTO, CHANF_UI | CHANF_LOCAL, 0.8, ATTN_NONE);
		if (debug) Console.Printf("RSQMB MINIBOSS FIGHT CALLED IN (%s) by player %d", card ? "the Start Fight card" : "netevent rsqmb_callin", pn);
	}

	// ---- the guardrails, then the spot ---------------------------------------------------------------------------------
	// Each reason is the line the HUD shows under the meter while a due Bossfight waits, in the owner's words (11-05: "below
	// it we can say No Miniboss: Low Health / No Room"): No Monsters (none on the roster), Too Early (the first minute),
	// Map Limit (the map's cap), Cooldown, Low Health, Near Exit, Too Busy (a heavy fight), No Room (no spot in view).
	void TryArrive(PlayerPawn p, RSQMB_Meter m, bool big = false)
	{
		String why = Guard(p, big);
		// THE FIGHT CARD DOES NOT CARE ABOUT THE RULES (owner 11-12 05:37: "it calls in the fight wherever the player presses
		// it without restrictions"): a call from the inner-wrist card skips every guardrail (Too Early, Map Limit, Cooldown,
		// Low Health, Near Exit, Too Busy). What cannot be skipped: no monster types on the map, and no spot to land on.
		if ((big ? m.exForce : m.force) && why != "" && why != "No Boss: No Monsters")
		{
			if (debug) Console.Printf("RSQMB miniboss fight: the fight card overrides \"%s\"", why);
			why = "";
		}
		// THE DIRECTOR (rank.zs DirHold): while it is hot, it holds the fight a few seconds ("Boss: Get Ready"); never a card call
		if (why == "") why = DirHold(m, big);
		if (why == "")
		{
			DirHoldDone();
			int tier = Tier(p, m);
			if (!PlanArrival(p, tier, big)) why = "No Boss: No Room";
			else { StartArrival(p, m, tier, big); return; }
		}
		// the Big Boss's wait says so (bigboss.zs): "No Big Boss: Cooldown"
		if (big && why.Left(8) == "No Boss:") why = "No Big Boss:" .. why.Mid(8);
		if (arrQuiet) { arrQuiet = false; SceneMusic(false); }   // a failed landing that can't retry now: the level music comes back
		if (debug && why != bfWhy) Console.Printf("RSQMB miniboss fight waits: %s", why);
		bfWhy = why;
	}

	// IGNORE SPAWN RESTRICTIONS (owner 2026-11-06, rsqmb_bf_ignore, ON by default: CVARINFO.txt): a due Bossfight comes regardless of the guardrails on
	// WHEN and WHERE it may land: Too Early (the map's first rsqmb_bf_first s), Low Health (under rsqmb_bf_minhp), Near Exit
	// (within rsqmb_bf_exit of an exit line), Too Busy (more than rsqmb_bf_busy awake monsters after you) and No Room (the spot:
	// PlanArrival takes the first candidate spot in front of you without the room, sight and thrall-room tests when none passes
	// them). Left as they are: No Monsters (nothing to send), and Map Limit (rsqmb_bf_cap1) and Cooldown (rsqmb_bf_cooldown):
	// those limit HOW OFTEN one comes, not where or when it may spawn, and keep their own rows.
	static bool IgnoreRestrictions() { return (rsqmb_bf_ignore ? 1 : 0) != 0; }
	String Guard(PlayerPawn p, bool big = false)
	{
		int now = level.maptime;
		if (rosterCls.Size() == 0) return "No Boss: No Monsters";
		bool ign = IgnoreRestrictions();
		if (!ign && now < rsqmb_bf_first * TICRATE) return "No Boss: Too Early";
		if (!big && bfCount >= MapCap()) return "No Boss: Map Limit";   // (a Big Boss is never held by it: bigboss.zs)
		if (bfAny && now - bfLastTic < rsqmb_bf_cooldown * TICRATE) return "No Boss: Cooldown";
		if (ign)
		{
			if (debug) Console.Printf("RSQMB miniboss fight guardrails ignored (Ignore Spawn Restrictions): would have waited for: %s", Waits(p));
			return "";
		}
		if (p.health < rsqmb_bf_minhp) return "No Boss: Low Health";
		double ex = rsqmb_bf_exit;
		for (int i = 0; i < exX.Size(); i++)
		{
			double dx = exX[i] - p.pos.x, dy = exY[i] - p.pos.y;
			if (dx * dx + dy * dy < ex * ex) return "No Boss: Near Exit";
		}
		int busy = 0, lim = rsqmb_bf_busy;
		// (2026-12-22: from the kept list of the map's monsters, rank.zs DirMonsters, not from every thing in the blocks
		// round him; the same test)
		DirMonsters(level.maptime);
		for (int k = dirMon.Size() - 1; k >= 0; k--)
		{
			let a = dirMon[k];
			// (performance, 2026-11-27) only "more than lim" is asked: the scan stops once it is
			if (a && a.bISMONSTER && !a.bFRIENDLY && a.health > 0 && a.target == p && !a.bCORPSE && !a.bNOBLOCKMAP && a.Distance2D(p) < 1536 && ++busy > lim) break;
		}
		if (busy > lim) return "No Boss: Too Busy";
		return "";
	}
	// (for the debug log) which of the ignored guardrails would have held it: Too Early, Low Health, Near Exit, Too Busy
	String Waits(PlayerPawn p)
	{
		String w = "";
		if (level.maptime < rsqmb_bf_first * TICRATE) w = w .. " Too Early";
		if (p.health < rsqmb_bf_minhp) w = w .. " Low Health";
		double ex = rsqmb_bf_exit;
		for (int i = 0; i < exX.Size(); i++)
		{
			double dx = exX[i] - p.pos.x, dy = exY[i] - p.pos.y;
			if (dx * dx + dy * dy < ex * ex) { w = w .. " Near Exit"; break; }
		}
		int busy = 0;
		let bi = BlockThingsIterator.Create(p, 1536);
		while (bi.Next())
		{
			let a = bi.thing;
			if (a && a.bISMONSTER && !a.bFRIENDLY && a.health > 0 && a.target == p && !a.bCORPSE && a.Distance2D(p) < 1536) busy++;
		}
		if (busy > rsqmb_bf_busy) w = w .. " Too Busy";
		return w == "" ? " nothing" : w;
	}

	// WHAT SETS THE TIER: THE WORLD TIER ONLY (design/DOWN_LIVES_MINIBOSS_TIERS.md 4, owner 2026-11-16 01:2x, "World tier
	// only", "No cap"). The colours come from it (fight.zs ApplyFrom: the miniboss at world tier + 2, its thralls at + 1).
	// This 0..4 number only picks how strong a TYPE comes off the map's roster (PlanArrival) and is what the service's
	// "tier" answers (RSQ VisualRewards' pips, BD22 VR Reloaded's legendary weapon odds): the miniboss's ladder tier
	// (world + 2, at most White) in steps of three, 1-3 -> 0, 4-6 -> 1, 7-9 -> 2, 10-12 -> 3, 13 -> 4 (my reading: the
	// old 0..4 kept its job, now read off the world tier). Tier From (rsqmb_bf_tier_from: Gun Bonsai VR level, Score lives,
	// map score, wins) no longer sets anything; its cvars were cut 2026-11-16 (MB15).
	int Tier(PlayerPawn p, RSQMB_Meter m)
	{
		int w = WorldTierNow();
		int mbT = min(TOP_TIER, w + 2);
		int t = clamp((mbT - 1) / 3, 0, 4);
		if (debug) Console.Printf("RSQMB miniboss fight tier %d from the world tier %d (miniboss at %s, thralls at %s)", t, w,
			TierText(mbT), TierText(min(TOP_TIER, w + 1)));
		return t;
	}
	// RSQ Monsters' world tier (rsq_mon_worldtier, by name); 1 without it or with its ladder off
	static int WorldTierNow()
	{
		let wc = TuWorld();
		return wc ? clamp(wc.GetInt(), 1, 40) : 1;
	}

	// Who: the miniboss type by tier, the thralls weaker types.
	class<Actor> RosterAt(int i) { class<Actor> c = rosterCls[clamp(i, 0, rosterCls.Size() - 1)]; return c; }

	bool PlanArrival(PlayerPawn p, int tier, bool big = false)
	{
		arrMbK = 0;
		int n = rosterCls.Size();
		int bi = int(round((n - 1) * clamp(0.5 + 0.125 * tier, 0.0, 1.0)));
		if (tier < 4 && bi > 0 && random[rsqmbbf](0, 2) == 0) bi--;
		// RANK LEANS, NOT LOCKS (owner 2026-11-23, rank.zs): the pick centres from Rank (a middling type at Rank 0, near the
		// strongest at 100) with a wide random spread, so any type on the map can still come
		if (RankOn() && RankNow() >= 0)
		{
			double c = 0.3 + 0.65 * RankFrac() + (frandom[rsqmbbf](-1, 1) + frandom[rsqmbbf](-1, 1)) * 0.25;
			bi = int(round((n - 1) * clamp(c, 0.0, 1.0)));
			if (!MixOn(big) && debug) Console.Printf("RSQMB rank %.1f leans the Boss's type: roster %d of %d (center %.2f)", RankNow(), bi + 1, n, 0.3 + 0.65 * RankFrac());
		}
		// THREE TO FIVE THRALLS (owner 11-12 14:24: "thralls can spawn 3 - 5 so the MB has to absorb 3 - 5 powers plus its
		// own"): Thralls (rsqmb_thralls, 3) is the fewest; up to two more, by chance, a tier 3+ miniboss never the fewest.
		// ARRIVAL AROUND YOU (arrival2.zs ThrallWant, design/BOSS_REWORK.md 2): Thralls at tier 0 up to Thralls + 3 at tier 4
		int tbase = rsqmb_thralls;
		int want = ThrallWant(tier, big, tbase);
		// BOSSES FROM THE WHOLE ROSTER, MIXED ESCORTS (variety.zs, owner 2026-11-25): with RSQ Monsters, up to three picks
		// from every family, the map's own weighted up, Rank's lean kept; each with an escort of 2-3 families with different
		// jobs; a pick with no room gives way to the next. Without it (or a Big Boss): the map's own roster as before.
		bool mix = MixOn(big);
		Array<String> cand;
		// THE TUTORIAL'S OWN SQUAD (owner 2026-12-15 17:18: "training miniboss should be a imp with humanoid thralls, 2
		// lives"): in the Tutorial's map only, the Boss is the class named in rsqmb_force_boss and every thrall the class
		// in rsqmb_force_thrall (RSQ Controls sets both as you enter THE BOSS and clears them as you leave)
		String fbn = "", ftn = "";
		if (!big && level.MapName ~== "RSQCLASS")
		{
			let fbv = RSQMB_CvKeep.Find('rsqmb_force_boss'), ftv = RSQMB_CvKeep.Find('rsqmb_force_thrall');
			fbn = fbv ? fbv.GetString() : ""; ftn = ftv ? ftv.GetString() : "";
			class<Actor> fbc = fbn, ftc = ftn;
			if (!fbc || !ftc) { fbn = ""; ftn = ""; }
		}
		bool forced = fbn != "";
		if (forced) { mix = false; cand.Push(fbn); if (debug) Console.Printf("RSQMB the Tutorial's squad: Boss %s, thralls %s", fbn, ftn); }
		else if (mix) MixBosses(p, tier, cand);
		if (cand.Size() == 0) { mix = false; cand.Push(rosterCls[clamp(bi, 0, n - 1)]); }
		for (int ci = 0; ci < cand.Size(); ci++)
		{
			class<Actor> bc = cand[ci];
			if (!bc) continue;
			Array<String> tc;
			if (forced) { for (int i = 0; i < want; i++) tc.Push(ftn); }
			else if (mix) MixThralls(cand[ci], want, tier, tc);
			else
			{
				int lo = int(bi * max(0.0, 0.25 + 0.1 * tier));
				for (int i = 0; i < want; i++) tc.Push(rosterCls[bi > 0 ? random[rsqmbbf](min(lo, bi - 1), bi - 1) : 0]);
			}
			if (!forced) bc = ApplyFrom(bc, tc, p);   // RSQ Monsters > Bossfight: Miniboss From / Thralls From (fight.zs)
			if (!bc) continue;
			if (mix) MixLog(tc);
			// A BIG BOSS (bigboss.zs): the same thralls; the monster an EX-tier one of RSQ Monsters (without it: the map's
			// strongest type)
			if (big)
			{
				String ex = BigClass();
				class<Actor> xc = ex;
				if (!xc) xc = RosterAt(n - 1);
				if (xc) bc = xc;
			}
			if (PlanSpot(p, bc, tc))
			{
				if (mix) MixRemember(p, cand[ci]);
				return true;
			}
			if (debug && ci + 1 < cand.Size()) Console.Printf("RSQMB Boss pick: %s found no room; the next pick, %s", bc.GetClassName(), cand[ci + 1]);
		}
		return false;
	}

	// the spot for the Boss bc and its thralls tc (PlanArrival): fills arrX..arrCls, arrMbK, arrForce, arrProbe
	bool PlanSpot(PlayerPawn p, class<Actor> bc, Array<String> tc)
	{
		let pr = RSQMB_Probe(Actor.Spawn("RSQMB_Probe", p.pos));
		if (!pr) return false;
		double near = rsqmb_bf_near, far = max(near + 64, rsqmb_bf_far);
		// candidates: the map's monster start spots in front of you at that distance, then points along your view
		Array<double> cx, cy, cz;
		for (int i = 0; i < spX.Size(); i++)
		{
			Vector2 d = level.Vec2Diff(p.pos.xy, (spX[i], spY[i]));
			double l = d.Length();
			if (l < near || l > far || abs(Actor.DeltaAngle(p.angle, VectorAngle(d.x, d.y))) > 55) continue;
			cx.Push(spX[i]); cy.Push(spY[i]); cz.Push(spZ[i]);
		}
		static const double RAYS[] = { 0, -18, 18, -36, 36, -50, 50 };
		for (int r = 0; r < RAYS.Size(); r++)
		{
			FLineTraceData lt;
			double ang = p.angle + RAYS[r];
			p.LineTrace(ang, far + 64, 0, TRF_THRUACTORS, p.height * 0.5, data: lt);
			double reach = min(far, lt.Distance - 48);
			for (int k = 0; k < 3; k++)
			{
				double d = reach - k * (reach - near) / 3.0;
				if (d < near) break;
				Vector2 at = p.pos.xy + (cos(ang), sin(ang)) * d;
				cx.Push(at.x); cy.Push(at.y); cz.Push(p.pos.z);
			}
		}
		bool ok = false;
		int tries = 0, nc = cx.Size();
		int start = nc > 0 ? random[rsqmbbf](0, nc - 1) : 0;
		for (int j = 0; j < nc && tries < 24 && !ok; j++)
		{
			int i = (start + j) % nc;
			tries++;
			if (!FitsMb(pr, bc, cx[i], cy[i], cz[i])) continue;
			double bz = pr.pos.z;
			if (!p.CheckSight(pr, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			arrX.Clear(); arrY.Clear(); arrZ.Clear(); arrCls.Clear();
			arrX.Push(cx[i]); arrY.Push(cy[i]); arrZ.Push(bz); arrCls.Push(bc.GetClassName());
			arrMbK = fitMbK;
			double br = GetDefaultByType(bc).radius * fitMbK;
			double base = VectorAngle(p.pos.x - cx[i], p.pos.y - cy[i]);
			for (int t = 0; t < tc.Size(); t++)
			{
				class<Actor> c = tc[t];
				if (!c) continue;
				double tr = GetDefaultByType(c).radius;
				double r1 = br + tr + 16, r2 = r1 + tr * 2 + 24;
				for (int k = 0; k < 16; k++)
				{
					double ring = k < 8 ? r1 : r2;
					double a = base + 90 + (k % 8) * 45 + (k >= 8 ? 22.5 : 0);
					double x = cx[i] + cos(a) * ring, y = cy[i] + sin(a) * ring;
					bool clash = false;
					for (int q = 1; q < arrX.Size(); q++)
					{
						double dx = arrX[q] - x, dy = arrY[q] - y;
						class<Actor> qc = arrCls[q];
						double rr = tr + GetDefaultByType(qc).radius + 4;
						if (dx * dx + dy * dy < rr * rr) { clash = true; break; }
					}
					if (clash || !Fits(pr, c, x, y, bz) || abs(pr.pos.z - bz) > 48) continue;
					arrX.Push(x); arrY.Push(y); arrZ.Push(pr.pos.z); arrCls.Push(c.GetClassName());
					break;
				}
			}
			if (arrX.Size() - 1 >= ThrallNeed(tc.Size())) ok = true;   // (arrival2.zs: none needed beside it Around You)
		}
		// IGNORE SPAWN RESTRICTIONS (Guard above): no candidate passed the room, sight and thrall-room tests. In turn:
		//   1  the same candidates (in front, at the set distance) without the sight test, with as many thralls as fit (1+)
		//   2  anywhere: the map's monster start spots, nearest first (128+ units away), then rings round you (384, 256, 160),
		//      the miniboss and 1+ thralls still where they fit
		//   3  the first candidate of 1 or 2 untested: the miniboss and thralls set down there whether they fit or not (the
		//      landing then keeps them: arrForce)
		arrForce = false;
		if (!ok && IgnoreRestrictions())
		{
			ok = LooseSpot(pr, p, bc, tc, cx, cy, cz);
			Array<double> ax, ay, az;
			if (!ok)
			{
				Array<double> dd;
				for (int i = 0; i < spX.Size(); i++)
				{
					double l = level.Vec2Diff(p.pos.xy, (spX[i], spY[i])).Length();
					if (l < 128) continue;
					int at = 0;
					while (at < dd.Size() && dd[at] <= l) at++;
					dd.Insert(at, l); ax.Insert(at, spX[i]); ay.Insert(at, spY[i]); az.Insert(at, spZ[i]);
				}
				static const double RING[] = { 384, 256, 160 };
				for (int r = 0; r < RING.Size(); r++)
					for (int k = 0; k < 8; k++)
					{
						double ang = p.angle + k * 45;
						ax.Push(p.pos.x + cos(ang) * RING[r]); ay.Push(p.pos.y + sin(ang) * RING[r]); az.Push(p.pos.z);
					}
				ok = LooseSpot(pr, p, bc, tc, ax, ay, az);
			}
			if (!ok)
			{
				bool useA = cx.Size() == 0;
				int n2 = useA ? ax.Size() : cx.Size();
				if (n2 > 0)
				{
					double x0 = useA ? ax[0] : cx[0], y0 = useA ? ay[0] : cy[0], z0 = useA ? az[0] : cz[0];
					FitsMb(pr, bc, x0, y0, z0);
					double bz = pr.pos.z;
					arrX.Clear(); arrY.Clear(); arrZ.Clear(); arrCls.Clear();
					arrX.Push(x0); arrY.Push(y0); arrZ.Push(bz); arrCls.Push(bc.GetClassName());
					arrMbK = fitMbK;
					double br = GetDefaultByType(bc).radius * fitMbK;
					double base = VectorAngle(p.pos.x - x0, p.pos.y - y0);
					for (int t = 0; t < tc.Size(); t++)
					{
						class<Actor> c = tc[t];
						if (!c) continue;
						double tr = GetDefaultByType(c).radius;
						double ring = br + tr + 16 + (t >= 8 ? tr * 2 + 24 : 0);
						double a = base + 90 + (t % 8) * 45;
						double x = x0 + cos(a) * ring, y = y0 + sin(a) * ring;
						Fits(pr, c, x, y, bz);
						arrX.Push(x); arrY.Push(y); arrZ.Push(pr.pos.z); arrCls.Push(c.GetClassName());
					}
					ok = true;
					arrForce = true;
				}
			}
			if (debug) Console.Printf("RSQMB miniboss fight spot (Ignore Spawn Restrictions): %s", !ok ? "none at all" : arrForce ? "set down untested"
				: String.Format("%s at %.0f units with %d thralls, past the usual tests", arrCls[0], level.Vec2Diff(p.pos.xy, (arrX[0], arrY[0])).Length(), arrX.Size() - 1));
		}
		// ARRIVAL AROUND YOU (arrival2.zs RingPlan, design/BOSS_REWORK.md 2): the thralls in a ring round the player, at his
		// sides and behind; the spots found beside the Boss above are each one's last resort
		if (ok && !arrForce) RingPlan(pr, p, tc);
		if (ok)
		{
			pr.A_SetSize(4, 4, false);
			pr.SetOrigin((arrX[0], arrY[0], arrZ[0] + 32), false);
			arrProbe = pr;
		}
		else pr.Destroy();
		if (debug) Console.Printf("RSQMB miniboss fight spot: %s after %d of %d candidates (near %.0f far %.0f)%s", ok ? "found" : "none", tries, nc, near, far,
			ok ? String.Format(": %s at %.0f units with %d thralls", arrCls[0], level.Vec2Diff(p.pos.xy, (arrX[0], arrY[0])).Length(), arrX.Size() - 1) : "");
		return ok;
	}

	// THE CEILING CAP (owner 2026-11-17: "the boss is too big for the ceiling in many maps"): the miniboss's MB_SCALE (1.25x)
	// is capped so its scaled height h1 x k fits between the floor and the ceiling with MB_MARGIN units to spare; never under
	// 1.0x (where even that does not fit, the spot test below turns the spot down). Used at the spot test (FitsMb), at the
	// landing (Land) and through the fight (boss.zs FitCeiling).
	const MB_MARGIN = 4.0;
	static double CapScale(double h1, double room)
	{
		if (h1 <= 0) return MB_SCALE;
		return clamp((room - MB_MARGIN) / h1, 1.0, MB_SCALE);
	}
	// the miniboss's probe at the scale the room there allows (fitMbK): the room under the ceiling read at its 1.25x
	// footprint, then the usual test (Fits) at the capped size
	double fitMbK;
	bool FitsMb(Actor pr, class<Actor> cls, double x, double y, double zHint)
	{
		let def = GetDefaultByType(cls);
		pr.A_SetSize(def.radius * MB_SCALE, def.height, false);
		pr.SetOrigin((x, y, zHint + 8), false);
		fitMbK = CapScale(def.height, pr.ceilingz - pr.floorz);
		return Fits(pr, cls, x, y, zHint, fitMbK);
	}

	// The probe, the size of cls (x k: the miniboss stands at its capped scale, its hitbox too), on the floor at (x, y): room
	// under the ceiling (MB_MARGIN to spare), nothing in the way.
	static bool Fits(Actor pr, class<Actor> cls, double x, double y, double zHint, double k = 1.0)
	{
		let def = GetDefaultByType(cls);
		double r = def.radius * k, h = def.height * k;
		pr.A_SetSize(r, h, false);
		pr.SetOrigin((x, y, zHint + 8), false);
		double fz = pr.floorz;
		if (pr.ceilingz - fz < h + MB_MARGIN) return false;
		pr.SetOrigin((x, y, fz), false);
		return pr.TestMobjLocation();
	}

	// IGNORE SPAWN RESTRICTIONS' looser spot (PlanArrival): the first candidate where the miniboss fits and at least one
	// thrall fits round it; no sight test. Fills arrX..arrCls.
	bool LooseSpot(Actor pr, PlayerPawn p, class<Actor> bc, Array<String> tc, Array<double> cx, Array<double> cy, Array<double> cz)
	{
		for (int i = 0; i < cx.Size() && i < 48; i++)
		{
			if (!FitsMb(pr, bc, cx[i], cy[i], cz[i])) continue;
			double bz = pr.pos.z;
			arrX.Clear(); arrY.Clear(); arrZ.Clear(); arrCls.Clear();
			arrX.Push(cx[i]); arrY.Push(cy[i]); arrZ.Push(bz); arrCls.Push(bc.GetClassName());
			arrMbK = fitMbK;
			double br = GetDefaultByType(bc).radius * fitMbK;
			double base = VectorAngle(p.pos.x - cx[i], p.pos.y - cy[i]);
			for (int t = 0; t < tc.Size(); t++)
			{
				class<Actor> c = tc[t];
				if (!c) continue;
				double tr = GetDefaultByType(c).radius;
				double r1 = br + tr + 16, r2 = r1 + tr * 2 + 24;
				for (int k = 0; k < 16; k++)
				{
					double ring = k < 8 ? r1 : r2;
					double a = base + 90 + (k % 8) * 45 + (k >= 8 ? 22.5 : 0);
					double x = cx[i] + cos(a) * ring, y = cy[i] + sin(a) * ring;
					bool clash = false;
					for (int q = 1; q < arrX.Size(); q++)
					{
						double dx = arrX[q] - x, dy = arrY[q] - y;
						class<Actor> qc = arrCls[q];
						double rr = tr + GetDefaultByType(qc).radius + 4;
						if (dx * dx + dy * dy < rr * rr) { clash = true; break; }
					}
					if (clash || !Fits(pr, c, x, y, bz) || abs(pr.pos.z - bz) > 48) continue;
					arrX.Push(x); arrY.Push(y); arrZ.Push(pr.pos.z); arrCls.Push(c.GetClassName());
					break;
				}
			}
			if (arrX.Size() - 1 >= min(1, ThrallNeed(tc.Size()))) return true;   // (arrival2.zs: none needed Around You)
		}
		return false;
	}

	// ---- the arrival ----------------------------------------------------------------------------------------------------
	// THE ARRIVAL, STAGGERED (owner + Claude 2026-11-09 10:50-11:20, design/MINIBOSS_REWORK.md "The arrival, the HUD and the
	// beams"): the world and the player slow (RSQ SlowMo "start.bossfight", Landing Slow Motion, 4 s by default, at most 5: all
	// of it inside the one slow window); the thralls land one at a time THRALL_STEP tics apart, each on an arrival beam with its
	// sound (RSQVR_Service "beam"); then the miniboss's entrance from MB_AT; the beam set is picked at random per Bossfight
	// (owner 11:20): V1 thralls + V3 miniboss, or V2 thralls + V4 miniboss, each beam in that monster's ladder colour.
	// VisualRewards hides each monster until its beam's reveal tic; until then it is HELD here (Hold: dormant, its state
	// frozen: it neither moves, targets nor takes damage). RSQ SlowMo's edge arrows (RSQSM_Service "arrow.add") point to each
	// one while it is out of view, cleared ARROW_HOLD tics after its reveal. The miniboss's reveal sends RSQ Glow In The Dark's
	// arrival wave in its colour from where it lands. When all have landed: the bind (shield, lives, colour, powers: Bind).
	// Without VisualRewards (or its beams off: "beam" answers 0) a monster lands in the original Minibosses! teleport fog
	// (FxLand) with Doom's teleport sound and is revealed at once; without SlowMo no arrows and no slow.
	const MB_SCALE = 1.25;       // the miniboss: 1.25x (owner 07:28), its hitbox too (owner 08:57); capped under the ceiling (CapScale)
	const MB_SPEED = 1.25;       // ... and x1.25 speed, with MISSILEEVENMORE's attack chance (owner 08:57: "extra aggressive and fast")
	const MB_MISSILE = 0.125;    // MissileChanceMult: what MISSILEEVENMORE sets (MISSILEMORE 0.5)
	const TH_SCALE = 1.15;       // a thrall: DOWN's boost (SlowMo down.zs MARK_SCALE "slightly larger"), drawn only
	const THRALL_STEP = 10;      // tics between thralls (~0.3 s)
	const MB_AT = 46;            // the miniboss's entrance from ~1.3 s (or a step after the last thrall)
	const ARROW_HOLD = 18;       // its arrow stays this long after its reveal (~0.5 s)
	const HOLD_CAP = 210;        // the longest a beam may hold a monster hidden (6 s): past it, it is revealed anyway
	const CHAMP_AT = 4;          // tics after its spawn: Champions has rolled on it (it dresses within 3)

	void StartArrival(PlayerPawn p, RSQMB_Meter m, int tier, bool big = false)
	{
		ChampForce(true);
		arrPhase = 1;
		arrBig = big;
		arrTic = level.maptime;
		arrEnd = arrTic + ARRIVE_TOTAL;   // the fight starts here; the LED counts down to it from the bar's first tic
		arrPn = p.PlayerNumber();
		arrTier = tier;
		arrMon.Clear(); arrAt.Clear(); arrState.Clear(); arrReveal.Clear(); arrCol.Clear(); arrTics.Clear(); arrBorn.Clear(); arrOwnInv.Clear(); arrTries.Clear(); arrKind.Clear();
		int nth = arrX.Size() - 1;
		for (int i = 0; i < arrX.Size(); i++)
		{
			arrMon.Push(null);
			arrAt.Push(CHAMP_LEAD + (i == 0 ? max(MB_AT, nth * THRALL_STEP) : (i - 1) * THRALL_STEP));
			arrState.Push(0); arrReveal.Push(0); arrCol.Push(0); arrTics.Push(1); arrBorn.Push(0); arrTries.Push(0); arrKind.Push("");
		}
		// ARRIVAL AROUND YOU (arrival2.zs ArrTimes): each thrall marked, then landed, 0.5-1 s apart; the Boss after them, its
		// landing a short invulnerable one; the LED counts to the end of that
		arrAround = AroundYouOn();
		if (arrAround) { ArrTimes(nth); arrEnd = arrTic + arrAt[0] + 30 + BossInvTics(); }
		// THE BIG BOSS ARRIVAL CARD (bigcard.zs): its landing waits the card's length, the slow and the dark stretched over it
		int cardAdd = 0;
		if (big && !arrQuiet)
		{
			class<Actor> cc = arrCls[0];
			let ms0 = MnService();
			int ct0 = ms0 ? ms0.GetInt("class.tier", arrCls[0]) : 0;
			cardAdd = CardPlan(cc, ct0 > 0 ? ct0 : min(TOP_TIER, WorldTierNow() + 2));
			if (cardAdd > 0) { arrAt[0] += cardAdd; arrEnd += cardAdd; }
		}
		arrBeamSet = random[rsqmbbf](0, 1);
		bfWhy = "";
		// a retry after a failed landing is quiet (owner 11-10): the slow motion, the dark and the music came with the first try
		bool quiet = arrQuiet;
		if (!quiet) SceneMusic(true);   // the Bossfight scene: the owner's track crossfades in (RSQ VisualRewards, by name)
		// the landing in slow motion: RSQ SlowMo's "start.bossfight" (by name; owner 2026-11-09: the countdown bar always shows
		// during a game slow). A game slow: SlowMo shows its countdown bar and the BOSSFIGHT line (Adrenaline on or off), under
		// its Triggers page's "Miniboss" switch, and it neither waits out nor starts SlowMo's shared cooldown, so the thrall
		// windows that follow still get their slow motion (an rsm_pulse here made them wait 25 s: rig 11-05). An older SlowMo
		// answers -1 to that request: then the deliberate "start" as before (no bar with Adrenaline on). 4 s by default (the
		// staggered landing fits inside it), at most 5.
		if (!svcChecked) FindServices();
		// (Around You: the stage turn, about 3 s, rsqmb_arr_stage: owner 2026-11-22 23:2x, design/BOSS_REWORK.md 7)
		int slowMs = int(clamp(arrAround ? StageSecs() : rsqmb_bf_slow, 0.0, 5.0) * 1000) + cardAdd * 1000 / TICRATE;
		// owner 2026-11-09: "we go to darkdoomz blackest setting and our slowest slomo so the player can find the miniboss":
		// Landing At Slowest asks SlowMo for its slowest (0.05); Landing In The Dark asks RSQ Glow In The Dark to hold DarkDoomZ
		// at DarkDoom Black for the landing ("event.dark", by name; GITD then breathes the miniboss's colour for the fight)
		// 2026-12-12 code read: GITD holds DarkDoom Lite now, not Black (comfort fix: the landing dims, never goes black; react.zs DropDark)
		double landDepth = (rsqmb_bf_slowest ? 1 : 0) ? 0.05 : depthPct / 100.0;
		if (!quiet && smSvc && slowMs > 0 && smSvc.GetInt("start.bossfight", "bossfight", slowMs, landDepth) < 0)
			smSvc.GetInt("start", "bossfight", slowMs, landDepth);
		let gd = GdService();
		double darkS = arrAround ? max(1.0, slowMs / 1000.0) + 0.25 : max(3.0, slowMs / 1000.0) + 0.5;
		if (!quiet && gd && (rsqmb_bf_dark ? 1 : 0)) gd.GetInt("event.dark", "", 0, darkS);
		if (debug) Console.Printf("RSQMB %s FIGHT ARRIVING: tier %d, %s + %d thralls, beams %s, SlowMo %s, VisualRewards %s", big ? "BIG BOSS" : "MINIBOSS", tier, arrCls[0], nth,
			"V1-V3 thralls (each at random) + V4 miniboss", smSvc ? "asked" : "absent", VrService() ? "asked" : "absent");
		// THE BOSS INCOMING! BANNER (design/BANNERS_AND_HUD.md 9, owner 2026-11-16 03:06; the contract: "Banner service
		// contract"): once per fight (not on a quiet retry), to the player who called it. The name: bossbar.zs BossNameOfClass
		// (the clean name, the bar's own rule); tier = the miniboss's ladder tier (world
		// + 2, at most 13); clock = the seconds the LED counts down to the fight
		class<Actor> bnc = arrCls[0];
		// (a Big Boss: BIGBOSSINCOMING, BIG BOSS INCOMING!; its tier chip the EX monster's own ladder colour when RSQ Monsters
		// knows it, else world + 2 as a Boss's)
		int bnTier = min(TOP_TIER, WorldTierNow() + 2);
		if (big) { let ms = MnService(); int ct = ms ? ms.GetInt("class.tier", arrCls[0]) : 0; if (ct > 0) bnTier = ct; }
		// (no thralls, a Big Boss alone: no thralls chip)
		String thrChip = nth > 0 ? String.Format("|thralls:%d", nth) : "";
		if (!quiet) Banner(String.Format("%sBOSSINCOMING|name:%s|tier:%d%s|clock:%d", big ? "BIG" : "", BossNameOfClass(bnc), bnTier, thrChip,
			(arrEnd - level.maptime + TICRATE - 1) / TICRATE), p);
	}

	// GRAVES RISE (owner 2026-11-06, rsqmb_bf_graves, off): with Legion of Bones and RSQ Graveyards loaded, a Bossfight calling
	// in wakes the tombstones, in the whole map or within rsqmb_bf_graves_radius (rsqmb_bf_graves_mode) of the fight's spawn
	// (1): they raise Legion of Bones undead, Graveyard's way (gy_RSQService "bones.graves", by name; Graveyard needs LoB and
	// answers 0 without it). WHEN: the moment the Bossfight lands (its fog is over and its miniboss and thralls stand): a riser
	// on a stone by the landing spot during the fog could block the miniboss's landing (rig 11-06: "failed to land", and the
	// next try woke the graves a second time), so they wake once, when it has landed. HOW MANY (owner 11-10, Graves Rise
	// Mode): one undead a tombstone, or one for each thrall a tombstone, over the whole map or within the radius; no cap. WHICH: each thrall type's own undead (Graveyard maps the type, the
	// Bones Bridge's table), in turn; Skull Zombies when none maps.
	transient Service graveSvc;
	transient bool graveChecked;
	Service GySvc()
	{
		if (!graveChecked)
		{
			graveChecked = true;
			let it = RSQMB_Lookup.Find("gy_RSQService");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'gy_RSQService') { graveSvc = s; break; }
		}
		return graveSvc;
	}

	void Graves(int tier, Actor spot, int thralls)
	{
		if (!(rsqmb_bf_graves ? 1 : 0) || !spot || arrCls.Size() < 1) return;
		let g = GySvc();
		if (!g) { if (debug) Console.Printf("RSQMB graves: RSQ Graveyards not loaded"); return; }
		// WHETHER (owner 2026-11-27: "i need these rising graves to be random, i don't need to know. i just need it to be not all
		// the time"): Graves Rise Chance (rsqmb_bf_graves_chance, 30%), rolled once at each landing; a fight that loses wakes no
		// grave, with no word or sign of it
		int gch = clamp(rsqmb_bf_graves_chance, 0, 100);
		if (gch < 100 && (gch <= 0 || random[rsqmbbf](0, 99) >= gch))
		{
			if (debug) Console.Printf("RSQMB graves: the graves stay shut this fight (Graves Rise Chance %d%%)", gch);
			return;
		}
		// owner 11-10: four modes. One Per Stone: every tombstone in range raises one. Thralls Per Stone: every tombstone in range
		// raises one undead for each thrall the fight came with (five thralls: five a stone). Range: the whole map or the radius.
		int mode = clamp(rsqmb_bf_graves_mode, 0, 3);
		int perStone = mode >= 2 ? clamp(thralls, 1, 32) : 1;
		String cls = "";
		for (int i = 1; i < arrCls.Size(); i++) cls = cls .. (i > 1 ? "," : "") .. arrCls[i];
		double radius = (mode == 1 || mode == 3) ? max(64.0, rsqmb_bf_graves_radius) : 0;
		int n = g.GetInt("bones.graves", cls, arrPn * 1000 + perStone, radius, spot);
		if (debug) Console.Printf("RSQMB graves: %d thralls, tier %d, %d a stone (%s of the spawn at %.0f %.0f), %d rising", thralls, tier, perStone,
			radius > 0 ? String.Format("within %.0f", radius) : "whole map", spot.pos.x, spot.pos.y, n);
	}

	// THE STONES BEAT WITH THE GLOW (owner 2026-11-06): each heartbeat of the ready meter is sent to RSQ Graveyards too
	// (gy_RSQService "stones.pulse", by name): every tombstone's candle beats with the map's glow.
	void HeartBeat(int col, double secs)
	{
		Glow(col, secs);
		let g = GySvc();
		if (g) g.GetInt("stones.pulse", "", col, secs);
	}

	// ---- the arrival, tic by tic ------------------------------------------------------------------------------------------
	// arrState per monster: 0 not yet landed, 1 landed and held (hidden by its beam), 2 revealed, 3 did not land
	void ArrivalStep()
	{
		int now = level.maptime;
		int age = now - arrTic;
		let p = players[arrPn].mo;
		bool allIn = true;
		int lastBorn = 0, lastReveal = 0;
		for (int i = 0; i < arrX.Size(); i++)
		{
			if (arrState[i] == 0)
			{
				if (arrAround) MarkStep(i, age, p);     // its spot marked first (arrival2.zs)
				if (age >= arrAt[i]) Land(i, p);
				else { allIn = false; continue; }
			}
			let a = arrMon[i];
			if (arrState[i] == 1)
			{
				if (!a || a.health <= 0) { arrState[i] = 3; continue; }
				if (now - arrBorn[i] == CHAMP_AT && i > 0 && RerollThrall(i, age)) { allIn = false; continue; }
				// RISEN BEFORE IT IS SEEN (waves.zs PreRise): from CHAMP_AT each one rises, hidden, and its beam waits for it. The
				// miniboss is made legendary here too, not at the bind (MbLegendEarly), so it lands as risen as its thralls.
				int ag = now - arrBorn[i];
				if (ag == CHAMP_AT) { ChampionFallback(a); if (i == 0) MbLegendEarly(a); }
				if (ag >= CHAMP_AT && arrReveal[i] - now > 5000)
				{
					bool timeUp = ag >= CHAMP_AT + RISE_MAX;
					PreRise(a);
					bool tokWait = i == 0 && arrMbEarly && a.CountInv("LDLegendaryMonsterToken") <= 0;
					if (timeUp || (!tokWait && PreRisen(a))) { PreRisen(a, true); BeamNow(i); }
				}
				if (now >= arrReveal[i]) Reveal(i, p);
				else allIn = false;
			}
			if (arrState[i] == 2 && a && now == arrReveal[i] + ARROW_HOLD) ArrowClear(a);
			if (arrState[i] == 2 && now - arrBorn[i] == CHAMP_AT) ChampionFallback(a);
			if (arrState[i] != 3) { lastBorn = max(lastBorn, arrBorn[i]); lastReveal = max(lastReveal, arrReveal[i]); }
		}
		// the miniboss did not land: whoever came stays a plain monster; the meter stays full and it tries again
		if (arrState[0] == 3) { ArrivalFailed("the miniboss did not land"); return; }
		// bound when all have landed, Champions has dressed the last (BIND_TICS) and the last arrow is cleared (ARROW_HOLD)
		if (!allIn || now - lastBorn < BIND_TICS || now < lastReveal + ARROW_HOLD) return;
		arrPhase = 0;
		ChampForce(false);
		arrQuiet = false;
		if (arrProbe) { arrProbe.Destroy(); arrProbe = null; }
		Actor mb = arrMon[0];
		Array<Actor> th;
		for (int i = 1; i < arrMon.Size(); i++) if (arrState[i] == 2 && arrMon[i] && arrMon[i].health > 0) th.Push(arrMon[i]);
		// (Around You: thralls killed before the Boss landed are bound dead, BindDead; none at all is not a failed landing. No
		// thralls planned, as a Big Boss: none needed)
		bool needTh = !arrAround && arrX.Size() > 1;
		if (!mb || mb.health <= 0 || (needTh && th.Size() == 0)) { arrPhase = 1; ArrivalFailed(String.Format("miniboss %s, thralls %d", mb ? "ok" : "none", th.Size())); return; }
		Bind(mb, th);
		let b = bosses[bosses.Size() - 1];
		if (arrAround) BindDead(b);
		b.called = true;
		b.tier = arrTier;
		// A BIG BOSS (bigboss.zs): the service's "tier" at the top (4: RSQ VisualRewards' pips, BD22 VR's odds), not on the
		// Boss's Map Limit; the Big Boss bar empties now (the fight has started), the Boss meter keeps what it holds
		b.big = arrBig;
		if (arrBig) b.tier = 4;
		// THE BIG BOSS FIX (bigfix.zs, design/BOSS_REWORK.md 9 item 2): its first life's health by time to kill
		if (arrBig) BigBind(b);
		else BossBind(b);       // bigfix.zs: a Boss's life by time to kill too (owner 2026-11-23: "make miniboss fights tougher")
		// AROUND YOU (arrival2.zs): only the Boss keeps a short invulnerable landing (rsqmb_arr_bossinv); its thralls already fight
		if (arrAround) { arrEnd = level.maptime + BossInvTics(); b.ChargeStart(arrEnd - level.maptime, true); }
		else
		{
			arrEnd = max(arrEnd, level.maptime + 35);
			b.ChargeStart(arrEnd - level.maptime);   // to the end of the five seconds: nobody acts, nobody is hurt, the bar charges (boss.zs, bossbar.zs)
		}
		Graves(arrTier, mb, th.Size());
		bfBoss = b;
		// the Tutorial's fights are not counted against Per Map Cap (owner 2026-12-15 18:01: "i can't do the tutorial boss
		// fight now because one per level and i did one already"): its BOSS room can be played again and again
		if (!arrBig && !(level.MapName ~== "RSQCLASS")) bfCount++;
		bfAny = true;
		bfLastTic = level.maptime;
		let m = MeterOf(p);
		if (m && arrBig) ExEmpty(m);
		else if (m) { m.fill = 0; m.ready = false; m.called = false; m.force = false; }
		if (debug && arrBig) Console.Printf("RSQMB BIG BOSS FIGHT bound t%d: %s; the Big Boss bar empties", level.maptime, mb.GetClassName());
		arrBig = false;
		b.mbK = arrMbK > 0 ? arrMbK : MB_SCALE;   // the scale it landed at (the ceiling cap: Land)
		// its thralls stand: the room's glow goes cold grey, the words go up (fight.zs RoomGlow, WordsStep)
		b.wordState = -9;
		b.glowSent = -1;
		if (debug) Console.Printf("RSQMB MINIBOSS FIGHT LANDED: boss %d %s hp %d, %d thralls (it takes x%.2f), scale x%.2f, lives %d, map count %d", b.idx, mb.GetClassName(), mb.health,
			th.Size(), b.ThrallFactor(), b.mbK, b.lives, bfCount);
	}

	// BOSSES SWITCHED OFF MID-LANDING OR MID-FIGHT (MB4, 2026-11-16): the landing is called off and a fight on is ended, with no
	// win and no loss (no tier change, no banner, no kiosk, no Score row). Every monster that has landed or is being fought is
	// let go as a plain monster where it stands: awake, seen, its own DORMANT / INVULNERABLE back, no longer the fight's
	// (RSQMB_Called taken, so it fills the meter and drops its gun as any monster); the boost it landed with stays. Champions'
	// own Override Chance is put back, the arrows and words cleared, the scene music ends. The meter keeps
	// what it holds, uncalled (switched back on, it waits or comes by itself as a full meter does).
	void BfSwitchedOff()
	{
		int freed = 0;
		if (arrPhase)
		{
			for (int i = 0; i < arrMon.Size(); i++)
			{
				let a = arrMon[i];
				if (!a) continue;
				ArrowClear(a);
				WordClear("TARGET!", a);
				if (i < arrState.Size() && arrState[i] == 2 && i < arrOwnInv.Size()) a.bINVULNERABLE = arrOwnInv[i];
				a.bDORMANT = false;
				a.bInvisible = false;
				a.TakeInventory("RSQMB_Called", 1);
				if (a.health > 0) { Wake(a); freed++; }
			}
			arrMon.Clear(); arrState.Clear();
			arrPhase = 0;
			arrBig = false;
			arrQuiet = false;
			if (arrProbe) { arrProbe.Destroy(); arrProbe = null; }
			ChampForce(false);
		}
		for (int i = 0; i < bosses.Size(); i++)
		{
			let b = bosses[i];
			if (!b || b.done) continue;
			Array<Actor> who;
			who.Push(b.mb);
			for (int k = 0; k < b.thr.Size(); k++) who.Push(b.thr[k]);
			b.Finish(true);           // the links go, its own flags and BUDDHA back, the thralls free (boss.zs)
			if (b.mb) b.mb.TakeInventory("RSQMB_Ward", 1);   // no longer a Boss to anyone ("wasboss", Boss Kill Rewards)
			for (int k = 0; k < who.Size(); k++)
			{
				let a = who[k];
				if (!a) continue;
				ArrowClear(a);
				WordClear("TARGET!", a);
				a.TakeInventory("RSQMB_Called", 1);
				if (a.health > 0) freed++;
			}
		}
		bfBoss = null;
		bfLastTic = level.maptime;
		SceneMusic(false);
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let m = MeterOf(players[pn].mo);
			if (m) { m.called = false; m.force = false; m.exCalled = false; m.exForce = false; }
		}
		if (debug) Console.Printf("RSQMB t%d: Bosses switched off: the landing / fight called off, %d monster(s) let go as plain monsters, Champions' own Override Chance back (%d)",
			level.maptime, freed, champion_OverrideChance);
	}

	void ArrivalFailed(String why)
	{
		if (debug) Console.Printf("RSQMB miniboss fight failed to land (%s): tries again", why);
		// (rig 11-09) whoever already came is taken back out, uncounted: left behind, each failed try piled boosted
		// legendary champions on the map and the next try's arrival overlapped them
		for (int i = 0; i < arrMon.Size(); i++)
		{
			let a = arrMon[i];
			arrMon[i] = null;
			if (!a) continue;
			ArrowClear(a);
			a.ClearCounters();
			a.Destroy();
		}
		arrPhase = 0;
		ChampForce(false);
		if (arrProbe) { arrProbe.Destroy(); arrProbe = null; }
		arrQuiet = true;     // the retry keeps the music on and plays no effects again; a retry the guardrails stop ends the scene (TryArrive)
	}

	// THE BOSSFIGHT SCENE (owner 2026-11-09: "the music change to my selection for a miniboss fight ... when the fight is over
	// the regular music crossfades back in where it left off"). RSQ VisualRewards owns the scenes (scenes.zs); without it,
	// nothing changes.
	const SCENE_PRIO = 50;
	void SceneMusic(bool on)
	{
		let vr = VrService();
		if (!vr) return;
		if (on && (rsqmb_bf_music ? 1 : 0)) vr.GetInt("scene.push", "bossfight", SCENE_PRIO, 0, null, 'rsqvr/music/boss1');
		else if (!on) vr.GetInt("scene.pop", "bossfight");
	}

	// ONE LANDS: spawned where PlanArrival found room, boosted (SlowMo DOWN's boost: Champions, LegenDoom, its light,
	// full-bright, larger, +50% health without LegenDoom), the miniboss 1.25x with its hitbox (capped under the ceiling) and faster and keener to shoot,
	// held, its beam (or the old fog), its arrow
	void Land(int i, Actor p)
	{
		class<Actor> c = arrCls[i];
		// A REAL CHAMPION (owner 2026-11-12 15:39: "why are your screenshots showing no champions or legendaries at all"): a
		// thrall is made legendary by LegenDoom's own guaranteed pickup in Boost, the tic it spawns; with Champions'
		// "Legendoom Compatibility" on (the owner's Boosted / Dormant Legendary Champions), Champions makes every LegenDoom
		// legendary a Champion of its own colour (its champion_LDoomDelayer), with its look and its powers. A colour token
		// handed over by this mod (ChampionFallback) is only the last resort: a name without the look.
		Actor a = c ? Actor.Spawn(c, (arrX[i], arrY[i], arrZ[i]), ALLOW_REPLACE) : null;
		// THE MINIBOSS 1.25x, CAPPED UNDER THE CEILING where it lands (CapScale; owner 2026-11-17), never more than its spot
		// was tested at (arrMbK)
		if (a && i == 0)
		{
			double mk = CapScale(a.height, a.ceilingz - a.floorz);
			if (arrMbK > 0) mk = min(mk, arrMbK);
			arrMbK = mk;
			a.A_SetScale(a.Scale.X * mk, a.Scale.Y * mk);
			a.A_SetSize(a.radius * mk, a.height * mk, false);
		}
		// (rig 11-09) its own thralls land first and walk; one may have stepped into the miniboss's spot: move it aside
		for (int tries = 0; a && i == 0 && tries < 4 && !a.TestMobjLocation(); tries++)
		{
			let bk = a.BlockingMobj;
			if (!bk || arrMon.Find(bk) == arrMon.Size()) break;
			Vector2 d = bk.pos.xy - a.pos.xy;
			if (d.Length() < 1) d = (1, 0);
			Vector3 old = bk.pos;
			// (rig 11-10) clear of the miniboss's BOX: actors collide as axis-aligned squares, so along a diagonal the
			// radii's sum + 8 still overlapped it, and the one spot straight out was often another thrall's: most first
			// landings on rig02 failed and re-landed. Now the eight directions round it, nearest the thrall's own first.
			double ang0 = atan2(d.y, d.x);
			bool moved = false;
			for (int k = 0; k < 8 && !moved; k++)
			{
				double ang = ang0 + ((k + 1) / 2) * 45.0 * ((k % 2) ? 1 : -1);
				Vector2 u = (cos(ang), sin(ang));
				double push = (a.radius + bk.radius + 8) / max(abs(u.x), abs(u.y));
				bk.SetOrigin((a.pos.xy + u * push, bk.pos.z), false);
				moved = bk.TestMobjLocation();
			}
			if (!moved)
			{
				if (debug) Console.Printf("RSQMB arrival: thrall %s could not be moved aside (%s)", bk.GetClassName(),
					bk.BlockingMobj ? String.Format("%s", bk.BlockingMobj.GetClassName()) : (bk.BlockingLine ? "a wall" : "the floor or ceiling"));
				bk.SetOrigin(old, false);
				break;
			}
			if (debug) Console.Printf("RSQMB arrival: thrall %s moved aside for the miniboss", bk.GetClassName());
		}
		// A THRALL THAT DOES NOT FIT tries the spots round its own before it gives up (owner 14:24: 3 to 5 thralls; rig run
		// champ1: one was blocked by a map monster and the encounter bound with 2)
		if (a && i > 0 && !arrForce && !a.TestMobjLocation())
		{
			Vector3 at0 = a.pos;
			bool fit = false;
			for (int ring = 1; ring <= 3 && !fit; ring++)
				for (int k = 0; k < 8 && !fit; k++)
				{
					double ang = k * 45.0;
					Vector2 off = (cos(ang), sin(ang)) * (a.radius * 2.0 + 8) * ring;
					Vector3 np = (at0.xy + off, at0.z);
					if (!level.IsPointInLevel(np)) continue;
					a.SetOrigin(np, false);
					if (a.TestMobjLocation() && a.CheckSight(arrMon[0] ? arrMon[0] : (p ? Actor(p) : a), SF_IGNOREVISIBILITY)) fit = true;
				}
			if (!fit) a.SetOrigin(at0, false);
			else if (debug) Console.Printf("RSQMB arrival: thrall %d moved to a free spot next to its own", i);
		}
		if (a && !arrForce && !a.TestMobjLocation())
		{
			if (debug) Console.Printf("RSQMB arrival: %s %d blocked by %s (r %.0f h %.0f at %.0f %.0f %.0f)", i ? "thrall" : "miniboss", i,
				a.BlockingMobj ? a.BlockingMobj.GetClassName() : (a.BlockingLine ? 'a wall' : 'the floor or ceiling'), a.radius, a.height, a.pos.x, a.pos.y, a.pos.z);
			a.ClearCounters(); a.Destroy(); a = null;
		}
		arrMon[i] = a;
		arrBorn[i] = level.maptime;
		if (!a) { arrState[i] = 3; if (debug) Console.Printf("RSQMB arrival: %s %d did not fit", i ? "thrall" : "miniboss", i); return; }
		arrState[i] = 1;
		if (p) a.angle = a.AngleTo(p);
		a.GiveInventoryType("RSQMB_Called");
		int col = ColourOf(a, bosses.Size());
		arrCol[i] = col;
		Boost(a, i == 0, col);
		Hold(i, a);
		// THE MINIBOSS ALWAYS ON V4, EACH THRALL ON V1, V2 OR V3 AT RANDOM (owner 2026-11-12 16:53)
		arrKind[i] = i == 0 ? "v4" : String.Format("v%d", random[rsqmbbf](1, 3));
		// THE BEAM WAITS FOR ITS CHAMPION COLOUR (owner 17:58: the beams and the bars in the same colour): Champions dresses
		// it a few tics after it spawns, so it is hidden (bInvisible) until CHAMP_AT, and its beam is asked for then, in
		// that colour (BeamNow). The beam then hides it itself and shows it at its reveal.
		a.bInvisible = true;
		arrReveal[i] = level.maptime + 9999;
		if (debug) Console.Printf("RSQMB arrival: %s %d %s lands, hidden until Champions has dressed it", i ? "thrall" : "miniboss", i, a.GetClassName());
	}

	// THE MINIBOSS LEGENDARY AS IT LANDS (owner 2026-12-16 10:11: "minibosses spawn with their thralls not already boosted
	// legendaries"): it was given its legendary at the bind (handler.zs Inherit), some 20 tics after it was seen. Now, when a
	// thrall that landed is legendary (Inherit's own condition) and LegenDoom's own health for it stands (its normal factor
	// at least its boss factor, the default; else Inherit's Best Health has to scale it first, and it stays for the bind),
	// it gets LegenDoom's guaranteed pickup here, hidden, and rises before its beam (ArrivalStep). Inherit sees the token
	// and only keeps the books.
	bool arrMbEarly;
	void MbLegendEarly(Actor a)
	{
		arrMbEarly = false;
		if (!a || !Loaded("LDLegendaryMonsterPickupGuaranteed") || !(rsqmb_inherit ? 1 : 0) || Has(a, "LDLegendaryMonsterToken")) return;
		if (CI('LD_legendarymonsters', 1) == 0) return;
		bool any = false;
		for (int k = 1; k < arrMon.Size(); k++) if (arrMon[k] && arrMon[k].CountInv("LDLegendaryMonsterToken") > 0) { any = true; break; }
		if (!any) return;
		int nm = CI('LD_legendaryhealth', 300) / 100, bm = CI('LD_legendaryhealthboss', 200) / 100;
		if ((rsqmb_boss_ldhealth ? 1 : 0) != 0 && bm > nm) return;
		Give(a, "LDLegendaryMonsterPickupGuaranteed");
		arrMbEarly = true;
		if (debug) Console.Printf("RSQMB arrival: the miniboss %s made legendary as it lands", a.GetClassName());
	}

	// its beam (VisualRewards hides it until its reveal) or the original's teleport fog, in its Champion colour
	void BeamNow(int i)
	{
		let a = arrMon[i];
		if (!a) return;
		int ci = ChampIconOf(a);
		if (ci >= 0) arrCol[i] = ChampRGB(ci);
		int col = arrCol[i];
		a.bInvisible = false;
		let vr = VrService();
		String kind = arrKind[i];
		// nameArg role (contract addition 2026-11-09): sent, but VisualRewards ignores it now (each beam has its own sound)
		Name role = i == 0 ? 'miniboss' : 'thrall';
		int r = vr ? vr.GetInt("beam", kind, col, 1.0, a, role) : 0;
		if (r > 0) arrReveal[i] = level.maptime + min(r, HOLD_CAP);
		else
		{
			arrReveal[i] = level.maptime;
			FxLand(i);
			a.A_StartSound("misc/teleport", CHAN_AUTO, 0, 1.0, 0.4);
		}
		ArrowAdd(a, col, i == 0 ? 1.5 : 1.0);
		if (debug) Console.Printf("RSQMB arrival: %s %d %s lands (color %06X, %s, tier %d), %s", i ? "thrall" : "miniboss", i, a.GetClassName(), col,
			ci >= 0 ? "its Champion color" : "not a Champion", TierOfMon(a),
			r > 0 ? String.Format("beam %s, revealed in %d tics", kind, arrReveal[i] - level.maptime) : "teleport fog (no beam)");
	}

	// THE MINIBOSS'S MONSTERS ARE ALWAYS CHAMPIONS (owner 2026-11-12 17:59: "build champions into minibosses"), whatever
	// Champions' own options say (its Legendoom Compatibility included): for the arrival, Champions' Override Chance
	// (champion_OverrideChance, read by its handler at every spawn) is 256, so every monster that lands is made a full
	// Champion by Champions itself -- its colour, its look and its powers. A server cvar takes effect the tic after it is
	// set, so the landings start CHAMP_LEAD tics after it. Its own value is put back when they have landed (or the landing
	// fails); kept in rsqmb_champ_was meanwhile, so a save or quit mid-arrival puts it back at the next map (handler.zs).
	const CHAMP_LEAD = 3;
	static void ChampForce(bool on)
	{
		let oc = RSQMB_CvKeep.Find("champion_OverrideChance");
		let keep = RSQMB_CvKeep.Find("rsqmb_champ_was");
		if (!oc || !keep) return;
		if (on)
		{
			if (keep.GetInt() == -2) keep.SetInt(oc.GetInt());
			oc.SetInt(256);
		}
		else if (keep.GetInt() != -2)
		{
			oc.SetInt(keep.GetInt());
			keep.SetInt(-2);
		}
	}

	void Boost(Actor a, bool isBoss, int col)
	{
		// Legendary Thralls (rsqmb_legend_thralls) rules a Bossfight too (owner 11-10); off, they get the plain health boost
		bool ld = Loaded("LDLegendaryMonsterPickupGuaranteed") && (rsqmb_legend_thralls ? 1 : 0) != 0;
		// legendary: the thralls now (LegenDoom's own guaranteed pickup); the miniboss at the bind (handler.zs Inherit: its
		// Legendary Boss Health is asked for first)
		if (ld && !isBoss && !Has(a, "LDLegendaryMonsterToken")) Give(a, "LDLegendaryMonsterPickupGuaranteed");
		// EVERY THRALL IS A BOOSTED LEGENDARY CHAMPION (owner 11-12 14:11 / 14:15: "no one spawns in as a
		// boostedlegendarychampion"; "boosted legendary champions, how hard is this?"): legendary just above; a Champion
		// here -- one that did not roll a colour of its own gets one of the Champions colour tokens that mod's handler
		// acts on by itself (the four RSQ SlowMo's DOWN uses), by name.
		// (a Champion: Land spawns it as one, by Champions' own roll; ChampionFallback covers one Champions would not take)
		// its light (Boss Effects Light, rsqmb_bossfx: one light a group, the Boss's; a thrall keeps BRIGHT and its colour)
		if (isBoss || !FxLight())
			RSQMB_FakeLights.Attach(a, 'RSQMB_Boost', DynamicLight.PointLight, Color(255, (col >> 16) & 255, (col >> 8) & 255, col & 255),
				int(max(64, a.radius * 3)), 0, 0, (0, 0, a.Height * 0.6));
		a.bBRIGHT = true;
		if (!isBoss) a.A_SetScale(a.Scale.X * TH_SCALE, a.Scale.Y * TH_SCALE);
		if (!ld) a.health += max(1, a.GetSpawnHealth() / 2);
		if (isBoss) Aggressive(a);
	}
	// extra aggressive and fast (owner 08:57): x1.25 speed, MISSILEEVENMORE's attack chance
	static void Aggressive(Actor a)
	{
		a.Speed *= MB_SPEED;
		a.MissileChanceMult = min(a.MissileChanceMult, MB_MISSILE);
	}

	// HELD until its reveal: dormant (no damage taken), its state frozen (it neither moves on its own, looks nor shoots)
	void Hold(int i, Actor a)
	{
		arrTics[i] = a.tics;
		a.bDORMANT = true;
		a.tics = -1;
		a.vel = (0, 0, a.vel.z);
	}
	void Reveal(int i, Actor p)
	{
		let a = arrMon[i];
		arrState[i] = 2;
		if (!a) return;
		// AROUND YOU (design/BOSS_REWORK.md 2): a thrall fights the moment it is revealed (arrival2.zs RevealLive)
		if (i > 0 && arrAround) { RevealLive(i, p); return; }
		// revealed, but it does not act and cannot be hurt until the charge ends (owner 11-12 14:11: "all miniboss and thralls
		// are invuln but not attacking"): it stays DORMANT from its landing, and INVULNERABLE from here; its own INVULNERABLE
		// is kept (arrOwnInv) and both are put back when the bar has charged (boss.zs ChargeStart / ChargeEnd)
		while (arrOwnInv.Size() <= i) arrOwnInv.Push(false);
		arrOwnInv[i] = a.bINVULNERABLE;
		a.bINVULNERABLE = true;
		if (i == 0) Wave(a, arrCol[i]);     // RSQ Glow In The Dark's arrival wave in its colour from where it lands (owner 08:53)
		// (its held state stays held: DORMANT alone does not stop a monster's states; Wake below starts it, from ChargeEnd)
	}
	// a landed monster starts to act: its state's tics back, awake, on the player who called it in (boss.zs ChargeEnd)
	// EVERY THRALL A DIFFERENT CHAMPION (owner 2026-11-12 17:04: "make sure thralls are always different, we have like 17
	// champions and we max at 5 thralls"). Champions rolls each one's colour itself, as it lands (Land); CHAMP_AT tics in,
	// while it is still held and hidden in its beam, a thrall that did not become a Champion, or became one of a colour
	// another thrall of this encounter already has, is taken out and lands again (a new roll), up to REROLL_MAX times.
	const REROLL_MAX = 12;
	bool RerollThrall(int i, int age)
	{
		let a = arrMon[i];
		if (!a || !Loaded("champion_Token") || i >= arrTries.Size()) return false;
		bool real = a.CountInv("champion_PersistentInfo") > 0;
		int c = ChampIconOf(a);
		bool dup = false;
		for (int k = 1; k < arrMon.Size() && real && c >= 0; k++)
			if (k != i && arrMon[k] && arrState[k] != 3 && ChampIconOf(arrMon[k]) == c) dup = true;
		if (real && c >= 0 && !dup) return false;
		if (arrTries[i] >= REROLL_MAX) return false;
		arrTries[i]++;
		if (debug) Console.Printf("RSQMB arrival: thrall %d %s, lands again (%d)", i, !real || c < 0 ? "is not a Champion" : "has a color another thrall has", arrTries[i]);
		ArrowClear(a);
		a.ClearCounters();
		a.Destroy();
		arrMon[i] = null;
		arrState[i] = 0;
		arrAt[i] = age + 1;
		return true;
	}

	void Wake(Actor a)
	{
		if (!a) return;
		int i = -1;
		for (int k = 0; k < arrMon.Size(); k++) if (arrMon[k] == a) { i = k; break; }
		a.tics = (i >= 0 && i < arrTics.Size() && arrTics[i] != 0) ? arrTics[i] : 1;
		Actor p = (arrPn >= 0 && arrPn < MAXPLAYERS && playeringame[arrPn]) ? players[arrPn].mo : null;
		if (!p || a.health <= 0) return;
		a.bAMBUSH = false;
		a.target = p;
		a.LastHeard = p;
		if (a.SeeState) a.SetState(a.SeeState);
	}

	// The original Minibosses!' teleport fog (fx.zs), for one landing without a beam: a BFG burst at chest and head, plasma
	// bursts round the feet, in its colour.
	void FxLand(int i)
	{
		if (!fxOn) return;
		Color c = arrCol[i] | 0xFF000000;
		class<Actor> cl = arrCls[i];
		double k = i == 0 ? (arrMbK > 0 ? arrMbK : MB_SCALE) : 1.0;
		double h = (cl ? GetDefaultByType(cl).height : 56) * k, r = (cl ? GetDefaultByType(cl).radius : 20) * k;
		Vector3 at = (arrX[i], arrY[i], arrZ[i]);
		// Boss Effects Light (rsqmb_bossfx): half the fallback's particles, two plasma bursts round the feet (Full: four)
		bool lite = FxLight();
		if (!UseSprites()) { RSQMB_Boss.Burst(at + (0, 0, h * 0.5), c, lite ? 12 : 24, 4.0, 8); return; }
		fxp.Shot(at + (0, 0, h * 0.5), RSQMB_FxPool.SQ_BREAK, c, (1.0, 1.0), 0.8);
		fxp.Shot(at + (0, 0, h), RSQMB_FxPool.SQ_BREAK, c, (0.6, 0.6), 0.6);
		int nb = lite ? 2 : 4;
		for (int k2 = 0; k2 < nb; k2++)
		{
			double a = k2 * (360.0 / nb) + (level.maptime % 90);
			fxp.Shot(at + (cos(a) * r, sin(a) * r, 8), RSQMB_FxPool.SQ_BEADX, c, (1, 1), 0.5);
		}
	}
	// ---- the payoff -------------------------------------------------------------------------------------------------------
	// A win counted. The drops are other mods' (bossfight.zs top, PAYOFF); this mod's own gun / power-up drop was cut
	// 2026-11-12 (owner).
	void BfPayoff(RSQMB_Boss b, Actor killer)
	{
		bfLastTic = level.maptime;
		if (bfBoss == b) bfBoss = null;
		if (killer)
		{
			// (its Score row is the one "Miniboss Called" row at 3x, sent by BossDied: owner 11-10, "one reward")
			let m = MeterOf(killer, true);
			if (m) m.beaten++;
		}
		if (debug) Console.Printf("RSQMB miniboss fight payoff: win counted (killer %s); no drop of its own", killer ? "player" : "none");
	}

	// ---- for the console (netevent) ----------------------------------------------------------------------------------
	void BfState()
	{
		let p = players[consoleplayer].mo;
		let m = MeterOf(p);
		Console.Printf("RSQMB miniboss fight: meter %.0f ready %d called %d won %d | map count %d active %d arriving %d waits \"%s\" | %d types %d spots %d exits",
			m ? m.fill : -1.0, m && m.ready, m && m.called, m ? m.beaten : 0, bfCount, bfBoss && !bfBoss.done, arrPhase, bfWhy,
			rosterCls.Size(), spX.Size(), exX.Size());
	}
}

// the inner-wrist card's world quad (MODELDEF.txt; a flat unit quad, skinned and placed by bossfight.zs WcQuad), used only
// when the off hand holds no weapon to own the card's layers
class RSQMB_WQuad : Actor
{
	Default
	{
		+NOINTERACTION
		+NOGRAVITY
		+NOBLOCKMAP
		+DONTSPLASH
		+NOTONAUTOMAP
		+INTERPOLATEANGLES
		+NOTIMEFREEZE
		+BRIGHT
		RenderStyle "Translucent";
		Radius 1;
		Height 1;
	}
	States { Spawn: RSMQ A -1; Stop; }
}

// THE START FIGHT CARD'S HELPER (as Gun Cards' RSQGC_CardItem): a layer's alpha and render style can only be set from a
// state of the layer's own chain (A_OverlayFlags needs a calling layer, p_pspr.cpp), so this item keeps a hidden layer
// (bossfight.zs WC_L_FX) whose state gives every card piece made since it last ran the card's see-through: its alpha
// (the fade) and Translucent, as the world quad was drawn.
class RSQMB_WCItem : CustomInventory
{
	Array<int> pending;   // card layers made since the helper last ran
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
		Inventory.MaxAmount 1;
	}
	States
	{
	Use:
		TNT1 A 0;
		Fail;
	Fx:
		TNT1 A 1
		{
			let it = RSQMB_WCItem(invoker);
			if (it)
			{
				for (int i = 0; i < it.pending.Size(); i++)
				{
					int id = it.pending[i];
					A_OverlayFlags(id, PSPF_ALPHA | PSPF_FORCEALPHA, true);
					A_OverlayFlags(id, PSPF_RENDERSTYLE | PSPF_FORCESTYLE, true);
					A_OverlayRenderStyle(id, STYLE_Translucent);
				}
				it.pending.Clear();
			}
		}
		Loop;
	}
}

// each player's meter as last found (RSQMB_Handler.MeterOf). A Service: the one kind of object a static function can keep
// something in; never in a save.
class RSQMB_MeterKeep : Service
{
	RSQMB_Meter m[MAXPLAYERS];
}

// LegenDoom's library lump, looked for once a session (zscript.txt champion_LegendoomCheck): 0 not asked, 1 there, 2 not
class RSQMB_LumpKeep : Service
{
	int legndlib;
}
