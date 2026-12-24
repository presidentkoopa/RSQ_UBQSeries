# `companion-moves-2` (work order H8), 2026-12-24. NOT COMPILED, NOT RUN. More moves in any fight: `zscript/rsqco/moves2.zs`

TO TRY (`rsqco_debug 1`; every one of these says a line): a pinky and then a few imps on him, His Shield Bash off for the kicks to come every time.
- `MOVE combo blow 1, 2, 3`, `MOVE round`, `MOVE sidek`, then his old boot. The three blows land with the fist, THE GUN, the fist.
- `BLOCK blockhi DoomImp`, `BLOCK blocklo Demon`: is his arm up as the claw falls? A baron: half comes through. With RSQ ShieldSaw the shield is on that arm.
- `MOVE behind him`: a monster at his back gets a side kick over his shoulder, by the nearer side.
- `KNOCKED by`: a hit of 20 and over: he is turned by it and goes back a few steps the way it was going.
- All with `rsqco_mocap 0`: only his old blows, no script error.
Scenes 4 and 10 (butt, jab and boot) turn `rsqco_moves2` off for themselves (tools/testroom/console.txt).
LEAST SURE OF: how the gun looks in the middle blow of the run (body.zs Stroke: worked out, never drawn); the end of the roundhouse, where the filmed man is turned 114
degrees and he has to swing back; ClawIn on monsters of other packs whose claw is not the last state (his arm is then late, and the blow lands);
that he turns the short way into the kick behind him; whether one claw in three stopped is too many. The cacodemon's bite and the lost soul are not seen coming.

# OWED, 2026-12-24 11:00: LAUNCHES FOR `companion-hunt`, WHICH HOLDS EVERYTHING NOT YET ON `main`. WAITS FOR HIS WORD

On it: `companion-mark-blast` (his green mark, his revive blast, RSQ Score's `revivefire.friend`), `companion-less` (shield and grenades only; any pack's own missile is
taken for an explosive), `companion-guns` (three guns, Use This), `companion-hunt` (hunted, against, break up, team up). NONE OF IT COMPILED.
`room.sh <name> short`: 80, 78, 79, 81, 82, 73, 74, 59. The old scenes of his whip, saber, saw, hook kick, uppercut and gadgets need `rsqco_toys 1` first, and those that
expect "every gun you carry" need `rsqco_guns 2`.
NOT IN IT: a hunt on a real map; Against across a change of map; a saved game in a hunt.

# TWO LAUNCHES, 2026-12-24 09:26 to 09:31 (his word: "yes'"). BOTH USED. ALL OF IT IS ON `main` AND IN `pk3/`. NOTHING IS OWED

1. room28: no crash. Both of you DOWN: he fires over you, five shots, both up. He still slid 39 units and knelt at your side, 71 degrees off.
2. room29 (he brakes at 0.12 of what is left, worked out first with his own spring in a model that gave room28's slide): PASS 72, 73, 74, 59. He kneels 0 degrees
   off your face, seen in the pictures, 16 tics after you went DOWN; up 36 tics later.
NOT TRIED: missiles in a duel; DOWN with Champions or LegenDoom; a saved game mid-duel. TO FEEL: is the rescue too easy (DOWN lasts about 1.5 s, always the top tier).

# ONE LAUNCH, 2026-12-24 09:22 (his word: "yes"). USED

room27: THE ENGINE CRASHED on the tic he set off to you: `bool HelpFront(out Vector3 spot)`. An `out Vector3` compiles and crashes this engine; RSQ Gore, RSQ
ShieldSaw and both weapon sets say so in their sources, and it was not looked up. Changed to two calls, and `tools/nameclash.py` now finds it and `room.sh` will not
launch with one. So the two faults of room26 are STILL not checked.

# TWO LAUNCHES, 2026-12-24 09:13 to 09:18 (his word: "yup"). BOTH USED

1. room25: it compiles, no script error. RIP VAN TEAR is on his screen. The test's own script left the screen open, a menu stops the game: nothing else played.
2. room26: no script error. PASS: 72 he gets you up (on you 13 tics after you went DOWN, up 36 after that); 74 he wins with real damage (288 tics, 8 s, after it
   began, with a pistol, you standing still), DOWN with no kill owed, he gets you up; 75 you win, Use gets him up; 76 no real damage; 77 a monster ends it; the Wheel's
   ring opens with all seven orders. Half damage is right (40 lands as 20).
   FAULTS, BOTH CHANGED SINCE, NOT RUN: with both of you DOWN he never fired (243 shots held: you were in his line), so you died;
   and he slid 75 units past you and knelt behind you, out of your sight (the pictures showed it, the log did not).
   NOT SEEN in any picture: the DEATH IN panel, his kneel, the 1 v 1 card close up. NOT IN IT: missiles in a duel; Champions or LegenDoom; a saved game mid-duel.

# THE LAST TWO LAUNCHES, 2026-12-24 08:24 to 08:38 (his word: "yes", to two). BOTH USED. ALL OF IT IS ON `main` AND IN `pk3/`

1. FULL RUN: no script error, 31 of 31 judged scenes reached pass, none fails; the machine ran out of memory at scene 20, before 56, 59, 60 and the change of map.
   The player's gun gained nothing from him, grenade included. The counter found one stray left: his thrown saw (12 hits). Fixed.
2. short: 56, 59, 60, the change of map pass; the saw thrown four times, NO STRAY HIT AT ALL. The six packs in `pk3/` are file for file what this launch loaded.
THE MEMORY: flat at 3.7 GB through 13,000 tics of ordinary scenes (most of it the software renderer's textures; a real card holds those). It grows only
while hundreds of fragments and bomblets are in the air: 1.2 GB in 420 tics WITHOUT acid, 0.8 GB in 300 with it, so the acid fix is not the cause.
What holds it is not known (the rig's renderer or Gun Bonsai's fragments). To watch in long play with Fragmentation Shots at a high level.

# THREE MORE LAUNCHES, 2026-12-24 08:03 to 08:20 (his word: "three."). ALL USED

1. FULL RUN with that day's main merged: no script error, the map change fine, all 58 scene starts. THE LEFT HAND WORKS with the real
   Vanilla Doom VR: "stay" taken, his shoulder held. Two scenes read FAIL and neither is a fault: 39 (the pinky wandered off, two
   blows landed; the bash is the third) and 16 (he turned the rocket with his shield; he may do that or dive, whichever comes first).
   IT ALSO SHOWED: the player's lightsaber gained eleven levels while only he fired.
2. short: shots and chains fixed, still leaking.
3. short: THE LEAK IS ACID (an old fault of Gun Bonsai's own: acid went on with a count of 0, a credit of 0 is not written, so it
   paid the gun in the main hand, the player's off-hand gun's acid too). Fixed: in 780 tics with all sixteen chain upgrades forced on,
   the only stray was HIS THROWN GRENADE (6 hits). THEN THE ENGINE WAS KILLED at 6.2 GB of memory (tic about 1009): NOT EXPLAINED.
   Launch 2 played the same scene to its end. The scene has up to 1,000 of his missiles in the air and is far past real play.

CODED SINCE, NOT COMPILED: his grenade pays the gun in his hands.
**OWED: one full launch**, which now counts every stray hit in every scene and writes the engine's memory once a second
(`logs/<name>.mem`). Clean, and memory flat: merge `companion-check-2` to `main` and build the packs. NOT BEFORE.

# THE TEN LAUNCHES OF 2026-12-24, 07:14 to 08:00 (his word: "lets go, up to 10 runs again. once we have what we need confiromed we pickup.")

ALL TEN ARE USED. Seven ran clean, three stopped at start-up on a script error of this lane's (2: the test's own; 6: the
Gadgets change; 10: the empty-hand rule). Logs `room7` to `room16`. THIS TIME THE FRAMES WERE LOOKED AT, a sheet a scene (launch 1: all but scenes 21 to 24 and 56; launch 8: the nine that had changed) (`sheets.py`).

| # | What | Result |
|---|---|---|
| 1 | Full run, the room lit | Clean by the log. THE PICTURES showed four faults the log had passed (below) |
| 2 | short | Stopped: a typo in the test |
| 3 | short | The four fixes seen working |
| 4 | Full run | Clean, the fixes in |
| 5 | short | Six new items: four work, two were the test's own setting |
| 6 | short | Stopped: `friend.set` in RSQ Gadgets did not compile (launch 5 had loaded main's Gadgets) |
| 7 | short | Decoy seen; his bar goes when he is whole; the mine and the shoulder did not work |
| 8 | FULL RUN, everything | CLEAN. 33 of 33 judged scenes pass, the change of map too |
| 9 | short | The shoulder with RSQ Saber's empty hand: works. With Vanilla Doom VR's own empty hand: NOT |
| 10 | short | Stopped: the fix for that used a function ZScript has not got |

FAULTS FOUND AND FIXED, each seen fixed: HE Shots blew up at HIS feet; what his upgrades set off paid the PLAYER's gun; a level
of his flashed the player's whole view white; his health bar was made and never seen (then: never went away). The mine only
came when he backed off, which with a pistol he never does.
**FOUND, FIXED, NOT YET RUN: THE LEFT HAND'S SIGNS (stay, come, go) DID NOTHING with the real Vanilla Doom VR.** Its empty hand is
a weapon called `VDVR_FreeHand` and hands.zs did not know it. On `main` this fault is still there. Same for his shoulder.
NOT SHOWN: the two-fist pose sign (headset), anything heard, anything felt, chain lightning / acid spray / conflagration / putrefaction paying his gun.

**ONE LAUNCH IS OWED** before `companion-check-2` goes to `main`: `room.sh <name>` (the full run). It compiles the last fix and
today's main (another lane's Gun Bonsai fixes, merged 08:00), and starts with the left hand's sign and his shoulder.

# READY TO RUN: `companion-check-2` (merged 19:25; NOT COMPILED, NOT RUN; waits for his word)

The nine branches of the table below are merged into ONE branch, `companion-check-2`, so the check is ONE launch.
- Merged by git, one at a time. By hand: `shield.zs`'s header (two branches reworded one line); `CREDITS.txt` (one line naming all four new clips); `RQCMOVES.txt` rebuilt with the tool (1826 lines; the first 1442 are `main`'s byte for byte); `language.rstips` rebuilt (103 rows, check OK).
- The three merge notes are applied: `bat.zs` and `bash.zs` ask `SawAway()` (a thrown disc is not on his arm); `bash.zs` stands down for what his uppercut has in the air, and when both are due at a light monster the uppercut goes first.
- `tools/nameclash.py`: no member twice. A scan for calls to functions that are not there and for fields declared twice: none. That is all a compile would have been asked first; the engine has not seen any of it.
- The scenes are `Companion/tools/checktest3` on that branch (test only): scenes 30 to 42, one per row below that a rig can show.

THE ONE LAUNCH, when he says: the pack built from `companion-check-2`, **RSQ Melee AND RSQ Gun Bonsai VR ALSO BUILT FROM THAT BRANCH (and Gun Bonsai VR loaded: scene 43)** (since 12-24 it carries one change to RSQ Melee: the service request `launch.mark`; the `pk3/RSQ_Melee.pk3` on `main` does not have it), `tools/checktest`, `tools/checktest3` (NOT `checktest2`), the light gun pack, RSQ Melee, Saber, Whip, SlowMo, Grapple, Grenade, ShieldSaw. No RSQ Controls, no Corruption Cards. MAP01, about 125 s of game. The console script:

```
wait 60; god; rsqco_debug 1; rsqco_credit 0; qz_state;
rsqco_ck 30; wait 150; rsqco_ck 31; wait 250; rsqco_ck 32; wait 250; rsqco_ck 33; wait 90;
rsqco_ck 34; wait 420; rsqco_ck 35; wait 300; rsqco_ck 36; wait 800;
give UBQS_Saber; wait 5; use UBQS_Saber; wait 50;
rsqco_shield 0; rsqco_ck 37; wait 400; rsqco_shield 1; rsqco_ck 38; wait 400;
rsqco_ck 39; wait 350; rsqco_blade 0; rsqco_ck 40; wait 350; rsqco_blade 1;
bonsai_damage_to_xp_factor 50; bonsai_upgrade_choices_per_gun_level 1; rsqco_ck 43; wait 600; bonsai_damage_to_xp_factor 1; bonsai_upgrade_choices_per_gun_level 4;
rsqco_ck 41; wait 20;
qz_lhand "-0.15 1.85 -0.30 30 0 0"; qz_rhand "0.15 1.85 -0.30 30 0 0"; qz_lgrip 1; qz_rgrip 1; wait 20; qz_lgrip 0; qz_rgrip 0; wait 70;
qz_lgrip 1; qz_rgrip 1; wait 20; qz_lgrip 0; qz_rgrip 0; wait 70;
qz_lgrip 1; qz_rgrip 1; wait 20; qz_lgrip 0; qz_rgrip 0; wait 70;
qz_lgrip 1; qz_rgrip 1; wait 20; qz_lgrip 0; qz_rgrip 0; wait 40;
qz_rhand "0.25 1.3 -0.3 30 0 0"; rsqco_ck 42; wait 20;
qz_lhand "-0.2 1.35 -0.75 30 0 0"; qz_lgrip 1; wait 140; qz_lgrip 0; qz_lhand "-0.25 1.3 -0.3 30 0 0"; wait 40;
rsqco_ck 0; qz_state; quit
```

(From scene 37 the player holds an RSQ Saber: since 12-24 his blade only comes out while yours is. If `use UBQS_Saber` does not put it in the hand, scenes 37 to 39 show butt and fist and no bat: that is the rule working, not a fault.)
What each scene must show is in the rows below (scene 30 trust, 31 and 32 trust at 0 and at 100, 33 the pulse, 34 hook and kick, 35 uppercut, 36 saw throw, 37 and 38 the blade's bat alone and after the shield, 39 and 40 the shield bash with and without his blade, 41 the pose, 42 the fist bump's offer). First thing to read in the log: that the pack started at all. A compile error names its file and line: fix, and that is the launch spent.
WHAT THIS LAUNCH CANNOT SHOW: the fist bump met (nobody can put a fist on his blind: LEFT HANGING is the right line here), the controller knocks felt, a real change of map with trust carried, a saved game, and anything of feel. Those are the headset's.

# WAITING TO BE RUN (code only since the checks; no rig run without his word)
| Branch | What it is | What to check |
|---|---|---|
| `companion-fist-bump` | E1. In the headset, nothing to fight: a fist (grip shut) held out at him from within 96 units for 8 tics; he turns and holds his left fist out (a new captured move `offer`, CMU 79_06 "hand shake", mirrored); your fist within 10 units of his is the bump (Doom's `misc/chat2`, a count). A fist held out at him is no longer read as "go there". `RQCMOVES.txt` grew by the one clip. Setting `rsqco_bump`, menu row Fist Bump | 1. The pack starts; `tools/nameclash.py` first. 2. On the rig: the left controller as a fist held out at him (`qz_lgrip 1`, the hand 0.5 m ahead): does he turn and hold his fist out; a strip. 3. The hand moved onto his: BUMP met, the knock starts, his arm comes back. 4. Left hanging: his arm comes back by itself at the clip's tic 89. 5. GO THERE still works when the arm is out at a far wall. 6. THE HEADSET: is 10 units a fair touch, does the handshake's arm read as an offered fist |
| `companion-pose` | D4. In the headset: BOTH fists up over your eyes, held a third of a second: he plays a new captured move `flex` (CMU 79_94 "flexing") up to a pose and HOLDS it (10 s at most); asked again, the next of three; a fourth time lets him go. Dropped for a monster, a hit, or you 200 units off. His gun is not drawn while he poses (both arms are in it). No menu row and no order item (the series has no picture for one). `RQCMOVES.txt` grew by the one clip | 1. The pack starts; `tools/nameclash.py` first. 2. On the rig: both controllers as fists over the eyes (`qz_lhand "-0.15 1.85 -0.30 30 0 0"`, the right the same mirrored, both grips 1) for 15 tics: the log line POSE 1 asked; a strip of each of the three poses held; the fourth ask lets him go. 3. One fist up is still STAY. 4. A pinky put in mid-pose: POSE over: a monster, and his gun is back. 5. BOTH this branch and `companion-fist-bump` change `hands.zs`, `clips.txt`, `RQCMOVES.txt` and one line of `CREDITS.txt`: merge by hand and rebuild the table with the tool. 6. THE HEADSET: is the sign easy to make with a gun in one hand; do the poses read |
| `companion-trust` (has `companion-fist-bump` merged in) | D3. One unseen number 0 to 100, 50 at the start (at 50 he is the marine already run). Up: you reach him while down (+8), you kill what put him down (+4), a fist bump met (+2, three count a map). Down: he was down and nobody came in time (-6; this lane's addition). It changes three things in `FightMove`: how far from you he fights (256 .. 320 .. 384), how near the monster (his gun's distance times 1.2 .. 1 .. 0.8), how often he backs off (0.15 .. 0.1 .. 0.05). Kept in him and, between maps, in `RSQCO_TrustKept` in your pockets (no picture, not on the bar or the Wheel). "Handing him ammo" is NOT in: no such act exists | 1. The pack starts; `tools/nameclash.py` first. 2. With Console Log on: the line TRUST 50 at the start of the map. 3. He is put down by a test pinky and the player uses him: TRUST 58; the pinky killed by the player while he is down: TRUST +4 (does the engine name the player as its killer through the real weapon pack's shots?). 4. Left down to the end of the clock: TRUST -6. 5. A real change of map (not the console's `map`, which starts a new game): the number comes with you. 6. A saved game loaded: the number is as saved. 7. The same fight at trust 0, 50 and 100 (set by a test pack): his distance from the player and from the monster measured, against the three ranges. AT 384 HE IS PAST A STRAIGHT WALK'S REACH (DIRECT 320): watch that he comes back to you by his trail. 8. `RSQCO_TrustKept` is not on the Wheel's ITEMS ring. 9. THE HEADSET: can he feel the difference at all; is it too little or too much |
| `companion-pulse` | E2. When he goes down both controllers knock three times, 8 tics apart: a 0.1 unit line attack by the player with `LAF_NOINTERACT` (the engine buzzes the firing hand off the damage number: p_map.cpp 4757 to 4768; RSQ Distance Grab's way). "Or calls a target" is not in: he calls none yet | 1. The pack starts. 2. On the rig only this can be seen: three PULSE lines 8 tics apart after a DOWN line, no puff in a picture, no monster hurt or woken by it, the player's gun and ammo untouched. 3. `MENUDEF.txt`, `CVARINFO.txt`, `zscript.txt` and `language.rstips` are changed on several of these branches: merge by hand and rebuild the tips with the tool. 4. THE HEADSET ONLY: are the knocks felt; are three too many; do they get lost under your own gun's buzz; with Distance Grab's rumble running they are dropped |
| `companion-hook-kick` | F1, the rest. With RSQ Grapple loaded: at most every 10 s he throws his claw at the monster he is fighting (his own foe, on a floor, 200 to 600 from him, within 400 of you; never a boss, a guarded miniboss, a monster you hurt lately, or one across your line of fire), is pulled to it at RSQ Grapple's own speed, and arriving is the kick: 30 damage, knocked back, Pain held 15 tics, RSQ Melee's stars and gold cross, RSQ Grapple's five sounds. Then he kicks off it (8 a tic away, his own jump up). No KICK! word, no slow motion, no score: those are yours. His filmed boot is started at the bite, paced to land on arrival | 1. The pack starts; `tools/nameclash.py` first. 2. With Grapple and Melee loaded, a test pinky 400 off, not hurt by the player: the lines HOOKKICK thrown, bit, and health 60 -> 30; a strip of the claw, the chain, him in the air with his boot out, the gold cross. 3. The kick-off: he lands and is shooting again; he is not stopped dead in the air (the dodge's 12 tics are borrowed: marine.zs Think). 4. A pinky the player has hurt: never hooked. A baron (boss flag): never. A pinky across the player's aim: never. 5. A wall between: HOOKKICK over, no kick, and he falls slowed. 6. The monster on a ledge 96 up: where does he land, and does he get back to you. 7. His hook after you still works, and the two never run at once. 8. Without RSQ Grapple: nothing, and no error. 9. THE HEADSET: is it too often; does it read as a kick; is he in your way |
| `companion-uppercut` | F5. With RSQ Melee loaded: every 6 s at most, a light monster at arm's reach (Mass 180 or under, on the floor, not a boss, in YOUR sight within 768) is hit upward with RSQ Melee's own lift (9 a tic up, 5 back, by its weight), held in Pain for the flight, and he does not shoot, cut or hit it while it is up. Doom's punch, never the last point. A new captured move `upper` (CMU 15_13 "boxing", a left uppercut); `RQCMOVES.txt` grew by the one clip. NOT DONE: RSQ Score's Air Combo does not pay for his launch (only RSQ Melee can write who launched it) | 1. The pack starts; `tools/nameclash.py` first. 2. With RSQ Melee loaded, a test imp at arm's reach and the player 300 off with sight: the line UPPERCUT ... yours; the imp's height tic by tic (about 40 units up, about 18 tics); no shot, jab, cut or crack of his until it is down. 3. A strip of the move close up: does it read as an uppercut (in the stick sheet it was small). 4. A pinky (Mass 400): never; a baron: never; the player out of sight: never. 5. A second monster on him while the first is up: he fights the second. 6. An imp on 1 health: no damage, still lifted. 7. Without RSQ Melee: nothing, and no error. 8. This branch, `companion-pose` and `companion-fist-bump` each add a clip: `clips.txt`, `RQCMOVES.txt` and `CREDITS.txt` are merged by hand and the table rebuilt with the tool. 9. THE HEADSET: is half a second in the air enough to take the shot; is it too often |
| `companion-saw-throw` | F2, the rest. With RSQ ShieldSaw loaded: every 8 s at most he throws its disc at the monster he is fighting (160 to 640 off; never your monster, never across your line of fire) with his filmed throw. His disc is an actor of his own (`RSQCO_Saw`) wearing `SSQ_Disc`'s look; it does what yours does, by RSQ ShieldSaw's settings read by name: a small monster cut in two, a middle one stuck in and ground 21 tics, a big one or a boss glanced at 40%; then straight home to his hand. While it is out his shield cannot block | 1. The pack starts; `tools/nameclash.py` first (it caught a field and a function of one name here before the commit). 2. With ShieldSaw loaded and a test imp 300 off: the lines SAW thrown, SAW cut it in two, SAW back in his hand. 3. A pinky (spawn health 150; with Brutal Doom Monsters on, the default, 250 and under is cut in two): which line. A baron: SAW glanced off, and it never dies of it. 4. A strip of the disc in the air: IS IT THERE (the look is borrowed with `A_ChangeModel('SSQ_Disc')`), does it spin, HOW DOES IT LIE (flat is a guess). 5. A pinky the player has hurt: never thrown at. The player stood between: never thrown. 6. A fireball at him while the disc is out: not turned by the shield; after the catch, turned again. 7. A wall between after the throw: it comes home. 8. Sounds started: `ssq/throw, hit, grind, bounce, catch`. 9. Without RSQ ShieldSaw: nothing, and no error. 10. THE HEADSET: does it read; is it in your way |
| `companion-blade-bat` | F4. With RSQ Saber loaded: a monster's shot coming at him that is not a rocket (Damage under 20) is batted: his blade lights, he swings the filmed slash paced to the shot, and the shot is turned back at its shooter at its own speed, the player's from then on. With RSQ ShieldSaw loaded too the shield turns a shot when it is free and the blade takes the one it cannot. His dive stands down for a shot his blade can take; a rocket is still his dive's | 1. The pack starts; `tools/nameclash.py` first. 2. With Saber loaded and no ShieldSaw, a test imp 400 off firing at him: the lines BAT swings, BAT turned a DoomImpBall back at DoomImp; the imp hurt by its own ball; no MOVE dodge line for that ball. 3. A strip of the swing close up: is the blade across his front when the ball arrives (the pace runs from 1.4 to 4.6 times the film: does the fastest look right). 4. A rocket (a test cyberdemon or `summon Rocket` aimed at him): he dives, with SlowMo's line as before; never a BAT. 5. With ShieldSaw loaded too, a mancubus's pair: SHIELD turned the first, BAT the second. 6. A shot from behind him: neither. 7. A hit on him mid-swing: BAT lost, and no error. 8. Sounds started: `ubqs/on, swing, deflect, off`. 9. AT THE MERGE with `companion-saw-throw`: `BatShieldHas` must also ask `SawAway()` (the disc that is out cannot block). 10. Without RSQ Saber: nothing, and no error. 11. THE HEADSET: does it read as a bat; does he still dive enough |
| `companion-shield-bash` | F2, the bash. With RSQ ShieldSaw loaded: every third blow at a monster that has reached him is a shove with his shield (in place of his boot; with RSQ Saber loaded too, in place of the blade's downward cut: this lane's call). RSQ ShieldSaw's own bash numbers, its `SSQ_BashHit` burst and `ssq/bash`; how hard comes from the filmed wrist's speed (about 124 units a second: a blow of 28, a throw back of 8.4 for Mass 100). A new captured move `shove` (CMU 79_30 "pushing a swing"); `RQCMOVES.txt` grew by the one clip | 1. The pack starts; `tools/nameclash.py` first. 2. With ShieldSaw and Saber loaded, a test pinky on him: the lines BLADE slash, BLADE slash, BASH ... (in place of his downward cut); the pinky's place before and after the bash. 3. Without Saber: butt or jab, butt or jab, BASH ... (in place of his boot). 4. A strip of the shove close up: is the shield on his arm for it, does it face the monster, does the arm read as a shove (the stick sheet's top row was partly out of the picture). 5. The burst `SSQ_BashHit` seen on the monster. 6. A baron: bashed, never its last point. 7. With His Shield Bash off: the boot and the downward cut are back. 8. AT THE MERGE with `companion-saw-throw`: `BashOn` must also ask `!SawAway()` (the disc that is out is not on his arm). This branch, `companion-pose`, `companion-fist-bump` and `companion-uppercut` each add a clip: merge `clips.txt`, `CREDITS.txt` by hand and rebuild `RQCMOVES.txt` with the tool. 9. Without RSQ ShieldSaw: nothing, and no error. 10. THE HEADSET: does it read; is the throw back too much |
| `companion-attachments` (12-24) | A6. Every attachment the player carries is on the marine's gun too: on the first free mount of the gun in his hands that it fits, its own piece drawn there (riding a slide, a magazine, hinged barrels), and counted: spread, kick and hurt times the gun's, more rounds, the muzzle further out, and quiet (at 0.85 his shot wakes nothing and his gun's sound is that much quieter). Words as Forge2's page defines them | NEEDS THE REAL 418 MB WEAPON PACK (the light copy on the rig has only his gun pieces: are the attachment pieces `VDVR_Co...` in it?). 1. The pack starts. 2. `give VDVR_Suppressor; give VDVR_Holo; give VDVR_Foregrip`, his gun set with `rsqco_gun`: the line ATTACHMENTS on his ...: ... with the numbers; a close strip of his gun: are the three pieces THERE, on the right places, the right way round (the left-right axis of a mount is worked out as up cross forward: look at a side mount). 3. He fires: the flash is at the end of the suppressor; a test monster 600 off with its back turned is NOT woken; without the suppressor it is. 4. The super shotgun reloading with a piece on its barrels: the piece drops with them. 5. `take` the item: the piece is gone within a second. 6. With no lump (stock Doom II): nothing, no error. 7. THE HEADSET: do the pieces sit right at his scale |
| `companion-levels` (12-24) | A7. With RSQ Gun Bonsai VR: each gun of the marine's has a record of its own in the PLAYER's Gun Bonsai. What he hits pays his gun (before: one of the player's). A level of his waits for the player ("The marine's Shotgun"); the info key opens his cards after both hands'. Only upgrades that act when a hit lands are offered. THIS CHANGES RSQ Gun Bonsai VR's core (`WeaponInfo.zsc`, `PerPlayerStats.zsc`, `EventHandler.zsc`, two menus, its service) | BUILD RSQ Gun Bonsai VR FROM THE BRANCH. 1. Both packs start: Gun Bonsai VR's core was changed and has never been compiled. 2. Scene 43 (the console sets `bonsai_damage_to_xp_factor 50` and `bonsai_upgrade_choices_per_gun_level 1` for it): the lines LEVELS his ... is level 1, 2 ...; Gun Bonsai's own message with "The marine's" in it; the PLAYER's gun in hand gains no XP from his shots (ask `RSQGB_Service` level before and after, or read the gauge in a frame). 3. With choices at 4: "level up ready" for his gun, then `netevent bonsai-show-info`: the card screen opens titled with his gun (a frame), and offers only the allowed upgrades. 4. An upgrade picked (HE rounds): his next hits explode. 5. HIS HIDDEN WEAPON OBJECTS: no gun seen lying or floating where he first fired (a weapon pack may draw a pickup as a separate actor); no Gun Cards card, no glow, not pulled by Distance Grab, not counted as an item; gone when he is. 6. A real change of map: his gun keeps its level. A saved game loaded: the same. 7. The player's own guns level as before (a regression look: his two gauges, a level-up of his own). 8. With His Kills Are Yours off: nothing of his is paid. 9. Without Gun Bonsai VR: nothing, no error **SECOND PASS 03:09, to see:** with His Kills Are Yours OFF his gun still gains XP and the player's guns gain none; he carries `RSQGB_FriendProxy` (he is no player: does the give work); a rocket of his with Bouncy / Homing / Piercing on its gun bounces, homes, rips; with Rapid Fire 2 on his chaingun his shots come twice as often (count them over 10 s); whose XP a blast from HE Shots on his gun is; His Levels Count For You on: the player's level moves when his gun levels; the HUD and RSQ Wheel still read `RSQGB_Service` (its first lines were changed). **03:24, to see:** with RSQ Melee's Slappers on and Glow In The Dark at item level 3, his gun still levels and no light stands where he first fired; no script error when a map ends. **03:32:** the objects are parked on list 20 now (not owned): the same two things to see, and that Gun Bonsai still reads the gun's name and ammo type from an object that never had a tic. **03:37:** with RSQ Visual Rewards loaded, "LV 1" stands over him once his guns have gained 3 levels (does the Word Font have digits), LEVEL UP! and the ring show over him at a gun's level; His Level Over Him off: neither. |
| `companion-hp-bar` (12-24) | His health bar: RSQ Visual Rewards' own monster bar over him, through a new request "bar" in `RSQVR_Service`. THIS CHANGES RSQ Visual Rewards (`rsqvr/service.zs`, `rsqthp/handler.zs`) | BUILD RSQ Visual Rewards FROM THE BRANCH. 1. It starts (its bar code was changed, never compiled). 2. Monsters' bars are as before. 3. Hurt him or aim at him: a bar over him with the heart; it falls as he is hurt and reads near empty while he is down (health 1). 4. A barrel and a lamp get no bar. 5. His Health Bar off, next map: no bar. |
| `companion-wheel` (12-24) | RSQ Wheel's data sheet turns the ring: the main hand's trigger on it shows only the marine's orders, the off hand's only the gadgets. THIS CHANGES RSQ Wheel (`wr_q_items.zs`, `wr_ring_open.zs`, `wr_ring_reach.zs`: navigate's tail was moved into `ringTurned`) | BUILD RSQ Wheel FROM THE BRANCH. 1. It starts. 2. The ring, a slot, ITEMS, BACK and MORE work as before (navigate was refactored). 3. Point at the sheet, main trigger: BACK and his six orders; take one: he obeys. Again on the sheet: the first ring. 4. Off trigger with a gadget carried: BACK and the gadgets. With none: the dull sound, the ring stays. 5. Sheet Rings off: the sheet takes the trigger and does nothing, as before. |
| `companion-series-art` (12-24) | The four order pictures and his three sounds are the series' own now (Visual Rewards' markers, Score's dash, Melee's thuds) | 1. The pack starts (three .wav are gone; SNDINFO names two .ogg). 2. The order items show their pictures on the inventory bar and the Wheel. 3. HIS EARS: his boots are Melee's thud at pitch 1.6 walking and 1.45 running, volume 0.28 and 0.5; his landing the thud as it is. Too heavy, too high, or right? |

# THE CHECK OF 2026-12-23 (16:34 to 17:10): what was run, what was seen, what was not

His word, 16:34: "Begin. Get our boi where he needs to be. Prove it all. As few launches as possible. Godmode. Spawn in
what you need." All 18 feature branches were merged by hand into `companion-check`, run on the rig, fixed, and merged to
`main`. `pk3/RSQ_Companion.pk3` is built from this state.

**FIVE LAUNCHES in the first check** (three more in the second, below). 1: did not start (one script error). 2: the pack alone, 8 staged scenes, clean. 3: the real weapon pack
and 8 series mods, 17 scenes, clean. 4: a lighter load for pictures, 14 scenes with the fixes, clean. 5: the built pack, the
real weapon pack and 8 mods, the player walked through MAP01 with its own monsters for 96 s, nothing staged, clean.
The staged scenes are `tools/checktest` and `tools/checktest2` (test only: god mode, pinkies put where needed, other mods'
records set as your hands would set them). The pictures: `renders/check/`. The rig has no sound: NOTHING WAS HEARD.



## THE SCRIPTED LAUNCHES, 2026-12-24 05:11 to 05:47 (his word: "you are free to run your scripted launch 10 times")
SIX STARTED, FIVE FINISHED; then "no more new launches" (05:44) and "cancel 6" (05:47). NO SCRIPT ERROR IN ANY.
| # | What | Result |
|---|---|---|
| 1 | The full script, 490 s | rc 0. The 3,039 character console line was taken whole. Never reached MAP02 (the tally screen) |
| 2 | The full script, test faults fixed | rc 0. Reached MAP02. Every scene began |
| 3 | Short: the open scenes | rc 0. 38, 34, 42 shown |
| 4 | Short: watching the pinky and the hands | rc 0. Slow motion let in with SlowMo's cooldown at 0 |
| 5 | Short: what blocks the pinky; the pose asked outright | rc 0. The pose shown. The pinky explained |
| 6 | The full script again | STOPPED by his word at scene 40 of the run. Scenes 1 to 38 as before; 4 and 10 now with his fists |
SHOWN ON THE RIG, in the room, with Vanilla Doom VR 0.99.10 and twelve series mods (launch numbers in brackets):
- Trust 50 -> 58 -> 62 -> 56 exactly; at 0 he keeps 371 from the monster and at 100 he closes to 174 (2).
- The pulse: three knocks sent (1, 2). Hook and kick (1, 3, 6). Uppercut, "written down as your launch", and he
  takes the launched one first (2). Saw thrown and back (1, 2, 6). A shot batted (2, 6); the shield, then the blade,
  three each, when he may not dive (3, 6). Shield bash (1, 2). The fist held out, LEFT HANGING (1, 3).
- The pose: three poses at the filmed tics 50, 87, 168, his gun put away (5, asked by the script).
- His guns level with His Kills Are Yours ON and OFF; the gun in the player's hand gained 0 (2). Records cross a
  change of map (Pistol level 2 on MAP02) and so does trust (56 kept) (2).
- Every gun of the real pack fired in his hands, reloads counted, no blank (1, 2). Attachments: 2 on the pistol, 4
  on the shotgun, 5 on the plasma rifle, spread, kick, quiet and length counted (2).
- Bouncy and Homing on every one of his rockets and plasma balls; Rapid Fire read (2).
- His health bar; none on a barrel; "LV 8" over him (2). His weapon objects outlive Slappers: 8 made once each (2).
- RSQ Wheel: the main trigger on the sheet gives BACK and his six orders; again, the first ring; the off trigger
  gives BACK and eleven gadgets; again, the first ring. The old rings work (2).
- All of the 12-23 scenes again, in the room (1, 2): fight, reaction, THAT ONE, DOWN and the crawl, the stimpack, the
  moves, the saw in his hands, the whip (64 damage), FRAG OUT, the shield, the hook, the mark, the waits, ammo
  thrown, the wave, the tandems.
NOT SHOWN, AND WHY:
- THE TWO-FIST SIGN for the pose: the rig cannot shut the MAIN hand's grip as a key. Headset.
- His butt: with the real pack's pistol he jabs (the pistol is too short to butt with); the boot was not seen (one
  to four jabs a scene). His butt and boot were seen on 12-23 with his own shotgun.
- His dive slowing time: refused twice by RSQ SlowMo's own cooldown, let in once with the cooldown at 0 (4).
FOUND, ABOUT HIM: nothing broke. Three things to know: with His Kills Are Yours on, a monster he shoots comes for
YOU; he dives from a shot before his shield or blade is asked (they act only when he cannot dive); his whip throws
a monster far in an open room.
FOUND, ABOUT THE TEST: a monster spawned by a scene starts "going east" and never turns straight round (the engine's
rule), so in an open room it walked away from him: fixed in the test. A frame of the room is very dark: not looked
into. THE FRAMES WERE NOT LOOKED AT SCENE BY SCENE: everything above is from the log's numbers.

## THE ONE LAUNCH IS BUILT AND WAITS FOR HIS WORD (05:07). IT COMPILES AND LOADS; NO SCENE HAS RUN
His word 04:59, to "Shall I build the room and the script now, and stop before the launch?": "yes".
ON BRANCH `companion-check-2` (fc6404ae6), `Companion/tools/testroom/` (test only):
- `make_room.py` -> `maps/map01.wad`, `map02.wad`: the room (22 lines, 5 sectors: the stage, a ledge 48 up, a pit 96
  down, a side room behind a doorway). `zscript.txt`: gives `tools/checktest` its stage in the room, adds scenes 50 to
  60, says what came across on MAP02. `console.txt`: the launch's console script, 17,151 tics (490 s of game).
  `room.sh <name>`: builds the five changed mods from the tree, zips the four test packs, starts the rig once; frames
  become jpg while it runs; sounds started are logged. `report.py <log>`: PASS, FAIL or LOOK a scene.
- THE SCENES ARE THE FOUR TEST PACKS', in the room: `checktest` 1 to 8 and `checktest2` 10 to 26 (both ran on 12-23 on
  real maps), `checktest3` 30 to 43 (never run), `testroom` 50 to 60 (never run). `checktest2` now keeps to 10 to 29.
THE COMPILE CHECK OF THE WHOLE LOAD, 05:06 (launch 5 of the day, `room.sh cc5 compile`): CLEAN. 22 packs with Vanilla
Doom VR 0.99.10; rc 0; no script error; `ROOM MAP01: the stage is set`; he spawned in the room; his table read 8
guns and 9 attachments; 13 series mods seen.
TO RUN IT: `cd /home/claude/rigdata && ./room.sh room1` then `python3 .../tools/testroom/report.py logs/room1.log`,
and LOOK at a frame of each scene in `shots/room1/`. About 9 minutes.
NOT KNOWN UNTIL IT RUNS: whether a console line of 3,039 characters is taken whole (the 12-23 lines were shorter); the
Wheel scenes (59, 60) are the least sure: the ring is opened by its own key alias and the triggers pulled blind.

## THE PLAN AS DESIGNED (04:58 to 05:00)
His words: 04:57 "design a plan for testing which usesu minimal engine launches"; 04:58 "if you had a script ahead of
time you only need to do this once with you two on god mode, in a room of your design built to test what you need,
where you have total control and can spawn in and out what you need." (The three-launch plan of 04:58 is withdrawn.)
ONE TEST LAUNCH. Before it, one compile check of the room and the script (compile checks are granted; 40 s,
`wait 70; quit`): a test launch lost to a typing error in the test's own code is the launch he does not want.
TO BUILD FIRST (test only, `Companion/tools/testroom/`, never in a shipped pack):
- THE ROOM: one map of this lane's design, written as a text map (the engine builds its nodes): a flat floor about
  2048 across, a wall to bounce a rocket off, a ledge 48 up and a pit he cannot walk out of (hook, climb), a far
  corner out of the player's sight (the catch-up, "a hit you cannot see"), a doorway into a second small room (a line
  of fire with the player in it), Doom II's own textures. Nothing in it but the player and him.
- THE SCRIPT: one handler that runs the scenes in order by itself off the map's clock, so the console line is short
  and nothing depends on a console command arriving late. Each scene: clears the room, puts him and the player where
  it needs them, spawns what it needs, prints START and END lines and its own PASS or FAIL from what it measured,
  then removes everything. Both in god mode; his DOWN scenes set his health by hand.
LOADED, all changed mods built from `companion-check-2`; never Controls, never Corruption Cards: RSQ Companion, Melee,
Gun Bonsai VR, Visual Rewards, Wheel; Grapple, ShieldSaw, Saber, Whip, Grenade, SlowMo, Gadgets, Glow In The Dark;
VANILLA DOOM VR 0.99.10 (the real pack: his real guns and attachments in the same launch); the room and its script.
THE SCENES, in this order (the numbered ones exist in `tools/checktest3` and move into the room's script):
 1 he is there, follows, Use, the six orders used as items, THAT ONE · 2 each gun of the real pack in his hands in
 turn, fired and reloaded · 3 attachments given, seen on his gun, counted in a shot · 4 fight: butt, fist, boot,
 blade with the player's saber out and away, whip at 64 · 5 trust at 50, 0, 100 (30 to 32) · 6 DOWN, the crawl, the
 pulse's three lines (33), both ways up · 7 hook after you into the pit and out, hook and kick (34) · 8 uppercut and
 `launch.mark` answered 1 (35), then the player's own launch and he finishes it · 9 shield, saw throw (36), bat (37,
 38), bash (39, 40) · 10 grenades and Frag Out · 11 pose (41), fist bump's offer (42), by the rig's controllers ·
 12 levelling: his gun levels (43); the same with His Kills Are Yours off; a rocket with Bouncy off the wall, Homing,
 Rapid Fire 2 counted; his own level, "LV 1" and LEVEL UP!; His Levels Count For You on · 13 his health bar when
 hurt, none on a barrel · 14 RSQ Wheel by the rig's controllers: ring, slot, ITEMS, BACK; the sheet's main trigger
 (his orders, one taken) and off trigger (a gadget, then none) · 15 Slappers on and item lights at 3: his gun still
 levels · 16 the room again by a change of map: trust carried, his weapon objects made again, no error at the end.
LENGTH: about 9 minutes of game. Frames every 10 tics at 480 px, turned to jpg and the raw ones deleted as it goes.
PASS: no script error, every scene's PASS line, and one frame of each scene LOOKED AT before anything is called seen.
AFTER IT: what failed is fixed in code and waits for his next word; a second launch is his to grant.
NOT IN IT, and why: unstaged play on real maps (ran on 12-23; the room is total control, his word).
ONLY THE HEADSET: anything heard (his boots are a new sound), the knocks felt, a fist bump met, real hands and
triggers, the bar and the tag at size. ONLY HIS PC: the OpenVR path (the rig is the Quest's path).

## THE COMPILE CHECK, 2026-12-24 04:51 to 04:53 (his word: "compile checks are granted")
FOUR LAUNCHES, the fourth clean. Nothing but compiling was checked: `wait 70; quit` on MAP01, no scene.
Loaded, in this order, all built from `companion-check-2`: RSQ Melee, RSQ Gun Bonsai VR, RSQ Visual Rewards, RSQ
Wheel, RSQ Companion, `tools/checktest`, `tools/checktest3` (`/home/claude/rigdata/cc.sh`). No weapon pack, no Controls.
| Launch | Result |
|---|---|
| 1 | WASTED BY THE HARNESS: `checktest3` was loaded before the Companion and could not name `RSQCO_Marine`. The engine compiles each pack's script in load order: a pack can name only classes of packs before it |
| 2 | The four changed mods compiled. Companion: `attach.zs` extends `RSQCO_Marine` and was included before `marine.zs`. FIXED (`zscript.txt`) |
| 3 | RSQ Gun Bonsai VR, two errors of this lane's: `RSQGB_FriendProxy` was defined in the rsq lump, which is compiled after Gun Bonsai's own files that name it: MOVED into `PerPlayerStatsProxy.zsc`. A class-level static array was unknown inside its static function: MOVED inside `RsqFriendTakes` |
| 4 | CLEAN. rc 0, no script error, 137 log lines. MAP01 started; he spawned (`RSQCO SPAWN`, `RSQCO TRUST 50`); `RSQCO SERIES 3 of 30 loaded: Gun Bonsai VR, Melee, Wheel` |
One warning, not this lane's and there before: Gun Bonsai VR `rsq/zscript/series.zs` 28, signed against unsigned.
The fixes are on `companion-check-2` (1bf687039, 3fac50244) and carried to `companion-levels` and
`companion-attachments`. THE OTHER FEATURE BRANCHES WERE NOT COMPILED ONE BY ONE: only the merged branch was.
WHAT THIS PROVES: every line of the nineteen branches and of the four mods' changes compiles together, the packs
start, a map starts, he is made, and 70 tics pass with no script error.
WHAT IT DOES NOT: that any of it works. No feature ran. Visual Rewards is not in his list of series mods (the SERIES
line shows 3 of the 4 loaded): his bar and words ask it by name and do not need the list, to be seen in a scene.

## THE SECOND CHECK, 17:07 to 17:25 (his word: "lauch. prove our boi"): three more launches
6. Light load, the sound log on, the rows the first check could not show, staged where the eye sees them. Clean.
7. MOSTLY WASTED, my faults: the test pack had left him on STAY, so MAP01 was not a walk with him; and `changemap` stops at the
   tally screen for a button nobody pressed. It did show his guns' own sounds start under the real pack.
8. **THE PROOF RUN. The built pack, your real load (Vanilla Doom VR 0.99.10, Melee, Saber, Whip, SlowMo, Grapple, Grenade,
   ShieldSaw, LaserSight, Arcade Systems), nothing staged, no test pack but the walker that walks the player.** Clean: no
   script error in 3,306 lines of log.

| Launch 8, by map | What he did, by himself |
|---|---|
| MAP07 Dead Simple, 75 s | 19 shots with the super shotgun, 3 kills, 14 dives, FOUR MANCUBUS FIREBALLS TURNED BACK with the shield, threw you 4 shells when yours ran low, his health down to 68, never down |
| MAP02 Underhalls, 70 s | 15 pistol shots, 6 kills, 3 whip cracks, health 100 |
| The break room (RSQAR00), 23 s | 0 shots, 0 kills. He walked it with you. Whether an arena fighter stood in his sight in those 23 s was not established |
| Every map | the wave as it begins |

| Launch 6 | Result |
|---|---|
| The hook | SEEN: his claw in the air, a chain of links from him to you, him landing beside you (claw 1, 34 links in the map; with you 10 tics later) |
| An idle move dropped for a monster | PROVEN: a pinky put in mid-wait; the wait was off within 5 tics and he fired 15 tics later |
| An idle move dropped when you walk off | PROVEN: you 130 units from where you stood; off within 5 tics |
| The wait, close | SEEN: he stands with his left hand up at his chest. Whether that reads as looking at his wrist is his to say |
| The blade, close | SEEN: the cyan line from his left hand, a short hilt visible in two frames; in the downward cut his back is to the eye |
| The whip, close | SEEN: the chain hanging from his raised hand, red and straight to the pinky with the star as it strikes, then purple and curved |
| THAT ONE's mark | STILL NOT SEEN in a picture, in three tries (my placing of the eye). The log has one mark in the map each time |

**Sounds that STARTED (the rig's sound log; nothing was heard):** his guns' own from the weapon pack (`vdvr/super/x/fire` 19,
`vdvr/super/x/magin` 18, `vdvr/pistol/x/fire`), `rsqco/step` and `rsqco/land`, the blade (`ubqs/on`, `swing`, `hit`, `off`), the fist and
boot (`rsqml/swing`, `rsqml/jab1` to `jab3`, `rsqml/uppercut`), the butt (`skeleton/swing`, `skeleton/melee`), the whip
(`rsqwp/whip/swish`, `cracklight`, `rsqwp/hit`), the shield (`ssq/block`), the grenade (`rsqgn/toss`), the hook (`rsqgr/fire`,
`rsqgr/hit/terrain`).

## Faults the check found, all fixed and run again
| Fault | Where it was | The fix |
|---|---|---|
| **NO MONSTER COULD EVER TARGET HIM.** A pinky given him as its target never took a step | ON MAIN, since he got his body: his actor had the INVISIBLE flag to hide its sprite, and the engine drops an invisible target (gzdoom 9afc750 `p_enemy.cpp` 2408-2414) | His sprite is a render style that draws nothing. Monsters come for him now (seen: pinkies bite him) |
| **The chainsaw never cut** (seen before today, never explained) | on main: he never walked in to a monster, and a saw has no reach | the new fight movement takes him straight in with a saw: 26 cuts in 9 s. **CORRECTION, 17:25: I first put this down to two names that differ only by case (a local `reach`, the constant `REACH`) and said so in a commit and to him. That was wrong:** his laser has the same pair of names and draws its full length. The rename did no harm and proved nothing |
| The pack did not start | a field `thatOne` and a function `ThatOne` | field renamed |
| The whip's fields `whAt`, `whY` were the same names as locals `what`, `why`; three more in `body.zs` | the new code, and main | renamed before the first clean start |
| A thrown stimpack lay at your feet untaken | the engine only picks up when the taker moves | what he threw is handed over when it reaches you |
| He dived from his own grenade as it left his hand | his run-clear rule saw it 17 units off | a grenade flying away from him is no reason to run |
| A warning on every start without RSQ Grenade | the frag order named RSQ Grenade's icon | the icon is put on when the order is given |

## Row by row
PROVEN = the log shows it happened. SEEN = and I looked at a picture of it. Every number is from the rig's log.
| Feature | Result |
|---|---|
| The pack starts | PROVEN alone (0 of 30 mods), with 7 mods, and with 10 and the 418 MB weapon pack. No script error in any of the four runs |
| Captured moves (throw, jab, kick, slash, cut, crack, wave, wait) | PROVEN: each plays to its end with a gun in his right hand. SEEN: the kick and the wave are plain; the jab, throw, slash and crack show the left arm out; IN THE DOWNWARD CUT HE TURNS HIS BACK for some frames (the filmed man steps and turns): may read wrong. The wait's look at his wrist could not be made out at that size |
| He moves in a fight | PROVEN: 339 fight steps in 350 tics, 222 to 253 units from a pinky (his shotgun's distance is 200 give or take 40: he sits at its far edge), sidesteps both ways and backs off. He would not cross your line of fire (seen by accident). SEEN small, from 200 units |
| Reaction | PROVEN: took a new monster up 6 tics after it appeared, first shot 15 tics after that |
| His laser | SEEN: a dotted green line from his muzzle to what he aims at |
| THAT ONE | PROVEN: his foe went from the near pinky to the far one on the order; one mark in the map. The mark could NOT be made out in the picture |
| Down: crawl, hand out | PROVEN: 146 units from you to 55 in 175 tics, stops there, hand-out flag on. SEEN crawling; his hand not judged |
| Gun butt and boot (shotgun) | PROVEN: butt, butt, boot, three times over (6 butts, 3 boots). SEEN: the boot |
| Fist and boot (pistol) | PROVEN: jab, jab, boot, twice over; two blows "missed: it had gone". SEEN, small |
| Blade (RSQ Saber) | PROVEN: 8 slashes and 2 downward cuts, 30 each, two pinkies in one slash. SEEN: a thin cyan line in his left hand, lit only for the cut. THE HILT CANNOT BE MADE OUT and the line starts a little off his hand. To be judged in the headset |
| Whip (RSQ Whip) | PROVEN: cracks at 53 to 107 units, 256 each, the pinky pushed from 95 to 150. SEEN: the chain and its star from his raised left hand to the pinky, purple, and red as it strikes. IN EVERY MIXED SCENE THE WHIP DID MOST OF THE KILLING: with it on, little gets near enough for the fist or the blade |
| Grenades | PROVEN: FRAG OUT, the throw, the grenade leaves on the move's tic, it bursts (RSQ SlowMo's GRENADE BLAST followed). In the unstaged run he threw one at a crowd by himself. SEEN: the throw and the grenade in the air, small |
| Shield (RSQ ShieldSaw) | PROVEN four times: a fireball turned back at its shooter. SEEN: the shield on his left arm with the fireball in front of it |
| Hook (RSQ Grapple) | PROVEN: thrown, a claw and 19 links in the map, with you 12 tics later. NOT SEEN: he was outside the picture |
| Slow motion (RSQ SlowMo) | PROVEN: his dive from a rocket was let in, 1500 ms at 20%, the line COMPANION DIVE. In an earlier run it was refused, rightly: RSQ SlowMo's cooldown |
| Tandems | PROVEN: a pinky marked as launched by you, and one recorded as kicked by you, became his foe within 10 tics while in the air; ONE pistol shot reached it before it landed. A pinky in your headlock was dropped within 10 tics and taken up again when let go. SEEN: him aiming up |
| A wave, a wait | PROVEN: the wave as the map begins, the wave when you come back (807 tics gone), the wait (once unforced, after 12 s standing) |
| He shares | PROVEN: your health 20 to 30 by his stimpack; with the real weapon pack its pistol takes Clip, he threw 10, you had 20, he had 40 and was NOT given them back |
| Unstaged, MAP01, 96 s | PROVEN: 47 shots, 9 kills, 3 whip cracks, a blade cut, a grenade by himself, 3 dives; his health went to 79 and back; never down; no script error |

## NOT CHECKED, said plainly
- **Any sound.** The rig is deaf. Which sound starts was not logged either.
- **The headset, and the PC's OpenVR path.** The rig is the Quest path. Nothing here says how any of it feels.
- The break room was walked in the second check (0 shots in 23 s); a fighter in his sight was not established.
- The mark in a picture. How the blade and the whip's handle sit in his hand (guesses, seen only small).
- The crawl's hand. His feet in the kick and the cut.
- **How hard the game is on him now that monsters can target him.** Three unstaged maps, about four minutes in all: he was hit (lowest health 68) and never went down. That is still little.
- The weapon pack was the copy staged from his Desktop at 13:56.

## His to decide: DECIDED 2026-12-24 02:02 (his answers; each is coded on its own branch and merged into `companion-check-2`, NOT COMPILED)
1. **The whip's 256 a crack:** "Cut to 64". Branch `companion-whip-64`.
2. **Rule 3 and tandems:** "Let him finish it". While it is in the air by your hand he may kill it. Branch `companion-tandem-finish`.
3. **Who strikes first up close:** "Butt and fist first" (the blade only comes out when you have yours out). Branch `companion-butt-first`.
4. **The stimpacks come from nowhere:** "From nowhere, 2 a map". Nothing to change.
5. **The downward cut:** "Drop it". Every cut is the slash. Branch `companion-no-down-cut`.
To be seen in the launch: a crack's damage line reads 64; a launched monster dies to his shot in the air; with no saber in the player's hand a monster on him gets butt or fist and no BLADE line; with one, BLADE slash and never BLADE downward.

## Art made by this lane that should be series art instead (his word, 14:28)
- The four older order icons (`graphics/RQCIST`, `RQCICM`, `RQCIGO`, `RQCIFR`: a red, green, blue and yellow disc) were drawn by this lane on 12-23 morning. They are on `main`. To be replaced from the series' own art when he says which.
- The three footstep and landing sounds (`sounds/rsqco/`) were synthesised by this lane. Same. Looked for by file name on 12-23: the series has ArcadeSystems' `step_carpet1` to `4` and RSQ Monsters' `midstep1` to `3`; none in RS_CombatFX, Aliens Eradication, Vanilla VR Plus, Brutal Doom Reloaded or Brutal Wolfenstein. Which one is a marine's boot is for his ears.
- For the four order icons nothing was found by file name in the series (the Wheel's own icons are painted things: a glove, a saber, the saw, a torch, a whip, an open hand).
