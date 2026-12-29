# THE ENGINE TEACHES THE SQUAD THE LEVEL. A plan, 2026-12-28. CODED THE SAME DAY, all five steps, on `feature/tacmap`; NOT YET BUILT OR RUN

The owner, 2026-12-28: "we are target RS Engine now, we will replace QZD, so we completely own the engine and all engine work is STRONGLY encouraged"; "we have a squad and if we find a way to teach them a given level they can reall work together in the FEAR and Selaco style"; "HELL YES".

Read for it: RS_Engine `uzdoom5` at 76d1cfff. It has no path finding of its own: stock bots roam and monsters walk straight at you.

**Since 2026-12-29** the owner has said yes to it going into the engine that is being built ("Yes, put it in"). It is on `shared/next` c7f41ae3 now, network number 111. Read through again by four readers: about a dozen faults of logic mended (a jump that landed under a bridge, a lift whose switch changed, a flank going by old gate numbers, sight through a crossing of two walls, and others), no compile fault found by reading. Added, from what the two starts of 12-29 showed: cover that may be seen by a few of a crowd, never by the worst (`SpotBare`), the best and not the first (`BEST`), a place in place of a monster (`SpotEye`), all it found (`SpotCount`, `SpotGet`), and `TacMapService`, the same by name for a pack that must also load without it. Rip asks through that: `zscript/rsqco/tacengine.zs`. STILL NOT BUILT, NOT RUN.

## The idea
Selaco's squads look clever because its mappers put points in every map by hand, and each point knows whether it sees you (`SELACO_SQUADS.md`). Doom maps have none. **The engine can work them out, for any WAD, when the map is loaded**, and keep them right as doors and lifts move.

It is a general engine thing (`TacMap`), not Rip's: monsters, bots, sentries and other games' enemies can ask it the same questions. Nobody asks, nothing is built, nothing changes.

## What it knows
| Layer | What | From |
|---|---|---|
| Floor | where a body of a given size and step can stand; 3D floors too | sectors, lines, 3D floors |
| Areas and gates | rooms, and the doorways, stairs, drops, jumps, lifts, doors, teleporters between them, with key, width and direction | the floor, line specials |
| Cover | edges you can shoot past: which way each protects, standing or crouched | walls and ledges beside the floor |
| Sight | which areas can see which | traces, on many cores, a little at a time |
| Now | who threatens what ground, who holds or has claimed a spot, where a friend is going, where someone was hurt | filled in each few tics; fades by itself |

The last layer is where danger memory goes when it is wanted.

## What a script may ask
`FindWay` (with costs: quiet, quick, not that way, not in their sight) - `FindSpot` (cover from these, sees that, this far from him, not claimed) - `Flank` (a way in from another gate) - `Gates` (every way into this room) - `Claim` / `Release` - `Threat` at a place. Long ones are asked for and answered some tics later, so no tic waits.

## What the squad does with it
| You would see | Asks |
|---|---|
| One pins them from real cover while two come in by another door | Flank, FindSpot, Claim |
| They stack on a door knowing how many ways in the room has, and one covers the other door | Gates |
| They fall back from cover to cover, one moving, one firing | FindSpot, FindWay |
| They never all take the same way or the same spot | Claim |
| A lost monster: they cover the ways out of that room, not the spot it was last seen | Gates, Sight |
| Hunt Me and a squad against you: cut off from a side you did not know was there | Flank |

`squad.zs` keeps its six moves and its orders; what changes is where they get their places from. `mapway.zs` becomes the record of what the squad has SEEN, laid over the engine's map, and its own search goes.

## The files
New: `src/playsim/p_tacmap.h`, `p_tacmap.cpp` (floor, areas, gates, upkeep), `p_tacpath.cpp` (search), `p_tacspots.cpp` (cover, sight, claims, threat); `wadsrc/static/zscript/tacmap.zs`; `tools/tacmap/` (tests).
Touched, a line or a few each:
| File | Why |
|---|---|
| `src/CMakeLists.txt`, `mobile/Android_src.mk`, `wadsrc/static/zscript.txt` | the new files are built, on Quest too |
| `src/p_setup.cpp` (ClearLevelData) | thrown away with the map |
| `src/p_tick.cpp` (P_Ticker) | its share of each tic |
| `src/p_saveg.cpp` | only the Now layer is saved; the rest is built again |
| `src/version.h` | save and network numbers |

**Many cores, and why it stays in sync.** `ParallelFor` as `jobsystem.h` asks: each cell writes its own answer, joined in order. The engine's own collision check CANNOT be used from there (`FBlockLinesIterator` counts in the shared `validcount`), so the floor is worked out by a check of its own that only reads. Its answers are then compared with the engine's own, cell by cell, in a self-test. Every machine must have the same map before a script may act on it: it opens for all on a fixed tic, not when a core happens to finish.

## Steps, each one of use by itself
1. **Floor, areas, gates, FindWay.** Rip and the squad find their way anywhere, on any map. Self-test against the engine's collision; a map overlay to look at.
2. **Cover, sight, FindSpot, Claim.** They fight from cover.
3. **Flank, Gates, Threat, and the squad brain moved onto it.** The F.E.A.R. part.
4. **Monsters** may use it, off until he turns it on; then a squad against you.
5. **Danger memory.**

## As coded, where it differs from this plan
A fourth new file, `p_tacbridge.cpp`: the other three know no engine, so `tools/tacmap` runs them on real maps without a game. `p_enemy.cpp` and the bots have step 4. No change to the save format; the network number is 109 (two shared settings).
Off as it comes: `sv_tacfoes 0` (1: monsters find their way, 2: and fight together), `sv_tacbots 0`. Nobody asks: nothing is built.
**Measured, outside the engine, on his PC with other work running:** 32 Doom II maps, one core: ready in 41 to 223 tics (1 to 6 s), usually 2 to 11 ms at worst in a tic. The build is measured in work, not in chunks, so one slow core is not held up.

## Not known
What it costs to build on a huge map (Abandon MAP10): to be measured in step 1, before anything else is put on it. How it runs on Quest. How any of it feels.

## Where it is built
Air Traffic Control's answer, 2026-12-28: a new worktree of its own off `shared-next-1228` (966c31de: `uzdoom5` and four waiting pieces of other lanes; local only, never compiled). If the owner turns that build down, the work moves onto `uzdoom5`. Not in `D:\DOOMWORK\RS_Engine` nor in `lanes\shared-next`.
Nobody else is known to be on path finding, or on line and floor checks for scripts. To read first: `src/vr_surface.cpp`, `src/scripting/scripthooks.cpp`.
Nothing here touches the network command. If that changes, the network number is 109.

## Who else waits for it
Bots, for Mega Man and Quake Champions maps (piece G of `PLAN - Mega Man and QCDE on RS Engine.md`; as Air Traffic Control tells it, that file was not found or read here). Stock bots steer by random turns (`src/playsim/bots/b_move.cpp`, Roam and NewChaseDir). So step 1 must also answer for a body of a player's size that JUMPS, and for the C++ side, not only scripts.
Putting the bots on it is a step of its own, after 1: `b_move.cpp`, `b_think.cpp`. Off unless asked for.
