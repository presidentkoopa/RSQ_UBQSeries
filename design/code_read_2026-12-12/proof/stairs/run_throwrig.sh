#!/bin/sh
# TEST ONLY: throwrig set A at 72 Hz, OLD and NEW pk3s (logs and tables in runs/throwrig/)
export WS_IWAD=/mnt/user-data/uploads/DOOMWork/doom2.wad WS_RUNS=/home/claude/proof/stairs/runs/throwrig QZ_RES=80 WS_RIGBIN=/tmp/rigbin_stairs_tr PYTHONDONTWRITEBYTECODE=1
for B in OLD NEW; do
  P=/home/claude/proof/$(echo $B | tr A-Z a-z)
  python3 /home/claude/rsq_ubqseries/tools/throwrig/throwrig.py disc saber grenade flare dgrab --hz 72 --set A --tag $B --pk3dir $P > $WS_RUNS/throwrig_$B.txt 2>&1
done
echo done > $WS_RUNS/throwrig.done
