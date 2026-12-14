#!/usr/bin/env python3
"""gen_bit_sparkle.py -- BIT SPARKLE's art (owner-approved look, 2026-12-14; lab/fx_lab/STYLE.md): our own pixel art, drawn
in code with the FX Lab's ramps (lab/fx_lab/pixelize.py), hard pixels, no anti-aliasing, nearest-neighbor only.

  KXBH KXBA KXBM KXBT KXBG KXBS KXBB  the bits with a baked pixel halo (a fake glow: no light, no extra actor), one sprite
        per bit kind (health, armor, ammo, ammo for other guns, gold, steel, battery). 16x16, the orb exactly where the
        plain sprite has it (the same floor offset). Frames: A the dim halo, B the bright halo (the bit's BRIGHT tic; gold
        and steel keep their glint on B), C / D the same in gold for a big bit (one standing for several over the cap).
  KXS1-KXS3  the trail sparkle (5x5, additive): peak plus, small plus, a dot. Frame letter = color (A health, B armor,
        C ammo, D other ammo, E gold, F steel, G battery).
  KXP1-KXP4  the pickup pop (15x15, additive): flash, ring and rays, a broken ring, dots. Frame letter = color as above.

    python3 -I VisualRewards/tools/gen_bit_sparkle.py
"""
import math, os, sys
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))          # VisualRewards/
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'lab', 'fx_lab'))
import pixelize as PX
import numpy as np

SRC = os.path.join(HERE, 'pk3', 'sprites', 'rsqkr')
OUT = os.path.join(HERE, 'pk3', 'sprites', 'rsqkrfx')

# 6-step ramps (dark rim -> the bit's own color -> near-white core), STYLE.md rule 3; index = the color letter
RAMPS = [
    PX.RAMPS['blood'],                                                                                    # A health (237,28,36)
    [(14, 12, 80), (24, 20, 150), (36, 28, 237), (90, 84, 255), (170, 166, 255), (240, 240, 255)],        # B armor
    [(6, 60, 12), (14, 130, 28), (28, 237, 53), (110, 255, 120), (190, 255, 196), (245, 255, 245)],       # C ammo
    [(50, 80, 10), (110, 170, 24), (184, 255, 48), (214, 255, 120), (236, 255, 190), (252, 255, 240)],    # D ammo, other guns
    PX.RAMPS['gold'],                                                                                     # E gold (and big bits)
    [(40, 44, 54), (70, 76, 90), (110, 118, 134), (150, 160, 176), (200, 208, 222), (248, 250, 255)],     # F steel
    [(90, 70, 4), (170, 130, 10), (255, 214, 32), (255, 236, 110), (255, 248, 190), (255, 255, 245)],     # G battery
]
KINDS = [('KRBH', 'KXBH', 0), ('KRBA', 'KXBA', 1), ('KRBM', 'KXBM', 2), ('KRBT', 'KXBT', 3), ('KRBG', 'KXBG', 4),
         ('KRBS', 'KXBS', 5), ('KRBB', 'KXBB', 6)]
GOLD = 4


def grid(w, h):
    return np.full((h, w), -1, int)


def halo(orb, ramp, bright):
    """16x16: the 10x14 orb sprite moved 3 right, 2 up, a dithered pixel halo round it (A dim, B bright)"""
    g = grid(16, 16)
    a = np.asarray(orb)
    occ = np.zeros((16, 16), bool)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            if a[y, x, 3]:
                ny, nx = y - 2, x + 3
                if 0 <= ny < 16 and 0 <= nx < 16: occ[ny, nx] = True
    for y in range(16):
        for x in range(16):
            if occ[y, x]: continue
            d = math.hypot(x - 7.5, y - 7.5)
            chk = (x + y) % 2 == 0
            if bright:
                if d <= 5.6: g[y, x] = 2
                elif d <= 6.6 and chk: g[y, x] = 1
                elif d <= 7.6 and chk and x % 2 == 0: g[y, x] = 0
            else:
                if d <= 5.6: g[y, x] = 1 if chk else 0
                elif d <= 6.6 and chk and x % 2 == 0: g[y, x] = 0
    img = PX.ramp_image(g, ramp).copy()
    o = img.load()
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            if a[y, x, 3]:
                ny, nx = y - 2, x + 3
                if 0 <= ny < 16 and 0 <= nx < 16: o[nx, ny] = tuple(int(v) for v in a[y, x])
    return img


def sparkle(stage):
    g = grid(5, 5)
    if stage == 0:
        for d, s in ((0, 5), (1, 4), (2, 2)):
            for dx, dy in ((d, 0), (-d, 0), (0, d), (0, -d)): g[2 + dy, 2 + dx] = s
    elif stage == 1:
        g[2, 2] = 4
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): g[2 + dy, 2 + dx] = 2
    else:
        g[2, 2] = 2
    return g


def pop(stage):
    n, c = 15, 7
    g = grid(n, n)
    for y in range(n):
        for x in range(n):
            dx, dy = x - c, y - c
            d = math.hypot(dx, dy)
            ang = (math.degrees(math.atan2(dy, dx)) + 360) % 360
            ray = min(ang % 45, 45 - ang % 45) < 6
            if stage == 0:                                           # the flash, 1 tic
                if d <= 1.0: g[y, x] = 5
                elif (dx == 0 or dy == 0) and d <= 3: g[y, x] = 4 if d <= 2 else 3
            elif stage == 1:                                         # the peak: ring, rays, a hot core
                if d <= 1.0: g[y, x] = 5
                elif 3.0 <= d <= 4.0: g[y, x] = 4 if (x + y) % 2 == 0 else 3
                elif ray and 5.0 <= d <= 6.2: g[y, x] = 3
            elif stage == 2:                                         # the ring bitten into, rays as dots
                if 4.6 <= d <= 5.6 and int(ang // 30) % 2 == 0: g[y, x] = 3 if (x + y) % 2 == 0 else 2
                elif ray and 6.2 <= d <= 7.0: g[y, x] = 2
            else:                                                    # dots, stepping down
                if ray and 6.5 <= d <= 7.4 and (x + y) % 2 == 0: g[y, x] = 1
                elif 5.4 <= d <= 5.9 and int(ang // 45) % 2 == 1 and (x + y) % 3 == 0: g[y, x] = 1
    return g


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith('.png'): os.remove(os.path.join(OUT, f))
    made = 0
    for src, name, col in KINDS:
        a, _ = PX.load(os.path.join(SRC, src + 'A0.png'))
        bpath = os.path.join(SRC, src + 'B0.png')
        b = PX.load(bpath)[0] if os.path.exists(bpath) else a
        frames = [halo(a, RAMPS[col], False), halo(b, RAMPS[col], True), halo(a, RAMPS[GOLD], False), halo(b, RAMPS[GOLD], True)]
        for i, im in enumerate(frames):
            PX.save(im, os.path.join(OUT, '%s%s0.png' % (name, 'ABCD'[i])), 8, 13); made += 1
    for st in range(3):
        g = sparkle(st)
        for col in range(len(RAMPS)):
            PX.save(PX.ramp_image(g, RAMPS[col]), os.path.join(OUT, 'KXS%d%s0.png' % (st + 1, 'ABCDEFG'[col])), 2, 2); made += 1
    for st in range(4):
        g = pop(st)
        for col in range(len(RAMPS)):
            PX.save(PX.ramp_image(g, RAMPS[col]), os.path.join(OUT, 'KXP%d%s0.png' % (st + 1, 'ABCDEFG'[col])), 7, 7); made += 1
    print(made, 'sprites ->', OUT)


if __name__ == '__main__':
    main()
