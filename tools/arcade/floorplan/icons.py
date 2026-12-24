import sys,os,json,glob
import numpy as np
T='/home/claude/presidentkoopa/rsq_ubqseries/tools/arcade/'
sys.path[:0]=[T,T+'roomview']; os.chdir(T+'roomview')
import modelshot as ms, machines as mc
from PIL import Image
import tempfile
A=mc.A+'models/rsqas/'
L=dict(couch='Couch2 couch',table='Well well',chair='Chair chair',lava='Lava lava',arc='Arc arc',monstera='Monstera monstera',snake='Snake snake',cactus='Cactus cactus',side='Side side',game='Arcade arcade',juke='Jukebox jukebox',booth='Booth booth',bar='Bar bar',stool='Stool stool',register='Register register',pool='Pool pool',poollamp='PoolLamp poollamp',cues='CueRack poolrack',vendor='Vendor gadgetmachine',kiosk='GunKiosk gunkiosk',poker='Poker poker',crane='Crane crane',hockey='Hockey hockey',bench='Bench bench',cab='Cab cab',fan='Fan fan',ret=' bowlreturn',pendant=' road/pendant')
out={}
for k,v in L.items():
    c,f=v.split(' ') if not v.startswith(' ') else ('',v[1:]); c='RSQAS_Prop'+c; sc=1
    if c in mc.BL: f,sk,sc=mc.BL[c]
    else:
        f+='.md3'; sk=next((f[:-4]+e for e in('.jpg','.png') if os.path.exists(A+f[:-4]+e)),None)
        if not os.path.exists(A+f): print('missing',k,f); continue
    im=mc.skin(sk); p='/tmp/sk_%s.png'%k; im.save(p)
    P=[(n,V*sc*np.array([1,-1,1]),t[:,::-1].copy(),s,q) for n,V,t,s,q in ms.md3(A+f,p)]
    al=np.concatenate([q[1] for q in P]); al=al*np.array([1,-1,1]); lo,hi=al.min(0),al.max(0); w,d,h=hi-lo
    top=ms.shot(P,width=int(max(24,min(520,w*4))),pitch=-90,key=(-.4,.5,-.8),amb=(.75,.75,.8),gain=1.35,spec=.2)
    fr=ms.shot(P,height=170 if h*1.2>w*.7 else None,width=None if h*1.2>w*.7 else 230,yaw=dict(poker=-30,crane=240,cues=-30,bar=60,register=60,stool=60,fan=240,pendant=0,ret=30).get(k,150),pitch=-22,amb=(.6,.6,.68),gain=1.25,spec=.25)
    for n,i in(('top',top),('fr',fr)):
        i=i if isinstance(i,Image.Image) else Image.fromarray(i); i.save('/home/claude/plan/img/%s_%s.webp'%(k,n),quality=82)
    out[k]=[round(float(x),1) for x in(lo[0],lo[1],hi[0],hi[1],h)]
json.dump(out,open('/home/claude/plan/icons.json','w'))
print(out)
s=Image.new('RGB',(1960,1300),'#4a4058')
for n,k in enumerate(out):
    for j,t in enumerate(('top','fr')):
        i=Image.open('/home/claude/plan/img/%s_%s.webp'%(k,t)).convert('RGBA'); i.thumbnail((135,150)); s.paste(i,(n%7*280+j*140,n//7*300+10),i)
s.save('/home/claude/plan/sheet.jpg')
