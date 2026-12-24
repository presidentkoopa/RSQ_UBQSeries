# the chain of boards, tried outside the game: the draw, the card, the password, the colors, the table (the same sums as handler.zs, run.zs, pass.zs)
import random
def dice(st,n):
    st[0]=(st[0]*1103515245+12345)&0x7fffffff; return (st[0]>>8)%n if n>0 else 0
def draw(maps,seed,board):
    st=[seed];w=maps[:]
    for i in range(len(w)): k=i+dice(st,len(w)-i); w[i],w[k]=w[k],w[i]
    n=len(w);t=min(n,max(20,min(60,n//4))); return [w[(board*t+i)%n] for i in range(t)]
for n in (15,20,32,45,60,100,240,1000):
    M=['M%04d'%i for i in range(n)];r=[]
    for seed in random.sample(range(1,999999),40):
        seen=set();b=0
        while True:
            d=draw(M,seed,b)
            if seen&set(d): break
            seen|=set(d);b+=1
        assert draw(M,seed,3)==draw(M,seed,3); r.append((b,len(seen)))
    print(n,'maps loaded: boards before one comes again',min(r)[0],'using',min(r)[1])
F=[1,1,2,2,3];T=lambda s,t=0:max(1,min(11,min(F[(s-1)%5]+3*((s-1)//5),11)+t))
N=['','Common','Green','Blue','Purple','Cyan','Brown','Yellow','FireBlu','Gray','Red','Abyss']
for b in range(5): print('board',b+1,[N[T(b*5+r+1)] for r in range(5)])
assert all(T(s)<=T(s+1) for s in range(1,60))
A="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
def chk(v): return (sum(x*y for x,y in zip(v,(3,37,101,211,307,401,503,607,709)))+77)&1023
def make(seed,row,forks,cont,mark,board):
    more=row|forks<<3|min(7,cont)<<7;v=[seed>>15&31,seed>>10&31,seed>>5&31,seed&31,more>>5&31,more&31,mark>>5&31,mark&31,min(31,board)];c=chk(v)
    return ''.join(A[v[i]^(c+i*11&31)] for i in range(9))+A[c>>5]+A[c&31]
def opn(s):
    q=[A.index(x) for x in s];c=q[9]<<5|q[10];v=[q[i]^(c+i*11&31) for i in range(9)]
    if chk(v)!=c: return None
    more=v[4]<<5|v[5];return (v[0]<<15|v[1]<<10|v[2]<<5|v[3],more&7,more>>3&15,more>>7&7,v[6]<<5|v[7],v[8])
bad=0
for _ in range(200000):
    a=(random.randrange(1,999999),random.randrange(5),random.randrange(16),random.randrange(8),random.randrange(1024),random.randrange(32));s=make(*a);assert len(s)==11 and opn(s)==a
    i=random.randrange(11);t=s[:i]+random.choice([x for x in A if x!=s[i]])+s[i+1:];bad+=opn(t) is not None
print('passwords: 200000 there and back; one letter wrong and still taken:',bad)
