#!/bin/bash
n=$1; m=$2; shift 2
XARGS="-rngseed 4711 $CV" taskset -c $CORE ./run.sh $n 400 "wait 60; netevent gp_god; netevent gp_idle:240; netevent gp_killat:320:100:520; wait 800; quit" $m "$@" gp/out/gpprobe.pk3
