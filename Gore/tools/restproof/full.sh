# full.sh <pack> <games|all>: tic by tic (asleep / awake, same pack), pickups (asleep / awake), save-load-switches-next map
P=$1; W=$2; rm -f logs/full.*done
OFF="+rsqgo_up_still 0 +rsqgo_up_rests 0 +rsqgo_fx_combat 0 +rsqgo_lfx_unseen 0 +rsqgo_lfx_smoke 0 +rsqgo_lfx_blood 0 +rsqgo_lfx_idle 0 +rsqgo_up_heads 0 +rsqgo_up_carried 0 +rsqgo_lfx_sky 0"
ON="+rsqgo_up_still 1 +rsqgo_up_rests 0 +rsqgo_fx_combat 0 +rsqgo_lfx_unseen 0 +rsqgo_lfx_smoke 0 +rsqgo_lfx_blood 0 +rsqgo_lfx_idle 0 +rsqgo_up_heads 0 +rsqgo_up_carried 1 +rsqgo_lfx_sky 1"
(CV="$OFF" JOBS=1 ./g.sh ./hash.sh ha $W $P > logs/ha.txt 2>&1) & (CV="$ON" JOBS=1 ./g.sh ./hash.sh hb $W $P > logs/hb.txt 2>&1) & wait
touch logs/full.hash.done
(S=0 JOBS=1 ./g.sh ./tch.sh t0 $W $P > logs/t0.txt 2>&1) & (S=1 JOBS=1 ./g.sh ./tch.sh t1 $W $P > logs/t1.txt 2>&1) & wait
touch logs/full.tch.done
JOBS=2 ./g.sh ./sf.sh sf $W $P > logs/sf.txt 2>&1
touch logs/full.sf.done
