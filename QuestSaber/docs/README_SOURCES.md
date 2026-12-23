# RSQ Saber: where each README claim comes from

Commit read: 692b3e53c (2026-11-27); `QuestSaber/` is unchanged at be048d6e1, the commit the README is stamped with and
the one other mods' lines are cited at. Paths are inside `QuestSaber/` unless they start with another mod's folder. `Z`
is `zscript.txt` and, since that file was split into its five parts on 2026-12-23 (the lines were moved, and these
numbers moved with them; `(!)` marks a line that was changed since and must be read again), `ZS` is
`zscript/ubqs_saber.zs`, `ZB` `zscript/ubqs_blade.zs`, `ZT` `zscript/ubqs_thrown.zs`, `ZF` `zscript/ubqs_force.zs`, `ZR`
`zscript/ubqs_remote.zs`; `HIP` is `zscript/ubqs_hip.zs`, `FL` is `zscript/ubqs_fling.zs`; the lumps are named in full
(`CVARINFO`, `MENUDEF`, `KEYCONF`: they have no extension). Each line number is the line that does the thing, not the
start of its function.

## How to play

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| H0 | Each saber is its class's hand; the fire and alt fire bits follow that hand | ZS:862, ZS:863, ZS:362, ZS:743 | UBQS_SaberBase.DoEffect; A_UBHold; TickFireLatch |
| H0 | No hand position: not lit, and DoEffect stops before the hum, the cut and the blocks | ZS:677, ZS:681, ZS:935 | UBQS_SaberBase.HandLive; Lit; DoEffect |
| H1 | Every 5 tics, while Sabers is on and Slappers Only is not, a player without the saber is given it when Start With Saber is on; the Force item with it | Z:1249, Z:1257, Z:1258, Z:1261, Z:1262, Z:1290, Z:1320, CVARINFO:8, CVARINFO:66 | UBQS_Bridge.WorldTick |
| H1 | Slot 1 | ZS:92, KEYCONF:1 | UBQS_SaberBase Default; KEYCONF AddSlotDefault |
| H2 | Raised; the Ready state runs four ignition frames of 2 tics; lit and the ignition sound once a draw; then the hum loop | ZS:1790, ZS:1801, ZS:1804, ZS:326, ZS:328, ZS:954, ZS:957 | UBQS_SaberBase states Select, Ready; A_UBOn; DoEffect |
| H3 | The second saber is given while Dual Sabers allows it, and brought up in an off hand that is empty or holds a filler, unless the main weapon is two-handed | Z:1308, Z:1310, Z:1335, Z:1372, Z:1383, Z:1386, Z:1391, Z:387, CVARINFO:9, MENUDEF:132 | UBQS_Bridge.WorldTick; UBQS_SaberOff Default |
| H4 | The saber just in the main hand: an off hand that is empty, RSQ_Hands or a Melee glove gets the Force hand, when no second saber is due there | Z:1204, Z:1209, Z:1210, Z:1214, Z:1162, Z:1159 | UBQS_Bridge.ForceCombo; ForceHandIsEmpty |
| H4 | The main hand not the saber: a Force hand in the off hand is replaced the same tic; only with Force Only With Saber | Z:1183, Z:1186, Z:1197, Z:1117, Z:1126, CVARINFO:87 | UBQS_Bridge.ForceCombo; ForceOnlyWithSaber; SaberMain |
| H5 | The tip's travel this tic, the body's own taken out; at Swing to Cut (8) or more it cuts | ZS:990, ZS:993, ZS:1025, ZS:1030, CVARINFO:38, MENUDEF:181 | UBQS_SaberBase.DoEffect |
| H5 | The cut's damage call, the hit sound at the body, one buzz a swing; the whoosh at real speed, 8 tics apart | ZB:266, ZB:291, ZB:301, ZS:1034, ZS:1036 | UBQS_SaberBase.CutLine; DoEffect |
| H6 | Damage x clamp(speed / 20, 0.5, 2); Damage 30, the menu 15 to 60 | ZB:171, ZB:173, ZB:253, CVARINFO:19, MENUDEF:148 | UBQS_SaberBase.CutLine |
| H6 | The shove along the swing, scaled by 100 / mass | ZB:285, ZB:287 | UBQS_SaberBase.CutLine |
| H7 | The same monster again after 8 tics; a 3 unit pad; a sight check from the owner | ZB:169, ZB:170, ZB:252 | UBQS_SaberBase.CutLine; CutCandidate |
| H8 | The decaying sum (x0.75 a tic) counted at 0.6: a steady speed s gives 2.4 s, so 3.4 reaches 8; the whoosh needs the real speed | ZS:1001, ZS:1002, ZS:1030, ZS:1034 | UBQS_SaberBase.DoEffect |
| H9 | Stab: the hand's step within 30 degrees of the blade and the blade turned under 30; the first body only; x1.5; no shove | ZB:145, ZB:146, ZB:208, ZB:239, ZB:253, ZB:285 | UBQS_SaberBase.CutLine |
| H10 | A missile whose path (lookahead tics of its velocity) comes within its radius + Block Width of the swept blade is turned | ZB:389, ZB:390, ZB:410, ZB:419, ZB:420, CVARINFO:42, CVARINFO:79, MENUDEF:205, MENUDEF:207 | UBQS_SaberBase.Deflect |
| H10 | 1.2 times its speed; aim 1: the monster nearest the gaze within 14 degrees, else where you look; it becomes yours | ZB:432, ZB:435, ZB:498, ZB:500, ZB:502, ZB:515, CVARINFO:77, MENUDEF:183 | UBQS_SaberBase.BatBack |
| H11 | Every monster hitscan is tested before it is traced; the ray within Block Width of the swept blade, in front of you, is stopped | Z:980, Z:983, Z:1000, ZB:894, ZB:906, ZB:908 | UBQS_Bridge.WorldHitscanPreFired; UBQS_SaberBase.StopsHitscan |
| H11 | The return bolt: UBQS_Bolt at the shooter, 20 damage, speed 60 | ZB:831, ZB:841, Z:362, Z:361 | UBQS_SaberBase.BlockFx; UBQS_Bolt Default |
| H12 | Melee: the line from the attacker's middle to yours within Block Width of the blade; damage 0; pain and a push; the block's bolt | ZB:716, ZB:719, ZB:639, ZB:732, ZB:740, ZB:753, ZB:754, ZB:756 | UBQS_SaberBase.ModifyDamage; BladeInPath |
| H13 | A missile or a blast that reached you: tested on contact; the missile itself is sent back and flies on through you; a blast is stopped | ZB:701, ZB:703, ZB:972, ZB:979, ZB:981, ZB:960, ZB:962 | UBQS_SaberBase.ModifyDamage; ContactBlock |
| H14 | Parry: the tip's step 6 or more, at least 0.3 into the shot; gain up to 2; double knock; higher clash; starburst; the bolt's speed and the melee push times the gain | ZB:769, ZB:778, ZB:803, ZB:800, ZB:822, ZB:841, ZB:754 | UBQS_SaberBase.ParryGain; BlockFx; ModifyDamage |
| H15 | A trace along the blade that meets a wall or a flat: the burn sound, 5 tics apart; on a wall the scorch decal and an ember | ZB:997, ZB:1000, ZB:1003, ZB:1004, ZB:1005, ZB:1010, ZB:1011, DECALDEF:1 | UBQS_SaberBase.Burn |
| H16 | Contact at 3.5 units, not with both nearest points within 0.75 of the emitters; clash, crack, lock loop, starburst, double knock | ZB:1168, ZB:1169, ZB:1176, ZB:1208, ZB:1214, ZB:1215, ZB:1216, ZB:1219, ZS:1580 | UBQS_SaberBase.Clash |
| H16 | Held: the loop swells, a flicker and a buzz every other tic; the lock ends more than 4 tics after the last touch; only the main saber runs it | ZS:1585, ZS:1589, ZS:1594, ZB:1183, ZS:1049 | UBQS_SaberBase.Clash; DoEffect |
| H17 | Guarding for 2 tics after a touch; from within 100 degrees of the body's yaw and with either blade in the attack's path: damage 0 | ZB:1192, ZB:1027, ZB:654, ZB:659, ZB:669, ZB:671, ZB:672, ZB:674 | UBQS_SaberBase.Clash; Guarding; ModifyDamage |
| H18 | Fire held paints: every 3 tics the monster nearest the hand's line inside 14 degrees and 1536 units, in sight; a lock mark and a buzz; up to Lock On Targets | ZS:1814, ZS:382, ZS:444, ZS:452, ZS:453, ZS:460, ZS:469, ZS:474, ZS:475, ZS:476, ZS:419, CVARINFO:20, MENUDEF:189 | UBQS_SaberBase.A_UBHold; Paint; MostLocks |
| H18 | The mark's ring is shaded with the saber's blade colour | ZT:499 | UBQS_LockMark.Follow |
| H19 | Let go with marks: thrown when the peak is 1.0 m/s or more and within 60 degrees of the first live mark | ZS:369, ZS:377, ZS:628, ZS:629, FL:9, FL:10, FL:33 | UBQS_SaberBase.A_UBHold; MarkedRelease; UBQS_Fling.TowardMark |
| H19 | The marks become the route; each in turn; the first leg turns at most 9 degrees a tic; then home | ZS:1635, ZT:106, ZT:239, FL:11, FL:43 | UBQS_SaberBase.Throw; UBQS_Thrown.Launch; Tick; UBQS_Fling.Turn |
| H20 | Not thrown: the marks kept 35 tics, cleared after; a new press inside that keeps them | ZS:377, ZS:911, ZS:356 | UBQS_SaberBase.A_UBHold; DoEffect; A_UBHoldBegin |
| H21 | Nothing marked: thrown when the peak (the fastest 2-tic window of the last 7 samples) reaches Throw Speed and the motion is within dot 0.55 of where you look | ZS:378, ZS:641, ZS:648, ZS:579, ZS:606, ZS:612, CVARINFO:82, MENUDEF:209 | UBQS_SaberBase.A_UBHold; ThrowRelease; ThrowPeak |
| H21 | 60% the arm's motion, 40% the hand's aim; 14 + 30k units a tic and range 512 x (0.8 + 0.8k), k from 2.2 to 5.0 m/s | ZS:1659, ZS:1660, ZS:1661, ZS:1662, ZS:1663, FL:6 | UBQS_SaberBase.Throw |
| H22 | Slower, or not toward the view: nothing but the 35 tic keep | ZS:378, ZS:379 | UBQS_SaberBase.A_UBHold |
| H23 | The wrist's roll under 45 or over 135 degrees: end over end; else flat | ZS:1641 | UBQS_SaberBase.Throw |
| H24 | The second blade lit on every throw | ZS:1633 | UBQS_SaberBase.Throw |
| H24 | Cuts within the blade's length, 1.5 x Damage, each monster 10 tics apart; turns missiles in reach; scorches | ZT:408, ZT:415, ZT:419, ZT:422, ZT:440, ZT:444, ZT:384, ZT:390 | UBQS_Thrown.SpinCut; SpinDeflect; BurnAlong |
| H24 | A wall ends a free throw; on a route it goes through | ZT:226, ZT:242, ZT:245 | UBQS_Thrown.Tick |
| H25 | Home at 30 units a tic with no clipping; caught inside 26 units once 17 tics old; lit, the catch sound | ZT:267, ZT:271, ZT:266, ZS:1677, ZS:1682 | UBQS_Thrown.Tick; UBQS_SaberBase.Caught |
| H25 | The range run out, or 12 seconds out: home | ZT:228, ZT:221 | UBQS_Thrown.Tick |
| H26 | Fire (a fresh press) or alt fire with the saber out: Recall; it lifts 8 tics, then up to 34 units a tic | ZS:349, ZS:351, ZS:390, ZT:126, ZT:129, ZT:267, ZT:269 | UBQS_SaberBase.A_UBHoldBegin; A_UBAltFire; UBQS_Thrown.Recall; Tick |
| H27 | 140 tics homing: it falls, shuts off on the floor; walked over (within the body's radius + 24) it is caught | ZT:273, ZT:289, ZT:291, ZT:298 | UBQS_Thrown.Tick |
| H28 | Main alt fire with the Force on and Force Push on Alt on: one Push a press from the saber's hand along its aim | ZS:1821, ZS:397, ZS:404, ZS:411, ZS:412, CVARINFO:60, CVARINFO:85, MENUDEF:193 | UBQS_SaberBase.A_UBAltFire; ForcePush |
| H28 | 448 units, 40 degrees, thrust by 2400 / mass, 8 damage; missiles in the cone sent at the gazed monster (14 degrees) or along the push | ZF:421, ZF:423, ZF:439, ZF:444, ZF:445, ZF:446, ZF:448, ZF:489, ZF:490 | UBQS_Force.Push; PushMissiles |
| H29 | Push and Pull share one ready time, 1.5 s; before it, the off sound at 0.25 | ZF:415, ZF:416, ZF:552 | UBQS_Force.Push; Pull |
| H30 | The second saber's alt fire is left to the Force item; held, it reads the off hand's gesture | ZS:396, ZF:254, ZF:256, ZF:279 | UBQS_SaberBase.A_UBAltFire; UBQS_Force.DoEffect |
| H30 | Hand speed at Gesture Sharpness or more and within Gesture Straightness of the view: Push along thrust + view; one gesture a hold | ZF:344, ZF:351, ZF:367, ZF:371, ZF:277, CVARINFO:96, CVARINFO:97, MENUDEF:215, MENUDEF:217 | UBQS_Force.Gesture; DoEffect |
| H31 | Away from the view: Pull; 768 units, 30 degrees; monsters thrust toward you and lifted; pickups queued and flown in at 16 a tic, then touched; thrown sabers recalled | ZF:372, ZF:565, ZF:579, ZF:596, ZF:597, ZF:583, ZF:585, ZF:633, ZF:629, ZF:558 | UBQS_Force.Gesture; Pull; PulledTick |
| H32 | Still (under 1.5) for 8 tics: the monster within 12 degrees and 1024 units, not a boss, mass 600 or less, is gripped | ZF:377, ZF:380, ZF:381, ZF:690, ZF:691, ZF:698, ZF:699, ZF:1098 | UBQS_Force.Gesture; FindGrip; GripMass |
| H32 | No gravity, held at the hand's aim, 18 damage a second, the grip loop; the aim outline whenever a Force button exists for the off hand | ZF:717, ZF:759, ZF:764, ZF:779, ZF:786, ZF:727, ZF:652, ZF:665 | UBQS_Force.StartGrip; GripTick; AimTick |
| H33 | Button up: the grip ends; flung at 3.5 x the hand's velocity, 40 at most; stopped dead it takes 3 x its speed | ZF:748, ZF:815, ZF:818, ZF:819, ZF:833, ZF:835, ZF:838 | UBQS_Force.GripTick; EndGrip; SlamTick |
| H34 | The Force hand: fire and alt fire are both the Force's button | ZF:251, ZF:253 | UBQS_Force.DoEffect |
| H35 | The saber in the main hand and a Fist, a Melee glove, RSQ_Hands or a class named fist in the off hand: its alt fire is the Force's button | ZF:255, ZF:316, ZF:319, ZF:321, ZF:323 | UBQS_Force.DoEffect; FistOff |
| H37 | The second blade cuts, turns missiles, burns, and counts for the melee block and the bullet stop | ZB:101, ZS:1045, ZS:1048, ZB:640, ZB:899 | UBQS_SaberBase.CutAlong; DoEffect; BladeInPath; StopsHitscan |
| H38 | Jump held from the ground with a saber in either hand or the Force hand: +0.55 a tic while rising in the first 8 air tics; else the fall held at 5 a tic | ZF:848, ZF:851, ZF:853, ZF:878, ZF:879, ZF:883, ZF:888, ZF:889, ZF:217, CVARINFO:86, MENUDEF:195 | UBQS_Force.ForceJump; DoEffect |
| H39 | +user3 pressed with the saber in the main hand and Dual Sabers on: the second saber put away or brought out | Z:1231, Z:1234, Z:1239, Z:1061, Z:1069, Z:1070 | UBQS_Bridge.DualKey; SetDual |
| H39 | Put away: RSQ_Hands if that class exists, else the Force hand when allowed | Z:1072, Z:1077 | UBQS_Bridge.SetDual |
| H40 | A saber or the Force hand in the off hand, a non-melee main weapon with a Reload state: 45 degrees down inside 4 tics, ending 40 below level, re-armed above 15 below; its Reload state is set | Z:1887, Z:1888, Z:1870, Z:1876, Z:1834, Z:1835, Z:1836, Z:1837, Z:1894, Z:1899, Z:1901, Z:1904, Z:1912, Z:1913 | UBQS_OffFlick.WorldTick; IsGun; Reload |
| H41 | The menu row runs the alias, the alias sends ubqs_remote; with a saber held a remote is spawned 112 units ahead | MENUDEF:154, KEYCONF:6, Z:947, Z:961, Z:962, ZR:60 | UBQS_Bridge.NetworkProcess; UBQS_Remote.HoldsSaber |
| H41 | It keeps 56 to 300 units out; the charge sound and glow, then a bolt; a bolt does 2 to its trainee | ZR:319, ZR:354, ZR:341, ZR:377, ZR:368, ZR:472 | UBQS_Remote.Tick; Fire; UBQS_RemoteBolt.DoSpecialDamage |
| H42 | A turned bolt may hit the remote; a hit counts and kicks it away; 4 hits: down, 25 health, 105 tics, the next round | ZR:461, ZR:396, ZR:399, ZR:412, ZR:402, ZR:44, ZR:111, ZR:116, ZR:45, ZR:122, ZR:84 | UBQS_RemoteBolt.CanCollideWith; UBQS_Remote.DamageMobj; Down; Level |
| H43 | The 30 s clock out, or no saber for more than 10 tics: TRAINING OVER with rounds, streak, points | ZR:49, ZR:299, ZR:54, ZR:296, ZR:127 | UBQS_Remote.Tick; TrainingOver |
| H43 | The button again: your remote is destroyed, "Training remote dismissed" | Z:954, Z:957, Z:960 | UBQS_Bridge.NetworkProcess |
| H44 | No saber held: the message, no remote | Z:961 | UBQS_Bridge.NetworkProcess |
| H45 | Lightsaber, SWSP_Saber, DSweap (Sword Becomes Saber), Chainsaw with Xim's loaded: replaced when spawned, and swapped when carried | Z:860, Z:863, Z:866, Z:868, Z:870, Z:973, Z:974, Z:1280, Z:1284, Z:1290, CVARINFO:57, MENUDEF:171 | UBQS_Bridge.IsTheirs; CheckReplacement; WorldTick |
| H46 | No Rig service and Show Sabers on: each owned saber not in a hand is hung 0.21 m to its side, 0.84 m under the eyes; nothing here takes it | HIP:35, HIP:42, HIP:48, HIP:50, HIP:54, HIP:55, HIP:58, HIP:19, HIP:20, HIP:70, HIP:77, CVARINFO:52, MENUDEF:134 | UBQS_HipShow.WorldTick; Hang |
| H47 | Force Push on Alt off: main alt fire toggles the second blade, once a press | ZS:397, ZS:399 | UBQS_SaberBase.A_UBAltFire |
| H48 | The Force off: either saber's alt fire toggles its second blade; the Force item does nothing; no Force hand is given | ZS:396, ZS:397, ZS:399, ZF:217, ZF:411, Z:1336, MENUDEF:152 | UBQS_SaberBase.A_UBAltFire; UBQS_Force.DoEffect; Push; UBQS_Bridge.WorldTick |
| H49 | Turned Shots Go 0: no direction is picked, so the shooter; 2: the mirror off the blade | ZB:435, ZB:510, MENUDEF:183 | UBQS_SaberBase.BatBack |
| H50 | Hit Stop: the cut monster's freezetics; the menu's 3, 4, 6 | ZB:277, MENUDEF:83, MENUDEF:86, MENUDEF:88, CVARINFO:47, MENUDEF:185 | UBQS_SaberBase.CutLine |
| H51 | Parry Slow Motion: a parry sends rsm_pulse 500 35 | ZB:809, ZB:810, CVARINFO:49, MENUDEF:187 | UBQS_SaberBase.BlockFx |
| H52 | Dual Sabers off: no second saber is given or raised, the Force hand is; nothing takes a held second saber away | Z:1027, Z:1308, Z:1335, Z:1336, Z:1346, Z:1347, Z:1329 | UBQS_Bridge.DualMode; WorldTick |
| H53 | Start With Saber off: given only in place of another mod's saber | Z:1262, Z:1290, MENUDEF:130 | UBQS_Bridge.WorldTick |
| H54 | Sabers off: no handing out, no replacement, no bullet stop; the weapon's own code does not read it | Z:1257, Z:973, Z:983, ZS:935, MENUDEF:128 | UBQS_Bridge.WorldTick; CheckReplacement; WorldHitscanPreFired; UBQS_SaberBase.DoEffect |
| H55 | Force Jump off | ZF:848 | UBQS_Force.ForceJump |
| H56 | Force Only With Saber off: the Force hand is raised into an empty off hand whatever the main hand holds, when no second saber is due | Z:1117, Z:1336, Z:1350, Z:1353, Z:1360, MENUDEF:197 | UBQS_Bridge.ForceOnlyWithSaber; WorldTick |

## Works with

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| W1 | The Rig sends a saber put on an empty holster home, and its second saber holster sends ubqs_dual_in / ubqs_dual_out | TacticalRig/zscript/rsqtr/rig.zs:3356, TacticalRig/zscript/rsqtr/rig.zs:3368, TacticalRig/zscript/rsqtr/rig.zs:3391 | (the Rig's Press) |
| W1 | This mod acts on the two events; putting away needs a holster (the Rig's handler found, rsqtr_on not off) | Z:942, Z:944, Z:1049, Z:1036, Z:1037 | UBQS_Bridge.NetworkProcess; SetDual; HolsterThere |
| W1 | Second Saber Starts 0 with a holster: given put away; the mark is an inventory item, dropped only when there is no holster or no dual | Z:1316, Z:1317, ZR:516, Z:1329, CVARINFO:14, MENUDEF:167 | UBQS_Bridge.WorldTick; UBQS_DualAway |
| W1 | The Rig reads ubqs_show; this mod's hip draw stands down for the Rig's service | TacticalRig/zscript/rsqtr/rig.zs:3990, HIP:35, HIP:48 | (the Rig's DrawMarkers); UBQS_HipShow.WorldTick |
| W2 | The Wheel's own icon and home hand for the saber | Wheel/zscript/wheel/wr_cards.zs:1694, Wheel/zscript/wheel/wr_cards.zs:1709, Wheel/zscript/wheel/wr_ring_reach.zs:1718 | (the Wheel's ownBases, ownIcon, homeHandOf) |
| W2 | The icons this mod sets | ZS:106, ZF:1369 | UBQS_SaberBase Default; UBQS_ForceHand Default |
| W3 | Gun Bonsai VR's service by name, counted only when it answers "loaded" 1; levels and numbers asked by name | Z:1791, Z:1794, Z:1799, Z:1805 | UBQS_Upg.Svc; Lv; Num |
| W3 | Credit: a turned shot's master, the bolt's master, the thrown saber's tracer, the Force item's master | ZB:517, ZB:838, ZS:1623, ZF:906 | UBQS_SaberBase.BatBack; BlockFx; Throw; UBQS_Force.UpgRefresh |
| W3 | Force Sensitive; a power only once learned; 40% at level 1, +30% a level | ZF:226, ZF:414, ZF:1094, ZF:1090, ZF:920 | UBQS_Force.DoEffect; Push; Learned; FScale; UpgRefresh |
| W3 | Two Sabers; Double-Bladed (the second blade, its cut from 2); Deflector; Return to Sender and Guided Return; Battle Meditation and Strike True cap the rows | Z:1273, Z:1235, ZS:554, ZB:101, ZB:442, ZB:461, ZB:464, ZB:467, ZS:420, ZS:429 | UBQS_Bridge.WorldTick; DualKey; UBQS_SaberBase.ToggleBack; CutAlong; BatBack; MostLocks; HitStopTics |
| W3 | The greyed rows ask this mod's service "menu.locked" | MENUDEF:183, MENUDEF:185, MENUDEF:189, MENUDEF:193, MENUDEF:195, MENUDEF:201, Z:1575, Z:1580 | UBQS_SaberService.GetIntUI |
| W4 | The parry's pulse; the remote's 300 ms and 1500 ms pulses and its ubqs_remoteslowmo, which SlowMo reads | ZB:810, ZR:493, ZR:112, ZR:98, ZR:99, SlowMo/zscript/rsqsm/clock.zs:386, SlowMo/zscript/rsqsm/clock.zs:562 | UBQS_SaberBase.BlockFx; UBQS_RemoteBolt.CountDeflect; UBQS_Remote.Down; Slow; (SlowMo's NetworkProcess, ParryOrBlock) |
| W4 | Effects left in the world ask RSQSM_Service "scale" every tic | Z:626, Z:631, Z:703 | UBQS_Clock.W; UBQS_FX.Tick |
| W5 | Awards "Deflect" and "Remote Down" and touches go to RS_ScoreService | Z:182, Z:189, ZR:400, ZR:492, ZR:109, Z:1814, Z:1819 | UBQS_Data.Award; UBQS_Remote.DamageMobj; Down; UBQS_Upg.Touch |
| W5 | UBQS_RemoteOut carried while the remote is out; Score looks it up by name; Score names UBQS_Thrown | ZR:298, ZR:134, ZR:439, Score/zscript/rsscore/wrist.zs:57, Score/zscript/rsscore/melee.zs:134 | UBQS_Remote.Tick; OnDestroy; (Score's wrist, melee) |
| W5 | blocked, perfect, pulled, thrown.leg answered | Z:1595, Z:1596, Z:1597, Z:1598 | UBQS_SaberService.GetInt |
| W6 | The remote's messages offered to RSQVR_Service "toast" first; VisualRewards asks UBQS_SaberService; "gripped" answered | ZR:26, ZR:31, ZR:292, Z:960, VisualRewards/pk3/zscript/rsqthp/handler.zs:135, Z:1608 | UBQS_Remote.Toast; UBQS_SaberService.GetInt |
| W8 | Distance Grab asks saber.lit; the answer: 1 thrown or lit, 0 doused, -1 no saber | DistanceGrab/zscript/rsqdg/reach.zs:206, Z:1620, Z:1625, Z:1627, Z:1628 | (Distance Grab's reach); UBQS_SaberService.GetInt |
| W9 | Laser Sight skips a melee weapon or a CHEATNOTWEAPON hand; the saber is +MELEEWEAPON, the Force hand +CHEATNOTWEAPON | LaserSight/zscript/rsqls/sight.zs:519, ZS:96, ZF:1366 | (Laser Sight's sight); UBQS_SaberBase Default; UBQS_ForceHand Default |
| W10 | Slappers Only read by cvar name: nothing handed out | ZF:333, Z:1258 | UBQS_Force.SlappersOn; UBQS_Bridge.WorldTick |
| W10 | Melee's glove by class name: replaced by the Force hand, remembered, given back; kept in the off hand it is a fist for the Force | ZF:328, Z:1208, Z:1215, Z:1197, ZF:321, Melee/zscript/rsqml/core.zs:183 | UBQS_Force.MeleeGlove; UBQS_Bridge.ForceCombo; UBQS_Force.FistOff; (Melee's IsSlapperClass) |
| W11 | Gun Cards, ShieldSaw and Whip name the saber's classes | GunCards/zscript/rsqgc/items.zs:59, ShieldSaw/zscript/ssq/state.zs:311, ShieldSaw/zscript/ssq/state.zs:1414, Whip/zscript/rsqwp/swing.zs:154 | (their own code) |
| W12 | RSQ_Hands by class name: the put-away second saber's off hand; with it and a gun in the main hand the second saber is not raised | Z:1072, Z:1167, Z:1341, Z:1343, Z:1345, Z:1382, Z:1383 | UBQS_Bridge.SetDual; ForceHandIsEmpty; WorldTick |
| W12 | rsq_flick honoured by the flick reload | Z:1886, Z:1888 | UBQS_OffFlick.WorldTick |
| W13 | DSweap behind Sword Becomes Saber; BT_USER3 | Z:863, Z:866, Z:1231, CVARINFO:57 | UBQS_Bridge.IsTheirs; DualKey |
| W14 | Lightsaber, SWSP_Saber, Chainsaw when Xim's lump or pickup text is found | Z:860, Z:868, Z:870 | UBQS_Bridge.IsTheirs |
| W15 | The service's requests | Z:1562, Z:1575, Z:1595, Z:1596, Z:1597, Z:1598, Z:1608, Z:1620 | UBQS_SaberService.GetIntUI; GetInt |
| W15 | The network events acted on | Z:892, Z:908, Z:932, Z:942, Z:947 | UBQS_Bridge.NetworkProcess |

## Limits

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| L1 | KEYCONF has the slot line and one alias; the menu row runs the alias | KEYCONF:1, KEYCONF:6, MENUDEF:154 | KEYCONF; MENUDEF Command |
| L2 | The buttons read: fire and alt fire of the saber's hand, the Force's off-hand bits, jump, +user3; the two-hand flag | ZS:362, ZS:743, ZF:253, ZF:853, Z:1231, ZB:564 | A_UBHold; TickFireLatch; UBQS_Force.DoEffect; ForceJump; UBQS_Bridge.DualKey; GrippedInput |
| L3 | `doused` is written by Flick alone, called from the ubqs_ignite event alone; A_UBOn and Caught clear it; KEYCONF has no alias for it | ZS:706, Z:908, Z:927, ZS:326, ZS:1677, KEYCONF:6 | UBQS_SaberBase.Flick; UBQS_Bridge.NetworkProcess; A_UBOn; Caught |
| L4 | No twist toggles a second blade (TwistTick returns); a second blade: alt fire (Force Push on Alt off, or the Force off) and the throw | ZS:540, ZS:397, ZS:399, ZS:1639 | UBQS_SaberBase.TwistTick; UBQS_SaberBase AltFire; Throw |
| L5 | The off hand's alt fire returns before the toggle while the Force is on | ZS:396 | UBQS_SaberBase.A_UBAltFire |
| L6 | The throw is decided only when fire is up; the free throw's test against the view | ZS:369, ZS:648 | UBQS_SaberBase.A_UBHold; ThrowRelease |
| L7 | Not friendly monsters, not players outside deathmatch, not without sight | ZB:151, ZB:152, ZB:252 | UBQS_SaberBase.CutCandidate; CutLine |
| L8 | Every block is the attack's line against the blade's own segment, within Block Width | ZB:639, ZB:894, ZB:972, ZB:719 | UBQS_SaberBase.BladeInPath; StopsHitscan; ContactBlock; ModifyDamage |
| L9 | One gesture a hold: `fired` is cleared only when the button goes down again | ZF:277, ZF:279 | UBQS_Force.DoEffect |
| L10 | Grip: no boss, mass 600; Push and Pull skip a monster that cannot be thrust | ZF:698, ZF:699, ZF:1098, ZF:441, ZF:589 | UBQS_Force.FindGrip; GripMass; Push; Pull |
| L11 | Mass 0x7FFFFFFF: damage but no velocity (cut, Push, Pull) | ZB:285, ZF:445, ZF:597 | UBQS_SaberBase.CutLine; UBQS_Force.Push; Pull |
| L12 | The Force jump's own test for a saber or the Force hand | ZF:851 | UBQS_Force.ForceJump |
| L13 | Lock on and the gaze help take monsters only (players in deathmatch) | ZS:460, ZB:604 | UBQS_SaberBase.Paint; GazeTarget |
| L14 | The hip draw only shows; putting away without a holster is refused unless by the Dual button | HIP:58, Z:1049 | UBQS_HipShow.WorldTick; UBQS_Bridge.SetDual |
| L15 | The hand flag is put back to the class's every tic; a saber in the wrong slot is cleared or switched | ZS:862, ZS:863, Z:1302, Z:1306 | UBQS_SaberBase.DoEffect; UBQS_Bridge.WorldTick |
| L16 | Five sizes; the nearest is taken | Z:35, ZS:135, MENUDEF:60 | UBQS_Data.Size; UBQS_SaberBase.ResolveSizeIdx |
| L17 | The world saber: its setting (no row), or the off hand under the two-hand flag | CVARINFO:68, ZS:1308, ZS:1309 | UBQS_SaberBase.WorldUp |
| L18 | Under the two-hand flag the off saber's fire is read here, only with a saber in the main hand | ZB:562, ZB:563, ZB:564 | UBQS_SaberBase.GrippedInput |
