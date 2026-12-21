from kit import *
R=json.load(open('route.json'));N={r['z']:dict(r,m=find(r['set'],r['map'])) for r in R}
AM='#ffb83c';TEAL='#1c6878';DT='#0a2a38';RED='#ff3a28';W='#f0f4ff'
def mb(m): return max(1,min(5,round(m['mon']/124)))
def frame(cv,l,r):
    cv.rect(0,0,cv.w,15,DT);cv.rect(0,15,cv.w,1,TEAL);cv.text(l,8,4,AM);cv.text(r,cv.w-8,4,AM,al='r')
def node_xy(r): 
    s,j=r['s'],r['j'];return 214+(j-s/2)*80, 414-s*87
def route(cur='E',path='ACE',choice='I',out='out/03_route_map.png'):
    c=Cv(640,480,'#020812')
    for y in range(16,480,16): c.rect(0,y,424,1,'#061420')
    for x in range(0,424,16): c.rect(x,16,1,464,'#061420')
    frame(c,'ROUTE MAP',"TODAY'S BOARD 12-21  SEED 1221")
    lk={}
    for r in R:
        if r['s']<4:
            a=node_xy(r)
            for d in(0,1):
                t=next(q for q in R if q['s']==r['s']+1 and q['j']==r['j']+d);b=node_xy(t)
                on=r['z'] in path and (t['z'] in path)
                op=r['z']==cur
                col=AM if on else ('#ffffff' if op else TEAL)
                for i in range(0,40):
                    if not on and i%2: continue
                    u=i/40;v=(i+1)/40;p=(a[0]+(b[0]-a[0])*u,a[1]-30+(b[1]+30-a[1]+30)*u);q=(a[0]+(b[0]-a[0])*v,a[1]-30+(b[1]+30-a[1]+30)*v)
                    c.line(p,q,col,2 if on or op else 1,.7 if on or op else 0)
    for r in R:
        x,y=node_xy(r);m=N[r['z']]['m'];col=MC[m['motif']];w,h=66,58;bx=(x-w//2,y-h//2,w,h)
        opt=r['z'] in 'HI';done=r['z'] in path[:-1];now=r['z']==cur
        c.rect(*bx,'#020c18');reach=done or now or opt or r['s']>3 or (r['s']==4)
        live=done or now or opt
        drawmap(c,m,(bx[0]+5,bx[1]+5,w-10,h-16),dim(col,1 if live else .45),dim(col,.3 if live else .16),.55 if live else 0)
        c.box(*bx,AM if (done or now) else (W if opt else dim(col,.55)),2 if live else 1,.8 if live else 0)
        c.rect(bx[0],bx[1]+h-10,w,10,AM if done or now else (W if opt else dim(col,.55)))
        c.text(r['z'],bx[0]+4,bx[1]+h-9,'#02080f');c.text('%dK'%round(m['hp']/1000),bx[0]+w-4,bx[1]+h-9,'#02080f',al='r')
        if m['sexit']: c.text('?',bx[0]+w-10,bx[1]+4,'#ff60e0',glow=1)
        if r['s']==4: c.text('GOAL %d'%(r['j']+1),x,y-h//2-11,AM if live else TEAL,al='c')
    x,y=node_xy(N[cur]);c.rect(x-w//2,y-h//2,27,11,AM);c.text('1UP',x-w//2+2,y-h//2+2,'#02080f')
    c.text('< EASY',30,462,'#58d868');c.text('HARD >',398,462,RED,al='r')
    # panel
    m=N[choice]['m'];col=MC[m['motif']];X=436
    c.rect(424,16,216,464,'#04101c');c.rect(424,16,1,464,TEAL)
    c.text('ZONE',X,30,AM);c.text(choice,X+36,24,RED,8,smooth=True,glow=.8)
    c.text('STAGE 4',626,30,W,al='r');c.text(m['motif'],626,42,col,al='r');c.text('RIGHT LANE',626,54,'#8098a8',al='r')
    c.rect(X,92,192,1,TEAL)
    t=m['title'].upper().split();ln=[];cur_=''
    for w_ in t:
        if len(cur_+' '+w_)>11: ln.append(cur_);cur_=w_
        else: cur_=(cur_+' '+w_).strip()
    ln.append(cur_)
    yy=100
    for q in ln: c.text(q,X,yy,W,2,smooth=True);yy+=19
    c.text(m['set']+'  '+m['map'],X,yy+3,'#6a8898');yy+=18
    c.rect(X,yy,192,112,'#020812');c.box(X,yy,192,112,DT);f=drawmap(c,m,(X+8,yy+8,176,96),col,dim(col,.32),.6)
    for p in m['mons']:
        q=f(p);c.rect(q[0],q[1],1+(p[2] in(16,7,64)),1+(p[2] in(16,7,64)),RED,1,.8)
    yy+=122
    for a,b,k in[('HOSTILES',m['mon'],W),('TOTAL HP',format(m['hp'],','),W),('HEAVIES',m['boss'],RED),('MINIBOSS',mb(m),AM),('SECRETS',m['secrets'],W),('BEST','--:--','#6a8898')]:
        c.text(a,X,yy,'#6a8898');c.text(b,628,yy,k,al='r');c.rect(X,yy+10,192,1,DT);yy+=15
    c.rect(X,424,192,34,AM,1,.12);c.text('TAKE RIGHT',X+96,433,'#02080f',2,'c',smooth=True)
    c.text('GRIP: LOOK   TRIGGER: GO',X+96,464,'#6a8898',al='c')
    c.out(out,3,.8,.10)
def cab(out='out/01_insert_coin_cabinet.png'):
    c=Cv(480,600,'#050308')
    # side panels with stripes
    for y in range(600):
        k=y/600;c.a[y,:]=(int(10+8*k),int(8+4*k),int(20+10*k))
    for i,col in enumerate(['#ffb83c','#ff6a28','#e02818','#7a1030']):
        for sx in(0,1):
            P=np.array([[-10+i*13,600],[2+i*13,600],[46+i*6,150+i*8],[46+i*6-5,60]],np.int32)
            if sx:P[:,0]=480-P[:,0]
            m=np.zeros((600,480),np.uint8);cv2.fillPoly(m,[P],255);c.put(m>0,0,0,col)
    # marquee
    c.rect(44,14,392,84,'#000000');c.a[18:94,48:432]=ramp(76,[(0,'#200418'),(.45,'#c01c18'),(.75,'#ff8a20'),(1,'#ffe070')])[:,None]
    for i in range(24):
        y=62+int(i*i*.075); 
        if y<94:c.rect(48,y,384,1,'#60102a',.7)
    gm=np.zeros((600,480),np.uint8)
    for x in range(-24,25): cv2.line(gm,(240+x*9,62),(240+x*42,94),255,1)
    gm[:,:48]=0;gm[:,432:]=0;gm[94:]=0;c.put(gm>0,0,0,'#8a1a28')
    c.rect(48,18,384,76,'#ffffff',0,.0)
    m=big('RSQ DOOM ARCADE',3,False);m=big('DOOM ARCADE',4,True)
    o=outline(m,2);x=240-m.shape[1]//2
    c.put(o,x-2+3,34+3,'#000000');c.put(o,x-2,34,'#180008')
    c.put(m,x,36,bands(m.shape[0],['#ffffff','#fff0a0','#ffd040','#ff9820','#e04818','#ffd040','#fff0a0']),.5)
    c.text('RADIANT SILVERGUN QUEST',240,24,'#fff0c0',al='c',sh='#300010');c.text('166 MAPS ON BOARD',240,80,'#2a0410',al='c')
    c.box(44,14,392,84,'#806040',2)
    # monitor
    MX,MY,MW,MH=60,114,360,300
    for i in range(12): c.box(MX-12+i,MY-12+i,MW+24-2*i,MH+24-2*i,dim('#3a3444',.3+i*.03))
    s=Cv(MW,MH,'#01060e')
    s.text('1UP',30,6,RED);s.text('000000',14,16,W);s.text('HI-SCORE',180,6,RED,al='c');s.text('221,900',180,16,W,al='c');s.text('SEED',318,6,RED);s.text('1221',318,16,W)
    # ghost route of real maps
    for r in R:
        xx=180+(r['j']-r['s']/2)*62;yy=202-r['s']*38;m=N[r['z']]['m']
        if r['s']<4:
            for d in(0,1): s.line((xx,yy-4),(180+(r['j']+d-(r['s']+1)/2)*62,202-(r['s']+1)*38),'#0c3040')
    for r in R:
        xx=180+(r['j']-r['s']/2)*62;yy=202-r['s']*38;m=N[r['z']]['m']
        s.rect(xx-22,yy-16,44,32,'#01060e');drawmap(s,m,(xx-21,yy-15,42,30),dim(MC[m['motif']],.75),dim(MC[m['motif']],.2),.35)
    
    m=big('RSQ',7,False);m=big('INSERT COIN',4,True);o=outline(m,1)
    xx=180-m.shape[1]//2;s.put(o,xx-1,227,'#3a1400');s.put(m,xx,228,bands(m.shape[0],['#fff4c0','#ffd860','#ffb83c','#ff8a20']),1)
    s.text('CHOOSE YOUR ROUTE. 15 ZONES. 5 GOALS.',180,267,'#58b8c8',al='c')
    s.text('CREDIT 00',352,288,W,al='r');s.text('1 COIN 3 LIVES',8,288,'#6a8898')
    a=s.a;c.a[MY:MY+MH,MX:MX+MW]=a;c.gl[MY:MY+MH,MX:MX+MW]=s.gl
    # curved glass glint
    for i in range(70): c.rect(MX+MW-90+i,MY+4+i//3,1,1,'#ffffff',.12)
    # control panel
    P=np.array([[34,446],[446,446],[470,484],[10,484]],np.int32);m=np.zeros((600,480),np.uint8);cv2.fillPoly(m,[P],255);c.put(m>0,0,0,'#1c1826');cv2.polylines(m:=np.zeros((600,480),np.uint8),[P],True,255,1);c.put(m>0,0,0,'#5a5068')
    for x,col in((120,'#e02818'),(360,'#2878e0')):
        q=np.zeros((600,480),np.uint8);cv2.ellipse(q,(x,467),(15,7),0,0,360,255,-1);c.put(q>0,0,3,'#08060c');c.put(q>0,0,0,col,.5);q[:]=0;cv2.ellipse(q,(x-3,464),(7,3),0,0,360,255,-1);c.put(q>0,0,0,'#ffffff',alpha=.35)
    c.text('MAIN HAND',142,463,'#a898b8');c.text('OFF HAND',338,463,'#a898b8',al='r')
    # coin door
    c.rect(140,498,200,96,'#14121a');c.box(140,498,200,96,'#4a4456',2);c.rect(150,508,180,76,'#0c0a10')
    for x in(168,268):
        c.rect(x,514,46,40,'#2a2632');c.box(x,514,46,40,'#6a6278');c.rect(x+20,520,6,28,'#000000');c.rect(x+22,522,2,24,AM,1,1)
        c.rect(x+4,560,38,15,'#d02818' if x<200 else '#3a1410',1,.9 if x<200 else 0);c.text('COIN',x+23,564,'#ffe8c0' if x<200 else '#80402a',al='c')
    # the coin on its way in
    q=np.zeros((600,480),np.uint8);cv2.ellipse(q,(191,512),(11,13),0,0,360,255,-1);c.put(q>0,0,0,'#a86008');q[:]=0;cv2.ellipse(q,(190,511),(9,11),0,0,360,255,-1);c.put(q>0,0,0,'#ffd040',.9);q[:]=0;cv2.ellipse(q,(190,511),(6,8),0,0,360,255,1);c.put(q>0,0,0,'#a86008');c.text('1',187,508,'#a86008');c.rect(188,520,6,28,'#000000');c.rect(190,524,2,20,AM,1,1)
    c.out(out,3,.95,.0)
if __name__=='__main__': route();cab()
