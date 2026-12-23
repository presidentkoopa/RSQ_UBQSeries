#!/bin/bash
# scnrun.sh "<tag> <iwad> <warp with _ for space> <scenario> <skip>"
set -- $1
/home/claude/rigdata/scn1.sh "$1" "$2" "${3//_/ }" "$4" "$5" 0 2>/dev/null
