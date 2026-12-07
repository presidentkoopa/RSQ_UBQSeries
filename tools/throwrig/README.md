# tools/throwrig: one swing for every thrower (TEST ONLY, never ships)

`throwrig.py` swings each thrower in the series with ONE swing table on the real engine (QuestZDoom 17.3, `tools/rig/bin`
through `weaponsets/rigws/rig.py`) on a flat 240 m field (`mkarena.py`), and measures what left the hand: the hand speed
the mod read, the speed it left at (less the player's run) and where it first touched something.

    python3 tools/throwrig/throwrig.py --list
    python3 tools/throwrig/throwrig.py grenade flare --set A --hz 72 --tag mine     # 4 peaks x 3 lines, walking, turning, late copy
    python3 tools/throwrig/throwrig.py grenade --set B --hz 30                     # clean and late, straight, at 30 frames a second

The swing (`probe/zscript.txt`, driven every tic through the rig's `qzt_*` hook): 20 tics ready with the hand's button
held, 6 tics wind-up, 8 tics stroke up to the peak (the last three at it), the release (button up), 4 tics follow-through.
Peaks 2.0 (must not throw), 3.0, 4.0, 5.5 m/s; straight, 20 degrees up, 30 degrees out to the hand's side; walking
(left stick) and with a 45-degree snap turn mid-stroke; the late copy repeats every third pose.

`core` is ONE STANDARD THROW alone (`tools/core/throw_template.zs` stamped as TCORE, `coreprobe/`): what every converted
mod must read. A mod with the template prints `RSQTHROW <prefix> t<tic> hand <h> <what> read <m/s> leave <m/s>` whenever
this probe is loaded (its cvar `tpr_on`); the tables put it in the `core` column.

Runs one engine at a time (`flock` on `$RIG_LOCK`, default `/home/claude/rig.lock` when it exists). `QZ_RES` 80 by
default: a loaded machine at 200 drew about 35 frames a second, under the swing's 72.
