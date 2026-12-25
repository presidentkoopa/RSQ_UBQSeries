<p align="center"><img src="../design/readme_art/mods/texturelights_title.gif" alt="RSQ Texture Lights"></p>

# RSQ Texture Lights

Every lamp drawn on a wall, floor or ceiling now lights the room. Its light lies on the floor in its own color, and walls and door frames throw shadows.

Shoot a lamp and it goes out for the rest of the map. It works with the game's dynamic lights off, so it is made for a Quest.

**[Download RSQ_TextureLights.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_TextureLights.pk3)**. It needs no other mod.

**The newest Texture Lights is inside the [experimental Glow In The Dark](../lab/fx_lab/experimental/gitd_field/README.md)**, for PC VR. This download is the older one that stands alone. The deep dive below also covers things only the newer builds have, such as daylight through windows and Global Style.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/texturelights/contents.gif" alt="Contents" height="44">

1. [How to play](#how-to-play)
2. [Keys](#keys)
3. [Options](#options)
4. [How it works](#how-it-works)
5. [What it costs (the rig, 2026-12-16)](#what-it-costs-the-rig-2026-12-16)
6. [Limits](#limits)
7. [Tools](#tools)
8. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/texturelights/how-to-play.gif" alt="How to play" height="44">

| Do this | What happens | Needs |
|---|---|---|
| Stand in a dark room with a window or a doorway onto open sky, with RSQ Environment's weather | Daylight spills in across the floor in the sky's color (cool by day, gold at dusk, faint blue at night), shadowed by the walls; the sun lands on the floor in the window's shape, long and slanted when it is low; a lightning flash outside lights it a moment; when the hour turns or a storm rolls in it is painted again, nearest first. A door opening lets it in. Experimental | Light Through Windows: On (default); RSQ Environment, Weather on |
| Pick a Global Style on the page of Glow In The Dark, Environment or Texture Lights | All three change together. Arcade: sunny days with light through the windows, neon at dusk, black rooms and lit lamps at night, new glow colors every morning. Neon: strong glow that changes color every few minutes, under dusk and night skies. Blackout: pitch black, lit only by lamps, windows and neon lines. Daylight: long days, soft glow, bright windows. Change any setting a Global Style sets and it reads Custom; Save My Style keeps yours as My Style. Your Glow In The Dark profile is never changed by a Global Style. Experimental | Global Style: Standard (default) |
| Press Go to a Window (Test and Debug) | You are taken inside the next big window or doorway to the open sky, looking out at it | |
| Walk into a dark room with lamps in it | The lamps themselves are bright: their own pixels ignore the room's darkness | |
| Look at the floor near a lamp | Its light lies on the floor in its color, wide and soft under a high lamp, tight under a low one. A wall, a pillar or a door frame in the way leaves a shadow | Light On Floors: On (default) |
| Turn on the game's Dynamic Lights | The lamps nearest you also cast real light, from a pool of 16 | Dynamic Lights: On (default) |
| Shoot a lamp | It goes out for the rest of the map: sparks, a break, a dark mark | Shoot Out Lamps: On (default) |
| Throw a switch | The switch's lamp is read again from its new texture | |

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/texturelights/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/texturelights/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Texture Lights

| Option | Default | What it does |
|---|---|---|
| Global Style |  | One choice sets the whole look at once: color, darkness, neon, Wireframe World, smoke, sky and weather. Doom Arcade is the default. Change any setting afterwards and this row reads Custom; nothing is lost. All of the color profiles are still there: pick any of them under any style. |
| Light From |  | Takes only the light of a style: darkness, smoke and glow. Everything else stays as it is, so the light of one style can go with the lines of another. Mixed: the light matches no style. |
| Neon Lines From |  | Takes only the lines of a style: neon, Wireframe World, grid and Music Pulse. Mixed: the lines match no style. |
| Sky And Weather From |  | Takes only the sky and weather of a style: time of day, weather, sky color, stars, haze and wet ground. Mixed: they match no style. |
| Random Style |  | Switches to another style, picked at random. |
| Save My Style 1 |  | Saves your current settings as My Style 1. Pick My Style 1 in Global Style to get them back. |
| Save My Style 2 |  | Saves your current settings as My Style 2. |
| Save My Style 3 |  | Saves your current settings as My Style 3. |
| Print This Style |  | Writes your current settings as one line to the console and the log file. Send that line and a name, and it can be built in as a style for everyone. |
| Texture Lights | On | Every lamp drawn on a wall, floor or ceiling texture gives light. Off removes them all. |
| Light On Floors | On | Lamps light the floor under and in front of them, and walls and pillars shadow it. It needs no dynamic lights. |
| Dynamic Lights | Off | Real dynamic lights on the lamps nearest you. Only while the game's own Dynamic Lights option is on. |
| Light Through Windows | On | Experimental. With RSQ Environment's weather, daylight spills in at every window and doorway to the open sky, and the sun lands on the floor in the window's shape. |
| Moving Lights | 4 (0 to 4) | Experimental. Rockets, plasma, fireballs and their blasts light the room as they fly, with the game's dynamic lights off. 0: none. |
| Gun Flash Light | On | Experimental. Every shot lights the room for a moment from the muzzle, either hand. Needs Moving Lights above 0. |
| Explosion Light | On | Experimental. Explosions, barrels and grenades light the room: white-hot, then orange. Needs Moving Lights above 0. |
| Explosion Rings | On | Experimental. A ring of light runs out from an explosion across the floor, the walls and the monsters. |
| Gore Light | Simple | Experimental. Simple: blood and gore keep the room's light, the lamps' light as the floor under them has it, your flashlight, flares, shots and blasts, and Darkness. They skip a pool's glow, soft room light and the sky's light. Full: lit like every other sprite. Simple is less work in a big fight. |
| Soft Room Light | 1 (0 to 1) | Experimental. A bright spot in a dark room (the light under a fixture, a lit alcove) gets a soft edge in place of a hard one, on the floor, the walls and the ceiling. 0: off. |
| Room Light Reach | 96 (32 to 256) | Experimental. How far a bright spot's light runs past its edge, in map units. |
| Lamp Color In Room Light | 0.6 (0 to 1) | Experimental. How much of its lamps' color a bright spot's light takes: red lamps over it, red light under them. 0: plain light. |
| Lit Pixel Glow | 1 (0 to 2) | Experimental. A texture's lit pixels throw a soft glow on the texture around them. 0: off. |
| Glow In The Dark Wall Bands | 1 (0 to 1) | Experimental. How much of Glow In The Dark's wide color band on the walls is shown. 0: no band at all; its neon lines and the darkness stay. |
| Floor And Ceiling Glow | 1 (0 to 2) | Experimental. Glow In The Dark's color runs on from the foot of a wall across the floor, and from its top across the ceiling. 0: walls only, as before. |
| Living Sky | 1 (0 to 1) | With RSQ Environment's weather: lightning lights up the clouds in the same instant it lights the rooms, any sky takes the color of the hour, and stars come out in a dark sky. 0: the sky as drawn. |
| Lightning Is Light | On | With RSQ Environment: a lightning strike is a real light where it hits. It comes in through the windows and doors that face it, and walls throw shadows in it. |
| Wet Ground | 1 (0 to 1) | With RSQ Environment: rain leaves the open ground dark and shining with puddles that mirror the sky, your lights and the lightning; and every liquid under open sky answers what falls on it (rings in rain, a hiss on lava, ash afloat, a film of dust). 0: off. |
| Haze In The Air | 1 (0 to 1) | With RSQ Environment: dust, ash and mist hang in the air and thicken with distance, so near things stay clear and far walls fade into the weather's color. 0: the old flat veil over the whole picture. |
| Pixel Relief | 1 (0 to 2) | No new art. Every texture's own pixels are treated as little raised blocks, and your light shades their rims by where it really is: sweep the flashlight over a brick wall and each brick catches light on one side and goes dark on the other, in hard Doom pixels. Only your own light does this (flashlight, flares, gunfire, blasts), and it costs nothing where none is. |
| Light Shafts | On | When smoke hangs in a room and the sun stands outside a window, the smoke shows the beam coming in, cut to the window's own shape. Needs RSQ Environment's weather giving a sun. |
| Dust In Sunbeams | 0.35 (0 to 1) | How much a sunbeam shows in clear air, as dust does it. At 0 a beam only shows where smoke hangs. Needs Light Shafts on. |
| See By Sound | Off | Every shot sends a ring of pale light out through the room, through walls, as sound goes. In a black style it shows you the room and the monsters in it for a moment. The style Echo is built on it. |
| Bullet Marks | On | With RSQ Ballistics loaded: its bullet holes, metal scars and soot are drawn on walls, floors and ceilings together with all of this light. Without it, nothing changes. |
| Smoke In The Air | 1 (0 to 1) | Shots and blasts leave smoke where they happened. It hangs for half a minute, fogs what is behind it, and takes the light: a flashlight's beam shows in it and a flare makes it glow. 0: off. |
| Sky Colors | Natural | Recolors your sky, every animated frame, with no new sky files. The sky's own picture always shows. Tinted: it leans to your two colors. Two-Tone: its own shapes in your two colors. Each Global Style picks its own. |
| Sky Color Strength | 1 (0 to 1) | How much of the recoloring shows over the natural sky. |
| Sky Color, Low | 300 (0 to 360) | The color low in the sky and in the dark of the clouds, as a place on the color wheel: 0 red, 60 yellow, 120 green, 180 cyan, 240 blue, 300 magenta, 360 white. |
| Sky Color, High | 185 (0 to 360) | The color high in the sky and in the light of the clouds. |
| Stars | 1 (0 to 1) | How many stars a dark sky shows. 0: none. |
| Texture Packs' Lights | On | With D3TX, OTEX for Classic Doom or Heretex loaded: their lamps light the rooms through the field, from the pack's own table, and the dynamic lights those packs make are switched off. |
| Lamps That Are Things | On | Tech lamps, candelabras, torches and burning barrels light the room round them, with no dynamic light. Brutal Doom's own versions count too. |
| Shadows (Experimental) | 0 (0 to 1) | High-end and experimental, not recommended: the most expensive part of the lighting, and in a big fight it can cost you the headset's full frame rate. Walls, ledges and shut doors stop the light of your flashlight, flares, rockets and explosions, so they cast real shadows. How dark a shadow is. 0: off. |
| Things Cast Shadows | On | Part of Shadows, so high-end and experimental too. Monsters, barrels, pillars and you block light: a monster's shadow runs up the wall behind it in the flashlight, a flare, a shot's flash or lightning. Does nothing while Shadows is 0. |
| Liquid Light | 1 (0 to 2) | Experimental. Nukage, lava, blood, water and lit floors throw their color on the floor, the walls and the monsters around them, and the light swims. 0: off. |
| Flashlight And Flares | On | Experimental. RSQ Flash and Flare's flashlight and flares light the walls, floors, ceilings and monsters themselves, with the game's dynamic lights off: a real cone of light from the flashlight, a wavering glow around each flare. Off: they make dynamic lights, as before. |
| Flashlight Brightness | 1 (0 to 2) | Experimental. How bright the flashlight's beam is. |
| Flashlight Bounce | 0.5 (0 to 1) | Experimental. The spot where the beam lands throws some of its light back on the room around it, as a lit wall does in the dark. 0: the beam alone. |
| Flare Brightness | 1 (0 to 2) | Experimental. How bright a flare's light is. |
| Smooth Flashlight | On | Experimental. The beam and the flares' light are placed again every frame, so they stay on your hand between the game's 35 steps a second. Off: they move 35 times a second. |
| Darkness | 0 (0 to 1) | Experimental. Takes the room's own light away, pixel by pixel. 1: pure black wherever no lamp, window, liquid, neon line or lit pixel gives light. 0: off. Glow In The Dark's darkness works room by room; this goes all the way to black and leaves every pool of light where it is. |
| Darkness Distance | 0 (0 to 2048) | Experimental. The room's light fades to black with distance from you: full near you, gone this far away, in map units. Lamps, neon lines and screens still show beyond it. 0: off. |
| Dark Corners | 0 (0 to 1) | Experimental. Shades the corners: the room's light dims where a floor or a ceiling meets a wall, and along the foot and the top of a wall. 0: off. |
| Darkness On Monsters | 1 (0 to 1) | Experimental. How much of the darkness monsters and items take. 1: as dark as the room around them. 0: they keep the room's light and stand out. Fireballs, plasma, lamps and your own hands and gun are never darkened. |
| Darkness Under The Sky | 0 (0 to 1) | Experimental. How much of the darkness the open air takes: yards, streets and everything else under the sky. 0: outdoors keeps the light the weather gives it. 1: as dark as indoors. |
| Shoot Out Lamps | On | A shot on a lamp puts it out for the rest of the map. |
| Brightness | 1 (0.25 to 2) | How bright the lamps are. |
| Test and Debug | (page) | The range, how much lit floor and wall and how many dynamic lights show at once, the window light's brightness and a way to find a window, and the debug log. |
| Frame Rate Test | (button) | Measures what each lighting feature costs on your machine. Stand somewhere busy and press it: for about a minute it switches each feature off in turn, writes the frame rate of each to the console and the log, and puts everything back. |
| Reset All | (button) |  |

<details><summary>RSQ Texture Lights: Test And Debug (6 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| Range | 1100 (400 to 2000) | Lamps farther than this from every player are not shown. |
| Paint Speed | 300 (40 to 1000) | How much light is painted in a tic. Lower is lighter on the Quest; light then takes longer to appear. |
| Dynamic Lights At Once | 16 (0 to 64) | The most dynamic lights at once, given to the lamps nearest you. |
| Window Brightness | 1 (0.25 to 2) | Experimental. How bright the sky's light through windows is, the spill and the sun's patches. |
| Go to a Window | (button) | Experimental. Takes you inside the next window to the open sky, then the doorways, looking out, to see its light on the floor. |
| Debug Log | Off | Prints how many lamps the map has and how long finding them took, then what is shown every 10 seconds. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="how-it-works"></a><img src="../design/readme_art/heads/texturelights/how-it-works.gif" alt="How it works" height="44">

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
- **The light is worked out for the floor** (`zscript/rstl/sheets.zs`), in sheets 512 units a side, 32 x 32 texels each: every floor texel
  takes light from the lamps that reach it, and a line traced from the lamp leaves it dark where a wall is in the way. `field.zs` paints
  the sheets near you into one picture that every wall, floor, ceiling and thing reads in its own shader.
- **With RSQ Glow In The Dark** (`zscript/rstl/service.zs`): its Texture Lights Mode row turns its colored bands off so
  the lamps light the rooms, or gives each room the color of its own lamps (asked from this mod by name). With GITD's
  Liquids Glow on, a liquid floor (lava, nukage, slime) is left to GITD, which already lights it: no double glow.
- **What changes is worked out again**: a lamp that is shot out, a switch that is thrown, the Brightness slider.

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="what-it-costs-the-rig-2026-12-16"></a><img src="../design/readme_art/heads/texturelights/what-it-costs-the-rig-2026-12-16.gif" alt="What it costs (the rig, 2026-12-16)">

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

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/texturelights/limits.gif" alt="Limits" height="44">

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

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="tools"></a><img src="../design/readme_art/heads/texturelights/tools.gif" alt="Tools" height="44">

- `tools/gen_lights.py <iwad>`: writes `RSTLDEFS.txt`, the brightmaps, `GLDEFS.rstl` and `tools/lights_preview.png`.
  `tools/wadtex.py` reads the IWAD.
- `tools/rigtest/`: the test room, the timed copy of the original, and the probes: one shoots lamps, one darkens a
  map, one stands the player in front of a lamp (`look.sh` takes the picture).
- `build.sh`: packs `RSQ_TextureLights.pk3`.

<p align="center"><img src="../design/readme_art/mods/texturelights_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/texturelights/credits.gif" alt="Credits" height="44">

- **Marisa Kirisame:** Texture Lights, and the idea of lamps read from a table of texture pixels.
- **Josh771:** Droplets, whose rebuild found the way to paint a canvas in VR that the light uses.
- **presidentkoopa:** the series and the engine survey.
- **QuestZDoom** (Emawind and Team Beef): the engine.

Written from the code and the rig runs of 2026-12-16.
