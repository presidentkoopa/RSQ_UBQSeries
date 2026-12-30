#!/usr/bin/env python3
"""The part lockers of the break room (zscript/rsqas/lockers.zs): one body, four doors with a number each, and the pictures of the grid. Run from the repo's folder: python tools/arcade/lockers.py
A model's axes are the room's: x east, y north (out of the wall, toward the player), z up. The door stands on its hinge at (0, 0, 0), shut to the west."""
import os, struct, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
A = 'ArcadeSystems/'; M = A + 'models/rsqas/'; G = A + 'graphics/rsqas/lockers/'
W, D, H = 22.0, 13.0, 62.0                       # as lockers.zs has them
COLS, ROWS, TRAY, CELL = 8, 10, 3, 2.5
T = 512

def skin(num):
    rnd = np.random.default_rng(7); n = Image.fromarray((rnd.random((T, T)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.2)); s = Image.fromarray((rnd.random((T // 64, T // 4)) * 255).astype('uint8')).resize((T, T), Image.BICUBIC)
    v = (np.asarray(n, float) - 128) * .10 + (np.asarray(s, float) - 128) * .06
    im = np.zeros((T, T, 3)); im[:] = (44, 74, 92)
    im = np.clip(im + v[..., None], 0, 255).astype('uint8'); im = Image.fromarray(im); d = ImageDraw.Draw(im)
    d.rectangle((256, 0, 511, 255), fill=(22, 26, 32)); d.rectangle((256, 256, 383, 383), fill=(172, 178, 184)); d.rectangle((384, 256, 511, 383), fill=(66, 98, 116)); d.rectangle((256, 384, 511, 511), fill=(34, 58, 74))
    d.rectangle((6, 6, 249, 505), outline=(24, 42, 54), width=3); d.rectangle((10, 10, 245, 501), outline=(78, 112, 130), width=2)          # the door's face: x 0..255
    for k in range(5): y = 150 + k * 15; d.rounded_rectangle((64, y, 192, y + 6), 3, fill=(14, 20, 26)); d.line((66, y + 8, 190, y + 8), fill=(84, 118, 136), width=1)
    for k in range(5): y = 402 + k * 15; d.rounded_rectangle((64, y, 192, y + 6), 3, fill=(14, 20, 26)); d.line((66, y + 8, 190, y + 8), fill=(84, 118, 136), width=1)
    if num:
        d.rounded_rectangle((84, 44, 172, 128), 8, fill=(18, 22, 28), outline=(214, 160, 40), width=4)
        g = Image.open(A + 'graphics/rsqas/RQCY%03d.png' % (48 + num)).convert('RGBA'); g = g.resize((64, 64 * g.height // g.width), Image.NEAREST); im.paste(g, (128 - 32, 86 - g.height // 2), g)
    r = random.Random(num + 3)
    for _ in range(46): x, y = r.randint(8, 246), r.randint(8, 500); d.line((x, y, x + r.randint(-7, 7), y + r.randint(1, 9)), fill=(96, 122, 134) if r.random() < .6 else (52, 40, 32), width=1)
    return im

FACE, DARK, METAL, EDGE, SIDE = (0, 0, 256, 512), (260, 4, 508, 252), (260, 260, 380, 380), (388, 260, 508, 380), (260, 388, 508, 508)
def box(tris, lo, hi, uv, front=None, skip=''):
    x0, y0, z0 = lo; x1, y1, z1 = hi
    F = dict(N=((x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (0, 1, 0)), S=((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1), (0, -1, 0)), E=((x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1), (1, 0, 0)),
             W=((x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (-1, 0, 0)), U=((x1, y1, z1), (x0, y1, z1), (x0, y0, z1), (x1, y0, z1), (0, 0, 1)), B=((x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0), (0, 0, -1)))
    for k, f in F.items():
        if k in skip: continue
        u0, v0, u1, v1 = front if front and k == 'N' else uv
        t = [(u0 / T, v1 / T), (u1 / T, v1 / T), (u1 / T, v0 / T), (u0 / T, v0 / T)]
        for a, b, c in ((0, 1, 2), (0, 2, 3)): tris.append([(f[i], t[i], f[4]) for i in (a, b, c)])

def md3(path, name, tris):
    V = []; I = []; at = {}
    for t in tris:
        row = []
        for v in t:
            if v not in at: at[v] = len(V); V.append(v)
            row.append(at[v])
        I.append((row[0], row[2], row[1]))
    P = np.array([v[0] for v in V]); lo, hi = P.min(0), P.max(0); assert np.abs(P).max() < 500
    def nrm(n):
        a = np.arctan2(n[1], n[0]) % (2 * np.pi); b = np.arccos(max(-1, min(1, n[2]))); return int(b * 255 / (2 * np.pi)) & 255 | (int(a * 255 / (2 * np.pi)) & 255) << 8
    sh = struct.pack('<64si', b'', 0); tr = b''.join(struct.pack('<3i', *i) for i in I); st = b''.join(struct.pack('<2f', *v[1]) for v in V)
    xy = b''.join(struct.pack('<3hH', *[int(round(c * 64)) for c in v[0]], nrm(v[2])) for v in V); o0 = 108; o1 = o0 + len(sh); o2 = o1 + len(tr); o3 = o2 + len(st); end = o3 + len(xy)
    s = struct.pack('<4s64siiiiiiiiii', b'IDP3', name.encode(), 0, 1, 1, len(V), len(I), o1, o0, o2, o3, end) + sh + tr + st + xy
    fr = struct.pack('<10f16s', *lo, *hi, 0, 0, 0, float(np.abs(P).max() * 1.8), b'')
    h = struct.pack('<4si64siiiiiiiii', b'IDP3', 15, name.encode(), 0, 1, 0, 1, 0, 108, 108 + 56, 108 + 56, 108 + 56 + len(s))
    open(path, 'wb').write(h + fr + s); print(path, len(V), 'corners', len(I), 'triangles')

def cells(rows, name):
    k = 24; im = Image.new('RGBA', (COLS * k, rows * k), (8, 14, 20, 236)); d = ImageDraw.Draw(im)
    for y in range(rows):
        for x in range(COLS): d.rectangle((x * k + 1, y * k + 1, x * k + k - 2, y * k + k - 2), fill=(18, 32, 42, 236), outline=(44, 104, 124, 255))
    im.save(G + name)

if __name__ == '__main__':
    os.makedirs(G, exist_ok=True)
    for n in range(5): skin(n).save(M + 'locker%d.jpg' % n, quality=90)
    b = []; x0, x1 = -W / 2, W / 2; t = .7
    box(b, (x0, 0, 0), (x0 + t, D, H), SIDE); box(b, (x1 - t, 0, 0), (x1, D, H), SIDE); box(b, (x0 + t, 0, H - t), (x1 - t, D, H), SIDE); box(b, (x0 + t, 0, 0), (x1 - t, D, 3), SIDE); box(b, (x0 + t, 0, 3), (x1 - t, t, H - t), DARK)
    box(b, (x0 + t, t, 28.6), (x1 - t, D - 1.2, 29.4), EDGE); box(b, (x0 + t, t, 18.6), (x1 - t, D - 1.2, 19.4), EDGE)
    md3(M + 'locker.md3', 'locker', b)
    q = []; box(q, (-W + .3, 0, 3.2), (-.3, .8, H - .4), SIDE, front=FACE); box(q, (-W + 1.6, .8, 32), (-W + 3.0, 2.4, 33), METAL); box(q, (-W + 1.6, .8, 40), (-W + 3.0, 2.4, 41), METAL); box(q, (-W + 1.7, 1.9, 32), (-W + 2.9, 2.7, 41), METAL)
    md3(M + 'locker_door.md3', 'door', q)
    cells(ROWS, 'grid.png'); cells(TRAY, 'tray.png')
    for n, c in (('ok', (70, 230, 120, 110)), ('no', (240, 60, 50, 120)), ('dark', (4, 6, 9, 235))): Image.new('RGBA', (16, 16), c).save(G + n + '.png')
