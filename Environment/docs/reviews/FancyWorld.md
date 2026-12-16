# FancyWorld v2 (+ the 30th-anniversary palette pack): review for the RSQ series on QuestZDoom 17.3

Mods reviewed (read only, never run from their folders):
`/home/claude/mods/Environmental_FancyWorldv2` and `/home/claude/mods/Environmental_aVanillaPalleteSwap_30yGZpal`.

A working rewrite (RSEnv FancyWorld v3) and the fixed palette pass are in **`/home/claude/reviews/FancyWorld_v3/`**. Both
were compiled and run on the owner's QZD 17.3 Linux rig (`repo/tools/rig/bin`, copied to /tmp so its ini was not touched).

## TL;DR

| # | Finding | Kind | Impact | Gain of the fix |
|---|---|---|---|---|
| 1 | **The palette pack kills QZD on its first 3D frame.** Its shader is not GLSL ES; the Quest build compiles mod post-process shaders as `#version 310 es` and a compile error is `I_FatalError` | bug | **Crash** (measured on the rig: `DIED WITH FATAL ERROR: Compile Shader 'Shaders/ThirtyYearShader.fp'`) | The fixed shader runs; off by default, 0 cost when off |
| 2 | **One actor per texture spot and per 128-unit liquid cell, for the whole map.** Freedoom 2: median ~310 FancyWorld actors a map, 1,903 on MAP20 (measured), median ~206 looping-sound emitters, up to ~1,870 | optimization | M-L per tic and on the sound list | v3: **8 pooled voices**, no other actors |
| 3 | **Map-load scan is a 507 x 507 grid over the whole +-32k square plus 504 string texture lookups per line.** Measured 194-681 ms on the x86 rig (fit: ~110 ms fixed + 0.08 ms per line); about 1 million `CheckForTexture` calls on a median map, 3.7 million on the biggest. `CountProximity` (the owner's suspect) is real but secondary | optimization | L at every map start (several times longer on Quest) | v3 builds the same map in **1.1-4.9 ms** |
| 4 | **Lava and nukage bubble actors run everywhere, always** (their 2048 range check is a no-op), and three liquid loops never stop (`CHAN_AUTO` started, `CHAN_BODY` stopped) | bug | MAP29: **223 one-shot sound starts a second** map-wide (measured), ~140 bubble sprites alive | v3: pops only near players, ~6 a second, particles |
| 5 | Door sounds by texture (the owner's idea) **works on stock QZD 17.3**: `Sector.SeqName` is writable and every door reads it | feature | S, once per map | Implemented (`doors.zs`, `SNDSEQ.rsenv`), 3-35 door sectors per Freedoom map |

Everything below says where each number comes from: **measured** (the QZD 17.3 rig, x86, software GL, `-nosound` unless
said), **sim** (a Python replay of FancyWorld's spawn rules over Freedoom 2's 32 maps and "The Way id Did: Doom II"'s 33,
matching the rig's actor counts to within 1%), or **code** (engine source at tag `qzd17.3`, fetched from
github.com/emawind84/gzdoom, and the survey).

---

## 1. What the mods do

**FancyWorld v2.** One map `EventHandler` (`zscript.txt:7-363`) spawns invisible probe actors at map load: one per 128-unit
grid point inside the map, one per 256-unit grid point for ceilings, one per sector centre, and one per line side and part
whose texture is in hard-coded lists (waterfalls, lava falls, computer panels, light strips, sky, ceiling lights, liquids,
teleporter pads). On their first tic the probes look up their floor or ceiling flat against more hard-coded lists and spawn
"core" actors that loop an ambient sound while a player is within 2048 units, plus visible bubble actors (`NUBL`/`LABL`
sprites with splash sounds and `LavaSmoke`) on nukage and lava. Wall actors loop their sound from spawn for the rest of the
map, after a `CountProximity` 16-unit check deletes same-class duplicates. Sounds are short OGG loops and one-shots
(`sndinfo.world`).

**30y palette pack.** One GLDEFS `HardwareShader PostProcess scene` (`GLDefs.txt`), always enabled, that maps the whole
3D view through a lookup table (`Textures/30yLUT.png`, 130 x 4225) to give the hardware renderer the Doom II
30th-anniversary palette's look.

## 2. How it was checked

- **Engine source** for every path below: `p_things.cpp`, `s_sound.cpp`, `s_doomsound.cpp`, `s_sndseq.cpp`, `a_doors.cpp`,
  `g_level.cpp`, `hw_postprocess.cpp`, `gl_shaderprogram.cpp`, `gles_shaderprogram.cpp`, `gldefs.cpp`, `p_mobj.cpp`,
  `maploader.cpp`, `p_saveg.cpp` at tag `qzd17.3`; ZScript APIs grepped in `/home/claude/qzdgz/wadsrc/static/zscript`.
- **The rig** (QZD 17.3, `-iwad freedoom2.wad`): a probe pk3 timed `WorldLoaded` to the first `WorldTick` and counted actors;
  `profilethinkers` timed actor ticks; the rig's `QZ_SNDLOG` patch counted sound starts. Logs: `/tmp/rsenv_tools/runs/`.
- **The sim**: `/tmp/rsenv_tools/fwsim.py` (reads WAD lumps as data, walks the BSP like `R_PointInSubsector`,
  replays FancyWorld's grid, stale-z test, texture lists and dedupe rules). Outputs `sim_fd2.txt`, `sim_doom2.txt`.
- **Shaders**: glslang 15.1 (`-S frag`, ES 3.00 and 3.10, wrapped exactly as `PatchShader` wraps them) and the rig.

Rig numbers are x86 desktop CPU. The Quest's interpreter runs the same script several times slower (25_QUEST_COST §1
fact 6: no JIT), so read every millisecond below as a lower bound for the headset.

---

## 3. Findings: optimization (worst first)

### O1. One actor per texture spot and per liquid cell (High)

`zscript.txt:34-59` makes a probe per 128-unit cell; each liquid probe spawns a core (`zscript.txt:396-497`), with no
dedupe for water, slime, blood, hot sludge and XWATER (only nukage and lava cores check 256 units, `:398`, `:455`). Walls
get one actor per textured line (`:130-359`). Every one of them lives all map.

| Map set (sim, verified on the rig) | FancyWorld actors alive | looping-sound emitters | bubble/splash tickers | wall loops (always on) |
|---|---|---|---|---|
| Freedoom 2, 32 maps | median 310, max 1,919 (MAP20) | median 206, max 1,873 | median 19, max 780 (MAP29) | median ~74, max 315 (MAP23) |
| The Way id Did: Doom II, 33 maps | median 272, max 2,101 (MAP12) | median 156, max 2,027 | median 25, max 972 (MAP22) | — |
| **Rig, measured** | MAP20 **1,903** (2,220 actors total vs 316 without FancyWorld), MAP29 1,420, MAP12 349, MAP01 175 | | | |

Cost: every actor ticks every tic (25_QUEST_COST §4.1, "Idle actor": a VM call to the native `Tick`, plus the two extra
all-actor walks). Measured with `profilethinkers` on MAP20: **~0.27 ms a tic** of FancyWorld actor ticks on x86; they also
enlarge every `ThinkerIterator` the series runs (25 §4.1: one class test per thinker, whatever class you ask for) and every
save (O6). The sound side is O3.

**Fix: no actor per spot.** v3 (section 5) keeps the spots as data (emitters: kind, position, sector box) and gives the
nearest 8 a pooled voice actor. Measured on the rig, same maps: **8 actors** (MAP20: 324 total vs 316 baseline), handler
cost **0.017-0.033 ms a tic** including the pops.

### O2. The map-load scan (High: every map start)

What runs, by code:

| Step | Where | Work |
|---|---|---|
| Floor grid | `zscript.txt:34-59` | 507 x 507 = 257,049 iterations over the whole +-32,448 square, **whatever the map's size**; each does `Sector.pointInSector` + `ZAtPoint` and `level.IsPointInMap` (a second BSP descent and a seg walk, `g_level.cpp:2440-2465`) |
| Ceiling grid | `:63-88` | 254 x 254 = 64,516 more |
| Sector centres | `:23-30` | one probe actor per sector |
| Walls | `:92-362` | per line x 2 sides: rebuilds 13 string arrays (84 strings), then **84 names x 3 parts = 252 `TexMan.CheckForTexture` string lookups per side**, 504 per line |
| First tic | `zscript.txt:383-498`, `:524-544`, `:570-592` | each floor probe does 40 more `CheckForTexture`, each ceiling probe 11, each sector probe 10; nukage and lava probes call `CountProximity` |
| Wall actors, tics 2-9 | `fancy_walls.zsc:58-66` etc. | one `CountProximity` each |

Measured on the rig (`WorldLoaded` to the first tic, minus the same map without FancyWorld):

| Map | lines | FancyWorld `WorldLoaded`, x86 | v3 build, x86 |
|---|---|---|---|
| Freedoom 2 MAP01 | 1,274 | 225 ms | 1.3 ms |
| MAP29 | 1,085 | 194 ms | 1.1 ms |
| MAP20 | 3,060 | 374 ms | 2.4 ms |
| MAP12 | 7,245 | 681 ms | 4.9 ms |

A straight-line fit through those four is ~110 ms fixed (the grid, the same on every map) + ~0.08 ms per line (the 504
string lookups). The sim counts `CheckForTexture` calls at **~1.0 million on a median Freedoom 2 map, 3.7 million on MAP12**.

**About `CountProximity`** (todo.txt's suspect): it walks every actor in the level each call, not just nearby ones
(`p_things.cpp:577-640`: `GetThinkerIterator<AActor>()` over everything, no early out; 25_QUEST_COST §4.1). So it is
O(calls x all actors): median 153 calls, max 1,009 (sim), each over ~300-2,200 actors (more while the probes are still
alive). That is up to ~2 million class tests on lava-heavy maps: real, but smaller than the two items above. And it barely
culls: 16 units with `CPXF_NOZ` only merges the two sides / three parts of the **same** line; a 12-line waterfall keeps 12
actors (sim: 606 wall actors spawned, 368 kept on The Way MAP33).

**Fix** (all in v3 `handler.zs` `Build()`, `BuildKinds()`):
1. Texture names become data (`table.zs`, one row per kind; adding a texture is adding a word). They are resolved **once
   per map** into a `Map<int, int>` keyed by `int(TextureID)` (the same cast GlowInTheDark ships,
   `GlowInTheDark/zscript/rsqgd/handler.zs:285`): ~120 lookups per map in total, then one map lookup per wall part.
2. No grid: floors and ceilings are read **per sector** (one emitter per sector and plane, with its bounding box).
3. Wall hits merge per (kind, 384-unit cell) into one emitter at the length-weighted centre: the spatial hash replaces
   `CountProximity`, O(1) per hit.

```zscript
// handler.zs Build(): the whole wall pass
int k = kindOf.GetIfExists(int(tex));
if (k <= 0 || !(RSEnv_Table.SURF[k] & RSEnv_Table.S_WALL)) continue;
int key = (k << 24) ^ ((int(floor(mid.x / RSE_MERGE)) & 0xFFF) << 12) ^ (int(floor(mid.y / RSE_MERGE)) & 0xFFF);
int e = merge.GetIfExists(key) - 1;
if (e < 0) { e = AddEmitter(k, -1, 0, 0, sd.sector.floorplane.ZAtPoint(mid) + 32.0, 0); merge.Insert(key, e + 1); }
emX[e] += mid.x * len; emY[e] += mid.y * len; emW[e] += len;
```

Result: 112-250 emitters per Freedoom map (measured), built in 1.1-4.9 ms.

### O3. Sound channels: hundreds of permanent loops on a 128-source device (High)

- Wall actors start their loop at spawn with no range check and never stop (`fancy_walls.zsc:65-66` and the same two lines in
  every wall class, `APLS A -1`): every
  textured wall holds a logical channel for the whole map (Freedoom median ~74, max 315).
- Liquid, sky, ceiling-light and teleporter cores start a loop whenever a player is within 2048, and three of them never
  stop it again (B2).
- QZD gives sound **128 OpenAL sources** by default (18_SOUND_MUSIC §7.5). Loops beyond that, or blocked by the default
  `$limit` (2 copies within 256 units, §1 fact 2), are kept as evicted placeholders, and **every update every evicted
  channel is retried** (`s_sound.cpp:1279-1283` restores every time; `RestartChannel` runs a `CheckSoundLimit` walk over
  the whole channel list per evicted loop, `s_sound.cpp:686`, `:826-855`): O(evicted x channels) native work a tic.
- A new world sound only takes a source from a **farther** victim (18 §7.5). Quiet hums near the player therefore beat a
  BD22 monster's sight or attack sound a little farther off once the sources are full.
- Lava bubbles add one-shots map-wide (B3): measured **223 `world/lava` starts a second** on MAP29 (rig, `QZ_SNDLOG`).

**Fix:** v3 plays at most 8 loops (2 per kind) on pooled voices, nearest first, chosen every 8 tics from a 1024-unit
spatial hash around each player, with 20-tic fades so a handover never clicks. A plane's voice sits on the sector's edge
nearest the player, or under him inside it: the area-sound behaviour of sector sounds (`s_doomsound.cpp:939-962`), but on
an actor, so its pitch can follow RSQ SlowMo (sector sequences have no pitch control).

### O4. Bubble sprites and LavaSmoke actors everywhere (Med)

Every nukage and lava cell has a ticker that shows a 5-frame bubble about every 114 tics (B3 explains why the range check
does not hold them). MAP29: 779 tickers → ~140 bubble sprites alive at any moment, each a draw call per eye when in view
and within 2000 units (25_QUEST_COST §4.3: every sprite is its own draw, in the sorted translucent list), plus ~15
`LavaSmoke` actors alive (measured). `FancySectorNukage` even lacks `RenderStyle "None"` (`fancy_floors.zsc:32-46`, harmless
since its idle frames are `TNT1`).

**Fix:** v3 pops: textured particles (no actors, no script per pop), spawned only in liquid sectors within 900 units of a
player, `rsenv_pops` per second (default 6), 10-tic life → about 2 alive, 2 draws per eye. Art per STYLE.md (section 6).

### O5. Sound files (Med: RAM and first-play hitches)

| | |
|---|---|
| Files | 73 sounds, 3.0 MB on disk: 70 OGG Vorbis (22.05 / 44.1 kHz), 2 IMA-ADPCM WAV (`faces1/2`, 11 kHz, 61 / 43 KB: not oversized), 1 PCM WAV (`wrldtest`, unused). No MP3 |
| Decoded | sounds are held as decoded PCM (18 §14); all of FancyWorld's, mono at native rate: **~26 MB**. `lvaflow1-4` are 17-19 s each: **~6.3 MB** for one ambience |
| Stereo, used positionally | `fsky1-3`, `acidlop1-3`, `fireblu1-3`, `bfall1-2` (44.1 kHz stereo). Quest mixes every effect to mono at load (18 §7.4), so there it only wastes decode; on PC builds a stereo source is not positioned by OpenAL. Convert to mono |
| Never used | `floors/acidloop.ogg` (SNDINFO maps `acidlop1-3`), `wrldtest.wav` (its actor is commented out) |
| Not precached | every sound is only named in `A_PlaySound` strings, so each loads on first play **on the game thread**, and unmarked sounds are unloaded at every level start (18 §13): a decode hitch the first time each plays in each map |
| Duplicates | none: no byte-identical (md5) or content-identical (decoded fingerprint) file with any other environmental mod in `/home/claude/mods` |

**Fix:** trim the long beds to 4-6 s mono at 22.05 kHz (a 6 s mono 22 kHz loop is ~260 KB decoded vs ~1.6 MB), convert the
stereo ones to mono, drop the two unused files. v3's `SNDINFO.rsenv` already fixes the names.

### O6. Saves (Low-Med)

Every FancyWorld actor and every playing loop is written to each save and restored as an evicted channel on load (23_SAVEGAMES
§12; 18 §13). On MAP20 that is ~1,900 actors per save. v3 saves 8 voices and a few arrays.

---

## 4. Findings: bugs (worst first)

### B1. Palette pack: fatal error on Quest (High: crash)

`Shaders/ThirtyYearShader.fp:4-16` uses desktop-only GLSL: `const` locals set from runtime values, `clamp(vec3, 0, 1)` with
int literals, `uint * 65` (int), `mod(x, 1)`. QZD compiles mod post-process shaders as `#version 310 es` on backend 0
(`gl_shaderprogram.cpp:269-270`, under `__MOBILE__`) and `300 es` on backend 2 (`gles_shaderprogram.cpp:245`); GLSL ES
has no implicit conversions; a failed compile is `I_FatalError` (`gl_shaderprogram.cpp:120-123`). The pass is `Enabled`
in GLDEFS and `gl_custompost` is on by default (`hw_postprocess.cpp:903`), so it compiles on the first rendered 3D frame.

Proof: glslang rejects it as ES 3.00 and 3.10 (and as desktop 330), accepts it only as desktop 4.20, which is what PC GZDoom
picks on a GL 4.2 driver (`gl_shaderprogram.cpp:267`), hence it "works" on a PC. The QZD 17.3 rig (GLES path):

```
MAP01 - Hydroelectric Plant
**** DIED WITH FATAL ERROR:
Compile Shader 'Shaders/ThirtyYearShader.fp':
0:4(18): error: no matching function for call to `clamp(vec3, int, int)'
```

If this pack has been in the Quest load order without a crash, the driver accepted it or `gl_custompost` is off on that
headset; in the second case RSQ SlowMo's Colour Drain (the same kind of pass) never shows either. **Fix:** section 7's
shader (ES-safe, verified on glslang ES 3.00/3.10 and on the rig).

### B2. Three liquid loops never stop (Med)

`FancySectorSlimeCore`, `FancySectorLavaCore`, `FancySectorXWaterCore` start their loop on `CHAN_AUTO`
(`fancy_floors.zsc:131`, `:162`, `:270`) but stop `CHAN_BODY` (`:135`, `:166`, `:274`). An actor's `CHAN_AUTO` sound is
filed under entity channel 0 (`s_sound.cpp:537-542`) and `A_StopSound(CHAN_BODY)` only stops channel 4
(`s_sound.cpp:909-923`). The `NOSTOP` test of `A_PlaySound`'s loop form checks channel 0 as "any" (`s_doomsound.cpp:633-638`,
`s_sound.cpp:1157`), so they do not stack; they simply never go silent once a player came within 2048 (on MAP20: 1,319
slime cores). Patch for v2, if it is kept:

```zscript
TNT1 A 0 A_StartSound("world/gooflow", CHAN_BODY, CHANF_LOOPING | CHANF_NOSTOP);   // and the same for lavaflow / xwater
```

### B3. The bubble tickers' range check does nothing (Med)

`FancySectorLava` (`fancy_floors.zsc:186-206`) and `FancySectorNukage` (`:48-76`): their `Waiter` ends in `goto Idle`
(`:194`, `:55`). Out of range they wait 72 tics and then enter `Idle`; in range they go to `Idle` (25%) or wait 72 tics (75%)
and then enter `Idle`. Both paths reach `Idle`, which bubbles, plays a sound and (lava) spawns `LavaSmoke`, and only returns to
the range check after a bubble. So every lava and nukage ticker on the map runs always (measured: 223 lava sound starts a
second on MAP29). `FancySectorHotCore` gets it right (`Waiter` → `goto Spawn`, `:234`). Patch: `goto Spawn` at `:194` and
`:55`. v3 has no tickers.

### B4. Stale height in the grid test drops 15-20% of the probes (Med)

`zscript.txt:48-54` (and `:77-83`): `spam3` (the point tested by `IsPointInMap`) is written **after** `spamx += 128`
with the floor height of the **previous** point, and the row reset never refreshes it. `IsPointInMap` rejects a z below the
floor (`g_level.cpp:2461-2462`), so every cell that steps up from its left neighbour is lost (sim: median 81 of 465 probes
per Freedoom map, 239 on MAP28). Liquids, sky and lights just past a step are silent. Patch: test the point you just
measured: `if (level.IsPointInLevel((spamx, spamy, spamz)))`. v3 has no grid.

### B5. Bloodfalls are silent (Low-Med)

`sndinfo.world:97-98` maps `world/bloodfall1/2` to lumps `bldfall1/2`; the files are `sounds/walls/bfall1.ogg` and
`bfall2.ogg`. Patch: `world/bloodfall1 bfall1`, `world/bloodfall2 bfall2` (done in `SNDINFO.rsenv`).

### B6. Mid-texture sound height is wrong (Low)

`zscript.txt:135`, `:151`, `:167`, ... `spamc - (spamf * 0.5)` is not the middle of the wall: floor 512 / ceiling 640 gives
384 (under the floor). Should be `(spamc + spamf) * 0.5`. Also `:77`: ceiling probes use the floor plane, so sky wind and
ceiling-light buzz come from the floor (harmless in practice: the listener is at the feet, 18 §8).

### B7. Hub re-entry spawns a second set (Low)

`WorldLoaded` (`zscript.txt:11-17`) has no `e.IsReopen` test; per-map handlers get `WorldLoaded` again on hub re-entry over
the restored actors (15_EVENTS §WorldLoaded table). Save loads are fine: map handlers do not get `WorldLoaded` on a load
(same table; `events.cpp:662`). v3: `if (e.IsReopen && built) return;`.

### B8. Small ones (Low)

- Gargoyle fountains play the slime-drip loop (`fancy_walls.zsc:240`, copy-paste).
- `sprites/actors/LVASG0-K0.png` replace the engine's own `LavaSmoke` frames (`zscript/actors/shared/splashes.zs:72-88`) for
  every mod: every lava splash in the game, Terrain's included, wears FancyWorld's art.
- `A_PlaySound` is deprecated since 4.3 (`actor.zs:1198`); v3 uses `A_StartSound`.
- `FancySectorNukage` has `+VULNERABLE` (`fancy_floors.zsc:41`), meaningless on a `+NOINTERACTION` actor.

---

## 5. The rewrite: RSEnv FancyWorld v3 (in `/home/claude/reviews/FancyWorld_v3/`)

A rewrite beats patching: every cost above comes from "one actor per spot", which no patch removes.

```
RSEnv_Handler (one per-map EventHandler)
 WorldLoaded   BuildKinds()   ~120 CheckForTexture: table.zs names -> Map<int(TextureID), kind>
               Build()        lines: 1 map lookup per part, merged per (kind, 384 cell) -> wall emitters
                              sectors: floor / ceiling (sky = skyflatnum) -> plane emitters with boxes
               RSEnv_Doors    door sectors -> SeqName by door texture (section 6)
 WorldTick     every 8 tics   Rank(): 1024-unit spatial hash, 3x3 cells round each player -> nearest emitters
                              Assign(): nearest 8 (2 per kind) keep / get a pooled RSEnv_Voice; Place() on the
                              sector edge nearest the player; pitch from RSQ SlowMo "scale"
               every 35 tics  RSQ Miniboss "bossfight" -> duck to 45%
               every tic      Fade() 8 voices; Pops(): textured particles in liquid sectors within 900 units
RSEnv_Voice    +NOINTERACTION +NOBLOCKMAP +NOSECTOR, TNT1 A -1: never ticks a state, nothing iterates it
```

Files: `zscript.txt`, `zscript/rsenv/{table,handler,doors,palette,rsmenu}.zs`, `MAPINFO/CVARINFO/MENUDEF/SNDINFO/SNDSEQ/
ANIMDEFS/GLDEFS.rsenv`, `textures/rsenv/RSEP*.png` (pop art), `graphics/rsenv/RSENVLUT.png`, `shaders/rsenv/rsenv_palette.fp`,
`tools/make_art.py`, `tools/make_lut.py`. To build: copy v2's `sounds/` folder in (SNDINFO maps the same lump names), and
add `gen RSENV FancyWorld/zscript/rsenv/rsmenu.zs` to `tools/rsmenu/gen_rsmenu.sh` (the copy here was stamped from the
template with `@P@ = RSENV`; the menu sits under **Radiant Silvergun Options > RSEnv FancyWorld**).

Measured on the rig, Freedoom 2 (x86):

| | v2 | v3 |
|---|---|---|
| Map-start script (MAP01 / 29 / 20 / 12) | 225 / 194 / 374 / 681 ms | 1.3 / 1.1 / 2.4 / 4.9 ms |
| FancyWorld actors (MAP20) | 1,903 | 8 |
| Per-tic script (MAP20 / MAP29 / MAP12) | ~0.27 ms actor ticks (MAP20) + the sound list | 0.026 / 0.028 / 0.033 ms (handler, pops included) |
| Loops alive | hundreds to ~1,900 | at most 8 |
| Bubble sprites / smoke actors | ~140 / ~15 (MAP29) | ~2 particles |
| Compile | — | clean, no warnings |

Patterns copied from the series: the emitter-registry-plus-budget idea is the same one RSQ Optimization uses for BD
decorations (`Gore/zscript/rsqgo/fx_decor.zs`, emitters walked a few a tic); services are found by name only.

---

## 6. The owner's ideas and v3 expansion

### 6.1 Door sounds by texture (todo item 3): doable, implemented

Verified on QZD 17.3:
- `Sector.seqType` (int16) and `Sector.SeqName` (Name) are writable play fields (`mapdata.zs:361`, `:364`); sector sound
  sequences are also scriptable (`Sector.StartSoundSequence/ID`, `CheckSoundSequence`, `StopSoundSequence`, `mapdata.zs:598-601`;
  actor versions `actor.zs:812-814`; `SeqNode` in `sounddata.zs`).
- `DDoor::DoorSound` (`a_doors.cpp:247-341`) uses `seqType` if >= 0, else **`SeqName` if set**, else `"DoorNormal"`. Doom-format
  maps load with `seqType -1`, `SeqName None` (`maploader.cpp:1078-1110`). The engine already does this for Strife, choosing
  `DoorSmallWood`/`DoorLargeMetal`/`DoorStone` from the door's front top texture (`a_doors.cpp:294-335`).
- Modes: 0 open, 1 close, 2 open fast, 3 close fast (`a_doors.cpp:251-264`), picked by a SNDSEQ `[ ]` selector
  (`s_sndseq.cpp:634-658`, `:1315-1326`). Both fields are saved (`p_saveg.cpp:294-295`).

`doors.zs` (`RSEnv_Doors.Assign`, run once in `WorldLoaded`): every line with a door special (10, 11, 12, 13, 105, 106, 202,
249: `actionspecials.h`) finds its sectors (tag 0: the back sector; else `level.CreateSectorTagIterator`), votes over the
outer top textures of the sector's two-sided lines, and writes `SeqName` = `RSEnv_DoorWood` / `Stone` / `Heavy`. A sector the
map already gave a sequence is left alone. Measured: 3 (MAP01), 9 (MAP20), 13 (MAP29), 35 (MAP12) door sectors classified.

```
// SNDSEQ.rsenv (excerpt)
:RSEnv_DoorWoodOpen
	play		rsenv/door/woodopen
	nostopcutoff
end
[RSEnv_DoorWood
	0		RSEnv_DoorWoodOpen
	1		RSEnv_DoorWoodClose
	2		DoorOpenBlazing
	3		DoorCloseBlazing
]
```

Sounds: placeholders in `SNDINFO.rsenv` alias Doom's door sounds at material pitches (`$pitchset`, which works without
`snd_pitched`, 18 §4.4). Each alias needs a `$limit` line after it, or the engine takes the target's pitch too
(`s_sound.cpp:443-462`: an alias stores limit -1). Real wood / stone recordings drop in by name. Caveats: `SeqName` belongs to
the sector, so a floor or lift moving in a door sector plays the door's mode-0 sound (`a_floor.cpp:56-66`,
`a_plats.cpp:87-97`); the material list (`MatOf`) is a starting point to tune by ear.

**RSQ Melee's door lift** plays `doors/dr1_open`/`dr2_open` for every door (`Melee/zscript/rsqml/door.zs:782`). v3 answers
`RSEnv_Service.GetString("door.sound", "open"|"close", sectorIndex)` so Melee can play the same material (a 3-line change in
`Voice()` there).

### 6.2 Expansion, judged (cheap on Quest, arcade, STYLE.md)

| Idea | Verdict | Why / how |
|---|---|---|
| **Living liquids (pops)** | **Built** | Particles with ANIMDEFS pixel animations (`SPF_LOCAL_ANIM`, 17_PARTICLES_FX §3.3), 5 drawings x 2 tics, no alpha fade, additive and fullbright only for lava/hot (STYLE rules 5, 6, 8). Art: FancyWorld's own 8-px bubble frames moved onto the series ramps with `pixelize.recolor` (fire, acid, blood, dust, ice) by `tools/make_art.py`, padded to 8x8 so the square particle keeps square pixels. Client RNG (`crandom`) so pops never touch the playsim |
| **SlowMo** | **Built** | Voices pitch to 0.55-1.0 from `RSQSM_Service "scale"` (the request every series clock already asks first); pops thin by scale². One `GetInt` per 8 tics |
| **Boss fight** | **Built** | `RSQMB_Service "bossfight"` (no object) ducks the ambience to 45% so the fight reads; one ask per 35 tics |
| **Tie into Glow In The Dark, don't duplicate it** | **Do next** | GITD already classifies liquids better (list + name heuristics + TERRAIN, `rsqgd/liquid.zs:53-105`) and makes them glow and breathe; FancyWorld should be its sound and motion. Add one request to `RSQGD_Service`: `if (request ~== "liquid.kind") return RSQGD_Liquid.ClassOf(h.liq0[intArg]);` and let v3 use it when GITD answers: pops then cover megawad liquids GITD finds, and one white-ramp art set tinted by `RSQGD_Liquid.Colour(kind)` (a textured particle takes `color1` as a tint, 17 §3.3) keeps the liquid's colour = the glow's colour (colour-as-meaning) |
| **Drips** under `SLADRIP`/`GSTFONT`/slimefall walls | Do | One falling particle every 1-3 s per wall emitter within 512 units, its splash pop queued in the handler for the computed landing tic (particles have no callbacks). A few particles a second |
| **Sparks from tech panels** (`COMPSTA`, tech walls) | Do, rare | A 3-6 particle burst (lightning ramp, additive) every 4-10 s per emitter within 512, plus `rsenv/static`. During a Bossfight x3 rate ("the base is failing"). Ask GITD `event.flare` on that sector for the light (no dynamic light, which is off by default and per-eye costly, 25 §4.5), rate-limited to one per 3 s |
| World Tier → density | Maybe | Pops and sparks x (1 + 0.25 x (tier - 1)). Never recolour liquids by tier: colour already means "what this liquid is" |
| Exit-sign chirp near exit lines | Maybe | Arcade wayfinding: a quiet chirp from an `EXIT*` wall emitter when a player is within 384 |
| Dynamic lights on light textures, per-spot visual actors, decals | No | All per-eye or per-actor costs the series avoids; GITD's fake lights already exist |
| Situational full-screen grades (low health, boss, tier) | No | See 7.3 |

---

## 7. The palette

### 7.1 Audit

| Question | Answer |
|---|---|
| Compiles on QZD 17.3 / GLES 3? | **No** (B1). Engine wrapping: `#version 310 es` (backend 0) / `300 es` (backend 2) + precision lines + a prolog with `InputTexture`, the declared textures, `TexCoord`, `FragColor` and a `Uniforms` block (`hw_postprocess.cpp:936-988`). `layout(binding)` on samplers is stripped for version < 420 (`gl_shaderprogram.cpp:297-301`). `uvec3` and `texelFetch` themselves are fine in ES 3.x; the implicit int/uint/float mixes and the `const` locals are not |
| Shows in the headset? | Yes once it compiles: `scene` runs inside each eye's loop (`hw_entrypoint.cpp:198`; 12_MODEL_LOOKS §12); `screen` never runs with two eyes. On backend 2 it is skipped if the GLSL level is 100 (`gles_postprocess.cpp:64-75`). HUD is unaffected (drawn after the scene; confirmed on the rig frames) |
| Cost | One extra full-screen pass **per eye** (25_QUEST_COST §4.3: M) whenever enabled, even at no visible effect, because `PPCustomShaders::Run` runs every enabled shader (`hw_postprocess.cpp:905-919`). Per pixel: one scene fetch + two **dependent** LUT fetches, from a 130 x 4225 RGBA8 texture (2.2 MB on the GPU, `hw_postprocess.cpp:1032-1047` builds it uncompressed) laid out so that a blue step jumps 65 rows: poor texture-cache locality. The original has no way to turn it off except `gl_custompost 0`, which also kills SlowMo's drain |
| LUT layout (decoded with `python3 -I`) | Two 65^3 tables side by side: x = red step (0-64), y = blue step x 65 + green step. 65 steps per channel, yes. The **left** table is the grade (174,501 distinct colours: a smooth grade, not a 256-colour quantizer; it darkens: grey 128 → 115, 64 → 53; green (0,255,0) → (48,218,41)). The **right** table is the same grade about one lattice step off (on the grey axis right(i) ≈ left(i+1) below mid, ≈ left(i-1) above) |
| Interpolation sound? | **No.** The shader rounds each channel to the nearest of 65 steps (`*64 + .5`, truncate) and blends the two tables by `fract` of the **largest** channel: one weight for all three axes, measured from the rounding point, so the result is a sawtooth across every cell edge. Against a true trilinear read of the left table (200,000 random colours): mean error 2.4/255, 95th percentile 9.5, max 121, which is the banding the pack's own readme admits |

### 7.2 The fix (written and verified): `shaders/rsenv/rsenv_palette.fp`, `GLDEFS.rsenv`, `zscript/rsenv/palette.zs`

- LUT shrunk to **33^3** (every second lattice point of the left table, `tools/make_lut.py`): 33 x 1089, **144 KB** on the GPU
  instead of 2.2 MB. Trilinear reconstruction of the full 65^3 table: mean 1.2/255, 95th pct 5.0.
- **Two fetches give full trilinear**: the engine samples mod textures with a linear filter (`hw_postprocess.cpp:1050`), so one
  `texture()` call blends red and green inside a blue slice (texel centres never cross a slice), and a `mix` by the blue
  fraction does the rest. Emulated in numpy against the 65^3 trilinear: mean 1.0/255, 95th pct 3.9 (old: 2.4 / 9.5).
- Strength bound to a cvar in GLDEFS (`Uniform float rsenvPalAmt = cvar rsenv_palette_amt`, `gldefs.cpp:1593-1730`): no
  script per frame. A **static** handler's `UiTick` only flips `PPShader.SetEnabled` when the switch changes (the pass list
  outlives levels, as SlowMo learned, `SlowMo/zscript/rsqsm/body.zs:193-198`), so **Off costs nothing**.
- Verified: glslang ES 3.00 and 3.10 OK; rig: compiles, grades (mean pixel change 9.5/255 at 0.75, 3.8 at 0.3), and the
  menu switch turns it on and off at runtime (frame dumps off → on → off).

```glsl
// shaders/rsenv/rsenv_palette.fp  (GLSL ES safe: float literals only, no implicit conversions, no const-from-runtime)
void main()
{
	vec4 src = texture(InputTexture, TexCoord);
	vec3 c = clamp(src.rgb, 0.0, 1.0) * 32.0;
	float b0 = floor(c.b);
	float b1 = min(b0 + 1.0, 32.0);
	float x = (c.r + 0.5) / 33.0;
	vec3 lo = texture(RSEnvLUT, vec2(x, (b0 * 33.0 + c.g + 0.5) / 1089.0)).rgb;
	vec3 hi = texture(RSEnvLUT, vec2(x, (b1 * 33.0 + c.g + 0.5) / 1089.0)).rgb;
	vec3 graded = mix(lo, hi, c.b - b0);
	FragColor = vec4(mix(src.rgb, graded, rsenvPalAmt), src.a);
}
```

```
// GLDEFS.rsenv  (Name must come before a cvar uniform, gldefs.cpp:1648-1649)
HardwareShader PostProcess scene
{
	Name "RSEnv_Palette"
	Shader "shaders/rsenv/rsenv_palette.fp" 330
	Texture RSEnvLUT "graphics/rsenv/RSENVLUT.png"
	Uniform float rsenvPalAmt = cvar rsenv_palette_amt
}
```

```zscript
// zscript/rsenv/palette.zs
class RSEnv_PaletteSwitch : StaticEventHandler
{
	private ui bool applied, on;
	private ui CVar cvOn, cvAmt;

	override void UiTick()
	{
		if (!cvOn) { cvOn = CVar.FindCVar('rsenv_palette'); cvAmt = CVar.FindCVar('rsenv_palette_amt'); }
		bool want = cvOn && cvOn.GetBool() && cvAmt && cvAmt.GetFloat() > 0.003;
		if (applied && want == on) return;
		applied = true;
		on = want;
		PPShader.SetEnabled("RSEnv_Palette", want);
	}
}
```

CVARINFO: `nosave bool rsenv_palette = false; nosave float rsenv_palette_amt = 0.75;` (local look only). Menu: "30th
Anniversary Palette" On/Off and "Palette Strength" (greyed while off).

### 7.3 Creative uses, ranked by value vs Quest cost

1. **The fixed grade as an option, off by default** (built). Value: the owner's 30th-anniversary look actually works in the
   headset; cost 0 off, one pass per eye on. Note it darkens (grey 128 → 115); with DarkDoomZ on, 0.5 may sit better.
2. **One pass for both looks** (next, needs SlowMo's consent). When the grade and SlowMo's Colour Drain are both on, the
   view pays two full-screen passes. The drain is 3 ALU ops (`SlowMo/models/rsqsm/rsqsm_drain.fp`): add a `rsenvDrain`
   uniform to this shader, have SlowMo ask `RSEnv_Service` and feed it instead of enabling its own pass when the grade is on.
3. **Use the LUT as a ramp source, not a pass** (zero runtime). Running STYLE.md's ramps through the grade gives "30th
   anniversary" versions of fire/acid/blood ramps for new effect art, so effects match the graded world. Small value: the
   effects are a few pixels and are graded anyway when the pass is on.
4. **"Palette only on FancyWorld's own sprites" by baking** (judged not worth it). Pops are 8 px; a grade on them is
   invisible, and baking cannot change the world, which is where the look lives.
5. **Situational palettes (SlowMo, Boss, low health, tier)** (rejected). A full-screen grade recolours everything in the 3D
   view, including tier colours, Miniboss colours and GITD's room colours: it fights colour-as-meaning exactly when the
   player needs it. The series already has cheaper, in-world tools: SlowMo DOWN greys sectors with `Sector.SetColor`
   desaturation (free, no pass, `SlowMo/zscript/rsqsm/downlook.zs:5-11`), GITD tints the map's glow (`event.tint`, no pass).
6. A hard 256-colour "software" mode would need the real 30th-anniversary PLAYPAL, which the pack does not contain (its
   LUT is a smooth grade), and posterised gradients shimmer between the two eyes.

---

## 8. Overlap and conflicts

| With | What | Advice |
|---|---|---|
| **RSQ Glow In The Dark** | Both keep a liquid list (GITD `rsqgd/liquid.zs` + `liquids.zs`, FancyWorld `zscript.txt:388-497`). GITD lights liquids and makes them breathe; FancyWorld sounds them. No field is written twice (FancyWorld writes nothing to sectors except v3's `SeqName`) | v3 should ask GITD (`liquid.kind`, one line in `RSQGD_Service`) and fall back to its own table. Spark flashes through `event.flare` |
| **DarkDoomZ (in GITD)** | The palette grade darkens shadows on top of DarkDoomZ's darkening | Lower `rsenv_palette_amt` when DarkDoomZ is on |
| **RSQ SlowMo** | Its Colour Drain is another `scene` pass; both on = two passes per eye | 7.3 item 2. v3 already reads `scale` |
| **RSQ Optimization (Gore)** | Gore plays BD's liquid splashes on bullet hits; FancyWorld's `LVAS` override changes the engine `LavaSmoke` frames any spawner uses (B8). Gore culls BD decoration FX by sight with an emitter registry, the pattern v3 follows | Drop the `LVAS` override in v3 (done: v3 ships none) |
| **RSQ Melee** | Door lift hard-codes `doors/dr1_open` | Ask `RSEnv_Service "door.sound"` (6.1) |
| **UA_UniversalAmbience** (same pack) | Loops `FWATER`, `NUKAGE`, `LAVA`, `F_SKY1` sounds per sector centre (`idleambiance_events.zs:89-166`, `:315-358`): the same surfaces FancyWorld loops. Both on = two beds on every liquid and sky (the UniversalAmbience review found no shared files, which is right; the overlap is functional) | Pick one owner for liquid/sky beds: v3's pooled voices, or UniversalAmbience with its liquid rows removed |
| **Universal Rain and Snow** | Detects sky ceilings too (`weather.zs:250`); FancyWorld's `fsky` wind plays under its rain | Fine; lower `rsenv/fsky` if rain is on |

---

## 9. Multiplayer and savegames

**v2.** Play code only; no `consoleplayer`, no cvars; randomness through `A_Jump`/`random` on the play RNG, the same on every
machine; `A_CheckRange` tests all players. Multiplayer-safe. Saves: the per-map handler does not get `WorldLoaded` on a load
(15_EVENTS), so loads add nothing; hub re-entry duplicates (B7). Every actor and loop goes into every save (O6).

**v3.**
- Voices are actors, so they are made only from synced data: players' positions, `maptime`, and answers of synced
  services (`scale`, `bossfight`). No `consoleplayer` anywhere in play code.
- Pops are particles (never game state) and use the client RNG (`crandom[RSEnvPop]`, `cfrandom`), so the local
  `rsenv_pops` cvar never desyncs the play RNG (22_NETPLAY_SYNC §3.5-3.6). Pitch and ducking only touch sound.
- The palette is `ui` scope and local (`nosave` cvars).
- Saved: emitters, 8 voices and their playing loops, sectors' `SeqName` (`p_saveg.cpp:294-295`). Transient and rebuilt
  after a load: the texture map, the spatial hash, the ranking, service handles. Hub re-entry keeps the saved emitters.

---

## 10. Files and tools

- Report: `/home/claude/reviews/FancyWorld.md`
- v3 source tree (compiled and run on the QZD 17.3 rig): `/home/claude/reviews/FancyWorld_v3/`
  (needs v2's `sounds/` copied in to build)
- Art and LUT generators: `FancyWorld_v3/tools/make_art.py` (uses `repo/lab/fx_lab/pixelize.py`), `FancyWorld_v3/tools/make_lut.py`
- Test kit (scratch): `/tmp/rsenv_tools/` (`fwsim.py` spawn simulator, `runrig*.sh`, probe pk3s, `runs/*.log`, frame dumps)
