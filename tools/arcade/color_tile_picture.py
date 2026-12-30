# A drawing of the color tile game: the board floating in the arcade's neon world. Painter's order, one picture for color and one for light.
import numpy as np,math,random,glob,os
from PIL import Image,ImageDraw,ImageFont
from scipy import ndimage as nd
W,H=1920,1200; Q=2; w,h=W*Q,H*Q; R='D:/DOOMWORK/RSQ_UBQSeries-main/MonsterRecolour/rsrecolour/'
rnd=random.Random(7); rg=np.random.default_rng(7)
CX,CY,CZ=40.,-330.,330.; P=math.radians(15.5); F=1.02*h*.80
def pr(x,y,z):
    x-=CX;y-=CY;z-=CZ; d=y*math.cos(P)-z*math.sin(P); u=y*math.sin(P)+z*math.cos(P); d=max(d,1); return (w/2+F*x/d,h/2-F*u/d,d)
C7=dict(red=(255,45,40),orange=(255,135,20),yellow=(255,215,30),green=(60,240,60),cyan=(30,235,245),blue=(45,105,255),violet=(185,60,255))
# ---- sky, sun, land
yy,xx=np.mgrid[0:h,0:w].astype(np.float32); dx=(xx-w/2)/F; dz=-(yy-h/2)/F
vy=math.cos(P)+dz*math.sin(P); vz=-math.sin(P)+dz*math.cos(P); el=np.degrees(np.arctan2(vz,np.hypot(vy,dx))); az=np.degrees(np.arctan2(dx,vy))
# inside the weapon: the bore, seen down its length. A tube of radius RB round the line x=0, z=ZC
RB,ZC,END=1380.,330.,15000.
ox,oy,oz=CX,CY,CZ-ZC; A2=dx*dx+vz*vz; B2=ox*dx+oz*vz; C2=ox*ox+oz*oz-RB*RB; tt=(-B2+np.sqrt(np.maximum(B2*B2-A2*C2,0)))/np.maximum(A2,1e-9)
Yh=oy+vy*tt; hx,hz=ox+dx*tt,oz+vz*tt; th=np.arctan2(hz,hx); endd=(END-oy)/np.maximum(vy,1e-3); open_=(Yh>END)
ps=tt*np.sqrt(dx*dx+vy*vy+vz*vz)/F                              # one pixel, in units, on the wall
NG=10; ph=(NG*th/(2*math.pi)+Yh/5200.)%1; aw=RB*2*math.pi/NG       # ten grooves, turning
land=ph<.56; e1=np.minimum(np.minimum(ph,1-ph),np.abs(ph-.56))*aw
gl=lambda q,wd:np.clip((wd+ps-q)/ps,0,1)*np.clip(wd*4/ps,0,1)
nx,nz=-hx/RB,-hz/RB                                              # the light comes from down the bore and from the board
lum=.22+.5*np.clip(1-tt/9000,0,1)*np.clip(-hz/RB*.5+.6,0,1)
base=np.where(land[...,None],np.array((74,80,104.)),np.array((30,30,46.)))*lum[...,None]
br=nd.gaussian_filter(rg.standard_normal((h//2,w//2)).astype(np.float32),(1,1)); br=np.kron(br/br.std(),np.ones((2,2)))[:h,:w]; tool=np.sin(Yh/9.)*np.clip(1-ps/7,0,1); base*=(1+.05*br+.10*tool)[...,None]           # tool marks round the bore
hot=np.clip((Yh-1500)/9500,0,1)[...,None]**1.25
base=base*(1-.55*hot)+hot*np.where(land[...,None],np.array((255,86,16.)),np.array((150,22,8.)))*.85
seam=np.abs((Yh/1500.+.5)%1-.5)*1500; 
col=np.where((np.floor(NG*th/(2*math.pi)+Yh/5200.+ (ph>.78))%2==0)[...,None],np.array((40,225,255.)),np.array((255,50,190.)))
col=col*(1-hot)+np.array((255,190,70.))*hot
n1=gl(e1,7)[...,None]; n2=gl(seam,5)[...,None]*.55
base=base*(1-gl(seam,16)[...,None]*.6); a=base+n1*col+n2*col*.7
L=(n1*col*.85+n2*col*.35+hot*np.array((255,96,24.))*.16)
# the ports cut through the wall, hot light behind
for yc in np.arange(1900,13000,1500):
    for t0 in(math.radians(38),math.radians(142),math.radians(90)):
        u=(th-t0)*RB/150.; v=(Yh-yc)/360.; q=np.maximum(np.abs(u),np.maximum(np.abs(v)-.6,0)*2.4+np.abs(u)*.0); r2=np.sqrt(np.maximum(np.abs(v)-.6,0)**2*5.8+u*u); ins=r2<1; ed=np.abs(r2-1)*150
        a[ins]=np.array((235,120,40.)); L[ins]=np.array((255,120,40.))*.3; g1=gl(ed,9)[...,None]; a=a*(1-g1)+g1*np.array((255,235,170.)); L+=g1*np.array((255,170,80.))*.6
rr=np.hypot(ox+dx*endd,oz+vz*endd)/RB; tw=np.arctan2(oz+vz*endd,ox+dx*endd); wv=.5+.5*np.sin(5*tw+15*np.sqrt(np.maximum(rr,0))); wv2=.5+.5*np.sin(-3*tw+22*rr)
pc_=np.array((12,4,40.))+(wv**3)[...,None]*np.array((40,190,255.))*.85+(wv2**5)[...,None]*np.array((225,50,255.))*.8; rg_=np.exp(-((rr-.95)/.05)**2)[...,None]*np.array((190,245,255.)); a[open_]=np.clip(pc_+rg_,0,255)[open_]; L[open_]=np.clip(pc_*.35+rg_*.8,0,255)[open_]
A=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); LI=Image.fromarray(np.clip(L,0,255).astype(np.uint8)); da,dl=ImageDraw.Draw(A),ImageDraw.Draw(LI)
S=lambda c,k:tuple(int(min(255,v*k)) for v in c)
def poly(p,c,l=(0,0,0)): q=[pr(*v)[:2] for v in p]; da.polygon(q,fill=c); dl.polygon(q,fill=l)
def line(p,c,wd,l=1.): # wd in world units
    for u,v in zip(p,p[1:]):
        A1,B1=pr(*u),pr(*v); k=max(2,int(wd*F/((A1[2]+B1[2])/2))); da.line((*A1[:2],*B1[:2]),fill=c,width=k); dl.line((*A1[:2],*B1[:2]),fill=S(c,l),width=k)
def paste(im,x,y,z,uh,glow=.10,shadow=None):    # a picture standing at x,y with its feet on z, uh units high
    X,Y,d=pr(x,y,z); k=F/d*uh/im.height; im=im.resize((max(1,int(im.width*k)),max(1,int(im.height*k))),Image.NEAREST); p=(int(X-im.width/2),int(Y-im.height))
    A.paste(im,p,im); g2=Image.fromarray((np.asarray(im.convert('RGB'))*glow).astype(np.uint8)); LI.paste(g2,p,im.split()[3])
def rod(p,q,rad,c,hotk=0.):          # a round bar from p to q
    n=22
    for i in range(n):
        u=-1+2*i/n; u1=-1+2*(i+1.3)/n; sh=.16+.95*max(0,math.cos((u-.35)*1.7))**2.4; col_=tuple(int(min(255,v*sh)) for v in c)
        poly([(p[0],p[1],p[2]+u*rad),(q[0],q[1],q[2]+u*rad),(q[0],q[1],q[2]+u1*rad),(p[0],p[1],p[2]+u1*rad)],col_,S(col_,.12))
    for u in(-1,1): line([(p[0],p[1],p[2]+u*rad),(q[0],q[1],q[2]+u*rad)],(255,190,90),7,.7)
for y,zz,rad in((9200,1010,190),(5200,1130,150)): rod((-1100,y,zz),(1100,y,zz),rad,(150,150,172))
def spring(xc,zc,rad,wire,pitch,y0,y1,c,edge):      # a steel coil: short bands across the wire, far ones first
    K=84; n=int((y1-y0)/pitch*K); sg=[]
    P=lambda i:(xc+rad*math.cos(2*math.pi*i/K),y1-(y1-y0)*i/n,zc+rad*math.sin(2*math.pi*i/K))
    prj=[pr(*P(i)) for i in range(n+2)]
    for i in range(n): sg.append((prj[i][2],i))
    for d,i in sorted(sg,reverse=True):
        if d<90: continue
        def off(m):
            a0,b0=prj[max(m-1,0)],prj[m+1]; ux,uy=b0[0]-a0[0],b0[1]-a0[1]; q=math.hypot(ux,uy) or 1; w0=wire*F/prj[m][2]; ox_,oy_=-uy/q*w0,ux/q*w0
            cxy=pr(xc,P(m)[1],zc); return (ox_,oy_) if ox_*(a0[0]-cxy[0])+oy_*(a0[1]-cxy[1])>=0 else (-ox_,-oy_)      # always the outer side
        o0,o1=off(i),off(i+1); A1,B1=prj[i],prj[i+1]
        if o0[0]*o1[0]+o0[1]*o1[1]<0: o1=(-o1[0],-o1[1])
        y=P(i)[1]; f_=max(0,min(1,(y-1200)/7000)); st=[c[n_]*(1-f_)+(255,110,35)[n_]*f_ for n_ in range(3)]; ed=[edge[n_]*(1-f_)+(255,190,80)[n_]*f_ for n_ in range(3)]
        far=.45+.55*max(0,1-d/7000); wd_=math.hypot(*o0) or 1; ny=o0[1]/wd_; nx_=o0[0]/wd_; US=[-1,-.87,-.7,-.5,-.3,-.1,.1,.3,.5,.7,.87,1]; LXs=.30 if xc<0 else -.30
        for u0,u1 in zip(US,US[1:]):
            um=(u0+u1)/2; rim=abs(um)>.87; li=max(0,um*(ny*-.62+nx_*LXs)+math.sqrt(1-um*um)*.72); k=.07+.42*li+1.0*li**9
            e_=.6
            q=[(A1[0]+o0[0]*u0,A1[1]+o0[1]*u0),(B1[0]+(B1[0]-A1[0])*e_+o1[0]*u0,B1[1]+(B1[1]-A1[1])*e_+o1[1]*u0),(B1[0]+(B1[0]-A1[0])*e_+o1[0]*u1,B1[1]+(B1[1]-A1[1])*e_+o1[1]*u1),(A1[0]+o0[0]*u1,A1[1]+o0[1]*u1)]
            top=um*ny<0; cc=[v*(.95 if top else .5) for v in ed] if rim else [v*k*far for v in st]
            da.polygon(q,fill=tuple(int(min(255,v)) for v in cc)); dl.polygon(q,fill=tuple(int(min(255,v*(.55 if rim else .02+.22*f_))) for v in (ed if rim else st)))
spring(-985,250,235,44,270,350,11000,(165,175,205),(40,225,255)); spring(985,250,235,44,270,350,11000,(165,175,205),(255,60,190))
# ---- the board
N=12;T=96; X0=-N*T/2; z=lambda i,j:round((34*math.sin((i*.75+j*.95)*.62)+16*math.sin(j*.8-i*.5))/6)*6+0.
cn=list(C7); reg=[[0]*N for _ in range(N)]; seeds=[(rnd.uniform(0,N),rnd.uniform(0,N),cn[k%7]) for k in range(15)]
for i in range(N):
    for j in range(N): reg[i][j]=min(seeds,key=lambda s:(s[0]-i-.5)**2+(s[1]-j-.5)**2+rnd.uniform(0,2.0))[2]
chain=reg[7][6]
def spr(c,f): 
    im=Image.open(R+c+'/'+f+'.png').convert('RGBA'); return im.crop(im.getbbox())
def ball(col,rad=128):
    y,x=np.mgrid[-1:1:rad*2j,-1:1:rad*2j]; r2=x*x+y*y; n=np.sqrt(np.clip(1-r2,0,1)); li=np.clip(-.45*x-.6*y+.66*n,0,1); rim=(1-n)**2.2; sp=np.clip(-.45*x-.6*y+.66*n,0,1)**40
    fac=((np.floor(np.arctan2(y,x)*3/math.pi+np.where(r2<.35,.5,0))+np.floor(r2*4))%2)*.22
    c=np.array(col,float)[None,None]*(.28+.5*li+fac+.9*rim)[...,None]+255*sp[...,None]; return Image.fromarray(np.dstack([np.clip(c,0,255),(r2<=1)*255.]).astype(np.uint8))
things={}                       # (i,j): kind
def put(i,j,*k): things[(i,j)]=k
put(2,8,'m','green','TROOA1');put(4,9,'m','purple','PAINA1');put(1,5,'m','fireblu','SARGA1');put(9,8,'m','cyan','HEADC1');put(8,10,'m','yellow','FATTB1');put(5,11,'m','red','CYBRA1')
put(10,5,'m','blue','SARGA1');put(3,6,'m','white','BOS2B1D1');put(0,9,'m','brown','SKELB1E1');put(11,10,'m','abyss','BOSSB1');put(6,8,'m','gray','CPOSA1');put(3,3,'m','green','SPOSA1')
put(7,6,'s',chain);put(1,7,'s','cyan');put(9,3,'s','orange');put(5,4,'s','violet');put(2,10,'s','yellow');put(10,9,'s','red')
P1=(5,2)
put(*P1,'p','green');put(3,1,'p','red');put(8,1,'p','blue');put(9,0,'p','yellow')
reach={(i,j) for i in range(N) for j in range(N) if abs(i-P1[0])+abs(j-P1[1])<=4}
def face(p,c,n): poly(p,S(c,n),S(c,n*.35))
for j in range(N-1,-1,-1):
    for i in sorted(range(N),key=lambda i:-abs(X0+(i+.5)*T-CX)):
        x,y,t=X0+i*T,j*T,z(i,j); c=C7[reg[i][j]]; g3=2; x1,y1=x+T-g3,y+T-g3; x0,y0=x+g3,y+g3; b=-150 if j==0 or i in(0,N-1) else -60
        lit=1.0 if reg[i][j]==chain and abs(i-7)+abs(j-6)<=5 else (.62 if (i,j) in reach else .36)
        if x0>CX: face([(x0,y0,b),(x0,y1,b),(x0,y1,t),(x0,y0,t)],c,.10)
        if x1<CX: face([(x1,y0,b),(x1,y1,b),(x1,y1,t),(x1,y0,t)],c,.10)
        face([(x0,y0,b),(x1,y0,b),(x1,y0,t),(x0,y0,t)],c,.14)
        for q in range(1,5): line([(x0,y0,t-q*22),(x1,y0,t-q*22)],S(c,.5-.09*q),1.6,.7)
        face([(x0,y0,t),(x1,y0,t),(x1,y1,t),(x0,y1,t)],c,lit*.55)
        i2=9; face([(x0+i2,y0+i2,t),(x1-i2,y0+i2,t),(x1-i2,y1-i2,t),(x0+i2,y1-i2,t)],c,lit*.38)
        line([(x0,y0,t),(x1,y0,t),(x1,y1,t),(x0,y1,t),(x0,y0,t)],S(c,1.05),3.2,.95 if lit>.5 else .6)
        k=things.get((i,j))
        if not k: continue
        mx,my=x+T/2,y+T/2
        sh=[(mx+30*math.cos(v),my+18*math.sin(v),t+.5) for v in np.linspace(0,6.28,24)]; poly(sh,S(c,.08))
        if k[0]=='m': im=spr(k[1],k[2]); fl=k[2][:4] in('HEAD','PAIN'); paste(im,mx,my,t+(34 if fl else 0),im.height*1.18,.16)
        if k[0]=='s': paste(ball(C7[k[1]]),mx,my,t+16,60,.75)
        if k[0]=='p':
            pc={'green':'green','red':'red','blue':'blue','yellow':'yellow'}[k[1]]; g5=[p for p in glob.glob(R+pc+'/PLAYA5.png')+glob.glob(R+pc+'/PLAY[A-D]5*.png')+glob.glob(R+pc+'/PLAY?*5*.png')]
            im=spr(pc,os.path.basename(g5[0])[:-4]) if g5 else spr(pc,'PLAYA1'); paste(im,mx,my,t,im.height*1.15,.22)
            for rr in(26,34): line([(mx+rr*math.cos(v),my+rr*.9*math.sin(v),t+1) for v in np.linspace(0,6.28,30)],C7[k[1]],2.0,1)
    if j==11:   # the portal behind the last row, on a step of its own
        pass
# the portal, the switches and the gauge stand at the board's edges: drawn before the board would be right, so they stand clear of it
def beam(u,v,c):
    for wd,k in((13,.45),(6,1.0),(2.4,0)): line([u,v],c if k else (255,255,255),wd,1)
px,py,pz=X0+(P1[0]+.5)*T+15,(P1[1]+.5)*T+10,z(*P1)+42; beam((px,py,pz),(X0+7.5*T-8,6.5*T-24,z(7,6)+44),C7['green'])
h0=pr(X0+7.5*T-6,6.5*T-24,z(7,6)+46)
for n in range(16):
    v=n*math.pi/8+.1; r=(70 if n%2 else 130)*Q/2; da.line((h0[0],h0[1],h0[0]+r*math.cos(v),h0[1]+r*math.sin(v)),fill=(235,255,235),width=5); dl.line((h0[0],h0[1],h0[0]+r*math.cos(v),h0[1]+r*math.sin(v)),fill=(120,255,140),width=7)
# the die in the air
def cube(cx,cy,cz,s,rot,c):
    a1,b1,c1=rot; M=np.array([[1,0,0],[0,math.cos(a1),-math.sin(a1)],[0,math.sin(a1),math.cos(a1)]])@np.array([[math.cos(b1),0,math.sin(b1)],[0,1,0],[-math.sin(b1),0,math.cos(b1)]])@np.array([[math.cos(c1),-math.sin(c1),0],[math.sin(c1),math.cos(c1),0],[0,0,1]])
    pt=lambda v:tuple(np.array((cx,cy,cz))+M@np.array(v,float)*s); pips={1:[(0,0)],2:[(-.5,-.5),(.5,.5)],3:[(-.5,-.5),(0,0),(.5,.5)],4:[(-.5,-.5),(.5,.5),(-.5,.5),(.5,-.5)],5:[(-.5,-.5),(.5,.5),(-.5,.5),(.5,-.5),(0,0)],6:[(-.5,-.55),(-.5,0),(-.5,.55),(.5,-.55),(.5,0),(.5,.55)]}
    fs=[]
    for n,(ax,sg_) in enumerate([(0,1),(1,1),(2,1),(2,-1),(1,-1),(0,-1)],1):
        o=[k for k in range(3) if k!=ax]
        def P3(u,v,e=1.,ax=ax,sg_=sg_,o=o): q=[0,0,0]; q[ax]=sg_*e; q[o[0]]=u; q[o[1]]=v; return pt(q)
        no=np.array(P3(0,0))-np.array((cx,cy,cz)); 
        if no@(np.array((CX,CY,CZ))-np.array(P3(0,0)))>0: fs.append((n,P3))
    for n,P3 in fs:
        poly([P3(-1,-1),P3(1,-1),P3(1,1),P3(-1,1)],(10,8,22),(4,3,10)); line([P3(-1,-1),P3(1,-1),P3(1,1),P3(-1,1),P3(-1,-1)],c,4.2,1)
        for u,v in pips[n]: poly([P3(u+.17*math.cos(k),v+.17*math.sin(k)) for k in np.linspace(0,6.28,18)],S(c,1.2),c)
cube(-120,60,300,27,(.55,.5,.35),(60,245,255))
np.save('b_a.npy',np.asarray(A)); np.save('b_l.npy',np.asarray(LI))
a=np.asarray(A).astype(np.float32).reshape(H,Q,W,Q,3).mean((1,3)); l=np.asarray(LI).astype(np.float32).reshape(H,Q,W,Q,3).mean((1,3))
o=a+sum(nd.gaussian_filter(l,(s,s,0))*k for s,k in((3,.45),(11,.45),(38,.38)))
o=255*(1-np.exp(-o/255*1.25))/(1-math.exp(-1.25)); Image.fromarray(np.clip(o,0,255).astype(np.uint8)).save('gun.png'); print('drawn')
