#!/bin/bash
# tog.sh <name> <x> <y> <ang> <pitch> <console before> <console after>: one run, a frame before and after a change of settings, side by side
n=$1; x=$2; y=$3; a=$4; pt=$5; A=$6; B=$7
G=${GP:-new/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3}; T=${TP:-new/RSQ_TextureLights_FIELD_EXPERIMENTAL.pk3}
DUMP_EVERY=10 WAIT=${WAIT2:-100} ./shot.sh $n $x $y $a $pt "$A wait ${WAIT1:-300}; $B" $G $T ${EXTRA} > /dev/null
python3 - <<PY
from PIL import Image
import glob
fs=sorted(glob.glob('/home/claude/rigdata/shots/$n/*.ppm'))
# the last frame, and the last frame at least ${BACK:-5} dumps earlier
b=Image.open(fs[-1]); a=Image.open(fs[-1-${BACK:-5}])
w=Image.new('RGB',(a.width*2+4,a.height)); w.paste(a,(0,0)); w.paste(b,(a.width+4,0)); w.save('$n.png'); print(len(fs),'frames')
PY
grep -ai "script error\|VM abort\|compile error" /home/claude/rigdata/logs/$n.log | head -3
