import cv2,glob,sys,numpy as np
t=sys.argv[1]; F=sorted(glob.glob('/home/claude/rig/dump_%s/*'%t)); I=[cv2.imread(f) for f in F]; R=(slice(440,580),slice(220,580)); L=I[-1]
D=[float(cv2.absdiff(L,x)[R].mean()) for x in I]; k=len(I)-1
while k and D[k-1]<3: k-=1
S=[x[R] for x in I[k:]]; n=len(S); A,B=S[3:n//2-3],S[n//2+3:]
ma,mb=np.median(A,0),np.median(B,0); d=np.abs(ma-mb).max(2); print(t,'still frames',n,'steady picture old/new: mean %.3f, pixels apart by more than 8: %d'%(np.abs(ma-mb).mean(),(d>8).sum()), 'spread %s'%[list(map(int,p)) for p in np.argwhere(d>8)[:6]])
s=np.vstack([ma,mb,np.clip(np.abs(ma-mb)*8,0,255)]).astype('uint8'); cv2.imwrite('/tmp/mk/%s.png'%t,cv2.resize(s,None,fx=2,fy=2,interpolation=cv2.INTER_NEAREST))
