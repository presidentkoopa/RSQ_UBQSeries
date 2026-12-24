#!/bin/sh
# run.sh <doom2.wad> <RSQ_Gadgets.pk3> <a scratch folder> -- TEST ONLY: every gadget once on the 17.3 rig; prints the GA lines. Pictures land in <scratch>/frames.
set -e
H="$(cd "$(dirname "$0")" && pwd)"; W="$(realpath "$1")"; G="$(realpath "$2")"; mkdir -p "$3/frames"; S="$(realpath "$3")"
[ -d "$S/rig" ] || { cp -r "$H/../../../tools/rig/bin" "$S/rig"; cp "$H/../../../tools/rig/PINS" "$S/rig/"; }
python3 "$H/arena.py" "$S/arena.wad"; rm -f "$S/scene.pk3" "$S/scene.log"; (cd "$H/pack" && zip -q -r "$S/scene.pk3" .)
cd "$S/rig"; env QZ_RES=${RES:-360} QZ_DUMP_EVERY=${EVERY:-7} QZ_DUMP_DIR="$S/frames" EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout ${SECS:-170} ./qz \
	-iwad "$W" -file "$S/arena.wad" "$G" $EXTRA "$S/scene.pk3" -nosound -warp 1 -skill 3 +logfile "$S/scene.log" "+qz_hz 36; vr_secondary_button_mappings 0; qz_hmd \"0 1.6 0 ${PITCH:--12} 0 0\"; wait 100; qz_lstick \"0 1\"; wait 75; qz_lstick \"0 0\"; wait ${TICS:-3400}; quit" > "$S/scene.out" 2>&1 || echo "exit $?"
grep -a -E "^GA |cript error|VM exec|ttempt to|, line [0-9]+|nknown class" "$S/scene.log"
