# Proof: the release vs the code-read fixes, on the rig

Every row below is the SAME scripted scenario run twice on the real QuestZDoom 17.3 engine (the Linux test rig,
tools/rig): once with the RELEASE pk3s (branch main, the shipped files) and once with the FIX (branch
bugfix/code-read). A bug counts as proven only when the release shows it with a number and the fix doesn't. **Rig
only, not headset-confirmed.** Full tables, scripts and logs: [design/code_read_2026-12-12/proof/](design/code_read_2026-12-12/proof/).

## Stairs: nothing leaves your hand

Steps of 16 and 8 units, walked up and down at 72 and 30 frames a second, both hands still.

| What | Release | Fix |
|---|---|---|
| ShieldSaw disc | thrown by itself in all 4 runs | never (the hand reads 0.00 m/s) |
| Saber | thrown by itself 2-3 times a run | never |
| Flare | thrown by itself in all 4 runs | never (46 let-gos a run, all kept) |
| Grenade, pin out | the hand read up to 4.78 m/s (the throw line is 2.2) | 0.00 |
| Distance Grab carried barrel | read up to 4.11 m/s | 0.00 |
| Distance Grab Body Shield | hit whatever stood beside every stair step: up to 781 damage a hit (never on flat ground) | no hits |
| Real throws (2.0 / 3.0 / 4.0 / 5.5 m/s, standing, turning, late frames) | as designed | the same: 2.0 holds, the rest read within 3% and fly as far |
| **Throwing while walking** | a 3 m/s walking throw read too low and didn't throw (disc, saber, grenade, barrel) | throws, read 3.09 |

## Map changes: what carried over

Feature used late on MAP01, exit at once, used again on MAP02.

| What | Release | Fix |
|---|---|---|
| Melee: punch right after the exit switch | the fist never re-armed on MAP02: 0 punches landed | the jab lands at tic 16 |
| Saber: Force Push on the next map | only the "off" click | pushes (12 damage to the zombie) |
| Miniboss: REVENGE / REVIVE x1.5 boost | still x1.5 with 71 s left on MAP02 | finishes its own 10 s, then ends |
| Monsters: Yellow burn on you at the exit | burned on through MAP02: 98 -> 54 health | ends after its 2 s |

## Tactical Rig height and the flashlight

| What | Release | Fix |
|---|---|---|
| Shoulder holsters at eye 1.62 / 1.75 / 1.85 m | 1.35 m at every height (27-50 cm under your shoulders) | 1.52 / 1.65 / 1.75 m: 10 cm under your eyes, as the README says |
| Hands held at the README's shoulder spot | no holster there (0.17-0.40 m off) | dead centre in both shoulder holsters |
| Measure Height | moved the hips LOWER (to 0.65 m for a tall player) | scales round your real eyes |
| Rig Height / Rig Length | (didn't exist) | moves the rig exactly as set; a hand-placed layout keeps its place |
| Stowed flashlight while walking | a whole tic behind (4.7 units) | on you (0.00) |
| Held beam on a fast move | 15-60 units behind the hand | on the hand (0.00) |
| Held beam when you stop | overshoots by a tic's walk | 0.00 |
| Held beam walking at 72 fps | already right (0.04) | 0.00 (the lag showed at 30 fps, fast moves and stops) |

## Combat

| What | Release | Fix |
|---|---|---|
| ShieldSaw stops a zombieman's bullets with RSQ Optimization on | 0 of 82 | 59% of those aimed at you |
| Melee swat meets those bullets | 0 swats | 9 swats |
| ShieldSaw target search while revving | every tic | every 3rd tic |
| ShieldSaw grind and bash on an ally | 42 damage, the ally died | 0 |
| Distance Grab throw at an ally | 182 damage | 0 (it flies past) |
| Crit stun on a Cyberdemon (crits forced on) | stunned 97% of the fight | 14% |
| ShieldSaw shoved at a living ally | bashed it for 54, killed it | nothing: no throw, no bash, 0 damage |
| ...at a hostile / with nobody in reach | bashed / (see below) | bashed / thrown, as designed |

## Weapon sets

| What | Release | Fix |
|---|---|---|
| GNRC Minigun hand reload, reserve near full | 80 rounds destroyed | none |
| GNRC Assault Rifle | 14 destroyed | none |
| WoS Rotary Cannon | 80 destroyed | none |
| WoS MP40 | 15 destroyed | none |
| WoS Rotary Cannon, off hand still on the barrels: walking / backing / 4 snap turns | spun 77 / 47 / 68 tics by itself, reload blocked | 0 / 0 / 0, reloads |
| ...and a real swipe | spins 37 / 35 tics | the same |
| WoS Motorsaw across a map change | ran with no trigger for the whole next map; alt fire refused | normal |
| GNRC off-hand Assault Rifle alt held 1 s | 35 mode switches | 1 |

## Performance (script and think time; the rig is software-rendered)

| What | Release | Fix |
|---|---|---|
| A big fight: 80 Brutal Doom monsters, 20 s | 0.51 ms of mod script a tic | 0.31 ms (-39%) |
| A long slow motion with waves | 0.52 ms | 0.33 ms (-37%) |
| The whole world tic, every MAP01 test | | 10-16% faster |

Not reproduced at the rig's scale (fixed in code, not measured): the World Tier freeze (needs ~300 monsters), SlowMo's
Gather spike, the ShieldSaw rev cost. Glow In The Dark + Graveyard on a nukage map read 6-8% slower in 2 of 3 pairs,
inside the run-to-run noise (its liquid work is now spread over every tic instead of a spike every third).

## Found by the proofs, fixed, proven again

The proofs caught three things the fixes had broken or missed; each was fixed and re-run:

- A shove of the ShieldSaw at an ally threw it (allies were skipped by the bash).
- A real swipe no longer spun the WoS Rotary Cannon (a stamp check ran twice in one tic).
- A snap turn still spun the Rotary Cannon (now ignored for 2 tics, as the throw core does).

Still open from these runs (in both builds, not caused by the fix): a crit stun's timer runs at about 2/3 speed (a
"10-tic" boss flinch lasts ~16, a 50-tic stun ~75); the cooldown holds, so there is no stun-lock. And in one combat
scenario the release never threw on a forward flick that the fix throws; the throw rig's own swing table throws the
same in both builds, so it is likely that scenario's redraw timing: worth a headset look.

## Every run

No script errors and no VM aborts in any run of either build. Full loads: Doom 2 + Brutal Doom 22 test6 + its voxel
pack + BD22 VR Reloaded (fixed) + every series pk3: compiles, fights, saves, loads and changes maps cleanly. (The BD22
voxel pack names `DeathSphereHealth`, which test6 doesn't have: four VOXELDEF errors in both builds, harmless.)
