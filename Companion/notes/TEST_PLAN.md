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

## Where we stand (first game on the new engine, 12-29 08:20: 42 passed, 3 failed, 1 not tried)
| | State |
|---|---|
| 0 | PASSED |
| 1 | HALF: `testhall` played. Guns, blasts and the lost monster passed. FAILED: ten monsters far off, he keeps the rifle. `testmore` compiled, never played |
| 2 | NOT DONE BY THESE RULES. Two goes each: alone 36 to 0 of 100 out of sight, good; three men 15 and 45 to 2 and 1, too uneven to say, and a quarter less damage |
| 3 to 6 | NOT DONE. No flank by another door has ever been seen on the new engine: that room is one open floor |

## To be mended in the tests before the next start
| Test | Fault | Mend |
|---|---|---|
| testhall 1, 2 | Two goes a side, and they differ more than the two sides do | Out of stage 1, into stage 2 with 8 pairs |
| testhall 5, his feet | 0 units with it and 0 without: shows nothing | A monster that really walks at him; NOTHING SHOWN when both are alike |
| testhall 7, ten far off | The grenade launcher under his rifle is not counted | Count what bursts, whatever it is fired from |
| testhall 3, the corner | The monster died before it was at the corner | It can not die until the check is over |
| testhall 10, speed | Measured beside another lane's work | Out of stage 1, into stage 4 |
| testtac, real maps | Looks inside the script's own map, so it can not run on the engine's | Ask through RSQCO_Tac only |

## To be mended in Rip
Three men in cover, and the gun he picks against a crowd far off. Mended first, then stage 1.
