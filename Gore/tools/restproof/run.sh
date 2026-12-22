#!/bin/bash
# run.sh <name> <secs> <script> <map> <files...>: one headless run in its own copy of the rig
n=$1; t=$2; s=$3; m=$4; shift 4; F=(); for f in "$@"; do F+=("$(realpath "$f")"); done
R=/home/claude/scratch/rig_$n; rm -rf $R; cp -r /home/claude/scratch/rigbase $R
L=/home/claude/scratch/logs; rm -f $L/$n.log $L/$n.out
(cd $R && env QZ_RES=200 EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 LD_LIBRARY_PATH=$R timeout $t ./qz -iwad "${IWAD:-/home/claude/scratch/doom2.wad}" -file "${F[@]}" -nosound $XARGS +map $m -skill 3 +logfile $L/$n.log "+$s" > $L/$n.out 2>&1)
echo "== $n rc=$?"; rm -rf $R
grep -iE "script error|VM abort|exception|unknown (class|actor)|errors while|could not continue|fatal" $L/$n.log $L/$n.out 2>/dev/null | sort -u | head -8
