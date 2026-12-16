#!/bin/bash
# run1.sh <name> <secs> <console script> <pk3...>   (after tools/rig_here/run1.sh)
n=$1; t=$2; s=$3; shift 3
R=/home/claude/rigdata
IW=${IWAD:-$R/fd/freedoom2.wad}
rm -f $R/logs/$n.log $R/logs/$n.out
(cd $R/rig && env QZ_RES=${QZ_RES:-200} EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout $t ./qz -iwad $IW -file "$@" -nosound -warp ${WARP:-1} -skill 3 +logfile $R/logs/$n.log "+$s" > $R/logs/$n.out 2>&1)
rc=$?
bad=$(grep -iE "script error|VM abort|exception|unknown (class|actor)|tried to|warning:|error:|errors while|errors, |Attempt to redefine|Execution could not continue" $R/logs/$n.log $R/logs/$n.out 2>/dev/null | grep -viE "pw.conf|ALSA|ALSOFT|pipewire" | cut -c1-240 | sort -u | head -12)
bad=$(echo "$bad" | grep -v "Replaced type\|decorate.txt"); if [ -n "$bad" ] || ! grep -q "MAP0\|E[0-9]M[0-9]" $R/logs/$n.log 2>/dev/null; then echo "== $n rc=$rc FAIL"; echo "$bad"; else echo "== $n rc=$rc ok"; fi
