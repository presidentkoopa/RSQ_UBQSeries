# Droplets: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Droplets/zscript/rsdr/`.

## The short version, for the owner

**What it costs today.** Under 0.3% of the game's logic time. **This is the best built mod of the series for speed, and the pattern to copy.** No drop is an object, no mark is an object, nothing ticks. A drop's whole flight is worked out the moment it is shed; the mark is a line in a list, painted into a picture on the floor when the drop arrives.

**What is still worth doing:**

1. **One spray for each wounded monster a tic.** Every pellet of a shotgun is a hit of its own, and each hit traces one to four drops, three or four lines each, and one more behind the body.
2. **With Brutal Doom, look for a wall first.** There Droplets adds only wall blood. It still traces every drop's full flight and throws the answer away when no wall is hit.
3. **Settings that load back.** 17 of its 21 settings are of the kind a saved game puts back over your menu choice. You had that changed everywhere on 2026-12-07; this mod came later and did not get it.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | One spray for all pellets that hit the same monster in the same tic? | The traces of up to ten and more hits become one | A shotgun wound throws one bigger spray in place of many small ones. Same amount if you say so | Yes, with the drop count following the damage |
| 2 | Change the settings so a loaded save does not undo them? | Your menu choices stay | Values you set return once to their defaults, as with the other mods then | Yes |

## 1. What it does for the player

Blood that stays. Drops fly from the wound the way the shot went, or the way your hand swung through it, and mark floors, walls and ceilings where they land. Walls run, ceilings drip, bodies pool, boots print, the badly hurt leave a trail. It glistens as your head moves, dries after a while, and can glow.

## 2. Features

`Droplets/README.md:13-33` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Drops from a wound; a splat behind and under | emit.zs:84-213 | Blood Amount: Normal; force and gravity 1 | |
| 2 | Marks on floors, walls, ceilings | core.zs:231-328 | Blood Memory 24 | |
| 3 | Wall runs, ceiling drips, pools, prints, trails | core.zs:314-326, core.zs:357-387, core.zs:553-564, emit.zs:216-238 | all on | |
| 4 | Blood thrown by a swung hand | emit.zs:47-81 | on | |
| 5 | Wall blood and trails for other mods' monsters | emit.zs:92-108, core.zs:531-545 | Walls and Trails | "yes and yes" |
| 6 | Babel's floor blood painted in | core.zs:414-498 | on | |
| 7 | One wall blood: the engine's own is switched off | core.zs:440-469 | with 5 | |
| 8 | Wet, neon, rippling, drying | paint.zs:43-59, paint.zs:105-136, `Droplets/shaders/rsdr/blood.fp` | on; with GITD; on; 45 s | "agreed, engage" |

Marks and their list are saved, so a loaded game shows the same floor.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsdr_on` | server bool | true | Droplets | core.zs:92 (+3) | - |
| `rsdr_amount` | server int | 1 | Blood Amount | emit.zs:115 | - |
| `rsdr_others` | server int | 1 | With Other Blood | core.zs:424 (+3) | - |
| `rsdr_babel` | server bool | true | Paint Babel's Blood | core.zs:424 | - |
| `rsdr_tiles` | server int | 24 | Blood Memory | core.zs:104 | - |
| `rsdr_pools` | server bool | true | Pools | core.zs:526 | - |
| `rsdr_runs` | server bool | true | Wall Runs | emit.zs:174 (+1) | - |
| `rsdr_drips` | server bool | true | Ceiling Drips | emit.zs:168 | - |
| `rsdr_boots` | server bool | true | Boot Prints | core.zs:401 | - |
| `rsdr_trails` | server bool | true | Blood Trails | core.zs:547 | - |
| `rsdr_swing` | server bool | true | Swing Spray | core.zs:397, emit.zs:118 | - |
| `rsdr_mist` | server bool | true | Mist | emit.zs:27 | - |
| `rsdr_force` | server float | 1.0 | Spray Force (0.5 to 2.0) | emit.zs:114 | - |
| `rsdr_gravity` | server float | 1.0 | Blood Gravity (0.1 to 1.5) | core.zs:105 | - |
| `rsdr_alpha` | server float | 0.85 | Drop Opacity (0.3 to 1.0) | emit.zs:15 | - |
| `rsdr_wet` | user bool | true | Wet Blood | paint.zs:114 | Gore |
| `rsdr_neon` | user int | 1 | Neon Blood | paint.zs:115 | Gore |
| `rsdr_ripple` | user bool | true | Living Pools | paint.zs:116 | Gore |
| `rsdr_dry` | user int | 45 | Blood Dries After | paint.zs:192 | Gore |
| `rsdr_fills` | server int | 120 | Paint Speed (40 to 600) | paint.zs:169 | - |
| `rsdr_debug` | server bool | false | Debug Log | core.zs:395 (+4), emit.zs:277, paint.zs:94 | - |

## 4. What others rely on

- **Optimization** draws its painted Brutal Doom blood with this mod's shader (copied by `Gore/tools/paint_shader.py`) and reads `rsdr_wet`, `rsdr_ripple`, `rsdr_neon` and `rsdr_dry`, so all blood looks alike. A change of look starts here.
- No service, and nobody asks for one.

**What it asks of others:** GITD's setting `rsqne_neon` and its picture `RSQNEDOT` (is GITD here: paint.zs:125), and Project Babel's class `BloodSpot` (core.zs:425-431).

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every hit on a monster that bleeds | 1 to 4 drops, each 3 or 4 traces; one trace behind on a heavy hit | emit.zs:112-200, core.zs:111-149 | One per monster a tic (your call 1) |
| With another mod's blood | The same, and only a wall landing counts | emit.zs:100-108, emit.zs:122 | Look for a wall first |
| Every tic, always | Both hands' speed | emit.zs:47-64 | Fine. Ask it only at a hit, from the last tic's place |
| Every 8th tic | Tiles on doors and lifts; boots | core.zs:398-402 | Fine |
| Every 9th tic, someone bleeding | Trails | core.zs:553-564 | Fine |
| Every new thing in the game | Is its wall mark blood (kept by class); with Babel, its line of ancestors walked | core.zs:420-438, core.zs:449-469 | Keep the ancestor answer by class too |
| Every tic, screen side | Up to 120 rectangles painted | paint.zs:138-204 | See below |
| Every picture | The blood shader, up to ten looks at a picture for each spot of blood | `Droplets/shaders/rsdr/blood.fp` | Only where there is blood; leaves early elsewhere |

**What was measured:** nothing for this mod by itself was found written down. It can time itself: Debug Log prints what hits, tics and painting took (core.zs:405-411).

## 6. Against the engine

**Does it right**

- The engine's particles carry the drops, each living exactly as long as its flight.
- Blood lies in the solid pass with depth, on one flat model for 512 by 512 units, so it never fights with sprites (`Droplets/GLDEFS.rsdr`, top).
- What it paints is limited each tic, and the rest waits its turn.
- Counts are capped everywhere: 48 tiles, 4,096 marks, 16 bleeding monsters.

**Works around the engine, for a good reason**

- A mark is painted as small rectangles, 19 on average and up to 83, each a draw call, and all again when it dries. That is not a choice of taste: in VR the engine sets no view for drawing into a picture, so only the cut-out rectangle can be trusted (paint.zs:3-11). With that fixed in the engine, a mark would be one or two draws. That is for your own engine, not for this mod.

**Gray voxels:** none of the suspect kinds of drawing are used here.

## 7. Faults found

1. **17 settings are the `server` kind.** A saved game carries them, and loading it, a death's reload too, puts the old value back over the menu's. The note on top of `Whip/CVARINFO.txt:4-7` tells why the rest of the series left that kind ("options reverted on every load").
2. **The README and the shipped defaults agree on every row checked.**

## 8. How to rebuild it

Do not. Four small steps:

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Settings to the free kind** (your call 2) | Choices stay; reading them costs nothing either way | Counted: 17 | Once back to defaults |
| 2 | **Hits gathered for the tic, one spray each** (your call 1) | From up to 17 traces a pellet to that many a monster | Expected | See the call |
| 3 | **Wall first with other mods' blood**: one short look round the wound, flights only if a wall is within reach | Most of the traces in open rooms with Brutal Doom | Expected | None |
| 4 | **Babel's question kept by class** | A walk for each new thing, only with Babel loaded | Counted | None |

**Risks**

- Step 2 must keep the engine's three strengths of wound (graze, hit, heavy hit): they choose the splat.
- The random numbers for landing places are shared by all machines (`RSDR`), those for show are not. Keep them apart.

**Start-up weight**

| | |
|---|---|
| Script lines | 2,295, of which 872 are the shared menu |
| Classes | 25 |
| Shader blocks | 52, from two programs |
| Pictures, sounds, models | 10 (0.01 MB), 7 (0.04 MB), 1 |
| Picture memory | 1 MB a tile in use; 24 tiles by default |
| Settings | 21 |

**What a rebuild must not lose:** no blood on liquids, slopes, sky or in open windows; blood rides lifts and hides on doors that move away; Brutal Doom's own floor blood is left to Optimization; marks survive a save.

## 9. Not known, and the one test

- What the shader costs in a room painted red. **The one test:** a slaughter in a small room, frame time with Wet Blood, Neon and Living Pools on, then off.

## 10. Parked for 3.0 on REMA (online play)

Not for now. It is ready: where blood lands is decided the same on every machine, and only the looks differ. The two engine wishes to take along: a working view when painting pictures in VR, and settings a shader can read.
