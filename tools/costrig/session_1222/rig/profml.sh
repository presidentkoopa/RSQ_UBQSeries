#!/bin/bash
# profml.sh <tag> "<SUB classes>" <melee.pk3> <dg.pk3> <avatar.pk3>
cd /home/claude/rig; P=/home/claude/rsq_ubqseries/tools/costrig/prof4.py
rm -rf prof_$1
PLAYONLY=RSQDG_Reach SUB=$2 python3 $P prof_$1 $3 $4 $5 $(grep "RSQ_Grapple\|RSQ_Wheel" order_av8.txt) | tail -1
sed -E "s#^.*/(RSQ_(Melee|DistanceGrab|Avatar|Grapple|Wheel).pk3)#/home/claude/rig/prof_$1/\1#" order_av8.txt > order_$1.txt
bash pml.sh mlp_$1 order_$1.txt prof_$1 | grep -v GLDEFS -i | head -1
grep -aE "Script error" -A2 logs/mlp_$1.log | grep -vi "gldefs\|^--" | head -4
python3 subsum.py logs/mlp_$1.log prof_$1 ${N:-60}
