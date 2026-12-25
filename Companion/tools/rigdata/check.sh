#!/bin/bash
# check.sh <name> <secs> "<console script>" [extra pk3 full paths...]   one launch of the check (TEST ONLY).
# Builds the companion as it stands in the repo and tools/checktest (and checktest2 when CK2=1), runs, turns the frames into jpg.
n=$1; t=$2; s=$3; shift 3
D=/home/claude/rigdata; C=/home/claude/rsq_ubqseries/Companion; P=$D/pk3
rm -f $P/RSQ_Companion_check.pk3 $P/checktest.pk3 $P/checktest2.pk3
(cd $C && zip -q -r -X $P/RSQ_Companion_check.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt MODELDEF.txt MODELDEF.gun RQCMOVES.txt SNDINFO.txt CREDITS.txt README.md language.rstips zscript models sprites graphics sounds) || exit 1
(cd $C/tools/checktest && zip -q -r -D $P/checktest.pk3 .)
tests=($P/checktest.pk3)
if [ "$CK2" = 1 ]; then (cd $C/tools/checktest2 && zip -q -r -D $P/checktest2.pk3 .); tests+=($P/checktest2.pk3); fi
rm -rf $D/dump_$n $D/shots/$n; mkdir -p $D/dump_$n $D/shots/$n
uptime
QZ_RES=${QZ_RES:-480} QZ_DUMP_EVERY=${EVERY:-3} QZ_DUMP_DIR=$D/dump_$n flock -o -x /home/claude/rig.lock $D/run.sh $n $t "$s" "$@" $P/RSQ_Companion_check.pk3 "${tests[@]}"
grep -h "qz: engine" $D/logs/$n.out | head -2
grep -c "" $D/logs/$n.log
grep -hi "adding .*pk3" $D/logs/$n.log $D/logs/$n.out | sed 's/.*adding //' | cut -c1-90
grep -h "MAP[0-9][0-9] - \|RSQAR" $D/logs/$n.log | head -3
python3 - $D/dump_$n $D/shots/$n <<'PY'
import sys, glob, os
from PIL import Image
fs = sorted(glob.glob(sys.argv[1] + "/*.ppm")); print(len(fs), "frames")
for f in fs:
    try: Image.open(f).convert("RGB").save(os.path.join(sys.argv[2], os.path.basename(f)[:-4] + ".jpg"), quality=88)
    except Exception as e: pass
    os.remove(f)
PY
