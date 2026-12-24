import numpy as np,cv2,sys
def raster(items,az,el,S=420,mid=None,span=None):
    """items: [(tri points (n,3,3), colour (n,3) 0..1)] ; seen along the way az, el"""
    a,e=np.radians(az),np.radians(el); f=np.array([np.cos(a)*np.cos(e),np.sin(a)*np.cos(e),-np.sin(e)]); r=np.array([np.sin(a),-np.cos(a),0]); u=np.cross(r,f)
    T=np.concatenate([i[0] for i in items]); C=np.concatenate([i[1] for i in items]); P=T.reshape(-1,3)
    lo=np.array([(P@r).min(),(P@u).min()]);hi=np.array([(P@r).max(),(P@u).max()]); m=(lo+hi)/2 if mid is None else np.array([mid@r,mid@u]); s=S*.94/((hi-lo).max() if span is None else span)
    X=((P@r)-m[0])*s+S/2; Y=S/2-((P@u)-m[1])*s; Z=P@f; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    L=.35+.65*np.abs(n@(-f*.75+u*.5+r*-.3)/ .95).clip(0,1); im=np.full((S,S,3),30,np.uint8); zb=np.full((S,S),1e9)
    q=np.stack([X,Y,Z],1).reshape(-1,3,3)
    for i in range(len(q)):
        t=q[i]; x0,x1=int(max(t[:,0].min(),0)),int(min(t[:,0].max()+1,S-1)); y0,y1=int(max(t[:,1].min(),0)),int(min(t[:,1].max()+1,S-1))
        if x1<x0 or y1<y0: continue
        d=(t[1,1]-t[2,1])*(t[0,0]-t[2,0])+(t[2,0]-t[1,0])*(t[0,1]-t[2,1])
        if abs(d)<1e-9: continue
        xs,ys=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); w0=((t[1,1]-t[2,1])*(xs-t[2,0])+(t[2,0]-t[1,0])*(ys-t[2,1]))/d; w1=((t[2,1]-t[0,1])*(xs-t[2,0])+(t[0,0]-t[2,0])*(ys-t[2,1]))/d; w2=1-w0-w1
        k=(w0>=-.01)&(w1>=-.01)&(w2>=-.01); z=w0*t[0,2]+w1*t[1,2]+w2*t[2,2]; k&=z<zb[y0:y1+1,x0:x1+1]
        if k.any(): zb[y0:y1+1,x0:x1+1][k]=z[k]; im[y0:y1+1,x0:x1+1][k]=(C[i][::-1]*L[i]*255).clip(0,255)
    return im
