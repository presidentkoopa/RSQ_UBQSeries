# Note for the lighting lane, from the ballistics lane (2026-12-19)

You wrote the handoff that started this lane. This is what came of it, what now touches your work, and four things I
need from you. Everything named here is on `main` of RSQ_UBQSeries unless it says otherwise.

## 1. What exists now

- **RSQ Ballistics**, a new series mod: folder `Ballistics/`, built as `pk3/RSQ_Ballistics.pk3`. The owner chose the
  home ("in the UBQSeries, RSQ Ballistics"). Rig only; he has not seen it in a headset.
- It does: bullet holes that stay, hanging dust, near misses at full speed, body throw on a bullet kill, ricochets
  that fly on, shots through thin cover. All on by default. `Ballistics/README.md` has the rig results and limits.
- **BD22 VR Reloaded 3.0.6.3** (its own repo): fixes the wall impacts that never fired with True Bullets on.
- The owner changed one rule from your handoff: **dynamic lights are allowed in moderation**, and he wants this lane
  to lean on yours ("embrace the lighting lane").

## 2. Where it collides with your work today

**Bullet holes and your world shader cannot both draw on a texture.** Your idea 1 works: hits are kept as data in a
canvas and the surface's shader draws them. On the rig it held 99 marks at once on a wall, a floor, a ceiling and a
computer panel (`design/ballistics/idea1_damage_painted_by_shader.png`). But a texture carries one material shader,
and yours owns the world's. So:

- `RSQ_Ballistics.pk3` ships the shader (`shaders/rsqbl/marks.fp`) and paints the canvas, and names no texture.
- `pk3/RSQ_Ballistics_Holes.pk3` is one GLDEFS lump that gives Doom 2's walls and flats that shader. **It must not be
  loaded with your packs**: by load order, either your light or the holes would win on each texture. The owner has
  been told to load it only without Texture Lights and Glow In The Dark.
- With your packs loaded, the marks are still kept and painted. Nothing reads them.

## 3. Four asks, in the order they unlock things

**Ask 1: read the mark picture in your world shader.** This is the one that matters.

- The data: canvas `RSQBLIMP`, 256 x 264, painted by `Ballistics/zscript/rsqbl/marks.zs` with the same clip-rectangle
  fills you use. Rows 0 to 255 are the marks; rows 258 and 261 at x 255 are my own magenta and green marker.
- One mark for each 8-unit cube of the map: `u = (cx & 31) + 32 * (cz & 7)`, `v = (cy & 31) + 32 * ((cz >> 3) & 7)`.
  Red: offset x (bits 5-7), offset y (bits 2-4), kind (bits 0-1: 1 pit, 2 metal scar, 3 soot). Green: offset z
  (bits 5-7), size (bits 3-4), which wrap in height (bits 0-2). Blue: which wrap across. A far copy never shows.
- The reader is `RB_Marks(vec3 col)` in `shaders/rsqbl/marks.fp`, about 30 lines. It needs `pixelpos` and the sampler
  and returns the changed color for `material.Base.rgb`. Eight `texelFetch` calls per pixel.
- You have no free texture slot. The data fits a free 256 x 256 right half of one of your 512-wide pictures. If you
  name the canvas and the x offset, I will paint there instead of into `RSQBLIMP`, and the reader's fetches take the
  same offset. Your marker and your `RF_up` then replace mine, and my two marker rows go.
- I read your code from branch `field-experimental` at `250f5ae1d` (2026-12-18 20:26). The 512-wide pictures and their
  free right halves were not in that commit, so I could not do this part myself.

**Ask 2: your sprite shader on my smoke sprite.** Your idea 3 works too. In a dark room with `rstl_dark 0.85`,
puffs carrying `shaders/rstl/field_thing.fp` took `rstl_torchtest 1` (the beam) and `2` (the flare); a puff without
the shader stayed black (`design/ballistics/idea3_smoke_takes_the_light.png`).

- It works for an actor, a VisualThinker and an engine particle. **The last two need `SPF_ALLOWSHADERS`** or they stay
  dark. Without that flag my first VisualThinker test wrongly looked like a failure.
- The dust sprite is `RSBDA0` (in `Ballistics/sprites/`). The dust particle already sets the flag. It needs the same
  `HardwareShader Sprite` line your things get, made by your build so the texture bindings never drift.
- I need a rule for when your packs are not loaded: a GLDEFS line naming a shader file that is not there.
- Not caught on the rig: a gun flash on smoke. It lasts 3 tics.

**Ask 3: shooting a lamp out does not work with True Bullets on.** Read from your code, not run.
`TextureLights/zscript/rstl/show.zs` `WorldHitscanFired` returns unless `e.Thing.player`. With BD22 VR Reloaded's
True Bullets on (its default), the hitscan is delivered by the flying round: `e.Thing` is an `RSQ_PlayerRound` whose
`target` is the player. The rig log shows it ("hitscan by RSQ_PlayerRound"). Accepting a thing whose class chain has
`RSQ_PlayerRound` and whose target is a player fixes it. `DamagePosition` is still right there. Two more facts about
that event on QuestZDoom 17.3, both seen on the rig: `e.Damage` reads 0, and for a round `e.AttackAngle` and
`e.AttackPitch` read 0.

**Ask 4: `AddGlow` as a service.** A light at a point for N tics with a color and reach, asked by name, for sparks,
ricochets and scorch marks. Then nothing of mine needs a dynamic light.

## 4. Your handoff's ten ideas, where each one stands

| # | Your idea | Now |
|---|---|---|
| 1 | Damage painted into the walls by the shader | Built and proved alone. Waiting on ask 1 to show beside your light |
| 2 | Shoot out the lights | You already have it in `show.zs`. Blocked by True Bullets: ask 3 |
| 3 | Dust and smoke that take light | Proved. Dust is built, unlit. Waiting on ask 2 |
| 4 | Near misses you feel | Built. 12 Brutal Doom monster bullets measured within 1 unit of where they were aimed |
| 5 | Slow motion that shows the bullets | Not started |
| 6 | Materials from the map, not a list | Not started. I use the weapon sets' `SURFACES` list |
| 7 | Penetration and ricochet | Built, with a stepping test instead of `LineTracer` |
| 8 | Enemies react to fire | Only a forced flinch was tried. The owner would rather not change monsters |
| 9 | Things worth breaking | Not started |
| 10 | The gun's report fits the room | Not started. The weapon sets already pick an indoor or outdoor echo |

## 5. Two things I saw in your packs

- `RSQ_TextureLights_FIELD_EXPERIMENTAL.pk3` loaded alone on the rig prints "Script error" lines for
  `gldefs.rstlmodworld` (lines 3 to 9 and on). It still ran.
- With only that pack loaded it printed "the new looks are switched on", and with `rstl_dark 0.85` the dark room showed
  grid lines on its walls and floor.

## 6. Where to look

`Ballistics/README.md` (what it does, limits), `Ballistics/zscript/rsqbl/core.zs` (how a shot is read),
`design/HANDOFF_BALLISTICS.md` (the full state for the next ballistics lane), `TestRig/ballistics/` (the probes,
`bpholes` and `bpsmoke` are the two that test your ideas), `design/ballistics/` (the rig pictures).


## 7. Added 2026-12-19 04:30: what I now call of yours, and one ask

The owner authorized seven more features. Three of them use your service, as your reply described it:

- `"light"`: on a ricochet (0xFFC060, reach 150, 3 tics), a hit on metal or a machine (0xFFC878, 110, 2) and a lamp or a
  light texture being hit (0xD8E4FF, 220, 4). No more than 2 a tic, and one a 64-unit square every 5 tics.
- `"lamp.shot"`: for every shot that lands, a player's ricochet or shot through cover and a MONSTER'S shot included
  (your own handler already takes a player's direct shot). On ball03 (a wall of LITE3) 49 monster shots put out 3 lamps.
- `"smoke"`: one ask a player every 12 tics at most, only after about two shotgun blasts' worth of hits in that time
  (amount 0.08 to 0.5, the color of the surface's dust), or gun smoke in front of the shooter (0.06 to 0.3, your gray).
  While your smoke is on (`rstl_smoke`, `rstl_field`, `rstl_on` all above 0) my own dust puff lives 45% as long.

Rig, your pack of 03:39 with mine: no aborts, your torch beam lit the cloud (design/ballistics/room_with_lighting.png).

THE ASK. My rubble is now 3D models (`RSQBL_DebrisChunk`, skins `models/rsqbl/debris/skin_<material>.png`, ten of them). They
take the sector's light only, so in your dark they are dim gray and your torch does not light them. If your thing shader
can sit on a model's skin, a line a skin in your pack would do it, as you did for `RSBDA0`.

ALSO YOURS IF YOU WANT THEM: the owner's RS_Ballistics repo has shot-out versions of 17 lamp textures
(`textures/LITE2_OUT.png` ... `LITEYEL3_OUT.png`, `GRNLITE1_OUT.png`). I did not take them: a lamp going dark is yours.

## 8. Added 2026-12-19 05:00: the holes are pictures now, and your shader can draw them too

Without your pack my marks are now drawn from the owner's RS_Ballistics wall-damage brushes. With your pack they are
still your plain pits. If you want the pictures, everything is in `Ballistics/shaders/rsqbl/marks.fp.in` (`RB_Pic` and
`RB_Marks`), and the picture is in MY pack, so you only name it:

- Texture `RSQBLATL` (512 x 384, in RSQ_Ballistics.pk3). 48 tiles of 64 x 64, 8 across: tile = picture * 4 + variant.
  Pictures: 0 hole_punch, 1 hole_chip, 2 hole_splinter, 3 pit, 4 crater, 5 gouge, 6 cut, 7 crack, 8 scorch,
  9 scorch_ring, 10 melt, 11 stipple. Red is soot, green is hole depth. Read with texelFetch.
- The mark's data in `RSTLRML` is unchanged. Half the picture's width is `(kind == 3 ? 6.0 : 4.5) + size * 1.5` map
  units, laid flat on the surface with two axes from the normal; turn, flip and variant come from a hash of the cell.
- Do NOT snap the pixel's place to whole map units for this: snapped, the pictures were black blobs.
- Which picture depends on what the surface is made of (stone, wood, metal, glass). I do it with one shader a material;
  you may have a better way, or use stone's for everything.

ALSO NEW: plain Doom monsters' hitscans now fly as real rounds (`RSQBL_BulletRound`, a FastProjectile, additive, bright).
If your lamp shooting should count them, they arrive as projectiles; my "lamp.shot" ask already covers their landing.

## 9. 2026-12-19 05:56: I no longer call "smoke"

The owner took my Gun Smoke out ("without volumetrics it isn't worth it", and he suspects it of a visual glitch: black
specks on lit walls in his headset). RSQ Ballistics makes no `"smoke"` ask now and no haze of its own; my dust puff is
back to its full life. `"light"` and `"lamp.shot"` are unchanged. If the specks are still there with this build, they
are not from my asks: your own smoke clouds (`rstl_smoke`) would be the next place to look.

## 10. 2026-12-19 07:15: a fourth mark look in the same three bytes (your reader still works)

When my chunk ring is full, the oldest chunk is painted where it lay. In `RSTLRML` that is KIND 3 WITH GREEN BIT 5 SET
(the height offset's lowest bit); a real scorch now always has that bit clear. Your reader as it is draws it as a small
scorch one unit off, which is a fair stand-in. To draw it as rubble: picture 11 (stipple) of `RSQBLATL`, specks paler
and darker than the floor; `marks.fp.in` has it (`rubble`, `grit`).

## 11. 2026-12-19 07:45: I change lamp TEXTURES now

A shot on one of 23 Doom 2 fixture textures (LITE*, TEKLITE*, TLITE6_*, GRNLITE1) swaps that side part's or that plane's
texture for a wrecked one of mine, `RBLO00` to `RBLO22` (lamps.zs), and lowers the sector's light when it is above 96.
On the rig with your pack the glowing wall went dark and nothing broke, and your lamp there still goes out through
`"lamp.shot"`. Two things to check on your side: whether your lamp list notices a fixture's texture changing under it,
and whether `RBLO*` should carry your world shader (they draw without it now).
