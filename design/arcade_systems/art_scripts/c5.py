from guns import *
from c3 import room,corridor,gun,GUNA
AM='#ffb83c'
RAR=[('COMMON','#58d838'),('UNCOMMON','#3878f8'),('RARE','#b848e0'),('EPIC','#ff9020')]
def select():
    c=Cv(640,480);rays(c,214,190,['#1838b0','#2858e0'],32);yy,xx=np.mgrid[0:480,0:640];r=np.hypot(xx-214,yy-190)/420;c.a=(c.a*np.clip(1.1-r[:,:,None]*.9,.15,1)).astype(np.uint8);halftone(c,'#06061a',210,330,7);c.rect(0,330,640,150,'#08060e')
    pix(c,'PICK YOUR WEAPON',16,12,3,['#ffffff','#ffe860','#ff9820','#ff4828'],'#200840',2,3,.5,'l')
    # the big one
    g=gun_('plasma',330,1.75);sh=g.copy();blit(c,sh,222,196,1,'cc',sil='#000000');blit(c,g,214,186,1,'cc',ol=('#ffffff',2,.12))
    fp=np.zeros((480,640),np.uint8);cv2.ellipse(fp,(214,286),(150,14),0,0,360,255,-1);c.put(fp>0,0,0,'#000000',0,.5)
    pix(c,'PLASMA RIFLE',214,296,3,['#e0ffff','#40e0ff','#2878ff'],'#001040',2,2,.5)
    # stats
    X=432;c.rect(X,52,196,268,'#08060e',.86);c.box(X,52,196,268,AM,2,.6);c.text('SLOT 6',X+12,64,AM);c.text('GNRC',X+184,64,'#8080c0',al='r')
    for i,(a,v,k) in enumerate((('POWER',7,'#ff4030'),('SPEED',9,'#ffb020'),('REACH',7,'#58d838'),('CROWD',5,'#38d0e8'),('STYLE',8,'#e050e0'))):
        y=86+i*24;c.text(a,X+12,y,'#ffffff')
        for j in range(10): c.rect(X+62+j*12,y-2,10,11,k if j<v else '#241c34',1,.35 if j<v else 0)
    c.text('60 CELLS',X+12,214,'#40e0ff',2);c.text('ALT: RAIL SHOT',X+12,238,'#ffffff');c.text('RELOAD: BY HAND',X+12,252,'#ffffff')
    c.text('IT GOES IN A HOLSTER.',X+12,276,'#b0a0d0');c.text('WHICH ONE? YOUR CALL.',X+12,288,'#b0a0d0')
    names=[('fist','KNUCKLE'),('saw','CHAINSAW'),('beretta','BERETTA'),('rifle','RIFLE'),('riot','RIOT GUN'),('double','DOUBLE'),('mini','MINIGUN'),('rocket','ROCKETS'),('plasma','PLASMA'),('bfg','BFG 9000')]
    cols=['#ff4838','#ff4838','#ffb83c','#ffb83c','#38c8d0','#38c8d0','#b848e0','#ffb83c','#40a0ff','#e0e0e8']
    for i,(n,t) in enumerate(names):
        x=12+(i%5)*124;y=338+(i//5)*66;s=n=='plasma'
        for r_ in range(58): c.rect(x,y+r_,118,1,mix('#0c0a14',cols[i],.12+.35*r_/58 if not s else .35+.4*r_/58))
        c.box(x,y,118,58,'#ffffff' if s else cols[i],2 if s else 1,.9 if s else .2);g=gun_(n,86 if n!='fist' else 54,2.0);k=min(1,34/g.shape[0]);blit(c,g,x+59,y+25,k,'cc',ol=('#000000',1));c.text(t,x+59,y+47,'#ffffff',al='c',sh='#000000')
        if s: c.rect(x,y-1,27,11,AM);c.text('1UP',x+2,y+1,'#100800')
    c.out('out/21_pick_your_weapon.png',3,.55)
def kiosk():
    c=room(640,480,'Neon Arcade',[],hz=190)
    c.a=(c.a*.62).astype(np.uint8);c.gl=(c.gl*.6).astype(np.uint8)
    X,Y,W_=158,24,324
    # cabinet
    c.rect(X-6,Y-6,W_+12,452,'#000000');c.rect(X,Y,W_,440,'#c01858');c.rect(X,Y,8,440,'#ff50a0');c.rect(X+W_-8,Y,8,440,'#701038')
    c.rect(X+10,Y+8,W_-20,54,'#1a0424');
    for i in range(22): 
        on=(i%2==0);
        for yy in(Y+10,Y+56): c.rect(X+14+i*13.6,yy,5,5,'#ffe860' if on else '#804010',1,.9 if on else 0)
    pix(c,'LUCKY CLAW',X+W_//2,Y+20,3,['#ffffff','#ffe860','#ffa020','#ff4028'],'#600828',2,2,.7)
    gx,gy,gw,gh=X+16,Y+70,W_-32,206;q=Cv(gw,gh);
    for y in range(gh): q.a[y]=mix('#2a0850','#08142e',y/gh)
    for i in range(-6,14): q.line((i*30,gh),(i*30+90,0),'#38186a')
    # claw
    q.rect(0,8,gw,5,'#a0a0b8');q.rect(gw//2-16,4,32,14,'#e0e0f0');q.rect(gw//2-1,18,3,44,'#c0c0d0')
    for sx in(-1,1):
        q.line((gw//2,62),(gw//2+sx*26,76),'#f0f0ff',4);q.line((gw//2+sx*26,76),(gw//2+sx*16,98),'#f0f0ff',4)
    q.rect(gw//2-9,56,19,12,'#ff4060')
    hold=gun_('double',118,1.7,'#ff8a10');blit(q,hold,gw//2,104,1,'cc',ol=('#fff0a0',1,.35))
    q.text('EPIC',gw//2,126,'#ffb040',al='c',glow=.8)
    pile=[('rifle',40,176,'#58d838'),('riot',116,184,'#3878f8'),('beretta',196,174,'#b848e0'),('mini',250,184,'#58d838'),('rocket',70,196,'#b848e0'),('plasma',160,198,'#3878f8'),('bfg',236,200,'#3878f8')]
    rr=random.Random(4)
    for i in range(80):
        x,y=rr.uniform(0,gw),rr.uniform(168,212);col=rr.choice(['#ff4838','#ffb020','#40c0ff','#58d838','#e050e0','#ffffff']);m=np.zeros((gh,gw),np.uint8);cv2.circle(m,(int(x),int(y)),7,255,-1);q.put(outline(m>0,1)[1:-1,1:-1],0,0,'#100818');q.put(m>0,0,0,mix(col,'#000000',.25));q.rect(x-3,y-4,3,2,'#ffffff')
    for n,x,y,k in pile: blit(q,gun_(n,84 if n!='beretta' else 50,1.9 if n!='bfg' else 1.2,k),x,y,1,'cc',ol=('#000000',1),glow=.12)
    for i in range(60): q.rect(gw-70+i,10+i*2,3,2,'#ffffff',.10);q.rect(gw-52+i,10+i*2,1,2,'#ffffff',.12)
    c.rect(gx-4,gy-4,gw+8,gh+8,'#200818');c.a[gy:gy+gh,gx:gx+gw]=q.a;c.gl[gy:gy+gh,gx:gx+gw]=q.gl;c.box(gx-3,gy-3,gw+6,gh+6,'#40e0ff',2,1)
    # panel
    py=gy+gh+14;c.rect(X+16,py,W_-32,62,'#28101c');c.box(X+16,py,W_-32,62,'#ffb83c')
    c.text('GOLD',X+28,py+8,'#ffb83c');c.text('1,240',X+28,py+20,'#ffffff',2);c.text('ONE GRAB 300',X+28,py+44,'#ffb83c')
    for i,(n,k) in enumerate(RAR): c.rect(X+130+(i%2)*88,py+9+(i//2)*12,8,7,k,1,.5);c.text(n,X+141+(i%2)*88,py+9+(i//2)*12,'#ffffff')
    c.text('OR BET 1 LIFE:',X+130,py+38,'#ff80a0');c.text('LUCKY RE-ROLL',X+130,py+49,'#ffffff')
    c.rect(X+110,py+72,104,50,'#000000');c.box(X+110,py+72,104,50,'#802048',2);c.text('PRIZE',X+162,py+93,'#a04060',al='c')
    for x_,k_ in((X+48,'#ff4030'),(X+270,'#40c0ff')):
        m=np.zeros((480,640),np.uint8);cv2.circle(m,(x_,py+98),15,255,-1);c.put(m>0,0,0,'#180408');m[:]=0;cv2.circle(m,(x_,py+95),13,255,-1);c.put(m>0,0,0,k_,.6);c.rect(x_-6,py+86,7,3,'#ffffff')
    blit(c,spr('imp','Purple','b','A'),86,424,2.0,ol=('#000000',2));blit(c,spr('zombie','Green','b','B'),560,424,2.0,ol=('#000000',2),flip=True)
    c.text('DROP IT HERE!',86,296,'#ffffff',al='c',sh='#000000');c.text('RIGGED.',560,300,'#ffffff',al='c',sh='#000000')
    c.out('out/22_lucky_claw_kiosk.png',3,.75)
def hud():
    M_=[('baron','FireBlu',-30,250,0,'b','A'),('imp','Red',95,330,0,'b','B'),('imp','Purple',-125,360,0,'b','C'),('caco','Cyan',88,470,64,'b',None),('demon','Yellow',30,430,0,'b','B'),('rev','Green',-90,560,0,'b',None),('chain','Blue',120,600,0,'b','C'),('fatso','Red',-20,720,0,'b',None),('zombie','Cyan',60,760,0,'b','A')]
    c=room(640,480,'Synthwave',M_,hz=206)
    gun(c,(1.0,.85,1.25),k=1.12,x=14,y=34)
    p=c.proj(-30,250,82)
    # muzzle and hit burst
    hx,hy=int(p[0])+4,int(p[1])+22
    for i in range(12):
        a=i*math.pi/6;L=20 if i%2 else 34;c.line((hx,hy),(hx+L*math.cos(a),hy+L*math.sin(a)),['#ffffff','#ffe860'][i%2],2,.9)
    mx,my=443,292
    for i in range(10):
        a=i*math.pi/5+.3;L=26 if i%2 else 15;c.line((mx,my),(mx+L*math.cos(a),my+L*math.sin(a)),['#ffffff','#40e0ff'][i%2],3,.9)
    for k in range(10):
        u=k/10;c.line((mx+(hx-mx)*u,my+(hy-my)*u),(mx+(hx-mx)*(u+.06),my+(hy-my)*(u+.06)),'#fff0a0',2,.8)
    pix(c,'86',hx-58,hy-34,4,['#ffffff','#ffe860','#ff8020'],'#701010',2,2,.5)
    pix(c,'HEADSHOT',hx,hy-72,2,['#ffffff','#80ff80','#30c040'],'#083010',1,2,.5);c.text('+45',hx+58,hy-46,'#ffb83c',2,sh='#000000',glow=.4)
    # hp bar on the baron
    c.rect(hx-34,hy-8-26+4,0,0,'#000');bx=hx-36
    # top row: score, route, boss
    c.rect(0,0,640,36,'#08060e',.78);c.rect(0,36,640,2,'#ff40a0',1,.9)
    c.text('SCORE',12,6,'#ff70b0');c.text('218,400',12,17,'#ffffff',2,sh='#600830');c.text('RANK',628,6,'#ff70b0',al='r');c.text('72',628,17,TC['FireBlu'],2,'r',sh='#601000')
    for i,z in enumerate('ACEH?'):
        x=246+i*31;k=['#58d838','#30d0c8','#3878f8','#ff3020','#40384c'][i];c.rect(x,9,20,19,k,1,.25);c.box(x,9,20,19,'#ffffff' if i==3 else '#201830',1,.7 if i==3 else 0);c.text(z,x+7,15,'#ffffff',sh='#000000')
        if i<4:c.rect(x+22,18,7,2,'#ffffff')
    for i in range(3): blit(c,spr('soul','Red') if False else None,0,0)
    c.text('BOSS',12,46,'#ff4030',sh='#000000')
    for i in range(20): c.rect(46+i*7,46,5,7,['#ff4030','#ffb020'][i>13] if i<16 else '#301018',1,.4 if i<16 else 0)
    c.text('3 LIVES',628,46,'#ffb83c',al='r',sh='#000000')
    # wrist card, off hand
    w=Cv(120,84,'#0a1424');w.box(0,0,120,84,'#40e0ff',2,.9);w.text('HEALTH',8,9,'#58d838');w.text('88',112,8,'#ffffff',2,'r');w.rect(8,27,104,6,'#102818');w.rect(8,27,91,6,'#58d838',1,.6);w.text('ARMOR',8,42,'#40a0ff');w.text('120',112,41,'#ffffff',2,'r');w.rect(8,60,104,6,'#101c38');w.rect(8,60,62,6,'#40a0ff',1,.6);w.text('GOLD 1,240',8,71,'#ffb83c')
    H=cv2.getPerspectiveTransform(np.float32([[0,0],[120,0],[120,84],[0,84]]),np.float32([[54,342],[196,326],[208,426],[70,446]]))
    a=cv2.warpPerspective(w.a,H,(640,480),flags=cv2.INTER_NEAREST);mm=cv2.warpPerspective(np.full((84,120),255,np.uint8),H,(640,480),flags=cv2.INTER_NEAREST)>0;gl=cv2.warpPerspective(w.gl,H,(640,480),flags=cv2.INTER_NEAREST);c.a[mm]=a[mm];c.gl[mm]=gl[mm]
    # ammo on the gun
    pix(c,'24',540,302,3,['#ffffff','#a0f0ff','#40c0ff'],'#04203c',1,2,.7);c.text('OF 30',540,328,'#80d8ff',al='c',sh='#000000')
    c.out('out/23_the_hud_in_play.png',3,.75)
if __name__=='__main__': hud()
