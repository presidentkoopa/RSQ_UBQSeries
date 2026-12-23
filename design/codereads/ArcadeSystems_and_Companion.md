# RSQ Arcade Systems and RSQ Companion: structure and cost, read on 2026-12-23

Asked by the owner at 11:38: "code read those two, i want opinions on structire and concerns about performance".
Read at main 90b7b42f8 by the rewrite session. READ ONLY: nothing in either mod was changed, built or run, and nothing
here was timed. Every "cost" below is a count taken from the code, with the function named so it can be checked.
How it was read: every event handler's per-tic and per-hit function in full; the rest by a listing of each function's
size and what it calls (whole-level walks, sight checks, strings, spawns).

## RSQ Companion (3,929 lines; 2,550 its own, the rest the stamped menu and the generated body tables)

STRUCTURE. Small and tidy. Two handlers (RSQCO_Handler, RSQCO_Hands), one marine actor, one body object, 18 body and
gun pieces. Settings are found once and kept. Debug prints sit behind its debug switch. The body is copied out of RSQ
Avatar by a tool, so it needs no other mod. Two functions carry most of it and are too long to change safely:
`RSQCO_Marine.Think` (marine.zs 884-1127, 244 lines) and `RSQCO_Body.Pose` (body.zs 316-761, 446 lines).

COST, most worrying first:
1. `RSQCO_Marine.Pick` (marine.zs 567-590), every 8 tics. It walks every thing within 1,024 units, stops after 200
   things, and runs a line-of-sight check on EVERY awake monster among them before choosing. In a crowd that is up to
   200 sight checks in one tic, once every 8 tics: a spike, not a steady cost.
   It is also a behavior risk: the 200 counts gore, corpses and pickups too, so in a mess he may never reach the
   monsters. Cheaper and safer: skip what is not a live monster before counting, sort by distance, sight-check only
   the nearest few.
2. `RSQCO_Body.Pose` every tic, seen or not: 41 angle and root calls and 18 pieces moved. One companion, so small;
   it could rest when he is out of view or far away.
3. `RSQCO_Marine.Think` every tic: 3 traces and a sight check on his target. One actor. Fine.
4. `RSQCO_Handler.WorldThingSpawned` keeps the newest 64 shots for his dodge. With True Bullets on, every bullet of
   yours passes through it; the work per bullet is tiny. Fine.
His models are 35,116 triangles, of which the shotgun is 18,832.

## RSQ Arcade Systems (15,492 lines in 35 files)

STRUCTURE.
- 19 event handlers, all loaded on EVERY map (MAPINFO GameInfo). Most are only for the room, the title or the
  screens after a death and return at once elsewhere. They could be named on the room's and the title's own maps
  instead, so a fight carries only the five that work there (Stats, Bestiary, Continue, StageCard, Radio).
- They find one another by name: 46 `EventHandler.Find` calls, and everything reads the state of one handler
  (RSQAS_Handler: inRoom, run, building, leaving). MemCardRoom (memcard.zs 158) and Toys (toys.zs 541) do that find
  every tic on every map before they know whether they are needed.
- It is written for one player: 27 uses of the local-player shortcut and many "not in multiplayer" exits. That is
  honest, but it is not the series' rule (play code the same on every machine).
- Stats keeps its own record of every shot, hit and kill beside RSQ Score's. Two mods now listen to every blow.
- No drawing on the HUD each frame anywhere. Good: its screens are things in the world.
- The room is 13 copies of one map made by a tool, one a cluster. Fine.

COST IN A FIGHT, most worrying first:
1. `RSQAS_Bestiary.Meet` (bestiary.zs 226-235), called from `WorldThingDamaged` (308-315) on EVERY hit you land.
   It looks for the monster in `pool`, the list of every monster on the map you have not yet met, one by one. Once a
   monster is met it is taken off the list, so every later hit on it walks the WHOLE list and finds nothing. On a
   Maps of Chaos map that list starts in the thousands. A shotgun blast or a burst of True Bullets is dozens of hits
   in a tic, each walking it. This is the one that can cost real time in a big fight. Cheaper: mark the monster
   itself as met (or remember the last few misses) so a met monster is answered without the walk.
   The Bestiary has no off switch and works on every map, on a route or not.
2. `RSQAS_Stats.WorldThingDamaged` (stats.zs 212-238) on every hit while on a route: the gun's class name as text,
   compared letter by letter against the list of guns (`Gun`, 155), a walk of the list of your shots in flight
   (`GunOf`, 176; with True Bullets every bullet is on that list), and for a hit on you the monster's name as text
   against another list plus a question to RSQ Monsters for its color. RSQ Score's rewrite took exactly this kind of
   text out of its hit path. Numbers for names would do it here too.
3. `RSQAS_Stats.WorldThingDied` (239-257): every death makes a lower-case copy of the class name to look for
   "barrel". `RSQAS_Stats.WorldTick` (287-338) asks each hand's gun for its "Reload" state by name every tic. Small,
   steady, avoidable (remember it per gun).
4. `RSQAS_Bestiary.WorldTick` (246-276): at most 24 monsters looked at and 4 sight checks a tic. Bounded. Fine.
   After a load it walks every actor once. Fine.
5. `RSQAS_ArenaGuard.WorldThingSpawned` (arena.zs 1476): every thing born on every map is tested against the arena's
   place in the room (plain arithmetic). Harmless in cost; it does not check that the map is the room.
6. The stage card at a map's start is letters as things in the world, gone about 4 seconds after the last letter.

COST IN THE ROOM (not a fight; it is its own map): 266,498 triangles of models (bar 40,180, crane 35,455, hockey
29,480, pool 14,244), and its signs are letters as separate things. Not counted how many stand at once.

Pack: 68.7 MB, of which models 50 MB and pictures 28 MB before packing.

## What I would do first, if asked (for those mods' own sessions; nothing was touched)
1. Bestiary: no list walk for a monster already met.
2. Stats: numbers, not names, in the hit path; remember each gun's reload state.
3. Companion: Pick sight-checks only the nearest few live monsters, and does not count gore toward its 200.
4. Arcade Systems: the room's handlers on the room's maps only.
