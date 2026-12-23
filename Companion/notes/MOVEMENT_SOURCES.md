# How he moves: what was READ, and what was taken from it (2026-12-23 09:00)

The owner, 08:37: "WHY IS THIS GUESS WORK WHEN SO MUCH OPEN SOURCE IS AVAILABLE?" This file is the build lane's own
reading, one source at a time, with the file and line of every number. It is not the research pass (`MOVEMENT_BRIEF.md`,
not sent as far as this lane knows); when that comes back it goes in `MOVEMENT_REPORT.md` and overrules this where they differ.

## 1. Daniel Holden, Motion-Matching (github orangeduck/Motion-Matching, MIT, commit 57b7250, read 08:56)
The code behind his articles: a character driven by captured motion, with springs, inertialization and foot locking.

| What | Where in his code | His number | In the companion |
|---|---|---|---|
| A foot counts as planted | `resources/generate_database.py` 160-176 | toe slower than 0.15 m/s, majority vote over 6 frames of 60 | `tools/mocap/bvh2moves.py` `planted`: the same rule; two new columns in the table. ASSUMED: thigh and shin of the filmed man are 0.84 m (the files give no unit) |
| Foot locking | `controller.cpp` `contact_update` 795-869 | let go beyond 0.2 m (`ik_unlock_radius` 1418); blend half-life 0.1 s (1419) | `body.zs`, the legs: ported line for line. `UNLOCK` 4.97 map units (4.02 cm a unit), `FOOT_HL` 3.5 tics |
| Changing clips | `spring.h` `inertialize_transition` 162, `inertialize_update` 174 | half-life 0.1 s (`inertialize_blending_halflife` 1280) | `body.zs`: the misfit in place and in speed, as his; `HL_SEAM` 3.5 tics |
| How fast the character gets going | `controller.cpp` 1372-1373 | velocity half-life 0.27 s, rotation 0.27 s | NOT taken: his is 4 tics, by measurement of how well he keeps up (`marine.zs` Heft; see the caution in HANDOFF) |
| How fast each way of moving is | `controller.cpp` 1376-1382 | run: forward 4.0 m/s, sideways 3.0, backward 2.5. walk: 1.75, 1.5, 1.25 | NOT taken yet. It says two things: sideways is 3/4 of forward and backward 5/8; and THE CHARACTER IS MOVED AT THE SPEED THE CLIPS WERE FILMED AT |
| Walk to run | `controller.cpp` 196 | gait change half-life 0.1 s | NOT taken: he switches clip at `RUN_AT` and the change is inertialized |

**What this reading settles about his feet.** Holden's lock gives up when the move wants the foot more than 20 cm from where
it is planted. His filmed run covers 2.89 map units a tic and a Doom marine goes 8 to 16, so a planted foot would be left
behind by more than that in a single tic. NO FOOT LOCK CAN HOLD AT A DOOM MARINE'S PACE; in his project the feet hold because
the character is moved at 4 m/s, the clips' own speed. So here the lock is on only below `RUN_AT`: standing, turning on the
spot, creeping. At speed his feet slide and the honest choices are (a) accept it, as every Doom sprite does, (b) move him at
the clips' speed whenever he does not have to keep up with the player (going to a post, stepping aside, closing the last
few steps), or (c) find a filmed sprint with long air time and stretch its stride. That is the owner's call.

**This lane's one addition to his code, marked in `body.zs`:** his lock takes hold only when a foot comes down. Standing,
feet never come down, so a foot that was let go (his chest turned too far) is taken hold of again once it has settled.

## 2. Read earlier the same morning
- Holden, "Spring-It-On" (theorangeduck.com/page/spring-roll-call): the exact critically damped spring. `RSQCO_Spring`.
- Holden, "Fitting Code Driven Displacement": a filmed stand-to-run fits a 0.63 s half-life; a plant-and-turn 0.60 s.
- Stress Level Zero on Boneworks (gamedeveloper.com): no "infinite force"; legs bend before a jump.

## 3. NOT read yet (the research brief asks for all of these)
Half-Life SDK `StudioEstimateGait`; Source SDK 2013 `npc_playercompanion.cpp`, `ai_behavior_follow.cpp`; Quake 3
`cg_players.c`; Advanced Locomotion System; Overgrowth's character script; David Rosen's GDC 2014 talk (a video).
