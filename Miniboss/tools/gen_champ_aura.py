#!/usr/bin/env python3
"""gen_champ_aura.py -- CHAMPION AURA's art (owner-approved look, 2026-12-14; lab/fx_lab/STYLE.md): our own pixel art,
drawn in code with the FX Lab's ramps (lab/fx_lab/pixelize.py), hard pixels, no anti-aliasing, nearest-neighbor only.

  CXR1-CXR4  the aura ring that lies flat on the floor under a boosted legendary champion (56x56, drawn additive, a fake
        glow: no dynamic light). Four drawings of one pulse: dim, normal, bright (with a few sparks outside), normal. A band
        with a hot middle line, twelve notches inside it (so its slow turn shows) and a sparse dithered pool inside.
  CXB1-CXB4  the burst when it uses its power (48x48, a billboard, additive): flash, ring and rays, the ring bitten into,
        dots. Rule 6: 2 tics, 3, 4, 5.
  Frame letter = the champion's color, in Champions' own order (champion_Colours, zscript.txt): A DarkRed, B Red, C Orange,
  D Yellow, E DarkGreen, F Green, G Cyan, H Blue, I Indigo, J Violet, K Pink, L Black, M Grey, N White, O Bronze, P Silver,
  Q Gold. Black is a shadow, not a light: its ramp is a dark smoke and the game draws it normal (STYLE.md rule 8).

    python3 -I Miniboss/tools/gen_champ_aura.py
"""
import math, os, sys
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))          # Miniboss/
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'lab', 'fx_lab'))
import pixelize as PX
import numpy as np

OUT = os.path.join(HERE, 'sprites', 'rsqmbaura')
R = PX.RAMPS
# 6-step ramps from each color's own particle colors (champs/champ_*.txt GetParticleColour), dark rim -> near-white core
RAMPS = [
    [(26, 5, 0), (77, 15, 0), (128, 26, 0), (179, 36, 0), (230, 46, 0), (255, 150, 110)],             # A DarkRed
    R['blood'],                                                                                          # B Red
    [(119, 31, 7), (191, 71, 7), (255, 92, 51), (255, 153, 0), (255, 173, 51), (255, 240, 200)],         # C Orange
    [(92, 92, 0), (160, 160, 0), (230, 230, 0), (255, 255, 77), (255, 255, 179), (255, 255, 255)],       # D Yellow
    [(0, 26, 0), (0, 77, 0), (0, 128, 0), (0, 179, 0), (70, 220, 70), (180, 255, 180)],                  # E DarkGreen
    R['heal'],                                                                                           # F Green
    R['ice'],                                                                                            # G Cyan
    [(20, 20, 100), (50, 50, 190), (89, 89, 255), (128, 128, 255), (179, 179, 255), (255, 255, 255)],    # H Blue
    [(40, 20, 100), (80, 50, 180), (122, 78, 253), (160, 129, 254), (198, 179, 254), (240, 235, 255)],   # I Indigo
    [(51, 0, 51), (128, 0, 128), (204, 0, 204), (240, 100, 240), (255, 179, 255), (255, 240, 255)],      # J Violet
    [(100, 30, 50), (190, 60, 90), (255, 102, 130), (255, 138, 160), (255, 204, 213), (255, 255, 255)],  # K Pink
    [(8, 8, 10), (16, 16, 20), (26, 26, 32), (38, 38, 46), (54, 54, 64), (76, 76, 88)],                  # L Black (drawn normal)
    [(50, 50, 50), (90, 90, 90), (128, 128, 128), (170, 170, 170), (210, 210, 210), (255, 255, 255)],    # M Grey
    [(110, 110, 120), (160, 160, 170), (200, 200, 210), (230, 230, 240), (248, 248, 255), (255, 255, 255)],  # N White
    [(70, 35, 10), (120, 65, 22), (170, 100, 40), (205, 127, 50), (235, 175, 105), (255, 228, 185)],     # O Bronze
    [(60, 64, 74), (100, 106, 120), (150, 156, 172), (192, 198, 212), (228, 232, 242), (255, 255, 255)], # P Silver
    R['gold'],                                                                                           # Q Gold
]
LETTERS = 'ABCDEFGHIJKLMNOPQ'


def ring(pulse):
    """pulse -1 dim, 0 normal, +1 bright"""
    n, c = 56, 27.5
    g = np.full((n, n), -1, int)
    for y in range(n):
        for x in range(n):
            d = math.hypot(x - c, y - c)
            ang = (math.degrees(math.atan2(y - c, x - c)) + 360) % 360
            chk = (x + y) % 2 == 0
            s = -1
            if 20 <= d < 21: s = 1
            elif 21 <= d < 22: s = 3
            elif 22 <= d < 23: s = 4
            elif 23 <= d < 24: s = 2
            elif 24 <= d < 25 and chk: s = 0
            elif 16 <= d < 19 and min(ang % 30, 30 - ang % 30) < 3.2: s = 2 if d >= 17.5 else 1     # the notches
            elif d < 15 and (x % 4 == 0 and y % 4 == 0): s = 0                                     # the pool
            elif pulse > 0 and 26 <= d < 27 and min(ang % 40, 40 - ang % 40) < 2: s = 1             # sparks outside
            if s >= 0:
                s = s + pulse
                if s < 0:
                    continue
                g[y, x] = min(5, s)
    return g


def burst(stage):
    n, c = 48, 23.5
    g = np.full((n, n), -1, int)
    for y in range(n):
        for x in range(n):
            dx, dy = x - c, y - c
            d = math.hypot(dx, dy)
            ang = (math.degrees(math.atan2(dy, dx)) + 360) % 360
            ray8 = min(ang % 45, 45 - ang % 45) < 4
            ray4 = min(ang % 90, 90 - ang % 90) < 3.5
            chk = (x + y) % 2 == 0
            s = -1
            if stage == 0:                                   # flash
                if d <= 3: s = 5
                elif d <= 5: s = 4
                elif ray4 and d <= 11: s = 4 if d <= 8 else 3
            elif stage == 1:                                 # peak: ring, rays, core
                if d <= 2: s = 5
                elif d <= 3.5: s = 4
                elif 9 <= d < 11: s = 4 if 9.6 <= d < 10.4 else 3
                elif ray8 and 4.5 <= d <= 15 and chk: s = 3
            elif stage == 2:                                 # the ring bitten into crescents
                if 14 <= d < 16.5 and int(ang // 20) % 3 != 2: s = 3 if 14.6 <= d < 15.8 else 2
                elif ray8 and 17.5 <= d < 19.5: s = 2
                elif d <= 2.5 and chk: s = 2
            else:                                            # dots, stepping down
                if 18 <= d < 21 and ray8 and chk: s = 1
                elif 16 <= d < 17 and int(ang // 15) % 4 == 1 and chk: s = 1
                elif 19.5 <= d < 20.5 and min(ang % 45, 45 - ang % 45) < 1.5: s = 2
            if s >= 0: g[y, x] = s
    return g


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith('.png'): os.remove(os.path.join(OUT, f))
    made = 0
    for i, p in enumerate((-1, 0, 1, 0)):
        g = ring(p)
        for k, rp in enumerate(RAMPS):
            PX.save(PX.ramp_image(g, rp), os.path.join(OUT, 'CXR%d%s0.png' % (i + 1, LETTERS[k])), 28, 28); made += 1
    for st in range(4):
        g = burst(st)
        for k, rp in enumerate(RAMPS):
            PX.save(PX.ramp_image(g, rp), os.path.join(OUT, 'CXB%d%s0.png' % (st + 1, LETTERS[k])), 24, 24); made += 1
    print(made, 'sprites ->', OUT)


if __name__ == '__main__':
    main()
