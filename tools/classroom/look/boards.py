# every instruction board (RQB..), fact board (RQKR..), and a turn round every room, from the middle and from where you come in
import os,sys,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from view import *
wad,ctl,out=sys.argv[1:4]; w=World(wad,ctl); v=Viewer(w)
rooms=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','rooms.json')))
V,S,C=w.V,w.G['sidedef'],w.G['sector']; shots=[]
for l in w.G['linedef']:
    sd=S[l['sidefront']]; t=sd.get('texturemiddle','')
    if not re.match(r'RQB\d\d00|RQKR|RQKEND',t): continue
    a,b=V[l['v1']],V[l['v2']]
    if math.dist(a,b)<20: continue
    c=C[sd['sector']]; mx,my=(a[0]+b[0])/2,(a[1]+b[1])/2; nx,ny=(b[1]-a[1]),-(b[0]-a[0]); L=math.hypot(nx,ny); nx/=L; ny/=L
    d=250 if L<300 else 420; ex,ey=mx+nx*d,my+ny*d
    shots.append((t,v.shot((ex,ey,w.floor(ex,ey)+54),(mx,my,(c['heightfloor']+c['heightceiling'])/2))))
def sheet(shots,f,cols=5,W=384,H=216):
    s=Image.new('RGB',(W*cols,(H+16)*((len(shots)+cols-1)//cols))); dr=ImageDraw.Draw(s)
    for i,(k,im) in enumerate(shots):
        x,y=(i%cols)*W,(i//cols)*(H+16); s.paste(im.resize((W,H),Image.LANCZOS),(x,y+16)); dr.text((x+4,y+2),k,fill=(255,255,0))
    s.save(f)
sheet(shots,out+'/boards.png')
turn=[]
for k,(y0,ll,zb,ox) in rooms.items():
    x=ox+(176 if k=='21' else 0); y=y0+ll*.45
    for a,nm in ((90,'N'),(180,'W'),(0,'E'),(270,'S')):
        ex,ey=x-math.cos(math.radians(a))*120,y-math.sin(math.radians(a))*100
        turn.append(('%s %s'%(k,nm),v.shot((ex,ey,w.floor(ex,ey)+54),(ex+math.cos(math.radians(a)),ey+math.sin(math.radians(a)),w.floor(ex,ey)+54.25),100)))
sheet(turn[:64],out+'/turn1.png',8,240,135); sheet(turn[64:],out+'/turn2.png',8,240,135)
