# Note for whoever builds the lighting pack next: Gore Light (2026-12-23)

The owner's yes of 2026-12-22 23:27 ("build it and show me ... there's got to be a trick around this ... some of our
blood like RSQ droplets glows in the dark") and his 2026-12-23 07:28 "why is this not done". Written by the rewrite
session, code only, NOT BUILT, NOT LAUNCHED.

What changed in `TextureLights/`:
- `tools/field/field.glsl`: one placeholder, `@GORE@`, on the `@FULLSKIP@` line of SetupMaterial. Empty for every
  program but the new one, so `field_thing.fp` and `field_skin.fp` come out byte for byte as in the shipped
  RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3 of 2557a22ce (checked with cmp).
- `tools/field/build_field.py`: writes `shaders/rstl/field_gore.fp` = the thing program plus the short way (the comment
  there says what it takes and leaves out).
- `tools/field/gore_rule.py` (new) and `tools/field/build_things.py`: a sprite in a gore folder of a mod gets
  `field_gore.fp`. Run on the owner's own packs: 2,871 of 22,348 sprites; with the gore lines put back to the thing
  program the list equals the shipped one but for 12 skins of his newer BD22 VR Reloaded.
- `zscript/rstl/field.zs` HeaderPaint: the numbers' x19 green = Gore Light is Simple. `CVARINFO.txt`
  `nosave bool rstl_gore_simple = true`; `MENUDEF.txt` row "Gore Light" (Simple / Full) above Soft Room Light.
- `shaders/rstl/*.fp` and `filter/doom/GLDEFS.rstlmods` in the folder are the tools' fresh output (the committed copies
  were older than the shipped pack).

What it means for you:
- `refresh_pack.py` will stop ("run the whole build"): a .glsl and two build_ tools changed. The whole build
  (`build_all.sh`) is the way; the owner's mods are needed for the lists.
- The gore program has never been compiled by the engine. Launch the pack once before it goes to the owner: a shader
  that does not compile stops the game at start.
- To show him (his "show me"): the same fight frozen, Gore Light Simple and Full, a lit room, a dark room with the
  flashlight, a room under Darkness.
- The IWADs' own blood (GLDEFS.rstlthing) is still on the thing program: Brutal Doom replaces it.
