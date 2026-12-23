"""TOOL ONLY. Mileage. Owner 2026-12-23 00:30: "they are smooth and shiny and kinda ai, they need some mileage. they've been in a dirty pocket dimension
arcade for untold time". Takes a forged thing's finished picture, neon and all, and what Forge 2's patina measured of its surface (its edges, hollows, where
each texel is), and puts the years on it with patina's own tools: rust, grease, dust, spills, burns, knocks, claws, dead tubes.

    age(picture, life.npz, out, plan)       plan: see TABLE and CRANE at the end; everything is a place on the thing, in its own units"""
import math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from forge2 import patina as T
from forge2.patina import sm, mix
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); srgb = lambda a: (lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055))(np.clip(a, 0, 1))
METAL = ('steel', 'bright', 'chrome', 'gun', 'dark', 'alu', 'silver', 'brass', 'bluesteel', 'case'); COAT = ('pink', 'cap', 'leg', 'mesh', 'body', 'panel', 'polymer', 'gray', 'olive', 'green_', 'black', 'rubber', 'cloth')
BOARD = np.array((.30, .19, .10)); GREASE = np.array((.020, .014, .008)); DUST = np.array((.20, .175, .145)); COLA = np.array((.045, .018, .008)); BLOOD = np.array((.060, .006, .004))


def gouge(L, st, wa, le, wi):
    """long tapering cuts: they bite in deep at once and trail off"""
    k, d = np.zeros(len(L.P), np.float32), np.full(len(L.P), 9., np.float32)
    for a, w, l, b in zip(st, wa, le, wi):
        q = L.P - a; t = q @ w / l + .5; off = np.linalg.norm(q - np.outer(q @ w, w), axis=1) + .04 * l * np.sin(t * 2.2) * 0; wide = b * np.interp(t, (0, .06, .22, .8, 1), (.15, .9, 1.25, .8, .1)); e = np.where((t > 0) & (t < 1), off / np.maximum(wide, 1e-3), 9.); k = np.maximum(k, np.clip(1.25 - e, 0, 1)); d = np.minimum(d, e)
    return k, d


def age(pic, life, out, plan):
    Z = np.load(life); R = {k: Z[k] for k in Z.files}; size = R['at'].shape[0]; im = Image.open(pic).convert('RGB').resize((size, size), Image.LANCZOS); src = lin(np.asarray(im, np.float32) / 255)
    L = T.Life(R, plan.get('seed', 7)); L.c = src[L.on].astype(np.float32); n = L.n; P = L.P; u = plan.get('unit', 1.0); hard = plan.get('much', 1.0); up = L.N[:, 2]; z0, z1 = P[:, 2].min(), plan.get('top', P[:, 2].max())
    big, mid, fine, tiny = n(.07 / u, 3), n(.35 / u, 4), n(1.6 / u, 3), n(6 / u, 2); lum = L.c.max(1); sat = lum - L.c.min(1); lit = sm(.10, .32, lum) * sm(.05, .25, sat); LIGHT = np.clip(L.light, .15, 1.2) * .85 + .1; metal, coat, lamp = L.of(*METAL), L.of(*COAT), L.of('light')
    paint = lambda k, col, h=0: L.lay(np.clip(k, 0, 1), (np.asarray(col, np.float32) * np.ones((len(P), 1), np.float32)) * LIGHT[:, None], h=h)
    # ---- tubes that have died, tubes that are dying: long stretches of them, brown at the end that burned
    if plan.get('dead', 1):
        d = n(.045 / u, 2) + .25 * (n(.4 / u, 2) - .5); q = np.quantile(d[lamp], 1 - plan.get('dead', .16)) if lamp.any() else .8; off = sm(q - .004, q + .004, d) * (lamp | (lit > .4)) * np.where(lamp, 1, .55); burn = np.exp(-((d - q) / .012) ** 2) * lamp
        L.c = L.c * (1 - .90 * off[:, None]) + np.array((.012, .010, .012)) * off[:, None]; L.c = mix(L.c, np.array((.10, .035, .01)), (.7 * burn)[:, None]); L.c *= (1 - .45 * sm(.52, .72, n(.13 / u, 3)) * lamp)[:, None]
    # ---- the print has faded, unevenly, and lost its evenness
    g = L.c.mean(1, keepdims=True); L.c = mix(L.c, g * np.array((1.08, 1.0, .86)), (.10 + .30 * sm(.45, .75, big))[:, None] * (1 - .5 * lamp[:, None])); L.c *= (.70 + .42 * mid + .22 * (big - .5) + .20 * (fine - .5) + .14 * (tiny - .5))[:, None]
    # ---- paint and laminate gone at the edges: black off its board, black off its iron
    top = (P[:, 2] - z0) / max(z1 - z0, 1e-6); chip = L.ridge * 1.15 + .55 * np.clip((.985 - L.wide) * 6, 0, 1) + 1.6 * (n(.55 / u, 4) - .5) + .7 * (fine - .5) + .22 * (1 - top) - .10
    f = chip * hard; k = coat * sm(.60, .66, f); rim = coat * sm(.50, .60, f) * (1 - k); iron = L.of('pink', 'leg', 'cap', 'polymer', 'gray', 'olive', 'green_', 'black'); paint(rim * .8, (.045, .040, .040)); paint(k * ~iron, BOARD * (.55 + .8 * fine)[:, None]); paint(k * iron, np.array((.17, .165, .16)) * (.45 + 1.0 * fine)[:, None])
    # ---- knocks, all over, more at knee height and on corners
    h = T.dents(L, int(plan.get('dents', 70)), .25 + L.ridge * 4 + .6 * (1 - top), 1.2 * u); L.h += h; dk = np.clip(-h / (.05 * u), 0, 1); L.c *= (1 - .38 * dk)[:, None]
    # ---- grease in every corner, a tide of floor dirt up the legs, dust where nobody wipes
    cre = sm(.12, .75, L.crease + .5 * (1 - L.deep) + .35 * (mid - .5)); paint(cre * .82, GREASE * (.6 + .9 * fine)[:, None]); tide = np.exp(-(P[:, 2] - z0) / (plan.get('tide', 3.2) * u * (.5 + mid))); paint(np.clip(tide * 1.1, 0, .86) * (.6 + .5 * fine), np.array((.055, .040, .026)) * (.5 + fine)[:, None])
    grime = sm(.50, .74, n(.16 / u, 4) + .35 * (n(1.1 / u, 3) - .5)); paint(grime * .46 * (1 - .4 * lamp), GREASE * 1.6)
    busy = np.zeros(len(P)); [np.maximum(busy, L.near(a, s) ** .5, out=busy) for a, s in plan.get('wiped', [])]; du = sm(.55, .95, up) * sm(.32, .62, n(.25 / u, 4) + .30 * L.crease) * (1 - busy); du = du * plan.get('dust', lambda P: 1)(P); paint(du * .62, DUST * (.55 + .7 * tiny)[:, None])
    # ---- hands: where they go it is dark and slick at first, then through to what is under it
    for a, s, m in plan.get('hands', []): k = L.near(a, s) ** .7 * m; paint(k * sm(.25, .6, mid) * .55, GREASE * 1.3); w = k * sm(.62, .70, n(.6 / u, 4) + .35 * k) * (coat | metal) * (1 - lamp); paint(w * .9, np.array((.20, .195, .185)) * (.5 + .8 * fine)[:, None])
    # ---- rust: the feet, the bright work, from every screw
    heavy = np.clip(sm(.56, .74, n(.42 / u, 4) + .25 * (n(2.4 / u, 3) - .5) + .30 * L.crease + .30 * tide) * (.55 + tide), 0, 1); before = L.c.copy(); T.rust(L, (metal & ~L.of('alu')).astype(np.float32) * plan.get('rust', .85), heavy, sm(.46, .66, n(.42 / u, 4) + .3 * L.crease)); m = metal[:, None]; L.c = np.where(m, mix(before, L.c * (LIGHT[:, None] * .9 + .35) * 1.35, .92), L.c)
    seeds = plan.get('screws', []);
    if len(seeds): paint(T.bleed(L, seeds, (1.5 * u, 6 * u), .22 * u) * .75, (.085, .030, .010))
    # ---- spills: rings of glasses, runs down the sides
    r = L.rng
    for a, rad, cnt in plan.get('rings', []):
        for _ in range(cnt):
            c = np.array(a) + np.append(r.normal(size=2) * rad, 0); rr = np.linalg.norm(P[:, :2] - c[:2], axis=1); R0 = r.uniform(1.25, 1.6) * plan.get('glass', 1.0); k = np.exp(-((rr - R0 * (1 + .03 * (mid - .5))) / (.11 * u)) ** 2) * (up > .8) * (np.abs(P[:, 2] - c[2]) < .8) * sm(.30, .5, n(.5 / u, 2)); paint(k * .75 + .16 * (rr < R0) * (up > .8) * (np.abs(P[:, 2] - c[2]) < .8), COLA)
    for a, l in plan.get('runs', []): k = T.bleed(L, [a], (l * .5, l), .55 * u); paint(k * .82, COLA * 1.2)
    # ---- cigarettes put out on it, gum pressed on it
    j = L.places(int(plan.get('burns', 7)), (up > .9) * (coat | L.of('alu', 'panel')) * plan.get('smoke', lambda P: 1)(P)); b, _ = L.drops(P[j], np.full(len(j), .75 * u), .3 * (fine - .5)) if len(j) else (0, 0)
    if len(j): paint(sm(0, .45, b) * .85, (.050, .020, .006)); paint(sm(.42, .60, b) * .97, (.004, .003, .003)); paint(sm(.80, .95, b) * .5, (.10, .09, .08))
    j = L.places(int(plan.get('gum', 5)), (np.abs(up) < .5) * coat * (1 - top)); b, w = L.drops(P[j], r.uniform(.45, .8, max(len(j), 1)) * u, .35 * (mid - .5)) if len(j) else (0, 0)
    if len(j): cc = np.array([(.36, .12, .17), (.26, .24, .20), (.12, .20, .14)])[w % 3]; k = sm(.02, .12, b); paint(k, cc * (.45 + .75 * sm(0, .6, b))[:, None] * (.8 + .4 * fine)[:, None], .03)
    # ---- scratches: a haze of fine ones, some that go through, and the claws
    k, _, d = T.scars(L, int(plan.get('fine', 1100)), along=.45, long=(math.log(1.7 * u), .8), wide=(.022 * u, .5), weight=.35 + L.ridge + 1.6 * (busy > .2)); paint(k * .34, np.array((.24, .23, .24)))
    k, _, d = T.scars(L, int(plan.get('deep', 90)), along=.35, long=(math.log(2.6 * u), .6), wide=(.075 * u, .4), weight=.4 + L.ridge * 2); paint(k * .9, (.006, .005, .005)); paint(np.clip(1 - np.abs(d - 1.35) / .5, 0, 1) * (d < 5) * .45, (.26, .23, .20))
    st, wa, le, wi = [], [], [], []
    for a, way, l, nails, gap in plan.get('claws', []):
        i = np.argmin(((P - np.array(a, np.float32)) ** 2).sum(1)); N = L.N[i]; w = np.array(way, float); w -= N * (w @ N); w /= np.linalg.norm(w); s = np.cross(N, w)
        for q in range(nails): o = q - (nails - 1) / 2; st.append(P[i] + s * o * gap + w * r.normal() * .5 * u); wa.append(w + s * o * .05); le.append(l * (1 - .13 * abs(o)) * r.uniform(.85, 1.1)); wi.append(.23 * u * r.uniform(.75, 1.25))
    if st: k, d = gouge(L, st, wa, le, wi); rag = .3 * (fine - .5); paint(sm(.0, .4, k + rag * (k > 0)), BOARD * .20); paint(np.clip(1 - np.abs(d + rag - 1.3) / .45, 0, 1) * (d < 6) * .85, np.where(metal[:, None], (.34, .33, .32), BOARD * 1.15)); L.h -= k * .1
    # ---- blood, long dry
    for a, s, m in plan.get('blood', []):
        q = L.near(a, s); j = L.places(60, q ** 2); b, _ = L.drops(P[j], r.lognormal(-1.1, .7, len(j)) * u, .5 * (fine - .5)); k = np.maximum(sm(.0, .12, b), sm(.42, .52, q ** .6 * .75 + .9 * (n(.45 / u, 4) - .5))) * (q > 0); paint(k * m, BLOOD * (.45 + .9 * mid)[:, None]); paint(T.bleed(L, P[j[:9]], (1.5 * u, 6 * u), .20 * u) * .85 * m, BLOOD * .8)
    # ---- tape
    for lo, hi, col in plan.get('tape', []):
        q = P + (.35 * u) * (np.stack([fine, tiny, mid], 1) - .5); k = ((q > np.array(lo)) & (q < np.array(hi))).all(1).astype(np.float32); wr = np.sin(P @ np.array((3.1, 2.3, 3.7)) / u * 1.4 + 4 * mid); paint(k, np.array(col) * (.75 + .22 * wr * sm(.4, .6, mid) + .5 * (mid - .5) + .3 * (fine - .5))[:, None])
    # ---- and the knocks and gouges catch the light
    H = nd.gaussian_filter(L.image(L.h), .7); gx = np.clip((np.roll(H, 1, 0) - np.roll(H, -1, 0) + np.roll(H, 1, 1) - np.roll(H, -1, 1)) / (.02 * u), -1, 1)[L.on]; L.c *= (1 + .35 * gx)[:, None]
    a = srgb(L.image(L.c)); idx = nd.distance_transform_edt(~L.on, return_distances=False, return_indices=True); a = a[idx[0], idx[1]]; Image.fromarray((a * 255 + .5).astype(np.uint8)).save(out)


# ------------------------------------------------------------------------------------------ what each has been through
def TABLE(H):
    L, W, ZR, ZF, Z1 = H.L, H.W, H.ZR, H.ZF, H.Z1; r = np.random.default_rng(5)
    return dict(seed=11, top=ZR, dust=lambda P: np.where(np.abs(P[:, 2] - ZF) < .1, .28, 1), dents=110, dead=.17, burns=9, gum=9, smoke=lambda P: (P[:, 2] > ZR - .3) * 1.0,
        wiped=[((0, 0, ZF), (L, W, 1.5))], hands=[((-L, 0, ZR), (6, 17, 3.5), 1.0), ((L, 0, ZR), (6, 15, 3.5), .8), ((-L + 6, W, ZR), (12, 5, 4), .7), ((L - 8, -W, ZR), (12, 5, 4), .7), ((0, 0, 53), (5, 12, 7), .35)],
        rings=[((-14, W - 2, ZR), 5, 3), ((19, -W + 2, ZR), 6, 4), ((L - 3, 13, ZR), 2, 2)], runs=[((-13, W + .3, Z1 + 1), 13), ((-16, W + .3, Z1 + 1), 8), ((20, -W - .3, Z1 + 1), 14), ((24, -W - .3, Z1 + 1), 7), ((-L - .3, 10, Z1 + 1), 9), ((L + .3, -6, Z1 + 1), 10)],
        screws=[(x, s * W, z) for x in (-32, -16, 0, 16, 32) for s in (1, -1) for z in (Z1 - 1.0, 17.6)] + [(s * L, y, Z1 - .95) for s in (1, -1) for y in (-13.8, 0, 13.8)],
        claws=[((L - 13, 7, ZF), (-1, .35, 0), 15, 4, 1.25), ((L - 2, -11, ZR), (-.4, 1, 0), 8, 3, 1.1), ((9, -W, 22), (1, 0, -.35), 12, 4, 1.3), ((-20, W, 21.5), (-1, 0, -.5), 10, 3, 1.3), ((33, 14, 11), (.1, 1, -.8), 7, 3, 1.1)],
        blood=[((L - 5, 9, ZR), (9, 9, 5), .9), ((L - 13, 4, ZF), (8, 8, 2), .55), ((L, 8, 22), (3, 8, 8), .85)],
        tape=[((-L - 3, -W - 3, Z1 + .1), (-L + 5.6, -W + 7.5, ZR + 2), (.035, .036, .040)), ((11.2, W - 5.2, Z1 - .4), (14.4, W + 3, ZR + 2), (.20, .205, .215))])


def CRANE(C):
    X, Y, S, B, G, TP = C.X, C.Y, C.SHELF, C.BIN, C.GLASS1, C.TOP; balls = lambda P: ~((P[:, 2] > B - 4) & (P[:, 2] < B + 8) & (np.abs(P[:, 0]) < X - 1.5) & (np.abs(P[:, 1]) < Y - 1.5))
    return dict(seed=23, dents=130, dead=.22, burns=9, gum=9, tide=3.6, top=S, smoke=lambda P: ((P[:, 0] > X + .5) & (np.abs(P[:, 2] - S) < .4)) * 1.0,
        hands=[((23, 0, S), (6, 8, 3), 1.0), ((23, -11.5, S), (6, 6, 3), 1.0), ((23, 11.5, S), (6, 6, 3), .8), ((X + 8, 0, S - 2), (4, 21, 4), .8), ((X, 0, 11), (3, 11, 9), .9), ((X, -14, 17), (3, 6, 5), .5), ((X, Y, 52), (4, 4, 14), .6)],
        wiped=[((23, 0, S), (6, 15, 2)), ((X, 0, 33), (3, 17, 5))], rings=[((23.5, 17, S), 1.3, 3), ((23, -17, S), 1.3, 2)], runs=[((X + 9.5, 14, S - .6), 9), ((X + .3, 13, 25), 15), ((X + .3, -6, 25), 9), ((-6, -Y - .2, 25), 18), ((8, Y + .2, 25), 15), ((X + 3, 12, TP - 2), 13), ((X + 3, -15, TP - 1), 9)],
        screws=[(X + .5, y, z) for y in (-17.6, -10.2) for z in (5.4, 20.0)] + [(x, s * Y, z) for x in (-14, -2, 10) for s in (1, -1) for z in (G + 1, S - 1.2)],
        claws=[((X, 9, 20), (0, 1, -.8), 12, 4, 1.35), ((4, -Y, 16), (1, 0, -.6), 15, 4, 1.4), ((-7, Y, 15), (-1, 0, -.9), 13, 3, 1.4), ((X + 3.4, 12, 77), (0, 1, -.45), 11, 4, 1.2), ((-X + 1.2, 6, 58), (0, 1, -1), 15, 4, 1.5), ((2, -Y, 83), (1, 0, .5), 14, 4, 1.5)],
        blood=[((X, 13, 8), (5, 8, 8), .9), ((-X + 1, -10, 56), (4, 9, 9), .6)], tape=[((X - 1, -Y - 2, S - 5), (X + 8.5, -Y + 3.0, S + 1), (.20, .205, .215)), ((X - 1, 6.0, 12.6), (X + 2, 9.6, 16.4), (.035, .036, .040))])
