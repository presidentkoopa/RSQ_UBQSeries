# Rebuild lane: where it stands (written 2026-12-21 23:05 EST, for whoever picks this up)

**Newer: `design/HANDOFF_2026-12-22_NEW_SESSION.md`. Read that first.**

Read this first, then `design/REBUILD_HANDOFF.md` (the job and its rules) and the tail of `design/REBUILD_LOG.md`
(every decision, check and mistake, in order). This file is the short version of the log plus how to run things.

## 1. The job, in the owner's words

Maps of Chaos in the headset at a steady 72 frames a second (13.9 ms a frame), 60 at the very least, with every
feature, every setting's name and the look unchanged. QuestZDoom 17.3 is not changed. Nothing is ever written into
`__CurrentRotationDONOTDELETE`. He is not a programmer: plain words, what it means for his game first, short.

Standing orders he gave during the day (newest wins):

- Commit and push each tested step; batched rig checks when needed; carry on without asking.
- **A complaint is not an instruction.** Show what was found and the one change; wait for his word. Never widen a change.
- A change he could see is shown first and ships as an option with today's look as the default.
- No leftovers switched off: remove a thing properly or leave it ("you can't be littering my modset").
- Questions: ask them outright, with suggested answers (he answers fast when asked with the question card).
- "use the bridge and start now": timing batches on his PC may be queued without asking for a time; they wait while he plays.
- Order of work he set at 22:05, then 22:36: RSQ Avatar's holster handler (done as far as it pays), the other three
  bodies, **the lighting (in hand now)**, then the work order's remaining clean-up (Melee first).

## 2. Branches and what is on them

| Branch | What | Head |
|---|---|---|
| `rebuild-lane` (RSQ_UBQSeries) | the series clean-up, the log, this file, the test tools | see `git log` |
| `rsq-avatar-holsters` (RSQ_UBQSeries) | RSQ Avatar only (`Avatar/`); off `rsq-avatar` | `d9715dabd` |

Neither is merged anywhere. `TacticalRig/` is never touched on the Avatar branch (owner: the Rig is a separate mod).
Other repos read tonight and **not changed**: `RSQ_Castlevania` (`vr/avatar`), `SuperPunchOut` (`quest/`),
`RSQ_Jones` (`body/`), `RS_Avatar` (not this job at all).

## 3. What is on his PC

- `Desktop\RSQTEST`: build **R2** of the clean-up (12 packs of 18:50 + the corrected lighting pack of 19:00) **plus
  `RSQ_Avatar.pk3`** (build of `11fb32114`, 22:15) in place of `RSQ_TacticalRig.pk3`, which was moved, not deleted, to
  `E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane\rsqtest_set_aside`.
- Build **R3** (the later clean-up: Optimization's Platform row out, Door Numbers and Beacons deleted, more dead
  settings) is prepared (`overlay_R3.zip`, `rb_batch4.json`) and was **never delivered**. The file
  `work\structlane\RSQTEST_README.txt` holds R3's text: do not copy it over the Desktop README as it is.
- The Avatar on the branch is two commits ahead of the delivered one (the Name fix and the merge of this lane's Rig
  work): speed and tidying only. Not redelivered.
- `work\structlane\lv_*`: five timing-only lighting packs (section 6). Never deliver them.

## 4. Work order: done and not done

| Step | State |
|---|---|
| 0 Baseline | done (16:23): calm 12.7 ms, fight 14.4; lighting about 4.5 ms of the card's time |
| 1 Clean-up | about two thirds. Done: 98 settings `server` to `nosave`; dead code out of Tactical Rig, ShieldSaw, Grapple, Whip, Gun Cards, Miniboss, Optimization; Door Numbers and Beacons deleted; Combo Glow off by default. **Left:** Melee (prove Dempsey's 4-tic re-hit with a scripted punch test, fists in both hands; then delete the other eight moves: Star Punch, Juggle, Catch, Parry, Release, Taunt, Slam, Headlock Uppercut), Saber's unused pictures (sets S, L, M, N: files, MODELDEF blocks and names in one step), README fixes, CHANGELOG |
| 1½ Gray voxel question | not started; needs his look |
| 2 Tactical Rig | dead code out. The big rewrite the code read proposed ("state on change") is NOT where the time is: those five functions are about 0.06 ms a tic together on the rig. Not started, not recommended |
| 3 The lighting | **in hand**, section 6 |
| 4 Miniboss, 5 Melee + Distance Grab, 6 the rest | not started |

Open questions he has not answered: whether a gun's muzzle flash and explosion light on walls should also be off (he
said only "COMBO GLOW"); the decals (his words: "bad outlines, wrong shape, inconsistent seating... the same thing,
not even randomly rotated or slightly recolored": show before changing); explosions whiting out the screen (untraced).

## 5. RSQ Avatar (branch `rsq-avatar-holsters`): what was done

It is a mod of the series (`Avatar/`), the Doom body with its own copy of the Tactical Rig's holster code under the
same names. Three other packs carry copies of it under their own names with their own models: Simon Belmont
(RSQ_Castlevania), Little Mac (SuperPunchOut), Jones (RSQ_Jones). So `Avatar/` is the source they copy: body numbers
stay in the generated `zscript/rsqav/consts.zs`, never in shared code.

1. `Avatar/` holds everything the pack ships (was laid over `TacticalRig/` at build time).
2. The Rig's own torso, helmet, their nine settings and rows, 13 MB of models: out. The mod's mirror shows this body.
3. The dead gun-throw tracker and a duplicate hand reader: out.
4. **Holsters measured from the body**: `rsqav/handler.zs` `SolveFrame` (the frame, once a tic), `PinOrigin`,
   `FrameNow`, `Worn`; `rsqtr/body.zs` `Origin`; `rsqtr/rig.zs` calls `body.FrameNow` right after `body.Update`.
   Standing level nothing moves. Seated, another player's pawn or the body off: from the head, as before.
5. **Gun holster defaults from the worn body's joints** (`rig.zs` `BodyDefaults`, owner "yes" 21:53). On the Doom body
   within 0.3 mm of the old defaults; on the other three bodies hips 4 to 10 cm lower, shoulders 4 to 9 cm wider.
6. One menu entry "RSQ Avatar" (owner: merge). Pages keep their names `RSQTR_Options` / `RSQTR_Test`. The Rig's
   "Body" header is "Height" now. 16 new tips.
7. `static Num / Opt / Flag (Name n, ...)` instead of `String n`: 0.22 ms a tic less on the rig (1.18 to 0.96).
8. **Its holster code was older than this lane's Tactical Rig.** Three-way merged this lane's Rig work in
   (`d9715dabd`). Lesson: diff a copy against its source before optimizing it.

Not done there: headset judgment (his); the other three packs were not checked for whether they carry the holster
code at all; nothing was changed in them.

ZScript traps met: an `out Vector3` parameter aborts on this engine ("REGT_ADDROF not implemented for vectors":
return `bool, Vector3`); a "this tic" stamp must be `level.maptime + 1` because the first tic is 0.

## 6. The lighting (piece 3): the finding and the plan

**Finding, corrected at 23:55:** the first pair on his PC said `RF_Opening` answering "nothing known" at once takes
the frozen-fight frame from 15.5-15.9 ms to 11.3-11.8 ms. The second round said 15.6 to 13.8. His card was 20-49%
busy with something else during the batch, so between-launch numbers from tonight are not to be trusted: **Measured inside one launch at 00:40 on an idle card: `RF_Opening` costs about 0.6 ms a frame, `RF_LedgeAt` about
0.4, both together about 1.3.** So the corner table below is worth 0.6 ms at most. A cost map of all 26 shader
functions (rb012, pack `lv_map`, script `map` in `tools/costrig/pc/rb_job.py`) was queued at 00:45: read it before
choosing what to build. Measure it inside one launch before building (the log's
entry of 23:55 says how: gate the stub on a setting that costs nothing and toggle it, as `feat` does). From rb009 the same night: corner lines off -1.4..-1.7 ms, line glow off
-1.1..-1.4, ledge lines off -0.7..-1.4; floor glow, relief, blend, pixel glow, bullet marks: nothing measurable.

**Why:** `RF_Opening` (`TextureLights/tools/field/field.glsl:566`) finds how high the opening at a corner is (the
sill `zs`, the lintel `zl`). It reads 9 map cells on 2 layers (18 reads and more) and is asked by the corner line
(`RF_Upright`) and by line glow (`RF_PostLight`) for every pixel within 40 units of a corner. Its answer depends only
on the corner.

**Plan (designed, not built):** the script works each corner's answer out once and the shader reads it.

- Room for it: a material may bring 8 pictures and the world's 8 are taken (fldtex, rstlbatl, glxtex, hdrtex,
  rmltex, glftex, glctex, glstex); every texel of GLF / GLC / GLS / GLX is in use. `RSTLHDR` (256 x 256) keeps the
  rooms' palette in rows 4 to 249, three texels a sector, so only rows up to `4 + 3 * ceil(sectors / 256)` are used.
  The rows above are free on any real map: a hashed table there, 2 texels a slot (key: the corner texel's x and y
  & 255; then sill + 2048 and lintel + 2048 in 12 bits each, 0 for none; "known" is "either is not 0"). Two tries a
  corner. One header number says where the table starts and how long it is; 0 means no table.
- Never a wrong answer: the script uses the shader's own rule on the same painted (quantized) numbers. A corner it
  cannot place, a corner where one of the shader's three tests (the edge's reach against `far`, 1.3 units off the
  corner, 196 = 14 units squared along) comes within a hair of its limit, and a corner near anything that moves
  (use the rule behind the structure lane's NO LEDGE NEAR bits in `rstl/glow.zs`) is left out, and the shader runs
  today's loop for it. Today's loop stays in the shader as the fallback.
- Where to write: `TextureLights/zscript/rstl/glow.zs` builds corners (`glCornX`, `glCornY`, `glCornPart`, `glCn`) and
  edges (`glEd`, `glEx`, `glEy`, `glEh`); `rstl/field.zs` `HeaderPaint` paints `RSTLHDR`; the shader source is
  `TextureLights/tools/field/field.glsl`, built by `tools/field/build_field.py` (never edit a `.fp` by hand for
  shipping; rebuild in a scratch copy). `FieldAsk` finds the light by the word `RF_Field` in a shader file: do not
  rename it. Glow In The Dark and Tier Lights are one build: always delivered together.
- What the script side looks like (read 23:30, `rstl/glow.zs`): the map is worked out in cells of G x G texels
  (`GlowStep`), each kept as runs for 8 layers and painted later; a cell is worked out again only when a door or
  lift moves. Layers: 0 floor (height in red and green, distance + 32 in blue, + 128 a thin wall), 1 ceiling (the
  same; blue + 128: this texel's corner is an opening's edge), 2 the sector and the corner's code (`glCn`: 1 + 15 x +
  y in 14ths; red + 128: a door's, lift's, switch's or exit's line passes, `glUseT`), 3 and 4 the floor's and the
  ceiling's two nearest edges (`EdgeD` = 1 + quarter units, `EdgeA` = 256 to the turn), 5 the second edges' angles
  with the pointer `glPt` and `LedgeBits`, 6 and 7 the edges' heights (`EdgeH` = height + 2048 in 12 bits). The
  shader's `RF_Opening` reads exactly these numbers for the 3 x 3 texels round the corner, so the script can run the
  same rule on `EdgeD` / `EdgeA` / `EdgeH` of those nine texels.
- Three rules that keep the picture the same: (1) a corner's nine texels can lie in up to four cells: store its
  answer only when every one of them is worked out AND painted, and paint the table entry at least a tic AFTER the
  cells (an entry that arrives late costs nothing, the shader looks for itself; one that arrives early would differ);
  (2) a corner with `glUseT` on any of its nine texels, or in a cell that is ever worked out again, is never stored;
  (3) the borderline rule above (within a hair of a limit: not stored).
- Proof: the twin test below with `DIFF=1`, several maps, from the first frame, moving. Reads on a wall pixel should
  fall from 104 by about 12. Then the milliseconds on his PC.

**After that, by the read counts** (E1M1 start, his settings, reads a pixel): wall 104: Ledge 26 (LedgeAt 22), Neon
setup 17, PostLight 16, Opening 13, BlendGlow 9, Marks 8, Dust 6, Upright 6; floor or ceiling 94: Glow 16, FlatEdge
14, FlatCol 13, Wet 11. Reads are not milliseconds (the structure lane cut a quarter of them and saw nothing): time
each idea on his PC with a stub first, as was done for `RF_Opening`.

## 7. How to run things

### The Linux test rig (this cloud machine; rebuild it from the repo if it is gone)

`/home/claude/rig`: `r/` = `tools/rig/bin` plus the pins; `base.txt` = his 58-file load order (packs staged under
`/mnt/user-data/uploads/__CurrentRotationDONOTDELETE`); `data/qzdoom.ini` = his settings file.

    tools/costrig/run.sh <name> <secs> "<console script>"     # ORDER= INI= SWAPDIR= FIRST= EXTRA= RES= DUMP= MAP=
    # the standard check after any change: fight, save, load, fight on the full order with his settings
    F="summon ZombieMan; wait 10; summon ShotgunGuy; wait 10; summon DoomImp; wait 10; summon Demon; wait 10;"
    ORDER=<order file> INI=/home/claude/rig/data/qzdoom.ini bash tools/costrig/run.sh t1 600 \
      "+wait 105; god; give all; wait 100; $F +attack; wait 200; -attack; kill monsters; wait 35; save rbav; wait 35; load rbav; wait 105; $F +attack; wait 100; -attack; echo RBT_DONE; wait 5; quit"
    # passed = RBT_DONE in logs/t1.log and no "VM execution aborted". About 4,960 "nonexistent texture" GLDEFS
    # lines and 4 MancubusFlamethrowerCooldown warnings are his packs' own, the same before and after.

Script timing (per handler): `python3 tools/costrig/prof4.py <dir> <pk3>`, put the timed pack in the order file, load
`FIRST=<dir>/OPTB_Prof.pk3`, console `optb_all 1; ... echo OPTB PHASE idle; wait 1400; ...`, then
`python3 tools/costrig/med.py <run name>` (median of 20 reports). **Always old and new in turn** (A1 B1 B2 A2): the
machine wobbles 3% between launches and more between hours. A cut under about 0.03 ms cannot be shown. `SUB=<classes>`
splits a handler into functions: trust its calls a tic, not its ms for small functions. `COUNT=` does not compile for
play functions. Rig timings are about 3.4 times slower than his PC.

Pictures of the body: `Avatar/tools/rigtest/shot.sh` (a mirror room; poses by environment; negative head pitch
looks down). Frame dumps lag the tics on this machine: one pose a run, take a late frame.

### The exact-picture test for the lighting

    # once: /home/claude/rig/glt/{twin.py,readtwin.py,readdiff.py} and run_g.sh from tools/costrig; his.ini = data/qzdoom.ini;
    # fp/new = the lighting pack unpacked; /tmp/old_world.fp = today's shaders/rsqne/world.fp; mkdir cntp
    bash tools/costrig/twin.sh 3                 # reads a pixel by function, old and new, and how many pixels differ
    DIFF=1 bash tools/costrig/twin.sh            # every pixel: differs or not
    # old against old gave: 0 pixels differ (23:00). Two launches never give the same frozen picture: never compare
    # pictures between launches; the twin runs both programs on the same pixel of one launch.

The lighting pack as this lane ships it: `python3 tools/costrig/mklight.py <his delivered pack> <out>`.

### His PC, through the bridge

`E:\DOOMWork\_tools\claude_bridge_UZDXREMA\`: write `requests\<id>.req` (line 1 the action `python`, line 2 a script
under `E:\DOOMWork`, then its arguments one a line) with `device_commit_files`; the answer comes as
`responses\<id>.out` when the whole request ends. Each launch's numbers are in `work\structlane\result_<tag>.txt` as
soon as that launch ends (stage and read those; do not wait for the `.out`).

    sl_batch.py <jobs.json>      # [[tag, "time", <swap folder or ->, <script>, "-", ""], ...]
    # scripts in sl_job.py: all (processor then headset size), gpu (parts of the picture off), feat (the lighting's
    # settings off one at a time), still (the frozen fight, nothing switched), load, fight
    sl_make.py <overlay.zip> <build folder> [desktop]      # packs from the rotation's own with changed files put in

Launches are hidden and silent and wait up to ten minutes for his own game to end, then skip. `rb_avatar.py` (in
`tools/costrig/pc/`) is how one pack was put into RSQTEST and another moved aside. Timing-only shader stubs:
`tools/costrig/mkstub.py`. **Flaw in gpu / feat / still:** the fight is frozen but `+attack` is not, so missiles pile
up and "full" creeps about 1 ms through a launch: compare neighbours only, or write a script that lets go first.

## 8. Mistakes made today, so they are not made again

1. Took "i hate this" for an order, switched ten lighting reactions off and delivered. He wanted one (Combo Glow).
2. Said "RSQ Avatar" did not exist after searching one branch; then analyzed the wrong repo. Search every branch.
3. Proposed deleting the Rig's torso "for good", then leaving old code asleep. Neither: the Rig is its own mod, and
   nothing is left in a pack switched off.
4. Trusted a profile's ms for small functions; trusted four short timing runs. Use the long clock and alternate.
5. Optimized the Avatar's copy of the holster code for an hour before finding the lane already had those changes.
6. Spent the evening on a mod worth 0.1 ms a frame while the lighting, worth 4, waited. Say what a piece is worth
   before starting it.
