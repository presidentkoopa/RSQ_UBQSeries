import sys,OpenEXR,numpy as np,cv2
f=OpenEXR.File(sys.argv[1]); I=Z=None
for p in f.parts:
    for k,c in p.channels.items():
        if 'Combined' in k and c.pixels.ndim==3 or k=='RGBA' or k.endswith('.Combined.RGBA') : I=c.pixels[...,:3].astype(np.float32)
        if k.endswith(('.Z','Depth.V','Z.V','Depth.Z')): Z=c.pixels.astype(np.float32)
if I is None or Z is None: print([ (k,c.pixels.shape) for p in f.parts for k,c in p.channels.items()])
h,w=I.shape[:2]; I=np.nan_to_num(I); 
# haze: warm below, cool ahead, thick far down the barrel
yy=np.linspace(0,1,h)[:,None]; fog=1-np.exp(-np.clip(Z-3,0,60)/float(sys.argv[3]) ); hz=np.stack([.050+.085*yy,.055+.02*yy,.085-.05*yy],-1)*np.ones((h,w,1)); I=I*(1-fog[...,None]*.72)+hz*fog[...,None]
def blur(a,s):
    k=max(1,int(s/6)); q=cv2.resize(a,(max(8,w//k),max(8,h//k)),interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(q,(0,0),s/k),(w,h),interpolation=cv2.INTER_LINEAR)
B=np.minimum(np.maximum(I-.9,0),14); I=I+.20*blur(B,w*.0025)+.13*blur(B,w*.010)+.085*blur(B,w*.035)
I*=float(sys.argv[4]); a,b,c,d,e=2.51,.03,2.43,.59,.14; I=np.clip((I*(a*I+b))/(I*(c*I+d)+e),0,1); I=np.clip(I,0,1)**(1/2.2)
r=np.hypot(np.linspace(-1,1,w)[None],np.linspace(-1,1,h)[:,None]*.8); I*=(1-.34*np.clip(r-.45,0,1)**1.6)[...,None]
I+=np.random.default_rng(1).normal(0,.006,(h,w,1)); cv2.imwrite(sys.argv[2],(np.clip(I,0,1)[...,::-1]*255+.5).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,94])
