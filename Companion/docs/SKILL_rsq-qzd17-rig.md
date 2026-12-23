---
name: rsq-qzd17-rig
description: Use before running, testing or taking pictures of a QuestZDoom 17.3 mod (RSQ_UBQSeries and its weapon sets) on the Linux test rig in a cloud session, or before writing ZScript for it. Not for the REMA engine.
---

# The QuestZDoom 17.3 test rig, and what 17.3 really does

Written 2026-12-23 from one session's bring-up of the rig for RSQ Companion. Every line was run or read that day.
The owner: "im tired of you idiots having to learn the engine 30000 times". Read this first, then the handbook.

## Before anything

- **Testing: read the project's HANDOFF.md for where his word stands.** On 2026-12-23 he first said "no tests without
  permissioj" (every rig run needed his yes, a compile check included), then cleared batches of ten, then at 06:42 said
  "your restriction on testing is lifted, this work matters". If the handoff says nothing, ask once, naming the test, how
  long it runs and what it costs. Either way: say what you ran, and never call a thing tested that you did not look at.
- **A file is missing: stop and tell him.** No stand-in. Freedoom does not count. His IWADs are his and never go in a repo.
  On his PC: `E:\DOOMWork\doom2.wad`; `doom.wad`, `PLUTONIA.WAD`, `TNT.WAD` in
  `D:\SteamLibrary\steamapps\common\DooM VR\___Sourceport`. Copy them through the device bridge with his say.
- The full reference is RSQ_UBQSeries `tools/rig/HANDBOOK_test_rig.md` and `tools/rig/README.md`. Code beats both.
- The REMA engine has its own rig and its own skill. This one is the stock 17.3 build only.

## Bring-up

1. Copy RSQ_UBQSeries `tools/rig/bin` to a scratch folder, with `tools/rig/PINS` beside it. Never run in the repo.
2. One run:
   ```
   cd <copy> && env QZ_RES=200 EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout <secs> ./qz \
     -iwad <full path to wad> -file <FULL PATH of each pk3> -nosound -warp <map> -skill 3 \
     +logfile <full path>.log "+<console script>"
   ```
   `qz: engine OK` in the output means the engine came up.
3. A working wrapper is RSQ_UBQSeries `Companion/tools/rigrun.sh` (one copy of the rig folder per run, FAIL on a bad
   exit or any script error in the log).

## What bites

| It looks like | What it is |
|---|---|
| Your pack did nothing, no error | You gave `-file` a relative path. The launcher changes folder first and a missing pack is dropped without a word. **Always full paths** |
| Your console script did nothing | `wait N` counts tics, and the level needs 30 to 60 before it ticks. Start every script with `wait 50` |
| The run "passed" on a script that does not compile | A compile failure can exit 2 with the wrapper still printing ok. Fail on a non-zero exit AND grep the log for `Attempt to`, `, line N:`, `Script error`, `VM abort` |
| Runs are slow | It runs in real time: 60 game seconds is about 62. `i_timescale` does nothing. Two cores: two runs side by side, each in its own copy of the rig folder |
| An engine keeps running | Kill only your own, by its log path: `pkill -f "<that run's log>"` |
| `+forward` does nothing | The rig is in VR mode. Walk with `qz_lstick "0 1"`, stop with `qz_lstick "0 0"` |
| `screenshot` gives garbage | Use the frame dump (below) |

## Pictures

`QZ_RES=480 QZ_DUMP_EVERY=<n> QZ_DUMP_DIR=<full path>` writes `f00000.ppm` every n rendered frames of the left eye.
Convert the few you want to PNG and delete every `.ppm` at once: an unthrottled dump has filled the disk before.
`QZ_RES=960` for a close look. Look at the picture yourself before you say what it shows.

## Driving the player (console, inside the script)

- Head: `qz_hmd "x y z pitch yaw roll"` (metres, degrees). `qz_hmd "0 1.6 0 0 120 0"` turns the view 120 degrees.
- Hands: `qz_rhand`, `qz_lhand`, same six numbers. Grips and triggers: `qz_lgrip 1`, `qz_rgrip`, `qz_ltrigger`, `qz_rtrigger` (over 0.5 is pressed).
- `+use; wait 4; -use` presses Use. It reaches an actor's `Used(Actor user)`.
- A grip arrives in `InputProcess` as a key: 446 the main hand, 443 or 436 the other (RSQ Distance Grab's `rsqdg_keys_main` / `rsqdg_keys_off` when loaded).
- **Turn the player, not the head, to face something:** `vr_snapTurn 120` then one flick `qz_rstick "-1 0"; wait 4; qz_rstick "0 0"`
  turns him 120 degrees left, and the hands turn with him. `qz_hmd` yaw turns the view but leaves the hands where they were.
- **Gestures that worked** (left hand, the head at 1.6 m): a fist over the eyes `qz_lhand "-0.15 1.85 -0.30 30 0 0"` then
  `qz_lgrip 1`; an arm out and level `qz_lhand "-0.2 1.35 -0.75 30 0 0"`; pointing at the floor ahead, the fourth number 38 to 52;
  a pull to the chest: the third number from -0.75 to -0.25 inside 12 tics with the grip held.
- **To force what will not happen by itself** (a catch-up, a death), load a test-only pack after the mod: an EventHandler that
  calls the thing at a known tic and prints what it finds (`Companion/tools/catchtest`). Never put that in the shipped pack.
- In script the hands are `pmo.AttackPos`, `pmo.OffhandPos`, `pmo.AttackDir(pmo, angle, pitch)`, `pmo.OffhandDir(...)`, live when `pmo.player.PlayInVR && pmo.OverrideAttackPosDir`. Fingers and the trigger's travel cannot be read.

## ZScript on 17.3: measured, not remembered

- `version "4.14"`. The engine is GZDoom 4.14.3 underneath.
- **Names ignore case.** A function, a field, a local and a constant must not share a name in any casing (`STEP` and `step`, `Pose` and `pose`). One such clash compiled and was silently wrong.
- A run-time script error ends the session. There is no loop guard. Bound every loop.
- A map's `EventHandler` gets no `WorldLoaded` when a saved game loads. Rebuild transient data when it is first asked for.
- Every non-transient field is saved. There is no `Array<Vector3>`: keep parallel arrays.
- An actor on `TNT1` is never drawn, model or not. Give a model actor a clear-pixel sprite of its own.
- A MODELDEF block binds to exactly the class it names, not its children.
- `Level.ExecuteSpecial` runs a line's special and leaves the line alone. `Line.Activate` clears a special that does not repeat: one call can spend a one-time door or switch.
- A locked door asks the ACTIVATOR's keys. To open one for the player, the player's pawn is the activator.
- Flags do not stop an actor using a teleport line. To keep an actor from working lines, veto in `WorldLinePreActivated` (`e.ShouldActivate = false`).
- `Monster` is a bundle of eight flags, three of which work lines by touch. Set flags one by one on anything that must not change the map.
- The facts and their sources: RSQ_EngineSurvey `QZD_17.3/` (index `apply/00_INDEX.md`; rig answers in `apply/11_COMPANION.md` section 7a).

## Putting a mod into the series

Folder and prefix; `build.sh`; a row in `tools/build_all.py` and a block in `build_all.sh`; a line in
`tools/rsmenu/gen_rsmenu.sh` and the stamped `rsmenu.zs`; the parent block of `tools/rsmenu/parent_block.txt` in its
MENUDEF with a `// tip:` on every row; a look in `tools/rsmenu/rstips.py`; then `python3 tools/rsmenu/menutool.py tips <Mod>`
and `check <Mod>` until it says OK; a row in `WHO_OWNS_WHAT.md` and in the series README; one `HANDOFF.md`, 150 lines at most.
Build with `python3 tools/build_all.py <Mod>`. Another lane pushes to `main` all day: `git pull --rebase` before every push.

## A 3D body for an actor

RSQ Avatar's body is fifteen rigid MD3 pieces and a two-bone limb solver. `Companion/tools/wear_avatar.py` copies the
models, the maths and the measures out of `Avatar/` under another prefix without touching `Avatar/`; `Companion/zscript/rsqco/body.zs`
poses them. `Companion/tools/look.py` draws a pose outside the engine, from the same models, before any rig run.
