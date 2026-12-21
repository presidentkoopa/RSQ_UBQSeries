from guns import *
from c2 import rays,halftone,vgrad
from PIL import Image
import colorsys
AM='#ffb83c'
def hsv(h,s=1,v=1): return tuple(int(255*q) for q in colorsys.hsv_to_rgb(h%1,s,v))
def gif(fr,p,ms):
    ims=[Image.fromarray(x).quantize(220,dither=0) for x in fr];ims[0].save(p,save_all=True,append_images=ims[1:],duration=ms,loop=0)
def rtext(c,t,x,y,k,ph,al='l',glow=.35,s=1.0,spread=.035,diag=.006):
    m=big(t,k,True);h,w=m.shape
    if al=='c':x-=w//2
    if al=='r':x-=w
    yy,xx=np.mgrid[0:h,0:w];H=((xx/(8*k))*spread+yy*diag+ph)%1
    H=np.floor(H*24)/24;im=np.zeros((h,w,3),np.uint8);im[...,0]=(H*179).astype(np.uint8);im[...,1]=int(255*s);im[...,2]=255
    im=cv2.cvtColor(im,cv2.COLOR_HSV2RGB);o=outline(m,max(1,k//3));c.put(m,x+max(1,k//2),y+max(1,k//2),'#1a1030');c.put(m,x,y,im,glow)
def menu(f,N_):
    c=Cv(400,300,'#000000');ph=f/N_
    rtext(c,'RADIANT',200,22,5,-ph,'c');rtext(c,'SILVERGUN QUEST',200,68,3,-ph+.25,'c')
    c.text('DOOM ARCADE VR',200,100,'#ffffff',al='c')
    I=[('INSERT COIN','#ffe040'),('INSERT CARD','#40e0ff'),('CHOOSE A ROUTE','#60ff50'),('HALL OF FAME','#ff60c0'),('OPERATOR','#ff9030'),('STAFF ROLL','#b080ff')]
    for i,(t,k) in enumerate(I):
        y=128+i*19
        if i==0:
            if f%16<12: c.text(t,140,y,k,2,glow=.5,sh='#603000')
            c.text(t,140,y,k,2,alpha=.35);fx=112+2*math.sin(ph*4*math.pi);blit(c,spr('soul','Red',fr='AB'[(f//4)%2]),fx,y+20,.55)
        else: c.text(t,140,y+4,k,1,glow=.2)
    cast=[('imp','Green'),('demon','FireBlu'),('zombie','Yellow'),('knight','Purple'),('rev','Cyan'),('baron','Red'),('imp','Blue'),('chain','White')]
    W=8*62
    for i,(n,t) in enumerate(cast):
        x=(i*62-f*W/N_/4*1)%W-40
        blit(c,spr(n,t,fr='ABCD'[(f//4)%4]),x,286,.62 if n in('baron','knight','rev') else .7)
    c.rect(0,287,400,13,'#000000');c.text('1UP 000000',6,4,'#ff5050');c.text('HI 990000',200,4,'#ffffff',al='c');c.text('CREDITS 02',394,4,'#50ff70',al='r');c.text('1,047 MAPS READY',200,290,'#8080a0',al='c')
    return c.out(None,2,.7)
def card():
    pr=PROF['Synthwave'];c=corridor(640,480,pr[0],pr[1]);c.a=(c.a*.62).astype(np.uint8);c.gl=(c.gl*.6).astype(np.uint8)
    for n,t,x,z in(('imp','Purple',-95,560),('caco','Cyan',95,640)): place(c,n,t,x,z,y=40 if n=='caco' else 0)
    # the card: a sheared slab, my own design
    W,H=150,190;q=Cv(W,H,'#000000');q.rect(0,0,W,H,'#d8203c')
    for y in range(H): q.rect(0,y,W,1,mix('#ff4860','#8a1030',y/H))
    for i in range(7): q.rect(10+i*19,H-22,13,22,'#ffd050');q.rect(10+i*19,H-22,13,3,'#fff4b0')
    q.rect(12,12,W-24,104,'#120818');q.box(12,12,W-24,104,'#ffe0a0',2);rays(d:=Cv(W-28,100),(W-28)//2,56,['#3a1870','#5a2aa0'],18);q.a[14:114,14:W-14]=d.a;blit(q,spr('cyber','Abyss'),W//2,115,.88,ol=('#000000',1))
    q.text('RSQ CARD',W//2,124,'#ffffff',2,'c',sh='#500818');q.text('SLOT 1',W//2,145,'#ffd0a0',al='c')
    P=np.float32([[0,0],[W,0],[W,H],[0,H]]);D=np.float32([[62,118],[216,92],[232,318],[84,336]]);M=cv2.getPerspectiveTransform(P,D);al=np.full((H,W),255,np.uint8);
    for s in range(12,0,-1):
        T=np.float32([[1,0,s],[0,1,s*.35],[0,0,1]])@M;m=cv2.warpPerspective(al,T,(640,480),flags=0)>0;c.put(m,0,0,mix('#4a0818','#a01838',1-s/12))
    m=cv2.warpPerspective(al,M,(640,480),flags=0)>0;im=cv2.warpPerspective(q.a,M,(640,480),flags=0);c.gl[m]=0;c.put(m,0,0,im,.16)
    e=outline(m,2)[2:-2,2:-2]&~m;c.put(e,0,0,'#ff90a0',.7)
    for i in range(3): 
        mm=np.zeros((480,640),np.uint8);cv2.ellipse(mm,(154,392),(70+i*18,12+i*4),0,0,360,255,2);c.put(mm>0,0,0,['#ffffff','#40e0ff','#b040ff'][i],.9,.9-.25*i)
    # its blocks
    X,Y=286,60;c.gl[Y:Y+350,X:X+334]=0;c.rect(X,Y,334,350,'#080612',.86);c.box(X,Y,334,350,'#40e0ff',2,.8);c.text('RUNS ON THIS CARD',X+14,Y+13,'#ffffff',2,sh='#204060')
    S=[('cyber','Red','ACEH','4'),('baron','FireBlu','ABD','3'),('caco','Cyan','A','1'),('vile','White','ACFJO','5'),('fatso','Green','AB','2'),('rev','Purple','ACE','3')]
    for i in range(12):
        x=X+14+(i%4)*77;y=Y+42+(i//4)*70;f=i<len(S);col=TC[S[i][1]] if f else '#2a2440';c.rect(x,y,72,64,mix('#080612',col,.35) if f else '#100c1c');c.box(x,y,72,64,col,2 if i==0 else 1,.7 if i==0 else 0)
        if f:
            s=spr(S[i][0],S[i][1]);k=min(56/s.shape[0],60/s.shape[1]);blit(c,s,x+36,y+61,k,ol=('#000000',1))
        else: c.text('EMPTY',x+36,y+28,'#4a4068',al='c')
    c.box(X+11,Y+39,78,70,'#ffffff',2,.9)
    y=Y+262;c.rect(X+14,y,306,1,'#40e0ff');c.text('RUN 1',X+14,y+10,AM,2);c.text('RANK 72',X+320,y+10,'#ff5030',2,'r')
    for i,(z,k) in enumerate(zip('ACEH?',['#58d838','#30d0c8','#3878f8','#ff3020','#40365a'])):
        c.rect(X+14+i*30,y+34,22,20,k);c.text(z,X+25+i*30,y+40,'#ffffff',al='c')
        if i<4:c.rect(X+37+i*30,y+43,6,2,'#ffffff')
    c.text('2 LIVES',X+320,y+34,'#ffffff',al='r');c.text('218,400',X+320,y+46,'#ffffff',al='r');c.text('GRAB THE CARD TO SAVE AND LEAVE',X+14,y+68,'#80e8ff')
    pix(c,'MEMORY CARD',320,14,4,['#ffffff','#c0f8ff','#50d0ff','#4080ff'],'#101040',2,3,.5)
    c.text('NO MENU. IT FLOATS IN THE ROOM. PUSH IT INTO THE SLOT ON YOUR WAY BACK IN.',320,440,'#ffffff',al='c',sh='#000000') if False else c.text('IT FLOATS IN THE ROOM. TAKE IT WITH YOU. THE RUN WAITS.',320,440,'#ffffff',al='c',sh='#000000')
    c.out('out/26_memory_card.png',3,.6)
def staff():
    c=Cv(640,480,'#000000')
    pix(c,'STAFF ROLL',320,14,4,['#ffffff','#ffe860','#ff9820','#ff4828'],'#30104a',2,3,.5)
    R=[('DESIGN AND DIRECTION','PRESIDENTKOOPA','cyber','Red'),('PROGRAMMED BY','CLAUDE','vile','White'),('THE ENGINE','TEAM BEEF / EMAWIND84','master','Abyss'),('BRUTAL DOOM','SERGEANT MARK IV','baron','FireBlu'),('GUN BONSAI','TOXICFROG','fatso','Green'),('COLOURFUL HELL','HEGE CACTUS','caco','Purple'),('THE SCORING','IJON','rev','Yellow'),('THE GRAPPLE','JPALOMO','knight','Cyan'),('DAMAGE NUMBERS','XASER ACHERON','imp','Blue'),('HP BARS','COLDCITE','chain','White')]
    for i,(a,b,n,t) in enumerate(R):
        x=16+(i%2)*308;y=62+(i//2)*66;col=TC[t] if t!='Abyss' else '#9070ff'
        for r in range(60): c.rect(x,y+r,300,1,mix('#000000',col,.04+.24*r/60))
        c.rect(x,y+59,300,1,col,1,.6);s=spr(n,t);k=min(54/s.shape[0],62/s.shape[1]);blit(c,s,x+33,y+59,k)
        c.text(a,x+68,y+14,mix(col,'#ffffff',.35));kk=2 if len(b)<=14 else 1;c.text(b,x+68,y+28+(4 if kk==1 else 0),'#ffffff',kk,glow=.25)
    c.rect(0,398,640,1,AM,1,.6);c.text('AND THE GAMES THAT RAISED US',320,406,AM,al='c')
    c.text('GUNSTAR HEROES   STREETS OF RAGE 2   METAL SLUG X   PHANTASY STAR IV',320,424,'#ff80c0',al='c')
    c.text('STREET FIGHTER II   MEGA MAN X3   PAINKILLER   KIRBY MASS ATTACK',320,438,'#80e0ff',al='c');c.text('EVERY NAME ROLLS BY. THIS IS PAGE 1.',320,460,'#8070a0',al='c')
    c.out('out/28_staff_roll.png',3,.55)
def count(f,n,T):  # n seconds left, f frame in second, T frames per second
    O=['White','Black','Abyss','Red','Gray','FireBlu','Yellow','Brown','Cyan','Purple'];t=O[n];col=TC[t] if t!='Black' else '#7070a0';e=(9-n)+f/T
    c=Cv(400,300,'#000000');rays(c,278,150,[mix('#000000',col,.30),mix('#000000',col,.16)],24,ph=e*.12) 
    halftone(c,'#000000',190,300,8);k=.75+e*.165;blit(c,spr('cyber','Red',fr='ABCD'[int(e*3)%4]),278,190+k*52,k,mul=.35+.05*e,ol=('#000000',2))
    p=max(0,1-f/3);kk=12;m=big(str(n),16 if f==0 else 12,True);kk=m.shape[0]//8;x=104-m.shape[1]//2;y=154-m.shape[0]//2
    c.put(outline(m,6),x-6,y-6,'#000000');c.put(outline(m,3),x-3,y-3,'#ffffff');c.put(m,x,y,bands(m.shape[0],['#ffffff',mix(col,'#ffffff',.5),col,mix(col,'#000000',.25),mix(col,'#000000',.5)]),.4+.4*p)
    c.rect(0,0,400,44,'#000000');rt='CONTINUE?';pix(c,rt,200,10,3,['#ffffff','#ffe860','#ff9820','#ff4828'],'#30104a',2,2,.5)
    c.rect(0,264,400,36,'#000000');c.text('PULL THE TRIGGER',200,270,'#ffffff' if f<T//2 else AM,1,'c',glow=.4);c.text('CREDITS 02',200,285,'#50ff70',al='c')
    return c.out(None,2,.6)
def exits():
    c=Cv(640,480,'#080610');pix(c,'EVERY EXIT. ONE ROOM.',320,12,3,['#ffffff','#a0ffe0','#30e0c0','#2080e0'],'#101040',2,2,.5)
    P=[('A SWITCH','Hellfire','513 MAPS'),('A DOORWAY','Neon Arcade','581 MAPS'),('A TINY CLOSET','Toxic Waste','635 UNDER 128 WIDE'),('A DEAD BOSS','Blood Moon','NO EXIT AT ALL')]
    for i,(a,pr,b) in enumerate(P):
        x=14+i*155;q=corridor(147,96,PROF[pr][0],PROF[pr][1],half=[90,120,46,150][i],end=[260,900,130,700][i],f=88)
        if i==0: q.rect(62,30,24,32,'#30343c');q.box(62,30,24,32,'#a0a8b8');q.rect(70,36,8,18,'#ff3020',1,.8)
        if i==1:
            q.rect(56,24,35,44,'#000000');q.box(56,24,35,44,'#40ffb0',2,.9);q.text('EXIT',74,14,'#ff4030',al='c',glow=.7)
        if i==2: q.rect(48,56,52,8,'#50ff50',.8,.9);q.rect(40,16,68,56,'#40ff40',.12,.4)
        if i==3: blit(q,spr('baron','Red'),74,84,.95,ol=('#000000',1));q.line((44,18),(104,82),'#ffffff',3,.8);q.line((104,18),(44,82),'#ffffff',3,.8)
        c.a[50:146,x:x+147]=q.a;c.gl[50:146,x:x+147]=q.gl;c.box(x,50,147,96,AM,1,.4);c.text(a,x+73,152,'#ffffff',al='c');c.text(b,x+73,164,'#a090c0',al='c')
        cx=x+73;tx=320+(cx-320)*.62
        for s in range(8):
            u=s/7;c.rect(cx+(tx-cx)*u-1,176+u*24,3,2,'#40ffe0',1,.8)
    im=cv2.cvtColor(cv2.imread('out/15_neon_fork.png'),cv2.COLOR_BGR2RGB);w=346;h=int(w*im.shape[0]/im.shape[1]);r=cv2.resize(im,(w,h),interpolation=cv2.INTER_AREA);y=208;h=min(h,472-y-4);X=320-w//2;c.a[y:y+h,X:X+w]=r[:h];c.box(X-2,y-2,w+4,h+4,'#40ffe0',2,.9)
    for i,(l) in enumerate(['WE BUILD','THIS ROOM','ONCE.']): c.text(l,14,250+i*20,'#ffffff',2 if i==2 else 1)
    for i,(l) in enumerate(['ALWAYS THE','RIGHT SIZE.','NO FAKE-OUTS.']): c.text(l,626,250+i*20,'#ffffff',al='r')
    c.out('out/30_every_exit_one_room.png',3,.45)
if __name__=='__main__':
    N_=64;
    T=10;fr=[count(f,n,T) for n in range(9,-1,-1) for f in range(T)];gif(fr,'out/29_continue_countdown.gif',100)
    card();staff()
    a=[Image.open('out/27_menu_in_color.gif')];b=Image.open('out/29_continue_countdown.gif');o=[]
    a[0].seek(3);o.append(np.array(a[0].convert('RGB')))
    for k in(0,45,95): b.seek(k);o.append(np.array(b.convert('RGB')))
    cv2.imwrite('crop.png',np.vstack([np.hstack(o[:2]),np.hstack(o[2:])])[:,:,::-1])
    L=[cv2.resize(cv2.imread('out/'+p),(1280,960),interpolation=cv2.INTER_AREA) for p in('26_memory_card.png','28_staff_roll.png','30_every_exit_one_room.png')];cv2.imwrite('crop2.png',np.vstack(L[:2]));cv2.imwrite('crop3.png',L[2])
