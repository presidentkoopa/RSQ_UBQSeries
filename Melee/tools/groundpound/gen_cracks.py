#!/usr/bin/env python3
"""GROUND POUND'S FLOOR CRACKS (owner 2026-12-14: glowing floor cracks, "pixeled and animated", drawn by us).
Classic pixel-art cracks: solid 1-3 px lines stepped on the pixel grid (Bresenham, no anti-aliasing), a thick trunk
splitting into thinner branches with sharp angular turns, a heavier, darker knot at the impact. Each crack is laid
flat on the floor at the impact (code: random turn and flip), so the offset is the canvas center.
Frames per shape (MZC1..MZC6, 13 frames each):
  A-E  the reveal: the cracks race out from the knot (by distance along the crack, eased: fast first), white-hot,
       the leading tips brightest
  F-M  the cooling: white -> yellow -> orange -> red -> dark red inside a dark lip, the far ends cooling first and the
       knot last; M is the plain dark crack the code holds and then fades
Run: python3 Melee/tools/groundpound/gen_cracks.py"""
import math, os, random
import numpy as np
from PIL import Image
import gp_common as G

S = 144
C = S // 2
SHAPES = 6
REVEAL = 5
COOL = 8

# the glow ramp, hottest first, and the heat each step needs (banded: no smooth gradient)
RAMP = [(1.00, (255, 252, 232)), (0.80, (255, 228, 96)), (0.62, (255, 150, 36)), (0.44, (214, 60, 22)),
        (0.26, (128, 26, 16))]
COLD = (30, 24, 21)          # the cooled crack
LIP_HOT = (26, 16, 14, 215)  # the dark lip round a glowing crack
LIP_COLD = (52, 44, 38, 120) # the lip once cooled: a softer edge


def bres(x0, y0, x1, y1):
    pts = []
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    while True:
        pts.append((x0, y0))
        if x0 == x1 and y0 == y1:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy; x0 += sx
        if e2 <= dx:
            err += dx; y0 += sy
    return pts


class Crack:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.dist = np.full((S, S), np.inf)   # distance along the crack from the knot, per pixel
        self.role = np.full((S, S), 9, int)   # 0 the stroke's middle, 1 its sides, 2 the knot
        self.thick = np.zeros((S, S), int)

    def put(self, x, y, d, role, th):
        if 0 <= x < S and 0 <= y < S:
            if d < self.dist[y, x]:
                self.dist[y, x] = d
            if role < self.role[y, x]:
                self.role[y, x] = role
            self.thick[y, x] = max(self.thick[y, x], th)

    def stroke(self, a, b, d0, th):
        (x0, y0), (x1, y1) = a, b
        pts = bres(x0, y0, x1, y1)
        horiz = abs(x1 - x0) >= abs(y1 - y0)
        for i, (x, y) in enumerate(pts):
            d = d0 + i * math.hypot(x1 - x0, y1 - y0) / max(len(pts) - 1, 1)
            self.put(x, y, d, 0, th)
            # thickness grows across the stroke, on the grid: one side for 2 px, both for 3 px
            if th >= 2:
                self.put(x + (0 if horiz else 1), y + (1 if horiz else 0), d, 1, th)
            if th >= 3:
                self.put(x - (0 if horiz else 1), y - (1 if horiz else 0), d, 1, th)
        return d0 + math.hypot(x1 - x0, y1 - y0)

    def branch(self, x, y, base, th, budget, d0, depth):
        """a crack heading out along base (degrees): straight segments zigzagging off it at sharp angles"""
        r = self.rng
        travelled = 0.0
        seg_th = th
        sign = r.choice((-1, 1))
        while budget > 0:
            seg = r.uniform(5, 12)
            sign = -sign if r.random() < 0.7 else sign            # mostly a zigzag, sometimes two the same way
            ang = base + sign * r.uniform(8, 38)                  # the sharp angular turns
            base += r.uniform(-7, 7)                              # the heading drifts a little
            nx = int(round(x + math.cos(math.radians(ang)) * seg))
            ny = int(round(y + math.sin(math.radians(ang)) * seg))
            if math.hypot(nx - C, ny - C) > C - 4:
                break
            d0 = self.stroke((x, y), (nx, ny), d0, seg_th)
            x, y = nx, ny
            travelled += seg
            budget -= seg
            if seg_th > 1 and travelled > r.uniform(12, 20) * (4 - seg_th):
                seg_th -= 1; travelled = 0
            if depth < 2 and budget > 12 and r.random() < (0.38 if depth == 0 else 0.2):
                side = r.choice((-1, 1)) * r.uniform(30, 58)
                self.branch(x, y, base + side, max(1, seg_th - 1), budget * r.uniform(0.4, 0.75), d0, depth + 1)

    def knot(self):
        r = self.rng
        rad = r.uniform(4.0, 5.5)
        for y in range(C - 10, C + 11):
            for x in range(C - 10, C + 11):
                a = math.atan2(y - C, x - C)
                rr = rad * (1 + 0.35 * math.sin(a * 3 + r.random() * 0.4) + 0.2 * math.sin(a * 5 + 1.3))
                if math.hypot(x - C, y - C) <= rr:
                    self.put(x, y, 0.0, 2, 3)
        for k in range(r.randint(4, 7)):
            a = math.radians(r.uniform(0, 360))
            ln = r.uniform(7, 11)
            self.stroke((C, C), (int(round(C + math.cos(a) * ln)), int(round(C + math.sin(a) * ln))), 0.0, 2)

    def build(self, trunks):
        r = self.rng
        self.knot()
        base = r.uniform(0, 360)
        for k in range(trunks):
            ang = base + k * 360.0 / trunks + r.uniform(-18, 18)
            sx = int(round(C + math.cos(math.radians(ang)) * 4))
            sy = int(round(C + math.sin(math.radians(ang)) * 4))
            th = 3 if k % 2 == 0 or trunks <= 4 else 2
            self.branch(sx, sy, ang, th, r.uniform(54, 76), 4.0, 0)
        return self


def render(cr, shown_upto, cool_t, tip=False):
    """an RGBA frame: pixels with crack distance <= shown_upto, cooled by cool_t (0 hot .. 1 cold)"""
    img = np.zeros((S, S, 4), np.uint8)
    line = np.isfinite(cr.dist) & (cr.dist <= shown_upto)
    maxd = np.nanmax(np.where(np.isfinite(cr.dist), cr.dist, 0)) or 1.0
    # the lip: 4-neighbours of a shown crack pixel that are not crack
    lip = np.zeros_like(line)
    lip[1:, :] |= line[:-1, :]; lip[:-1, :] |= line[1:, :]; lip[:, 1:] |= line[:, :-1]; lip[:, :-1] |= line[:, 1:]
    lip &= ~line
    lc = LIP_HOT if cool_t < 0.75 else LIP_COLD
    img[lip] = lc
    ys, xs = np.nonzero(line)
    for y, x in zip(ys, xs):
        d = cr.dist[y, x]
        role = cr.role[y, x]
        h0 = 1.08 - 0.5 * (d / maxd) + 0.06 * (cr.thick[y, x] - 1)
        if role == 1:
            h0 -= 0.2      # the stroke's sides run cooler than its middle
        if role == 2:
            h0 += 0.25     # the knot holds its heat longest
        if tip and d > shown_upto - 7:
            h0 = 1.2       # the racing tip
        h = h0 - cool_t * 1.45
        col = COLD
        for need, c in RAMP:
            if h >= need:
                col = c
                break
        a = 255 if col != COLD else 235
        if role == 2 and col == COLD:
            col = (18, 13, 11)   # the knot: heavier, darker
        img[y, x] = (*col, a)
    return Image.fromarray(img, 'RGBA')


def shapes():
    out = []
    for k in range(SHAPES):
        cr = Crack(9100 + k * 37).build(trunks=[4, 5, 3, 6, 4, 5][k])
        out.append(cr)
    return out


def frames(cr):
    maxd = float(np.nanmax(np.where(np.isfinite(cr.dist), cr.dist, 0)))
    fr = []
    for k in range(REVEAL):
        f = (k + 1) / REVEAL
        f = 1 - (1 - f) ** 2                      # eased: fast first
        fr.append(render(cr, maxd * f + 0.01, 0.0, tip=k < REVEAL - 1))
    for k in range(COOL):
        fr.append(render(cr, maxd + 1, (k + 1) / COOL))
    return fr


def main():
    for i, cr in enumerate(shapes()):
        for k, im in enumerate(frames(cr)):
            G.save(im, os.path.join(G.OUT, 'MZC%d%s0.png' % (i + 1, G.LETTERS[k])), S // 2, S // 2)
    print('%d crack shapes x %d frames -> %s' % (SHAPES, REVEAL + COOL, G.OUT))


if __name__ == '__main__':
    main()
