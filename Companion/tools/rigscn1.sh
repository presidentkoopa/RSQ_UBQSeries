#!/bin/bash
# scn1.sh <tag> <iwad> <warp> <scenario> <skip> [plan]   one scenario run; the engine is stopped as soon as it has its result
tag=$1; iwad=$2; warp=$3; scn=$4; skip=$5; plan=${6:-0}
D=/home/claude/rigdata; n=scn_$tag
rm -rf $D/rig_$n; cp -r $D/rig $D/rig_$n; rm -f $D/logs/$n.log
(cd $D/rig_$n && env QZ_RES=200 EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout 75 ./qz -iwad $D/$iwad.wad -file $D/pk3/RSQ_Companion_dev.pk3 $D/pk3/scenario.pk3 -nosound -warp $warp -skill 3 +logfile $D/logs/$n.log "+rsqco_debug 1; rsqco_scn $scn; rsqco_scn_skip $skip; rsqco_scn_plan $plan; kill monsters; god; wait 2400; quit" > $D/logs/$n.out 2>&1) &
t0=$(date +%s)
while kill -0 $! 2>/dev/null; do
  if grep -q "RSQCO SCN RESULT\|RSQCO SCN .* PLAN" $D/logs/$n.log 2>/dev/null; then
    if [ "$plan" = 1 ] || grep -q "RSQCO SCN RESULT" $D/logs/$n.log; then sleep 0.3; pkill -f "logs/$n.log" 2>/dev/null; break; fi
  fi
  if grep -qiE "VM execution aborted|Script error|, line [0-9]+:|Execution could not continue" $D/logs/$n.log $D/logs/$n.out 2>/dev/null; then sleep 0.3; pkill -f "logs/$n.log" 2>/dev/null; break; fi
  sleep 0.5
done
wait 2>/dev/null
rm -rf $D/rig_$n
echo "$tag secs $(( $(date +%s) - t0 )): $(grep -h 'RSQCO SCN' $D/logs/$n.log 2>/dev/null | sed 's/RSQCO SCN //' | tr '\n' ';' | cut -c1-420) $(grep -hiE 'VM execution aborted|Script error|, line [0-9]+:' $D/logs/$n.log $D/logs/$n.out 2>/dev/null | head -3 | tr '\n' ' ')"
