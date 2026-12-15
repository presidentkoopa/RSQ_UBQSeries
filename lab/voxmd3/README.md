# RSQ_BD22_VoxelMD3_TEST: the BD voxel pack as MD3s

A test pack for BD22 VR Reloaded 3.0.6.1. Every voxel BD22 VR Reloaded draws (all 234 voxel frames of
`MODELDEF.rsqvox` and `MODELDEF.rsqvox2`: 202 KVX files, 201 from the BD voxel pack plus BD22 VR's own sniper rifle
`WM14B`) is converted to an MD3 with an atlas skin. The holder classes (`RSV_Ammo`, `RSV_Decorations`, ...) and their
frames stay the same, so Voxel Options, the pickup lending in `zscript/rsq/voxels.zs` and every other BD22 VR rule work
unchanged. Nothing in BD22 VR Reloaded or the voxel pack is changed.

## Load order
```
brutal22test6.pk3 -> 02_BD22_VoxelPack.pk3 -> 1.2_BD22_VR-Reloaded_3.0.6.1.pk3 -> RSQ_BD22_VoxelMD3.pk3
```
It must come after BD22 VR Reloaded: its `MODELDEF.rsqvoxmd3` repeats each voxel block (same holder, frames, Scale,
AngleOffset, Rotating, Rotation-Speed) with Model 0 and Skin 0 pointing at the MD3 and its atlas. For the same class,
sprite and frame the engine finds the last definition first (`r_data/models.cpp` hash chain), so a later pk3 wins.
Without the voxel pack or BD22 VR Reloaded loaded first the pack does nothing useful.

## What is in it
`models/rsqvoxmd3/<the voxel's own path>.md3` + `.png` (atlas), and `MODELDEF.rsqvoxmd3`. 405 files, 6.6 MB zipped.

## How it is made: `tools/kvx2md3.py`
```
python3 -I tools/kvx2md3.py pack --pk3 02_BD22_VoxelPack.pk3 --pk3 1.2_BD22_VR-Reloaded_3.0.6.1.pk3 \
        --out <dir> --zip RSQ_BD22_VoxelMD3.pk3 --table proof/triangles.md      (19 s)
python3 -I tools/kvx2md3.py check (same --pk3 list) --out <dir>                    (202 of 202 exact)
python3 -I tools/kvx2md3.py one FILE.kvx OUT.md3 OUT.png [--skin 16x16.png]
```
Stdlib + numpy + PIL. It reads every root `MODELDEF.*` lump of the given pk3s and converts each block whose Model 0
is a `.kvx`, so re-running it on a new BD22 VR Reloaded picks up new frames, scales or holders. Re-run it whenever
BD22 VR Reloaded's voxel MODELDEF changes; the override copies those values.

Each step follows the QZD 17.3 source (cited in the script's header):
| Step | Rule |
|---|---|
| Faces | The KVX slab cull bits, exactly the faces `FVoxelModel::MakeSlabPolys` draws. Faces sealed inside the model (neither side reachable from outside without crossing a drawn face) are dropped; nothing can see them in an opaque draw |
| Merge | Greedy rectangles per plane, any colours (each rectangle has its own atlas texels); rows-first or columns-first, whichever gives fewer |
| Place | Voxel point (x,y,z) -> MD3 (x-Px, -(y-Py), -(z-Pz)*1.2): the voxel's own pivot and axes (`AddFace`), through the MD3 loader's y/z swap |
| Height x1.2 | `RenderModel` divides every model's height by the map's pixelratio except a voxel's (`getAspectFactor`), so the MD3 carries the 1.2 and the MODELDEF Scale stays the voxel's |
| Winding | The engine's front face (clockwise seen from outside in the z-up file), the same as the voxel's |
| Normals | Flat, one per face, outward |
| Atlas | One texel per voxel face, a 1 texel copy of each rectangle's edge round it, UVs on texel edges; colours from the MODELDEF skin (`rsqvox/*.png`, identical to each KVX palette for all 202), unused texels grown from their neighbours |
| Surfaces | One per model, one draw call as the voxel (`--split 4096` for tools that want the MD3 limit) |

`check` reads every written MD3 and atlas back and proves, per model: every visible engine face is covered once, no
face the engine does not draw is added, each face's colour is the voxel's, every triangle is wound as the engine winds,
UVs sit on texel edges, each rectangle's edge copy is right, and no two rectangles overlap.

## Numbers
**Triangles** (per model in `proof/triangles.md`):

| Item | voxels | KVX (engine mesh) | MD3 | cut |
|---|---|---|---|---|
| Barrel BAR1A | 44x46x58 | 13,548 | 584 | 23x |
| Ammo box AMMOA | 103x29x64 | 27,636 | 1,916 | 14x |
| Shell box SHELA | 78x18x42 | 15,600 | 1,744 | 9x |
| Clip CLIPA | 9x3x11 | 524 | 84 | 6x |
| Medikit (BD22, MEDKA0) | 27x18x16 | 4,120 | 252 | 16x |
| Medikit MEDIA | 28x17x16 | 6,656 | 116 | 57x |
| Stimpack STIMA | 14x9x13 | 2,540 | 152 | 17x |
| Green armor ARM1A | 12x31x17 | 4,546 | 866 | 5x |
| Blue armor ARM2A | 12x31x17 | 3,964 | 866 | 5x |
| Blue key BKEYA | 14x2x16 | 1,124 | 202 | 6x |
| Red skull RSKUA | 26x24x32 | 7,140 | 1,932 | 4x |
| Soul sphere SOULA | 25x25x25 | 5,442 | 2,432 | 2x |
| Super shotgun SGN2A | 126x12x27 | 10,088 | 1,258 | 8x |
| **All 202 models** | | **1,784,856** | **472,172** | **3.8x** (median 6.0x, range 1.5x to 124x) |

The worst ratios are the noisy spheres (DMRU A-D, 100x100x100: 71.8k -> 38.2k each).

**Frame time** (Linux QZD 17.3 engine, llvmpipe software GL, 480 px, `RSVT_FPS` = rendered frames over tics
140-490 of MAP01, same 160 models placed in front of the player, 4 runs each):

| Scene | frames / s | ms / frame |
|---|---|---|
| Empty (no field) | 23.3, 34.8, 37.7, 38.3 | ~30 |
| 160 KVX | 2.16, 3.06, 3.38, 3.45 | ~330 |
| 160 MD3 | 11.16, 11.31, 9.77, 11.54 | ~92 |

The field is 1.59 M triangles as KVX and 0.16 M as MD3 (9.8x); the models' own cost falls from ~300 ms to ~60 ms a
frame on this software renderer. MAP01's start view with BD22's own items: no difference above the noise
(24-34 fps KVX, 26-32 MD3). The software renderer is triangle-bound, so the GPU ratio will differ.

**Size:** 20.8 MB of MD3 + atlases unzipped, 6.6 MB zipped. Atlas memory if every model of the pack were on screen in
one level: 30 MiB RGBA (`--pad 0`: 7.5 MiB, exact only with the default nearest filter, no mipmaps). Only models a
level shows are uploaded.

## Engine check: PASS
QZD 17.3 Linux engine (`tools/rig/bin`, PINS 9afc7509), load order above plus the test-only `test/RSVT_Show.pk3`.
| Check | Result |
|---|---|
| Boot BD22 + voxel pack + VR Reloaded 3.0.6.1 + this pack (with and without the show pack) | 0 errors; the same 9 script warnings as without this pack (BD22 `.dec` files and the voxel pack's `sphere.txt`); no model or skin messages |
| KVX vs MD3, six items (barrel, ammo box, medikit, green armor, blue key, soul sphere) at 3 angles, same places, two runs | `proof/grid_kvx_vs_md3.png`: in the three opaque rows 82 of 230,400 pixels differ (51 by more than 16 levels), single pixels on edges plus a flickering map light |
| Winding: the same grid with ForceCullBackFaces | `proof/winding_culled.png`: MD3 culled vs unculled 22 pixels differ (the same map light); a wrong winding would show every model's inside |
| BD22 VR Reloaded's own holders draw the MD3 | `proof/real_items_route.png`: the real BD22 classes (BarrelVOX, EasyAmmoBox, Medikit2, LightArmor, BlueCard, LifeSphere_Vox) spawned in the map and lent their holder by `RSQ_Voxels`; with a test pack that tints the converted atlases magenta, all six turn magenta |

## What differs visually
1. **Dynamic lights.** An MD3 takes per-pixel dynamic light on its flat face normals; the voxel took none (its normals
   are zero, `models_voxel.cpp:211`). With `gl_lights` on, items near a lamp, a BD barrel glow or a muzzle flash now
   brighten face by face (`proof/dynamic_light.png`, a white point light left of the grid). With no dynamic light
   the two look the same.
2. **Translucent styles** (fuzz, alpha, the grab's glow twins if ever pointed at the model): the voxel's hidden
   inside faces showed through; the MD3 has none (`proof/translucent_row.png`).
3. **Texture filter.** The voxel's palette skin is always nearest, never mipmapped. The atlas follows
   `gl_texture_filter`: identical at the default 0 (nearest); with a linear or mipmapped mode, faces smooth across
   voxel colours and far models average their colours.
4. **Edges.** Merged rectangles meet smaller ones mid-edge (T-junctions); a rare edge pixel differs.
5. **Pixel ratio.** The 1.2 height is baked in. A map with another `pixelratio` in MAPINFO would draw the MD3 at a
   different height from the voxel.

## Limits
- The 47 KVX of the voxel pack that BD22 VR Reloaded never names (Classic/, Lights/, columns, MBOXA, ...) are not
  converted; nothing draws them.
- BD22 VR Reloaded's MODELDEF still loads each KVX at startup; they are parsed, never meshed or drawn.
- 67 models are over 4,096 vertices in one surface. QZD draws them; other MD3 tools may refuse them (`--split`).
- Distance Grab still sees these items as sprites: `RSQDG_Voxels` reads VOXELDEF only (finding 1 of the research
  note). The MD3 gives the grab real normals and UVs, but it needs that reader before its looks can use them.
- `RSQ_Voxels` lends a holder to any actor that shows a category sprite, test actors included: the show pack's actors
  wear their own sprite (`RVT0`) for that reason.

## Files
| Path | What |
|---|---|
| `RSQ_BD22_VoxelMD3.pk3` | the pack |
| `tools/kvx2md3.py` | converter, checker, MODELDEF generator |
| `proof/*.png`, `proof/triangles.md` | engine frames and the per-model triangle table |
| `test/make_testpack.py`, `test/RSVT_Show.pk3`, `test/RSVT_Tint.pk3` | TEST ONLY show pack (`rsvt_mode` 1/2 grid KVX/MD3, 3 real items, 4/5 timing field, 6 empty, 7/8 culled grid; `rsvt_light 1`) and the magenta tint pack |
| `test/rig_run.sh` | one engine run on the load order above, keeps the last frame |

## Where the models ship (2026-12-15 08:20)

The converted models are inside BD22 VR Reloaded itself (its `MODELDEF.rsqvox`, `models/rsqvoxmd3/`), together with the
voxel pack's actors and lights, so neither the voxel pack nor a separate model pack is loaded. Re-run `tools/kvx2md3.py pack`
against the voxel pack and write its MODELDEF into Reloaded's `src/MODELDEF.rsqvox` when the voxel list changes.
