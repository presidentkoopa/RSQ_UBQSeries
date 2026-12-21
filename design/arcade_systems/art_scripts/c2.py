from world import *
from s1 import N,R
def rays(c,x,y,cols,n=24,ph=0):
    yy,xx=np.mgrid[0:c.h,0:c.w];a=(np.arctan2(yy-y,xx-x)/(2*math.pi)*n+ph)%len(cols)
    for i,k in enumerate(cols): c.a[(a>=i)&(a<i+1)]=C(k)
def halftone(c,col,y0,y1,step=6,up=True):
    for y in range(int(y0),int(y1),step):
        k=(y-y0)/(y1-y0);k=k if up else 1-k;r=k*step*.72
        for x in range(0,c.w+step,step):
            xx=x+(step//2 if (y//step)%2 else 0)
            if r>=.7: q=int(r);c.rect(xx-q,y-q,2*q+1,2*q+1,col)
def vgrad(c,a,b): 
    for y in range(c.h): c.a[y,:]=mix(a,b,y/c.h)
def lines(t,n):
    o=[];q=''
    for w in t.upper().split():
        if len((q+' '+w).strip())>n and q:o.append(q);q=w
        else:q=(q+' '+w).strip()
    return o+[q]
def poster(z,prof,n,t,k,d='b',dy=0,fl=False,w=213,h=320):
    F,Cl=PROF[prof];m=N[z]['m'];c=Cv(w,h);A=F[0];B=F[1%len(F)];D=F[2%len(F)]
    vgrad(c,mix(Cl[0],'#000000',.55),mix(A,'#000000',.15));rays(c2:=Cv(w,h),w//2,h*.52,[A,B],18);mk=(np.mgrid[0:h,0:w][0]<h*.80);c.a[mk]=(c.a[mk]*.52+c2.a[mk]*.48).astype(np.uint8)
    halftone(c,mix(A,'#000000',.72),h*.52,h*.82,6)
    drawmap(c,m,(8,44,w-16,h*.5),mix(D,'#ffffff',.55),mix(D,'#ffffff',.1),.55)
    s=spr(n,t,d);blit(c,s,w//2,h*.80+dy,k,ol=('#000000',2),flip=fl)
    c.rect(0,h*.80,w,h*.2,'#08060c');c.rect(0,h*.80,w,2,D,1,.8)
    pix(c,z,8,8,8,['#ffffff',mix(D,'#ffffff',.55),D,mix(D,'#000000',.25)],'#000000',2,3,.35,'l')
    c.text('ZONE',w-8,10,'#ffffff',al='r',sh='#000000');c.text(prof.replace('(','').replace(')',''),w-8,21,mix(D,'#ffffff',.5),al='r',sh='#000000')
    L=lines(m['title'],13);y=h*.80+8
    for q in L[:2]: c.text(q,w//2,y,'#ffffff',2 if len(q)<=13 else 1,'c',sh=mix(A,'#000000',.4),sp=8);y+=18
    c.text('%d HOSTILES  %s HP'%(m['mon'],format(m['hp'],',')),w//2,h-12,mix(D,'#ffffff',.35),al='c')
    c.box(0,0,w,h,'#000000',2);c.box(2,2,w-4,h-4,mix(D,'#ffffff',.35),1,.5);return c
def posters():
    S=[('C','Toxic Waste','fatso','Green',2.5),('B','Synthwave','rev','Purple',2.9),('H','Hellfire','baron','Red',3.0),('E','Deep Ocean','caco','Cyan',2.7),('O','Cyberpunk','cyber','FireBlu',2.0),('J','Ultraviolet','master','Abyss',.98)]
    k=3;w,h=213,320;g=8;W_=(w*3+g*4)*k;H_=(h*2+g*3)*k;o=np.zeros((H_,W_,3),np.uint8);o[:]=(10,8,14)
    for i,a in enumerate(S):
        dy=-26 if a[2]=='caco' else 0;q=poster(*a,dy=dy).out(None,k,.7);x=(g+(i%3)*(w+g))*k;y=(g+(i//3)*(h+g))*k;o[y:y+h*k,x:x+w*k]=q
    cv2.imwrite('out/12_zone_posters.png',o[:,:,::-1])
def boss():
    c=Cv(640,480);rays(c,320,250,['#ff5a10','#ffb020','#ff5a10','#2858ff','#30b0ff','#2858ff'],30)
    yy,xx=np.mgrid[0:480,0:640];r=np.hypot(xx-320,(yy-250)*1.1)/420;c.a=(c.a*np.clip(1.15-r[:,:,None]*.95,.12,1)).astype(np.uint8)
    halftone(c,'#12061e',300,480,8)
    s=spr('cyber','FireBlu');BOSS_=(c,s,320,420,3.42)
    # small fry at his feet, for scale
    for i,(n,t) in enumerate((('imp','Red'),('zombie','Yellow'),('imp','Green'),('demon','Cyan'),('shotgun','Purple'),('imp','Blue'),('demon','Yellow'),('zombie','Red'))):
        x=28+i*30 if i<4 else 520+(i-4)*31;blit(c,spr(n,t,'b','ABCD'[i%4]),x,418,1.0,ol=('#000000',1))
    c.rect(0,0,640,54,'#0a0610');c.rect(0,418,640,62,'#0a0610');c.rect(0,54,640,3,'#ffb020',1,.8);c.rect(0,415,640,3,'#30b0ff',1,.8)
    blit(c,s,320,419,3.4,ol=('#000000',4));c.rect(0,415,640,65,'#0a0610');c.rect(0,415,640,3,'#30b0ff',1,.8)
    pix(c,'BIG BOSS',16,12,4,['#ffffff','#ffe860','#ff9820','#ff4010'],'#401000',2,3,.5,'l')
    c.text('RANK 72',624,14,'#ffffff',2,'r',sh='#401000');c.text('TIER 8 FIREBLU',624,36,'#ff9840',al='r')
    m=big('CYBERDEMON',4,True);w=m.shape[1];x=320-w//2;c.put(outline(m,3),x-3,424,'#000000');col=np.zeros((32,w,3),np.uint8)
    for yy_ in range(32): col[yy_,:]=C(['#ffe070','#ff9020','#ff4010','#c040a0','#4060ff','#30b0ff','#a0e8ff'][min(yy_//5,6)])
    c.put(m,x,427,col,.55);c.text('HE TAKES FIRE AT HALF. HIT THE WEAK POINTS.',320,466,'#ffffff',al='c')
    c.out('out/13_big_boss.png',3,.55)
def kit():
    c=Cv(640,480,'#0c0814')
    for y in range(0,480,16):
        for x in range(0,640,16):
            if (x//16+y//16)%2:c.rect(x,y,16,16,'#120c20')
    pix(c,'CHOOSE YOUR CARTRIDGE',320,16,3,['#ffffff','#ffe860','#ff9820','#ff4828'],'#30104a',2,3,.5)
    def cart(x,body,lab,cols,t1,t2,mons,d,note):
        P=[(x,74),(x+276,74),(x+276,410),(x+258,410),(x+258,430),(x+18,430),(x+18,410),(x,410)]
        m=np.zeros((480,640),np.uint8);cv2.fillPoly(m,[np.array(P,np.int32)],255);c.put(outline(m>0,2)[2:-2,2:-2],0,0,'#000000');c.put(m>0,0,0,body)
        c.rect(x+4,78,268,3,mix(body,'#ffffff',.35));c.rect(x+4,78,3,330,mix(body,'#ffffff',.25));c.rect(x+270,80,3,328,mix(body,'#000000',.4))
        for i in range(8): c.rect(x+30+i*28,416,18,14,'#d8a838');c.rect(x+30+i*28,416,18,2,'#fff0a0')
        for i in range(5):
            for xx in(x+8,x+252): c.rect(xx,372+i*7,16,3,mix(body,'#000000',.5))
        lx,ly,lw,lh=x+16,92,244,272;q=Cv(lw,lh);rays(q,lw//2,120,cols,20);r=np.hypot(*(np.mgrid[0:lh,0:lw]-np.array([120,122])[:,None,None]))/200;q.a=(q.a*np.clip(1.1-r[:,:,None]*.7,.25,1)).astype(np.uint8);halftone(q,'#100818',120,230,6)
        for (n,t,xx,yy,k,fl) in mons: blit(q,spr(n,t,d),xx,yy,k,ol=('#000000',2),flip=fl)
        q.rect(0,206,lw,66,'#0a0612');q.rect(0,206,lw,2,cols[0],1,.8)
        pix(q,t1,lw//2,8,4 if len(t1)<7 else 3,['#ffffff','#fff0a0',cols[1],cols[0]],'#000000',2,3,.4)
        q.text(t2,lw//2,214,'#ffffff',2,'c',sh=cols[0])
        for i,l in enumerate(note): q.text(l,lw//2,236+i*11,mix(cols[0],'#ffffff',.55),al='c')
        c.a[ly:ly+lh,lx:lx+lw]=q.a;c.gl[ly:ly+lh,lx:lx+lw]=q.gl;c.box(lx-2,ly-2,lw+4,lh+4,'#000000',2)
        c.text(lab,x+138,384,'#ffffff',al='c',sh='#000000')
    cart(28,'#6a3ab0','RSQ-01  THE SHARP ONE',['#ff40a0','#40d8ff'],'BABEL','AND GNRC',[('fatso','Blue',52,204,1.35,False),('knight','Purple',196,204,1.75,True),('caco','Green',124,150,1.3,False),('imp','Yellow',98,206,1.6,False),('chain','FireBlu',152,206,1.55,False)],'b',['SMART MONSTERS. CLEAN GUNS.','CUTS LIKE A KNIFE.'])
    cart(336,'#3a3a44','RSQ-02  THE BLOODY ONE',['#e01010','#ffa020'],'BRUTAL','AND XMVE',[('SUPRA1','FireBlu',126,206,1.55,False),('BRUSA1','Red',46,206,1.7,False),('PYROA1C1','Yellow',204,206,1.55,True),('MOTHA1','Abyss',62,112,.8,False),('OVERA1','Red',192,116,.8,False)],'d',['MORE OF EVERYTHING.','MOSTLY BLOOD.'])
    c.text('GRAB ONE AND SLOT IT IN',320,450,'#ffb83c',al='c',glow=.7);c.text('CREDIT 01',624,466,'#ffffff',al='r')
    c.out('out/14_choose_your_cartridge.png',3,.55)
if __name__=='__main__': posters();boss();kit()
