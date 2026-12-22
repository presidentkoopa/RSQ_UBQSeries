import glob,os,shutil,subprocess
import numpy as np
from PIL import Image
f=sorted(glob.glob('/home/claude/work/agent_cont/frames/c4/*.png'))
m=[np.asarray(Image.open(p).convert('RGB').resize((56,56))).astype(int) for p in f]
b=next((i for i,a in enumerate(m) if i>20 and (a.min(axis=2)>235).mean()>.8),len(f))
# the count's figures: strong pure red high on the right, there without a break up to GAME OVER
red=[((a[4:12,42:54,0]>150)&(a[4:12,42:54,1]<70)).sum()>4 for a in m[:b]]
last=max(i for i,r in enumerate(red) if r); a=last
while a>0 and any(red[max(0,a-12):a]): a-=1
d='/home/claude/work/film'; shutil.rmtree(d,ignore_errors=True); os.makedirs(d)
fr=f[max(0,a-2):b-1]
for j,p in enumerate(fr): shutil.copy(p,d+'/%04d.png'%j)
fps=len(fr)/14.0; print(a,last,b,len(fr),fps)
subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate',str(fps),'-i',d+'/%04d.png','-r','30','-c:v','libx264','-pix_fmt','yuv420p','-crf','17','/home/claude/out/v2/Continue - ring of fire.mp4'],check=True)
