#!/usr/bin/env python3
"""THE LANDING RING's two frames (barrelaim.zs RSQML_LandingRing, owner 2026-12-12: a landing ring shows where the
barrel goes). Grey on black: drawn AddShaded, so the brightness is the stencil and the ring's colour is the shade the
code gives it (red on a monster, amber on the floor). Centred grAb, so a flat or wall sprite sits on its spot.
  MLBRA0  the floor ring: a glowing band, a faint inner ring and a centre dot
  MLBRB0  the monster ring: the band and four ticks pointing in (an arcade target)
Run from the Melee folder: python3 tools/landring.py  (writes sprites/rsqml/MLBR?0.png)"""
import math, struct, zlib, os

SIZE = 128
C = (SIZE - 1) / 2.0
R = 56.0          # the band's middle, pixels (the drawn ring is 2 x (R + BAND) wide: RING_PX in barrelaim.zs)
BAND = 4.0

def glow(d, w):
    return math.exp(-(d / w) ** 2)

def frame(kind):
    px = []
    for y in range(SIZE):
        row = []
        for x in range(SIZE):
            dx, dy = x - C, y - C
            r = math.hypot(dx, dy)
            v = 0.0
            v = max(v, glow(r - R, BAND))                    # the band
            v = max(v, 0.35 * glow(r - R, BAND * 3.0))       # its glow
            if kind == 'A':
                v = max(v, 0.45 * glow(r - R * 0.62, 1.6))   # the faint inner ring
                v = max(v, 0.8 * glow(r, 3.0))               # the centre dot
            else:
                a = math.degrees(math.atan2(dy, dx)) % 90.0
                a = min(a, 90.0 - a)                          # degrees off the nearest of the four ticks
                if R * 0.55 <= r <= R - BAND:
                    half = 7.0 * (r - R * 0.55) / (R * 0.45 - BAND)   # wide at the band, a point inside
                    if a * r * math.pi / 180.0 <= half:
                        v = max(v, 0.95)
            g = int(round(255 * min(1.0, v)))
            row.append(g)
        px.append(row)
    return px

def png(path, px):
    raw = b''.join(b'\x00' + bytes(sum(([g, g, g] for g in row), [])) for row in px)
    def chunk(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    data = b'\x89PNG\r\n\x1a\n'
    data += chunk(b'IHDR', struct.pack('>IIBBBBB', SIZE, SIZE, 8, 2, 0, 0, 0))
    data += chunk(b'grAb', struct.pack('>ii', SIZE // 2, SIZE // 2))
    data += chunk(b'IDAT', zlib.compress(raw, 9))
    data += chunk(b'IEND', b'')
    open(path, 'wb').write(data)

if __name__ == '__main__':
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sprites', 'rsqml')
    for k in 'AB':
        png(os.path.join(out, 'MLBR%s0.png' % k), frame(k))
        print('MLBR%s0.png' % k)
