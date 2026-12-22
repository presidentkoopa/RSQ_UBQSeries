#!/bin/bash
# prof.sh <name> <map> <files...>: the timing run, sampled 1000 times a second of processor time
n=$1; m=$2; shift 2
export LD_PRELOAD=$PWD/samp.so SAMP_OUT=$PWD/logs/$n.samp
XARGS="-rngseed 4711 $CV" ./run.sh $n 500 "wait 60; netevent gp_god; netevent gp_idle:700; netevent gp_killat:760:100:520; wait 1300; quit" $m "$@" gp/out/gpprobe.pk3
