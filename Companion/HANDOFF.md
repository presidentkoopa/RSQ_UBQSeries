# HANDOFF: RSQ Companion, 2026-12-23 08:00. In the series, on main. 3D, orders, fights, DOWN, climbs, dodges, MOVES LIKE A FILMED MAN. Rig-checked. Not worn

**TESTING. His word, 06:42: "your restriction on testing is lifted, this work matters."** Before that, the same day:
"no tests without permissioj" (04:17), then batches of ten (06:24). So: run what the work needs on the rig, say what was
run, and call nothing tested that was not looked at. Subagents and big jobs still need his yes first (the rules below).

**What this is, his words, 05:17: "Indidpently operating VR co op Doom companion". "no one has ever done this befor.e"**
Stock QuestZDoom 17.3. Brief: `Companion/docs/BUILD_BRIEF.md`; evidence: `11_COMPANION.md`
beside it. This file is the current state; a lane reads it first. One file, overwritten each session.

## His words (2026-12-23)
- "Faux local Co-Op with a fellow 3d Space Marine." "target pcvr i9 9900kf 3080ti." "QZD for now." "a PoC companion,
  someone i expect to be reliable across any map". 03:34: "we're stayin together! set reminders every few mintues".
- On dying, 03:40: "it partakes in the RSQ Series, it can go DOWN and be revived by looking for its target, or if we
  get to it and press use before time is up?"

## THE BODY IS RSQ AVATAR'S. This lane got it wrong first; do not repeat it
He said Avatar in his first message. This lane put the body last and gave him a sprite as Test 1. 05:57: "i thoguith we
were buulding a 3d I SAID AVATAR LIKE TEN TMIES". The body came the same hour: `zscript/rsqco/body.zs`.
- `tools/wear_avatar.py` READS `Avatar/` and writes into `Companion/` only: both bodies' fifteen MD3 pieces (`models/rsqco`), `MODELDEF.txt`, and Avatar's limb maths and measures as RSQCO_ names (`gen_avatar.zs`). Run it again when Avatar changes (last: `e885f121d`).
- **Doomguy's hands (his word 06:34: "my avatar of that same model ha sfixed hands why doesn't he"):** the avatar he wears gets them when a gun pack is built (RSQ_VanillaDoomGuns `avatar/dg_hands.py`, `solid.py`), not from `Avatar/models`. `wear_avatar.py` now runs those two tools: the first body's gauntlets in his green, a 3 cm wrist in his sleeves. Seen on the rig.
- A pose is where the hands and feet should be; the limbs are solved every tic (no drawn frames). Standing, walking and
  running are a filmed man's (HIS CAPTURED MOVES below); in the air, a hand up, a nod, DOWN, the ledge are hand-written.
- Options > RSQ Companion > Body: The Other One (whichever marine he is not wearing in Avatar), Marine, Doomguy, Flat.
- **Checked on the rig, 06:30:** both bodies stand in the game (`renders/first_look.png`); Use gave "ORDER stay"; the
  three hand orders fired from the rig's left controller (`qz_lhand`, `qz_lgrip`): stay, a refused "go there", come along.
  06:50: the walk, a drop off a ledge (the air pose), the hand up and the nod seen in frames (`renders/walk_and_drop.png`), small.
  07:00: the hand up at the shoulder seen; "go there" walked 288 units to its post; the catch-up forced twice by
  `tools/catchtest`: unseen both times, no fog. HOW TO DRIVE THE RIG'S HANDS: `docs/SKILL_rsq-qzd17-rig.md`.
- **Orders** (`marine.zs` Order, `hands.zs`): Use, or by hand with an empty hand and the grip shut. "Go there" only to a
  place he can see and walk straight to; else a shake of the head. The way round waits on the line graph.

**DOWN is RSQ SlowMo's** (`SlowMo/zscript/rsqsm/down.zs`, `design/NEAR_DEATH.md`; asked by name through
`RSQSM_Service`). The companion's DOWN is Stage 3: it goes down instead of dying, and gets up when what downed it is
dealt with or he reaches it and presses Use in time. Read those files first; do not change SlowMo without asking him.

## Where it lives. His word, 06:06: "just get him into the fucking series he isn't a fucking gadget"
- **On `main`**: folder `Companion/`, pack `pk3/RSQ_Companion.pk3`, prefix
  `RSQCO_` / `rsqco_`. In `tools/build_all.py`, `build_all.sh`, `tools/rsmenu/gen_rsmenu.sh` and `rstips.py`; a section in
  `WHO_OWNS_WHAT.md`; a row in the series README. Radiant Silvergun Options has its row; `menutool.py check Companion` is OK.
- Branch `companion-not-tested` is merged and no longer used. It is not deleted: branches are his.
- **His to look at:** the menu's tips and the README are this lane's own words; no icon or title art exists for it.
- **Reminders, 06:07:** "set reminders to deliver thate xactr thign". One is kept running, a few minutes apart, until he says stop.

## The rig, as brought up in this session
- `doom2.wad` is his: `E:\DOOMWork\doom2.wad`, 14,604,584 bytes, md5 `25e1459ca71d321525f84628f45ca8cd`, copied
  through the device bridge (read-only access to `E:\DOOMWork`). It is not in the repo.
- `doom.wad`, `PLUTONIA.WAD`, `TNT.WAD` are his too (`D:\SteamLibrary\steamapps\common\DooM VR\___Sourceport`, his yes
  03:54 and 03:56). All on the rig; the first map of each and of every set in `WADs/` boots.
- Engine: `tools/rig/bin` copied to a scratch folder with `tools/rig/PINS` beside it. `qz: engine OK` on every run.
- `Companion/tools/rigrun.sh <name> <secs> "<console script>" <pk3...>`: one headless run; FAIL on a non-zero exit
  or any script error. **Give every pack by its full path**: the launcher changes folder first, and a missing
  `-file` is dropped without a word.
- `vm_jit` is off on the rig. That says nothing about his PC build.

## Stage 0: what the engine answered (the table: RSQ_EngineSurvey `QZD_17.3/apply/11_COMPANION.md` section 7a)
Doom-format lines hold ZDoom specials at run time; `Monster` is eight flags the marine must not take; a locked door asks
the ACTIVATOR's keys (so it is run with the player's pawn, after his `CheckKeys`); any walker can use a teleport line
(so the guard is `WorldLinePreActivated`, not flags).

## Following: where it stands (the files: `lines.zs`, `marine.zs`, `handler.zs`; test only: `tools/walker`, `scenario`, `rig*.sh`)
**The 24-map sweep, a minute each** (`tools/maps24.txt`; the walker moving the player, monsters killed, god mode; as a
sprite, before the body and the fight): no script error on any. The marine used a line itself once (a lift, doom E1M3),
fell back to the trail once, took the catch-up three times ("no room here" doom2 MAP05; "no way through" doom E1M3 and
TWID2 MAP03). **Read it as "it follows and nothing breaks", not "it is reliable":** the walker covers 5 to 37 sectors of
100 to 440 in a minute and the first 12 maps ran with a worse walker. NOT RERUN since the body, the fight, DOWN or the moves.

**Scenario tests, 20 runs** (`tools/scenario`: the player is put through one line while the marine is held, then it
is let go and must arrive beside him with no catch-up):
| Case | Result |
|---|---|
| A door that shut behind him | 3 of 3: opened it itself and came through (doom2 MAP01, TNT MAP01, Plutonia MAP01) |
| A locked door, without and with his key | refused 3 of 3; opened in his name 2 of 2 (doom2 MAP11, MAP05) |
| A walk-over teleporter | 3 of 3: followed him through (doom2 MAP05, MAP11, Plutonia MAP01) |
| A ledge of 64 to 400 units down | 2 of 2: walked off after him (doom2 MAP01, doom E1M3) |
| A lift | 2 of 2: boarded, rode up, got off (doom2 MAP11, doom E1M3). It did not have to CALL the lift in these |

Known, not fixed: a door can close on him (he sits in it until "no room here" lifts him out after half a second; better:
open it himself). The rig's own config has `rsqco_debug` on; his install defaults to off.

## Asked by him while this was being built (2026-12-23)
- Side mission (GlowSpots), the research lane's report and this lane's reading of it, Brutal Doom 22's marines (his rule,
  05:16: take nothing, be onto its ideas more than it is) and the ideas list are RSQ_EngineSurvey `QZD_17.3/apply/` 12 to 14.
  THEY WERE FILED THERE BEFORE HIS 07:38 WORD AND ARE NOT TO BE TOUCHED OR ADDED TO; whether they stay is his to say.
- **A second companion is in the series:** `Gadgets/zscript/rsqga/companion.zs`, the Beacon's marine, another lane's. Not
  this lane's to edit. The break room exists: `ArcadeSystems/`.

## THE FIGHT (07:20; `marine.zs` Fight, `body.zs` the gun). Checked on the rig, not worn
- **The gun is his own Doom II shotgun** out of his Vanilla Doom VR pack (`tools/take_gun.py` reads
  RSQ_VanillaDoomGuns `pk3/Vanilla_Doom_VR_Arms_Test_3.pk3`; `MODELDEF.gun`, `models/rsqco/gun`). Centimetres, x along the aim.
  Carried low across the body, at the shoulder when he has a target; right hand on the wrist, left under the pump; flash, kick, pump.
- **Four rules** (report changes 2 and 3): his target first and never wake a monster; never through him (holds fire, steps
  aside); cannot finish what he hurt in 5 s, nor a boss; no damage to what he cannot see unless it is on him.
- `rsqco_credit` (default on): the player is the source of every hit, as the series' sentry does. `SoundAlert(leader)` per shot.
- **Rig:** shot an imp, zombiemen, a Hell Knight (4 shots, 60 to 80 each); held and stepped round with the player in line;
  Hold Fire held for 90 tics. Bug found and fixed there: aiming from the muzzle at a point-blank target never settled.
- **Orders as items** (`commands.zs`, his word 06:57: "how about a quickwheel for commands, as well?"): four INVBAR items, so
  RSQ Wheel's ITEMS ring shows them; used from the console with the Wheel loaded, each fired. Not opened on the ring by hand.
- **Mic (06:57 "does QZD have mic support?"): no.** No RECORD_AUDIO permission, no capture call, nothing in script.

## DOWN AND HIS MOVES (07:50; `marine.zs`). Checked on the rig with `tools/downtest`, not worn
- **DOWN, his words 03:40** ("revived by looking for its target, or if we get to it and press use before time is up"): only a
  monster hurts him (`+SHOOTABLE`, health 100; the handler takes SHOOTABLE off for the length of each of the player's own
  hitscans, `WorldHitscanPreFired`); a killing hit holds him at 1: DOWN. Up at full health when his target dies or on Use.
  Clock 20 / 14 / 8 s. **This lane's call for what he did not say:** time up means 20 s more, then up by himself at 25. Never dies.
- **Rule 5 of the fight** (seen on the rig: he killed six zombiemen while the player fired nothing): at well under half his
  rate while the player has hurt nothing for 5 s. What he hits turns on him 1 time in 3: that is how he comes to be hurt.
- **His moves are ZMovement 3.2.1's (Ivory Duke), credited in CREDITS.txt.** The owner attached the pack "for him" (07:01) and,
  when this lane hedged over its licence, 07:10: "if you're gonna be a bitch about zdoom mod credits, read the fuckin credits
  for the RSQ ser... GET THE FUCK TO WORK". **So: a ZDoom mod he hands over is used as the series uses them, with credit.**
  Ledge grab (24 to 1.2 heights; rig: MAP01's 48), jump and second jump where his trail leaves the floor (not seen on the
  rig), dodge from a monster's missile (rig: an imp's ball, no hurt; missiles are not in the blockmap, the handler lists them).
- "Beside you" is now within one step of height, not two: he can climb.

## HIS CAPTURED MOVES (08:25; `moves.zs`, `body.zs`, `tools/mocap`). Checked on the rig, not worn
His word, 07:36: "non commercial personal project ... get that carnegie shit."
- **Source:** the Carnegie Mellon Graphics Lab Motion Capture Database, B. Hahne's BVH conversion (free to use, its own words
  in `tools/mocap/bvh/READMEFIRST.txt`; credited in CREDITS.txt). Read from github una-dinosauria/cmu-mocap by partial clone
  (only the clips asked for; the whole set is 2 GB). The ten clips in use are in `tools/mocap/bvh/` gzipped (2.7 MB).
- **`tools/mocap/bvh2moves.py`**: a clip in, a table out (`RQCMOVES.txt`, a lump in the pack): per tic the hips, the chest's
  forward and up, the head, each ankle and foot's turn, each wrist. In leg and arm lengths, so both bodies use it.
  `clips.txt` says which clip and which seconds. `--stats` says what a clip holds; `--sheet` draws the table as stick men.
- **In the game** (`rsqco_mocap`, menu "Captured Moves", default on): `ready` (standing, knees bent), `walk`, `run` (from 9
  units a tic), `back`. Hips, chest and feet are the filmed man's; the gun stays in both hands on the chest, the head still
  looks where he looks. DOWN and the ledge stay hand-written and he eases between (`cap`). A new move is eased in over 7 tics.
- **HIS FEET SLIDE and always will:** a Doom marine covers ground five to ten times as fast as a man. The stride runs at
  the filmed pace, at most 1.3 times it.
- **One-off moves** (`body.DoMove(name, yaw, rate)`; "Play" cannot be a method's name, `play` is a keyword): `roll`, a dive
  roll, on his dodge, the way he is thrown; `rise`, off his knee when he gets up from DOWN. The gun is not shouldered in one.
- **The carried gun turns with his chest** (lean, roll), not with the map: it is placed in the chest's own axes.
- **Converted, in the table, NOT WIRED:** `duck`, `getup` and `fall` (flat on his face: DOWN is still one knee, this lane's
  call), `jump`, `crouch` (crouched walk). Fetched, not converted: sideways steps (69_42, 83_xx), turns, a limp, idles.
- **Rig (`tools/movetest` modes 1 to 4, `tools/rigmove.sh`: a stage across the view, the eye riding beside him):** ready, walk,
  run, the roll and the rise seen close (`renders/captured_walk.png`, `captured_run.png`, `captured_roll.png`). A real dodge
  from an imp's ball, DOWN and up, a fight (5 shots, 4 kills), 30 s of doom2 MAP02: no script error. NOT SEEN: `back`, the
  first marine's body (pictures are Doomguy), a save and load, aiming while he runs.

## Next, in order. His word 07:41: "WHAT THE FUYCK IS THIS GOOD FOR UNTIL MORE IS BUILT?" BUILD FIRST; sweep after a batch
1. His legs go the way he travels while his chest faces his aim (today he runs "forward" whichever way he slides): sideways
   steps, turns on the spot. Then a hit reaction, idles, hand signals, the duck, the crouched walk.
2. **The animation research was NEVER RUN** (his word, 08:02: "we never sent a new lane on one"). The prompt sits unused in
   `docs/ANIMATION_BRIEF.md`. Do not wait on it or speak as if it exists. This lane picks clips from Carnegie Mellon's index.
3. **He wears it.** Asked: the body, how he moves, how close he stands, the catch-up, DOWN's clock, which mods he loaded.
4. In a fight: cover, backing off from what is too big, a reload, the muzzle flash seen. His target marked while DOWN; a voice.
5. The slower ladder; scored standing spots. The line graph (Stage 2), so "go there" finds the way round. Leading. The break room.
6. The 24-map sweep with all of it in (last whole one was the sprite; 22 of 24 ran with the body, fight, DOWN: no script error).

## Rules that bind this work
- Testing is open since 06:42 (top of this file). Say what was run. **A rig run over a minute goes in the background:** a
  seven-minute blocking sweep left him unanswered (07:41: "WHY THE FUCK DID IT TAKE SO FUCKIN LONG TO REPLY").
- A missing file: stop and tell him. No stand-in. No subagents or parallel workers without asking him, with a count and a cost.
- Commit and push before every reply ends. Say what was pushed and where. Nothing is done until he has worn it.
- **Nothing of this project goes in RSQ_EngineSurvey: no handoff, no brief.** His word, 07:38, when this lane had put its build brief and two research briefs there: "GET IT THE FUCK OUT OF THERE AND WHERE IT NEEDS TO GO". They are `docs/BUILD_BRIEF.md`, `docs/RESEARCH_BRIEF.md`, `docs/ANIMATION_BRIEF.md` here.
- Do not edit `Avatar/`, `TacticalRig/`, `SlowMo/`, any weapon set, VUOS, or the pathfinding library's repository.
