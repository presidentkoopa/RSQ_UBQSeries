# How much of a real map survives on a floor of 19 x 15 platforms, 64 units each? Reads WADs only.
import sys, struct, re
import numpy as np
from collections import Counter, deque
MON={3004,9,65,3001,3002,58,3006,3005,69,3003,68,71,66,67,64,7,16,84}
def lumps(p):
    d=open(p,'rb').read(); n,o=struct.unpack_from('<ii',d,4)
    return d,[(d[o+16*i+8:o+16*i+16].split(b'\0')[0].decode('latin1').upper(),)+struct.unpack_from('<ii',d,o+16*i) for i in range(n)]
def maps(p):
    d,L=lumps(p); i=0
    while i<len(L):
        if i+1<len(L) and L[i+1][0]=='THINGS':
            m={}
            for nm,o,s in L[i+1:i+12]:
                if nm in('THINGS','LINEDEFS','SIDEDEFS','VERTEXES','SECTORS','BEHAVIOR') and nm not in m: m[nm]=d[o:o+s]
            yield L[i][0],m
        elif i+1<len(L) and L[i+1][0]=='TEXTMAP': yield L[i][0],None
        i+=1
def load(m):
    hx='BEHAVIOR' in m
    V=np.frombuffer(m['VERTEXES'],'<i2').reshape(-1,2).astype(float)
    if hx:
        a=np.frombuffer(m['LINEDEFS'],dtype=np.dtype([('a','<u2'),('b','<u2'),('f','<u2'),('s','u1'),('g','u1',5),('r','<u2'),('l','<u2')]))
        t=np.frombuffer(m['THINGS'],dtype=np.dtype([('id','<i2'),('x','<i2'),('y','<i2'),('z','<i2'),('an','<i2'),('ty','<i2'),('f','<u2'),('s','u1',6)]))
    else:
        a=np.frombuffer(m['LINEDEFS'],dtype=np.dtype([('a','<u2'),('b','<u2'),('f','<u2'),('s','<u2'),('g','<u2'),('r','<u2'),('l','<u2')]))
        t=np.frombuffer(m['THINGS'],dtype=np.dtype([('x','<i2'),('y','<i2'),('an','<i2'),('ty','<i2'),('f','<u2')]))
    sd=np.frombuffer(m['SIDEDEFS'],dtype=np.dtype([('o','<i2',2),('t','S8',3),('s','<u2')]))['s'].astype(int)
    se=np.frombuffer(m['SECTORS'],dtype=np.dtype([('f','<i2'),('c','<i2'),('t','S8',2),('l','<i2'),('sp','<i2'),('tg','<i2')]))
    side=lambda q: np.where((q!=65535)&(q<len(sd)),sd[np.minimum(q,len(sd)-1)],-1)
    A,B=V[a['a']],V[a['b']]
    return A,B,side(a['r'].astype(int)),side(a['l'].astype(int)),se,t
def rows(A,B,R,Lf,ys,xs):
    out=np.full((len(ys),len(xs)),-1,int)
    for j,y in enumerate(ys):
        k=np.nonzero((A[:,1]>y)!=(B[:,1]>y))[0]
        if not len(k): continue
        x=A[k,0]+(y-A[k,1])*(B[k,0]-A[k,0])/(B[k,1]-A[k,1])
        o=np.argsort(x,kind='stable'); x=x[o]; k=k[o]
        # the side facing +x of a line going up is its right side
        s=np.where(B[k,1]>A[k,1],R[k],Lf[k])
        i=np.searchsorted(x,xs)-1
        out[j]=np.where(i>=0,s[np.maximum(i,0)],-1)
    return out
W,H,T,S=19,15,64,4
def study(p):
    res=[]
    for name,m in maps(p):
        if m is None or 'THINGS' not in m: continue
        try: A,B,R,Lf,se,t=load(m)
        except Exception as e: print('skip',name,e); continue
        st=t[t['ty']==1]
        mo=t[np.isin(t['ty'],list(MON))&((t['f']&4)!=0)&((t['f']&16)==0)]
        if not len(st) or not len(mo): continue
        G=32; x0,y0=A.min(0)-G; x1,y1=A.max(0)+G
        xs=np.arange(x0+.37,x1,G); ys=np.arange(y0+.41,y1,G)
        g=rows(A,B,R,Lf,ys,xs)>=0
        seen=np.zeros_like(g); q=deque()
        c=(int((st['y'][0]-y0)//G),int((st['x'][0]-x0)//G))
        for dy in(-1,0,1):
            for dx in(-1,0,1):
                a=(c[0]+dy,c[1]+dx)
                if 0<=a[0]<g.shape[0] and 0<=a[1]<g.shape[1] and g[a]: seen[a]=1; q.append(a)
        while q:
            a=q.popleft()
            for d in((1,0),(-1,0),(0,1),(0,-1)):
                b=(a[0]+d[0],a[1]+d[1])
                if 0<=b[0]<g.shape[0] and 0<=b[1]<g.shape[1] and g[b] and not seen[b]: seen[b]=1; q.append(b)
        ok=[seen[min(int((y-y0)//G),g.shape[0]-1),min(int((x-x0)//G),g.shape[1]-1)] for x,y in zip(mo['x'],mo['y'])]
        mo=mo[np.array(ok,bool)]
        if not len(mo): continue
        X,Y=mo['x'].astype(float),mo['y'].astype(float)
        n=[int(((abs(X-x)<W*T/2)&(abs(Y-y)<H*T/2)).sum()) for x,y in zip(X,Y)]
        b=int(np.argmax(n)); ins=(abs(X-X[b])<W*T/2)&(abs(Y-Y[b])<H*T/2)
        cx,cy=round(X[ins].mean()/64)*64,round(Y[ins].mean()/64)*64
        best=None
        for ox in range(0,64,16):                       # slide the grid to where the walls line up best
            for oy in range(0,64,16):
                sx=cx-W*T/2+ox+(np.arange(W*S)+.5)*T/S+.13; sy=cy-H*T/2+oy+(np.arange(H*S)+.5)*T/S+.17
                sec=rows(A,B,R,Lf,sy,sx)
                f=np.where(sec>=0,se['f'][np.maximum(sec,0)],9999); f=np.where((sec>=0)&(se['c'][np.maximum(sec,0)]-f<56),9999,f)
                blk=f.reshape(H,S,W,S).transpose(0,2,1,3).reshape(H,W,S*S)
                mode=np.zeros((H,W),int); share=np.zeros((H,W))
                for r in range(H):
                    for q2 in range(W):
                        v,k=np.unique(blk[r,q2],return_counts=True); i=k.argmax(); mode[r,q2]=v[i]; share[r,q2]=k[i]/16
                sc=share.mean()
                if best is None or sc>best[0]: best=(sc,mode,share,sx[0],sy[0])
        sc,mode,share,ax,ay=best
        fl=mode[mode<9999]
        if not len(fl): continue
        base=Counter(fl.tolist()).most_common(1)[0][0]; rel=fl-base
        res.append(dict(map=name,mon=int(ins.sum()),x=int(cx),y=int(cy),same=sc,clean=(share>.93).mean(),wall=(mode==9999).mean(),span=int(fl.max()-fl.min()),hs=len(set(fl.tolist())),fit=float(((rel>=0)&(rel<=192)).mean()),low=float((rel<0).mean()),mode=mode,base=base))
    return res
if __name__=='__main__':
    import pickle
    al={}
    for p in sys.argv[2:]:
        r=study(p); al[p.split('/')[-1]]=r
        if not r: print(p.split('/')[-1],'no readable maps'); continue
        g=lambda k: np.median([z[k] for z in r])
        print(f"{p.split('/')[-1]}: maps {len(r)} | area kept, median {g('same')*100:.0f}% | blocks all one height {g('clean')*100:.0f}% | solid wall {g('wall')*100:.0f}% | floor heights in it {g('hs'):.0f} | floor span {g('span'):.0f} | open floor within 0..192 of its commonest floor {g('fit')*100:.0f}%, below it {g('low')*100:.0f}% | monsters {g('mon'):.0f}")
    pickle.dump(al,open(sys.argv[1],'wb'))
