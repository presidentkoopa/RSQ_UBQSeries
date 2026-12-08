# RS_ModelLooksDemo — arcade model looks, rig lab

Six small, working examples of "arcade" model looks for the RSQ series, written only with stock
GZDoom 4.14 / QZD 17.3 features (ZScript, MODELDEF, TRNSLATE, CVARINFO, MAPINFO, MD3 + PNG). No engine
changes. Every model, skin and the test map are procedural and come from `tools/gen.py`. No game assets
are used. The Freedoom2 PLAYPAL is read only to index the paletted skins.

> **Every capture here is from the REMA rig as a flat mirror capture. It is not QZD and not a headset.**
> Engine: `tools/linux_rig/bin/doomxr` at rig commit a980141b, built from engine source fd6b12ca
> ("DoomXR version fd6b12ca…" in the logs), with `vr_mode 0` on Vulkan/lavapipe under Xvfb.
> The pk3 was **compiled and run on REMA only**. Each API it uses was checked in the QZD 17.3 source
> (`/tmp/qzd`, tag `qzd17.3`, `zscript.txt` says `version "4.14.2"`), but the pk3 has not been loaded in QZD.

```
RS_ModelLooksDemo/            pk3 source  (zipped: RS_ModelLooksDemo.pk3, 135 KB)
  zscript.zs MODELDEF TRNSLATE CVARINFO MAPINFO
  maps/MAP01.wad              one-room UDMF test map (engine builds the nodes)
  models/                     9 MD3s + 27 PNG skins, all generated
tools/gen.py                  MD3 writer, models, hulls, skins, map   (python3 -I gen.py <pk3dir> <iwad>)
tools/run.sh                  flat REMA boot + xwd frame grabber, own HOME (rig's run/home untouched)
tools/assemble.py             raw frames -> shots/ (stills full size, GIFs cropped + labelled)
shots/                        what to look at
raw/                          every kept raw frame + the engine stdout of each capture run
```

To run it: `-file RS_ModelLooksDemo.pk3 +map map01 +rs_demo N` (N = 1 outline, 2 hit flash, 3 tier aura,
4 dissolve/shatter, 5 recolour, 6 four gun levels, 7 one gun levelling up, 9 dissolve steps, 8 = culling
diagnostic). `+rs_debug 1` draws `level.maptime` in the corner (it appears in every capture). The test map
replaces MAP01, so the title still says "Hydroelectric Plant".

---------------------------------------------------------------------------------------------------------

## a) OUTLINE SHELL (inverted hull) — works

![a](shots/a_outline.png)  `shots/a_outline_spin.gif` (the monsters spin; the outline holds from every angle)

From left to right: plain | black toon outline (same actor, 2nd model) | additive glow outline (follower actor)
| crystal pickup + cyan additive hull.

**How.** `gen.py hull()` copies the mesh, pushes each vertex out along its welded normal (1.4 units on the
monster, 2.2 on the crystal, 1.2 on the gun) and reverses the triangle winding. The renderer then culls
back faces, so only the hull's far side draws, and only the rim outside the body shows. Pushing along
normals instead of a uniform 1.06 scale keeps the rim even on the horns and eyes. A uniform scale only
works on convex meshes centred on the origin.

Toon outline, one actor, no script:
```
Model RSLooks_BlobToon
{
	Path "models"
	Model 0 "rs_blob.md3"       Skin 0 "blob_pal.png"
	Model 1 "rs_blob_hull.md3"  Skin 1 "hull_black.png"
	ForceCullBackFaces
	FrameIndex RSBL A 0 0
	FrameIndex RSBL A 1 0
}
```
Additive glow: render style belongs to the actor, so the hull is its own actor that follows its master every tic:
```
class RSLooks_GlowHull : Actor
{
	Default { +NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; RenderStyle "Add"; Alpha 0.9; }
	States { Spawn: RSHL A -1 Bright; Stop; }
	override void Tick()
	{
		if (!master) { Destroy(); return; }
		SetOrigin(master.Pos, true);
		Angle = master.Angle; Pitch = master.Pitch; Roll = master.Roll; Scale = master.Scale;
		bInvisible = master.bInvisible;
		Super.Tick();
	}
}
```
Translucent styles cull back faces anyway, so the additive hull needs no flag.

**QZD citations**
- `forcecullbackfaces` keyword: `src/r_data/models.cpp:1115-1117`, flag `MDL_FORCECULLBACKFACES` `src/r_data/models.h:62`
- culling is on when the flag is set *or* the style is not Normal: `src/rendering/hwrenderer/hw_models.cpp:66-68`
- MD3 loader swaps y and z (`bvert->Set(vert->x, vert->z, vert->y…)`), a mirror: `src/common/models/models_md3.cpp:282-283`
- the model takes the actor's `Scale`: `src/r_data/models.cpp:82-84`

**What did not work at first (keep these)**
- **Winding.** Because of the y/z swap above, the winding GZDoom treats as front is clockwise in a
  right-handed, z-up modelling space. My first build used CCW, so the hull drew its near side and hid the
  monster. The `d8` diagnostic in `raw/d8_1.png` shows hulls alone with no cull, ForceCull and Add.
  `gen.py` now writes the engine's winding (`RS_CCW=0`). **Any outline mesh from Blender needs a test the
  same way:** if ForceCullBackFaces makes the body show its inside, flip it.
- **One MODELDEF block with three hulls failed.** `Model 0/1/2` with `FrameIndex RSHL A 0 0 / B 1 0 / C 2 0`
  drew every hull on every frame. `FrameIndex` keeps the earlier indices' frame numbers in the shared
  template (`smf.modelframes[index]`, `src/r_data/models.cpp:1031-1095`), so frame C draws models 0, 1
  and 2. Fix used: one class per hull (`RSLooks_GlowHull`, `…Crystal`, `…Gun`).
  Setting the unused indices to `-1` was not tried.

**Quest cost (estimate, not measured on Quest).** Toon: one more draw of the same vertex count per monster
(about 500 verts and 760 tris here), drawn twice in VR (two eyes), with no extra thinker. ForceCull also
culls the body's own back faces, which saves fill. Additive: one more actor ticking (`SetOrigin` only), plus
a translucent sorted draw with a thin overdraw rim. Use it for pickups and elites, not every imp.

---------------------------------------------------------------------------------------------------------

## b) HIT FLASH (2 tics) — works, three ways

| before | flash frame (tic 421) |
|---|---|
| ![](shots/b_hitflash_before.png) | ![](shots/b_hitflash_flash.png) |

`shots/b_hitflash.gif`. From left to right: no flash (control) | **A_ChangeModel to a whitened skin** (eyes and
mouth stay readable) | **Stencil + StencilColor white** (flat silhouette) | **A_SetTranslation colourise**
(keeps the shading, paletted skins only). The handler calls `DamageMobj(…, 1)` every 35 tics.
`PainChance 256` makes each hit enter Pain.
```
class RSLooks_FlashSkin : RSLooks_Blob
{
	Default { PainChance 256; }
	States {
	Pain:
		RSBL A 2 Bright A_ChangeModel("", 0, "", "", 0, "models", "blob_flash.png");
		RSBL A 0 A_ChangeModel("", 0, "", "", 0, "models", "blob_pal.png");
		Goto Spawn; }
}
class RSLooks_FlashStencil : RSLooks_Blob
{
	Default { PainChance 256; StencilColor "FFFFFF"; }   // SetShade("FFFFFF") sets the same colour at run time
	States {
	Pain:
		RSBL A 2 Bright A_SetRenderStyle(1.0, STYLE_Stencil);
		RSBL A 0 A_SetRenderStyle(1.0, STYLE_Normal);
		Goto Spawn; }
}
class RSLooks_FlashTrans : RSLooks_Blob
{
	Default { PainChance 256; }
	States {
	Pain:
		RSBL A 2 Bright A_SetTranslation("RSFlashHot");     // TRNSLATE: RSFlashHot = "0:255=%[0.35,0.35,0.35]:[1.3,1.3,1.3]"
		RSBL A 0 A_SetTranslation("");                      // empty name = back to the class default
		Goto Spawn; }
}
```
**QZD citations**
- `A_ChangeModel`: `wadsrc/static/zscript/actors/actor.zs:1232`, native `src/playsim/p_actionfunctions.cpp:5433-5580`
- `A_SetRenderStyle` `actor.zs:1220`, `SetShade` `actor.zs:708`, `StencilColor` property `src/scripting/thingdef_properties.cpp:835`
- `A_SetTranslation` `actor.zs:1313`. An empty name resets, an unknown name is ignored silently: `src/playsim/p_mobj.cpp:8110-8126`
- TRNSLATE parser: `src/r_data/r_translate.cpp:738`

**What worked and what didn't.** All three flash. A pure-white translation
(`[255,255,255]:[255,255,255]`, or `%` with a start of 0.75) turns into the same flat silhouette as
Stencil, so the colourise version keeps some range. Rig note: `+i_timescale` exists in QZD (`src/d_main.cpp:217`)
but did **not** slow the game on this REMA build. The 2-tic flash was caught with a fast xwd loop
instead: frame B2_48 at tic 421.

**Quest cost.** No steady cost. The skin swap keeps one more texture resident. Stencil costs nothing.
A translation builds a separate GPU texture for each (skin, translation) pair the first time it is used
(`src/common/textures/texture.cpp:546-554`), which can hitch on the first hit. Precache it by drawing it
once at level start, or use Stencil.

---------------------------------------------------------------------------------------------------------

## c) TIER AURA — works

![c](shots/c_tieraura.png)  `shots/c_tieraura_pulse.gif`

From left to right: tier 0 plain | tier 1 blue | tier 2 red | tier 3 gold. Each tier gets three things:
- a body **translation** (`RSBlue = "112:127=192:207"`, `RSRed = "112:127=176:191"`,
  `RSGold = "112:127=[255,240,140]:[70,40,0]"`)
- an attached **pulse light**. The engine runs the pulse, so it costs no script per tic.
- an **additive aura shell** follower. Its MD3 has 6 frames of a wobbling normal-offset shell, and model
  interpolation turns them into a flowing surface. Its paletted grey skin is coloured by its own
  translation (`RSAuraBlue = "80:111=[150,200,255]:[0,0,0]"`), so one skin serves every tier. A
  sine pulses its alpha and scale.
```
A_SetTranslation(trans[t]);
A_AttachLight('RSTier', DynamicLight.PulseLight, lc[t], 32 + 8 * t, 56 + 12 * t,
	DynamicLight.LF_ATTENUATE, (0, 0, 30), 1.2 - 0.25 * t);      // last arg = pulse period in seconds
let a = RSLooks_AuraShell(Spawn("RSLooks_AuraShell", Pos));
a.master = self; a.A_SetTranslation(aura[t]); a.speed2 = 4.0 + 3.0 * t; a.baseAlpha = 0.3 + 0.05 * t;
// AuraShell.Tick:  Alpha = baseAlpha + 0.2 * sin(maptime * speed2);  Scale = 1 + 0.04 * sin(...)
```
```
Model RSLooks_AuraShell { Path "models" Model 0 "rs_blob_aura.md3" Skin 0 "aura_grey.png"
	FrameIndex RSAU A 0 0  FrameIndex RSAU B 0 1  … FrameIndex RSAU F 0 5 }   // state: RSAU ABCDEF 3 Bright; Loop
```
**QZD citations.** `A_AttachLight` is at `actor.zs:1337` and `src/playsim/a_dynlight.cpp:889-916`. The
PulseLight param is multiplied by TICRATE, so it is in seconds (`a_dynlight.cpp:902`). Light types and flags:
`wadsrc/static/zscript/actors/shared/dynlights.zs:32-55`. Translation on models (dropped only with
`IgnoreTranslation`): `src/r_data/models.cpp:77-79`.

**Notes.** Range remaps keep the eyes and horns, because only the green ramp moves. The Doom red ramp
reads flat because its own red light lights it. The gold aura is the loudest; its alpha was turned down once.

**Quest cost.** This is the most expensive look here. Per elite: one more actor, one more additive model
whose overdraw covers the whole monster (bad in VR up close), and one dynamic light that lights every
surface it touches. Keep it to a few elites at once. A cheaper tier is translation only, or translation plus
light with no shell.

---------------------------------------------------------------------------------------------------------

## d) DISSOLVE / SHATTER DEATH — works

| dissolve mid + shatter | every dissolve step held still (scene 9) |
|---|---|
| ![](shots/d_death_mid.png) | ![](shots/d_dissolve_steps.png) |

`shots/d_death.gif`, `shots/d_death_late.png`. Left: **dissolve**, which steps through 6 RGBA skins (holes
from a noise threshold, with a yellow-orange hot rim), with ember particles and a fading orange light. Right: **shatter**:
the monster model is replaced by 14 shard MD3 actors that copy its translation (`s.Translation = a.Translation`).
They spin (UseActorPitch / UseActorRoll), bounce, switch to Add after 12 tics and fade out, under a burst
light. The model's alpha-tested holes show the room behind them.
```
Death:
	RSBL A 0 { A_AttachLight('RSDie', DynamicLight.PointLight, "FF7020", 72, 0, DynamicLight.LF_ATTENUATE, (0,0,28)); A_NoBlocking(); }
	RSBL A 4 Bright A_ChangeModel("", 0, "", "", 0, "models", "blob_dis0.png");
	RSBL A 4 Bright { A_ChangeModel("", 0, "", "", 0, "models", "blob_dis1.png"); RSLooks_FX.Embers(self, 6); }
	…  blob_dis2 … blob_dis5 (light shrinks as it goes)
	TNT1 A 10 A_RemoveLight('RSDie');
	Stop;
```
```
Model RSLooks_Shard0 { Path "models" Model 0 "rs_shard0.md3" Skin 0 "blob_pal.png"
	Scale 1.4 1.4 1.4  UseActorPitch  UseActorRoll  FrameIndex RSSH A 0 0 }
```
**QZD citations.** Model skins are alpha-tested (`gl_mask_sprite_threshold`) when the style is Normal:
`src/rendering/hwrenderer/scene/hw_sprites.cpp:139`. `useactorpitch` and `useactorroll` are at
`src/r_data/models.cpp:901-905`. `A_SpawnParticle` is at `actor.zs:1225`.

**What didn't.** The shards are generic chunks with the monster's skin, not real pieces of its mesh. A true
"flies apart" needs the model pre-cut into pieces (one MD3 per chunk). The rig renders slowly on lavapipe
(about 3 fps with lights and particles), so `d_death.gif` skips dissolve steps. Scene 9 shows all six.

**Quest cost.** Six 128×128 RGBA skins (64 KB each) for a whole monster class. Each death briefly adds 14
model actors with physics, about 40 particles and one light, all gone within about 2 s. Cap the shard count
when many things die together.

---------------------------------------------------------------------------------------------------------

## e) RECOLOUR with A_SetTranslation, and the truecolor question — answered on the rig

![e](shots/e_recolour.png)
![e zoom](shots/e_recolour_zoom.png)

The left four use a **paletted skin** (`blob_pal.png`, an indexed PNG with the body painted in the green
ramp 112-127) and the right four a **truecolor skin** (`blob_rgb.png`, deliberately *off*-palette teal).
Translations from left to right: none | `RSRed` (range remap) | `RSBlue` (range remap) | `RSPurpleAll`
(`"0:255=%[0,0,0]:[1.6,0.6,2.0]"`, colourises every index).

**Finding: truecolor skins do recolour, but through the palette.**
- With no translation, the truecolor skin draws in full truecolor (smooth teal).
- With a translation, the engine first **quantises the truecolor image to the game palette**, then
  applies the remap: `FImageSource::CopyTranslatedPixels` → `CreatePalettedPixels` → `CopyPixelData(…, remap)`
  in `src/common/textures/image.cpp:180-185` and `205-211`, reached from `FTexture::CreateTexBuffer`
  in `src/common/textures/texture.cpp:357-362`.
- So a **range remap** only moves pixels whose *nearest palette colour* lies in the range. Off-palette pixels
  that snap to greys stay grey: see the grey blotches on truecolor `RSRed` and `RSBlue`. The off-palette
  smoothness is lost as well (palette banding).
- A **full-range colourise (`%[..]:[..]` on 0:255)** recolours a truecolor skin cleanly, because every index
  is remapped.
- The luminosity translations that keep true colour exist in the engine only for fonts
  (`src/common/engine/palettecontainer.h:117`, used in `src/common/fonts/hexfont.cpp`). Actors cannot reach them.

**Rule for RSQ.** Author skins that are to be recoloured as paletted PNGs, painting the parts that should
change in one ramp. Or use whole-skin `%` colourise translations on truecolor skins. Give a truecolor skin a
range remap only if its colours already sit on the palette.

**Quest cost.** Translation costs nothing per draw. Each (skin, translation) pair is one more GPU texture,
built on first use (`texture.cpp:546-554`).

---------------------------------------------------------------------------------------------------------

## f) POWER-UP GUN — works

![f](shots/f_powerup_levels.png)  `shots/f_powerup_cycle.gif` (one gun cycling 1 → 4, a level every 52 tics)

The gun MD3 has two surfaces, `body` (0) and `core` (1, the energy cell and barrel rings). A level-up swaps
**each surface's skin** on its own, re-attaches the light under the same id with a new colour, radius and
type (Point → Pulse from level 3), and at level 4 adds the gold additive hull follower. The cycling gun also
pops its scale and sprays a particle ring.
```
void SetLevel(int l)
{
	lvl = clamp(l, 1, 4);
	A_ChangeModel("", 0, "", "", 0, "models", String.Format("gun_body%d.png", lvl), CMDL_USESURFACESKIN);
	A_ChangeModel("", 0, "", "", 1, "models", String.Format("gun_core%d.png", lvl), CMDL_USESURFACESKIN);
	A_AttachLight('RSGunGlow', lvl >= 3 ? DynamicLight.PulseLight : DynamicLight.PointLight,
		GlowCol(lvl), 24 + 10 * lvl, 40 + 14 * lvl, DynamicLight.LF_ATTENUATE, (0, 0, 10), 0.6);
	if (lvl >= 4 && !glow) { glow = RSLooks_GlowHull(Spawn("RSLooks_GlowHullGun", Pos)); glow.master = self; }
	else if (lvl < 4 && glow) { glow.Destroy(); glow = null; }
}
```
```
Model RSLooks_Gun { Path "models" Model 0 "rs_gun.md3"
	SurfaceSkin 0 0 "gun_body1.png"  SurfaceSkin 0 1 "gun_core1.png"  FrameIndex RSGN A 0 0 }
```
**QZD citations.** `CMDL_USESURFACESKIN = 1 << 2` is at `wadsrc/static/zscript/constants.zs:391-393`. In
`A_ChangeModel` the skin index is the surface index when that flag is set (`p_actionfunctions.cpp:5504-5547`).
`surfaceskin` is at `src/r_data/models.cpp:987`. `A_AttachLight` with an existing id updates that light (`FindUserLight(self, lightid, true)`, `a_dynlight.cpp:892`).

**Note.** `A_ChangeModel` is an `action` function. Calling it from plain methods (`SetLevel`,
`RSLooks_DissolveStep.SetStep`) compiled and worked on REMA. QZD should behave the same: `stateinfo` is null
there, and `ACTION_CALL_FROM_PSPRITE` / `INVENTORY` are false. But this is REMA-verified only. For
a weapon's own HUD model, pass `CMDL_WEAPONTOPLAYER` from the PSprite.

**Quest cost.** A surface-skin swap is free. Each pickup carries one dynamic light, which is the thing to
watch with many pickups in one room, as in `shots/f_powerup_levels.png` where four lights mix on the floor.
Level 4 adds one follower actor and one additive draw.

---------------------------------------------------------------------------------------------------------

## Shared pieces and other QZD checks
- Captions: `EventHandler.RenderOverlay` (`wadsrc/static/zscript/events.zs:181`) +
  `Screen.DrawText` (`wadsrc/static/zscript/engine/base.zs:564`). Event handler via MAPINFO `AddEventHandlers`.
- Used and present in QZD `actor.zs`: `SetOrigin` 753, `SetZ` 846, `isFrozen` 513, `GetAge` 924,
  `A_SpawnParticle` 1225, `A_RemoveLight` 1338, `DamageMobj` 801.
- The camera is pinned by the handler for captures (all players: angle 0, pitch 8). That is rig staging, not mod logic.

## Rig notes (for the next person)
- Flat mode in a fresh HOME starts with `vid_defwidth/height=1400` and `vid_fullscreen=true`. On Xvfb
  with no window manager that gives a 1536×864 window showing the top-left of a 1920×1080 frame: off-centre,
  with the bottom HUD cut off. Fixed in this lab's own ini (`home/.config/doomxr/doomxr.ini`:
  1536×864, windowed). The rig's `run/home` was not touched.
- `i_timescale` had no effect. Short events were captured with a fast `xwd` loop (`tools/run.sh … 0.03 …`),
  and `+rs_debug 1` stamps the tic on every frame.
- No script errors in any run (`raw/*.stdout`). Monado was not used: all captures are `vr_mode 0`.

## Not done / next ideas (not built)
- Pre-cut monster pieces for a true shatter; `-1` FrameIndex entries as an alternative to one class per hull.
- A GLDEFS brightmap for the gun core, so it glows without `Bright` on the whole actor. Plain GLDEFS, not tested here.
- Measure on a Quest: none of the costs above were measured on hardware.
