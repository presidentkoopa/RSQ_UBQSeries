# The structure lane: account and handoff, 2026-12-21

Goal: Maps of Chaos at a steady 72 frames a second at headset size (13.9 ms a frame), by changing how the mods do their work, never what a
player sees or can do. One visible change, the owner's own decision: shadows are off by default and marked experimental and not recommended.
Branch `structure-lane`, here and in `RSQ_BrutalDoom_Reloaded`. Nothing was written into his rotation folder. QuestZDoom was not changed.

## 0. START HERE (paused by the owner, 11:54 on 2026-12-21)

**Everything is pushed**: `structure-lane` here and in `RSQ_BrutalDoom_Reloaded`. No timer, test or game copy of this lane is running. Not merged to `main`.

**There are two builds.**
| | What it is | Where |
|---|---|---|
| `newJ` | the delivered one: sections 1 to 3 | `Desktop\RSQTEST` |
| `newU` | newJ + joined lighting + the kept inventory + each room's glow read once a painting; the branch as it is now | built and complete on his PC, `work\structlane\newU`, **not timed, not delivered** |

**Next step, about 35 minutes of his PC with SteamVR closed:** put `batch16.json` through the bridge again (`sl_batch.py batch16.json`; `pc/sl_batch.py` says how a
batch works). It was stopped in its first launch when he called the break; no result came of it. It remakes newU, then runs newU and newJ three times
each in turn (tags ju1 jj2 jj3 ju4 ju5 jj6; script `all`: calm and fight, headset size). Then:
1. No bad lines and not slower: `sl_final.py newU joined` puts it in RSQTEST. `joined` matters: without it his own Tier Lights pack is put
   back, which does not start faster. Bring `RSQTEST_README.txt` up to date first (the start time; Tier Lights is no longer his own pack).
2. Slower, or errors: leave RSQTEST alone and time the parts (`overlay.py` makes a build of any set of packs).

**What newU has over newJ, and how sure it is**
- *Joined lighting*: 83 s to start, not 135 (four launches each side). Frames: 9.7 against 9.5 on average, inside the PC's wobble. Shader against shader on random
  scenes the picture is the same; the only differences are in colors quintillions bright, from impossible inputs. No full-screen picture of the real game
  was compared: two launches of the SAME build do not give the same frozen picture on the rig.
- *Kept inventory* (`bag.zs`: ammunition counters, dual guns, the rifle's launcher, the legendary step, Distance Grab): over 100,000 answers checked against the
  engine, none wrong, while guns were fired, emptied, taken away and given back and the map changed. The game step looks about 8% lighter on
  the rig (two runs each, and they vary as much). Not timed on his PC.
- *Room glow*: in a cell map a room was read once for every cell it reaches into; half of the readings are gone. Same values.
- The full load order starts, three maps' fights run without script errors, HUD answers 350 frames, 0 differ. Not checked: multiplayer, old saves, the headset.

**`main` is merged in (12:32).** The economy lane's work of today (Miniboss, Score, Gun Bonsai VR) and the faster scripts are in one build of those three packs, `newE`,
in RSQTEST since 12:32. **`newU` and its `overlay_U.zip` are older than that: rebuild newU from this branch before timing it, or `sl_final.py newU` puts the old three back.**
Checked: the map set scan prints the same numbers as the economy lane's own packs, three maps' fights without script errors, HUD answers 300 frames, 0 differ, each
starts alone. Not played.

**First play in the headset, 13:15 (fast settings on, RSQTEST's packs copied into his rotation): two complaints.**
- *Menus freeze: the cursor moves and choices work, the picture stands still.* **CONFIRMED 14:00: with the fast settings off the menus move.** In VR the menu is a SteamVR overlay (`gl_openvr.cpp`,
  `submitFrame`: `SetOverlayTexture`), and with `gl_pipeline_depth` 0 the `glFinish` after each swap finished its picture; with 2 nothing does
  (`gl_framebuffer.cpp Swap`). Which of the two settings does it is read from the code, not tried: `r_ticstability` off alone should be safe (about 0.5 to
  1.5 ms), and has not been tried in the headset. **The fast settings are not to be recommended to anybody.** So 17 ms, not 11, is where he stands in the headset today. REMA: finish or flush before handing over the overlay's picture.
- *E1M2: the glow gone from walls, the color changing in fights.* Not found. 37 places of E1M2 drawn with his original packs and with these (`tools/costrig/sltour`,
  `tourcmp.py`), his settings: the same, but for cells of glow that were not ready yet, in either build. The cells take as long as before (49 round the
  player in 287 tics). Not compared: a fight, his graphics card, the headset. Colors that react to a fight, all older than this lane: Explosions
  (`rsqne_blast`, the room heats up), Muzzle Pulse, Combo Glow, a miniboss's own color and darkness. He hates the heat: ask whether it should be off by default.

**Waiting for the owner**
- (Fast settings: tried, they freeze the menus in VR. Off.)
- Gun Bonsai VR's XP bar flash (section 7).
- (Done 12:02, with his yes: the old test builds and `engine_fast` are deleted from his PC; `newJ`, `newU` and `data` stay. `shadercache.zdsc` in
  `%LOCALAPPDATA%\zdoom\cache` is still there: his QuestZDoom never reads it on an NVIDIA card, `gl_shader.cpp:70`.)

**The rules that hold:** QuestZDoom is not changed (hard line). Nothing goes into `__CurrentRotationDONOTDELETE`. RSQTEST only. Batched, silent tests. No `RSQ_Controls.pk3`
on a rig. Commit and push when he asks. Changes to a picture are shown first and ship as options. No subagents without asking.

## 1. Where it stood at 11:16 (newJ)

His PC (RTX 3080 Ti, i9 9900KF), headset size, Maps of Chaos E1M1, no headset on; ms a frame, average.

| | Calm | Fight | Runs |
|---|---|---|---|
| Rotation, as the game ships | 16.2 | 16.8 | 1 (and 18.5 / 20.1 early in the day) |
| Rotation, the two fast settings | 10.8 to 11.0 | 11.0 to 11.4 | 2 |
| New packs, the two fast settings | 9.9 to 11.9 | 10.7 to 12.8 | 5 |
| of these, exactly what is in RSQTEST | 10.0 | 10.7 | 1 |
| Frozen fight, fast settings: rotation | | 9.8 | 1 |
| Frozen fight, fast settings: as delivered | | 9.7 | 1 |

**Read this honestly.**
- **The two settings are the gain:** about 16.8 to 11. Average frame rate in a fight goes from about 60 to about 90.
- **A gain from the new packs at headset size is not shown.** One build's launches differ by up to 2 ms on this PC, more than the packs do. Their
  script work did shrink: on the rig, name searches went from 283 samples to 62 in the same frozen scene, HUD drawing scripts to about a third.
  But scripts are a small part of a frame now. What the packs surely bring is less work for the processor, not a number in the headset.
- **72 is not steady yet.** With the fast settings a typical frame in a fight takes 10 to 11 ms, but about one in twenty takes 15 to 19. Those are the frames
  that also carry a game step.
- **Nothing here was tried in the headset.**

Startup, seconds from the double-click to the map running:

| | Launches |
|---|---|
| Rotation | 142, 144, 151, 162, 176 |
| All lighting shaders joined | 88, 90, 90, 92, 93, 95, 97 |
| **As delivered** (walls, floors, screens, liquids; the tiers apart) | 147, 149 (127 before its last change) |

**So the delivered build does not start faster.** Joining everything does, by 52 seconds, and the fair test since shows no frame cost (section 0; rulebook, section 5). It is in newU.

## 2. What was found, largest first
1. **`gl_pipeline_depth 0` and `r_ticstability true`**, two lines in `qzdoom.ini` that no menu shows. The first makes the processor wait for the
   graphics card every frame; the second makes a frame without a game step wait as long as the last step took. An older note that the first
   "changed nothing" came from a test that set it during play, where it cannot work.
2. **Drawing is 88% of the processor's work in a fight, every script together 11% on average** (call tree sampled on his PC). In the frames that carry a game step, the slow ones, scripts are 2.5 of 12.7 ms. Models and voxels 23%, sprites 19%, HUD pictures 9%.
3. **Searches by name**: text turned into a name at run time is a search through about 90,000 names. It was a third of all script time.
4. **The lighting is about 4 of 11 ms on the graphics card**, switched off and on inside one launch.
5. **105 of 142 seconds of a start are the driver translating shaders.** NVIDIA's own store of them on his PC is full (1,023 MB, its limit).

## 3. What changed in the code
| Where | What |
|---|---|
| nearly every mod | settings read by bare name or through the mod's keeper (`X_CvKeep`); helpers take a `Name`, not a `String`. By tools: `tools/barecv.py`, `tools/cvkeep/keep_all.py`, `tools/namearg.py`. Same names, same values |
| Score, Miniboss, SlowMo, FlashFlare, Gun Bonsai VR | HUD places and sizes worked out once a game step, not every frame |
| Tactical Rig | what kind of thing a weapon is: once per class (`RSQTR_Kinds`) |
| Distance Grab | the voxel table built with a map, not a growing search (it ran at the start of every map) |
| Texture Lights, Glow In The Dark | shaders: `TextureLights/FIELD_HANDOFF.md`, last section. Glow's once-a-second look at 45 settings: two sums, no text |
| Gun Bonsai VR | carries its own copy of Gun Bonsai's `settings.zsc`, with a keeper |
| Brutal Doom VR | as above; LegenDoom's nine weapon classes found once a map; each hand layer's state kept |

Checked: the full load order starts without script errors; each changed pack starts alone (Environment's FIELD version needs the FIELD Glow In The
Dark beside it, as before); HUD answers kept against fresh ones, 300 frames, 0 differ; the lighting's picture, six million pixels on four
maps and 300 synthetic scenes, 0 differ. Not checked: multiplayer, saved games made with the old packs, a boss bar on screen, the headset.

## 4. What I got wrong on the way
- Counting texture reads instead of milliseconds. A quarter fewer reads made no difference that shows.
- **Trusting single launches.** I reported that joining the lighting shaders costs 1.1 to 1.4 ms a frame; a repeat of the same build came out 2.3 ms
  faster and took that back. The delivered build keeps them mostly apart to be careful, not because it was proven.
- A wait-until-idle rule in my own test script held the PC's bridge for an hour.

## 5. For the next person
1. ~~Try the two settings in the headset~~: they freeze the menus in VR (section 0). (Owner 2026-12-22 17:37: tried in the headset too. Do not propose either setting again.)
2. **Draw less.** Join the surfaces of the ShieldSaw (17) and the guns (8 to 13); each is drawn once an eye. Find what the HUDs draw as flat pictures.
3. **The frames with a game step.** `sl_deep.py` shows the call tree; the step is thinkers and handlers in about equal parts.
4. **Lighting by milliseconds**: `sl_job.py ... feat`. First: Neon Walls, dust, the corner lines, the color band.
5. ~~Settle joined against separate shaders~~: done, section 0.
6. **Startup without touching the game:** NVIDIA Control Panel, Shader Cache Size, 10 GB, on his PC. Not tried.
7. **The code reads**, then the rebuilds: `design/CODE_READ_LANE_HANDOFF.md`.

**RSQTEST on his desktop** holds the delivered packs, his own Tier Lights pack, a README and the two settings files (both tested on a copy of his
ini: ON changes two lines, OFF gives back the same file byte for byte). His own `qzdoom.ini` has not been changed.

Tools: `tools/costrig` (the Linux rig and its tests), `tools/costrig/pc` (what runs on his PC through the bridge, one batch at a time).

## 6. For the REMA engine (version 3.0 of the series releases there)
Found in QuestZDoom's source. **QuestZDoom itself is not to be changed: the owner's hard line.** Check each in REMA's own source first.

| What | Why | Gain |
|---|---|---|
| Keep compiled shaders for every graphics card (`gl_shader.cpp`, `IsShaderCacheActive`: Intel only), and let one be larger than 1 MB (`LoadShaders`) | the driver translates them again at every start | **measured on a test copy: 142 s to 38 s** |
| Overlap the processor and the graphics card by default (`gl_pipeline_depth`), more than 2 buffers | they take turns | measured by setting: about 5 ms |
| No waiting in `TicStabilityWait` in VR | every script millisecond paid twice | measured by setting: about 0.5 to 1.5 ms |
| A larger name table (`FName`, 1,024 drawers) | 90,000 names, about 88 in a drawer, searched one by one | expected: most of what is left of the name searches, in every mod at once, other people's too |
| Translate the ambient occlusion copy of a shader only when that is switched on | every shader is made twice | expected: up to half of a first start |
| Draw both eyes in one pass | the whole scene is walked and drawn twice | expected: the largest one there is, and the most work |
| Do not set a sampler that is set already (`FSamplerManager::Bind`) | asked for every picture of every material | expected: small |

## 7. The owner decides
- **Gun Bonsai VR's XP bar flash fades too slowly**: in `RSQGB_BarLife.Tint` two arguments (`kick`, `flare`) hide constants of the same names. Fixing it
  changes what is seen, so it was left.
- Whether the two fast settings should be told to players (they are settings, not drivers and not the engine).
