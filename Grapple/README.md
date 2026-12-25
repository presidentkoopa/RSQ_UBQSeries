<p align="center"><img src="../design/readme_art/mods/grapple_title.gif" alt="RSQ Grapple"></p>

# RSQ Grapple

Throw a hook at a wall, a ledge or a ceiling and fly to it.

Hook a monster and you fly at it instead. Kick it, launch off, and hook the next one before you land.

**[Download RSQ_Grapple.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Grapple.pk3)**. It needs no other mod.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/grapple/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [How to play](#how-to-play)
3. [Keys](#keys)
4. [Options](#options)
5. [Works with](#works-with)
6. [Limits](#limits)
7. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/grapple/overview.gif" alt="Overview" height="44">

A hook on a chain, fired from one hand with one key. Hook a wall and you are thrown toward it, and if the throw brings you to the lip of a ledge you are snapped up onto it; hook a monster and you fly to it, kick it, and are thrown back up into the air, where you can hook the next one. There is no rope to hold: every bite is one move, then the claw lets go.

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/grapple/how-to-play.gif" alt="How to play" height="44">

| Do this | What happens | Needs |
|---|---|---|
| With RSQ Gun Bonsai VR's Expanded Gun Bonsai on: take Hang Time | Each kick's slow motion lasts 0.2 s longer a level. Off, or without Gun Bonsai VR, nothing changes | RSQ Gun Bonsai VR, Expanded Gun Bonsai |
| Press Fire Hook (you bind it: Customize Controls > RSQ Grapple) | A claw flies from the hook hand (the main hand by default) along the line a gun in that hand would fire, 40 units a tic, out to 1024 units (about 30 m). It bites the first wall, floor, ceiling or live monster it reaches | Hook Hand: Main Hand (default), Firing Line: On (default), Range (default 780) |
| Let go of Fire Hook | Nothing. The hook is one press | |
| Hold the hook hand out while the hook is ready | A small dot sits where the claw would bite: cyan on the world, gold on a monster | Aim Dot: On (default Off) |
| Hook a wall, floor or ceiling | One shove toward the bite is added to your speed, harder the farther away it is and upward when it is above you. The claw stays shut 16 tics, then comes back | |
| Hook the face of a step within 40 units under its top, or the top of a floor too high to step onto | The same throw as a wall. If the throw brings you to that ledge's lip (your feet no more than 40 units under its top, in the air or still sliding from the throw), you snap up and onto it in 9 tics (about a quarter second), a little in from the edge, still heading the way you were going. If the throw falls short, you just fall | Ledge: Floor Tops Count: On (default) for the top of a floor |
| Get thrown by a wall or floor bite into any other ledge's lip along the way | The same snap onto it | |
| Reach a lip with no room to stand on top (the ceiling is too low, or something stands there) | No snap: you are left to the throw | |
| Hook a live monster | You fly straight to it. Arriving is a kick: 30 damage, it is knocked back and stunned, and you are thrown off it, away and about 1.5 m up | |
| Swing both hands down hard together while you are in the air | Nothing from the Grapple: the air spike is switched off (2026-12-15). With RSQ Melee and a fist in both hands the same swing is its Ground Pound in the air: it lands straight under you at twice its reach, damage and effects | RSQ Melee |
| Swing both hands down while you stand on the ground | Nothing | |
| Aim at the sky, or at nothing within reach | The claw comes back empty | |
| Press Fire Hook again while a claw is still flying | That claw is cancelled and a new one flies: one claw at a time | |
| Press Fire Hook while flying to a monster, snapping up onto a ledge, or while a spiked monster falls | Nothing: the press is ignored. A claw that arrives during any of them lets go and comes back | |
| Kick a second monster before you land | The kick counts up (2, 3, ...). Landing sets the count back to none | |
| Press Fire Hook in the air after a kick, before you land | You stop and hang where you are until the claw bites, then the bite plays as usual. If it reaches nothing you drop and the kick count ends | |
| Press Fire Hook again while hanging | Every claw you hang for is reeled in, you drop, and the kick count ends | |
| Press jump in the air after a kick, before you land | A double jump: up to about 1.5 m more, once for each kick. Up to five monsters in reach and in sight are marked | |
| Fire the hook in the air with a marked monster within 10 degrees of your aim | The claw turns to the marked monster nearest your line | Aim Assist: On (default) |
| Hook a marked monster | Its mark is taken off (and pays its time, see RSQ SlowMo below) | |
| Press jump in the air in any jump or fall | One double jump, up to about 1.5 m, until you land. Not under water, flying or with noclip | Double Jump Always: On (default) |
| Hold a gun with both hands and press Fire Hook | The claw flies down the steadied gun's line. Aim Trim is not applied | Firing Line: On (default) |
| Land | The kick count ends, the marks are cleared, and the double jump is yours again | |
| Die | The claw is removed and the kick count ends | |
| Press Fire Hook with Hook Hand set to Off Hand | The claw flies from the off hand and along its line | Hook Hand: Off Hand (default Main Hand) |
| Move Aim Trim Sideways or Aim Trim Vertical | The claw's line and the dot turn left or right, up or down, by up to 15 degrees | Aim Trim Sideways, Aim Trim Vertical (default 0) |
| Press Fire Hook with Firing Line off | The claw follows the hand's own yaw and pitch instead of the gun's line; two-handing, it flies where you look | Firing Line: Off (default On) |
| Move Range | The claw reaches that far, and the dot, the double jump's marks and Aim Assist reach as far | Range (default 1024, 256 to 2048) |
| Type `netevent rsqgr_fire` in the console | The hook fires from the hand as it is now, the same as the key | |

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/grapple/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
Options > Customize Controls > RSQ Grapple

| Key | Default bind | Command |
|---|---|---|
| Fire Hook | none | `+rsqgr_hook` |
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/grapple/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Grapple

| Option | Default | What it does |
|---|---|---|
| Aim Assist | On | After a kick and a double jump, the hook snaps to the marked monster nearest your aim. |
| Double Jump Always | On | One double jump in any jump or fall, not just after a kick. |
| Aim Dot | Off | A small dot shows where the claw will bite. |
| Test and Debug | (page) | Aim trims, range and the debug log. |
| Reset All | (button) | Puts every RSQ Grapple setting back to its default. Asks first. |

<details><summary>RSQ Grapple: Test And Debug (9 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Basics** | | |
| Ledge: Floor Tops Count | On | Hooking the top of a platform too high to step onto marks it as your ledge: reach its edge on the throw and you snap up onto it. |
| Hook Hand | Main Hand | Which hand fires the hook. |
| Fire Hook | (key) | The key or button that fires the hook. |
| **Aim** | | |
| Aim Trim Sideways | 0 (-15 to 15) | Turns the claw's line left (+) or right (-) of the hook hand's, in degrees. |
| Aim Trim Vertical | 0 (-15 to 15) | Turns the claw's line up (+) or down (-), in degrees. |
| Firing Line | On | The claw rides the line a gun in the hook hand fires, its roll included. |
| Gun Bore | On | The firing line uses Brutal Doom VR's bore offset, as its guns and lasers do. |
| **Tuning** | | |
| Range | 1024 (256 to 2048) | How far the hook reaches, in map units. |
| Debug Log | Off | Prints every bite, kick and slow-motion event to the console. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/grapple/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| RSQ Wheel | While the wheel is open a press of Fire Hook is ignored |
| RSQ SlowMo | Each kick asks for slow motion: 1.5 s for the first, 0.3 s shorter for each next kick before you land, none from the sixth. The double jump after a kick adds 0.5 s. A marked monster you hook adds its mark's time (0.25 s near, 0.5 s far). An air spike's landing asks for its Grapple-Slam slow motion. A hang that ends without a bite shows "Chain Cancelled!" and you fall in slow motion until you land. Whenever the hook moves you, you move at full speed. Without it: no slow motion |
| RSQ Melee | A kicked monster gets Melee's chicks and stars for as long as it is stunned, and the kick shows Melee's hit burst in gold. Without it: a puff of gold particles and the stun alone |
| RSQ VisualRewards | "KICK!" (then "KICK! x2" ...) stands over the kicked monster, or over where it stood if the kick killed it. A marked monster carries "+0.25 sec" or "+0.5 sec". Without it: no word, and a mark is four small cyan dots turning over the monster's head |
| RSQ Miniboss | A kick on a guarded miniboss does not count, does not knock it back, stun it or ask for slow motion. You bounce off it all the same. A guarded miniboss is not air-spiked, in the fly-to or after the bounce |
| Brutal Doom VR Reloaded | With its muzzle handler running, the claw's line takes its guns' bore (3.85 degrees left, 3.36 up), so the hook lands where a gun in that hand would. Gun Bore: Off turns this off |
| Brutal Doom | Its head hitboxes, gibs and dying bodies are not bitten |
| RSQ Gun Bonsai VR | Nothing. No Grapple option is locked behind an upgrade |
| RSQ Grenade | Where an air spike lands, its Neon Crescent explosion is asked for, credited to you and sparing you. Without it: the blood, the flames and the shockwave only, and the spiked monster itself is not hurt |
| Any mod that asks | RSQ Grapple answers a service, `RSQGR_Service`, with the kick count, the best count and the kicks this map, what the hook is doing, the last events by name, and when a monster was last kicked. It answers only names that start `g2.`; every older name gets "no grapple" |

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/grapple/limits.gif" alt="Limits" height="44">

- There is no rope. Nothing in the code reads a grip, a trigger, alt fire, Use or a stick: the mod reads the Fire Hook key and the jump button and nothing else. You cannot hold on, climb, reel in or swing.
- One hand gesture does something: both hands swung down hard together, in the air, during the fly-to or just after a kick (the air spike). No other hand movement is read: you cannot yank a monster to you.
- The air spike itself deals no damage. The shockwave shoves and stuns; the damage is RSQ Grenade's explosion.
- A monster already standing on the floor is spiked where it stands: it lands at once.
- Fire Hook has no default bind.
- The claw bites only live, hostile monsters that count as kills (or bosses). It passes through items, barrels, decorations, corpses, friends and other players and bites the wall behind.
- The sky and a portal are a miss.
- Just after a menu closes or a level starts the game reports both hands at one point. A press then waits up to 10 tics for a real hand, and is dropped if none comes.
- Without a VR hand pose the claw leaves from just under your eyes and flies where you look, and there is no aim dot.
- A pull to a monster ends short, and you fall, if the monster dies first, if you make no headway for 6 tics (a wall in the way), or after 2 seconds.
- Under a low ceiling the kick-off and the double jump rise only as far as there is room.
- The aim dot does not show while a bite is playing or while you hang.

<p align="center"><img src="../design/readme_art/mods/grapple_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/grapple/credits.gif" alt="Credits" height="44">

The full list is in **CREDITS.txt**.

- **presidentkoopa:** the design (the off hand's hook and its three results, the kick-chain, the double jump
  and its markers, the air spike).
- **jpalomo** (*jp_grapple*): the hookshot this is rebuilt from: its feel (the claw's flight, the wall thrust, number for number, the
  23 m reach, its speed), its claw and chain art and its sounds. Kept unmodified in `jp_original/`.
- **id Software:** Doom II's flame (FIRE), read from the IWAD.
- **QuestZDoom** (Emawind and Team Beef): the engine and its VR hand API.

Written from the code at commit b95023e8e, 2026-11-27. The air spike's rows were added the same day, from the code as changed after that commit.
