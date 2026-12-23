#!/bin/bash
# sweep1.sh "<tag>|<iwad>|<warp>|<pwad or empty>" [secs]   one map, the marine following the walker (TEST ONLY)
IFS='|' read -r tag iwad warp pwad <<< "$1"
secs=${2:-60}
D=/home/claude/rigdata
files=()
[ -n "$pwad" ] && files+=(/home/claude/rsq_ubqseries/WADs/$pwad.wad)
files+=($D/pk3/RSQ_Companion_dev.pk3 $D/pk3/walker.pk3)
IWAD=$D/$iwad.wad WARP="$warp" $D/run.sh sw_$tag $((secs + 60)) "rsqco_debug 1; kill monsters; god; wait $((secs * 35 + 35)); quit" "${files[@]}" > $D/logs/sw_$tag.res 2>&1
