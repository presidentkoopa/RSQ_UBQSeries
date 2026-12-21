# Monster Recolour: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Engine files (`src/...`) are QuestZDoom 17.3.

**This is not a mod you load.** It is the workshop folder behind the twelve `RSQ_BDXMTiers_<Colour>.pk3` files. Those were in your play folder on 2026-11-27 (`design/rigcheck_2026-11-27/round2/OWNER_LOADORDER_RUNS.md:3-4`). It has no script, only the painted art for the color tiers and the tools that pack it: twelve packs for Brutal Doom and XMVE (`pk3/RSQ_BDXMTiers_<Colour>.pk3`), twelve for Project Babel. The script that shows it is in Monsters and is in that report. The counts below were made from the files in this folder and in `pk3/`.

## The short version, for the owner

**What it costs in play:** little. The script that picks the picture was timed at about 0.2 ms a tic on the rig with 279 to 469 monsters and bodies on MAP10, when four monster families were painted.

**What it costs at start: this is one of the biggest pieces of your loading time.** The twelve Brutal Doom packs carry **94,956 lines** of picture definitions. For each line the engine opens the picture, whether you will ever see it or not. Texture Lights, the other big list, has 22,727. You said the whole game takes about 2 minutes to load; on the rig about half of your packs' time was lists like these (`design/OPTIMIZATION_LANE_HANDOFF.md:116-118`).

**Is it redundant? Not if you like the painted monsters.** Without the twelve files the tier monsters still work, but they wear a flat color tint, and the looks that go with the colors (acid, frost, smolder) do not show: Monsters puts those only on painted pictures. Taking the files out costs you that and gives you the loading time back. Nothing breaks. Keep this folder either way: the files are built from it.

**The way to make it fast:**

1. **One line for each picture, not two.** 1,590 pictures of each color are named twice, once for their brightmap and once for their shader. One line can say both. That takes out 19,080 lines and changes nothing you see.
2. **One set of living monsters, not twelve.** Of the 5,950 living pictures, 5,662 are, in eleven of your twelve colors, exactly the same picture with other colors filled in. One picture and a small color table give the very same pixels. FireBlu is the exception: its red runs into blue down the body, so it keeps its own set. With step 1, this cuts the big list to about a fifth.
3. **Show the art once, unseen, as the map starts**, so no picture is loaded the moment a monster first turns to you.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Is a shorter load worth a rebuild of the twelve packs (step 2)? | The list of living pictures falls from 71,400 lines to 14,780. The packs get smaller | Nothing, if it is built right: the match is exact, and the 288 pictures that do not fit stay as they are | Yes, but do step 1 first, and try step 2 on the Imp alone |

Nothing in this folder can cause the gray voxels.

## 1. What it does for the player

Every Brutal Doom and XMVE monster has a hand-made look in each of your twelve tier colors: skin and horns painted, blood, fire, metal and eyes kept. Its corpse, its torn-off parts and its gibs match.

## 2. Features

| # | What | Where | Your words |
|---|---|---|---|
| 1 | 12,542 pictures in each color, 938 sprites | `MonsterRecolour/rsrecolour/` | "Paint it" (the shared gore) |
| 2 | 1,311 pictures in each color for Project Babel | `MonsterRecolour/babel/README.md:1-20` | "giving these monsters the full RSQ Treatment" |
| 3 | A picture painted by hand wins over the painted-by-tool one | `MonsterRecolour/hand/README.txt` (none there today) | |
| 4 | A frame with no painted picture shows the plain tint | Monsters/zscript/monsters/RS_BDArt.zs:436-444 | |
| 5 | Each color's look: acid, frost, smolder and so on | one shader in each pack | |

## 3. Every setting

None of its own. Monsters has **Painted Color Art** (`rsq_mon_art`, on) and the Tier Looks rows.

## 4. What others rely on

- **Monsters** finds a picture by its path, `rsrecolour/<colour>/<LUMP>.png` (Monsters/zscript/monsters/RS_BDArt.zs:241), reads each pack's `rsrecolour/<colour>/sprites.txt` once (Monsters/zscript/monsters/RS_BDArt.zs:181-199), and Babel's `rsrecolour/deadframes.txt`.
- **The pack tools** read `MonsterRecolour/brightmaps.txt` (2,733 lines).
- **The names of the packs.** `RSQ_BDXMTiers_` and `RSQ_BabelTiers_` use the same paths, so only one set may be loaded (`MonsterRecolour/babel/README.md:8-9`).

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Start of the game | 7,913 lines in each pack: 1,963 for brightmaps, 5,950 for shaders. Each opens its picture and looks for nine more files that might belong to it | tools/build_monster_art.py:78-86, `src/r_data/gldefs.cpp:1196`, `src/common/textures/texturemanager.cpp:246-262` | **The big one** |
| Start of the game | Twelve shaders, one for each color | tools/build_monster_art.py:85 | Fine |
| A picture is first seen | It is unpacked and sent to the graphics card | the engine | Step 3 |
| Every tic, each colored monster and piece | Which picture faces you now | Monsters/zscript/monsters/RS_BDArt.zs:341-467 | See the Monsters report |

**What was measured** (rig, `MonsterRecolour/README.md:234-243`): the picking script, 0.17 to 0.24 ms a tic on MAP10 at tier 4, and 0.41 ms in the second after a mass kill; 1.67 ms was the worst tic of the first second, when the art was first loaded.

**Counted for this report:**

| | Pictures in one color | Fit one shared picture and a table, exactly (without FireBlu) |
|---|---|---|
| Living (they have a shader line) | 5,950 | 5,662 |
| Dying, bodies, gibs | 6,592 | 5,874 |
| All | 12,542 | 11,536 |

"Fits" means: laid over each other, the eleven colors never need more than 255 different color sets in that picture. The Imp's 111 `TROO` pictures need 229 between them, so one table does for all. A Cyberdemon picture can need thousands: it is drawn in full color.

If every picture of one color were loaded it would fill 207 MB of the card. In play it is far less: the rig counted 1.29 MB for four monster families on MAP10.

## 6. Against the engine

**Does it right**

- It goes around the engine's hard limit. All sprite frames of everything you load must stay under 65,535, and you were 1,240 below it. These pictures count as nothing there.
- The packs are not squeezed twice: a picture is stored as it is (tools/build_monster_art.py:16).

**Fights it**

- **The packs undo their own best idea.** The art is meant to be opened only when first needed (Monsters/zscript/monsters/RS_BDArt.zs:14-16). But a line in the definitions file makes the engine open that picture at start. That holds for 6,323 of the 12,542 pictures in each color; only the other 6,219 wait.

**The engine offers, and it is not used**

- A shader line may name the brightmap itself. So the 1,590 double lines are not needed.
- A shader may read an extra small picture, as these already do for the on/off switches. That is where a color table would sit.

## 7. Faults found

Reported, not fixed.

1. **The README is out of date on loading** (`MonsterRecolour/README.md:179-181`): since the shader lines came in, half the art is opened at start.
2. **`MonsterRecolour/rsrecolour/GLDEFS.rsrecolour`** (23,557 lines) and `manifest.txt` are a leftover list from the last bake. They are not shipped, but the first looks like the real thing. The README says so.

## 8. How to rebuild it

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Shader and brightmap in one line** (the pack tool only) | 19,080 of 94,956 lines | Counted | None |
| 2 | **One shared set for the living pictures that fit, with a color table; FireBlu and the 288 others stay as they are** | 56,620 of the 71,400 shader lines | Counted lines; the seconds are not known | None if exact |
| 3 | **Draw the map's own monsters once, tiny, in the first second**, a few each frame | No loading while you fight | Expected | None |
| 4 | **The same shared set for bodies and gibs** | Smaller packs, no faster start: these have no lines | Counted | None if exact |

**How the shader learns the color, in step 2.** Today each color has its own pictures, so each has its own shader. With one shared picture, one shader must be told the tier. Each monster already carries its color as a translation, and the engine applies that to a picture before the shader sees it. One hidden dot in the shared picture could carry the tier. That is an idea, not proven. **Try it on the Imp before anything else is built.**

**Risks**

- Twelve shaders become one bigger one. It must not cost more for each dot on the screen than now.
- The color table must be read without smoothing, or shades mix.
- If you load only some of the twelve packs, a missing one falls back to the tint. A shared set would change what "missing" means.
- The Babel packs are built by a second tool from the same method (`tools/build_babel_art.py`). Change both.

**Start-up weight**

| | Brutal Doom and XMVE | Babel |
|---|---|---|
| Packs | 12 | 12, and Common |
| Pictures | 150,504 | 15,732 |
| Definition lines | 94,956 | 13,752 |
| Size of the packs | 625 MB | 91 MB with Common |
| Script | none | none |

12,397 of the Brutal Doom pictures are byte for byte the same as another one, mostly pieces that keep their own colors in every tier.

**What a rebuild must not lose:** every painted pixel; hand-painted pictures always win; blood, fire, eyes, metal and the marine keep their own colors; the tint where nothing is painted; no new sprite names.

## 9. Not known, and the one test

- **How many seconds these packs take at start.** Nobody timed them alone. **The one test:** your load order with the twelve packs, and without them, from start to title. That one number says whether step 2 is worth doing.

## 10. Parked for 3.0 on REMA (online play)

Not for now. In an engine that is ours, a monster can hand its color to the shader directly, and the frame limit can go.
