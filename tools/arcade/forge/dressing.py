#!/usr/bin/env python3
"""TOOL ONLY. THE SMALL THINGS OF THE LOUNGE (owner 2026-12-23 12:06: "ashtrays here and there with some cigarettes smouldering in them (our player avatar has cigarettes)
... classy, smoky, craft cocktails ... maybe a ventilation fan. check with Forge2"). Needs Blender's python:
    dressing.py <folder with town_fan.npz fan_blades.npz fan_hub.npz (tools/arcade/plan/getparts.py)> <Avatar/models/rsqtr>
makes ArcadeSystems/models/rsqas/: fan.md3 fanblades.md3 ashtray.md3 cig.md3 shaker.md3 strainer.md3 garnish0..2.md3 and their skins, and ArcadeSystems/MODELDEF.dressing.
Every model is drawn with what light falls on it baked into its skin: the props are full bright in the game."""
import bpy, sys, os, math, struct
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from bake_marine import write_md3
PARTS, AV = sys.argv[-2:]; MOD = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'ArcadeSystems')); OUT = os.path.join(MOD, 'models', 'rsqas'); TALL = 1.2
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; DEF = ['// Written by tools/arcade/forge/dressing.py: ashtrays, cigarettes, the wall fan, the shaker (zscript/rsqas/smoke.zs, fan.zs, bar.zs)']


def obj(name, v, f, mats, idx=None, smooth=True):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, p)) for p in v], [], [tuple(int(k) for k in q if k >= 0) for q in f])
    for m in mats: me.materials.append(m)
    if idx is not None: me.polygons.foreach_set('material_index', [int(i) for i in idx])
    me.polygons.foreach_set('use_smooth', [smooth] * len(me.polygons)); me.update(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o


def mat(name, col, rough=.5, metal=0., emit=None, es=1., dirt=None, scale=3., spec=.5):
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal; b.inputs['Specular IOR Level'].default_value = spec
    if emit: b.inputs['Emission Color'].default_value = (*emit, 1); b.inputs['Emission Strength'].default_value = es
    if dirt:                                    # years of it: two colors by a noise, thicker where nothing wipes it
        n = t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = 9; n.inputs['Roughness'].default_value = .68; c = t.nodes.new('ShaderNodeTexCoord'); t.links.new(c.outputs['Object'], n.inputs['Vector'])
        r = t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position = .40; r.color_ramp.elements[1].position = .62; r.color_ramp.elements[0].color = (*col, 1); r.color_ramp.elements[1].color = (*dirt, 1); t.links.new(n.outputs['Fac'], r.inputs['Fac'])
        a = t.nodes.new('ShaderNodeAmbientOcclusion'); a.inputs['Distance'].default_value = .5; x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs['Factor'].default_value = .9
        t.links.new(r.outputs['Color'], x.inputs['A']); t.links.new(a.outputs['Color'], x.inputs['B']); t.links.new(x.outputs['Result'], b.inputs['Base Color'])
    return m


def lathe(prof, n=24, at=(0, 0, 0)):
    v = [(r * math.cos(2 * math.pi * k / n) + at[0], r * math.sin(2 * math.pi * k / n) + at[1], h + at[2]) for r, h in prof for k in range(n)]
    return v, [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(prof) - 1) for k in range(n)]


def tube(pts, r, n=6):
    P = np.array(pts, float); v, f = [], []
    for i, p in enumerate(P):
        d = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]; d /= np.linalg.norm(d); u = np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u)
        v += [tuple(p + r * (math.cos(2 * math.pi * k / n) * u + math.sin(2 * math.pi * k / n) * w)) for k in range(n)]
    for i in range(len(P) - 1): f += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    return v, f + [tuple(range(n))[::-1], tuple(range((len(P) - 1) * n, len(P) * n))]


def join(*ps):                                  # (v, f, material number) ...
    V, F, I = [], [], []
    for v, f, i in ps: n = len(V); V += list(v); F += [tuple(k + n for k in q if k >= 0) for q in f]; I += [i] * len(f)
    return V, F, I


def only(o):
    for q in bpy.data.objects: q.select_set(q is o)
    bpy.context.view_layer.objects.active = o


def slim(o, tris):
    only(o); n = sum(len(p.vertices) - 2 for p in o.data.polygons); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = tris / n; d.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier='d')


def world(c, s):
    w = sc.world or bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; b = w.node_tree.nodes['Background']; [w.node_tree.links.remove(l) for l in list(b.inputs[0].links)]; b.inputs[0].default_value = (*c, 1); b.inputs[1].default_value = s


def studio(stops, s=1.):                          # a room of lit strips round it: what makes metal look like metal, and glass like glass
    world((0, 0, 0), s); t = sc.world.node_tree; g = t.nodes.new('ShaderNodeTexGradient'); g.gradient_type = 'RADIAL'; c = t.nodes.new('ShaderNodeTexCoord'); t.links.new(c.outputs['Generated'], g.inputs['Vector']); r = t.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    while len(e) > 1: e.remove(e[0])
    e[0].position, e[0].color = stops[0][0], (*stops[0][1], 1)
    for q, k in stops[1:]: e.new(q).color = (*k, 1)
    t.links.new(g.outputs['Fac'], r.inputs['Fac']); t.links.new(r.outputs['Color'], t.nodes['Background'].inputs[0])


STRIPS = [(0, (.03, .03, .05)), (.08, (.9, .78, .6)), (.13, (.95, .85, .7)), (.17, (.05, .05, .08)), (.30, (.02, .02, .03)), (.36, (.25, .35, .8)), (.40, (.03, .03, .06)), (.55, (.10, .09, .10)), (.60, (1., .9, .75)), (.63, (.04, .04, .05)), (.80, (.02, .02, .03)), (.86, (.7, .2, .4)), (.90, (.03, .02, .04)), (1, (.03, .03, .05))]


def amber(name):                                # light gathers in the edges of thick glass, and its belly is dark
    m = mat(name, (.05, .012, .001), .06, spec=1.); t = m.node_tree; b = t.nodes['Principled BSDF']; g = t.nodes.new('ShaderNodeNewGeometry'); r = t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position = .50; r.color_ramp.elements[1].position = .62
    r.color_ramp.elements[0].color = (.045, .008, .0005, 1); r.color_ramp.elements[1].color = (1., .42, .07, 1); t.links.new(g.outputs['Pointiness'], r.inputs['Fac']); n = t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = .45; n.inputs['Detail'].default_value = 0
    c = t.nodes.new('ShaderNodeTexCoord'); t.links.new(c.outputs['Object'], n.inputs['Vector']); q = t.nodes.new('ShaderNodeValToRGB'); q.color_ramp.elements[0].position = .35; q.color_ramp.elements[1].position = .68; q.color_ramp.elements[0].color = (0, 0, 0, 1); q.color_ramp.elements[1].color = (.34, .10, .012, 1); t.links.new(n.outputs['Fac'], q.inputs['Fac'])
    a = t.nodes.new('ShaderNodeMix'); a.data_type = 'RGBA'; a.blend_type = 'ADD'; a.inputs['Factor'].default_value = 1; t.links.new(r.outputs['Color'], a.inputs['A']); t.links.new(q.outputs['Color'], a.inputs['B']); t.links.new(a.outputs['Result'], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .5
    return m


def lamp(at, c, e, r=.5): d = bpy.data.lights.new('l', 'POINT'); d.color = c; d.energy = e; d.shadow_soft_size = r; o = bpy.data.objects.new('l', d); sc.collection.objects.link(o); o.location = at; return o


def bake(o, name, size, samples=48, kind='COMBINED', angle=66):
    only(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=.006); bpy.ops.object.mode_set(mode='OBJECT')
    im = bpy.data.images.new(name, size, size)
    for m in o.data.materials: n = m.node_tree.nodes.new('ShaderNodeTexImage'); n.image = im; m.node_tree.nodes.active = n
    sc.cycles.samples = samples; sc.render.bake.margin = 6; bpy.ops.object.bake(type=kind); a = np.array(im.pixels[:], np.float32).reshape(size, size, 4)[::-1, :, :3]
    im.filepath_raw = os.path.join(OUT, name + '.png'); im.file_format = 'PNG'; im.save(); return a


def arrays(o):                                  # flat corner arrays, welded where all of place, normal and picture agree
    me = o.data; me.calc_loop_triangles(); uv = me.uv_layers.active.data; T, seen, P, N, U = [], {}, [], [], []; cn = me.corner_normals
    for t in me.loop_triangles:
        q = []
        for l in t.loops:
            vi = me.loops[l].vertex_index; p = tuple(me.vertices[vi].co); n = tuple(round(x, 2) for x in cn[l].vector); u = tuple(round(x, 5) for x in uv[l].uv); k = (vi, n, u)
            if k not in seen: seen[k] = len(P); P.append(p); N.append(tuple(cn[l].vector)); U.append((u[0], 1 - u[1]))
            q.append(seen[k])
        T.append((q[0], q[2], q[1]))
    return np.array(P), np.array(N), np.array(T), np.array(U)


def save(o, name, move=None, frames=None):
    P, N, T, U = arrays(o); move = move or (lambda p: p)
    fr = [(np.array(f(P)), N) for f in frames] if frames else [(np.array(move(P)), N)]
    write_md3(os.path.join(OUT, name + '.md3'), name, fr, [(name, np.arange(len(P)), T, U)]); print('%-10s %5d triangles %5d points' % (name, len(T), len(P)), flush=True); return len(T)


def modeldef(cls, md3, skin, tip=True, true=True, frames=1):
    DEF.extend(['Model %s' % cls, '{', '\tPath "models/rsqas"', '\tModel 0 "%s.md3"' % md3, '\tSkin 0 "%s"' % skin] + (['\tUSEACTORPITCH', '\tUSEACTORROLL'] if tip else []) + (['\tCORRECTPIXELSTRETCH'] if true else []) + ['\tDONTCULLBACKFACES'] + ['\tFrameIndex BAL1 %s 0 %d' % (chr(65 + i), i) for i in range(frames)] + ['}'])


def clean():
    for q in list(bpy.data.objects): bpy.data.objects.remove(q)


def jpg(name, q=90):
    from PIL import Image
    p = os.path.join(OUT, name); Image.open(p + '.png').convert('RGB').save(p + '.jpg', quality=q); os.remove(p + '.png')


def read_md3(fn):
    b = open(fn, 'rb').read(); so = struct.unpack('<i', b[100:104])[0]; nf, _s, nv, nt, ot, _o, ouv, ov, oe = struct.unpack('<9i', b[so + 72:so + 108])
    return np.frombuffer(b, '<i2', nv * 4, so + ov).reshape(-1, 4)[:, :3] / 64., np.frombuffer(b, '<i4', nt * 3, so + ot).reshape(-1, 3), np.frombuffer(b, '<f4', nv * 2, so + ouv).reshape(-1, 2), nf, ns_(b)


def ns_(b): return struct.unpack('<i', b[84:88])[0]


# ---- THE FAN. Forge 2's own (saturn1: town_fan, fan_blades, fan_hub). It looks along +x, its middle the origin, 60 units wide at scale 1. Its light is behind the blades
def fan():
    d = {n: np.load(os.path.join(PARTS, n + '.npz')) for n in ('town_fan', 'fan_blades', 'fan_hub')}; S = 60 / 3.86; turn = lambda P: np.c_[-P[:, 1], P[:, 0], P[:, 2]] * S          # (it was made looking along -y)
    iron = mat('iron', (.085, .070, .055), .6, .55, dirt=(.19, .085, .035), scale=2.6); lit = mat('lit', (0, 0, 0), emit=(.36, .46, 1.), es=.22)
    o = obj('town_fan', d['town_fan']['v'], d['town_fan']['f'], [iron]); slim(o, 1250); me = o.data; v = [tuple(p.co) for p in me.vertices]; f = [tuple(p.vertices) for p in me.polygons]
    n = 28; disc = [(0, .30, 0)] + [(1.66 * math.cos(2 * math.pi * k / n), .30, 1.66 * math.sin(2 * math.pi * k / n)) for k in range(n)]; V, F, I = join((v, f, 0), (disc, [(0, k + 1, (k + 1) % n + 1) for k in range(n)], 1)); bpy.data.objects.remove(o); o = obj('fan', V, F, [iron, lit], I, True)
    world((.55, .5, .6), .55); lamp((1.6, -3.4, 3.2), (1, .8, .6), 130); bake(o, 'fan', 512, 64); a = save(o, 'fan', turn); clean()
    ps = [obj(n, d[n]['v'], d[n]['f'], [iron]) for n in ('fan_blades', 'fan_hub')]; slim(ps[0], 940); slim(ps[1], 110)
    V, F, I = join(*[([tuple(p.co) for p in q.data.vertices], [tuple(p.vertices) for p in q.data.polygons], 0) for q in ps]); clean(); o = obj('fanblades', V, F, [iron]); only(o)
    lamp((0, -4, 0), (1, .85, .7), 60, 2.); lamp((0, 3, 0), (.45, .55, 1.), 120, 2.); bake(o, 'fanblades', 512, 64); b = save(o, 'fanblades', turn); clean(); [jpg(k) for k in ('fan', 'fanblades')]
    modeldef('RSQAS_PropFan', 'fan', 'fan.jpg'); modeldef('RSQAS_PropFanBlades', 'fanblades', 'fanblades.jpg'); assert a + b < 2500, (a, b)


# ---- THE ASHTRAY: scene.py ashtray()'s own measures, amber glass, ash in it, two of the Avatar's cigarettes put out in it
def cig(lit):
    V, T, U, nf, ns = read_md3(os.path.join(AV, 'rtcig.md3')); a = math.radians(-22); V = V - (V.min(0) + V.max(0)) / 2
    e = np.linalg.svd(V - V.mean(0), full_matrices=False)[2]; ax = e[0] * (1 if e[0][0] > 0 else -1); y = np.array((0., 1., 0.)); z = np.cross(ax, y); z /= np.linalg.norm(z); y = np.cross(z, ax); W = np.c_[V @ ax, V @ y, V @ z]; W -= (W.min(0) + W.max(0)) / 2; W /= np.ptp(W[:, 0]); return W, T, U


def ashtray():
    r = np.random.RandomState(4); glass = amber('glass'); ashes = mat('ashes', (.20, .195, .19), 1., dirt=(.055, .05, .05), scale=6.); paper = mat('paper', (.72, .68, .60), .9, dirt=(.42, .36, .28), scale=5.); filt = mat('filter', (.60, .28, .07), .9); burnt = mat('burnt', (.03, .028, .027), 1.)
    prof = [(0, .35), (2.1, .35), (2.6, 1.1), (3.0, 1.25), (3.3, 1.1), (3.35, .3), (3.1, 0), (0, 0)]; v, f = lathe(prof, 32); v = np.array(v)
    for k in range(4):                          # four rests pressed in its rim
        b = math.radians(20 + 90 * k); t = np.arctan2(v[:, 1], v[:, 0]) - b; t = (t + math.pi) % (2 * math.pi) - math.pi; v[:, 2] -= np.where((v[:, 2] > 1.) & (abs(t) < .16), .26 * (1 - abs(t) / .16), 0)
    ps = [(v, f, 0), (*lathe([(0, .74), (.9, .66), (1.6, .56), (2.2, .40)], 18), 1)]; w = np.array(ps[1][0]); w[:, 2] += r.uniform(-.05, .09, len(w)) * (np.hypot(w[:, 0], w[:, 1]) < 2.); ps[1] = (w, ps[1][1], 1)
    for q, a, tilt, ln in ((.75, 130, 14, 1.7), (.9, 255, -9, 1.45)):
        n = 8; R = .125 * 1.05; b, c = math.radians(a), math.radians(tilt); pts = lambda s: np.array((math.cos(b) * (q + s * math.cos(c)), math.sin(b) * (q + s * math.cos(c)), .86 + s * math.sin(c)))
        for s0, s1, m in ((-ln / 2, -ln / 2 + .22, 4), (-ln / 2 + .22, ln / 2 - .62, 2), (ln / 2 - .62, ln / 2, 3)): ps.append((*tube([pts(s0), pts((s0 + s1) / 2), pts(s1)], R * (.86 if m == 4 else 1), n), m))
    V, F, I = join(*ps); o = obj('ashtray', V, F, [glass, ashes, paper, filt, burnt], I); studio(STRIPS, 1.3); lamp((3, -5, 7), (1, .85, .65), 420, .4); lamp((-6, 3, 4), (1, .5, .2), 260, .4); bake(o, 'ashtray', 512, 96); save(o, 'ashtray', lambda P: P / (1, 1, TALL)); clean(); jpg('ashtray', 93)
    modeldef('RSQAS_PropAshtray', 'ashtray', 'ashtray.jpg', False, False)
    # his cigarette, levelled: the coal at +x, the middle of it the origin, 2.9 long. Only the cigarette's own piece of the picture comes with it
    from PIL import Image
    W, T, U = cig(True); im = Image.open(os.path.join(AV, 'rtciglit.jpg')).convert('RGB'); lo, hi = U.min(0) % 1, None; x0, y0 = U.min(0); x1, y1 = U.max(0); print('cigarette picture', im.size, x0, y0, x1, y1)
    w, h = im.size; box = [max(0, int(x0 * w) - 2), max(0, int(y0 * h) - 2), min(w, int(math.ceil(x1 * w)) + 2), min(h, int(math.ceil(y1 * h)) + 2)]; cr = im.crop(box); cr.save(os.path.join(OUT, 'cig.jpg'), quality=94)
    U2 = np.c_[(U[:, 0] * w - box[0]) / cr.size[0], (U[:, 1] * h - box[1]) / cr.size[1]]; N = W * (0, 1, 1); N = N / (np.linalg.norm(N, axis=1)[:, None] + 1e-6); N[np.abs(N).sum(1) < .1] = (1, 0, 0)
    write_md3(os.path.join(OUT, 'cig.md3'), 'cig', [(W * 2.9, N)], [('cig', np.arange(len(W)), T, U2)]); print('cig        %5d triangles, skin %s' % (len(T), cr.size)); modeldef('RSQAS_PropCig', 'cig', 'cig.jpg')


# ---- THE BARTENDER'S TOOLS
def tools():
    steel = mat('steel', (.80, .80, .84), .13, 1.); dark = mat('dark', (.25, .25, .27), .35, .9); studio(STRIPS, .9)
    prof = [(0, 0), (1.25, 0), (1.35, .15), (1.75, 5.4), (1.82, 5.5), (1.78, 5.75), (1.62, 6.3), (1.05, 7.2), (1.0, 7.3), (1.0, 8.2), (.9, 8.45), (0, 8.5)]; v, f = lathe(prof, 20); o = obj('shaker', v, f, [steel]); L = [lamp((5, -5, 8), (1, .8, .55), 500, .6), lamp((-6, 4, 5), (.35, .6, 1), 420, .6), lamp((2, 7, 3), (1, .3, .5), 200, .6)]
    o.data.shade_smooth(); bake(o, 'shaker', 256, 96); save(o, 'shaker', lambda P: P - (0, 0, 3.6)); clean(); jpg('shaker', 92); modeldef('RSQAS_PropShaker', 'shaker', 'shaker.jpg')
    L = [lamp((5, -5, 8), (1, .8, .55), 500, .6), lamp((-6, 4, 5), (.35, .6, 1), 420, .6)]
    coil = [(1.42 * math.cos(a), 1.42 * math.sin(a), -.22 + .13 * math.sin(a * 13)) for a in np.linspace(-2.2, 2.2, 46)]
    V, F, I = join((*lathe([(0, .0), (1.65, .0), (1.72, .06), (1.65, .12), (0, .12)], 20), 0), (*tube(coil, .10, 5), 1), (*tube([(1.6, 0, .06), (3.0, 0, .25), (4.6, 0, .30)], .22, 7), 0)); o = obj('strainer', V, F, [steel, dark], I); bake(o, 'strainer', 256, 96); save(o, 'strainer'); clean(); jpg('strainer', 92); modeldef('RSQAS_PropStrainer', 'strainer', 'strainer.jpg')
    # what goes on the rim: a lime wheel, a cherry on a pick, a twist of orange. One frame for each of the thirteen glasses, at its own rim (their md3s measured)
    rim = []
    for i in range(13):
        P = read_md3(os.path.join(OUT, 'glass%d.md3' % i))[0]; best = (P[:, 2].max(), 1.5)
        for z in np.arange(P[:, 2].max(), 1., -.1):
            q = P[abs(P[:, 2] - z) < .16]
            if len(q) > 12 and len(set((np.degrees(np.arctan2(q[:, 1], q[:, 0])) // 45).astype(int))) >= 7: best = (z, float(np.median(np.hypot(q[:, 0], q[:, 1])))); break
        rim.append(best)
    print('rims', [(round(a, 1), round(b, 1)) for a, b in rim]); at = [lambda P, z=z, r=r: P / (1, 1, TALL) + (0, -r, z) for z, r in rim]
    skin = mat('lime', (.10, .42, .02), .5, emit=(.05, .22, .01), es=.6); pith = mat('pith', (.82, .90, .55), .6, emit=(.4, .5, .2), es=.3); pulp = mat('pulp', (.42, .72, .10), .3, emit=(.2, .42, .04), es=.6)
    seg = []; n = 8
    for k in range(n): a0, a1 = 2 * math.pi * (k + .10) / n, 2 * math.pi * (k + .90) / n; seg += [[(0, s * .13, 0)] + [(math.cos(a) * .92, s * .13, math.sin(a) * .92) for a in np.linspace(a0, a1, 4)] for s in (-1, 1)]
    ring = [(math.cos(a) * r, y, math.sin(a) * r) for r, y in ((1.0, -.12), (1.12, -.12), (1.12, .12), (1.0, .12)) for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)]; rf = [(i * 18 + k, i * 18 + (k + 1) % 18, (i + 1) * 18 + (k + 1) % 18, (i + 1) * 18 + k) for i in range(3) for k in range(18)]
    face = [(math.cos(a), y, math.sin(a)) for y in (-.12, .12) for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)]
    G = [([skin, pith, pulp], [(ring, rf, 0), (face, [tuple(range(18)), tuple(range(18, 36))], 1)] + [(s, [tuple(range(5))], 2) for s in seg], (0, 0, .55))]
    red = mat('cherry', (.55, .01, .02), .12, emit=(.30, .0, .01), es=.6); G.append(([red, steel], [(*lathe([(.62 * math.sin(t), -.62 * math.cos(t)) for t in np.linspace(0.02, 3.12, 9)], 12), 0), (*tube([(-2.6, .4, .9), (0, 0, 0), (1.5, -.2, -.5)], .055, 5), 1)], (0, .35, .75)))
    ora = mat('orange', (.95, .32, .01), .5, emit=(.55, .16, .0), es=.6); wh = mat('orpith', (.95, .80, .5), .6, emit=(.4, .3, .15), es=.3); w = [(.55 * math.cos(a) * (1 + .05 * a), .55 * math.sin(a) * (1 + .05 * a), -.1 - .22 * a) for a in np.linspace(0, 9, 30)]; v = [p for x, y, z in w for p in ((x, y, z), (x * 1.08, y * 1.08, z + .42))]
    G.append(([ora, wh], [(v, [(2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1) for k in range(29)], 0)], (0, -.35, .75)))
    for i, (ms, ps, up) in enumerate(G):
        V, F, I = join(*ps); o = obj('garnish%d' % i, V, F, ms, I); world((.8, .8, .8), .9); lamp((4, -6, 6), (1, .9, .75), 300, .5); bake(o, 'garnish%d' % i, 128, 64); save(o, 'garnish%d' % i, frames=[(lambda P, f=f: f(P + up)) for f in at]); clean(); modeldef('RSQAS_PropGarnish%d' % i, 'garnish%d' % i, 'garnish%d.png' % i, True, False, 13)


fan(); ashtray(); tools(); open(os.path.join(MOD, 'MODELDEF.dressing'), 'w').write('\n'.join(DEF) + '\n')
