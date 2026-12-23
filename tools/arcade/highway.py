#!/usr/bin/env python3
"""TOOL ONLY. WHAT IS OUTSIDE THE LOUNGE'S WINDOW, and the lamps that hang out of the dark (owner 2026-12-23 12:52: "a window looking out over a neon highway ... light
spilling in at different iems of the day"; 13:09: "use my voxel cars from my Highway 95 repo, check credits"). The map: room_lounge.py. The script: zscript/rsqas/window.zs.
    python3 highway.py cars <folder with the .kvx>     models/rsqas/road/car_*.md3 and .png, MODELDEF.road
    python3 highway.py rest                            the road, the lamps, the sky's bowl, the light on the floor, the glows
THE CARS are NerdKoopa's, Voxel Vehicles Pack 1.0 (credits/vvpck1.0.txt), voxel for voxel. The engine makes every voxel's every side a face of its own, 28,000 to 110,000 a car
and two eyes; so here only the sides that can be seen from outside are kept, those that lie level are joined, and their colors go on a picture. Highway 95's cars have
their glass out (for the gunmen): it is put back, dark."""
import math, os, struct, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from bake_marine import write_md3
MOD = os.path.normpath(os.path.join(HERE, '..', '..', 'ArcadeSystems')); OUT = os.path.join(MOD, 'models', 'rsqas', 'road')
SCALE, TALL = 1.12, 1.12 / 1.2                          # map units to a voxel, across and up (the engine draws heights 1.2 times taller)
# kind: the shape's model, its skins (LW?? of Highway 95), rows from the roof down to the window sill (0: no glass to put back)
KINDS = [('sedan', ['C1', 'C2', 'C3', 'C4'], 15), ('modern', ['S1', 'S2', 'S3', 'S4'], 20), ('sport', ['P1', 'P2', 'P3'], 17), ('wagon', ['W1', 'W2'], 15), ('suv', ['U1', 'U2', 'U3'], 25),
         ('pickup', ['K1', 'K2', 'K3'], 18), ('van', ['V1', 'V2', 'V3'], 26), ('police', ['L1'], 24), ('police2', ['Q1'], 21), ('limo', ['X1'], 18), ('bike', ['M1', 'M2'], 0), ('semi', ['Y1', 'Y2'], 64), ('fire', ['F1'], 0)]
GLASS = (26, 30, 40)


def kvx(p):
    b = open(p, 'rb').read(); _, xs, ys, zs, xp, yp, zp = struct.unpack('<7i', b[:28]); xo = struct.unpack('<%di' % (xs + 1), b[28:32 + 4 * xs]); q = 32 + 4 * xs
    xy = np.frombuffer(b, '<u2', xs * (ys + 1), q).reshape(xs, ys + 1); pal = np.minimum(np.frombuffer(b[-768:], np.uint8).reshape(256, 3).astype(int) * 4, 255); V = np.full((xs, ys, zs), -1, int)
    for x in range(xs):
        for y in range(ys):
            i, e = 28 + xo[x] + int(xy[x, y]), 28 + xo[x] + int(xy[x, y + 1])
            while i < e: t, l = b[i], b[i + 1]; V[x, y, t:t + l] = np.frombuffer(b, np.uint8, l, i + 3); i += 3 + l
    return V, pal, xp / 256


def hull(P):
    P = sorted(map(tuple, P)); c = lambda o, a, b: (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]); r = []
    for Q in (P, P[::-1]):
        h = []
        for p in Q:
            while len(h) > 1 and c(h[-2], h[-1], p) <= 0: h.pop()
            h.append(p)
        r += h[:-1]
    return r


def glaze(V, sill):
    """the glass back in: above the sill every level cut of a cabin is round, so what is empty inside its outline is window (or cabin, which nobody sees then)"""
    S = V >= 0; X, Y, Z = V.shape; g = np.zeros_like(S); gx, gy = np.mgrid[:X, :Y]; roof = np.argwhere(S[:, :, :max(3, sill // 4)].any(2)); lo, hi = roof[:, 0].min() - 6, roof[:, 0].max() + 6     # (a mirror stands out wider than that)
    for z in range(sill):
        q = np.argwhere(S[:, :, z]); q = q[(q[:, 0] >= lo) & (q[:, 0] <= hi)]
        if len(q) < 8: continue
        h = hull(q); m = np.ones((X, Y), bool)
        for a, b in zip(h, h[1:] + h[:1]): m &= (b[0] - a[0]) * (gy - a[1]) - (b[1] - a[1]) * (gx - a[0]) >= -1e-9
        g[:, :, z] = m & ~S[:, :, z]
    return g


def mesh(V, pal, sill):
    g = glaze(V, sill) if sill else np.zeros(V.shape, bool); C = pal[np.maximum(V, 0)]; C[g] = GLASS; S = (V >= 0) | g
    P = np.pad(S, 1); out = np.zeros_like(P); out[0] = True                                             # what the air outside can reach
    while True:
        n = out.copy()
        for ax in range(3):
            for d in (1, -1): r = np.roll(n, d, ax); n |= r
        n &= ~P
        if (n == out).all(): break
        out = n
    quads = []                                                                                          # (corner, u, v, normal, pixels)
    for ax in range(3):
        for d in (1, -1):
            seen = S & np.roll(out, -d, ax)[1:-1, 1:-1, 1:-1]
            if ax == 2 and d == 1: continue                                                             # (its belly)
            shade = {0: .80, 1: .72, 2: 1.0}[ax]; o = [k for k in range(3) if k != ax]
            for l in range(V.shape[ax]):
                M = np.take(seen, l, ax).copy()
                if not M.any(): continue
                col = np.take(C, l, ax)
                for i in range(M.shape[0]):
                    j = 0
                    while j < M.shape[1]:
                        if not M[i, j]: j += 1; continue
                        j1 = j
                        while j1 < M.shape[1] and M[i, j1]: j1 += 1
                        i1 = i + 1
                        while i1 < M.shape[0] and M[i1, j:j1].all(): i1 += 1
                        M[i:i1, j:j1] = False; quads.append((ax, d, l, i, j, i1, j1, np.clip(col[i:i1, j:j1] * shade, 0, 255).astype(np.uint8))); j = j1
    return quads


def pack(quads, up=2):
    """every joined side on one picture, a dot of its own color round it"""
    order = sorted(range(len(quads)), key=lambda n: -quads[n][7].shape[0]); area = sum((q[7].shape[0] * up + 2) * (q[7].shape[1] * up + 2) for q in quads); W = 256
    while W * W < area * 1.12: W *= 2
    H = W; A = np.zeros((H * 2, W, 3), np.uint8); x = y = row = 0; at = {}
    for n in order:
        t = quads[n][7]; t = np.pad(t.repeat(up, 0).repeat(up, 1), ((1, 1), (1, 1), (0, 0)), 'edge'); h, w = t.shape[:2]
        if x + w > W: x, y, row = 0, y + row, 0
        A[y:y + h, x:x + w] = t; at[n] = (x + 1, y + 1); x += w; row = max(row, h)
    y += row; H = 256
    while H < y: H = H + 256 if H < W else H * 2
    return A[:H], at, W, H, up


def car(src, name, skins, sill, defs, frame):
    hold = None
    for s, k in enumerate(skins):
        fr = [f for f in os.listdir(src) if f.startswith('LW' + k + 'A0')][0]; V, pal, xp = kvx(os.path.join(src, fr)); quads = mesh(V, pal, sill); X, Y, Z = V.shape
        if hold is None or len(hold) != len(quads) or any(a[:7] != b[:7] for a, b in zip(hold, quads)):
            hold = quads; part = name if s == 0 else name + str(s); pic, at, W, H, up = pack(quads); P, N, UV, T = [], [], [], []; b0 = np.argwhere(V >= 0); mid = (b0.min(0) + b0.max(0) + 1) / 2; ground = b0[:, 2].max() + 1
            for n, (ax, d, l, i, j, i1, j1, t) in enumerate(quads):
                o = [q for q in range(3) if q != ax]; u, v = at[n]; e = l + (d > 0); b = len(P); no = np.zeros(3); no[ax] = d
                for a, c, uu, vv in ((i, j, 0, 0), (i1, j, 0, 1), (i1, j1, 1, 1), (i, j1, 1, 0)):
                    p = np.zeros(3); p[ax] = e; p[o[0]] = a; p[o[1]] = c; q = p - (mid[0], mid[1], ground)
                    P.append((q[1] * SCALE, -q[0] * SCALE, -q[2] * TALL)); N.append((no[1], -no[0], -no[2])); UV.append(((u + uu * (j1 - j) * up) / W, (v + vv * (i1 - i) * up) / H))   # its nose (high y) along +x: the way an actor's angle points
                T += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
            P = np.array(P, float); lo, hi = P.min(0), P.max(0); write_md3(os.path.join(OUT, 'car_%s.md3' % part), part, [(P, np.array(N, float))], [(part, np.arange(len(P)), T, np.array(UV))])
            print('%-8s %6d triangles, %4d x %3d x %3d, picture %d x %d' % (part, len(T), hi[0] - lo[0], hi[1] - lo[1], hi[2], W, H))
        else:
            pic = np.zeros((H, W, 3), np.uint8)
            for n, q in enumerate(quads): t = np.pad(q[7].repeat(up, 0).repeat(up, 1), ((1, 1), (1, 1), (0, 0)), 'edge'); u, v = at[n]; pic[v - 1:v - 1 + t.shape[0], u - 1:u - 1 + t.shape[1]] = t
        Image.fromarray(pic).quantize(255, method=Image.Quantize.MAXCOVERAGE, dither=0).save(os.path.join(OUT, 'car_%s.png' % k), optimize=True)
        spr, fr2 = ('BAL1', chr(65 + frame[0])) if frame[0] < 26 else ('BAL2', chr(65 + frame[0] - 26)); frame[0] += 1
        defs.append('Model RSQAS_RoadCar\n{\n\tPath "models/rsqas/road"\n\tModel 0 "car_%s.md3"\n\tSkin 0 "car_%s.png"\n\tNOPERPIXELLIGHTING\n\tDONTCULLBACKFACES\n\tFrameIndex %s %s 0 0\n}' % (part, k, spr, fr2))
    return (hi[0] - lo[0], hi[1] - lo[1], hi[2])


def cars(src):
    os.makedirs(OUT, exist_ok=True); defs, frame, size = [], [0], []
    for n, s, sill in KINDS: size.append(car(src, n, s, sill, defs, frame))
    open(os.path.join(MOD, 'MODELDEF.road'), 'w').write("// Written by tools/arcade/highway.py: the cars outside the lounge's window (zscript/rsqas/window.zs). NerdKoopa's voxels: credits/vvpck1.0.txt\n" + '\n'.join(defs) + '\n')
    print('// for window.zs, by kind\n\tstatic const int FIRST[] = { %s };\n\tstatic const int SKINS[] = { %s };\n\tstatic const double LONG[] = { %s };\n\tstatic const double WIDE[] = { %s };\n\tstatic const double TALL[] = { %s };' % (
        ', '.join(str(sum(len(k[1]) for k in KINDS[:i])) for i in range(len(KINDS))), ', '.join(str(len(k[1])) for k in KINDS), *(', '.join('%.0f' % s[a] for s in size) for a in range(3))))


# ---------------------------------------------------------------- the rest
def save(im, *p): d = os.path.join(MOD, *p); os.makedirs(os.path.dirname(d), exist_ok=True); im.save(d, optimize=True)
def noise(h, w, r, f):
    a = r.rand(h // f + 2, w // f + 2); a[-1], a[-2] = a[1], a[0]; a[:, -1], a[:, -2] = a[:, 1], a[:, 0]
    return np.asarray(Image.fromarray(a[:h // f + 1, :w // f + 1].astype(np.float32)).resize((w + f, h + f), Image.BICUBIC))[:h, :w]


def quads_md3(path, name, Q):
    """Q: four corners, their places on the picture, their normal"""
    P, N, UV, T = [], [], [], []
    for p, uv, n in Q: b = len(P); P += p; UV += uv; N += [n] * 4; T += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    write_md3(path, name, [(np.array(P, float), np.array(N, float))], [(name, np.arange(len(P)), T, np.array(UV, float))]); return len(T)


def lathe(prof, n, u0, u1, v0, v1, cx=0, cy=0):
    Q = []; m = len(prof) - 1
    for i in range(m):
        (r0, z0), (r1, z1) = prof[i], prof[i + 1]; l = math.hypot(r1 - r0, z1 - z0) or 1
        for k in range(n):
            a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n; f = lambda r, z, t: (cx + r * math.cos(t), cy + r * math.sin(t), z); w = (a + b) / 2; no = ((z1 - z0) / l * math.cos(w), (z1 - z0) / l * math.sin(w), -(r1 - r0) / l); v = lambda q: v0 + (v1 - v0) * q / m; u = lambda q: u0 + (u1 - u0) * q / n
            Q.append(([f(r0, z0, a), f(r0, z0, b), f(r1, z1, b), f(r1, z1, a)], [(u(k), v(i)), (u(k + 1), v(i)), (u(k + 1), v(i + 1)), (u(k), v(i + 1))], no))
    return Q


def box(x0, y0, z0, x1, y1, z1, u0, u1, v0, v1):
    c = lambda i: (x1 if i & 1 else x0, y1 if i & 2 else y0, z1 if i & 4 else z0); uv = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
    return [([c(i) for i in f], uv, n) for f, n in (((0, 1, 5, 4), (0, -1, 0)), ((1, 3, 7, 5), (1, 0, 0)), ((3, 2, 6, 7), (0, 1, 0)), ((2, 0, 4, 6), (-1, 0, 0)), ((4, 5, 7, 6), (0, 0, 1)), ((2, 3, 1, 0), (0, 0, -1)))]


# THE FIVE HOURS (window.zs reads the same row): straight up, half up, the haze at the edge of the world
SKY = dict(dawn=((44, 40, 92), (134, 92, 138), (238, 158, 130)), morning=((64, 122, 204), (138, 180, 226), (212, 224, 232)), afternoon=((70, 116, 186), (150, 172, 200), (236, 214, 176)),
           dusk=((22, 18, 58), (104, 40, 98), (232, 92, 66)), night=((4, 4, 12), (10, 9, 28), (34, 24, 58)))
# where the light through the window goes: how high it stands, which way it slants (degrees; + is toward the north end)
SUN = dict(dawn=(22, 24), morning=(40, 12), afternoon=(50, -14), dusk=(19, -26), night=(40, 0))
FALL = dict(dawn=(255, 158, 118), morning=(236, 232, 214), afternoon=(255, 220, 160), dusk=(255, 92, 58), night=(108, 86, 200))        # its color
WINX, PANES, WIN0, WIN1 = 1565., ((143, 211), (215, 285), (289, 357)), 23., 115.                                                         # room_lounge.py's


def floor_at(x, y):
    """how high the lounge's floor is there (room_lounge.py: the ring of light round the couches)"""
    r = math.hypot(x - 1448, y - 250); return 4. if 95 <= r <= 100 else 2. if r <= 103.5 and r > 100 else 3. if x > 1554 else 0.


def rest():
    r = np.random.RandomState(9); os.makedirs(OUT, exist_ok=True)
    # THE ROAD, both ways at once: 1024 by 256 map units, two dots to a unit. Its west edge is the picture's
    H, W = 512, 2048; g = np.full((H, W), 40.) + (noise(H, W, r, 64) - .5) * 9 + (noise(H, W, r, 8) - .5) * 7 + r.normal(0, 3.2, (H, W)); x = np.arange(W) / 2.; y = np.arange(H) / 2.
    for lane in (88, 208, 328, 488, 608, 728):
        for s in (-32, 32): g -= 7 * np.exp(-((x - lane - s) / 13) ** 2)                                                                  # where the tires go
        g -= 5 * np.exp(-((x - lane) / 9) ** 2) * (.5 + noise(H, W, r, 32))                                                                # and the oil
    A = np.repeat(np.clip(g, 8, 255)[..., None], 3, 2) * (1.0, 1.0, 1.06); wear = np.clip(noise(H, W, r, 4) * 1.5, .35, 1)[..., None]
    def line(c, col, w=2.6, dash=False):
        m = (np.abs(x - c) < w)[None].repeat(H, 0) & ((y % 128 < 44)[:, None] if dash else True); A[m] = (A * (1 - wear) + np.array(col) * wear)[m]
    for c in (28, 788): line(c, (214, 214, 206))
    for c in (388, 428): line(c, (222, 164, 44))
    for c in (148, 268, 548, 668): line(c, (214, 214, 206), dash=True)
    save(Image.fromarray(np.clip(A, 0, 255).astype(np.uint8)).quantize(200, dither=0), 'graphics', 'rsqas', 'road', 'RQRDWAY.png')
    # THE SKY: a bowl round the window, its color by how high one looks
    R, base = 3450., -640.; Q = []; n, m = 48, 20; prof = [(1., base)] + [(math.cos(t), 1750 * math.sin(t)) for t in np.linspace(0, math.pi / 2, m)]; up = lambda q: 1 - .003 - .994 * min(1, max(0, math.atan2(q[1] * 1.2 - 60, max(1, q[0] * R)) / (math.pi / 2))) ** .5
    for i in range(len(prof) - 1):
        for k in range(n):
            a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n; f = lambda q, t: (q[0] * R * math.cos(t) / 8, q[0] * R * math.sin(t) / 8, q[1] / 8); Q.append(([f(prof[i], a), f(prof[i], b), f(prof[i + 1], b), f(prof[i + 1], a)], [(k / n * 4, up(prof[i])), ((k + 1) / n * 4, up(prof[i])), ((k + 1) / n * 4, up(prof[i + 1])), (k / n * 4, up(prof[i + 1]))], (0, 0, -1)))
    quads_md3(os.path.join(OUT, 'sky.md3'), 'sky', Q)
    for k, (hi, mid, haze) in SKY.items():
        t = np.linspace(0, 1, 512)[:, None]; c = np.where(t < .55, np.array(hi) + (np.array(mid) - hi) * (t / .55) ** 1.2, np.array(mid) + (np.array(haze) - mid) * np.clip((t - .55) / .40, 0, 1) ** 1.3); save(Image.fromarray(np.clip(np.floor(c[:, None].repeat(128, 1) + r.rand(512, 128, 1)), 0, 255).astype(np.uint8)), 'models', 'rsqas', 'road', 'sky_%s.png' % k)
    # A LAMP OF THE ROAD: a mast in the middle, an arm each way. One skin: steel on its left half, light on its right
    S = np.zeros((128, 128, 3)); S[:, :64] = 30 + noise(128, 64, r, 8)[..., None] * 26; S[:, :64] *= (.92, .96, 1.08); S[:, 64:] = (255, 214, 150)
    save(Image.fromarray(np.clip(S, 0, 255).astype(np.uint8)), 'models', 'rsqas', 'road', 'mast.png')
    S2 = S.copy(); S2[:, 64:] = (70, 66, 60); save(Image.fromarray(np.clip(S2, 0, 255).astype(np.uint8)), 'models', 'rsqas', 'road', 'mast_off.png')
    st, li = (.04, .46, .05, .95), (.55, .95, .05, .95); Q = lathe([(4.6, 0), (4.4, 6), (3.0, 8), (2.0, 232), (2.0, 240)], 8, *st)
    for s in (-1, 1):
        P = [(s * 150 * t, 236 + 14 * math.sin(t * math.pi / 2)) for t in np.linspace(0, 1, 7)]
        for (xa, za), (xb, zb) in zip(P, P[1:]):
            for y0, y1, z0, z1, no in ((-1.3, 1.3, 1.1, 1.1, (0, 0, 1)), (1.3, -1.3, -1.1, -1.1, (0, 0, -1)), (-1.3, -1.3, -1.1, 1.1, (0, -1, 0)), (1.3, 1.3, 1.1, -1.1, (0, 1, 0))): Q.append(([(xa, y0, za + z0), (xb, y0, zb + z0), (xb, y1, zb + z1), (xa, y1, za + z1)], [(.1, .1), (.4, .1), (.4, .3), (.1, .3)], no))
        a, b = sorted((s * 142, s * 176)); Q += box(a, -5, 247.5, b, 5, 252, *st); Q += box(a + 2, -4, 246.9, b - 2, 4, 247.5, *li)
    quads_md3(os.path.join(OUT, 'mast.md3'), 'mast', Q)
    # A LAMP THAT HANGS OUT OF THE DARK: its cord, a dented steel shade, the bulb. Its origin is the shade's lower edge
    S = np.zeros((256, 256, 3)); q = noise(256, 128, r, 16) * .6 + noise(256, 128, r, 4) * .4; S[:, :128] = (26 + 34 * q)[..., None] * (1.0, .94, .88); S[:, :128][q > .72] = S[:, :128][q > .72] * .5 + np.array((74, 38, 16)) * .5
    t = np.linspace(0, 1, 256)[:, None, None]; S[:, 128:192] = np.array((255, 226, 168)) * (1 - t) + np.array((160, 92, 34)) * t; S[:, 192:] = (255, 240, 206); save(Image.fromarray(np.clip(S, 0, 255).astype(np.uint8)), 'models', 'rsqas', 'road', 'pendant.png')
    Q = lathe([(.35, 11), (.35, 292)], 5, .02, .1, 0, 1) + lathe([(13, 0), (13.2, .5), (12.2, 2.0), (9.4, 4.8), (5.6, 6.9), (2.6, 7.9), (2.4, 10), (1.2, 11), (0, 11.2)], 28, .03, .47, .02, .98) + lathe([(12.8, 0), (11.6, 2.0), (8.8, 4.4), (4.8, 6.2), (0, 6.9)], 28, .53, .72, .98, .02) + lathe([(0, .9), (1.6, 1.3), (2.3, 2.7), (1.7, 4.4), (.9, 6)], 12, .78, .97, .1, .9)
    quads_md3(os.path.join(OUT, 'pendant.md3'), 'pendant', Q)
    # THE LIGHT ON THE LOUNGE'S FLOOR, the window's three lights, by the hour (its middle is the round floor's)
    n = 256; e = np.abs(np.mgrid[:n, :n] / (n - 1) * 2 - 1); soft = np.clip((1 - e.max(0)) / .10, 0, 1); soft = soft * soft * (3 - 2 * soft) * (.80 + .20 * noise(n, n, r, 32))
    for k, c in FALL.items(): save(Image.fromarray((soft[..., None] * c).astype(np.uint8)), 'models', 'rsqas', 'road', 'pane_%s.png' % k)
    for k, (elev, az) in SUN.items():
        Q = []; run = 1.2 / math.tan(math.radians(elev)); N = 30
        for y0, y1 in PANES:
            def at(u, v):
                z = WIN0 + (WIN1 - WIN0) * v; d = z * run; X, Y = WINX - d * math.cos(math.radians(az)), y0 + (y1 - y0) * u + d * math.sin(math.radians(az)); return X, Y
            for i in range(N):
                for j in range(N):
                    c = [(i / N, j / N), ((i + 1) / N, j / N), ((i + 1) / N, (j + 1) / N), (i / N, (j + 1) / N)]; p = [at(*q) for q in c]
                    if any(not (1146 < a < 1558 and 46 < b < 420) for a, b in p): continue
                    k2 = 1 if len({floor_at(a, b) for a, b in p}) == 1 and not (floor_at(*p[0]) == 0 and any(93 < math.hypot(a - 1448, b - 250) < 106 for a, b in p)) else 4       # small pieces where it goes over the kerb
                    for i2 in range(k2):
                        for j2 in range(k2):
                            c = [((i + (i2 + a) / k2) / N, (j + (j2 + b) / k2) / N) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]; p = [at(*q) for q in c]; h = floor_at(sum(q[0] for q in p) / 4, sum(q[1] for q in p) / 4)
                            Q.append(([(a - 1448, b - 250, h + .35) for a, b in p], c, (0, 0, 1)))
        print('light', k, quads_md3(os.path.join(OUT, 'light_%s.md3' % k), 'light', Q), 'triangles')
    # glows, a car's light on the road before it, a lamp's
    d = np.hypot(*(np.mgrid[:64, :64] / 31.5 - 1)); v = np.clip(1 - d, 0, 1); a = np.clip(v ** 2.6 * .8 + np.clip((v - .72) / .2, 0, 1) * .6, 0, 1)
    for nm, c in (('RQRDHEAD', (255, 242, 214)), ('RQRDTAIL', (255, 34, 16)), ('RQRDLAMP', (255, 190, 110))): save(Image.fromarray((a[..., None] * c).astype(np.uint8)), 'graphics', 'rsqas', 'road', nm + '.png')
    yy, xx = np.mgrid[:128, :256]; t = xx / 255.; s = (yy / 127. - .5) * 2; b = sum(np.exp(-((s - o * (.55 - .1 * t)) / (.16 + .40 * t)) ** 2) for o in (-1, 1)) * np.clip(t / .10, 0, 1) * np.clip(1 - t, 0, 1) ** 1.5; edge = np.clip((1 - np.abs(s)) / .3, 0, 1); save(Image.fromarray((np.clip(b * edge, 0, 1)[..., None] * (235, 218, 182)).astype(np.uint8)), 'models', 'rsqas', 'road', 'beam.png')
    quads_md3(os.path.join(OUT, 'beam.md3'), 'beam', [([(0, -46, 0), (250, -46, 0), (250, 46, 0), (0, 46, 0)], [(0, 1), (1, 1), (1, 0), (0, 0)], (0, 0, 1))])
    d = np.hypot(*(np.mgrid[:128, :128] / 63.5 - 1)); save(Image.fromarray((np.clip(1 - d, 0, 1)[..., None] ** 1.7 * (200, 142, 76)).astype(np.uint8)), 'models', 'rsqas', 'road', 'pool.png')
    quads_md3(os.path.join(OUT, 'pool.md3'), 'pool', [([(s * 160 - 170, -210, 0), (s * 160 + 170, -210, 0), (s * 160 + 170, 210, 0), (s * 160 - 170, 210, 0)], [(0, 1), (1, 1), (1, 0), (0, 0)], (0, 0, 1)) for s in (-1, 1)])
    D = ["// Written by hand beside tools/arcade/highway.py: the road's lamps, the sky, the light through the window, the hanging lamps (zscript/rsqas/window.zs)"]
    def model(cls, md3, frames, opt='', sc=None):
        for f, sk in enumerate(frames): D.append('Model %s\n{\n\tPath "models/rsqas/road"\n\tModel 0 "%s.md3"\n\tSkin 0 "%s.png"\n%s%s\tNOPERPIXELLIGHTING\n\tDONTCULLBACKFACES\n\tFrameIndex BAL1 %s 0 0\n}' % (cls, md3 if isinstance(md3, str) else md3[f], sk, '\tScale %s %s %s\n' % (sc, sc, sc) if sc else '', opt, chr(65 + f)))
    model('RSQAS_RoadMast', 'mast', ['mast', 'mast_off']); model('RSQAS_RoadPool', 'pool', ['pool']); model('RSQAS_RoadBeam', 'beam', ['beam']); model('RSQAS_RoadSky', 'sky', ['sky_' + k for k in SKY], sc='8.0'); model('RSQAS_WindowPane', ['light_' + k for k in SUN], ['pane_' + k for k in SUN]); model('RSQAS_Pendant', 'pendant', ['pendant'])
    open(os.path.join(MOD, 'MODELDEF.window'), 'w').write('\n'.join(D) + '\n')
    open(os.path.join(MOD, 'TEXTURES.road'), 'w').write("// Written by tools/arcade/highway.py: the highway outside the lounge's window, both ways at once\n" + 'Texture "RQRDWAY", 2048, 512 { XScale 2.0 YScale 2.0 WorldPanning Patch "graphics/rsqas/road/RQRDWAY.png", 0, 0 }\n')


if __name__ == '__main__':
    if sys.argv[1] == 'cars': cars(sys.argv[2])
    else: rest()
