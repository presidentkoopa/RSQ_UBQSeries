# the new rule of toys.zs (Pulse, Steady, Read) and the board's Feel, beside the old one: false swings gone, true ones kept. Hand 18 out from him
import math
P=2.1; S=1.25
def run(case,new,hz=72,speed=0,turn=0,late=0,swing=0,sd=(1,0),menu=False):
    seen=0;calm=0;w1=w2=None;pos=[0.,0.];ang=0.;st=[(0,0)]*2;top=0;hist=[pos[:]];frame=0;gt=100
    for t in range(60):
        gt+=1
        if menu and t==30: gt+=400
        step=(speed,0) if t>5 else (0,0); pos=[pos[0]+step[0],pos[1]]; hist.append(pos[:])
        if turn and t==30: ang+=turn
        ha=ang if not(turn and late and t==30) else ang-turn
        lag=(0 if not speed or hz==0 else ((t*hz/35.)%1)/(hz/35.))          # part of a step the eye hangs back
        rel=[18*math.cos(math.radians(ha))-speed*lag*(t>5), 18*math.sin(math.radians(ha))]
        if menu and t>=30: rel[0]+=8
        if swing and 30<=t<36: rel=[rel[0]+sd[0]*swing*(t-29),rel[1]+sd[1]*swing*(t-29)]
        elif swing and t>=36: rel=[rel[0]+sd[0]*swing*6,rel[1]+sd[1]*swing*6]
        turned=turn and t==30
        if new:
            if calm>0: calm-=1
            if gt!=seen+1: calm=3
            if turned: calm=max(calm,2)
        seen=gt; st=[step,st[0]]
        if w1 is None or (new and calm>0): w1=rel[:];w2=rel[:]
        g=[0,0] if turned else [(rel[k]-w2[k])*.5 for k in(0,1)]
        if math.hypot(*g)>14: g=[0,0]
        if new:
            b=max(st,key=lambda q:math.hypot(*q)); l=math.hypot(*b)
            if l>=.5: u=(b[0]/l,b[1]/l); a=g[0]*u[0]+g[1]*u[1]; k=max(-.25*l,min(.25*l,a)); g=[g[0]-u[0]*k,g[1]-u[1]*k]
        w2=w1;w1=rel[:]
        if t>8: top=max(top,math.hypot(*g))
    return top
for n,k in [('walk %d Hz'%h,dict(hz=h,speed=6.3)) for h in(72,80,90,120)]+[('run %d Hz'%h,dict(hz=h,speed=12.7)) for h in(72,80,90,120)]+[('snap %d late %d'%(a,l),dict(turn=a,late=l)) for a in(30,45,90,120) for l in(0,1)]+[('menu, hand moved 8',dict(menu=True))]: print('%-22s still hand: old %.2f new %.2f %s'%(n,run(n,0,**k),run(n,1,**k),'FALSE SWING' if run(n,1,**k)>=S else 'ok'))
for v in (1.6,2.5,4,6):
    for sp in (0,6.3,12.7):
        for d in((1,0),(0,1)): a,b=run('',0,swing=v,speed=sp,hz=90,sd=d),run('',1,swing=v,speed=sp,hz=90,sd=d); print('true swing %.1f, moving %.1f, %s: old %.2f new %.2f'%(v,sp,'ahead' if d[0] else 'aside',a,b))
