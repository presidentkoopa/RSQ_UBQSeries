"""The slowed enemy round's mesh and skin (owner 2026-12-15 15:05: the old tracer, six crossed planes, read as a "+" coming
straight at you: "if that is how you gonna play it we need a bullet model").

A solid bullet: a round nose, a straight body and a flat base, with a tracer tail behind it that tapers to a point, all one
closed lathe along +X (the nose at +X, the way the actor flies). Drawn additive (RSQSM_Round's RenderStyle), so the skin's
brightness is the look: a white-hot nose and body, the tail fading from orange to nothing. Head on: a bright round bullet with
a glow round it; from the side: a bullet and its streak. Units are map units (MODELDEF Scale 1).
    python3 tools/bullet/gen_bullet.py   ->  models/rsqsm/bullet.obj, models/rsqsm/bullet.png
RSQ Melee (models/rsqml) and BD22 VR Reloaded's True Bullets (src/models/rsb) carry copies of the same two files.
"""
import math, os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'models', 'rsqsm')
SEG = 12
R = 0.75                      # the round's radius (map units): a 1.5-unit slug, big enough to read at range
# the profile, nose to tail: (x, radius, u) -- u is the skin's column (0 the nose, 1 the tail's tip)
PROF = [(4.2, 0.0, 0.00), (3.9, 0.42, 0.04), (3.3, 0.66, 0.09), (2.5, R, 0.14), (0.0, R, 0.30),
        (-0.4, R * 0.92, 0.34), (-4.0, R * 0.55, 0.55), (-9.0, R * 0.22, 0.82), (-14.0, 0.0, 1.00)]

# THE SLOW-MOTION TAIL (owner 2026-12-16: "the best bullet trail we can get" / "performance is always a concern"): the same
# bullet with its tracer stretched, one mesh per length, picked as the round's frame (RSQR A-F, MODELDEF): a long exposure in
# slow motion for one model and no particles. TAILS[k] multiplies the tail's length behind the base (x < -0.4); the skin's u
# runs the whole tail, so a long tail still fades to nothing at its tip. Lengths: 14, 27, 48, 68, 95, 136 map units.
TAILS = [1.0, 2.0, 3.5, 5.0, 7.0, 10.0]

def mesh(m=1.0, name='bullet.obj', tail_only=False):
    # tail_only: the tracer alone, from the base back (RSQSM_TailRider: the stretched tail behind another mod's bullet,
    # Brutal Doom's tracers drawn as BD22 VR's True Bullets, which carry this same mesh)
    v, vt, f = [], [], []
    for (x, r, u) in [q for q in PROF if q[0] <= -0.4] if tail_only else PROF:
        if x < -0.4: x = -0.4 + (x + 0.4) * m
        for s in range(SEG + 1):
            a = 2 * math.pi * s / SEG
            v.append((x, r * math.cos(a), r * math.sin(a)))
            vt.append((u, s / SEG))
    n = SEG + 1
    rows = len(v) // n
    for i in range(rows - 1):
        for s in range(SEG):
            a, b = i * n + s, i * n + s + 1
            c, d = (i + 1) * n + s + 1, (i + 1) * n + s
            f.append((a, d, c, b))
    lines = ['# RSQ SlowMo: the slowed enemy round (tools/bullet/gen_bullet.py)']
    lines += ['v %.4f %.4f %.4f' % p for p in v]
    lines += ['vt %.4f %.4f' % t for t in vt]
    lines += ['f ' + ' '.join('%d/%d' % (k + 1, k + 1) for k in q) for q in f]
    open(os.path.join(OUT, name), 'w').write('\n'.join(lines) + '\n')

def skin():
    W, H = 64, 8
    im = Image.new('RGBA', (W, H))   # alpha fades the tail too, for mods that draw it Normal (BD22 VR's True Bullets)
    for x in range(W):
        u = x / (W - 1)
        if u < 0.32:            # the bullet: white-hot nose easing to a hot yellow body
            t = u / 0.32
            c = (255, int(255 - 40 * t), int(235 - 150 * t), 255)
        else:                   # the tracer: orange to red to nothing (additive: black is invisible; alpha for Normal)
            t = (u - 0.32) / 0.68
            k = (1 - t) ** 1.6
            c = (int(255 * k), int((150 - 110 * t) * k), int(40 * k * (1 - t)), int(255 * k))
        for y in range(H):
            im.putpixel((x, y), c)
    im.save(os.path.join(OUT, 'bullet.png'))

if __name__ == '__main__':
    mesh(); skin()
    for k, m in enumerate(TAILS[1:], 1): mesh(m, 'bullet_t%d.obj' % k)   # frame A is bullet.obj itself
    for k, m in enumerate(TAILS[1:], 1): mesh(m, 'tail_t%d.obj' % k, tail_only=True)
    print('wrote models/rsqsm/bullet.obj, bullet_t1-%d.obj, tail_t1-%d.obj and bullet.png' % (len(TAILS) - 1, len(TAILS) - 1))
