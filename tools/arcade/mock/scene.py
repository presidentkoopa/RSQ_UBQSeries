import sys; sys.path.insert(0,'.'); import bpy,md3,math,random,struct,os,numpy as np; from mathutils import Vector,Matrix,Euler
W,H,SPP,OUT=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; A='/home/claude/presidentkoopa/rsq_ubqseries/'; R=random.Random(12); Pi=math.pi; TR=9.0; END=37.; AX=3.1
def new(n,me): o=bpy.data.objects.new(n,me); S.collection.objects.link(o); return o
def nodes(n):
    m=bpy.data.materials.new(n); m.use_nodes=True; return m,m.node_tree,m.node_tree.nodes['Principled BSDF']
def noise(t,scale,vec=None,detail=6,sx=None):
    n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=scale; n.inputs['Detail'].default_value=detail; c=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); t.links.new(c.outputs['Object'],mp.inputs[0]); mp.inputs['Scale'].default_value=sx or (1,1,1); t.links.new(mp.outputs[0],n.inputs['Vector']); return n
def ramp(t,src,a,b,p0=.35,p1=.65):
    r=t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=p0; r.color_ramp.elements[1].position=p1; r.color_ramp.elements[0].color=(*a,1); r.color_ramp.elements[1].color=(*b,1); t.links.new(src,r.inputs[0]); return r
def metal(n,a,b,ra,rb,scale=.8,sx=None,bump=.25,met=1.,bs=6.):
    m,t,p=nodes(n); x=noise(t,scale,sx=sx); c=ramp(t,x.outputs[0],a,b); t.links.new(c.outputs[0],p.inputs['Base Color']); q=ramp(t,x.outputs[0],(ra,)*3,(rb,)*3); t.links.new(q.outputs[0],p.inputs['Roughness']); p.inputs['Metallic'].default_value=met
    y=noise(t,bs,sx=sx); bu=t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=bump; bu.inputs['Distance'].default_value=.05; t.links.new(y.outputs[0],bu.inputs['Height']); t.links.new(bu.outputs[0],p.inputs['Normal']); return m
def glow(n,c,s):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); e=t.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(*c,1); e.inputs[1].default_value=s; o=t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(e.outputs[0],o.inputs[0]); return m
STEEL=metal('steel',(.045,.055,.075),(.13,.145,.17),.22,.46,.6,(.35,.35,3.),.22,bs=5); PLATE=metal('plate',(.07,.075,.085),(.2,.2,.21),.3,.6,1.6,bump=.5); DARK=metal('dark',(.02,.022,.027),(.06,.062,.07),.35,.65,1.2)
BRASS=metal('brass',(.42,.23,.06),(.86,.58,.21),.16,.42,.7,bump=.25); NICK=metal('nick',(.55,.52,.47),(.85,.82,.76),.14,.34,.9); SPR=metal('spr',(.24,.22,.22),(.62,.58,.54),.14,.36,1.1); 
RED,t,p=nodes('hull'); x=noise(t,2.); c=ramp(t,x.outputs[0],(.42,.012,.01),(.72,.03,.018)); t.links.new(c.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=.32; p.inputs['Coat Weight'].default_value=.5
def lathe(n,prof,seg,mat,loc=(0,0,0),rot=(0,0,0),smooth=True,flip=False):   # prof: (radius, height) round z
    v=[];f=[]; k=len(prof)
    for i in range(seg):
        a=2*Pi*i/seg
        for r,z in prof: v.append((r*math.cos(a),r*math.sin(a),z))
    for i in range(seg):
        for j in range(k-1):
            q=[i*k+j,((i+1)%seg)*k+j,((i+1)%seg)*k+j+1,i*k+j+1]; f.append(q[::-1] if flip else q)
    me=bpy.data.meshes.new(n); me.from_pydata(v,[],f); me.materials.append(mat); me.polygons.foreach_set('use_smooth',[smooth]*len(f)); o=new(n,me); o.location=loc; o.rotation_euler=rot
    if smooth: md=o.modifiers.new('e','EDGE_SPLIT'); md.split_angle=math.radians(35)
    return o
def box(n,lo,hi,mat,bev=.06,seg=2):
    lo,hi=Vector(lo),Vector(hi); me=bpy.data.meshes.new(n); v=[(x,y,z) for x in(lo.x,hi.x) for y in(lo.y,hi.y) for z in(lo.z,hi.z)]; me.from_pydata(v,[],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); me.materials.append(mat); o=new(n,me)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=seg
    return o
def curve(n,P,r,mat,cyc=False,res=8):
    c=bpy.data.curves.new(n,'CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=res; s=c.splines.new('POLY'); s.points.add(len(P)-1)
    for q,w in zip(s.points,P): q.co=(*w,1)
    s.use_cyclic_u=cyc; s.use_smooth=True; c.materials.append(mat); return new(n,c)
def light(k,loc,e,col,size=1.,rot=None,spot=None):
    l=bpy.data.lights.new('l',k); l.energy=e; l.color=col
    if k=='AREA': l.size=size
    elif k!='SUN': l.shadow_soft_size=size
    if spot: l.spot_size=spot; l.spot_blend=.6
    o=new('l',l); o.location=loc
    if rot is not None: o.rotation_euler=(Vector(rot)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    o.visible_camera=False; return o
# ---- the barrel, seen from inside: a step cut into the steel every few meters, and the soot in it
prof=[]; y=-8.
while y<END+.4:
    prof+=[(TR,y),(TR,y+5.1),(TR-.42,y+5.35),(TR-.42,y+6.1),(TR,y+6.35)]; y+=6.5
lathe('barrel',prof,160,STEEL,(0,0,AX),(-Pi/2,0,0),flip=True)
for i in range(1,8): 
    y=-8+6.5*i-.77; curve('hot%d'%i,[((TR-.44)*math.cos(a),y,AX+(TR-.44)*math.sin(a)) for a in np.linspace(0,2*Pi,121)[:-1]],.045,glow('hot%d'%i,(1.,.23,.03),5+1.*i),True,3)
# ---- the head of the shell closes it: brass, its rim, its stamp, and the primer, which is the way further down
hy=END; HB=[(0,.0),(2.75,0),(2.75,.55),(3.05,.55),(3.3,.25),(7.6,.25),(7.9,.0),(8.35,.0),(8.62,-.5),(9.2,-.5)]
lathe('head',[(r,z) for r,z in HB][2:],180,BRASS,(0,hy,AX),(-Pi/2,0,0),flip=True)
lathe('primer',[(0,.75),(.35,.73),(.75,.55),(1.0,.18),(1.25,.05),(2.1,.0),(2.4,.12),(2.52,.4)],120,NICK,(0,hy,AX),(-Pi/2,0,0),flip=True)
curve('ring',[(2.64*math.cos(a),hy+.12,AX+2.64*math.sin(a)) for a in np.linspace(0,2*Pi,121)[:-1]],.1,glow('ring',(.25,.85,1.),60),True)
curve('ring2',[(1.02*math.cos(a),hy+.05,AX+1.02*math.sin(a)) for a in np.linspace(0,2*Pi,121)[:-1]],.035,glow('ring2',(.25,.85,1.),40),True)
def text(s,loc,size,mat,ext,rot,bev=.02):
    c=bpy.data.curves.new(s,'FONT'); c.body=s; c.size=size; c.extrude=ext; c.bevel_depth=bev; c.align_x='CENTER'; c.align_y='CENTER'; c.font=bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf'); c.materials.append(mat); o=new(s,c); o.location=loc; o.rotation_euler=rot; return o
STAMP=metal('stamp',(.10,.05,.015),(.25,.14,.045),.35,.6,1.5)
for a,s,z in ((90,'12',2.7),(-90,'12',2.7),(180,'\u2605',2.3),(0,'\u2605',2.3)):
    q=math.radians(a); text(s,(5.45*math.cos(q),hy+.22,AX+5.45*math.sin(q)),z,STAMP,.05,(Pi/2,0 if abs(a)!=90 else (0 if a>0 else 0),0),.03)
# ---- the recoil spring runs round everything
P=[(7.75*math.cos(a),3.5+a/(2*Pi)*8.4,AX+7.75*math.sin(a)) for a in np.linspace(-1.2,2*Pi*3.45,700)]
curve('spring',P,.36,SPR,False,8)
# ---- the ground: blocks at their own heights, and the colored panels that carry a rule
T=2.0; HUE=dict(r=(1.,.05,.03),b=(.05,.28,1.),g=(.06,1.,.22),y=(1.,.58,.04)); GL={k:glow('pan_'+k,tuple(v*v if v<.9 else v for v in c),1.15) for k,c in HUE.items()}; ED={k:glow('edge_'+k,tuple(v*.8 if v<.9 else v for v in c),9) for k,c in HUE.items()}
MAP=["..0rr..",".r0rr0.",".00rb0.","g1 0bb.","gg1 bb0","1g100b.","y10 100",".yy1g1.",".2y1g2.","y22 22g",".23332.",".33.33.","..444..",".34443.","..444.."]
hgt={}
COL=[["","","n","r","r","",""],["","r","n","r","r","n",""],["","n","n","r","b","n",""],["g","n","","n","b","b",""],["g","g","n","","b","b","n"],["n","g","n","n","n","b",""],["y","n","n","","n","n","n"],["","y","y","n","g","n",""],["","n","y","n","g","n",""],["y","n","n","","n","n","g"],["","n","n","n","n","n",""],["","n","n","","n","n",""],["","","r","n","r","",""],["","n","n","n","n","n",""],["","","n","n","n","",""]]
ZZ=[[0,0,0,0,0,0,0],[0,0,0,0,0,0,0],[0,.0,0,0,0,.3,0],[.6,.3,0,0,0,0,0],[.6,.6,.3,0,0,0,.6],[.9,.6,.3,0,.3,0,0],[1.2,.9,.3,0,.3,.6,1.2],[0,1.2,1.2,.6,.6,.9,0],[0,1.5,1.2,.6,.6,1.2,0],[2.1,1.8,1.2,0,1.2,1.5,2.1],[0,1.8,1.5,1.2,1.5,1.8,0],[0,2.1,1.8,0,1.8,2.1,0],[0,0,2.1,1.8,2.1,0,0],[0,2.4,2.1,2.1,2.1,2.4,0],[0,0,2.4,2.4,2.4,0,0]]
top={}
for j,row in enumerate(COL):
    for i,k in enumerate(row):
        if not k: continue
        cx,cy,z=(i-3)*T,2.2+j*T*1.22,ZZ[j][i]*.62-.02; cy=2.+j*T; top[(i,j)]=(cx,cy,z); g=.035; lo=max(-TR+1.3,AX-math.sqrt(max(1,TR**2-(abs(cx)+1)**2))+.1)
        box('col',(cx-T/2+g+.08,cy-T/2+g+.08,lo),(cx+T/2-g-.08,cy+T/2-g-.08,z-.32),DARK,.04,1); box('cap',(cx-T/2+g,cy-T/2+g,z-.34),(cx+T/2-g,cy+T/2-g,z),PLATE,.055,3)
        if k=='n':
            for sx in(-1,1):
                for sy in(-1,1): lathe('bolt',[(0,.05),(.055,.05),(.075,.03),(.075,0)],10,NICK,(cx+sx*.76,cy+sy*.76,z))
            if R.random()<.55: box('in',(cx-.55,cy-.55,z-.01),(cx+.55,cy+.55,z+.022),DARK,.02,1)
        else:
            box('pan',(cx-.80,cy-.80,z-.02),(cx+.80,cy+.80,z+.012),GL[k],.0); q=.86
            curve('ed',[(cx-q,cy-q,z+.02),(cx+q,cy-q,z+.02),(cx+q,cy+q,z+.02),(cx-q,cy+q,z+.02)],.022,ED[k],True,2)
            for u in(-.4,0,.4): box('bar',(cx+u-.03,cy-.8,z),(cx+u+.03,cy+.8,z+.03),DARK,0); box('bar',(cx-.8,cy+u-.03,z),(cx+.8,cy+u+.03,z+.03),DARK,0)
            light('POINT',(cx,cy,z+.55),16,HUE[k],.5)
# ---- the shot itself: a pellet of lead over a panel holds its rule. Break it and the color goes
LEAD=metal('lead',(.05,.05,.055),(.2,.2,.21),.3,.55,3.,bump=.7)
def pellet(loc,k,r=.3):
    me=bpy.data.meshes.new('p'); import bmesh; b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=5,radius=r); b.to_mesh(me); b.free(); me.materials.append(LEAD); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); o=new('p',me); o.location=loc
    for tx,ty in ((.35,0.),(1.25,.6),(1.9,-.5)):
        M=Euler((tx,ty,0)).to_matrix(); curve('seam',[tuple(Vector(loc)+M@Vector((r*1.005*math.cos(a),r*1.005*math.sin(a),0))) for a in np.linspace(0,2*Pi,61)[:-1]],r*.045,ED[k],True,2)
    light('POINT',(loc[0],loc[1],loc[2]-r*1.6),22*(r/.3)**2,HUE[k],.1); return o
for (i,j),k in (((4,4),'b'),((1,5),'g'),((2,8),'y'),((3,1),'r')):
    if (i,j)==(3,1): continue
    x,y,z=top[(i,j)]; pellet((x,y,z+1.25),k,.34); curve('beam',[(x,y,z+.05),(x,y,z+.95)],.012,ED[k])
# ---- live shells, standing about like towers
def shell(loc,rot,k=1.):
    RIB=[]; 
    z0=1.5
    lathe('hull',[(1.0,1.45),(1.0,5.1),(.97,5.25),(.8,5.32),(.55,5.2),(0,5.12)],96,RED,loc,rot).scale=(k,)*3
    lathe('base',[(0,0),(.35,0),(.35,.04),(.42,.04),(1.16,.0),(1.18,.05),(1.18,.16),(1.03,.22),(1.03,1.3),(1.035,1.42),(1.0,1.5)],96,BRASS,loc,rot).scale=(k,)*3
for l,r,k in (((-6.3,8.6,.45),(.03,.05,0),.62),((6.7,12.6,.25),(-.04,-.05,.4),.66),((-6.6,18.,.9),(.0,.1,0),.7),((6.6,21.5,.8),(.04,-.08,0),.7),((-6.2,27.,1.2),(0,.05,0),.7),((6.2,30.,1.3),(0,-.05,0),.7),((4.9,9.5,7.4),(1.15,.75,.3),.5),((-4.6,15.,8.0),(-.8,.9,1.),.5),((4.2,24.,9.2),(.6,-1.1,.2),.55)): shell(l,r,k)
for x,y,z in ((-6.3,8.6,.45),(6.7,12.6,.25),(-6.6,18.,.9),(6.6,21.5,.8),(-6.2,27.,1.2),(6.2,30.,1.3)): box('col',(x-.8,y-.8,-4.),(x+.8,y+.8,z-.3),DARK,.05,1); box('cap',(x-.95,y-.95,z-.32),(x+.95,y+.95,z-.0),PLATE,.05,3)
# ---- who lives here (read from the owner's own wad for this drawing)
b=open('/home/claude/rigdata/doom2.wad','rb').read(); n,d=struct.unpack('<ii',b[4:12]); L={}
for i in range(n): p,l,nm=struct.unpack('<ii8s',b[d+16*i:d+16*i+16]); L.setdefault(nm.rstrip(b'\0').decode('latin1'),p)
pal=np.frombuffer(b,np.uint8,768,L['PLAYPAL']).reshape(256,3)
def sprite(name,x,y,z,flip=False,k=1.,em=.35):
    p=L[name]; w,h,ox,oy=struct.unpack_from('<4h',b,p); im=np.zeros((h,w,4),np.float32)
    for c in range(w):
        o=p+struct.unpack_from('<i',b,p+8+4*c)[0]
        while b[o]!=255: t0,m=b[o],b[o+1]; im[t0:t0+m,c,:3]=pal[np.frombuffer(b,np.uint8,m,o+3)]/255.; im[t0:t0+m,c,3]=1; o+=m+4
    if flip: im=im[:,::-1]; ox=w-ox
    g=bpy.data.images.new(name+str(R.random()),w,h,alpha=True); g.pixels.foreach_set(im[::-1].ravel()); g.pack(); u=.03125*k*1.0
    m,t,pr=nodes('s'); tx=t.nodes.new('ShaderNodeTexImage'); tx.image=g; tx.interpolation='Closest'; t.links.new(tx.outputs[0],pr.inputs['Base Color']); t.links.new(tx.outputs[1],pr.inputs['Alpha']); pr.inputs['Roughness'].default_value=.9; t.links.new(tx.outputs[0],pr.inputs['Emission Color']); pr.inputs['Emission Strength'].default_value=em
    me=bpy.data.meshes.new('s'); me.from_pydata([(-ox*u,0,(oy-h)*u*1.2),((w-ox)*u,0,(oy-h)*u*1.2),((w-ox)*u,0,oy*u*1.2),(-ox*u,0,oy*u*1.2)],[],[(0,1,2,3)]); q=me.uv_layers.new(); q.data.foreach_set('uv',[0,0,1,0,1,1,0,1]); me.materials.append(m); o=new('s',me); o.location=(x,y,z+max(0,(h-oy)*u*1.2)); o.rotation_euler=(0,0,math.atan2(-x*-1,-1*-y)*-1); return o
def on(c,r): return top[(c,r)]
def put(nm,c,r,dx=0,dy=0,dz=0,**k): x,y,z=on(c,r); return sprite(nm,x+dx,y+dy,z+dz,**k)
have=lambda *a: next(q for w in a for q in L if q.startswith(w) and len(q) in (6,8))
put(have('TROOH1'),3,2,.1,.2,em=.8); put(have('TROOG1','TROOG0'),1,4,.3,0); put(have('TROOC1','TROOC0'),5,4,-.1,.1); put(have('SARGC1'),2,6,.1,0); put(have('SPOSE1'),5,8); put(have('CPOSE1'),1,8,0,0); put(have('BOS2F1','BOS2A1'),2,10,-.2,.3); put(have('SKELA1'),4,10,.2,0); put(have('CYBRE1','CYBRA1'),3,13,0,.2,k=1.,em=.3)
sprite(have('HEADC1'),4.9,16.2,4.4,em=.45); sprite(have('SKULA1'),-3.9,12.6,3.6,em=1.2); sprite(have('SKULB1'),-4.6,21.,6.0,em=1.2); sprite(have('SKULA1'),3.6,23.,7.2,em=1.2)
# ---- his hands: the shotgun he is inside of, and one of its own pellets, taken off its panel to be thrown
GUN=md3.mat(A+'Companion/models/rsqco/gun/shotgun.jpg',.38,.35); GLV=md3.mat(A+'Avatar/models/rsqavdg/doomguy.png',.5,.0)
E0=Vector((0,0,1.72)); YAW,PIT=math.radians(90+9.),math.radians(-1.)
g=bpy.data.objects.new('g',None); S.collection.objects.link(g); G=Matrix.Translation(E0+Vector((.25,.50,-.215)))@Euler((math.radians(-6),-PIT,YAW)).to_matrix().to_4x4()@Matrix.Scale(.01,4)
for f in ('body','charge'):
    for o in md3.load(A+'Companion/models/rsqco/gun/shotgun_%s.md3'%f,[GUN]): o.matrix_world=G
# the hand goes round the wrist of the stock, about x -5, z -5 there
HR=G@Matrix.Translation((-9.,0.,-1.2))@Euler((0,math.radians(20),0)).to_matrix().to_4x4()@Matrix.Scale(2.54,4)@Matrix.Translation((1.2,.3,.9))
for o in md3.load(A+'Avatar/models/rsqavdg/hand_r.md3',[GLV],2): o.matrix_world=HR
HL=Matrix.Translation(E0+Vector((-.235,.47,-.165)))@Euler((math.radians(-82),math.radians(-24),math.radians(72)),'XYZ').to_matrix().to_4x4()@Matrix.Scale(.0254,4)
for o in md3.load(A+'Avatar/models/rsqavdg/hand_l.md3',[GLV],0): o.matrix_world=HL
pellet(tuple(HL@Vector((-.2,-2.35,-1.7))),'r',.031)
# ---- the shot: flash, lead, and a number
mz=G@Vector((74.,0,3.6)); dr=(G.to_3x3()@Vector((1,0,0))).normalized(); FL=glow('fl',(1.,.50,.12),22); FW=glow('fw',(1.,.82,.45),40)
for i in range(22):
    a=R.uniform(0,2*Pi); w=R.uniform(.05,.6); l=R.uniform(.06,.26); u=dr.orthogonal().normalized(); v=dr.cross(u); q=(dr+(u*math.cos(a)+v*math.sin(a))*w).normalized(); curve('f',[tuple(mz),tuple(mz+q*l*.5),tuple(mz+q*l)],R.uniform(.004,.014),FL if i%3 else FW,False,2)
me=bpy.data.meshes.new('fb'); import bmesh; bb=bmesh.new(); bmesh.ops.create_icosphere(bb,subdivisions=3,radius=.03); bb.to_mesh(me); bb.free(); me.materials.append(FW); o=new('fb',me); o.location=mz+dr*.03; o.scale=(1,2.0,1)
light('POINT',tuple(mz+dr*.1),70,(1.,.6,.25),.08)
tgt=Vector((.15,6.3,1.0))
for i in range(9):
    q=tgt+Vector((R.uniform(-.5,.5),0,R.uniform(-.5,.7))); s0=mz.lerp(q,R.uniform(.35,.6)); s1=mz.lerp(q,R.uniform(.72,.97)); curve('tr',[tuple(s0),tuple(s1)],.006,FL,False,2)
NUM=glow('num',(1.,.46,.02),2.6); NB=glow('nb',(.10,.02,.0),.2)
def num(s,loc,size,tilt=0):
    rz=-math.atan2(loc[0],loc[1]); text(s,loc,size,NUM,.02,(Pi/2,tilt,rz),.0); l=Vector(loc)+Vector((loc[0],loc[1],0)).normalized()*.05; text(s,tuple(l),size,NB,.01,(Pi/2,tilt,rz),.035*size/.5)
num('1,284,500',(-1.25,6.0,2.5),.6,.07); num('88,120',(-5.0,10.0,2.9),.42,.05); num('97,004',(4.1,10.1,2.35),.42,-.03)
# ---- embers
EM=glow('em',(1.,.34,.06),45); me=bpy.data.meshes.new('e'); V=[];F=[]
for i in range(420):
    r=TR*.85*math.sqrt(R.random()); a=R.uniform(0,2*Pi); c=Vector((r*math.cos(a),R.uniform(2.,44),1+r*math.sin(a))); s=R.uniform(.008,.03); q=len(V); V+=[tuple(c+Vector(p)*s) for p in((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1.8),(0,0,-1.8))]; F+=[(q+a_,q+b_,q+c_) for a_,b_,c_ in((0,2,4),(2,1,4),(1,3,4),(3,0,4),(2,0,5),(1,2,5),(3,1,5),(0,3,5))]
me.from_pydata(V,[],F); me.materials.append(EM); new('embers',me)
# ---- light
for y,e in ((6,420),(15,620),(25,800),(35,900)): light('AREA',(0,y,-4.4),e,(1.,.27,.05),6.,(0,y+.01,3))
light('AREA',(0,END-2.6,AX),1100,(.35,.85,1.),4.5,(0,0,2)); light('SPOT',(0,END-9,10.5),4200,(1.,.85,.6),.6,(0,END,AX-1),1.5)
for y,x in ((9,-1),(20,1),(31,-1)): light('AREA',(x*3.5,y,10.6),520,(.45,.62,1.),2.5,(0,y,0))
light('AREA',(-4,END-7,9.),700,(1.,.75,.45),3.,(0,END,AX)); light('AREA',(-.6,-1.2,3.4),34,(.75,.85,1.),1.6,(.1,1.,1.3)); light('AREA',(2.5,-1.,1.),16,(1.,.5,.2),1.,(.2,.8,1.4))
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.02,.025,.04,1)
c=bpy.data.cameras.new('c'); c.angle=math.radians(94); c.clip_start=.02; c.clip_end=200; o=new('c',c); o.location=E0; o.rotation_euler=(math.radians(90+1.5),math.radians(1.2),0); S.camera=o; c.dof.use_dof=False
S.render.engine='CYCLES'; C=S.cycles; C.samples=SPP; C.use_denoising=True; C.denoiser='OPENIMAGEDENOISE'; C.max_bounces=6; C.glossy_bounces=4; C.diffuse_bounces=3; C.transparent_max_bounces=12; C.sample_clamp_indirect=6; C.use_adaptive_sampling=True; C.adaptive_threshold=.02
S.render.resolution_x=W; S.render.resolution_y=H; S.view_settings.view_transform='Raw'; S.view_layers[0].use_pass_z=True
S.render.image_settings.media_type='MULTI_LAYER_IMAGE' if hasattr(S.render.image_settings,'media_type') else None
S.render.image_settings.file_format='OPEN_EXR_MULTILAYER'; S.render.image_settings.color_depth='16'; S.render.filepath=OUT; print('objects',len(bpy.data.objects),flush=True); bpy.ops.render.render(write_still=True)
