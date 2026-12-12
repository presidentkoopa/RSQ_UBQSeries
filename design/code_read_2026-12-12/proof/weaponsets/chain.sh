#!/bin/bash
cd /home/claude/proof/weaponsets/runs
for job in "wos new" "wos old" "gnrc new" "gnrc old"; do
  flock -x /home/claude/rig.lock python3 ../run.py $job > chain_$(echo $job | tr ' ' _).txt 2>&1
done
echo done > chain.done
