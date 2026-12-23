# HANDOFF: RSQ Companion, 2026-12-23 04:45. `RSQ_Companion_Test_1.pk3` is built and with him. Not worn yet

**NO TESTS WITHOUT HIS PERMISSION (his word, 04:17: "no tests without permissioj").** That means every run of the rig,
a compile check included. Ask first, naming the test, how long it runs and what it costs; a yes covers only what was
named. Everything on the rig before 04:17 was run without asking.
**Granted so far (04:19, "granted."):** compile and boot checks of a few seconds each, and ONE sweep of 24 maps for a
minute each. That sweep is spent. The full 298-map sweep was offered and he has not said yes to it.

A second marine for stock QuestZDoom 17.3. The brief is RSQ_EngineSurvey `QZD_17.3/apply/COMPANION_HANDOFF.md`;
the evidence is `11_COMPANION.md` beside it. This file is the current state and replaces the brief as what a lane
reads first. One file, overwritten each session.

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

## Stage 0: what the engine answered (`Companion/tools/stage0a`, `stage0b`; logs were read, not kept)
| # | Question | Answer on the rig |
|---|---|---|
| N1 | Do VUOS 0.4.0 and zdoom-pathfinding load on 17.3? | Yes, each alone and both together, to MAP01. VUOS made 3 objectives on MAP01. The pathfinding library prints 5 script warnings |
| N3 | Do Doom-format lines hold ZDoom specials at run time? | Yes. MAP01: `Door_Open` 11, `Door_Raise` 12, `Plat_DownWaitUpStayLip` 206, `Exit_Normal` 243, with args |
| N4 | What is in the `Monster` bundle? | SOLID SHOOTABLE COUNTKILL ISMONSTER CANPUSHWALLS CANUSEWALLS ACTIVATEMCROSS CANPASS. A plain Actor has none |
| N5 | Does an imp go for a FRIENDLY actor that has not hurt it? | **No.** 8 seconds in plain sight, player on notarget: target stays none |
| N6 | Does ISMONSTER change that? | No. So leave ISMONSTER off: it keeps the companion out of other mods' monster scans |
| N7 | Whose keys does a locked door ask for? | **The activator's.** Run by a keyless actor: refused, even when the player holds the key. Run with the player's pawn as activator: opens. The lock is `args[3]`; `locknumber` was 0 |
| N8 | A door run again while moving or open? | Returns 0 and changes nothing. `Door.m_Direction` 1 opening, 0 waiting; `m_TopCountdown` counts down |
| N9 | `WorldLineActivated` on a walk-over teleport? | Fires for the player (type 1). **It also fires for an actor with no ACTIVATEMCROSS (type 4): the engine lets any walker use a teleport line.** Running the Teleport special with the actor as activator also teleports it |

The player's own pawn, read on the rig: DoomPlayer radius 16, height 56, step 24, `+DROPOFF +NOBLOCKMONST
+SLIDESONWALLS +CANPUSHWALLS +FRIENDLY`, no COUNTKILL, no ISMONSTER.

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

Known, not fixed:
- A door can close on it (it is not shootable, so a door does not bounce off it). It then sits in the door until
  "no room here" lifts it out after half a second. Better: open that door itself.
- The rig's own config has `rsqco_debug` left on from earlier runs. His install defaults to off.
- The rig runs in real time; `i_timescale` changed nothing.
- **ZScript names ignore case.** A local `step` hid the constant `STEP`; a function `DoorLine` clashed with a field
  `doorLine`. The first compiled and was silently wrong.
- Not done: the series' shared menu (`tools/rsmenu`), a row in `tools/build_all.py` and `build_all.sh`,
  `WHO_OWNS_WHAT.md`, a README.

## Asked by him while this was being built (2026-12-23)
- **Side mission, 03:58, DONE (read only, nothing run):** RSQ_EngineSurvey `QZD_17.3/apply/13_GLOWSPOTS.md`. DXR's
  shader has shapes 0 to 23 and 26 and six wall patterns; GlowSpots were an engine feature (`Level.AddGlowSpot`, a
  per-tic list, up to 16 spots handed to the shader per surface). Stock QZD cannot feed a world shader numbers, so it
  does not run there as built. What does: a flat glowing actor wearing the pattern as a material shader, plus a
  dynamic light. His "pool of light that walks to the exit and heals you" is the companion's lead stage with a light
  for a body: remember it at Stage 4.
- **Research pass: asked 04:05, answered 04:36.** He pasted the research lane's report; it is in RSQ_EngineSurvey as
  `QZD_17.3/apply/12_COMPANION_PRIOR_ART.md`, unedited, with this lane's reading as Appendix A (what happens to each of
  its ten changes, and the build's numbers today). It confirms the big bets and says: hide the catch-up teleport, score
  the standing spots, slow the stuck ladder to 2 s / 5 s / 6 s unseen, and in Stage 3 never steal a kill, never fire
  through him, no splash near him. Brutal Doom's players expect Use on the marine to mean stay or follow.
- Found on the way: the engine's own `ScriptedMarine` (eleven weapon variants, the player's sprite) and MBF's helper
  dog are in this fork's `qzdoom.pk3`. Stage 3 should read `scriptedmarine.zs` before writing a shot.

## Next, in order. Do not skip ahead
1. **He wears Test 1 and says what he sees.** Asked: how close it stands, walking through it, the catch-up flash, and
   which mods he loaded with it.
2. **Asked at 04:45, not yet answered:** scenario tests on the rig, about 20 runs of 15 seconds: the player's pawn is
   put through one repeatable door and made to wait until it shuts, onto one lift, through one teleporter, through
   one locked door with and without the key, and off one ledge, each on three maps, and the marine has to arrive
   without a catch-up. This is what the sweep could not show. Do not run it without his yes.
3. Fix what 1 and 2 show. **Test 2 then takes the research's Stage 1 changes** (Appendix A.2 of the report): the
   catch-up only where he is not looking and without the fog in view; the slower ladder; Use on the marine for stay
   or follow; scored standing spots. None of these is written. Then the shared menu, `build_all`, a README.
4. Only after he has worn it: the line graph (Stage 2), then fighting and DOWN (Stage 3), leading (4), the body (5).

## Rules that bind this work
- **No tests without his permission** (top of this file).
- A missing file: stop and tell him. No stand-in.
- No subagents or parallel workers without asking him, with a count and a cost.
- Commit and push before every reply ends. Say what was pushed and where.
- Do not edit `Avatar/`, `TacticalRig/`, `SlowMo/`, any weapon set, VUOS, or the pathfinding library's repository.
- Nothing is done until he has worn it.
