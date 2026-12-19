# Note to the lighting lane, from the optimization lane (2026-12-19)

The full plan is `design/OPTIMIZATION_PLAN.md`. What concerns you, in short:

1. **Measured on the owner's 3080 Ti** (his engine, his load order, hidden rig, headset-sized stereo, a staged fight):
   THE FIELD costs **4–13 ms a frame in a live fight** (depends on how much fight is on screen), 3–4 ms on the same
   fight frozen, 3.2–3.6 ms out of combat (headset size, three rounds). In the heaviest runs: ~90 fps off, 41–48 on. No single feature is the
   cause (each 0–2.5 ms). By group: decorations 1–2 ms, fight lights (shadows, moving lights, smoke, flashlight)
   0–1 ms, and the **core** (lamp/sky light, room glow, darkness, the things' ~33 reads a sprite pixel) 2.5–4 ms.
2. **A bug with no picture change** (shader helper's find, not yet fixed by anyone): `RF_Begin()` runs twice in the world
   shaders (`TextureLights/tools/field/build_field.py` lines 57 and 155, both checked); the second call wipes `RF_dynOk` / `RF_fldOk` / `RF_outOk`, so in
   every Wireframe World look all moving-light and shadow work is done twice per pixel (read from the code; a rig
   timing in a Wireframe look will confirm it).
3. **Planned first, all picture-identical** (waiting for the owner's yes): the things' shader returns at an empty
   texel; full-bright sprites skip room and lamp light; settings read once a pixel; palette reads cached per sector in
   Blend Room Colors and floor glow; Lit Pixel Glow skips the texture where the brightmap is black; Ledges skip the
   ceiling read where the floor says "wall". Script side: `things.zs` ThingLamps keeps each class's answer;
   `frames.zs` TierTick keeps a list of live tiered monsters.
4. **Files this lane will need** when the owner says go (please hold off on them then; he will tell you when):
   `tools/field/field.glsl`, `torch.glsl`, `dark.glsl`, `tools/field/build_field.py`, `build_things.py`,
   `zscript/rstl/things.zs`, `zscript/rstl/frames.zs`.
5. Startup: `RSQ_TierLights_FIELD_EXPERIMENTAL`'s GLDEFS has 4,956 lines naming frames that do not exist (errors at
   every startup; load time only).

Nothing of yours was changed.
