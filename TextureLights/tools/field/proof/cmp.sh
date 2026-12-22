#!/bin/bash
# cmp.sh <name> <x> <y> <ang> <pitch> <console A> <console B> : the same view with two sets of settings, side by side
n=$1; x=$2; y=$3; a=$4; pt=$5; A=$6; B=$7
G=${GP:-new/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3}; T=${TP:-new/RSQ_TextureLights_FIELD_EXPERIMENTAL.pk3}
(./shot.sh ${n}a $x $y $a $pt "$A" $G $T >/dev/null & ./shot.sh ${n}b $x $y $a $pt "$B" $G $T > /dev/null & wait)
python3 -c "
from PIL import Image
a=Image.open('${n}a.png');b=Image.open('${n}b.png')
w=Image.new('RGB',(a.width*2+4,a.height));w.paste(a,(0,0));w.paste(b,(a.width+4,0));w.save('$n.png')"
grep -ai "script error\|compile error\|VM abort\|compilation failed" /home/claude/rigdata/logs/${n}a.log | head -3
