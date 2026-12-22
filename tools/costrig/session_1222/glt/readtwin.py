import cv2,sys,numpy as np,glob
F=open('/tmp/count_names').read().split(); fr=sorted(glob.glob(sys.argv[1]+'/*.ppm'))[-int(sys.argv[2]):]; A={}
for f in fr:
    im=cv2.imread(f).astype(int); h,w,_=im.shape; im=im[:h//2*2]; g=(im.max(2)==im.min(2))
    for y in range(0,h-1):
        for x in range(0,w-31,32):
            b=im[y,x:x+32,0]
            if abs(b[31]-100)<2 and g[y,x:x+32].all() and min(abs(b[29]-50),abs(b[29]-200))<2: A.setdefault(('floor/ceiling' if b[29]>100 else 'wall',(h-1-y)&1),[]).append(b)
for k in ('wall','floor/ceiling'):
    n=np.array(A.get((k,0),[])); o=np.array(A.get((k,1),[]))
    if not len(n): continue
    if n[:,30].mean()>o[:,30].mean(): n,o=o,n      # (which row is which depends on the picture's way up)
    print('%s: %d pixels; reads %.1f -> %.1f; the answer differs on %d pixels (%d in the last bits only)'%(k,len(n),o[:,30].mean(),n[:,30].mean(),((n[:,28]>200).sum()+(o[:,28]>200).sum()),(abs(n[:,28]-90)<3).sum()+(abs(o[:,28]-90)<3).sum()))
    a,b=o.mean(0),n.mean(0); print('   '+', '.join('%s %.1f>%.1f'%(F[i][3:],a[i],b[i]) for i in np.argsort(-a[:len(F)]) if a[i]>.3))
