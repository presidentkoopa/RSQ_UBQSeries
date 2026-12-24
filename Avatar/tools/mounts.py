#!/usr/bin/env python3
"""THE HOLSTERS ON THE BODY (2026-12-24, the owner: real holsters on the marine in place of rings in the air).   python3 Avatar/tools/mounts.py

For each body, out of its own pieces: a holster on each thigh (a panel shaped to the armour, two bands round the leg, a moulded shell), one on
each side of the chest, and a plate on the back. Each is a piece like any other (handler.zs EPart P_HOL_*), in the frame of the piece that carries it
(thigh: that thigh; the others: the torso). Frame 0 with the shell (empty, or a pistol in it), 1 without it, with a round lock a long gun hangs on.

Writes models/<body>/mnt_*.md3 and mounts*.png, sprites/mnt/*, MODELDEF.rsqavmount and zscript/rsqav/mounts_data.zs (where a gun sits in each).
The shell is moulded round a pistol 22.6 cm long (Vanilla Doom VR's); any gun up to MAXP goes in it.
"""
import os, re, sys, zlib, struct, ctypes, subprocess, tempfile
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); A = os.path.join(HERE, '..')
import md3io
BODIES = [('rsqav', 'consts.zs', 'RQAV RQAP RQBV RQBP', 'rsqav.png', 'rsqav_blue.png'), ('rsqavdg', 'consts_doomguy.zs', 'RQDV RQDP RQEV RQEP', 'doomguy.png', 'doomguy_blue.png')]
SPR = [['RQMA', 'RQMB', 'RQMC', 'RQMD'], ['RQME', 'RQMF', 'RQMG', 'RQMH']]       # per body: plain, lit per pixel, blue, blue lit. Frame A shell, B lock, C D the same with the lamp on
CLS = ['HolR', 'HolL', 'ChestR', 'ChestL', 'Back']; FILES = ['mnt_hip_r', 'mnt_hip_l', 'mnt_chest_r', 'mnt_chest_l', 'mnt_back']
PIS = 11.3                                                                       # half a pistol's length, cm
SRC = r'''
#include <math.h>
void depth(int W,int H,float*z,const float*p,int n){for(int k=0;k<n;k++){const float*a=p+9*k;
 float x0=fminf(a[0],fminf(a[3],a[6])),x1=fmaxf(a[0],fmaxf(a[3],a[6])),y0=fminf(a[1],fminf(a[4],a[7])),y1=fmaxf(a[1],fmaxf(a[4],a[7])),d=(a[3]-a[0])*(a[7]-a[1])-(a[6]-a[0])*(a[4]-a[1]);
 if(fabsf(d)<1e-9)continue;for(int y=fmaxf(0,floorf(y0));y<=y1&&y<H;y++)for(int x=fmaxf(0,floorf(x0));x<=x1&&x<W;x++){float px=x+.5f,py=y+.5f;
 float b=((px-a[0])*(a[7]-a[1])-(a[6]-a[0])*(py-a[1]))/d,c=((a[3]-a[0])*(py-a[1])-(px-a[0])*(a[4]-a[1]))/d,e=1-b-c;if(b<-1e-4||c<-1e-4||e<-1e-4)continue;
 float v=e*a[2]+b*a[5]+c*a[8];if(v>z[y*W+x])z[y*W+x]=v;}}}'''
_t = tempfile.mkdtemp(); open(_t + '/d.c', 'w').write(SRC); subprocess.check_call(['gcc', '-O2', '-shared', '-fPIC', '-o', _t + '/d.so', _t + '/d.c', '-lm']); LIB = ctypes.CDLL(_t + '/d.so')
fp = lambda a: a.ctypes.data_as(ctypes.POINTER(ctypes.c_float))
def norm(v): return v / max(np.linalg.norm(v), 1e-9)
V = lambda *a: np.array(a, float)

def axes(a, p, r):
    """math.zs AxX, AxY, AxZ: the piece's axes for an actor's angle, pitch, roll, as rows"""
    a, p, r = np.radians([a, -p, r]); x = V(np.cos(p) * np.cos(a), np.cos(p) * np.sin(a), np.sin(p)); y = V(-np.sin(a), np.cos(a), 0); z = V(-np.sin(p) * np.cos(a), -np.sin(p) * np.sin(a), np.cos(p))
    return np.stack([x, y * np.cos(r) + z * np.sin(r), z * np.cos(r) - y * np.sin(r)])
# HOW THE GAME TURNS EACH THIGH WHEN HE STANDS (right, left; from the body's heading): read out of the leg's own solve on the rig, 2026-12-24
STAND = {'rsqav': (axes(-101.015, -3.966, -.03), axes(-78.985, 3.966, -.03)), 'rsqavdg': (axes(-101.015, -4.130, .757), axes(-78.985, 4.130, .757))}
class Surface:
    """how far out the body stands along O, over the plane (a, b), 5 mm a step"""
    def __init__(s, tri, a, b, O, r=60, st=.5):
        s.a, s.b, s.O, s.r, s.st = a, b, O, r, st; n = int(2 * r / st) + 1
        q = np.stack([(tri @ a + r) / st, (tri @ b + r) / st, tri @ O], -1).reshape(-1); q = np.ascontiguousarray(q, np.float32)
        s.z = np.full((n, n), -1e6, np.float32); LIB.depth(n, n, fp(s.z), fp(q), len(tri))
    def at(s, u, v): i, j = int((u + s.r) / s.st), int((v + s.r) / s.st); return float(s.z[np.clip(j, 0, len(s.z) - 1), np.clip(i, 0, len(s.z) - 1)])
    def over(s, u0, u1, v0, v1):
        g = s.z[int((v0 + s.r) / s.st):int((v1 + s.r) / s.st) + 1, int((u0 + s.r) / s.st):int((u1 + s.r) / s.st) + 1]; return g[g > -1e5]

# ---------------------------------------------------------------- the picture: patches, each in four shades (its face down, sideways, out, up)
T = 512
PATCH = {'poly': (0, 96), 'web': (96, 64), 'steel': (160, 64), 'arm': (224, 64)}; ROW = 128
PLATE = (296, 8, 208, 312); LAMP = (300, 336, 56, 56); LOCK = (372, 336, 128, 128); HOLE = (300, 408, 40, 40)
def picture(skin, lamp):
    """the armour's own green out of the body's picture, black polymer, webbing, steel; `lamp`: its light on"""
    im = cv2.imread(skin).astype(np.float32); hsv = cv2.cvtColor(im.astype(np.uint8), cv2.COLOR_BGR2HSV)
    hue = hsv[..., 0]; blue = 'blue' in skin; ok = (hue > (95 if blue else 40)) & (hue < (125 if blue else 85)) & (hsv[..., 1] > 55) & (hsv[..., 2] > 75) & (hsv[..., 2] < 190)
    green = np.median(im[ok], 0); rng = np.random.RandomState(4); out = np.zeros((T, T, 3), np.float32)
    noise = lambda h, w, s: cv2.GaussianBlur(rng.randn(h, w).astype(np.float32), (0, 0), s) * s * 2.2
    for k, sh in enumerate((.42, .66, .86, 1.12)):
        y = k * ROW
        x, w = PATCH['poly']; g = np.full((ROW, w, 3), (44, 46, 48), np.float32); g *= (1 + .10 * noise(ROW, w, .8) + .14 * noise(ROW, w, 9))[..., None]; g[:, ::24] *= .72; g[:, 1::24] *= 1.3; out[y:y + ROW, x:x + w] = g * sh
        x, w = PATCH['web']; g = np.full((ROW, w, 3), (58, 72, 74), np.float32); yy, xx = np.mgrid[:ROW, :w]; g *= (1 + .16 * np.sign(np.sin(xx * .8)) * np.sign(np.sin(yy * .8 + (xx // 4) * 1.5)) + .1 * noise(ROW, w, 5))[..., None]
        g[:, 7:9] *= 1.45; g[:, w - 9:w - 7] *= 1.45; g[:, :3] *= .6; g[:, -3:] *= .6; out[y:y + ROW, x:x + w] = g * sh
        x, w = PATCH['steel']; g = np.full((ROW, w, 3), (112, 114, 116), np.float32); g *= (1 + .07 * noise(1, w, .7).repeat(ROW, 0) + .12 * noise(ROW, w, 6))[..., None]; out[y:y + ROW, x:x + w] = g * sh
        x, w = PATCH['arm']; g = np.ones((ROW, w, 1), np.float32) * green; g *= (1 + .06 * noise(ROW, w, .8) + .13 * noise(ROW, w, 8))[..., None]; out[y:y + ROW, x:x + w] = g * sh
    # the plate on the shell: a pressed panel, a rim worn bright, two bolts, vents
    x, y, w, h = PLATE; g = np.ones((h, w, 1), np.float32) * green; yy, xx = np.mgrid[:h, :w].astype(np.float32); e = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
    lum = 1.04 - .30 * yy / h + .05 * noise(h, w, .8) + .12 * noise(h, w, 12); wear = np.clip(1 - e / 7 + .5 * noise(h, w, 2.5), 0, 1); lum += .62 * wear * (e < 9)
    m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [np.array([(30, 34), (w - 30, 34), (w - 30, h - 80), (w - 62, h - 36), (62, h - 36), (30, h - 80)])], 255)
    d = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 2.2); gx, gy = cv2.Sobel(d, cv2.CV_32F, 1, 0), cv2.Sobel(d, cv2.CV_32F, 0, 1); lum += -.9 * gy - .35 * gx; lum -= .10 * d
    for i in range(5):                                                              # vents
        q = np.zeros((h, w), np.float32); cv2.line(q, (62, 150 + 20 * i), (w - 62, 150 + 20 * i), 1, 8, cv2.LINE_AA); lum = lum * (1 - .8 * q) + .10 * q; r = np.roll(q, 6, 0) * (1 - q); lum += .28 * r * (q < .1)
    for cx, cy in ((48, 56), (w - 48, 56), (76, h - 54), (w - 76, h - 54)):
        r = np.hypot(xx - cx, yy - cy); lum = np.where(r < 9, .78 - .035 * (yy - cy) - .02 * (xx - cx), np.where(r < 12, lum * .45, lum)); lum = np.where((abs(yy - cy) < 1.6) & (r < 7), .3, lum)
    for _ in range(26):                                                             # scratches down to the metal
        p = rng.randint(8, w - 8), rng.randint(8, h - 8); a = rng.uniform(-.5, .5) + 1.57; l = rng.randint(6, 34); q = np.zeros((h, w), np.float32); cv2.line(q, p, (int(p[0] + l * np.cos(a)), int(p[1] + l * np.sin(a))), 1, 1, cv2.LINE_AA); lum += .34 * q
    q = cv2.warpAffine(np.zeros((h, w), np.float32), np.eye(2, 3), (w, h)); out[y:y + h, x:x + w] = g * lum[..., None]
    x, y, w, h = LAMP; yy, xx = np.mgrid[:h, :w].astype(np.float32); r = np.maximum(abs(xx - w / 2) / (w / 2), abs(yy - h / 2) / (h / 2)); c = np.array((120, 255, 150) if lamp else (30, 46, 40), np.float32)
    out[y:y + h, x:x + w] = c * np.clip(1.25 - .75 * r ** 3, 0, 1.2)[..., None]
    x, y, w, h = LOCK; yy, xx = np.mgrid[:h, :w].astype(np.float32); r = np.hypot(xx - w / 2, yy - h / 2) / (w / 2); an = np.arctan2(yy - h / 2, xx - w / 2)
    g = np.full((h, w), 82, np.float32) * (1.05 - .3 * yy / h + .06 * np.sin(r * 60)); g = np.where(r < .3, 46, g); g = np.where((r > .3) & (r < .36), 130, g); g = np.where((r > .82), 120 * (1.1 - .4 * yy / h), g); g3 = np.repeat(g[..., None], 3, 2)
    ring = (r > .56) & (r < .70); g3[ring] = (120, 255, 150) if lamp else (34, 50, 44); g3[ring & (abs(np.sin(an * 2)) > .97)] = 40; out[y:y + h, x:x + w] = g3
    x, y, w, h = HOLE; out[y:y + h, x:x + w] = 9
    return np.clip(out, 0, 255).astype(np.uint8)

# ---------------------------------------------------------------- the mesh
class Mesh:
    def __init__(s): s.p, s.uv, s.t, s.n = [], [], [], []
    def face(s, pts, kind, out, uv=None):
        """a flat face, turned so that it looks along `out`; its picture by size on a patch in the shade of the way it looks, or `uv` given"""
        pts = [np.asarray(q, float) for q in pts]; n = sum((np.cross(pts[i] - pts[0], pts[i + 1] - pts[0]) for i in range(1, len(pts) - 1)), V(0, 0, 0))
        if np.linalg.norm(n) < 1e-7: return
        n = norm(n)
        if n @ out < 0: pts = pts[::-1]; n = -n; uv = uv[::-1] if uv is not None else None
        if uv is None:
            x, w = PATCH[kind]; k = 3 if n[2] > .55 else 0 if n[2] < -.55 else 1 if abs(n[1]) < .5 and n[0] < 0 else 2
            e = norm(pts[1] - pts[0]); f = np.cross(n, e); q = np.array([[(r - pts[0]) @ e, (r - pts[0]) @ f] for r in pts]); q -= q.min(0); sc = 9.0
            m = q.max(0) * sc; sx, sy = min(1, (w - 4) / max(m[0], 1e-6)), min(1, (ROW - 6) / max(m[1], 1e-6)); uv = [((x + 2 + a * sc * sx) / T, (k * ROW + 3 + b * sc * sy) / T) for a, b in q]
        i = len(s.p); s.p += pts; s.uv += list(uv); s.n += [n] * len(pts); s.t += [(i, i + j, i + j + 1) for j in range(1, len(pts) - 1)]
    def done(s): return np.array(s.p), np.array(s.uv), np.array(s.t), np.array(s.n)
def rect(u0, u1, v0, v1, r, n=2):
    """a rounded rectangle, counter-clockwise"""
    c = []
    for cx, cy, a0 in ((u1 - r, v1 - r, 0), (u0 + r, v1 - r, 90), (u0 + r, v0 + r, 180), (u1 - r, v0 + r, 270)):
        for k in range(n + 1): a = np.radians(a0 + 90 * k / n); c.append((cx + r * np.cos(a), cy + r * np.sin(a)))
    return c
def in_rect(R, q): x, y, w, h = R; return [((x + 1 + a * (w - 2)) / T, (y + 1 + b * (h - 2)) / T) for a, b in q]

def shell(M, P, side):
    """the moulded shell. P(x, y, z): the gun's own frame (muzzle, across, up; cm from the pistol's middle), `side` the across that looks away from the body"""
    ST = [(-2.6, -2.6, 8.0, 2.95), (-1.9, -2.6, 8.0, 2.95), (3.2, -1.0, 7.9, 2.9), (5.2, 1.6, 7.9, 2.85), (11.0, 1.8, 7.8, 2.75), (12.6, 2.6, 7.2, 2.2)]      # x, lowest, highest, half across
    L = [[P(x, a, b) for a, b in rect(-h, h, lo, hi, 1.0)] for x, lo, hi, h in ST]; C = [P(x, 0, (lo + hi) / 2) for x, lo, hi, h in ST]; n = len(L[0])
    for k in range(len(L) - 1):
        for i in range(n): j = (i + 1) % n; M.face([L[k][i], L[k][j], L[k + 1][j], L[k + 1][i]], 'poly', (L[k][i] + L[k][j] + L[k + 1][i]) / 3 - (C[k] + C[k + 1]) / 2)
    M.face(L[-1], 'poly', P(1, 0, 0) - P(0, 0, 0))
    x, lo, hi, h = ST[0]; I = [P(x, a, b) for a, b in rect(-h + .55, h - .55, lo + .55, hi - .55, .7)]; D = [P(x + 4, a, b) for a, b in rect(-h + .6, h - .6, lo + .6, hi - .6, .7)]; back = P(-1, 0, 0) - P(0, 0, 0)
    for i in range(n):
        j = (i + 1) % n; M.face([L[0][i], L[0][j], I[j], I[i]], 'steel', back); M.face([I[i], I[j], D[j], D[i]], None, C[0] - I[i], in_rect(HOLE, [(0, 0), (1, 0), (1, 1), (0, 1)]))
    M.face(D, None, back, in_rect(HOLE, [(.5, .5)] * n))
    # the armour plate on the outside of it, and the lamp
    f = 2.9 * side; O = P(0, side, 0) - P(0, 0, 0); out = [(-1.6, -1.2), (-1.6, 7.0), (10.4, 7.0), (11.6, 5.8), (11.6, 3.2), (10.6, 2.4), (5.4, 2.2), (3.0, -.4), (1.6, -1.2)]; mid = np.mean(out, 0)
    ins = [tuple(mid + (np.array(q) - mid) * .90) for q in out]; lo, hi = np.min(ins, 0), np.max(ins, 0)
    B = [P(x, f, z) for x, z in out]; F_ = [P(x, f + .75 * side, z) for x, z in ins]
    M.face(F_, None, O, in_rect(PLATE, [((z - lo[1]) / (hi - lo)[1], (x - lo[0]) / (hi - lo)[0]) for x, z in ins]))
    for i in range(len(out)): j = (i + 1) % len(out); M.face([B[i], B[j], F_[j], F_[i]], 'arm', O * .4 + (B[i] + B[j]) / 2 - P(mid[0], f, mid[1]))
    lamp(M, lambda x, y, z: P(x, f + (.75 + y) * side, z), -1.0, .1, 1.0, 5.4, O)
def lamp(M, P, x0, x1, z0, z1, O):
    a = [P(x0, .35, z0), P(x1, .35, z0), P(x1, .35, z1), P(x0, .35, z1)]; b = [P(x0, -.2, z0), P(x1, -.2, z0), P(x1, -.2, z1), P(x0, -.2, z1)]; c = sum(a) / 4
    M.face(a, None, O, in_rect(LAMP, [(0, 0), (1, 0), (1, 1), (0, 1)]))
    for i in range(4): j = (i + 1) % 4; M.face([a[i], a[j], b[j], b[i]], 'steel', (a[i] + a[j]) / 2 - c)
def pad(M, S, at, u0, u1, v0, v1, top):
    """a panel from the body's surface out to `top` along O, its back following the armour"""
    c = rect(u0, u1, v0, v1, 1.6); i2 = rect(u0 + .8, u1 - .8, v0 + .8, v1 - .8, 1.1); W = lambda q, d: S.a * q[0] + S.b * q[1] + S.O * d; low = np.percentile(S.over(u0, u1, v0, v1), 12)
    dn = [min(max(S.at(*q), low, top - 3.6), top - .9) - 1.2 for q in c]; mid = W(((u0 + u1) / 2, (v0 + v1) / 2), top)
    M.face([W(q, top) for q in i2], 'poly', S.O); n = len(c)
    for i in range(n):
        j = (i + 1) % n; o = W(((c[i][0] + c[j][0]) / 2, (c[i][1] + c[j][1]) / 2), top) - mid
        M.face([W(i2[i], top), W(i2[j], top), W(c[j], top - .8), W(c[i], top - .8)], 'poly', S.O + norm(o)); M.face([W(c[i], top - .8), W(c[j], top - .8), W(c[j], dn[j]), W(c[i], dn[i])], 'poly', o)
def lock(M, S, u, v, top, r=3.6, h=1.3, n=12):
    W = lambda k, q, d: S.a * (u + q * np.cos(k)) + S.b * (v + q * np.sin(k)) + S.O * d; an = [2 * np.pi * i / n for i in range(n)]; mid = W(0, 0, top)
    M.face([W(k, r - .35, top + h) for k in an], None, S.O, in_rect(LOCK, [(.5 + .5 * np.cos(k), .5 + .5 * np.sin(k)) for k in an]))
    for i in range(n): a, b = an[i], an[(i + 1) % n]; o = W((a + b) / 2 if i < n - 1 else a + np.pi / n, r, top) - mid; M.face([W(a, r, top - .1), W(b, r, top - .1), W(b, r, top + h - .35), W(a, r, top + h - .35)], 'steel', o); M.face([W(a, r, top + h - .35), W(b, r, top + h - .35), W(b, r - .35, top + h), W(a, r - .35, top + h)], 'steel', o + S.O)
def band(M, tri, z, w, n=20, skip=None):
    """a strap round a leg at height z: as far out as the leg is there, every 18 degrees"""
    p = tri.reshape(-1, 3); q = p[abs(p[:, 2] - z) < 6]; c = (q.min(0) + q.max(0)) / 2; R = []
    for i in range(n):
        a = 2 * np.pi * i / n; o = V(np.cos(a), np.sin(a), 0); S = Surface(tri, V(-o[1], o[0], 0), V(0, 0, 1), o, 80, 1.0); t = c @ S.a
        g = S.over(t - 1.5, t + 1.5, z - w / 2, z + w / 2); R.append((float(g.max()) if len(g) else np.nan) - c @ o)
    R = np.array(R); ok = ~np.isnan(R) & (R > 2); R = np.interp(np.arange(n), np.arange(n)[ok], R[ok], period=n); R = np.maximum(R, (np.roll(R, 1) + np.roll(R, -1)) / 2 * np.cos(np.pi / n)) + .45
    at = lambda i, r, h: V(c[0], c[1], 0) + V(np.cos(2 * np.pi * i / n), np.sin(2 * np.pi * i / n), 0) * r + V(0, 0, h)
    for i in range(n):
        j = (i + 1) % n; o = V(np.cos(2 * np.pi * (i + .5) / n), np.sin(2 * np.pi * (i + .5) / n), 0); a, b = z - w / 2, z + w / 2; x, W = PATCH['web']; k = 2 if o[0] > -.5 else 1
        uv = [((x + u) / T, (k * ROW + v) / T) for u, v in ((2, 4), (2, 60), (W - 2, 60), (W - 2, 4))]
        M.face([at(i, R[i], a), at(j, R[j], a), at(j, R[j], b), at(i, R[i], b)], None, o, uv)
        for h, u in ((a, V(0, 0, -1)), (b, V(0, 0, 1))): M.face([at(i, R[i], h), at(j, R[j], h), at(j, R[j] - .9, h), at(i, R[i] - .9, h)], 'web', u)

def consts(f):
    t = open(os.path.join(A, 'zscript/rsqav', f)).read(); eh = float(re.search(r'EYEHEIGHT = ([\d.]+)', t).group(1)); b = t[t.index('Vector3 Hip(int side)'):]
    return 162 / eh, [np.array(eval(m)) for m in re.findall(r'return (\([^)]*\));', b)[:2]], np.array(eval(re.findall(r'return (\([^)]*\));', t[t.index('Vector3 Shoulder(int side)'):])[0]))
def tris(b, n, cm, at=V(0, 0, 0), M=np.eye(3)):
    r = md3io.read_md3(os.path.join(A, 'models', b, n + '.md3')); return (np.asarray(r['pos'][0]) * cm @ M + at)[np.asarray(r['tris'])]

def build(b, cf):
    """-> per mount: two meshes in cm in the carrier's frame, and the row for the data (middle of the lock's face or the pistol, F, U, out, the grip)"""
    cm, hip, sho = consts(cf); torso = tris(b, 'torso', cm); res = []; tops = {}
    for k in range(5):
        sg = -1 if k in (0, 2) else 1
        if k < 2: org = hip[k] * cm; R = STAND[b][k]; leg = tris(b, 'thigh_' + 'rl'[k], cm, org, R); tri = np.concatenate([leg, torso[torso[..., 2].min(1) < -50]]); F, U, O = V(-.06, 0, -1), V(1, 0, -.06), V(0, sg, 0); c = V(org[0] - 1.5, 0, -61.5)
        elif k < 4: R = np.eye(3); org = V(0, 0, 0); tri = torso; th = np.radians(24); F, U, O = V(0, sg * np.sin(th), -np.cos(th)), V(0, sg * np.cos(th), np.sin(th)), V(1, 0, 0); c = V(0, sg * 10.8, -27)
        else: R = np.eye(3); org = V(0, 0, 0); tri = torso; F, U, O = V(0, 0, -1), V(0, 1, 0), V(-1, 0, 0); c = V(0, 0, -23)
        F, U = norm(F), norm(U); Lf = np.cross(U, F); side = 1 if Lf @ O > 0 else -1; S = Surface(tri, F, U, O); u, v = c @ F, c @ U; pair = []
        box = (u - 3.2, u + 12.2, v - 2.4, v + 7.6) if k < 4 else (u - 11, u + 11, v - 8, v + 8)
        top = float(np.percentile(S.over(*box), 97)) + (.7 if k < 4 else 1.4)
        if k < 2: top = max(top, float(np.percentile(S.over(u - 11, u - 3, v - 7, v + 7), 90)) - 1.0)      # the grip stands clear of the belt above it
        if k < 2:                                                                  # the two hips alike: a stray flap on one leg does not push its holster out
            tops[k] = top
            if k == 0: org1 = hip[1] * cm; t1 = np.concatenate([tris(b, 'thigh_l', cm, org1, STAND[b][1]), torso[torso[..., 2].min(1) < -50]]); S1 = Surface(t1, F, U, -O); top = min(top, float(np.percentile(S1.over(*box), 97)) + 2.0)
        mid = F * u + U * v + O * (top + 2.95); P = lambda x, y, z: mid + F * x + Lf * y + U * z
        for shape in range(2 if k < 4 else 1):
            M = Mesh(); pad(M, S, 0, *box, top)
            if k < 4 and shape == 0: shell(M, P, side)
            else: lock(M, S, (box[0] + box[1]) / 2 if k < 4 else u, (box[2] + box[3]) / 2 if k < 4 else v, top)
            if k < 2:
                for z in (-66.5, -76.5): band(M, leg, z, 3.4)
            p, uv, t, n = M.done(); pair.append(((p - org) @ R.T / cm, uv, t, n @ R.T))
        lk = F * ((box[0] + box[1]) / 2 if k < 4 else u) + U * ((box[2] + box[3]) / 2 if k < 4 else v) + O * (top + 1.3)
        res.append((pair, R @ (mid - org) / cm, R @ (lk - org) / cm, R @ F, R @ U, R @ O, R @ (mid - F * 6.5 - U * 2 - org) / cm)); print(b, FILES[k], [len(q[2]) for q in pair], 'triangles, stands', round(top, 1), 'cm out')
    return res

def main():
    ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    clear = b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', 1, 1, 8, 6, 0, 0, 0)) + ch(b'IDAT', zlib.compress(b'\0' * 5)) + ch(b'IEND', b''); os.makedirs(os.path.join(A, 'sprites/mnt'), exist_ok=True)
    md = '// GENERATED by Avatar/tools/mounts.py -- DO NOT EDIT BY HAND. The holsters on the body.\n'; vec = lambda q: '(%.3f, %.3f, %.3f)' % tuple(q); D = []
    for i, (b, cf, _, sk, skb) in enumerate(BODIES):
        res = build(b, cf); D.append(res)
        for s, nm in ((sk, ''), (skb, '_blue')):
            for on in (0, 1): cv2.imwrite(os.path.join(A, 'models', b, 'mounts%s%s.png' % (nm, '_on' if on else '')), picture(os.path.join(A, 'models', b, s), on))
        for k, r in enumerate(res):
            for q, (p, uv, t, n) in enumerate(r[0]):
                f = FILES[k] + ('_b' if q else '') + '.md3'; md3io.write_md3(os.path.join(A, 'models', b, f), [p], [n], uv, t, 'mounts')
            for v, spr in enumerate(SPR[i]):
                for fr in range(4):
                    f = FILES[k] + ('_b' if fr & 1 and len(r[0]) > 1 else '') + '.md3'
                    md += 'Model RSQAV_%s\n{\n\tPath "models/%s"\n\tModel 0 "%s"\n\tSkin 0 "mounts%s%s.png"\n\tScale 1.0 1.0 1.0\n\tUSEACTORPITCH\n\tUSEACTORROLL\n\tCORRECTPIXELSTRETCH\n%s\tFrameIndex %s %s 0 0\n}\n' % (CLS[k], b, f, '_blue' if v > 1 else '', '_on' if fr > 1 else '', '' if v & 1 else '\tNOPERPIXELLIGHTING\n', spr, 'ABCD'[fr])
        for spr in SPR[i]:
            for l in 'ABCD': open(os.path.join(A, 'sprites/mnt', spr + l + '0.png'), 'wb').write(clear)
    open(os.path.join(A, 'MODELDEF.rsqavmount'), 'w').write(md)
    z = '// GENERATED by Avatar/tools/mounts.py -- DO NOT EDIT BY HAND. Where a gun sits in each holster on the body, in the frame of the piece that carries it\n// (thigh, thigh, torso, torso, torso), the model\'s units. By body, then holster: 0 right hip, 1 left hip, 2 right chest, 3 left chest, 4 the back.\nclass RSQAV_Mounts\n{\n'
    for nm, ix, say in (('Mid', 1, 'a pistol\'s middle, in the shell'), ('Lock', 2, 'the face of the lock: a long gun\'s side lies on it'), ('F', 3, 'the way the muzzle points'), ('U', 4, 'the gun\'s own up'), ('Away', 5, 'away from the body'), ('Grip', 6, 'where a hand takes hold')):
        z += '\tstatic clearscope Vector3 %s(int b, int m)\t\t// %s\n\t{\n' % (nm, say)
        for i, res in enumerate(D):
            z += '\t\tif (b == %d) { ' % i + ' '.join('if (m == %d) return %s;' % (k, vec(r[ix])) for k, r in enumerate(res)) + ' }\n'
        z += '\t\treturn (0, 0, 0);\n\t}\n'
    z += '\tstatic play int Look(int b, bool lit, bool armored)\n\t{\n\t\tstatic const Name S[] = { %s };\n\t\treturn Actor.GetSpriteIndex(S[b * 4 + (armored ? 2 : 0) + (lit ? 1 : 0)]);\n\t}\n' % ', '.join("'%s'" % s for r in SPR for s in r)
    z += '\t// a sphere round each, for the view\'s cull (x, y, z, radius)\n\tstatic play void Spheres(int b, Array<double> sph, Array<int> at)\n\t{\n'
    for i, res in enumerate(D):
        z += '\t\tif (b == %d)\n\t\t{\n' % i
        for r in res: q = np.concatenate([a[0] for a in r[0]]); c = (q.min(0) + q.max(0)) / 2; z += '\t\t\tsph.Push(%.2f); sph.Push(%.2f); sph.Push(%.2f); sph.Push(%.2f); at.Push(sph.Size() / 4);\n' % (*c, np.linalg.norm(q - c, axis=1).max())
        z += '\t\t}\n'
    open(os.path.join(A, 'zscript/rsqav/mounts_data.zs'), 'w').write(z + '\t}\n}\n')
if __name__ == '__main__': main()
