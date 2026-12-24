#!/usr/bin/env python3
"""TOOL ONLY. IS EVERYTHING SEATED? (owner 2026-12-24 08:17: "many props in the break room aren't properly seated. drinks hover over the bar counter for example".)
For each small thing: the real height of the surface under it, off the furniture's own mesh, against where the script puts it. A mesh's height in the game is its own divided by
the engine's pixel stretch, 1.2 (models.cpp: every MD3, CORRECTPIXELSTRETCH or not). Prints what floats (+) or sinks (-), in map units; over 0.12 is seen in a headset."""
import math, os, re, struct, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); os.chdir(HERE); sys.path.insert(0, HERE); sys.argv = sys.argv[:1]
import room as R
A = R.A; Z = R.Z; M = {}
TALL = {}                      # a mesh's own Scale upwards, from MODELDEF
import glob
for q in glob.glob(A + 'MODELDEF.*'):
    for b in re.findall(r'(?ms)^Model\s+\w+\s*\{(.*?)^\}', open(q).read()):
        g = re.search(r'Model\s+0\s+"([^"]+)"', b); d = re.search(r'Path\s+"models/rsqas/?([^"]*)"', b); k = re.search(r'(?m)^\s*Scale\s+\S+\s+\S+\s+([\d.]+)', b)
        if g: TALL.setdefault((d[1] + '/' if d and d[1] else '') + g[1], float(k[1]) if k else 1.)
def mesh(f, frame=0):
    if (f, frame) in M: return M[f, frame]
    d = open(A + 'models/rsqas/' + f, 'rb').read(); so = struct.unpack_from('<i', d, 100)[0]; ns = struct.unpack_from('<i', d, 84)[0]; T = []
    for _ in range(ns):
        _, nf, _, nv, nt, ot, _, os_, ox, e = struct.unpack_from('<10i', d, so + 68); t = np.frombuffer(d, '<i4', nt * 3, so + ot).reshape(-1, 3)
        v = np.frombuffer(d, '<i2', nv * 4, so + ox + (frame % nf) * nv * 8).reshape(-1, 4)[:, :3] / 64.; T.append(v[t]); so += e
    M[f, frame] = np.concatenate(T) * np.array([1, 1, TALL.get(f, 1.)]); return M[f, frame]
FURN = [(f[len('RSQAS_Prop'):], x, y, t) for f, x, y, t in zip(R.WHAT, R.PX, R.PY, R.TURN)] + [('bar', 620, 170, 90), ('pool', 880, 152, 0), ('hockey', -380, -125, 0), ('bowlreturn', 978, 449, 0)] + [('booth', 830 + 80 * i, 72, 180) for i in range(3)] + [('stool', 525 + 36 * i, 140, 90) for i in range(6)]
NAME = dict(Couch2='couch', Well='well', Chair='chair', Lava='lava', Arc='arc', Monstera='monstera', Snake='snake', Cactus='cactus', Side='side', Arcade='arcade', Jukebox='jukebox', Booth='booth')
def surface(x, y, near):
    """the surface under (x, y) nearest to the height `near`"""
    best = None
    for n, fx, fy, t in FURN:
        if math.hypot(x - fx, y - fy) > 140: continue
        T = mesh(NAME.get(n, n) + '.md3'); a = math.radians(-t); dx, dy = x - fx, y - fy; u, v = dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a)
        p, q, r = T[:, 0], T[:, 1], T[:, 2]; d = (q[:, 0] - p[:, 0]) * (r[:, 1] - p[:, 1]) - (r[:, 0] - p[:, 0]) * (q[:, 1] - p[:, 1]); ok = abs(d) > 1e-6
        with np.errstate(all='ignore'):
            b = ((u - p[:, 0]) * (r[:, 1] - p[:, 1]) - (r[:, 0] - p[:, 0]) * (v - p[:, 1])) / d; c = ((q[:, 0] - p[:, 0]) * (v - p[:, 1]) - (u - p[:, 0]) * (q[:, 1] - p[:, 1])) / d
        ok = ok & (b >= 0) & (c >= 0) & (b + c <= 1)
        for h in ((p[:, 2] + b * (q[:, 2] - p[:, 2]) + c * (r[:, 2] - p[:, 2]))[ok] / 1.2):
            if best is None or abs(h - near) < abs(best[0] - near): best = (h, n)
    return best or (0., 'floor')
foot = lambda f: mesh(f)[..., 2].min() / 1.2
def nums(f, n): return R.table(f, n)
S = []
gy = lambda k: 164
for i in range(13): S.append(('glass %d' % i, 'glass%d.md3' % i, 536 + 16 * i, 164, 31.0))
S += [('register', 'register.md3', 510, 172, 31.0), ('nut bowl', 'nutbowl.md3', 620 + 113, 170 - 3, 31.0), ('shaker', 'shaker.md3', 635, 179, 34.1), ('strainer', 'strainer.md3', 641, 179, 31.3)]
for i, (x, y, z, k) in enumerate(zip(*(nums('clutter.zs', n) for n in ('CSX', 'CSY', 'CSZ', 'CSK')))): S.append(('coaster %d' % i, 'clutter/coaster.md3', x, y, z))
for i, (x, y, z) in enumerate(zip(*(nums('smoke.zs', n) for n in ('TX', 'TY', 'TZ')))): S.append(('ashtray %d' % i, 'ashtray.md3', x, y, z))
S += [('popcorn bucket', 'clutter/bucket.md3', 737, 405, 14.06), ('chalk', 'clutter/chalk.md3', 917.4, 131.2, 24.2), ('puck', 'hockeypuck.md3', -380, -125, 22.7), ('mallet', 'hockeymallet.md3', -380, -145, 22.7)]
for i, (x, y, z) in enumerate(zip(*(nums('clutter.zs', n) for n in ('RGX', 'RGY', 'RGZ')))): S.append(('ring %d' % i, None, x, y, z))
if __name__ == '__main__':
    bad = 0
    for n, f, x, y, z in S:
        if n == 'ashtray 4': x, y = 1196 + 16, 92 + 6
        if f and not os.path.exists(A + 'models/rsqas/' + f): print('no mesh', f); continue
        h, on = surface(x + .003, y + .007, z); lo = z + (foot(f) if f else 0); gap = lo - h; bad += abs(gap) > .12
        print('%s%-16s on %-10s %7.2f, its foot at %7.2f: %+.2f' % ('  ' if abs(gap) <= .12 else '* ', n, on, h, lo, gap))
    print(bad, 'not seated')
