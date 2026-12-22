# cutrig.py: cuts one sprite into parts and bends each part. Knows nothing about any one monster: see cyberdemon.py for
# the cuts, the pins and the moves of one. The bending is arap.py, from facebookresearch/AnimatedDrawings (MIT, LICENSE.AnimatedDrawings).
# How to do the next monster: .claude/skills/sprite-cutup/SKILL.md
import sys, os, math, numpy as np, cv2
from scipy.spatial import Delaunay
from scipy.ndimage import distance_transform_edt, label
import scipy.sparse as sp
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); REPO=os.path.abspath(HERE+'/../../..')+'/'
sys.path.insert(0,HERE)
from arap import ARAP
TIERS=REPO+'MonsterRecolour/rsrecolour/'
COLORS=['red','yellow','green','blue','purple','cyan','white','black','brown','gray','abyss','fireblu']
PADX,PADT,PADB=46,34,8                     # room round the sprite for raised arms, in sprite pixels
def rgba(p): return np.array(Image.open(p).convert('RGBA'))
def load(color,name): return rgba(TIERS+color+'/'+name+'.png')
def rot(p,o,deg):
    a=math.radians(deg);x,y=p[0]-o[0],p[1]-o[1]; return (o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a))
def add(p,d): return (p[0]+d[0],p[1]+d[1])
def sm(a,b,x): t=min(1,max(0,(x-a)/(b-a))); return t*t*(3-2*t)
def blend(a,b,t): return {k:a.get(k,0)*(1-t)+b.get(k,0)*t for k in set(a)|set(b)}
def keys(u,K):
    "a pose at time u from a list of (time, pose), eased between them"
    if u<=K[0][0]: return dict(K[0][1])
    for (a,A),(b,B) in zip(K,K[1:]):
        if u<b: return blend(A,B,sm(a,b,u))
    return dict(K[-1][1])
def close_holes(mask,src,size=14):
    "small see-through spots inside a part take the nearest drawn pixel, so a stretched part shows no gap"
    H,W=mask.shape; lb,_=label(~mask); sz=np.bincount(lb.ravel()); hole=(lb>0)&(sz[lb]<size)
    iy,ix=distance_transform_edt(~mask,return_distances=False,return_indices=True); src=src.copy(); src[hole]=(iy*W+ix)[hole]; return mask|hole,src
class Part:
    """mask: which sprite pixels belong to it. pins: name -> (x, y) in sprite pixels, the points that get moved.
    src: for each pixel of the part, the sprite pixel it shows (only different where something hidden had to be made up)."""
    def __init__(s,name,mask,pins,step=3.4,src=None):
        s.name=name; s.mask=mask; H,W=s.H,s.W=mask.shape; s.src=(np.arange(W*H) if src is None else src.ravel()); m=mask.astype(np.uint8); pts=[]
        for j,y in enumerate(np.arange(-.5,H+step,step)):
            for x in np.arange(-.5+(step/2 if j%2 else 0),W+step,step):
                a,b=int(max(0,y-step)),int(max(0,x-step))
                if m[a:int(y+step)+1,b:int(x+step)+1].any(): pts.append((x,y))
        P=np.array(pts,np.float32); keep=[]; big=cv2.copyMakeBorder(m,4,4,4,4,cv2.BORDER_CONSTANT)
        for t in Delaunay(P).simplices:
            q=np.zeros_like(big); cv2.fillConvexPoly(q,np.round(P[t]+3.5).astype(np.int32),1)
            if max(np.linalg.norm(P[t[i]]-P[t[i-1]]) for i in range(3))<step*1.8 and (q&big).any(): keep.append(t)
        T=np.array(keep); n=len(P)
        g=sp.coo_matrix((np.ones(3*len(T)),(T.ravel(),np.roll(T,1,1).ravel())),(n,n)); lab=sp.csgraph.connected_components(g,False)[1]
        T=T[lab[T[:,0]]==np.bincount(lab[T[:,0]]).argmax()]; u=np.unique(T); mp=-np.ones(n,int); mp[u]=np.arange(len(u))
        s.P=P[u]; s.T=mp[T].astype(np.int32); s.pins=dict(pins)
        s.arap=ARAP(np.array(list(s.pins.values()),np.float32)/100.,[t for t in s.T],s.P/100.,w=1000)
    def bend(s,pins): return np.asarray(s.arap.solve(np.array([pins[k] for k in s.pins],np.float32)/100.))*100.
    def draw(s,pins,S):
        "bend it, then say for every output pixel which sprite pixel lands there (-1: none). S: output pixels to a sprite pixel"
        V=s.bend(pins); W,H=s.W,s.H; OW,OH=(W+2*PADX)*S,(H+PADT+PADB)*S; idx=np.full((OH,OW),-1,np.int32); D=np.round((V+[PADX,PADT])*S*16).astype(np.int32)
        for i,t in enumerate(s.T): cv2.fillConvexPoly(idx,D[t],i,lineType=8,shift=4)
        ys,xs=np.nonzero(idx>=0); ti=idx[ys,xs]
        a=V[s.T[:,0]]; A=np.stack([V[s.T[:,1]]-a,V[s.T[:,2]]-a],-1); A[np.abs(np.linalg.det(A))<1e-4]=np.eye(2)
        a0=s.P[s.T[:,0]]; X=np.stack([s.P[s.T[:,1]]-a0,s.P[s.T[:,2]]-a0],-1)@np.linalg.inv(A)
        p=np.stack([(xs+.5)/S-PADX,(ys+.5)/S-PADT],-1)-a[ti]; q=np.einsum('nij,nj->ni',X[ti],p)+a0[ti]
        sx=np.floor(q[:,0]).astype(int); sy=np.floor(q[:,1]).astype(int); ok=(sx>=0)&(sy>=0)&(sx<W)&(sy<H)
        ys,xs,sx,sy=ys[ok],xs[ok],sx[ok],sy[ok]; ok=s.mask[sy,sx]
        out=np.full((OH,OW),-1,np.int32); out[ys[ok],xs[ok]]=s.src[sy[ok]*W+sx[ok]]; return out
def paint(m,sprite):
    "the picture, from a map of sprite pixels and any color of that sprite"
    return np.concatenate([sprite.reshape(-1,4),np.zeros((1,4),np.uint8)])[m]
def grid(color,name,out,s=12):
    "the sprite, big, with a line every ten pixels: for finding cuts and pins"
    from PIL import ImageDraw
    im=Image.fromarray(load(color,name)); b=Image.new('RGBA',im.size,(40,90,60,255)); b.alpha_composite(im); b=b.resize((im.width*s,im.height*s),0); d=ImageDraw.Draw(b)
    for x in range(0,im.width,10): d.line([(x*s,0),(x*s,b.height)],fill=(255,255,0,255)); d.text((x*s+2,1),str(x),fill='white')
    for y in range(0,im.height,10): d.line([(0,y*s),(b.width,y*s)],fill=(255,255,0,255)); d.text((2,y*s+1),str(y),fill='white')
    b.convert('RGB').save(out)
if __name__=='__main__': grid(*sys.argv[1:4])      # python3 cutrig.py red CYBRA1 out.png
