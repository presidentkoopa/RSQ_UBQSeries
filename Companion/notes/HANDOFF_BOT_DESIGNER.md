# Rip Van Tear: a handoff for a co-op bot designer

Written 2026-12-29. For somebody who builds co-op bots and has never seen this one. It says what he is, how he decides, what the tests showed, what I got wrong, and what is still open.

**What he is.** A second marine who goes through Doom's own maps with you, in VR or on a flat screen. You can have up to three of them. He is a GZDoom mod in ZScript, about 30,000 lines in 82 files, most of them extending one actor class. Doom maps give a bot nothing: no navigation mesh, no cover points, no scripting. Everything he knows of a level he has to work out himself.

**How far to trust this.** Each claim below is marked **[measured]** (a number from a game), **[seen]** (happened in a test, not counted) or **[built]** (written and compiled, never played). No human has played the newest version. How he *feels* in a headset is unknown.

## Where it is
Repository `presidentkoopa/RSQ_UBQSeries`, branch **`companion-engine-hands`**, folder `Companion/`.

| Read | For |
|---|---|
| `zscript/rsqco/marine.zs`, `Think()` | The order of everything he does. Start here |
| `brain.zs` | How bad is it, whose monster is whose, which one first |
| `place.zs` | Where he stands |
| `squad.zs`, `tacsquad.zs` | Working together, and cover |
| `tacmind.zs`, `tools/engine_tacmap/` | Knowing the level: the script version and the engine version |
| `rival.zs`, `sharprival.zs`, `sides.zs` | Playing against you |
| `notes/TEST_PLAN.md` | What passed, what failed, how it is tested |
| `notes/BOT_MINING.md` | What six open source bots do, with file and line |

The head of each file says what it does, why, and where its numbers come from.

## The rules he is built on
These came from the owner, and they shape more than any algorithm:

1. **He is a partner, not a better player.** In an easy fight he holds back: at most about a third of recent kills, slower fire if you are not fighting, and a monster you have hurt is left for you to finish. When the fight turns bad all of that switches off.
2. **He never hurts you and never blocks you.** Nothing that explodes is fired where it could reach you. He keeps out of your line of fire and steps back when you walk at him.
3. **You should see what he is thinking.** His head turns before his gun. He nods before the squad moves. There is no voice, so the body has to say it.
4. **Against you he may not cheat.** In a hunt he gets a hint of where you were, never where you are. His aim settles over time and suffers when you cross his view.

## How he decides
**One ordered list, with scores inside it.** `Think()` runs top to bottom each tic (35 a second) and the first thing that takes him wins: being down, helping you up, a duel, dodging, fighting, retreat, gestures, melee, then following you. There is no behaviour tree. That has been easy to debug, and the cost is that each new behaviour must be placed by hand and must ask who else has him.

**Danger is one number, 0 to 100.** Roughly: how long would you live if you stood still? It rises at once and falls slowly, and gives four bands (easy, working, hard, falling apart). Almost everything reads the band: how near he stays, whether he spares your kills, when to retreat. If you copy one idea, copy this one.

**Every awake monster has a claim, 0 to 1:** how much it is *yours*, from where you aim, what you hurt and where you walk.

**Where he stands is scored.** Places beside you are scored without any line checks, then only the best few are tested, one a tic.

**The squad has one plan and gives out parts:** go round, hold, load, take a door, help a man up, watch an exit. One man moves at a time while the others shoot, one loads at a time, and never more than half are hidden.

## Knowing a level nobody prepared
Both versions answer the same questions: where can I walk, what rooms are there and what are the ways in, what hides me from whom, who has claimed which spot, where was somebody hurt.

- **Script version** (`tacmind.zs`): feels out the floor from where you stand, 24 units a square, a few squares a tic.
- **Engine version** (TacMap, C++): works out the whole map in the background. On the test map: 12,561 cells ready after 311 tics, worst tic 5.8 ms, then 0.08 to 0.2 ms a tic **[measured, on a busy PC]**.

He asks the engine by name at run time. If it has no answer to give, the script version takes over, so one file runs on both engines.

**The same on every machine.** In a co-op game all machines must reach the same answer on the same tic. So work is counted in pieces and never in milliseconds, ties are broken by index, and there is no randomness and no order that depends on memory.

## What I learned the hard way
| I did | What happened | Do this instead |
|---|---|---|
| Asked for cover that hides him from everybody | Against a crowd it hardly ever exists, so he stood in the open | Allow a few to see him, never the most dangerous one. Take the best spot, not the first that passes |
| Accepted a spot that hides him from the worst shooter | One man stood there in plain view of the rest for the whole fight | Cover is something he can get *behind*: he needs something to duck under or a corner to step round. Anything else is a last resort |
| Checked only the middle of his body | His shoulder stuck out and was hit | Check both edges as well |
| Let him judge his cover only by what he could see | Behind good cover he sees nobody, decided the fight was over, and left. Better cover made him leave sooner | Remember who was there for a few seconds |
| Measured walking distance from room centre to room centre | He refused cover right beside him | Measure from him to the spot |
| Dropped a path the first time a straight-line check failed | He gave up five tics after setting out, because he had been strafing while the path was worked out | Look twice, and give up only if he is getting no nearer. After the change he reloaded out of sight for 69 of 69 tics, up from 0 **[measured, one go]** |
| Left a man who was down beside the player to the player | If you did not help him, nobody did, for all of his 20 seconds | Your turn first, for 5 seconds, then theirs **[built]** |
| Gave a rocket no credit for hitting a crowd | He shot ten monsters one at a time | Count what stands inside the blast |

## Testing him
More of my mistakes were in the tests than I would like. All of these happened:

- **A pass that proves nothing.** "He stands still to aim" passed, but he also stood still with the feature off. Always run it both ways, and have a third result: *nothing shown*.
- **Two rounds decide nothing.** Three men in cover were out of sight 15% of the time in one round and 45% in the next. The plan now asks for eight pairs from the same start, and "better" means better in seven. **No comparison has been run that way yet.**
- **One test leaks into the next.** A shot still in the air killed the monsters of the next scene.
- **Asking too late.** He found the monster and shot at it for five seconds. The test only asked at the end, when it was out of sight again.
- **Reading is no substitute for a compiler.** A careful second reading passed code that had six simple type errors in it.

He writes a line to the log for every decision, with the reason ("he leaves it: none of them shoots"). Nearly every fault above was found by reading that log, not by watching him.

## Where he stands today
**Works in tests:** choosing and firing twelve different guns; no harm to you from his explosions; looking for and finding a monster that hid; taking cover alone; cover beside you when you stop; reloading out of sight in a 1 v 1; searching a room by its ways in; falling back with one or two men.

**Speed:** three marines cost 0.8 ms a tic together, the worst tic 3.4 ms **[measured this morning, on a busy PC, a few changes before the newest version]**.

**Open:**
1. Three men fall back and the third finds no cover (twice out of twice).
2. One marine with you against two: once it was won in 77 seconds, once nobody won in two minutes.
3. All three against you: you lose in 3 seconds. That is no fun and needs a design answer, not a fix.
4. Going in by another door has not been seen on the engine version. The test room is one open floor.
5. Not tested on the newest version: real maps from start to end, saving in a fight, two players, the headset.

## Where I would like your opinion
1. **Three against one.** How do you make a squad that hunts the player dangerous but beatable? Fewer shooting at once, worse first shots, or slower to agree on where you are?
2. **Cover costs damage.** Alone he deals as much from cover or more. Three together dealt about a quarter less in the one test there is. Is that a price worth paying for a partner who looks clever?
3. **Holding back.** Is limiting his share of the kills the right way to keep the player the hero, or does it show?
4. **The ordered list.** Would you move 82 files of behaviours to a scored or planned system, or leave what can be read from top to bottom?

## Credit
Ideas and numbers, no code, from YaPB, ReGameDLL_CS, TDBots, ZetaBot and Quake III's bots, and from how Selaco, F.E.A.R. and Days Gone are described. File and line are in `notes/BOT_MINING.md`, `notes/SELACO_SQUADS.md` and `notes/PARTNER_AI_SOURCES.md`. Who made the models and moves is in `CREDITS.txt`.
