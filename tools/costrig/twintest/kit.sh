cd /home/claude/rig; P=/home/claude/rsq_ubqseries/tools/costrig/prof4.py
rm -rf prof_k$1; python3 $P prof_k$1 $(grep "/RSQ_Monsters.pk3" $2) | tail -1 >/dev/null; sed "s#^.*/RSQ_Monsters.pk3#/home/claude/rig/prof_k$1/RSQ_Monsters.pk3#" $2 > order_k$1.txt
FIRST=$PWD/prof_k$1/OPTB_Prof.pk3 ORDER=$PWD/order_k$1.txt INI=$PWD/data/qzdoom.ini timeout 200 bash /home/claude/rsq_ubqseries/tools/costrig/run.sh mk_$1 190 "+wait 105; rsq_mon_worldtier $3; wait 200; optb_all 1; wait 75; echo OPTB PHASE idle; wait 600; echo OPTB PHASE end; wait 5; quit" >/dev/null
python3 /home/claude/rsq_ubqseries/tools/costrig/sum4.py logs/mk_$1.log prof_k$1/ids.json 3 2>&1 | grep -A3 "^-- idle PLAY" | tr '\n' '|' | cut -c1-220; echo " <- $1 tier $3"
