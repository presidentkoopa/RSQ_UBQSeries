# win.sh name map secs packs... : a map's crowd killed, then the room with the window turned to the rig's north camera
n=$1; m=$2; t=$3; shift 3; rm -rf /home/claude/work/wn; cp -r /home/claude/RSQ_UBQSeries/ArcadeSystems /home/claude/work/wn; cp -r /home/claude/RSQ_UBQSeries/tools /home/claude/work/wn_tools 2>/dev/null
mkdir -p /home/claude/work/wnt/tools; rm -rf /home/claude/work/wnt/*; mkdir -p /home/claude/work/wnt/tools; cp -r /home/claude/RSQ_UBQSeries/tools/arcade /home/claude/work/wnt/tools/; mv /home/claude/work/wn /home/claude/work/wnt/ArcadeSystems
cd /home/claude/work/wnt; MKNORTH=1 python3 tools/arcade/mkroom.py /home/claude/otex >/dev/null
sed -i 's/mo.A_SetAngle(270)/mo.A_SetAngle(90)/' ArcadeSystems/zscript/rsqas/fallen.zs; sed -i 's/^cd .*exit 1.*/cd "$(dirname "$0")" || exit 1/' ArcadeSystems/build.sh; bash ArcadeSystems/build.sh >/dev/null; R=/home/claude/rigdata
E="${CARD:-1|1221|3|1|0}|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|0,0,0,0,0,0,0,011"
EVERY=${EVERY:-10} RES=${RES:-1000} /home/claude/work/agent_cont/shots.sh $n $t "+set rsqas_card $E +skill 4 +map $m $X" "$@" $PWD/ArcadeSystems/RSQ_ArcadeSystems.pk3 /home/claude/work/wintest.pk3
grep "wintest\|RSQAS fallen\|third hall\|VM\|rror" $R/logs/$n.log | grep -v GL_ | cut -c1-200
