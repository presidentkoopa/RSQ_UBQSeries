#!/bin/bash
# run_fight.sh <name> <dir with pk3s (00_RSQProf.pk3 [bd22vr_i.pk3] census_i.pk3 RSQ_*.pk3)>
# Private rig copy with a fresh ini every run. Load order: BD22, voxels, probe, BD22 VR, rig01, census, RSQ_* sorted.
cd /home/claude/wt_tick/tools/rig
D=$2
W=/home/claude/work_tick
cp $W/rigbin/ini.base $W/rigbin/config/qzdoom.ini
export B22_RIG=$W/rigbin RSQ_GAMEDATA=/home/claude/gamedata B22_NOPROBE=1 B22_PK3=$D/00_RSQProf.pk3 B22_BUILD=$W/build
N=$1
S=${FIGHT_SCRIPT:-'rsqct_layout_asked 1129514440; god; sv_infiniteammo 1; wait 30; netevent cs_wave 100; netevent cs_gun 1; netevent cs_rock 1; wait 300; netevent rsqprof_reset; netevent cs_on; wait 1100; netevent cs_dump; wait 5; quit'}
BDV=${BDVR:-$D/bd22vr_i.pk3}
EX="$BDV ${MAPWAD-/home/claude/wt_tick/TestRig/maps/rig01.wad} $D/census_i.pk3 $(ls $D/RSQ_*.pk3 2>/dev/null | sort | tr '\n' ' ') $EXTRA_PK3"
flock -o -x /home/claude/rig.lock python3 -c 'import sys,rig; rc,t=rig.run(sys.argv[1],sys.argv[2],int(sys.argv[3]),tuple(sys.argv[4:])); print("rc",rc)' "$N" "$S" ${SECS:-1500} $EX
mv $W/build/logs/$N.log $W/build/logs/$N.log.out $W/logs/ 2>/dev/null
