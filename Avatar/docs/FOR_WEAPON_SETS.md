# For a weapon set: guns in the Avatar's hands

Written 2026-12-21 for whoever builds a weapon set for the series (Forge2 first). It is what RSQ Avatar needs from a set
so the body's own hands hold that set's guns. Nothing here has been tried in a headset; the Avatar's side is rig-tested.

## The idea, as RS_Avatar has it

Each body keeps its own hands. The FBX hand is the pose data: a pose is fifteen turns, one for each finger joint, from
the open hand, each in its joint's own frame. A set says, gun by gun, which pose the hand takes. On UZDXREMA the engine
bends the bones live. Stock QuestZDoom cannot, so RSQ Avatar bends them ahead of time and keeps each pose as a frame of
its hand model.

## What a set hands over

**1. The pose lines for each gun.** The file Forge2 already writes beside every gun it builds, `<gun>.vrhandpose`
(`hand.engine_pose`): 

    rot <pose> R <finger> <joint 1-3> <x> <y> <z> <w>

Only the `R` lines are read; a left hand is the right mirrored. The file goes into `Avatar/poses/` as it is, and
`Avatar/tools/bake.py` is run again. Each pose in it becomes a frame of the Avatar's hand, under the pose's own name
(`grip_test_pistol` is in there now, from Forge2's test pistol).

**2. One line a gun and hand, in a lump named `RSQAVHND` in the set's pk3:**

    <weapon class>  main|off  pose <pose name>

`main` is the gun hand (the weapon in `ReadyWeapon`), `off` the other (`OffhandWeapon`). A class built on a listed
class takes its line. Every lump of the name is read, so each set ships its own.

**3. No hand of its own on that gun while the Avatar is worn.** The set must not draw its own hand as well, or there
are two. Either the set ships no hands on its guns and leaves them to the Avatar, or it keeps its own behind a setting.
If a set does keep drawing its own hand, it says so with the other kind of line, and the Avatar stands its hand down
and runs the forearm to that wrist:

    <weapon class>  main|off  <x> <y> <z>       the wrist of the set's own hand: centimetres in the controller's own
                                                frame (x along the aim, y left, z up), given for a right hand

## What is not solved yet

- **Where the gun sits in the hand.** The Avatar seats its hand on the controller with its own numbers (Palm Forward,
  Palm Up in Test and Debug). A set seats its gun with its own. Until both use one seat, a pose can be right and the gun
  still sit off in the fist. Forge2's seat is `gun.py` GRIP, HOLD and HAND; the Avatar should take a gun's seat from the
  set the same way it takes the pose.
- **Finger length.** A pose is solved on the FBX hand. This suit's finger bones are about half as long again (index:
  4.5 and 3.9 cm against 2.9 and 1.9), so the same turns reach further round a grip. RS_Avatar has a number a body for
  this (`VRHANDFIT`); the Avatar has none yet. The exact answer is to solve the grip on this suit's own hand: Forge2's
  solver takes any hand that has its joints, an open pose and a fist.
- **How many poses.** A sprite name holds 26 frames, so the Avatar's hand holds 26 poses, 5 of them its standing ones.
  A whole set needs pages of poses; `bake.py` stops and says so at 27.
- **The world actor is a tic behind.** A hand drawn by the gun itself is redrawn every frame; the Avatar's hand is a
  world actor led by one tic. On a fast swing the hand can trail the gun by a centimetre or two.
