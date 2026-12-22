#!/usr/bin/env python3
"""modelshot.py: a picture of any MD3 at any angle, lit, at a pixel size of your choice. Not a game tool.
gun(setdir, class, sprite, frame, ...) reads the set's MODELDEF through design/readme_art/md3shot.py."""
import os,sys,glob,ctypes,subprocess,tempfile
import numpy as np, cv2
from PIL import Image
R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))+'/'
sys.path.insert(0,R+'design/readme_art'); import md3shot as M
so=os.path.join(tempfile.gettempdir(),'modelshot.so'); src=R+'tools/arcade/modelshot.c'
if not os.path.exists(so) or os.path.getmtime(so)<os.path.getmtime(src): subprocess.check_call(['gcc','-O3','-march=native','-ffast-math','-fno-finite-math-only','-shared','-fPIC',src,'-o',so,'-lm'])
C=ctypes.CDLL(so)
def rot(yaw,pitch,roll):
    y,p,r=np.radians([yaw,pitch,roll]); cy,sy,cp,sp,cr,sr=np.cos(y),np.sin(y),np.cos(p),np.sin(p),np.cos(r),np.sin(r)
    Y=np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]]); P=np.array([[1,0,0],[0,cp,-sp],[0,sp,cp]]); Z=np.array([[cr,-sr,0],[sr,cr,0],[0,0,1]]); return Z@P@Y
def parts(setdir,cls,spr,frm,hide=()):
    root=R+'weaponsets/'+setdir; out=[]
    for b in M.modeldef_blocks(sorted(glob.glob(root+'/MODELDEF.*'))):
        if b['cls']!=cls or (spr,frm) not in b['frames']: continue
        for idx,fno in b['frames'][(spr,frm)]:
            if idx not in b['model']: continue
            d=os.path.join(root,b['path'])
            for si,s in enumerate(M.read_md3(os.path.join(d,b['model'][idx]))):
                sk=b['surf'].get((idx,si)) or b['skin'].get(idx)
                if not sk or 'rsr_clear' in sk.lower() or s['name'] in hide: continue
                out.append((s['name'],s['xyz'][min(fno,len(s['xyz'])-1)]*np.array(b['scale']),s['tri'],s['st'],os.path.join(d,sk)))
        break
    return out
def md3(path,skin,frame=0):
    return [(s['name'],s['xyz'][frame],s['tri'],s['st'],skin) for s in M.read_md3(path)]
def shot(ps,width=None,height=None,yaw=0,pitch=0,roll=0,ss=4,key=(-.45,-.75,.55),keyc=(1.25,1.15,1.0),rim=(.7,-.2,-.35),rimc=(.5,.7,1.2),amb=(.34,.34,.42),spec=.5,gain=1.0,levels=0):
    """ps: parts. MD3 x forward (screen right), z up, y depth. Returns an RGBA picture cropped to the model."""
    Q=rot(yaw,pitch,roll); tri=[];ti=[];tex=[]
    for nm,V,T,st,sk in ps:
        P=np.stack([V[:,0],-V[:,2],V[:,1]],1)@Q.T
        fn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); key_=np.round(V,2); _,inv=np.unique(key_,axis=0,return_inverse=True); inv=inv.reshape(-1)
        N=np.zeros((inv.max()+1,3)); 
        for k in range(3): np.add.at(N,inv[T[:,k]],fn)
        N=N[inv]; L=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; N/=L; F=fn/(np.linalg.norm(fn,axis=1,keepdims=True)+1e-12)
        X=np.zeros((len(T),3,8),np.float32); X[:,:,:3]=P[T]
        n=N[T]; bad=(n*F[:,None]).sum(2)<.6; n=np.where(bad[...,None],F[:,None],n); X[:,:,3:6]=n; X[:,:,6:]=st[T]; tri.append(X); ti+= [len(tex)]*len(T); tex.append(np.array(Image.open(sk).convert('RGBA')))
    X=np.concatenate(tri); lo,hi=X[...,:2].min((0,1)),X[...,:2].max((0,1)); sz=hi-lo
    k=(width/sz[0] if width else height/sz[1])*ss; m=2*ss; W=int(np.ceil(sz[0]*k))+2*m; H=int(np.ceil(sz[1]*k))+2*m; W+=(-W)%ss; H+=(-H)%ss
    X[...,:2]=(X[...,:2]-lo)*k+m; X=np.ascontiguousarray(X.reshape(-1),np.float32); ti=np.array(ti,np.int32)
    f=lambda v,u=False:(np.array(v,np.float32)/(np.linalg.norm(v) if u else 1)).astype(np.float32)
    tx=(ctypes.c_void_p*len(tex))(*[t.ctypes.data for t in tex]); tw=np.array([t.shape[1] for t in tex],np.int32); th=np.array([t.shape[0] for t in tex],np.int32)
    o=np.zeros((H,W,4),np.float32); zb=np.zeros((H,W),np.float32); p=lambda a:a.ctypes.data_as(ctypes.c_void_p)
    C.draw(p(X),p(ti),len(ti),tx,p(tw),p(th),W,H,p(f(key,1)),p(f(keyc)),p(f(rim,1)),p(f(rimc)),p(f(amb)),ctypes.c_float(spec),p(o),p(zb))
    o[...,:3]=np.clip(o[...,:3]*gain,0,255)*(o[...,3:]/255); o=cv2.resize(o,(W//ss,H//ss),interpolation=cv2.INTER_AREA); a=o[...,3:]
    rgb=np.where(a>0,o[...,:3]*255/np.maximum(a,1),0); im=np.dstack([np.clip(rgb,0,255),np.where(a[...,0]>110,255,0)]).astype(np.uint8)
    if levels: im[...,:3]=((im[...,:3].astype(np.float32)*levels/255).round()*255/levels).clip(0,255)
    ys,xs=np.nonzero(im[...,3]); return im[ys.min():ys.max()+1,xs.min():xs.max()+1]
