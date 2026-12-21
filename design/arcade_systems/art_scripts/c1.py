from world import *
def horde():
    P=PROF['Toxic Rainbow'];c=corridor(640,480,P[0],P[1],'tech',half=230,camh=62,top=200,seg=150,gh=100,dark=.34,hz=196,strength=1.35)
    # floor grid carries the room color
    f,hz=c.f,196
    for y in range(hz+4,480):
        z=62*f/(y-hz);col=C(P[0][int(z//150)%6]);r=c.a[y].astype(float);xx=(np.arange(640)-320)*z/f;ln=(np.abs((xx+32)%64-32)<max(.8,z*.0035))|((z%64)<max(1.2,z*.012))
        ln&=np.abs(xx)<230;r+=np.array(col)*.10;r[ln]=r[ln]*.3+np.array(col)*.75;c.a[y]=np.clip(r,0,255);c.gl[y][ln]=np.array(dim(col,.35))
    order=['Red','FireBlu','Yellow','Green','Cyan','Blue','Purple','Abyss','White']
    rr=random.Random(11);L=[];kinds=['zombie','imp','shotgun','demon','chain','imp','knight','rev','fatso','baron','vile','demon']
    z=1700;i=0
    while z>262:
        n=9 if z>1000 else (8 if z>600 else (6 if z>380 else 4))
        for j in range(n):
            x=-200+j*400/(n-1)+rr.uniform(-14,14);k=kinds[(i*5+j*7)%12]
            if z<420 and k in('fatso','vile'):k=rr.choice(['imp','demon','rev'])
            L.append((z+rr.uniform(-14,14),x,k,order[(i+j)%9],rr.choice('ABCD')))
        z-=62 if z>700 else 78;i+=1
    L+=[(560,-170,'caco','Purple','A'),(520,150,'caco','Green','A'),(900,20,'pain','Yellow','A'),(760,110,'caco','FireBlu','A'),(700,-60,'soul','Cyan','A'),(430,20,'soul','Blue','A'),(1000,-150,'caco','Red','A'),(1000,170,'pain','Blue','A')]
    fly={'caco','pain','soul'};L.sort(reverse=True)
    place(c,'cyber','FireBlu',-10,1500,k=2.3);place(c,'cyber','White',-190,1650,k=1.6);place(c,'cyber','Green',180,1650,k=1.6)
    for z,x,k,t,fr in L:
        s=spr(k,t,'b',None if k in fly or k in('rev','vile') else fr);px,py,sc=c.proj(x,z,(95+20*math.sin(x)) if k in fly else 0)
        m=np.zeros((480,640),np.uint8);p0=c.proj(x,z,0);cv2.ellipse(m,(int(p0[0]),int(p0[1])),(max(1,int(s.shape[1]*sc*.42)),max(1,int(5*sc))),0,0,360,255,-1);c.put(m>0,0,0,'#000000',0,.5)
        rim=.18;q=np.array(C(P[0][int(z//150)%6]),float)/255;blit(c,s,px,py+2*sc,sc,mul=.62+.55/(1+z/700.),tint=(1-rim)+rim*2*q)
    pix(c,'EVERY COLOR AT ONCE',320,20,2,['#ffffff','#ffe860','#ff9820'],'#301060',1,2,.4)
    c.text('ZONE O   RANK 96',320,44,'#ffffff',al='c',sh='#000000')
    c.text('1UP',18,14,'#ff5038',sh='#000000');c.text('218,400',18,25,'#ffffff',sh='#000000');c.text('HI 221,900',622,14,'#ffb83c',al='r',sh='#000000');c.text('CREDIT 01',622,25,'#ffffff',al='r',sh='#000000')
    c.out('out/10_every_color_at_once.png',3,.8)
def ladder():
    rows=TI;W_,H_=640,960;c=Cv(W_,H_,'#08060e')
    names=['zombie','imp','demon','caco','baron','rev','fatso','cyber'];HPm=[1,1.17,1.33,1.5,1.67,1.83,2.0,2.17,2.33,2.5,None,None,None]
    tags=['AS THEY COME','ACID UNDERFOOT','IT ZAPS','EXTRA SHOT','FROST. IT HOPS','HEALS ITS FRIENDS','FLAMES','TWIN FLAMES','STONE. NO FLINCH','RAGE','IT PHASES OUT','TAKES X0.6 DAMAGE','TAKES X0.6 DAMAGE']
    pix(c,'KNOW YOUR COLORS',320,20,4,['#ffffff','#ffe860','#ff9820','#ff4828'],'#30104a',2,3,.5)
    c.text('THE COLOR IS THE DANGER. IT GOES UP AS YOU DO.',320,62,'#c8b8e0',al='c')
    y=80;rh=65
    for i,t in enumerate(rows):
        col=TC[t];yy=y+i*rh
        g=np.zeros((rh,W_,3),np.uint8)
        for r in range(rh): g[r,:]=mix('#08060e',col,.06+.50*(r/rh)**2)
        c.a[yy:yy+rh,:]=g;c.rect(0,yy+rh-2,W_,2,col,1,.8)
        c.text(i+1,10,yy+10,col,2);c.text(t.upper(),46,yy+8,'#ffffff',2 if len(t)<8 else 1,sh='#000000')
        c.text(tags[i],10,yy+34,mix(col,'#ffffff',.55),sh='#000000')
        c.text('HP X%.2f'%HPm[i] if HPm[i] else 'BOSS FIGHTS ONLY',10,yy+47,'#ffffff',sh='#000000')
        x=196
        for n in names:
            s=spr(n,t);k=1.0 if s.shape[0]<62 else 60/s.shape[0]
            if n in('caco',):k=.85
            blit(c,s,x+22,yy+rh-3,k,ol=('#000000',1));x+=56
    c.rect(0,y+13*rh,W_,H_,'#08060e');c.text('INSERT COIN',320,H_-24,'#ffb83c',al='c',glow=.8)
    c.out('out/11_know_your_colors.png',2,.6)
horde();ladder()
