#!/usr/bin/env python3
"""TOOL ONLY. THE ARCADE LETTERS AS SOLID BLOCKS (owner 2026-12-24 18:30, of DoDonPachi's PLAYER-1: "can we do something similar with our font?"): each letter of DoDonPachi (design/fonts/dodonpachi)
stood up as a block, a dot of the font a unit, 2.6 deep, its sides dark. zscript/rsqct/show.zs turns them one after another. Its skin's left half is the face, the right half the sides, v runs down
the letter's height, so shaders/rsqct/letters3d.fp can climb it. neon.py runs it: Controls/models/rsqct/letters, MODELDEF.letters, zscript/rsqct/letter_data.zs."""
import os, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); FONT = os.path.join(HUB, 'design', 'fonts', 'dodonpachi', 'dodonpachi.otf'); DEEP = 2.6
def grid(ch):
    f = ImageFont.truetype(FONT, 8); im = Image.new('L', (8, 8)); ImageDraw.Draw(im).text((0, -f.getbbox('H')[1]), ch, font=f, fill=255); return np.asarray(im)[:7, :8] > 127
def quads(g):
    """[(four corners, normal, u)], x out of the face, y to the right of who reads it, z up; the letter's middle at 0 0 0"""
    q = []; H, W = g.shape; d = DEEP / 2; at = lambda r, c: 0 <= r < H and 0 <= c < W and g[r, c]
    for r in range(H):
        c = 0
        while c < W:                                         # a run of dots is one face, front and back
            if not g[r, c]: c += 1; continue
            e = c
            while e < W and g[r, e]: e += 1
            y0, y1, z0, z1 = c - 3.5, e - 3.5, 3.5 - r - 1, 3.5 - r
            q.append((((d, y0, z1), (d, y1, z1), (d, y1, z0), (d, y0, z0)), (1, 0, 0), .25)); q.append((((-d, y1, z1), (-d, y0, z1), (-d, y0, z0), (-d, y1, z0)), (-1, 0, 0), .25)); c = e
        for c in range(W):
            if not g[r, c]: continue
            y0, y1, z0, z1 = c - 3.5, c - 2.5, 3.5 - r - 1, 3.5 - r
            if not at(r, c - 1): q.append((((-d, y0, z1), (d, y0, z1), (d, y0, z0), (-d, y0, z0)), (0, -1, 0), .75))
            if not at(r, c + 1): q.append((((d, y1, z1), (-d, y1, z1), (-d, y1, z0), (d, y1, z0)), (0, 1, 0), .75))
            if not at(r - 1, c): q.append((((-d, y0, z1), (-d, y1, z1), (d, y1, z1), (d, y0, z1)), (0, 0, 1), .75))
            if not at(r + 1, c): q.append((((d, y0, z0), (d, y1, z0), (-d, y1, z0), (-d, y0, z0)), (0, 0, -1), .75))
    return q
def md3(path, q):
    V, U, N, T = [], [], [], []
    for p, n, u in q:
        b = len(V); V += p; U += [(u, min(.99, max(.01, (3.5 - a[2]) / 7))) for a in p]; N += [n] * 4; T += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    def nrm(n): x, y, z = n; lat = int(np.arccos(z) * 255 / (2 * np.pi)) & 255; lng = int(np.arctan2(y, x) * 255 / (2 * np.pi)) & 255; return lat | (lng << 8) if False else (lng << 8) | lat
    nam = lambda s: s.encode().ljust(64, b'\0'); sh = nam('skin') + struct.pack('<i', 0); tri = b''.join(struct.pack('<3i', *t) for t in T); st = b''.join(struct.pack('<2f', *u) for u in U)
    xyz = b''.join(struct.pack('<3hH', *(int(round(a * 64)) for a in v), nrm(n)) for v, n in zip(V, N)); o = 108; os_, ot, ost, oxyz = o + len(tri), o, o + len(tri) + len(sh), o + len(tri) + len(sh) + len(st); end = oxyz + len(xyz)
    surf = b'IDP3' + nam('l') + struct.pack('<10i', 0, 1, 1, len(V), len(T), ot, os_, ost, oxyz, end) + tri + sh + st + xyz
    fr = struct.pack('<10f', -5, -5, -5, 5, 5, 5, 0, 0, 0, 8) + b'f'.ljust(16, b'\0')
    open(path, 'wb').write(b'IDP3' + struct.pack('<i', 15) + nam('l') + struct.pack('<9i', 0, 1, 0, 1, 0, 108, 108 + len(fr), 108 + len(fr), 108 + len(fr) + len(surf)) + fr + surf)
def write(pairs, ink):
    """pairs: (letter, colour) in use"""
    import shutil
    out = os.path.join(HUB, 'Controls', 'models', 'rsqct', 'letters'); shutil.rmtree(out, ignore_errors=True); os.makedirs(out); pairs = sorted(pairs); gl = '// Written by tools/classroom/letters.py\n'
    for ch in sorted({c for c, _ in pairs}): md3(os.path.join(out, 'l%03d.md3' % ord(ch)), quads(grid(ch)))
    for col in sorted({c for _, c in pairs}):
        f = np.array(ink[col]); a = np.zeros((32, 16, 3)); a[:, :8] = f; a[:, 8:] = f ** 2 * .34
        for k in 'lp': Image.fromarray((a * 255).astype(np.uint8)).save(os.path.join(out, '%s_%s.png' % (k, col.lower())))
        gl += 'HardwareShader Texture "models/rsqct/letters/l_%s.png" { Shader "shaders/rsqct/letters3d.fp" }\n' % col.lower()
    md = '// Written by tools/classroom/letters.py: the arcade letters as blocks. Frame A: the light climbs through it (shaders/rsqct/letters3d.fp). B: plain\n'; z = md.split('\n')[0] + '\n'
    for ch, col in pairs:
        n = 'RSQCT_L%03d%s' % (ord(ch), col); z += 'class %s : RSQCT_Letter {}\n' % n
        for fr, k in (('A', 'l'), ('B', 'p')): md += 'Model %s { Path "models/rsqct/letters" Model 0 "l%03d.md3" Skin 0 "%s_%s.png" Scale 1 1 1 CORRECTPIXELSTRETCH NOPERPIXELLIGHTING FrameIndex BAL1 %s 0 0 }\n' % (n, ord(ch), k, col.lower(), fr)
    open(os.path.join(HUB, 'Controls', 'MODELDEF.letters'), 'w').write(md); open(os.path.join(HUB, 'Controls', 'zscript', 'rsqct', 'letter_data.zs'), 'w').write(z); open(os.path.join(HUB, 'Controls', 'GLDEFS.letters'), 'w').write(gl)
    print('letters: %d of them in their colours' % len(pairs))
