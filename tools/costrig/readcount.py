import cv2,sys,numpy as np,glob
F=open('/tmp/count_names').read().split(); fr=sorted(glob.glob(sys.argv[1]+'/*.ppm'))[-int(sys.argv[2]) if len(sys.argv)>2 else -1:]
A={}
for f in fr:
    im=cv2.imread(f).astype(int); h,w,_=im.shape; g=(im[...,0]==im[...,1])&(im[...,1]==im[...,2])
    col=np.arange(w)&31; c31=im[:,col==31,0]; 
    # keep blocks of 32 whose known column reads 100 and whose kind column says wall or floor
    for y in range(0,h):
        for x in range(0,w-31,32):
            b=im[y,x:x+32]; 
            if b[31,0] in(99,100,101) and g[y,x:x+32].all() and b[29,0] in(49,50,51,199,200,201): A.setdefault('floor/ceiling' if b[29,0]>100 else 'wall',[]).append(b[:,0])
for k,v in A.items():
    v=np.array(v); print('%s: %d samples, reads a pixel %.1f'%(k,len(v),v[:,30].mean())); m=v.mean(0)
    print('   '+', '.join('%s %.1f'%(F[i],m[i]) for i in np.argsort(-m[:len(F)]) if m[i]>.05))
