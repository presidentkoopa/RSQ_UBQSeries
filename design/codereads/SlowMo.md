# SlowMo: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `SlowMo/zscript/rsqsm/`.

## The short version, for the owner

**What it costs today.** 0.7% of the game's logic time on average, and nearly nothing at full speed. The cost comes when time is slow: 0.9 to 1.3 ms a tic was measured in a big fight. You said it yourself: "slowmo seems to be a big performance hit when turned on" (clock.zs:114).

**Why.** The engine has no switch a mod may use for slow time. So this mod visits every thing near you, every tic, and hands it a bit less speed, a bit less gravity, a longer animation frame. That is right for what you look at: it stays smooth. But it does the same for things behind you and far away, on top of the engine's own work for them.

**The way to make it fast.** The engine has a counter on every object that says "sit out this many tics". An object that sits out costs almost nothing: the engine drops it before it moves, thinks or animates. Slow motion could then make the game **cheaper**, not dearer:

1. **Near and in sight: as today.** Smooth.
2. **Out of sight, or far: sit out.** At a fifth of the speed they act one tic in five. When they come into sight they go back to smooth.
3. **At rest: nap, as today** (built 12-14).

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | May things **out of your sight** step instead of glide while time is slow? | The largest step: most of a big fight is behind you or behind walls | Nothing to see. Their sounds still drop in pitch. Turn your head and they are smooth within a tic | Yes |
| 2 | May **far** things in sight step too, past a distance you set? | More, in open maps | Far monsters and shots move in small jumps, at a fifth of speed 7 times a second | Try it as a slider, off by default |
| 3 | A README that says what ships | None | Reload, Grenade Blast, Over Under Blast and Color Drain are on, while the README says off | Fix with the next build |

**Faults worth knowing** (section 7): none that breaks play.

## 1. What it does for the player

Cross your wrists before your face, or press a key, or do something great, and the world slows while your hands stay fast. Bullets become visible and can be dodged, even by leaning. A bar shows how much you have left. Dive, and time crawls until you land.

Take a killing blow and you go DOWN: the world turns gray, a clock runs, and killing the monster that got you, or enough others, puts you back on your feet.

## 2. Features

`SlowMo/README.md:13-47` has every row for the player.

| # | What | What starts it | Settings (default) | After; your words |
|---|---|---|---|---|
| 1 | Held slow motion | Wrist cross, a key, the Wheel (clock.zs:372-415) | World Speed 0.2; ramps 0.15 and 0.40 s | Paid by the meter |
| 2 | 27 causes, each with a switch | Other mods and events (clock.zs:653-790) | all on but Close Call; Auto Cooldown 25 s | "it's firing all the fuckin time"; "everything has an on off switch"; "it adds to any existing slomo or any worldslomo is added to it" |
| 3 | Adrenaline meter | Kills, near misses, damage | on; 25 to start; 10 s | "disable generating during use" |
| 4 | Crisis Dive | A key (clock.zs:1110-1200) | world to 0.10; leap 16 | To the landing |
| 5 | Monsters' hitscans become rounds you can dodge | (round.zs:20-72) | Round Speed 14 | |
| 6 | Lean Out of Bullets | A head lean of 6 cm (body.zs:80-180) | on | |
| 7 | Your shots: trails and wakes | (round.zs:75-95, clock.zs:2048-2117) | on, on | "their bullets have square trails, imp fireballs have square trails" (fixed) |
| 8 | Smooth Walkers | The 12 nearest slowed walkers (smooth.zs:82-175) | on; 1024 units | your pick |
| 9 | Countdown and stored bars | (countdown.zs:331-422) | on; Bar Size 1.5 | "smaller than the score, neatly fitting centered under it score bar"; "always say what is causing" |
| 10 | Heavy Hit Slowdown | Losing 75% of health at once (clock.zs:2645-2715) | on | |
| 11 | DOWN: Last Stand | A killing hit by a monster (down.zs:697-850) | Clock 9 s; target icons; gray world | "why the hell is there not a world slomo bar when we revive"; "when we are Down, I want this to play" |
| 12 | Color Drain, reverb, pitch | Time slowed | on; 0.35 | "Turn it on"; "Room reverb" |
| 13 | Slow Me Too | (clock.zs:1202-1240) | on, 1.0 | Your walk slows, your hands never |

A save keeps the clock, the list of slowed things and what each had before. A map change ends slow motion and gives everything back.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsm_depth` | nosave float | 0.2 | World Speed (0.05 to 0.95) | clock.zs:167 (+1) | Grenade, Miniboss, weaponsets |
| `rsm_ramp_in` | nosave float | 0.15 | Ease In (0.0 to 1.0) | clock.zs:248 (+1) | Score |
| `rsm_ramp_out` | nosave float | 0.40 | Ease Out (0.0 to 2.0) | clock.zs:249 (+3) | - |
| `rsm_yield` | nosave bool | true | Yield to Other Mods | clock.zs:262 (+3), countdown.zs:336, body.zs:201 | - |
| `rsm_sound_follow` | user float | 1.0 | Sound Follows (0.0 to 1.0) | clock.zs:1784 | - |
| `rsqsm_radius` | nosave float | 3000 | Range (1000 to 8000) | clock.zs:1400 | - |
| `rsqsm_slow_own` | nosave bool | true | Slow My Shots | clock.zs:1404 | FlashFlare, Grenade, weaponsets |
| `rsqsm_rounds` | nosave bool | true | Dodgeable Bullets | round.zs:26 | Ballistics |
| `rsqsm_round_speed` | nosave float | 14 | Round Speed (4 to 40) | clock.zs:1403 | - |
| `rsqsm_trails` | nosave bool | true | Shot Trails | round.zs:80 | - |
| `rsqsm_wakes` | nosave bool | true | Missile Wakes | clock.zs:1786 | - |
| `rsqsm_shove_adr` | nosave float | 10 | Shove Cost (0 to 50) | clock.zs:446 | - |
| `rsqsm_adrenaline` | nosave bool | true | Adrenaline | clock.zs:446 (+7), countdown.zs:61 (+1) | GunBonsaiOffhandVR |
| `rsqsm_adr_min` | nosave float | 25 | To Start (0 to 100) | clock.zs:611 (+2), countdown.zs:389 | - |
| `rsqsm_adr_secs` | nosave float | 10 | Full Meter (3 to 30) | clock.zs:227 | - |
| `rsqsm_length` | nosave float | 6 | Slow Motion Length (1 to 30) | clock.zs:247 | - |
| `rsqsm_adr_kill` | nosave float | 12 | Per Kill (0 to 50) | clock.zs:2160 (+1) | - |
| `rsqsm_adr_near` | nosave float | 4 | Per Near Miss (0 to 20) | round.zs:204 | - |
| `rsqsm_adr_keep` | nosave bool | true | Keep Adrenaline | clock.zs:300 | - |
| `rsqsm_gesture` | user bool | true | Wrist Cross | clock.zs:659 (+1) | - |
| `rsqsm_gesture_gap` | user float | 0.16 | Wrist Gap (0.08 to 0.30) | clock.zs:2757 | - |
| `rsqsm_gesture_hold` | user int | 12 | Wrist Hold (4 to 35) | clock.zs:2761 | - |
| `rsqsm_reload` | user bool | true | Reload | clock.zs:668 (+1) | - |
| `rsqsm_reload_ms` | user int | 1200 | Reload Time (300 to 3000) | clock.zs:2334 | - |
| `rsqsm_reload_when` | user int | 0 | Reload When | clock.zs:2279 | - |
| `rsqsm_reload_len` | user int | 1 | Reload Length | clock.zs:2333 | - |
| `rsqsm_reload_hand` | user int | 1 | Reload Hands | clock.zs:2284 | - |
| `rsqsm_haptics` | user bool | true | Haptics | clock.zs:2790 | - |
| `rsqsm_lean` | nosave bool | true | Lean Out of Bullets | clock.zs:233, body.zs:120 (+1) | - |
| `rsqsm_lean_m` | nosave float | 0.06 | Lean Needed (0.02 to 0.30) | body.zs:106 | - |
| `rsqsm_lean_secs` | nosave float | 2.0 | Lean Baseline (0.5 to 6.0) | body.zs:100 | - |
| `rsqsm_smooth` | nosave bool | true | Smooth Walkers | smooth.zs:22 (+3), clock.zs:98 (+1) | - |
| `rsqsm_smooth_range` | nosave float | 1024 | Smooth Range (256 to 4096) | smooth.zs:84 | - |
| `rsqsm_smooth_max` | nosave int | 12 | Smooth Walkers (1 to 32) | smooth.zs:85 | - |
| `rsqsm_drain` | user bool | true | Color Drain | GLDEFS.txt:7 (+1), body.zs:198 (+4) | - |
| `rsqsm_drain_amt` | user float | 0.35 | Color Drain Amount (0.05 to 1.0) | body.zs:207 | - |
| `rsqsm_cdbar` | user bool | true | Countdown Bar | countdown.zs:56 | - |
| `rsqsm_cdbar_anim` | user bool | true | Bar Animation | countdown.zs:380 | - |
| `rsqsm_cdbar_size` | user float | 1.5 | Bar Size (0.5 to 2.5) | countdown.zs:128 | - |
| `rsqsm_cdbar_color` | user int | 14 | Bar Color | countdown.zs:324 | - |
| `rsqsm_storebar` | user bool | true | Stored Bar | countdown.zs:274 | - |
| `rsqsm_closecall` | nosave bool | false | Close Call | clock.zs:667 (+3) | - |
| `rsqsm_closecall_ms` | nosave int | 700 | Close Call Time (300 to 2000) | clock.zs:1316 | - |
| `rsqsm_gesture_burst` | user bool | true | Wrist Cross Bursts | clock.zs:2764 | - |
| `rsqsm_auto_cooldown` | nosave int | 25 | Auto Cooldown (0 to 60) | clock.zs:697 | - |
| `rsqsm_auto_other` | nosave bool | true | Other Mods | clock.zs:671 | - |
| `rsqsm_auto_miniboss` | nosave bool | true | Boss | clock.zs:666 | - |
| `rsqsm_debug` | nosave bool | false | Debug Log | clock.zs:701 (+1), down.zs:236 | Grenade, TacticalRig, VisualRewards, weaponsets |
| `rsqsm_dodge_depth` | nosave float | 0.10 | World Speed (0.05 to 0.95) | clock.zs:1029 | - |
| `rsqsm_dodge_lift` | nosave float | 3 | Dive Lift (0 to 12) | clock.zs:1187 | - |
| `rsqsm_dodge_burst` | nosave float | 8 | Dive Burst (0 to 30) | clock.zs:1185 | - |
| `rsqsm_dodge_leap` | nosave float | 16 | Leap (0 to 40) | clock.zs:1184, down.zs:304 | - |
| `rsqsm_dodge_me` | nosave float | 0.5 | Hang (0.0 to 1.0) | clock.zs:1094 (+1) | - |
| `rsqsm_dodge_air` | nosave float | 1.5 | Crisis Dive Air Time (1.0 to 3.0) | clock.zs:1041 | - |
| `rsqsm_me` | user bool | true | Slow Me Too | clock.zs:1221 | - |
| `rsqsm_me_ratio` | user float | 1.0 | Slow Me Too Strength (0.0 to 1.0) | clock.zs:1213 | - |
| `rsqsm_trig_key` | user bool | true | Slow Motion Key | clock.zs:657 | - |
| `rsqsm_trig_dodge` | user bool | true | Crisis Dive | clock.zs:658 | - |
| `rsqsm_trig_burst` | user bool | true | Burst | clock.zs:660 | - |
| `rsqsm_trig_wheel` | user bool | true | Wheel | clock.zs:661 | - |
| `rsqsm_trig_shove` | nosave bool | true | Gun Butt Shove | clock.zs:662 | - |
| `rsqsm_trig_smoke` | nosave bool | true | Cigarette | clock.zs:663 | - |
| `rsqsm_trig_parry` | nosave bool | true | Saber Parry | clock.zs:664 | - |
| `rsqsm_trig_block` | nosave bool | true | ShieldSaw Block | clock.zs:665 | - |
| `rsqsm_trig_forcespeed` | nosave bool | true | Force Speed | clock.zs:683 | - |
| `rsqsm_trig_remote` | nosave bool | true | Training Remote | clock.zs:680 | - |
| `rsqsm_trig_quicknade` | nosave bool | true | Quick Grenade | clock.zs:679 | - |
| `rsqsm_trig_score` | nosave bool | true | Score | clock.zs:669 | - |
| `rsqsm_trig_life` | nosave bool | true | Score New Life | clock.zs:684 | - |
| `rsqsm_trig_gbvr` | nosave bool | true | Gun Bonsai VR | clock.zs:670 | - |
| `rsqsm_trig_grenade` | nosave bool | true | Grenade Blast | clock.zs:672 (+2) | - |
| `rsqsm_trig_ou` | nosave bool | true | Over Under Blast | clock.zs:673 (+2) | - |
| `rsqsm_lowhp_at` | nosave int | 25 | Low Health At (5 to 75) | clock.zs:2566 | - |
| `rsqsm_blast_ms` | nosave int | 3000 | Blast Time (300 to 3000) | clock.zs:2435 | - |
| `rsqsm_trig_barrel_lock` | nosave bool | true | Locked Barrel | clock.zs:675 | - |
| `rsqsm_trig_barrel_multi` | nosave bool | true | Barrel Multi Kill | clock.zs:676 | - |
| `rsqsm_trig_barrel_chain` | nosave bool | true | Chain Reaction | clock.zs:677 | - |
| `rsqsm_trig_barrel_near` | nosave bool | true | Barrel Near You | clock.zs:678 | - |
| `rsqsm_trig_grappleslam` | nosave bool | true | Grapple Slam | clock.zs:681 | - |
| `rsqsm_trig_heavy` | nosave bool | true | Heavy Hit Slowdown | clock.zs:674 (+2) | - |
| `rsqsm_heavy_pct` | nosave int | 75 | Heavy Hit Size (10 to 100) | clock.zs:2684 | - |
| `rsqsm_heavy_vile` | nosave bool | true | Arch-Vile Blast | clock.zs:2694 | - |
| `rsqsm_heavy_blasted` | nosave bool | true | Blasted Off Your Feet | clock.zs:2695 | - |
| `rsqsm_heavy_behind` | nosave bool | true | Hit From Behind | clock.zs:2696 | - |
| `rsqsm_heavy_armour` | nosave bool | true | Armor Broken | clock.zs:2697 | - |
| `rsqsm_heavy_cool` | nosave int | 3 | Cooldown | clock.zs:2707 | - |
| `rsqsm_down_reverb` | nosave bool | true | Reverb When Down | reverb.zs:69 | - |
| `rsqsm_down_music` | nosave bool | true | Music | down.zs:1565 | - |
| `rsqsm_down` | nosave bool | true | Last Stand | MAPINFO.txt:3, downhud.zs:260 (+6), clock.zs:536 (+10), 5 more files | - |
| `rsqsm_down_clock` | nosave float | 9 | Clock (2 to 30) | down.zs:232 | - |
| `rsqsm_down_step` | nosave float | 3 | none | **nothing** | - |
| `rsqsm_down_drain` | nosave float | 0.25 | Slowest Clock Drain (0 to 1) | down.zs:234 | - |
| `rsqsm_down_cfg` | nosave int | 0 | none | down.zs:293 | - |
| `rsqsm_down_t_small` | nosave float | 0.25 | Time Small (0 to 10) | down.zs:296 (+2) | - |
| `rsqsm_down_t_soul` | nosave float | 0.25 | Time Lost Soul (0 to 10) | down.zs:296 (+1) | - |
| `rsqsm_down_t_big` | nosave float | 0.5 | Time Big (0 to 20) | down.zs:296 (+1) | - |
| `rsqsm_down_t_boss` | nosave float | 0.5 | Time Biggest (0 to 30) | down.zs:296 (+2) | - |
| `rsqsm_down_inv_top` | nosave float | 5 | Invulnerable Top (0 to 30) | down.zs:1388 | - |
| `rsqsm_down_inv_mid` | nosave float | 3 | Invulnerable Middle (0 to 30) | down.zs:1388 | - |
| `rsqsm_down_inv_low` | nosave float | 1 | Invulnerable Bottom (0 to 30) | down.zs:1388 | - |
| `rsqsm_down_slow_top` | nosave float | 3 | Slow After Top (0 to 30) | down.zs:1389 | - |
| `rsqsm_down_slow_mid` | nosave float | 1.5 | Slow After Middle (0 to 30) | down.zs:1389 | - |
| `rsqsm_down_slow_low` | nosave float | 5 | Slow After Bottom (0 to 30) | down.zs:1389 | - |
| `rsqsm_down_split_top` | nosave int | 100 | Armor Top (0 to 100) | down.zs:1390 | - |
| `rsqsm_down_split_mid` | nosave int | 66 | Armor Middle (0 to 100) | down.zs:1390 | - |
| `rsqsm_down_split_low` | nosave int | 33 | Armor Bottom (0 to 100) | down.zs:1390 | - |
| `rsqsm_down_bank_armor` | nosave int | 250 | Bank Armor Cap (0 to 500) | down.zs:1409 | - |
| `rsqsm_down_marker` | user int | 2 | Turn Marker | downhud.zs:650 | - |
| `rsqsm_down_redmap` | user bool | true | Red Map | clock.zs:3024 | - |
| `rsqsm_down_kneel` | user bool | false | Lower View | down.zs:235 | - |
| `rsqsm_down_panelsize` | user float | 1.0 | Panel Size (0.5 to 1.8) | downhud.zs:238 | - |
| `rsqsm_down_lines` | user int | 0 | Target Lines | downhud.zs:240 | - |
| `rsqsm_down_bw` | user bool | true | Gray World | downlook.zs:96 | - |
| `rsqsm_down_bw_fade` | user float | 1.0 | Fade (0 to 3) | downlook.zs:97 | - |
| `rsqsm_down_fog` | user int | 5 | Fog Color | downlook.zs:58 | - |
| `rsqsm_down_bw_red` | user float | 0.6 | Fog Tint Strength (0 to 1) | downlook.zs:168 | - |
| `rsqsm_down_bw_room` | user int | 1 | Room in Color | downlook.zs:221 | - |
| `rsqsm_down_ddz` | nosave int | 1 | DarkDoomZ | downlook.zs:275 | - |
| `rsqsm_ddz_saved` | nosave int | -9999 | none | downlook.zs:291 (+3) | - |
| `rsqsm_down_slowfall` | nosave bool | true | Slow Fall | down.zs:275 | - |
| `rsqsm_down_entry` | user int | 0 | Clock Entrance | downhud.zs:242, down.zs:432 | - |
| `rsqsm_down_entry_size` | user float | 1.6 | Entrance Size (1 to 3) | downhud.zs:245 | - |
| `rsqsm_down_audio` | user bool | true | Sounds | down.zs:287 | - |

## 4. What others rely on

**`RSQSM_Service`** (clock.zs:2855-3070): `scale` (the world's speed, 1000 is full), `running`, `active`, `start`, `start.auto`, `start.barrel`, `start.bossfight`, `start.reward`, `stop`, `stop.any`, `trigger.auto`, `trigger.score`, `adrenaline`, `adrenaline.add`, `arrow.add`, `arrow.clear`, `countdown`, `countdown.bottom`, `g2.addtime`, `g2.fullspeed`, `g2.slam`, `g2.slow`, `down`, `down.any`, `down.bank`, `down.count`, `down.hold`, `down.killed`, `down.left`, `down.mark`, `down.owed`, `down.plain`, `down.redmap`, `down.target`, `down.uphealth`, `slowmo.active`, `menu.locked`.

Asked by nearly every mod in the series. `scale` is asked **every tic by single effects**: Melee's sparks (`Melee/zscript/rsqml/sparks.zs:350-356`), Grenade's pieces (`Grenade/zscript/rsqgn/upg.zs:70-87`), Grapple's fire, Monsters' beams, Optimization's rounds. Your list of 11-27 has this as row 27.

**Console names** `rsm_toggle`, `rsm_on`, `rsm_off`, `rsm_pulse`, `rsqsm_start:` are shared with your own engine's slow motion. Keep.

**The rule of names.** Classes that begin with `rsq`, `ubqs` or `ssq` run at full speed unless listed (clock.zs:1395-1470). A new effect in any mod must be added to that list or keep its own clock.

**Saved names:** six level handlers, `RSQSM_AdrToken`, `RSQSM_ClawDodge`, `RSQSM_DownWatch`.

**What it asks of others:** Gun Bonsai VR (five upgrade levels, twice a map minute at most), Score (lives, words, bar place), Miniboss, Distance Grab. Missing ones are skipped.

**It stands down** when another slow motion mod is loaded (clock.zs:255-262).

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, always | The wrist gesture; reloads, blasts, barrels, close calls, heavy hits; your lean | clock.zs:1330-1381, body.zs:81-120 | Cheap; each leaves at once |
| Every tic, always | A guard item is looked for in your inventory | down.zs:406-411 | Keep the pointer |
| Every tic, time slow | Each awake thing: distance to you, its gravity, speed, frame, push, friction | clock.zs:1782-1896 | Only for what you can see |
| Every 17 tics, time slow | Every actor on the map walked | clock.zs:1701-1733 | 97 µs for 1,016 actors by the rulebook, before any test. A block search round you finds the same |
| Every spawn, time slow | Is it to be slowed, by how much | clock.zs:1739-1755, clock.zs:1550-1585 | Needed. 1.5 to 1.8 µs |
| Every 4th tic each | Up to eight sound channels asked if they play, then bent | clock.zs:1993-2000 | Only when the pitch changed or a sound began |
| Every 2nd tic, each shot | A ghost picture or a puff | clock.zs:2048-2117 | Only in sight |
| Every spawn, always | One yes or no for grenades | clock.zs:1739-1754 | Good |
| Every tic | Enemy bullets listed for the lean | body.zs:63-86 | Only while slow |
| Every frame | Bars; the DOWN panel | countdown.zs:331-422, downhud.zs:260-267 | Fine |

**What was measured** (earlier lanes)

- The slowing pass 0.9 to 1.3 ms a tic, each spawn 1.5 to 1.8 µs (`TestRig/proftool/README.md:146`, `TestRig/proftool/README.md:190`).
- 30 seconds at a quarter speed with the Minigun: the whole game 4.41 to 4.01 ms a tic after the naps, the clock 0.34 to 0.38 (`TestRig/proftool/DECISIONS_2026-11-27.md:99`).
- The walk over all actors: about 1.3 ms more on its tics in a slowed crowd (`design/code_read_2026-12-12/proof/perf/RESULT.md`).

## 6. Against the engine

**Does it right.** It moves things each tic by the slowed amount, which no engine call does; the survey calls stepping the price of the cheap way (survey 10_TIME §5.2). A push is told apart from a normal step, friction and gravity are worked out the engine's way. Resting things nap.

**Does by hand what the engine does.** It does the work of slowing for things nobody sees. The engine's `freezetics` does that for one number written every few tics. It is read before anything else in the object's tic (`src/playsim/p_mobj.cpp:3948` in the engine source), a script may write it, it is saved, and it ends by itself (survey 10_TIME §4.1). A frozen thing can still be shot, grabbed and blocked by.

**Fights the engine.** Nothing.

## 7. Faults found

1. **The README gives four wrong defaults:** Reload (`SlowMo/README.md:42`), Grenade Blast and Over Under Blast (`SlowMo/README.md:44`), Color Drain (`SlowMo/README.md:46`). All four ship on.
2. **`rsqsm_down_step` does nothing.** Its own note says it is kept for old saves of the settings.
3. **A sudden change of class rules is by hand** (clock.zs:1395-1455): a new effect of any mod that is not on the list plays at full speed in slow motion. Several have been found that way.

## 8. How to rebuild it

**The shape.** One clock (the speed, the reasons, the meter), and one slowing pass with three bands: smooth, stepping, napping. Each thing is in one band and moves between them only on change. The reasons to slow become a table: name, switch, length, depth. DOWN stays its own part.

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Out of sight: sit out by `freezetics`** (your call 1). In sight is judged a few things a tic, answers kept, as Optimization does | Those things cost one write every few tics here, and nothing in the engine while they sit | Expected; the largest step. The engine's part is read in its source, not timed | Same. Two dangers: a thing must be put back to full speed values before it steps, and a class with its own tic code may ignore the counter |
| 2 | **Search round you, not the map**, for new things to slow | The walk over all actors every 17 tics; about 1.3 ms on those tics | Measured cost, expected gain | Same |
| 3 | **The speed once for all.** Effects of other mods read one kept number instead of asking each | A question by name for each spark each tic | Expected (your row 27) | Same |
| 4 | **Sound pitch on change** | Up to eight questions to the sound system for each thing, every 4th tic | Expected | Same. A sound begun between must still be caught within 4 tics |
| 5 | **Wakes only in sight** | A particle every other tic for each unseen shot | Expected | Same |
| 6 | **Far things step too** (your call 2) | More in the open | Not known | Yes, small jumps |
| 7 | **Eight handlers into three** | Small | Expected | Same |

**Risks**

- Step 1 mixes two ways to slow. On every change of band the object's own speed, gravity and frame length must be given back exactly, or things fly off or crawl for good. The list already keeps those numbers.
- Missiles must stay in the smooth band whatever their distance if they are on a line to you: dodging is the point.
- DOWN runs the world at a twentieth of its speed. Sitting out 19 tics of 20 shows more when something comes into sight. Bring it back a tic early.

**Start-up weight**

| | |
|---|---|
| Script lines | 9,263 |
| Classes | 45 |
| Pictures | 820 small ones (0.95 MB): letters and the DOWN panel |
| Models, sounds | 12 (0.06 MB), 10 (0.39 MB) |
| Settings | 123; 86 are the free kind |

**What a rebuild must not lose:** hands and held things at full speed; hits land when shown; a push at slowed time carries as far as at full speed; all given back at the end, on a map change, on a load and on your death; the shared console names; the cause shown on the bar.

## 9. Not known, and the one test

- How much of a fight is out of sight, and so what step 1 wins.
- How many classes run their own code before the engine's, and would not sit out. The engine's `profilethinkers` list shows them: their call count does not drop.

**The one test:** on the rig, the wave fight at a fifth of speed for 30 seconds, time each tic, as it is and with step 1 alone. Then the same with you turning round, to see the change of band.

## 10. Parked for 3.0 on REMA (online play)

Not for now. On your own engine the world has a real time scale, and this pass is not needed at all. The gesture and the lean already travel as events; the rumble object is made only on the local machine (`TestRig/proftool/DECISIONS_2026-11-27.md:111`) and must not be a world object online.
