#!/bin/bash
# tch.sh <name> <map> <files>: the player takes everything on a map, again, then after a load (S: pickups asleep 1 or awake 0)
n=$1; m=$2; shift 2
XARGS="-rngseed 4711 +rsqgo_up_still $S +rsqgo_lfx_idle 0" ./run.sh $n 300 "wait 150; netevent gp_godonly; netevent gp_touchall; wait 20; netevent gp_touchall; wait 200; save tt x; wait 10; load tt; wait 60; netevent gp_touchall; wait 5; quit" $m "$@" gp/out/gpprobe.pk3
