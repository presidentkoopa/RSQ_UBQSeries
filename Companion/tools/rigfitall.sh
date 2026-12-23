#!/bin/bash
# fitall.sh : one run and one picture for every outfit on both bodies, the two bodies side by side -> fitshots/<body>_<nn>.png  (TEST ONLY)
D=/home/claude/rigdata; C=/home/claude/rsq_ubqseries/Companion
N=$(grep -c '^    ("' $C/tools/outfits.py)
rm -f $D/pk3/movetest.pk3; (cd $C/tools/movetest && zip -q -r -D $D/pk3/movetest.pk3 .)
cp $C/RSQ_Companion.pk3 $D/pk3/fit_companion.pk3
mkdir -p $D/fitshots; rm -f $D/fitshots/*
one() { body=$1
  for n in $(seq 0 $((N-1))); do
    rm -rf $D/dump_fa$body; mkdir -p $D/dump_fa$body
    QZ_RES=800 QZ_DUMP_EVERY=5 QZ_DUMP_DIR=$D/dump_fa$body IWAD=$D/doom2.wad WARP=1 $D/run.sh fa$body 13 "rsqco_body $body; rsqco_outfit $n; rsqco_mt 12; rsqco_mt_far 46; rsqco_mt_half 150; kill monsters; god; notarget" $D/pk3/fit_companion.pk3 $D/pk3/movetest.pk3 >/dev/null 2>&1
    f=$(ls $D/dump_fa$body/*.ppm 2>/dev/null | tail -2 | head -1)
    [ -n "$f" ] && python3 -c "
from PIL import Image
im=Image.open('$f').convert('RGB'); w,h=im.size
im.crop((int(w*0.29),int(h*0.2),int(w*0.71),int(h*0.99))).save('$D/fitshots/${body}_$(printf %02d $n).png')"
    grep -il "script error\|unknown class\|Could not" $D/logs/fa$body.log >> $D/fitshots/errors.txt 2>/dev/null
  done; }
one 2 & one 1 & wait
echo done > $D/fitshots/DONE
