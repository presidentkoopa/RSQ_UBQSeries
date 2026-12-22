import cv2,sys,glob,numpy as np
T=0;N=0
for f in sorted(glob.glob(sys.argv[1]+'/*.ppm')):
    im=cv2.imread(f).astype(int); b,g,r=im[...,0],im[...,1],im[...,2]
    m=((abs(b-102)<2)|(abs(b-204)<2)); d=m&(r>250); T+=m.sum(); N+=d.sum()
    if d.any():
        y,x=np.nonzero(d); print(f, 'compared',m.sum(),'differ',d.sum(),'walls',(b[d]>150).sum(),'size max %.3f mean %.4f'%(g[d].max()/1020,g[d].mean()/1020),'x',x.min(),x.max(),'y',y.min(),y.max()); cv2.imwrite('/tmp/diff_last.png',im.astype(np.uint8))
print('ALL PIXELS: %d compared, %d differ'%(T,N))
