# sw.sh name secs : the stat wall turned to the rig's north camera, with a made up map's numbers. env EVERY RES SLOW
rm -rf /home/claude/work/swt; cp -r /home/claude/RSQ_UBQSeries/ArcadeSystems /home/claude/work/swt; cd /home/claude/work/swt
python3 - <<'P'
p='zscript/rsqas/statwall.zs'; s=open(p).read()
s=s.replace("		Actor l;\n","		Actor l; l = Actor.Spawn('RSQAS_CardGlyph', page.At(-160, 215, -14)); l.angle = page.facing; l.picnum = TexMan.CheckForTexture('textures/rsqas/RQAC10.png', TexMan.Type_Any); l.scale = (5, 14);\n")
s=s.replace("page.mid = (0, Y, 0); page.right = (-1, 0); page.near = (0, 1); page.facing = 90;","page.mid = (0, -2, 0); page.right = (1, 0); page.near = (0, -1); page.facing = 270;").replace("mo.A_SetAngle(270)","mo.A_SetAngle(90)")
W="MAP15|Industrial Zone|9730|141|158|SuperShotgun:52:7400,Shotgun:31:5250,Chaingun:24:4300,PlasmaRifle:15:3850,RocketLauncher:12:3480,Chainsaw:5:1040,BFG9000:2:2440|504|82,74,40,12,8,20,14,6,4,2,0,3,9,30,44,38,12,4,2,6,3,8,30,53|ChaingunGuy:1:186,Cyberdemon:13:146,ShotgunGuy:1:100,DoomImp:1:72|100,96,90,90,82,82,95,95,88,80,74,74,60,66,60,55,40,40,30,28,28,20,14,14,9,9,9,34,34,50,62,55,48,41,38,30,22,22,18,12,100,100,100,96,96,90,84,84,80,74,74,68,60,60,55,44,44,50|ZombieMan:1:32:32,ZombieMan:2:5:6,ShotgunGuy:1:21:21,ShotgunGuy:3:3:4,DoomImp:1:27:30,DoomImp:2:6:6,DoomImp:4:2:2,Demon:1:12:12,Demon:10:1:1,Cacodemon:1:7:9,Cacodemon:8:1:1,LostSoul:1:9:9,ChaingunGuy:1:4:4,HellKnight:1:3:3,HellKnight:5:1:1,BaronOfHell:1:1:1,Revenant:1:2:3,Revenant:7:1:1,Fatso:1:1:2,PainElemental:1:1:1,Arachnotron:1:0:2,Archvile:1:0:1,SpiderMastermind:1:0:1,Cyberdemon:13:1:1"
s=s.replace("cv.GetString().Split(f, \"|\");","String(\""+W+"\").Split(f, \"|\");") if False else s.replace("told = cv.GetString();","told = \""+W+"\";")
open(p,'w').write(s)
P
sed -i 's/^cd .*exit 1.*/cd "$(dirname "$0")" || exit 1/' build.sh; bash build.sh >/dev/null; R=/home/claude/rigdata; cd $R
P=x; T="${TP-$(for c in Green Blue Purple Cyan Yellow FireBlu Red White; do echo /home/claude/RSQ_UBQSeries/pk3/RSQ_BabelTiers_$c.pk3; done)}"
E="1|1221|3|1|0|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|0,0,0,0,0,0,0,011"
EVERY=${EVERY:-20} RES=${RES:-900} /home/claude/work/agent_cont/shots.sh $1 $2 "+map RSQAR00 +rsqas_card $E +rsqast_picks X +rsqast_n 5 $3" $R/mb_main.pk3 $T /home/claude/work/swt/RSQ_ArcadeSystems.pk3 $R/driver.pk3
grep "stat wall\|VM\|rror" logs/$1.log | grep -v GL_ | cut -c1-200
