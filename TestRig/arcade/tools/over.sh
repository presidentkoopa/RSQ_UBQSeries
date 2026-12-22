# over.sh name secs "extra args" : a fall on stage 3 of a route, run out to GAME OVER. env EVERY RES SLOW
R=/home/claude/rigdata; A=/home/claude/RSQ_UBQSeries/pk3/RSQ_ArcadeSystems.pk3
E="1|1221|2|1|1|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|120,9100,1,4000,0,0,0,001"
/home/claude/work/agent_cont/shots.sh $1 $2 "+rsqas_card $E +map ${MAP:-MAP27} $3" ${PK:-$R/mb_main.pk3} $A /home/claude/work/gotest.pk3
grep "RSQAS\|GOT\|VM\|rror" $R/logs/$1.log | grep -v GL_ | cut -c1-420 | tail -${L:-14}
