# swapb.sh <in order> <out order> <build folder>: the packs of that folder in their places
cd /home/claude/rig; python3 - $1 $2 $3 <<'F'
import os,sys
i,o,b=sys.argv[1:]
open(o,'w').write(''.join((os.path.join(b,os.path.basename(l.strip())) if os.path.exists(os.path.join(b,os.path.basename(l.strip()))) else l.strip())+'\n' for l in open(i) if l.strip()))
F
