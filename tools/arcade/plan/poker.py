"""the poker machine's picture: Doom's monsters on the cards, breathing as the demo's cyberdemon does (tools/arcade/cutup). python3 poker.py -> tex/screen.png, tex/top.png, poker.gif"""
import sys,math,os,numpy as np,cv2
from PIL import Image,ImageDraw,ImageFilter
C='/home/claude/presidentkoopa/rsq_ubqseries/tools/arcade/cutup'; sys.path.insert(0,C)
from cyberdemon import *
from cutrig import paint
G='/home/claude/presidentkoopa/rsq_ubqseries/ArcadeSystems/graphics/rsqas/'; X='/home/claude/plan/tex/'; rig=Rig(); PAD,Q=8,4
def st(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def alive(a,t,air,k):                         # rollfilm.py's, its loop closed at 4.6 s
    H_,W_=a.shape[:2]; h,w=(H_+2*PAD)*Q,(W_+2*PAD)*Q; y,x=np.mgrid[0:h,0:w].astype(np.float32); x=(x+.5)/Q-PAD; y=(y+.5)/Q-PAD; u=y/H_; c=W_/2
    b=math.sin(TAU*t/2.3+k); s=math.sin(TAU*t/4.6+k*1.7); l=math.sin(TAU*t/4.6+k*1.7-1.0)
    if air: dx=(x-c)*.05*b+.05*W_*s*(1-u); dy=(y-H_/2)*-.05*b+2*s
    else:
        rise=1-st(.38,.88,u); chest=np.exp(-((u-.36)/.16)**2); head=1-st(.12,.30,u); dy=-.040*H_*(.5+.5*b)*rise+.014*H_*l*head; dx=.050*H_*s*(1-st(.15,.95,u))+(x-c)*.075*b*chest+.03*H_*l*head
    return cv2.remap(a,(x-dx-.5).astype(np.float32),(y-dy-.5).astype(np.float32),cv2.INTER_NEAREST,borderMode=cv2.BORDER_CONSTANT,borderValue=(0,0,0,0))
SUIT=dict(red=(226,40,30),green=(30,170,60),blue=(40,90,235),purple=(150,60,220))
DECK={'A':('CYBRA1',0),'K':('BOSSA1',0),'Q':('HEADA1',1),'J':('SKELA1D1',0),'10':('FATTA1',0),'9':('SARGA1',0),'8':('TROOA1',0)}
def word(s,h,col=None):
    ims=[Image.open(G+'RQCW%03d.png'%ord(c)).convert('RGBA') for c in s]; w=sum(i.width for i in ims)+2*(len(ims)-1); o=Image.new('RGBA',(w,max(i.height for i in ims))); x=0
    for i in ims: o.paste(i,(x,0),i); x+=i.width+2
    k=h/o.height; o=o.resize((max(1,int(o.width*k)),h),0)
    if col: a=np.asarray(o).copy(); l=a[...,:3].max(2,keepdims=True)/255.; a[...,:3]=(np.array(col)*(.35+.65*l)).clip(0,255); o=Image.fromarray(a)
    return o
def card(rank,suit,t,k,w=116,h=196):
    im=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(im); c=SUIT[suit]; d.rounded_rectangle((0,0,w-1,h-1),9,fill=(233,227,206)); d.rounded_rectangle((5,5,w-6,h-6),6,fill=tuple(int(v*.20+8) for v in c),outline=c,width=2)
    nm,air=DECK[rank]; a=load(suit,nm)
    if rank=='A': m=rig.frame(idle(t+k),Q); s=paint(m,a).astype(np.float32); s[...,:3]*=rig.shade[...,None]; s=s.clip(0,255).astype(np.uint8)
    else: s=alive(a,t,air,k*1.3)
    s=Image.fromarray(s); bb=(PAD*Q,PAD*Q,s.width-PAD*Q,s.height-PAD*Q); q=min((w-10)/a.shape[1],(h-44)/a.shape[0]); n=(int(s.width/Q*q),int(s.height/Q*q)); s=s.resize(n,Image.BOX)
    cl=Image.new('RGBA',(w,h)); cl.paste(s,((w-n[0])//2,h-10-(n[1]+int(a.shape[0]*q))//2 if rank!='A' else h-10-n[1]+int(4*q)),s); mk=Image.new('L',(w,h)); ImageDraw.Draw(mk).rounded_rectangle((7,7,w-8,h-8),5,fill=255); cl.putalpha(Image.fromarray(np.minimum(np.asarray(cl)[...,3],np.asarray(mk)))); im.alpha_composite(cl)
    r=word(rank,26,(255,240,210)); im.alpha_composite(r,(10,10)); return im
HAND=[('A','red',1),('A','green',1),('Q','blue',0),('J','purple',0),('8','green',0)]
def screen(t):
    S=Image.new('RGB',(640,480),(10,8,44)); d=ImageDraw.Draw(S)
    for y in range(480): d.line((0,y,640,y),fill=(int(8+10*y/480),8,int(60-30*y/480)))
    for r in range(5):
        for q in range(5): d.rectangle((34+q*118,22+r*20,34+q*118+(92 if q==0 else 54),30+r*20),fill=(230,196,40) if r!=3 else (255,90,60))
    for k,(r,s,held) in enumerate(HAND):
        c=card(r,s,t,k); x=14+k*123; S.paste(c,(x,162),c)
        if held: d.rounded_rectangle((x-4,158,x+119,361),12,outline=(255,214,70),width=4); d.rectangle((x+20,376,x+96,388),fill=(255,214,70))
    d.rectangle((22,424,150,442),fill=(230,196,40)); d.rectangle((490,424,618,442),fill=(230,196,40))
    a=np.asarray(S).astype(np.float32); a[::3]*=.62; b=cv2.GaussianBlur(a,(0,0),5); a=a*.92+b*.45; yy,xx=np.mgrid[0:480,0:640]; a*=(1-.45*(((xx-320)/380)**2+((yy-240)/290)**2))[...,None].clip(0,1); return Image.fromarray(a.clip(0,255).astype('uint8'))
screen(0).save(X+'screen.png')
T=Image.new('RGB',(1024,460),(50,6,30)); d=ImageDraw.Draw(T)
for r in range(330,0,-6): d.ellipse((512-r*1.7,240-r,512+r*1.7,240+r),fill=(min(255,50+int((330-r)*.62)),6+int((330-r)*.17),30+int((330-r)*.12)))
for k,(r,s) in enumerate((('10','red'),('J','red'),('Q','red'),('K','red'),('A','red'))):
    c=card(r,s,.4,0,190,322).rotate((2-k)*11,expand=True,resample=Image.BICUBIC); T.paste(c,(512+(k-2)*165-c.width//2,238+abs(k-2)*abs(k-2)*9-c.height//2),c)
sys.path.insert(0,'/home/claude/plan'); rng=np.random.default_rng(4); n=cv2.resize(rng.random((9,18)).astype(np.float32),(1024,460),interpolation=cv2.INTER_CUBIC)*.6+cv2.resize(rng.random((40,90)).astype(np.float32),(1024,460),interpolation=cv2.INTER_CUBIC)*.4; m=((n-.45)*1.6).clip(0,.55)[...,None]; Image.fromarray((np.asarray(T)*(1-m)+np.array([34,24,14])*m).clip(0,255).astype('uint8')).save(X+'top.png')
if 'gif' in sys.argv:
    os.makedirs('/home/claude/plan/fr',exist_ok=True); N=int(4.6*15)
    for i in range(N): screen(i/15).save('/home/claude/plan/fr/%03d.png'%i)
    os.system('ffmpeg -y -loglevel error -framerate 15 -i /home/claude/plan/fr/%03d.png -vf "split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" /home/claude/plan/poker.gif; ls -la /home/claude/plan/poker.gif')
