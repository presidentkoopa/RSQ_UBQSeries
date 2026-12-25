# RSQ Portal Gun

Two doors you shoot onto walls, floors and ceilings. One is the lab's, cold teal. One is Hell's, ember. Walk in one and come out of the other. So does everything else: monsters, rockets, bullets.

<p align="center"><img src="renders/in_the_hand.png" alt="The portal gun in the hand, from both sides, in the game"></p>

You look **through** a portal, not at a picture of one: lean, and you see round its edge.

**[Download RSQ_PortalGun.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_PortalGun.pk3)**. It needs no other mod. Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

## How to play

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

A portal needs a flat piece of wall, floor or ceiling about 1.5 by 2.3 metres. Where there is a little less it slides over to fit. Where there is none, it fizzles.

## Keys

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

## Options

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

## Limits

- A portal on a door or a lift shuts when the door or the lift moves. None stands on the sky.
- Two views are drawn again for two open portals, and one for the ring. View Through Portals and Window In The Ring are there for a map that slows down.
- A view through a portal is wide, not endless: at its very edge there is a night sky.
- What is part of a level's own scenery stays where it is. A Cyberdemon and a Spider Mastermind are too big for the hole.

## Credits

See **CREDITS.txt**.
