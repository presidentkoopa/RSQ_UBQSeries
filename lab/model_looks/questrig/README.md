# Run on the real QuestZDoom 17.3 (RSQ QuestRig, 2026-12-08)

`tools/rig` (QuestZDoom 17.3, version-locked by `tools/rig/PINS`, Linux, its **OpenGL ES** renderer, Mesa software GPU).

- **All 15 material shaders compile and draw.** The engine compiled every custom shader at startup with no error
  (a failing one would have stopped the game), and `summon RSQT_Row1`..`4` shows them on guns and spheres:
  `qzd_shaders_proof.png` (zoomed), `qzd_shaders_rows.png` (full frames).
- **The demo mod's outline shells draw too** (black toon line, gold additive line, crystal hull), seen when its
  scene 1 ran in the same arena.
- **Defaults on a fresh QuestZDoom 17.3 config:** `gl_customshader` true, `vid_preferbackend` 0, `gl_lights` false.
- **Still to check on a Quest headset:** the Quest's own GPU driver compiles shaders itself and can still refuse one
  that Mesa accepts. One launch with `RS_ModelLooksShaders.pk3` and `summon RSLookGallery` settles it.

Rerun (from `tools/rig/bin`):

```
QZ_RES=480 QZ_DUMP_EVERY=70 QZ_DUMP_DIR=/tmp/shots EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 \
  ./qz -iwad freedoom2.wad -file <riglab/RS_ModelLooksDemo.pk3> <shaders/RS_ModelLooksShaders.pk3> <questrig/rsqt_rows.pk3> \
  -nosound -warp 1 +rs_demo 99 "+wait 80; screenblocks 12; summon RSQT_Row1; wait 350; quit"
```

## Hands-free tour (for the headset)

`rsqt_tour.pk3` (source in `tour_src/`) moves through 13 stops by itself, every `rsqt_secs` seconds (30 by default), and prints what you are looking at: the 15 shaders four at a time, the shader demos, then the demo mod's scenes. Proven on the QuestRig (every stop builds, it loops). `MODEL_LOOKS_QZD_VR_test.bat` launches it on the owner's QuestZDoom 17.3 in VR.
