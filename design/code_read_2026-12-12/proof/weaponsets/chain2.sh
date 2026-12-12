#!/bin/bash
cd /home/claude/proof/weaponsets/runs
while [ ! -f chain.done ]; do sleep 20; done
for job in "wos2 new" "wos2 old"; do
  flock -x /home/claude/rig.lock python3 ../run.py $job > chain_$(echo $job | tr ' ' _).txt 2>&1
done
echo done > chain2.done
