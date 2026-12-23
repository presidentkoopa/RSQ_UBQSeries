#!/usr/bin/env python3
"""TOOL ONLY. NEON ON THE BOWLING WALLS (owner 2026-12-23 14:48: "Some decorations on the bowling lane wall pleas"): bent tubes on dark steel, plain pins and a ball (15:04: "just simple pins and a ball ...
Can the neon pins breathe?"). Same maker as the lanes (lanes.py Kit); their breath is shaders/rsqas/lanewall.fp.
    lanewall.py [left right over]     models, skins, MODELDEF.lanewall, GLDEFS.lanewall"""
import math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); import lanes as K
from lanes import A3, Pi, VIO, CYA, PNK, AMB, RED
BONE = A3(1, .86, .66); GRN = A3(.35, 1, .45)
def curve(P, n=8, closed=False):                                  # through its points, round
    P = np.asarray(P, float); m = len(P); o = []
    for i in range(m if closed else m - 1):
        a, b, c, d = (P[(i + k) % m] if closed else P[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2))
        for t in np.arange(n) / n: o.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: o.append(P[-1])
    return np.array(o)
def arc(c, r, a0, a1, n=20, sq=1.): t = np.linspace(a0, a1, n) * Pi / 180; return np.stack([c[0] + r * np.cos(t), c[1] + r * sq * np.sin(t)], 1)
class Art:
    def __init__(s): s.t = []
    def add(s, P, c, r=.62, closed=False, w=1.): s.t.append((np.asarray(P, float), c, r, closed, w)); return s
    def group(s, f, at, turn=0, k=1., flip=False):
        b = Art(); f(b); a = math.radians(turn); R = np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])
        for P, c, r, cl, w in b.t: s.t.append(((P * (-1 if flip else 1, 1) * k) @ R.T + at, c, r, cl, w))
        return s
PIN = [(0, 38), (3.6, 36.8), (5.3, 33), (4.9, 29), (3.4, 25.2), (3.3, 22), (5.2, 17), (6.9, 12), (6.7, 7), (4.9, 2), (3.6, 0)]
def pin(a):                                                       # a pin, and its two red bands (owner 15:04: "just simple pins and a ball")
    a.add(curve(PIN + [(-x, y) for x, y in PIN[:0:-1]], 4, True), BONE, .60, True); a.add(curve([(-3.5, 25.9), (0, 25.1), (3.5, 25.9)], 5), RED, .46); a.add(curve([(-3.3, 23.1), (0, 22.3), (3.3, 23.1)], 5), RED, .46)
def ball(R=22.):
    def f(a):
        a.add(arc((0, 0), R, 0, 360, 48)[:-1], CYA, .80, True, 1.15); a.add(arc((0, 0), R - 3.2, 118, 172, 12), CYA, .44, False, .7)
        for x, y, r in ((3.5, 10.5, 2.5), (11, 8, 2.5), (5, 1.8, 3.1)): a.add(arc((x, y), r, 0, 360, 13)[:-1], PNK, .46, True)
    return f
def star(R, n=8, c=AMB, c2=PNK):                                  # the nineteen-fifties' kind: long and short rays round nothing
    def f(a):
        for i in range(n):
            t = i / n * 2 * Pi + .2; q = R if i % 2 == 0 else R * .55; d = np.array([math.cos(t), math.sin(t)]); a.add([d * R * .24, d * q * .6, d * q], c if i % 2 == 0 else c2, .42)
        a.add(arc((0, 0), R * .13, 0, 360, 9)[:-1], CYA, .36, True)
    return f
def boomerang(c): return lambda a: a.add(curve([(-13, -4), (-9, 1.5), (0, 7.6), (9, 1.5), (13, -4), (9, -5.4), (0, 1), (-9, -5.4)], 5, True), c, .5, True)
def left():                                                       # 0..430 along, 0..84 up: the ball on its way
    a = Art()
    for i, (dy, c, L) in enumerate(((19, VIO, 128), (10, PNK, 150), (0, RED, 118), (-10, AMB, 142), (-19, PNK, 104))):
        x = 182; a.add(curve([(x - math.sqrt(max(0, 24 ** 2 - dy ** 2)) - 3, 38 + dy), (x - 24 - L * .33, 38 + dy * 1.25 + 5 * math.sin(i)), (x - 24 - L * .66, 38 + dy * 1.4 - 4 * math.cos(i * 2)), (x - 24 - L, 38 + dy * 1.1 + 4)], 9), c, .6)
    a.group(ball(), (184, 38), -8)
    for i, x in enumerate((258, 292, 326, 360, 394)): a.group(pin, (x, 16), 0, 1.18)
    a.group(star(13), (36, 66), 10); a.group(star(10, c=CYA, c2=AMB), (126, 74), 30, .9); a.group(star(9), (234, 72), 0); return a
def right():                                                      # pins in a row, one lit from the next
    a = Art()
    for i in range(9): a.group(pin, (47 + i * 42, 14), 0, 1.22)
    for i in range(8): a.group(boomerang((CYA, PNK)[i % 2]) if i % 2 == 0 else star(8.5, c=AMB, c2=PNK), (68 + i * 42, 70 if i % 2 == 0 else 72), 14 if i % 4 == 0 else -14)
    return a
def over():                                                       # 240 wide, 76 high, over the pits: it goes through them
    a = Art(); a.group(ball(21), (120, 36), 0)
    for x, y, t, f in ((78, 20, 20, False), (40, 20, 50, False), (162, 20, -20, True), (200, 20, -50, True)): a.group(pin, (x + (6 if f else -6), y), t, .9, f)
    for t in (150, 168, 186, 204, -24, -6, 12, 30, 72, 90, 108): d = np.array([math.cos(math.radians(t)), math.sin(math.radians(t))]); a.add([np.array([120, 36]) + d * 26, np.array([120, 36]) + d * 29.5, np.array([120, 36]) + d * (33 if t % 36 else 37)], AMB if t % 36 else PNK, .46)
    a.group(star(11), (16, 62), 0); a.group(star(11), (224, 62), 24); return a
W = dict(left=(left, 430, 84), right=(right, 430, 84), over=(over, 240, 78))
def panel(p, u, v, w, h):
    c, e = K.steel(p, u, v, w, h); s = np.minimum(u, w - u); b = np.minimum(v, h - v); a, q = np.minimum(np.abs(u - 3), np.abs(w - 3 - u)), np.minimum(np.abs(v - 3), np.abs(h - 3 - v)); d = np.hypot(a, q)
    c = c * .62 * (1 - .7 * np.exp(-s / .3))[..., None] * (1 - .6 * np.exp(-np.abs(b - 1.6) / .25))[..., None] + (np.exp(-(d / .7) ** 4) * .06)[..., None]; run = K.fbm(np.stack([p[..., 0] * .5 + p[..., 1] * .5, v * .05, u * 0], -1), 1.); return K.mixc(c, A3(.055, .028, .014), K.sm(.55, .85, run) * .45), e
def make(name):
    f, w, h = W[name]; k = K.Kit('lanewall_' + name, 2048, amb=(.40, .38, .48), key=(.2, .19, .21)); x = lambda s: s - w / 2; m_ = round(w / 61.43); cuts = [(w * i / m_, w * (i + 1) / m_) for i in range(m_)]; KP = 1.0
    # the wall faces south here (as a picture hung up): along +x, out of the wall -y
    if name == 'left': put = lambda P, o=0.: np.stack([0 * P[:, 0] + 1.2 + o, x(P[:, 0]), P[:, 1]], 1); [k.quad((1.2, x(i), 0), (1.2, x(j), 0), (1.2, x(j), h), (1.2, x(i), h), panel, k=KP) for i, j in cuts]
    elif name == 'right': put = lambda P, o=0.: np.stack([0 * P[:, 0] - 1.2 - o, x(P[:, 0]), P[:, 1]], 1); [k.quad((-1.2, x(j), 0), (-1.2, x(i), 0), (-1.2, x(i), h), (-1.2, x(j), h), panel, k=KP) for i, j in cuts]
    else: put = lambda P, o=0.: np.stack([x(P[:, 0]), 0 * P[:, 0] - 1.2 - o, P[:, 1]], 1); [k.quad((x(i), -1.2, 0), (x(j), -1.2, 0), (x(j), -1.2, h), (x(i), -1.2, h), panel, k=KP) for i, j in cuts]
    n = 0
    for P, c, r, cl, m in f().t: Q = put(P, 1.5); k.tube(Q, r, K.light(c, .15 if c is RED else .7), 6, closed=cl, glow=c * 1.05 * m, reach=6.5, k=1.15, surf=n // 9); n += 1
    k.pack(); print(name, 'dots a unit', round(k.dens, 2), 'tubes', n, flush=True); K.skin('lanewall_' + name, *k.paint(gain=1.05)); return k.write()
def lumps():
    L = ['// Written by tools/arcade/forge/lanewall.py: the neon on the bowling walls (zscript/rsqas/lanewall.zs)']; G = ['// Written by tools/arcade/forge/lanewall.py']
    for n, c in (('left', 'RSQAS_LaneArtLeft'), ('right', 'RSQAS_LaneArtRight'), ('over', 'RSQAS_LaneArtOver')):
        s = 'lanewall_' + n; L += ['Model ' + c, '{', '\tPath "models/rsqas"', '\tModel 0 "%s.md3"' % s, '\tSkin 0 "%s.jpg"' % s, '\tDONTCULLBACKFACES', '\tFrameIndex BAL1 A 0 0', '}']
        G.append('HardwareShader Texture "models/rsqas/%s.jpg" { Shader "shaders/rsqas/lanewall.fp" Texture "glowmask" "models/rsqas/%s_glow.png" Texture "spill" "models/rsqas/%s_spill.jpg" }' % (s, s, s))
    open(os.path.join(K.MOD, 'MODELDEF.lanewall'), 'w').write('\n'.join(L) + '\n'); open(os.path.join(K.MOD, 'GLDEFS.lanewall'), 'w').write('\n'.join(G) + '\n')
if __name__ == '__main__':
    for n in sys.argv[1:] or W: print(n, make(n), 'triangles', flush=True)
    lumps()
