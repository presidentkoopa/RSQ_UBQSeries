<p align="center"><img src="../design/readme_art/mods/texturelights_title.gif" alt="RSQ Texture Lights"></p>

# RSQ Texture Lights

Texture Lights (Marisa Kirisame), rebuilt for stock QuestZDoom 17.3. Every lamp drawn on a wall, floor or ceiling
texture glows in the dark and throws light on the floor and the wall round it, with shadows, and it does so with the
game's dynamic lights off, which is how a Quest ships.

<p align="center"><img src="tools/painted_light.png" alt="An exit sign's red light on the floor of a dark room, cut by the door frame"></p>

Doom II MAP01 with the room's light turned down: the exit sign and the door's lamps glow, and the sign's light falls
through the doorway onto the floor. No dynamic light is on.

<a name="how-to-play"></a>
## How to play

| Do this | What happens | Needs |
|---|---|---|
| Stand in a dark room with a window or a doorway onto open sky, with RSQ Environment's weather | Daylight spills in across the floor in the sky's color (cool by day, gold at dusk, faint blue at night), shadowed by the walls; the sun lands on the floor in the window's shape, long and slanted when it is low; a lightning flash outside lights it a moment; when the hour turns or a storm rolls in it is painted again, nearest first. A door opening lets it in. Experimental | Light Through Windows: On (default); RSQ Environment, Weather on |
| Pick a Global Style on the page of Glow In The Dark, Environment or Texture Lights | All three change together. Arcade: sunny days with light through the windows, neon at dusk, black rooms and lit lamps at night, new glow colors every morning. Neon: strong glow that changes color every few minutes, under dusk and night skies. Blackout: pitch black, lit only by lamps, windows and neon lines. Daylight: long days, soft glow, bright windows. Change any setting a Global Style sets and it reads Custom; Save My Style keeps yours as My Style. Your Glow In The Dark profile is never changed by a Global Style. Experimental | Global Style: Standard (default) |
| Press Go to a Window (Test and Debug) | You are taken inside the next big window or doorway to the open sky, looking out at it | |
| Walk into a dark room with lamps in it | The lamps themselves are bright: their own pixels ignore the room's darkness | |
| Look at the floor near a lamp | Its light lies on the floor in its color, wide and soft under a high lamp, tight under a low one. A wall, a pillar or a door frame in the way leaves a shadow | Light On Floors: On (default) |
| Look at the wall round a lamp | A glow in the lamp's color | Light On Walls: On (default) |
| Turn on the game's Dynamic Lights | The lamps nearest you also cast real light, from a pool of 16 | Dynamic Lights: On (default) |
| Shoot a lamp | It goes out for the rest of the map: sparks, a break, a dark mark | Shoot Out Lamps: On (default) |
| Throw a switch | The switch's lamp is read again from its new texture | |

## Renders (the rig, Doom II, rooms darkened to show the light)

| | |
|---|---|
| <img src="tools/renders/lamps_glow_in_the_dark.png" width="400"> | **Lamps glow in the dark.** The test room at light 80 with the painted light switched off: only the lamps' own pixels are bright. |
| <img src="tools/renders/on_and_off.png" width="400"> | **Painted light on (left) and off (right)**, MAP01's exit door. On: the door glows and the sign's red light runs down the floor. |
| <img src="tools/renders/map05_exit_sign.png" width="400"> | **MAP05**: an exit sign's red on the floor of a dark hall, lamps glowing above it. |
| <img src="tools/renders/floor_below_a_ledge.png" width="400"> | **A lamp over a ledge** lights the lower floor too (MAP01, the first room). |
| <img src="tools/renders/test_room_filling_in.png" width="400"> | **The 130-lamp test room.** Left: the light arriving a sheet at a time. Right: all of it, with the lite shader on. |
| <img src="tools/renders/gitd_modes.png" width="400"> | **With RSQ Glow In The Dark**, MAP01's first room: GITD as it is (left), its Texture Lights Mode at Lamps Light The Rooms (middle) and at Lamp Colors (right). |
| <img src="tools/renders/before_save_and_after_load.png" width="400"> | **Before a save (left) and after a load (right)**: the same light comes back. |

## Keys

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

## Options

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Texture Lights

| Option | Default | What it does |
|---|---|---|
| Global Style |  | Changes Glow In The Dark, Environment and Texture Lights at once. Arcade: sunny days with light through the windows, neon at dusk, black rooms and lit lamps at night. Neon: strong glow that changes color every few minutes, under dusk and night skies. Blackout: pitch black, lit only by lamps, windows and neon lines. Daylight: long days, soft glow, bright windows. Standard: the defaults. Change any setting and this shows Custom. |
| Save My Style |  | Saves your current settings as My Style. Pick My Style in Global Style to get them back. |
| Texture Lights | On | Every lamp drawn on a wall, floor or ceiling texture gives light. Off removes them all. |
| Light On Floors | On | Lamps light the floor under and in front of them, and walls and pillars shadow it. It needs no dynamic lights. |
| Light On Walls | On | A lamp's glow on the wall round it. It needs no dynamic lights. |
| Dynamic Lights | On | Real dynamic lights on the lamps nearest you. Only while the game's own Dynamic Lights option is on. |
| Light Through Windows | On | Experimental. With RSQ Environment's weather, daylight spills in at every window and doorway to the open sky, and the sun lands on the floor in the window's shape. |
| Shoot Out Lamps | On | A shot on a lamp puts it out for the rest of the map. |
| Brightness | 1 (0.25 to 2) | How bright the lamps are. |
| Test and Debug | (page) | The range, how much lit floor and wall and how many dynamic lights show at once, the window light's brightness and a way to find a window, and the debug log. |
| Reset All | (button) | Puts every RSQ Texture Lights setting back to its default. Asks first. |

<details><summary>RSQ Texture Lights: Test And Debug (7 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| Range | 1100 (400 to 2000) | Lamps farther than this from every player are not shown. |
| Lit Stretches At Once | 24 (4 to 40) | The most stretches of lit floor and wall shown at once, nearest first. Each is one draw per eye, however many lamps light it. |
| Paint Speed | 300 (40 to 1000) | How much light is painted in a tic. Lower is lighter on the Quest; light then takes longer to appear. |
| Dynamic Lights At Once | 16 (0 to 64) | The most dynamic lights at once, given to the lamps nearest you. |
| Window Brightness | 1 (0.25 to 2) | Experimental. How bright the sky's light through windows is, the spill and the sun's patches. |
| Go to a Window | (button) | Experimental. Takes you inside the next window to the open sky, then the doorways, looking out, to see its light on the floor. |
| Debug Log | Off | Prints how many lamps the map has and how long finding them took, then what is shown every 10 seconds. |

</details>
<!-- /GEN:options -->

## How it works

- **The table is read from the pictures.** Marisa's table covered E1M1, and the "Extreme" copy gives 241 textures the
  same made-up lamp at pixel 1,16. `tools/gen_lights.py` reads the IWAD's own textures, groups the bright pixels that
  stand out, and writes `RSTLDEFS.txt`: 112 Doom II textures, 178 lamps, each with its own place, color and reach
  (`tools/lights_preview.png` shows them). Any pk3 can add an `RSTLDEFS` of its own.
- **Lamps are found by arithmetic.** The original tested every pixel of every wall and every map unit of every
  sector's bounding box while the map loaded. This one computes the first repeat of the lamp's pixel along a wall and
  steps by the texture's width, 300 lines a tic after the map starts.
- **A lamp is a row of numbers.** Nothing is spawned for a lamp. One of 16 pooled dynamic lights goes to the lamps
  nearest you when the game draws them.
- **A lamp glows in the dark.** `tools/gen_lights.py` also writes a brightmap for every lamp texture: the lamp's own
  pixels in white (`brightmaps/rstl/`, `GLDEFS.rstl`). The engine draws those pixels at full brightness whatever the
  room's light is. It costs one more texture read in a shader the wall already runs.
- **The light is painted onto the room** (`zscript/rstl/sheets.zs`, `paint.zs`). The floor and the walls are cut into
  sheets 512 units a side. Each sheet a lamp reaches has a picture of the light on it, 32 x 32 texels: every floor texel
  sums the lamps that reach it, and a line is traced from the lamp to the texel, so a wall or a pillar in the way
  leaves it dark. A lamp over a ledge lights the floor below the ledge too. The picture is worked out once, a slice a
  tic, and painted into a canvas with RSQ Droplets' scissored fills (a canvas is drawn wrong in VR; a clip rectangle is
  not). The 24 sheets nearest you are each ONE flat model, drawn additive, whose shader blends the texels into soft
  light. However many lamps light a stretch of floor, it is one quad to draw.
- **With RSQ Glow In The Dark** (`zscript/rstl/service.zs`): its Texture Lights Mode row turns its colored bands off so
  the lamps light the rooms, or gives each room the color of its own lamps (asked from this mod by name). With GITD's
  Liquids Glow on, a liquid floor (lava, nukage, slime) is left to GITD, which already lights it: no double glow.
- **What changes is worked out again**: a lamp that is shot out, a switch that is thrown, the Brightness slider.

## What it costs (the rig, 2026-12-16)

| Map | Original: work in the load | Original: light actors | Rebuild: work, spread over tics | Rebuild: lamps |
|---|---|---|---|---|
| Doom II MAP01 | 82 ms | 118 | 0.4 ms over 4 tics | 32 |
| Doom II MAP15 | 125 ms | 252 | 1.2 ms over 18 tics | 37 |
| Maps of Chaos MAP01 | 195 ms | 378 | 0.9 ms over 8 tics | 104 |
| Maps of Chaos MAP15 | 135 ms | 268 | 1.4 ms over 21 tics | 38 |
| The Way id Did (Doom II) MAP13 | 355 ms | 682 | 1.4 ms over 15 tics | 85 |

The original's light actors do nothing while the game's dynamic lights are off. The rebuild's lamps are rows of
numbers, not actors; at most 24 lit sheets (one actor each, running no script) and 16 lights exist at once. The two tables differ, so the counts are not the
same lamps: the original's are its placeholder table's, the rebuild's are the lamps in the pictures, thinned where
they repeat closer than their reach.

The painted light, same rig: Doom II MAP01 has 45 sheets; the 35 near the start are worked out in the first few
seconds (5,341 traces, 725 runs of light to paint), at 0.19 ms a tic while that goes on and 0.04 ms a tic after.
MAP15 and MAP29 run at 0.03 to 0.05 ms a tic. A save, a new map and a load bring the same light back.

## Limits

- The light is added to what is there, so it brightens a surface but does not light it the way a real light does: a
  monster walking through a pool of light is not lit by it. Dynamic Lights does that, for the 16 nearest lamps.
- Painted light falls on floors, and on a lamp's own wall. Ceilings, other walls and sloped floors get none.
- A lit floor on a lift shows no light while the lift is away from where it started.
- A room full of lamps (the test room has 130) takes some seconds to work out; its light arrives a sheet at a time.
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

- `tools/gen_lights.py <iwad>`: writes `RSTLDEFS.txt`, the brightmaps, `GLDEFS.rstl` and `tools/lights_preview.png`.
  `tools/wadtex.py` reads the IWAD.
- `tools/gen_data.py`: writes the sheets' canvases, skins, materials and models (run after changing the sheet count).
- `tools/rigtest/`: the test room, the timed copy of the original, and the probes: one shoots lamps, one darkens a
  map, one stands the player in front of a lamp (`look.sh` takes the picture).
- `build.sh`: packs `RSQ_TextureLights.pk3`.

## Credits

- **Marisa Kirisame:** Texture Lights, and the idea of lamps read from a table of texture pixels.
- **Josh771:** Droplets, whose rebuild found the way to paint a canvas in VR that the light uses.
- **presidentkoopa:** the series and the engine survey.
- **QuestZDoom** (Emawind and Team Beef): the engine.

---
Written from the code and the rig runs of 2026-12-16.
