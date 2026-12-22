from world import *
from s1 import N
import s2
from PIL import Image
GUNA=cv2.resize(np.dstack([s2.A1,(s2.GUN*255).astype(np.uint8)]),(480,480),interpolation=cv2.INTER_AREA)
def gun(c,tint,x=0,y=0,k=1.0):
    g=GUNA[250:,280:];blit(c,g,c.w-g.shape[1]*k/2+x,c.h+y,k,mul=.95,tint=tint)
def room(w,h,prof,mons,kind='tech',seed=1,far=None,**kw):
    F,Cl=PROF[prof];c=corridor(w,h,F,Cl,kind,half=170,camh=54,top=150,seg=170,gh=86,dark=.33,strength=1.35,**kw)
    f=c.f;hz=int(kw.get('hz') or h*.46)
    for y in range(hz+4,h):
        z=54*f/(y-hz);col=C(F[int(z//170)%len(F)]);c.a[y]=np.clip(c.a[y].astype(float)+np.array(col)*.07*min(1,600/z),0,255)
    for n,t,x,z,y,d,fr in sorted(mons,key=lambda q:-q[3]): place(c,n,t,x,z,d,y,F[int(z//170)%len(F)],fr=fr,rim=.2)
    return c
def fork():
    W_,H_=640,480;c=Cv(W_,H_,'#000000');T=tex_wall('tech')
    yy,xx=np.mgrid[0:H_,0:W_];w_=T[(yy//2*1)%128,(xx//2)%128]*.30;c.a=w_.astype(np.uint8)
    L=room(300,340,'Toxic Waste',[('fatso','Green',-28,250,0,'b',None),('imp','Green',62,300,0,'b','B'),('imp','Yellow',100,420,0,'b','C'),('caco','Green',40,390,62,'b',None),('demon','Green',52,205,0,'b','A'),('zombie','Green',-95,420,0,'b','B'),('chain','Yellow',-40,600,0,'b','C')],hz=150)
    Rr=room(300,340,'Hellfire',[('baron','Red',-46,225,0,'b','A'),('BRUSA1','Red',52,300,0,'d',None),('soul','Red',10,300,92,'b',None),('PYROA1C1','Yellow',-100,430,0,'d',None),('imp','FireBlu',28,235,0,'b','B'),('caco','FireBlu',-70,470,70,'b',None),('demon','Red',90,480,0,'b','C')],kind='hell',hz=150)
    for r,x,prof,z,lab in((L,14,'Toxic Waste','G','< LEFT'),(Rr,326,'Hellfire','H','RIGHT >')):
        F=PROF[prof][0];m=np.zeros((340,300),bool);m[26:,10:290]=True;m[0:7]=False
        for i in range(8,26): m[i,10+(26-i):290-(26-i)]=True
        sub=c.a[104:444,x:x+300];sub[m]=r.a[m];g=c.gl[104:444,x:x+300];g[m]=r.gl[m]
        e=outline(m,4)[4:-4,4:-4]&~m;c.put(e,x,104,F[0],1);e2=outline(m,7)[7:-7,7:-7]&~outline(m,4)[4:-4,4:-4];c.put(e2,x,104,'#101014')
        M_=N[z]['m'];cx=x+150
        c.rect(cx-140,14,280,76,'#08060c');c.box(cx-140,14,280,76,F[0],2,.9);drawmap(c,M_,(cx-134,20,74,64),mix(F[0],'#ffffff',.3),dim(F[0],.35),.5)
        c.text('ZONE '+z,cx-54,22,'#ffffff',2,sh=F[0]);c.text(lab,cx+134,24,F[1],al='r')
        c.text(M_['title'],cx-54,46,mix(F[1],'#ffffff',.45));c.text('%d HOSTILES'%M_['mon'],cx-54,60,F[0]);c.text('%s HP'%format(M_['hp'],','),cx-54,72,F[0])
    for y in range(444,480):
        k=(y-444)/36
        for x in range(W_): 
            q=C('#40ff20') if x<320 else C('#ff3000');d=abs(x-(164 if x<320 else 476))/160;v=max(0,1-d)*(1-k)*.5;c.a[y,x]=np.clip(c.a[y,x]*.6+np.array(q)*v,0,255)
    c.rect(312,96,16,356,'#0c0c10');c.box(312,96,16,356,'#2a2a34')
    for i,q in enumerate('SELECT'): c.text(q,317,190+i*13,'#ffb83c',glow=.7)
    gun(c,(1.25,.8,.7),k=1.0,x=14,y=26);c.out('out/15_neon_fork.png',3,.8)
from s1 import seg7
def rooms():
    S=[('Synthwave','rev','Purple','imp','Blue'),('Toxic Waste','fatso','Green','demon','Yellow'),('Hellfire','baron','Red','soul','FireBlu'),('Deep Ocean','caco','Cyan','imp','Blue'),('Neon Arcade','cyber','White','imp','Purple'),('Vaporwave','caco','Purple','demon','Cyan'),('Blood Moon','cyber','Red','rev','Black'),('Arctic','knight','White','imp','Cyan'),('Lava Lamp','arach','Yellow','imp','Red'),('Matrix Green','vile','Green','zombie','Black'),('Cyberpunk','cyber','FireBlu','chain','Yellow'),('Aurora','pain','Abyss','demon','Green')]
    k=2;w,h=320,240;g=6;o=np.zeros(((h*3+g*4+34)*k,(w*4+g*5)*k,3),np.uint8);o[:]=(8,6,12)
    t=Cv(w*4+g*5,34,'#08060c');pix(t,'PICK A PAINT JOB',t.w//2,8,3,['#ff40a0','#ffb020','#40ff80','#40c0ff','#a060ff'],'#ffffff',1,0,.3);o[:34*k]=t.out(None,k,.5)
    for i,(p,a,ta,b,tb) in enumerate(S):
        big_=a in('cyber','fatso');fly=a in('caco','pain')
        L=[(a,ta,0,330 if a=='cyber' else 235,46 if fly else 0,'b',None),(b,tb,-92,290,30 if b=='soul' else 0,'b',None),(b,tb,96,330,30 if b=='soul' else 0,'b',None if b in('rev','soul') else 'C'),(b,tb,-60,520,0,'b',None),(b,tb,62,640,0,'b',None)]
        c=room(w,h,p,L,kind='hell' if p in('Hellfire','Blood Moon','Lava Lamp') else 'tech',hz=int(h*.44))
        c.rect(0,h-18,w,18,'#08060c');c.text(p,8,h-12,PROF[p][0][0] if p!='Blood Moon' else '#ff2020')
        for j,q in enumerate(PROF[p][0]): c.rect(w-16-j*13,h-14,11,10,q,1,.3)
        x=(g+(i%4)*(w+g))*k;y=(34+g+(i//3 if False else i//4)*(h+g))*k;o[y:y+h*k,x:x+w*k]=c.out(None,k,.75)
    cv2.imwrite('out/16_pick_a_paint_job.png',o[:,:,::-1])
def side(n,t,fr):
    import glob
    l=MN[n][:4]
    for pat in (f'{l}{fr}3*',f'{l}?3{fr}*',f'{l}*{fr}3*',f'{l}*{fr}7*'):
        f=sorted(glob.glob(f'/tmp/ca/spr/b_{t}/**/{pat}.png',recursive=True))
        if f:return cv2.cvtColor(cv2.imread(f[0],cv2.IMREAD_UNCHANGED),cv2.COLOR_BGRA2RGBA)
    return spr(n,t)
def parade():
    W_,H_=480,360;fr=[];names=['zombie','imp','demon','shotgun','caco','baron','chain','knight','fatso','rev'];seq='AABBCCDD'
    band=[('Red','Yellow'),('FireBlu','Cyan'),('Green','Purple')];N_=32
    for f in range(N_):
        c=Cv(W_,H_,'#08060e')
        # colour-cycled sunburst
        rr=np.mgrid[0:H_,0:W_];
        a=(np.arctan2(rr[0]-150,rr[1]-240)/(2*math.pi)*24+f*24/N_*.25*4/4);P=['#ff2090','#ff8020','#ffe020','#40e060','#20b0ff','#8040ff'];idx=(np.floor(a).astype(int)+0)%6
        for i,p in enumerate(P): c.a[idx==i]=dim(p,.42)
        for r,(cols) in enumerate(band):
            y=196+r*62;c.rect(0,y-52,W_,56,'#08060e',.55);c.rect(0,y+3,W_,3,TC[cols[0]],1,.9);dirn=1 if r%2==0 else -1
            step=60;off=f*step*len(names)//len(names)/N_*2
            for i in range(-3,12):
                x=i*step+(off%(step*2) if dirn>0 else -(off%(step*2)))+30;j=(i%2);n=[['zombie','imp'],['demon','shotgun'],['fatso','knight']][r][j];t=cols[j%2]
                s=side(n,t,'ABCD'[(f//4)%4] if n!='caco' else 'A');bob=(3*math.sin(f/N_*4*math.pi+i) if n=='caco' else 0)
                blit(c,s,x,y+3-(6 if n=='caco' else 0)+bob,.86,ol=('#000000',1),flip=dirn>0)
        k=f*6/N_
        m=big('DOOM ARCADE',4,True);w=m.shape[1];x=240-w//2;c.put(outline(m,3),x,27,'#000000');cc=np.zeros((32,w,3),np.uint8)
        for yy in range(32):
            for xx in range(0,w,4):
                cc[yy,xx:xx+4]=C(P[int((xx/w*6+yy/32*2-k*1.0)%6)])
        c.put(outline(m,1),x-1,25,'#ffffff');c.put(m,x,26,cc,.45)
        c.text('RADIANT SILVERGUN QUEST',240,12,'#ffffff',al='c',sh='#000000')
        if f%16<11: pix(c,'INSERT COIN',240,84,3,['#ffffff','#ffe860','#ffa020'],'#301000',2,2,.5)
        c.text('CREDIT 00',470,346,'#ffffff',al='r');c.text('166 MAPS  13 COLORS',10,346,'#ffb83c')
        im=c.out(None,2,.55);fr.append(im)
    cv2.imwrite('still.png',fr[0][:,:,::-1])
    ims=[Image.fromarray(x).quantize(160,dither=0) for x in fr];ims[0].save('out/17_attract_loop.gif',save_all=True,append_images=ims[1:],duration=70,loop=0)
if __name__=='__main__': parade()
