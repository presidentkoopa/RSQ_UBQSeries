# ShieldSaw: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `ShieldSaw/zscript/ssq/`.

## The short version, for the owner

**What it costs today.** Under 0.3% of the game's logic time; 0.07 ms a tic when last timed. It is small and mostly sound.

**What is left is what your decisions left behind.** The shield once lived on your back, your neck or your shoulder. You ended that ("it does not live anywhere by default"), but much of the code still runs or is carried along:

1. With the shield away, it still works out every tic which way your body faces and sends it as an event when it changes. Only a shield in the hand needs that.
2. With the shield away, it still places an invisible shield at your waist every tic, reading four settings to do so.
3. 15 settings are read by nothing. 30 of 117 have no menu row.

**A fault you may have felt.** Revving and throwing listen to the left trigger as the game really sends it (alt fire). Painting the rings listens only to the other name, the one that by the mod's own note needs the grip held. Your own layout sends the other name, so you likely never met it. A player on the stock binding can rev the saw and ring nobody. One line to fix. See section 7.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Take the "hangs on your body" part out, with its 26 settings? | Its work each tic, and script nobody reaches | Nothing: it cannot be switched on today | Yes. If you ever want it back, it is in the history |
| 2 | The lock rings use the drawing that turned your voxels gray. Redraw them? | No gray voxels while you mark targets | A ring picture made in its color, in place of a tint | Yes, together with the other mods |

## 1. What it does for the player

One key puts a round shield with a saw's edge in your off hand. Whatever crosses its face stops there: fireballs fly back the way you swing, bullets are turned at the muzzle, claws stagger their owner. Shove it to bash, hold it on a body to grind, or paint targets with the trigger and throw it: it cuts from one to the next and comes home to your hand.

## 2. Features

`ShieldSaw/README.md:13-46` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Draw, put away, recall by one key | state.zs:957-1080 | none bound | "ONE BUTTON TO PUT SAW IN OFFHAND OR SWAP FOR PREVIOUS WEAPON" |
| 2 | Revving, grinding | guard.zs:1050-1180, state.zs:504-526 | Grind Damage 6 | "OFFHAND FIRE REV / UNLOCK TARGET" |
| 3 | Rings on up to five targets | state.zs:846-952 | 25 degrees; kept 175 tics | |
| 4 | Throw on letting go in a swing; the disc's path, bounces, cuts, return | state.zs:575-650, state.zs:1048-1080, disc.zs:242-620 | Hit Tiers on; Catch on | "it sends the projectile directly back to the attacker"; "just make it always return to hand"; "HARDER THROW TO THROW HARDER AND MORE DAMAGE" |
| 5 | Blocks: missiles, bullets at the muzzle, melee, perfect blocks | guard.zs:361-700, guard.zs:710-748, state.zs:1219-1260 | all on | "tighten up the block to plate size" |
| 6 | Bash and wall slam | guard.zs:900-1000 | on, on | "some kind of movement dash forward so we can close and bash" |
| 7 | Saber laid over the shield widens it | state.zs:1500-1553 | on | |
| 8 | Main gun reloads on a flick | offflick.zs:32-56 | none | |
| 9 | Hand switches, Wheel picks, pinning | state.zs:492-500, state.zs:740-810 | Keep Shield | |

A disc in the air does not cross a map change; the shield is then simply away (state.zs:434-438, state.zs:501).

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `ssq_start` | nosave bool | true | Start With Shield | state.zs:402 | - |
| `ssq_cut_damage` | nosave float | 1.0 | Throw Damage (0.2 to 5.0) | disc.zs:557 | - |
| `ssq_locks` | nosave int | 5 | Max Locks (0 to 5) | disc.zs:121 | - |
| `ssq_lock_cone` | nosave float | 16 | Lock Cone (2.0 to 60.0) | disc.zs:254 | - |
| `ssq_lock_button` | nosave int | 2 | none | **nothing** | - |
| `ssq_lock_mark_scale` | nosave float | 1.0 | Ring Size (0.25 to 3.0) | state.zs:949 | - |
| `ssq_lock_range` | nosave float | 1200.0 | Lock Range (128.0 to 4000.0) | state.zs:832, guard.zs:761, disc.zs:255 | - |
| `ssq_lock_keep` | nosave float | 60.0 | Lock Keep Angle (10.0 to 120.0) | state.zs:833 | - |
| `ssq_lock_grace` | nosave int | 105 | Out of Sight Grace (0 to 350) | state.zs:883 | - |
| `ssq_paint_every` | nosave int | 3 | Lock Gap (1 to 20) | state.zs:900 | - |
| `ssq_keep_marks` | nosave int | 175 | Rings Kept (0 to 525) | state.zs:861 | - |
| `ssq_return_speed` | nosave float | 22.0 | Return Speed (8.0 to 60.0) | disc.zs:424 (+1) | - |
| `ssq_cruise_gain` | nosave float | 0.05 | Disc Wind Up (0.0 to 0.2) | disc.zs:347 | - |
| `ssq_cruise_max` | nosave float | 34.0 | Disc Top Speed (10.0 to 60.0) | disc.zs:348 (+1) | - |
| `ssq_home_patience` | nosave int | 105 | Return Patience (35 to 350) | disc.zs:414 | - |
| `ssq_catch_radius` | nosave float | 24.0 | Catch Radius (4.0 to 64.0) | disc.zs:436 | - |
| `ssq_catch` | nosave bool | true | Return to Hand | disc.zs:432 (+1) | - |
| `ssq_perfect` | nosave bool | true | Perfect Block | guard.zs:550 | - |
| `ssq_perfect_speed` | nosave float | 25.0 | Perfect Block Speed (10 to 150) | guard.zs:555 | - |
| `ssq_crumb_every` | nosave int | 4 | Breadcrumb Gap (1 to 20) | disc.zs:357 | - |
| `ssq_tiers` | nosave bool | true | Hit Tiers | disc.zs:560 | - |
| `ssq_bd22` | nosave bool | true | BD22 Monsters | disc.zs:570 | - |
| `ssq_tier_fodder` | nosave int | 70 | Bisect Limit (0 to 400) | disc.zs:561 | - |
| `ssq_tier_mid` | nosave int | 600 | Embed Limit (0 to 4000) | disc.zs:562 | - |
| `ssq_embed_tics` | nosave int | 21 | Embed Time (0 to 140) | disc.zs:612 | - |
| `ssq_embed_dps` | nosave int | 3 | Embed Damage (0 to 20) | disc.zs:399 | - |
| `ssq_glance_scale` | nosave float | 0.4 | Glance Damage (0.0 to 2.0) | disc.zs:621 | - |
| `ssq_rev_tics` | nosave int | 21 | Rev Time (1 to 70) | shield.zs:45 (+3) | - |
| `ssq_grind_damage` | nosave int | 6 | Grind Damage (0 to 40) | guard.zs:294 (+1) | - |
| `ssq_grind_every` | nosave int | 4 | Grind Gap (1 to 20) | guard.zs:1071 | - |
| `ssq_rev_throw_bonus` | nosave float | 0.6 | Rev Throw Bonus (0.0 to 2.0) | disc.zs:557 | - |
| `ssq_guard` | nosave bool | true | Shield Blocks | state.zs:270 (+17), guard.zs:15 (+3), disc.zs:223 (+1), 2 more files | Gore |
| `ssq_block_double` | nosave bool | false | Double Block Size | guard.zs:149 | - |
| `ssq_store_to` | nosave int | 0 | none | **nothing** | - |
| `ssq_guard_stowed` | nosave bool | true | none | guard.zs:258 | Gore |
| `ssq_yield_offhand` | nosave int | 0 | Off Hand Switch | state.zs:500 | - |
| `ssq_deflect` | nosave int | 1 | Blocked Shots | guard.zs:483 | - |
| `ssq_deflect_aim` | nosave int | 3 | Turned Shots Go | state.zs:375, guard.zs:795 (+1) | - |
| `ssq_deflect_swing` | nosave float | 3.0 | Swing Steers Shots (0.0 to 6.0) | guard.zs:806 | - |
| `ssq_deflect_assist` | nosave float | 14.0 | Deflect Assist (0.0 to 45.0) | guard.zs:812 | - |
| `ssq_sweep` | nosave int | 1 | Turn Shots Early | guard.zs:714 | - |
| `ssq_sweep_lead` | nosave float | 1.0 | Early Turn Lookahead (1.0 to 6.0) | state.zs:380, guard.zs:720 | - |
| `ssq_sweep_pad` | nosave float | 0.0 | Guard Margin (0.0 to 60.0) | state.zs:378, guard.zs:601 (+1) | - |
| `ssq_sweep_boost` | nosave float | 1.0 | Turned Shot Speed (0.25 to 3.0) | guard.zs:836 | - |
| `ssq_hitscan_guard` | nosave int | 1 | Muzzle Block | state.zs:1221 | - |
| `ssq_hitscan_return` | nosave int | 1 | Return Bullets | guard.zs:636 | - |
| `ssq_hitscan_damage` | nosave float | 1.0 | Bullet Return Damage (0.0 to 3.0) | guard.zs:641 | - |
| `ssq_melee` | nosave int | 2 | Blocked Melee | guard.zs:472 | - |
| `ssq_stagger_push` | nosave float | 12.0 | Melee Shove (0.0 to 40.0) | guard.zs:479 | - |
| `ssq_bash` | nosave bool | true | Shield Bash | state.zs:647, guard.zs:1093 | - |
| `ssq_bash_speed` | nosave float | 70 | Bash Speed (10 to 400) | guard.zs:1016 (+1) | - |
| `ssq_bash_damage` | nosave float | 1.0 | Bash Damage (0.1 to 8.0) | guard.zs:900 | - |
| `ssq_bash_reach` | nosave float | 1.2 | Bash Reach (1.0 to 2.0) | state.zs:656, guard.zs:1099 | - |
| `ssq_bash_los` | nosave bool | true | Bash Needs Sight | guard.zs:1102 | - |
| `ssq_bash_sustain` | nosave float | 0.6 | Leaned Bash (0 to 1) | guard.zs:1086 | - |
| `ssq_bash_knock` | nosave float | 1.35 | Bash Knockback (0.0 to 3.0) | guard.zs:933 | - |
| `ssq_bash_lift` | nosave float | 2.5 | Bash Lift (0.0 to 8.0) | guard.zs:936 | - |
| `ssq_slam` | nosave bool | true | Wall Slam | state.zs:1403 (+1) | - |
| `ssq_slam_damage` | nosave float | 1.0 | Wall Slam Damage (0.0 to 4.0) | state.zs:1457 | - |
| `ssq_slam_min` | nosave float | 3.0 | Wall Slam Bump (0.0 to 10.0) | state.zs:1440 | - |
| `ssq_slam_stun` | nosave int | 8 | Wall Slam Stun (0 to 20) | state.zs:1471 (+1) | - |
| `ssq_hitstop` | nosave bool | false | Hit Stop | guard.zs:357 (+2) | - |
| `ssq_hitstop_tics` | nosave int | 4 | Hit Stop Tics (1 to 10) | guard.zs:358 (+1) | - |
| `ssq_perfect_slowmo` | nosave bool | false | Perfect Block Slow Motion | guard.zs:271 (+2) | SlowMo |
| `ssq_brace` | nosave bool | true | Saber Over Shield | state.zs:1502, guard.zs:340 | - |
| `ssq_brace_widen` | nosave float | 1.3 | Brace Block Size (1.0 to 2.0) | state.zs:1389, guard.zs:341 | - |
| `ssq_brace_gap` | nosave float | 15.0 | Brace Gap (0.0 to 40.0) | state.zs:1527 | - |
| `ssq_plate_f` | nosave float | -15.4 | Disc Forward (-40.0 to 10.0) | state.zs:272, guard.zs:110 | - |
| `ssq_plate_l` | nosave float | 8.4 | Disc Side (-25.0 to 25.0) | state.zs:273, guard.zs:111 | - |
| `ssq_plate_u` | nosave float | -5.0 | Disc Up (-25.0 to 25.0) | state.zs:274, guard.zs:112 | - |
| `ssq_plate_radius` | nosave float | 28.5 | Block Radius (10.0 to 60.0) | guard.zs:129 | - |
| `ssq_plate_thick` | nosave float | 4.0 | Block Depth (2.0 to 60.0) | state.zs:379, guard.zs:165 | - |
| `ssq_plate_blades` | nosave float | 2.5 | Revved Blade Reach (0.0 to 15.0) | guard.zs:129 | - |
| `ssq_shield_scale` | nosave float | 1.5 | Shield Size (1.0 to 1.5) | guard.zs:93 | - |
| `ssq_roll_sign` | nosave float | 1.0 | Spin Direction | disc.zs:224 | - |
| `ssq_start_drawn` | user bool | false | Start in Hand | state.zs:411 | - |
| `ssq_feedback` | user bool | true | Block Feedback | state.zs:1473, guard.zs:446 (+5), shield.zs:239 | - |
| `ssq_spatial` | user bool | true | Positional Sound | shield.zs:257 | - |
| `ssq_mount_fwd` | user float | -27.0 | none | **nothing** | - |
| `ssq_mount_side` | user float | 12.0 | none | **nothing** | - |
| `ssq_mount_up` | user float | -30.0 | none | **nothing** | - |
| `ssq_mount_reach` | user float | 30.0 | none | **nothing** | - |
| `ssq_zone_scale` | nosave float | 2.2 | none | **nothing** | - |
| `ssq_mount_spot` | user int | 2 | none | **nothing** | - |
| `ssq_back_fwd` | user float | -30.0 | none | state.zs:385 | - |
| `ssq_back_side` | user float | 10.0 | none | **nothing** | - |
| `ssq_back_up` | user float | -62.0 | none | state.zs:385 | - |
| `ssq_back_reach` | user float | 30.0 | none | state.zs:385 | - |
| `ssq_neck_fwd` | user float | -22.0 | none | state.zs:385 | - |
| `ssq_neck_side` | user float | 8.0 | none | **nothing** | - |
| `ssq_neck_up` | user float | -18.0 | none | state.zs:385 | - |
| `ssq_neck_reach` | user float | 26.0 | none | state.zs:385 | - |
| `ssq_neck_pivot` | user float | 9.0 | none | **nothing** | - |
| `ssq_body_hands` | user int | 0 | none | state.zs:369 | - |
| `ssq_body_catch` | user int | 0 | none | **nothing** | - |
| `ssq_recenter_hands` | user int | 1 | none | **nothing** | - |
| `ssq_rig_body` | user int | 1 | Turn With the Rig | state.zs:172 | - |
| `ssq_show` | user int | 1 | none | state.zs:1117 | - |
| `ssq_back_yaw` | user float | 0.0 | none | state.zs:1119 | - |
| `ssq_back_pitch` | user float | 0.0 | none | state.zs:1120 | - |
| `ssq_back_roll` | user float | 0.0 | none | state.zs:1121 | - |
| `ssq_mount_scale` | user float | 1.0 | none | state.zs:1122 | - |
| `ssq_shoulder_use` | user bool | false | none | **nothing** | - |
| `ssq_offhand_cycle` | user bool | true | Offhand Weapon Cycle | state.zs:554 (+1) | - |
| `ssq_lock_input` | user int | 2 | none | state.zs:355 | - |
| `ssq_marker` | user int | 0 | none | **nothing** | - |
| `ssq_held_x` | user float | 0.0 | Held X (-20.0 to 20.0) | state.zs:1197, shield.zs:175 | - |
| `ssq_held_y` | user float | 0.0 | Held Y (-20.0 to 20.0) | state.zs:1196, shield.zs:175 | - |
| `ssq_held_z` | user float | 0.0 | Held Z (-20.0 to 20.0) | state.zs:1198, shield.zs:175 | - |
| `ssq_held_yaw` | user float | 0.0 | Held Yaw (-90.0 to 90.0) | state.zs:1182, shield.zs:176 | - |
| `ssq_held_pitch` | user float | 0.0 | Held Pitch (-90.0 to 90.0) | state.zs:1183, shield.zs:176 | - |
| `ssq_held_roll` | user float | 0.0 | Held Roll (-90.0 to 90.0) | state.zs:1184, shield.zs:176 | - |
| `ssq_held_world` | user int | 2 | Others See Shield | state.zs:1131 | - |
| `ssq_debug` | user bool | false | Debug Log | state.zs:523 (+20), guard.zs:410 (+4), disc.zs:161 | - |
| `ssq_debug_ring` | user bool | false | Show Block Area | guard.zs:1063 | - |
| `ssq_bounces` | nosave int | 3 | Wall Bounces (0 to 6) | disc.zs:231 | - |
| `ssq_cfgver` | user int | 0 | none | state.zs:348 | - |

## 4. What others rely on

**`SSQ_ScoreService`** (score.zs:112-180): `blocked`, `perfect`, `returned`, `returned.from`, `grind.held`, `disc.grinding`, `thrown.leg`, `locked`, and `menu.locked` for menus. Asked by Score (at each hit), Visual Rewards (for its bars) and Controls.

**Names others read:** `SSQ_ShieldSaw` (Controls, Optimization, Gun Bonsai VR, Melee, Score, SlowMo, Tactical Rig, Wheel, weapon sets), the setting `ssq_guard` (Optimization), and that class names begin with `ssq` (Distance Grab, Monsters, Saber, SlowMo and others).

**What it asks of others:** Tactical Rig (body direction, is the hand in a holster), Wheel (was the off hand picked), Gun Bonsai VR (20 upgrades), Saber (is it lit). Missing ones are skipped.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, always | Body direction kept and sent | state.zs:161-213 | Needed with the shield in the hand (a head turn must not read as a bash, state.zs:1297-1305); wasted while it is away |
| Every tic, carrying the shield, stowed | A hidden shield placed, four settings read, an invisible object alive | state.zs:1111-1124 | Dead |
| Every tic | `MountTick` and `SendAim` are called and leave on their first line | state.zs:223-227, state.zs:1594-1596 | Dead |
| Every tic, shield in hand | Pose sent, plate worked out, every missile in the level tested against it | state.zs:1559-1589, guard.zs:710-748 | Needed |
| Every tic, always | The list of missiles cleaned | state.zs:425-432 | Only with the shield out |
| Every missile fired by anyone | Put on the list | state.zs:420-424 | Same. Saber (`QuestSaber/zscript.txt:7595`), Melee (`Melee/zscript/rsqml/gloves.zs:1026`) and Grenade (`Grenade/zscript/rsqgn/hand.zs:250`) each keep such a list too |
| Every bullet fired by a monster | Does the plate stop it | state.zs:1219-1260 | Leaves early when the shield is away |
| Every 3rd tic, painting | Targets searched | state.zs:900-910 | Fine |
| Every 35 tics | Upgrade levels for the menu | state.zs:446-455 | Fine |

**What was measured** (earlier lanes)

- The handler 0.10 to 0.07 ms a tic (`TestRig/proftool/README.md:187`).
- Revving cost nothing that could be measured (`design/code_read_2026-12-12/proof/perf/RESULT.md`).

## 6. Against the engine

**Does it right.** It found that a missile is never in the engine's block lists, and keeps its own list (state.zs:413-418). The start of a monster's bullet is worked out by the engine's own formula, so a block at the muzzle is exact.

**Does by hand what the engine does.** Four mods each remember every missile. One list for the series would serve all: ShieldSaw, Saber, Melee, Grenade.

**Fights the engine.** `AddShaded` for the rings (state.zs:950, disc.zs:714). See `TextureLights/zscript/rstl/frames.zs:26-32`.

## 7. Faults found

1. **The README gives Offhand Weapon Cycle as off** (`ShieldSaw/README.md:40`). It ships on.
2. **Rings may not come with the trigger alone.** The rev (shield.zs:127) and the throw (state.zs:516) take the off trigger under both of its names, off-hand attack and alt fire, because "QZD sends it as alt fire" and the other "only came with the grip held" (state.zs:514-515). The engine's stock binding agrees: `ltrigger +altattack` (`wadsrc/static/engine/commonbinds.txt`, line 56). Your written layout has the left trigger on off-hand attack (`design/CONTROLS_MAP.md:91`), and there the rings work. The ring code was not changed with them: it takes only off-hand attack (state.zs:857).
3. **Dead code runs each tic** (section 5) and 15 settings do nothing: `ssq_lock_button`, `ssq_store_to`, `ssq_mount_fwd`, `ssq_mount_side`, `ssq_mount_up`, `ssq_mount_reach`, `ssq_zone_scale`, `ssq_mount_spot`, `ssq_back_side`, `ssq_neck_side`, `ssq_neck_pivot`, `ssq_body_catch`, `ssq_recenter_hands`, `ssq_shoulder_use`, `ssq_marker`.
4. **Gun Bonsai's Back Plate upgrade can do nothing** while the shield hangs nowhere: its test needs the mount, which is always off (guard.zs:241, state.zs:225).

## 8. How to rebuild it

**The shape.** As it is, less the body part: *hand* (draw, keep, put away), *plate* (blocks), *throw and disc*. All asleep while the shield is away and no disc flies.

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Body part out** (your call 1); the body direction kept only with the shield in the hand | Four jobs a tic while the shield is away, an object, 26 settings | Counted | None |
| 2 | **One missile list for the series** | Three of four lists: a push for each missile and a clean each tic in each | Expected | Same |
| 3 | **Plate test only near you** | It already leaves far missiles early; keep | None | Same |
| 4 | **Rings without shade** (your call 2) | No gray voxels | Follows from the lighting's finding | Same colors |

**Risks**

- Old saves hold `SSQ_Handler` with its lists. Keep the class name.
- Blocks are exact to the plate's edge on purpose. Compare with recorded shots.

**Start-up weight**

| | |
|---|---|
| Script lines | 7,237 |
| Classes | 44 |
| Models, pictures, sounds | 14 (3.12 MB), 184 (1.29 MB), 21 (0.64 MB) |
| Settings | 117; 77 are the free kind |

**What a rebuild must not lose:** letting go without a swing never throws; no throw in the first 10 tics or from a holster; a caught disc is always back in the hand; the shield steps aside for a Wheel pick; an ally's bullets are not eaten.

## 9. Not known, and the one test

Nothing that would change the plan. **The one test:** with the stock binding (`ltrigger +altattack`), hold the left trigger alone on a monster: does a ring come? After step 1: draw, block, throw, catch, change maps, load a save.

## 10. Parked for 3.0 on REMA (online play)

Not for now. This is one of the best prepared mods: pose, brace and body already travel as events and the plate is worked out from them on every machine.
