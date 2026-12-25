<p align="center"><img src="../design/readme_art/mods/environment_title.gif" alt="RSQ Environment"></p>

# RSQ Environment

Doom's maps, with sound and weather. Doors sound like what they are made of, computers hum, caves drip, and a big hall echoes.

Under open sky there is real weather, and it depends on where you are: meteors over Phobos, dust storms on Mars, rain and snow on Earth, ash and fire in Hell. Each map gets its own kind of day and its own time, from dawn to night.

**[Download RSQ_Environment.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Environment.pk3)**. It needs no other mod.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/environment/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [How to play](#how-to-play)
3. [Keys](#keys)
4. [Options](#options)
5. [Works with](#works-with)
6. [Limits](#limits)
7. [What it costs](#what-it-costs)
8. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/environment/overview.gif" alt="Overview" height="44">

The world, heard and weathered. Walls, floors and ceilings sound like what they are, and doors sound like what they are
made of. Rooms, liquids, skies and decorations hum, drip and burn. Under open sky the weather is a PLACE: Phobos' meteors
over an airless moon, Deimos' sky tearing open onto Hell, Mars' dust storms, dust devils and CO2 frost, Earth's rain,
snow and thunder, Hell's ash, fire whirls and hellfire. Every map gets its own kind of day (nice, overcast, snow, a storm
or a bad day) at its own time (dawn, day, dusk or night), with animated skies and the light of the hour; the storm comes
and goes in fronts and follows your fight. Three parts, each with its own switch, built from seven community mods that the
series used to load separately (FancyWorld v2, Universal Ambience, Ambient Decorations, Universal Rain and Snow v3,
MTO Liquids, OpenWindows and LiveReverb). Doom II's 30th-anniversary palette comes with it as an optional color grade.
Two more small ones are built in since 2026-12-22: Subtlelights (smaller, softer lights on Doom's own shots, torches, lamps
and pickups) and Bloom Boost (bright things glow more).

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/environment/how-to-play.gif" alt="How to play" height="44">

Nothing to press: it plays around you. Every row is a switch or a slider on the mod's page.

| Do this | What happens | Needs |
|---|---|---|
| Walk past a computer wall, a waterfall, a lava fall, a fire wall or a slime drip | Its sound plays from the wall: computers hum and chatter, falls rush, fire roars. Walls with the same sound close together sound as one | World: On (default) |
| Walk over or beside water, nukage, slime, lava or blood | Its flow or bubbling plays from the liquid; inside a big pool it plays round you | World: On (default) |
| Stand near lava, nukage or slime | Bubbles pop on its surface near you, in pixel art | World: On (default); Liquid Pops (default 6 a second) |
| Drop something into water, nukage, blood, slime or lava, or walk or jump in | MTO Liquids' splash, in the liquid's color, with its sound | Liquid Splashes: On (default) |
| Walk or shoot through a window with nothing in it | You climb through where Doom had an invisible wall. Monsters it kept out stay out. Openings under 40 units high stay shut | Open Windows: On (default) |
| Open a door | It sounds like what it is made of: wood, stone or heavy metal, read from its texture | World: On (default) |
| Walk through rooms | Each room hums, drips, burns or howls by its floor and ceiling: halls echo, caves drip, hell floors churn, skies blow | Ambience: On (default) |
| Walk from a small room into a hall, a cave or the open | Every sound echoes as that room would, by its size, its height and what its walls are made of. With RSQ SlowMo's Reverb When Down on (its default), only while you are DOWN | Room Echo: On (default), and Sound Engine Reverb: On (the engine's own switch; restart the game after changing it) |
| Walk past a torch, a burning barrel, a tech column, an evil eye, or a heart column | It crackles, buzzes, drones or beats. Brutal Doom 22's and its voxel pack's versions are found as their vanilla originals | Ambience: On (default) |
| Start a map with Weather on Auto (default) | The weather is the place the map is in: Doom's E1 Phobos, E2 Deimos, E3 Hell, E4 Earth; Doom II's hell sky Hell, its other skies Earth; a custom sky by its name; else Hell if the open floors burn, else Mars | Weather: Auto (default) |
| Start a map | A kind of day and a time are picked for it, and the sky, the light of the open rooms and the weather follow them. Your console says which: "Weather: Mars, a dust storm, dusk" when you press Random Day | Kind of Day: Random (default); Time of Day: Random (default) |
| Press Random Day | A new kind of day and time now; the sky, the light and the weather ease over in a few seconds | |
| Play on | The storm comes and goes in fronts: calm, building, a peak, clearing, each tens of seconds; the kind of day sets how far it goes (a nice day barely stirs, a bad day never calms) | |
| Play on with Time of Day on Next Each Map | Each map holds one time of day; the next map has the next one: dawn, day, dusk, night and round again | Time of Day: Next Each Map |
| Start a map with Time of Day on After Dark or Daytime | After Dark: each map is dusk or night. Daytime: each map is dawn or day | Time of Day: After Dark or Daytime |
| Pick a Global Style on the page of Glow In The Dark, Environment or Texture Lights | All three change together. Arcade: sunny days with light through the windows, neon at dusk, black rooms and lit lamps at night, new glow colors every morning. Neon: strong glow that changes color every few minutes, under dusk and night skies. Blackout: pitch black, lit only by lamps, windows and neon lines. Daylight: long days, soft glow, bright windows. Change any setting a Global Style sets and it reads Custom; Save My Style keeps yours as My Style. Your Glow In The Dark profile is never changed by a Global Style. Experimental | Global Style: Standard (default) |
| Stand outside on Phobos | Regolith hangs in wisps at your knees; meteors cross the black, all from one point. A strike is felt, not heard: the meteor comes down out of the sky, bursts on the ground with a dust shockwave, leaves its smoke trail hanging, and both hands thud with no thunder (no air) | Weather: Phobos (or Auto on E1) |
| Stand outside on Deimos | Phobos, with red meteors, and the sky TEARS: for half a second it is Hell's meteor storm, the light flashes red, ash rises off the ground and a heartbeat thuds | Weather: Deimos (or Auto on E2) |
| Stand outside on Mars | Iron-oxide dust blows past in wisps and far sheets with a rusty haze; dust devils wander the open ground and sometimes pass right over you (both hands shake, you hear where they are); dry lightning in the dust at the peak; on a frost day or a Mars night the CO2 snow falls and settles. Dusk is blue, as Mars' is | Weather: Mars (or Auto on a custom sky) |
| Stand outside on Earth | Rain slanting and splashing (and on your hands if you hold them out), hail at a storm's peak, a thunderstorm; on a snow day PMD's flakes fall and the open floors whiten | Weather: Earth (or Auto on Doom II's skies) |
| Stand outside in Hell | Ash flakes tumble with burning ones among them, embers rise off the ground, fire whirls roam, blood rain at the peak, crimson lightning, and HELLFIRE: a summoning circle burns into the ground and a fireball comes straight down on it; the ground burns after | Weather: Hell (or Auto on E3 and Doom II's hell sky) |
| Stand outside at dusk or night, or under a storm | The rooms under open sky are darker (night about half their light, dusk three quarters, a storm darker as it builds); rooms indoors keep their own. With RSQ Glow In The Dark loaded, its DarkDoomZ does the darkening (Daylight From the Weather) | Time of Day: Random or Next Each Map; RSQ Glow In The Dark (or none) |
| Stand in a dark room with a window or a doorway onto open sky, with RSQ Texture Lights | The sky's light spills in across the floor in its color, and the sun lands on the floor in the window's shape, slanting with the hour; a lightning flash outside lights it for a moment. Experimental | RSQ Texture Lights: Light Through Windows (default On) |
| Fight hard with RSQ Miniboss loaded | The fight's heat and the Boss meter pull the storm up; a Bossfight is its peak. When a hot fight ends, the storm breaks: four seconds of calm, then the front clears | Follows the Fight: On (default) |
| Play with Intensity on Unbelievable | The storm takes your side: lightning, meteors and hellfire strike the monsters outside ahead of you (your kills, as RSQ Score sees them), fire whirls burn them, a Bossfight turns the sky to Hell's meteor storm. The weather never hurts you | Intensity: Unbelievable |
| Go into slow motion (RSQ SlowMo) | Everything new falls at the world's speed: the rain hangs in the air round your head, meteors crawl, the bed drops in pitch | RSQ SlowMo |
| Stand in a room that RSQ Glow In The Dark colors, under open sky | The rain and its splashes take half the room's glow color; a strike flares the room it hits and rolls a wave from it | RSQ Glow In The Dark |
| Press Go Outside, then Lightning Now, Meteor Now, Hellfire Now, Whirl Now, Tear the Sky, or Dawn, Day, Dusk, Night (Test and Debug, Try It Now) | You are taken to the map's biggest open-sky area; that strike, whirl or tear happens ahead of you now; the day jumps to that time and eases over. Hold Storm Level (same page) shows a place's peak without waiting | |
| Turn on the 30th Anniversary Palette | The whole view is graded to Doom II's 30th-anniversary palette, as strongly as Palette Strength says | 30th Anniversary Palette: On (default Off) |
| Move a Bloom Boost slider off its default (Test and Debug) | Bright things glow more or less: the glow is taken from a picture with more or less contrast, the rest of the view stays as it was | Bloom Boost: On (default) and Engine Bloom: On |
| Look at a torch, a lamp, a key, a rocket or a plasma shot of Doom's own | Its light is smaller and fades with distance (Subtlelights). Things Brutal Doom and other mods replace keep those mods' lights | Always; it has no switch, as Subtlelights had none |
| Go into slow motion | The world's sounds drop in pitch and the pops thin out | RSQ SlowMo |
| Fight a Boss | The world's sounds duck under the fight | RSQ Miniboss |

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/environment/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/environment/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Environment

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
| **World** | | |
| World | On | Walls, floors and ceilings sound like what they are: computers hum, lava bubbles, water runs, doors sound like their material. |
| Liquid Splashes | On | Whatever falls into water, nukage, blood, slime or lava splashes. MObreck's MTO Liquids, with Heretic's splash. |
| Open Windows | On | Climb through windows and other openings with nothing in them. Monsters that were kept out stay out. Off shuts them again at once. |
| 30th Anniversary Palette | Off | Doom II's 30th-anniversary palette over the whole view. Costs a little on Quest while it is on. |
| Bloom Boost | On | Bright things glow more. The picture is changed only for the engine's Bloom to take its glow from, then put back, so the glow grows and the rest stays. Engine Bloom must be on. Set how much with the three Bloom Boost sliders in Test and Debug: at their defaults it changes nothing and costs nothing. Was the Bloom Boost mod. |
| Engine Bloom |  | The game engine's own glow round bright things. Bloom Boost works on this glow and does nothing while it is off. |
| **Ambience** | | |
| Ambience | On | Rooms, liquids, skies and decorations hum, drip and burn. |
| Ambience Volume | 1 (0 to 1) | How loud the room sounds are. |
| Room Echo | On | Every sound takes the echo of the room you stand in: halls ring, caves boom, wooden rooms are dry, outside there is hardly any. Sound Engine Reverb must be on to hear it. |
| Sound Engine Reverb |  | The game engine's own switch for all echo. Room Echo is silent while it is off. Restart the game after changing it. |
| **Weather** | | |
| Weather | Auto | The place's weather under open sky: Phobos' meteors, Deimos' tears, Mars' dust, Earth's storms, Hell's fire. Auto reads the map. |
| Kind of Day | Random | What kind of day it is: nice, overcast, snow or Mars frost, a storm, or a bad day. Random picks one each map. |
| Time of Day | Random | The map's own time, a random one each map, the next one each map (dawn, then day, dusk, night), only dusk and night, or only dawn and day. This is the time a map starts at; Day Length moves it on from there. |
| Day Length | 24 (0 to 120) | How many minutes a whole day and night take while you play. The sun moves across the sky, its light through the windows creeps across the floor, and dawn, day, dusk and night follow each other. 0: the time stands still for the whole map. |
| Random Day | (button) | A new kind of day and time now, easing in over a few seconds. |
| Intensity | Stormy | Mild keeps it gentle; Stormy runs the full fronts; Unbelievable sets the storm on the monsters and turns a Bossfight's sky to Hell. |
| Follows the Fight | On | With RSQ Miniboss: the fight's heat and the Boss meter build the storm, a Bossfight is its peak, and it breaks when a fight ends. |
| Weather Skies | On | Animated skies: the day's own sky and a storm's sky at its peak. Always puts the day's sky up even with the map's own time. |
| Test and Debug | (page) | The palette's strength, Bloom Boost's sliders, liquid pops, the ambient voices, the weather's amount, size, light and volumes, buttons to see each effect now, and the debug log. |
| Reset All | (button) | Puts every RSQ Environment setting back to its default. Asks first. |

<details><summary>RSQ Environment: Test And Debug (30 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **World** | | |
| Palette Strength | 0.75 (0.1 to 1) | How strongly the 30th-anniversary palette colors the view. |
| Bloom Boost Gamma | 1 (0.45 to 2.2) | Bloom Boost: how the picture's brightness curve is bent for the glow. 1 leaves it as it is. |
| Bloom Boost Contrast | 100 (50 to 200) | Bloom Boost: how much stronger bright things are made for the glow, in percent. 100 leaves them as they are; higher glows more. |
| Bloom Boost Brightness | 0 (-50 to 50) | Bloom Boost: lifts or lowers the whole picture for the glow. 0 leaves it as it is. |
| Engine Bloom Amount |  | How strong the game engine's own glow is. |
| Liquid Pops | 6 (0 to 16) | Bubbles a second popping on lava, nukage and slime near you; 0 for none. |
| **Ambience** | | |
| Ambient Voices | 6 (0 to 16) | How many room sounds play at once round each player. More is richer and costs more sound channels. |
| Low Health Muffle | On | At 25 health or less every sound is muffled, as if under water. |
| Invulnerable Echo | On | While you are invulnerable every sound swims. |
| **Weather** | | |
| Amount | 1 (0 to 3) | How much falls, blows and rises; 1 is the designed amount. |
| Weather Color | -1 (-1 to 360) | Recolors what falls: rain, snow, ash and dust take this color and keep their own light and dark. -1: as it falls. 0 red, 60 yellow, 120 green, 180 cyan, 240 blue, 300 magenta, 360 white. Each Global Style picks its own. |
| Weather Size | 1 (0.3 to 2) | Every drop, flake, wisp and ember drawn bigger or smaller; 1 is the designed size. |
| Light the Day | On | Open-sky rooms take the color of the time and the weather: night blue, golden dusk, Mars' blue dusk. Never the light level. |
| Snow Settles | On | On a snow day the open floors whiten as it settles; Mars' night frost too. It melts after. |
| Hold Storm Level | 0 (0 to 1) | 0 follows the weather; above 0 holds the storm at that level, to see a place's peak without waiting. |
| Rain Volume | 1 (0 to 1) | How loud the rain is. |
| Wind Volume | 1 (0 to 1) | How loud the wind, the dust, Hell's roar and the whirls are. |
| Thunder Volume | 1 (0 to 1) | How loud the thunder is, and a meteor's thud and hellfire's boom. |
| Lightning Flash | On | The flash of lightning, a meteor's and hellfire's light. |
| **Try It Now** | | |
| Go Outside | (button) | Takes you to the middle of the map's biggest open-sky area, to see the weather at once. |
| Lightning Now | (button) | Lightning strikes now, ahead of you, with its thunder. |
| Meteor Now | (button) | A meteor comes down now, ahead of you: the streak, the burst, the shockwave and its smoke trail. |
| Hellfire Now | (button) | Hellfire now: a summoning circle burns into the ground ahead and a fireball comes down on it. |
| Whirl Now | (button) | A dust devil spins up on open ground near you on Mars, a fire whirl in Hell. |
| Tear the Sky | (button) | The sky tears open onto Hell for a moment, as it does on Deimos. |
| Dawn | (button) | Jumps the day to dawn; the sky and the light ease over. |
| Day | (button) | Jumps the day to full day; the sky and the light ease over. |
| Dusk | (button) | Jumps the day to dusk; the sky and the light ease over. |
| Night | (button) | Jumps the day to night; the sky and the light ease over. |
| **Debug** | | |
| Debug Log | Off | Prints each map's World sound count and how long it took to build, and the weather's fronts, strikes and days. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/environment/works-with.gif" alt="Works with" height="44">

| Mod | What happens |
|---|---|
| RSQ SlowMo | World asks its service ("scale") every 8 tics: the voices pitch down and the pops thin with the world's speed. |
| RSQ SlowMo | Room Echo asks "echo.hold": Reverb When Down keeps the echo for when you are DOWN. |
| RSQ Miniboss | World asks its service ("bossfight"): the voices duck while a Boss fight is on. |
| RSQ Glow In The Dark | Weather reads each sector's glow color and tints the rain with it; a strike asks its service for "event.flare" on the struck room and "event.wave" from it. The day's light is the open rooms' light COLOR only: Glow In The Dark's light levels, fog density, glows, wall colors and sprite colors are never written. Glow In The Dark's DarkDoomZ asks Weather's "sky.light" and darkens the rooms under open sky by it (it stays the only writer of light levels); its Sky Tint takes "sky.color". Without Glow In The Dark, Weather darkens those rooms itself. |
| RSQ Texture Lights | Its window light asks Weather's service ("outside", "sky.color", "sun.color", "sun.yaw", "sun.pitch", "sun.strength", "spill.strength", "sky.key", "flash"). Experimental. |
| RSQ Miniboss | Weather asks its service for "director", "director.relax", "meter" and "bossfight" every 8 tics (Follows the Fight). |
| RSQ SlowMo | Weather asks "scale" every tic (everything new falls at the world's speed) and "down.any": while anyone is DOWN the day's light holds still, and both mods treat a color changed since they wrote it as the other's, so neither overwrites the other. |
| RSQ Melee | Can ask RSQ Environment's service which sound a door makes ("door.sound", intArg the door's sector), for its door lift. Not asked yet. |
| Brutal Doom 22, its voxel pack, XMVE | Their decorations are mapped back to the vanilla ones they replace, so they sound as Doom's would. |
| FancyWorld, Universal Ambience, Ambient Decorations, Universal Rain and Snow | Do not load them with it: each part does what its old mod did, and the old ones would play everything twice. |
| LiveReverb, MTO Liquids, OpenWindows | Not needed any more. Left in the load order before this pk3 they do no harm. A game saved with LiveReverb loads only while its pk3 is still there, so finish those saves first, then take the three out. |
| Subtlelights, Bloom Boost | Not needed any more. Left in the load order before this pk3 they do no harm: Bloom Boost's own pk3 then does its work from its own settings and the one built in here stands down. A game saved with Bloom Boost loaded loads only while its pk3 is still there, as with LiveReverb: finish those saves first, then take it out. If you had moved Bloom Boost's sliders, set them again on this mod's Test and Debug page. |

Inside the mod, the parts do not double up: with World on, Ambience leaves the liquids to World; with Weather on, it leaves
the sky to Weather.

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/environment/limits.gif" alt="Limits" height="44">

- Weather falls where the sky is open over you; maps whose sky is seen through a visual line portal get weather on this side only.
- Weather's particles are engine particles: they share the engine's particle pool with everything else and are the first to be dropped when it is full, so Brutal Doom's and RSQ Optimization's effects always win. Built for PCVR (owner 2026-12-17); a heavy storm on a Quest standalone may cost more than it should.
- Colored fog is not used (Glow In The Dark's DarkDoomZ owns fog density); the day's light is the open rooms' light color.
- The weather skies replace the map's sky while they are up (Weather Skies: Off keeps every map's own). A sky a map's
  script changes mid-map is the one given back only if it was the map's starting sky.
- Strikes look for open sky ahead; a small yard may get a flash with no bolt or meteor.
- The 30th Anniversary Palette is a full-screen pass per eye while it is on.
- Ambience sounds on decorations placed in the map; a decoration spawned later in the map (by a script) is not heard.
- The door sounds are placeholders (Doom's own door sounds at other pitches) until their own recordings go in.

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="what-it-costs"></a><img src="../design/readme_art/heads/environment/what-it-costs.gif" alt="What it costs" height="44">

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
rooms.

<p align="center"><img src="../design/readme_art/mods/environment_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/environment/credits.gif" alt="Credits" height="44">

- **FancyWorld v2**: its author (credits.txt in v2: Gutawer and PhantomBeta for ZScript help); sounds from id Software,
  Nintendo, Epic Games, Valve, Bungie, Bethesda, Volition and Remedy/Rockstar, as v2's credits list them.
- **Universal Ambience** and **Ambient Decorations**: their author; their sounds as shipped (many named from Valve's games).
- **Universal Rain and Snow v3**: its author (its LICENSE and credits.txt); its rain, wind and thunder sounds.
- **MTO Liquids** by MObreck, after Heretic's water terrain effects: the splashes, whole. Its sprites and sounds are
  Heretic's and Hexen's (Raven Software), its own files unchanged (`sprites/mto`, `sounds/mto`), and so are its floors, colors
  and timing (`TERRAIN.mto`, `zscript/rsenv/mto.zs`). The series added the on/off switch.
- **OpenWindows** and **LiveReverb**: their authors (neither pk3 names one; still to be credited). The ideas are theirs; the
  code here is new.
- **Subtlelights**: its author (the pk3 names none; still to be credited). Its light definitions are here whole and unchanged
  (`GLDEFS.rsenvsubtle`).
- **Bloom Boost**: its author (the pk3 names none; still to be credited). The two passes and their maths are Bloom Boost's
  (`shaders/rsenv/bloom_pre.fp`, `bloom_post.fp`); the series bound them to the settings and switches them off while they
  would change nothing (`zscript/rsenv/bloom.zs`).
- **The weather's art**: Pokemon Mystery Dungeon: Red Rescue Team (Chunsoft / Nintendo, GBA): the rain, the splash, the hail
  and its sparkle, the blizzard's flakes, and its Meteor event (the fireball coming down, the dust shockwave), from the
  owner's rips, recolored to Doom's palette. RPG Maker VX Ace's Exclusive Battle Animations "Meteor" (Enterbrain /
  Kadokawa): the meteor, its smoke trail, the ground burst and the summoning circles, from the owner's rip, pixelized onto
  Doom's palette (tools/gen_meteor_art.py). The dust wisps, plumes, flame tongues, embers and ash are drawn for the series
  (tools/gen_weather_art.py). The three lightning bolts are drawn from a lightning GIF the owner supplied (its maker is not
  recorded).
- **The weather skies**: Eradrop's "Animated SkyBox" pack (DoomWorld, "Skybox for sharing with the community", 2017),
  recolored into the places, times and kinds of day (tools/gen_weather_skies.py; the pack is in tools/src).
- **The Doom II 30th Anniversary palette shader**: Plasma Donor (DoomWorld), "free to use"; its LUT rebuilt at 33 steps.
- Rebuilt for the RSQ series by presidentkoopa's direction; the code is ZScript written for the series.
