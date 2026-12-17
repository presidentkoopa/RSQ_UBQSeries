#!/usr/bin/env python3
"""gen_weather_skies.py -- RSQ Environment's weather skies: Eradrop's "Animated SkyBox" pack (DoomWorld, 2017-04-28, shared
for the community: 4 skies, 64 frames of 1024 x 128 each, drawn in Doom's palette), recoloured into the series' places
(owner 2026-12-17 00:25: "recolor those and make our own in that style").

Each output sky is one of Eradrop's 64-frame animations with every colour moved by a rule and snapped back to PLAYPAL, so it
stays hard-pixel Doom art. A colour is moved by what it is: sky blue, cloud white and grey, terrain brown, grass green,
nebula red, the meteors' and lightning's whites are kept.

    python3 Environment/tools/gen_weather_skies.py <Animated_SkyBox folder> <PLAYPAL or IWAD>

  RSKMD  Mars, day          (SkyBox1, clouds)      a butterscotch sky, dust clouds, rust mountains
  RSKMS  Mars, dust storm   (SkyBox3, lightning)   rust and umber storm clouds, dry lightning, maroon hills
  RSKMR  Mars, refinery     (SkyBox4, chimneys)    UAC stacks smoking over rust hills under a salmon haze
  RSKMN  Moon meteor storm  (SkyBox2, asteroids)   the red nebula gone to black space, grey regolith ridges
  RSKHM  Hell meteor storm  (SkyBox2, asteroids)   pushed to Doom's hell reds, the ridges burnt black and ember
  RSKES  Earth storm        (SkyBox3, lightning)   as Eradrop drew it

Writes Environment/textures/rsenv/sky/<NAME>01..64.png (8-bit, PLAYPAL) and prints the ANIMDEFS block.
"""
import colorsys, os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_weather_art as GW   # noqa: E402

OUT = os.path.normpath(os.path.join(HERE, '..', 'textures', 'rsenv', 'sky'))
TICS = {'RSKED': 6, 'RSKEU': 6, 'RSKEV': 8, 'RSKEW': 6, 'RSKMU': 6, 'RSKMV': 8, 'RSKMQ': 4, 'RSKEO': 4, 'RSKMD': 6, 'RSKMS': 3, 'RSKMR': 4, 'RSKMN': 3, 'RSKHM': 3, 'RSKES': 3}


def hsv(c):
    return colorsys.rgb_to_hsv(c[0] / 255.0, c[1] / 255.0, c[2] / 255.0)


def lum(c):
    return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255.0


def lerp_ramp(ramp, t):
    """t 0..1 along a list of RGB stops"""
    t = min(max(t, 0.0), 1.0) * (len(ramp) - 1)
    i = min(int(t), len(ramp) - 2)
    f = t - i
    a, b = ramp[i], ramp[i + 1]
    return tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3))


# -------------------------------------------------------------------------------------------------------------- the rules
BUTTERSCOTCH = [(70, 40, 22), (128, 78, 44), (176, 118, 70), (214, 160, 108), (236, 196, 150), (250, 226, 196)]
DUST_CLOUD = [(120, 84, 60), (170, 124, 90), (210, 168, 128), (236, 204, 170), (252, 232, 208)]
RUST = [(30, 10, 6), (70, 26, 12), (118, 46, 18), (160, 72, 30), (196, 104, 52), (224, 144, 88)]
UMBER = [(20, 8, 4), (52, 22, 10), (96, 42, 18), (140, 70, 30), (184, 108, 54), (220, 150, 92)]
MAROON = [(14, 4, 4), (40, 12, 8), (72, 24, 12), (104, 40, 18), (136, 58, 26)]
SPACE = [(0, 0, 0), (8, 8, 20), (18, 18, 40), (34, 32, 64), (60, 56, 96), (100, 96, 140)]
REGOLITH = [(20, 20, 20), (46, 44, 42), (74, 70, 66), (104, 98, 92), (140, 134, 124), (180, 174, 162)]
HELLRED = [(10, 0, 0), (60, 0, 0), (120, 8, 0), (176, 24, 0), (224, 64, 8), (255, 140, 40)]
HAZE = [(150, 88, 44), (184, 116, 64), (210, 144, 88), (230, 172, 116), (244, 200, 150)]
EMBERROCK = [(4, 0, 0), (28, 6, 4), (64, 14, 6), (112, 30, 8), (168, 60, 12), (220, 110, 30)]


def mars_day(c):
    h, s, v = hsv(c)
    L = lum(c)
    if s < 0.18 and v > 0.55:                       # cloud whites -> sunlit dust
        return lerp_ramp(DUST_CLOUD, (L - 0.5) / 0.5)
    if 0.50 < h < 0.75 and s > 0.18:                # the blue sky -> butterscotch
        return lerp_ramp(BUTTERSCOTCH, 0.35 + L * 0.85)
    return lerp_ramp(RUST, L * 1.05)                # mountains -> rust, darker than the sky


def mars_storm(c):
    h, s, v = hsv(c)
    L = lum(c)
    if v > 0.86 and s < 0.25:                       # lightning: white with a violet edge
        return (255, 255, 255) if v > 0.95 else (220, 200, 255)
    if 0.17 < h < 0.48 and s > 0.15:                # green hills -> maroon
        return lerp_ramp(MAROON, L * 2.6)
    return lerp_ramp(UMBER, 0.12 + L * 2.1)         # storm clouds -> rust and umber, lit from inside


def mars_refinery(c):
    h, s, v = hsv(c)
    L = lum(c)
    if s < 0.12 and v < 0.30:                       # chimney smoke: keep its black, a warm cast
        return lerp_ramp([(6, 4, 4), (30, 24, 22), (60, 50, 46)], L / 0.30)
    if 0.0 <= h < 0.11 and s > 0.30:                # brick, stacks: keep, a little redder
        return (min(255, int(c[0] * 1.05)), int(c[1] * 0.9), int(c[2] * 0.85))
    if s < 0.12 and v > 0.6:                        # pale stacks and tanks: stay pale
        return c
    if 0.17 < h < 0.48:                             # green hills and green haze
        if L > 0.38:
            return lerp_ramp(HAZE, (L - 0.3) * 1.6)           # the hazy sky
        return lerp_ramp(RUST, L * 2.0)                       # the hills
    return lerp_ramp(RUST, L * 1.5)


def moon_meteor(c):
    h, s, v = hsv(c)
    L = lum(c)
    if v > 0.80 and s < 0.45:                       # meteors, stars: keep
        return c
    if (h < 0.06 or h > 0.92) and s > 0.12:         # the red nebula -> black space, a cold blue glow
        return lerp_ramp(SPACE, (v ** 2.2) * 0.9)
    if 0.06 <= h < 0.17:                            # gold ridges -> grey regolith
        return lerp_ramp(REGOLITH, L * 1.35)
    return lerp_ramp(REGOLITH, L * 1.1)


def hell_meteor(c):
    h, s, v = hsv(c)
    L = lum(c)
    if v > 0.80 and s < 0.45:
        return c
    if (h < 0.06 or h > 0.92) and s > 0.45:         # nebula -> Doom's hell reds
        return lerp_ramp(HELLRED, v * 1.05)
    if 0.06 <= h < 0.17:                            # ridges -> burnt black with ember tops
        return lerp_ramp(EMBERROCK, L * 1.5)
    return c


def keep(c):
    return c


# ---- TIMES OF DAY and KINDS OF DAY (owner 2026-12-17 00:28: "they don't all have to be doom and gloom ... nice days on
# mars ... scary bad days too ... and nighttime sometimes as well ... twilight, dusk"). These rules see the row too (a dusk
# sky is a gradient) and say whether a pixel is open sky (where the night's stars may show; clouds cover them).
def is_blue_sky(c):
    """Eradrop's sky is Doom's blue ramp (PLAYPAL 192-207); the clouds' shading uses its palest steps"""
    h, s, v = hsv(c)
    return 0.50 < h < 0.75 and s > 0.36


def is_cloud(c):
    h, s, v = hsv(c)
    return (s < 0.18 and v > 0.55) or (0.50 < h < 0.75 and s <= 0.36 and v > 0.6)


EARTH_DUSK_TOP = [(40, 20, 70), (90, 40, 110), (170, 70, 90), (240, 120, 60), (255, 190, 90)]
MARS_DUSK = [(20, 14, 22), (36, 30, 52), (60, 70, 120), (100, 130, 200), (160, 200, 240)]   # Mars' blue sunset


def earth_dusk(c, y):
    L = lum(c)
    t = y / 127.0
    if is_cloud(c):
        return lerp_ramp([(90, 50, 80), (190, 100, 90), (250, 160, 110), (255, 210, 160)], L * 0.9 + t * 0.2), False
    if is_blue_sky(c):
        return lerp_ramp(EARTH_DUSK_TOP, 0.05 + min(1.0, y / 80.0) * 0.95), True
    return lerp_ramp([(10, 6, 14), (34, 20, 30), (70, 40, 44), (120, 70, 60)], L * 1.1), False


def earth_night(c, y):
    L = lum(c)
    if is_cloud(c):
        return lerp_ramp([(8, 10, 20), (18, 22, 40), (34, 40, 64), (54, 60, 90)], (L - 0.5) * 1.6), False
    if is_blue_sky(c):
        return lerp_ramp([(2, 2, 10), (6, 8, 24), (12, 16, 40), (22, 28, 64)], 0.2 + (y / 127.0) * 0.8), True
    return lerp_ramp([(0, 0, 4), (8, 8, 18), (18, 20, 34), (34, 36, 56)], L * 1.2), False


def earth_snow(c, y):
    L = lum(c)
    if is_cloud(c):
        return lerp_ramp([(150, 156, 170), (196, 200, 212), (236, 238, 244)], (L - 0.5) * 2), False
    if is_blue_sky(c):
        return lerp_ramp([(110, 118, 136), (150, 158, 176), (190, 196, 210)], 0.3 + (y / 127.0) * 0.6), True
    # the mountains under snow: the lit faces white, the shadowed rock blue-grey
    return lerp_ramp([(30, 34, 46), (70, 78, 96), (130, 138, 156), (200, 206, 220), (246, 248, 252)], L * 1.6), False


def earth_overcast(c):
    h, s, v = hsv(c)
    L = lum(c)
    if v > 0.86 and s < 0.25:
        return c
    if 0.17 < h < 0.48 and s > 0.15:                # the hills: muted green
        return lerp_ramp([(14, 20, 12), (34, 46, 28), (60, 76, 48), (90, 104, 72)], L * 2.0)
    return lerp_ramp([(40, 42, 48), (80, 84, 92), (120, 124, 132), (160, 164, 170), (196, 198, 204)], 0.15 + L * 1.5)


def mars_dusk(c, y):
    L = lum(c)
    t = y / 127.0
    if is_cloud(c):
        return lerp_ramp([(40, 32, 44), (90, 80, 110), (150, 150, 190)], L * 0.8 + t * 0.3), False
    if is_blue_sky(c):   # brown above, the blue glow round the sun near the horizon (real Mars)
        return lerp_ramp(MARS_DUSK, 0.1 + min(1.0, y / 78.0) * 0.9), True
    return lerp_ramp([(8, 4, 4), (28, 12, 10), (56, 26, 20), (90, 44, 30)], L * 1.1), False


def mars_night(c, y):
    L = lum(c)
    if is_cloud(c):
        return lerp_ramp([(16, 10, 10), (34, 24, 22), (56, 42, 38)], (L - 0.5) * 1.6), False
    if is_blue_sky(c):
        return lerp_ramp([(2, 0, 4), (8, 4, 12), (16, 10, 22)], 0.2 + (y / 127.0) * 0.8), True
    return lerp_ramp([(0, 0, 0), (12, 6, 6), (26, 14, 12), (44, 24, 18)], L * 1.2), False


def mars_refinery_night(c, y):
    h, s, v = hsv(c)
    L = lum(c)
    if s < 0.12 and v < 0.30:                       # smoke
        return lerp_ramp([(4, 2, 2), (14, 10, 10)], L / 0.30), False
    if 0.0 <= h < 0.11 and s > 0.30:                # brick and stacks: lit by the works' own glow
        return lerp_ramp([(40, 10, 4), (120, 40, 10), (220, 110, 30)], L * 1.3), False
    if s < 0.12 and v > 0.6:                        # pale stacks: their lamps
        return lerp_ramp([(120, 90, 50), (255, 220, 140)], (L - 0.6) * 2.5), False
    if 0.17 < h < 0.48 and L > 0.38:                # the haze: a night sky
        return lerp_ramp([(4, 2, 8), (12, 8, 20), (26, 16, 34)], (L - 0.3) * 1.4), True
    return lerp_ramp([(0, 0, 0), (14, 6, 4), (30, 14, 8)], L * 1.6), False


ROWSKIES = [('RSKED', 'SkyBox1', None), ('RSKEU', 'SkyBox1', earth_dusk), ('RSKEV', 'SkyBox1', earth_night),
            ('RSKEW', 'SkyBox1', earth_snow), ('RSKMU', 'SkyBox1', mars_dusk), ('RSKMV', 'SkyBox1', mars_night),
            ('RSKMQ', 'SkyBox4', mars_refinery_night)]


SKIES = [('RSKEO', 'SkyBox3', earth_overcast), ('RSKMD', 'SkyBox1', mars_day), ('RSKMS', 'SkyBox3', mars_storm), ('RSKMR', 'SkyBox4', mars_refinery),
         ('RSKMN', 'SkyBox2', moon_meteor), ('RSKHM', 'SkyBox2', hell_meteor), ('RSKES', 'SkyBox3', keep)]


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    src, pal = sys.argv[1], GW.load_playpal(sys.argv[2])
    P = np.array(pal, np.float32)
    flat = sum(([r, g, b] for r, g, b in pal), [])

    def snap(c):
        # "redmean" colour distance: keeps oranges from snapping to Doom's pinks
        c = np.array(c, np.float32)
        rm = (P[:, 0] + c[0]) / 2
        d = (2 + rm / 256) * (P[:, 0] - c[0]) ** 2 + 4 * (P[:, 1] - c[1]) ** 2 + (2 + (255 - rm) / 256) * (P[:, 2] - c[2]) ** 2
        return int(d.argmin())

    os.makedirs(OUT, exist_ok=True)
    for name, folder, rule in SKIES:
        n = folder[-1]
        lut = {}
        for f in range(1, 65):
            im = Image.open(os.path.join(src, folder, '%sSK%d.png' % (n, f)))
            if im.mode == 'P':
                idx = np.asarray(im)
            else:   # SkyBox4 is truecolour: onto PLAYPAL first
                rgb = np.asarray(im.convert('RGB'))
                cols, inv = np.unique(rgb.reshape(-1, 3), axis=0, return_inverse=True)
                idx = np.array([snap(tuple(c)) for c in cols], np.uint8)[inv].reshape(rgb.shape[:2])
            out = np.zeros_like(idx, np.uint8)
            for i in np.unique(idx):
                if i not in lut:
                    lut[i] = snap(rule(pal[i]))
                out[idx == i] = lut[i]
            o = Image.fromarray(out, 'P')
            o.putpalette(flat)
            o.save(os.path.join(OUT, '%s%02d.png' % (name, f)))
        print('// %s: %s (%s)' % (name, folder, rule.__name__))
    # the row-aware skies: a LUT per palette index and 8-row band; stars where the night's open sky shows
    rng = np.random.default_rng(7)
    star = np.zeros((128, 1024), np.uint8)
    for k in range(420):
        y, x = int(rng.integers(0, 92)), int(rng.integers(0, 1024))
        star[y, x] = 1 + int(rng.integers(0, 3))      # 1 dim, 2 mid, 3 bright
    for name, folder, rule in ROWSKIES:
        n = folder[-1]
        lut = {}
        for f in range(1, 65):
            im = Image.open(os.path.join(src, folder, '%sSK%d.png' % (n, f)))
            if im.mode == 'P':
                idx = np.asarray(im)
            else:
                rgb = np.asarray(im.convert('RGB'))
                cols, inv = np.unique(rgb.reshape(-1, 3), axis=0, return_inverse=True)
                idx = np.array([snap(tuple(c)) for c in cols], np.uint8)[inv].reshape(rgb.shape[:2])
            if rule is None:
                out = idx.astype(np.uint8)
            else:
                out = np.zeros_like(idx, np.uint8)
                skym = np.zeros(idx.shape, bool)
                # 4-row bands, and a checker that moves odd pixels half a band on: the gradient dithers instead of banding
                par = ((np.arange(128)[:, None] + np.arange(1024)[None, :]) & 1).astype(bool)
                for b in range(32):
                    rows = slice(b * 4, b * 4 + 4)
                    blk = idx[rows]
                    pb = par[rows]
                    for i in np.unique(blk):
                        for odd in (False, True):
                            key = (int(i), b, odd)
                            if key not in lut:
                                rgbv, sky = rule(pal[i], b * 4 + (4 if odd else 1))
                                lut[key] = (snap(rgbv), sky)
                            m = (blk == i) & (pb == odd)
                            out[rows][m] = lut[key][0]
                            skym[rows][m] = lut[key][1]
                if name in ('RSKEV', 'RSKMV', 'RSKMQ'):
                    for lvl, colr in ((1, (70, 70, 90)), (2, (150, 150, 170)), (3, (235, 235, 255))):
                        out[(star == lvl) & skym] = snap(colr)
            o = Image.fromarray(out, 'P')
            o.putpalette(flat)
            o.save(os.path.join(OUT, '%s%02d.png' % (name, f)))
        print('// %s: %s (%s)' % (name, folder, rule.__name__ if rule else 'as drawn'))
    print()
    for name, folder, rule in SKIES + ROWSKIES:
        print('texture %s01\n\trange %s64 tics %d\n' % (name, name, TICS[name]))


if __name__ == '__main__':
    main()
