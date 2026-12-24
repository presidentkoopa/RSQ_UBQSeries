#!/usr/bin/env python3
"""WHERE A HAND STOPS (2026-12-24, his list: "Hands stop at walls", "Hands stop at your own body").
Measured from the models, written as zscript/rsqav/touch_data.zs:
  the hand   for each body, open (frame 0) and closed (frame 3): which way the palm looks, which way the fingers go, and its outermost points in
             twenty directions. A plane that none of those is behind is a plane the hand is not in. A right hand's; the left is its mirror (y).
  the torso  ten bands from the bottom up: how far it goes back, forward and to the side of the neck at that height (an oval each).
  python3 tools/touch.py"""
import os, struct
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
BODIES = ('rsqav', 'rsqavdg'); N = 10
def verts(name, frame=0):
    d = open(os.path.join(ROOT, 'models', name), 'rb').read(); ns = struct.unpack('<i', d[84:88])[0]; o = struct.unpack('<i', d[100:104])[0]; V = []
    for _ in range(ns):
        h = struct.unpack('<10i', d[o + 68:o + 108]); n = h[3]
        V.append(np.frombuffer(d, '<i2', n * 4, o + h[8] + frame * n * 8).reshape(-1, 4)[:, :3] / 64.0); o += h[9]
    return np.vstack(V)
def way(P):
    """the palm's way (toward the other hand, +y) and the fingers' (forward, +x) of an open hand: its thin axis and its long one"""
    _, _, v = np.linalg.svd(P - P.mean(0), full_matrices=False)
    n = v[2] * np.sign(v[2][1]); f = np.array([1.0, 0, 0]) * 0.5 + v[0] * np.sign(v[0][0]); f -= n * (f @ n); return n, f / np.linalg.norm(f)
dirs = [(x, y, z) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if (x, y, z) != (0, 0, 0) and abs(x) + abs(y) + abs(z) != 2] + [(1, 1, 0), (1, -1, 0), (1, 0, 1), (1, 0, -1)]
out = ['// Written by tools/touch.py: do not edit. Where a hand and the torso end, measured from their models (gestures.zs).', 'class RSQAV_Touch', '{']
ns, fs, pts, bands, tops = [], [], [], [], []
for b in BODIES:
    n, f = way(verts(b + '/hand_r.md3')); ns += list(n); fs += list(f)
    for fr in (0, 3):
        P = verts(b + '/hand_r.md3', fr)
        for d in dirs + [tuple(n), tuple(f)]: pts += list(P[int(np.argmax(P @ np.array(d, float)))])
    T = verts(b + '/torso.md3'); z0, z1 = float(T[:, 2].min()), 0.0; tops += [z0, (z1 - z0) / N]
    from_sh = 9.4                                              # no wider than the ribs: the shoulder's cap is the arm's
    for i in range(N):
        a, c = z0 + (z1 - z0) * i / N, z0 + (z1 - z0) * (i + 1) / N
        q = T[(T[:, 2] >= a - 0.3) & (T[:, 2] <= c + 0.3)]; m = q[abs(q[:, 1]) < 6]
        bands += [m[:, 0].min(), m[:, 0].max(), min(from_sh, abs(q[:, 1]).max())]
K = len(dirs) + 2
# (a table lives in the function that reads it: a static function cannot see a class's own)
def table(fn, L, w):
    return ['\tstatic clearscope double %s(int i)' % fn, '\t{', '\t\tstatic const double T[] = {'] + ['\t\t\t' + ', '.join('%.2f' % x for x in L[k:k + w]) + (',' if k + w < len(L) else '') for k in range(0, len(L), w)] + ['\t\t};', '\t\treturn T[i];', '\t}']
out += ['\tconst PTS = %d;           // points a hand; %d bands a torso' % (K, N), '\tconst BANDS = %d;' % N]
for nm, L, w in (('PalmN', ns, 3), ('FingerN', fs, 3), ('HandN', pts, 12), ('Torso', bands, 9), ('Foot', tops, 2)): out += table(nm, L, w)
out += ['\tstatic clearscope Vector3 Palm3(int b, double m) { return (PalmN(b * 3), PalmN(b * 3 + 1) * m, PalmN(b * 3 + 2)); }',
        '\tstatic clearscope Vector3 Along3(int b, double m) { return (FingerN(b * 3), FingerN(b * 3 + 1) * m, FingerN(b * 3 + 2)); }',
        '\tstatic clearscope Vector3 Pt(int b, int shut, int i, double m) { int k = ((b * 2 + shut) * PTS + i) * 3; return (HandN(k), HandN(k + 1) * m, HandN(k + 2)); }', '}']
open(os.path.join(ROOT, 'zscript/rsqav/touch_data.zs'), 'w').write('\n'.join(out) + '\n')
print('touch_data.zs: %d points a hand; palms' % K, np.round(ns, 2), 'fingers', np.round(fs, 2))
