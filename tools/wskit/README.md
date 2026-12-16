# wskit: one kit for every VR weapon set

Owner, 2026-12-16: "i wish we had unified toolsets for weaponset creation i feel like this is a mess" / "build a core
toolkit ... as long as it is unified, streamlined". This folder is that kit. Today it holds the standard and the
audits; the shared core and the one build come next (Next, below).

Sets: BD22 VR Reloaded (the standard), GNRC, Weapons of Saturn, Vanilla+, Brutal Wolf, Blood, Bloom, Golden Souls.

## Why

Read from code, 2026-12-16 (the four reads: BD22 as the standard, Brutal Wolf, Blood, Bloom):
- Every fix has three homes: the set's src/, the shipped tree in the set's folder, and the generator in tools/build.py.
  The fixes of 2026-12-16 to GNRC and WoS were each made three times.
- GNRC's and WoS's builds copy BD22 VR's files and patch them by exact string; each set carries its own copy of the
  porting library, and a fix made in a set does not reach BD22 VR or the other sets.
- BD22 VR's shared files are not gun-agnostic: hands.zs has 55 per-gun blocks, and vreload, rsr_pump, muzzle, flick and
  dual name BD22's classes or row numbers. GNRC works by declaring each gun to BE a BD22 gun (RSQ_Alias). A set with its
  own meshes (Brutal Wolf, Blood, Bloom) gets nothing from that.
- The generators BD22 VR's "do not edit by hand" headers name are in no repo.

## The standard (what every set must have)

Menu
- The series' tooltip panel on every page; one short tip a row, American spelling, no parentheses; BD22 VR's sections
  and labels for the rows the sets share; a row that needs another mod is hidden without it.

Reloading
- Stock, by hand, the gesture (Point Down, Shoot or Flick Down) and the Reload button, for one gun, a gun in each hand
  and an off-hand gun alone. A lone gun reloads on the gesture (today a patch in GNRC and WoS only).
- No reload press is dropped while a gun winds down. No gun is ever dead: a manual step (bolt, pump, slide, cover) is
  behind an option, and with it off the gun cycles itself.
- The ammo is in the off hand, posed, as the gun's own part. A dropped part lands with a sound.

Controls (RSQ Controls, design/controls/CONTROLS.md): every set answers the layout's buttons, not only its own key rows
- stick down +zoom: kick. grip + A +user3: Dual. grip + stick up +user1: quick grenade. grip + stick down +reload:
  reload each held gun, or drop the magazine of a lone gun. Off trigger: off-hand fire.

Hands
- Right-handed and left-handed play both work, in every set (owner 2026-12-16): the engine's control scheme decides the
  main hand; nothing assumes the right.

Grenades
- A set's own grenade and its quick grenade stand down when RSQ Grenade is loaded: one quick grenade, RSQ's (owner
  2026-12-16).

Fire
- Primary and alt fire on every gun, both hands. Semi guns fire once a pull. A dry click on empty.
- Each gun's own kick in the hands after the engine's pulse (gun.zs Kick in GNRC / WoS), both hands for the big guns.
- True Bullets or hitscan, the player's choice. A round fired down does not hit its shooter.

Dual wield
- Every gun with an off-hand copy; on by default; a second gun from the base mod's own pickups unlocks it.

Sound
- Every name a gun or a table plays is defined and its file is in the pack (audit/sounds.py). A set with a base mod
  plays the base mod's own sounds.

Pickups
- Weapons, ammo and armor are voxels at their real size: no flat sprites, no full 3D gun models on the floor
  (audit/pickups.py lists what each set has today).

Series
- RSQ_Hands, the off-hand service, RSQTRFIT / RSQGCOFF / RSQLSOFF, Wheel, Score, LaserSight, Distance Grab, Melee,
  Optimization: loads and plays with each alone and all together.

Build
- One command. The pk3 is written only after the suite passed on that exact tree.

## What is here

audit/sounds.py   sound names -> SNDINFO -> files
audit/models.py   MODELDEF models and skins -> files
audit/pickups.py  each pickup: sprite, voxel or 3D model, and its scale
audit/pack.py     a set folder's PACK_FILES.txt as a pk3

The rig: tools/rig (QuestZDoom 17.3) through weaponsets/rigws/rig.py; WS_IWAD=<doom2.wad>.

## Next

1. The shared core: BD22 VR's gun-agnostic files as they are, and the seven that name guns (hands, dualhands, vreload,
   rsr_pump, rsr_m203, flick, dual) with those names turned into table columns, read through one interface keyed by the
   set's own class names (no alias). Stamped under each set's prefix, as tools/rsmenu and tools/core already are.
2. One data file a set: per gun its identity, model, hands, reload kind and row, shot, fire, dual, series rows, pickup.
3. One build that generates (never patches) the tables, MODELDEF blocks, off-hand copies, menus, tips, lumps and the
   pk3 gate, into out/ only: the set folder holds source, not a second copy of the tree.
4. One suite: the audits, a compile at ZScript 4.14, then per gun on the rig: pickup, raise, fire, alt, kick, each
   reload mode, dual, each standard button; then each series mod with the set.
5. First guns built on it with their own meshes: Blood's sawed-off and tommy gun. Then the sets move over one at a time.
