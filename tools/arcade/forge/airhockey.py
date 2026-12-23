#!/usr/bin/env python3
"""TOOL ONLY. The break room's air hockey table, made with Forge 2 (owner 2026-12-23 00:0x: "go use the fuckin Forge2 repo, find a fucking image of
a fuckin airhockey table and put the Forge to the test at making a piece of furniture").

Shaped after photographs of a real 7 ft arcade table (Buffalo Typhoon: libertygames.co.uk, front, side and three quarter; 213 x 122 x 81 cm, the
field 193 x 102): rounded corner drums under black caps, aluminium rails with the goals let into them, sloping panels, two arched leg frames on round
feet, a chrome arch with the scorer on it and cups for the mallets at its feet. The livery is ours (neon.py): none of the maker's marks are on it.

Three steps. Blender's part runs on the owner's PC through his bridge (2026-12-23 00:02: "use the bridge on my pc for blender shit"; tools/arcade/forge/pc.py):
    airhockey.py forge [size]     shapes, unwraps and paints it: WORK/hockey_raw.png, WORK/surf.npz        (Blender)
    airhockey.py print            the livery and the ice onto the paint: WORK/hockey.png                   (here)
    airhockey.py into             ArcadeSystems/models/rsqas/hockey.md3, hockeypuck.md3, hockeymallet*.md3, hockey.png

1 is a map unit across. Heights are true here and are divided by 1.2 on the way out (the engine draws them that much taller). x: along the table, y left.
"""
import math, os, sys
import numpy as np
try: from PIL import Image, ImageDraw, ImageFilter
except ImportError: pass            # his Blender has none: it only shapes and bakes
HERE = os.path.dirname(os.path.abspath(__file__)); MOD = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'ArcadeSystems'))
sys.path.insert(0, os.environ.get('FORGE2', '/home/claude/ref/forge2'))
from forge2 import smooth  # noqa: E402
from forge2.smooth import Shop, fillet  # noqa: E402
OUT = os.path.join(MOD, 'models', 'rsqas'); WORK = os.environ.get('WORK', '/tmp/hockey'); os.makedirs(WORK, exist_ok=True)
# materials of its own: colour, how much and how sharp it reflects, what shows where it is worn, how easily, mottle
smooth.MATS.update({'panel': ((.020, .018, .028), .12, .55, (.06, .06, .08), .10, .03), 'alu': ((.032, .031, .042), .45, .50, (.38, .38, .44), .35, .06),
    'mesh': ((.018, .017, .024), .22, .50, (.12, .12, .14), .15, .05), 'cap': ((.012, .012, .014), .16, .45, (.07, .07, .08), .30, .06),
    'leg': ((.007, .007, .008), .13, .40, (.05, .05, .055), .25, .06), 'field': ((.60, .63, .68), .22, .85, (.5, .5, .5), .0, .0),
    'chrome': ((.34, .35, .37), .95, .95, (.7, .7, .7), .05, .03), 'green': ((.02, .26, .07), .22, .55, (.10, .4, .14), .15, .04), 'rouge': ((.50, .016, .016), .22, .55, (.6, .12, .1), .15, .04)})
L, W = 46.0, 26.35                      # half the length and the width, over the panels' tops
RAIL = 4.35                             # a rail's width: the field is 2 (L - RAIL) by 2 (W - RAIL)
R, STRAIGHT = 7.6, 10.2                 # the corners' radius; how far from the end the panels begin
Z0, Z1, ZF, ZR = 16.6, 27.0, 27.2, 29.4  # the apron's foot and top, the field, the rails' top
LEAN = 1.5                              # how far the panels lean in at the foot
GOAL = 8.0


def loft(s, part, mat, rings, edge=.08, seg=None):
    """A solid through polygons of as many corners each: [[(x, y, z), ...], ...]"""
    n = len(rings[0]); vs = [p for r in rings for p in r]
    fs = [tuple(range(n))[::-1], tuple(range(len(vs) - n, len(vs)))]
    for i in range(len(rings) - 1):
        for k in range(n): fs.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    return s.add(part, mat, s._mesh(vs, fs), edge, seg)


def along(s, part, mat, prof, a, b, axis='x', edge=.08):
    """An extrusion: prof [(across, z)] drawn out from a to b"""
    f = (lambda t: [(t, u, z) for u, z in prof]) if axis == 'x' else (lambda t: [(u, t, z) for u, z in prof])
    return loft(s, part, mat, [f(a), f(b)], edge)


def tube(s, part, mat, path, r, n=20):
    p = np.array(path, float); t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); rings = []; flat = np.linalg.svd(p - p.mean(0))[2][2]       # (the way across the plane it bends in)
    for q, d in zip(p, t):
        u = flat - d * (flat @ d); u /= np.linalg.norm(u); v = np.cross(d, u)
        rings.append([tuple(q + r * (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n))) for k in range(n)])
    return loft(s, part, mat, rings, 0)


def corner(off, sx, sy, r=None, n=14):
    """The outline's rounded corner, `off` out from the panels' line: from the long side round to the end"""
    r = (r or R) + off; cx, cy = L + off - r, W + off - r
    return [(sx * (cx + r * math.sin(a)), sy * (cy + r * math.cos(a))) for a in np.linspace(0, math.pi / 2, n)]


def table(s):
    t = 'table'
    # ---- the four corner drums and their caps
    for sx in (1, -1):
        for sy in (1, -1):
            def drum(off, z, inner):
                o = [(sx * (L - STRAIGHT), sy * (W + off))] + corner(off, sx, sy) + [(sx * (L + off), sy * (W - STRAIGHT + 1.2))]
                return [(x, y, z) for x, y in o + [(sx * (L - inner), sy * (W - STRAIGHT + 1.2)), (sx * (L - STRAIGHT), sy * (W - inner))]]
            loft(s, t, 'mesh', [drum(-LEAN, Z0 - .25, 5), drum(-LEAN * .4, (Z0 + Z1) / 2 + 1.5, 5), drum(.12, Z1, 5)], .14)
            ri = 3.2; ix, iy = L - RAIL, W - RAIL
            inn = [(sx * (ix - ri + ri * math.sin(a)), sy * (iy - ri + ri * math.cos(a))) for a in np.linspace(math.pi / 2, 0, 8)]
            def cap(off, z, g=0):
                o = [(sx * (L - STRAIGHT - .35), sy * (W + off))] + corner(off, sx, sy) + [(sx * (L + off), sy * (W - STRAIGHT + .85))]
                return [(x, y, z) for x, y in o + [(sx * (ix + g), sy * (W - STRAIGHT + .85))] + inn + [(sx * (L - STRAIGHT - .35), sy * (iy + g))]]
            loft(s, t, 'cap', [cap(.75, Z1 - .35), cap(.95, Z1 + .5), cap(.95, ZR - .55), cap(.45, ZR + .12)], .16, 2)
    # ---- the panels, leaning in; a dark line under each rail
    for sy in (1, -1):
        along(s, t, 'panel', [(sy * (W - LEAN), Z0), (sy * W, Z1), (sy * (W - 2.2), Z1), (sy * (W - LEAN - 2), Z0)], -(L - STRAIGHT) + .06, L - STRAIGHT - .06, 'x', .07)
        along(s, t, 'alu', [(sy * (W - RAIL), ZF - .4), (sy * (W - RAIL), ZR - .35), (sy * (W - RAIL + .35), ZR), (sy * (W - .25), ZR), (sy * (W + .45), ZR - .7), (sy * (W + .45), Z1 - .15), (sy * (W - .3), Z1 - .15)],
              -(L - STRAIGHT) - .3, L - STRAIGHT + .3, 'x', .10)
        along(s, t, 'ink', [(sy * (W + .40), ZR - 1.30), (sy * (W + .52), ZR - 1.30), (sy * (W + .52), ZR - 1.52), (sy * (W + .40), ZR - 1.52)], -(L - STRAIGHT), L - STRAIGHT, 'x', 0)
        for i in range(6):
            x = -30 + i * 12
            s.screw(t, 'steel', (x, sy * (W - RAIL), ZR - 1.1), (0, -sy, 0), .20, .07)
        for i in range(5):
            for z, o in ((Z1 - 1.0, .14), (Z0 + 1.0, LEAN * .9)): s.screw(t, 'dark', (-32 + i * 16, sy * (W - o), z), (0, sy, -.14), .24, .10)
    e = W - STRAIGHT + 1.2
    for sx in (1, -1):
        p = along(s, t, 'panel', [(sx * (L - LEAN), Z0), (sx * L, Z1), (sx * (L - 2.2), Z1), (sx * (L - LEAN - 2), Z0)], -e + .06, e - .06, 'y', .07)
        # the puck comes back through a long hole; beside it the buttons
        lean = LEAN / (Z1 - Z0); xz = lambda z: L - LEAN + (z - Z0) * lean
        hole = fillet([(-4.6, 20.6), (3.6, 20.6), (3.6, 24.4), (-4.6, 24.4)], 1.7, 8)
        s.cut(p, loft(s, '_', 'ink', [[(sx * (L - 5), sx * y, z) for y, z in hole], [(sx * (L + 1), sx * y, z) for y, z in hole]], 0))
        loft(s, t, 'ink', [[(sx * (L - 4.3), sx * y, z) for y, z in fillet([(-6, 19.4), (5, 19.4), (5, 25.4), (-6, 25.4)], .5, 3)], [(sx * (L - 4.1), sx * y, z) for y, z in fillet([(-6, 19.4), (5, 19.4), (5, 25.4), (-6, 25.4)], .5, 3)]], 0)
        rim = fillet([(-5.0, 20.2), (4.0, 20.2), (4.0, 24.8), (-5.0, 24.8)], 2.0, 8)
        ro = loft(s, t, 'cap', [[(sx * (xz(z) - .2), sx * y, z) for y, z in rim], [(sx * (xz(z) + .28), sx * y, z) for y, z in rim]], .07)
        s.cut(ro, loft(s, '_', 'ink', [[(sx * (L - 5), sx * y, z) for y, z in hole], [(sx * (L + 1), sx * y, z) for y, z in hole]], 0))
        pad = fillet([(-14.6, 20.8), (-6.8, 20.8), (-6.8, 24.4), (-14.6, 24.4)], .7, 5)
        loft(s, t, 'cap', [[(sx * (xz(z) - .1), sx * y, z) for y, z in pad], [(sx * (xz(z) + .30), sx * y, z) for y, z in pad]], .08)
        for i, m in enumerate(('green', 'rouge', 'amber')):
            c = (sx * (xz(22.7) + .28), sx * (-13.0 + i * 2.1), 22.7)
            s.lathe(t, 'steel', [(-.1, .78), (.16, .78), (.16, .60), (-.1, .60)], c, (sx, 0, -.14), 20, .02)
            s.lathe(t, m, [(-.1, .58), (.26, .58), (.38, .40), (.42, 0)], c, (sx, 0, -.14), 20, .03)
        s.box(t, 'ink', *sorted((sx * (xz(22.7) + .1), sx * (xz(22.7) + .36))), *sorted((sx * -7.3, sx * -7.7)), 21.6, 23.8, edge=0)
        # the end rail: two blocks, a bridge over the goal, and the dark behind it
        prof = lambda z0, z1: [(sx * (L - RAIL), z0), (sx * (L - RAIL), z1 - .35), (sx * (L - RAIL + .35), z1), (sx * (L - .25), z1), (sx * (L + .45), z1 - .7), (sx * (L + .45), z0), (sx * (L - .3), z0)]
        for a, b in ((-e - .3, -GOAL), (GOAL, e + .3)): along(s, t, 'alu', prof(Z1 - .15, ZR), a, b, 'y', .10)
        along(s, t, 'alu', [(sx * (L - RAIL), ZR - .75), (sx * (L - RAIL), ZR - .3), (sx * (L - RAIL + .3), ZR), (sx * (L - .25), ZR), (sx * (L + .45), ZR - .7), (sx * (L + .45), ZR - .75)], -GOAL, GOAL, 'y', .06)
        s.box(t, 'alu', *sorted((sx * (L - .9), sx * (L + .45))), -GOAL, GOAL, Z1 - .15, ZR - .7, edge=.05)
        s.box(t, 'ink', *sorted((sx * (L - RAIL + .3), sx * (L - .85))), -GOAL, GOAL, ZF - 1.6, ZF - 1.4, edge=0)
        s.box(t, 'ink', *sorted((sx * (L - 1.1), sx * (L - .85))), -GOAL, GOAL, ZF - 1.6, ZR - .7, edge=0)
        for y in (-13.5, -10, 10, 13.5): s.screw(t, 'steel', (sx * (L - RAIL), y, ZR - 1.1), (-sx, 0, 0), .20, .07)
        for y in (-13.8, 0, 13.8): s.screw(t, 'dark', (sx * (L - .14), y, Z1 - .95), (sx, 0, -.14), .24, .10)
    # ---- the field: one sheet, its ends short of the goals' drop
    s.box(t, 'field', -(L - RAIL) - .25, L - RAIL + .25, -(W - RAIL) - .1, W - RAIL + .1, ZF - .5, ZF, edge=0)
    s.box(t, 'leg', -(L - 6), L - 6, -(W - 6), W - 6, Z0 + .6, Z0 + 1.4, edge=.05)
    # ---- the legs: two chamfered posts a frame, an arched board between
    for sx in (1, -1):
        x = sx * 33.5
        for sy in (1, -1):
            c = lambda h, k, z: [(x + a * h, sy * 17.0 + b * h, z) for a, b in ((-1, -k), (-k, -1), (k, -1), (1, -k), (1, k), (k, 1), (-k, 1), (-1, k))]
            loft(s, t, 'leg', [c(3.1, .60, 1.7), c(3.5, .62, 16), c(3.5, .62, Z0 + .8)], .16, 2)
            s.lathe(t, 'chrome', [(0, 0), (0, 3.0), (.25, 3.25), (.55, 3.25), (.95, 2.5), (1.15, 1.0), (1.9, .9), (1.9, 0)], (x, sy * 17.0, 0), (0, 0, 1), 28, .03)
            s.lathe(t, 'cap', [(-.02, 0), (-.02, 3.35), (.30, 3.42), (.34, 3.1)], (x, sy * 17.0, 0), (0, 0, 1), 28, .02)
        arch = [(-14.4, Z0 + .8), (14.4, Z0 + .8), (14.4, 4.4), (12.4, 4.4)] + [(12.4 * math.cos(a), 4.4 + 5.6 * math.sin(a)) for a in np.linspace(0, math.pi, 19)[1:-1]] + [(-12.4, 4.4), (-14.4, 4.4)]
        loft(s, t, 'leg', [[(x - .9, y, z) for y, z in arch], [(x + .9, y, z) for y, z in arch]], .10)
    # ---- the arch, its feet with the cups, and the scorer
    half, top = W - 1.9, 53.5
    path = [(0, half * math.cos(a), ZR + .6 + (top - ZR - .6) * math.sin(a) ** .92) for a in np.linspace(0, math.pi, 49)]
    tube(s, t, 'chrome', [(0, half, ZR - .2)] + path[1:-1] + [(0, -half, ZR - .2)], 1.05, 20)
    for sy, m in ((1, 'green'), (-1, 'rouge')):
        y = sy * half
        foot = [(-6.6, ZR), (6.6, ZR), (6.0, ZR + 1.3), (2.2, ZR + 4.3), (-2.2, ZR + 4.3), (-6.0, ZR + 1.3)]
        f = fillet(foot, .45); loft(s, t, 'cap', [[(a, y - 1.75, b) for a, b in f], [(a, y + 1.75, b) for a, b in f]], .14)
        s.lathe(t, m, [(-.05, 1.35), (.16, 1.35), (.26, 1.1), (.26, 0)], (0, sy * (W - .1), ZR + 2.2), (0, sy, 0), 24, .03)
        s.box(t, 'cap', -1.4, 1.4, *sorted((sy * (W - .1), sy * (W + .24))), ZR + 2.0, ZR + 2.4, edge=.04)
        for sx in (1, -1):
            a = np.array((sx * .80, 0, .60)); at = np.array((sx * 3.9, y, ZR + 2.3))
            cup = s.lathe(t, 'cap', [(-.8, 0), (-.8, 2.0), (.2, 2.9), (2.6, 3.05), (2.8, 2.9), (2.8, 0)], at, a, 28, .08)
            s.cut(cup, s.tool(s.lathe, [(.5, 0), (.5, 2.65), (4, 2.65), (4, 0)], at, a, 28))
            s.lathe(t, m, [(.6, 0), (.6, 2.45), (2.5, 2.5), (2.75, 2.3), (2.75, 1.9), (1.6, 1.6), (1.6, 1.0), (3.5, .85), (3.8, .5), (3.85, 0)], at, a, 24, .05)
    z = top + .2
    lens = [(-10.8, z + 2.7), (-7.4, z + 4.3), (-3, z + 5.1), (3, z + 5.1), (7.4, z + 4.3), (10.8, z + 2.7), (10.8, z - 2.7), (7.4, z - 4.3), (3, z - 5.1), (-3, z - 5.1), (-7.4, z - 4.3), (-10.8, z - 2.7)]
    lens = fillet(lens, 1.2, 4)
    big = lambda k, x: [(x, y * k, z + (q - z) * k) for y, q in lens]
    loft(s, t, 'cap', [big(.93, -3.1), big(1, -2.5), big(1, 2.5), big(.93, 3.1)], .10)
    for sx in (1, -1):
        for y in (-4.7, 4.7):
            fr = fillet([(y - 3.8, z - 2.9), (y + 3.8, z - 2.9), (y + 3.8, z + 2.9), (y - 3.8, z + 2.9)], .4, 4)
            loft(s, t, 'dark', [[(sx * 3.05, a, b) for a, b in fr], [(sx * 3.35, a, b) for a, b in fr]], .07)
            s.box(t, 'ink', *sorted((sx * 3.30, sx * 3.40)), y - 3.3, y + 3.3, z - 2.4, z + 2.4, edge=0)
        for y in (-10.8, 10.8): s.lathe(t, 'steel', [(-.4, 1.55), (.5, 1.55), (.5, 1.1), (-.4, 1.1)], (0, y, z - .3), (0, math.copysign(1, y), 0), 24, .05)


def pieces(s):
    s.lathe('puck', 'rouge', [(0, 0), (0, 2.2), (.12, 2.42), (.30, 2.5), (.55, 2.42), (.66, 2.2), (.66, 1.75), (.52, 1.6), (.52, .5), (.60, .4), (.60, 0)], (0, 140, 0), (0, 0, 1), 36, .03)
    for i, (n, m) in enumerate((('mallet', 'rouge'), ('hismallet', 'green'))):       # a low wall all round, a bowl, the knob
        o = (60 + i * 30, 140, 0)
        s.lathe(n, 'cloth', [(-.01, 0), (-.01, 2.95), (.12, 3.0)], o, (0, 0, 1), 36, 0)
        s.lathe(n, m, [(.10, 0), (.10, 3.05), (.22, 3.2), (1.45, 3.12), (1.62, 2.95), (1.62, 2.75), (1.45, 2.6), (.75, 2.3), (.62, 1.7), (.85, 1.35), (1.6, 1.18), (3.3, 1.12), (3.9, 1.25), (4.35, 1.05), (4.55, .6), (4.6, 0)], o, (0, 0, 1), 36, .05)


# ---- what is printed on it: every texel is told where on the table it is, and coloured there
def raster(surf, size):
    v, n, uv, tri = surf; P = np.zeros((size, size, 3), np.float32); N = np.zeros((size, size, 3), np.float32); M = np.zeros((size, size), bool)
    q = uv * size - .5
    for a, b, c in tri:
        t = q[[a, b, c]]; x0, y0 = np.floor(t.min(0) - 1).astype(int); x1, y1 = np.ceil(t.max(0) + 1).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, size - 1), min(y1, size - 1)
        d = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
        if abs(d) < 1e-9 or x1 < x0 or y1 < y0: continue
        yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
        w1 = ((xx - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (yy - t[0, 1])) / d; w2 = ((t[1, 0] - t[0, 0]) * (yy - t[0, 1]) - (xx - t[0, 0]) * (t[1, 1] - t[0, 1])) / d
        k = 1.2 / max(math.sqrt(abs(d)), 1); ins = (w1 >= -k) & (w2 >= -k) & (w1 + w2 <= 1 + k)
        fresh = ins & ~M[y0:y1 + 1, x0:x1 + 1] | ((w1 >= 0) & (w2 >= 0) & (w1 + w2 <= 1))
        w = np.stack([1 - w1 - w2, w1, w2], -1)
        P[y0:y1 + 1, x0:x1 + 1][fresh] = (w @ v[[a, b, c]])[fresh]; N[y0:y1 + 1, x0:x1 + 1][fresh] = (w @ n[[a, b, c]])[fresh]; M[y0:y1 + 1, x0:x1 + 1] |= ins
    return P, N, M


def words(s, h, top, foot, rim, lean=.18):
    """the game's own chunky letters with their steps smoothed off, leaning, in one line h high, on clear"""
    im = Image.new('L', (32 * len(s) + 24, 48), 0)
    for i, c in enumerate(s):
        if c != ' ': im.paste(Image.open(os.path.join(MOD, 'graphics', 'rsqas', 'RQCG%03d.png' % ord(c))).convert('RGBA').getchannel('A'), (12 + i * 32, 8))
    m = im.point(lambda v: 255 * (v > 100)).resize((im.width * 12, im.height * 12), Image.NEAREST).filter(ImageFilter.GaussianBlur(11)).point(lambda v: 255 * (v > 127))
    m = m.transform(m.size, Image.AFFINE, (1, lean, -lean * m.height / 2, 0, 1, 0), Image.BICUBIC)
    out = np.asarray(m.filter(ImageFilter.GaussianBlur(9)).point(lambda v: min(255, v * 9))); a = np.asarray(m).astype(np.float32)[..., None] / 255
    y = np.linspace(0, 1, m.height)[:, None, None]; hi = np.asarray(Image.fromarray(np.roll(np.asarray(m), 14, 0))) < 127
    c = np.array(top)[None, None] * (1 - y) + np.array(foot)[None, None] * y; c = np.where(hi[..., None] & (np.asarray(m)[..., None] > 127), np.minimum(c * .6 + 125, 255), c)
    o = np.zeros((m.height, m.width, 4), np.uint8); o[..., :3] = c * a + np.array(rim)[None, None] * (1 - a); o[..., 3] = out
    return Image.fromarray(o).crop(Image.fromarray(out).getbbox()).resize((int((lambda b: (b[2] - b[0]) / (b[3] - b[1]))(Image.fromarray(out).getbbox()) * h), h), Image.LANCZOS)


def ice(px):
    """the field, px to a unit, x along (his end left), y across. Read from his end."""
    import neon as K
    hx, hy = L - RAIL, W - RAIL; g = K.Glass(2 * hx, 2 * hy, px, comb=2.6); O = lambda d, X, Y, x, y, r, q, a0=0, a1=360: d.arc((X(hx + x - r), Y(hy + y - r), X(hx + x + r), Y(hy + y + r)), a0, a1, fill=255, width=q)
    g.glow(hx, hy, 15, 13, K.VIOLET, .16); g.glow(0, hy, 9, 13, K.RED, .34); g.glow(2 * hx, hy, 9, 13, K.GREEN, .28)
    yy, xx = np.mgrid[0:g.h, 0:g.w].astype(np.float32) / px; rr = np.hypot((xx - hx) % 1.3 - .65, (yy - hy) % 1.3 - .65); g.a += (np.clip((.13 - rr) * px + .5, 0, 1) * 1.)[..., None] * np.array((74, 60, 128), np.float32)     # the air holes
    lad = K.ladder(g.w + g.h); per = np.where((yy / (2 * hy) < .5)[..., None], lad[np.clip(xx * px, 0, None).astype(int)], lad[np.clip(xx * px, 0, None).astype(int)])
    g.neon(lambda d, X, Y, q: d.rounded_rectangle((X(1.1), Y(1.1), X(2 * hx - 1.1), Y(2 * hy - 1.1)), X(2.6), outline=255, width=q), per, .30, .9)
    for sx, c in ((-1, K.RED), (1, K.GREEN)):
        g.neon(lambda d, X, Y, q: d.line((X(hx + sx * 14.5), Y(1.3), X(hx + sx * 14.5), Y(2 * hy - 1.3)), fill=255, width=q), c, .42, 1.2)
        g.neon(lambda d, X, Y, q: O(d, X, Y, sx * hx, 0, 10.5, q), c, .42, 1.2); g.neon(lambda d, X, Y, q: O(d, X, Y, sx * hx, 0, 8.9, q), c, .16, .6)
        for sy in (1, -1):
            t = {(-1, 1): 'Purple', (-1, -1): 'Blue', (1, 1): 'Cyan', (1, -1): 'Yellow'}[sx, sy]; k = K.TIER[t]; x, y = sx * 25.4, sy * 12.4; g.glow(hx + x, hy + y, 5, 5, k, .30)
            g.neon(lambda d, X, Y, q: O(d, X, Y, x, y, 5.7, q), k, .40, 1.2); im = K.art(t, 'HEADA1'); g.stand(im, hx + x, hy + y, 8.6, 8.6, turn=-90, rim=k)
    g.neon(lambda d, X, Y, q: d.line((X(hx), Y(1.3), X(hx), Y(2 * hy - 1.3)), fill=255, width=q), K.VIOLET, .46, 1.3)
    yy = (yy - hy); xx = xx - hx; m = np.clip((10.2 - np.hypot(xx, yy)) * px, 0, 1)[..., None]; g.a = g.a * (1 - m) + np.array((7, 5, 14), np.float32) * m; g.glow(hx, hy, 9, 9, K.RED, .20); K.wheel(g, hx, hy, 9.4, 10.4)
    for w, x in (('DOOM', 2.7), ('ARCADE', -3.2)):          # (up the page is away from him: +x)
        t = words(w, int((4.6 if w == 'DOOM' else 2.95) * px), (255, 214, 60), (232, 30, 12), (30, 4, 8), 0).rotate(-90, expand=True); g.lay(t, hx + x, hy)
    return g.done()


def ends(w, h, c, px=40):
    import neon as K
    g = K.Glass(w, h, px, comb=1.5, combcol=(26, 19, 52)); g.glow(w * .82, h * .46, 4, 4, c, .35); g.glow(w * .4, h, w * .5, 3, c, .25)
    for z, q, k in ((.86, .30, c), (.955, .16, K.VIOLET)): g.neon(lambda d, X, Y, n: d.line((0, Y(h * z), g.w, Y(h * z)), fill=255, width=n), k, q, .9)
    x, y = w * .82, h * .46; m = Image.new('L', (g.w, g.h)); ImageDraw.Draw(m).ellipse(((x - 4.7) * px, (y - 4.7) * px, (x + 4.7) * px, (y + 4.7) * px), fill=255); m = np.asarray(m, np.float32)[..., None] / 255; g.a = g.a * (1 - m) + np.array((8, 5, 12)) * m
    K.wheel(g, x, y, 3.8, 4.45, 3); K.star(g, x, y, 3.05, c); return g.done()


def look(img, u, v):
    h, w = img.shape[:2]; x = np.clip(u * (w - 1), 0, w - 1.001); y = np.clip(v * (h - 1), 0, h - 1.001); i, j = x.astype(int), y.astype(int); a, b = (x - i)[:, None], (y - j)[:, None]
    return (img[j, i] * (1 - a) + img[j, i + 1] * a) * (1 - b) + (img[j + 1, i] * (1 - a) + img[j + 1, i + 1] * a) * b


def streaks(v, seed=1):              # brushed metal: fine lines at one place across it, the same all along
    n = np.random.RandomState(seed).rand(4096).astype(np.float32); v = v % 4095; i = v.astype(int); return n[i] * (1 - v + i) + n[i + 1] * (v - i) - .5


def shine(t):                        # chrome round its girth: hard bands of sky, horizon and floor
    return np.interp(t, (-1, -.86, -.62, -.50, -.30, -.12, .05, .20, .32, .52, .60, .80, 1), (.30, .20, .55, .90, .98, .50, .10, .06, .55, 1, .92, .62, .25))


def printed(raw, pic, surf):
    a = np.asarray(Image.open(raw).convert('RGB')).astype(np.float32) / 255; P, N, M = raster(surf, a.shape[0]); x, y, z = P[..., 0], P[..., 1], P[..., 2]; ax, ay = np.abs(x), np.abs(y); shade = a.mean(-1)
    import neon as K
    def put(mask, img, u, v, low=.72):         # the print takes the place of the paint; a little of the light baked on the paint stays
        l = np.clip(shade[mask] / max(np.percentile(shade[mask], 60), .004), low, 1.08)[:, None]; a[mask] = np.clip(look(img, u[mask], v[mask]) * l, 0, 1)
    f = M & (np.abs(z - ZF) < .02) & (ax < L - RAIL + .3) & (ay < W - RAIL + .12) & (N[..., 2] > .9)
    put(f, ice(40), (x + L - RAIL) / (2 * (L - RAIL)), (W - RAIL - y) / (2 * (W - RAIL)))
    v = (Z1 - z) / (Z1 - Z0); e = W - STRAIGHT + 1.2; skin = lambda t, half: np.abs(t - (half - LEAN + (z - Z0) * LEAN / (Z1 - Z0))) < .035
    side = M & (np.abs(N[..., 1]) > .9) & (ax < L - STRAIGHT) & (z > Z0) & (z < Z1 - .16) & skin(ay, W); span = 2 * (L - STRAIGHT); art = K.parade(span, Z1 - Z0, 48)
    for sy in (1, -1): put(side & (y * sy > 0), art, .5 - sy * x / span, v)
    end = M & (np.abs(N[..., 0]) > .9) & (ay < e) & (z > Z0) & (z < Z1 - .16) & skin(ax, L)
    for sx, c in ((1, K.GREEN), (-1, K.RED)): put(end & (x * sx > 0), ends(2 * e, Z1 - Z0, c, 48), .5 + sx * y / (2 * e), v)
    lit = np.clip(shade / .62, .35, 1.1); own = np.where((x < 0)[..., None], np.array(K.RED), np.array(K.GREEN)) / 255.
    # the corner drums: black, the ends' lines run round them
    dr = M & (z > Z0 - .4) & (z < Z1 + .02) & (ax > L - STRAIGHT) & (ay > e) & (np.abs(N[..., 2]) < .5); t = np.exp(-((v - .86) / .011) ** 2) + .38 * np.exp(-((v - .86) / .06) ** 2); u = np.exp(-((v - .955) / .008) ** 2) + .3 * np.exp(-((v - .955) / .03) ** 2)
    a[dr] = np.clip(a[dr] * .75 + own[dr] * t[dr][:, None] + np.array(K.VIOLET) / 255. * u[dr][:, None], 0, 1)
    # the tube under the rails: the ladder of colours along the sides, his and yours at the ends
    st = M & (z > ZR - 1.56) & (z < ZR - 1.26) & (((ay > W + .44) & (ax < L - STRAIGHT + .4))); q = K.ladder(4096)[np.clip((.5 - np.sign(y) * x / span) * 4095, 0, 4095).astype(int)] / 255.; a[st] = np.clip(q[st] * 1.05 + .16, 0, 1)
    # the rails' brushing runs along them
    grey = a.max(-1) - a.min(-1) < .08; rl = M & grey & (z > Z1 - .2) & (z < ZR + .02) & ~f & ~st; lg, en = rl & (ax < L - STRAIGHT) & (ay > W - RAIL - .02), rl & (ay < e + .4) & (ax > L - RAIL - .02)
    a[lg] *= (1 + .22 * streaks((ay + z)[lg] * 22) + .16 * streaks((ay + z)[lg] * 7, 2))[:, None]; a[en] *= (1 + .22 * streaks((ax + z)[en] * 22) + .16 * streaks((ax + z)[en] * 7, 2))[:, None]
    # what the field's neon throws on the rails' inner faces
    inn = M & (z > ZF - .1) & (z < ZR - .2) & (np.abs(N[..., 2]) < .5) & (ax < L - RAIL + .4) & (ay < W - RAIL + .4) & ~f; fall = np.exp(-(z - ZF) / .8); a[inn] = np.clip(a[inn] + ((q * (ay > W - RAIL - .3)[..., None] + own * (ax > L - RAIL - .3)[..., None]) * fall[..., None] * .55)[inn], 0, 1)
    # the puck's way back is dark inside, the goals glow
    way = M & (ax > L - 4.2) & (ax < L - .1) & (ay < 4.7) & (z > 20.3) & (z < 24.7) & ~end; a[way] *= .22
    goal = M & (ax > L - RAIL + .2) & (ax < L - .8) & (ay < GOAL + .05) & (z > ZF - 1.7) & (z < ZR - .65); a[goal] = np.clip(a[goal] + own[goal] * .55, 0, 1)
    # the scorer: its name over the windows, a line round it
    zc = 53.7; nm = words('DOOM ARCADE', 120, (255, 214, 60), (232, 30, 12), (30, 4, 8), 0); nm = np.asarray(nm).astype(np.float32) / 255; w2 = 1.35 * nm.shape[1] / nm.shape[0] / 2; front = M & (np.abs(N[..., 0]) > .7) & (ax > 2.4) & (z > zc + 3.0) & (z < zc + 4.35) & (ay < w2)
    c = look(nm, (.5 + np.sign(x) * y / (2 * w2))[front], ((zc + 4.35 - z) / 1.35)[front]); a[front] = a[front] * (1 - c[:, 3:]) + c[:, :3] * c[:, 3:]
    # chrome, the room's violet in it
    half = W - 1.9; tube_ = M & (ax < 1.12) & (z > ZR + 4.45) & (ay > 10.0) & (np.hypot(y / half, np.clip(z - ZR - .6, 0, None) / (53.5 - ZR - .6)) > .93)
    out_ = np.sign(N[..., 1] * y + N[..., 2] * 18); t = np.arcsin(np.clip(N[..., 0], -1, 1)) / math.pi; t = np.where(out_ > 0, t, np.sign(t) * 1.0 - t); tint = lambda b: np.stack([b * (.66 + .34 * b), b * (.58 + .42 * b), np.minimum(b * 1.25 + .06, 1)], -1); a[tube_] = tint((shine(t) * lit)[tube_])
    ft = M & (z < 1.7) & (z > .30) & (shade > .22); t = (np.arctan2(N[..., 1], N[..., 0]) / math.pi * 2 + 1) % 2 - 1; a[ft] = tint((shine(t) * .8 * lit + .08)[ft])
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(pic)


def load():
    d = np.load(os.path.join(WORK, 'surf.npz')); return {k: [d['%s_%d' % (k, i)] for i in range(4)] for k in ('table', 'puck', 'mallet', 'hismallet')}


def main():
    what = sys.argv[1]; raw, pic, npz = (os.path.join(WORK, f) for f in ('hockey_raw.png', 'hockey.png', 'surf.npz'))
    if what == 'forge':
        s = Shop(); table(s); pieces(s); smooth.LOOSE = ('puck', 'mallet', 'hismallet')
        surf = s.finish(raw, int(sys.argv[2]) if len(sys.argv) > 2 else 2048, 96, wear=.55); np.savez(npz, **{'%s_%d' % (k, i): a for k, v in surf.items() for i, a in enumerate(v)})
        for k, v in surf.items(): print(k, len(v[0]), 'points', len(v[3]), 'triangles')
    elif what == 'print': printed(raw, pic.replace('.png', '_new.png'), load()['table'])
    elif what == 'age':
        import grime
        grime.age(pic.replace('.png', '_new.png'), pic.replace('.png', '_life.npz'), pic, grime.TABLE(sys.modules[__name__]))
    elif what == 'into':                # turned to lie north to south, his end south; the pieces stand on their own middles
        from forge2.mesh import write_md3_tris
        for k, name in (('table', 'hockey'), ('puck', 'hockeypuck'), ('mallet', 'hockeymallet'), ('hismallet', 'hockeymallet2')):
            v, n, uv, t = load()[k]; c = np.zeros(3)
            if k != 'table': c = (v.min(0) + v.max(0)) / 2; c[2] = v[:, 2].min()
            v = v - c; turn = lambda q: np.c_[-q[:, 1], q[:, 0], q[:, 2]]; w = turn(v) / (1, 1, 1.2); m = turn(n) * (1, 1, 1.2); m /= np.linalg.norm(m, axis=1, keepdims=True)
            print(name, write_md3_tris(os.path.join(OUT, name + '.md3'), [(k, w[None], m[None], uv, t)], 'hockey.png'), 'triangles', w.min(0).round(2), w.max(0).round(2))
        im = Image.open(pic); im = im.resize((2048, 2048), Image.LANCZOS) if im.width > 2048 else im; im.save(os.path.join(OUT, 'hockey.png'))


if __name__ == '__main__': main()
