# HANDOFF: RSQ Companion, 2026-12-24 05:48. ONE PAGE. 18 features on main, run on the rig. 19 branches more on companion-check-2: THEY COMPILE AND RAN IN THE TEST ROOM (05:47, by the log). NOT WORN, NOT HEARD

## What this is. His words: "Indidpently operating VR co op Doom companion". "no one has ever done this befor.e"
A second marine who goes through Doom with him in VR, in RSQ Avatar's body, on stock QuestZDoom 17.3 (script only).

## Where he is
- One pack: `pk3/RSQ_Companion.pk3`, built from `main` at the check of 17:10. Folder `Companion/`, prefix `RSQCO_` / `rsqco_`.
- **`main`** is what was run on the rig. Since then only notes have changed on it.
- **`companion-check-2`** is `main` plus nine features coded after the checks (list below). It has never been compiled.
  It is not built into `pk3/`. It waits for his word.
- **NOT WORN.** Everything was seen on the rig in pictures or logs only. The rig has no sound: nothing was heard.

## What he does on `main` (run on the rig; every result is in `notes/TO_TEST.md`)
- Follows the player's own trail on any map; opens doors, rides lifts, takes teleporters; appears beside him only out of sight.
- Takes orders: Use on him, three hand signs, five items on RSQ Wheel's ring (stay, come, go there, that one, hold fire).
- Carries the guns of a weapon pack that has an `RSQCOGUN` lump (Forge2's; Vanilla Doom VR 0.99.10), else Doom II's
  shotgun. Fires by the gun's numbers, reloads by hand, picks the gun for the job, has a kit that mirrors the player's.
- Fights: his target first, never through the player, leaves him his kills. Sidesteps and keeps a distance, takes a
  moment to notice, shows a laser, takes THAT ONE. Goes DOWN instead of dying, crawls to the player, up on Use or
  when what downed him dies. Dives from a missile. **Monsters can target him** (they never could before 12-23).
- Up close: the gun's butt, his fist, his boot; RSQ Saber's blade; RSQ Whip's crack. Throws RSQ Grenade's grenades with
  a filmed throw; turns a shot with RSQ ShieldSaw's shield; hooks after the player with RSQ Grapple; asks RSQ SlowMo
  for slow motion when he dives from a rocket; shoots what the player launches or kicks, leaves his headlock alone.
- Between fights: waves, waits, throws the player ammo and stimpacks. No shooting in Arcade Systems' break room.
- Moves on Carnegie Mellon motion capture, has weight, 30 outfits, knows which of the series' 30 mods are loaded.

## The nine on `companion-check-2` (each also on its own branch; NOT COMPILED, NOT RUN)
fist bump (E1) · a pose for photos, both fists up (D4) · trust, an unseen number (D3) · a pulse in both controllers
when he goes down (E2) · his own hook and kick (F1) · an uppercut that leaves the shot in the air to the player (F5) ·
the saw he throws (F2) · his blade bats a shot back (F4) · a shield bash as every third blow (F2).
**TO RUN THEM: ONE LAUNCH**, written out at the top of `notes/TO_TEST.md` ("READY TO RUN"): the pack list, the console
script, the scenes (`tools/checktest3` on that branch), what each must show and what a rig cannot show.
What was read in place of a compile: `tools/nameclash.py` (no field and function of one name: that failed launch 1 of
the first check), no call to a function that is not there, no field declared twice.

## What is unproven or known bad
- Nothing of the nine has met the engine. Expect the first launch to find a compile error.
- His feet at a run cover about half the ground; sideways and backward slide the most. A filmed sideways run is not in.
- Not seen: the THAT ONE mark in a picture; tandems, his hook, his fists and blade in unstaged play; a long session.
- Guesses to be judged by eye: how the blade and the whip's handle sit in his hand; how his thrown disc lies in the
  air; the downward cut turns his back; whether the wait reads as a look at his wrist.
- **With His Kills Are Yours on, his shooting pays Gun Bonsai XP to the player's guns** (read in Gun Bonsai's own rule,
  not run). The player may want that or not.
- In the break room, a fighter in his sight was never staged. With RSQ Optimization and Brutal Doom, whether monster
  rounds can hit him is not read. RSQ Gadgets' pad door does not take him (he follows by his catch-up).
- This lane made four order icons and three footstep sounds itself before the rule: listed at the foot of
  `notes/TO_TEST.md`, to be replaced from the series when he says which.

## His answers of 2026-12-24 02:02, and what they start
- LAUNCH `companion-check-2`: **"wait"**. No rig run.
- DONE, each on its own branch and merged into `companion-check-2` (not compiled): the whip "Cut to 64"; what he launches
  or kicks "Let him finish it"; up close "Butt and fist first" (his blade only while the player's own saber is out);
  the downward cut "Drop it". Stimpacks "From nowhere, 2 a map": no change.
- TO DO, in this order (code only, a branch each):
  1. DONE 02:14 (branch `companion-air-combo`, in `companion-check-2`, not compiled): Air Combo for his launch, "fix
     it, there is no melee lane": RSQ Melee's service has `launch.mark` and `upper.zs` calls it. THIS LANE CHANGED RSQ
     Melee, with his leave, for this only. A check must build RSQ Melee from the branch too.
  2. DONE 02:28 (branch `companion-attachments`, in `companion-check-2`, not compiled): A6 attachments, "Every one you
     carry": shown on his gun's mounts and counted. Needs the real weapon pack to check.
  3b. 03:09 SECOND PASS, same branch (b104dcc82; check-2 ee288de80), not compiled: his own XP with His Kills Are
     Yours on OR off (Gun Bonsai VR's `RSQGB_FriendProxy`, not FriendPlayer); missile upgrades, Rapid Fire, Elemental
     Synthesis on his guns; the menu row His Levels Count For You. Every upgrade's verdict and what is still thin:
     the foot of `notes/LEVELLING_PLAN.md`. OWED: his status screen, respec, bar and "Lv. 2". HIS ANSWERS 03:12: the
     screen opens by "Both" (Use twice now, hand on shoulder after he has worn him); levels count for him "Off by
     default, and lets use rsq fxlab to have fun with his model when he levels a gun or himself" (owed, FXLab's own).
     03:32: his hidden weapon objects are parked on a list the engine never runs: safe with ANY weapon pack and
     nothing to the other mods (LEVELLING_PLAN.md). HIS WORD 03:30: any weapon pack, "a dozen or more"; "1 v 1, be
     hunted, work with, work against, team up, break up, play pool, hang out": WORK_ORDER.md section H, none coded.
     03:37: his own level (1 per 3 gun levels), "LV n" and LEVEL UP! over him with Visual Rewards' own words. NO
     HEALTH BAR: Visual Rewards' bars take monsters and players only; one request there is needed: HIS WORD. Modes
     (section H): "After the first test"; a duel is "real damage both ways, toggle on off".
     03:51: his health bar CODED (branch `companion-hp-bar`, in check-2): one request in RSQ Visual Rewards ("Yes
     but invent no new art"), its own bar. His wheel: Gadgets and the Wheel READ (WORK_ORDER.md H); there is no
     gadget wheel; a ring of his own is a change in RSQ Wheel: the dialog closed unanswered twice, STILL TO ASK.
     04:04: FX Lab READ: neither pack can be asked for anything; using it needs a change in it: HIS WORD.
     04:09: HIS WHEEL CODED (branch `companion-wheel`, in check-2; CHANGES RSQ WHEEL by his word): a trigger on
     the data sheet: main hand his orders, off hand the gadgets. THEN THE PAUSE, his word 04:05: take stock, send
     him the renders, a player-facing README with a deep dive, PING HIM; then tests. No more code (WORK_ORDER.md).
     04:20: DONE: 27 renders sent to him in the chat (`renders/`, `renders/check/`), `README.md` rewritten (player
     part, contents, deep dive; every feature RUN or CODED), he was pinged. NEXT IS HIS: structuring the tests.
     04:21 HIS WORD: "All of it, then ping": the Half done list, this lane's art, Optimization's rounds. THE LIST AND
     ITS STATE: `notes/WORK_ORDER.md`, "THE REST" (R1 to R10). R1 and R2 done (art: branch `companion-series-art`).
     04:25 HIS WORD: "lets pause for now, document what is undone and planned, design readme, commit, push all, then
     push readme to main". DONE 04:27: README has "Not done" and "Planned" and wears the series' look (the series'
     own kit). R3 to R10 NOT STARTED. NO REMINDER IS SET. NOTHING IS CODED OR RUN UNTIL HE SAYS. Next is his: tests.
     04:51 HIS WORD: "compile checks are granted". DONE 04:53, four launches: `companion-check-2` COMPILES (five
     packs built from it; three compile errors of this lane's fixed; `notes/TO_TEST.md`, top). NO FEATURE RAN.
     Only compiling is granted: a scene still needs his word. Front page: the Companion has its cell in the grid.
     05:07: THE ONE TEST LAUNCH IS BUILT (his word 04:58: a room of this lane's design, a script ahead, both in
     god mode): `tools/testroom/` on `companion-check-2`. The whole load COMPILES AND LOADS (launch 5). IT HAS NOT
     RUN: the launch is his to grant. How to run it and what is not known: `notes/TO_TEST.md`, top.
     05:11 to 05:47: SIX SCRIPTED LAUNCHES (his word: ten allowed; then "no more new launches", "cancel 6"). NO
     SCRIPT ERROR. Almost every coded feature SHOWN BY THE LOG in the room; what was not, and what was found:
     `notes/TO_TEST.md`, top. The frames were not looked at scene by scene. NO LAUNCH WITHOUT A NEW WORD.
  3. DONE 02:45 (branch `companion-levels`, in `companion-check-2`, not compiled): A7, "levelling first"; "gunbonsai,
     ours, RSQ GBOVR, the one with offhand support"; "full version". His guns level inside RSQ Gun Bonsai VR, a record
     each; the player picks his cards. THIS LANE CHANGED Gun Bonsai VR's core, with his leave. Plan and what was read:
     `notes/LEVELLING_PLAN.md`. A check must build Gun Bonsai VR from the branch too. **02:48, HIS VERDICT: "some of
     this seems thin for Full Version". IT IS THE CORE ONLY. Seven things are owed (the foot of that file): projectile
     upgrades ("inexcusable"), Rapid Fire ("inescusable"), his levels seen, a respec, the hidden objects. HIS ANSWER
     OF 02:55 IS THE WORK LIST, at the foot of that file: he earns his own XP in both settings; projectile upgrades
     and Rapid Fire; melee paying his gun STAYS ("not a bad idea"); his own Gun Bonsai status screen (how it is
     opened: this lane proposed Use twice, waits for his word); respec in the Break Room; Gun Cards and the like
     must not touch him; ammo on his gun facing the player; a health bar and "Lv. 2" over him from RSQ Visual
     Rewards; a menu row for his levels counting for the player; AND MIND Gun Bonsai VR's optimization pass.
     THESE COME BEFORE GADGETS AND THE WRIST CAMERA. Break Room routines and minigames: after, their own job.**
  4. Then F6: "Yes: I change Gadgets": the small change in RSQ Gadgets so he can set a tool down. ALLOWED FOR THIS.
  5. Then E3 wrist camera: "check forge2 parts kit" for a wrist screen; build with what is there, or say there is none.
- NOT BUILT, his word: a headlock of his own ("Skip it").
- B3 personalities (02:12): "not yet, we will do tests first. soon."
- THE REMINDERS (02:12): "every ten until this code is done, then, present a plan to test". So: a reminder every ten
  minutes works items 2 to 5; when they are coded, WRITE HIM A PLAN TO TEST (do not run it) and set no more.

## What is left of the work order, and why each waits (`notes/WORK_ORDER.md` has every item)
A6, A7, E3, F6, the Air Combo: answered, to do (above). B3: to ask. C4 barks: sounds, and his ears; never invent art. D1 a seat at air
hockey: Arcade Systems must offer it (a message for that lane, not sent). D2 gun check, salute, sit: no filmed clip
exists for any (the index was searched). E1 high five, hand on his shoulder: the same, and the headset. E4 a squad and
E5 a director: big; not started; a cost and a plan first. F2 bullets off the shield: a monster's bullet is not a
thing in the air. F4 a saber throw and the Force: not started.

## Rules. His words; they bind
- **CODE ONLY. CHECKS WHEN HE SAYS** (14:18: "code only, checks when i say so, keep me informed what you code"; "keep a
  log of what you want to test"). He gave the word twice (16:34, 17:07); both checks are done. No rig run of any kind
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
- Do not edit `Avatar/`, `TacticalRig/`, `SlowMo/`, `Gadgets/`, `ArcadeSystems/`, any other series mod, any weapon set,
  VUOS, the pathfinding library, or Forge2. His IWADs and mods never go in a repo.
- **This file stays one page** (10:02: "I AM OVERWHELMED AT THE AMOUT OF AND SIMOTANELOUS LACK OF DOCUMENTATION").

## `notes/`: he never has to open it, and nothing in it is an instruction
`TO_TEST.md` (the launch that waits, then every result of both checks), `WORK_ORDER.md` (every item and its state),
`FURTHEST.md`, `SERIES.md`, `ARCADE_GAMES.md`, `PARTNER_AI_SOURCES.md`, `BUILD_LOG.md`, `MOVEMENT_REPORT.md`,
`MOVEMENT_SOURCES.md`, `WEAPONS_PLAN.md`, the briefs, the rig skill's text. The rig's own files are on the cloud
machine in `/home/claude/rigdata` (`check.sh`, `sheet.py`, the pinned engine); the big weapon pack is his, on his Desktop.
