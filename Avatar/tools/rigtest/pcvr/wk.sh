# wk.sh <tag> <pack>: the marine walks with BD22's rifle, both hands moving
cd /home/claude/pcrig; BD="/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3 /home/claude/rsq_bd_vr_reloaded/pk3/1.2_BD22_VR-Reloaded_3.0.6.17.pk3"
HEAD="0 1.65 0 -30 0 0" RH="0.20 1.35 -0.42 5 5 0" LH="-0.20 1.28 -0.40 10 -5 0" RES=${RES:-700} EV=${EV:-12} T=900 ./run.sh wk_$1 pc ${MO:-1} "wait 60; give Rifle; use Rifle; wait 40; ${X:-qz_lstick \"0 1\"}; wait 45" $BD $2 /home/claude/rsq_ubqseries/pk3/RSQ_Avatar_BD22.pk3
