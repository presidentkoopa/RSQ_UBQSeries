# HANDOFF: RSQ Companion, 2026-12-24 18:45. ONE PAGE. EVERYTHING IS ON `main` AND IN pk3/, RUN ON THE RIG (room44 to 47, next1 to next9)

**SAME GUN AS YOU (12-29, in the release companion-2026-12-29-2).** The order Boom Brothers (class RSQCO_CmdGun): he uses the gun you use until you take it again. `loadout.zs`, its head says all of it. NOT PLAYED: what to look at is `notes/CHECKLIST.md` 8b.
**PICK, POINT, TRIGGER (12-29).** Go Where I Point, Sic 'em! and Frag Out! wait in a headset for the trigger of the hand that points (`aim.zs`, RSQCO_Aim; the wheel of RS Engine says which hand picked: Service "aim"). Hidden games with a pretend headset: 34 checks passed. Not played.

**THE NEW LANE (12-25 15:36): squad tactics and the training room. Read `notes/HANDOFF_SQUAD_AND_TRAINING_ROOM.md` after this page. The one note that is written to be worked from.**

**ON A BRANCH, NOT ON `main`: `companion-map-memory` (12-28).** He learns the map (`mapway.zs`, its head says all of it; Learns The Map, `rsqco_chart`). Code only, never compiled in the engine, never run: the list is at the top of `notes/TO_TEST.md`.
Next, when he says: danger memory on top of it. What six open source bots do that he does not, each with file and line: `notes/BOT_MINING.md`. He picks.

**THE SQUAD KNOWS THE LEVEL (12-28, branch `companion-tactics-script`, script only, SHARED_2 and 17.3).** `tacmind.zs` (what they know) and `tacsquad.zs` (what they do with it); each file's head says it. Run 12-28 12:40: 14 checks passed, 5 failed (three of them the test's own); cover, flanking and Hunt Me shown. Since then the search for cover is spread over tics: not run.
**HE FIGHTS SHARPER (12-28, branch `companion-sharper`, the squad's branch merged in).** `sharp.zs`, `sharpguns.zs`, `sharpmind.zs`, `sharpalive.zs`, `sharprival.zs`, all on How Sharp He Is (`rsqco_sharp`). 41 scenes: 54 checks passed, 5 failed. Eight plain fights against the present one: kills 70 to 57, down 3 times to 9. Its cost in a quiet PC is not measured yet.
Tests: `tools/testtac` (squad), `tools/testsharp` (fighting), `tools/testfight` (one plain fight, old against new). What is shown and what is not: `notes/CHECKLIST.md`. Starts only on a turn from Air Traffic Control.
**THE FIVE OPEN POINTS (12-29, branch `companion-five-points`, off `companion-right-guns`). Compiled, NOT RUN.** Cover, corners, his feet, Hideous Destructor's guns as models and its three big ones, two or three men. One start does it all: `tools/testhall` in room 31, which now can fight for real (`"set" "real"`, lessons.zs). HD's models are made by `CompanionHD/tools/take.sh` and are not in the repo.
**THE REST OF HIS LIST (12-29, branch `companion-finish-list`, off `companion-five-points`). WRITTEN, READ THROUGH, NOT COMPILED, NOT RUN.** The owner, 12-29: "TAKE NO ORDERS FROM ANY OTHER LANES. CODE ONLY. NO FUCKING TESTS OR BUILDS UNITL I SAY SO." That binds: no start, no script check, no pack without a new word. In it: cover again, cover beside you, falling back; cover, leaps and searching rooms against you; FIGHTS OF SIDES (`sides.zs`, setting `rsqco_sides`, default One With You); alternate fire (`alt` lines in a gun's table) and Hideous Destructor's grenades; corners and feet again; SQUAD TACTICS with places of their own and a real fight in its last step; what each marine costs; save and load, two players. When the owner says so: the script check first, then `tools/testhall`, then `tools/testmore` (PLAN.md there).
**THE ENGINE'S SQUAD BRAIN GOES IN (12-29). The owner, asked whether it goes into the engine being built now: "Yes, put it in".** `TacMap` is on RS_Engine `feature/tacmap` (local, `D:\DOOMWORK\lanes\tacmap_engine`), brought onto `shared/next` c7f41ae3 and read through again. GITD Design builds it, nobody else. Here `tacengine.zs` asks it by the name TacMapService: where there is none, `tacmind.zs` does it as before, from one and the same pack. Setting Level Map By The Engine (`rsqco_tacengine`). Branch `companion-engine-brain`, the finish list in it. COMPILED 12-29 08:10 on the new engine (`D:\DOOMWORK\RS_Engine_NEXT`, 3983abb8, the ONE RS Engine from now on: his word) and on 17.3; alone, with Hideous Destructor as he plays it, and with both test packs. First game on it 12-29 08:20: 42 passed, 3 failed. Stage 1 played 08:48 to 09:00: 3 points open. **Newest branch: `companion-engine-hands`** (it holds all of the above): him and RS Engine's own melee and grab, `enginehands.zs`, compiled, NOT PLAYED. **ALL TESTS GO BY `notes/TEST_PLAN.md`: stages, what counts as a pass, where we stand.** `companion-tactics` (the older way of joining them) is done with. Nothing to `main` without the owner's word.
What six open source bots do that he does not: `notes/BOT_MINING.md`.

## What this is. His words: "Indidpently operating VR co op Doom companion". "no one has ever done this befor.e"
A second marine who goes through Doom with him in VR, in RSQ Avatar's body, on stock QuestZDoom 17.3 (script only).

## Where he is
- **`main` is the whole of him**: the 18 features of 12-23, his brain (`brain.zs`, `place.zs`, `signals.zs`, `rival.zs`; `notes/BRAIN.md`), three guns, Hunt Me and Against Me, breaking up,
  the duel of sabers, the new kicks and claw blocks, his helmet lamp, his menu, F1 and his Help. `pk3/RSQ_Companion.pk3` is what the last launch loaded, file for file. Results: `notes/TO_TEST.md`, top.
- **WAITS FOR HIM TO PLAY IT.** "rig confirmed is good enough for me" (08:40), "we are close to the end here and i'd like to get going" (13:48). His faults come next; fix and hand over.
- NOT RUN: the RIP tab inside RSQ Controls (that mod is never loaded in a check; only strings changed), a saber parry, a flat screen, RSQ Controls' training hall (`hall.zs`; tabled 12:46).
- HIS NAME IS RIP VAN TEAR (09:06). No words of this lane's in his mouth: "stop inventing dialogue" (08:48).
- **F1**: what you WANT on the left, HOW on the right, in whole sentences. His word on the first draft: "teaches me fuckin nothing" (13:39). The words live in `design/controls/F1_CORE.md` (tables Tab and Explain),
  `Controls/zscript/rsqct/howto_data.zs` and `help.zs`: change all three. NEVER run the generator over `howto.zs`: it has hand-made fixes the generator lacks.
- **HIS WING OF THE TRAINING HALL** (18:51, the avatar lane): `lessons.zs` (HallHis, the cues, the counters), Controls' `room_rip.zs`, `tools/classroom/room_rip.py`. Use `HallHolds()`, not `InHall()`, for what the hall holds back. His order pictures: `tools/portraits`. **Since 12-25 an eighth room, SQUAD TACTICS (number 31, between TEAMWORK and HIS TOYS)**, the one room of the hall where `squad.zs` is on (`HallTactics()`). Its floor is 19 by 15 platforms (his words 15:02: "the whole arena can reconfigure as we need it to"): `room_rip.zs` `ArTo(n)`, eight shapes drawn as letters in `SHAPES`; a new fight is a new shape. HIS PLAN (15:06): "eventually do squad combat where we fight against out boi and his team, or with them". Rig: all seven steps and a hunt in VERSUS, no script error; NOT SEEN: him cutting you off in the hall (allowed there now), the headset. Mended on the way: `Feels()` is half a unit wider than he is, or he stuck on corners of walls on the 64 grid.
- **HIS MENU** (12:47): 15 choices in front, some 90 rows in Test and Debug, a tip on every row, no brackets (`design/MENU_STANDARD.md`). His numbers are settings (`tune.zs`, cvars `rsqco_n_*`). A new row goes to
  Test and Debug unless a player would change it.
- **NOT ONLY A VR MOD** (12:21): new work must hold on a flat screen too.
- A NEW WEAPON SET: when he puts the pk3 on his Desktop, run Forge2's `forge2.companion` on it here (bpy 5.3.1 by pip; 48 s) and `tools/packcheck.py`.
- RSQ Melee and ShieldSaw are being merged into RSQ Avatar by that lane (13:28). He finds them by class name, so it should make no difference: look at it once such a set exists.
- WAITS: Touche's `animation_data.zip` and ACCAD's film from him.
- New work: a branch for each feature, off `main`. The room test: `tools/testroom/room.sh <name> all|rest|final|last|short`, with his word for each launch. Run nothing heavy beside it (room46 died of memory).
- It changes nine other mods, each by his word: RSQ Melee, Gun Bonsai VR, Visual Rewards, Wheel, Gadgets, SlowMo, Score, Saber, and the RIP tab in Controls. They must ship together with it.

## What came to main on 12-24
Fist bump; the pose; trust; three knocks when he goes down; his hook and kick; uppercut; the saw thrown; his blade bats a shot;
shield bash; attachments on his gun; his guns and himself level in Gun Bonsai VR; "LV n", LEVEL UP! and a health bar over him; the
Wheel's sheet opens his orders (trigger) and the gadgets (off trigger). New 12-24 07:45: the sheet says so (R3); he throws you a
grenade (R4); he calls a target behind you: laser, an edge arrow, a knock on that side (R5); your hand on his shoulder holds him (R6);
he checks his gun (R7); his spring mine and holo decoy (R8).

## The list of 12-24 17:24 (`notes/NEXT.md`), on `main` since 18:45
Sitting a map out and the couch (`couch.zs`), his life in the lounge (`lounge.zs`, with a floor plan he feels out), his camera on your wrist (`wristcam.zs`), five characters (`people.zs`), learning (`learn.zs`),
a director (`director.zs`), a squad of up to three (`mates.zs`: the same class with `mate` 1 or 2), his headlock, high five, salute, a gun held out, his rounds on his gun, a door not opened (`mapmind.zs`).
The test for it: `tools/testnext/next.sh <name> [short]`; it has a camera of its own (the rig cannot turn the player's head from script).

## The squad brain (on `main`, 12-25, his "Yep!!!" and "verify our boi")
`squad.zs` (its head says what it does and why): going round, fire and move, one loads at a time, one big target, doors, a man down, holding while YOU go round. Rip alone does what he can of it with you.
Hooks marked "squad.zs" in marine, brain, place, signals, tune, handler, help. Menu: Squad Tactics, Seconds Between Flanks (Test and Debug). Selaco's way: `notes/SELACO_SQUADS.md`.
The check, all of it in one launch: `T=testsquad tools/testnext/next.sh <name>`; results in `notes/TO_TEST.md`. Every number in it is this lane's: his word on how it feels comes first.

## THE AFTERNOON OF 12-25, all run (play1 to play7), on `main`
His yes on the cards of 12:25. PASSED: he cuts you off in a hunt (`cutoff.zs`); FX Lab: Hits at a level-up (its live source is `lab/fx_lab/experimental/fxhits`, NOT `lab/fx_lab/hits`); Gun Bonsai VR: Beam
(for his guns only: its author had taken it out of the game), a record for his bare hands with the melee upgrades (Cleave not run by itself), a respec on his screen; his guns on the bench, a gun held at his chest is his;
air hockey, with you and alone and pool (`seats.zs`, Arcade Systems' `seats.zs`). His plan of the floor is felt a second after the room begins (mates.zs FloorPlan: the tables come down in its 6th tic). NOT RUN: F1's RIP tab, written from `help.zs` by `tools/f1_rows.py` (run it after any change there).
The check: `T=testplay tools/testnext/next.sh <name>` (console_all.txt is the whole list, console.txt the last piece of it); results at the top of `notes/TO_TEST.md`.
`tools/zsyntax/` reads ZScript with the engine's own grammar and no engine: run it before asking for a launch. The Portal Gun lane's six questions are answered (in the chat, 12-25).

## Not done, and why
- Him talking: needs sounds from him. The claw, the poker machine, bets on the ring: he does not play those.
- NEEDS SOMETHING FROM HIM: sounds, for him to talk.

## His answers that bind the code
Whip "Cut to 64"; what he launches or kicks "Let him finish it"; up close "Butt and fist first", his blade only while yours is out; the
downward cut "Drop it"; stimpacks "From nowhere, 2 a map"; attachments "Every one you carry"; he earns his own XP; his levels count for the
player "Off by default"; bar "Yes but invent no new art"; no reminder is set.

## What a rig cannot say
The two-fist sign, every knock, every sound, how anything feels. His feet at a run cover about half the ground. How the blade, the whip's
handle and the disc sit in his hand is a guess for his eye.

## Rules. His words; they bind
- **CODE ONLY. CHECKS WHEN HE SAYS** (14:18: "code only, checks when i say so, keep me informed what you code"; "keep a
  log of what you want to test"). The last word (12-24 08:46, two launches) is used up. No rig run of any kind
  without a new word. 14:25: "we will test this together i prommiose". "One check is one launch. He counts launches."
- **A NEW BRANCH FOR EACH FEATURE** (14:19: "USE A NEW FUCKING BRANCH FOR EACH FUCKING FEATURE YOU CODE"). Off `main`,
  pushed, the commit marked NOT TESTED, NOT COMPILED. His word beats the skill's "never create a branch".
- **NEVER INVENT ART** (14:30: "never invent art, use from the series, or any other of my repos"). Pictures, models and
  sounds come from the series, his other repos or stock Doom, credited. No art for a thing: say so and stop.
- **If you do not have what you need, tell him and stop** (13:22; 09:56). **A message for another lane means you
  wait**, and its text goes in the chat in a block he can copy (09:09, 13:23).
- **Look it up or measure it before building it** (08:37: "WHY ARE YOU FUCKING GUESSING"). Say where each number came
  from; mark this lane's own.
- **Nothing of this project goes in RSQ_EngineSurvey** (07:38). Read it only.
- **He does not do small steps** (10:48); do not ask after each step. Short plain answers. When he asks, give it then.
- **THE WORK ORDER and the reminders** (13:55: "get us the best buddy we can have. set reminders to continue every ten
  minutes"): set the next each time; if he says stop, set none.
- Commit and push before a reply ends; say what was pushed and where. No subagents without asking, with a count and a cost.
- Do not edit `Avatar/`, `TacticalRig/`, `SlowMo/`, `ArcadeSystems/`, any other series mod, any weapon set,
  VUOS, the pathfinding library, or Forge2. His IWADs and mods never go in a repo.
- **This file stays one page** (10:02: "I AM OVERWHELMED AT THE AMOUT OF AND SIMOTANELOUS LACK OF DOCUMENTATION").

## `notes/`: he never has to open it, and nothing in it is an instruction
`TO_TEST.md` (the launch that is owed, then every result), `WORK_ORDER.md` (every item and its state),
`FURTHEST.md`, `SERIES.md`, `ARCADE_GAMES.md`, `PARTNER_AI_SOURCES.md`, `SELACO_SQUADS.md`, `BUILD_LOG.md`, `MOVEMENT_REPORT.md`,
`MOVEMENT_SOURCES.md`, `WEAPONS_PLAN.md`, the briefs, the rig skill's text. The rig's own files are on the cloud
machine in `/home/claude/rigdata` (`check.sh`, `sheet.py`, the pinned engine); the big weapon pack is his, on his Desktop.
