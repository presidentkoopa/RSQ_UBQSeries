#!/usr/bin/env python3
"""TOOL ONLY, A DRAWING. The two bathrooms (owner 2026-12-24 11:23 and 11:50), at the size they would have in the break room's map: bath.py <door|in|out|top> <out.png> [samples] [width]
Map units, heights true (map height x 1.2). The plan: V the way in with the towel attendant, E and its mirror image W the two rooms. Nothing here is in the game."""
import bpy, math, os, struct, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); A = os.path.abspath(HERE + '/../../../ArcadeSystems/') + '/'
MX = -372                                                   # the middle of the way in; W is E mirrored in it
S = bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def mat(n, c, rough=.5, metal=0, emit=0, bump=None, img=None, alpha=None):
    if n in bpy.data.materials: return bpy.data.materials[n]
    m = bpy.data.materials.new(n); m.use_nodes = True; T = m.node_tree; b = T.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    if emit: b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = emit
    if img:
        t = T.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(img); t.interpolation = 'Closest' if alpha else 'Linear'; T.links.new(t.outputs[0], b.inputs['Base Color'])
        if alpha: T.links.new(t.outputs[1], b.inputs['Alpha']); T.links.new(t.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .25
    return m
def tiles(n, c, d, w, h, off=.5, rough=.18, grout=(.30, .27, .24), way='wall'):
    m = mat(n, c, rough); T = m.node_tree; b = T.nodes['Principled BSDF']
    g = T.nodes.new('ShaderNodeNewGeometry'); s = T.nodes.new('ShaderNodeSeparateXYZ'); a = T.nodes.new('ShaderNodeMath'); k = T.nodes.new('ShaderNodeCombineXYZ'); q = T.nodes.new('ShaderNodeTexBrick')
    T.links.new(g.outputs['Position'], s.inputs[0]); T.links.new(s.outputs[0], a.inputs[0]); T.links.new(s.outputs[1], a.inputs[1])
    if way == 'wall': T.links.new(a.outputs[0], k.inputs[0]); T.links.new(s.outputs[2], k.inputs[1])
    else: T.links.new(s.outputs[0], k.inputs[0]); T.links.new(s.outputs[1], k.inputs[1])
    T.links.new(k.outputs[0], q.inputs[0]); q.offset = off; q.inputs['Color1'].default_value = (*c, 1); q.inputs['Color2'].default_value = (*d, 1); q.inputs['Mortar'].default_value = (*grout, 1)
    q.inputs['Scale'].default_value = 1; q.inputs['Brick Width'].default_value = w; q.inputs['Row Height'].default_value = h; q.inputs['Mortar Size'].default_value = .16; q.inputs['Mortar Smooth'].default_value = .2
    T.links.new(q.outputs[0], b.inputs['Base Color']); u = T.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value = .5; u.inputs['Distance'].default_value = .2; u.invert = True
    T.links.new(q.outputs[1], u.inputs['Height']); T.links.new(u.outputs[0], b.inputs['Normal']); return m
CREAM = tiles('cream', (.78, .70, .58), (.72, .64, .52), 9, 4.5); TEAL = tiles('teal', (.015, .20, .20), (.02, .26, .25), 9, 4.5); FLOOR = tiles('floor', (.60, .55, .48), (.05, .13, .14), 12, 12, 0, .12, way='floor')
PLUM = mat('plum', (.055, .022, .075), .7); PORC = mat('porcelain', (.86, .84, .80), .06); BRASS = mat('brass', (.80, .52, .20), .18, 1); CHROME = mat('chrome', (.8, .8, .82), .06, 1); WOOD = mat('wood', (.13, .045, .022), .28)
MIRROR = mat('mirror', (.93, .94, .95), .0, 1); STONE = mat('stone', (.05, .055, .065), .10); TOWEL = mat('towel', (.80, .77, .70), .95); TOWEL2 = mat('towel2', (.05, .36, .36), .95); VELV = mat('velv', (.20, .03, .20), .8); WARM = mat('warm', (1, .72, .42), .5, 0, 9)
BLACK = mat('black', (.004, .004, .006), .6); WATER = mat('water', (.20, .42, .46), .02); PINK = mat('neonpink', (1., .10, .45), .5, 0, 16); CYAN = mat('neoncyan', (.10, .85, 1.), .5, 0, 14); VIO = mat('violet', (.55, .35, 1.), .5, 0, 9); CARPET = mat('carpet', (.05, .03, .07), .95, img=None)
FLIP = [False]
def fx(x): return 2 * MX - x if FLIP[0] else x
def put(o, m, bev=0):
    o.data.materials.append(m)
    if bev: b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = 4; b.limit_method = 'ANGLE'
    for p in o.data.polygons: p.use_smooth = bool(bev)
    if bev: o.modifiers.new('n', 'WEIGHTED_NORMAL')
    return o
def box(x0, x1, y0, y1, z0, z1, m, bev=0):
    x0, x1 = sorted((fx(x0), fx(x1))); bpy.ops.mesh.primitive_cube_add(size=1, location=((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)); o = bpy.context.object; o.scale = (x1 - x0, y1 - y0, z1 - z0); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); return put(o, m, bev)
def lathe(prof, at, m, sx=1, sy=1, n=48):
    v, f = [], []
    for z, r in prof: v += [(r * math.cos(2 * math.pi * i / n) * sx, r * math.sin(2 * math.pi * i / n) * sy, z) for i in range(n)]
    for k in range(len(prof) - 1): f += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    me = bpy.data.meshes.new('l'); me.from_pydata(v, [], f); o = bpy.data.objects.new('l', me); bpy.context.collection.objects.link(o); o.location = (fx(at[0]), at[1], at[2]); put(o, m)
    for p in me.polygons: p.use_smooth = True
    return o
def tube(ps, r, m, closed=False):
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 5
    s = c.splines.new('POLY'); s.points.add(len(ps) - 1); s.use_cyclic_u = closed
    for p, q in zip(s.points, ps): p.co = (fx(q[0]), q[1], q[2], 1)
    c.use_fill_caps = True; o = bpy.data.objects.new('t', c); bpy.context.collection.objects.link(o); c.materials.append(m); return o
def light(x, y, z, c, e, r=5):
    l = bpy.data.lights.new('p', 'POINT'); l.color = c; l.energy = e; l.shadow_soft_size = r; o = bpy.data.objects.new('p', l); o.location = (fx(x), y, z); bpy.context.collection.objects.link(o); o.visible_glossy = False; o.visible_camera = False
def arc(cx, cz, r, a0, a1, n=12): return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cz + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
G = {'W': [[(0, 1), (.22, 0), (.5, .7), (.78, 0), (1, 1)]], 'A': [[(0, 0), (.42, 1), (.84, 0)], [(.16, .36), (.68, .36)]], 'S': [arc(.36, .74, .26, 40, 270) + arc(.36, .24, .24, 90, -140)], 'H': [[(0, 0), (0, 1)], [(.7, 0), (.7, 1)], [(0, .52), (.7, .52)]],
     'Y': [[(0, 1), (.38, .48), (.76, 1)], [(.38, .48), (.38, 0)]], 'O': [[(.4 + .4 * math.cos(a), .5 + .5 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 29)]], 'U': [[(0, 1), (0, .33)] + arc(.35, .35, .35, 180, 360) + [(.7, 1)]],
     'R': [[(0, 0), (0, 1), (.4, 1)] + arc(.4, .75, .25, 90, -90) + [(0, .5)], [(.36, .5), (.7, 0)]], 'N': [[(0, 0), (0, 1), (.7, 0), (.7, 1)]], 'D': [[(0, 0), (0, 1), (.25, 1)] + arc(.25, .5, .5, 90, -90) + [(0, 0)]]}
def neon(s, x, y, z, h, m, d):                               # a word on a wall that faces +x, read along -y..  d: +1 or -1, the way it reads along y
    w = lambda c: (max(p[0] for q in G[c] for p in q) + .28) * h if c != ' ' else .5 * h
    t = sum(w(c) for c in s) - .28 * h; at = -t / 2
    for c in s:
        for q in G.get(c, []): tube([(x, y + d * (at + p[0] * h), z + p[1] * h) for p in q], h * .055, m)
        at += w(c)
def md3(f, skin, x, y, z, ang):
    d = open(A + 'models/rsqas/' + f, 'rb').read(); so = struct.unpack_from('<i', d, 100)[0]; ns = struct.unpack_from('<i', d, 84)[0]; mt = mat('m_' + skin, (1, 1, 1), .5, img=A + 'models/rsqas/' + skin)
    for _ in range(ns):
        _, nf, _, nv, nt, ot, _, os_, ox, e = struct.unpack_from('<10i', d, so + 68); T = np.frombuffer(d, '<i4', nt * 3, so + ot).reshape(-1, 3); uv = np.frombuffer(d, '<f4', nv * 2, so + os_).reshape(-1, 2); v = np.frombuffer(d, '<i2', nv * 4, so + ox).reshape(-1, 4)[:, :3] / 64.
        me = bpy.data.meshes.new(f); me.from_pydata([(a, b, c * 1.2) for a, b, c in v.tolist()], [], T.tolist()); u = me.uv_layers.new()
        for l in me.loops: u.data[l.index].uv = (uv[l.vertex_index][0], 1 - uv[l.vertex_index][1])
        o = bpy.data.objects.new(f, me); bpy.context.collection.objects.link(o); o.location = (fx(x), y, z); o.rotation_euler = (0, 0, math.radians(180 - ang if FLIP[0] else ang)); me.materials.append(mt); so += e
def sprite(png, x, y, z, h, cam):
    from PIL import Image
    w, hh = Image.open(png).size; k = h / hh; a = math.atan2(cam[1] - y, cam[0] - x); r = (-math.sin(a), math.cos(a)); W = w * k / 2
    me = bpy.data.meshes.new('s'); me.from_pydata([(x - r[0] * W, y - r[1] * W, z), (x + r[0] * W, y + r[1] * W, z), (x + r[0] * W, y + r[1] * W, z + h), (x - r[0] * W, y - r[1] * W, z + h)], [], [(0, 1, 2, 3)]); u = me.uv_layers.new()
    for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))): u.data[i].uv = q
    o = bpy.data.objects.new('s', me); bpy.context.collection.objects.link(o); me.materials.append(mat('sp', (1, 1, 1), .9, img=png, alpha=True))

H = 128 * 1.2                                                # the ceiling
def toilet(x, y):                                            # its back to -y
    lathe([(0, 7), (1, 7.2), (7, 5.6), (11, 6.2), (16, 8.6), (18, 9.2), (18.6, 9.0), (18.6, 7.4), (17, 7.0), (12, 4.0), (11.5, 0)], (x, y + 15, 0), PORC, .92, 1.25); lathe([(0, 5.2), (.05, 0)], (x, y + 15, 14.6), WATER, .92, 1.25)
    box(x - 5, x + 5, y + 2, y + 12, 0, 17, PORC, 2)
    lathe([(0, 9.4), (.9, 9.6), (1.3, 9.0), (1.3, 6.8), (.6, 6.5), (0, 6.6)], (x, y + 15, 18.7), WOOD, .92, 1.25); o = lathe([(0, 9.4), (.8, 9.6), (1.3, 9.0), (1.5, 0)], (x, y + 6, 32), WOOD, .92, 1.25); o.rotation_euler = (math.radians(82), 0, 0); o.location = (fx(x), y + 7.6, 31.5)
    box(x - 11, x + 11, y, y + 7.5, 22, 42, PORC, 1.6); box(x - 11.6, x + 11.6, y - .2, y + 8.1, 42, 44, PORC, .8); lathe([(0, 1.9), (.8, 1.8), (1, 0)], (x, y + 4, 44), BRASS)
def sink(x, y):                                              # against +y, in the counter
    lathe([(0, 11.5), (.8, 12), (1.0, 11.2), (-1, 10.2), (-5, 7), (-6.5, 1.2), (-6.6, 0)], (x, y - 11, 41), PORC, 1.15, .82); lathe([(0, 1.3), (.3, 1.2), (.35, 0)], (x, y - 11, 34.6), BRASS)
    tube([(x, y - 2.4, 41), (x, y - 2.4, 50)] + [(x, y - 5.4 + q, 50 + r) for q, r in arc(0, 0, 3, 0, 180, 10)] + [(x, y - 8.4, 47.6)], .8, BRASS)
    for k in (-5, 5): lathe([(0, 1.3), (.6, 1.3), (1, .6), (3, .6), (3.2, 0)], (x + k, y - 2.6, 41), BRASS); tube([(x + k - 2, y - 2.6, 43.6), (x + k + 2, y - 2.6, 43.6)], .45, BRASS); tube([(x + k, y - 4.6, 43.6), (x + k, y - .8, 43.6)], .45, BRASS)
    lathe([(0, 1.9), (4.6, 1.9), (5.4, .8), (6.4, .7), (6.5, 0)], (x + 17, y - 6, 41), TOWEL2)            # soap
X0, X1, Y0, Y1 = -308, -120, -490, -284                       # E's walls
D0, D1 = -360, -304                                           # its door, along y, in the west wall
def room():
    def wall(x0, x1, y0, y1, z0=0, z1=H):
        for a, b, m in ((0, 7, STONE), (7, 62, TEAL), (62, 66, BRASS), (66, 118, CREAM), (118, H + 1, PLUM)):
            if max(a, z0) < min(b, z1): box(x0, x1, y0, y1, max(a, z0), min(b, z1), m)
    box(X0 - 14, X1 + 14, Y0 - 14, Y1 + 14, -2, 0, FLOOR); box(X0 - 14, X1 + 14, Y0 - 14, Y1 + 14, H, H + 2, PLUM)
    wall(X0 - 14, X1 + 14, Y1, Y1 + 14); wall(X0 - 14, X1 + 14, Y0 - 14, Y0); wall(X1, X1 + 14, Y0, Y1); wall(X0 - 8, X0, Y0, D0); wall(X0 - 8, X0, D1, Y1); wall(X0 - 8, X0, D0, D1, 92, H)
    for y in (D0, D1): box(X0 - 9, X0 + 1, y - 1.5, y + 1.5, 0, 93, BRASS, .4)
    box(X0 - 9, X0 + 1, D0 - 1.5, D1 + 1.5, 91, 94, BRASS, .4)
    # a cove of warm light all round
    q = [(X0 + 5, Y0 + 5, H - 9), (X1 - 5, Y0 + 5, H - 9), (X1 - 5, Y1 - 5, H - 9), (X0 + 5, Y1 - 5, H - 9)]; tube(q, .9, WARM, True)
    for (ax, ay, _), (bx, by, _) in zip(q, q[1:] + q[:1]): box(min(ax, bx) - 5 if ax != bx else min(ax, ax) - 5, max(ax, bx) + 5 if ax != bx else ax + 5, (min(ay, by) - 5) if ay != by else ay - 5, (max(ay, by) + 5) if ay != by else ay + 5, H - 14, H - 12, WOOD, .5)
    # sinks and the mirror, on the north wall
    a, b = -282, -146; box(a, b, Y1 - 24, Y1, 36, 41, STONE, 1); box(a + 3, b - 3, Y1 - 20, Y1, 12, 36, WOOD, 1); box(a + 2, b - 2, Y1 - 21, Y1 - 20, 23, 24, BRASS)
    for x in (-248, -180): sink(x, Y1)
    box(a, b, Y1 - 1.6, Y1 - .4, 52, 106, BRASS, 1.2); box(a + 2, b - 2, Y1 - 1.9, Y1 - 1.5, 54, 104, MIRROR)
    for x in (a - 6, (a + b) / 2, b + 6): lathe([(0, 0), (0, 3.2), (1, 4.4), (8, 4.4), (11, 2.4), (11.5, 0)], (x, Y1 - 6, 78), WARM, 1, 1, 32) if x != (a + b) / 2 else None; light(x, Y1 - 16, 84, (1, .74, .48), 26000 if x != (a + b) / 2 else 0)
    # three stalls on the south wall
    n, w = 3, 56; s0 = X1 - n * w
    for i in range(n + 1): box(s0 + i * w - 1.2, s0 + i * w + 1.2, Y0, Y0 + 66, 9, 88, WOOD, .5); lathe([(0, 1.6), (.8, 1.6), (1.2, .8), (9, .8)], (s0 + i * w, Y0 + 63, 0), BRASS)
    tube([(s0, Y0 + 66, 90), (X1, Y0 + 66, 90)], 1, BRASS)
    for i in range(n):
        x = s0 + i * w; toilet(x + w / 2, Y0); lathe([(-2.6, 0), (-2.6, 2.3), (2.6, 2.3), (2.6, 0)], (x + w - 6, Y0 + 26, 32), TOWEL).rotation_euler = (0, math.radians(90), 0)
        ang = (82, 6, 0)[i]; L = 40; box(x + 1, x + 7, Y0 + 64.8, Y0 + 67, 9, 88, WOOD, .4); box(x + 47, x + w - 1, Y0 + 64.8, Y0 + 67, 9, 88, WOOD, .4)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0)); o = bpy.context.object; sg = -1 if FLIP[0] else 1
        for v in o.data.vertices: v.co = ((v.co.x + .5) * L * sg, v.co.y * 2, v.co.z * 79)
        o.location = (fx(x + 7), Y0 + 66, 48.5); o.rotation_euler = (0, 0, math.radians(-ang * sg)); put(o, WOOD, .5)
        c, d = math.cos(math.radians(ang)), math.sin(math.radians(ang)); lathe([(0, 1.7), (.6, 1.7), (1.4, 1.2), (1.8, 0)], (x + 7 + 35 * c + 1.4 * d, Y0 + 66 - 35 * d + 1.4 * c, 48), BRASS).rotation_euler = (math.radians(-90), 0, 0)
    # to sit on, by the east wall, and something green
    box(X1 - 22, X1 - 3, -392, -324, 14, 21, VELV, 3); box(X1 - 20, X1 - 5, -389, -327, 0, 14, WOOD, 1)
    md3('monstera.md3', 'monstera.jpg', X1 - 20, -302, 0, 200); md3('snake.md3', 'snake.jpg', X0 + 16, Y0 + 86, 0, 30)
    # WASH YOUR HANDS: over the door, on the inside
    neon('WASH', X0 + 3, (D0 + D1) / 2, 121, 13, PINK, 1); neon('YOUR HANDS', X0 + 3, (D0 + D1) / 2, 105, 10, CYAN, 1)
    light(X0 + 14, (D0 + D1) / 2, 118, (1, .35, .75), 9000, 12); light(-214, -390, H - 22, (1, .80, .58), 60000, 20)
def way(cam):
    box(-428, -316, -424, -270, -2, 0, FLOOR); box(-428, -316, -430, -256, H, H + 2, PLUM)
    for a, b, m in ((0, 7, STONE), (7, 62, TEAL), (62, 66, BRASS), (66, 118, CREAM), (118, H, PLUM)):
        box(-428, -316, -430, -420, a, b, m)
        for x0, x1 in ((-430, -420.1), (-323.9, -314)):
            for y0, y1 in ((-430, D0), (D1, -270)): box(x0, x1, y0, y1, a, b, m)
            if b > 92: box(x0, x1, D0, D1, max(a, 92), b, m)
    # the attendant's counter, towels rolled and folded, a bowl for tips
    box(-408, -336, -396, -380, 0, 34, WOOD, 1); box(-411, -333, -398, -377, 34, 37, STONE, 1); box(-404, -340, -380, -379.4, 6, 28, VELV, .5); tube([(-408, -377.6, 32), (-336, -377.6, 32)], .5, WARM)
    for i in range(5):
        for k in range(3): box(-404 + (i > 2) * 38 + (i % 3) * .0, -386 + (i > 2) * 38, -394, -382, 37 + (i % 3) * 3.3 + 0 * k, 40 + (i % 3) * 3.3, TOWEL if i % 2 else TOWEL2, 1.4) if k == 0 else None
    for i in range(4): o = lathe([(-7, 0), (-7, 2.6), (7, 2.6), (7, 0)], (-377 + i * 5.4, -389, 39.8), (TOWEL, TOWEL2)[i % 2], n=24); o.rotation_euler = (math.radians(90), 0, 0)
    lathe([(0, 3), (.6, 3.2), (3, 6), (3.4, 5.8), (1, 3), (.8, 0)], (-346, -386, 37), BRASS)
    for x in (-414, -330): lathe([(0, 0), (0, 3.2), (1, 4.4), (8, 4.4), (11, 2.4), (11.5, 0)], (x, -414, 80), WARM, 1, 1, 32)
    light(-372, -392, 112, (1, .76, .5), 30000, 8); light(-372, -330, H - 20, (1, .78, .55), 26000, 12)
    if os.path.exists('/tmp/v/att.png'): sprite('/tmp/v/att.png', -372, -407, 6, 78, cam)
    # the break room's wall, with the way in, and what stands there now
    b0, b1 = -404, -340; T = lambda *a: box(*a)
    for x0, x1 in ((-520, b0), (b1, -120)): T(x0, x1, -272, -256, 0, 118, PLUM); T(x0, x1, -258, -254, 117, 137, VIO)
    T(b0, b1, -272, -256, 112, 118, PLUM); T(-520, -120, -272, -256, 137, 270, PLUM); T(b0, b1, -258, -254, 117, 137, VIO); T(-520, -120, -256, 60, -2, 0, CARPET); tube([(b0 - 1, -255, 0), (b0 - 1, -255, 113), (b1 + 1, -255, 113), (b1 + 1, -255, 0)], 1.1, BRASS)
    md3('monstera.md3', 'monstera.jpg', -430, -232, 0, 60); md3('snake.md3', 'snake.jpg', -318, -238, 0, 0); md3('couch.md3', 'couch.jpg', -222, -240, 0, 0); md3('arc.md3', 'arc.jpg', -176, -250, 0, 0)
    light(-372, -90, 150, (.65, .5, 1), 200000, 20); light(-300, -190, 90, (.8, .5, 1), 40000, 20)
what, out = sys.argv[1:3]; spp = int(sys.argv[3]) if len(sys.argv) > 3 else 64; W = int(sys.argv[4]) if len(sys.argv) > 4 else 1280
C = {'door': ((-372, -118, 50), (-372, -400, 56), 62), 'in': ((-292, -318, 52), (-226, -430, 44), 84), 'sinks': ((-214, -404, 50), (-214, -284, 62), 88), 'out': ((-168, -346, 50), (-308, -334, 74), 76), 'top': None}[what]
room(); FLIP[0] = True; room(); FLIP[0] = False; way((C or ((-372, -118, 50),))[0])
S.render.engine = 'CYCLES'; S.cycles.samples = spp; S.cycles.use_denoising = True; S.cycles.max_bounces = 6; S.cycles.device = 'CPU'; S.world = bpy.data.worlds.new('w'); S.world.use_nodes = True; S.world.node_tree.nodes['Background'].inputs[0].default_value = (.01, .008, .015, 1)
import mathutils
c = bpy.data.cameras.new('c'); c.clip_end = 5000; c.clip_start = 1; o = bpy.data.objects.new('c', c); bpy.context.collection.objects.link(o); S.camera = o
if C: o.location = C[0]; o.rotation_euler = (mathutils.Vector(C[1]) - mathutils.Vector(C[0])).to_track_quat('-Z', 'Y').to_euler(); c.angle = math.radians(C[2]); S.render.resolution_y = W * 9 // 16
else:
    for q in list(bpy.data.objects):
        if q.type in ('MESH', 'CURVE') and max((q.matrix_world @ mathutils.Vector(b)).z for b in q.bound_box) > 122 and min((q.matrix_world @ mathutils.Vector(b)).z for b in q.bound_box) > 60: bpy.data.objects.remove(q)
    c.type = 'ORTHO'; c.ortho_scale = 560; o.location = (-372, -300, 1000); c.clip_start = 1000 - 100; S.render.resolution_y = W * 9 // 16; S.world.node_tree.nodes['Background'].inputs[0].default_value = (.5, .48, .5, 1)
S.render.resolution_x = W; S.view_settings.view_transform = 'AgX'; S.view_settings.look = 'AgX - Medium High Contrast'; S.view_settings.exposure = float(os.environ.get('EXP', 0)); S.render.filepath = out; bpy.ops.render.render(write_still=True)
