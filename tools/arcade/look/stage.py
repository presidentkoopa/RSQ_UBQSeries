from kit import *
random.seed(9); W,H=640,480; B=26
def op(a): a=a if a.shape[2]==4 else np.dstack([a,np.full(a.shape[:2],255,np.uint8)]); return a.copy()
K2=dict(key=(-.55,-.6,.55),keyc=(1.5,1.25,1.05),rim=(.8,-.3,-.2),rimc=(2.2,1.1,.7),amb=(.40,.36,.50))
def soft(im,s,x,y,d=(3,5),al=.55): at(im,cv2.GaussianBlur(cv2.copyMakeBorder(flat(s,(0,0,0)),8,8,8,8,cv2.BORDER_CONSTANT),(9,9),0),x+d[0],y+8+d[1],al,.5,1)
def life(x):   # his health along the map: the floor he walks on
    p=[(0,100),(70,100),(95,84),(170,84),(190,58),(262,58),(280,34),(335,34),(352,72),(430,72),(450,96),(700,96)]; return np.interp(x,[a for a,_ in p],[b for _,b in p])
def fy(x): return H-92-life(x)*.52
def scene():
    im=np.zeros((H,W,3),np.uint8)
    sk=img(R+'Environment/textures/rsenv/sky/RSKEU20.png'); sk=op(tile(sk,220,128,352)); q=sk[...,:3].astype(int); pu=(q[...,0]>q[...,1]+40)&(q[...,2]>q[...,1]+40); sk[pu,:3]=(120,62,84); gy=(abs(q[...,0]-q[...,1])<14)&(abs(q[...,1]-q[...,2])<14)&(np.arange(128)[:,None]<62); sk[gy,:3]=(sk[gy,:3]*np.array((1.15,.72,.86))).astype(np.uint8); sk=scale(sk,3); put(im,sk[:H,:W],0,0); halo(im,470,190,300,(120,50,20),.7)
    # far works: chimneys and tanks, three layers of real walls, each darker and nearer
    for lay,(tx,base,m,seed,hh) in enumerate((('OMETLH90',300,(.42,.26,.40),3,(60,150)),('OPIPEA01',330,(.62,.42,.52),5,(40,120)),('OIRONC90',352,(.70,.50,.52),8,(26,84)))):
        r=random.Random(seed); x=-20; t=op(ot(tx))
        while x<W:
            w=r.choice((34,48,64,92)); h=r.randint(*hh); b=tile(t,w,h,r.randint(0,100),0); b[...,3]=255; b=shade(b,m); b=rim(b,(255,170,90) if lay else (255,120,80),-2,1,.45); at(im,b,x,base,1,0,1); x+=w+r.choice((0,0,10,26,44))
        if lay==1:
            for sx,k in ((128,2.2),(404,2.6),(560,2)):
                for j in range(5): s=scale(img(R+'Monsters/sprites/combatfx/smoke/RSK0G0.png') if j<2 else img(R+'Monsters/sprites/combatfx/smoke/RSK4F0.png'),.55+.22*j); at(im,shade(s,(.9,.62,.6)),sx+j*16,238-j*30,.62-.09*j,.5,.5)
    f=op(ot('OFENCE01')); ft=ot('OFENCE01'); fe=tile(ft,W,64); at(im,shade(fe,(.75,.6,.7)),0,360,1,0,1)
    # lava at the bottom, then the floor he walked: its height is his health
    lv=op(ot('OROCKO3A')); lt=shade(tile(lv,W,90,20),(1.5,1.2,1.0)); lt[...,3]=255; put(im,lt,0,H-90); halo(im,300,H-40,260,(150,50,10),.8)
    top=op(ot('OMETLP44')); top[...,3]=255; bx=op(ot('OIRONC93')); bx[...,3]=255; col=np.zeros((H,W,4),np.uint8); tl=tile(top,W,H,0,0); ys=[int(fy(x)) for x in range(W)]
    for x in range(W): y=ys[x]; h=H-y; col[y:,x]=tl[:h,x]; col[y:,x,3]=255
    for x in range(W):
        y=ys[x]; g_=np.linspace(1.05,.35,H-y)[:,None]; col[y:,x,:3]=(col[y:,x,:3]*g_).astype(np.uint8); col[y:y+8,x,:3]=(tile(bx,W,8,0,30)[:,x,:3]*1.5).clip(0,255); col[y:y+2,x,:3]=(255,206,150); col[y+8:y+12,x,:3]//=3
    put(im,flat(col,(0,0,0)),0,-0,1,0); put(im,col,0,0)
    # what he left behind him
    DE=[(14,'POSS','L','Common'),(44,'SPOS','L','Common'),(66,'TROO','M','Green'),(104,'SARG','N','Common'),(134,'POSS','U','Common'),(150,'HEAD','L','Common')]
    for x,sp,fr,tr in DE: a=scale(mon(sp,fr,tr),1.5); soft(im,a,x,ys[max(0,x)]+4); at(im,shade(a,(1.1,1,1)),x,ys[max(0,x)]+5)
    return im,ys
def actors(o,ys):
    X=lambda x:x+B; Y=lambda y:y+B
    # the worst thing on the map, three times its size, half out of the picture
    b=scale(mon('CYBR','E','White'),3); b=rim(shade(b,(1.0,.94,1.02)),(255,190,120),-2,2,.5); b=outline(b,(20,6,14),2); f=H-92-96*.52+12; soft(o,b,X(560),Y(f),(8,6),.5); at(o,b,X(560),Y(f))
    # him, firing
    P=crop(S.shot(MR.aim(k=.60,cls=GUN['ssg'],off=(-17,0,-4),d=(.86,-.5,.10)),height=172,yaw=-32,**K2)); P=outline(P,(10,4,8),2); mx=212; my=ys[mx]+7; soft(o,P,X(mx),Y(my),(5,5),.6); at(o,P,X(mx),Y(my))
    return P,mx,my
if __name__=='__main__':
    im,ys=scene(); o=np.zeros((H+2*B,W+2*B,3),np.uint8); o[:]=shade(tile(ot('OBKMTD04'),W+2*B,H+2*B),(.35,.3,.35))[...,:3]; o[B:B+H,B:B+W]=im
    ir=op(ot('OCHRMA44')); ir[...,3]=255; ir=shade(ir,(.80,.74,.86)); t=14
    def bar(a,x,y): a=a.copy(); a[...,3]=255; put(o,flat(a,(0,0,0)),x+3,y+3,1,.6); put(o,rim(rim(a,(255,240,230),1,1,.5),(0,0,0),-2,-2,.85),x,y)
    bar(tile(ir,W+18,t,0,2),B-9,B-9); bar(tile(np.rot90(ir).copy(),t,H+18,2,0),B-9,B-9); bar(tile(np.rot90(ir).copy(),t,H+18,2,0),B+W-5,B-9)
    P,mx,my=actors(o,ys); X=lambda x:x+B; Y=lambda y:y+B; Fx=R+'Monsters/sprites/combatfx/'
    # the shot: the gun's own fire, the ones it threw back
    fx_,fy_=mx+P.shape[1]*.5-20,my-P.shape[0]*.668
    if os.environ.get('DBG'): fin(o,'stage1.png',2); sys.exit()
    for sp,fr,tr,x,y,deg,k in (('POSS','H','Common',352,300,38,1.7),('SPOS','I','Blue',398,250,64,1.7),('TROO','J','Purple',330,338,24,1.6),('SARG','I','Red',412,324,-28,1.6)):
        a=mon(sp,fr,tr); a=mon(sp,fr,'Common') if a is None else a; a=scale(a,k); a=outline(rim(crop(turn(a,-deg)),(255,220,140),-1,1,.6),(14,4,8),1); bl=scale(crop(img(R+'Score/sprites/rscrit/%s.png'%random.choice(('RCREG0','RCRFL0','RCRGB0')))),1.6); at(o,shade(bl,(1.1,.8,.8)),X(x+16),Y(y-6),1,.5,.5); at(o,a,X(x),Y(y),1,.5,.5)
    fl=img(R+'weaponsets/GNRC_Reloaded/sprites/weapons/dbsg/%s'%'LFTFB0.png') if os.path.exists(R+'weaponsets/GNRC_Reloaded/sprites/weapons/dbsg/LFTFB0.png') else None
    e=scale(crop(img(glob.glob(Fx+'**/RSE7a0.png',recursive=True)[0])),3); halo(o,X(fx_+16),Y(fy_),120,(170,100,30),.9); glow(o,scale(crop(img(R+'Melee/sprites/rsqml/MLKRA0.png')),.62),X(fx_+22),Y(fy_),1); glow(o,e,X(fx_+30),Y(fy_),1)
    for i in range(26): 
        t_=random.random(); x=fx_+30+t_*150; y=fy_+random.uniform(-1,1)*(6+46*t_); L_=random.randint(5,14); cv2.line(o,(int(X(x)),int(Y(y))),(int(X(x+L_)),int(Y(y+(y-fy_)*L_/max(30,x-fx_)))),(255,random.randint(190,250),120),1)
    c1=crop(img(R+'Monsters/sprites/combatfx/casings/RSC1D0.png'))
    for x,y,d_ in ((mx+34,my-176,30),(mx+10,my-198,110),(mx-20,my-206,200)): at(o,scale(crop(turn(c1,d_)),.8),X(x),Y(y),1,.5,.5)
    at(o,solid('52','G',1.45,5,ramp=GOLD,deep=7,line=3),X(372),Y(196),1,.5,.5)
    # the wall under his feet: what he carried
    pl=0
    for n,num,x,w,k in (('shotgun','31',62,112,.6),('minigun','24',172,96,.58),('plasma','15',274,92,.55),('rocket','12',378,104,.55),('saw','5',482,92,.5),('bfg','2',582,88,.5)):
        a=crop(S.shot(S.parts(GR,*GUN[n]),width=w,yaw=196,pitch=-10,key=(-.4,-.8,.5),keyc=(1.6,1.4,1.2),rim=(.7,.3,-.2),rimc=(1.2,.8,.6),amb=(.52,.5,.56),gain=1.2 if n!='bfg' else .75)); a=outline(a,(8,4,8),2); y=H-68; soft(o,a,X(x),Y(y+a.shape[0]/2),(4,2),.8); at(o,a,X(x),Y(y),1,.5,.5); at(o,solid(num,'G',k,3,ramp=STEEL,side=(34,30,48),deep=3),X(x+w*.36),Y(y+16),1,.5,.5)
    # over it: his face in the metal, his blood in the glass
    pt=op(ot('OCHRMA33')); pt[...,3]=255; pw,ph=330,34; p=shade(tile(pt,pw,ph,10,14),(.62,.58,.68)); p=rim(rim(p,(255,250,240),1,1,.7),(0,0,0),-2,-2,.8); p=outline(p,(10,4,10),2); px,py=70,14; put(o,flat(p,(0,0,0)),px+4,py+5,1,.6); put(o,p,px,py)
    bw,bh=218,14; bx_,by_=px+72,py+13; g=np.zeros((bh+4,bw+4,4),np.uint8); g[...,3]=255; g[...,:3]=(16,4,8); put(o,g,bx_-2,by_-2); lq=op(ot('OHELLD01')); lq[...,3]=255; fill=int(bw*.72); lq=shade(tile(lq,fill,bh,30,20),(1.5,1.1,1.1)); lq[:3,:,:3]=np.clip(lq[:3,:,:3].astype(int)+90,0,255); lq[-3:,:,:3]//=2; put(o,lq,bx_,by_); o[by_+2:by_+4,bx_:bx_+bw]=np.clip(o[by_+2:by_+4,bx_:bx_+bw].astype(int)+60,0,255)
    hd=crop(S.shot(MR.rest(),height=360,yaw=-112,key=(-.5,-.6,.6),keyc=(1.5,1.3,1.1),rim=(.8,-.3,-.2),rimc=(1.6,.9,.7),amb=(.45,.42,.52)))
    hs=np.nonzero(hd[...,3].sum(1))[0]; cy_=None
    # the helmet out of the whole figure
    xs_=hd.shape[1]; hh=hd[24:24+74]; m_=hh[...,3]>0; cx=int(np.median(np.nonzero(m_[:40])[1])); fc=hh[:,max(0,cx-44):cx+44]; fr_=shade(tile(op(ot('OSTARC40')),84,66,0,0),(.9,.8,.9)); fr_[...,3]=255; fr_=outline(rim(fr_,(255,230,200),2,2,.7),(10,4,10),2); put(o,flat(fr_,(0,0,0)),22+4,10+5,1,.6); put(o,fr_,22,10); fc=outline(fc,(10,4,8),1); q_=fc.shape[0]-4; put(o,fc[:q_],24,1)
    at(o,solid('504','G',.62,3,ramp=BLOOD,side=(60,0,0),deep=4),px+pw-2,py+ph-2,1,.9,.4)
    k=solid('141','G',1.0,4,ramp=STEEL,side=(34,30,48),deep=6,line=2); at(o,k,W+2*B-20-0,60,1,1,1) if 0 else None
    pl=ot('OWOODF29'); p=tile(pl,W+44,50)[...,:3]; p=shade(np.dstack([p,np.full(p.shape[:2],255,np.uint8)]),(1.25,1.15,1.05)); p=rim(p,(250,190,120),0,2,.5); p=rim(p,(0,0,0),0,-3,.7); put(o,flat(p,(0,0,0)),6,H+B-31,1,.7); put(o,p,4,H+B-36)
    n=solid('INDUSTRIAL ZONE','G',.62,3,20,ramp=GOLD,deep=4); at(o,n,30,H+B-10,1,0,.5); at(o,solid('4:38','G',.62,3,ramp=STEEL,side=(34,30,48),deep=4),W+2*B-26,H+B-10,1,1,.5)
    at(o,k,36,98,1,0,0); at(o,solid('/158','G',.5,3,ramp=STEEL,side=(34,30,48),deep=3),42+k.shape[1],98+k.shape[0],1,0,1)
    fin(o,'stage1.png',2); fin(o,'3_stage.png',3)
