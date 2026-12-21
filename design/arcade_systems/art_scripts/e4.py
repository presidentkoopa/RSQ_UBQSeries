from ex import *
import sys
from c2 import rays
def light():
    # four surfaces painted once as index maps; only the color ramp turns
    rs=np.random.RandomState(5);n=64;fr=[]
    def noise(w,h,o):
        z=np.zeros((h,w))
        for q,a in o: z+=a*cv2.resize(np.pad(rs.rand(q,q),((0,1),(0,1)),mode='wrap').astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)
        return (z-z.min())/(z.max()-z.min())
    w,h=190,108;yy,xx=np.mgrid[0:h,0:w]
    lava=noise(w,h,[(5,1),(11,.5),(23,.25)])*2;pers=(yy+14)/60.
    water=(xx*.018+noise(w,h,[(6,1),(13,.4)])*1.2)%1
    fall=(noise(w,h,[(24,1)])*.5-yy/70.+np.sin(xx*.35)*.08)%1
    sign=np.zeros((h,w));SG=big('ARCADE',4,True);sm=np.zeros((h,w),bool);sm[38:70,0:SG.shape[1]]=SG[:, :w] if SG.shape[1]<=w else SG[:,:w];
    sw=SG.shape[1];sm[:]=False
    if sw>w: SG=big('ARCADE',3,True);sw=SG.shape[1]
    sm[42:42+SG.shape[0],(w-sw)//2:(w-sw)//2+sw]=SG;bord=np.zeros((h,w),bool);t=np.arange(0,2*(w+h)-40,8)
    ramp=lambda st:np.array([mix(st[int(i*len(st)/n)],st[(int(i*len(st)/n)+1)%len(st)],(i*len(st)/n)%1) for i in range(n)],np.uint8)
    RL=ramp(['#300400','#a01800','#ff5010','#ffd040','#ff7010','#701000']);RW=ramp(['#001848','#0048a0','#20a0e0','#c0ffff','#2080d0','#002868']);RF=ramp(['#083008','#189020','#80ff40','#e0ffa0','#30b030','#0c5010']);RN=ramp(['#ff2090','#ffb020','#40ff80','#20c0ff','#b040ff'])
    for f in range(48):
        c=Cv(W,H,'#07050d');sh=f/48.
        for i,(ix,R,lab) in enumerate([((lava+0)%1,RL,'LAVA'),(water,RW,'WATER'),(fall,RF,'SLIME'),(None,RN,'NEON')]):
            x=8+(i%2)*194;y=38+(i//2)*120
            if ix is not None:
                k=(((ix-sh)%1)*n).astype(int)%n;im=R[k];im=cv2.resize(cv2.resize(im,(w//2,h//2),interpolation=cv2.INTER_NEAREST),(w,h),interpolation=cv2.INTER_NEAREST);c.a[y:y+h,x:x+w]=im;c.gl[y:y+h,x:x+w]=(im*.18).astype(np.uint8)
            else:
                c.rect(x,y,w,h,'#100818');k=((((xx/w)*1.0-sh)%1)*n).astype(int)%n;im=R[k];c.put(sm,x,y,im,.8)
                P=[(x+6+j*9,y+8) for j in range(20)]+[(x+w-9,y+8+j*9) for j in range(1,11)]+[(x+w-9-j*9,y+h-11) for j in range(20)]+[(x+6,y+h-11-j*9) for j in range(1,10)]
                for j,(a,b) in enumerate(P):
                    q=(j-f//2*1)%4;c.rect(a,b,4,4,tuple(R[int(((j/len(P))-sh)%1*n)]) if q==0 else '#38203c',1,.8 if q==0 else 0)
            c.box(x,y,w,h,'#4a3a70');c.rect(x,y+h-12,len(lab)*8+8,12,'#000000');c.text(lab,x+5,y+h-9,'#ffffff')
        fr.append(dress(c,'MOVING LIGHT','NOTHING MOVES. ONLY THE COLORS TURN.',PINK))
    gif(fr,'out/44_moving_light.gif',80,hold=0,k=2)
def day():
    fr=[];N=120
    K=[('DAWN',['#3a2a6a','#ff9080','#ffe0a0'],.95),('NOON',['#2070e0','#60b8ff','#d0f0ff'],1.15),('SUNSET',['#401870','#ff4070','#ffb040'],.95),('DUSK',['#140c40','#502080','#d04080'],.7),('MIDNIGHT',['#02030c','#0a0c2c','#1c1c50'],.5)]
    rr=random.Random(4);stars=[(rr.randint(0,W),rr.randint(32,150)) for _ in range(70)];hs=[rr.uniform(.2,1) for _ in range(80)];bl=[(i*27+rr.randint(-4,4),rr.randint(16,24),rr.randint(18,62)) for i in range(30)];win=[rr.random() for _ in range(4000)]
    cast=[('imp','Green'),('demon','FireBlu'),('zombie','Yellow'),('knight','Purple'),('rev','White'),('baron','Red'),('chain','Blue'),('fatso','Green')]
    for f in range(N):
        u=f/N*5;i=int(u);v=ease((u-i-.6)/.4);A,B=K[i],K[(i+1)%5];S=[mix(a,b,v) for a,b in zip(A[1],B[1])];br=A[2]+(B[2]-A[2])*v;c=Cv(W,H)
        for y in range(31,214):
            t=(y-31)/183;c.rect(0,y,W,1,mix(S[0],S[1],t*2) if t<.5 else mix(S[1],S[2],t*2-1))
        ni=max(0,min(1,(u-2.8))) if u<4.6 else max(0,1-(u-4.6)*2.5)
        for x,y in stars: c.rect(x,y,1,1,'#ffffff',ni*.9,ni*.4)
        a=math.pi*(u+.35)/3.4
        if a<math.pi*1.05:
            sx=200-170*math.cos(a);sy=206-150*math.sin(a);m=np.zeros((H,W),np.uint8);cv2.circle(m,(int(sx),int(sy)),20,255,-1);m[212:]=0;c.put(m>0,0,0,mix('#ffb040','#fff8d0',math.sin(min(a,math.pi))),.8)
        b=(u-3.2)/1.8
        if 0<b<1: sx=60+280*b;sy=150-80*math.sin(b*math.pi);m=np.zeros((H,W),np.uint8);cv2.circle(m,(int(sx),int(sy)),14,255,-1);m2=m.copy();cv2.circle(m2,(int(sx)+7,int(sy)-3),13,0,-1);c.put(m2>0,0,0,'#e0e8ff',.7)
        for amp,base,par,dk in((56,206,.25,.55),(34,214,.5,.32)):
            for x in range(0,W,2):
                q=(x+f*par*80*5/N)/26.;j=int(q);t=q-j;h=(hs[j%80]*(1-t)+hs[(j+1)%80]*t)*amp;c.rect(x,int(base-h),2,int(h)+10,mix(S[1],'#0a0414',1-dk))
        off=int(f/N*810);nk=max(ni,.0)
        for bi,(x,w,h) in enumerate(bl):
            for rep in(0,1):
                X=x-off+rep*810
                if X>W or X+w<0: continue
                c.rect(X,226-h,w,h+2,mix(S[0],'#080410',.72))
                for a_ in range(3,w-3,5):
                    for b_ in range(4,h-3,6):
                        r=win[(bi*97+a_*13+b_)%4000]
                        if r<.12+.5*max(0,(1.1-br)): c.rect(X+a_,226-h+b_,2,3,['#ffd060','#60e0ff','#ff70b0'][int(r*97)%3],1,.5*max(0,1.2-br))
        for y in range(226,H-17): c.rect(0,y,W,1,mix(mix(S[1],'#402028',.6),'#0c0608',.45+.4*(y-226)/57))
        for j,(n,tr) in enumerate(cast):
            x=(j*58+f*464/N)%464-30;blit(c,spr(n,tr,fr='ABCD'[(f//3+j)%4]),x,272,.95 if n not in('baron','knight','fatso') else .9,mul=min(1.1,br+.05),ol=('#000000',1))
        mi=(i+(v>=.5))%5;c.text('MAP %d OF 5'%(mi+1),8,38,'#ffffff',sh='#000000');nm=A[0] if v<.5 else B[0];c.text(nm,W-8,38,'#ffffff',al='r',sh='#000000')
        for j in range(5): c.rect(8+j*14,50,11,5,'#ffffff' if j==mi else '#201830',1 if j==mi else .6,.5 if j==mi else 0)
        fr.append(dress(c,'MORNING TO NIGHT','FIVE MAPS. ONE DAY.',GOLD))
    gif(fr,'out/45_morning_to_night.gif',80,hold=0)
def machine():
    fr=[];N=80;L='SABCD'
    def disc(c,x,y,r,k,e='#000000',g=0):
        m=np.zeros((H,W),np.uint8);cv2.circle(m,(int(x),int(y)),int(r)+2,255,-1);c.put(m>0,0,0,e);m[:]=0;cv2.circle(m,(int(x),int(y)),int(r),255,-1);c.put(m>0,0,0,k,g);m[:]=0;cv2.circle(m,(int(x-r*.3),int(y-r*.35)),max(1,int(r*.28)),255,-1);c.put(m>0,0,0,mix(k,'#ffffff',.6))
    for f in range(N):
        c=Cv(W,H);rays(c,200,170,['#281050','#38186c'],20,ph=f/N*2*math.pi/10);u=f/N
        # card on the belt
        slam=ease((u-.30)/.05);back=ease((u-.50)/.18);d=slam*(1-back);cx=200;cy=214
        c.rect(0,238,W,45,'#181020');c.rect(0,238,W,3,'#8078a8')
        for i in range(26): c.rect((i*18-int(u*72*1))%468-20,242,12,6,'#3a3050')
        ex=ease((u-.80)/.2);en=ease(u/.18);X=int(-120+320*en+320*ex);sq=5 if .33<u<.40 else 0;c.rect(X-48,150+sq,96,86-sq,'#f4ecd8');c.box(X-48,150+sq,96,86-sq,'#604828',3);c.text('LEVEL CLEAR',X,158+sq,'#604828',al='c')
        if u>.34: m=big('S',6,True);c.put(m,X-22,174,'#d01830',.25)
        # jointed arm: ten balls, each hung off the last
        n=11;hx=cx;hy=(98+64*d)+10*math.sin(u*4*math.pi)*(1-d);px,py=330,104
        pts=[]
        for i in range(n):
            t=i/(n-1);sw=math.sin(u*4*math.pi-t*3.2)*16*(1-d)*math.sin(t*math.pi);bx=px+(hx-px)*t;by=py+(hy-py)*t-22*math.sin(t*math.pi)*(1-.5*d)+sw*.6;pts.append((bx,by))
        for a,b in zip(pts,pts[1:]): c.line(a,b,'#000000',7);c.line(a,b,'#a8a0c8',3)
        for i,(a,b) in enumerate(pts[1:-1]): disc(c,a,b,9-i*.25,['#ff4050','#ffc030','#40d0ff'][i%3])
        disc(c,px,py,18,'#ff4050');c.rect(px-4,31,8,py-48,'#605880')
        c.rect(hx-34,hy-6,68,18,'#000000');c.rect(hx-32,hy-4,64,14,'#c0b8e0');c.rect(hx-32,hy-4,64,3,'#ffffff');c.rect(hx-26,hy+10,52,5,'#d01830')
        # gears
        for gx,gy,r,dr,k in((52,92,30,1,'#ffc030'),(96,120,20,-1.5,'#40d0ff')):
            for j in range(8): a=u*2*math.pi*dr*.5+j*math.pi/4;disc(c,gx+math.cos(a)*r,gy+math.sin(a)*r,r*.22,k)
            disc(c,gx,gy,r*.86,k);disc(c,gx,gy,r*.3,'#201438')
        if .34<u<.46:
            q=(u-.34)/.12
            for j in range(12): a=j*math.pi/6;r0=52+44*q;c.line((cx+math.cos(a)*r0,196+math.sin(a)*r0*.6),(cx+math.cos(a)*(r0+12*(1-q)),196+math.sin(a)*(r0+12*(1-q))*.6),'#ffe860',2,.8)
            pix(c,'STAMP!',96,190,3,GOLD,'#400818',2,2,.6)
        fr.append(dress(c,'MOVING MACHINERY','SIGNS AND STAMPS MADE OF SWINGING PARTS.',['#ffffff','#ffe0a0','#ffb030','#e04060']))
    gif(fr,'out/46_moving_machinery.gif',75,hold=0)
def fire():
    P=['#070707','#1f0707','#2f0f07','#470f07','#571707','#671f07','#771f07','#8f2707','#9f2f07','#af3f07','#bf4707','#c74707','#df4f07','#df5707','#df5707','#d75f07','#d75f07','#d7670f','#cf6f0f','#cf770f','#cf7f0f','#cf8717','#c78717','#c78f17','#c7971f','#bf9f1f','#bf9f1f','#bfa727','#bfa727','#bfaf2f','#b7af2f','#b7b72f','#b7b737','#cfcf6f','#dfdf9f','#efefc7','#ffffff']
    # my own ramp between the series' tier colors, black to white hot
    P=np.array([mix(['#000000','#400810','#a01810','#ff5010','#ffb020','#fff080','#ffffff'][min(5,int(i/36*6))],['#000000','#400810','#a01810','#ff5010','#ffb020','#fff080','#ffffff'][min(6,int(i/36*6)+1)],i/36*6-min(5,int(i/36*6))) for i in range(37)],np.uint8)
    rs=np.random.RandomState(3);fw,fh=134,86;fr=[];N=110;TH=220
    def tile(gx,gy):   # noise that repeats up and down, so the flames can rise forever
        g=rs.rand(gy,gx).astype(np.float32);g=np.vstack([g,g[:1]]);g=np.hstack([g,g[:,:1]]);X=np.linspace(0,gx,fw,endpoint=False);Y=np.linspace(0,gy,TH,endpoint=False);xi=X.astype(int);yi=Y.astype(int);u=X-xi;v=(Y-yi)[:,None];u=u*u*(3-2*u);v=v*v*(3-2*v)
        A=g[np.ix_(yi,xi)]*(1-u)+g[np.ix_(yi,xi+1)]*u;B=g[np.ix_(yi+1,xi)]*(1-u)+g[np.ix_(yi+1,xi+1)]*u;return A*(1-v)+B*v
    n1,n2,n3=tile(9,8),tile(20,18),tile(44,40);yy,xx=np.mgrid[0:fh,0:fw]
    def lvl(f): u=f/N;return 8+92*(ease(u/.62) if u<.75 else 1-ease((u-.75)/.25))
    for f in range(N):
        r=lvl(f);sw=(xx+np.sin(yy*.09+f*.35)*2.2).astype(int)%fw
        z=n1[(yy+f*2)%TH,sw]*.5+n2[(yy+f*4)%TH,sw]*.32+n3[(yy+f*6)%TH,sw]*.18
        hgt=(fh-yy)/fh/(.14+1.05*r/100);F=np.clip((1.18-hgt+(z-.5)*1.5*np.clip(hgt*1.6,.15,1))*30,0,36).astype(int)
        c=Cv(W,H,'#000000');im=np.repeat(np.repeat(P[F],3,0),3,1)[:252,:W];c.a[31:283]=im;c.gl[31:283]=(im*.16).astype(np.uint8)
        t=order_=['Common','Green','Blue','Purple','Cyan','Brown','Yellow','FireBlu','Gray','Red','Abyss','Black','White'][min(12,int(r/8))];k=TC[t]
        pix(c,'RANK',200,60,3,['#ffffff','#ffe0c0'],'#000000',3,2,.2);m=big('%d'%round(r),8,True);x=200-m.shape[1]//2;c.put(outline(m,5),x-5,91,'#000000');c.put(m,x,96,bands(64,['#ffffff',mix(k,'#ffffff',.5),k,mix(k,'#000000',.2)]),.4)
        fr.append(dress(c,'RANK FIRE','PLAY WELL AND THE WHOLE SCREEN BURNS.',['#ffffff','#ffe080','#ff7020','#c01010']))
    gif(fr,'out/47_rank_fire.gif',75,hold=0,colors=96)
if __name__=='__main__':
    for n in(sys.argv[1:] or ['light','day','machine','fire']): globals()[n]()
