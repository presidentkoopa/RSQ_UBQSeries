from kit import *
import glob
TI=['Common','Green','Blue','Purple','Cyan','Brown','Yellow','FireBlu','Gray','Red','Abyss','Black','White']
TC={'Common':'#c89868','Green':'#58d838','Blue':'#3878f8','Purple':'#b848e0','Cyan':'#30d0c8','Brown':'#a86030','Yellow':'#ffb820','FireBlu':'#ff6820','Gray':'#a0a4a0','Red':'#ff3020','Abyss':'#6838e0','Black':'#484858','White':'#f0f4ff'}
MN={'zombie':'POSSA1','shotgun':'SPOSA1','chain':'CPOSA1','imp':'TROOA1','demon':'SARGA1','soul':'SKULA1','caco':'HEADA1','pain':'PAINA1','knight':'BOS2A1C1','baron':'BOSSA1','rev':'SKELA1D1','fatso':'FATTA1','arach':'BSPIA1D1','vile':'VILEA1D1','cyber':'CYBRA1','master':'SPIDA1D1'}
_c={}
def spr(n,t,d='b',fr=None):
    lump=MN.get(n,n)
    if fr: 
        cand=[lump[:4]+fr+'1',*[lump[:4]+a for a in('A1C1','B1D1') if fr in a[0::2]],*[lump[:4]+a for a in('A1D1','B1E1','C1F1') if fr in(a[0],a[2])]]
    else: cand=[lump]
    k=(n,t,d,fr)
    if k in _c:return _c[k]
    for l in cand:
        f=glob.glob(f'/tmp/ca/spr/{d}_{t}/**/{l}.png',recursive=True)
        if f: _c[k]=cv2.cvtColor(cv2.imread(f[0],cv2.IMREAD_UNCHANGED),cv2.COLOR_BGRA2RGBA);return _c[k]
    return spr(n,t,d) if fr else None
def blit(c,s,x,y,k=1,an='bc',glow=0,mul=1.0,tint=None,ol=None,sil=None,flip=False,alpha=1):
    """anchor: b bottom/ c center x"""
    if s is None:return
    if flip:s=s[:,::-1]
    if k!=1: s=cv2.resize(s,(max(1,int(s.shape[1]*k)),max(1,int(s.shape[0]*k))),interpolation=cv2.INTER_NEAREST if k>=1 else cv2.INTER_AREA)
    h,w=s.shape[:2];px=int(x-w/2);py=int(y-h) if 'b' in an else int(y-h/2);m=s[:,:,3]>110;col=s[:,:,:3]
    if mul!=1 or tint is not None:
        col=np.clip(col.astype(float)*mul*(np.array(tint) if tint is not None else 1),0,255).astype(np.uint8)
    if sil: col=np.broadcast_to(np.array(C(sil),np.uint8),col.shape).copy()
    if ol: 
        t=ol[1];o=outline(m,t);c.put(o,px-t,py-t,ol[0],ol[2] if len(ol)>2 else 0)
    c.put(m,px,py,col,glow,alpha)
PROF={}
for l in open('/home/claude/presidentkoopa/rsq_ubqseries/GlowInTheDark/zscript/rsqgd/profiles.zs'):
    q=re.match(r'\s*"([^|"]+)\|([^|]*)\|([^|]*)\|',l)
    if q and q[2] not in('-','R'): PROF[q[1]]=(['#'+v for v in q[2].split(',')],['#'+v for v in q[3].split(',')] if q[3] not in('-','R') else ['#202020'])
def mix(a,b,t): a=np.array(C(a) if isinstance(a,str) else a,float);b=np.array(C(b) if isinstance(b,str) else b,float);return tuple(int(v) for v in a+(b-a)*t)
