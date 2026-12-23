#!/usr/bin/env python3
"""TOOL ONLY. BOWLING AND SKI BALL (owner 2026-12-23 12:06: "a few ski ball lanes or four bowling lanes, could OTEX and some clever decals get us there?").
The boards' wood is OTEX 1.1's (Ola Bjorling, otex/OWOODE14.png, cut into strips); the joints, the oil and the heel marks are painted here. Every measure is the mockup's he picked (tools/arcade/plan/scene.py: bowling(), skee()) and stands again in
zscript/rsqas/bowling.zs and skiball.zs. A model is a heap of patches; each patch gets its own piece of one picture, and every dot of it is painted where it
lies in the room: its material, its dirt, and what its own tubes throw on it (<name>_spill). No Blender: numpy alone, about a minute.

    lanes.py [names...]        models, skins, MODELDEF.lanes, GLDEFS.lanes, the digits
    lanes.py look out.png      a still of them, for the eye
Heights are true here (map height x 1.2): a thing that never tips is written 1.2 times lower, a ball and a pin are not (CORRECTPIXELSTRETCH)."""
import math, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); MOD = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'ArcadeSystems')); OUT = os.path.join(MOD, 'models', 'rsqas'); PICS = os.path.join(MOD, 'graphics', 'rsqas', 'lanes')
Pi = math.pi; A3 = lambda *a: np.array(a, float)
VIO, CYA, PNK, AMB, RED = A3(.48, .34, 1), A3(.12, .85, 1), A3(1, .22, .62), A3(1, .66, .24), A3(1, .22, .12)
HUES = [VIO, CYA, PNK, AMB]; WARM = A3(1, .86, .66)
LTOP = 2.4; FOUL = 484.; PINS = 1030.; MID = 774.                  # the boards' top; the foul line; the head pin; the middle of a lane's length
ZF = 34.                                                         # the mask's lower edge


# ---- noise
RNG = np.random.default_rng(11); TAB = RNG.random((64, 64, 64)).astype(np.float32)
def vn(p, s):                                                     # soft noise in space, 0..1
    q = p / s + 100.37; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); o = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                o = o + TAB[(i[..., 0] + dx) & 63, (i[..., 1] + dy) & 63, (i[..., 2] + dz) & 63] * np.abs(1 - dx - f[..., 0]) * np.abs(1 - dy - f[..., 1]) * np.abs(1 - dz - f[..., 2])
    return o
def fbm(p, s): return vn(p, s) * .5 + vn(p, s * .47) * .3 + vn(p, s * .21) * .2
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mixc = lambda a, b, t: a * (1 - t[..., None]) + b * t[..., None]


# ---- what things are made of: (place, how far along the patch, across it, its length and width) -> color, light
def solid(c, rough=.35, wear=.0, edge=.5):
    c = A3(*c)
    def f(p, u, v, w, h):
        n = fbm(p, 9.); g = fbm(p, 1.7); col = c * (1 - rough * .8 + rough * (n + .6 * g))[..., None]
        e = np.minimum(np.minimum(u, w - u), np.minimum(v, h - v)); rub = np.exp(-e / .35) * sm(.38, .75, g) * edge            # its corners are rubbed bare
        return col + (rub * .22)[..., None] * A3(1, .95, .85) * (.4 + c / max(c.max(), .05) * .6), np.zeros(u.shape)
    return f
def grain(c, along=0, board=0.):
    c = A3(*c)
    def f(p, u, v, w, h):
        a, b = (u, v) if along == 0 else (v, u); q = np.stack([a * .055, b * 1.1, p.sum(-1) * 0 + 3.], -1); r = fbm(q + vn(np.stack([a * .02, b * .1, a * 0], -1), 1.)[..., None] * 1.6, .55)
        fine = vn(np.stack([a * .5, b * 9, a * 0], -1), 1.); col = c * (.55 + .75 * r + .16 * fine)[..., None]
        if board: s = np.abs((b / board) % 1 - .5) * 2; k = TAB[(b / board).astype(int) & 63, 5, 7]; col = col * (.8 + .4 * k)[..., None] * (1 - .5 * sm(.93, 1, s))[..., None]
        e = np.minimum(np.minimum(u, w - u), np.minimum(v, h - v)); return col * (1 + .35 * np.exp(-e / .3) * vn(p, 2.))[..., None] * (.72 + .36 * fbm(p, 14.))[..., None], np.zeros(u.shape)
    return f
def light(c, core=.55):
    c = A3(*c)
    def f(p, u, v, w, h): return np.broadcast_to(np.clip(c + core * .45, 0, 1), u.shape + (3,)) * (.94 + .06 * vn(p, 6.))[..., None], np.ones(u.shape)
    return f
walnut = grain((.17, .092, .05)); walnutv = grain((.17, .092, .05), 1); steel = solid((.062, .062, .078), .7); rubber = solid((.030, .030, .036), .6, edge=.2); black = solid((.018, .018, .024), .6, edge=.15); chrome = solid((.30, .30, .33), .5); pale = solid((.40, .37, .33), .55)


class Kit:
    def __init__(s, name, size=1024, amb=(.55, .53, .60), key=(.35, .33, .32), st=1 / 1.2): s.name, s.size, s.amb, s.key, s.st = name, size, A3(*amb), A3(*key), st; s.pat = []; s.tubes = []; s.dark = None
    def patch(s, G, mat, surf=0, k=1., tile=1, tag=0, mid=None):   # G: the corners, [along][across]; k: finer than the rest; tile: said again so many times along
        G = np.asarray(G, float); u = np.linalg.norm(np.diff(G, axis=0), axis=2).mean(1).sum(); v = np.linalg.norm(np.diff(G, axis=1), axis=2).mean(0).sum(); s.pat.append(dict(G=G, mat=mat, w=u / tile, h=v, surf=surf, k=k, tile=tile, mid=mid)); return s
    def quad(s, a, b, c, d, mat, **k): return s.patch([[a, d], [b, c]], mat, **k)      # a to b along, a to d across
    def box(s, x0, y0, z0, x1, y1, z1, mat, skip='', mats={}, **k):
        F = dict(n=((x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)), s=((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)), e=((x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)), w=((x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)), t=((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)), b=((x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0)))
        for q, f in F.items():
            if q not in skip: s.quad(*f, mats.get(q, mat), **k)
        return s
    def tube(s, path, r, mat, n=8, closed=False, glow=None, reach=7., **k):
        P = np.asarray(path, float); D = np.gradient(P, axis=0) if not closed else np.roll(P, -1, 0) - np.roll(P, 1, 0); D /= np.linalg.norm(D, axis=1, keepdims=True); up = np.where(np.abs(D[:, 2:3]) > .9, A3(1, 0, 0), A3(0, 0, 1)); X = np.cross(D, up); X /= np.linalg.norm(X, axis=1, keepdims=True); Y = np.cross(X, D)
        G = [[p + r * (x * math.cos(a) + y * math.sin(a)) for a in np.linspace(0, 2 * Pi, n + 1)] for p, x, y in zip(P, X, Y)]
        if closed: G.append(G[0])
        if glow is not None: s.lamp(np.vstack([P, P[:1]]) if closed else P, glow, reach)
        return s.patch(G, mat, **k)
    def lamp(s, path, c, reach=7.):
        P = np.asarray(path, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = max(2, int(L[-1] / 2.5)); t = np.linspace(0, L[-1], n); s.tubes.append((np.stack([np.interp(t, L, P[:, i]) for i in range(3)], 1), A3(*c) * L[-1] / n, reach))
    def lathe(s, prof, c, mat, n=24, **k):                           # (radius, height) round a standing axis
        a = np.linspace(0, 2 * Pi, n + 1); return s.patch([[(c[0] + r * math.cos(t), c[1] + r * math.sin(t), c[2] + z) for r, z in prof] for t in a], mat, **k)
    def pack(s):
        lo, hi = .5, 60.
        def tryit(d):
            R = []; pad = 3
            for i, p in enumerate(s.pat): R.append((max(2, int(math.ceil(p['h'] * d * p['k']))), max(2, int(math.ceil(p['w'] * d * p['k']))), i))
            R = [(min(h, s.size - 2 * pad), min(w, s.size - 2 * pad), i) for h, w, i in R]; R.sort(reverse=True); x = y = 0; row = 0; o = {}
            for h, w, i in R:
                if x + w + 2 * pad > s.size: y += row; x = 0; row = 0
                if y + h + 2 * pad > s.size: return None
                o[i] = (x + pad, y + pad, w, h); x += w + 2 * pad; row = max(row, h + 2 * pad)
            return o
        best = None
        for _ in range(22):
            m = (lo + hi) / 2; o = tryit(m)
            if o: best, lo = o, m
            else: hi = m
        s.at = best; s.dens = lo; return best
    def paint(s, tubes=None, gain=1.):
        """the picture, the light in it, and what the tubes throw"""
        N = s.size; pic = np.zeros((N, N, 3), np.float32); gl = np.zeros((N, N), np.float32); sp = pic.copy(); on = np.zeros((N, N), bool); at = s.at; tubes = s.tubes if tubes is None else tubes
        for i, p in enumerate(s.pat):
            x, y, w, h = at[i]; G = p['G']; nu, nv = G.shape[:2]; fu = (np.arange(w) + .5) / w * (nu - 1) / p['tile']; fv = (np.arange(h) + .5) / h * (nv - 1); iu, iv = np.minimum(fu.astype(int), nu - 2), np.minimum(fv.astype(int), nv - 2); a, b = (fu - iu)[None, :, None], (fv - iv)[:, None, None]
            g = lambda du, dv: G[(iu + du)[None, :], (iv + dv)[:, None]]
            P = (g(0, 0) * (1 - a) + g(1, 0) * a) * (1 - b) + (g(0, 1) * (1 - a) + g(1, 1) * a) * b; Du = (g(1, 0) - g(0, 0)) * (1 - b) + (g(1, 1) - g(0, 1)) * b; Dv = (g(0, 1) - g(0, 0)) * (1 - a) + (g(1, 1) - g(1, 0)) * a
            Nn = np.cross(Du, Dv); Nn /= np.linalg.norm(Nn, axis=2, keepdims=True) + 1e-9
            U, V = np.meshgrid((np.arange(w) + .5) / w * p['w'], (np.arange(h) + .5) / h * p['h']); col, em = p['mat'](P, U, V, p['w'], p['h'])
            up = Nn[..., 2:3] * .5 + .5; lit = s.amb * (.55 + .45 * up) + s.key * np.clip(Nn[..., 2:3], 0, 1)
            if s.dark is not None: lit = lit * s.dark(P, Nn)[..., None]
            acc = np.zeros((h, w, 3))
            for J, c, R in tubes:
                for k0 in range(0, len(J), 32):
                    q = J[k0:k0 + 32]; d = q[:, None, None] - P[None]; l = np.sqrt((d * d).sum(3)) + .3; hh = np.clip((d * Nn[None]).sum(3) / l * .8 + .2, 0, 1); acc += (hh * np.exp(-l / R) / np.maximum(l, 1.5)).sum(0)[..., None] * c
            E = em[..., None]; pad = 3; ys, xs = np.clip(np.arange(-pad, h + pad), 0, h - 1), np.clip(np.arange(-pad, w + pad), 0, w - 1); S = (slice(y - pad, y + h + pad), slice(x - pad, x + w + pad)); J_ = np.ix_(ys, xs)
            pic[S] = np.clip(np.where(E > .5, col, col * lit * 1.25), 0, 1)[J_]; gl[S] = em[J_]; sp[S] = (np.clip(1 - np.exp(-acc * .85 * gain), 0, 1) * (1 - E))[J_]
        return pic, gl, sp
    def uvs(s):
        out = {}
        for i, p in enumerate(s.pat):
            x, y, w, h = s.at[i]; G = p['G']; nu, nv = G.shape[:2]; V, U, T, NN = out.setdefault(p['surf'], ([], [], [], [])); span = (nu - 1) // p['tile'] if p['tile'] > 1 else nu - 1
            for r in range(p['tile']):
                base = sum(len(q) for q in V); g = G[r * span:r * span + span + 1]; n = np.cross(np.gradient(g, axis=0), np.gradient(g, axis=1)); n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9; m = g.shape[0]
                V.append(g.reshape(-1, 3)); NN.append(n.reshape(-1, 3)); a = np.linspace(0, 1, m)[:, None] * np.ones((1, nv)); b = np.linspace(0, 1, nv)[None] * np.ones((m, 1)); U.append(np.stack([(x + a * w) / s.size, (y + b * h) / s.size], -1).reshape(-1, 2))
                for j in range(m - 1):
                    for k in range(nv - 1): o = base + j * nv + k; T += [(o, o + 1, o + nv), (o + 1, o + nv + 1, o + nv)]
        return {k: (np.concatenate(v[0]), np.concatenate(v[1]), np.array(v[2]), np.concatenate(v[3])) for k, v in sorted(out.items())}
    def write(s, name=None):
        S = []; 
        for k, (v, u, t, n) in s.uvs().items(): S.append(('s%d' % k, v * (1, 1, s.st), n, t, u))
        md3(os.path.join(OUT, (name or s.name) + '.md3'), name or s.name, S); return sum(len(q[3]) for q in S)


def md3(path, name, surfs):
    blobs = []
    for sn, v, n, t, u in surfs:
        assert len(v) < 4096 and len(t) < 8192, (name, len(v), len(t)); assert np.abs(v).max() < 511, name
        rec = np.zeros(len(v), np.dtype([('p', '<i2', 3), ('n', '<u2')])); rec['p'] = np.round(v * 64); la = (np.arctan2(n[:, 1], n[:, 0]) * 255 / (2 * Pi)).astype(int) & 255; lo = (np.arccos(np.clip(n[:, 2], -1, 1)) * 255 / (2 * Pi)).astype(int) & 255; rec['n'] = la << 8 | lo
        T_, S_, U_, V_ = np.asarray(t, '<i4').tobytes(), struct.pack('<64si', sn.encode(), 0), np.asarray(u, '<f4').tobytes(), rec.tobytes(); a = 108; b = a + len(S_); c = b + len(T_); d = c + len(U_); e = d + len(V_); blobs.append(struct.pack('<4s64s10i', b'IDP3', sn.encode(), 0, 1, 1, len(v), len(t), b, a, c, d, e) + S_ + T_ + U_ + V_)
    P = np.concatenate([q[1] for q in surfs]); fr = struct.pack('<3f3f3ff16s', *P.min(0), *P.max(0), 0, 0, 0, float(np.linalg.norm(np.abs(P).max(0))), b'f')
    open(path, 'wb').write(struct.pack('<4si64s9i', b'IDP3', 15, name.encode(), 0, 1, 0, len(blobs), 0, 108, 108 + len(fr), 108 + len(fr), 108 + len(fr) + sum(map(len, blobs))) + fr + b''.join(blobs))


NEON = []                                                        # skins the neon shader lights
srgb = lambda a: Image.fromarray((np.clip(a, 0, 1) ** (1 / 1.0) * 255 + .5).astype(np.uint8))
def skin(name, pic, gl=None, sp=None, q=88):
    tone = np.clip(pic, 0, 1) ** .62                                # painted in light, shown in the eye's steps
    srgb(tone).save(os.path.join(OUT, name + '.jpg'), quality=q)
    if gl is None: return
    m = np.zeros(gl.shape + (3,), np.float32); m[..., 0] = gl; m[..., 1] = .30; srgb(m).resize((max(32, gl.shape[1] // 2),) * 2, Image.BOX).save(os.path.join(OUT, name + '_glow.png'), optimize=True)
    srgb(np.clip(sp, 0, 1) ** .75).resize((max(32, gl.shape[1] // 2),) * 2, Image.BOX).save(os.path.join(OUT, name + '_spill.jpg'), quality=86); NEON.append(name)


# ---------------------------------------------------------------------------------------- BOWLING
OT = np.asarray(Image.open(os.path.join(HERE, 'otex', 'OWOODE14.png')).convert('RGB'), float) / 255
def otex(x, y):                                                   # a dot of it, between its own dots, round and round
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = (x - x0)[..., None], (y - y0)[..., None]; H, W = OT.shape[:2]; g = lambda a, b: OT[(y0 + b) % H, (x0 + a) % W]
    return (g(0, 0) * (1 - fx) + g(1, 0) * fx) * (1 - fy) + (g(0, 1) * (1 - fx) + g(1, 1) * fx) * fy
def boards(p, u, v, w, h):                                        # one stretch of the lane: 39 strips, long and thin, end to end; u along it
    B = 36 / 39.; j = np.clip((v / B).astype(int), 0, 38); r = np.random.RandomState(4); off = r.rand(39) * w; n_ = r.randint(1, 3, 39); seg = ((u + off[j]) % w / (w / n_[j])).astype(int); tone = r.uniform(.74, 1.12, (39, 4))[j, seg]; warm = r.uniform(-.10, .10, (39, 4))[j, seg]
    ang = u / w * 2 * Pi; q = np.stack([np.cos(ang) * 2.2 + seg * 3.1, np.sin(ang) * 2.2 + j * 1.7, v * 3.2], -1); g = fbm(q, .62); fine = vn(np.stack([np.cos(ang) * 14, np.sin(ang) * 14 + j, v * 16], -1), 1.)
    c = np.stack([.40 * (1 + warm), .235 * np.ones(u.shape), .118 * (1 - warm)], -1) * (tone * (.62 + .55 * g + .16 * fine))[..., None]
    pick = np.array([12, 35, 58, 81, 104, 127, 150, 173, 196, 219, 242])[(j * 7 + seg * 3) % 11] - 7 + (j * 5 % 7); o = otex(pick + (v % B) / B * 9, (u / w * max(1, round(w / 24)) + off[j] / w) % 1e4 * 128)
    c = o * A3(1.0, .93, .84) * (tone * (.78 + .30 * g + .14 * fine))[..., None] * 1.22
    joint = np.minimum(v % B, B - v % B); c = c * (1 - .55 * np.exp(-joint / .05))[..., None]; e = ((u + off[j]) % w) % (w / n_[j]); c = c * (1 - .55 * (e < .25))[..., None]
    q2 = np.stack([np.cos(ang) * 9, np.sin(ang) * 9, v * .5], -1); heel = sm(.60, .78, fbm(q2 + 7, 2.1)); oil = sm(.35, .8, vn(np.stack([np.cos(ang) * 4, np.sin(ang) * 4, v * .16], -1), 1.)); return c * (1 - .30 * heel)[..., None] * (.80 + .28 * oil)[..., None], np.zeros(u.shape)
def inlay(c):                                                   # let into the boards: its paint worn by thirty years of balls
    c = A3(*c)
    def f(p, u, v, w, h): g = fbm(p, 1.1); return c * (.55 + .5 * g)[..., None] * (1 - .5 * sm(.55, .8, fbm(p + 9, .8)))[..., None], np.zeros(u.shape)
    return f
def gutter(p, u, v, w, h):
    n = fbm(np.stack([np.cos(u / w * 2 * Pi) * 5, np.sin(u / w * 2 * Pi) * 5, v], -1), 2.2); d = np.abs(v / h - .5) * 2; return A3(.046, .045, .056) * (.45 + .9 * n)[..., None] * (.55 + .6 * d ** 2)[..., None] + (np.exp(-((v / h - .5) / .10) ** 2) * .035 * n)[..., None], np.zeros(u.shape)
def lane():
    k = Kit('bowllane', 1024, amb=(.62, .60, .66), key=(.40, .38, .36)); y0, y1 = FOUL - MID, 1064 - MID; L = y1 - y0; n = 4; ys = np.linspace(y0, y1, n + 1)
    k.patch([[(-18, y, LTOP), (18, y, LTOP)] for y in ys], boards, tile=n, k=2.2)
    a = np.linspace(-Pi, 0, 9); g = [(22 + 4.0 * math.cos(t), 2.35 + 2.0 * math.sin(t)) for t in a]
    for s in (-1, 1): k.patch([[(s * x, y, z) for x, z in g] for y in ys], gutter, tile=n, k=1.1)
    for s in (-1, 1): k.patch([[(s * 26, y, 3.2), (s * 25.5, y, 3.2), (s * 25.5, y, 2.2)] for y in ys], walnut, tile=n, k=1.0)
    for i in range(7):                                              # the arrows, 15 feet out and more toward the middle; the dots, seven feet out
        x = (i - 3) * 4.62; y = y0 + 150 + (3 - abs(i - 3)) * 11; c = (.12, .95, .85) if i % 2 else (1.0, .14, .36); z = LTOP + .07; G = [[(x - 1.0 + 1.0 * t, y + 6 * t, z), (x + 1.0 - 1.0 * t, y + 6 * t, z)] for t in (0, .5, .98)]; k.patch(G, inlay(c), k=1.4)
    for i in range(10):
        x = (abs(i - 4.5) + 1.2) * 2.55 * (1 if i > 4 else -1); y = y0 + 72; a_ = np.linspace(0, 2 * Pi, 13); k.patch([[(x, y, LTOP + .07), (x + .42 * math.cos(t), y + .42 * math.sin(t), LTOP + .07)] for t in a_], inlay((.95, .72, .38)), k=1.5)
    k.patch([[(x, y0 + 1.1, LTOP + .06), (x, y0, LTOP + .06)] for x in (-18, 18)], inlay((.03, .025, .025)), k=.8)
    k.pack(); pic, gl, sp = k.paint([]); skin('bowllane', pic); skin('bowllaneoff', pic * .30); return k.write()
def tubes_of(name, path_sets, r, hues, n=6, extra=None):          # tubes alone: one small picture for each color
    k = Kit(name, 64)
    for p, tile in path_sets: k.tube(p, r, light((1, 1, 1)), n, tile=tile)
    if extra: extra(k)
    k.at = {i: (4, 4, 56, 56) for i in range(len(k.pat))}; return k.write()
def tubeskins():
    Y, X = np.mgrid[0:64, 0:64]; 
    for nm, c in (('vio', VIO), ('cya', CYA), ('pnk', PNK), ('amb', AMB), ('red', RED)):
        pic = np.clip(c * .9 + .25 * np.exp(-((Y - 22) / 12.) ** 2)[..., None], 0, 1); pic = pic ** 1.2; skin('ltube_' + nm, pic, np.ones((64, 64), np.float32), pic * 0, 95)
    skin('ltube_off', np.ones((64, 64, 3)) * A3(.045, .043, .055) + .03 * np.exp(-((Y - 22) / 9.) ** 2)[..., None])
def lanetubes():
    y0, y1 = FOUL - MID + 4, PINS - 14 - MID; return tubes_of('bowltubes', [([(s * 18.45, y, LTOP + .12) for y in np.linspace(y0, y1, 13)], 12) for s in (-1, 1)], .30, None)


HX0, HX1 = 858 - 978., 1098 - 978.                               # the house over the pins, from the return's middle
def house():
    """the mask over all four pits with its line of light, the blocks between the pits, the foul line's own light, and the return's tunnel between the lanes"""
    k = Kit('bowlhouse', 1024, amb=(.42, .40, .50), key=(.25, .24, .26)); Y = lambda y: y - MID; ym = Y(1021)
    def panels(p, u, v, w, h):                                       # dark steel in sheets, screwed on, run down with dirt
        c, e = steel(p, u, v, w, h); s = np.minimum(u % 40, 40 - u % 40); t = np.minimum((v + 6) % 43, 43 - (v + 6) % 43); c = c * (1 - .75 * np.exp(-s / .22))[..., None] * (1 - .7 * np.exp(-t / .22))[..., None]; a, b = (u % 40) - 20, ((v + 6) % 43) - 21.5; a, b = np.abs(np.abs(a) - 17.5), np.abs(np.abs(b) - 19)
        d = np.hypot(a, b); c = c + (np.exp(-(d / .55) ** 4) * .07)[..., None]; run = fbm(np.stack([u * .9, v * .05, u * 0], -1), 1.); rust = sm(.52, .8, run) * sm(h, 0, v); return mixc(c, A3(.055, .028, .014), rust * .55), e
    k.quad((HX0, ym, ZF), (HX1, ym, ZF), (HX1, ym, 120), (HX0, ym, 120), panels, k=1.25); k.quad((HX0, ym, 120), (HX1, ym, 120), (HX1, Y(1080), 120), (HX0, Y(1080), 120), black, k=.3)
    for x, f in ((HX0, 1), (HX1, -1)): q = [(x, ym, 0), (x, Y(1080), 0), (x, Y(1080), 120), (x, ym, 120)]; k.quad(*(q if f < 0 else [q[1], q[0], q[3], q[2]]), steel, k=.5)
    k.box(HX0, ym - 1.6, ZF - .4, HX1, ym, ZF + 2.4, black, skip='n', k=.8)                                 # the lip the tube sits in
    pink = np.linspace(HX0 + .6, HX1 - .6, 17); k.tube([(x, ym - 1.9, ZF + .5) for x in pink], .55, light(PNK), 8, glow=PNK * 1.6, reach=15., k=.5)
    k.box(-16, ym, 0, 16, ym + 2, ZF, steel, skip='ntb', k=1.0)                                              # between the pairs
    # the foul line: a sill the height of the boards, a red tube along it
    fy = Y(FOUL); k.quad((HX0, fy - 2.4, 0), (HX1, fy - 2.4, 0), (HX1, fy - 1.2, LTOP), (HX0, fy - 1.2, LTOP), black, k=.7); k.quad((HX0, fy - 1.2, LTOP), (HX1, fy - 1.2, LTOP), (HX1, fy + .1, LTOP), (HX0, fy + .1, LTOP), black, k=.7)
    k.tube([(x, fy - 2.3, 1.25) for x in np.linspace(HX0, HX1, 17)], .62, light(RED), 8, glow=RED * 1.5, reach=6., k=.5)
    # between the pairs: walnut boards, and the tunnel the balls come home in
    k.quad((-16, fy, 2.0), (-16, ym, 2.0), (-8, ym, 2.0), (-8, fy, 2.0), walnut, k=.55); k.quad((8, fy, 2.0), (8, ym, 2.0), (16, ym, 2.0), (16, fy, 2.0), walnut, k=.55)
    a = np.linspace(0, Pi, 9); k.patch([[(-8 * math.cos(t), y, 2.0 + 4.6 * math.sin(t) ** .7) for t in a] for y in np.linspace(fy, ym, 7)], steel, k=.6)
    for s in (-1, 1): k.quad((s * 16, fy, 3.2), (s * 16, ym, 3.2), (s * 15.4, ym, 2.0), (s * 15.4, fy, 2.0), walnut, k=.3)
    k.pack(); skin('bowlhouse', *k.paint(gain=1.1)); return k.write()
def pit():                                                       # one lane's: its cheeks, the curtain, the ceiling; lit from the front of its roof
    k = Kit('bowlpit', 512, amb=(.30, .28, .28), key=(.0, .0, .0)); y0, y1 = 1021 - MID, 1078 - MID
    for s in (-1, 1):
        q = [(s * 25.6, y0, 0), (s * 25.6, y1, 0), (s * 25.6, y1, ZF + 14), (s * 25.6, y0, ZF + 14)]; k.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), pale)
        k.box(min(s * 26, s * 25.4), y0 - .8, 0, max(s * 26, s * 25.4), y0, ZF, steel, skip='n')
    def curtain(p, u, v, w, h): f = np.sin(u * 1.35 + vn(p, 9.) * 2) * .5 + .5; c = A3(.050, .040, .048) * (.5 + .8 * f)[..., None]; b = fbm(p, 5.); return c * (.6 + .7 * b)[..., None] + (sm(.62, .8, fbm(p, 2.6)) * np.exp(-((v - 8) / 7) ** 2) * .05)[..., None], np.zeros(u.shape)
    k.quad((-25.6, y1, 0), (25.6, y1, 0), (25.6, y1, ZF + 14), (-25.6, y1, ZF + 14), curtain); k.quad((-25.6, y0, ZF + 14), (25.6, y0, ZF + 14), (25.6, y1, ZF + 14), (-25.6, y1, ZF + 14), black, k=.5); k.quad((-25.6, 1064 - MID, .3), (25.6, 1064 - MID, .3), (25.6, y1, .3), (-25.6, y1, .3), rubber)
    k.quad((-25.6, 1064 - MID, LTOP), (25.6, 1064 - MID, LTOP), (25.6, 1064 - MID, .3), (-25.6, 1064 - MID, .3), rubber)
    k.lamp([(x, y0 + 5, ZF + 8) for x in (-24, 24)], WARM * 3.4, 16.); k.lamp([(x, y0 + 5, ZF - 6) for x in (-12, 12)], WARM * 1.2, 20.); k.pack(); pic, gl, sp = k.paint(); skin('bowlpit', np.clip(pic + sp * (.10 + pic * 2.6), 0, 1)); skin('bowlpitoff', pic * .22); return k.write()
PIN = [(0, 0), (.86, 0), (1.02, .25), (1.30, 1.6), (1.72, 3.2), (1.98, 4.6), (2.03, 5.4), (1.90, 6.6), (1.55, 8.0), (1.15, 9.3), (.92, 10.4), (.84, 11.2), (.90, 12.0), (1.04, 12.8), (1.06, 13.4), (.92, 14.0), (.58, 14.45), (0, 14.6)]; PCM = 5.6
def pin():
    def f(p, u, v, w, h):
        z = p[..., 2] + PCM; c = np.ones(u.shape + (3,)) * A3(.80, .765, .67); g = fbm(p, 1.3); c = c * (.86 + .2 * g)[..., None]
        for a, b in ((10.15, 10.75), (11.35, 11.85)): c = np.where(((z > a) & (z < b))[..., None], A3(.52, .018, .022) * (.75 + .4 * g)[..., None], c)
        scar = sm(.60, .74, fbm(p * A3(1, 1, .55), .55)) * np.exp(-((z - 4.4) / 2.6) ** 2); c = mixc(c, A3(.13, .11, .10), scar * .65); c = mixc(c, A3(.10, .085, .07), np.exp(-z / .5) * .8); return c * (.60 + .40 * sm(0, 12, z))[..., None], np.zeros(u.shape)
    k = Kit('bowlpin', 256, amb=(.62, .60, .58), key=(.32, .30, .27), st=1.); k.lathe([(r, z - PCM) for r, z in PIN], (0, 0, 0), f, 18); k.pack(); skin('bowlpin', k.paint([])[0] * 1.3); return k.write()
def sphere(name, r, n=20, m=12):                                 # a ball: u round it, v pole to pole
    V = []; U = []; T = []
    for i in range(m + 1):
        for j in range(n + 1): a, b = 2 * Pi * j / n, Pi * i / m; V.append((r * math.sin(b) * math.cos(a), r * math.sin(b) * math.sin(a), r * math.cos(b))); U.append((j / n, i / m))
    for i in range(m):
        for j in range(n):
            o = i * (n + 1) + j; T += [(o, o + n + 1, o + 1)] if i > 0 else []; T += [(o + 1, o + n + 1, o + n + 2)] if i < m - 1 else []
    V = np.array(V); md3(os.path.join(OUT, name + '.md3'), name, [('s0', V, V / r, np.array(T), np.array(U))])
def ballpic(name, a, b, holes, seed, size=256, swirl=1.):
    H, W = size // 2 * 1, size; v, u = np.mgrid[0:H, 0:W]; th, ph = (v + .5) / H * Pi, (u + .5) / W * 2 * Pi; p = np.stack([np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)], -1) * 3.6
    q = p + (np.stack([fbm(p + seed * 9 + i * 31, 3.) for i in range(3)], -1) - .5) * 7 * swirl; f = fbm(q + seed * 5, 1.7); c = mixc(np.broadcast_to(A3(*a), p.shape), np.broadcast_to(A3(*b), p.shape), sm(.42, .64, f)); vein = np.exp(-(np.abs(fbm(q + 40, 2.2) - .5) / .02) ** 2); c = c + vein[..., None] * A3(*b) * .5
    c = c * (.86 + .2 * fbm(p, .8))[..., None]; scr = sm(.66, .74, vn(p * A3(1, 5, 1), .9)) * .10; c = c * (1 - scr)[..., None]
    if holes:
        for hx, hy, r in ((-.52, .62, .50), (.52, .62, .50), (0, -1.55, .60)): n = A3(hx, hy, math.sqrt(3.6 ** 2 - hx * hx - hy * hy)); d = np.linalg.norm(p - n, axis=-1); c = mixc(c, A3(.004, .004, .006), sm(r + .10, r - .04, d)); c = c + (np.exp(-((d - r - .06) / .06) ** 2) * .10)[..., None]
    skin(name, np.clip(c, 0, 1), q=92)
def balls():
    sphere('bowlball', 3.6); sphere('skiball', 1.5, 16, 9)
    for i, (a, b) in enumerate((((.012, .012, .03), (.05, .06, .20)), ((.30, .012, .02), (.62, .07, .05)), ((.012, .10, .22), (.05, .34, .50)), ((.16, .02, .22), (.48, .12, .55)), ((.015, .16, .045), (.10, .46, .12)))): ballpic('bowlball%d' % i, a, b, True, i + 1)
    H, W = 128, 256; ballpic('skiball', (.30, .150, .062), (.42, .235, .105), False, 9, swirl=.25)
def bar():
    k = Kit('bowlbar', 256, amb=(.6, .58, .6)); k.box(-25, -.7, 0, 25, .7, 5.4, steel, skip='nt'); k.box(-25, -.9, 0, 25, .9, .7, rubber, skip='n'); k.quad((-25, -.7, 5.4), (25, -.7, 5.4), (25, .7, 5.4), (-25, .7, 5.4), chrome); k.quad((-25, -.74, 3.0), (25, -.74, 3.0), (25, -.74, 3.7), (-25, -.74, 3.7), inlay((.42, .20, .04)))
    for s in (-1, 1): k.box(s * 23 - .7, -.5, 5.4, s * 23 + .7, .5, 24, steel, skip='tb')
    k.pack(); skin('bowlbar', k.paint([])[0]); return k.write()
def setter():
    k = Kit('bowlset', 256, amb=(.55, .53, .53)); k.box(-23, -4, 0, 23, 30, 2.0, steel, skip='')
    for r in range(4):
        for c in range(r + 1): k.lathe([(1.7, -1.5), (1.9, -1.5), (1.9, 0)], ((c - r / 2) * 10, r * 8.7, 0), rubber, 10, k=.6)
    k.pack(); skin('bowlset', k.paint([])[0]); return k.write()
def scoreboard():
    k = Kit('bowlboard', 512, amb=(.5, .48, .58)); W, H = 21., 27.
    def glass(p, u, v, w, h): g = fbm(p, 6.); s = .5 + .5 * np.cos(v * 2 * Pi / .55); c = A3(.006, .008, .030) * (.7 + .8 * g)[..., None] * (.85 + .15 * s)[..., None]; e = np.minimum(np.minimum(u, w - u), np.minimum(v, h - v)); return c + (np.exp(-e / 1.2) * .012)[..., None] * A3(.4, .5, 1), np.zeros(u.shape)
    k.box(-W, .3, 0, W, 4, H, steel, skip='s'); k.quad((-W + 1, 0, 1), (W - 1, 0, 1), (W - 1, 0, H - 1), (-W + 1, 0, H - 1), glass, k=1.0)
    for a, b, c, d in ((-W, 0, W, 1), (-W, H - 1, W, H), (-W, 1, -W + 1, H - 1), (W - 1, 1, W, H - 1)): k.box(a, -.8, b, c, .3, d, steel, skip='n', k=1.2)
    for s in (-1, 1): k.tube([(s * 14, 2, H), (s * 14, 2, H + 30), (s * 14, 2, H + 70)], .35, steel, 6, k=.4)
    k.pack(); skin('bowlboard', k.paint([])[0]); return k.write()
RACKZ = 20.                                                       # the return's top; a ball's middle on it is 3.6 higher, less a little
def ret():
    k = Kit('bowlreturn', 1024, amb=(.55, .52, .55)); y0, y1 = -29, 29                                    # its middle at y 449
    k.box(-8, y0, 1.2, 8, y1, RACKZ - 2.2, walnut, skip='tb', k=1.); k.box(-7, y0 + 1, 0, 7, y1 - 1, 1.2, black, skip='tb', k=.6)
    q = [(-9, RACKZ + .5), (-8.4, RACKZ + 1.1), (-7.4, RACKZ + .7), (-5.6, RACKZ - .7), (-3.7, RACKZ - 1.1), (-1.6, RACKZ - .6), (0, RACKZ - .1), (1.6, RACKZ - .6), (3.7, RACKZ - 1.1), (5.6, RACKZ - .7), (7.4, RACKZ + .7), (8.4, RACKZ + 1.1), (9, RACKZ + .5)]
    k.patch([[(x, y, z) for x, z in q] for y in (y0 - .6, 0, y1 - 9)], rubber, k=1.1)
    for s in (-1, 1): k.quad(*[(s * 9, y, z) for y, z in ((y0 - .6, RACKZ - 2.2), (y1, RACKZ - 2.2), (y1, RACKZ + .5), (y0 - .6, RACKZ + .5))][::s], chrome, k=.8)
    k.patch([[(x, y0 - .6, z), (x, y0 - .6, RACKZ - 2.2)] for x, z in q], chrome, k=.8); k.quad((-9, y0 - .6, RACKZ - 2.2), (9, y0 - .6, RACKZ - 2.2), (8, y0, RACKZ - 2.2), (-8, y0, RACKZ - 2.2), black, k=.4); k.box(-6, y0 - .75, RACKZ - .9, 6, y0 - .6, RACKZ + 1.9, rubber, skip='n', k=1.)
    a = np.linspace(0, Pi, 13); arch = lambda y, r, e=0: [(-(9 + e) * math.cos(t) * r, y, RACKZ - 2 + (13.5 + e) * r * math.sin(t) ** .62) for t in a]       # the hood the balls come out of
    k.patch([arch(y1 - 9, 1), arch(y1 - 3, 1), arch(y1 + 1, .93)], walnutv, k=1.); k.patch([arch(y1 - 9.3, .80), arch(y1 - 9.3, 1)], steel, k=1.); k.patch([arch(y1 - 9.2, .80), arch(y1 - 1, .74)], black, k=.6); k.patch([arch(y1 - 1.2, .76), arch(y1 - 1.2, .02)], black, k=.5); k.patch([arch(y1 + 1, .93), arch(y1 + 1, .02)], walnut, k=.7)
    k.tube(arch(y1 - 9.5, .90), .42, light(AMB), 8, glow=AMB * 1.7, reach=7., k=1.); k.box(-9, y1 - 9, 1.2, 9, y1 + 1, RACKZ - 1.9, walnut, skip='tb', k=.9)
    for s in (-1, 1): k.tube([(s * 8.3, y0 + .4, 2.0), (s * 8.3, y1 - 9.4, 2.0)], .35, light(AMB), 6, glow=AMB, reach=6., k=.5)
    k.pack(); skin('bowlreturn', *k.paint()); return k.write()


# ---------------------------------------------------------------------------------------- SKI BALL. y from the alley's front, x from its middle
SZ0, SZ1, HALF = 18., 21., 13.8                                    # the lane at its front and at the foot of the hump
BY, BZ, BT = 88., 22.5, math.radians(42)                             # the target board's foot, and how it leans
RINGS = [(0, 19.5, 12.9, AMB), (0, 19.5, 8.2, PNK), (0, 21.5, 5.9, CYA), (0, 23.6, 3.7, A3(.15, 1, .35)), (0, 33.4, 3.1, RED), (-10.4, 37.4, 2.5, AMB), (10.4, 37.4, 2.5, AMB)]; HOLES = [(0, 9.05), (0, 13.4), (0, 17.9), (0, 23.3), (0, 33.2), (-10.4, 37.4), (10.4, 37.4)]      # the places are RSQAS_SkiRun's
def ringline(i):                                                 # the 10's is no circle: it goes up along the cheeks, so what lands past the others comes down in it
    x, v, r, c = RINGS[i]; t = np.linspace(0, 2 * Pi, 41 if r > 4 else 25); n = [(-1., 0.)] + [(math.cos(a), math.sin(a)) for a in np.linspace(Pi, 2 * Pi, 25)] + [(1., 0.)]
    return [(x + r * a, v + r * b + (21.8 if k in (0, len(n) - 1) else 0), a, b) for k, (a, b) in enumerate(n)] if i == 0 else [(x + r * math.cos(a), v + r * math.sin(a), math.cos(a), math.sin(a)) for a in t]
def on(x, v, up=0.): return (x, BY + v * math.cos(BT) - up * math.sin(BT), BZ + v * math.sin(BT) + up * math.cos(BT))
def hump(y): t = y - 76; return SZ0 + (SZ1 - SZ0) * (y - 6) / 70 if t < 0 else SZ1 + .0429 * t + 0.0848 * t * t
def ski():
    k = Kit('ski', 1024, amb=(.50, .47, .55)); W = HALF; o = W + 2.4; steps = [6, 30, 54, 76, 78, 80, 82, 84]
    def wood(p, u, v, w, h): c, e = boards(p, (p[..., 1]) % 72, (v / h) * 36, 72, 36); return c, e
    k.patch([[(-W, y, hump(y)), (W, y, hump(y))] for y in steps], wood, k=1.15); k.quad((-W, 84, hump(84)), (W, 84, hump(84)), (W, 85, 14), (-W, 85, 14), black, k=.5); k.quad((-W, 84, 14), (W, 84, 14), (W, 90, 14), (-W, 90, 14), black, k=.4)
    # the trough across its front, nine balls long
    tr = [(-.2, SZ0 + .6), (.3, SZ0 + .9), (.9, SZ0 + .5), (1.5, 16.2), (2.6, 15.55), (3.7, 15.55), (4.8, 16.2), (5.6, SZ0 - .5), (6, SZ0)]; k.patch([[(x, y, z) for y, z in tr] for x in (-W, W)], rubber, k=1.1)
    def front(p, u, v, w, h): c, e = walnut(p, u, v, w, h); q = np.minimum(np.minimum(u - 2, w - 2 - u), np.minimum(v - 2, h - 2 - v)); return c * (1 - .6 * np.exp(-(q / .16) ** 2))[..., None] * (.75 + .25 * sm(0, 9, v))[..., None], e
    k.quad((-W, -.2, 0), (W, -.2, 0), (W, -.2, SZ0 + .6), (-W, -.2, SZ0 + .6), front, k=.9)
    prof = [(0, 0), (0, 27), (84, 27), (86, 30), (92, 88), (121, 88), (121, 0)]                             # the cheeks: low by the lane, high by the board
    for s in (-1, 1):
        for x, inner in ((s * W, 1), (s * o, 0)):                                                         # their faces, in three pieces
            for (a, b, c, d) in (((0, 0), (84, 0), (84, 27), (0, 27)), ((84, 0), (121, 0), (121, 30), (84, 28)), ((85, 29), (121, 30), (121, 88), (91.6, 88))): q = [(x, *p) for p in (a, b, c, d)]; k.quad(*(q if (s > 0) != bool(inner) else [q[1], q[0], q[3], q[2]]), walnut, k=.62 if inner else .30)
        e = [(0, 0), (0, 27), (84, 27), (86, 30), (91.6, 88)]; k.patch([[(s * W, y, z), (s * o, y, z)] for y, z in e], walnutv, k=.8)
    def deck(p, u, v, w, h):
        c = A3(.040, .032, .062) * (.6 + .7 * fbm(p, 5.))[..., None]; x, y = u - W, v
        for hx, hy in HOLES: d = np.hypot(x - hx, y - hy); c = c * sm(1.78, 1.98, d)[..., None] + (np.exp(-((d - 2.02) / .12) ** 2) * .06)[..., None]
        return c * (1 - .4 * sm(.6, .8, fbm(p + 5, 1.9)))[..., None], np.zeros(u.shape)
    k.quad(on(-W, 0), on(W, 0), on(W, 42), on(-W, 42), deck, k=1.5); k.quad(on(-W, 42), on(W, 42), (W, 121, 70), (-W, 121, 70), black, k=.4)
    k.box(-o, 92, 66, o, 121, 88, walnut, skip='bnsew', k=.5); k.quad((-o, 91.6, 88), (o, 91.6, 88), (o, 91.2, 90), (-o, 91.2, 90), steel, k=.6); k.quad((-o, 91.2, 90), (o, 91.2, 90), (o, 121, 90), (-o, 121, 90), black, k=.3)
    k.quad((-W, 91.4, 67), (W, 91.4, 67), (W, 91.4, 88), (-W, 91.4, 88), steel, k=.8); k.quad((-W, 91.4, 67), (W, 91.4, 67), (W, 121, 67), (-W, 121, 67), black, k=.3)
    k.pack(); n = k.write()
    rl = [([on(x, v, 1.6) for x, v, _, _ in ringline(i)], RINGS[i][3]) for i in range(7)]
    for i, hue in enumerate((CYA, PNK, AMB)):
        k.tubes = []
        for s in (-1, 1): k.lamp([(s * (W + 1.2), 8, 27.6), (s * (W + 1.2), 84, 27.6)], hue * 1.25, 6.5)
        for p, c in rl: k.lamp(p, c * .55, 3.4)
        k.lamp([(-11, 90.4, 78), (11, 90.4, 78)], hue * 1.6, 13.); k.lamp([(-11, 100, 66), (11, 100, 66)], hue * 1.2, 15.); skin('ski%d' % i, *k.paint(gain=.95))
    k.tubes = []; skin('skioff', k.paint()[0] * .42); return n
def skitubes():
    def extra(k): k.quad((-12.2, 91.0, 69.6), (12.2, 91.0, 69.6), (12.2, 91.0, 85.6), (-12.2, 91.0, 85.6), light((1, 1, 1)))
    return tubes_of('skitubes', [([(s * (HALF + 1.2), y, 27.55) for y in np.linspace(8, 84, 4)], 3) for s in (-1, 1)], .55, None, 8, extra)
def skirings():
    k = Kit('skirings', 256)
    for i in range(7): k.patch([[on(x - a * q, v - b * q, u) for q, u in ((0, 0), (0, 2.2), (.3, 2.5), (.6, 2.2), (.6, 0))] for x, v, a, b in ringline(i)], light(RINGS[i][3], .35))
    k.pack(); pic, gl, sp = k.paint([]); skin('skirings', pic, gl, sp); skin('skiringsoff', pic * .10 + .01); return k.write()
def button():
    k = Kit('skibutton', 64, amb=(.7, .7, .7)); k.lathe([(1.15, 0), (1.15, .7), (.95, .95), (0, 1.0)], (0, 0, 0), light(RED, .3), 16); k.pack(); pic, gl, sp = k.paint([]); skin('skibutton', pic, gl, sp); skin('skibuttonoff', pic * .10); n = k.write()
    k = Kit('skicollar', 64, amb=(.7, .7, .7)); k.lathe([(1.75, 0), (1.75, .35), (1.3, .45), (1.3, 0)], (0, 0, 0), chrome, 16); k.pack(); skin('skicollar', k.paint([])[0]); return n + k.write()


# ---- the digits: lamps in rows of five by seven over the lanes; solid black ones on the ski ball boards' light
DOTS = {'0': '01110 10001 10011 10101 11001 10001 01110', '1': '00100 01100 00100 00100 00100 00100 01110', '2': '01110 10001 00001 00110 01000 10000 11111', '3': '01110 10001 00001 00110 00001 10001 01110', '4': '00010 00110 01010 10010 11111 00010 00010', '5': '11111 10000 11110 00001 00001 10001 01110', '6': '00110 01000 10000 11110 10001 10001 01110', '7': '11111 00001 00010 00100 01000 01000 01000', '8': '01110 10001 10001 01110 10001 10001 01110', '9': '01110 10001 10001 01111 00001 00010 01100', 'x': '10001 10001 01010 00100 01010 10001 10001', 's': '00001 00001 00010 00100 01000 10000 10000', 'd': '00000 00000 00000 01110 00000 00000 00000'}
def digits():
    os.makedirs(PICS, exist_ok=True); C = 14
    def disc(px, r0, c0, c1): Y, X = np.mgrid[0:px, 0:px] + .5; d = np.hypot(X - px / 2, Y - px / 2) / (px / 2); a = sm(1, .86, d / r0) + .0; t = np.exp(-(d / r0 * 1.15) ** 2); return np.concatenate([np.clip(mixc(np.broadcast_to(A3(*c0), (px, px, 3)), np.broadcast_to(A3(*c1), (px, px, 3)), t), 0, 1), a[..., None]], -1)
    lampdot = disc(C, .92, (1, .50, .10), (1, .93, .66))
    for ch, rows in DOTS.items():
        im = np.zeros((7 * C, 5 * C, 4))
        for j, r in enumerate(rows.split()):
            for i, b in enumerate(r):
                if b == '1': im[j * C:(j + 1) * C, i * C:(i + 1) * C] = lampdot
        im[..., :3] = np.where(im[..., 3:] > 0, im[..., :3], A3(1, .6, .2)); srgb(im).save(os.path.join(PICS, 'RQLA%s.png' % ch.upper()), optimize=True)
        if ch.isdigit():
            w, h = 56, 88; s = Image.new('L', (w * 4, h * 4), 0); d = ImageDraw.Draw(s); q = w / 5 * 4
            for j, r in enumerate(rows.split()):
                for i, b in enumerate(r):
                    if b != '1': continue
                    y = h * 4 / 7; d.rounded_rectangle((i * q, j * y, i * q + q, j * y + y), 6, fill=255)
                    for di, dj in ((1, 1), (-1, 1)):                 # what meets at a corner runs together
                        rr = rows.split()
                        if 0 <= i + di < 5 and j + dj < 7 and rr[j + dj][i + di] == '1' and rr[j][i + di] == '0' and rr[j + dj][i] == '0': d.polygon([(i * q + q * (di > 0), j * y + y * .45), (i * q + q / 2, j * y + y), ((i + di) * q + q * (di < 0), (j + 1) * y + y * .55), ((i + di) * q + q / 2, (j + 1) * y)], fill=255)
            s = s.filter(ImageFilter.GaussianBlur(5)).point(lambda v: 255 if v > 128 else 0).resize((w, h), Image.LANCZOS); im = np.zeros((h, w, 4)); im[..., :3] = A3(.05, .015, .05); im[..., 3] = np.asarray(s) / 255.; srgb(im).save(os.path.join(PICS, 'RQLD%s.png' % ch), optimize=True)
    srgb(disc(40, .96, (1, .62, .20), (1, .97, .82))).save(os.path.join(PICS, 'RQLP1.png'), optimize=True); srgb(disc(40, .96, (.10, .06, .20), (.24, .16, .42))).save(os.path.join(PICS, 'RQLP0.png'), optimize=True)


# ---- the lumps
def lumps():
    def model(cls, md, frames, tip=False, on='models/rsqas'):
        o = []
        for i, s in enumerate(frames): o += ['Model %s' % cls, '{', '\tPath "%s"' % on, '\tModel 0 "%s.md3"' % md, '\tSkin 0 "%s.jpg"' % s] + (['\tUSEACTORPITCH', '\tUSEACTORROLL', '\tCORRECTPIXELSTRETCH'] if tip else []) + ['\tDONTCULLBACKFACES', '\tFrameIndex BAL1 %s 0 0' % chr(65 + i), '}']
        return o
    L = ['// Written by tools/arcade/forge/lanes.py: bowling and ski ball (zscript/rsqas/bowling.zs, skiball.zs)']; T = ['ltube_vio', 'ltube_cya', 'ltube_pnk', 'ltube_amb', 'ltube_off']
    L += model('RSQAS_BowlBed', 'bowllane', ['bowllane', 'bowllaneoff']) + model('RSQAS_BowlTubes', 'bowltubes', T) + model('RSQAS_BowlHouse', 'bowlhouse', ['bowlhouse']) + model('RSQAS_BowlPit', 'bowlpit', ['bowlpit', 'bowlpitoff']) + model('RSQAS_BowlPin', 'bowlpin', ['bowlpin'], True) + model('RSQAS_BowlBall', 'bowlball', ['bowlball%d' % i for i in range(5)], True) + model('RSQAS_BowlBar', 'bowlbar', ['bowlbar']) + model('RSQAS_BowlSetter', 'bowlset', ['bowlset']) + model('RSQAS_BowlBoard', 'bowlboard', ['bowlboard']) + model('RSQAS_BowlReturn', 'bowlreturn', ['bowlreturn'])
    L += model('RSQAS_SkiBed', 'ski', ['ski0', 'ski1', 'ski2', 'skioff']) + model('RSQAS_SkiTubes', 'skitubes', ['ltube_cya', 'ltube_pnk', 'ltube_amb', 'ltube_off']) + model('RSQAS_SkiRings', 'skirings', ['skirings', 'skiringsoff']) + model('RSQAS_SkiBall', 'skiball', ['skiball'], True) + model('RSQAS_SkiButton', 'skibutton', ['skibutton', 'skibuttonoff']) + model('RSQAS_SkiCollar', 'skicollar', ['skicollar'])
    open(os.path.join(MOD, 'MODELDEF.lanes'), 'w').write('\n'.join(L) + '\n')
    G = ['// Written by tools/arcade/forge/lanes.py. The tubes and what they light (shaders/rsqas/neon.fp), the boards under their varnish (lane.fp), the balls\' polish (laneball.fp).']
    for f in sorted(os.listdir(OUT)):
        if f.endswith('_spill.jpg') and f.split('_spill')[0] in LIT: k = f[:-10]; G.append('HardwareShader Texture "models/rsqas/%s.jpg" { Shader "shaders/rsqas/neon.fp" Texture "glowmask" "models/rsqas/%s_glow.png" Texture "spill" "models/rsqas/%s_spill.jpg" }' % (k, k, k))
    G += ['HardwareShader Texture "models/rsqas/bowllane.jpg" { Shader "shaders/rsqas/lane.fp" }'] + ['HardwareShader Texture "models/rsqas/%s.jpg" { Shader "shaders/rsqas/laneball.fp" }' % b for b in ['bowlball%d' % i for i in range(5)] + ['skiball']]
    open(os.path.join(MOD, 'GLDEFS.lanes'), 'w').write('\n'.join(G) + '\n')
LIT = ['ltube_vio', 'ltube_cya', 'ltube_pnk', 'ltube_amb', 'ltube_red', 'bowlhouse', 'bowlreturn', 'ski0', 'ski1', 'ski2', 'skirings', 'skibutton']
ALL = dict(lane=lane, tubes=tubeskins, lanetubes=lanetubes, house=house, pit=pit, pin=pin, balls=balls, bar=bar, setter=setter, board=scoreboard, ret=ret, ski=ski, skitubes=skitubes, skirings=skirings, button=button, digits=digits)


if __name__ == '__main__':
    for n in sys.argv[1:] or ALL: print(n, ALL[n](), flush=True)
    lumps()
