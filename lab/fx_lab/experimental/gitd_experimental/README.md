<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_title.gif" alt="RSQ Glow In The Dark"></p>

# RSQ Glow In The Dark

Turns the lights down and the walls on. Every room glows in color from the floor up and the ceiling down. Lava, slime and water glow in their own colors, and switches, exits and locked doors are lit so you can find them.

The glow plays along with you. It answers a boss, slow motion, a kill chain and a level up. Pick from 34 named looks, or press Shuffle and see what you get.

**This is the older one.** The one in use is [the PC VR build](../gitd_field/README.md). The [old download](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/OLD/RSQ_GlowInTheDark.pk3) is kept, but no longer updated. It needs no other mod. Leave out DarkDoomZ: it is already inside.

**On PC VR?** Use the [new build](../gitd_field/README.md), where rockets, gunfire, lightning and lava really light the room.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../../../../README.md).

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="contents"></a><img src="../../../../design/readme_art/heads/glowinthedark/contents.gif" alt="Contents" height="44">

1. [How to play](#how-to-play)
2. [With RSQ Texture Lights](#with-rsq-texture-lights)
3. [Keys](#keys)
4. [Options](#options)
5. [Works with](#works-with)
6. [Limits](#limits)
7. [Neon](#neon)
8. [Credits](#credits)

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../../../../design/readme_art/heads/glowinthedark/how-to-play.gif" alt="How to play" height="44">

| Do this | What happens | Needs |
|---|---|---|
| Start a map | Every room's walls glow: a band up from the floor and a band down from the ceiling, 64 units, each channel of each color picked at random. One pair of colors for each tag group; all untagged rooms share one pair. New colors every map | Glow In The Dark: On (default); Profile: Classic (1.1) (default); Reroll Colors: Every Map (default); Floors and Ceilings: On (default) |
| Look round any room | It is darker than the map made it: each room's light times 0.625, sky rooms too | Darkness Mode: Compress (default); Darkness Level: Dismal (default) |
| Look at a liquid (water, nukage, slime, lava, blood, screens, exit signs and the rest of the Glow list) | The walls round it glow in the liquid's own color, 128 units up, and breathe at its own pace (lava slow, water quick) | Liquids Glow: On (default); Living Liquids: On (default); Liquid Color: By Profile (default) |
| Look at a liquid from another map pack, not in the list | If its name says NUK, ACID, TOXIC, OOZE, LAVA, MAGMA, BLOOD, WATER, SLIM, SLUDG or POIS, or the map calls it liquid, it glows the same way | Guess Liquids by Name: On (default) |
| Look at a floor that hurts and is not a known liquid | The walls round it throb red, 40 times a minute | Hurt Floors Throb Red: On (default) |
| Look at a teleporter pad (a floor named GATE...) | A cyan shimmer up the walls round it | Switches and Exits: On (default) |
| Look at a switch (any wall you use or shoot that does something) | That wall is lit amber | Switches and Exits: On (default) |
| Look at an exit switch | Lit green, breathing | Switches and Exits: On (default) |
| Look at a locked door | Lit in its key's color (red, blue, yellow; lavender for any other lock), breathing 18 times a minute | Switches and Exits: On (default) |
| Pick up that door's key (any player holding it counts) | The door glows brighter and breathes faster, 50 times a minute | Switches and Exits: On (default) |
| Look at an ordinary door | A faint cool edge | Switches and Exits: On (default); Ordinary Doors Too: On (default) |
| Look at keys and powerups lying in the map | Drawn at full brightness. Picked up, they are normal again | Keys and Pickups: Keys (default) |
| Play with RSQ Environment's weather | Night, dusk and storms darken the rooms under open sky (their darkness times the weather's daylight); rooms indoors keep your darkness; the glows grow stronger out there in the dark. Sky Tint takes the weather's sky color. Experimental | Daylight From the Weather: On (default); RSQ Environment |
| Play at night with Night Indoors on | Night and storms darken the rooms indoors too; Dark takes them most of the way to black, and the glow and the lamps carry the room. Experimental | Night Indoors: Dim or Dark; RSQ Environment |
| Play with Reroll Colors on Each Dawn | New colors each map, and each time RSQ Environment's day turns to dawn. Without Environment it is Every Map | Reroll Colors: Each Dawn; RSQ Environment |
| Pick a Global Style on the page of Glow In The Dark, Environment or Texture Lights | All three change together. Arcade: sunny days with light through the windows, neon at dusk, black rooms and lit lamps at night, new glow colors every morning. Neon: strong glow that changes color every few minutes, under dusk and night skies. Blackout: pitch black, lit only by lamps, windows and neon lines. Daylight: long days, soft glow, bright windows. Change any setting a Global Style sets and it reads Custom; Save My Style keeps yours as My Style. Your Glow In The Dark profile is never changed by a Global Style. Experimental | Global Style: Standard (default) |
| Walk into a dark room | Its glow is stronger and taller: up to 1.6 times as strong and 1.4 times as tall, by how dark it is | Stronger in the Dark: On (default) |
| Kill something (or die) standing in a liquid | The pool flares in its color for 18 tics | Splash Flares: On (default) |
| Press Shuffle Profile (Options > Radiant Silvergun Options > RSQ Glow In The Dark) | Another named profile at random, with new colors 2 tics later. With Profile at Custom or Random Profile it only gives new colors | |
| Press Randomize Look (same page) | A new look made up at random (colors, pulse, strength, liquids), Profile set to Custom, new colors | |
| Press Randomize Colors (same page) | New colors now on the whole map, the same profile and look | |
| Press any of those three during a boss fight, a boss's tint, a Score life flash or while any player is DOWN | Nothing. Your console says "Glow In The Dark: colors held during a Boss fight or sequence" | |
| Step Profile left or right (or click it) | The next or previous of 37 rows: Custom, Random Profile, Classic (1.1) and 34 named looks | |
| Press Pair Darkness to Profile (Test and Debug page) | Darkness Mode and Darkness Level are set to that profile's pairing. Grayed for Custom and Random Profile | |
| Open this mod's page (or Test and Debug) in a game alone | The game keeps running behind the page and the world freezes: monsters, missiles and moving floors stand still while you choose. Every change on the page shows on the map at once. Any other menu pauses the game as before; a netgame is left alone | |
| Change any glow setting | The map is written again at once while the page is open (within a second from elsewhere) | |
| Play a whole map with Reroll Colors at Never | The same colors every map, from Color Seed (default 1337). Randomize Colors writes a new seed | Reroll Colors: Never |
| Die | New colors. Alone: when the map or a save is loaded again. In a netgame: at once | Reroll Colors: On Death |
| Level up a gun in Gun Bonsai | New colors | Reroll Colors: Level Up; Gun Bonsai or RSQ Gun Bonsai VR |
| Play on | New colors every Reroll Every (min) minutes (default 5), counted from the map's start | Reroll Colors: Timed |
| Look at a secret room you have not found | Its walls shimmer gold until you find it | Secret Rooms Shimmer: On (default Off) |
| Look at a liquid | It wears the room's color (as 1.1 did) | Liquid Color: Room Color (default By Profile) |
| Look at a liquid | Always its own color, whatever the profile says | Liquid Color: Own Color (default By Profile) |
| Walk room to room | A color for each room, or for each tag group, whatever the profile says | One Color Per: Each Room or Tag Group (default By Profile) |
| Walk room to room | Each room's floor color is pulled half way to its neighbors' | Blend Rooms: On (default Off) |
| Look at health and armor (and ammo and weapons) lying in the map | Drawn at full brightness too | Keys and Pickups: Plus Health or Plus Ammo (default Keys) |
| Look at the largest pools, or the most important items | A real light over each (as many as the row says), colored like it | Lights Over Pools above 0 (default 0); Lights on Items above 0 (default 0) |
| Start a map with Variety at Experimental (this experimental build's default) | Each room's color follows its textures (brick, wood and stone warm; tech and computer panels cyan; marble and flesh deep red and purple; metal steel blue; grass and rock green), eased toward one color scheme for the map; the other rooms take the scheme's colors. Rooms pulse in different ways (the profile's own most often; Shimmer, Sweep, Sparkle and Neon Buzz among them, all gentle). Rooms under the sky take the sky's color. The whole palette sways slowly round the color wheel (90 degrees over 6 minutes), held while a Boss tint or another sequence owns the glow. Decoration only: nothing in it says anything about the fight | Variety: Experimental; or Variety: My Settings and the five rows under it (each default Off); Drift Minutes, Drift Range |
| Load RSQ Texture Lights too and set Texture Lights Mode to Lamps Light The Rooms | The colored bands go: each room is lit by the lamps drawn in its own textures (they glow in the dark, and their light lies on the floor). The darkness, liquids, switches and exits stay | Texture Lights Mode: Lamps Light The Rooms (default Off); RSQ Texture Lights |
| Set Texture Lights Mode to Lamp Colors | Each room's bands take the color of its own lamps: red under an exit sign, blue by blue lamps. A room no lamp lights has no band | Texture Lights Mode: Lamp Colors (default Off); RSQ Texture Lights |
| Shoot a lamp out with Lamp Colors on | Within a second the room's bands lose that lamp's color | Texture Lights Mode: Lamp Colors; RSQ Texture Lights |
| Turn Glow In The Dark off | The map's own glow and light come back: no darkness, no lit walls, items normal | Glow In The Dark: Off |

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="with-rsq-texture-lights"></a><img src="../../../../design/readme_art/heads/glowinthedark/with-rsq-texture-lights.gif" alt="With RSQ Texture Lights">

Left to right, the same wall with RSQ Texture Lights loaded: GITD as it is (random purple bands, pink neon edges); Texture Lights Mode at Lamps Light The Rooms (no bands, the room lit by its own lamps); at Lamp Colors (the bands and edges in the orange of this room's wall lamps). The row is Texture Lights Mode, under Glow Types; with Texture Lights not loaded it does nothing. Lava, nukage and slime are left to this mod's Liquids Glow, so they are not lit twice.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="keys"></a><img src="../../../../design/readme_art/heads/glowinthedark/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="options"></a><img src="../../../../design/readme_art/heads/glowinthedark/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Glow In The Dark

| Option | Default | What it does |
|---|---|---|
| Global Style |  | Changes Glow In The Dark, Environment and Texture Lights at once. Arcade: sunny days with light through the windows, neon at dusk, black rooms and lit lamps at night. Neon: strong glow that changes color every few minutes, under dusk and night skies. Blackout: pitch black, lit only by lamps, windows and neon lines. Daylight: long days, soft glow, bright windows. Standard: the defaults. Change any setting and this shows Custom. |
| Save My Style |  | Saves your current settings as My Style. Pick My Style in Global Style to get them back. |
| Profile | 2 | 36 named color sets, Random Profile, or Custom. Classic (1.1): any color, one per tag group. |
| Shuffle Profile | (button) | Jump to another named profile at random, with new colors. |
| Randomize Look | (button) | Make up a new look now: colors, pulse, strength and liquids. Profile becomes Custom. |
| Strength | 1 (0.1 to 2) | How strong the glow is. |
| **Colors** | | |
| Reroll Colors | Every Map | New colors on their own: Never, Every Map, On Death, Level Up, Timed, or Each Dawn, every morning of RSQ Environment's day. |
| Reroll Every (min) | 5 (1 to 30) | Minutes between new colors, when Reroll Colors is Timed. |
| Randomize Colors | (button) | New colors now. Same profile. |
| **Darkness** | | |
| Darkness Mode | DarkDoom Lite | How DarkDoomZ darkens the map. Compress is the default; the three DarkDoom modes ignore Darkness Level. |
| Darkness Level | Dismal | How dark DarkDoomZ makes the map, Dim to Pitch. Dismal: each room's light times 0.625. |
| Daylight From the Weather | On | Experimental. With RSQ Environment's weather, night, dusk and storms darken the rooms under open sky. |
| Night Indoors | Off | Experimental. Night and storms reach indoor rooms too. Dark goes nearly black at night. |
| **Glow Types** | | |
| Floors and Ceilings | On | Floors and ceilings glow on every room's walls. |
| Texture Lights Mode | Off | With RSQ Texture Lights: Lamps Light The Rooms turns the colored bands off so the map's own lamps light it; Lamp Colors gives each room the color of its lamps. |
| Liquids Glow | On | Liquids glow. |
| Switches and Exits | On | Switches, exits, locked doors and teleporter pads glow. |
| Keys and Pickups | Keys | Pickups drawn bright: Keys (and powerups), Plus Health (and armor), Plus Ammo (and weapons). |
| Boss Tint | On | While a miniboss lives, the map turns its color and throbs. |
| **Variety (Experimental)** | | |
| Variety | Experimental | Experimental: each room's color follows its textures (brick warm, tech cyan, flesh red), the palette drifts, pulses mix, sky rooms take the sky's color. |
| Room Colors | Random | Each room's color: at random (as before), from its wall and floor textures, or its texture's hue in the profile's mood. |
| Color Harmony | Off | One color scheme per map, re-rolled with the colors: analogous, complementary, triad, split, mono, or one at random. |
| Ambient Drift | Off | The whole palette's hue sways slowly, like a day and night cycle. |
| Mixed Pulses | Off | Rooms get different pulse shapes, most often the profile's own. |
| Sky Tint | Off | Rooms under the sky take the sky's color. |
| Neon | (page) | Neon lines where walls meet floor and ceiling, living liquids, explosion and DOWN flashes, muzzle pulse, boss heartbeat. |
| Test and Debug | (page) | Profile details, Custom colors, DarkDoomZ fog and advanced, Variety: My Settings, the logs. |
| Reset All | (button) | Puts every RSQ Glow In The Dark setting back to its default. Asks first. |

<details><summary>RSQ Glow In The Dark: Test And Debug (55 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Basics** | | |
| Glow In The Dark | On | Turns the whole glow on or off. |
| **Glow** | | |
| Glow Height | 64 (8 to 256) | The glow's height up the walls; 64 is the profile as written. |
| Liquid Color | By Profile | The color of liquids: the room's color, as the profile says, or always their own. |
| Living Liquids | On | Each liquid breathes in its own color and rhythm. |
| Splash Flares | On | Something dying in a liquid flares the pool. |
| Guess Liquids by Name | On | Also glows flats whose name says liquid, for unknown map packs. |
| Hurt Floors Throb Red | On | Floors that hurt and are not a known liquid throb red. |
| Secret Rooms Shimmer | Off | Secret rooms shimmer gold until found. |
| Stronger in the Dark | On | The glow is stronger in dark rooms. |
| One Color Per | By Profile | One color per tag group or per room, or as the profile decides. |
| Blend Rooms | Off | Blends neighboring rooms' colors for seamless walls. |
| Ordinary Doors Too | On | Ordinary doors get a faint cool edge too. |
| Things Strength | 1 (0.2 to 2) | How strongly switches, exits and doors glow. |
| **Reactions** | | |
| Tint Color | Boss Color | The Boss Tint color: blood red, the boss's own, or custom. |
| Custom Tint | ff 00 00 | The custom Boss Tint color. |
| Darken the Map | On | The map darkens while the boss lives. |
| Darken By | 48 (8 to 128) | How much light the map loses while the boss lives. |
| Level Up Wave | On | A wave rolls across the map's glow on a level up. |
| Wave Color | ff c0 20 | The level up wave's color. |
| Combo Glow | On | The glow climbs with the kill chain. |
| Combo Per Kill | 0.08 (0.02 to 0.2) | How much the glow climbs per kill in the chain. |
| SlowMo Drain | On | The glow drains toward cold gray while time is slowed. |
| **Custom Profile** | | |
| Floor Glow | Any Color | The custom profile's floor glow: any color, fixed, a profile's colors, or off. |
| Ceiling Glow | Any Color | The custom profile's ceiling glow: any color, fixed, a profile's colors, or off. |
| Colors From | 4 | The named profile whose colors the custom profile uses. |
| Floor Red | 135 (0 to 255) | The fixed floor color's red. |
| Floor Green | 135 (0 to 255) | The fixed floor color's green. |
| Floor Blue | 135 (0 to 255) | The fixed floor color's blue. |
| Ceiling Red | 135 (0 to 255) | The fixed ceiling color's red. |
| Ceiling Green | 135 (0 to 255) | The fixed ceiling color's green. |
| Ceiling Blue | 135 (0 to 255) | The fixed ceiling color's blue. |
| Custom Strength | 1 (0.1 to 2) | The custom profile's glow strength. |
| Pulse | Steady | How the custom glow pulses: steady, breathe, heartbeat, candle, hue drift, ripple, shimmer, sweep, sparkle or neon buzz. |
| Custom Liquids | Own Color | The custom profile's liquids: their own color, blended, or the room's color. |
| Color Wander | 0 (0 to 1) | How far the custom colors wander. |
| Floor Balance | 1 (0 to 2) | The custom floor glow's balance. |
| Ceiling Balance | 1 (0 to 2) | The custom ceiling glow's balance. |
| Pulse Speed (/min) | 10 (1 to 90) | Pulses per minute; Hue Drift turns at most 6 a minute, and the four new shapes keep to their own gentle limits. |
| Pulse Depth | 0.3 (0 to 1) | How deep the pulse goes. |
| **Variety** | | |
| Drift Minutes | 6 (1 to 30) | Minutes for one slow sway of the Ambient Drift. |
| Drift Range | 90 (30 to 360) | How far the Ambient Drift sways round the color wheel, in degrees; 360 turns all the way. |
| **Darkness (DarkDoomZ)** | | |
| Pair Darkness to Profile |  | Sets the darkness mode and level to the chosen profile's pairing. |
| Pre Gain | 0 (-255 to 255) | Adjusts the initial light level. |
| Post Gain | 0 (-255 to 255) | Adjusts the final light level. |
| Min Light Level | 0 (0 to 16) | Clamps the darkest light level to this minimum. |
| Sky Sectors | 1 (0 to 1) | Whether the darkening applies to sky sectors (some skyboxes may still be affected). |
| Sector Light Effects | Keep | Keeps or removes sector light effects such as flicker and pulse; needs a map or game reload. |
| $GLPREFMNU_FOGMODE |  | The engine's fog mode. |
| Fog Density | 0 (0 to 512) | How dense the darkness fog is. |
| **Lights** | | |
| Light Style | Subdued | Our lights: normal, or subdued (double radius, half brightness). |
| Lights Over Pools | 0 (0 to 8) | Real lights over the largest pools (Quest 0, PCVR 4). |
| Lights on Items | 0 (0 to 12) | Small lights on the most important items (Quest 0, PCVR 6). |
| **Debug** | | |
| Rooms per Tic | 128 (32 to 1024) | How many rooms are rewritten per tic at most while something moves. |
| Color Seed | 1337 (0 to 65535) | The color seed used when Reroll Colors is Never. |
| Debug Log | Off | Logs a line per map, or also a line every second. |

</details>

<details><summary>RSQ Glow In The Dark: Neon (11 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| Neon Walls | On | A neon line in the glow's own color where walls meet the floor and ceiling. It breathes with the profile. |
| Living Liquids | Off | Liquids and computer screens glow, breathe and ripple. |
| Liquid Variety | Off | Each pool takes one of 13 looks a map: green, blue, purple, ice, amber, gold, fire-blue, quicksilver, blood, abyss, ember black, ghost white, molten. |
| Liquid Sheen | On | With Living Liquids off, liquid floors still look wet: a smooth sheen toward the horizon and a soft highlight that moves as you look around. |
| Explosions | On | A blast heats its room through Doom's fire colors, white to red, and ripples out into the next rooms. |
| DOWN Pain Red | On | With RSQ SlowMo: the map drains to Doom's pain red while you are DOWN. A revive sweeps it white to gold. |
| Splash Flares | On | A death in a liquid flares the pool. |
| Muzzle Pulse | On | Every shot flashes your room's neon. |
| Boss Heartbeat | On | With RSQ Miniboss: while a miniboss lives, the neon beats red. |
| Monsters Take the Glow | On | Monsters and items pick up the room's floor glow. RSQ Monsters' tier monsters get a glow band from the feet. |
| Showcase | Off | Plays a blast, the heartbeat, muzzle flashes and DOWN around you every 9 seconds, to see them all. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="works-with"></a><img src="../../../../design/readme_art/heads/glowinthedark/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| RSQ Miniboss | While a miniboss lives (`RSQMB_Service` "miniboss"), the map's glow turns its own color (else blood red) and throbs like a heart, and the map loses 48 light (Boss Tint, Darken the Map). It also asks this mod: "event.tint" (the glow beats red while a fight waits; a steady gray in the fight room), "event.dark" (DarkDoom Black for its landing, alone only), "event.wave" when it dies, "event.reroll" 2 seconds later (refused with Reroll Colors at Never) |
| RSQ SlowMo | While time is slowed (`RSQSM_Service` "active", "scale") the glow drains toward cold gray (SlowMo Drain). While you are DOWN with its red map ("down.redmap") every room goes deep blood red and beats. Any player DOWN ("down.any") holds the three color buttons. SlowMo asks "ddz.original" so its own darkness keeps your Darkness Mode |
| RSQ Score | Each scored kill within 4 seconds of the last (`RS_ScoreService` "kill.serial") makes the glow 8% stronger, up to 10 kills (Combo Glow); it fades after 4 seconds. When a Score life is spent Score asks "event.lifeflash": 3 seconds of gray and white, then the map's own colors strongly to 5 seconds, then 1 second back |
| RSQ Gun Bonsai VR | When a gun's XP bar fills (`RSQGB_Service` "name", "level", "xp.permille", each hand) a gold wave rolls across the map's glow from you (Level Up Wave), once a level |
| Gun Bonsai | Without RSQ Gun Bonsai VR, its own "bonsai-level-up" event for a weapon makes the same wave |
| RSQ Grenade | Asks "enabled" and reads the room's glow color for its Room Complement explosion color and the Neon Crescent |
| RSQ Flashlight & Flare | Nothing read either way. DarkDoomZ's flashlight (and its spill light) was taken out of this copy; that mod draws DarkDoomZ's beam types itself |
| DarkDoomZ | Built in, with its own settings names (`ddz_*`), so mods that read or write them keep working. The separate darkdoomz.pk3 must not be loaded with this mod |
| RSQ Gun Bonsai VR (menu) | The shared menu code looks for `RSQ_MeleeUpgradeService`; no row of this page is gated |
| Every series mod | One "Radiant Silvergun Options" entry; this mod adds the RSQ Glow In The Dark page to it |
| (its own service) | `RSQGD_Service` answers "look.serial" (goes up every time the look changes), "seed", "live.menu" (1), "version" (2), "enabled", "planes", "liquids", "liquid" (a sector, or how many), "darkdoomz" (always 1), "profile" (its row, or its name as a string), "ddz.original"; and takes "event.wave", "event.flare", "event.tint", "event.reroll", "event.dark", "event.lifeflash", and "dark.sector" (another mod's own rooms: no ceiling to be seen, halls that end in the dark; `deep.zs`) |

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="limits"></a><img src="../../../../design/readme_art/heads/glowinthedark/limits.gif" alt="Limits" height="44">

- Glow is drawn on walls: a floor's or ceiling's own face never glows. Real lights are off by default (Lights Over Pools and Lights on Items at 0).
- An exit you walk over (not a switch) has no wall to light, so it is not lit.
- DarkDoomZ re-lights every room from its light at the map's start whenever a darkness setting moves (and while a boss darkens the map), so a room the map lit since (a switch, a script) goes back.
- The drop darkness ("event.dark") happens only playing alone.
- Reroll Colors: Timed counts from the start of each map.
- The three color buttons do nothing while a boss tint, a timed tint, a life flash or any player's DOWN is on.
- Do not load the separate darkdoomz.pk3: the engine stops at start-up because both define the same settings.
- There is no key: Randomize Colors is a menu button (and the console command `rsqgd_recolour`).
- Six console test commands (`netevent rsqgd_test_mb`, `_wave`, `_combo`, `_slowmo`, `_flare`, `_reroll`) try the reactions without the other mods.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="neon"></a><img src="../../../../design/readme_art/heads/glowinthedark/neon.gif" alt="Neon" height="44">

Options > Radiant Silvergun Options > RSQ Glow In The Dark > Neon.

Glow In The Dark, pushed with shaders and kept Doom-flavoured. This add-on puts material shaders on every Doom 1 and
Doom 2 wall and flat:
- They reshape GITD's own glow into a neon line, always in the glow's own color.
- They make liquids glow on their own face.
- Floors and ceilings light up only when something happens in their room: a blast burns through Doom's own fire
  ramp, DOWN drains the room to Doom's pain red, a revive sweeps it white to gold.

A small handler feeds each room's state to those shaders: blasts, DOWN, shots, splashes and the boss heartbeat. It
owns walls, floors and ceilings only; sprites, particles and the screen belong to other packs.

### Options

Options > Radiant Silvergun Options > **RSQ GITD Neon**. Every row is On / Off. Every row starts On except Showcase.

| Row | What it does |
|---|---|
| Neon Walls | A hard neon line where GITD's glow band ends, top and bottom, in the glow's own color (whatever GITD's profile, drift or reaction puts there). The light parts of the wall inside the band glow in its color, and a scan line climbs the band. |
| Living Liquids | Nukage, water, lava, blood, slime and blue fire glow on their own surface, breathe, and carry drifting caustics and glints. Falls (SFALL, BFALL...) flow down. Computer screens and exit signs get scan lines, a rolling bar and a glow. |
| Liquid Variety | Each pool takes one of 13 looks for the map, dealt from a shuffled deck so no two pools match until all 13 are out (a new deal every map; a saved game keeps its deal; with the experimental Glow In The Dark, a new deal the moment GITD's look changes: Shuffle Profile, Randomize Look, Randomize Colors, a re-roll or any glow setting). The looks follow the BDXMVE tier ladder, each with its own color and motion: Green toxic; Blue deep water; Purple, a deep slow pulse; Cyan ice, crystal facets and sharp twinkling glints; Brown amber sludge with slow bubbles; Gold, slow and syrupy with big glints and a rolling sheen; FireBlu, orange and blue halves drifting through each other; Gray quicksilver, chrome caustics; Red blood, thick and dark with a wet sheen; Abyss, near black with twinkling stars; Black, ember veins through black; White ghost, pale and flickering; Molten, a dark crust with glowing cracks. A fall takes the look of the pool it pours into. Off: every liquid keeps its own look. |
| Liquid Sheen | With Living Liquids off, liquid floors still look wet: a smooth sheen that brightens toward the horizon and a soft highlight that moves as you look around. No sparkles. On by default. |
| Explosions | A blast burns its room through Doom's own fire ramp: white at its height, then yellow, orange, red and dark. The fire ripples out one doorway every 2 tics, up to 5 rooms away, cooler at each step. |
| DOWN Pain Red | While any player is DOWN (RSQ SlowMo), every wall, floor, ceiling, pool and screen drains toward Doom's pain red, the red the screen turns when you are hurt. Its light parts throb a slow heartbeat and every pool turns to blood. A revive sends a sweep out through the map from each player, white at its front and settling to gold. |
| Splash Flares | Something dying in a liquid flares that pool and the walls round it. |
| Muzzle Pulse | Every shot, from either hand, flashes your room's neon, and the next rooms less. |
| Boss Heartbeat | While a miniboss lives (RSQ Miniboss), every neon line and liquid beats in the Red tier's color, 72 a minute. |
| Showcase | Off by default. Plays a blast, the heartbeat, muzzle flashes or DOWN and its revive around you every 9 seconds, so you can see every reaction just by walking around. |

### How to see it

1. Turn **Showcase** on (the last row).
2. Walk around a Doom 2 map.

Every 9 seconds Showcase plays the next reaction around you, in turn:
- a blast just ahead of you, rippling out through the next rooms;
- 6 seconds of boss heartbeat;
- three muzzle flashes;
- 4 seconds of DOWN, then the revive sweep.

A reaction whose own row is off is skipped. Turn Showcase off to play normally.

What to look for:
- **Walls with a glow band:** a crisp neon line at the band's top edge. It is the same in both eyes, so it should
  look solid, not doubled.
- **A blast:** the walls and floor flash white, then burn yellow, orange and red as the fire spreads to the next rooms.
- **DOWN:** the whole map goes dark blood red and throbs; the revive sweep clears it.
- **Pools:** a nukage or lava pool's own surface glows and drifts in a dark room.
- **Liquid Variety:** in a map with several pools, each pool has its own color and moves its own way. `test/RSNEVAR.pk3` is a room with 12 pools (map RSNEVAR) for seeing them side by side; `shots/engine_liquid_variety.png` shows two deals from the rig. Change GITD's profile or press Randomize Colors from its menu and the walls and the pools change together, live.

### How it works (reusable tricks)

- **A shader reshapes GITD's glow without any data from us.** The engine gives every wall shader the sector's glow
  color and height (`uGlowBottomColor` / `uGlowTopColor`, hw_walls.cpp:224-226) and the distance to the floor and
  ceiling (`glowdist`, main.vp:73-79). So the neon line follows every GITD profile, reroll, drift and reaction with
  no work here.
- **Per-room data reaches the shaders through the sector's additive colors.** The handler writes floor, ceiling and
  wall-top codes, each channel 0..15 of 255. Floors and ceilings read their own slot (hw_flats.cpp:551, :609). Walls
  read the wall-top slot (r_defs.h:1461-1468); the map loader marks every wall for it (maploader.cpp:3234). The
  engine adds the code to the texel (main.fp:247), and the shader reads it and takes it back out. The bit layout is at
  the top of `src/tools/shaders_src/common.glsl` and `src/pk3/zscript/rsqne/handler.zs`. FXLab keeps the sprite slot;
  this pack never touches it.
- **A slot a map sets itself (UDMF `coloradd_*`) is never touched.** Sides that GITD lights itself (switches, doors)
  carry their own color, so their walls keep the plain neon with no flashes.
- **Liquid Variety rides the same code.** Bit 2 and bits 8-10 carry each pool's look (0..15; 0 the liquid's own). The
  handler joins liquid sectors through two-sided lines into pools and deals each pool a card from the 13 looks shuffled
  with the map's roll. The liquid shader recolors the texture from the look's deep color up through its color to
  white, then adds the look's own motion.
- **Blasts are found four ways and merged into one:**
  - RSQ Grenade's blast director spawning (`RSQGN_Boom`)
  - a barrel dying
  - anything hurt by explosion damage (`DMG_EXPLOSION`)
  - a tracked projectile whose name says it explodes (rocket, grenade, missile, BFG...) losing its MISSILE flag
- **Ripples walk the map's two-sided lines breadth first,** with each step waiting for its tic.
- **The shaders never spell the name of the engine's light hook.** The engine searches shader text for it and drops
  its own when found (gl_shader.cpp:476-481). The derivatives come first in each shader, before any branch.

### Build

`python3 src/tools/build.py` writes the shaders from `src/tools/shaders_src/`, the GLDEFS lists and the beacon
graphics, then zips the pk3. `python3 src/tools/check_glsl.py` compiles every program the way QuestZDoom 17.3
assembles it, under GLSL ES 3.10 with and without the lite shader and both light models: 64 compiles. The IWAD name
lists come from Freedoom's compatibility lists. Checked in the real QuestZDoom 17.3 engine (the series' Linux build,
tools/rig): it boots and runs with and without GITD, with no script errors and no shader errors. The frames in
`shots/` are the engine's own.

### Known limits

- **Doom 1 and Doom 2 texture names only.** Textures that only a PWAD, Final Doom or Freedoom defines (for example
  WFALL and the AQ* set) keep GITD's plain look. Listing every IWAD name means the engine prints no
  "nonexistent texture" lines.
- **Warped textures.** A texture another mod or map warps in ANIMDEFS refuses a shader. The engine prints one line
  and draws it as before. QuestZDoom's own data warps none of Doom's liquids.
- **The lite shader switch** (`gl_lite_shader`) removes the engine's glow and the add color. Living Liquids and
  screens still run there; the walls and floors stay plain.
- **Material shaders off** (`gl_customshader 0`) turns the whole look off. A restart is needed either way.
- **A switch turned off** lifts surfaces that have no shader (textures outside the Doom 1 / Doom 2 lists) by up to
  3/255 of red. With every switch at its default and nothing happening, nothing is lifted.
- **The muzzle pulse** comes from a gun's flash (`A_Light1`/`A_Light2`) or its ammo going down. A weapon that does
  neither does not pulse.

### Live page

Open the RSQ GITD Neon page in a game alone and the game keeps running behind it while the world freezes: turn a row on or off and see it on the map at once. With the experimental Glow In The Dark loaded its two pages work the same way, and the pools are dealt again the moment its colors or profile change.

### Monsters Take the Glow

Neon page, on by default. Everything standing in a room picks up that room's floor glow: monsters, items and
decorations are pulled a quarter of the way toward its color, and follow it live (profiles, rerolls, reactions,
the live menu). With RSQ Monsters and its tier packs loaded, the tier monsters also get a band of that color
lighting them from the feet up, 64 units like the wall band (its own "Room Glow" row turns the band off). A room
with no floor glow stays plain, and a map's own sprite color is never touched.

<p align="center"><img src="../../../../design/readme_art/mods/glowinthedark_divider.png" alt=""></p>

<a name="credits"></a><img src="../../../../design/readme_art/heads/glowinthedark/credits.gif" alt="Credits" height="44">

The full list, with every file and license, is in **CREDITS.txt**.

- **presidentkoopa:** Glow In The Dark 1.1 (October 2021): the idea, the menu, the floor and ceiling glow as he modified
  it, and the Glow list (every liquid in Doom, the HD liquids and Brutal Doom's splashes), shipped as
  GLDEFS.txt. RS Radiance (his later direction for the idea): color policies from a seed, seamless rooms, waves, looks
  and reactive lighting, carried over as ideas where QuestZDoom 17.3 allows.
- **ColorfulMaps** (Solid_Head; NightFright's "Lite" version): the floor and ceiling glow behavior 1.1 grew from. No ACS
  is carried; the ZScript is new.
- **GlowingLiquids** by Finder153: what 1.1's liquid glow was built off.
- **More Lights** by Jakie (GitHub: SnakieJakie, https://github.com/SnakieJakie/More-Lights): its glowing-flat list,
  merged into the Glow list by the owner. Glow In The Dark grew into what it is when More Lights went into it (1.1's
  own readme recommended playing the two together). Jakie gave full permission to use and build on More Lights;
  credited here with thanks. No More Lights dynamic lights are shipped.
- **Subdued Lights:** the idea of the Subdued light style (double reach, half brightness), applied to this pack's own
  lights; nothing of that mod is used.
- **DarkDoomZ** by Sterling Parker (Caligari87), (C) 2018, zlib license; this copy from the 2022 release (commit
  bcaaab8). A ZScript clone of Josh771's (SidDoyle's) Dark Doom. **This is an altered version, not the original:** its
  classes and sound are renamed so nothing can clash, its Options entry is moved under this pack's page, and its
  flashlight and its key are left out. Each altered file says so in its first lines, and DarkDoomZ's license, credits, readme and
  text ship unchanged in DarkDoomZ/ inside the pk3. DarkDoomZ's own credits: Josh771's Dark Doom (inspiration, no code
  used); Kinsie (Fancy Doom), Gutawer (per-sector iteration), FishyClockwork (lighting adjustment), phantombeta and
  Marisa Kirisame (sector light effect removal), Accensus (iterator, addon support, logo) for code; mshahen's
  "Flashlight On/Off Clicks" (freesound.org 271109, modified, CC BY 3.0) for sound; Fort of Hard Knox, a1337spy and
  Orange Bomb for testing. The pairing, the miniboss darkening, the landing darkness and the rest of this pack's use of
  DarkDoomZ are ours.
- **QuestZDoom** (Emawind and Team Beef): the engine.

Written from the code at commit a283738bb, 2026-11-27.
