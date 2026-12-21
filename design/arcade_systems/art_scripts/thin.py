import numpy as np,cv2
# our own thin machine lettering: strokes on a 6x8 grid, clipped corners
G={'A':'0,8 0,2 2,0 6,0 6,8;0,5 6,5','B':'0,0 5,0 5,3 6,4 6,8 0,8 0,0;0,4 6,4','C':'6,0 2,0 0,2 0,8 6,8','D':'0,0 4,0 6,2 6,8 0,8 0,0','E':'6,0 0,0 0,8 6,8;0,4 5,4','F':'6,0 0,0 0,8;0,4 5,4','G':'6,0 2,0 0,2 0,8 6,8 6,4 3,4','H':'0,0 0,8;6,0 6,8;0,4 6,4','I':'3,0 3,8','J':'6,0 6,8 2,8 0,6','K':'0,0 0,8;6,0 2,4 6,8;0,4 2,4','L':'0,0 0,8 6,8','M':'0,8 0,0 6,0 6,8;3,0 3,5','N':'0,8 0,0 6,8 6,0','O':'2,0 6,0 6,8 0,8 0,2 2,0','P':'0,8 0,0 6,0 6,5 0,5','Q':'2,0 6,0 6,8 0,8 0,2 2,0;4,6 7,9','R':'0,8 0,0 6,0 6,4 0,4;3,4 6,8','S':'6,0 0,0 0,4 6,4 6,8 0,8','T':'0,0 6,0;3,0 3,8','U':'0,0 0,8 6,8 6,0','V':'0,0 0,5 3,8 6,5 6,0','W':'0,0 0,8 6,8 6,0;3,3 3,8','X':'0,0 6,8;6,0 0,8','Y':'0,0 0,4 6,4;6,0 6,8 0,8','Z':'0,0 6,0 0,8 6,8',
'0':'0,0 6,0 6,8 0,8 0,0;2,4 4,4','1':'1,0 3,0 3,8','2':'0,0 6,0 6,4 0,4 0,8 6,8','3':'0,0 6,0 6,8 0,8;1,4 6,4','4':'0,0 0,4 6,4;6,0 6,8','5':'6,0 0,0 0,4 6,4 6,8 0,8','6':'6,0 0,0 0,8 6,8 6,4 0,4','7':'0,0 6,0 6,8','8':'0,0 6,0 6,8 0,8 0,0;0,4 6,4','9':'6,4 0,4 0,0 6,0 6,8 0,8',
':':'3,2 3,3;3,6 3,7','.':'0,8 0,8','-':'1,4 5,4',"'":'3,0 3,2','!':'3,0 3,5;3,8 3,8','?':'0,0 6,0 6,4 3,4 3,5;3,8 3,8',',':'1,8 0,9','/':'6,0 0,8','%':'6,0 0,8;0,0 1,0;5,8 6,8'}
def glyph(ch,k,t):
    m=np.zeros((int(9*k)+t+2,int(7*k)+t+2),np.uint8)
    for s in G.get(ch,'').split(';'):
        if not s: continue
        p=[tuple(int(round(float(v)*k)) for v in q.split(',')) for q in s.split()]
        if len(p)==1:p=p*2
        for a,b in zip(p,p[1:]):
            n=max(abs(b[0]-a[0]),abs(b[1]-a[1]),1)
            for i in range(n+1):
                x=round(a[0]+(b[0]-a[0])*i/n);y=round(a[1]+(b[1]-a[1])*i/n);m[y:y+t,x:x+t]=1
    return m>0
def adv(k,sp): return int(round(6*k))+sp
def width(s,k,t,sp): return len(s)*adv(k,sp)-sp+t
def line(s,k,t,sp,n=None,cursor=False):
    """mask; n letters typed, solid block cursor after them"""
    a=adv(k,sp);h=int(9*k)+t+2;m=np.zeros((h,len(s)*a+a+4),bool);n=len(s) if n is None else max(0,min(n,len(s)))
    for i,ch in enumerate(s[:n]):
        g=glyph(ch,k,t);w=min(g.shape[1],m.shape[1]-i*a);m[:,i*a:i*a+w]|=g[:h,:w]
    if cursor:m[0:int(round(8*k))+t,n*a:n*a+int(round(6*k))+t]=True
    return m
