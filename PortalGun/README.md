<p align="center"><img src="../design/readme_art/mods/portalgun_title.gif" alt="RSQ Portal Gun"></p>

# RSQ Portal Gun

Shoot two doors onto walls, floors and ceilings. One is the lab's, cold teal. One is Hell's, ember. Walk in one and come out of the other. So does everything else: monsters, rockets, bullets.

You look **through** a portal, not at a picture of one. Lean, and you see round its edge.

**[Download RSQ_PortalGun.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_PortalGun.pk3)**. It needs no other mod. New, and not yet played in a headset.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/portalgun/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [How to play](#how-to-play)
3. [Keys](#keys)
4. [Options](#options)
5. [Works with](#works-with)
6. [Limits](#limits)
7. [Tested and not tested](#tested-and-not-tested)
8. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/portalgun/overview.gif" alt="Overview" height="44">

A gun of its own, on key 7 with your energy guns. It has no ammo and never runs out. The trigger puts up the lab's portal, alt fire Hell's, and the two are always a pair: whatever goes into one comes out of the other, turned to face out of it, at the speed it had.

The view through a portal is real depth, worked out for each eye by itself, so you can lean and look round the edge. All of it is script and shaders on the stock engine.

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/portalgun/how-to-play.gif" alt="How to play" height="44">

| Do this | What happens |
|---|---|
| Start a map | You have the portal gun, on key 7 |
| Trigger | The lab's portal, where the gun points |
| Alt fire | Hell's portal |
| Reload | Shuts both |
| Walk into one with both open | You come out of the other, facing out of it, as fast as you went in |
| Step on one in the floor | You drop out of the other |
| Look at the ring on the gun | It shows what your last portal sees |
| Look at the two lamps at the back | Which portals are open |

A portal needs a flat piece of wall, floor or ceiling about 1.5 by 2.3 meters. Where there is a little less it slides over to fit. Where there is none, it fizzles.

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/portalgun/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/portalgun/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Portal Gun

| Option | Default | What it does |
|---|---|---|
| Start With It | On | Every game and every map: you have the portal gun, on key 7 with your energy guns. |
| **What Goes Through** | | |
| Monsters | On | Monsters walk in after you, and can walk out behind you. Off: only you, shots and things. |
| Bullets | On | Bullets that hit a portal leave the other one. Yours and theirs. Rockets and fireballs always do. |
| **Picture** | | |
| View Through Portals | Sharp | How sharp the view through a portal is. If the game slows down with two portals open, take Medium or Light. |
| Window In The Ring | On | The ring on the gun shows what your last portal sees. Off: a night sky, and one view less to draw. |
| Test and Debug | (page) | The debug log. |
| Reset All | (button) | Puts every RSQ Portal Gun setting back to its default. Asks first. |

<details><summary>RSQ Portal Gun: Test And Debug (1 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| Debug Log | Off | Writes every portal, shot and trip to the log. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/portalgun/works-with.gif" alt="Works with" height="44">

- **RSQ Avatar:** its hand holds the gun.
- **Everything else:** it needs no other mod. On the test rig it has been loaded together with Avatar, Gadgets, Ballistics, Distance Grab, SlowMo, Wheel, Companion, Controls, Whip and Monsters. That was loading, not playing.

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/portalgun/limits.gif" alt="Limits" height="44">

- A portal on a door or a lift shuts when the door or the lift moves. None stands on the sky.
- Two views are drawn again for two open portals, and one for the ring. View Through Portals and Window In The Ring are there for a map that slows down.
- A view through a portal is wide, not endless: at its very edge there is a night sky.
- What is part of a level's own scenery stays where it is. A Cyberdemon and a Spider Mastermind are too big for the hole.
- Through a portal you see yourself as Doom's flat marine, not as your RSQ Avatar body.
- RSQ Companion's Rip has not been watched near a portal. He does not see or shoot through one.

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="tested-and-not-tested"></a><img src="../design/readme_art/heads/portalgun/tested-and-not-tested.gif" alt="Tested and not tested">

- **Run on the test rig, on Doom II's first map:** both portals and closing them; walking through on walls, floors and ceilings; bullets, a rocket and an imp going through; the Avatar's hand on the gun; the menu.
- **Not tried yet:** a headset, how fast it runs on a real PC, the off hand, left-handed play, saving with portals open, two players, a flat screen. Nobody has heard its sounds.

<p align="center"><img src="../design/readme_art/mods/portalgun_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/portalgun/credits.gif" alt="Credits" height="44">

- **RSQ Portal Gun**: PresidentKoopa, coded by Claude.
- **The gun:** modeled and painted with RS Forge 2. Its own shape and pictures.
- **The code and the portals:** written for this mod. No code, model, picture or sound from any other portal mod is in it.
- **The sounds:** recordings from RS CombatFX and RS Ballistics.
- **The hands on the gun:** RSQ Avatar's.
- **The idea of a gun that makes doors:** Narbacular Drop and Portal (Nuclear Monkey Software, Valve).
- **QuestZDoom:** Emawind84 and Team Beef.

The same list is in [CREDITS.txt](CREDITS.txt).
