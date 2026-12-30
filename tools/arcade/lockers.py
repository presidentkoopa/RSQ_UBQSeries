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

# a light of its own for each, out of the room's (owner 2026-12-29, of four amber ones: "fun they're all the same color,"): the tube, its hot middle, what it throws
HUE = {0: ((232, 158, 58), (255, 232, 170), (255, 176, 78)), 1: ((52, 214, 84), (196, 255, 200), (70, 255, 110)), 2: ((142, 92, 255), (224, 208, 255), (150, 100, 255)), 3: ((38, 206, 214), (196, 252, 255), (50, 235, 245)), 4: ((255, 104, 34), (255, 214, 176), (255, 110, 44))}

def skin(num):
    """THE SAME METAL AND LIGHT AS THE MACHINES BESIDE THEM (owner 2026-12-29: "ensure it visually belends in with the setting"): cut out of the gadget machine's own pictures (skin, glow, spill; shaders/rsqas/neon.fp),
    its door panel, its slate, its rust. The lines and the number are drawn anew, sharp, in its amber."""
    src = {k: Image.open(M + 'gadgetmachine%s.jpg' % k).convert('RGB') for k in ('', '_glow')}
    rnd = np.random.default_rng(num + 1); im = Image.new('RGB', (T, T)); g = Image.new('RGB', (T, T), (0, 128, 0))
    def put(crop, at, flip=False):
        w, h = at[2] - at[0], at[3] - at[1]
        for d, k in ((im, ''), (g, '_glow')):
            q = src[k].crop(crop); q = q.transpose(Image.FLIP_LEFT_RIGHT) if flip else q; d.paste(q.resize((w, h), Image.LANCZOS), at[:2])
    put((476, 500, 556, 598), (0, 0, 256, 256), num % 2 == 0); put((476, 500, 556, 656), (0, 256, 256, 512), num % 2 == 0)              # (its upper half has claw marks: "who asked for the claw marks?!")
    put((700, 812, 868, 1012), (256, 0, 512, 256)); put((222, 680, 440, 960), (256, 384, 512, 512)); put((706, 682, 742, 792), (256, 256, 384, 384)); put((468, 700, 660, 780), (384, 256, 512, 384))
    a = np.asarray(im, float); a += np.asarray(Image.fromarray((rnd.random((T, T)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(.7)), float)[..., None] * .07 - 9; im = Image.fromarray(np.clip(a, 0, 255).astype('uint8'))
    q = np.asarray(g).copy(); q[..., 0] = 0; q[..., 2] = 0; g = Image.fromarray(q)              # (its lines, drawn large, would be smears: only the slow swell of it stays)
    d, e = ImageDraw.Draw(im), ImageDraw.Draw(g); AMBER, HOT, LIT = *HUE[num][:2], (255, 115, 0)
    d.rectangle((0, 0, 255, 5), fill=(10, 8, 9)); d.rectangle((0, 506, 255, 511), fill=(10, 8, 9)); d.rectangle((0, 0, 4, 511), fill=(10, 8, 9)); d.rectangle((251, 0, 255, 511), fill=(10, 8, 9))
    def tube(f, *xy, **k):
        f(d)(xy, outline=AMBER, width=4, **k); f(e)(xy, outline=LIT, width=5, **k); f(d)((xy[0] + 1, xy[1] + 1, xy[2] - 1, xy[3] - 1), outline=HOT, width=1, **k)
    tube(lambda w: w.rounded_rectangle, 14, 14, 241, 497, radius=12)
    for y in (248, 256, 264): d.line((26, y, 229, y), fill=AMBER, width=3); e.line((26, y, 229, y), fill=LIT, width=3)
    for y0 in (176, 420):
        for k in range(5): y = y0 + k * 12; d.rounded_rectangle((70, y, 186, y + 5), 2, fill=(6, 5, 6)); d.line((72, y + 7, 184, y + 7), fill=(70, 58, 52), width=1)
    if num:
        n = Image.open(A + 'graphics/rsqas/RQCY%03d.png' % (48 + num)).convert('RGBA'); n = n.resize((n.width * 6, n.height * 6), Image.NEAREST); box = n.getchannel('A').getbbox(); n = n.crop(box); x, y = 128 - n.width // 2, 92 - n.height // 2
        v = np.asarray(n, float); k = v[..., :3].max(2, keepdims=True) / 255; k = np.where(k > .82, 1.12, k); v[..., :3] = np.clip(k * np.array(AMBER) * 1.08 + (k > 1) * 26, 0, 255); n = Image.fromarray(v.astype('uint8'))
        im.paste(n, (x, y), n); m = n.getchannel('A').point(lambda v: 255 if v > 90 else 0); b = np.asarray(n.convert('L')); m = Image.fromarray(np.where((np.asarray(m) > 0) & (b > 60), 255, 0).astype('uint8')); e.bitmap((x, y), m, fill=LIT)
    d.rectangle((488, 388, 511, 511), fill=HOT if num == 0 else tuple(int(.7 * p + .3 * q) for p, q in zip(AMBER, HOT))); e.rectangle((488, 388, 511, 511), fill=LIT)                                                                                      # NEON: all of it light
    r = np.asarray(g)[..., 0] / 255.; r = Image.fromarray((r * 255).astype('uint8')); s = sum(np.asarray(r.filter(ImageFilter.GaussianBlur(v)), float) * w for v, w in ((7, .8), (22, 1.1), (60, 1.2))) / 255
    s = np.clip(s[..., None] * np.array(HUE[num][2]) + np.array((14, 11, 9)), 0, 255).astype('uint8')
    return im, g, Image.fromarray(s).resize((256, 256), Image.LANCZOS)

FACE, DARK, METAL, EDGE, SIDE = (0, 0, 256, 512), (260, 4, 508, 252), (260, 260, 380, 380), (388, 260, 508, 380), (260, 388, 480, 508)
NEON = (492, 392, 508, 508)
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

def cells(rows, name, num):
    k = 24; im = Image.new('RGBA', (COLS * k, rows * k), (9, 7, 8, 240)); d = ImageDraw.Draw(im)
    for y in range(rows):
        for x in range(COLS): d.rectangle((x * k + 1, y * k + 1, x * k + k - 2, y * k + k - 2), fill=(24, 18, 17, 240), outline=tuple(int(v * .5) for v in HUE[num][0]) + (255,))
    im.save(G + name)

if __name__ == '__main__':
    os.makedirs(G, exist_ok=True)
    for n in range(5):
        for p, k in zip(skin(n), ('', '_glow', '_spill')): p.save(M + 'locker%d%s.jpg' % (n, k), quality=92)
    open(A + 'GLDEFS.lockers', 'w', newline='\n').write('// Written by tools/arcade/lockers.py: the lockers\' light, as the machines\' beside them (GLDEFS.gold)\n' + ''.join('HardwareShader Texture "models/rsqas/locker%d.jpg" { Shader "shaders/rsqas/neon.fp" Texture "glowmask" "models/rsqas/locker%d_glow.jpg" Texture "spill" "models/rsqas/locker%d_spill.jpg" }\n' % (n, n, n) for n in range(5)))
    b = []; x0, x1 = -W / 2, W / 2; t = .7
    box(b, (x0, 0, 0), (x0 + t, D, H), SIDE); box(b, (x1 - t, 0, 0), (x1, D, H), SIDE); box(b, (x0 + t, 0, H - t), (x1 - t, D, H), SIDE); box(b, (x0 + t, 0, 0), (x1 - t, D, 3), SIDE); box(b, (x0 + t, 0, 3), (x1 - t, t, H - t), DARK)
    box(b, (x0 + t, t, 28.6), (x1 - t, D - 1.2, 29.4), EDGE); box(b, (x0 + t, t, 18.6), (x1 - t, D - 1.2, 19.4), EDGE)
    box(b, (x0 + .5, D, H - .55), (x1 - .5, D + .35, H - .2), NEON); box(b, (x0 + .5, D, 1.2), (x1 - .5, D + .35, 1.55), NEON)
    md3(M + 'locker.md3', 'locker', b)
    q = []; box(q, (-W + .3, 0, 3.2), (-.3, .8, H - .4), SIDE, front=FACE); box(q, (-W + 1.6, .8, 32), (-W + 3.0, 2.4, 33), METAL); box(q, (-W + 1.6, .8, 40), (-W + 3.0, 2.4, 41), METAL); box(q, (-W + 1.7, 1.9, 32), (-W + 2.9, 2.7, 41), METAL)
    md3(M + 'locker_door.md3', 'door', q)
    for n in (1, 2, 3, 4): cells(ROWS, 'grid%d.png' % n, n); cells(TRAY, 'tray%d.png' % n, n)
    for n, c in (('ok', (70, 230, 120, 110)), ('no', (240, 60, 50, 120)), ('dark', (4, 6, 9, 235))): Image.new('RGBA', (16, 16), c).save(G + n + '.png')
