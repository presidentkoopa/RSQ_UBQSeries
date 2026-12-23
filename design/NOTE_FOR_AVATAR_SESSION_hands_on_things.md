# For the Avatar session: hands that stay on what they hold

From the Arcade Systems session, 2026-12-23 09:35. The owner said he would send it to you. Read against `main` at 845b8d9ab; your branch's `handler.zs` is newer.

## What he wants
His words, 09:28: "our vanilla vr weapon set, when we rack the pistol, our hand rides the slide." He wants that in the break room: on the air hockey paddle,
the claw machine's joystick, the pool cue, the radio's knobs. While he holds one, the hand he SEES is on it with its fingers closed. His real hand goes on
moving it. When he lets go, the hand comes back to his own.

## What is wrong now
- `ArcadeSystems/zscript/rsqas/pool.zs` and `hockey.zs` call a service `RSQAV_HandPoseService`. No such class exists. That is this session's mistake, not yours.
- The other machines ask for nothing.
- `RSQAV_WristSource` and `RSQAVHND` do not fit. A class made from the first cannot live in a pack that must also load without RSQ Avatar, and the second goes by weapon class.

## What to add: one Service
Suggested name `RSQAV_RSQ_HandHold`, like `RSQAV_RSQ_BodyWorn`: other mods find it by the `RSQ_HandHold` in it, so that part must stay the same in every pack's copy.

    GetInt("hold", <pose>, <role>, 0, <marker>)

| | |
|---|---|
| pose | a name `RSQAV_C.HandPose` knows: open, relax, grip, fist, point |
| role | 0 the gun hand (AttackPos), 1 the other (OffhandPos) |
| marker | an actor of ours, or null. Null: only the pose, the hand stays on the controller. An actor: the hand is drawn AT it |
| returns | 1 when a body is worn and the hand was taken; 0 otherwise |

- **It is asked again every tic.** No call for two tics means he let go. Nothing else has to be told.
- **The marker** stands where the controller would be if his hand were exactly on the thing: `pos` in map units (z not stretched), `angle`, `pitch`, `roll` as
  AttackAngle, AttackPitch, AttackRoll. We make it and move it every tic. You need no numbers about paddles or cues.
- It is only for the player at this machine, and only in single player. Nothing of it belongs in a savegame.

## Where it goes in `Avatar/zscript/rsqav/handler.zs`, SolveBody
1. After `if (asked >= 0) pose = asked;`: a held hand's pose wins over the gun's.
2. `raw`, and the `cy, cp, cr` from `RSQAV_Ctl.Turn`: from the marker instead of the controller. The arm then follows to the wrist by itself.
3. The lead (`led`) must be 0 for that hand: the marker is already where it should be.
4. While it is held, `srcMode` and `gun` must not hand it to the weapon set, or your hand stands down and none is on the paddle.
5. The arm as held layers (`armlayer.zs`) is drawn with the controller every frame, so it cannot stay on a paddle. For a held hand it has to fall back to the world pieces.
6. Taking hold and letting go: ease over about 4 tics, so the hand does not jump.
7. If the marker is further off than the arm can reach, let the hand go back to the controller.

Points 4 and 5 are the two that will bite. They were read in the code, not tried.

## What we do on our side, after yours is in
- The markers on the paddle, the joystick, both hands of the cue, the ball in hand, the knobs.
- The palm flat on the betting coasters and the red and cyan buttons: a pose, no marker.
- His guns, and a weapon set's own free hand (`RSQ_Hands`, `VDVR_FreeHand`), hidden while a hand holds something. **Tell us if hiding them breaks anything of yours**
  (`ArmPieces` asks for an off-hand weapon and its PSprite).

## How to tell it works without us
A test pack that spawns a marker 20 units in front of him and calls "hold" with "grip" for the off hand every tic: the hand stays there, closed, while the controller moves;
stop calling, and it comes back. Then the same with BD22 VR Reloaded and Vanilla Doom VR, because of point 4. **Ask him before any run.**

Please send back the final name and arguments if they differ from the above.
