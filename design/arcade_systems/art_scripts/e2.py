from ex import *
from e1 import PC
R5=json.load(open('route5.json'));[m.update(lines=[(*l,0) for l in m['lines']]) for r in R5 for m in r]
HP_=HP={3004:20,9:30,65:70,3001:60,3002:150,58:150,3006:100,3005:400,71:400,69:500,3003:1000,66:300,67:600,68:500,64:700,16:4000,7:3000,84:50}
def reader():
    picks=[('NO END IN SIGHT','E3M6'),('THE WAY ID DID II','MAP18'),('MAPS OF CHAOS','MAP08')];fr=[];ms=[]
    for s,mp in picks:
        try:m=find(s,mp)
        except StopIteration: m=[q for q in MAPS if q['set']==s][7]
        ms.append(m)
    for m in ms:
        star,tier,prof=WL.pick(m);F,Cl=PROF[prof];card=WL.mini(m,108,162).out(None,1,.5);L=m['lines'];P=[p for l in L for p in l[:2]];tot_=sum(m['mot'].values()) or 1
        for f in range(46):
            c=Cv(W,H,'#07050d');c.text(m['set'],8,40,'#a090c0');c.text(m['title'] or m['map'],8,51,'#ffffff',glow=.2)
            # 1 the map draws itself
            q=dict(m);n=int(len(L)*ease(f/14));q['lines']=L[:max(1,n)];g=fit(m,(8,66,150,150));A=np.zeros((H,W),np.uint8)
            for a,b,one,sp in q['lines']:
                p,r=g(a),g(b);cv2.line(A,(int(p[0]),int(p[1])),(int(r[0]),int(r[1])),255 if one else 90,1)
            c.put(A>200,0,0,mix(F[0],'#ffffff',.35),.4);c.put((A>0)&(A<=200),0,0,mix('#07050d',F[0],.4))
            c.text('1. READ THE MAP',8,222,AM if f<14 else '#6a5a88')
            # 2 textures vote
            t2=ease((f-10)/10)
            for i,k in enumerate(['TECH','HELL','KEEP','WILD','WORKS']):
                y=70+i*17;v=m['mot'].get(k,0)/tot_;w=int(78*min(1,v/.5)*t2);on=k==m['motif'];c.text(k,172,y,MC[k] if on and f>20 else '#a090c0');c.rect(214,y,max(1,w),7,MC[k],1,.6 if on else .1)
            if f>9:c.text('2. WHAT IS IT?',172,54,AM if f<20 else '#6a5a88')
            # 3 the monsters are counted
            if f>17:
                t3=ease((f-18)/9);c.text('3. WHO LIVES HERE?',172,164,AM if f<28 else '#6a5a88');c.text(format(int(m['mon']*t3),',')+' MONSTERS',172,180,'#ffffff');c.text(format(int(m['hp']*t3),',')+' HP',172,192,'#ffffff')
            # 4 a look is picked
            if f>24:
                c.text('4. PICK A LOOK',172,212,AM if f<32 else '#6a5a88')
                for i,k in enumerate((F+Cl)[:6]): 
                    if f>25+i: c.rect(172+i*16,226,14,14,k,1,.5)
                c.text(prof.upper(),172,246,F[0] if max(C(F[0]))>90 else '#ffffff')
            # 5 the poster
            if f>29:
                a=ease((f-30)/6);w=max(2,int(108*abs(math.sin(a*math.pi/2))));p=cv2.resize(card,(w,162),interpolation=cv2.INTER_NEAREST);x=338-w//2;c.a[80:242,x:x+w]=p;c.box(x,80,w,162,'#ffffff' if f<38 else mix(F[0],'#ffffff',.4),1,.8 if f<38 else .3)
            fr.append(dress(c,'IT READS YOUR WADS','NO ONE DRAWS THESE. THE MAP DOES.',LIME))
    gif(fr,'out/35_it_reads_your_wads.gif',85)
def walk(m,G_=220):
    P=[p for l in m['lines'] for p in l[:2]];x0=min(p[0] for p in P);y0=min(p[1] for p in P);w=max(p[0] for p in P)-x0;h=max(p[1] for p in P)-y0;sz=max(w,h);k=(G_-9)/sz;ox=(G_-9-w*k)/2;oy=(G_-9-h*k)/2;g=lambda p:(int((p[0]-x0)*k+ox)+4,int((p[1]-y0)*k+oy)+4)
    B=np.zeros((G_,G_),np.uint8)
    for a,b,one,sp in m['lines']:
        if one: cv2.line(B,g(a),g(b),255,1)
    if not m['start'] or not m['exits']: return None
    s=g(m['start'][0]);e=g(m['exits'][0]);D={s:None};q=collections.deque([s]);far=None
    while q:
        u=q.popleft()
        if abs(u[0]-e[0])+abs(u[1]-e[1])<=4: far=u;break
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
            v=(u[0]+dx,u[1]+dy)
            if 0<=v[0]<G_ and 0<=v[1]<G_ and v not in D and not B[v[1],v[0]]: D[v]=u;q.append(v)
    if not far: return None
    path=[];u=far
    while u: path.append(u);u=D[u]
    path=np.array(path[::-1],float);return g,np.array([np.convolve(np.pad(path[:,i],4,mode='edge'),np.ones(9)/9,'valid') for i in(0,1)]).T
def course():
    G_=220;best=(0,)
    for m in MAPS:
        if not m['title'] or not 500<len(m['lines'])<1700: continue
        P=[p for l in m['lines'] for p in l[:2]];w=max(p[0] for p in P)-min(p[0] for p in P);h=max(p[1] for p in P)-min(p[1] for p in P)
        if min(w,h)/max(w,h)<.7: continue
        r=walk(m)
        if r and len(r[1])>best[0]: best=(len(r[1]),m,*r)
    _,m,g,path=best;print(m['set'],m['map'],m['title'],len(path))
    fr=[];N=90;cen=G_/2
    def pr(p,z,a):
        X=(p[0]-cen);Y=(p[1]-cen);ca,sa=math.cos(a),math.sin(a);x=X*ca-Y*sa;y=X*sa+Y*ca;d=330-y*.8;return(200+x*440/d,(158-y*.72*440/d*.74)-z*1.1*440/d*.7+6)
    LN=[(g(a),g(b),one) for a,b,one,sp in m['lines']]
    for f in range(N):
        a=f/N*2*math.pi;c=Cv(W,H,'#04060c')
        for r in range(4): 
            mm=np.zeros((H,W),np.uint8);cv2.ellipse(mm,(200,176),(180-r*3,96-r),0,0,360,255,1);c.put(mm>0,0,0,mix('#04060c','#2080c0',.5-.1*r),.3)
        A=np.zeros((H,W),np.uint8);T=A.copy();Q=A.copy()
        for p,q_,one in LN:
            u,v=pr(p,0,a),pr(q_,0,a);iu,iv=tuple(map(int,u)),tuple(map(int,v));cv2.line(A if one else Q,iu,iv,255,1)
            if one:
                u2,v2=pr(p,11,a),pr(q_,11,a);cv2.line(T,tuple(map(int,u2)),tuple(map(int,v2)),255,1)
        c.put(Q>0,0,0,'#10405a');c.put(A>0,0,0,'#1878a0',.25);c.put(T>0,0,0,'#60f0ff',.6)
        n=max(2,int(len(path)*ease(f/(N*.8))));R=np.zeros((H,W),np.uint8);pts=np.array([pr(p,3,a) for p in path[:n]],np.int32);cv2.polylines(R,[pts],False,255,2);c.put(R>0,0,0,'#ffb020',.9)
        h=pts[-1];c.rect(h[0]-2,h[1]-3,5,5,'#ffffff',1,1);sp=pts[0];c.rect(sp[0]-2,sp[1]-3,5,5,'#40ff60',1,.8)
        c.text(m['title'],8,40,'#ffffff',glow=.2);c.text('YOUR PATH',W-8,40,'#ffb020',al='r',glow=.3)
        if f>N*.8: c.text('EXIT',h[0],h[1]-16,'#ffffff',al='c',glow=.6)
        fr.append(dress(c,'GLOWING COURSE MAP','THE REAL MAP, AND EVERY STEP YOU TOOK.',TEAL))
    gif(fr,'out/36_glowing_course_map.gif',80,colors=128)
def seeds():
    fr=[];N=84;R=R5
    pal={0:'#ff9828',1:'#40c8ff'}
    pic=[[(0,0),(1,0),(2,1),(3,1),(4,2)],[(0,0),(1,1),(2,2),(3,2),(4,3)]]
    code='1221-FIRE'
    for f in range(N):
        c=Cv(W,H,'#07050d');c.rect(100,36,200,22,'#1a1206');c.box(100,36,200,22,AM,1,.5);c.text(code[:max(0,(f-4)//2)],200,40,'#ffffff',2,'c',glow=.5)
        for s in(0,1):
            X=s*200;c.rect(X+8,66,184,200,'#0c0a18');c.box(X+8,66,184,200,pal[s],2,.5);c.text(['YOU','A FRIEND'][s],X+100,72,pal[s],al='c',glow=.3)
            pos={(a,b):(X+100+(b-a/2)*36,96+a*29) for a in range(5) for b in range(a+1)}
            for (a,b),(x,y) in pos.items():
                for d in(0,1):
                    if (a+1,b+d) in pos and f>24+a*3: q=pos[a+1,b+d];on=(a,b) in pic[s] and (a+1,b+d) in pic[s] and f>44+a*5;c.line((x,y+9),(q[0],q[1]-9),pal[s] if on else '#342c50',2 if on else 1,.6 if on else 0)
            for (a,b),(x,y) in pos.items():
                if f>22+a*3:
                    k=['#58d838','#30d0c8','#3878f8','#b848e0','#ff3020'][a];on=(a,b) in pic[s] and f>40+a*5;c.rect(x-12,y-9,24,18,mix('#0c0a18',k,.8 if on else .22),1,.4 if on else 0);c.box(x-12,y-9,24,18,'#ffffff' if on else k,1);c.text('ABCDEFGHIJKLMNO'[a*(a+1)//2+b],x+1,y-3,'#ffffff',al='c')
            if f>68: c.rect(X+30,238,140,24,'#000000');c.text(['412,800','455,100'][s],X+100,242,'#ffffff' if s==0 else '#ffe040',2,'c',glow=.4)
        fr.append(dress(c,'SAME CODE, SAME ROUTE','THE MAPS MATCH. THE CHOICES ARE YOURS.',GOLD))
    gif(fr,'out/37_same_code_same_route.gif',85)
def secret():
    fr=[];N=84;pr=PROF['Radioactive']
    for f in range(N):
        c=Cv(W,H,'#07050d')
        if f<34:
            d=corridor(W,H,PROF['Gothic Candle'][0],PROF['Gothic Candle'][1],'hell',end=420,half=130,hz=H*.5);c=d;o=ease((f-10)/12);w=int(54*o)
            c.rect(150,108,100,92,'#2a1a14');
            for i in range(6):
                for j in range(4): c.rect(152+j*25-(i%2)*12 if j else 152,110+i*15,22,13,'#5a3428')
            if w>1:
                c.rect(200-w,108,w*2,92,'#061004');c.rect(200-w,108,w*2,92,'#60ff40',.35,.6);c.rect(200-w,108,2,92,'#c0ff80',1,.9);c.rect(198+w,108,2,92,'#c0ff80',1,.9)
                if w>30: c.text('EXIT?',200,146,'#ffffff',2,'c',glow=.8)
            if f>20 and f%6<4: pix(c,'A SECRET!',200,52,3,LIME,'#083008',2,2,.6)
        else:
            t=f-34;pos={(a,b):(60+a*70,150+(b-a/2)*42) for a in range(5) for b in range(a+1)};path=[(0,0),(1,1),(2,1)]
            for (a,b),(x,y) in pos.items():
                for dd in(0,1):
                    if (a+1,b+dd) in pos: q=pos[a+1,b+dd];on=(a,b) in path and (a+1,b+dd) in path;c.line((x,y),(q[0],q[1]),AM if on else '#342c50',2 if on else 1,.5 if on else 0)
            hx,hy=236,248;s0=pos[2,1];g=ease(t/14);col='#60ff40'
            pts=[s0,(218,hy),(hx+20,hy),pos[4,4]];L=[math.dist(p,q) for p,q in zip(pts,pts[1:])];rem=sum(L)*g
            for p,q,l in zip(pts,pts[1:],L):
                u=min(1,max(0,rem/l));rem-=l
                if u>0: c.line(p,(p[0]+(q[0]-p[0])*u,p[1]+(q[1]-p[1])*u),col,3,.9)
            for (a,b),(x,y) in pos.items(): on=(a,b) in path;k=['#58d838','#30d0c8','#3878f8','#b848e0','#ff3020'][a];c.rect(x-14,y-10,28,20,mix('#07050d',k,.75 if on else .2));c.box(x-14,y-10,28,20,'#ffffff' if on else k,1)
            if t>9:
                z=1+.12*math.sin(t*.6);r=int(17*z);c.rect(hx+20-r,hy-r+3,2*r,2*r-6,'#0c2a08');c.box(hx+20-r,hy-r+3,2*r,2*r-6,col,2,1);c.text('?',hx+21,hy-6,'#ffffff',2,'c',glow=.8)
            if t>14: pix(c,'HIDDEN LANE',118,216,2,LIME,'#083008',1,1,.5);c.text('NOBODY TOLD YOU',118,236,'#a0ff80',al='c')
        fr.append(dress(c,'HIDDEN ROUTES','FIND A SECRET EXIT. FIND A SECRET LANE.',LIME))
    gif(fr,'out/38_hidden_routes.gif',85)
def binder():
    ms=sorted(MAPS,key=lambda m:m['hp']);ms=[ms[i] for i in(8,30,52,71,90,108,124,139,150,157,161,165)];th=[WL.mini(m,54*2,81*2) for m in ms];th=[cv2.resize(t.out(None,1,.4),(62,93),interpolation=cv2.INTER_AREA) for t in th];fr=[]
    for f in range(80):
        c=Cv(W,H,'#140c10');c.rect(14,38,372,238,'#4a1c18');c.box(14,38,372,238,'#a04830',2);c.rect(22,45,356,224,'#1c1624')
        for y in(70,156,242): c.rect(196,y-6,8,12,'#c0c0d0');c.rect(198,y-3,4,6,'#606070')
        for i,t in enumerate(th):
            p=i//2//1;x=30+(i%6)*57+(8 if i%6>2 else 0);y=52+(i//6)*108;c.rect(x-1,y-1,54,96,'#2c2438');s=f-4-i*4
            if s<0: c.text('?',x+27,y+40,'#4a4060',2,'c');continue
            a=min(1,s/5);w=max(2,int(52*abs(math.cos((1-a)*math.pi/2))));im=cv2.resize(t,(w,93),interpolation=cv2.INTER_AREA);x1=x+26-w//2;c.a[y:y+93,x1:x1+w]=im
            q=[('#c08040',0),('#c0c8d8',0),('#ffd040',.6)][0 if i<6 else 1 if i<10 else 2];c.box(x1,y,w,93,q[0],2,.9 if s<7 else q[1])
            sh=(f*7-i*30)%460
            if 0<=sh<93 and i>=10: c.rect(x1,y+sh,w,2,'#ffffff',.5,.4)
        n=min(12,max(0,(f-4)//4+1));fr.append(dress(c,'THE CARD BINDER','%d OF 1,273. CLEAR A MAP, KEEP ITS CARD.'%n,GOLD))
    gif(fr,'out/39_card_binder.gif',85)
if __name__=='__main__':
    for n in(sys.argv[1:] or ['reader','course','seeds','secret','binder']): globals()[n]()
