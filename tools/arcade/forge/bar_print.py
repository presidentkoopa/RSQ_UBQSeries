"""TOOL ONLY. The bar's prints, years and exports, and the thirteen neon glasses (bar.py says what it is; this half needs no Blender)."""
import builtins, math, os
import numpy as np
from PIL import Image, ImageDraw
import neon as K
from airhockey import raster, look, streaks, shine, OUT, WORK, words
say = builtins.print
PINKT, TEALT = np.array((255, 58, 150)) / 255., np.array((40, 246, 224)) / 255.
load = lambda k: (lambda d: {q: [d['%s_%d' % (q, i)] for i in range(4)] for q in d['names']})(np.load(os.path.join(WORK, k + '.npz')))


def print(B, names):
    for k in names:
        raw = os.path.join(WORK, k + '_raw.png'); a = np.asarray(Image.open(raw).convert('RGB')).astype(np.float32) / 255; S = load(k); Z = np.load(os.path.join(WORK, k + '_life.npz')); keys = [str(q) for q in Z['keys']]; mt = np.kron(Z['mat'], np.ones((a.shape[0] // Z['mat'].shape[0],) * 2, int)); of = lambda *n: np.isin(mt, [keys.index(q) for q in n]); lit = lambda m, c, h=.14: a.__setitem__(m, np.clip(np.asarray(c, np.float32) * 1.05 + h, 0, 1))
        for part, sf in S.items():
            P, N, M = raster(sf, a.shape[0]); x, y, z = P[..., 0], P[..., 1], P[..., 2]; lamp = M & of('light')
            if k == 'bar':
                bx = 592 - B.CX; T = B.T; front = lamp & (x < 25) & (z < 40); lit(front & (z > 23), PINKT); lit(front & (z < 23), TEALT)
                c0, c1 = T(146), T(162); can = lamp & (x < 40) & (z > 100); lit(can & (z > c1 + .1), PINKT); lit(can & (np.abs(z - c0 + .1) < .7) & (x < 30), TEALT); inner = can & (z > c0 + .5) & (z < c1 - .5); g = .35 + .65 * np.exp(-((z - c0) / 9)); a[inner] = (TEALT * g[..., None])[inner]; lit(can & (N[..., 2] < -.8) & (z < c0 - 1.5), (1, .93, .74), 0)
                back = lamp & (x > 60); face = back & (N[..., 0] < -.8) & (x > bx + .5); yc = np.where(y < 0, -76., 76.); r = np.hypot((y - yc) / 34, (z - T(72)) / 36); a[face] = np.clip(TEALT * (.80 - .35 * r[..., None]) + np.array((.10, .14, .16)), 0, 1)[face]; lit(back & ~face, TEALT)
                # the wall between the ovals: black honeycomb, the star and the thirteen in neon
                w0, w1, h0, h1 = B.Y0 - 14, B.Y1 + 11, T(28), T(118); g = K.Glass(w1 - w0, h1 - h0, 20, comb=2.6); u = lambda yy: w1 - yy; cy = h1 - T(88); K.star(g, u(0), cy, 17); K.wheel(g, u(0), cy, 21.5, 24.5, 3); g.glow(u(-76), h1 - T(72), 40, 40, tuple(TEALT * 255), .30); g.glow(u(76), h1 - T(72), 40, 40, tuple(TEALT * 255), .30)
                for q, c in ((.03, (255, 58, 150)), (.065, (40, 246, 224))): g.neon(lambda d, A, C, n: d.line((0, C((h1 - h0) * q), g.w, C((h1 - h0) * q)), fill=255, width=n), c, .7, 2)
                for i, (t, n) in enumerate((('Green', 'SKULA1'), ('Blue', 'TROOA1'), ('Yellow', 'SKULA1'), ('Red', 'HEADA1'), ('Purple', 'SKULA1'), ('White', 'TROOA1'), ('Cyan', 'SKULA1'))): g.stand(K.art(t, n), u(0) + (-3 + i) * 10.2, h1 - T(48), 9.8, 17, rim=K.TIER[t])
                m = M & of('panel') & (N[..., 0] < -.8) & (x > 60); a[m] = look(g.done(), ((w1 - y) / (w1 - w0))[m], ((h1 - z) / (h1 - h0))[m])
                # terrazzo, brass, glass with the light behind it
                m = M & of('terrazzo'); rng = np.random.RandomState(8); C = rng.uniform(0, 1, (4600, 2)) * (24 + 80, 276) + (-14, -140); from scipy.spatial import cKDTree; d, i = cKDTree(C).query(np.c_[x[m], y[m]]); col = np.array(((.16, .18, .20), (.95, .95, .92), (.10, .55, .55), (.75, .20, .40)))[i % 4]; sp = np.clip((.30 + .25 * (i % 5) / 5 - d) / .12, 0, 1)[:, None] * (N[m][:, 2:] > .5); a[m] = a[m] * (1 - sp) + col * sp * .8
                gl = [q for q in keys if q.startswith('bt')]; m = M & of(*gl); tr = np.clip(np.abs(N[..., 1]), 0, 1); own = a.copy(); a[m] = np.clip(own[m] * (.7 + .5 * tr[m][:, None]) + own[m] * (1.6 * (1 - tr[m]) ** 2)[:, None] + TEALT * (.20 * tr[m] ** 6)[:, None], 0, 1)
                m = M & of('brass'); a[m] *= (.8 + .5 * shine((np.arctan2(N[..., 2], N[..., 0]) / math.pi)[m]))[:, None]
            elif k == 'booth': lit(lamp, PINKT)
            elif k == 'stool': m = M & of('chrome'); t = np.arctan2(N[..., 2], N[..., 1]) / math.pi; a[m] = np.clip(shine(t[m])[:, None] * np.array((.9, .95, 1.)), 0, 1)
            elif k == 'register':
                if part == 'screen': a[M] = np.array((.012, .05, .03)); yy = ((z * 5) % 1 < .5) & M; a[yy] = np.array((.016, .07, .04))
                if part == 'light': lit(lamp, (1, .60, .10), 0)
        Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(WORK, k + '_new.png'))


def age(B, names):
    import grime; T = B.T; top = T(31); Y0, Y1 = B.Y0, B.Y1
    P = dict(bar=dict(seed=41, top=top, dents=220, dead=.13, burns=14, gum=8, tide=3.4, smoke=lambda P: (np.abs(P[:, 2] - top) < .5) * (P[:, 0] < 16) * 1.0, dust=lambda P: np.where((P[:, 0] > 55) & (P[:, 2] > 40), .5, np.where(np.abs(P[:, 2] - top) < .6, .35, 1)), wiped=[((0, 0, top), (18, 74, 2))], glass=1.25,
        rings=[((-6, y, top), 5, 4) for y in range(-105, 106, 21)] + [((6, 0, top), 6, 5)], runs=[((-12.6, y, top - 2), l) for y, l in ((-104, 14), (-71, 11), (-30, 16), (-12, 9), (22, 19), (47, 12), (61, 15), (88, 17), (112, 9))], hands=[((-12, y, top), (4, 16, 3), .9) for y in (-95, -55, -15, 25, 60, 95)], claws=[((-12, 30, 24), (0, 1, -.35), 17, 4, 1.7), ((-8, -20, top), (1, .8, 0), 13, 4, 1.5), ((-20, 20, T(154)), (0, 1, -.3), 14, 4, 1.5), ((73, 2, T(52)), (0, 1, -.8), 18, 4, 1.8)],
        blood=[((-12, 52, 26), (6, 12, 14), .9), ((0, 58, top), (10, 10, 3), .7), ((74, 60, T(118)), (4, 16, 14), .6)], tape=[((-16, -9, top - 3), (4, -5.6, top + 2), (.20, .205, .215))]),
        stool=dict(seed=43, unit=.55, dents=40, fine=600, deep=34, tide=4, dead=0, burns=2, gum=5, rust=1.0, hands=[((0, 0, T(21) + 1), (9, 9, 2), .5), ((-12, 0, T(21) + 18), (4, 9, 6), .8)], claws=[((-9.5, 1, T(21) + 15), (0, 1, -.6), 9, 4, 1.0)], tape=[((-9, 2.2, T(21) - 3), (9, 4.4, T(21) + 2.5), (.035, .036, .040))]),
        booth=dict(seed=47, dents=50, dead=.25, burns=7, gum=7, smoke=lambda P: (np.abs(P[:, 2] - T(19)) < 3) * 1.0, runs=[((4, 9, T(19) - 1), 12), ((-13, 9, T(19) - 1), 8)], hands=[((-10, 2, T(19)), (9, 8, 3), .6), ((11, 2, T(19)), (9, 8, 3), .6)], claws=[((9, -2, T(34)), (1, 0, -.8), 16, 4, 1.7)], blood=[((-14, 3, T(20)), (9, 9, 9), .8)], tape=[((-3, -7, T(27)), (6.5, 9, T(27) + 2.6), (.20, .205, .215))]),
        register=dict(seed=53, unit=.42, dents=30, fine=500, deep=26, tide=1.5, dead=0, burns=2, gum=2, hands=[((-7.5, 0, 7.4), (3, 8, 2), 1.0), ((-9, 0, 1.4), (2, 7, 2), .8)], runs=[((7.6, 3, 17), 9)], claws=[((1, -8.4, 15), (1, 0, -.6), 9, 3, 1.0)], blood=[((-6, 7, 9), (5, 5, 6), .7)]))
    for k in names: grime.age(os.path.join(WORK, k + '_new.png'), os.path.join(WORK, k + '_life.npz'), os.path.join(WORK, k + '.png'), {**dict(rings=[], runs=[]), **P[k]})


def into(B, names):
    from forge2.mesh import write_md3_tris
    fl = lambda v: v / (1, 1, 1.2); nr = lambda n: (lambda m: m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9))(n * (1, 1, 1.2))
    for k in names:
        S = load(k); fr = [-0.0, 3.2, 6.6, 9.0] if k == 'register' else [0]; surf = [(q, np.array([fl(v[0]) - ((f, 0, 0) if q == 'drawer' else 0) for f in fr]), np.array([nr(v[1])] * len(fr)), v[2], v[3]) for q, v in S.items()]
        write_md3_tris(os.path.join(OUT, k + '.md3'), surf, k + '.png'); im = Image.open(os.path.join(WORK, k + '.png')); im.save(os.path.join(OUT, k + '.png'))
        say(k, list(S), sum(len(v[3]) for v in S.values()))


# ---------------------------------------------------------------------------------------- the thirteen glasses, all outline: a tube of light where a drawing has a line
def glasses(B, names):
    from forge2.mesh import write_md3_tris
    Pi = math.pi; ex = []
    # each: its outline (radius, height), rings at which heights, the drink's foot and top, what stands in it. In map units across, true height
    G = [('Common', [(1.5, 0), (1.55, 5.6)], (.3, 4.2), ''), ('Green', [(1.7, 0), (.35, .3), (.3, 3.4), (.9, 4.2), (1.9, 6.4), (1.75, 8.4)], (4.0, 7.2), 'lime'), ('Blue', [(1.3, 0), (1.5, 9.0)], (.5, 7.4), 'ice straw'), ('Purple', [(1.8, 0), (.3, .3), (.28, 3.6), (1.6, 4.6), (2.3, 6.4), (1.9, 8.6)], (4.2, 7.0), 'cherry'), ('Cyan', [(1.7, 0), (.3, .3), (.28, 4.8), (2.7, 8.4)], (5.2, 7.7), 'olive'),
         ('Brown', [(1.9, 0), (1.95, 6.4)], (.4, 5.2), 'handle foam'), ('Yellow', [(1.7, 0), (.4, .3), (.35, 2.2), (1.2, 3.2), (.9, 5.6), (1.9, 9.6)], (3.0, 8.4), 'lime umbrella'), ('FireBlu', [(1.6, 0), (.3, .3), (.28, 3.6), (1.1, 4.6), (1.25, 9.4)], (4.3, 8.4), 'twist'), ('Gray', [(1.9, 0), (1.9, .5), (1.75, .6), (2.0, 4.2)], (.9, 2.6), 'rock'), ('Red', [(1.8, 0), (.35, .3), (.3, 2.8), (2.2, 4.2), (2.4, 5.8), (1.5, 8.2)], (3.4, 5.6), 'skull'),
         ('Abyss', [(1.7, 0), (.3, .3), (.28, 3.0), (1.0, 3.6), (1.1, 5.0), (2.6, 6.6), (2.8, 7.6)], (3.7, 7.1), 'straw'), ('Black', [(1.4, 0), (.5, .4), (.5, 1.2), (1.5, 1.8), (1.5, 6.8), (1.7, 7.6)], (1.9, 6.4), 'smoke'), ('White', [(2.1, 0), (.5, .4), (.4, 3.0), (.7, 3.4), (.4, 3.8), (2.4, 5.4), (2.6, 9.0), (2.2, 10.0)], (4.6, 8.6), 'star halo')]
    for gi, (tier, prof, (d0, d1), extra) in enumerate(G):
        V, U, F = [], [], []; LINE, DRINK, HOT = (.10, .5), (.62, .5), (.35, .5)
        def tb(path, r=.10, uv=LINE, n=6, closed=False):
            p = np.array(path, float); q = np.vstack([p[-1:], p, p[:1]]) if closed else np.vstack([p[:1] * 2 - p[1:2], p, p[-1:] * 2 - p[-2:-1]]); t = q[2:] - q[:-2]; t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9); b = len(V)
            for c, d in zip(p, t):
                a = np.array((0, 0, 1.)) if abs(d[2]) < .85 else np.array((1., 0, 0)); u = np.cross(a, d); u /= np.linalg.norm(u); w = np.cross(d, u)
                for k in range(n): V.append(tuple(c + r * (u * math.cos(2 * Pi * k / n) + w * math.sin(2 * Pi * k / n)))); U.append((uv[0], .02 + .96 * k / n))
            m = len(p)
            for i in range(m if closed else m - 1):
                for k in range(n): A, C, D, E = b + i * n + k, b + i * n + (k + 1) % n, b + (i + 1) % m * n + (k + 1) % n, b + (i + 1) % m * n + k; F.extend([(A, C, D), (A, D, E)])
        ring = lambda r, z, w=.10, uv=LINE, c=(0, 0), n=26: tb([(c[0] + r * math.cos(2 * Pi * i / n), c[1] + r * math.sin(2 * Pi * i / n), z) for i in range(n)], w, uv, closed=True)
        rad = lambda z: float(np.interp(z, [h for _, h in prof], [r for r, _ in prof])); hs = [h for _, h in prof]
        fine = [(r, h) for (r0, h0), (r1, h1) in zip(prof, prof[1:]) for r, h in [(r0 + (r1 - r0) * t, h0 + (h1 - h0) * t) for t in (0, .5)]] + [prof[-1]]
        for i in range(4): a = Pi * i / 2 + .4; tb([(r * math.cos(a), r * math.sin(a), h) for r, h in fine], .075)
        ring(prof[0][0], .08, .12); ring(prof[-1][0], prof[-1][1], .13, HOT)
        for r, h in prof[2:-1]:
            if r > .8: ring(r, h, .07)
        solid = len(V); start = len(V)
        # the drink: a filled shape with a bright line at its top; in the empty glass it is gone (all of it drawn into its foot)
        lv = np.linspace(d0, d1, 6); n = 20; b = len(V)
        for z in lv:
            for k in range(n): V.append((rad(z) * .90 * math.cos(2 * Pi * k / n), rad(z) * .90 * math.sin(2 * Pi * k / n), z)); U.append((DRINK[0] + .30 * (z - d0) / (d1 - d0), .1 + .8 * k / n))
        for i in range(5):
            for k in range(n): A, C, D, E = b + i * n + k, b + i * n + (k + 1) % n, b + (i + 1) * n + (k + 1) % n, b + (i + 1) * n + k; F.extend([(A, C, D), (A, D, E)])
        c = len(V); V.append((0, 0, d1)); U.append((.94, .5)); [F.append((b + 5 * n + k, b + 5 * n + (k + 1) % n, c)) for k in range(n)]; ring(rad(d1) * .92, d1, .08, HOT); end = len(V); R, Zt = prof[-1]
        if 'straw' in extra: tb([(-R * .5, .2, d0 + .5), (R * .72, -.2, Zt + 1.6), (R * .72 + 1.3, -.35, Zt + 2.2)], .13, HOT)
        if 'umbrella' in extra: tb([(0, .5, d1 - 1), (-.9, 1.6, Zt + 2.2)], .06, HOT); [tb([(-.9, 1.6, Zt + 2.2), (-.9 + 1.7 * math.cos(q), 1.6 + 1.7 * math.sin(q), Zt + 1.3)], .06) for q in np.arange(8) * Pi / 4]; ring(1.7, Zt + 1.3, .07, LINE, (-.9, 1.6), 16)
        if 'lime' in extra: [tb([(R + rr * math.cos(q) * .15, rr * math.sin(q), Zt + .5 + rr * math.cos(q)) for q in np.linspace(0, 2 * Pi, 17)[:-1]], .09, HOT, closed=True) for rr in (1.35, 1.05)]; [tb([(R, 0, Zt + .5), (R + .15 * math.cos(q), 1.05 * math.sin(q), Zt + .5 + 1.05 * math.cos(q))], .05) for q in np.arange(8) * Pi / 4]
        if 'olive' in extra or 'cherry' in extra: tb([(-R * .7, 0, d0 + .8), (R * 1.0, .3, Zt + .9)], .06, HOT); [ring(.38, z, .09, HOT, (x, .05), 10) for x, z in ((-R * .2, d1 - .5), (R * .15, d1 + .1))]
        if 'ice' in extra or 'rock' in extra:
            for x, y, z, w in (((-.35, .2, 2.6, .55), (.4, -.2, 4.6, .5), (-.2, -.3, 6.2, .5)) if 'ice' in extra else ((0, 0, 1.9, .95),)):
                q = [(x + w * math.cos(t), y + w * math.sin(t)) for t in np.arange(4) * Pi / 2 + x * 3]; tb([(*c_, z - w * .7) for c_ in q], .05, HOT, closed=True); tb([(*c_, z + w * .7) for c_ in q], .05, HOT, closed=True); [tb([(*c_, z - w * .7), (*c_, z + w * .7)], .05, HOT) for c_ in q]
        if 'handle' in extra: tb([(0, R + (1.5 * math.sin(q)), Zt * .5 + 2.0 * math.cos(q)) for q in np.linspace(0, Pi, 11)], .16)
        if 'foam' in extra: [ring(r, Zt + h, .12, HOT) for r, h in ((R * .8, .25), (R * .45, .5))]
        if 'twist' in extra: tb([(.7 * math.cos(q), .7 * math.sin(q), d0 + .4 + q * .32) for q in np.linspace(0, 4 * Pi, 41)], .07, HOT)
        if 'skull' in extra: z = 4.9; tb([(-R * .1 + 0, .95 * math.sin(q), z + 1.0 * math.cos(q) + (.0 if math.cos(q) > -.4 else -.2)) for q in np.linspace(0, 2 * Pi, 19)[:-1]], .07, HOT, closed=True); [tb([(0, y + .24 * math.sin(q), z + .1 + .27 * math.cos(q)) for q in np.linspace(0, 2 * Pi, 9)[:-1]], .05, HOT, closed=True) for y in (-.38, .38)]; [tb([(0, y, z - 1.1), (0, y, z - .7)], .05, HOT) for y in (-.3, 0, .3)]
        if 'smoke' in extra: [tb([(x + .35 * math.sin(t * 2.4 + x * 5), .3 * math.cos(t * 2 + x), Zt + t) for t in np.linspace(0, 3.2, 14)], .07, HOT) for x in (-.6, .1, .7)]
        if 'star' in extra: z = 6.8; P_ = [(0, 1.5 * math.sin(4 * Pi * i / 5), z + 1.5 * math.cos(4 * Pi * i / 5)) for i in range(5)]; tb(P_, .08, HOT, closed=True)
        if 'halo' in extra: ring(1.9, Zt + 1.3, .12, HOT)
        V = np.array(V, float); E = V.copy(); E[start:end] = (0, 0, d0); tri = np.array(F); nn = np.zeros_like(V); np.add.at(nn, tri.ravel(), np.repeat(np.cross(V[tri[:, 1]] - V[tri[:, 0]], V[tri[:, 2]] - V[tri[:, 0]]), 3, 0)); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); fl = (1, 1, 1.2)
        # his hand is bigger than a real glass: they stand a little over size, as his guns do
        k = 1.05; write_md3_tris(os.path.join(OUT, 'glass%d.md3' % gi), [('glass', np.array([V * k / fl, E * k / fl]), np.array([nn, nn]), np.array(U, float), tri)], 'glass%d.png' % gi)
        c = np.array(K.TIER[tier], float); c2 = np.array(K.TIER['Blue'], float) if tier == 'FireBlu' else c; t = np.zeros((64, 128, 3)); xx = np.linspace(0, 1, 128)[None, :, None]; yy = np.linspace(0, 1, 64)[:, None, None]
        t[:, :26] = c * .95; t[:, 26:64] = c * .35 + 255 * .65; dr = np.clip((xx - .62) / .30, 0, 1); t[:, 64:] = (((c2 * (1 - dr) + c * dr) * (.16 + .30 * dr)) * np.ones_like(yy))[:, 64:]; t[:, 118:] = c * .55 + 40; Image.fromarray(np.clip(t, 0, 255).astype(np.uint8)).save(os.path.join(OUT, 'glass%d.png' % gi)); ex.append(len(tri))
    say('glasses', ex)
