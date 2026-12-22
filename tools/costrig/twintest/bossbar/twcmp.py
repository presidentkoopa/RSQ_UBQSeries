import cv2,glob,sys,numpy as np
F=sorted(glob.glob('/home/claude/rig/dump_%s/*'%sys.argv[1]))[-60:]
I=[cv2.imread(f) for f in F]; D=[round(float(cv2.absdiff(a,b).mean()),3) for a,b in zip(I,I[1:])]; print(len(F),D)
