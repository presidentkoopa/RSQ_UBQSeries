#!/bin/bash
# mkset.sh <set dir> <plain pk3>...: a set = symlinks to inst_base, our probe, and the given pk3s instrumented in place
cd /home/claude/work_tick; S=$1; shift
rm -rf $S; mkdir -p $S; for f in inst_base/*; do ln -s ../inst_base/$(basename $f) $S/; done
rm $S/00_RSQProf.pk3; cp 00_RSQProf.pk3 $S/
for f in "$@"; do rm -f $S/$(basename $f); python3 -I /home/claude/wt_tick/TestRig/proftool/instrument.py $f $S/$(basename $f); done
