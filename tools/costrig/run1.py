import sys; sys.path.insert(0,'/home/claude/rig/glt'); from fuzz import *
def fix(rng,T):
    h=T['texture8']; h[250,15]=[255,0,255,255]; h[253,15]=[0,255,0,255]; h[:,19,0]=0
marks={'size':{'tex':(64,64),'texture2':(1,1),'texture3':(1,1),'texture4':(1,1),'texture5':(512,256),'texture6':(256,256),'texture7':(512,256),'texture8':(512,256),'texture9':(512,256),'texture10':(512,256),'texture11':(512,256),'texture12':(512,256)},'fix':fix}
def ubo(ub,c):
    ub[48:51]=c['cam']; ub[51]=1; ub[52:56]=0; ub[56]=1.; i=ub.view('i4'); i[57]=0; i[58]=800; i[61]=0;i[62]=0
old,new=sys.argv[1:3]; N=int(sys.argv[3]); names=sys.argv[4].split(',') if len(sys.argv)>4 else None
KM={"world":("world",0,"world"),"liquid":("liquid",0,"liquid")}; K={'wall':('world',0),'wallk':('world',1),'floor':('world',2),'floork':('world',3),'screen':('world',4),'water':('liquid',0),'toxic':('liquid',1),'blood':('liquid',2),'lava':('liquid',3),'bluefire':('liquid',4)}
B={'world':load(new,lambda s:'screens in one program' in s),'liquid':load(new,lambda s:'five liquids in one program' in s)}; print(B)
B={k:P(v[0]) for k,v in B.items()}; f=fbo(); f2=fbo(); bad=0
for n,(prog,kind) in K.items():
    if names and n not in names: continue
    base=n[:-1] if n in('wallk','floork') else n
    a=load(old,lambda s:'// RSQ GITD Neon: %s (gen'%base in s and ('#define RF_KEEPER\n' in s)==(n in('wallk','floork')))
    A=P(a[0]); md=0; nz=0; dif=0; worst=(0,)
    for s in range(N):
        c=realize(make(s*7+11,marks,flat=None if 'wall' not in n else False if s%5 else True),ubo,s); r=np.random.default_rng(s+99)
        cd=[(int(x))/255. for x in (r.integers(0,16,3) if s%7 else r.integers(0,60,3))]; c['u']['uAddColor']=[*cd,0]
        if s%3==0: c['u']['uAddColor']=[0,0,0,0]
        c['u']['uSpecularMaterial']=[10.,.1]; x=draw(A,c,f); c['u']['uSpecularMaterial']=[float(kind),.1]; y=draw(B[prog],c,f2); free(c)
        e=np.where((x==y)|(np.isnan(x)&np.isnan(y)),0,np.abs(x-y)); e=np.nan_to_num(e,nan=9.); m=e.max(); nz+=np.std(x[...,:3])>1e-4; dif+=m>1/512
        if m>worst[0]: worst=(float(m),s,float((e.max(2)>1/512).mean()))
    print('%-9s %d scenes (%d with a picture in them): %d differ by half a color step or more; worst %s'%(n,N,nz,dif,worst),flush=True); bad+=dif
print('TOTAL BAD',bad)
