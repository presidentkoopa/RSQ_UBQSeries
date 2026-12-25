<p align="center"><img src="../design/readme_art/mods/droplets_title.gif" alt="RSQ Droplets"></p>

# RSQ Droplets

Blood that goes somewhere. It flies off the wound, lands on the floor, the walls and the ceiling, runs down, drips, and stays for the whole map.

Walk through it and you leave boot prints. Swing your hand past a wound as it bleeds and the blood flies the way your hand went.

**[Download RSQ_Droplets.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Droplets.pk3)**. It needs no other mod.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/droplets/contents.gif" alt="Contents" height="44">

1. [How to play](#how-to-play)
2. [Keys](#keys)
3. [Options](#options)
4. [How it works](#how-it-works)
5. [What it costs (the rig, 2026-12-16)](#what-it-costs-the-rig-2026-12-16)
6. [Limits](#limits)
7. [Tools](#tools)
8. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/droplets/how-to-play.gif" alt="How to play" height="44">

| Do this | What happens | Needs |
|---|---|---|
| Shoot a monster that bleeds vanilla blood | Drops fly out of the far side of the wound, one comes back at you, and each leaves a mark where it lands. A heavy hit leaves a splat under the monster | Droplets: On (default) |
| Hit a wall with blood | The mark runs down the wall for a second or two | Wall Runs: On (default) |
| Shoot a monster standing near a wall | A heavy hit throws a big splat onto the wall behind it, often with a run under it; a big drop that lands on a wall splashes. The wall splats are Stiegi's Nice Blood On The Walls HQ, and unlike the engine's wall splats (20 at most, gone fast) they stay | |
| Hit a ceiling | The mark drips a few times and each drip leaves a dot under it | Ceiling Drips: On (default) |
| Kill a monster | When the body has come to rest a pool grows under it for four seconds | Pools: On (default) |
| Swing a hand past a wound as it bleeds | The blood flies the way your hand went | Swing Spray: On (default); a headset |
| Walk through blood | Ten boot prints, each fainter | Boot Prints: On (default) |
| Hurt a monster badly | It leaves a trail as it moves | Blood Trails: On (default) |
| Load Brutal Doom, or a monster pack with its own blood | Its blood stays its own (its sprays, floor spots, pools, footprints, ceiling spots and drips; RSQ Optimization runs Brutal Doom's cheaply). RSQ Droplets adds what it lacks: blood that stays on the walls behind and around the victim, runs down them, trails from badly hurt monsters, and the swing spray | With Other Blood: Walls and Trails (default) |
| Play with Project Babel's monsters (RSQ Babel Tiers) | Babel's floor blood lands as its own sprite, then is painted into the floor where it lies with RSQ Droplets' look (wet, neon, ripple, drying), and the sprite goes. RSQ Optimization does the same for Brutal Doom's floor blood, so all floor blood looks alike | Paint Babel's Blood: On (default) |
| Shoot a monster next to a wall | Droplets paints the wall blood; the engine's flat blood decals are switched off for that monster (and for other mods' blood with With Other Blood on), so there is one wall blood with one look | Droplets: On |
| Blood that is still a sprite (Babel's spots on a slope or a 3D floor, or with Paint Babel's Blood off) | It wears the same wet, neon and ripple look as painted blood (it never dries: only painted blood keeps its age) | Wet Blood, Neon Blood |
| Set With Other Blood to Stand Aside | RSQ Droplets leaves another mod's blood alone entirely | With Other Blood: Stand Aside |

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/droplets/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/droplets/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Droplets

| Option | Default | What it does |
|---|---|---|
| Droplets | On | Vanilla blood flies as drops and marks floors, walls and ceilings where it lands. Off is the game's own blood. |
| Blood Amount | Normal | How much a wound sheds. |
| Blood Memory | Medium | How many stretches of floor, wall and ceiling hold blood at once. Each is 1 MB; past it the oldest stretch is wiped. |
| With Other Blood | Walls and Trails | With Brutal Doom or another blood mod: Walls and Trails adds blood that stays on walls, runs down them, and trails from hurt monsters. Their own blood does the rest. |
| Paint Babel's Blood | On | Project Babel's floor blood is painted onto the floor where it lands, with the same wet, neon and drying look as the rest. Off: Babel's own sprites. |
| Pools | On | A body that comes to rest bleeds a pool that grows for four seconds. |
| Wall Runs | On | Blood on a wall runs down it. |
| Ceiling Drips | On | Blood on a ceiling drips a few times and each drip leaves a dot. |
| Boot Prints | On | Walk through blood and you leave ten boot prints, each fainter. |
| Blood Trails | On | A badly hurt monster leaves a trail of blood as it moves. |
| Swing Spray | On | Swing a hand past a wound and the blood flies the way the hand went. |
| Wet Blood | On | Blood marks get thick dark rims and a wet glint that slides across them as you look around. |
| Living Pools | On | Big pools on the floor ripple slowly, so the wet glint shimmers across them. Needs Wet Blood. |
| Blood Dries After | 45 seconds | Fresh blood is bright and wet. After this long it dries: darker and matte, with no glint and no ripple. |
| Neon Blood | With GITD | The rims of blood marks glow and pulse in the blood's own color. With GITD: only while GlowInTheDark's Neon Walls are on. |
| Test and Debug | (page) | The mist, the spray's force, gravity, the drops' opacity, the paint speed and the debug log. |
| Reset All | (button) | Puts every RSQ Droplets setting back to its default. Asks first. |

<details><summary>RSQ Droplets: Test And Debug (6 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| Mist | On | A puff of mist at each wound. |
| Spray Force | 1 (0.5 to 2) | How hard blood leaves a wound. |
| Blood Gravity | 1 (0.1 to 1.5) | How fast drops fall. |
| Drop Opacity | 0.85 (0.3 to 1) | How solid the drops in the air look. |
| Paint Speed | 120 (40 to 600) | The most rectangles painted into the blood textures each tic. Lower it if a big fight stutters; marks then show a moment late. |
| Debug Log | Off | A console line every 10 seconds: hits, traces, particles, marks and tiles. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="how-it-works"></a><img src="../design/readme_art/heads/droplets/how-it-works.gif" alt="How it works" height="44">

**A drop is decided when it is shed.** Droplets made every drop an actor that traced a line every tic. Here the whole
arc is traced once, in three or four chords, the tic the blood is spawned (`core.zs Fly`). The drop you see is one
engine particle with the same speed and gravity and a lifetime equal to the arc: it runs no script.

**A mark is a row in a log, painted into a texture.** Each 512 x 512 stretch of floor, wall or ceiling that has blood
on it is one flat model (a tile) whose material reads a canvas texture. The painter (`paint.zs`, ui side) draws each
logged mark into the canvas on the tic its drop arrives. Marks cost nothing once painted, so they are never recycled
until all the tiles are in use. A save keeps the last 4096 marks and repaints them on load.

**Painting a canvas in VR.** The engine survey flagged canvases as probably broken in VR: the canvas pass sets no
viewport or projection of its own while a headset is on (`hw_draw2d.cpp:66-72`). The rig confirms it: a drawing lands
small and off to one side, through last frame's HUD matrix. But a clip rectangle is a scissor, and during the canvas
pass the scissor is in the canvas's own texels (`hw_entrypoint.cpp:377-389`, `hw_draw2d.cpp:140-150`). So the painter
draws one very large quad of plain colour and lets the clip rectangle cut the exact pixels. Every mark is a list of
such rectangles, made from Droplets' own art by `tools/gen_stamps.py`. The same code paints correctly on a flat screen.

**The tile is solid.** A canvas shown directly is always opaque (`gl_renderstate.cpp:324`), and a translucent floor
quad would sort against sprites and be drawn over a monster's legs. So the tile's skin is an ordinary clear texture
whose material shader (`shaders/rsdr/blood.fp`) reads the canvas: black is no blood. The model is drawn in the opaque
pass with depth, and anything standing on blood is drawn over it.

**Another mod's blood** (`emit.zs OtherHit`). Brutal Doom 22 has its own sprays, floor spots, pools, footprints,
ceiling spots and drips; its wall splats are engine decals, 20 at most and gone fast. With With Other Blood at Walls and
Trails, a hurt monster whose blood is another mod's sheds RSQ Droplets' drops as well, from its side facing whoever
hurt it: they are traced as ours are, nothing is drawn in the air, and only the ones that reach a wall leave a mark.
A heavy hit also throws a big splat onto the wall behind it. Floors and ceilings are left to the other mod, so nothing
is drawn twice, except where a hand swung through the wound (the swing is RSQ Droplets' own).

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="what-it-costs-the-rig-2026-12-16"></a><img src="../design/readme_art/heads/droplets/what-it-costs-the-rig-2026-12-16.gif" alt="What it costs (the rig, 2026-12-16)">

The same scripted fight on `TestRig/maps/rig01.wad`: eight monsters standing still, 700 hitscans in 10 seconds, three
kills (`tools/rigtest/fight`). Times are from an x86 rig with no JIT; a Quest is slower, the ratios are what count.

| | Droplets 1.3.1 | RSQ Droplets | No blood mod |
|---|---|---|---|
| Actors at the fight's peak | 455 to 460 | 25 to 27 | 52 |
| Thinker time a tic, mid fight | 0.53 to 0.93 ms | 0.01 to 0.1 ms | 0.02 ms |
| Blood script a tic, mid fight (hits + handler + painter) | in the thinker time | about 0.07 ms | none |
| Actors left after the fight | 118 to 122, still ticking (0.08 to 0.10 ms a tic) | 20 to 22, five to seven of them tiles | 15 |
| Marks kept | about 105 (what the corpse queue holds, plus the floor splats that never join it) | all 1,500 | none |
| Script errors at start | 8 (replaced classes that are not loaded) | none | |

A hit costs about 0.026 ms of script (7.5 line traces, 9 particles, 3 marks).

With Brutal Doom 22 and RSQ Optimization (2026-12-17, six monsters stood in front of walls, 600 hitscans): 177 hits,
101 big splats on the walls behind, 551 wall marks, no particles; 0.029 ms of script a hit, and four tile actors more
at the fight's peak (115 against 108 with Stand Aside). The painter drew about 19,000 rectangles
over the fight; each is a draw call into the canvas, capped at Paint Speed (120) a tic.

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/droplets/limits.gif" alt="Limits" height="44">

- What the painter's draw calls cost on a Quest's GPU is not measured: lower Paint Speed if a big
  fight stutters.
- Needs the game's custom shaders (on by default). It works with the lite shader on. With `gl_customshader` off it was
  not verified.
- No marks on liquids, slopes or 3D floors, or on the open middle of a two-sided wall.
- Doors and lifts: a tagged floor keeps its own tile so its blood rides with it, a ceiling tile follows its ceiling,
  and a wall face that belongs to a moving sector hides while that sector is away. The rig map has no movers, so none
  of this has been watched.
- Wall marks were checked by eye against the trace's coordinates, not measured.
- Not rebuilt from Droplets: giblets, Chunky Mode, Ludicrous Gibs, the underwater blood cloud and the blood fog on
  liquids.
- A net game was not run. Where blood lands is the same on every machine; how many drops a far hit shows is each
  machine's own.

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="tools"></a><img src="../design/readme_art/heads/droplets/tools.gif" alt="Tools" height="44">

- `tools/gen_stamps.py`: Droplets' art to `zscript/rsdr/stamps.zs` (67 shapes, 1,047 rectangles) and a preview.
- `tools/gen_data.py`: the canvases, skins, materials and model frames for 48 tiles, the quad, the particle textures.
- `tools/rigtest/`: the fight, the placement probe and the commands that made the numbers above.
- `build.sh`: packs `RSQ_Droplets.pk3`.

<p align="center"><img src="../design/readme_art/mods/droplets_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/droplets/credits.gif" alt="Credits" height="44">

- **Josh771 (SidDoyle):** Droplets. The floor and ceiling shapes are cut from Droplets' art, and the drips are Droplets' sounds.
  Droplets' own credits: Doom 3 blood decals uploaded by Ghastly_Dragon; the floor-offset trick from Nash Muhandes.
- **Stiegi:** Nice Blood On The Walls HQ (Environmental_NiceWallBlood 3.05). The wall splats and three of the run
  strands are cut from its pictures (`tools/art/nicewallblood`).
- **presidentkoopa:** the series and the engine survey that pointed at canvases.
- **QuestZDoom** (Emawind and Team Beef): the engine.

Written from the code and the rig runs of 2026-12-16.
