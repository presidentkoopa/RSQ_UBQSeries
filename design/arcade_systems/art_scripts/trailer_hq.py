import sys;sys.argv=['x']
from ex import *
import c7,subprocess,wave
BAR=2.0;FPS=24;S=[]
def vid(n,start,bars,speed=1.0): S.append(('v',n,start,bars,speed))
S=[('menu',0,2),('v','33',0,2,1.5),('v','35',46,2,1.5),('v','34',14,3,1.12),('v','40',0,3,1.33),('v','42',20,3,1.06),('v','41',0,1,1.4),('v','47',10,2,1.7),('v','38',6,2,1.45),('v','36',18,2,1.5),('v','46',14,1,1.6),('v','39',2,2,1.4),('v','45',8,3,1.45),('count',0,2),('end',0,3)]
bars=sum(s[-2] if s[0]=='v' else s[-1] for s in S);DUR=bars*BAR
def load(n):
    r=subprocess.run(['ffmpeg','-v','error','-i','raw/%s.mkv'%n,'-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE).stdout;return np.frombuffer(r,np.uint8).reshape(-1,600,800,3)
def endcard(f):
    c=Cv(400,300);rays(c,200,150,['#180830','#28104c'],24,ph=f*.004)
    halftone(c,'#07050d',170,300,8);cast=[('cyber','Red',60),('baron','FireBlu',128),('caco','Cyan',200),('fatso','Green',272),('cyber','White',342)]
    for n,t,x in cast: a=ease((f-6)/10);blit(c,spr(n,t,fr='ABCD'[(f//5)%4] if n!='caco' else None),x,286+(1-a)*120-(26+4*math.sin(f*.15) if n=='caco' else 0),1.0 if n=='cyber' else 1.15,ol=('#000000',2))
    c7.rtext(c,'RADIANT',200,30,5,-f/60,'c');c7.rtext(c,'SILVERGUN QUEST',200,76,3,-f/60+.25,'c')
    if f>18: pix(c,'DOOM ARCADE VR',200,112,2,GOLD,'#301018',2,2,.4)
    if f>34 and f%16<11: pix(c,'INSERT COIN',200,146,3,['#ffffff','#fff080','#ffc020','#ff7010'],'#401800',3,2,.6)
    c.rect(0,287,400,13,'#000000');c.gl[287:]=0;c.text('CONCEPT ART. REAL MAPS. REAL MONSTERS.',200,290,'#c8c0e0',al='c');return c.out(None,2,.6)
# ---- the tune: written here, for this. A minor, 120 a minute, three voices and a noise drum
def tune():
    sr=44100;n=int(DUR*sr);L=np.zeros(n);R_=np.zeros(n);bt=.5
    def hz(m): return 440*2**((m-69)/12)
    def sq(m,d,duty=.5,v=.2,vib=0):
        t=np.arange(int(d*sr))/sr;ph=(hz(m)*t+(vib*np.sin(2*np.pi*5.5*t)*np.clip(t*3-.4,0,1) if vib else 0))%1;e=np.minimum(1,t*300)*np.exp(-t*2.2/max(d,.1));return ((ph<duty)*2.-1)*e*v
    def tri(m,d,v=.34):
        t=np.arange(int(d*sr))/sr;ph=(hz(m)*t)%1;x=np.round((4*np.abs(ph-.5)-1)*7)/7;return x*v*np.minimum(1,t*400)*np.minimum(1,(d-t)*60)
    def add(x,t,p=0):
        i=int(t*sr);x=x[:max(0,n-i)];L[i:i+len(x)]+=x*(1-max(0,p));R_[i:i+len(x)]+=x*(1+min(0,p))
    rs=np.random.RandomState(2)
    def kick(t): u=np.arange(int(.16*sr))/sr;add(np.sin(2*np.pi*(48*u+26*(1-np.exp(-u*38))/38*6))*np.exp(-u*16)*.62,t)
    def snare(t,v=.26): u=np.arange(int(.13*sr))/sr;x=np.repeat(rs.rand(len(u)//5+1)*2-1,5)[:len(u)];add((x*v+np.sin(2*np.pi*190*u)*.12)*np.exp(-u*24),t)
    def hat(t,v=.07): u=np.arange(int(.03*sr))/sr;x=rs.rand(len(u))*2-1;add(np.diff(x,prepend=0)*v*np.exp(-u*110),t,.25)
    CH=[(45,[57,60,64,69]),(41,[53,57,60,65]),(48,[55,60,64,67]),(43,[55,59,62,67])]
    LEAD=[[(0,76,1),(1,74,.5),(1.5,72,.5),(2,69,1.5),(3.5,72,.5)],[(0,77,1),(1,76,.5),(1.5,72,.5),(2,69,1),(3,72,.5),(3.5,74,.5)],[(0,76,1.5),(1.5,79,.5),(2,76,1),(3,72,1)],[(0,74,1),(1,71,.5),(1.5,74,.5),(2,79,1),(3,78,.5),(3.5,79,.5)]]
    LEAD2=[[(0,81,.5),(.5,79,.5),(1,76,.5),(1.5,79,.5),(2,81,1),(3,84,1)],[(0,84,.5),(.5,81,.5),(1,77,.5),(1.5,81,.5),(2,79,1),(3,77,1)],[(0,79,.5),(.5,76,.5),(1,72,.5),(1.5,76,.5),(2,79,1.5),(3.5,81,.5)],[(0,83,1),(1,81,.5),(1.5,79,.5),(2,74,1),(3,79,1)]]
    # the coin
    add(sq(83,.07,.5,.3),.35);add(sq(88,.5,.5,.3),.42)
    for b in range(1,bars):
        t0=b*BAR;ro,ch=CH[(b-1)%4];last=b>=bars-2;brk=b in(13,)
        if b==bars-1:
            for q in(45,57,64,69,76,81): add(sq(q,1.9,.5,.09),t0)
            kick(t0);snare(t0,.3);continue
        for k in range(8):
            if not brk: add(tri(ro-12+(12 if k%2 else 0),bt/2*.92),t0+k*bt/2)
        for k in range(16): add(sq(ch[[0,1,2,3,2,1,2,3][k%8]]+(12 if k>=8 else 0),bt/4,.25,.055),t0+k*bt/4,-.45 if k%2 else .45)
        if b>=2:
            for q in range(4):
                if not brk: (kick if q%2==0 else snare)(t0+q*bt)
                if q==2 and b%2==0: kick(t0+q*bt+bt/2)
            for k in range(8): hat(t0+k*bt/2,.09 if k%2 else .05)
            if b%4==0: [snare(t0+3*bt+k*bt/4,.12+.05*k) for k in range(4)]
        if b>=3:
            ph=(LEAD2 if (b-3)//4%2 else LEAD)[(b-1)%4]
            for s,m,d in ph: add(sq(m,d*bt*.95,.5 if (b-3)//4%2 else .25,.17,.004),t0+s*bt,.1);add(sq(m-12 if (b//4)%2 else m,d*bt*.8,.5,.04),t0+s*bt+bt*.75,-.5)
    x=np.stack([L,R_],1);x=np.tanh(x*1.05)*.85;x[-int(.5*sr):]*=np.linspace(1,0,int(.5*sr))[:,None]
    w=wave.open('tune.wav','wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*32000).astype('<i2').tobytes());w.close()
tune()
p=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','800x600','-r',str(FPS),'-i','-','-i','tune.wav','-vf','scale=1600:1200:flags=neighbor','-c:v','libx264','-crf','11','-preset','slow','-tune','animation','-pix_fmt','yuv420p','-c:a','aac','-b:a','320k','-movflags','+faststart','-shortest','out/48_trailer_HQ.mp4'],stdin=subprocess.PIPE)
keep=[]
for s in S:
    b=s[-2] if s[0]=='v' else s[-1];nf=int(b*BAR*FPS);A=load(s[1]) if s[0]=='v' else None
    for f in range(nf):
        if s[0]=='v': im=A[int(s[2]+f/FPS*12*s[4])%len(A)]
        elif s[0]=='menu': im=c7.menu(int(f*.66)%64,64)
        elif s[0]=='count': k=int(f*(100/nf));im=c7.count(k%10,9-min(9,k//10),10)
        else: im=endcard(int(f*.6))
        im=np.array(im)
        q=min(1,(f+1)/3)              # three-frame dip between scenes
        if q<1: im=(im*q).astype(np.uint8)
        if f==nf//2: keep.append(cv2.resize(im,(400,300),interpolation=cv2.INTER_AREA))
        p.stdin.write(im.tobytes())
p.stdin.close();print('ffmpeg',p.wait(),bars,'bars',DUR,'s')
while len(keep)%5: keep.append(np.zeros_like(keep[0]))
cv2.imwrite('v1.png',np.vstack([np.hstack(keep[i:i+5]) for i in range(0,len(keep),5)])[:,:,::-1])
