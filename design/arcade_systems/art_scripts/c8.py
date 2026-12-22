from world import *
import subprocess
sys.path.insert(0,'/tmp/beat')
L=[l.strip().split('|') for l in open('/tmp/o1.txt') if l.startswith('SONG100')][0]
bpm,first,loud,title=float(L[1]),int(L[2])/1000,[int(q) for q in L[5]],L[6]
bar=240/bpm;T0=first+bar*84;DUR=26;FPS=30
W,H=320,240;f_=W*.62;hz=H*.46;half,camh,top,seg=170,54,150,170
X,Y=np.meshgrid((np.arange(W)-W/2+.5)/f_,(np.arange(H)-hz+.5)/f_)
zs=half/np.maximum(np.abs(X),1e-4);zf=np.where(Y>0,camh/np.maximum(Y,1e-4),1e9);zc=np.where(Y<0,(top-camh)/np.maximum(-Y,1e-4),1e9);Z=np.minimum(np.minimum(zs,zf),zc)
side,fl,ce=Z==zs,Z==zf,Z==zc;WY=camh-Y*Z;WX=X*Z;T=tex_wall('tech');F=tex_floor('tech');fog=1/(1+Z/900);fg=1/(1+Z/1500);far=Z>2600
v=np.clip((top-WY)*128/top,0,127).astype(int);fx=WX.astype(int)%64
LOOK=[(['#FF2090','#B000FF'],['#00C0FF','#4040FF']),(['#00E0FF','#4060FF'],['#FF30B0','#8000FF']),(['#FF6020','#FF2070'],['#8020FF','#FF40C0']),(['#30FF90','#00C0FF'],['#6040FF','#00FFE0'])]
QUIET=(['#3030C0','#5020A0'],['#102060','#202080'])
def look(t):
    k=max(0,min(int((t-first)//bar),len(loud)-1));lv=loud[k];q=lv<5;return k,lv,q,(QUIET if q else LOOK[(k//4)%4])
def frame(i):
    t=T0+i/FPS;b=(t-first)/bar;s,lv,q,P=look(t);k=s
    while k>0 and look(first+(k-.5)*bar)[3] is P: k-=1      # when this look began
    fr=t-(first+k*bar);s0,l0,q0,P0=look(first+(k-.5)*bar);m=min(1,fr/.9) # 0.9 s to change colors, never a cut
    lev=(.55 if q else 1.12);lev0=(.55 if q0 else 1.12);lev=lev0+(lev-lev0)*m
    br=.5+.5*math.cos(2*math.pi*(b%1));st=lev*(1+.22*(br*2-1)*(.5 if q else 1));gh=(62 if q else 84)+(12 if q else 30)*br
    zz=Z+0;zt=(zz+i*1.3).astype(np.int64);o=np.zeros((H,W,3),np.float32);A=np.zeros((H,W),np.float32)
    tw=T[v,zt%128];tf=F[zt%64,fx];o[side]=tw[side];o[fl]=tf[fl];o[ce]=tf[ce]*.8;A[side]=tw.mean(2)[side]/110;A[~side]=tf.mean(2)[~side]/95
    o*=(.33*fog)[:,:,None];si=((zt//seg)%2)
    def pal(k,P): c=np.array([C(e) for e in P[k]],np.float32);return c[si]
    fc=pal(0,P0)*(1-m)+pal(0,P)*m;cc=pal(1,P0)*(1-m)+pal(1,P)*m
    edge=np.clip(1-(half-np.abs(WX))/gh,0,1)**1.4*.75
    g1=np.where(side,np.clip(1-WY/gh,0,1)**1.4,0)+np.where(fl,edge,0);g2=np.where(side,np.clip(1-(top-WY)/gh,0,1)**1.4,0)+np.where(ce,edge,0)
    if not q and q0:   # the song comes back: one wave rolls away down the hall
        wz=fr*700;wv=np.exp(-((Z-wz)/130)**2)*max(0,1-fr/3.2);g1=g1+wv*.7;g2=g2+wv*.5
    o+=(fc*(g1*fg)[:,:,None]+cc*(g2*fg)[:,:,None])*A[:,:,None]*1.35*st
    ln=side&((WY<2.4)|(WY>top-2.4));o[ln]=(np.where((WY<10)[:,:,None],fc,cc)*fg[:,:,None]*min(1.1,.55+.55*st))[ln];gl=np.zeros((H,W,3),np.float32);gl[ln]=o[ln]
    po=side&((zt%seg)<9);o[po]=o[po]*.35+(fc*fg[:,:,None])[po]*.55*st;gl[po]=(fc*fg[:,:,None])[po]*.35*st;o[far]=0;gl[far]=0
    c=Cv(W,H);c.a=np.clip(o,0,255).astype(np.uint8);c.gl=np.clip(gl,0,255).astype(np.uint8);c.proj=lambda x,z,y=0:(W/2+x*f_/z,hz+(camh-y)*f_/z,f_/z)
    bt=int(b*4);col='#%02x%02x%02x'%tuple(int(e) for e in fc[int(H*.8),5])
    for n,tr,x,z,y in(('caco','Cyan',60,560,48),('imp','Purple',-100,500,0),('imp','Red',112,400,0),('baron','FireBlu',-46,360,0),('demon','Yellow',34,300,0)):
        place(c,n,tr,x,z,y=y+(6*math.sin(2*math.pi*b/2) if n=='caco' else 0),col=col,fr='ABCD'[(bt//2)%4] if n!='caco' else None,rim=.3)
    c.rect(0,0,W,24,'#06040c',.75);c.text('SONG 100',6,4,'#ffb83c');c.text(title.upper()[:38] if len(title)<=38 else title.upper()[:38],6,14,'#ffffff')
    c.text('%d BPM'%round(bpm),W-6,4,'#40e8ff',al='r')
    for k in range(4): on=int(b*4)%4==k;c.rect(78+k*9,5,7,6,('#ffe040' if k==0 else '#ff50b0') if on else '#30284a',1,.4 if on else 0)
    c.rect(0,H-22,W,22,'#06040c',.75);n=len(loud);w=(W-12)/n
    for k,d in enumerate(loud):
        h=2+int(d*1.4);now=k==s;c.rect(6+k*w,H-5-h,max(1,int(w)-(w>3)),h,'#ffffff' if now else ('#5060d0' if d<5 else '#c03080'))
    c.text('QUIET PART' if q else 'FULL SONG',W-6,H-20,'#8090ff' if q else '#ff70c0',al='r') if False else None
    return c.out(None,3,.6)
if __name__=='__main__':
    if len(sys.argv)>1:
        fr=[frame(int(k*FPS)) for k in(0.5,6,14.5,18.2,19,24)];cv2.imwrite('crop.png',np.vstack([np.hstack(fr[:3]),np.hstack(fr[3:])])[:,:,::-1]);print(T0,[loud[look(T0+k)[0]] for k in(0,9,17,25)]);sys.exit()
    p=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','960x720','-r',str(FPS),'-i','-','-ss','%.3f'%T0,'-t',str(DUR),'-i','/home/claude/presidentkoopa/rsq_ubqseries/Controls/music/RSQTRAIN.mp3','-c:v','libx264','-crf','19','-preset','medium','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-af','afade=t=in:d=0.4,afade=t=out:st=%.1f:d=1.2'%(DUR-1.2),'-movflags','+faststart','-t',str(DUR),'out/31_lights_follow_the_song.mp4'],stdin=subprocess.PIPE)
    for i in range(DUR*FPS): p.stdin.write(frame(i).tobytes())
    p.stdin.close();print(p.wait())
