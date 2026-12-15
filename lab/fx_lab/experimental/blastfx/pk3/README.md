# RSQ BlastFX (experimental)

Explosions, tier gore, chain deaths and the DOWN revive, Doom-flavoured and made for Brutal Doom 22 and our BD22
weapons. Looks only: nothing here changes damage, health or time. It adds to Brutal Doom's own fire and gore and never
removes or moves any of it.

Load it after the series pk3s. It also works alone.

## How to see it

Turn **Showcase** on (Options > Radiant Silvergun Options > RSQ BlastFX) and stand in a room. Every 10 seconds, near
you: a blast, a tier monster's death burst (the next tier each time), a chain death, then a DOWN that runs 4 seconds
and a revive (every fourth time the DOWN fails instead). Turn Showcase off to play normally.

## Options

All On / Off. All on except Showcase.

| Row | What it does |
|---|---|
| BlastFX | The whole add-on. |
| Showcase | Plays everything by itself near you every 10 seconds. |
| Bigger Fire | The blast's own frames, layered round it: a big core and 3 to 8 more, each playing at Doom's own pace, staggered so the fire rolls for half a second. Bigger blasts (grenades, nukes) get more. |
| Embers and Sparks | Embers that arc and fall in Doom's fire colours, and a few fast white-hot sparks. |
| Smoke | Dark smoke rising after the fire. |
| Heat Shimmer | BlastFX's own fire copies ripple in their own heat. Brutal Doom's explosions draw as they always do. |
| Fire Flash | The view flashes white, yellow, orange, red after a blast close to you. Colour only. |
| Tier Gore | Blood and gibs from a tier monster take its colour (its dark-to-light kept) and, for 2 seconds, its power: Green acid fizz, Blue sparks, Purple plasma, Cyan ice, Brown medic motes, Yellow fire, FireBlu both fires, Gray stone dust, Red heavy spray, Abyss void wisps, Black smoke, White gold glints. Common gore is left alone. |
| Tier Death Burst | A tier monster dies in a burst of its power and a flash of Doom's teleport fog in its colour. Higher tiers burst bigger. |
| Chain Death | Red tier and up, Bosses and RSQ Miniboss's Boss go up in 7 blasts walking up the body, each with a puff of the tier's power. |
| DOWN Heartbeat | While you are DOWN (RSQ SlowMo) the view drains toward Doom's pain red and beats like a heart, once a second, twice a second in the last 3 seconds. A fail goes to black and red. |
| Revive Burst | Getting up: Doom's soulsphere rises in front of you (the megasphere at SlowMo's top tier), item fog plays in a ring round you, blue and white motes stream up, and the view flashes soulsphere blue, white, then Doom's bonus gold. |

## Which blasts and gore it finds

By behaviour and by name, so any mod's blasts count:

- **Blasts:** a barrel dying, an explosive missile going off (a rocket or grenade, or anything named rocket, grenade,
  bomb, nuke or explo), and anything hurt by explosion damage.
- **The fire's art:** read from the explosion actor that went off, else the missile's own death frames, else Doom's
  rocket and barrel frames. Under Brutal Doom 22 that means BD22's own fire.
- **Gore:** the hurt monster's own blood class, or anything named blood, gib, guts, meat and so on, spawned at it.

**The class table** (`RSBXDATA.txt`) names classes outright: `explosive`, `barrel`, `art`, `gore` and `big` (always a
chain death). Any pk3 can carry its own RSBXDATA lump. A class that is not loaded is skipped. It ships with Doom's own
classes and two BD22 VR Reloaded blasts (FragGrenadeExplosion, NuclearExplosion). Brutal Doom 22's own classes go in
once they are read from brutal22test6.pk3.

## Works with

| Mod | What it reads (by name) |
|---|---|
| RSQ Monsters | each monster's tier (`RSQMN_RosterService` "tier") |
| RSQ SlowMo | DOWN, its clock, revive and fail (`RSQSM_Service` "down", "down.left"; it tells this mod "down.up" with the tier, "down.fail") |
| RSQ Miniboss | the Boss (`RSQMB_Service` "wasboss") for chain deaths |
| RSQ Glow In The Dark (experimental) | nothing; its walls and floors react to blasts and DOWN on their own |

## Limits

- Heat Shimmer covers Doom 2's explosion, fireball and fog frame names. BD22 art under other names gets every other
  effect.
- A tier colour on true-colour gore bands a little (the engine's palette translation).
- No dynamic lights.
