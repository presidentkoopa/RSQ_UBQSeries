from kit import *
random.seed(4); W,H=640,480; B=26
def warp(a,dst,W_,H_): 
    h,w=a.shape[:2]; M=cv2.getPerspectiveTransform(np.float32([[0,0],[w,0],[w,h],[0,h]]),np.float32(dst)); return cv2.warpPerspective(a,M,(W_,H_),flags=cv2.INTER_LINEAR)
KEY=dict(key=(-.25,-.85,.5),keyc=(1.75,1.5,1.15),rim=(.6,.5,-.1),rimc=(.5,.8,1.6),amb=(.42,.40,.48))
def g(n,w,yaw,pit,deg=0,gain=1.2): 
    a=crop(S.shot(S.parts(GR,*GUN[n]),width=w,yaw=yaw,pitch=pit,gain=gain,**KEY)); return crop(turn(a,deg)) if deg else a
def shadow(im,a,x,y,dx,dy,al=.6,bl=7,sq=1.0):
    s=flat(a,(0,0,0)); s=cv2.resize(s,(s.shape[1],max(1,int(s.shape[0]*sq))),interpolation=cv2.INTER_NEAREST); s=cv2.copyMakeBorder(s,12,12,12,12,cv2.BORDER_CONSTANT); s=cv2.GaussianBlur(s,(bl,bl),0); at(im,s,x+dx,y+dy,al,.5,.5)
def scene():
    im=np.zeros((H,W,3),np.uint8)
    # the wall: planks with iron straps, dark at the edges
    w=ot('OWOODF38'); wl=scale(tile(w,W//2,160),2); wl=wl[:340,:W]; 
    if wl.shape[2]==3: wl=np.dstack([wl,np.full(wl.shape[:2],255,np.uint8)])
    put(im,shade(wl,(1.15,.95,.85)),0,0)
    yy,xx=np.mgrid[0:H,0:W]; lamp=1.55*np.exp(-(((xx-330)/300.)**2+((yy-120)/190.)**2))+.22; dark(im,lamp)
    for dx in range(3): halo(im,(130,330,530)[dx],0,190,(90,62,26),.55)
    # a row of heads, each on its own shield, with how many
    HD=[('CYBR','White',1),('SARG','Common',12),('SPOS','Common',21),('TROO','Common',27),('POSS','Common',32),('SKUL','Common',9),('HEAD','Common',7),('BOSS','Common',1)]
    BX=ot('OWOODE29')
    for i,(sp,tr,n) in enumerate(HD):
        x=48+i*78; y=270+(5 if i%2 else -3); big=2 if sp in('POSS','SPOS','TROO') else (1.55 if sp in ('SARG','BOSS') else 1.25); a=crop(mon(sp,{'HEAD':'D','SKUL':'D','SARG':'G','TROO':'A','CYBR':'E','BOSS':'H'}.get(sp,'E'),tr))
        if sp not in('HEAD','SKUL'): a=a[:int(a.shape[0]*(.40 if sp!='SARG' else .5))]; a=crop(a)
        k=62/a.shape[1] if a.shape[1]*big>66 else big
        a=cv2.resize(a,None,fx=k,fy=k,interpolation=cv2.INTER_NEAREST)
        sh=np.zeros((78,66,4),np.uint8); pts=np.array([[4,6],[33,0],[62,6],[60,46],[33,76],[6,46]]); m=np.zeros((78,66),np.uint8); cv2.fillPoly(m,[pts],1); tx=tile(BX,66,78,i*37,0)[...,:3]; sh[...,:3]=tx; sh[...,3]=m*255; sh=shade(sh,(.95,.72,.55)); sh=rim(rim(sh,(255,214,150),2,2,.55),(20,8,4),-2,-2,.8); sh=outline(sh,(14,6,4),2)
        shadow(im,sh,x,y,5,7,.7,9); at(im,sh,x,y,1,.5,.5); a=shade(a,(1.15,1.08,1.0)); a=outline(a,(10,4,6),1); shadow(im,a,x,y-4,4,6,.55,5); at(im,a,x,y+12-(4 if sp in('HEAD','SKUL') else 0),1,.5,.92 if sp not in('HEAD','SKUL') else .8)
        nw=solid(str(n),'G',.5,3,ramp=STEEL if tr=='Common' else GOLD,side=(34,30,48) if tr=='Common' else (80,20,4),deep=3); at(im,nw,x+16,y+32,1,.5,.5)
    # the bench: planks going away from him
    pk=ot('OWOODE14'); pk=pk if pk.shape[2]==4 else np.dstack([pk,np.full(pk.shape[:2],255,np.uint8)]); pk=np.rot90(pk).copy(); big=tile(pk,1100,420); big[...,3]=255; top=316
    be=warp(big,[[40,top],[600,top],[W+170,H-34],[-170,H-34]],W,H); be=shade(be,(.92,.70,.52)); put(im,be,0,0)
    yy2=np.clip((yy-top)/(H-34-top),0,1); l=np.where(yy>=top,.62+.55*np.exp(-(((xx-330)/330.)**2+((yy2-.45)/.7)**2)),1); dark(im,l); im[top:top+3]=(im[top:top+3]*.35).astype(np.uint8); 
    e=cv2.GaussianBlur((np.where((yy>top-26)&(yy<top),.55,0)).astype(np.float32),(1,21),0); dark(im,1-e)
    # blood that dried in it
    for f,x,y,k in (('RCRFD0',150,372,3),('RCREG0',500,418,3),('RCRFL0',330,350,3)):
        a=crop(img(R+'Score/sprites/rscrit/%s.png'%f)); a=scale(a,k); a=cv2.resize(a,(int(a.shape[1]*1.3),int(a.shape[0]*.45)),interpolation=cv2.INTER_NEAREST); at(im,shade(a,(.45,.4,.4)),x,y,.75,.5,.5)
    # lying on it
    NU=[]
    def lie(n,w,x,y,yaw,pit,deg,num,nx,ny,k=.62,gain=1.2):
        a=g(n,w,yaw,pit,deg,gain); a=outline(a,(10,6,8),1); shadow(im,a,x,y,6,12,.75,9); shadow(im,a,x,y,2,5,.6,3); at(im,a,x,y,1,.5,.5); NU.append((num,nx,ny,k))
    lie('rifle',210,470,352,186,-62,-7,'0',0,-99) if 0 else None
    lie('plasma',196,520,350,190,-38,9,'15',604,370,.55)
    lie('rocket',214,322,344,176,-40,-5,'12',400,364,.55)
    lie('minigun',206,112,360,166,-34,6,'24',192,382,.68)
    lie('bfg',168,548,414,170,-36,-8,'2',612,430,.5,.55)
    lie('saw',178,436,412,186,-34,7,'5',476,432,.5,1.05)
    lie('shotgun',240,138,420,178,-34,5,'31',206,428,.68)
    ar=scale(patch('ARM1A0'),2.8); ar=shade(ar,(1.1,1.1,1.1)); s_=img(R+'Score/sprites/rscrit/RCRGB0.png'); s_=crop(s_); bl=scale(crop(img(R+'Score/sprites/rscrit/RCRFD0.png')),2.6); bl=cv2.resize(bl,(int(bl.shape[1]*1.25),int(bl.shape[0]*.6)),interpolation=cv2.INTER_NEAREST); at(im,shade(bl,(.75,.5,.5)),288,428,1,.5,.5)
    ar=outline(turn(ar,-10),(8,4,6),1); shadow(im,ar,300,408,4,8,.7,7); at(im,ar,300,408,1,.5,.5); sp_=scale(crop(img(R+'Score/sprites/rscrit/RCREG0.png')),1.4); at(im,shade(sp_,(.9,.6,.6)),304,408,1,.5,.5)
    c1=crop(img(R+'Monsters/sprites/combatfx/casings/RSC1D0.png')); c0=crop(img(R+'Monsters/sprites/combatfx/casings/RSC0A0.png'))
    for i in range(34):
        a=c1 if random.random()<.7 else c0; r_=random.random(); x=random.gauss(268,26) if r_<.55 else random.uniform(30,620); y=370+abs(random.gauss(0,9)) if r_<.55 else 384+random.random()*50
        if r_>=.55 and 236<x<352: continue; a=crop(turn(a,random.uniform(0,360))); q=.75+.4*(y-380)/70; shadow(im,a,x,y,2,4,.6,3); at(im,shade(a,(q,q,q)),x,y,1,.5,.5)
    at(im,solid('504','G',.72,3,ramp=BLOOD,side=(60,0,0),deep=4),306,425,1,.5,.5)
    for num,nx,ny,k in NU: at(im,solid(num,'G',k,3,ramp=STEEL,side=(34,30,48),deep=3),nx,ny,1,.5,.5)
    return im
if __name__=='__main__':
    im=scene(); o=np.zeros((H+2*B,W+2*B,3),np.uint8); o[:]=shade(tile(ot('OBKMTD04'),W+2*B,H+2*B),(.35,.3,.35))[...,:3]; o[B:B+H,B:B+W]=im
    ir=ot('OIRONC93'); ir=shade(ir if ir.shape[2]==4 else np.dstack([ir,np.full(ir.shape[:2],255,np.uint8)]),(1.35,1.2,1.1)); ir[...,3]=255; t=16
    def bar(a,x,y): a=a.copy(); a[...,3]=255; put(o,flat(a,(0,0,0)),x+3,y+3,1,.6); put(o,rim(rim(a,(240,200,150),1,1,.5),(0,0,0),-2,-2,.85),x,y)
    bar(tile(ir,W+20,t,0,4),B-10,B-10); bar(tile(np.rot90(ir).copy(),t,H+20,4,0),B-10,B-10); bar(tile(np.rot90(ir).copy(),t,H+20,4,0),B+W-6,B-10)
    # the gun that did the most, on chains, too big for the frame
    G=g('ssg',640,152,-10,3,1.35); G=outline(G,(12,6,8),2); gx,gy=(W+2*B)/2+8,148
    ch=ot('OCHANB01'); ch=np.rot90(ch) if ch.shape[1]>ch.shape[0] else ch
    def chain(x,y0,y1):
        c=scale(tile(ch,ch.shape[1],(y1-y0)//2+1),2); c=shade(c,(2.0,1.8,1.6)); put(o,flat(c,(0,0,0)),x+7,y0+6,1,.5); put(o,c,x,y0)
    s=cv2.GaussianBlur(cv2.copyMakeBorder(flat(G,(0,0,0)),20,20,20,20,cv2.BORDER_CONSTANT),(21,21),0); at(o,s,gx+10,gy+30,.75,.5,.5)
    chain(206,0,150); chain(470,0,136); at(o,G,gx,gy,1,.5,.5)
    for x,y in ((206,150),(470,132)):
        c=scale(tile(ch,ch.shape[1],12),2); 
    pl=ot('OWOODF29'); p=tile(pl,W+44,50)[...,:3]; p=shade(np.dstack([p,np.full(p.shape[:2],255,np.uint8)]),(1.25,1.15,1.05)); p=rim(p,(250,190,120),0,2,.5); p=rim(p,(0,0,0),0,-3,.7); put(o,flat(p,(0,0,0)),6,H+B-31,1,.7); put(o,p,4,H+B-36)
    n=solid('INDUSTRIAL ZONE','G',.62,3,20,ramp=GOLD,deep=4); at(o,n,30,H+B-10,1,0,.5); at(o,solid('4:38','G',.62,3,ramp=STEEL,side=(34,30,48),deep=4),W+2*B-26,H+B-10,1,1,.5)
    at(o,solid('52','G',1.75,6,ramp=GOLD,deep=8,line=3),W+2*B-12,196,1,1,.5)
    # his armor on a nail, with what it took
    ar=patch('ARM2A0') if 'ARM2A0' in L else None
    k=solid('141','G',1.1,4,ramp=STEEL,side=(34,30,48),deep=6,line=2); at(o,k,18,14,1,0,0); at(o,solid('/158','G',.5,3,ramp=STEEL,side=(34,30,48),deep=3),24+k.shape[1],14+k.shape[0],1,0,1)
    fin(o,'bench1.png',2); fin(o,'2_bench.png',3)
