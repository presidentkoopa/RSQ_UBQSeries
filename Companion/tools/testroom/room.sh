#!/bin/bash
# TEST ONLY. room.sh <name> [compile]   THE ONE LAUNCH (or, with "compile", the 40 s compile check of the same load: wait 70; quit).
# Builds the five changed mods from the repo's tree as it stands (branch companion-check-2), zips the four test packs,
# and starts the rig once in the room. Never RSQ Controls, never RSQ Corruption Cards. Frames are turned to jpg and the
# raw ones deleted WHILE it runs (an unthrottled dump filled the disk twice). Sounds started are logged (QZ_SNDLOG).
# The real weapon pack: REAL=<full path> (default the staged Vanilla Doom VR 0.99.10); REAL=light uses the light gun pack.
{   # (read whole before it runs: this file was edited during room44 and bash, its place lost, started the engine a SECOND time)
n=${1:-room}; mode=$2
D=/home/claude/rigdata; H=/home/claude/rsq_ubqseries; C=$H/Companion; P=$D/pk3; B=$P/br; S=$H/pk3
REAL=${REAL:-/mnt/user-data/uploads/Desktop/WEAPONTEST/Vanilla_Doom_VR_0.99.10.pk3}
[ "$REAL" = light ] && REAL=$P/vdvr_co_test.pk3
[ -f "$REAL" ] || { echo "the weapon pack is not there: $REAL"; exit 1; }
python3 $C/tools/nameclash.py > /dev/null; [ $? = 3 ] && { python3 $C/tools/nameclash.py | grep "CRASHES\|COMPILE"; exit 1; }      # (what is known to crash the engine is never launched)
python3 $C/tools/bigfuncs.py > /tmp/big.txt; grep "testroom\|zscript.txt.*TOO NEAR" /tmp/big.txt && { echo "a test function is near the engine's limit: split it"; exit 1; }      # (tools/bigfuncs.py says why)
mkdir -p $B; rm -f $B/*.pk3
(cd $H && RSQ_OUT=$B python3 tools/build_all.py QuestSaber Melee GunBonsaiOffhandVR VisualRewards Wheel Gadgets SlowMo Score Companion >/dev/null 2>&1)
for t in checktest checktest2 checktest3 testroom walker; do (cd $C/tools/$t && zip -q -r -D $B/$t.pk3 . -x "*.py" -x "*.sh" -x "console*.txt"); done
packs=($B/RSQ_Melee.pk3 $B/RSQ_Saber.pk3 $S/RSQ_Whip.pk3 $B/RSQ_SlowMo.pk3 $B/RSQ_Score.pk3 $S/RSQ_Grapple.pk3 $S/RSQ_Grenade.pk3 $H/OLD/RSQ_ShieldSaw.pk3
       $B/RSQ_GunBonsaiVR.pk3 $B/RSQ_VisualRewards.pk3 $B/RSQ_Wheel.pk3 $B/RSQ_Gadgets.pk3 $H/OLD/RSQ_GlowInTheDark.pk3 "$REAL"
       $B/RSQ_Companion.pk3 $B/checktest.pk3 $B/checktest2.pk3 $B/checktest3.pk3 $B/testroom.pk3)
for f in "${packs[@]}" $B/walker.pk3 $S/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3; do [ -f "$f" ] || { echo "MISSING PACK $f"; exit 1; }; done
# every scene is stamped with the frame it begins at (qz_state), so its frames can be found (sheets.py)
stamp() { sed 's/rsqco_ck \([1-9][0-9]*\);/rsqco_ck \1; qz_state;/g'; }
if [ "$mode" = compile ]; then script="wait 70; quit"; secs=240; every=999999
elif [ "$mode" = last ]; then script=$(grep -v '^//' $C/tools/testroom/console_last.txt | tr '\n' ' ' | stamp); secs=1100; every=${EVERY:-5}; more=$B/walker.pk3; packs=("${packs[@]/$H\/OLD\/RSQ_GlowInTheDark.pk3/$S/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3}")
elif [ "$mode" = all ]; then script=$(cat $C/tools/testroom/console_new.txt $C/tools/testroom/console.txt | grep -v '^//' | tr '\n' ' ' | stamp); secs=1700; every=${EVERY:-5}; more=$B/walker.pk3
elif [ "$mode" = rest ]; then script=$(grep -v '^//' $C/tools/testroom/console_rest.txt | tr '\n' ' ' | stamp); secs=700; every=${EVERY:-5}; more=$B/walker.pk3
elif [ "$mode" = final ]; then script=$(grep -v '^//' $C/tools/testroom/console_final.txt | tr '\n' ' ' | stamp); secs=700; every=${EVERY:-5}; more=$B/walker.pk3
elif [ "$mode" = short ]; then script=$(grep -v '^//' $C/tools/testroom/console_short.txt | tr '\n' ' ' | stamp); secs=800; every=${EVERY:-5}
else script=$(grep -v '^//' $C/tools/testroom/console.txt | tr '\n' ' ' | stamp); secs=${SECS:-1500}; every=${EVERY:-5}; fi
rm -rf $D/dump_$n $D/shots/$n; mkdir -p $D/dump_$n $D/shots/$n
( while [ -d $D/dump_$n ]; do python3 - $D/dump_$n $D/shots/$n <<'PY'
import sys, glob, os, time
from PIL import Image
fs = sorted(glob.glob(sys.argv[1] + "/*.ppm"))[:-1]          # (the newest may still be being written)
for f in fs:
    try: Image.open(f).convert("RGB").save(os.path.join(sys.argv[2], os.path.basename(f)[:-4] + ".jpg"), quality=85)
    except Exception: pass
    try: os.remove(f)
    except Exception: pass
PY
sleep 4; done ) &
watch=$!
uptime
# the engine's memory, once a second (launch room19 was killed at 6.2 GB and nothing said whether it crept or jumped): logs/<name>.mem
( while [ -d $D/dump_$n ]; do p=$(pgrep -x qzdoom | head -1); [ -n "$p" ] && echo "$(date +%T) $(awk '/VmRSS/{print int($2/1024)}' /proc/$p/status 2>/dev/null) MB $(tail -c 3000 $D/logs/$n.log 2>/dev/null | grep -o 'tic [0-9]*' | tail -1)"; sleep 1; done > $D/logs/$n.mem ) &
QZ_SNDLOG=1 QZ_RES=${QZ_RES:-480} QZ_DUMP_EVERY=$every QZ_DUMP_DIR=$D/dump_$n flock -o -x /home/claude/rig.lock $D/run.sh $n $secs "$script" "${packs[@]}" $more > $D/logs/$n.out 2>&1
kill $watch 2>/dev/null; sleep 1
python3 - $D/dump_$n $D/shots/$n <<'PY'
import sys, glob, os
from PIL import Image
for f in sorted(glob.glob(sys.argv[1] + "/*.ppm")):
    try: Image.open(f).convert("RGB").save(os.path.join(sys.argv[2], os.path.basename(f)[:-4] + ".jpg"), quality=85)
    except Exception: pass
    os.remove(f)
PY
rm -rf $D/dump_$n
grep -h "== $n rc=" $D/logs/$n.out; grep -h "qz: engine" $D/logs/$n.out | head -1
grep -c "" $D/logs/$n.log; grep -h "MAP0[12] - \|^ROOM MAP\|ROOM .*stage is set\|ROOM this is not" $D/logs/$n.log | head -6
grep -iE "script error|VM abort|VM execution aborted|Unknown identifier|unknown (class|actor)|Attempt to|, line [0-9]+:|errors while|could not" $D/logs/$n.log | head -30
ls $D/shots/$n | wc -l
exit; }
