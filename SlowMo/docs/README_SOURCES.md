# RSQ SlowMo: where each README claim comes from

Commit read: 1a846b85c (2026-11-27). Paths are inside `SlowMo/`. `C` is `zscript/rsqsm/clock.zs`, `D` is
`zscript/rsqsm/down.zs`; the other `.zs` files are in `zscript/rsqsm/` and are named in full, as are the lumps. Each line
number is the line that does the thing, not the start of its function.

## How to play

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| H1 | The pose: hands closer than Wrist Gap (0.16 m), main hand at least CROSS_M (0.03 m) on the off hand's side | C:2615, C:2592, CVARINFO.txt:32 | RSQSM_Clock.LocalGesture |
| H1 | The pose's box: 0.12 to 0.6 m ahead of the head, 0.40 m below to 0.15 m above eye level | C:2616 | RSQSM_Clock.LocalGesture |
| H1 | Held for Wrist Hold (12 tics) it sends rsm_toggle 1; the hands must part first and 20 tics pass | C:2619, C:2623, C:2617, C:2625, C:2626, CVARINFO.txt:33 | RSQSM_Clock.LocalGesture |
| H1 | rsm_toggle 1 flips the held slow motion under the Wrist Cross switch; a sound and a rumble in each hand on a change | C:476, C:738, C:752, C:753, C:754, CVARINFO.txt:31 | RSQSM_Clock.NetworkProcess; RSQSM_Clock.Aim |
| H2 | The key sends rsm_toggle 2, which flips the held slow motion under the Slow Motion Key switch; no default bind | KEYCONF.txt:1, KEYCONF.txt:3, C:477, CVARINFO.txt:85 | KEYCONF alias; RSQSM_Clock.NetworkProcess |
| H3 | With Adrenaline on and the meter under To Start (25): refused, a buzz on hand 0 and the *usefail sound | C:726, C:731, C:732, CVARINFO.txt:20, CVARINFO.txt:21 | RSQSM_Clock.Aim |
| H4 | While held on (or a dive is up) the meter drains 100 over Full Meter (10 s); at zero the hold ends through Aim(false, heldWho), with the same cue as any other ending | C:1922, C:1923, C:1926, C:750, CVARINFO.txt:22 | RSQSM_Clock.Adrenaline; RSQSM_Clock.Aim |
| H5 | A kill by a player earns Per Kill (12) | C:1986, C:2003, CVARINFO.txt:24 | RSQSM_Clock.WorldThingDied; RSQSM_Clock.WorldThingDamaged |
| H5 | Damage a player takes earns half its amount | C:1991 | RSQSM_Clock.WorldThingDamaged |
| H5 | A round passing a head earns Per Near Miss (4) | round.zs:208, CVARINFO.txt:27 | RSQSM_Round.NearMisses |
| H5 | Nothing is earned while held on or diving; a chime at 100 | C:1912, C:1917 | RSQSM_Clock.AddAdrenaline |
| H6 | A new level sets the meter to 0, then takes the carried one when Keep Adrenaline is on; it is stored on the player when a level ends | C:397, C:398, C:403, C:428, CVARINFO.txt:28 | RSQSM_Clock.WorldLoaded; RSQSM_Clock.WorldUnloaded |
| H7 | The Crisis Dive key sends rsqsm_dodge; no default bind | KEYCONF.txt:4, KEYCONF.txt:5, C:372(!) | KEYCONF alias; RSQSM_Clock.NetworkProcess |
| H7 | The leap: the engine's jump, a push of Leap + Dive Burst (16 + 8) the way the stick points or the pawn faces, Dive Lift (3) upward | C:1176, C:1178, C:1182, C:1190, C:1191, CVARINFO.txt:75, CVARINFO.txt:76, CVARINFO.txt:77 | RSQSM_Clock.Dodges |
| H7 | The world heads for the dive's World Speed (0.10) while a dive is up | C:1357, C:1133, CVARINFO.txt:74 | RSQSM_Clock.WorldTick; RSQSM_Clock.DodgeDepth |
| H7 | It ends dead, after 6 s, on the ground after 2 tics, or when the meter empties | C:1147, C:1130, C:1926 | RSQSM_Clock.Dodges; RSQSM_Clock.Adrenaline |
| H7 | The diver's own movement takes Hang (0.5) of the world's slowing | C:1219, CVARINFO.txt:78 | RSQSM_Clock.SlowMe |
| H7 | Needs the Crisis Dive switch, and To Start adrenaline with Adrenaline on | C:1162, C:1168, CVARINFO.txt:86 | RSQSM_Clock.Dodges |
| H8 | Refused dead, off the ground, crouch factor under 0.75, water level 2 or more, or no jumping allowed: a debug log line only | C:1163, C:1165 | RSQSM_Clock.Dodges |
| H9 | Turning the hold on zeroes any pulse and restarts the countdown | C:743 | RSQSM_Clock.Aim |
| H10 | Slow Me Too scales the player's step, vertical speed and gravity by the world's factor to the power of Strength | C:1220, C:1238, C:1249, C:1251, CVARINFO.txt:79, CVARINFO.txt:80 | RSQSM_Clock.SlowMe |
| H11 | A player, and any inventory item with an owner, is never slowed | C:1474, C:1475 | RSQSM_Clock.RealTime |
| H12 | Only actors within Range (3000) of a player are slowed | C:1506, C:1610, CVARINFO.txt:14 | RSQSM_Clock.NearAPlayer; RSQSM_Clock.FactorFor |
| H12 | A slowed actor's states last longer, its velocity and gravity are scaled | C:1663, C:1672, C:1676 | RSQSM_Clock.Process |
| H12 | Its sounds are pitched down by Sound Follows, never below 0.4 | C:1705, C:1882, CVARINFO.txt:11 | RSQSM_Clock.Process; RSQSM_Clock.Repitch |
| H13 | A player's own missile is real time only with Slow My Shots off (or DOWN, or smoking at full speed) | C:1486, C:1488, CVARINFO.txt:15 | RSQSM_Clock.RealTime |
| H13 | Slowed missiles leave a wake particle | C:1706, C:1892, CVARINFO.txt:19 | RSQSM_Clock.Process; RSQSM_Clock.Wake |
| H14 | A player's hitscan while slowed leaves a particle trail from the muzzle to the hit, if 32 units or longer | round.zs:79, round.zs:80, round.zs:85, round.zs:99, CVARINFO.txt:18 | RSQSM_Shots.WorldHitscanFired |
| H15 | A monster's hitscan while slowed is cancelled and a round is spawned in its place | round.zs:25, round.zs:26, round.zs:43, round.zs:71, CVARINFO.txt:16 | RSQSM_Shots.WorldHitscanPreFired |
| H15 | The round flies at Round Speed (14) at the set world speed | round.zs:66, round.zs:68, C:1401, CVARINFO.txt:17 | RSQSM_Shots.WorldHitscanPreFired; RSQSM_Clock.Refresh |
| H15 | A hit deals the shot's own damage | round.zs:48, round.zs:165 | RSQSM_Round.SpecialMissileHit |
| H16 | The lean: head Lean Needed (0.06 m) off its baseline, stick centred, the pawn moved with it; sent as rsqsm_lean | body.zs:109, body.zs:123, CVARINFO.txt:43 | RSQSM_Body.LocalHead |
| H16 | A round on the side leaned away from passes | body.zs:144, body.zs:145, round.zs:162 | RSQSM_Body.LeanDodges; RSQSM_Round.SpecialMissileHit |
| H16 | Other slowed enemy bullets are let through the same way | body.zs:176, body.zs:177 | RSQSM_Body.LeanPass |
| H16 | Needs the Lean Out of Bullets row | C:262, CVARINFO.txt:42 | RSQSM_Clock.LeanOn |
| H17 | A round whose closest pass was within 64 units: a crack under 22, else a whiz; a buzz in each hand; adrenaline | round.zs:198, round.zs:203, round.zs:204, round.zs:205, round.zs:206, round.zs:208 | RSQSM_Round.NearMisses |
| H18 | One tic's damage must reach Heavy Hit Size (75%) of max health | C:2539, C:2544, CVARINFO.txt:115 | RSQSM_Clock.HeavyHits |
| H18 | The special attackers: legendary, champion, miniboss, thrall, +BOSS, big demon | C:2490, C:2491, C:2493, C:2494, C:2495, C:2496, C:2465 | RSQSM_Clock.SpecialKind; RSQSM_Clock.BigKind |
| H18 | The four extras: Arch-Vile fire, thrown up by 10 or more, over 60 degrees off the view, armour gone | C:2510, C:2518, C:2547, C:2548, C:2445, C:2446 | RSQSM_Clock.HeavyNote; RSQSM_Clock.HeavyHits |
| H18 | It slows for HH_MS (3 s); never on a killing hit or while DOWN | C:2571, C:2444, C:2541, C:2543, CVARINFO.txt:114 | RSQSM_Clock.HeavyHits |
| H19 | Barrel Near You: a barrel dies within 2 m of a living player | C:2384, C:2289, CVARINFO.txt:109 | RSQSM_Clock.BarrelDeath; RSQSM_Clock.BarrelNear |
| H19 | Barrel Multi Kill: one barrel's blast kills a second monster the same tic | C:2392, CVARINFO.txt:107 | RSQSM_Clock.BarrelDeath |
| H19 | Chain Reaction: a barrel dies to another barrel's blast | C:2380, CVARINFO.txt:108 | RSQSM_Clock.BarrelDeath |
| H19 | The cue slows for Blast Time (3000 ms) | C:2405, C:2273, CVARINFO.txt:103 | RSQSM_Clock.BarrelCues; RSQSM_Clock.BlastMs |
| H20 | An automatic trigger is refused until Auto Cooldown (25 s) after the last automatic pulse ended | C:832, C:865, CVARINFO.txt:68 | RSQSM_Clock.Trigger |
| H20 | Heavy Hit shares that wait only with Cooldown: Shared; the default is No Limit | C:2571, CVARINFO.txt:120 | RSQSM_Clock.HeavyHits |
| H21 | The stored bar: the meter, drawn whenever Stored Bar and Adrenaline are on, with a tick at To Start | countdown.zs:245, countdown.zs:362, countdown.zs:374, CVARINFO.txt:58 | RSQSM_Countdown.StoreOn; RSQSM_Countdown.RenderOverlay |
| H21 | The countdown bar shows for automatic slows (every slow with Adrenaline off), under the stored row, with the cause word | countdown.zs:51, countdown.zs:381, countdown.zs:394, CVARINFO.txt:52 | RSQSM_Countdown.ShowsFor; RSQSM_Countdown.RenderOverlay |
| H21 | The rows end left of Score's bar | countdown.zs:114 | RSQSM_Countdown.Slot |
| H22 | The hold is the buddha flag; a lethal hit that leaves the player at 1 HP starts DOWN | D:356, D:697, D:703, D:723(!), CVARINFO.txt:125 | RSQSM_Down.Hold; RSQSM_Down.PlayerHit |
| H22 | The clock starts at Clock (9 s) times 1, 2/3 or 1/3 by the DOWN count | D:749, D:218, D:217, CVARINFO.txt:126 | RSQSM_Down.Start; RSQSM_Down.StartShare |
| H22 | The world goes to DEPTH (0.05) while anyone is DOWN | C:1360, D:78 | RSQSM_Clock.WorldTick |
| H22 | The hit sound, the ringing, a rumble in each hand | D:763, D:764, D:767, D:768, CVARINFO.txt:162 | RSQSM_Down.Start |
| H22 | The target: the attacker if alive within 1024, or in sight within 2048; else a copy is queued to spawn in view | D:782, D:795, D:800, D:85, D:86, D:1066 | RSQSM_Down.Start; RSQSM_Down.SpawnInView |
| H22 | The boost: a light, full-bright, x1.15 size, plus half its spawn health | D:1181, D:1183, D:1185, D:1187, D:1188, D:82 | RSQSM_Down.Boost |
| H23 | Falling, Crush, no source, a player as source, or a non-monster: the hold lets go and the killing damage is dealt | D:710, D:711, D:712, D:713, D:717, D:723, D:724 | RSQSM_Down.PlayerHit |
| H24 | While DOWN the speed factor is CRAWL_K (a third) | D:246, D:81, D:1638 | RSQSM_Down.Crawl; RSQSM_DownWatch.GetSpeedFactor |
| H24 | A downed player's own missiles are real time | C:1491 | RSQSM_Clock.RealTime |
| H24 | While DOWN the hold stays armed | D:342 | RSQSM_Down.Armed |
| H25 | The crosshair: in sight and within 38 degrees | plate.zs:281, plate.zs:223 | RSQSM_Plate.MarksTick |
| H25 | Past 75 degrees the edge arrow, else the trail of six chevrons at eye level | plate.zs:287, plate.zs:224, plate.zs:366, plate.zs:373, downhud.zs:640 | RSQSM_Plate.MarksTick; RSQSM_Plate.Trail; RSQSM_DownHud.DrawEdges |
| H25 | The grey world with its tint, for the console player while DOWN | downlook.zs:104, downlook.zs:182, downlook.zs:183, CVARINFO.txt:152 | RSQSM_Down.LookTick; RSQSM_Down.GreyApply |
| H26 | Only the target and the bonus monsters buy time | D:656 | RSQSM_Down.WorldThingDamaged |
| H26 | Up to 10 bonus monsters from the nearest 20 in sight within 2048 | D:134, D:135, D:136, D:157, D:164 | RSQSM_Down.BonusStep |
| H26 | A bonus monster's mark: a white crosshair | plate.zs:123, plate.zs:92 | RSQSM_Plate.BonusTick |
| H26 | Time bought: damage over spawn health times the monster's seconds, capped at the Clock | D:662, D:663, D:633, D:634, D:636, D:643, CVARINFO.txt:131, CVARINFO.txt:132, CVARINFO.txt:133, CVARINFO.txt:134 | RSQSM_Down.WorldThingDamaged; RSQSM_Down.SecsPerMonster |
| H26 | The pool pours in at most 1 less Slowest Clock Drain (0.25) a tic | D:460, D:462, CVARINFO.txt:128 | RSQSM_Down.ClockTick |
| H27 | The last owed target dead: Revive | D:1298 | RSQSM_Down.TargetDown |
| H27 | Health raised to 100, 66 or 33% of max by the DOWN count | D:1348, D:1412 | RSQSM_Down.Revive; RSQSM_Down.UpHealthShare |
| H27 | The tier is the third of the clock at the kill | D:1327, D:1328, D:240 | RSQSM_Down.Revive; RSQSM_Down.TierAt |
| H27 | Invulnerable 5 / 3 / 1 s and slow motion 3 / 1.5 / 5 s by tier | D:1338, D:1339, D:1403, CVARINFO.txt:135, CVARINFO.txt:136, CVARINFO.txt:137, CVARINFO.txt:138, CVARINFO.txt:139, CVARINFO.txt:140 | RSQSM_Down.Revive |
| H27 | Armour raised to the tier's share of 100 when nothing is banked | D:1361, D:1363, CVARINFO.txt:141, CVARINFO.txt:142, CVARINFO.txt:143 | RSQSM_Down.Revive |
| H27 | Each held gun's magazine (its second ammo) filled | D:1369, D:1569 | RSQSM_Down.Revive; RSQSM_Down.ReloadHeld |
| H28 | The clock at zero: Fail, which deals the killing damage | D:378, D:1472 | RSQSM_Down.WorldTick; RSQSM_Down.Fail |
| H29 | With Wrist Cross Bursts on the gesture sends rsqsm_burst | C:2622, C:506, CVARINFO.txt:63 | RSQSM_Clock.LocalGesture; RSQSM_Clock.NetworkProcess |
| H29 | The burst: a 4000 ms pulse, its share of the meter (ms over Full Meter) taken first | C:998, C:1012, C:1013 | RSQSM_Clock.Burst |
| H30 | With Adrenaline off a held start sets an end Slow Motion Length (6 s) away, and the hold ends there | C:741, C:1341, C:278, CVARINFO.txt:23 | RSQSM_Clock.Aim; RSQSM_Clock.WorldTick; RSQSM_Clock.HeldSecs |
| H31 | A reload starts when the hand's weapon enters a reload state, or ammo moves between its two ammo types while it is not ready | C:2132, C:2076, C:2128 | RSQSM_Clock.Reloads; RSQSM_Clock.HandReloading |
| H31 | It slows for Reload Time (1200 ms) | C:2172, C:2175, CVARINFO.txt:34, CVARINFO.txt:35 | RSQSM_Clock.Reloads |
| H31 | A reload within 105 tics of a reload button press gets none | C:2111, C:2114, C:2163, C:2165, C:2043 | RSQSM_Clock.Reloads |
| H32 | A missile whose path passes the player within 14 tics, inside 400 units, sets off Close Call Time (700 ms) | C:1308, C:1310, C:1313, C:1315, C:1316, C:1282, C:1283, CVARINFO.txt:61, CVARINFO.txt:62 | RSQSM_Clock.CloseCalls |
| H33 | The grenade classes and the over-under class | C:2229, C:2230 | RSQSM_Clock.BlastKind |
| H33 | A player's own blast slows for Blast Time | C:2270, C:2271, CVARINFO.txt:100, CVARINFO.txt:101 | RSQSM_Clock.BlastAt |
| H34 | With Lower View on the DOWN target height is CROUCH_K (0.4) of standing | D:520, D:79, D:220, CVARINFO.txt:147 | RSQSM_Down.Crouch |
| H35 | Colour Drain sets the shader's amount from the clock: Colour Drain Amount (0.35) at full depth | body.zs:208, body.zs:213, body.zs:215, body.zs:222, CVARINFO.txt:48, CVARINFO.txt:49, GLDEFS.txt:7 | RSQSM_Body.RenderOverlay |
| H36 | rsm_state prints the clock | C:507, C:508 | RSQSM_Clock.NetworkProcess |

## Works with

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| X1 | Min SlowMo Ease is a floor under both ramps | C:279, C:280 | RSQSM_Clock.RampIn; RSQSM_Clock.RampOut |
| X2 | rsm_on is the Wheel's: held on under the Wheel switch, with no Slow Motion Length; rsm_off ends it | C:481, C:741, C:484, CVARINFO.txt:88 | RSQSM_Clock.NetworkProcess; RSQSM_Clock.Aim |
| X2 | A held start needs To Start adrenaline and drains the meter | C:726, C:1922 | RSQSM_Clock.Aim; RSQSM_Clock.Adrenaline |
| X3 | A pulse with rsqml_fear the same tic is Melee's shove: deliberate, under the Gun Butt Shove switch | C:492, C:539, CVARINFO.txt:90 | RSQSM_Clock.NetworkProcess; RSQSM_Clock.ResolvePulses |
| X3 | start.barrel (3000 ms by default) and stop | C:2802, C:2805, C:2806 | RSQSM_Service.GetInt |
| X3 | RSQML_Spark slows with the world; RSQML_Dizzy stays real time | C:1438, C:1445 | RSQSM_Clock.SeriesRule |
| X4 | A pulse with rsqtr_cigslowmo the same tic is the cigarette; its third argument asks for full speed movement | C:498, C:542, C:590, CVARINFO.txt:91 | RSQSM_Clock.NetworkProcess; RSQSM_Clock.ResolvePulses; RSQSM_Clock.SmokeStart |
| X4 | The smoke's own end is kept; only death and DOWN end it | C:593, C:635, C:636 | RSQSM_Clock.SmokeStart; RSQSM_Clock.SmokeKeep |
| X4 | What is left is carried on the player to the next level and resumed | C:432, C:392, C:632 | RSQSM_Clock.WorldUnloaded; RSQSM_Clock.WorldLoaded; RSQSM_Clock.SmokeKeep |
| X4 | The smoker's missiles are real time while his full speed lasts | C:1494 | RSQSM_Clock.RealTime |
| X4 | A smoke during a running slow, or a world slow during a smoke, is added after it | C:848 | RSQSM_Clock.Trigger |
| X4 | Getting up in the top tier tells the joined services down.revive | D:1393, D:1395 | RSQSM_Down.Revive |
| X5 | Saber: the parry (500 ms at 35%), Force Speed (other lengths at 35%), the training remote (ubqs_remoteslowmo) | C:565, C:560, C:552, C:673, CVARINFO.txt:92, CVARINFO.txt:94 | RSQSM_Clock.ResolvePulses; RSQSM_Clock.ParryOrBlock |
| X6 | ShieldSaw: the block | C:559, C:566, C:674, CVARINFO.txt:93 | RSQSM_Clock.ResolvePulses; RSQSM_Clock.ParryOrBlock |
| X6 | SSQ_BashHit slows with the world | C:1442 | RSQSM_Clock.SeriesRule |
| X7 | Grenade: the Skeet Window and the Quick Grenade, named by rsqgn_skeetslowmo and rsqgn_quickslowmo | C:495, C:496, C:547, C:550, CVARINFO.txt:95 | RSQSM_Clock.NetworkProcess; RSQSM_Clock.ResolvePulses |
| X7 | RSQGN_Thrown and RSQGN_HandBlast count for Grenade Blast | C:2229 | RSQSM_Clock.BlastKind |
| X7 | Its blasts slow; its barrel is real time while alive | C:1435, C:1444, C:1481 | RSQSM_Clock.SeriesRule; RSQSM_Clock.RealTime |
| X8 | Score's two pulses are automatic, under the Score switch | C:576, C:681, C:683, CVARINFO.txt:96 | RSQSM_Clock.ResolvePulses; RSQSM_Clock.IsScorePulse |
| X8 | start.reward: life.used or life.up | C:2817, C:2818, C:2821, C:2822 | RSQSM_Service.GetInt |
| X8 | DOWN reads Score's lives; a life spent sets the count to 0 | D:454, D:431, D:435 | RSQSM_Down.LivesOf; RSQSM_Down.WatchLives |
| X8 | The Revenge award; Score's monster.name; Score's font when its service class exists | D:1297, D:1608, D:1596, downhud.zs:171, downhud.zs:186 | RSQSM_Down.TargetDown; RSQSM_Down.Award; RSQSM_Down.NameOf; RSQSM_DownHud.Text |
| X8 | The bars take their place from Score's hud.cx, hud.bar.bottom, hud.bar.w | countdown.zs:265, countdown.zs:266, countdown.zs:267 | RSQSM_Countdown.ScoreSpot2 |
| X8 | A claw dodged by leaning is sent to Score as a touch | C:2937 | RSQSM_ClawDodge.AbsorbDamage |
| X9 | Gun Bonsai VR is its service RSQ_MeleeUpgradeService answering loaded 1 | C:213, C:214 | RSQSM_Clock.GbRefresh |
| X9 | Longer: the burst 5000 / 6000 / 8000 ms, the meter 25% longer a level | C:255, C:256 | RSQSM_Clock.BurstMs; RSQSM_Clock.AdrSecs |
| X9 | Deeper: x0.8, 0.6, 0.4; Cheaper: 20% less a level | C:197, C:257 | RSQSM_Clock.Depth; RSQSM_Clock.CostK |
| X9 | Lean Dodge gates the lean; the menu row is a gated row; level 2 dodges a claw | C:265, MENUDEF.txt:75, C:2904, C:2905, C:2923, C:2935 | RSQSM_Clock.LeanOn; RSQSM_Service.GetIntUI; RSQSM_ClawDodge.AbsorbDamage |
| X9 | Matrix: the drain at least 0.85 | body.zs:207, body.zs:214 | RSQSM_Body.RenderOverlay |
| X9 | Its three pulses are automatic, under the Gun Bonsai VR switch | C:577, C:688, CVARINFO.txt:97 | RSQSM_Clock.ResolvePulses; RSQSM_Clock.IsBonsaiPulse |
| X9 | adrenaline.add | C:2734 | RSQSM_Service.GetInt |
| X10 | Miniboss's window pulse is automatic, under the Boss switch, and never outlasts the window | C:578, C:718, C:1344, CVARINFO.txt:70, MENUDEF.txt:165 | RSQSM_Clock.ResolvePulses; RSQSM_Clock.MinibossWindow; RSQSM_Clock.WorldTick |
| X10 | start.bossfight: automatic, no shared cooldown | C:2830 | RSQSM_Service.GetInt |
| X10 | Its miniboss and thralls are special attackers; a Bossfight skips Heavy Hit's own cooldown | C:2493, C:2494, C:2526, C:2565 | RSQSM_Clock.SpecialKind; RSQSM_Clock.BossfightOn; RSQSM_Clock.HeavyHits |
| X10 | The DOWN target in a fight is the service's fight.target, not boosted | D:836, D:772, D:852 | RSQSM_Down.FightTarget; RSQSM_Down.Start; RSQSM_Down.AddTarget |
| X10 | arrow.add / arrow.clear | C:2729, C:2730, arrows.zs:43 | RSQSM_Service.GetInt; RSQSM_Arrows.AddArrow |
| X10 | With its meter size cvar present the bars use it in place of Bar Size | countdown.zs:107, countdown.zs:108 | RSQSM_Countdown.Slot |
| X11 | Locked Barrel asks RSQDG_ThrowService lockon.met | C:2416, C:2417, C:2379, CVARINFO.txt:106 | RSQSM_Clock.LockedBarrel; RSQSM_Clock.BarrelDeath |
| X12 | Grapple's four requests | C:2775, C:2776, C:2777, C:2778, CVARINFO.txt:110 | RSQSM_Service.GetInt |
| X12 | RSQGR_Fire slows with the world | C:1440 | RSQSM_Clock.SeriesRule |
| X13 | VisualRewards: the banner, the toast, the DOWN music scene | D:1437, D:1386, D:1451, D:1509 | RSQSM_Down.Banner; RSQSM_Down.Revive; RSQSM_Down.Toast; RSQSM_Down.DownMusic |
| X13 | The words over monsters | plate.zs:98, plate.zs:93, plate.zs:126 | RSQSM_Plate.Word; RSQSM_Plate.BonusTick |
| X13 | The bank: with its Kill Rewards handler and setting, banked armour is paid up to Bank Armour Cap (250) | D:1319, D:1353, D:1356, D:1310, CVARINFO.txt:144 | RSQSM_Down.BankAvailable; RSQSM_Down.Revive; RSQSM_Down.Bank |
| X13 | Its QVW glyphs draw the cause word when present | countdown.zs:226 | RSQSM_Countdown.DrawCause |
| X13 | An unrecognised pulse is Other Mods, automatic | C:579 | RSQSM_Clock.ResolvePulses |
| X14 | Glow In The Dark: down.redmap answers 1 while the console player is DOWN with Red Map on | C:2855, C:2857, C:2859, CVARINFO.txt:146 | RSQSM_Service.DownAsk |
| X14 | Fog Colour 7 takes the opposite hue of the sector's glow colour | downlook.zs:86, downlook.zs:88, downlook.zs:91 | RSQSM_Down.FogOf |
| X15 | DarkDoomZ: its ddz_mode set to 12 or 11 while DOWN, single player, and put back | downlook.zs:278, downlook.zs:281, downlook.zs:293, downlook.zs:303, downlook.zs:275, CVARINFO.txt:157 | RSQSM_Down.DdzTick; RSQSM_Down.DdzLet; RSQSM_Down.DdzMode |
| X16 | LiveReverb is found by its class DistanceCheckerCeiling; the sector's environment is 0 standing, its own while DOWN | reverb.zs:49, reverb.zs:69, reverb.zs:85, reverb.zs:92, CVARINFO.txt:123 | RSQSM_Reverb.WorldTick; RSQSM_Reverb.Hold |
| X17 | LegenDoom: the target is given its guaranteed legendary pickup; a legendary is a special attacker | D:1141, D:1149, C:2490 | RSQSM_Down.Boost; RSQSM_Clock.SpecialKind |
| X18 | Champions: found by its handler; a non-champion killer in the fight is swapped; the first candidate Champions makes a champion is the target | D:990, D:784, D:790, D:1019, D:1025 | RSQSM_Down.ChampionsOn; RSQSM_Down.Start; RSQSM_Down.ChampRoll |
| X18 | A target at 1 HP that is buddha, invisible and not shootable counts as killed; a champion is a special attacker | D:1240, D:1243, C:2491 | RSQSM_Down.WatchTargets; RSQSM_Clock.SpecialKind |
| X19 | A fast small enemy missile is slowed further, to the round speed | C:1615, C:1618 | RSQSM_Clock.FactorFor |
| X19 | Such a bullet is let through a leaning player | body.zs:55, body.zs:177 | RSQSM_Body.SlowedBullet; RSQSM_Body.LeanPass |
| X19 | The reload states, the grenade and over-under classes, the barrel by replacement | C:2077, C:2079, C:2081, C:2083, C:2085, C:2229, C:2230, C:2304 | RSQSM_Clock.HandReloading; RSQSM_Clock.BlastKind; RSQSM_Clock.BarrelClass |
| X19 | With the Sounds row off the heartbeat is heartbeat1 / heartbeat2 when that sound exists | D:494, D:495 | RSQSM_Down.Heartbeat |
| X20 | The rival classes; stood down unless rsm_yield is 0; the tick returns | C:288, C:293, C:1335, CVARINFO.txt:8 | RSQSM_Clock.RivalLoaded; RSQSM_Clock.StoodDown; RSQSM_Clock.WorldTick |
| X21 | Any other rsm_pulse: othermod, automatic, the Other Mods switch | C:579, C:787, CVARINFO.txt:69 | RSQSM_Clock.ResolvePulses; RSQSM_Clock.CatOn |

## For other mods

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| S1 | rsm_toggle: argument 1 the wrist cross, anything else (2, or bare) the key | C:470, C:472, C:473 | RSQSM_Clock.NetworkProcess |
| S2 | rsm_on, rsm_off (stopping is never refused) | C:481, C:484, C:725 | RSQSM_Clock.NetworkProcess; RSQSM_Clock.Aim |
| S3 | rsm_pulse: queued, resolved in the tick; 30 ms to 30 s, 5% to 100%, longer and slower win; not while held on | C:485, C:488, C:537, C:981, C:982, C:985, C:986, C:974, C:827 | RSQSM_Clock.NetworkProcess; RSQSM_Clock.ResolvePulses; RSQSM_Clock.Pulse; RSQSM_Clock.Trigger |
| S4 | rsqsm_start:<who>: 0 ms is 4 s, 0 speed is the slider, flag 1 automatic, the Other Mods switch | C:499, C:501, C:502, C:504, C:901, C:902, C:903, C:898 | RSQSM_Clock.NetworkProcess; RSQSM_Clock.Start |
| S5 | rsqsm_burst, rsqsm_dodge, rsm_state | C:506, C:372(!), C:507 | RSQSM_Clock.NetworkProcess |
| S6 | The marker events read the same tic | C:492, C:495, C:496, C:497, C:498 | RSQSM_Clock.NetworkProcess |
| S7 | slowmo.active, active, scale, running | C:2736, C:2739, C:2740, C:2743 | RSQSM_Service.GetInt |
| S8 | trigger.auto, trigger.score | C:2750, C:2754, C:2758, C:2761 | RSQSM_Service.GetInt |
| S9 | adrenaline.add, adrenaline, countdown | C:2734, C:2735, C:2833 | RSQSM_Service.GetInt |
| S10 | start, start.auto, start.bossfight, start.barrel, start.reward, stop | C:2781, C:2782, C:2826, C:2830, C:2801, C:2802, C:2815, C:2821, C:2803, C:2805 | RSQSM_Service.GetInt |
| S11 | g2.slow, g2.addtime, g2.slam, g2.fullspeed | C:2775, C:2776, C:2777, C:2778 | RSQSM_Service.GetInt |
| S12 | arrow.add, arrow.clear; 32 at most | C:2725, C:2729, C:2730, arrows.zs:30, arrows.zs:53 | RSQSM_Service.GetInt; RSQSM_Arrows.AddArrow |
| S13 | down, down.hold, down.any, down.redmap, down.left | C:2853, C:2854, C:2855, C:2861 | RSQSM_Service.DownAsk |
| S14 | down.count, down.uphealth, down.owed, down.killed, down.mark | C:2866, C:2871, C:2872, C:2874, C:2875, C:2882 | RSQSM_Service.DownAsk |
| S15 | down.target through GetInt: 0, or 1 to 3 by the clock's third | C:2792, C:2798, C:2799 | RSQSM_Service.GetInt |
| S16 | down.bank | C:2839, D:1310 | RSQSM_Service.GetInt; RSQSM_Down.Bank |
| S17 | GetIntUI: countdown, the down requests, countdown.bottom, menu.locked | C:2890, C:2891, C:2892, C:2900, C:2903 | RSQSM_Service.GetIntUI |
| S18 | GetObject answers null; the class overrides only GetInt, GetObject and GetIntUI | C:2722, C:2845, C:2847, C:2887 | RSQSM_Service |
| S19 | The join: services named RSQDownJoin are told each event | D:1580, D:1583, D:769, D:863, D:669, D:1297, D:1392, D:1395, D:1469 | RSQSM_Down.Tell |

## Limits

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| L1 | KEYCONF has two menu keys and no default bind line | KEYCONF.txt:3, KEYCONF.txt:5 | KEYCONF |
| L2 | The only button bits read are the reload buttons; the stick is read for the dive and the lean | C:2111, C:1181, body.zs:108 | RSQSM_Clock.Reloads; RSQSM_Clock.Dodges; RSQSM_Body.LocalHead |
| L3 | A trigger and the burst are refused while held on | C:827, C:1001 | RSQSM_Clock.Trigger; RSQSM_Clock.Burst |
| L4 | One scale and one meter in the handler | C:62, C:70 | RSQSM_Clock |
| L5 | A new level starts with the hold off and the scale at 1 | C:377 | RSQSM_Clock.WorldLoaded |
| L6 | MAXSCAN 4000; only actors near a player are gathered | C:153, C:1519, C:1570 | RSQSM_Clock.Consider; RSQSM_Clock.Gather |
| L7 | A player's shot, a melee attack or a reach of 128 or less is never a round | round.zs:25, round.zs:27 | RSQSM_Shots.WorldHitscanPreFired |
| L8 | Classes named rsq, ubqs, ssq are real time unless on the SLOW or DIES_SLOW list | C:1465, C:1466, C:1431, C:1444, C:1453 | RSQSM_Clock.ClassRule; RSQSM_Clock.SeriesRule |
| L9 | RELOAD_CAP_MS 10000 | C:2034, C:2172 | RSQSM_Clock.Reloads |
| L10 | Close Call skips missiles with Speed 40 or more and a player's own | C:1288, C:1299 | RSQSM_Clock.WatchCloseCall; RSQSM_Clock.CloseCalls |
| L11 | DODGE_MAX_TICS is 6 seconds | C:1130, C:1147 | RSQSM_Clock.Dodges |
| L12 | Stood down: the clock's tick returns, a held start returns, DOWN is not armed | C:1335, C:723, D:345 | RSQSM_Clock.WorldTick; RSQSM_Clock.Aim; RSQSM_Down.Armed |
| L13 | The hold is not taken when the buddha flag is already set, and DOWN needs the hold | D:355, D:703 | RSQSM_Down.Hold; RSQSM_Down.PlayerHit |
| L14 | Without Score's service the lives watch returns before any reset; each DOWN adds one to the count | D:428, D:435, D:736, D:218, D:1412 | RSQSM_Down.WatchLives; RSQSM_Down.Start |
| L15 | The panel, the plate and the grey world are the console player's; DarkDoomZ needs single player | downhud.zs:265, D:401, downlook.zs:102, downlook.zs:281 | RSQSM_DownHud.Draw; RSQSM_Down.WorldTick; RSQSM_Down.LookTick; RSQSM_Down.DdzTick |
| L16 | Nothing is drawn over a menu or the automap | countdown.zs:307, downhud.zs:264, arrows.zs:126 | RSQSM_Countdown.RenderOverlay; RSQSM_DownHud.Draw; RSQSM_Arrows.RenderOverlay |
