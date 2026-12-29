// RSQ_Companion -- the handler: the player's trail, exactly one marine, the line guard, the log.
//
// THE TRAIL is the floor the whole thing stands on. The player walked it with the box and the rules the marine moves by,
// so the marine fits wherever a crumb is. It needs nothing from the map, so it works on every map.
//
// NOTHING HERE IS REBUILT IN WorldLoaded: a map handler gets no WorldLoaded on a game load (survey 23 5.2). The trail is
// transient and starts again by itself when it is found empty; the marine is looked for whenever the pointer is empty.

class RSQCO_Handler : EventHandler
{
	enum ECrumb
	{
		CR_WALK,
		CR_JUMP,        // he arrived here in one tic from somewhere else: a teleporter, a script
		CR_AIR          // he was off the floor and rising here: he jumped
	};

	const CAP = 400;            // crumbs kept
	const STEP = 24.0;          // a crumb every this far
	const JUMP = 64.0;          // further than this in one tic is not walking (RSQ Avatar's own figure, rsqav/handler.zs)

	RSQCO_Marine marine;
	int lookTic;

	// the trail: parallel arrays, because a dynamic array cannot hold vectors (survey 14 6.2). tbase counts what was trimmed.
	transient Array<double> tx, ty, tz;
	transient Array<int> tk, tl;
	transient int tbase;
	transient int serial;
	transient Vector3 prevP;
	transient bool hasPrev;
	transient int pendingLine;
	transient bool pendingSet;
	transient double fast;      // the fastest he has stepped lately, units a tic: the marine's speed is set from it
	transient CVar cvOn, cvDebug, cvItems;
	transient int cuts, vetoes, crossed;
	transient bool saidMap;

	static PlayerPawn Leader()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (playeringame[i] && players[i].mo != null) return players[i].mo;
		}
		return null;
	}

	bool On()
	{
		if (cvOn == null) cvOn = CVar.FindCVar("rsqco_on");
		return cvOn == null || cvOn.GetBool();
	}

	bool Debug()
	{
		if (cvDebug == null) cvDebug = CVar.FindCVar("rsqco_debug");
		return cvDebug != null && cvDebug.GetBool();
	}

	int Newest()
	{
		return tbase + tx.Size() - 1;
	}

	// ------------------------------------------------------------------------------------------------ the trail

	private void Push(Vector3 p, int kind)
	{
		if (tx.Size() == 0 && serial == 0) serial = level.maptime * 2 + 1;
		tx.Push(p.x); ty.Push(p.y); tz.Push(p.z);
		tk.Push(kind);
		tl.Push(pendingSet ? pendingLine : -1);
		pendingSet = false;
		if (tx.Size() > CAP)
		{
			int drop = CAP / 4;
			tx.Delete(0, drop); ty.Delete(0, drop); tz.Delete(0, drop); tk.Delete(0, drop); tl.Delete(0, drop);
			tbase += drop;
		}
	}

	// He has come back to where he was: the loop between is not a way anywhere. Cut it, unless the marine is inside it,
	// or a jump or a used line is.
	private void CutLoop()
	{
		int n = tx.Size();
		if (n < 12) return;
		int last = n - 1;
		int from = max(0, n - 200);
		int floorI = marine != null ? Hindmost() - tbase : 0;
		for (int j = last - 8; j >= from; j--)
		{
			if (j < floorI) break;
			if (tk[j] != CR_WALK || tl[j] >= 0) break;
			double dx = tx[j] - tx[last], dy = ty[j] - ty[last];
			if (dx * dx + dy * dy > 20.0 * 20.0 || abs(tz[j] - tz[last]) > 24.0) continue;
			bool clean = true;
			for (int k = j + 1; k <= last; k++)
			{
				if (tk[k] != CR_WALK || tl[k] >= 0) { clean = false; break; }
			}
			if (!clean) return;
			int gone = last - j;
			tx.Delete(j + 1, gone); ty.Delete(j + 1, gone); tz.Delete(j + 1, gone); tk.Delete(j + 1, gone); tl.Delete(j + 1, gone);
			cuts++;
			return;
		}
	}

	private void Record(PlayerPawn pmo)
	{
		Vector3 p = pmo.pos;
		if (!hasPrev)
		{
			hasPrev = true; prevP = p;
			Push(p, CR_WALK);
			return;
		}
		double stride = (p.xy - prevP.xy).Length();       // (not "step": ZScript names ignore case, and STEP is the constant above)
		prevP = p;
		if (stride > JUMP)
		{
			Push(p, CR_JUMP);
			return;
		}
		fast = max(fast * 0.985, stride);
		int n = tx.Size();
		if (n == 0) { Push(p, CR_WALK); return; }
		double dx = p.x - tx[n - 1], dy = p.y - ty[n - 1];
		if (dx * dx + dy * dy >= STEP * STEP)
		{
			// (his feet over the floor HE stands on, not the floor under his middle: at a ledge's edge those differ, and
			// measured the second way the marine hopped 17 times on doom2 MAP02 where nobody had jumped)
			bool rising = p.z > pmo.floorz + 8.0 && !pmo.bOnMobj && pmo.vel.z > 0;
			Push(p, rising ? CR_AIR : CR_WALK);
			CutLoop();
		}
	}

	// ------------------------------------------------------------------------------------------------ lines

	// what HE used goes on his next crumb, so the marine can do there what he did
	// THE PLAYER'S OWN SHOTS PASS THROUGH HIM. He is SHOOTABLE so that a monster's bullet finds him; for the length of each
	// hitscan or rail shot the player fires, he is not. (His own flag is put back every tic by the marine as well.)
	override bool WorldHitscanPreFired(WorldEvent e)
	{
		PassAll(e.Thing, true);                 // (mates.zs)
		return false;
	}
	override void WorldHitscanFired(WorldEvent e)
	{
		PassAll(e.Thing, false);
	}
	override bool WorldRailgunPreFired(WorldEvent e)
	{
		PassAll(e.Thing, true);                 // (mates.zs)
		return false;
	}
	override void WorldRailgunFired(WorldEvent e)
	{
		PassAll(e.Thing, false);
	}

	// every missile as it is spawned, the newest 64: what the marine looks through for one that is coming at him (marine.zs Dodge)
	transient Array<Actor> shots;
	// THE SERIES (series.zs): what of it is loaded, asked once a map; and the things of the player's that are about to go
	// off, kept as they are thrown (RSQ Grenade's thrown grenade and its bomblets, by name: marine.zs GetClear)
	transient RSQCO_Series series;
	transient RSQCO_Guns guns;
	transient RSQCO_Moves films;            // his filmed moves, one table for all of them (body.zs Films)
	transient Array<Actor> hot;
	override void WorldThingSpawned(WorldEvent e)
	{
		if (e.Thing != null && e.Thing.bIsMonster) { cpMob.Push(e.Thing); cpMobSet = true; }      // (once for each thing: MobsBy)
		if (marine == null || e.Thing == null) return;
		if (series != null && series.has[RSQCO_Series.M_GRENADE])
		{
			Name cn = e.Thing.GetClassName();
			if (cn == 'RSQGN_Thrown' || cn == 'RSQGN_Bomblet') { if (hot.Size() >= 16) hot.Delete(0); hot.Push(e.Thing); return; }
		}
		if (!e.Thing.bMissile) return;
		if (shots.Size() >= 64) shots.Delete(0);
		shots.Push(e.Thing);
	}

	// ------------------------------------------------------------------------------------------------ the monsters
	//
	// ONE LIST OF THE MAP'S MONSTERS, FOR ALL OF THEM. Each marine used to walk every thing within 1024 of him every 8 tics to choose, and every thing
	// within 1024 of you every 9 to know how it stands: up to 4,000 things a time, items, corpses and gore, six walks in nine tics with three men.
	// Here a monster is written down as it comes into the map or back to life, so nobody hears of one later than he did. What each makes of it is asked
	// of the monster itself at the time, as before. With more than CP_MOST of them the walk is the cheaper: then it is done as it was.
	// What was not made a monster until later is found by one walk about you every CP_AGAIN tics. (CP_MOST AND CP_AGAIN: THIS LANE'S)
	const CP_MOST = 700;
	const CP_AGAIN = 70;
	Array<Actor> cpMob;
	bool cpMobSet;
	private void MobIn(Actor mo) { if (cpMob.Find(mo) == cpMob.Size()) cpMob.Push(mo); }
	override void WorldThingRevived(WorldEvent e) { if (e.Thing != null && e.Thing.bIsMonster) MobIn(e.Thing); }
	// the dead ones out of it, and what was missed into it
	private void MobsAgain(PlayerPawn you)
	{
		int n = 0;
		for (int i = 0; i < cpMob.Size(); i++)
		{
			Actor mo = cpMob[i];
			if (mo == null || mo.health <= 0) continue;
			cpMob[n] = mo;
			n++;
		}
		cpMob.Resize(n);
		if (marine == null || n > CP_MOST) return;
		let it = BlockThingsIterator.Create(you, 1024.0);
		for (int k = 0; k < 4000 && it.Next(); k++)
		{
			Actor mo = it.thing;
			if (mo != null && mo.bIsMonster && mo.health > 0) MobIn(mo);
		}
	}
	// the living monsters no further than that from him, and a little over: the one who asks measures for himself
	void MobsBy(Actor by, double far, Array<Actor> got)
	{
		got.Clear();
		if (by == null) return;
		if (!cpMobSet)
		{
			// (a game saved before there was a list)
			cpMobSet = true;
			let all = ThinkerIterator.Create("Actor");
			Actor a;
			while ((a = Actor(all.Next())) != null) if (a.bIsMonster && a.health > 0) MobIn(a);
		}
		if (cpMob.Size() > CP_MOST)
		{
			let it = BlockThingsIterator.Create(by, far);
			for (int k = 0; k < 4000 && it.Next(); k++)
			{
				Actor mo = it.thing;
				if (mo != null && mo.bIsMonster && mo.health > 0) got.Push(mo);
			}
			return;
		}
		for (int i = 0; i < cpMob.Size(); i++)
		{
			Actor mo = cpMob[i];
			if (mo != null && mo.health > 0 && by.Distance2D(mo) <= far + mo.radius) got.Push(mo);
		}
	}

	// something loud, and a boss's end (signals.zs)
	override void WorldThingDied(WorldEvent e) 
	{
		if (marine == null) return;
		marine.SgDied(e.Thing);
		marine.LxKill(e.Thing, e.Inflictor);                            // (a good one of yours: sharpalive.zs)
		marine.KxDied(e.Thing);                                         // (his mood: sharp.zs)
		for (int i = 0; i < mates.Size(); i++) if (mates[i] != null) mates[i].KxDied(e.Thing);
	}

	// what the player hurts is his: the marine goes for it first and never takes the kill (marine.zs Fight)
	override void WorldThingDamaged(WorldEvent e)
	{
		if (marine == null || e.Thing == null || e.DamageSource == null) return;
		if (marine.duelOn && !marine.hunting && e.Thing == marine.leader && e.DamageSource.bIsMonster && !e.DamageSource.bFriendly) marine.DuelOver("a monster has hurt you");
		if (e.Thing == marine.leader) { marine.BnHurt(e.DamageSource, e.Damage); for (int i = 0; i < mates.Size(); i++) if (mates[i] != null) mates[i].BnHurt(e.DamageSource, e.Damage); }         // (brain.zs)
		if (e.DamageSource == marine.leader && !(e.Inflictor is "RSQCO_Marine") && e.Thing.bIsMonster) { marine.HeHurt(e.Thing); for (int i = 0; i < mates.Size(); i++) if (mates[i] != null) mates[i].HeHurt(e.Thing); }
	}

	override void WorldLineActivated(WorldEvent e)
	{
		if (e.Thing == null || e.ActivatedLine == null) return;
		if (e.Thing.player != null && e.Thing == Leader())
		{
			pendingLine = e.ActivatedLine.Index();
			pendingSet = true;
			ChartLine(e.ActivatedLine);                             // (mapway.zs)
		}
	}

	// THE GUARD. The engine lets any walker work some lines by crossing them, whatever its flags (rig, N9). The marine may
	// cross a teleporter or a walk-over lift that repeats, as a monster may. Anything else it touches does not happen.
	override void WorldLinePreActivated(WorldEvent e)
	{
		if (e.Thing == null || e.ActivatedLine == null || !(e.Thing is "RSQCO_Marine")) return;
		int fam = RSQCO_Lines.Family(e.ActivatedLine);
		bool ok = (fam == RSQCO_Lines.FAM_TELE || fam == RSQCO_Lines.FAM_LIFT) && RSQCO_Lines.Repeats(e.ActivatedLine);
		if (!ok)
		{
			e.ShouldActivate = false;
			vetoes++;
			if (Debug()) Console.Printf("RSQCO GUARD line %d special %d refused", e.ActivatedLine.Index(), e.ActivatedLine.special);
		}
		else
		{
			crossed++;
			if (Debug()) Console.Printf("RSQCO CROSS line %d special %d: the marine walked over it, tic %d", e.ActivatedLine.Index(), e.ActivatedLine.special, level.maptime);
		}
	}

	// ------------------------------------------------------------------------------------------------ exactly one

	private void Ensure(PlayerPawn pmo)
	{
		let it = ThinkerIterator.Create("RSQCO_Marine");
		RSQCO_Marine m;
		int n = 0;
		while ((m = RSQCO_Marine(it.Next())) != null && n < 64)
		{
			n++;
			if (m.mate > 0) { if (mates.Find(m) == mates.Size()) mates.Push(m); continue; }      // (one of the squad: mates.zs)
			if (marine == null) marine = m;
			else if (m != marine) m.Destroy();
		}
		if (marine != null || pmo.health <= 0 || RSQCO_Marine.SitsOut(pmo)) return;      // (he was told to stay in the Break Room: couch.zs)
		marine = RSQCO_Marine(Actor.Spawn("RSQCO_Marine", pmo.pos));
		if (marine == null) return;
		marine.leader = pmo;
		marine.hand = self;
		marine.angle = pmo.angle;
		marine.PlaceNear(pmo.pos, pmo.angle);
		marine.SpawnTeleportFog(marine.pos, false, false);
		if (Debug()) Console.Printf("RSQCO SPAWN tic %d at %.0f %.0f %.0f", level.maptime, marine.pos.x, marine.pos.y, marine.pos.z);
	}

	// his orders as things the player carries (commands.zs): there while the marine is and Command Items is on
	void Pockets(PlayerPawn pmo)
	{
		static const String ITEMS[] = { "RSQCO_CmdStay", "RSQCO_CmdCome", "RSQCO_CmdGo", "RSQCO_CmdThat", "RSQCO_CmdFire", "RSQCO_CmdGun", "RSQCO_CmdDuel", "RSQCO_CmdHunt", "RSQCO_CmdAgainst" };
		if (cvItems == null) cvItems = CVar.FindCVar("rsqco_items");
		bool want = marine != null && (cvItems == null || cvItems.GetBool());
		for (int i = 0; i < ITEMS.Size(); i++)
		{
			class<Inventory> c = (class<Inventory>)(ITEMS[i]);
			if (c == null) continue;
			let have = pmo.FindInventory(c);
			if (want && have == null) pmo.GiveInventory(c, 1);
			else if (!want && have != null) have.Destroy();
		}
	}

	void Totals(String word)
	{
		if (squad != null) squad.Counts();
		if (marine != null) { marine.KxCounts(); marine.GxCounts(); marine.MxCounts(); marine.VxCounts(); marine.LxCounts(); }
		for (int i = 0; i < mates.Size(); i++) if (mates[i] != null) mates[i].LxCounts();
		if (marine == null) { Console.Printf("RSQCO %s %s secs %d no marine", word, level.MapName, level.maptime / 35); return; }
		Console.Printf("RSQCO %s %s secs %d rung2 %d rung4 %d jumps %d rung5 %d maxgap %.0f crumbs %d cuts %d guard %d fast %.1f avggap %.0f far %d%%",
			word, level.MapName, level.maptime / 35, marine.nUse, marine.nTrail, marine.nJump, marine.nCatch, marine.maxGap,
			Newest() + 1, cuts, vetoes, fast, marine.gapN > 0 ? marine.gapSum / marine.gapN : 0, marine.gapN > 0 ? marine.gapFar * 100 / marine.gapN : 0);
		Console.Printf("RSQCO %s fight: shots %d held %d kills %d blank pellets %d orders %d down %d up %d health %d ledges %d jumps %d dodges %d", word, marine.nShots, marine.nHeld, marine.nKills, marine.nBlank, marine.nOrder, marine.nDown, marine.nUp, marine.health, marine.nMantle, marine.nHop, marine.nDash);
	}

	// HIS OWN TIME, for the log only: this handler's tic and that of each marine (marine.zs Tick), ms since somebody last set it to 0. His body's pieces, his shots and
	// what the engine does for them are not in it
	transient double ownMs, ownNow, ownMost;
	override void WorldTick()
	{
		if (!Debug()) { WorldTick1(); return; }
		ownMost = max(ownMost, ownNow);                                  // (the marines' of the last tic, and this handler's)
		double t0 = MSTimeF();
		WorldTick1();
		ownNow = MSTimeF() - t0; ownMs += ownNow;
	}
	private void WorldTick1()
	{
		let pmo = Leader();
		if (pmo == null) return;
		bool on = On();
		if (series == null) series = RSQCO_Series.Read(Debug());         // what of the series is loaded (series.zs)
		if (guns == null) guns = RSQCO_Guns.Load(Debug());                // the guns a weapon pack offers him (guns.zs)
		if (Debug() && !saidMap)
		{
			saidMap = true;
			Console.Printf("RSQCO MAP %s lines %d sectors %d", level.MapName, level.Lines.Size(), level.Sectors.Size());
		}

		Record(pmo);
		if ((level.maptime % CP_AGAIN) == 20) MobsAgain(pmo);

		if (marine == null)
		{
			if (on && level.maptime >= lookTic)
			{
				lookTic = level.maptime + 35;
				Ensure(pmo);
			}
		}
		else if (!on)
		{
			marine.Destroy();
			marine = null;
			MatesGone();
		}
		else
		{
			marine.leader = pmo;
		}
		if ((level.maptime % 35) == 3) Pockets(pmo);
		if ((level.maptime % 35) == 7) Muster(pmo);                      // (mates.zs)
		SquadTick(pmo);                                                  // (squad.zs)
		ChartTick(pmo);                                                  // (mapway.zs, after squad.zs: it feels the floor with the same feeler)

		if (Debug() && level.maptime > 0 && (level.maptime % 350) == 0) Totals("STAT");
	}

	override void WorldUnloaded(WorldEvent e)
	{
		if (sides != null) sides.MapOver();                     // (sides.zs)
		if (Debug()) Totals("END");
	}
}
