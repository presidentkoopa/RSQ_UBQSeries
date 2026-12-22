from s1 import *
import zlib,os
WD='/home/claude/presidentkoopa/rsq_ubqseries/WADs/'
def boot():
    c=Cv(640,480,'#000000');g='#48ff70';w='#e8ffe8';d_='#1c7838';mg='#ff58d8'
    c.text('RSQ DOOM ARCADE SYSTEM',24,20,w,2,glow=.4);c.text('BOARD CHECK',616,24,g,al='r');c.rect(24,42,592,1,d_)
    y=54
    for a,b in(('MAIN BOARD','QUESTZDOOM 17.3'),('ROUTE UNIT','READY'),('HAND UNITS','2 OF 2')): c.text(a,24,y,g);c.text(b,200,y,w);y+=13
    y+=8;c.text('ROM',24,y,d_);c.text('FILE',64,y,d_);c.text('LUMPS',352,y,d_,al='r');c.text('MAPS',408,y,d_,al='r');c.text('CHECKSUM',520,y,d_,al='r');y+=13
    cnt=collections.Counter(m['set'] for m in MAPS)
    F=[('NO END IN SIGHT','TUD_NoEndInSight_'),('THE WAY ID DID','TUD_TheWay_id_DoIt_Episode_123'),('THE WAY ID DID E4','TUD_TheWay_id_DoIt_Episode4'),('THE WAY ID DID II','TheWay_id_DoIt_DOOM2'),('MAPS OF CHAOS','MapsOfChaos_OVERKILL')]
    for i,(n,f) in enumerate(F):
        b=open(WD+f+'.wad','rb').read();lm=struct.unpack_from('<i',b,4)[0]
        c.text(str(i+1),32,y,g);c.text(n,64,y,w);c.text(lm,352,y,g,al='r');c.text(cnt[n],408,y,g,al='r');c.text('%08X'%zlib.crc32(b),520,y,g,al='r');c.text('OK',600,y,w,al='r',glow=.8);y+=13
    y+=6;c.rect(24,y,592,1,d_);y+=10
    rows=[('MAPS',len(MAPS)),('HOSTILES',format(sum(m['mon'] for m in MAPS),',')),('TOTAL HP',format(sum(m['hp'] for m in MAPS),',')),('HEAVY UNITS',sum(m['boss'] for m in MAPS)),('SECRET EXITS',sum(m['sexit'] for m in MAPS))]
    for a,b in rows: c.text(a,24,y,g);c.text(b,248,y,w,al='r');y+=13
    # motif bars
    cn=collections.Counter(m['motif'] for m in MAPS);yy=y-65
    for k in('TECH','HELL','WORKS','WILD','KEEP'): c.text(k,296,yy,MC[k]);c.rect(344,yy,cn[k]*5,7,MC[k],1,.3);c.text(cn[k],350+cn[k]*5,yy,w);yy+=13
    # wall of every map
    y+=8;ms=sorted(MAPS,key=lambda m:m['hp']);cols=24
    for i,m in enumerate(ms):
        x=26+(i%cols)*24.7;yy=y+(i//cols)*24.5;drawmap(c,m,(x,yy,21,21),MC[m['motif']],None,.15)
    y+=178;c.text('ALL ROMS OK.',24,y,w,glow=.5);c.text('BUILDING ROUTES',136,y,mg,glow=.5);c.rect(264,y,8,7,mg,1,.8);c.text('SEED 1221',616,y,g,al='r')
    c.out('out/02_boot_check.png',3,.7,.14);print(y)
def path(m,box):
    f=fit(m,box);x0,y0,w,h=[int(v) for v in box];k=2
    g=np.zeros((480*k,640*k),np.uint8)
    for a,b,one,sp in m['lines']:
        if one: p,q=f(a),f(b);cv2.line(g,(int(p[0]*k),int(p[1]*k)),(int(q[0]*k),int(q[1]*k)),1,1)
    s=f(m['start'][0]);s=(int(s[0]*k),int(s[1]*k));dist={s:None};Q=collections.deque([s]);far=s
    dd={s:0}
    while Q:
        p=Q.popleft()
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
            q=(p[0]+dx,p[1]+dy)
            if x0*k<=q[0]<(x0+w)*k and y0*k<=q[1]<(y0+h)*k and q not in dist and not g[q[1],q[0]]: dist[q]=p;dd[q]=dd[p]+1;Q.append(q)
    tg=[(int(f(t)[0]*k),int(f(t)[1]*k)) for t in m['mons']];tg=[t for t in tg if t in dd]
    if not tg: return [],f
    far=max(tg,key=lambda t:dd[t]);P=[]
    while far: P.append((far[0]/k,far[1]/k));far=dist[far]
    return P[::-1],f
def cont():
    c=Cv(640,480,'#0a0206')
    for y in range(480): c.a[y]=(int(26-16*y/480),2,int(8))
    c.text('CONTINUE?',320,26,None or '#fff0d0',5,'c',smooth=True,glow=.6,sh='#701010') if False else None
    m_=big('CONTINUE?',4,True);o=outline(m_,2);x=36;c.put(o,x-2,24,'#300608');c.put(m_,x,26,bands(m_.shape[0],['#ffffff','#ffd0a0','#ff7038','#e02818']),.6)
    seg7(c,'0',496,20,40);seg7(c,'7',556,20,40)
    c.rect(24,112,592,1,'#601820')
    m=N['I']['m'];bx=(28,142,330,250);c.rect(24,126,340,284,'#050104');c.box(24,126,340,284,'#601820')
    drawmap(c,m,bx,dim(MC['TECH'],.7),dim(MC['TECH'],.22),.2);P,f=path(m,bx)
    for i,p in enumerate(P): 
        if i%2==0:c.rect(p[0],p[1],2,2,AM if i<len(P)-60 else RED,1,.9)
    if P:
        s,e=P[0],P[-1];c.rect(s[0]-3,s[1]-3,7,7,'#58d868',1,.8)
        for a in range(-6,7): c.rect(e[0]+a,e[1]+a,2,2,W,1,1);c.rect(e[0]+a,e[1]-a,2,2,W,1,1)
    c.text('ZONE I',32,133,RED);c.text('YOU FELL HERE',356,398,W,al='r');c.text('START',32,398,'#58d868')
    # course
    X=384;c.text('YOUR ROUTE',X,130,AM)
    pa='ACEI'
    def xy(r): return 500+(r['j']-r['s']/2)*44,352-r['s']*46
    for r in R:
        if r['s']<4:
            for q in R:
                if q['s']==r['s']+1 and q['j'] in(r['j'],r['j']+1):
                    on=r['z'] in pa and q['z'] in pa;a,b=xy(r),xy(q);c.line(a,b,AM if on else '#381018',2 if on else 1,.8 if on else 0)
    for r in R:
        a=xy(r);on=r['z'] in pa;col=RED if r['z']=='I' else(AM if on else '#381018');c.rect(a[0]-9,a[1]-8,19,17,col if on else '#12040a',1,.3 if on else 0);c.box(a[0]-9,a[1]-8,19,17,col);c.text(r['z'],a[0]-3,a[1]-3,'#0a0206' if on else '#703040')
    tot_=[N[z]['m'] for z in 'ACEI']
    c.text('HOSTILES FACED',X,386,'#a08088');c.text(sum(t['mon'] for t in tot_),612,386,W,al='r');c.text('ONE ZONE FROM GOAL 3 OR 4',X,400,'#ff9080')
    # coin row
    c.rect(24,424,592,34,'#14040a');c.box(24,424,592,34,'#601820')
    for i in range(3):
        for rr,cl in((11,'#a86008'),(9,'#ffd040' )):
            q=np.zeros((480,640),np.uint8);cv2.circle(q,(50+i*28,441),rr,255,-1 if i<2 else 1);c.put(q>0,0,0,cl if i<2 else '#603020',.4 if i<2 else 0)
    c.text('2 CREDITS LEFT',140,438,W);c.text('TRIGGER: DROP A COIN',604,433,AM,al='r',glow=.4);c.text('CONTINUED RUNS LOSE THE 1CC STAR',604,446,'#a08088',al='r')
    c.out('out/06_continue.png',3,.75,.10)
def dip():
    c=Cv(640,480,'#000018');w='#ffffff';y_='#ffe040';cy='#40e0ff'
    c.text('OPERATOR MODE',320,18,w,2,'c');c.text('THIS SCREEN IS FOR THE OWNER OF THE CABINET. THAT IS YOU.',320,40,cy,al='c')
    def bank(x,y,t,rows,cur=-1):
        c.text(t,x,y,y_);c.rect(x,y+11,288,1,'#304880')
        c.rect(x,y+18,20+len(rows)*21,46,'#a01818');c.box(x,y+18,20+len(rows)*21,46,'#d04040')
        for i,(n,v,on) in enumerate(rows):
            sx=x+10+i*21;c.rect(sx,y+24,13,26,'#300808');c.rect(sx+2,y+(26 if on else 38),9,10,'#fff8e8');c.text(i+1,sx+3,y+54,'#ffd0c0')
        yy=y+72
        for i,(n,v,on) in enumerate(rows):
            if i==cur: c.rect(x-6,yy-3,296,13,'#2038a0')
            c.text(i+1,x,yy,y_ if i==cur else '#6078a8');c.text(n,x+16,yy,w);c.text(v,x+284,yy,cy if on else '#8090b0',al='r');yy+=14
    bank(24,62,'DIP SWITCH 1: COINS',[('LIVES PER COIN','3',1),('CONTINUES','3',1),('FREE PLAY','OFF',0),('EXTEND','1 A ZONE',1),('MEMORY CARD','ON',1)],2)
    bank(328,62,'DIP SWITCH 2: ROUTES',[('STAGES PER RUN','5',1),('LANE SPREAD','NORMAL',1),('REPEAT ZONES','OFF',0),('SECRET LANES','ON',1),('ROUTE CLOCK','10 SEC',1)])
    bank(24,226,'DIP SWITCH 3: MACHINE',[('START RANK','20',1),('ATTRACT SOUND','ON',1),('FLASHING','SAFE',0),('TEXT SIZE','LARGE',1)])
    c.text('BOOKKEEPING',328,226,y_);c.rect(328,237,288,1,'#304880');yy=246
    for a,b in(('COINS IN','41'),('RUNS STARTED','33'),('RUNS CLEARED','4'),('1CC','1'),('AVERAGE RUN','38 MIN'),('ZONES SEEN','57 OF 166')): c.text(a,328,yy,w);c.text(b,612,yy,cy,al='r');yy+=14
    c.text('GOALS REACHED',24,384,y_);c.rect(24,395,592,1,'#304880')
    for i,v in enumerate([2,1,1,0,0]): x=24+i*120;c.text('GOAL %d'%(i+1),x,404,w);c.rect(x,416,104,8,'#102050');c.rect(x,416,v*48,8,cy)
    c.text('TRIGGER: FLIP   STICK: MOVE   B: EXIT AND RESTART MACHINE',320,452,'#6078a8',al='c')
    c.out('out/07_operator_mode.png',3,.0,.12)
if __name__=='__main__': boot();cont();dip()
