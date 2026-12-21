# Melee: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Melee/zscript/rsqml/`.

## The short version, for the owner

**What it costs today.** 1.1% of the game's logic time. No one part is slow. It is the same work done many times: your two hands never stop being read, by eight parts of the mod, each on its own.

**The way to make it fast without changing the feel:**

1. **Read the hands once a tic.** Punch, shove, club, Brutal Doom punch, guard, barrel aim, doors and switches each work out both hands' places, and five of them each work out snap turns again. One reading, one snap-turn check, shared by all.
2. **Look for doors and switches only when a hand could use one.** Two or three searches of the walls round each hand run every tic, wherever you stand.
3. **Send the club's pose only while you hold something to swing.** Two or three messages a tic go out all day.
4. **Keep what is kept.** Your Melee token, Brutal Doom's fists and its two grenade tokens are searched for in your 221-item inventory every tic.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Delete the boxing gloves for good? They are already out of the game: the code holds them off and the menu row is gone | A sound set, a hand model and a code path less | Nothing in play. Slappers Only still wears them, so they stay if you keep Slappers Only | Keep Slappers Only and its gloves; delete the separate "Boxing Gloves" path |
| 2 | Delete the moves Gun Bonsai used to unlock (Star Punch, Juggle, Catch, Parry, Release, Taunt, Slam, Headlock Uppercut, Dempsey)? | They are still checked while you play, and none can fire | Nothing: none has worked since 11-25 | Either give them back by default or delete them. As they are, they cost and give nothing |
| 3 | Redraw the rings (landing ring, pound ring, pixel wave) without the shaded mode? | Same as in Miniboss: that mode turned Brutal Doom's voxels gray | The same picture in its own colors | Yes |

**A thing to fix soon:** the README tells players defaults that are no longer true (section 7, fault 1).

## 1. What it does for the player

Your body is the weapon. Swing a fist and it punches: a jab, a hook or an uppercut by the way it went. Swing a gun and it shoves, butts or whips. Grab a monster by the collar with your off hand, hold it as a shield, punch it, throw it. Knock shots out of the air or send them back. Slam both fists down for a ground pound. Launch barrels at what you look at. Lift doors by hand and press switches with a palm.

It has no keys. Everything is a swing, a grip or a held trigger, felt in the hand and seen as a spark, a burst or a comic word.

## 2. Features

The README lists every move with its numbers (`Melee/README.md:14-81`); where the two disagree, the settings table below is right. All handlers last the session and none is in a save, so nothing here changes with death, a load or a new map unless a row says so.

| # | Move or effect | What starts it | Settings (default) | Notes and your words |
|---|---|---|---|---|
| 1 | Punch: jab, hook, uppercut by direction | A fist from under 1.2 m/s, 0.15 m of travel, 2 m/s average (gloves.zs:675-880) | Real Melee on; Min Speed 2.0; damage 10 to 20; Rehit 6; Extra Reach 4 | "Punch with any fist"; "the uppercut works but it is spotty" |
| 2 | Lift, knock, stagger, hit stop, wall splat | The punch | Lift Cap 3 m; Heavy Hands, Wall Splat, Hit Stop on | "does it knockback? it should"; "cap it" |
| 3 | Spark, burst, shards, a word (POW!, COUNTER!) | A hard hit, a counter, a kill (sparks.zs:238-300) | Impact Style Arcade; Impact Words on | "impactful and arcade-y"; "I want that one in there for sure" |
| 4 | Brutal Doom's own punch from a forward jab | (club.zs:1135-1201) | VR Punch on | |
| 5 | Swat: a shot knocked aside; a bullet cancelled | A fist through it at 1.5 m/s (gloves.zs:1042-1105) | Hadouken on; Swat Bullets on | "can fists just smack away missiles" |
| 6 | Return to shooter, faster and harder | A fist at 2.0 m/s | Return to Shooter on | |
| 7 | Gun butt shove, with slow motion | The gun hand drives forward (shove.zs:220-320) | on; 3.6 m/s; Shove Slow Mo on, 300 ms | "GET THE MELEE INTO RSQ MELEE" |
| 8 | Blood mist and "F.E.A.R. Effect" on a shotgun kill in that slow motion | (shove.zs:646-745) | Blood Mist on | "kill monster, monster explodes into blood mist" |
| 9 | Butt strike and pistol whip on Brutal Doom VR's guns | The stock or muzzle moving (club.zs:739-1000) | on; 2.4 m/s; whip 2 m/s; Club Swing Strength 3 | |
| 10 | Snap turns never punch or shove | (core.zs:432-598) | none | "snap turn still fires melee attacks when snap-turning rapidly" |
| 11 | Headlock: grab, hold 3 s, shield, three-punch combo, throw, bowl others over | Off grip within 0.30 m (headlock.zs:82-420) | on; 400 mass; 3 s; Human Shield on; Extra Blood on; Throw Weight 30% | "real monster at hand" |
| 12 | Barrels: ring where you look, thrown by trigger, launched by any blow, slow motion | (barrelaim.zs, barrelfly.zs) | all on; cone 9 degrees; reach 44 | "I'd love a new solution"; "Our punch hook or uppercut never reliably launched a barrel" |
| 13 | Ground Pound, with rocks, dust, crack and rings; bigger from the air | Both fists down together (twohand.zs, pound.zs) | on; Pound Effects 1; Pound Bounce on | "monsters bounce up"; "why does throwing grenade trigger ground pound?" |
| 14 | Clear Out: both palms forward throws them back | (twohand.zs:396-430) | on | "Clear Out needs to use the Force push art" |
| 15 | Guard | Both hands at your face for 4 tics (guard.zs:113-150) | on | "blocks incoming forward damage" |
| 16 | Slappers Only: guns put away, gloves on | Menu, at once (slappers.zs:103-155) | off | Guns come back with their ammo |
| 17 | Doors lift by hand, faster is louder, dropped or finished on release | Grip, Use or palm on a door face (door.zs:243-368) | on; commit 40%; reach 0.22 m; gain 2.5 | "any hand lifts"; "i play seated and big doors only lift a little"; "smoother" |
| 18 | Palm flips switches; button pictures press | A palm on the switch (door.zs:380-560) | on, on | |
| 19 | A punch or shove works a switch or door | (core.zs:256-300) | Melee Opens Switches on | |

**Dead moves still in the code:** Star Punch, Juggle, Catch, Parry, Release, Taunt, Slam, Headlock Uppercut and Dempsey ask Gun Bonsai VR for a level it no longer gives (`Melee/README.md:69-75`; gloves.zs:683-687, guard.zs:103-107, twohand.zs:184).

## 3. Every setting

All are this machine's own.

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqml_on` | nosave bool | true | Real Melee | core.zs:43 | Gore |
| `rsqml_slappers` | nosave bool | false | Slappers Only | MAPINFO.txt:5, core.zs:51, slappers.zs:32 (+1), 2 more files | Controls, DistanceGrab, QuestSaber, Score, Wheel |
| `rsqml_hands_model` | user int | 0 | none | gloves.zs:122 | - |
| `rsqml_boxing` | nosave bool | false | none | core.zs:51 | Controls, DistanceGrab, Wheel |
| `rsqml_swat` | nosave bool | true | Hadouken | core.zs:40 (+1), gloves.zs:709 (+1) | - |
| `rsqml_bullets` | nosave bool | true | Swat Bullets | core.zs:48, gloves.zs:1046 | - |
| `rsqml_punch_min_speed` | nosave float | 2.0 | Min Speed (0.5 to 5.0) | gloves.zs:679 (+4) | DistanceGrab |
| `rsqml_punch_full_speed` | nosave float | 7.0 | Full Speed (3.0 to 12.0) | gloves.zs:835 (+2) | - |
| `rsqml_punch_rehit` | nosave int | 6 | Rehit Wait (1 to 20) | gloves.zs:680 | - |
| `rsqml_punch_uppercut_rise` | nosave float | 0.5 | Uppercut Rise (0.1 to 0.95) | gloves.zs:758 (+2) | - |
| `rsqml_punch_lift_cap` | nosave float | 3.0 | Lift Cap (0.0 to 10.0) | gloves.zs:838 (+1) | - |
| `rsqml_punch_pad` | nosave float | 4.0 | Extra Reach (0 to 16) | gloves.zs:743 (+4) | - |
| `rsqml_punch_damage` | nosave float | 10.0 | Punch Damage (2 to 40) | gloves.zs:1573 | - |
| `rsqml_barrel_launch` | nosave bool | true | Barrel Launch | core.zs:48, gloves.zs:323 (+4), shove.zs:127 (+1), 3 more files | - |
| `rsqml_barrel_slowmo` | nosave bool | true | Barrel Slow Mo | core.zs:49, barrelfly.zs:202 | - |
| `rsqml_barrel_point` | nosave bool | true | Barrel Throw | core.zs:48, barrelaim.zs:84 | - |
| `rsqml_barrel_anyblow` | nosave bool | true | Any Blow Launches Barrels | core.zs:49, barrelaim.zs:85 | - |
| `rsqml_barrel_reach` | nosave float | 44.0 | Barrel Blow Reach (16 to 96) | barrelaim.zs:89 | - |
| `rsqml_barrel_cone` | nosave float | 9.0 | Barrel Aim Cone (2 to 20) | barrelaim.zs:90 | - |
| `rsqml_barrel_ring` | user bool | true | Landing Ring | barrelaim.zs:352 | - |
| `rsqml_barrel_word` | user bool | true | Target Word | barrelaim.zs:383 | - |
| `rsqml_guard` | nosave bool | true | Guard | MAPINFO.txt:5, twohand.zs:184 (+2), core.zs:50, 2 more files | Controls |
| `rsqml_hadouken` | nosave bool | true | Return to Shooter | core.zs:40 (+1), gloves.zs:701 (+1) | Controls |
| `rsqml_wallsplat` | nosave bool | true | Wall Splat | twohand.zs:394, core.zs:50, gloves.zs:1653 | Controls |
| `rsqml_heavyhands` | nosave bool | true | Heavy Hands | core.zs:50, gloves.zs:1628 | Controls |
| `rsqml_guard_start` | nosave bool | false | Start With Guard | core.zs:50, guard.zs:83, service.zs:100 | - |
| `rsqml_groundpound` | nosave bool | true | Ground Pound | twohand.zs:182 (+2), core.zs:51 | Controls |
| `rsqml_pound_fx` | nosave int | 1 | Pound Effects | twohand.zs:375 | - |
| `rsqml_pound_bounce` | nosave bool | true | Pound Bounce | twohand.zs:339 | - |
| `rsqml_clearout` | nosave bool | true | Clear Out | twohand.zs:183 (+1), core.zs:51 | Controls |
| `rsqml_shove` | user bool | true | Gun Butt Shove | MAPINFO.txt:5, core.zs:49, gloves.zs:298, 3 more files | - |
| `rsqml_shove_mps` | user float | 3.6 | Shove Speed (1.0 to 8.0) | shove.zs:277 | - |
| `rsqml_shove_slowmo` | user bool | true | Shove Slow Mo | shove.zs:127 (+3) | - |
| `rsqml_shove_slowmo_ms` | user int | 300 | Slow Mo Length (100 to 2000) | shove.zs:444 | - |
| `rsqml_fear_mist` | nosave bool | true | Blood Mist | shove.zs:576 (+2) | - |
| `rsqml_butt` | user int | 1 | Butt Strike | club.zs:595 | - |
| `rsqml_butt_speed` | user float | 2.4 | Butt Strike Speed (1.0 to 6.0) | club.zs:343 (+1) | - |
| `rsqml_butt_fwd` | user float | 0.5 | Butt Forward Share (0.0 to 1.0) | club.zs:344 (+1) | - |
| `rsqml_pistol_whip` | user bool | true | Pistol Whip | club.zs:345 (+2) | - |
| `rsqml_whip_speed` | user float | 2 | Whip Speed (2.0 to 10.0) | club.zs:346 (+1) | - |
| `rsqml_whip_down` | user float | 0.25 | Whip Down Share (0.0 to 0.9) | club.zs:347 (+1) | - |
| `rsqml_club_swing` | user float | 3 | Club Swing Strength (0.2 to 3.0) | club.zs:348 (+1) | - |
| `rsqml_bd_punch` | user int | 1 | VR Punch | gloves.zs:550, club.zs:349 (+1) | - |
| `rsqml_punch_use` | user bool | true | Melee Opens Switches | core.zs:51 (+1), club.zs:350 (+2) | - |
| `rsqml_club_migrated` | user int | 0 | none | club.zs:337 | - |
| `rsqml_headlock` | user bool | true | Headlock | MAPINFO.txt:5, core.zs:49, gloves.zs:592 (+2), 5 more files | - |
| `rsqml_headlock_reach` | user float | 0.30 | Reach (0.1 to 0.6) | headlock.zs:129 | - |
| `rsqml_headlock_mass` | user float | 400.0 | Heaviest (50 to 1000) | headlock.zs:130 | - |
| `rsqml_headlock_secs` | user float | 3.0 | Hold Time (1 to 10) | headlock.zs:265 | - |
| `rsqml_headlock_shield` | user bool | true | Human Shield | core.zs:50, headlock.zs:283 | Controls |
| `rsqml_headlock_blood` | user bool | true | Extra Blood | headlock.zs:630 | - |
| `rsqml_headlock_weight` | user float | 30.0 | Throw Weight (10 to 100) | headlock.zs:514 (+1) | - |
| `rsqml_keys_off` | user string | "443 436" | Off Grip Keys | door.zs:574, headlock.zs:85 | - |
| `rsqml_spark_size` | user float | 1.0 | Hit Spark Size (0.25 to 3.0) | sparks.zs:29 | GunBonsaiOffhandVR |
| `rsqml_impact` | nosave int | 1 | Impact Style | gloves.zs:1618, sparks.zs:228 (+1), club.zs:1012 | - |
| `rsqml_impact_words` | user bool | true | Impact Words | sparks.zs:234 | - |
| `rsqml_hitstop` | nosave bool | true | Hit Stop | sparks.zs:235 | - |
| `rsqml_headlock_combo` | nosave bool | true | Headlock Combo | headlock.zs:293 | - |
| `rsqml_door` | user bool | true | Lift Doors | MAPINFO.txt:5, core.zs:49, door.zs:58 (+5), 1 more files | - |
| `rsqml_door_grip` | user bool | true | Grip Takes Door | door.zs:113 (+2) | - |
| `rsqml_door_use` | user bool | true | Use Takes Door | door.zs:149 (+1) | - |
| `rsqml_door_palm` | user bool | true | Palm Takes Door | door.zs:149 (+1) | - |
| `rsqml_door_commit` | user float | 0.40 | Door Commit Point (0.1 to 0.9) | door.zs:149 (+2) | - |
| `rsqml_door_gain` | user float | 2.5 | Door Lift Gain (1.0 to 5.0) | door.zs:149 (+2) | TacticalRig |
| `rsqml_door_reach` | user float | 0.22 | Door Reach (0.08 to 0.60) | door.zs:149 (+1) | - |
| `rsqml_button_tex` | user bool | true | Button Pictures Press | door.zs:514 | - |
| `rsqml_palm_switch` | user bool | true | Palm Flips Switches | core.zs:52, door.zs:149 (+1) | - |
| `rsqml_keys_main` | user string | "446" | Main Grip Keys | door.zs:573 | - |
| `rsqml_door_migrated` | user int | 0 | none | door.zs:145 | - |
| `rsqml_debug` | user int | 0 | Debug Log | core.zs:57, gestcopy.zs:102, headlock.zs:172 | - |

## 4. What others rely on

**`RSQML_Service`** (service.zs). Asked by Score, Distance Grab, SlowMo, Grapple, Tactical Rig, Gun Cards, Gun Bonsai VR, Whip, Grenade, ShieldSaw, Monsters, VisualRewards, Controls, Wheel, FlashFlare and the weapon sets.

| Requests | For |
|---|---|
| `punch.glove`, `punch.kind`, `punch.body`, `punch.counter`, `punch.chain`, `punch.hand`, `punch.kinds`, `punch.height`, `punch.run`, `punch.power`, `punch.speed`, `punch.star`, `autopunch` | What the last punch was: Score's rows, Gun Bonsai's XP |
| `headlock.claim`, `headlock.by`, `headlock.holding`, `headlock.shield` | Who holds the monster; the grip is taken |
| `barrel.throw`, `barrel.point`, `barrel.struck`, `barrel.kicked` | Distance Grab hands a thrown barrel over; other blows launch one |
| `launch.age`, `returned.by`, `guarded`, `guard`, `dizzy`, `fear`, `pound.high` | Kills in the air, returned shots, blocked blows |
| `owns`, `fists`, `loaded`, `menu.locked` | Brutal Doom VR and Gun Bonsai VR stand their own copies down |

**Names to keep:** weapons `RSQ_Glove` and `RSQ_GloveOff`; the powers and tokens on monsters (`RSQML_Held`, `RSQML_Tossed`, `RSQML_Launched`, `RSQML_ThrownInto`, `RSQ_Splat`, `RSQML_FearMark`); damage types; the two old handler names in `legacy.zs`, which exist so old saves load.

**What it asks of others:** Brutal Doom VR's guns, fists and free hand; Distance Grab (what a hand holds); Tactical Rig (is the hand in a holster); Grapple and Wheel (stand down); SlowMo; Score; VisualRewards (words); Glow In The Dark (a flare); Gun Bonsai VR (levels). Each is skipped when missing.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic | Both hands read for punches, with a snap-turn check | gloves.zs:584-700 | One reading for the mod |
| Every tic | Both hands read again for shoves, with its own check | shove.zs:153-200 | same |
| Every tic | Both hands as clubs: place, direction, and Brutal Doom's punch for both | club.zs:387-468 | same; and only with a gun or fist that can swing |
| Every tic | Both hands for the guard | guard.zs:93-160 | same |
| Every tic | Both hands for barrels: Distance Grab asked twice, a search for a barrel every other tic, the target drawn every tic while one is near | barrelaim.zs:103-153 | Ask when Distance Grab says a hand picked something up |
| Every tic | Both hands for doors: Distance Grab and the rig asked by name, a wall search for a door, more for a switch or button | door.zs:266-368, door.zs:205-240 | Only with the palm out, or the grip or Use down |
| Every tic | Two pose messages; one hand message a frame that changed | club.zs:410-430, club.zs:64-78 | Only while a club or VR punch can swing (your list of 11-27, row 30) |
| Every tic | Searches in your inventory: the body token twice, Brutal Doom's fists, two grenade tokens | gloves.zs:599, guard.zs:99, club.zs:446, twohand.zs:128 | Kept once a pawn |
| Every 17 tics | The two-hand moves' levels asked | twohand.zs:173-187 | On a change |
| Every second | Gun Bonsai's five levels for the menu | core.zs:349-363 | When the menu opens |
| Every spawned object | Three hooks and one replacement check | gloves.zs:1022, shove.zs:520, twohand.zs:145, slappers.zs:58-90 | One. The check was cut from 1.46 to 0.53 µs on 12-03 |
| Every shot a monster fires | Is a fist in the line? | gloves.zs:1042 | Real work |
| A fist past 1.5 m/s | A search round the fist, one per punch step | gloves.zs:884 | Real work |
| A blow of yours near monsters | A fear mark item on every monster within 2,048 units | shove.zs:570-585 | Your list, row 32: note the time and place once, and let each monster's own hit look |

**What was measured** (earlier lanes): club code idle 0.11 to 0.05 ms a tic, the replacement check 1.46 to 0.53 µs a call (`TestRig/proftool/README.md`, 2026-12-03, Linux rig). Nothing timed for this report.

## 6. Against the engine

**Does it right.** Every handler is a session one, never in a save, so no save breaks. Hand places are carried to where the body is this tic before any speed is worked out. Settings are free reads. The gun strike uses the stock's and muzzle's real line.

**Does by hand what the engine does.** Little: the engine has no melee. Haptics go through short-lived objects (core.zs:365-400), which is the way for a buzz that lasts.

**Fights the engine.**

- The pose is sent as network messages to itself in a single-player game. The play side can read the same hands directly; the messages exist for a second player.
- `RSQML_Hands.Pos` looks a test-only handler up on every call (core.zs:306-311); it is called from eight places, for two hands.
- The rings use shaded sprites (sparks.zs:370, sparks.zs:422, barrelaim.zs:510, gloves.zs:1761), the mode the lighting rule forbids because it leaves models drawn after it flat gray (`TextureLights/zscript/rstl/frames.zs:26-32`).

## 7. Faults found

1. **The README's defaults are out of date.** It says Shove Speed 3.0, Slow Mo Length 1000 ms, Whip Speed 5.0, Clear Out off, VR Punch off (`Melee/README.md:34-35`, `Melee/README.md:55`, `Melee/README.md:66-68`). The mod ships 3.6, 300 ms, 2, on, on (`Melee/CVARINFO.txt:65-96`). The comment beside Shove Speed also says 3.0 while the value is 3.6.
2. **Boxing Gloves is still described as a menu row** (`Melee/README.md:56-59`, `Melee/README.md:99`), but there is no row, and the code holds it off whatever the setting says (slappers.zs:111).
3. **Moves that can never fire** are still asked for each tic or swing (section 2). Your call 2.
4. **`rsqml_hands_model` and `rsqml_boxing`** have no menu row. The first is still read for the hand look; the second only in the reset list (core.zs:51).
5. **Shaded rings**, as above. Not seen as a fault; it follows from the lighting's finding.

## 8. How to rebuild it

**The shape.** One session handler. At the top of the tic it makes one *hands* record: place, speed, travel, direction, palm, what each hand holds, busy or free, turned or not. Every move is a small rule over that record, tried in a fixed order, and only the ones that can apply to what you hold. Effects, doors and barrels are their own objects, alive only while in use.

| # | Step | Gain | Measured or expected | Feel |
|---|---|---|---|---|
| 1 | **The one hands record**, with one snap-turn check | Eight readings of two hands a tic become one, and six turn checks become one | Expected: the largest share of the mod's 1.1% | Must be proven the way the structure lane did: old and new side by side, every tic of a scripted fight, no difference |
| 2 | **Hand state from its owners.** Distance Grab, the rig and the wheel say when a hand is busy; Melee keeps it | Six or more questions by name a tic | Expected | Same |
| 3 | **Door and switch search on intent**: palm out, grip or Use down | Two to four wall searches a tic | Expected | Same. The door must still tick when the hand first meets its face, if that is felt now (door.zs:296) |
| 4 | **Pose sent only while it can matter**, or not at all in single player | Two to three messages a tic, about 0.03 ms by your list's estimate | Expected | One tic later after a weapon switch if done the simple way; none if single player reads the hands directly |
| 5 | **Tokens and weapons kept per pawn** | Five inventory searches a tic, at 1.0 to 1.75 µs each by the rulebook (Linux rig) | Expected | Same |
| 6 | **One spawn hook, one hit hook, one replacement check** | Two of three looks at each object | Expected; small | Same |
| 7 | **Fear marks on demand** | A burst of items after each shove | Expected | Same |
| 8 | Dead moves and the gloves path out (your calls 1, 2) | Less to read, check and load | | Same |

**Order:** 5 and 4 first (small and safe), then 1 with 2 and 3 as one piece of work.

**Risks**

- Feel. A swing is judged on tiny numbers: which tic is "now", which frame a hand is from. The late-frame rule (shove.zs:225) and the hand carried to the body (core.zs:319) each fixed a complaint of yours. Keep both, once.
- Order. Headlock, barrel, punch, catch and swat all claim the same swing. Today the order is the order of the handlers in MAPINFO. Write it down first.
- The gesture reader (`gestcopy.zs`) is shared by many mods and generated; change its template, not this copy.
- Brutal Doom VR stands down when `RSQML_Service` says `owns`. Keep the answer true from the first tic.

**Start-up weight**

| | |
|---|---|
| Script lines | 12,317, of which about 3,000 are shared generated files |
| Classes | 112 |
| Pictures | 521, 1.33 MB |
| Models | 4, 0.15 MB; 14 MODELDEF entries |
| Sounds | 38, 1.09 MB |
| Session handlers | 15 |
| Settings | 70 |

**What a rebuild must not lose:** every number in the settings table; the three kinds of punch and how they are told apart; the pause before a hard knock; the way a held monster follows the hand (headlock.zs:397-418); the door's sound and hand ticks; no melee on a snap turn, a stair, a strafe or a grenade throw.

## 9. Not known, and the one test

- What each of the eight readings costs. The rig can say: `TestRig/proftool/instrument.py` times each handler.
- Whether the shaded rings turn voxels gray on your PC.
- Whether anyone still uses Slappers Only.

**The one test:** stand by a voxel barrel and carry it so the landing ring shows. Look whether other voxels in view go gray while the ring is drawn.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Most moves are read on every machine from sent poses, which is the right shape. Doors and shoves are read only for the player at this machine and sent as events. The settings are `user` or `nosave`; damage numbers among them would differ between players.
