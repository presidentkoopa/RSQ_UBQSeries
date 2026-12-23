#!/usr/bin/env python3
"""TOOL ONLY. SMALL STUFF EVERYWHERE (owner 2026-12-23 13:52: "more detail, more cute, more life"; 14:27: "i love all your ideas"): coasters, wet rings, popcorn,
picture frames, bowling shoes on their rack, chalk dust, coats on hooks. Needs Blender's python.
    clutter.py [names...]      models/rsqas/clutter/*.md3 and their skins, graphics/rsqas/clutter/*.png, ArcadeSystems/MODELDEF.clutter (the last always whole)
Who stands where, and what a hand does with it: zscript/rsqas/clutter.zs. How a model is baked and written is dressing.py's (its first half is run here).
Measures are true ones, 33.6 to a meter both ways. What tips or turns over keeps them (CORRECTPIXELSTRETCH); what only stands is written 1.2 times lower.
What hangs on a wall looks along +x, its nail or hook the origin; a shoe's toe is +x, the middle of its sole the origin."""
import os, sys, math, glob
HERE = os.path.dirname(os.path.abspath(__file__)); ASK = sys.argv[1:]
_s = open(os.path.join(HERE, 'dressing.py'), encoding='utf8').read().split('# ---- THE FAN.')[0]; sys.argv = ['dressing.py', '', '']; __file__ = os.path.join(HERE, 'dressing.py'); exec(compile(_s, 'dressing.py', 'exec'))
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import struct, zlib
OUT = os.path.join(MOD, 'models', 'rsqas', 'clutter'); PICS = os.path.join(MOD, 'graphics', 'rsqas', 'clutter'); RENDERS = os.path.join(HERE, '..', '..', '..', 'design', 'arcade_systems', 'renders'); TMP = '/tmp/clutter_forge'
[os.makedirs(d, exist_ok=True) for d in (OUT, PICS, TMP)]
want = lambda n: not ASK or n in ASK
DEF = ['// Written by tools/arcade/forge/clutter.py: coasters, popcorn, picture frames, bowling shoes, coats (zscript/rsqas/clutter.zs)']
VIO, PNK, CYA, AMB = (.40, .26, 1.), (1., .16, .55), (.10, .85, 1.), (1., .55, .14)


# ---- WHAT THE GAME IS TOLD OF THEM
def model(cls, md3, *skins, tip=True, frames=1):
    s = ['\tSkin 0 "%s"' % skins[0]] if len(skins) == 1 else ['\tSurfaceSkin 0 %d "%s"' % (i, k) for i, k in enumerate(skins)]
    DEF.extend(['Model %s' % cls, '{', '\tPath "models/rsqas/clutter"', '\tModel 0 "%s.md3"' % md3] + s + (['\tUSEACTORPITCH', '\tUSEACTORROLL', '\tCORRECTPIXELSTRETCH'] if tip else []) + ['\tDONTCULLBACKFACES'] + ['\tFrameIndex BAL1 %s 0 %d' % (chr(65 + i), i) for i in range(frames)] + ['}'])


# ---- PIECES
sm = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def box(x0, x1, y0, y1, z0, z1):
    return [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
BOXF = box(0, 1, 0, 1, 0, 1)[1]
def turned(p, R=None, at=(0, 0, 0)): v = np.array(p[0], float); v = v @ np.array(R).T if R is not None else v; return v + at, p[1]
def rot(ax, deg): c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); return np.array({'x': ((1, 0, 0), (0, c, -s), (0, s, c)), 'y': ((c, 0, s), (0, 1, 0), (-s, 0, c)), 'z': ((c, -s, 0), (s, c, 0), (0, 0, 1))}[ax])
def loft(R, close=True, caps=(True, True)):
    n = len(R[0]); V = [tuple(p) for r in R for p in r]; m = n if close else n - 1; F = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(R) - 1) for k in range(m)]
    if caps[0]: F.append(tuple(range(n))[::-1])
    if caps[1]: F.append(tuple(range((len(R) - 1) * n, len(R) * n)))
    return V, F


def flip(p): return (p[0], [tuple(f)[::-1] for f in p[1]], *p[2:])
_join = join
def join(*ps):                                  # a piece that is shut all round looks outward, however it was wound: a bake from inside is black
    out = []
    for p in ps:
        n = {}; [n.__setitem__((a, b), n.get((a, b), 0) + 1) for f in p[1] for a, b in zip(f, tuple(f[1:]) + (f[0],))]
        if all((b, a) in n for a, b in n):
            v = np.array(p[0], float); v = v - v.mean(0); vol = sum(float(np.dot(v[f[0]], np.cross(v[f[i]], v[f[i + 1]]))) for f in p[1] for i in range(1, len(f) - 1)); p = flip(p) if vol < 0 else p
        out.append(p)
    return _join(*out)


def decal(m, path, u, v, d, fac=1.):
    """a picture laid on a material: u and v are (x, y, z, plus) and run 0..1 over it, only where the surface looks along d"""
    t = m.node_tree; b = t.nodes['Principled BSDF']; N = t.nodes.new; L = t.links.new; c = N('ShaderNodeTexCoord'); g = N('ShaderNodeNewGeometry')
    def dot(k, src):
        q = N('ShaderNodeVectorMath'); q.operation = 'DOT_PRODUCT'; q.inputs[1].default_value = k[:3]; L(src, q.inputs[0]); a = N('ShaderNodeMath'); a.operation = 'ADD'; a.inputs[1].default_value = k[3]; L(q.outputs['Value'], a.inputs[0]); return a.outputs[0]
    x = N('ShaderNodeCombineXYZ'); L(dot(u, c.outputs['Object']), x.inputs[0]); L(dot(v, c.outputs['Object']), x.inputs[1]); i = N('ShaderNodeTexImage'); i.image = bpy.data.images.load(path); i.extension = 'CLIP'; L(x.outputs[0], i.inputs['Vector'])
    s = N('ShaderNodeMath'); s.operation = 'GREATER_THAN'; s.inputs[1].default_value = .0; L(dot((*d, -.45), g.outputs['Normal']), s.inputs[0]); f = N('ShaderNodeMath'); f.operation = 'MULTIPLY'; L(s.outputs[0], f.inputs[0]); L(i.outputs['Alpha'], f.inputs[1]); h = N('ShaderNodeMath'); h.operation = 'MULTIPLY'; h.inputs[1].default_value = fac; L(f.outputs[0], h.inputs[0])
    q = N('ShaderNodeMix'); q.data_type = 'RGBA'; A = [k for k in q.inputs if k.name == 'A' and k.type == 'RGBA'][0]; B = [k for k in q.inputs if k.name == 'B' and k.type == 'RGBA'][0]; O = [k for k in q.outputs if k.type == 'RGBA'][0]; L(h.outputs[0], q.inputs[0]); src = b.inputs['Base Color']
    if src.is_linked: L(src.links[0].from_socket, A)
    else: A.default_value = src.default_value
    L(i.outputs['Color'], B); L(O, src); return m


def light(kind='room'):                         # the rooms' own: warm from the lamps above, violet from the tubes
    for q in [o for o in bpy.data.objects if o.type == 'LIGHT']: bpy.data.objects.remove(q)
    if kind == 'room': world((.50, .46, .60), .85); lamp((14, -16, 34), (1, .84, .66), 9000, 5); lamp((16, 20, 6), (.55, .42, 1.), 4200, 5)
    if kind == 'small': world((.52, .48, .60), .9); lamp((5, -6, 12), (1, .84, .66), 900, 2); lamp((-7, 7, 4), (.55, .42, 1.), 380, 2)
    if kind == 'wall': world((.42, .38, .56), .75); lamp((36, -14, 26), (1, .82, .62), 26000, 7); lamp((16, 34, 20), (.50, .36, 1.), 15000, 6); lamp((14, -36, -40), (.45, .35, .9), 7000, 6)


def finish(name, size, stand=False, jq=90, samples=48, tris=None, keep=False):
    """the one object there is: baked, written, gone"""
    o = [q for q in bpy.data.objects if q.type == 'MESH'][0]
    if tris: slim(o, tris)
    bake(o, name, size, samples); f = os.path.join(OUT, name); Image.open(f + '.png').convert('RGB').save(f + '.jpg', quality=jq); os.remove(f + '.png')
    if keep: return o
    n = save(o, name, (lambda P: P / (1, 1, TALL)) if stand else None); clean(); return n


# ---- COASTERS: cork under, black card on top, a neon ring and a figure printed on it, soaked and rubbed. Three
def coasters():
    for k, hue in enumerate((PNK, CYA, AMB)):
        model('RSQAS_ClutCoaster%d' % k, 'coaster', 'coaster%d.jpg' % k)
        if not want('coasters'): continue
        n = 512; im = Image.new('RGB', (n, n), (17, 15, 24)); d = ImageDraw.Draw(im); c = n / 2; col = tuple(int(255 * (.25 + .75 * v)) for v in hue); P = lambda r, a: (c + r * math.cos(math.radians(a)), c + r * math.sin(math.radians(a)))
        d.ellipse((c - 224, c - 224, c + 224, c + 224), outline=col, width=11); d.ellipse((c - 196, c - 196, c + 196, c + 196), outline=tuple(v // 3 for v in col), width=4)
        if k == 0: [d.line([P(184, a), P(184, a + 144)], fill=col, width=9) for a in range(-90, 270, 72)]
        elif k == 1: [d.polygon([P(60 + 40 * (i % 2), i * 30 - 90 - 7), P(180, i * 30 - 90), P(60 + 40 * (i % 2), i * 30 - 90 + 7)], fill=col) for i in range(12)]; d.ellipse((c - 40, c - 40, c + 40, c + 40), outline=col, width=10)
        else: [d.arc((c - r, c - r, c + r, c + r), a, a + 250, fill=col, width=12) for r, a in ((160, 0), (118, 130), (76, 260), (36, 30))]
        r = np.random.RandomState(k + 3); up = lambda g: np.asarray(Image.fromarray((r.rand(g, g) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)).astype(float) / 255; a = np.asarray(im).astype(float); nz, fine = up(24), up(170)
        yy, xx = np.mgrid[:n, :n]; worn = np.clip((nz * .65 + fine * .35 - .60) * 7, 0, 1)[..., None]; a = a * (1 - worn * .75) + np.array((104, 84, 62)) * worn * .75
        for q in range(3): x, y, rr = r.uniform(170, 340), r.uniform(170, 340), r.uniform(120, 150); g = np.exp(-((np.hypot(xx - x, yy - y) - rr) / 7) ** 2) * np.clip(nz * 1.7 - .3, 0, 1); a = a * (1 - .5 * g[..., None]) + np.array((66, 40, 26)) * .5 * g[..., None]
        f = TMP + '/coaster%d.png' % k; Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f)
        cork = mat('cork', (.42, .25, .12), .95, dirt=(.16, .085, .035), scale=4.); card = decal(mat('card', (.03, .025, .04), .5), f, (.2, 0, 0, .5), (0, .2, 0, .5), (0, 0, 1))
        v1, f1 = lathe([(0, 0), (2.2, 0), (2.36, .05), (2.42, .15), (2.40, .24)], 26); v2, f2 = lathe([(2.40, .24), (2.34, .31), (2.2, .33), (0, .33)], 26); w = np.array(v2)
        V, F, I = join((v1, f1, 0), (w, f2, 1)); obj('coaster', V, F, [cork, card], I); light('small'); finish('coaster', 256, samples=64); os.replace(OUT + '/coaster.jpg', OUT + '/coaster%d.jpg' % k)


# ---- WHAT LIES FLAT: the rings a wet glass leaves, and blue chalk
def flat(a, rgb, name):                         # alpha and color, its actor in its middle (grAb)
    n = a.shape[0]; im = np.dstack([np.broadcast_to(np.asarray(rgb, float), a.shape + (3,)), np.clip(a, 0, 1) * 255]); f = os.path.join(PICS, name + '.png'); Image.fromarray(np.clip(im, 0, 255).astype(np.uint8), 'RGBA').save(f, optimize=True)
    d = open(f, 'rb').read(); c = b'grAb' + struct.pack('>ii', n // 2, n // 2); open(f, 'wb').write(d[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + d[33:])
def cloud(n, cells, seed):
    r = np.random.RandomState(seed); o = 0
    for k in range(4): m = cells * 2 ** k + 1; o = o + np.asarray(Image.fromarray((r.rand(m, m) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)) / 255. * .5 ** (k + 1)
    return o / .9375
def flats():
    n = 128; yy, xx = np.mgrid[:n, :n] - n / 2 + .5
    def ring(cx, cy, r, w, wet, seed):          # wet: a bright inner edge and a dark one, all round; dry: only a broken line of it is left. -> alpha, light
        q = np.hypot(xx - cx, yy - cy) + 1.6 * (cloud(n, 5, seed) - .5); c = cloud(n, 6, seed + 9); g = np.exp(-((q - r) / w) ** 2); hole = np.clip((c - (.10 if wet else .47)) * (9 if wet else 6), 0, 1); a = g * hole * (.62 if wet else .40)
        film = np.clip(1 - q / r, 0, 1) ** .5 * (.10 if wet else 0) * (q < r); ang = np.arctan2(yy - cy, xx - cx); shine = np.exp(-((q - r + w * .5) / (w * .38)) ** 2) * np.clip(np.cos(ang - 2.2), 0, 1) ** 2 * (1. if wet else .15); return np.maximum(a, film) + shine * .55, np.clip(shine, 0, 1)
    sets = [[(0, 0, 47, 4.2, 1, 1)], [(0, 0, 47, 3.2, 0, 2)], [(-13, 6, 39, 3.6, 1, 3), (16, -9, 39, 3.0, 0, 4)], [(-14, -12, 36, 2.8, 0, 5), (12, -10, 36, 3.2, 1, 6), (0, 15, 36, 2.6, 0, 7)]]
    for k, S in enumerate(sets):
        A = np.zeros((n, n)); H = np.zeros((n, n))
        for s in S: a, h = ring(*s); A = 1 - (1 - A) * (1 - np.clip(a, 0, 1)); H = np.maximum(H, h)
        r = np.random.RandomState(k + 40)
        for _ in range((5, 2, 4, 3)[k]): x, y, q = r.uniform(-54, 54), r.uniform(-54, 54), r.uniform(1.3, 3.0); m = np.clip(q + .5 - np.hypot(xx - x, yy - y), 0, 1); A = np.maximum(A, m * .5); H = np.maximum(H, np.clip(q * .4 + .5 - np.hypot(xx - x + q * .3, yy - y + q * .3), 0, 1))
        H = H[..., None]; flat(A, np.array((74, 58, 66)) * (1 - H) + np.array((236, 232, 255)) * H, 'RQCLRNG%d' % k)
    for k, S in enumerate(sets[:2]):            # on a table of dark glass a ring is a pale one
        a, h = ring(*S[0]); h = h[..., None]; flat(a * .75, np.array((150, 146, 176)) * (1 - h) + 245 * h, 'RQCLPAL%d' % k)
    for k in range(3):                          # chalk: a thumb's smear, dust that fell, the square a cube has left
        c = cloud(n, 5, 60 + k); f = np.random.RandomState(70 + k).rand(n, n)
        if k == 0:
            hair = np.asarray(Image.fromarray((np.random.RandomState(5).rand(64, 8) * 255).astype(np.uint8)).resize((200, 200), Image.BICUBIC).rotate(68, Image.BICUBIC).crop((36, 36, 164, 164))) / 255.; q = np.hypot((xx * .92 + yy * .38) / 52, (yy * .92 - xx * .38) / 19); a = np.clip(1.15 - q, 0, 1) ** 1.1 * (c * .9 + .25) * (.45 + .55 * hair) * .85
        if k == 1: q = np.hypot(xx, yy) / 60; a = np.clip(1 - q, 0, 1) ** 1.5 * (np.clip(c * 2.4 - .85, 0, 1) * .55 + (f > .93) * .6); a = np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7))) / 255.
        if k == 2: s = np.maximum(abs(xx * .97 + yy * .26), abs(yy * .97 - xx * .26)); a = np.exp(-((s - 25) / 4.) ** 2) * (c + .2) * .8 + np.clip(1 - np.hypot(xx, yy) / 58, 0, 1) ** 2 * np.clip(c * 2 - .6, 0, 1) * .5
        flat(np.clip(a * 1.9, 0, .92), np.array((84, 158, 240)) * (.8 + .3 * c[..., None]), 'RQCLCHK%d' % k)
    q = np.hypot(xx, yy) / 62; flat(np.clip(1 - q, 0, 1) ** 1.3 * (cloud(n, 4, 81) * .8 + .15), np.array((92, 160, 236)), 'RQCLPUFF')


# ---- POPCORN. Three grains, each a knot of burst lobes with the brown hull still in it; everything else is these three laid out
def ico(sub): bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1); o = bpy.context.active_object; v = np.array([tuple(p.co) for p in o.data.vertices]); f = [tuple(p.vertices) for p in o.data.polygons]; bpy.data.objects.remove(o); return v, f
def grains(tr=(52, 56, 60), name='popcorn'):
    """[(P, N, T, U)] of the three; their skin is <name>.jpg"""
    r = np.random.RandomState(12); V, F, I = [], [], []; cream = mat('cream', (.95, .88, .68), .7, dirt=(.88, .55, .16), scale=1.7); hull = mat('hull', (.34, .13, .025), .4, dirt=(.60, .30, .06), scale=6.); sph, tri = ico(3)
    for k in range(3):
        n = 5 + k; c = r.normal(size=(n, 3)); c /= np.linalg.norm(c, axis=1)[:, None]; c *= r.uniform(.36, .56, n)[:, None]; R = r.uniform(.27, .40, n); d = sph @ c.T; e = R ** 2 - (c ** 2).sum(1) + d ** 2; far = np.where(e > 0, d + np.sqrt(np.maximum(e, 0)), .13); p = sph * np.maximum(far.max(1), .15)[:, None]; h = -c.sum(0); h /= np.linalg.norm(h)
        o = obj('g', p - p.mean(0), tri, [cream, hull], [1 if (sph[list(q)].mean(0) @ h) > .80 else 0 for q in tri]); slim(o, tr[k]); a = len(V); V += [tuple(np.array(tuple(q.co)) + (k * 6, 0, 0)) for q in o.data.vertices]; F += [tuple(a + i for i in q.vertices) for q in o.data.polygons]; I += [q.material_index for q in o.data.polygons]; bpy.data.objects.remove(o)
    obj(name, V, F, [cream, hull], I); world((.42, .39, .42), 1.); lamp((6, -9, 14), (1, .90, .74), 5200, 1.5); lamp((6, 9, 3), (.6, .5, 1), 700, 3); o = finish(name, 256, keep=True, samples=96); P, N, T, U = arrays(o); clean(); G = []
    for k in range(3): ids = np.nonzero(np.abs(P[:, 0] - k * 6) < 2.5)[0]; back = -np.ones(len(P), int); back[ids] = range(len(ids)); G.append((P[ids] - (k * 6, 0, 0), N[ids], back[T[np.isin(T[:, 0], ids)]], U[ids]))
    return G
def heap(G, places, r):                         # places: (x, y, z of its middle, size) -> one lot of arrays
    P, N, T, U = [], [], [], []; n = 0
    for x, y, z, s in places: p, q, t, u = G[r.randint(3)]; R = rot('z', r.uniform(0, 360)) @ rot('x', r.uniform(0, 360)) @ rot('y', r.uniform(0, 360)); P.append(p @ R.T * s + (x, y, z)); N.append(q @ R.T); T.append(t + n); U.append(u); n += len(p)
    return tuple(np.concatenate(a) for a in (P, N, T, U))


BUCK = (2.35, 3.35, 7.4)                        # a paper bucket: foot, mouth, height
def bucketmats(): return [mat('red', (.60, .035, .05), .55, dirt=(.36, .02, .035), scale=2.), mat('white', (.80, .74, .64), .6, dirt=(.58, .48, .36), scale=2.4), mat('inside', (.60, .50, .36), .8, dirt=(.42, .26, .08), scale=2.)]
def bucket(crush=0.):
    n = 32; r0, r1, h = BUCK; th = np.arange(n) * 2 * math.pi / n
    def rim(r, z): q = crush * np.exp(-((th - 1.4) / .55) ** 2) * (z / h) ** .7; return np.c_[r * np.cos(th) * (1 - q), r * np.sin(th) * (1 - q), np.full(n, float(z))]
    z = [0, .15, h * .3, h * .62, h * .92, h]; w = [r0 + (r1 - r0) * q / h for q in z]; V, F = loft([rim(a, b) for a, b in zip(w, z)], caps=(True, False)); I = [0 if (i % n) // 4 % 2 == 0 else 1 for i in range(len(F) - 1)] + [1]
    V2, F2 = loft([rim(a, b) for a, b in zip([w[5] - .07, w[4] - .07, w[2] - .07, w[1] - .17], [z[5], z[4], z[2], .35])], caps=(False, True)); e = rim(r1 + .03, h)
    A = join((V, F, 0), (V2, F2, 2), (*tube(np.r_[e, e[:1]], .12, 3), 1)); A[2][:len(I)] = I; return A


def popcorn():
    if want('popcorn'):
        G = grains((190, 200, 210), 'grain'); r = np.random.RandomState(21); one = G[1]          # (the ones that come into his hand are finer)
        write_md3(OUT + '/kernel.md3', 'kernel', [(one[0] * .80, one[1])], [('grain', np.arange(len(one[0])), one[2], one[3])])
        P, N, T, U = heap(G, [(.95 * math.cos(a) * q, .95 * math.sin(a) * q, z, .84) for a, q, z in ((0, 1, 0), (1.2, 1, .1), (2.5, .95, -.1), (3.8, 1, .05), (5.1, 1, 0), (.6, .55, .75), (2.8, .6, .8), (4.6, .5, .7), (1, .3, -.65), (0, .2, 1.35))], r); write_md3(OUT + '/handful.md3', 'handful', [(P, N)], [('grain', np.arange(len(P)), T, U)]); print('handful', len(T)); G = grains()
        # THE FULL ONE, on a table. Four frames: as it is, two handfuls down, nearly gone, gone
        V, F, I = bucket(); obj('bucket', V, F, bucketmats(), I); light('small'); o = finish('bucket', 512, keep=True, samples=64); BP, BN, BT, BU = arrays(o); clean(); r = np.random.RandomState(4); pl = []
        for ring, (q, z, n) in enumerate(((2.45, 6.75, 11), (2.0, 7.35, 9), (1.15, 7.95, 6), (.2, 8.45, 2))): pl += [(q * math.cos(2 * math.pi * (i + ring * .4) / n), q * math.sin(2 * math.pi * (i + ring * .4) / n), z + r.uniform(-.2, .2), 1.0) for i in range(n)]
        P, N, T, U = heap(G, pl, r); fr = []
        for down, sq in ((0, 1), (1.6, .94), (4.0, .82), (7.6, .60)): Q = P * (sq, sq, 1) - (0, 0, down); Q[:, 2] = np.maximum(Q[:, 2], .36) if down < 7 else .30; fr.append((np.r_[BP, Q] / (1, 1, TALL), np.r_[BN, N]))
        nb = len(BP); write_md3(OUT + '/bucket.md3', 'bucket', fr, [('bucket', np.arange(nb), BT, BU), ('popcorn', np.arange(nb, nb + len(P)), T, U)]); print('bucket', len(BT), '+', len(T))
        # THE ONE THAT WAS TIPPED: on its side, its mouth toward +x, dented, and what was in it
        V, F, I = bucket(.34); lean = 90 + math.degrees(math.atan((BUCK[1] - BUCK[0]) / BUCK[2])); v = np.array(V) @ rot('z', 200).T @ rot('y', lean).T; low = v[:, 2].min(); v[:, 2] -= low
        if abs(v[:4 * 32, 2].min()) > .3: print('the tipped one stands on', v[:, 2].min())
        obj('bucket', v, F, bucketmats(), I); light('small'); o = finish('tipped', 512, keep=True, samples=64); BP, BN, BT, BU = arrays(o); clean(); r = np.random.RandomState(33); pl = []; m = BP[:, 0].max()
        for i in range(7): a = r.uniform(-1, 1); pl.append((m - r.uniform(.6, 3.6), a * 1.7, .95 + .3 * a * a, .9))
        for i in range(10): pl.append((m + r.uniform(-.2, 1.8), r.uniform(-2.0, 2.0), r.choice((.40, .40, 1.05)), .9))
        for i in range(22): q = 2.0 + 15 * r.rand() ** 1.5; a = r.normal(0, .50); pl.append((m - 1 + q * math.cos(a), q * math.sin(a), .36, r.uniform(.72, .95)))
        P, N, T, U = heap(G, pl, r); P[:, 2] = np.maximum(P[:, 2], .03); nb = len(BP); write_md3(OUT + '/tipped.md3', 'tipped', [((np.r_[BP, P] - (m, 0, 0)) / (1, 1, TALL), np.r_[BN, N])], [('bucket', np.arange(nb), BT, BU), ('popcorn', np.arange(nb, nb + len(P)), T, U)]); print('tipped', len(BT), '+', len(T))
    model('RSQAS_ClutKernel', 'kernel', 'grain.jpg'); model('RSQAS_ClutHandful', 'handful', 'grain.jpg'); model('RSQAS_ClutBucket', 'bucket', 'bucket.jpg', 'popcorn.jpg', tip=False, frames=4); model('RSQAS_ClutTipped', 'tipped', 'tipped.jpg', 'popcorn.jpg', tip=False)


# ---- PICTURES IN FRAMES. Ours alone: out of design/arcade_systems/renders, printed as if long ago
SHOTS = [('arena_from_the_window', (.18, .36, .82, .93)), ('beacon_marine_slayer', 'marine'), ('pool_close', (.02, .10, .86, 1.)), ('bar', (.24, .28, .98, 1.)), ('neon_glassware', (.0, .05, 1., .95)), ('arena_from_the_stands', (.20, .30, .72, .98)), ('jukebox', (.22, .02, .84, .62)), ('beacon_marine_doomguy', 'marine'), ('lounge_2', (.0, .22, .72, 1.))]
def photo(k):
    n, cut = SHOTS[k]; im = Image.open(os.path.join(RENDERS, n + '.jpg')).convert('RGB'); W, H = im.size
    if cut == 'marine':                         # one figure of the sheet, large, before a wall of light
        c = W // 8; col, row = (1, 0) if 'slayer' in n else (4, 3); q = im.crop((col * c, row * c, col * c + c, row * c + c)); a = np.asarray(q).astype(float); bg = a[4:12, 4:12].mean((0, 1)); m = np.clip((np.abs(a - bg).sum(2) - 22) / 30, 0, 1); m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0))) / 255.; ys, xs = np.nonzero(m > .5); b = (max(0, xs.min() - 4), max(0, ys.min() - 4), min(c, xs.max() + 4), ys.min() + int((ys.max() - ys.min()) * .74))
        w, h = 512, 384; yy, xx = np.mgrid[:h, :w]; back = np.zeros((h, w, 3)) + 30; back += np.exp(-(((xx - 256) / 190.) ** 2 + ((yy - 170) / 170.) ** 2))[..., None] * 125 + (cloud(512, 5, k)[:h, :w, None] - .5) * 40
        s = (min(500, int((b[2] - b[0]) * 366 / (b[3] - b[1]))), 366); fg = np.asarray(q.crop(b).resize(s, Image.LANCZOS)).astype(float) * 1.25; mk = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).crop(b).resize(s, Image.LANCZOS))[..., None] / 255.; x = 256 - s[0] // 2; back[18:384, x:x + s[0]] = back[18:384, x:x + s[0]] * (1 - mk) + fg * mk; im = Image.fromarray(np.clip(back, 0, 255).astype(np.uint8))
    else:
        im = im.crop((int(cut[0] * W), int(cut[1] * H), int(cut[2] * W), int(cut[3] * H))); w, h = im.size; q = 4 / 3; im = im.crop((int((w - h * q) / 2), 0, int((w + h * q) / 2), h) if w > h * q else (0, int((h - w / q) / 2), w, int((h + w / q) / 2))).resize((512, 384), Image.LANCZOS)
    a = np.asarray(im).astype(float) / 255; g = a @ (.36, .50, .14); lo, hi = np.percentile(g, (2, 99.3)); g = np.clip((g - lo) / (hi - lo), 0, 1) ** .66; k2 = .30 if k % 3 else .42                       # some color is left in some
    sep = np.stack([.13 + .83 * g, .085 + .75 * g ** 1.08, .06 + .56 * g ** 1.22], -1); col = np.clip((a / np.maximum(a @ (.36, .50, .14), .04)[..., None]) * g[..., None], 0, 1); a = sep * (1 - k2) + col * k2 * np.array((1., .93, .78))
    yy, xx = np.mgrid[:384, :512]; v = np.clip(1.16 - .37 * (((xx - 256) / 256.) ** 2 + ((yy - 192) / 192.) ** 2), 0, 1)[..., None]; r = np.random.RandomState(k); a = a * v + r.normal(0, .028, (384, 512, 1)); st = np.clip(cloud(512, 3, k + 90)[:384] * 3.2 - 1.9, 0, 1)[..., None]; a = a * (1 - st * .28) + np.array((.55, .42, .24)) * st * .28
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for _ in range(9): x, y, L, t = r.uniform(0, 512), r.uniform(0, 384), r.uniform(12, 90), r.uniform(0, 6.28); d.line([(x, y), (x + L * math.cos(t), y + L * math.sin(t))], fill=(206, 186, 150), width=1)
    p = Image.new('RGB', (512, 384), (186, 168, 134)); p.paste(im.resize((484, 356), Image.LANCZOS), (14, 14)); return p.filter(ImageFilter.GaussianBlur(.5))
FW, FH = 25., 19.                               # a frame, true. Its origin is its own middle, on the wall
def frames():
    if want('frames'):
        dark = mat('dark', (.050, .047, .062), .42, .75, dirt=(.15, .070, .032), scale=1.1); edge = mat('edge', (.17, .165, .19), .3, .9, dirt=(.10, .055, .035), scale=2.); tubem = mat('tube', (.05, .03, .12), .3, emit=VIO, es=1.25); wire = mat('wire', (.40, .36, .30), .4, .8)
        def rect(g, x): return [(x, -FW / 2 + g, -FH / 2 + g), (x, FW / 2 - g, -FH / 2 + g), (x, FW / 2 - g, FH / 2 - g), (x, -FW / 2 + g, FH / 2 - g)]
        parts = [(*loft([rect(.25, .35), rect(0, .6), rect(0, 1.25), rect(.35, 1.55), rect(1.05, 1.62), rect(1.35, 1.32)], caps=(True, False)), 0), (*loft([rect(1.35, 1.32), rect(1.75, 1.28), rect(2.0, 1.05), rect(2.15, .72)], caps=(False, False)), 1)]
        q = rect(1.55, 1.40); parts += [(*tube([q[i], q[(i + 1) % 4]], .17, 6), 2) for i in range(4)]; disc = lathe([(.26, 0), (.26, .05), (.16, .20), (0, .20)], 7)
        for y in (-1, 1):
            for z in (-1, 1):                    # a plate over each corner, two screws in it
                yy, zz = y * (FW / 2 - 1.45), z * (FH / 2 - 1.45); parts.append((*box(1.45, 1.80, yy - 1.35, yy + 1.35, zz - .42 + z * .85, zz + .42 + z * .85), 1)); parts.append((*box(1.45, 1.88, yy - .42 + y * .85, yy + .42 + y * .85, zz - 1.35, zz + 1.35), 1)); parts += [(*turned(disc, rot('y', 90), (1.78, yy + a, zz + b)), 3) for a, b in ((-y * .85, z * .85), (y * .85, -z * .85))]
        nail = FH / 2 + 5.0; parts += [(*tube([(.5, -FW * .33, FH / 2 - .4), (.42, 0, nail), (.5, FW * .33, FH / 2 - .4)], .09, 4), 3), (*tube([(-.6, 0, nail - .05), (.9, 0, nail + .15)], .15, 6), 3), (*turned(lathe([(0, 0), (.34, 0), (.34, .12), (0, .16)], 8), rot('y', 90), (.9, 0, nail + .15)), 3)]
        V, F, I = join(*parts); obj('frame', V, F, [dark, edge, tubem, wire], I, False); light('wall'); o = finish('frame', 256, keep=True, samples=64); P, N, T, U = arrays(o); clean()
        y, z = FW / 2 - 2.05, FH / 2 - 2.05; Q = np.array([(.80, -y, -z), (.80, y, -z), (.80, y, z), (.80, -y, z)]); n = len(P)
        write_md3(OUT + '/frame.md3', 'frame', [(np.r_[P, Q], np.r_[N, [(1., 0, 0)] * 4])], [('frame', np.arange(n), T, U), ('photo', np.arange(n, n + 4), np.array([(0, 2, 1), (0, 3, 2)]), np.array([(0, 1), (1, 1), (1, 0), (0, 0)], float))]); print('frame', len(T) + 2, 'triangles')
        for k in range(len(SHOTS)): photo(k).resize((256, 192), Image.LANCZOS).save(OUT + '/photo%d.jpg' % k, quality=88)
    for k in range(len(SHOTS)): model('RSQAS_ClutFrame%d' % k, 'frame', 'frame.jpg', 'photo%d.jpg' % k)


# ---- BOWLING SHOES. Size, the two leathers. The last one is for hooves
SHOES = [('7', (.52, .05, .06), (.78, .70, .54)), ('8', (.05, .13, .42), (.78, .70, .54)), ('9', (.03, .27, .25), (.72, .62, .46)), ('10', (.30, .12, .045), (.74, .64, .46)), ('11', (.035, .032, .042), (.60, .075, .07)), ('12', (.24, .06, .38), (.70, .66, .58)), ('66', (.10, .028, .024), (.42, .17, .075))]
def shoe(k, side):
    hoof = k == 6; size, A, B = SHOES[k]; f = TMP + '/size%d.png' % k; im = Image.new('RGBA', (128, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.ellipse((8, 8, 120, 120), fill=(214, 200, 168, 255), outline=(60, 40, 30, 255), width=6); d.text((64, 62), size, font=ImageFont.load_default(size=84 if len(size) == 1 else 70), fill=(30, 20, 20, 255), anchor='mm', stroke_width=3, stroke_fill=(30, 20, 20, 255)); im.save(f)
    a = decal(mat('a', A, .42, dirt=tuple(v * .45 + .02 for v in A), scale=1.6), f, (0, -1 / 1.75, 0, .5), (0, 0, 1 / 1.75, .5 - (1.75 if not hoof else 2.2) / 1.75), (-1, 0, 0)); M = [a, mat('b', B, .48, dirt=tuple(v * .42 for v in B), scale=1.4), mat('sole', (.34, .20, .10), .8, dirt=(.12, .07, .04), scale=2.), mat('in', (.10, .07, .055), .95), mat('lace', (.74, .70, .60), .9, dirt=(.40, .35, .28), scale=5.)]
    L0, L1 = (-4.4, 4.5) if not hoof else (-3.8, 3.7); n, m = 22, 17; s = np.linspace(0, 1, n); ip = lambda x, y: np.interp(s, x, y); SO = .42
    if not hoof: wide = ip((0, .05, .15, .35, .52, .70, .86, .95, 1), (.55, 1.0, 1.24, 1.12, 1.25, 1.55, 1.42, 1.0, .35)); high = ip((0, .05, .20, .36, .48, .62, .80, .93, 1), (2.75, 3.1, 2.95, 2.9, 2.75, 2.2, 1.62, 1.25, .62)); bend = ip((0, .3, .7, 1), (0, 0, .20, -.12)) * side
    else: wide = ip((0, .06, .2, .5, .75, .92, 1), (1.2, 1.7, 1.95, 2.15, 2.55, 2.45, 1.75)); high = ip((0, .06, .25, .45, .62, .82, .95, 1), (3.5, 3.9, 3.8, 3.5, 2.9, 2.3, 1.8, 1.1)); bend = s * 0
    x = L0 + (L1 - L0) * s; G = np.zeros((n, m, 3))
    for i in range(n):
        for j in range(m):
            t = math.pi * j / (m - 1); c, q = math.cos(t), math.sin(t); y = wide[i] * math.copysign(abs(c) ** .72, c) * (1 - .10 * q); z = SO + (high[i] - SO) * max(q, 0) ** .62
            if .06 < s[i] < .47: z -= (2.1 if not hoof else 2.6) * np.clip((1 - abs(c) / .72) * 5, 0, 1) * np.clip((s[i] - .06) * 24, 0, 1) * np.clip((.47 - s[i]) * 14, 0, 1)                    # where the foot goes in
            if hoof and s[i] > .50: z -= 2.2 * math.exp(-(c / .13) ** 2) * min(1, (s[i] - .50) * 3.2)        # it is cloven
            G[i, j] = (x[i], y + bend[i], max(z, SO + .05 if hoof else SO))
    F, I = [], []; at = lambda i, j: i * m + j
    for i in range(n - 1):
        for j in range(m - 1):
            F.append((at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1))); c = abs(math.cos(math.pi * (j + .5) / (m - 1))); q = (s[i] + s[i + 1]) / 2
            I.append(3 if .10 < q < .44 and c < .56 else 0 if q < .20 or q > .80 or .30 < q < .36 or (c > .80 and q < .30) else 1)
    F += [tuple(at(0, j) for j in range(m)), tuple(at(n - 1, j) for j in range(m))[::-1]]; I += [0, 0]; parts = [flip((G.reshape(-1, 3), F, 0))]
    e = np.array([(x[i], bend[i] + wide[i] + .13, 0) for i in range(n)] + [(x[i], bend[i] - wide[i] - .13, 0) for i in range(n)][::-1]); parts.append((*loft([e * (.985, .96, 1), e + (0, 0, .10), e + (0, 0, SO - .05), e * (.985, .95, 1) + (0, 0, SO + .06)]), 2))
    for q in range(4 if not hoof else 3):       # laces: over the tongue, from eye to eye
        p = .49 + q * .062 if not hoof else .47 + q * .05; hz, w, bb = (float(np.interp(p, s, k_)) for k_ in (high, wide, bend)); xx = L0 + (L1 - L0) * p; parts.append((*tube([(xx + .10 * t, bb + w * .62 * t, SO + (hz - SO) * (1 - (.62 * t) ** 2 * .72) ** .5 * 1.01 + .05) for t in (-1, -.5, 0, .5, 1)], .105, 5), 4))
    p = .465; hz = float(np.interp(p, s, high)); xx = L0 + (L1 - L0) * p; parts.append((*turned(tube([(0, -.1, 0), (.15, -.75, .18), (-.3, -1.15, -.1), (-.15, -.5, .02), (.05, .1, .05), (.2, .8, .2), (-.35, 1.2, -.12), (-.1, .5, .04)], .085, 4), None, (xx + .1, 0, hz + .16)), 4)); parts.append((*turned(box(-.9, .85, -.62, .62, -.07, .07), rot('y', -28 if not hoof else -20), (xx - .55, 0, hz + .28)), 1))        # the bow, the tongue
    J = join(*parts); J[2][:len(I)] = I; obj('shoe', J[0], J[1], M, J[2]); light('small')
def shoes():
    for k in range(len(SHOES)):
        for q, side in enumerate((1, -1)):
            name = 'shoe%d%s' % (k, 'lr'[q]); model('RSQAS_ClutShoe%d' % (k * 2 + q), name, name + '.jpg')
            if want('shoes'): shoe(k, side); finish(name, 256, tris=560 if k < 6 else 640, samples=24)


# ---- THEIR RACK: three shelves that lean, the shoes on them heels out. It faces +y, as furniture does here. clutter.zs has these numbers too
RW, RD0, RD1 = 23., -5.0, 5.0; SHELF = (6.0, 16.0, 26.0); LEAN = 12.; shelfz = lambda y, z: z + (RD1 - y) * math.tan(math.radians(LEAN))
def rack():
    if want('rack'):
        wood = mat('wood', (.115, .058, .032), .5, dirt=(.040, .020, .014), scale=1.0); steel = mat('steel', (.12, .115, .135), .35, .85, dirt=(.17, .075, .032), scale=1.2); tubem = mat('tube', (.05, .03, .12), .3, emit=VIO, es=1.5); worn = mat('worn', (.26, .15, .08), .6, dirt=(.10, .052, .03), scale=1.6); parts = []
        for x in (-RW - .9, RW):                 # its two cheeks, cut to a slope at the top
            P = [(RD0, 0), (RD1 + .6, 0), (RD1 + .6, 27.5), (RD1 - 1.8, 34.2), (RD0, 35.6)]; parts.append((*loft([[(x, y, z) for y, z in P], [(x + .9, y, z) for y, z in P]]), 0)); parts.append((*tube([(x + .45, y, z) for y, z in P[1:]], .42, 6), 1))
        for z in SHELF: parts.append(([(x, y, shelfz(y, z) - d) for x in (-RW, RW) for y in (RD0 + .3, RD1) for d in (.55, 0)], BOXF, 3)); parts.append((*box(-RW, RW, RD1 - .1, RD1 + .55, z - .9, z + .55), 1)); parts.append((*tube([(-RW, RD1 + .62, z - .15), (RW, RD1 + .62, z - .15)], .20, 6), 2))
        parts += [(*box(-RW, RW, RD0, RD0 + .5, 1.5, 35.0), 0)] + [(*box(q - .22, q + .22, RD0 + .4, RD1 - .3, shelfz(0, z) - .55, shelfz(0, z) + 1.0), 1) for z in SHELF for q in (-13.8, -4.6, 4.6, 13.8)] + [(*box(-RW, RW, RD1 - 3.2, RD1 + .3, .4, 3.2), 0)]
        for x in (-RW - .95, RW + .95):
            for y, z in ((-3.8, 30.5), (3.6, 26.0), (-3.8, 3), (4.2, 3)): parts.append((*turned(lathe([(.45, 0), (.35, .22), (0, .22)], 8), rot('y', -90 if x < 0 else 90), (x, y, z)), 1))
        V, F, I = join(*parts); obj('rack', V, F, [wood, steel, tubem, worn], I, False); light('room'); lamp((0, 40, 40), (.9, .8, 1.), 22000, 8); finish('rack', 512, stand=True, samples=64, jq=92)
    model('RSQAS_ClutRack', 'rack', 'rack.jpg', tip=False)


# ---- A CUBE OF CHALK, its top worn hollow
def chalk():
    if want('chalk'):
        n = 7; h = .62; V, F = loft([[(-h + 2 * h * i / (n - 1), -h + 2 * h * j / (n - 1), h - .30 * math.exp(-((i - 3) ** 2 + (j - 3) ** 2) / 3.5)) for j in range(n)] for i in range(n)], close=False, caps=(False, False)); blue = mat('blue', (.045, .22, .62), 1., dirt=(.10, .36, .80), scale=3.); paper = mat('paper', (.10, .12, .20), .8, dirt=(.05, .15, .34), scale=2.); b = box(-h, h, -h, h, -h, h)
        V, F, I = join(flip((V, F, 0)), (b[0], [f for f in b[1] if not all(b[0][i][2] > 0 for i in f)], 0), (*box(-h - .03, h + .03, -h - .03, h + .03, -h - .02, h * .35), 1)); obj('chalk', V, F, [blue, paper], I, False); light('small'); finish('chalk', 128, samples=64)
    model('RSQAS_ClutChalk', 'chalk', 'chalk.jpg')


# ---- COATS. Each hangs by the loop in its collar: the cloth falls from there, so it is narrow at the top, its shoulders slope, and its folds run together to the hook.
# The wall is at x 0; what hangs under the chair rail's height (HANG below the hook) comes forward over it
HANG = 21.0
def cloth(prof, seed, folds, deep, gap, n=52):
    """prof: (z, half its width, how deep), from the collar down. -> the rings, and the angles on them (0: the middle of its front)"""
    r = np.random.RandomState(seed); th = np.arange(n) * 2 * math.pi / n; R = []; z0, z1 = prof[0][0], prof[-1][0]; Z = [-p[0] for p in prof]; zz = np.r_[np.linspace(z0, prof[3][0], 7), np.linspace(prof[3][0], z1, 13)[1:]]; ph = r.uniform(0, 6.28, 6); fr = folds + np.array((0, 2, -2, 5, 1, 3)); amp = (.42, .30, .26, .12, .2, .14); c, s = np.cos(th), np.sin(th)
    for z in zz:
        w = np.interp(-z, Z, [p[1] for p in prof]); d = np.interp(-z, Z, [p[2] for p in prof]); t = (z0 - z) / (z0 - z1); back = .5 + 3.1 * float(sm(-z, HANG - 3.5, HANG + .5)); a = deep * (.30 + .9 * t); f = sum(np.sin(fr[i] * th + ph[i] + .9 * math.sin(3 * t + i)) * amp[i] for i in range(6))
        g = gap[0] + (gap[1] - gap[0]) * t; o = np.clip(1 - np.abs((th + math.pi) % (2 * math.pi) - math.pi) / g, 0, 1); k = 1 + a * f * (.35 + .65 * np.clip(c + .5, 0, 1)) / max(w, 2.)
        x = back + d * (.5 + .5 * np.sign(c) * np.abs(c) ** .8) * (1 + .5 * (k - 1)) - np.minimum(o * 5, 1) * d * .52 + a * f * .28 * np.clip(c, 0, 1); R.append(np.c_[np.maximum(x, back - .15), w * np.sign(s) * np.abs(s) ** .86 * k, z - .25 * np.cos(th * 2 + ph[0]) * t])
    return R, th
def sleeve(y, z, ln, r0, r1, seed, out=.8, fwd=1.4):
    R = []; s = 1 if y > 0 else -1
    for k_, tuck, k in ((0, 1.25, .52), (1, .55, .84)):        # its head: into the shoulder, tilted
        R.append([(max(.4, 2.7 + r0 * k * math.cos(a)), y - s * r0 * tuck + r0 * k * .62 * math.sin(a), z + r0 * (.42 - .30 * k_) - s * r0 * k * .55 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)])
    for i, t in enumerate(np.linspace(0, 1, 13)):
        q = (r0 + (r1 - r0) * t ** .8) * (1 + .085 * math.sin(i * 2.4 + seed) * (0 < i < 12) + .13 * (i == 12)); cx, cy, cz = 2.7 + fwd * math.sin(t * 1.9) + 2.4 * float(sm(ln * t - z, HANG - 4, HANG + 1)), y + s * (out * math.sin(t * 2.0) + .5 * t), z - ln * t
        R.append([(max(.4, cx + q * 1.08 * math.cos(a)), cy + q * .84 * math.sin(a), cz - .62 * q * s * math.sin(a) * max(0, 1 - t * 4) + .16 * math.cos(3 * a + i)) for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)])
    return R


def garment(name, prof, folds, deep, gap, sl, mats, extra, tris, size=512, seed=1):
    """mats: cloth, lining, trim, metal"""
    if os.environ.get('ONLY', name) != name: return                     # (ONLY=greatcoat clutter.py coats: that one alone)
    R, th = cloth(prof, seed, folds, deep, gap); n = len(th); V, F = loft(R); I = []; k = len(R); a = (th + math.pi / n + math.pi) % (2 * math.pi) - math.pi
    for i in range(k - 1): g = gap[0] + (gap[1] - gap[0]) * i / (k - 2); I += [1 if abs(q) < g * .80 else 0 for q in a]
    I += [1, 1]; parts = [(V, F, 0)]
    for s in (-1, 1):
        q = sleeve(s * sl[0], sl[1], sl[2], sl[3], sl[4], seed + s, *sl[5:]); parts.append(flip((*loft(q, caps=(True, False)), 0))); c = np.array(q[-1]); m = c.mean(0); b = np.array(q[-2]); mb = b.mean(0)
        parts.append(flip((*loft([c, m + (c - m) * .86 + (0, 0, .1), m + (c - m) * .8 + (0, 0, 1.6)], caps=(False, True)), 1))); parts.append(flip((*loft([mb + (b - mb) * 1.10, m + (c - m) * 1.10 + (0, 0, .15), m + (c - m) * 1.02], caps=(False, False)), 2)))
    def on(y, z):                               # the cloth's front there: how far out
        p = min(R, key=lambda p: abs(p[0][2] - z)); q = p[p[:, 0] > p[:, 0].min() + .45 * np.ptp(p[:, 0])]; return float(q[np.argmin(abs(q[:, 1] - y))][0])
    parts += extra(on, R); A = join(*parts); A[2][:len(I)] = I; obj(name, A[0], A[1], mats, A[2]); light('wall'); n0 = sum(len(f) - 2 for f in A[1]); print(name, n0, 'before'); finish(name, size, tris=tris if n0 > tris else None, samples=72, jq=91)


def collar(R, up, out, m, drop=0.):             # the collar turned over: out of the topmost ring, up, and down again outside
    a = np.array(R[1]); c = a.mean(0); th = np.arctan2(a[:, 1], a[:, 0] - c[0]); q = [np.maximum(c + (a - c) * k + np.c_[np.zeros((len(a), 2)), z - .9 * np.exp(-(th / .5) ** 2)], (.35, -99, -99)) for k, z in ((1.0, .0), (1.02, up * .7), (1.10, up), (1.24, up * .7), (out, -.9 - drop))]; return flip((*loft(q, caps=(False, False)), m))
def lapel(on, s, z0, z1, y0, y1, wide, m):      # a leaf folded out along the opening
    P = []
    for t in np.linspace(0, 1, 6): z = z0 + (z1 - z0) * t; y = y0 + (y1 - y0) * t; w = wide * math.sin(math.pi * min(1, .32 + .68 * (1 - t))) * (1 if t < .99 else .15) + .05; P.append([(on(s * y, z) + .22, s * y, z), (on(s * (y + w), z) + .50, s * (y + w), z + .35 * (1 - t)), (on(s * (y + w), z) + .24, s * (y + w), z + .35 * (1 - t) - .12)])
    return (*loft(P), m)


def patch(on, y0, y1, z0, z1):                  # sewn on, following the cloth under it
    n = 6; Y, Z = np.linspace(y0, y1, n), np.linspace(z0, z1, n); X = np.array([[max(on(y + a, z + b) for a in (-.7, 0, .7) for b in (-1., 0, 1.)) for z in Z] for y in Y]); G = [[(X[i, j] + .16, Y[i], Z[j] + .10 * (i - 2.5)) for j in range(n)] for i in range(n)]; V, F = loft(G, close=False, caps=(False, False)); a = np.array(V).reshape(n, n, 3)
    if np.cross(a[1, 0] - a[0, 0], a[0, 1] - a[0, 0])[0] > 0: F = [f[::-1] for f in F]
    return V, F, 2


HOOKS = (-23.5, -9.5, 9.0, 25.5)                # the jacket, the long one, the great one, the hat (clutter.zs HOOKY)
def coats():
    if want('coats'):
        def metals(): return mat('brass', (.52, .36, .12), .28, .6, dirt=(.16, .09, .035), scale=3.), mat('steel', (.55, .54, .58), .25, .6, dirt=(.16, .12, .10), scale=3.)
        # THE LEATHER JACKET, a biker's: lapels, a slanting zip, a strap at its hem, studs on its shoulders
        def bike(on, R):
            E = [collar(R, 1.5, 1.42, 2)] + [lapel(on, s, -2.8, -11.5, 1.1, 1.0, 2.9, 2) for s in (-1, 1)]; z = np.linspace(-6, -23.4, 9)
            for s in (-1, 1): E.append((*tube([(on(s * (1.35 + .10 * i), q) + .16, s * (1.35 + .10 * i), q) for i, q in enumerate(z)], .16, 5), 3))
            for y, zz, a in ((4.0, -18.2, 24), (-4.0, -18.2, -24), (3.9, -12.6, 14)): ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); c = [(on(y + d * ca, zz + d * sa) + .17, y + d * ca, zz + d * sa) for d in (-1.5, -.5, .5, 1.5)]; E.append((*tube(c, .17, 5), 3)); E.append((*tube([c[0], np.array(c[0]) + (.25, 0, -.8)], .13, 4), 3))
            b = np.array(min(R, key=lambda p: abs(p[0][2] + 22.4))); m = b.mean(0); E.append(flip((*loft([m + (b - m) * k + (0, 0, h) for k, h in ((1.02, .8), (1.07, .7), (1.07, -.7), (1.02, -.8))], caps=(False, False)), 2))); E.append((*box(on(-3.2, -22.4) + .2, on(-3.2, -22.4) + .6, -4.0, -2.4, -23.2, -21.6), 3))
            for s in (-1, 1):
                E.append((*turned(box(-1.1, 1.1, -1.9, 1.9, -.12, .12), rot('x', -s * 30), (2.6, s * 4.6, -3.0)), 2)); E += [(*turned(lathe([(.24, 0), (.18, .16), (0, .22)], 6), rot('x', -s * 30), (2.6 + a, s * (4.6 + b * .86), -3.0 - b * .5 + .1)), 3) for a, b in ((-.6, -1.2), (.6, -1.2), (-.6, .0), (.6, .0), (-.6, 1.2), (.6, 1.2))]
            return E
        garment('jacket', [(-.4, 1.9, 2.3), (-1.8, 2.7, 3.0), (-3.2, 5.0, 3.5), (-5.6, 6.5, 4.1), (-12, 6.5, 4.6), (-20, 6.1, 4.5), (-24, 6.3, 4.6)], 7, .55, (.20, .34), (6.5, -3.9, 19.5, 2.15, 1.45), [mat('leather', (.012, .010, .012), .24, dirt=(.042, .024, .017), scale=.8, spec=.9), mat('lining', (.26, .018, .03), .7, dirt=(.12, .008, .016), scale=1.), mat('leather2', (.022, .018, .019), .22, dirt=(.075, .040, .026), scale=1.1, spec=.9), metals()[1]], bike, 1900, seed=3)
        # THE LONG COAT: heavy wool gone brown, two rows of buttons, its belt undone and hanging
        def long1(on, R):
            E = [collar(R, 1.7, 1.55, 2, .5)] + [lapel(on, s, -3.0, -14.5, 1.1, 1.3, 3.3, 2) for s in (-1, 1)]
            for s in (-1, 1):
                E += [(*turned(lathe([(.52, 0), (.52, .14), (.30, .22), (0, .16)], 9), rot('y', 90), (on(s * 3.1, z) + .12, s * 3.1, z)), 3) for z in (-16.6, -20.4, -24.2)]; E.append(([(on(s * y, z) + d, s * y, z + .25 * (y - 4.4)) for y in (3.0, 5.9) for z in (-26.9, -24.9) for d in (.12, .42)], [tuple({0: 0, 1: 2, 2: 1, 3: 3, 4: 4, 5: 6, 6: 5, 7: 7}[i] for i in f) for f in BOXF], 2)); E.append((*box(1.6, 2.6, s * 7.0 - .25, s * 7.0 + .25, -20.4, -18.0), 2))
            for s, q in ((-1, 12.5), (1, 9.0)): E.append((*loft([[(on(s * y, z) + o, s * y - .62, z), (on(s * y, z) + o + .2, s * y - .62, z), (on(s * y, z) + o + .2, s * y + .62, z), (on(s * y, z) + o, s * y + .62, z)] for o, y, z in ((.1, 6.3, -19.2), (.45, 5.7, -20.4), (.5, 5.2, -20 - q * .5), (.55, 5.0, -20 - q))]), 2))
            return E
        garment('longcoat', [(-.4, 1.9, 2.3), (-1.8, 2.9, 3.0), (-3.4, 5.4, 3.7), (-6.0, 6.7, 4.4), (-16, 6.2, 4.6), (-28, 7.2, 5.2), (-39.5, 8.3, 5.8)], 8, .95, (.10, .26), (6.8, -4.1, 22.5, 2.35, 1.75), [mat('wool', (.135, .088, .052), .95, dirt=(.062, .038, .026), scale=.45), mat('lin', (.030, .042, .050), .6, dirt=(.015, .02, .025), scale=1.), mat('wool2', (.175, .115, .068), .92, dirt=(.075, .045, .03), scale=.8), metals()[0]], long1, 2300, seed=6)
        # THE OVERSIZE ONE: a great quilted thing for shoulders twice a man's, fleece round its neck, patched, five pegs down its front
        def big(on, R):
            a = np.array(R[1]); c = a.mean(0); th = np.arctan2(a[:, 1], a[:, 0] - c[0]); P = [c + (p - c) * 1.18 + (0, 0, -.9 * math.exp(-(t / .6) ** 2)) for p, t in zip(a, th)][::2]; ring = []
            for i, p in enumerate(P + P[:1]): d = np.array((p[0] - c[0], p[1] - c[1], 0)); d /= np.linalg.norm(d); q = 1.55 * (1 + .12 * math.sin((i % len(P)) * 2.7)); ring.append([tuple(np.maximum(p + d * q * math.cos(b) * .9 + (0, 0, q * math.sin(b) + .4), (.35, -99, -99))) for b in np.linspace(0, 2 * math.pi, 9, endpoint=False)])
            E = [flip((*loft(ring, caps=(False, False)), 1))] + [patch(on, *q) for q in ((3.8, 7.6, -25.5, -21.6), (-8.2, -5.0, -15.8, -12.4), (-7.4, -3.4, -30.6, -26.4))]
            return E + [(*tube([(on(-1.6, z) + .30, -2.5, z), (on(-1.6, z) + .75, -1.6, z + .1), (on(-1.6, z) + .30, -.5, z)], .30, 6), 3) for z in (-9, -14, -19, -24, -29)]
        prof = [(-.4, 2.3, 2.6), (-2.0, 3.8, 3.6), (-4.0, 8.2, 4.8), (-7.2, 10.8, 6.0)] + [(-7.2 - 3.85 * i - d, 10.6 + .10 * i - b, 6.3 - b * .9) for i in range(7) for d, b in ((.4, 0), (3.5, .75))]
        garment('greatcoat', prof, 5, .60, (.07, .14), (11.2, -4.9, 25.0, 3.4, 2.7, .9, 1.0), [mat('quilt', (.17, .035, .060), .75, dirt=(.085, .016, .034), scale=.5), mat('fleece', (.44, .36, .25), 1., dirt=(.22, .15, .09), scale=2.6), mat('patch', (.055, .085, .115), .85, dirt=(.03, .04, .05), scale=1.2), metals()[0]], big, 2400, seed=11)
        # THE HAT, felt, its brim let down in front; hooked by the back of its band, so it is seen from above
        felt = mat('felt', (.060, .052, .060), .95, dirt=(.12, .085, .07), scale=.9); band = mat('band', (.20, .045, .12), .5, dirt=(.08, .02, .05), scale=2.); n = 34; th = np.arange(n) * 2 * math.pi / n; pinch = np.exp(-((np.abs((th + math.pi) % (2 * math.pi) - math.pi) - .62) / .30) ** 2)
        ov = lambda r, z, pin=0., dip=0.: np.c_[r * 1.10 * np.cos(th) * (1 - pin * pinch), r * .92 * np.sin(th) * (1 - pin * .5 * pinch), z + dip * (np.cos(th) * -.55 + .75 * np.abs(np.sin(th)) ** 3)]
        top = ov(1.95, 4.3, .18); top[:, 2] += .35 * np.cos(th * 2); crown = loft([ov(3.05, -.12), ov(5.0, .05, 0, 1.0), ov(5.12, .14, 0, 1.0), ov(5.0, .22, 0, 1.0), ov(3.2, .22), ov(3.05, .5), ov(2.98, 1.5), ov(2.86, 3.2, .10), ov(2.55, 4.2, .20), top, ov(1.2, 3.55, .1), ov(.3, 3.2)], caps=(False, True)); bow = loft([[(q, 3.0 + d, z) for q, z in ((-.9, .35), (.9, .35), (.55, .9), (.9, 1.45), (-.9, 1.45), (-.55, .9))] for d in (-.25, .15)])
        V, F, I = join((*crown, 0), (*loft([ov(3.04, .32), ov(3.16, .36), ov(3.12, 1.35), ov(3.0, 1.42)], caps=(False, False)), 1), (*bow, 1), (*loft([ov(3.05, -.12), ov(2.9, .4), ov(2.6, 2.3), ov(1.4, 2.7)], caps=(False, True)), 1)); V = np.array(V) @ rot('y', 74).T @ rot('x', 8).T; V = V - (V[:, 0].min() - .45, 0, 3.1); obj('hat', V, F, [felt, band], I); light('wall'); finish('hat', 256, tris=980, samples=72, jq=92)
        # THE RAIL: a plank of dark steel, four double hooks, a tube along its top
        dark = mat('dark', (.050, .047, .062), .42, .75, dirt=(.16, .075, .034), scale=.6); tubem = mat('tube', (.05, .03, .12), .3, emit=VIO, es=1.5); brass = metals()[0]; parts = [(*loft([[(x, y, z) for x, z in ((0, -2.6), (.75, -2.6), (1.0, -2.3), (1.0, 2.3), (.75, 2.6), (0, 2.6))] for y in (-31, 31)]), 0), (*tube([(.75, -30.5, 2.95), (.75, 30.5, 2.95)], .28, 8), 2)]; bv, bf = ico(1)
        for y in HOOKS: parts += [(*turned(lathe([(1.15, 0), (1.15, .18), (.9, .34), (0, .36)], 14), rot('y', 90), (.95, y, -.2)), 1), (*tube([(1.1, y, .2), (2.2, y, .5), (3.3, y, 1.2), (3.7, y, 2.2)], .26, 7), 1), (*tube([(1.1, y, -.6), (1.7, y, -1.6), (2.5, y, -1.7), (2.9, y, -.9)], .24, 7), 1), (bv * .42 + (3.75, y, 2.45), bf, 1), (bv * .42 + (2.95, y, -.75), bf, 1)]
        for y in (-28, 28, 1.0): parts.append((*turned(lathe([(.5, 0), (.4, .16), (0, .2)], 8), rot('y', 90), (1.0, y, 1.2)), 1))
        V, F, I = join(*parts); obj('hooks', V, F, [dark, brass, tubem], I); light('wall'); finish('hooks', 512, stand=True, samples=64, jq=92)
    for c, m in (('Jacket', 'jacket'), ('LongCoat', 'longcoat'), ('GreatCoat', 'greatcoat'), ('Hat', 'hat')): model('RSQAS_Clut' + c, m, m + '.jpg')
    model('RSQAS_ClutHooks', 'hooks', 'hooks.jpg', tip=False)


coasters(); popcorn(); frames(); shoes(); rack(); chalk(); coats()
if want('flats'): flats()
open(os.path.join(MOD, 'MODELDEF.clutter'), 'w').write('\n'.join(DEF) + '\n')
