#!/bin/bash
# door.sh <name> <console extra> <pk3...>: rig03 (the door room). The door opens from tic 150 (1 unit a tic, 156 units) and shuts from tic 400. A frame every 12.
n=$1; ex=$2; shift 2
R=/home/claude/rigdata; rm -rf $R/shots/$n; mkdir -p $R/shots/$n; rm -f $R/logs/$n.log
F=(); for a in "$@"; do F+=("$(realpath "$a")"); done
(cd $R/rig && env QZ_RES=${QZ_RES:-400} QZ_DUMP_EVERY=${DUMP_EVERY:-12} QZ_DUMP_DIR=$R/shots/$n EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout ${SECS:-580} ./qz -iwad /mnt/user-data/uploads/DOOMWork/doom2.wad -file /home/claude/repos/RSQ_UBQSeries/TestRig/maps/rig03.wad "${F[@]}" /home/claude/work/probes/at.pk3 -nosound -warp 1 -skill 3 +logfile $R/logs/$n.log "+rsxp_on 1; rsxp_x -220; rsxp_y -144; rsxp_shot 0; wait 20; netevent RSEnvTime 1; qz_hmd \"0 1.6 0 -18 0 0\"; rsxp_dopen 150; rsxp_dclose 400; rsxp_dspeed 8; rsxd_light -1; rstl_debug 0; $ex wait ${WAIT:-600}; quit" > $R/logs/$n.out 2>&1)
echo "== $n rc=$? frames $(ls $R/shots/$n | wc -l)"; grep -a -iE "script error|VM abort|Execution could not" $R/logs/$n.log | head -3
