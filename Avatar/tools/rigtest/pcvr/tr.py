import sys; sys.path.insert(0,'/home/claude/pcrig'); from jit import *
K=collections.Counter()
for n in ('old0','old1','new0','new1'):
    F=load('/home/claude/pcrig/log/L_tr_%s.txt'%n,95); D={}
    for v in F.values():
        for k in v:
            if isinstance(k,tuple) and k[0]=='W' and k[1].startswith('RSQTR'): D.setdefault(k[1],[]).append(v[k][:3,3]-v['cam'])
    print(n,{k:tuple(np.round(np.median(np.array(d),0)*MM).astype(int)) for k,d in D.items() if len(d)>30})
