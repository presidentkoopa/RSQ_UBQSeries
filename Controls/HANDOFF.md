# HANDOFF: the training hall, and polish of the Break Room. Written 2026-12-25 for a new lane

You take over two things in `presidentkoopa/RSQ_UBQSeries` (branch `main`): **training systems design** (the training hall in `Controls/`, above all its new arena) and
**general polish of the Break Room** (`ArcadeSystems/`). The owner is presidentkoopa. He directs, he is not an engineer, he plays on PC VR. This page is all of the hall's notes; the Break Room's are named in part 3.

## 1. YOUR FIRST REPLY, before any code
Short, plain, bottom line first. Three things:
1. What you would do first in the hall and first in the Break Room, one line each, and what he will see differently.
2. What is missing on your side (his `doom2.wad`, a folder, a pack). Something is missing: say so and STOP.
3. One question at most, last. The ones worth asking are in part 5.

## 2. THE HALL (RSQ Controls, map RSQCLASS)
**What it is.** YOUR BODY, YOUR COMPANION, then a lobby with six gates: RIP, GUNS, HANDS, POWERS, GEAR, THE FIGHT. A room has a board with steps that turn green, a teacher (a monster, or Rip), a skip button and a
door that opens when the steps are done. 32 room numbers (0 to 31); 6 (HADOUKEN) is not in the map.

**Where it is made**
| | |
|---|---|
| `tools/classroom/gen_classroom.py` | the whole map, boards and pictures. `--board=N` redraws one board; without it all of them, some 6 minutes |
| `neon.py`, `letters.py`, `showroom.py` | surfaces, letters, the mods' models on show |
| `room_rip.py`, `room_gadgets.py` | rooms kept in files of their own. The pattern for new ones |
| `Controls/zscript/rsqct/classes.zs` | the rooms' script; `room_rip.zs`, `room_gadgets.zs`, `show.zs` beside it |
| `Companion/zscript/rsqco/hall.zs`, `lessons.zs` | how Rip behaves in the hall, and what a room can ask of him (`RSQCO_Service`: `n`, `state`, `set`, `cue`) |
| `tools/classroom/rig/play.sh` | the hall on the test rig, with the packs of today |

Build: the generator, then `python3 tools/build_all.py Controls` (and `Companion` if you touched it). They ship together.

**A new room needs all of these, or it stops with "array access out of bounds":** `NR` and every table of that length in classes.zs (NAMES, TIERS, TCOL, BODY, BODY_BD, ASK, NEEDS, NSTEP, XTRA, DEMO), `MAPORDER`,
`HA_ROOMS` in Companion's hall.zs, its BOARD and its place in ROOMS. `HA_ARMED` there is a bit a room and is full at 31. A board of 7 steps is 128 pictures: 7 is the most that is sensible.

**THE ARENA: SQUAD TACTICS (room 31), new today.** His words, 15:02: "a floor comprised of tiny indivudyual platforms, so the whole arena can reconfigure as we need it to. you walk in, empty floor, and then, it raises
and changes into what you need it to do". Built: 19 by 15 platforms, 64 square, each a sector of its own.
- `ArTo(n)` in room_rip.zs takes the floor into shape n (0 flat) and answers true once it stands. A shape is 285 letters in `SHAPES`, the south row first: `.` 0, `a` 24, `b` 48, `h` 72, `l` 40, `c` 64, `w` 128, `p` 192.
- A platform somebody alive stands on waits, and is left out if he stays. When the floor has moved, `RpSet("floor")` tells Rip's squad, or they walk by the old plan.
- Steps 310 to 316: he goes round, you go round, three marines, the Baron, a man down, a doorway, a fight of two waves with a new floor between them.
- The squad brain (`squad.zs`) is on in this one room of the hall only (`HallTactics()`).

**AFTER THE LESSON** (12-25 evening, branch `feature/arena-floors`): five lit platforms, stand on one to pick. `arena.zs`: MAZE, MIRROR (the same from both ends), SHIFTING, each drawn new every time, with a fight that grows. `arena_show.zs`: PUZZLE (gates held open by plates), MOVES (all he can do),
and the holograms (RSQ Gadgets' `RSQGA_Holo`): one overhead says what the squad does, one stands where you should. Played to the end on his PC, hidden, flat screen, by `tools/classroom/rig/testarena` (read its README). NOT SEEN: a headset. NOT BUILT: points, sides, damage to the marines, a floor for fighting from cover.

**WHERE HE WANTS IT TO GO** (15:06): "we will build this idea out and eventually do squad combat where we fight against out boi and his team, or with them. who knows. lots of options." NOTHING OF THAT IS BUILT.
- With them: near. New shapes and new waves on the same floor.
- Against them: the bigger job. Rip can fight you alone today (1 v 1, sabers, Hunt Me, Against Me: `duel.zs`, `hunt.zs`, `rival.zs`, `cutoff.zs`). His squad's plan (`squad.zs`) is written with you as the leader and monsters as the enemy, and
  in the hall nothing hurts the marines outside a duel (marine.zs). Both would have to change.
- `ArTo` and `SHAPES` belong to that one room today. A second arena wants them in a file of their own, with its corner spot and size handed in.

**State.** Rig only. All seven steps of the arena seen to the end, and one hunt in VERSUS. The arena was also looked at with the glow pack he plays with (RSQ_GlowInTheDark_FIELD_EXPERIMENTAL). The older rooms had their lessons checked with the pack that is now in `OLD/`.
NOT KNOWN: the headset, how a moving floor feels, frame rate with 285 platforms, a Quest, Rip cutting you off inside the hall, every lesson of every older room played through by hand.
Harmless red lines at start: RSQ_Companion menudef line 36 (two mods have a ReadThisMenu); hundreds from the glow pack's `gldefs.rstlmodworld` (textures of map packs that are not loaded).

**No rooms for** (his list, 12-24 17:38): Tactical Rig, Gun Cards, LaserSight, Controls, Optimization, weapon sets, FX Lab, Environment, Droplets, Texture Lights.

## 3. THE BREAK ROOM (RSQ Arcade Systems, maps RSQAR00 to RSQAR12)
**What it is:** `ArcadeSystems/README.md`, all of it, in his readers' words. **How it came to be:** `design/HANDOFF_ARCADE_SYSTEMS_2026-12-22.md` (the notes), `design/HANDOFF_ARCADE_LOOK_2026-12-22.md` (the look: read part 0, it is why he was angry),
`design/arcade_systems/LOUNGE_IDEAS_2026-12-23.md` (his ideas and his decisions, word for word). Those are dated: where they and the code differ, the code is right.

**Made by:** `tools/arcade/mkroom.py` writes the maps (13 copies of one room; `room_lounge.py`, `room_arena.py`, `room_bath.py` for its wings); script in `ArcadeSystems/zscript/rsqas/`; build with `python3 tools/build_all.py ArcadeSystems`.
`tools/arcade/onerun/run.sh` plays the whole mod in one launch. It still asks for `RSQ_GlowInTheDark.pk3`, which moved to `OLD/` today: change that line first.
**A new build of the room's map darkens every memory card save made in the old one.** Tell him before you ship one, and put map changes together.

**THE WORK LIST IS ALREADY WRITTEN:** `design/arcade_systems/CODE_READ_2026-12-24/`. Ten readers, then ten checkers who tried to prove them wrong. `check/*.md` has the corrected fix for each; where `read/` and `check/` differ, `check/` wins.
The big ones (route, passwords, gold, the hallway fight) were fixed on 12-24. For some 160 of the smaller ones no commit names a fix. **Look at the code before each: some may have gone with other work.**
| Looked up in the code today | |
|---|---|
| BAR-5 | STILL THERE (bar.zs 103): the green drink buzzes both hands |
| ROUTE-X3 | STILL THERE (continue.zs 461): every continue gives free gadgets |
| LOUNGE-6 | STILL THERE (dance.zs 125): the dancers stand still when seen from the bar |
| ROUTE-X2 | Partly mended in roomart.zs; check the tombstone and the hallway of the dead (secret.zs, fallen.zs) on a resumed run |

**What he meets first, not looked up:** the free drink can lay a bet (BAR-2); hall lights and dancers off the beat (LOUNGE-1, 2); the first room never shows dawn (LOUNGE-4); the window's light on the floor goes out when he turns his head (RENDER-7);
one press takes two things, machines sell to a full hand (CROSS-4 to 7); a bowling ball let go past the line jumps back (LANES-1); the pool table lifts him up (TABLE-1); the air hockey paddle is hard to reach (TABLE-2: mend TABLE-1 and TABLE-2 together, never one alone).
**Speed that costs no looks:** README.md there, "Speed", and `check/render.md` list A. List B changes how things look: his to decide.

**Rip lives there now:** he plays air hockey and pool with you (`Companion/zscript/rsqco/seats.zs`, `RSQAS_SeatService`), his guns lie on the bench, he sits, drinks, dances (`lounge.zs`). Move a table or a seat and he has to be checked with it.
**Waiting on him, not to be built:** Special Stages, Inside The Gun, monsters with routines and talk, a random fourteenth drink. The highway outside the window is HIS to design.

## 4. HIS RULES
- **Answer his question first.** Short and plain. No file names, no jargon, no brackets full of numbers.
- **"no invented art or sound, take from the repo"** (12-24 17:35). Pictures made out of his own models, poses and surfaces are fine: "nothing like you create out of thin air with no resources".
- **Launches are counted.** "structured, planned runs that intend to accomplish a lot in one go". Ask before the first one, say how many and how long. Say "ran on the rig, not in a headset". Never "tested" for what you did not look at.
- **Missing file or folder: tell him and stop.** Freedoom does not count. Never commit his wads or other people's mods. Never start the game on his PC.
- **Agents:** he allowed them for reading code and building rooms, up to 10. Ask again if it is something else.
- No combat in the lounge "just the duel". No numbers or settings on the player's menus unless a player would change them; the rest goes to Test and Debug. He never types in the console.
- Packs keep their real names. Finished packs go to `Desktop\RSQTEST`; list the folder first, he takes things out of it on purpose.
- Other lanes push all day: fetch and rebase before every push; when only a built pk3 collides, build it again from the merged source.
- Not yours: `Avatar/` (its own lane), the weapon sets (Forge 2), Rip's brain (`Companion/`, but for `hall.zs` and `lessons.zs`, which the hall needs). A fault there: say it, do not mend it quietly.

## 5. WORTH ASKING HIM, one at a time
- After he has worn the arena: does a floor rising around you feel right, too fast, too much?
- Squad fights: with Rip's team first, or against them?
- Do the bar's drinks work in the hallway fight, or wait for the map after it? (open since 12-24)
- The Break Room's smaller faults: all of them in one build, or the ones above first?

## 6. WHAT COST TIME, so it does not again
- A rig script past some 4,000 letters is cut off without a word: the run just stops. A program left in the background dies with the command that started it.
- `wait 70` before the first command in the hall. `rsqct_goto <n>` starts in a room; `netevent rsqct_class_step` passes a step of RIP's wing.
- Platforms sit on the map's 64 grid (a wing's middle is x 12000, so 19 columns, not 18). Rip's own route-finding stuck on such corners until today (`squad.zs` Feels).
- Rip's men leave you the last shot. A lesson that waits for a kill waits for YOU; a script that never aims up at a monster on a platform waits for ever.
- Names in ZScript ignore case, and may not be keywords. `Companion/tools/zsyntax/zsyntax.py Controls` reads every file with the engine's own grammar in seconds; it wants the engine's source at `/home/claude/dxr`.
- Overwrite this page when you stop. One page, 150 lines, no second one.
