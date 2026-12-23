#!/usr/bin/env python3
"""TOOL ONLY. LUCKY CLAW, the break room's crane game, made with Forge 2 after the owner's own picture of it (22_lucky_claw_kiosk.png, 2026-12-23 00:36: "we
had a coooler idea for a crane game"): a hot pink cabinet, the name in gold on black between two rows of bulbs, a window in a cyan tube, purple behind it with
slanted lines, a bin of coloured balls with guns lying in them, the board with his gold and the four rarities, a red button and a cyan one, the black PRIZE door.
The prizes lie in the balls at SPOTS (the same list is in zscript/rsqas/claw.zs).

    crane.py forge [size] | print | age | into      as airhockey.py
It faces +x. Heights are true here, divided by 1.2 on the way out: T(map height).
"""
import math, os, sys
import numpy as np
try: from scipy import ndimage as nd
except ImportError: pass
mix = lambda a, b, k: a * (1 - k) + b * k
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import airhockey as H  # noqa: E402
from airhockey import loft, tube, raster, look, streaks, shine, OUT, WORK  # noqa: E402
from forge2 import smooth  # noqa: E402
from forge2.smooth import Shop, fillet  # noqa: E402
smooth.MATS.update({'gun': ((.050, .052, .058), .60, .55, (.34, .35, .37), .80, .14), 'light': ((.5, .5, .5), .0, .0, (.5, .5, .5), .0, .0), 'pink': ((.56, .011, .108), .20, .50, (.30, .28, .28), .25, .06), **{'ball_' + k: ((.5, .5, .5), .0, .0, (.5, .5, .5), .0, .0) for k in ('red', 'white', 'purple', 'orange', 'green', 'cyan')}, 'body': ((.020, .018, .028), .22, .50, (.12, .12, .15), .20, .05)})
T = lambda m: m * 1.2
X, Y = 18.0, 20.0                        # half its depth and width
SHELF, BIN, GLASS1, TOP = T(23), 38.5, 72.0, 92.0   # the shelf's top, the window's foot, its head, the cabinet's top
CHUTE = (7.2, 16.6, 9.4, 18.4)           # x0 x1 y0 y1
SPOTS = [(10, -12), (10, 0), (1, -13), (1, -1), (1, 11), (-9, -14), (-9, -5), (-9, 4), (-9, 13)]
BALLS = ('red', 'white', 'purple', 'orange', 'green', 'cyan'); BALLCOL = dict(red=(205, 44, 38), white=(214, 212, 214), purple=(186, 66, 196), orange=(222, 146, 26), green=(74, 178, 48), cyan=(56, 156, 214))
PINK, DEEP = (200, 26, 94), (112, 14, 56)
AWAY = dict(beam=(0, 120, 60), trolley=(0, 160, 60), claw=(0, 200, 60), stick=(0, 230, 0), button=(0, 250, 0), cable=(0, 265, 0))
HINGE = (1.7, -1.3)                      # a finger's hinge: how far out, how high


def pile(x, y):                          # how high the balls lie there
    return BIN + 2.4 + 1.5 * math.sin(x * .23 + 1) * math.cos(y * .19) + 1.6 * math.exp(-((x + 9) / 7) ** 2) + .8 * math.sin(y * .5 + x * .3)


def crane(s):
    p = 'crane'
    s.box(p, 'rubber', -X + 1.6, X - 1.6, -Y + 1.6, Y - 1.6, 0, 3.2, edge=.1)
    for x in (-14, 14):
        for y in (-16, 16): s.lathe(p, 'dark', [(-.02, 0), (-.02, 2.2), (.5, 2.4), (1.0, 1.6), (1.0, 0)], (x * 1.12, y * 1.1, 0), (0, 0, 1), 20, .05)
    # ---- the cabinet, hot pink; the PRIZE door in the middle of its front
    b = s.box(p, 'pink', -X, X, -Y, Y, 3.0, SHELF - 1.0, edge=.35); face = lambda q, a, c: loft(s, '_', 'ink', [[(a, y, z) for y, z in q], [(c, y, z) for y, z in q]], 0)
    door = fillet([(-6.6, 4.8), (6.6, 4.8), (6.6, 14.6), (-6.6, 14.6)], .8, 5); s.cut(b, face(door, X - 6, X + 2)); q = [(-7.4, 4.2), (7.4, 4.2), (7.4, 15.2), (-7.4, 15.2)]; loft(s, p, 'ink', [[(X - 5.6, y, z) for y, z in q], [(X - 5.4, y, z) for y, z in q]], 0)
    rim = fillet([(-7.6, 3.8), (7.6, 3.8), (7.6, 15.6), (-7.6, 15.6)], 1.3, 6); r = loft(s, p, 'cap', [[(X - .3, y, z) for y, z in rim], [(X + .6, y, z) for y, z in rim]], .18); s.cut(r, face(door, X - 6, X + 2))
    fl = fillet([(-6.3, 5.2), (6.3, 5.2), (6.3, 14.3), (-6.3, 14.3)], .6, 5); loft(s, p, 'black', [[(X - 1.9 - (14.3 - z) * .10, y, z) for y, z in fl], [(X - 1.2 - (14.3 - z) * .10, y, z) for y, z in fl]], .16); s.rod(p, 'steel', (X - 1.4, -6.5, 14.2), (X - 1.4, 6.5, 14.2), .34, 12)
    cd = fillet([(-18.2, 4.8), (-9.6, 4.8), (-9.6, 20.6), (-18.2, 20.6)], .8, 5); loft(s, p, 'dark', [[(X - .2, y, z) for y, z in cd], [(X + .5, y, z) for y, z in cd]], .16); q = fillet([(-17.4, 5.6), (-10.4, 5.6), (-10.4, 12.0), (-17.4, 12.0)], .5, 4); loft(s, p, 'gun', [[(X + .3, y, z) for y, z in q], [(X + .8, y, z) for y, z in q]], .12)
    s.lathe(p, 'bright', [(0, 0), (0, .62), (.35, .62), (.35, .25), (.2, 0)], (X + .75, -11.5, 8.8), (1, 0, 0), 16, .04)
    for y in (-15.9, -11.9):
        q = fillet([(y - 1.6, 13.4), (y + 1.6, 13.4), (y + 1.6, 19.6), (y - 1.6, 19.6)], .5, 4); loft(s, p, 'steel', [[(X + .3, a, z) for a, z in q], [(X + .95, a, z) for a, z in q]], .14); s.box(p, 'light', X + .8, X + 1.12, y - .95, y + .95, 16.2, 19.0, edge=.05); s.box(p, 'ink', X + 1.02, X + 1.18, y - .16, y + .16, 16.6, 18.6, edge=0)
    for y in (-17.6, -10.2):
        for z in (5.4, 20.0): s.screw(p, 'steel', (X + .5, y, z), (1, 0, 0), .34, .1)
    for i in range(7): s.box(p, 'ink', X - .1, X + .06, 10.4, 17.4, 6.4 + i * 1.9, 7.3 + i * 1.9, edge=.03)
    # ---- the shelf, round at its corners, a tube along its lip
    o = [(X - 1, -Y), (X + 5.4, -Y)] + [(X + 5.4 + 4.4 * math.sin(a), -Y + 4.4 - 4.4 * math.cos(a)) for a in np.linspace(.2, math.pi / 2, 7)]; o = o + [(x, -y) for x, y in o[::-1]]; small = [(X - 1 + (x - X + 1) * .62, y * .97) for x, y in o]
    loft(s, p, 'pink', [[(x, y, SHELF - 5.4) for x, y in small], [(x, y, SHELF - 2.2) for x, y in o], [(x, y, SHELF) for x, y in o]], .3, 3); tube(s, p, 'light', [(x + .28, y * 1.004, SHELF - 1.1) for x, y in o[1:-1]], .42, 10)
    pl = fillet([(19.8, -4.2), (26.8, -4.2), (26.8, 4.2), (19.8, 4.2)], 1.6, 6); loft(s, p, 'gun', [[(a, c, SHELF - .1) for a, c in pl], [(a, c, SHELF + .12) for a, c in pl]], .05)
    for a, c in ((20.6, -3.4), (26, -3.4), (20.6, 3.4), (26, 3.4)): s.screw(p, 'steel', (a, c, SHELF + .1), (0, 0, 1), .32, .08)
    for y in (-11.5, 11.5): s.lathe(p, 'black', [(-.1, 0), (-.1, 3.7), (.18, 3.6), (.18, 0)], (23.2, y, SHELF), (0, 0, 1), 32, .05)
    # ---- the board: it leans back between the shelf and the window
    pr = [(X - 1.4, SHELF - .5), (X + 1.6, SHELF - .5), (X + .25, BIN - .7), (X - 1.4, BIN - .7)]; loft(s, p, 'pink', [[(a, -Y, z) for a, z in pr], [(a, Y, z) for a, z in pr]], .2)
    lean = lambda z: X + 1.6 - 1.35 * (z - SHELF + .5) / (BIN - SHELF - .2); q = fillet([(-17.4, SHELF + .9), (17.4, SHELF + .9), (17.4, BIN - 1.5), (-17.4, BIN - 1.5)], .3, 3); loft(s, p, 'panel', [[(lean(z) - .1, y, z) for y, z in q], [(lean(z) + .22, y, z) for y, z in q]], .06)
    # ---- the posts, the back, the bin with its balls, the chute
    for sx in (1, -1):
        for sy in (1, -1):
            c = fillet([(sx * X, sy * Y), (sx * (X - 2.0), sy * Y), (sx * (X - 2.0), sy * (Y - .8)), (sx * (X - .8), sy * (Y - .8)), (sx * (X - .8), sy * (Y - 2.0)), (sx * X, sy * (Y - 2.0))], .15, 2); loft(s, p, 'pink', [[(a, d, SHELF - 1.2) for a, d in c], [(a, d, GLASS1 + .3) for a, d in c]], .08)
    w = Y - 1.7; tube(s, p, 'light', [(X + .35, -w, BIN + .2), (X + .35, w, BIN + .2)], .42, 10)
    for a, b_ in (((X + .35, -w, GLASS1 - .6), (X + .35, w, GLASS1 - .6)), ((X + .35, -w, BIN), (X + .35, -w, GLASS1 - .4)), ((X + .35, w, BIN), (X + .35, w, GLASS1 - .4))): s.rod(p, 'light', a, b_, .42, 10, 0)
    for sy in (-1, 1): s.box(p, 'pink', -X + .8, X - .8, *sorted((sy * Y, sy * (Y - .9))), SHELF - 1.2, BIN, edge=.12)
    s.box(p, 'panel', -X + .1, -X + 1.2, -Y + .8, Y - .8, SHELF - 1.2, GLASS1 + .2, edge=.05); x0, x1, y0, y1 = CHUTE
    s.box(p, 'ink', -X + 1, X - 1.4, -Y + .9, Y - .9, BIN - 2.2, BIN - 1.8, edge=0); rng = np.random.RandomState(12); n = 0
    for lay in range(2):
        for i in range(13):
            for j in range(14):
                x = -15.0 + i * 2.6 + (lay % 2) * 1.3 + rng.uniform(-.35, .35); y = -17.2 + j * 2.7 + (i % 2) * 1.3 + rng.uniform(-.35, .35)
                if x > 15.4 or abs(y) > 17.6 or (x > x0 - 1.8 and y > y0 - 1.8): continue
                s.lathe(p, 'ball_' + BALLS[rng.randint(6)], [(-1.62, 0)] + [(-1.62 * math.cos(a), 1.62 * math.sin(a)) for a in np.linspace(.5, math.pi - .5, 5)] + [(1.62, 0)], (x, y, pile(x, y) - 1.6 - (1 - lay) * 1.9 + rng.uniform(-.5, .5)), rng.normal(size=3), 9, 0); n += 1
    s.box(p, 'ink', x0, x1, y0, y1, BIN - 1.7, BIN - 1.5, edge=0)
    for a in ((x0 - .35, x1 + .2, y0 - .35, y0), (x0 - .35, x0, y0, y1 + .2)): s.box(p, 'cap', *a, BIN - 2, BIN + 6.2, edge=.08); s.box(p, 'light', a[0] - .06, a[1] + .06, a[2] - .06, a[3] + .06, BIN + 6.1, BIN + 6.6, edge=.06)
    # ---- the head: pink, a black sign with two rows of bulbs
    hd = [(-X, GLASS1), (X + .2, GLASS1), (X + 2.8, GLASS1 + 2.2), (X + 3.6, GLASS1 + 10), (X + 2.8, TOP - 2.2), (X, TOP), (-X, TOP)]; loft(s, p, 'pink', [[(a, -Y, z) for a, z in hd], [(a, Y, z) for a, z in hd]], .3, 3); fx = lambda z: X + 2.72 + .95 * (1 - abs(z - GLASS1 - 10) / 8.4)
    fc = [(fx(z), z) for z in (GLASS1 + 1.6, GLASS1 + 10, TOP - 1.6)] + [(X + 1.6, TOP - 1.6), (X + 1.6, GLASS1 + 1.6)]; loft(s, p, 'panel', [[(a, -Y + 1.1, z) for a, z in fc], [(a, Y - 1.1, z) for a, z in fc]], .05)
    for i in range(14):
        for z, k in ((GLASS1 + 3.1, -.12), (TOP - 3.1, .12)): s.box(p, 'light', fx(z) - .3, fx(z) + .5, -17.55 + i * 2.7 - .62, -17.55 + i * 2.7 + .62, z - .62, z + .62, edge=.14)
    s.box(p, 'ink', -X + 1.2, X - .9, -Y + .9, Y - .9, GLASS1 - .15, GLASS1 + .1, edge=0)
    for sy in (-1, 1): s.box(p, 'gun', -X + 1.2, X - .9, *sorted((sy * 17.1, sy * 18.4)), GLASS1 - 1.5, GLASS1 - .1, edge=.10); s.box(p, 'steel', -X + 1.2, X - .9, *sorted((sy * 16.7, sy * 17.2)), GLASS1 - 1.3, GLASS1 - .8, edge=.05)
    for y in (-9, 9): s.box(p, 'light', -8, 8, y - .8, y + .8, GLASS1 - .4, GLASS1 - .1, edge=.05)


def moving(s):
    o = AWAY['beam']; b = lambda m, x0, x1, y0, y1, z0, z1, e=.1, p='beam', o=o: s.box(p, m, o[0] + x0, o[0] + x1, o[1] + y0, o[1] + y1, o[2] + z0, o[2] + z1, edge=e)
    for x in (-1.5, 1.5): b('gun', x - .45, x + .45, -16.9, 16.9, -.7, .7)
    for y in (-16.4, 16.4): b('dark', -2.6, 2.6, y - .9, y + .9, -.9, 1.1, .16); b('steel', -2.9, 2.9, y - .4, y + .4, -.2, .4, .08)
    o = AWAY['trolley']; t = lambda m, *a, e=.12: s.box('trolley', m, o[0] + a[0], o[0] + a[1], o[1] + a[2], o[1] + a[3], o[2] + a[4], o[2] + a[5], edge=e)
    t('cap', -2.7, 2.7, -2.7, 2.7, -2.2, -.8, e=.25); t('dark', -1.0, 1.0, -2.2, 2.2, -.8, .9); s.lathe('trolley', 'gun', [(-1.6, 0), (-1.6, 1.15), (1.6, 1.15), (1.6, 0)], (o[0], o[1], o[2] - 2.6), (0, 1, 0), 22, .08); s.lathe('trolley', 'light', [(0, 0), (0, .5), (.25, .35), (.3, 0)], (o[0] + 2.65, o[1], o[2] - 1.5), (1, 0, 0), 12, .02)
    # the claw: a head on its chain, three fingers of two bones
    o = np.array(AWAY['claw'], float)
    s.lathe('claw', 'rouge', [(-1.9, 0), (-1.9, 1.3), (-1.5, 1.9), (-.6, 2.15), (.6, 2.15), (1.3, 1.8), (1.9, .9), (2.6, .7), (2.6, 0)], o, (0, 0, 1), 32, .08); s.lathe('claw', 'rouge', [(-.25, 2.0), (-.25, 2.3), (.25, 2.3), (.25, 2.0)], o, (0, 0, 1), 32, .04); s.lathe('claw', 'light', [(-2.25, 0), (-2.15, .6), (-1.85, .9), (-1.85, 0)], o, (0, 0, 1), 20, .02)
    for i in range(3):
        a = 2 * math.pi * i / 3; c, n = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); P = lambda r, z, k: tuple(o + c * r + n * k + np.array((0, 0, z)))
        for k in (-1, 1): s.lathe('claw', 'gun', [(0, 0), (0, .62), (.3, .62), (.3, 0)], o + c * HINGE[0] + n * (k * .62 - .15) + np.array((0, 0, HINGE[1])), n, 14, .03)
        path = np.array([(HINGE[0], HINGE[1]), (3.4, -1.7), (4.9, -3.0), (5.5, -4.9), (5.2, -6.7), (4.1, -8.2), (3.0, -9.1)]); d = np.gradient(path, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); nn = np.c_[-d[:, 1], d[:, 0]]; th = np.array((.55, .55, .50, .48, .44, .36, .14))[:, None]; wd = (.48, .52, .58, .66, .78, .72, .40)
        A, B = path + nn * th, path - nn * th; loft(s, 'finger%d' % i, 'steel', [[P(*A[j], -wd[j]), P(*A[j], wd[j]), P(*B[j], wd[j]), P(*B[j], -wd[j])] for j in range(len(path))], .09); s.lathe('finger%d' % i, 'dark', [(-.75, 0), (-.75, .5), (.75, .5), (.75, 0)], o + c * 4.95 + np.array((0, 0, -3.1)), n, 12, .05); s.lathe('finger%d' % i, 'rouge', [(0, 0), (.0, .5), (.7, .42), (1.0, 0)], o + c * 3.35 + np.array((0, 0, -8.75)), (-c[0] * .75, -c[1] * .75, -.6), 12, .04)
    o = AWAY['stick']; s.lathe('stick', 'rubber', [(0, 0), (0, 2.3), (.5, 2.2), (.9, 1.6), (1.4, 1.5), (1.8, 1.0), (2.3, .9), (2.3, 0)], o, (0, 0, 1), 28, .08); s.lathe('stick', 'steel', [(1, 0), (1, .5), (7.4, .5), (7.4, 0)], o, (0, 0, 1), 16, .03); s.lathe('stick', 'rouge', [(6.7, 0), (6.8, 1.0)] + [(8.6 - 2.0 * math.cos(a), 2.0 * math.sin(a)) for a in np.linspace(.65, math.pi - .05, 12)] + [(10.6, 0)], o, (0, 0, 1), 30, 0)
    o = AWAY['button']; s.lathe('button', 'steel', [(0, 0), (0, 2.9), (.45, 2.9), (.7, 2.6), (.6, 2.25), (0, 2.25)], o, (0, 0, 1), 36, .06); s.lathe('button', 'light', [(.1, 0), (.1, 2.2), (1.2, 2.15), (1.55, 1.85), (1.75, 1.1), (1.8, 0)], o, (0, 0, 1), 32, .05)
    o = AWAY['cable']; s.lathe('cable', 'dark', [(-1.2, 0), (-1.2, .3), (0, .3), (0, 0)], o, (0, 0, 1), 8, 0)


def printed(raw, pic, surf):
    import neon as K
    from PIL import Image
    a = np.asarray(Image.open(raw).convert('RGB')).astype(np.float32) / 255; ch = lambda n: np.array(K.TIER.get(n, n), np.float32) / 255
    def put(mask, img, u, v, low=.7):
        l = np.clip(shade[mask] / max(np.percentile(shade[mask], 60) if mask.any() else 1, .004), low, 1.08)[:, None]; a[mask] = np.clip(look(img, u[mask], v[mask]) * l, 0, 1)
    def lit(mask, col, hot=.16): a[mask] = np.clip(np.asarray(col, np.float32) * 1.05 + hot, 0, 1)
    P, N, M = raster(surf['crane'], a.shape[0]); x, y, z = P[..., 0], P[..., 1], P[..., 2]; shade = a.mean(-1); lad = K.ladder(2048) / 255.; at = lambda t: lad[np.clip(t * 2047, 0, 2047).astype(int)]; R = lambda v, c, t=.05: np.abs(v - c) < t; white = (a.max(-1) - a.min(-1) < .1) & (shade > .42)
    from PIL import ImageDraw
    F = lambda f, c: Image.open(os.path.join(H.MOD, 'graphics', 'rsqas', 'RQC%s%03d.png' % (f, ord(c)))).convert('RGBA')
    def line(g, t, f, x, z, high, right=False):                 # a line of the room's own small letters, its left end and top
        k = high * g.px / 16; im = Image.new('RGBA', (16 * len(t), 16)); [im.paste(F(f, c), (i * 16, 0)) for i, c in enumerate(t) if c != ' ']; im = im.resize((int(im.width * k), int(16 * k)), Image.NEAREST); g.lay(im, x + im.width / 2 / g.px * (-1 if right else 1), z + high / 2)
    def rays(g, cx, cy, c1, c2, n=18): yy, xx = np.mgrid[0:g.h, 0:g.w].astype(np.float32) / g.px; t = np.floor((np.arctan2(yy - cy, xx - cx) / (2 * math.pi) + .5) * n * 2).astype(int) % 2; g.a = np.where(t[..., None] == 0, np.array(c1, np.float32), np.array(c2, np.float32))
    z0, z1 = 3.0, SHELF - 1.0; h = z1 - z0; px = 40; CY, GOLD = (72, 250, 250), (255, 170, 50)
    # its sides: a sunburst, three of a kind in three tiers
    for sy, who in ((-1, ('Cyan', 'Purple', 'Yellow')), (1, ('Green', 'Red', 'Abyss'))):
        g = K.Glass(2 * X, h, px, comb=0); rays(g, X, h * .9, (222, 34, 108), (170, 18, 78))
        yy, xx = np.mgrid[0:g.h, 0:g.w] / px; dot = ((xx % .7 < .35) & (yy % .7 < .35) & (yy > h * .74)) | (yy > h * .9); g.a = np.where(dot[..., None], np.array(DEEP) * .55, g.a)
        for i, t in enumerate(who):
            im = K.art(t, 'CYBRA1'); al = np.pad(np.asarray(im.getchannel('A')) > 90, 2); out = nd.binary_dilation(al, iterations=2); j = np.zeros((*out.shape, 4), np.uint8); j[out] = (6, 4, 8, 255); q = np.pad(np.asarray(im), ((2, 2), (2, 2), (0, 0))); j[al] = q[al]; g.stand(Image.fromarray(j), 6 + i * 12, h * .955, 12.8, h * .88)
        m = M & R(y, sy * Y) & (z > z0) & (z < z1); put(m, g.done(), .5 - sy * x / (2 * X), (z1 - z) / h, .8)
    # PRIZE
    g = K.Glass(12.6, 9.1, px, comb=0, ground=(4, 3, 6)); line(g, 'PRIZE', 'W', 1.3, 3.5, 2.0); g.a = np.where(g.a.mean(-1, keepdims=True) > 120, np.array((150, 52, 88)), g.a); m = M & (x > X - 2.6) & (x < X - 1.0) & (z > 5.2) & (z < 14.3) & (np.abs(y) < 6.3) & (N[..., 0] > .8); put(m, g.done(), .5 + y / 12.6, (14.3 - z) / 9.1, .8)
    # the board: his gold, the price, the four rarities, the other bet (the number itself is the game's)
    b0, b1 = SHELF + .9, BIN - 1.5; bh = b1 - b0; g = K.Glass(34.8, bh, 60, comb=0, ground=(38, 14, 30)); g.neon(lambda d, A, B, q: d.rectangle((A(.22), B(.22), A(34.58), B(bh - .22)), outline=255, width=q), GOLD, .14, .4)
    line(g, 'GOLD', 'A', 1.0, .75, 1.35); line(g, 'ONE GRAB 300', 'A', 1.0, bh - 2.0, 1.12)
    for i, (t, c) in enumerate((('COMMON', (106, 255, 78)), ('UNCOMMON', (72, 148, 255)), ('RARE', (232, 92, 255)), ('EPIC', (255, 190, 40)))): xx, zz = 20.6 + (i % 2) * 6.6, .75 + (i // 2) * 1.75; ImageDraw.Draw(q := Image.new('RGBA', (66, 66), (*c, 255))); g.lay(q, xx + .55, zz + .6); line(g, t, 'W', xx + 1.4, zz + .15, .80 if len(t) < 8 else .74)
    line(g, 'OR BET 1 LIFE:', 'R', 20.6, 4.35, .98); line(g, 'LUCKY RE-ROLL', 'W', 20.6, 5.7, .98)
    m = M & (x > X - .2) & (x < X + 2.2) & (z > b0) & (z < b1) & (np.abs(y) < 17.4) & (N[..., 0] > .8) & ~white; put(m, g.done(), .5 + y / 34.8, (b1 - z) / bh, .9)
    # behind the window: purple, slanted lines
    bh = GLASS1 - SHELF; g = K.Glass(2 * Y, bh, px, comb=0, ground=(30, 10, 62)); yy, xx = np.mgrid[0:g.h, 0:g.w].astype(np.float32) / px; g.a = mix(np.array((44, 10, 80), np.float32), np.array((16, 16, 52), np.float32), (yy / bh)[..., None]); d = np.abs((xx + yy * .45) % 3.4 - 1.7); g.a += np.clip(1 - d / .09, 0, 1)[..., None] * np.array((46, 22, 84)) * (np.sin(yy * 9) > -.3)[..., None]
    m = M & R(x, -X + 1.2) & (N[..., 0] > .9) & (z > SHELF - 1) & (z < GLASS1); put(m, g.done(), .5 + y / (2 * Y), (GLASS1 - z) / bh, .6)
    # the sign
    f0, f1 = GLASS1 + 1.6, TOP - 1.6; fh = f1 - f0; g = K.Glass(2 * Y - 2.2, fh, px, comb=0, ground=(26, 8, 34)); W0 = 'LUCKY CLAW'; im = Image.new('RGBA', (32 * len(W0) + 20, 52)); [im.paste(F('G', c), (10 + i * 32, 10), F('G', c)) for i, c in enumerate(W0) if c != ' ']
    al = np.asarray(im.getchannel('A')) > 100; yy = np.arange(52); col = np.array([(255, 255, 255), (255, 244, 150), (255, 214, 40), (255, 150, 30), (240, 70, 40)])[np.clip(((yy - 10) / 32 * 5).astype(int), 0, 4)]; q = np.zeros((52, im.width, 4), np.uint8); sh = np.roll(np.roll(al, 2, 0), 2, 1); ot = nd.binary_dilation(al, iterations=2); q[ot] = (214, 34, 74, 255); q[sh & ~ot] = (10, 2, 12, 255); q[al] = np.c_[np.broadcast_to(col[:, None], (*al.shape, 3))[al], np.full(al.sum(), 255)]
    t = Image.fromarray(q); k = 33.6 * px / t.width; t = t.resize((int(t.width * k), int(t.height * k * 1.35)), Image.NEAREST); g.glow(Y - 1.1, fh / 2, 15, 4, (200, 20, 60), .35); g.lay(t, Y - 1.1, fh / 2)
    m = M & (x > X + 2.3) & (z > f0) & (z < f1) & (np.abs(y) < Y - 1.12) & (N[..., 0] > .5) & ~white; put(m, g.done(), .5 + y / (2 * Y - 2.2), (f1 - z) / fh, .9)
    # ---- everything that is a lamp: bulbs yellow and dead brown by turns, cyan tubes, red coin slots
    bulb = M & (x > X + 2.2) & (z > GLASS1 + 2) & (z < TOP - 2) & white & ~m; k = np.round((y + 17.55) / 2.7).astype(int); on = ((k + (z > GLASS1 + 10)) % 2 == 0)[..., None]; lit(bulb, np.where(on, np.array((1, .92, .42)), np.array((.42, .20, .05)))[bulb], .0)
    t = M & white & (((np.abs(x - X - .35) < .5) & (z > BIN - .5) & (z < GLASS1)) | ((x > X + 3) & (z > SHELF - 1.62) & (z < SHELF - .6))); lit(t, np.array(CY) / 255., .12)
    t = M & (z > GLASS1 - .45) & (z < GLASS1 - .05) & (np.abs(np.abs(y) - 9) < .85) & (np.abs(x) < 8.1) & white; lit(t, (.86, .82, 1.0), .1)
    t = M & (x > X + .75) & (x < X + 1.2) & (z > 16.0) & (z < 19.2) & (y < -9) & white; lit(t, ch('Red'), .06)
    c0 = CHUTE; t = M & (z > BIN + 6.0) & (z < BIN + 6.7) & (x > c0[0] - .6) & (y > c0[2] - .6) & (x < X - .9) & (y < Y - 1) & white; lit(t, ch('Yellow'), .2)
    # ---- the balls: which is which is asked of the forge's own list; each a gloss of its own
    Z = np.load(os.path.join(WORK, 'crane_life.npz')); keys = [str(q) for q in Z['keys']]; mt = np.kron(Z['mat'], np.ones((a.shape[0] // Z['mat'].shape[0],) * 2, int))
    for k in BALLS:
        t = M & (mt == keys.index('ball_' + k)) & (z > BIN - 6) & (z < BIN + 9); n = N[t]; w = np.clip(n @ np.array((.55, -.35, .76)), 0, 1); col = np.array(BALLCOL[k]) / 255.; hid = np.clip((z[t] - (BIN - .5)) / 3.5, .22, 1); a[t] = np.clip((col * (.34 + .78 * np.clip(n[:, 2] * .5 + .5, 0, 1))[:, None] + (w ** 26)[:, None] * .85) * hid[:, None], 0, 1)
    for k, col, zlo in (('button', None, .75), ('trolley', ch('Green'), None), ('claw', ch('Red'), None)):
        P, N, M = raster(surf[k], a.shape[0]); o = AWAY[k]; r = np.hypot(P[..., 0] - o[0], P[..., 1] - o[1]); zz = P[..., 2] - o[2]
        if k == 'button': t = M & (r < 2.22) & (zz > .05); w = np.clip(N[t] @ np.array((.3, -.5, .8)), 0, 1); a[t] = np.clip(.62 + .3 * N[t][:, 2:] + (w ** 30)[:, None] * .5, 0, 1)      # white here: the game gives it its colour
        else: t = M & ((P[..., 0] - o[0] > 2.68) if k == 'trolley' else (zz < -1.9) & (r < .95) & (shade > .2)); lit(t, col, .12)
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(pic)


def main():
    what = sys.argv[1]; raw, pic, npz = (os.path.join(WORK, f) for f in ('crane_raw.png', 'crane.png', 'crane.npz'))
    if what == 'forge':
        s = Shop(); crane(s); moving(s); smooth.LOOSE = (); surf = s.finish(raw, int(sys.argv[2]) if len(sys.argv) > 2 else 2048, 96, wear=.45)
        np.savez(npz, names=np.array(list(surf)), **{'%s_%d' % (k, i): q for k, v in surf.items() for i, q in enumerate(v)}); print({k: len(v[3]) for k, v in surf.items()})
        return
    d = np.load(npz); surf = {k: [d['%s_%d' % (k, i)] for i in range(4)] for k in d['names']}
    if what == 'print': return printed(raw, pic.replace('.png', '_new.png'), surf)
    if what == 'age':
        import grime
        return grime.age(pic.replace('.png', '_new.png'), pic.replace('.png', '_life.npz'), pic, grime.CRANE(sys.modules[__name__]))
    from forge2.mesh import write_md3_tris
    from PIL import Image
    ex = lambda k, name, fr=None: print(name, write_md3_tris(os.path.join(OUT, name + '.md3'), [(q, np.array([v / (1, 1, 1.2) for v, n in fs]), np.array([(lambda m: m / np.linalg.norm(m, axis=1, keepdims=True))(n * (1, 1, 1.2)) for v, n in fs]), surf[q][2], surf[q][3]) for q, fs in k], 'crane.png'), 'triangles')
    ex([('crane', [surf['crane'][:2]])], 'crane')
    for k in ('beam', 'trolley', 'stick', 'cable'): ex([(k, [(surf[k][0] - AWAY[k], surf[k][1])])], 'crane_' + k)
    v, n, uv, tri = surf['button']; o = v - AWAY['button']; lens = (np.hypot(o[tri][..., 0], o[tri][..., 1]).max(1) < 2.23) & (o[tri][..., 2].max(1) > .7); surf['lens'], surf['ringb'] = (v, n, uv, tri[lens]), (v, n, uv, tri[~lens])
    ex([(k, [(o, n)]) for k in ('ringb', 'lens')], 'crane_button'); q = Image.open(pic).convert('RGB').resize((512, 512), Image.LANCZOS)
    for nm, c in (('red', (255, 74, 52)), ('cyan', (64, 246, 250))): Image.fromarray(np.clip(np.asarray(q) * (np.array(c) / 235.), 0, 255).astype(np.uint8)).save(os.path.join(OUT, 'crane_lens_%s.png' % nm))
    def finger(i, deg):                 # turned in about its hinge
        v, n = surf['finger%d' % i][:2]; a = 2 * math.pi * i / 3; c, w = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); h = c * HINGE[0] + np.array((0, 0, HINGE[1])); t = math.radians(deg)
        rot = lambda q: q * math.cos(t) + np.cross(w, q) * math.sin(t) + np.outer(q @ w, w) * (1 - math.cos(t)); return rot(v - AWAY['claw'] - h) + h, rot(n)
    F = (-16, -6, 4, 13); ex([('claw', [(surf['claw'][0] - AWAY['claw'], surf['claw'][1])] * len(F))] + [('finger%d' % i, [finger(i, d) for d in F]) for i in range(3)], 'crane_claw')
    # the glass: three clear sheets with a few slanted streaks, added to what is behind them
    G = 512; yy, xx = np.mgrid[0:G, 0:G] / G; t = (xx + yy * .55); k = sum(w * np.clip(1 - np.abs(t - c) / h, 0, 1) for c, h, w in ((.45, .05, 1), (.56, .018, .8), (1.02, .09, .7), (1.16, .02, .6))) * (.4 + .6 * (1 - yy)); g = np.clip(k[..., None] * np.array((38, 36, 58)) + np.array((5, 4, 9)), 0, 255).astype(np.uint8); Image.fromarray(g).save(os.path.join(OUT, 'crane_glass.png'))
    z0, z1 = BIN / 1.2 + .2, GLASS1 / 1.2 - .4; q = [[(17.6, -18.4), (17.6, 18.4)], [(-16.2, -19.6), (16.2, -19.6)], [(16.2, 19.6), (-16.2, 19.6)]]; V, UV, F = [], [], []
    for a, b in q: n = len(V); V += [(*a, z0), (*b, z0), (*b, z1), (*a, z1)]; UV += [(0, 1), (1, 1), (1, 0), (0, 0)]; F += [(n, n + 1, n + 2), (n, n + 2, n + 3)]
    V = np.array(V, float); write_md3_tris(os.path.join(OUT, 'crane_glass.md3'), [('glass', V[None], np.tile((0., 0, 1), (len(V), 1))[None], np.array(UV, float), np.array(F))], 'crane_glass.png')
    im = Image.open(pic); im = im.resize((2048, 2048), Image.LANCZOS) if im.width > 2048 else im; im.save(os.path.join(OUT, 'crane.png'))


if __name__ == '__main__': main()
