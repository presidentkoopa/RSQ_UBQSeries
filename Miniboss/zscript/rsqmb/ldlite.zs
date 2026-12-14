// ============================================================================
// RSQ_Miniboss -- YHOLL'S LEGENDOOM LITE, BUILT IN (owner 2026-11-23 05:52: "we will need to build legendoomlite into
// minibosses as well and have it standdown when legendoom itself loaded").
//
//   HIS DECORATE, HIS CLASS NAMES  decorate/ldlite/, filter/*/decorate.txt: his actors, generated from original/LegenDoomLite
//                   by tools/gen_ldlite.py. Every class keeps his name, which is LegenDoom's: so every RSQ mod, Champions and
//                   BD22 VR Reloaded see a Lite legendary by the names they already look for (LDLegendaryMonsterToken,
//                   LDLegendaryMonsterTransformed, ...).
//   HIS ACS, HERE   his LEGNDLIB library is not built in this pack (no ACS compiler in the RSQ tools). What it did is below,
//                   called from his DECORATE through RSQLDL_* functions on two ZScript bases (his LDCustomFunction now
//                   inherits RSQMB_LDLFn, his LDMaxHax RSQMB_LDLHax):
//                     LDWorldInit (OPEN)   RSQMB_LDLHandler: the choosers for this skill a tic into the map (4 more with
//                                          Shades of Doom), again every rsqmb_ldl_legendarynightimer s with Legendaries
//                                          Over Time
//                     LDMonsterInit        RSQMB_LDLMon, an item on the monster instead of an ACS loop a tic per monster
//                     Draw_Pentagram       RSQMB_LDLPenta, the same circle and star of particles, the same fade
//                     PlayerCount, LD_*    RSQLDL_Players(); his cvars read in DECORATE (GetCVar), renamed rsqmb_ldl_*
//                     the compat checks    his DRLA, Guncaster and Hideous Destructor branches are dropped (2026-12-07:
//                                          tools/gen_ldlite.py nocompat); Shades of Doom's is kept (RSQMB_LDL.Compat(4))
//   STANDS DOWN     while LegenDoom itself is loaded (its LD_legendarymonsters cvar or its LDPistol class exists): no
//                   chooser is spawned, so nothing here runs. LegenDoom's own copies of the shared classes are the ones in
//                   use then (the engine keeps the first definition and renames ours with a warning: "Tried to define class
//                   ... more than once"), and the cvars, sounds, menu and LANGUAGE ids here are RSQ's own, so nothing of
//                   LegenDoom's is replaced. Switch: LegenDoom Lite (rsqmb_ldl, on).
//   THE LIGHTS      (owner: "you are free to optimize the dynamic lights") every evolved legendary left an afterimage each
//                   tic, each with its own flickering light for about 8 tics: some 8 dynamic lights a legendary. The
//                   afterimages keep their look and lose their light; the monster carries ONE light of the same
//                   definition (his GLDEFS, GLDEFS.ldlite, attached by name), from its transformation to its death.
// Rig only once shown; until then code only.
// ============================================================================

class RSQMB_LDL play
{
	static bool LegenDoomHere()
	{
		if (RSQMB_CvKeep.Find("LD_legendarymonsters")) return true;
		String n = "LDPistol";
		class<Actor> c = n;
		return c != null;
	}
	static bool On() { let c = RSQMB_CvKeep.Find("rsqmb_ldl"); return !c || c.GetBool(); }
	static int CI(String n, int d) { let c = RSQMB_CvKeep.Find(n); return c ? c.GetInt() : d; }
	static double CF(String n, double d) { let c = RSQMB_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static bool Has(String n) { class<Actor> c = n; return c != null; }
	// his compat check (he spawned one of a mod's actors to see if it existed), the one kept: 4 Shades of Doom. (1 DRLA,
	// 2 Guncaster and 3 Hideous Destructor went 2026-12-07 with their branches.)
	static int Compat(int w)
	{
		if (w == 4) return Has("DeadCyanZombieman2") ? 1 : 0;
		return 0;
	}
	static int Players() { int n = 0; for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i]) n++; return n; }

}

// his LDCustomFunction's base: what his CustomInventory pickups called in ACS (self is the monster picking it up)
class RSQMB_LDLFn : CustomInventory
{
	action int RSQLDL_Players() { return RSQMB_LDL.Players(); }
	action void RSQLDL_Init()
	{
		if (!self.FindInventory("RSQMB_LDLMon")) self.GiveInventoryType("RSQMB_LDLMon");
	}
	action void RSQLDL_Pentagram(double diam, int r, int g, int b)
	{
		let p = RSQMB_LDLPenta(Actor.Spawn("RSQMB_LDLPenta", self.pos, ALLOW_REPLACE));
		if (p) { p.rad = diam; p.col = (r << 16) | (g << 8) | b; }
	}
	// HIS AFTERIMAGE ALTERNATOR, A FIELD (performance, owner 2026-12-03; DECISIONS_2026-11-27 #56; tools/gen_ldlite.py writes
	// the call). He kept "which shade next" as an item on the monster: JumpIfInventory, then Give (a spawn) or Take, every
	// tic of an evolved legendary. The monster's RSQMB_LDLMon holds it now: the answer is "had it" and it flips, as before.
	// A monster without one (made legendary some other way): his item, as before.
	action bool RSQLDL_Alt()
	{
		// Afterimage Alternator Field off (rsqmb_trim_alternator): his item, as before
		let mon = rsqmb_trim_alternator ? RSQMB_LDLMon(self.FindInventory("RSQMB_LDLMon")) : null;
		if (!mon)
		{
			bool had = self.CountInv("LDLegendaryMonsterVisualEffectAlternator") > 0;
			if (had) self.TakeInventory("LDLegendaryMonsterVisualEffectAlternator", 1);
			else self.GiveInventory("LDLegendaryMonsterVisualEffectAlternator", 1);
			return had;
		}
		if (self.CountInv("LDLegendaryMonsterVisualEffectAlternator") > 0)
		{
			// a save from before: its item becomes the field
			self.TakeInventory("LDLegendaryMonsterVisualEffectAlternator", 1);
			mon.altHad = true;
		}
		bool had = mon.altHad;
		mon.altHad = !had;
		return had;
	}
	// HIS RED AFTERIMAGE, NOT MADE WHERE IT WOULD BE HIDDEN (performance, owner 2026-12-03; DECISIONS_2026-11-27 #55). With
	// Boss Effects on Light, RSQMB_Handler.WorldThingSpawned (handler.zs) hides this ghost and ends it the tic it spawns in
	// every tic whose bit 1 is set. In those tics it is not made at all; the engine's one spawn roll it took is still
	// taken. Every other tic, and on Full: his spawn, unchanged. Nothing seen changes.
	action void RSQLDL_GhostStd()
	{
		if (rsqmb_trim_ghosts && (level.maptime & 2) != 0 && RSQMB_Handler.FxLight()) { random[SpawnActor](0, 255); return; }   // Skip Hidden Afterimages (rsqmb_trim_ghosts)
		self.A_SpawnItemEx("LDLegendaryMonsterVisualEffectStandard", -1,0,0, 0,0,0, 0, SXF_NOCHECKPOSITION | SXF_TRANSFERSPRITEFRAME | SXF_TRANSFERSCALE | SXF_TRANSFERALPHA);
	}
}
// his LDMaxHax's base (the choosers and the loot): the compat checks
class RSQMB_LDLHax : Actor
{
	action int RSQLDL_Players() { return RSQMB_LDL.Players(); }
}

// his LDMonsterInit, on the monster
class RSQMB_LDLMon : Inventory
{
	int spawnHp, realHp;
	bool started, evolved, ended;
	bool altHad;   // his LDLegendaryMonsterVisualEffectAlternator (RSQMB_LDLFn.RSQLDL_Alt)
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.UNCLEARABLE; }

	void Start()
	{
		started = true;
		let o = Owner;
		if (o.CountInv("LDLegendaryMonsterToken") > 0) { ended = true; return; }
		o.GiveInventory("LDLegendaryMonsterToken", 1);
		if (RSQMB_LDL.CI("rsqmb_ldl_legendarydebug", 0)) Console.Printf("\cdLD DEBUG\c-: \ca%s\c- has been \cdLEGENDARIFIED\c-", o.GetClassName());
		spawnHp = o.SpawnHealth();
		realHp = spawnHp;
		if (!RSQMB_LDL.Has("DRPGLegenDoomActive"))
		{
			// his integer sums: a 300 cvar is x3
			if (o.bBOSS) spawnHp *= RSQMB_LDL.CI("rsqmb_ldl_legendaryhealthboss", 200) / 100;
			else spawnHp *= RSQMB_LDL.CI("rsqmb_ldl_legendaryhealth", 300) / 100;
			o.health = spawnHp;
		}
	}

	// THE AFTERIMAGE MAKER, KEPT (performance, 2026-11-27). His LDMonsterInit gave an evolved legendary a fresh
	// LDLegendaryMonsterVisualEffectMaker every tic: GiveInventory spawned an item actor, ran its Pickup chain on the monster
	// (CustomInventory.TryPickup -> CallStateChain) and left the item to tick once more and be destroyed: a spawn and a
	// destroy a tic for every evolved legendary, each seen by every mod's WorldThingSpawned. Now each legendary makes ONE
	// maker, the first time it needs it, keeps it out of the world (unlinked, not a pickup, in a statnum the engine never
	// ticks, as fx.zs keeps its pool) and runs that maker's own Pickup chain on the monster each tic with the same call
	// TryPickup made. The chain's actions run with the monster as self exactly as before: the same afterimage, the same
	// alternator, the same particles, the same random numbers, in the same order. A maker that cannot be made: the old way.
	// Test comparator: the scratchpad's agents/rsqmb/maker_cmp.zs (side by side with the old way).
	CustomInventory maker;
	const MAKER_STAT = 28;     // below STAT_FIRST_THINKING (32): never ticked (fx.zs RSQMB_Fx.STAT_FX is 29)
	void MakerRun(Actor o)
	{
		if (!maker || maker.bDestroyed)
		{
			class<Inventory> mc = "LDLegendaryMonsterVisualEffectMaker";
			if (mc) maker = CustomInventory(Actor.Spawn(mc));     // where GiveInventory spawned it, (0, 0, 0)
			if (maker)
			{
				maker.ClearCounters();
				maker.bSpecial = false;
				maker.A_ChangeLinkFlags(1, 1);
				maker.ChangeStatNum(MAKER_STAT);
			}
		}
		if (!maker) { o.GiveInventory("LDLegendaryMonsterVisualEffectMaker", 1); return; }
		maker.CallStateChain(o, maker.FindState("Pickup"));
	}
	override void OnDestroy()
	{
		if (maker) { maker.Destroy(); maker = null; }
		super.OnDestroy();
	}

	override void DoEffect()
	{
		super.DoEffect();
		let o = Owner;
		if (!o || ended) return;
		if (!started) { Start(); if (ended) return; }
		int hp = o.health;
		if (evolved) MakerRun(o);
		else if (hp > 0 && hp <= spawnHp / 2)
		{
			o.health = spawnHp;
			if (o.bBOSS) { o.GiveInventory("LDLegendaryMonsterBossStatBoost", 1); o.DamageMultiply = RSQMB_LDL.CF("rsqmb_ldl_legendarydamageboss", 1.5); }
			else { o.GiveInventory("LDLegendaryMonsterStatBoost", 1); o.DamageMultiply = RSQMB_LDL.CF("rsqmb_ldl_legendarydamage", 2.0); }
			evolved = true;
			Glow(o, true);
		}
		if (o.health <= 0)
		{
			ended = true;
			Glow(o, false);
			bool boss = o.bBOSS;
			String pre = boss ? "rsqmb_ldl_bosshealthtier" : "rsqmb_ldl_healthtier";
			int tier = 0;
			for (int k = 5; k >= 1; k--) if (realHp >= RSQMB_LDL.CI(pre .. k, 0)) { tier = k; break; }
			Toss(o, String.Format(boss ? "LDLiteBossTier%dItem" : "LDLiteTier%dItem", tier));
			o.GiveInventory("LDLegendaryMonsterDed", 1);
			if (maker) { maker.Destroy(); maker = null; }   // its afterimages are over (MakerRun)
		}
	}

	// his TossItem: 4 units right and forward, 24 up, thrown 8 units a tic the way it faced
	static void Toss(Actor o, String item)
	{
		class<Actor> c = item;
		if (!c) return;
		let a = Actor.Spawn(c, o.pos + (4, 4, 24), ALLOW_REPLACE);
		if (!a) return;
		a.angle = o.angle;
		a.vel = (cos(o.angle) * 8, sin(o.angle) * 8, -4);
	}

	// ONE LIGHT ON THE MONSTER, the one his afterimages carried for its colour (his VisualEffectMaker's order of tests)
	static void Glow(Actor o, bool on)
	{
		if (!on) { RSQMB_FakeLights.Remove(o, 'RSQMB_LDLGlow'); return; }
		static const String COL[] = { "DarkRed", "Red", "Orange", "Yellow", "DarkGreen", "Green", "Cyan", "Blue", "Indigo", "Violet",
			"Pink", "Magenta", "Black", "Grey", "White", "Bronze", "Silver", "Gold" };
		// Fake Lights (RSQ Glow In The Dark): the same light's colour, sizes and flicker, read off GLDEFS.ldlite, as a fake
		static const int FCOL[] = { 0x800000, 0xFF0000, 0xFF9936, 0xFFDE00, 0x008000, 0x00FF00, 0xBAFFFF, 0x5959FF, 0x9E80FC, 0x800080,
			0xFF828F, 0xFF0080, 0x666666, 0xBFBFBF, 0xFFFFFF, 0x9C6640, 0xCFFFFF, 0xFFED00 };
		static const int FKIND[] = { 2, 2, 3, 1, 2, 2, 2, 2, 2, 2, 1, 2, 1, 2, 1, 1, 1, 1 };   // 1 pulse, 2 flicker, 3 random flicker
		static const double FPRM[] = { 0.1, 0.1, 0.01, 0.1, 0.1, 0.1, 0.3, 0.3, 0.3, 0.1, 3.5, 0.1, 5.0, 0.1, 1.0, 1.0, 1.0, 1.0 };
		String ln = "LDMonsterGlowStandard1";
		int fi = -1;
		for (int i = 0; i < COL.Size(); i++)
		{
			String tn = "champion_" .. COL[i] .. "Token";
			class<Inventory> tc = tn;
			if (tc && o.FindInventory(tc)) { ln = "LDMonsterGlow" .. COL[i]; fi = i; break; }
		}
		bool ok;
		if (RSQMB_FakeLights.On())
			ok = fi < 0 ? RSQMB_FakeLights.Attach(o, 'RSQMB_LDLGlow', DynamicLight.FlickerLight, 0xB30000, 80, 100, 0, (0, 0, 0), 0.3)
				: RSQMB_FakeLights.Attach(o, 'RSQMB_LDLGlow', FKIND[fi], FCOL[fi], fi == 2 ? 50 : 80, fi == 2 ? 140 : 100, 0, (0, 0, 0), FPRM[fi]);
		else ok = o.A_AttachLightDef('RSQMB_LDLGlow', ln);   // his GLDEFS light (GLDEFS.ldlite), by its name
		if (RSQMB_LDL.CI("rsqmb_ldl_legendarydebug", 0)) Console.Printf("RSQMB LegenDoom Lite: %s glows %s (%s)", o.GetClassName(), ln, ok ? "attached" : "NOT attached");
	}
}

// his Draw_Pentagram: a circle of 360 points and a five-line star, the monster's diameter x 2 wide, fading in over ~13 tics
// and out over ~127, where the monster transformed
class RSQMB_LDLPenta : Actor
{
	double rad;
	int col, alpha;
	bool fading;
	Default { +NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +NOTIMEFREEZE; RenderStyle "None"; }
	override void PostBeginPlay() { super.PostBeginPlay(); alpha = 1; }
	// (performance, owner 2026-12-03; DECISIONS_2026-11-27 #53, "every other tic with double particle life") he drew all
	// ~700 points every tic, each shown one tic (its fade step 1.0 ends it at the next particle pass). Now they are drawn
	// every other tic and each is shown two tics at its alpha (life 2, no fade): the same points, sizes, colour and
	// brightness on screen at every moment, half the particle calls. The fade in and out still steps every tic, so it
	// lasts as long; the alpha a mote shows is the one of the tic it was drawn.
	// Pentagram Every Other Tic off (rsqmb_trim_pentagram): his every tic, each mote one tic, as before
	bool held;
	void Pt(double x, double y)
	{
		// (17.3 has no absolute-position flag: without SPF_RELPOS the offsets are world axes from this actor)
		if (held)
			A_SpawnParticle(col, SPF_FULLBRIGHT, 2, random[rsqldl](1, 3), 0, x - pos.x, y - pos.y, 0,
				0, 0, 0, 0, 0, 0, alpha / 255.0, 0);
		else
			A_SpawnParticle(col, SPF_FULLBRIGHT, random[rsqldl](5, 7), random[rsqldl](1, 3), 0, x - pos.x, y - pos.y, 0,
				0, 0, 0, 0, 0, 0, alpha / 255.0, 1.0);
	}
	void Draw()
	{
		for (int k = 360; k > 0; k--) Pt(pos.x + cos(k) * rad, pos.y + sin(k) * rad);
		double px[5], py[5];
		for (int k = 5; k > 0; k--) { px[k - 1] = pos.x + cos(72.0 * k) * rad; py[k - 1] = pos.y + sin(72.0 * k) * rad; }
		int p1 = 0, p2 = 2;
		int n = int(rad * 1.9);
		for (int k = 0; k < 5; k++)
		{
			double vec = VectorAngle(px[p2] - px[p1], py[p2] - py[p1]);
			for (int l = n; l > 0; l--) Pt(px[p1] + l * cos(vec), py[p1] + l * sin(vec));
			p1 = p2; p2 = (p1 + 2) % 5;
		}
	}
	int drawn;
	override void Tick()
	{
		if (rad <= 0) { Destroy(); return; }
		held = rsqmb_trim_pentagram;
		if (!held || !(drawn++ & 1)) Draw();
		if (!fading) { alpha += 20; if (alpha > 255) { alpha = 255; fading = true; } }
		else { alpha -= 2; if (alpha < 2) { Destroy(); return; } }
	}
}

// his LDWorldInit
class RSQMB_LDLHandler : EventHandler
{
	int initAt, nextAt;
	bool standDown;   // LegenDoom itself is loaded: nothing here runs
	override void WorldLoaded(WorldEvent e)
	{
		initAt = 0; nextAt = 0; standDown = false;
		if (!RSQMB_LDL.On()) return;
		if (RSQMB_LDL.LegenDoomHere())
		{
			standDown = true;
			if (RSQMB_LDL.CI("rsqmb_ldl_legendarydebug", 0) || RSQMB_LDL.CI("rsqmb_debug", 0)) Console.Printf("RSQMB LegenDoom Lite: LegenDoom is loaded, standing down");
			return;
		}
		initAt = 1 + (RSQMB_LDL.Compat(4) ? 4 : 0);
	}
	override void WorldTick()
	{
		int now = level.maptime;
		if (initAt > 0 && now >= initAt)
		{
			initAt = 0;
			Choose();
			if (RSQMB_LDL.CI("rsqmb_ldl_legendarynightmare", 0)) nextAt = now + 35 * max(1, RSQMB_LDL.CI("rsqmb_ldl_legendarynightimer", 60));
		}
		if (nextAt > 0 && now >= nextAt)
		{
			nextAt = 0;
			if (RSQMB_LDL.On() && RSQMB_LDL.CI("rsqmb_ldl_legendarynightmare", 0))
			{
				Choose();
				nextAt = now + 35 * max(1, RSQMB_LDL.CI("rsqmb_ldl_legendarynightimer", 60));
			}
		}
		// LEGENDARIES OVER TIME TURNED ON MID-MAP (2026-12-07, owner: "why don't the options work?"): his timer was set only
		// as the map began, so the row did nothing until the next map. Asked once a second while no timer runs.
		if (nextAt == 0 && initAt == 0 && !standDown && now % 35 == 17 && RSQMB_LDL.On() && RSQMB_LDL.CI("rsqmb_ldl_legendarynightmare", 0))
			nextAt = now + 35 * max(1, RSQMB_LDL.CI("rsqmb_ldl_legendarynightimer", 60));
	}
	void Choose()
	{
		static const String CH[] = { "LDLegendaryMonsterChooserEasy", "LDLegendaryMonsterChooserNormal", "LDLegendaryMonsterChooserHard",
			"LDLegendaryMonsterChooserUV", "LDLegendaryMonsterChooserNightmare", "LDLegendaryMonsterChooserNightmare",
			"LDLegendaryMonsterChooserNightmare", "LDLegendaryMonsterChooserNightmare" };
		int skill = G_SkillPropertyInt(SKILLP_ACSReturn);
		let dr = RSQMB_CvKeep.Find("DRLA_is_monsters_loaded");
		if (dr && dr.GetInt() && skill == 7) skill = 2;
		skill = clamp(skill, 0, CH.Size() - 1);
		class<Actor> c = CH[skill];
		if (!c) return;
		// his grid: each chooser reaches 16384 (a cube), 4 x 4 x 4 of them cover the whole map
		int n = 0;
		for (int x = -32768; x < 32768; x += 16384)
			for (int y = -32768; y < 32768; y += 16384)
				for (int z = -32768; z < 32768; z += 16384)
					if (Actor.Spawn(c, (x, y, z), ALLOW_REPLACE)) n++;
		if (RSQMB_LDL.CI("rsqmb_ldl_legendarydebug", 0) || RSQMB_LDL.CI("rsqmb_debug", 0)) Console.Printf("RSQMB LegenDoom Lite t%d: %d choosers (%s)", level.maptime, n, CH[skill]);
	}
}
