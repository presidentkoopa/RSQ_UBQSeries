"""looks at rooms of RSQCLASS without the game: walls, floors, the hall's own models. view.py <wad> <out dir> <controls dir>"""
import sys,os,re,math,struct,glob,json
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, moderngl
from PIL import Image, ImageDraw
from mapread import load
from shapely.geometry import LineString, Polygon, Point
from shapely.ops import unary_union, polygonize, triangulate
class World:
    def __init__(s,wad,ctl):
        s.ctl=ctl; G=load(wad); s.G=G; s.img={}; s.tx={}
        t=open(ctl+'/TEXTURES.txt').read()
        for m in re.finditer(r'(?i)texture\s+"?(\w+)"?\s*,\s*(\d+)\s*,\s*(\d+)\s*\{(.*?)\}',t,re.S):
            b=m.group(4); xs=re.search(r'(?i)xscale\s+([\d.]+)',b); ys=re.search(r'(?i)yscale\s+([\d.]+)',b); p=re.search(r'(?i)patch\s+"?([^",\s]+)',b)
            s.tx[m.group(1).upper()]=(int(m.group(2)),int(m.group(3)),float(xs.group(1)) if xs else 1,float(ys.group(1)) if ys else 1,p.group(1) if p else None)
        s.files={}
        for d in ('textures','flats','graphics'):
            for f in glob.glob(ctl+'/'+d+'/**/*.*',recursive=True): s.files.setdefault(os.path.splitext(os.path.basename(f))[0].upper(),f)
        s.bat={}
        V=[(v['x'],v['y']) for v in G['vertex']]; S=G['sidedef']; C=G['sector']; s.V=V
        for l in G['linedef']:
            a,b=V[l['v1']],V[l['v2']]
            f=S[l['sidefront']]; B=S[l['sideback']] if 'sideback' in l else None
            s.side(l,a,b,f,B,C); 
            if B: s.side(l,b,a,B,f,C)
        # floors
        seg=[LineString([V[l['v1']],V[l['v2']]]) for l in G['linedef']]
        polys=list(polygonize(unary_union(seg)))
        from shapely.strtree import STRtree
        tree=STRtree(seg)
        for p in polys:
            q=p.representative_point(); 
            # which sector: nearest line, by side
            ray=LineString([(q.x,q.y),(q.x+3000,q.y+0.37)]); best=None
            for i in tree.query(ray):
                it=ray.intersection(seg[i])
                if it.is_empty: continue
                d=it.distance(q)
                if best is None or d<best[0]: best=(d,i)
            if not best: continue
            l=G['linedef'][best[1]]; a,b=V[l['v1']],V[l['v2']]
            right=(b[0]-a[0])*(q.y-a[1])-(b[1]-a[1])*(q.x-a[0])<0
            sd=S[l['sidefront']] if right else (S[l['sideback']] if 'sideback' in l else None)
            if sd is None: continue
            c=C[sd['sector']]
            if c['heightfloor']>=c['heightceiling'] : continue
            for tr in triangulate(p):
                if not p.buffer(0.01).contains(tr.representative_point()): continue
                xy=list(tr.exterior.coords)[:3]
                z=c['heightfloor']; sc=c.get('xscalefloor',1)
                s.add(c['texturefloor'],[(x,y,z,(x)*sc,-(y)*sc) for x,y in xy],0.8)
        s.models()
    def tex(s,n):
        """image path, units wide, units high"""
        n=n.upper()
        if n in s.tx:
            w,h,xs,ys,p=s.tx[n]
            f=(s.ctl+'/'+p) if p and os.path.exists(s.ctl+'/'+p) else s.files.get(os.path.splitext(os.path.basename(p or n))[0].upper())
            return f,w/xs,h/ys
        f=s.files.get(n)
        if not f: return None,64,64
        im=Image.open(f); return f,im.size[0],im.size[1]
    def add(s,t,v,shade): s.bat.setdefault(t.upper(),[]).append((v,shade))
    def side(s,l,a,b,sd,ot,C):
        L=math.dist(a,b); c=C[sd['sector']]; f,h=c['heightfloor'],c['heightceiling']
        sh=0.75+0.25*abs(b[0]-a[0])/max(L,.01)
        def quad(z0,z1,t,pegz,sx,sy,ox):
            if z1<=z0 or not t or t=='-': return
            o=ox
            u0,u1=o,o+L*1
            q=[(a[0],a[1],z0,u0*sx,(pegz-z0)*sy),(b[0],b[1],z0,u1*sx,(pegz-z0)*sy),(b[0],b[1],z1,u1*sx,(pegz-z1)*sy),(a[0],a[1],z1,u0*sx,(pegz-z1)*sy)]
            s.add(t,[q[0],q[1],q[2],q[0],q[2],q[3]],sh)
        if ot is None:
            sx,sy=sd.get('scalex_mid',1),sd.get('scaley_mid',1); t=sd.get('texturemiddle')
            _,tw,th=s.tex(t or '-')
            quad(f,h,t,(f+th/sy) if l.get('dontpegbottom') else h,sx,sy,sd.get('offsetx_mid',0))
        else:
            o=C[ot['sector']]
            quad(f,min(h,o['heightfloor']),sd.get('texturebottom'),h if l.get('dontpegbottom') else o['heightfloor'],sd.get('scalex_bottom',1),sd.get('scaley_bottom',1),sd.get('offsetx_bottom',0))
            quad(max(f,o['heightceiling']),h,sd.get('texturetop'),h if l.get('dontpegtop') else o['heightceiling']+s.tex(sd.get('texturetop') or '-')[2],sd.get('scalex_top',1),sd.get('scaley_top',1),sd.get('offsetx_top',0))
    def mesh(s,p):
        if p.endswith('.obj'):
            v=[];tri=[];vt=[]
            for l in open(p,errors='replace'):
                q=l.split()
                if not q: continue
                if q[0]=='v': x,y,z=map(float,q[1:4]); v.append((x,z,y))
                elif q[0]=='f':
                    i=[int(w.split('/')[0]) for w in q[1:]]; i=[k-1 if k>0 else len(v)+k for k in i]
                    for k in range(1,len(i)-1): tri+= [i[0],i[k],i[k+1]]
            return np.array([v[i] for i in tri],float)
        b=open(p,'rb').read(); ns,of=struct.unpack_from('<i',b,84)[0],struct.unpack_from('<i',b,100)[0]; out=[]
        for _ in range(ns):
            nf,nsh,nv,nt=struct.unpack_from('<iiii',b,of+72); ot,osh,ost,ov,oe=struct.unpack_from('<iiiii',b,of+88)
            v=np.array([struct.unpack_from('<hhh',b,of+ov+8*i) for i in range(nv)],float)/64
            idx=np.frombuffer(b,'<i4',nt*3,of+ot); out.append(v[idx]); of+=oe
        return np.concatenate(out)
    def models(s):
        md=open(s.ctl+'/MODELDEF.txt').read(); z=open(s.ctl+'/zscript/rsqct/show_data.zs').read()
        i=z.index('class RSQCT_ShowData'); z=z[i:z.index('}\nclass',i)]
        col=lambda n:[q.strip().strip('"') for q in re.search(r' %s\[\] = \{(.*?)\};'%n,z).group(1).split(',')]
        cls,X,Y,Z,A,P=col('CLS'),*[list(map(float,col(k))) for k in 'XYZAP']; s.show=[]
        cache={}
        for c,x,y,h,a,p in zip(cls,X,Y,Z,A,P):
            if c not in cache:
                m=re.search(r'Model %s\n\{(.*?)\n\}'%c,md,re.S).group(1); sc=list(map(float,re.search(r'Scale ([-\d. ]+)',m).group(1).split())); of=list(map(float,re.search(r'Offset ([-\d. ]+)',m).group(1).split()))
                vv=np.concatenate([s.mesh(s.ctl+'/models/rsqct/show/'+f) for f in re.findall(r'(?m)^\s*Model \d+ "([^"]+)"',m)]); cache[c]=vv*sc+of
            v=cache[c]; r=math.radians(a); R=np.array([[math.cos(r),-math.sin(r),0],[math.sin(r),math.cos(r),0],[0,0,1]]); w=v@R.T
            s.show.append((c,x,y,h,w.min(0)+[x,y,0],w.max(0)+[x,y,0])); fz=s.floor(x,y); w=w+[x,y,h+fz]
            lo=w.min(0);hi=w.max(0)
            e1=w[1::3]-w[0::3]; e2=w[2::3]-w[0::3]; n=np.cross(e1,e2); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); sh=0.45+0.5*np.abs(n@np.array([.5,.3,.8]))
            s.bat.setdefault('*MODEL',[]).append((w,sh))
    def floor(s,x,y):
        V,S,C=s.V,s.G['sidedef'],s.G['sector']; best=None
        if not hasattr(s,'_L'): s._L=[(V[l['v1']],V[l['v2']],l) for l in s.G['linedef']]
        y+=.013
        for a,b,l in s._L:
            if (a[1]>y)==(b[1]>y): continue
            ix=a[0]+(y-a[1])/(b[1]-a[1])*(b[0]-a[0])
            if ix<=x: continue
            if best is None or ix<best[0]:
                right=(b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0])<0
                sd=S[l['sidefront']] if right else (S[l['sideback']] if 'sideback' in l else None)
                best=(ix,C[sd['sector']]['heightfloor'] if sd else 0)
        return best[1] if best else 0
class Viewer:
    def __init__(v,w,size=(960,540)):
        v.w=w; v.size=size; c=v.c=moderngl.create_standalone_context(backend='egl'); c.enable(moderngl.DEPTH_TEST)
        v.p=c.program(vertex_shader='#version 330\nuniform mat4 m;in vec3 p;in vec2 t;in float s;out vec2 u;out float h;void main(){gl_Position=m*vec4(p,1);u=t;h=s;}',
            fragment_shader='#version 330\nuniform sampler2D x;uniform int k;in vec2 u;in float h;out vec4 o;void main(){vec4 c=k==1?vec4(.95,.6,.25,1):texture(x,u);if(c.a<.4)discard;o=vec4(c.rgb*h,1);}')
        v.f=c.simple_framebuffer(size,samples=0); v.d=[]
        for t,q in w.bat.items():
            if t=='*MODEL':
                P=np.concatenate([a for a,_ in q]); S=np.concatenate([np.repeat(b,3) for _,b in q]); A=np.column_stack([P,np.zeros((len(P),2)),S]); tx=None
            else:
                f,tw,th=w.tex(t); rows=[]
                for vv,sh in q: rows+= [(x,y,z,a/tw,b/th,sh) for x,y,z,a,b in vv]
                A=np.array(rows)
                im=Image.open(f).convert('RGBA') if f else Image.new('RGBA',(4,4),(60,60,70,255))
                if max(im.size)>2048: im.thumbnail((2048,2048))
                tx=c.texture(im.size,4,im.tobytes()); tx.build_mipmaps(); tx.filter=(moderngl.LINEAR_MIPMAP_LINEAR,moderngl.LINEAR); tx.anisotropy=8
            b=c.buffer(A.astype('f4').tobytes()); v.d.append((c.vertex_array(v.p,[(b,'3f 2f 1f','p','t','s')]),tx))
    def shot(v,eye,at,fov=90):
        e=np.array(eye,float); f=np.array(at,float)-e; f/=np.linalg.norm(f); r=np.cross(f,[0,0,1]); r/=np.linalg.norm(r); u=np.cross(r,f)
        M=np.eye(4); M[0,:3],M[1,:3],M[2,:3]=r,u,-f; M[:3,3]=-M[:3,:3]@e
        asp=v.size[0]/v.size[1]; g=1/math.tan(math.radians(fov)/2); n,fa=1,6000
        P=np.array([[g,0,0,0],[0,g*asp,0,0],[0,0,-(fa+n)/(fa-n),-2*fa*n/(fa-n)],[0,0,-1,0]])
        v.f.use(); v.c.clear(.02,.02,.03); v.p['m'].write((P@M).T.astype('f4').tobytes())
        for a,t in v.d:
            v.p['k'].value=0 if t else 1
            if t: t.use()
            a.render()
        return Image.frombytes('RGB',v.size,v.f.read()).transpose(Image.FLIP_TOP_BOTTOM)
