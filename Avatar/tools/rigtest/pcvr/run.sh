# run.sh <name> <pc|quest> <motion> "<console>" <pk3...>: one run with a steady clock, 90 frames a second; every drawn model's place in log/<name>.txt
R=/home/claude/pcrig; n=$1; w=$2; mo=$3; c=$4; shift 4; mkdir -p $R/log $R/dump_$n; cp /home/claude/rsq_ubqseries/tools/rig/bin/config/* $R/rig/config/
cd $R/rig; [ $w = pc ] && { export QZ_PCVR=1; V=10; } || V=15; sed -i "s/^vr_mode=.*/vr_mode=$V/" config/qzdoom.ini
env QZ_MOTION=0 QZ_DT=${DT:-0.011111} QZ_LOGM=$R/log/$n.txt QZ_HMD="${HEAD-0 1.65 0 -8 0 0}" QZ_RHAND="${RH-0.22 1.30 -0.36 30 5 0}" QZ_LHAND="${LH--0.22 1.28 -0.38 30 -5 0}" QZ_RES=${RES:-64} QZ_DUMP_EVERY=${EV:-0} QZ_DUMP_DIR=$R/dump_$n \
 LD_PRELOAD="$R/vclock.so /home/claude/rigdata/nestedmap.so" EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout ${T:-280} ./qz -iwad ${IWAD:-/mnt/user-data/uploads/DOOMWork/doom2.wad} -file "$@" -nostartup -nosound -warp 1 -skill 3 +logfile $R/log/$n.log "+vr_mode; cl_capfps 0; wait 40; qz_motion $mo; $c; quit" > $R/log/$n.out 2>&1
echo "$n rc=$? lines $(wc -l < $R/log/$n.txt)"; grep -aiE "VM abort|script error.*(rs|av)|MPUT|MSTAT" $R/log/$n.log | cut -c1-150 | sort -u | head -5
