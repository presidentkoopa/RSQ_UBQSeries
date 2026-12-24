# HANDOFF: RSQ Companion, 2026-12-24 08:21. ONE PAGE. Everything coded has run in the test room. ONE FULL LAUNCH IS OWED before main: an engine memory death is not explained. NOT WORN, NOT HEARD

## What this is. His words: "Indidpently operating VR co op Doom companion". "no one has ever done this befor.e"
A second marine who goes through Doom with him in VR, in RSQ Avatar's body, on stock QuestZDoom 17.3 (script only).

## Where he is
- **`main`**: the 18 features of 12-23 and `pk3/RSQ_Companion.pk3` built from them. KNOWN FAULT THERE: the left hand's signs do
  nothing with the real Vanilla Doom VR (its empty hand is a weapon, `VDVR_FreeHand`).
- **`companion-check-2`**: `main` as of 08:00 plus everything below, each also on its own branch. Full run of 08:03 clean; the left hand's
  signs and his shoulder work with the real pack. Since then, in Gun Bonsai VR: whose XP his shots, chains, acid and kills are
  (run, works), and his grenade's (NOT COMPILED). THE LAST LAUNCH DIED OF MEMORY (6.2 GB) in a scene far past real play: unexplained.
- NEXT: one full launch (`tools/testroom/room.sh`; HIS WORD FIRST, no launch is left), read `logs/<name>.mem` and the stray hits, then merge to
  `main` and build the packs. After that, pick up: his Gun Bonsai status screen (read 08:10: every use of `menuHand` in Gun Bonsai VR).
- It changes five other mods, each by his word: RSQ Melee, Gun Bonsai VR, Visual Rewards, Wheel, Gadgets. They must ship together with it.

## What is on `companion-check-2` beyond main
Fist bump; the pose; trust; three knocks when he goes down; his hook and kick; uppercut; the saw thrown; his blade bats a shot;
shield bash; attachments on his gun; his guns and himself level in Gun Bonsai VR; "LV n", LEVEL UP! and a health bar over him; the
Wheel's sheet opens his orders (trigger) and the gadgets (off trigger). New 12-24 07:45: the sheet says so (R3); he throws you a
grenade (R4); he calls a target behind you: laser, an edge arrow, a knock on that side (R5); your hand on his shoulder holds him (R6);
he checks his gun (R7); his spring mine and holo decoy (R8).

## Not done, and why (`notes/WORK_ORDER.md` has every item)
- R6 high five; R7 salute (no filmed clip exists) and sit (chairs and stools only). R9 a headlock of his own (he said "Skip it", then "All of it": LAST).
  R10 Beam and the melee upgrades on his guns: to look at.
- His Gun Bonsai status screen (Use twice; the shoulder later), a respec, ammo shown on his gun, the wrist camera ("check forge2 parts
  kit"), FX Lab when he levels (needs his word to change FX Lab).
- AFTER THE FIRST TEST, his word: 1 v 1 ("real damage both ways, toggle on off"), hunted, against, break up, the Break Room, pool,
  personalities. ANY weapon pack, "a dozen or more" (03:30).

## His answers that bind the code
Whip "Cut to 64"; what he launches or kicks "Let him finish it"; up close "Butt and fist first", his blade only while yours is out; the
downward cut "Drop it"; stimpacks "From nowhere, 2 a map"; attachments "Every one you carry"; he earns his own XP; his levels count for the
player "Off by default"; bar "Yes but invent no new art"; no reminder is set.

## What a rig cannot say
The two-fist sign, every knock, every sound, how anything feels. His feet at a run cover about half the ground. How the blade, the whip's
handle and the disc sit in his hand is a guess for his eye.

## Rules. His words; they bind
- **CODE ONLY. CHECKS WHEN HE SAYS** (14:18: "code only, checks when i say so, keep me informed what you code"; "keep a
  log of what you want to test"). The last word (12-24 08:02, "three.") is used up. No rig run of any kind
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
`FURTHEST.md`, `SERIES.md`, `ARCADE_GAMES.md`, `PARTNER_AI_SOURCES.md`, `BUILD_LOG.md`, `MOVEMENT_REPORT.md`,
`MOVEMENT_SOURCES.md`, `WEAPONS_PLAN.md`, the briefs, the rig skill's text. The rig's own files are on the cloud
machine in `/home/claude/rigdata` (`check.sh`, `sheet.py`, the pinned engine); the big weapon pack is his, on his Desktop.
