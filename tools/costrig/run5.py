# one world program against the three it is narrowed to, every kind
import sys; sys.argv=[sys.argv[0]]+sys.argv[1:]; exec(open('/home/claude/rig/glt/run1.py').read().split("K={'wall'")[0].split('KM=')[0])
T={'world':lambda s:'screens in one program' in s}; W={0:'#define RF_KIND (uSpecularMaterial.x > 0.5 ?',1:'#define RF_KIND (uSpecularMaterial.x > 0.5 ?',2:'#define RF_KIND (uSpecularMaterial.x > 2.5 ?',3:'#define RF_KIND (uSpecularMaterial.x > 2.5 ?',4:'#define RF_KIND 4 '}; f=fbo(); f2=fbo(); bad=0
for prog,t in T.items():
    A=P(load(old,t)[0]); BB={w:P(load(new,lambda s,w=w:w in s)[0]) for w in set(W.values())}
    for kind in range(5):
        dif=nz=0; w=(0,); B=BB[W[kind]]
        for s in range(N):
            wall=prog=='world' and kind<2
            c=realize(make(s*7+11+kind*1000,marks,flat=(s%5==0) if wall else (None if kind==4 or prog=='liquid' else True)),ubo,s); r=np.random.default_rng(s+99)
            c['u']['uAddColor']=[*[int(x)/255. for x in (r.integers(0,16,3) if s%7 else r.integers(0,60,3))],0] if s%3 else [0,0,0,0]; c['u']['uSpecularMaterial']=[float(kind),.1]
            x=draw(A,c,f); y=draw(B,c,f2); free(c); ok=np.isfinite(x).all(2).mean()>.5; e=np.where((x==y)|(np.isnan(x)&np.isnan(y)),0,np.abs(x-y)); e=np.nan_to_num(e,nan=9.); m=e.max(); nz+=ok and np.nanstd(x[...,:3])>1e-4; dif+=m>1/512
            if m>w[0]: w=(float(m),s,float((e.max(2)>1/512).mean()))
        print('%s %d: %d scenes (%d with a picture): %d differ; worst %s'%(prog,kind,N,nz,dif,w),flush=True); bad+=dif
print('TOTAL BAD',bad)
