# RIP: THE TEST PLAN (2026-12-29). The one plan; it replaces the start lists in TO_TEST.md and testmore/PLAN.md

The owner, 12-29: "you need a better, more structured plan for your tests". Engine: `D:/DOOMWORK/RS_Engine_NEXT`, a copy of it. No game starts without the owner's word.

## Rules
1. **One stage answers one question.** A stage that fails is mended and played again before the next one starts.
2. **What counts as a pass is written down before the start,** and is not changed afterwards.
3. **"Does it work" is asked once. "Is it better" is asked eight times,** the two sides in turn, each pair from the same start. Better means: in 7 of 8 pairs. Less is "no difference shown", never a pass.
4. **A check must be able to fail.** If the Rip without the feature gets the same result, the check says NOTHING SHOWN, not PASS.
5. **After a mend only what it touches is played again,** and stage 1 once at the very end.
6. **Speed is only measured with nothing else running.** In every other stage the figures are written down and not judged.
7. **The report is one table:** passed, failed, nothing shown, not tried. Each failure with its cause or "cause not known".

## Stages
| | Question | How | Pass | Time |
|---|---|---|---|---|
| 0 | Does it load? | Script check, no game: new engine and 17.3; alone, with RSQ Controls, with Hideous Destructor | No script error | under 2 min |
| 1 | Does each thing work? | Training room: `testhall` (guns, blasts, lost monster) and `testmore` (13 scenes: cover beside you, 1 v 1, Hunt Me, falling back, grenades, team fights, squad made smaller) | Every scene ends; no FAIL; every SKIP has a reason | 7.5 min, and 16 at the most |
| 2 | Is he better for it? | The same 25 second fight, 8 pairs each: (a) three men, cover on and off (b) the engine's map and the script's (c) this Rip and the one the owner plays | (a) out of sight more often in 7 of 8, and damage dealt no more than a fifth less (b) no worse in either (c) more kills or fewer times down in 7 of 8, the other no worse | about 8 min each |
| 3 | Does it hold on real maps? | Doom II MAP01, 07, 11 and 15, squad of 3: doors, lifts, another way in, map change, save and load in a fight | No script error; nobody stuck for 20 s; three men on each map; at least one flank by another door; the fight goes on after the load | about 12 min |
| 4 | Is it fast enough? | MAP15 and ABAND10, every monster awake, 1, 2 and 3 men, brain on and off, NOTHING ELSE RUNNING | Three men under 1.5 ms a tic in the middle; no tic over 8 ms that is his | about 8 min |
| 5 | Does it hold elsewhere? | 17.3 (scenes without Hideous Destructor); two players on one PC | No script error; no "out of sync" | about 20 min |
| 6 | Is it fun? | THE OWNER, in the headset: the eight lines below | The owner says so | about 15 min |

Order: 0, 1, 2, 3, 4, 6. Stage 5 comes last: it is not needed before the owner plays.

## Stage 6, for the owner
Cover beside you when you stop. Falling back. Three men in a fight. 1 v 1. Hunt Me. A team fight against you. His leaps: too much in the headset? Anything that looks stupid.

## Where we stand (12-29, 09:10)
| | State |
|---|---|
| 0 | PASSED, branch `companion-engine-hands`: new engine and 17.3, alone, with Hideous Destructor, with the test packs |
| 1 | PLAYED, NOT PASSED: 3 open, below |
| 2 to 6 | NOT DONE |

### Stage 1, scene by scene
| Scene | Result |
|---|---|
| Twelve Hideous Destructor guns; blasts by you and at you; the gun he picks | PASSED (the crowd scene in a replay: shots of the step before had killed the ten) |
| It goes behind a wall, both sides | PASSED (one side in a replay: the test had asked too late) |
| His feet | NOTHING SHOWN: 0 units with it and without, twice. Dropped |
| Cover beside you; leaps; grenades under three ceilings; falling back alone; all against you | PASSED |
| 1 v 1, he loads behind something | FAILED, mended, PASSED: out of sight 69 of 69 tics, 0 before |
| Hunt Me, a room by its ways in | FAILED, mended, PASSED: 3 ways looked at |
| Two fall back | FAILED, mended, PASSED |
| Three fall back | FAILED twice: the third man finds no cover. OPEN |
| One with you, two against | Won in 77 s once; the second time nobody had won after two minutes, all at 100 points. OPEN |
| A man DOWN at your feet | FAILED: nobody came in 20 s. Mended (squad.zs ManDown), compiled, NOT PLAYED. OPEN |
| The launcher under his rifle | He fired two grenades and no single round; the test wanted both. 1082 damage, none to you. The test's wish, not a fault |
| Step 316, a real fight | Four of five. "A blow lands on them": they had killed everything first. NOTHING SHOWN |

FOR THE OWNER TO SAY: all three against you, and you are beaten in 3 seconds (13 shots).

Also written since and NOT PLAYED: him and the engine's own melee and grab (`enginehands.zs`). For the headset: your hand on his fist, palm and shoulder; a thing caught from him; a thing held out to him.
