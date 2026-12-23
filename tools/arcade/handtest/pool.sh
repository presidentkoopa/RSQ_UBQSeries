#!/bin/bash
# pool.sh <tag> <every n frames a picture> <head pitch>: the pool strokes (his words 2026-12-23 12:05)
B=/home/claude/built; cd /home/claude/holdrun; rm -f hr.pk3; (cd d && zip -q -r ../hr.pk3 .); X=$(./chk.sh); echo "load: $X"; [ "$(echo "$X" | head -1)" = "exit 0" ] || { grep -v GL_ /home/claude/rigdata/logs/hrl.log | tail -8 | cut -c1-250; exit 1; }
RES=${RES:-64} ./run.sh $1 $2 "wait 50; map RSQAR00; wait 5; qz_hz 72; qz_hmd \"0 1.6 0 $3 0 0\"; wait 30; qz_rstick \"1 0\"; wait 8; qz_rstick \"0 0\"; wait ${W:-7000}; quit" $PWD/vdvr.pk3 $B/RSQ_Score.pk3 $B/RSQ_VisualRewards.pk3 $B/RSQ_ArcadeSystems.pk3 $PWD/hr.pk3
grep -E "^HR|cript error|aborted|Attempt|tried to" /home/claude/rigdata/logs/$1.log | cut -c1-330 | head -120
