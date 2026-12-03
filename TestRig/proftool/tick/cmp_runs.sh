#!/bin/bash
# cmp_runs.sh <cmpset dir> <tag>: the comparator fights -- settings flipped twice mid-fight; and the idle map with a map change and a save / load
W=/home/claude/work_tick; D=$1; T=$2
F1='rsqtr_reach 1.2; rsqtr_eye_m 1.75; rsqtr_r3_f 0.05; rsqtr_r0_rad 0.2; rsqtr_markers 2; rsqtr_icons 0; rsqgb_kr_life 3; rsqgb_kr_magnet 4; rsqgn_ceilfit 1; rsqls_beam 0; rsqgc_card 0; vr_vunits_per_meter 40; vr_control_scheme 10; rsqsm_wakes 0; rsqdg_on 0; rsqff_show_flare 0'
F2='rsqtr_reach 0.9; rsqtr_eye_m 1.5; rsqtr_r3_f -0.05; rsqtr_r0_rad 0.12; rsqtr_markers 0; rsqtr_icons 1; rsqgb_kr_life 0; rsqgb_kr_magnet 0; rsqgn_ceilfit 2; rsqls_beam 1; rsqgc_card 1; vr_vunits_per_meter 34; vr_control_scheme 0; rsqsm_wakes 1; rsqdg_on 1; rsqff_show_flare 1'
FIGHT_SCRIPT="rsqct_layout_asked 1129514440; god; sv_infiniteammo 1; wait 30; netevent cs_wave 100; netevent cs_gun 1; netevent cs_rock 1; wait 300; netevent cs_on; wait 350; $F1; wait 350; $F2; wait 400; netevent cs_dump; wait 5; quit" \
  $W/tools/run_fight.sh K_fight_$T $D >/dev/null 2>&1
FIGHT_SCRIPT="rsqct_layout_asked 1129514440; wait 10; map MAP15; wait 80; god; notarget; wait 300; $F1; wait 200; save rsqchk; wait 100; map MAP16; wait 200; $F2; wait 150; load rsqchk; wait 400; quit" MAPWAD= SECS=900 \
  $W/tools/run_fight.sh K_idle_$T $D >/dev/null 2>&1
for n in K_fight_$T K_idle_$T; do
  echo "== $n"; grep -A1 "Script error\|VM execution aborted" $W/logs/$n.log | grep -v "voxeldef\|No sprites\|^--" | head -5
  grep "RSQCHK ====" $W/logs/$n.log | tail -3
  awk '/RSQCHK ==== /{last=NR} {a[NR]=$0} END{for(i=last+1;i<=NR;i++) if (a[i] ~ /^RSQCHK/) print a[i]}' $W/logs/$n.log
  grep "RSQCHK MISMATCH" $W/logs/$n.log | head -5
done
