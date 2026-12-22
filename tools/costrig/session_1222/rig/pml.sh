#!/bin/bash
# pml.sh <name> <order> <prof dir>: the melee profile run (idle, then both fists swinging)
cd /home/claude/rig
FIRST=$PWD/$3/OPTB_Prof.pk3 ORDER=$PWD/$2 INI=$PWD/data/qzdoom.ini timeout 190 bash /home/claude/rsq_ubqseries/tools/costrig/run.sh $1 180 "+wait 140; optb_all 1; wait 70; echo OPTB PHASE idle; wait 700; echo OPTB PHASE swing; $(cat swing.txt); echo OPTB PHASE end; wait 5; quit" | head -8
