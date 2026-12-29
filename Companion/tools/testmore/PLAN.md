(Order, engine and what counts as a pass: `notes/TEST_PLAN.md`. This page is only how each scene is started.)

# TEST ONLY, NOT COMPILED, NOT RUN: how each is started and what counts as a pass

Nothing is started before the owner says so. First of all the compilers: both engines read the Companion, then CompanionHD (RS Engine only), then this folder, with no error.

**The scenes.** `RS_Engine_SHARED_2`, `doom2.wad`, `-skill 4 +map RSQCLASS`, load order as in the head of `console.txt`, `+exec` its console.txt. One start, 16 minutes at the most; the log is `log-more.txt` or `more`. PASS: "MORE END" is there, no "MORE FAIL", no "Script error" or "VM execution aborted", and each "MORE SKIP" has a reason that is no fault. No "MORE END": the last "MORE SCENE" and "MORE NOTE" lines say where the scripts stopped. One scene alone: `rsqtm 101` to `rsqtm 113`. Rip's own lines (`rsqco_debug`, the test puts it on) say why.

| Also to do | How to start it | Pass |
|---|---|---|
| Save and load: a retreat | `rsqtm 107`; after "MORE NOTE 7 the test has called the retreat" or his own "RETREAT called", 150 tics later `save more7`, 35 tics later `load more7` | No script error; within ten seconds he is in cover or fights; nobody stands at a place he does not leave; the scene goes on and ends (its own FAIL for a retreat broken off by the load is no fault) |
| ...a 1 v 1, behind cover | `rsqtm 102`; save when "DUEL he goes behind something" is said; load | The 1 v 1 goes on, he comes out again, his gun is loaded |
| ...Hunt Me | `rsqtm 104`; save when "HUNT he searches a room" is said; load | "HUNT a game loaded: your trail again"; he does not walk straight at you; he goes on hunting |
| ...a fight of sides | `rsqtm 110`; save while it is on, once with you DOWN; load each | The same men on the same sides, the same points and round; they have to find you again; it comes to its end; called off, all are yours |
| ...step 316 | `rsqtm 112`; save after "LESSON over: from here on it is a real fight"; load | Still a real fight, three men; a lesson again when nothing is awake |
| ...a grenade in the air, his launcher | `rsqtm 108` and `109`; save as "NADE thrown" is said; load | It goes off once, hurts neither you nor him; the gun in his hands is the same one with the same rounds |
| Two players | Two starts on one PC, same files and same `-skill`: one with `-host 2`, one with `-join 127.0.0.1`, each with its own ini and its own `logfile`. Only the first types `rsqtm 1` (it is a server setting). Then by hand on MAP01: Against Me with each setting of Against Me Teams, the second player shoots at both sides, one of you leaves in the middle | No "out of sync" or consistency failure; the MORE lines of both logs are the same, word for word; DOWN and up again for both players; the one who leaves stops nobody |
| QuestZDoom 17.3 | `D:/DOOMWork_lanes/rig_engine/qzdoom.exe`, its own `qzdoom.pk3`, `doom2.wad`, RSQ_Controls and RSQ_Companion as built for 17.3, this folder; no Hideous Destructor, no CompanionHD | The version line in the log is 17.3's. "MORE END", no script error. SKIP 8 and 9 (no Hideous Destructor), and 2 if no gun of his has a magazine: then once more with a weapon set of the series whose guns have one. All others PASS |
| The whole series together | RS Engine, all packs of RSQ_UBQSeries in the order of its README and one weapon set, this folder last; then the same with Hideous Destructor and what goes with it | As the scenes alone; "MORE CARD" says which pack opens a menu. His toys may be used in between: a FAIL is played alone without the series before it counts |
| ...on a real map | the same files without this folder, MAP11, squad of 3, ten minutes, then the next map | No script error; three men on the next map, all yours |

**What the scenes can not say.** How it feels, in the headset least of all: 3 gives the figures of a leap (degrees a tic, how near), not whether it is too much. Whether they are clever or fair: 10 and 11 say that a fight ends, not that it was a good one. In 3 only a ball at Doom's pace. In 5 to 7 the test walks back for you, evenly, and may call the retreat itself: that he calls it by himself at the right moment is not shown. In 12 the second wave of the room's step 316 is not played. What it costs in time is testhall's scene 10, which knows nothing of sides.
