# THE FIELD: where each pixel's work goes (shader read, 2026-12-19)

Read-only. Nothing changed. Branch `field-experimental` at ba60792188. Written by the shader helper of the optimization lane.

`design/OPTIMIZATION_LANE_HANDOFF.md` is NOT on the branch (checked after `git fetch`). I worked from FIELD_HANDOFF.md, the
sources and the task's list of ideas (1, 2, 3, 4, 6, 7). My numbers are my own counts from the code.

**In one line:** a wall pixel does about 91 reads of the field's pictures today and a sprite pixel about 33, on every layer
and in both eyes; a fight adds 50 to 250 more, mostly shadow walks and smoke. About a third of the idle reads, and most of
what sprites cost in a fight, can go with no change to the picture (section 1 A).

Paths below are under `TextureLights/` unless they start with `design/` or `zscript/`.
Sources: `tools/field/field.glsl` (F), `tools/field/torch.glsl` (T), `tools/field/dark.glsl` (D), `tools/field/build_field.py` (B).
Generated (never edit): `shaders/rsqne/wall.fp`, `floor.fp`, `wallk.fp`, `floork.fp`, `shaders/rstl/field_thing.fp`, `field_skin.fp`.

"Fetch" = one `texelFetch` / `textureLod` the field itself does. The engine's own texture and brightmap reads are not counted.
Settings below are the shipped defaults (CVARINFO.txt): Darkness 0, Wireframe World 0, Shadows 1, Lit Pixel Glow 1,
Neon Ledges 1, Neon Corners 1, Floor Edges 1, Line Glow 1, Blend Room Colors 1, Pixel Relief 1, Smoke 1, Dust 0.35.

---

## 1. The ranked list

"Picture" = what the owner would see. **none** = the same pixels (exact). **none visible** = differs by rounding only.
**possible** = a small change; must be shown side by side and offered as a switch. Hours are coding hours, not testing.

### A. Picture identical (do these first)

| # | Change | What it saves (fetches a pixel) | Picture | Risk | Files (sources only) | Hours |
|---|---|---|---|---|---|---|
| A1 | **Things: stop at an empty texel.** In the things' `SetupMaterial`, return before any field work when the texel's alpha is 0. The engine throws that pixel away after the shader (alpha test) or blends it as nothing. | Every transparent pixel of every listed sprite quad and model skin, every layer of overdraw: ~33 idle, 50–130 in smoke, down to 0. Sprite quads are often half empty. Flows into the 12 tier monster shaders too (build_tiers.py 21–26 copies this body; keep the `SetMaterialProps` line as it is, the script looks for it). | none | Low. Check the engine's alpha test line (main.fp:878 per survey 12 §7.1) and that no sprite style is drawn unblended without an alpha test. | F 1416–1428 (things' SetupMaterial) | 0.5 |
| A2 | **Things: skip the light where the engine's light is already full.** A sprite drawn at full brightness (fire, explosions, plasma, flares, lamps) gets `min(light + Bright, 1)`: anything added to Bright shows nothing. Test `RD_RoomLight()` ≥ 1 in all three channels; then skip `RF_All` (it is never below 0 on a thing: F 290 @ROOMNEG@ clamps). Skip `RF_Dark` too, but only when it would add nothing: Darkness and the director at 0 (x0/255, x40/252), or the thing's sprite colour not marked (`RD_Coded`, D 44–47; an unmarked thing at full light already gets k = 0, D 52). Keep Dust and Smoke (they change Base). field_thing and the tier shaders only: field_skin uses the light to tint (B 45). | ~26 of ~33 on every full-bright sprite pixel, in every layer. These are the biggest, most stacked sprites in a fight. | none | Low-medium. The clamp is already seen on the rig ("light added to full brightness shows nothing", FIELD_HANDOFF.md 87–89; survey 12 §7.1, main.fp:745–776). The engine helper should confirm Bright is added before that clamp. | F 1416–1428; D 12–25 (reuse RD_RoomLight), D 165–188 | 1 |
| A3 | **World: read the marker once, not twice.** `RF_Begin()` runs in Neon's part (B 155) and again in the wrapper (B 57). The second call also wipes the caches `RF_dynOk`, `RF_fldOk`, `RF_outOk`. So in every Wireframe World look (Lamps And Light, Lamps Only) **all of `RF_Dyn` runs twice**: moving lights, flashlight, flares, rings, pixel relief and every shadow walk. In Lamps Only `RF_Field` runs twice too. Split `RF_Begin` into "read the marker" and "reset", call each once. | Always 2. In Wireframe looks: the whole of our own light a second time: 8 idle, 60–300 on a lit pixel in a fight. | none | Low. `RF_ldir` and `RF_pool` keep the same values (checked: RF_pool is only set later in RF_Room). | B 54–57 and 155; F 46–55 | 0.5 |
| A4 | **Read the settings once (idea 1).** The same texels of the numbers' row 0 are fetched again and again: x3 five times (B 62, 68 RF_Cut, F 391 RF_Cut, B 79 RF_Cut, F 1411), x4 four times (B 67, 73, 75, 80), x40/row 252 three to four times (F 1388 twice via RF_Power, F 1364 after the reset), x18 twice (F 352, B 79), x17 twice (F 862, T 272), the marker four times (A3). Read the always-used ones once at the top into globals: marker (2), x3, x4, x5, x6, x17, x18, x40/252, x0/255 = 10 fetches. Leave the rarely-used ones (x10, x11, x12, x13) where they are. | Wall ~11, floor ~7, sprite ~2. Also lets the GPU issue them together instead of waiting on each before its `if`. | none | Low. Keep them as scalars, not vec3s, to hold down registers. | F (RF_Begin, RF_Cut, RF_Power, RF_Out, RF_All, RF_Neon, RF_Shadow, RF_Marks, RF_BlendGlow), T 272, D 167; B 62–80 | 2 |
| A5 | **Blend Room Colors: one palette read a sector.** `RF_BlendGlow` reads 5 places along the wall, each place 5 fetches (glf, gls, and three palette texels). Along most walls all 5 places are the same sector. Keep the last sector's three palette values; read them again only when the sector changes. | Wall with a glow: 26 → ~14 (−12). Every wall pixel of a glowing room. | none | Low | F 362–376 | 0.5 |
| A6 | **Same trick in `RF_Glow`, `RF_FlatCol`, `RF_TierAt` callers.** `RF_Glow` reads 4 texels, each glf/glc + gls + two palette texels. | Floor/ceiling: 16 → ~10 (−6). | none | Low | F 413–436, 672–687 | 0.5 |
| A7 | **Lit Pixel Glow: read the texture only where the brightmap is lit.** `RF_Halo` reads brightmap AND texture at 12 places. Where the brightmap sample is black the product is 0: skip that texture read. | Brightmapped textures: 24 → 12 + the lit samples (−~11). | none | Low. One small branch per sample; neighbours agree almost always. | F 307–312 | 0.5 |
| A8 | **Ledges: no ceiling read where the floor picture says "wall".** glow.zs paints "inside a wall" and "unknown" identically in the floor and the ceiling picture (zscript/rstl/glow.zs 495–498, one `ts` for both). So when glf says wall/unknown, glc says the same: skip it. Same in `RF_EdgeHere`. | Wall: ~3 of the ~7 idle Ledge fetches; more near openings. | none | Low | F 576–593, 478–481 | 0.5 |
| A9 | **Cache the nearest corner.** `RF_Corner` (4 fetches) runs in RF_Upright and again in RF_Ledge (near a ledge) and RF_FlatEdge. Work it out once a pixel. | Near ledges −4. | none | Low | F 445–461, 496, 600, 706 | 0.3 |
| A10 | **Darkness on (Noir, Pure Black looks): RF_Room once.** `RD_Rooms` re-reads the same 4 room texels and 2 palette texels RF_Room just read, and for most bright rooms calls `RF_Room` a second time (D 76–91). Cache RF_Room's taps and result. | With Darkness > 0: −10 to −13 a pixel near bright rooms, −4 elsewhere. | none | Low | D 70–102; F 223–293 | 0.7 |
| A11 | **Smoke: read the sun only when a cloud is hit; one bounding ball for all clouds.** `RF_Smoke` reads x10, x11 and x1 before it knows any cloud is on this line (T 304–308), then 3 texels per cloud before the hit test. (a) Move the sun reads after the first hit. (b) air.zs writes one more texel: a ball round all clouds; a line that misses it returns at once. | In a fight, on EVERY pixel (world and every sprite layer): ~21 → 2 where the line misses the smoke. | none | Low (a), medium (b: painter change in air.zs/field.zs and one texel of row 252) | T 293–331; zscript/rstl/air.zs, field.zs | 0.3 + 1.5 |
| A12 | **Things that cast shadows: one bounding ball.** `RF_ThingShade` reads 3 texels per caster (up to 8 = 24) for every light, every pixel, before testing the line. A ball round all 8 casters in one texel lets a light–pixel line that misses it skip the loop. | Per light per pixel: up to −24 where the line misses the casters. | none | Medium (painter change: zscript/rstl/air.zs BlockersTick, field.zs 506–511) | F 1226–1249 | 1.5 |
| A13 | **Glow's floor/ceiling amount read on walls for nothing.** `RF_Glow(rfn, texelFetch(x4))` fetches x4 then returns on a wall. Folded into A4. | Wall −1 | none | none | B 67 | — |
| A14 | **Small ALU.** `pow(x, 12.0)` in the neon pulse (F 1092) → `x2=x*x; x4=x2*x2; x8=x4*x4; x8*x4`. `exp(-pow(y, 2.0))` in the beam ring (T 71) → `exp(-y*y)`. | ALU only, neon and beam pixels. | none visible (float rounding) | none | F 1092; T 71 | 0.2 |
| A15 | **Dust in sunbeams: one bounding test per window.** With a sunlit window near, `RT_Shaft` reads 7 texels for each of 4 windows on every pixel (T 205–212), world and things. A per-window ball (one more texel each, row 250–253 columns 56–63 look free) lets most lines skip a window after 1 read. | Outdoors in sun: ~28 → ~8 on most pixels. | none | Medium (air.zs ShaftsTick painter) | T 198–231, 270–287 | 1.5 |
| A17 | **Flashlight and flares: one read of each light's place.** `RT_At(x)` (3 texels) is read three times per beam pixel (T 56, 81, 82) and `RT_At(x + 1)` twice per flare (T 108, 119); the axis `RT_N` 3 more. Keep the first. | Per beam pixel −6, per flare in reach −3. | none | Low (the driver may already merge some; see the note under the table) | T 47–123 | 0.3 |
| A16 | **Bullet marks: skip when no mark is near.** With RSQ Ballistics loaded every world pixel within 900 units reads 8 mark texels (F 870–875). An occupancy bit per 64-unit column, kept in a free part of RSTLHDR, would skip them. Needs the ballistics lane. | Wall/floor −8 when Ballistics is loaded. | none | Medium (another lane's painter) | F 860–902 | 2–3 |

Note on A4, A9, A17: a GPU compiler may already merge two identical reads of the same texel when nothing lies between them.
It cannot merge reads that sit in different functions behind different `if`s, or work that a cache flag sends round again (A3).
So the counts above are what the code asks for; the measured gain of A4/A9/A17 may be smaller. A1, A2, A3, A5, A6, A7, A8, A10,
A11, A12 remove work no compiler can remove.

### B. A small change to the picture (show it first, ship it as a switch, default to the owner's choice)

| # | Change | Saves | Picture | Risk | Files | Hours |
|---|---|---|---|---|---|---|
| B1 | **No shadow walk for a light at the eye.** The flashlight on the helmet (FnF default Helmet, 4 cm behind the eyes) and your own shot flashes (22 units ahead of the hand, reach 250, 3 tics, a new one every 2 tics while you fire: zscript/rstl/events.zs 127–136) are walked like any light. Each shot also adds a smoke cloud (events.zs 137), which keeps RF_Smoke running on every pixel. From the eye, a shadow cast by a light at the eye hides behind what casts it (FIELD_HANDOFF.md 397 says the same). Skip `RF_Shadow` for lights within ~48 units of the eye. | Every pixel in the beam, every frame the light is on: ~35–65 per light per pixel (walk up to 40 steps × 1–2 fetches, F 1269–1297, plus RF_ThingShade up to 25). In a firefight with a chaingun the muzzle light is on nearly all the time. | possible: thin slivers of shadow beside pillar edges at close range | Low | F 1251–1299 (or the callers: F 160, T 81, T 119) | 1 |
| B2 | **Shadow walk ends sooner where the light is faint.** Skip the walk when `att` × the light's brightest channel is under 1/255. | Outer rim of each light: a few % of its area. | none visible | Low | F 156–161 | 0.3 |
| B3 | **Fewer shadow steps (40 → 24) or a coarser step near walls.** | Long rays: up to 40%. | possible: a ray that runs out of steps is lit (light through a far wall) | Medium | F 1268–1297 | 0.5 |
| B4 | **Walls and floors in separate programs (idea 6, the one variant that costs no new program).** wall.fp gets `#define RF_WALL`, floor.fp `#define RF_FLAT`; each compiles out the other's code (walls: RF_Glow, RF_FlatEdge, RF_FlatCol, RF_Wet; floors: RF_BlendGlow, RF_Upright, RF_Ledge, RF_EdgeHere, RF_Same). Saves no fetches (those branches are already the same for a whole surface) but a smaller program may use fewer registers and run more pixels at once. | Unknown; measure. | possible: a map that puts a wall texture on a floor (or a flat on a wall) loses the other kind's features on that surface | Medium | B 137–160 | 1 |

---

## 2. Counts per feature (question 1)

### 2.1 A typical WALL pixel (glow on the wall, no brightmap, no Ballistics, nothing near, nothing moving)

| Where | Fetches | Notes (source line) |
|---|---|---|
| Neon part: `RF_Begin` | 2 | F 53–54. 3 if the driver reads the canvas the other way up. |
| Neon part: `RF_BlendGlow` | 26 | F 352 x18, then 5 live places of 6 (F 362–376: j = −3 never has weight > 0) × (glf + gls + 3 palette). Up to 31. |
| Neon part: `RF_Blackout` | 1 | F 1138, off by default. |
| Neon part: `NE_Band` × 2 → `RF_Neon` | 0 | RF_Neon returns before any read when v = 0 (F 1083). On the seam line: +3 (x5, RF_TierAt 2) +1 x6. |
| Wrapper: `RF_Begin` again | 2 | B 57. See A3. |
| `RF_Marks` | 1 | F 862. +8 with Ballistics loaded (F 870–875), +up to 8 picture reads where marks are. |
| `RF_Power`, x3, `RF_Out` | 3 | F 1388, B 62, F 1364. |
| `RF_Halo` | 0 | F 304 (no brightmap). 24 on a brightmapped texture. |
| `RF_Glow` (argument x4) | 1 | B 67; returns on a wall. |
| `RF_Band(RF_Cut())` | 1 | F 1382; band cut is 0 by default so RF_Band reads nothing. |
| `RF_BlendBand` | 1 | F 391 RF_Cut. |
| `RF_All` | 26 | x3 1; RF_Dyn 8 (RF_Moving 4 × row 252, RF_Torch 1, RF_Relief 0, RF_Rings 3); RF_Room 4; RF_Field 8 (4 taps × light + heights, F 85, 90); RF_Power 1; RF_Sky 4. |
| `RF_Wet` | 0 | walls return at F 979. |
| `RF_Dark` | 1 | D 167; Darkness 0. |
| `RF_Upright` | 5 | x4 + RF_Corner 4 (F 453). |
| `RF_Ledge` | ~7 | x4 + ~3 texels pass the "close behind the wall" filter (F 574) × glf + glc. Near a ledge: ~25–35 (RF_Same 1–2 each, F 532, 541; RF_Corner 4, F 600; colour 3, F 613–617). |
| Line Glow | ~9 | x18 + RF_Cut (B 79), x4, RF_Post 4 + 1–4 pointer reads (F 753, 759). |
| `RF_Dust`, `RF_Smoke`, `RF_Haze` | 4 | T 272–273 (2), T 295, F 1063. |
| **Total** | **≈ 91** | +24 brightmap, +8 Ballistics. |

### 2.2 A typical FLOOR/CEILING pixel

Neon part 3 (Begin 2, Blackout 1; RF_BlendGlow returns before reading on a flat, F 351). Wrapper: Begin 2, Marks 1, Power/x3/Out 3,
RF_Glow 17 (x4 + 4 texels × 4, F 419–433), Band 1, BlendBand 0, RF_All 22 (Field reads light only on a floor: 4), Wet 2 (F 980–981),
Dark 1, FlatEdge ~11 (x8, RF_Corner 4, 4–8 edge texels, F 713, 719), Line Glow ~9, Dust/Smoke/Haze 4.
**Total ≈ 76.** +24 brightmap, +8 Ballistics.

### 2.3 A sprite pixel (field_thing.fp) and a model skin (field_skin.fp)

Begin 2; RF_All 26 (things read the heights too: F 87 onFloor is false for things); RF_Dark 2 (D 167 + RF_Out); Dust 2; Smoke 1.
**Total ≈ 33**, on every pixel of the quad including the empty ones (A1), and the same on a full-bright sprite whose light cannot
change (A2). The skin shader is the same program plus one tint line (B 45). Things have no shadow walk (B 30: `RF_Shadow` is a stub
that returns 1), no Halo, no Ledge, no Glow.

### 2.4 What fighting adds (per pixel, on top)

| Source | When | Fetches | Line |
|---|---|---|---|
| Moving light in reach (missiles: 190 + radius × 8, × 2.4 once burst, field.zs 374–375; a blast 400 × size for 14 tics, events.zs 63; your shot flash 250, events.zs 136) | each of up to 4 | +3 (F 152–153, 161) and on walls/floors **+ RF_Shadow**: 1 + RF_ThingShade 1 + 3 per caster (≤ 25) + a walk of up to 40 steps × 1–2 (typically 10–40) | F 144–166, 1226–1299 |
| Flashlight beam | each pixel in the cone | ~18 header reads (RT_B ×3, RT_At ×3 = 9, axis 3, bounce 3) + the same shadow walk | T 47–98 |
| Flares | each of up to 8 in reach | ~8 + the shadow walk | T 101–123 |
| Rings (blast, kill ping) | each of 3 | +3 (F 177–186) | |
| Smoke (up to 6 clouds; shots and blasts make them) | EVERY pixel, world and every sprite layer, while any cloud exists | ~21 even when the line misses every cloud; a hit cloud adds RT_Air (~10–25) and, with sun, RT_Shaft (~28) | T 293–331 |
| Pixel Relief | where our light lands | +x17, 5 texture reads (F 1319, 1328) | |

A wall pixel lit by two moving lights in a smoky room: ≈ 91 + 2 × ~55 + ~50 ≈ **250 fetches**. The shadow walks are the largest part.

### 2.5 Uniform vs per-pixel branches

- **Same for the whole frame** (a setting): every `amount <= 0` / `k <= 0` test. No divergence, but each waits on its fetch (A4 helps).
- **Same for a whole surface**: wall vs flat (`abs(n.y) < 0.7`), glow on this wall, brightmap present (`TEXF_Brightmap`), RF_LIQ.
- **Per pixel, mostly coherent**: inside a bright room's skirt (F 237), sky reaching (F 125), the 9-texel ledge filter (F 574),
  moving-light sphere edge (F 156), smoke cloud hit (T 320).
- **Per pixel, divergent**: the shadow walk's length (F 1269–1297). Its start is dithered by screen position (F 1267), so
  neighbouring pixels take different step counts and a GPU warp pays for the longest. This is the one loop where divergence is
  real and frequent.

### 2.6 Loop trip counts

RF_Moving 4; RF_Rings 3; RF_Torch beams ≤ 2, flares ≤ 8 (break on counts); RF_BlendGlow 6 (5 live); RF_Glow, RF_Corner, RF_FlatCol,
RF_FlatEdge, RF_Post 4; RF_EdgeHere, RF_Ledge 9 (~3 pass); RF_Marks 8; RF_Halo 6 × 2 samples; RF_ThingShade ≤ 8 (break when
empty); RF_Shadow ≤ 40 (data-dependent); RF_Smoke ≤ 6; RT_Shaft ≤ 4; RT_Air 2 + 8 + 4; RF_Caustic 3 (sin/cos, pools only).

---

## 3. Features that cost on every pixel when the answer is zero (question 2)

| Feature | Cost when it adds nothing | Early-out that exists | What could be packed, with no picture change |
|---|---|---|---|
| RF_BlendGlow | 26 on every glowing wall pixel, even where one room runs the whole wall | only "setting off" | A5 needs no new data. Further: a bit "one sector for 96 units along the walls here" would make it 2 fetches; no free bit is obvious (GLS red bit 7 = use line, GLF blue bit 7 = thin wall, GLC blue bit 7 = opening corner, all taken). |
| RF_Ledge | ~7 idle on every wall pixel | none before the texel loop | A8 (no new data). |
| RF_Halo | 24 on every pixel of a brightmapped texture | brightmap flag | A7 (exact). Further, a pre-test on a low mip of the brightmap (one read: black there means black within 8 texels) would cut most of the 24. **Only if brightmaps have mipmaps**: the engine helper must confirm; if a mip is missing the test would wrongly skip the glow. |
| RF_Upright | 5 | none | A9 shares RF_Corner. |
| Line Glow | ~9 | none | Pointers already reach only 3 texels (F 756); fine. |
| RF_Room, RF_Sky, RF_Field | 4 + 4 + 8 | Room and Sky exit after their 4 taps | These read the same 2×2 texel block of three canvases; that is inherent. |
| RF_Smoke | ~21 on every pixel while any cloud exists | "no clouds" (1 read) | A11: one bounding-ball texel. |
| RF_Dust | 2; ~28 near a sunlit window | "no sunlit window" | A15. |
| RF_Marks | 8 with Ballistics loaded | distance 900 | A16. |
| RF_ThingShade | ≤ 24 per light per pixel | break on the first empty slot | A12. |

Free room for early-out data: the numbers picture RSTLHDR has spare columns in rows 250–253 (moving lights 0–6, things 16–23,
smoke 32–37, director 40, windows 48–55; others look free; field.zs 427–511). The things' material still names
`flztex "RSTLFLZ"` (build_things.py 45, B 199, build_tiers.py 27) which no shader reads any more: one free slot on things. Walls
have no free slot (8 of 8: FLD, BATL, SKY, HDR, RML, GLF, GLC, GLS; FIELD_HANDOFF.md 176–180).

---

## 4. Sprites: is there a short path for see-through and additive sprites? (question 3)

- **No.** `RT_Soft()` (T 261–268: `uAlphaThreshold < -0.0005`) is used only inside RF_Dust and RF_Smoke, to dim instead of mix
  (T 284, 337). Every other step runs in full for every sprite pixel, including empty texels.
- **What a short path can skip with no picture change:** (a) empty texels (A1): everything. (b) full-bright sprites (A2): RF_All
  and (with Darkness off) RF_Dark, ~26 of ~33. For an additive or see-through sprite that is NOT full-bright (some smoke, blood mist) the field's
  light does show (it raises Bright before the blend), so those cannot skip without a change.
- **Overdraw in a Brutal Doom fight (estimate, not measured).** A BD rocket blast spawns a shockwave and 7
  `ExplosionAirBurstEffectSmall` missiles (actors in the BD pk3, `RocketExplosion`), each leaving fire and smoke sprites; blood
  hits spawn several sprites each; lamps and pickups wear a wide additive flare (Column1Flare). Near a fight I expect 3–6 layers
  over the middle of the view and 15–30 where a blast is close. At ~33 fetches a layer (more in smoke) a 10-layer stack is
  ~330–900 fetches on those pixels, more than the wall behind them, in both eyes. A1 + A2 cut most of it, because blast and fire
  sprites are full-bright and mostly empty texels. The rig's own count (renderstats, survey 25 table) would confirm the layers.

---

## 5. The 22,729 sprite material lines (question 4, idea 7)

`filter/doom/GLDEFS.rstlmods`: 22,343 sprite lines (field_thing.fp) + 384 model skins (field_skin.fp) + 2 comment lines;
4.7 MB of text. 12,685 of the sprite names are in `1.00_brutal22test6.pk3` (the copy in this workspace). The rest belong to
XMVE, LegenDoom, Legion of Bones and Babel, whose pk3s I do not have here.

BD's 12,685 by folder: monsters 6,692; player 1,653; fatality 667; flames 633; gore 481; decorations 438; smoke 400;
explosions 372; vehicles 354; critters 291; particles 211; sfx 202; monster fatality 156; items 84; flares 30; junk 21.
Weapons and HUD art are already left out (build_things.py 21–23).

A rough scan of BD's DECORATE (each frame's `Bright` keyword and the actor's RenderStyle; my script, not exact): 1,602 lumps are
always drawn full-bright (flames 423, explosions 210, monsters' projectiles and parts 555, gore 107, particles 99, sfx 39 ...),
8,580 lit and solid, 144 lit and see-through, 2,359 not matched to a state.

What could go:
- **Drop the shader with no change at all: none.** Smoke and dust change every listed sprite (dim or mix), full-bright or not.
- **Full-bright lumps (≈1,600 in BD):** after A2 they cost ~5 fetches + smoke. A separate cheap variant (Dust + Smoke only) would
  save little more and needs the list kept right by hand. Not worth it.
- **player/ (1,653): BD's third-person marine sprites.** Not drawn for yourself in single player. Dropping them changes nothing in
  single player (coop shows other players lit by the room only). Saves load only.
- **Load time.** Each line is parsed and makes about 6 texture-name lookups (the sprite and five canvases). My estimate is
  0.3–1 s for this file at startup, on top of GITD's 24,300 lines and the tier pack's 76,356. Not measured: time a start with and
  without the file. It has no per-frame cost of its own beyond binding the material's 5 canvases per sprite draw.

---

## 6. Compile-time variants (question 5, idea 6)

- A `define` in a material line makes a separate program, compiled at start for every pass type (survey 12 §7.1,
  gldefs.cpp:1491–1502, gl_shader.cpp:864–876). It is chosen per texture in GLDEFS, so it cannot follow a menu setting without
  a restart. **Every feature switch is a runtime number in RSTLHDR** (field.zs 217–274), so `#define` variants by setting would
  need a restart per change and 2^n programs. Not viable for the menu sliders (23 of them: x0/255, x3 r g b, x4 r g b, x5 r g b,
  x6 r g b, x7 r, x8 b, x11 r b, x17 r g b, x18 r g, x40/252).
- What a variant CAN key on is the surface itself, which never changes: wall vs flat (B4), liquid kind (already RF_LIQ),
  lamp texture (already RF_KEEPER), sprite vs skin (already two files). B4 is the only one left; it adds no programs.
- Branches on the settings are uniform across the frame, so on a PC GPU compiling them out saves registers, not fetches. Whether
  that matters for this shader (very long, many loops) can only be measured.
- The 8-texture limit is not touched by defines. A variant may not add a texture on walls (8 of 8 used).

---

## 7. ALU and dead work (question 6)

- **Dead work executed:** the second `RF_Begin` (A3, and the double RF_Dyn in Wireframe looks); the x4 read for RF_Glow on
  walls (B 67); RF_Halo's texture reads under black brightmap samples (A7); RF_Room recomputed under Darkness (A10); RF_Corner
  twice (A9); RSTLFLZ still bound on things and cleared each map (field.zs 165, 357) though no shader reads it.
- **pow / exp:** `pow(.., 12.0)` F 1092 and `exp(-pow(.., 2.0))` T 71 (A14). `degrees(acos(...))` per beam per pixel (T 65): needed
  for the soft edge as written; comparing cosines would change the falloff slightly, so leave it.
- **normalize / distance:** `normalize(vWorldNormal)` is done in Neon's part and the wrapper (B 155 and B 58); `distance(pixelpos,
  uCameraPos)` in Marks, Dark, Haze, Smoke. The compiler most likely merges these; worth keeping RF_nrm instead of rfn to be sure.
- **Loops:** all fixed-count loops are short and will be unrolled by the driver. The shadow walk (≤ 40, data-dependent, dithered)
  is the one costly loop (2.5).

---

## 8. Are the generated files what the scripts make? (question 7)

Yes. I regenerated in memory with build_field.py's own `make()` (script: /home/claude/opt/scripts/regen_check.py) and compared:
- `shaders/rstl/field_thing.fp`, `field_skin.fp`: identical.
- `shaders/rsqne/wall.fp`, `floor.fp`, `wallk.fp`, `floork.fp`: the field part (from `// THE MARKER` to `void NE_Setup`) identical.
  Neon's own part comes from GITD's pk3, which is not here, so it was not checked.
Small things: F line 1 says "GENERATED by tools/field/gen_field.py" (it is build_field.py); the things' material lines still name
the unused RSTLFLZ.

---

## 9. Suggested order and what it buys

1. A3 + A1 + A2 (2 h): no picture change. Removes the doubled light work in Wireframe looks and most of the cost of sprite
   overdraw in fights (BD's, XMVE's, LegenDoom's sprites and, after a TierLights rebuild, the tier monsters).
2. A4 + A5 + A6 + A7 + A8 + A9 (4 h): typical wall **≈ 91 → ≈ 62**, floor **≈ 76 → ≈ 61**, brightmapped textures −11 more.
3. A11(a) + A10 + A14 (1.2 h).
4. B1 shown to the owner side by side (1 h + his look): the biggest single fight cost left (shadow walks of the helmet light and
   your own muzzle flashes).
5. A11(b), A12, A15 (4.5 h): painter work for bounding-ball texels.
6. B4 only if a measurement says registers are the problem.

What to measure first (the rig or the owner's `rstl_bench`): frame time in a smoky BD fight with Shadows 1 vs 0, Smoke 1 vs 0,
Lit Pixel Glow 1 vs 0, Blend Room Colors 1 vs 0, and a Wireframe look vs Doom Arcade (A3's double work shows there).
