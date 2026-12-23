# RSQ Companion: Movement Report (A to D)

> Saved 2026-12-23 10:04 by the build lane, as the research tool returned it at 09:55 (asked 09:46, the owner's word: "YOU
> FUCKING DO IT"). The question is `MOVEMENT_BRIEF.md` beside this. The tool could NOT open this repo's files, so it never
> saw `HANDOFF.md` or `MOVEMENT_SOURCES.md`; the build lane should have pasted them in and did not. The five changes it
> says to make are in `../HANDOFF.md`. The [n] marks are its sources, listed at the end.

*Research only, no code.*

The main finding: no shipped open-source system keeps the feet planted at five to ten times human speed. Half-Life plays the leg cycle faster with no limit, Source caps it at 10×, and Advanced Locomotion System caps it at 3×. So the Companion should drive his leg cycle by distance travelled, lengthen his stride first, cap the cycle rate at about 3×, and accept and hide whatever slide is left at top speed.

Marking used throughout:
- **[code]**: fact read in the source code this pass.
- **[snippet]**: fact from a code excerpt seen in a search result, not the whole file.
- **[secondary]**: a paper, interview or wiki, not code.
- **[recalled]**: from memory of the code, not re-read this pass. Check it before relying on it.
- **[inference]**: my own reasoning or arithmetic.

## TL;DR

- **Feet:** Half-Life 1 moves the leg frame by distance travelled divided by the clip's own distance, with no limit. Source clamps the move playback rate to 0.01–10 ("don't go nuts here"). ALS clamps it to 0–3 after first stretching the stride. His run clip covers 2.89 MU/tic and he moves at 8–30 MU/tic, which is 2.8× to 10.4× [inference]. A 3× cap with longer strides removes the slide at his low speeds but leaves about 60% slide at 30 MU/tic [inference]. That leftover slide should be hidden, not solved.
- **Follow and fight:** the three open codebases agree on the follow distance. MBF friends keep `distfriend` 128 MU from the player, Half-Life followers move to within 128 units, and Quake 3 bots use a formation distance of 3.5×32 = 112 units. Two rules are worth taking: Quake 3's "step aside when the player bumps you or looks at you" (dot > 0.7) and MBF/GZDoom's `P_HitFriend` (don't fire if a friend is in the line). None of the follow code read teleports.
- **VR:** people keep more distance from a virtual human that holds mutual gaze, and more from its front than its back (Bailenson et al. 2003). Hall's "personal" zone is 0.45–1.2 m. In Half-Life: Alyx's "Fighting Combine" commentary, Valve's Keith Miron says "the speed of Half-Life 2 combat was simply too overwhelming in VR." He should park 1.5–2 m away, look in glances rather than stares, and slow down near the player.

## Key Findings

1. **"Beyond the clip" has three shipped answers:** no limit (Half-Life 1 gait), a 10× rate cap (Source), or a 3× cap after stride scaling (ALS). None uses foot locking to fix speeds above a human's. ALS's own foot lock shifts the locked foot back by the full velocity×dt every frame [code]. At 8–30 MU/tic that runs a ~28 MU leg out of reach in one to four tics [inference]. This agrees with the build lane's conclusion that no foot lock can hold at his pace.
2. **Weight comes from acceleration, not speed, in ALS:** lean = acceleration ÷ max acceleration (or ÷ max braking when slowing), smoothed [code]. Quake 3 leans the legs by velocity instead, at 0.05° per unit/s [snippet].[1] Copied as-is, that would tip him 14–52° at 280–1050 MU/s [inference]. Use the ALS form.
3. **The follow behaviour that matters is behavioural, not numeric.** Valve's follow code retries after 1–3 s on a failed path, forgets enemies unseen for 5 s while following, and makes way when the player pushes (`SCHED_MOVE_AWAY`) [code]. Quake 3 backs off when bumped or looked at [snippet]. MBF backs away from friends closer than `distfriend` [snippet].
4. **Licences split cleanly.** Quake 3 (GPLv2-or-later), MBF/PrBoom (GPL), GZDoom (GPLv3), ALS-Community (MIT) and ozz-animation (MIT) can lend code, under their terms. The Half-Life SDK and Source SDK lend ideas and numbers only.

## A. Feet: tying legs to ground speed

| Source | Licence | File → function | What it does / numbers | Mark |
|---|---|---|---|---|
| Half-Life SDK (ValveSoftware/halflife) | Half-Life 1 SDK licence. The header says code is "restricted to persons who have executed a written SDK license with Valve." Ideas only. | cl_dll/StudioModelRenderer.cpp → `StudioProcessGait` / `StudioEstimateGait` | `gaitframe += (m_flGaitMovement / pseqdesc->linearmovement) * numframes`, which is distance moved ÷ distance the clip covers. If the clip has no linear movement, `gaitframe += fps * dt`. No cap on rate. | [snippet][2] |
| same | same | `StudioSetupBones` | Leg bones (children of "Bip01 Pelvis") are copied from the gait sequence. From "Bip01 Spine" up, the upper body plays its own sequence. Sequence change blends over 0.2 s. | [code] |
| same | same | `StudioEstimateInterpolant` | Interpolates over 0.1 s, with the blend factor capped at 2.0. | [code] |
| same | same | `StudioEstimateGait` | `m_fGaitEstimation = 1` by default [code].[3] The dt clamp 0–1, the "speed < 5 units/s ⇒ no gait" threshold and the >120° turn-to-backpedal rule are [recalled]. | mixed |
| Source SDK (base_playeranimstate.cpp; read in Valve SDK copies on Perforce Swarm and a CS:GO mirror) | Source 1 SDK licence (Source-engine mods). Ideas only. | game_shared/base_playeranimstate.cpp → `CalcMovementPlaybackRate` | rate = speed ÷ interpolated ground speed of the sequence, `clamp(flReturnValue, 0.01, 10); // don't go nuts here`. If ground speed < 0.001, rate = 0.01. | [snippet], two copies[4][5] |
| same | same | `ComputePlaybackRate` | "When using a 9-way blend, playback rate is always 1 and we just scale the pose params." Rate scaling applies only to non-9-way and non-8-way legs. | [snippet][6] |
| same | same | `EstimateYaw` | Gait yaw is updated only when 2D speed > `MOVING_MINIMUM_SPEED` (value not seen; recalled 0.5). | [snippet] / [recalled][7] |
| Quake 3 (id-Software/Quake-III-Arena) | GPLv2 or later. Code usable in a GPLv3 project. | code/cgame/cg_players.c → `CG_PlayerAngles` | Torso yaw swing: tolerance 25°, clamp 90°. Legs: 40°, 90°. Torso pitch: 15°, 30°, speed 0.1. Lean "towards the direction of travel": `speed *= 0.05` applied to leg roll and pitch. | [snippet][1] |
| same | same | `CG_RunLerpFrame` | Leg animations run at the fixed fps in animation.cfg, not matched to speed (haste ×1.5). | [recalled] |
| ALS-Community (PanicPetal/dyanikoglu, C++ port of ALS v4) | MIT (the repo's LICENSE file reads "MIT License. Copyright (c) 2020 Doğa Can Yanıkoğlu & LongmireLocomotion as developer of the blueprints used as reference for source code") | ALSCharacterAnimInstance.cpp → `CalculateStandingPlayRate` | speed ÷ AnimatedWalk/Run/SprintSpeed, blended by the `W_Gait` curve, ÷ StrideBlend ÷ mesh scale, `Clamp(..., 0.0f, 3.0f)`. Crouch is clamped to 0–2. | [code] |
| same | same | `CalculateStrideBlend` | Stride length is taken from curves (`StrideBlend_N_Walk`, `StrideBlend_N_Run`) keyed on speed ÷ mesh scale.[8] The stride shortens at low speed, and the play rate then rises to compensate. | [code][9] |
| same | same | `ShouldMoveCheck` | Moving if there is input and motion, or speed > 150 cm/s.[8] | [code] |
| same | same | `SetFootLocking` / `SetFootLockOffsets` | The lock alpha may only fall, or snap to 1 when the curve is ≥ 0.99. While locked, the foot is moved back by `Velocity * DeltaSeconds` each frame.[8] | [code] |
| same | same | `SetFootOffsets` / `SetPelvisIKOffset` / `ResetIKOffsets` | Foot offset interp is 30 going down and 15 going up, rotation 30. Pelvis interp is 10 going up and 15 going down. Reset in air is 15.[8] | [code] |
| same | same | `DynamicTransitionCheck` | If a foot is farther than `DynamicTransitionThreshold` from its target, a one-foot step plays: blend 0.2/0.2 s, rate 1.5, start 0.8, re-trigger 0.1 s.[8] Threshold value is in a header (recalled 8 cm). | [code] / [recalled][8] |
| same | header (not read) | `AnimatedWalkSpeed` / `Run` / `Sprint` / `Crouch` | Recalled as 150 / 350 / 600 / 150 cm/s. | [recalled] |
| ozz-animation (guillaumeblanc) | MIT | samples/two_bone_ik/sample_two_bone_ik.cc | Two-bone defaults: weight 1, soften 0.97, twist 0, pole (0,1,0).[10] | [snippet] |
| same | same | samples/foot_ik/sample_foot_ik.cc | Raycasts down from each ankle. Lowers the pelvis so the lowest ankle reaches its target, then applies two-bone IK to the legs and aim IK to the ankles (soften exposed).[11] | [snippet] + [secondary] docs |
| ALS-Refactored (Sixze) | MIT (README: "ALS Refactored is licensed under the MIT License") | AlsAnimationInstance | Not read this pass. | — |
| O3DE MotionMatching gem | Apache-2.0, or MIT at your option (O3DE engine licence; the gem's own files not checked) | — | Not read this pass. | — |

**What this means for him [inference].** His run clip moves 2.89 MU/tic. At 8 MU/tic he needs 2.8× the clip, and at 30 MU/tic 10.4×. Under the ALS rule (rate ≤ 3), he can be fully matched up to about 8.7 MU/tic on rate alone. If the stride is also lengthened to 1.3×, he matches up to about 11 MU/tic. At 30 MU/tic the legs can supply about 3.9× of the 10.4× needed, so about 62% of the ground motion still slides. Source's 10× cap would match almost everything, but at 10× rate the run cycle becomes a blur. That is probably why ALS stops at 3.

**Doom and Quake practice.** I found no source code this pass for how GZDoom model mods handle speed. From the engine's design, model frames follow actor state tics, so leg speed is set by state durations, not ground speed [inference]. Quake 3 plays fixed-fps leg cycles [recalled]. Classic id games simply let the feet slide.

## B. Weight: lean, landing, turn in place, start and stop

| Source | Licence | File → function | Numbers | Mark |
|---|---|---|---|---|
| ALS-Community | MIT | ALSCharacterAnimInstance.cpp → `CalculateRelativeAccelerationAmount` / `UpdateMovementValues` | Lean = acceleration (in body space) ÷ max acceleration while speeding up, or ÷ max braking deceleration while slowing. Range −1 to 1, smoothed with `FInterpTo(…, GroundedLeanInterpSpeed)`.[8] | [code] |
| same | header | `GroundedLeanInterpSpeed`, `VelocityBlendInterpSpeed` | Recalled as 4 and 12 (per second). With UE's FInterpTo, 4/s means about 11% of the remaining gap closed per tic at 35 Hz. | [recalled] + [inference] |
| same | same | `CalculateAirLeanAmount` | In-air lean = body-space velocity ÷ 350 cm/s × `LeanInAirCurve` (fall speed).[8] | [code] |
| same | same | `CalculateLandPrediction` | Only runs when fall speed < −200 cm/s. Velocity Z is clamped to −4000…−200, and trace length is mapped 0…−4000 → 50…2000 cm. The weight comes from a curve on time-to-impact.[8] | [code] |
| same | same | `OnJumped` | Jump play rate is mapped from speed 0–600 cm/s to 1.2–1.5, with a 0.1 s flag.[8] | [code] |
| same | same | `TurnInPlaceCheck` / `TurnInPlace` | Turns only if the aim angle exceeds `TurnCheckMinAngle` and the aim yaw rate is below `AimYawRateLimit`. The delay is mapped from angle (Min…180°) to `MinAngleDelay…MaxAngleDelay`. It plays a 90° turn below `Turn180Threshold` and a 180° turn above it, blended 0.2/0.2 s, with rotation scaled by turn angle ÷ animated angle.[8] | [code] |
| same | header | turn values | Recalled as 45°, 130°, 50°/s, delay 0.75 s → 0 s. | [recalled] |
| same | same | `CalculateMovementDirection` | Forward/back/left/right quadrants at ±70° and ±110°, with a 5° buffer.[8] | [code] |
| same | same | `OnPivot` | Pivot only below `TriggerPivotSpeedLimit` (header).[8] | [code] |
| ALS-Community (character) | MIT | ALSBaseCharacter → `OnLanded` | Recalled: a landing with input sets braking friction factor 0.5 and one without sets 3.0, reset after 0.5 s. Breakfall at ≥ 600 cm/s fall speed with input, ragdoll at > 1000. | [recalled] |
| Quake 3 | GPLv2+ | cg_players.c → `CG_PlayerAngles` | Velocity lean of 0.05° per unit/s on leg roll and pitch. At Quake 3's 320 u/s that is 16° [inference]. Swing tolerances 25/40/15°. | [snippet][1] |
| Overgrowth (WolfireGames/overgrowth) | Apache 2.0 (code only; Wolfire: "Only the code is getting open sourced, not the art assets")[12] | Data/Scripts/aschar.as (15,577 lines, 566 KB) | **Could not read.** The GitHub page does not render the file, raw was blocked, and the subagent also failed. Only secondhand number: `SetParameters()` exposes `"Movement Speed"`, default 1, slider 0.1–1.5 (Steam forum quote of a 2014 Wolfire forum post, alpha-era). The Wolfire wiki confirms aschar.as is the shared body layer under playercontrol.as and enemycontrol.as. | [secondary][13][14][15][16] |

## C. A companion who follows and fights

| Source | Licence (what a free mod may take) | File → function | Follow distance / run / teleport / blocking / stuck | Mark |
|---|---|---|---|---|
| Half-Life SDK | HL1 SDK licence: ideas and numbers only | dlls/barney.cpp, scientist.cpp → `tlBaFollow`, `tlFollow` | `TASK_MOVE_TO_TARGET_RANGE, 128` ("Move within 128 of target ent"), then face the target. Scientist: `TASK_SET_FAIL_SCHEDULE SCHED_CANT_FOLLOW` (gives up if the path fails).[17][18] | [snippet] |
| same | same | dlls/talkmonster.h/.cpp | `TLK_STARE_DIST 128` ("anyone closer than this and looking at me is probably staring at me"), `TALKRANGE_MIN 500`. `SCHED_MOVE_AWAY_FOLLOW` makes way, then resumes following.[19] `StopFollowing` and `FollowerUse` toggle following on +use.[20] | [snippet] |
| same | same | dlls/schedule.cpp → `TASK_MOVE_TO_TARGET_RANGE` | Walk under 190 units, run at 270 and over (hysteresis). | [recalled], not verified |
| Source SDK 2013 (read via AlliedModders hl2sdk-dota copy of Valve's file) | Source 1 SDK licence: ideas and numbers only | game/server/ai_behavior_follow.cpp → `CAI_FollowBehavior` | Retries a failed follow after 1.0–3.0 s (`m_FollowDelay`). Re-checks wait points every 1.0 s and blocks them 0.5–1.5 s after a failure. "Spread facing" after 2–4 s, then every 3–12 s. While following: forgets enemies unseen for 5.0 s and sets `m_flDistTooFar = FLT_MAX` (never "too far" from the player). Recomputes the follow position at least every 2.0 s. Drops a wait point if the player is unseen for 5.0 s.[21] | [code] |
| same | same | `IsFollowTargetInRange` / `IsFollowGoalInRange` | In combat, "in range" uses max(coverTolerance, enemyLOSTolerance). Out of combat it uses max(tolerance, range). Z tolerance grows up to 2× as XY distance shrinks.[21] | [code] |
| same | same | `SelectScheduleManagePosition`, `SelectFailSchedule`, `UpdateFollowPosition` | Player pushing → `SCHED_MOVE_AWAY`. Path failure → mark the player and wait until they move ½ × targetMoveTolerance. Player in a vehicle → targetMoveTolerance × 1.5.[21] | [code] |
| same | same | `g_SimpleFollowFormation` (+ one other table) | followPointTolerance 168, coverTolerance 300. A second formation has 168 / 600.[21] Slot ranges, walk tolerance and other fields were not seen. | [snippet] |
| same | same | npc_playercompanion.cpp, npc_citizen17.cpp | **Not read** (search budget ran out). No teleport found in the follow code read. | — |
| Quake 3 bots | GPLv2+: code usable in GPL-compatible mods | code/game/ai_dmq3.c, ai_cmd.c | `bs->formation_dist = 3.5 * 32; //3.5 meter`, which is 112 units.[22] Accompanying lasts `TEAM_ACCOMPANY_TIME`; the ai_dmnet comment says "for 3 minutes".[23] | [snippet] |
| same | same | code/game/ai_dmnet.c → `BotLongTermGoal` (accompany branch) | If the companion is visible and within formation_dist: "if the client being followed bumps into this bot then the bot should back up". If the followed client looks toward the bot (`DotProduct(dir, dir2) > 0.7`, about a 45° cone), the bot moves out of the way. The leader branch checks `squaredist > Square(500)` to wait for followers.[23] | [snippet] |
| MBF (via PrBoom+/DOOM-iOS, GZDoom) | GPL (PrBoom GPLv2+, GZDoom GPLv3) | p_enemy.c → movement code; cvar `distfriend` | `distfriend` default 128 (range 0–999): friends "try to stay away from the player, to avoid getting in your feet".[24][25] The code backs friends away when `distfriend << FRACBITS > dist`, except in crowded cases (e.g. on a lift).[26] `monster_backing` backs off melee enemies. Helper dogs: 0–9. | [snippet] + [secondary] |
| same | same | `P_HitFriend` | Aims a line at the target. If the first thing hit is a friend, the friend doesn't fire. GZDoom keeps this ("Taken from MBF but … cleaned up").[27] | [snippet] |
| ZDoom/GZDoom bots | GPLv3 | src/playsim/bots/b_bot.h | `FRIEND_DIST 15000000/65536.` ≈ 229 MU. `SAFE_SELF_MISDIST 140` (no rockets closer). `MAX_TRAVERSE_DIST` ≈ 1526 MU ("10 meters"). `MAXMOVEHEIGHT 32`. `SPAWN_DELAY 80` tics. Forward run `0x3200`, walk `0x1900`.[28] How b_think.cpp uses FRIEND_DIST was not read. | [snippet] |
| GZDoom ZScript API | GPLv3 | `Actor.SetFriendPlayer(PlayerInfo)` | Ties a friendly actor to one player. Usable from ZScript as-is.[29] | [secondary] docs |

At his 4 cm per map unit, the shared ~112–128 unit follow distance is 4.5–5.1 m, and FRIEND_DIST is 9.2 m [inference]. The Half-Life and Source figures are in their own units and don't convert directly.

## D. VR: a character standing near the player

| Source | Type | Numbers / statement | Mark |
|---|---|---|---|
| Bailenson, Blascovich, Beall & Loomis, "Interpersonal Distance in Immersive Virtual Environments," Personality and Social Psychology Bulletin 29(7):819–833, 2003 (doi:10.1177/0146167203029007002, PMID 15018671) | Peer-reviewed study | Participants kept more distance from a virtual human's front than its back, and "gave more personal space to virtual agents who engaged them in mutual gaze". When the agent invaded their space, they moved farthest. Mean minimum distance was 0.54 m to the female and 0.46 m to the male virtual human. | [secondary] |
| Bailenson et al., "Equilibrium Theory Revisited," Presence 10(6):583–598, 2001 | Peer-reviewed study | Mutual gaze and distance trade off (Argyle & Dean): closer means less eye contact.[30][31] | [secondary] |
| Review in arXiv 2101.05300 (proxemics in a VR workshop) | Secondary review | Hall's zones: intimate < 0.45 m, personal 0.45–1.2 m, social 1.2–3.6 m, public > 3.6 m. Hecht et al.: personal space is roughly a 1 m circle, similar for avatars.[32] | [secondary] |
| Valve, Half-Life: Alyx developer commentary (transcribed on Combine OverWiki; "Fighting Combine" node, map a2_06_first_combine_skirmish, Keith Miron) | Shipped game, developer commentary | "Our early playtesting against the Half-Life 2 Combine soldier AI in VR immediately made a number of things clear. The soldiers frequently ran at players at full speed, firing all the while, and we discovered that the speed of Half-Life 2 combat was simply too overwhelming in VR." For Russell they "layer subtle head facing, and natural eye-contact on top of his performance". A node dealt with "illustrating Jeff's personal space". | [secondary] |
| Roland Shaw (Valve), A Sound Effect interview on Half-Life: Alyx | Developer interview | "the presence provided by intimate Foley was a key element in increasing the believability of NPCs".[33] | [secondary] |
| Ross Mead, Voices of VR podcast #56 | Talk/podcast | Too much eye contact is uncomfortable. People compensate by looking away or stepping back. An NPC that ignores the player moving around breaks presence.[34] | [secondary] |
| GamesBeat on Lone Echo (Ready At Dawn) | Press | Credits the game's eye contact and close physical proximity with Liv/Rhodes.[35] No numbers. | [secondary] |

## The first change for each

**A: drive the leg cycle by distance, then cap and hide.**
- Advance his walk/run phase by distance moved ÷ distance per cycle, as Half-Life's `gaitframe` does, instead of by time.
- Split the extra speed the ALS way. First lengthen the stride by moving the ankle targets further along travel, up to what the two-bone legs can reach (about 1.3× is a guess to test). Then raise the cycle rate up to 3×, ALS's cap.
- Above that (roughly 11+ MU/tic [inference]), stop chasing it. Let the feet slide and hide it with stronger forward lean and the upper body leading.
- Why: this is the only shipped pattern that stays readable. Source's 10× cap would buzz, and foot locking cannot hold [code + inference].

**B: add lean from acceleration, ALS-style.**
- Lean = his acceleration ÷ his own maximum acceleration, separately forward/back and sideways, clamped to ±1 and smoothed at about 11% per tic (ALS's 4/s at 35 Hz [recalled + inference]). Map ±1 to a chest/hip tilt of about 10–15° (my guess; ALS uses animation poses, not degrees).
- Why: at Doom speeds, lean from velocity (the Quake 3 form) would sit at 14–52°. Acceleration only spikes at starts, stops and turns, which is where weight shows [inference].
- After that, add a landing dip only above a fall-speed threshold, as ALS gates land prediction at 200 cm/s.

**C: keep the shared ~112–128 MU slot, add Quake 3's "make way" and MBF's "hold fire".**
- Stand near 112–128 MU (Quake 3 112, MBF 128, Half-Life 128).
- If the player bumps him, or looks at him within a dot of 0.7 while he is inside that distance, sidestep out of the view line.
- Before every shot, trace to the target. If the player is on the line, don't fire; strafe instead.
- Copy Valve's patience numbers: retry a failed path after 1–3 s, and drop enemies unseen for 5 s while following.
- Why: these are the behaviours players notice. Quake 3 and MBF code may be reused under the GPL. Valve's numbers may only be reused as numbers.
- Teleport only when he is out of the player's sight and far behind. None of the code read does this, so it is my design [inference].

**D: a VR stand-off distance and glance-style gaze.**
- Park at 1.5–2 m (about 38–50 MU), never closer than 1.2 m (30 MU) unless the player walks up. This puts him in Hall's social zone, as people keep from gazing agents [secondary + inference].
- Look at the player's head in short glances rather than a constant stare (equilibrium theory: closer means less gaze).
- Cap his speed within about 3 m of the player, since Valve found full-speed Half-Life 2 combatants overwhelming in VR.
- Why: in VR the head-height stare and the speed are what break presence, more than foot slide at 5 m.

## Caveats and what I could not find

- **Your repo:** I could not open Companion/HANDOFF.md or docs/MOVEMENT_SOURCES.md (fetch not permitted). So I could not check the build lane's Holden numbers. One supporting check: ALS's foot lock moves the locked foot by velocity×dt every frame [code]. At 8–30 MU/tic that is 0.3–1.1 leg lengths per tic, which agrees with "no foot lock can hold" [inference].
- **Overgrowth aschar.as:** none of the lean, landing, speed or turn constants were recovered, despite a dedicated subagent attempt. The only number is the secondhand "Movement Speed" slider (default 1, 0.1–1.5).[16] Next step: clone the repo and grep for `tilt`, `lean`, `land`, `duck`, `run_speed`, `true_max_speed`, `_walk_accel`.
- **Not read:** ALS-Refactored, ALS-Community's header defaults (marked [recalled]), the O3DE MotionMatching gem, Source's npc_playercompanion.cpp and npc_citizen17.cpp, Half-Life's schedule.cpp walk/run switch (190/270, [recalled]), ZDoom b_think.cpp, Quake 3's `CG_RunLerpFrame`, and any GZDoom model mod handling high-speed legs.
- **Source code provenance:** the Source follow and anim-state code was read in third-party mirrors of Valve files (AlliedModders/Dota SDK, Perforce Swarm SDK copy, a CS:GO mirror). Values can differ slightly from the Source SDK 2013 branch.
- **Licence notes:** these are my reading, not legal advice. Valve SDK code cannot be copied into a GZDoom mod. GPL code can be copied only if the mod ships under GPL-compatible terms. MIT code needs its notice kept.
- **Unit caveat:** Half-Life and Source units and Doom map units are different scales. Distances in their rows are in their own units.

## Sources

1. https://github.com/id-Software/Quake-III-Arena/blob/master/code/cgame/cg_players.c
2. https://github.com/ValveSoftware/halflife/blob/master/cl_dll/GameStudioModelRenderer_Sample.cpp
3. https://github.com/ValveSoftware/halflife/blob/master/cl_dll/StudioModelRenderer.cpp
4. https://github.com/perilouswithadollarsign/cstrike15_src/blob/master/game/shared/base_playeranimstate.cpp
5. https://swarm.workshop.perforce.com/files/guest/knut_wikstrom/ValveSDKCodegame_shared/base_playeranimstate.cpp
6. http://www.fortress-forever.com/diff/EP1toFF/game_shared/base_playeranimstate.cpp
7. https://github.com/pmrowla/hl2sdk-csgo/blob/master/game/shared/base_playeranimstate.cpp
8. https://github.com/PanicPetal/ALS-Community/blob/main/Source/ALSV4_CPP/Private/Character/Animation/ALSCharacterAnimInstance.cpp
9. https://github.com/dyanikoglu/ALS-Community/discussions/320
10. https://github.com/guillaumeblanc/ozz-animation/blob/master/samples/two_bone_ik/sample_two_bone_ik.cc
11. https://guillaumeblanc.github.io/ozz-animation/samples/foot_ik/
12. https://www.wolfire.com/blog/2022/04/Overgrowth-Open-Source-Announcement/
13. https://github.com/WolfireGames/overgrowth/blob/main/Data/Scripts/aschar.as
14. https://news.slashdot.org/story/22/04/25/0023226/wolfire-games-open-sources-overgrowth-after-14-years-of-development
15. https://wiki.wolfire.com/index.php/Character_Control_Script
16. https://steamcommunity.com/app/25000/discussions/0/540740500997487246/?l=french
17. https://github.com/ValveSoftware/halflife/blob/master/dlls/barney.cpp
18. https://github.com/ValveSoftware/halflife/blob/master/dlls/scientist.cpp
19. https://swarm.workshop.perforce.com/files/guest/sam_stafford/p4hl/src/dlls/talkmonster.h?v=1
20. https://swarm.workshop.perforce.com/files/guest/sam_stafford/p4hl/src/dlls/talkmonster.cpp
21. https://github.com/paralin/hl2sdk-dota/blob/master/game/server/ai_behavior_follow.cpp
22. https://github.com/id-Software/Quake-III-Arena/blob/master/code/game/ai_dmq3.c
23. http://anon.cs.rochester.edu/trac/quagents/browser/quagents/trunk/ioquake3/code/game/ai_dmnet.c?rev=59
24. https://sourceforge.net/p/doomlegacy/svn/1396/tree//legacy_one/trunk/src/p_enemy.c
25. https://www.doomworld.com/mellow/botdesc.htm
26. https://github.com/id-Software/DOOM-iOS/blob/master/code/prboom/p_enemy.c
27. https://github.com/coelckers/gzdoom/blob/master/src/playsim/p_enemy.cpp
28. https://github.com/ZDoom/gzdoom/blob/master/src/playsim/bots/b_bot.h
29. https://zdoom-docs.github.io/staging/Api/Base/Actor.html
30. https://dl.acm.org/doi/fullHtml/10.1145/3613904.3642244
31. https://www.semanticscholar.org/paper/Equilibrium-Theory-Revisited:-Mutual-Gaze-and-Space-Bailenson-Rex/6f6c8098453655cb7ed5ce4e90d64bef8ecaef93
32. https://arxiv.org/pdf/2101.05300
33. https://www.asoundeffect.com/half-life-alyx-vr-sound/
34. https://voicesofvr.com/56-ross-mead-on-designing-social-behaviors-body-language-for-virtual-human-npcs/
35. https://gamesbeat.com/lone-echo-nails-the-3-keys-to-vr-gaming/
