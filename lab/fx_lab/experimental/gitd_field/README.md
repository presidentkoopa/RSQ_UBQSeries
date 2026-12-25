<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_title.gif" alt="RSQ Glow In The Dark"></p>

# RSQ Glow In The Dark: Field (experimental, PC VR)

**Everything that should light the room, does.** Rockets light the walls as they fly past. Every shot flashes, every blast sends a ring of light across the floor, and lightning comes in through the windows. Lamps, lava and glowing pools throw their color on whatever is near them. It all works with the game's dynamic lights **off**.

It is Glow In The Dark with a new light engine built in. Turn on **Wireframe World** and the map goes black until something lights it: your flashlight, your gunfire, or the red ring that runs out from every kill. The neon beats with the music. Ten Global Styles change the whole look with one row.

**[Download RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3)**. **For PC VR, not for a Quest on its own.** Load it **instead of** RSQ_GlowInTheDark and RSQ_TextureLights, never beside them: both are inside. If you use a texture pack, load that last.

Experimental. It takes longer to load than the normal one, and most of its newest parts have been checked on the test rig, not in a headset. Part of [DOOM ARCADE VR](../../../../README.md). The normal one is [here](../gitd_experimental/README.md).

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="contents"></a><img src="../../../../design/readme_art/heads/glowinthedark/contents.gif" alt="Contents" height="44">

1. [Goes well with](#goes-well-with)
2. [What lights the room](#what-lights-the-room)
3. [Neon and Wireframe World](#neon-and-wireframe-world)
4. [The music](#the-music)
5. [Air, weather and ground](#air-weather-and-ground)
6. [Global Styles](#global-styles)
7. [Darkness](#darkness)
8. [Shadows](#shadows)
9. [How it works](#how-it-works)
10. [What it costs](#what-it-costs)
11. [For other mods](#for-other-mods)
12. [Limits](#limits)
13. [Tested and not tested](#tested-and-not-tested)
14. [Credits](#credits)

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

# The deep dive

Written from the code in the pk3, 2026-12-24.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="goes-well-with"></a><img src="../../../../design/readme_art/heads/glowinthedark/goes-well-with.gif" alt="Goes well with" height="44">

| Mod | What it adds here |
|---|---|
| [RSQ Environment](../../../../Environment/README.md) | The sun, the moon, daylight through windows, lightning, rain, snow, haze and the Deimos tear. Without it there is no weather to light the rooms |
| [RSQ FnF](../../../../FlashFlare/README.md) | Its flashlight and flares light walls, floors and monsters, pixel by pixel |
| [RSQ Monsters](../../../../Monsters/README.md) | A room's neon takes the color of the strongest monster alive in it |
| `RSQ_TierLights_BDXM_FIELD_EXPERIMENTAL`, `RSQ_TierLights_Babel_FIELD_EXPERIMENTAL` | Lets the painted tier monsters take the light. Load the one that goes with your tier packs |
| [RSQ Ballistics](../../../../Ballistics/README.md) | Its bullet holes, scars, dust and rubble are drawn in the lit world |
| RSQ Grenade | Its explosions are found by name and light the room |

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="what-lights-the-room"></a><img src="../../../../design/readme_art/heads/glowinthedark/what-lights-the-room.gif" alt="What lights the room" height="44">

| Light | What it does | Setting (default) |
|---|---|---|
| Lamps | Lamps drawn on walls, floors and ceilings light what is near them, with the walls' shadows worked in | Light On Floors: On |
| Lamps that are things | Tech lamps, candelabras, torches and burning barrels count as lamps, found by name | Lamps That Are Things: On |
| Rockets and plasma | Up to four moving lights at once. Only things you can see glowing count | Moving Lights: 4 |
| Your shots | Three tics of warm light at the muzzle, from whichever hand fired | Gun Flash Light: On |
| Explosions | White-hot, then orange, for 14 tics, with a ring of light that runs 640 units | Explosion Light, Explosion Rings: On |
| Kills | A blood-red ring from every monster that dies | Kill Ping: On |
| Level-ups | Glow In The Dark's wave becomes a ring of light in the room's color | with Explosion Rings |
| Liquids | Nukage, lava, blood and water throw their color on the floor and up the walls. On walls it moves like light off water | Liquid Light: 1 |
| Bright rooms | A bright patch of floor gets a soft edge instead of a knife edge, and takes its lamp's color. A door lets it through as it opens | Soft Room Light: 1 |
| Lit pixels | The lit parts of a texture glow softly round themselves | Lit Pixel Glow: 1 |
| The sky | Daylight fills a room as its door opens. The sun's patch moves with the clock | Light Through Windows: On |
| Lightning | A strike lights the rooms from where it hit | Lightning Is Light: On |

The room's glow also runs on across its floor and ceiling. The engine's own sector glow stops at the foot of the wall.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="neon-and-wireframe-world"></a><img src="../../../../design/readme_art/heads/glowinthedark/neon-and-wireframe-world.gif" alt="Neon and Wireframe World">

Options > Radiant Silvergun Options > RSQ Glow In The Dark > Neon.

- **Neon lines** run along walls, up every corner, along ledges, sills and steps, and round the edges of floors and ceilings. Each kind has its own slider, and each line lights the surface beside it.
- **Wireframe World** (off by default) turns walls, floors and ceilings black. Light brings the real walls back where it lands. Doors, lifts, switches and exits stay drawn so you can find your way. A secret stays secret.
- **Wireframe Shows** picks what stays: Lamps And Light, Lines Only, or Lamps Only.
- **Neon Frames** outline locked doors in their key's color, and switches in pale cyan.
- **Kill streaks** heat the grid up. Each kill adds a fifth, and it drains in about seven seconds. Get hit and the color floods back, reddened, for a moment.
- **Blend Room Colors** fades two rooms' colors into each other where they meet.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="the-music"></a><img src="../../../../design/readme_art/heads/glowinthedark/the-music.gif" alt="The music" height="44">

A mod cannot hear the music, but Doom's music is a score. This reads the notes of the song that is playing (MUS or MIDI), picks out the kicks and snares, and dims the neon between beats. If a song has no drum kit, every note counts, the low ones most.

A recording (OGG, MP3) has no notes to read. For those a beat track can be worked out beforehand; 351 of them are in the pack, 350 for one music mix and one for a song in RSQ Controls. Any other recording leaves the neon steady. **Music Pulse Offset** moves the pulse if it runs ahead or behind.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="air-weather-and-ground"></a><img src="../../../../design/readme_art/heads/glowinthedark/air-weather-and-ground.gif" alt="Air, weather and ground">

- **Smoke** hangs where shots and blasts happened, up to six clouds. It drifts up, thins over about half a minute, fogs what is behind it and shows your flashlight's beam.
- **Light shafts** stand in the room where the sun comes in at a window. **Dust In Sunbeams** sets how much shows in clean air.
- **Wet ground:** in rain, floors under open sky darken, shine and ripple. Snow settles, in drifts at the foot of steps first.
- **Haze** thickens with distance in the weather's color.
- **The Living Sky** takes the lightning, the hour's color, stars, a sun and a moon.
- **The Deimos tear:** while the sky is torn, deep red light beats in through every window.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="global-styles"></a><img src="../../../../design/readme_art/heads/glowinthedark/global-styles.gif" alt="Global Styles" height="44">

One row changes color, light, neon, sky and weather together. **Light From**, **Neon Lines From** and **Sky And Weather From** take only that part of a style, so you can mix them. There are three slots for your own.

| Style | What you get |
|---|---|
| Doom Arcade | The default: color, light and neon, with Wireframe World off |
| Wireframe | A black world, neon lines and grid, and whatever your light lands on |
| Lines Only | Black, with only the lines and the liquids |
| Lamps Only | Black, no neon: just the lamps, doors and your own light |
| Liquid And Wire | Lines Only with stronger liquids and a green sky |
| Echo | Black, and every shot sends out a ring that shows the room for a moment |
| Noir | Dark, weak color, dark corners, no neon |
| Classic Glow | Glow In The Dark the way it was: no neon, no smoke |
| Storm Night | A storm, at night, always |
| Hell Ember | Hell's weather and sky, on any map |

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="darkness"></a><img src="../../../../design/readme_art/heads/glowinthedark/darkness.gif" alt="Darkness" height="44">

DarkDoomZ dims whole rooms. The **Darkness** slider works per pixel: it takes away only the room's own light, so at 1 a spot that nothing lights is true black while lamps, neon and your flashlight stay as they were. **Darkness Distance**, **Dark Corners**, **Darkness On Monsters** and **Darkness Under The Sky** shape it. All of it is off by default.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="shadows"></a><img src="../../../../design/readme_art/heads/glowinthedark/shadows.gif" alt="Shadows" height="44">

Off by default, and not recommended: it is the most expensive part. It lets walls, ledges and shut doors block the flashlight, flares, blasts, shots and lightning. With it on, the eight nearest monsters, barrels, pillars and players cast shadows too. **Things Cast Shadows** does nothing while **Shadows** is at 0. The edges are as coarse as the light map, 16 units.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="how-it-works"></a><img src="../../../../design/readme_art/heads/glowinthedark/how-it-works.gif" alt="How it works" height="44">

**The idea.** Laying light over a floor as a see-through picture only makes a gray film. Light has to multiply the surface's own picture, and only that surface's shader can do that. So the script works the light out and paints it into small canvases laid over the map, and every wall, floor, ceiling, sprite and gun reads its own spot. The result goes where a brightmap goes, and the engine does the multiplying. There are no engine changes.

- **The light map:** 256 x 256 texels of 16 units each, wrapped round the map every 4,096 units. No shader needs to be told where the map begins. Light fades out past 1,536 units.
- **The numbers:** a second canvas holds numbers instead of a picture: moving lights, rings, door positions, each room's glow colors, the weather, the switches in the menu. They are painted only when they change. That is how a rocket lights a room: a few texels a tic, and each pixel does the rest.
- **Doors:** light is traced as if every door were open, and remembers which door it passed. When a door moves, one number changes and nothing is worked out again. This covers the first 255 doors.
- **Neon lines:** at 16 units a texel a 1.4-unit line could not be placed. So each texel stores the distance and direction to its nearest edges, to a quarter of a unit, and the edges' heights.
- **Eight textures** is all a material may have of its own here, so the canvases share space. No canvas is wider than 512, because the engine paints one only as far as the game's window is wide.
- **Other mods' textures and monsters** need a line each to join in. About 22,700 sprite and skin lines are in the pack, for Brutal Doom, XMVE, Legion of Bones, LegenDoom and others.
- **Two world shaders:** one for walls, floors, ceilings and screens, one for liquids.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="what-it-costs"></a><img src="../../../../design/readme_art/heads/glowinthedark/what-it-costs.gif" alt="What it costs" height="44">

- **Loading.** Joining the shaders cut one full load from 135 to 83 seconds.
- **Frames.** On an RTX 3080 Ti, a frozen fight took about 9.6 to 9.8 ms a frame. Shadows add about 2.5 ms at headset size.
- **Gore Light: Simple** (the default) gives blood and gore a cheaper path through the light.
- **Frame Rate Test**, at the foot of the Texture Lights page, runs a test of about a minute on your own machine.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="for-other-mods"></a><img src="../../../../design/readme_art/heads/glowinthedark/for-other-mods.gif" alt="For other mods" height="44">

Ask `RSTL_Service` by name. Without this pack the answer is simply missing.

| Request | What it does |
|---|---|
| `torch.ready` | 1 when beams and flares are shown here, so you make no light of your own |
| `torch.beam`, `torch.beam.off` | A flashlight: place, direction, angles, reach, color. Up to 2 show |
| `torch.flare`, `torch.flare.off` | A light that follows an actor. Up to 8 show |
| `wave` | A ring of light |
| `smoke` | Smoke in the air |
| `light` | Lights a place for 1 to 70 tics: where, what color, how far |
| `lamp.shot` | Tells it a shot landed here: a lamp within 14 units goes out |
| `sector.colour` | Answers with a room's lamp color |
| `power.out`, `power.on` | The lights go out from a place, spreading 22 units a tic, and come back. Nothing in the series does this by itself |

The full terms are in the header comments of `torch.zs`, `service.zs` and `director.zs`. Source: [`TextureLights/`](../../../../TextureLights/). Build notes and history: [`FIELD_HANDOFF.md`](../../../../TextureLights/FIELD_HANDOFF.md).

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="limits"></a><img src="../../../../design/readme_art/heads/glowinthedark/limits.gif" alt="Limits" height="44">

- Slopes get no floor or ceiling glow.
- Neon can still miss: two corners inside one 16-unit square share a slot, and an edge under 16 units long may have no line.
- Lamps' light is worked out with doors as they stand, so a lamp in the next room does not follow the door. The sky's light and bright rooms do.
- A room that turns bright in the middle of a map gets its soft edge only when the rooms are found again.
- With Shadows off, a flashlight, flare or blast near a thin wall lights the far side too.
- Textures from a mod or map the pack does not know stay unlit by all this.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="tested-and-not-tested"></a><img src="../../../../design/readme_art/heads/glowinthedark/tested-and-not-tested.gif" alt="Tested and not tested">

- **Seen by its owner on his PC:** the early builds on a flat screen, and later ones in a headset, where he found the gray models and the broken neon seams that were then fixed.
- **Seen on the test rig:** lamps, liquids, bright rooms, doors, floor glow, corners and ledges, Wireframe World, kill rings, smoke, snow drifts, the tear, styles, saving and loading.
- **Never heard:** whether the music pulse sits on the beat.
- **Not seen:** the sun's patch creeping across a floor in play, ash on the ground, and a real map made with OTEX.
- **Never run yet:** the newest part, black ceilings for maps that ask for them, as [RSQ Arcade Systems](../../../../ArcadeSystems/README.md) does. It was checked against the normal Glow In The Dark's code, not in the engine.
- **Not measured:** a Quest. The owner made this build for PC VR only.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="credits"></a><img src="../../../../design/readme_art/heads/glowinthedark/credits.gif" alt="Credits" height="44">

Glow In The Dark, Texture Lights and this light engine: PresidentKoopa, with all coding by agentic Claude. The lamps are rebuilt from **Texture Lights** by Marisa Kirisame. **DarkDoomZ** is by Sterling Parker (Caligari87). **More Lights** is by Jakie. The wireframe grid and the kill ring come from PresidentKoopa's older engine work. Everyone else is on the [Glow In The Dark page](../gitd_experimental/README.md#credits) and the [Texture Lights page](../../../../TextureLights/README.md#credits) in the repo.
