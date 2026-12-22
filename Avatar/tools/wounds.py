#!/usr/bin/env python3
"""DAMAGE YOU CAN SEE: a body's skin hurt and badly hurt, beside the clean one.

    python3 Avatar/tools/wounds.py <body> [--repo <folder>] [--show out.png]        after a baker and relief.py

Writes <skin>_d1 and <skin>_d2 (the game swaps them: zscript/rsqav/skins.zs). Everything is painted by where a texel lies on the body, in
centimetres, not by where it lies on the picture, so a splash runs over a seam of the picture without a break. The second picture holds all of
the first and more. The wrist end of a forearm stays clean: the hands are other pictures, and there would be an edge.

"wounds" in tools/bodies/<body>.json: "blood" (cloth and skin), "armor" (blood, soot, bright scratches), "bruise" (no blood: Little Mac), and
"seed", another number for another set. "skins": every picture to do, when the body has more than one.
"""
import argparse, os, re, sys
import cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mesh, port

LEFT_LAST = ['head', 'collar', 'torso', 'thigh_l', 'shin_l', 'foot_l', 'uarm_l', 'farm_l', 'thigh_r', 'shin_r', 'foot_r', 'uarm_r', 'farm_r']     # where two pieces share a spot of the picture the right one is kept
EYE = 165.0


def texels(uv, tris, W, H, P, N):
    """every texel a mesh covers (and one round it): (y, x, place, normal)"""
    M = np.zeros((H, W), bool); X = np.zeros((H, W, 6), np.float32); Q = np.c_[P, N]
    for t in tris:
        a = uv[t] * (W, H) - .5; off = np.floor(uv[t].min(0)) * (W, H); a = a - off
        x0, y0 = np.floor(a.min(0)).astype(int) - 1; x1, y1 = np.ceil(a.max(0)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W - 1), min(y1, H - 1)
        if x1 < x0 or y1 < y0: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); d = (a[1, 0] - a[0, 0]) * (a[2, 1] - a[0, 1]) - (a[2, 0] - a[0, 0]) * (a[1, 1] - a[0, 1])
        if abs(d) < 1e-9: continue
        v = ((gx - a[0, 0]) * (a[2, 1] - a[0, 1]) - (a[2, 0] - a[0, 0]) * (gy - a[0, 1])) / d; w = ((a[1, 0] - a[0, 0]) * (gy - a[0, 1]) - (gx - a[0, 0]) * (a[1, 1] - a[0, 1])) / d; u = 1 - v - w
        size = max(np.ptp(a[:, 0]), np.ptp(a[:, 1]), 1); e = 1.2 / size; m = (u > -e) & (v > -e) & (w > -e); inside = (u >= 0) & (v >= 0) & (w >= 0); m &= inside | ~M[y0:y1 + 1, x0:x1 + 1]
        if not m.any(): continue
        X[y0:y1 + 1, x0:x1 + 1][m] = u[m][:, None] * Q[t[0]] + v[m][:, None] * Q[t[1]] + w[m][:, None] * Q[t[2]]; M[y0:y1 + 1, x0:x1 + 1][m] = True
    y, x = np.nonzero(M); return y, x, X[y, x, :3], X[y, x, 3:]


def noise(p, seed):
    """smooth noise in space, 0 to 1"""
    p = p + 137.0; i = np.floor(p).astype(np.int64); f = (p - i).astype(np.float32); f = f * f * (3 - 2 * f); o = 0
    for c in range(8):
        d = np.array([c & 1, c >> 1 & 1, c >> 2 & 1]); q = i + d; h = (q[:, 0] * 73856093 ^ q[:, 1] * 19349663 ^ q[:, 2] * 83492791 ^ seed * 2654435761) & 0xffffffff
        h = ((h ^ h >> 13) * 1274126177) & 0xffffffff; o = o + ((h ^ h >> 16) & 0xffff) / 65535.0 * np.prod(np.where(d, f, 1 - f), 1)
    return o.astype(np.float32)
fbm = lambda p, s: (noise(p, s) * .5 + noise(p * 2.1, s + 1) * .3 + noise(p * 4.3, s + 2) * .2)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


class Piece:
    """what is painted on one piece: blood 0 to 1 (thicker is darker), bruise, soot, bright scratches, open cuts, dirt"""
    def __init__(s, p, n, tris, P, rng, keep):
        s.p, s.n, s.rng, s.keep = p, n, rng, keep; s.L = {k: np.zeros(len(p), np.float32) for k in ('blood', 'bruise', 'soot', 'scratch', 'cut', 'dirt')}
        a, b, c = P[tris[:, 0]], P[tris[:, 1]], P[tris[:, 2]]; ar = np.linalg.norm(np.cross(b - a, c - a), axis=1); s.tri = (a, b, c, ar / ar.sum()); s.P = P
    def spot(s, lo=0.0, hi=1.0, front=None):
        """a place on the piece: lo to hi along its length from the top, on its front (+x), if asked"""
        a, b, c, ar = s.tri; z0, z1 = s.P[:, 2].max(), s.P[:, 2].min()
        for _ in range(400):
            i = s.rng.choice(len(ar), p=ar); u, v = s.rng.random(2)
            if u + v > 1: u, v = 1 - u, 1 - v
            q = a[i] + (b[i] - a[i]) * u + (c[i] - a[i]) * v; n = np.cross(b[i] - a[i], c[i] - a[i]); t = (z0 - q[2]) / max(z0 - z1, 1e-6)
            if lo <= t <= hi and (front is None or n[0] * front > 0 or -n[0] * front > 0 and False): return q
        return q
    def add(s, k, m): s.L[k] = np.maximum(s.L[k], m * s.keep)
    def splash(s, r, at=None, k='blood', drops=26, run=.55, strong=1.0, **w):
        q = s.spot(**w) if at is None else at; near = np.linalg.norm(s.p - q, axis=1) < r * 5.5
        if not near.any(): return q
        d = s.p[near] - q; d[:, 2] = np.where(d[:, 2] < 0, d[:, 2] * run, d[:, 2]); seed = int(s.rng.integers(1 << 30)); R = np.linalg.norm(d, axis=1)
        e = R + r * 1.15 * (fbm(s.p[near] * 2.4 / r, seed) - .5) + r * .30 * (noise(s.p[near] * 9 / r, seed + 9) - .5); m = np.zeros(len(s.p), np.float32); m[near] = strong * (.25 + .75 * step(0, .8 * r, r - e)) * step(-.06 * r, .05 * r, r - e)
        for _ in range(drops):                                      # what flew off it
            v = s.rng.normal(size=3); v /= np.linalg.norm(v); c = q + v * r * (1.05 + s.rng.exponential(.75)); rr = r * s.rng.choice([.05, .07, .10, .16]); dd = s.p[near] - c; m[near] = np.maximum(m[near], .8 * strong * step(-.25 * rr, .25 * rr, rr - np.linalg.norm(dd, axis=1)))
        s.add(k, m); return q
    def runs(s, q, r, n=3):
        """a few thin lines running down from it"""
        for _ in range(n):
            x = q + (s.rng.uniform(-.6, .6) * r, s.rng.uniform(-.6, .6) * r, 0); L = r * s.rng.uniform(1.5, 3.2); w = .10 + .10 * s.rng.random(); d = s.p - x; t = np.clip(-d[:, 2] / L, 0, 1); wob = .35 * r * (noise(np.c_[s.p[:, 2] * .55, s.p[:, 2] * 0, s.p[:, 2] * 0], int(s.rng.integers(1 << 30))) - .5)
            h = np.hypot(d[:, 0] + wob, d[:, 1] + wob); near = (np.linalg.norm(d, axis=1) < L * 1.2) & (d[:, 2] < .3); s.add('blood', np.where(near, .85 * step(-.08, .05, w * (1 - .55 * t) - np.minimum(h, 9)) * (d[:, 2] > -L), 0).astype(np.float32))
    def line(s, k, length, width, at=None, down=.4, **w):
        q = s.spot(**w) if at is None else at; i = np.argmin(np.linalg.norm(s.p - q, axis=1)); n = s.n[i] / max(np.linalg.norm(s.n[i]), 1e-6); v = s.rng.normal(size=3) * (1, 1, down); v -= n * (v @ n); v /= max(np.linalg.norm(v), 1e-6)
        d = s.p - q; t = d @ v; bend = .10 * length * np.sin(t / length * 3 + s.rng.random() * 6); side = np.cross(n, v); a = np.abs(d @ side - bend); near = (np.abs(t) < length / 2) & (np.abs(d @ n) < 2.2); taper = 1 - (2 * np.abs(t) / length) ** 2
        s.add(k, np.where(near, step(-.05, .03, width * np.maximum(taper, 0) - a), 0).astype(np.float32)); return q


HOW = {  # piece: (blood splashes hurt, badly; the biggest, cm)
    'torso': (3, 10, 6.5), 'uarm': (1, 4, 3.8), 'farm': (1, 5, 3.3), 'thigh': (1, 4, 4.8), 'shin': (0, 3, 3.6), 'head': (1, 3, 3.0), 'collar': (0, 2, 2.8), 'foot': (0, 1, 2.6)}


def paint(pc, name, level, style):
    k = name.split('_')[0]; one, two, big = HOW[k]; n = one if level == 1 else two; r = pc.rng
    where = dict(lo=.08, hi=.80) if k == 'farm' else dict(lo=.12, hi=.92)
    for i in range(two):                                            # drawn in one order at both levels, so the first picture's are in the second
        size = big * (1 - .55 * i / two) * r.uniform(.72, 1.0) * (1.35 if level == 2 and i < one else 1); st = r.bit_generator.state
        if i < n:
            if style == 'bruise': pc.splash(size * 1.1, k='bruise', drops=0, run=1.0, strong=.85 if level == 2 else .6, **where)
            else:
                q = pc.splash(size, **where); pc.runs(q, size)
        r.bit_generator.state = st; r.random(400)
    if style == 'armor':
        for i in range(5 if level == 1 else 14): pc.line('scratch', r.uniform(3, 9), r.uniform(.05, .13), **where)
        if k in ('torso', 'uarm', 'thigh') and level == 2: pc.splash(big * 1.5, k='soot', drops=0, run=1.0, **where)
    elif style == 'blood':
        for i in range(1 if level == 1 else 4):
            if k in ('farm', 'uarm', 'torso', 'head', 'thigh'):
                q = pc.line('cut', r.uniform(3.0, 5.5), .13, **where)
                if level == 2: pc.runs(q, 1.6, 2)
    elif level == 2 and k in ('head', 'torso', 'farm'): pc.line('cut', 2.2, .09, **where)
    if level == 2 or style != 'bruise': pc.add('dirt', (.35 if level == 1 else .75) * step(.42, .72, fbm(pc.p * .16, 77)))


def mix(base, L):
    """the layers over a clean skin (0 to 1), its own weave and shading kept under them"""
    lum = base.max(-1, keepdims=True); o = base; one = lambda k: L[k][..., None]; soft = cv2.GaussianBlur(lum[..., 0], (0, 0), 6)[..., None]; grain = np.clip(lum / np.maximum(soft, .03), .55, 1.35)
    o = o * (1 - .38 * one('dirt')) + np.float32([.05, .04, .03]) * .30 * one('dirt')
    b = one('bruise'); o = o * (1 - b) + b * o * (np.float32([.80, .50, .58]) * np.clip(b * 1.3, 0, 1) + np.float32([.95, .80, .55]) * (1 - np.clip(b * 1.3, 0, 1)))
    s = one('soot'); o = o * (1 - .78 * s)
    c = one('scratch'); o = o * (1 - .8 * c) + .8 * c * np.clip(lum * .5 + .42, 0, .85)
    B = one('blood'); wet = np.float32([.33, .028, .022]) * (1 - B) + np.float32([.13, .010, .010]) * B; o = o * (1 - .92 * np.minimum(B * 2.2, 1)) + wet * grain * .92 * np.minimum(B * 2.2, 1)
    c = one('cut'); o = o * (1 - c) + np.float32([.13, .006, .008]) * c
    return np.clip(o, 0, 1)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); ap.add_argument('body'); ap.add_argument('--repo'); ap.add_argument('--show'); a = ap.parse_args()
    c = port.load(a.body); top = port.root(c, a.repo); j = lambda *p: os.path.join(top, *p); w = c.get('wounds', {}); style, seed = w.get('style', 'blood'), w.get('seed', 1)
    u = EYE / float(re.search(r'EYEHEIGHT = ([\d.]+)', open(j(c['consts'])).read())[1]); sk = w.get('skins', [c['skin']]); W, H = Image.open(j(sk[0])).size; out = []
    pieces = []
    for n in LEFT_LAST:
        f = j(c['parts'], n + '.md3')
        if not os.path.exists(f): continue
        s = mesh.join(mesh.read(f)); P, N = s['pos'][0] * u, s['nrm'][0]; pieces.append((n, s['tris'], P, *texels(s['uv'], s['tris'], W, H, P, N)))
    for level in (1, 2):
        L = {k: np.zeros((H, W), np.float32) for k in ('blood', 'bruise', 'soot', 'scratch', 'cut', 'dirt')}
        for i, (n, tris, P, y, x, p, nn) in enumerate(pieces):
            keep = np.ones(len(p), np.float32)
            if n.startswith('farm'): t = (P[:, 2].max() - p[:, 2]) / np.ptp(P[:, 2]); keep = 1 - step(.70, .88, t)
            pc = Piece(p, nn, tris, P, np.random.default_rng(seed * 100 + i), keep); paint(pc, n, level, style)
            for k in L: L[k][y, x] = pc.L[k]
        for q in sk:
            im = np.asarray(Image.open(j(q)).convert('RGB'), np.float32) / 255; o = (mix(im, L) * 255 + .5).astype(np.uint8); dst = j(os.path.splitext(q)[0] + '_d%d.png' % level)
            Image.fromarray(o).save(dst, 'JPEG', quality=93, subsampling=0); out.append((dst, os.path.getsize(dst) // 1024))      # (a JPEG inside, whatever its name says: the engine looks)
        if a.show: Image.fromarray(o).save(a.show.replace('.png', '%d.png' % level))
    print('%s: %s; %s' % (a.body, style, ', '.join('%s %d KB' % (os.path.basename(f), k) for f, k in out)))

if __name__ == '__main__': main()
