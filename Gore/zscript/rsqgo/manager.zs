// ============================================================================
// RSQGO_Manager -- RSQ Gore's one event handler (design/GORE_SYSTEM_DESIGN.md section 2.2). PHASE 1.
//
//   - THE TAKEOVER. CheckReplacement swaps a Brutal Doom / XMVE gore class for our card class (cards.zs) by name: one
//     map read per spawn (RSQGO_Data.byName, keyed by the class name), only while rsqgo_on is true, never IsFinal (the
//     engine then asks again about our class, which is in no table, so it spawns as is). A class not in the generated
//     table stays BD's. With rsqgo_on off, or without BD, no gore changes at all (RSQ FX and Monster Rounds keep their
//     own switches: 2026-12-12 code read).
//   - THE PLAYSIM QUEUE (saved): actors that must appear later and identically on every machine: BD's floor spot where
//     a drop lands, BD's liquid spot, BD actors a blood spawns after a delay, screen blood given when a drop is in the
//     air. Walked once a tic; no ThinkerIterator, no BlockThingsIterator.
//   - THE COSMETIC SCHEDULE (transient, per machine): particles that start later (a child spawned 2 tics after its
//     parent, the splash where a drop lands, a trail laid one particle a tic) and landing sounds.
//   - BUDGETS (emit.zs): live particles under rsqgo_part_* percent of r_maxparticles; spray density by distance to
//     this machine's camera; the frame-time guard (Quest preset).
//   - rsqgo_debug: one console line every 350 tics.
//
// THE TWO TIERS (section 2.1). Anything that is an actor is decided identically on every machine: server cvars,
// random[RSQGO_Play], positions from geometry traces. Particles may differ per machine and never spawn an actor. User
// cvars are read for cosmetics, and for screen blood only per receiving player (userinfo is the same on every machine).
// ============================================================================

class RSQGO_Manager : EventHandler
{
	// Parking (section 2.4): a thinker in a statnum below STAT_FIRST_THINKING (32) is never ticked. The series' map:
	// 28-30 are taken (Miniboss fx.zs 29, VisualRewards 30); RSQ Gore takes these two (used from phase 2 on).
	const STAT_PARKED_ACTOR = 26;    // landed spots, pools, meat, limbs, casings
	const STAT_PARKED_VT    = 27;    // VisualThinkers drawn by the cosmetic emitter
	const DEBUG_EVERY = 350;

	// THE ENGINE NEVER CLEARS A PARKED ACTOR'S INTERPOLATION (owner 2026-12-08: "as soon as the gore lands it starts going
	// bananas", twitching and bouncing in place). p_tick.cpp clears every actor's Prev once a tic with an all-statnum
	// iterator, but that walk starts at STAT_FIRST_THINKING (dthinker.cpp FThinkerIterator): statnum 26 is never visited.
	// A piece parked on the tic it landed kept where it was a tic before (81 of 148 parked pieces, up to 15 units off, on
	// the rig) and the renderer drew it sliding between the two by the tic fraction on every frame, forever. Every park
	// clears it now (chunks.zs Park, residue.zs, fx.zs). A parked piece a lift, door or 3D floor carries
	// (MOVEWITHSECTOR) is cleared here while any sector mover runs and on the tic after: WorldTick runs after p_tick.cpp's
	// clear and before the movers, the engine's own point in the tic, so it rides smoothly and stops clean.
	//
	// 2026-12-12 code read: this was "any SectorEffect exists, so walk every parked actor". A perpetual lift
	// (Plat_PerpetualRaise), a lift or crusher stopped in stasis, stays a SectorEffect for the whole map, so on such maps
	// all of statnum 26 (up to ~1,500 spots, meat, casings and marks) was walked every tic for the few pieces on the
	// mover. Now only sectors whose floor or ceiling height CHANGED since the last WorldTick are swept (a move in the
	// tic before: exactly the tics whose Prev would be stale), through their own thing lists: the sector, the sectors
	// across its lines (the engine moves every thing whose box TOUCHES the sector, so a piece on the edge whose middle
	// is outside rides too), and for a 3D floor's control sector the sectors it is drawn in. A mover that finished and
	// went away is still checked once more (swSec keeps its last heights), so the last step is cleared too.
	transient Array<int> swSec;             // sectors watched last tic (a mover's sector)
	transient Array<double> swF;            // their floor heights then
	transient Array<double> swC;            // and ceiling heights
	transient Map<int, int> swSeen;         // sectors with a mover this tic
	transient Map<int, int> swDone;         // sectors swept this tic
	transient Array<int> x3Model;           // 3D floors: a control sector ...
	transient Array<int> x3Target;          // ... and a sector it is drawn in (built once a level)
	transient bool x3Built;
	transient ThinkerIterator swIt;

	void SweepParked()
	{
		// sectors with a mover now
		swSeen.Clear();
		// 2026-12-12 code read: one iterator for the level, rewound each tic (was a new one every tic)
		// 2026-12-22: movers only. Every blinking, glowing or flickering light is a SectorEffect too, and each was looked
		// at every tic for the whole map (doom2 MAP15: 0.1 ms a tic) though no light moves a floor
		if (!swIt) swIt = ThinkerIterator.Create('Mover', Thinker.STAT_SECTOREFFECT);
		else swIt.Reinit();
		let mi = swIt;
		SectorEffect se;
		while (se = SectorEffect(mi.Next()))
		{
			Sector s = se.GetSector();
			if (s) swSeen.Insert(s.sectornum, 1);
		}
		if (swSec.Size() == 0 && swSeen.CountUsed() == 0) return;
		swDone.Clear();
		// watched last tic: swept if it moved since; kept while a mover is still on it
		Array<int> keep;
		Array<double> kF;
		Array<double> kC;
		for (int i = 0; i < swSec.Size(); i++)
		{
			int n = swSec[i];
			if (n < 0 || n >= level.sectors.Size()) continue;
			Sector s = level.sectors[n];
			double f = s.CenterFloor(), c = s.CenterCeiling();
			if (f != swF[i] || c != swC[i]) SweepMover(s);
			if (swSeen.CheckKey(n))
			{
				keep.Push(n); kF.Push(f); kC.Push(c);
				swSeen.Remove(n);
			}
		}
		// a mover new this tic: swept once (cheap, and it may have moved already)
		MapIterator<int, int> si;
		si.Init(swSeen);
		while (si.Next())
		{
			int n = si.GetKey();
			if (n < 0 || n >= level.sectors.Size()) continue;
			Sector s = level.sectors[n];
			SweepMover(s);
			keep.Push(n); kF.Push(s.CenterFloor()); kC.Push(s.CenterCeiling());
		}
		swSec.Move(keep);
		swF.Move(kF);
		swC.Move(kC);
	}

	// a moved sector: its parked actors, the ones across its lines, and those in the sectors its 3D floor is drawn in
	private void SweepMover(Sector s)
	{
		PrMover(s);                             // 2026-12-22 (prests.zs): what sleeps on it wakes
		bool bd = BdHere();                     // nothing below parks without Brutal Doom
		if (bd) SweepNear(s);
		if (!x3Built)
		{
			x3Built = true;
			x3Model.Clear();
			x3Target.Clear();
			for (int i = 0; i < level.sectors.Size(); i++)
			{
				Sector t = level.sectors[i];
				int k = t.Get3DFloorCount();
				for (int j = 0; j < k; j++)
				{
					F3DFloor ff = t.Get3DFloor(j);
					if (ff && ff.model) { x3Model.Push(ff.model.sectornum); x3Target.Push(i); }
				}
			}
		}
		for (int i = 0; i < x3Model.Size(); i++)
			if (x3Model[i] == s.sectornum)
			{
				PrMover(level.sectors[x3Target[i]]);
				if (bd) SweepNear(level.sectors[x3Target[i]]);
			}
	}

	private void SweepNear(Sector s)
	{
		SweepSec(s);
		for (int i = 0; i < s.lines.Size(); i++)
		{
			Line l = s.lines[i];
			if (l.frontsector && l.frontsector != s) SweepSec(l.frontsector);
			if (l.backsector && l.backsector != s) SweepSec(l.backsector);
		}
	}

	// the families that park (a statnum is not readable from ZScript); one still ticking was cleared by the engine
	// this tic already and nothing has moved it since, so clearing it again changes nothing
	private void SweepSec(Sector s)
	{
		if (swDone.CheckKey(s.sectornum)) return;
		swDone.Insert(s.sectornum, 1);
		for (Actor a = s.thinglist; a; a = a.snext)
		{
			if (a is 'RSQGO_Chunk' || a is 'RSQGO_ResActor' || a is 'RSQFX_Mark') a.ClearInterpolation();
			// 2026-12-12 (upkeep.zs): Brutal Doom's parked still things and emitters, and its dozing dust, ride too. A
			// still thing or an emitter ticks again while its floor moves (a fast floor drops it as BD's falls); the
			// others are cleared as ours (a ticking one was cleared by the engine already: clearing again is the same).
			else
			{
				a.ClearInterpolation();
				UpWakeMoved(a);
			}
		}
	}

	transient RSQGO_Data data;
	transient CVar cvOn;
	transient RSQGO_Gibs gibs;      // phase 3 (chunks.zs): the chunk takeover table and the ring
	transient RSQGO_ResidueRings res;     // phase 2: floor/ceiling residue rings (residue.zs)
	transient RSQGO_FloorPaint paint;     // the floor blood the ring can no longer hold, painted (paint.zs)

	// ---- the playsim queue (saved: a save made mid-fight still lands its spots)
	enum EQueue { Q_ACTOR, Q_SCREEN }
	Array<int> qDue;
	Array<int> qKind;
	Array<String> qCls;
	Array<double> qPX;
	Array<double> qPY;
	Array<double> qPZ;
	Array<double> qVX;
	Array<double> qVY;
	Array<double> qVZ;
	Array<double> qAng;
	Array<double> qRad;
	int spotCount;              // spots our drops have left this level (Blood That Stays: Some keeps every second one)

	// ---- the cosmetic schedule (emit.zs; transient: particles are not saved either). Parallel arrays, one entry a job.
	transient Array<int> jDue;
	transient Array<int> jKind;
	transient Array<int> jA;            // J_EMIT: variant. J_TRAIL: child spawn index.
	transient Array<int> jB;            // the card
	transient Array<int> jLife;         // J_EMIT: life. J_TRAIL: the tic the parent landed (-1 never).
	transient Array<double> jPX;
	transient Array<double> jPY;
	transient Array<double> jPZ;
	transient Array<double> jVX;
	transient Array<double> jVY;
	transient Array<double> jVZ;
	transient Array<double> jAcc;       // J_EMIT: z acceleration. J_TRAIL: the parent's gravity.
	transient Array<double> jAng;
	transient Array<int> jI;
	transient Array<int> jCount;
	transient Array<int> jInterval;
	transient Array<int> sndCells;      // landing-sound cells used this tic

	// ---- the cosmetic budget and frame state (emit.zs)
	transient Array<int> ring;          // particles that expire at each tic (mod RING): the live count without a scan
	transient int live, capNow, frameTic, oneLeft;
	transient bool frameOk, camOk;
	transient Vector3 camPos;
	transient double densNow, gapEma, lastMs;
	transient uint rngState;

	// ---- scratch results (emit.zs): a flight's end and a child's spawn. Fields, not out-parameters: an out Vector3
	// compiles and then aborts the VM in this engine.
	transient int flyHit, flyT;
	transient Vector3 flyPos, flyDir;
	transient Sector flySector;
	transient Vector3 kidPos, kidVel;
	transient double kidAng;

	// ---- debug counters (transient: they restart after a load)
	transient Map<Name, int> statTake;
	transient int statTakeAll, statParticles, statAvoided, statSpots, statQueued, statCulled;
	transient double statMs;

	static RSQGO_Manager Get()
	{
		return RSQGO_Manager(EventHandler.Find("RSQGO_Manager"));
	}

	bool Ready()
	{
		if (!data)
		{
			data = new("RSQGO_Data");
			data.Build();
		}
		return data.ok;
	}

	bool IsOn()
	{
		if (!cvOn) cvOn = RSQGO_CvKeep.Find("rsqgo_on");
		return cvOn && cvOn.GetBool();
	}

	// once per install: an ini saved before 2026-11-27 18:37 holds rsqgo_on = false, the old default (CVARINFO rsqgo_cfgver)
	override void OnRegister()
	{
		let ver = RSQGO_CvKeep.Find("rsqgo_cfgver");
		if (ver && ver.GetInt() < 1)
		{
			let on = RSQGO_CvKeep.Find("rsqgo_on");
			if (on) on.SetBool(true);
			ver.SetInt(1);
		}
	}

	// fix (owner 2026-12-07: the first-blood hitch): the four takeover tables are transient and are built on the first
	// CheckReplacement that needs them -- 55 ms on the rig desktop (data 18.9, deaths 34.3, residue 1.8, gibs 0.3), far
	// longer on Quest -- which must never be the first blood of a fight. Prebuild() builds them all while the level is
	// still loading, and only where they will be used: Brutal Doom loaded (Brutal_Blood, looked up by NAME: ZScript
	// compiles before DECORATE) and rsqgo_on. Two calls: WorldLoaded (a new level), and the first WorldTick after any
	// load, because on QZD 17.3 the manager restored from a save gets no WorldLoaded (rig 2026-12-07: only the new
	// level's call arrived) while the load has cleared every transient table. On the rig the
	// map's own things (a new level) and the restored inventory (a load) already ask CheckReplacement before either call,
	// so there Prebuild() finds everything built (0.01 ms); it is the guarantee for a level or a save where nothing
	// asks first. The lazy paths stay as the fallback (rsqgo_on switched on mid-level). The residue thinker is created
	// here too: CheckReplacement's first miss creates it anyway (Get(true)), and a save keeps it.
	transient bool prebuilt;
	void Prebuild()
	{
		prebuilt = true;
		Name bn = 'Brutal_Blood';       // a String, not a literal: a literal would be resolved at compile time
		Class<Actor> bd = bn;
		if (!bd || !BdHere()) return;
		// 2026-12-12 code read: RSQ FX and Monster Rounds no longer need rsqgo_on (CheckReplacement), so the card table
		// they read is prebuilt for them too; the three gore-only tables still wait for Gore Takeover.
		if (!IsOn())
		{
			if (FxSwitches() != 0 || (RdSwitches() & 1) != 0) Ready();
			return;
		}
		Ready();
		RSQGO_Deaths.Of(self).Ready();
		let g = RSQGO_Gibs.Of(self);
		if (!g.built) g.Build();
		if (!res) res = RSQGO_ResidueRings.Get(true);
		if (res) res.Ready();
	}

	override void WorldLoaded(WorldEvent e)
	{
		res = RSQGO_ResidueRings.Get(false);
		Prebuild();
	}

	// ---------------------------------------------------------------- the takeover
	// A CLASS NONE OF THE FOUR TABLES TAKES IS KNOWN AFTER ITS FIRST ASK (performance 2026-12-03: ~87% of the asks in a
	// fight, each walking all four tables, ~2.7 us; now one map read). The four tables are built once from fixed cards and
	// never change, so "none of them takes it" is a fact about the class name; a class one of them takes still goes the
	// full way every time (the hits keep their counters). Transient: empty after a load, refilled on the first asks.
	transient Map<Name, int> notOurs;
	// ASKED FIRST (work order item 10; codereads/Optimization.md step 2, "one answer per class name ... or nothing. Asked
	// first. The answer must be dropped when a switch changes"): the "nothing takes it" answer was read last, after the
	// kept-by-the-parent table, the soul trails' table and four switch reads. It is read first now, and it also holds
	// two more kinds of nothing: a class the parent mod keeps that none of its own tables takes, and, while Gore Takeover
	// is off, a class that is neither an RSQ FX card nor a bullet. What it holds hangs on one switch alone, Gore Takeover
	// (the tables are fixed, and FX's cards and the bullets never enter it), so it is emptied when that switch moves
	// (TakeSwitchTick, once a tic). A soul trail's class never enters it: its answer changes with its own switch and
	// with slow motion (souls.zs SoulTake).
	transient int takeGoreWas;     // 0 not looked, 1 Gore Takeover was off, 2 on
	void TakeSwitchTick()
	{
		int g = IsOn() ? 2 : 1;
		if (g != takeGoreWas) { takeGoreWas = g; notOurs.Clear(); }
	}
	private void TakeNone(Name rn)
	{
		if (!SoulName(rn)) notOurs.Insert(rn, 1);
	}
	// 2026-12-12 code read: rsqgo_on (Gore Takeover) used to gate this whole function, so Off also silently turned off
	// Bullet Impacts, Decorations, Fire And Smoke and Monster Rounds while their rows still read On. It now gates only
	// the gore takeover (RSQ Gore's own cards, below fxC0, and the phase 2-4 tables); RSQ FX's cards and the rounds
	// answer to their own switches (FxAllows, RdTake). With everything off nothing is built or taken, as before.
	// ANOTHER PARENT (owner 2026-12-17: "expand RSQ Optimize to help benefit these mods as well, but not break RSQ
	// Optimize if it is loaded and they are not"). Brutal Wolfenstein II reuses many of Brutal Doom 22's class names. Our
	// takeover goes by name, so with it loaded a name whose definition or art is not Brutal Doom 22's (parents.zs,
	// generated by tools/parent_skip.py) is left to it; the rest are the same actor and stay ours. Without it, this is
	// one class lookup, once.
	transient int parentSeen;              // 0 not looked, 1 Brutal Doom's names are Brutal Doom's, 2 another parent's (parents_bd.zs: Brutal Wolfenstein II, Brutal Doom 21, 21 Lite)
	transient bool parentSet;              // and it has a set of its own
	transient Map<Name, int> parentSkip;
	bool ParentKeeps(Name rn)
	{
		if (!parentSeen)
		{
			int pw = RSQGO_ParentsBD.Which();
			parentSeen = pw ? 2 : 1;
			parentSet = pw == 1;
			RSQGO_ParentsBD.Skip(pw, parentSkip);
			if (rsqgo_debug && pw) Console.Printf("[RSQGO] %s loaded: %d of our takeovers left to it", pw == 1 ? "Brutal Wolfenstein II" : pw == 2 ? "Brutal Doom 21" : "Brutal Doom 21 Lite", parentSkip.CountUsed());
		}
		return parentSeen == 2 && parentSkip.CheckKey(rn);
	}

	// Is a mod with Brutal Doom's names loaded (Brutal Doom 22, Brutal Wolfenstein II)? 2026-12-22: without one nothing
	// here has anything to take, but every spawn still paid for the asking, and a game that happens to share a name
	// (Aliens Eradication: 24) had that class taken for Brutal Doom's.
	transient int bdSeen;
	bool BdHere()
	{
		if (!bdSeen)
		{
			String n = "Brutal_Blood";      // a String: ZScript compiles before DECORATE
			Class<Actor> c = n;
			// Brutal Doom 64 (2026-12-22): the names are Brutal Doom's, not one of the things. It is a game of its own
			// (parents_rests.zs), and nothing made for Brutal Doom runs in it
			bdSeen = c && RSQGO_ParentsBD.Which() != 3 ? 2 : 1;
		}
		return bdSeen == 2;
	}

	// asked by RSQGO_Take (below) for every spawn
	void Take(ReplaceEvent e)
	{
		if (bdSeen == 1 && prSeen && !prZbh) return;    // neither Brutal Doom nor ZBloody Hell: nothing to replace
		if (!e.Replacee) return;
		if (prSeen != 1 && PrSkip(e)) return;       // 2026-12-21 (prests.zs): ZBloody Hell's invisible BloodPool
		if (!BdHere()) return;
		Name rn = e.Replacee.GetClassName();
		if (notOurs.CheckKey(rn)) return;           // asked first (see notOurs)
		bool keep = ParentKeeps(rn);
		// 2026-12-12 (souls.zs): Brutal Doom's lost soul trails, behind their own switch (Lost Soul Trails)
		if (rsqgo_fx_souls && !keep)
		{
			Class<Actor> sc = SoulTake(rn);
			if (sc) { e.Replacement = sc; return; }
		}
		bool goreOn = IsOn();
		if (!goreOn && FxSwitches() == 0 && (RdSwitches() & 1) == 0) return;
		if (!Ready()) return;
		// Brutal Wolfenstein II's own phase 1 set (cards_bw.zs), then what it keeps (parents.zs)
		if (parentSeen == 2)
		{
			int bc;
			bool bh;
			[bc, bh] = data.byNameBW.CheckValue(rn);
			if (bh)
			{
				if (!goreOn) return;
				e.Replacement = data.cCls[bc];
				if (rsqgo_debug) { statTake.Insert(rn, statTake.GetIfExists(rn) + 1); statTakeAll++; }
				return;
			}
			if (goreOn && parentSet)
			{
				// phases 4, 3 and 2: its death groups and wall blood (death_cards_bw.zs), meat, limbs and casings
				// (chunk_cards_bw.zs), floor and ceiling blood (residue_cards_bw.zs). The death and residue books are
				// built from its own sets when it is loaded, so the classes it changed from BD's are ours here too.
				Class<Actor> dw = RSQGO_Deaths.Lookup(self, rn);
				if (dw) { e.Replacement = dw; return; }
				Class<Actor> gw = RSQGO_Gibs.LookupBW(self, rn);
				if (gw) { e.Replacement = gw; return; }
				if (keep)
				{
					if (!res) res = RSQGO_ResidueRings.Get(true);
					Class<Actor> rw = res ? res.TakeOver(e.Replacee) : null;
					if (rw) { e.Replacement = rw; return; }
				}
			}
		}
		if (keep) { TakeNone(rn); return; }
		int c;
		bool has;
		[c, has] = data.byName.CheckValue(rn);
		if (!has)
		{
			// Monster Rounds (rounds.zs): Brutal Doom's bullets fly as rounds; 2 = a bullet kind left as BD's this tic
			if (RdTake(e, rn) > 0) return;
			if (!goreOn) { TakeNone(rn); return; }    // the gore tables below are Gore Takeover's
			// phase 4 (deaths.zs): death-group launchers and wall-blood missiles
			Class<Actor> dc = RSQGO_Deaths.Lookup(self, rn);
			if (dc) { e.Replacement = dc; return; }
			// phase 3 (chunks.zs): meat, guts, limbs, heads, halves, casings
			Class<Actor> gc = RSQGO_Gibs.Lookup(self, rn);
			if (gc) { e.Replacement = gc; return; }
			// not a phase 1 class: phase 2's residue takeover (spots, pools, drips, smearers)
			if (!res) res = RSQGO_ResidueRings.Get(true);
			Class<Actor> rc = res ? res.TakeOver(e.Replacee) : null;
			if (rc) e.Replacement = rc;
			else if (res) TakeNone(rn);
			return;
		}
		if (c < data.fxC0 && !goreOn) return;    // RSQ Gore's own card: Gore Takeover is off
		if (!FxAllows(c)) return;     // RSQ FX's cards (fx.zs): behind their own switch (rsqgo_fx_impacts)
		e.Replacement = data.cCls[c];
		if (rsqgo_debug)
		{
			Name n = e.Replacee.GetClassName();
			statTake.Insert(n, statTake.GetIfExists(n) + 1);
			statTakeAll++;
		}
	}

	// ---------------------------------------------------------------- every tic
	override void WorldTick()
	{
		if (!prebuilt) Prebuild();  // the first tic after a load (see Prebuild)
		bool bd = BdHere();
		if (bd) TakeSwitchTick();   // the kept "nothing takes it" answers are dropped when Gore Takeover is switched
		if (bd) WakeTick();         // 2026-12-12 (upkeep.zs): dozing casings, meat, VisualThinkers and BD rests due now
		if (bd || prAsleep) SweepParked();  // parked actors on a moving floor (see SweepParked)
		UpTick();                   // 2026-12-12 (upkeep.zs): Brutal Doom's tokens, still things, unseen emitters, rests
		PrTick();                   // 2026-12-21 (prests.zs): what stands still in games not built on Brutal Doom sleeps
		if (bd) FxTick();           // RSQ FX (fx.zs): bullet marks that show or go this tic
		if (res) res.WorldTic();
		if (!data && !qDue.Size()) return;      // nothing taken over on this level, nothing waiting from a save
		double t0 = rsqgo_debug ? MSTimeF() : 0;
		if (qDue.Size()) RunQueue();
		if (data) CosmeticTick();
		if (rsqgo_debug)
		{
			statMs += MSTimeF() - t0;
			if (level.maptime % DEBUG_EVERY == 0) DebugLine();
		}
	}

	// ---------------------------------------------------------------- the playsim queue
	void QueueActor(Class<Actor> cls, Vector3 pos, Vector3 vel, double ang, int delay)
	{
		if (!cls) return;
		if (delay <= 0)
		{
			SpawnQueued(cls, pos, vel, ang);
			return;
		}
		PushQueue(Q_ACTOR, cls.GetClassName(), pos, vel, ang, 0, delay);
	}

	void QueueScreen(String cls, Vector3 pos, double radius, int delay)
	{
		if (delay <= 0)
		{
			GiveScreenBlood(cls, pos, radius);
			return;
		}
		PushQueue(Q_SCREEN, cls, pos, (0, 0, 0), 0, radius, delay);
	}

	private void PushQueue(int kind, String cls, Vector3 pos, Vector3 vel, double ang, double rad, int delay)
	{
		qDue.Push(level.maptime + delay); qKind.Push(kind); qCls.Push(cls);
		qPX.Push(pos.x); qPY.Push(pos.y); qPZ.Push(pos.z);
		qVX.Push(vel.x); qVY.Push(vel.y); qVZ.Push(vel.z);
		qAng.Push(ang); qRad.Push(rad);
		statQueued++;
	}

	private void RunQueue()
	{
		int now = level.maptime;
		// One pass, compacting in place (was a Delete per entry across 11 arrays: O(n) each). The bound is read every
		// pass, so an entry a spawn queues during this walk still runs this tic if it is due, exactly as before; order
		// is kept, so every machine walks the same list the same way.
		int w = 0;
		for (int r = 0; r < qDue.Size(); r++)
		{
			if (qDue[r] > now)
			{
				if (w != r)
				{
					qDue[w] = qDue[r]; qKind[w] = qKind[r]; qCls[w] = qCls[r];
					qPX[w] = qPX[r]; qPY[w] = qPY[r]; qPZ[w] = qPZ[r];
					qVX[w] = qVX[r]; qVY[w] = qVY[r]; qVZ[w] = qVZ[r];
					qAng[w] = qAng[r]; qRad[w] = qRad[r];
				}
				w++;
				continue;
			}
			Vector3 p = (qPX[r], qPY[r], qPZ[r]);
			if (qKind[r] == Q_ACTOR)
			{
				Class<Actor> cls = qCls[r];
				if (cls) SpawnQueued(cls, p, (qVX[r], qVY[r], qVZ[r]), qAng[r]);
			}
			else GiveScreenBlood(qCls[r], p, qRad[r]);
		}
		int n = qDue.Size();
		if (w < n)
		{
			int k = n - w;
			qDue.Delete(w, k); qKind.Delete(w, k); qCls.Delete(w, k);
			qPX.Delete(w, k); qPY.Delete(w, k); qPZ.Delete(w, k);
			qVX.Delete(w, k); qVY.Delete(w, k); qVZ.Delete(w, k);
			qAng.Delete(w, k); qRad.Delete(w, k);
		}
	}

	private void SpawnQueued(Class<Actor> cls, Vector3 pos, Vector3 vel, double ang)
	{
		let a = Actor.Spawn(cls, pos, ALLOW_REPLACE);
		if (!a) return;
		a.angle = ang;
		a.vel = vel;
	}

	// Screen blood (BD: A_RadiusGive("BloodSplasher_*", radius, RGF_PLAYERS, 1)), by A_RadiusGive's own rule
	// (p_actionfunctions.cpp DoRadiusGive): a living player whose centre is within `radius` of the blood and who can see
	// it. One more rule here: that player's own Screen Blood row (rsqgo_screen, userinfo, so every machine reads the
	// same value for that player). Every player is tested, never just the console player.
	void GiveScreenBlood(Name cls, Vector3 pos, double radius)
	{
		Class<Inventory> ic = cls;
		if (!ic) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			let mo = players[i].mo;
			if (!mo || mo.health <= 0) continue;
			Vector3 diff = level.Vec3Diff(pos, mo.pos);
			diff.z += mo.height * 0.5;
			if (diff.Length() > radius) continue;
			let cv = RSQGO_CvKeep.Get("rsqgo_screen", players[i]);
			if (cv && !cv.GetBool()) continue;
			if (!SeesPoint(mo, pos)) continue;
			mo.GiveInventory(ic, 1);
		}
	}

	// A_RadiusGive's sight test is P_CheckSight(player, blood). The blood actor is gone by then, so this traces from the
	// player's centre to the point instead (geometry only: the same on every machine).
	static bool SeesPoint(Actor mo, Vector3 pos)
	{
		Vector3 from = mo.pos + (0, 0, mo.height * 0.5);
		Vector3 d = level.Vec3Diff(from, pos);
		double len = d.Length();
		if (len < 1) return true;
		FLineTraceData t;
		mo.LineTrace(atan2(d.y, d.x), len, -atan2(d.z, d.xy.Length()), TRF_THRUACTORS | TRF_ABSPOSITION,
			from.z, from.x, from.y, t);
		return t.HitType == TRACE_HitNone || t.Distance >= len - 2;
	}

	// ---------------------------------------------------------------- debug
	private void DebugLine()
	{
		String top = "";
		Array<Name> keys;
		Array<int> vals;
		MapIterator<Name, int> it;
		it.Init(statTake);
		while (it.Next())
		{
			// insertion sort by count, largest first
			int v = it.GetValue();
			int at = vals.Size();
			for (int j = 0; j < vals.Size(); j++) if (v > vals[j]) { at = j; break; }
			keys.Insert(at, it.GetKey());
			vals.Insert(at, v);
		}
		for (int j = 0; j < keys.Size() && j < 8; j++)
		{
			String kn = keys[j];
			top = top .. String.Format("%s%s %d", j > 0 ? ", " : "", kn, vals[j]);
		}
		Console.Printf("\cfRSQ Gore\c- t%d: %d takeovers (%s) | %d particles (%d live, cap %d, %d thinned) | %d BD spawns avoided | %d spots, %d queued | %.2f ms",
			level.maptime, statTakeAll, top, statParticles, live, PartCap(), statCulled, statAvoided, statSpots, statQueued,
			statMs / DEBUG_EVERY);
		String gt = RSQGO_Gibs.DebugText(self);	// phase 3: flying / kept chunks
		if (gt != "") Console.Printf("%s", gt);
		String dt = RSQGO_Deaths.DebugText(self);	// phase 4: recipes, traces
		if (dt != "") Console.Printf("%s", dt);
		String fx = FxDebugText();	// RSQ FX (fx.zs): impacts, marks
		if (fx != "") Console.Printf("%s", fx);
		Console.Printf("%s", RdDebug());	// Monster Rounds (rounds.zs)
		Console.Printf("%s", UpDebugText());	// upkeep (upkeep.zs)
		statTake.Clear();
		statTakeAll = statParticles = statAvoided = statSpots = statQueued = statCulled = 0;
		statMs = 0;
	}
}

// The spawns' ear (2026-12-22). A handler that listens to CheckReplacement or WorldThingSpawned is called for every
// spawn, about 1.5 us each; Aliens Eradication spawns 50 things a tic (rain, sparks, beacon beams), and there the three
// ears cost more than the sleep saved. So this one is apart from the manager, and where nothing can be replaced (no Brutal
// Doom, no ZBloody Hell) it takes itself off the list once the map is up. Every new map makes it anew.
class RSQGO_Take : EventHandler
{
	transient RSQGO_Manager m;

	override void CheckReplacement(ReplaceEvent e)
	{
		if (!m) m = RSQGO_Manager.Get();
		if (m) m.Take(e);
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (!m) m = RSQGO_Manager.Get();
		if (m && !m.BdHere() && !(m.PrActive() && m.prZbh)) Destroy();
	}
}
