#!/bin/bash
# fitone.sh <body> <outfit n> <out png> [far] : one picture of one outfit (TEST ONLY)
D=/home/claude/rigdata; C=/home/claude/rsq_ubqseries/Companion
rm -f $D/pk3/movetest.pk3; (cd $C/tools/movetest && zip -q -r -D $D/pk3/movetest.pk3 .)
rm -rf $D/dump_f1; mkdir -p $D/dump_f1
QZ_RES=${QZ_RES:-700} QZ_DUMP_EVERY=6 QZ_DUMP_DIR=$D/dump_f1 IWAD=$D/doom2.wad WARP=1 $D/run.sh f1 9 "rsqco_body $1; rsqco_outfit $2; rsqco_mt ${MODE:-12}; rsqco_mt_far ${4:-56}; rsqco_mt_half 150; kill monsters; god; notarget" $C/RSQ_Companion.pk3 $D/pk3/movetest.pk3 >/dev/null 2>&1
grep -i "script error\|unknown\|could not\|bad " $D/logs/f1.log | head -5
f=$(ls $D/dump_f1/*.ppm 2>/dev/null | tail -2 | head -1)
python3 -c "
from PIL import Image
im=Image.open('$f').convert('RGB'); w,h=im.size
im.crop((int(w*0.3),int(h*0.2),int(w*0.7),int(h*0.95))).save('$3')"
