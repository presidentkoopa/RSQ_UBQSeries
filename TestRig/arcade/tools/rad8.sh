# rad.sh name secs extra : the radio turned to the rig's camera, with four music packs
rm -rf /home/claude/work/rb; cp -r /home/claude/RSQ_UBQSeries/ArcadeSystems /home/claude/work/rb; cd /home/claude/work/rb
sed -i 's/const X = 444.0; const Y = -16.0; const FOOT = 14.0;/const X = 0.0; const Y = -64.0; const FOOT = 58.0;/; s/face = (-1, 0);/face = (0, -1);/; s/else { Feel(0, mo.AttackPos/else if (level.time < 0) { Feel(0, mo.AttackPos/' zscript/rsqas/radio.zs; sed -i 's/^cd .*exit 1.*/cd "$(dirname "$0")" || exit 1/' build.sh; bash build.sh >/dev/null
sed 's/-nosound/-nosfx/' /home/claude/work/agent_cont/shots.sh > /home/claude/work/shots2.sh; chmod +x /home/claude/work/shots2.sh
E="1|1221|1|0|${ST:-0}|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|0,0,0,0,0,0,0,0"
P=/home/claude/work/mp; EVERY=${EVERY:-6} RES=${RES:-900} /home/claude/work/shots2.sh $1 $2 "+set rsqas_card $E +snd_musicvolume 0.5 +map RSQAR05 $3" $P/SynthDoom.wad $P/Yamaha_Overdrive_v1.0.pk3 $P/Soundscapes-of-Cosmic-Horror.pk3 $P/Doom_Metal.pk3 $P/Quake2-OST.pk3 $P/Duke_Synth_v2.pk3 $P/Plutonia_MIDI_Pack_2.pk3 $4 /home/claude/work/rb/RSQ_ArcadeSystems.pk3 /home/claude/work/rk.pk3
grep "radio\|radtest\|VM\|cript err" -A1 /home/claude/rigdata/logs/$1.log | grep -v "GL_\|^--" | cut -c1-170
