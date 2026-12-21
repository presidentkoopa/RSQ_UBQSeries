# FX Lab Hits: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. The mod is `lab/fx_lab/experimental/fxhits/`; files without a folder are in its `zscript/rsqfxh/`. Engine files (`src/...`) are QuestZDoom 17.3.

## The short version, for the owner

**The first thing to look at is a likely fault, not speed.** If you load this pack, it is one of the strongest suspects for your gray voxels. Every tier monster that dies gets a glowing copy of itself for 26 tics, drawn with the engine's stencil style. The lighting mod found that such a sprite leaves its flat fill on for the voxel models drawn after it (`TextureLights/zscript/rstl/frames.zs:26-32`). The Cyan and Abyss trails use the same family of styles. All three are on as shipped. **You can check it yourself:** turn off Dissolve Deaths, Cyan Echoes and Abyss Ghosts and see if the voxels keep their colors.

**What it costs today.** Little between fights. Once a second it goes through every thing on the map to find Cyan and Abyss monsters. Each tier death then makes about 220 small squares over less than a second.

**The way to make it fast:**

1. **Another style for the copies**, which also ends the voxel risk.
2. **A list of Cyan and Abyss monsters** in place of the search each second.
3. **The five effects you keep off should weigh nothing.** They hold 586 of this pack's 605 sprite frames, and all sprite frames of your whole load order must stay under 65,535.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | May the glowing copies become the monster's own picture, tinted, in place of one flat color? | The voxel risk is gone | You see the monster's drawing in the glow, not a flat shape | Yes, after the check above |
| 2 | Do Tier Deaths, Boss Finale, Wall Cracks, Explosions and Hit Sparks stay in this pack? You have them off | 586 sprite frames back, about 0.6 MB | They move to a small pack of their own | Yes: move them, do not delete them |

## 1. What it does for the player

A tier monster burns away from the head down in its own color when it dies. Cyan leaves ice copies behind as it hops, Abyss leaves ghosts, and a Boss's weak points glint gold.

## 2. Features

`lab/fx_lab/experimental/fxhits/README.md:9-15` and `lab/fx_lab/experimental/fxhits/README.md:42-50` have every row for the player.

| # | What | Where | As shipped | Your words |
|---|---|---|---|---|
| 1 | Dissolve Deaths | more.zs:127-245 | on | "feel free to get wild, this is an experimental mod anyway" |
| 2 | Cyan Echoes, Abyss Ghosts | more.zs:247-316 | on | |
| 3 | Weak point glints | more.zs:318-358 | on | |
| 4 | Tier Deaths | fx.zs:116-272 | off, as you had it | |
| 5 | Boss Finale | finale.zs | off | |
| 6 | Wall Cracks | fx.zs:275-294 | off | |
| 7 | Explosions | fx.zs:297-340 | off | "why does throwing grenade trigger ground pound?" |
| 8 | Hit Sparks | fx.zs:343-358 | off | |

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqhx_on` | nosave bool | true | FX Lab: Hits | more.zs:120 (+2), handler.zs:155 (+4) | - |
| `rsqhx_tdeaths` | nosave bool | false | Tier Deaths | handler.zs:155 (+1) | - |
| `rsqhx_bossfin` | nosave bool | false | Boss Finale | handler.zs:296 | - |
| `rsqhx_wsplat` | nosave bool | false | Wall Cracks | handler.zs:320 | - |
| `rsqhx_booms` | nosave bool | false | Explosions | handler.zs:170 (+2) | - |
| `rsqhx_hsparks` | nosave bool | false | Hit Sparks | handler.zs:321 | - |
| `rsqhx_dissolve` | nosave bool | true | Dissolve Deaths | more.zs:131 (+1) | - |
| `rsqhx_echo_cyan` | nosave bool | true | Cyan Echoes | more.zs:251 (+1) | - |
| `rsqhx_echo_abyss` | nosave bool | true | Abyss Ghosts | more.zs:251 (+1) | - |
| `rsqhx_glints` | nosave bool | true | Glints | more.zs:130 (+2) | - |
| `rsqhx_cap` | nosave int | 120 | none | handler.zs:100 | - |

`rsqhx_cap` limits the pieces alive at once. It has no menu row.

## 4. What others rely on

Nobody in the series asks this mod anything.

**What it asks of others**, each by name, each allowed to be missing: Monsters' `RSQMN_RosterService` "tier"; Miniboss's `RSQMB_Service` "wasboss" and "bossfight", and its classes `RSQMB_WeakPoint` and `RSQMB_Ward`; SlowMo's `RSQSM_Service` "scale"; Melee's `RSQ_SplatHit`. It reads Monsters' painted picture straight off the monster, so its copies match the painted colors.

It knows a Cyan hop by its speed, an Abyss blink by a jump of more than 96 units, and a phased Abyss by its look (more.zs:290-314). **If Monsters changes those moves, the effects here stop without a word.**

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic | Is the world slowed; the lists below | handler.zs:137-191 | Fine |
| **Once a second** | **Every thing on the map**, and Monsters asked the tier of each living monster within 3,072 | more.zs:249-272 | A list kept as monsters appear |
| Every tic, up to 48 Cyan and Abyss monsters | Has it hopped, blinked, phased | more.zs:274-316 | Fine: a few compares |
| Every new thing, hit and death | Is it a weak point | more.zs:127-147 | Fine: one check |
| A tier monster dies | A copy, then 10 squares a tic for 22 tics; at most 24 bodies at once, 4 new ones a tic | more.zs:150-245 | Another style |
| Off as shipped | The other five | fx.zs, finale.zs | Nothing runs |

A walk through 1,016 things costs 97 µs on the rig (`design/ENGINE_COST_RULEBOOK.md`). **What was measured for this mod:** nothing was found written down.

## 6. Against the engine

**Does it right**

- The copies are the engine's light picture objects, not full actors, and the squares are its own particles.
- Everything has a limit: 120 pieces, 96 copies, 24 burning bodies.
- Its settings are not in savegames.

**Fights it**

- **The stencil styles** (more.zs:164, more.zs:292, more.zs:301-302, more.zs:311; and fx.zs:91, in effects that are off). The engine sets these copies up in the same drawing code as any sprite (`src/rendering/hwrenderer/scene/hw_sprites.cpp:133-173`), so what was found for a sprite should hold for them. That is not proven for this pack.
- **605 sprite frames for effects that are mostly off.** They count from the moment the pack is loaded.

## 7. Faults found

Reported, not fixed.

1. **Likely: gray voxels while a tier monster burns away, a Cyan hops or an Abyss blinks.** See the top.
2. **In slow motion the glow goes out too early.** The burning edge follows the slowed world; the glowing copy counts real tics (more.zs:26-42) and is gone after 26 of them, while the edge is still near the head.
3. **The README contradicts itself**: "On by default" for four effects at the top (`lab/fx_lab/experimental/fxhits/README.md:4`), and every one on by default further down (`lab/fx_lab/experimental/fxhits/README.md:54`). The top is right.

## 8. How to rebuild it

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **The copies in a plain see-through or additive style**, tinted | The voxel risk ends | Expected; test it | Your call 1 |
| 2 | **Cyan and Abyss kept in a list**, from Monsters, which already knows every tier | The search each second | Counted | None |
| 3 | **The five off effects in a pack of their own** | 586 sprite frames, 0.6 MB, about 400 script lines | Counted | Your call 2 |
| 4 | **The copy ages with the slowed world** | Fault 2 | Counted | Better in slow motion |

**A longer thought, for later:** Monsters' own shaders already draw on the painted pictures. A burn-away could be one more look there, on the body itself, and the copy and squares would not be needed. That only works with the painted packs loaded.

**Risks**

- Step 1: a tinted picture is darker than a flat color. It may need to be brighter to read as a glow.
- Step 2: a monster can change tier in play. The list must hear about it.

**Start-up weight**

| | |
|---|---|
| Script lines | 2,307 (872 the shared menu page) |
| Classes | 17 |
| Pictures | 612 (0.7 MB): 605 sprite frames of 60 sprites |
| Settings | 11 |

**What a rebuild must not lose:** the corpse itself is never touched; a mass kill ripples and does not come all at once; nothing is drawn at the sky; the painted color is the one that burns.

## 9. Not known, and the one test

- **The one test:** a room with a few voxel barrels and Green monsters. Kill them with Dissolve Deaths on, then off, and watch the barrels.

## 10. Parked for 3.0 on REMA (online play)

Not for now.
