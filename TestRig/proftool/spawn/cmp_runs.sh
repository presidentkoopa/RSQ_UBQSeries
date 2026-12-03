#!/bin/bash
# cmp_runs.sh <cmpset dir> <tag>: two comparator fights -- defaults, and the settings flipped (and flipped again mid-fight)
W=/home/claude/work_router; D=$1; T=$2
SUM='summon ExplosiveBarrel; summon DSweap; summon Chainsaw; summon HandGrenade; summon ShortGrenade; summon Rocket2; summon GrenadeMissile; summon Lightsaber; summon Shotgun; summon RocketLauncher; summon ExplosiveBarrel1; summon RSQGN_Thrown'
FIGHT_SCRIPT="rsqct_layout_asked 1129514440; god; sv_infiniteammo 1; wait 30; $SUM; netevent cs_wave 100; netevent cs_gun 1; netevent cs_rock 1; wait 300; netevent cs_on; $SUM; wait 300; $SUM; wait 300; $SUM; wait 300; netevent cs_dump; wait 200; quit" \
  $W/tools/run_fight.sh C_def_$T $D >/dev/null 2>&1
A='rsqml_slappers 1; rsqgc_cnd 1; rsqsm_trig_grenade 1; rsqsm_trig_ou 0; rsqsm_closecall 1; rsqgn_bd_launchers 0; rsqgn_barrel_replace_bd 0; ubqs_bd_sword 0'
B='rsqml_slappers 0; rsqsm_trig_grenade 0; rsqsm_trig_ou 1; rsqgn_bd_launchers 1; rsqgn_barrel_replace_bd 1; ubqs_bd_sword 1; rsqgn_barrel_on 0'
C='ubqs_on 0; rsqgo_on 0; rsqgc_cnd 0; rsqgn_barrel_on 1; rsqsm_trig_grenade 1'
FIGHT_SCRIPT="rsqct_layout_asked 1129514440; god; sv_infiniteammo 1; $A; wait 30; $SUM; netevent cs_wave 100; netevent cs_gun 1; netevent cs_rock 1; wait 300; netevent cs_on; $SUM; wait 300; $B; $SUM; wait 300; $C; $SUM; wait 300; netevent cs_dump; wait 200; quit" \
  $W/tools/run_fight.sh C_flip_$T $D >/dev/null 2>&1
for n in C_def_$T C_flip_$T; do
  echo "== $n"; grep -A1 "Script error\|VM execution aborted" $W/logs/$n.log | grep -v "voxeldef\|No sprites\|^--" | head -5
  awk '/RSQCMP ==== /{last=NR} {a[NR]=$0} END{for(i=last;i<=NR;i++) if (a[i] ~ /^RSQCMP/) print a[i]}' $W/logs/$n.log
  grep "RSQCMP MISMATCH" $W/logs/$n.log | head -5
done
