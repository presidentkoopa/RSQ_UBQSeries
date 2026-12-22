from kit import *
random.seed(3); W,H=384,272
def op(a): a=a if a.shape[2]==4 else np.dstack([a,np.full(a.shape[:2],255,np.uint8)]); return a.copy()
RAMP=np.array([(14,11,10),(40,30,20),(74,58,34),(112,90,52),(150,124,74),(186,160,102)],np.float32)
def room(a,k=.86,b=1.0):
    "put a picture in the room's own light: brown, a little of its own color left"
    f=a.astype(np.float32); l=(f[...,:3]@np.array((.36,.5,.14),np.float32)); m=a[...,3]>100; hi=np.percentile(l[m],98) if m.any() else 255; l=np.clip(l/max(hi,60),0,1)**.85*b; q=np.clip(l,0,1)*(len(RAMP)-1); i=np.minimum(q.astype(int),len(RAMP)-2); r=q-i; c=RAMP[i]*(1-r[...,None])+RAMP[i+1]*r[...,None]; f[...,:3]=c*k+f[...,:3]*(1-k); return np.clip(f,0,255).astype(np.uint8)
def few(a,n):
    im=Image.fromarray(a[...,:3]).quantize(n,method=0,dither=0).convert('RGB'); b=a.copy(); b[...,:3]=np.array(im); return b
M=R+'Monsters/sprites/monsters/'
def big(n): return crop(img((sorted(glob.glob(M+'*/*/'+n+'1*.png'))+sorted(glob.glob(M+'*/*/'+n+'0.png')))[0]))
def ellipse(im,x,y,w,h,a):
    m=np.zeros(im.shape[:2],np.float32); cv2.ellipse(m,(int(x),int(y)),(int(w),int(h)),0,0,360,1,-1); im[:]=(im*(1-m[...,None]*a)).astype(np.uint8)
def plate(s,lit=False,deg=0):
    "a small iron plate, the number in Doom's own hand-drawn numerals"
    gs=[patch('WINUM'+c) for c in s]; w=sum(g.shape[1]+1 for g in gs)+13; h=18; p=np.zeros((h,w,4),np.uint8); p[...,3]=255; p[...,:3]=(58,16,18) if lit else (34,14,12)
    p[:2]=p[-2:]=(150,120,66,255) if lit else (104,84,50,255); p[:,:2]=p[:,-2:]=(150,120,66,255) if lit else (104,84,50,255); p[1,1:-1,:3]=p[1:-1,1,:3]=(224,196,120) if lit else (150,124,76); p[-1,:,:3]=p[:,-1,:3]=(60,44,24)
    for y,x in ((0,0),(0,w-1),(h-1,0),(h-1,w-1)): p[y,x,3]=0
    x=7
    for g in gs:
        g=tint(g,(70,30,10),(255,232,150)) if lit else tint(g,(40,26,12),(196,170,108)); at(p[...,:3],g,x,3,1,0,0); x+=g.shape[1]+1
    return crop(turn(p,deg)) if deg else p
def ramped(a):
    "Doom's own letters, one metal from top to foot"
    h=a.shape[0]; c=np.array([(255,236,170),(240,186,92),(196,120,44),(138,74,26)],np.float32); y=np.linspace(0,3,h); r=np.stack([np.interp(y,range(4),c[:,i]) for i in range(3)],1); b=a.copy(); l=a[...,:3].astype(np.float32).mean(2); m=a[...,3]>100; l=l/np.percentile(l[m],80); b[...,:3]=np.clip(r[:,None]*np.clip((l-.30)/.55,.22,1.06)[...,None],0,255); return b
CACHE={}
def frames(n,fs): return [big(n+f) for f in fs]
SH=None
def base():
    im=np.zeros((H,W,3),np.uint8); yy,xx=np.mgrid[0:H,0:W]
    st=room(op(ot('OSTONB03')),.9,.62); put(im,tile(st,W,H,20,8),0,0)
    # the window: the map's own sky, cold
    wx,wy,ww,wh=112,44,158,96; sk=op(img(R+'Environment/textures/rsenv/sky/RSKES20.png')); s=tile(sk,ww,wh,300,18).astype(np.float32); l=s[...,:3].mean(2)/s[...,:3].mean(2).max(); cold=np.array([(8,42,50),(24,92,96),(74,158,146),(176,224,196)],np.float32); q=np.clip(l*1.15,0,1)*3; i=np.minimum(q.astype(int),2); r=(q-i)[...,None]; s[...,:3]=cold[i]*(1-r)+cold[i+1]*r; WIN.append((wx,wy,ww,wh))
    # its stone frame, lit on the inside by the sky
    fr=room(op(ot('OSTONA01')),.9,.95); 
    for (x,y,w,h) in ((wx-11,wy-11,ww+22,11),(wx-11,wy+wh,ww+22,12),(wx-11,wy,11,wh),(wx+ww,wy,11,wh)): b=tile(fr,w,h,x,y); b[...,3]=255; put(im,b,x,y)
    cv2.rectangle(im,(wx-1,wy-1),(wx+ww,wy+wh),(150,200,170),1); cv2.rectangle(im,(wx-12,wy-12),(wx+ww+11,wy+wh+12),(16,12,10),1)
    # light on the walls: from the window, falling off to the corners
    d=np.hypot((xx-191)/1.25,(yy-104)); lm=np.clip(1.25-d/210,.30,1.1); inside=(xx>=wx)&(xx<wx+ww)&(yy>=wy)&(yy<wy+wh); dark(im,np.where(inside,1,lm)); 
    # floor
    fl=room(op(ot('OSTONI03')),.9,.8); f=tile(fl,W,70,0,0); f=cv2.resize(f,(W,62),interpolation=cv2.INTER_AREA); f[...,3]=255; put(im,f,0,H-62-20); dark(im,np.where(yy>H-82,np.clip(.95-np.abs(xx-190)/330,.3,1),1)); im[H-83:H-81]=(im[H-83:H-81]*.4).astype(np.uint8)

    # the window is as deep as the wall: its top and one side in shadow, its sill in the light
    # guns on the wall, in the dark
    return im
WIN=[]; BASE=base(); wx,wy,ww,wh=WIN[0]; g=H-26
def sky(im,t):
    sk=op(img(R+'Environment/textures/rsenv/sky/RSKES%02d.png'%(20))); s=tile(sk,ww,wh,300+int(t*7),18).astype(np.float32); l=s[...,:3].mean(2)/150.; cold=np.array([(8,42,50),(24,92,96),(74,158,146),(176,224,196)],np.float32); q=np.clip(l*1.15,0,1)*3; i=np.minimum(q.astype(int),2); r=(q-i)[...,None]; s[...,:3]=cold[i]*(1-r)+cold[i+1]*r; s=few(s.astype(np.uint8),14); s[:4,:,:3]=s[:4,:,:3]*.42; s[4:6,:,:3]=s[4:6,:,:3]*.7; s[:,:3,:3]=s[:,:3,:3]*.5; put(im,s,wx,wy)
GK=dict(key=(-.3,-.8,.5),keyc=(1.6,1.4,1.2),rim=(.6,.4,-.2),rimc=(.5,1.0,1.0),amb=(.5,.48,.46))
def gp(n,w,deg,yaw=196): return few(crop(turn(crop(S.shot(S.parts(GR,*GUN[n]),width=w,yaw=yaw,pitch=-8,**GK)),deg)),28)
def two(a,k,b): 
    d=outline(room(a,k,b),(12,9,9),1); l=outline(rim(shade(a,(1.08,1.04,1.0)),(150,214,196),-1,0,.42),(9,6,8),1); return d,l
def mk(a,k=.86,b=1.): return two(few(a,28),k,b)
MAR=few(crop(S.shot(MR.sit(),height=136,yaw=-72,key=(-.2,-.6,.75),keyc=(1.2,1.12,.98),rim=(.2,-.9,-.35),rimc=(.5,1.3,1.2),amb=(.46,.44,.44),ss=4)),40)
CAST=[ # name, pictures (rest, then awake), x, foot, shadow, how brown, how light, plate (number, x, y)
 ('ssg',[mk(gp('ssg',76,2),.88,.86)],44,56,0,('52',86,64)),
 ('minigun',[mk(gp('minigun',62,-4),.88,.86)],334,60,0,('24',308,68)),
 ('lohs',[mk(x,.80,1.) for x in frames('LOHS','AEFGE')],232,wy+wh+3,2,('3',236,106)),
 ('revw',[mk(x,.88,.98) for x in frames('REVW','AEFGE')],46,g-10,40,('21',46,170)),
 ('molo',[mk(x,.84,1.) for x in frames('MOLO','AEFGE')],322,g-3,56,('32',322,206)),
 ('him',[two(MAR,.52,1.02)],188,g,48,None),
 ('ffat',[mk(x,.84,.96) for x in frames('FFAT','CGHIG')],112,g+7,42,('7',116,212)),
 ('jugg',[mk(x,.84,1.) for x in frames('JUGG','AEFGE')],250,g+6,24,('27',250,g-12)),
]
CR=outline(np.dstack([cv2.resize(room(op(ot('OCRATB01')),.88,.72),(76,58),interpolation=cv2.INTER_AREA)[...,:3],np.full((58,76),255,np.uint8)]),(12,9,9),1)
def mix(a,b,w):
    if w<=0: return a
    if w>=1: return b
    c=a.astype(np.float32)*(1-w)+b.astype(np.float32)*w; c[...,3]=a[...,3]; return c.astype(np.uint8)
def scene(w={'molo':1.},pose={},t=0):
    im=BASE.copy(); sky(im,t)
    for n,ps,x,y,sh,pt in CAST:
        if n=='him': at(im,CR,186,g-10,1,.5,1)
        d,l=ps[min(pose.get(n,0),len(ps)-1)]; k=w.get(n,0)
        if sh: ellipse(im,x,y-2,sh,5,.5)
        else: at(im,flat(d,(0,0,0)),x+3,y+4,.55,.5,1)
        at(im,mix(d,l,k),x,y,1,.5,1)
    for n,ps,x,y,sh,pt in CAST:
        if not pt: continue
        k=w.get(n,0); p=mix(plate(pt[0]),plate(pt[0],True),k); at(im,flat(p,(0,0,0)),pt[1]+2,pt[2]+2,.5,.5,.5); at(im,p,pt[1],pt[2],1,.5,.5)
    # above and below: carved stone, as wide as the picture
    for y in (0,H-20):
        b=tile(room(op(ot('OSTONE90')),.9,.92),W,20,0,y); b[...,3]=255; b=rim(b,(196,170,108),0,1,.55); b=rim(b,(20,14,10),0,-2,.75); put(im,b,0,y); im[(20 if y==0 else y-1)]=(12,9,8)
    # the map's name, Doom's own lettering, on a dark board with an iron edge
    n=patch('CWILV14'); n=ramped(n); bw,bh=n.shape[1]+34,26; b=np.zeros((bh,bw,4),np.uint8); b[...,3]=255; b[...,:3]=(50,14,16); br=ot('OIRONC93'); e=tile(shade(op(br),(1.5,1.3,1.0)),bw,bh,0,28); e[...,3]=255; e[4:-4,4:-4]=b[4:-4,4:-4]; e=rim(rim(e,(226,196,124),1,1,.6),(20,12,8),-1,-1,.8); e=outline(e,(12,8,8),1); at(im,flat(e,(0,0,0)),W/2+1,7,.5,.5,0); at(im,e,W/2-1,4,1,.5,0); at(im,flat(n,(20,6,6)),W/2,12,1,.5,0); at(im,n,W/2-1,11,1,.5,0)
    def words(s,x,y,al=0):
        gs=[]; 
        for t in s: gs.append(patch(t))
        w=sum(g_.shape[1]+1 for g_ in gs); x-=w*al
        for g_ in gs: at(im,flat(g_,(16,8,6)),x+1,y+13,1,0,1); at(im,tint(g_,(70,12,6),(190,48,28)),x,y+12,1,0,1); x+=g_.shape[1]+1+(5 if g_.shape[1]>30 else 0)
    words(['WITIME','WINUM4','WICOLON','WINUM3','WINUM8'],8,H-16); words(['WIOSTK','WINUM8','WINUM9','WIPCNT'],W-8,H-16,1)
    return im
PAL=None
def final(im,first=False):
    global PAL
    p=Image.fromarray(im)
    if PAL is None:
        al=np.concatenate([scene({n:1. for n,*_ in CAST}),scene({})]); PAL=Image.fromarray(al).quantize(160,method=0,dither=0)
    return np.array(p.quantize(palette=PAL,dither=0).convert('RGB'))
def film(out,step=2):
    import subprocess
    order=['revw','ffat','lohs','him','jugg','molo','minigun','ssg']; D=34; F=8; T=len(order)*D; p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W*4,H*4),'-r',str(35/step),'-i','-','-c:v','libx264','-crf','14','-preset','fast','-pix_fmt','yuv420p',out],stdin=subprocess.PIPE)
    for t in range(0,T,step):
        w={};pose={}
        for i,n in enumerate(order):
            u=(t-i*D)%T
            if u<D+F: w[n]=min(1,(u+1)/F)*min(1,max(0,(D+F-u)/F))
            if F<=u<D-2: pose[n]=1+min(3,int((u-F)/((D-F-2)/4)))
        q=final(scene(w,pose,t/35)); p.stdin.write(cv2.resize(q,None,fx=4,fy=4,interpolation=cv2.INTER_NEAREST).tobytes())
        if t in (24,60,92,230): fin(q,'pt%d.png'%t,2)
    p.stdin.close(); p.wait()
if __name__=='__main__':
    q=final(scene()); print(len(np.unique(q.reshape(-1,3),axis=0))); fin(q,'portrait.png',4); fin(q,'portrait_big.png',5)
    if 'film' in os.environ.get('DO',''): film('/tmp/arcade_look/portrait.mp4')
