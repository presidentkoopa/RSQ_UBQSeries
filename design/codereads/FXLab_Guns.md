# FX Lab Guns: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. The mod is `lab/fx_lab/experimental/fxguns/`; files without a folder are in its `zscript/`. (`lab/fx_lab/guns/` is an older copy and was not read.)

## The short version, for the owner

**What it costs today.** Little in play: two hands looked at each tic, and a gun's skin changed only when its look changes. Its weight is at the start: 719 pictures (19.8 MB) and 2,820 picture definitions. Part of both is for things you already removed.

**The way to make it fast:**

1. **Take out what is dead.** Heat was removed on 12-15, but it is still worked out every tic for both guns, by searching through the gun's name. The gold skins (30 pictures and a shader) can no longer appear.
2. **Nothing for shots while both trail rows are off**, as they ship. Every bullet and missile is still written down, matched to a hand and given a color that nobody sees.
3. **Low Ammo without copies.** Its 150 pictures are 30 pictures, five times each, and all 30 are already in the pack once more. They can point at that one: 6.4 MB gone, the same look.
4. **Remember the last answer** to "is the whole gun showing its own body now". Today up to 400 frames are searched for each part of the gun, every tic, while a look is on.

**Your calls:** none are needed. Everything above leaves the look alone.

**One fault to know:** all 15 settings are kept in savegames. **Load an old save and your FX Lab choices go back** to what they were when you saved. You reported the same thing for the whole series on 12-07; this mod was made after that.

Nothing here causes the gray voxels.

## 1. What it does for the player

Your guns wear what is happening: a legendary's color, fire or acid from Gun Bonsai, a red glitch as the magazine runs down, a quick flash for a headshot, a level or an extra life.

## 2. Features

`lab/fx_lab/experimental/fxguns/README.md:15-21` and `lab/fx_lab/experimental/fxguns/README.md:50-56` have every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Legendary colors and Gun Bonsai elements | rsqfxg_handler.zs:657-666, shader `RS_LegendFX.fp` | Legendary Colors, Elements (on) | "the former" (one shader for both) |
| 2 | Low Ammo, from two thirds of a magazine | rsqfxg_handler.zs:667-671 | on | "it's an awesome effect and i'd like to see it more" |
| 3 | Empty: red | rsqfxg_handler.zs:670 | on | "then we turn red" |
| 4 | Headshot, Level Up, Extra Life beats | rsqfxg_handler.zs:672-676, rsqfxg_handler.zs:812-877 | on | |
| 5 | The magazine stays out while you reload | rsqfxg_handler.zs:497-545 | always | "why do our gun fx lab shows my guns with magazines still in" |
| 6 | Legendary Trails, Slow-Mo Trails | rsqfxg_handler.zs:951-1105 | off | "i do NOT want those ripples" |
| 7 | Saber Sparks, Force Lightning | rsqfxg_handler.zs:1097-1163, rsqfxg_flightning.zs | off | "a second option not replacing the main" |

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqfxgx_on` | server bool | true | Low Ammo | rsqfxg_handler.zs:300 (+5) | - |
| `rsqfxgx_overheat` | server bool | true | none | rsqfxg_handler.zs:182 | - |
| `rsqfxgx_heatall` | server bool | true | none | **nothing** | - |
| `rsqfxgx_legtrails` | server bool | false | Legendary Trails | rsqfxg_handler.zs:183 (+2) | - |
| `rsqfxgx_slowtrails` | server bool | false | Slow-Mo Trails | rsqfxg_handler.zs:184 (+2) | - |
| `rsqfxgx_elem` | server bool | true | Elements | rsqfxg_handler.zs:662 | - |
| `rsqfxgx_gold` | server bool | true | Legendary Colors | rsqfxg_handler.zs:186 (+1) | - |
| `rsqfxgx_ammored` | server bool | true | Low Ammo | rsqfxg_handler.zs:671 | - |
| `rsqfxgx_empty` | server bool | true | Empty | rsqfxg_handler.zs:670 | - |
| `rsqfxgx_hspulse` | server bool | true | Headshot | rsqfxg_handler.zs:814 (+1) | - |
| `rsqfxgx_lvsweep` | server bool | true | Level Up | rsqfxg_handler.zs:863 | - |
| `rsqfxgx_lifepulse` | server bool | true | Extra Life | rsqfxg_handler.zs:852 | - |
| `rsqfxgx_saber` | server bool | false | Saber Sparks | rsqfxg_handler.zs:185 (+4) | - |
| `rsqfxgx_flightning` | server bool | false | Force Lightning | rsqfxg_flightning.zs:56 (+1), rsqfxg_handler.zs:187 (+3) | - |
| `rsqfxgx_reset` | server int | 1 | none | rsqfxg_handler.zs:180 | - |

## 4. What others rely on

Nobody in the series asks this mod anything.

**What it asks of others**, each by name, each allowed to be missing: BD22 VR Reloaded's `RSLDP_Service` "ld_legend"; Gun Bonsai VR's `RSQGB_Service` "upgrades" and "level"; Score's `RS_ScoreService` "headshot" and "lives"; SlowMo's `RSQSM_Service` "scale"; Saber's class names. A rebuild of those mods must keep these answers.

It also knows, gun by gun, which frames show the gun's own body and which hide a part (rsqfxg_table.zs, 69 guns; rsqfxg_alias.zs, 30 more from two other sets). **When a weapon set changes its frames, these lists must be made again** with the tools in its `tools/` folder.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, each hand | The gun, its ammo, what it should wear | rsqfxg_handler.zs:598-687 | Fine, apart from the next two |
| Every tic, each hand, 52 of 69 guns | **Heat, which is gone:** the gun's name put in small letters and searched | rsqfxg_handler.zs:637-643, rsqfxg_handler.zs:692-701 | Out |
| Every tic, while a look is on | Is each part of the gun its own body: a search through up to 400 frames | rsqfxg_handler.zs:456-483 | Remember the answer until the frame changes |
| Every tic | Score asked for your lives | rsqfxg_handler.zs:843-857 | Fine: one kept question |
| Every 35 tics | The legendary and the elements asked | rsqfxg_handler.zs:268-290, rsqfxg_handler.zs:779-802 | Fine |
| A look changes | The skin put on: 17 calls | rsqfxg_handler.zs:546-590 | Fine |
| Every bullet and missile of anyone | Written down, then sorted by hand, color and legendary | rsqfxg_handler.zs:293-319, rsqfxg_handler.zs:977-1039 | Nothing while both trail rows are off |
| Every hit on a monster | Score asked, one tic later: was it a headshot | rsqfxg_handler.zs:812-839 | Fine |

**What was measured:** nothing for this mod was found written down.

## 6. Against the engine

**Does it right**

- **One shader for every gun and every combination.** The engine shares a shader between pictures only if the file and its fixed numbers are the same. So the mod puts what differs into a tiny picture instead. Its 2,370 legendary looks need one shader, and the whole mod needs eight.
- The guns' skins come off before a map ends, so nothing travels with the gun (rsqfxg_handler.zs:199-204).
- Every flying effect is moved in one loop, at most 150 at once.

**By hand, though the engine offers it**

- **The same picture under another name.** The 2,370 legendary looks already do this: a name in `TEXTURES.rsqfxg` that points at one shared picture. Low Ammo's 150 do not; they are copies.

## 7. Faults found

Reported, not fixed.

1. **A loaded savegame puts these 15 settings back** (`lab/fx_lab/experimental/fxguns/CVARINFO.txt:4-20`, all `server`). The rest of the series moved to `nosave` on 12-07 for this reason.
2. **Heat is still worked out each tic** (rsqfxg_handler.zs:637-643), though its switch is fixed to off in the code.
3. **The gold skins can never show.** Only look number 5 uses them (rsqfxg_handler.zs:583), and nothing asks for 5 anymore (rsqfxg_handler.zs:665-676). That is 30 pictures, 30 definitions and one shader built at every start.
4. **Two shader files are not used by anything:** `RS_Overheat.fp` and `RS_Glitch.fp`.
5. `rsqfxgx_heatall` is read by nothing.

## 8. How to rebuild it

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Heat and gold out** (script, pictures, shader, two settings) | A name search each tic for each hand; 0.8 MB; one shader fewer at start | Counted | None |
| 2 | **No shot bookkeeping while the trails are off** | All of it, as shipped | Counted | None |
| 3 | **Low Ammo's pictures by name, not by copy** | 150 pictures, 6.4 MB | Counted | None: the pictures are the same, dot for dot |
| 4 | **Remember "own body or not"** for the frame shown | A search each tic | Counted | None |
| 5 | **Settings to `nosave`** | Your choices stay | | They start once from the defaults |
| 6 | **When two elements of a kind share a gun, let the script take turns** instead of having a look for "both" | 2,370 looks become 1,320 | Counted | None: the shader switches between them by the clock already (`lab/fx_lab/experimental/fxguns/shaders/rsqfxg/RS_LegendFX.fp:111`, `lab/fx_lab/experimental/fxguns/shaders/rsqfxg/RS_LegendFX.fp:130`) |

**Risks**

- The hand that fired is also read from the ammo count, and the headshot flash needs it. Keep that when the shot bookkeeping goes (rsqfxg_handler.zs:628-635).
- Step 5 must not reset the four rows you keep off; they ship as off.

**Start-up weight**

| | |
|---|---|
| Script lines | 2,526 (872 the shared menu page) |
| Classes | 17 |
| Pictures | 719 (19.8 MB): event flashes 241 (9.5), low ammo 150 (6.4), the rest small |
| Definitions | 2,820: 2,370 legendary looks, 240 event, 150 low ammo, 30 empty, 30 gold |
| Shaders built | 8 |
| Models | 1 |
| Settings | 15 |

**What a rebuild must not lose:** one meaning for each color; legendaries own green, blue, purple and orange; a gun with no legendary is never painted green; the magazine never shows in the gun while your hand holds it; the scope glass, the fists and the card keep their own skins; the saber's own effects are never changed.

## 9. Not known, and the one test

- How long the graphics card needs for the Low Ammo shader on a gun held close to your eyes. It is on whenever a gun is under two thirds.
- **The one test:** in your headset, both guns under two thirds, Low Ammo on and off, with Play Log's `FPS` lines.

## 10. Parked for 3.0 on REMA (online play)

Not for now. In an engine that is ours, a gun could hand its state to the shader directly, and none of these copies and names would be needed.
