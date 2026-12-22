cd /home/claude/pcrig; O=/home/claude/rigdata/out; BW=/home/claude/bwii/ZMC-BWIIv0.2.pk3; BD="/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3 /home/claude/rsq_bd_vr_reloaded/pk3/1.2_BD22_VR-Reloaded_3.0.6.17.pk3"; U=/home/claude/rsq_ubqseries/pk3
export RES=64 T=900
for v in pc quest; do for w in 1 0; do W=$([ $w = 1 ] && echo 'qz_lstick "0 1"' || echo "wait 1")
 ./run.sh L_sl_$v$w $v 3 "wait 60; give Rifle; use Rifle; wait 40; $W; wait 50" $BD $U/RSQ_Avatar.pk3 $U/RSQ_Avatar_BD22.pk3
 ./run.sh L_bj_$v$w $v 3 "give RSQBW_MP40; wait 5; use RSQBW_MP40; wait 35; $W; wait 50" $BW $O/std/bj.pk3; done; done
python3 cmph.py 110 L_sl_pc1 L_sl_pc0 L_sl_quest1 L_sl_quest0; python3 cmph.py 80 L_bj_pc1 L_bj_pc0 L_bj_quest1 L_bj_quest0
# the Tactical Rig: the holsters against the eye, standing and walking, old and new
for k in old new; do P=$PWD/tr_old.pk3; [ $k = new ] && P=$PWD/new/RSQ_TacticalRig.pk3; for w in 0 1; do W=$([ $w = 1 ] && echo 'qz_lstick "0 1"' || echo "wait 1"); ./run.sh L_tr_$k$w pc 0 "wait 40; $W; wait 60" $P; done; done
