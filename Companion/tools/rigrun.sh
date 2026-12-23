#!/bin/bash
# run.sh <name> <secs> "<console script>" <pk3...>   one headless run of the 17.3 rig on his doom2.wad (TEST ONLY)
n=$1; t=$2; s=$3; shift 3
D=/home/claude/rigdata
f=(); [ $# -gt 0 ] && f=(-file "$@")
(cd $D/rig && env QZ_RES=${QZ_RES:-200} EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout $t ./qz -iwad ${IWAD:-$D/doom2.wad} "${f[@]}" -nosound -warp ${WARP:-1} -skill ${SKILL:-3} +logfile $D/logs/$n.log "+$s" > $D/logs/$n.out 2>&1)
rc=$?
bad=$(grep -iE "script error|VM abort|VM execution aborted|exception|unknown (class|actor)|tried to|warning:|error:|errors while|Attempt to|, line [0-9]+:|Execution could not continue" $D/logs/$n.log $D/logs/$n.out 2>/dev/null | grep -viE "pw.conf|ALSA|ALSOFT|pipewire|GL_EXTENSIONS" | sort -u | head -20)
if [ -n "$bad" ] || [ $rc -ne 0 ]; then echo "== $n rc=$rc FAIL"; echo "$bad"; else echo "== $n rc=$rc ok"; fi
