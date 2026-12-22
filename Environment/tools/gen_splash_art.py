#!/usr/bin/env python3
"""gen_splash_art.py: the liquid splashes' art, drawn for RSQ Environment (2026-12-22). Run from Environment/.
  sprites/rsenv/splash/RSW<k><frame>0.png   a ring spreading on the surface and breaking up: 8 drawings, one set a liquid
  sprites/rsenv/splash/RSWD<A..C>0.png      three drops, white: the particle takes the liquid's color
  sprites/rsenv/splash/RSWSA0.png           a puff over hot liquids
Pixel art: no blur, no alpha fade, the last drawings end it (STYLE.md rules 5 and 6). The colors are zscript/rsenv/splash.zs's."""
import os, math, struct, zlib, random
from PIL import Image
K = dict(A=(0x5C, 0x88, 0xC8), B=(0x54, 0xC8, 0x40), C=(0xA4, 0x1C, 0x14), E=(0x7A, 0x5C, 0x38), F=(0x5E, 0x66, 0x30),
         G=(0xFF, 0x90, 0x28), H=(0xDC, 0xDC, 0xD0), I=(0x90, 0x48, 0xB0), J=(0x38, 0x38, 0x3C), K=(0xC8, 0xB0, 0x48))
D = 'sprites/rsenv/splash'; os.makedirs(D, exist_ok=True)
def save(im, name, ox, oy):
    p = '%s/%s.png' % (D, name); im.save(p); b = open(p, 'rb').read(); c = struct.pack('>ii', ox, oy)
    ch = struct.pack('>I', 8) + b'grAb' + c + struct.pack('>I', zlib.crc32(b'grAb' + c)); open(p, 'wb').write(b[:33] + ch + b[33:])
N = 48
for k, col in K.items():
    lo = tuple(int(c * 0.62) for c in col); hi = tuple(min(255, int(c * 0.55 + 255 * 0.45)) for c in col)
    for f in range(8):
        im = Image.new('RGBA', (N, N), (0, 0, 0, 0)); rnd = random.Random(ord(k) * 100 + 7)
        R = 3.5 + f * 2.75; W = [3.2, 3.0, 2.6, 2.3, 2.0, 1.6, 1.3, 1.1][f]
        gaps = [(rnd.random() * 6.283, 0.10 + 0.05 * i) for i in range(9)]
        for y in range(N):
            for x in range(N):
                dx, dy = x + 0.5 - N / 2, y + 0.5 - N / 2; d = math.hypot(dx, dy); a = math.atan2(dy, dx)
                wob = 0.7 * math.sin(a * 5 + ord(k)) + 0.4 * math.sin(a * 9 + 2)
                r = d - R - wob * min(1, f / 3)
                ring = abs(r) < W / 2
                if ring and f >= 4:      # it breaks up
                    for g, w in gaps[:3 + (f - 4) * 2]:
                        if abs((a - g + math.pi) % (2 * math.pi) - math.pi) < w * (1 + (f - 4) * 0.55): ring = False
                if ring: im.putpixel((x, y), (hi if r < -W * 0.1 else col if r < W * 0.28 else lo) + (255,))
                elif f < 3 and d < R - W / 2 and (x * 7 + y * 13 + f) % (3 + f) == 0: im.putpixel((x, y), hi + (255,))      # foam in the middle
                elif 2 <= f < 6 and abs(d - R * 0.52) < 0.6 and int(a * 5 + 20) % 3: im.putpixel((x, y), col + (255,))       # a second, thinner ring
        save(im, 'RSW%s%s0' % (k, 'ABCDEFGH'[f]), N // 2, N // 2)
for n, rows in dict(A=['.11.', '1221', '1331', '.33.'], B=['.1.', '121', '131', '.3.', '.3.'], C=['11', '23']).items():
    im = Image.new('RGBA', (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c != '.': im.putpixel((x, y), {'1': (255, 255, 255, 255), '2': (226, 226, 226, 255), '3': (170, 170, 170, 255)}[c])
    save(im, 'RSWD%s0' % n, len(rows[0]) // 2, len(rows) // 2)
P = ['...111...', '..12221..', '.1222221.', '122222231', '122222331', '.12223331', '.1333331.', '..13331..', '...111...']
im = Image.new('RGBA', (9, 9), (0, 0, 0, 0))
for y, r in enumerate(P):
    for x, c in enumerate(r):
        if c != '.': im.putpixel((x, y), {'1': (96, 90, 86, 255), '2': (140, 132, 126, 255), '3': (112, 104, 100, 255)}[c])
save(im, 'RSWSA0', 4, 4)
print(len(os.listdir(D)), 'pictures')
