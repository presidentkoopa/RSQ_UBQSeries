import bpy, sys, math, struct, os, random, numpy as np
from mathutils import Vector, Matrix
R='/home/claude/presidentkoopa/rsq_ubqseries/'; M=R+'ArcadeSystems/models/rsqas/'; H=R+'ArcadeSystems/graphics/rsqas/hall/'; X='/home/claude/plan/tex/'; K=.03
PLAN,CAM,OUT=sys.argv[-3:]; TOP=CAM=='top'
random.seed(5)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; C=sc.collection
mats={}
def mat(key,col=(.5,.5,.5),img=None,rough=.6,metal=0,emit=None,es=1,glow=None,alpha=False,scale=None,spec=.5,glass=False,tint=None):
    if key in mats: return mats[key]
    m=bpy.data.materials.new(str(key)); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Specular IOR Level'].default_value=spec
    if img:
        i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(img,check_existing=True); i.extension='REPEAT'
        if '_f.png' in img or '_b' in img and 'RQ' not in img and 'imp' in img: i.interpolation='Closest'
        if scale:
            g=t.nodes.new('ShaderNodeNewGeometry'); mp=t.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1/(scale[0]*K),1/(scale[1]*K),1); t.links.new(g.outputs['Position'],mp.inputs['Vector']); t.links.new(mp.outputs[0],i.inputs['Vector'])
        src=i.outputs['Color']
        if tint: x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs['Factor'].default_value=1; t.links.new(src,x.inputs['A']); x.inputs['B'].default_value=(*tint,1); src=x.outputs['Result']
        t.links.new(src,b.inputs['Base Color'])
        if alpha: t.links.new(i.outputs['Alpha'],b.inputs['Alpha'])
        if emit=='self': t.links.new(src,b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=es
    if glow:
        i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(glow,check_existing=True); t.links.new(i.outputs['Color'],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=es
    if emit and emit!='self': b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=es
    if glass: b.inputs['Transmission Weight'].default_value=1; b.inputs['IOR'].default_value=1.45
    mats[key]=m; return m
def obj(name,v,f,m,uv=None,smooth=False):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,p)) for p in v],[],[tuple(int(k) for k in q if k>=0) for q in f]); me.materials.append(m)
    if uv is not None:
        l=me.uv_layers.new(); 
        for lp in me.loops: l.data[lp.index].uv=uv[lp.vertex_index]
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    me.update(); o=bpy.data.objects.new(name,me); C.objects.link(o); return o
def put(o,x,y,z=0,a=0,s=1): o.matrix_world=Matrix.Scale(K,4)@Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(a),4,'Z')@Matrix.Scale(s,4); return o
def md3(fn,fr=0,path=M):
    b=open(path+fn,'rb').read(); ns=struct.unpack('<i',b[84:88])[0]; so=struct.unpack('<i',b[100:104])[0]; out=[]
    for _ in range(ns):
        nf,_sh,nv,nt,ot,_os,ouv,ov,oe=struct.unpack('<9i',b[so+72:so+108]); t=np.frombuffer(b,'<i4',nt*3,so+ot).reshape(-1,3); u=np.frombuffer(b,'<f4',nv*2,so+ouv).reshape(-1,2); v=np.frombuffer(b,'<i2',nv*4,so+ov+fr*nv*8).reshape(-1,4)[:,:3]/64.
        out.append((v,t,np.c_[u[:,0],1-u[:,1]])); so+=oe
    return out
def model(fn,skin,x,y,z=0,a=0,glow=None,es=3,s=1,fr=0,rough=.55,path=M,**k):
    if fn=='lava.md3' and not k.pop('plain',0): m_=mat('wax',col=(1,.1,.4),emit=(1,.10,.45),es=5); v,t,u=md3('lavawax.md3',0)[0]; put(obj('wax',v,t,m_,smooth=True),x,y,z,a); v,t,u=md3('lavaglass.md3',0)[0]; put(obj('lg',v,t,mat('lglass',col=(.35,.15,.5),rough=.05,glass=True) if not TOP else m_,smooth=True),x,y,z,a)
    g=X+'e_'+glow.split('_glow')[0]+'.png' if glow else None; es=es*(1.0 if not TOP else .6); m=mat(skin+str(k.get('tint','')),img=path+skin,rough=rough,glow=g,es=es,**k)
    for n,(v,t,u) in enumerate(md3(fn,fr,path)): put(obj(fn,v,t,m,u,True),x,y,z,a,s)
def box(x0,y0,z0,x1,y1,z1,m,bev=0,a=None):
    v=[(x,y,z) for z in (z0,z1) for x,y in ((x0,y0),(x1,y0),(x1,y1),(x0,y1))]; o=put(obj('b',v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m),0,0)
    if bev: q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=3
    return o
def lathe(p,m,x,y,z=0,n=48,s=1,rot=None):
    v=[(r*math.cos(2*math.pi*k/n),r*math.sin(2*math.pi*k/n),h) for r,h in p for k in range(n)]; f=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(len(p)-1) for k in range(n)]
    o=put(obj('l',v,f,m,smooth=True),x,y,z,0,s)
    if rot: o.matrix_world=o.matrix_world@rot
    return o
def card(img,x,y,z,w,h,face,es=1,alpha=True,m=None,tilt=0):
    m=m or mat(img,img=img,alpha=alpha,emit='self',es=es,rough=.9,spec=0); o=put(obj('c',[(-w/2,0,0),(w/2,0,0),(w/2,0,h),(-w/2,0,h)],[(0,1,2,3)],m,[(0,0),(1,0),(1,1),(0,1)]),x,y,z,face+90)      # face: the way it looks
    if tilt: o.matrix_world=o.matrix_world@Matrix.Rotation(math.radians(tilt),4,'X')
    return o
def lamp(x,y,z,c,e,r=3,spot=None,look=None):
    d=bpy.data.lights.new('l','SPOT' if spot else 'POINT'); d.color=c; d.energy=e; d.shadow_soft_size=r*K; o=bpy.data.objects.new('l',d); C.objects.link(o); o.location=(x*K,y*K,z*K)
    if spot: d.spot_size=math.radians(spot); d.spot_blend=.7
    if look: o.rotation_euler=(Vector(look)*K-o.location).to_track_quat('-Z','Y').to_euler()
neon=lambda c,e=9: mat(('neon',c,e),col=(0,0,0),emit=c,es=e if not TOP else 3)
VIO,GRN,RED,CYA,PNK,AMB=(.38,.22,1),(.05,1,.25),(1,.12,.04),(.05,.85,1),(1,.08,.5),(1,.55,.16)
carpet=mat('carpet',img=H+'RQCARPET.png',scale=(128,128),rough=.95,spec=.1,tint=(.45,.45,.45) if TOP else None); tile=mat('tile',img=H+'RQHWF00.png',scale=(128,64),rough=.25,emit='self',es=.5); black=mat('black',col=(.006,.006,.009),rough=.95,spec=.05)
walnut=mat('walnut',img=X+'walnut.png',scale=(40,40),rough=.35); steel=mat('steel',col=(.35,.35,.38),metal=1,rough=.35); rubber=mat('rub',col=(.02,.02,.022),rough=.7); wallm=mat('wallm',img=H+'RQHWL.png',rough=.45,emit='self',es=.35); top=mat('walltop',col=(.02,.02,.03),emit=(.10,.09,.2),es=.5)
def floor(x0,y0,x1,y1,m,z=0): return put(obj('f',[(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],[(0,1,2,3)],m,[(0,0),((x1-x0)/64,0),((x1-x0)/64,(y1-y0)/64),(0,(y1-y0)/64)]),0,0)
def wall(x0,y0,x1,y1,h=192,t=8,col=None):         # a wall along x or y, with its lip of light
    if TOP:
        a=(min(x0,x1)-(t/2 if x0==x1 else 0),min(y0,y1)-(t/2 if y0==y1 else 0),max(x0,x1)+(t/2 if x0==x1 else 0),max(y0,y1)+(t/2 if y0==y1 else 0)); box(a[0],a[1],0,a[2],a[3],50,mat('wt',col=(0,0,0),emit=col or (.42,.38,.75),es=.9)); return
    l=math.hypot(x1-x0,y1-y0); v=[(x0,y0,0),(x1,y1,0),(x1,y1,98),(x0,y0,98)]; put(obj('w',v,[(0,1,2,3)],wallm,[(0,0),(l/96,0),(l/96,1),(0,1)]),0,0); put(obj('w',[(x0,y0,98),(x1,y1,98),(x1,y1,460),(x0,y0,460)],[(0,1,2,3)],black),0,0)
def open_wall(horiz,c,a,b,gaps,**k):
    q=a
    for g0,g1 in sorted(gaps)+[(b,b)]:
        if g0>q: wall(*( (q,c,g0,c) if horiz else (c,q,c,g0)),**k)
        if g1>g0 and not TOP:                                       # over the way through
            put(obj('w',[(g0,c,112),(g1,c,112),(g1,c,460),(g0,c,460)] if horiz else [(c,g0,112),(c,g1,112),(c,g1,460),(c,g0,460)],[(0,1,2,3)],black),0,0)
        q=g1
def round_corner(x,y,sx,sy,r):                                    # the corner at x,y; the room lies toward sx,sy
    cx,cy=x+sx*r,y+sy*r; n=14; P=[(cx-sx*r*math.cos(math.pi/2*k/n),cy-sy*r*math.sin(math.pi/2*k/n)) for k in range(n+1)]
    if TOP:
        put(obj('rc',[(x-sx*9,y-sy*9,56)]+[(p[0],p[1],56) for p in P]+[(x+sx*r,y-sy*9,56),(x-sx*9,y-sy*9,56),(x-sx*9,y+sy*r,56)],[(0,k+1,k+2) for k in range(n)]+[(0,n+1,n+2),(0,n+4,1)],mat('out',col=(0,0,0),emit=(.0033,.003,.0052),es=1)),0,0)
        for a,c in zip(P,P[1:]):
            l=math.hypot(c[0]-a[0],c[1]-a[1]); u=((c[1]-a[1])/l*4,-(c[0]-a[0])/l*4); put(obj('ra',[(a[0]-u[0],a[1]-u[1],57),(c[0]-u[0],c[1]-u[1],57),(c[0]+u[0],c[1]+u[1],57),(a[0]+u[0],a[1]+u[1],57)],[(0,1,2,3)],mat('wt',col=(0,0,0),emit=(.42,.38,.75),es=.9)),0,0)
    else:
        for k,(a,c) in enumerate(zip(P,P[1:])):
            f=lambda k:k*r*1.571/n/96
            put(obj('ra',[(*a,0),(*c,0),(*c,98),(*a,98)],[(0,1,2,3)],wallm,[(f(k),0),(f(k+1),0),(f(k+1),1),(f(k),1)]),0,0); put(obj('ra',[(*a,98),(*c,98),(*c,460),(*a,460)],[(0,1,2,3)],black),0,0)
# ------------------------------------------------------------------ the new things
def sticker(img,x,y,z,w,h,face,tilt=0): card(X+img,x,y,z,w,h,face,es=.25,tilt=tilt)
def poker(x,y,face):                                              # faces -y at face=-90
    a=face+90; T=Matrix.Scale(K,4)@Matrix.Translation((x,y,0))@Matrix.Rotation(math.radians(a),4,'Z'); body=mat('cab',img=X+'cab.png',rough=.5); beige=mat('beige',img=X+'beige.png',rough=.45)
    def ex(pr,w,m,bev=.5):                                         # a side profile (y,z), w wide
        n=len(pr); v=[(-w/2,p,q) for p,q in pr]+[(w/2,p,q) for p,q in pr]; f=[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(k,(k+1)%n,(k+1)%n+n,k+n) for k in range(n)]; uv=[(q/60,p/30+.5) for p,q in pr]*2; o=obj('p',v,f,m,uv); o.matrix_world=T; q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=3; return o
    def fc(img,w,h,p,q,tilt,es,al=False,dx=0,rot=0): o=card(img,0,0,0,w,h,-90,es=es,alpha=al); o.matrix_world=T@Matrix.Translation((dx,p,q))@Matrix.Rotation(math.radians(tilt),4,'X')@Matrix.Rotation(math.radians(rot),4,'Y'); return o
    ex([(-9,0),(11,0),(11,60),(-6,60),(-7.4,47),(-4.6,45.4),(-7.6,31),(-13,28.2),(-13,25),(-9,23)],25,body)
    ex([(-9.2,1),(-8.6,1),(-8.6,22),(-9.2,22)],19,beige,.2)            # the belly door
    fc(X+'top.png',22,10.6,-7.5,48,-6,2.2); fc(X+'screen.png',19.5,13.2,-7.55,31.9,-11.7,2.6)
    for k in range(6): lt=mat(('btn',k%5==4),col=(.8,.7,.3) if k<5 else (.7,.05,.05),emit=(1,.72,.2) if k<5 else (1,.06,.03),es=.9); o=obj('b',*_box(-1.4,-.9,0,1.4,.9,.8),lt); o.matrix_world=T@Matrix.Translation((-9+k*3.6,-10.6,29.6))@Matrix.Rotation(math.radians(-28),4,'X')*1.0 if 0 else T@Matrix.Translation((-9+k*3.6,-10.6,29.3))@Matrix.Rotation(math.radians(27),4,'X')
    for q in ((6.5,-9.6,17,3.2,5,steel),(-5,-9.6,8,9,4,rubber)): o=obj('b',*_box(-q[3]/2,-.4,0,q[3]/2,.4,q[4]),q[5]); o.matrix_world=T@Matrix.Translation(q[:3])
    fc(X+'amuse.png',9.6,6,-9.35,14.6,0,.3,True,-3.6,4)
def _box(x0,y0,z0,x1,y1,z1): return [(x,y,z) for z in (z0,z1) for x,y in ((x0,y0),(x1,y0),(x1,y1),(x0,y1))],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
def npz(n,m,T):
    d=np.load('/home/claude/plan/parts/%s.npz'%n); o=obj(n,d['v'],d['f'],m,smooth=True); o.matrix_world=T; return o
def fan(x,y,z,face,size=44,lit=True):                              # Forge2's own: saturn1 town_fan, fan_blades, fan_hub
    T=Matrix.Scale(K,4)@Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(face+90),4,'Z')@Matrix.Scale(size/3.86,4); g=mat('fan',col=(.10,.085,.07),metal=.8,rough=.55); npz('town_fan',g,T); npz('fan_blades',mat('fanb',col=(.16,.13,.10),metal=.8,rough=.5),T@Matrix.Rotation(.3,4,'Y')); npz('fan_hub',g,T)
    if lit: o=obj('fl',[(-1.7,.7,-1.7),(1.7,.7,-1.7),(1.7,.7,1.7),(-1.7,.7,1.7)],[(0,1,2,3)],mat('fanl',col=(0,0,0),emit=(.55,.62,1),es=14)); o.matrix_world=T
ash=0
def ashtray(x,y,z,smoke=True,big=1.0,n=3,seed=None,face=None):
    global ash; ash+=1; r=random.Random(seed or ash)
    lathe([(0,.35),(2.1,.35),(2.6,1.1),(3.0,1.25),(3.3,1.1),(3.35,.3),(3.1,0),(0,0)],mat('ashglass',col=(.30,.12,.04),rough=.12,spec=.8),x,y,z,s=big)
    lathe([(0,.72),(1.5,.6),(2.15,.4)],mat('ashes',col=(.16,.155,.15),rough=1),x,y,z,n=24,s=big)
    P=R+'Avatar/models/rsqtr/'
    for k in range(n):                                              # his Avatar's own cigarette
        a=r.uniform(0,360) if k else (face or 20); v,t,u=md3('rtcig.md3',0,P)[0]; mn,mx=v.min(0),v.max(0); ax=int(np.argmax(mx-mn)); L=(mx-mn)[ax]; v=(v-(mn+mx)/2)/L
        if ax!=0: v=v[:,[ax,(ax+1)%3,(ax+2)%3]]
        ln=2.9 if k==0 else r.uniform(1.5,2.0); o=obj('cig',v,t,mat('rtcig.jpg',img=P+'rtcig.jpg',rough=.8),u,True); q=(2.3 if k==0 else r.uniform(.3,1.3)); b=math.radians(a)
        o.matrix_world=Matrix.Scale(K,4)@Matrix.Translation((x+math.cos(b)*q*big,y+math.sin(b)*q*big,z+(1.35 if k==0 else .9)*big))@Matrix.Rotation(b,4,'Z')@Matrix.Rotation(math.radians(-13 if k==0 else r.uniform(-20,30)),4,'Y')@Matrix.Diagonal((ln*big,ln*big*1.0,ln*big*1.0,1))
        if k==0:
            tip=(x+math.cos(b)*(q-ln/2)*big,y+math.sin(b)*(q-ln/2)*big,z+1.02*big); lathe([(0,-.13),(.11,-.07),(.13,0),(.11,.07),(0,.13)],mat('coal',col=(0,0,0),emit=(1,.22,.02),es=16),*tip,n=12,s=big)
            if smoke and not TOP: SM.append(tip)
SM=[]
def bowling(xs,foul,pins,returns):
    wood=mat('lane',img=X+'lane.png',rough=.12,spec=.6); L=pins-foul+40; pinm=mat('pin',col=(.85,.83,.76),rough=.2); band=mat('band',col=(.6,.02,.02),rough=.3)
    for n,x in enumerate(xs):
        put(obj('lane',[(x-18,foul,1.5),(x+18,foul,1.5),(x+18,pins+34,1.5),(x-18,pins+34,1.5)],[(0,1,2,3)],wood,[(0,0),(1,0),(1,1),(0,1)]),0,0)
        for s in (-1,1): box(x+s*18-(8 if s<0 else 0),foul,-1,x+s*18+(0 if s<0 else 8),pins+34,.0,rubber); box(x+s*26-.5,foul,0,x+s*26+.5,pins+34,3,walnut); box(x+s*18.4-.25,foul+4,1.3,x+s*18.4+.25,pins-12,1.75,neon((VIO,CYA,PNK,AMB)[n],3))
        for r in range(4):
            for k in range(r+1):
                if n==1 and (r,k) in ((0,0),(1,0),(2,1),(1,1),(3,2)): continue
                px,py=x+(k-r/2)*10,pins+r*8.7; lathe([(0,0),(1.0,0),(1.5,2),(2.0,5),(1.75,7.5),(.95,10),(.8,11),(1.05,12.6),(.8,14),(0,14.6)],pinm,px,py,1.5,n=20); lathe([(.88,10.3),(.84,10.9)],band,px,py,1.5,n=20,s=1)
        lamp(x,pins-26,40,(1,.93,.82),42,5,spot=100,look=(x,pins+12,4))
    x0,x1=xs[0]-26,xs[-1]+26; box(x0,pins-8,34,x1,pins+44,120,black); box(x0,pins-9.2,33.4,x1,pins-8,34.6,neon(PNK,6)); box(x0,pins+44,0,x1,pins+46,40,black)
    if not TOP:
        for n,x in enumerate(xs):                                       # its score, hung up in the dark: only pins
            box(x-15,foul+150,74,x+15,foul+153,92,rubber,.02); card(PINPIC[n%2],x,foul+149.6,75.5,27,15,-90,es=2.2,alpha=False)
    for rx in returns:
        box(rx-8,foul-64,0,rx+8,foul-6,16,walnut,.03); box(rx-6,foul-62,16,rx+6,foul-10,16.6,rubber)
        for k,c in enumerate(((.02,.02,.05),(.5,.02,.05),(.02,.15,.4),(.35,.05,.4),(.02,.3,.1))): lathe([(3.6*math.sin(q*math.pi/14),-3.6*math.cos(q*math.pi/14)) for q in range(15)],mat(('ball',k),col=c,rough=.06,spec=.8),rx+(-2.6 if k%2 else 2.6)*.6,foul-55+k*8,20.2,n=28)
def skee(x,y,ooo=False,busy=None,hue=PNK):                          # faces south: the player stands south of it
    side=mat(('sk',hue),img=X+'walnut.png',scale=(30,30),rough=.3); wood=mat('lane2',img=X+'lane.png',rough=.18); deck=mat('deck',col=(.05,.045,.07),rough=.6)
    for s in (-1,1): box(x+s*15-1.2,y,0,x+s*15+1.2,y+118,22 if s else 0,side,.02); box(x+s*15-.4,y+2,22,x+s*15+.4,y+84,22.7,neon(hue,1 if ooo else 7))
    put(obj('r',[(x-13.8,y+4,12),(x+13.8,y+4,12),(x+13.8,y+76,15),(x-13.8,y+76,15),(x+13.8,y+84,22),(x-13.8,y+84,22)],[(0,1,2,3),(3,2,4,5)],wood,[(0,0),(1,0),(1,.25),(0,.25),(1,.29),(0,.29)]),0,0); box(x-13.8,y,0,x+13.8,y+4,14,side)
    T=Matrix.Scale(K,4)@Matrix.Translation((x,y+90,19))@Matrix.Rotation(math.radians(42),4,'X'); o=obj('d',[(-13.8,0,0),(13.8,0,0),(13.8,42,0),(-13.8,42,0)],[(0,1,2,3)],deck); o.matrix_world=T
    for r,py,c in ((12.5,17,AMB),(9,19,PNK),(6,21,CYA),(3,23,GRN),(2.6,33,RED)):
        v=[];f=[];n=40
        for k in range(n):
            a=2*math.pi*k/n
            for q in ((r,0),(r,2.4),(r-.6,2.4),(r-.6,0)): v.append((q[0]*math.cos(a),py+q[0]*math.sin(a),q[1]))
        for k in range(n):
            for j in range(3): f.append((k*4+j,k*4+j+1,((k+1)%n)*4+j+1,((k+1)%n)*4+j))
        o=obj('ring',v,f,neon(c,.25 if ooo else 5)); o.matrix_world=T
    box(x-15.5,y+118,0,x+15.5,y+122,84,side); box(x-15.5,y+92,62,x+15.5,y+120,84,side,.03); box(x-13,y+91.4,65,x+13,y+92,81,mat(('sg',ooo,hue),col=(0,0,0),emit=hue,es=.05 if ooo else 1.8))
    for k in range(4): lathe([(1.5*math.sin(q*math.pi/10),-1.5*math.cos(q*math.pi/10)) for q in range(11)],mat('skb',col=(.45,.25,.12),rough=.3),x-6+k*3.3,y+2,14+1.5,n=20)
    if ooo: sticker('ooo.png',x+1,y+90.6,66,17,10.5,-90)
    else: lamp(x,y+78,50,hue,10,4)
def guest(img,x,y,h,cam,es=.10): card(X+img,x,y,0,h*.0+h*ASP[img],h,math.degrees(math.atan2(cam[1]-y,cam[0]-x)),es=es)
ASP={}
for f in os.listdir(X):
    if any(f.startswith(k) for k in ('imp','sarge','man','baron','cg','rev')): i=bpy.data.images.load(X+f); ASP[f]=i.size[0]/i.size[1]
from PIL import Image as PI, ImageDraw as PD
PINPIC=[]
for n in range(2):
    im=PI.new('RGB',(270,150),(6,8,26)); d=PD.Draw(im)
    for r in range(4):
        for k in range(r+1): dn=n and (r,k) in ((0,0),(1,0),(2,1),(1,1),(3,2)); q=(135+(k-r/2)*44,122-r*30); d.ellipse((q[0]-12,q[1]-12,q[0]+12,q[1]+12),fill=(60,40,90) if dn else (255,210,120))
    im.save(X+'pinpic%d.png'%n); PINPIC.append(X+'pinpic%d.png'%n)
# ------------------------------------------------------------------ the rooms
def break_room():
    floor(-448,-256,448,256,tile); floor(-296,-112,296,236,carpet,.3); floor(-96,-256,96,-110,carpet,.35); floor(312,54,452,136,carpet,.35); floor(-192,-32,192,232,mat('haz',col=(.5,.2,.02),emit=(1,.4,.05),es=.25),.5); floor(-184,-24,184,224,black,.7)
    for s,c in ((-1,GRN),(1,RED)):
        for q in range(1,6): floor(s*92-78,-10+q*36-.5,s*92+78,-10+q*36+.5,neon(c,2),1); floor(s*92-78+q*26-.5,20,s*92-78+q*26+.5,200,neon(c,2),1)
    open_wall(True,256,-448,448,[(-400,-208),(208,400)]); open_wall(True,-256,-448,448,[(-96,96)]); wall(-448,-256,-448,256); open_wall(False,448,-256,256,[(40,150)])
    for x0,x1,y0,y1,c in ((-400,-208,256,1088,GRN),(208,400,256,1088,RED),(-96,96,-1088,-256,VIO)):
        for k in range(9):
            q=max(0,1-k/6.5)**1.25; ya=y0+96*k if y0>0 else y1-96*(k+1)
            floor(x0,ya,x1,ya+96,mat(('hall',c,k),col=(.01,.01,.012),emit=c,es=.10*q)); 
            for x in (x0,x1): wall(x,ya,x,ya+96,col=tuple(v*q*1.2+.01 for v in c))
            if q>0: floor(x0,ya+(2 if y0>0 else 92),x1,ya+(4 if y0>0 else 94),neon(tuple(v*q for v in c),4),.6)
    if TOP:
        for k in range(8): floor(-96,268+96*k,96,268+96*k+60,mat(('rb',k),col=(0,0,0),emit=[(1,.1,.1),(1,.5,.1),(1,1,.1),(.1,1,.2),(.1,.8,1),(.2,.2,1),(.7,.1,1),(1,.1,.6)][k],es=.16*max(0,1-k/7)),.2)
    model('hockey.md3','hockey.jpg',-380,-125,glow='hockey_glow.jpg'); model('crane.md3','crane.jpg',-424,150,glow='crane_glow.jpg')
    model('couch.md3','couch.jpg',-222,-240,glow='couch_glow.png'); model('well.md3','well.jpg',-222,-200,glow='well_glow.png'); model('chair.md3','chair.jpg',-282,-196,0,-94,glow='chair_glow.png'); model('lava.md3','lava.jpg',-268,-246,glow='lava_glow.png'); model('arc.md3','arc.jpg',-176,-250,glow='arc_glow.png'); model('monstera.md3','monstera.jpg',-424,-238); model('snake.md3','snake.jpg',-60,-246)
    lathe([(0,30),(8,30),(9,34),(9,84),(0,86)],mat('bag',col=(.3,.03,.03),rough=.5),244,-150)
    for f,x,y in (('prop_bench.md3',330,-240),('prop_vend.md3',188,-242),('prop_cab.md3',-152,-242)): model(f,'props.png',x,y)
def bar_room(east=False,arcade=(1084,160),juke=(1118,110)):
    x1=1136; floor(452,36,x1,248,carpet,.2)
    open_wall(False,452,36,248,[(40,150)]); 
    if TOP: box(452,150,0,488,248,50,top)
    else: put(obj('w',[(452,150,0),(488,150,0),(488,150,98),(452,150,98)],[(0,1,2,3)],wallm,[(0,0),(.4,0),(.4,1),(0,1)]),0,0); put(obj('w',[(452,150,98),(488,150,98),(488,150,460),(452,150,460)],[(0,1,2,3)],black),0,0); put(obj('w',[(488,150,0),(488,248,0),(488,248,460),(488,150,460)],[(0,1,2,3)],black),0,0)
    model('bar.md3','bar.jpg',620,170,0,90,glow='bar_glow.jpg',es=2.2)
    for x in (525,561,597,633,669,705): model('stool.md3','stool.jpg',x,140,0,90,glow='stool_glow.png')
    model('register.md3','register.jpg',510,172,31,90,glow='register_glow.png')
    for i,x in enumerate(range(536,729,16)): model('glass%d.md3'%i,'glass%d.png'%i,x,164,31.2,random.randrange(360),rough=.1,emit='self',es=.35)
    for x in (830,910,990): model('booth.md3','booth.jpg',x,72,0,180,glow='booth_glow.png'); model('side.md3','side.jpg',x,48,glow='side_glow.png')
    model('pool.md3','pool.jpg',880,152,glow='pool_glow.png',rough=.5); model('poollamp.md3','poolkit.jpg',880,152,glow='poolkit_glow.png') if not TOP else None; model('poolrack.md3','poolkit.jpg',880,246)
    for i in range(16): model('poolball.md3','poolball%d.png'%i,880+random.uniform(-28,28),152+random.uniform(-13,13),23,random.randrange(360),rough=.1)
    model('poolcue.md3','poolkit.jpg',868,150,24.5,28)
    ax,ay=arcade; model('arcade.md3','arcade.jpg',ax,ay,glow='arcade_glow.png'); model('chair.md3','chair.jpg',ax-34,ay,0,-90,glow='chair_glow.png'); model('chair.md3','chair.jpg',ax+34,ay,0,90,glow='chair_glow.png')
    model('jukebox.md3','jukebox.jpg',juke[0],juke[1],0,90,glow='jukebox_glow.jpg',es=2)
    lamp(880,152,64,(1,.78,.5),60,8,spot=110,look=(880,152,0)); lamp(1000,60,60,PNK,14); lamp(620,215,70,AMB,30)
    if not TOP: floor(460,20,1124,36,black,16)
def arena():
    if not TOP: return
    c=(792,20)
    for r,col,z in ((620,(.012,.010,.02),-60),(500,(.03,.022,.045),-59),(400,(.05,.04,.08),-58),(336,(.02,.02,.05),-50),(316,(.05,.05,.12),-49),(236,(.02,.02,.05),-48),(156,(.05,.05,.12),-47),(74,(.02,.02,.05),-46)):
        sides=(0,1,2,3,4) if r<=336 else (1,2,3); P=[(c[0]+r*math.cos(math.radians(180+45*i)),c[1]+(0 if i in (0,4) else r*math.sin(math.radians(180+45*i)))) for i in sides]; put(obj('ar',[(*p,z) for p in P]+[(*c,z)],[tuple(range(len(P)+1))],mat(('ar',r),col=(0,0,0),emit=col,es=2.4)),0,0)
        if r<=336:
            for i in range(4):
                a,b=P[i],P[i+1]; n=((b[1]-a[1]),-(b[0]-a[0])); l=math.hypot(*n); n=(n[0]/l*1.5,n[1]/l*1.5); put(obj('al',[(a[0],a[1],z+1),(b[0],b[1],z+1),(b[0]+n[0],b[1]+n[1],z+1),(a[0]+n[0],a[1]+n[1],z+1)],[(0,1,2,3)],neon(RED if i<2 else (.05,.3,1),2)),0,0)
    box(460,26,0,1124,30,20,mat('win',col=(0,0,0),emit=(.3,.75,1),es=.8))
eye=dict(corner=((553,60,51),(505,158,33.5),29),lanes=((930,318,56),(985,760,6),30),skee=((1350,276,52),(1296,440,39),21),ash=((561,142,39),(545.5,161,34.4),34),road=((1384,214,52),(1545,240,56),27)).get(CAM.split('_')[0])
def road():                                                      # the window in the lounge's east wall
    if TOP: wall(1560,36,1560,140); wall(1560,360,1560,430); box(1557,140,0,1563,360,50,mat('win2',col=(0,0,0),emit=(.3,.75,1),es=1.6)); return
    n=CAM.split('_')[1] if '_' in CAM else 'dusk'; a,b,z0,z1=140,360,20,118
    for y0,y1,q0,q1,m in ((36,a,0,98,wallm),(b,430,0,98,wallm),(a,b,0,z0,wallm),(36,a,98,460,black),(b,430,98,460,black),(a,b,z1,460,black)): put(obj('w',[(1560,y1,q0),(1560,y0,q0),(1560,y0,q1),(1560,y1,q1)],[(0,1,2,3)],m,[(0,q0/98),((y1-y0)/96,q0/98),((y1-y0)/96,q1/98),(0,q1/98)]),0,0)
    fr=mat('frame',col=(.05,.045,.04),metal=.8,rough=.4)
    for y in (a,a+73,a+147,b): box(1557,y-2,z0,1565,y+2,z1,fr,.03)
    for z in (z0,z1): box(1555,a-3,z-2.5,1566,b+3,z+2.5,fr,.03)
    card(X+'road_%s.png'%n,1900,250,-150,1000,458,180,es=dict(dawn=1.5,day=2.6,dusk=1.5,night=1.5)[n],alpha=False)
    c,e=dict(dawn=((1,.66,.56),1500),day=((1,.96,.86),5200),dusk=((1,.36,.26),2100),night=((.35,.35,1),420))[n]; d=bpy.data.lights.new('s','AREA'); d.shape='RECTANGLE'; d.size=30*K; d.size_y=60*K; d.color=c; d.energy=e; d.spread=math.radians(40); o=bpy.data.objects.new('s',d); C.objects.link(o); h=dict(dawn=100,day=330,dusk=120,night=190)[n]; o.location=(1760*K,(210 if n=='dawn' else 330)*K,h*K); o.rotation_euler=(Vector((1470,235,10))*K-o.location).to_track_quat('-Z','Y').to_euler()
    if n=='night': lamp(1600,190,60,(1,.05,.5),60,4); lamp(1600,320,80,(.05,.8,1),60,4)
def draw():
    break_room(); arena()
    if PLAN=='A':
        bar_room(); open_wall(True,248,488,1136,[(985,1060)]); wall(1136,36,1136,248)
        poker(471,138,-90)
        x0,x1,y0,y1=640,1112,264,1092; floor(x0,y0,x1,470,carpet,.2); floor(x0,470,846,540,carpet,.2); floor(985,248,1060,264,carpet,.2); floor(985,255,1060,257,neon(VIO,4),.6)
        open_wall(True,264,x0,x1,[(985,1060)]); wall(x0,264,x0,540); wall(x0,540,846,540); wall(846,540,846,y1,col=(.12,.1,.25)); wall(x1,264,x1,y1); wall(846,y1,x1,y1,col=(.05,.04,.1))
        floor(846,470,x1,y1,black,.1); floor(846,470,x1,486,mat('apr',img=X+'walnut.png',scale=(60,60),rough=.2),.5); box(848,482,.5,x1-2,484,1.7,neon(RED,3)); bowling((884,936,1020,1072),484,1030,(978,))
        for q in ((640,264,1,1,70),(640,540,1,-1,70),(1112,264,-1,1,46)): round_corner(*q)
        model('well.md3','well.jpg',738,400,glow='well_glow.png'); model('couch.md3','couch.jpg',738,340,0,0,glow='couch_glow.png'); model('couch.md3','couch.jpg',738,462,0,180,glow='couch_glow.png'); model('couch.md3','couch.jpg',674,400,0,-90,glow='couch_glow.png'); model('chair.md3','chair.jpg',800,372,0,75,glow='chair_glow.png'); model('chair.md3','chair.jpg',800,430,0,105,glow='chair_glow.png')
        model('arc.md3','arc.jpg',690,496,0,205,glow='arc_glow.png'); model('lava.md3','lava.jpg',800,506,glow='lava_glow.png'); model('monstera.md3','monstera.jpg',690,306); model('snake.md3','snake.jpg',1092,284); model('lava.md3','lava.jpg',784,230,glow='lava_glow.png'); model('cactus.md3','cactus.jpg',1112,60)
        model('side.md3','side.jpg',862,300,glow='side_glow.png'); model('chair.md3','chair.jpg',896,292,0,-20,glow='chair_glow.png'); model('chair.md3','chair.jpg',830,292,0,20,glow='chair_glow.png')
        fan(1106,350,110,180,52); fan(1130,190,120,180,44)
        for x,y,z in ((544,159.6,31.2),(664,159.6,31.2),(910,48,26.6),(738,392,18.2),(862,300,26.6),(-222,-192,18.2),(1084,166,24.3)): ashtray(x,y,z,big=1.0)
        lamp(738,400,46,AMB,40,6); lamp(860,330,80,PNK,28,6); lamp(1030,330,90,VIO,40,8); lamp(978,440,70,AMB,50,8,spot=95,look=(978,440,0))
    else:
        bar_room(arcade=(1196,92),juke=(1536,96)); open_wall(True,248,488,1136,[]); wall(1136,248,1136,430); poker(784,232,-90)
        floor(1136,36,1560,430,carpet,.2); road(); wall(1136,36,1560,36); open_wall(True,430,1136,1560,[(1176,1344)]); floor(1176,430,1344,560,tile,.1); wall(1176,430,1176,560); wall(1344,430,1344,560); wall(1176,560,1344,560)
        for q in ((1560,430,-1,-1,120),(1560,36,-1,1,90),(1136,430,1,-1,34)): round_corner(*q)
        for k in range(4): skee(1200+k*40,432,ooo=k==1,hue=(CYA,PNK,PNK,AMB)[k])
        cx,cy=1448,250; lathe([(0,.4),(96,.4)],tile,cx,cy); lathe([(96,.5),(98.5,1.4),(101,.5)],neon(VIO,3),cx,cy,n=96); model('well.md3','well.jpg',cx,cy,glow='well_glow.png')
        for a in (0,90,180): b=math.radians(a-90); model('couch.md3','couch.jpg',cx+math.cos(b)*66,cy+math.sin(b)*66,0,a,glow='couch_glow.png')
        for a in (-70,-110): b=math.radians(a-90); model('chair.md3','chair.jpg',cx+math.cos(b)*68,cy+math.sin(b)*68,0,a,glow='chair_glow.png')
        model('arc.md3','arc.jpg',1530,330,0,140,glow='arc_glow.png'); model('lava.md3','lava.jpg',1380,406,glow='lava_glow.png'); model('monstera.md3','monstera.jpg',1476,408); model('snake.md3','snake.jpg',1162,392); model('cactus.md3','cactus.jpg',1156,60); model('couch.md3','couch.jpg',1014,222,0,180,glow='couch_glow.png'); model('arc.md3','arc.jpg',1064,236,0,180,glow='arc_glow.png')
        for x in (1330,1410): model('booth.md3','booth.jpg',x,72,0,180,glow='booth_glow.png'); model('side.md3','side.jpg',x,48,glow='side_glow.png')
        fan(1386,425,104,-90,60)
        for x,y,z in ((544,159.6,31.2),(664,159.6,31.2),(910,48,26.6),(cx,cy-8,18.2),(cx+9,cy+6,18.2),(1410,48,26.6),(-222,-192,18.2),(1196,98,24.3)): ashtray(x,y,z,big=1.0)
        lamp(cx,cy,50,AMB,46,6); lamp(1260,420,96,PNK,40,8); lamp(1330,80,60,PNK,14); lamp(1540,96,40,AMB,10)
        if not TOP: lamp(1450,470,112,(.6,.7,1),0,3)
draw()
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=w.node_tree.nodes['Background']; bg.inputs[0].default_value=(.5,.5,.75,1); bg.inputs[1].default_value=1.0 if TOP else .006; sc.render.film_transparent=TOP
cd=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cd); C.objects.link(co); sc.camera=co
r=sc.render; r.engine='CYCLES'; cy=sc.cycles; cy.device='CPU'; cy.use_denoising=True; cy.denoiser='OPENIMAGEDENOISE'; cy.max_bounces=5; cy.sample_clamp_indirect=4; cy.use_adaptive_sampling=True; cy.adaptive_threshold=.03
sc.view_settings.view_transform='AgX' if not TOP else 'Standard'; sc.view_settings.exposure=.9 if not TOP else 0
S=int(os.environ.get('S','64')); cy.samples=S
if TOP:
    x0,y0,x1,y1=((-480,-640,1200,1120) if PLAN=='A' else (-480,-640,1600,1120)); cd.type='ORTHO'; cd.ortho_scale=max(x1-x0,y1-y0)*K; co.location=((x0+x1)/2*K,(y0+y1)/2*K,30); r.resolution_x=int((x1-x0)*float(os.environ.get('Q','1'))); r.resolution_y=int((y1-y0)*float(os.environ.get('Q','1'))); cd.clip_end=100
else:
    e,l,f=eye; co.location=Vector(e)*K; co.rotation_euler=((Vector(l)-Vector(e))).to_track_quat('-Z','Y').to_euler(); cd.lens=f; cd.clip_start=.01; r.resolution_x,r.resolution_y=1280,720; r.resolution_percentage=int(os.environ.get('P','100'))
    if CAM=='ash': cd.dof.use_dof=True; cd.dof.focus_distance=(Vector(l)-Vector(e)).length*K; cd.dof.aperture_fstop=1.2
    if CAM=='corner': guest('imp_b.png',597,128,58,e); guest('sarge_b.png',669,126,56,e); lamp(520,90,100,(1,.8,.6),46,6); lamp(480,104,60,(.6,.65,1),9,5); lamp(600,150,84,(1,.7,.45),30,5)
    if CAM=='lanes': guest('baron_b.png',1046,462,74,e); guest('imp_f.png',868,404,56,e); [lamp(985,y,150,(1,.84,.7),190,16,spot=95,look=(985,y+30,0)) for y in (560,720,880)]; lamp(985,360,130,(1,.8,.6),70,12)
    if CAM=='skee': guest('imp_b.png',1186,404,58,e); lamp(1290,392,74,(1,.78,.62),26,9); lamp(1386,400,140,(1,.8,.6),16,6); [lamp(1200+k*40,470,58,(1,.75,.85),0 if k==1 else 12,4) for k in range(4)]
    if CAM.startswith('road'): guest('imp_b.png',1500,168,58,e)
    if CAM=='ash': lamp(536,146,60,(1,.78,.55),14,3); lamp(556,176,44,(.4,.9,1),3,2)
    n=0
    for q in SM:                                                      # the smoke of each cigarette, turned to who looks
        dd=math.hypot(q[0]-e[0],q[1]-e[1])
        if dd<420: card(X+'smoke%d.png'%(n%4),q[0],q[1],q[2],9 if CAM!='ash' else 5,46 if CAM!='ash' else 22,math.degrees(math.atan2(e[1]-q[1],e[0]-q[0])),es=.9 if CAM!='ash' else 1.3); n+=1
    if CAM!='ash':                                                     # the smoke that hangs in the room
        vm=bpy.data.materials.new('v'); vm.use_nodes=True; t=vm.node_tree; t.nodes.clear(); o=t.nodes.new('ShaderNodeOutputMaterial'); v=t.nodes.new('ShaderNodeVolumePrincipled'); v.inputs['Density'].default_value=.022 if CAM=='skee' else .035 if CAM.startswith('road') else .04; v.inputs['Color'].default_value=(.75,.75,.9,1); v.inputs['Anisotropy'].default_value=.45; t.links.new(v.outputs[0],o.inputs['Volume'])
        box(300,40,1,1700,1100,240,vm); cy.volume_bounces=0; cy.volume_step_rate=4
r.image_settings.file_format='PNG'; r.filepath=OUT; bpy.ops.render.render(write_still=True)
