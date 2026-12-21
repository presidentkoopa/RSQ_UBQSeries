from c2 import *
import s1
AM='#ffb83c'
def coin(c,x,y,r,ph):
    w=max(1,int(r*abs(math.cos(ph))));m=np.zeros((c.h,c.w),np.uint8);cv2.ellipse(m,(int(x),int(y)),(w+1,r+1),0,0,360,255,-1);c.put(m>0,0,0,'#6a3400');m[:]=0;cv2.ellipse(m,(int(x),int(y)),(w,r),0,0,360,255,-1);c.put(m>0,0,0,'#ffc828',.25);m[:]=0
    if w>3: cv2.ellipse(m,(int(x),int(y)),(max(1,w-2),r-2),0,0,360,255,1);c.put(m>0,0,0,'#a86008');c.rect(x-w*.4,y-r*.5,max(1,w*.25),max(1,r*.5),'#fff8c0')
def goal():
    c=Cv(640,480);rays(c,320,300,['#ff2090','#ff5030','#ffa020','#ffe030'],32);yy,xx=np.mgrid[0:480,0:640];r=np.hypot(xx-320,yy-300)/460;c.a=(c.a*np.clip(1.2-r[:,:,None]*.8,.3,1)).astype(np.uint8);halftone(c,'#2a0830',330,480,8)
    rr=random.Random(9)
    for i in range(70): coin(c,rr.uniform(0,640),rr.uniform(96,300),rr.randint(4,9),rr.uniform(0,3.1))
    # the whole cast, back row to front row
    rows=[(338,1.25,[('cyber','Red'),('master','Abyss'),('cyber','White')],[120,320,520]),(372,1.1,[('fatso','Green'),('caco','Cyan'),('pain','Purple'),('caco','Yellow'),('fatso','Blue')],[70,190,320,450,570]),
     (396,1.15,[('baron','Red'),('rev','Purple'),('knight','Yellow'),('vile','White'),('baron','FireBlu'),('rev','Green'),('knight','Blue')],[40,130,225,320,412,510,602]),
     (420,1.1,[('imp','Green'),('zombie','Red'),('demon','FireBlu'),('chain','Purple'),('imp','Cyan'),('soul','Red'),('demon','Blue'),('shotgun','Yellow'),('imp','Red'),('chain','Green'),('demon','Purple')],[24,82,142,202,262,320,380,440,500,556,616])]
    for y,k,L,X in rows:
        for (n,t),x in zip(L,X): blit(c,spr(n,t),x,y,k*(1.35 if n=='cyber' else (.95 if n=='master' else 1)),ol=('#000000',2))
    c.rect(0,418,640,62,'#0a0610');c.rect(0,418,640,3,AM,1,.8)
    m=big('GOAL 3!',8,True);x=320-m.shape[1]//2;pt=outline(m,5);c.put(pt,x-5+5,17+5,'#000000',0,.7);c.put(pt,x-5,17,'#401050');c.put(outline(m,2),x-2,20,'#ffffff');c.put(m,x,22,bands(64,['#fff8c0','#ffe840','#ffb820','#ff7020','#ff3030','#d02070']),.35)
    c.text('THE MIDDLE ROAD',320,98,'#ffffff',2,'c',sh='#401050')
    T=[N[z]['m'] for z in 'ACEIM']
    for i,(z,k) in enumerate(zip('ACEIM',['#58d838','#30d0c8','#3878f8','#b848e0','#ff3020'])):
        X=20+i*38;c.rect(X,430,26,26,k,1,.3);c.box(X,430,26,26,'#ffffff');c.text(z,X+13,436,'#ffffff',2,'c',sh='#000000')
        if i<4:c.rect(X+27,442,10,3,'#ffffff')
    c.text('%d HOSTILES CLEARED'%sum(t['mon'] for t in T),224,432,'#ffffff');c.text('%s HP CHEWED THROUGH'%format(sum(t['hp'] for t in T),','),224,446,AM);c.text('1CC',624,428,'#ffe040',3,'r',sh='#a02000',glow=.5);c.text('NO CONTINUES',624,460,'#ffffff',al='r');c.text('TAKE THE HARD LANE NEXT TIME.',20,464,'#b090c0')
    c.out('out/18_goal.png',3,.5)
def scores():
    c=Cv(640,480,'#06040c')
    rr=random.Random(3)
    for i in range(150): c.rect(rr.randint(0,639),rr.randint(0,479),1,1,rr.choice(['#5050a0','#a0a0ff','#603080']))
    pix(c,'HALL OF FAME',320,14,4,['#ffffff','#ffe860','#ff9820','#ff4828'],'#30104a',2,3,.5)
    c.text('EVERYONE THIS MACHINE IS BUILT ON',320,54,'#c0a8e0',al='c')
    H=[('XSR','XASER','DAMAGE NUMBERS','caco'),('CLD','COLDCITE','HP BARS','fatso'),('IJN','IJON','THE SCORING','rev'),('M8F','M8F','GRAVEYARDS','vile'),('TOX','TOXICFROG','GUN BONSAI','baron'),('MIK','MIKK','CHAMPIONS','knight'),('TRT','TARTLMAN','MINIBOSSES','cyber'),('JPL','JPALOMO','THE HOOKSHOT','demon'),('ERM','ERMAC','HANDS AND HUD','chain'),('YHL','YHOLL','LEGENDOOM','imp')]
    TT=['Red','FireBlu','Yellow','Purple','Abyss','Blue','Cyan','Green','White','Brown'];sc=990000
    c.text('RANK',24,74,'#8070a0');c.text('SCORE',94,74,'#8070a0');c.text('NAME',214,74,'#8070a0');c.text('FOR',300,74,'#8070a0');c.text('ROUTE',616,74,'#8070a0',al='r')
    RT=['ACFJO','ACFJN','ACFIN','ACEIN','ACEIM','ACEHM','ABEHL','ABEHL','ABDGL','ABDGK']
    for i,(a,nm,wt,mo) in enumerate(H):
        y=86+i*34;col=TC[TT[i]]
        for r in range(32): c.rect(16,y+r,608,1,mix('#06040c',col,.10+.20*(r/32)))
        c.rect(16,y+31,608,1,col,1,.6);c.text(['1ST','2ND','3RD'][i] if i<3 else '%dTH'%(i+1),24,y+9,'#ffffff',2 if i<3 else 1,sh='#000000');c.text(format(sc-i*70000,','),94,y+9,'#ffffff',2,sh='#000000')
        c.text(a,214,y+8,col if TT[i]!='Abyss' else '#a080ff',2,sh='#000000',glow=.4);c.text(nm,300,y+7,'#ffffff',sh='#000000');c.text(wt,300,y+19,mix(col,'#ffffff',.5),sh='#000000')
        s=spr(mo,TT[i]);k=min(30/s.shape[0],46/s.shape[1]);blit(c,s,474,y+31,k,ol=('#000000',1))
        for j,z in enumerate(RT[i]): c.rect(521+j*19,y+8,17,16,mix(col,'#000000',.35));c.text(z,526+j*19,y+13,'#ffffff')
    c.rect(16,430,608,24,'#1a1030');c.box(16,430,608,24,AM);c.text('YOU',24,438,AM);c.text('218,400',94,438,'#ffffff');c.text('---',214,438,'#ffffff',glow=.6);c.text('ENTER YOUR INITIALS',300,438,AM,glow=.4)
    for j,z in enumerate('ACEI'): c.rect(521+j*19,434,17,16,'#8a5010');c.text(z,526+j*19,439,'#ffffff')
    c.text('PULL THE TRIGGER ON A NAME TO READ ITS CREDIT',320,464,'#8070a0',al='c')
    c.out('out/19_hall_of_fame.png',3,.55)
goal();scores()
