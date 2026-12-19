# Engine findings for the optimization lane (QZD 17.3, PC OpenVR build)

Read-only research. Nothing was changed anywhere. Engine source read at tag `qzd17.3` of
`github.com/emawind84/gzdoom` (sparse clone, the same tree the Engine Survey cites). All paths below are
relative to that repo's `src/` unless they start with `wadsrc/`. The survey (`RSQ_EngineSurvey/QZD_17.3`)
is mostly about the Quest/OpenXR build; this file is about the **Windows desktop build with OpenVR
(vr_mode 10)**, which lives in `rendering/gl/stereo3d/gl_openvr.cpp`.

Confidence words: **certain** = read in the code; **likely** = read the code but behaviour depends on
driver / SteamVR / something outside it; **unsure** = inference.

---

## 1. Frame timing we can log (most urgent)

### 1.1 What prints timing as text, and where it goes

| Command / cvar | What it shows | Goes to the console log? | Evidence | Confidence |
|---|---|---|---|---|
| `stat fps` | "N ms (M fps)" of the last frame | **No.** All `stat` pages are drawn on screen only (`FStat::PrintStat` draws text with `DrawText`). | `d_main.cpp:836-840`, `common/engine/stats.cpp:97-127` | certain |
| `stat rendertimes` | CPU times: BSP, clip, walls/flats/sprites render+setup, 2D, Finish3D, main/worker thread, All, Drawcalls, Postprocess, Finish. Refreshes once a second. | **No** (screen only) | `common/rendering/hwrenderer/data/hw_clock.cpp:91-111`, `:132-144` | certain |
| `stat renderstats` | Counts: walls, splits, flats, sprites, decals, portals | No (screen only) | `hw_clock.cpp:113-119`, `:146-151` | certain |
| `stat lightstats`, `stat bufferstats` | dynamic-light counts; vertex/light/bone buffer fill | No (screen only) | `hw_clock.cpp:121-130`, `:153-165` | certain |
| `stat gpu` | GPU time (GL timer queries) **only for groups that call PushGroup**: in the GL backend that is ShadowMap, PresentEyes, CopyToBackbuffer and the post-process passes. **The 3D scene itself is not timed.** | No (screen only) | `common/rendering/gl/gl_debug.cpp:59-75`, `:115-142`; groups at `gl_framebuffer.cpp:479`, `gl_postprocess.cpp:149,170`, `gl_renderbuffers.cpp:1002` | certain |
| `stat think` | playsim thinker time per tic | No (screen only) | `playsim/dthinker.cpp:1054` | certain |
| `vid_fps 1` | same "ms (fps)" text, top-right of screen | No (screen only) | `d_main.cpp:842-861`; cvar `common/engine/i_interface.cpp:35` (not archived) | certain |
| **`bench`** | One snapshot: map name, player x/y/z/angle, **fps**, then renderstats + rendertimes + lightstats. | **Yes, but to a file, not the log**: appends to `benchmarks.txt` in the current working directory, and prints "Benchmark info saved" to the console. | `hw_clock.cpp:172-215`; location text `d_main.cpp:2924-2930` | certain |
| **`profilethinkers <mode> [limit]`** | Per-class thinker time for one tic, printed as a table | **Yes** (Printf, so it lands in `+logfile`) | command `playsim/dthinker.cpp:833-881`; printer `dthinker.cpp:144-264` | certain |
| `timedemo <lump>` | "timed N gametics in M realtics (X fps)" | Ends with `I_FatalError`, which on Windows **pops an error dialog**. Not silent. Do not use for unattended runs. Also needs a recorded demo, which desyncs easily with heavy mods. | `g_game.cpp:2881-2887`, `:3185-3193` | certain |
| `acsprofile`, `scriptstat` | ACS profiling | Yes (Printf) | `playsim/p_acs.cpp:10629`, `:10926` | certain |

Notes on `bench`:
- It fires on the first frame where the console is closed (`ConsoleState == c_up`). If `vid_fps` was off,
  it turns it on and waits 5 s for the fps counter to settle, then writes, then turns it back off
  (`hw_clock.cpp:174-198`, `:201-215`). Each `bench` writes one snapshot. (certain)
- The fps value it writes is a whole-second average (`d_main.cpp:815-834`, `LastFPS`). The times are
  **CPU** clocks (`glcycle_t` is a `cycle_t`, `common/engine/stats.h:269-282`), not GPU. (certain)
- `Finish` is the time spent in `Swap()`: FPS limiter + SwapBuffers + **glFinish** (with the default
  `gl_pipeline_depth 0`). So with default settings **`Finish` is roughly "time the CPU waited for the
  GPU"**. That is the best GPU-bound signal the text output has. (`common/rendering/gl/gl_framebuffer.cpp:296-322`; certain that it waits; likely that it approximates GPU-bound time)
- Console scripts can repeat it: the dispatcher understands `wait N` (tics) (`common/console/c_dispatch.cpp:355`),
  so a command line like `+map MAP01 +wait 350 +bench +wait 700 +bench +wait 70 +quit` is possible.
  `quit`/`exit` exist (`common/console/c_enginecmds.cpp:61-66`). (certain for the commands; exact `+wait`
  chaining on the command line: likely)

### 1.2 A precise clock in ZScript (the best way to get every frame into the log)

- `Object.MSTime()` (uint, ms) and `Object.MSTimeF()` (double, ms with sub-ms precision) are static on the
  base `Object` class, so any handler can call them. Declared `wadsrc/static/zscript/engine/base.zs:779-780`;
  implemented `common/objects/dobject.cpp:659-667` as `I_msTime()` / `I_msTimeF()` =
  `I_nsTime()/1e6` (`common/utility/i_time.cpp:155-163`). (certain)
- `System.GetTimeFrac()` exists (`base.zs:246`) but is tic fraction, not a clock. `SystemTime.Now()` is
  epoch seconds (`common/engine/date.cpp:232`). Use `MSTimeF`. (certain)
- `RenderOverlay` is called **once per displayed frame**, from the 2D HUD pass after both eyes are
  rendered (`g_statusbar/shared_sbar.cpp:1234` inside `DrawTopStuff`, called from `D_Display` at
  `d_main.cpp:1094-1110`). So `MSTimeF()` differences between successive `RenderOverlay` calls = full
  frame period (both eyes + 2D + swap/compositor wait). (certain for once-per-frame; the HUD pass is
  skipped while `hud_toggled` is on, `d_main.cpp:1067`)
- Recipe: in a `RenderOverlay`, keep a ring of frame deltas; every 2 s `Console.Printf` the mean, the
  95th percentile and the max. `Console.Printf` goes to `+logfile`. Cheap: a few VM calls per frame.
  Tag lines with a fixed prefix for grepping. (likely: works, the VM cost is tiny)

### 1.3 Running hidden / silent / without the headset

- **`-nosound`** exists and also disables music (`common/audio/sound/i_sound.cpp:253-257`,
  `sound/s_doomsound.cpp:214`). (certain)
- **`-nodraw`** skips `D_Display` entirely (`g_game.cpp:3132`, `d_main.cpp:953-954`). Useful only to time
  playsim alone. (certain)
- **Uncap:** `vid_maxfps 0` turns off the limiter (`common/rendering/v_framebuffer.cpp:258-259`);
  `vid_vsync` defaults to false (`common/rendering/v_video.cpp:183`); `cl_capfps` defaults false
  (`v_framebuffer.cpp:61`). Default `vid_maxfps` is 500 (`v_video.cpp:85-95`). So `+vid_maxfps 0
  +vid_vsync 0` uncaps. (certain; the driver may still force vsync: likely not by default)
- **Background traps (important for an unattended run):**
  - If the window is not the active app, `D_Display` returns without drawing unless
    `vid_activeinbackground 1` **and** the window is not fullscreen (`d_main.cpp:957-960`; cvar default
    false, `d_main.cpp:745`). `AppActive` follows `WM_ACTIVATEAPP` (`common/platform/win32/i_input.cpp:486-488`). (certain)
  - The game also **pauses** in the background unless `i_pauseinbackground 0`
    (`common/audio/sound/s_sound.cpp:51`, `:1821-1823`, default true). (certain)
  - So a hidden run needs: `+vid_fullscreen 0 +vid_activeinbackground 1 +i_pauseinbackground 0`.
  - A minimized window has no client area; the code then pretends the window is 160x120
    (`v_framebuffer.cpp:179-185`), so a minimized run would measure a tiny resolution. Use a normal
    window placed off to the side, not minimized. (certain for the 160x120 fallback)
- **`+logfile <name>`** is honoured early, before startup (`d_main.cpp:3803-3808`). (certain)
- `-norun` and batch mode exist (`d_main.cpp:3809-3812`, `:3331`) but are for startup checks, not timing.

### 1.4 What vr_mode 0 and vr_mode 3 render (a headset stand-in)

- Every mode goes through the same loop: for each eye, a **full** `StartDrawInfo` + `ProcessScene`
  (BSP walk, clipping, building draw lists, drawing, post-process) (`rendering/hwrenderer/hw_entrypoint.cpp:142-211`). (certain)
- vr_mode 0 = mono, 1 eye (`common/rendering/hwrenderer/data/hw_vrmodes.cpp:227-229`).
- vr_mode 3 (`VR_SIDEBYSIDEFULL`) = **2 eyes, each half the window width** (`hw_vrmodes.cpp:201`,
  `:213`, `:244-245`; enum `hw_vrmodes.h:13`). So the CPU and draw-call load is the same as the headset
  (two full scene passes), but the pixel load is one window, split in two. (certain)
- To approach headset pixel counts on a 1920x1080 window: `vid_scalefactor` goes up to 2.0
  (`common/rendering/r_videoscale.cpp:177-183`), giving 3840x2160 internal, so each eye of vr_mode 3 is
  1920x2160, close to a typical PC headset eye. (likely; check SteamVR's actual per-eye size, see §2)
- **vr_mode 10 (OpenVR) blocks in `WaitGetPoses` every frame** (`rendering/gl/stereo3d/gl_openvr.cpp:2387-2390`),
  so headset runs are paced by the compositor; that is why off-headset runs need vr_mode 0 or 3. If no
  headset or runtime is found, mode 10 silently falls back to mono (`hw_vrmodes.cpp:254-258`,
  `gl_openvr.cpp:1108-1112`). (certain)

### 1.5 Recommended unattended timing command line (no headset, no sound)

```
qzdoom.exe -iwad doom2.wad -file <mods> -nosound +logfile fieldtime.log
  +vid_fullscreen 0 +vid_activeinbackground 1 +i_pauseinbackground 0
  +vid_maxfps 0 +vid_vsync 0 +vr_mode 3 +vid_scalefactor 2
  +map <map> +wait 350 +bench +wait 700 +bench +wait 35 +quit
```
plus a tiny ZScript `RenderOverlay` frame-timer printing averages with `Console.Printf`. Run the same
line with THE FIELD on and off (two runs) to get the delta. `benchmarks.txt` appears in the working
directory. (likely: each piece is certain, the combined line is untested)

Caveat: the player stands still in an empty start room unless something drives combat (a save game near a
fight, `summon` lines in the command, or a scripted spawner). `+wait` is in tics (35 per second).

---

## 2. OpenVR (vr_mode 10): two eyes, render size

- **The whole scene is rendered twice, from scratch.** The per-eye loop builds a new `HWDrawInfo` and
  calls `ProcessScene` per eye: BSP traversal, clipping, sprite/wall/flat setup and draw lists are all
  rebuilt for each eye; nothing is shared between eyes (`rendering/hwrenderer/hw_entrypoint.cpp:146-210`). (certain)
- Post-process (tonemap, bloom, etc.) also runs per eye (`hw_entrypoint.cpp:184-201`). (certain)
- Per-eye render size = `vrSystem->GetRecommendedRenderTargetSize()` (`gl_openvr.cpp:1132`), written over
  the scene and screen viewports in `OpenVRMode::AdjustViewport` (`gl_openvr.cpp:1224-1236`, called from
  `common/rendering/gl/gl_framebuffer.cpp:429-436`). SteamVR's recommended size already includes the
  SteamVR "render resolution" (supersampling) setting. (certain for the call; likely for the SteamVR side)
- **No engine cvar scales it.** `vid_scalefactor` is overwritten because `AdjustViewport` replaces the
  viewport with `sceneWidth/sceneHeight` (`gl_openvr.cpp:1229-1235`). The only knob is SteamVR's
  per-application render resolution. (likely; I found no other path)
- Extra per-eye copies after the scene: `BlitToEyeTexture` (`gl_openvr.cpp:1352-1356`), then for each eye
  `submitFrame` draws a full-eye quad into an RGBA8 texture and calls `Submit`
  (`gl_openvr.cpp:879-925`). The desktop mirror is drawn too (`doRenderToDesktop` is a hard `true`,
  `gl_openvr.cpp:312`; `vr_desktop_view` default 2 = right eye only, `common/rendering/hwrenderer/data/hw_vrmodes.cpp:83`,
  `gl_openvr.cpp:1365-1388`). `vr_desktop_view -1` skips the mirror (`gl_openvr.cpp:1358`). These are
  small fixed costs (a few full-screen copies). (certain)
- Before rendering, OpenVR `SetUp` clears both eye buffers and calls `WaitGetPoses`
  (`gl_openvr.cpp:2370-2390`). (certain)

---

## 3. What a custom material shader costs beyond its own pixel work

**How programs are built.** Each distinct (shader file, material type, defines) is compiled once into one
GL program per pass type; textures that use the same `shader` file with the same texture-name list share
one program (`r_data/gldefs.cpp:1485-1502` and `:1905-1920` dedupe by path + type + defines;
compile in `common/rendering/gl/gl_shader.cpp:864-876`). So THE FIELD has only a handful of programs
(one per .fp file), not 22,729. (certain)

**Custom shaders always get the "discard" variant.** The engine compiles a no-alpha-test copy only for the
built-in default/warp/brightmap shaders; every user shader is compiled with `usediscard = true`
(`gl_shader.cpp:842-876`, `common/rendering/gl/gl_shader.h:348-360`). So `if (frag.a <= uAlphaThreshold) discard;`
(`wadsrc/static/shaders/glsl/main.fp:877-879`) is in every FIELD program, even on solid walls. (certain)

**Per draw call (every wall piece, flat piece, sprite, model surface), per eye:**
- `FGLRenderState::Apply()` runs `ApplyState` + `ApplyBuffers` + `ApplyShader` (`common/rendering/gl/gl_renderstate.cpp:309-314`).
- `ApplyShader` sets ~30 uniforms, but each `Set` only calls `glUniform*` when the value changed
  (`gl_renderstate.cpp:92-261`; cache in `common/rendering/gl/gl_shader.h:58-78`). `glUseProgram` only
  happens when the program changes (`gl_shader.cpp:771-777`). (certain)
- **Texture binding:** `ApplyMaterial` skips everything if the material is the same as the last one; if
  not, it re-binds **every layer** of the new material (`gl_renderstate.cpp:322-375`). A FIELD material has
  4 base layers (base, brightmap-or-placeholder, detail-or-placeholder, glow-or-placeholder,
  `common/textures/hw_material.cpp:100-128`, custom layers `:130-152`) plus the 8 custom textures = **12 texture binds on every
  material change**, even though the 8 FIELD canvases are the same for every material. (certain for the
  code path; the real driver cost per bind is unsure, likely well under a microsecond each on NVIDIA)
- Models also upload the model matrix and a CPU-computed normal matrix per draw
  (`gl_renderstate.cpp:193-206`). (certain)

**Batching: there is none.** Every wall piece is its own `glDrawArrays` (`rendering/hwrenderer/scene/hw_walls.cpp:90-106`, `RenderWall`),
every flat section its own draw, every sprite its own 4-vertex draw (`rendering/hwrenderer/scene/hw_sprites.cpp:297`),
every model surface its own `glDrawElements` (`common/models/models_md3.cpp:353-379`). A custom shader
does not "break" batching, because nothing is batched; it adds the material-change binds above. (certain)

**Order of the opaque pass.** Plain walls, plain flats, masked walls, masked flats, then models
(`rendering/hwrenderer/scene/hw_drawinfo.cpp:533-582`). Lists are in BSP order (roughly front to back),
because `gl_sort_textures` is **off by default** (`hw_drawinfo.cpp:56`, `:543-550`). There is **no depth
pre-pass**. (certain)
- Turning `gl_sort_textures` on would group walls/flats by texture (fewer material changes, fewer binds)
  but throws away the front-to-back order, so more hidden pixels would run the heavy shader. With a heavy
  pixel shader, leave it off. (certain for what it does; the trade-off is likely)

**Sprites (the big one).**
- **Every plain sprite goes into the translucent list**, opaque or not. Only models and wall-sprites go into
  the opaque `GLDL_MODELS` list (`rendering/hwrenderer/scene/hw_drawlistadd.cpp:141-155`). (certain)
- The translucent list is drawn **back to front with depth writes off** (`hw_drawinfo.cpp:593-613`, depth mask off at `:603`;
  `DrawSorted` builds a sort tree each eye, `rendering/hwrenderer/scene/hw_drawlist.cpp:641-720`, `:943-958`).
  So overlapping sprites (crowds, gore, effects) all pay their full shader cost; nothing hides behind
  another sprite. (certain)
- Each sprite is one draw call per eye, more if a sector has 3D-floor light slices (one draw per slice,
  `hw_sprites.cpp:253-297`) or a second draw for the fog layer of subtractive styles (`hw_sprites.cpp:211-216`, `:299-305`). (certain)
- Since sprites are sorted by depth, the material changes on almost every sprite, so the 12-texture rebind
  happens per sprite. (likely)
- Alpha threshold per sprite: textures without translucency use `gl_mask_sprite_threshold` (0.5 default,
  `hw_drawinfo.cpp:62`); translucent textures use "> 0"; some styles use no alpha test
  (`hw_sprites.cpp:135-140`). (certain)

**Key consequence for THE FIELD:** in `main.fp`, `SetupMaterial()` (the whole FIELD work) runs **before**
the alpha test (`main.fp:858-879`). The FIELD `SetupMaterial` only has a distance guard
(`TextureLights/tools/field/field.glsl:1416-1427`; guard text `tools/field/build_field.py:40`). So the
**transparent part of every sprite quad runs the full FIELD shader and is then thrown away**. An early
`return` when the base alpha is at or below `uAlphaThreshold` gives the same picture and skips that work.
See §5. (certain for the order; the size of the win depends on how much of each quad is empty, likely
30-60% for typical Doom monster sprites)

## 4. Canvas textures painted from ZScript

- **They are GPU render-to-texture, not CPU uploads.** Each frame, before the scene, the engine walks all
  canvases and, **only for those drawn into since last frame** (`CheckNeedsUpdate`), binds the canvas as a
  framebuffer and plays back its 2D command list (`rendering/hwrenderer/hw_entrypoint.cpp:376-388`;
  `screen->RenderTextureView` at `common/rendering/gl/gl_framebuffer.cpp:262-277`; FBO bind
  `common/rendering/gl/gl_renderer.cpp:161-169`). (certain)
- **Once per frame, not per eye** (it is outside `RenderViewpoint`'s eye loop, `hw_entrypoint.cpp:376-388`
  vs `:146-210`). (certain)
- **An unchanged canvas costs nothing.** Any `Canvas` draw call sets `NeedUpdate` (e.g.
  `common/2d/v_draw.cpp:291`, `:365`, `common/2d/v_drawtext.cpp:251`); if ZScript does not draw, nothing is
  redrawn (`common/textures/textures.h:336-338`). (certain)
- **Old content stays.** The canvas framebuffer is not cleared when it is bound (`gl_renderer.cpp:161-169`),
  and the command list is cleared after playback (`hw_entrypoint.cpp:385`). So a canvas only needs the
  texels that changed to be repainted. (certain: the only clears in `Draw2D` are stencil clears,
  `common/rendering/hwrenderer/hw_draw2d.cpp:76`, `:120`; the GL texture code has no colour clear on bind)
- **Where the cost is:** GPU side is small (consecutive same-style quads merge into one draw,
  `common/2d/v_2ddrawer.cpp:222-236`, `common/2d/v_2ddrawer.h:161-190`; colour goes in the vertex so `Clear` rectangles of different
  colours still merge, `v_2ddrawer.cpp:1006-1034`). The real cost is **CPU: one ZScript native call + 4
  vertices + 6 indices per painted rectangle**, plus the vertex upload. A 256x256 canvas painted texel by
  texel is 65,536 calls per frame. (certain for the mechanism; per-call cost unsure, likely ~0.1-0.3 µs with the JIT)
- The PC x86-64 build has the ZScript JIT on by default (`common/scripting/vm/vmframe.cpp:47-52`;
  `CMakeLists.txt:222-224`). (likely: depends on how his exe was built)
- VR oddity, not a cost: in VR modes `Draw2D` skips setting the viewport and 2D projection
  (`hw_draw2d.cpp:66-72`; OpenVR `IsVR()` is true, `rendering/gl/stereo3d/gl_openvr.h:104`). The survey flags
  canvases as unverified in VR for this reason (`surveys/12_MODEL_LOOKS.md:627-630`). It evidently works for
  him, but a flat-screen run and a headset run may not paint canvases identically. (unsure)

## 5. Uniforms a material shader can use to leave early, and discard vs early-Z

Available to every material shader (declared in the shared header, `common/rendering/gl/gl_shader.cpp:227-300`):
- `uAlphaThreshold` - the exact value the engine's own `discard` uses (`main.fp:877-879`):
  -0.001 for solid walls/flats (nothing is discarded), 0.499 for masked walls and most sprites, 0.0 for
  translucent-texture sprites (`common/rendering/hwrenderer/data/hw_renderstate.h:591-595`,
  `hw_drawinfo.cpp:554`, `:564`, `:598`, `hw_sprites.cpp:135-140`).
  **Safe early-out:** right after `SetMaterialProps(...)`, `if (material.Base.a <= uAlphaThreshold) return;`
  The pixel is discarded anyway, so the picture is identical, as long as no later FIELD step raises
  `material.Base.a`. (certain that the engine discards it; `material.Base` is set from the texel in `SetMaterialProps`, `main.fp:676`; a quick grep found no write to `.a` in `RF_Dust`/`RF_Smoke`, `TextureLights/tools/field/torch.glsl:270-330`)
- `uTextureMode` - low 16 bits = texture mode (normal, stencil, opaque, inverse, alpha-texture, fog layer
  = 7, ...), high bits = flags such as `TEXF_Brightmap` (used by the FIELD already, `field.glsl:304`).
  `(uTextureMode & 0xffff) == 7` is the fog-layer pass, whose colour is replaced by fog anyway
  (`main.fp:906-921`): FIELD work there is wasted. (certain)
- `uLightLevel` (= `uLightAttr.a`, `gl_shader.cpp:276`), `uFogEnabled`, `uFogDensity`, `uFogColor`,
  `uObjectColor`, `uAddColor`, `uDynLightColor`, `uLightIndex` (-1 = no dynamic lights), `uGlow*`,
  `uDesaturationFactor`, `uInterpolationFactor`, `timer`, `ModelMatrix` and, from the viewpoint block,
  `uCameraPos`, `ProjectionMatrix`, `ViewMatrix`, `uGlobVis`, `uViewHeight`. Varyings: `pixelpos`
  (world position; `.w` is view depth), `vColor` (light colour; `.a` = sprite alpha), `vWorldNormal`,
  `vTexCoord`. (certain)
- There is **no uniform for the blend mode** (additive vs normal). A shader can only infer it from
  `uAlphaThreshold`, `uTextureMode` and `vColor.a`. (certain)

**discard and early-Z.** Every FIELD program contains `discard` (§3). On NVIDIA, a shader that can
discard while depth writes are on keeps the early depth *test* but must delay the depth *write* until the
shader finishes. For the opaque pass this weakens early rejection a little; for sprites (depth writes are
off in the translucent pass, `hw_drawinfo.cpp:603`) it changes nothing. (likely; hardware behaviour,
not in the engine code)
- A material shader could add `layout(early_fragment_tests) in;` (programs are `#version 430` when SSBOs
  are available, else 330, `gl_shader.cpp:403-411`; 330 would need an extension). That is **safe only for
  textures that never discard** (solid walls/flats) and for sprites in the no-depth-write pass; on masked
  walls it would let holes write depth and change the picture. It needs a separate shader file for masked
  textures. (unsure; test before relying on it)

## 6. Models and voxels

- **MD3/MD2/OBJ:** vertices for all frames live in a static vertex buffer built once
  (`BuildVertexBuffer`, called at `r_data/models.cpp:585`); frame-to-frame interpolation happens **in the vertex
  shader** by binding two frame offsets (`rendering/hwrenderer/hw_models.cpp:150-160`,
  `SetInterpolation` `:123-126`). No per-frame vertex upload. One `glDrawElements` per surface per model
  per actor per eye (`common/models/models_md3.cpp:377-379`). (certain)
- **IQM:** bones are computed **on the CPU every time the model is drawn** (`CalculateBones`,
  `r_data/models.cpp:540-575`; `common/models/models_iqm.cpp:588-606`, `:664`) and uploaded to the bone
  buffer (`models_iqm.cpp:471-474`). Because the scene is drawn per eye, this is done **twice per frame**
  in VR. (certain for per-draw; likely 2x since `RenderModel` is reached from each eye's draw list)
- **Voxels:** turned into a static mesh once (`common/models/models_voxel.cpp:325-345`), then one draw
  per actor per eye (`models_voxel.cpp:403-408`). Cheap on the CPU; pixel cost is the material shader if the
  voxel skin has one. (certain)
- Opaque models are drawn in the opaque pass with depth writes (`hw_drawlistadd.cpp:141-155`,
  `hw_drawinfo.cpp:576`); translucent-style models go to the sorted translucent list. (certain)
- **What dominates with many monsters on screen:** draw calls x2 eyes (each with a material change =
  12 binds when FIELD skins differ), CPU bone work for IQM, and the FIELD pixel shader over model pixels.
  For MD3 the GPU vertex work is minor. (likely)
- **Cvars:** there is **no hardware-renderer model on/off or model LOD cvar** (`r_models` is software
  renderer only, `rendering/swrenderer/scene/r_scene.cpp:66`). `gl_sprite_distance_cull` (default 2000
  map units) drops **all** things, sprites and models, beyond that distance (`hw_sprites.cpp:763-787`).
  `r_drawvoxels` (default true, `rendering/r_utility.cpp:110`; used `r_data/models.cpp:1171`) swaps voxels
  for sprites. `gl_interpolate_model_frames` (default true, `r_data/models.cpp:57`). (certain)

## 7. Dynamic lights off (gl_lights 0): what still costs

- `gl_lights` defaults to false (`g_cvars.cpp:76-83`); turning it off deletes all attached lights.
  `HasDynamicLights` is forced false each frame unless the map has light probes
  (`d_main.cpp:408-415`). With it false: no shadow map update (`hw_entrypoint.cpp:118-131`, also needs
  `gl_light_shadowmap`, default false, `common/rendering/hwrenderer/data/hw_shadowmap.cpp:62`), no
  per-wall/flat light lists, no sprite light lookups (`hw_sprites.cpp:176-184`). (certain)
- Light attachment from GLDEFS / `A_AttachLight` is skipped while lights are off (`dolights`,
  `playsim/dthinker.cpp:113-135`). Exception: the paused path re-attaches without checking
  (`p_tick.cpp:100-112`); harmless. (certain)
- Leftovers: map-placed `DynamicLight` actors still attach a light and tick it every tic
  (`wadsrc/static/zscript/actors/shared/dynlights.zs:95-98`; tick loop `playsim/dthinker.cpp:165-168`,
  `playsim/a_dynlight.cpp:255-365`). Doom 2 maps rarely have them. Per frame, `mLights->Clear()` is trivial
  (`hw_entrypoint.cpp:364`). `gl_max_lights` (80000, `common/rendering/hwrenderer/data/hw_lightbuffer.cpp:33`) is
  only a buffer size. **So lights-off costs essentially nothing.** (certain)

## 8. Other engine costs that matter for heavy mods in VR (with defaults)

| Thing | Cost | Cvar (default) | Evidence | Confidence |
|---|---|---|---|---|
| Whole scene x2 eyes | BSP walk, clipping, sprite setup, draw lists, post-process all per eye | none | `hw_entrypoint.cpp:146-210` | certain |
| No CPU/GPU overlap | with pipeline depth 0 the engine calls `glFinish` after every swap, so the CPU waits for the GPU each frame | `gl_pipeline_depth` (0; restart needed; max 4 on desktop) | `common/rendering/gl/gl_framebuffer.cpp:296-322`; `common/rendering/v_video.cpp:78-83`; `common/rendering/hwrenderer/data/buffers.h:9-13` | certain for the code; in OpenVR `WaitGetPoses` paces the frame anyway, so the gain in the headset is unsure |
| Worker thread for wall setup | on by default | `gl_multithread` (true) | `rendering/hwrenderer/scene/hw_bsp.cpp:53`, `:1060-1075` | certain |
| Particles | each particle is a sprite in the translucent list: one draw per particle per eye | `r_maxparticles` (4000) | `g_cvars.cpp:125`; survey `17_PARTICLES_FX.md` | certain |
| Decals | drawn after the opaque pass, per wall | `cl_maxdecals` (20 in this build) | `g_cvars.cpp:102`; `hw_drawinfo.cpp:579-582` | certain |
| Translucent sort | builds a sort tree per eye; sprites may be split by translucent walls/flats | none | `hw_drawlist.cpp:641-720`, `:495` | certain |
| Sprite clipping | `-1` = anamorphic squash of sprites into floors (cheap); `>1` checks 3D floors | `gl_spriteclip` (-1) | `hw_sprites.cpp:86`, `:667-668`, `:1163` | certain |
| Portals | each portal = a nested full scene pass | `gl_max_portals` (-1 = no limit), `gl_portals` (true) | `hw_drawinfo.cpp:622-624`; `rendering/hwrenderer/scene/hw_portal.cpp:41`; `common/rendering/hwrenderer/data/hw_cvars.cpp:56` | certain |
| Camera textures | full extra scene render each frame they are visible | none | `hw_entrypoint.cpp:390-402` | certain |
| Post-process | SSAO, bloom, FXAA, lens, tonemap all off by default; each runs per eye if on | `gl_ssao` 0, `gl_bloom` false, `gl_fxaa` 0, `gl_lens` false, `gl_tonemap` 0 | `common/rendering/hwrenderer/postprocessing/hw_postprocess_cvars.cpp:30-61` | certain |
| MSAA | multiplies scene buffer cost | `gl_multisample` (1 = off) | `common/rendering/gl/gl_renderbuffers.cpp:37` | certain |
| Thinkers / ZScript | one thread, before the frame | `vm_jit` (true on x86-64) | `vmframe.cpp:47-52` | likely |
| Lite shader | simpler lighting in main.fp (changes the look) | `gl_lite_shader` (false) | `gl_shader.cpp:55`, `:715-716`; `main.fp:885-888` | certain (not usable: changes visuals) |
| Custom shaders on/off | global switch, falls back to plain materials | `gl_customshader` (true) | `common/textures/hw_material.cpp:33`, `:128-152`; `gl_shader.cpp:861` | certain; good A/B switch for measurement (restart to be safe) |
| Sprite shadows | extra sprite per actor | `r_actorspriteshadow` (0 = off) | `rendering/r_utility.cpp:122` | certain |
| Background pause / draw | see §1.3 | `i_pauseinbackground` (true), `vid_activeinbackground` (false) | §1.3 | certain |

---

## 9. How to measure THE FIELD's share without the headset (summary)

1. Same command line twice (§1.5): once normal, once with `+gl_customshader 0` (all material shaders off,
   materials fall back to plain; set it on the command line, because materials are built at load,
   `common/textures/hw_material.cpp:33`, `:128-152`). The difference in frame time is THE FIELD's GPU+bind
   cost. A third run with the canvas-painting handler disabled (mod-side switch) isolates the ZScript CPU
   cost. (likely)
2. Read `benchmarks.txt` for CPU split: `Finish` large = GPU-bound; `Render`/`Drawcalls` large = CPU-bound
   submit; `Setup`/`BSP` large = scene walk. Times are per frame, both eyes together. (certain for what is
   timed, §1.1)
3. The ZScript `RenderOverlay` timer gives the full frame period every frame, so dips (95th percentile,
   max) show up, not just a 1-second average. (certain)
4. `profilethinkers -t 20` once in the run prints the 20 most expensive thinker classes for one tic to the
   log; that shows if the canvas painters or monster thinkers are the CPU problem. (certain)

Limits: vr_mode 3 reproduces the two-eye CPU load and, with `vid_scalefactor 2`, roughly the pixel load;
it does not reproduce SteamVR's compositor wait or its exact eye size (§2). (likely)

---

## Engine-side facts that matter most for the plan (ranked)

1. **Sprite quads run the full FIELD shader on their transparent pixels, then the engine discards them.**
   `SetupMaterial` runs before the alpha test (`main.fp:858-879`), and every sprite is in the
   no-depth-write translucent pass (`hw_drawlistadd.cpp:141-155`, `hw_drawinfo.cpp:603`). An early
   `if (material.Base.a <= uAlphaThreshold) return;` in the sprite/model FIELD shader is pixel-identical
   and is probably the biggest single GPU win in crowded fights. Also skip work when
   `(uTextureMode & 0xffff) == 7` (fog layer, colour is thrown away, `main.fp:906-921`). (certain mechanism)
2. **Everything is done twice, per eye, from scratch** (BSP, sprite setup, draw lists, draw calls,
   post-process; `hw_entrypoint.cpp:146-210`). Any per-draw CPU cost and any per-pixel cost counts x2.
   Canvas repaints and ZScript are done once per frame. (certain)
3. **No batching; each material change rebinds 12 textures** (4 base + 8 FIELD canvases;
   `gl_renderstate.cpp:322-375`, `hw_material.cpp:100-152`). Sprites change material almost every draw.
   Fewer distinct materials does not help sprites (sorted by depth); `gl_sort_textures` would help walls but
   costs front-to-back order. Measure CPU `Render`/`Drawcalls` before acting. (certain code; size unsure)
4. **Canvases are cheap on the GPU, costly on the CPU per painted rectangle**; they are rendered once per
   frame only if drawn into, and keep their old pixels (`hw_entrypoint.cpp:376-388`,
   `gl_renderer.cpp:161-169`). Paint only what changed, and paint fewer, larger rectangles. (certain)
5. **Measurement is possible headless and silent**: `-nosound`, windowed with
   `vid_activeinbackground 1` + `i_pauseinbackground 0`, `vid_maxfps 0`, `vr_mode 3` + `vid_scalefactor 2`,
   `bench` to `benchmarks.txt`, a `MSTimeF()` frame timer in `RenderOverlay` printing to `+logfile`, and
   `gl_customshader 0` as the A/B switch (§1, §9). Avoid `timedemo` (error dialog) and minimizing the
   window (renders at 160x120). (certain pieces, untested as a whole)
6. **Per-eye resolution comes only from SteamVR** (`GetRecommendedRenderTargetSize`,
   `gl_openvr.cpp:1132`, `:1224-1236`); no engine cvar scales it. Pixel-shader savings scale with that
   size. (certain call; likely no other knob)
7. **Default `gl_pipeline_depth 0` makes the CPU wait for the GPU every frame (`glFinish`)**
   (`gl_framebuffer.cpp:303-309`). Setting it to 2 or 3 is an engine cvar, not an engine change, and lets
   CPU and GPU overlap; with OpenVR pacing by `WaitGetPoses` the real gain is unknown: test it. (certain
   code; benefit unsure)
8. **Models:** MD3 interpolates on the GPU from static buffers (cheap); IQM computes bones on the CPU per
   draw, so twice per frame in VR. No model LOD or model-off cvar in the GL renderer; only
   `gl_sprite_distance_cull` (2000) drops far things. (certain)
9. **Dynamic lights off really costs nothing** (`d_main.cpp:408-415`, `dthinker.cpp:113-135`). (certain)
10. **Opaque walls/flats are drawn roughly front to back with no depth pre-pass**, and FIELD programs
    always contain `discard`, which on NVIDIA delays depth writes. Opaque overdraw is moderate; the
    `layout(early_fragment_tests) in;` idea is only safe for never-discarding textures and needs a test.
    (likely)
