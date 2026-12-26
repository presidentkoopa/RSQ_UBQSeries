# python patch.py fit.pkl ../../../WADs/*.wad   then   python show.py walk   or   python show.py pic MAP02 MAP12 MAP08
import sys,os,pickle; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import numpy as np
from patch import *
from PIL import Image, ImageDraw, ImageFont
al=pickle.load(open(os.path.join(HERE,'fit.pkl'),'rb'))
def fine(p,name,z,n=16):
    for nm,m in maps(p):
        if nm==name:
            A,B,R,Lf,se,t=load(m); 
            return A,B,R,Lf,se,t
def sampled(A,B,R,Lf,se,ax,ay,step,nx,ny):
    sec=rows(A,B,R,Lf,ay+(np.arange(ny)+.5)*step+.21,ax+(np.arange(nx)+.5)*step+.23)
    f=np.where(sec>=0,se['f'][np.maximum(sec,0)].astype(int),9999)
    return np.where((sec>=0)&(se['c'][np.maximum(sec,0)]-f<56),9999,f)
def origin(z,D):
    # find the same grid offset again
    A,B,R,Lf,se,t=D; best=None
    for ox in range(0,64,16):
        for oy in range(0,64,16):
            ax,ay=z['x']-W*T/2+ox,z['y']-H*T/2+oy
            f=sampled(A,B,R,Lf,se,ax,ay,16,W*4,H*4).reshape(H,4,W,4).transpose(0,2,1,3).reshape(H,W,16)
            s=np.mean([[np.unique(f[r,c],return_counts=True)[1].max()/16 for c in range(W)] for r in range(H)])
            if best is None or s>best[0]: best=(s,ax,ay)
    return best[1:]
BASE=os.path.join(HERE,'..','..','..','WADs','')
if sys.argv[1]=='walk':
    # of the ways a monster can walk between middles of neighbouring blocks in the real place, how many stay; and how many new ones appear
    for w,rs in al.items():
        keep=[];new=[]
        mp=dict((n,m) for n,m in maps(BASE+w) if m)
        for z in rs:
            D=load(mp[z['map']]); ax,ay=origin(z,D); f=sampled(*D[:5],ax,ay,8,W*8,H*8)
            M=z['mode']
            def real(r,c,dr,dc):
                a=[f[min(H*8-1,r*8+4+dr*k),min(W*8-1,c*8+4+dc*k)] for k in range(9)]
                return max(a)<9999 and all(abs(a[i+1]-a[i])<=24 for i in range(8))
            k=t0=n=t1=0
            for r in range(H):
                for c in range(W):
                    for dr,dc in((0,1),(1,0)):
                        if r+dr>=H or c+dc>=W: continue
                        b=M[r,c]<9999 and M[r+dr,c+dc]<9999 and abs(M[r,c]-M[r+dr,c+dc])<=24
                        q=real(r,c,dr,dc)
                        if q: t0+=1; k+=b
                        else: t1+=1; n+=b
            keep.append(k/max(t0,1)); new.append(n/max(t1,1))
        print(f"{w}: walkways kept {np.median(keep)*100:.0f}% (worst map {min(keep)*100:.0f}%), blocked ways that open by mistake {np.median(new)*100:.0f}%")
else:
    pick=[('MapsOfChaos_OVERKILL.wad',m) for m in sys.argv[2:]]
    C=6*4; pw,ph=W*C,H*C; im=Image.new('RGB',(pw*2+60,(ph+58)*len(pick)+10),(18,18,22)); d=ImageDraw.Draw(im)
    F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',18)
    for i,(w,name) in enumerate(pick):
        z=[q for q in al[w] if q['map']==name][0]; D=[load(m) for n,m in maps(BASE+w) if n==name][0]
        ax,ay=origin(z,D); f=sampled(*D[:5],ax,ay,64/C,pw,ph); M=np.repeat(np.repeat(z['mode'],C,0),C,1)
        fl=np.concatenate([f[f<9999],M[M<9999]]); lo,hi=np.percentile(fl,2),np.percentile(fl,98)
        def paint(q,grid):
            v=np.clip((q-lo)/max(hi-lo,1),0,1)[...,None]
            rgb=(np.array([40,52,92])*(1-v)+np.array([255,196,92])*v); rgb[q==9999]=(6,6,8)
            if grid: rgb[::C]*=.72; rgb[:,::C]*=.72
            return Image.fromarray(rgb[::-1].astype('uint8'))
        y=(ph+58)*i+46
        im.paste(paint(f,0),(20,y)); im.paste(paint(M.astype(float),1),(pw+40,y))
        t=D[5]; mo=t[np.isin(t['ty'],list(MON))&((t['f']&4)!=0)&((t['f']&16)==0)]
        for x0 in(20,pw+40):
            for x,yy in zip(mo['x'],mo['y']):
                px,py=(x-ax)*C/64,ph-(yy-ay)*C/64
                if 0<px<pw and 0<py<ph: d.ellipse((x0+px-4,y+py-4,x0+px+4,y+py+4),fill=(230,60,60))
        d.text((20,y-28),f"{name}: the real place",font=F,fill=(235,235,235)); d.text((pw+40,y-28),"the same place on your floor",font=F,fill=(235,235,235))
    im.save(os.path.join(HERE,'floors.png'))
