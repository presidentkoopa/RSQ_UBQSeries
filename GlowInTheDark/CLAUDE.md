# RSQ Glow In The Dark: THIS FOLDER IS NOT THE SOURCE

`pk3/RSQ_GlowInTheDark.pk3` is built from **`lab/fx_lab/experimental/gitd_experimental/`**
(`tools/build_all.py`, its `SOURCE` map). This `GlowInTheDark/` folder is the older build: editing it changes nothing
that ships. Read, change and build Glow In The Dark in `lab/fx_lab/experimental/gitd_experimental/`.

The two differ: the shipping one has the neon lines, room glow and sprite colours (`zscript/rsqne/`), variety
(`zscript/rsqgd/variety.zs`) and the weather's daylight in DarkDoomZ (`zscript/rsqgd/ddz.zs`); this one has
`fakelight.zs` and older menus.
