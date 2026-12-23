#!/usr/bin/env python3
"""TOOL ONLY. THE BAR (owner 2026-12-23 00:21 and 01:07: "a bar? chairs? a PoS system? ... what happeend to the bar i asked for twice, i send images and said
get this to the forve"). From his photographs: the teal bar with the round end, its two tubes, its foot rail, the ribbed canopy over it and the lit ovals of
bottles; the diner's stools, green post, fat worn seat, chrome back; the hot pink booth; and a register, our own, with a screen: the shop.
And thirteen glasses of neon, one a monster tier (01:12: "and some neon glassware for the drinks, lol").

    bar.py forge [size] [bar stool booth register] | print [..] | age [..] | into [..] | glasses
Heights are true here (map height x 1.2). bar: origin (520, 166) of the room; the bartender's side is +x, the room is -x.
"""
import math, os, sys
import numpy as np
try: from scipy import ndimage as nd
except ImportError: pass
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import airhockey as H  # noqa: E402
from airhockey import loft, tube, raster, look, OUT, WORK  # noqa: E402
from forge2 import smooth  # noqa: E402
from forge2.smooth import Shop, fillet  # noqa: E402
T = lambda m: m * 1.2
smooth.MATS.update({'light': ((.5, .5, .5), .0, .0, (.5, .5, .5), .0, .0), 'terrazzo': ((.40, .44, .45), .35, .70, (.30, .30, .30), .30, .05), 'teal': ((.045, .20, .215), .25, .45, (.20, .22, .22), .45, .12), 'gun': ((.050, .052, .058), .60, .55, (.34, .35, .37), .80, .14),
    'mint': ((.13, .36, .25), .30, .50, (.34, .34, .32), .70, .12), 'vinyl': ((.42, .13, .035), .22, .55, (.42, .30, .20), .55, .14), 'pinkv': ((.58, .02, .14), .25, .55, (.50, .30, .30), .50, .10), 'plank': ((.050, .026, .014), .25, .45, (.20, .12, .07), .60, .25), 'beige': ((.36, .32, .235), .22, .45, (.16, .15, .13), .45, .10),
    **{'bt%d' % i: (c, .55, .85, (.5, .5, .5), .02, .02) for i, c in enumerate(((.02, .16, .04), (.22, .08, .015), (.32, .34, .36), (.03, .05, .30), (.30, .02, .03), (.16, .03, .24), (.38, .28, .05)))}})
CX, CY = 520, 166
Y0, Y1, YE = -120, 120, 131.7                    # (01:46: "it just needs more space to breathe": 252 long now, turned a quarter in the room)
# (owner 01:31: "it needs to be clsoed off at one end": it runs into the north wall)
# the counter, along y; its south end is round


def plan(out, front=508, back=532, n=13):   # the counter's outline from above, `out` bigger all round
    x0, x1 = front - CX - out, back - CX + out; r = (x1 - x0) / 2; c = (x0 + x1) / 2; y = Y0 + r - out
    return [(x1, YE)] + [(x0, YE)] + [(c - r * math.cos(a), y - r * math.sin(a)) for a in np.linspace(0, math.pi, n)]


def bar(s):
    p = 'bar'; top = T(31); up = lambda m, rings, e=.15, seg=None: loft(s, p, m, [[(x, y, z) for x, y in q] for q, z in rings], e, seg)
    up('gun', [(plan(-4.2), 0), (plan(-4.2), 4.2)], .1); up('teal', [(plan(-3.4), 4.0), (plan(-1.6), top - 5.0), (plan(-1.2), top - 2.4)], .2, 2); up('terrazzo', [(plan(.2), top - 2.5), (plan(.9), top - 1.7), (plan(.9), top - .5), (plan(.3), top)], .25, 3)
    f = lambda out, z: [(x, y, z) for x, y in plan(out)[1:]]
    for z, o in ((26.5, -1.1), (20.0, -1.6)): tube(s, p, 'light', f(o + .15, z), .55, 10); tube(s, p, 'dark', f(o - .15, z - 1.1), .35, 8)
    # the foot rail on its brackets
    tube(s, p, 'brass', f(3.0, 8.6), .8, 12)
    for y in np.linspace(Y0 + 16, Y1 + 4, 11): s.box(p, 'brass', -15.4, -9.0, y - .5, y + .5, 7.6, 8.8, edge=.12); s.lathe(p, 'brass', [(-1.1, 0), (-1.1, 1.15), (1.1, 1.15), (1.1, 0)], (-15.0, y, 8.6), (0, 1, 0), 14, .08)
    for i in range(17): y = Y0 + 14 + i * 14; s.box(p, 'dark', -12.0, -11.35, y - .22, y + .22, 5, 18.5, edge=.05)      # the panels' joints
    # taps: a brass tower, three handles
    y = 0; s.lathe(p, 'brass', [(top, 0), (top, 2.2), (top + .6, 2.2), (top + 1, 1.3), (top + 10, 1.3), (top + 10.4, 1.7), (top + 11, 1.7), (top + 11, 0)], (4, y, 0), (0, 0, 1), 20, .08); s.lathe(p, 'brass', [(-8, 0), (-8, 1.5), (8, 1.5), (8, 0)], (4, y, top + 11.6), (0, 1, 0), 18, .10)
    for k, m in ((-5.4, 'red'), (0, 'mint'), (5.4, 'black')): s.lathe(p, 'steel', [(0, 0), (0, .8), (2.6, .8), (2.6, 0)], (4.8, y + k, top + 11.4), (1, 0, 0), 14, .05); s.lathe(p, 'steel', [(0, 0), (0, .5), (3.2, .4), (3.2, 0)], (7.0, y + k, top + 11.2), (.2, 0, -1), 12, .04); s.lathe(p, m, [(1.0, 0), (1.0, .55), (2.4, .7), (6.4, 1.15), (7.2, .8), (7.4, 0)], (4.2, y + k, top + 12), (-.12, 0, 1), 16, .06)
    s.box(p, 'steel', 5.6, 11.4, y - 8.5, y + 8.5, top - .1, top + .5, edge=.1)
    for i in range(9): s.box(p, 'ink', 6.2, 10.8, y - 7.7 + i * 1.8, y - 7.2 + i * 1.8, top + .45, top + .56, edge=0)
    # what lies about: napkins, an ashtray, a bowl, coasters
    s.box(p, 'gun', 3.4, 7.6, 44.6, 49.4, top, top + 4.6, edge=.15); s.box(p, 'paper', 3.1, 7.9, 45.4, 48.6, top + .8, top + 4.0, edge=.05); s.lathe(p, 'gun', [(0, 0), (0, 2.4), (.8, 2.7), (1.3, 2.6), (1.0, 2.0), (.5, 1.8), (.5, 0)], (4.5, -12, top), (0, 0, 1), 22, .06); s.rod(p, 'paper', (3.9, -12.8, top + 1.1), (1.6, -14.3, top + 1.8), .22, 8)
    s.lathe(p, 'plank', [(0, 0), (0, 1.8), (.6, 2.0), (2.2, 3.4), (2.6, 3.4), (2.2, 3.0), (.9, 0)], (6, -30, top), (0, 0, 1), 24, .06)
    # ---- the canopy: ribs with light behind them, tubes at its lips, hung from the ceiling
    c0, c1 = T(146), T(162); q = plan(6, 506, 540); up('gun', [(plan(5.2, 506, 540), c0 - .4), (plan(5.2, 506, 540), c0 + .4)], .1); up('gun', [(plan(5.2, 506, 540), c1 - .6), (q, c1), (q, c1 + 1.6), (plan(4, 506, 540), c1 + 2.4)], .2); up('light', [(plan(4.6, 506, 540), c0 + .4), (plan(4.6, 506, 540), c1 - .6)], 0)
    line = np.array(plan(5.2, 506, 540, 25)[1:]); seg = np.linalg.norm(np.diff(line, axis=0), axis=1); d = np.r_[0, np.cumsum(seg)]
    for t in np.arange(1.2, d[-1], 2.4): j = min(np.searchsorted(d, t) - 1, len(seg) - 1); a = line[j] + (line[j + 1] - line[j]) * (t - d[j]) / seg[j]; s.lathe(p, 'teal', [(c0 + .2, 0), (c0 + .2, .62), (c1 - .4, .62), (c1 - .4, 0)], (*a, 0), (0, 0, 1), 8, 0)
    for z in (c0 - .1, c1 + .8): tube(s, p, 'light', [(x, y, z) for x, y in plan(6.3, 506, 540, 21)[1:]], .55, 10)
    for y in (-90, 0, 90):
        for x in (-8, 14): s.rod(p, 'gun', (x, y, c1 + 2), (x, y, T(192)), .4, 8)
    for y in range(-100, 121, 25): s.lathe(p, 'gun', [(-2.6, 0), (-2.6, 3.4), (-1.6, 3.4), (0, 1.6), (0, 0)], (-2, y, c0 - .4), (0, 0, 1), 22, .08); s.lathe(p, 'light', [(-2.55, 0), (-2.55, 2.7), (-2.4, 2.7), (-2.4, 0)], (-2, y, c0 - .42), (0, 0, 1), 20, .0)
    # ---- the back: a low cupboard, two lit ovals full of bottles, a sign between them
    bx = 592 - CX; s.box(p, 'teal', bx - 14, bx + 5, Y0 - 8, Y1 + 6, 2, T(28), edge=.2); s.box(p, 'terrazzo', bx - 15, bx + 5, Y0 - 9, Y1 + 7, T(28), T(28) + 1.8, edge=.25)
    for i in range(14): y = Y0 - 5 + i * 17.8; s.box(p, 'gun', bx - 14.5, bx - 14, y, y + 15.6, 5, T(28) - 2.4, edge=.12); s.rod(p, 'brass', (bx - 15.2, y + 13, 12), (bx - 15.2, y + 13, 24), .35, 8)
    s.box(p, 'panel', bx + 1.6, bx + 5, Y0 - 14, Y1 + 11, T(28), T(118), edge=.1); r = np.random.RandomState(5)
    for yc in (-76, 76):
        w, z0, z1 = 34, T(44), T(100); R = (z1 - z0) / 2 * .72; oval = lambda k: fillet([(yc - w - k, z0 - k), (yc + w + k, z0 - k), (yc + w + k, z1 + k), (yc - w - k, z1 + k)], R + k, 12); g = lambda m, k, a, b, e=0: loft(s, p, m, [[(a, y, z) for y, z in oval(k)], [(b, y, z) for y, z in oval(k)]], e)
        fr = g('gun', 2.6, bx - 6.5, bx + 2, .25); s.cut(fr, loft(s, '_', 'ink', [[(bx - 9, y, z) for y, z in oval(0)], [(bx + 9, y, z) for y, z in oval(0)]], 0)); g('light', 0, bx + 1.0, bx + 1.5)
        tube(s, p, 'light', [(bx - 6.7, y, z) for y, z in oval(1.3)] + [(bx - 6.7, *oval(1.3)[0])], .55, 8)
        for k, z in enumerate((z0 + 4, z0 + 26, z0 + 48)):
            hw = w - (6 if k != 1 else 1); s.box(p, 'steel', bx - 5.6, bx + 1, yc - hw, yc + hw, z - .7, z, edge=.06); y = yc - hw + 3
            while y < yc + hw - 2.4:
                if r.rand() < .88:
                    k_, R_ = r.randint(5), r.uniform(1.5, 2.1); h = r.uniform(12.5, 17.5); m = 'bt%d' % r.randint(7)
                    prof = {0: [(0, R_), (h * .58, R_), (h * .70, .7), (h * .95, .6)], 1: [(0, R_), (h * .48, R_), (h * .78, .65), (h * .95, .65)], 2: [(0, R_ * 1.2), (h * .42, R_ * 1.25), (h * .56, .8), (h * .8, .7)], 3: [(0, R_ * .9), (h * .66, R_ * .9), (h * .72, .62), (h * .92, .6)], 4: [(0, R_ * .7), (h * .25, R_ * 1.35), (h * .55, R_ * .6), (h * .8, .6)]}[k_]
                    at = (bx - 2.6 + r.uniform(-.6, .6), y, z); s.lathe(p, m, [(0, 0)] + prof + [(prof[-1][0], 0)], at, (r.uniform(-.02, .02), r.uniform(-.02, .02), 1), 12, .0); s.lathe(p, 'brass' if r.rand() < .5 else 'black', [(prof[-1][0] - .2, 0), (prof[-1][0] - .2, .82), (prof[-1][0] + 1.0, .82), (prof[-1][0] + 1.0, 0)], at, (0, 0, 1), 10, .04)
                    if k_ != 4: s.lathe(p, 'paper', [(h * .14, 0), (h * .14, prof[1][1] + .06), (h * .40, prof[1][1] + .06), (h * .40, 0)], at, (0, 0, 1), 12, 0)
                y += r.uniform(4.0, 5.0)


def stool(s):
    p = 'stool'; z = T(21)
    s.lathe(p, 'mint', [(0, 0), (0, 8.2), (.7, 8.4), (1.5, 7.2), (2.4, 3.2), (3.4, 2.5), (z - 5, 2.5), (z - 4.4, 3.2), (z - 3.6, 3.2), (z - 3.6, 0)], (0, 0, 0), (0, 0, 1), 32, .10)
    t = 'seat'; s.lathe(t, 'steel', [(z - 3.7, 0), (z - 3.7, 5.2), (z - 3.0, 6.8), (z - 2.4, 6.8), (z - 2.4, 0)], (0, 0, 0), (0, 0, 1), 32, .10)
    o = fillet([(-8.0, -8.2), (6.2, -8.2), (8.2, -5.2), (8.2, 5.2), (6.2, 8.2), (-8.0, 8.2)], 2.6, 6); q = lambda k: [(x * k, y * k) for x, y in o]; loft(s, t, 'vinyl', [[(x, y, z - 2.6) for x, y in q(.93)], [(x, y, z - 1.6) for x, y in q(1.0)], [(x, y, z + .2) for x, y in q(1.0)], [(x, y, z + 1.3) for x, y in q(.90)], [(x, y, z + 1.6) for x, y in q(.62)]], .3, 3)
    tube(s, t, 'steel', [(x * 1.02, y * 1.02, z - 1.0) for x, y in o] + [(o[0][0] * 1.02, o[0][1] * 1.02, z - 1.0)], .32, 8)
    for k in (-1, 1): tube(s, t, 'chrome', [(-2.0, k * 5.6, z - 3.1), (-7.0, k * 5.6, z - 3.1), (-9.6, k * 5.6, z - 1.6), (-10.6, k * 5.6, z + 3), (-11.6, k * 5.4, z + 10), (-12.2, k * 4.8, z + 14)], .55, 10)
    b = fillet([(-7.0, z + 9), (7.0, z + 9), (7.6, z + 14), (6.6, z + 20.6), (-6.6, z + 20.6), (-7.6, z + 14)], 2.2, 6); back = lambda d, k: [(-10.9 - (zz - z - 9) * .14 + d + (abs(y) / 7.6) ** 2 * 1.3, y * k, z + 14.8 + (zz - z - 14.8) * k) for y, zz in b]
    loft(s, t, 'vinyl', [back(-1.5, .88), back(-1.1, 1), back(.3, 1), back(1.0, .88), back(1.2, .5)], .25, 3); tube(s, t, 'steel', back(-.4, 1.02) + [back(-.4, 1.02)[0]], .30, 8)


def booth(s):
    p = 'booth'; w, z = 22, T(19)
    s.box(p, 'gun', -w, w, -8.4, 7.4, 0, 4.4, edge=.15); s.box(p, 'pinkv', -w, w, -8.6, 8.6, 4.2, z - 5, edge=.3); n = 6
    for i in range(n):
        a = -w + 2 * w * i / n; b = a + 2 * w / n; c = (a + b) / 2; r = (b - a) / 2 - .06
        prof = [(-r, 0), (-r, 2.6), (-r * .8, 3.6), (0, 4.0), (r * .8, 3.6), (r, 2.6), (r, 0)]; loft(s, p, 'pinkv', [[(c + u, -3.6, z - 4.6 + v) for u, v in prof], [(c + u, 7.4, z - 4.6 + v) for u, v in prof], [(c + u * .94, 9.2, z - 4.8 + v * .72) for u, v in prof]], .35, 3)       # the seat's rolls
        lean = lambda v, t: -4.6 - t * .16 + v; loft(s, p, 'pinkv', [[(c + u, lean(v, h_), z - 1 + h_) for u, v in prof] for h_ in (0, 10, 20, 24)] + [[(c + u * .95, lean(v * .5 - 1.6, 26.6), z - 1 + 26.6) for u, v in prof]], .35, 3)
    s.box(p, 'pinkv', -w, w, -9.6, -5.6, z - 5, T(41), edge=.6); tube(s, p, 'steel', [(-w, -6.6, T(41) + .4), (w, -6.6, T(41) + .4)], .5, 8); tube(s, p, 'light', [(-w + .5, 8.2, 3.2), (w - .5, 8.2, 3.2)], .5, 8)
    for i in range(n * 2 - 1): s.lathe(p, 'pinkv', [(0, 0), (0, .8), (.3, .6), (.35, 0)], (-w + w * (i + 1) / n, -3.95 if i % 2 else -3.55, z + (12 if i % 2 else 18)), (0, 1, .1), 12, .05)


def register(s):
    p = 'reg'
    side = fillet([(-8.6, 2.6), (7.4, 2.6), (7.4, 15.0), (5.6, 20.2), (-4.6, 20.2), (-5.6, 8.2), (-8.6, 6.4)], .5, 3); H_ = 8.2; loft(s, p, 'beige', [[(x, -H_, z) for x, z in side], [(x, H_, z) for x, z in side]], .30, 3); s.box(p, 'dark', -8.4, 7.2, -8.0, 8.0, 0, 2.7, edge=.12)
    s.box(p, 'gun', -8.4, 7.0, -8.6, 8.6, 2.4, 3.0, edge=.10)
    # the screen, sunk in a black rim; it leans back
    lx = lambda z: -5.6 + (z - 8.2) / 12.0; q = fillet([(-6.9, 8.7), (6.9, 8.7), (6.9, 19.0), (-6.9, 19.0)], .8, 5); loft(s, p, 'black', [[(lx(z) - .7, y, z) for y, z in q], [(lx(z) + .6, y, z) for y, z in q]], .16); q = fillet([(-5.7, 9.6), (5.7, 9.6), (5.7, 18.1), (-5.7, 18.1)], .6, 5); loft(s, 'screen', 'light', [[(lx(z) - .82, y, z) for y, z in q], [(lx(z) - .6, y, z) for y, z in q]], .05)
    # the keys on their slope
    for i in range(3):
        for j in range(8):
            x = -8.0 + i * 1.0; z = 6.9 + i * .62; y = -6.3 + j * 1.8; m = ('red' if j == 7 else 'mint' if j == 6 else 'white') if i < 2 else ('yellow' if j > 5 else 'gun'); s.box(p, m, x - .42, x + .42, y - .72, y + .72, z - .1, z + .9, edge=.14, turn=((0, 1, 0), -31))
    s.text(p, 'ink', 'UAC', (7.45, 0, 11), (0, 1, 0), (0, 0, 1), 4.0, .03)
    for i in range(6): s.box(p, 'ink', 7.36, 7.5, -5, 5, 5.0 + i * .7, 5.3 + i * .7, edge=0)
    s.lathe(p, 'gun', [(20.0, 0), (20.0, 1.0), (23.4, .9), (23.4, 0)], (2.6, 4.6, 0), (0, 0, 1), 14, .06); s.box(p, 'black', .6, 4.8, -.4, 8.0, 23.0, 26.6, edge=.2); s.box('light', 'light', .45, .7, .3, 7.3, 23.6, 26.0, edge=.02)
    tube(s, p, 'paper', [(1.8, -5.2, 20.0), (1.6, -5.2, 21.6), (.6, -5.2, 23.0), (-1.2, -5.2, 23.2), (-2.6, -5.2, 22.0)], .12, 4); s.box(p, 'paper', -2.7, -2.5, -7.2, -3.2, 18.9, 22.2, edge=0)
    d = 'drawer'; s.box(d, 'gun', -8.2, 6.2, -7.6, 7.6, .4, 2.2, edge=.08); s.box(d, 'beige', -8.9, -8.2, -8.0, 8.0, .2, 2.6, edge=.12); s.lathe(d, 'steel', [(0, 0), (0, .8), (.3, .7), (.3, .3), (.15, 0)], (-8.9, 0, 1.4), (-1, 0, 0), 16, .04)
    for j in range(4): s.box(d, 'ink', -7.4, 1, -7.0 + j * 3.6, -3.8 + j * 3.6, 2.1, 2.26, edge=0); [s.lathe(d, 'brass', [(0, 0), (0, .8), (.22, .8), (.22, 0)], (-6 + k * 1.3, -5.4 + j * 3.6 + (k % 2) * .5, 2.2 + k * .06), (.1, .05, 1), 14, .03) for k in range(4)]


MAKE = dict(bar=bar, stool=stool, booth=booth, register=register)


def main():
    what = sys.argv[1]; a = [x for x in sys.argv[2:] if not x.isdigit()] or list(MAKE); n = ([int(x) for x in sys.argv[2:] if x.isdigit()] or [2048])[0]
    if what == 'forge':
        for k in a:
            s = Shop(); MAKE[k](s); smooth.LOOSE = ('drawer',) if k == 'register' else (); surf = s.finish(os.path.join(WORK, k + '_raw.png'), n, 96, wear=.5); np.savez(os.path.join(WORK, k + '.npz'), names=np.array(list(surf)), **{'%s_%d' % (q, i): v for q, t in surf.items() for i, v in enumerate(t)}); print(k, {q: len(v[3]) for q, v in surf.items()}, flush=True)
    else:
        import bar_print; getattr(bar_print, what)(sys.modules[__name__], a)


if __name__ == '__main__': main()
