#!/usr/bin/env python3
"""TOOL ONLY. THE POKER MACHINE'S CABINET (owner 2026-12-23: "a dirty video pocker machine by the corner of the bar with a sticker saying FOR AMUSEMENT ONLY"), after the
picture he liked (tools/arcade/plan/scene.py poker()). Its shape, its one skin, its light, and the flat pieces the screen and the buttons are made of.

    poker_cab.py       writes ArcadeSystems/models/rsqas/pokercab.md3, .jpg, _off.jpg, _glow.png, _spill.png and poker/{glass,card,held,row,num,button}.md3

Its wood, its door, its sticker and its top picture come from tools/arcade/plan (tex.py, poker.py); POKER_KIT says where they lie.

x across, y back (it faces -y), z up, in map units across; heights are true here and are divided by 1.2 on the way out. poker.zs knows the same three slopes."""
import math, os, sys
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.environ.get('FORGE2', '/home/claude/ref/forge2'))
import poker_cards as K  # noqa: E402
from forge2.mesh import write_md3_tris  # noqa: E402
KIT = os.environ.get('POKER_KIT', '/home/claude/L/kit/tex/'); OUT = os.path.join(K.MOD, 'models', 'rsqas'); N = 1024
PROF = [(-9, 0), (11, 0), (11, 60), (-6, 60), (-7.4, 47), (-4.6, 45.4), (-7.6, 31), (-13, 28.2), (-13, 25), (-9, 23)]          # the side of it: y, z
HALF, CH = 12.5, .42                      # half its width; how much its edges are taken off
SCR0, SCRUP = np.array((0, -7.6, 31.)), np.array((0, 3., 14.4)) / math.hypot(3, 14.4)
DECK0, DECKUP = np.array((0, -13, 28.2)), np.array((0, 5.4, 2.8)) / math.hypot(5.4, 2.8)
UP = 1.2 * 0 + 13.2; WIDE = 19.5; FOOT = .8        # the glass: how tall, how wide, how far up the slope it begins
out_ = lambda up: np.array((0, -up[2], up[1]))
pic = lambda n: np.asarray(Image.open(KIT + n + '.png').convert('RGB'), np.float32) / 255
rng = np.random.default_rng(12)

quads = []                                # corners (from its foot's left, counter-clockwise seen from outside), what it is, texels to a unit
def quad(c, kind, px, **k): quads.append(dict(c=np.array(c, float), kind=kind, px=px, **k))


def box(at, right, up, w, h, t, kind, px, side=None):   # a plate w by h standing t out of a slope; `at` its foot's middle
    at, right, up = (np.array(v, float) for v in (at, right, up)); n = np.cross(right, up); a, b = at - right * w / 2, at + right * w / 2; F = [a, b, b + up * h, a + up * h]; T = [p + n * t for p in F]; e = min(.12, t * .6); I = [T[0] + (right + up) * e, T[1] + (up - right) * e, T[2] - (right + up) * e, T[3] + (right - up) * e]; T = [p - n * e for p in T]
    quad(I, kind, px, plate=True)
    for i in range(4): j = (i + 1) % 4; quad([F[i], F[j], T[j], T[i]], side or kind, max(4, px * .5)); quad([T[i], T[j], I[j], I[i]], side or kind, max(4, px * .5), rim=True)


X, Z = np.array((1., 0, 0)), np.array((0, 0, 1.))
def build():
    n = len(PROF); P = np.array(PROF, float); area = sum(P[i][0] * P[(i + 1) % n][1] - P[(i + 1) % n][0] * P[i][1] for i in range(n)); assert area > 0
    inn = []                              # the same outline, CH further in
    for i in range(n):
        a, b, c = P[i - 1], P[i], P[(i + 1) % n]; u, v = (b - a) / np.linalg.norm(b - a), (c - b) / np.linalg.norm(c - b); nu, nv = np.array((-u[1], u[0])), np.array((-v[1], v[0])); m = (nu + nv) / (1 + nu @ nv); inn.append(b + m * CH)
    inn = np.array(inn); names = 'foot back top marquee brow screen deck ledge lip belly'.split(); dens = dict(foot=1.5, back=1.5, top=6, marquee=11, brow=11, screen=11, deck=14, ledge=12, lip=10, belly=13)
    for i, nm in enumerate(names):
        a, b = P[i], P[(i + 1) % n]; w = HALF - CH; q = lambda x, p: (x, p[0], p[1])
        # going round the outline: front faces run downward, so the quad stands on b
        quad([q(-w, b), q(w, b), q(w, a), q(-w, a)], nm, dens[nm], seg=i); nx = P[(i + 1) % n]
        for s in (-1, 1):
            e = [q(s * w, b), q(s * HALF, inn[(i + 1) % n]), q(s * HALF, inn[i]), q(s * w, a)]; quad(e if s > 0 else [e[1], e[0], e[3], e[2]], 'edge', dens[nm] if nm not in ('foot', 'back') else 1.5)
    # what is on it
    S0 = SCR0 + SCRUP * FOOT; nS = out_(SCRUP)
    for s in (-1, 1): box(S0 + X * s * (WIDE / 2 + .55) - SCRUP * .5, X, SCRUP, 1.1, UP + 1.0, .55, 'bezel', 9)
    box(S0 - SCRUP * .62, X, SCRUP, WIDE + 2.2, .62, .55, 'bezel', 9); box(S0 + SCRUP * UP, X, SCRUP, WIDE + 2.2, .55, .55, 'bezel', 9)
    m0, m1 = np.array((0, -7.4, 47.)), np.array((0, -6, 60.)); mu = (m1 - m0) / np.linalg.norm(m1 - m0); nM = out_(mu); L = np.linalg.norm(m1 - m0); a = m0 + mu * 1.25 + nM * .12
    quad([a - X * 11, a + X * 11, a + X * 11 + mu * 10.6, a - X * 11 + mu * 10.6], 'art', 24)
    for s in (-1, 1): box(m0 + X * s * 11.4 + mu * .75, X, mu, .8, 11.6, .5, 'bezel', 8)
    box(m0 + mu * .55, X, mu, 23.6, .7, .5, 'bezel', 8); box(m0 + mu * 11.85, X, mu, 23.6, .7, .5, 'bezel', 8)
    f = -9.0; box((0, f, 1.4), X, Z, 19, 20.4, .5, 'door', 13)
    box((6.2, f - .5, 12.6), X, Z, 4.0, 6.4, .45, 'steel', 14); box((6.2, f - .95, 15.4), X, Z, 1.7, 2.6, .3, 'ink', 9); box((6.2, f - .95, 14.0), X, Z, 1.5, .7, .55, 'steel', 9)          # the coin slot, its button
    box((-4.6, f - .5, 3.2), X, Z, 8.6, 4.2, .55, 'steel', 11); box((-4.6, f - 1.05, 3.8), X, Z, 7.2, 3.0, .12, 'hole', 9); box((7.8, f - .5, 6.0), X, Z, 1.3, 1.3, .4, 'steel', 14)      # the tray, the lock
    r = math.radians(-4); rx = np.array((math.cos(r), 0, math.sin(r))); ru = np.array((-math.sin(r), 0, math.cos(r))); c = np.array((-3.7, f - .62, 9.0)); quad([c - rx * 5.2, c + rx * 5.2, c + rx * 5.2 + ru * 6.44, c - rx * 5.2 + ru * 6.44], 'sticker', 27)
    return P, inn


# ---- the skin's plan
def pack(items):
    """each its own place on the skin, tallest first"""
    items = sorted(items, key=lambda i: -i['h']); sky = np.zeros(N, int)
    for it in items:
        w, h = it['w'] + 4, it['h'] + 4; best = None
        for x in range(0, N - w + 1, 2): y = sky[x:x + w].max(); best = (y, x) if best is None or y < best[0] else best
        y, x = best; it['at'] = (x + 2, y + 2); sky[x:x + w] = y + h
    return sky.max()


def lattice(P, f, seed):                  # smooth noise in the room, 0..1, about .5
    r = np.random.default_rng(seed); g = r.random((32, 32, 32)).astype(np.float32); q = P * f + 100; i = np.floor(q).astype(int); t = (q - i).astype(np.float32); t = t * t * (3 - 2 * t); o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): o = o + g[(i[..., 0] + a) % 32, (i[..., 1] + b) % 32, (i[..., 2] + c) % 32] * np.where(a, t[..., 0], 1 - t[..., 0]) * np.where(b, t[..., 1], 1 - t[..., 1]) * np.where(c, t[..., 2], 1 - t[..., 2])
    return o
fbm = lambda P, f, s, n=4: sum(lattice(P, f * 2 ** k, s + k) * .5 ** k for k in range(n)) / sum(.5 ** k for k in range(n))
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
tex = lambda im, u, v: cv2.remap(im, ((u % 1) * im.shape[1]).astype(np.float32), ((v % 1) * im.shape[0]).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); srgb = lambda a: (lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055))(np.clip(a, 0, 1))


def open_sky(P, Nn):
    """how much of the room a place on the outline sees: a fan of rays against the side of the machine"""
    A = np.array(PROF, float); B = np.roll(A, -1, 0); p = P[..., 1:3].reshape(-1, 2); n = Nn[..., 1:3].reshape(-1, 2); l = np.linalg.norm(n, axis=1); key = np.round(np.c_[p, n * 4], 1); u, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); idx = np.zeros(len(u), int); idx[inv] = np.arange(len(p)); val = np.ones(len(u))
    for j, k in enumerate(idx):
        if l[k] < .3: continue
        a0 = math.atan2(n[k][1], n[k][0]); tot = hit = 0
        for a in np.linspace(-1.45, 1.45, 19):
            d = np.array((math.cos(a0 + a), math.sin(a0 + a))); o = p[k] + n[k] / l[k] * .05; e = B - A; den = d[0] * e[:, 1] - d[1] * e[:, 0]; den = np.where(abs(den) < 1e-9, 1e-9, den); w = A - o; t = (w[:, 0] * e[:, 1] - w[:, 1] * e[:, 0]) / den; s = (w[:, 0] * d[1] - w[:, 1] * d[0]) / den; g = (t > 1e-3) & (s >= 0) & (s <= 1); far = t[g].min() if g.any() else 99
            if d[1] < 0: far = min(far, max(o[1], 0) / max(-d[1], 1e-3) * 1.6)
            c = math.cos(a); tot += c; hit += c * math.exp(-far / 7)
        val[j] = 1 - hit / tot
    return val[inv].reshape(P.shape[:2]).astype(np.float32)


def paint(it, lamps):
    w, h = it['w'], it['h']; kind = it['kind']; c = it['c']; u, v = np.meshgrid((np.arange(-2, w + 2) + .5) / w, 1 - (np.arange(-2, h + 2) + .5) / h); u, v = np.clip(u, 0, 1).astype(np.float32)[..., None], np.clip(v, 0, 1).astype(np.float32)[..., None]
    if 'poly' in it: y0, y1, z1 = it['poly']; s = it['s']; y = y1 + (y0 - y1) * u if s > 0 else y0 + (y1 - y0) * u; P = np.concatenate([np.full_like(u, s * HALF), y, z1 * v], -1); Nn = np.zeros_like(P); Nn[..., 0] = s
    else: P = (c[0] * (1 - u) + c[1] * u) * (1 - v) + (c[3] * (1 - u) + c[2] * u) * v; n_ = np.cross(c[1] - c[0], c[3] - c[0]); n_ /= np.linalg.norm(n_) + 1e-9; Nn = np.zeros_like(P) + n_
    P = P.astype(np.float32); Nn = Nn.astype(np.float32); x, y, z = P[..., 0], P[..., 1], P[..., 2]; big, mid, fine = fbm(P, .09, 1), fbm(P, .45, 9), fbm(P, 2.6, 17, 3); wood = pic('cab') if 'cab' not in CACHE else CACHE['cab']; CACHE['cab'] = wood; G = np.zeros(P.shape[:2], np.float32)
    top = z / 60; vert = abs(Nn[..., 2]) < .6; along = np.where(vert, z, y) / 34; across = np.where(abs(Nn[..., 0]) > .5, y, x) / 46
    if kind in ('art', 'sticker'):
        im = pic('top' if kind == 'art' else 'amuse'); a = lin(cv2.resize(im, (P.shape[1], P.shape[0]), interpolation=cv2.INTER_AREA))
        if kind == 'art': G[:] = np.clip(.35 + 1.1 * a.max(-1) ** .5, 0, .95); a = a * 1.05
        else: a = a * (.42 + .30 * mid)[..., None]; g = Image.open(KIT + 'amuse.png').getchannel('A').resize((P.shape[1], P.shape[0])); gone = np.asarray(g) < 100; a[gone] = np.array((.030, .027, .022)) * (.6 + fine[gone])[:, None]
    elif kind in ('steel', 'bezel', 'ink', 'hole'):
        a = np.zeros_like(P) + dict(steel=(.105, .100, .095), bezel=(.012, .011, .013), ink=(.004, .004, .005), hole=(.006, .005, .005))[kind]; a *= (.45 + 1.1 * fine)[..., None]; rust = sm(.52, .66, mid) * (kind == 'steel'); a = a * (1 - rust[..., None]) + np.array((.070, .026, .009)) * rust[..., None] * (.5 + fine)[..., None]
        if it.get('rim'): a = a * 1.7 + .006 * (kind == 'bezel')
        if kind == 'steel': s_ = rng.random((P.shape[0], 1)).astype(np.float32); a *= (.85 + .3 * s_)[..., None]
    elif kind == 'door':
        g = lin(tex(pic('beige'), x / 19, z / 21)); a = g * .085 + .004; s_ = cv2.resize(rng.random((P.shape[0], 5)).astype(np.float32), (P.shape[1], P.shape[0]), interpolation=cv2.INTER_LINEAR); a *= (.62 + .7 * s_)[..., None]
        if it.get('plate'):
            for zz in np.arange(17.4, 20.6, .62): k = (abs(z - zz) < .17) & (abs(x) < 6.5); a[k] = .0025; k = (abs(z - zz + .24) < .07) & (abs(x) < 6.5); a[k] *= 2.4                     # slots its fan breathes through
    else:
        a = lin(tex(wood, across, 1 - along)); a = a * (.62 + .55 * mid)[..., None]; a[..., 0] *= 1.12
        if kind == 'edge': a = a * .7 + .003
        if kind in ('screen', 'brow'): a = np.zeros_like(P) + (.010, .008, .011); a *= (.6 + .8 * fine)[..., None]
        if kind == 'brow':
            q = (abs((x + .45) % .9 - .45) < .2) & (abs((y * 1.1 + .45) % .9 - .45) < .22) & (abs(x) < 7); a[q] = .001                                                                    # the speaker's holes
        if kind == 'deck': a = np.zeros_like(P) + (.030, .026, .026); a *= (.5 + 1. * fine)[..., None]; s_ = rng.random((P.shape[0], 1)).astype(np.float32); a *= (.8 + .4 * s_)[..., None]
    sky = open_sky(P, Nn) if kind not in ('art', 'sticker') else 1
    if kind not in ('art',):
        # the years: laminate off its board at the edges and at the foot, grease in every corner, floor dirt up it, scratches, a run or two
        if kind in ('edge', 'side', 'belly', 'ledge', 'marquee', 'deck'):
            ed = 1. if kind == 'edge' else 0; w_ = np.zeros_like(x)
            if kind == 'side': w_ = np.exp(-dist_side(y, z) / .55)
            elif kind != 'edge': w_ = np.exp(-(HALF - CH - abs(x)) / .5)
            chip = sm(.60, .66, .62 * mid + .38 * fine + .20 * np.maximum(w_, ed) + .10 * np.exp(-z / 5)); a = a * (1 - chip[..., None]) + (np.array((.085, .050, .024)) * (.4 + 1.1 * fine)[..., None]) * chip[..., None]
        tide = np.exp(-z / (2.2 + 3.5 * mid)); a = a * (1 - .78 * tide[..., None]) + np.array((.018, .013, .009)) * .78 * tide[..., None]
        hands = np.exp(-((x - 4) / 9) ** 2 - ((z - 27) / 3.2) ** 2) * (y < -9); a = a * (1 - .5 * (hands * sm(.3, .6, mid))[..., None])
        for sx, sz, l, sl in SCR:
            d = abs((z - sz) - sl * ((x if abs(Nn[..., 0]).max() < .5 else y) - sx)); on = (abs((x if abs(Nn[..., 0]).max() < .5 else y) - sx) < l) & (d < .055); a[on] = a[on] * .5 + np.array((.05, .035, .028))
        for sx, sz, l in RUN: d = np.exp(-((x + .25 * np.sin(z * 1.3 + sx) - sx) / .28) ** 2) * (z < sz) * np.clip(1 - (sz - z) / l, 0, 1) * (y < -8.5) * (Nn[..., 1] < -.8) * .8; a = a * (1 - d[..., None]) + np.array((.010, .005, .003)) * d[..., None]
        a = a * (.26 + .86 * np.asarray(sky)[..., None]) * (.80 + .45 * big[..., None]) * (.40 if kind != 'sticker' else .8)
    # the light its own lamps throw
    sp = np.zeros_like(P)
    if kind not in ('art',):
        q, qn, qc = lamps; f = P[::2, ::2].reshape(-1, 3); fn = Nn[::2, ::2].reshape(-1, 3); o = np.zeros((len(f), 3), np.float32)
        for i in range(0, len(f), 20000): d = q[None] - f[i:i + 20000, None]; l = np.sqrt((d * d).sum(2)) + .4; cs = np.clip((d * fn[i:i + 20000, None]).sum(2) / l, 0, 1); ce = np.clip(-(d * qn[None]).sum(2) / l, 0, 1) * .8 + .2; o[i:i + 20000] = (cs * ce / (1 + (l / 2.2) ** 2)) @ qc
        sp = cv2.resize(o.reshape(P[::2, ::2].shape), (P.shape[1], P.shape[0]), interpolation=cv2.INTER_LINEAR) * np.asarray(sky)[..., None]
    return a, G, sp


CACHE = {}
SCR = [(rng.uniform(-12, 12), rng.uniform(3, 58), rng.uniform(.6, 4), rng.uniform(-1.2, 1.2)) for _ in range(46)]
RUN = [(-9.9, 27, 13), (3.1, 25.4, 17), (4.0, 25, 9), (10.6, 26, 15)]
def dist_side(y, z):
    d = np.full(y.shape, 99., np.float32); A = np.array(PROF, float)
    for a, b in zip(A, np.roll(A, -1, 0)): e = b - a; t = np.clip(((y - a[0]) * e[0] + (z - a[1]) * e[1]) / (e @ e), 0, 1); d = np.minimum(d, np.hypot(y - a[0] - t * e[0], z - a[1] - t * e[1]))
    return d


def lamps():
    m0 = np.array((0, -7.4, 47.)); mu = np.array((0, 1.4, 13)) / math.hypot(1.4, 13); q, n, c = [], [], []
    def put(im, at, up, w, h, nx, ny, k):
        s = lin(np.asarray(Image.fromarray((im * 255).astype(np.uint8)).resize((nx, ny), Image.BOX), np.float32) / 255)
        for i in range(ny):
            for j in range(nx): q.append(at + X * ((j + .5) / nx - .5) * w + up * (1 - (i + .5) / ny) * h + out_(up) * .3); n.append(out_(up)); c.append(s[i, j] * k * w * h / nx / ny)
    put(pic('top'), m0 + mu * 1.25, mu, 22, 10.6, 14, 7, 1.0); put(np.asarray(Image.open(os.path.join(K.OUT, 'far.png')).convert('RGB'), np.float32) / 255, SCR0 + SCRUP * FOOT, SCRUP, WIDE, UP, 14, 10, 1.6)
    for bx in (-7.62, -3.81, 0, 3.81, 7.62): q.append(DECK0 + X * bx + DECKUP * 3 + out_(DECKUP) * 1.0); n.append(out_(DECKUP)); c.append(np.array((.8, .5, .12)) * 2.2)
    return np.array(q, np.float32), np.array(n, np.float32), np.array(c, np.float32)


def ears(p):                              # a polygon, counter-clockwise, into triangles
    i = list(range(len(p))); t = []; X2 = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(i) > 3:
        for k in range(len(i)):
            a, b, c = i[k - 1], i[k], i[(k + 1) % len(i)]
            if X2(p[a], p[b], p[c]) > 1e-9 and not any(X2(p[a], p[b], p[j]) >= -1e-9 and X2(p[b], p[c], p[j]) >= -1e-9 and X2(p[c], p[a], p[j]) >= -1e-9 for j in i if j not in (a, b, c)): t.append((a, b, c)); i.pop(k); break
        else: raise SystemExit('no ear')
    return t + [tuple(i)]


def md3(name, V, U, T, shader):
    V, U, T = np.array(V, float), np.array(U, float), np.array(T, int); n = np.zeros_like(V)
    for t in T: n[t] += np.cross(V[t[1]] - V[t[0]], V[t[2]] - V[t[0]])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; m = n * (1, 1, 1.2); m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9; print(name, write_md3_tris(os.path.join(OUT, name + '.md3'), [(os.path.basename(name), (V / (1, 1, 1.2))[None], m[None], U, T)], shader), 'triangles')


def cabinet():
    P, inn = build(); y0, y1, z1 = -13., 11., 60.
    for s in (-1, 1): quads.append(dict(c=None, kind='side', px=9.2, poly=(y0, y1, z1), s=s))
    for q in quads:
        if q['c'] is None: q['w'], q['h'] = round(24 * q['px']), round(60 * q['px'])
        else: c = q['c']; q['w'], q['h'] = max(4, round(np.linalg.norm(c[1] - c[0]) * q['px'])), max(4, round(max(np.linalg.norm(c[3] - c[0]), np.linalg.norm(c[2] - c[1])) * q['px']))
    used = pack(quads); print('skin used to', used); assert used <= N
    col, G, sp, lit = np.zeros((N, N, 3), np.float32) + .004, np.zeros((N, N), np.float32), np.zeros((N, N, 3), np.float32), lamps(); V, U, T = [], [], []
    for q in quads:
        a, g, s = paint(q, lit); x, y = q['at']; w, h = q['w'], q['h']; col[y - 2:y + h + 2, x - 2:x + w + 2] = a; G[y - 2:y + h + 2, x - 2:x + w + 2] = g; sp[y - 2:y + h + 2, x - 2:x + w + 2] = s; k = len(V)
        if q['c'] is None:
            for p in inn: u = (y1 - p[0]) / 24 if q['s'] > 0 else (p[0] - y0) / 24; V.append((q['s'] * HALF, p[0], p[1])); U.append(((x + u * w) / N, (y + (1 - p[1] / z1) * h) / N))
            # seen from +x, y runs to the right and the outline is counter-clockwise
            T += [tuple(k + j for j in (t if q['s'] > 0 else t[::-1])) for t in ears([tuple(p) for p in inn])]
        else: V += [tuple(p) for p in q['c']]; U += [((x + i * w) / N, (y + (1 - j) * h) / N) for i, j in ((0, 0), (1, 0), (1, 1), (0, 1))]; T += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    # (in the picture of its side y runs from the back to the front on the right hand side: poly's u above says the same)
    sp = sp / np.percentile(sp.max(2)[sp.max(2) > 0], 97) * .40; pg = srgb(col)
    Image.fromarray((pg * 255 + .5).astype(np.uint8)).save(os.path.join(OUT, 'pokercab.jpg'), quality=93, subsampling=0); off = col.copy(); off[G > 0] *= .10; Image.fromarray((srgb(off) * 255 + .5).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, 'pokercab_off.jpg'), quality=92, subsampling=0)
    Image.fromarray((np.stack((G, np.full_like(G, .3), np.zeros_like(G)), -1) * 255 + .5).astype(np.uint8)).resize((512, 512), Image.BOX).save(os.path.join(OUT, 'pokercab_glow.png'), optimize=True); s5 = srgb(cv2.resize(sp, (512, 512), interpolation=cv2.INTER_AREA)); Image.fromarray((s5 * 255 + .5).astype(np.uint8)).save(os.path.join(OUT, 'pokercab_spill.png'), optimize=True)
    big = cv2.resize(s5.astype(np.float32), (N, N)); Image.fromarray((np.clip(pg + big * (.22 + pg) * .99, 0, 1) * 255).astype(np.uint8)).save('/tmp/pk/lit.png' if os.path.isdir('/tmp/pk') else '/tmp/pokercab_lit.png'); md3('pokercab', V, U, T, 'pokercab.jpg')


def flats():
    """the pieces on the glass, each about its own middle, leaning as the glass leans; k: a screen's picture point in units"""
    k = WIDE / K.SW; kv = UP / K.SH; p = lambda x, y, t=0: X * x * k - SCRUP * y * kv + out_(SCRUP) * t
    def sheet(R): V, U, T = [], [], []; [(T.extend([(len(V), len(V) + 1, len(V) + 2), (len(V), len(V) + 2, len(V) + 3)]), V.extend([p(x0, y1), p(x1, y1), p(x1, y0), p(x0, y0)]), U.extend([(0, 1), (1, 1), (1, 0), (0, 0)])) for x0, y0, x1, y1 in R]; return V, U, T
    w, h = K.SW / 2, K.SH / 2; md3('poker/glass', *sheet([(-w, -h, w, h)]), 'screen.png'); w, h = K.W / 2, K.H / 2; md3('poker/card', *sheet([(-w, -h, w, h)]), 'back.png'); md3('poker/held', *sheet([(-w - 4, -h - 4, w + 4, h + 4), (-w + 20, h + 11, w - 20, h + 21)]), 'gold.png')
    w, h, b = 102, 21, 2.4; md3('poker/row', *sheet([(-w, -h, w, -h + b), (-w, h - b, w, h), (-w, -h + b, -w + b, h - b), (w - b, -h + b, w, h - b)]), 'gold.png'); md3('poker/num', *sheet([(-10, -15, 10, 15)]), 'num00.png')
    # a button: its foot in the deck, its top a little smaller
    V, U, T = [], [], []; n = out_(DECKUP); R = lambda a, b, t: [X * i * a + DECKUP * j * b + n * t for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; L = [R(1.28, 1.05, -.8), R(1.28, 1.05, .62), R(1.08, .85, .85)]; E = [0, .06, .16]
    f = lambda e: [(e, 1 - e), (1 - e, 1 - e), (1 - e, e), (e, e)]
    for a, b, ea, eb in ((L[0], L[1], *E[:2]), (L[1], L[2], *E[1:])):
        for i in range(4): j = (i + 1) % 4; m = len(V); V += [a[i], a[j], b[j], b[i]]; U += [f(ea)[i], f(ea)[j], f(eb)[j], f(eb)[i]]; T += [(m, m + 1, m + 2), (m, m + 2, m + 3)]
    m = len(V); V += L[2]; U += f(E[2]); T += [(m, m + 1, m + 2), (m, m + 2, m + 3)]; md3('poker/button', V, U, T, 'hold0.png')


if __name__ == '__main__': cabinet(); flats()
