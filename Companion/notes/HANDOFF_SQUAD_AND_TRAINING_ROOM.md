# HANDOFF: the new Companion lane. Squad tactics and the combat training room

Written 2026-12-25 15:55 by the outgoing Companion lane. Repo: `presidentkoopa/RSQ_UBQSeries`, `main` at `6bdc0771b2` (15:27) when read.
**Read beside it: `Controls/HANDOFF.md`** (on his Desktop: `HANDOFFS\HANDOFF_Training_Hall_and_Break_Room.md`), the training hall's own handoff, written the same hour. Section 10 says who does what.
Every line about code below was read in the code today. What was not run says so. Ideas that are ours and not the owner's are marked OURS.

---

## 1. Start here

1. Read `Companion/HANDOFF.md` (one page), then this. `WHO_OWNS_WHAT.md` in the repo's root says which mod does what. His standing rules are in section 8: this repo has no `CLAUDE.md`.
2. Work in `Companion/` (prefix `RSQCO_`, settings `rsqco_`). The room is in `Controls/` (prefix `RSQCT_`, settings `rsqct_`).
3. `git pull --rebase origin main` before every push. Other lanes push all day.
4. **Do not launch anything yet.** Launches need his word, by number (section 8).

**The job, in his words**
- 12-24 19:56: "Can they coordinate? ... who is to say theh own the market on kickass doom engine combat"
- 12-25 14:48: "he has new features and needs another pass"
- 12-25 15:02, the room: "a floor comprised of tiny individual platforms, so the whole arena can reconfigure as we need it to. you walk in, empty floor, and then, it raises and changes into what you need it to do"
- **12-25 15:06, THE GOAL: "we will build this idea out and eventually do squad combat where we fight against out boi and his team, or with them. who knows. lots of options."**

**Where that stands**
| | |
|---|---|
| You and up to three marines against monsters | Works, on any map and in the room's last step |
| The room with the moving floor | Works on the rig. He has not worn it |
| You against Rip alone (1 v 1, Hunt Me, Against Me) | Works, on any map and in the room VERSUS |
| **You against Rip and his team** | **Not built.** Section 6 says what stops it |

---

## 2. Who is in the squad

`Companion/zscript/rsqco/mates.zs`. Squad Size (`rsqco_squad`) is 1, 2 or 3 marines, Rip among them. Default 1.

- The other two are the **same class** as Rip, `RSQCO_Marine`, with `mate` 1 or 2. Rip is `mate` 0. They are called "Marine".
- They have his walking, fighting, dodging, kicks, blades and going DOWN.
- They do not have: levels, trust, learning, gifts, the wrist camera, a retreat call, duels, hunts, grenades, gadgets, the lamp. Orders: stay and come only.
- They pass through you and through one another. Shots of yours and theirs pass through all of them (`PassAll`).
- `Muster()` runs once a second and makes or removes them.

---

## 3. The squad brain: `squad.zs`

Switch: Squad Tactics (`rsqco_tactics`, on). It also needs Thinks For Himself (`rsqco_brain`, on). Seconds Between Flanks (`rsqco_n_flankevery`, 12).

| | What they do | Alone, with you as the other man? |
|---|---|---|
| 1 | **Go round.** One goes round the side while another keeps them busy. With three, one each side | Yes |
| 2 | **Fire and move.** One changes place at a time. In a retreat they run past you by turns | Needs two |
| 3 | **One loads at a time.** Dry while another loads: sidearm. **One big one:** two or more shoot the toughest | Loading yes |
| 4 | **A door.** They take both sides, nod, and follow you in | Yes |
| 5 | **A man DOWN.** One gets him up, another stands over him | Needs two |
| 6 | **You go round.** They hold the front and draw the monsters | Yes |

**How it is built**
- `RSQCO_Field`: the floor round you, felt out in 24 unit squares, 960 units each way. Doom maps have no paths of their own. A way costs more near monsters, in front of you, and where another man already goes.
- `RSQCO_Squad`: **one plan for all of them**, one per game, in `RSQCO_Handler.squad`. `Tick(you)` runs once a tic: how it lies, the floor, a man down, retreat, your flank, going round, doors, loading, the big one.
- Each man has a part, `sqRole`: GO 1, SIDE 2, HOME 3, HOLD 4, DOOR 5, HELP 6, GUARD 7, RUN 8, REAR 9. `SqTake` gives one, `SqLeave` ends it, `SqMove` walks it, `SqFree` says whether he can take one.
- `cutoff.zs` uses the same field to cut you off in a hunt.
- Files it stands on: `brain.zs` (danger, who sees whom), `place.zs` (where he stands), `signals.zs` (nods, laser, retreat), `rival.zs` (hunting you). Overview: `notes/BRAIN.md`. Sources: `notes/SELACO_SQUADS.md`, `notes/PARTNER_REPORT_2.md` A2 (Days Gone).

**Proved on the rig (squad5, 12-25 03:20), every line passed:** alone he goes 89 degrees round; three take a side each; never two loading; the baron had two or more on it the whole time; an opening and a real shut door taken; a man DOWN up again after 221 tics; the front held while you went round.
**Cost:** 0.04 to 0.08 ms a tic, 1.65 at the most, on the rig's machine. Not measured on his PC.

**Known and still so**
- Two of them share a spot for a moment when they run after you (about 10 of 100 of the time).
- A squad of two was never run. Only one and three.
- Never seen: the headset, frame rate on his PC, a whole map played.
- Every number in `squad.zs` is this lane's own. How it feels to him comes first.

---

## 4. The training room: SQUAD TACTICS, room 31

Map `RSQCLASS` in RSQ Controls, in Rip's wing between TEAMWORK and HIS TOYS. Built by the Avatar lane, 12-25 15:27.

**How he gets in:** RSQ Companion's menu, Go To Rip's Rooms, takes him to ORDERS (room 24). Then through HIS GUNS and TEAMWORK. The small SKIP button on the right of each room opens its door.
For a test: set `rsqct_goto` to 31 in the Tutorial, and you are put in the room.

### The floor
19 by 15 platforms, each 64 square. A shape is a drawing in letters, **in the script, so a new shape needs no new map**: `room_rip.zs`, `ArTo(n)`, `SHAPES`.

| Letter | Height | |
|---|---|---|
| `.` | 0 | floor |
| `a` `b` `h` | 24, 48, 72 | steps up |
| `l` | 40 | cover you shoot over |
| `c` | 64 | crate |
| `w` | 128 | wall |
| `p` | 192 | pillar |

- **The first 19 letters are the SOUTH row**, where you come in. So the text reads upside down against the map.
- It changes as a wave from the middle. A platform somebody stands on waits for him, up to 140 tics, then is left out.
- When it settles, Controls says so (`RpSet("floor")`) and the marines forget the old floor. Any new code that moves the floor must do the same.

Shape 5 and shape 6, north at the top:
```
...................     ...................
...c...........c...     ...................
...................     .....wwwwwwwww.....
...................     .....wc.....cw.....
...................     .....w.......w.....
...................     .....w.......w.....
....lll.....lll....     .....w.......w.....
...................     .....w.......w.....
..ll...........ll..     .....w.......w.....
...................     .....wwww.wwww.....
......l.....l......     ...................
...................     ...................
...c...........c...     ...................
...................     ...................
...................     ...................
 5: a man down           6: the doorway
```

### The seven steps
| Step | Shape | What | Passes when |
|---|---|---|---|
| 310 | 1 | He goes round | he has arrived, then they are dead |
| 311 | 2 | You go round | the front was held, then they are dead |
| 312 | 3 | Three marines, one each side | two have arrived |
| 313 | 4 | Everybody on a Baron | it is dead |
| 314 | 5 | A man DOWN | another got him up |
| 315 | 6 | The doorway | you went in |
| 316 | 7, then 8 | A real fight, two waves of nine | all dead |

Seven steps is the most that is sensible on one board. `RipBegin` sets a step up. `RipSee` says whether it is done. The words on the boards are in `tools/classroom/room_rip.py`.
**A step that does not come off is passed quietly after about 50 seconds**, so nobody gets stuck. In a test, look for `did not come off` in the log before calling it a pass (`rsqct_training_debug 1`).

### How the room talks to Rip
Through `RSQCO_Service`; his side is `lessons.zs`.

| Controls asks | Rip's side |
|---|---|
| `"set" "squad" n` | so many of them in here, whatever the menu says |
| `"set" "plan" n` | only this now: 1 go round, 2 hold, 3 big one, 4 man down, 5 door |
| `"set" "mate.down"` / `"mate.up"` | put one DOWN / get him up |
| `"set" "floor"` | the floor has changed |
| `"n" "round"`, `"round.yours"`, `"big"`, `"door"`, `"helped"`, `"men"` | how many times it has happened |

`HallTactics()` is true only in room 31. `HallHis()` is all of Rip's rooms. Use `HallHolds()`, not `InHall()`, for what the hall holds back.

---

## 5. Three faults of the room, found by reading today. NOT FIXED, NOT RUN

These matter before any team fight, because the room does not yet show the squad as it is on a map.

1. **He does not choose where to stand in there.** `place.zs` line 765, `StandMove`, returns at once when `InHall()`. So in the room no marine picks a place beside you, and "one moves while the others shoot" never happens: that rule is only asked from `place.zs`. The room's own board promises it.
   Likely mend: `InHall() && !HallTactics()`.
2. **Nothing can hurt a marine in there.** `marine.zs` line 253 returns 0 for any damage in the hall outside a duel, line 1602 makes him not shootable, line 138 lets monsters' shots fly through him. So in the "real fight" no marine can go DOWN.
3. **You cannot lose either.** In step 316 god mode is off, but your health is put back to 100 every tic (`classes.zs`, `RipBare`).

2 and 3 were right for lessons. For a fight with sides they need another rule: ask him (section 7).

---

## 6. "Against our boi and his team": what stops it in the code today

| Where | What it says now |
|---|---|
| `squad.zs` 314 | The squad brain is **off** the moment Rip is against you (`!r.NotYours()`) |
| `hunt.zs`, `duel.zs`, `rival.zs` | Only Rip duels and hunts. `RivalTick` runs for `mate == 0` only |
| `marine.zs` 914 `Hostile` | He can only be hostile to a monster, or to you in his own duel. Never to another marine |
| `brain.zs` `BnSenses` | Knows monsters only (`bIsMonster`), within 1024 of **you** |
| `marine.zs` 133 `CanCollideWith`, `mates.zs` `PassAll` | Marines pass through each other, and shots pass through them all |
| `marine.zs` 251 `DamageMobj` | Only a monster, or you in a duel, can hurt him |
| `squad.zs` `RSQCO_Squad` | One plan, one list of men, and "you" is always the friend it is built round |
| `mates.zs` `MT_MOST` | At most two besides Rip |

By the code, if you pick Against Me with three of them, Rip turns on you and the other two stay yours with no squad brain. Not run.

### A way to build it (OURS, not his word)
Each step can be shipped alone.

1. **Mend the room** (section 5), so what is practiced there is what happens on a map.
2. **A side for each marine:** `sqSide`, 0 yours, 1 theirs. One function, `Foe(a, b)`, answers "are these two against each other", and the six places above ask it. With everybody on side 0 nothing may change.
3. **Their own plan.** A second `RSQCO_Squad` with its own men. `Tick(PlayerPawn you)` reads you for place, health and pace, so it needs a leading man instead: for their side, Rip. Their foes are you and your marines.
4. **What they know of you must be fair.** Rip's hunt sees and hears for itself and is only given old hints (`rival.zs`). The others must do the same, or share what one of them saw. The plan may not read your place directly.
5. **Points first, not blood.** VERSUS already does it: `"set" "play"` makes a duel that hurts nobody. A man out of points goes DOWN; his side may get him up; a side with nobody standing has lost.
6. **In the room:** after step 316, a choice of WITH THEM or AGAINST THEM, and shapes that are the same from both ends. Shapes 7 and 8 were drawn for monsters from the north.
7. **Then on maps**, through Against Me.

**Watch:** each marine is 18 models and a thinking brain. More than three at once was never run or measured on his PC.

---

## 7. Ask him first. As cards, never as a list in chat ("need questions as cards")

1. **Sides:** you alone against all three; you and one marine against Rip and one; or both, he picks at the door?
2. **Damage:** points that hurt nobody, or real damage and DOWN?
3. **Where first:** the training room only, or Against Me on any map too?
4. **"With them"** in his 15:06 words: with them against monsters (works now), or with them against another team of marines?

He has also not said how the squad feels. On 12-25 12:25 his answer was "Haven't played it yet".

---

## 8. His rules that bind this lane

- **Launches are counted.** He allows a number, and only that number. One that fails to load counts. Ask on a card: why, what it checks, how long, how many.
- **"rsq controls" is never loaded in a check** (12-23: "stop loading shit that gets in the way like controls and corruption cards"). **But this room is inside RSQ Controls.** So a test of the room needs his yes to that by name.
- Code only, until he says check. Mark a commit NOT COMPILED or NOT RUN until it is.
- "stop inventing dialogue". The marines have no voice. Board words are plain instructions.
- "never invent art": from the series, his other repos or stock Doom, credited.
- "WHY ARE YOU FUCKING GUESSING": look it up or measure it. Mark your own numbers.
- Nothing that shakes, turns or moves his view. No new keys. He never types in the console. It must work on a flat screen too.
- What he asks for is on by default. New settings go to Test and Debug, with a tip on every row.
- Selaco: study only. None of its code or files in this public repo.
- No subagents without asking, with a count and a cost.
- Commit and push all the time, and say what was pushed and where. `Companion/HANDOFF.md` stays one page.
- Deliver to `Desktop\RSQTEST`. Never his rotation folder, never `D:\SteamLibrary`.

---

## 9. Testing it

**Before asking for a launch** (from the repo's root, no engine needed):
```
python3 Companion/tools/zsyntax/zsyntax.py Companion/zscript Controls/zscript Companion/tools/testsquad
python3 Companion/tools/zsyntax/names.py <changed files> -- Companion/zscript
python3 Companion/tools/nameclash.py
python3 Companion/tools/bigfuncs.py
```
They do not see a wrong type, or a file that nothing includes. `body.zs` `Pose` is near the engine's limit (243 of 256): do not add to it.

**The squad on a map, without RSQ Controls:** `T=testsquad bash Companion/tools/testnext/next.sh <name>`. Thirteen scenes, one launch. `Companion/tools/testsquad/make_room.py` makes its room.
**The room itself:** `tools/classroom/rig/play.sh`, the hall lane's, made today for the packs of today. (`run.py` beside it is older and points at Freedoom; his rule is the real `doom2.wad`.) From that lane: `wait 70` before the first command; `netevent rsqct_class_step` passes a step of Rip's rooms; a console script past some 4,000 letters is cut off without a word. They saw all seven steps to the end on the rig. Fault 1 of section 5 does not show in that: the steps still pass.

**A new cloud machine lacks these. Get them first:**
- `doom2.wad`: his PC, `E:\DOOMWork`. Never into a repo.
- The engine for the rig: `tools/rig/bin` and `tools/rig/PINS` together in `/home/claude/rigdata/rig`. The run scripts are now in `Companion/tools/rigdata/`; copy them to `/home/claude/rigdata`, with folders `logs`, `shots` and `pk3` beside them.
- The engine's source for `zsyntax`: repo `presidentkoopa/dxr`, in `/home/claude/dxr`, or set `ENGINE=`.
- A weapon pack: `next.sh` asks for Vanilla Doom VR **0.99.10**, which is no longer on his Desktop. `WEAPONTEST` has **0.99.16**. Give it with `REAL=<full path>`. The squad was not run with 0.99.16.

**What today's seven launches taught** (four were spoiled by the test, not the mod):
- Read each scene tic by tic, tic 0 included. One scene started him at 0 and called him back at 1.
- After any edit of a test, print the whole scene and read it. A comment in the middle of a line swallowed the code behind it.
- Put everybody back in place just before the moment you measure.
- The scene most likely to stop the engine goes last.
- Read the tested thing's own code for a distance at which it sleeps.
- What looks at a map must wait until the map is laid out. In this room, until the floor has settled.

---

## 10. Who else works here

- **The training hall lane** is new too, and its handoff names this same room as its own: "above all its new arena". **Two lanes, one room.** His word to this lane at 15:36 was squad tactics and the training room. Until he says otherwise, a split that keeps both out of each other's files (OURS):

| Companion lane | Training hall lane |
|---|---|
| How the marines think, move and fight: `squad.zs`, `mates.zs`, `place.zs`, sides | The map, the floor's machinery, boards, lights, the other rooms |
| `lessons.zs`, `hall.zs`: that handoff says it needs these two. Tell them before a change | `room_rip.zs`: `ArTo`, `SHAPES`, the steps. Tell this lane before a change |
| What a team fight needs of the floor: say it in a message he can copy | Moving `ArTo` and `SHAPES` into a file of their own, for a second arena |

  Fault 1 of section 5 is this lane's. Faults 2 and 3 touch both. **If he wants one lane to have all of it, ask him on a card, first.**
- Only one lane at a time may rebuild the hall's map.
- **`tools/classroom/gen_classroom.py` has no help switch: any start of it rebuilds.** It deletes and redraws the hall's pictures, some six minutes for all. `--board=31` redraws one board. It wants the OTEX folder as its first word (`OTEX_1.1_PK3.zip` is in his `WEAPONTEST`). New shapes and new steps in the script do not need it.
- Changing the room means RSQ Controls and RSQ Companion ship together: `python3 tools/build_all.py Companion Controls`.

**On his PC now** (`Desktop\RSQTEST`, looked at 12-25 15:40): Companion and Controls have the same sizes as the 15:27 build with this room, and Arcade Systems, Gun Bonsai VR and FX Lab Hits match `main`. He can play it today.

---

## 11. What to do first

1. Ask him the four cards of section 7.
2. Mend fault 1 of section 5 on a branch. It is one line, and it decides whether the room shows the real squad.
3. Write one check for the room: seven steps, fault 1, and `did not come off` counted as a fail. Read it through. Then ask for the launch, naming RSQ Controls. Ask the hall lane first whether they are about to launch the same room: one launch can serve both.
4. Build the sides (section 6, step 2) with everybody on one side, and prove that nothing changed.
