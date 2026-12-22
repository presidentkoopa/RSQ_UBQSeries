# kit.py: the picture kit of the arcade look (design/ARCADE_LOOK.md): scale, turn, tint, rim light, outline, shadow, glow, cut metal letters. Run from here; OTEX 1.1 at /home/claude/otex.
import sys,glob,os,random,math,io
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
sys.path[:0]=[HERE,HERE+'../']; from wadart import *
import modelshot as S, marines as MR
OT='/home/claude/otex/Textures/'
GR='GNRC_Reloaded'; GUN={'saw':('RSQGW_ModChainsaw','SAWG','A'),'pistol':('RSQGW_Beretta','PIST','E'),'rifle':('RSQGW_ARifle','RG0U','A'),'shotgun':('RSQGW_Riotgun','SHTN','A'),'ssg':('RSQGW_DoubleSG','SHT2','A'),'minigun':('RSQGW_Minigun','CHAE','A'),'rocket':('RSQGW_Rlauncher','MISG','A'),'plasma':('RSQGW_PlasRifle','PRSG','G'),'bfg':('RSQGW_BFG9K','BFGN','A')}
def img(p):
    a=np.array(Image.open(p).convert('RGBA')); return a
def ot(n): return img(glob.glob(OT+n+'.*')[0])
def crop(a):
    ys,xs=np.nonzero(a[...,3]>8); return a[ys.min():ys.max()+1,xs.min():xs.max()+1]
def scale(a,k): return cv2.resize(a,None,fx=k,fy=k,interpolation=cv2.INTER_NEAREST)
def turn(a,deg):
    h,w=a.shape[:2]; M=cv2.getRotationMatrix2D((w/2,h/2),deg,1); c,s=abs(M[0,0]),abs(M[0,1]); W2,H2=int(h*s+w*c)+2,int(h*c+w*s)+2; M[0,2]+=W2/2-w/2; M[1,2]+=H2/2-h/2
    return cv2.warpAffine(a,M,(W2,H2),flags=cv2.INTER_NEAREST)
def shade(a,m,add=(0,0,0)):
    b=a.astype(np.float32); b[...,:3]=np.clip(b[...,:3]*np.array(m,np.float32)+np.array(add,np.float32),0,255); return b.astype(np.uint8)
def flat(a,col,al=1): 
    b=a.copy(); b[...,:3]=col; b[...,3]=(b[...,3]*al).astype(np.uint8); return b
def outline(a,col=(0,0,0),n=1):
    p=n+1; b=cv2.copyMakeBorder(a,p,p,p,p,cv2.BORDER_CONSTANT,value=(0,0,0,0)); m=(b[...,3]>100).astype(np.uint8); d=cv2.dilate(m,np.ones((2*n+1,2*n+1),np.uint8)); r=(d>0)&(m==0); b[r]=(*col,255); return b
def rim(a,col,dx=1,dy=1,al=.8):
    "a lit edge on the side the light comes from"
    m=(a[...,3]>100).astype(np.uint8); s=np.zeros_like(m); H,W=m.shape; s[max(0,dy):H+min(0,dy),max(0,dx):W+min(0,dx)]=m[max(0,-dy):H-max(0,dy),max(0,-dx):W-max(0,dx)]
    e=(m==1)&(s==0); b=a.copy(); b[e,:3]=(b[e,:3]*(1-al)+np.array(col)*al).astype(np.uint8); return b
def at(im,s,x,y,a=1.0,ax=.5,ay=1.0,flip=False):
    "ax,ay: which point of the picture is put at x,y"
    if s is None: return
    if flip: s=s[:,::-1]
    put(im,s,x-s.shape[1]*ax,y-s.shape[0]*ay,1.0,a)
def glow(im,s,x,y,a=1.0,ax=.5,ay=.5):
    x=int(round(x-s.shape[1]*ax)); y=int(round(y-s.shape[0]*ay)); x0,y0=max(0,x),max(0,y); x1,y1=min(im.shape[1],x+s.shape[1]),min(im.shape[0],y+s.shape[0])
    if x1<=x0 or y1<=y0: return
    t=s[y0-y:y1-y,x0-x:x1-x]; b=im[y0:y1,x0:x1]; b[:]=np.clip(b+t[...,:3].astype(np.float32)*(t[...,3:]/255.)*a,0,255).astype(np.uint8)
def halo(im,x,y,r,col,a):
    yy,xx=np.mgrid[0:im.shape[0],0:im.shape[1]]; d=np.clip(1-np.hypot(xx-x,(yy-y))/r,0,1)**2*a; im[:]=np.clip(im+d[...,None]*np.array(col),0,255).astype(np.uint8)
def dark(im,mask): im[:]=(im*mask[...,None]).clip(0,255).astype(np.uint8)
def tile(a,w,h,ox=0,oy=0):
    y=(np.arange(h)+oy)%a.shape[0]; x=(np.arange(w)+ox)%a.shape[1]; return a[y][:,x].copy()
# ---- letters: G gold, S stone (52 wide), J the rough metal (32 or 64), N the small numbers
def gl(f,ch):
    if f=='G': p=R+'Miniboss/graphics/MBFG%03d.png'%ord(ch)
    elif f=='S': p=R+'Miniboss/graphics/MBFS%03d.png'%ord(ch)
    elif f=='J': p=glob.glob(R+'VisualRewards/pk3/graphics/rsqthpdn/RQNJ0%02X.png'%ord(ch))[0]
    elif f=='K': p=glob.glob(R+'VisualRewards/pk3/graphics/rsqthpdn/RQNJ1%02X.png'%ord(ch))[0]
    return img(p)
def word(s,f,k=1.0,gap=0,sp=16):
    out=[]; 
    for ch in s:
        if ch==' ': out.append(None); continue
        out.append(crop(gl(f,ch)))
    H=max(g.shape[0] for g in out if g is not None); W=sum((g.shape[1]+gap) if g is not None else sp for g in out); a=np.zeros((H,W,4),np.uint8); x=0
    for ch,g in zip(s,out):
        if g is None: x+=sp; continue
        y=H-g.shape[0] if ch not in "'-" else 0
        a[y:y+g.shape[0],x:x+g.shape[1]]=g; x+=g.shape[1]+gap
    return scale(a,k) if k!=1 else a
def tint(a,dark_,lit):
    "recolor by brightness: two colors"
    l=a[...,:3].astype(np.float32).mean(2)/255; hi=np.percentile(l[a[...,3]>100],96); l=np.clip(l/hi,0,1)[...,None]; b=a.copy(); b[...,:3]=np.clip(np.array(dark_)*(1-l)+np.array(lit)*l,0,255); return b
def drop(im,s,x,y,ax=.5,ay=1.,d=(3,3),al=.6): at(im,flat(s,(0,0,0)),x+d[0],y+d[1],al,ax,ay); at(im,s,x,y,1,ax,ay)
def fin(im,p,k=3):
    os.makedirs('/tmp/arcade_look',exist_ok=True); p='/tmp/arcade_look/'+p; Image.fromarray(cv2.resize(im,None,fx=k,fy=k,interpolation=cv2.INTER_NEAREST)).save(p)
def cut(a):
    "take a letter picture out of its dark tile"
    l=a[...,:3].astype(np.float32).max(2); th=l[a[...,3]>100].max()*.36; m=((l>th)&(a[...,3]>100)).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(m,connectivity=8)
    for i in range(1,n):
        if st[i,4]<6: m[lab==i]=0
    b=a.copy(); b[...,3]=m*255; return b
def solid(s,f,k=1.0,gap=3,sp=16,ramp=None,side=(70,16,4),deep=4,line=2,edge=(12,2,4),lit=(255,250,220)):
    "letters cut out of metal: the picture's own face, a lit top edge, a side that goes down and right, a dark line round it all"
    gs=[None if ch==' ' else cut(gl(f,ch)) for ch in s]; gs=[g if g is None else g[:,np.nonzero(g[...,3])[1].min():np.nonzero(g[...,3])[1].max()+1] for g in gs]
    H=max(g.shape[0] for g in gs if g is not None); W=sum(sp if g is None else g.shape[1]+gap for g in gs); a=np.zeros((H,W,4),np.uint8); x=0
    for g in gs:
        if g is None: x+=sp; continue
        a[:g.shape[0],x:x+g.shape[1]]=g; x+=g.shape[1]+gap
    a=crop(a)
    if k<1:
        f=a.astype(np.float32); f[...,:3]*=f[...,3:]/255; f=cv2.resize(f,(int(a.shape[1]*k),int(a.shape[0]*k)),interpolation=cv2.INTER_AREA); f[...,:3]*=255/np.maximum(f[...,3:],1); f[...,3]=np.where(f[...,3]>118,255,0); a=np.clip(f,0,255).astype(np.uint8)
    else: a=cv2.resize(a,(int(a.shape[1]*k),int(a.shape[0]*k)),interpolation=cv2.INTER_NEAREST)
    if ramp:
        h=a.shape[0]; l=a[...,:3].astype(np.float32).mean(2); l/=np.percentile(l[a[...,3]>100],70); y=np.linspace(0,len(ramp)-1,h); rc=np.stack([np.interp(y,range(len(ramp)),[c[i] for c in ramp]) for i in range(3)],1); a[...,:3]=np.clip(rc[:,None]*np.clip(l,.72,1.15)[...,None],0,255)
    a=rim(a,lit,1,1,.75); H,W=a.shape[:2]; p=deep+line+1; o=np.zeros((H+2*p,W+2*p,4),np.uint8); m=(a[...,3]>100)
    for d in range(deep,0,-1):
        r=o[p+d:p+d+H,p+d:p+d+W]; q=1-.55*d/deep; r[m]=(int(side[0]*(1+q)),int(side[1]*(1+q)),int(side[2]*(1+q)),255)
    r=o[p:p+H,p:p+W]; r[m]=a[m]; return outline(crop(o),edge,line)
GOLD=((255,252,190),(255,226,90),(255,176,30),(226,104,10)); STEEL=((255,255,255),(216,226,244),(140,152,184),(210,214,226)); BLOOD=((255,190,150),(255,80,50),(200,20,16),(130,4,8)); FIREY=((255,240,120),(255,150,30),(230,50,10),(150,10,10))
