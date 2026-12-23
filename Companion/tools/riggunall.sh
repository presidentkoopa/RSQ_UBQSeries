#!/bin/bash
# gunall.sh : every gun of the table in his hands, carried and aimed -> gunshots/<n>_{c,a,f,r}.png (TEST ONLY)
D=/home/claude/rigdata; C=/home/claude/rsq_ubqseries/Companion
rm -f $D/pk3/movetest.pk3; (cd $C/tools/movetest && zip -q -r -D $D/pk3/movetest.pk3 .)
cp $C/RSQ_Companion.pk3 $D/pk3/gun_companion.pk3
mkdir -p $D/gunshots; rm -f $D/gunshots/*
one() { n=$1; pack=$2
    rm -rf $D/dump_g$n; mkdir -p $D/dump_g$n
    QZ_RES=800 QZ_DUMP_EVERY=3 QZ_DUMP_DIR=$D/dump_g$n IWAD=$D/doom2.wad WARP=1 $D/run.sh g$n 14 "rsqco_debug 1; rsqco_body ${BODY:-2}; rsqco_gun $n; rsqco_mt 14; rsqco_mt_far 44; rsqco_mt_half 150; kill monsters; god; notarget" $D/pk3/gun_companion.pk3 $pack $D/pk3/movetest.pk3 >/dev/null 2>&1
    python3 - $D/dump_g$n $D/gunshots/$n <<'PY'
import sys, glob
from PIL import Image
fs = sorted(glob.glob(sys.argv[1] + "/*.ppm"))[:-1]
if len(fs) > 12:
    n = len(fs)
    for tag, k in (("c", int(n * 0.22)), ("a", int(n * 0.45)), ("f", int(n * 0.62)), ("r", int(n * 0.86))):
        im = Image.open(fs[k]).convert("RGB"); w, h = im.size
        im.crop((int(w*0.27), int(h*0.2), int(w*0.73), int(h*0.99))).save("%s_%s.png" % (sys.argv[2], tag))
PY
    grep -h "RSQCO MT gun\|Script error\|VM abort" $D/logs/g$n.log | head -3 >> $D/gunshots/log.txt
    rm -rf $D/dump_g$n; }
(for n in 0 2 4 6; do one $n $D/pk3/vdvr_co_test.pk3; done) & (for n in 1 3 5 7; do one $n $D/pk3/vdvr_co_test.pk3; done; one 9 "") & wait
echo done > $D/gunshots/DONE
