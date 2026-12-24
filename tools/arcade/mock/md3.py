import struct, numpy as np, bpy, os
def read(p, frame=0):
    b=open(p,'rb').read(); h=struct.unpack_from('<4si64s9i',b,0); nf,nt,ns,nk,of,ot,os_=h[3+0+1-1+0:3+0+1-1+0+0] if False else (None,)*7
    f=struct.unpack_from('<9i',b,72); flags,nf,nt,ns,nk,ofr,otg,osf,eof=f; S=[]; o=osf
    for s in range(ns):
        q=struct.unpack_from('<4s64s10i',b,o); name=q[1].split(b'\0')[0].decode('latin1'); fl,nfr,nsh,nv,ntr,otri,osh,ost,oxyz,oend=q[2:]
        t=np.frombuffer(b,'<i4',ntr*3,o+otri).reshape(-1,3); uv=np.frombuffer(b,'<f4',nv*2,o+ost).reshape(-1,2)
        x=np.frombuffer(b,'<i2',nv*4,o+oxyz+min(frame,nfr-1)*nv*8).reshape(-1,4)[:,:3]/64.
        S.append((name,x.astype(float),t,uv)); o+=oend
    return S
def mat(img,rough=.45,metal=0.,name='m',gain=1.):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; p=n['Principled BSDF']; t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(img)
    m.node_tree.links.new(t.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal; return m
def load(p,mats,frame=0,name=None):
    out=[]
    for i,(nm,x,t,uv) in enumerate(read(p,frame)):
        me=bpy.data.meshes.new(nm); me.from_pydata(x.tolist(),[],t[:,::-1].tolist()); u=me.uv_layers.new(); L=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',L)
        c=np.stack([uv[L,0],1-uv[L,1]],1); u.data.foreach_set('uv',c.ravel()); me.materials.append(mats[i%len(mats)]); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); o=bpy.data.objects.new(name or nm,me); bpy.context.scene.collection.objects.link(o); out.append(o)
    return out
