#!/usr/bin/env python3
"""outfits.py: the companion's outfits. Run from Companion/:  python3 tools/outfits.py

An outfit is his body's own skin, painted again PART BY PART. skinmap.py reads his body's fifteen pieces and says, for every
pixel of a skin, which part of him it is (helmet, chest, collar, upper arm, forearm, glove, thigh, shin, boot), which side,
where on that part, and which way it faces. So an outfit is not a tint: it is a colour for each part and each material
(plate, undersuit, visor), and markings laid on his body where they belong: a stripe over the helmet, a belt, cuffs, knee
plates, a chest badge, bones down the front of each limb. The plates' own shading is kept under every colour.

It reads the three skins his two bodies wear (models/rsqco/av/rsqav.png, the first marine; models/rsqco/dg/doomguy.png,
Doomguy; models/rsqco/dg/rsqav_dg.png, Doomguy's gauntlets), all of them RSQ Avatar's, and writes each outfit's copy of each
into models/rsqco/fit, the list the game reads (zscript/rsqco/gen_outfits.zs) and the menu's list (MENUDEF.txt). In the game
each of his pieces is handed its outfit's skin with A_ChangeModel (body.zs Dress); nothing about his shape changes.

WHERE THE IDEAS CAME FROM (owner 12:36: "look in Forge2 for outfit ideas from the various kits ... both doom flavored and off
the wall"; 12:53: "it looks like a blanket tint, not a true effort based recoloring"): Doom's own co-op colours, its 1993
marine, its powerups and monsters; and the mods Forge2 documents under docs/mods (aliens, wolf, castlevania, mario, starwars,
technicolor). Names and colours only: nothing of those mods is in here.
"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skinmap

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = {"m": "models/rsqco/av/rsqav.png", "d": "models/rsqco/dg/doomguy.png", "g": "models/rsqco/dg/rsqav_dg.png"}
SIZE = {"m": (1024, 1024), "d": (1024, 768), "g": (512, 512)}      # outfits are seen across a room: smaller than the originals
OUT = "models/rsqco/fit"


def hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1); mn = rgb.min(-1); d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rc = (mx == r) & m; gc = (mx == g) & m & ~rc; bc = m & ~rc & ~gc
    h[rc] = ((g - b)[rc] / d[rc]) % 6
    h[gc] = (b - r)[gc] / d[gc] + 2
    h[bc] = (r - g)[bc] / d[bc] + 4
    return h * 60.0, np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0), mx


def rgb(h, s, v):
    h = (h % 360.0) / 60.0; i = np.floor(h).astype(int) % 6; f = h - np.floor(h)
    p = v * (1 - s); q = v * (1 - s * f); t = v * (1 - s * (1 - f))
    out = np.zeros(h.shape + (3,))
    for k, (a, b, c) in enumerate(((v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q))):
        m = i == k
        out[m, 0], out[m, 1], out[m, 2] = a[m], b[m], c[m]
    return out


def ramp(img, stops, gamma=1.0):
    """the whole skin as light and dark of one material: stops are colours from darkest to lightest"""
    lum = (img * (0.30, 0.59, 0.11)).sum(-1)
    lum = np.clip(lum / max(np.percentile(lum, 99.5), 1e-6), 0, 1) ** gamma
    st = np.array(stops, dtype=float) / 255.0
    x = lum * (len(st) - 1); i = np.clip(np.floor(x).astype(int), 0, len(st) - 2); f = (x - i)[..., None]
    return st[i] * (1 - f) + st[i + 1] * f


def four_greens(img):
    lum = (img * (0.30, 0.59, 0.11)).sum(-1)
    q = np.clip((lum / max(np.percentile(lum, 99), 1e-6) * 4).astype(int), 0, 3)
    return (np.array([(15, 56, 15), (48, 98, 48), (139, 172, 15), (155, 188, 15)], dtype=float) / 255.0)[q]


def negative(img):
    return ramp(1.0 - img, [(20, 16, 8), (150, 120, 60), (255, 250, 235)], 0.8)


class Skin:
    """one skin and what is known of every pixel of it"""
    def __init__(self, key, img):
        self.key = key; self.img = img
        m = skinmap.build(key, (img.shape[1], img.shape[0]))
        self.part, self.side, self.pos, self.nrm, self.covered = m["part"], m["side"].astype(float), m["pos"], m["nrm"], m["covered"]
        self.h, self.s, self.v = hsv(img)
        r, g, b = img[..., 0], img[..., 1], img[..., 2]
        self.lum = (img * (0.30, 0.59, 0.11)).sum(-1)
        self.visor = (self.part == 3) & (b > r * 1.08) & (b > 0.06)                       # the glass of the helmet
        self.plate = (self.h > 55) & (self.h < 175) & (self.s > 0.16) & (self.v > 0.10) & ~self.visor      # the green armour
        self.trim = (((self.h < 42) | (self.h > 300)) & (self.s > 0.38) & (self.v > 0.22)) & ~self.plate & ~self.visor
        self.cloth = ~self.plate & ~self.visor
        ref = lambda mk: max(np.percentile(self.lum[mk], 92), 1e-6) if mk.any() else 1.0
        self.shade = np.zeros_like(self.lum)                                             # each material's own light and dark, 0 to about 1.2
        for mk in (self.plate, self.cloth, self.visor):
            self.shade = np.where(mk, np.clip(self.lum / ref(mk), 0, 1.3) ** 0.85, self.shade)
        self.out = img.copy()
        # where on him
        self.front = self.nrm[..., 0] > 0.25; self.back = self.nrm[..., 0] < -0.25; self.up = self.nrm[..., 2] > 0.45
        self.outer = self.nrm[..., 1] * self.side > 0.45                                 # the outside of an arm or a leg
        self.mid = np.abs(self.pos[..., 1] - 0.5)                                        # how far from the piece's middle line, 0 to 0.5

    def p(self, *names): return np.isin(self.part, [skinmap.PARTS.index(n) for n in names])
    def z(self, lo, hi): return (self.pos[..., 2] >= lo) & (self.pos[..., 2] < hi)
    def y(self, lo, hi): return (self.pos[..., 1] >= lo) & (self.pos[..., 1] < hi)
    def left(self): return (self.side > 0) | ((self.side == 0) & (self.pos[..., 1] > 0.5))
    def disc(self, cy, cz, ry, rz): return ((self.pos[..., 1] - cy) / ry) ** 2 + ((self.pos[..., 2] - cz) / rz) ** 2 < 1.0

    def dye(self, mask, colour, lo=0.30, hi=0.80, flat=0.0):
        """paint these pixels this colour, their own light and dark kept (flat: 0 all of it, 1 none: a glow)"""
        c = np.array(colour, dtype=float) / 255.0
        k = lo + hi * (self.shade * (1 - flat) + flat * 0.9)
        self.out = np.where(mask[..., None], np.clip(c * k[..., None], 0, 1), self.out)

    def base(self, plate, cloth=None, visor=None, trim=None):
        self.dye(self.plate, plate)
        if cloth is not None: self.dye(self.cloth, cloth, 0.22, 0.9)
        if trim is not None: self.dye(self.trim, trim, 0.4, 0.8)
        if visor is not None: self.dye(self.visor, visor, 0.45, 0.75, 0.5)

    def part_plate(self, names, colour, *a): self.dye(self.p(*names) & self.plate, colour, *a)
    def part_all(self, names, colour, *a): self.dye(self.p(*names) & ~self.visor, colour, *a)

    def seams(self, share=32):
        """the seams between his plates: the darkest part of the armour's own drawing (the darkest `share` in a hundred, so it
        is as much of him on either body)"""
        return self.plate & (self.shade < np.percentile(self.shade[self.plate], share))

    def noise(self, scale, seed):
        """soft blotches 0 to 1 that lie on his body, not on the sheet: the same across a seam"""
        rng = np.random.default_rng(seed); g = rng.random((12, 12, 12, 10))
        q = self.pos * scale; i = np.floor(q).astype(int) % 11; f = q - np.floor(q); f = f * f * (3 - 2 * f)
        pid = self.part.astype(int)
        acc = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    wgt = np.where(dx, f[..., 0], 1 - f[..., 0]) * np.where(dy, f[..., 1], 1 - f[..., 1]) * np.where(dz, f[..., 2], 1 - f[..., 2])
                    acc = acc + wgt * g[i[..., 0] + dx, i[..., 1] + dy, i[..., 2] + dz, pid]
        return acc


WHITE = (240, 240, 236); BLACK = (30, 30, 32); STEEL = (150, 158, 170); FLESH = (226, 164, 124); GOLD = (244, 196, 48)
LIMBS = ("uarm", "farm", "thigh", "shin"); ARMS = ("uarm", "farm"); LEGS = ("thigh", "shin")


def team(colour, accent, visor):
    def f(k):
        k.base(colour, (58, 58, 64), visor)
        k.dye(k.p("uarm") & k.plate & k.z(0.55, 1.01), accent)                # his shoulders
        k.dye(k.p("shin") & k.plate & k.z(0.72, 1.01), accent)                # his knees
        k.dye(k.p("head") & k.plate & (k.mid < 0.07) & (k.up | k.front), accent)   # a stripe over the helmet
        k.part_all(("hand", "foot"), (44, 44, 48))
    return f


def doom64(k):
    k.base((36, 92, 76), (26, 28, 30), (230, 40, 30))
    k.part_all(("hand", "foot"), (96, 100, 104))
    k.dye(k.p("torso") & k.z(0, 0.13), (20, 20, 22))


def ninety_three(k):                                   # Doom's own marine, as he is drawn in 1993: green armour, bare arms, grey trousers
    k.base((70, 150, 60), (60, 60, 60), (150, 160, 170))
    k.part_all(ARMS, FLESH, 0.38, 0.72)
    k.part_all(("hand",), (96, 64, 36))
    k.part_all(LEGS, (128, 124, 116), 0.3, 0.8)
    k.part_all(("foot",), (40, 36, 34))
    k.dye(k.p("torso") & k.z(0, 0.13), (56, 44, 30))


def nightmare(k):
    k.base((30, 28, 30), (16, 14, 16), (255, 40, 20))
    k.dye(k.seams(26), (255, 48, 16), 0.95, 0.0)
    k.dye(k.p("head") & k.plate & (k.mid < 0.06) & (k.up | k.front), (255, 48, 16), 0.9, 0.1)


def uac(k):
    k.base((232, 234, 238), (52, 56, 66), (255, 150, 40))
    blue = (36, 92, 190)
    k.dye(k.p("uarm") & k.plate & k.z(0.55, 1.01), blue)
    k.dye(k.p("shin") & k.plate, blue)
    k.dye(k.p("head") & k.plate & (k.mid < 0.08) & (k.up | k.front), blue)
    k.dye(k.p("torso") & k.plate & k.front & k.disc(0.32, 0.72, 0.09, 0.07), blue)      # a badge on his left breast
    k.part_all(("hand", "foot"), BLACK)
    k.dye(k.p("torso") & k.z(0, 0.12), BLACK)


def radsuit(k):
    lime = (190, 226, 40)
    k.dye(~k.visor, lime, 0.30, 0.78)
    k.dye(k.visor, (255, 140, 30), 0.5, 0.7, 0.5)
    k.part_all(("hand", "foot"), BLACK)
    k.dye(k.p("torso") & k.z(0, 0.12), BLACK)
    band = k.p("torso") & k.z(0.56, 0.72)
    k.dye(band & (((k.pos[..., 1] * 7 + k.pos[..., 2] * 9) % 1.0) < 0.5), BLACK)
    k.dye(band & (((k.pos[..., 1] * 7 + k.pos[..., 2] * 9) % 1.0) >= 0.5), (250, 210, 20))


def baron(k):                                          # a Baron of Hell: pink above, a goat's legs below
    k.dye(~k.visor, (226, 130, 120), 0.30, 0.80)
    k.dye(k.visor, (80, 255, 60), 0.6, 0.6, 0.6)
    k.part_all(LEGS, (118, 84, 48), 0.28, 0.8)
    k.dye(k.p("torso") & k.z(0, 0.2), (118, 84, 48), 0.28, 0.8)
    k.part_all(("foot",), (24, 20, 18))
    k.part_all(("hand",), (190, 96, 88))
    k.dye(k.p("head") & k.up & (k.mid > 0.24), (236, 226, 200))                # his horns


def caco(k):
    k.base((206, 44, 30), (120, 22, 18), (60, 255, 90))
    k.dye(k.p("torso") & k.front & k.z(0.12, 0.48), (40, 90, 220))           # the blue of its mouth
    k.dye(k.p("torso") & k.front & k.disc(0.5, 0.72, 0.17, 0.13), (70, 240, 90), 0.5, 0.6)       # its eye
    k.dye(k.p("torso") & k.front & k.disc(0.5, 0.72, 0.06, 0.09), (10, 20, 10))
    k.dye(k.p("uarm") & k.z(0.8, 1.01), WHITE)                                # horns
    k.dye(k.p("shin") & k.z(0.86, 1.01), WHITE)
    k.part_all(("hand", "foot"), (110, 20, 16))


def colonial(k):
    n = k.noise(5.0, 7)
    tones = np.array([(86, 96, 58), (126, 128, 80), (56, 62, 40), (150, 140, 92)], dtype=float)
    k.base((90, 98, 60), (70, 74, 52), (255, 150, 40))
    for t in range(4): k.dye(k.plate & k.p("torso", "head", "uarm", "shin") & (np.clip((n * 4).astype(int), 0, 3) == t), tones[t])
    k.part_all(("foot", "hand"), (36, 34, 30))


def arctic(k):
    n = k.noise(5.0, 11)
    tones = np.array([(240, 244, 248), (176, 188, 200), (112, 124, 138), (250, 250, 252)], dtype=float)
    k.base((236, 240, 244), (150, 158, 168), (60, 150, 255))
    for t in range(4): k.dye(k.plate & (np.clip((n * 4).astype(int), 0, 3) == t), tones[t])
    k.part_all(("hand", "foot"), (60, 64, 70))


def castle_guard(k):
    k.base((40, 76, 190), (30, 40, 90), (20, 20, 24))
    k.part_all(("head",), (34, 34, 38))
    k.dye(k.visor, (170, 30, 30), 0.5, 0.6, 0.5)
    k.part_all(("hand", "foot"), BLACK)
    k.dye(k.p("shin") & k.z(0, 0.55), BLACK)                                   # jackboots
    k.dye(k.p("torso") & k.z(0.05, 0.15), BLACK)                               # the belt
    k.dye(k.p("torso") & k.front & k.z(0.05, 0.15) & (k.mid < 0.07), (210, 210, 200))    # and its buckle
    k.dye(k.p("uarm") & (k.side > 0) & k.z(0.45, 0.62), (200, 30, 30))         # an armband


def night_hunter(k):
    k.base((122, 76, 40), (30, 36, 78), (255, 210, 80))
    k.part_all(LEGS, (36, 44, 96), 0.3, 0.8)
    k.dye(k.p("farm") & k.z(0, 0.22), GOLD); k.dye(k.p("shin") & k.z(0.8, 1.01), GOLD)
    k.dye(k.p("uarm") & k.plate & k.z(0.7, 1.01), GOLD)
    k.dye(k.p("torso") & k.z(0.05, 0.14), GOLD)
    k.dye(k.p("head") & k.z(0.56, 0.68), (200, 30, 30))                        # a headband
    k.part_all(("foot",), (70, 44, 26)); k.part_all(("hand",), (90, 56, 30))


def trooper(k):
    k.base((240, 240, 236), (22, 22, 24), (16, 16, 18))
    k.dye(k.p("head") & k.front & k.z(0.3, 0.46), (40, 40, 44))                # the frown
    k.dye(k.p("uarm") & (k.side < 0) & k.plate & k.z(0.5, 1.01), (236, 120, 30))    # an officer's orange shoulder
    k.dye(k.p("torso") & k.z(0.05, 0.13), (200, 200, 196))
    k.part_all(("hand",), BLACK)


def plumber(k):
    red = (224, 36, 28); blue = (40, 70, 200)
    k.dye(~k.visor, red); k.dye(k.visor, (250, 250, 250), 0.6, 0.5, 0.4)
    k.part_all(LEGS, blue); k.dye(k.p("torso") & k.z(0, 0.62) & ~k.visor, blue)
    k.dye(k.p("torso") & k.z(0.62, 0.92) & k.front & ((k.mid > 0.2) & (k.mid < 0.3)), blue)     # the straps
    for cy in (0.27, 0.73): k.dye(k.p("torso") & k.front & k.disc(cy, 0.6, 0.045, 0.035), GOLD, 0.6, 0.5)   # two buttons
    k.part_all(("hand",), WHITE); k.part_all(("foot",), (110, 62, 26))
    k.dye(k.p("head") & k.front & k.z(0.2, 0.38), (60, 40, 28))               # the moustache


def hazard(k):
    stripe = ((k.pos[..., 2] * 5.0 + k.pos[..., 1] * 3.0 * np.where(k.side < 0, -1.0, 1.0)) % 1.0) < 0.5
    k.base((250, 204, 20), (40, 40, 42), (255, 60, 30))
    k.dye(k.plate & stripe, (28, 26, 24))


def santa(k):
    red = (214, 28, 32)
    k.dye(~k.visor, red); k.dye(k.visor, (255, 220, 120), 0.6, 0.5, 0.5)
    fur = (k.p("farm") & k.z(0, 0.2)) | (k.p("shin") & k.z(0.36, 0.52)) | (k.p("torso") & k.z(0.13, 0.22)) | (k.p("head") & k.z(0.34, 0.48) & ~k.front) | k.p("collar")
    k.dye(fur, (250, 250, 250), 0.55, 0.5)
    k.dye(k.p("head") & k.up & (k.mid < 0.1), (250, 250, 250), 0.55, 0.5)      # the bobble
    k.dye(k.p("torso") & k.z(0.03, 0.13), BLACK)
    k.dye(k.p("torso") & k.front & k.z(0.03, 0.13) & (k.mid < 0.08), GOLD, 0.6, 0.5)
    k.part_all(("foot",), BLACK); k.dye(k.p("shin") & k.z(0, 0.36), BLACK); k.part_all(("hand",), (36, 90, 40))


def hivis(k):
    k.base((30, 40, 80), (24, 28, 50), (255, 230, 120))
    k.part_all(("torso", "collar"), (255, 110, 16))
    tape = (220, 240, 120)
    k.dye(k.p("torso") & (k.z(0.3, 0.38) | k.z(0.5, 0.58)), tape, 0.7, 0.4)
    k.dye(k.p("torso") & k.z(0.58, 1.0) & (k.mid > 0.2) & (k.mid < 0.29), tape, 0.7, 0.4)
    k.dye(k.p("farm") & k.z(0.2, 0.32), tape, 0.7, 0.4); k.dye(k.p("shin") & k.z(0.25, 0.37), tape, 0.7, 0.4)
    k.part_all(("head",), (250, 214, 30)); k.dye(k.visor, (255, 230, 120), 0.5, 0.6, 0.5)
    k.part_all(("foot",), (150, 104, 56)); k.part_all(("hand",), (200, 170, 110))


def cow(k):
    n = k.noise(3.2, 3)
    k.dye(~k.visor, (244, 240, 232), 0.4, 0.7)
    k.dye(~k.visor & (n > 0.56), (26, 24, 24), 0.4, 0.7)
    k.dye(k.p("torso") & k.front & k.z(0.1, 0.36) & (k.mid < 0.3), (244, 150, 170), 0.5, 0.6)     # the udder
    k.dye(k.p("head") & k.front & k.z(0.12, 0.36), (244, 150, 170), 0.5, 0.6)                    # a pink nose
    k.part_all(("foot",), (30, 26, 24)); k.part_all(("hand",), (30, 26, 24))
    k.dye(k.visor, (20, 20, 20))


def colour_bars(k):                                    # every part of him its own colour
    for names, c in ((("head",), (230, 40, 40)), (("collar",), (250, 250, 250)), (("torso",), (250, 150, 20)), (("uarm",), (250, 226, 40)), (("farm",), (60, 200, 70)),
                     (("hand",), (40, 200, 220)), (("thigh",), (50, 90, 230)), (("shin",), (150, 70, 220)), (("foot",), (240, 70, 190))):
        k.part_all(names, c)
    k.dye(k.visor, (250, 250, 250), 0.6, 0.5, 0.5)


def neon(k):                                           # dark plates, their seams lit: pink above the belt, cyan below
    k.base((22, 20, 44), (10, 10, 24), (255, 60, 220))
    k.dye(k.seams(34) & k.p("torso", "collar", "head", "uarm", "farm", "hand"), (255, 60, 220), 0.95, 0.0)
    k.dye(k.seams(34) & k.p("thigh", "shin", "foot"), (40, 240, 255), 0.95, 0.0)
    k.dye(k.p("torso") & k.z(0.05, 0.12), (255, 230, 60), 0.9, 0.0)


def bones(k):
    k.dye(~k.visor, (16, 16, 18), 0.5, 0.6); k.dye(k.visor, (10, 10, 10))
    bone = (236, 232, 214)
    k.dye(k.p("head") & (k.front | k.up) & ~k.visor, bone, 0.5, 0.6)
    k.dye(k.p(*LIMBS) & k.front & (k.mid < 0.17), bone, 0.5, 0.6)
    k.dye(k.p(*LIMBS) & k.front & (k.z(0, 0.1) | k.z(0.9, 1.01)) & (k.mid < 0.3), bone, 0.5, 0.6)         # the knuckle at each end
    ribs = k.p("torso") & k.front & k.z(0.46, 0.9) & (k.mid < 0.36) & (((k.pos[..., 2] * 11.0) % 1.0) < 0.55)
    k.dye(ribs, bone, 0.5, 0.6)
    k.dye(k.p("torso") & k.front & k.z(0.1, 0.9) & (k.mid < 0.045), bone, 0.5, 0.6)                        # the spine, seen from the front
    k.dye(k.p("torso") & k.back & k.z(0.1, 0.95) & (k.mid < 0.05), bone, 0.5, 0.6)
    k.dye(k.p("torso") & k.front & k.z(0.08, 0.26) & (k.mid > 0.08) & (k.mid < 0.34), bone, 0.5, 0.6)      # the hips
    k.part_all(("hand",), bone, 0.5, 0.6)
    k.dye(k.p("foot") & k.up, bone, 0.5, 0.6)


def harlequin(k):                                      # two colours, split down his middle and swapped at the belt
    a = (150, 40, 190); b = (60, 200, 80)
    lf = k.left(); top = k.p("torso", "collar", "head", "uarm", "farm", "hand")
    hi = (k.p("torso") & k.z(0.2, 1.01)) | (top & ~k.p("torso"))
    k.dye(~k.visor & (lf == hi), a); k.dye(~k.visor & (lf != hi), b)
    k.dye(k.p("torso") & k.z(0.12, 0.2), GOLD); k.dye(k.visor, (255, 240, 120), 0.6, 0.5, 0.5)
    dia = k.p("torso") & k.front & k.z(0.3, 0.9) & ((np.abs((k.pos[..., 1] * 6) % 1.0 - 0.5) + np.abs((k.pos[..., 2] * 5) % 1.0 - 0.5)) < 0.2)
    k.dye(dia, GOLD, 0.6, 0.5)


def testcard(k):                                       # TEST ONLY: is the map right? front red, back blue, his left side green, the top of every part white
    k.dye(~k.visor, (120, 120, 120)); k.dye(k.front, (230, 40, 40)); k.dye(k.back, (40, 60, 230))
    k.dye(k.left() & ~k.front & ~k.back, (40, 220, 60)); k.dye(k.z(0.85, 1.01), WHITE); k.dye(k.outer & k.z(0.3, 0.6), (250, 230, 40))
    k.dye(k.visor, (255, 0, 255))


def whole(fn):
    """a painting of the whole picture at once (a material, not a design)"""
    def f(k): k.out = fn(k.img)
    return f


R = {   # every outfit's painting
    "indigo": team((84, 92, 200), (206, 210, 220), (255, 200, 60)),
    "brown": team((140, 92, 48), (214, 186, 130), (90, 230, 110)),
    "red": team((206, 36, 30), (36, 36, 40), (255, 220, 60)),
    "d64": doom64, "y1993": ninety_three, "night": nightmare, "god": whole(negative), "uac": uac, "rad": radsuit, "baron": baron, "caco": caco,
    "colony": colonial, "arctic": arctic, "guard": castle_guard, "hunter": night_hunter, "trooper": trooper, "plumber": plumber,
    "hazard": hazard, "gold": whole(lambda i: ramp(i, [(40, 22, 4), (150, 96, 16), (236, 186, 52), (255, 244, 170)], 0.75)),
    "toy": whole(lambda i: ramp(i, [(14, 54, 22), (30, 110, 44), (64, 170, 78), (150, 226, 150)], 0.6)),
    "santa": santa, "hivis": hivis, "gameboy": whole(four_greens), "cow": cow,
    "holo": whole(lambda i: ramp(i, [(0, 20, 30), (0, 150, 190), (120, 245, 255)], 0.7)),
    "bars": colour_bars, "neon": neon, "bones": bones, "jester": harlequin, "test": testcard,
}

# name in the menu, its painting, how he is drawn (0 solid, 1 a hologram: light added to the room, no solid colour)
OUTFITS = [
    ("His Own", "", 0),
    ("Indigo (Doom's player 2)", "indigo", 0),
    ("Brown (Doom's player 3)", "brown", 0),
    ("Red (Doom's player 4)", "red", 0),
    ("1993", "y1993", 0),
    ("Doom 64", "d64", 0),
    ("Nightmare", "night", 0),
    ("Invulnerable", "god", 0),
    ("UAC Security", "uac", 0),
    ("Radiation Suit", "rad", 0),
    ("Baron", "baron", 0),
    ("Cacodemon", "caco", 0),
    ("Colonial", "colony", 0),
    ("Arctic", "arctic", 0),
    ("Castle Guard", "guard", 0),
    ("Night Hunter", "hunter", 0),
    ("Trooper", "trooper", 0),
    ("Plumber", "plumber", 0),
    ("Hazard Tape", "hazard", 0),
    ("Hi-Vis", "hivis", 0),
    ("Santa", "santa", 0),
    ("Bones", "bones", 0),
    ("Harlequin", "jester", 0),
    ("Colour Bars", "bars", 0),
    ("Neon", "neon", 0),
    ("Cow", "cow", 0),
    ("Solid Gold", "gold", 0),
    ("Plastic Army Man", "toy", 0),
    ("Handheld", "gameboy", 0),
    ("Hologram", "holo", 1),
]


def main():
    os.chdir(ROOT)
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT): os.remove(os.path.join(OUT, f))
    fits = list(OUTFITS) + ([("TEST CARD", "test", 0)] if "--test" in sys.argv else [])
    total = 0
    for key, path in SRC.items():
        src = np.asarray(Image.open(path).convert("RGB").resize(SIZE[key], Image.LANCZOS), dtype=float) / 255.0
        base = Skin(key, src)
        for name, stem, drawn in fits:
            if stem == "": continue
            k = base; k.out = src.copy()
            R[stem](k)
            out = np.where((src.max(-1) < 0.02)[..., None] & ~k.covered[..., None], src, np.clip(k.out, 0, 1))      # the empty black of the sheet stays black
            p = os.path.join(OUT, "%s_%s.jpg" % (stem, key))
            Image.fromarray((out * 255 + 0.5).astype(np.uint8)).save(p, quality=86)
            total += os.path.getsize(p)
    z = ["// RSQ Companion: his outfits. MADE BY tools/outfits.py: do not edit by hand.",
         "class RSQCO_Fit",
         "{",
         "	const COUNT = %d;" % len(fits),
         "	// an outfit's painting: a file in models/rsqco/fit is <this>_m.jpg for the first marine, _d.jpg for Doomguy, _g.jpg for",
         "	// Doomguy's gauntlets. Empty: his own skin.",
         "	static clearscope String Stem(int i)",
         "	{",
         "		static const String t[] = { %s };" % ", ".join('"%s"' % o[1] for o in fits),
         "		return t[clamp(i, 0, COUNT - 1)];",
         "	}",
         "	// 0 solid, 1 a hologram",
         "	static clearscope int Drawn(int i)",
         "	{",
         "		static const int t[] = { %s };" % ", ".join(str(o[2]) for o in fits),
         "		return t[clamp(i, 0, COUNT - 1)];",
         "	}",
         "}", ""]
    open("zscript/rsqco/gen_outfits.zs", "w").write("\n".join(z))
    menu = ["OptionValue \"RSQCO_Outfit\"", "{"] + ["	%d, \"%s\"" % (i, o[0]) for i, o in enumerate(fits)] + ["}"]
    md = open("MENUDEF.txt").read()                                       # the menu's list of them, replaced in place
    i = md.index('OptionValue "RSQCO_Outfit"'); j = md.index("}", i) + 1
    open("MENUDEF.txt", "w").write(md[:i] + "\n".join(menu) + md[j:])
    print("%d outfits, %d files, %.1f MB" % (len(fits), (len(fits) - 1) * 3, total / 1e6))


if __name__ == "__main__":
    main()
