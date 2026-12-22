# hall.sh name at secs packs... : picture of the room from a place, looking north
A=/home/claude/RSQ_UBQSeries/pk3/RSQ_ArcadeSystems.pk3; R=/home/claude/rigdata
RUN="1|1221|1|0|0|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|0,0,0,0,0,0,0,0"
n=$1; at=$2; t=$3; shift 3
RES=${RES:-900} EVERY=${EVERY:-8} /home/claude/work/agent_cont/shots.sh $n $t "+map RSQAR00 +rsqas_card $RUN +rsqast_picks X +rsqast_n 5 +rsqast_at $at $X" $R/mb_main.pk3 "$@" $A $R/driver.pk3
