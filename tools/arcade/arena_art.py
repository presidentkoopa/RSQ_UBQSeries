#!/usr/bin/env python3
"""TOOL ONLY. PLACE YOUR BETS: the bet board of the break room's arena, in the look of the owner's own picture (2026-12-23 00:36), and its letters.

His picture is 640 x 480 dots drawn three times over, in the renders' own alphabet (design/arcade_systems/art_scripts/kit.py). Everything here is
laid on the same dots, and written twice as large (2 texels a dot), so that it stays crisp close by. zscript/rsqas/arena.zs lays the living part
(names, health, odds, stakes, gold, the clock, the two fighters) on the same dots: its numbers are his picture's.
  graphics/rsqas/arena/RQBOARD.png        the board without what changes: title, rays, dots, slash, boxes, the line at the foot
  graphics/rsqas/arena/RQBVS.png          the VS, which stands before the fighters
  graphics/rsqas/arena/RQBDIRT.png        years of an arcade, over the board and all that is on it: a cracked corner, scuffs, a drip, dust (his word on all the machines, 00:30)
  graphics/rsqas/arena/RQBCOAR / B.png    the two coasters on the counter; RQBPIL1..5 the coins on them, more and more
  graphics/rsqas/arena/RQBGATR / B.png    the neon round a gate; RQBHOT the ring that closes in late in a fight; RQBMARK the star in the middle of the floor
  graphics/rsqas/arena/RQBBARR / B / K    the health bars: red, blue, the empty part
  THE REST OF THE PLACE (owner 01:18: "some big screens on opposing walls, some floating purple lost souls in the arena as camera 1 and camera 2, some rows of
  seating ... consider it an neon arcade art project"):
  RQBFRM1 / 2     a screen's frame with its lines, its number, its red light, over a picture of 256 x 144; RQBDOT the light when it is live; RQBSTA0..3 the static under it
  RQBCAM1 / 2     the camera a soul carries; RQBHALO its light; RQBEYE0..3 eyes in the last rows; RQBCUP what they throw
  RQBRING RQBSTAR the neon over the pit, lying flat: a ring of the thirteen tiers' colors, a star in it; RQBORB00..12 a light a tier, going round it
  graphics/rsqas/arena/RQB<set><nnn>.png  letters: N M names with a red / blue shadow; S the stake; D gold, large; P L taglines; W white; Y gold;
                                          V the pale violet; R red; T the title's (4 times, smoothed)
  python3 -I tools/arcade/arena_art.py [preview.png]      preview: the finished board, its monsters from pk3/RSQ_BabelTiers_<Tier>.pk3
"""
import io, math, os, re, struct, sys, zipfile, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(REPO, 'ArcadeSystems', 'graphics', 'rsqas', 'arena')
KIT = open(os.path.join(REPO, 'design', 'arcade_systems', 'art_scripts', 'kit.py')).read()
G = {c: np.array([[ch == '1' for ch in r] for r in s.split()], bool) for c, s in re.findall(r"^g\('(.)','([01 ]+)'\)", KIT, re.M)}
G["'"] = np.array([[ch == '1' for ch in r] for r in '0011000 0011000 0010000 0000000 0000000 0000000 0000000'.split()], bool)
W, H, X = 640, 480, 2                               # the picture's dots; texels a dot
INK, GOLD = (10, 6, 18), (255, 229, 74)
RED, BLUE = (255, 74, 51), (72, 184, 255)
RAY = {0: ((212, 32, 46), (160, 16, 32)), 1: ((32, 98, 210), (16, 64, 160))}
TITLE = [(0, (255, 255, 255)), (.28, (255, 255, 255)), (.3, (255, 250, 150)), (.52, (255, 238, 80)), (.54, (255, 196, 40)), (.78, (255, 160, 36)), (.8, (255, 100, 44)), (1, (255, 84, 44))]
VSC = [(255, 255, 255)] * 3 + [(255, 250, 176)] * 2 + [(255, 255, 60)] * 2 + [(255, 140, 24)] * 3 + [(255, 40, 24)]


def epx(m):
    a = np.pad(m, 1); p = a[1:-1, 1:-1]; u = a[:-2, 1:-1]; d = a[2:, 1:-1]; l = a[1:-1, :-2]; r = a[1:-1, 2:]
    o = np.zeros((m.shape[0] * 2, m.shape[1] * 2), bool)
    o[0::2, 0::2] = np.where((l == u) & (l != d) & (u != r), u, p); o[0::2, 1::2] = np.where((u == r) & (u != l) & (r != d), r, p)
    o[1::2, 0::2] = np.where((d == l) & (d != r) & (l != u), l, p); o[1::2, 1::2] = np.where((r == d) & (r != u) & (d != l), d, p)
    return o


def big(m, k, smooth):
    n = 1
    while smooth and n < k and n < 4: m = epx(m); n *= 2
    return np.repeat(np.repeat(m, k // n, 0), k // n, 1)


def grow(m, t):
    o = np.zeros_like(m)
    for y in range(-t, t + 1):
        for x in range(-t, t + 1): o |= np.roll(np.roll(m, y, 0), x, 1)
    return o


def ramp(h, stops):
    y = np.linspace(0, 1, h); return np.stack([np.interp(y, [s[0] for s in stops], [s[1][i] for s in stops]) for i in range(3)], 1)


def row(text, sp=8):
    m = np.zeros((7, sp * len(text)), bool)
    for i, c in enumerate(text): m[:, i * sp:i * sp + 7] = G[c]
    return m


def put(a, m, x, y, col):
    """col: one color, or one a row of m"""
    h, w = m.shape; t = a[y:y + h, x:x + w]; m = m[:t.shape[0], :t.shape[1]]
    c = np.asarray(col, np.float32); t[m] = (np.broadcast_to(c[:, None], (h, w, 3))[:m.shape[0], :m.shape[1]][m] if c.ndim == 2 else c)


def save(a, name, colors=0, k=X):
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)); im = im.resize((im.width * k, im.height * k), Image.NEAREST)
    if colors: im = im.quantize(colors, dither=Image.Dither.NONE)
    im.save(os.path.join(OUT, name + '.png'), optimize=True)


def letters():
    # set: how many dots a dot of the letter, its color, its shadow
    sets = {'N': (2, (255, 255, 255), RED), 'M': (2, (255, 255, 255), BLUE), 'S': (2, (255, 255, 255), (44, 10, 22)), 'D': (2, (255, 184, 60), (110, 52, 20)),
            'P': (1, (255, 159, 151), None), 'L': (1, (150, 206, 255), None), 'W': (1, (255, 255, 255), None), 'Y': (1, (255, 184, 60), None),
            'V': (1, (176, 160, 208), None), 'R': (1, (255, 110, 91), None)}
    n = 0
    for ch, g in G.items():
        if ch in ' #_' or ord(ch) > 126: continue
        for tag, (k, col, sh) in sets.items():
            m = big(g, k, False); a = np.zeros((8 * k, 8 * k, 4), np.float32)
            if sh: a[k:k + 7 * k, k:k + 7 * k][m] = (*sh, 255)
            a[:7 * k, :7 * k][m] = (*col, 255)
            save(a, 'RQB%s%03d' % (tag, ord(ch))); n += 1
        m = np.pad(big(g, 4, True), 3); e = grow(m, 3); a = np.zeros((*m.shape, 4), np.float32); a[e] = (60, 24, 92, 255); a[grow(m, 1)] = (24, 8, 40, 255)
        a[..., :3][m] = np.repeat(ramp(m.shape[0], TITLE)[:, None], m.shape[1], 1)[m]
        save(a, 'RQBT%03d' % ord(ch)); n += 1
    return n


def slash(y):                                       # where the white slash is at a row: his picture's 1080 at the top, 887 at the foot
    return 360 - (y - 55) * (360 - 296) / 297.0


def soil(w, h, seed):
    """dirt as black with an alpha: dust thick in the corners, blotches, a few scuffs; whole dots, a few steps of it"""
    g = np.random.RandomState(seed); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); al = np.zeros((h, w), np.float32); col = np.zeros((h, w, 3), np.float32); col[:] = (30, 20, 12)
    e = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)); al += np.clip(1 - e / 26., 0, 1) ** 2 * 120
    for i in range(int(w * h / 9000)):
        cx, cy, q = g.uniform(0, w), g.uniform(0, h), g.uniform(8, 34); al += np.clip(1 - np.hypot(xx - cx, (yy - cy) * 1.5) / q, 0, 1) * g.uniform(10, 38)
    al = al * (.62 + .38 * g.rand(h, w)); al = np.round(np.minimum(al, 170) / 14) * 14
    return np.dstack([col, al])


def scuff(o, x, y, n, length, seed, col=(214, 206, 220), al=90):
    """a bundle of scratches"""
    g = np.random.RandomState(seed); a = g.uniform(-.5, .5)
    for i in range(n):
        x0, y0, l = x + g.uniform(-7, 7), y + g.uniform(-5, 5), length * g.uniform(.4, 1)
        for t in range(int(l)):
            px, py = int(x0 + t), int(y0 + t * a + math.sin(t * .11) * 1.2)
            if 0 <= px < o.shape[1] and 0 <= py < o.shape[0] and g.rand() < .8: o[py, px] = (*col, al)


def drip(o, x, y, length, seed, col=(74, 38, 16), wide=3):
    g = np.random.RandomState(seed)
    for t in range(length):
        w = wide if t < length * .3 else max(1, wide - 1); c = 190 if t < length - 5 else 225
        k = x + int(round(math.sin(t * .05 + seed)))
        if t >= length - 5: w = wide + 1
        o[min(y + t, o.shape[0] - 1), k:k + w] = (*col, c)
        if g.rand() < .3: o[min(y + t, o.shape[0] - 1), k] = (128, 78, 40, c)


def crack(o, cx, cy, seed, reach, chip):
    """the glass broken at a corner: cracks from where it was hit, rings between them, and a piece gone"""
    g = np.random.RandomState(seed); d = Image.new('L', (o.shape[1], o.shape[0]), 0); dr = ImageDraw.Draw(d); rays = []
    for a in np.arange(95, 178, 11):
        p = [(cx, cy)]; b = math.radians(a + g.uniform(-4, 4)); l = reach * g.uniform(.45, 1)
        for q in np.arange(.2, 1.01, .2): p.append((cx + math.cos(b) * l * q + g.uniform(-3, 3), cy + math.sin(b) * l * q + g.uniform(-3, 3)))
        dr.line(p, fill=255); rays.append(p)
    for k in (1, 2):
        for u, v in zip(rays, rays[1:]):
            if g.rand() < .75: dr.line([u[k], v[k]], fill=160)
    m = np.asarray(d); o[np.roll(np.roll(m, 1, 0), 1, 1) > 0] = (0, 0, 0, 150); o[m > 0] = (226, 232, 255, 200); o[m == 160] = (190, 200, 230, 130)
    yy, xx = np.mgrid[0:o.shape[0], 0:o.shape[1]]; gone = (cx - xx) * .8 + (yy - cy) * 1.1 + 4 * np.sin(yy * .5) < chip; o[gone] = (3, 2, 6, 255)


def dirt():
    o = soil(W, H, 11)
    for x, y, n, l, sd in ((36, 150, 5, 46, 1), (250, 318, 6, 60, 2), (540, 96, 4, 40, 3), (396, 330, 4, 34, 4), (180, 444, 4, 50, 5), (560, 440, 3, 30, 6)): scuff(o, x, y, n, l, sd)
    drip(o, 604, 56, 118, 2); drip(o, 611, 56, 61, 5, wide=2); drip(o, 9, 356, 74, 3, wide=2)
    crack(o, 639, 0, 8, 92, 20)
    save(o, 'RQBDIRT')


def dead(a, y0, y1, x0, x1):
    """a length of the gold tube that has burned out"""
    a[y0 - 2:y1 + 2, x0:x1] = INK; a[y0:y1, x0:x1] = (74, 62, 40); a[y0:y1, x0:x0 + 3] = a[y0:y1, x1 - 3:x1] = (138, 92, 30)


def board():
    a = np.zeros((H, W, 3), np.float32); a[:] = INK
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); side = (xx > slash(yy)).astype(int)
    for s, (cx, cy) in enumerate(((160, 210), (480, 210))):     # the rays, from behind each fighter
        k = ((np.degrees(np.arctan2(yy - cy, xx - cx)) + 360) / 11.25).astype(int) % 2
        for j in (0, 1): a[(side == s) & (k == j)] = RAY[s][j]
    # the floor: dots of the dark, wider row by row, till only a net is left, and then nothing
    for r in range(11):
        y0 = 264 + r * 8 - (r > 0) * 2; size = min(1 + r, 7) if r else 1; pitch = 12 if r == 0 else 8
        for y in range(y0, min(y0 + size, 336)):
            a[y, ((xx[0] + (r % 2) * pitch // 2) % pitch) < size] = INK
    a[334:352] = INK
    band = np.abs(xx - slash(yy)) < 4.6; a[band & (yy > 54)] = (255, 255, 255)
    a[:52] = INK; a[355:] = INK
    a[52:55] = GOLD; a[352:355] = GOLD
    for y, f in ((51, .28), (50, .14), (55, .28), (56, .14), (351, .25), (355, .28), (356, .14)): a[y] = a[y] * (1 - f) + np.array(GOLD, np.float32) * f
    dead(a, 52, 55, 452, 498); dead(a, 352, 355, 58, 88); a[58:62, 470:474] = (60, 14, 20)        # two lengths of the tube have burned out, one spat
    # the title
    m = np.pad(big(row('PLACE YOUR BETS'), 4, True), 4); x0, y0 = 78 - 4, 12 - 4
    put(a, np.roll(np.roll(grow(m, 1), 3, 0), 3, 1), x0, y0, (2, 0, 4)); put(a, grow(m, 2), x0, y0, (70, 32, 104)); put(a, grow(m, 1), x0, y0, (116, 60, 140)); put(a, m, x0, y0, ramp(m.shape[0], TITLE))
    # the two boxes and their stake plates
    for x0, col, tint in ((16, RED, (26, 12, 28)), (330, BLUE, (20, 16, 38))):
        a[364:436, x0:x0 + 294] = np.array(tint, np.float32) * np.linspace(1.35, .7, 72)[:, None, None]
        for t, f in ((3, .16), (2, .26), (1, .4)): e = a[364 - t:436 + t, x0 - t:x0 + 294 + t]; c = np.array(col, np.float32) * f; e[:1] = e[-1:] = c; e[:, :1] = e[:, -1:] = c
        e = a[364:436, x0:x0 + 294]; e[:2] = e[-2:] = col; e[:, :2] = e[:, -2:] = col
        a[398:428, x0 + 212:x0 + 284] = np.array(col, np.float32); a[426:428, x0 + 212:x0 + 284] = np.array(col, np.float32) * .62
    save(a, 'RQBOARD', 160)
    # VS
    w = np.zeros((66, 131, 4), np.float32); c = np.array([VSC[min(max(int((y - 5) / 56 * len(VSC)), 0), len(VSC) - 1)] for y in range(66)], np.float32)
    for ch, x in (('V', 5), ('S', 70)):                 # the S stands before the V, its edge over it
        m = np.zeros((66, 131), bool); m[5:61, x:x + 56] = big(G[ch], 8, True)
        w[grow(m, 4)] = (0, 0, 0, 255); w[grow(m, 2)] = (255, 255, 255, 255); w[..., :3][m] = np.repeat(c[:, None], 131, 1)[m]
    save(w, 'RQBVS')


def bits():
    for n, c in (('R', RED), ('B', BLUE), ('K', (44, 30, 54))):
        a = np.zeros((8, 8, 3), np.float32); a[:] = c; a[:2] = np.minimum(np.array(c, np.float32) * 1.25 + 26, 255); a[-2:] = np.array(c, np.float32) * .62; save(a, 'RQBBAR' + n, k=1)


def saveat(a, name, k=1):
    """a picture hung by its middle"""
    save(a, name, k=k); f = os.path.join(OUT, name + '.png'); d = open(f, 'rb').read(); c = b'grAb' + struct.pack('>ii', a.shape[1] * k // 2, a.shape[0] * k // 2)
    open(f, 'wb').write(d[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + d[33:])


TIERS = [(214, 178, 128), (92, 242, 60), (62, 124, 255), (208, 66, 255), (70, 236, 255), (190, 112, 50), (255, 196, 32), (255, 106, 24), (176, 178, 190), (255, 40, 30), (116, 66, 255), (226, 30, 122), (255, 246, 222)]     # tools/arcade/forge/neon.py


def lit(size, draw, col, wide, glow):
    """a tube of light on nothing, for adding: draw(d, s, w) on a sheet 2 times as large; col one color or a picture"""
    m = Image.new('L', (size * 2, size * 2)); draw(ImageDraw.Draw(m), 2, int(wide * 2)); m = m.resize((size, size), Image.BOX); t = np.asarray(m, np.float32) / 255
    b = lambda q: np.asarray(m.filter(ImageFilter.GaussianBlur(q)), np.float32) / 255
    core = np.clip(b(wide * .22) * 1.7 - .8, 0, 1)[..., None]; c = np.asarray(col, np.float32); al = np.clip(t + b(glow) * 1.1 + b(glow * 3) * .9, 0, 1)
    rgb = c * (1 - core * .8) + 255 * core * .8
    return np.dstack([np.broadcast_to(rgb, (size, size, 3)), al * 255])


def place():
    g = np.random.RandomState(3)
    # ---- a screen's frame, 280 x 168 round 256 x 144: a fat bezel, a tube inside it, the lines, the number, the light
    for n, tube in ((1, (176, 96, 255)), (2, (72, 216, 255))):
        h, w = 168, 280; a = np.zeros((h, w, 4), np.float32); yy, xx = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
        a[e < 12] = (30, 27, 38, 255); a[e == 0] = (6, 5, 9, 255); a[(e == 1) & ((yy < 2) | (xx < 2))] = (98, 92, 112, 255); a[e == 11] = (4, 3, 7, 255)
        noise = g.rand(h, w); wear = (e < 11) & (noise > .93); a[wear, :3] *= 1.5; wear = (e < 11) & (noise < .10); a[wear, :3] *= .55
        for d, f in ((6, 1.), (7, 1.), (5, .45), (8, .45), (4, .18), (9, .18)): a[e == d, :3] = a[e == d, :3] * (1 - f) + np.array(tube, np.float32) * f
        a[(e == 6) & (g.rand(h, w) < .9), :3] = np.array(tube, np.float32) * .4 + 153
        a[(e > 3) & (e < 10) & (yy < 12) & (xx > 186) & (xx < 214)] = (52, 44, 60, 255)                # a length of the tube is dead
        for x, y in ((3, 3), (w - 5, 3), (3, h - 5), (w - 5, h - 5)): a[y:y + 2, x:x + 2] = (128, 118, 104, 255)
        inn = e >= 12; a[inn & (yy % 3 == 0)] = (0, 0, 0, 74); a[inn & (e < 20)] = np.where((yy % 3 == 0)[inn & (e < 20)][:, None], (0, 0, 0, 120), (0, 0, 0, 60))
        o = np.zeros((h, w, 4), np.float32); scuff(o, 60, 120, 4, 40, n + 40); scuff(o, 214, 60, 4, 34, n + 50)
        if n == 2: crack(o, w - 13, 12, 9, 62, 13)
        else: drip(o, 40, 12, 46, 3, wide=2)
        o[~inn] = 0; m = o[..., 3] > 0; a[m] = o[m]
        m = big(G[str(n)], 2, False); q = grow(np.pad(m, 2), 2); a[20:20 + q.shape[0], 246:246 + q.shape[1]][q] = (8, 4, 12, 255); a[22:22 + m.shape[0], 248:248 + m.shape[1]][m] = (255, 255, 255, 255)
        r2 = (xx - 26) ** 2 + (yy - 28) ** 2; a[r2 < 50] = (8, 4, 12, 255); a[r2 < 30] = (64, 12, 14, 255)
        save(a, 'RQBFRM%d' % n, k=2)
    yy, xx = np.mgrid[0:16, 0:16]; d = np.hypot(xx - 7.5, yy - 7.5); a = np.zeros((16, 16, 4), np.float32); a[..., :3] = (255, 42, 28); a[..., 3] = np.clip(1 - (d - 5) / 3, 0, 1) ** 1.5 * 255; a[np.hypot(xx - 5.5, yy - 5.5) < 1.6, :3] = (255, 200, 180); save(a, 'RQBDOT', k=2)      # its red light, when it is live
    for i in range(4):                                  # static: grey dots in runs, a band rolling down
        v = g.rand(72, 128) ** 2.2; v = np.repeat(np.repeat(v, 2, 0), 2, 1); y = np.arange(144)[:, None]; band = np.clip(1 - np.abs((y - i * 36 - 18)) / 16., 0, 1); a = (v * 74 + 8 + band * 34)[..., None] * np.array((.86, .84, 1.12), np.float32); a[::3] *= .5
        save(a, 'RQBSTA%d' % i, 48, k=1)
    # ---- the souls' things
    for n in (1, 2):
        h, w = 26, 30; a = np.zeros((h, w, 4), np.float32); yy, xx = np.mgrid[0:h, 0:w]
        a[5:24, 2:28] = (52, 48, 60, 255); a[5, 2:28] = (120, 112, 130, 255); a[23, 2:28] = (20, 18, 24, 255); a[5:24, 2] = (92, 86, 102, 255); a[1:5, 6:13] = (36, 33, 42, 255); a[8:11, 4:9] = (120, 66, 28, 255); a[20:22, 20:27] = (98, 52, 24, 255)
        r2 = np.hypot(xx - 12, yy - 14.5); a[r2 < 8.4] = (18, 16, 22, 255); a[(r2 < 8.4) & (r2 > 7)] = (150, 142, 160, 255); a[r2 < 5.6] = (40, 20, 92, 255); a[r2 < 3.6] = (96, 60, 200, 255); a[np.hypot(xx - 10, yy - 12) < 1.6] = (255, 250, 255, 255)
        m = G[str(n)]; a[9:16, 20:27][m] = (255, 255, 255, 255); saveat(a, 'RQBCAM%d' % n, k=2)
    yy, xx = np.mgrid[0:64, 0:64]; d = np.hypot(xx - 31.5, yy - 31.5) / 32; a = np.zeros((64, 64, 4), np.float32); a[..., :3] = (150, 70, 255); a[..., 3] = np.clip(1 - d, 0, 1) ** 1.7 * 190; saveat(a, 'RQBHALO')
    for i, c in enumerate(((255, 70, 40), (255, 190, 60), (96, 255, 110), (210, 120, 255))):
        a = np.zeros((16, 32, 4), np.float32); yy, xx = np.mgrid[0:16, 0:32]
        for cx in (10, 21): q = np.hypot((xx - cx) * .9, (yy - 8) * 1.5); a[..., :3] = c; a[..., 3] = np.maximum(a[..., 3], np.clip(1.25 - q / 4.6, 0, 1) ** 1.6 * 230)
        for cx in (10, 21): a[7:9, cx - 1:cx + 2] = (255, 248, 226, 255)
        saveat(a, 'RQBEYE%d' % i)
    a = np.zeros((12, 9, 4), np.float32); a[1:12, 1:8] = (232, 226, 214, 255); a[1, 0:9] = (255, 255, 250, 255); a[5:8, 1:8] = (255, 60, 60, 255); a[2:12, 6:8, :3] *= .7; a[10:, 1] = a[10:, 7] = 0; saveat(a, 'RQBCUP', k=2)
    # ---- the neon over the pit
    S = 512; yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); an = (np.degrees(np.arctan2(yy - 255.5, xx - 255.5)) + 360) % 360; col = np.array(TIERS, np.float32)[np.minimum((an / (360 / 13.)).astype(int), 12)]
    col[(xx - 255.5) ** 2 + (yy - 255.5) ** 2 < 204 ** 2] = (255, 70, 40)
    def ring(d, k, w):
        for i in range(13):
            if i != 5: d.arc((26 * k, 26 * k, (S - 26) * k, (S - 26) * k), i * 360 / 13 + 2.5, (i + 1) * 360 / 13 - 2.5, 255, w)       # the brown one has been out for years
        d.ellipse((58 * k, 58 * k, (S - 58) * k, (S - 58) * k), outline=255, width=max(2, w // 2))
    a = lit(S, ring, col, 9, 5)
    for i in range(13):                                 # the clamps that hold the tubes
        t = math.radians(i * 360 / 13); x, y = 255.5 + 229.5 * math.cos(t), 255.5 + 229.5 * math.sin(t); q = np.hypot(xx - x, yy - y) < 7; a[q] = (74, 68, 84, 255)
    saveat(a, 'RQBRING')
    p = [(255.5 + 196 * math.sin(math.radians(144 * i)), 255.5 - 196 * math.cos(math.radians(144 * i))) for i in range(6)]
    saveat(lit(S, lambda d, k, w: d.line([(x * k, y * k) for x, y in p], fill=255, width=w, joint='curve'), (255, 34, 74), 9, 6), 'RQBSTAR')
    # ---- the floor's: a star to face off over, and the ring that closes in: fire, hottest at its line, gone toward the outside
    p2 = [(127.5 + 92 * math.sin(math.radians(144 * i)), 127.5 - 92 * math.cos(math.radians(144 * i))) for i in range(6)]
    def mark(d, k, w): d.line([(x * k, y * k) for x, y in p2], fill=255, width=w, joint='curve'); d.ellipse((24 * k, 24 * k, 232 * k, 232 * k), outline=255, width=w)
    saveat(lit(256, mark, (190, 110, 255), 5, 4), 'RQBMARK')
    d = np.hypot(xx - 255.5, yy - 255.5); an = np.degrees(np.arctan2(yy - 255.5, xx - 255.5)); tongue = 12 + 7 * np.sin(np.radians(an * 26)) + 5 * np.sin(np.radians(an * 61 + 40))
    q = np.where(d < 214, np.exp(-(214 - d) / 5.), np.exp(-(d - 214) / np.maximum(tongue, 2))) * np.clip((255 - d) / 12, 0, 1); a = np.zeros((S, S, 4), np.float32); hot = np.clip(1.25 - np.abs(d - 214) / 5, 0, 1)[..., None]
    a[..., :3] = np.array((255, 78, 20), np.float32) * (1 - hot) + np.array((255, 236, 170), np.float32) * hot; a[..., 3] = np.clip(q * 1.1, 0, 1) * 255; saveat(a, 'RQBHOT')
    # ---- a gate's neon: an arch of three tubes, horns on it, one length of the outer tube dead
    for n, c in (('R', (255, 60, 40)), ('B', (60, 170, 255))):
        def arch(d, k, w):
            for j, g_ in enumerate((0, 16, 32)):
                b = [(20 + g_, 300), (20 + g_, 84 + g_ * .7), (64 + g_ * .7, 40 + g_ * .8), (320 - g_ * .7, 40 + g_ * .8), (364 - g_, 84 + g_ * .7), (364 - g_, 300)]
                for u, v in zip(b, b[1:]):
                    if not (j == 0 and v == b[5]): d.line([(u[0] * k, u[1] * k), (v[0] * k, v[1] * k)], fill=255, width=w)
                    else: d.line([(u[0] * k, u[1] * k), (v[0] * k, 170 * k)], fill=255, width=w)
            for s_ in (1, -1): d.line([((192 + s_ * x) * k, y * k) for x, y in ((22, 40), (40, 30), (52, 14), (54, 4))], fill=255, width=w, joint='curve')
        a = lit(384, arch, c, 6, 5)[:300]; a[34:46, 58:62] = a[34:46, 322:326] = (70, 64, 80, 255); save(a, 'RQBGAT' + n, k=1)
    # ---- the coasters and the coins
    for n, c in (('R', RED), ('B', BLUE)):
        yy, xx = np.mgrid[0:64, 0:64]; d = np.hypot(xx - 31.5, yy - 31.5); a = np.zeros((64, 64, 4), np.float32); c = np.array(c, np.float32); a[d < 26] = (*(c * .20), 255); a[(d < 26) & (d > 22)] = (*c, 255); a[(d < 24.6) & (d > 23.4)] = (*(c * .3 + 178), 255)
        o = d >= 26; a[o, :3] = c; a[o, 3] = (np.clip(1 - (d - 26) / 6, 0, 1) ** 2 * 150)[o]
        m = (d < 13) & (d > 11) | (d < 6); a[m] = (*(c * .75 + 60), 255); w = np.hypot(xx - 40, yy - 22); a[(w < 13) & (w > 11.6) & (d < 25), :3] *= .55         # somebody's glass stood here
        saveat(a, 'RQBCOA' + n)
    for n, heights in enumerate(((2,), (4,), (5, 3), (7, 5, 3), (9, 8, 6, 4)), 1):      # stacks of coins seen from the side, one behind another
        w = 13 * len(heights) + 6; h = 34; a = np.zeros((h, w, 4), np.float32); g = np.random.RandomState(n)
        for i, t in enumerate(heights):
            for j in range(t):
                x, y = 2 + i * 13 + g.randint(-1, 2), h - 4 - j * 3
                a[y - 1:y + 3, x:x + 14] = (58, 28, 8, 255); a[y:y + 2, x + 1:x + 13] = (226, 150, 34, 255); a[y, x + 1:x + 13] = (255, 206, 84, 255); a[y:y + 2, x + 3:x + 5] = (255, 244, 190, 255); a[y + 1, x + 9:x + 13] = (160, 90, 20, 255)
            y = h - 4 - t * 3 + 1; a[y - 1:y + 2, x + 2:x + 12] = (255, 214, 96, 255); a[y - 2, x + 3:x + 11] = (58, 28, 8, 255); a[y, x + 4:x + 10] = (238, 170, 48, 255)
        save(a, 'RQBPIL%d' % n, k=2); f = os.path.join(OUT, 'RQBPIL%d.png' % n); q = open(f, 'rb').read(); c = b'grAb' + struct.pack('>ii', w, h * 2 - 2); open(f, 'wb').write(q[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + q[33:])
    yy, xx = np.mgrid[0:32, 0:32]; d = np.hypot(xx - 15.5, yy - 15.5) / 16
    for i, c in enumerate(TIERS):
        core = np.clip(1.5 - d * 3.4, 0, 1)[..., None]; a = np.zeros((32, 32, 4), np.float32); a[..., :3] = np.array(c, np.float32) * (1 - core * .8) + 255 * core * .8; a[..., 3] = np.clip(np.clip(1.6 - d * 3, 0, 1) + np.clip(1 - d, 0, 1) ** 2 * .6, 0, 1) * 255
        saveat(a, 'RQBORB%02d' % i)


# ---- THE PREVIEW: as arena.zs lays it. The numbers are the same as there.
def art(tier, name):
    z = zipfile.ZipFile(os.path.join(REPO, 'pk3', 'RSQ_BabelTiers_%s.pk3' % tier)); f = [i for i in z.namelist() if i.rsplit('/', 1)[-1].split('.')[0] == name][0]
    im = Image.open(io.BytesIO(z.read(f))).convert('RGBA'); return im.crop(im.getbbox())


def preview(path):
    b = Image.open(os.path.join(OUT, 'RQBOARD.png')).convert('RGBA')

    def pic(n): return Image.open(os.path.join(OUT, n + '.png')).convert('RGBA')

    def text(s, tag, x, y, right=False):
        adv = {'N': 16, 'M': 16, 'S': 16, 'D': 16, 'T': 32}.get(tag, 8); x = x - adv * len(s) if right else x; o = 3 if tag == 'T' else 0
        for i, c in enumerate(s):
            if c != ' ': b.alpha_composite(pic('RQB%s%03d' % (tag, ord(c))), ((x + i * adv - o) * X, (y - o) * X))
    for im, cx, fly in ((art('Red', 'BOSSA1'), 149, 0), (art('FireBlu', 'HEADA1'), 486, 1)):
        s = min(215. / im.width, 245. / im.height) * X; im = im.resize((round(im.width * s), round(im.height * s)), Image.NEAREST)
        foot = 348 * X - (245 * X - im.height) // 2 * fly
        dark = Image.new('RGBA', im.size, (0, 0, 0, 0)); dark.paste((0, 0, 0, 255), mask=im.getchannel('A').point(lambda v: 255 if v > 90 else 0))
        for dx, dy in ((-3, 0), (3, 0), (0, -3), (0, 3)): b.alpha_composite(dark, (cx * X - im.width // 2 + dx * X, foot - im.height + dy * X))     # his picture's black edge
        b.alpha_composite(im, (cx * X - im.width // 2, foot - im.height))
    vs = pic('RQBVS'); b.alpha_composite(vs, (316 * X - vs.width // 2, 203 * X - vs.height // 2))
    for x, name, line, hp, pays, stake, tag, sub in ((26, 'RED BARON', 'RETURNING CHAMP', '2,510 HP', 'PAYS 6 TO 5', '100G', 'N', 'P'), (340, 'FIREBLU CACO', 'CHALLENGER', '756 HP', 'PAYS 9 TO 2', '50G', 'M', 'L')):
        text(name, tag, x, 373); text(line, sub, x, 394); text(hp, 'W', x, 410); text(pays, 'Y', x, 422); text(stake, 'S', x + 238 - len(stake) * 8, 406)
    text('GOLD 1,240', 'D', 16, 446); text('BETTING CLOSES IN 07', 'R', 624, 464, True)
    b.alpha_composite(pic('RQBDIRT'))
    b.convert('RGB').save(path); print('preview', path, b.size)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT): os.remove(os.path.join(OUT, f))              # (everything in there is written here)
    board(); dirt(); bits(); place(); n = letters()
    print('arena art:', n, 'letters,', sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, 'KB')
    if len(sys.argv) > 1: preview(sys.argv[1])
