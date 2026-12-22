# cyberdemon.py: the cuts, the pins and the moves of the Cyberdemon's front sprite (CYBRA1, 82x108). One set of cuts, all twelve colors.
from cutrig import *
NAME='CYBRA1'; W,H=82,108; base=load('red',NAME); solid=base[...,3]>0; yy,xx=np.mgrid[0:H,0:W]; SRC=np.arange(W*H).reshape(H,W)
disc=lambda x,y,r:(xx-x)**2+(yy-y)**2<=r*r
# the cuts. "hand" is the arm on the left of the picture. Each shoulder is in both the arm and the body, so no gap opens when it turns
head=(yy<13)
hand=((xx<=19)&(yy>=14)&(yy<36))|((xx<=17)&(yy>=36)&(yy<58))|((xx<=18)&(yy>=58)&(yy<64))
gun=((xx>=61)&(yy>=14)&(yy<40))|((xx>=57)&(yy>=40)&(yy<50))|((xx>=62)&(yy>=50)&(yy<54))|((xx>=63)&(yy>=54)&(yy<78))
M={'body':solid&~head&((~hand&~gun)|disc(18,21,6)|disc(63,21,6)),'hand':solid&~head&(hand|disc(18,21,6)),'gun':solid&~head&(gun|disc(63,21,6)),
   'jaw':solid&(yy>=11)&(yy<13)&(xx>=37)&(xx<=50)}
M['head']=solid&head&~M['jaw']
neck=(yy>=8)&(yy<13)&(xx>=34)&(xx<=51); BODY=SRC.copy(); BODY[neck]=((27-yy)*W+xx)[neck]      # behind the chin: his own neck, mirrored
M['body'],BODY=close_holes(M['body']|neck,BODY)
PIN={'body':dict(neck=(43,16),chL=(26,22),chR=(58,22),belly=(42,40),hipL=(29,56),hipR=(52,56),knL=(28,77),knR=(52,79),
                 ftL=(19,102),ftL2=(33,102),ftL3=(20,92),ftL4=(32,92),ftR=(42,107),ftR2=(56,107),ftR3=(43,98),ftR4=(55,98)),
     'hand':dict(sh=(17,20),el=(12,37),wr=(11,51),tip=(13,60)),'gun':dict(sh=(64,20),el=(67,41),mid=(70,56),tip=(75,74)),
     'head':dict(a=(43,11),b=(43,2),l=(22,8),r=(62,8)),'jaw':dict(a=(40,12),b=(48,12))}
THROAT=16*W+43                             # a dark pixel of his own, for the open mouth
class Rig:
    def __init__(s): s.parts={k:Part(k,M[k],PIN[k],2.2 if k=='jaw' else 3.4,BODY if k=='body' else None) for k in PIN}
    def frame(s,q,S):
        """q, a pose (all 0 at rest; sprite pixels and degrees): hx hy hips, hiprot, lean, breath, head headx heady, jaw,
        ha hb hc hand arm at shoulder elbow wrist, ga gb gc gun arm, footL footR lift, fxL fxR sideways.
        Gives a map of sprite pixels; s.shade is the arms' shadow on the body, s.pose where every pin went."""
        g=lambda k:q.get(k,0.); B=dict(PIN['body']); hip=(g('hx'),g('hy')); lean=g('lean'); c=(42,56); br=g('breath')
        for k in ['hipL','hipR']: B[k]=add(rot(B[k],c,g('hiprot')),hip)
        for k in ['belly','neck','chL','chR']: B[k]=add(rot(B[k],c,lean),hip)
        B['neck']=add(B['neck'],(0,-br)); B['chL']=add(B['chL'],(-1.3*br,-1.5*br)); B['chR']=add(B['chR'],(1.3*br,-1.5*br))
        for sd,o in (('L',-1),('R',1)):
            up=g('foot'+sd); fx=g('fx'+sd)
            for k in ('','2','3','4'): B['ft'+sd+k]=add(B['ft'+sd+k],(fx,-up))
            B['kn'+sd]=add(B['kn'+sd],(hip[0]*.5+fx*.6+o*(up*.25+max(0,hip[1])*.5),hip[1]*.55-up*.9))
        def arm(part,anchor,a1,a2,a3,chain):
            P=PIN[part]; o=PIN['body'][anchor]; d=(B[anchor][0]-o[0],B[anchor][1]-o[1]); p=[add(rot(P[k],o,lean),d) for k in chain]
            for i,a in enumerate((a1,a2,a3)): p=p[:i+1]+[rot(v,p[i],a) for v in p[i+1:]]
            return dict(zip(chain,p))
        A1=arm('hand','chL',g('ha'),g('hb'),g('hc'),['sh','el','wr','tip']); A2=arm('gun','chR',g('ga'),g('gb'),g('gc'),['sh','el','mid','tip'])
        nk=PIN['body']['neck']; d=(B['neck'][0]-nk[0]+g('headx'),B['neck'][1]-nk[1]+g('heady')); ha=lean*.5+g('head')
        Hd={k:add(rot(p,(43,13),ha),d) for k,p in PIN['head'].items()}; Jw={k:add(rot(add(p,(0,g('jaw'))),(43,13),ha),d) for k,p in PIN['jaw'].items()}
        out=np.full(((H+PADT+PADB)*S,(W+2*PADX)*S),-1,np.int32); s.shade=np.ones(out.shape,np.float32); s.pose=dict(body=B,hand=A1,gun=A2,head=Hd)
        for nm,pins in [('body',B),('hand',A1),('gun',A2),('jaw',Jw),('head',Hd)]:                  # back to front
            m=s.parts[nm].draw(pins,S)
            if nm=='jaw' and g('jaw')>.3:
                for k in range(1,int(g('jaw')*S)+1): out[np.roll(m,-k,0)>=0]=THROAT
            if nm in('hand','gun'): sh=np.roll(np.roll(m,int(2.2*S),0),int(1.2*S),1)>=0; s.shade[sh&(out>=0)]=.55
            out[m>=0]=m[m>=0]; s.shade[m>=0]=1.
        return out
TAU=2*math.pi
def idle(t):
    "breathing every 2.3 s, his weight from foot to foot every 4.6"
    b=TAU*t/2.3; w=TAU*t/4.6
    return dict(breath=.6+.75*math.sin(b),hx=2.6*math.sin(w),hy=.5-.5*math.sin(b),lean=-1.8*math.sin(w),hiprot=1.2*math.sin(w),head=4.5*math.sin(w+.9),headx=1.4*math.sin(w+.9),heady=-.5*math.sin(b-.5),
      ha=5+3.5*math.sin(b-.5),hb=-12-9*math.sin(b-1.1),hc=-8-14*math.sin(b-1.6),ga=-4-2.5*math.sin(b-.5),gb=-7-5*math.sin(b-1.2),gc=0)
def stomp(t,P=1.5):
    "stamping on the spot. The left foot lands at half of P, the right at P"
    p=(t/P)%1; a=max(0,math.sin(TAU*p)); b=max(0,-math.sin(TAU*p)); s_=math.sin(TAU*p); land=lambda x:math.exp(-x*16)*math.sin(min(1,x*9)*math.pi)
    l=land((p-.5)%1*P)+land(p*P)
    return dict(footL=11*a**.8,footR=11*b**.8,fxL=-1.5*a,fxR=1.5*b,hx=5.5*s_,hy=1.5+4.5*l-1.2*abs(s_),lean=-4.2*s_,hiprot=-3.5*s_,head=3.6*s_,headx=.8*s_,heady=1.6*l,breath=.5+.4*abs(s_),
      ha=6+13*s_,hb=-22+10*s_,hc=-10,ga=-7+10*s_,gb=-12+9*s_,gc=2*s_)
KICK=dict(hx=-3.5,hy=2.5,breath=.9,lean=-3,head=-7,ha=20,hb=-38,hc=-10,ga=-40,gb=-74,gc=-6)
ROAR=[(0,idle(0)),(.40,dict(hy=5,breath=-.8,lean=0,head=0,heady=3,ha=-8,hb=-34,hc=-20,ga=9,gb=-22,gc=0)),(.56,dict(hy=-1,breath=2.,jaw=4.6,heady=-2.4,head=-5,ha=40,hb=-52,hc=-34,ga=-34,gb=-64,gc=-4)),
      (1.35,dict(hy=0,breath=1.8,jaw=4.2,heady=-2.,head=5,ha=37,hb=-60,hc=-30,ga=-32,gb=-70,gc=-4)),(1.7,dict(hy=1.5,breath=.4,jaw=.2,head=-3,ha=16,hb=-34,hc=-10,ga=-22,gb=-66,gc=0)),(2.0,dict(hy=1.5,breath=.6,head=-4,ha=16,hb=-34,hc=-10,ga=-20,gb=-66,gc=0)),
      (2.08,KICK),(2.35,dict(hy=1.5,breath=.6,head=-3,ha=15,hb=-32,hc=-10,ga=-20,gb=-64,gc=0)),(2.43,KICK),(2.75,dict(hy=1.5,breath=.6,head=-2,ha=12,hb=-26,hc=-8,ga=-16,gb=-50,gc=0)),(3.3,idle(0))]
SHOTS=(2.02,2.37)                          # seconds into roar() at which the gun goes off
def roar(u):
    "crouch, roar with the jaw open, raise the gun, two shots, back to idle(0) at 3.3 s"
    q=keys(u,ROAR)
    if .56<u<1.4: q['hx']=q.get('hx',0)+.5*math.sin(u*70); q['headx']=q.get('headx',0)+.6*math.sin(u*83)
    return q
