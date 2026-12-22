from guns import *
from PIL import Image
import wall as WL
AM='#ffb83c'
def road(f,N_,w=400,h=300):
    c=Cv(w,h);hz=126;L_=2400.;sc=f/N_*L_;ph=2*math.pi*f/N_
    # sky
    sky=ramp(hz+2,[(0,'#1a0848'),(.35,'#6a1a90'),(.68,'#ff3a88'),(.9,'#ff9a40'),(1,'#ffe070')]);c.a[:hz+2]=sky[:,None]
    rr=random.Random(2)
    for i in range(50): c.rect(rr.randint(0,w-1),rr.randint(0,50),1,1,'#ffffff')
    cur=.9*math.sin(ph)+.35*math.sin(2*ph);sx=w//2-int(cur*34)
    m=np.zeros((h,w),np.uint8);cv2.circle(m,(sx,92),46,255,-1);m[hz:]=0
    for i,y in enumerate(range(80,hz,9)): m[y:y+1+i]=0
    c.put(m>0,0,0,np.repeat(ramp(h,[(0,'#fff0a0'),(.16,'#fff0a0'),(.3,'#ffb030'),(.44,'#ff3078'),(1,'#ff3078')])[:,None],w,1),.35)
    # hell mountains, two parallax layers
    for amp,base,col,par in((34,hz-10,'#5a1458',12),(24,hz,'#300a38',26)):
        rr=random.Random(int(amp));hs=[rr.uniform(.2,1) for _ in range(60)]
        for x in range(w):
            u=(x+cur*par+300)/19.;i=int(u);t=u-i;v=hs[i%60]*(1-t)+hs[(i+1)%60]*t;y=int(base-v*amp);c.rect(x,y,1,hz-y+2,col)
    # techbase skyline
    rr=random.Random(8)
    for i in range(22):
        bw=rr.randint(10,26);bh=rr.randint(6,26);x=int(-60+i*26+rr.randint(-6,6)-cur*42);c.rect(x,hz-bh,bw,bh+2,'#14041c')
        for a in range(x+2,x+bw-2,4):
            for b in range(hz-bh+3,hz-1,5):
                if rr.random()<.45:c.rect(a,b,2,2,rr.choice(['#40e0ff','#ffb040','#ff50a0']),1,.3)
    # road, one raster line at a time
    cam=1000.;cx=[0]*h;Z=[0]*h
    for y in range(hz+1,h):
        z=cam*30/(y-hz);Z[y]=z;k=(y-hz)/(h-hz);off=cur*110*(1-k)**2.2;cx[y]=w/2+off
        hw=8+k*250*.86;s_=int((z*1.0+sc)//150)%2;s2=int((z+sc)//75)%2
        c.rect(0,y,w,1,'#7a1430' if s_ else '#5c0e2a')
        c.rect(cx[y]-hw*1.13,y,hw*2.26,1,'#ffe040' if s2 else '#ff2020')
        c.rect(cx[y]-hw,y,hw*2,1,'#3a3444' if s_ else '#342e3e')
        if s_:
            for q in(-.33,.33): c.rect(cx[y]+q*hw-hw*.012,y,max(1,hw*.026),1,'#fff0e0')
        if s2: c.gl[y,max(0,int(cx[y]-hw*1.13)):max(0,int(cx[y]-hw))]=(110,30,20);c.gl[y,min(w,int(cx[y]+hw)):min(w,int(cx[y]+hw*1.13))]=(110,30,20)
    # roadside cast, scaled by distance
    cast=[('baron','FireBlu',-1.55),('caco','Cyan',1.5),('imp','Green',-1.4),('fatso','Purple',1.7),('rev','Yellow',-1.5),('demon','Blue',1.45),('cyber','Red',-1.9),('knight','White',1.5),('caco','Purple',-1.6),('chain','Yellow',1.4),('fatso','Green',-1.7),('imp','Red',1.4),('vile','Abyss',-1.45),('baron','Cyan',1.55),('demon','FireBlu',-1.45),('cyber','White',1.95)]
    items=[]
    for rep in range(-1,3):
        for i,(n,t,s_) in enumerate(cast): items.append(((i*150+rep*L_)-sc,n,t,s_))
        items.append((1125+rep*L_-sc,'GATE',None,0))
    for z,n,t,s_ in sorted(items,key=lambda q:-q[0]):
        if not 176<z<4200: continue
        y=hz+cam*30/z;k=(y-hz)/(h-hz);off=cur*110*max(0,1-k)**2.2;hw=8+k*215;x=w/2+off+s_*hw;S=k*3.1
        if n=='GATE':
            if z<215: continue
            ph_=hw*.62;c.rect(x-hw*1.18,y-ph_,max(2,hw*.05),ph_,'#8890b0');c.rect(x+hw*1.13,y-ph_,max(2,hw*.05),ph_,'#8890b0');bw=hw*2.36;bh=hw*.34;c.rect(x-bw/2,y-ph_-bh/2,bw,bh,'#0a3a8a');c.box(x-bw/2,y-ph_-bh/2,bw,bh,'#ffffff',max(1,int(hw*.015)))
            kk=max(1,int(bh/12))
            if bh>9:
                for tx,sd in(('< G',-.5),('H >',.5)): c.text(tx,x+bw*sd/2,y-ph_-kk*3.5,'#ffffff' if sd<0 else '#ffe040',kk,'c')
        else:
            s=spr(n,t);kk=S*(1.25 if n=='cyber' else 1)
            if s.shape[0]*kk<2: continue
            lift=26*S if n=='caco' else 0;blit(c,s,x,y-lift+(4*S*math.sin(ph*2+s_*3) if n=='caco' else 0),kk,mul=.55+.55*min(1,k*2.4),ol=('#000000',1) if kk>.5 else None)
    c.rect(0,0,w,17,'#08040e',.6);c.text('NEXT ZONE',8,5,'#ffffff');c.text('CHOOSE',w//2,5,AM,al='c',glow=.6);c.text('ZONE 4 OF 5',w-8,5,'#ffffff',al='r')
    return c
def bets():
    from c3 import room
    c=Cv(640,480);rays(c,160,210,['#a01020','#d02030'],28);d=Cv(640,480);rays(d,480,210,['#1040a0','#2060d0'],28);yy,xx=np.mgrid[0:480,0:640];R_=xx+yy*.22>372;c.a[R_]=d.a[R_]
    halftone(c,'#0a0414',250,372,8);band=np.abs(xx+yy*.22-372)<5;c.a[band]=(255,255,255)
    blit(c,spr('baron','Red'),150,352,3.4,ol=('#000000',3));blit(c,spr('caco','FireBlu'),486,322,3.3,ol=('#000000',3))
    c.rect(0,0,640,52,'#0a0612');c.rect(0,52,640,3,AM,1,.8);pix(c,'PLACE YOUR BETS',320,12,4,['#ffffff','#ffe860','#ff9820','#ff4828'],'#30104a',2,3,.5)
    v=big('VS',8,True);x=320-v.shape[1]//2;c.put(outline(v,5),x-5,170,'#000000');c.put(outline(v,2),x-2,173,'#ffffff');c.put(v,x,175,bands(64,['#ffffff','#fff080','#ffc020','#ff6010','#e01010']),.5)
    c.rect(0,352,640,128,'#0a0612');c.rect(0,352,640,3,AM,1,.8)
    for x0,n,t,o,hp,bet,col in((16,'RED BARON','THE LOCAL FAVORITE','2 TO 1','2,500 HP','300G','#ff4030'),(330,'FIREBLU CACO','TROUBLE IN TWO COLORS','5 TO 1','868 HP','100G','#40a0ff')):
        c.rect(x0,364,294,72,'#160e20');c.box(x0,364,294,72,col,2,.7);c.text(n,x0+10,373,'#ffffff',2,sh=col);c.text(t,x0+10,394,mix(col,'#ffffff',.5));c.text(hp,x0+10,410,'#ffffff');c.text('PAYS '+o,x0+10,422,AM);c.rect(x0+212,398,72,30,col,1,.25);c.text(bet,x0+248,407,'#ffffff',2 if len(bet)<5 else 2,'c',sh='#000000')
    crowd=[('imp','Green'),('zombie','Yellow'),('imp','Purple'),('shotgun','Red'),('imp','Cyan'),('chain','Blue'),('imp','Red'),('zombie','White'),('imp','Yellow'),('shotgun','Green'),('imp','Blue'),('chain','Purple')]
    c.text('GOLD 1,240',16,446,AM,2);c.text('THEY FIGHT. YOU WATCH. SOMEBODY GETS PAID.',624,450,'#b0a0d0',al='r');c.text('BETTING CLOSES IN 07',624,464,'#ff6050',al='r',glow=.5)
    c.out('out/25_place_your_bets.png',3,.5)
if __name__=='__main__':
    N_=48;fr=[road(f,N_).out(None,2,.55) for f in range(N_)]
    cv2.imwrite('out/24_road_still.png',cv2.resize(fr[7],None,fx=2,fy=2,interpolation=cv2.INTER_NEAREST)[:,:,::-1])
    ims=[Image.fromarray(x).quantize(200,dither=0) for x in fr];ims[0].save('out/24_road_between_zones.gif',save_all=True,append_images=ims[1:],duration=55,loop=0)
    W=np.vstack([np.hstack([fr[i] for i in(0,8)]),np.hstack([fr[i] for i in(20,34)])]);cv2.imwrite('crop.png',W[:,:,::-1]);bets()
