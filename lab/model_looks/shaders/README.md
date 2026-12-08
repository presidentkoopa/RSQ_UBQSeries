# RS Model Looks: arcade material shaders for QZD 17.3 models

Fifteen GLDEFS hardware (material) shaders that make models (weapons, monsters, pickups) look arcade-loud. All are tunable with `Define`s and ship with their textures, a preview and a drop-in test pk3 folder.

> **The previews are offline emulations, not engine frames.** QZD could not be run here. Each shader's `SetupMaterial` is ported line by line to numpy (`tools/preview.py`) and run through a model of QZD's light equation. It runs on a lit sphere, a rocking flat swatch and a procedural gun. Expect the same look, not identical pixels: no fog, no mipmaps, no sector colour, one fake dynamic light.
>
> **The GLSL is compile-checked, not engine-run.** `tools/glsl_check.py` assembles each shader the way QZD 17.3 does. It reads the engine's own `main.fp`, uniform block and light files from `/tmp/qzd`, then compiles and links them with `glslangValidator` for five targets. Every look with its exact GLDEFS defines passes all five (log below). Nothing here has been loaded on a real engine yet. That job belongs to the test lane, using `pk3src/`.

![contact sheet](contact_sheet.png)

## The shaders

Quest cost is the extra per-pixel work on top of the engine's default material (1 texture read). Cost grows with how much of the screen the model covers, and a VR weapon covers a lot.

| # | Shader (file) | Look | Use it for | Quest cost | Preview |
|---|---|---|---|---|---|
| 1 | Rim Glow (`RS_RimGlow.fp`) | Fresnel edge light in a set colour with a slow pulse. The face keeps its texture. | Enemies you must read in the dark, allies, "marked" targets, power-up carriers | Low: 0 extra texture reads, a pow | `previews/rim.png` |
| 2 | Energy Scroll (`RS_EnergyScroll.fp`) | Two layers of an energy texture scroll across each other inside the mask's red area, self-lit with white-hot cores. | Plasma guns, power cells, armour seams, boss weak points | Low-Med: +3 texture reads | `previews/scroll.png` |
| 3 | Dissolve (`RS_Dissolve.fp`) | Noise-threshold burn: ragged holes rimmed with orange-to-white fire. The demo loops burn, gone, rebuild. | Deaths, teleport out/in, vanishing pickups, phasing ghosts | Low-Med: +1 read; `discard` turns off early-Z for that model | `previews/dissolve.png` |
| 4 | Hologram (`RS_Hologram.fp`) | Self-lit cyan copy of the texture: world-space scanlines crawl up, a sweep band, flicker, rare tears, bright edges, see-through. | Decoys, shop/upgrade previews, ghost replays | Med: blending overdraw (or `discard` in dither mode), 3 sins | `previews/holo.png` |
| 5 | Hit Flash (`RS_HitFlash.fp`) | Solid self-lit white (or any colour) with a trace of texture shape. Static. | Swap in for 2 tics on damage: the arcade "you hit it" blink | Lowest: no timer, no extra reads | `previews/flash.png` |
| 6 | Tier Pulse (`RS_TierPulse.fp`) | Breathes toward the tier colour, brightens, tier-coloured rim. One skin per tier. | Loot rarity: common / uncommon / rare / epic / legendary | Low | `previews/tier.png` |
| 7 | Chrome (`RS_Chrome.fp`) | Matcap mirror metal: sky, hard dark horizon line and studio highlights. The reflection slides as you move, and each VR eye gets its own. | Chrome guns, robots, trophies; `RS_CHROME_TINT` gives brass or copper | Low: +1 read (+1 with mask) | `previews/chrome.png` |
| 8 | Overheat (`RS_Overheat.fp`) | A red-orange glow creeps from breech to muzzle along a mask, going yellow-white at the tip, with heat shimmer. Metal under the glow scorches. | Miniguns, plasma casters, heat mechanics; lava-veined monsters | Low-Med: +1 read, 4 sins | `previews/overheat.png` |
| 9 | Gold Shimmer (`RS_GoldShimmer.fp`) | Turns the texture gold. A bright glint sweeps across the model (it also crosses flat faces), with twinkling sparkles and a warm rim. | Legendary weapons, gold pickups, treasure, a boss's crown | Low-Med: exp, pow16, one matrix multiply | `previews/gold.png` |
| 10 | Cel / Toon (`RS_Toon.fp`) | Posterised, saturated paint, hard light bands from a fixed key light, sector light snapped to bands, a small specular dot and an ink silhouette line. | A cartoon mode, comic bosses, collectible toys | Low | `previews/toon.png` |
| 11 | Glitch (`RS_Glitch.fp`) *extra* | Bursts of slice tears, RGB split and magenta/cyan corrupted blocks, with calm gaps between. Optional drop-out holes. | Teleport-in, cloak/decloak, "virus" variants, a hacked turret | Med: +2 texture reads, hashes, `discard` | `previews/glitch.png` |
| 12 | Plasma Veins (`RS_PlasmaVeins.fp`) *extra* | Thin violet-pink veins crawl over the dark parts of the skin, with a pulse travelling along them. | Demonic/energy monsters, alien weapons, possessed variants | Low-Med: +2 reads | `previews/veins.png` |
| 13 | Frost (`RS_Frost.fp`) *extra* | Ice creeps in noisy patches with a bright frost front: pale blue, frosty rim, glinting crystals. | Freeze-ray victims, ice enemies, frozen-time power-up | Low-Med: +2 reads | `previews/frost.png` |
| 14 | Hex Shield (`RS_HexShield.fp`) *extra* | Glowing hex lattice, strongest at the silhouette. Cells blink on and an impact ripple rolls over the surface. | Shielded enemies (shoot the shield off, swap the skin), overshield, invulnerable boss phases | Med: hex math, acos, exp | `previews/shield.png` |
| 15 | Iridescent (`RS_Iridescent.fp`) *extra* | Soap-bubble rainbow that shifts with viewing angle and slowly cycles, over a pearly texture, with colour-flared edges. | Mythic loot, secrets, prismatic elites, crystals | Low | `previews/iri.png` |

Each preview has a `.gif` (30 frames, 3.0 s of engine `timer`) and a `.png` still. Panels show the gun, a lit sphere and a flat swatch. The tier preview shows the five tiers. Flat faces show two matcap limits: Chrome gives each flat face a single colour, and Toon's specular dot can light a whole flat face (turn it off with `RS_TOON_SPEC = "0.0"`).

## How QZD 17.3 user material shaders work (read from the engine source)

All paths below are in the QZD tree, `emawind84/gzdoom` tag `qzd17.3`.

**GLDEFS syntax.** `HardwareShader [texture|flat|sprite] "<texture>" { ... }` is parsed by `src/r_data/gldefs.cpp:1514` (non-postprocess branch at `:1765`). It accepts these keys:
- `Shader "<lump>"` (`:1795`)
- `Material normal|brightmap|specular|...` (`:1800`)
- `Speed <f>` (`:1824`)
- `Texture "<name>" "<texture>"` (`:1829`)
- `Define "<NAME>" [= "<value>"]` (`:1863`), which becomes `#define NAME value` (`:1873`)
- `DisableAlphaTest` (`:1875`)

`Material texture "<tex>" { Shader ...; Texture ...; Define ...; Speed ... }` (`gldefs.cpp:1275-1505`) works too, but it picks the shader type from whatever normal/spec maps exist (`:1464-1478`). `HardwareShader` is the explicit form, so all blocks here use it.
- **Texture slots.** Each `Texture "X"` becomes `#define X textureN`. N starts at 5 for the default material type (`gldefs.cpp:1887-1899`). Samplers `texture5`..`texture12` exist (`gl_shader.cpp:329-342`), so up to 8 extra textures can be used. Sample them with `texture(X, uv)`.
- **Defines.** Values go in quotes (`Define "RS_RIM_COLOR" = "vec3(1.0, 0.2, 0.1)"`). Every shader here wraps scalar defines in `float(...)`, so `"3"` and `"3.0"` both work. vec values must be written as `vecN(...)`.
- **One program per (shader, defines).** Identical pairs are shared (`gldefs.cpp:1909-1920`). The GL backend compiles every user shader at startup (`gl_shader.cpp:864-872`). **A compile error is fatal** (`I_FatalError`, `gl_shader.cpp:724/731`), which is why `tools/glsl_check.py` exists. The full pk3 here makes 31 programs.
- **When a shader is not applied.** It is skipped if `gl_customshader` is off (`hw_material.cpp:33,131`). It is also skipped if the skin picked up auto normal/spec layers that change its material type (`hw_material.cpp:136`).
- **Skins of models.** A full path with `/` is looked up as a lump and the texture is created on the spot (`textures/texturemanager.cpp:245-263`). Model skins load through the same lookup (`common/models/model.cpp:116-124`). So `HardwareShader "models/x/skin.png"` hits the exact texture MODELDEF uses, and GLDEFS (`d_main.cpp:3480`) running before models load is not a problem.
- **The function you write.** `void SetupMaterial(inout Material material)` is called from `main()` (`shaders/glsl/main.fp:871`). Start it with `SetMaterialProps(material, vTexCoord.st)` (`main.fp:666`), then change `material.Base` (colour + alpha) and `material.Bright` (self-light). `getTexel(uv)` (`main.fp:185`) re-samples the skin with translation/colour applied. The old `vec4 ProcessTexel()` / `Material ProcessMaterial()` forms still load but switch on `LEGACY_USER_SHADER`, which turns off brightmaps and glow (`gl_shader.cpp:444-491`).
- **Light hook.** `vec4 ProcessLight(Material material, vec4 color)` may be defined to change the light colour (`main.fp:762`). Only `RS_Toon` does. **Trap:** the engine decides whether to append its default `ProcessLight` by searching your file's text for the word (`gl_shader.cpp:480`). A comment that mentions it in a file that doesn't define it gives a link error, and that error is fatal.
- **Inputs used:**
  - varyings `vTexCoord`, `pixelpos` (world position, GL axes, y up: `main.vp:70`), `vWorldNormal`, `vEyeNormal` (`main.fp:3-9`, normals built at `main.vp:97-98`)
  - `uCameraPos` (`gl_shader.cpp:232`, set at `hw_drawinfo.h:222`)
  - `ViewMatrix` (`gl_shader.cpp:229`)
  - `timer` (`gl_shader.cpp:345`) = seconds since start × GLDEFS `Speed` (`gl_renderstate.cpp:136,334`)

  The GLES backend exposes the same names (`gles_shader.cpp:271-385`, timer `:363`).
- **The light equation.** light = `min(sector + Bright, 1)` (`main.fp:756`), then the light hook, then `frag = Base * clamp(light + dynlights, 0, 1.4)` (`material_normal.fp:108`).
  - **Emissive trick** used everywhere (`RS_Emit`): mix `Base` toward the glow colour and raise `Bright` by the same amount. The glow then shows at full strength even in a pitch-dark sector.
- **Which compiler Quest uses.** QZD on Quest uses the GL backend unless `vid_preferbackend 2` (`posix/nosdl/glvideo.cpp:118-133`). It compiles shaders as **GLSL ES 3.10** (`gl_shader.cpp:402-403`), which is strict: no int-to-float conversion (`pow(x, 3)` fails, so write `3.0`). All files here obey that, and the harness checks it.
- **What a shader cannot do.**
  - **No per-actor data.** A shader knows only the texture, so every actor using a skin shares one clock. For per-actor state, make one skin per step with a fixed define (`RS_DISSOLVE_FIXED`, `RS_HEAT_LEVEL`, `RS_FROST_LEVEL`) and switch with `A_ChangeModel(..., skinpath, skin)` (`p_actionfunctions.cpp:5580`; an empty skin name returns to the MODELDEF skin, `r_data/models.cpp:493-499`).
  - **Alpha needs a translucent actor.** `material.Base.a` only blends if the actor draws translucent (RenderStyle Translucent/Add or Alpha < 1). Otherwise the alpha test applies (`main.fp:878`). For that case `RS_Hologram` has `RS_HOLO_DITHER`.
  - **Sprites have no normal** (`main.fp:320`). The helpers fall back to facing the viewer.
  - Models bind their textures with wrap on (`hw_models.cpp:130`), so scrolling UVs repeat.

## Files

```
shaders/            the 15 .fp files, self-contained (built from tools/src_shaders + _common.glsl)
textures/           original procedural art (tools/make_textures.py)
  RSL_BASE.png      256 test skin (sci-fi panels); its UV atlas matches the test sphere and gun
  RSL_MASK.png      R = emissive channels (Energy Scroll), G = bare metal (Chrome mask), B = grooves (vein mask)
  RSL_HEAT.png      R = 0 breech .. 1 muzzle, G = parts that heat (Overheat)
  RSL_FLOW.png      128 tileable energy streaks (Energy Scroll)
  RSL_NOISE.png     256 tileable, histogram-flat noise (Dissolve, Veins, Frost)
  RSL_MATCAP.png    256 chrome matcap (Chrome)
previews/<key>.gif|png, contact_sheet.png
pk3src/             drop-in test pk3, unzipped (below)
tools/              make_textures.py, build_shaders.py, glsl_check.py, preview.py, build_pk3src.py,
                    looks.py (the catalogue: skins, defines, textures), rsgeom.py (test geometry + UV atlas)
```

To make your own masks, paint them in the model's UV layout. Energy Scroll reads red. Overheat reads red as a 0-to-1 ramp toward the muzzle and green as the area that heats.

## Example GLDEFS (one block per skin)

```
HardwareShader "models/mymod/plasmagun.png"
{
	Shader "shaders/rslooks/RS_EnergyScroll.fp"
	Speed 1.0
	Texture "RSScrollTex" "models/rslooks/fx/RSL_FLOW.png"
	Texture "RSMaskTex" "models/mymod/plasmagun_glowmask.png"
	Define "RS_SCROLL_TINT" = "vec3(0.3, 0.6, 1.0)"
	Define "RS_SCROLL_SPEED" = "vec2(0.0, -0.8)"
}

HardwareShader "models/mymod/imp_marked.png"
{
	Shader "shaders/rslooks/RS_RimGlow.fp"
	Define "RS_RIM_COLOR" = "vec3(1.0, 0.15, 0.1)"
	Define "RS_RIM_POWER" = "3.0"
}
```

`pk3src/GLDEFS.rslooks` has a working block for every look and variant. The tunables are the `#ifndef` block at the top of each `.fp`:

- **Rim:** `RS_RIM_COLOR / POWER / STRENGTH / PULSE / PULSE_SPEED`
- **Scroll:** `RS_SCROLL_SPEED / SCALE / TINT / FLOOR / BOOST`
- **Dissolve:** `RS_DISSOLVE_EDGE_COLOR / EDGE / PERIOD / SCALE / FIXED`
- **Holo:** `RS_HOLO_COLOR / LINES / SPEED / ALPHA / FLICKER / GLITCH / DITHER`
- **Flash:** `RS_FLASH_COLOR / MIX`
- **Tier:** `RS_TIER_COLOR / SPEED / MIN / MAX / BRIGHTEN`
- **Chrome:** `RS_CHROME_MIX / TINT / LIFT / SPIN / MASK`, `RS_MATCAP_FLIPX / FLIPY`
- **Overheat:** `RS_HEAT_LEVEL / PERIOD / SOFT / SHIMMER`
- **Gold:** `RS_GOLD_TINT / MIX`, `RS_SWEEP_PERIOD / WIDTH / DIR`, `RS_SPARKLE`
- **Toon:** `RS_TOON_BANDS / LIGHTDIR / SHADE / INK / INK_WIDTH / SAT / SPEC / SPEC_SIZE`
- **Glitch:** `RS_GLITCH_RATE / AMOUNT / SLICE / COLOR_A / COLOR_B / HOLES`
- **Veins:** `RS_VEIN_COLOR_A / COLOR_B / SCALE / SPEED / SHARP / PULSE_SPEED / MASK`
- **Frost:** `RS_FROST_COLOR / PERIOD / SCALE / LEVEL`
- **Shield:** `RS_SHIELD_COLOR / STRENGTH / PERIOD / HITDIR`, `RS_HEX_SCALE`
- **Iridescent:** `RS_IRI_STRENGTH / BANDS / SHIFT`

## Test pk3 (`pk3src/`)

Zip the folder's contents (not the folder itself) into `RSModelLooks.pk3` and load it in QZD 17.3 with any IWAD. In a map, type `summon RSLookGallery`:
- The near row has one gun per look; the first, `_Plain`, uses the engine's default shader so you can compare.
- The row behind has the spheres.
- The third row has three demos:
  - `RSLookFlashDummy`: shoot it and it flashes white for 2 tics through `A_ChangeModel`.
  - `RSLookDissolveDemo`: steps through 6 fixed-progress dissolve skins.
  - `RSLookHeatDemo`: heats up through 4 heat levels and cools down.

Every actor turns slowly so the view-dependent looks show. Each look can also be summoned on its own: `RSLook_<Look>` / `RSLookGun_<Look>`, with Look = `Rim, Scroll, Dissolve, Holo, Flash, Tier, Chrome, Overheat, Gold, Toon, Glitch, Veins, Frost, Shield, Iri`, plus the variants `Tier1..5, Holod, Brass, Dis1..6, Ovh1..4`.

```
GLDEFS.rslooks  MODELDEF.rslooks  zscript.zs
shaders/rslooks/RS_*.fp
models/rslooks/RSLOOK_SPHERE.obj, RSLOOK_GUN.obj    (generated; x = forward, y = up)
models/rslooks/skins/RSL_*.png                       (one copy of the test skin per look)
models/rslooks/fx/RSL_FLOW|HEAT|MASK|MATCAP|NOISE.png
sprites/RSLKA0.png                                   (placeholder sprite the model frames use)
```

`RSL_HOLO` draws opaque here because the test actors use the normal render style. Give an actor `RenderStyle "Translucent"` to see its alpha, or use the `RSL_HOLOD` dither variant.

**Not yet verified on an engine:** the ZScript, MODELDEF and OBJ files have only been checked offline. The OBJs were re-rendered with a software rasterizer: winding and UVs match the previews.

## Rebuild

```
cd tools
python3 make_textures.py      # textures/
python3 build_shaders.py      # src_shaders/*.fp + _common.glsl -> shaders/
python3 glsl_check.py /tmp/qzd # compile+link every look x 5 targets against the QZD tree
python3 preview.py            # previews/*.gif|png + contact_sheet.png (about 3 min); 'preview.py rim' for one
python3 build_pk3src.py       # pk3src/
```

GLSL check result (`glsl_check.py`). Targets: GL backend GLSL ES 3.10 (what Quest uses), the same with `gl_lite_shader`, GL 3.30 core (desktop), and the GLES backend 3.00 es in two variants. Each compile is linked, so a missing function body fails. The harness sanity-checks itself first by compiling the engine's stock `func_normal.fp`. It caught an int literal in `pow()` and the light-hook comment trap in tests.

```
RSL_RIM / SCROL / DISS / HOLO / FLASH / TIER1-5 / CHRM / BRASS / OVHT / OVH1-4 / GOLD / TOON / GLTCH /
VEINS / FROST / SHLD / IRIS / HOLOD / DIS1-6 ... OK OK OK OK OK
RESULT: ALL PASS   (31 GLDEFS blocks x 5 targets)
```

## Ideas (not built)
- A hit flash with a colour fade (white, then red, then normal) as 3 skins swapped over 3 tics.
- `RS_EnergyScroll` with a flow map, so energy follows the model's channels instead of one UV direction.
- A screen-door "phase shift" between two skins for teleporting enemies.
- Per-weapon tier/heat state from ZScript through skin swaps is the QZD-safe path. On REMA, a per-actor uniform (actor-index or render-style param exposed to material shaders) would remove the skin-per-step workaround. That would be an engine feature and REMA-only.
