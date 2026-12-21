# Handoff: the rebuild lane

Written by the structure lane, 2026-12-21, 15:30, for the agent that rebuilds the RSQ mods. **The work order in section 4 is the one put to the owner today; he said at 15:20 that a new lane is to take it.**
The prompt to start with is in section 11. This replaces the version of 14:40.

## 1. The job

Rebuild the RSQ mods from their code read reports and the engine survey, so that they run as fast as QuestZDoom 17.3 allows in VR, **with every feature, every setting's name and the look unchanged.**
The owner, 2026-12-21: "long term the plan is to re-write each one of these mods according to our findings here and our engine survey", and "this is literally the only way we can salvage this project, we need a miracle".

**The goal: Maps of Chaos in the headset at a steady 72 frames a second (13.9 ms a frame); 60 (16.7 ms) at the very least.** He stands at about 17 ms in a fight. About 3 ms have to be found.

The reading is done: 29 reports in `design/codereads/`. You build. One piece at a time, played by him in the headset before the next.

## 2. The numbers everything hangs on

His PC: RTX 3080 Ti, i9 9900KF, headset size, Maps of Chaos E1M1, a fight.

| | ms a frame | How sure |
|---|---|---|
| The whole frame, the game's own settings | 16.8 to 17.3 | measured, several launches |
| With the two "fast settings" | about 11 | measured; **they freeze the menus in VR and stay off** (section 9) |
| **The lighting** (Texture Lights + Glow In The Dark), on the graphics card | **3.8 to 4.3** | measured by switching it off inside one launch, twice |
| - of it: dust and smoke in the air | 0.9 to 1.2 | twice |
| - Neon Walls 1.2; the corner lines 0.9; the color band 0.9 | | once each |
| Walls 3.1, flats 2.0, things 1.9, the weapon 0.4 | | graphics card, once |
| **All scripts of all mods together**, in a frame with a game step | **2.5** | measured |
| The Tactical Rig's scripts | 3.4% of play time | the dearest scripts of all |
| Processor time in a fight: models and voxels 23%, sprites 19%, HUD pictures 9%, every script 11% | | call tree, with the fast settings on |

What follows from them:

1. **Processor and graphics time add up here** (`gl_pipeline_depth` 0: the processor waits for the card every frame). A millisecond saved on either side comes off the frame.
2. **Script time is paid on every frame**, not only on those with a game step (`r_ticstability` on: `d_net.cpp:1845-1860`).
3. **Even perfect scripts in every mod give back 2.5 ms at most, and no mod's scripts will be perfect.** The 3 ms cannot come from scripts alone. The lighting and what is drawn have to give the larger part.
4. So: **say before each piece what it can give at most, and afterwards what it gave.** Never promise frames.

## 3. Where things stand

- **Branch `structure-lane`** in `presidentkoopa/RSQ_UBQSeries` and `presidentkoopa/RSQ_BrutalDoom_Reloaded`. Not `main`: it is `main` plus faster scripts in nearly every mod. Other lanes push to `main` all
  day: fetch and merge it before each piece of work.
- **`Desktop\RSQTEST`** on his PC holds the build of 15:13 ("newV" with the new RSQ_FnF): what the branch builds. His rotation folder held the packs of 12:33 when last looked at; he copies RSQTEST over it when he wants to play.
- New in it since noon: Wireframe World off for new players; the flashlight's bulb and bar only while the light is on; RSQ Controls' VR HUD row; the economy lane's Miniboss, Score and Gun Bonsai VR;
  `main`'s RSQ Optimization; joined lighting shaders; what the player carries is remembered (`bag.zs`).
- **Start-up:** 142 s before today; 82 to 84 with the shaders joined (four launches); **45 s** at 15:24 with the shaders already in NVIDIA's store, which he set to 10 GB at noon (one launch, SteamVR open, no script errors).
  So start-up is no longer the main worry. Time it three times before you claim anything more.
- **He has worn none of today's builds after 13:15**, except to look at menus. Two complaints from 13:15 stand: the glow gone from E1M2's walls (looked for, not found; he said to let it go), and colors
  changing in fights (existing settings: Explosions, Muzzle Pulse, Combo Glow, Boss Tint; he hates the room heating up).
- **His settings file is new.** He deletes it to test fresh. So a default matters more than any stored value, and changing a setting's kind (step 1A) costs him nothing now.
- `lab/fx_lab/experimental/gitd_experimental/` is Glow In The Dark's source, `Gore/` is RSQ Optimization's, `FlashFlare/` is RSQ_FnF's.

## 4. The work order

| # | Piece | What it can give | He plays it after |
|---|---|---|---|
| 0 | Baseline | a fair "before" | no |
| 1 | Clean-up across all the mods | shorter start, a little time every tic, his choices kept through a save | yes |
| 1½ | The gray voxel question | maybe cures gray voxels, in up to sixteen mods | he looks once |
| 2 | **Tactical Rig**, whole | 3.4% of play time at most; the method | yes |
| 3 | **The lighting** | the largest: up to 4 ms are there; how many can go with the same picture is not known | yes, after each half |
| 4 | **Miniboss** | a walk over every object 17 times a second, and a dozen jobs outside fights | yes |
| 5 | **Melee and Distance Grab, together** | one reading of the hands in place of many | yes |
| 6 | Then: Score, Monsters + VisualRewards, SlowMo, Gun Cards, LaserSight, the rest | section 4.7 | yes |

**The gate.** After piece 3, measure against piece 0, three launches each in turn. If nothing shows in the headset, stop, tell him plainly, and ask whether to go on with the mods or turn to what is drawn
(joining model surfaces: the ShieldSaw has 17, the guns 8 to 13, each drawn once an eye; HUD pictures, 9% of the processor's time).

### 4.0 Baseline (one batch, about 35 minutes of his PC, when he does not play)

1. SteamVR and Virtual Desktop closed (ask him). Three launches of what is in RSQTEST, `sl_job.py ... all`: calm and fight at headset size. Keep the packs as `work\structlane\before_rebuild`.
2. In the same batch, one launch of `gpu` and two of `feat`: the lighting's parts switched off one at a time inside one launch. **These lists decide the order inside piece 3.** `rstl_bench 1` (Frame Rate Test) does something
   like it in the game's menu; on a headset the display's own rate hides small costs.
3. The Tactical Rig's parts, idle and fight, on the Linux rig: `prof4.py` (report, section 9.1). It is the "before" of piece 2.

### 4.1 Piece 1: clean-up

Small commits, one mod each, each started alone and in the full order. **Nothing a player can see or do changes.** Line numbers were checked on 2026-12-21 at `f6c4e19ea` where marked ✓; the rest are the reports' own, read at
`ce4990fd7`.

**1A. Settings a saved game puts back over his menu choice: `server` becomes `nosave`.** 99 settings ✓. The rest of the series did this on 2026-12-07 (`Whip/CVARINFO.txt:4-7` says why).

| File | Settings |
|---|---|
| `Ballistics/CVARINFO.txt` | 19 |
| `Droplets/CVARINFO.txt` | 17 |
| `Monsters/CVARINFO.txt` | 23 (`rsq_mon_worldtier` and the `rsqlt_` ones) |
| `TextureLights/CVARINFO.txt` | 24, the main switch among them |
| `Environment/CVARINFO.txt` | 1 (`rsenv_amb_voices`) |
| `lab/fx_lab/experimental/fxguns/CVARINFO.txt` | 15 |

- Each goes back to its default once. All in one build; tell him in one line.
- `rstl_cfgver` steps in `TextureLights/zscript/rstl/core.zs` write several of these by name: read them first. **That is where Wireframe World came from today**: an old one-time step, not a default.
- A new default never reaches an old settings file by itself: it needs a step with a new number.
- Distance Grab was on the older list; it has no `server` settings (83 are `user`). Leave it.
- Test: set a value, save, change it, load: the changed value must stand.

**1B. Script and settings nobody can reach**

| Mod | Take out | Care |
|---|---|---|
| Tactical Rig | `zscript/rsqtr/throw.zs`, 973 lines ✓, with `RSQTR_ThrowSampler` in `MAPINFO.txt:3` ✓: gun throwing went on 12-14 | it also sends hand positions, but stands down for `RSQTR_HandSync` (`throw.zs:523-529`): check that every reader still gets them. It runs every tic, every hand event and every frame |
| Tactical Rig | the ShieldSaw's shoulder: `SawSlot` returns -1 on its first line ✓ (`hooks.zs:49-51`); its mount, state and press (`hooks.zs:52-94`, `rig.zs:3532-3553`, `:1571-1577`) | the service still answers ShieldSaw and Wheel by name (`hooks.zs:249` ✓): keep an answer of "no" |
| Tactical Rig | `RSQTR_Ghost.Avail` every tic (`rig.zs:2667` ✓): ask only when How To Play is open. Measured 0.08 ms a tic on the Linux rig | not deleted, moved |
| Tactical Rig | `RSQTR_ZippoProp` (`cig.zs:1453` ✓, `MODELDEF.txt:216` ✓), `HasGrenadeWeapon` (`rig.zs:1733` ✓), `NadeInHand` (`rig.zs:4441` ✓), `STEADY_RANGE` (`rig.zs:222` ✓), the settings `rsqtr_saber_hip` and `rsqtr_yield_shield` ✓ | `lastPair` stays: it is part of the saved profiles' format (`rig.zs:2447` ✓). Script and MODELDEF go in one step |
| ShieldSaw | hanging on your body: about 26 settings (15 named in the report, section 7.3) and the work in `state.zs` | ask Tactical Rig nothing any more. Gun Bonsai's Back Plate upgrade can do nothing since the mount is off (`guard.zs:241`): tell him, it is a choice |
| Grapple | the air spike in `core.zs` ✓ (Melee's Ground Pound does it now), about 170 lines | it reads both hands every tic |
| Whip | 69 dead settings, marked RETIRED ✓; its service, record and marker | the marker's name is looked for by VisualRewards by a pattern: change both |
| Melee | the moves Gun Bonsai used to unlock (Star Punch, Juggle, Catch, Parry, Release, Taunt, Slam, Headlock Uppercut, Dempsey); the Boxing Gloves path (`slappers.zs:111` ✓, held off) | **Slappers Only and its gloves stay** unless he says otherwise |
| Optimization | the Quest columns and the Platform switch (`Gore/CVARINFO.txt:31-71` ✓) | generated tables: change the tools in `Gore/tools/`, never the output |
| Ballistics | Frame Guard and the Quest checks (`room.zs`) | |
| Texture Lights, Glow | Beacons (`rsqne/beacons.zs`, `rsqne/handler.zs:79`); the emergency red, always zero but painted every tic (`rstl/field.zs:475` ✓; its place in the numbers picture and the shader's side go with piece 3); the old light sheets behind "Surfaces Read The Light" (report, call 1) | **leave the `rstl_` test switches**: the rigs use them (`rstl_nopaint`, `rstl_skip`, `rstl_looktest`). The two dead pictures (`RSTLFLZ`, `RSTLSKY`) belong to piece 3 |
| Miniboss | the old wrist quad, the greed clean-up for saves before 11-17, `rsqmb_boss_act_thralls` (`CVARINFO.txt:157` ✓, read by nothing) | the classic arrival is still a menu choice: keep |
| Gun Bonsai VR | the lines of `build.ps1` that write into his rotation folder (`:14`, `:42-44` ✓) | do this one first |

- **A save holding a class that is gone does not load at all** (survey 23). Leave an empty class of the same name for anything that can be in a save; tell him to start a new game all the same.
- The settings keepers, the "Reset All" lists, `language.rstips` and other mods look things up by name. After each removal, search **every** mod and the Brutal Doom VR repo for the name, whole and in pieces: some names are put together at run time.

**1C. Pictures nobody sees**

| | |
|---|---|
| **Saber** | sprite sets **S, L, M, N**: 6,720 of 10,312 files ✓ (the count of the folder), 800 of 1,370 MODELDEF blocks, their names in the "never entered" list (`zscript.txt:3402-3404`, `3437-3446`), the stub models (3.87 MB), Tactical Rig's 640 lines for them. **Files, blocks and names in ONE step**: MODELDEF stops the game on a sprite it does not know. Then look at every draw and holster. The frames nobody asks for in K and G (1,920) only after that |
| **LaserSight** | 3,744 voxel files serve no gun **with Brutal Doom VR loaded**. Without it they may. Not in this piece |

**1D. Tier art: one line a picture where there are two.** 19,080 of 94,956 lines in the twelve `RSQ_BDXMTiers` packs. A change of the pack tool (`MonsterRecolour/`), then the packs. **They are 625 MB**: the device tools carry 25 MB a file.
Make them on his PC with a script through the bridge (as `sl_make.py` does), and time the start three times before and after. With the start at 45 to 80 s this may no longer be worth his evening: ask him with the number in hand.

**1E. READMEs whose defaults are wrong**: about sixteen reports, section 7. Do each mod's README when you touch that mod.

**Before you delete anything, ask him question 1 of section 5** unless he has already answered it in your chat.

### 4.2 Piece 1½: the gray voxels

A sprite drawn with a `Stencil`, `AddStencil`, `Shaded` or `AddShaded` style seems to leave its flat fill on for voxels drawn after it, which turns them gray (`TextureLights/zscript/rstl/frames.zs:26-32`: seen there and cured there). Sixteen
others name those styles ✓: Miniboss, Melee, Distance Grab, Monsters, VisualRewards, ShieldSaw, Saber, LaserSight, Grenade, Ballistics, Tactical Rig, SlowMo, Wheel, Score, Grapple, and FX Lab's hits.
**Settle it before touching them**, with one question he can answer in the headset: "hold your off palm at a gun on the floor so that it glows, with a voxel barrel in view: does the barrel turn gray?" (Distance Grab's glow; it shows most often).
Or in a picture from the rig: a summoned voxel barrel, the glow on and off. If yes: one shared way to draw a flash or a ring in its own colors, made once, *stamped* into each. If no: write that down in the rulebook and move on.

### 4.3 Piece 2: Tactical Rig, whole

**The blueprint is `design/codereads/TacticalRig.md`.** The fact that matters: 0.66 ms a tic standing still, 0.71 in a fight (Linux rig). It works everything out again every tic, whether or not anything changed.
The shape: *facts* (once a session), *state* (changed by events), *body* (one frame a tic), *show* (moves only what can be seen). Its steps, in this order, each its own commit and its own proof:

| Order | Step (the report's number) | Proof |
|---|---|---|
| 1 | nothing with no user (3) | done in piece 1 |
| 2 | local things out of the save (9); mirror copies only with a mirror about (4); tables once a session (6) | save, load, five maps, a map with a mirror. A mirror may be a wall, a shiny floor, or made by a script mid-map |
| 3 | **draw only what shows, from one body frame (1)**: the body worked out 26 times a tic today | old and new side by side in one game, every place compared every tic of a scripted fight. No difference |
| 4 | **state on change (2)**: the riskiest. Brutal Doom and the weapon sets take and swap guns without telling anyone | keep a cheap check each tic that a holstered gun still exists and is his, and a full check a few times a second. Features 8, 10, 11, 12 of the report are the test list |
| 5 | the fight over stored guns with Brutal Doom VR (5): both repos; objects reused (7); settings by the engine's hook (8, after a ten-line test) | as above |

- **All 147 settings keep their names, `rsqtr_cfgver` its steps** (`rig.zs:3159-3413`), and every request in the report's section 4 its answer: about a dozen mods ask.
- Decided by him: smoke and sparks may become the engine's lighter kind if picture and fade match ("anything cheaper is good"); the flare holster moves for older settings only if still exactly at the old default.
- **`RSQTR_HandSync` stays exactly as it is.** Features 28, 34, 47: the numbers are his.
- The end of this piece is a page in the report: what each step gave, measured. It decides how the next mods are done.

### 4.4 Piece 3: the lighting

**The blueprint: `design/codereads/TextureLights_GlowInTheDark.md`; the lighting's own history: `TextureLights/FIELD_HANDOFF.md`; the shader rules: section 5 of `design/ENGINE_COST_RULEBOOK.md`.** The look he loves; three days of his pictures are in
it, each noted beside the line it fixed. Move those notes with the lines.

**First half: small, provable to the last pixel.**
1. **One "what is on" word** (step 1): which of flash, ring, beam, flare, cloud, shaft, haze, wetness, wireframe, power cut exists at all; read once. About 15 of a quiet pixel's 65 to 114 reads go. **Do not count reads, count milliseconds**: the structure lane cut a quarter
   of them and no gain showed. The marks must say "none", never "some": an unpainted dot is 0, and 0 has to mean "look for yourself".
2. **Paint on change** (step 5): about 30 paints a tic in a quiet room go.
3. The parts that cost most in your own `feat` list (4.0). On the numbers so far: dust and smoke (0.9 to 1.2 ms), then Neon Walls, the corner lines, the color band. Look for work done where the result is nothing: a pixel far from any line, air with no cloud in it.

**Second half: the real rebuild** (steps 2, 3, 4, 6, 8): each room's color as a fixed row in a table and the pulsing in the shader, one owner of the sprite color, sun rays only when the sun or a door moved.

- **Proof:** `run1..5.py` (the engine's own compiled texts, old and new, random inputs: every believable color the same) and `twin.sh DIFF=1` in the real game, several maps, from the first frame, moving. Two launches of the *same* build do not give the same
  frozen picture on the rig: never compare pictures between launches.
- **Never edit a `.fp` file by hand**: change `TextureLights/tools/field/` and run it in a scratch copy.
- `FieldAsk` decides whether the light is on by finding the word `RF_Field` in a shader file (`rstl/field.zs:36-46`). Rename that and everything goes dark, or gets fast for the wrong reason.
- Glow In The Dark and Tier Lights are **one build**: always delivered together.
- If a gain needs a change of the picture, however small: show him before and after, ship it as an option, today's look as the default.

### 4.5 Piece 4: Miniboss

`design/codereads/Miniboss.md`, section 8. Order: 1 (Champions announce themselves; the walk over every object 17 times a second goes), 3 (quiet means quiet: most of 0.18 ms a tic outside a fight), 2, 4, 5, 7, 8. Step 6 waits for the gray voxel answer.
The economy lane changed this mod today (`mapscan.zs`, `rank.zs`, `bossfight.zs`): read `design/ECONOMY.md` and its newest handoff first, and do not touch a number. Write down who hears a kill, and in what order, before you change a hook.
He never wants a boss fight to take light from the player.

### 4.6 Piece 5: Melee and Distance Grab together

Both read the same two hands every tic, many times over (Melee eight times). One *hands* record, worked out once at the top of the tic, **stamped into each mod, required by neither.** Reports: `Melee.md`, `DistanceGrab.md`, sections 8.
Small steps first (Melee 5, 4; Distance Grab 2, 4), then the record. `Distance Grab` step 1 (asleep unless a palm is out, a grip is down or something is held) is its largest; the wrist history must still be kept or the first flick after waking is lost.
**Feel is the risk**: which tic is "now", which frame a hand is from. Old and new side by side, every tic of a scripted fight. Change no number. Known fix to keep in both: the late-frame rule (`shove.zs:225`) and the hand carried to the body (`core.zs:319`).

### 4.7 After that

Score, Monsters and VisualRewards (two items on every monster, each called every tic; the bits a death throws), SlowMo (things out of sight sit out), Gun Cards and LaserSight (9,584 and 7,416 voxel files at the start),
then Gun Bonsai VR, Optimization, Wheel, ShieldSaw, Grenade, Whip, FlashFlare by their reports. Droplets, Ballistics, Environment, Controls, PlayLog, Graveyard and Grapple are in good shape: only their small steps. The weapon sets are another lane's
(`design/codereads/NEXT.md`): leave them.

## 5. What only the owner can decide

The reports hold 74 "your calls", each with advice. **Never ask them all. Ask what the next piece needs, one question at a time, the advice first.**

Asked at 15:20 today, no separate answer yet:
1. *May what cannot be reached or switched on be deleted (it stays in the history), and may the 99 settings of 1A go back to their defaults once?* Advice: yes to both.

To ask when their turn comes:
- Slappers Only's gloves and the parked Door Numbers: keep or delete? Advice: keep the gloves, delete the numbers unless he still wants a better font.
- Drop the old way of drawing lamp light? Advice: yes.
- Should Explosions (`rsqne_blast`: the room heats up) be off by default? He called it "some kind of 'room heats up' code that i hate". Advice: off.
- Gun Bonsai's XP bar flash fades at the wrong speed (`RSQGB_BarLife.Tint`: two arguments hide two constants). Fixing it changes what is seen.
- 1D, the tier art: only with the start time in hand.

Decided: online play is out of scope until 3.0 on REMA. The Rig's smoke and flare holster (4.3). Wireframe World off, shadows off and marked experimental, joined shaders as the default.

## 6. How to do one piece

1. **Read** its report whole, then the code. The code has moved since `ce4990fd7`. Write down which steps you take, which you leave, what could go wrong, and what it can give at most.
2. **Safe steps first**, one commit each, each tested. Then the real change.
3. **Keep old and new side by side** and compare every tic of a scripted fight; print every difference. Give the comparison a wrong pair once and see it fail. Nothing else has proven a rebuild here.
4. **Go through the report's feature list** with the new build, number by number: how it was checked, or that it was not.
5. **On the rig, in one batch:** the full order; the mod alone; the mod with each neighbor its report's section 4 names; five maps' fights; a new map; a death; a save and a load; a save made with the old pack; an empty settings file.
6. **On his PC:** old and new in turn, **three launches each**, SteamVR closed, he not playing. One build's launches differ by up to 2 ms: a single launch proves nothing.
7. **He plays it.** Nothing is done before he has worn the headset with it. Ask him to open every menu.
8. Then README, tooltips, `CHANGELOG.md`, a page in the report about what was done and what it gave; and the next piece.

**Patterns that already work here**: rulebook, section 4. Settings by bare name, other mods' through the mod's keeper (`tools/barecv.py`, `tools/cvkeep/`); helpers that take a `Name`, never a `String` (`tools/namearg.py`); HUD places worked out once a tic; what the player carries remembered
(`bag.zs`: two copies, kept alike by hand); resting things asleep (Optimization); marks and drops as data, not objects (Droplets, the best built mod for speed).

## 7. The test bench and his PC

**Linux rig:** `tools/costrig/README.md` sets it up in five minutes (tried from nothing today). It proves "works" and "the same". It cannot time a frame.

**His PC, through the bridge.** `E:\DOOMWork\_tools\claude_bridge_UZDXREMA\`: he starts it with `START_CLAUDE_BRIDGE.cmd`. Put a text file in `requests\` (`<id>.req`: line 1 the action, usually `python`; then the script's full path; then its arguments, one a line, LF ends);
the answer comes as `responses\<id>.out`, last line `EXIT=`. One at a time. Scripts must lie under `E:\DOOMWork`. Our folder: `work\structlane\`; use your own ids, `rb001` on. Files get there with the device tools, 25 MB each; RSQTEST and his rotation are read-only to those tools, so **delivery runs through the bridge**.

| Script (`tools/costrig/pc/`, and in `work\structlane\`) | |
|---|---|
| `sl_batch.py <jobs.json>` | several launches from one request: `[["tag","time","<build folder>","all"], ...]`. Waits for a running game to end, up to 10 minutes, and says what else uses the card |
| `sl_job.py` | one launch: hidden, silent, a copy of his settings. Scripts: `load`, `all`, `fight`, `gpu`, `feat`, `still` |
| `sl_make.py <overlay.zip> <build> [desktop]` | builds packs from his own packs and your changed files; `desktop` puts them in RSQTEST with `RSQTEST_README.txt` |
| `sl_deep.py`, `sl_samp.py` | the call tree: where the processor's time goes |
| `sl_stop.py` | ends your own batch, nothing else |

- **Until 15:24 today `sl_job.py` named the old Brutal Doom VR (3.0.6.6). When he removed that file, a run went without Brutal Doom VR and nobody was told**: the engine skips a missing file. The script now takes the newest one, prints which, and stops if any file
  is missing. **Read that line in every result.** The frame times of today's morning were taken with 3.0.6.6 and the older Environment; do not compare across.
- `work\structlane\keep\` has his original Glow In The Dark and Tier Lights packs; `rotation_text.zip` the scripts of all his original packs; `newJ`, `newE`, `newV` the builds. `newU` is stale: do not deliver it.
- With SteamVR or Virtual Desktop open, frame times mean nothing. Load times and errors still do.

## 8. Delivering

1. `build.sh` / `mkfield.sh` / `mkbd.py` into a fresh folder. `packdiff.py` against what was delivered last: **only what you meant to change.**
2. `cyc.sh`, `alone.sh`.
3. `PREV=<last build> ./mkov.sh <folder> <zip>`, the zip and a new `RSQTEST_README.txt` to `work\structlane\`, then `sl_make.py <zip> <build> desktop`.
4. Fetch one delivered pack back and compare it with yours. Start it once on his PC (`load`), and read the Brutal Doom VR line.
5. Tell him in a few plain lines what is new, what he should look at, what was not tested. He copies RSQTEST over his rotation himself.

One folder, **one copy of each file** ("i only need one of each file not two of each"). Keep the packs you replace in `work\structlane\before_<piece>`.

## 9. What went wrong before, so that it need not again

- **The best gain broke the game in the headset.** The two fast settings (`gl_pipeline_depth` 2, `r_ticstability` false) took 17 ms to 11 on the PC, were never worn, and were recommended. The menus froze: in VR they are a SteamVR overlay, and nothing finishes its picture.
  *A number from the PC is not a test of VR.*
- **The way round made him sick.** Cinema Mode off lets the menus move, but hangs them and the world on his head: "instant motion sickness". Cinema Mode stays on **Stationary**. Ideas not tried are in `STRUCTURE_LANE_HANDOFF_2026-12-21.md`, section 0. Not your job unless he asks.
- Costs reported from single launches, and taken back. Texture reads counted and savings announced; the frame did not follow.
- Two lanes built the same three packs on the same day.
- A converter turned menu labels into names and could have changed their capitals. Look at every line a tool changes.
- A one-time settings step overruled a default for every new player (Wireframe World). Test with an **empty** settings file as well as his.
- The run without Brutal Doom VR (section 7).

## 10. Rules

- **QuestZDoom is not changed**: "we cannot change QZD. hard line." Findings for the engine go into the REMA list (structure lane handoff, section 6); the series releases there at 3.0.
- **Nothing is ever written into `__CurrentRotationDONOTDELETE`.**
- No mod requires another; shared code is stamped into each. Read `WHO_OWNS_WHAT.md` before adding anything. No new mods.
- Settings, services, tokens, class names other mods look for, and network events keep their names.
- **A change he could see is shown first, before and after, and ships as an option with today's look as the default.** No darkness that takes light from the player in a boss fight. His skies are only recolored.
- Generated files are never edited by hand.
- Never load `RSQ_Controls.pk3` on a test rig. Do not rerun `tools/howtoplay/gen_howtoplay.py` over Controls: `howto.zs` has hand edits its template lacks.
- Tests are silent, hidden, in batches, and not while he plays. Stop only what you started.
- **Commit and push only when he asks.** Delete nothing on his PC without a clear yes.
- **No helper agents or background workers without asking him first**: how many, for what, roughly how much usage.
- PCVR only. American spelling in everything a player reads. New features default on; shadows are the exception.
- He is not a programmer. Plain words, what it means for his game first, short, one question at a time, at the end. If time runs out he wants working code, not a plan.

## 11. The prompt

> You are the rebuild lane for my RSQ mods (QuestZDoom 17.3, PC VR). In `presidentkoopa/RSQ_UBQSeries`, check out the branch `structure-lane` and read `design/REBUILD_HANDOFF.md` whole, then `design/ENGINE_COST_RULEBOOK.md`, section 0 of
> `design/STRUCTURE_LANE_HANDOFF_2026-12-21.md`, `WHO_OWNS_WHAT.md`, and `design/codereads/<Mod>.md` for each mod before you touch it. Take the work order in section 4 in its order: baseline, clean-up, the gray voxel question, Tactical Rig, the lighting, Miniboss, Melee with
> Distance Grab. The code reads are done; you build. Before you delete or change anything, tell me in a few plain lines what you will do first and what I will notice, and ask me the one question in section 5. After each piece, stop and let me play it in the headset. Every feature, every
> setting and the look stay as they are. No engine changes. Deliver to `Desktop\RSQTEST`, one copy of each file. Never write into my rotation folder. Commit and push only when I ask. No helper agents without asking me.