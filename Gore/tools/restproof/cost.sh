#!/bin/bash
n=$1; m=$2; shift 2
./run.sh $n 300 "wait 150; netevent gp_god; wait 20; netevent gp_cost; wait 5; quit" $m "$@" gp/out/gpprobe.pk3
