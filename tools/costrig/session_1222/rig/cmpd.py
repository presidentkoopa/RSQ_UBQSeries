import numpy as np,os,sys
def rd(p):
    b=open(p,'rb').read(); s=b.split(b'\n',3); w,h=map(int,s[1].split()); return np.frombuffer(b[-w*h*3:],np.uint8).reshape(h,w,3).astype(int)
A,B=sys.argv[1:3]; n=0
for f in sorted(os.listdir(A))[-28:]:
    if not os.path.exists(f'{B}/{f}'): print(f,'missing'); continue
    a=rd(f'{A}/{f}'); b=rd(f'{B}/{f}'); d=abs(a-b).max(2); ys,xs=np.nonzero(d)
    print(f,'differ',len(ys),'max',d.max(),(xs.min(),ys.min(),xs.max(),ys.max()) if len(ys) else '')
