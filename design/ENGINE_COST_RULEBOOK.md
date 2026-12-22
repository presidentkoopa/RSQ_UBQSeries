# What costs what in QuestZDoom 17.3, and how to build an RSQ mod that is cheap

Structure lane, 2026-12-21. Written from the engine teardown (`RSQ_EngineSurvey`), the engine's own source and measurements on
two machines: the owner's PC (RTX 3080 Ti, i9 9900KF) and a Linux rig running the real engine with his full load order.
This is the reference for the long-term rewrites. Every number here was measured; where one is only worked out, it says so.

## 1. The budget

At 72 frames a second a frame must be ready in **13.9 ms**; scripts run 35 times a second (a "tic"), so about every second frame
carries a tic.

### The two engine settings to check before anything else
As QuestZDoom ships, the processor and the graphics card do **not** work side by side, and script time is paid twice:

| Setting (in `qzdoom.ini`, in no menu) | As shipped | Fast | What it does |
|---|---|---|---|
| `gl_pipeline_depth` | 0 | **2** | 0: `Swap` calls `glFinish`, so the processor stands still until the picture is done; a frame is processor time PLUS graphics time. 2: two sets of buffers, the next frame starts while this one is drawn; a frame is the longer of the two (`gl_framebuffer.cpp:303-325`) |
| `r_ticstability` | true | **false** | true: a frame without a tic spins for as long as the last tic took (`d_net.cpp:1845-1860`), so every script millisecond is paid on every frame, not on every second one |

Measured on his PC, headset size, the same packs (ms a frame; as shipped twice, both changed once, the first alone once):

| | as shipped | first alone | both |
|---|---|---|---|
| calm | 15.5, 16.3 | 11.3 | 9.8 |
| fight | 16.9, 17.3 | 11.4 | 10.9 |

> **OWNER, 2026-12-22 17:37: BOTH SETTINGS HAVE BEEN TRIED IN THE HEADSET. Do not propose either again, together or alone, and never write that one "is still to be tried". QuestZDoom itself is not changed.**
>
> **2026-12-21 14:00: in VR `gl_pipeline_depth` 2 freezes the menus (the cursor moves, the picture does not). Not for players, not for the owner. `STRUCTURE_LANE_HANDOFF_2026-12-21.md`, section 0.**

- **`gl_pipeline_depth` counts only at the start of the game.** On the PC the engine has room for 2; typed in the console, 2 is turned
  back into 0, and a value set during play leaves one buffer, which waits like 0. `MEASUREMENTS_DO_NOT_REMEASURE.md` says "pipelining
  changed nothing": that test (cpu1, 2026-12-19) set it during play. **That line is void.** The ini, or `+gl_pipeline_depth 2` on the
  command line, both work.
- A frozen scene drawn both ways: 0 of 409,600 pixels differ.
- **Every "processor floor" measured before 2026-12-21 holds these waits.** The sampler (`tools/costrig/pc/sl_samp.py`) showed the main
  thread 17% of a small-picture frame inside the tic wait and 20 to 45% inside `glFinish`. A mod's saving looked double in a frame
  without a tic, and the graphics card's time was added to the processor's. Time mods with both settings fast from now on.
- Many runs since agree: 11 to 13 ms in a fight with both changed, the rotation's packs and the new ones alike.
- Not measured: how it feels in the headset (SteamVR paces the frames there). The owner's eyes decide.

## 2. The finding that explains most of the script cost: names

The engine keeps every name it has ever met (class names, settings, states, every word in every script) in one list with
1,024 drawers. His load order holds **about 90,000 names**, so a drawer holds about 88, and a search walks the drawer from the
newest name to the oldest. The settings are among the oldest.

- **Every time a script turns a piece of text into a name, that walk happens.** Asking for a setting by name does it. So does
  finding a class from a string, a state from a string, `FindInventory("X")` with text built at run time.
- Sampled in a fight (all scripts, not only RSQ's), these walks were **about a third of all script time** before this lane, and more
  than that on his PC, where the scripts themselves are compiled and the walk is not.
- A name written with quotes in the code and passed as a `Name` is worked out once, when the game loads. A `String` parameter
  throws that away: it is searched again at every call.

| The same setting, asked four ways | Cost (rig, microseconds) |
|---|---|
| `CVar.GetCVar(name, player)` | 1.8 |
| `CVar.FindCVar(name)` | 0.95 |
| the series' keeper, `X_CvKeep.Get / Find` (`tools/cvkeep`) | 0.40 |
| the setting's **bare name** in the code (any setting that is not `user`) | **0.00** |

**Rules**
1. A `server` or `nosave` setting of the mod's own, or one of the engine's: write its bare name. `tools/barecv.py` converts a mod.
2. A `user` setting, or another mod's: through the keeper. `tools/cvkeep/keep_all.py` converts a mod.
3. A function that takes a setting's or class's name takes a `Name`, never a `String`.
4. A name built from pieces ("bonsai_vr_hud_" .. side): build it once and keep it.
5. A setting whose name is also a class's name cannot be read bare (the compiler finds the class): keeper.

## 3. The cost sheet (rig, microseconds; his PC is about 3.4 times faster)

| Call | Cost |
|---|---|
| kept `CVar.GetInt/GetBool` | 0.07 |
| `EventHandler.Find` | 0.64 |
| `StaticEventHandler.Find` | 0.39 |
| `FindInventory`, 221 items carried | 1.2 found, 1.75 not found |
| `CountInv` | 1.0 |
| `ServiceIterator.Find().Next()` | 23.6 |
| `Service.Find` | 0.14 |
| calling a kept Service | 0.07 |
| `Font.GetFont` | 0.89 |
| `TexMan.CheckForTexture` | 0.80 |
| `TexMan.GetScaledSize` | 0.07 |
| `String.Format` | 0.22 |
| `Screen.DrawTexture` | 0.4 |
| `Screen.DrawText`, 6 letters | 1.84 |
| `ThinkerIterator` over 1,016 actors | 97 |
| the same for a class with none on the map | 14 |
| an own, empty stat list | 0.39 |
| `BlockThingsIterator`, radius 128 / 1,024 | 0.6 / 9.8 |
| walking a kept `Array<Actor>` | 0.067 an actor |
| `Map` lookup by number or name | 0.066 |
| a class from a string | 0.53 |
| `LineTrace` 2,048 units | 2.0 |
| `CheckSight` | 1.1 |
| `Spawn` | 1.2 |
| `SetOrigin` | 0.4 |
| `SpawnParticle` | 0.08 |
| an empty event handler | nothing measurable |

## 4. The patterns

1. **The owner of an answer works it out once a tic and keeps it.** Five HUDs asked each other where they stood, each working the
   whole chain out again: "where is Score's bar" ran 31 times a frame. Now each owner keeps its answer (key: the tic, the
   screen's size, the menu and map state) in a `Service`, the one script object every side of the game can reach.
2. **Drawing code only draws.** No lookups, no text built, nothing asked of another mod in `RenderOverlay`.
3. **What depends on the class is worked out once per class** (`Map<Name, int>`), never per actor, never per tic.
4. **Look for the cheap "no" first.** Read a switch before anything it guards.
5. **One kept list instead of a walk over the map** (`TextureLights/zscript/rstl/frames.zs`, `mMon`).
6. **Never search a growing list for doubles.** Distance Grab's level start did; a `Map` ended it (3 of 29 seconds on the rig,
   on every new map).
7. **Kept things are `transient`** or live in a Service: a savegame must not carry them.
8. A mod that carries a file of an older script version (Gun Bonsai's is 2.5) has no `Map` there: a plain array of 512 slots.

## 5. The lighting: shaders

- **Measure a shader in milliseconds, on the card, or not at all, and more than once.** The structure lane first counted texture reads and cut a
  quarter to a third of them. The frame did not visibly follow.
- **One launch proves nothing under about 2 ms.** A frozen fight at headset size (`tools/costrig/pc/sl_job.py`, script `still`) is steady to 0.1 ms inside
  one launch, which looks like precision. It is not: the same build came out at 10.75 and, twenty minutes later, at 8.47. SteamVR, SteamVR Home
  and Virtual Desktop were open on the PC. Compare builds with three or more launches each, taken in turn, with those closed. What can be
  switched inside one launch (`gpu`, `feat`) should be, with the whole picture between.
- **Joined programs: 52 seconds less to start, no frame cost that can be measured.** The fair test (batch 15: SteamVR closed, the two builds in
  turn, everything else the same, frozen fight, ms a frame):

| Lighting | launches | average | start |
|---|---|---|---|
| world in four programs, the twelve tiers apart | 9.0, 10.7, 8.7 | 9.5 | 133 to 137 s |
| all joined (3 programs) | 9.4, 9.8, 10.1, 9.2 | 9.7 | 82 to 84 s |

  One more launch of the first (12.4) is left out: SteamVR was open in it. One build's launches still differ by 2 ms, so a cost of a few tenths is
  not ruled out. The picture: every believable color the same (`run2.py`, `run5.py`). So joined is the build's default now.

  The earlier launches, not taken in turn and with VR programs open:

| Lighting | launches | start |
|---|---|---|
| as in the rotation (22 programs) | 8.8, 9.8 | 142 to 176 s |
| the new field, the ten world programs apart, the rotation's tiers | 9.7 | 248 s the first time |
| the new field, all joined (3 programs) | 10.1, 11.0, 11.1 | 88 to 97 s |
| world in four narrowed programs, the twelve tiers joined | 8.5, 10.7 | 110, 125 s |
| world in four narrowed programs, the rotation's tiers | 9.6, 9.7, 10.2 | 127 to 149 s |

  In principle a program that can be anything carries everything for every pixel, so few joined kinds are safer than many. That is why
  `merge_programs.py <folder> four` can still fix the kind in each file (walls, floors, screens).
- **Why the start is slow:** about 105 of 142 seconds are the driver translating shaders. The engine translates each one twice (once for ambient
  occlusion) at every start.
- **The free number:** GLDEFS `glossiness N` on a material reaches the shader as `uSpecularMaterial.x` and costs nothing.
- What the lighting costs of an 11 ms frozen frame, switched off inside one launch (two launches): all of it 3.8 and 4.3; dust and smoke in the
  air 0.9 and 1.2. One launch each: Neon Walls 1.2, the corner lines 0.9, the color band 0.9. The other features are within the noise.
- **What saves reads without touching the picture:** ask the same question once a pixel and keep the answer; test what needs
  no read first; look for the ends of a thing only once the thing is there; let the script that paints the map's pictures
  write down "nothing here" once, so that every pixel need not find it out (`glow.zs` LedgeBits: 40 reads became 20).
- **Such a mark must say "none", never "some".** An unpainted texel is 0, and 0 has to mean "look for yourself": with the mark the other
  way round a strip of wall was wrong for the first second of a map.
- **List shared pictures in the same order in every material.** The engine plugs a picture in only if that place holds another one
  (`gl_hwtexture.cpp:240`); the tiers' own switch picture stood first and moved the five shared ones by a place.

### The exact test (use it for every shader change that is not meant to be seen)
- `tools/costrig/run1..run4.py`: the engine's own compiled texts, old and new, drawn off screen with the same random inputs; every
  color must match. Give it a wrong pair once to see it fail.
- `tools/costrig/twin.sh`: both programs in one shader inside the real game, on the same pixel; prints the reads of each part, old and
  new, and how many pixels differ. `DIFF=1` compares every pixel of the picture instead of a sample: **use it, on several maps, from
  the first frame, moving.** The sample missed what this one found.
- **The field must really be on** in such a test: `twin.sh` prints the reads; 2 a pixel means it is off.

## 6. How to measure

- **Where a fight goes on his PC** (`sl_deep.py`, call tree, both settings fast, small picture): the whole game step with every script is **11%** of
  the processor's time. Drawing is 88%: models and voxels 23%, sprites 19%, the HUD's flat pictures 9%, waiting for the engine's helper
  thread 8%. **On average** the scripts are no longer where the time is. What is drawn is.
- **But the slow frames are the ones with a game step** (`ticframes.py`, the same samples split): 12.7 ms with a step, 9.0 without. The step is 2.9 ms,
  2.5 of it scripts (handlers' `WorldTick` 1.4, things 1.0). So script work decides how many frames miss 13.9 ms. It is a long tail: the
  largest single routine is 5% of the step.
- **`FindInventory` / `CountInv` walk the whole item chain**: about 93 items in play, 230 after `give all`. Asking for something he does not carry costs the
  full walk, about 0.5 and 1.3 microseconds, and it was 12% of every step. `bag.zs` (Brutal Doom VR `rsq/`, Distance Grab `rsqdg/`) remembers: a thing he
  has by its pointer while its Owner is still he; "he has none" while the first four of the chain are the same (new items go to the front).
  `bagcheck.py` compares every answer with the engine's: over 100,000, none wrong.
- A model costs by its surfaces, each drawn once an eye: the ShieldSaw has 17, Brutal Doom VR's guns 8 to 13. Joined surfaces in a rebuild
  are a real saving, with no script touched. (Counted, not yet timed.)

- **`tools/costrig/samp.c` + `vsamp.py`: use this one first.** It stops the real engine a few hundred times a second and writes down which
  script function and which engine function is running. It sees every mod. The older profiler wrapped only packs named RSQ_ and
  never saw BD22 VR Reloaded, one of the larger costs.
- `prof4.py`: clocks around every handler; for "before and after" of one mod.
- On his PC, `sl_samp.py` (a fight) and `sl_load.py` (a start) say where the main thread is: engine, driver, which Windows call. **Look
  here first when a floor will not move:** it found the two settings above in one run.
- On his PC: `tools/costrig/pc`. `name=value` settings for one run go into a copy of his ini. Launches go in one batch, wait for a quiet PC and alternate old, new, new, old. A second pair
  timed while the PC was in use came out twice as slow for both builds: always look at the other build's number first.
- Hands tracked by a headset cost more script time than a flat run (Tactical Rig). Only the Linux rig can show it: a script cannot
  fake the hands on his PC.

## 7. Checklist for a rewrite

1. Write the feature list: every switch, every visible effect, every edge case.
2. Sample the old one in a fight, hands tracked. Note its share.
3. New insides by sections 2 to 5. Same names for settings and classes, so nobody's settings or saves are lost.
4. `slcheck` for anything on the HUD: kept answers against fresh ones, every frame.
5. Boots alone, boots in the full order, no script error.
6. Sample again, then time on the PC against the old one, two runs each, and the startup too.
7. The old mod stays in the rotation until the new one matches and is faster.
