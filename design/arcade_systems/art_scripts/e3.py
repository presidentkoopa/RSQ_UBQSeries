from ex import *
from e2 import *
def radio():
    fr=[];N=96;S=[('SYNTHDOOM','350 SONGS','#ff50b0','Synthwave','FSCHR, L\'EMPEREUR',120),('YAMAHA','3,245 SONGS','#40a0ff','Deep Ocean','ROLLING THUNDER 3',0),('COSMIC HORROR','20 SOUNDSCAPES','#9060ff','Witching Hour','SOUNDSCAPE 13',0),('THE WAD ITSELF','WHAT THE MAPPER PICKED','#60e040','Radioactive','STARHENGE',0)]
    S[1]=('YAMAHA','3,245 SONGS','#40a0ff','Deep Ocean','TRACK 1,204 OF 3,245',150)
    for f in range(N):
        i=f//24;u=(f%24)/24;A,B=S[i],S[(i+1)%4];t=ease((u-.72)/.28);p0,p1=PROF[A[3]],PROF[B[3]]
        fl=[mix(p0[0][j%len(p0[0])],p1[0][j%len(p1[0])],t) for j in(0,1)];cl=[mix(p0[1][j%len(p0[1])],p1[1][j%len(p1[1])],t) for j in(0,1)]
        beat=.5+.5*math.cos(2*math.pi*f/8) if A[5] else .3+.2*math.sin(2*math.pi*f/48)
        c=corridor(W,H,['#%02x%02x%02x'%q for q in fl],['#%02x%02x%02x'%q for q in cl],hz=118,gh=50+30*beat,strength=.8+.4*beat)
        for n,tr,x,z in(('imp','Purple',-90,420),('caco','Cyan',84,460),('baron','Red',-30,560)): place(c,n,tr,x,z,y=36+4*math.sin(f/N*8*math.pi) if n=='caco' else 0,fr='ABCD'[(f//4)%4] if n!='caco' else None)
        c.gl[172:H]=0;c.rect(0,172,W,H-172,'#0a0712');c.rect(0,172,W,2,'#8078a8');c.rect(12,180,376,40,'#120804');c.box(12,180,376,40,AM,1,.4)
        for q in range(46): c.rect(22+q*8,204-(11 if q%5==0 else 6),1,11 if q%5==0 else 6,'#ffce70' if q%5==0 else '#a06820')
        nx=62+(i+t)*92 if i<3 else 338-276*t;c.rect(int(nx),183,3,34,'#ff3020',1,1)
        for j,q in enumerate(S): c.text(['FM 1','FM 2','FM 3','FM 4'][j],62+j*92,208,q[2] if j==i else '#8a6a40',al='c')
        c.rect(12,226,376,52,mix('#0a0712',A[2],.25));c.box(12,226,376,52,A[2],2,.8);pix(c,A[0],24,234,2,['#ffffff',mix(A[2],'#ffffff',.6),A[2]],'#000000',1,1,.4,'l');c.text(A[1],24,258,mix(A[2],'#ffffff',.5));c.text(A[4],24,268,'#ffffff')
        for q in range(16):
            h=int((6+34*abs(math.sin(q*1.7+f*(.9 if A[5] else .15))))*(1 if A[5] else .35))
            for y in range(0,h,4): c.rect(256+q*8,272-y,6,3,A[2],1,.4)
        fr.append(dress(c,'THE RADIO','CHANGE THE STATION. THE ROOM CHANGES TOO.',PINK))
    gif(fr,'out/40_the_radio_in_motion.gif',80)
def walls():
    fr=[];N=64
    base=corridor(W,H,['#ff2000','#801000'],['#400800','#a01800'],'hell',hz=H*.5)
    for f in range(N):
        b=.5+.5*math.cos(2*math.pi*f/32);c=Cv(W,H);c.a=(base.a*(.35+.25*b)).astype(np.uint8);c.gl=(base.gl*(.4+.3*b)).astype(np.uint8)
        k=.92+f/N*.14;blit(c,spr('cyber','Red',fr='ABCD'[(f//5)%4]),200,222,k,mul=.75,ol=('#000000',1))
        for y,h,t,col,sp,kk in((44,20,'WARNING   HEAVY UNIT   ','#ff4020',-2,1),(68,30,'41,200 HP   CLOSING IN   ','#ffb020',4,2),(224,30,'ZONE H   HARD LANE   ','#ffb020',-4,2),(256,18,'NO EXIT YET   STAND YOUR GROUND   ','#ff4020',2,1)):
            c.rect(0,y,W,h,col,.16,.12);c.rect(0,y,W,1,col,.9,.8);c.rect(0,y+h-1,W,1,col,.9,.8);L=len(t)*8*kk;x=(f*sp*L/(N*abs(sp)))%L-L
            while x<W: c.text(t,int(x),y+(h-8*kk)//2+1,'#fff0c0' if kk==2 else col,kk,glow=.7,alpha=.9);x+=L
        fr.append(dress(c,'WARNING WALLS','LETTERS IN THE AIR. BIG THINGS BEHIND THEM.',['#ffffff','#ffc090','#ff6020','#c01010']))
    gif(fr,'out/41_warning_walls.gif',80,hold=0)
def room():
    fr=[];N=96;Z=[('EASIER','THE GORGE','148 HOSTILES','Toxic Waste','tech',[('fatso','Green'),('imp','Green'),('demon','Yellow')]),('HARDER','LAKE OF FIRE','194 HOSTILES','Hellfire','hell',[('baron','Red'),('vile','White'),('rev','FireBlu')])]
    for f in range(N):
        t=ease((f-58)/26);c=Cv(W,H,'#0c0a12')
        br=.5+.5*math.cos(2*math.pi*f/24)
        def door(i,w,h):
            z=Z[i];d=corridor(w,h,PROF[z[3]][0],PROF[z[3]][1],z[4],half=130,gh=60+20*br,hz=h*.48,f=w*.7)
            for j,(n,tr) in enumerate(z[5]): 
                zz=400-((f*1.6+j*62)%170)-j*8;place(d,n,tr,(-58,52,-4)[j],zz,fr='ABCD'[(f//4+j)%4])
            return d
        # camera slides to the right door after a choice
        s=1+t*2.6;ox=200-(200+100*t)*s+0*t;oy=150-(150+14*t)*s
        def R(x,y,w,h): return int(ox+x*s),int(oy+y*s),int(w*s),int(h*s)
        for yy in range(31,H-18,1): c.rect(0,yy,W,1,mix('#1a1626','#08060e',abs(yy-150)/130))
        for i in(0,1):
            z=Z[i];x,y,w,h=R(22+i*192,78,164,172);F=PROF[z[3]][0][0]
            if x<W and x+w>0:
                d=door(i,164,172);im=cv2.resize(d.a,(w,h),interpolation=cv2.INTER_NEAREST);g=cv2.resize(d.gl,(w,h),interpolation=cv2.INTER_NEAREST);c.put(np.ones((h,w),bool),x,y,im)
                x0,y0,x1,y1=max(0,x),max(0,y),min(W,x+w),min(H,y+h);c.gl[y0:y1,x0:x1]=g[y0-y:y1-y,x0-x:x1-x]
                on=i==1 and f>46;c.box(x-3,y-3,w+6,h+6,'#ffffff' if on and f%4<2 and t<.1 else F,3,.7+.3*br)
                if t<.35:
                    X,Y,_,_=R(22+i*192+82,40,1,1);c.text(z[0],X,Y,F,al='c',glow=.6);c.text(z[1],X,Y+11,'#ffffff',al='c');c.text(z[2],X,Y+22,'#c8c0e0',al='c')
        if t>.9: c.rect(0,31,W,H-49,'#000000',min(1,(t-.9)*10))
        if 46<f<60: pix(c,'GOOD LUCK.',200,262,2,GOLD,'#301018',2,2,.6)
        fr.append(dress(c,'THE FORK ROOM','EVERY EXIT LEADS HERE. WALK INTO THE NEXT MAP.',GOLD))
    gif(fr,'out/42_the_fork_room.gif',75,hold=0)
def switches():
    fr=[];N=88;T=[('FREE PLAY','NO COINS NEEDED'),('THE HOST','HE TALKS'),('CALM LIGHTS','NO PULSING'),('MUSIC LIGHTS','ROOMS FOLLOW THE SONG'),('LIVES','3 A COIN'),('CONTINUES','NO LIMIT'),('START RANK','ZERO'),('FLAG','NO CONTINUES RUN')]
    T[7]=('ROUTES','PICK YOUR OWN PATH')
    for f in range(N):
        c=Cv(W,H,'#04060a');c.text('FOR THE OWNER OF THE CABINET. THAT IS YOU.',200,40,'#40ff80',al='c');c.rect(28,56,344,118,'#b01828');c.rect(28,56,344,4,'#e04050');c.rect(28,170,344,4,'#700c18')
        cur=min(7,f//9)
        for i in range(8):
            x=44+i*41;a=ease((f-i*9-3)/4) if i not in(4,6) else 0;c.rect(x,72,28,80,'#1c0408');y=int(114-38*a);c.rect(x+3,y,22,34,'#f0f0f4');c.rect(x+3,y,22,3,'#ffffff');c.rect(x+3,y+30,22,4,'#a0a0b0');c.text(str(i+1),x+14,158,'#ffffff',al='c');c.text('ON',x+14,62,'#ffd0d0',al='c')
            if i==cur: c.box(x-3,69,34,86,'#ffe040',2,.8)
        on=cur not in(4,6) and f-cur*9>4;pix(c,T[cur][0],200,192,3,['#ffffff','#c0ffd0','#40ff80','#108840'],'#042010',2,2,.5);c.text(T[cur][1] if on or cur in(4,5,6) else ('MAPSETS PLAY STRAIGHT THROUGH' if cur==7 else 'OFF'),200,226,'#ffffff',al='c')
        c.rect(120,246,160,22,'#101820');c.box(120,246,160,22,'#40506a');c.text('EVERYTHING ELSE >',200,253,'#8090b0',al='c')
        fr.append(dress(c,'OPERATOR MENU','EIGHT SWITCHES. THE REST BEHIND ONE DOOR.',LIME))
    gif(fr,'out/43_operator_menu.gif',90)
if __name__=='__main__':
    for n in(sys.argv[1:] or ['radio','walls','room','switches']): globals()[n]()
