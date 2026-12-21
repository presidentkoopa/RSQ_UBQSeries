from s1 import *
B='/home/claude/presidentkoopa/rsq_ubqseries/design/mockups/arcade_language/src/bg/'
A1=cv2.imread(B+'R1/f00038.jpg')[:,:,::-1].copy();A2=cv2.imread(B+'R3/f00018.jpg')[:,:,::-1].copy()
d=np.abs(A1.astype(int)-A2.astype(int)).max(2);m=(d<14).astype(np.uint8)
roi=np.zeros_like(m);cv2.fillPoly(roi,[np.array([[572,555],[640,545],[660,600],[960,690],[960,960],[655,960],[655,880],[690,740],[640,735],[588,640]],np.int32)],1)
m&=roi;m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8));n,l,st,_=cv2.connectedComponentsWithStats(m);k=1+np.argmax(st[1:,4]);GUN=(l==k).astype(np.uint8)
inv=1-GUN;n,l,st,_=cv2.connectedComponentsWithStats(inv)
for i in range(1,n):
    if st[i,4]<900: GUN[l==i]=1
K=2
def up(a): return cv2.resize(a,None,fx=K,fy=K,interpolation=cv2.INTER_NEAREST)
def warp(cv,quad,size,ss=6):
    a=cv2.resize(cv.a,None,fx=ss,fy=ss,interpolation=cv2.INTER_NEAREST);h,w=a.shape[:2]
    H=cv2.getPerspectiveTransform(np.float32([[0,0],[w,0],[w,h],[0,h]]),np.float32(quad)*K)
    o=cv2.warpPerspective(a,H,size,flags=cv2.INTER_AREA);al=cv2.warpPerspective(np.full((h,w),255,np.uint8),H,size,flags=cv2.INTER_LINEAR)
    gl=cv2.warpPerspective(cv2.resize(cv.gl,None,fx=ss,fy=ss,interpolation=cv2.INTER_NEAREST),H,size)
    return o,al,gl
def wrap(t,n):
    ln=[];q=''
    for w in t.upper().split():
        if len(q+' '+w)>n and q: ln.append(q);q=w
        else:q=(q+' '+w).strip()
    return ln+[q]
def card(z,side,colr=None):
    m=N[z]['m'];col=MC[m['motif']];c=Cv(150,200,'#030b16')
    c.rect(0,0,150,18,AM);c.text(side,75,5,'#02080f',al='c')
    c.text('ZONE',8,26,AM);c.text(z,8,37,RED,5,smooth=True,glow=.7);c.text(m['motif'],142,26,col,al='r');c.text('STAGE 4',142,38,'#8098a8',al='r')
    if m['boss']: c.text('%d HEAVY'%m['boss'],142,50,RED,al='r')
    c.rect(6,80,138,66,'#01050c');f=drawmap(c,m,(10,83,130,60),col,dim(col,.3),.8)
    for p in m['mons']: q=f(p);c.rect(q[0],q[1],1,1,RED,1,.7)
    y=152
    for q in wrap(m['title'],17): c.text(q,8,y,W);y+=10
    for a,b in(('HOSTILES',m['mon']),('HP',format(m['hp'],','))): c.text(a,8,y+4,'#6a8898');c.text(b,142,y+4,W,al='r');y+=11
    c.box(0,0,150,200,AM,2,.9);return c
def secret():
    c=Cv(90,120,'#14041a');c.box(0,0,90,120,'#ff60e0',2,1);c.text('?',45,18,'#ff60e0',7,'c',smooth=True,glow=1);c.text('SECRET',45,82,W,al='c');c.text('EXIT FOUND',45,94,'#ff90f0',al='c');c.text('LANE X',45,106,'#a040a0',al='c');return c
def comp(bg,layers,path,shade=.42,tint=(.75,.95,1.1),floor=[],over=None):
    b=up(bg).astype(np.float32);b=b*shade*np.array(tint);H,WW=b.shape[:2]
    for (x,y,rx,ry,col,s) in floor:
        yy,xx=np.mgrid[0:H,0:WW].astype(np.float32);g_=np.exp(-(((xx/K-x)/rx)**2+((yy/K-y)/ry)**2));b+=g_[:,:,None]*np.array(C(col))*s
    out=b;G_=np.zeros((H,WW,3),np.float32)
    for (o,al,gl,alpha,add) in layers:
        a=(al/255.)[:,:,None]*alpha
        out=out+o*a if add else out*(1-a)+o*a
        G_=G_*(1-(0 if add else 1)*a)+gl*a
    g8=np.clip(G_,0,255).astype(np.uint8);sm=cv2.resize(g8,None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA)
    bl=cv2.resize(cv2.GaussianBlur(sm,(0,0),3).astype(np.float32)+cv2.GaussianBlur(sm,(0,0),11).astype(np.float32)*.9,(WW,H))
    out=out+bl*.9
    gm=cv2.GaussianBlur(up(GUN).astype(np.float32),(0,0),1.0)[:,:,None];gun=up(bg).astype(np.float32)*.85*np.array(tint)+bl*.10
    out=out*(1-gm)+gun*gm
    if over is not None:
        o=cv2.resize(over.out(None,1,.9),(WW,H),interpolation=cv2.INTER_NEAREST).astype(np.float32);out=np.maximum(out,o)
    out=np.clip(out,0,255).astype(np.uint8);cv2.imwrite(path,out[:,:,::-1]);return out
S=(960*K,960*K)
def fork():
    L=warp(card('H','< TAKE LEFT'),[(20,150),(322,218),(322,612),(20,704)],S)
    R_=warp(card('I','TAKE RIGHT >'),[(638,218),(940,150),(940,704),(638,612)],S)
    X=warp(secret(),[(417,300),(543,300),(543,468),(417,468)],S)
    def poles():
        c=Cv(960,960);
        for x,y in((36,740),(306,634),(654,634),(924,740)): c.rect(x-3,y,6,26,'#5a5068')
        return c
    ov=Cv(320,320);ov.text('SELECT ROUTE',160,18,AM,2,'c',smooth=True,glow=.9);seg7(ov,'0',146,42,12);seg7(ov,'7',163,42,12)
    comp(A1,[X+(1,False),L+(1,False),R_+(1,False)],'out/04_the_fork_in_world.png',.36,floor=[(170,740,170,60,'#ffb83c',.55),(480,500,80,24,'#ff60e0',.6)],over=ov)
def warn():
    z='O';m=N[z]['m']
    def band(txt,n=3):
        c=Cv(420,20,'#c01810');
        for x in range(-20,440,14):
            P=np.array([[x,0],[x+7,0],[x+1,4],[x-6,4]],np.int32)
            for dy in(0,16): q=np.zeros((20,420),np.uint8);cv2.fillPoly(q,[P+[0,dy]],255);c.put(q>0,0,0,'#ffc030')
        c.text((txt+'   ')*6,-30,6,'#fff0d0',glow=.6);c.gl=np.maximum(c.gl,(c.a*.35).astype(np.uint8));return c
    t=warp(band('ALERT  ZONE O'),[(-60,120),(1020,120),(1020,176),(-60,176)],S);b_=warp(band('HEAVY UNITS ON SITE'),[(-60,610),(1020,610),(1020,666),(-60,666)],S)
    far1=warp(band('ALERT'),[(388,402),(634,402),(634,416),(388,416)],S);lw=warp(band('ALERT  ZONE O'),[(82,250),(385,382),(385,398),(82,300)],S);rw=warp(band('ALERT  ZONE O'),[(637,382),(916,262),(916,308),(637,398)],S)
    c=Cv(300,120)
    c.text('ZONE O',150,2,'#ff4a30',4,'c',smooth=True,glow=.8);c.text('AN END TO DARKNESS',150,42,'#fff0d0',2,'c',glow=.4)
    c.text('301 HOSTILES.  78,880 HP.',150,66,AM,al='c',glow=.3);c.text('6 HEAVY UNITS.  12 SECRETS.',150,79,AM,al='c',glow=.3);c.text('THIS IS THE HARD LANE. YOU PICKED IT.',150,93,'#ff9080',al='c')
    # additive glass plane: alpha from brightness
    T=warp(c,[(180,186),(780,186),(780,426),(180,426)],S)
    comp(A2,[far1+(.8,False),(T[0],T[1],T[2],1,True),t+(.93,False),b_+(.9,False)],'out/05_warning_in_stereo.png',.42,(1.25,.62,.55),floor=[(480,700,420,90,'#ff3018',.35)])
if __name__=='__main__': fork();warn()
