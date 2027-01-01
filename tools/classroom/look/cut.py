# how much of every board can be seen from standing places all over its room: the board alone against the board with everything in front (the two light beams left out: they are see-through)
import os,sys,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from view import *
def run(wad,ctl):
    w=World(wad,ctl); w.bat['*MODEL']=[(a,b) for a,b in w.bat['*MODEL'] if a[:,2].max()-a[:,2].min()<175 or len(a)>200]
    v=Viewer(w,(640,360)); rooms=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','rooms.json'))); V,S,C=w.V,w.G['sidedef'],w.G['sector']; res={}
    for l in w.G['linedef']:
        sd=S[l['sidefront']]; t=sd.get('texturemiddle','')
        if not re.match(r'RQB\d\d00|RQKR|RQCTRL01',t): continue
        a,b=V[l['v1']],V[l['v2']]; L=math.dist(a,b)
        if L<20: continue
        c=C[sd['sector']]; z0,z1=c['heightfloor'],c['heightceiling']; mx,my=(a[0]+b[0])/2,(a[1]+b[1])/2; nx,ny=(b[1]-a[1])/L,-(b[0]-a[0])/L
        k='lobby'
        for q,(y0,ll,zb,ox) in rooms.items():
            if abs(mx-ox)<700 and y0-5<=my<=y0+ll+20: k=q
        worst=[]
        for d in (150,230,310):
            for s in (-90,0,90):
                ex,ey=mx+nx*d-ny*s,my+ny*d+nx*s; fz=w.floor(ex,ey)
                # a mask: the recess's own quad, drawn in one colour, with and without the rest in depth
                e=(ex,ey,fz+54)
                v.shot(e,(mx,my,(z0+z1)/2)); 
                pr=v.c.program(vertex_shader='#version 330\nuniform mat4 m;in vec3 p;void main(){gl_Position=m*vec4(p,1);}',fragment_shader='#version 330\nout vec4 o;void main(){o=vec4(1,0,1,1);}') if not hasattr(v,'q') else v.q
                v.q=pr; off=0.2; A,B=(a[0]+nx*off,a[1]+ny*off),(b[0]+nx*off,b[1]+ny*off)
                vb=v.c.buffer(np.array([(*A,z0),(*B,z0),(*B,z1),(*A,z0),(*B,z1),(*A,z1)],'f4').tobytes()); va=v.c.vertex_array(pr,[(vb,'3f','p')]); pr['m'].write(v.p['m'].read())
                qs=v.c.query(samples=True)
                with qs: va.render()
                seen=qs.samples; v.f.clear(depth=1.0)
                with qs: va.render()
                worst.append((100*seen/max(qs.samples,1),d,s))
        res[(k,t[:6],round(mx),round(my))]=(min(worst),sum(q[0] for q in worst)/9)
    return res
for f in sys.argv[1:]:
    wad,ctl=f.split(','); print(f)
    for k,(m,av) in run(wad,ctl).items():
        if m[0]<97: print('  room %s %s: from %d off and %d aside only %d%% is seen (on average %d%%)'%(k[0],k[1],m[1],m[2],m[0],av))
