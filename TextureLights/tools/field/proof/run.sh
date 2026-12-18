#!/bin/bash
# run.sh <name> <secs> <console script> <pk3...> ; env: WARP QZ_RES DUMP_EVERY
n=$1; t=$2; s=$3; shift 3; F=(); for a in "$@"; do F+=("$(realpath "$a")"); done
R=/home/claude/rigdata
rm -rf $R/shots/$n; mkdir -p $R/shots/$n
rm -f $R/logs/$n.log $R/logs/$n.out
(cd $R/rig && env QZ_RES=${QZ_RES:-480} QZ_DUMP_EVERY=${DUMP_EVERY:-140} QZ_DUMP_DIR=$R/shots/$n EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout $t ./qz -iwad /mnt/user-data/uploads/DOOMWork/doom2.wad -file "${F[@]}" -nosound -warp ${WARP:-1} -skill 3 +logfile $R/logs/$n.log "+$s" > $R/logs/$n.out 2>&1)
rc=$?
grep -iE "script error|VM abort|exception|unknown (class|actor)|tried to|warning:|error|errors while|Attempt to redefine|Execution could not continue|shader|compile" $R/logs/$n.log $R/logs/$n.out 2>/dev/null | grep -viE "pw.conf|ALSA|ALSOFT|pipewire|Replaced type|decorate.txt" | cut -c1-300 | sort -u | head -25
echo "== $n rc=$rc"; ls $R/shots/$n | tail -3
