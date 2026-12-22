from kit import *
random.seed(11); W,H=640,480
NUMS=[]
def scene(t=0,ph=0):
    im=np.zeros((H,W,3),np.uint8)
    # sky: the red sky of the series, four times its size, crawling
    sk=img(R+'Environment/textures/rsenv/sky/RSKHM%02d.png'%(20+ph)); sk=scale(tile(sk,220,118,330+t//8),3)[:H,:W]; put(im,sk,0,0); dark(im,np.linspace(1.05,.55,H)[:,None].repeat(W,1))
    halo(im,320,150,330,(120,40,10),.9)
    # behind it all, four times its size: the worst thing he killed
    b0=mon('CYBR','F','White'); b=scale(b0,3); f=shade(b,(.26,.08,.34),(14,0,20)); f=rim(f,(255,130,60),3,3,.75); at(im,f,474,318,1)
    # far ridge
    rk=ot('OROCKO3A'); r=np.zeros((90,W,4),np.uint8); r[...,:3]=tile(rk,W,90)[...,:3]; hgt=[60+14*math.sin(x*.021)+9*math.sin(x*.063+1)+5*math.sin(x*.19) for x in range(W)]
    for x in range(W): r[:max(0,int(90-hgt[x]*.9)),x,3]=0; r[max(0,int(90-hgt[x]*.9)):,x,3]=255
    put(im,shade(r,(.62,.5,.5)),0,H-190)
    # ground
    g=shade(tile(ot('OROCKO3A'),W,120,40),(.8,.7,.7)); gg=np.zeros((120,W,4),np.uint8); gg[...,:3]=g[...,:3]; gg[...,3]=255; put(im,gg,0,H-104)
    # fires at the back of the heap
    for i,(x,k) in enumerate(((70,2),(150,2),(505,2),(590,3),(30,3),(560,2))):
        f=scale(img(R+'Score/sprites/revivefire/RVF%d%s0.png'%(1+i%6,'ABCDEFGHIJKLMNOP'[(i*3+ph)%16])),k); glow(im,f,x,H-92,.95,.5,1); halo(im,x,H-110,90,(120,50,10),.5)
    # the heap: one body for every kill
    UPR={'POSS':'IJK','SPOS':'IJK','TROO':'KL','SARG':'LM','HEAD':'IK','CPOS':'KL','SKEL':'NOP','FATT':'NP','BOSS':'LM','BOS2':'LM'}
    LAST={'POSS':'L','SPOS':'L','TROO':'M','SARG':'N','HEAD':'L','SKUL':'G','CPOS':'N','SKEL':'Q','FATT':'T','BOSS':'O','BOS2':'O','PAIN':'H','CYBR':'P'}
    LIMP={'POSS':'GHI','SPOS':'GHI','TROO':'HIJ','SARG':'HI','CPOS':'GHI','SKEL':'LM','BOSS':'HI','BOS2':'HI'}
    WET={'POSS':'U','SPOS':'U','TROO':'U','CPOS':'T'}
    bodies=[]
    for (sp,tr,n),_ in MO: bodies+=[(sp,tr)]*n
    small=[b for b in bodies if b[0] in('POSS','SPOS','CPOS','SKUL','TROO')]; big=[b for b in bodies if b not in small and b[0]!='CYBR']; small=[b for b in bodies if b[0] in('POSS','SPOS','CPOS','SKUL','TROO')]
    random.shuffle(small); random.shuffle(big); rows=[2,4,5,7,8,10,11,13,14,16,17,18,16]; tot=sum(rows); allb=small[:]
    for i,b_ in enumerate(big): allb.insert(int((i+.5)*len(allb)/len(big)),b_)
    allb=allb[:tot]; base=H-52; k=0; peak=None
    for ri,n in enumerate(rows):
        y=base-(len(rows)-1-ri)*16.0; ww=44+(n-1)*34.5
        for c in random.sample(range(n),n):
            if k>=len(allb): break
            sp,tr=allb[k]; k+=1; fr=LAST[sp]
            if sp in WET and random.random()<.22: fr=WET[sp]
            a=mon(sp,fr,tr)
            if sp in UPR and random.random()<.46: a=mon(sp,random.choice(UPR[sp]),tr)
            if a is None: a=mon(sp,LAST[sp],'Common')
            if a is None: continue
            lie=0
            if sp in LIMP and random.random()<.5:
                z=mon(sp,random.choice(LIMP[sp]),tr)
                if z is not None: a=z; lie=random.choice((-1,1))*random.uniform(62,112)
            x=320+(c-(n-1)/2)*34.5+random.uniform(-6,6); slope=-(c-(n-1)/2)/max(1,(n-1)/2)*16; a=turn(a,slope+lie+random.uniform(-9,9)); a=crop(a)
            if random.random()<.5: a=a[:,::-1]
            up=1-ri/len(rows); m=.60+.5*up; q=1.0 if tr=='Common' else 1.35; a=shade(a,(m*q*(1.0 if tr=='Common' else 1),m*q*.95,m*q*.98)); a=rim(a,(255,150,70),0,1,.35+.3*up)
            yy=y+random.uniform(-3,3)+(9 if lie else 0); at(im,cv2.GaussianBlur(cv2.copyMakeBorder(flat(a,(0,0,0)),6,6,6,6,cv2.BORDER_CONSTANT),(9,9),0),x+1,yy+9,.75); at(im,a,x,yy)
    top=base-(len(rows)-1)*16
    # him
    P=crop(S.shot(MR.rest(),height=150,yaw=-107,key=(-.5,-.65,.55),keyc=(1.45,1.2,.95),rim=(.8,-.25,-.2),rimc=(2.4,1.0,.4),amb=(.36,.30,.38),gain=1.05)); P=outline(P,(10,2,4))
    halo(im,300,top-70,130,(150,70,20),.55)
    # his guns, stuck in the heap; the one that killed most is the biggest
    def gun(n,w,x,y,deg,num,f,k,nx,ny,flip=False,yaw=196,pit=-10,g=1.25,first=False):
        a=crop(S.shot(S.parts(GR,*GUN[n]),width=w,yaw=yaw,pitch=pit,key=(-.4,-.8,.5),keyc=(1.7,1.45,1.15),rim=(.7,.3,-.2),rimc=(2.0,.8,.3),amb=(.5,.44,.5),gain=g)); a=crop(turn(a,deg)); 
        if flip: a=a[:,::-1]
        a=outline(a,(12,4,8)); cut=int(a.shape[0]*.9); a=a[:cut]; at(im,cv2.GaussianBlur(flat(a,(0,0,0)),(5,5),0),x+7,y+5,.5); at(im,a,x,y)
        nw=solid(num,'G',k,ramp=GOLD if first else STEEL,side=(80,20,4) if first else (34,30,48),deep=5 if first else 3); NUMS.append((nw,nx,ny))
    gun('minigun',178,520,H-84,-62,'24','J',.62,552,H-104,True)
    gun('plasma',130,452,H-66,-70,'15','J',.55,486,H-66,True)
    gun('rocket',150,586,H-52,-58,'12','J',.55,606,H-58,True)
    gun('shotgun',168,186,H-84,-66,'31','J',.68,216,H-92)
    gun('ssg',236,96,H-46,-60,'52','G',1.35,84,H-92,first=True)
    gun('saw',150,300,H-46,-66,'5','J',.48,330,H-62)
    gun('bfg',120,392,H-46,-64,'2','J',.48,416,H-62,True,g=.62)
    at(im,P,304,top+4)
    for nw,nx,ny in NUMS: at(im,nw,nx,ny,1,.5,.5)
    # smoke and embers off the fires
    for i in range(46):
        x=random.choice((60,150,520,590))+random.gauss(0,46); y=H-120-random.random()**1.3*330; c=random.choice(((255,200,90),(255,140,40),(255,90,20))); r=random.choice((1,1,2)); xx=int(x)%(W-3); im[max(0,int(y)):int(y)+r,xx:xx+r]=c
    return im,top
def frame(im):
    # the border is bone; the horns, a gun and the fire come out over it
    B=26; o=np.zeros((H+2*B,W+2*B,3),np.uint8); bk=shade(ot('OBKMTD04'),(.35,.3,.35)); o[:]=tile(bk,W+2*B,H+2*B)[...,:3]; o[B:B+H,B:B+W]=im
    v=ot('OBONEC02'); h=np.rot90(v); v=shade(v,(1.5,1.35,1.2)); h=shade(h,(1.5,1.35,1.2)); t=15
    def bar(a,x,y): 
        s=np.dstack([a[...,:3],np.full(a.shape[:2],255,np.uint8)]); put(o,flat(s,(0,0,0)),x+3,y+3,1,.6); put(o,rim(rim(s,(230,190,140),1,1,.6),(0,0,0),-2,-2,.8),x,y)
    bar(tile(h,W+18,t,0,10),B-9,B-8); bar(tile(v,t,H+18,10,0),B-9,B-9); bar(tile(v,t,H+18,30,0),B+W-6,B-9); return o,B
if __name__=='__main__':
    im,top=scene(); o,B=frame(im)
    # over the frame: the giant's horns, the big gun's grip
    # the plank with the map's name
    pl=ot('OWOODF29'); p=tile(pl,W+44,50)[...,:3]; p=shade(np.dstack([p,np.full(p.shape[:2],255,np.uint8)]),(1.25,1.15,1.05)); p=rim(p,(250,190,120),0,2,.5); p=rim(p,(0,0,0),0,-3,.7)
    put(o,flat(p,(0,0,0)),6,H+B-34+5,1,.7); put(o,p,4,H+B-36)
    n=solid('INDUSTRIAL ZONE','G',.62,3,20,ramp=GOLD,deep=4); at(o,n,30,H+B-10,1,0,.5)
    tm=solid('4:38','G',.62,3,ramp=STEEL,side=(34,30,48),deep=4); at(o,tm,W+2*B-26,H+B-10,1,1,.5)
    # the giant's horns and the guns' ends, over the frame
    b0=mon('CYBR','F','White'); g=scale(b0,3); f=shade(g,(.26,.08,.34),(14,0,20)); f=rim(f,(255,130,60),3,3,.75); f[f.shape[0]-318+9:,:,3]=0; at(o,f,474+B,318+B)
    k=solid('141','G',1.75,5,ramp=GOLD,deep=8,line=3); at(o,k,34,22,1,0,0); s=solid('/158','G',.62,3,ramp=STEEL,side=(34,30,48),deep=4); at(o,s,40+k.shape[1],k.shape[0]+20,1,0,1)
    bl=crop(img(R+'Score/sprites/rscrit/RCREG0.png')); bl2=crop(img(R+'Score/sprites/rscrit/RCRFD0.png')); bl2=shade(bl2,(.75,.6,.6)); at(o,scale(bl2,3),122,204,1,.5,.5); at(o,scale(shade(bl,(.8,.6,.6)),3)[:,::-1],150,190,1,.5,.5); d=solid('504','G',.9,3,ramp=BLOOD,side=(60,0,0),deep=5); at(o,d,118,192,1,.5,.5)
    fin(o,'heap1.png',2); fin(o,'1_heap.png',3); print(o.shape)
