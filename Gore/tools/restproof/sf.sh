#!/bin/bash
# sf.sh <name> <map> <files>: save, fight, load, fight, switches off and on in play, save, load, the next map; script errors show
declare -A N=([P1M4]=P1M5 [TANK]=SHRINE [64UE_SIN]=64UE_DIS [TT01]=TEST01 [C1M1]=C1M2 [MAP05]=MAP06 [MAP15]=MAP16)
n=$1; m=$2; shift 2
SCR="wait 60; netevent gp_godonly; wait 60; save sl1 x; wait 10; netevent gp_killat:140:60:400; wait 60; load sl1; wait 40; netevent gp_godonly; netevent gp_killat:200:60:300; wait 120; rsqgo_lfx_unseen 0; rsqgo_lfx_blood 0; rsqgo_lfx_idle 0; rsqgo_up_still 0; wait 20; rsqgo_lfx_unseen 1; rsqgo_lfx_blood 1; rsqgo_lfx_idle 1; rsqgo_up_still 1; wait 100; save sl2 y; wait 10; load sl2; wait 80;"
XARGS="+rsqgo_debug 1" ./run.sh $n 400 "$SCR map ${N[$m]}; wait 420; echo SFEND; quit" $m "$@" gp/out/gpprobe.pk3 >/dev/null
echo "$n end $(grep -c '^SFEND' logs/$n.log) debug lines $(grep -c 'RSQ Effects' logs/$n.log) aborts $(grep -cE 'VM exec|VM abort|abort' logs/$n.log)"; grep -E "VM exec|abort" -A3 logs/$n.log | head -5
