import cv2,numpy as np,glob,sys
def seq(d,lo=150,hi=750):
    I=[cv2.imread(f) for f in sorted(glob.glob(f'/tmp/sh_{d}/*.ppm'))]; ref=I[5][360:480,150:750].astype(int)
    s=next(i for i in range(6,len(I)) if (abs(I[i][360:480,150:750].astype(int)-ref).max(2)>40).sum()>800); return I[s+1:]
if __name__=='__main__':
  for v in sys.argv[1:]:
    S=seq(v); A=np.stack([x[400:470] for x in S]).astype(int)
    g,r=A[...,1],A[...,2]; ink=np.clip(r-2*g-20,0,None); print(v,len(S),'blood ink a frame %.0f'%(ink.reshape(len(A),-1).sum(1).mean()), 'px %.0f'%((ink>0).reshape(len(A),-1).sum(1).mean()))
