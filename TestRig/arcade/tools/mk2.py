import glob,numpy as np,subprocess,cv2
f=sorted(glob.glob('/home/claude/work/agent_cont/frames/h3/*.png')); N=len(f)
im=[cv2.resize(cv2.imread(p),(80,80),interpolation=cv2.INTER_AREA).astype(float) for p in f]
ref=im[-1]; d=np.array([abs(a-ref).mean() for a in im]); a=N-1
while a>0 and d[a-1]<12: a-=1
a+=6; reg=np.array([x[28:50,34:46].mean() for x in im[a:]]); t=np.arange(len(reg)); reg=reg-np.polyval(np.polyfit(t,reg,1),t)
P=np.arange(30,140); pw=[abs((reg*np.exp(-2j*np.pi*t/p)).sum()) for p in P]; per=P[int(np.argmax(pw))]
print(N,a,'frames in the room',N-a,'period',per); fps=per/3.0
subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate',str(fps),'-start_number',str(a),'-i','/home/claude/work/agent_cont/frames/h3/%03d.png','-r','30','-c:v','libx264','-crf','16','-pix_fmt','yuv420p','/home/claude/out/v2/Third neon hall.mp4'],check=True); print('fps',fps,'secs',(N-a)/fps)
cv2.imwrite('strip.jpg',np.hstack([cv2.resize(cv2.imread(f[a+int(k*(N-a-1)/4)]),(380,380)) for k in range(5)]))
