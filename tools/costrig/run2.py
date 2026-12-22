# tiers: each of the twelve programs against the one, wrapped as the engine wraps a sprite's shader
import sys,re,zipfile; sys.path.insert(0,'/home/claude/rig/glt'); from fuzz import *
old,new=zipfile.ZipFile(sys.argv[1]),zipfile.ZipFile(sys.argv[2]); N=int(sys.argv[3]); thing=open('/home/claude/rig/fp/g_thing.txt').read() if 0 else None
d=load('/tmp/sd',lambda s:'RSQ Texture Lights: THE FIELD' in s); txt=None
for f in d:
    s=open(f,errors='replace').read(); i=s.index('// RSQ Texture Lights: THE FIELD'); 
    st=s.rfind('#line',0,i); a=s[:i]; body=s[i:]; txt=(a,body); break
# what follows the material's own text in the engine's file
e=max(m.end() for m in re.finditer(r'^\tRF_Smoke\(material\);\s*\n\}\n',body,re.M)); post=body[e:]; print('after the material text:',repr(post[:90]),len(post))
head=re.sub(r'#define (fldtex|flztex|skytex|hdrtex|rmltex) texture\d+\n','',a); D=''.join('#define %s texture%d\n'%(n,5+i) for i,n in enumerate(('LTSWITCH','fldtex','flztex','skytex','hdrtex','rmltex')))
j=head.index('#extension'); j=head.index('\n',j)+1; head=head[:j]+D+head[j:]
def mk(t,n): p='/tmp/lt_%s.glsl'%n; open(p,'w').write(head+t+post); return P(p)
def fix(rng,T):
    h=T['texture9']; h[250,15]=[255,0,255,255]; h[253,15]=[0,255,0,255]; h[:,19,0]=0; T['texture5'][...]=255 if rng.random()<.85 else 0
    t=T['tex']; t[...,3]=np.where(rng.random(t.shape[:2])<.3,0,255)
marks={'size':{'tex':(64,64),'texture2':(1,1),'texture3':(1,1),'texture4':(1,1),'texture5':(32,32),'texture6':(512,256),'texture7':(256,256),'texture8':(256,256),'texture9':(512,256),'texture10':(512,256)},'fix':fix}
def ubo(ub,c):
    ub[48:51]=c['cam']; ub[51]=1; ub[52:56]=0; ub[56]=1.; i=ub.view('i4'); i[57]=0; i[58]=800; i[61]=0;i[62]=0
names=sorted(re.findall(r'lt_(\w+)\.fp',' '.join(old.namelist()))); B=mk(new.read('shaders/rstl/lt_tiers.fp').decode(),'tiers'); f=fbo(); f2=fbo(); bad=0
for k,n in enumerate(names):
    A=mk(old.read('shaders/rstl/lt_%s.fp'%n).decode(),n); dif=nz=wr=0; worst=(0,)
    for s in range(N):
        c=realize(make(s*13+5,marks,flat=False),ubo,s); r=np.random.default_rng(s+7)
        c['u']['uObjectColor']=[*r.random(3),1]; c['u']['uSpecularMaterial']=[10.,.1]; x=draw(A,c,f); c['u']['uSpecularMaterial']=[float(k),.1]; y=draw(B,c,f2); c['u']['uSpecularMaterial']=[float((k+1)%12),.1]; z=draw(B,c,f2); free(c)
        e=np.where((x==y)|(np.isnan(x)&np.isnan(y)),0,np.abs(x-y)); e=np.nan_to_num(e,nan=9.); m=e.max(); nz+=np.std(x[...,:3])>1e-4; dif+=m>1/512; wr+=np.nanmax(abs(x-z))>1/512
        if m>worst[0]: worst=(float(m),s,float((e.max(2)>1/512).mean()))
    print('%-8s %d scenes (%d with a picture): %d differ; worst %s; against the wrong tier %d differ'%(n,N,nz,dif,worst,wr),flush=True); bad+=dif
print('TOTAL BAD',bad)
