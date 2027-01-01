# HANDOFF: RSQ Gadgets, 2026-12-24. ONE PAGE

**THE OWNER, 2027-01-01 16:50: "this isn't for us but all the gadgets need redesign they're not good." For the next lane that takes the gadgets: ALL of them, their shapes, begin with him and not with these meshes.** The same day the small black glove was taken off them (Avatar/tools/no_small_glove.py).

**State: RE-FORGED, COMPILES, EVERY GADGET RUN ONCE ON THE 17.3 RIG** with Grenade, Avatar, FnF, Whip and Saber. NOT WORN. NOT HEARD (no sound on the rig).
Mended after that run and not run again: the burner's fire thinned (it was a white wall), more monsters come to the car (none did in the scene).
2026-12-24, 18:32, NOT RUN: **the Beacon and its marine are OUT** (his word: "no beacon"; the partner is RSQ Companion). And the sentry and the held tool keep their sprite numbers (each was a
search of all sprite names every tic). **EVERY GADGET KEEPS ITS PARTS APART** (his word: "we need to manipulate them all"): never join the surfaces of a gadget to save draws.
2026-12-24, evening, NOT RUN: **three more for the other hand** (hand.zs OTHER HAND: PULL, PUSH, TWIST). Clamp mine: arms pulled open, it jumps 110 units. Laser mine: battery pushed in, 640 units and half the time.
Burner: ring twisted 35 degrees, 150 units and half the time, twist again for back. Poses: `forge_in.py` `poses`, held on sprites QGJ? R S U. The clamp mine now also SHUTS on its monster. Every number is Claude's.
Not done, asked of him: hazard ball, decoy, stingers. TWIST reads AttackRoll and OffhandRoll: never tried on his PC.
NOT SEEN in the game: the flashlight and the flare gun in the Avatar's hand (the scene could not force them out; same way of drawing as the whip's, which was seen).

His words: "reforge them with posed hands so they cooperate with our avatar, and make them interactable more"; turrets "modularity ... when i want to expand them alter, and
on-item displays"; "sounds and visuals from RS COMBATFX AND RS BALLISTICS, or FnF or Lightsaber or whip", "or RSQ LabFX Hits / Guns".

## Where things live (`zscript/rsqga/`)
| Gadget | Class `RSQGA_` | In the world | Script |
|---|---|---|---|
| Three sentries | `SentryGun` (cannon), `SentryHeavy`, `SentryLight` | `SentryOut` + `SentryHead`, `SentryBarrel`, `Figure` | `turret.zs` (numbers, sections), `sentry.zs` |
| Snap-on heads | `HeadMissile`, `HeadFlame`, `HeadShock`; `HeadGun` is only what comes back off a sentry | on the sentry | `sentry.zs` |
| Four mines | `Mine`, `MineArms`, `MineTrip`, `MineBall` | `MineOut`, `MineOutArms` ... | `mine.zs` |
| Car | `Car` | `CarOut` | `car.zs` |
| Burner, scanner | `Burner`, `Scanner` | `BurnerOut`, nothing | `burner.zs`, `scanner.zs` |
| The rest | `Decoy`, `Shield`, `Teleporter`, `Emergency`, `Swarmers` | | `decoy.zs`, `shield.zs`, `pad.zs`, `weapon.zs`, `swarm.zs` |

- **Both hands**: `hand.zs`, section OTHER HAND. What each does with it: the `PullsApart`, `Opens`, `Smacked`, `BothHands`, `HeldUp` answers in `weapon.zs`.
- **A new turret**: a class of `RSQGA_Turret` (it is found by itself) and a tool of `RSQGA_SentryTool`. **A new part**: a class of `RSQGA_SentryPart`, bolted on with
  `RSQGA_SentryOut.Bolt`; joints are top, side, under, magazine, barrel (`forged.zs`, measured by the forge). No part but the barrel exists yet.
- **The meshes**: RS_Forge2 `examples/gadgets` makes and bakes, `tools/forge_in.py` brings them in (skins, world, held, both hands, MODELDEF.forged, icons);
  how each is held is `tools/forge/table.py`; the fingers close by themselves (`tools/forge/holds.py`). GENERATED, never edit: MODELDEF.forged, GLDEFS.forged,
  RSQAVHND.txt, forged.zs. FnF, Saber and Whip: `tools/forge/others.py` (it wants the OLD meshes, from git before this commit, in the folder OLD).
- **Sounds and effect pictures**: `tools/wells.py`. **The looks** (burn, glitch, red, overdrive): `tools/looks.py`, `shaders/rsqga/RSQGA_Look.fp`.
- **The test scene**: `tools/rigscene/run.sh <doom2.wad> <pack> <scratch folder>`, EXTRA the other packs. The car is first: the console pushes the stick at a set time.

## Decided by him
Three separate sentries. Four mines, separate uses; the laser must end. Car: driven, chased as a curiosity, things on its roof. Scanner: a battery, then dead. Burner: the green
clamps, 30 s. Shield and pad: his picks. The whip's chain and star are not touched; its claw is the POMMEL. Swarm look is a toggle. All are one-use.
Heads fired from the fist, manning the sentry: "nothing for now". No wrist twist aiming. Start kit once, at a new game. Drops off.

## Claude's, for him to change
Every number (`turret.zs`, constants at the head of each class). A quarter metre hand to hand for the other hand (`NEAR_IT`), 38 cm at the remote.

## Not known
- How any of it feels, first of all the two-handed things.
- Both GRIPS on the car's remote: the engine then aims from hand to hand (`WF_TWOHANDSTABILIZED`); a second picture lies along that line (`along`, sprites QGJ?). Not run.
- On the Quest's bindings the gun hand's grip IS alt fire. With a gadget in the hand and nothing in reach it sets off what is out; the car's remote ignores it.
- RSQ Arcade Systems sells all nineteen (`gadgetmachine.zs` WARE and COST, 750 to 2000; the bar's register asks the same prices; a knock turns the shelves). Not run.
- `menutool.py check Gadgets` wants a Test and Debug page. It did before this too.

## Next
His headset.
