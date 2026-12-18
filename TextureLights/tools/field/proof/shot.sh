#!/bin/bash
# shot.sh <name> <x> <y> <ang> <hmd pitch> <extra console> <pk3...>  (frame at ~tic WAIT, default 450)
n=$1; x=$2; y=$3; a=$4; pt=$5; ex=$6; shift 6
QZ_RES=${QZ_RES:-480} DUMP_EVERY=${DUMP_EVERY:-150} ./run.sh $n ${SECS:-300} "rsxd_light ${DARK:-80}; rsxp_on 1; rsxp_x $x; rsxp_y $y; wait 45; qz_hmd \"0 1.6 0 $pt $((a-${START:-90})) 0\"; $ex wait ${WAIT:-400}; quit" "$@" probes/dark.pk3 probes/at.pk3 | tail -2
./png.sh $n ${FRAME:-last}
