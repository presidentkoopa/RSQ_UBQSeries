#!/bin/bash
# look.sh <name> <warp> <kind> <lamp> <dist> [extra console]  -> /tmp/<name>.png (frame at ~tic 560)
n=$1; rm -rf shots/$n; mkdir -p shots/$n
IWAD=/mnt/user-data/uploads/DOOMWork/doom2.wad WARP=$2 QZ_RES=480 QZ_DUMP_EVERY=140 QZ_DUMP_DIR=$PWD/shots/$n ./run1.sh $n 60 "rstl_glow 1; rstl_pools 1; rstl_debug 1; rsxd_light ${DARK:--1}; rsxl_kind $3; rsxl_lamp $4; rsxl_dist $5; qz_hmd \"${HMD:-0 1.6 0 0 0 0}\"; $6 wait 600; quit" /home/claude/x/gh/RSQ_UBQSeries/TextureLights/RSQ_TextureLights.pk3 /home/claude/work/probes/dark.pk3 /home/claude/work/probes/look.pk3 2>&1 | grep -v '^$' | tail -2 | cut -c1-200
grep 'LOOK\|RSTL t\|RSTL built' logs/$n.log | cut -c1-220
f=$(ls shots/$n | tail -2 | head -1); python3 -c "
from PIL import Image
Image.open('shots/$n/$f').save('/tmp/$n.png')"
