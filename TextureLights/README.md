<p align="center"><img src="../design/readme_art/mods/texturelights_title.gif" alt="RSQ Texture Lights"></p>

# RSQ Texture Lights

Texture Lights (Marisa Kirisame), rebuilt for stock QuestZDoom 17.3. Every lamp drawn on a wall, floor or ceiling
texture gives light, and it shows with the game's dynamic lights off, which is how a Quest ships.

Proved on the series' Linux rig (real QZD 17.3, VR code path, no JIT). Not yet seen in a headset.

<a name="how-to-play"></a>
## How to play

| Do this | What happens | Needs |
|---|---|---|
| Walk into a room with lamps on its walls | Each lamp near you has a glow in its own colour, dimmer where the room's light is low | Glows: On (default) |
| Stand under a lit ceiling | A soft pool of light lies on the floor under every few panels | Light Pools: On (default) |
| Turn on the game's Dynamic Lights | The lamps nearest you also cast real light, from a pool of 16 | Dynamic Lights: On (default) |
| Shoot a lamp | It goes out for the rest of the map: sparks, a break, a dark mark | Shoot Out Lamps: On (default) |
| Throw a switch | The switch's lamp is read again from its new texture | |

## Keys

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

## Options

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Texture Lights

| Option | Default | What it does |
|---|---|---|
| Texture Lights | On | Every lamp drawn on a wall, floor or ceiling texture gives light. Off removes them all. |
| Glows | On | A glow on each lamp near you. It needs no dynamic lights, so it shows on a stock Quest. |
| Light Pools | On | A ceiling lamp lights a soft pool on the floor under it. |
| Dynamic Lights | On | Real dynamic lights on the lamps nearest you. Only while the game's own Dynamic Lights option is on. |
| Shoot Out Lamps | On | A shot on a lamp puts it out for the rest of the map. |
| Brightness | 1 (0.25 to 2) | How bright the lamps are. |
| Test and Debug | (page) | The range, how many glows and dynamic lights show at once, and the debug log. |
| Reset All | (button) | Puts every RSQ Texture Lights setting back to its default. Asks first. |

<details><summary>RSQ Texture Lights: Test And Debug (4 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| Range | 1100 (400 to 2000) | Lamps farther than this from every player are not shown. |
| Glows At Once | 96 (16 to 400) | The most glows and pools shown at once. Each is one draw per eye. |
| Dynamic Lights At Once | 16 (0 to 64) | The most dynamic lights at once, given to the lamps nearest you. |
| Debug Log | Off | Prints how many lamps the map has and how long finding them took, then what is shown every 10 seconds. |

</details>
<!-- /GEN:options -->

## How it works

- **The table is read from the pictures.** Marisa's table covered E1M1, and the "Extreme" copy gives 241 textures the
  same made-up lamp at pixel 1,16. `tools/gen_lights.py` reads the IWAD's own textures, groups the bright pixels that
  stand out, and writes `RSTLDEFS.txt`: 112 Doom II textures, 178 lamps, each with its own place, colour and reach
  (`tools/lights_preview.png` shows them). Any pk3 can add an `RSTLDEFS` of its own.
- **Lamps are found by arithmetic.** The original tested every pixel of every wall and every map unit of every
  sector's bounding box while the map loaded. This one computes the first repeat of the lamp's pixel along a wall and
  steps by the texture's width, 300 lines a tic after the map starts.
- **A lamp is a row of numbers.** Only lamps near a player become anything: a shaded sprite for the glow, and one of
  16 pooled dynamic lights when the game draws them. When more lamps are in range than may be shown, the range draws in
  so the nearest ones get the glows.

## What it costs (the rig, 2026-12-16)

| Map | Original: work in the load | Original: light actors | Rebuild: work, spread over tics | Rebuild: lamps |
|---|---|---|---|---|
| Doom II MAP01 | 82 ms | 118 | 0.4 ms over 4 tics | 32 |
| Doom II MAP15 | 125 ms | 252 | 1.2 ms over 18 tics | 37 |
| Maps of Chaos MAP01 | 195 ms | 378 | 0.9 ms over 8 tics | 104 |
| Maps of Chaos MAP15 | 135 ms | 268 | 1.4 ms over 21 tics | 38 |
| The Way id Did (Doom II) MAP13 | 355 ms | 682 | 1.4 ms over 15 tics | 85 |

The original's light actors do nothing while the game's dynamic lights are off. The rebuild's lamps are rows of
numbers, not actors; at most 96 glows and 16 lights exist at once. The two tables differ, so the counts are not the
same lamps: the original's are its placeholder table's, the rebuild's are the lamps in the pictures, thinned where
they repeat closer than their reach.

## Limits

- Seen on the rig only.
- The table is Doom II's. Run `tools/gen_lights.py` on another IWAD or texture pack for its lamps.
- Texture alignment: one-sided walls with default pegging and a plain ceiling were checked by eye on a test room.
  Upper and lower parts, unpegged walls and scaled or offset flats are written but were not looked at. Rotated flats
  are ignored.
- Shoot Out Lamps: the break itself was tested by calling it, and the hitscan event was seen to arrive. An aimed shot
  from a posed hand was not run.
- A thrown switch re-reading its lamp was not run.
- Spotlights are gone (the lite shader turns them into point lights), and 3D floors are still not handled.
- The second file in the upload, `lights2.wad` (353 GLDEFS light definitions for sprites, 98 of them duplicate names),
  is untouched.

## Tools

- `tools/gen_lights.py <iwad>`: writes `RSTLDEFS.txt` and `tools/lights_preview.png`. `tools/wadtex.py` reads the IWAD.
- `tools/rigtest/`: the test room, the timed copy of the original, the probe that shoots lamps.
- `build.sh`: packs `RSQ_TextureLights.pk3`.

## Credits

- **Marisa Kirisame:** Texture Lights, and the idea of lamps read from a table of texture pixels.
- **presidentkoopa:** the series and the engine survey.
- **QuestZDoom** (Emawind and Team Beef): the engine.

---
Written from the code and the rig runs of 2026-12-16.
