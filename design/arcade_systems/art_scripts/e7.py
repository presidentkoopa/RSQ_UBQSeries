from ex import *
import subprocess,wave,thin
W2,H2=800,600;FPS=30;DUR=18.0;N=int(FPS*DUR);rs=np.random.RandomState(11)
def hexc(h): return np.array(C(h),np.float32)
def noise(w,h,octs,seed):
    r=np.random.RandomState(seed);o=np.zeros((h,w),np.float32);a=1.
    for k in octs:
        g=r.rand(max(2,h//k),max(2,w//k)).astype(np.float32);g[:,-1]=g[:,0];o+=cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC)*a;a*=.55
    return (o-o.min())/(o.max()-o.min())
N1=noise(1600,600,(220,110,55,28,14),3);N2=noise(1600,600,(160,70,36,18,9),5)
bay=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]],np.float32)/16-.5;BAY=np.tile(bay.repeat(2,0).repeat(2,1),(75,50))
STOP=[(0,'#1a1440'),(.18,'#35307a'),(.36,'#6a4aa0'),(.52,'#b05a80'),(.68,'#f0803c'),(.84,'#ffb048'),(1,'#ffe6a0')]
LUT=np.zeros((256,3),np.uint8)
for i in range(256):
    v=i/255
    for (a,ca),(b,cb) in zip(STOP,STOP[1:]):
        if a<=v<=b: LUT[i]=(hexc(ca)*(1-(v-a)/(b-a))+hexc(cb)*(v-a)/(b-a));break
SW=400
gy,gx=np.mgrid[0:H2,0:SW].astype(np.float32)
def sky(s):
    a=np.roll(N1,-int(s*9),1)[:,:SW];b=np.roll(N2,-int(s*17)-300,1)[:,:SW]
    v=.10+.62*(gy/H2)**1.15+.5*(a-.5)+.24*(b-.5);v+=.34*np.exp(-((gx-250)/34)**2)*np.clip((gy-80)/420,0,1)
    v=np.clip(v+BAY*.05,0,1);v=np.round(v*22)/22;return LUT[(v*255).astype(np.uint8)]
# ---- our own gunner, built from plates; each plate gets its own round shading
Sx=2
def P(*p): return np.array(p,np.float32)*Sx
def limb(a,b,ta,tb):
    a=np.array(a,float);b=np.array(b,float);d=(b-a)/np.linalg.norm(b-a);n=np.array([-d[1],d[0]]);return P(a+n*ta,b+n*tb,b+d*tb*.5,b-n*tb,a-n*ta,a-d*ta*.5)
def parts(br):
    y=br
    return [('arm',limb((84,94+y),(62,132+y),12,10)),('arm',limb((62,130+y),(72,170),10,8)),
    ('pack',P((52,78+y),(82,72+y),(90,134+y),(62,138+y),(50,118+y))),('tor',P((78,90+y),(94,76+y),(128,77+y),(146,94+y),(142,128+y),(134,154),(86,154),(76,122+y))),('belt',P((84,148),(136,148),(138,158),(110,162),(82,158))),('plate',P((92,92+y),(126,92+y),(128,118+y),(108,130+y),(92,118+y))),
    ('neck',P((100,68+y),(120,68+y),(126,82+y),(96,82+y))),('head',None),('arm',limb((128,96+y),(168,102+y),14,11)),('arm',limb((164,101+y),(202,97+y),11,8)),('pad',P((112,78+y),(132,72+y),(152,84+y),(154,104+y),(138,116+y),(114,108+y))),('glove',P((198,88+y),(212,87+y),(218,95+y),(214,107+y),(200,107+y)))]
TONE={'back':.35,'front':.6,'arm':.8,'leg':.62,'pack':.55,'tor':.75,'belt':.5,'plate':1.,'neck':.4,'head':1.,'pad':1.1,'glove':.6}
def coat(s):
    def tail(x0,x1,xb0,xb1,ph,am):
        L=[];Q=[]
        for i in range(15):
            u=i/14;w=am*u*math.sin(s*2.4-u*3.2+ph);L.append((x0+(xb0-x0)*u**1.25+w,152+u*165));Q.append((x1+(xb1-x1)*u**1.1+w*.6,152+u*165))
        return P(*(L+Q[::-1]))
    return [('back',tail(88,120,22,92,0,11)),('leg',limb((122,160),(138,230),18,15)),('leg',limb((138,226),(136,330),16,15)),('front',tail(84,112,46,104,.8,8)),('front',tail(116,138,128,176,2.2,5))]
def gunner(s,glow):
    br=1.2*math.sin(s*1.5);col=np.zeros((H2,SW+60,3),np.float32);mk=np.zeros((H2,SW+60),np.uint8);L1=np.array([500.,176.])
    Y,X=np.mgrid[0:H2,0:SW+60].astype(np.float32)
    for nm,pg in coat(s)+parts(br):
        m=np.zeros_like(mk)
        if nm=='head':
            c0=(int(111*2),int((57+br)*2));cv2.ellipse(m,c0,(31,34),0,0,360,255,-1,cv2.LINE_AA);cv2.fillPoly(m,[P((104,60+br),(127,58+br),(125,72+br),(116,76+br),(104,74+br)).astype(np.int32)],255,cv2.LINE_AA)
        else: cv2.fillPoly(m,[pg.astype(np.int32)],255,cv2.LINE_AA)
        x,y,w,h=cv2.boundingRect(m);x0=max(x-4,0);y0=max(y-4,0);x1=min(x+w+4,SW+60);y1=min(y+h+4,H2);q=m[y0:y1,x0:x1]
        d=cv2.GaussianBlur(np.sqrt(cv2.distanceTransform((q>127).astype(np.uint8),cv2.DIST_L2,3)),(0,0),2.2);gx_=cv2.Sobel(d,cv2.CV_32F,1,0,ksize=3)*.42;gy_=cv2.Sobel(d,cv2.CV_32F,0,1,ksize=3)*.42;nz=1/np.sqrt(gx_**2+gy_**2+1);nx=-gx_*nz;ny=-gy_*nz
        xx_=X[y0:y1,x0:x1];yy_=Y[y0:y1,x0:x1];lx=L1[0]-xx_;ly=L1[1]-yy_;ld=np.sqrt(lx*lx+ly*ly);k1=np.clip(nx*lx/ld+ny*ly/ld,0,1)**1.9*np.clip(300/ld,0,1.35)*glow;k2=np.clip(-nx*.95+ny*-.3,0,1)**2.6;amb=.05+.07*nz
        T=TONE[nm];o=(hexc('#4a5a78')*(amb*T)[...,None]+hexc('#cfeaff')*(k1*T)[...,None]+hexc('#ff8a3c')*(k2*.75)[...,None]);lm=o.max(2,keepdims=True)+1e-3;o=np.clip(o*np.round(lm/22+.25)*22/lm,0,255)
        a=(q.astype(np.float32)/255)[...,None];e=((d<1.0)&(q>127));o[e]*=.45
        col[y0:y1,x0:x1]=col[y0:y1,x0:x1]*(1-a)+o*a;mk[y0:y1,x0:x1]=np.maximum(mk[y0:y1,x0:x1],q)
    return col,mk,br
def scarf(s,br):
    m=np.zeros((H2,SW+60),np.uint8);out=[]
    for off,ln,tw in((0,112,9),(7,92,7)):
        up=[];dn=[]
        for i in range(25):
            u=i/24;x=104-u*ln;y=76+br+off+u*18+math.sin(s*3.1-u*6+off)*11*u;t=tw*(1-u*.45)*(1-.25*math.sin(s*3.1-u*6+off+1));up.append((x,y-t/2));dn.append((x,y+t/2))
        out.append(P(*(up+dn[::-1])).astype(np.int32))
    return out
# ---- stand-in silver revolver (400-space, pointing right)
def gun(img,gl,s,br,on):
    oy=br;m=np.zeros((H2,W2),np.uint8);R=lambda *p:cv2.fillPoly(m,[P(*[(a,b+oy) for a,b in p]).astype(np.int32)],255,cv2.LINE_AA)
    R((200,82),(208,78),(246,78),(246,98),(206,98),(202,92));R((240,78),(322,78),(322,81),(319,89),(244,89));R((244,89),(306,89),(300,95),(244,95));R((203,94),(214,96),(208,124),(202,128),(190,124),(196,106));R((205,82),(198,74),(202,72),(210,79));R((314,78),(316,73),(321,73),(321,78))
    ys,xs=np.where(m>40);y0=ys.min();y1=ys.max();g=np.zeros((H2,W2,3),np.float32)
    v=((np.arange(H2)-(78+oy)*2)/(20*2.));ramp=np.interp(v,[-.3,0,.1,.28,.45,.6,.8,1,2.4],[80,150,235,175,88,120,190,90,40]).astype(np.float32);g[:]=ramp[:,None,None]*np.array([.90,.96,1.05],np.float32)
    X=np.arange(W2)[None,:];sh=np.exp(-(((X-((s*150)%900)-60)+(np.arange(H2)[:,None]-170)*.6)/13.)**2);g+=sh[...,None]*150*on
    a=(m.astype(np.float32)/255*np.clip(.25+on,0,1))[...,None];lit=.16+.84*on;img[:]=np.clip(img*(1-a)+np.clip(g*lit,0,255)*a,0,255).astype(np.uint8)
    dk=lambda p,q,c,t=1:cv2.line(img,tuple(int(v) for v in(p[0]*2,(p[1]+oy)*2)),tuple(int(v) for v in(q[0]*2,(q[1]+oy)*2)),c,t,cv2.LINE_AA)
    cy=np.zeros((H2,W2),np.uint8);cv2.rectangle(cy,(446,int((76+oy)*2)),(484,int((100+oy)*2)),255,-1);img[cy>0]=np.clip(np.interp((np.where(cy>0)[0]-(76+oy)*2)/48.,[0,.15,.3,.5,.75,1],[90,230,255,190,120,60])[:,None]*np.array([.92,.98,1.05])*lit,0,255)
    for k in range(3):
        yy=80+k*7+ (s*0);dk((226,yy),(238,yy),(50,60,80),2)
    dk((223,76),(223,100),(40,46,60),2);dk((242,76),(242,100),(40,46,60),2)
    for i in range(6): dk((250+i*9,80.5),(254+i*9,80.5),(60,70,90),2)
    cv2.ellipse(img,(int(221*2),int((102+oy)*2)),(16,12),0,0,180,tuple(int(q*lit) for q in(190,200,215)),3,cv2.LINE_AA)
    # the glow itself: cut lines of light
    e=(np.array(C('#8fe8ff'))*on).astype(int).tolist()
    for p,q in(((248,86),(316,86)),((208,88),(221,88)),((199,104),(203,116))): dk(p,q,e,3);cv2.line(gl,(int(p[0]*2),int((p[1]+oy)*2)),(int(q[0]*2),int((q[1]+oy)*2)),e,9)
    pulse=.20+.07*math.sin(s*2.0);gl[:]=np.maximum(gl,(m[...,None].astype(np.float32)/255*np.array([120,190,255])*pulse*on).astype(np.uint8))
def T(img,gl,s,x,y,k,t,sp,col,al=1.,n=None,cur=False,g=.5,ce=False,ri=False):
    if ce:x-=thin.width(s,k,t,sp)//2
    if ri:x-=thin.width(s,k,t,sp)
    m=thin.line(s,k,t,sp,n,cur);x=int(x);y=int(y);h=min(m.shape[0],H2-y);w=min(m.shape[1],W2-x)
    if h<=0 or w<=0:return
    m=m[:h,:w];q=img[y:y+h,x:x+w];c=np.array(C(col),np.float32);q[m]=(q[m]*(1-al)+c*al).astype(np.uint8);z=gl[y:y+h,x:x+w];z[m]=np.maximum(z[m],(c*g*al).astype(np.uint8))
def spin(txt,t,seed=0):
    """digits race, then lock from the left"""
    o='';j=0
    for ch in txt:
        if ch.isdigit():
            o+=ch if t>.25+j*.16 else str(int((t*31+j*7+seed)*1.0)%10);j+=1
        else:o+=ch
    return o
def bloom(img,gl):
    q=cv2.resize(gl,(W2//4,H2//4),interpolation=cv2.INTER_AREA);a=cv2.GaussianBlur(q,(0,0),2.2);b=cv2.GaussianBlur(q,(0,0),9);return cv2.add(img,cv2.resize(cv2.addWeighted(a,.75,b,1.0,0),(W2,H2)))
cyb=spr('cyber','Red',fr='A')
def boot(s):
    v=ease(s/.5);f=1-ease((s-4.0)/.6);bg=np.array([238,236,230],np.float32)*v*f;img=np.full((H2,W2,3),bg,np.float32);nav=(34,24,92);org=(255,140,20);gry=(58,56,62)
    a=min(v,f);mix_=lambda c:tuple(float(x*a) for x in c)
    # mark: a coin rolls in and stops half way inside the plate
    ap=ease((s-.3)/.4);u=min(1,max(0,(s-.8)/.75));xr=-70+440*(1-(1-u)**2);k=max(0,s-1.55);xr+=0 if u<1 else -10*math.sin(k*16)*math.exp(-k*9);rot=(xr-370)/50.
    out=np.clip(img,0,255).astype(np.uint8);bgc=tuple(float(q) for q in bg)
    if s>.75:
        c0=(int(xr),230);cv2.circle(out,c0,50,mix_(org),-1,cv2.LINE_AA);cv2.circle(out,c0,38,mix_((255,196,80)),3,cv2.LINE_AA);d=np.array([math.sin(rot),-math.cos(rot)])*20
        cv2.line(out,(int(xr-d[0]),int(230-d[1])),(int(xr+d[0]),int(230+d[1])),mix_((255,196,80)),7,cv2.LINE_AA)
    if ap>0:
        o=out.copy();pj=int(6*math.exp(-max(0,s-1.52)*10)) if s>1.52 else 0;cv2.rectangle(o,(366+pj,170),(484+pj,290),bgc,-1);cv2.rectangle(o,(372+pj,174),(482+pj,286),mix_(nav),-1);cv2.rectangle(o,(458+pj,192),(464+pj,268),mix_(org if s>1.6 else (70,58,140)),-1);out=cv2.addWeighted(o,ap,out,1-ap,0)
    z=np.zeros_like(out)
    n=int((s-2.2)/.07)
    col='#%02x%02x%02x'%tuple(int(q*f) for q in gry)
    if n>0: T(out,z,'UBQ SERIES',400,336,3.2,3,18,col,1,n,n<13,0,True)
    if s>3.0: T(out,z,spin('2026',s-3.0),400,396,1.6,2,12,col,ease((s-3)/.2),g=0,ce=True)
    return out
MENU=['INSERT COIN','PLAY STRAIGHT','MEMORY CARD','RADIO','RECORDS','OPERATOR']
SPK=[(rs.rand(),rs.rand(),rs.rand(),rs.rand()) for _ in range(60)]
def title(s):
    img=np.zeros((H2,W2,3),np.uint8);gl=np.zeros_like(img)
    op=ease((s-5.0)/.9);w=int(SW*op);S0=sky(s)
    x0=200-w//2;x1=x0+w
    if w>0: img[:,x0:x1]=S0[:,x0:x1]
    if 0<op<1: img[:,x0:x0+3]=255;img[:,max(x1-3,0):x1]=255
    red=ease((s-7.3)/.9)
    if red>0:
        k=3.55+.05*math.sin(s*1.1);h=int(cyb.shape[0]*k);ww=int(cyb.shape[1]*k);q=cv2.resize(cyb,(ww,h),interpolation=cv2.INTER_NEAREST);al=q[...,3]>0;lum=q[...,:3].max(2)/255.;X=700-ww//2;Y=70;f=np.clip(1.15-np.arange(h)/300.,0,1)[:,None]
        c=np.stack([(70+185*lum)*f,(30*lum)*f,(22*lum)*f],2)*red;yy=min(h,H2-Y);sx=max(0,X);ex=min(W2,X+ww);r=img[Y:Y+yy,sx:ex];mm=al[:yy,sx-X:ex-X];r[mm]=c[:yy,sx-X:ex-X][mm].astype(np.uint8);gl[Y:Y+yy,sx:ex][mm]=(c[:yy,sx-X:ex-X][mm]*.22).astype(np.uint8)
    fg=ease((s-5.7)/.8);on=ease((s-6.5)/.7)
    if fg>0:
        col,mk,br=gunner(s,(.05+.95*on)*(.92+.08*math.sin(s*2)));sl=int(60*(1-fg));ov=np.zeros((H2,SW+60),np.uint8)
        for j,pg in enumerate(scarf(s,br)): 
            pg=pg+np.array([-sl,0]);cv2.fillPoly(img,[pg],((176,22,40),(120,10,34))[j],cv2.LINE_AA);cv2.polylines(img,[pg[:25]],False,((255,90,70),(190,40,50))[j],2,cv2.LINE_AA)
        a=(np.roll(mk,-sl,1).astype(np.float32)/255*fg)[...,None];c=np.roll(col,-sl,1);Rg=img[:,:SW+60];Rg[:]=(Rg*(1-a)+c*a).astype(np.uint8)
        vy=int((57+br)*2);cv2.line(img,(228-sl,vy),(251-sl,vy-2),(150,255,240),4,cv2.LINE_AA);cv2.line(gl,(228-sl,vy),(251-sl,vy-2),(40,200,180),7)
        gun(img,gl,s,br,on*fg)
        for a_,b_,c_,d_ in SPK:
            u=(s*(.25+.3*c_)+a_)%1;x=420+b_*225+math.sin(u*5+d_*6)*9;y=168-u*110;r=(1-u)*on
            if r>.05: v=tuple(int(q*r) for q in(150,225,255));cv2.circle(img,(int(x),int(y)),1 if d_<.6 else 2,v,-1);gl[int(y)-1:int(y)+2,int(x)-1:int(x)+2]=np.maximum(gl[int(y)-1:int(y)+2,int(x)-1:int(x)+2],np.array(v,np.uint8)//2)
    TT='RADIANT SILVERGUN QUEST';k,t,sp=3.6,4,11;n=int((s-7.7)/.05);X=400-thin.width(TT,k,t,sp)//2;Y=284
    if n>0:
        ln=ease((s-7.6)/.7);
        for q,y0 in((X,Y),): 
            m=thin.line(TT,k,t,sp,n);z=cv2.dilate(m.astype(np.uint8),np.ones((9,9)));hh=z.shape[0];r=img[y0:y0+hh,q:q+z.shape[1]];z=z[:, :r.shape[1]];r[z>0]=(r[z>0]*.35).astype(np.uint8)
        T(img,gl,TT,X,Y,k,t,sp,'#ffffff',1,n,n<len(TT)+4,.35)
        for j in range(min(n,len(TT))):
            hot=max(0,1-(s-7.7-(j+1)*.05)/.6)
            if hot>0:T(img,gl,TT[j],X+j*thin.adv(k,sp),Y,k,t,0,'#c8f4ff',1,g=1.*hot+.3)
        wl=int(400*ln);img[328:331,400-wl:400+wl]=255;gl[328:331,400-wl:400+wl]=110
        # a light runs through the letters every few seconds
        u=(s-10.2)%3.2
        if s>10.2 and u<1.1:
            j0=u/1.1*26-1
            for j in range(23):
                h=max(0,1-abs(j-j0)/1.6)
                if h>.05:T(img,gl,TT[j],X+j*thin.adv(k,sp),Y,k,t,0,'#a8f0ff',1,g=.35+.8*h)
    if s>8.9: T(img,gl,'DOOM ARCADE VR',X+2,342,1.6,2,9,'#ffb44a',1,int((s-8.9)*30))
    if s>9.2: T(img,gl,spin('VER 3.00',s-9.2),X+thin.width(TT,k,t,sp),342,1.6,2,7,'#ff4a34',ease((s-9.2)/.2),ri=True)
    sel=0 if s<11.6 else 1 if s<12.1 else 2 if s<12.6 else 3 if s<13.1 else 2 if s<13.5 else 1 if s<13.9 else 0
    pick=s>14.6
    for j,mn in enumerate(MENU):
        t0=9.5+j*.13;nn=int((s-t0)*34)
        if nn<=0: continue
        y=394+j*25;hot=j==sel and s>10.6;dim=1 if hot or not pick else max(.15,1-ease((s-14.6)/.5)*.85)
        T(img,gl,mn,470+(10 if hot else 0),y,1.75,2,8,'#ffffff' if hot else '#8a7880',dim,nn,hot or nn<len(mn)+3,.75 if hot else .1)
        if hot: img[y+3:y+15,452:458]=(255,60,40);gl[y+3:y+15,452:458]=(255,60,40)
    if s>9.9:
        cr='04' if s>14.75 else '03';ct='CREDITS '+(spin(cr,(s-14.75)*1.3) if s>14.75 else spin(cr,s-9.9));T(img,gl,ct,W2-32,560,1.75,2,8,'#ffd24a',1,ri=True,g=.9 if 14.75<s<15.5 else .4)
        T(img,gl,spin('MAPS 1273',s-10.0,3),26,560,1.75,2,8,'#ffffff',1,g=.3)
    out=bloom(img,gl)
    f=1-ease((s-17.1)/.8);return cv2.convertScaleAbs(out,alpha=f) if f<1 else out
def frame(i):
    s=i/FPS;return boot(s) if s<4.75 else title(s)
def sound():
    sr=44100;n=int(DUR*sr);x=np.zeros(n);t=np.arange(n)/sr
    def tone(at,f,d,v,kind='sin',dec=5):
        i=int(at*sr);u=np.arange(int(d*sr))/sr;y=np.sin(2*np.pi*f*u) if kind=='sin' else np.sign(np.sin(2*np.pi*f*u)) if kind=='sq' else 2*np.abs(2*((f*u)%1)-1)-1
        y=y*np.exp(-u*dec/d)*np.clip(u*400,0,1)*v;y=y[:max(0,n-i)];x[i:i+len(y)]+=y
    def coin(at,v=.2): tone(at,1480,.09,v,'tri',2);tone(at+.07,2217,.55,v,'tri',5);tone(at+.07,4440,.3,v*.3)
    [tone(.85+j*.075,500+j*18,.04,.05,'tri') for j in range(9)];tone(1.55,2900,.25,.14);tone(1.55,120,.3,.45);tone(1.64,2700,.18,.06)
    for a,f in((2.2,392),(2.36,523.25),(2.52,659.25),(2.68,987.77)): tone(a,f,1.6,.13,'tri',5);tone(a,f*2,1.2,.05)
    def pad(a,b,fs,v):
        e=np.clip((t-a)/.8,0,1)*np.clip((b-t)/.8,0,1)
        for f in fs:
            for dt in(-.6,.5): x[:]+=v*e*np.sin(2*np.pi*(f+dt*f/220)*t+.6*np.sin(2*np.pi*f*t))
    for a,b,fs in((5.0,8.6,(73.4,110,146.8,220)),(7.8,11.2,(58.3,116.5,174.6,293.7)),(10.4,13.8,(65.4,130.8,196,329.6)),(13.0,18.4,(73.4,146.8,220,370)) ): pad(a,b,fs,.035)
    arp=[293.7,440,587.3,659.3,587.3,440];
    for j in range(46):
        a=7.6+j*.2
        if a<17: tone(a,arp[j%6]*(1 if a<10.6 else 1.122 if a<13.2 else 1.26),.45,.055,'tri',5)
    e=np.clip((t-6.5)/.7,0,1)*np.clip((17.2-t)/1,0,1);x+=e*.03*np.sin(2*np.pi*(880+30*e)*t)*(1+.4*np.sin(2*np.pi*.32*t));u=np.clip((t-6.4)/.7,0,1);g=((t>6.4)&(t<7.15));x+=g*.10*np.sin(2*np.pi*np.cumsum(200+1400*u**2)/sr);tone(7.1,70,1.0,.5)
    for j in range(23): tone(7.7+(j+1)*.05,1100+22*j,.03,.06,'sq',5)
    tone(8.9,60,.7,.4)
    for j in range(6): tone(9.5+j*.13,900,.03,.06,'sq')
    for a in(11.6,12.1,12.6,13.1,13.5,13.9): tone(a,740,.05,.09,'sq')
    coin(14.6,.26);tone(14.6,110,.8,.35)
    x=np.tanh(x*1.25)*.85;q=int(.8*sr);x[-q:]*=np.linspace(1,0,q);w=wave.open('title.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*31000).astype('<i2').tobytes());w.close()
if __name__=='__main__':
    if len(sys.argv)>1:
        q=[frame(int(k*FPS)) for k in(1.25,3.9,6.9,8.4,12.3,15.0)];cv2.imwrite('crop.png',np.vstack([np.hstack(q[a:a+2]) for a in(0,2,4)])[:,:,::-1]);sys.exit()
    sound();p=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','800x600','-r',str(FPS),'-i','-','-i','title.wav','-vf','scale=1600:1200:flags=neighbor','-c:v','libx264','-crf','15','-preset','medium','-tune','animation','-pix_fmt','yuv420p','-c:a','aac','-b:a','256k','-movflags','+faststart','-shortest','out/52_boot_and_main_menu.mp4'],stdin=subprocess.PIPE)
    for i in range(N): p.stdin.write(np.ascontiguousarray(frame(i)).tobytes())
    p.stdin.close();print(p.wait())
