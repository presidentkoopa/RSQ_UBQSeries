# For a weapon set: guns in the Avatar's hands

Rewritten 2026-12-21 (evening) for whoever builds a weapon set for the series (Forge2 first). It is what RSQ Avatar
gives a set and needs back so the body's own hands hold that set's guns. Rig-tested; nothing here has been in a headset.

## The rule: the hand is drawn with the gun

The engine draws what you hold after the world, with the depth cleared, and keeps it on the controller every frame.
The body's pieces are in the world: they move 35 times a second, a tic behind, and anything held is drawn on top of
them. **So a hand that is a piece of the body can never show a finger in front of a gun.** The first version of this
note told sets to ask the body for a pose of its own hand piece; that was wrong for anything with a held model, and
`pose` lines are now only for a set with no held model at all.

Each body still keeps its own hands (RS_Avatar: "no mesh surgery"), and the FBX hand is still only the pose data. What
changes is who draws the hand: **the set draws the body's hand as one more model of each gun**, where a set's own hand
model would go.

## What the Avatar gives you

| | |
|---|---|
| `Avatar/models/rsqav/held_hand.md3` | the suit's RIGHT gauntlet, in centimetres, in the controller's own frame (x along the aim, y left, z up, the controller at 0), at Forge2's seat (gun.py GRIP, HOLD, HAND). One frame a pose. The engine mirrors a held model for the left hand |
| `Avatar/models/rsqav/rsqav.png` | its skin (the body's own) |
| `Avatar/tools/hand.json` | `poses`: the frames in order; `wrist_cm`: where its wrist is |

In a gun's MODELDEF block it is one more `Model`, under the same fit as a gun made in the controller's frame:

    Model 1 "held_hand.md3"          // Path "models/rsqav", or the whole path from "models"
    Skin 1 "rsqav.png"
    Scale -1.0 1.0 1.0
    Offset 0.0 -30.0 -5.0
    FrameIndex <sprite> <frame> 1 <the pose's frame, from hand.json>

A set that must work without the Avatar keeps its own hand as another look of the same gun and picks the look by
whether the body is worn, as RSQ_Castlevania does (`RSCV_Item.HandLook`, the S look in its `vr/pack.py`).

## What you hand over

**1. Your grips**, as the file Forge2 writes beside every gun it builds, `<gun>.vrhandpose` (`hand.engine_pose`):

    rot <pose> R <finger> <joint 1-3> <x> <y> <z> <w>

It goes into `Avatar/poses/` as it is and `Avatar/tools/bake.py` is run again: each pose becomes a frame of
`held_hand.md3` (and of the body's own hand piece) under its own name. `grip_test_pistol` is there now.
**The grip is fitted on the way in:** it was solved on Forge2's hand, and this suit's fingers are half as long again
(middle finger 11.7 cm against 7.2), so each joint closes further until the suit's bones lie on the same handle
(`fit_curl` in bake.py). The five standing poses are not touched.

**2. Two lines a gun class, in a lump named `RSQAVHND` in your pk3:**

    <weapon class>  main  <x> <y> <z>
    <weapon class>  off   <x> <y> <z>

x y z is `wrist_cm` from hand.json: the wrist of the hand you draw, in centimetres in the controller's frame, a right
hand's. `main` is the gun hand (`ReadyWeapon`), `off` the other (`OffhandWeapon`). A class built on a listed class
takes its line. With a line, the body keeps its own hand piece for mirrors only (the engine draws no held model in a
mirror) and brings the forearm to that wrist.

**Two marines (2026-12-22).** `rsqav_body` 1 is Doomguy, who wears gloves and not the Slayer's gauntlets. A set that has gloves of its own shows those on him, and says
where they end, a little behind the open end, with two more lines a class (an older avatar skips them):

    <weapon class>  mainglove  <x> <y> <z>
    <weapon class>  offglove   <x> <y> <z>

Without them the `main` and `off` lines are used. Forge2's kit does all of it.

## What it looks like, and what is not solved

![Empty hands at Forge2's seat; a test gun in each hand drawing the held hand; another pose](rig_held_hand.png)

- **The wrist.** The held hand is drawn over the end of the forearm, so looking straight down your arm you see into
  the hand's open wrist. What the forearm piece already covers is left off the held hand to keep that small.
- **Your height.** The body is scaled to how tall you are; a held model is not. Off 1.60 m at the eye, the hand and
  the forearm differ a little in size where they meet.
- **More than 26 poses.** The body's own hand piece holds 26 (a sprite name's frames). The held hand has no such limit
  (a FrameIndex names any frame), but bake.py still stops at 26 because both are baked from one list. A set with more
  grips than that (BD22 has hundreds of hand frames) needs the list split: not built.
- **Two-handed guns.** A second hand's place on a gun is another grip and another line; the forearm's reach to it is
  not limited to what an arm can do.
- **The other bodies** (Simon Belmont in RSQ_Castlevania, Little Mac in SuperPunchOut, Jones in RSQ_Jones) carry their
  own copy of the Avatar and their own held hand, made the same way.

## A set whose hands move

A wrist line is one place a class. A set that draws its hands somewhere else from one moment to the next makes a class
on `RSQAV_WristSource` instead (`zscript/rsqav/handler.zs`), in its own pk3 loaded after RSQ Avatar:

    class MySetHands : RSQAV_WristSource
    {
        override int, Vector3 Wrist(PlayerInfo p, int role) { ... }
    }

`role` 0 is the gun hand, 1 the other. Answer 0 for "nothing to say"; 1 with the wrist in centimetres in that hand's own
controller's frame; 2 with the wrist in the OTHER hand's controller's frame (a hand brought to the gun). The body asks
every tic, hides its own hand there and runs the forearm to the wrist it was given. 3 is 1 for a hand the engine goes on drawing while the
gun is steadied. 4: the set has this hand on its gun and cannot say where the wrist is; the arm stays on the real hand, and the body's own hand
is not put beside the set's on a steadied gun (Vanilla Doom VR).

Two more things a wrist source can say (`handler.zs`, both first used by Vanilla Doom VR's bridge):
`OwnHands(p)`: the set draws this body's own hands on its guns, so a body that would wear the set's gloves (Doomguy) has its arm go to the `main` and
`off` wrist lines and not `mainglove` and `offglove`. `KeptHand(p)`: on a steadied gun that has no place for the other hand the engine drops the set's
free hand; the set answers a sprite and a frame, has a MODELDEF block for them on `RSQAV_HandL` and `RSQAV_HandR` (its free hand's own, Scale 1 1 1
where that has -1 1 1), and the same picture stays where it was. The first set to do this is
[BD22 VR Reloaded](../bd22/README.md).

## A hand that holds something for another mod (2026-12-23, not worn yet)
Another mod can ask the body to keep a hand on a thing (`RSQAV_RSQ_HandHold`, at the foot of `zscript/rsqav/handler.zs`; the comment there is the
contract). While it does, that hand is the body's own piece, in the world, whatever the set says of that hand; whoever asks hides the set's hand and gun.
A set whose hands are not the body's own hand (Vanilla Doom VR gives Doomguy the first body's gauntlets) answers `RSQAV_WristSource.HeldHand`: a
picture of `RSQAV_HandL` and `RSQAV_HandR` that is the first body's hand in other colours, its eight poses from the frame given. Test pack:
`tools/rigtest/holdtest`.

