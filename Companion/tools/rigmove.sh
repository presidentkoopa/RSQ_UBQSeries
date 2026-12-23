#!/bin/bash
# move.sh <tag> <mode> <secs> [far] [iwad] [warp]   one look at how he moves (TEST ONLY). Frames to shots/<tag>_*.png
tag=$1; mode=$2; secs=$3; far=${4:-110}; iwad=${5:-doom2}; warp=${6:-1}
D=/home/claude/rigdata; C=/home/claude/rsq_ubqseries/Companion
rm -f $D/pk3/movetest.pk3; (cd $C/tools/movetest && zip -q -r -D $D/pk3/movetest.pk3 .)
rm -rf $D/dump_$tag; mkdir -p $D/dump_$tag
QZ_RES=${QZ_RES:-420} QZ_DUMP_EVERY=${EVERY:-3} QZ_DUMP_DIR=$D/dump_$tag IWAD=$D/$iwad.wad WARP="$warp" $D/run.sh mv_$tag $secs "rsqco_debug 1; rsqco_mt $mode; rsqco_mt_far $far; rsqco_mt_half ${HALF:-150}; ${EXTRA}kill monsters; god; notarget" $C/RSQ_Companion.pk3 $D/pk3/movetest.pk3
grep -h "RSQCO MT" $D/logs/mv_$tag.log | cut -c10- | tr '\n' ';' | cut -c1-1500; echo
python3 - $D/dump_$tag $D/shots/$tag <<'PY'
import sys, glob, os
from PIL import Image
fs = sorted(glob.glob(sys.argv[1] + "/*.ppm")); print(len(fs), "frames")
if fs:
    ims = []
    for f in fs:
        try: ims.append(Image.open(f).convert("RGB"))
        except Exception: pass
    for f in fs: os.remove(f)
    w, h = ims[0].size
    ims = ims[int(os.environ.get('FROM','0')):]
    for part, lo in enumerate(range(0, len(ims), 24)):
        sel = ims[lo:lo + 24]
        cols = int(os.environ.get('COLS','6')); rows = (len(sel) + cols - 1) // cols
        cw = 1800 // cols; ch = 0
        sheet = Image.new("RGB", (cols * cw, rows * ch))
        bx = [float(v) for v in os.environ.get('BOX','0.18 0.22 0.82 0.86').split()]
        box = (int(w*bx[0]), int(h*bx[1]), int(w*bx[2]), int(h*bx[3]))
        ch = int(cw * (box[3]-box[1]) / (box[2]-box[0])); sheet = Image.new('RGB', (cols * cw, rows * ch))
        for i, im in enumerate(sel): sheet.paste(im.crop(box).resize((cw, ch)), ((i % cols) * cw, (i // cols) * ch))
        sheet.save("%s_%d.png" % (sys.argv[2], part))
PY
rmdir $D/dump_$tag 2>/dev/null; ls $D/shots/${tag}_*.png 2>/dev/null | head -20
