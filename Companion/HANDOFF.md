# HANDOFF: RSQ Companion, 2026-12-23 06:55. In the series, on main. RSQ Avatar's body, seen in the game on the rig. Not worn

**NO TESTS WITHOUT HIS PERMISSION (his word, 04:17: "no tests without permissioj").** Every run of the rig, a compile
check included. Ask first, naming the test, how long it runs and what it costs; a yes covers only what was named.
**Granted:** compile and boot checks of a few seconds (04:19). **06:24: "you are clear to do batched rig checks, if you
ned more than ten tell me"**: batches of rig checks, up to ten; more than ten, tell him first. Used since: 6 (06:55).
Spent and gone: one 24-map sweep, about 20 scenario runs. The 298-map sweep was offered and never granted.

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

## THE BODY IS RSQ AVATAR'S. This lane got it wrong first; do not repeat it
He said Avatar in his first message. This lane put the body last and gave him a sprite as Test 1. 05:57: "i thoguith we
were buulding a 3d I SAID AVATAR LIKE TEN TMIES". The body came the same hour: `zscript/rsqco/body.zs`.
- `tools/wear_avatar.py` READS `Avatar/` and writes into `Companion/` only: both bodies' fifteen MD3 pieces (`models/rsqco`), `MODELDEF.txt`, and Avatar's limb maths and measures as RSQCO_ names (`gen_avatar.zs`). Run it again when Avatar changes (last: `e885f121d`).
- **Doomguy's hands (his word 06:34: "my avatar of that same model ha sfixed hands why doesn't he"):** the avatar he wears gets them when a gun pack is built (RSQ_VanillaDoomGuns `avatar/dg_hands.py`, `solid.py`), not from `Avatar/models`. `wear_avatar.py` now runs those two tools: the first body's gauntlets in his green, a 3 cm wrist in his sleeves. Seen on the rig.
- A pose is where the hands and feet should be; the limbs are solved every tic (no drawn frames). Today: stands and
  breathes, walks and runs with arms swinging, legs tucked in the air, head turns to him, a hand up while it waits.
- Options > RSQ Companion > Body: The Other One (whichever marine he is not wearing in Avatar), Marine, Doomguy, Flat.
- **Checked on the rig, 06:30:** both bodies stand in the game (`renders/first_look.png`); Use gave "ORDER stay"; the
  three hand orders fired from the rig's left controller (`qz_lhand`, `qz_lgrip`): stay, a refused "go there", come along.
  06:50: the walk, a drop off a ledge (the air pose), the hand up and the nod seen in frames (`renders/walk_and_drop.png`), small.
- **Orders** (`marine.zs` Order, `hands.zs`): Use, or by hand with an empty hand and the grip shut. "Go there" only to a
  place he can see and walk straight to; else a shake of the head. The way round waits on the line graph.

**DOWN is RSQ SlowMo's** (`SlowMo/zscript/rsqsm/down.zs`, `design/NEAR_DEATH.md`; asked by name through
`RSQSM_Service`). The companion's DOWN is Stage 3: it goes down instead of dying, and gets up when what downed it is
dealt with or he reaches it and presses Use in time. Read those files first; do not change SlowMo without asking him.

## Where it lives. His word, 06:06: "just get him into the fucking series he isn't a fucking gadget"
- **On `main`**: folder `Companion/`, pack `pk3/RSQ_Companion.pk3` (md5 `7cf9394d709eae837865dccaf0a01a37`, boots), prefix
  `RSQCO_` / `rsqco_`. In `tools/build_all.py`, `build_all.sh`, `tools/rsmenu/gen_rsmenu.sh` and `rstips.py`; a section in
  `WHO_OWNS_WHAT.md`; a row in the series README. Radiant Silvergun Options has its row; `menutool.py check Companion` is OK.
- Branch `companion-not-tested` is merged and no longer used. It is not deleted: branches are his.
- **His to look at:** the menu's tips and the README are this lane's own words; no icon or title art exists for it.
- The Beacon's marine in `Gadgets/` is untouched and is another lane's. He does not care which is which (06:06).
- **Reminders, 06:07:** "keep going, you have a tall work order for a miracle AAA VR action commando companion, set
  reminders to deliver thate xactr thign". One is kept running, a few minutes apart, until he says stop.

## The rig, as brought up in this session
- `doom2.wad` is his: `E:\DOOMWork\doom2.wad`, 14,604,584 bytes, md5 `25e1459ca71d321525f84628f45ca8cd`, copied
  through the device bridge (read-only access to `E:\DOOMWork`). It is not in the repo.
- `doom.wad`, `PLUTONIA.WAD`, `TNT.WAD` are his too (`D:\SteamLibrary\steamapps\common\DooM VR\___Sourceport`, his yes
  03:54 and 03:56). All on the rig; the first map of each and of every set in `WADs/` boots.
- Engine: `tools/rig/bin` copied to a scratch folder with `tools/rig/PINS` beside it. `qz: engine OK` on every run.
- `Companion/tools/rigrun.sh <name> <secs> "<console script>" <pk3...>`: one headless run; FAIL on a non-zero exit
  or any script error. **Give every pack by its full path**: the launcher changes folder first, and a missing
  `-file` is dropped without a word.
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
Four more runs proved nothing about the marine: the scripted PLAYER failed in them.

Known, not fixed:
- A door can close on it (it is not shootable, so a door does not bounce off it). It then sits in the door until
  "no room here" lifts it out after half a second. Better: open that door itself.
- The rig's own config has `rsqco_debug` left on. His install defaults to off. The rig runs in real time.
- **ZScript names ignore case.** Three times now a function or constant clashed with a field or local (`STEP`/`step`,
  `DoorLine`/`doorLine`, `Mid`/`mid`). One of them compiled and was silently wrong.

## Asked by him while this was being built (2026-12-23)
- **Side mission, 03:58, DONE:** RSQ_EngineSurvey `13_GLOWSPOTS.md`. His walking pool of light is Stage 4 with a light for a body.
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
- The engine's own `ScriptedMarine` and MBF's helper dog are in this fork's `qzdoom.pk3`: read before Stage 3's first shot.

## Next, in order. His word 06:07 is "keep going": his headset is wanted, but nothing here waits on it
1. **He wears it.** Asked: does the body look right, how close it stands, the catch-up flash, which mods he loaded.
2. Orders: Use and the three hand orders are in and fired on the rig. Left: a nod and a shake of HIS head as yes and no (needs a question first).
3. The catch-up with no fog when it is out of his view is WRITTEN (06:55; boots, none staged on the rig). Left: the slower ladder; scored standing spots (report A.2).
4. A gun in his hands and fighting, then DOWN (Stage 3: read `scriptedmarine.zs` and SlowMo's `down.zs` first).
5. The line graph (Stage 2), leading (4), his seat in the break room. Ideas: RSQ_EngineSurvey `14_COMPANION_IDEAS.md`.

## Rules that bind this work
- **No tests without his permission** (top of this file).
- A missing file: stop and tell him. No stand-in. No subagents or parallel workers without asking him, with a count and a cost.
- Commit and push before every reply ends. Say what was pushed and where. Nothing is done until he has worn it.
- Do not edit `Avatar/`, `TacticalRig/`, `SlowMo/`, any weapon set, VUOS, or the pathfinding library's repository.
