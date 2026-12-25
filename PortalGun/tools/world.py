#!/usr/bin/env python3
"""TOOL ONLY. The hole and its rim, as models: they look along +x, the top is +z. Map units."""
import os, sys, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..', '..', 'Avatar', 'tools')]
import mesh
from PIL import Image
M = os.path.join(HERE, '..', 'models', 'rsqpg'); W, H, N = 24.0, 36.0, 64
def wind(p, n, t):
    r = mesh.read(os.path.join(HERE, '..', '..', 'Avatar', 'models', 'rsqav', 'held_hand.md3'))[0]; s = lambda p, n, t: np.sign((np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]) * n[t[:, 0]]).sum())
    return t if s(p, n, t) == s(r['pos'][0], r['nrm'][0], r['tris']) else t[:, ::-1]
def put(name, p, uv, t):
    n = np.tile([1., 0, 0], (len(p), 1)); mesh.write(os.path.join(M, name + '.md3'), [dict(name='a', skin='', tris=wind(p, n, t), uv=uv, pos=p[None], nrm=n[None])])
a = np.linspace(0, 2 * np.pi, N, endpoint=False)
# facing it (looking along -x, top up) the right hand side is +y: u grows with y
p = np.vstack([[0, 0, 0], np.c_[0 * a, W * np.cos(a), H * np.sin(a)]]); uv = np.c_[.5 + p[:, 1] / (2 * W), .5 - p[:, 2] / (2 * H)]
put('hole', p, uv, np.array([(0, 1 + i, 1 + (i + 1) % N) for i in range(N)]))
a = np.linspace(0, 2 * np.pi, N * 2 + 1); q = lambda k: np.c_[0 * a + (0 if k == 0 else 1.2), (W + k) * np.cos(a), (H + k) * np.sin(a)]
p = np.vstack([q(-1.2), q(9.0)]); L = len(a); uv = np.vstack([np.c_[a / (2 * np.pi), 0 * a], np.c_[a / (2 * np.pi), 0 * a + 1]])
put('rim', p, uv, np.array([x for i in range(L - 1) for x in ((i, i + 1, L + i), (i + 1, L + i + 1, L + i))]))
for n in ('night', 'rim_lab', 'rim_hell'): Image.new('RGBA', (64, 64), (255, 255, 255, 255)).save(os.path.join(M, n + '.png'))
for n, c in (('flat_lab', (150, 255, 240, 255)), ('flat_hell', (255, 150, 50, 255))): Image.new('RGBA', (8, 8), c).save(os.path.join(M, n + '.png'))
v = np.array([[7, 0, 0], [0, 1.5, 0], [0, 0, 1.5], [0, -1.5, 0], [0, 0, -1.5], [-9, 0, 0]], float); t = np.array([x for i in range(4) for x in ((0, 1 + i, 1 + (i + 1) % 4), (5, 1 + (i + 1) % 4, 1 + i))]); n = v / np.linalg.norm(v, axis=1, keepdims=True)
mesh.write(os.path.join(M, 'bolt.md3'), [dict(name='a', skin='', tris=t if (np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]) * n[t[:, 0]]).sum() * -1 > 0 else t[:, ::-1], uv=np.full((6, 2), .5), pos=v[None], nrm=n[None])])
