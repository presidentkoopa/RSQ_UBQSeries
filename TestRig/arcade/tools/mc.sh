# mc.sh name secs "extra" -> builds, runs the room with the card touched, prints errors, lays frames out
cd /home/claude/RSQ_UBQSeries/ArcadeSystems && bash build.sh >/dev/null; cd /home/claude/rigdata; A=/home/claude/RSQ_UBQSeries/ArcadeSystems/RSQ_ArcadeSystems.pk3
E="1|1221|1|0|0|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|0,0,0,0,0,0,0,0"
EVERY=${EVERY:-1} RES=${RES:-700} /home/claude/work/agent_cont/shots.sh $1 $2 "+map RSQAR00 +rsqas_card $E +rsqast_picks X +rsqast_n 5 $3" $PWD/mb.pk3 $A $PWD/driver.pk3 | tail -6
grep "RSQAS\|RSQAST\|VM ex\|rror\|aved\|nknown" logs/$1.log | grep -v GL_ | cut -c1-170 | tail -${L:-10}
