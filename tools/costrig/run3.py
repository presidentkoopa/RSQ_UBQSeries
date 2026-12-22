import sys; sys.path.insert(0,'/home/claude/rig/glt'); from fuzz import *
def fix(rng,T):
    h=T['texture8']; h[250,15]=[255,0,255,255]; h[253,15]=[0,255,0,255]; h[:,19,0]=0; t=T['tex']; t[...,3]=np.where(rng.random(t.shape[:2])<.3,0,255)
marks={'size':{'tex':(64,64),'texture2':(1,1),'texture3':(1,1),'texture4':(1,1),'texture5':(512,256),'texture6':(256,256),'texture7':(256,256),'texture8':(512,256),'texture9':(512,256)},'fix':fix}
def ubo(ub,c):
    ub[48:51]=c['cam']; ub[51]=1; ub[52:56]=0; ub[56]=1.; i=ub.view('i4'); i[57]=0; i[58]=800; i[61]=0;i[62]=0
f=fbo(); f2=fbo(); N=int(sys.argv[3]); bad=0
for n,t in (('thing',lambda s:'// sprites' in s or 'sprites (monsters' in s),('skin',lambda s:'skins of models' in s)):
    a,b=(load(d,t) for d in sys.argv[1:3]); print(n,len(a),len(b)); A,B=P(a[0]),P(b[0]); dif=nz=0; w=(0,)
    for s in range(N):
        c=realize(make(s*13+5,marks,flat=False),ubo,s); x=draw(A,c,f); y=draw(B,c,f2); free(c)
        if s%4==0: pass
        e=np.where((x==y)|(np.isnan(x)&np.isnan(y)),0,np.abs(x-y)); e=np.nan_to_num(e,nan=9.); m=e.max(); nz+=np.std(x[...,:3])>1e-4; dif+=m>1/512
        if m>w[0]: w=(float(m),s,float((e.max(2)>1/512).mean()))
    print('%s %d scenes (%d with a picture): %d differ; worst %s'%(n,N,nz,dif,w),flush=True)
