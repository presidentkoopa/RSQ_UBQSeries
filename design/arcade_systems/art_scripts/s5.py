from s2 import *
def holo():
    m=N['H']['m'];o=np.zeros((1920,1920,3),np.float32)
    P=[p for l in m['lines'] if l[2] for p in l[:2]];cx=(min(p[0] for p in P)+max(p[0] for p in P))/2;cy=(min(p[1] for p in P)+max(p[1] for p in P))/2;S_=max(max(p[0] for p in P)-min(p[0] for p in P),max(p[1] for p in P)-min(p[1] for p in P));an=.35
    def pr(p,z):
        x=(p[0]-cx)/S_;y=(p[1]-cy)/S_;x,y=x*math.cos(an)-y*math.sin(an),x*math.sin(an)+y*math.cos(an);ph=.62;Y=-(y*math.sin(ph)+z*math.cos(ph));d=1.5+y*math.cos(ph)-z*math.sin(ph);return int(830+x*1800/d),int(890+Y*1800/d)
    lay=[(m['lines'],0,'#701808'),(m['lines'],.05,'#ff5030')]
    L=[np.zeros((1920,1920),np.uint8) for _ in range(3)]
    for a,b,one,sp in m['lines']:
        if one:
            cv2.line(L[0],pr(a,0),pr(b,0),255,3);cv2.line(L[1],pr(a,.05),pr(b,.05),255,4);cv2.line(L[0],pr(a,0),pr(a,.05),255,2)
        else: cv2.line(L[2],pr(a,0),pr(b,0),255,2)
    for q,col,k in((L[2],'#ff5030',.22),(L[0],'#ff5030',.4),(L[1],'#ffa080',1)): o+=q[:,:,None]/255.*np.array(C(col))*k
    for t in m['mons']: x,y=pr(t[:2],.015);cv2.circle(o,(x,y),7 if t[2] in(16,7,64) else 4,(255,230,90),-1)
    e=pr(m['start'][0],.0);cv2.line(o,e,(e[0],e[1]-190),(90,255,130),5);cv2.circle(o,(e[0],e[1]-190),14,(90,255,130),-1)
    c=Cv(480,480)
    c.text('ZONE H',208,62,'#ff5030',4,'c',smooth=True,glow=.8);c.text('LAKE OF FIRE',208,100,W,2,'c',glow=.4);c.text('194 HOSTILES.  18,560 HP.  6 SECRETS.',208,124,AM,al='c',glow=.3)
    c.text('START',e[0]//4+8,(e[1]-190)//4-3,'#60ff90',glow=.5)
    t=cv2.resize(c.a,(1920,1920),interpolation=cv2.INTER_NEAREST).astype(np.float32);o=np.maximum(o,t)
    o8=np.clip(o,0,255).astype(np.uint8);al=np.full((1920,1920),255,np.uint8)
    cone=np.zeros((1920,1920,3),np.uint8);cv2.fillPoly(cone,[np.array([[830,1560],[330,900],[1330,900]],np.int32)],(70,14,6));cone=cv2.GaussianBlur(cone,(0,0),30)
    comp(A1,[(cone,al,cone//3,1,True),(o8,al,(o8*.6).astype(np.uint8),1,True)],'out/09_zone_hologram.png',.30,(1.05,.9,.9),floor=[(415,790,130,46,'#ff5030',.7)])
holo()
