#!/bin/bash
# prof.sh <name> <dir of packs to prefer over the rotation's> [script file]: wrap, run, summarize
cd /home/claude/rig; n=$1; d=$2; f=${3:-fight.txt}; L=(); for p in rotpk/RSQ_*.pk3 data/RSQ_Ballistics.pk3; do b=$(basename $p); [ -n "$d" ] && [ -e $d/$b ] && p=$d/$b; L+=($p); done
rm -rf prof_$n; COUNT=${COUNT-RS_ScoreHUD.Layout,TFLV_EventHandler.GaugesTop,RSQMB_Handler.MeterRect,RSQSM_Countdown.Slot} python3 tools/prof4.py prof_$n "${L[@]}" | tail -1
FIRST=$PWD/prof_$n/OPTB_Prof.pk3 SWAPDIR=$PWD/prof_$n INI=$PWD/his.ini ./run.sh p_$n 580 "$(cat $f)" | grep -vi tierlights; python3 tools/sum4.py logs/p_$n.log prof_$n/ids.json ${TOP:-22}
