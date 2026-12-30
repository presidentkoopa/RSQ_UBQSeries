# The monster carpet: the loops, rings and confetti of RQCARPET.png drawn again over twice the ground, with one silhouette of every monster colour. Repeats without a seam.
import numpy as np,random,math,sys
from PIL import Image,ImageDraw
from scipy import ndimage as nd
R='D:/DOOMWORK/RSQ_UBQSeries-main/MonsterRecolour/rsrecolour/'; OUT=sys.argv[1]
N=2048; K=2; M=N*K; rnd=random.Random(1230); rg=np.random.default_rng(1230)
RED,ORG,YEL,GRN,BLU,PUR=(255,20,80),(255,150,20),(250,215,60),(10,215,85),(15,85,225),(150,35,165)
img=Image.new('RGB',(M,M),(13,12,15)); d=ImageDraw.Draw(img)
def dots(pts,col):          # pts: x,y,half width in final pixels; drawn round the edges too
    for x,y,w in pts:
        x*=K;y*=K;w*=K
        for ox in(-M,0,M):
            for oy in(-M,0,M):
                if -w<x+ox<M+w and -w<y+oy<M+w: d.ellipse((x+ox-w,y+oy-w,x+ox+w,y+oy+w),fill=col)
def ring(cx,cy,rx,ry,rot,w,col,wob=0,egg=0,ph=0):
    p=[];c,s=math.cos(rot),math.sin(rot); n=int((rx+ry)*3.2)
    for i in range(n):
        t=2*math.pi*i/n; k=1+egg*math.cos(t); x=rx*math.cos(t); y=ry*math.sin(t)*k
        p.append((cx+x*c-y*s,cy+x*s+y*c,w*(1+wob*math.cos(t+ph))/2))
    dots(p,col)
def confetti(n):
    for i in range(n):
        x,y=rnd.random()*N,rnd.random()*N; a=rnd.random()*6.28; col=rnd.choice([BLU,BLU,BLU,RED,ORG,YEL,GRN,PUR]); L=rnd.uniform(3,6)
        dots([(x+math.cos(a)*L*j/3+rnd.uniform(-1,1),y+math.sin(a)*L*j/3+rnd.uniform(-1,1),rnd.uniform(1.8,3.2)) for j in range(4)],col)
confetti(1500)
# the big loops, then the eggs that swell on one side, then the rings
for a in [(300,420,640,470,.5,17,BLU),(1420,300,700,430,-.35,17,BLU),(1050,1330,720,480,.2,17,BLU),(1880,1500,520,640,.5,16,BLU),(420,1700,620,380,-.5,16,GRN),(1500,820,600,300,.45,15,GRN),(620,950,560,300,.35,18,PUR),(1660,1800,560,290,-.3,18,PUR)]: ring(*a,wob=.25)
for a in [(980,560,470,190,1.05,24,RED),(230,1230,430,170,1.9,24,RED),(1700,1130,450,180,-.9,24,RED),(1050,1850,420,170,.6,22,GRN),(1860,160,430,150,.2,22,GRN)]: ring(*a,wob=.55,egg=.35)
for i,(x,y) in enumerate([(120,140),(760,250),(1290,560),(1900,640),(330,760),(880,1090),(1460,1300),(110,1580),(700,1640),(1290,1690),(1830,1240),(1560,60),(1000,60),(560,1290)]):
    r=rnd.uniform(95,190); e=rnd.choice([1,1,1,.5]); ring(x,y,r,r*e,rnd.random()*3,17,[YEL,ORG,PUR,BLU,GRN,YEL,ORG][i%7])
a=np.asarray(img).astype(np.float32)
# the monsters: colour folder, frame, line colour(s), fill
T=[('red','HEADC1',(255,45,40)),('green','TROOA1',(90,255,50)),('blue','SPIDA1D1',(40,130,255)),('purple','PAIND1',(200,60,255)),('cyan','SKELC1F1',(30,245,245)),('brown','FATTB2B8',(215,120,55)),
   ('yellow','SARGA2A8',(255,205,25)),('fireblu','CYBRE1',None),('gray','CPOSC2',(170,175,180)),('abyss','BSPIA1D1',(100,70,255)),('black','BOSSD2D8',(120,125,150)),('white','BOS2F1',(245,250,255))]
size={'HEADC1':350,'TROOA1':370,'SPIDA1D1':500,'PAIND1':390,'SKELC1F1':400,'FATTB2B8':400,'SARGA2A8':360,'CYBRE1':470,'CPOSC2':380,'BSPIA1D1':430,'BOSSD2D8':410,'BOS2F1':400}
spots=[(255,270),(790,190),(1310,330),(1800,250),(200,960),(700,860),(1240,970),(1800,860),(330,1600),(860,1500),(1370,1640),(1850,1490)]
order=[1,7,0,4,2,10,6,3,11,9,5,8]; angs=[-14,8,16,-9,-6,18,-20,10,12,-10,6,-16]
for (cx,cy),ti,ang in zip(spots,order,angs):
    c,f,col=T[ti]; s=Image.open(R+c+'/'+f+'.png').convert('RGBA'); al=np.asarray(s)[...,3]>128
    lab,n=nd.label(al,np.ones((3,3))); al=lab==1+np.argmax(nd.sum(al,lab,range(1,n+1)))
    ys0,xs0=np.where(al); box=(slice(ys0.min(),ys0.max()+1),slice(xs0.min(),xs0.max()+1)); al=al[box]
    gs=np.asarray(Image.open(R+'green/'+f+'.png').convert('RGBA')).astype(float)      # the green one tells flesh from the rest: mouth, eyes, guns, armour
    ft=(gs[...,1]<1.12*np.maximum(gs[...,0],gs[...,2]))&(gs[...,:3].max(2)>38); ft=ft[box]&al
    lb,nn=nd.label(~al); sz=nd.sum(~al,lb,range(1,nn+1)); al=al|np.isin(lb,1+np.where(sz<14)[0])          # pinholes closed
    if f in('TROOA1','SARGA2A8','BOS2F1','BOSSD2D8'): ft[:]=False
    if f=='FATTB2B8': ft[:int(.62*al.shape[0])]=False; ft[:,int(.42*al.shape[1]):]=False; ft=nd.binary_closing(ft,iterations=3)&al
    if f in('HEADC1','TROOA1','SARGA2A8'):      # faces drawn by hand
        hh,ww=al.shape; F=Image.new('L',(ww*8,hh*8)); fd_=ImageDraw.Draw(F); p=lambda L:[(x*ww*8,y*hh*8) for x,y in L]
        if f=='HEADC1':
            fd_.ellipse(p([(.41,.27),(.59,.43)]),fill=255)
            fd_.polygon(p([(.15,.50),(.26,.53),(.30,.62),(.35,.545),(.46,.56),(.5,.65),(.54,.56),(.65,.545),(.70,.62),(.74,.53),(.85,.50),(.79,.68),(.70,.79),(.65,.70),(.59,.84),(.5,.86),(.41,.84),(.35,.70),(.30,.79),(.21,.68)]),fill=255)
        if f=='TROOA1': fd_.polygon(p([(.415,.075),(.485,.105),(.475,.135),(.42,.115)]),fill=255); fd_.polygon(p([(.585,.075),(.515,.105),(.525,.135),(.58,.115)]),fill=255)
        if f=='SARGA2A8': fd_.ellipse(p([(.17,.24),(.235,.30)]),fill=255)
        ftb=np.asarray(F); FT=ftb
    else: FT=None
    ft=np.pad(ft,6)
    al=np.pad(al,6); z=size[f]*K/max(al.shape[0]-12,al.shape[1]-12)
    g=Image.fromarray((nd.gaussian_filter(al.astype(np.float32),.62)*255).astype(np.uint8)); g=g.resize((int(g.width*z),int(g.height*z)),Image.BICUBIC)
    P=60*K; q=Image.new('L',(g.width+2*P,g.height+2*P)); q.paste(g,(P,P)); q=q.rotate(ang,Image.BICUBIC,expand=True)
    e=Image.fromarray((nd.gaussian_filter(ft.astype(np.float32),.8)*255).astype(np.uint8)).resize((g.width,g.height),Image.BICUBIC)
    if FT is not None: e=Image.new('L',(ft.shape[1]*8,ft.shape[0]*8)); e.paste(Image.fromarray(FT),(48,48)); e=e.resize((g.width,g.height),Image.BICUBIC)
    eq=Image.new('L',(g.width+2*P,g.height+2*P)); eq.paste(e,(P,P)); eq=eq.rotate(ang,Image.BICUBIC,expand=True)
    fm=nd.gaussian_filter(np.asarray(eq).astype(np.float32)/255,z*.3)>.5; fm=nd.binary_closing(nd.binary_opening(fm,iterations=5),iterations=5)
    for keep in(fm,~fm):                       # no crumbs
        lb,nn=nd.label(keep); sz=nd.sum(keep,lb,range(1,nn+1)); small=np.isin(lb,1+np.where(sz<900*K*K/2)[0]); fm=fm^small
    m=nd.gaussian_filter(np.asarray(q).astype(np.float32)/255,z*.33)>.47
    m=nd.binary_opening(m,iterations=3); inn=nd.distance_transform_edt(m); out=nd.distance_transform_edt(~m); sd=np.where(m,-inn,out)/K; fd=np.where(fm,nd.distance_transform_edt(fm),nd.distance_transform_edt(~fm))/K
    h,w=m.shape; ys=(np.arange(h)+int(cy*K)-h//2)%M; xs=(np.arange(w)+int(cx*K)-w//2)%M; ix=np.ix_(ys,xs); r=a[ix]
    if col is None: t=np.clip((np.linspace(0,1,w)[None,:]-.5)*9+.5+.0*np.zeros((h,1)),0,1)[...,None]; C=np.array((255,40,30.))*(1-t)+np.array((30,90,255.))*t
    else: C=np.ones((h,w,1))*np.array(col,float)
    r=np.where((sd<13)[...,None],np.array((13,12,15.)),r)                      # black round it, so the loops go behind
    r=np.where((sd<-6)[...,None],np.where(True,C*(.10 if c=='black' else .30),0)+4,r)                      # the body, dim
    r=np.where(((fd<=3.2)&(sd<-9))[...,None],C*.85,r)                         # the thin tubes inside
    r=np.where((abs(sd)<=6.5)[...,None],C,r)                                  # the tube
    a[ix]=r
# like carpet: edges a little ragged, every tuft its own shade
jx,jy=(nd.gaussian_filter(rg.standard_normal((M,M)),1.6,mode='wrap')*9 for _ in'ab'); yy,xx=np.mgrid[0:M,0:M]
a=a[(yy+jy).round().astype(int)%M,(xx+jx).round().astype(int)%M]
a=a.reshape(N,K,N,K,3).mean((1,3))
lum=a.max(2,keepdims=True)/255
glow=sum(nd.gaussian_filter(a,(s,s,0),mode='wrap')*w for s,w in((7,.16),(22,.13)))
g=nd.gaussian_filter(rg.standard_normal((N,N)),.8,mode='wrap'); g/=g.std()
a=a*(1+.10*g[...,None])+glow+2.2*g[...,None]
o=np.clip(a,0,255).astype(np.uint8); Image.fromarray(o).save(OUT,optimize=False)
e=lambda A,B:float(np.abs(A.astype(int)-B).mean()); print('seam',round(e(o[:,-1],o[:,0]),2),round(e(o[-1],o[0]),2),'inside',round(e(o[:,1000],o[:,1001]),2),round(e(o[1000],o[1001]),2))
