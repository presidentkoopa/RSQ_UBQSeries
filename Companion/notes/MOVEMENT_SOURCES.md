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

## 3. Read 10:50 to 11:00, after the research report came back, to check what it only recalled or could not open

**Advanced Locomotion System (github dyanikoglu/ALS-Community, MIT).** Every header number the report marked [recalled] is
right. `Source/ALSV4_CPP/Public/Library/ALSAnimationStructLibrary.h`:

| Line | Name | Value | In the companion |
|---|---|---|---|
| 378, 381, 384 | `TurnCheckMinAngle`, `Turn180Threshold`, `AimYawRateLimit` | 45 degrees, 130 degrees, 50 degrees a second | not used yet (turning on the spot is his foot lock letting go) |
| 390, 393 | `MinAngleDelay`, `MaxAngleDelay` | 0 s, 0.75 s | not used |
| 450 to 459 | `AnimatedWalkSpeed`, `Run`, `Sprint`, `Crouch` | 150, 350, 600, 150 cm/s | his own filmed speeds are used instead (walk 0.78, run 2.89 map units a tic) |
| 462, 465, 468 | `VelocityBlendInterpSpeed`, `GroundedLeanInterpSpeed`, `InAirLeanInterpSpeed` | 12, 4, 4 a second | his lean is on Holden's spring, half-life 3.5 tics; ALS's 4 a second is about 5.7 tics |
| 477, 484 | `TriggerPivotSpeedLimit`, `DynamicTransitionThreshold` | 200 cm/s, 8 cm | not used |

`ALSCharacterAnimInstance.cpp` 765, `CalculateStandingPlayRate`: the play rate is clamped to 0 to 3. TAKEN: `body.zs` `RATE_MAX`.

**Source SDK 2013 (github ValveSoftware/source-sdk-2013, Source 1 SDK licence: for mods of Valve's engine, so numbers and
ideas only, no code).** `src/game/server/hl2/npc_playercompanion.cpp`, which the report did not reach:

| Line | What | Value | In the companion |
|---|---|---|---|
| 37 | `ai_readiness_decay` | 120 s to relax completely | TAKEN: `marine.zs` `LookNow`, relaxed after 120 s with no monster |
| 1856, 1857 | `COMPANION_MAX_LOOK_TIME`, `COMPANION_MIN_LOOK_TIME` | 3.0 s, 1.0 s | TAKEN: a look lasts 1 to 3 s, 3 to 5 once relaxed, plus up to 0.5 |
| 1859 on | `PickTacticalLookTarget` | 1 look in 3 is at the player; the rest at spots the mapper marked; none while it sees an enemy | TAKEN, with this lane's own stand-in for the marked spots: where the player is looking, or to either side of his facing |
| 464, 798, 803 | `SCHED_MOVE_AWAY` | makes way when the player pushes, hears "move away", is burnt | he already steps back when the player is inside 40 units (`SPACE`) |
| 1858, 2259 | tactical look range, larger bursts | 1800 units; inside 120 units | not used |

**Overgrowth (github WolfireGames/overgrowth, Apache 2.0), `Data/Scripts/aschar.as`, which the report could not open.**
David Rosen's character. His frame is 1/120 s.

| Line | What it does | In the companion |
|---|---|---|
| 7924, 7925, 7931 | The lean is BOTH: `velocity * 0.5`, plus `accel_tilt`, which is the change in velocity `* 120` a frame, smoothed by 0.95 a frame (a half-life of 3.9 tics) | his lean is from acceleration only; a lean from speed is already in his filmed run |
| 4237 to 4239 | The lean then follows its target with an inertia of 0.9 a frame on the ground (half-life 1.9 tics), 0.95 in the air | his: 3.5 tics |
| 8431, 8442 | Landing: `duck_vel = land_speed * 0.3`, never under 6 | the same shape as his (`hit = fall speed * 0.5`, now only above `LAND_FROM`) |
| 7502 | Before a jump: `duck_vel = 30 * (1 - duck_amount * 0.6)`, "The character crouches down, getting ready for the jump" | the same as his knee bend (`BendToJump`) |
| 5373 | A hit tips him `attack direction * 20 * force` | the same shape as his `Flinch` |
| 334, 335, 367 | run speed 8, top speed 12, walk acceleration 35 | not used: his speeds are Doom's |

**Measured on his own table, 10:55, against the report's first change.** The report said to lengthen his stride before
speeding his legs up ("about 1.3x is a guess to test"). In every filmed stride his hip-to-ankle distance already reaches
0.96 to 1.02 of his leg. THERE IS NOTHING TO LENGTHEN. So only the pace changed, to ALS's 3.

## 4. Still NOT read
Half-Life SDK `StudioEstimateGait` (the report read it); Quake 3 `cg_players.c`; O3DE's motion matching gem; ALS-Refactored;
David Rosen's GDC 2014 talk (a video).
