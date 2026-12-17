#!/usr/bin/env python3
"""gen_meteor_art.py -- the meteor set, kitbashed from the owner's two rips (2026-12-17 00:18: "consider kitbashing these
and pixellating them and recoloring and such, in the style of our impact grenades and other explosions"):

  src/rpgvxace_meteor.png   RPG Maker VX Ace, Exclusive Battle Animations, "Meteor" (Enterbrain / Kadokawa): 5 x 5 cells
                            of 192 px: three summoning circles, the meteor falling, its smoke trail hanging and thinning,
                            the ground burst
  src/pmd_rrt_meteor.png    Pokemon Mystery Dungeon: Red Rescue Team, Events, "The Meteor" (Chunsoft / Nintendo, GBA):
                            nine frames of a fireball coming straight down, six of its dust shockwave

Every drawing goes through the series' PIXELIZE step (lab/fx_lab/pixelize.py, STYLE.md rules 1-3): box downsample to Doom
scale, each pixel one step of a ramp snapped to Doom's PLAYPAL, a hard alpha cut. Light (the fire) is drawn additive with
the ramp's dark end falling away; smoke and dust are drawn solid and erode (rule 6). Sizes match RSQ Grenade's blasts
(64 px).

    python3 Environment/tools/gen_meteor_art.py PLAYPAL_or_IWAD [--sheet out.png]

Writes Environment/textures/rsenv/ (particle art) and Environment/sprites/rsenv/RSEG* (the flat summoning circle), and
prints the anchor constants weather.zs uses (where the meteor's head and the trail's foot sit in their squares).
"""
import os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..', '..', 'lab', 'fx_lab')))
sys.path.insert(0, HERE)
import pixelize as PX                    # noqa: E402
import gen_weather_art as GW             # noqa: E402

TEX = os.path.normpath(os.path.join(HERE, '..', 'textures', 'rsenv'))
SPR = os.path.normpath(os.path.join(HERE, '..', 'sprites', 'rsenv'))
SRC = os.path.join(HERE, 'src')

WANT = dict(GW.WANT)
WANT['smoke'] = [(30, 26, 24), (50, 44, 38), (74, 66, 56), (100, 90, 76), (128, 116, 98), (156, 144, 124)]
WANT['sigil'] = [(91, 0, 0), (155, 15, 0), (215, 67, 0), (251, 131, 27), (255, 199, 71), (255, 247, 183), (255, 255, 255)]


def px(img, f, ramp, cut=0.3, additive=False, gamma=1.0, lo=2, hi=98, keep_main=False, main_frac=0.08):
    """PX.pixelize with a contrast stretch: the drawing's own brightness range (its lo..hi percentiles over the pixels
    that stay) spread over the whole ramp, then gamma. Soft painted art otherwise lands on one or two steps (flat
    smoke) or all at the top (white fire)."""
    from scipy import ndimage
    ramp = np.array(ramp, np.uint8)
    n = len(ramp)
    small = np.asarray(PX.downsample(img, f), np.float32) / 255.0
    rgb, al = small[..., :3], small[..., 3]
    lum = rgb.max(axis=2) * 0.5 + (rgb @ np.array([0.299, 0.587, 0.114], np.float32)) * 0.5
    if additive:
        lum = lum * al
    keep = (lum >= cut) if additive else (al >= cut)
    if keep_main and keep.any():
        lab, k = ndimage.label(keep)
        if k > 1:
            sizes = ndimage.sum(keep, lab, range(1, k + 1))
            keep = np.isin(lab, [i + 1 for i, sz in enumerate(sizes) if sz >= max(6, main_frac * sizes.max())])
    out = np.zeros(small.shape[:2] + (4,), np.uint8)
    if keep.any():
        a, b = np.percentile(lum[keep], lo), np.percentile(lum[keep], hi)
        t = np.clip((lum - a) / max(1e-4, b - a), 0, 1) ** gamma
        idx = np.clip((t * n).astype(int), 0, n - 1)
        out[..., :3] = ramp[idx]
        out[..., 3] = np.where(keep, 255, 0)
    return Image.fromarray(out, 'RGBA')


def rpg_cell(img, r, c):
    return img.crop((c * 192, r * 192, c * 192 + 192, r * 192 + 192))


def split_fire_smoke(cell):
    """the RPG frames hold fire and smoke in one picture: fire is warm, saturated or bright; smoke is dull"""
    a = np.asarray(cell.convert('RGBA'), np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3]
    mx, mn = rgb.max(2), rgb.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    fire = ((mx > 0.62) & (sat > 0.30) & (rgb[..., 0] >= rgb[..., 2])) | (mx > 0.93)
    f = a.copy(); f[..., 3] = np.where(fire, al, 0)
    s = a.copy(); s[..., 3] = np.where(fire, 0, al)
    return Image.fromarray((f * 255).astype(np.uint8), 'RGBA'), Image.fromarray((s * 255).astype(np.uint8), 'RGBA')


def union_box(imgs):
    bx = [im.getbbox() for im in imgs if im.getbbox()]
    return (min(b[0] for b in bx), min(b[1] for b in bx), max(b[2] for b in bx), max(b[3] for b in bx))


def square(img, box, pad=2):
    """crop to box, then centre in a square (particles are square)"""
    c = img.crop(box)
    s = max(c.size) + pad * 2
    out = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    out.paste(c, ((s - c.size[0]) // 2, (s - c.size[1]) // 2))
    return out


def key_blue(img):
    """the PMD sheet's blue ground and the blue halo blended into the art's rim become transparent"""
    a = np.asarray(img.convert('RGB'), np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    bg = (np.abs(r - 24) + np.abs(g - 64) + np.abs(b - 168)) < 40
    halo = (b > r + 10) & (b > g)               # the purple-blue fringe round the fireball
    al = np.where(bg | halo, 0, 255).astype(np.uint8)
    return Image.fromarray(np.dstack([a.astype(np.uint8), al]), 'RGBA')


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    pal = GW.load_playpal(sys.argv[1])
    R = {k: GW.snap_ramp(pal, v) for k, v in WANT.items()}
    made = {}

    def put(name, img, folder=TEX):
        os.makedirs(folder, exist_ok=True)
        if folder == SPR:     # a sprite: its Doom offsets at its centre (the circle lies flat round its own middle)
            PX.save(img, os.path.join(folder, name + '.png'), img.size[0] // 2, img.size[1] // 2)
        else:
            img.save(os.path.join(folder, name + '.png'))
        made[name] = img

    rpg = Image.open(os.path.join(SRC, 'rpgvxace_meteor.png')).convert('RGBA')

    # ---- THE METEOR IN FLIGHT: the falling frames' fire only (cells 0/4 and 1/0), one square, two drawings that flicker
    fl = [split_fire_smoke(rpg_cell(rpg, 0, 4))[0], split_fire_smoke(rpg_cell(rpg, 1, 0))[0]]
    box = union_box(fl)
    sq = [square(f, box) for f in fl]
    S = sq[0].size[0]
    big = [px(s, 64 / S, R['fire'], cut=0.08, additive=True, gamma=2.2, hi=99.5) for s in sq]
    for i, im in enumerate(big):
        put('RSEMB%d' % (i + 1), im)
    # the shower's streaks: the same meteor, smaller (a sky full of them reads as one shower from one radiant)
    for i, s in enumerate(sq):
        put('RSEMS%d' % (i + 1), px(s, 28 / S, R['fire'], cut=0.12, additive=True, gamma=1.3))
        put('RSEMF%d' % (i + 1), px(s, 16 / S, R['fire'], cut=0.14, additive=True, gamma=1.1))
    # where the head is in its square (0..1 from the left, 0..1 from the top), and the streak's slope
    a = np.asarray(big[0])[..., 3] > 0
    ys, xs = np.nonzero(a)
    head = (xs.min() / 64.0, ys.max() / 64.0)
    tail = (xs.max() / 64.0, ys.min() / 64.0)

    # ---- THE SMOKE TRAIL it leaves hanging: the smoke of cells 1/1 .. 2/4, eroding by its own thinning alpha
    cells = [(1, 1), (1, 2), (1, 3), (1, 4), (2, 0), (2, 1), (2, 2), (2, 3)]
    sm = [split_fire_smoke(rpg_cell(rpg, r, c))[1] for r, c in cells]
    box = union_box(sm[:3])
    for i, s in enumerate(sm):
        q = square(s, box)
        put('RSETS%d' % (i + 1), px(q, 64 / q.size[0], R['smoke'], cut=0.30 + 0.03 * i, gamma=0.9, keep_main=True))
    a = np.asarray(made['RSETS1'])[..., 3] > 0
    ys, xs = np.nonzero(a)
    foot = (xs.min() / 64.0, ys.max() / 64.0)

    # ---- THE GROUND BURST: cells 3/0 .. 4/1, the fire additive (its smoke stays in, dark steps fall away)
    cells = [(3, 0), (3, 1), (3, 2), (3, 3), (3, 4), (4, 0), (4, 1)]
    bs = [rpg_cell(rpg, r, c) for r, c in cells]
    box = union_box(bs)
    for i, b in enumerate(bs):
        q = square(b, box)
        put('RSEIC%d' % (i + 1), px(q, 64 / q.size[0], R['fire'], cut=0.08, additive=True, gamma=1.4, lo=1, hi=99.5))
    a = np.asarray(made['RSEIC4'])[..., 3] > 0
    ys, xs = np.nonzero(a)
    ground = ys.max() / 64.0

    # ---- THE SUMMONING CIRCLES (cells 0/0, 0/1, 0/2): flat on the ground where a hellfire meteor will land
    for i in range(3):
        q = rpg_cell(rpg, 0, i)
        q = square(q, q.getbbox())
        put('RSEG%s0' % 'ABC'[i], px(q, 96 / q.size[0], R['sigil'], cut=0.12, additive=True, gamma=1.6), SPR)

    # ---- PMD: the fireball coming straight down (Hell's fire rain) and the dust shockwave
    pmd = key_blue(Image.open(os.path.join(SRC, 'pmd_rrt_meteor.png')))
    fb_boxes = [(1, 0, 159, 162), (179, 0, 337, 162), (354, 0, 512, 162), (516, 0, 680, 163), (683, 0, 847, 163),
                (3, 167, 167, 333), (173, 167, 337, 333), (338, 167, 502, 333), (504, 167, 662, 332)]
    for i, bx in enumerate(fb_boxes[:6]):
        q = pmd.crop(bx)
        q = square(q, q.getbbox())
        put('RSEHF%d' % (i + 1), px(q, 40 / q.size[0], R['fire'], cut=0.10, additive=True, gamma=1.8))
    ring_cells = [(190, 339, 380, 512), (380, 339, 575, 512), (575, 339, 770, 512),
                  (0, 512, 190, 681), (190, 512, 380, 681)]
    for i, rc in enumerate(ring_cells):
        q = pmd.crop(rc)
        # the inner ring only: below the outer arc (the arc is the wave leaving the PMD frame)
        al = np.asarray(q)[..., 3].copy()
        al[:int(q.size[1] * 0.50), :] = 0
        q = Image.fromarray(np.dstack([np.asarray(q)[..., :3], al]), 'RGBA')
        bb = q.getbbox()
        if not bb:
            continue
        q = q.crop(bb)
        q = q.resize((q.size[0], max(1, int(q.size[1] * 0.70))), Image.BOX)     # laid down: seen across the ground
        s = max(q.size)
        sqi = Image.new('RGBA', (s, s), (0, 0, 0, 0))
        sqi.paste(q, ((s - q.size[0]) // 2, s - q.size[1]))                      # standing on the square's floor
        for nm, rp in (('RSEDR', R['rust']), ('RSEDG', R['regolith'])):
            put('%s%d' % (nm, i + 1), px(sqi, 56 / s, rp, cut=0.5, gamma=0.7, lo=0, hi=100, keep_main=True, main_frac=0.6))

    print('METEOR head %.3f %.3f  tail %.3f %.3f   TRAIL foot %.3f %.3f   BURST ground %.3f' % (head + tail + foot + (ground,)))
    if '--sheet' in sys.argv:
        GW.sheet(made, sys.argv[sys.argv.index('--sheet') + 1], 4)


if __name__ == '__main__':
    main()
