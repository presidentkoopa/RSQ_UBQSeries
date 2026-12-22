#!/bin/bash
# cyc.sh <dir> [mods...]: build the named mods, boot the full order, show script errors
d=$1; shift; [ $# -gt 0 ] && { ./build.sh $d "$@" > /tmp/b.txt 2>&1; grep -i "error" /tmp/b.txt; rm -f $d/RSQ_Environment.pk3; }; [ -n "$BD" ] && python3 mkbd.py $d | head -1; [ -n "$LT" ] && ./mkfield.sh $d > /tmp/mkf.txt 2>&1; grep -iE "error|refus|BrokenPipe" /tmp/mkf.txt
SWAPDIR=$PWD/$d INI=$PWD/his.ini ./run.sh cyc 300 "${S:-+wait 100; quit}" | grep -v TierL; grep -aE "(\.zs|\.zsc|zscript.*), line [0-9]+:|VM execution|errors, " logs/cyc.log logs/cyc.out | sed 's/^[^:]*:[0-9]*://' | sort -u | grep -v "warning\|Self pointer" | head -${N:-30}
