import cv2,glob,numpy as np,sys,os
# rows: plain, with; columns: the burst + seconds given, by the time each frame was written
for n in sys.argv[2:]:
    R=[]
    for v in 'AB':
        f=sorted(glob.glob(f'/tmp/sh_s{v}_{n}/*.ppm')); 
        I=[cv2.imread(p)[150:560,60:640] for p in f]; ink=np.array([((x[...,2].astype(int)-2*np.maximum(x[...,1],x[...,0]).astype(int))>25).sum() for x in I]); t=np.array([os.path.getmtime(p) for p in f])
        d=np.diff(ink); d[:14]=0; b=int(np.argmax(d))+1; print(n,v,len(f),'burst at frame',b,'ink',ink[max(0,b-3):b+14].tolist())
        R.append(np.hstack([I[int(np.argmin(abs(t-(t[b]+float(s)))))] for s in sys.argv[1].split(',')]))
    cv2.imwrite(f'/tmp/cmp_{n}.png',cv2.resize(np.vstack(R),None,fx=.75,fy=.75,interpolation=cv2.INTER_AREA))
