"""TOOL ONLY. Still pictures of the forged table, to look at (Blender; pc.py runs it on the owner's PC)."""
import bpy, sys, os, math, numpy as np
from mathutils import Vector
W=os.environ.get("WORK","/tmp/hockey")+os.sep

def main():
    d=np.load(W+"surf.npz")
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    img=bpy.data.images.load(W+'hockey.png'); m=bpy.data.materials.new('m'); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=img
    nt.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.8
    def put(k,off=(0,0,0)):
        v,n,uv,tri=[d['%s_%d'%(k,i)] for i in range(4)]; me=bpy.data.meshes.new(k); me.from_pydata((v+np.array(off)).tolist(),[],tri.tolist()); l=me.uv_layers.new(); idx=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',idx)
        q=uv[idx].copy(); q[:,1]=1-q[:,1]; l.data.foreach_set('uv',q.ravel().astype(np.float32)); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.normals_split_custom_set_from_vertices(n.tolist()); me.materials.append(m); o=bpy.data.objects.new(k,me); sc.collection.objects.link(o)
        print(k,v.min(0),v.max(0))
    put('table')
    def c(k): v=d[k+'_0']; return (v.min(0)+v.max(0))/2
    for k,p in (('puck',(-12,6)),('mallet',(-30,-4)),('hismallet',(30,3))): q=c(k); put(k,(p[0]-q[0],p[1]-q[1],27.2-d[k+'_0'][:,2].min()))
    bpy.ops.mesh.primitive_plane_add(size=2000); f=bpy.context.object; g=bpy.data.materials.new('g'); g.use_nodes=True; g.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.35,.35,.37,1); f.data.materials.append(g)
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.8,.85,.95,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
    L=bpy.data.lights.new('s','SUN'); L.energy=2; L.angle=.3; o=bpy.data.objects.new('s',L); o.rotation_euler=(.6,.3,.4); sc.collection.objects.link(o)
    sc.render.engine = 'CYCLES'
    try: hk_gpu(sc)
    except NameError: pass
    sc.cycles.samples=200; sc.view_settings.view_transform='Standard'
    cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
    def shot(n,at,to,lens,rx=1300,ry=950):
        co.location=at; co.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler(); cam.lens=lens; cam.clip_end=5000; sc.render.resolution_x=rx; sc.render.resolution_y=ry; sc.render.filepath=W+n; bpy.ops.render.render(write_still=True)
    S={'three':((-125,-95,72),(0,0,26),42),'side':((0,-190,50),(0,0,29),55),'front':((-170,0,62),(0,0,30),60),'play':((-62,0,62),(5,0,26),24),'close':((-62,-42,44),(-36,-16,23),40)}
    for n in sys.argv[1:] or S: shot(n+'.png',*S[n])
