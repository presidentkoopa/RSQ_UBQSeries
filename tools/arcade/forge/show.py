"""TOOL ONLY. Stills of forged things as the game draws them: the picture at full light, nothing added. Blender, on the owner's PC (pc.py).
    show.py <scene.json>     {"out":, "size":[w,h], "things":[{"npz":, "pic":, "part":, "at":[x,y,z], "turn":deg, "scale":, "less":[x,y,z], "flat":[r,g,b]}], "cards":[{"pic":, "at":, "h":, "face":deg}], "shots":[{"name":, "eye":, "to":, "lens":}], "sky":[r,g,b], "floor":[r,g,b]}"""
import bpy, sys, os, json, math, numpy as np
from mathutils import Vector
W = os.environ.get('WORK', '/tmp/hockey') + os.sep
def main():
    S = json.load(open(W + sys.argv[1])); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; mats = {}
    def mat(pic, flat=None, card=False):
        k = pic or tuple(flat)
        if k in mats: return mats[k]
        m = bpy.data.materials.new('m'); m.use_nodes = True; nt = m.node_tree; e = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes['Material Output']; nt.links.new(e.outputs[0], out.inputs[0])
        if pic:
            t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(W + pic); nt.links.new(t.outputs[0], e.inputs[0])
            if card: t.interpolation = 'Closest'; x = nt.nodes.new('ShaderNodeMixShader'); tr = nt.nodes.new('ShaderNodeBsdfTransparent'); nt.links.new(t.outputs[1], x.inputs[0]); nt.links.new(tr.outputs[0], x.inputs[1]); nt.links.new(e.outputs[0], x.inputs[2]); nt.links.new(x.outputs[0], out.inputs[0])
        else: e.inputs[0].default_value = (*[(c / 12.92 if c < .04 else ((c + .055) / 1.055) ** 2.4) for c in flat], 1)
        mats[k] = m; return m
    def mesh(v, tri, uv, m):
        me = bpy.data.meshes.new('o'); me.from_pydata(v.tolist(), [], tri.tolist()); l = me.uv_layers.new(); i = np.zeros(len(me.loops), int); me.loops.foreach_get('vertex_index', i); q = uv[i].copy(); q[:, 1] = 1 - q[:, 1]; l.data.foreach_set('uv', q.ravel().astype(np.float32)); me.materials.append(m); o = bpy.data.objects.new('o', me); sc.collection.objects.link(o)
    for t in S['things']:
        d = np.load(W + t['npz']); names = [t['part']] if 'part' in t else [k for k in d['names'] if k not in t.get('not', ())]
        for k in names:
            v, n, uv, tri = [d['%s_%d' % (k, i)] for i in range(4)]; v = (v - np.array(t.get('less', (0, 0, 0)))) * t.get('scale', 1); a = math.radians(t.get('turn', 0)); v = np.c_[v[:, 0] * math.cos(a) - v[:, 1] * math.sin(a), v[:, 0] * math.sin(a) + v[:, 1] * math.cos(a), v[:, 2]] + np.array(t.get('at', (0, 0, 0)))
            f = t.get('flats', {}).get(k); mesh(v, tri, uv, mat(None, f) if f else mat(t['pic']))
    for c in S.get('cards', ()):
        im = bpy.data.images.load(W + c['pic']); w, h = im.size; hh = c['h']; ww = hh * w / h; a = math.radians(c.get('face', 0)); r = np.array((-math.sin(a), math.cos(a), 0)) * ww / 2; o = np.array(c['at'], float); mesh(np.array([o - r, o + r, o + r + (0, 0, hh), o - r + (0, 0, hh)]), np.array([(0, 1, 2), (0, 2, 3)]), np.array([(0, 1), (1, 1), (1, 0), (0, 0)], float), mat(c['pic'], None, True))
    if 'floor' in S: b = 3000; mesh(np.array([(-b, -b, 0), (b, -b, 0), (b, b, 0), (-b, b, 0)], float), np.array([(0, 1, 2), (0, 2, 3)]), np.zeros((4, 2)), mat(None, S['floor']))
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (*[c ** 2.2 for c in S.get('sky', (.02, .015, .04))], 1)
    sc.render.engine = 'CYCLES'
    try: hk_gpu(sc)
    except NameError: pass
    sc.cycles.samples = 48; sc.cycles.max_bounces = 1; sc.cycles.transparent_max_bounces = 16; sc.view_settings.view_transform = 'Standard'; cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co; cam.clip_end = 9000
    for s in S['shots']: co.location = s['eye']; co.rotation_euler = (Vector(s['to']) - Vector(s['eye'])).to_track_quat('-Z', 'Y').to_euler(); cam.lens = s['lens']; sc.render.resolution_x, sc.render.resolution_y = S['size']; sc.render.filepath = W + s['name'] + '.png'; bpy.ops.render.render(write_still=True)
if __name__ == '__main__': main()
