# wadart.py: Doom's own pictures, the painted tiers, and the made-up map the three stills are about. Needs doom2.wad and pk3/RSQ_BabelTiers_*.pk3.
import struct,zipfile,io,math,random,os,sys,shutil,subprocess
import numpy as np, cv2
from PIL import Image
R='/home/claude/RSQ_UBQSeries/'; G=R+'ArcadeSystems/graphics/rsqas/'
d=open('/mnt/user-data/uploads/DOOMWork/doom2.wad','rb').read(); n,o=struct.unpack('<ii',d[4:12]); L={}
for i in range(n):
    p,sz=struct.unpack('<ii',d[o+i*16:o+i*16+8]); L[d[o+i*16+8:o+i*16+16].rstrip(b'\0').decode('latin1')]=(p,sz)
pp=L['PLAYPAL'][0]; pal=np.frombuffer(d,np.uint8,768,pp).reshape(256,3)
def patch(nm):
    p=L[nm][0]; w,h=struct.unpack('<HH',d[p:p+4]); a=np.zeros((h,w,4),np.uint8)
    for x in range(w):
        c=p+struct.unpack('<I',d[p+8+x*4:p+12+x*4])[0]
        while d[c]!=255:
            y,l=d[c],d[c+1]; e=min(h,y+l)
            if e>y: a[y:e,x,:3]=pal[list(d[c+3:c+3+e-y])]; a[y:e,x,3]=255
            c+=l+4
    return a
Z={}; NAMES={}
def pack(col):
    if col not in Z:
        Z[col]=zipfile.ZipFile(R+'pk3/RSQ_BabelTiers_%s.pk3'%col); NAMES[col]={x.split('/')[-1][:-4]:x for x in Z[col].namelist() if x.endswith('.png')}
    return Z[col],NAMES[col]
cache={}
def mon(sp,fr,col):
    k=(sp,fr,col)
    if k in cache: return cache[k]
    z,nm=pack(col); a=None
    for s in ('%s%s1'%(sp,fr),'%s%s0'%(sp,fr)):
        c=[x for x in nm if x==s or (len(x)==8 and x[:6]==s)]
        if c: a=np.array(Image.open(io.BytesIO(z.read(nm[c[0]]))).convert('RGBA')); break
        if col=='Common':
            c=[x for x in L if x==s or (len(x)==8 and x[:6]==s)]
            if c: a=patch(c[0]); break
    cache[k]=a; return a
FN={}
def glyph(f,ch):
    k=(f,ch)
    if k not in FN: FN[k]=np.array(Image.open(G+'RQC%s%03d.png'%(f,ord(ch))).convert('RGBA'))
    return FN[k]
def put(im,s,x,y,k=1.0,a=1.0,tint=None,w=None,h=None,nn=True):
    if s is None: return
    H,W=s.shape[:2]; tw=max(1,int(round(w if w else W*k))); th=max(1,int(round(h if h else H*k)))
    s=cv2.resize(s,(tw,th),interpolation=cv2.INTER_NEAREST if nn else cv2.INTER_AREA); x=int(round(x)); y=int(round(y))
    x0,y0=max(0,x),max(0,y); x1,y1=min(im.shape[1],x+tw),min(im.shape[0],y+th)
    if x1<=x0 or y1<=y0: return
    s=s[y0-y:y1-y,x0-x:x1-x]; al=(s[...,3:4].astype(np.float32)/255)*a; c=s[...,:3].astype(np.float32)
    if tint is not None: c=c*(1-tint[3])+np.array(tint[:3],np.float32)*tint[3]
    b=im[y0:y1,x0:x1]; b[:]=(b*(1-al)+c*al).astype(np.uint8)
def text(im,s,x,y,sz,f='W',al='l',a=1.0):
    k=sz/(32 if f=='G' else 16); w=len(s)*sz
    if al=='r': x-=w
    elif al=='c': x-=w/2
    for i,ch in enumerate(s):
        if ch!=' ': put(im,glyph(f,ch),x+i*sz,y,k,a)
def ease(t): t=max(0,min(1,t)); return 1-(1-t)**3
W,H=1440,1080
COL={'Common':(214,176,140),'Green':(90,240,90),'Blue':(80,140,255),'Purple':(200,90,255),'Cyan':(70,240,240),'Brown':(190,110,60),'Yellow':(255,205,50),'FireBlu':(255,120,50),'Gray':(170,170,175),'Red':(255,60,50),'Abyss':(120,70,255),'Black':(95,95,110),'White':(245,245,255)}
ORDER=list(COL)
GUNS=[('SGN2A0',(255,150,40),52,1.0),('SHOTA0',(255,214,60),31,.71),('MGUNA0',(90,240,110),24,.58),('PLASA0',(70,230,255),15,.52),('LAUNA0',(255,80,60),12,.47),('CSAWA0',(235,235,245),5,.14),('BFUGA0',(190,90,255),2,.33)]
ROW1=[('POSS','Common',32),('POSS','Green',5),('SPOS','Common',21),('SPOS','Blue',3),('TROO','Common',27),('TROO','Green',6),('TROO','Purple',2),('SARG','Common',12),('SARG','Red',1),('HEAD','Common',7),('HEAD','FireBlu',1),('SKUL','Common',9)]
ROW2=[('CPOS','Common',4),('BOS2','Common',3),('BOS2','Cyan',1),('BOSS','Common',1),('SKEL','Common',2),('SKEL','Yellow',1),('FATT','Common',1),('PAIN','Common',1),('BSPI','Common',0),('VILE','Common',0),('SPID','Common',0),('CYBR','White',1)]
MO=[(m,0) for m in ROW1]+[(m,1) for m in ROW2]; TOT=sum(m[2] for m,_ in MO)
BY={0:{0:8,2:9,4:10,7:12,8:1,9:3,13:3,14:1,16:2,17:1,18:1,19:1}}      # what the first gun killed (52)
