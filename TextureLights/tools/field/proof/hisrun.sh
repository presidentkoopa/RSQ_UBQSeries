#!/bin/bash
# hisrun.sh <name> <secs> <console> <gitd pk3> <tl pk3> [extra pk3...]: the owner's own load order (no music, tiers, Controls), Maps of Chaos E1M1
n=$1; t=$2; s=$3; g=$4; tl=$5; shift 5
R=/home/claude/rigdata; rm -rf $R/shots/$n; mkdir -p $R/shots/$n; rm -f $R/logs/$n.log
(cd $R/rig && env QZ_RES=${QZ_RES:-240} QZ_DUMP_EVERY=${DUMP_EVERY:-2} QZ_DUMP_DIR=$R/shots/$n EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout $t ./qz -iwad /mnt/user-data/uploads/af4a28a6-doom.wad -file $(cat /home/claude/work/his.txt) $g $tl "$@" /mnt/user-data/uploads/bb835ccc-MapsOfChaos_OVERKILL.wad -nosound -warp 1 1 -skill 3 +logfile $R/logs/$n.log "+$s" > $R/logs/$n.out 2>&1)
echo "== $n rc=$? frames $(ls $R/shots/$n | wc -l)"
