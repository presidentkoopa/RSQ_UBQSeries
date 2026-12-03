#!/bin/bash
# run_fight.sh <name> <dir with pk3s (00_RSQProf.pk3 bd22vr_i.pk3 census_i.pk3 RSQ_*.pk3)> [jit|interp]
# Private rig copy (rigbin) with a fresh ini every run. Load order: BD22, voxels, probe, BD22 VR, rig01, census, RSQ_* sorted.
cd /home/claude/presidentkoopa/rsq_ubqseries/tools/rig
D=$2; MODE=${3:-jit}
W=/home/claude/work_router
cp $W/rigbin/ini.base $W/rigbin/config/qzdoom.ini
if [ "$MODE" = interp ]; then export QZ_INTERP=1; else unset QZ_INTERP; fi
export B22_RIG=$W/rigbin RSQ_GAMEDATA=/home/claude/gamedata B22_NOPROBE=1 B22_PK3=$D/00_RSQProf.pk3
N=$1
S=${FIGHT_SCRIPT:-'rsqct_layout_asked 1129514440; god; sv_infiniteammo 1; wait 30; netevent cs_wave 100; netevent cs_gun 1; netevent cs_rock 1; wait 300; netevent rsqprof_reset; netevent cs_on; wait 1100; netevent cs_dump; wait 5; quit'}
EX="$( [ -e $D/bd22vr_i.pk3 ] && echo $D/bd22vr_i.pk3) /home/claude/presidentkoopa/rsq_ubqseries/TestRig/maps/rig01.wad $D/census_i.pk3 $(ls $D/RSQ_*.pk3 2>/dev/null | sort | tr '\n' ' ') $EXTRA_PK3"
flock -o -x /home/claude/rig.lock python3 -c 'import sys,rig; rc,t=rig.run(sys.argv[1],sys.argv[2],int(sys.argv[3]),tuple(sys.argv[4:])); print("rc",rc,"t",t)' "$N" "$S" 1500 $EX
mv build/logs/$N.log build/logs/$N.log.out $W/logs/ 2>/dev/null
