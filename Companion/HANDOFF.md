# HANDOFF: RSQ Companion, 2026-12-23 05:40. Test 1 is with him, not worn. Scenario tests run. Waiting on him

**NO TESTS WITHOUT HIS PERMISSION (his word, 04:17: "no tests without permissioj").** That means every run of the rig,
a compile check included. Ask first, naming the test, how long it runs and what it costs; a yes covers only what was
named. Everything on the rig before 04:17 was run without asking.
**Granted so far (04:19, "granted."):** compile and boot checks of a few seconds each, and ONE sweep of 24 maps for a
minute each (spent); and at 04:45 ("cleared.") about 20 scenario runs (spent: 20 run, plus plan-only checks of 3
seconds). The full 298-map sweep was offered and he has not said yes to it. **Nothing further is granted.**

**What this is, his words, 05:17: "Indidpently operating VR co op Doom companion". "no one has ever done this befor.e"**
Stock QuestZDoom 17.3. Brief: RSQ_EngineSurvey `QZD_17.3/apply/COMPANION_HANDOFF.md`; evidence: `11_COMPANION.md`
beside it. This file is the current state; a lane reads it first. One file, overwritten each session.

## His words (2026-12-23)
- "Faux local Co-Op with a fellow 3d Space Marine." "target pcvr i9 9900kf 3080ti." "QZD for now."
- "a PoC companion, someone i expect to be reliable across any map"
- 03:34, when told a lane would build it: "re read your own damn handoff we're stayin together! set reminders every
  few mintues to get started and stay on target, e:\doomwork has doom2.wad"
- On dying: "sure, let's say that it partakes in the RSQ Series, it can go DOWN and be revived by looking for its
  target, or if we get to it and press use before time is up? this might requre a slight new adjsutment ot how DOWN
  works but we can get there later"

**DOWN is RSQ SlowMo's** (`SlowMo/zscript/rsqsm/down.zs`, `design/NEAR_DEATH.md`, `design/DOWN_LIVES_MINIBOSS_TIERS.md`;
asked by name through `RSQSM_Service`: "down", "down.hold", "down.target"). The companion's DOWN is Stage 3, not now:
it goes down instead of dying; it gets up when its target (what downed it) is dealt with, or when the player reaches
it and presses Use before the time is up. Read those three files before designing it; do not change SlowMo without
asking him.

## Calls made without his word, each easy to undo. He has not confirmed them
- **Home:** folder `Companion/`, pack `RSQ_Companion.pk3`, prefix `RSQCO_` / `rsqco_`. He was shown these and said
  "get started". No row in `WHO_OWNS_WHAT.md` and no entry in `tools/build_all.py` yet.
- **Branch:** `companion-not-tested`, made by this lane. The series skill says never make a branch; his rule of
  2026-12-21 says untested work is pushed to a branch, and the repo already has `avatar-armlayer-vanilla-not-tested`.
  Nothing here touches `main`.

## The rig, as brought up in this session
- `doom2.wad` is his: `E:\DOOMWork\doom2.wad`, 14,604,584 bytes, md5 `25e1459ca71d321525f84628f45ca8cd`, copied
  through the device bridge (read-only access to `E:\DOOMWork`). It is not in the repo.
- `doom.wad` is his too (he said where, 03:54): `D:\SteamLibrary\steamapps\common\DooM VR\___Sourceport\doom.wad`,
  12,408,292 bytes, md5 `c4fe9fd920207691a9f493668e0a2083`. E1M1 boots on it, and so does the first map of every set
  in `WADs/` (four on doom.wad, one on doom2.wad). `PLUTONIA.WAD` and `TNT.WAD` are in that folder too; he
  said yes to them at 03:56 and both are on the rig (md5 `75c8cf89566741fa9d22447604053bd7`,
  `4e158d9953c79ccf97bd0663244cc6b6`); MAP01 of each boots.
- Engine: `tools/rig/bin` copied to a scratch folder with `tools/rig/PINS` beside it. `qz: engine OK` on every run.
- `Companion/tools/rigrun.sh <name> <secs> "<console script>" <pk3...>`: one headless run; FAIL on a non-zero exit
  or any script error. **Give every pack by its full path**: the launcher changes folder first, and a missing
  `-file` is dropped without a word.
- Speed: all 32 maps of doom2, loaded one after another with a probe, in 29 seconds.
- `vm_jit` is off on the rig. That says nothing about his PC build (still open: type `vm_jit` in his console).

## Stage 0: what the engine answered
The table is RSQ_EngineSurvey `QZD_17.3/apply/11_COMPANION.md` section 7a (probes: `tools/stage0a`, `stage0b`). In
short: VUOS and the pathfinding library load; Doom-format lines hold ZDoom specials at run time; `Monster` is a bundle
of eight flags the marine must not take; an imp ignores a friendly until hurt, `ISMONSTER` or not; a locked door asks
the ACTIVATOR's keys; a door run twice is unharmed; any walker can use a teleport line whatever its flags.

**What that changes in the brief.**
- "Never trip a line by walking" cannot be done by flags alone (N9). Do it with `WorldLinePreActivated`: when the
  `Thing` is the companion and the line's family is not on its allowed list, set `ShouldActivate` false. Walking
  through a teleporter is then simply allowed, which is what following needs.
- A locked door is run with **the player's pawn as activator**, after the player's `CheckKeys` says yes (N7).
- Monsters ignore it until it hurts them (N5). Fine for Stage 1. In Stage 3 decide whether it draws fire.

## doom2, all 32 maps: which specials there are (special: lines / of which repeat)
25,815 lines, 10,507 two-sided, 4,752 sectors; the biggest map is MAP15 with 1,690 lines.
`Teleport` 70: 439/432 · `Plat_DownWaitUpStayLip` 206: 423/423 · `Door_Raise` 12: 377/376 · `Door_Open` 11: 310/56 ·
`Door_LockedRaise` 13: 158/45 · 242: 106/11 · 100: 103/0 · `Exit_Normal` 243: 74/0 · 21: 53/4 · 25: 35/0 · 228: 34/1 ·
112: 19/4 · 44: 13/13 · 241: 11/0 · `Door_Close` 10: 10/2 · 168: 10/9 · 230: 10/9 · `Exit_Secret` 244: 5/0 · the rest
under 10 each. Doors, lifts and teleports are the three families that matter, and most of them repeat.

## Stage 1 (follow): where it stands
`zscript/rsqco/lines.zs` (families, locks, the sector a line works), `marine.zs` (the actor, the velocity mover, the one
line-use function, the ladder, catch-up), `handler.zs` (the trail, exactly one marine, the line guard, the log),
`CVARINFO` (`rsqco_on`, `rsqco_debug`), a plain `MENUDEF` page. Test only: `tools/walker`, `tools/rigrun.sh`,
`rigsweep1.sh`, `rigreport.sh`, `rigpack.sh`, `maps24.txt`.

**`pk3/RSQ_Companion_Test_1.pk3`** (md5 `77640a0990f163112020538241de9d1c`, zipped by hand from this folder, the walker
not in it) was sent to him at 04:45. That exact file boots doom2 MAP01 clean on the rig. **He has not worn it.**

**The one permitted sweep, 24 maps, a minute each** (`tools/maps24.txt`: 8 of doom2, 4 of doom, 4 of TNT, 4 of
Plutonia, one from each of four `WADs/` sets), the walker moving the player, monsters killed, god mode:
- No script error and no warning on any of the 24.
- Across the 24 minutes the marine took: rung 2 (used a line itself) once, a lift on doom E1M3; rung 4 once; rung 5
  (catch-up) three times: "no room here" on doom2 MAP05, "no way through" on doom E1M3 and on TWID2 MAP03. The line
  guard refused nothing. It followed no teleport.
- **Read this as "it follows and nothing breaks", not as "it is reliable".** The walker covers little in a minute (5
  to 37 sectors of 100 to 440), it pressed a door or switch only a few times a map, and the marine keeps close enough
  that the doors he opens are still open when it arrives. Doors shut behind him, lifts and teleporters were barely
  asked of it. The first 12 maps also ran with a worse walker (it could hang on one line for the whole minute; on
  doom2 MAP07 it walked into the exit after 8 seconds). The walker has since been fixed; those 12 were not rerun.
- One fix came out of it: on E1M3 the marine called a lift, stood on it through its 3 second wait and gave up. It now
  treats a floor that is working under it as a ride, not as being stuck (`marine.zs`, `floordata`). Boot-checked only.

**Scenario tests, 20 runs** (`tools/scenario`, `rigscn1.sh`, `scn15.txt`; the player's pawn is put through one line,
the marine is held still with `freezetics` meanwhile, then let go and must arrive beside him with no catch-up):
| Case | Result |
|---|---|
| A door that shut behind him | 3 of 3: the marine opened it itself and came through (doom2 MAP01, TNT MAP01, Plutonia MAP01) |
| A locked door, he has no key | 3 of 3: the marine refused and the door stayed shut |
| A locked door, he has the key | 2 of 2 that ran: opened in his name and came through (doom2 MAP11; on MAP05 it stood 2.3 m behind him one stair down, which the test's height rule, since loosened, called a miss) |
| A walk-over teleporter | 3 of 3: followed him through (doom2 MAP05, MAP11, Plutonia MAP01) |
| A ledge of 64 to 400 units | 2 of 2 that ran: walked off after him (doom2 MAP01, doom E1M3) |
| A lift | 2 of 2: boarded, rode up, got off (doom2 MAP11, doom E1M3). **It did not have to call the lift in these**: the lift was already coming down again when it was let go, most likely called by his own walk off the top (inference; nothing logged it). Calling a lift itself was seen once, in the sweep, on E1M3 |
| Catch-ups taken inside any test | none |
Four runs proved nothing about the marine, because the scripted PLAYER failed (TNT MAP01: he could not get through the
locked door's far side; twice he did not get off the chosen ledge; doom E1M3 has no second lift of the kind).

Known, not fixed:
- A door can close on it (it is not shootable, so a door does not bounce off it). It then sits in the door until
  "no room here" lifts it out after half a second. Better: open that door itself.
- `pk3/RSQ_Companion_Test_1.pk3` is older than the folder by one change: the handler now logs `RSQCO CROSS` when the
  marine walks over an allowed line. Behaviour is the same.
- The rig's own config has `rsqco_debug` left on. His install defaults to off. The rig runs in real time.
- **ZScript names ignore case.** Three times now a function or constant clashed with a field or local (`STEP`/`step`,
  `DoorLine`/`doorLine`, `Mid`/`mid`). One of them compiled and was silently wrong.
- Not done: the series' shared menu (`tools/rsmenu`), a row in `tools/build_all.py` and `build_all.sh`,
  `WHO_OWNS_WHAT.md`, a README.

## Asked by him while this was being built (2026-12-23)
- **Side mission, 03:58, DONE (read only):** RSQ_EngineSurvey `QZD_17.3/apply/13_GLOWSPOTS.md`. GlowSpots do not run
  on stock QZD; a flat glowing actor with a material shader plus a dynamic light does. His "pool of light that walks
  to the exit and heals you" is the companion's lead stage with a light for a body: remember it at Stage 4.
- **Research pass: asked 04:05, answered 04:36.** He pasted the research lane's report; it is in RSQ_EngineSurvey as
  `QZD_17.3/apply/12_COMPANION_PRIOR_ART.md`, unedited, with this lane's reading as Appendix A (what happens to each of
  its ten changes, and the build's numbers today). It confirms the big bets and says: hide the catch-up teleport, score
  the standing spots, slow the stuck ladder to 2 s / 5 s / 6 s unseen, and in Stage 3 never steal a kill, never fire
  through him, no splash near him. Brutal Doom's players expect Use on the marine to mean stay or follow.
- **Brutal Doom 22's marines, 05:01, read from his pack** (`E:\DOOMWork\1.00_brutal22test6.pk3`, read only): Appendix B
  of that report: a no-clip ghost, no path finding. His rule, 05:16: take nothing, be onto its ideas more than it is (B.4).
- **THERE IS A SECOND COMPANION IN THE SERIES (found 05:30, told him).** `Gadgets/zscript/rsqga/companion.zs` on main,
  another lane's, begun 02:47: the Beacon's marine, Avatar's body, a gun, cover, gestures. Not this lane's to edit. And
  the break room exists: `ArcadeSystems/`. Both read into RSQ_EngineSurvey `QZD_17.3/apply/14_COMPANION_IDEAS.md` §0a.
- Found on the way: the engine's own `ScriptedMarine` (eleven weapon variants, the player's sprite) and MBF's helper
  dog are in this fork's `qzdoom.pk3`. Stage 3 should read `scriptedmarine.zs` before writing a shot.

## Next, in order. Do not skip ahead
1. **He wears Test 1 and says what he sees.** Asked: how close it stands, walking through it, the catch-up flash, and
   which mods he loaded with it.
2. Fix what he reports. **Test 2 then takes the research's Stage 1 changes** (Appendix A.2 of the report): the
   catch-up only where he is not looking and without the fog in view; the slower ladder; Use on the marine for stay
   or follow; scored standing spots. None of these is written. Then the shared menu, `build_all`, a README.
3. Only after he has worn it: the line graph (Stage 2), then fighting and DOWN (Stage 3), leading (4), the body (5).

## Rules that bind this work
- **No tests without his permission** (top of this file).
- A missing file: stop and tell him. No stand-in.
- No subagents or parallel workers without asking him, with a count and a cost.
- Commit and push before every reply ends. Say what was pushed and where.
- Do not edit `Avatar/`, `TacticalRig/`, `SlowMo/`, any weapon set, VUOS, or the pathfinding library's repository.
- Nothing is done until he has worn it.
