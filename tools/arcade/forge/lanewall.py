#!/usr/bin/env python3
"""TOOL ONLY. NEON ON THE BOWLING WALLS (owner 2026-12-23 14:48: "Some decorations on the bowling lane wall pleas"): bent tubes on dark steel, all our own drawing: a ball with horns
and a comet's tail, pins with horns that run from it, pins that dance, and the ball going through them over the pits. Same maker as the lanes (lanes.py Kit), same shader.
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
def pin(face='wide', legs=None, arms=None):
    def f(a):
        a.add(curve(PIN + [(-x, y) for x, y in PIN[:0:-1]], 4, True), BONE, .60, True); a.add(curve([(-3.6, 25.6), (0, 24.8), (3.6, 25.6)], 5), RED, .42); a.add(curve([(-3.4, 23.2), (0, 22.4), (3.4, 23.2)], 5), RED, .42)
        for s in (-1, 1): a.add(curve([(s * 3.2, 37.6), (s * 6.4, 39.6), (s * 7.2, 43.6), (s * 5.4, 46.2)], 5), RED, .50); a.add(arc((s * 2.0, 32.6), 1.15, 0, 360, 9), AMB, .34, True)
        if face == 'wide': a.add(arc((0, 28.9), 1.25, 0, 360, 9, .9), PNK, .32, True)
        else: a.add(arc((0, 30.2), 2.1, 200, 340, 8), PNK, .34)
        for P in legs or (): a.add(curve(P, 5), CYA, .42)
        for P in arms or (): a.add(curve(P, 5), CYA, .42)
    return f
RUN = dict(legs=([(-2.4, -.8), (-6, -5), (-11, -4), (-13, -7)], [(2.4, -.8), (5, -5.4), (3, -10), (7, -12)]), arms=([(-6.6, 15), (-11, 19), (-9, 25)], [(6.6, 15), (12, 17), (14, 23)]))
JIG = dict(legs=([(-2.4, -.8), (-3.4, -5), (-7, -8), (-5, -12), (-8, -12.6)], [(2.4, -.8), (8, -3), (9, -9), (12.4, -8.6)]), arms=([(-6.6, 15), (-12, 13), (-15, 19)], [(6.6, 15), (11, 21), (9, 28)]))
JOG = dict(legs=([(-2.4, -.8), (-8, -2.4), (-9.6, -8.4), (-13, -8)], [(2.4, -.8), (3.4, -6), (2, -12), (5.4, -12.8)]), arms=([(-6.6, 15), (-11, 22), (-8.4, 28.6)], [(6.6, 15), (12.6, 14), (15, 8)]))
def ball(R=22.):                                                  # he looks the way he rolls
    def f(a):
        a.add(arc((0, 0), R, 0, 360, 44)[:-1], CYA, .78, True, 1.15); a.add(arc((0, 0), R - 2.6, 110, 205, 16), VIO, .42)
        for s, x in ((1, 3), (-1, 15)): a.add(curve([(x - 6 + (0 if s > 0 else 2), 7 + (4 if s > 0 else 3.4)), (x, 7.4), (x + 4.4 * s * -1 + (4.4 if s > 0 else -4.4) * 1, 6.2)], 5), RED, .5)
        a.add(arc((2.5, 2.6), 2.9, 0, 360, 13)[:-1], AMB, .5, True); a.add(arc((13.5, 2.6), 2.5, 0, 360, 13)[:-1], AMB, .5, True)
        a.add(curve([(-3, -5), (3, -9.4), (10, -10), (16.6, -5.4)], 7), PNK, .55); a.add([(1.4, -8.6), (3.2, -5.2), (5.2, -9.7)], BONE, .34); a.add([(9.4, -10), (11.6, -6.2), (13.2, -8.7)], BONE, .34)
        a.add(curve([(-9, 20), (-15, 25.6), (-14, 33), (-8.4, 36.6)], 7), RED, .62); a.add(curve([(8.6, 20.2), (15, 25), (15.4, 32.4), (10.6, 36.6)], 7), RED, .62)
    return f
def star(R, n=8, c=AMB, c2=PNK):                                  # the nineteen-fifties' kind: long and short rays round nothing
    def f(a):
        for i in range(n):
            t = i / n * 2 * Pi + .2; q = R if i % 2 == 0 else R * .55; d = np.array([math.cos(t), math.sin(t)]); a.add([d * R * .24, d * q * .6, d * q], c if i % 2 == 0 else c2, .42)
        a.add(arc((0, 0), R * .13, 0, 360, 9)[:-1], CYA, .36, True)
    return f
def boomerang(c): return lambda a: a.add(curve([(-13, -4), (-9, 1.5), (0, 7.6), (9, 1.5), (13, -4), (9, -5.4), (0, 1), (-9, -5.4)], 5, True), c, .5, True)
def left():                                                       # 0..430 along, 0..84 up
    a = Art()
    for i, (dy, c, L) in enumerate(((19, VIO, 128), (10, PNK, 150), (0, RED, 118), (-10, AMB, 142), (-19, PNK, 104))):
        x = 172; a.add(curve([(x - math.sqrt(max(0, 24 ** 2 - dy ** 2)) - 3, 38 + dy), (x - 24 - L * .33, 38 + dy * 1.25 + 5 * math.sin(i)), (x - 24 - L * .66, 38 + dy * 1.4 - 4 * math.cos(i * 2)), (x - 24 - L, 38 + dy * 1.1 + 4)], 9), c, .6)
    a.group(ball(), (174, 38), -6); a.group(pin('wide', **RUN), (232, 24), -13, .92); a.group(pin('wide', **RUN), (281, 21), -9, .98); a.group(pin('wide', **RUN), (330, 25), -16, .92); a.group(pin('wide', **RUN), (381, 21), -11, .98)
    a.group(star(13), (36, 66), 10); a.group(star(10, c=CYA, c2=AMB), (122, 74), 30, .9); a.group(star(9), (256, 74), 0); a.group(star(11, c=PNK, c2=AMB), (412, 70), 20); return a
def right():
    a = Art()
    for i, (x, q, t, fc) in enumerate(((66, JIG, 8, 'glad'), (112, JOG, -9, 'glad'), (158, JIG, 7, 'glad'), (300, JOG, 9, 'glad'), (346, JIG, -8, 'glad'), (392, JOG, 8, 'glad'))): a.group(pin(fc, **q), (x, 18), t, 1.0, i % 2 == 1)
    a.group(ball(24), (228, 38), 4, 1.0); a.add(arc((226, 38), 33, 130, 232, 20), VIO, .5); a.add(arc((226, 38), 37.5, 140, 222, 18), PNK, .5); a.add(arc((230, 38), 33, -50, 48, 20), VIO, .5); a.add(arc((230, 38), 37.5, -42, 40, 18), PNK, .5)
    a.group(star(12), (22, 58), 0); a.group(boomerang(CYA), (89, 73), 16); a.group(boomerang(PNK), (136, 76), -14); a.group(boomerang(PNK), (322, 75), 14); a.group(boomerang(CYA), (369, 73), -16); a.group(star(12, c=CYA, c2=PNK), (418, 58), 24); return a
def over():                                                       # 240 wide, 76 high, over the pits
    a = Art(); a.group(ball(21), (120, 34), 0)
    for x, y, t, f in ((78, 18, 24, False), (42, 22, 52, False), (162, 18, -24, True), (198, 22, -52, True)): a.group(pin('wide'), (x + (6 if f else -6), y), t, .86, f)
    for t in (150, 168, 186, 204, -24, -6, 12, 30): d = np.array([math.cos(math.radians(t)), math.sin(math.radians(t))]); a.add([np.array([120, 34]) + d * 27, np.array([120, 34]) + d * (30 if t % 36 else 32), np.array([120, 34]) + d * (34 if t % 36 else 38)], AMB if t % 36 else PNK, .46)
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
    for P, c, r, cl, m in f().t: Q = put(P, 1.5); k.tube(Q, r, K.light(c, .7), 6, closed=cl, glow=c * 1.05 * m, reach=6.5, k=1.15, surf=n // 24); n += 1
    k.pack(); print(name, 'dots a unit', round(k.dens, 2), 'tubes', n, flush=True); K.skin('lanewall_' + name, *k.paint(gain=1.05)); return k.write()
def lumps():
    L = ['// Written by tools/arcade/forge/lanewall.py: the neon on the bowling walls (zscript/rsqas/lanewall.zs)']; G = ['// Written by tools/arcade/forge/lanewall.py']
    for n, c in (('left', 'RSQAS_LaneArtLeft'), ('right', 'RSQAS_LaneArtRight'), ('over', 'RSQAS_LaneArtOver')):
        s = 'lanewall_' + n; L += ['Model ' + c, '{', '\tPath "models/rsqas"', '\tModel 0 "%s.md3"' % s, '\tSkin 0 "%s.jpg"' % s, '\tDONTCULLBACKFACES', '\tFrameIndex BAL1 A 0 0', '}']
        G.append('HardwareShader Texture "models/rsqas/%s.jpg" { Shader "shaders/rsqas/neon.fp" Texture "glowmask" "models/rsqas/%s_glow.png" Texture "spill" "models/rsqas/%s_spill.jpg" }' % (s, s, s))
    open(os.path.join(K.MOD, 'MODELDEF.lanewall'), 'w').write('\n'.join(L) + '\n'); open(os.path.join(K.MOD, 'GLDEFS.lanewall'), 'w').write('\n'.join(G) + '\n')
if __name__ == '__main__':
    for n in sys.argv[1:] or W: print(n, make(n), 'triangles', flush=True)
    lumps()
