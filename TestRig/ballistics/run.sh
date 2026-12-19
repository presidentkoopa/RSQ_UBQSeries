#!/bin/bash
# run.sh <name> <secs> <res> <dump-every or 0> "<console script>" <files...>   (TEST ONLY; one rig launch)
n=$1; t=$2; res=$3; ev=$4; s=$5; shift 5
S=/home/claude/scratch; rm -rf $S/shots/$n; mkdir -p $S/shots/$n $S/logs
envs="QZ_RES=$res EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 QZ_SNDLOG=1"
[ "$ev" != 0 ] && envs="$envs QZ_DUMP_EVERY=$ev QZ_DUMP_DIR=$S/shots/$n"
start=$(date +%s)
env $envs timeout $t $S/rig/qz -iwad /mnt/user-data/uploads/DOOMWork/doom2.wad -file "$@" -nosound -warp 1 -skill 3 +logfile $S/logs/$n.log "+$s" > $S/logs/$n.out 2>&1
echo "rc=$? secs=$(( $(date +%s) - start )) frames=$(ls $S/shots/$n 2>/dev/null | wc -l)"
grep -n -i "script error\|VM abort\|Unknown class\|errors while\|Execution could not\|shader.*error\|ERROR:" $S/logs/$n.log | head -8 | cut -c1-240
