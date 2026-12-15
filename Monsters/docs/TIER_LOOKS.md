# RSQ Monsters: Tier Looks (was RSQ FX Lab: Enemies)

Folded into the monster packs 2026-12-15 (owner: "FX Lab Enemies needs to be put into the monster packs"). **A number per
monster in its tier shader**: stock QuestZDoom 17.3 has no per-actor shader uniform, so RSQ Monsters sends one through the
monster's own sprite, a lean of a fraction of a degree that its tier shader measures back. Every look below rides on it.

Where it lives now:
- the handler, the RS sprite bus and the hit flash: `Monsters/zscript/rsqlt/` (in RSQ_Monsters.pk3)
- the rows: RSQ Monsters' own page (Hits, Tier Looks, Per-Monster); the master switch and Material Shaders on its Test and Debug page
- each tier's shader and a material block per painted living frame: in that tier's `RSQ_BDXMTiers_<Colour>.pk3`, written by
  `tools/build_monster_art.py` from `Monsters/tools/tierlooks/` (a material that names a frame that is not loaded always prints
  an error, so the blocks travel with the frames). With RSQ Monsters' Tier Looks off, or no code sent, the shader draws stock.
- `python3 Monsters/tools/tierlooks/build.py` rewrites `zscript/rsqlt/dead.zs`; `python3 tools/build_monster_art.py` rebuilds the tier packs.

## Switches

Options > Radiant Silvergun Options > **RSQ Monsters**. Every row is On/Off and live.

| Row | Cvar | Default | What it does |
|---|---|---|---|
| Tier Looks (Test and Debug) | `rsqlt_on` | On | Everything: the hit flash, the twelve tier looks, the channel |
| Hit Flash | `rsqlt_flash` | On | The hit flash (white, squash, tier colour) |
| Green .. White (12 rows) | `rsqlt_t_<colour>` | On | Each tier's look |
| **Per-Monster Looks** | `rsqlt_x_bus` | On | Leans each near tier monster a hair so its shader knows which monster it draws. The four rows under it need it |
| **Own Clock** | `rsqlt_x_clock` | On | Each monster's look runs on its own clock: a pack stops pulsing in step |
| **State Looks** | `rsqlt_x_state` | On | The look follows what the monster does (table below) |
| **Shader Hit Flash** | `rsqlt_x_flash` | On | The tier shader draws the hit flash: a burst where the shot landed, then a ring of its tier colour. Opaque, depth-correct, brightmaps (eyes, fire) stay lit. The squash stays. Only on a frame that carries a tier material (RSQ Monsters' painted art); a Colourful Hell body, an EX boss, a kit frame with no art, or a frame that loses its art mid-flash gets the stencil flash. Off: the stencil flash as before |
| **Tier-up Wipe** | `rsqlt_x_wipe` | On | A monster that steps up the ladder: for a third of a second the top half of its body shows as a hologram above a burning line in its new tier's colour |
| **Arcade Finish** | `rsqlt_x_arcade` | Off | On top of every tier's own look: a hard one-texel outline in the tier's own colour, stepping through four shades of it that crawl up the outline like Doom's cycling flats (Gray's stay still). The shader hit flash's ring steps out through Doom's fire colours, white to red |
| **Channel Debug** | `rsqlt_x_debug` | Off | Tints each monster by the number its shader reads (a colour per code). A pixel that reads badly is left untinted |
| Material Shaders | `gl_customshader` | engine | The engine's switch for every material shader. Restart to apply |

### State Looks

| Tier | On while | Look |
|---|---|---|
| Red | berserk: at half health, or once hurt into pain (RSQ Monsters' own Rage rule) | the heart races, the whole body runs hot |
| Brown | a heal it gave just went out (an ally near it got health back) | a wide bright green ring and a green wash |
| Gray | always: by how much health is gone (8 steps) | new cracks open, the deep ones glow like a kiln |
| Abyss | its second life (it died and rose) | a second phase band sweeping up, the body half gone |
| Blue | winding up an attack | the charge: arcs always on, the body hums |
| Green, Purple, Cyan, Yellow, FireBlu, Black, White | winding up an attack | the tell: acid boils over, veins flare, ice spreads, fire climbs to the chest (never the face), flames run inside, embers flare, white lights up |

`preview_tiers.png` (next to this pack's build) is a contact sheet drawn by the real shaders on a real GPU: each tier
as it is, with Arcade Finish, state on, both halves of the hit flash, the tier-up wipe and Channel Debug.

## What to look at first in the headset

1. Turn on **Channel Debug** and walk up to a pack of tier monsters. Each should wear a steady tint of its own. Specks
   of untinted skin, or tints that flicker as you turn your head, mean the read is off: say where.
2. Debug off. Stand by a pack of Reds: their heartbeats should be out of step (Own Clock).
3. Hurt a Red past half health: its look goes full blast and stays.
4. Shoot a Blue, Purple or any tier: a white burst at the hit height, then a ring of its colour, and its eyes stay lit.
   Head shots burst cyan from the head.
5. Look for the lean: at most 2.33 degrees, pivoting at the feet.
6. Arcade Finish on in a fight: every tier keeps its own look inside the outline.

## The channel (reusable anywhere a sprite has a material shader)

**Sending.** The handler sets `+ROLLSPRITE` and `+STRETCHPIXELS` (without it the engine shrinks a rolled sprite,
hw_sprites.cpp:1082) and leans the monster `(1 + code) x 0.15` degrees, so a monster it owns always leans. The lean
carries two more bits: the side it leans to is Arcade Finish, and half a step more is Channel Debug. So no switch
of this pack's own is written anywhere but on the monster: items, decorations and every other sprite are never
touched by Arcade Finish or Channel Debug, in any combination. It holds `+INTERPOLATEANGLES` off while it owns the monster,
because an interpolated roll would land between two codes for a frame (hw_sprites.cpp:917-920).

**Reading.** The engine rolls a sprite in its own plane, inside a stretch of 1.2 in y, then turns it to face the
camera. So in the world, the sprite's v axis is `up + 1.2 x tan(roll) x uh`, where uh is the sprite's own horizontal
axis. A line on the screen and the eye make a plane. The line of constant u through the pixel is the sprite's v axis,
and the line of constant v is its u axis. Their screen directions come from `dFdx`/`dFdy` of `vTexCoord`, which are
small, exact numbers. Each plane's normal is `E x (s, 0)`, with `E = ViewMatrix x pixelpos`. The transpose of the view
matrix carries it back to the world; that holds although the view stretches world y by 1.2 (hw_drawinfo.cpp:422).
Then:

- `uh = normalize(up x Nu)`
- `tan(roll) = -Nv.y / (1.2 x Nv.uh)`, plus one refinement step.

It needs no viewport size: QZD's `uViewHeight` is the software view height (hw_drawinfo.cpp:169), not the eye
texture's. It does assume square pixels. Mirrored frames give the same lines and so the same answer.

Two details make it exact up close:
- **The gradient of u at this very pixel.** A plain `dFdx(vTexCoord)` is measured up to half a pixel away. But
  `u x gl_FragCoord.w` and `gl_FragCoord.w` are affine on the screen, so their differences are exact, and the quotient
  rule gives the gradient at the pixel.
- **Where the constant-v plane goes blind.** On the eye's own level, the line of constant v runs level with the eye, so
  its plane cannot see uh. There the shader takes uh from the horizontal part of `dP/du` (from `dFdx(pixelpos)`). That
  is noisy up close, but it only reaches the answer at second order.

**Precision on a real GPU** (`tools/gpu_check.py decode`):
- **Setup:** the generated shader, unchanged, running on Mesa llvmpipe. The quad is built with the engine's own sprite
  and view matrices: 16 to 3000 units, map coordinates to 12000, pitch from -35 to 20, head roll ±10 and ±35 degrees
  off-axis.
- **Code alone:** at the Quest 3 eye size (1832 x 1920), 99.93% of pixels read exactly the code sent.
- **Code, finish side and debug half step together:** at half that size, 99.7% of pixels read all three right.
- **The misses:** scattered pixels at touching range (16 to 24 units).

**In the engine.** `engine_frames.png` is the real QZD 17.3 rig (freedoom2, RSQ Monsters, the twelve tier packs,
Score, SlowMo, Miniboss, this pack), with a row of imps drawn from the painted art by a test-only pack
(`tools/RSQLT_RigTest.pk3`, never shipped). It shows every tier with the finish, the state looks, the finish off, both
halves of the hit flash, the wipe, and Channel Debug telling two codes apart.

The float32 simulation with the engine's matrices is `sim/roll_decode_sim_engine.py`.

**Rules.**
- Take the derivatives first in `SetupMaterial`, before any branch or discard.
- Code 0 is no lean, and draws exactly as before.
- Let go when anything else changes the roll.

**Packing.** An owned monster leans `(1 + code)` steps, with code 0..14. A monster the bus does not own leans 0 and
draws exactly as before (Arcade Finish off, no debug).

| Code | Meaning |
|---|---|
| 0..7 | bits 0-1 clock phase (a quarter of the tier's period each), bit 2 state. Gray: 0..7 is the crack level instead |
| 8, 9 | hit flash, head shot: first two tics, last two |
| 10, 11 | hit flash, upper body |
| 12, 13 | hit flash, lower body |
| 14 | tier-up wipe: the new tier half way up |

Two more bits ride the lean itself:
- **Side:** the "on" side means Arcade Finish is on.
- **Half step:** half a step more means Channel Debug is on.

At most `(1 + 14 + 0.5) x 0.15 = 2.33` degrees of lean.

**Who owns it.** One handler owns the channel. It takes every living tier monster within 8192 units of a player that
is drawn plainly and that nobody else is rolling. There is no cap (BUS_MAX 0); set BUS_MAX to cap it to the nearest. The hit flash writes through it. It lets go when a
monster dies (its roll and flags are put back), when another mod changes its roll or `+ROLLSPRITE` (hands off for 3
seconds), when it falls out of the nearest 48, when a switch goes off, or when the map ends. Everything is saved with
the game.

## Known limits

- A player who sets `gl_billboard_mode 1` tilts sprites toward the camera, and the read goes off.
- Distance Grab, Melee and RS_Zombieman roll monsters. While they do, the channel steps back from that monster.
- Past 8192 units a monster wears the shared look, as before.
- At touching range (16 to 24 units), a few scattered pixels can read one code off: a speck of another clock, or of
  the other half of the hit flash.
- A kill flash stays the stencil: a dying monster is on its death frames at once, and those are drawn stock.
- Spectres and other restyled monsters are not owned. Translucent at full alpha counts as plain: RSQ Miniboss's built-in
  Champions puts every monster on that style as it spawns.
- The channel takes only a monster whose frame carries a tier material (RSQ Monsters' painted art); Colourful Hell
  bodies and EX bosses are never leaned.
- A live RSQ Miniboss Boss gets no squash: Miniboss resizes it from its current scale (ceiling fit, SPLITTER). Any other
  scale change during a flash wins, and the flash lets go without writing.
- Tier colours (the shader flash's ring, Arcade Finish, the tier-up wipe, the stencil flash's tier tics, and the White,
  FireBlu and Black looks) are RSQ Monsters' ladder colours.
- RSQ Monsters' Rage, Brown heal and Abyss rise are recognized by their effects (health, pain, revive), not read out of
  RSQ Monsters' other code.
- The twelve tier rows are sent as a code in each sector's additive sprite colour: a bit set per tier whose look is on
  (since 2026-12-15; before, a bit per tier off). 0 means nothing sent, and the shaders in the tier packs draw stock.
  While any tier is on, other sprites in the map are lifted by at most 15/255 near black. Arcade Finish and Channel
  Debug never touch the sector colour.
- A monster the bus does not own (past 8192 units, restyled, or rolled by another mod) shows no Arcade Finish whatever
  its switch says, and no debug tint.
- Single player, like the rest of the series: the shader flash checks this machine's `gl_customshader`.

## Room Glow (with Glow In The Dark, experimental)

Row **Room Glow**, on by default. With the experimental Glow In The Dark loaded (its Neon page row "Monsters Take the
Glow" on), every tier monster is lit by its room's floor glow: a band of that colour from the feet up, 64 units like
GITD's wall band, fading in hard steps. GITD tints every sprite in a room a quarter of the way toward the room's glow
(the sector's sprite colour); the tier shaders take that plain tint back out of their own frames (half stays as the
room's ambient) and draw the band instead. Blue's lowest bit marks the colour as GITD's, red's lowest bit carries this
row. Without GITD, nothing changes.
