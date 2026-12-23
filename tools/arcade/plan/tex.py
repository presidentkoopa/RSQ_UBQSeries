"""textures for the mockups: placeholder wood (OTEX is not here), the poker machine's face, the sticker, and a few of Doom's own people out of his doom2.wad"""
import struct, random, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
O='/home/claude/plan/tex/'; random.seed(3); rng=np.random.default_rng(3)
F=lambda s,b=True: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s)
def noise(w,h,n,s=1):
    a=rng.random((h//n+2,w//n+2)); return np.asarray(Image.fromarray((a*255).astype('uint8')).resize((w,h),Image.BICUBIC)).astype(float)/255*s
# lane: 18 boards across, long grain, scuffs
W,H=512,4096; a=np.zeros((H,W,3)); bw=W/18
for i in range(18):
    y=-random.randint(0,900)
    while y<H:
        l=random.randint(700,1300); t=random.uniform(.78,1.08); c=np.array([150,98,52])*t
        a[max(0,y):y+l,int(i*bw):int((i+1)*bw)]=c; a[max(0,y+l-2):y+l,int(i*bw):int((i+1)*bw)]=c*.6; y+=l
    a[:,int(i*bw)]*=.55
g=np.asarray(Image.fromarray((rng.random((H//64,W))*255).astype('uint8')).resize((W,H),Image.BICUBIC)).astype(float)/255
a*=(.86+.24*g)[...,None]; a*=(.8+.35*noise(W,H,180))[...,None]
im=Image.fromarray(a.clip(0,255).astype('uint8')); d=ImageDraw.Draw(im)
for i in range(7):                                   # the arrows, at a quarter of the way
    x=W*(i+1.0)/8; y=H-1050-(3-abs(i-3))*70; d.polygon([(x,y-60),(x-13,y),(x+13,y)],fill=(30,190,170) if i%2 else (220,40,120))
im.save(O+'lane.png')
# dark walnut for trim
a=np.zeros((512,512,3))+np.array([58,34,22]); a*=(.7+.6*np.asarray(Image.fromarray((rng.random((8,512))*255).astype('uint8')).resize((512,512),Image.BICUBIC)).astype(float)/255)[...,None]; Image.fromarray(a.clip(0,255).astype('uint8')).save(O+'walnut.png')
# the poker screen: five cards, a worn tube, no words
S=Image.new('RGB',(640,480),(8,14,70)); d=ImageDraw.Draw(S)
for k,(r,s,red) in enumerate((('A','♠',0),('A','♣',0),('8','♠',0),('8','♣',0),('J','♦',1))):
    x=22+k*122; d.rounded_rectangle((x,170,x+108,330),9,fill=(236,232,214)); c=(190,20,20) if red else (14,14,18)
    d.text((x+9,172),r,font=F(44),fill=c); d.text((x+30,216),s,font=F(88),fill=c)
for r in range(5):
    for q in range(5): d.rectangle((40+q*114,26+r*24,40+q*114+(88 if q==0 else 50),36+r*24),fill=(230,196,40) if r!=2 else (240,80,60))
d.rectangle((22,372,140,392),fill=(230,196,40)); d.rectangle((500,372,618,392),fill=(230,196,40))
a=np.asarray(S).astype(float); a[::3]*=.55; b=np.asarray(Image.fromarray(a.astype('uint8')).filter(ImageFilter.GaussianBlur(5))).astype(float); a=a*.85+b*.55
yy,xx=np.mgrid[0:480,0:640]; a*=(1-.55*(((xx-320)/360)**2+((yy-240)/270)**2))[...,None].clip(0,1); Image.fromarray(a.clip(0,255).astype('uint8')).save(O+'screen.png')
def grime(im,much=.5):
    w,h=im.size; a=np.asarray(im.convert('RGB')).astype(float); n=noise(w,h,60)*.6+noise(w,h,14)*.4; run=np.asarray(Image.fromarray((rng.random((3,w))*255).astype('uint8')).resize((w,h),Image.BICUBIC)).astype(float)/255
    m=((n*run*2.2-.35).clip(0,1)*much); up=np.linspace(.0,.35,h)[:,None]*much; m=(m+up*n*1.5).clip(0,.85); a=a*(1-m[...,None])+np.array([34,24,14])*m[...,None]; return Image.fromarray(a.clip(0,255).astype('uint8'))
def sheet(w,h,c): return Image.new('RGB',(w,h),c)
grime(sheet(512,1024,(92,20,24)),.9).save(O+'cab.png'); grime(sheet(512,512,(150,142,122)),.9).save(O+'beige.png')
# glass over the screen: a fan of cards and a bell of light, no words
T=sheet(512,200,(60,8,40)); d=ImageDraw.Draw(T)
for r in range(160,0,-6): d.ellipse((256-r*1.6,110-r,256+r*1.6,110+r),fill=(min(255,60+int((160-r)*1.2)),8+int((160-r)*.35),40+int((160-r)*.25)))
for k,(r,s,red) in enumerate((('10','♥',1),('J','♥',1),('Q','♥',1),('K','♥',1),('A','♥',1))):
    c=Image.new('RGBA',(84,124),(0,0,0,0)); e=ImageDraw.Draw(c); e.rounded_rectangle((0,0,83,123),8,fill=(240,236,220)); e.text((6,2),r,font=F(28),fill=(190,20,20)); e.text((20,40),s,font=F(56),fill=(190,20,20)); c=c.rotate((2-k)*13,expand=True,resample=Image.BICUBIC); T.paste(c,(256+(k-2)*66-c.width//2,104+abs(k-2)*10-c.height//2),c)
grime(T,.55).save(O+'top.png')
def label(txt,w,h,bg,fg,f,much,name,edge=None):
    im=sheet(w,h,bg); d=ImageDraw.Draw(im)
    if edge: d.rectangle((6,6,w-7,h-7),outline=edge,width=5)
    y=(h-sum(f+6 for _ in txt))/2
    for t in txt: tw=d.textlength(t,font=F(f)); d.text(((w-tw)/2,y-4),t,font=F(f),fill=fg); y+=f+6
    im=grime(im,much).convert('RGBA'); al=Image.new('L',(w,h),255); e=ImageDraw.Draw(al)
    e.polygon([(w,0),(w-46,0),(w-20,18),(w,40)],fill=0); e.polygon([(0,h),(28,h),(12,h-14),(0,h-22)],fill=0); im.putalpha(al); im.save(O+name)
label(['FOR','AMUSEMENT','ONLY'],420,260,(226,186,40),(20,16,10),54,.75,'amuse.png',(20,16,10))
label(['OUT OF','ORDER'],420,260,(222,214,190),(150,20,20),84,.5,'ooo.png')
# smoke: thin curls
for n in range(4):
    a=np.zeros((1024,256)); x=128.
    for k in range(3):
        ph=rng.uniform(0,6,4); 
        for y in range(1024):
            u=1-y/1024; cx=128+(u**1.4)*(46*np.sin(u*7+ph[0])+22*np.sin(u*17+ph[1]))+k*6*u; wd=1.5+13*u; q=np.arange(256); a[y]+=np.exp(-((q-cx)/wd)**2)*(1-u)**.7*min(1,(1-u)*6)*(3/(2+wd*.35))
    a=np.asarray(Image.fromarray((a/a.max()*255).clip(0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.6))); im=Image.new('RGBA',(256,1024),(205,210,235,0)); im.putalpha(Image.fromarray(a)); im.save(O+'smoke%d.png'%n)
# Doom's people, from his own doom2.wad
b=open('/home/claude/rigdata/doom2.wad','rb').read(); n,o=struct.unpack('<ii',b[4:12]); L={}
for i in range(n): p,s=struct.unpack('<ii',b[o+16*i:o+16*i+8]); L[b[o+16*i+8:o+16*i+16].rstrip(b'\0').decode('latin1')]=(p,s)
pal=b[L['PLAYPAL'][0]:][:768]
def spr(nm,out,flip=False):
    p,s=L[nm]; q=b[p:p+s]; w,h=struct.unpack('<hh',q[:4]); im=Image.new('RGBA',(w,h)); px=im.load()
    for x in range(w):
        c=struct.unpack('<i',q[8+4*x:12+4*x])[0]
        while q[c]!=255:
            t,l=q[c],q[c+1]
            for y in range(l): v=q[c+3+y]; px[x,t+y]=(*pal[3*v:3*v+3],255)
            c+=l+4
    if flip: im=im.transpose(0)
    im.resize((w*6,h*6),0).save(O+out)
print(sorted(k for k in L if k[:4] in('TROO','BOSS','POSS','SPOS','CPOS','SKEL','SARG'))[:60])
for nm,out in (('TROOA1','imp_f.png'),('TROOA5','imp_b.png'),('SPOSA5','sarge_b.png'),('POSSA4A6','man_bq.png'),('BOSSA5','baron_b.png'),('CPOSA5','cg_b.png'),('TROOA4A6','imp_bq.png'),('SKELA3D7','rev_s.png'),('POSSA3A7','man_s.png'),('SPOSA2A8','sarge_q.png')):
    if nm in L: spr(nm,out)
    else: print('no',nm)
