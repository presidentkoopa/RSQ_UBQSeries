# RSQ FX Lab: Enemies (was RSQ Looks Test) (`pk3/RSQ_FXLab_Enemies.pk3`)

A test pack for two ideas from `lab/model_looks/ideas/IDEAS.md`: **#1 Hit flash** and **#8 A shader per tier**. Shipped
mods are not changed. Build: `python3 build.py`.

## Load order

Load it **last**, after the series pk3s, RSQ Monsters and the twelve `RSQ_BDXMTiers_<Color>.pk3` packs:

```
Brutal Doom 22, BD22 VR Reloaded, ...the RSQ series..., RSQ_Monsters.pk3, RSQ_BDXMTiers_*.pk3 (all twelve), RSQ_FXLab_Enemies.pk3
```

The tier looks point at the painted frames inside the tier packs. A tier pack that is not loaded gives a console line per
frame it misses ("Material definition refers nonexistent texture") and that tier has no look.

## Hit flash (every monster, any set)

| Tic | Hit | Head shot | Kill |
|---|---|---|---|
| 0 | white silhouette, squashed (1.08 x 0.92) | cyan silhouette, squashed | white silhouette, squashed |
| 1 | its own art, squashed | cyan silhouette, squashed | white silhouette |
| 2-3 | its tier color as a silhouette (when RSQ Monsters names a tier) | tier color | back to normal |
| 4 | back to exactly what it was | same | |

- The tier comes from RSQ Monsters' `RSQMN_RosterService` ("tier"), and the head shot from RSQ Score's verdict through the
  same service ("headshot"). Both are asked by name. With neither loaded you get the white flash and the squash.
- A new hit during a flash restarts it. The look saved before the first hit is the one put back.
- A corpse never flashes: a body already dead before the hit, or a piece out of a dead body (RSQ Monsters' `RS_BDHue`).
  A monster that dies during a hit flash without a killing hit is let go at once.
- Spectres (fuzzy), translucent or additive monsters, and monsters another mod has restyled get the squash only, and their
  style is never touched. If anything changes a monster's style or scale during its flash, that change wins.
- One list in one event handler, no thinker per hit, no new sprites. It is safe to save mid-flash.

## Tier looks (material shaders on the painted tier frames)

Each color's painted LIVING frames (`rsrecolour/<color>/*.png`, drawn through RSQ Monsters' `RS_BDArt` picnum) get a
GLDEFS material block with that tier's shader: 71,400 blocks in all (about 5,950 per color, down from 12,500). Every
monster in that color gets the look with no per-actor work.

**Dead monsters are drawn stock.** A material shader belongs to a texture, so the build leaves out every painted frame
that only dying, dead or corpse states draw: Death / XDeath / Death.* / Crush / Raise, burn and freeze deaths, gibs,
the player's fatality frames, and Brutal Doom's pieces out of a body (Dying*, LastStand*, Burning*, slumped corpses). A
frame a living state also draws keeps its look. `death_frames.py` works this out from Brutal Doom 22's and XMVE's
DECORATE into `death_frames.txt` (run it again when the tier art gains families; how it decides is at its top). Frames
no state draws follow the Doom convention: they go with the nearest frame letter below them, so frames after the death
letters are death frames. Effects snap to the sprite's own texel grid, so they read as painted pixels. Brightmaps (eyes, fire)
still work, and the recoloring looks leave brightmapped pixels alone. A hit-flash silhouette is drawn plain.

| Tier | Look |
|---|---|
| Green | **Acid**: glowing drips run down the body in thin columns, and the light parts glisten. |
| Blue | **Zap**: two jagged arcs with white-hot cores jump across the body in bursts, and the outline crackles. |
| Purple | **Plasma Veins**: violet-pink veins crawl over the darker skin, with a pulse running up them. |
| Cyan | **Frost**: ice patches creep over the body, with a bright frost front, a frosty rim and glinting crystals. |
| Brown | **Healing Pulse**: a green heartbeat rim, and a healing ring that swells out from the chest. |
| Yellow | **On Fire**: flames lick up the lower half (the face stays clear), orange to white-hot. |
| FireBlu | **Twin Flame**: a flickering rim, orange fire on one side and blue on the other. |
| Gray | **Stone**: desaturated, gritty, with dark cracks. No glow and no motion. |
| Red | **Rage**: a two-thump heartbeat pumps red light through the red parts, the veins flare and the outline burns. |
| Abyss | **Phasing**: violet scanlines crawl up, and a phase band sweeps down and screen-doors the body (texel dither, no blending, the same holes in both eyes). Stars twinkle in the dark parts. |
| Black | **Smolder**: darker, with a smoky violet-black rim and slow ember veins. |
| White | **Boss Gold**: a pulsing gold rim and warm light, with a glint sweeping across every three seconds. |

Cost: no extra textures. Empty sprite texels return at once. Opaque texels do some hash noise, and the rim looks (Blue,
Cyan, Brown, FireBlu, Red, Black, White) make 4 extra reads of the frame for the outline.

## Switches

Options > Radiant Silvergun Options > **RSQ Looks Test**

| Row | Cvar | Live? |
|---|---|---|
| Looks (master) | `rsqlt_on` | Live: the hit flash and all twelve looks |
| Hit Flash | `rsqlt_flash` | Live |
| one row per tier | `rsqlt_t_<color>` | Live |
| Material Shaders (engine) | `gl_customshader` | **Restart the game.** The engine picks a texture's shader once, when it is first drawn. |

**How the tier switches are live.** A material shader cannot read a cvar in stock GZDoom 4.14: cvar uniforms exist only for
post-process shaders, and shaders cannot be switched per actor. The handler instead writes the switches as a small code
into every sector's additive sprite color (`Sector.SetAdditiveColor`, sprite slot): 12 bits, at most 15/255 per channel.
Each tier shader reads its own bit from `uAddColor` and takes the code back out of its own pixels.

What that means in play:

- With everything on, the code is 0 and the map is untouched.
- While a tier or the master is off, other sprites in the map are lifted by up to 15/255 (6%, near-black only). The looks
  themselves are unaffected.
- A sector whose map sets its own sprite additive color (UDMF `coloradd_sprites`) is left alone, and the looks stay on
  there.
- With the master off, the shader program still runs on those frames. It returns before any of the look's work, so the
  frame-rate comparison is fair. For the true stock drawing path, turn off **Material Shaders** and restart.

## What stock can't do here

- No per-monster shader data. Every monster of a color shares one clock, so the drips and pulses move in step.
- The ColorfulHell set's own tier sprites (RSQ Monsters `sprites/monsters/<family>/T##`) are numbered per family, not per
  color, so they get no tier look in this test. Brutal Doom's and XMVE's painted frames do.
- The mockup's extras (echo copies, halos, smoke, particles, lights) are left out on purpose: this pack is shader only.
