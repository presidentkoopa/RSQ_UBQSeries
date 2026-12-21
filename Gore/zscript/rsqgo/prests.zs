// ============================================================================
// RSQ Optimization for the Blood family (2026-12-21, owner: "run RSQ Optimize over Bloom and Blood"): ZBloody Hell and
// Bloom. Neither is built on Brutal Doom, so none of Brutal Doom's cards apply; their cost is the effects that come to
// rest and keep ticking: ZBloody Hell's BloodTrail puddles (a 50-tic frame, faded 0.07 each pass, 750 tics),
// FlyingBlood's splats (225-tic frames, 2,250 tics), the engine's invisible Hexen BloodPool that BloodTrail leaves
// (BDPL A -1, forever), gibs, casings and debris on -1 or 200-600 tic frames.
//
// NOTHING IS TAKEN OVER OR REPLAYED. The mod's own actor lies where it landed, in its own state, and SLEEPS: moved to a
// statnum that is never ticked (STAT_PARKED_ACTOR) once it is at rest in a frame of PR_MIN tics or more, or -1:
//   - a timed frame comes due on the very tic it would have run out: its next state is entered then, as its own Tick
//     would enter it (the fade, the sound, the next pass of its loop, a Stop that removes it); a next frame of
//     PR_KEEP tics or more sleeps on (a fade loop sleeps pass by pass, never waking), a shorter one wakes and ticks;
//   - a -1 frame sleeps until something touches it: damage (its Pain or Death, already set, ticks from then on), a
//     script giving it another state or a push giving it speed (a slow check, PR_CHECK a tic), a switch turned off.
// Never asleep on a sector that can move: one with a tag, or beside a line with a special (doors, lifts, crushers, 3D
// floors, scrollers and anything a script moves by tag are all reached that way); a lift carries the mod's resting
// blood as the engine always has. Not parked either: anything moving, in the air, shootable in a timed frame, or pushed
// by wind (+WINDTHRUST on a SECF_PUSH sector). Should an untagged sector move after all, the manager's sweep of moving
// sectors (manager.zs SweepSec) wakes what sleeps on it.
//
// Which classes: zscript/rsqgo/parents_blood.zs, generated from each mod's own DECORATE by tools/gen_parent_blood.py;
// each mod is known by a class only it defines. Without either mod this is one class lookup per level, and nothing.
// The switch: Sleep Through Rests (rsqgo_up_rests), as for Brutal Doom's resting dust.
// ============================================================================

extend class RSQGO_Manager
{
	const PR_MIN = 20;              // tools/gen_parent_blood.py REST_MIN: a shorter frame is not worth a sleep
	const PR_KEEP = 4;              // once asleep, a next frame this long is slept through too (stepped here, not ticked)
	const PR_WATCH_TICS = 1400;     // a watched actor not at rest by then is dropped (it can still be watched again)
	const PR_CHECK = 96;            // sleeping actors looked at a tic (pushed, or given another state)
	const PR_RING = 8192;           // the wake ring: one bucket a tic, 8192 tics ahead (a longer frame is not parked)

	transient int prSeen;           // 0 not looked this level / since the load, 1 no Blood family mod, 2 one is loaded
	transient Map<Name, int> prKind;
	transient Array<Actor> prW;     // watched: a rest class, not asleep
	transient Array<int> prWT0;
	transient int prWNext;
	transient bool prWasOn;
	transient int prStatPark, prStatWake, prStatEarly;
	// asleep (saved: they must wake after a load)
	Array<Actor> prTA;              // timed frames: slot -> actor (null: free)
	Array<int> prTDue;              // the tic its frame runs out
	Array<int> prTTics;             // its tics when it fell asleep (a script that set another state changes them)
	Array<int> prTFree;
	Array<int> prTLink;             // the next slot in the same wake bucket (-1: last)
	Array<int> prRing;              // PR_RING buckets: the first slot due on that tic (-1: none); empty until used
	int prTNext;
	Array<Actor> prPA;              // -1 frames
	int prPNext;
	transient double prMs;
	transient Array<int> prMov;     // per sector: 1 can move (a tag, or a line special beside it): nothing sleeps there

	bool PrActive()
	{
		if (!prSeen)
		{
			prSeen = 1;
			prKind.Clear();
			Class<Actor> m = RSQGO_ParentsBlood.ZBH_MARK[0];
			if (m) { prSeen = 2; for (int i = 0; i < RSQGO_ParentsBlood.ZBH_RESTS.Size(); i++) prKind.Insert(RSQGO_ParentsBlood.ZBH_RESTS[i], 1); }
			m = RSQGO_ParentsBlood.BLOOM_MARK[0];
			if (m) { prSeen = 2; for (int i = 0; i < RSQGO_ParentsBlood.BLOOM_RESTS.Size(); i++) prKind.Insert(RSQGO_ParentsBlood.BLOOM_RESTS[i], 1); }
			if (prSeen == 2) PrMovable();
			if (rsqgo_debug && prSeen == 2) Console.Printf("[RSQGO] Blood family loaded: %d classes sleep through their long frames", prKind.CountUsed());
		}
		return prSeen == 2;
	}

	// the sectors that can move this level: tagged, or beside a line with a special (a manual door or lift acts on the
	// line's own sectors)
	private void PrMovable()
	{
		int ns = level.sectors.Size();
		prMov.Resize(ns);
		for (int i = 0; i < ns; i++)
		{
			let s = level.sectors[i];
			int m = 0;
			for (int j = 0; j < s.CountTags(); j++) if (s.GetTag(j) != 0) { m = 1; break; }
			prMov[i] = m;
		}
		for (int i = 0; i < level.lines.Size(); i++)
		{
			let l = level.lines[i];
			if (!l.special) continue;
			if (l.frontsector) prMov[l.frontsector.sectornum] = 1;
			if (l.backsector) prMov[l.backsector.sectornum] = 1;
		}
	}

	// WorldThingSpawned (upkeep.zs): a rest class is watched from its spawn (also while the switch is off, so turning
	// it on finds them)
	void PrSpawned(Actor a)
	{
		if (!PrActive()) return;
		if (!prKind.CheckKey(a.GetClassName())) return;
		prW.Push(a);
		prWT0.Push(level.maptime);
	}

	// in a frame worth a sleep: -1, or PR_MIN tics or more (not shootable: a hit must find its frame's tics right)
	private bool PrLong(Actor a)
	{
		return a.tics == -1 || (a.tics >= PR_MIN && a.tics < PR_RING && !a.bShootable);
	}

	// at rest where its own Tick would change nothing until the frame runs out
	private bool PrAtRest(Actor a)
	{
		if (a.vel.x != 0 || a.vel.y != 0 || a.vel.z != 0) return false;
		if (!a.bNoGravity && a.pos.z > a.floorz) return false;
		if (a.player || a.bIsMonster) return false;
		let s = a.CurSector;
		if (!s) return false;
		if (s.floordata || s.ceilingdata) return false;
		if (s.sectornum < prMov.Size() && prMov[s.sectornum]) return false;
		if (a.bWindThrust && (s.Flags & Sector.SECF_PUSH)) return false;
		return true;
	}

	private void PrPark(Actor a, int now)
	{
		a.ClearInterpolation();
		a.ChangeStatNum(STAT_PARKED_ACTOR);
		prStatPark++;
		if (a.tics == -1) { prPA.Push(a); return; }
		int x;
		if (prTFree.Size()) { x = prTFree[prTFree.Size() - 1]; prTFree.Pop(); }
		else { x = prTA.Size(); prTA.Push(null); prTDue.Push(0); prTTics.Push(0); prTLink.Push(-1); }
		if (prRing.Size() != PR_RING) { prRing.Resize(PR_RING); for (int i = 0; i < PR_RING; i++) prRing[i] = -1; }
		prTA[x] = a;
		// its Tick this tic would have counted one down: the frame runs out on tic now + tics - 1 (upkeep.zs rests)
		prTDue[x] = now + a.tics - 1;
		prTTics[x] = a.tics;
		int b = prTDue[x] % PR_RING;
		prTLink[x] = prRing[b];
		prRing[b] = x;
	}

	// awake again: ticking, and watched for its next long frame
	private void PrUnpark(Actor a)
	{
		a.ChangeStatNum(Thinker.STAT_DEFAULT);
		prW.Push(a);
		prWT0.Push(level.maptime);
	}

	// a timed sleeper woken before its frame ran out: the frame keeps the tics it had left. Its slot stays in its
	// bucket, empty, and is freed when the bucket comes due.
	private void PrWakeSlot(int x, int now)
	{
		let a = prTA[x];
		prTA[x] = null;
		if (!a || a.bDestroyed) return;
		if (a.tics == prTTics[x]) a.tics = max(1, prTDue[x] - now + 1);
		PrUnpark(a);
		prStatEarly++;
	}

	// manager.zs SweepSec: a sector moved (never one that PrMovable expected: a script moved an untagged one): what
	// sleeps on it wakes, its frame keeping the tics it had left, and its own Tick follows the floor
	void PrMoved(Actor a)
	{
		if (prSeen != 2 || a.vel.x != 0 || a.vel.y != 0 || a.vel.z != 0 || !a.CurSector) return;
		int sn = a.CurSector.sectornum;
		if (sn < prMov.Size() && prMov[sn]) return;      // nothing sleeps on a sector that can move
		PrDamaged(a);
	}

	// WorldThingDamaged (upkeep.zs): a sleeper that is hit plays its Pain or Death from now
	void PrDamaged(Actor a)
	{
		if (prSeen != 2 || !prKind.CheckKey(a.GetClassName())) return;
		for (int i = 0; i < prPA.Size(); i++) if (prPA[i] == a) { prPA.Delete(i); PrUnpark(a); prStatEarly++; return; }
		for (int x = 0; x < prTA.Size(); x++) if (prTA[x] == a) { PrWakeSlot(x, level.maptime); return; }
	}

	// once a tic, before the thinkers (WorldTick, after UpTick)
	void PrTick()
	{
		if (!PrActive()) return;
		int now = level.maptime;
		bool on = rsqgo_up_rests;
		if (!on)
		{
			if (prWasOn) PrWakeAll(now);
			prWasOn = false;
			return;
		}
		prWasOn = true;
		if (rsqgo_debug && now % DEBUG_EVERY == 0) Console.Printf("%s", PrDebugText());
		double t0 = rsqgo_debug ? MSTimeF() : 0;
		// due now: the frame runs out on this tic's own tick
		if (prRing.Size() == PR_RING)
		{
			int b = now % PR_RING;
			int x = prRing[b];
			prRing[b] = -1;
			while (x >= 0)
			{
				int nx = prTLink[x];
				let a = prTA[x];
				bool due = prTDue[x] == now;
				if (!due && a) { prTLink[x] = prRing[b]; prRing[b] = x; x = nx; continue; }   // (never: no frame is PR_RING long)
				prTA[x] = null;
				if (!a || a.bDestroyed) { prTFree.Push(x); x = nx; continue; }
				if (a.tics != prTTics[x])
				{
					// a script gave it another state while it slept: it ticks from now, as it stands
					prTFree.Push(x);
					a.ChangeStatNum(Thinker.STAT_DEFAULT);
					prW.Push(a); prWT0.Push(now);
					prStatEarly++;
					x = nx;
					continue;
				}
				// its frame runs out on this tic: its next state, entered here as its own Tick would enter it this tic
				// (the fade, the sound, the next pass of its loop; a Stop removes it)
				a.SetState(a.CurState.NextState);
				prStatWake++;
				if (!a || a.bDestroyed) { prTFree.Push(x); x = nx; continue; }
				if (a.tics != -1 && a.tics >= PR_KEEP && a.tics < PR_RING && !a.bShootable && PrAtRest(a))
				{
					// a frame of PR_KEEP tics or more: asleep through it too, in the same slot
					prTA[x] = a;
					prTDue[x] = now + a.tics;
					prTTics[x] = a.tics;
					int b2 = prTDue[x] % PR_RING;
					prTLink[x] = prRing[b2];
					prRing[b2] = x;
					x = nx;
					continue;
				}
				prTFree.Push(x);
				if (a.tics == -1 && PrAtRest(a)) { prPA.Push(a); x = nx; continue; }
				// a short frame: awake, and its Tick this tic must not count the frame's first tic
				if (a.tics > 0) a.tics++;
				a.ChangeStatNum(Thinker.STAT_DEFAULT);
				prW.Push(a); prWT0.Push(now);
				x = nx;
			}
		}
		// the watched: a quarter of the list a tic (a rest lasts PR_MIN tics or more)
		int n = prW.Size();
		int todo = (n + 3) / 4;
		if (prWNext >= n) prWNext = 0;
		for (int k = 0; k < todo && prW.Size(); k++)
		{
			if (prWNext >= prW.Size()) prWNext = 0;
			int i = prWNext;
			let a = prW[i];
			bool drop = !a || a.bDestroyed || now - prWT0[i] > PR_WATCH_TICS;
			if (!drop && PrLong(a) && PrAtRest(a))
			{
				PrPark(a, now);
				drop = true;
			}
			if (drop)
			{
				int last = prW.Size() - 1;
				prW[i] = prW[last]; prWT0[i] = prWT0[last];
				prW.Pop(); prWT0.Pop();
				continue;       // the one moved into i is looked at next
			}
			prWNext++;
		}
		// the sleepers, a few a tic: pushed, given another state, or on a sector that started moving with no mover
		// carrying it (a mover carries it: MOVEWITHSECTOR)
		for (int k = 0; k < PR_CHECK && prPA.Size(); k++)
		{
			if (prPNext >= prPA.Size()) prPNext = 0;
			let a = prPA[prPNext];
			if (!a || a.bDestroyed) { prPA.Delete(prPNext); continue; }
			if (a.tics != -1 || a.vel.x != 0 || a.vel.y != 0 || a.vel.z != 0)
			{
				prPA.Delete(prPNext);
				PrUnpark(a);
				prStatEarly++;
				continue;
			}
			prPNext++;
		}
		int nt = prTA.Size();
		for (int k = 0; k < min(PR_CHECK, nt); k++)
		{
			if (prTNext >= nt) prTNext = 0;
			int x = prTNext++;
			let a = prTA[x];
			if (!a) continue;          // free, or destroyed asleep (A_QueueCorpse): its wake frees the slot
			if (a.tics != prTTics[x] || a.vel.x != 0 || a.vel.y != 0 || a.vel.z != 0) PrWakeSlot(x, now);
		}
		if (rsqgo_debug) prMs += MSTimeF() - t0;
	}

	// Sleep Through Rests turned off: every sleeper ticks again at once, its frame keeping the tics it had left
	private void PrWakeAll(int now)
	{
		for (int i = 0; i < prPA.Size(); i++) if (prPA[i] && !prPA[i].bDestroyed) PrUnpark(prPA[i]);
		prPA.Clear();
		for (int x = 0; x < prTA.Size(); x++) if (prTA[x]) PrWakeSlot(x, now);
		// (they stay watched: switched on again, they fall asleep again)
	}

	String PrDebugText()
	{
		int t = 0;
		for (int x = 0; x < prTA.Size(); x++) if (prTA[x]) t++;
		String s = String.Format("\cfRSQ Blood family\c- asleep: %d in timed frames, %d on -1 frames | watched %d | %d fell asleep, %d woke on time, %d woke early | %.3f ms a tic",
			t, prPA.Size(), prW.Size(), prStatPark, prStatWake, prStatEarly, prMs / DEBUG_EVERY);
		prStatPark = prStatWake = prStatEarly = 0;
		prMs = 0;
		return s;
	}
}
