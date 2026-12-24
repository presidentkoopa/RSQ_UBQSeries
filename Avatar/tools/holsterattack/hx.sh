# hx.sh <name> <seed> <reach 0/1> <solo 0/1> <chaos tics> <T seconds> <packs>
n=$1; sd=$2; re=$3; so=$4; ch=$5; T=$6; shift 6
P=""
if [ $re = 1 ]; then for q in "0 1.6 0 -45 0 0" "0 1.6 0 -70 0 0" "0 1.6 0 0 50 0" "0 1.6 0 0 -50 0" "0 1.6 0 -45 40 0" "0 1.15 0 -50 0 0" "0 1.85 0 -50 0 0" "0 1.5 -0.25 -30 0 0"; do P="$P qz_hmd \"$q\"; wait 400;"; done; P="$P qz_hmd \"9 9 9 0 0 0\"; wait 2; qz_hmd \"0 1.6 0 0 0 0\";"; fi
W=$(( (T - 25) * 35 - re * 3210 ))
RIG=/home/claude/bonerig QZ_PCVR=${PC-1} QZ_RES=120 QZ_EVERY=100000 T=$((T+75)) FR=0.5 bash /home/claude/work/shotbone.sh $n "0 1.6 0 0 0 0" "0.28 1.15 -0.42 30 0 0" "-0.28 1.15 -0.42 30 0 0" "wait 50; $PRE rsqtr_messages 1; hx_seed $sd; hx_reach $re; hx_solo $so; hx_chaos $ch; wait 40; gp_go 1; $P wait $W; $POST quit" "0.5" "$@" 
tr '\r' '\n' < /home/claude/work/log/$n.log | grep -a '^HX' | cut -c1-420
