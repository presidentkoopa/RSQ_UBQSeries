#!/bin/bash
# report.sh <tag...>   one line a map from the sweep's logs
D=/home/claude/rigdata
for tag in "$@"; do
  st=$(grep "RSQCO STAT" $D/logs/sw_$tag.log 2>/dev/null | tail -1 | sed 's/RSQCO STAT //')
  wk=$(grep "RSQCO WALK" $D/logs/sw_$tag.log 2>/dev/null | tail -1 | sed 's/RSQCO WALK [^ ]* secs [0-9]* //')
  ok=$(head -1 $D/logs/sw_$tag.res 2>/dev/null | grep -o "ok\|FAIL")
  echo "$tag [$ok] $st | $wk"
done
