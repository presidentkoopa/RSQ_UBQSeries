#!/usr/bin/env python3
"""TOOL ONLY, A DRAWING. A route hallway with a grated walkway and its frames turning, each at its own pace (owner 2026-12-24 11:58): tunnel.py <green|red|violet> <walk|under> <out.png> [samples] [width]"""
import bpy, math, os, sys, mathutils
SEC = float(os.environ.get('SEC', 0))                       # seconds on: each frame turns 4 to 10 degrees a second, the next one the other way
hue, what, out = sys.argv[1:4]; spp = int(sys.argv[4]) if len(sys.argv) > 4 else 32; W = int(sys.argv[5]) if len(sys.argv) > 5 else 1280
C1, C2 = {'green': ((.12, 1., .22), (.55, 1., .10)), 'red': ((1., .10, .03), (1., .42, .04)), 'violet': ((.45, .16, 1.), (.15, .40, 1.))}[hue]
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
S = bpy.context.scene
def mat(n, c, rough=.4, metal=0, emit=0):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    if emit: b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = emit
    return m
STEEL = mat('steel', (.10, .10, .12), .32, .9); DARK = mat('dark', (.018, .018, .024), .35, .7); WET = mat('wet', tuple(c * .06 for c in C1), .06)
def mesh(v, f, m, loc=(0, 0, 0), rot=0):
    me = bpy.data.meshes.new('q'); me.from_pydata(v, [], f); o = bpy.data.objects.new('q', me); o.location = loc; o.rotation_euler = (0, rot, 0); me.materials.append(m); bpy.context.collection.objects.link(o); return o
def boxes(L, m, loc=(0, 0, 0), rot=0):
    v, f = [], []
    for x0, x1, y0, y1, z0, z1 in L:
        n = len(v); v += [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]; f += [tuple(n + i for i in q) for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
    return mesh(v, f, m, loc, rot)
HW, HH, ZC = 96, 66, 62                                         # a frame: half its width and height; the axis all of them turn on
for k in range(11):
    y = 60 + 72 * k - SEC * 40; a = math.radians((-1) ** k * (4 + k * 8.5 + SEC * (4 + (k * 37 % 7)))); t = 7
    fr = lambda q, d: [(-HW - q, HW + q, -d, d, -HH - q, -HH), (-HW - q, HW + q, -d, d, HH, HH + q), (-HW - q, -HW, -d, d, -HH, HH), (HW, HW + q, -d, d, -HH, HH)]
    boxes(fr(t, 6), DARK, (0, y, ZC), a); e = max(.25, 3.4 * (1 - k / 11) ** 1.2)
    boxes([(-HW - .2, HW + .2, -1.4, 1.4, -HH - .1, -HH + 1.2), (-HW, HW, -1.4, 1.4, HH - 1.2, HH + .1), (-HW - .1, -HW + 1.2, -1.4, 1.4, -HH, HH), (HW - 1.2, HW + .1, -1.4, 1.4, -HH, HH)], mat('n%d' % k, C1 if k % 2 == 0 else C2, .5, 0, e), (0, y, ZC), a)
    for s in (-1, 1): boxes([(s * HW - 5, s * HW + 5, -6.4, -5.9, z, z + 10) for z in range(-60, 52, 28)], STEEL, (0, y, ZC), a)
# the walkway: a grate that is seen through, on two rails; it does not turn
L = [(-30 + i * 3.75 - .45, -30 + i * 3.75 + .45, -60, 860, -2.4, 0) for i in range(17)] + [(-30, 30, y, y + .7, -2.0, -.2) for y in range(-60, 700, 11)]
boxes(L, STEEL); boxes([(-34, -30, -60, 860, -6, 1.2), (30, 34, -60, 860, -6, 1.2)], DARK); boxes([(s - .5, s + .5, -60, 860, 1.2, 2.0) for s in (-32, 32)], mat('edge', C2, .5, 0, 1.6))
# his steps: rings of light in the grate
def ring(x, y, r, e):
    c = bpy.data.curves.new('r', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = .42; s = c.splines.new('POLY'); s.points.add(47); s.use_cyclic_u = True; m = 0
    for i, p in enumerate(s.points): q = 2 * math.pi * i / 48; p.co = (max(-29.6, min(29.6, x + r * math.cos(q))), y + r * math.sin(q), .3, 1)
    c.materials.append(mat('s%d' % (r * 9 + y), (.8, 1., .8) if hue == 'green' else (1., .8, .6) if hue == 'red' else (.8, .8, 1.), .5, 0, e)); o = bpy.data.objects.new('r', c); bpy.context.collection.objects.link(o)
for i in range(-1, 9):                                          # a step every 0.6 s, 24 on from the last
    t = SEC + .9 - i * .6
    if 0 < t < 1.8:
        for d in (0, .25):
            if t > d: ring(8 if i % 2 else -8, 12 + i * 24 - SEC * 40, 3 + 14 * (t - d), 5 * (1 - t / 1.8) ** 1.5)
boxes([(-420, 420, -100, 900, -152, -150)], WET); boxes([(-300, -298, -100, 900, -150, 300), (298, 300, -100, 900, -150, 300), (-300, 300, -100, 900, 260, 262)], mat('black', (.006, .006, .009), .5))
def light(p, c, e, r): l = bpy.data.lights.new('l', 'POINT'); l.color = c; l.energy = e; l.shadow_soft_size = r; o = bpy.data.objects.new('l', l); o.location = p; o.visible_glossy = False; bpy.context.collection.objects.link(o)
light((0, 180, -90), C1, 90000, 20); light((0, 20, 100), C2, 26000, 20)
cam = {'walk': ((0, -44, 50), (0, 200, 38), 88), 'under': ((-70, -50, -40), (20, 200, 40), 88)}[what]
c = bpy.data.cameras.new('c'); c.angle = math.radians(cam[2]); c.clip_end = 4000; o = bpy.data.objects.new('c', c); o.location = cam[0]; o.rotation_euler = (mathutils.Vector(cam[1]) - mathutils.Vector(cam[0])).to_track_quat('-Z', 'Y').to_euler(); bpy.context.collection.objects.link(o); S.camera = o
w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0, 0, 0, 1)
S.render.engine = 'CYCLES'; S.cycles.samples = spp; S.cycles.use_denoising = True; S.cycles.max_bounces = 4; S.render.resolution_x = W; S.render.resolution_y = W * 9 // 16; S.view_settings.view_transform = 'AgX'; S.view_settings.look = 'AgX - Medium High Contrast'; S.view_settings.exposure = .3; S.render.filepath = out; bpy.ops.render.render(write_still=True)
