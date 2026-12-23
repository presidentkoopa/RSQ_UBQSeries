#!/bin/bash
# run.sh <tag> <dump every> "<script>" <packs...>
T=$1; E=$2; S=$3; shift 3; D=/home/claude/rigdata; rm -rf $D/rig_hr /home/claude/holdrun/fr_$T; cp -r $D/rig $D/rig_hr; mkdir -p /home/claude/holdrun/fr_$T; cd $D/rig_hr; L=$D/logs/$T.log; rm -f $L
env QZ_RES=${RES:-480} QZ_DUMP_EVERY=$E QZ_DUMP_DIR=/home/claude/holdrun/fr_$T EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout 500 ./qz -iwad $D/doom2.wad -file "$@" -nosound -skill 3 +vr_snapTurn 90 +logfile $L "+$S" > $D/logs/$T.out 2>&1; echo exit $?
cd /home/claude/holdrun; python3 - $T <<'P'
import sys,glob,os
from PIL import Image
for f in sorted(glob.glob('fr_%s/*.ppm'%sys.argv[1])): Image.open(f).save(f[:-3]+'png'); os.remove(f)
print(len(glob.glob('fr_%s/*.png'%sys.argv[1])),'pictures')
P
