#!/usr/bin/env python3
"""gen_weather_art.py -- RSQ Environment's weather art for the place profiles (owner 2026-12-17: "be careful that none of
your added effects come out like little squares or dots, they need to be visually appealing and optimized in their design
but not basic or simple").

Every drawing follows lab/fx_lab/STYLE.md: hard pixels, ramps of 5-8 steps snapped to Doom's own PLAYPAL, hot core / cool
rim, light drawn additive and dust drawn solid, smoke and dust eroding (bites, crescents, flecks) instead of fading.
Each effect is ONE particle carrying a whole drawing (a wisp, a streak, a burst), animated through ANIMDEFS from its first
drawing (SPF_LOCAL_ANIM), so the look is rich while the particle count stays what a Quest can draw.

    python3 Environment/tools/gen_weather_art.py PLAYPAL_or_IWAD [--sheet out.png]

PLAYPAL is read from an IWAD (doom2.wad, freedoom2.wad: the same palette) or a raw 768-byte PLAYPAL lump.
Writes Environment/textures/rsenv/*.png (the meteors, their trail, burst and circles: gen_meteor_art.py) and prints the ANIMDEFS block (kept in ANIMDEFS.rsenv by hand).
"""
import math, os, struct, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, '..', 'textures', 'rsenv'))


# ---------------------------------------------------------------------------------------------------------------- palette
def load_playpal(path):
    d = open(path, 'rb').read()
    if len(d) == 768 or (len(d) >= 768 and d[:4] not in (b'IWAD', b'PWAD')):
        return [tuple(d[i:i + 3]) for i in range(0, 768, 3)]
    n, off = struct.unpack('<ii', d[4:12])
    for i in range(n):
        o, s, name = struct.unpack('<ii8s', d[off + 16 * i:off + 16 * i + 16])
        if name.rstrip(b'\0') == b'PLAYPAL':
            return [tuple(d[o + j:o + j + 3]) for j in range(0, 768, 3)]
    raise SystemExit('no PLAYPAL in ' + path)


def snap_ramp(pal, stops):
    """each wanted colour to the nearest PLAYPAL entry, duplicates dropped: a dark-to-light ramp in Doom's own colours"""
    out = []
    for c in stops:
        best = min(pal, key=lambda p: (p[0] - c[0]) ** 2 * 0.30 + (p[1] - c[1]) ** 2 * 0.59 + (p[2] - c[2]) ** 2 * 0.11)
        if best not in out:
            out.append(best)
    return out


WANT = {
    # Mars: iron-oxide dust, dark umber shadow to sunlit salmon (Doom's browns and oranges)
    'rust':     [(56, 24, 12), (88, 40, 18), (124, 60, 28), (160, 88, 48), (196, 124, 80), (228, 168, 124)],
    # Phobos / Deimos regolith: cold grey-brown
    'regolith': [(36, 34, 32), (58, 54, 50), (84, 78, 70), (114, 106, 94), (146, 138, 122), (182, 174, 156)],
    # Doom's own fire: the reds, oranges and yellows its fireballs are drawn in, to a white core
    'fire':     [(91, 0, 0), (147, 15, 0), (199, 47, 0), (235, 103, 7), (251, 159, 35), (255, 215, 95), (255, 255, 199), (255, 255, 255)],
    # ash: soot to pale cinder
    'ash':      [(24, 22, 24), (40, 36, 38), (60, 54, 54), (84, 76, 72), (112, 104, 96), (140, 132, 120)],
}


# ------------------------------------------------------------------------------------------------------------------- noise
def vnoise(w, h, scale, seed, octaves=3):
    """fractal value noise in 0..1, smooth (cosine) interpolation, tileable enough for sprites"""
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = scale * (2 ** o)
        gw, gh = int(math.ceil(w / s)) + 2, int(math.ceil(h / s)) + 2
        g = rng.random((gh, gw))
        ys, xs = np.mgrid[0:h, 0:w] / s
        x0, y0 = xs.astype(int), ys.astype(int)
        fx, fy = xs - x0, ys - y0
        fx = (1 - np.cos(fx * math.pi)) / 2
        fy = (1 - np.cos(fy * math.pi)) / 2
        a = g[y0, x0] * (1 - fx) + g[y0, x0 + 1] * fx
        b = g[y0 + 1, x0] * (1 - fx) + g[y0 + 1, x0 + 1] * fx
        acc += amp * (a * (1 - fy) + b * fy)
        tot += amp
        amp *= 0.5
    return acc / tot


def to_img(level, alive, ramp):
    """level 0..1 per pixel -> a ramp step; alive is the hard alpha"""
    h, w = level.shape
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = img.load()
    n = len(ramp)
    for y in range(h):
        for x in range(w):
            if alive[y, x]:
                i = int(np.clip(level[y, x], 0, 0.9999) * n)
                px[x, y] = ramp[i] + (255,)
    return img


def despeckle(alive):
    """drops lone pixels (no 4-neighbour): rule 1's hard pixels, never single specks floating off a solid shape"""
    a = alive.copy()
    h, w = a.shape
    for y in range(h):
        for x in range(w):
            if a[y, x]:
                n = sum(alive[yy, xx] for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)) if 0 <= yy < h and 0 <= xx < w)
                if n == 0:
                    a[y, x] = False
    return a


# ------------------------------------------------------------------------------------------------------------------- wisps
def wisp(w, h, seed, frame, nframes, ramp, sheet=False):
    """a wind-torn dust wisp: two or three wavy strands, dense and curled at the head (left, upwind), thinning downwind.
    Over its life it holds, then gets bitten into crescents, then breaks into flecks (STYLE rule 6). Lit from above."""
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    u = xs / (w - 1)
    v = ys / (h - 1)
    rng = np.random.default_rng(seed)
    shape = np.zeros((h, w))
    strands = 3 if sheet else 2
    for k in range(strands):
        ph = rng.random() * 6.28
        off = (k - (strands - 1) / 2) * (0.20 if sheet else 0.17)
        cy = 0.52 + off + 0.12 * np.sin(2 * math.pi * u * (0.8 + 0.3 * k) + ph) - 0.10 * (u - 0.3)
        thick = (np.sin(math.pi * np.clip(u * (1.0 + 0.15 * k) - 0.02 * k, 0, 1) ** 0.55) ** 0.7) * (0.62 - 0.12 * k) * (1 - 0.30 * u)
        d = np.abs(v - cy) / np.maximum(0.5 * thick, 1e-3)
        shape = np.maximum(shape, np.clip(1 - d ** 1.4, 0, 1) * (1 - 0.18 * k))
    n = vnoise(w, h, 3.0 if not sheet else 4.0, seed, 3)
    bite = vnoise(w, h, 2.2, seed + 101, 2)
    t = frame / max(1, nframes - 1)
    eat = [0.0, 0.08, 0.22, 0.38][min(frame, 3)] if nframes == 4 else t * 0.55
    dens = shape * (0.60 + 0.65 * n) - eat * (0.5 + 0.9 * bite)
    thr = 0.26
    alive = dens > thr
    if frame == nframes - 1:                                         # last drawing: what is left breaks into flecks
        alive &= vnoise(w, h, 1.0, seed + 7, 1) > 0.30
    alive = despeckle(alive)
    lvl = 0.20 + 0.60 * np.clip((dens - thr) / 0.55, 0, 1) + 0.9 * np.clip(0.5 - v, -0.4, 0.4) * 0.6 - 0.12 * t
    if sheet:
        lvl = 0.32 + 0.50 * (lvl - 0.20)                             # the far sheet is lower contrast (aerial haze)
    return to_img(lvl, alive, ramp)


# ------------------------------------------------------------------------------------------------------------------- plume
def plume(size, seed, frame, nframes, ramp):
    """a dust plume thrown up by an impact or a whirl's foot: a cauliflower of lobes swelling up from a wide foot, lit from
    the top left with a dark underside; it holds, then erodes into crescents and flecks (STYLE rule 6)"""
    w = h = size
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    t = frame / max(1, nframes - 1)
    rng = np.random.default_rng(seed)
    grow = 0.70 + 0.30 * t
    lobes = [(0.50, 0.66, 0.30), (0.30, 0.72, 0.20), (0.70, 0.72, 0.20), (0.40, 0.45, 0.22), (0.60, 0.42, 0.21),
             (0.50, 0.25, 0.17), (0.22, 0.58, 0.14), (0.78, 0.56, 0.14)]
    dens = np.zeros((h, w))
    shade = np.zeros((h, w))
    for (lx, ly, lr) in lobes:
        cx = size * (lx + (rng.random() - 0.5) * 0.06)
        cyy = size * (ly - 0.10 * t + (rng.random() - 0.5) * 0.04)
        rr = size * lr * grow
        dd = np.hypot(xs - cx, ys - cyy) / rr
        inside = np.clip(1 - dd, 0, 1)
        # each lobe lit from the top left: brighter on that side of its own dome
        lit = np.clip(((cx - xs) + (cyy - ys)) / (rr * 1.6) + 0.5, 0, 1)
        newer = inside > dens
        shade = np.where(newer, lit, shade)
        dens = np.maximum(dens, inside)
    n = vnoise(w, h, 2.5, seed + 3, 2)
    bite = vnoise(w, h, 2.0, seed + 77, 2)
    eat = [0.0, 0.06, 0.20, 0.40, 0.62][min(frame, 4)]
    d2 = dens * (0.85 + 0.35 * n) - eat * (0.5 + 0.9 * bite)
    alive = d2 > 0.10
    if frame == nframes - 1:
        alive &= vnoise(w, h, 1.0, seed + 5, 1) > 0.45
    alive = despeckle(alive)
    lvl = 0.12 + 0.62 * shade + 0.20 * np.clip(d2, 0, 1) - 0.10 * t
    return to_img(lvl, alive, ramp)


# ------------------------------------------------------------------------------------------------------------- ash, embers
ASH_SHAPES = [
    # a curled flake (cupped, one edge rolled), and a torn strip; '#': body, '+': lit edge, 'o': burning edge
    ["..##....",
     ".#++#...",
     "#+##+#..",
     "#####+#.",
     ".##o##+#",
     "..#oo###",
     "...#####",
     "....##.."],
    ["......#.",
     "....##+#",
     "..##+##.",
     ".#+###..",
     "#####o..",
     "#o###...",
     ".oo#....",
     "........"],
]


def ash(shape, frame, ash_ramp, fire_ramp, burning):
    rows = ASH_SHAPES[shape]
    img = Image.new('RGBA', (8, 8), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == '.':
                continue
            if ch == '+':
                c = ash_ramp[4]
            elif ch == 'o':
                if burning:   # the burning edge flickers through three steps of Doom's fire
                    c = fire_ramp[[3, 5, 4][(frame + x + y) % 3]]
                else:
                    c = ash_ramp[1]
            else:
                c = ash_ramp[2 + ((x * 3 + y) % 2)]
            px[x, y] = c + (255,)
    return img


def ember(frame, ramp):
    """a rising cinder (9 x 14): a white-yellow core in an orange glow with a red rim, and a spark trail below that
    wavers and breaks (the cinder rises; its trail is where it was)"""
    w, h = 9, 14
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    cx, cy = 4.0 + [0, 0.4, 0, -0.4][frame], 3.2
    r = np.hypot((xs - cx) / 1.0, (ys - cy) / 1.15)
    pulse = [1.0, 0.9, 1.08, 0.94][frame]
    glow = np.clip(1.05 - r / (2.9 * pulse), 0, 1)
    sway = np.array([0.0, 0.7, 0.0, -0.7])[frame]
    trail = np.zeros((h, w))
    for k in range(9):
        ty = cy + 2.2 + k * 1.0
        tx = cx + sway * math.sin(k * 0.9 + frame) * (k / 4)
        if (k + frame) % 4 == 3 and k > 2:
            continue
        trail = np.maximum(trail, np.clip(1 - np.hypot(xs - tx, ys - ty) / 0.95, 0, 1) * (0.62 - 0.06 * k))
    lvl = np.maximum(glow, trail)
    alive = lvl > 0.08
    return to_img(np.clip(lvl * 1.05, 0, 1), alive, ramp)


def flame(frame, nframes, ramp, seed=11):
    """a flame tongue (14 x 20) for a fire whirl: a teardrop with licking tips, white-yellow at the root, Doom's orange,
    red tips; over the frames it rises and tears into separate tongues"""
    w, h = 14, 20
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    t = frame / max(1, nframes - 1)
    u = (xs - (w - 1) / 2) / (w / 2)
    v = ys / (h - 1)                      # 0 top, 1 root
    v2 = np.clip(v + 0.18 * t, 0, 1.2)
    half = np.clip(np.sin(math.pi * np.clip(v2, 0, 1) ** 1.3) * (0.95 - 0.25 * t), 0.02, 1)
    n = vnoise(w, h, 2.5, seed + frame * 13, 3)
    tongue = np.sin((u * 3.0 + v * 4.0 + frame * 1.7)) * 0.25
    body = np.clip(1 - np.abs(u + tongue * (1 - v)) / half, 0, 1)
    dens = body * (0.6 + 0.55 * n) * np.clip(v2 * 1.6, 0, 1) - t * 0.25 * vnoise(w, h, 2.0, seed + 99, 2)
    alive = dens > 0.15
    alive = despeckle(alive)
    lvl = np.clip(0.25 + 0.85 * dens * (0.45 + 0.75 * v), 0, 1) - 0.12 * t
    return to_img(lvl, alive, ramp)


# -------------------------------------------------------------------------------------------------------------------- main
def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    pal = load_playpal(sys.argv[1])
    R = {k: snap_ramp(pal, v) for k, v in WANT.items()}
    os.makedirs(OUT, exist_ok=True)
    made = {}

    def put(name, img):
        img.save(os.path.join(OUT, name + '.png'))
        made[name] = img

    for f in range(4):
        put('RSEWR%d' % (f + 1), wisp(24, 12, 5, f, 4, R['rust']))          # Mars dust wisp
        put('RSEWG%d' % (f + 1), wisp(24, 12, 8, f, 4, R['regolith']))      # Phobos / Deimos regolith wisp
        put('RSEWF%d' % (f + 1), wisp(40, 16, 3, f, 4, R['rust'], True))    # the far rust sheet: one particle, a band of dust
    for f in range(5):
        put('RSEUR%d' % (f + 1), plume(24, 21, f, 5, R['rust']))            # rust plume
        put('RSEUG%d' % (f + 1), plume(24, 23, f, 5, R['regolith']))        # regolith plume
        put('RSEFL%d' % (f + 1), flame(f, 5, R['fire']))                    # fire whirl tongue
    put('RSEAC1', ash(0, 0, R['ash'], R['fire'], False))                    # ash flakes (cold), two shapes
    put('RSEAC2', ash(1, 0, R['ash'], R['fire'], False))
    for f in range(3):
        put('RSEAB%d' % (f + 1), ash(0, f, R['ash'], R['fire'], True))      # a burning flake, its edge flickering
    for f in range(4):
        put('RSEKE%d' % (f + 1), ember(f, R['fire']))                       # rising ember
    for k, v in R.items():
        print('ramp %-8s %s' % (k, v))
    if '--sheet' in sys.argv:
        sheet(made, sys.argv[sys.argv.index('--sheet') + 1])


def sheet(made, path, sc=6):
    names = sorted(made)
    groups = {}
    for n in names:
        groups.setdefault(n[:5], []).append(n)
    rows = list(groups.values())
    W = max(sum(made[n].size[0] * sc + 10 for n in r) for r in rows) + 20
    H = sum(max(made[n].size[1] for n in r) * sc + 14 for r in rows) + 20
    out = Image.new('RGBA', (W, H), (18, 18, 26, 255))
    y = 10
    for r in rows:
        x = 10
        for n in r:
            im = made[n].resize((made[n].size[0] * sc, made[n].size[1] * sc), Image.NEAREST)
            out.alpha_composite(im, (x, y))
            x += im.size[0] + 10
        y += max(made[n].size[1] for n in r) * sc + 14
    out.save(path)


if __name__ == '__main__':
    main()
