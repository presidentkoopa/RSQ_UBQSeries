#!/usr/bin/env python3
"""The scrambled screen a board shows as it is switched on (owner 2026-12-23 13:14, seven pictures of real ones; 13:18: "scrambled, then black with thre dots appearing in
middle in sequence, then music, our splash screen, then main menu"). Every 8 by 8 square holds a piece of our own game in the wrong place and the wrong colors: the small letters
(RQCW), the colored monsters (MonsterRecolour). Writes ArcadeSystems/graphics/rsqas/title/RQSCR0..3.png: the same scramble, a few squares other in each.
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
B=[one() for _ in range(420)]; g=rng.integers(0,420,(H,W)); half=W//2; g[:,half:]=np.where(rng.random((H,W-half))<.55,g[:,:W-half],g[:,half:])
for f in range(4):
    q=g.copy(); m=((np.arange(H)[:,None]*3+np.arange(W)[None]*7)%11==0); q[m]=(q[m]+97*f)%420
    im=np.zeros((H*8,W*8,3),np.uint8)
    for y in range(H):
        for x in range(W): im[y*8:y*8+8,x*8:x*8+8]=B[q[y,x]]
    Image.fromarray(im).resize((W*16,H*16),0).quantize(64,dither=0).save(G+'title/RQSCR%d.png'%f,optimize=True); print(os.path.getsize(G+'title/RQSCR%d.png'%f))
if len(sys.argv)>1:                                             # what it looks like, start to menu
    from PIL import ImageDraw
    F=[Image.open(G+'title/RQSCR%d.png'%(i//4%4)).convert('RGB').resize((400,450),0) for i in range(18)]
    for n in (0,1,2,3,3,3):
        im=Image.new('RGB',(400,450)); d=ImageDraw.Draw(im)
        for k in range(n): d.rectangle((179+k*18,222,185+k*18,228),fill=(236,236,236))
        F+=[im]*5
    F[0].save(sys.argv[1],save_all=True,append_images=F[1:],duration=60,loop=0)
