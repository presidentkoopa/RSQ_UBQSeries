#!/bin/bash
# abrun.sh: how far behind is he on the whole, by run-up half-life? MAP01, 40 s a run, several runs a setting (TEST ONLY)
cd /home/claude/rigdata
one() { # tag weight heft
  IWAD=$PWD/doom2.wad WARP=1 QZ_RES=200 ./run.sh ab_$1 100 "rsqco_debug 1; rsqco_weight $2; rsqco_heft $3; god; wait 1600; quit" /home/claude/rsq_ubqseries/Companion/RSQ_Companion.pk3 $PWD/pk3/walker.pk3 > logs/ab_$1.res 2>&1
  echo "$1 $(grep -h 'RSQCO STAT' logs/ab_$1.log | grep -v fight | tail -1 | grep -o 'avggap [0-9]*' )" >> /tmp/ab_results.txt
}
rm -f /tmp/ab_results.txt
for r in 1 2 3 4; do
  one off_$r 0 4 & one h7_$r 1 7 & wait
  one h4_$r 1 4 & one h25_$r 1 2.5 & wait
done
echo DONE >> /tmp/ab_results.txt
