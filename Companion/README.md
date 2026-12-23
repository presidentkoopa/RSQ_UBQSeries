# RSQ Companion

A second marine who goes through the map with you, for stock QuestZDoom 17.3. He wears RSQ Avatar's body: fifteen
pieces, arms and legs worked out every tic, no drawn frames.

<p align="center"><img src="renders/first_look.png" alt="The companion in the game: Doomguy, with the gauntlets, on Doom II MAP01" width="380"> <img src="renders/aiming.png" alt="He aims the shotgun at a Hell Knight: the butt in his shoulder, his left hand on the pump" width="380"></p>

**[Download RSQ_Companion.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Companion.pk3)**. It needs no other mod.

**Early. Nobody has worn it yet.** He follows, takes orders and fights. He does not lead or go DOWN yet, and nothing hurts him.

## What he does now

- **Follows you across any map.** He walks the way you walked. Only when that fails does he appear beside you:
  behind you where there is room, with no flash, so he is simply there when you turn.
- **Doors and lifts:** he opens a door that shut behind you and rides a lift after you. He never throws a switch,
  never opens a one-time door, never sets off a trap.
- **Locked doors:** he opens one only when you hold the key.
- **Teleporters:** he walks through after you.
- **Orders:** press Use on him and he stays where he is, a hand up. Use again and he nods and comes along, by the
  way you went.
- **Orders by hand**, in the headset, with an empty hand and the grip shut: a fist up over your eyes and he stays;
  draw the hand in to your chest and he comes along; hold an arm out at a place and he goes there, if he can see a
  straight way to it. If he cannot, he shakes his head.
- **He fights**, with Doom's shotgun (your own, from Vanilla Doom VR), by four rules:
  - Your target first: what you just hurt, then what is coming at you, then the nearest thing that is awake. He never
    wakes a monster.
  - Never through you: he holds his fire while you stand in his line, and steps aside until it is clear.
  - Your kills stay yours: he cannot finish a monster you hurt in the last five seconds, nor a boss.
  - A hit on a monster you cannot see does nothing, unless it is coming at you.
- **Orders on RSQ Wheel:** Stay Here, Come Along, Go Where I Point and Hold Fire are four things you carry. With RSQ
  Wheel they are on its ITEMS ring; without it, on the inventory bar.
- **Never in the way:** you walk through him and your shots pass through him. Nothing hurts him.
- **His body:** he stands and breathes, walks and runs with his arms swinging, turns his head to you, and holds a
  hand up while he waits on a door or a lift.

## Options

Options > Radiant Silvergun Options > RSQ Companion.

| Row | Default | What it does |
|---|---|---|
| Companion | On | Off: he is not there |
| Body | The Other One | Which marine he is. The Other One: whichever you are not wearing in RSQ Avatar (Doomguy without it). Marine, Doomguy, or Flat for the old sprite |
| He Fights | On | Off: no gun, and he shoots nothing |
| His Kills Are Yours | On | On: his hits count as yours (score, gold), and monsters he hurts come for you. Off: they are his, and monsters turn on him |
| Hand Orders | On | The three orders by hand |
| Command Items | On | The four orders as things you carry |
| Test and Debug > Console Log | Off | Writes what he does to the console |

## With other mods

- **RSQ Avatar:** he is the marine you are not. It does not need to be loaded: his body is in this pack.

## What was tested

On the test rig, with doom2.wad, doom.wad, TNT and Plutonia:

- Following, as a flat sprite: 24 maps for a minute each with no script error, and set tests of a door shut behind the
  player, a locked door with and without the key, a teleporter, a ledge and a lift.
- The 3D body in the game: both marines seen standing (the picture at the top is the rig's own frame).
- Use on him: he took the order to stay.
- The three orders by hand, given with the rig's left controller: stay; come along; "go there" to a place he could
  not reach, which he refused, and to a place he could, which he walked to.
- The catch-up, forced twice by a test pack: he arrived out of view both times and no flash was made.
- The fight: he shot an imp, zombiemen and a Hell Knight put in front of the player; with the player in his line he
  held his fire and stepped round; told to hold fire he shot nothing for 90 tics; the aim at his shoulder is the
  second picture at the top.
- The four order items, with RSQ Wheel loaded: each gave its order when used from the console.

- His walk, a drop off a ledge after the player, the hand up and the nod, seen in the rig's frames:

<p align="center"><img src="renders/walk_and_drop.png" alt="Seven frames from the rig: he walks toward the player, stands at a ledge, drops off it and walks on" width="760"></p>

**Not tested:** a headset, a Quest's speed; the order items taken from RSQ Wheel's ring by hand (they meet its rule for
the ITEMS ring; nobody has opened the ring on them); that his pellets never hurt you (the code skips you; the fight ran
with the player made invulnerable); the kill rules against a real fight of yours; a catch-up that has to land in
front of you.

- Single player only.

## Credits

[CREDITS.txt](CREDITS.txt).
