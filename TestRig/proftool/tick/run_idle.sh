#!/bin/bash
# run_idle.sh <name> <dir>: doom2 MAP15, standing still, god+notarget; profile tics ~90..1050
FIGHT_SCRIPT='rsqct_layout_asked 1129514440; wait 10; map MAP15; wait 80; god; notarget; wait 5; netevent rsqprof_reset; wait 980; quit' MAPWAD= SECS=900 /home/claude/work_tick/tools/run_fight.sh "$@"
