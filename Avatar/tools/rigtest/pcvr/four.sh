# four.sh <tag> [bodies]: the other four, hands moving, a PC headset's order; walk with WALK=1
cd /home/claude/pcrig; O=/home/claude/rigdata/out; export RES=${RES:-600} EV=${EV:-12} T=900 HEAD="${HEAD-0 1.65 0 -30 0 0}" RH="0.20 1.35 -0.42 5 5 0" LH="-0.20 1.28 -0.40 10 -5 0"; [ -n "$WALK" ] && W="qz_lstick \"0 1\"" || W="wait 1"
for b in ${2:-bj simon mac jones}; do case $b in
bj) ./run.sh $1_bj pc ${MO:-1} "wait 40; give RSQBW_MP40; wait 2; use RSQBW_MP40; wait 40; $W; wait 45" /home/claude/bwii/ZMC-BWIIv0.2.pk3 $O/std/bj.pk3;;
simon) ./run.sh $1_simon pc ${MO:-1} "wait 80; $W; wait 45" $O/cv_stub.pk3 $O/std/simon.pk3;;
mac) ./run.sh $1_mac pc ${MO:-1} "wait 80; $W; wait 45" $O/std/mac.pk3;;
jones) ./run.sh $1_jones pc ${MO:-1} "wait 20; map JNROOM; wait 100; $W; wait 45" /home/claude/venturous/x/Venturous_1.7.2.pk3 $O/jp.pk3 $O/jnroom.pk3;;
esac; grep -aiE "script error|abort|unknown" log/$1_$b.log | sort -u | head -3; python3 lay.py $1_$b; done
