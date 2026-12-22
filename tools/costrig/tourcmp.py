import re,glob,sys,colorsys
import numpy as np
from PIL import Image,ImageDraw
R='/home/claude/rig/'
def rd(p):
    b=open(p,'rb').read(); h=b.split(b'\n',3); w,hh=map(int,h[1].split()); return np.frombuffer(h[3][:w*hh*3],np.uint8).reshape(hh,w,3)
def last(n):
    fr={}
    for l in open(R+f'logs/{n}.log',encoding='latin-1'):
        m=re.search(r'SLFR (\d+) place (\d+) tic (\d+)',l)
        if m: fr[int(m[1])]=(int(m[2]),int(m[3]))
    files=sorted(glob.glob(R+f'dump_{n}/*.ppm')); off=len(files)-max(fr); out={}
    for f,(p,t) in fr.items():
        i=f+off-1
        if 0<=i<len(files): out[p]=files[i]       # the last one at each place
    return out
a,b=last(sys.argv[1]),last(sys.argv[2]); ps=sorted(set(a)&set(b)); print(len(ps))
def sat(x): x=x.astype(float); mx=x.max(2); mn=x.min(2); return ((mx-mn)[mx>25]).mean() if (mx>25).any() else 0
T=[]
for p in ps:
    x,y=rd(a[p]),rd(b[p]); T.append((p,x,y)); print(p,'color old %.1f new %.1f; light old %.1f new %.1f; pixels far apart %.1f%%'%(sat(x),sat(y),x.mean(),y.mean(),100*(np.abs(x.astype(int)-y).max(2)>40).mean()))
k=int(sys.argv[3]) if len(sys.argv)>3 else 0; sel=T[k:k+8]
W=Image.new('RGB',(4*300,4*300))
for i,(p,x,y) in enumerate(sel):
    for j,v in enumerate((x,y)):
        im=Image.fromarray(v).resize((300,300)); d=ImageDraw.Draw(im); d.text((5,5),f'{p} '+('OLD' if j==0 else 'NEW'),fill=(255,255,0)); W.paste(im,((i%2)*600+j*300,(i//2)*300))
W.save('/tmp/tour.png')
