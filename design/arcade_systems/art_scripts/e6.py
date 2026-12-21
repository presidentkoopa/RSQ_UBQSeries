from ex import *
import subprocess,wave,thin
FPS=30;DUR=14.0;N=int(FPS*DUR)
pr=PROF['Hellfire'];base=corridor(W,H,pr[0],pr[1],'hell',hz=H*.5,end=1500)
rs=np.random.RandomState(7)
RED='#ff2a1a';WHT='#fff4ec';BLU='#2a6cff';DIM='#c06a58'
# wall of the word, bent round you
row=np.zeros((11,176),bool);q=thin.line('WARNING',1,1,14,cursor=True);row[:min(11,q.shape[0]),4:4+q.shape[1]]=q[:11,:172]
yy,xx=np.mgrid[0:H,0:W];ang=np.arctan2(xx-W/2,230.);dist=np.cos(ang);U=((ang*350)+3520+88).astype(int)%176
def wallmask(sc): return row[((yy-H/2)*dist+4400+sc).astype(int)%11,U]
def ring(cx,cy,R,rot,op):
    """our own dial: three broken arcs, ticks and four claws, turning against each other"""
    m=np.zeros((H,W),np.uint8)
    def arc(r,a,b,t,v):
        cv2.ellipse(m,(cx,cy),(int(r),int(r)),0,a,b,v,t)
    for k in range(4):
        a=k*90
        arc(R,a+rot+6,a+rot+84,1,150);arc(R*.94,a-rot*1.4+10,a-rot*1.4+58,5,235);arc(R*.94,a-rot*1.4+62,a-rot*1.4+70,5,110)
        arc(R*.80,a+rot*2+4,a+rot*2+40,1,150);arc(R*.72,a+rot*2+50,a+rot*2+86,1,120)
        th=math.radians(a+45+rot*.5);r0=R*(1.05+.25*op);c0=(cx+math.cos(th)*r0,cy+math.sin(th)*r0);tip=(cx+math.cos(th)*(r0-R*.13),cy+math.sin(th)*(r0-R*.13));n=(-math.sin(th),math.cos(th))
        cv2.fillPoly(m,[np.array([[c0[0]+n[0]*R*.07,c0[1]+n[1]*R*.07],[c0[0]-n[0]*R*.07,c0[1]-n[1]*R*.07],tip],int)],220)
    for i in range(72):
        th=math.radians(i*5-rot);r1=R*(.86 if i%6 else .83);cv2.line(m,(int(cx+math.cos(th)*r1),int(cy+math.sin(th)*r1)),(int(cx+math.cos(th)*R*.885),int(cy+math.sin(th)*R*.885)),90 if i%6 else 200,1)
    return m
def tint(c,m,col,al=1.,glow=.5):
    k=(m.astype(np.float32)/255*al)[:,:,None];C0=np.array(C(col),np.float32);c.a=np.clip(c.a*(1-k)+C0*k,0,255).astype(np.uint8);c.gl=np.clip(c.gl+C0*k*glow,0,255).astype(np.uint8)
def T(c,s,x,y,k=1,t=1,sp=5,col=WHT,al=1.,n=None,cur=False,gl=.45,center=False):
    if center:x=x-thin.width(s,k,t,sp)//2
    c.put(thin.line(s,k,t,sp,n,cur),int(x),int(y),col,gl*al,al)
dash=(rs.rand(W*3)<.62).repeat(4)
def scan(c,y,p,al):  # a line that draws itself from the middle, with a row of dashes running under it
    w=int(W/2*p);c.rect(W//2-w,y,w*2,1,RED,al,.6*al)
def dashes(c,y,x0,x1,off,al):
    for x in range(x0,x1):
        if dash[(x+off)%len(dash)]: c.rect(x,y,1,1,RED,al,.25*al)
L=[(5.0,'DATA LOADED',24,'d'),(5.8,'A BIG ONE HAS ARRIVED.',62,'w'),(7.2,'BE ATTITUDE FOR GAINS...',146,'w'),(8.4,'1:BREAK MANY ROCKETS',176,'t'),(9.3,'2:AWAKE LEFT HAND',200,'t'),(10.2,'3:WAVE TO IT',224,'t')]
NAME='CYBERDEMON'
def frame(i):
    s=i/FPS;c=Cv(W,H);dark=1-.86*ease((s-1)/.5)+.86*ease((s-11.9)/.8);c.a=(base.a*dark).astype(np.uint8);c.gl=(base.gl*dark).astype(np.uint8);c.proj=base.proj;c.f=base.f;c.half=base.half
    if s<1.15:
        for n,tr,x,z in(('imp','Red',-70,330),('demon','Yellow',55,420)): place(c,n,tr,x,z-s*30,fr='ABCD'[int(s*7)%4])
    st=ease((s-.95)/.3)*(1-ease((s-1.75)/.7))
    if st>0:
        no=rs.randint(0,4,(H//2,W)).repeat(2,0)[:H];r=np.hypot((xx-W/2)/1.35,yy-H/2);k=np.clip(1.25-r/95,0,1)[:,:,None]
        a=np.array([[10,2,14],[70,6,40],[150,20,30],[40,10,90]],np.float32)[no];b=np.array([[255,150,90],[255,220,170],[255,90,60],[255,255,230]],np.float32)[no];c.a=np.clip(c.a*(1-st)+(a*(1-k)+b*k)*st*.85,0,255).astype(np.uint8);c.gl=(c.gl*(1-st)).astype(np.uint8)
    out=1-ease((s-11.6)/.7)
    wv=ease((s-1.5)/.7)*out
    if wv>0:
        red=ease((s-1.7)/1.2);col=np.array(C(BLU),np.float32)*(1-red)+np.array([225,14,14],np.float32)*red;m=wallmask(-s*30);r=np.hypot((xx-W/2)/1.35,(yy-H/2))
        k=((.62 if s<4.6 else .62-.27*ease((s-4.6)/.5))*wv*np.clip(.25+r/190,0,1)*m).astype(np.float32)[:,:,None];c.a=np.clip(c.a*(1-k)+col*k,0,255).astype(np.uint8)
    # dial
    dv=ease((s-1.9)/.3)
    if dv>0 and s<12.7:
        z=1+2.2*(1-ease((s-1.9)/.9));mv=ease((s-4.6)/.6);op=ease((s-11.6)/1.0);R=(112*(1-mv)+132*mv)*z*(1+1.6*op);tint(c,ring(W//2,H//2,R,18*math.sin(s*.55)+s*7+70*(1-ease((s-1.9)/1.0)),op),'#ff5a3a' if mv<.5 else '#c02818',dv*(1-.55*mv)*(1-op),.35)
    # big readout
    bw=ease((s-2.2)/.2)*(1-ease((s-4.5)/.3))
    if bw>0:
        c.rect(0,112,W,62,'#000000',.82*bw);p=ease((s-2.1)/.5);scan(c,111,p,bw);scan(c,174,p,bw);dashes(c,178,int(W/2-W/2*p),int(W/2+W/2*p),int(s*60),bw*.8);dashes(c,107,int(W/2-W/2*p),int(W/2+W/2*p),-int(s*60),bw*.8)
        n=int((s-2.3)/.12);k,t,sp=3.4,3,26;x=(W-(7*thin.adv(k,sp)+int(6*k)+t))//2
        msk=thin.line('WARNING',k,t,sp,n,True)
        c.put(msk,x,128,WHT,.8*bw,bw)
        # each letter lights up in turn and settles
        for j in range(min(n,7)):
            hot=max(0,1-(s-2.3-(j+1)*.12)/.5)
            if hot>0: g=thin.glyph('WARNING'[j],k,t);c.put(g,x+j*thin.adv(k,sp),128,'#ffffff',1.2*hot,hot)
        nr=ease((s-3.4)/.15)*(1-ease((s-4.5)/.3))
        if nr>0: w=thin.width('NO REFUGE',1,1,9);c.rect(W//2-w//2-8,186,w+16,18,'#000000',.85*nr);T(c,'NO REFUGE',W//2,190,1,1,9,RED,nr,n=int((s-3.4)*22),gl=.7,center=True)
    tv=ease((s-4.7)/.25)*(1-ease((s-11.5)/.4))
    if tv>0:
        c.rect(0,0,W,H,'#000000',.55*tv);scan(c,44,ease((s-4.8)/.5),tv);scan(c,136,ease((s-7.0)/.4),tv*(s>7));dashes(c,48,30,370,int(s*50),tv*.7)
        T(c,'WARNING',42,24,1,1,8,RED,tv,cur=True)
        for t0,tx,y,kd in L:
            n=int((s-t0)*26)
            if n<=0: continue
            last=n<=len(tx)+6
            if kd=='d':
                T(c,tx,232,y,1,1,5,WHT,tv,n=n,cur=last)
            elif kd=='t': T(c,tx,66,y,1.4,1,4,WHT,tv,n=n,cur=last,gl=.55)
            else: T(c,tx,W//2,y,1,1,5,WHT,tv,n=n,cur=last,center=True)
        n=int((s-6.5)/.045)
        if n>0: T(c,NAME,W//2,88,3,2,9,'#ff4a34',tv,n=n,cur=n<14,gl=.8,center=True)
    b=ease((s-11.7)/1.5)
    if b>0: k=.6+.75*b;blit(c,spr('cyber','Red',fr='ABCD'[int(s*4)%4]),200,240+24*b,k,mul=.12+.95*b,ol=('#000000',2))
    return c.out(None,2,.6)
def sound():
    sr=44100;n=int(DUR*sr);x=np.zeros(n);t=np.arange(n)/sr
    x+=(.05*np.sin(2*np.pi*55*t)+.03*np.sign(np.sin(2*np.pi*110*t))*(np.sin(2*np.pi*4*t)>0))*(t<1.0)
    e=np.clip((t-.95)/.05,0,1)*np.clip((2.3-t)/.6,0,1);x+=np.repeat(rs.rand(n//6+1)*2-1,6)[:n]*.15*e
    for k,a in((1,.15),(1.5,.07),(2.01,.04)):
        cyc=((t-2.2)%1.2)/1.2;f=(410+350*np.minimum(cyc/.6,1)**.7-300*np.clip((cyc-.6)/.4,0,1))*k;ph=2*np.pi*np.cumsum(f)/sr;g=((t>2.2)&(t<11.7));x+=np.tanh(3*np.sin(ph))*a*g*np.where(t<4.7,1,.28)*np.clip((t-2.2)*8,0,1)*np.clip((11.7-t)*3,0,1)
    x+=.05*np.sin(2*np.pi*41*t)*((t>4.6)&(t<11.8))
    def hit(at,f0,f1,d,v,noise=.0):
        i=int(at*sr);u=np.arange(int(d*sr))/sr;ph=2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-u*26))/sr;y=np.sin(ph)*np.exp(-u*4/d)*v+(rs.rand(len(u))*2-1)*noise*np.exp(-u*14);y=y[:max(0,n-i)];x[i:i+len(y)]+=y
    def tick(at,f,v=.08):
        i=int(at*sr);u=np.arange(int(.02*sr))/sr;x[i:i+len(u)]+=np.sign(np.sin(2*np.pi*f*u))*v*np.exp(-u*110)
    for j in range(7): hit(2.42+j*.12,200,60,.25,.28,.05);tick(2.42+j*.12,1500,.12)
    hit(3.4,120,45,.6,.5,.1);hit(4.7,150,40,.5,.35,.06);hit(6.5,140,38,1.0,.55,.12)
    for t0,tx,y,kd in L:
        for j,ch in enumerate(tx):
            if ch!=' ': tick(t0+(j+1)/26,1480 if kd=='t' else 1040)
    for j in range(10): tick(6.5+j*.045,700,.1)
    for k in range(6): hit(11.8+k*.36,88,30,.34,.35+.05*k,.1)
    x=np.tanh(x*1.2)*.85;q=int(.4*sr);x[-q:]*=np.linspace(1,0,q);w=wave.open('warn.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*31000).astype('<i2').tobytes());w.close()
if __name__=='__main__':
    if len(sys.argv)>1:
        q=[frame(int(k*FPS)) for k in(1.4,2.75,4.0,6.9,8.2,11.2,12.0,13.4)];cv2.imwrite('crop.png',np.vstack([np.hstack([cv2.resize(z,(600,450),interpolation=cv2.INTER_AREA) for z in q[a:a+2]]) for a in(0,2,4,6)])[:,:,::-1]);sys.exit()
    sound();F0=['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','800x600','-r',str(FPS),'-i','-','-i','warn.wav','-vf','scale=1600:1200:flags=neighbor','-c:v','libx264','-crf','15','-preset','medium','-tune','animation','-pix_fmt','yuv420p','-c:a','aac','-b:a','256k','-movflags','+faststart','-shortest','out/50_WARNING_no_refuge.mp4']
    p=subprocess.Popen(F0,stdin=subprocess.PIPE)
    for i in range(N): p.stdin.write(frame(i).tobytes())
    p.stdin.close();print(p.wait())
