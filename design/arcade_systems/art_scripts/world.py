from mon import *
rs=np.random.RandomState(7)
def tex_wall(kind):
    t=np.zeros((128,128,3),float)
    if kind=='tech':
        t[:]=(96,92,88);n=rs.randint(-10,11,(64,64)).repeat(2,0).repeat(2,1)[:,:,None];t+=n
        for x in(0,64): 
            t[:,x:x+3]*=.35;t[:,x+3:x+5]*=1.35
        for y in(0,36,92): t[y:y+3]*=.4;t[y+3:y+5]*=1.3
        t[44:84,10:54]*=.45
        for i in range(10): t[47+i*4:49+i*4,14:50]*=1.9
        t[44:84,74:118]=(26,28,34)
        for yy in range(48,82,5):
            for xx in range(78,115,5):
                if rs.rand()<.55: t[yy:yy+3,xx:xx+3]=[(60,220,90),(230,60,40),(240,180,50),(70,160,240)][rs.randint(4)]
        for y in(12,112):
            for x in(10,54,74,118): t[y:y+4,x-2:x+2]*=1.7
    elif kind=='hell':
        t[:]=(120,56,44)
        for r in range(8):
            for q in range(5):
                x0=(q*32+(r%2)*16)-16;y0=r*16;v=rs.uniform(.6,1.15);t[y0+1:y0+15,max(x0+1,0):max(min(x0+31,128),0)]*=v
            t[r*16:r*16+2]*=.35
        t+=rs.randint(-14,15,(64,64)).repeat(2,0).repeat(2,1)[:,:,None]
        for r in range(8):
            for q in range(5):
                x=(q*32+(r%2)*16)%128;t[r*16:r*16+16,x:x+2]*=.4
    return np.clip(t,0,255)
def tex_floor(k):
    t=np.zeros((64,64,3),float);t[:]=(84,84,92) if k=='tech' else (92,66,58)
    t+=rs.randint(-9,10,(32,32)).repeat(2,0).repeat(2,1)[:,:,None];t[0:2]*=.4;t[:,0:2]*=.4;t[2:3]*=1.3;t[:,2:3]*=1.3
    for a in(8,54):
        for b in(8,54): t[a:a+3,b:b+3]*=.5
    return np.clip(t,0,255)
def corridor(w,h,floorc,ceilc,kind='tech',half=160,camh=52,top=132,seg=192,f=None,sky=None,gh=70,dark=.30,strength=1.25,hz=None,end=2600,door=None):
    f=f or w*.62;hz=hz or h*.46
    X,Y=np.meshgrid((np.arange(w)-w/2+.5)/f,(np.arange(h)-hz+.5)/f)
    zs=np.where(X!=0,half/np.maximum(np.abs(X),1e-4),1e9);zf=np.where(Y>0,camh/np.maximum(Y,1e-4),1e9);zc=np.where(Y<0,(top-camh)/np.maximum(-Y,1e-4),1e9)
    z=np.minimum(np.minimum(zs,zf),zc);o=np.zeros((h,w,3),float);gl=np.zeros((h,w,3),float)
    WX=X*z;WY=camh-Y*z
    side=(z==zs);fl=(z==zf);ce=(z==zc);T=tex_wall(kind);F=tex_floor(kind)
    u=(z.astype(int))%128;v=np.clip((top-WY)*128/top,0,127).astype(int);o[side]=T[v[side],u[side]]
    a=(WX.astype(int)%64);b=(np.minimum(z,1e6).astype(int)%64)
    o[fl]=F[b[fl],a[fl]];o[ce]=F[b[ce],a[ce]]*.8
    if sky is not None: o[ce]=0;gl[ce]=0
    fog=1/(1+z/900.);o*=(dark*fog)[:,:,None]
    si=(np.minimum(z,1e5)//seg).astype(int);FC=np.array([C(c) for c in floorc],float);CC=np.array([C(c) for c in ceilc],float)
    fc=FC[si%len(FC)];cc=CC[si%len(CC)]
    alb=np.zeros((h,w,1));alb[side,0]=T.mean(2)[v[side],u[side]]/110;alb[fl,0]=F.mean(2)[b[fl],a[fl]]/95;alb[ce,0]=F.mean(2)[b[ce],a[ce]]/95
    fg=1/(1+z/1500.)
    g1=np.where(side,np.clip(1-WY/gh,0,1)**1.4,0)+np.where(fl,np.clip(1-(half-np.abs(WX))/gh,0,1)**1.4*.75,0)
    g2=np.where(side,np.clip(1-(top-WY)/gh,0,1)**1.4,0)+(0 if sky is not None else np.where(ce,np.clip(1-(half-np.abs(WX))/gh,0,1)**1.4*.75,0))
    o+=(fc*(g1*fg)[:,:,None]+cc*(g2*fg)[:,:,None])*alb*strength
    line=(side&((WY<2.4)|(WY>top-2.4)));o[line]=np.where((WY<10)[:,:,None],fc,cc)[line]*fg[line][:,None]*1.15;gl[line]=o[line]
    # segment posts
    post=side&((z%seg)<9);o[post]=o[post]*.35+fc[post]*.55*fg[post][:,None];gl[post]=fc[post]*.35*fg[post][:,None]
    far=z>end;o[far]=0;gl[far]=0
    c=Cv(w,h);
    if sky is not None:
        hor=np.clip((np.arange(h)/hz),0,1)[:,None,None];S=np.array(C(sky[0]),float)*(1-hor)+np.array(C(sky[1]),float)*hor;m=(ce|far)&(Y<0);o[m]=np.broadcast_to(S,o.shape)[m]
    c.a=np.clip(o,0,255).astype(np.uint8);c.gl=np.clip(gl,0,255).astype(np.uint8)
    c.proj=lambda x,zz,y=0:(w/2+x*f/zz,hz+(camh-y)*f/zz,f/zz);c.f=f;c.half=half
    return c
def place(c,n,t,x,z,d='b',y=0,col=None,glow=0,fr=None,flip=False,sh=True,k=1.0,rim=.35):
    s=spr(n,t,d,fr);px,py,sc=c.proj(x,z,y);sc*=k
    if s is None:return
    g=1/(1+z/1400.);
    if sh:
        m=np.zeros((c.h,c.w),np.uint8);p0=c.proj(x,z,0);cv2.ellipse(m,(int(p0[0]),int(p0[1])),(max(1,int(s.shape[1]*sc*.42)),max(1,int(6*sc))),0,0,360,255,-1);c.put(m>0,0,0,'#000000',0,.55)
    tint=None
    if col: q=np.array(C(col),float)/255;tint=(1-rim)+rim*2*q
    blit(c,s,px,py+2*sc,sc,mul=.35+.8*g,tint=tint,flip=flip)
def pix(c,s,x,y,k,cols,ol,t=2,sh=0,glow=0,al='c'):
    m=big(s,k,True);w=m.shape[1]
    if al=='c':x-=w//2
    if al=='r':x-=w
    o=outline(m,t)
    if sh:c.put(o,x-t+sh,y-t+sh,'#000000',0,.8)
    c.put(o,x-t,y-t,ol);c.put(m,x,y,bands(m.shape[0],cols),glow);return x,w
