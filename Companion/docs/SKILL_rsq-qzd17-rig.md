---
name: rsq-qzd17-rig
description: Use before running, testing, driving the headset and controllers of, or taking pictures of a QuestZDoom 17.3 mod (RSQ_UBQSeries, its weapon sets, BD22 VR Reloaded) on the test rig, or before writing ZScript for 17.3. Not for the REMA engine.
---

# The QuestZDoom 17.3 test rig: the whole of it

The owner, 2026-12-23: "im tired of you idiots having to learn the engine 30000 times" and "the complete skill for using
the motherfuckin quest rig". This is that. Marked **(ran)**: done in the session that wrote this. Unmarked: from the rig's
own handbook and readmes, which were read in full but not all re-run. The sources, when this and they disagree, win only
after the code: RSQ_UBQSeries `tools/rig/HANDBOOK_test_rig.md`, `tools/rig/README.md`, `TestRig/README.md`.

## 1. What it is, and what it is not

- **The Linux rig (`tools/rig`) is the Quest's half of the engine.** The real QuestZDoom 17.3 (gzdoom 9afc750, questzdoom
  a85c819; engine 4.14.3, ZScript 4.14.2), built for Linux on its **OpenXR path**. Only the headset layer is replaced: a glue
  file takes the head and both controllers from console variables, renders with software GL and no window, and can write the
  left eye to files. It runs in a cloud session.
- **The Windows rig (`TestRig/`) is the PC's half**: his desktop build with the OpenVR runtime faked (section 9). It runs on
  his PC only. The two paths differ in how a hand's place and angles reach script, so a thing right on one is not proven on
  the other. He plays on PC VR.
- It never ships. It is not a headset test. It cannot say how anything feels. "Nothing is done until he has worn it."
- **The version guard:** the launcher `qz` refuses any engine that is not what `PINS` says and prints `qz: engine OK: QuestZDoom
  qzd17.3 (9afc750...)` on every launch. Anything else: stop. A wrong engine once ran silently for a day and every result was void.

## 2. Before you run

- **Testing: read the project's HANDOFF.md for where his word stands.** On 2026-12-23 he said "no tests without permissioj",
  then cleared batches of ten, then "your restriction on testing is lifted, this work matters". If the handoff says nothing,
  ask once, naming the test, how long it runs and what it costs. Always say what you ran. Never call a thing tested that you
  did not look at.
- **A file is missing: stop and tell him.** No stand-in. Freedoom does not count. His IWADs and mods are his and never go in a
  repo. On his PC: `E:\DOOMWork\doom2.wad` and `1.00_brutal22test6.pk3`; `doom.wad`, `PLUTONIA.WAD`, `TNT.WAD` in
  `D:\SteamLibrary\steamapps\common\DooM VR\___Sourceport`. Copy them through the device bridge with his say (ran).
- No subagents or parallel workers without asking him first.

## 3. Bring-up in a cloud session

**The plain way, for any series mod (ran):**
1. Copy `tools/rig/bin` to a scratch folder and put `tools/rig/PINS` beside its files. Never run inside the repo: the engine
   rewrites its ini on exit.
2. One run:
   ```
   cd <copy> && env QZ_RES=200 EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout <secs> ./qz \
     -iwad <full path to wad> -file <FULL PATH of each pk3> -nosound -warp <map> -skill 3 \
     +logfile <full path>.log "+<console script>"
   ```
   Doom 1 warps as `-warp <episode> <map>`.
3. A wrapper that does this, one copy of the rig per run, and fails on a bad exit or any script error:
   RSQ_UBQSeries `Companion/tools/rigrun.sh <name> <secs> "<script>" <pk3...>`.

**The handbook's way, for the BD22 weapon sets:** `sh tools/rig/setup.sh` (test packs and the engine check; `setup.sh build`
rebuilds the engine from PINS, 20 to 40 minutes), then from `tools/rig`:
`RSQ_GAMEDATA=<folder with doom2.wad, brutal22test6.pk3, BD_VoxelPack.pk3> flock -o -x <lock> python3 rig.py <name> '<script>' <secs>`.
Load order is always doom2, brutal22test6, BD_VoxelPack, the pack, the probe. `B22_PK3` picks the pack, `B22_RIG` the engine
folder (a folder with `bin`'s files plus `PINS`), `B22_NOPROBE=1` leaves the probe out, `B22_IWAD` / `B22_BD22` / `B22_VOX`
override single files. `-warp 1` is required with BD22 (its title map swallows `+map`).

## 4. The console script

- Console commands chained with `;`. `wait N` waits N tics, 35 a second. **End with `quit`**, and still give a timeout.
- **Start with `wait 50`**: the level does not tick for 30 to 60 tics, and what you send before that is lost (ran).
- `wait` inside an alias does not fire.
- `give <class>`, `+attack` / `-attack`, `+reload`, `+altattack`, `+use` are what key binds send. `+use; wait 4; -use` reaches
  an actor's `Used(Actor user)` (ran). **`+forward` does nothing: the rig is in VR mode. Walk with the stick.**
- A cvar that is a button is a held button: set it, `wait 3`, set it back.
- A netevent runs a tic or two after it is sent. Pose, wait 2 or more tics, then read.
- A manual `netevent` is `e.IsManual`: handlers that ignore manual events will ignore yours. Drive the real input instead.

## 5. The headset and the controllers

Stage space: metres; +X right, +Y up, -Z forward. Then pitch, yaw, roll in degrees.

| cvar | default | what |
|---|---|---|
| `qz_hmd "x y z p y r"` | `0 1.6 0 0 0 0` | the head |
| `qz_rhand "..."` | `0.25 1.3 -0.3 30 0 0` | the right controller. **Pitch 30 is level** (`vr_weaponRotate -30`) |
| `qz_lhand "..."` | `-0.25 1.3 -0.3 30 0 0` | the left controller |
| `qz_rtrigger` `qz_rgrip` `qz_ltrigger` `qz_lgrip` | 0 | 0 to 1; over 0.5 is pressed |
| `qz_rstick` `qz_lstick` `"x y"` | `0 0` | the sticks, -1 to 1. Left stick walks: `qz_lstick "0 1"` forward, `"0 -1"` back (ran) |
| `qz_rbuttons` `qz_lbuttons` | 0 | button bits held while set: A 1, B 2, X 256, Y 512, menu 1048576, stick click 2147483648, thumbrest 16 |

- Start poses can be env vars: `QZ_HMD`, `QZ_RHAND`, `QZ_LHAND`.
- **What the engine makes of them, right-handed:** trigger is fire; A is use (Enter in a menu); B is Back in a menu; the gun
  hand's grip is the shift layer (and stops turning); right stick y is weapon wheel and menu up and down; right stick x turns;
  left stick walks; menu button is Escape. `vr_control_scheme 10` is left-handed: the left controller is the gun hand.
- **A grip reaches `InputProcess` as a key (ran):** 446 the main hand, 443 or 436 the other (RSQ Distance Grab's
  `rsqdg_keys_main` / `rsqdg_keys_off` when it is loaded).
- **Turn the player with the stick, not the head (ran):** `vr_snapTurn 120` then `qz_rstick "-1 0"; wait 4; qz_rstick "0 0"`
  turns him 120 left and the hands come round with him. Over 10 it is a snap per flick (x past 0.6; back under 0.4 before
  the next). 10 or less is a smooth turn every render frame. `qz_hmd` yaw turns the view and leaves the hands in the room.
- **`qz_hz <n>`** holds the render loop to n frames a second, as a headset does. Unpaced the rig runs 120 to 260. Use it for
  anything a smooth turn or a per-frame effect depends on.
- **`qz_aimroll 1`** makes `AttackRoll` / `OffhandRoll` read the roll you set exactly. With 0 (the default) the roll is not
  kept through the weapon's 30 degree turn. The older hand tools (`handrot.py`, `brk.py`, `pump.py`) model 0.
- **`qz_state`** prints what the engine read: frame count, menu or game, head angles, the turn, both hands' angles.
- **`rig_key <key> [down|up|tap]`** posts one key event as a controller button does (`Pad_A`, `Pad_B`, `Axis4Plus`, `Escape`,
  `K`, `#37`): `rig_key Pad_A` in a menu is Enter. Menus: the menu button opens the main menu, the right stick moves, A selects.
  A stick move closes a yes/no box unanswered, as on a Quest.
- **Drive the hands every tic from ZScript:** a test pack sets `qzt_lhand`, `qzt_rhand`, `qzt_ltrigger`, `qzt_lgrip`,
  `qzt_rtrigger`, `qzt_rgrip`; a non-empty value replaces the `qz_` one. For swings and anything faster than a console script.
- `tools/rig/engine/pose.py F L U` (and `rig.lpose`): a point F cm forward, L left, U up in the gun's frame, as a `qz_lhand` value.
  The off hand is the gun hand mirrored.
- **Gestures that fired (ran;** left hand, empty, head at 1.6 m**):** a fist over the eyes `qz_lhand "-0.15 1.85 -0.30 30 0 0"`
  then `qz_lgrip 1` for 30 tics; an arm out and level `qz_lhand "-0.2 1.35 -0.75 30 0 0"`; pointing at the floor ahead: the
  fourth number 38 to 52; a pull to the chest: the third number from -0.75 to -0.25 inside 12 tics with the grip held.
- **In script the hands are** `pmo.AttackPos`, `pmo.OffhandPos`, `pmo.AttackDir(pmo, angle, pitch)`, `pmo.OffhandDir(...)`,
  `AttackAngle` / `AttackPitch` / `AttackRoll` and the Offhand three; live when `pmo.player.PlayInVR && pmo.OverrideAttackPosDir`.
  Fingers and the trigger's travel cannot be read. Script cannot tilt or shake the view.

## 6. Reading what happened

- `<name>.log` is the engine's `+logfile`. **A fatal script error is only there**, not in the redirected output. Always read it.
  The redirected output has the launcher's `qz: engine OK` line.
- **A clean log proves nothing by itself.** Check the pack was loaded (`adding <pack>, N lumps`) and the map started
  (`MAP01 - Entryway`). A pack that is not found gives a perfectly clean log.
- Fail on a non-zero exit AND on any of: `Script error`, `VM execution aborted`, `Attempt to`, `, line N:`, `Unknown class`,
  `Too many`, `exception`. A compile failure can exit 2 while a wrapper still prints ok (ran).
- **To prove a code path ran, print from it** (`Console.Printf("MYTAG ...")`), run, grep. A clean compile is exactly what dead
  code looks like. Put standing prints behind the mod's debug cvar.
- **To force what will not happen by itself** (a catch-up, a death, a monster's shot), load a test-only pack after the mod:
  an EventHandler that does it at a known tic and prints what it finds (ran: `Companion/tools/catchtest`). Never in the shipped pack.
- Probes that come with the rig: `probe/` (`B22 ...` lines for the weapon sets: reload tables, what each hand holds, shots,
  psprite offsets), `probe_input/` (`netevent rp_pose`: one `RP` line with the player's angle and every hand field;
  `netevent rp_every N`; an `RPM` line on every menu and row change; `openmenu RigProbeMenu`).
- `QZ_SNDLOG=1` prints `QZSND <tic> <sound> ...` for every sound started.
- `python3 inputproof.py roll|turn|menu --run` proves the rig's own input on the engine and exits 1 on a failed check.
- Drivers for the weapon sets: `mags.py`, `pump.py`, `brk.py`, `m203.py`, `grip.py` (off-hand reloads), `spintest.py`,
  `holdtest3.py`. They read the pack's own tables from a boot log, so boot the pack first.

## 7. Pictures

- `QZ_RES=480 QZ_DUMP_EVERY=<n> QZ_DUMP_DIR=<full path>` writes `f00000.ppm` every n rendered frames of the left eye (ran).
  200 is the default and fast; 480 to look at; 960 for a close look.
- **Convert the frames you keep to PNG and delete every `.ppm` at once.** An unthrottled dump filled the shared disk twice.
- The engine's `screenshot` returns garbage in VR mode.
- `cmp2.py <packA> <packB> <Gun,...> <tag>` lays two packs side by side, one gun a row. Gun names are class names; a wrong
  name still writes a picture, of the start rifle.
- To photograph an actor, turn the player to it (section 5), not the head, and wait for the turn before the frames you keep.
- Look at the picture yourself before you say what it shows. Say how small the thing was in it.

## 8. The machine

- 2 cores, 8 GB. An engine run takes 250 to 800 MB. **The handbook's rule is one engine at a time**, under a lock:
  `flock -o -x /home/claude/rig.lock <command>` (`-o` so a stray child never keeps the lock). Two light runs side by side,
  each in its own copy of the rig, worked at `QZ_RES` 200 and 480 (ran); do not do it for timing tests.
- **Timing tests (flicks, held gestures) fail falsely when the load average is over about 2.** Check `uptime`; re-run before
  believing a fail.
- It runs in real time: 60 game seconds is about 62 (ran). `i_timescale` does nothing.
- Stop only engines you started, by your own run's log path: `pkill -f "<that log>"`.
- **The ini:** the engine rewrites `config/qzdoom.ini` on exit and saves `vr_control_scheme` and `vr_snapTurn` there. A saved
  value hides a new default without a word. Run in a copy; before committing, `git checkout tools/rig/bin/config/qzdoom.ini`.
  `python3 rig.py --cvars <pk3> <ini>` lists a pack's cvars saved away from their defaults.

## 9. The Windows rig, on his PC (the OpenVR path he plays)

`TestRig/README.md` is the reference; not run from a cloud session. `powershell -File tools\qzd_hidden_run.ps1 -Pose -Files
<pk3s>,TestRig\probe.pk3 -Map MAP01 -WaitTics 40 -Commands "netevent rig_pose,qz_rhand 0.40:1.50:-0.50:60:45:0,wait 5,netevent rig_pose"`.
The same cvar names, with these differences:
- Numbers are split by colons, commands by commas.
- **Level aim is pitch 60 there, not 30.** Keep a hand's raw pitch inside -29 to 149: at 90 off level the engine's decode goes
  NaN and takes every hand field with it.
- Its `screenshot` works. Its config keeps cvars between runs: set every mode a test depends on.
- It has `rig01.wad` and `rig02.wad` (a step, a pillar, a window room) and probes for the saber, melee, floors (`geoprobe`).
- On the PC path a frame's `AttackPos` is already between the tics; on the Quest path it is the pawn's place this tic
  (RSQ Avatar `zscript/rsqav/math.zs`, RSQAV_Ctl). Code that reads the hands must be right on both.

## 10. What bites (each cost a run)

| It looks like | What it is |
|---|---|
| Your pack did nothing, no error | A relative `-file` path. The launcher changes folder first; a missing pack is dropped silently. **Full paths** (ran) |
| Your script did nothing | No `wait 50` at the start (ran) |
| Your pointing or gesture did nothing | You turned the head, so the hands were behind him; or the hand held a gun; or a wall was nearer than the code's minimum (ran) |
| Every run is a different gun class (BD22) | The ini needs `playerclass=$TAGBD_CLASS_RIFLE` |
| A hidden gun will not come | `rsq_extra_weapons 1` first; `give` each class by name (`give all` gives Purist guns) |
| A gun misbehaves right after `give` | Give it about 150 tics to finish its select animation |
| A reload will not take the magazine | The hand is within 20 cm of it: reach to a pouch first |
| A pipeline "passed" after a failed stage | Stages chained with `;`. Use `set -o pipefail` and `&&` |
| Four script errors from `voxeldef.txt` | BD_VoxelPack's own. Not ours |

**Cannot be done:** keyboard text, the laser pointer in menus, a feel.

## 11. ZScript on 17.3: measured, not remembered

- `version "4.14"`.
- **Names ignore case.** A function, a field, a local and a constant must not share a name in any casing (`STEP` and `step`,
  `Pose` and `pose`, `painted` and `Painted`). One such clash compiled and was silently wrong (ran).
- `Call(a).z` on a call's result does not compile: take it into a variable first.
- A run-time script error ends the session. There is no loop guard. Bound every loop.
- A map's `EventHandler` gets no `WorldLoaded` when a saved game loads. Rebuild transient data when it is first asked for.
- Every non-transient field is saved. There is no `Array<Vector3>`: keep parallel arrays.
- An actor on `TNT1` is never drawn, model or not. Give a model actor a clear-pixel sprite of its own (ran).
- A MODELDEF block binds to exactly the class it names, not its children.
- `Level.ExecuteSpecial` runs a line's special and leaves the line alone. `Line.Activate` clears a special that does not repeat.
- A locked door asks the ACTIVATOR's keys (ran).
- Flags do not stop an actor using a teleport line (ran). Veto in `WorldLinePreActivated` (`e.ShouldActivate = false`).
- `Monster` is a bundle of eight flags, three of which work lines by touch.
- The facts and their sources: RSQ_EngineSurvey `QZD_17.3/` (index `apply/00_INDEX.md`; rig answers in `apply/11_COMPANION.md` 7a).

## 12. Around the rig

- **Putting a mod into the series:** folder and prefix; `build.sh`; a row in `tools/build_all.py` and a block in `build_all.sh`;
  a line in `tools/rsmenu/gen_rsmenu.sh` and the stamped `rsmenu.zs`; the parent block of `tools/rsmenu/parent_block.txt` in its
  MENUDEF with a `// tip:` on every row; a look in `tools/rsmenu/rstips.py`; `python3 tools/rsmenu/menutool.py tips <Mod>` and
  `check <Mod>` until OK; a row in `WHO_OWNS_WHAT.md` and the series README; one `HANDOFF.md`, 150 lines at most.
  Build with `python3 tools/build_all.py <Mod>`. Other lanes push to `main` all day: `git pull --rebase` before every push.
- **A 3D body for an actor:** RSQ Avatar's fifteen rigid MD3 pieces and its two-bone limb solver. `Companion/tools/wear_avatar.py`
  copies them out of `Avatar/` under another prefix; `Companion/zscript/rsqco/body.zs` poses them; `Companion/tools/look.py`
  draws a pose outside the engine before any rig run. The fixed Doomguy hands come from RSQ_VanillaDoomGuns `avatar/`.
