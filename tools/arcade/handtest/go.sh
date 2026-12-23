#!/bin/bash
# go.sh <tag> : check that it loads, and only then the run
B=/home/claude/built; cd /home/claude/holdrun; rm -f hr.pk3; (cd d && zip -q -r ../hr.pk3 .); X=$(./chk.sh); echo "load: $X"; [ "$(echo "$X" | head -1)" = "exit 0" ] || { grep -v GL_ /home/claude/rigdata/logs/hrl.log | tail -8 | cut -c1-250; exit 1; }
RES=${RES:-300} ./run.sh $1 4 'wait 50; map RSQAR00; wait 5; qz_hz 35; qz_hmd "0 1.6 0 -35 0 0"; wait 960; qz_rstick "1 0"; wait 6; qz_rstick "0 0"; wait 330; quit' /home/claude/holdrun/vdvr.pk3 $B/RSQ_Score.pk3 $B/RSQ_VisualRewards.pk3 $B/RSQ_ArcadeSystems.pk3 /home/claude/holdrun/hr.pk3
grep -E "^HR|cript error|aborted|Attempt|tried to" /home/claude/rigdata/logs/$1.log | cut -c1-210 | head -120
cd /home/claude/holdrun; python3 -c "
from PIL import Image
import glob
F=sorted(glob.glob('fr_$1/*.png')); n=len(F); print(n)
P=F[::max(1,-(-n//40))][:40]; S=Image.new('RGB',(8*240,5*240))
for i,f in enumerate(P): S.paste(Image.open(f).resize((238,238)),((i%8)*240,(i//8)*240))
S.save('$1.png')"
