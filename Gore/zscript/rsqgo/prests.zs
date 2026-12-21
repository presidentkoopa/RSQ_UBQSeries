// ============================================================================
// RSQ Optimization for the Blood family (2026-12-21, owner: "run RSQ Optimize over Bloom and Blood"): ZBloody Hell and
// Bloom. Neither is built on Brutal Doom, so none of Brutal Doom's cards apply; their cost is the effects that come to
// rest and keep ticking: ZBloody Hell's BloodTrail puddles (a 50-tic frame, faded 0.07 each pass, 750 tics),
// FlyingBlood's splats (225-tic frames, 2,250 tics), gibs, casings and debris on -1 or 200-600 tic frames.
//
// NOTHING IS REPLAYED. The mod's own actor lies where it landed, in its own state, and SLEEPS: moved to a statnum that
// is never ticked (STAT_PARKED_ACTOR) once it is at rest in a frame of PR_MIN tics or more, or -1:
//   - a timed frame comes due on the very tic it would have run out: its next state is entered then, as its own Tick
//     would enter it (the fade, the sound, the next pass of its loop, a Stop that removes it); a next frame of
//     PR_KEEP tics or more sleeps on (a fade loop sleeps pass by pass, never waking), a shorter one wakes and ticks;
//   - a -1 frame sleeps until something touches it.
// Anything that touches a sleeper wakes it, its frame keeping the tics it had left: damage (its Pain or Death, already
// set, ticks from then on), a lift, door or 3D floor moving its sector or one beside it (the manager's sweep of moving
// sectors, manager.zs SweepSec: every sleeper is listed by its sector), a script giving it another state or a push
// giving it speed (a slow check, PR_CHECK a tic), the switch turned off. Not put to sleep: anything moving, in the air,
// shootable in a timed frame, on a sector whose floor or ceiling is moving, or pushed by wind (+WINDTHRUST on a
// SECF_PUSH sector).
//
// ZBloody Hell's invisible, never-removed BloodPools are not kept at all (RSQGO_Gone, below; owner 2026-12-21).
//
// Which classes: zscript/rsqgo/parents_blood.zs, generated from each mod's own DECORATE by tools/gen_parent_blood.py;
// each mod is known by a class only it defines. Without either mod this is one class lookup per level, and nothing.
// The switch: Sleep Through Rests (rsqgo_up_rests), as for Brutal Doom's resting dust.
// ============================================================================

// ZBloody Hell's BloodTrail leaves the engine's Hexen BloodPool (BDPL A -1) once per puddle: a sprite ZBloody Hell does
// not have, so it is never seen, and it never goes away (1,100 after one 40-monster fight on the rig). Owner
// 2026-12-21: skip them while ZBloody Hell is loaded. CheckReplacement cannot cancel a spawn, so this stands in and is
// gone on its first tic (PostBeginPlay: never in Spawn itself, where the spawner still uses the actor).
class RSQGO_Gone : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOSECTOR
		+NOINTERACTION
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		RenderStyle "None";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Stop;
	}
	override void PostBeginPlay()
	{
		Destroy();
	}
}

extend class RSQGO_Manager
{
	const PR_MIN = 20;              // tools/gen_parent_blood.py REST_MIN: a shorter frame is not worth a sleep
	const PR_KEEP = 4;              // once asleep, a next frame this long is slept through too (stepped here, not ticked)
	const PR_WATCH_TICS = 1400;     // a watched actor not at rest by then is dropped (it can still be watched again)
	const PR_CHECK = 128;           // sleepers looked at a tic (pushed, or given another state)
	const PR_RING = 8192;           // the wake ring: one bucket a tic, 8192 tics ahead (a longer frame is not slept)

	transient int prSeen;           // 0 not looked this level / since the load, 1 no Blood family mod, 2 one is loaded
	transient bool prZbh;           // ZBloody Hell is the one loaded (its invisible BloodPools are skipped)
	transient Map<Name, int> prKind;
	transient Array<Actor> prW;     // watched: a rest class, not asleep
	transient Array<int> prWT0;
	transient int prWNext;
	transient bool prWasOn;
	transient int prStatPark, prStatWake, prStatEarly, prStatSkip;
	transient double prMs;
	// the sleepers, one SLOT each (saved: they must wake after a load)
	Array<Actor> prTA;              // slot -> actor (null: free, or woken early and waiting for its bucket)
	Array<int> prTDue;              // the tic its frame runs out; -1: a -1 frame (in no bucket)
	Array<int> prTTics;             // its tics when it fell asleep (a script that set another state changes them)
	Array<int> prTLink;             // the next slot in the same wake bucket (-1: last)
	Array<int> prTSec;              // the sector it sleeps in (-1: in no sector list)
	Array<int> prSNext;             // the sector list: next and previous slot
	Array<int> prSPrev;
	Array<int> prTFree;
	Array<int> prRing;              // PR_RING buckets: the first slot due on that tic (-1: none); empty until used
	Array<int> prSecHead;           // per sector: its first sleeper's slot (-1: none)
	int prTNext;
	int prAsleep;                   // sleepers now

	bool PrActive()
	{
		if (!prSeen)
		{
			prSeen = 1;
			prKind.Clear();
			Class<Actor> m = RSQGO_ParentsBlood.ZBH_MARK[0];
			prZbh = m != null;
			if (m) { prSeen = 2; for (int i = 0; i < RSQGO_ParentsBlood.ZBH_RESTS.Size(); i++) prKind.Insert(RSQGO_ParentsBlood.ZBH_RESTS[i], 1); }
			m = RSQGO_ParentsBlood.BLOOM_MARK[0];
			if (m) { prSeen = 2; for (int i = 0; i < RSQGO_ParentsBlood.BLOOM_RESTS.Size(); i++) prKind.Insert(RSQGO_ParentsBlood.BLOOM_RESTS[i], 1); }
			if (rsqgo_debug && prSeen == 2) Console.Printf("[RSQGO] Blood family loaded: %d classes sleep through their long frames", prKind.CountUsed());
		}
		return prSeen == 2;
	}

	// CheckReplacement (manager.zs), first of all: ZBloody Hell's invisible BloodPool is never kept (RSQGO_Gone). Not
	// behind a switch: it is never seen and only piles up.
	bool PrSkip(ReplaceEvent e)
	{
		if (prSeen == 1 || !PrActive() || !prZbh) return false;
		if (e.Replacee.GetClassName() != 'BloodPool') return false;
		e.Replacement = 'RSQGO_Gone';
		prStatSkip++;
		return true;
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
		if (a.bWindThrust && (s.Flags & Sector.SECF_PUSH)) return false;
		return true;
	}

	// ---- slots
	private int PrSlot()
	{
		int x;
		if (prTFree.Size()) { x = prTFree[prTFree.Size() - 1]; prTFree.Pop(); return x; }
		x = prTA.Size();
		prTA.Push(null); prTDue.Push(-1); prTTics.Push(0); prTLink.Push(-1); prTSec.Push(-1); prSNext.Push(-1); prSPrev.Push(-1);
		return x;
	}

	private void PrSecLink(int x, int sn)
	{
		int ns = level.sectors.Size();
		if (prSecHead.Size() != ns) { prSecHead.Resize(ns); for (int i = 0; i < ns; i++) prSecHead[i] = -1; }
		if (sn < 0 || sn >= ns) { prTSec[x] = -1; return; }
		prTSec[x] = sn;
		prSPrev[x] = -1;
		prSNext[x] = prSecHead[sn];
		if (prSNext[x] >= 0) prSPrev[prSNext[x]] = x;
		prSecHead[sn] = x;
	}

	private void PrSecUnlink(int x)
	{
		int sn = prTSec[x];
		if (sn < 0) return;
		int p = prSPrev[x], n = prSNext[x];
		if (p >= 0) prSNext[p] = n;
		else if (sn < prSecHead.Size() && prSecHead[sn] == x) prSecHead[sn] = n;
		if (n >= 0) prSPrev[n] = p;
		prTSec[x] = -1;
		prSNext[x] = -1;
		prSPrev[x] = -1;
	}

	// a timed slot goes into the bucket of its due tic
	private void PrRingAdd(int x)
	{
		if (prRing.Size() != PR_RING) { prRing.Resize(PR_RING); for (int i = 0; i < PR_RING; i++) prRing[i] = -1; }
		int b = prTDue[x] % PR_RING;
		prTLink[x] = prRing[b];
		prRing[b] = x;
	}

	private void PrPark(Actor a, int now)
	{
		a.ClearInterpolation();
		a.ChangeStatNum(STAT_PARKED_ACTOR);
		prStatPark++;
		prAsleep++;
		int x = PrSlot();
		prTA[x] = a;
		prTTics[x] = a.tics;
		PrSecLink(x, a.CurSector ? a.CurSector.sectornum : -1);
		if (a.tics == -1) { prTDue[x] = -1; return; }
		// its Tick this tic would have counted one down: the frame runs out on tic now + tics - 1 (upkeep.zs rests)
		prTDue[x] = now + a.tics - 1;
		PrRingAdd(x);
	}

	// awake again: ticking, and watched for its next long frame
	private void PrUnpark(Actor a)
	{
		a.ChangeStatNum(Thinker.STAT_DEFAULT);
		prW.Push(a);
		prWT0.Push(level.maptime);
	}

	// slot x's sleeper wakes now, before its frame ran out: the frame keeps the tics it had left. A timed slot stays in
	// its bucket, empty, and is freed when the bucket comes due; a -1 slot is freed now.
	private void PrWakeSlot(int x, int now)
	{
		let a = prTA[x];
		if (!a) return;
		prTA[x] = null;
		PrSecUnlink(x);
		prAsleep--;
		if (prTDue[x] < 0) prTFree.Push(x);
		if (a.bDestroyed) return;
		if (prTDue[x] >= 0 && a.tics == prTTics[x]) a.tics = max(1, prTDue[x] - now + 1);
		PrUnpark(a);
		prStatEarly++;
	}

	// manager.zs SweepSec: a sector moved (a lift, a door, a 3D floor, a crusher) or one beside it did: what sleeps in
	// it wakes, and its own Tick follows the floor as before
	void PrSecMoved(Sector s)
	{
		if (prSeen != 2 || !s || s.sectornum >= prSecHead.Size()) return;
		int x = prSecHead[s.sectornum];
		int now = level.maptime;
		while (x >= 0)
		{
			int nx = prSNext[x];
			PrWakeSlot(x, now);
			x = nx;
		}
	}

	// WorldThingDamaged (upkeep.zs): a sleeper that is hit plays its Pain or Death from now (its sector's list)
	void PrDamaged(Actor a)
	{
		if (prSeen != 2 || !a.CurSector || !prKind.CheckKey(a.GetClassName())) return;
		int sn = a.CurSector.sectornum;
		if (sn >= prSecHead.Size()) return;
		for (int x = prSecHead[sn]; x >= 0; x = prSNext[x]) if (prTA[x] == a) { PrWakeSlot(x, level.maptime); return; }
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
				if (a && prTDue[x] != now) { prTLink[x] = prRing[b]; prRing[b] = x; x = nx; continue; }   // (never: no frame is PR_RING long)
				if (!a)
				{
					// woken early (already off its sector's list), or destroyed asleep (a pointer to it reads null)
					if (prTSec[x] >= 0) { PrSecUnlink(x); prAsleep--; }
					prTDue[x] = -1; prTFree.Push(x); x = nx; continue;
				}
				if (a.bDestroyed) { prTA[x] = null; PrSecUnlink(x); prAsleep--; prTDue[x] = -1; prTFree.Push(x); x = nx; continue; }
				if (a.tics != prTTics[x])
				{
					// a script gave it another state while it slept: it ticks from now, as it stands
					prTA[x] = null; PrSecUnlink(x); prAsleep--; prTDue[x] = -1; prTFree.Push(x);
					PrUnpark(a);
					prStatEarly++;
					x = nx;
					continue;
				}
				// its frame runs out on this tic: its next state, entered here as its own Tick would enter it this tic
				// (the fade, the sound, the next pass of its loop; a Stop removes it)
				a.SetState(a.CurState.NextState);
				prStatWake++;
				if (!a || a.bDestroyed) { prTA[x] = null; PrSecUnlink(x); prAsleep--; prTDue[x] = -1; prTFree.Push(x); x = nx; continue; }
				if (a.tics != -1 && a.tics >= PR_KEEP && a.tics < PR_RING && !a.bShootable && PrAtRest(a))
				{
					// a frame of PR_KEEP tics or more: asleep through it too, in the same slot
					prTDue[x] = now + a.tics;
					prTTics[x] = a.tics;
					PrRingAdd(x);
					x = nx;
					continue;
				}
				if (a.tics == -1 && PrAtRest(a))
				{
					prTDue[x] = -1;
					prTTics[x] = -1;
					x = nx;
					continue;
				}
				// a short frame: awake, and its Tick this tic must not count the frame's first tic
				prTA[x] = null; PrSecUnlink(x); prAsleep--; prTDue[x] = -1; prTFree.Push(x);
				if (a.tics > 0) a.tics++;
				PrUnpark(a);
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
		// the sleepers, a few a tic: pushed, or given another state by a script
		int nt = prTA.Size();
		for (int k = 0; k < min(PR_CHECK, nt); k++)
		{
			if (prTNext >= nt) prTNext = 0;
			int x = prTNext++;
			let a = prTA[x];
			if (!a)
			{
				// a -1 sleeper destroyed (A_QueueCorpse) reads as null: its slot is freed here (a timed one by its bucket)
				if (prTDue[x] < 0 && prTSec[x] >= 0) { PrSecUnlink(x); prAsleep--; prTFree.Push(x); }
				continue;
			}
			if (a.tics != prTTics[x] || a.vel.x != 0 || a.vel.y != 0 || a.vel.z != 0) PrWakeSlot(x, now);
		}
		if (rsqgo_debug) prMs += MSTimeF() - t0;
	}

	// Sleep Through Rests turned off: every sleeper ticks again at once, its frame keeping the tics it had left
	// (they stay watched: switched on again, they fall asleep again)
	private void PrWakeAll(int now)
	{
		for (int x = 0; x < prTA.Size(); x++) if (prTA[x]) PrWakeSlot(x, now);
	}

	String PrDebugText()
	{
		String s = String.Format("\cfRSQ Blood family\c- asleep %d | watched %d | %d fell asleep, %d frames stepped asleep, %d woke early | %d BloodPools skipped | %.3f ms a tic",
			prAsleep, prW.Size(), prStatPark, prStatWake, prStatEarly, prStatSkip, prMs / DEBUG_EVERY);
		prStatPark = prStatWake = prStatEarly = prStatSkip = 0;
		prMs = 0;
		return s;
	}
}
