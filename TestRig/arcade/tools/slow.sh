# slow.sh name y : quarter-speed copy of the pack, the fanfare filmed from (64,y)
cd /home/claude/RSQ_UBQSeries/ArcadeSystems && bash build.sh >/dev/null; rm -rf /home/claude/work/slow; mkdir /home/claude/work/slow; cp -r . /home/claude/work/slow/; cd /home/claude/work/slow; python3 -I - <<'P'
p='/home/claude/work/slow/zscript/rsqas/memcard.zs'; s=open(p).read()
s=s.replace("		if (multiplayer) return;\n","		if (multiplayer || level.maptime % 4) return;\n",1).replace("int t = level.maptime, s = t - t0;","int t = level.maptime / 4, s = t - t0;").replace("t0 = level.maptime;","t0 = level.maptime / 4;").replace("blow = level.maptime;","blow = level.maptime / 4;").replace("hurtAt = level.maptime;","hurtAt = level.maptime / 4;").replace("level.maptime - hurtAt","level.maptime / 4 - hurtAt")
open(p,'w').write(s)
P
bash build.sh >/dev/null; cd /home/claude/rigdata; E="1|1221|1|0|0|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|0,0,0,0,0,0,0,0"
EVERY=1 RES=720 /home/claude/work/agent_cont/shots.sh $1 ${SEC:-45} "+map RSQAR00 +rsqas_card $E +rsqast_picks X +rsqast_n 5 +rsqast_at 64,$2,90 +rsqast_card ${AT:-320} $3" $PWD/mb.pk3 /home/claude/work/slow/RSQ_ArcadeSystems.pk3 $PWD/driver.pk3 2>&1 | tail -5; grep "Game saved\|VM ex\|rror" logs/$1.log | grep -v GL_
