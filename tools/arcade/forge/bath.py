#!/usr/bin/env python3
"""TOOL ONLY. THE BATHROOMS' FURNITURE, OUT OF THE FORGE (owner 2026-12-24 11:23: "check forge2 for props"; 14:07: "toss it", "otex and the fortge", of a first pair whose tiles and props were
painted by hand). The rooms themselves are OTEX (room_bath.py). Forge2's own pieces: the tap, the wall lamp, the door's lever and hinge (kit pt), the folded towels (kit dbp54). The rest is made here
with its Shop, as the lounge's furniture is (lounge.py).
    bath.py forge [names]      shapes and paints them: WORK/bath_<name>.png, .npz
    bath.py into  [names]      ArcadeSystems/models/rsqas/bath/*  (then bath_paint.py, for the doors' and the seats' colors)
    bath.py neon               the lines of neon
Heights are true (map height x 1.2) and squashed on the way out; MODELDEF.bath gives them back. A thing faces +y, its foot's middle at 0. CLEAN: nothing goes through grime.py."""
import math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, HERE + '/..'); os.environ.setdefault('WORK', '/tmp/bathforge'); R2 = os.environ.setdefault('FORGE2', '/home/claude/rs_forge2')
from airhockey import loft, tube, WORK, MOD  # noqa: E402
from forge2 import smooth  # noqa: E402
from forge2.smooth import Shop, fillet  # noqa: E402
OUT = os.path.join(MOD, 'models', 'rsqas', 'bath'); os.makedirs(OUT, exist_ok=True); Pi = math.pi
smooth.MATS.update({'enamel': ((.66, .67, .64), .35, .80, (.72, .73, .70), .05, .02), 'walnut': ((.040, .0165, .0058), .22, .50, (.085, .040, .016), .20, .55), 'gold': ((.30, .155, .024), .80, .80, (.50, .30, .08), .15, .08),
    'towel': ((.60, .57, .50), .02, .05, (.66, .63, .56), .05, .10), 'towelb': ((.035, .115, .070), .02, .05, (.06, .17, .11), .05, .12), 'glassm': ((.50, .44, .32), .2, .6, (.6, .55, .45), .0, .02), 'soapg': ((.05, .26, .16), .4, .8, (.1, .35, .22), .0, .02)})


def kit(s, part, mat, mesh, scale, at, turn=0, tris=2600, edge=0):          # one of the Forge's kit pieces: cm, facing -y; made smaller, turned and put in its place
    v, f = np.asarray(mesh[0], float), [tuple(int(i) for i in t) for t in mesh[1]]; a = math.radians(turn); c, d = math.cos(a), math.sin(a); v = v * scale; v = np.c_[v[:, 0] * c - v[:, 1] * d, v[:, 0] * d + v[:, 1] * c, v[:, 2]] + at
    o = s._mesh([tuple(p) for p in v], f); n = len(f)
    if n > tris: m = o.modifiers.new('d', 'DECIMATE'); m.ratio = tris / n; s._apply(o)
    return s.add(part, mat, o, edge)
def oval(cx, cy, a, b, z, n=32): return [(cx + a * math.cos(2 * Pi * i / n), cy + b * math.sin(2 * Pi * i / n), z) for i in range(n)]


def toilet(s):                                        # its back to -y, against the wall at y 0
    p = 'toilet'; y = 15
    loft(s, p, 'enamel', [oval(0, y - 1, 6.6, 9.0, 0), oval(0, y - 1, 6.8, 9.2, 1), oval(0, y - 1.5, 5.2, 7.4, 5), oval(0, y - .5, 5.6, 8.2, 9.5), oval(0, y, 7.8, 10.8, 14), oval(0, y, 8.6, 11.8, 16.6), oval(0, y, 8.6, 11.8, 18), oval(0, y, 6.6, 9.6, 18), oval(0, y, 6.0, 8.8, 15), oval(0, y - 1, 3.0, 4.2, 10.5)], .15, 2)
    s.box(p, 'enamel', -5.4, 5.4, .3, 8, 0, 16.5, edge=.8); s.box(p, 'enamel', -10.6, 10.6, .3, 7.8, 21, 40, edge=1.2); s.box(p, 'enamel', -11.4, 11.4, 0, 8.6, 40, 42.4, edge=.6); s.box(p, 'enamel', -4, 4, 1, 7, 16, 21.4, edge=.4)
    r = [[(math.cos(t) * a, y + math.sin(t) * b, z) for t in np.linspace(0, 2 * Pi, 41)[:-1]] for a, b, z in ((9.0, 12.2, 18.2), (9.1, 12.3, 19.0), (8.5, 11.7, 19.7), (6.6, 9.5, 19.7), (6.2, 9.1, 18.9), (6.3, 9.2, 18.2), (9.0, 12.2, 18.2))]           # the seat, a ring of walnut
    v = [q for g in r[:-1] for q in g]; n = 40; k = len(r) - 1; s.add(p, 'walnut', s._mesh(v, [(i * n + j, i * n + (j + 1) % n, ((i + 1) % k) * n + (j + 1) % n, ((i + 1) % k) * n + j) for i in range(k) for j in range(n)]), 0)
    c, d = math.cos(math.radians(8)), math.sin(math.radians(8)); e = lambda q, t: [(8.9 * q * math.cos(a), 10.6 - t * c - (11.4 + 11.4 * q * math.sin(a)) * d * .5, 19.6 + (11.6 + 11.6 * q * math.sin(a)) * c) for a in np.linspace(0, 2 * Pi, 41)[:-1]]     # its lid, up
    loft(s, p, 'walnut', [e(.97, 0), e(1, -.3), e(1, -.9), e(.95, -1.3)], .08)
    for x in (-3.4, 3.4): s.rod(p, 'gold', (x - .9, 6.6, 19.4), (x + .9, 6.6, 19.4), .75, 12)
    s.lathe(p, 'gold', [(0, 0), (0, 2.3), (.5, 2.3), (.7, 1.9), (.9, 1.8), (1.1, 1.3), (1.2, 0)], (0, 4.3, 42.4), (0, 0, 1), 28, .04)
    kit(s, p, 'gold', PT.tap(.07), 1.0, (-8.6, 3.2, 7), 180, 700); s.rod(p, 'gold', (-8.6, 3.2, 8), (-8.6, 3.2, 22), .42, 10)              # the water to it


def basin(s):                                         # a bowl on the counter, its foot at 0; the wall behind it (-y)
    p = 'basin'; loft(s, p, 'enamel', [oval(0, 0, 6.5, 5, 0), oval(0, 0, 8.6, 6.0, .8), oval(0, 0, 11.4, 7.7, 3), oval(0, 0, 12.6, 8.4, 5.6), oval(0, 0, 12.8, 8.6, 6.3), oval(0, 0, 12.2, 8.0, 6.5), oval(0, 0, 11.6, 7.5, 6.0), oval(0, 0, 10.0, 6.4, 3), oval(0, 0, 6.5, 4.8, 1.3), oval(0, 0, 2.0, 1.6, 1.0)], .12, 2)
    s.lathe(p, 'gold', [(0, 0), (0, 1.6), (.22, 1.6), (.3, 1.1), (.3, 0)], (0, 0, 1.0), (0, 0, 1), 24, .02)
    s.lathe(p, 'gold', [(0, 0), (0, 2.6), (.8, 2.6), (1.3, 1.7), (4.4, 1.5), (5.0, 1.9), (5.4, 1.2), (5.4, 0)], (0, -11.3, 0), (0, 0, 1), 28, .05)
    kit(s, p, 'gold', PT.tap(.045), 2.0, (0, -11.3, 8.2), 180, 5200)                                                                # the kit's own: a pillar, a cross head, its spout open
    s.lathe(p, 'soapg', [(0, 0), (0, 2.5), (.5, 2.8), (6.4, 2.8), (7.6, 1.6), (8.2, 1.1), (8.2, 0)], (17, -5, 0), (0, 0, 1), 28, .06); s.lathe(p, 'gold', [(8.2, 0), (8.2, 1.2), (9.0, 1.2), (9.2, .4), (10.4, .4), (10.4, 1.0), (10.9, 1.0), (11, 0)], (17, -5, 0), (0, 0, 1), 20, .03); s.rod(p, 'gold', (17, -5, 10.6), (17, -2.2, 10.2), .34, 10)


def door(s):                                          # a stall's: its hinge at 0, it goes along +x, 40 wide; both sides the same
    p = 'door'; x0, x1, z0, z1 = .6, 39.6, 9, 87; s.box(p, 'walnut', x0 + 3, x1 - 3, -.55, .55, z0 + 3, z1 - 3, edge=.05)
    for a, b, c, d in ((x0, x0 + 5, z0, z1), (x1 - 5, x1, z0, z1), (x0 + 5, x1 - 5, z0, z0 + 7), (x0 + 5, x1 - 5, z1 - 5, z1), (x0 + 5, x1 - 5, 44, 49)): s.box(p, 'walnut', a, b, -1, 1, c, d, edge=.22)
    for c, d in ((z0 + 7, 44), (49, z1 - 5)):         # two raised panels
        for k in (-1, 1): q = lambda e, y: [(x0 + 7 + e, k * y, c + 2 + e), (x1 - 7 - e, k * y, c + 2 + e), (x1 - 7 - e, k * y, d - 2 - e), (x0 + 7 + e, k * y, d - 2 - e)]; loft(s, p, 'walnut', [q(0, .5), q(2.2, 1.0)], .05)
    for k in (0, 180): kit(s, p, 'gold', PT.handle(.06), .85, (x1 - 3.6, -1.0 if k == 0 else 1.0, 48), k, 1500)
    for z in (19, 76): kit(s, p, 'gold', PT.hinge(.05), .8, (.4, -1.0, z), 0, 700)


def frame(s):                                         # round the mirror: 104 by 46 (map) of glass; the wall behind it
    p = 'frame'; w, h = 52, 23 * 1.2; prof = [(-1.2, 0), (-1.2, 1.4), (-.4, 2.0), (.8, 2.0), (1.6, 1.3), (2.4, 1.6), (3.4, 1.2), (3.6, 0)]
    c = [(-w, -h), (w, -h), (w, h), (-w, h)]; sg = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for i in range(4): a, b, u, v = c[i], c[(i + 1) % 4], sg[i], sg[(i + 1) % 4]; loft(s, p, 'gold', [[(a[0] + u[0] * o, y, a[1] + u[1] * o) for o, y in prof], [(b[0] + v[0] * o, y, b[1] + v[1] * o) for o, y in prof]], .05)


def sconce(s): p = 'sconce'; kit(s, p, 'gold', PT.sconce(.055), 3.0, (0, 0, 0), 180, 4200); kit(s, 'lamp', 'glassm', PT.sconce_glass(), 3.0, (0, 0, 0), 180, 1600)
def seat(s):                                          # the lounge's tub chair, a new one: green, and nobody has been at it
    import lounge as L; m = dict(smooth.MATS); smooth.MATS['tealv'] = ((.022, .105, .060), .14, .32, (.05, .18, .11), .15, .10); smooth.MATS['light'] = smooth.MATS['gold']; L.chair(s)
def towels(s): kit(s, 'towels', 'towel', DB.folded_stack(.05), 4.4, (0, 0, 3.6), 180, 5200)
def towel(s): p = 'towel'; [s.box(p, 'towelb' if k == 1 else 'towel', -6 + k * .3, 6 - k * .3, -4 + k * .2, 4 - k * .2, k * 1.7, k * 1.7 + 1.65, edge=.75) for k in range(3)]
def roll(s):                                          # on a wall at y 0
    p = 'roll'; s.lathe(p, 'paper', [(-2.7, 0), (-2.7, 2.6), (2.7, 2.6), (2.7, 0)], (0, 3.4, 0), (1, 0, 0), 28, .12); s.rod(p, 'gold', (-3.6, 3.4, 0), (3.6, 3.4, 0), .5, 12); [s.rod(p, 'gold', (x, 0, 0), (x, 3.6, 0), .45, 10) for x in (-3.4, 3.4)]; s.box(p, 'gold', -4.2, 4.2, 0, .5, -1.4, 1.4, edge=.2); s.box(p, 'paper', -2.6, 2.6, 5.85, 5.95, -4.6, 0, edge=0)


arc = lambda cx, cz, r, a0, a1, n=12: [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cz + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
G = {'W': [[(0, 1), (.22, 0), (.5, .7), (.78, 0), (1, 1)]], 'A': [[(0, 0), (.42, 1), (.84, 0)], [(.16, .36), (.68, .36)]], 'S': [arc(.36, .74, .26, 40, 270) + arc(.36, .24, .24, 90, -140)], 'H': [[(0, 0), (0, 1)], [(.7, 0), (.7, 1)], [(0, .52), (.7, .52)]], 'Y': [[(0, 1), (.38, .48), (.76, 1)], [(.38, .48), (.38, 0)]],
     'O': [[(.4 + .4 * math.cos(a), .5 + .5 * math.sin(a)) for a in np.linspace(0, 2 * Pi, 25)]], 'U': [[(0, 1), (0, .33)] + arc(.35, .35, .35, 180, 360) + [(.7, 1)]], 'R': [[(0, 0), (0, 1), (.4, 1)] + arc(.4, .75, .25, 90, -90) + [(0, .5)], [(.36, .5), (.7, 0)]], 'N': [[(0, 0), (0, 1), (.7, 0), (.7, 1)]], 'D': [[(0, 0), (0, 1), (.25, 1)] + arc(.25, .5, .5, 90, -90) + [(0, 0)]]}
def fine(q, h):                                       # corners of a bent glass tube are round
    o = []
    for a, b in zip(q, q[1:]): n = max(1, int(math.dist(a, b) * h / 1.2)); o += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
    return o + [q[-1]]
def sign(s):                                          # WASH / YOUR HANDS, two colors of tube on a dark board; it hangs on a wall at y 0 and faces +y (read along -x)
    s.box('sign', 'panel', -40, 40, 0, 1.6, -15, 17, edge=.5)
    for x in (-37, 37):
        for z in (-12.4, 14.4): s.lathe('sign', 'gold', [(0, 0), (0, 1.0), (.4, .9), (.6, 0)], (x, 1.6, z), (0, 1, 0), 16, .03)
    for w, z, h, part in (('WASH', 1.5, 11.5, 'pink'), ('YOUR HANDS', -11.0, 7.6, 'teal')):
        wd = lambda c: (max(p[0] for q in G[c] for p in q) + .30) * h if c != ' ' else .5 * h; at = -(sum(wd(c) for c in w) - .30 * h) / 2
        for c in w:
            for q in G.get(c, []): tube(s, part, 'light' if 'light' in smooth.MATS else 'glow', [(-(at + a * h), 3.4, z + b * h) for a, b in fine(q, h)], h * .058, 10)
            at += wd(c)

def stand(s):                                         # the break room's floor lamp, for the games that have not Doom 2's (owner 2026-12-24 15:06: "missing textures n shit in break room"). Seen from all round
    p = 'stand'; s.lathe(p, 'panel', [(0, 0), (0, 9.6), (1.2, 9.8), (2.4, 9.2), (3.2, 7.2), (6.4, 6.4), (7.4, 5.0), (8.2, 5.0), (8.2, 0)], (0, 0, 0), (0, 0, 1), 40, .08)
    s.lathe(p, 'gold', [(8.2, 0), (8.2, 5.6), (8.9, 5.9), (9.6, 5.6), (9.6, 0)], (0, 0, 0), (0, 0, 1), 36, .04)
    s.lathe('teal', 'light', [(9.6, 0), (9.6, 3.1), (77.0, 3.1), (77.0, 0)], (0, 0, 0), (0, 0, 1), 24, 0)
    for z in (30.5, 54.0): s.lathe(p, 'gold', [(z, 3.2), (z, 5.5), (z + .5, 5.8), (z + 1.1, 5.8), (z + 1.6, 5.5), (z + 1.6, 3.2)], (0, 0, 0), (0, 0, 1), 32, .03)
    for i in range(4): a = Pi / 4 + i * Pi / 2; x, y = 4.9 * math.cos(a), 4.9 * math.sin(a); s.rod(p, 'panel', (x, y, 8.4), (x, y, 78.4), .62, 12)
    s.lathe(p, 'gold', [(76.6, 0), (76.6, 5.6), (77.3, 5.9), (78.0, 5.6), (78.0, 0)], (0, 0, 0), (0, 0, 1), 36, .04)
    s.lathe(p, 'panel', [(78.0, 0), (78.0, 6.6), (79.2, 7.0), (82.0, 5.4), (84.4, 2.2), (84.8, 0)], (0, 0, 0), (0, 0, 1), 40, .08)
    s.lathe(p, 'gold', [(84.4, 0), (84.4, 1.5), (85.4, 1.7), (86.4, 1.0), (86.9, 0)], (0, 0, 0), (0, 0, 1), 20, .03)


MAKE = dict(stand=stand, toilet=toilet, basin=basin, door=door, frame=frame, sconce=sconce, towels=towels, towel=towel, roll=roll, seat=seat, sign=sign); SIZE = dict(stand=512, toilet=1024, basin=1024, door=1024, frame=1024, sconce=512, towels=512, towel=256, roll=256, seat=1024, sign=512)
GLOW = dict(pink=(255, 40, 140), teal=(40, 235, 235), lamp=(255, 196, 120), violet=(140, 70, 255)); smooth.MATS.setdefault('light', ((.5, .5, .5), 0, 0, (.5, .5, .5), 0, 0))


def into(names):
    from forge2.mesh import write_md3_tris
    from PIL import Image
    im = np.zeros((64, 64, 3)); u = np.linspace(0, 1, 64)                  # what glows: each color a band, dark at a tube's edge, white in its middle
    for i, c in enumerate(GLOW.values()): c = np.array(c, float); im[i * 16:i * 16 + 16] = np.clip(c * (.55 + .6 * u[:, None]) + (255 - c) * u[:, None] ** 4 * .85, 0, 255)
    Image.fromarray(im.astype(np.uint8)).save(os.path.join(OUT, 'glow.png'))
    for k in names:
        Z = np.load(os.path.join(WORK, 'bath_%s.npz' % k)); S = {str(q): [Z['%s_%d' % (q, i)] for i in range(4)] for q in Z['names']}
        for lit in (0, 1):
            sf = []
            for q, (v, n, t, f) in S.items():
                if (q in GLOW) != bool(lit): continue
                if lit: t = np.c_[.02 + .96 * np.clip(n[:, 1], 0, 1), np.full(len(n), (list(GLOW).index(q) * 16 + 8) / 64.)]
                if lit and k == 'stand': t = np.c_[.70 + .12 * np.sin(v[:, 2] * .5), t[:, 1]]          # (round, and seen from every side)
                n = n * (1, 1, 1.2); sf.append((q, np.array([v / (1, 1, 1.2)]), np.array([n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)]), t, f))
            if sf: write_md3_tris(os.path.join(OUT, k + ('_lit' if lit else '') + '.md3'), sf, 'glow.png' if lit else k + '.jpg'); print(k, 'lit' if lit else '', [(q[0], len(q[4])) for q in sf], np.concatenate([q[1][0] for q in sf]).min(0).round(1), np.concatenate([q[1][0] for q in sf]).max(0).round(1))
        Image.open(os.path.join(WORK, 'bath_%s.png' % k)).convert('RGB').save(os.path.join(OUT, k + '.jpg'), quality=92)


def neon():
    """THE NEON (owner 14:26: "soem tasteful neaon"): lines of tube along what is there already, in the rooms' own places (map units): x, y, z from the room's middle at the floor. Each line is a glass tube
    and, on what it hangs on, its glow: two strips that fade out, added to what is behind (the halls' own neon pictures, models/rsqas/hall)."""
    from forge2.mesh import write_md3_tris
    import room_bath as RB
    X0, X1, Y0, Y1 = RB.X0, RB.X1, RB.Y0, RB.Y1; OE = (-227, -387); OW = (RB.MX, -340); T = {}
    def line(room, c, pts, n, glow=11, r=.55, shut=False):   # n: out of the wall it hangs on
        p = [np.array(q, float) for q in pts]; p = p + [p[0]] if shut else p; T.setdefault((room, c), []).append((p, np.array(n, float), glow, r))
    f = lambda y, z: [(X0 + 1, y, z), (X1 - 1, y, z)]
    # on the panels' rim, all round but for the door and the mirror
    z = 49.0; line('e', 0, [(X0, RB.D0 - 5, z), (X0, Y0 + .4, z)], (1, 0, 0)); line('e', 0, [(X0 + .4, Y0, z), (X1 - .4, Y0, z)], (0, 1, 0)); line('e', 0, [(X1, Y0 + .4, z), (X1, Y1 - .4, z)], (-1, 0, 0)); line('e', 0, [(X1 - .4, Y1, z), (-165, Y1, z)], (0, -1, 0)); line('e', 0, [(X0 + .4, Y1, z), (-283, Y1, z)], (0, -1, 0))
    y = Y1 + 1.2; a, b, lo, hi, e = -281.5, -166.5, 30.6, 86, 4                                                                       # round the mirror
    line('e', 1, [(a + e, y, lo), (b - e, y, lo), (b - 1, y, lo + 1), (b, y, lo + e), (b, y, hi - e), (b - 1, y, hi - 1), (b - e, y, hi), (a + e, y, hi), (a + 1, y, hi - 1), (a, y, hi - e), (a, y, lo + e), (a + 1, y, lo + 1)], (0, -1, 0), 9, .6, True)
    line('e', 1, f(Y0 + 66, 74.2), (0, 1, 0), 0, .7)                                                                                 # over the stalls, from wall to wall
    line('e', 1, [(-277, Y1 - 24.8, 1.6), (-171, Y1 - 24.8, 1.6)], (0, -1, 0), 0); line('e', 1, [(-277, Y1 - 24.6, 28.6), (-171, Y1 - 24.6, 28.6)], (0, -1, 0), 0, .4)          # under the sinks' counter and along its edge
    q = 127.2; line('e', 2, [(-259, -403, q), (-189, -403, q), (-189, -333, q), (-259, -333, q)], (0, 0, -1), 10, .6, True)             # round the light in the ceiling
    line('w', 2, [(-419, -377.3, 1.6), (-325, -377.3, 1.6)], (0, 1, 0), 0); line('w', 2, [(-419, -377.5, 29.6), (-325, -377.5, 29.6)], (0, 1, 0), 0, .4); line('w', 2, [(-419.6, -420, z), (-324.4, -420, z)], (0, 1, 0))
    line('w', 2, [(-391, -353, q), (-353, -353, q), (-353, -315, q), (-391, -315, q)], (0, 0, -1), 9, .6, True)
    line('w', 2, [(-406, -255.2, 0), (-406, -255.2, 92), (-405, -255.2, 95), (-402, -255.2, 96), (-342, -255.2, 96), (-339, -255.2, 95), (-338, -255.2, 92), (-338, -255.2, 0)], (0, 1, 0), 10, .8)          # the doorway, seen from the break room
    for (room, c), L in T.items():
        for side in ((0, 1) if room == 'e' else (0,)):
            o = OE if room == 'e' else OW; tv, tn, tu, tf, gv, gu, gf = [], [], [], [], [], [], []
            for p, n, glow, r in L:
                for a, b in zip(p, p[1:]):
                    d = b - a; l = np.linalg.norm(d); d = d / l; s = np.cross(n, d); k = 8; i0 = len(tv)
                    for e, x in ((a - d * r * .5, 0), (b + d * r * .5, 1)):
                        for j in range(k): w = 2 * Pi * j / k; h = n * math.cos(w) + s * math.sin(w); tv.append(e + n * (r + .15) + h * r); tn.append(h); tu.append(.02 + .96 * max(0., math.cos(w)))
                    tf += [t for j in range(k) for t in ((i0 + j, i0 + (j + 1) % k, i0 + k + (j + 1) % k), (i0 + j, i0 + k + (j + 1) % k, i0 + k + j))]
                    if not glow: continue
                    i0 = len(gv); m = s * glow; gv += [a - m + n * .12, b - m + n * .12, b + m + n * .12, a + m + n * .12]; gu += [(.26, .5), (.26, .5), (.99, .5), (.99, .5)]; gf += [(i0, i0 + 1, i0 + 2), (i0, i0 + 2, i0 + 3)]
            name = {0: 'pink', 1: 'teal', 2: 'violet'}[c if c == 2 or not side else 1 - c]; band = (['pink', 'teal', 'lamp', 'violet'].index(name) * 16 + 8) / 64.
            org = np.array((o[0], o[1], 0)); mir = np.array((-1, 1, 1)) if side else np.array((1, 1, 1)); fn = {'e': ('e', 'v')[side], 'w': 'w'}[room]
            V = (np.array(tv) - org) * mir; N = np.array(tn) * mir; write_md3_tris(os.path.join(OUT, 'neon_%s%d.md3' % (fn, c)), [('t', np.array([V]), np.array([N]), np.c_[tu, np.full(len(tu), band)], np.array(tf))], 'glow.png')
            if gv: V = (np.array(gv) - org) * mir; write_md3_tris(os.path.join(OUT, 'halo_%s%d.md3' % (fn, c)), [('h', np.array([V]), np.array([np.tile((0., 0., 1.), (len(V), 1))]), np.array(gu), np.array(gf))], 'neon_%s.png' % name)
            print('neon', fn, c, name, len(tf), len(gf))


if __name__ == '__main__':
    a = sys.argv[2:] or list(MAKE)
    if sys.argv[1] == 'into': into(a)
    elif sys.argv[1] == 'neon': neon()
    else:
        from forge2.forged.mods.pt import parts as PT
        from forge2.forged.mods.dbp54 import parts as DB
        import time
        for k in a:
            t = time.time(); s = Shop(); MAKE[k](s); r = s.finish(os.path.join(WORK, 'bath_%s.png' % k), SIZE[k], 40, wear=.3); np.savez(os.path.join(WORK, 'bath_%s.npz' % k), names=np.array(list(r)), **{'%s_%d' % (q, i): v for q, w in r.items() for i, v in enumerate(w)}); print(k, {q: len(v[3]) for q, v in r.items()}, '%.0f s' % (time.time() - t), flush=True)
