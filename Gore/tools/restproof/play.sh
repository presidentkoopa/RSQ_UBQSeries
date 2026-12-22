#!/bin/bash
# play.sh <name> <map> <files...>: census + 350 tics idle, then every monster killed over 140 tics, watched 700, census
n=$1; m=$2; shift 2
./run.sh $n ${SECS:-500} "wait 105; netevent gp_god; wait 5; netevent gp_census; netevent gp_tally:1; wait 5; netevent gp_idle:350; wait 400; netevent gp_killall:140:700; wait 760; netevent gp_census; wait 10; quit" $m "$@" gp/out/gpprobe.pk3
