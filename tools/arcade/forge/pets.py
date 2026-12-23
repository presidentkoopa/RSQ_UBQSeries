#!/usr/bin/env python3
"""TOOL ONLY. THE PEANUTS (zscript/rsqas/pets.zs): a small bowl of black steel with a worn copper lip, a heap of peanuts in it, and one peanut for the hand. Blender's python:
    pets.py
makes ArcadeSystems/models/rsqas/: nutbowl.md3 (frame A full, B half, C a last few, D empty), nut.md3, their skins, and ArcadeSystems/MODELDEF.pets.
The tools are dressing.py's own (what stands in it before its first thing is made)."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.argv = [sys.argv[0], '-', '-']; __file__ = os.path.join(HERE, 'dressing.py')
exec(compile(open(__file__).read().split('\ndef fan(')[0], __file__, 'exec'))
DEF[0] = '// Written by tools/arcade/forge/pets.py: the peanuts on the bar (zscript/rsqas/pets.zs)'
rng = np.random.default_rng(4)


def nut(n=12, rings=13):
    """a peanut in its shell, 1.5 long, along x: two bellies and a waist, a net of ridges, one end a little beaked"""
    L = np.linspace(-1, 1, rings); v = []
    for i, t in enumerate(L):
        r = .40 * math.sqrt(max(0, 1 - abs(t) ** 3.2)) * (1 - .30 * math.exp(-(t / .30) ** 2)) * (1.06 if t < 0 else .94) + .012
        for k in range(n):
            a = 2 * math.pi * k / n; q = r * (1 + .045 * math.cos(a * n / 2) + .03 * math.cos(t * 17)); v.append((t * .75, q * math.cos(a), q * math.sin(a) + .05 * t * t))
    f = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(rings - 1) for k in range(n)]
    return np.array(v), f + [tuple(range(n))[::-1], tuple(range((rings - 1) * n, rings * n))]


shell = lambda nm: mat(nm, (.62, .37, .15), .75, dirt=(.36, .19, .06), scale=5., spec=.25)
V, F = nut(16, 17); o = obj('nut', V, F, [shell('nut')]); world((.8, .8, .85), .8); lamp((2, -4, 5), (1, .86, .66), 160, .6); lamp((-4, 3, 2), (1, .55, .3), 60, .5); bake(o, 'nut', 128, 96); save(o, 'nut'); clean(); jpg('nut', 93); modeldef('RSQAS_PropNut', 'nut', 'nut.jpg')

steel = mat('bowl', (.045, .042, .05), .34, .85, dirt=(.10, .06, .04), scale=1.6, spec=.6); lip = mat('lip', (.62, .24, .08), .25, .9, dirt=(.16, .07, .03), scale=4.)
ps = [(*lathe([(0, 0), (1.55, 0), (1.7, .12), (1.62, .3), (2.5, .85), (3.15, 1.75), (3.3, 2.55)], 28), 0), (*lathe([(3.3, 2.55), (3.42, 2.66), (3.36, 2.8), (3.2, 2.74), (3.12, 2.6)], 28), 1), (*lathe([(3.12, 2.6), (2.95, 1.75), (2.3, .95), (1.3, .5), (0, .42)], 28), 0)]
nb = sum(len(p[0]) for p in ps); V0, F0 = nut(8, 9); own = []; put = []
# from the bottom up, each on the ones under it: a nut lies where the heap is lowest
spots = []
for layer, (cnt, r1) in enumerate(((7, 1.55), (9, 2.05), (8, 1.75), (4, .95), (1, .1))):
    for k in range(cnt): a = 2 * math.pi * k / cnt + layer * .7 + rng.uniform(-.2, .2); r = r1 * (1 if k % 3 or cnt < 5 else .35) * rng.uniform(.9, 1.05); spots.append((r * math.cos(a), r * math.sin(a), .85 + .52 * layer, layer))
for x, y, z, layer in spots:
    a, b, c = rng.uniform(0, 2 * math.pi), rng.uniform(-.42, .42), rng.uniform(0, 6.28); X = V0.copy()
    R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]) @ np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]]) @ np.array([[1, 0, 0], [0, math.cos(c), -math.sin(c)], [0, math.sin(c), math.cos(c)]])
    X = X @ R.T * .88 + (x, y, z); ps.append((X, F0, 2)); put.append(layer)
V, F, I = join(*ps); own = np.full(len(V), -1)
for n, l in enumerate(put): own[nb + n * len(V0):nb + (n + 1) * len(V0)] = l
o = obj('nutbowl', V, F, [steel, lip, shell('nuts')], I); studio(STRIPS, .9); lamp((3, -6, 8), (1, .84, .62), 520, .6); lamp((-6, 4, 5), (1, .45, .2), 200, .5); bake(o, 'nutbowl', 1024, 40)
P0 = np.array(V, float); key = {tuple(np.round(p, 3)): own[i] for i, p in enumerate(P0)}
def level1(top):                                 # what is over that layer is gone: drawn as nothing, under the foot
    def f(P):
        Q = np.array(P, float).copy()
        for i, p in enumerate(P):
            if key.get(tuple(np.round(p, 3)), -1) > top: Q[i] = (0, 0, .2)
        return Q / (1, 1, TALL)
    return f
save(o, 'nutbowl', frames=[level1(t) for t in (9, 2, 0, -1)]); clean(); jpg('nutbowl', 93); modeldef('RSQAS_PropNutBowl', 'nutbowl', 'nutbowl.jpg', False, False, 4)
open(os.path.join(MOD, 'MODELDEF.pets'), 'w').write('\n'.join(DEF) + '\n')
