#!/bin/bash
# as rigdata/shot.sh, but keeps every dumped frame as JPEG in /home/claude/work/agent_cont/frames/<name>/
n=$1; t=$2; x=$3; shift 3
R=/home/claude/rigdata; cd $R; rm -rf r_$n d_$n; cp -r rig r_$n; mkdir -p r_$n/saves/doom.id.doom2.commercial; cp /tmp/w1.zds r_$n/saves/doom.id.doom2.commercial/save00.zds; mkdir d_$n
(cd r_$n; QZ_RES=${RES:-640} QZ_DUMP_EVERY=${EVERY:-30} QZ_DUMP_DIR=$R/d_$n EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout $t env ${SLOW:+LD_PRELOAD=/home/claude/work/slowclk.so SLOWCLK=$SLOW} ./qz -iwad /mnt/user-data/uploads/DOOMWork/doom2.wad -file "$@" -nosfx +logfile $R/logs/$n.log $x > $R/logs/$n.out 2>&1)
grep -E "bort|rror|, line [0-9]+:" logs/$n.log | grep -v GL_ | cut -c1-220 | head -8
python3 -I -c "
from PIL import Image
import glob,os,shutil
o='/home/claude/work/agent_cont/frames/$n'; shutil.rmtree(o,ignore_errors=True); os.makedirs(o)
b=sorted(glob.glob('$R/d_$n/*.ppm')); print('$n frames',len(b))
for i,f in enumerate(b): Image.open(f).convert('RGB').save('%s/%03d.png'%(o,i)); os.remove(f)"
