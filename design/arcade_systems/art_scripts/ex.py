from guns import *
from c2 import rays,halftone,vgrad
from PIL import Image
import wall as WL,sys,os
AM='#ffb83c';W,H=400,300
GOLD=['#ffffff','#ffe860','#ff9820','#ff4828'];TEAL=['#ffffff','#a0ffe0','#30e0c0','#2080e0'];PINK=['#ffffff','#ffc0e8','#ff50a8','#a030ff'];LIME=['#ffffff','#e0ff90','#60e040','#108848']
def ease(t): t=min(1,max(0,t));return t*t*(3-2*t)
def frame(title,cap,cols=GOLD,bg='#07050d'):
    c=Cv(W,H,bg);return c
def dress(c,title,cap,cols=GOLD):
    c.rect(0,0,W,30,'#000000');c.gl[0:30]=0;c.rect(0,30,W,1,cols[2],1,.6);k=2 if len(title)*24-3>W-14 else 3
    pix(c,title,W//2,(4 if k==3 else 8),k,cols,'#201038',2,2,.35)
    c.rect(0,H-17,W,17,'#000000');c.gl[H-17:]=0;c.rect(0,H-18,W,1,cols[2],1,.6);c.text(cap,W//2,H-12,'#ffffff',al='c',glow=.15);return c
def gif(fr,p,ms=70,k=2,bloom=.55,colors=200,hold=8):
    fr=fr[-hold:]+fr[:-hold] if hold else fr   # the first frame is what a page shows before it plays
    ims=[Image.fromarray(f.out(None,k,bloom) if isinstance(f,Cv) else f) for f in fr]
    import subprocess
    q_=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%ims[0].size,'-r','12','-i','-','-c:v','libx264rgb','-qp','0','-preset','ultrafast','/tmp/ca/raw/'+os.path.basename(p)[:2]+'.mkv'],stdin=subprocess.PIPE)
    for m in (ims[hold:]+ims[:hold] if hold else ims): q_.stdin.write(np.asarray(m).tobytes())
    q_.stdin.close();q_.wait()
    # one palette for the whole loop: smaller file, no color shimmer
    s=Image.new('RGB',(ims[0].width//2*4,ims[0].height//2*3))
    pick=[ims[int(i*len(ims)/12)] for i in range(12)]
    for i,m in enumerate(pick): s.paste(m.resize((ims[0].width//2,ims[0].height//2),Image.NEAREST),((i%4)*(ims[0].width//2),(i//4)*(ims[0].height//2)))
    pal=s.quantize(colors,method=Image.MEDIANCUT);q=[m.quantize(palette=pal,dither=0) for m in ims]
    q[0].save(p,save_all=True,append_images=q[1:],duration=ms if isinstance(ms,int) else ms,loop=0,optimize=False)
    n=len(ims);t=[ims[int(i*(n-1)/5)].resize((400,300),Image.LANCZOS) for i in range(6)];o=Image.new('RGB',(1200,600))
    for i,m in enumerate(t): o.paste(m,((i%3)*400,(i//3)*300))
    o.save('/tmp/ca/sheet_'+os.path.basename(p)[:2]+'.png');print(p,n,'frames',round(os.path.getsize(p)/1e6,2),'MB')
