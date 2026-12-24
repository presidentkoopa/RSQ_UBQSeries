# HANDOFF: RSQ Gadgets, 2026-12-24. ONE PAGE

**State: REBUILT, COMPILES, RUN ONCE ON THE 17.3 RIG WITH EVERY CHECK PASSED (41 of them). NOT WORN. NOT HEARD (the rig had no sound).**
Run again with the head at 1.6 m (the first runs had it on the floor, a missing pair of quotes in run.sh): 41 of 41. At 800 pixels the rig draws some 10 frames a
second and three of the timed checks fail; that run was for the pictures (`renders/`, in the README).
Only RSQ Gadgets on doom2.wad was loaded: nothing was run beside Wheel, Tactical Rig, Distance Grab, Ballistics or Arcade Systems.

His words, 05:48: "i authorize a total rebuild of all of these. i encourage you to have fun, be a vr game designer, lean into one-use items (they are
doom pickups, after all. infiniote use of these will break the game badly), look at RSQ FXLab both Hits and Guns".

## What they are, and where they live
All of it is in `Gadgets/`. Scripts are in `zscript/rsqga/`, meshes and skins in `models/rsqga/`. The pack is `pk3/RSQ_Gadgets.pk3`.

| Gadget | Class (spawn or give this) | In the world | Script | Meshes (`.md3`) |
|---|---|---|---|---|
| Sentry gun | `RSQGA_SentryGun` | `RSQGA_SentryOut` (+ Yoke, Head) | `sentry.zs` | case, sentry_base, sentry_yoke, sentry_head, sentry_barrels, sentry_flash |
| Its heads | `RSQGA_HeadGun`, `HeadMissile`, `HeadFlame`, `HeadShock` | on the sentry | `sentry.zs` | floor_gun, sentry_missile, sentry_flame, sentry_shock |
| Holo decoy | `RSQGA_Decoy` | `RSQGA_DecoyOut`, `RSQGA_Holo` | `decoy.zs`, `holo.zs` | disc; `holo/sl` and `holo/dg`, 15 pieces each, copied from Avatar by `tools/holo.py` |
| Shield | `RSQGA_Shield` | `RSQGA_ShieldOut`, `ShieldWall`, `ShieldPost` | `shield.zs` | shield, wall |
| Teleporter | `RSQGA_Teleporter` | `RSQGA_PadOut` | `pad.zs` | pad, held_pad |
| Emergency teleporter | `RSQGA_Emergency` | nothing | `weapon.zs`, `hand.zs` Fetch | remote |
| Spring mine | `RSQGA_Mine` | `RSQGA_MineOut` | `mine.zs` | mine |
| Swarmers | `RSQGA_Swarmers` | `RSQGA_SwarmOut`, `RSQGA_Mite` | `swarm.zs` | ball, mite |
| Beacon, its marine | `RSQGA_Beacon` | `RSQGA_Companion` | `companion.zs` | beacon, companion_* |

Each has a `held_` mesh for the hand. In the game they sit on RSQ Wheel's items ring.

| Shared | Where |
|---|---|
| Both hands, the grips, the pouch, the smacks, the throw's let-go, the network events | `hand.zs` |
| What each is in the hand, how many, what alt fire does | `weapon.zs` |
| What stands in the world: taking back, burning away, blasts | `out.zs` |
| The explosions: RSQ Grenade's (`RSQGA_Boom.Series` asks `RSQGN_Service` "look", no damage of its own); ours without it | `out.zs`, Grenade `upg.zs` |
| The hologram's look | `shaders/rsqga/RSQGA_Hologram.fp`; `holo_avatar.zs`, `MODELDEF.holo`, `GLDEFS.holo` are made by `tools/holo.py`, never edit them |
| The looks on the skins | `looks.zs`, `shaders/rsqga/RSQGA_Look.fp`, made by `tools/looks.py` |
| Drops (off), and `RSQGA_Service` for the machine, the crane and the Wheel | `drops.zs` |
| The throw: STAMPED from `tools/core/throw_template.zs`, never edit here | `throw.zs` |
| The test scene | `tools/rigscene/run.sh <doom2.wad> <pack> <scratch folder>` |

Where a player gets them: three of each ONCE at a new game, and Arcade Systems' machine, crane, bar and ambush. Monsters and maps leave none ("none times").

## Decided by him, 12-24
Set down at the hand, far ghost kept, mines stick where pressed and thrown. Wrist twist: dropped. Grip = into that hand if it has something left, pouch = back on
the wheel. Swarmers: every throw uses one. Teleporter: one-use, gone after one jump. Beacon: one beacon, one marine. Start: one time, at a new game.
Heads fired from the fist, and manning the sentry: "nothing for now". Do not bring them up.

## Claude's, for him to change
Numbers: magazines (`sentry.zs` MAG), shield 700 damage (HOLDS) and its punch (45 + half of what it took, 245 at most), decoy blast 130 over 200, door passes 8
(CARRIES), smack 2.8 m/s (SMACK_MPS), grip reach half a metre (HOLD_FAR), carry limits (3; mines 8; one remote, one beacon).
Things he did not ask for by name: overdrive by a smack, the punched shield, the decoy as a bomb, mines on monsters, the blast where the red remote took you from,
pointing the swarm, the mites' last dive.

## Not known
- The last scene run (12-24, with Grenade): 42 checks passed, 2 failed. The thrown pad (`flies at 0`) fails when the rig is slow and passed in the run before. The
  Doomguy and Slayer check was a fault in the scene (it set the player's setting and read it the same tic); its cure has not been run. The Slayer was seen.
- How any of it feels. Whether 2.8 m/s is a smack or an accident. Whether a mine is easy to press on a wall.
- On the Quest's bindings the gun hand's grip IS alt fire. With a gadget in reach, or at the pouch, it only takes; that is run. Elsewhere, with a gadget in the
  hand, a grip sets off what is out. If that bites him, alt fire needs another button or a rule.
- The rig needed `vr_secondary_button_mappings 0` for the main grip to arrive as a key. With it on, that grip may tell this mod nothing. The off hand's was not
  touched by it.
- Distance Grab's pull does not bring a gadget: it was not built.
- A save made before the rebuild was not loaded.

## Next
His headset. Then the re-forge mark (README, all eleven): the forge kit is NOT to be looked at until he says.
