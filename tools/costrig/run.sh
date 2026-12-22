#!/bin/bash
# run.sh <name> <secs> "<console script>" [pk3...] ; SWAPDIR=<dir>: any base pack with the same basename there is used instead ; FIRST=<pk3> loads first; INI=<file>
n=$1; t=$2; s=$3; shift 3; D=/home/claude/rig
files=(); [ -n "$FIRST" ] && files+=("$FIRST")
while read -r f; do [ -z "$f" ] && continue; b=$(basename "$f"); [ -n "$SWAPDIR" ] && [ -e "$SWAPDIR/$b" ] && f="$SWAPDIR/$b"; files+=("$f"); done < "${ORDER:-$D/base.txt}"
for x in "$@"; do files+=("$(realpath "$x")"); done
rm -f $D/logs/$n.log $D/logs/$n.out; rm -rf $D/w_$n; cp -r $D/r $D/w_$n; [ -n "$INI" ] && cp "$INI" $D/w_$n/config/qzdoom.ini
(cd $D/w_$n && env ${PRE:+LD_PRELOAD=$PRE} QZ_RES=${RES:-200} QZ_DUMP_EVERY=${DUMP:-0} QZ_DUMP_DIR=$D/dump_$n EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=${LPT-0} timeout $t ./qz -iwad $D/data/doom.wad -file "${files[@]}" -nosound -nomusic +logfile $D/logs/$n.log +gl_customshader 0 +rsqgd_profile 2 +use_staticrng 1 +rngseed 1 $EXTRA +map ${MAP:-E1M1} "$s" > $D/logs/$n.out 2>&1); rc=$?
rm -rf $D/w_$n
echo "== $n rc=$rc; $(grep -aoE 'E[0-9]M[0-9] - .*' $D/logs/$n.log | head -1)"
grep -aiE "script error|VM execution aborted|Execution could not continue|errors while|undefined|unknown identifier" $D/logs/$n.log $D/logs/$n.out | grep -av GLDEFS | sed 's/^[^:]*://' | sort -u | head -${BAD:-12}
