#!/bin/bash
# shot.sh <name> <head> <right hand> <left hand> [console script] [pk3 ...] -- one run of the series' test rig in the
# mirror room, one frame kept as shots/<name>.png. TEST ONLY.
#
#   head / hands   "x y z pitch yaw roll": metres and degrees in the rig's stage space (x right, y up, z back;
#                  a negative head pitch looks down; a hand pitch of 30 is a level gun). tools/rig/HANDBOOK_test_rig.md.
#   console script what the game does, e.g. "rsqav_debug 1; wait 140; quit" (the default waits 105 tics)
#   pk3 ...        ABSOLUTE paths. The rig runs from its own folder and the engine drops a file it cannot find
#                  without a word, so a relative path tests nothing. Default: $RSQ_OUT/RSQ_Avatar.pk3.
#
# Set first:  RIG   a built copy of tools/rig/bin (holds ./qz)      WORK  a scratch folder (mkroom.py's output is in it)
#             RSQ_OUT  where tools/build_all.py put the pk3 (run it with the same RSQ_OUT)
# Optional:   QZ_RES (720)  QZ_EVERY (2: dump every 2nd frame)  KEEP_ALL=1 (keep every dumped frame as <name>_NNN.png)
#
# The frame kept is the MIDDLE one dumped: the last ones are after "quit", when the map has unloaded and the body is gone.
# Every run starts from the rig's own clean settings: a cvar one run saved must not leak into the next.
set -u
: "${RIG:?set RIG to a built copy of tools/rig/bin}"; : "${WORK:?set WORK to a scratch folder}"
HUB="$(cd "$(dirname "$0")/../../.." && pwd)"
n=$1; hmd=$2; rh=$3; lh=$4; scr=${5:-"wait 105; quit"}; shift 5 2>/dev/null || shift $#
pk=("$@"); [ ${#pk[@]} -eq 0 ] && pk=("${RSQ_OUT:?set RSQ_OUT or name a pk3}/RSQ_Avatar.pk3")
for f in "${pk[@]}"; do [ -f "$f" ] && [ "${f:0:1}" = "/" ] || { echo "not an absolute path to a file: $f"; exit 2; }; done
[ -f "$WORK/doom2.wad" ] || python3 "$(dirname "$0")/mkroom.py" "$WORK"
rm -rf "$WORK/dump_$n"; mkdir -p "$WORK/dump_$n" "$WORK/shots" "$WORK/logs"
cp "$HUB"/tools/rig/bin/config/* "$RIG/config/"
(cd "$RIG" && env QZ_HMD="$hmd" QZ_RHAND="$rh" QZ_LHAND="$lh" QZ_RES=${QZ_RES:-720} QZ_DUMP_EVERY=${QZ_EVERY:-2} QZ_DUMP_DIR="$WORK/dump_$n" \
  EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout 150 ./qz -iwad "$WORK/doom2.wad" -file "$WORK/rsqav_room.pk3" "${pk[@]}" \
  -nosound -warp 1 -skill 3 +logfile "$WORK/logs/$n.log" "+$scr" > "$WORK/logs/$n.out" 2>&1)
python3 - "$n" "$WORK" <<'PY'
import sys, glob, os
from PIL import Image
n, W = sys.argv[1], sys.argv[2]
fs = sorted(glob.glob(f'{W}/dump_{n}/*.ppm'))
if fs:
    Image.open(fs[len(fs) // 2]).convert('RGB').save(f'{W}/shots/{n}.png')
    if os.environ.get('KEEP_ALL'):
        for i, f in enumerate(fs): Image.open(f).convert('RGB').save(f'{W}/shots/{n}_{i:03d}.png')
for f in fs: os.remove(f)          # the handbook's rule: no .ppm left behind
print(n, 'frames', len(fs))
PY
rmdir "$WORK/dump_$n" 2>/dev/null
grep -h "RSQ_Avatar: tic" "$WORK/logs/$n.log" | tail -1
grep -hiE "VM exec|VM abort|Execution could not|errors while" "$WORK/logs/$n.log" | sort -u | head -5
