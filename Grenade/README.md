<p align="center"><img src="../design/readme_art/mods/grenade_title.gif" alt="RSQ Grenade"></p>

# RSQ Grenade

A grenade you work with your own hands. Pull the ring with your other hand or with your teeth, swing, and let go. Hold on to it and it cooks. Change your mind and the pin goes back in.

There are nine types, from frag and fire to freeze, smoke and one that makes monsters fight each other. You can shoot a grenade out of the air, and Doom's barrels get new explosions too.

**[Download RSQ_Grenade.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Grenade.pk3)**. It needs no other mod.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/grenade_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/grenade/contents.gif" alt="Contents" height="44">

1. [How to play](#how-to-play)
2. [Keys](#keys)
3. [Options](#options)
4. [Works with](#works-with)
5. [Limits](#limits)
6. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/grenade_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/grenade_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/grenade/how-to-play.gif" alt="How to play" height="44">

"Grenade hand" is the hand that holds the grenade; "other hand" is the one that does not. "Primary fire" is a hand's trigger; "secondary fire" is that hand's alt fire. Distances between hands are real centimetres.

| Do this | What happens | Needs |
|---|---|---|
| Start a new game, or respawn without the grenade | You are given the grenade (weapon slot 9) and 3 grenades. It is not put in your hand | Grenades: On (default); Start With (default 3) |
| Pick the grenade from weapon slot 9 | It comes into the hand, ring in. Its own trigger fires nothing: the buttons and hands below are read instead | |
| Walk over a grenade, or a pack of three, lying in a map | 1 or 3 grenades. You carry 8, or 16 with a backpack | Grenades in Levels: On (default) puts up to 4 singles and 2 packs beside each map's items |
| Press Quick Grenade (modifier + right stick up, Axis8Plus, by default when nothing else holds that key), or the series' quick grenade button, +user1 (grip + stick up in RSQ Controls) | One grenade is thrown from your body along where you look, whatever your hands hold: pin sound after 7 tics, toss sound after 15, out after 17 at 45 units a tic. The next press is taken after 22 tics | Quick Grenade: On (default) |
| Press Quick Grenade with no grenades left | "No grenades" is shown. Nothing is thrown | Quick Grenade: On (default) |
| Press Quick Grenade while the grenade in your hand has its pin out | Nothing | |
| Bring the other hand within 12 cm of the ring on the grenade and press the other hand's primary fire | The ring is taken: a short buzz in the other hand | |
| Keep that fire held and pull the other hand more than 20 cm from the ring | The pin is out: a pin sound, a buzz in the other hand, and the ring is no longer drawn. Nothing burns yet | |
| Hold primary fire or secondary fire on the grenade hand with the grenade at your mouth (within 15 cm of the line from your lips to under your chin) for 12 tics | The pin comes out in your teeth: a pin sound and a buzz in the grenade hand | Pin With Your Teeth: On (default) |
| With the pin out, hold primary fire or secondary fire on the grenade hand, swing the arm, and let go of both while the hand moves at 1.2 m/s or more | Thrown like a real ball: the way and the speed your hand was moving at the let-go (read a tic after it, so the release itself is seen; a let-go a tic or two after the peak still gets the swing), overhand, sidearm or underhand, a lob or a fastball. The speed is scaled only so it lands where a real ball from that release would (about 1.3 times the hand's speed, since it falls faster than a real ball), at most 40 m/s, up to 75 degrees, with your own running speed added. A monster you can see within a few degrees of the throw pulls it on, heading and arc | |
| With the pin out, hold fire on the grenade hand and let go with the hand slower than 1.2 m/s (or pulling it back toward you) | The spoon flies off and the fuse burns in your hand (cooking): a clink and a buzz. The fuse is 3 seconds | Fuse (default 3 s) |
| Hold a cooking grenade | A tick in the grenade hand at every second of the fuse. The grenade's flash runs amber for the first half of the fuse and red for the rest | |
| While it cooks, press and let go of primary fire or secondary fire on the grenade hand | Thrown, however slowly the hand moves. It keeps what is left of the fuse | |
| Hold a cooking grenade until its fuse ends | It goes off at your body with its full blast and one grenade is used | |
| Watch or listen to a grenade whose fuse burns, in the hand or thrown | It flashes red with a tick: every 16 tics with the whole fuse left, down to every 2 at the end | |
| With the pin out and the spoon still on, bring the other hand within about 7 cm of where the ring was and press its primary fire | The pin goes back in: a pin sound and a buzz. No grenade is used | |
| Switch weapons, or die, while the grenade cooks | The lit grenade drops at your feet and goes off when its fuse ends | |
| Switch weapons with the pin out and the spoon still on | The pin goes back in. No grenade is used | |
| With the pin in and the grenade away from your mouth, press secondary fire on the grenade hand | The next grenade type: Frag, Impact, Incendiary, Freeze, Stun, Smoke, Flash, Charm, Infight, then Frag again. A click, a buzz, and the grenade takes that type's colour | Alt Fire Changes Type: On (default); Grenade Types: All Types (default) |
| Throw a Frag | When the fuse ends: 85 damage over 200 units, then 75 over 255 a tic later. It hurts you too. Until then it bounces off floors, walls and monsters and slides to a stop | Floor Bounce (default 0.5); Wall Bounce (default 0.25) |
| Throw an Impact | It bursts with the Frag's blast on the first thing it touches, once it is 2 tics out of the hand | |
| Throw an Incendiary | The Frag's blast, then the ground burns for 4 seconds over 200 units: 1 damage every 7 tics to each monster standing in it | |
| Throw a Freeze | No blast damage. Monsters within 200 units that it can see are frozen for 3 seconds. Bosses are not | |
| Throw a Stun | Half the Frag's damage. Monsters within 200 units are held in their pain frames for 3 seconds. Bosses are not | |
| Throw a Smoke | No damage. A cloud 68 units in radius (2 m) for 12 seconds: a monster in it, or whose line to its target crosses it, loses that target | |
| Throw a Flash | No damage. Monsters within 200 units are staggered for 3 seconds and forget their target | |
| Throw a Charm | No damage. Monsters within 200 units fight on your side for 15 seconds. Bosses are not turned | |
| Throw an Infight | No damage. Monsters within 200 units turn on the nearest other monster for 15 seconds. Bosses are not turned | |
| Shoot a thrown grenade: a bullet from either hand passing within 0.35 m of it, or a player's rocket or other projectile passing as near, 6 tics or more after it left the hand | It goes off where it is. In the air it is a skeet: a gold burst is added. In co-op the shooter gets the kills | Shoot Grenades: On (default); Shot Reach (default 0.35 m); Grenade Explosion: New (default) for the gold burst |
| Throw the last grenade | The main hand picks another weapon; an off hand is left empty | |
| Shoot a barrel, or catch it in a blast | It stands 5 tics, blinks lit and unlit for 10, then goes off with one of five explosions picked at random: 128 damage reaching 192 units | Barrels: On (default); Barrel Explosion: Random (default); Barrel Blast Radius (default 1.5) |
| Set off a row of barrels, each by the blast of the one before | Each barrel down the chain blows bigger and blinks shorter. From the third barrel the blast reaches further (240, 288, then 336 units) and, with Screen Kick on Chains turned on, the screen kicks a little | Chain: On (default); Chain Escalation: On (default); Screen Kick on Chains: Off (default) |
| Run that chain to its third barrel or further | Every 3rd barrel plays the mega blast in place of its own, and every 5th the mushroom mega. The damage is still the barrel's | Chain Mega Every (default 3); Chain Mushroom Every (default 5); Mega Explosion Size (default 0.6) |
| Set off a barrel indoors, near a wall or under a low ceiling | Its blast, the big ones too, slides away from walls closer than its art reaches and is scaled down, width and height together, to the walls and the lowest ceiling round it, so no part of it is cut off by a wall or a lintel. A big one (Heavy, the mega, the mushroom) that would end up under half its size plays #5 Snap, fitted, instead | Fit Blasts to the Room: On (default) |
| Set off a barrel with no sky above it | The big ones are not played: #5 Snap at its own size instead | Big Blasts Outdoors Only: On (default Off) |
| Shoot a thrown grenade while time is not slowed | Nothing: it can be shot only in slow motion | Only in Slow Motion: On (default Off); RSQ SlowMo |
| Throw a grenade in slow motion | It runs half way between the world's speed and real speed, not at the world's | Faster in Slow Motion: On (default Off); Slow Motion Speed (default 0.5); RSQ SlowMo |
| Stand in the fire of your own Incendiary | It burns you too | Your Fire Burns You: Yes (default Auto: only with Brutal Doom loaded) |
| Press secondary fire on the grenade hand with the pin in | Nothing: the type stays | Alt Fire Changes Type: Off (default On) |
| Press secondary fire on the grenade hand with the pin in | Nothing: only the Frag exists | Grenade Types: Frag Only (default All Types) |
| Hold the squeezed grenade at your mouth | Nothing: only the ring pull takes the pin out | Pin With Your Teeth: Off (default On) |
| Press Quick Grenade or +user1 | Nothing | Quick Grenade: Off (default On) |
| Press +user1 with BD22 VR Reloaded loaded and a BD22 gun in either hand | BD22's own Toss Grenade is stopped in both hands before it throws; only this pack's grenade goes | Quick Grenade: On (default) |
| Shoot a thrown grenade | Nothing | Shoot Grenades: Off (default On) |
| Start a new game | You are given no grenade and none are scattered. A grenade you already carry still works in the hand | Grenades: Off (default On) |
| Shoot a barrel | Doom's own barrel death, unchanged | Barrels: Off (default On) |

<p align="center"><img src="../design/readme_art/mods/grenade_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/grenade/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
Options > Customize Controls > RSQ Grenade

| Key | Default bind | Command |
|---|---|---|
| Quick Grenade | Axis8Plus | `rsqgn_quickthrow` |
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/grenade_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/grenade/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Grenade

| Option | Default | What it does |
|---|---|---|
| Blast Quality | Fancy | Cheap: the fire bloom, embers and the bits thrown up from slime, lava, blood and water are light particles, and at most 8 blasts light the room. Fancy: every blast in full. |
| **Grenades** | | |
| Grenades in Levels | On | Extra grenades scattered next to each map's items. |
| **Throwing** | | |
| Pin With Your Teeth | On | Bring the grenade to your mouth and hold fire to pull the pin with your teeth. |
| Grenade Types | All Types | All Types: alt fire cycles all nine kinds. Frag Only: just the frag. |
| Shoot Grenades | On | Shoot a thrown grenade to set it off. Skeet it in the air. |
| Quick Grenade | In Hand | The kind the Quick Grenade key throws, whatever kind is in your hand. In Hand: the kind your hand is on. |
| Test and Debug | (page) | Brutal Doom tie-ins, grenade kinds, barrels, throw numbers and the debug log. |
| Reset All | (button) | Puts every RSQ Grenade setting back to its default. Asks first. |

<details><summary>RSQ Grenade: Test And Debug (62 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Basics** | | |
| Grenades | On | Turns the whole grenade on or off (the barrels have their own switch). |
| Start With | 3 (0 to 8) | How many grenades you start with in a new game or after dying. |
| Quick Grenade | On | The Quick Grenade key (or, with BD22 VR loaded, its Toss Grenade key) throws one, as Brutal Doom throws. |
| Quick Grenade Key | (key) | The key or button that throws a quick grenade. Default: modifier + right stick up (Axis8Plus), when nothing else holds it. |
| Barrels | On | Our barrels, with a blink and one of the new explosions; off leaves the stock barrel. |
| Grenade Explosion | New | The grenade's blast art: the new pixel-art blast or the original; the damage is the same. |
| Explosion Color | Normal | The color of barrel and grenade blasts (Room Complement needs Glow In The Dark, Kill Color RSQ Monsters). |
| Explosion Lights | Full | The light each blast casts: none, one flash, or stepped. |
| **Grenades** | | |
| Replace BD Grenade | On | On, this grenade runs with Brutal Doom VR loaded and its own grenade stands down. |
| Singles a Map | 4 (0 to 16) | At most this many single grenades scattered a map. |
| Packs a Map | 2 (0 to 16) | At most this many packs of three scattered a map. |
| Your Fire Burns You | Auto | Whether the Incendiary's burning ground hurts players (Auto: yes with Brutal Doom). |
| Alt Fire Changes Type | On | The holding hand's alt fire cycles the grenade kinds. |
| **Throw** | | |
| Fuse | 3 (0.5 to 10) | Seconds from the spoon flying off to the blast. |
| **Flight** | | |
| Floor Bounce | 0.5 (0 to 0.9) | Speed kept off a floor. |
| Wall Bounce | 0.25 (0 to 0.9) | Speed kept off a wall. |
| Ground Drag | 0.82 (0.3 to 1) | Drag per tic on the floor (1 is ice). |
| **Shooting** | | |
| Shot Reach | 0.35 (0.1 to 0.35) | How near a shot must pass a thrown grenade to set it off. |
| **Teeth** | | |
| Mouth Reach | 0.15 (0.05 to 0.3) | How close to your mouth the grenade must come to count as at your mouth. |
| Hold | 12 (2 to 40) | Tics it must stay at your face. |
| **Barrels** | | |
| Barrel Explosion | Random | Which explosion a barrel plays, or a random one each time. |
| Barrel Sound | Test Candidate | The barrel blast's sound set. |
| Replace BD Barrels | On | Our barrels replace Brutal Doom's barrels too. |
| Barrel Explosion Size | 2 (0.5 to 4) | The size of the barrel blast's art (the look only). |
| Barrel Blast Radius | 1.5 (1 to 3) | The barrel blast's reach. |
| Debris | 1 (0 to 1) | How much of each blast's debris is thrown. |
| **Chains** | | |
| Chain Escalation | On | Each barrel down a chain blows bigger and blinks shorter. |
| Chain Mega Every | 3 (0 to 10) | Every Nth barrel down a chain is the mega blast (0 never). |
| Mega Explosion Size | 0.6 (0.25 to 1.5) | Size of the mega blast; the mushroom mega is half again as big. |
| Chain Mushroom Every | 5 (0 to 10) | Every Nth barrel down a chain is the mushroom mega (0 never). |
| Screen Kick on Chains | On | A small short quake from the third link of a chain up. |
| Big Blasts Outdoors Only | Off | With no sky above, a barrel never plays the big explosions. |
| Fit Blasts to the Room | On | Barrel blasts slide away from walls and shrink to fit the room, big ones included. |
| **Explosions** | | |
| Grenade Sound | Kinetic | The grenade blast's sound set. |
| Ceiling Fit | All Mods | Keeps explosion art from poking through the ceiling, for this mod or every mod. |
| BD Launchers | On | Brutal Doom's rocket and grenade launcher shots go off with our blast. |
| Effects Cap | 600 (100 to 2000) | Most explosion effects alive at once; past it a blast shows its first tic only. |
| **Extra Blast Looks** | | |
| Barrel Ring and Chunks | On | Half of barrel blasts also throw a floor shockwave ring and seven hot chunks. |
| Frag Chunks | Off | Half of frag blasts also throw six hot chunks that grow as they fly. |
| Incendiary | On | Half of incendiary blasts also get a fire column, a ring of burning fuel and burning globs. |
| Freeze | On | Half of freeze blasts also get a cold-snap ring, frost and a crown of crystals that shatter. |
| Impact | On | Half of impact blasts also get a hit-stop, a streak star, shock rings and rubble. |
| Stun | On | Half of stun blasts also get jumping pixel lightning and two pulse rings. |
| Smoke | On | Half of smoke blasts also get a burst, low rolling puffs and a hissing column. |
| Flash | On | Half of flash blasts also get a hard pixel star, eight rays and a negative afterimage. |
| Charm | On | Half of charm blasts also get pink twinkles spiralling up and two slow pink rings. |
| Infight | On | Half of infight blasts also get anger marks, green arcs and two fast green rings. |
| **Contexts** | | |
| Contexts | On | The room changes a blast (the rows below); off, every blast is as in the open. |
| Wall | On | Near a wall the blast fans along it and leaves a scorch. |
| Low Ceiling | On | Under a low ceiling fire and smoke roll along it. |
| Open Sky | On | Under open sky a taller column and standing smoke. |
| Water | On | Fully under water: a white flash, bubbles and silt, no fire. |
| Liquid Floors | On | On nukage, lava or blood: a crown of drops, waves and a stain. |
| Chain | On | A barrel set off by another barrel's blast is a link in a chain. |
| Crowd | On | A blast that kills 3 or more bursts each of them (its slow motion is RSQ SlowMo's). |
| **With other mods** | | |
| Only in Slow Motion | Off | Needs RSQ SlowMo: thrown grenades can be shot only while the world is slowed. |
| Faster in Slow Motion | Off | Needs RSQ SlowMo: in slow motion a thrown grenade runs faster than the world. |
| Slow Motion Speed | 0.5 (0 to 1) | Needs RSQ SlowMo: how far from the world's speed up to real speed a thrown grenade runs in slow motion. |
| Skeet Slow Motion | On | Needs RSQ Gun Bonsai VR's Skeet Window: its slow motion after a throw. |
| Neon Room Color | On | Needs RSQ Grapple's Neon Crescent: it takes the room's Glow In The Dark color; off keeps it pink. |
| Debug Log | Off | Logs the pin, fuse, flashes, throw and scatter to the console. |
| Reset All | (button) | Puts every RSQ Grenade setting back to its default. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/grenade_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/grenade/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| RSQ SlowMo | A thrown grenade, its fuse and every blast effect run at the world's slowed speed (a thrown grenade at real speed when SlowMo's own-missiles setting is off). Eight tics after a Quick Grenade leaves, this mod asks SlowMo for 1.5 seconds of slow motion and sends `rsqgn_quickslowmo` so SlowMo's own Quick Grenade row decides. With Gun Bonsai VR's Skeet Window learned it asks the same way after a hand throw and sends `rsqgn_skeetslowmo`. Getting up from SlowMo's DOWN gives one grenade |
| RSQ Gun Bonsai VR | The grenade levels like a gun: thrown grenades, bomblets and type blasts are credited to it (`claim`). Nothing else is asked of it (its upgrades went 2026-11-25, the reads 2026-12-07): every grenade type is yours and Freeze, Stun and Flash use this mod's own freeze and stagger |
| RSQ Score | Sticky, Freeze, Stun, Flash, Smoke, Charm, Infight and fire touches are reported to Score. Score can ask a thrown grenade whether its pin was pulled by teeth, whether it was shot in the air, whether an Impact burst on touch, how long it cooked, and which player turned a monster |
| RSQ VisualRewards | "No grenades" is shown as its toast. When the type changes, the new type's name pops on the grenade in the hand |
| RSQ Gun Cards | The grenade carries the small off hand card's models. This mod answers the seconds left on a cooking grenade for the card (`fuse.count`, `fuse.amber`) |
| RSQ Wheel | This mod answers the Wheel's questions for its fan of grenade types: which types you own, which is in hand, each one's name and colour, and sets the type the Wheel picks (not while a grenade cooks). While the Wheel is open it eats the Quick Grenade key and +user1 (the Wheel's own code) |
| RSQ Tactical Rig | The Rig's grenade spot, on the front of the belt on the main hand's side, mirroring the ammo pouch, hands out this grenade to the main hand; the off hand never takes it there (the Rig's own code, by class name). This mod answers the color of the type in your hand, which the Rig asks for that spot. A grenade in the off hand is handled like one in the main hand |
| RSQ Glow In The Dark | Explosion Colour: Room Complement tints blasts opposite the room's glow. The Neon Crescent takes the room's glow colour |
| RSQ Monsters | Explosion Colour: Kill Colour tints a blast with the tier colour of the strongest monster it kills |
| RSQ Grapple | Its air spike asks this mod for the Neon Crescent barrel blast at the impact (128 damage, the barrel's reach), credited to the player |
| BD22 VR Reloaded | With Replace BD Grenade on (default) this grenade runs and that pack stands its own down; off, this mod hands out and scatters nothing and Quick Grenade does nothing, but a grenade already in your hand still works. Its "Use RSQ Grenade Instead" setting counts as on too. Its under-barrel launcher asks this mod to cycle the type, for the type's damage share and name, and to burst the round as a grenade of that type. A revive gives Brutal Doom's GrenadeAmmo while that pack's grenade is in charge |
| Brutal Doom | The grenade is added to slot 9 behind Brutal Doom's own five. Our barrels replace its barrels too (Replace BD Barrels, default On). Its rocket and grenade launcher shots go off with this mod's blast art (BD Launchers, default On). Your own Incendiary fire burns you (Your Fire Burns You: Auto) |
| Any mod with explosions | Ceiling Fit: All Mods (default) keeps other mods' explosion art under the ceiling, found by words in the class name (explo, boom, blast, nuke, mushroom, fireball, flame, flare, smoke, burst, kaboom) |

<p align="center"><img src="../design/readme_art/mods/grenade_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/grenade/limits.gif" alt="Limits" height="44">

- Out of VR no hand is read: the pin cannot be pulled and the grenade in the hand cannot be thrown. Quick Grenade still works.
- Buttons read: primary and secondary fire on the grenade hand, primary fire on the other hand, the Quick Grenade key and, with BD22 VR Reloaded loaded, +user1. No grip, Use button or stick is read.
- The other hand's primary fire is still that hand's own trigger: a gun in it fires when you take the ring.
- With the pin out and no fire held, nothing happens: the spoon only flies when fire on the grenade hand is let go.
- Nothing catches or bats a thrown grenade back: with no grenade in a hand, the hands are not read at all.
- There is no separate underhand roll: a low or level release leaves as the hand moved. Only the upward angle is capped.
- A thrown grenade cannot be shot in its first 6 tics, a punch or other melee attack never sets one off, and a grenade in a hand cannot be shot.
- The blast hurts the player who threw it.
- A Quick Grenade flies with Brutal Doom's numbers (gravity 0.7, floor bounce 0.6, wall bounce 0.3), not the Flight rows.
- A hand further than 96 units from your body throws from your body; a hand pushed through a wall throws from where the wall stops it.
- A new map starts with the pin back in and nothing used. The grenade type you picked is kept. Grenades are not scattered again on a saved game or a hub map you come back to.
- Only the classes ExplosiveBarrel and ExplosiveBarrel1 are replaced; the Barrels rows apply to barrels that spawn after the change.
- The mega blast and the mushroom mega play only on barrel chains. No grenade plays them.
- At most 8 explosion lights at once. Past the Effects Cap (default 600) a blast shows only its first tic.
- There is one key, Quick Grenade.

<p align="center"><img src="../design/readme_art/mods/grenade_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/grenade/credits.gif" alt="Credits" height="44">

The full list, with every file and licence, is in **CREDITS.txt**.

- **presidentkoopa:** the handling, from his Brutal Doom 22 VR Reloaded grenade and his RS_Grenade (the teeth, the
  flight); RS Combat FX.
- **UAC Survival Pack** by JohnnyDoom (its grenade by Froon, Saegiru and Pa1nki113r): the sounds, the pickups, the
  original explosion, the ammo rules and the scatter.
- **Gomuz:** the grenade model.
- **Reactorcore** (Explosion Spriteanim Sheet Minipack), **Magma MK-II** (Rufaswan's sheet), **Sergeant Mark IV**
  (Meatgrinder's blood, via RSQ Monsters): explosion art.
- **QuestZDoom** (Emawind and Team Beef): the engine and its VR hand API.
- End of Starchild: the barrel death's timing, as a reference only (none of its art, sound or code).

Written from the code at commit 0252337bd, 2026-11-27.
