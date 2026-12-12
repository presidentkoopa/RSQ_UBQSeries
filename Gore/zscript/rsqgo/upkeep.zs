// ============================================================================
// RSQ Optimization UPKEEP (2026-12-12, owner: "Fix ours, then takeovers"; the rig study: proof/bdperf/RESULT.md).
// Two things that keep thinkers from ticking when ticking changes nothing anyone can see or feel:
//
//   1. THE WAKE LISTS (RSQGO_Wake). Something lying still in one long timed frame -- a casing's 210-tic rest, a meat
//      piece's first long rest, a VisualThinker holding one keyframe, Brutal Doom's bone dust resting 401 tics, a
//      DistantFireSound holding its 40-tic sound -- is moved to a statnum that is never ticked (26 actors, 27
//      VisualThinkers), and one entry here wakes it on the very tic its frame would have run out (tics set to 1, so its
//      own Tick advances the state exactly then, running BD's own next state). Anything that touches it first (damage,
//      a crusher, a script changing its state) wakes it at once. Two lists: the playsim one (actors; every machine the
//      same) and the cosmetic one (VisualThinkers, per machine), so one can never reorder the other.
//   2. BRUTAL DOOM'S THINGS THAT NEED NO TICK (rsqgo_up_*, each its own switch; Off = BD's own, ticking):
//      - Tokens (rsqgo_up_tokens): BD's bd_Token counters and flags (356 classes) on every monster and corpse. An owned
//        item with no running state does nothing in its Tick; DoEffect, CheckInventory, A_JumpIfInventory and
//        TakeInventory all go through the owner's inventory chain, never the thinker list. Parked once attached; a
//        token that is dropped becomes a pickup and the engine puts it back (BecomePickup: STAT_DEFAULT).
//      - Still things (rsqgo_up_still): BD's map decorations (BDdecorationBase, BDdecorationBase2,
//        BDdestroyabledecorative: grass, collision boxes, wrecks, trees, window glass), BD's torch poles and BD's
//        pickups once they sit on their -1 frame, not moving. Still drawn, still solid and shootable (the blockmap
//        does not care), still picked up (the player's own move touches them). Woken by damage (WorldThingDamaged
//        arrives after the damage set its Pain or Death, which then plays as BD wrote it), by a lift or crusher moving
//        their sector (SweepParked), and by a slow check that finds a state a script changed or a push.
//      - Unseen emitters (rsqgo_up_unseen): a decoration or pickup that spawns its flares, sparks or flames over and
//        over (BDECLightPost's LensFlareAlt every 2 tics, burning tires, barrels, Health and Berserk flares, the voxel
//        pack's spheres). Decorations (rsqgo_fx_decor) already drops the child where no player could see it; this
//        parks the spawner itself there (the same sight test, fx_decor.zs FxSeenAny), and wakes it in sight, on
//        damage or when a lift moves it. Never where items respawn (deathmatch, sv_itemrespawn).
//      - Rests (rsqgo_up_rests): BD's RevenantDust, RevenantDust2 and RevenantPiece lying in their 401-tic Death frame,
//        and DistantFireSound* holding their sound 40 tics: dozed through the wake list (1 above).
//
// NOTHING OF BRUTAL DOOM'S IS EDITED (owner): classes are read by name at run time (ZScript compiles before DECORATE).
// ============================================================================

// A wake list: a binary heap by due tic. Held in a never-ticked Thinker (statnum 25, saved with the level, found as
// RSQGO_GibRing is) so a save made with things asleep wakes them after the load.
class RSQGO_Wake : Thinker
{
	const STAT_HOLDER = 25;         // shared with RSQGO_GibRing / RSQGO_ResidueRings (class-filtered iterators)

	Array<Object> wo;
	Array<int> wd;
	Array<int> wx;
	Object popO;                    // PopDue's result (fields, not out-parameters: house rule)
	int popX;

	void Push(Object o, int due, int x)
	{
		wo.Push(o); wd.Push(due); wx.Push(x);
		int i = wd.Size() - 1;
		while (i > 0)
		{
			int p = (i - 1) / 2;
			if (wd[p] <= wd[i]) break;
			Swap(i, p);
			i = p;
		}
	}

	private void Swap(int a, int b)
	{
		Object o = wo[a]; wo[a] = wo[b]; wo[b] = o;
		int t = wd[a]; wd[a] = wd[b]; wd[b] = t;
		t = wx[a]; wx[a] = wx[b]; wx[b] = t;
	}

	// the earliest entry due by now into popO / popX; false when none is due
	bool PopDue(int now)
	{
		int n = wd.Size();
		if (n == 0 || wd[0] > now) return false;
		popO = wo[0];
		popX = wx[0];
		n--;
		if (n > 0) { wo[0] = wo[n]; wd[0] = wd[n]; wx[0] = wx[n]; }
		wo.Pop(); wd.Pop(); wx.Pop();
		int i = 0;
		while (true)
		{
			int l = i * 2 + 1;
			if (l >= n) break;
			int s = l;
			if (l + 1 < n && wd[l + 1] < wd[l]) s = l + 1;
			if (wd[i] <= wd[s]) break;
			Swap(i, s);
			i = s;
		}
		return true;
	}

	static RSQGO_Wake Get(Class<RSQGO_Wake> cls, bool create)
	{
		let it = ThinkerIterator.Create(cls, STAT_HOLDER);
		let w = RSQGO_Wake(it.Next());
		if (!w && create)
		{
			w = RSQGO_Wake(new(cls));
			w.ChangeStatNum(STAT_HOLDER);
		}
		return w;
	}
}

class RSQGO_WakePlay : RSQGO_Wake {}     // actors (chunks, BD's resting dust and sound holders)
class RSQGO_WakeVT : RSQGO_Wake {}       // RSQGO_VT, RSQGO_VTFree (cosmetic)

extend class RSQGO_Manager
{
	const STAT_VT_TICK = 105;       // the engine's STAT_VISUALTHINKER (not exported to ZScript; the rig probe saw
	                                // every RSQGO_VT there, proof/bdperf/RESULT.md)
	const UP_S_PER_TIC = 16;        // still things looked at a tic (round robin)
	const UP_U_PER_TIC = 24;        // unseen emitters looked at a tic
	const UP_SETTLE = 35;           // an emitter is never parked in its first second (its first frames spawn its children)
	const REST_MIN = 20;            // a BD rest shorter than this is not worth a doze
	enum EUpKind { UK_NONE, UK_TOKEN, UK_STILL, UK_UNSEEN, UK_REST }

	transient RSQGO_Wake wkPlay, wkVT;
	RSQGO_Wake WakePlay(bool create)
	{
		if (wkPlay && !wkPlay.bDestroyed) return wkPlay;
		wkPlay = RSQGO_Wake.Get('RSQGO_WakePlay', create);
		return wkPlay;
	}
	RSQGO_Wake WakeVT(bool create)
	{
		if (wkVT && !wkVT.bDestroyed) return wkVT;
		wkVT = RSQGO_Wake.Get('RSQGO_WakeVT', create);
		return wkVT;
	}

	// Once a tic, before every thinker: what is due wakes now.
	void WakeTick()
	{
		int now = level.maptime;
		let wp = WakePlay(false);
		if (wp)
		{
			while (wp.PopDue(now))
			{
				let c = RSQGO_Chunk(wp.popO);
				if (c) { c.WakeDue(wp.popX); continue; }
				let a = Actor(wp.popO);
				if (!a) continue;
				// a BD rest: its frame runs out this tic, unless something set another state meanwhile
				if (a.tics == wp.popX) a.tics = 1;
				a.ChangeStatNum(Thinker.STAT_DEFAULT);
			}
		}
		let wv = WakeVT(false);
		if (wv && wv.wd.Size() && wv.wd[0] <= now)
		{
			RSQGO_Data dd = null;
			if (Ready()) dd = data;
			while (wv.PopDue(now))
			{
				let f = RSQGO_VTFree(wv.popO);
				if (f) { f.FreeWake(wv.popX, dd); continue; }
				let v = RSQGO_VT(wv.popO);
				if (v) v.WakeDue(wv.popX);
			}
		}
	}

	// ---- 2. Brutal Doom's things that need no tick
	// the still and unseen lists (saved: what they parked must be woken after a load too)
	Array<Actor> usA;
	Array<int> usPark;
	int usNext;
	Array<Actor> uuA;
	Array<int> uuPark;
	Array<int> uuSeen;
	Array<int> uuT0;
	int uuNext;
	// transient: losing them in a save only means a token or a dust stays awake
	transient Array<Actor> upTok;
	transient Array<Actor> upRest;
	transient Array<int> upRestT0;
	transient Map<Name, int> upKindOf;
	transient bool upLooked;
	transient Class<Actor> upTokCls, upBase1, upBase2, upBase3;
	transient Map<Name, int> upNames;      // 1 still, 2 unseen, 3 rest (by name)
	transient int upLast;                   // the switches last tic (-1: not yet read since the level / a load)
	transient bool upLastOk;
	transient int upStatTok, upStatStill, upStatUnseen, upStatRest, upStatWake;
	transient CVar upRespawnCv;

	private void UpLook()
	{
		upLooked = true;
		String n = "bd_Token";              // Strings, not literals: ZScript compiles before DECORATE
		upTokCls = n;
		n = "BDdecorationBase"; upBase1 = n;
		n = "BDdecorationBase2"; upBase2 = n;
		n = "BDdestroyabledecorative"; upBase3 = n;
		// BD's torch poles (Torches.dec; their flames are Decorations' loop emitters, never these) and BD's pickups
		// (MISC/Health2.dec, Ammo.dec, Artifact.dec): still on a -1 frame, or animated (then parked out of sight)
		static const Name stills[] = {
			'TallTorch_Red', 'TallTorch_Blue', 'TallTorch_Green', 'ShortTorch_Red', 'ShortTorch_Blue', 'ShortTorch_Green',
			'HealthPlus', 'HealthPlusNoCount', 'LightArmor', 'HeavyArmor', 'ArmorShard', 'ArmorShardNoCount', 'Stimpack2',
			'Medikit2', 'Clip2', 'EasyClip2', 'ClipBox2', 'RealismAmmoBox', 'EasyAmmoBox', 'AmmoRocket', 'AmmoRocketBox',
			'AmmoRocketBoxEZ', 'AmmoCell', 'AmmoCellPack', 'AmmoShell', 'AmmoShellBox', 'AmmoShellBoxEZ',
			'InvulnerabilitySphere_', 'LifeSphere', 'EnergySphere', 'BerserkPack', 'DemonStrengthRune2', 'RadSuits',
			'InvulnerabilitySphere_Vox', 'LifeSphere_Vox', 'EnergySphere_Vox' };
		for (int i = 0; i < stills.Size(); i++) upNames.Insert(stills[i], 2);
		static const Name rests[] = {
			'RevenantDust', 'RevenantDust2', 'RevenantPiece', 'DistantFireSoundRifle', 'DistantFireSoundShotgun',
			'DistantFireSoundHMG', 'DistantFireSoundMachinegun', 'DistantFireSoundSSG' };
		for (int i = 0; i < rests.Size(); i++) upNames.Insert(rests[i], 3);
		// every decoration whose idle spawn Decorations culls by sight (fx.zs fxDecorFrom: "<card> <class>")
		if (Ready())
		{
			MapIterator<String, bool> it;
			it.Init(data.fxDecorFrom);
			while (it.Next())
			{
				String k = it.GetKey();
				int sp = k.IndexOf(" ");
				if (sp < 0) continue;
				Name cn = k.Mid(sp + 1);
				if (!upNames.CheckKey(cn)) upNames.Insert(cn, 2);
			}
		}
	}

	// What a class is to the upkeep (cached per class name: one map read per spawn)
	int UpKind(Actor a)
	{
		Name n = a.GetClassName();
		int k;
		bool has;
		[k, has] = upKindOf.CheckValue(n);
		if (has) return k;
		if (!upLooked) UpLook();
		k = UK_NONE;
		Class<Actor> c = a.GetClass();
		int byName = upNames.GetIfExists(n);
		if (a.player || a.bIsMonster || a.bCountKill || a is 'RSQGO_Chunk') k = UK_NONE;
		else if (upTokCls && c is upTokCls) k = UK_TOKEN;
		else if (byName == 3) k = UK_REST;
		else if (byName == 2 && !a.bMissile) k = UK_UNSEEN;
		else if ((upBase1 && c is upBase1) || (upBase2 && c is upBase2) || (upBase3 && c is upBase3)) k = UK_STILL;
		upKindOf.Insert(n, k);
		return k;
	}

	int UpSwitches()
	{
		return (rsqgo_up_tokens ? 1 : 0) | (rsqgo_up_still ? 2 : 0) | (rsqgo_up_unseen ? 4 : 0) | (rsqgo_up_rests ? 8 : 0);
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (!a) return;
		int k = UpKind(a);
		if (k == UK_NONE) return;
		int sw = UpSwitches();
		// no thinker list is changed here (this runs inside the thinker pass): each is parked by UpTick, next tic
		if (k == UK_TOKEN) { if (sw & 1) upTok.Push(a); }
		else if (k == UK_STILL) { usA.Push(a); usPark.Push(0); }
		else if (k == UK_UNSEEN) { uuA.Push(a); uuPark.Push(0); uuSeen.Push(level.maptime); uuT0.Push(level.maptime); }
		else if (k == UK_REST) { if (sw & 8) { upRest.Push(a); upRestT0.Push(level.maptime); } }
	}

	// Damage wakes a parked still or emitter at once: its Pain or Death, already set by the damage, then ticks.
	override void WorldThingDamaged(WorldEvent e)
	{
		let a = e.Thing;
		if (!a) return;
		int k = upKindOf.GetIfExists(a.GetClassName());
		if (k == UK_STILL || k == UK_UNSEEN) UpWakeActor(a);
	}

	void UpWakeActor(Actor a)
	{
		for (int i = 0; i < usA.Size(); i++)
			if (usA[i] == a) { if (usPark[i]) { usPark[i] = 0; a.ChangeStatNum(Thinker.STAT_DEFAULT); upStatWake++; } return; }
		for (int i = 0; i < uuA.Size(); i++)
			if (uuA[i] == a) { if (uuPark[i]) { uuPark[i] = 0; a.ChangeStatNum(Thinker.STAT_DEFAULT); upStatWake++; } uuSeen[i] = level.maptime; return; }
	}

	// a lift, door or crusher moved this sector (SweepParked): a parked still thing or emitter on it ticks again, so it
	// falls with a fast floor as BD's does; the slow check parks it again once the mover is gone
	void UpWakeMoved(Actor a)
	{
		int k = upKindOf.GetIfExists(a.GetClassName());
		if (k == UK_STILL || k == UK_UNSEEN) UpWakeActor(a);
	}

	// still, as BD's own Tick would leave it: no state running, no motion, nothing moving its sector
	private bool UpStill(Actor a)
	{
		if (a.tics != -1) return false;
		if (a.vel.x != 0 || a.vel.y != 0 || a.vel.z != 0) return false;
		if (!a.bNoGravity && a.pos.z > a.floorz) return false;
		let s = a.CurSector;
		return !s || (!s.floordata && !s.ceilingdata);
	}

	private bool UpRespawning()
	{
		if (deathmatch) return true;
		if (!upRespawnCv) upRespawnCv = CVar.FindCVar("sv_itemrespawn");
		return upRespawnCv && upRespawnCv.GetBool();
	}

	void UpTick()
	{
		int sw = UpSwitches();
		if (!upLastOk || sw != upLast)
		{
			int was = upLastOk ? upLast : 15;
			upLastOk = true;
			upLast = sw;
			UpSwitchedOff(was & ~sw);
		}
		int now = level.maptime;
		// tokens given since last tic
		for (int i = 0; i < upTok.Size(); i++)
		{
			let t = Inventory(upTok[i]);
			if (t && t.Owner && t.tics == -1 && (sw & 1))
			{
				t.ChangeStatNum(STAT_PARKED_ACTOR);
				upStatTok++;
			}
		}
		upTok.Clear();
		// still things, a few a tic
		int n = usA.Size();
		bool respawn = UpRespawning();
		for (int k = 0; k < min(n, UP_S_PER_TIC); k++)
		{
			if (usNext >= usA.Size()) usNext = 0;
			int i = usNext++;
			let a = usA[i];
			if (!a || a.bDestroyed)
			{
				usA.Delete(i); usPark.Delete(i);
				usNext = i;
				if (usA.Size() == 0) break;
				continue;
			}
			bool want = (sw & 2) && UpStill(a) && !(respawn && a is 'Inventory') && !(a is 'Inventory' && Inventory(a).Owner);
			if (a is 'Inventory' && Inventory(a).Owner)
			{
				// picked up: AttachToOwner moved it already; no longer ours
				usA.Delete(i); usPark.Delete(i);
				usNext = i;
				if (usA.Size() == 0) break;
				continue;
			}
			usPark[i] = UpSet(a, want, usPark[i]);
		}
		// unseen emitters, a few a tic
		n = uuA.Size();
		for (int k = 0; k < min(n, UP_U_PER_TIC); k++)
		{
			if (uuNext >= uuA.Size()) uuNext = 0;
			int i = uuNext++;
			let a = uuA[i];
			bool gone = !a || a.bDestroyed || (a is 'Inventory' && Inventory(a).Owner);
			if (gone)
			{
				uuA.Delete(i); uuPark.Delete(i); uuSeen.Delete(i); uuT0.Delete(i);
				uuNext = i;
				if (uuA.Size() == 0) break;
				continue;
			}
			bool want = false;
			if (a.tics == -1) want = (sw & 2) && UpStill(a) && !(respawn && a is 'Inventory');    // on its -1 frame: a still thing
			else if ((sw & 4) && now - uuT0[i] >= UP_SETTLE && !(respawn && a is 'Inventory'))
			{
				bool moving = a.vel.x != 0 || a.vel.y != 0 || a.vel.z != 0 || (!a.bNoGravity && a.pos.z > a.floorz);
				let s = a.CurSector;
				if (moving || (s && (s.floordata || s.ceilingdata))) uuSeen[i] = now;
				else if (FxSeenAny(a.pos + (0, 0, a.height * 0.5))) uuSeen[i] = now;
				want = now - uuSeen[i] > FX_SHOW_HOLD;
			}
			uuPark[i] = UpSet(a, want, uuPark[i]);
		}
		// BD's rests: a dust or a sound holder that has come to its long frame dozes until it runs out
		if (upRest.Size())
		{
			RSQGO_Wake wp = null;
			if (sw & 8) wp = WakePlay(true);
			int w = 0;
			for (int i = 0; i < upRest.Size(); i++)
			{
				let a = upRest[i];
				if (!a || a.bDestroyed || !wp || now - upRestT0[i] > 700) continue;
				if (a.tics >= REST_MIN && a.vel.x == 0 && a.vel.y == 0 && a.vel.z == 0
					&& (a.bNoGravity || (a.bMoveWithSector && a.pos.z <= a.floorz)))
				{
					a.ClearInterpolation();
					a.ChangeStatNum(STAT_PARKED_ACTOR);
					// its Tick this tic would have counted one down: the frame runs out on tic now + tics - 1
					wp.Push(a, now + a.tics - 1, a.tics);
					upStatRest++;
					continue;
				}
				upRest[w] = a; upRestT0[w] = upRestT0[i]; w++;
			}
			if (w < upRest.Size()) { upRest.Resize(w); upRestT0.Resize(w); }
		}
	}

	// parks or wakes one entry; returns its new parked value
	private int UpSet(Actor a, bool want, int parked)
	{
		if (want && !parked)
		{
			a.ClearInterpolation();
			a.ChangeStatNum(STAT_PARKED_ACTOR);
			if (a.tics == -1) upStatStill++; else upStatUnseen++;
			return 1;
		}
		if (!want && parked)
		{
			a.ChangeStatNum(Thinker.STAT_DEFAULT);
			upStatWake++;
			return 0;
		}
		return parked;
	}

	// a switch turned off: everything it parked ticks again at once (Off = BD's own)
	private void UpSwitchedOff(int off)
	{
		if (off & 1)
		{
			let it = ThinkerIterator.Create('Inventory', STAT_PARKED_ACTOR);
			Inventory t;
			while (t = Inventory(it.Next()))
				if (t.Owner && upTokCls && t.GetClass() is upTokCls) t.ChangeStatNum(Thinker.STAT_INVENTORY);
		}
		if (off & 2)
		{
			for (int i = 0; i < usA.Size(); i++) if (usPark[i] && usA[i]) { usA[i].ChangeStatNum(Thinker.STAT_DEFAULT); usPark[i] = 0; }
			for (int i = 0; i < uuA.Size(); i++) if (uuPark[i] && uuA[i] && uuA[i].tics == -1) { uuA[i].ChangeStatNum(Thinker.STAT_DEFAULT); uuPark[i] = 0; }
		}
		if (off & 4)
		{
			for (int i = 0; i < uuA.Size(); i++) if (uuPark[i] && uuA[i] && uuA[i].tics != -1) { uuA[i].ChangeStatNum(Thinker.STAT_DEFAULT); uuPark[i] = 0; }
		}
		// rests (8): what dozes wakes on its own tic; nothing new dozes
		if (off & 8) { upRest.Clear(); upRestT0.Clear(); }
	}

	String UpDebugText()
	{
		int ps = 0, pu = 0;
		for (int i = 0; i < usPark.Size(); i++) ps += usPark[i];
		for (int i = 0; i < uuPark.Size(); i++) pu += uuPark[i];
		let wp = WakePlay(false);
		let wv = WakeVT(false);
		String t = String.Format("\cfRSQ Upkeep\c- %d tokens parked | still %d/%d parked | emitters %d/%d parked | %d rests dozed | %d woken | asleep: %d actors, %d visual",
			upStatTok, ps, usA.Size(), pu, uuA.Size(), upStatRest, upStatWake, wp ? wp.wd.Size() : 0, wv ? wv.wd.Size() : 0);
		upStatTok = upStatStill = upStatUnseen = upStatRest = upStatWake = 0;
		return t;
	}
}
