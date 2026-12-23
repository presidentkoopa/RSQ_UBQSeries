#!/usr/bin/env python3
"""The scrambled screen a board shows as it is switched on (owner 2026-12-23 13:14, seven pictures of real ones; 13:18: "scrambled, then black with thre dots appearing in
middle in sequence, then music, our splash screen, then main menu"). Every 8 by 8 square holds a piece of our own game in the wrong place and the wrong colors: the small letters
(RQCW), the colored monsters (MonsterRecolour). 13:26: "i expected a cacophony of noise and static and
letters appearing in different places, i don't care if it's a comfort risk". So: sixteen wild pictures, a new one every tic, RQSCR00..15 (static in streaks, scrambles, letters of every size,
sprites torn across). RQBADGE: our own badge for the page after the check sum. And sounds/rsqas/room/scramble.ogg.
  python3 tools/arcade/bootscreen.py [preview.gif]"""
import os,sys,numpy as np
from PIL import Image
R=os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/'; G=R+'ArcadeSystems/graphics/rsqas/'; C=R+'MonsterRecolour/rsrecolour/'; W,H=50,56; rng=np.random.default_rng(7)
PAL=np.array([(0,0,0),(232,232,232),(255,40,40),(255,232,32),(40,220,70),(40,90,255),(40,220,230),(240,60,230),(255,140,30),(160,160,200)])
def letter(n): a=np.asarray(Image.open(G+'RQCW%03d.png'%n).convert('RGBA'))[::2,::2].astype(int); return (a[...,3]>0)&(a[...,:3].max(2)>110)
LET=[letter(n) for n in (*range(48,58),*range(65,91))]; PIC=[]
for c,n in (('red','CYBRA1'),('green','TROOA1'),('blue','HEADA1'),('purple','SKELA1D1'),('red','BOSSA1'),('yellow','FATTA1'),('green','SARGA1'),('cyan','PAINA1')):
    a=np.asarray(Image.open(C+c+'/'+n+'.png').convert('RGBA')).astype(int); a=((a[...,:3]//48)*48+24)*(a[...,3:]>0)
    PIC+=[a[y:y+8,x:x+8] for y in range(0,a.shape[0]-7,8) for x in range(0,a.shape[1]-7,8) if (a[y:y+8,x:x+8].max(2)>40).mean()>.35]
def one():
    k=rng.random(); a=np.zeros((8,8,3),int)
    if k<.27: return a
    if k<.62:
        if rng.random()<.16: a[:]=PAL[rng.integers(1,10)]
        a[LET[rng.integers(len(LET))]]=PAL[rng.integers(1,10)]; return a
    if k<.90: q=PIC[rng.integers(len(PIC))]; return q[:,:,rng.permutation(3)] if rng.random()<.6 else q
    if k<.95: return a+PAL[rng.integers(1,10)]
    a[::2]=PAL[rng.integers(1,10)]; return a

PW,PH=400,448
def snow(h=PH,k=1):                                             # the static of his video: every dot its own, in streaks down the glass
    c=np.array([(255,120,30),(230,40,60),(60,40,230),(0,0,0),(255,190,60),(30,160,60),(240,240,240)]); w=rng.random(PW//2)*.9+.25; s=np.repeat(np.repeat((rng.random((h//2,PW//2))*7*np.clip(w,0,1)).astype(int).clip(0,6),2,0),2,1); return c[s]
def grid(h=PH): 
    B=[one() for _ in range(260)]; return np.concatenate([np.concatenate([B[rng.integers(260)] for _ in range(PW//8)],1) for _ in range(h//8)],0)
def storm(a,n):                                                 # letters, any size, anywhere
    for _ in range(n):
        k=int(rng.choice([1,1,2,2,3,4,6,10])); m=np.repeat(np.repeat(LET[rng.integers(len(LET))],k,0),k,1); y,x=rng.integers(-4*k,PH-4*k),rng.integers(-4*k,PW-4*k); y0,x0=max(0,y),max(0,x); q=m[y0-y:,x0-x:]; v=a[y0:y0+q.shape[0],x0:x0+q.shape[1]]; q=q[:v.shape[0],:v.shape[1]]
        if rng.random()<.25: v[:]=PAL[rng.integers(0,10)]
        v[q]=PAL[rng.integers(1,10)]
def sprite(a):                                                  # a monster in the wrong colors, every row of it slid somewhere else
    c,n=[('red','CYBRA1'),('green','TROOA1'),('blue','HEADA1'),('purple','SKELA1D1'),('red','BOSSA1'),('yellow','FATTA1')][rng.integers(6)]; q=np.asarray(Image.open(C+c+'/'+n+'.png').convert('RGBA')).astype(int); k=int(rng.integers(2,6)); q=np.repeat(np.repeat(q,k,0),k,1)[:,:,[*rng.permutation(3),3]]; y,x=rng.integers(-40,PH-60),rng.integers(-60,PW-60)
    for r in range(q.shape[0]):
        if 0<=y+r<PH:
            s=x+int(18*np.sin(r/7.)*(r//16%3)); l=q[r]; X=np.arange(s,s+len(l)); ok=(X>=0)&(X<PW)&(l[:,3]>0); a[y+r,X[ok]]=l[ok,:3]//48*48+24
def wild(f):
    kind=f%8
    if kind==0: a=snow()
    elif kind in (1,4): a=grid()
    else:
        a=np.zeros((PH,PW,3),int); y=0
        while y<PH: h=int(rng.choice([8,16,24,40,72,120])); h=min(h,PH-y); a[y:y+h]=(snow(PH),grid(PH),np.zeros((PH,PW,3),int),np.repeat(PAL[rng.integers(0,10,PH//4)],4,0)[:,None].repeat(PW,1))[rng.choice(4,p=[.38,.38,.14,.10])][:h]; a[y:y+h]=np.roll(a[y:y+h],int(rng.integers(PW)),1); y+=h
    for _ in range((0,1,2,1,3,2,1,2)[kind]): sprite(a)
    storm(a,(12,40,70,30,20,110,50,25)[kind]); 
    if kind in (3,6): a=a[:,::-1] if kind==3 else np.roll(a,PW//3,1)
    return a.clip(0,255).astype(np.uint8)
def save(a,n): Image.fromarray(a).resize((PW*2,PH*2),0).quantize(48,dither=0).save(G+'title/'+n+'.png',optimize=True)
W8=[wild(f) for f in range(16)]
for f,a in enumerate(W8): save(a,'RQSCR%02d'%f)
# ---- OUR OWN BADGE. (His picture, 13:27, is the FBI's page. Its seal is not free to use: 18 USC 701 and 709. The line under it is.) Black and gold, eight points, a horned skull
S=160; yy,xx=np.mgrid[0:S,0:S]-(S-1)/2; r=np.hypot(xx,yy); th=np.arctan2(yy,xx); A=np.zeros((S,S,4),np.uint8); gd=[(255,206,64),(214,140,30),(140,82,16)]
star=78-9*np.abs(((th/(np.pi/8))%2)-1); lit=((xx*-.6+yy*-.8)/np.maximum(r,1)); 
for lo,hi,fn in ((62,99,lambda:np.where(lit>.25,0,np.where(lit>-.35,1,2))),):
    m=(r<star)&(r>=lo); k=fn(); 
    for i in range(3): A[m&(k==i)]=(*gd[i],255)
A[r<63]=(10,9,16,255); A[(r<63)&(r>=60)]=(*gd[0],255); A[(r<47)&(r>=45.5)]=(*gd[1],255)
for i in range(16):
    a=i*np.pi/8; cx,cy=53.2*np.cos(a),53.2*np.sin(a); d=np.abs(xx-cx)+np.abs(yy-cy); A[d<(4 if i%2==0 else 2.2)]=(*(gd[0] if i%2==0 else (226,40,36)),255)
SK=["..x................x..",".xx................xx.",".xx................xx.",".xxx....xxxxxx....xxx.",".xxxx.xxxxxxxxxx.xxxx.","..xxxxxxxxxxxxxxxxxx..","...xxxxxxxxxxxxxxxx...","....xxxxxxxxxxxxxx....","....xxxxxxxxxxxxxx....","....x...xxxxxx...x....","....x....xxxx....x....","....x.r..xxxx..r.x....","....xx...xxxx...xx....","....xxxxxx..xxxxxx....",".....xxxxx..xxxxx.....","......xxxxxxxxxx......",".......x.xx.xx.x......",".......x.xx.xx.x......","........xxxxxxx......."]
k=3; oy=int(S/2-len(SK)*k/2)-1; ox=int(S/2-11*k)
for j,l in enumerate(SK):
    for i,ch in enumerate(l):
        if ch!='.': A[oy+j*k:oy+j*k+k,ox+i*k:ox+i*k+k]=(*((232,224,200) if ch=='x' and i<13 else (176,160,128) if ch=='x' else (255,48,36)),255)
Image.fromarray(A).resize((S*2,S*2),0).save(G+'title/RQBADGE.png',optimize=True)
# ---- THE NOISE: hiss, a stuck counter, chirps out of the wrong place, all through a six-bit converter
import subprocess
SR=22050; n=int(SR*1.43); t=np.arange(n)/SR; s=np.zeros(n); i=0
while i<n:
    l=int(SR*rng.uniform(.018,.09)); q=t[i:i+l]; f=float(rng.choice([55,110,233,440,880,1760,3100])*rng.uniform(.9,1.1)); m=rng.integers(5)
    w=(rng.random(len(q))*2-1) if m==0 else np.sign(np.sin(2*np.pi*f*q)) if m==1 else np.sign(np.sin(2*np.pi*(f+rng.uniform(-9000,9000)*(q-q[0]))*q)) if m==2 else ((q*f*3).astype(int)&(q*f*5).astype(int)&31)/16.-1 if m==3 else np.repeat(rng.random(len(q)//12+1)*2-1,12)[:len(q)]
    s[i:i+l]=w*rng.uniform(.35,1); i+=l
s=s*.7+(rng.random(n)*2-1)*.28; s=np.round(s*20)/20; s[-60:]*=np.linspace(1,0,60); s[:40]*=np.linspace(0,1,40)
O=R+'ArcadeSystems/sounds/rsqas/room/scramble.ogg'; subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3',O],input=(s*.5*32767).clip(-32767,32767).astype('<i2').tobytes(),check=True)
import glob; print(sum(os.path.getsize(f) for f in glob.glob(G+'title/RQSCR*')),os.path.getsize(O))
