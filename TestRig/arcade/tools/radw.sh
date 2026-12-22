# radw.sh name secs extra : the real build, the radio on its own wall
P=/home/claude/work/mp; E="1|1221|1|0|0|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|0,0,0,0,0,0,0,0"
S="+set rsqas_card $E +map RSQAR05"; [ -n "$3" ] && S="$3"
EVERY=20 RES=500 /home/claude/work/shots2.sh $1 $2 "+snd_musicvolume 0.5 $S" /home/claude/rigdata/mb_main.pk3 /home/claude/rigdata/gitd_main.pk3 $P/SynthDoom.wad $P/Yamaha_Overdrive_v1.0.pk3 $P/Soundscapes-of-Cosmic-Horror.pk3 /home/claude/RSQ_UBQSeries/ArcadeSystems/RSQ_ArcadeSystems.pk3 /home/claude/work/rl.pk3
grep "RSQAS radio\|near the radio\|radnear\|VM ab\|rror" /home/claude/rigdata/logs/$1.log | grep -v "GL_" | cut -c1-170
