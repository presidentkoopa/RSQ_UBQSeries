import numpy as np, cv2, json, sys, math, random, struct, collections, re
G={}
def g(c,s): G[c]=np.array([[ch=='1' for ch in r] for r in s.split()],bool)
g('A','1111110 1100011 1100011 1111111 1100011 1100011 1100011')
g('B','1111110 1100011 1100011 1111110 1100011 1100011 1111110')
g('C','0111111 1100000 1100000 1100000 1100000 1100000 0111111')
g('D','1111100 1100110 1100011 1100011 1100011 1100011 1111110')
g('E','1111111 1100000 1100000 1111100 1100000 1100000 1111111')
g('F','1111111 1100000 1100000 1111100 1100000 1100000 1100000')
g('G','0111111 1100000 1100000 1100111 1100011 1100011 0111111')
g('H','1100011 1100011 1100011 1111111 1100011 1100011 1100011')
g('I','0111111 0001100 0001100 0001100 0001100 0001100 0111111')
g('J','0001111 0000011 0000011 0000011 1100011 1100011 0111110')
g('K','1100011 1100110 1101100 1111000 1101100 1100110 1100011')
g('L','1100000 1100000 1100000 1100000 1100000 1100000 1111111')
g('M','1100011 1110111 1111111 1101011 1100011 1100011 1100011')
g('N','1100011 1110011 1111011 1101111 1100111 1100011 1100011')
g('O','0111110 1100011 1100011 1100011 1100011 1100011 0111110')
g('P','1111110 1100011 1100011 1111110 1100000 1100000 1100000')
g('Q','0111110 1100011 1100011 1100011 1101011 1100110 0111011')
g('R','1111110 1100011 1100011 1111110 1101100 1100110 1100011')
g('S','0111111 1100000 1100000 0111110 0000011 0000011 1111110')
g('T','1111111 0001100 0001100 0001100 0001100 0001100 0001100')
g('U','1100011 1100011 1100011 1100011 1100011 1100011 0111110')
g('V','1100011 1100011 1100011 1100011 0110110 0011100 0001000')
g('W','1100011 1100011 1100011 1101011 1111111 1110111 1100011')
g('X','1100011 1100011 0110110 0011100 0110110 1100011 1100011')
g('Y','1100011 1100011 0110110 0011100 0001100 0001100 0001100')
g('Z','1111111 0000011 0000110 0011100 0110000 1100000 1111111')
g('0','0111110 1100111 1101011 1101011 1101011 1110011 0111110')
g('1','0011100 0111100 0001100 0001100 0001100 0001100 0111111')
g('2','1111110 0000011 0000011 0111110 1100000 1100000 1111111')
g('3','1111110 0000011 0000011 0011110 0000011 0000011 1111110')
g('4','1100110 1100110 1100110 1111111 0000110 0000110 0000110')
g('5','1111111 1100000 1111110 0000011 0000011 0000011 1111110')
g('6','0111110 1100000 1100000 1111110 1100011 1100011 0111110')
g('7','1111111 0000011 0000110 0001100 0011000 0011000 0011000')
g('8','0111110 1100011 1100011 0111110 1100011 1100011 0111110')
g('9','0111110 1100011 1100011 0111111 0000011 0000011 0111110')
g('.','0000000 0000000 0000000 0000000 0000000 0011000 0011000')
g(',','0000000 0000000 0000000 0000000 0011000 0011000 0110000')
g(':','0000000 0011000 0011000 0000000 0011000 0011000 0000000')
g('-','0000000 0000000 0000000 0111110 0000000 0000000 0000000')
g('+','0000000 0001100 0001100 0111111 0001100 0001100 0000000')
g('!','0011000 0011000 0011000 0011000 0000000 0011000 0011000')
g('?','0111110 1100011 0000011 0001110 0001100 0000000 0001100')
g('/','0000011 0000110 0000110 0001100 0011000 0011000 0110000')
g("'",'0011000 0011000 0010000 0000000 0000000 0000000 0000000')
g('%','1100011 1100110 0001100 0011000 0110000 1100110 1000110')
g('*','0000000 0110110 0011100 1111111 0011100 0110110 0000000')
g('(','0001100 0011000 0110000 0110000 0110000 0011000 0001100')
g(')','0110000 0011000 0001100 0001100 0001100 0011000 0110000')
g('>','1100000 0110000 0011000 0001100 0011000 0110000 1100000')
g('<','0000110 0001100 0011000 0110000 0011000 0001100 0000110')
g('=','0000000 0000000 0111110 0000000 0111110 0000000 0000000')
g('_','0000000 0000000 0000000 0000000 0000000 0000000 1111111')
g('#','1111111 1111111 1111111 1111111 1111111 1111111 1111111')
g(' ','0000000 0000000 0000000 0000000 0000000 0000000 0000000')
def mask(s,sp=8):
    s=s.upper();M=np.zeros((8,sp*len(s)+1),bool)
    for i,c in enumerate(s):
        a=G.get(c,G['?']);M[0:7,i*sp:i*sp+7]|=a
    return M[:,:-1]
def epx(m):
    a=np.pad(m,1);p=a[1:-1,1:-1];u=a[:-2,1:-1];d=a[2:,1:-1];l=a[1:-1,:-2];r=a[1:-1,2:]
    o=np.zeros((m.shape[0]*2,m.shape[1]*2),bool)
    o[0::2,0::2]=np.where((l==u)&(l!=d)&(u!=r),u,p);o[0::2,1::2]=np.where((u==r)&(u!=l)&(r!=d),r,p)
    o[1::2,0::2]=np.where((d==l)&(d!=r)&(l!=u),l,p);o[1::2,1::2]=np.where((r==d)&(r!=u)&(d!=l),d,p)
    return o
def big(s,k,smooth=True,sp=8):
    m=mask(s,sp);n=1
    while smooth and n*2<=k and k%(n*2)==0 and n<4: m=epx(m);n*=2
    r=k//n
    return np.repeat(np.repeat(m,r,0),r,1)
def C(h):
    if not isinstance(h,str): return tuple(int(v) for v in h)
    h=h.lstrip('#');return tuple(int(h[i:i+2],16) for i in(0,2,4))
class Cv:
    def __init__(s,w,h,bg='#000000'): s.w,s.h=w,h;s.a=np.zeros((h,w,3),np.uint8);s.a[:]=C(bg);s.gl=np.zeros((h,w,3),np.uint8)
    def put(s,m,x,y,col,glow=0,alpha=1.0):
        x,y=int(x),int(y);h,w=m.shape;x0,y0=max(x,0),max(y,0);x1,y1=min(x+w,s.w),min(y+h,s.h)
        if x1<=x0 or y1<=y0:return
        mm=m[y0-y:y1-y,x0-x:x1-x]
        if isinstance(col,np.ndarray): c=col[y0-y:y1-y,x0-x:x1-x] if col.shape[1]==w else np.broadcast_to(col[:,None],(h,w,3))[y0-y:y1-y,x0-x:x1-x]
        else: c=np.broadcast_to(np.array(C(col) if isinstance(col,str) else col,np.uint8),mm.shape+(3,))
        t=s.a[y0:y1,x0:x1]
        t[mm]=(t[mm]*(1-alpha)+c[mm]*alpha).astype(np.uint8)
        if glow:
            q=s.gl[y0:y1,x0:x1];q[mm]=np.maximum(q[mm],(c[mm]*glow).astype(np.uint8))
    def text(s,t,x,y,col='#ffffff',k=1,al='l',glow=0,sh=None,alpha=1,smooth=False,sp=8):
        t=str(t);w=sp*k*len(t)-k
        if al=='c':x=x-w//2
        if al=='r':x=x-w
        m=big(t,k,smooth,sp)
        if sh:s.put(m,x+k,y+k,sh)
        s.put(m,x,y,col,glow,alpha);return x,w
    def rect(s,x,y,w,h,col,alpha=1,glow=0): s.put(np.ones((int(h),int(w)),bool),x,y,col,glow,alpha)
    def box(s,x,y,w,h,col,t=1,glow=0):
        s.rect(x,y,w,t,col,1,glow);s.rect(x,y+h-t,w,t,col,1,glow);s.rect(x,y,t,h,col,1,glow);s.rect(x+w-t,y,t,h,col,1,glow)
    def line(s,p,q,col,t=1,glow=0):
        m=np.zeros((s.h,s.w),np.uint8);cv2.line(m,(int(p[0]),int(p[1])),(int(q[0]),int(q[1])),255,t);s.put(m>0,0,0,col,glow)
    def out(s,path,k=3,bloom=.9,scan=.0):
        a=cv2.resize(s.a,None,fx=k,fy=k,interpolation=cv2.INTER_NEAREST)
        if s.gl.any():
            gl=s.gl
            b=cv2.GaussianBlur(gl,(0,0),2.2).astype(np.uint16)+(cv2.GaussianBlur(gl,(0,0),7).astype(np.uint16)*8//10)
            b=cv2.resize(np.clip(b,0,255).astype(np.uint8),(a.shape[1],a.shape[0]),interpolation=cv2.INTER_LINEAR)
            a=cv2.addWeighted(a,1,b,bloom,0)
        if scan:
            L=np.ones(a.shape[0]);L[k-1::k]=1-scan;a=(a*L[:,None,None]).astype(np.uint8)
        if path: cv2.imwrite(path,a[:,:,::-1])
        return a
def ramp(h,stops):
    ys=np.linspace(0,1,h);S=[(p,np.array(C(c),float)) for p,c in stops];o=np.zeros((h,3))
    for i,y in enumerate(ys):
        for (p0,c0),(p1,c1) in zip(S,S[1:]):
            if p0<=y<=p1: o[i]=c0+(c1-c0)*((y-p0)/max(p1-p0,1e-6));break
    return o.astype(np.uint8)
def bands(h,cols): # hard pixel bands
    return np.array([C(cols[min(int(i*len(cols)/h),len(cols)-1)]) for i in range(h)],np.uint8)
def outline(m,t=1):
    p=np.pad(m,t).astype(np.uint8);return cv2.dilate(p,np.ones((2*t+1,2*t+1),np.uint8))>0
MAPS=json.load(open('/tmp/ca/maps.json'))
# motif by how far a map leans from the whole library's average, so shared door and floor textures cancel out
tot=collections.Counter()
for m in MAPS:
    s=sum(m['mot'].values()) or 1
    for k,v in m['mot'].items(): tot[k]+=v/s/len(MAPS)
for m in MAPS:
    s=sum(m['mot'].values()) or 1
    m['motif']=max(m['mot'],key=lambda k:(m['mot'][k]/s+.02)/(tot[k]+.05)) if m['mot'] else 'UNKNOWN'
MC={'TECH':'#38d8e8','HELL':'#ff4a30','KEEP':'#c8b48c','WILD':'#58d868','WORKS':'#ff9c28','UNKNOWN':'#a0a0b0'}
def find(s,mp): return next(m for m in MAPS if m['set']==s and m['map']==mp)
def fit(m,box,rot=False):
    P=[p for l in m['lines'] for p in l[:2]];xs=[p[0] for p in P];ys=[p[1] for p in P]
    x,y,w,h=box;sx=max(xs)-min(xs);sy=max(ys)-min(ys);k=min(w/max(sx,1),h/max(sy,1))
    ox=x+(w-sx*k)/2;oy=y+(h-sy*k)/2
    return lambda p:(ox+(p[0]-min(xs))*k, oy+(max(ys)-p[1])*k)
def drawmap(cv,m,box,wall,inner=None,glow=0,t=1):
    f=fit(m,box);A=np.zeros((cv.h,cv.w),np.uint8);B=A.copy()
    for a,b,one,sp in m['lines']:
        p,q=f(a),f(b);cv2.line(A if one else B,(int(p[0]),int(p[1])),(int(q[0]),int(q[1])),255,t if one else 1)
    if inner: cv.put(B>0,0,0,inner)
    cv.put(A>0,0,0,wall,glow);return f
def dim(c,k): r=C(c) if isinstance(c,str) else c;return tuple(int(v*k) for v in r)
def seg7(cv,d,x,y,s,on='#ff2a1a',off='#3a0808',glow=.9):
    S={'0':'abcdef','1':'bc','2':'abged','3':'abgcd','4':'fgbc','5':'afgcd','6':'afgedc','7':'abc','8':'abcdefg','9':'abcdfg',' ':''}[d]
    t=max(2,s//5);w=s;h=s
    R={'a':(t,0,w-2*t,t),'g':(t,h,w-2*t,t),'d':(t,2*h,w-2*t,t),'f':(0,t,t,h-t),'b':(w-t,t,t,h-t),'e':(0,h+t,t,h-t),'c':(w-t,h+t,t,h-t)}
    for k,(a,b,c,e) in R.items(): cv.rect(x+a,y+b,c,e,on if k in S else off,1,glow if k in S else 0)
