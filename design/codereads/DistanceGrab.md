# Distance Grab: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `DistanceGrab/zscript/rsqdg/`.

## The short version, for the owner

**What it costs today.** 0.9% of the game's logic time. It was cut hard on 2026-11-27 and again since. Fourteen handlers still run every tic, and each starts by asking the same things: which hand is where, is the palm out, is the hand busy, what are the settings.

**The way to make it fast without changing the feel:**

1. **One look at the hands, one look at the settings, a tic.** 83 of the 96 settings are of the kind that must be found by name each time they are read; around fifty such reads happen every tic. Read them once, or make them the free kind.
2. **One search round the hands.** Up to four searches of the map run in the same tic while palms are out: pickups in reach, monsters in reach, barrels near you, things at each palm for the grip.
3. **Nothing while nothing can happen.** With both palms in and nothing held or flying, one check should be the whole cost. Today the walk-up grab still searches round both hands every tic.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Change how the green glow is drawn on the thing you aim at? It is a stencil sprite, the kind that turned your voxels gray | It may cure gray models while a palm points at something | A green picture made ahead of time in place of a stencil of the thing's own shape. Or use the color pulse that voxels already get | Look first: aim at an ammo box next to a voxel barrel and see if the barrel goes gray |
| 2 | Make the settings the free kind? | The largest single saving here | Your Distance Grab settings go back to their defaults once | Yes, in the same build as other mods, with one reset |

**A thing to fix soon:** the README gives the wrong defaults for three rows (section 7).

## 1. What it does for the player

Turn your palm out at something across the room and a blue beam finds it. It glows green: it is yours. Flick your wrist and it leaps to your hand in an arc, like the gravity gloves in Alyx. Ammo and health are used as they land, guns go to the hand that caught them, barrels stay in your grip, heavy and swinging.

Carry a barrel as a shield, hit with it, hand it to the other hand, or throw it. Point the free palm at a monster and the barrel homes in on it. Close things you simply grip.

## 2. Features

`DistanceGrab/README.md:12-66` has every row for the player. Six handlers last a level and are saved; the tables, the hands and the throw reader last the session.

| # | What | What starts it | Settings (default) | After; your words |
|---|---|---|---|---|
| 1 | Beam from a palm turned out; dot, cone | Palm within 30 degrees of a quarter turn (laser.zs:349-560) | Beam on; Dot, Cone, Show When Idle off | "should it just be the beam?" |
| 2 | The lock: green glow, breathing; a tick, then a low hum | The best thing in a 12 degree cone, 512 units, in sight (aim.zs:239-253, cone.zs:54-190) | Aim Width 12; Reach 512; Line of Sight on; Lock Delay 0 | Kept while the palm is out |
| 3 | What may be taken: ten kinds, each a switch | (policy.zs) | all on but Corpses | "i don't want to grab corpses"; "expanded pickup options" |
| 4 | The pull: a solved arc to the palm, spin, tumble, trail | Flick up and roll back (grab.zs, flight.zs:873-1117) | Flight Path Arc; 13 to 30 tics; spin and flutter | "did you play Alyx? ... lumberingly launch themselves into the air in a massive arc"; "smoother, quicker arc / travel time, rotating, some life" |
| 5 | Catch: thud, tick, green bloom; used at once, or AMMO FULL | Within 24 units of an open palm (flight.zs:400-790) | Use On Catch on; Catch Window 12 | "Say AMMO FULL, drop it"; "a weapon caught in the off hand is equipped, every time" |
| 6 | Carry on a spring, sagging with weight, tipping with the wrist | Barrels, or anything with Use On Catch off (hold.zs:671-1000) | distances, stiffness; Break Distance 1.5 m | |
| 7 | Heavy things slow you | A carry (hold.zs:1148-1171) | off | "NO I DO NOT WANT THIS" (12-15) |
| 8 | Throw: only barrels fly; all else is set down | Release in a swing (throwcore.zs, throw.zs) | Barrel Blast 4 m/s; Impact Damage 15; Stagger 20; Hit Stop 3 | "i would only throw a barrel"; "throw kills with weight"; "barrels blow on impact" |
| 9 | With Melee, a barrel's throw is Melee's | (hold.zs:500-540) | none | "Barrel throwing was never satisfying ... I'd love a new solution" |
| 10 | Two hands on one thing: half the weight | The other palm laid on it | Two Hand Lift 2 | your pick |
| 11 | Swing hits; body shield | A carried thing moving into a monster, or a shot into it (hold.zs:960-1138) | on, on | |
| 12 | Barrel Lock On: the free palm marks a monster, the barrel steers to it | A barrel held or near (lockon.zs:208-290) | on | |
| 13 | Walk-up grab with the grip | A thing within 0.30 m (near.zs:175-304) | on | |
| 14 | Stands down while two-handing a gun, punching, or in a holster | (reach.zs:195-330) | Not With Melee on; Two Hand Reach 0.2 | "DISTANCE GRAB IS GESTURE BASED" |
| 15 | Buzz: approach ticks, hum, held-back rumble | (feel.zs:559-610) | Haptics, Rumble on | |
| 16 | No false flick or throw on a snap turn or a save | (aim.zs:119-231, aim.zs:560-735) | none | "snap turn still fires attacks when snap-turning rapidly" |
| 17 | Long Arm: reach grows | Gun Bonsai VR (reach.zs:560-575) | none | |

A death or switching it off ends locks, stops pulls and puts carried things down. A load keeps a carry.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqdg_on` | user bool | true | Distance Grab | lockon.zs:61, aim.zs:63, grab.zs:348, 5 more files | - |
| `rsqdg_reach` | user float | 512.0 | Reach (64 to 2048) | lockon.zs:61 (+23), aim.zs:63 (+18), grab.zs:179 (+15), 12 more files | - |
| `rsqdg_spread` | user float | 12.0 | Aim Width (2 to 45) | lockon.zs:235, cone.zs:64 (+1), laser.zs:574 | - |
| `rsqdg_sight` | user bool | true | Line of Sight | lockon.zs:131 (+1), cone.zs:100 (+1) | - |
| `rsqdg_corpses` | user bool | false | Corpses | aim.zs:507, policy.zs:336 | - |
| `rsqdg_barrels` | user bool | true | Barrels | policy.zs:333 | - |
| `rsqdg_flares` | user bool | true | Flares | policy.zs:342 | - |
| `rsqdg_weapons` | user bool | true | Weapons | policy.zs:334 | - |
| `rsqdg_powerups` | user bool | true | Powerups | policy.zs:335 | - |
| `rsqdg_ammo` | user bool | true | Ammo | policy.zs:337 | - |
| `rsqdg_health` | user bool | true | Health | policy.zs:338 | - |
| `rsqdg_armor` | user bool | true | Armor | policy.zs:339 | - |
| `rsqdg_keycards` | user bool | true | Keys | policy.zs:340 | - |
| `rsqdg_bonuses` | user bool | true | Bonuses | policy.zs:341 | - |
| `rsqdg_near` | user bool | true | Walk Up Grab | MAPINFO.txt:62, grab.zs:412, hold.zs:751, 3 more files | - |
| `rsqdg_near_m` | user float | 0.30 | Walk Up Reach (0.1 to 0.6) | near.zs:177 | - |
| `rsqdg_keys_main` | user string | "446" | Main Grip Key Codes | near.zs:88 | - |
| `rsqdg_keys_off` | user string | "443 436" | Off Grip Key Codes | near.zs:89 | - |
| `rsqdg_palm_roll` | user float | 90.0 | Palm Roll (0 to 180) | reach.zs:111 | Melee |
| `rsqdg_palm_tol` | user float | 30.0 | Roll Tolerance (5 to 90) | reach.zs:112 | Melee |
| `rsqdg_palm_pitch` | user float | -30.0 | Min Hand Pitch (-90 to 60) | reach.zs:116 | - |
| `rsqdg_jump_m` | user float | 1.0 | Pose Jump Cutoff (0.25 to 3.0) | aim.zs:207 | - |
| `rsqdg_lock_dwell` | user int | 0 | Lock Delay (0 to 35) | grab.zs:430 | - |
| `rsqdg_yield` | user bool | true | Not With Melee | reach.zs:189 | - |
| `rsqdg_twohand_r` | user float | 0.2 | Two Hand Reach (0.0 to 0.4) | reach.zs:306 | - |
| `rsqdg_lightup` | user bool | true | Recolor Target | tell.zs:138 | - |
| `rsqdg_glow` | user bool | true | Target Glow | glow.zs:18, tell.zs:29 (+4) | - |
| `rsqdg_glow_a` | user float | 1.0 | Glow Brightness (0.25 to 2.0) | tell.zs:70 | - |
| `rsqdg_voxel_flash` | user bool | true | Voxel Flash | tell.zs:111 | - |
| `rsqdg_flash` | user float | 24.0 | Pulse Period (6 to 70) | tell.zs:146, laser.zs:556 | - |
| `rsqdg_flick_deg` | user float | 5.0 | Flick Strength (1 to 20) | grab.zs:297 | - |
| `rsqdg_flight_speed` | user float | 12.0 | Pull Speed (2 to 40) | flight.zs:187 (+1) | - |
| `rsqdg_steer` | user float | 40.0 | Steering (5 to 150) | flight.zs:1103 | - |
| `rsqdg_pull_kg` | user float | 10.0 | Pull Strength (1 to 100) | mass.zs:203, hold.zs:821 | - |
| `rsqdg_flight_gravity` | user bool | false | Pull Gravity | flight.zs:250 (+1) | - |
| `rsqdg_flight_mode` | user int | 2 | Flight Path | menurows.zs:13, flight.zs:243 | - |
| `rsqdg_arc_apex` | user float | 1.0 | Lob Height (0.25 to 3.0) | flight.zs:1347 | - |
| `rsqdg_flight_duck` | user bool | true | Duck Under Doors | flight.zs:1386 | - |
| `rsqdg_flight_radius` | user float | 2.0 | Flight Width (1 to 16) | hold.zs:204, flight.zs:266 (+1) | - |
| `rsqdg_flight_timeout` | user float | 140.0 | Give Up After (35 to 350) | flight.zs:309 | - |
| `rsqdg_catch_radius` | user float | 24.0 | Catch Distance (8 to 64) | flight.zs:891 (+2) | - |
| `rsqdg_catch_hold` | user float | 12.0 | Catch Window (1 to 16) | aim.zs:513, flight.zs:1044 | - |
| `rsqdg_catch_takes` | user bool | true | Use On Catch | near.zs:355, flight.zs:389 (+3) | - |
| `rsqdg_throw_stun` | user float | 20.0 | Stagger From (5 to 100) | throw.zs:521 | - |
| `rsqdg_throw_spin` | user float | 1.0 | Throw Spin (0.0 to 3.0) | lockon.zs:461, hold.zs:465 | - |
| `rsqdg_trail` | user bool | true | Pull Trail | flight.zs:984 | - |
| `rsqdg_dust` | user bool | true | Landing Dust | throw.zs:579 | - |
| `rsqdg_lockon` | user bool | true | Barrel Lock On | MAPINFO.txt:62, lockon.zs:24 (+3), tell.zs:64, 3 more files | - |
| `rsqdg_swing` | user bool | true | Swing Hits | hold.zs:934 | - |
| `rsqdg_swing_mps` | user float | 3.0 | Swing Hits From (1.0 to 8.0) | hold.zs:943 | - |
| `rsqdg_hitstop` | user int | 3 | Hit Stop | throw.zs:537 | - |
| `rsqdg_sounds` | user bool | true | Sounds | feel.zs:498 (+1) | - |
| `rsqdg_two_hand` | user float | 2.0 | Two Hand Lift (1.0 to 4.0) | hold.zs:1041 (+1) | - |
| `rsqdg_body_shield` | user bool | true | Body Shield | hold.zs:188 (+1) | - |
| `rsqdg_throw_j` | user float | 15.0 | Impact Damage (2 to 60) | throw.zs:478 | - |
| `rsqdg_throw_min` | user float | 3.0 | Min Impact Speed (0.0 to 10.0) | throw.zs:719 | - |
| `rsqdg_throw_explode` | user float | 4.0 | Barrel Blast (0 to 15) | aim.zs:501, throw.zs:637 (+1) | - |
| `rsqdg_hold_dist` | user float | 0.30 | Hold Distance (0.0 to 1.5) | hold.zs:644 | - |
| `rsqdg_hold_k` | user float | 0.6 | Hold Stiffness (0.1 to 0.95) | hold.zs:823 | - |
| `rsqdg_hold_vmax` | user float | 40.0 | Max Hold Speed (10 to 80) | hold.zs:825 | - |
| `rsqdg_hold_break` | user float | 1.5 | Break Distance (0.0 to 4.0) | hold.zs:807, feel.zs:547 | - |
| `rsqdg_heavy` | user bool | false | Heavy Slows You | hold.zs:1151 | - |
| `rsqdg_burden_kg` | user float | 120.0 | Half Speed Mass (20 to 400) | hold.zs:1155 | - |
| `rsqdg_beam` | user bool | true | Beam | MODELDEF.txt:80, laser.zs:48 (+2) | - |
| `rsqdg_ls_yield` | user bool | false | Yield to Laser | laser.zs:398 | - |
| `rsqdg_beam_w` | user float | 0.25 | Beam Width (0.25 to 4.0) | laser.zs:509 (+1) | - |
| `rsqdg_beam_a` | user float | 0.8 | Beam Brightness (0.1 to 1.0) | laser.zs:510 (+1) | - |
| `rsqdg_dot` | user bool | false | Dot | laser.zs:101 (+2) | - |
| `rsqdg_dot_size` | user float | 1.0 | Dot Size (0.25 to 4.0) | laser.zs:553 | - |
| `rsqdg_cone` | user bool | false | Reach Cone | aim.zs:244 (+5), grab.zs:264, cone.zs:8, 1 more files | - |
| `rsqdg_cone_a` | user float | 0.45 | Cone Brightness (0.05 to 1.0) | laser.zs:606 | - |
| `rsqdg_lead` | user float | 1.0 | Hand Lead (0.0 to 2.0) | laser.zs:376 | - |
| `rsqdg_laser_idle` | user bool | false | Show When Idle | laser.zs:467 | - |
| `rsqdg_haptics` | user bool | true | Haptics | feel.zs:302 | - |
| `rsqdg_haptic_ramp` | user bool | true | Approach Ping | feel.zs:600 | - |
| `rsqdg_rumble` | user bool | true | Rumble | feel.zs:310 | - |
| `rsqdg_rumble_gain` | user float | 1.0 | Rumble Strength (0.0 to 2.0) | feel.zs:577 | - |
| `rsqdg_rumble_lock` | user float | 0.15 | Locked Rumble (0.0 to 0.6) | feel.zs:535 | - |
| `rsqdg_rumble_carry` | user bool | true | Held Back Rumble | feel.zs:539 | - |
| `rsqdg_catch_flash` | user bool | true | Catch Flash | laser.zs:428 | - |
| `rsqdg_debug` | user bool | false | Report Actions | lockon.zs:203 (+4), grab.zs:273 (+3), hold.zs:224 (+12), 4 more files | Controls |
| `rsqdg_trace` | user bool | false | Report Refusals | lockon.zs:197 (+1), grab.zs:184 (+1), hold.zs:1112, 2 more files | Controls |
| `rsqdg_path_speed` | nosave float | 45.0 | Arc Speed (10 to 90) | aim.zs:492 (+2), flight.zs:1133 | - |
| `rsqdg_path_vcatch` | nosave float | 5.0 | Catch Speed (1 to 15) | aim.zs:539, flight.zs:1146 | - |
| `rsqdg_path_tmin` | nosave float | 13.0 | Shortest Flight (1 to 35) | aim.zs:523 (+1), flight.zs:1131 | - |
| `rsqdg_path_tmax` | nosave float | 30.0 | Longest Flight (10 to 70) | aim.zs:493 (+2), flight.zs:1132 | - |
| `rsqdg_path_accel` | nosave float | 1.0 | Arc Pull In (1.0 to 3.0) | aim.zs:541, flight.zs:1136 | - |
| `rsqdg_path_arc` | nosave float | 1.3 | Arc Gravity (0.0 to 3.0) | aim.zs:494 (+1), flight.zs:1140 | - |
| `rsqdg_path_smooth` | nosave float | 0.5 | Catch Ease (0.0 to 1.5) | aim.zs:538, flight.zs:1147 | - |
| `rsqdg_spin` | nosave float | 1.0 | Pull Spin (0.0 to 3.0) | flight.zs:1283 | - |
| `rsqdg_tumble` | nosave float | 1.0 | Tumble (-2.0 to 2.0) | aim.zs:495, flight.zs:1286 | - |
| `rsqdg_air_flutter` | nosave float | 0.35 | Flutter (0.0 to 2.0) | throw.zs:161 | - |
| `rsqdg_air_maxtics` | nosave int | 1400 | Air Time Limit (140 to 4200) | throw.zs:162 | - |
| `rsqdg_hold_turn` | nosave bool | true | Tip With Wrist | hold.zs:267 | - |
| `rsqdg_hold_sag` | nosave float | 1.0 | Heavy Sag (0.0 to 2.0) | hold.zs:664 | - |
| `rsqdg_cfgver` | user int | 0 | none | aim.zs:487 | - |

## 4. What others rely on

**`RSQDG_ThrowService`** (throw.zs): `throw.by`, `throw.age`, `throw.cms`, `throw.kg`, `throw.blast`, `throw.juggle` (who threw it, how long ago, how hard); `hold.thing`, `hold.full`, `hold.handoff` (what a hand carries); `near.dist` (is a thing at the palm: Melee's headlock asks); `lockon.on`, `lockon.kick`, `lockon.met`; `headlock.throw`, `headlock.caught`. Asked by Melee, Score, Optimization, Gun Bonsai VR, Tactical Rig, SlowMo, Grapple, Wheel and Controls.

**`RSQDG_MassService`** (mass.zs): `mass.kg`, `mass.grams`, `mass.stated`, `mass.drag`, `mass.flags`, `mass.hello`. A thing's weight, from a table and from other mods.

**`RSQDG_GrabRuleService`** (policy.zs): `grab.hello`, `grab.rule`, `grab.weight`, `grab.deny`, `grab.forget`. Other mods say what may be pulled and what it weighs.

**Events it tells** (feel.zs:675-700): `hold.throw`, `hold.block`, `pull.aborted` and the rest, to any service that listens.

**Empty classes kept for old saves:** `RSQDG_Door` and `RSQDG_PalmSwitch` (legacy.zs). Keep them.

**What it asks of others:** Tactical Rig (`rig.busy`), Melee (`headlock.claim`, `door.touching`, `door.holding`, barrel throws), Laser Sight (`laser.beam`), Gun Bonsai VR (Long Arm), VisualRewards (words), Brutal Doom VR (its two-hand token, its axe). Missing ones are skipped.

**The order of the handlers is the meaning.** `DistanceGrab/MAPINFO.txt` says so in its own notes: the hands are read, then aim, lock-on, grab, flight, hold, throw, feel, tell, laser, near. A catch must see this tic's flight. Keep it in any rebuild.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic | Hands read, snap turns and jumps told apart, wrist sampled | aim.zs:46-231 | Needed: a flick needs history. Once |
| Every tic | Is the palm out? Asked for each hand by aim, lock-on, grab, laser and hold | aim.zs:240, lockon.zs:248, grab.zs:400, laser.zs:455, hold.zs:751 | Once |
| Every tic, a palm out | A search over 512 units round both hands for pickups | aim.zs:242-253, cone.zs:37-51 | One gather for all |
| Every tic, a palm out | A search for a barrel near you; with one near or held, a 512 unit search for monsters per hand, with a sight check each | lockon.zs:250-258, lockon.zs:127-148 | From the same gather |
| Every tic, always | A search round each hand for a thing to grip | near.zs:282-302, near.zs:194 | Only when a hand moved or something near did. Melee is asked twice by name per hand first |
| Every tic | Two-handing asked by grab, laser, near and more; the answer is kept for the tic | reach.zs:283-293 | Good; keep the pattern |
| Every tic | Beam, dot, cone for both hands; a line to the wall when idle beams are on | laser.zs:349-560 | Fine while a palm is out |
| Every tic | Glow and color of the marked thing | tell.zs:125-243 | On change |
| Every tic | Rumble timeline moved along; an actor kept for the buzz | feel.zs:559-610 | Only while something hums |
| Every tic | The burden token looked for in your inventory, though Heavy Slows You is off | hold.zs:1159 | Only when switched on or carrying |
| Every missile fired by anyone | Remembered for the body shield | hold.zs:1085-1096 | Only while a shield is carried (your list, row 22: 15 to 25 µs a tic) |

**What was measured** (earlier lanes)

- Six handlers together about 1.6 ms a tic in a fight on the Linux rig, then lock-on 0.27 to 0.15 on your PC and "the other DG handlers roughly halved" (`TestRig/proftool/README.md:36`, `TestRig/proftool/README.md:69`).
- The missile list: 0.72 ms a tic to nothing measurable (`TestRig/proftool/README.md:24`).
- Its own handlers now work an answer out once per key per tic (hand busy, two-handing).

## 6. Against the engine

**Does it right.** Weight, spring and arc are worked out in room meters with the engine's tall pixels allowed for. Voxels and models are known from the same files the engine reads, kept as one bit mask a sprite. The beam uses the engine's own laser when it can (laser.zs:505-516).

**Does by hand what the engine does.** A setting read. `user` settings cannot be read by name directly in a script; `nosave` ones can, for free (survey 24_CVARS.md, `design/ENGINE_COST_RULEBOOK.md`). By the rulebook a kept search is 0.40 µs on the rig, a free read nothing.

**Fights the engine.** The glow is an `AddStencil` sprite (glow.zs:22). The lighting mod found that such a sprite leaves its flat fill on for the models drawn after it, and turned your voxels gray (`TextureLights/zscript/rstl/frames.zs:26-32`).

## 7. Faults found

1. **The README gives four wrong defaults, in three rows.** Heavy Slows You, Dot and Show When Idle are given as on (`DistanceGrab/README.md:15`, `DistanceGrab/README.md:26`); they ship off, the first by your own word (`DistanceGrab/CVARINFO.txt:215`). Hit Stop is given as off (`DistanceGrab/README.md:53`); it ships at 3.
2. **The stencil glow** (section 6). Not seen as a fault; it follows from the lighting's finding. It would show whenever a palm is out, far more often than in a Boss fight.
3. **The burden token is searched for every tic** with its setting off.
4. **Two empty handlers' names** are still made for old saves. Right to keep; note it.

## 8. How to rebuild it

**The shape.** One level handler with an ordered list of steps in place of twelve handlers. The step order is written in one place. At the top: *hands* (shared with Melee's record if both are rebuilt), *settings* (a plain object, read once a tic), and *gather* (one list of things near the hands, filled only when a step asks). Tables stay in a session handler.

| # | Step | Gain | Measured or expected | Feel |
|---|---|---|---|---|
| 1 | **Asleep unless needed.** No palm out, no grip down, nothing held, flying, humming or locked: stop after reading the hands | Most tics of play | Expected; the largest step | Same: the wrist history must still be kept, or the first flick after waking is lost |
| 2 | **Settings once a tic**, then the free kind (your call 2) | Around fifty reads by name a tic, about 20 µs on the rig by the rulebook's numbers | Expected | Same |
| 3 | **One gather** for pickups, monsters, barrels and grip | Two to four searches a tic while a palm is out. A 512 unit search costs several µs plus every object in it | Expected | Same. The grip's search is finer than the cone's: keep its own distance test |
| 4 | **Missiles remembered only while a shield is carried** | 15 to 25 µs a tic by your list | Estimated | A shot fired before you picked the barrel up is not stopped, unless one search is made at that moment. Make it |
| 5 | **Melee and the rig say when a hand is busy**, not asked | Four to six questions by name a tic | Expected | Same |
| 6 | **Glow without stencil** (your call 1) | May cure gray voxels | Not known until seen | See the call |
| 7 | **One handler in place of twelve** | The calls themselves, and eleven searches for each other a tic | Expected; small | Same order, now visible |

**Risks**

- The feel is in the numbers: flick 5 degrees a tic, release at the stroke's peak, 13 tics and a bit per meter. Change none.
- Things pulled or carried have had their flags changed and must get them back whatever happens: a load, a death, another mod taking the thing (flight.zs:901-930).
- A carried thing in a save holds live pointers in a level handler. Keep the class names, or drop the carry on load.

**Start-up weight**

| | |
|---|---|
| Script lines | 11,914 |
| Classes | 57 |
| Pictures, models, sounds | 54 small, 2 (0.08 MB), none |
| At each start | Every VOXELDEF and MODELDEF text in the load order is read once for the voxel table (voxel.zs:1-30); built with a map since the structure lane |
| Settings | 96 |

**What a rebuild must not lose:** the order; the flags put back; the arc's three rules; the peak-of-stroke release; no grab in a holster, on a door, with two hands on a gun, or while punching; the refusal log; and that only barrels are thrown.

## 9. Not known, and the one test

- Whether the glow turns voxels gray.
- What the mod costs with both palms in, on today's code.

**The one test:** aim a palm at an ammo box with a voxel barrel in view. If the barrel turns gray while the box glows, that is the same fault the lighting had, and step 6 comes first.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Nearly everything is worked out for the player at this machine only and acts on the world directly. That is the largest online job of any mod in the series.
