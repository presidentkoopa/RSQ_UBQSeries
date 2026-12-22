# The standard: one body, five packs

Written 2026-12-22. The owner: "we need a standard". Rig-run only; no headset yet.

Doom Slayer (this folder), Little Mac (SuperPunchOut), Simon Belmont (RSQ_Castlevania), Jones (RSQ_Jones), B.J. Blazkowicz
(RSQ_BrutalWolfenstein_Reloaded). **This folder is the one source.** The other four carry copies under names of their own, so
each pack still stands alone. The copies are written by a tool and are never edited by hand.

## What is the same in all five

- The body: torso, arms, hands, legs, the solve, the view cull, the armour and low-health signals.
- The holsters: six gun holsters, ammo pouch, keyring, cigarettes, mirror, recenter, profiles, moving them by hand.
- One options page, **Your Body**, with **Test and Debug** under it. Same rows, same order.
- Arms that reach your hands: never shorter than a person's for your eye height, and past full reach they stretch (up to 1.3)
  before letting go. As modelled, B.J.'s were 9 cm short of a person's, Simon's and Jones's 3.
- Closed hands, and a wrist inside every sleeve, so a bent hand never leaves a gap.
- Weapons on the body are light copies made for hanging: about 1,800 triangles and one 512 skin each, never drawn bigger
  than they are in the hand.

## What each pack decides for itself

`tools/bodies/<name>.json` (names, folders, defaults) and the pack's own small file `own.zs` next to the copies:

| Question in `own.zs` | Slayer | Little Mac | Simon | Jones | B.J. |
|---|---|---|---|---|---|
| Which skin a piece wears | green, blue with blue armour | his gloves follow the game's five looks | one | one | one |
| Legs | always | not in Seated Play | always | always | always |
| What an empty hand holds | looked up | looked up | his bare hands | looked up | fists; the free hand |
| Off-hand copies | the set's own service | none | `RSQ_Off_<it>` is `<it>` | none | the set's own service |
| Can the other hand draw? | yes | yes | yes | no, it works the guns | yes |
| Ammo from the belt pouch | with BD22 VR | no | no | no | yes |

| Shipped setting | Slayer | Little Mac | Simon | Jones | B.J. |
|---|---|---|---|---|---|
| Holsters | on | **off** | on | on | on |
| Cigarettes | on | off | off | on | on |
| Keyring | on | off | on | on | on |
| Low Health Pulse | on | off | on | on | on |

With Holsters and Cigarettes both off, nothing of the holsters runs except the body's heading.

## The tools, in the order they run

    python3 Avatar/tools/port.py --all            write the copies (Avatar/tools/port.py --check --all: which are out of date)
    <the pack's own baker>                        only when the body's model or its poses change
    python3 Avatar/tools/wrist.py <body>          close the hands, put the wrist in the sleeve, thin a heavy hand (after a baker)
    python3 Avatar/tools/hang.py <body>           the hanging copies of the pack's weapons (after a weapon's model changes)

The packs' checkouts sit beside this one. `wrist.py --check --all` says what is left to do. `hang.py` reads the pack's own list
of weapons: `vr/avatar/hang.json`, `body/hang.json`, `tools/avatar/hang.json` (B.J.'s is written by `hang_list.py` from his
MODELDEF). They need numpy, Pillow, scipy, meshoptimizer and xatlas.

## Changing the body or the holsters

1. Change it here. 2. `port.py --all`. 3. Load each pack in the game. 4. Push all five.

A line in this folder that must keep its name in the copies (another mod's name) carries `/*keep*/` in front of it.

## Beside another RSQ mod

- **RSQ Wheel** and the other mods find a pack's holsters as they find RSQ Tactical Rig's: the service names contain the same
  words and the events are the same.
- **RSQ Tactical Rig loaded too:** the pack's holsters stand down and the rig's are worn. Not tried on the rig yet.
- **RSQ Avatar loaded beside one of these packs:** two bodies. Do not.

## Not done

- Held guns are not shown in a map's mirror for the four packs (the Slayer has the table for Brutal Doom's guns only).
- The closed end of a held hand covers a little of the sleeve, because a held model is drawn over the world. The forearm on
  the weapon layer is the cure (PARITY_2026-12-22.md, step 2).
