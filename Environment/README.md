<p align="center"><img src="../design/readme_art/mods/environment_title.gif" alt="RSQ Environment"></p>

# RSQ Environment

The world, heard and weathered. Walls, floors and ceilings sound like what they are, and doors sound like what they are
made of. Rooms, liquids, skies and decorations hum, drip and burn, with a dark bed now and then. Rain, snow, blood rain, ash or
hail falls wherever the sky is open, and a heavy storm strikes lightning. Three parts, each with its own switch, built from five community mods that the
series used to load separately (FancyWorld v2, Universal Ambience, Ambient Decorations, Cosmo Ambience Script and
Universal Rain and Snow v3) and rebuilt to cost next to nothing on a Quest. Doom II's 30th-anniversary palette comes with
it as an optional colour grade.

<a name="how-to-play"></a>
## How to play

Nothing to press: it plays around you. Every row is a switch or a slider on the mod's page.

| Do this | What happens | Needs |
|---|---|---|
| Walk past a computer wall, a waterfall, a lava fall, a fire wall or a slime drip | Its sound plays from the wall: computers hum and chatter, falls rush, fire roars. Walls with the same sound close together sound as one | World: On (default) |
| Walk over or beside water, nukage, slime, lava or blood | Its flow or bubbling plays from the liquid; inside a big pool it plays round you | World: On (default) |
| Stand near lava, nukage or slime | Bubbles pop on its surface near you, in pixel art | World: On (default); Liquid Pops (default 6 a second) |
| Open a door | It sounds like what it is made of: wood, stone or heavy metal, read from its texture | World: On (default) |
| Walk through rooms | Each room hums, drips, burns or howls by its floor and ceiling: halls echo, caves drip, hell floors churn, skies blow | Ambience: On (default) |
| Walk past a torch, a burning barrel, a tech column, an evil eye, a heart column or a hanging body | It crackles, buzzes, drones, beats or screams. Brutal Doom 22's and its voxel pack's versions are found as their vanilla originals | Ambience: On (default) |
| Play for a minute or two | Now and then a dark ambient bed rises and falls, at a random volume | Ambience: On (default); Dark Beds (default 1.0) |
| Stand under an open sky with Weather set | Rain, Snow, Blood Rain, Ash or Hail falls round you in pixel art, most of it ahead of where you look. Rain leans and drifts the way its streaks lean and splashes where it lands near you; hail breaks into a sparkle; one ash flake in twelve is a burning ember. The rain or the wind loops quietly, quieter under a roof | Weather: Rain, Snow, Blood Rain, Ash or Hail (default Off) |
| Stand in a room that RSQ Glow In The Dark colours, under open sky | The rain and its splashes take half the room's glow colour: cyan rain in a cyan room, magenta in a magenta one | RSQ Glow In The Dark |
| Stand outside in a Heavy storm (rain, blood rain or hail) | Every 15 to 30 seconds lightning strikes the open ground ahead: the engine's own lightning lights every sky sector, a pixel bolt stands where it hits for half a second, both hands rumble, harder the nearer it is, and the thunder follows by its distance. With RSQ Glow In The Dark the struck room flares and a wave rolls out from the bolt | Weather; Intensity: Heavy; Lightning Flash: On (default); the rumble needs QuestZDoom's haptics on (vr_quake_haptic_level above 0) |
| Type `netevent RSEnvStrike` in the console with weather on | A strike now | |
| Turn on the 30th Anniversary Palette | The whole view is graded to Doom II's 30th-anniversary palette, as strongly as Palette Strength says | 30th Anniversary Palette: On (default Off) |
| Go into slow motion | The world's sounds drop in pitch and the pops thin out | RSQ SlowMo |
| Fight a Boss | The world's sounds duck under the fight | RSQ Miniboss |

## Keys

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

## Options

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Environment

| Option | Default | What it does |
|---|---|---|
| **World** | | |
| World | On | Walls, floors and ceilings sound like what they are: computers hum, lava bubbles, water runs, doors sound like their material. |
| 30th Anniversary Palette | Off | Doom II's 30th-anniversary palette over the whole view. Costs a little on Quest while it is on. |
| **Ambience** | | |
| Ambience | On | Rooms, liquids, skies and decorations hum, drip and burn, with a dark bed now and then. |
| Ambience Volume | 1 (0 to 1) | How loud the room sounds are. |
| **Weather** | | |
| Weather | Off | Rain, snow, blood rain, ash or hail wherever the sky is open over you. |
| Intensity | Medium | How hard it comes down. Heavy rain, blood rain or hail brings thunder and lightning. |
| Test and Debug | (page) | The palette's strength, liquid pops, the dark beds, the weather's amount and volumes, and the debug log. |
| Reset All | (button) | Puts every RSQ Environment setting back to its default. Asks first. |

<details><summary>RSQ Environment: Test And Debug (10 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **World** | | |
| Palette Strength | 0.75 (0.1 to 1) | How strongly the 30th-anniversary palette colours the view. |
| Liquid Pops | 6 (0 to 16) | Bubbles a second popping on lava, nukage and slime near you; 0 for none. |
| **Ambience** | | |
| Dark Beds | 1 (0 to 1) | How loud the dark beds are that play now and then. |
| Ambient Voices | 6 (0 to 16) | How many room sounds play at once round each player. More is richer and costs more sound channels. |
| **Weather** | | |
| Amount | 1 (0 to 2) | How many drops fall; 1 is the designed amount. |
| Rain Volume | 1 (0 to 1) | How loud the rain is. |
| Wind Volume | 1 (0 to 1) | How loud the blizzard's wind is. |
| Thunder Volume | 1 (0 to 1) | How loud the thunder is. |
| Lightning Flash | On | The flash of lightning in a heavy storm. |
| **Debug** | | |
| Debug Log | Off | Prints each map's World sound count and how long it took to build. |

</details>
<!-- /GEN:options -->

## Works with

| Mod | What happens |
|---|---|
| RSQ SlowMo | World asks its service ("scale") every 8 tics: the voices pitch down and the pops thin with the world's speed. |
| RSQ Miniboss | World asks its service ("bossfight"): the voices duck while a Boss fight is on. |
| RSQ Glow In The Dark | Weather reads each sector's glow colour (the engine's own, as RSQ Grenade's Neon Crescent does) and tints the rain with it; a lightning strike asks its service for "event.flare" on the struck room and "event.wave" from the bolt. |
| RSQ Melee | Can ask RSQ Environment's service which sound a door makes ("door.sound", intArg the door's sector), for its door lift. Not asked yet. |
| Brutal Doom 22, its voxel pack, XMVE | Their decorations are mapped back to the vanilla ones they replace, so they sound as Doom's would. |
| The five mods it rebuilds | Do not load them with it: each part does what its old mod did, and the old ones would play everything twice. |

Inside the mod, the parts do not double up: with World on, Ambience leaves the liquids to World; with Weather on, it leaves
the sky to Weather.

## Limits

- Weather falls where the sky is open over you; maps whose sky is seen through a visual line portal get weather on this side only.
- Weather's drops are engine particles: they share the engine's particle pool with everything else and are the first to be dropped when it is full, so Brutal Doom's and RSQ Optimization's effects always win.
- Coloured fog is not used: QuestZDoom's lite shader drops fog colour.
- The 30th Anniversary Palette is a full-screen pass per eye while it is on.
- Ambience sounds on decorations placed in the map; a decoration spawned later in the map (by a script) is not heard.
- The door sounds are placeholders (Doom's own door sounds at other pitches) until their own recordings go in.

## What it costs

From the five code reads of 2026-12-16 (docs/REVIEWS.md) and the rig (QuestZDoom 17.3 for Linux, Freedoom 2):

| | Before (five mods) | RSQ Environment |
|---|---|---|
| World: map start | 194 to 681 ms (a fixed 507 x 507 grid scan, 504 text lookups a line) | 1 to 5 ms |
| World: sound actors | one per textured line and per 128-unit liquid cell: median about 310 a map, 1,903 on MAP20 | 8 pooled voices |
| Ambience: sound actors | one per matching room, no cap: median 59 a map, up to 462 | 6 pooled voices a player |
| Ambience: work per spawned actor | a 38-row check on every actor spawned, gore included | none |
| Weather: drops | an actor and a line trace a tic for every drop: 510 alive in heavy rain, 750 in heavy snow | engine particles worked out once when they spawn; no traces |
| Weather: event handlers set off per drop | about 18 | none |
| Audio | 23.9 MB of ambience, 2.6 MB of weather | 1.9 MB and 0.67 MB (mono OGG), every sound loaded once a session |
| The palette pack | stopped QuestZDoom on the first 3D frame (its shader is not valid on QuestZDoom's renderer) | fixed; off by default, no cost while off |

Bugs fixed on the way: FancyWorld's bloodfalls were silent (wrong file names); Ambient Decorations matched no decoration
under Brutal Doom 22 and changed every actor's Species; Universal Ambience's room size test was wrong for a quarter of its
rooms; 18 of Cosmo's 40 sounds named files that did not exist, and its script changed every player's tid.

## Credits

- **FancyWorld v2**: its author (credits.txt in v2: Gutawer and PhantomBeta for ZScript help); sounds from id Software,
  Nintendo, Epic Games, Valve, Bungie, Bethesda, Volition and Remedy/Rockstar, as v2's credits list them.
- **Universal Ambience** and **Ambient Decorations**: their author; their sounds as shipped (many named from Valve's games).
- **Cosmo Ambience Script**: its author; its dark beds.
- **Universal Rain and Snow v3**: its author (its LICENSE and credits.txt); its rain, wind and thunder sounds.
- **The weather's art**: Pokemon Mystery Dungeon: Red Rescue Team (Chunsoft / Nintendo, GBA): the rain, the splash, the hail
  and its sparkle, the blizzard's flakes and the embers, from the owner's rips, recoloured to Doom's palette. The three
  lightning bolts are drawn from a lightning GIF the owner supplied (its maker is not recorded).
- **The Doom II 30th Anniversary palette shader**: Plasma Donor (DoomWorld), "free to use"; its LUT rebuilt at 33 steps.
- Rebuilt for the RSQ series by presidentkoopa's direction; the code is ZScript written for the series.
