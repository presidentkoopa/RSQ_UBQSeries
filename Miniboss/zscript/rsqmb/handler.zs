// ============================================================================
// RSQ_Miniboss -- the set piece (an EventHandler: one per level, saved with it).
//
//   BOSSFIGHT  (owner 2026-11-05) the set piece is CALLED IN: bossfight.zs (the meter, the call-in, the arrival in
//              view, the payoff), bound here (Bind). The old pick at level load ("Classic Pick at Level Load") was cut
//              2026-11-12 (owner; design/MINIBOSS_CLEANUP_AUDIT.md 3.1 c): every miniboss is a called-in one.
//   LEGENDARY  With LegenDoom Lite 4.2 or LegenDoom 3.0 (full) loaded and rsqmb_legend_thralls on, every thrall is made
//              legendary with LegenDoom's own LDLegendaryMonsterPickupGuaranteed (by name; both ship it, with the same
//              tokens and LDMonsterInit; 3.0's drop is a weapon, the LDL x BD22 VR patch's BD22 VR gun). A dormant
//              champion (Champions' champion_Dormant) wakes when its legendary transforms.
//   INHERITING see Inherit() below: the rule and its caps.
//   THE FIGHT  (owner 2026-11-17) fight.zs: living thralls cut the Boss's damage (the original's rule, items.zs), a
//              thrall's death takes its power, nothing in the fight changes colour or body (HoldTiers), the words, the
//              room's glow. (The shield segments, the windows and their slow motion, the missed-window and per-life tier-ups,
//              "GUARD!", the grey Xs and the greed rule are gone: owner 2026-11-17.)
// ============================================================================

class RSQMB_Handler : EventHandler
{
	const SELECT_AT = 10;

	// ---- synced state (in the save) --------------------------------------------------------------
	bool   chosen;          // unused since the classic pick was cut (2026-11-12); kept so old saves read the same
	Array<RSQMB_Boss> bosses;

	// ---- settings, read once a tic ---------------------------------------------------------------
	transient int    cvTic;
	transient double invulSecs;
	transient bool   fxOn, debug, scoreOn, roarOn, noMorphOn;
	transient int    depthPct;

	// ---- the cost meter (rsqmb_debug only): script time this mod spends, ms, since the last report
	transient double costMs;
	transient int    costTics, fxParticles;

	// ---- other mods, found by name once ----------------------------------------------------------
	transient bool   svcChecked;
	transient Service smSvc, scoreSvc;

	static RSQMB_Handler Get() { return RSQMB_Handler(RSQMB_CvKeep.Handler("RSQMB_Handler")); }

	static clearscope int CI(Name n, int d) { let c = RSQMB_CvKeep.Find(n); return c ? c.GetInt() : d; }
	static clearscope double CF(Name n, double d) { let c = RSQMB_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static double CLocal(Name n, double d)
	{
		if (!playeringame[consoleplayer]) return d;
		let c = RSQMB_CvKeep.Get(n, players[consoleplayer]);
		return c ? c.GetFloat() : d;
	}
	static clearscope bool Has(Actor a, Name n)
	{
		class<Inventory> c = n;
		return a && c && a.FindInventory(c);
	}
	static clearscope class<Inventory> InvClass(Name n) { class<Inventory> c = n; return c; }
	static void Give(Actor a, Name n) { let c = InvClass(n); if (a && c) a.GiveInventory(c, 1); }
	static clearscope bool Loaded(String cls) { return cls != "" && Object.FindClass(cls) != null; }
	// BOSS EFFECTS (rsqmb_bossfx, CVARINFO.txt; owner 2026-11-22): Light (0, the default) draws fewer of the repeated pieces,
	// Full (1) every count as before. A server setting, read where the pieces are made.
	static clearscope bool FxLight() { return rsqmb_bossfx == 0; }

	void Refresh()
	{
		if (cvTic == level.maptime) return;
		cvTic = level.maptime;
		invulSecs  = clamp(rsqmb_invuln, 0.0, 30.0);
		int dp     = rsqmb_slow_depth;
		depthPct   = dp > 0 ? clamp(dp, 5, 95) : int(clamp(CF('rsm_depth', 0.25), 0.05, 0.95) * 100);
		scoreOn    = (rsqmb_score ? 1 : 0) != 0;
		debug      = (rsqmb_debug ? 1 : 0) != 0;
		roarOn     = (rsqmb_boss_roar ? 1 : 0) != 0;
		noMorphOn  = (rsqmb_boss_nomorph ? 1 : 0) != 0;
		fxOn       = CLocal('rsqmb_fx', 1) != 0;
	}

	// CHAMPIONS' OVERRIDE CHANCE AND THE ARRIVAL KEPT TOGETHER OVER A LOAD (2026-12-07). champion_OverrideChance and
	// rsqmb_champ_was are nosave now (CVARINFO.txt: a menu setting survives a load), while arrPhase is saved with this
	// handler. A load taken mid-arrival, or a load made while one ran, could part them: 256 kept with no arrival on (every
	// monster after it a Champion), or an arrival going on without it. Held exactly while an arrival is on.
	// One kept-cvar read a tic; ChampForce only when they disagree.
	void ChampGuard()
	{
		let keep = RSQMB_CvKeep.Find("rsqmb_champ_was");
		if (!keep) return;
		bool held = keep.GetInt() != -2;
		bool want = arrPhase != 0 || level.maptime < waveForceUntil;     // (a thrall wave holds it too, waves.zs)
		if (held != want) ChampForce(want);
	}

	private void FindServices()
	{
		svcChecked = true;
		let it = RSQMB_Lookup.Find("RSQSM_Service");
		smSvc = it.Next();
		it = RSQMB_Lookup.Find("RS_ScoreService");
		scoreSvc = it.Next();
	}

	// ---- the level -------------------------------------------------------------------------------
	override void OnRegister() { cvTic = -1; svcChecked = false; ChampDefaults(); RankDefaults(); }

	// RANK DOWN PER LIFE 8 -> 3, UP PER LIFE 4 -> 6 (owner 2026-12-08, rank.zs UP FASTER, DOWN SLOWER; "maybe score
	// milestones": a Score life is earned at a Score milestone): once an install, and only when the ini
	// still holds the old default (a value the player chose stays).
	static void RankDefaults()
	{
		let v = RSQMB_CvKeep.Find("rsqmb_rank_defs_v");
		if (!v || v.GetInt() >= 3) return;
		if (v.GetInt() < 1)
		{
			let l = RSQMB_CvKeep.Find("rsqmb_rank_life_lost");
			if (l && abs(l.GetFloat() - 8.0) < 0.001) l.SetFloat(3.0);
			let w = RSQMB_CvKeep.Find("rsqmb_rank_life_won");
			if (w && abs(w.GetFloat() - 4.0) < 0.001) w.SetFloat(6.0);   // a Score life earned (a Score milestone) lifts more
		}
		// step 3 (owner 2026-12-08: "bring back map limit ... toggle on off"): an ini the step-2 build turned off gets Rank
		// Ceiling on again, once; after that the menu's on/off stays as set (rsqmb_rank_defs_v is kept in the ini)
		let cl = RSQMB_CvKeep.Find("rsqmb_rank_ceiling");
		if (cl) cl.SetBool(true);
		v.SetInt(3);
	}

	// CHAMPIONS HERE AND THERE (owner 2026-12-08: "champions everywhere from the start, they should be dormant boosted
	// legendary champions by default here and there"). Mikk's stock defaults (a skill-based roll: 28% of monsters on Normal,
	// 53% Hard, 86% Nightmare, every one on Black Metal; LegenDoom mode and dormant off) shipped as ours and were saved in
	// every player's ini. Once per install they are set to the owner's: LegenDoom Champions on, Dormant on, no plain roll
	// (Override Chance 0, "Never Spawn"), so only the legendaries LegenDoom (Lite) picks become champions, dormant until
	// they transform, then boosted (champion_booster, 1). The menu rows still change them after this.
	static void ChampDefaults()
	{
		let v = RSQMB_CvKeep.Find("rsqmb_champ_defs_v");
		if (!v || v.GetInt() >= 1) return;
		let a = RSQMB_CvKeep.Find("champion_legendoom"), b = RSQMB_CvKeep.Find("champion_dormant"), c = RSQMB_CvKeep.Find("champion_OverrideChance");
		let k = RSQMB_CvKeep.Find("rsqmb_champ_was");
		if (a) a.SetInt(1);
		if (b) b.SetInt(1);
		if (c) c.SetInt(0);
		if (k) k.SetInt(-2);
		v.SetInt(1);
	}

	override void WorldLoaded(WorldEvent e)
	{
		ChampForce(false);   // an arrival cut short by a save, a load or a quit: Champions' own Override Chance back (bossfight.zs)
		// (the Big Boss bar kept through a death's reload: asked on the first tic, WorldTick, which a savegame load reaches too)
		// a hub level entered again: the tiers this mod gave its monsters are put back (fight.zs TierReset; owner 07:15)
		if (e.IsReopen) TierReset();
		if (e.IsSaveGame || e.IsReopen) return;
		bosses.Clear();
		bfScanned = false; bfCount = 0; winCrates = 0; bfLastTic = 0; bfAny = false; bfBoss = null; arrPhase = 0; arrQuiet = false; rerollAt = 0; arrBig = false;
	}

	// Leaving the level with a fight on is a loss (tierup.zs LossOnLeave, rule doc 4, 2026-11-16).
	override void WorldUnloaded(WorldEvent e) { LossOnLeave(e); TierUpFlush(); TutorialMeterOff(); }
	// Leaving the Tutorial (owner 2026-12-15 17:58): the meter its BOSS room filled does not come out with you, so the
	// first real map never opens on a Boss you did not earn there.
	void TutorialMeterOff()
	{
		if (!(level.MapName ~== "RSQCLASS")) return;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let m = MeterOf(players[pn].mo);
			if (m) { m.fill = 0; m.ready = false; m.called = false; m.force = false; }
		}
	}

	// THE BIG BOSS BAR KEPT THROUGH A DEATH'S RELOAD (bigboss.zs ExKeepLoad), asked on the FIRST TIC after this level began or
	// was loaded: this handler is saved with the level, and on a savegame load it gets no WorldLoaded (rig 2026-11-16 gd3 and
	// fix_mbgcgd: a non-static handler's WorldLoaded did not run on "load"), while a transient field is false again after
	// any load. (bug check E item 3 / NEW-MB-A)
	transient bool liveTic;
	override void WorldTick()
	{
		Refresh();
		ChampGuard();
		double t0 = debug ? MSTimeF() : 0;
		Tick2();
		BfTick();
		bool mbQuiet = MbQuiet();        // QUIET MEANS QUIET (below)
		if (!mbQuiet)
		{
			FightTick();
			CampTick();                  // camp.zs: camping in a fight sends a thrall straight at you (design/BOSS_REWORK.md 4)
		}
		if (bosses.Size()) BigTick();    // bigfix.zs: a Big Boss held to its life's health once LegenDoom's rise is past
		RankTick();                      // rank.zs: Rank from play, the World Tier following it, the director (design/BOSS_REWORK.md 1)
		if (!mbQuiet || !MbQuiet()) TeleTick();   // telegraph.zs: every Boss's telegraphed attack and BREAK! (BOSS_REWORK.md 3); finisher.zs's finishers
		if (tuAt.Size()) TierUpTick();   // tierup.zs
		LossTick();                      // tierup.zs: a Score life spent during a fight is a loss; the beams out; the tier-downs
		if (!liveTic) { liveTic = true; ExKeepLoad(); }   // bigboss.zs: a death's reload (a new map start or a savegame load)
		HoldTiers();                     // fight.zs: nothing in a fight changes colour or body (owner 2026-11-17)
		ExKeepTick();                    // bigboss.zs: the Big Boss bar given back after a death's reload
		if (((bosses.Size() || arrPhase || (fxp && fxp.shots.Size())) && fxOn && UseSprites()) || beadBoom.Size()) FxEnsureDriver();   // beadBoom: fx.zs, a finished fight's bead bursts
		if (debug) { double dt = MSTimeF() - t0; costMs += dt; costTics++; }
	}

	void AddCost(double ms) { costMs += ms; }

	// QUIET MEANS QUIET (work order item 3; codereads/Miniboss.md step 3: "skip Fight, Camp, Big, Telegraph, tiers and
	// tokens when no fight is on or landing"). With no Boss alive or landing and nothing left over, FightTick, CampTick
	// and TeleTick walked empty lists every tic. They are not called while: no fight is landing (arrPhase), no Boss is
	// undone, no color re-roll is due, no carried Champions record is still followed (tfMon), no thrall is rushing a
	// camper, the camping clocks were put back by a CampTick that ran with no fight on (campClean), and no finisher is
	// waiting to be paid (finWho; asked again just before TeleTick, should this tic's Rank or a blow have made one).
	// BigTick and HoldTiers had their own "no Boss" test already; the meter, Rank, the lives' count and the kept bar
	// run every tic as before: they are the quiet state's own work.
	private bool MbQuiet()
	{
		if (arrPhase != 0 || rerollAt > 0 || campRush || !campInit || !campClean || finWho.Size() > 0 || tfMon.Size() > 0) return false;
		for (int i = 0; i < bosses.Size(); i++) { let b = bosses[i]; if (b && !b.done) return false; }
		return true;
	}

	private void Tick2()
	{
		int now = level.maptime;
		if (!bfScanned && now >= SELECT_AT) BfScan();
	}

	// ---- who may be a set piece's type: a counting, hostile, non-player monster (bossfight.zs BfScan) -------------
	static bool Eligible(Actor a)
	{
		return a && !a.player && a.bISMONSTER && a.bCOUNTKILL && !a.bFRIENDLY && a.health > 10
			&& !a.FindInventory("RSQMB_Token", true) && !Has(a, "champion_CloneToken");
	}

	static const Color PALETTE[] = { "FF3CC8", "40E0FF", "FFB020", "A060FF" };

	// THE ORIGINAL'S minibosscolor (minibosscontroller.txt: r, g and b each random(0, 255), once a miniboss): the stencil
	// shade of every effect of its set piece (fx.zs)
	static Color RandomFxColour()
	{
		return Color(255, random[rsqmbfx](0, 255), random[rsqmbfx](0, 255), random[rsqmbfx](0, 255));
	}

	void Bind(Actor mb, Array<Actor> th)
	{
		let b = RSQMB_Boss(new("RSQMB_Boss"));
		b.mb = mb;
		b.idx = bosses.Size();
		b.col = ColourOf(mb, b.idx) | 0xFF000000;    // its RSQ ladder colour (fight.zs), else the palette as before
		b.fxCol = RandomFxColour();
		b.toughness = 1.0;
		b.outMult = 1.0;
		b.wordState = -9;
		b.glowSent = -1;
		bool ld = Loaded("LDLegendaryMonsterToken");
		bool makeLegend = ld && (rsqmb_legend_thralls ? 1 : 0) != 0;
		bool anyLegend = false;
		for (int i = 0; i < th.Size(); i++)
		{
			let t = th[i];
			// tougher thralls (bigfix.zs ThrallHpMult; owner 2026-11-23 "make miniboss fights tougher")
			if (t && t.health > 0) t.health = max(1, int(t.health * ThrallHpMult()));
			b.thr.Push(t);
			b.thrCls.Push(t ? t.GetClassName() : 'None');
			b.thrState.Push(RSQMB_Boss.ST_ALIVE);
			let tok = RSQMB_Thrall(t.GiveInventoryType("RSQMB_Thrall"));
			if (tok) tok.boss = b;
			if (Has(t, "LDLegendaryMonsterToken")) anyLegend = true;
			else if (makeLegend && Loaded("LDLegendaryMonsterPickupGuaranteed"))
			{
				Give(t, "LDLegendaryMonsterPickupGuaranteed");
				anyLegend = true;
			}
		}
		b.total = th.Size();
		let w = RSQMB_Ward(mb.GiveInventoryType("RSQMB_Ward"));
		if (w) w.boss = b;
		int lifeBonus = Inherit(b, anyLegend);
		b.lives = clamp(rsqmb_lives, 1, 9) + lifeBonus;
		b.ownBuddha = mb.bBUDDHA;
		b.ownFullSee = mb.bFULLVOLSEE; b.ownFullDeath = mb.bFULLVOLDEATH; b.ownDontMorph = mb.bDONTMORPH;
		Refresh();
		b.Flags(roarOn, noMorphOn, debug);
		if (b.lives > 1) mb.bBUDDHA = true;
		b.maxHP = mb.health;
		bosses.Push(b);

		String pw = "";
		for (int i = 0; i < b.powers.Size(); i++) pw = pw .. (i ? ", " : "") .. b.powers[i];
		if (debug)
			Console.Printf("RSQMB bound: boss %d %s hp %d lives %d thralls %d powers [%s] tough %.2f out %.2f",
				b.idx, mb.GetClassName(), mb.health, b.lives, b.total, pw, b.toughness, b.outMult);
	}

	// ---- inheriting --------------------------------------------------------------------------
	// WHAT A "POWER" IS, read from the two mods' code:
	//   Champions: a colour (champion_<Colour>Token + a controller thinker that does the work) and a
	//   mutation (champion_TitanToken / UndyingToken / GhostToken / BalloonToken). A Hybrid carries two
	//   colour tokens. A controller cannot be made from outside without linking (its fields are typed),
	//   so a colour passes on in one of three ways:
	//     TOKEN  Yellow, White, Dark Green, Cyan, Titan: the token itself is given, and Champions' own
	//            handler does the rest (Yellow's faster missiles, White's slowing hits, Dark Green's
	//            poison, Cyan's knockback, Titan's three-way shots). Under champion_Dormant these sleep
	//            until the miniboss is a TRANSFORMED legendary, exactly as on a champion.
	//     LIFE   Dark Red (rises once), Undying (a heart keeps it up): +1 life each, at most +2.
	//     STAT   Black (Champions doubles its damage): +50% damage dealt (it stacks on LegenDoom's x2).
	//            Every other colour or mutation: +50% toughness (damage taken / toughness), at most x2.
	//   LegenDoom Lite: legendary status (LDLegendaryMonsterToken; Transformed at half health). Any
	//   legendary thrall makes the miniboss legendary too (LegenDoom Lite's own guaranteed pickup).
	// STACKING: the same colour twice counts once; at most rsqmb_inherit_cap distinct powers, taken in
	// thrall order (best first); legendary is not counted against the cap.
	static const String COLOURS[] = {
		"DarkRed", "Red", "Orange", "Yellow", "DarkGreen", "Green", "Cyan", "Blue", "Indigo", "Violet",
		"Pink", "Magenta", "Black", "Grey", "White", "Bronze", "Silver", "Gold",
		"Titan", "Undying", "Ghost", "Balloon" };

	// the lives Inherit() will add, worked out from the thralls that have landed (the same rule and caps, nothing given):
	// the HUD shows the real count during a Bossfight's landing, so the bars don't jump at the bind (owner 11-10)
	clearscope int LifeBonusPreview()
	{
		if (!(rsqmb_inherit ? 1 : 0) || !Loaded("champion_Token")) return 0;
		int cap = PowerCap();
		Array<String> pw;
		int lifeBonus = 0;
		for (int i = 1; i < arrMon.Size() && pw.Size() < cap; i++)
		{
			let t = arrMon[i];
			if (i >= arrState.Size() || arrState[i] != 2 || !t || t.health <= 0) continue;
			for (int c = 0; c < COLOURS.Size() && pw.Size() < cap; c++)
			{
				String n = COLOURS[c];
				if (!Has(t, "champion_" .. n .. "Token") || pw.Find(n) < pw.Size()) continue;
				pw.Push(n);
				if ((n == "DarkRed" || n == "Undying") && lifeBonus < 2) lifeBonus++;
			}
		}
		return lifeBonus;
	}

	// FIVE POWERS (owner 11-12 14:24: "at most five different powers"): Power Cap's default is 5. The old default 4 lives
	// on in configs as rsqmb_inherit_max; the cvar is rsqmb_inherit_cap now (2026-12-07), so every value the menu sets,
	// 4 included, is the cap (before, 4 was read as 5 to drop the stale saved 4, and the menu's 4 did nothing)
	static clearscope int PowerCap() { return clamp(rsqmb_inherit_cap, 0, 12); }
	int Inherit(RSQMB_Boss b, bool anyLegend)
	{
		if (!(rsqmb_inherit ? 1 : 0)) return 0;
		let mb = b.mb;
		int cap = PowerCap();
		int lifeBonus = 0;
		if (Loaded("champion_Token"))
		{
			for (int i = 0; i < b.thr.Size() && b.powers.Size() < cap; i++)
			{
				let t = b.thr[i];
				for (int c = 0; c < COLOURS.Size() && b.powers.Size() < cap; c++)
				{
					String n = COLOURS[c];
					String tok = "champion_" .. n .. "Token";
					if (!Has(t, tok) || b.powers.Find(n) < b.powers.Size()) continue;
					b.powers.Push(n);
					b.powerFrom.Push(i);     // lost with this thrall (owner 06:42: LOSE; boss.zs StripPowers)
					int added = 0;
					if (n == "Yellow" || n == "White" || n == "DarkGreen" || n == "Cyan" || n == "Titan")
					{
						if (!Has(mb, tok)) { Give(mb, tok); added = 1; }
					}
					else if (n == "DarkRed" || n == "Undying") { if (lifeBonus < 2) { lifeBonus++; added = 1; } }
					else if (n == "Black") { if (b.outMult < 2.0) { b.outMult = min(2.0, b.outMult * 1.5); added = 1; } }
					else if (b.toughness < 2.0) { b.toughness = min(2.0, b.toughness + 0.5); added = 1; }
					b.powerAdd.Push(added);
				}
			}
		}
		if (anyLegend && Loaded("LDLegendaryMonsterPickupGuaranteed"))
		{
			b.legendary = true;
			b.powers.Push("Legendary");
			b.powerFrom.Push(-1);
			b.powerAdd.Push(0);
			if (!Has(mb, "LDLegendaryMonsterToken"))
			{
				LDBossHealth(b);
				Give(mb, "LDLegendaryMonsterPickupGuaranteed");
			}
			else
			{
				// made legendary as it landed (bossfight.zs MbLegendEarly, only where LegenDoom's own number is the best):
				// the books LDBossHealth keeps
				int nm = CI('LD_legendaryhealth', 300) / 100, bm = CI('LD_legendaryhealthboss', 200) / 100;
				b.ldTarget = mb.SpawnHealth() * max(nm, bm);
				b.ldBoss = true;
			}
		}
		return lifeBonus;
	}

	// LEGENDOOM: BEST HEALTH (rsqmb_boss_ldhealth, owner 2026-11-03: the HIGHER of LegenDoom's boss and normal legendary
	// health; with LegenDoom Lite's defaults, 300 % normal vs 200 % boss, that is the normal 300 %). Where a miniboss's legendary health is set: not
	// here. LegenDoom Lite's guaranteed pickup runs its ACS, LEGNDLIB.acs LDMonsterInit, which reads the monster's
	// spawn health (APROP_SpawnHealth = StartHealth, or the class's health, x the skill) ONCE, multiplies it by
	// LD_legendaryhealthboss / 100 if CheckFlag(BOSS) else LD_legendaryhealth / 100 (integer division of the
	// percentage), sets that health, keeps the number in a script local and refills to it once at its half (the
	// transform). The miniboss is never BOSS-flagged, so it would get LD_legendaryhealth. Without touching the flag,
	// it is given the better number by its spawn health: when the boss factor is the higher, StartHealth is scaled by
	// boss / normal for the tic or two until the ACS has read it (LDHealthDone puts it back), so the set health and the
	// transform's refill are both spawn x LD_legendaryhealthboss / 100 (to within the rounding of one StartHealth point
	// x the normal factor). When the normal factor is the higher (or equal), LegenDoom's own result already is it.
	// LegenDoom 3.0 (full) has LD_legendarymonsters (LEGENDMON.acs LDMonsterInit): 0 "Disabled" gives a legendary NO
	// health at all (no x LD_legendaryhealth, no transform), 1 "Enabled" and 2 "Mod behaviour only" give it as Lite does.
	// LegenDoom Lite 4.2 has no such cvar (CI's default 1: always on). With it at 0 there is no legendary health to make
	// the better of, so nothing is asked and "ldhealth" stays 0 (rig 11-04: it answered 1 on a plain 80 hp imp).
	void LDBossHealth(RSQMB_Boss b)
	{
		if ((rsqmb_boss_ldhealth ? 1 : 0) == 0) return;
		let mb = b.mb;
		if (CI('LD_legendarymonsters', 1) == 0)
		{
			if (debug) Console.Printf("RSQMB LegenDoom best health: %s skipped, LD_legendarymonsters 0 (LegenDoom gives legendaries no health)", mb.GetClassName());
			return;
		}
		int nm = CI('LD_legendaryhealth', 300) / 100, bm = CI('LD_legendaryhealthboss', 200) / 100;
		int spawn = mb.SpawnHealth();
		int best = max(nm, bm);
		b.ldTarget = spawn * best;
		b.ldBoss = true;     // its legendary health is spawn x max(boss, normal) / 100: the readers' rule (RSQMB_Service "ldhealth")
		if (nm <= 0 || best == nm)
		{
			// the normal factor is the better (or LegenDoom's 0): LegenDoom's own result stands, nothing to scale
			if (debug) Console.Printf("RSQMB LegenDoom best health: %s spawn %d x %d (normal %d%%) >= boss x %d (%d%%): LegenDoom's own number",
				mb.GetClassName(), spawn, nm, CI('LD_legendaryhealth', 300), bm, CI('LD_legendaryhealthboss', 200));
			return;
		}
		b.ldBoss = false;    // set again by LDHealthDone once LegenDoom has given it
		int own = mb.StartHealth;
		int base = own > 0 ? own : GetDefaultByType(mb.GetClass()).health;
		b.ldShOwn = own;
		mb.StartHealth = max(1, int(round(base * double(bm) / nm)));
		b.ldShPending = true;
		b.ldShUntil = level.maptime + TICRATE;
		if (debug) Console.Printf("RSQMB LegenDoom best health asked: %s spawn %d x %d (boss %d%%) not x %d (%d%%): StartHealth %d -> %d for its ACS",
			mb.GetClassName(), spawn, bm, CI('LD_legendaryhealthboss', 200), nm, CI('LD_legendaryhealth', 300), own, mb.StartHealth);
	}

	// ---- deaths and blows ------------------------------------------------------------------------
	static Actor PlayerOf(Actor src)
	{
		if (!src) return null;
		if (src.player) return src;
		if (src.FriendPlayer > 0 && playeringame[src.FriendPlayer - 1]) return players[src.FriendPlayer - 1].mo;
		if (src.target && src.target.player) return src.target;     // a puff or a missile
		return null;
	}

	// ONE SPAWN, ONE DAMAGE AND ONE DEATH HOOK (work order item 3; codereads/Miniboss.md step 5). The mod had three
	// listeners for every death (this handler, RSQMB_ThrallDrops, RSQMB_VRFin), two for every hit (this, RSQMB_VRFin) and
	// two at order 0 for every spawned thing (this, RSQMB_ThrallDrops). The engine calls THIS handler now and it calls the
	// others' (MbDied, MbDamaged, MbSpawned) after its own, in MAPINFO's order, which was the engine's; no handler
	// between them listens to these. NOT folded in: RSQMB_SwapCatch's spawn hook, which must run BEFORE Champions' own
	// handler (its SetOrder(-1000), carry.zs), and Champions' own hooks (champions/handler.txt).
	//
	// WHO HEARS A KILL, AND IN WHAT ORDER (written down first, as the order asks; read from the code and from
	// p_interaction.cpp: the blow that takes the last health sends WorldThingDamaged FIRST, with health already at or
	// under 0, and only then dies and sends WorldThingDied):
	//  THE BLOW (WorldThingDamaged)
	//   1. Rank: RankDamaged (a player hurt: heavy damage, the clean win, the director's heat)
	//   2. the Big Boss's health: DpsNote (the player's damage a second)
	//   3. finishers: FinDamaged (a melee strike on a staggered thrall or a Boss in BREAK!)
	//   4. the fight, with the blow's SOURCE as the killer: Death -> a Boss: BossDied (FxBossDied, FightDeath: the wave
	//      and the re-roll, BfPayoff, the music back, Score's "Miniboss Called", TierUpOnKill); a thrall: ThrallKilled
	//   5. the VR finisher's guard (RSQMB_VRFin.MbDamaged)
	//  THE DEATH (WorldThingDied)
	//   6. the fight again, with the INFLICTOR as the killer: Death (nothing left to do when the blow was heard at 4;
	//      it is what hears a death that came with no blow)
	//   7. Rank: a player's death (RankPlayerDied), or a kill (RankKill; the killer is the inflictor's player, else the
	//      dead thing's target when that is a player)
	//   8. the Boss meter: BfKill, with the same killer
	//   9. the thralls' drops: RSQMB_ThrallDrops.MbDied notes the body
	//  10. the VR finisher: RSQMB_VRFin.MbDied notes the body
	//  Champions' own handlers stand before this one in MAPINFO and hear both events before it.
	private transient RSQMB_ThrallDrops hThr;
	private transient RSQMB_VRFin hFin;
	private transient bool hGot;
	private void MbGet()
	{
		hGot = true;
		hThr = RSQMB_ThrallDrops(EventHandler.Find("RSQMB_ThrallDrops"));
		hFin = RSQMB_VRFin(EventHandler.Find("RSQMB_VRFin"));
	}
	override void WorldThingDamaged(WorldEvent e)
	{
		MbDamagedOwn(e);
		if (!hGot) MbGet();
		if (hFin) hFin.MbDamaged(e);
	}
	// The killing blow names its source (a hitscan's WorldThingDied names only the puff).
	private void MbDamagedOwn(WorldEvent e)
	{
		RankDamaged(e);    // rank.zs: a player hurt (heavy damage, the clean win, the director's intensity)
		DpsNote(e);   // bigfix.zs: the player's damage per second, for the Big Boss's health (design/BOSS_REWORK.md 9)
		FinDamaged(e);     // finisher.zs: a melee strike on a staggered thrall or a Boss in BREAK! (BOSS_REWORK.md 4)
		if (!e.Thing || e.Thing.health > 0 || bosses.Size() == 0) return;
		Death(e.Thing, PlayerOf(e.DamageSource));
	}

	override void WorldThingDied(WorldEvent e)
	{
		MbDiedOwn(e);
		if (!hGot) MbGet();
		if (hThr) hThr.MbDied(e);
		if (hFin) hFin.MbDied(e);
	}
	private void MbDiedOwn(WorldEvent e)
	{
		if (e.Thing && bosses.Size() > 0) Death(e.Thing, PlayerOf(e.Inflictor));
		// rank.zs: a kill (the same killer BfKill reads), a player's death
		if (e.Thing && e.Thing.player) RankPlayerDied(e.Thing);
		else if (e.Thing)
		{
			Actor rk = PlayerOf(e.Inflictor);
			if (!rk && e.Thing.target && e.Thing.target.player) rk = e.Thing.target;
			RankKill(e.Thing, rk);
		}
		if (e.Thing && bfScanned)
		{
			Actor k = PlayerOf(e.Inflictor);
			if (!k && e.Thing.target && e.Thing.target.player) k = e.Thing.target;
			BfKill(e.Thing, k);
		}
	}

	private void Death(Actor a, Actor killer)
	{
		let w = RSQMB_Ward(a.FindInventory("RSQMB_Ward"));
		if (w && w.boss && !w.boss.done) { if (w.boss.EpiHold()) return; BossDied(w.boss, killer); return; }   // bigkit.zs: an epilogue
		let t = RSQMB_Thrall(a.FindInventory("RSQMB_Thrall"));
		if (!t || !t.boss || t.boss.done) return;
		let b = t.boss;
		int i = b.thr.Find(a);
		if (i >= b.thr.Size() || b.thrState[i] != RSQMB_Boss.ST_ALIVE) return;
		b.thrState[i] = RSQMB_Boss.ST_DEAD;
		// (imp/shotx: its marker plays it as it explodes, the original's way: fx.zs RSQMB_ThrallFx)
		ThrallKilled(b, i, a, killer);     // fight.zs: its power lost
		if (debug) Console.Printf("RSQMB thrall %d of boss %d died (killer %s) living %d", i, b.idx, killer ? "player" : "none", b.Living());
	}

	// a living thrall destroyed without dying (removed by a script, gibbed away): counted as killed
	void ThrallGone(RSQMB_Boss b, int i)
	{
		if (debug) Console.Printf("RSQMB thrall %d of boss %d gone without dying: counted as killed", i, b.idx);
		ThrallKilled(b, i, null, null);
	}

	void BossDied(RSQMB_Boss b, Actor killer)
	{
		if (b.done) return;
		// A BOSS THAT DIES IS A WIN, WHOEVER STRUCK LAST (owner 2026-12-15 19:57: "minibosses and big bosses leave a kiosk
		// if they die"; his Tutorial fight's Boss died and left its legendary and no kiosk). The win, its 1UP crate and its
		// kiosk were given only when the killing blow was traced to a player: a Boss finished by anything else (a thrall's
		// death blast, a barrel, another monster, damage with no source) died with no killer, and the win's rewards were
		// skipped while BD22 VR Reloaded, which saw a miniboss die, dropped its legendary. Now a Boss that dies with no
		// player on the blow is the win of the nearest living player.
		if (!killer || !killer.player)
		{
			double best = 1e30;
			for (int k = 0; k < MAXPLAYERS; k++)
			{
				if (!playeringame[k] || !players[k].mo || players[k].mo.health <= 0) continue;
				double d = b.mb ? b.mb.Distance3D(players[k].mo) : 0;
				if (d < best) { best = d; killer = players[k].mo; }
			}
			if (debug) Console.Printf("RSQMB boss %d died with no player on the killing blow: the win goes to %s", b.idx, killer ? "the nearest player" : "nobody (no living player)");
		}
		b.Finish();
		FxBossDied(b);
		FightDeath(b);     // fight.zs: the map-wide wave in its colour, then the re-roll
		BfPayoff(b, killer);
		SceneMusic(false);   // the fight is over: the level music crossfades back (bossfight.zs)
		// one row, "Miniboss Called": 3x the kill (owner 11-10: "one reward"). Every miniboss is a called-in one now (the
		// classic pick, which paid "Miniboss" at 1x, was cut 2026-11-12).
		if (killer) Award(killer, "Miniboss Called", 1500);
		TierUpOnKill(b, killer);   // tierup.zs: Miniboss Kills Tier Up Monsters (owner 11-15 19:41)
		if (debug) Console.Printf("RSQMB boss %d died (killer %s)", b.idx, killer ? "player" : "none");
	}

	transient RSQMB_SwapCatch swapCatch;
	// LEGENDOOM'S AFTER-IMAGES (owner 2026-11-22: "the legendoom lighting effect ... a hit on my pc"). LegenDoom 3.0 (its own
	// pk3, not edited) gives every transformed legendary monster a ghost every tic (LEGENDMON.acs, the
	// LDLegendaryMonsterVisualEffectMaker): a fading copy, LDLegendaryMonsterVisualEffectStandard or one of its colours, each
	// with a flicker light of 80 to 100 (lights/monsters.light) for its 4 to 5 tics, so about 5 lights on every such monster
	// at once. Boss Effects Light keeps the ghosts of two tics in four (the tics whose bit 1 is clear: both of LegenDoom's
	// alternating shades still show) and ends the others the tic they spawn: about half the ghosts and half the lights, on
	// every legendary (the ghost carries no master, so whose it is cannot be told). Full: every one, as LegenDoom draws it.
	// Found by name: without LegenDoom there is no such class and nothing is looked at.
	transient bool ldGhostLooked;
	transient class<Actor> ldGhost;
	override void WorldThingSpawned(WorldEvent e)
	{
		MbSpawnedOwn(e);
		if (!hGot) MbGet();
		if (hThr) hThr.MbSpawned(e);
	}
	private void MbSpawnedOwn(WorldEvent e)
	{
		if (e.Thing && e.Thing.bISMONSTER) DirBorn(e.Thing);   // rank.zs: the kept list of the map's monsters
		if (e.Thing && e.Thing.bISMONSTER && bosses.Size()) BigAdopt(e.Thing);   // bigkit.zs
		if (!ldGhostLooked)
		{
			ldGhostLooked = true;
			Name gn = 'LDLegendaryMonsterVisualEffectStandard';
			class<Actor> gc = gn;
			ldGhost = gc;
		}
		if (ldGhost && e.Thing && (level.maptime & 2) != 0 && e.Thing is ldGhost && FxLight())
		{
			// gone at once and unseen: hidden, and into the engine's Null state (TNT1, no light; it ends itself next tic).
			// Not destroyed here, so every other mod's WorldThingSpawned still gets a live e.Thing
			e.Thing.bInvisible = true;
			e.Thing.SetStateLabel("Null");
			return;
		}
		// a swapped set-piece body has been past Champions' handler now: its temporary NullToken off (carry.zs)
		if (!swapCatch) swapCatch = RSQMB_SwapCatch.Get();
		if (swapCatch && swapCatch.nullTemp.Size()) swapCatch.TakeNull(e.Thing);
	}
	// ---- RSQ_Score, by name: the awards (Score's own rows read Miniboss through its service) ----------
	void Award(Actor who, String label, int points)
	{
		if (!scoreOn || !who || !who.player) return;
		if (!svcChecked) FindServices();
		if (scoreSvc) scoreSvc.GetInt("award", label, points, 0, who);
		if (debug) Console.Printf("RSQMB award \"%s\" %d -> %s", label, points, scoreSvc ? "RS_ScoreService" : "(no Score)");
	}

	// ---- console doors ----------------------------------------------------------------------
	//   netevent rsqmb_state     prints every miniboss
	//   netevent rsqmb_callin    calls a full Bossfight meter in (bossfight.zs CallIn)
	//   netevent rsqmb_fill <permille>  sets the meter (test; 1000 = full now)
	//   netevent rsqmb_exfill <permille>  sets the Big Boss bar (test; -1 = +25%, 1000 = full now: bigboss.zs)
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name ~== "rsqmb_state") { PrintState(); BfState(); }
		else if (e.Name ~== "rsqmb_callin") CallIn(e.Player, e.Args[0] == 1);
		else if (e.Name ~== "rsqmb_exfill") ExFillTest(e.Player, e.Args[0]);
		else if (e.Name ~== "rsqmb_fill")
		{
			// test door: the meter to Args[0] permille (1000: full now)
			let m = MeterOf(players[e.Player].mo, true);
			if (m) { m.ready = false; m.fill = clamp(e.Args[0], 0, 999); if (e.Args[0] >= 1000) Ready(m); }
		}
	}

	void PrintState()
	{
		if (debug && costTics > 0)
			Console.Printf("RSQMB cost: %.4f ms/tic script over %d tics, particles %.1f/tic, one-shot sprites %.1f/tic shown (peak %d, pool %d), %.1f moves/tic, %d spawned",
				costMs / costTics, costTics, fxParticles / double(costTics), fxShown / double(costTics), fxPeak, fxp ? fxp.pool.Size() : 0,
				fxWrites / double(costTics), fxSpawned);
		costMs = 0; costTics = 0; fxParticles = 0; fxShown = 0; fxWrites = 0; fxSpawned = 0; fxPeak = 0;
		Console.Printf("RSQ_Miniboss: %d miniboss(es), SlowMo %s, Score %s",
			bosses.Size(), Loaded("RSQSM_Service") ? "yes" : "no", Loaded("RS_ScoreService") ? "yes" : "no");
		for (int i = 0; i < bosses.Size(); i++)
		{
			let b = bosses[i];
			if (!b) continue;
			String pw = "";
			for (int k = 0; k < b.powers.Size(); k++) pw = pw .. (k ? "," : "") .. b.powers[k];
			Console.Printf("  boss %d %s hp %d/%d lives %d living %d/%d invuln %d takes %.2f (thralls x%.2f) scale x%.2f tough %.2f out %.2f powers [%s]%s",
				i, b.mb ? b.mb.GetClassName() : 'gone', b.mb ? b.mb.health : 0, b.maxHP, b.lives, b.Living(), b.total,
				max(0, b.invulUntil - level.maptime), b.TakeFactorData(), b.ThrallFactor(), b.mbK > 0 ? b.mbK : MB_SCALE,
				b.toughness, b.outMult, pw, b.done ? " DONE" : "");
		}
	}
}
