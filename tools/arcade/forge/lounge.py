#!/usr/bin/env python3
"""TOOL ONLY. THE LOUNGE (owner 2026-12-23 01:18: "some plants, couches, tables, lamps. have fun, consider it an neon arcade art project").
A long couch and a tub chair, padded in rolls; a sit-down arcade table with a game under its glass; a round table whose top is a well of light with no bottom;
a little one for the booth; a big split-leafed plant in half a toxic barrel, its veins alight, a snake plant, a cactus of neon; a lava lamp as tall as he is;
a chrome arc lamp. All ours.

    lounge.py forge [size] [names] | print [..] | age [..] | into [..] | wax
Heights are true here (map height x 1.2). Everything faces +y, its foot's middle at 0."""
import math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bar as B  # noqa: E402  (its materials)
from airhockey import loft, tube, WORK  # noqa: E402
from forge2 import smooth  # noqa: E402
from forge2.smooth import Shop, fillet  # noqa: E402
T = lambda m: m * 1.2; Pi = math.pi
smooth.MATS.update({'velvet': ((.115, .018, .250), .16, .32, (.26, .20, .30), .55, .16), 'tealv': ((.012, .190, .200), .22, .50, (.30, .34, .32), .50, .12), 'leaf': ((.012, .075, .030), .22, .55, (.05, .16, .05), .20, .30), 'soil': ((.030, .018, .010), .04, .10, (.05, .03, .02), .1, .5),
    'hazard': ((.075, .085, .080), .40, .45, (.22, .20, .18), .85, .20), 'cone': ((.34, .35, .38), .80, .70, (.45, .45, .46), .35, .06)})
circ = lambda r, z, n=28, c=(0, 0): [(c[0] + r * math.cos(2 * Pi * i / n), c[1] + r * math.sin(2 * Pi * i / n), z) for i in range(n)]
ring = lambda s, p, m, r, z, w, n=36, c=(0, 0): tube(s, p, m, circ(r, z, n, c) + [circ(r, z, n, c)[0]], w, 8)


def pads(s, p, m, y0, y1, xs, z, h):                 # a seat's rolls, front to back, round at the front
    for a, b in zip(xs, xs[1:]):
        c, r = (a + b) / 2, (b - a) / 2 - .05; f = [(-r, 0), (-r, h * .62), (-r * .8, h * .88), (0, h), (r * .8, h * .88), (r, h * .62), (r, 0)]
        loft(s, p, m, [[(c + u, y0, z + v) for u, v in f], [(c + u, y1 - 1.8, z + v) for u, v in f], [(c + u * .95, y1, z - .2 + v * .74) for u, v in f]], .35, 3)


def couch(s):
    p = 'couch'; w, z = 36, T(15); n = 10; xs = np.linspace(-w + 7, w - 7, n + 1)
    s.box(p, 'gun', -w + 1.5, w - 1.5, -10.5, 9.0, 1.2, 4.2, edge=.15); s.box(p, 'velvet', -w + .5, w - .5, -11.5, 11, 4, z - 4.4, edge=.5)
    for x in (-w + 5, w - 5):
        for y in (-8, 7): s.lathe(p, 'chrome', [(0, 0), (0, 1.3), (.5, 1.4), (1.4, .9), (1.4, 0)], (x, y, 0), (0, 0, 1), 16, .05)
    pads(s, p, 'velvet', -5, 12.4, xs[:6] - (.0,), z - 4.6, 5.0); pads(s, p, 'velvet', -5, 12.4, xs[5:], z - 4.6, 4.6)
    for a, b in zip(xs, xs[1:]):                      # the back, in the same rolls, over the top and down behind
        c, r = (a + b) / 2, (b - a) / 2 - .05; f = [(-r, -2.5), (-r, 1.6), (-r * .8, 2.7), (0, 3.2), (r * .8, 2.7), (r, 1.6), (r, -2.5)]; loft(s, p, 'velvet', [[(c + u, -6.0 - t * .15 + v, z - 1 + t) for u, v in f] for t in (0, 9, 18)] + [[(c + u * .96, -8.9 + v * .8, z + 20) for u, v in f], [(c + u * .85, -9.6 + v * .35, z + 21.6) for u, v in f]], .35, 3)
    for k in (-1, 1):                                 # the arms: fat rolls with a round face, a tube round the face
        o = lambda q, y: [(k * (w - 3.6) + (4.2 + q) * math.cos(a), y, z + 6.4 + (4.2 + q) * math.sin(a)) for a in np.linspace(0, 2 * Pi, 25)[:-1]]
        loft(s, p, 'velvet', [o(-.2, -11), o(0, -10), o(0, 10.6), o(-.5, 11.8), o(-1.8, 12.4)], .15, 2); s.box(p, 'velvet', *sorted((k * (w - .1), k * (w - 7))), -11, 10.8, 4, z + 6.4, edge=.5); q = o(-.9, 12.35); tube(s, p, 'light', q + [q[0]], .45, 8); s.lathe(p, 'chrome', [(0, 0), (0, 1.1), (.4, .9), (.55, 0)], (k * (w - 3.6), 12.3, z + 6.4), (0, 1, 0), 16, .04)
    tube(s, p, 'light', [(-w + 1.2, 9.9, 3.0), (w - 1.2, 9.9, 3.0)], .55, 8)
    for x, y, a, m in ((-20, -.5, .30, 'tealv'), (22, -.2, -.42, 'pinkv')):                        # two cushions thrown on it
        q = fillet([(-6.4, 0), (6.4, 0), (6.4, 12.8), (-6.4, 12.8)], 2.2, 5); ca, sa = math.cos(a), math.sin(a); f = lambda d, k_: [(x + (u * k_) * ca - ((v - 6.4) * k_) * sa * .4, y - 1.6 + d - v * .28, z + 1.4 + 6.4 + (v - 6.4) * k_ + u * k_ * sa * .4) for u, v in q]; R = [(-2.5, .12), (-2.4, .40), (-2.1, .66), (-1.5, .86), (-.7, .97), (0, 1), (.7, .97), (1.5, .86), (2.1, .66), (2.4, .40), (2.5, .12)]; loft(s, p, m, [f(d_, k_) for d_, k_ in R], 0)


def chair(s):
    p = 'chair'; z = T(15); n = 11; R = 13.6; an = np.radians(np.linspace(-28, 208, n + 1) + 180)
    s.lathe(p, 'gun', [(0, 0), (0, 10.5), (1, 11), (1.6, 10.6), (2.0, 3), (3.4, 2.4), (3.4, 0)], (0, 0, 0), (0, 0, 1), 32, .08); ring(s, p, 'light', 11.0, 5.2, .5); s.lathe(p, 'tealv', [(3.6, 0), (3.6, 11.6), (5.2, 13.4), (z - 3.4, 13.6), (z - 3.0, 12.6), (z - 3.0, 0)], (0, 0, 0), (0, 0, 1), 36, .3)
    s.lathe(p, 'tealv', [(z - 3.2, 0), (z - 3.2, 10.6), (z - 2.2, 11.8), (z + .2, 11.8), (z + 1.6, 10.2), (z + 2.0, 7), (z + 2.1, 0)], (0, .8, 0), (0, 0, 1), 36, .3)
    for i in range(n):                                # the back wraps round in rolls, highest behind, falling to the arms
        a = (an[i] + an[i + 1]) / 2; b = R * (an[1] - an[0]) / 2 - .02; h = 9.5 + 11.5 * max(0, math.cos((i - (n - 1) / 2) / (n / 2) * 1.35)) ** 1.3; o = np.array((math.cos(a), math.sin(a), 0)); t = np.array((-o[1], o[0], 0)); f = [(-b, 1.7), (-b, -1.4), (-b * .8, -2.4), (0, -2.9), (b * .8, -2.4), (b, -1.4), (b, 1.7), (0, 2.2)]
        loft(s, p, 'tealv', [[tuple(o * (R + q * k + l) + t * u * k + (0, 0, z - 4 + e)) for u, q in f] for e, k, l in ((0, 1, -.6), (h * .5, 1, 0), (h, 1, .7), (h + 1.8, .82, .9), (h + 2.6, .4, .9))], .3, 3)


def arcade(s):                                        # the sit-down table: 36 x 24, players at its ends; its game is a surface of its own
    p = 'arcade'; w, d, z = 17.5, 12, T(24); o = lambda k, r=3.2: fillet([(-w - k, -d - k), (w + k, -d - k), (w + k, d + k), (-w - k, d + k)], r + k, 6); up = lambda m, R, e=.12, seg=None, q=p: loft(s, q, m, [[(x, y, zz) for x, y in o(k)] for k, zz in R], e, seg)
    up('panel', [(-3.4, 5), (-3.4, z - 3)], .1); up('gun', [(-2.2, 3.6), (-1.6, 5.4)], .1); rim = up('black', [(-.6, z - 3.4), (0, z - 2.6), (0, z - .5), (-.4, z)], .12, 2)
    for k in (z - 2.9, 5.2): q = [(x, y, k) for x, y in (o(.15) if k > 10 else o(-1.4))]; tube(s, p, 'light', q + [q[0]], .42, 8)
    q = fillet([(-11, -8.4), (11, -8.4), (11, 8.4), (-11, 8.4)], .6, 3); loft(s, 'screen', 'light', [[(x, y, z - .10) for x, y in q], [(x, y, z + .06) for x, y in q]], 0); q = fillet([(-12.2, -9.6), (12.2, -9.6), (12.2, 9.6), (-12.2, 9.6)], 1.4, 5); loft(s, p, 'ink', [[(x, y, z - .3) for x, y in q], [(x, y, z + .03) for x, y in q]], 0)
    for x in (-13, 13):
        for y in (-7.5, 7.5): s.lathe(p, 'gun', [(0, 0), (0, 2.0), (.8, 2.0), (1.2, .8), (5, .8), (5, 0)], (x, y, 0), (0, 0, 1), 18, .05); s.lathe(p, 'chrome', [(0, 0), (0, .55), (.25, .45), (.3, 0)], (x * 1.19, y * 1.37, z + .0), (0, 0, 1), 12, .02)
    for k in (-1, 1):                                 # a stick and two buttons under each end
        s.box(p, 'gun', *sorted((k * (w - 3.0), k * (w + 4.4))), -7.4, 7.4, z - 7.2, z - 5.8, edge=.35); x = k * (w + 1.8); s.lathe(p, 'ink', [(0, 0), (0, 1.3), (.12, 1.3), (.12, 0)], (x, -3.8 * k, z - 5.8), (0, 0, 1), 18, 0); s.rod(p, 'chrome', (x, -3.8 * k, z - 5.8), (x, -3.8 * k, z - 3.6), .26, 10); s.lathe(p, 'red' if k > 0 else 'mint', [(-.9, 0), (-.6, .66), (0, .9), (.6, .66), (.9, 0)], (x, -3.8 * k, z - 3.0), (0, 0, 1), 16, .02)
        for i, m in enumerate(('yellow', 'pinkv')): s.lathe(p, 'gun', [(0, 0), (0, 1.0), (.2, 1.0), (.2, 0)], (x, k * (1.6 + i * 2.6), z - 5.8), (0, 0, 1), 18, .02); s.lathe(p, m, [(.1, 0), (.1, .74), (.5, .66), (.6, 0)], (x, k * (1.6 + i * 2.6), z - 5.8), (0, 0, 1), 18, .03)
    s.box(p, 'steel', -4.6, 4.6, d - 3.5, d - 3.0, 9, z - 7, edge=.12)              # the coin door
    for x in (-2, 2): s.box(p, 'black', x - 1.2, x + 1.2, d - 3.05, d - 2.75, 15, 18.4, edge=.08); s.box(p, 'light', x - .8, x + .8, d - 2.8, d - 2.65, 15.8, 17.8, edge=.02)
    s.box(p, 'ink', -1.6, 1.6, d - 3.05, d - 2.9, 10.4, 12.6, edge=0)


def well(s):                                          # the table with no bottom
    p = 'well'; z = T(14); s.lathe(p, 'gun', [(0, 0), (0, 10), (.8, 10.4), (1.6, 9.6), (2.4, 5.2), (z - 5.5, 4.4), (z - 4.6, 9), (z - 4.6, 0)], (0, 0, 0), (0, 0, 1), 40, .10)
    s.lathe(p, 'black', [(z - 4.8, 0), (z - 4.8, 14.4), (z - 4.0, 15.4), (z - 1.2, 15.6), (z - .3, 15.2), (z, 14.4), (z, 0)], (0, 0, 0), (0, 0, 1), 48, .10); s.lathe('top', 'light', [(z - .2, 0), (z - .2, 13.6), (z + .05, 13.6), (z + .05, 0)], (0, 0, 0), (0, 0, 1), 48, 0)
    ring(s, p, 'light', 15.5, z - 2.6, .55, 48); ring(s, p, 'chrome', 13.9, z + .05, .30, 48); s.lathe(p, 'paper', [(0, 0), (0, 1.9), (.12, 1.9), (.12, 0)], (6, 7, z + .06), (0, 0, 1), 20, 0)
    s.lathe(p, 'alcan' if 'alcan' in smooth.MATS else 'red', [(0, 0), (0, 1.1), (.2, 1.3), (4.4, 1.3), (4.8, 1.05), (4.8, 0)], (-9.6, 6.0, z + .05), (0, 0, 1), 18, .04); s.lathe(p, 'mint', [(-1.3, 0), (-1.3, 1.1), (-1.1, 1.3), (3.0, 1.3), (3.4, 1.05), (3.4, 0)], (8.0, -7.0, z + 1.35), (.8, .6, 0), 18, .04)


def side(s):
    p = 'side'; z = T(25); s.lathe(p, 'gun', [(0, 0), (0, 7.4), (.6, 7.6), (1.4, 5.2), (2.0, 1.4), (z - 3, 1.2), (z - 1.6, 4), (z - 1.6, 0)], (0, 0, 0), (0, 0, 1), 32, .08); s.lathe(p, 'terrazzo', [(z - 1.8, 0), (z - 1.8, 9.2), (z - 1.4, 9.7), (z - .4, 9.7), (z, 9.3), (z, 0)], (0, 0, 0), (0, 0, 1), 40, .10); ring(s, p, 'light', 9.75, z - .9, .42, 40)
    s.lathe(p, 'gun', [(0, 0), (0, 2.2), (.7, 2.5), (1.1, 2.4), (.9, 1.9), (.4, 1.7), (.4, 0)], (-4, 3, z), (0, 0, 1), 20, .05); s.rod(p, 'paper', (-4.4, 3, z + 1.0), (-6.6, 4.6, z + 1.6), .2, 8)


def leaf(s, p, m, c, w, fold=.22, th=.10, glow=None, split=0, vein=.13):
    """a leaf along the points c, w(t) half its width; split: so many fingers a side"""
    c = np.array(c, float); n = len(c); d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); side_ = np.cross(d, (0, 0, 1.)); side_ /= np.maximum(np.linalg.norm(side_, axis=1, keepdims=True), 1e-6); side_ = side_[n // 3] * .7 + side_ * .3; nn = np.cross(side_, d); t = np.linspace(0, 1, n); R = []; tip = []
    for i in range(n):
        k = w(t[i]) * ((.50 if split and i % 2 else 1.0)); a = c[i] + d[i] * (k * .35 if split else 0); R.append([tuple(a - side_[i] * k + nn[i] * fold * k), tuple(c[i] + nn[i] * th), tuple(a + side_[i] * k + nn[i] * fold * k), tuple(c[i] - nn[i] * th)])
        if split and i % 2 == 0 and 0 < i < n - 1: tip += [(c[i] + nn[i] * (th + .05), a + q * side_[i] * k * .92 + nn[i] * (fold * k * .92 + .12)) for q in (-1, 1)]
    loft(s, p, m, R, 0)
    if glow: tube(s, p, 'light', [tuple(q + e * (th + vein * .4)) for q, e in zip(c, nn)], vein, 5); [s.rod(p, 'light', tuple(a), tuple(b), vein * .62, 5, 0) for a, b in tip]


def barrel(s, p, h, r=9.6):                           # the lower half of a toxic barrel, its cut lip bent
    s.lathe(p, 'hazard', [(0, 0), (0, r - .3), (.4, r), (h * .30, r), (h * .34, r + .6), (h * .38, r), (h * .70, r), (h * .74, r + .6), (h * .78, r), (h, r + .1), (h, r - .8), (h - 3, r - .8), (h - 3, 0)], (0, 0, 0), (0, 0, 1), 36, .06); s.lathe(p, 'soil', [(h - 3.4, 0), (h - 3.4, r - .7), (h - 2.4, r - .8), (h - 1.7, 0)], (0, 0, 0), (0, 0, 1), 24, .1); ring(s, p, 'light', r - 1.0, h - 1.9, .34, 36)


def monstera(s):
    p = 'monstera'; h = T(17); barrel(s, p, h, 10.4); r = np.random.RandomState(12)
    for i in range(17):
        a = i * 2.39996 + r.uniform(-.2, .2); e = i / 16.; reach = r.uniform(9, 15) * (1.15 - .55 * e); rise = h + 9 + 40 * e + r.uniform(-3, 3); o = np.array((math.cos(a), math.sin(a), 0)); b0 = o * r.uniform(1, 3) + (0, 0, h - 2.4); b1 = o * reach + (0, 0, rise); q = [(1 - t) ** 2 * b0 + 2 * t * (1 - t) * (o * reach * .18 + (0, 0, rise * .92)) + t * t * b1 for t in np.linspace(0, 1, 9)]; tube(s, p, 'leaf', [tuple(v) for v in q], .36 - .1 * e, 6)
        L = r.uniform(13, 17.5) * (1.05 - .35 * e); c = [b1 + o * L * (t * .86) + (0, 0, L * (.16 * t - .62 * t * t)) for t in np.linspace(0, 1, 11)]; leaf(s, p, 'leaf', c, lambda t: L * .52 * math.sin(Pi * min(1, .10 + .90 * t) ** .62) + .15, .18, .09, True, 7, .15)


def snake(s):
    p = 'snake'; h = T(12); s.lathe(p, 'tealv', [(0, 0), (0, 6), (1, 6.6), (h - 1.4, 8.4), (h - 1.2, 9.0), (h, 9.0), (h, 7.8), (h - 2.6, 7.6), (h - 2.6, 0)], (0, 0, 0), (0, 0, 1), 32, .08); s.lathe(p, 'soil', [(h - 3, 0), (h - 3, 7.5), (h - 2.0, 7.5), (h - 1.4, 0)], (0, 0, 0), (0, 0, 1), 20, .1); ring(s, p, 'light', 8.95, h - 2.0, .32, 36); r = np.random.RandomState(3)
    for i in range(15):
        a = i * 2.4; q = math.sqrt(i / 15.) * 5.2; o = np.array((math.cos(a), math.sin(a), 0)); H_ = r.uniform(20, 38) * (1.05 - .3 * q / 5.2); tw = r.uniform(0, 2 * Pi); wv = r.uniform(.5, 1.4); w = r.uniform(1.5, 2.1); R, E1, E2 = [], [], []
        for t in np.linspace(0, 1, 11):
            c = o * (q + t * t * q * .75) + (wv * math.sin(t * 5 + i), wv * math.cos(t * 4 + i) * .6, h - 2.4 + H_ * t); k = w * (.72 + .5 * math.sin(Pi * min(t * 1.02, 1) ** .8)) * min(1, (1 - t) * 4.5) + .05; b = tw + t * 1.1; u = np.array((math.cos(b), math.sin(b), 0)); v = np.array((-u[1], u[0], 0)); R.append([tuple(c - u * k + v * k * .3), tuple(c + v * .1), tuple(c + u * k + v * k * .3), tuple(c - v * .16)]); E1.append(tuple(c - u * k + v * k * .3)); E2.append(tuple(c + u * k + v * k * .3))
        loft(s, p, 'leaf', R, 0); tube(s, p, 'light', E1 + E2[::-1], .13, 5)


def cactus(s):
    p = 'cactus'; h = T(13); s.lathe(p, 'gun', [(0, 0), (0, 7.4), (h, 9), (h, 8.2), (h - 2.4, 8), (h - 2.4, 0)], (0, 0, 0), (0, 0, 1), 8, .15); s.lathe(p, 'soil', [(h - 3, 0), (h - 3, 7.6), (h - 1.9, 7.6), (h - 1.6, 0)], (0, 0, 0), (0, 0, 1), 20, .1)
    def limb(path, r, k=9):                           # ribbed; a tube of light in every valley
        c = np.array(path, float); d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); R = []; V = [[] for _ in range(k)]; n = len(c); s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
        for i, (q, e) in enumerate(zip(c, d)):
            u = np.cross(e, (0, 1, 0)); u = u / np.linalg.norm(u) if np.linalg.norm(u) > .1 else np.array((1., 0, 0)); v = np.cross(e, u); g = max(s_[-1] - s_[i], 0) / r; f = math.sqrt(max(0, 1 - (1 - min(g, 1)) ** 2)) * r + .06; R.append([tuple(q + f * (1.0 if j % 2 else .74) * (u * math.cos(Pi * j / k) + v * math.sin(Pi * j / k))) for j in range(2 * k)])
            for j in range(k): a = 2 * Pi * j / k; V[j].append(tuple(q + (f * .80 + .05) * (u * math.cos(a) + v * math.sin(a))))
        loft(s, p, 'leaf', R, 0); [tube(s, p, 'light', q[:-1], .17, 5) for q in V]
    z = h - 2; limb([(0, 0, z + t) for t in (0, 6, 14, 22, 30, 38, 44, 47, 49, 50.2, 50.8)], 4.6, 10)
    for k, b, L_ in ((1, 17, 20), (-1, 25, 15)): limb([(k * 3.5, 0, z + b), (k * 7, 0, z + b + .3), (k * 9.4, 0, z + b + 2), (k * 10.4, 0, z + b + 5)] + [(k * 10.6, 0, z + b + 5 + t * (L_ - 5)) for t in (.25, .5, .72, .86, .95, .99, 1.0)], 2.7, 8)
    for x, y, zz, m in ((0, 0, z + 51, 'pinkv'), (10.6, 0, z + 37.3, 'yellow'), (-10.6, 0, z + 40.3, 'pinkv')):                  # and it flowers
        for a in np.arange(7) * 2 * Pi / 7: o = np.array((math.cos(a), math.sin(a), 0)); leaf(s, p, m, [np.array((x, y, zz)) + o * 2.6 * t + (0, 0, 1.9 * t - 1.2 * t * t) for t in np.linspace(0, 1, 6)], lambda t: .95 * math.sin(Pi * (.12 + .86 * t)) + .04, .3, .06)
        s.lathe(p, 'light', [(0, 0), (0, .6), (.7, .5), (.9, 0)], (x, y, zz), (0, 0, 1), 10, 0)


def lava(s):                                          # its metal alone; the wax and the glass are made by `wax`
    p = 'lava'; z = T(58); s.lathe(p, 'cone', [(0, 0), (0, 9.2), (.7, 9.6), (1.6, 9.2), (11, 4.6), (12.2, 4.9), (13, 5.2), (20, 7.4), (21, 7.6), (21, 6.8), (20, 0)], (0, 0, 0), (0, 0, 1), 44, .06); s.lathe(p, 'cone', [(z - 8.6, 0), (z - 8.6, 3.9), (z - 8.4, 4.4), (z - 1, 2.7), (z, 2.2), (z + .2, 0)], (0, 0, 0), (0, 0, 1), 40, .06)
    ring(s, p, 'light', 9.6, 1.0, .5, 44); ring(s, p, 'light', 7.7, 20.6, .4, 44); ring(s, p, 'light', 4.5, z - 8.2, .32, 36)
    for a in np.arange(12) * Pi / 6: s.lathe(p, 'ink', [(0, 0), (0, .55), (.1, .55), (.1, 0)], (6.75 * math.cos(a) * 1.02, 6.75 * math.sin(a) * 1.02, 6.4), (math.cos(a), math.sin(a), .5), 12, 0)


def arc(s):                                           # stands behind, leans out over the couch: +y is out
    p = 'arc'; s.lathe(p, 'black', [(0, 0), (0, 9.4), (.5, 9.8), (2.4, 9.8), (3.0, 9.2), (3.0, 0)], (0, 0, 0), (0, 0, 1), 40, .08); ring(s, p, 'light', 9.9, 1.4, .42, 40); H_ = T(82); q = [(0, 0, 2.6), (0, 0, 20), (0, 0, 45), (0, .8, 62)] + [(0, 17 - 16.2 * math.cos(a), 62 + (H_ - 62) * math.sin(a)) for a in np.linspace(.15, 2.0, 12)]; tube(s, p, 'chrome', q, .72, 12); e = np.array(q[-1]); c = e + (0, 1.2, -8.4)
    s.lathe(p, 'brass', [(-1.0, 0), (-1.0, 2.6), (.6, 2.0), (2.2, 1.0), (2.4, 0)], tuple(c + (0, 0, 6.4)), (0, 0, 1), 24, .05); s.lathe(p, 'light', [(-6.6, 0)] + [(-6.6 * math.cos(a), 6.6 * math.sin(a)) for a in np.linspace(.15, 2.9, 14)] + [(6.4, 0)], tuple(c), (0, 0, 1), 32, 0)
    for k in (-3.2, 0, 3.2): ring(s, p, 'gun', math.sqrt(6.6 ** 2 - k * k) + .12, c[2] + k, .20, 36, (0, c[1]))
    tube(s, p, 'ink', [(0, c[1] + 2.2, c[2] - 6), (0, c[1] + 2.2, c[2] - 14)], .12, 5) if False else s.rod(p, 'brass', (2.4, c[1], c[2] + 5.4), (2.4, c[1], c[2] - 12), .10, 6); s.lathe(p, 'brass', [(-.7, 0), (0, .6), (.7, 0)], (2.4, c[1], c[2] - 12.4), (0, 0, 1), 10, 0)


# ---------------------------------------------------------------------------------------- POOL (owner 01:47: "find us a pool table, lol, and model us a pool cue and balls")
# after photographs of a coin-operated bar table, seven foot: a boxed cabinet leaning in to its foot, square legs, steel corners, the coin slide, the window the balls lie in
smooth.MATS.update({'felt': ((.060, .012, .130), .03, .12, (.10, .05, .16), .25, .10), 'maple': ((.42, .27, .12), .25, .60, (.30, .20, .10), .25, .12)})
POCKET = [(x, y) for x in (-33.6, 33.6) for y in (-17.0, 17.0)] + [(0, -17.9), (0, 17.9)]


def pool(s):
    p = 'pool'; b, L, W, rt = T(22.1), 39.4, 22.8, T(23.4); box = lambda m, x0, x1, y0, y1, z0, z1, e=.12: s.box(p, m, x0, x1, y0, y1, z0, z1, edge=e); out = lambda k, r=1.6: fillet([(-L - k, -W - k), (L + k, -W - k), (L + k, W + k), (-L - k, W + k)], r, 5)
    def holes(o, z0=b - 5.2, r=2.45):
        for x, y in POCKET: s.cut(o, s.lathe('_', 'ink', [(z0, 0), (z0, r), (b + 9, r), (b + 9, 0)], (x, y, 0), (0, 0, 1), 28, 0))
    up = lambda m, R, e=.14, seg=2: loft(s, p, m, [[(x, y, z) for x, y in out(k)] for k, z in R], e, seg)
    holes(up('panel', [(-4.2, 9.6), (-1.0, b - 1.2), (-1.0, b - .55)])); up('gun', [(-4.6, 8.8), (-3.9, 10.2)], .1); holes(box('felt', -L + 2.4, L - 2.4, -W + 2.4, W - 2.4, b - .6, b, .02))
    # the frame: four boards and the steel over their corners
    for k in (-1, 1): holes(box('black', -L, L, *sorted((k * 18.6, k * W)), b - .7, rt, .22)); holes(box('black', *sorted((k * 35.2, k * L)), -W + 4.3, W - 4.3, b - .7, rt, .22))
    for sx in (-1, 1):
        for sy in (-1, 1): q = fillet([(33.4, 18.2), (L + .35, 18.2 - 3.6), (L + .35, W + .35), (33.4 - 3.0, W + .35), (33.4 - 3.0, 18.9)], .5, 3); holes(loft(s, p, 'steel', [[(sx * x, sy * y, z) for x, y in q] for z in (rt - 1.7, rt + .30)], .18, 2), r=2.65); [s.screw(p, 'dark', (sx * x, sy * y, rt + .3), (0, 0, 1), .32, .08) for x, y in ((L - 1.2, 17.4), (32.0, W - 1.2))]
    for sy in (-1, 1): q = fillet([(-3.6, 18.9), (3.6, 18.9), (3.6, W + .3), (-3.6, W + .3)], .4, 3); holes(loft(s, p, 'steel', [[(x, sy * y, z) for x, y in q] for z in (rt - 1.7, rt + .26)], .16, 2), r=2.65)
    # the cushions: cloth over rubber, a nose, their ends cut to the pockets
    nose = [(0, b + .75), (0, b + 1.42), (2.1, rt + .02), (2.3, rt - .1), (2.3, b - .1), (1.2, b - .1)]
    for k in (-1, 1):
        for a, c in ((-31.0, -2.1), (2.1, 31.0)): e = lambda x, d: [(x + d * u * .62, k * (16.6 + u), z) for u, z in nose]; loft(s, p, 'felt', [e(a, -1 if a < -3 else -.5), e(c, 1 if c > 3 else .5)], .06)
        e = lambda y, d: [(k * (33.2 + u), y + d * u * .62, z) for u, z in nose]; loft(s, p, 'felt', [e(-14.4, -1), e(14.4, 1)], .06)
    for x, y in POCKET: s.lathe(p, 'rubber' if 'rubber' in smooth.MATS else 'black', [(b - 5.1, 0), (b - 5.1, 2.40), (b - .1, 2.40), (b - .1, 2.12), (b - 4.4, 2.0), (b - 4.4, 0)], (x, y, 0), (0, 0, 1), 28, .05)
    for i in range(1, 8):                             # the sights, lit
        if i != 4: [s.lathe(p, 'light', [(0, 0), (0, .42), (.06, .42), (.06, 0)], (-33.2 + i * 8.3, k * 20.9, rt - .01), (0, 0, 1), 4, 0) for k in (-1, 1)]
    for i in (1, 2, 3): [s.lathe(p, 'light', [(0, 0), (0, .42), (.06, .42), (.06, 0)], (k * 37.4, -16.6 + i * 8.3, rt - .01), (0, 0, 1), 4, 0) for k in (-1, 1)]
    for k, z, r in ((.15, b - .95, .42), (-3.6, 10.4, .45)): q = [(x, y, z) for x, y in out(k)]; tube(s, p, 'light', q + [q[0]], r, 8)
    for x in (-29.5, 29.5):
        for y in (-13.6, 13.6): loft(s, p, 'gun', [[(x + u * k, y + v * k, z) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for k, z in ((1.9, 1.4), (3.1, 9.4))], .22, 2); s.lathe(p, 'chrome', [(0, 0), (0, 1.7), (.6, 1.8), (1.0, .9), (1.6, .9), (1.6, 0)], (x, y, 0), (0, 0, 1), 18, .04)
    # the coin slide at one end, the long window on one side with a ledge under it
    s.box(p, 'steel', L - 3.0, L - 1.0, -5.0, 5.0, 15.0, 22.6, edge=.18); s.box(p, 'chrome', L - 1.4, L + 2.2, -3.4, 3.4, 17.0, 18.2, edge=.14)
    for i in range(4): s.box(p, 'ink', L - .2, L + 1.8, -2.9 + i * 1.55, -1.85 + i * 1.55, 18.1, 18.26, edge=0)
    s.box(p, 'light', L - 1.05, L - .92, -3.8, 3.8, 20.2, 21.8, edge=0); s.box(p, 'ink', -26, 2, -W + 1.0, -W + 1.9, 14.4, 19.2, edge=.05); s.box(p, 'steel', -27, 3, -W - .1, -W + 1.9, 13.2, 14.2, edge=.12); s.box(p, 'steel', -27, 3, -W + .6, -W + 1.9, 19.2, 20.0, edge=.10)


def poolkit(s):                                       # the lamp over it (true place), a cue (its tip at 0,60,60, its butt towards -x), a rack of them (on the wall, its foot's middle at 0,120,0, facing -y)
    p = 'lamp'; z0, z1 = T(66), T(75); q = lambda a, b_, z: [(-a, -b_, z), (a, -b_, z), (a, b_, z), (-a, b_, z)]
    loft(s, p, 'panel', [q(25, 8.4, z0), q(25, 8.4, z0 + 2.6), q(19.5, 3.0, z1), q(19.5, 3.0, z1 + .5)], .10); loft(s, p, 'light', [q(23.6, 7.0, z0 - .12), q(23.6, 7.0, z0 + .2)], 0)
    for z, a, b_ in ((z0 + .1, 25.1, 8.5), (z0 + 2.6, 25.1, 8.5)): c = [np.array(v) for v in q(a, b_, z)]; [s.rod(p, 'brass', tuple(c[i]), tuple(c[(i + 1) % 4]), .30, 8) for i in range(4)]
    c, d = q(25, 8.4, z0 + 2.6), q(19.5, 3.0, z1); [s.rod(p, 'brass', c[i], d[i], .26, 8) for i in range(4)]; s.box(p, 'brass', -20, 20, -3.4, 3.4, z1 + .3, z1 + 1.0, edge=.15)
    for x in (-15, 15): s.rod(p, 'brass', (x, 0, z1 + .8), (x, 0, T(192)), .28, 8); s.lathe(p, 'brass', [(0, 0), (0, 1.4), (1, .5), (1, 0)], (x, 0, z1 + .9), (0, 0, 1), 14, .04)
    cue = lambda p, at, ax: (s.lathe(p, 'mint', [(0, 0), (0, .20), (.18, .25), (.4, .25), (.4, 0)], at, ax, 12, 0), s.lathe(p, 'white', [(.4, 0), (.4, .25), (1.5, .26), (1.5, 0)], at, ax, 12, 0), s.lathe(p, 'maple', [(1.5, 0), (1.5, .26), (27.5, .44), (27.5, 0)], at, ax, 12, 0), s.lathe(p, 'brass', [(27.5, 0), (27.5, .47), (28.3, .47), (28.3, 0)], at, ax, 14, .03), s.lathe(p, 'black', [(28.3, 0), (28.3, .46), (48.2, .66), (48.2, 0)], at, ax, 14, 0),
        [s.lathe(p, 'light', [(z, 0), (z, r), (z + w, r), (z + w, 0)], at, ax, 14, 0) for z, r, w in ((29.6, .50, .35), (31, .52, .9), (32.6, .54, .35), (43.6, .65, .35), (44.6, .66, 1.6), (46.8, .68, .35))], s.lathe(p, 'rubber' if 'rubber' in smooth.MATS else 'black', [(48.2, 0), (48.2, .68), (49, .62), (49, 0)], at, ax, 14, .05))
    cue('cue', (0, 60, 60), (-1, 0, 0)); p = 'rack'; y = 120; s.box(p, 'panel', -17, 17, y - 1.0, y, T(22), T(76), edge=.15); s.box(p, 'steel', -17.5, 17.5, y - 4.2, y, T(22), T(22) + 1.6, edge=.2); s.box(p, 'steel', -17.5, 17.5, y - 3.4, y, T(58), T(58) + 1.2, edge=.2)
    tube(s, p, 'light', [(-16, y - 1.1, T(74.6)), (-16, y - 1.1, T(24.6)), (16, y - 1.1, T(24.6)), (16, y - 1.1, T(74.6)), (-16, y - 1.1, T(74.6))], .34, 8)
    for i, x in enumerate((-12.5, -7.5, 7.5, 12.5)): cue(p, (x, y - 2.5, T(22) + 50.6), (0, 0, -1))
    for i in range(5): s.box(p, 'mint' if i % 2 else 'pinkv', -4.6 + i * 1.9, -3.2 + i * 1.9, y - 3.4, y - 2.0, T(58) + 1.2, T(58) + 2.5, edge=.12)


def jukebox(s):                                       # an arched one, bubbles going up its sides, a star for a grille
    p = 'juke'; arch = lambda w, sp, foot=5.0, n=17: [(-w, foot)] + [(-w * math.cos(a), sp + w * math.sin(a)) for a in np.linspace(0, Pi, n)] + [(w, foot)]; sl = lambda m, P_, y0, y1, e=.15, q=p: loft(s, q, m, [[(x, y0, z) for x, z in P_], [(x, y1, z) for x, z in P_]], e, 2)
    s.box(p, 'gun', -17.5, 17.5, -10, 9.6, 0, 5.2, edge=.4); body = sl('plank', arch(17, 41), -9.5, 6.2, .4); sl('black', arch(16.2, 41, 6), 6.0, 7.0, .2)
    for w, y in ((15.0, 7.6), (11.6, 7.6)): tube(s, p, 'light', [(x, y, z) for x, z in arch(w, 41, 6.4, 25)], 1.15, 14)
    tube(s, p, 'chrome', [(x, 8.0, z) for x, z in arch(13.3, 41, 6.0, 25)], .55, 10); tube(s, p, 'chrome', [(x, 7.4, z) for x, z in arch(16.8, 41, 5.4, 25)], .6, 10); tube(s, p, 'chrome', [(x, 7.4, z) for x, z in arch(9.9, 41, 23, 25)], .45, 10)
    for k in (-1, 1):
        for i in range(5): s.lathe(p, 'chrome', [(-.7, 0), (-.7, 1.55), (.7, 1.55), (.7, 0)], (k * 15.0, 7.6, 9 + i * 8), (0, 0, 1), 16, .05); s.lathe(p, 'chrome', [(-.6, 0), (-.6, 1.55), (.6, 1.55), (.6, 0)], (k * 11.6, 7.6, 9 + i * 8), (0, 0, 1), 16, .05)
    # the window: records in a row behind it, one up on the turntable, an arm on it
    sl('light', arch(9.4, 41, 33), 5.0, 7.1, 0); s.box(p, 'gun', -9.4, 9.4, 7.0, 8.0, 32.4, 33.6, edge=.1)
    for i in range(13): s.lathe(p, 'black' if i % 3 else 'red', [(-.16, 0), (-.16, 3.3), (.16, 3.3), (.16, 0)], (-7.8 + i * 1.3, 7.5, 36.6), (1, 0, .12), 24, 0)
    s.lathe(p, 'black', [(0, 0), (0, 5.4), (.28, 5.4), (.28, 0)], (0, 7.7, 44.2), (0, .92, .40), 36, .02); s.lathe(p, 'pinkv', [(.28, 0), (.28, 1.9), (.36, 1.9), (.36, 0)], (0, 7.7, 44.2), (0, .92, .40), 24, 0); s.rod(p, 'chrome', (7.0, 8.0, 40.6), (3.0, 9.4, 43.6), .26, 8); s.box(p, 'chrome', 6.4, 7.8, 7.4, 8.6, 39.6, 41.4, edge=.12)
    # the keys on their slope, the slip cards over them, the coin box
    s.box(p, 'steel', -10.2, 10.2, 6.8, 10.8, 26.8, 28.4, edge=.2, turn=((1, 0, 0), -24)); s.box(p, 'paper', -9.2, 9.2, 7.0, 7.5, 28.8, 32.2, edge=.03)
    for i in range(9): s.box(p, 'ink', -8.6 + i * 2.0, -7.0 + i * 2.0, 7.45, 7.55, 29.3 + 1.4 * (i % 2 == 0), 29.6 + 1.4 * (i % 2 == 0), edge=0)
    for i in range(10): s.box(p, ('red', 'white', 'mint')[i % 3], -9.2 + i * 1.9, -7.8 + i * 1.9, 8.0, 10.0, 27.9, 29.2, edge=.14, turn=((1, 0, 0), -24))
    # the grille
    q = arch(10.0, 14, 7.6, 11)[1:-1]; sl('light', [(-10, 7.6)] + [(x, min(z, 24.6)) for x, z in q] + [(10, 7.6)], 5.4, 7.15, 0)
    for i in range(9): x = -8.8 + i * 2.2; s.box(p, 'chrome', x - .28, x + .28, 7.1, 7.6, 7.6, 14 + math.sqrt(max(0, 100 - x * x)) - .2, edge=.06)
    P_ = [(6.6 * math.sin(4 * Pi * i / 5), 15.4 + 6.6 * math.cos(4 * Pi * i / 5)) for i in range(5)]; [s.rod(p, 'brass', (P_[i][0], 8.0, P_[i][1]), (P_[(i + 1) % 5][0], 8.0, P_[(i + 1) % 5][1]), .42, 8) for i in range(5)]; ring_ = [(7.2 * math.cos(a), 8.0, 15.4 + 7.2 * math.sin(a)) for a in np.linspace(0, 2 * Pi, 37)]; tube(s, p, 'brass', ring_, .42, 8)
    s.lathe(p, 'chrome', [(-1.2, 0), (-1.2, 2.6), (0, 3.2), (1.4, 2.2), (2.6, .8), (3.0, 0)], (0, 5.0, 59.4), (0, 0, 1), 20, .06)


MAKE = dict(jukebox=jukebox, pool=pool, poolkit=poolkit, couch=couch, chair=chair, arcade=arcade, well=well, side=side, monstera=monstera, snake=snake, cactus=cactus, lava=lava, arc=arc)


def main():
    what = sys.argv[1]; a = [x for x in sys.argv[2:] if not x.isdigit()] or list(MAKE); n = ([int(x) for x in sys.argv[2:] if x.isdigit()] or [2048])[0]
    if what == 'forge':
        for k in a:
            s = Shop(); MAKE[k](s); smooth.LOOSE = ('cue', 'lamp', 'rack') if k == 'poolkit' else (); surf = s.finish(os.path.join(WORK, k + '_raw.png'), n, 96, wear=.5); np.savez(os.path.join(WORK, k + '.npz'), names=np.array(list(surf)), **{'%s_%d' % (q, i): v for q, t in surf.items() for i, v in enumerate(t)}); print(k, {q: len(v[3]) for q, v in surf.items()}, flush=True)
    else:
        import lounge_print; getattr(lounge_print, what)(sys.modules[__name__], a)


if __name__ == '__main__': main()
