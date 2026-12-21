# fuzz.py : do two shader programs, exactly as the engine compiled them, draw the same colors? Random inputs, real field layout; EGL + Mesa.
import moderngl,numpy as np,re,sys,os,glob
ctx=moderngl.create_context(standalone=True,backend='egl',require=310) if 0 else moderngl.create_standalone_context(backend='egl')
W=96
def load(d,test):
    r=[f for f in glob.glob(d+'/FS_*') if (lambda s: test(s) and 'GBUFFER_PASS' not in s.split('precision')[0])(open(f,errors='replace').read())]
    return r
def vs_for(fs):
    ins=re.findall(r'^\s*(flat\s+)?in\s+(vec[234]|float)\s+(\w+)\s*;',fs,re.M)
    out='#version 310 es\nprecision highp float; precision highp int;\n'; body=''
    for fl,t,n in ins:
        out+='%sout %s %s;\nuniform %s A_%s; uniform %s B_%s; uniform %s C_%s;\n'%(fl,t,n,t,n,t,n,t,n); body+='%s=A_%s+B_%s*q.x+C_%s*q.y; '%(n,n,n,n)
    return out+'void main(){ vec2 q=vec2(gl_VertexID==1?2.0:0.0,gl_VertexID==2?2.0:0.0); gl_Position=vec4(q*2.0-1.0,0.5,1.0); %s}'%body
class P:
    def __init__(s,f):
        s.src=open(f,errors='replace').read(); s.p=ctx.program(vertex_shader=vs_for(s.src),fragment_shader=s.src); s.v=ctx.vertex_array(s.p,[]); s.f=f
def canvases(rng,marks):
    T={}
    for u,(w,h) in marks['size'].items():
        a=rng.integers(0,256,(h,w,4),dtype=np.uint8)
        k=rng.random()
        if k<.5: a[rng.random((h,w))<rng.random()]=0
        if rng.random()<.5: a=(a*rng.random()).astype(np.uint8)
        a[...,3]=255; T[u]=a
    marks['fix'](rng,T); return T
def draw(p,case,fbo):
    ctx.disable(moderngl.BLEND|moderngl.DEPTH_TEST); fbo.use(); fbo.clear(.123,.456,.789,.5)
    unit=0
    for n in p.p:
        m=p.p[n]
        if isinstance(m,moderngl.UniformBlock): 
            m.binding=0; continue
        if not isinstance(m,moderngl.Uniform): continue
        if m.gl_type in (0x8B5E,0x8DC1): 
            t=case['tex'].get(n) if m.gl_type==0x8B5E else case['arr']
            t=t or case['tex']['tex']; t.use(unit); m.value=unit; unit+=1; continue
        v=case['u'].get(n)
        if v is None:
            r=np.random.default_rng(abs(hash_(n))+case['seed']); v=r.random(m.array_length*m.dimension) if m.gl_type not in (0x1404,0x1405) else r.integers(0,2,m.dimension)
        v=np.atleast_1d(np.array(v)).ravel()
        if m.gl_type in (0x1404,): m.value=int(v[0]) if m.dimension==1 else tuple(int(x) for x in v)
        else: m.write(np.resize(v,m.array_length*m.dimension).astype('f4').tobytes())
    case['ubo'].bind_to_uniform_block(0); p.v.render(moderngl.TRIANGLES,3); ctx.finish()
    return np.frombuffer(fbo.read(components=4,dtype='f4'),'f4').reshape(W,W,4)
import zlib
def hash_(s): return zlib.crc32(s.encode())&0xffffff
def make(seed,marks,flat=None):
    rng=np.random.default_rng(seed); u={}; flat=rng.random()<.5 if flat is None else flat
    c=rng.uniform(-900,900,3); s=rng.uniform(20,400)
    N=np.array([0,rng.choice([-1,1]),0.]) if flat else np.array([np.cos(a:=rng.random()*6.283),0,np.sin(a)])
    X=np.array([1.,0,0]) if flat else np.array([-N[2],0,N[0]]); Y=np.cross(N,X); X=X*s;Y=Y*s
    cam=c+X*.5+Y*.5+N*rng.uniform(20,500)*(1 if rng.random()<.9 else -1)+rng.uniform(-60,60,3)
    u.update(A_pixelpos=[*c,300],B_pixelpos=[*X,0],C_pixelpos=[*Y,0],A_vWorldNormal=[*N,1],B_vWorldNormal=[0]*4,C_vWorldNormal=[0]*4,A_vEyeNormal=[0,0,1,1],B_vEyeNormal=[0]*4,C_vEyeNormal=[0]*4)
    u.update(A_vTexCoord=[*rng.random(2),0,0],B_vTexCoord=[1.5,0,0,0],C_vTexCoord=[0,1.5,0,0],A_glowdist=[rng.uniform(-20,150),rng.uniform(-20,150),0],B_glowdist=[0,0,0],C_glowdist=[128,-128,0])
    l=rng.choice([1.,rng.random()]); u.update(A_vColor=[l,l,l,1],B_vColor=[0]*4,C_vColor=[0]*4)
    u.update(uTextureMode=0,uFogEnabled=int(rng.choice([0,-1,1])),uLightIndex=-1,uBoneIndexBase=-1,uAlphaThreshold=.5,uDesaturationFactor=0.,uGlobalFade=0,uGlobalFadeMode=0,uObjectColor=[1,1,1,1],uObjectColor2=[0,0,0,0],uAddColor=[0,0,0,0],uTextureBlendColor=[0]*4,uTextureModulateColor=[1]*4,uTextureAddColor=[0]*4,uFogColor=[*rng.random(3)*.2,0],uLightLevel=float(rng.choice([-1.,rng.random()])),uFogDensity=.001,timer=rng.random()*500,uDynLightColor=[0]*4,uDetailParms=[1,1,1,1])
    code=[(int(x)&15)/255. for x in rng.integers(0,256,3)]
    g=[*rng.random(3),rng.choice([0,rng.uniform(16,300)])]; h=[*rng.random(3),rng.choice([0,rng.uniform(16,300)])]
    u.update(uGlowTopColor=g,uGlowBottomColor=h,uGlowTopPlane=[0,0,0,0],uGlowBottomPlane=[0,0,0,0])
    ub=rng.random(256).astype('f4'); T=canvases(rng,marks)
    return dict(seed=seed,u=u,cam=cam,T=T,ub=ub)
def realize(case,ubo_layout,rngseed):
    ub=case['ub'].copy(); ubo_layout(ub,case); case['ubo']=ctx.buffer(ub.tobytes()); case['tex']={}
    for n,a in case['T'].items(): t=ctx.texture((a.shape[1],a.shape[0]),4,a.tobytes()); t.filter=(moderngl.NEAREST,moderngl.NEAREST); case['tex'][n]=t
    case['arr']=ctx.texture_array((2,2,1),4,b'\0'*16); return case
def free(case):
    for t in case['tex'].values(): t.release()
    case['arr'].release(); case['ubo'].release()
def fbo(): return ctx.framebuffer([ctx.texture((W,W),4,dtype='f4')])
