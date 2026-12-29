**OLD: results only. The plan is `TEST_PLAN.md`.**

# THE SHARPER RIP, 2026-12-28 (branch `companion-sharper`). RUN: passed against the present one. PACK HANDED TO AIR TRAFFIC CONTROL

Eight plain fights of one minute, MAP11, present / new: kills 57 / 70, down 9 / 3, damage he took 813 / 676. The whole tic, quiet PC: 0.35 / 0.43 ms in the middle, worst 2.43 / 2.20.
**NOT TIMED SINCE THE MEND: two or three men.** With three there were single tics of 8 to 23 ms at 12:40, in the search for cover; it has been spread over tics since, and nobody has measured that. If it gets jerky, that is the first place to look (`tools/testtac`, "rsqtt 1"; it prints the longest of each part). Nor timed: the first seconds of a map, while he learns it.
NOT DONE: Hideous Destructor played (script check only), 17.3 played, two players, a saved game, the headset.
KNOWN WEAK: hardly any cover in a big crowd (a place must hide him from all of the eight nearest, and be within 240 of you); he moves more, not less, when he should plant his feet; he does not go to look round the corner.

# READY: WHAT THE SQUAD KNOWS OF THE LEVEL, IN SCRIPT (branch `companion-tactics-script`, 2026-12-28). ONE PACK FOR `RS_Engine_SHARED_2` AND 17.3. Run at 12:23 and 12:40 with its scenes

`tacmind.zs` answers what `tacsquad.zs`, `mapway.zs` and `cutoff.zs` ask; the engine version (`companion-tactics`, needs a build) is put away. Through the compilers of both engines (`-norun`): no error; with Hideous
Destructor and its bridge on SHARED_2: no error. The bridge's seven names (HeAsk, ShareChoose, ShareTick, DamageMobj, GetUp, HitBy) are as they were. Nothing of tacmind is saved; it is felt out again after a load.
**THE ONE START:** `tools/testtac`, console.txt: 8 min 23 s at the most, as alone as can be (it measures); it ends itself at "NEXT END". Files: RSQ Companion, this test pack, `aband10.wad` (Abandon's MAP10 renamed, not in the repo).
| What | Good is |
|---|---|
| 1 MAP01 | "is known": how long that took; he goes where nobody has been; Knows The Level off, a shake of the head |
| 2, 3 MAP07 | fight from cover, step out and back, load behind it; claims let go of, danger told |
| 4, 5 MAP11 | round by another gate, a nod, all open up; a lost one: guns on the ways out |
| 6, 7 MAP15 | a door with one of three at another gate; Hunt Me by another gate |
| MAP15 and ABAND10, every monster awake: the new thinking off, on, off (`rsqco_tac`, his menu: Reads The Level), 15 s each | "NEXT MS": the whole tic and the Companion's own part. ON less the mean of the two OFFs is what it costs; other work on the PC is in all three. "TAC cost" names what the worst tic did. Over 5 ms at the worst: cut that number |
NOT IN IT: falling back from cover to cover in a retreat, a saved game, two players, Hideous Destructor played (its lane has the test for the bridge), the headset, 17.3 played, how it feels.
KNOWN TO BE LESS than the engine's: gaps under about 40 units wide may be missed; no jumps but those on his own chart; rooms far off are known late; at most 90,000 squares of floor.

# OWED: THE SQUAD KNOWS THE LEVEL (branch `companion-tactics` here, `feature/tacmap` in RS_Engine), 2026-12-28. RS ENGINE ONLY. NEVER RUN

DONE WITHOUT A START. The engine's part alone, on every map of doom2.wad (`tools/tacmap` in the engine): every check passes on all 32 maps and on the drawn levels, among them that each way found can be walked
by a slow body made from Doom's rules, and that the answers are the same on 1, 4 and 16 threads. These scripts and the test pack through the shared engine's own compiler (`-norun`), with stand-ins for the
34 new calls: no error. The engine's C++ files one by one through the compiler. NOT DONE: the engine with it has never been built, linked or started; nobody has seen a marine use it.
THE ONE START: `tools/testtac`, console.txt, 6 min 56 s, no turn of the head needed. Needs an engine with `feature/tacmap` in it. WAITS FOR THE OWNER: since 11:27 no lane builds an engine and all test on `RS_Engine_SHARED_2`, which has none of it, and there this branch does not load.
| Scene | Good is |
|---|---|
| The map against the engine's own collision, MAP01 and MAP15 | "tacmap_check": over 99 in 100 agree; the ten it names are looked at |
| 1 MAP01 | he goes where nobody has been; with Knows The Level off he shakes his head |
| 2, 3 MAP07 | three fight from cover, step out and back; what the engine is told, and that all of it is let go of |
| 4, 5 MAP11 | round by another gate, no shot on the way, a nod, all open up; a lost one: guns on the ways out |
| 6, 7 MAP15 | a door with one of three at another gate; Hunt Me by another gate |
| MAP11, the monsters too (`sv_tacfoes 2`) | they come nearer than before it was on, no stop, no error |
| Cost | "SQUAD cost" and tacmap_info's milliseconds; no tic over 28 |
CANNOT BE SEEN THERE: how it feels, the headset, two players, the bots (`sv_tacbots 1`), a map as big as Abandon's inside the engine, Quest.
`mapway.zs` on its own (branch `companion-map-memory`) also went through the compiler: no error. Its launch, below, is not wanted any more: this one covers it.

# OWED: HE LEARNS THE MAP (`mapway.zs`, branch `companion-map-memory`, 2026-12-28). CODE ONLY: NOT COMPILED IN THE ENGINE, NOT RUN

Read by `tools/zsyntax` (the engine's grammar: 71 files, none wrong). That does not check types, so the first launch may stop on one. No launch without his word.
Log: `rsqco_debug 1`, lines "MAP" (one man's way), "CHART cost" (every ten seconds), "HUNT ... by the map", "by the map" (going round).
| To see | How | Good is |
|---|---|---|
| It starts, no script error | any map | "CHART cost" with places counted |
| What it costs | MAP13 and a big map walked for five minutes, three marines | under 0.1 ms a tic on the whole; the worst tic under 2 (ONE TIC TO WATCH: the one he is given an order in, and the one he picks a way round in) |
| The places | walk a loop, a stair, a door, a corner | one at a corner, few in a hall; the loop closed |
| Go Where I Point, no straight way | point over a ledge or a rail at a room you came through | a nod, he goes round, through a shut door; "POST reached, by his own way" |
| ...and where nobody has been | point through a window | a shake of the head, and he is what he was before |
| A lift, up and down; a teleporter; a ledge; a gap you jumped | ride or do it once, leave him, order him over it | he does the same |
| A lift you walked about on while it rode | | he does not stop where you got on |
| Come, from far, your trail a long loop | Stay, walk a long loop back to the next room, Come | the short way |
| Left far behind in the calm; and in a bad fight | | he walks to you; in the bad fight he is put beside you, as before |
| Going round where the floor by you gives nothing | monsters in a room with a second door | "looks for a way round ... by the map" |
| Hunt Me, you 1000 and more away | | "he cuts you off by the map"; never told where you are |
| A way that is shut for good | shut a one-time door behind you, order him through | he fails once, tries another, then shakes his head |
| A game saved and loaded in the middle of his way | | he goes on, or begins again |
| Switched off | Learns The Map off | the marine he was, but that you may point at 4096 units, not 1600 |
NOT DONE: danger memory (he said later). F1's RIP tab in RSQ Controls still has the old words for SEND HIM SOMEWHERE: `tools/f1_rows.py`, another mod, his yes first.

# PLAY1 TO PLAY7, 2026-12-25 13:06 TO 14:02: EVERY LINE PASSED. On `main`

| What | |
|---|---|
| He cuts you off (MAP13, play4) | begun 2, there 2, came in from there 1; saw you once |
| FX Lab's light at a level (play2, play3) | seen: gold sparks and two waves round him, his own larger |
| Beam, his guns only | on his Pistol; 3 of 3 in a row hurt. play3 found it was in no build of Gun Bonsai at all (its author had taken it out) |
| Sweep, Dark Harvest, Shield, Swiftness, from his bare hands | 3 others; 50 to 57; 21 of 100 gets through; 49 tics |
| His bare hands' own XP; a respec | 557; levels back |
| The gun bench | seen: his Pistol, under his name; a gun held at his chest became his (Super Shotgun). His name lay across the gun: moved beside it since, NOT SEEN |
| Air hockey (play5) | seen: you at the north end (told so, no real grip): he came in 79 tics, stands at the south end, bends over the rail, his hand on the mallet. Alone he played 1850 tics and more, 9 goals fell |
| ...and you go | he was still there 701 tics later: he counted from when he sat down. Mended: play7, he went 351 tics after |
| Pool (play6) | seen: the cue upright in his fist while he waits, bent 50 to 80 degrees over the table for a shot, his other hand flat under the cue; his hand on it 1498 of 1500 tics, 2 balls down |
| His name on the bench (play6) | seen: beside the gun |
| You at the hockey, again (play6) | HE NEVER CAME: he stood against the table for 900 tics. HIS PLAN OF THE FLOOR HAD NO HOCKEY TABLE IN IT: he feels the floor from the room's first tics, the tables are put down in its 6th (toys.zs), and he was past that spot by then. This is on `main` too (the lounge). Mended: he feels it 35 tics later, and squares that stopped him are asked again. play7: both tables are in his plan, he came in 185 tics |

DELIVERED 12-25 14:06 to his RSQTEST: Companion, Arcade Systems, Controls, Gun Bonsai VR, FX Lab Hits.
BEFORE THE NEXT LAUNCH: print each scene as it stands and read it tic by tic, 0 included; read the tick of the thing tested for the distance at which it sleeps; have the scene check its own ground first.
THE TEST'S OWN FAULTS: play4 set him off at tic 0 and called him back at 1; play5's mend put a comment in the middle of a line and the rest of the line was gone with it.
NOT IN IT: a real grip on the other paddle, RSQ Controls' F1 tab (that mod is never loaded in a check), the headset.
play1: a field named `reTurn` = `return` (names ignore case). Since then `tools/zsyntax/zsyntax.py` reads every file with the engine's grammar first; `next.sh` refuses what it refuses.

# THE SQUAD BRAIN IS PASSED: squad2 to squad5, 2026-12-25 02:58 to 03:20 (his "You may verify our boi using 5 launches max."; four used)

squad5 is the whole list in one launch, no script error, every line PASS (`T=testsquad tools/testnext/next.sh squad5`). WHAT IT RAN IS WHAT WENT TO `main`.
| | squad5 |
|---|---|
| Alone: goes round, comes back | 89 degrees, no shot on the way |
| Three: a side each | 408 tics; 2 of 6 turned on the front man |
| One moves at a time | 133 tics of one, 10 of two |
| Retreat | three legs |
| One loads at a time; dry while another loads | never two; his sidearm, then his own gun again and its magazine |
| The baron | 590 of 590 tics |
| An opening, a real shut door | taken, a nod; three of three in after you |
| A man DOWN | up after 221 tics with 50 health |
| You go round | the front held, 4 of 4 turned on it |
| 14 loose; three on MAP13 for a minute | 0.039 and 0.078 ms a tic, 1.65 at the most (the rig's machine); never over 900 from you |
MENDED ON THE WAY, each seen on the real map: a dry man never had his turn to load; three of them stopped to hold a front 22 times in a minute while you ran past; he stood in a window niche his hook had
taken him up to; they walked one inside another (15 of 100 of the time, 10 now).
STILL SO: two of them share a spot for a moment when they run after you. NEVER SEEN: the headset; frame rate on his PC; a whole map played; sizes of two (only one and three were run).

# THE SQUAD BRAIN: squad1, 2026-12-25 02:37 (his "Verify our boi."). TWELVE OF FIFTEEN PASS, NO SCRIPT ERROR IN squad.zs

One start before it stopped at a type slip in the test's own script, no map reached; then one launch, whole, all ten scenes.
| Pass | |
|---|---|
| Rip alone goes round | 89 degrees round in 99 tics, no shot on the way, back beside you |
| Three | one each side, one with you; 1 of 6 monsters turned on him |
| Retreat | three legs run past you |
| Loading | never two at once (414 tics of one); a sidearm was never needed |
| The big one | two or more on the baron 590 of 590 tics |
| An opening | its two sides and one behind; all three in after you. MAP02's first opening too |
| A man DOWN | up after 226 tics with 50 health, the third over him |
| 14 monsters loose | 0.046 ms a tic, 1.59 at the most (the rig's machine) |
FAILED, MENDED, THE MENDING NOT RUN:
- 3, one at a time: two at once for 114 tics. A man already on his way when you change your place was never asked. Now asked in WsWalk too.
- 8, you go round: never seen. It read your speed, which the engine clears every tic (player.zs, vr_momentum off) and steps in your own room never have. Now how far you went.
- 9, a real shut door: the test put him in the slime 40 under it, and three of its "doors" were lines that open one elsewhere. The test is mended; at a corridor's end he now stands at your shoulder.
OWED: `T=testsquad tools/testnext/next.sh squad2 short`: 3, 8, 9 and the fight of 14 again, some 80 seconds of game. WAITS FOR HIS WORD.

# WHAT squad1 WAS TO SHOW

`T=testsquad tools/testnext/next.sh squad1` on branch `companion-squad`. About 5,700 tics, some three minutes of game. Never RSQ Controls, never Corruption Cards.
| Scene | What must be so |
|---|---|
| 1 | Rip alone goes round past a wall, more than 50 degrees, not a shot on the way, and is back beside you |
| 2 | Three: one each side, one with you; the monsters turn on the one in front |
| 3 | You change your place: no two of them change theirs at once |
| 4 | A retreat: the others run past you by turns, two legs or more |
| 5 | No two load at once; two or more on the baron |
| 6 | An opening: they take its sides, a nod; you go in and all three are in after you |
| 7 | One DOWN away from you: another gets him up |
| 8 | You go round: they hold the front, monsters turn on them |
| 9 | A real shut door on MAP02, Rip alone |
| 10 | A fight of 14 with nothing held still: milliseconds a tic (the rig's machine is not his) |
NOT IN IT: how it looks in the headset; does it pull him away from you too often; frame rate on his PC.

# RESULTS, 2026-12-24 17:45 to 18:45: next1 to next9 (`tools/testnext`), the list of 17:24 and the lounge

Launches: next1 (one start before it stopped by a word the language keeps, no map reached), 2, 3, 4, 5 (one start stopped by a class name, no map reached), 6 whole; 7 and 8 short. No script error in 6 to 9. next9: with `main` of 18:41 merged in.
| Scene | Result |
|---|---|
| Rounds on his gun, five characters, learning, a gun held out, sitting on the floor | pass in every launch |
| Highs and lows | pass from next2 (a peak is danger 50 now, was 70: a heavy fight only came to 51) |
| Headlock | pass from next7, twice of twice: he had counted the monster itself as a crowd |
| High five, his and yours; salute | pass from next6 (he walks over to you for it now) |
| A door not opened; a secret's wall | door from next3, wall from next5 (MAP02) |
| Squad of three: all fire, one DOWN and up, all wait, back to one | pass from next1 |
| Told to wait in the Break Room, not on MAP04, back on a couch: out cold and sat, Use wakes him | pass from next5 |
| The lounge, ten things | ten of ten in next6 |
| His camera | seen above the wrist in next8, a live picture, upright. Put 3 cm higher and 2 cm wider: seen in next9, clear of the sleeve |
NEVER SEEN: the corner picture on a flat screen; two or three marines in the lounge; a map played through with a squad; how a squad does on frame rate; the wrist with a real arm.
FOR HIS EYE: does the salute read as one; the dances; the size and place of the wrist screen; how often he shows a door.

# ROOM47, 2026-12-24 14:03 (launch 3 of 3, the last he granted). NO SCRIPT ERROR, TO ITS END. WHAT IT RAN IS WHAT WENT TO `main`

PASS: a claw blocked, high (Hell Knight, 20 of 40 through) and low (pinky, 0 of 24): room46's 0 was three monsters hurting each other. 72, 54, 41, 42, 63, 64, 68, 66, 65, 50 every gun, 60, 56, MAP02.
Marked FAIL and is not: 59 (no trigger pressed in this script; passed in room44), 93 (his kicks were off, for the claws; seen in room45).
STILL OPEN: a parry in a saber duel; the RIP tab inside RSQ Controls (never loaded in a check); flat screen; the headset.

# ROOM46, 2026-12-24 13:52 (launch 2 of 3). NO SCRIPT ERROR; THE ENGINE WAS KILLED FOR MEMORY IN SCENE 69, after 38 scenes

PASS: 96 THE RETREAT, whole: called, he backed out with you (100 to 198 from you), over when you were there. His Help pages turned with the pad. The old list up to 69 but for three.
4, 10 (butt, jab, boot): the test. The pinky stood in one line with him, and Doom never lets a monster turn straight round: it walked 900 away. Both moves were seen in 40 and in room20.
34 (hook and kick): the test. His hook was still in its rest after three kicks; he did it 4 times by himself in this launch, one a kill.
MEMORY: 3.8 GB steady for 6 minutes, then 1.2 GB in 17 s in scene 69 (gun XP times 50, all missile upgrades, plasma), with a `git fetch` of a gigabyte beside it. The same fight killed room19.
A FAULT: a claw is never stopped. His arm came up 4 times, 0 blocked. moves2.zs now says why for each claw.

# ROOM45, 2026-12-24 13:48 (launch 1 of his "three launches max"). NO SCRIPT ERROR

PASS: his Help page in the game; F1 handed over to RSQ Controls' page name; his options with Help in them; 95 (74 to 133 from you, never in your line); MAP29 (furthest 164, no catch-up);
sabers: he touches you 5 times when you do nothing, you touch him 3 times and he stops 1, both swung twice. 93: roundhouse, side kicks, runs, a kick behind.
96: HE CALLED THE RETREAT at last, but stood still when you went (339 behind): 56 aside of the way, out of your fire, he counted as off it. MENDED (SgBehind, SgAlong). NOT RUN.
NOT SEEN: a claw blocked (his arm came up once and the monster was knocked out of it); a saber parry; turning his Help pages (the test pressed keys that do not reach a menu).

# ROOM44, 2026-12-24 13:31. NONE IS LEFT WITHOUT HIS WORD

No script error of ours (500 lines of `gldefs.rstlmodworld` are the FIELD build's own). PASS: 59 the Wheel, his ten orders on the ring; 97; 94 with the FIELD build, "the surfaces show it 1".
MAP11 furthest 351, 118 on average; MAP15 449, 143; MAP20 with its monsters 589, 178, ONE catch-up; no other. 96, you swarmed at 35 health: he came from 580 to 93 and stayed within 158, twice got you up. MENDED FAULT HOLDS.
STILL WRONG in 96: he never called the retreat. SgWay gave up on any monster within 96 of the way, and in a swarm there always is one. Now, on the first 256 units, only one standing ON the way. NOT RUN.
VOID: 93 and 95. The Wheel was left open (the world stands still behind it) and he had HOLD FIRE. The next script has no Wheel.
LOST: MAP29 and the sabers 90 to 92 ran, but room.sh was edited while it ran, bash lost its place and started the engine a second time over the log. Stopped. room.sh is now read whole first.
OWED, `room.sh <name> final` (about 3 minutes): compiles help.zs; his help page and F1's hand-over; 93, 95, 96.

# RESULTS, 2026-12-24 13:12: FOUR STARTS, room40 to room43. `companion-brain`. NONE IS LEFT WITHOUT HIS WORD

**room40** (12:54): everything of the day compiled at the first start, all 14 scenes played, no script error. MOST OF ITS FIGHTS ARE VOID: the test room's code for scenes 93 and 94
ran inside every scene. WHY: past 256 different whole numbers in one function this engine compiles `x == number` as ALWAYS TRUE (`tools/bigfuncs.py` has the how; it measures
every function, room.sh asks it). His own longest, body.zs Pose, is under it but near: do not let it grow.
**room41** (13:02): the test room split up. No script error. PASS: 80 three guns; 78, 79 his mark and blast; 81 hunted, found, DOWN, got up; 82 break up, team up; 73 the rescue;
74 the 1 v 1; 95 a real fight (62 to 98 from you, in your line 2 looks of 50, 3 traces a tic at most); 98 he remembers where; 94 his lamp (on in the dark, off in the light, glow, beam, spot on
the wall, a real light on Dynamic; seen in frames). 96 he called the retreat, BUT stayed behind with a pinky in his face while you went (278 off) and you went DOWN: changed since, not run.
NOT SETTLED, the test's fault: 97 a reload by hand (another gun was up), 93 claw blocks (the pinkies left him for you; kicks and runs of blows were seen in room40), 59 the Wheel
(more guns in your hands moved the slot), 90 to 92 sabers (the Wheel was still open; in room40 he drew, came in, cut 3 times, touched 3, was stopped once).
**room42** (13:09): NEVER STARTED THE GAME. `SgBehind().xy` in the retreat's fix does not compile. Mended; `tools/nameclash.py` now finds that kind.
**room43** (13:20): no script error. PASS: 97 you load by hand, he comes to 99 units, stays and fires; 94 again; HIS MENU, both pages, tooltips, sliders, greyed rows (seen,
`renders/2026-12-24/room43_menu.png`); MAP05 with the walker and his brain on, 45 s, 201 crumbs: furthest 320, 102 on average, no catch-up. 93: roundhouse, side kicks, runs.
A FAULT OF HIS: 96, you at 35 health with them ON you: every place near you was too near to one of them, so he stood 160 to 290 off and you went DOWN twice. MENDED (place.zs
WS_NEED, FightMove): when you need him he is within 144. In the Python model, 40 swarms: further than 144 in 64% of the time before, 16% now, 149 at most; the twelve other fights
as before. NOT RUN. He did not call the retreat this time (you were DOWN first), so its own mend is NOT RUN either.
THE TEST'S OWN: `changemap` stops at Doom II's tally and story screens (now `map`); RSQ_TextureLights.pk3 has no field, RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3 has (RSTL_Service);
the Wheel's trigger was too short; claws are only blocked from before him, and pinkies there are shot out of their bite (now a Hell Knight).
OWED, `room.sh <name> last` (rewritten): 59, 93, 95, 96, 97, 94 with the field, MAP11, 15, 20 with its monsters, 29, then 90 to 92.

# HIS BRAIN AND HIS LAMP READ AGAINST THE ENGINE, 2026-12-24 (branch `companion-brain-read`). NOTHING LAUNCHED, NOTHING COMPILED

Changed, still to be seen: in a 1 v 1 with the brain on, a blow of his gun or a cut of his saw may bring you down (it could leave you on 1 health); no hook at a monster and no
disc thrown in a retreat; HUNT ME asked in the middle of a retreat: he still starts far back on your trail; his lamp leaves no spot on the sky; the spot lies flat at once on another wall.
ONLY A RUN CAN TELL: when the hunt's gauge is full and there is no way back along the trail, he is gone in that tic, also while you look at him (the teleport fog shows);
within 80 units of him he does not back off at all until then.

# OWED: WHAT YOU SEE OF HIS THINKING, branch `companion-brain-signals` (2026-12-24, `signals.zs`). NOT COMPILED, NOT RUN. WAITS FOR HIS WORD

With `rsqco_debug 1` the log says SIGNAL, RETREAT and CALLS. He Thinks For Himself must be on; off, none of this may show.
1. HEAD: a monster wakes at his side while he shoots another: his head goes to it and back, his gun stays. His first shot is no later than before.
2. LOOKS: stand 100 units off and look at him: he looks back at once, 2 to 3 s, then away for 3 s and more. At 40 units he does not. In a fight: a glance every 4 to 8 s.
3. AFTER A HARD FIGHT (danger over 50): one look, head to feet; under 50 health a stimpack comes, if one was not given in the last 30 s.
4. RELOAD BY HAND with Vanilla Doom VR, every gun: magazine out, shells, the super shotgun open. The BRAIN line must say cover 1 while it goes on (danger over 25), and not while you only shoot, pump or change guns.
5. THE RETREAT: walk 500 units and more from the start, then a hard crowd with your health under 40. Go back; stop and shoot; go on. Once without going: he must stay. Once with a door on the way.
6. A BOSS with nothing else alive: the flex, his gun away for it; with others alive: a nod.
7. A CALL from behind: his laser on it about a second, then the shot.
LEAST SURE OF: whether the arm sweep reads as "this way" (it is a throw's wind-up, held behind him); his laser leaving the muzzle toward the floor while the gun hangs low;
whether he gets past you in a narrow corridor without filling your view; whether a trail that winds gives a sensible corner; whether his head going to every new monster looks nervous in a big room (SG_SEE_EVERY).

# HUNTING YOU, AND AN EQUAL (`rival.zs`), 2026-12-24, branch `companion-brain-rival`. NOTHING LAUNCHED, NOTHING COMPILED

Only with He Thinks For Himself on. Log lines: "HUNT a hint", "HUNT he sees you", "he hears you", "he lost you", "the gauge is full", "he begins again"; "REMEMBERS"; "RIVAL".
1. HUNT ME, stand still out of the way: he comes to about where you were, looks about, goes on, finds you. Behind his back at 300 units he must not turn or shoot.
2. Fire once, or open a door, while he is about: he turns up near there. The same with a quiet gun: nothing.
3. Break his line in a fight: he goes to where you went out of sight; about one time in three he waits instead. After 17 s of seeing you he backs off, is gone, and comes back after 20 to 40 s.
4. 1 v 1 with the shotgun and the pistol: standing, sidestepping, running, near and far. Log: how long he takes. Modelled seconds are at the top of `rival.zs`.
5. Lose to him three times: his next first shot is late. Beat him twice: he comes nearer and shoots wilder. The same with sabers.
6. Go DOWN by a monster (RSQ SlowMo), get up, walk 800 units away, come back with him: he slows, looks at the place, at you, goes past it. The next of that kind (not the same one, five minutes later) is his.
7. HE THINKS FOR HIMSELF OFF: hunt and duel as before.
LEAST SURE OF: his way BACK along your trail (he never went backward before); whether his head's turn really covers the sides; `LastHeard` as his ears with a weapon pack's guns.
A SHOTGUN AT 200 UNITS brings down a man who stands still in 1.3 s, two shots, in the model. It did before too. Is that too much?

# OWED: WHERE HE STANDS (`place.zs`), branch `companion-brain-place`, 2026-12-24. NOT COMPILED, NOT RUN. WAITS FOR HIS WORD

Switch: He Thinks For Himself (`rsqco_brain`). Off, StandMove says false at once and FightMove and the trail are as they were. The log (`rsqco_debug 1`): lines "PLACE", with the traces a tic.
1. A fight in the open: he goes beside you and stays on that side, sidestepping. Turn your gun slowly onto him: he is out of it at once. Do it with the other gun too.
2. Walk sideways through him: he steps back and you pass in front of him. Run: he holds or comes after you. Reload in a fight: close beside you, standing, shooting.
3. Through a door (64 and 128 wide): half a second after you, the side you did not turn to, never stopped in the opening. Then the same with monsters in the room.
4. At ease, stand still: he comes from behind you to one side of your view, once in ten seconds at most. Use on him, a fist bump and your hand on his shoulder must still be easy.
5. THE 24 MAPS AGAIN with the brain on (the walker): the wait at doors and the step aside after one are new in his following.
Tried outside the game only (a Python model, thirteen small fights seen from above): about 0.7 traces a tic, 3 at worst.
LEAST SURE OF: how often a plain corridor's end is taken for a door; whether his guns' lines in the headset (angle 90 short, pitch turned over) are read right when a gun hangs;
that beside you is 70 to 90 degrees off your view when you look straight at them, so you see him only when you look his way; his sidestep in a narrow corridor (he stays behind you there);
floors laid over floors (3D floors) are not known to him here, as in Walkable: there he is as he was.

# THE SABER DUEL, THE NEW MOVES AND THE HALL READ AGAINST THE ENGINE, 2026-12-24 (branch `companion-check-3-read`). NOTHING LAUNCHED, NOTHING COMPILED

Changed, still to be seen: his saber goes out when a duel ends, also when you beat him; in a duel of sabers he never fires or strikes with the gun he put away;
in the training hall his kicks and punch runs count as his. Scenes 90 to 93 changed: the hand was held the wrong way up, 92 now beats an upright blade
sideways into his cut, and 93's pinkies walk. 93 runs with `rsqco_bash 0`, so that every third blow is a kick.
LEAST SURE OF: 90 to 92 were tried only in a Python model of the duel, with his body and his steps simplified. If the rig draws fewer frames than tics the hand jumps.
TO FEEL: in that model a wide swing begun with his cut touches him almost every time, before his blade is on you. Is he too easy to beat that way?

# THE NEXT LAUNCH: `companion-check-3`, WITH HIS WORD (three are granted, "no checks until code is done and i give the word", 2026-12-24 11:37)

`room.sh <name> short` from that branch: 80, 78, 79, 81, 82, 73, 74, 93 (new moves), 90, 91, 92 (sabers), 59. It builds RSQ Saber from the tree too.
The hall (RSQ Controls) is never loaded in a check: that one is his to walk.
SABERS, LEAST SURE OF: how the hilt sits in his fist; whether his arm looks right going across his chest; whether 0.6 s is long enough to see a cut; the lock.
Tried outside the game (Python): his cuts reach to 50 units and strike from 46; a blade held on the side a line comes from stops it; read right he stops 6 or 7 of your 7 on Normal.

# TABLED BY HIM (12-24 12:46): THE TRAINING HALL, branch `companion-hall` (2026-12-24). NOT COMPILED, NOT RUN

Needs RSQ Controls, Melee, ShieldSaw, Saber, SlowMo, Grenade, Grapple and Miniboss with him; map RSQCLASS (`rsqct_training_debug 1`, `rsqco_debug 1`; `netevent rsqct_class_open <room>` opens a room).
1. He walks from room to room, stands by the south wall, is never in a doorway. The log: "HALL room N", and "HALL he could not get there" should not come up.
2. HANDS, HEADLOCK: empty hands. Hit the teacher: he does nothing. HADOUKEN, SHIELDSAW, SABER: the shot reaches you, he does not dive.
3. DOWN: he stays where he is and you get up by your own kill. MONSTER TIERS: he fights all three waves. THE BOSS: hit one of the squad, he joins in, and none turns on him.
4. ONE ORDINARY MAP with His Kills Are Yours on, and off: the score as before (all his hits now go through `HitBy`).
LEAST SURE OF: GRAPPLE (does he come up on the ledge in time, or only by the catch-up); how he looks turning off at each door; whether 120 west of the door is out of your way in the headset;
both fists up in HEADLOCK (the guard) is also his sign to pose; a stay order in there leaves him behind, as anywhere.

# OWED, 2026-12-24 11:00: LAUNCHES FOR `companion-hunt`, WHICH HOLDS EVERYTHING NOT YET ON `main`. WAITS FOR HIS WORD
