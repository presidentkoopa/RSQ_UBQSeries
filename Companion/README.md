# RSQ Companion

A second marine who goes through the map with you, for stock QuestZDoom 17.3. He wears RSQ Avatar's body: fifteen
pieces, arms and legs worked out every tic, no drawn frames.

**[Download RSQ_Companion.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Companion.pk3)**. It needs no other mod.

**Early. Nobody has worn it yet.** He follows, and stays when told. He does not fight, lead or go DOWN yet.

## What he does now

- **Follows you across any map.** He walks the way you walked. Only when that fails does he appear beside you.
- **Doors and lifts:** he opens a door that shut behind you and rides a lift after you. He never throws a switch,
  never opens a one-time door, never sets off a trap.
- **Locked doors:** he opens one only when you hold the key.
- **Teleporters:** he walks through after you.
- **Orders:** press Use on him and he stays where he is, a hand up. Use again and he nods and comes along, by the
  way you went.
- **Never in the way:** you walk through him and your shots pass through him. Nothing hurts him.
- **His body:** he stands and breathes, walks and runs with his arms swinging, turns his head to you, and holds a
  hand up while he waits on a door or a lift.

## Options

Options > Radiant Silvergun Options > RSQ Companion.

| Row | Default | What it does |
|---|---|---|
| Companion | On | Off: he is not there |
| Body | The Other One | Which marine he is. The Other One: whichever you are not wearing in RSQ Avatar (Doomguy without it). Marine, Doomguy, or Flat for the old sprite |
| Test and Debug > Console Log | Off | Writes what he does to the console |

## With other mods

- **RSQ Avatar:** he is the marine you are not. It does not need to be loaded: his body is in this pack.

## What was tested

On the test rig, with doom2.wad, doom.wad, TNT and Plutonia, as a flat sprite: 24 maps for a minute each with no
script error, and set tests of a door shut behind the player, a locked door with and without the key, a teleporter,
a ledge and a lift.

**Not tested:** Use on him (it compiles; nobody has pressed it), the 3D body in the game (it compiles, the map starts, and it was drawn outside the game from the
same models: `docs/body_drawn_0.png`), a headset, a Quest's speed, any mod loaded beside it.

- Single player only.

## Credits

[CREDITS.txt](CREDITS.txt).
