# HANDOFF: the avatars, 2026-12-22 18:45. Branch `avatar-armlayer-vanilla-not-tested`, NOT main

## THE RULE THIS SESSION BROKE. Read it before anything else
**A file is missing: STOP and tell him. Do no work until he has answered.** doom2.wad, a wad, a mod, a pack, anything. No stand-in (Freedoom does not
count), no "what can be done meanwhile", and "begin however you see fit" does not lift it. His words, 2026-12-22 19:00: "if you are missing a fucking
file, you stop and tell me. write that the fuck down". This session had asked for doom2.wad, did not get it, and built and checked Arms Test 1 on
Freedoom anyway. His doom2.wad is on his PC under `E:\DOOMWork`.

**Nothing here has been in a headset. Ran on the rig, not in a headset.** The owner was disappointed in the session before this one, and its faults are
still true of everything below that this session did not touch: the bodies are stiff pieces, the wrist is two pieces with a ball in the gap (he hates
the balls), the Tactical Rig was changed without asking (commit a1216cbea3, on main; do not touch that mod unless he asks).

## What this session did, on his word ("begin this however you see fit, on a new branch")
**One job: the arms and the guns on the same layer in Vanilla Doom VR.** Both marines, both hands, left-handed, two pistols.

- The pack to wear: RSQ_VanillaDoomGuns, branch `avatar-armlayer-vanilla-not-tested`, `pk3/Vanilla_Doom_VR_Arms_Test_1.pk3`. It is 0.99.3 with four
  script files changed, the bridge added, the second pistol's two lines in RSQAVHND, and nothing else (`avatar/arms_pack.py` there patches a pack that is; no
  rebuild). The menu's title says ARMS TEST 1.
- How: the body's own pieces carry both arms as held layers (`armlayer.zs` ByPieces), as with BD22 VR Reloaded. `own.zs` ArmPieces says yes to that
  set. The engine asks the weapon in the OTHER hand where such a layer goes; that set's free hand and second pistol now ask a guest
  (`VDVR_LayerGuest`, Forge 2's kit in that repo: `forge/forge2/kit/gun.zs`, `extras.zs`), and the guest is in the pack (`avatar/bridge`).
  **Forge2's own repo has not got the kit change**: the next set built from there will not have it until it is copied over.
- `handler.zs`: a wrist source may answer 4 (the set has this hand on its gun and cannot say where). Then no own hand is put beside the set's on a
  steadied gun. The other four packs have not been written again (`port.py --check --all` will say so).

## What the rig showed (QuestZDoom 17.3, PC order and Quest order). First on Freedoom; run again at 19:05 on his own doom2.wad: the same within a millimetre
| | 0.99.3 | Arms Test 1 |
|---|---|---|
| the four arm pieces | in the world, 35 times a second | held layers, every frame, all six runs |
| an arm crossing in front of the gun | the gun and its hand show through the arm | the arm covers them |
| gun hand, sleeve to glove, hands moving and walking | 13 mm, worst 25 | 8 mm, worst 18 |
| other hand, the same, PC order | 16 mm, worst 38 | 13 mm, worst 25 |
| other hand, the same, Quest order | not run | 8 mm, worst 18 |
| a pistol steadied with both hands | the other hand is gone | the body's own hand is there |
| script errors | none | none |

Pictures: RSQ_VanillaDoomGuns `pictures/arms_test_1/`. The tools: `tools/rigtest/pcvr` (its `cmph.py` leaves the free hand out: its layer number is
1000000, over the 71000 it stops at).

## Limits, all told to him
- Arms draw over walls, monsters and the holster rings now, as the guns always did. The engine draws what you hold in front of the world.
- On a PC the other arm is worked out from where that controller was a frame ago, so its sleeve trails the glove by about a centimetre in a fast
  move. Making that arm a layer of the off-hand weapon itself would cure it and bring back a one-tic blink when a gun is steadied.
- **Two hands on a shotgun: the sleeve still ends at the real hand while the set's glove sits on the pump.** As in 0.99.3. The set does not say where
  that wrist is. The numbers are in the set's build (`seats.pkl`), which needs his doom2.wad and the bridge to make again; or they can be worked out
  from the hand models in the pack. Then the bridge answers 2 with the wrist and the arm goes to the pump.
- The ball in the Slayer's wrist is still there. Not touched: he said the wrist waits until he has worn this.
- Not checked: a headset, a Quest's speed, a netgame, his real doom2.wad, a map's mirror, the long weapon checks.

## What was not there
- **His doom2.wad, until 19:01.** It was built and first checked on Freedoom, against his rule (above). He then pointed to `E:\DOOMWork`; the checks were run
  again on it. The pictures in the repo are the Freedoom ones: no picture of the game goes in a repository.
- **The bridge to his PC.** Not used: this job bakes nothing. The `f2s_` requests in its window are another session's.

## What he has agreed to next, in order
1. He wears Arms Test 1 and says.
2. Only then the wrist: the arm ported again from RS Avatar as ONE SKIN THAT BENDS, pictures of it bent every way before it goes in a pack.
   Read in the engine's code, never run: a mod can set a boned model's exact pose every FRAME from ui code (`SetAnimationUI`, SAF_INSTANT, frame rate 0:
   `p_actionfunctions.cpp` 5193-5339, `models.cpp` getCurrentFrame). One number an actor, so an arm is three or four skinned pieces cut where it stays
   straight, each with a table of bends made ahead. A held layer drawn for an actor wears that actor's pose (B.J.'s fingers do, `tools/fingers.py`).
   On the rig a boned model needs Forge 2's `nestedmap.so` preloaded (never copied over the rig's libGLESv3.so: that is a link to the system's).

## What is up, besides
| Body | Where | |
|---|---|---|
| Doom Marine, both | `pk3/RSQ_Avatar.pk3`, `pk3/RSQ_Avatar_BD22.pk3` on main | NOT rebuilt with this branch's own.zs and handler.zs |
| B.J., Simon, Little Mac, Jones | their own repos | as the handoff before this one left them |
