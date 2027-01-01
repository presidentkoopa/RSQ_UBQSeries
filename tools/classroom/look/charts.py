import os,sys,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from view import *
wad,ctl,out=sys.argv[1:4]; w=World(wad,ctl); v=Viewer(w)
rooms=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','rooms.json'))); names={}
V,S,C=w.V,w.G['sidedef'],w.G['sector']; shots=[]
for l in w.G['linedef']:
    sd=S[l['sidefront']]
    if sd.get('texturemiddle')!='RQCTRL01': continue
    a,b=V[l['v1']],V[l['v2']]
    if math.dist(a,b)<20: continue
    c=C[sd['sector']]; mx,my=(a[0]+b[0])/2,(a[1]+b[1])/2; nx,ny=(b[1]-a[1]),-(b[0]-a[0]); L=math.hypot(nx,ny); nx/=L; ny/=L
    d=230; ex,ey=mx+nx*d,my+ny*d; k='lobby'
    for q,(y0,ll,zb,ox) in rooms.items():
        if abs(mx-ox)<700 and y0-5<=my<=y0+ll+20: k=q
    fz=w.floor(ex,ey); im=v.shot((ex,ey,fz+54),(mx,my,(c['heightfloor']+c['heightceiling'])/2))
    shots.append((k,im))
W,H=480,270; cols=4; sheet=Image.new('RGB',(W*cols,(H+18)*((len(shots)+cols-1)//cols)))
dr=ImageDraw.Draw(sheet)
for i,(k,im) in enumerate(shots):
    x,y=(i%cols)*W,(i//cols)*(H+18); sheet.paste(im.resize((W,H),Image.LANCZOS),(x,y+18)); dr.text((x+4,y+3),'room '+k,fill=(255,255,0)); im.save('%s/chart_%s_%d.png'%(out,k,i))
sheet.save(out+'/charts.png'); print(len(shots))
