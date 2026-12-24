#!/usr/bin/env python3
"""THE TOMBSTONE IN VOXELS (owner 2026-12-23 07:27: "use a voxel tombstone not tilted to the left"). No pack of ours had one, so it is RSQ Graveyard's own straight one
(gy_tomb4.png, Captain J) made solid: every dot of his picture is a column of voxels in his color, enlarged once by Scale2x (the sprite-to-cube way). Only the depth
is new, and it is read off the picture: its dark letters and lines and the dark panel in its foot are cut in, the foot's four sloping rows step out.
    python3 tools/arcade/stone_vox.py     -> models/rsqas/tombstone.md3, tombstone.png (his colors), tombgold.png (RSQ Graveyard's gold), graphics/rsqas/stone/RQTOMB.png"""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from bake_marine import write_md3
ROOT = os.path.join(HERE, '..', '..'); MOD = os.path.join(ROOT, 'ArcadeSystems')
src = np.asarray(Image.open(os.path.join(ROOT, 'Graveyard', 'graphics', 'gy_tomb4.png')).convert('RGBA')).astype(int)
H, W = src.shape[:2]
dark = src[..., :3].sum(-1) // 3
half = np.zeros((H, W), int)                            # how far each dot stands out from the stone's middle, in half dots
for y in range(H):
    d = 6 if y < 23 else 8 + (y - 23) * 2 if y < 27 else 14
    for x in range(W):
        if src[y, x, 3] < 128: continue
        cut = dark[y, x] < 0x80 if y < 23 else 27 < y < 33 and dark[y, x] < 0x64
        half[y, x] = d - (2 if cut and y < 23 else 3 if cut else 0)


def scale2x(a):
    p = np.pad(a, 1, mode='edge'); u, d, l, r, c = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:], a
    o = np.zeros((a.shape[0] * 2, a.shape[1] * 2), a.dtype); ok = (u != d) & (l != r)
    o[::2, ::2] = np.where(ok & (l == u), l, c); o[::2, 1::2] = np.where(ok & (u == r), r, c)
    o[1::2, ::2] = np.where(ok & (l == d), l, c); o[1::2, 1::2] = np.where(ok & (d == r), r, c)
    return o


key = (half << 24) | (src[..., 0] << 16) | (src[..., 1] << 8) | src[..., 2]; key[half == 0] = 0
key = scale2x(key); D = key >> 24; rgb = np.stack([(key >> 16) & 255, (key >> 8) & 255, key & 255], -1); h, w = D.shape
P, N, UV, T = [], [], [], []


def quad(p, n, uv):
    b = len(P); P.extend(p); N.extend([n] * 4); UV.extend(uv); T.extend([(b, b + 1, b + 2), (b, b + 2, b + 3)])


X = lambda x: (x - w / 2) / 2; Z = lambda y: (h - y) / 2                # to a looker's right, and up, in dots of the picture
used = np.zeros_like(D, bool)
for y in range(h):                                      # the faces before and behind, joined where they lie level
    for x in range(w):
        if D[y, x] == 0 or used[y, x]: continue
        x1 = x
        while x1 < w and D[y, x1] == D[y, x] and not used[y, x1]: x1 += 1
        y1 = y + 1
        while y1 < h and (D[y1, x:x1] == D[y, x]).all() and not used[y1, x:x1].any(): y1 += 1
        used[y:y1, x:x1] = True; d = D[y, x] / 2
        for s in (1, -1):
            quad([(s * d, s * X(x), Z(y1)), (s * d, s * X(x1), Z(y1)), (s * d, s * X(x1), Z(y)), (s * d, s * X(x), Z(y))], (s, 0, 0), [(x / w, y1 / h), (x1 / w, y1 / h), (x1 / w, y / h), (x / w, y / h)])
at = lambda y, x: D[y, x] if 0 <= y < h and 0 <= x < w else 0
for y in range(h):                                      # every step's side, in the color of the dot that stands out
    for x in range(w):
        if D[y, x] == 0: continue
        c = [((x + .5) / w, (y + .5) / h)] * 4
        for dy, dx in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            q = at(y + dy, x + dx)
            if q >= D[y, x]: continue
            for s in (1, -1):
                a, b = s * q / 2, s * D[y, x] / 2
                if dx: e = s * X(x + (dx > 0)); quad([(a, e, Z(y + 1)), (b, e, Z(y + 1)), (b, e, Z(y)), (a, e, Z(y))], (0, s * dx, 0), c)
                else: e = Z(y + (dy > 0)); quad([(a, s * X(x), e), (b, s * X(x), e), (b, s * X(x + 1), e), (a, s * X(x + 1), e)], (0, 0, -dy), c)
out = os.path.join(MOD, 'models', 'rsqas')
write_md3(os.path.join(out, 'tombstone.md3'), 'tombstone', [(np.array(P, float), np.array(N, float))], [('stone', np.arange(len(P)), T, np.array(UV))])
f = rgb.astype(np.uint8); f[D == 0] = (150, 150, 150)
lum = (rgb * (.30, .59, .11)).sum(-1, keepdims=True); g = np.clip(lum * (1.40, 1.02, .26), 0, 255).astype(np.uint8)       # Graveyard/trnslate.txt gy_gold, darker: this stone is lighter than the one it was made for
# IT BREATHES (owner 2026-12-24): "it should be heavenly": a pale stone, dull gold in what is cut in it: the letters and lines, and what they throw round them, in two colors that are added
from PIL import ImageFilter
cutin = ((rgb.sum(-1) // 3 < 0x80) & (D > 0)); cutin[46:] = False
mask = np.asarray(Image.fromarray((cutin * 255).astype(np.uint8)).resize((w * 8, h * 8), Image.NEAREST), float) / 255
throw = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(20)), float) / 255
for n, c in (('tombvein.png', (225, 150, 40)), ('tombrose.png', (235, 200, 130))):
    v = np.clip((mask * 0.95 + throw * 0.30)[..., None] * np.array(c) + (mask ** 2)[..., None] * 34, 0, 255); Image.fromarray(v.astype(np.uint8)).save(os.path.join(out, n))
yy, xx = np.mgrid[-1:1:256j, -1:1:256j]; k = np.clip(1 - np.hypot(xx, yy), 0, 1) ** 1.8
import io, struct, zlib
b = io.BytesIO(); Image.fromarray((k[..., None] * np.array((235, 190, 110))).astype(np.uint8)).save(b, 'PNG'); b = b.getvalue(); c = b'grAb' + struct.pack('>ii', 128, 128)     # (it lies round its middle)
open(os.path.join(MOD, 'graphics', 'rsqas', 'stone', 'RQSTPOOL.png'), 'wb').write(b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:])
lm = f.astype(float).mean(-1, keepdims=True); f = np.clip(150 + (lm - 128) * .95 + np.array((40, 34, 22)), 0, 255); f[cutin] = (118, 78, 26); f = f.astype(np.uint8)
for a, n in ((f, 'tombstone.png'), (g, 'tombgold.png')): Image.fromarray(a).resize((w * 8, h * 8), Image.NEAREST).save(os.path.join(out, n))
g1 = np.dstack([g, np.where(D > 0, 255, 0).astype(np.uint8)]); Image.fromarray(g1).save(os.path.join(MOD, 'graphics', 'rsqas', 'stone', 'RQTOMB.png'))      # the CONTINUE screen's, gold
print('tombstone', len(P), 'points', len(T), 'triangles', w, 'x', h)
