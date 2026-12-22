import sys,glob
from PIL import Image,ImageDraw
n,a,b,k,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]; w=int(sys.argv[6]) if len(sys.argv)>6 else 300; c=int(sys.argv[7]) if len(sys.argv)>7 else 6
f=sorted(glob.glob('/home/claude/work/agent_cont/frames/%s/*.png'%n),key=lambda p:int(__import__('re').findall(r'\d+',p)[-1])); L=list(range(a,min(b,len(f)),k)); print(len(f))
s=Image.new('RGB',(c*w,-(-len(L)//c)*w))
for j,i in enumerate(L):
    im=Image.open(f[i]).convert('RGB').resize((w,w)); ImageDraw.Draw(im).text((4,w-14),str(i),fill=(255,255,0)); s.paste(im,((j%c)*w,(j//c)*w))
s.save(out,quality=90)
