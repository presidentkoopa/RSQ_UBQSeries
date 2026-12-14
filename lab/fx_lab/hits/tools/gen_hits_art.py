#!/usr/bin/env python3
"""gen_hits_art.py -- every sprite of RSQ FX Lab: Hits, drawn by the series' own generators (lab/fx_lab/STYLE.md).

    python3 lab/fx_lab/hits/tools/gen_hits_art.py            writes lab/fx_lab/hits/sprites/rsqfxh/, graphics/,
                                                             zscript/rsqfxh/art.zs (GENERATED: edit this, not that)
    ... --sheet                                              also the contact sheet
                                                             /mnt/user-data/outputs/firemock/fxlab_hits_art.png

WHERE EACH PIECE COMES FROM (nothing stock; nothing is drawn by hand):
  PSX Doom fire      Score's generator (tools/revivefire/gen_revivefire.py: tongue(), ring()) run with our own seeds,
                     painted in three ramps: the PSX fire's own (HXO*), its blue soul fire (HXB*), an acid green (HXG*)
  rocks / ice shards Ground Pound's low-poly rock renderer (Melee/tools/groundpound/gen_rocks.py) with our seeds: gray
                     stone (HXR*) and the same rocks stretched into shards in ice tones (HXI*)
  cracks             Ground Pound's crack drawer (gen_cracks.py): floor cracks (HXC*) and wall decals (graphics/HXWC*,
                     the cooled crack; HXWG*, its hot glow)
  pixel wave         Melee's rainbow pixel wave RQSW, copied as HXSW (Melee/sprites/rsqml)
  loot beam          the life crate beam's core skin (tools/lifebeam/gen_lifebeam.py core_skin), pixelized gray (HXBM),
                     tinted in the game
  CombatFX           RS Combat FX (Monsters/sprites/combatfx), each frame through lab/fx_lab/pixelize.py (downsample to
                     Doom scale, one ramp, hard alpha): lightning RSL0/RSL2, ice ICEY, smoke RSK1/RSK6/RSK8, acid RSA0,
                     plasma RSP9, radial sparks RSS3, blood ring RSF9, burst RSEC, dust explosion RSE1, sparkle RSU5;
                     the explosions' own fireball RSE1, fire column RSE0 and sparks RSS3 in the fire ramp (HXX1/2/4)
  our own pixels     bolts (HXL3), implosion (HXP1), heal motes (HXM1), gold stars (HXY2), dust ring (HXE3),
                     abyss vortex (HXV1), explosion flash (HXX3): small procedural drawings on the pixel grid, one ramp each
"""
import os, sys, math, random, shutil
sys.dont_write_bytecode = True               # no __pycache__ left in the generators we borrow from
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
HITS = os.path.dirname(HERE)
FXLAB = os.path.dirname(HITS)
REPO = os.path.dirname(os.path.dirname(FXLAB))
for p in (FXLAB, os.path.join(REPO, 'tools', 'revivefire'), os.path.join(REPO, 'Melee', 'tools', 'groundpound'),
          os.path.join(REPO, 'tools', 'lifebeam')):
    sys.path.insert(0, p)
import pixelize as PX                      # noqa: E402
import gen_revivefire as RF                # noqa: E402
import gen_rocks as GR                     # noqa: E402
import gen_cracks as GC                    # noqa: E402
import gen_lifebeam as LB                  # noqa: E402

CFX = os.path.join(REPO, 'Monsters', 'sprites', 'combatfx')
SPR = os.path.join(HITS, 'sprites', 'rsqfxh')
GFX = os.path.join(HITS, 'graphics')
ARTZS = os.path.join(HITS, 'zscript', 'rsqfxh', 'art.zs')
SHEET = '/mnt/user-data/outputs/firemock/fxlab_hits_art.png'
LET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'

ART = {}           # sprite -> list of PIL frames (the order they ship in)
NOTE = {}          # sprite -> one line for art.zs
DECALS = {}        # graphic lump -> PIL image

# the tier ladder 2..13 (RSQ Monsters; the Looks Test's TIERRGB): hit spark sprite HXH + letter (tier 2 = A)
TIERRGB = [0x50FF50, 0x5A8CFF, 0xC060FF, 0x50F0FF, 0xD09050, 0xFFDC40, 0xFF7A28, 0xC8C8D2, 0xFF3C32, 0x7A50FF,
           0x6A3C8C, 0xFFF0C8]


def put(name, frames, anchor='center', note=''):
    assert len(name) == 4 and len(frames) <= 26, name
    ART[name] = (frames, anchor)
    NOTE[name] = note


def cfx(sub, spr, idx=None):
    fs = sorted(f for f in os.listdir(os.path.join(CFX, sub)) if f.upper().startswith(spr))
    ims = [PX.load(os.path.join(CFX, sub, f))[0] for f in fs]
    return ims if idx is None else [ims[i] for i in idx if i < len(ims)]


def tier_ramp(rgb):
    c = np.array([(rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255], float)
    w = np.array([255, 255, 255], float)
    steps = [c * 0.22, c * 0.45, c * 0.75, c, c * 0.5 + w * 0.5, w]
    return [tuple(int(min(255, v)) for v in s) for s in steps]


# ------------------------------------------------------------------ PSX fire
GREEN = np.array([(min(255, int(g * 0.55 + b)), int(r), min(255, int(b * 0.6 + (18 if i > 3 else 0))))
                  for i, (r, g, b) in enumerate(RF.P)], np.uint8)


def fire_rgba(heat, pal):
    h = np.clip(heat, 0, 36)
    out = np.zeros(h.shape + (4,), np.uint8)
    out[..., :3] = pal[h]
    out[..., 3] = np.where(h >= 2, 255, 0)        # hard alpha (STYLE 1): the 1-heat fringe goes
    return Image.fromarray(out, 'RGBA')


def fire():
    shapes = [(1, 'short', 32, 40, [(16, 5.0)], 1.2, 0.6), (2, 'medium', 32, 64, [(16, 4.5)], 1.4, 0.6),
              (3, 'tall', 32, 96, [(16, 5.5)], 1.2, 0.35)]
    for num, what, W, H, srcs, sidek, wave in shapes:
        heat = RF.tongue(W, H, srcs, 36.0 / (0.95 * H), sidek, wave, seed=700 + num)
        for k, pal, col in (('O', RF.P, 'PSX fire'), ('B', RF.BLUE, 'blue soul fire'), ('G', GREEN, 'acid fire')):
            put('HX%s%d' % (k, num), [fire_rgba(h, pal) for h in heat], 'bottom', '%s, %s tongue (16 frames, loops)' % (col, what))
    rings = RF.ring(n=8, size=96, r0=30, depth=10, seed=71)
    for k, pal, col in (('O', RF.P, 'PSX fire'), ('B', RF.BLUE, 'blue soul fire'), ('G', GREEN, 'acid fire')):
        put('HX%s4' % k, [fire_rgba(h, pal) for h in rings], 'center', '%s ember ring, flat (8 frames, loops)' % col)


# ------------------------------------------------------------------ rocks and ice shards
ICE_TONES = [(30, 92, 150), (64, 168, 220), (120, 220, 250), (190, 246, 255), (246, 255, 255)]


def rock_frames(size, seed, tones, outline, stretch=None):
    GR.TONES, GR.OUTLINE = tones, outline
    v, tris, rng = GR.rock_mesh(seed)
    if stretch is not None:
        v = v * np.array(stretch)
        v /= np.abs(v).max()
    axis = rng.normal(size=3)
    v = v @ GR.rot(rng.normal(size=3), rng.uniform(0, math.pi)).T
    out = []
    for k in range(16):
        hi = GR.raster(v @ GR.rot(axis, 2 * math.pi * k / 16).T, tris, size * GR.SS)
        out.append(GR.to_image(GR.pixelate(hi, size)))
    return out


def rocks():
    stone, outline = list(GR.TONES), GR.OUTLINE
    for i, (size, seed) in enumerate([(16, 1101), (13, 1202), (10, 1303), (8, 1404)]):
        put('HXR%d' % (i + 1), rock_frames(size, seed, stone, outline), 'center', 'stone chunk %d px, tumbling (16)' % (size + 2))
    for i, (size, seed) in enumerate([(18, 2101), (15, 2202), (12, 2303), (9, 2404)]):
        put('HXI%d' % (i + 1), rock_frames(size, seed, ICE_TONES, (16, 40, 72), stretch=(1.0, 0.34, 0.3)), 'center',
            'ice shard %d px, tumbling (16)' % (size + 2))
    GR.TONES, GR.OUTLINE = stone, outline


# ------------------------------------------------------------------ cracks
def crop(im, pad=1):
    bb = im.getbbox()
    if not bb:
        return im
    return im.crop((max(0, bb[0] - pad), max(0, bb[1] - pad), min(im.width, bb[2] + pad), min(im.height, bb[3] + pad)))


def cracks():
    for i, (seed, trunks) in enumerate([(7301, 5), (7402, 4), (7503, 6)]):
        cr = GC.Crack(seed).build(trunks=trunks)
        put('HXC%d' % (i + 1), GC.frames(cr), 'center', 'floor crack, races out white-hot then cools (13), flat')
    for i, (seed, trunks) in enumerate([(8301, 4), (8402, 5), (8503, 3)]):
        cr = GC.Crack(seed).build(trunks=trunks)
        maxd = float(np.nanmax(np.where(np.isfinite(cr.dist), cr.dist, 0)))
        cold = GC.render(cr, maxd + 1, 1.0)
        hot = np.asarray(GC.render(cr, maxd + 1, 0.1)).copy()
        line = np.isfinite(cr.dist)
        hot[~line] = 0                                  # the glow is the crack alone, no lip (it is added on top)
        bb = cold.getbbox()
        DECALS['HXWC%d' % (i + 1)] = cold.crop(bb)
        DECALS['HXWG%d' % (i + 1)] = Image.fromarray(hot, 'RGBA').crop(bb)


# ------------------------------------------------------------------ copies and CombatFX through the pixelize step
def copies():
    src = os.path.join(REPO, 'Melee', 'sprites', 'rsqml')
    put('HXSW', [PX.load(os.path.join(src, 'RQSW%s0.png' % LET[k]))[0] for k in range(18)], 'center',
        "Melee's rainbow pixel wave RQSW, copied (18), flat, AddShaded")
    beam = []
    for p in range(0, 16, 2):
        im = LB.core_skin(p)
        beam.append(PX.pixelize(im, 0.75, PX.RAMPS['white'], cut=0.1, additive=True))
    put('HXBM', beam, 'bottom', "the life crate beam's core skin, pixelized gray (8 phases), tinted in the game")


def combatfx():
    R = PX.RAMPS
    put('HXL1', [PX.pixelize(im, 1 / 3, R['lightning'], cut=0.12, additive=True) for im in cfx('lightning', 'RSL0', range(9))],
        'center', 'lightning burst (CombatFX RSL0, pixelized)')
    put('HXL2', [PX.pixelize(im, 0.75, R['lightning'], cut=0.12, additive=True) for im in cfx('lightning', 'RSL2', range(4, 13))],
        'bottom', 'ground arc (CombatFX RSL2, pixelized)')
    put('HXF1', [PX.pixelize(im, 0.5, R['ice'], cut=0.4, lift=0.15) for im in cfx('smoke', 'RSK8', range(0, 16, 2))],
        'center', 'frost puff (CombatFX RSK8 in the ice ramp)')
    put('HXF2', [PX.pixelize(im, 1.0, R['ice'], cut=0.1, additive=True, lift=0.2) for im in cfx('ice', 'ICEY')],
        'center', 'frost star (CombatFX ICEY)')
    put('HXA1', [PX.pixelize(im, 0.75, R['acid'], cut=0.35, lift=0.1) for im in cfx('acid', 'RSA0')],
        'center', 'acid splash (CombatFX RSA0 in the acid ramp)')
    put('HXP2', [PX.pixelize(im, 0.75, R['plasma'], cut=0.1, additive=True) for im in cfx('plasma', 'RSP9')],
        'center', 'plasma pop (CombatFX RSP9)')
    put('HXP3', [PX.pixelize(im, 1 / 3, R['plasma'], cut=0.1, additive=True, lift=0.2) for im in cfx('sparks', 'RSS3')],
        'center', 'plasma radial sparks (CombatFX RSS3)')
    put('HXD1', [PX.pixelize(im, 1.0, R['blood'], cut=0.35, lift=0.25) for im in cfx('flares', 'RSF9')],
        'center', 'blood-red ring (CombatFX RSF9)')
    put('HXD2', [PX.pixelize(im, 0.5, R['blood'], cut=0.1, additive=True, lift=0.1) for im in cfx('explosions', 'RSEC')],
        'center', 'blood-red burst (CombatFX RSEC)')
    put('HXE1', [PX.pixelize(im, 1.0, R['dust'], cut=0.45) for im in cfx('explosions', 'RSE1', range(0, 25, 2))],
        'center', 'dust explosion (CombatFX RSE1 in the dust ramp, normal)')
    put('HXE2', [PX.pixelize(im, 0.5, R['dust'], cut=0.45) for im in cfx('smoke', 'RSK6', range(0, 18, 2))],
        'center', 'dust puff (CombatFX RSK6 in the dust ramp, normal)')
    put('HXK1', [PX.pixelize(im, 0.75, R['smoke'], cut=0.4, lift=0.1) for im in cfx('smoke', 'RSK1', range(0, 18, 2))],
        'center', 'black smoke (CombatFX RSK1 in the smoke ramp, normal)')
    put('HXY1', [PX.pixelize(im, 1.0, R['gold'], cut=0.08, additive=True, lift=0.3) for im in cfx('puffs', 'RSU5')],
        'center', 'gold sparkle scatter (CombatFX RSU5)')
    src = cfx('sparks', 'RSS3', range(5))
    for t, rgb in enumerate(TIERRGB):
        put('HXH' + LET[t], [PX.pixelize(im, 0.22, tier_ramp(rgb), cut=0.08, additive=True, lift=0.3) for im in src],
            'center', 'hit spark, tier %d color (CombatFX RSS3)' % (t + 2))


# ------------------------------------------------------------------ our own small pixel drawings
def bolt():
    out = []
    for k in range(6):
        rng = random.Random(400 + k)
        W, H = 24, 96
        idx = np.full((H, W), -1, int)
        x = W // 2
        pts = []
        for y in range(H):
            if y % 6 == 0:
                x = max(3, min(W - 4, x + rng.choice((-3, -2, -1, 1, 2, 3))))
            pts.append((x, y))
        def line(p, core):
            for (x0, y0), (x1, y1) in zip(p, p[1:]):
                for (xx, yy) in GC.bres(x0, y0, x1, y1):
                    for dx in (-1, 1):
                        if 0 <= xx + dx < W and idx[yy, xx + dx] < 2:
                            idx[yy, xx + dx] = 2
                    idx[yy, xx] = core
        line(pts, 5)
        for b in range(2):                              # two forks off the trunk
            y0 = rng.randint(20, 70)
            x0 = pts[y0][0]
            br = [(x0, y0)]
            d = rng.choice((-1, 1))
            for s in range(rng.randint(3, 5)):
                x0 = max(1, min(W - 2, x0 + d * rng.randint(1, 3)))
                y0 = min(H - 1, y0 + rng.randint(3, 6))
                br.append((x0, y0))
            line(br, 4)
        if k >= 4:                                       # the last two frames: the bolt breaks up
            idx[np.random.RandomState(k).rand(H, W) < 0.35 * (k - 3)] = -1
        out.append(PX.ramp_image(idx, PX.RAMPS['lightning']))
    put('HXL3', out, 'bottom', 'lightning bolt to the floor, our own (6)')


def implode():
    out = []
    N = 48
    c = N / 2
    for k in range(8):
        idx = np.full((N, N), -1, int)
        r = 22 - k * 2.6
        for a in range(0, 360, 4):
            rr = r + (1.5 if (a // 4) % 3 == 0 else 0) * (1 - k / 8)
            x, y = int(c + math.cos(math.radians(a + k * 9)) * rr), int(c + math.sin(math.radians(a + k * 9)) * rr)
            if 0 <= x < N and 0 <= y < N:
                idx[y, x] = min(5, 1 + k // 2)
                if (a // 4) % 5 == 0:
                    for dx, dy in ((1, 0), (0, 1)):
                        if x + dx < N and y + dy < N:
                            idx[y + dy, x + dx] = max(idx[y + dy, x + dx], 1 + k // 3)
        core = 1 + k // 2
        yy, xx = np.mgrid[0:N, 0:N]
        d = np.hypot(xx + 0.5 - c, yy + 0.5 - c)
        idx[d <= core] = 5
        idx[(d > core) & (d <= core + 1.2)] = np.maximum(idx[(d > core) & (d <= core + 1.2)], 3)
        out.append(PX.ramp_image(idx, PX.RAMPS['plasma']))
    put('HXP1', out, 'center', 'plasma implosion, our own (8): the ring closes on a hot core')


def motes():
    out = []
    shapes = [[(0, 0)], [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)], [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2)],
              [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2)], [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)], [(0, 0)]]
    for k, sh in enumerate(shapes):
        idx = np.full((7, 7), -1, int)
        for dx, dy in sh:
            r = abs(dx) + abs(dy)
            idx[3 + dy, 3 + dx] = 5 - r if k in (2, 3) else 4 - r
        out.append(PX.ramp_image(idx, PX.RAMPS['heal']))
    put('HXM1', out, 'center', 'healing mote, our own (6)')
    out = []
    for k, arm in enumerate([1, 2, 4, 4, 3, 1]):
        idx = np.full((11, 11), -1, int)
        for r in range(arm + 1):
            v = 5 - r if r < 3 else 2
            for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r)):
                idx[5 + dy, 5 + dx] = max(idx[5 + dy, 5 + dx], v)
        if arm >= 3:
            for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
                idx[5 + dy, 5 + dx] = 3
        out.append(PX.ramp_image(idx, PX.RAMPS['gold']))
    put('HXY2', out, 'center', 'gold sparkle star, our own (6)')


def dust_ring():
    out = []
    N = 96
    c = N / 2
    rng = np.random.RandomState(31)
    noise = rng.rand(N, N)
    yy, xx = np.mgrid[0:N, 0:N]
    d = np.hypot(xx + 0.5 - c, yy + 0.5 - c)
    ang = np.arctan2(yy - c, xx - c)
    for k in range(10):
        r = 12 + k * 3.6
        w = 5 - k * 0.25
        band = np.abs(d - r - 1.5 * np.sin(ang * 7 + k)) < w
        erode = noise < 0.15 + k * 0.08                  # STYLE 5: bitten into dots as it goes
        m = band & ~erode
        t = 1 - np.abs(d - r) / max(w, 1)
        idx = np.full((N, N), -1, int)
        idx[m] = np.clip((t[m] * 4 + 1 - k * 0.3).astype(int), 0, 5)
        out.append(PX.ramp_image(idx, PX.RAMPS['dust']))
    put('HXE3', out, 'center', 'dust ring, our own (10), flat, eroding')


def blast():
    """the explosions' own look (owner 2026-12-14: a grenade must not look like Ground Pound): a flash, a fireball, a
    rising fire column and hot sparks, all in the PSX fire ramp (STYLE 3, 4, 8: additive light)"""
    R = PX.RAMPS
    put('HXX1', [PX.pixelize(im, 0.75, R['fire'], cut=0.1, additive=True, lift=0.1) for im in cfx('explosions', 'RSE1', range(0, 24, 2))],
        'center', 'explosion fireball (CombatFX RSE1 in the fire ramp)')
    put('HXX2', [PX.pixelize(im, 0.75, R['fire'], cut=0.1, additive=True, lift=0.1) for im in cfx('explosions', 'RSE0', range(0, 26, 2))],
        'bottom', 'explosion fire column (CombatFX RSE0 in the fire ramp)')
    put('HXX4', [PX.pixelize(im, 0.3, R['fire'], cut=0.08, additive=True, lift=0.3) for im in cfx('sparks', 'RSS3')],
        'center', 'explosion sparks (CombatFX RSS3 in the fire ramp)')
    out = []
    N = 40
    c = N / 2
    yy, xx = np.mgrid[0:N, 0:N]
    d = np.hypot(xx + 0.5 - c, yy + 0.5 - c)
    ang = np.arctan2(yy + 0.5 - c, xx + 0.5 - c)
    for k, (r, top) in enumerate(((9, 6), (16, 6), (19, 4))):
        rr = r + 2.0 * np.cos(ang * 8) * (k + 1) / 3          # a hard eight-point flash, widening
        m = d < rr
        idx = np.full((N, N), -1, int)
        idx[m] = np.clip((top + 0.99 - d[m] / max(rr.max(), 1) * 3.5).astype(int), 0, 6)
        out.append(PX.ramp_image(idx, R['fire']))
    put('HXX3', out, 'center', 'explosion flash, our own (3): white core, fire rim')


def vortex():
    out = []
    N = 64
    c = N / 2
    yy, xx = np.mgrid[0:N, 0:N]
    d = np.hypot(xx + 0.5 - c, yy + 0.5 - c)
    ang = np.arctan2(yy + 0.5 - c, xx + 0.5 - c)
    for k in range(12):
        rot = k * 0.5
        s = np.sin(3 * (ang + rot) + d * 0.22)
        arm = (s > 0.25) & (d < 29) & (d > 2)
        idx = np.full((N, N), -1, int)
        idx[arm] = np.clip((5 - d[arm] / 6.5 + (s[arm] - 0.25) * 1.5).astype(int), 0, 5)
        core = d < 4
        idx[core] = 0
        out.append(PX.ramp_image(idx, PX.RAMPS['abyss']))
    put('HXV1', out, 'center', 'abyss vortex, our own (12): dark spiral arms, a black core')


# ------------------------------------------------------------------ writing
def write():
    for d in (SPR, GFX):
        if os.path.isdir(d):
            shutil.rmtree(d)
        os.makedirs(d)
    for name, (frames, anchor) in sorted(ART.items()):
        for k, im in enumerate(frames):
            ox = im.width // 2
            oy = im.height if anchor == 'bottom' else im.height // 2
            PX.save(im, os.path.join(SPR, '%s%s0.png' % (name, LET[k])), ox, oy)
    for name, im in DECALS.items():
        PX.save(im, os.path.join(GFX, name + '.png'), im.width // 2, im.height // 2)
    L = ['// RSQ FX Lab: Hits -- the art table. GENERATED by lab/fx_lab/hits/tools/gen_hits_art.py: edit that, not this.',
         '// N_<sprite> is how many frames it has (A..); RSQFXH_SpriteNames registers every name with the engine.', '',
         'class RSQFXH_Art', '{']
    for name in sorted(ART):
        L.append('\tconst N_%s = %d;%s// %s' % (name, len(ART[name][0]), ' ' * (4 - len(str(len(ART[name][0])))), NOTE[name]))
    L += ['}', '', 'class RSQFXH_SpriteNames : Actor', '{', '\tStates', '\t{', '\tSpawn:']
    L += ['\t\t%s A 0;' % n for n in sorted(ART)]
    L += ['\t\tStop;', '\t}', '}', '']
    os.makedirs(os.path.dirname(ARTZS), exist_ok=True)
    with open(ARTZS, 'w', newline='\n') as f:
        f.write('\n'.join(L))
    n = sum(len(v[0]) for v in ART.values())
    print('%d sprites, %d frames -> %s; %d decal graphics' % (len(ART), n, SPR, len(DECALS)))


def sheet():
    S = 3
    bg = (22, 18, 28)
    rows = []
    order = sorted(ART)
    for name in order:
        frames, _ = ART[name]
        pick = frames if len(frames) <= 8 else [frames[int(i * (len(frames) - 1) / 7)] for i in range(8)]
        rows.append((name, NOTE[name], pick))
    for name in sorted(DECALS):
        rows.append((name, 'wall decal (graphics/)', [DECALS[name]]))
    # two columns of rows
    cell_h = []
    for name, note, pick in rows:
        cell_h.append(max(im.height for im in pick) * S + 22)
    half = (len(rows) + 1) // 2
    colw = 1300
    H = max(sum(cell_h[:half]), sum(cell_h[half:])) + 40
    img = Image.new('RGB', (colw * 2, H), bg)
    dr = ImageDraw.Draw(img)
    dr.text((8, 8), 'RSQ FX Lab: Hits -- art (lab/fx_lab/hits/tools/gen_hits_art.py), nearest-neighbor x%d' % S, fill=(255, 220, 120))
    for col in range(2):
        y = 32
        for i in range(col * half, min(len(rows), (col + 1) * half)):
            name, note, pick = rows[i]
            dr.text((col * colw + 8, y), '%s  %s' % (name, note), fill=(220, 220, 230))
            x = col * colw + 8
            for im in pick:
                big = im.resize((im.width * S, im.height * S), Image.NEAREST)
                img.paste(big, (x, y + 14), big)
                x += big.width + 6
                if x > (col + 1) * colw - 40:
                    break
            y += cell_h[i]
    os.makedirs(os.path.dirname(SHEET), exist_ok=True)
    img.save(SHEET)
    print('sheet', SHEET, img.size)


def main():
    fire(); rocks(); cracks(); copies(); combatfx(); bolt(); implode(); motes(); dust_ring(); vortex(); blast()
    write()
    if '--sheet' in sys.argv:
        sheet()


if __name__ == '__main__':
    main()
