# PARKED (owner 2026-12-23 09:14), a film only, not in the game: python3 rollfilm.py out.mp4
# the staff roll as staffroll.zs / rollmenu.zs lay it out, with the monsters alive: tools/arcade/cutup's rig for the Cyberdemon, title_marine.py's soft mesh for the rest
import sys,os,struct,math,subprocess,numpy as np,cv2
R=os.path.abspath(os.path.dirname(__file__)+'/../../..')+'/'; sys.path.insert(0,R+'tools/arcade/cutup')
from cyberdemon import *
G=R+'ArcadeSystems/graphics/rsqas/'; K=1.2; PW,PH=int(800*K),int(900*K); U=PW/264.; V=U*1.2; HEAD=150*K; FPS=35
HALF,PITCH,BH,BW,SPEED,MARCH,HAUL,STEP=132.,26.,23.,129.,.33,2.,40,12
mon={};cred=[]
for l in open(R+'ArcadeSystems/STAFFROLL.txt',encoding='utf8'):
    if not l.strip() or l.startswith('//'): continue
    f=[x.strip() for x in l.split('|')]
    if f[0]=='monster': mon[f[1]]=f[2:]
    else: cred.append((f[0],f[1],f[2],f[3].lower()))
cache={}
def pic(p):
    if p not in cache:
        try: r=open(p,'rb').read(); im=rgba(p); i=r.find(b'grAb'); o=struct.unpack('>ii',r[i+4:i+12]) if i>0 else (im.shape[1]//2,im.shape[0]); cache[p]=(im,o)
        except FileNotFoundError: cache[p]=None
    return cache[p]
def over(im,a,x,y):
    h,w=a.shape[:2]; x0,y0,x1,y1=max(0,x),max(0,y),min(PW,x+w),min(PH,y+h)
    if x1<=x0 or y1<=y0: return
    b=a[y0-y:y1-y,x0-x:x1-x].astype(np.float32); m=b[...,3:]/255; im[y0:y1,x0:x1]=im[y0:y1,x0:x1]*(1-m)+b[...,:3]*m
def fit(a,w,h):
    a=a.astype(np.float32); a[...,:3]*=a[...,3:]/255; w,h=max(1,int(round(w))),max(1,int(round(h)))
    b=cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA if w<a.shape[1] else cv2.INTER_LINEAR); b[...,:3]*=255/np.maximum(b[...,3:],1); return np.clip(b,0,255).astype(np.uint8)
def st(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
PAD=8;Q=4
def alive(a,t,air,k):
    "one still sprite, bent as the title's marine is: every pixel its own"
    H_,W_=a.shape[:2]; h,w=(H_+2*PAD)*Q,(W_+2*PAD)*Q; y,x=np.mgrid[0:h,0:w].astype(np.float32); x=(x+.5)/Q-PAD; y=(y+.5)/Q-PAD; u=y/H_; c=W_/2
    b=math.sin(TAU*t/2.0+k); s=math.sin(TAU*t/3.6+k*1.7); l=math.sin(TAU*t/3.6+k*1.7-1.0)
    if air: dx=(x-c)*.05*b+.05*W_*s*(1-u); dy=(y-H_/2)*-.05*b
    else:
        rise=1-st(.38,.88,u); chest=np.exp(-((u-.36)/.16)**2); head=1-st(.12,.30,u)
        dy=-.040*H_*(.5+.5*b)*rise+.014*H_*l*head; dx=.050*H_*s*(1-st(.15,.95,u))+(x-c)*.075*b*chest+.03*H_*l*head
    return cv2.remap(a,(x-dx-.5).astype(np.float32),(y-dy-.5).astype(np.float32),cv2.INTER_NEAREST,borderMode=cv2.BORDER_CONSTANT,borderValue=(0,0,0,0))
rig=Rig(); from film import SMOKE,FLASH
def X(x): return PW*.5+x*U
def draw(im,a,ox,oy,x,z,s,flip=False,q=1):
    "a: the picture, q dots of it to a sprite pixel; ox oy: its foot in sprite pixels"
    if flip: a=a[:,::-1]; ox=a.shape[1]/q-ox
    over(im,fit(a,a.shape[1]/q*s*U,a.shape[0]/q*s*V),int(round(X(x)-ox*s*U)),int(round(PH-z*V-oy*s*V)))
def words(im,s,color,x,z,adv,n):
    k=adv/16
    for i,ch in enumerate(s.upper()):
        if i>=n: break
        if ch==' ': continue
        p=(pic(G+'roll/word_%s/%03d.png'%(color,ord(ch))) if color else None) or pic(G+'RQCW%03d.png'%ord(ch))
        if p: a=p[0]; over(im,fit(a,a.shape[1]*k*U,a.shape[0]*k*U),int(X(x+i*adv)),int(PH-z*V))
def wrap(s,n):
    w=s.split(); best=None
    import itertools
    for cut in itertools.combinations(range(1,len(w)),min(n,len(w))-1):
        L=[' '.join(w[a:b]) for a,b in zip((0,)+cut,cut+(len(w),))]; m=max(map(len,L))
        if best is None or m<best[0]: best=(m,L)
    return best
rows=[]
for n,(what,who,m,c) in enumerate(cred[:16]):
    r=n%2; left=HALF-BW if r else -HALF; b=dict(n=n,row=n//2,right=r,left=left,home=left+14,what=what,color=c,m=mon[m],kind=m,dir=G+'roll/%s_%s/'%(mon[m][0].lower(),c),age=0,dead=0,turned=0,start=HALF+16 if r else -HALF-16)
    room=BW-33; b['wa']=min(4.5,room/max(1,len(what))); b['adv']=0
    for l in (1,2,3):
        mx,L=wrap(who,l); a=min({1:8.4,2:5.8,3:4.6}[l],room/mx)
        if a>b['adv']+.01: b['adv'],b['L']=a,L
    f=pic(b['dir']+'fa.png')[0]; b['s']=min(20.5/f.shape[0],27./f.shape[1]); b['x']=b['start']; b['air']=mon[m][4]=='air'; b['spr']=None
    rows.append(b)
def tick(b,t,z):
    if z>1: b['age']+=1
    if b['x']!=b['home']:
        if b['age']>0:
            go=b['home']-b['x']; b['x']=b['home'] if abs(go)<=MARCH else b['x']+math.copysign(MARCH,go)
            if b['x']==b['home']: b['turned']=t
    elif not b['dead'] and z>206-80+(b['n']*7)%12: b['dead']=t
def monster(im,b,t,z):
    walk,hurt,die=b['m'][1],b['m'][2],b['m'][3]; P=lambda k,f: pic(b['dir']+k+f.lower()+'.png'); lift=2.5 if b['air'] else 0
    if b['dead']:
        d=t-b['dead']-6; a,o=P('d',hurt) if d<0 else P('d',die[min(d//4,len(die)-1)]); lift=max(0,lift-.35*max(0,d)); draw(im,a,*o,b['x'],z+lift,b['s']); return
    if b['x']!=b['home']: a,o=P('s',walk[(t//3)%len(walk)]); draw(im,a,*o,b['x'],z+lift,b['s'],b['home']>b['x']); return
    u=t-b['turned']
    if u<7: a,o=P('t',walk[0]); draw(im,a,*o,b['x'],z+lift,b['s'],not b['right']); return
    a,o=P('f',walk[0]); s=(u-7)/FPS
    if b['kind']=='cyber':
        at=2.2 if b['n']==0 else 1.2; q=idle(s); v=s-at; q=blend(q,roar(v),sm(0,.3,v)*(1-sm(3.0,3.4,v))) if 0<v<3.4 else q
        m=rig.frame(q,3); c=paint(m,a).astype(np.float32); c[...,:3]*=rig.shade[...,None]; draw(im,c,PADX+o[0],PADT+o[1],b['x'],z,b['s'],q=3)
        for w in SHOTS:
            d=v-w
            if 0<=d<.13:
                g=rig.pose['gun']['tip']; e=rig.pose['gun']['mid']; dv=np.array(g)-np.array(e); g=np.array(g)+dv/np.linalg.norm(dv)*6; f=FLASH[min(len(FLASH)-1,int(d*35))]; k=.62-d
                over(im,fit(f,f.shape[1]*k,f.shape[0]*k),int(X(b['x']+(g[0]-o[0])*b['s'])-f.shape[1]*k/2),int(PH-(z+(o[1]-g[1])*b['s'])*V-f.shape[0]*k/2))
        return
    if b['air']: lift+=1.2*math.sin(math.radians((t+b['n']*37)*6))
    draw(im,alive(a,s,b['air'],b['n']),PAD+o[0],PAD+o[1],b['x'],z+lift,b['s'],q=Q)
T=int(FPS*17); out=sys.argv[1]; p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(PW,PH),'-r','35','-i','-','-c:v','libx264','-crf','19','-preset','veryfast','-pix_fmt','yuv420p',out],stdin=subprocess.PIPE)
scroll=0.
band={}
for t in range(T):
    if t>=10: scroll+=SPEED
    im=np.zeros((PH,PW,3),np.float32)
    for b in rows:
        z=scroll-b['row']*PITCH-BH
        if z<-BH-1 or z>212: continue
        tick(b,t,z)
        if b['color'] not in band: band[b['color']]=fit(pic(G+'roll/band_%s.png'%b['color'])[0],BW*U,BH*V)
        over(im,band[b['color']],int(X(b['left'])),int(PH-(z+BH)*V)); come=HAUL if b['right'] else STEP; wx=b['left']+30
        words(im,b['what'],b['color'],wx,z+BH-2.6,b['wa'],b['age']-come)
        tall=b['adv']/1.2; gap=.7 if len(b['L'])>2 else 1.2; wz=8.6+(tall*len(b['L'])+gap*(len(b['L'])-1))*.5
        for i,l in enumerate(b['L']): words(im,l,'',wx+(b['x']-b['home'] if b['right'] else 0),z+wz-i*(tall+gap),b['adv'],999 if b['right'] else b['age']-come-8-i*10)
    for b in rows:
        z=scroll-b['row']*PITCH-BH
        if b['age'] and z<212: monster(im,b,t,z)
    im[:int(HEAD)]=0
    for i in range(16): y=int(HEAD+i*4*K); im[y:int(HEAD+(i+1)*4*K)]*=(i+1)/17
    k=.66*U
    for i in range(10):
        if i!=5: a=pic(G+'roll/title_%02d.png'%i)[0]; over(im,fit(a,40*k,40*k),int(PW*.5+(-160+i*32-4)*k),int(28*K+12*k))
    f=np.clip(im,0,255).astype(np.uint8); p.stdin.write(f.tobytes())
p.stdin.close(); p.wait()
