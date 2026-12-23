"""TOOL ONLY. The lounge's colours, years and exports (lounge.py says what it is; this half needs no Blender), the lava lamp's wax and glass, the table game's
monsters."""
import builtins, colorsys, math, os
import numpy as np
from PIL import Image
import neon as K
from airhockey import raster, look, OUT, WORK, shine
from bar_print import load
say = builtins.print; col = lambda r, g, b: np.array((r, g, b)) / 255.
PINK, TEAL, VIO, GRN, AMB, RED = col(255, 58, 150), col(40, 246, 224), col(170, 80, 255), col(60, 255, 110), col(255, 160, 40), col(255, 52, 26); sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
LAD = lambda t: K.ladder(512)[(np.clip(t % 1, 0, .999) * 512).astype(int)] / 255.


def print(M_, names):
    for k in names:
        a = np.asarray(Image.open(os.path.join(WORK, k + '_raw.png')).convert('RGB')).astype(np.float32) / 255; S = load(k); Z = np.load(os.path.join(WORK, k + '_life.npz')); keys = [str(q) for q in Z['keys']]; mt = np.kron(Z['mat'], np.ones((a.shape[0] // Z['mat'].shape[0],) * 2, int)); of = lambda *n: np.isin(mt, [keys.index(q) for q in n if q in keys])
        for part, sf in S.items():
            P, N, M = raster(sf, a.shape[0]); x, y, z = P[..., 0], P[..., 1], P[..., 2]; lamp = M & of('light'); an = np.arctan2(y, x) / (2 * math.pi)
            def lit(m, c, h=.14): c = np.asarray(c, np.float32); a[m] = np.clip((c[m] if c.ndim == 3 else c) * 1.05 + h, 0, 1)
            if k == 'couch': lit(lamp, PINK); lit(lamp & (z < 5), TEAL)
            elif k == 'chair': lit(lamp, PINK)
            elif k == 'arcade': lit(lamp & (z > 20), VIO); lit(lamp & (z < 8), TEAL); lit(lamp & (np.abs(x) < 3.5) & (z > 14) & (z < 19), RED)
            elif k in ('well', 'side'): lit(lamp, LAD(an), .10)
            elif k == 'monstera': lit(lamp, GRN * .5 + TEAL * .5 * 1.0, .05); h = sm(20, 74, z)[..., None]; lit(lamp & (z > 21), (GRN * (1 - h) + TEAL * h), .06); lit(lamp & (z < 21), GRN)
            elif k == 'snake': h = sm(12, 48, z)[..., None]; lit(lamp, TEAL * (1 - h) + VIO * h, .10); lit(lamp & (z < 14.4), PINK)
            elif k == 'cactus': lit(lamp, GRN, .10); lit(lamp & (N[..., 2] > -2) & ((z > 60) & (np.hypot(x, y) < 2) | (np.abs(np.abs(x) - 10.6) < 1.5) & (z > 46)), AMB)
            elif k == 'lava': lit(lamp, PINK); lit(lamp & (z < 4), VIO)
            elif k == 'arc': lit(lamp & (z < 4), VIO); c = lamp & (z > 40); w = sm(-6.6, 6.6, z - np.median(z[c]) if c.any() else z)[..., None]; lit(c, col(255, 176, 96) * (1 - w) + col(255, 110, 140) * w, .16)
            if k == 'jukebox':
                t = z / 58; r1 = np.hypot(x, np.maximum(z - 41, 0)); outer = lamp & (r1 > 13.4) & (y > 6); inner = lamp & (r1 <= 13.4) & (r1 > 10.2) & (y > 6); lit(outer, LAD(t * .98), .12); lit(inner, PINK * (1 - t[..., None]) + AMB * t[..., None], .12)
                b_ = np.random.RandomState(6).uniform(0, 1, (260, 2)) * (58, 6.28); from scipy.spatial import cKDTree; tb = lamp & (r1 > 10.2) & (y > 6); an_ = np.arctan2(N[..., 0], N[..., 1]); d_, _ = cKDTree(b_ * (1, 1.1)).query(np.c_[z[tb], (an_[tb] + 3.14) * 1.1]); a[tb] = np.clip(a[tb] + (np.clip((.42 - d_) / .12, 0, 1) * .55)[:, None], 0, 1)
                w_ = lamp & (r1 <= 10.2) & (z > 30); lit(w_, col(255, 190, 90) * (1.05 - .35 * np.clip(np.hypot(x, z - 42) / 12, 0, 1))[..., None], .0); g_ = lamp & (z < 26) & (np.abs(x) < 10.2); lit(g_, RED * (1.0 - .55 * np.clip(np.hypot(x, z - 15) / 11, 0, 1))[..., None] + VIO * .12, .0)
            if k == 'pool':
                b = M_.T(22.1); lit(lamp, VIO); lit(lamp & (z < 12), TEAL); s_ = lamp & (z > b + .8) & (N[..., 2] > .5); lit(s_, LAD((x + 38) / 76), .12); lit(lamp & (x > 38) & (z > 20) & (z < 22) & (np.abs(y) < 4), RED)
                g = K.Glass(80, 46, 24, ground=(38, 14, 74), comb=0); amp = .55; dim = lambda c: tuple(np.array(c) * 255 * amp + np.array((38, 14, 74)) * .45); K.star(g, 40, 23, 9.2, dim(RED)); K.wheel(g, 40, 23, 11.2, 12.2, 3); g.neon(lambda d, X, Y, q: d.line((X(40 - 16.6), 0, X(40 - 16.6), g.h), fill=255, width=q), dim(TEAL), .22, .5, .2); g.neon(lambda d, X, Y, q: [d.ellipse((X(v - .5), Y(22.5), X(v + .5), Y(23.5)), fill=255) for v in (40 - 16.6, 40 + 16.6)], dim(TEAL), .3, .5, .2)
                m = M & of('felt') & (N[..., 2] > .8) & (z < b + .1); q = look(g.done(), (x[m] + 40) / 80, (23 - y[m]) / 46); a[m] = q * (.55 + .45 * np.clip(a[m].mean(1, keepdims=True) / max(a[m].mean(), 1e-3), .3, 1.6)); m2 = M & of('felt') & ~m if m.any() else m; a[m2] = np.clip(a[m2] * 1.1 + np.array((.05, .015, .10)), 0, 1)
                side = M & of('panel') & (np.abs(N[..., 2]) < .6); p_ = K.parade(74, 15.5, 26, .80); far = side & (N[..., 1] > .5); a[far] = look(p_, ((37 - x) / 74)[far], ((25.6 - z) / 15.5)[far])
                g = K.Glass(74, 15.5, 26, comb=1.5, combcol=(26, 19, 52)); K.star(g, 56, 7.7, 5.2); K.wheel(g, 56, 7.7, 6.2, 7.0, 3); lad = np.broadcast_to(K.ladder(g.w)[None], (g.h, g.w, 3)); g.neon(lambda d, X, Y, q: d.line((0, Y(1.6), g.w, Y(1.6)), fill=255, width=q), lad, .3, .9); g.neon(lambda d, X, Y, q: d.line((0, Y(14.2), g.w, Y(14.2)), fill=255, width=q), lad, .3, .9); near = side & (N[..., 1] < -.5); a[near] = look(g.done(), ((x + 37) / 74)[near], ((25.6 - z) / 15.5)[near])
                g = K.Glass(42, 15.5, 26, comb=1.5, combcol=(26, 19, 52)); K.star(g, 21, 7.7, 5.2, tuple(TEAL * 255)); K.wheel(g, 21, 7.7, 6.2, 7.0, 3); en = side & (np.abs(N[..., 0]) > .5); a[en] = look(g.done(), ((y + 21) / 42)[en], ((25.6 - z) / 15.5)[en])
            if k == 'poolkit':
                if part == 'lamp':
                    lit(lamp, (1., .86, .55), .05); z0 = M_.T(66); g = K.Glass(54, 14, 30, ground=(20, 8, 40), comb=0); lad = np.broadcast_to(K.ladder(g.w)[None] * .8, (g.h, g.w, 3)); g.a = g.a * .3 + lad * .62; [g.neon(lambda d, X, Y, q: d.line((X(v), 0, X(v), g.h), fill=255, width=q), (16, 10, 8), .5, .01, 0) for v in np.arange(0, 55, 4.15)]; [g.stand(K.art(t, 'SKULA1'), v, 12.4, 7, 9.5) for t, v in (('Red', 10.4), ('Green', 18.7), ('Yellow', 27), ('Purple', 35.3), ('Cyan', 43.6))]
                    m = M & of('panel') & (np.abs(N[..., 1]) > .3) & (N[..., 2] > -.3); a[m] = look(g.done(), ((x * -np.sign(N[..., 1]) + 27) / 54)[m], ((z0 + 12 - z) / 14)[m]) * 1.05; m = M & of('panel') & (np.abs(N[..., 0]) > .3) & ~m; a[m] = np.clip(LAD(np.where(x > 0, .95, .05))[m] * .8, 0, 1)
                elif part == 'cue': lit(lamp, TEAL)
                else: lit(lamp, VIO); lit(lamp & (np.abs(y - 117.5) < .8), PINK)
            if k in ('monstera', 'snake', 'cactus'):          # leaves: dark, a colder edge up high, blotched
                m = M & of('leaf'); q = np.random.RandomState(3).rand(64, 64); q = np.asarray(Image.fromarray((q * 255).astype(np.uint8)).resize(a.shape[1::-1], Image.BICUBIC), np.float32) / 255; top = {'monstera': (.10, .02, .20), 'snake': (.02, .16, .20), 'cactus': (.0, .10, .08)}[k]; a[m] = np.clip(a[m] * (.75 + .6 * q[m][:, None]) + (np.array(top) * sm(20, 70, z)[..., None])[m] * .8, 0, 1)
            m = M & of('chrome', 'cone', 'brass'); a[m] *= (.7 + .7 * shine((np.arctan2(N[..., 2], N[..., 0] + N[..., 1] * .3) / math.pi)[m]))[:, None]
            if k == 'monstera':                              # the barrel's own stripe and its mark
                m = M & of('hazard') & (z > 7) & (z < 14.2) & (np.hypot(x, y) > 9); s = ((an * 24 + z * .09) % 1 < .5); a[m & s] = a[m & s] * .25 + np.array((.80, .52, .03)) * .7; a[m & ~s] *= .35
            if k == 'chair' or k == 'couch': pass
        Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(WORK, k + '_new.png'))


def age(M_, names):
    import grime; T = M_.T; P = dict(
        couch=dict(seed=61, dents=60, fine=700, dead=.18, burns=9, gum=6, tide=3.0, smoke=lambda P: (np.abs(P[:, 2] - T(15)) < 4) * 1., hands=[((-18, 4, T(15)), (10, 9, 3), .8), ((14, 4, T(15)), (10, 9, 3), .6), ((-32, 4, T(15) + 10), (5, 9, 3), .9), ((32, 4, T(15) + 10), (5, 9, 3), .8)], runs=[((6, 12.4, T(15)), 13), ((-24, 12.4, T(15)), 10)], claws=[((12, -4, T(15) + 14), (1, 0, -.7), 16, 4, 1.7), ((-33, 11, T(15) + 2), (.2, 0, -1), 12, 4, 1.3)], blood=[((25, 5, T(15)), (9, 9, 6), .8), ((-8, 12, 10), (7, 5, 8), .6)], tape=[((-12, 2, T(15) - 3), (-4.6, 13, T(15) + 2), (.20, .205, .215)), ((0, -9, T(15) + 8), (2.6, 2, T(15) + 19), (.20, .205, .215))]),
        chair=dict(seed=67, unit=.8, dents=30, dead=.14, burns=5, gum=3, tide=3, hands=[((0, 3, T(15) + 1), (9, 8, 3), .8), ((12, 5, T(15) + 8), (4, 6, 3), .9), ((-12, 5, T(15) + 8), (4, 6, 3), .9)], runs=[((3, 12, T(15)), 12)], claws=[((4, -10, T(15) + 11), (1, 0, -.8), 12, 4, 1.3)], blood=[((-5, 6, T(15) + 1), (6, 7, 4), .7)], tape=[((3, -2, T(15)), (5.4, 13, T(15) + 3), (.035, .036, .04))]),
        arcade=dict(seed=71, unit=.7, dents=50, dead=.12, burns=12, gum=6, tide=2.6, glass=1.0, top=T(24), smoke=lambda P: (np.abs(P[:, 2] - T(24)) < .5) * (np.abs(P[:, 1]) > 9.8) * 1., dust=lambda P: np.where((np.abs(P[:, 0]) < 11) & (np.abs(P[:, 1]) < 8.4) & (P[:, 2] > 28), 0, .7), hands=[((-19, 0, T(24) - 6), (4, 7, 2), 1.0), ((19, 0, T(24) - 6), (4, 7, 2), 1.0)], rings=[((0, 11, T(24)), 5, 3)], claws=[((-6, 10, 14), (1, 0, -.6), 11, 4, 1.1)], runs=[((8, 12.2, T(24) - 3), 14)], blood=[((-12, -10, T(24)), (6, 5, 4), .7)]),
        well=dict(seed=73, unit=.7, dents=24, dead=.10, burns=6, gum=3, tide=2.4, runs=[((0, 15.6, T(14) - 1), 6)], hands=[((0, 14, T(14)), (8, 4, 2), .7)], claws=[((0, -15, T(14) - 2), (1, 0, -.2), 9, 4, .9)]),
        side=dict(seed=79, unit=.6, dents=16, dead=.10, burns=5, gum=2, tide=2, rings=[((2, -2, T(25)), 4, 4)]), monstera=dict(seed=83, unit=.8, dents=30, dead=.0, burns=0, gum=2, tide=4, rust=1.2, runs=[((8, 6, T(17)), 14), ((-9, 4, T(17)), 10), ((2, -10, T(17)), 12)], dust=lambda P: np.where(P[:, 2] > 23, .35, 1)),
        snake=dict(seed=89, unit=.6, dents=14, dead=0, burns=0, gum=1, tide=2, dust=lambda P: np.where(P[:, 2] > 17, .3, 1)), cactus=dict(seed=97, unit=.7, dents=16, dead=.10, burns=0, gum=2, tide=2.5, rust=1.0, dust=lambda P: np.where(P[:, 2] > 17, .2, 1)),
        pool=dict(seed=107, unit=.8, dents=90, dead=.12, burns=10, gum=6, tide=2.8, top=T(23.4), smoke=lambda P: (P[:, 2] > T(23.2)) * 1., dust=lambda P: np.where(P[:, 2] > 26, .35, 1), rings=[((-37, 0, T(23.4)), 2, 2), ((10, -21, T(23.4)), 3, 2)], runs=[((-10, 23, 25), 12), ((20, 23, 25), 9), ((30, -23, 25), 13)], hands=[((-20, -21, T(23.4)), (12, 3, 2), .8), ((24, 21, T(23.4)), (10, 3, 2), .8), ((-38, 4, T(23.4)), (3, 9, 2), .8)], claws=[((8, 6, T(22.1)), (1, -.5, 0), 11, 4, .8), ((-18, 23, 18), (1, 0, -.5), 14, 4, 1.4)], blood=[((17, -7, T(22.1)), (6, 5, 2), .7), ((-34, 22, 20), (6, 5, 8), .7)], tape=[]),
        jukebox=dict(seed=113, unit=.7, dents=40, dead=.12, burns=4, gum=5, tide=3, top=60, hands=[((0, 10, 28), (9, 3, 3), .9), ((16, 4, 34), (3, 6, 8), .8)], runs=[((9, 7.5, 27), 13), ((-16, 6, 44), 12)], claws=[((17, -2, 30), (0, 1, -.6), 13, 4, 1.4)], blood=[((-7, 8, 12), (6, 5, 6), .7)], tape=[]),
        poolkit=dict(seed=109, unit=.6, dents=30, dead=.0, burns=0, gum=0, tide=0.01, rust=.8), lava=dict(seed=101, unit=.7, dents=26, dead=.12, burns=0, gum=3, tide=2.6, rust=1.0, hands=[((0, 9, 8), (6, 5, 5), .6)], runs=[((4, 6.5, 20), 12)]), arc=dict(seed=103, unit=.7, dents=20, dead=.05, burns=0, gum=2, tide=3, rust=1.0))
    for k in names: grime.age(os.path.join(WORK, k + '_new.png'), os.path.join(WORK, k + '_life.npz'), os.path.join(WORK, k + '.png'), {**dict(rings=[], runs=[]), **P[k]})


FLAT = {('well', 'top'): lambda P: np.c_[P[:, 0] / 27.2 + .5, .5 - P[:, 1] / 27.2], ('arcade', 'screen'): lambda P: np.c_[(8.4 - P[:, 1]) / 16.8, (11 - P[:, 0]) / 22]}      # surfaces that are a shader's: a picture laid flat


def into(M_, names):
    from forge2.mesh import write_md3_tris
    fl = lambda v: v / (1, 1, 1.2); nr = lambda n: (lambda m: m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9))(n * (1, 1, 1.2))
    for k in names:
        if k == 'poolkit': kit(M_, write_md3_tris); continue
        S = load(k); surf = [(q, np.array([fl(v[0])]), np.array([nr(v[1])]), FLAT[k, q](v[0]) if (k, q) in FLAT else v[2], v[3]) for q, v in S.items()]; write_md3_tris(os.path.join(OUT, k + '.md3'), surf, k + '.png'); Image.open(os.path.join(WORK, k + '.png')).save(os.path.join(OUT, k + '.png')); say(k, list(S), sum(len(v[3]) for v in S.values()))


def wax(M_, names):
    """the lamp's wax: eight blobs of one light, rising, squashed at the foot and the top; 26 frames, end to end. And its glass."""
    from forge2.mesh import write_md3_tris
    z0, z1 = 22.0, M_.T(58) - 9.5; Rz = lambda z: np.interp(z, (20, 26, z1 + 1), (6.9, 6.8, 3.9)); F = 26; n, m = 18, 11; B = [(-.4, .3, 3.5, 1, .0), (.5, -.4, 2.7, 1, .27), (-.2, -.6, 2.2, 2, .55), (.6, .5, 1.7, 2, .12), (.0, .1, 2.9, 1, .60), (-.7, -.2, 1.5, 3, .33), (.3, .7, 1.3, 2, .80), (.2, -.1, 2.1, 1, .85)]
    V, Nn, U, T_ = [[] for _ in range(F)], [[] for _ in range(F)], [], []
    th, ph = np.meshgrid(np.linspace(0, math.pi, m), np.arange(n + 1) * 2 * math.pi / n, indexing='ij'); d = np.stack((np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)), -1).reshape(-1, 3)
    for bi, (bx, by, r, sp, p0) in enumerate(B):
        b = len(U)
        for f in range(F):
            u = f / F * sp + p0; h = .5 - .5 * math.cos(2 * math.pi * u); v = math.sin(2 * math.pi * u); h = h * h * (3 - 2 * h); z = z0 + 1 + r * .7 + h * (z1 - z0 - 2 - 1.5 * r); st = 1 + .30 * abs(v); rr = min(r, Rz(z) * .86); sx = rr / math.sqrt(st); off = max(Rz(z) - sx * 1.12, 0); c = np.array((bx * off + .35 * math.sin(2 * math.pi * (f / F * sp + p0 * 3)), by * off, z)); w = 1 + .10 * np.sin(d[:, 2] * 4 + 2 * math.pi * (f / F + p0))
            V[f].append(c + d * (sx, sx, rr * st) * w[:, None]); Nn[f].append(d)
        U += [(ph_ / (2 * math.pi), (i // (n + 1)) / (m - 1)) for i, ph_ in enumerate(ph.ravel())]
        for i in range(m - 1):
            for j in range(n): q = b + i * (n + 1) + j; T_ += [(q, q + n + 1, q + 1), (q + 1, q + n + 1, q + n + 2)]
    b = len(U); prof = [(0, z0 - 1.2), (6.2, z0 - 1.0), (5.6, z0 + 1.4), (2.6, z0 + 2.6), (0, z0 + 3.0)]                     # the pool it rises from
    for f in range(F): V[f].append(np.array([(r * math.cos(a), r * math.sin(a), z + (.5 * math.sin(2 * math.pi * f / F + a) if 0 < i < 4 else 0)) for i, (r, z) in enumerate(prof) for a in np.arange(n + 1) * 2 * math.pi / n])); Nn[f].append(np.array([(0, 0, 1.)] * len(V[f][-1])))
    U += [(j / n, 1 - i * .06) for i in range(len(prof)) for j in range(n + 1)]
    for i in range(len(prof) - 1):
        for j in range(n): q = b + i * (n + 1) + j; T_ += [(q, q + 1, q + n + 1), (q + 1, q + n + 2, q + n + 1)]
    fl = np.array((1, 1, 1.2)); write_md3_tris(os.path.join(OUT, 'lavawax.md3'), [('wax', np.array([np.vstack(v) / fl for v in V]), np.array([np.vstack(v) for v in Nn]), np.array(U, float), np.array(T_))], 'lavawax.png')
    y = np.linspace(0, 1, 64)[:, None, None]; Image.fromarray((np.clip((col(255, 90, 40) * (1 - y) + col(255, 40, 130) * y) * (.80 + .35 * y) + .10 * y, 0, 1) * 255 * np.ones((1, 16, 1))).astype(np.uint8)).save(os.path.join(OUT, 'lavawax.png'))
    # the glass: the colour of the oil, brightest at its rims
    zz = np.linspace(20.4, z1 + 1.4, 9); V, U, T_ = [], [], []
    for k_, z in enumerate(zz): [(V.append((Rz(z) * 1.02 * math.cos(a), Rz(z) * 1.02 * math.sin(a), z)), U.append((j / 32, 1 - k_ / 8))) for j, a in enumerate(np.arange(33) * math.pi / 16)]
    for i in range(8):
        for j in range(32): q = i * 33 + j; T_ += [(q, q + 1, q + 34), (q, q + 34, q + 33)]
    V = np.array(V); Nn = V * (1, 1, 0); Nn /= np.linalg.norm(Nn, axis=1, keepdims=True); write_md3_tris(os.path.join(OUT, 'lavaglass.md3'), [('glass', np.array([V / fl]), np.array([Nn]), np.array(U, float), np.array(T_))], 'lavaglass.png')
    x = np.linspace(0, 1, 128)[None, :, None]; c = (col(110, 30, 190) * (1 - y) + col(255, 60, 90) * y) * (.16 + .16 * y ** 2); c = c + np.exp(-((x - .22) / .012) ** 2) * .16 + np.exp(-((x - .70) / .02) ** 2) * .08; Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'lavaglass.png'))
    # the table game: thirteen monsters, two steps each; and the glass's dirt, the well's
    A = Image.new('RGBA', (13 * 32, 64))
    for i, ((t, c), nme) in enumerate(zip(K.TIERS, K.PARADE)):
        for f, L in enumerate('AB'):
            try: im = K.art(t, nme[:4] + L + '1')
            except Exception: im = K.art(t, nme)
            s = min(30 / im.width, 31 / im.height); im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.NEAREST); A.paste(im, (i * 32 + 16 - im.width // 2, f * 32 + 32 - im.height))
    A.save(os.path.join(OUT, 'arcade_game.png')); r = np.random.RandomState(9); big = lambda n, s, h=440, w=336: np.asarray(Image.fromarray((r.rand(n * h // w + 1, n) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255
    d = .16 * sm(.45, .8, big(9, 1)) + .10 * big(60, 1); Image.fromarray((np.clip(np.stack((d * 1.0, d * .92, d * .85), -1), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'arcade_screen.png'))
    d = .20 * sm(.5, .85, big(8, 1, 336)) + .10 * big(50, 1, 336); yy, xx = np.mgrid[0:336, 0:336] / 336. * 27.2 - 13.6
    for cx, cy, R0 in ((-4, 3, 1.5), (3, 6, 1.45), (5, -5, 1.6), (-6, -6, 1.5)): d += .35 * np.exp(-((np.hypot(xx - cx, yy - cy) - R0) / .13) ** 2) * (.4 + .6 * (big(12, 1, 336) > .4))
    Image.fromarray((np.clip(np.stack((d, d * .92, d * .85), -1), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'well_top.png'))


def kit(M_, write):
    """the lamp, the cue and the rack go out one by one; the second cue is the first in red; and the sixteen balls: the tiers' colours, solid and striped"""
    from PIL import ImageDraw, ImageFont
    S = load('poolkit'); fl = np.array((1, 1, 1.2))
    for q, name, less, f in (('lamp', 'poollamp', (0, 0, 0), fl), ('rack', 'poolrack', (0, 120, 0), fl), ('cue', 'poolcue', (0, 60, 60), 1)): v = S[q]; write(os.path.join(OUT, name + '.md3'), [(q, np.array([(v[0] - less) / f]), np.array([v[1]]), v[2], v[3])], 'poolkit.png')
    im = Image.open(os.path.join(WORK, 'poolkit.png')).convert('RGB'); im.save(os.path.join(OUT, 'poolkit.png')); h, s_, v_ = im.convert('HSV').split(); c = np.asarray(h).astype(int); c = np.where((c > 105) & (c < 140), (c + 132) % 256, c).astype(np.uint8); Image.merge('HSV', (Image.fromarray(c), s_, v_)).convert('RGB').save(os.path.join(OUT, 'poolkit2.png'))
    n, m = 24, 13; th, ph = np.meshgrid(np.linspace(0, math.pi, m), np.arange(n + 1) * 2 * math.pi / n, indexing='ij'); d = np.stack((np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)), -1).reshape(-1, 3); U = np.c_[(ph / (2 * math.pi)).ravel(), (th / math.pi).ravel()]; T_ = []
    for i in range(m - 1):
        for j in range(n): q = i * (n + 1) + j; T_ += [(q, q + n + 1, q + 1), (q + 1, q + n + 1, q + n + 2)]
    write(os.path.join(OUT, 'poolball.md3'), [('ball', np.array([d * 1.05]), np.array([d]), U, np.array(T_))], 'poolball0.png'); C = ['Yellow', 'Blue', 'Red', 'Purple', 'FireBlu', 'Green', 'Cyan']; W, H = 512, 256; r = np.random.RandomState(4)
    for b in range(16):
        im = Image.new('RGB', (W, H), (236, 228, 206)); D = ImageDraw.Draw(im); c = (12, 10, 16) if b == 8 else K.TIER[C[(b - 1) % 8]] if b else None
        if b and b <= 8: D.rectangle((0, 0, W, H), fill=c)
        if b > 8: D.rectangle((0, 72, W, H - 72), fill=c)
        for x in (W // 4, 3 * W // 4):
            if not b: D.ellipse((x - 13, H // 2 - 13, x + 13, H // 2 + 13), fill=(220, 30, 24)); continue
            D.ellipse((x - 42, H // 2 - 42, x + 42, H // 2 + 42), fill=(240, 234, 214))
            if b == 8: P = [(x + 37 * math.sin(4 * math.pi * i / 5), H / 2 - 37 * math.cos(4 * math.pi * i / 5)) for i in range(5)]; D.line(P + P[:2], fill=(215, 20, 16), width=6)
            else: f = ImageFont.load_default(52); t = str(b); w = D.textbbox((0, 0), t, font=f); D.text((x - (w[0] + w[2]) / 2, H / 2 - (w[1] + w[3]) / 2), t, font=f, fill=(14, 12, 18))
        a = np.asarray(im, np.float32) / 255; yy = np.linspace(0, 1, H)[:, None, None]; g = np.asarray(Image.fromarray((r.rand(20, 40) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32)[..., None] / 255; f_ = np.asarray(Image.fromarray((r.rand(128, 256) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32)[..., None] / 255
        a = a * (.80 + .24 * g) * (1 - .35 * (f_ > .93)); Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'poolball%d.png' % b))
    say('kit', {q: len(v[3]) for q, v in S.items()})
