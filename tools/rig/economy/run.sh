#!/bin/bash
# run.sh <name> <secs> "<console script>" [extra pk3...]   ORDER=<file> overrides base.txt; MAP=<n> the map (1); SWAP="old=new ..." replaces a base entry by basename
n=$1; t=$2; s=$3; shift 3
D=${RIG:-/home/claude/rig}
files=()
while read -r f; do
  [ -z "$f" ] && continue
  for sw in $SWAP; do o=${sw%%=*}; nw=${sw#*=}; [ "$(basename "$f")" = "$o" ] && f=$nw; done
  files+=("$f")
done < "${ORDER:-$D/base.txt}"
for x in "$@"; do files+=("$(realpath "$x")"); done
rm -f $D/logs/$n.log $D/logs/$n.out
(cd $D/r && env QZ_RES=200 EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout $t ./qz -iwad ${IWAD:-/mnt/user-data/uploads/DOOMWork/doom2.wad} -file "${files[@]}" -nosound -warp ${MAP:-1} -skill ${SKILL:-4} +logfile $D/logs/$n.log ${s:+"+$s"} > $D/logs/$n.out 2>&1)
rc=$?
bad=$(grep -aiE "script error|VM abort|VM execution aborted|exception|unknown (class|actor)|errors while|Execution could not continue|error:" $D/logs/$n.log $D/logs/$n.out 2>/dev/null | grep -aviE "pw.conf|ALSA|ALSOFT|pipewire" | sed 's/^[^:]*://' | sort -u | comm -23 - $D/baseline_bad.txt 2>/dev/null | head -15)
echo "== $n rc=$rc $(grep -ac . $D/logs/$n.log 2>/dev/null) log lines; map: $(grep -aoE 'MAP[0-9][0-9] - [^$]*' $D/logs/$n.log | head -1)"
[ -n "$bad" ] && echo "$bad"
