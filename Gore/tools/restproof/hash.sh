#!/bin/bash
n=$1; m=$2; shift 2
XARGS="-rngseed 4711 $CV" ./run.sh $n 400 "wait 20; netevent gp_god; netevent gp_sum:20; netevent gp_killat:360:100:500; $EX wait 760; quit" $m "$@" gp/out/gpprobe.pk3
