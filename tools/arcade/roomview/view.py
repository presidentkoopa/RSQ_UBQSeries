"""TOOL ONLY: the break room drawn from its own map, textures and models, with no game started. gcc -O3 -o rast rast.c -lm; python3 view.py <out.png> scene.py "(x,y,z,yaw,pitch,fov,seconds)" up|down (the wall between the halls)"""
import sys,re,os,math,struct,subprocess,numpy as np
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..'))+'/'; A=R+'ArcadeSystems/'; G=A+'graphics/rsqas/'
sys.path.insert(0,R+'tools/arcade'); import mkroom
m=mkroom.build(); m.udmf(); rects=m.rects
TX={}; 
for f in ('TEXTURES.halls','TEXTURES.rainbow','TEXTURES.txt'):
    for l in open(A+f):
        q=re.match(r'Texture "(\w+)", (\d+), (\d+) \{ XScale ([\d.]+) YScale ([\d.]+).*?Patch "([^"]+)"',l)
        if q: TX[q[1]]=(A+q[6],int(q[2])/float(q[4]),int(q[3])/float(q[5]))
def find(n):
    if n in TX: return TX[n]
    for d,_,fs in os.walk(A):
        for f in fs:
            if os.path.splitext(f)[0]==n and f.endswith('.png'): w,h=Image.open(d+'/'+f).size; return (d+'/'+f,w,h)
    return None
texs=[];ids={}
def tid(path,im=None):
    if path in ids: return ids[path]
    im=(im or Image.open(path)).convert('RGBA'); ids[path]=len(texs); texs.append(im); return ids[path]
tris=[]
def quad(p,uv,t,light,fl=0):
    for i in ((0,1,2),(0,2,3)): tris.append((sum([list(p[k]) for k in i],[]),sum([list(uv[k]) for k in i],[]),t,fl,light))
def surf(n): 
    if n not in TX: TX[n]=find(n) or find('RQXHWT')
    q=TX[n]; return tid(q[0]),q[1],q[2],1 if n.startswith('RQXHZ') else 0
down=len(sys.argv)>4 and sys.argv[4]=='down'
for r in rects:
    if r.get('tag')==11: r['floor']=0 if down else r['ceil']
xs=sorted({r[k] for r in rects if not r.get('pts') for k in ('x0','x1')}); ys=sorted({r[k] for r in rects if not r.get('pts') for k in ('y0','y1')})
cell={}
for n,r in enumerate(rects):
    if r.get('pts'): continue
    for i in range(xs.index(r['x0']),xs.index(r['x1'])):
        for j in range(ys.index(r['y0']),ys.index(r['y1'])): cell[i,j]=None if r.get('void') else n
L=lambda v:(v/255.)**1.0
for (i,j),n in cell.items():
    if n is None: continue
    r=rects[n];
    if ys[j]>1100 or xs[i]>470: continue
    for z,t in ((r['floor'],r['ftex']),(r['ceil'],r['ctex'])):
        q,w,h,fl=surf(t); p=[(xs[a],ys[b],z) for a,b in ((i,j),(i+1,j),(i+1,j+1),(i,j+1))]
        quad(p,[(x/w,-y/h) for x,y,_ in p],q,L(r['light']),fl)
for p,q,a,b in m.lines:
    if max(p[0],q[0])>470: continue
    r=rects[a]; ln=math.hypot(q[0]-p[0],q[1]-p[1]); base=(p[0]+p[1]) if 0 else 0
    al=lambda pt:(pt[1] if p[0]==q[0] else pt[0])
    def wall(z0,z1,t,light,ref):
        if z1<=z0: return
        k,w,h,fl=surf(t); quad([(*p,z0),(*q,z0),(*q,z1),(*p,z1)],[(al(p)/w,(ref-z0)/h),(al(q)/w,(ref-z0)/h),(al(q)/w,(ref-z1)/h),(al(p)/w,(ref-z1)/h)],k,light,fl)
    if b<0: wall(r['floor'],r['ceil'],r['wall'],L(r['light']),r['ceil']); continue
    o=rects[b]
    lo,hi=(r,o) if r['floor']<o['floor'] else (o,r)
    # the face belongs to the lower one, its picture is the other's `side`
    wall(lo['floor'],min(hi['floor'],lo['ceil']),hi['side'],L(lo['light']),hi['floor'])
    lo,hi=(r,o) if r['ceil']>o['ceil'] else (o,r)
    wall(max(hi['ceil'],lo['floor']),lo['ceil'],hi.get('sidetop') or hi['side'],L(lo['light']),lo['ceil'])
def flat(path,x,y,z,w,h,face,light=1,fl=4,im=None):      # foot in the middle
    a=math.radians(face); rx,ry=-math.sin(a),math.cos(a); t=tid(path,im)
    quad([(x-rx*w/2,y-ry*w/2,z),(x+rx*w/2,y+ry*w/2,z),(x+rx*w/2,y+ry*w/2,z+h),(x-rx*w/2,y-ry*w/2,z+h)],[(0,.9999),(.9999,.9999),(.9999,0),(0,0)],t,light,fl)
def md3(f,skin,x,y,z,ang,light=1,fl=0,k=1.):
    d=open(A+'models/rsqas/'+f,'rb').read(); o=struct.unpack_from('<i',d,100)[0]; _,nf,_,nv,nt,ot,_,os_,ox,e=struct.unpack_from('<10i',d,o+68)
    T=np.frombuffer(d,'<i4',nt*3,o+ot).reshape(-1,3); uv=np.frombuffer(d,'<f4',nv*2,o+os_).reshape(-1,2); v=np.frombuffer(d,'<i2',nv*4,o+ox).reshape(-1,4)[:,:3]/64.*k
    a=math.radians(ang); X=x+v[:,0]*math.cos(a)-v[:,1]*math.sin(a); Y=y+v[:,0]*math.sin(a)+v[:,1]*math.cos(a); q=tid(A+'models/rsqas/'+skin)
    for t in T: tris.append((sum([[X[i],Y[i],z+v[i,2]/1.2] for i in t],[]),sum([list(uv[i]) for i in t],[]),q,fl,light))
def text(s,font,sc,x,y,z,face):
    a=math.radians(face); rx,ry=-math.sin(a),math.cos(a); st=(32 if font=='G' else 16)*sc
    for i,ch in enumerate(s):
        f=G+'RQC%s%03d.png'%(font,ord(ch))
        if ch==' ' or not os.path.exists(f): continue
        w,h=Image.open(f).size; u=(i+.5)*st-len(s)*st/2; flat(f,x+rx*u,y+ry*u,z-h*sc,w*sc,h*sc,face)
exec(open(sys.argv[2]).read())
W,H=1600,1000; out=sys.argv[1]; cam=eval(sys.argv[3])
with open('scene.bin','wb') as f:
    S=2; f.write(struct.pack('<ii7f',W*S,H*S,cam[0],cam[1],cam[2]*1.2,math.radians(cam[3]),math.radians(cam[4]),math.radians(cam[5]),cam[6])); f.write(struct.pack('<i',len(texs)))
    for t in texs: f.write(struct.pack('<ii',*t.size)); f.write(t.tobytes())
    f.write(struct.pack('<i',len(tris)))
    for p,uv,t,fl,l in tris:
        p=[q*1.2 if i%3==2 else q for i,q in enumerate(p)]
        f.write(struct.pack('<15f2if',*p,*uv,t,fl,l))
subprocess.run(['./rast','scene.bin','o.raw'],check=True)
Image.frombytes('RGB',(W*S,H*S),open('o.raw','rb').read()).resize((W,H),Image.BOX).save(out)
print(len(tris),'triangles',out)
