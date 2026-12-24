#!/usr/bin/env python3
"""TOOL ONLY. RSQ Gadgets' models, made with Forge 2 from the sprites of the tools the owner sent (2026-12-23 00:07; 00:11: "forge the mods you like").
Sentry gun and its case, shield emitter, teleport remote and pad, hologram disc, spring mine. The sprites give each its outline and colours.

    gadgets.py forge [size] [name ...]     Blender, on the owner's PC through his bridge (tools/arcade/forge/pc.py): WORK/<name>_raw.png, <name>.npz
    gadgets.py into                        here: the remote's screen, the skins, ../models/rsqga/*.md3
1 is a pixel of the sprite. x ahead, y left, z up.
"""
import math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'arcade', 'forge'))
import airhockey as H  # noqa: E402
from forge2 import smooth  # noqa: E402
from forge2.smooth import Shop, fillet  # noqa: E402
loft, tube = H.loft, H.tube; WORK = os.environ.get('WORK', '/tmp/gadgets'); OUT = os.path.join(HERE, '..', 'models', 'rsqga')
smooth.MATS.update({'green_': ((.020, .110, .020), .30, .45, (.30, .32, .28), .75, .16), 'case': ((.135, .138, .130), .45, .40, (.42, .43, .42), .70, .16), 'stencil': ((.030, .045, .014), .05, .1, (.12, .12, .11), .5, .10),
    'gun': ((.050, .052, .058), .60, .55, (.34, .35, .37), .80, .14), 'bluesteel': ((.150, .170, .235), .60, .55, (.50, .52, .58), .45, .10), 'gray': ((.060, .060, .058), .35, .40, (.30, .30, .29), .65, .16),
    'screen': ((.02, .16, .03), .0, .0, (.02, .16, .03), .0, .0), 'light': ((.5, .5, .5), .0, .0, (.5, .5, .5), .0, .0), 'kblue': ((.03, .05, .60), .2, .6, (.1, .1, .6), .1, .0), 'kpink': ((.50, .02, .42), .2, .6, (.5, .1, .4), .1, .0), 'kgold': ((.62, .47, .02), .2, .6, (.6, .5, .2), .1, .0)})
pol = lambda r, a, c=(0, 0): (c[0] + r * math.cos(a), c[1] + r * math.sin(a))
LEGS = [math.radians(a) for a in (180, 60, -60)]
HINGE = (2.6, 27.0)                       # a leg's hinge: how far out, how high
PIVOT = (0., 0., 44.0)                    # the head tips about this, and turns over it


def ribbon(s, p, m, ring, z0, z1, edge=.1, seg=None):
    return loft(s, p, m, [[(x, y, z0) for x, y in ring], [(x, y, z1) for x, y in ring]], edge, seg)


def pillow(s, p, m, pts, half, soft, n=4):
    """a slab whose faces round over toward its outline (his Blender has no shapely, so not Shop.plate)"""
    q = np.array(pts); e = np.roll(q, -1, 0) - q; e /= np.linalg.norm(e, axis=1, keepdims=True); nn = np.c_[-e[:, 1], e[:, 0]]; c = q.mean(0); nn *= np.sign(((c - q) * nn).sum(1).mean()); v = nn + np.roll(nn, 1, 0); v /= np.maximum((v * nn).sum(1, keepdims=True), .4)
    r = [(half - soft * (1 - math.sin(t)), soft * (1 - math.cos(t))) for t in np.linspace(0, math.pi / 2, n + 1)]; R = [(-y, d) for y, d in r[::-1]] + r
    return loft(s, p, m, [[(a, y, z) for a, z in q + v * d] for y, d in R], .06)


def sentry(s):
    # ---- the tripod: a hub, a post with its foot, three legs of a tube in a tube
    h = 'hub'
    s.lathe(h, 'gun', [(24.6, 0), (24.6, 2.6), (25.2, 3.0), (29.2, 3.0), (29.8, 2.5), (31.0, 2.5), (31.4, 3.4), (33.2, 3.4), (33.6, 2.9), (33.6, 0)], (0, 0, 0), (0, 0, 1), 28, .08)
    s.lathe(h, 'black', [(9, 0), (9, .55), (24.8, .55), (24.8, 0)], (0, 0, 0), (0, 0, 1), 14, .04); s.lathe(h, 'polymer', [(17.5, 0), (17.5, 1.25), (24.8, 1.5), (24.8, 0)], (0, 0, 0), (0, 0, 1), 18, .08)
    s.lathe(h, 'rubber', [(8.2, 0), (8.2, 1.9), (8.7, 2.0), (9.4, .9), (9.6, 0)], (0, 0, 0), (0, 0, 1), 20, .06)
    for a in LEGS:
        c, n = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); at = c * HINGE[0] + np.array((0, 0, HINGE[1]))
        for k in (-1, 1): s.lathe(h, 'gun', [(0, 0), (0, 1.35), (.55, 1.35), (.55, 0)], at + n * (k * 1.05 - .275) + c * .4, n, 16, .06)
    for i, a in enumerate(LEGS):
        p = 'leg%d' % i; c, n = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); at = c * (HINGE[0] + .4) + np.array((0, 0, HINGE[1])); to = c * 19.0 + np.array((0, 0, .9)); d = to - at; l = np.linalg.norm(d); d = d / l
        s.lathe(p, 'gun', [(-.95, 0), (-.95, .98), (.95, .98), (.95, 0)], at, n, 16, .05)
        s.lathe(p, 'gray', [(.4, 0), (.4, .95), (l * .55, .95), (l * .55, 0)], at, d, 16, .05); s.lathe(p, 'dark', [(l * .47, 0), (l * .47, 1.30), (l * .58, 1.30), (l * .60, 1.05), (l * .60, 0)], at, d, 16, .07)
        s.lathe(p, 'steel', [(l * .5, 0), (l * .5, .62), (l - .4, .62), (l - .4, 0)], at, d, 14, .03)
        s.rod(p, 'dark', at + d * l * .53 + n * 1.0, at + d * l * .53 + n * 2.3, .38, 12); s.lathe(p, 'black', [(2.2, 0), (2.2, .8), (2.7, .8), (2.7, 0)], at + d * l * .53, n, 12, .06)
        s.lathe(p, 'rubber', [(-.9, 0), (-.9, 2.1), (-.4, 2.2), (.3, 1.4), (.9, .9), (.9, 0)], to, (0, 0, 1), 20, .07)
    # ---- the fork it nods in
    y = 'yoke'
    s.lathe(y, 'dark', [(33.7, 0), (33.7, 3.9), (34.5, 4.2), (35.5, 4.2), (35.9, 3.8), (35.9, 0)], (0, 0, 0), (0, 0, 1), 30, .08)
    s.box(y, 'gun', -2.6, 2.6, -8.9, 8.9, 35.7, 37.0, edge=.14)
    for k in (-1, 1):
        o = fillet([(-3.0, 35.9), (3.0, 35.9), (2.2, 44.5), (1.5, 46.2), (-1.5, 46.2), (-2.2, 44.5)], .8)
        loft(s, y, 'gun', [[(a, k * 8.35, b) for a, b in o], [(a, k * 9.35, b) for a, b in o]], .14); s.lathe(y, 'steel', [(0, 0), (0, 1.35), (.5, 1.35), (.62, 1.1), (.62, 0)], (0, k * 9.3, 44), (0, k, 0), 18, .04); s.screw(y, 'dark', (0, k * 9.85, 44), (0, k, 0), .8, .12)
    # ---- the head
    g = 'head'
    prof = [(-13.2, 42.0), (-12.2, 47.6), (-8.6, 50.2), (4.8, 50.2), (8.2, 48.6), (8.8, 46.0), (8.8, 41.0), (6.6, 38.4), (-3.4, 38.2), (-6.2, 37.4), (-10.8, 38.8)]
    b = pillow(s, g, 'green_', fillet(prof, .9), 7.3, 1.7)
    s.cut(b, s.tool(s.lathe, [(4.6, 0), (4.6, 5.3), (12, 5.3), (12, 0)], (0, 0, 44), (1, 0, 0), 32))
    s.lathe(g, 'gun', [(4.4, 0), (4.4, 5.25), (9.2, 5.25), (9.9, 5.6), (10.2, 5.4), (10.2, 4.75), (5.2, 4.6), (5.2, 0)], (0, 0, 44), (1, 0, 0), 36, .06)
    for k in (-1, 1):
        o = fillet([(-10.6, 41.6), (-9.9, 46.8), (-7.6, 48.3), (-1.4, 48.3), (-1.4, 40.2), (-9.0, 40.2)], .7); loft(s, g, 'olive', [[(a, k * 7.1, z) for a, z in o], [(a, k * 7.62, z) for a, z in o]], .14)
        for a, z in ((-9.7, 42.0), (-9.1, 46.4), (-2.2, 47.5), (-2.2, 41.0)): s.screw(g, 'dark', (a, k * 7.6, z), (0, k, 0), .42, .14)
        s.text(g, 'stencil', 'UAC', (-5.9, k * 7.64, 44.2), (-k, 0, 0), (0, 0, 1), 3.5, .02)
        for i in range(4): s.box(g, 'ink', 2.6 + i * 1.25, 3.3 + i * 1.25, *sorted((k * 7.15, k * 7.36)), 45.6, 48.4, edge=.02, turn=((0, 1, 0), 14))
    # the box of shells on its left, the belt running in
    s.box(g, 'gray', -4.8, 3.4, 9.9, 14.4, 37.6, 44.2, edge=.22); s.box(g, 'dark', -5.0, 3.6, 9.8, 14.5, 43.6, 44.5, edge=.12); s.box(g, 'dark', -1.6, .2, 14.3, 14.75, 42.0, 44.0, edge=.08); s.text(g, 'orange', '5.56', (-.7, 14.42, 40.4), (-1, 0, 0), (0, 0, 1), 2.3, .02)
    s.box(g, 'gun', -3.4, 2.0, 7.2, 10.2, 39.2, 41.0, edge=.10)
    for i in range(8):
        a = i / 7; c = np.array((-.6, 11.6 - 4.6 * a, 44.7 + 2.9 * math.sin(math.pi * (.15 + .7 * a)))); s.rod(g, 'brass', c - (1.7, 0, 0), c + (1.2, 0, 0), .36, 10, .03); s.lathe(g, 'steel', [(1.2, .30), (2.3, .06), (2.35, 0)], c, (1, 0, 0), 10, .02)
    # its eye, its handle, its back
    s.box(g, 'gun', -1.0, 5.6, -2.4, 2.4, 49.8, 51.4, edge=.16); s.lathe(g, 'dark', [(-1.4, 0), (-1.4, 1.75), (4.9, 1.75), (6.4, 2.05), (6.5, 1.7), (5.7, 1.55), (5.7, 0)], (0, 0, 52.4), (1, 0, 0), 26, .06)
    s.lathe('eye', 'light', [(5.55, 0), (5.55, 1.5), (6.0, 1.15), (6.25, .6), (6.3, 0)], (0, 0, 52.4), (1, 0, 0), 20, .02)
    tube(s, g, 'polymer', [(-10.4, 0, 49.0), (-10.0, 0, 51.6), (-9.2, 0, 52.5), (-5.0, 0, 52.7), (-4.0, 0, 52.0), (-3.6, 0, 49.8)], .62, 12)
    s.box(g, 'gun', -14.1, -12.4, -4.6, 4.6, 41.2, 46.0, edge=.14)
    for i in range(5): s.box(g, 'ink', -14.25, -14.0, -3.8, 3.8, 41.8 + i * .85, 42.2 + i * .85, edge=0)
    # ---- the barrels, six round a shaft
    r = 'barrels'
    s.lathe(r, 'dark', [(5.3, 0), (5.3, 3.9), (10.4, 3.9), (10.9, 3.4), (10.9, 0)], (0, 0, 44), (1, 0, 0), 30, .08); s.lathe(r, 'steel', [(10, 0), (10, 1.0), (20.6, 1.0), (21.2, .6), (21.2, 0)], (0, 0, 44), (1, 0, 0), 14, .05)
    for i in range(6):
        a = math.pi * i / 3; c = (0, 2.55 * math.cos(a), 44 + 2.55 * math.sin(a)); s.lathe(r, 'steel', [(10, 0), (10, .84), (22.6, .84), (22.6, .50), (20.8, .46), (20.8, 0)], c, (1, 0, 0), 14, .05)
    for x0, x1, R in ((13.6, 14.8, 3.75), (18.6, 20.4, 3.85)): s.lathe(r, 'gun', [(x0, 0), (x0, R), (x1, R), (x1, 0)], (0, 0, 44), (1, 0, 0), 30, .09)


def case(s):
    X, Y, Z = 13.5, 6.0, 7.6                       # half its length, half its depth, where the lid begins
    def shell(p, z0, z1, top):
        b = s.box(p, 'case', -X, X, -Y, Y, z0, z1, edge=0); s.items[-1][3:5] = [.35, 3]; t = (z0 + .5, z1 + 2) if not top else (z0 - 2, z1 - .5); s.cut(b, s.tool(s.box, -X + .5, X - .5, -Y + .5, Y - .5, *t))
        for sx in (-1, 1):
            for sy in (-1, 1): s.box(p, 'dark', *sorted((sx * (X - 1.7), sx * (X + .22))), *sorted((sy * (Y - 1.7), sy * (Y + .22))), *((z0 - .15, z0 + 1.7) if not top else (z1 - 1.7, z1 + .15)), edge=.18)
        z = z1 - .55 if not top else z0 + .55; k = s.box(p, 'dark', -X - .22, X + .22, -Y - .22, Y + .22, z - .5, z + .5, edge=.10); s.cut(k, s.tool(s.box, -X + .4, X - .4, -Y + .4, Y - .4, z - 2, z + 2))
    shell('case', 0, Z, False); shell('lid', Z + .02, 11.0, True)
    for x in (-7.6, 7.6):
        for p, a, b in (('case', 5.6, Z), ('lid', Z + .05, 9.2)): s.box(p, 'steel', x - .9, x + .9, -Y - .55, -Y - .15, a, b, edge=.09)
        s.box('case', 'bright', x - .6, x + .6, -Y - .85, -Y - .5, 6.0, 7.2, edge=.10); s.lathe('case', 'steel', [(x - 1.2, 0), (x - 1.2, .5), (x + 1.2, .5), (x + 1.2, 0)], (0, Y + .4, Z), (1, 0, 0), 12, .05)
    for i in range(2): s.box('case', 'case', -X + 2.4, X - 2.4, -Y - .14, -Y + .1, 1.5 + i * .9, 1.9 + i * .9, edge=.06)
    s.text('case', 'stencil', 'UAC SENTRY', (0, -Y - .03, 4.1), (1, 0, 0), (0, 0, 1), 2.2, .03); s.text('lid', 'stencil', 'UAC', (0, 0, 11.03), (1, 0, 0), (0, 1, 0), 4.6, .03)
    for x in (-3.4, 3.4): s.box('case', 'gun', x - .6, x + .6, -Y - .9, -Y, 6.3, 7.3, edge=.09)
    tube(s, 'case', 'polymer', [(-3.4, -Y - .7, 6.8), (-3.5, -Y - 1.9, 6.5), (-2.8, -Y - 2.7, 6.3), (0, -Y - 2.9, 6.25), (2.8, -Y - 2.7, 6.3), (3.5, -Y - 1.9, 6.5), (3.4, -Y - .7, 6.8)], .52, 12)
    s.box('case', 'rubber', -X + .7, X - .7, -Y + .7, Y - .7, .4, 2.4, edge=.2); s.box('lid', 'rubber', -X + .8, X - .8, -Y + .8, Y - .8, 9.6, 10.6, edge=.2)


def shield(s):
    p = 'shield'
    s.lathe(p, 'gun', [(1.0, 0), (1.0, 4.6), (2.2, 5.0), (3.6, 4.7), (4.2, 4.0), (4.2, 0)], (0, 0, 0), (0, 0, 1), 32, .10)
    s.lathe(p, 'bluesteel', [(4.0, 0), (4.0, 3.75), (6.0, 3.95), (6.3, 3.7), (6.6, 3.7), (6.9, 3.95), (18.4, 3.95), (18.7, 3.7), (19.0, 3.7), (19.3, 3.95), (20.4, 3.95), (21.2, 3.4), (21.2, 0)], (0, 0, 0), (0, 0, 1), 40, .05)
    for i in range(4):
        a = math.pi * (i / 2 + .25); c, n = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); o = fillet([(3.4, 1.2), (3.4, 6.2), (4.6, 5.8), (8.6, 1.5), (9.2, .1), (6.4, .1)], .3)
        loft(s, p, 'gray', [[tuple(c * u + n * k * .62 + np.array((0, 0, z))) for u, z in o] for k in (-1, 1)], .10); s.screw(p, 'steel', c * 5.0 + n * .6 + np.array((0, 0, 3.0)), n, .42, .12)
    s.lathe(p, 'gun', [(21.0, 0), (21.0, 2.6), (21.9, 2.8), (22.6, 2.2), (22.6, 1.0), (25.2, .75), (25.2, 1.25), (25.9, 1.25), (26.0, .6), (28.2, .45), (28.4, 0)], (0, 0, 0), (0, 0, 1), 22, .05)
    for i in range(3):
        a = 2 * math.pi * i / 3; c = np.array((math.cos(a), math.sin(a), 0)); s.rod(p, 'steel', c * .8 + (0, 0, 25.5), c * 3.6 + (0, 0, 25.9), .28, 10); s.lathe(p, 'dark', [(-.2, 0), (-.2, .55), (1.0, .55), (1.1, 0)], c * 3.4 + (0, 0, 25.9), c, 12, .06)
    # the plate its lights sit in, and its name up the other side; the face at -x is the player's
    for a0, m in ((math.pi, 'ink'),):
        w = [pol(4.12, a0 + t) for t in np.linspace(-.30, .30, 7)] + [pol(3.7, a0 + t) for t in np.linspace(.30, -.30, 7)]; ribbon(s, p, 'dark', w, 7.6, 17.8, .08)
    for i in range(5): s.lathe('lights', 'light', [(0, 0), (0, .72), (.16, .72), (.30, .45), (.34, 0)], (-4.1, 0, 8.9 + i * 1.9), (-1, 0, 0), 16, .02)
    for k in (-1, 1): s.text(p, 'stencil', 'UAC', (0, k * 3.93, 12.6), (0, 0, 1), (k, 0, 0), 3.4, .10)
    for i in range(3): s.box(p, 'ink', 3.75, 4.02, -1.5, 1.5, 8.4 + i * 1.1, 8.9 + i * 1.1, edge=.02)


def remote(s):
    p = 'remote'; tri = lambda r, z0=0.: [(0, 17.2 + r * 1.9), (-(9.6 + r * 1.75), .4 - r), (9.6 + r * 1.75, .4 - r)]       # (y, z), the point up; the screen looks back, to -x
    F = lambda r, c: fillet(tri(r), c, 6); L = lambda part, m, a, b, x0, x1, edge: loft(s, part, m, [[(x0, y, z + 6) for y, z in a], [(x1, y, z + 6) for y, z in b]], edge)
    body = L(p, 'polymer', F(1.2, 2.2), F(1.2, 2.2), -2.0, 2.0, .45); s.items[-1][4] = 3
    s.cut(body, L('_', 'ink', F(-1.5, .9), F(-1.5, .9), -9, -1.35, 0)); L(p, 'screen', F(-1.35, .9), F(-1.35, .9), -1.45, -1.25, 0)
    r = L(p, 'gun', F(-.4, 1.5), F(-.9, 1.2), -2.0, -2.45, .10); s.cut(r, L('_', 'ink', F(-1.5, .9), F(-1.5, .9), -9, 5, 0))
    # the foot with its keys, a rubber round the grip, the back
    o = fillet([(-10.9, .4), (10.9, .4), (11.4, 4.9), (-11.4, 4.9)], .9, 5); L(p, 'polymer', [(y, z - 6.6 + 3.2) for y, z in o], [(y, z - 6.6 + 3.2) for y, z in o], -2.3, 2.0, .35)
    for y, w, m in ((6.8, 1.3, 'kblue'), (2.6, 1.3, 'kpink'), (-4.4, 3.4, 'kgold')):
        k = fillet([(y - w, -1.9), (y + w, -1.9), (y + w, .3), (y - w, .3)], .4, 4); L(p, m, k, k, -2.2, -2.85, .12); q = fillet([(y - w - .3, -2.2), (y + w + .3, -2.2), (y + w + .3, .6), (y - w - .3, .6)], .5, 4); L(p, 'ink', q, q, -2.25, -2.42, 0)
    b = F(-1.6, 1.4); L(p, 'rubber', b, F(-2.3, 1.2), 1.9, 2.7, .15)
    for i in range(5): s.box(p, 'dark', 2.6, 2.85, -4.6 + i * .75, 4.6 - i * .75, 6.6 + i * 1.7, 7.2 + i * 1.7, edge=.05)
    s.lathe(p, 'gun', [(0, 0), (0, .9), (1.4, .8), (1.4, .42), (5.4, .36), (5.7, .62), (6.4, .62), (6.7, .3), (6.7, 0)], (.2, 0, 24.6), (0, 0, 1), 16, .05)
    for y, z in ((-9.2, 4.6), (9.2, 4.6), (0, 22.2)): s.screw(p, 'steel', (-2.05, y, z), (-1, 0, 0), .55, .12)


def pad(s):
    p = 'pad'
    s.lathe(p, 'gray', [(0, 0), (0, 21.5), (.8, 22.6), (2.0, 25.6), (3.0, 26.4), (3.0, 25.4), (4.5, 25.4), (4.5, 27.2), (5.3, 27.8), (6.6, 27.4), (8.2, 25.2), (8.9, 22.8), (8.6, 20.6), (7.2, 19.4), (6.3, 19.0), (6.3, 0)], (0, 0, 0), (0, 0, 1), 72, .10)
    s.lathe('ringlight', 'light', [(3.05, 25.3), (3.05, 26.1), (4.45, 26.6), (4.45, 25.3)], (0, 0, 0), (0, 0, 1), 72, .02)
    s.lathe('well', 'light', [(6.2, 0), (6.2, 18.6), (6.55, 18.6), (6.7, 17.8), (6.7, 0)], (0, 0, 0), (0, 0, 1), 64, .02)
    for r in (6.0, 12.0): s.ring(p, 'dark', (0, 0, 6.85), (0, 0, 1), r, .34, 56, 8)
    s.lathe(p, 'gun', [(6.6, 0), (6.6, 2.2), (7.3, 2.2), (7.7, 1.5), (7.7, 0)], (0, 0, 0), (0, 0, 1), 24, .08)
    for i in range(6):
        a = math.pi * i / 3; c, n = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); s.rod(p, 'dark', c * 1.8 + (0, 0, 6.95), c * 19 + (0, 0, 6.95), .42, 10)
        o = [(19.4, 7.0), (20.4, 8.9), (22.8, 9.5), (25.6, 8.6), (27.9, 6.3), (28.3, 5.0), (26.6, 4.6), (24, 6)]; loft(s, p, 'gun', [[tuple(c * u + n * k * 2.0 + np.array((0, 0, z))) for u, z in o] for k in (-1, 1)], .16)
        for k in (-1, 1): s.screw(p, 'steel', c * 23.0 + n * k * 1.1 + np.array((0, 0, 9.35)), (0, 0, 1), .5, .12)
        b = math.pi * (i + .5) / 3; s.box(p, 'rubber', *(lambda q: (q[0] - 2.4, q[0] + 2.4, q[1] - 2.4, q[1] + 2.4))(pol(16, b)), -.5, .3, edge=.15)


def disc(s):
    p = 'disc'; n = 8; R = [math.pi * 2 * (i + .5) / n for i in range(n)]; oc = lambda r, z: [(*pol(r, a), z) for a in R]
    loft(s, p, 'gray', [oc(17.6, 0), oc(20.0, .7), oc(20.5, 1.7), oc(19.2, 2.7), oc(7.2, 5.2), oc(6.4, 5.2)], .20, 2)
    for i in range(n):                          # its eight plates, a gap between
        a0, a1 = R[i] + .055, R[i] + 2 * math.pi / n - .055; ap = math.cos(math.pi / n); m = (a0 + a1) / 2
        q = lambda r, a: pol(r * ap / math.cos(a - m), a); z = lambda r: 2.7 + (19.2 - r) * 2.5 / 12
        loft(s, p, 'case' if i % 2 else 'gray', [[(*q(18.3, a0), z(18.3) + d), (*q(18.3, a1), z(18.3) + d), (*q(8.6, a1 - .06), z(8.6) + d), (*q(8.6, a0 + .06), z(8.6) + d)] for d in (-.2, .62)], .20, 2)
        for t in (.25, .75): c = q(16.6, a0 + (a1 - a0) * t); s.screw(p, 'dark', (*c, z(16.6) + .58), (.2 * math.cos(m), .2 * math.sin(m), 1), .55, .14)
        c = pol(19.75 * ap, m); s.box(p, 'dark', c[0] - .5, c[0] + .5, c[1] - 1.8, c[1] + 1.8, .9, 2.0, edge=.12, turn=((0, 0, 1), math.degrees(m)))
    s.lathe(p, 'gun', [(4.6, 0), (4.6, 7.0), (5.9, 7.0), (6.5, 6.2), (6.5, 4.6), (5.6, 4.3), (5.6, 0)], (0, 0, 0), (0, 0, 1), 36, .10); s.lathe('beam', 'light', [(5.4, 0), (5.4, 4.2), (6.0, 4.0), (6.9, 2.6), (7.3, 1.2), (7.35, 0)], (0, 0, 0), (0, 0, 1), 32, .02)
    for i in range(4): s.rod(p, 'steel', (*pol(5.4, math.pi * i / 2), 6.4), (*pol(1.6, math.pi * i / 2), 7.35), .3, 10)
    s.lathe(p, 'rubber', [(-.4, 0), (-.4, 14), (.1, 15), (.1, 0)], (0, 0, 0), (0, 0, 1), 40, .1)


def mine(s):
    b, p = 'base', 'mine'
    s.lathe(b, 'gray', [(0, 0), (0, 11.0), (.5, 11.5), (1.5, 11.5), (2.0, 11.0), (2.0, 9.6), (1.2, 9.3), (1.2, 0)], (0, 0, 0), (0, 0, 1), 48, .10)
    for i in range(6): c = pol(11.1, math.pi * i / 3); s.box(b, 'dark', c[0] - 1.1, c[0] + 1.1, c[1] - 1.4, c[1] + 1.4, .2, 2.3, edge=.16, turn=((0, 0, 1), 60 * i))
    t = np.linspace(0, 2 * math.pi * 4, 97); tube(s, 'spring', 'steel', [(4.6 * math.cos(a), 4.6 * math.sin(a), 1.4 + 1.1 * a / t[-1]) for a in t], .24, 8)
    s.lathe(p, 'case', [(2.1, 0), (2.1, 10.6), (2.7, 11.1), (3.5, 11.0), (5.2, 9.5), (6.9, 6.9), (7.9, 4.4), (8.2, 3.6), (8.2, 0)], (0, 0, 0), (0, 0, 1), 60, .05)
    for i in range(12):                         # the ribs over its back
        a = math.pi * i / 6; c, n = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); o = [(11.35, 2.9), (11.35, 3.7), (9.8, 5.55), (7.2, 7.3), (4.4, 8.35), (3.6, 7.6), (6.4, 6.4), (9.0, 4.6), (10.4, 2.9)]
        loft(s, p, 'gun' if i % 2 else 'steel', [[tuple(c * u + n * k * (.62 + .05 * u) + np.array((0, 0, z))) for u, z in o] for k in (-1, 1)], .14)
    s.lathe(p, 'dark', [(7.6, 0), (7.6, 4.0), (8.5, 4.0), (9.0, 3.4), (9.0, 2.5), (8.5, 2.2), (8.5, 0)], (0, 0, 0), (0, 0, 1), 36, .08); s.lathe('beam', 'light', [(8.4, 0), (8.4, 2.1), (8.9, 2.0), (9.6, 1.2), (9.85, 0)], (0, 0, 0), (0, 0, 1), 28, .02)
    for i in range(3): c = pol(3.0, 2 * math.pi * i / 3 + .5); s.screw(p, 'steel', (*c, 8.95), (0, 0, 1), .38, .10)


# ---- the sentry's other heads (owner 2026-12-23 00:50: "go on the sentry expansion"): from the sprites of the missile pod (tawny, blue light down its
# front), the flame turret (a brown ball with pale vents on a pole) and the electric pod (a grey can, a red dome, red lamps). All sit in the same fork
def headmissile(s):
    g = 'head'; PV = np.array(PIVOT); s.lathe(g, 'gun', [(-7.2, 0), (-7.2, 1.7), (7.2, 1.7), (7.2, 0)], PV, (0, 1, 0), 20, .08)
    o = fillet([(-6.6, 38.2), (6.6, 38.2), (7.0, 41), (7.0, 52), (4.6, 55), (-4.6, 55), (-7.0, 52), (-7.0, 41)], .8, 3); b = loft(s, g, 'brown', [[(-8.6, y * .86, 44 + (z - 44) * .86) for y, z in o], [(-7.0, y, z) for y, z in o], [(6.0, y, z) for y, z in o], [(7.4, y * .94, 44 + (z - 44) * .95) for y, z in o]], .22, 3)
    for y in (-3.6, 3.6):
        for z in (41.8, 46.8, 51.6): s.cut(b, s.tool(s.lathe, [(-2, 0), (-2, 1.75), (4, 1.75), (4, 0)], (6.4, y, z), (1, 0, 0), 24)); s.lathe(g, 'dark', [(-2.2, 0), (-2.2, 1.72), (1.4, 1.72), (1.6, 1.95), (1.6, 1.5), (-1.9, 1.45), (-1.9, 0)], (6.4, y, z), (1, 0, 0), 24, .04); s.lathe('rockets', 'red', [(-1.6, 0), (-1.6, 1.2), (-.4, 1.2), (.6, .75), (1.3, .2), (1.35, 0)], (6.0, y, z), (1, 0, 0), 16, .04)
    s.box('light', 'light', 7.0, 7.9, -.75, .75, 40.4, 53.4, edge=.12)
    for k in (-1, 1):
        q = fillet([(-6.2, 40), (4.4, 40), (4.4, 52.4), (-2, 53.6), (-6.2, 50)], .8, 3); loft(s, g, 'tawny', [[(a, k * 6.8, z) for a, z in q], [(a, k * 7.5, z) for a, z in q]], .16)
        for a, z in ((-5.2, 41), (3.4, 41), (3.4, 51.4), (-5.2, 49.6)): s.screw(g, 'dark', (a, k * 7.45, z), (0, k, 0), .46, .14)
        s.text(g, 'stencil', 'UAC', (-1, k * 7.52, 46), (-k, 0, 0), (0, 0, 1), 3.4, .02)
    for i in range(5): s.box(g, 'ink', -8.75, -8.4, -3.6, 3.6, 41 + i * 1.7, 41.8 + i * 1.7, edge=0)


def headflame(s):
    g = 'head'; PV = np.array(PIVOT); s.lathe(g, 'gun', [(-7.2, 0), (-7.2, 1.7), (7.2, 1.7), (7.2, 0)], PV, (0, 1, 0), 20, .08); s.lathe(g, 'brown', [(-7.4 * math.cos(a), 7.4 * math.sin(a)) for a in np.linspace(.35, math.pi - .5, 14)], PV, (1, 0, 0), 32, .02)
    s.lathe(g, 'case', [(-1.3, 7.1), (-1.3, 7.9), (1.3, 7.9), (1.3, 7.1)], PV, (1, 0, 0), 36, .10)
    for i in range(8): a = math.pi * i / 4 + .39; c = PV + np.array((-3.4, 6.35 * math.cos(a), 6.35 * math.sin(a))); s.lathe(g, 'pale', [(0, 0), (0, 1.15), (.5, 1.0), (.5, .6), (.1, .5), (.1, 0)], c, (-.45, math.cos(a), math.sin(a)), 16, .05)
    s.lathe(g, 'dark', [(5.6, 0), (5.6, 4.4), (8.0, 4.0), (9.6, 2.7), (15.4, 2.5), (16.0, 3.1), (18.6, 3.6), (18.8, 3.1), (16.2, 2.2), (11, 1.9), (11, 0)], PV, (1, 0, 0), 30, .08); s.lathe('light', 'light', [(12.4, 0), (12.4, 1.8), (13.2, 1.2), (13.5, 0)], PV, (1, 0, 0), 20, .02)
    for i in range(6): a = math.pi * i / 3; s.box(g, 'ink', 16.4, 18.2, 44 * 0 + 3.25 * math.cos(a) - .35, 3.25 * math.cos(a) + .35, 44 + 3.25 * math.sin(a) - .35, 44 + 3.25 * math.sin(a) + .35, edge=.04)
    tube(s, g, 'brass', [(-5.0, 0, 38.8), (-3.0, 0, 36.6), (4.0, 0, 37.0), (10.0, 0, 39.4), (13.0, 0, 41.4), (13.6, 0, 42.4)], .5, 12)
    for y in (-3.0, 3.0): s.lathe(g, 'red', [(-6.4, 0), (-6.2, 1.6), (-5.2, 2.3), (4.4, 2.3), (5.4, 1.6), (5.6, .6), (6.6, .6), (6.6, 0)], (-6.8, y, 51.6), (1, 0, 0), 22, .06); s.box(g, 'gun', -9.6, -8.6, y - 2.5, y + 2.5, 49.0, 54.0, edge=.10)


def headshock(s):
    g = 'head'; PV = np.array(PIVOT); s.lathe(g, 'gun', [(-7.2, 0), (-7.2, 1.7), (7.2, 1.7), (7.2, 0)], PV, (0, 1, 0), 20, .08)
    s.lathe(g, 'case', [(-7.6, 0), (-7.6, 5.4), (-6.6, 6.4), (-5.0, 6.4), (-4.6, 6.0), (3.6, 6.0), (4.0, 6.4), (5.4, 6.4), (6.2, 5.4), (6.2, 0)], PV, (1, 0, 0), 32, .10)
    for i in range(4):
        a = math.pi * i / 2 + .785; c = PV + np.array((-.5, 6.2 * math.cos(a), 6.2 * math.sin(a))); n = np.array((0, math.cos(a), math.sin(a))); w = np.cross(n, (1, 0, 0)); q = fillet([(-3.6, -1.5), (3.6, -1.5), (3.6, 1.5), (-3.6, 1.5)], .4, 3); loft(s, g, 'gun', [[tuple(c + np.array((u, 0, 0)) + w * v + n * d) for u, v in q] for d in (-.6, .35)], .10)
        for u in (-1.8, 1.8): s.lathe('light', 'light', [(.2, 0), (.2, .8), (.6, .55), (.7, 0)], c + np.array((u, 0, 0)), n, 14, .02)
    s.lathe('light', 'light', [(6.0, 0), (6.0, 4.4), (7.2, 4.0), (8.4, 2.8), (9.0, 1.4), (9.1, 0)], PV, (1, 0, 0), 28, .02)
    for i in range(3):
        a = 2 * math.pi * i / 3 + math.pi / 2; P = lambda x, r: (x, r * math.cos(a), 44 + r * math.sin(a)); path = np.array([P(4.6, 6.2), P(8.0, 7.6), P(12.0, 7.0), P(15.6, 4.2), P(17.2, 1.7)]); q = [path[0]]; [q.extend([(path[j] * (1 - t) + path[j + 1] * t) for t in (.5, 1)]) for j in range(4)]; tube(s, g, 'dark', q, .62, 12); s.lathe(g, 'brass', [(-1.1 * math.cos(t), 1.1 * math.sin(t)) for t in np.linspace(.2, math.pi - .2, 8)], path[-1], (1, 0, 0), 16, 0)
        for x in (7.4, 9.2, 11.0): s.lathe(g, 'pale', [(-.35, 0), (-.35, 1.25), (.35, 1.25), (.35, 0)], P(x, 7.55 - abs(x - 9.2) * .10), (1, 0, 0), 16, .06)


def swarmer(s):                             # a brown ball in two halves, a band, studs, blue lamps; and the razor mites that live in it
    for p, k in (('ball_top', 1), ('ball_bottom', -1)):
        s.lathe(p, 'brown', [(.55, 0), (.55, 9.5)] + [(10 * math.sin(a), 10 * math.cos(a)) for a in np.linspace(.09, 1.45, 10)] + [(10.0, 0)], (0, 0, 0), (0, 0, k), 40, .04); s.lathe(p, 'gun', [(.12, 0), (.12, 10.35), (.9, 10.45), (1.25, 10.0), (1.25, 0)], (0, 0, 0), (0, 0, k), 40, .08)
        for r, n in ((.55, 10), (1.02, 6)):
            for i in range(n): a = 2 * math.pi * (i + .5) / n; d = np.array((math.cos(r) * math.cos(a), math.cos(r) * math.sin(a), k * math.sin(r))); s.lathe(p, 'steel', [(9.8, 0), (9.8, .55), (10.25, .4), (10.32, 0)], (0, 0, 0), d, 10, .04)
        for i in range(4): a = math.pi * i / 2; d = np.array((math.cos(.5) * math.cos(a), math.cos(.5) * math.sin(a), k * math.sin(.5))); s.lathe(p, 'dark', [(9.6, 0), (9.6, 1.9), (10.2, 1.8), (10.2, 1.3), (9.9, 1.2), (9.9, 0)], (0, 0, 0), d, 18, .05); s.lathe('light', 'light', [(9.8, 0), (9.8, 1.2), (10.15, .8), (10.25, 0)], (0, 0, 0), d, 14, .02)
    s.lathe('ball_top', 'gun', [(9.9, 0), (9.9, 1.5), (10.8, 1.3), (10.8, 0)], (0, 0, 0), (0, 0, 1), 18, .08)


def mite(s):
    m = 'mite'; s.lathe(m, 'gun', [(-3.4, 0), (-3.2, .8), (-1.6, 1.5), (.8, 1.4), (2.6, .7), (3.2, 0)], (0, 0, 0), (1, 0, 0), 14, .05); s.lathe(m, 'red', [(0, 0), (0, .5), (.35, 0)], (2.0, .55, .55), (.6, .5, .6), 10, .0); s.lathe(m, 'red', [(0, 0), (0, .5), (.35, 0)], (2.0, -.55, .55), (.6, -.5, .6), 10, .0)
    for k in (-1, 1):
        for q in ([(1.6, .8), (3.6, 3.2), (1.2, 6.4), (-3.4, 8.6), (-1.0, 5.2), (-1.4, .8)], [(-1.2, .8), (-2.0, 3.0), (-6.2, 5.2), (-4.2, 2.2), (-2.8, .6)]): loft(s, m, 'bright', [[(x, k * y, z) for x, y in q] for z in (-.10, .14)], .05)


def beacon(s):                              # the shield emitter's brother: the same blue steel, a red lamp for a head
    p = 'beacon'
    s.lathe(p, 'gun', [(1.0, 0), (1.0, 4.6), (2.2, 5.0), (3.6, 4.7), (4.2, 4.0), (4.2, 0)], (0, 0, 0), (0, 0, 1), 32, .10); s.lathe(p, 'bluesteel', [(4.0, 0), (4.0, 3.95), (6.3, 3.95), (6.6, 3.65), (7.0, 3.65), (7.3, 3.95), (18.0, 3.95), (18.3, 3.65), (18.7, 3.65), (19.0, 3.95), (20.6, 3.95), (21.4, 3.3), (21.4, 0)], (0, 0, 0), (0, 0, 1), 40, .05)
    for i in range(3):
        a = 2 * math.pi * i / 3; c, n = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); o = fillet([(3.4, 1.2), (3.4, 6.2), (4.6, 5.8), (8.6, 1.5), (9.2, .1), (6.4, .1)], .3); loft(s, p, 'gray', [[tuple(c * u + n * k * .62 + np.array((0, 0, z))) for u, z in o] for k in (-1, 1)], .10)
    s.lathe(p, 'gun', [(21.2, 0), (21.2, 2.4), (22.2, 2.6), (22.8, 1.4), (25.6, 1.1), (25.6, 2.6), (26.2, 2.7), (26.2, 0)], (0, 0, 0), (0, 0, 1), 24, .06); s.lathe('light', 'light', [(26.0, 0), (26.0, 2.5), (27.2, 2.4), (28.8, 1.5), (29.4, 0)], (0, 0, 0), (0, 0, 1), 24, .02)
    for i in range(4): a = math.pi * i / 2 + .785; s.rod(p, 'dark', (2.5 * math.cos(a), 2.5 * math.sin(a), 26), (1.9 * math.cos(a), 1.9 * math.sin(a), 29.6), .24, 8)
    s.ring(p, 'dark', (0, 0, 29.7), (0, 0, 1), 1.9, .28, 20, 8); ribbon(s, p, 'dark', [pol(4.12, math.pi + t) for t in np.linspace(-.42, .42, 7)] + [pol(3.7, math.pi + t) for t in np.linspace(.42, -.42, 7)], 8.2, 16.8, .08)
    for i, m in enumerate(('kblue', 'green_', 'kgold', 'red')): s.lathe(p, m, [(0, 0), (0, .8), (.35, .8), (.55, .5), (.55, 0)], (-4.05, 0, 9.5 + i * 2.0), (-1, 0, 0), 16, .04)
    for k in (-1, 1): s.text(p, 'stencil', 'UAC', (0, k * 3.93, 12.6), (0, 0, 1), (k, 0, 0), 3.4, .10)


smooth.MATS.update({'brown': ((.125, .062, .028), .38, .45, (.42, .33, .22), .75, .18), 'tawny': ((.38, .235, .055), .35, .50, (.36, .30, .22), .70, .16)})
MAKE = dict(sentry=(sentry, ('barrels',)), case=(case, ('lid',)), shield=(shield, ()), remote=(remote, ()), pad=(pad, ()), disc=(disc, ()), mine=(mine, ('base', 'spring')), headmissile=(headmissile, ('rockets',)), headflame=(headflame, ()), headshock=(headshock, ()), swarmer=(swarmer, ('ball_bottom',)), mite=(mite, ()), beacon=(beacon, ()))


# ---- INTO: from the forged meshes (GA/<name>.npz, <name>_raw.png) to what the game loads. Heights / 1.2 for what stands in the world; what is held is in
# centimetres in the controller's own frame (x along the aim, y left, z up, the controller at 0), as Avatar/docs/FOR_WEAPON_SETS.md
GA = os.environ.get('GA', '/home/claude/ga'); TALL = np.array((1, 1, 1.2))
FLAT = dict(green=(70, 255, 80), yellow=(255, 226, 60), orange=(255, 140, 30), red=(255, 40, 30), off=(26, 28, 26), ok=(60, 255, 190), no=(255, 50, 40), tracer=(255, 214, 110), brass=(196, 142, 52), white=(255, 255, 255), blue=(90, 150, 255))
SKIN = dict(headmissile='sentry_missile', headflame='sentry_flame', headshock='sentry_shock')
HEADS = [(k, SKIN[k]) for k in ('headmissile', 'headflame', 'headshock')]


def load(k):
    d = np.load(os.path.join(GA, k + '.npz')); return {n: [d['%s_%d' % (n, i)] for i in range(4)] for n in d['names']}


def turn(v, n, at, axis, deg):              # about an axis through a point
    a = np.array(axis, float); a /= np.linalg.norm(a); t = math.radians(deg); r = lambda q: q * math.cos(t) + np.cross(a, q) * math.sin(t) + np.outer(q @ a, a) * (1 - math.cos(t)); at = np.array(at, float)
    return r(v - at) + at, r(n)


unit = lambda n: n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)


def out(name, surfs, tall=True):            # surfs: [(name, [(v, n) a frame], uv, tris)]
    from forge2.mesh import write_md3_tris
    F = max(len(f) for _, f, _, _ in surfs); T = TALL if tall else np.ones(3); S = []
    for q, f, uv, tri in surfs: f = f * F if len(f) == 1 else f; S.append((q, np.array([v / T for v, _ in f]), np.array([unit(n * T) for _, n in f]), uv, tri))
    lo = min(s[1].min() for s in S); hi = max(s[1].max() for s in S); assert -511 < lo and hi < 511, name
    print('%-14s %2d frames %6d triangles  z %.1f..%.1f' % (name, F, write_md3_tris(os.path.join(OUT, name + '.md3'), S, S[0][0] + '.png'), min(s[1][..., 2].min() for s in S), max(s[1][..., 2].max() for s in S)))


def one(m, k): return (k, [(m[k][0], m[k][1])], m[k][2], m[k][3])


def quad(v, uv=((0, 0), (1, 0), (1, 1), (0, 1))):
    v = np.array(v, float); n = unit(np.cross(v[1] - v[0], v[3] - v[0])); return v, np.tile(n, (4, 1)), np.array(uv, float), np.array([(0, 1, 2), (0, 2, 3)])


def join(parts):
    V, N, U, F, o = [], [], [], [], 0
    for v, n, u, f in parts: V.append(v); N.append(n); U.append(u); F.append(np.asarray(f) + o); o += len(v)
    return [np.concatenate(q) for q in (V, N, U, F)]


def into():
    from PIL import Image, ImageDraw, ImageFilter
    import shutil
    os.makedirs(OUT, exist_ok=True)
    for k in MAKE:                                          # as they came out of Forge, ONLY where there is none yet: the aged ones (age.py) stand here and are never written over
        a, b = os.path.join(GA, k + '_raw.png'), os.path.join(OUT, SKIN.get(k, k) + '.png')
        if k != 'beacon' and os.path.exists(a) and not os.path.exists(b): shutil.copyfile(a, b); print('raw skin', b)
    Image.new('RGBA', (8, 8), (0, 0, 0, 0)).save(os.path.join(OUT, 'li_clear.png'))
    for k, c in FLAT.items(): Image.new('RGB', (8, 8), c).save(os.path.join(OUT, 'li_%s.png' % k))
    sen, cas, shi, rem, pd, dis, mi = (load(k) for k in ('sentry', 'case', 'shield', 'remote', 'pad', 'disc', 'mine'))

    # ---- THE SENTRY. Root frames: 0-4 the lid, 4-10 the folded tripod comes up out of the case, 10-16 the legs go out; the feet stay on the floor
    lid = [turn(*cas['lid'][:2], (0, 6.4, 7.6), (1, 0, 0), -a) for a in (0, 28, 70, 108, 126)]
    side = lambda q: np.c_[q[:, 1], -q[:, 0], q[:, 2]]; cas['case'][:2] = map(side, cas['case'][:2]); lid = [(side(v), side(n)) for v, n in lid]       # across the gun: the lid falls forward between two feet, so no leg goes through it
    fold = math.degrees(math.atan2(19.0 - HINGE[0] - .4, HINGE[1] - .9))
    def legs(shut):
        r = []
        for i, a in enumerate(LEGS): c, n = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)); r.append(turn(*sen['leg%d' % i][:2], tuple(c * HINGE[0] + np.array((0, 0, HINGE[1]))), n, fold * shut))
        return r
    ease = lambda t: t * t * (3 - 2 * t); plan = [(1, 0)] * 5 + [(1, ease(i / 6)) for i in range(1, 7)] + [(1 - ease(i / 6), 1) for i in range(1, 7)]; rise = []; tri = [[], [], [], []]
    for shut, up in plan:
        L = legs(shut); z = -min(v[:, 2].min() for v, _ in L); z = z * up - 57 * (1 - up); rise.append(z / 1.2)
        for q, (v, n) in zip(tri, [tuple(sen['hub'][:2])] + L): q.append((v + (0, 0, z), n))
    out('sentry_base', [one(cas, 'case'), ('lid', lid + [lid[-1]] * 12, *cas['lid'][2:])] + [(k, f, *sen[k][2:]) for k, f in zip(('hub', 'leg0', 'leg1', 'leg2'), tri)])
    print('RISE (sentry.zs):', ', '.join('%.2f' % z for z in rise))
    piv = np.array(PIVOT); mv = lambda m, k, o: (k, [(m[k][0] - o, m[k][1])], m[k][2], m[k][3])
    out('sentry_yoke', [mv(sen, 'yoke', piv)]); out('sentry_head', [mv(sen, 'head', piv), mv(sen, 'eye', piv)])
    out('sentry_barrels', [('barrels', [turn(sen['barrels'][0] - piv, sen['barrels'][1], (0, 0, 0), (1, 0, 0), 15 * i) for i in range(4)], *sen['barrels'][2:])])     # six barrels: 60 degrees is a whole turn to the eye
    star = [quad([(22.5, -9 * c, -9 * s_), (45, -9 * c, -9 * s_), (45, 9 * c, 9 * s_), (22.5, 9 * c, 9 * s_)]) for c, s_ in ((1, 0), (.5, .866), (-.5, .866))]
    v, n, u, f = join(star); out('sentry_flash', [('flash', [(v, n)], u, f)])
    g = 128; yy, xx = np.mgrid[0:g, 0:g] / (g - 1.); d = np.abs(yy - .5) * 2; w = np.clip(1 - xx, 0, 1) ** .7 * (.55 + .45 * np.abs(np.sin(xx * 17 + 1))) * .8; k = np.clip((w - d) / .25, 0, 1); im = np.zeros((g, g, 4), np.uint8); im[..., 0] = 255; im[..., 1] = 150 + 105 * k; im[..., 2] = 40 + 200 * k ** 3; im[..., 3] = np.where(w > d, 255, 0); Image.fromarray(im).save(os.path.join(OUT, 'flash.png'))
    s = Boxes(); out('tracer', [('tracer', [(s.box(-22, 22, -.35, .35, -.35, .35)[0], s.last[1])], s.last[2], s.last[3])]); s.box(-1.5, 1.5, -.5, .5, -.5, .5); out('casing', [('casing', [(s.last[0], s.last[1])], s.last[2], s.last[3])])

    # ---- the mine: 0 at rest, 1-6 its dome leaps, the spring after it as far as it goes
    lift = [0, 7, 18, 28, 35, 39, 41]; b = mi['spring'][0]; zz = b[:, 2] - 1.2
    out('mine', [one(mi, 'base'), ('spring', [(np.c_[b[:, :2], 1.2 + zz * (1 + min(q, 20) / 1.5)], mi['spring'][1]) for q in lift], *mi['spring'][2:])] + [(k, [(mi[k][0] + (0, 0, q), mi[k][1]) for q in lift], *mi[k][2:]) for k in ('mine', 'beam')])
    out('pad', [one(pd, k) for k in ('pad', 'ringlight', 'well')]); out('disc', [one(dis, k) for k in ('disc', 'beam')]); out('shield', [one(shi, k) for k in ('shield', 'lights')])
    # ---- its other heads, about the same pivot; and each head lying on the floor, and in the hand (held under its top)
    gun = {k: sen[k] for k in ('head', 'eye', 'barrels')}
    def lone(name, m, hold):
        lo = min(q[0][:, 2].min() for q in m.values()); hi = max(q[0][:, 2].max() for q in m.values()) if hold is None else hold[1]; mx = np.concatenate([q[0][:, 0] for q in m.values()]); cx = (mx.min() + mx.max()) / 2; hx = cx if hold is None else hold[0]
        out('floor_' + name, [(k, [(q[0] - (cx, 0, lo), q[1])], q[2], q[3]) for k, q in m.items()]); out('held_' + name, [(k, [((q[0] - (hx, 0, hi)) * .85, q[1])], q[2], q[3]) for k, q in m.items()], tall=False)
    lone('gun', gun, (-7, 52.5))
    for k, name in HEADS:
        m = load(k); m = {q: m[q] for q in ('head', 'light', 'rockets') if q in m}; out(name, [mv(m, q, piv) for q in m]); lone(name, m, None)

    # ---- the swarmers' ball, 0 shut to 3 open, 4 shut; a mite
    sw = load('swarmer'); gap = lambda v, d: v + np.c_[v[:, 0] * 0, v[:, 0] * 0, np.where(v[:, 2] > 0, d, -d)]; D = (0, 2.2, 5, 7.5, 0); K3 = ('ball_top', 'ball_bottom', 'light')
    out('ball', [(k, [(gap(sw[k][0], d), sw[k][1]) for d in D], *sw[k][2:]) for k in K3]); out('floor_ball', [(k, [(sw[k][0] + (0, 0, 10), sw[k][1])], *sw[k][2:]) for k in K3])
    be = load('beacon'); out('beacon', [one(be, k) for k in ('beacon', 'light')]); out('held_beacon', [(k, [turn((be[k][0] - (0, 0, 11)) * .75, be[k][1], (0, 0, 0), (0, 1, 0), 20)], *be[k][2:]) for k in ('beacon', 'light')], tall=False)       # for companion.zs, whose MODELDEF is its own
    out('mite', [one(load('mite'), 'mite')]); out('held_ball', [(k, [(sw[k][0] * .56 + (7, 0, 0), sw[k][1])], *sw[k][2:]) for k in K3], tall=False)
    cas = load('case'); out('case', [one(cas, 'case'), one(cas, 'lid')])

    # ---- the remote: its screen cut out as a surface of its own, so any skin laid on the body leaves it be
    v, n, u, f = rem['remote']; on = np.abs(v[:, 0] + 1.45) < .04; face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); m = on[f].all(1) & (np.abs(unit(face)[:, 0]) > .95); assert m.sum(), 'no screen found'
    q = v[np.unique(f[m])]; y0, y1, z0, z1 = q[:, 1].min(), q[:, 1].max(), q[:, 2].min(), q[:, 2].max(); print('screen: %d triangles, y %.1f..%.1f z %.1f..%.1f' % (m.sum(), y0, y1, z0, z1)); su = np.c_[(y1 - v[:, 1]) / (y1 - y0), (z1 - v[:, 2]) / (z1 - z0)]
    def pick(mask, uv): i = np.unique(f[mask]); w = np.zeros(len(v), int); w[i] = np.arange(len(i)); return v[i], n[i], uv[i], w[f[mask]]
    B, S = pick(~m, u), pick(m, su); rs = lambda fn: [('remote', [fn(B[0], B[1])], B[2], B[3]), ('screen', [fn(S[0], S[1])], S[2], S[3])]
    out('remote', rs(lambda a, b: (a, b)))
    def screen(name, c, blip):
        z = 256; c = np.array(c, float); im = Image.new('RGB', (z, z), tuple((c * .10).astype(int))); d = ImageDraw.Draw(im); mid = (z / 2, z * .66)
        for i in range(0, z, 24): d.line((i, 0, i, z), fill=tuple((c * .34).astype(int)), width=2); d.line((0, i, z, i), fill=tuple((c * .34).astype(int)), width=2)
        for r in (34, 68, 104): d.ellipse((mid[0] - r, mid[1] - r, mid[0] + r, mid[1] + r), outline=tuple((c * .72).astype(int)), width=3)
        d.line((mid[0], mid[1], mid[0] + 60, mid[1] - 84), fill=tuple((c * .85).astype(int)), width=3)
        if blip:
            x, y = mid[0] + 26, mid[1] - 46
            for r, k in ((17, .55), (11, .85), (7, 1.)): d.ellipse((x - r, y - r, x + r, y + r), fill=tuple(np.clip(c * k + (r < 8) * 150, 0, 255).astype(int)))
        Image.blend(im, im.filter(ImageFilter.GaussianBlur(4)), .35).save(os.path.join(OUT, name + '.png'))
    screen('screen_dark', (60, 200, 70), False); screen('screen_green', (80, 255, 90), True); screen('screen_red', (255, 54, 40), True)

    # ---- THE WALL: a curve of hexagon panes round the emitter, each with its own lit edge; it grows from the floor up. Map units: 56 out, 62 degrees a side, 72 tall
    R, HALF, H_, r = 56., math.radians(62), 72., 10.0; w = r * math.sqrt(3); rows = int((H_ - 2 * r) / (1.5 * r)) + 1; cells = []
    for j in range(rows + 1):
        z = r * .9 + j * 1.5 * r; m_ = int(R * HALF / w)
        for i in range(-m_ - 1, m_ + 1):
            a = (i + (.5 if j % 2 else 0.) ) * w
            if abs(a) + w / 2 <= R * HALF + 2 and z + r * .6 <= H_ + 6: cells.append((a, z))
    fr = []
    for t in (.15, .45, .75, 1.):
        V, U, F, N = [], [], [], []
        for a, z in cells:
            k = np.clip((t * 1.5 - z / H_) * 2.2, .02, 1) if t < 1 else 1.; o = len(V)
            for i in range(-1, 6):
                da, dz = (0, 0) if i < 0 else (math.sin(math.pi * i / 3) * r * .97, math.cos(math.pi * i / 3) * r * .97); th = (a + da * k) / R; V.append((R * math.cos(th), R * math.sin(th), max(0, z + dz * k))); N.append((math.cos(th), math.sin(th), 0)); U.append((.5 + da / r * .5, .5 - dz / r * .5))
            F += [(o, o + 1 + i, o + 1 + (i + 1) % 6) for i in range(6)]
        fr.append((np.array(V), np.array(N, float)))
    out('wall', [('wall', fr, np.array(U), np.array(F))], tall=False); print('wall: %d panes' % len(cells))
    g = 256; yy, xx = (np.mgrid[0:g, 0:g] / (g - 1.) - .5) * 2; e = np.maximum(np.abs(xx) / .866, np.abs(yy) + np.abs(xx) / 1.732)       # 1 at a pane's edge
    glow = np.exp(-np.clip(.97 - e, 0, 9) / .10) + .16 + .10 * np.clip(e, 0, 1) ** 3 + .05 * (((yy * 32).astype(int) % 2) == 0)
    for k in ('green', 'yellow', 'orange', 'red'): c = np.array(FLAT[k], float); Image.fromarray(np.clip(c * np.clip(glow, 0, 1)[..., None] + 120 * np.clip(glow - .92, 0, 1)[..., None], 0, 255).astype(np.uint8)).save(os.path.join(OUT, 'wall_%s.png' % k))

    # ---- THE GHOSTS: where it will stand, in one flat light
    full = [sen[k] for k in ('hub', 'leg0', 'leg1', 'leg2', 'yoke', 'head', 'barrels')]
    for k, p in (('sentry', full), ('pad', list(pd.values())), ('disc', list(dis.values())), ('shield', list(shi.values())), ('mine', [mi['base'], mi['mine']])): v, n, u, f = join(p); out('ghost_' + k, [('ghost', [(v, n)], u, f)])

    # ---- IN THE HAND, centimetres
    def held(name, m, k, fn, parts=None): out('held_' + name, [(q, [tuple(a * (k if i == 0 else 1) for i, a in enumerate(fn(m[q][0], m[q][1])))], m[q][2], m[q][3]) for q in parts or m], tall=False)
    held('case', cas, 1.1, lambda v, n: ((np.c_[v[:, 0], v[:, 2] - 6.3, -v[:, 1] - 8.6]), np.c_[n[:, 0], n[:, 2], -n[:, 1]]))         # by its handle, as it was carried in
    held('disc', dis, .58, lambda v, n: (v + (15.5, 0, -2.5), n)); held('mine', mi, .55, lambda v, n: (v + (10.5, 0, -4), n))
    held('shield', shi, .85, lambda v, n: turn(v - (0, 0, 10), n, (0, 0, 0), (0, 1, 0), 20))
    r2 = {k: q for k, q in zip(('remote', 'screen'), (B, S))}; held('remote', r2, .5, lambda v, n: turn(v - (0, 0, 7.5), n, (0, 0, 0), (0, 1, 0), 42))
    modeldef(); brights(); icons()


class Boxes:                                # a plain box; uv all at the middle of its flat skin
    def box(s, x0, x1, y0, y1, z0, z1):
        c = lambda i: ((x0, x1)[i & 1], (y0, y1)[i >> 1 & 1], (z0, z1)[i >> 2 & 1]); s.last = join([quad([c(i) for i in q], ((.5, .5),) * 4) for q in ((1, 3, 7, 5), (2, 0, 4, 6), (3, 2, 6, 7), (0, 1, 5, 4), (4, 5, 7, 6), (2, 3, 1, 0))]); return s.last


BRIGHT = ['li_' + k for k in FLAT if k not in ('off', 'brass')] + ['flash', 'screen_dark', 'screen_green', 'screen_red']


def brights():
    open(os.path.join(HERE, '..', 'GLDEFS.txt'), 'w').write('// GENERATED by tools/gadgets.py into: the lit parts\' skins, full bright in the dark. The lights themselves are made in ZScript (fakelight.zs)\n' + ''.join('brightmap texture models/rsqga/%s.png\n{\n\tmap models/rsqga/%s.png\n}\n' % (k, 'flash' if k == 'flash' else 'li_white') for k in BRIGHT))


def modeldef():
    T = ['// GENERATED by tools/gadgets.py into. Do not edit. RSQ Gadgets\' models: Forge 2, from the sprites of the tools the owner sent (2026-12-23)\n// QGAH in the hand (centimetres, the controller\'s frame: FOR_WEAPON_SETS.md), QGAI lying on the floor, the rest standing in the world.\n']
    HELD = ['Scale -1.0 1.0 1.0', 'Offset 0.0 -30.0 -5.0', 'NoInterpolation']
    def m(cls, sprite, fr, models, lines=(), k=1.0):    # models: [(md3, (skin a surface...), frame)]
        T.append('Model %s\n{\n\tPath "models/rsqga"\n' % cls)
        for i, (md, skins, _) in enumerate(models): T.append('\tModel %d "%s.md3"\n' % (i, md) + ''.join('\tSurfaceSkin %d %d "%s.png"\n' % (i, j, q) for j, q in enumerate(skins)))
        if not any('Scale' in q for q in lines): T.append('\tScale %.3f %.3f %.3f\n' % (k, k, k))
        T.extend('\t%s\n' % q for q in lines); T.extend('\tFrameIndex %s %s %d %d\n' % (sprite, fr, i, f) for i, (_, _, f) in enumerate(models)); T.append('}\n')
    def tool(cls, held, floor, k): [m(cls, 'QGAH', fr, [(md, sk, 0)], HELD) for fr, md, sk in held]; m(cls, 'QGAI', floor[0], [(floor[1], floor[2], 0)], floor[3] if len(floor) > 3 else (), k)
    far = lambda c: ('held_remote', ('remote', 'screen_' + c))
    tool('RSQGA_SentryGun', [('A', 'held_case', ('case', 'case'))], ('A', 'case', ('case', 'case')), .8)
    tool('RSQGA_Decoy', [('B', 'held_disc', ('disc', 'li_green')), ('E', *far('dark')), ('F', *far('green'))], ('B', 'disc', ('disc', 'li_green')), .7)
    tool('RSQGA_Shield', [('C', 'held_shield', ('shield', 'li_green'))], ('C', 'shield', ('shield', 'li_green')), .8)
    tool('RSQGA_Mine', [('D', 'held_mine', ('mine', 'mine', 'mine', 'li_off')), ('F', *far('red'))], ('D', 'mine', ('mine', 'mine', 'mine', 'li_off')), .7)
    tool('RSQGA_Teleporter', [('E', *far('dark')), ('F', *far('green')), ('O', 'held_pad', ('pad', 'li_green', 'li_green'))], ('E', 'pad', ('pad', 'li_green', 'li_green')), .5)       # held_pad: tools/looks.py
    tool('RSQGA_Emergency', [('G', *far('red'))], ('F', 'remote', ('remote', 'screen_red')), .7)
    ball = lambda n, l: (n, ('swarmer', 'swarmer', 'li_' + l))
    tool('RSQGA_HeadGun', [('H', 'held_gun', ('sentry', 'li_green', 'sentry'))], ('G', 'floor_gun', ('sentry', 'li_green', 'sentry')), .9)
    for i, (k, n) in enumerate(HEADS): q = (n, 'li_green') + ((n,) if i == 0 else ()); tool('RSQGA_' + ('HeadMissile', 'HeadFlame', 'HeadShock')[i], [('IJK'[i], 'held_' + n, q)], ('HIJ'[i], 'floor_' + n, q), .9)
    tool('RSQGA_Swarmers', [('L', *ball('held_ball', 'blue')), ('M', *ball('held_ball', 'off'))], ('K', *ball('floor_ball', 'blue')), .7)
    for i in range(5): m('RSQGA_SwarmOut', 'QGAB', 'ABCDE'[i], [(*ball('ball', 'red' if 0 < i < 4 else 'blue'), i)], k=.7)
    m('RSQGA_Mite', 'QGAO', 'A', [('mite', ('mite',), 0)], ['USEACTORPITCH', 'USEACTORROLL'], .9)
    base = ('case', 'case') + ('sentry',) * 4
    for i in range(17): m('RSQGA_SentryOut', 'QGAS', chr(65 + i), [('sentry_base', base, i)])
    m('RSQGA_SentryYoke', 'QGAY', 'A', [('sentry_yoke', ('sentry',), 0)])
    for i in range(12):                     # A-D nobody seen, its eye green; E-H firing; I-L someone in its eye
        q = [('sentry_head', ('sentry', 'li_green' if i < 4 else 'li_red'), 0), ('sentry_barrels', ('sentry',), i % 4)] + ([('sentry_flash', ('flash',), 0)] if 4 <= i < 8 else [])
        m('RSQGA_SentryHead', 'QGAG', chr(65 + i), q, ['USEACTORPITCH', 'USEACTORROLL', 'NoInterpolation', 'DONTCULLBACKFACES'])
    H = ['USEACTORPITCH', 'USEACTORROLL', 'DONTCULLBACKFACES']
    for i in range(4): m('RSQGA_SentryHead', 'QGAK', 'ABCD'[i], [('sentry_missile', ('sentry_missile', 'li_' + ('green', 'red')[i & 1], 'sentry_missile' if i < 2 else 'li_clear'), 0)], H)       # C, D: its tubes are empty
    for i, c in enumerate(('green', 'red', 'orange')): m('RSQGA_SentryHead', 'QGAL', 'ABC'[i], [('sentry_flame', ('sentry_flame', 'li_' + c), 0)], H)
    for i, c in enumerate(('off', 'blue', 'white')): m('RSQGA_SentryHead', 'QGAN', 'ABC'[i], [('sentry_shock', ('sentry_shock', 'li_' + c), 0)], H)
    m('RSQGA_Tracer', 'QGAT', 'A', [('tracer', ('li_tracer',), 0)], ['USEACTORPITCH', 'NoInterpolation']); m('RSQGA_Casing', 'QGAC', 'A', [('casing', ('li_brass',), 0)], ['USEACTORPITCH', 'USEACTORROLL', 'NoInterpolation'])
    for i, c in enumerate(('off', 'red')): m('RSQGA_MineOut', 'QGAM', 'AB'[i], [('mine', ('mine', 'mine', 'mine', 'li_' + c), 0)], ['USEACTORPITCH'], k=.7)
    for i in range(1, 7): m('RSQGA_MineOut', 'QGAM', 'BCDEFGH'[i], [('mine', ('mine', 'mine', 'mine', 'li_red'), i)], ['USEACTORPITCH'], k=.7)        # (on a wall or a ceiling)
    for i, c in enumerate(('green', 'red')): m('RSQGA_PadOut', 'QGAP', 'AB'[i], [('pad', ('pad', 'li_' + c, 'li_' + c), 0)], k=.8)
    for i, c in enumerate(('off', 'green')): m('RSQGA_DecoyOut', 'QGAD', 'AB'[i], [('disc', ('disc', 'li_' + c), 0)], k=.8)
    C4 = ('green', 'yellow', 'orange', 'red')
    for i, c in enumerate(C4 + ('off',)): m('RSQGA_ShieldOut', 'QGAE', 'ABCDE'[i], [('shield', ('shield', 'li_' + c), 0)], k=.9)
    for i in range(3): m('RSQGA_ShieldWall', 'QGAW', 'ABC'[i], [('wall', ('wall_green',), i)], ['DONTCULLBACKFACES'])
    for i, c in enumerate(C4): m('RSQGA_ShieldWall', 'QGAW', 'DEFG'[i], [('wall', ('wall_' + c,), 3)], ['DONTCULLBACKFACES'])
    for i, (k, z) in enumerate((('sentry', 1.), ('disc', .8), ('shield', .9), ('mine', .7), ('pad', .8))):
        for j, c in enumerate(('ok', 'no')): m('RSQGA_Ghost', 'QGAJ', chr(65 + i + 5 * j), [('ghost_' + k, ('li_' + c,), 0)], ['NoInterpolation', 'USEACTORPITCH'], k=z)
    open(os.path.join(HERE, '..', 'MODELDEF.txt'), 'w').write(''.join(T))


# ---- THE PICTURES RSQ Wheel's ring of items and the status bar show: each tool drawn from its own model
ICON = [('SEN', None, None), ('DEC', 'disc', ('disc', 'li_green')), ('SHI', 'shield', ('shield', 'li_green')), ('MIN', 'mine', ('mine', 'mine', 'mine', 'li_red')), ('TEL', 'pad', ('pad', 'li_green', 'li_green')), ('EME', 'remote', ('remote', 'screen_red')),
        ('HGU', 'floor_gun', ('sentry', 'li_green', 'sentry')), ('HMI', 'floor_sentry_missile', ('sentry_missile', 'li_green', 'sentry_missile')), ('HFL', 'floor_sentry_flame', ('sentry_flame', 'li_red')), ('HSH', 'floor_sentry_shock', ('sentry_shock', 'li_blue')), ('SWA', 'ball', ('swarmer', 'swarmer', 'li_blue')), ('BEA', 'beacon', ('beacon', 'li_red'))]


def draw(things, yaw, pitch, S=512):       # a plain z-buffer: [(md3, frame, skins, offset)]
    from forge2.mesh import read_md3
    from PIL import Image
    a, b = math.radians(yaw), math.radians(pitch); f = np.array((math.cos(b) * math.cos(a), math.cos(b) * math.sin(a), -math.sin(b))); r = np.array((math.sin(a), -math.cos(a), 0)); u = np.cross(r, f); L = unit(-f + .5 * u - .55 * r); P = []; T = {}
    for md, fr, skins, off in things:
        for (_, v, t, uv), sk in zip(read_md3(os.path.join(OUT, md + '.md3'), fr), skins):
            if sk not in T: T[sk] = np.asarray(Image.open(os.path.join(OUT, sk + '.png')).convert('RGB')).astype(float)
            P.append(((v + off) * TALL, t, uv, T[sk], sk.startswith(('li_', 'screen'))))
    V = np.concatenate([p[0] for p in P]); X, Y = V @ r, V @ u; c = ((X.min() + X.max()) / 2, (Y.min() + Y.max()) / 2); k = S * .94 / max(np.ptp(X), np.ptp(Y)); im = np.zeros((S, S, 4)); zb = np.full((S, S), 1e9)
    for v, t, uv, tx, lit in P:
        x, y, d = (v @ r - c[0]) * k + S / 2, S / 2 - (v @ u - c[1]) * k, v @ f; n = unit(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])); sh = np.ones(len(t)) if lit else .62 + .75 * np.abs(n @ L); h, w, _ = tx.shape
        for q, g in zip(t, sh):
            A, B, D = x[q], y[q], d[q]; x0, x1, y0, y1 = int(max(0, A.min())), int(min(S - 1, A.max() + 1)), int(max(0, B.min())), int(min(S - 1, B.max() + 1)); ar = (A[1] - A[0]) * (B[2] - B[0]) - (A[2] - A[0]) * (B[1] - B[0])
            if abs(ar) < 1e-6 or x1 < x0 or y1 < y0: continue
            yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1]; w1 = ((xx - A[0]) * (B[2] - B[0]) - (A[2] - A[0]) * (yy - B[0])) / ar; w2 = ((A[1] - A[0]) * (yy - B[0]) - (xx - A[0]) * (B[1] - B[0])) / ar; w0 = 1 - w1 - w2; z = w0 * D[0] + w1 * D[1] + w2 * D[2]; m = (np.minimum(np.minimum(w0, w1), w2) >= -.01) & (z < zb[y0:y1 + 1, x0:x1 + 1])
            if not m.any(): continue
            U = np.clip(w0 * uv[q[0], 0] + w1 * uv[q[1], 0] + w2 * uv[q[2], 0], 0, .9999); W = np.clip(w0 * uv[q[0], 1] + w1 * uv[q[1], 1] + w2 * uv[q[2], 1], 0, .9999); zb[y0:y1 + 1, x0:x1 + 1][m] = z[m]; im[y0:y1 + 1, x0:x1 + 1][m] = np.concatenate([np.clip(tx[(W * h).astype(int), (U * w).astype(int)] * g, 0, 255), np.full((*U.shape, 1), 255.)], -1)[m]
    return Image.fromarray(im.astype(np.uint8)).resize((128, 128), Image.LANCZOS)


def icons():
    d = os.path.join(HERE, '..', 'graphics', 'rsqga'); os.makedirs(d, exist_ok=True); tx = ['// GENERATED by tools/gadgets.py: the tools\' pictures, a quarter of their size where the game draws them\n']
    b = ('case', 'case') + ('sentry',) * 4; at = (0, 0, PIVOT[2] / 1.2)
    for n, md, sk in ICON:
        t = [(md, 0, sk, (0, 0, 0))] if md else [('sentry_base', 16, b, (0, 0, 0)), ('sentry_yoke', 0, ('sentry',), at), ('sentry_head', 0, ('sentry', 'li_red'), at), ('sentry_barrels', 1, ('sentry',), at)]
        yaw, pit = {'TEL': (30, 38), 'EME': (12, 6), 'DEC': (30, 38), 'MIN': (30, 28), 'SHI': (25, 12), 'SWA': (30, 20)}.get(n, (212, 16)); draw(t, yaw, pit).save(os.path.join(d, 'QGAIC%s.png' % n))
        tx.append('Graphic "QGAIC%s", 128, 128 { XScale 4 YScale 4 Patch "QGAIC%s", 0, 0 }\n' % (n, n))
    open(os.path.join(HERE, '..', 'TEXTURES.txt'), 'w').write(''.join(tx)); print('icons', len(ICON))


def main():
    a = sys.argv[1:]
    if a[0] == 'into': return into()
    if a[0] == 'icons': return icons()
    if a[0] == 'forge':
        for k in a[2:] or MAKE:
            s = Shop(); f, loose = MAKE[k]; f(s); smooth.LOOSE = loose; surf = s.finish(os.path.join(WORK, k + '_raw.png'), int(a[1]), 96, wear=.8)
            np.savez(os.path.join(WORK, k + '.npz'), names=np.array(list(surf)), **{'%s_%d' % (n, i): q for n, v in surf.items() for i, q in enumerate(v)}); print(k, sum(len(v[3]) for v in surf.values()), 'triangles', {n: len(v[3]) for n, v in surf.items()}, flush=True)


if __name__ == '__main__': main()
