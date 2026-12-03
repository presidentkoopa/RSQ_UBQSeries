#!/bin/bash
# build_cmpset.sh <src dir of new pk3s> <out dir>: the comparator set (the new pk3s with the old decisions beside)
set -e
S=$1; O=$2; W=/home/claude/work_router
mkdir -p $O && rm -f $O/*.pk3 && cp $S/*.pk3 $O/ && rm -f $O/00_RSQProf.pk3
T=$(mktemp -d); cp $W/cmp/cmp_probe_zscript.txt $T/zscript.txt; cp $W/cmp/cmp_probe_MAPINFO.txt $T/MAPINFO.txt
(cd $T && zip -q -X $O/00_RSQProf.pk3 zscript.txt MAPINFO.txt); rm -rf $T
python3 -I $W/cmp/cmp_inject.py $O
