#!/bin/bash
# reload.sh <gun n> : a strip of one reload of that gun -> shots/reload_<n>.png (TEST ONLY)
D=/home/claude/rigdata; C=/home/claude/rsq_ubqseries/Companion; n=$1
rm -f $D/pk3/mt$n.pk3; (cd $C/tools/movetest && zip -q -r -D $D/pk3/mt$n.pk3 .)
rm -rf $D/dump_r$n; mkdir -p $D/dump_r$n
QZ_RES=800 QZ_DUMP_EVERY=2 QZ_DUMP_DIR=$D/dump_r$n IWAD=$D/doom2.wad WARP=1 $D/run.sh r$n 13 "rsqco_debug 1; rsqco_body 2; rsqco_gun $n; rsqco_mt 15; rsqco_mt_far 46; rsqco_mt_half 150; kill monsters; god; notarget" $C/RSQ_Companion.pk3 $D/pk3/vdvr_co_test.pk3 $D/pk3/mt$n.pk3 >/dev/null 2>&1
grep -h "Script error" -A1 $D/logs/r$n.log | head -4
python3 - $D/dump_r$n $D/shots/reload_$n.png <<'PY'
import sys, glob
from PIL import Image
fs = sorted(glob.glob(sys.argv[1] + "/*.ppm"))[:-1]
fs = fs[int(len(fs)*0.42):]
pick = fs[::max(1, len(fs)//9)][:9]
ims = [Image.open(f).convert("RGB") for f in pick]
w, h = ims[0].size; box = (int(w*0.24), int(h*0.33), int(w*0.76), int(h*1.0))
cw = 200; ch = int(cw*(box[3]-box[1])/(box[2]-box[0]))
sheet = Image.new("RGB", (cw*len(ims), ch))
for i, im in enumerate(ims): sheet.paste(im.crop(box).resize((cw, ch), Image.LANCZOS), (i*cw, 0))
sheet.save(sys.argv[2]); print(len(fs), sheet.size)
PY
rm -rf $D/dump_r$n
