# film.py: the film of the cut-up Cyberdemon, design/arcade_systems/cutup_2026-12-22/cyberdemon.mp4. Every picture in it is from this repo.
#   python3 film.py test            four moments, film_test.png
#   python3 film.py 0 675 out.mp4   the film (needs ffmpeg); give two halves to two runs and join them to go faster
from cyberdemon import *
import subprocess,glob
FPS=35; VW,VH=1280,720; S=5; RQ=REPO
def show(t):   # idle, stomp, roar and two shots
    if t<4.6: return idle(t)
    if t<4.9: return blend(idle(t),stomp(t-4.6),sm(4.6,4.9,t))
    if t<7.6: return stomp(t-4.6)
    if t<7.95: return blend(stomp(t-4.6),idle(0),sm(7.6,7.95,t))
    return roar(t-7.95) if t<11.25 else idle(t-11.25)
def seq(d,k):
    o=[]
    for p in sorted(glob.glob(RQ+d+'/**/'+k+'*.png',recursive=True)):
        try: o.append(rgba(p))
        except Exception: pass
    return o
SMOKE=seq('Monsters/sprites/combatfx','RSK6'); FLASH=seq('Monsters/sprites/combatfx','RSU1')+seq('Monsters/sprites/combatfx','RSE5')
sky=rgba(RQ+'Environment/textures/rsenv/sky/RSKES20.png')[...,:3]; flat=cv2.imread(RQ+'ArcadeSystems/flats/otex/0HEXAA01.png')[...,::-1]
def floor(px,horizon,dark):
    h=VH//px-horizon; w=VW//px; y=np.arange(h)[:,None]+.5; z=46./(y+3); X=((np.arange(w)[None]-w/2)*z*.55)+512; Z=z*52
    f=flat[(Z.astype(int)%flat.shape[0]).repeat(w,1),X.astype(int)%flat.shape[1]].astype(np.float32); d=np.clip(.35+.8*np.arange(h)[:,None]/h,0,1)*np.clip(1.15-np.abs(np.arange(w)[None]-w/2)/(w*.62),.2,1); return f*(d*dark)[...,None]
def backdrop(t,px,horizon):
    w=VW//px; im=np.zeros((VH//px+1,w,3),np.float32); x=(np.arange(w)+int(300+t*7))%1024; top=128-horizon
    s=sky[max(0,top):128][:,x].astype(np.float32); im[horizon-s.shape[0]:horizon]=s*1.5; f=floor(px,horizon,1.45); im[horizon:horizon+f.shape[0]]=f; return np.clip(im,0,255)
def up(a,px): return cv2.resize(a,None,fx=px,fy=px,interpolation=cv2.INTER_NEAREST)[:VH,:VW]
def ell(im,x,y,w,h,a):
    m=np.zeros(im.shape[:2],np.float32); cv2.ellipse(m,(int(x),int(y)),(int(w),int(h)),0,0,360,1,-1); im*=(1-m*a)[...,None]
def put(im,a,x,y,k,alpha=1.,mul=(1,1,1),foot=False):
    b=cv2.resize(a,None,fx=k,fy=k,interpolation=cv2.INTER_NEAREST); x=int(x-b.shape[1]/2); y=int(y-b.shape[0]*(1 if foot else .5)); x0,y0=max(0,x),max(0,y); x1,y1=min(VW,x+b.shape[1]),min(VH,y+b.shape[0])
    if x1<=x0 or y1<=y0: return
    b=b[y0-y:y1-y,x0-x:x1-x]; m=b[...,3:]/255.*alpha; im[y0:y1,x0:x1]=im[y0:y1,x0:x1]*(1-m)+np.clip(b[...,:3]*np.array(mul),0,255)*m
def lit(m,shade,sprite,flash=0.):
    c=paint(m,sprite).astype(np.float32); a=c[...,3]>0; c[...,:3]*=(shade*(1.04-.22*np.linspace(0,1,m.shape[0])[:,None]))[...,None]
    e=a&~np.roll(np.roll(a,S//2,0),-S//2,1)      # storm light on the edge facing the sky
    c[e,:3]=np.clip(c[e,:3]*1.15+np.array([26,34,38]),0,255)
    if flash: c[...,:3]=np.clip(c[...,:3]*(1+.5*flash)+np.array([40,22,6])*flash,0,255)
    return c,a
rig=Rig(); GX,GY=VW//2,VH-62; ox,oy=GX-int((PADX+40)*S),GY-int((PADT+106)*S)
def glow(im,a,x,y,k):
    b=cv2.resize(a,None,fx=k,fy=k,interpolation=cv2.INTER_NEAREST).astype(np.float32); x=int(x-b.shape[1]/2); y=int(y-b.shape[0]/2); x0,y0,x1,y1=max(0,x),max(0,y),min(VW,x+b.shape[1]),min(VH,y+b.shape[0]); b=b[y0-y:y1-y,x0-x:x1-x]; im[y0:y1,x0:x1]=np.maximum(im[y0:y1,x0:x1],b[...,:3]*b[...,3:]/255)
def one(t):
    "the red one alone"
    im=up(backdrop(t,S,96),S).astype(np.float32); q=show(t); m=rig.frame(q,S); u=t-7.95; fl=max([max(0,1-(u-s)/.14) if u>=s else 0 for s in SHOTS])
    c,a=lit(m,rig.shade,base,fl); B=rig.pose['body']; X=lambda p:(ox+(PADX+p[0])*S,oy+(PADT+p[1])*S)
    ell(im,GX+q.get('hx',0)*S*.5,GY-4,205,26,.55)
    for k,sd in (('ftL','L'),('ftR','R')): f=X((B[k][0]+7,104)); up_=q.get('foot'+sd,0); ell(im,f[0],f[1]+4,58-2*up_,11-.4*up_,.6)
    if 4.6<=t<8.2:           # dust when a foot lands
        for n in range(0,8):
            tl=4.6+.75*n; d=t-tl
            if n and tl<7.95 and 0<=d<.55:
                f=X((26,105) if n%2 else (49,108)); i=min(len(SMOKE)-1,int(d/.55*len(SMOKE)))
                for dx in (-1,1): put(im,SMOKE[i][:,::dx],f[0]+dx*(26+190*d**.7),f[1]+2-26*d,S*(.12+.85*d),.5*(1-d/.55),(.55,.53,.5))
    H_,W_=m.shape; x0,y0=max(0,ox),max(0,oy); x1,y1=min(VW,ox+W_),min(VH,oy+H_); cc=c[y0-oy:y1-oy,x0-ox:x1-ox]; aa=a[y0-oy:y1-oy,x0-ox:x1-ox]; im[y0:y1,x0:x1][aa]=cc[aa][:,:3]
    for s_ in SHOTS:
        d=u-s_
        if 0<=d<.13:
            e,g_=rig.pose['gun']['mid'],rig.pose['gun']['tip']; v=np.array(g_)-np.array(e); p=X(np.array(g_)+v/np.linalg.norm(v)*8); glow(im,FLASH[min(len(FLASH)-1,int(d*35))],p[0],p[1],S*(.8-1.5*d))
        if .05<=d<.7:
            g_=rig.pose['gun']['tip']; p=X(g_); i=min(len(SMOKE)-1,int(d/.7*len(SMOKE))); put(im,SMOKE[i],p[0]+30*d,p[1]-90*d,S*(.4+.5*d),.4*(1-d/.7),(.7,.68,.66))
    return np.clip(im,0,255).astype(np.uint8)

ORDER_B=['white','cyan','blue','purple','black','gray','brown']; ORDER_F=['green','yellow','red','fireblu','abyss']
SPR={c:load(c,NAME) for c in COLORS}; END=11.9; GROUP=7.4
CAST=[(c,VW*(i+.5)/7,478,2,.80,1.0+.26*i) for i,c in enumerate(ORDER_B)]+[(c,VW*(i+.5)/5-6,704,3,1.,2.95+.3*i) for i,c in enumerate(ORDER_F)]
def gshow(t,at,k):
    a=idle(t+k*.83); u=t-at
    if u<0 or u>2.3: return a
    r=dict(ROAR[0][1]); r=roar(min(u,1.7)); return blend(a,r,sm(0,.25,u)*(1-sm(1.55,2.3,u)))
def group(t):
    "all twelve colors, one rig"
    im=up(backdrop(t+9,S,80),S).astype(np.float32)
    for k,(c,x,fy,s_,d,at) in enumerate(CAST):
        q=gshow(t,at,k); m=rig.frame(q,s_); col,a=lit(m,rig.shade*d,SPR[c]); o=(int(x-(PADX+40)*s_),int(fy-(PADT+106)*s_)); ell(im,x,fy-2,40*s_,5*s_,.6)
        H_,W_=m.shape; x0,y0=max(0,o[0]),max(0,o[1]); x1,y1=min(VW,o[0]+W_),min(VH,o[1]+H_); cc=col[y0-o[1]:y1-o[1],x0-o[0]:x1-o[0]]; aa=a[y0-o[1]:y1-o[1],x0-o[0]:x1-o[0]]; im[y0:y1,x0:x1][aa]=cc[aa][:,:3]
    return np.clip(im,0,255).astype(np.uint8)
def fr(i):
    t=i/FPS; return one(t) if t<END else group(t-END)
if __name__=='__main__':
    if sys.argv[1]=='test':
        f=[cv2.resize(one(t),(640,360),interpolation=cv2.INTER_AREA) for t in (5.45,9.99)]+[cv2.resize(group(t),(640,360),interpolation=cv2.INTER_AREA) for t in (2.2,4.1)]
        Image.fromarray(np.vstack([np.hstack(f[:2]),np.hstack(f[2:])])).save('film_test.png')
    else:
        a,b,out=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]
        p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(VW,VH),'-r',str(FPS),'-i','-','-c:v','libx264','-crf','20','-preset','medium','-pix_fmt','yuv420p','-g','35',out],stdin=subprocess.PIPE)
        for i in range(a,b): p.stdin.write(fr(i).tobytes())
        p.stdin.close(); p.wait(); print(out,b-a)
