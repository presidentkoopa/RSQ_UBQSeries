# RSQ Optimization (formerly RSQ Gore): phases, tools and build

Moved from the README (2026-11-27). Written at phase 1; phases 2 to 5 are built since (see the commit log).

## Phase status

| Phase | Content | Status |
|---|---|---|
| 0 | Generator, lint, scaffolding; rig measurements (BD's blood level, XMVE helpers, decal and corpse cvars; parking and flipbook experiments) | **generator, lint and scaffolding built**; rig measurements are the main lane's |
| 1 | Hit blood, trails, mist, jets, SuperGore, liquid checks, screen blood; menu | **built** (151 classes, generated cards; not yet rig-tested; master switch off) |
| 2 | Spots, pools, ceiling spots, drips, footprints, smears; merge grid, rings | not started |
| 3 | Chunks, limbs and casings from generated cards | not started |
| 4 | Wall and ceiling launchers become traces; death recipes (BD and XMVE) | not started |
| 5 | XMVE's head and leg helpers become declarations and sensors (in RSQ Score, owner's Q1) | not started |
| 6 | Quest tuning, frame-time guard, the owner's look pass | not started |

## What phase 1 does

- **Takeover by name.** `RSQGO_Manager.CheckReplacement` swaps each phase 1 class for a generated card class
  (`RSQGO_K_<BD class>`, one map read per spawn) while `rsqgo_on` is on. RSQ Score's head bloods and hitboxes, BD's
  Dead.dec and everything of phases 2-6 are untouched. 13 phase 1 classes stay BD's (metal and bone "bloods", the
  player's bloods, the md3 water spots); `generated/cards_summary.txt` says why for each.
- **Hit blood** (`RSQGO_HitBlood`) works in PostBeginPlay and is gone on its first tic: BD's sound, the water branch,
  SlaughterCounter low blood, the saw branch (its items, quake and sound), the low-damage state skip, screen blood by
  A_RadiusGive's rule, the mirrored BSPR puff, and BD's blood level paths (Blood Level 1-5; BD's own option never reaches the blood, so BD plays 1 Low today; the owner chose 2 Normal as our default, see CVARINFO.txt). Its
  five children never become actors.
- **Flying blood, trails, mist, jets, SuperGore** become TRACKS: BD's actor simulated tic by tic from its own states
  (frame, x/y scale with A_SetScale growth, alpha with fades, Bright), played by a VisualThinker through the engine's
  sprite path, so size, offsets and lighting are BD's; BD's odds, velocity from the spawn, BD's gravity, the path cut
  by one trace where it meets a wall or the floor. A drop that left a floor spot queues BD's spot class there, on the tic it
  would have landed; a wall hit paints BD's decal.
- **Liquid checkers** land, test the floor against BD's own liquid list (SPLASH.acs) and leave BD's WaterBloodSpot.
- **Two tiers.** Whatever decides an actor (spots, BD actors, screen blood) is the same on every machine
  (`random[RSQGO_Play]`, server cvars, geometry traces); VisualThinkers are per machine (a xorshift, camera distance, user cvars).

## Settings

Front page: RSQ Gore (`rsqgo_on`, off until the look pass), Gore (phases 3-4, no effect yet), Spray And Mist (All /
Some / None: particle density on this screen), Blood That Stays (phase 1: the floor spots our drops leave), Ceiling
Drips (phase 2, no effect yet), Screen Blood, Platform (PC / Quest). Test and Debug: Blood Level, particle shares of
`r_maxparticles` (All 50%, Quest 25%), the frame-time guard (off on PC, on for Quest), the residue budgets of later
phases, and the debug log (`rsqgo_debug`: a line every 350 tics). See [CVARINFO.txt](CVARINFO.txt).

## Tools

Run from the series folder, with the real pk3s (read-only, straight from the zips):

```
python -I Gore/tools/gen_gore.py  <1.00_brutal22test6.pk3> <1.3-XMVE_MonsterExpansion1.3.1-BD22.pk3>
python -I Gore/tools/gore_lint.py <1.00_brutal22test6.pk3> <1.3-XMVE_MonsterExpansion1.3.1-BD22.pk3>
```

- **gen_gore.py** reads both packs' DECORATE (following `#include`) and writes `generated/takeover_table.txt` (every
  gore class from the design's section 4 and its descendants: category, phase, owner, parent, flags, the Spawn
  sequence's shape and what it spawns) and `generated/takeover_summary.txt` (counts per category, what could not be
  categorised, and the design's claims checked against the data). Never hand-edit either.
- It also writes phase 1's pk3 content through **cards.py**: `zscript/rsqgo/cards.zs` (one class and one data card per
  taken-over class, simulated from BD's own states, with every track's keyframes) and `graphics/rsqgo/RSQGOnnn.png`
  (every frame a track shows: BD's UNTRANSLATED frame cut to its opaque box with its offsets kept; the only art RSQ
  Gore ships, all derived from BD's and XMVE's), plus `generated/cards_summary.txt`. Colour is never baked: the
  VisualThinker draws the frame through BD's own class translation at run time (or the bleeder's, which the engine
  writes into our hit-blood actor exactly as into BD's), so the engine squashes it to the palette the game actually
  loads, as it does BD's sprites (2026-11-27: the rotation's PLAYPAL is not doom2.wad's; a baked blue came out wrong).
  No TEXTURES, ANIMDEFS or GLDEFS for phase 1: a TEXTURES Translation or Colormap draws wrong in this engine.
- **track_report.py** writes `generated/track_report.txt`: per card, BD's actor as it shows (simulated afresh) beside
  the tracks the VisualThinkers will play; every difference is marked.
- **gore_lint.py** fails when a table class no longer exists, a class is claimed twice (or by RSQ Score too), a
  descendant falls through a category gap, the table or the phase 1 outputs are stale, a track names a missing baked frame, a card is not a phase 1 Gore class, a ZScript class declares one name twice in different case, or
  CVARINFO / MENUDEF / MAPINFO / build.sh disagree.

## Build

`sh Gore/build.sh` packs `RSQ_Optimization.pk3` (formerly `RSQ_Gore.pk3`) from an explicit list (`zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt
README.md zscript graphics`). Load it after Brutal Doom 22 and XMVE. Without BD it stays inert.

## RSQ FX (Brutal Doom's non-gore effects), added 2026-12-03

RSQ FX lives inside RSQ Optimization (one pk3, one manager): `zscript/rsqgo/fx.zs` (runtime, hand-written),
`zscript/rsqgo/fx_cards.zs`, `MODELDEF.fx` (generated; tracks show BD's own sprite lumps by name, no copies). Its classes are `RSQFX_*` and
`RSQGO_K_<BD class>` (the same naming as Gore's cards); its cvars `rsqgo_fx_*`.

| Phase | Content | Status |
|---|---|---|
| 0 | Generator, table, lint for the three families (impacts, decorations, fire/smoke/explosions/trails) | **built** |
| 1 | Bullet impacts: RicoChet (and RicoChet50Call) replayed; bullet holes; BD's floor-type ACS as a texture test | **built**, rig-tested |
| 2 | Map decorations (torches, candles, lamp posts, burning barrels), culled by sight and distance | **built**, rig-tested (BD's own actors in sight; `zscript/rsqgo/fx_decor.zs`) |
| 3 | Fire, smoke, explosions, trails that fly clear of their spawner: tracks, exact flight, never culled | **built**, rig-proven per class (`tools/fx_combat_proof.txt`; `zscript/rsqgo/fx_exact.zs`) |

Tools (only BD's pk3 is needed; doom2.wad beside it is read for Doom-format patches):

```
python3 -I Gore/tools/gen_fx.py          <brutal22test6.pk3> <BD_VoxelPack.pk3> <BD22 VR pk3>   # the load order
python3 -I Gore/tools/fx_track_report.py <the same packs>   # look check: BD's simulated actors vs our tracks
python3 -I Gore/tools/fx_lint.py         <the same packs>   # gore_lint.py runs it: RSQ_FX_PACKS=<vox>:<vr>
```

- **gen_fx.py** reads BD's DECORATE (Gore's `decorate.py`), GLDEFS, MODELDEF and ACS and writes
  `generated/fx_takeover_table.txt` (one row per class of the three families: family, category, phase, owner, what it
  spawns, its GLDEFS lights on frames it shows, why it must stay an actor, who spawns it, the plan) and
  `generated/fx_takeover_summary.txt`. It never claims a class RSQ Gore's own table or RSQ Score's set claims. Through
  **fx_cards.py** it writes phase 1: the roots' branches per floor context with BD's odds, child cards (Gore's drop
  simulator), bullet marks, BD-actor jobs (BD's own spawn calls, generated as ZScript), BD's floor-type list.
- **Phase 3's rig proof** (`tools/fxproof/`, test only, never packed): `fx_proof.py list` takes every candidate the
  generator can play (`RSQFX_PROVE_ALL=1`: a test build with all of them), `run <tag> 0|1` spawns each in five cases
  (still, flying, rising, into the floor, into a wall; reps enough for its random branches) on `rigfx.wad` once as BD's
  actor and once as our card and prints what is drawn every tic, `cmp` compares (position, frame, mirror, scale, alpha,
  style, bright; random classes as sets of outcomes), `life_run.sh` samples 2000 lifetimes a side of each loop with a
  random way out (Kolmogorov-Smirnov against each other and against BD's law), `proof` writes
  `tools/fx_combat_proof.txt`. gen_fx.py takes over only the classes with result `pass` (fx_lint checks it).
  `pic.py` takes side-by-side pictures paused on the same tic.
- **fx_track_report.py** writes `generated/fx_track_report.txt`. **fx_lint.py** fails when the table is stale or claims
  a Gore or Score class, a by-name class shows a GLDEFS-lit frame, a baked frame is missing or unused, a hook into Gore
  is gone, or the cvars / menu rows disagree.

Phase 1 on the rig (2026-12-03, QZD 17.3, BD22 + VR Reloaded build, rig01): see the commit message and the RSQ FX
section of the README for the numbers. Engine facts measured for it: a falling actor moves, then gets gravity (an actor
spawned at rest 100 units up is still at 100 after its first tick, with vel.z -1); BD's floor detector dies on its first
floor contact (BounceFactor 0.01); a detector over a player or monster stops on it and leaves no hole.

## The Blood family: ZBloody Hell and Bloom (2026-12-21)

Owner 2026-12-21: run RSQ Optimize over Bloom and Blood. Neither is built on Brutal Doom (Bloom grew out of ZBloody
Hell: 431 class names in common), and Brutal Doom's generators do not fit their gore: cards.py leaves Blood_,
FlyingBlood and HeadBlood (A_SpawnDebris; random branches that spawn different things). What the rig showed instead
(doom2 + the mod + a 4096-unit room, 40 monsters shot for 140 tics, then killed): in ZBloody Hell about 7,000 actors
stay after the fight and keep ticking (BloodTrail 4,300 puddles fading 0.07 every 50 tics, FlyingBlood 1,200 splats
fading every 225 tics, 1,100 of the engine's Hexen BloodPool, invisible and never removed); Bloom keeps about 300 (its
BloodTrail's A_Jump(92, 2) skips its own long fade). Both spawn 18,000 to 22,000 effects in such a fight.

So the resting part sleeps, and nothing is replayed:

```
python3 -I Gore/tools/gen_parent_blood.py <_Blood_0b_ZBloody_Hell_v1915.pk3> <BloomFINALVERSION.pk3> <qzdoom.pk3>
```

- **gen_parent_blood.py** reads each mod's DECORATE (decorate.py; a frame named `"\"` is read as a plain frame) and the
  engine's zscript, and lists every class the mod spawns that can reach a frame of -1 or 20+ tics (following its flow
  and jumps), and is no monster, item, weapon, player, SOLID decoration, PUSHABLE thing or target-seeker. Writes
  `zscript/rsqgo/parents_blood.zs` (each mod's marker class and list) and `generated/parent_rests_zbh.txt`,
  `generated/parent_rests_bloom.txt` (every spawned class, taken or why not, its long frames, who spawns it).
- **prests.zs** (hand-written, `RSQGO_Manager`): a listed actor is watched from its spawn; at rest (no speed, on the
  floor or weightless, not shootable for a timed frame, no wind, its sector not moving) in a long frame it moves to
  STAT_PARKED_ACTOR and gets a SLOT: a timed frame goes into a ring of per-tic buckets and its next state is entered by
  the manager on the tic its own Tick would have entered it (SetState of its NextState: the fade, the sound, the next
  loop pass, a Stop); a next frame of 4+ tics sleeps on, a shorter one wakes it (its tics one more, for this tic's own
  Tick). Every sleeper is also listed by its sector: damage (WorldThingDamaged), a lift, door or 3D floor moving its
  sector or one beside it (manager.zs SweepSec), a script's state change or a push (a slow check, 128 a tic), or the
  switch wake it with the tics its frame had left. Saved with the level.
- **ZBloody Hell's BloodPool** (2026-12-21, owner: skip them): CheckReplacement swaps the engine's Hexen BloodPool,
  which ZBloody Hell's BloodTrail leaves once per puddle and which it cannot see (no BDPL sprite), for RSQGO_Gone, gone
  on its first tic. Only while ZBloody Hell is loaded; not behind a switch.
- **Flying blood: measured, not replaced** (owner 2026-12-21 asked for it). The rig, 40 things a tic for 300 tics,
  1,600 alive: ZBloody Hell's RainBlood as its own actors 0.33 to 0.40 ms a tic; the same count of visual effects
  falling under script gravity (one Tick each) 0.6 to 0.87 ms; under one central script loop 0.41 to 0.60 ms; with no
  gravity at all (the engine's own visual-effect tick) about 0.12. The engine's actor for a simple falling drop is
  already cheap, and a visual effect has no gravity of its own, so a replay that looks the same would cost more. Bloom's
  HeadBlood (a missile flying sideways) the same way: about 0.35 microseconds a thing a tic as its own actor.

Rig numbers: see the README's Works with rows. The rig's test kit (never packed): `tools/bloodproof/` -- zscript.txt
and MAPINFO.txt (zip them as gpprobe.pk3: netevents gp_god, gp_fight:<class>:<n>:<hit tics>:<watch tics> with a line
every 35 tics of handler + thinker ms, actors alive and asleep, spawns; gp_tally, gp_alive, gp_trace:<class>:<n> for
frame-change traces, gp_lift, gp_zs), make_map.py (GPARENA, the 4096-unit room; `lift` adds a tagged lift),
zbh.sh / bloom.sh (the load orders; Bloom needs a rig-only pass-through shader pk3 after it), summ.py (the fight
and after-fight averages), trcheck.py (every traced frame must end on its own tic).

## Games not built on Brutal Doom, and Brutal Doom 22's second pass (2026-12-22)

Owner 2026-12-22: RSQ Optimization on Castlevania, Venturous, Wardusted, Golden Souls 1 and 2, Aliens Eradication and
Ashes, and Brutal Doom 22 again "to see what we missed".

```
python3 -I Gore/tools/gen_parent_rests.py <game folder> <qzdoom.pk3> <lights.pk3>
```

- **gen_parent_rests.py** reads each game's DECORATE, ZScript, GLDEFS, MODELDEF and compiled ACS (the packs under the names
  in its GAMES table) and writes `zscript/rsqgo/parents_rests.zs` and `generated/parent_rests_<game>.txt`: what each
  class may sleep through, or why it stays awake. A class a script could look for is never listed: sleeping actors are
  not in the lists such a search walks (Ashes' GEIGER.acs looks for its radiation markers by class).
- **prests.zs** grew from the Blood family's rests: -1 frames of scenery, loops with no action shown in groups (one per
  loop and phase), its own clock (stopped by a time freeze), movers by their boxes (a sleeper near a lift wakes once and
  stays awake until the lift stops), PrStreaks, a back-off for what lies still in frames it may not sleep in.
- **Where nothing can be replaced** (no Brutal Doom, no ZBloody Hell) RSQGO_Take takes itself
  off the handler list at WorldLoaded (RSQGO_TracerLook is no handler since 2026-12-23: the manager's one spawn hook
  gives Brutal Doom's bullets their look, upkeep.zs SpawnAns): called for every spawn, they cost Aliens Eradication (50 spawns a tic) more than the
  sleep saved. Before this build the pack made every one of these games a little slower (Castlevania's fight 1.20 to
  1.67 ms a tic) and took any class sharing a Brutal Doom name for Brutal Doom's.

**Proof** (rig 17.3, `-rngseed 4711`; `tools/bloodproof/` gp_sum: one number a tic over every actor's class, picture,
place, fade, angle and health; the switches off against on; about 750 tics a game: 330 at rest, then every monster of
the map killed):

| Game | Every tic the same | Otherwise |
|---|---|---|
| Golden Souls 1, Golden Souls 2, Ashes 2063, ZBloody Hell (E1B2), Bloom (BLM01) | yes | |
| Castlevania, Wardusted, Ashes Afterglow, Ashes Hard Reset | yes with Sleep Through Rests off | a timed sleeper's next state rolls its dice earlier in the tic, so later rolls come out differently; nothing else |
| Venturous | to tic 559 with Sleep Through Rests off | a shot light bulb starts to break one tic off (which of two things ticks first) |
| Aliens Eradication | to tic 325 | a silver case that dies when touched, the same one-tic order |

Golden Souls 1 and Ashes Afterglow also after a save, a load and a 47-tic time freeze (run before the 8-tic rule for
Afterglow: the same; after it: dice order). Venturous: 52 sleeping head boxes shot, 52 monsters dead.

**Cost** (ms a tic of handlers and thinkers, plain -> with; the two run side by side on two cores, cores swapped, four runs
a game; the rig is noisy by about 0.1 ms):

| Game, map | at rest | fight | after |
|---|---|---|---|
| Castlevania MAP01 | 0.53 -> 0.22 | 1.40 -> 1.18 | 0.59 -> 0.30 |
| Venturous MAP23 | 1.59 -> 0.70 | 2.03 -> 1.46 | 1.21 -> 0.81 |
| Golden Souls 1 MAP15 | 1.12 -> 0.56 | 2.16 -> 1.76 | 1.36 -> 0.90 |
| Golden Souls 2 MAP17 | 2.40 -> 1.16 | 3.70 -> 2.48 | 2.72 -> 1.37 |
| Ashes Afterglow MAP25 | 0.97 -> 0.66 | 1.31 -> 1.01 | 1.52 -> 1.08 |
| Ashes 2063 MAP51 | 0.44 -> 0.36 | 0.92 -> 0.76 | 1.08 -> 0.88 |
| Ashes Hard Reset MAP08 | 0.59 -> 0.59 | 1.16 -> 1.15 | 1.01 -> 1.07 |
| Aliens Eradication MAP05 | 2.71 -> 2.36 | 3.73 -> 3.70 | 4.52 -> 4.15 |
| Aliens Eradication MAP01 | 2.06 -> 1.96 | 2.74 -> 2.97 | 3.15 -> 3.08 |
| Wardusted, doom2 MAP15 | 0.65 -> 0.77 | 2.00 -> 2.27 | 1.65 -> 1.41 |

(The Aliens and Wardusted rows are the final build; the others were timed just before RSQGO_Take, which only lowers them.)

Aliens Eradication was run six more times on the finished build: MAP01 at rest -3%, +4%, -1%, in the fight +7%, +4%, +13%,
after it -2%, +4%, +21%; MAP05 at rest +9%, fight -4%, after +6%. So no gain: 462 of its 2,044 actors sleep, but its cost is
rain, sparks and alien brains, which nothing here touches, and it spawns 40 to 70 things a tic.

**Brutal Doom 22** (his load order: Brutal_Difficulties, VR Reloaded 3.0.6.16, XMVE; doom2 MAP15, every monster killed):
without RSQ Optimization 87,007 spawns and 20,816 actors at peak, with it 14,165 and 2,106. What was left was our own:

- The boot-smear looks (residue.zs LookTic): each fresh blood spot looked for the player every tic. 0.49 -> 0.16 ms a tic
  for the 20 s after a fight.
- The decorations' and emitters' sight traces (15 to 20 us each on a big map), asked again for a player standing still.
  0.14 -> 0.09 ms a tic.
- The parked actors' sweep looked at every blinking light as if it were a lift.

Whole tic, old build -> new, two runs of two maps: MAP15 at rest 1.01 -> 0.89 and 1.02, after a fight 2.11 -> 1.73 and
2.05 -> 1.79; MAP20 at rest 0.85 -> 0.71 and 0.96 -> 0.80, fight 1.89 -> 1.74 and 1.97 -> 1.76. MAP15's fight did not
change beyond the noise. Four later runs of MAP15 (with the rebuild lane's build): after a fight 1.96 -> 1.57 and
1.93 -> 1.64, at rest 0.91 -> 0.98 and 0.88 -> 0.84. The 111 effects that failed the phase 3 proof and the 95 never tested were counted, not
taken: the flares among them are about 4 spawns a tic in that fight, some 0.02 ms. The five findings of the 2026-12-12
code read are all fixed. Not tested: the headset, Quest, netplay.

### Effects nobody sees, and light smoke (2026-12-22, later the same night)

Owner 03:22, on "Aliens and Wardusted spend their time on rain, sparks and smoke, which this doesn't touch": "why didn't we
change our parameters? RSQ Optimise will never be all it can be if you treat it like this". The rule until then was the
same look thing for thing. Now (zscript/rsqgo/lfx.zs, lists from gen_parent_rests.py: SHOW, LITSHOW, MAKER, LIGHTMAKER, PUFF):

- An effect made only to be looked at (no damage, no sound, nothing left behind, gone within 200 tics) is not made where no
  player could see it. The generator lets a class in only when every state it can reach ends; the map's own things and
  anything with a TID are never dropped. What it costs: a wall decal that such a drop would have left out of sight.
- Rain makers, steam jets, beacons and sparkle spots rest where nobody could see them, and start again within 1,024 units.
- Wardusted's ShotSmoke (a puff making a trail puff every tic: 19 objects) is seven light sprites. The two side by side:
  `tools/restproof/puff_original_and_light.png`.
- Switches: Skip Unseen Effects (rsqgo_lfx_unseen), Light Gun Smoke (rsqgo_lfx_smoke). With both off the tic-by-tic check
  gives the table above again.

| Game, map | at rest | fight | after |
|---|---|---|---|
| Castlevania MAP01 | 0.54 -> 0.22 | 1.45 -> 0.56 | 0.58 -> 0.23 |
| Venturous MAP23 | 1.67 -> 0.73 | 2.03 -> 1.46 | 1.25 -> 0.79 |
| Golden Souls 1 MAP15 | 1.09 -> 0.58 | 2.31 -> 0.95 | 1.45 -> 0.84 |
| Golden Souls 2 MAP17 | 2.42 -> 0.84 | 3.61 -> 1.43 | 2.71 -> 1.27 |
| Aliens Eradication MAP01 | 1.94 -> 1.20 | 2.93 -> 1.90 | 3.22 -> 2.29 |
| Aliens Eradication MAP05 | 3.18 -> 1.55 | 4.33 -> 2.64 | 4.87 -> 3.29 |
| Wardusted, doom2 MAP15 | 0.72 -> 0.78 | 2.07 -> 1.94 | 1.88 -> 0.92 |
| Wardusted, doom2 MAP20 | 0.36 -> 0.44 | 1.78 -> 1.54 | 1.43 -> 0.77 |
| Ashes 2063 MAP51 (three runs) | 0.44 -> 0.38 | 0.86 -> 0.81 | 1.01 -> 0.91 |
| Ashes Afterglow MAP25 | 1.02 -> 0.71 | 1.48 -> 1.01 | 1.60 -> 1.09 |
| Ashes Hard Reset MAP08 | 0.64 -> 0.62 | 1.09 -> 1.14 | 1.12 -> 1.01 |

**Read the fight column with care.** The rig kills every monster of the map at once, most of them out of sight, which is
what this skips. The same fight with all 40 monsters in one room in front of the player (`arena.sh`): Golden Souls 2 0.70 ->
0.77, Golden Souls 1 0.66 -> 0.76, Wardusted 0.42 -> 0.43 (its spawns 9,019 -> 1,377), Aliens 1.03 -> 1.06, Ashes 2063
0.24 -> 0.25: no gain in game logic, and up to 0.1 ms for the asking. Drawing was not timed. (The Aliens MAP05 and
Wardusted MAP20 rows are from builds a few minutes older; the difference is the sight test and the smoke's density.)

### Light blood, idle monsters, and the true size of a light sprite (2026-12-22, the owner's answers of 06:55)

His answers: visible blood and sparks "close match"; idle monsters "yes, far and unseen only". zscript/rsqgo/flecks.zs, lists FLY,
SPLASH, LOOKER, PROX from gen_parent_rests.py.

- **Light Blood And Sparks** (rsqgo_lfx_blood). Golden Souls' and Castlevania's blood splash (a drop and about 15 falling pieces, 17
  objects a hit) and simple fliers (Aliens Eradication's harmless acid, missile trails) are light sprites with the same pictures,
  speeds, fall and fade. Golden Souls side by side, the game's own above: `tools/restproof/blood_original_and_light.png`. What differs:
  the scatter of the pieces is not the game's own dice, acid drops do not stop on a wall's face, and they leave no mark on it (the acid
  that harms still does).
- **Rest Idle Monsters** (rsqgo_lfx_idle). A monster that has noticed nobody, more than 1,024 units from every player and in no player's
  sight, runs its look every 8 tics instead of every 1 or 2. A hit takes it out at once, a noise reaches it within 0.2 s.
  Friendly monsters and any with a target: never. Hard Reset's searchlights no longer search the whole map for a player who is not
  near.
- MapSpot and SoundEnvironment markers sleep (Park Still Things); a script still finds them by TID.
- **The engine draws a light sprite smaller than the same picture on an object**: the empty texel round a picture is squeezed into the
  frame instead of added to it. 7% for a barrel, 29% for a 5-texel spark, two thirds for a one-texel dot. All of this mod's light sprites had it,
  Brutal Doom's sparks and blood drops too; `FlGrow` gives the size back (rig-measured on three pictures).

Whole maps, ms of game logic a tic, plain -> with (the machine was faster than for the table above: compare the percentages):

| Game, map | at rest | fight | after |
|---|---|---|---|
| Castlevania MAP01 | 0.35 -> 0.19 (-47%) | 1.22 -> 0.48 (-60%) | 0.45 -> 0.21 (-53%) |
| Venturous MAP23 | 1.27 -> 0.62 (-51%) | 1.79 -> 1.23 (-31%) | 0.99 -> 0.66 (-33%) |
| Wardusted, doom2 MAP15 | 0.65 -> 0.65 (0%) | 1.79 -> 1.63 (-9%) | 1.33 -> 0.66 (-51%) |
| Golden Souls 1 MAP15 | 0.80 -> 0.45 (-44%) | 1.68 -> 0.66 (-61%) | 1.07 -> 0.59 (-45%) |
| Golden Souls 2 MAP17 | 1.69 -> 0.63 (-63%) | 2.73 -> 0.98 (-64%) | 1.98 -> 1.00 (-49%) |
| Aliens Eradication MAP01 | 1.78 -> 0.87 (-51%) | 2.76 -> 1.44 (-48%) | 2.81 -> 1.75 (-38%) |
| Ashes 2063 MAP51 | 0.35 -> 0.28 (-20%) | 0.71 -> 0.61 (-14%) | 0.74 -> 0.69 (-6%) |
| Ashes Afterglow MAP25 | 0.66 -> 0.46 (-30%) | 0.88 -> 0.65 (-26%) | 0.98 -> 0.69 (-30%) |
| Ashes Hard Reset MAP08 | 0.46 -> 0.43 (-8%) | 0.91 -> 0.96 (+6%) | 0.86 -> 0.81 (-5%) |

40 monsters fought in one room, all in sight: Golden Souls 1 0.351 -> 0.243 (-31%), Golden Souls 2 0.357 -> 0.285 (-20%), both with
the worst tic halved; Aliens 0.609 -> 0.598, within the noise. With the new switches off the tic-by-tic check is as before. Save, load,
map change and switching on and off in play: no script error in five of the games and Brutal Doom 22. Not tested: headset, Quest, netplay.

### Pickups sleep too, and LegenDoom (2026-12-22, owner 08:01: "let's go big")

- A pickup lying still on a -1 frame, or in a loop of frames that do nothing, sleeps (Park Still Things). The engine moves it to the carried
  things' list when it is taken and back when it is dropped, so nothing here has to. Not where items respawn, not one with a TID, not
  one whose loop goes bright and dark or carries a different light a frame, nor +FLOATBOB.
- Names in scripts: most are what a script gives, takes or spawns. Only what it LOOKS for by class (ThingCountName, CheckProximity) must
  stay awake. Where a library's source is in the pack, only those names count; a map's own script or a library without
  source still keeps every name in it awake (gen_parent_rests.py text_and_acs). Ashes' radiation markers stay awake by this rule.
- LegenDoom 3.0 is the tenth game: its pickups, its Former Humans' and Imps' idle look, and Doom's own scenery and pickups.
- `tools/restproof/touch.sh`: the player takes everything on a map, then again, then after a load. What he carries, his health and what is left are
  the same with pickups asleep and awake on all ten maps.

| Game, map | at rest | fight | after |
|---|---|---|---|
| Castlevania MAP01 | 0.33 -> 0.19 (-43%) | 1.04 -> 0.46 (-56%) | 0.40 -> 0.19 (-52%) |
| Venturous MAP23 | 1.03 -> 0.46 (-55%) | 1.40 -> 0.98 (-30%) | 0.80 -> 0.50 (-37%) |
| Wardusted, doom2 MAP15 | 0.54 -> 0.47 (-12%) | 1.50 -> 1.26 (-16%) | 1.14 -> 0.49 (-57%) |
| Golden Souls 1 MAP15 | 0.71 -> 0.41 (-43%) | 1.47 -> 0.64 (-57%) | 0.94 -> 0.51 (-45%) |
| Golden Souls 2 MAP17 | 1.55 -> 0.53 (-66%) | 2.28 -> 0.79 (-65%) | 2.16 -> 1.00 (-54%) |
| Aliens Eradication MAP01 | 1.41 -> 0.78 (-45%) | 2.08 -> 1.39 (-33%) | 2.29 -> 1.60 (-30%) |
| Ashes 2063 MAP51 | 0.33 -> 0.22 (-34%) | 0.66 -> 0.54 (-18%) | 0.74 -> 0.61 (-17%) |
| Ashes Afterglow MAP25 | 0.71 -> 0.44 (-37%) | 0.87 -> 0.68 (-22%) | 1.03 -> 0.69 (-33%) |
| Ashes Hard Reset MAP08 | 0.44 -> 0.38 (-13%) | 0.84 -> 0.78 (-8%) | 0.82 -> 0.72 (-13%) |
| LegenDoom, doom2 MAP15 | 0.30 -> 0.26 (-13%) | 0.57 -> 0.52 (-9%) | 0.43 -> 0.40 (-9%) |

Two runs each; the Aliens rows of this table and the one above differ by up to 15 points with little changed between them, so take single
percentages as +-10 or so. Not tested: headset, Quest, netplay.

### The second batch: 21 more games, and ZScript (2026-12-22, owner's folders `__Games` and `AHHHHHHHHHHHH`)

MeatGrinder, Paranoid, DN3DooM, Duke Nukem 3D v6, Shadow Warrior, Doom 64 Retribution, Doom 64: Unseen Evil, Brutal Doom 64, Hocus Doom, Pirate
Doom 2, Combined Arms and its Gaiden, DOOM Infinite, Doomablo, DoomRL Arsenal, Final Doomer, GMOTA, TTech, MetaDoom, ProDoomer, Blade of Agony.

- **ZScript classes are read now** (`tools/zsread.py`). Until then the generator read only DECORATE, and MetaDoom, DOOM Infinite, TTech, Doomablo,
  Unseen Evil and Blade of Agony have nearly nothing else. A class with a Tick of its own, or that answers to being used or hit in its own way,
  stays awake; so does what a mod's script asks for by class while it walks the thinkers (DN3DooM takes an ammo box far away off the map and
  must find it again when you come near). Three Tick functions were read by hand and do nothing for a thing at rest (TICK_OK).
- Nothing sleeps in the first three seconds of a map in the six games whose scripts walk the map while it is set up (GRACE).
- A game whose packs are not at hand keeps the lists it has: Venturous and LegenDoom are in neither folder.
- **Riders** (`zscript/rsqgo/follow.zs`, Park Still Things): 241 classes in five games that warp onto a pickup or a torch every tic to draw it. They
  rest while what they ride on stands still. Most of what Final Doomer and Combined Arms cost at rest.
- **MetaDoom's gibs** (flecks.zs SpTick, Light Blood And Sparks): each makes a blood drop a tic, and every spawn goes through MetaDoom's own
  replacement handlers, long lists of names, 44 us a drop: 48,000 drops, 52 to 69 ms a tic, in the second after 160 monsters died at once. The
  drops leave nothing where they land, so they are light sprites and are never spawned. The other half of that second is MetaDoom's blood stains:
  each looks through every thinker of the map (A_RadiusGive with RGF_MISSILES), and what sleeps is not in that list. That second: 61 -> 17 ms a tic, the
  one after it 26 -> 5. Filmed: the same trails.
- **A DEHACKED patch that changes frames** (Pirate Doom 2: 551) can make a torch's loop do something, and a script cannot see it. Where one is
  loaded the engine's own things sleep on a -1 frame only (prests.zs PrDeh), in every game.
- **A blur sphere stopped pulsing** when it slept: the engine's own Tick fades +VISIBILITYPULSE. Found by the tic-by-tic check in DoomRL Arsenal
  and Final Doomer; such things stay awake now, in the earlier games too.
- **Brutal Doom 21, 21 Lite and 64** share up to 994 of Brutal Doom 22's class names, and got 22's gore in place of their own. Class by class (with
  their ancestors, pictures and what they make) 113, 21 and 0 are the same thing. 21 and 21 Lite keep the rest for themselves
  (`tools/gen_parent_bd.py`); little is gained there. A set of cards for each of 21 and 64 was made as for Brutal Wolfenstein II and taken out: the owner
  does not want time spent on 21, and 64's, filmed beside the game, had a thinner cloud, more blood on the floor and no gain (commit 7971cdff1).
  Brutal Doom 64 is in the list as a game of its own, and nothing made for Brutal Doom runs in it.

**Proof** (`tools/restproof/`, 759 tics a game, every monster of the map killed): with Sleep Through Rests off, sleeping against awake, every tic of
20 of the 21 is the same; Blade of Agony differs on 3 of 758. With it on, 16 are the same on every tic; MeatGrinder, MetaDoom, Blade of Agony, Hocus
Doom and Brutal Doom 64 roll their dice in another order from the moment a timed frame ends, as before. Taking every pickup, twice and after a load, gives the
same in all 21. Save, load, the switches off and on in play and the next map: no script error of this pack. Blade of Agony crashes the rig on that save
and load (2 of 3 runs with the pack, 1 of 1 without it); DOOM Infinite's own aborted script is there without it, too.

**Cost** (two runs each, cores swapped; ms of game logic a tic, plain -> with):

| Game, map | at rest | fight | after |
|---|---|---|---|
| MeatGrinder V2C, doom2 MAP15 | 0.20 -> 0.17 (-16%) | 0.76 -> 0.54 (-29%) | 0.87 -> 0.61 (-30%) |
| Paranoid P1M4 | 2.10 -> 1.16 (-45%) | 2.20 -> 1.30 (-41%) | 5.57 -> 1.60 (-71%) |
| DN3DooM 1.08c, doom2 MAP15 | 1.45 -> 1.48 (+2%) | 1.75 -> 1.77 (+2%) | 2.49 -> 2.62 (+5%) |
| Duke Nukem 3D v6, doom2 MAP15 | 0.20 -> 0.16 (-16%) | 0.35 -> 0.32 (-7%) | 0.64 -> 0.43 (-34%) |
| Shadow Warrior, TANK | 0.22 -> 0.18 (-19%) | 0.52 -> 0.52 (+0%) | 3.23 -> 1.31 (-59%) |
| Doom 64 Retribution MAP05 | 0.18 -> 0.18 (+2%) | 0.48 -> 0.57 (+18%) | 0.20 -> 0.19 (-4%) |
| Unseen Evil, 64UE_SIN | 1.17 -> 1.17 (-0%) | 1.22 -> 1.21 (-1%) | 1.18 -> 1.12 (-5%) |
| Combined Arms 2.3, doom2 MAP15 | 0.53 -> 0.40 (-23%) | 0.83 -> 0.68 (-18%) | 1.05 -> 0.68 (-35%) |
| Combined Arms Gaiden 2.1, doom2 MAP15 | 0.31 -> 0.20 (-34%) | 0.59 -> 0.48 (-18%) | 0.64 -> 0.36 (-45%) |
| DOOM Infinite demo, doom2 MAP15 | 0.29 -> 0.31 (+7%) | 0.31 -> 0.32 (+3%) | 0.32 -> 0.32 (-2%) |
| Doomablo 0.9.1a, doom2 MAP15 | 0.48 -> 0.53 (+10%) | 0.77 -> 0.81 (+5%) | 0.62 -> 0.68 (+9%) |
| DoomRL Arsenal 1.1.5, doom2 MAP15 | 1.39 -> 1.09 (-22%) | 1.60 -> 1.38 (-14%) | 1.66 -> 1.61 (-3%) |
| Final Doomer 3.4, doom2 MAP15 | 0.45 -> 0.24 (-47%) | 0.71 -> 0.54 (-24%) | 0.88 -> 0.42 (-52%) |
| GMOTA 1.8.4, doom2 MAP15 | 0.75 -> 0.60 (-20%) | 1.33 -> 1.37 (+3%) | 2.04 -> 1.62 (-21%) |
| TTech 1.2, TT01 | 0.68 -> 0.43 (-37%) | 0.87 -> 0.62 (-29%) | 0.77 -> 0.46 (-40%) |
| MetaDoom 7.1, doom2 MAP15 | 0.85 -> 0.78 (-8%) | 2.95 -> 3.94 (+34%) | 10.40 -> 3.83 (-63%) |
| ProDoomer 3.1 MAP15 | 5.33 -> 4.94 (-7%) | 5.21 -> 4.92 (-5%) | 7.79 -> 3.79 (-51%) |
| Blade of Agony 3.1.4 C1M1 | 1.54 -> 1.48 (-4%) | 2.30 -> 2.78 (+21%) | 2.89 -> 2.30 (-20%) |
| Brutal Doom 64 2.666 MAP05 | 0.81 -> 0.79 (-2%) | 1.50 -> 1.55 (+3%) | 1.89 -> 1.32 (-30%) |
| Hocus Doom MAP05 | 3.51 -> 3.28 (-7%) | 3.89 -> 3.83 (-2%) | 4.11 -> 3.68 (-11%) |
| Pirate Doom 2 MAP05 | 0.13 -> 0.14 (+10%) | 0.47 -> 0.47 (+2%) | 0.27 -> 0.19 (-29%) |
| (before) Golden Souls 1 MAP15 | 1.10 -> 0.60 (-45%) | 2.11 -> 1.02 (-52%) | 1.31 -> 0.77 (-41%) |
| (before) Castlevania MAP01 | 0.48 -> 0.21 (-56%) | 1.37 -> 0.55 (-59%) | 0.55 -> 0.23 (-58%) |
| (before) Wardusted, doom2 MAP15 | 0.67 -> 0.61 (-10%) | 2.12 -> 1.74 (-18%) | 1.67 -> 0.69 (-59%) |
| (before) Brutal Doom 22, voxels, VR, XMVE, doom2 MAP15 | 1.36 -> 1.00 (-27%) | 3.11 -> 1.94 (-38%) | 7.10 -> 1.74 (-75%) |

- MetaDoom's fight column is the first seconds, monsters still alive: up to 1 ms more, the pack stepping blood stains that sleep. Over a whole
  fight of 760 tics the engine's samples in the tic went from 3,280 to 1,201. Blade of Agony's fight, sampled the same way: 878 and 887, no change.
- DN3DooM and Unseen Evil as above are from before the next section.
- ProDoomer's MAP15 has 13,060 monsters; at rest its cost is those looking for you every 10 tics, which nothing here changes.
- Rig only: Blade of Agony (4 lines) and DOOM Infinite (2 lines) do not compile on QuestZDoom 17.3 as they are, and Ermac's Pirate Doom VR add-on
  stops on a class that only the first Pirate Doom has. They were run with those lines changed (`tools/restproof/rigfix.py`), Pirate Doom 2 without the add-on.
  DN3DooM's VR weapons (WIP) do not load over 1.08c. Drawing was not timed. Not tested: the headset, Quest, netplay.

### Why it worked for some and not for others (2026-12-22, afternoon)

The owner: "I'm not leaving it out. Why does it work for some and not others?" Because only things that lie around had been looked at. The sampler
(`tools/restproof/prof2.py`, `frame.py`, `who.py`) names the scripts that cost most; run it first on any new game.

- **Unseen Evil** (`zscript/rsqgo/firesky.zs`): 83% of its logic was D64UE_FireSkyThinker: 8,192 cells worked out in script and 8,192 squares drawn, every
  second tic, on every map. In VR it is thrown away: `Dim` marks its squares "outside 2D" (engine v_draw.cpp:1742) and a script's canvas leaves those out
  (hw_draw2d.cpp:127): the sky is black. Now the thinker rests and `shaders/rsqgo/firesky.fp` shows 128 ready frames (`tools/gen_firesky.py`). Picture:
  `docs/pictures/unseen_evil_fire_sky.jpg`. A canvas a script draws with DrawTexture came out black in the rig as well: use a shader.
- **DN3DooM** (`carried.zs`, PK_CARE, PK_STEP, PK_DHEAD): its own performance code only takes note of what is far away; the rest may sleep. It walks the list of
  ordinary things every 8 tics, and what sleeps is not on it.
- **Carried things** (`carried.zs`, PK_OWNTICK): Inventory.Tick was up to 19% (Golden Souls 1). The lists name what has a Tick of its own. Not in Venturous and
  LegenDoom: their packs are not at hand.
- **It must pay** (prests.zs PrLearn): a class whose timed rests last under 90 tics on average, over 12 of them, is left awake until the next map.
- **Doomablo**'s rarity indicators rest above an item that lies still (PK_PIN).
- The rig's engine has no script compiler, as the Quest's has none, so its numbers are of interpreted scripts.

| Game (ms of logic a tic, plain -> with) | at rest | fight | after |
|---|---|---|---|
| Unseen Evil, 64UE_SIN | 1.25 -> 0.13 (-90%) | 1.34 -> 0.17 (-88%) | 1.37 -> 0.12 (-91%) |
| DN3DooM | 1.61 -> 0.73 (-55%) | 2.02 -> 1.14 (-43%) | 2.46 -> 1.41 (-43%) |
| Shadow Warrior | 0.22 -> 0.18 (-18%) | 0.62 -> 0.51 (-17%) | 3.17 -> 1.41 (-56%) |
| MeatGrinder | 0.21 -> 0.18 (-16%) | 0.90 -> 0.55 (-39%) | 1.10 -> 0.71 (-36%) |
| Doom 64 Retribution | 0.20 -> 0.16 (-17%) | 0.46 -> 0.56 (noise: a second pair was even) | 0.20 -> 0.18 (-9%) |
| Doomablo | 0.45 -> 0.41 (-9%) | 0.70 -> 0.76 (+8%) | 0.58 -> 0.57 |
| DOOM Infinite | 0.34 -> 0.33 | 0.33 -> 0.30 (-7%) | 0.32 -> 0.32 |

The other games were not timed again. Not done: tic by tic for the new code (the owner stopped it), the headset, Quest, netplay.
