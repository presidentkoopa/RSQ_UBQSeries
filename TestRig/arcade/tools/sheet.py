import sys,glob
from PIL import Image
n=sys.argv[1]; k=int(sys.argv[2]) if len(sys.argv)>2 else 12
f=sorted(glob.glob('/home/claude/work/agent_cont/frames/%s/*.png'%n)); q=f[::max(1,len(f)//k)][:k]; s=Image.new('RGB',(6*300,300*((k+5)//6)))
for i,p in enumerate(q): s.paste(Image.open(p).resize((300,300)),(i%6*300,i//6*300))
s.save('/home/claude/look/s_%s.png'%n); print(n,len(f),max(1,len(f)//k))
