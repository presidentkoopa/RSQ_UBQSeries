#!/usr/bin/env python3
"""RSQ FX Lab: Guns -- every sprite the pack draws, written to lab/fx_lab/guns/sprites/rsqfxg/ (XG** names).

Two kinds of art (owner: "our repos first; anything new from our own generators, never stock art"):
  * RS COMBAT FX frames (presidentkoopa's own effect library, as RSQ Monsters carries it: Monsters/sprites/combatfx/),
    copied under our own names and run through the FX Lab's shared pixelize step (lab/fx_lab/pixelize.py, STYLE.md
    rule 7: downsample to Doom scale, quantize to one ramp, hard alpha cut). The record of each copy:
      RSS1 A        -> XGSY, XGSW A-D   the saber clash's star core, yellow and white (frames: flash, hold, shrink,
                              ember); its 1-pixel rays are drawn here (add_rays). (The muzzle star is gone, owner
                              2026-12-14: it did not sit on the VR gun's muzzle.)
      RSS3 A-G      -> XGPS A-G   the saber clash's spark shower
      RSL2 G-L      -> XGLA A-F   Force Lightning's arc
      RSL0 A-H      -> XGLB A-H   Force Lightning's crackle where a bolt lands
      RSK1 B-Q      -> XGK1 A-H   the slow-motion smoke trail (every other frame, eroded, a pale gray ramp)
      RSK2 A-K      -> XGK2 A-H   the overheated barrel's smoke wisp (every other frame, eroded, a warm gray ramp)
      RST1 A        -> XGE? A-D   the legendary trail's glow, one per rarity color (shrinking and eroding)
  * DRAWN HERE (Python, nearest-neighbor pixel art, no stock art):
      XGT? A-B   the tracer dash (a 24x3 pixel bolt: hot white core, colored rim, darker tips)
      XGRW A-F   the slow-motion air ripple (a 1-pixel ring that grows and breaks into dots)
      XGHZ A-F   the heat haze over a hot barrel (three wavy pixel threads rising)
Fixed seeds: a rerun writes the same files.  Run: python3 lab/fx_lab/guns/tools/gen_art.py
"""
import os, sys, glob
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.normpath(os.path.join(HERE, '..'))
HUB = os.path.normpath(os.path.join(GUNS, '..', '..', '..'))
sys.path.insert(0, os.path.normpath(os.path.join(GUNS, '..')))
import pixelize as PX

SRC = os.path.join(HUB, 'Monsters', 'sprites', 'combatfx')
OUT = os.path.join(GUNS, 'sprites', 'rsqfxg')
L = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'

# the gun families' and rarities' ramps (STYLE rule 3: dark rim, saturated mid, near-white core)
RAMP = {
    'Y': [(96, 54, 8), (176, 112, 12), (240, 182, 32), (255, 226, 84), (255, 246, 176), (255, 255, 255)],  # bullets
    'O': PX.RAMPS['fire'],                                                                                  # shotguns, rockets, flames, rarity 3
    'B': PX.RAMPS['lightning'],                                                                             # plasma, rarity 1
    'G': PX.RAMPS['acid'],                                                                                  # BFG, rarity 0
    'P': PX.RAMPS['plasma'],                                                                                # rarity 2
    'W': PX.RAMPS['white'],                                                                                 # slow motion, saber
}
PALE_SMOKE = [(70, 70, 76), (98, 98, 104), (126, 126, 132), (156, 154, 158), (186, 184, 186), (212, 210, 208)]
WARM_SMOKE = [(62, 54, 50), (88, 78, 70), (116, 104, 94), (146, 132, 118), (176, 162, 146)]


def src(folder, name):
    hits = [p for p in glob.glob(os.path.join(SRC, folder, name + '*'))]
    assert hits, name
    return PX.load(hits[0])[0]


def put(img, name):
    """save centered (the pack's sprites all draw from their middle)"""
    PX.save(img, os.path.join(OUT, name + '.png'), img.width // 2, img.height // 2)


def crop(img):
    bb = img.getbbox()
    if not bb:
        return img.crop((0, 0, 1, 1))
    # keep it centered on the old middle: grow the box symmetric
    cx, cy = img.width / 2, img.height / 2
    hw = max(cx - bb[0], bb[2] - cx)
    hh = max(cy - bb[1], bb[3] - cy)
    return img.crop((int(cx - hw), int(cy - hh), int(cx + hw + 0.999), int(cy + hh + 0.999)))


def step_down(img, ramp, k):
    """every pixel k steps down its ramp (cooler); the bottom step drops out"""
    a = np.asarray(img).copy()
    r = np.array(ramp)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            if a[y, x, 3] == 0:
                continue
            d = ((r - a[y, x, :3].astype(int)) ** 2).sum(axis=1)
            i = int(d.argmin()) - k
            if i < 0:
                a[y, x, 3] = 0
            else:
                a[y, x, :3] = r[i]
    return Image.fromarray(a, 'RGBA')


def erode(img, t, seed):
    """STYLE rule 5: bitten into crescents, then dots -- pixels whose noise is under t drop out (blobby noise from a
    coarse random grid, so whole bites go at once)"""
    if t <= 0:
        return img
    rng = np.random.default_rng(seed)
    w, h = img.size
    coarse = rng.random((max(2, h // 3 + 1), max(2, w // 3 + 1)))
    noise = np.asarray(Image.fromarray((coarse * 255).astype(np.uint8)).resize((w, h), Image.NEAREST), np.float32) / 255
    fine = rng.random((h, w)) * 0.35
    a = np.asarray(img).copy()
    a[..., 3] = np.where(noise * 0.65 + fine < t, 0, a[..., 3])
    return Image.fromarray(a, 'RGBA')


def add_rays(img, ramp, arm, diag):
    """the arcade star's rays, drawn here: 1-pixel cross arms stepping down the ramp toward their tips, and shorter
    diagonals (STYLE rule 4: hot core, cooler rim)"""
    n = len(ramp)
    S = max(img.width, img.height, arm * 2 + 3) | 1
    out = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    out.alpha_composite(img, ((S - img.width) // 2, (S - img.height) // 2))
    a = np.asarray(out).copy()
    c = S // 2
    def dot(x, y, i):
        if 0 <= x < S and 0 <= y < S and i >= 0:
            old = a[y, x]
            # never paint a cooler step over a hotter one
            if old[3] and sum(int(v) for v in old[:3]) >= sum(ramp[i]):
                return
            a[y, x, :3] = ramp[i]; a[y, x, 3] = 255
    for r in range(1, arm + 1):
        i = n - 1 - int((r / arm) * (n - 1) + 0.5) + 1
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            dot(c + dx * r, c + dy * r, min(n - 1, i))
    for r in range(1, diag + 1):
        i = n - 2 - int((r / diag) * (n - 2) + 0.5) + 1
        for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            dot(c + dx * r, c + dy * r, min(n - 2, i))
    return Image.fromarray(a, 'RGBA')


def clash_stars():
    star = src('sparks', 'RSS1A0')
    for c in 'YW':
        ramp = RAMP[c]
        a = add_rays(crop(PX.pixelize(star, 0.12, ramp, cut=0.2, additive=True, lift=0.08)), ramp, 11, 5)
        b = step_down(add_rays(crop(PX.pixelize(star, 0.12, ramp, cut=0.2, additive=True)), ramp, 8, 4), ramp, 1)
        cc = step_down(add_rays(crop(PX.pixelize(star, 0.09, ramp, cut=0.2, additive=True)), ramp, 5, 2), ramp, 1)
        d = crop(step_down(PX.pixelize(star, 0.07, ramp, cut=0.2, additive=True), ramp, 2))
        for k, im in enumerate([a, b, cc, d]):
            put(im, 'XGS%s%s0' % (c, L[k]))


def tracer_dashes():
    # 24 x 3: rim rows color, core row near white; the middle third hottest, the tips two steps down
    W, H = 24, 3
    for c, ramp in RAMP.items():
        n = len(ramp)
        for k in range(2):  # B: the dash's last tic, one step cooler
            idx = np.full((H, W), -1)
            for x in range(W):
                e = min(x, W - 1 - x)       # distance from the nearer tip
                core = n - 1 if e >= 6 else n - 2 if e >= 3 else n - 3
                rim = core - 2
                idx[1, x] = core - k
                if e >= 1:
                    idx[0, x] = rim - k
                    idx[2, x] = rim - k
            put(PX.ramp_image(idx, ramp), 'XGT%s%s0' % (c, L[k]))


def spark_shower():
    for k in range(7):
        im = src('sparks', 'RSS3' + L[k] + '0')
        put(crop(PX.pixelize(im, 0.3, PX.RAMPS['fire'], cut=0.1, additive=True, lift=0.15)), 'XGPS%s0' % L[k])


def lightning():
    for k, f in enumerate('GHIJKL'):
        im = src('lightning', 'RSL2' + f + '0')
        put(crop(PX.pixelize(im, 0.75, PX.RAMPS['lightning'], cut=0.1, additive=True, lift=0.1)), 'XGLA%s0' % L[k])
    for k, f in enumerate('ABCDEFGH'):
        im = src('lightning', 'RSL0' + f + '0')
        put(crop(PX.pixelize(im, 0.22, PX.RAMPS['lightning'], cut=0.1, additive=True, lift=0.05)), 'XGLB%s0' % L[k])


def smoke(name, srcname, letters, f, ramp, seed):
    n = len(letters)
    for k, fr in enumerate(letters):
        im = src('smoke', srcname + fr + '0')
        p = PX.pixelize(im, f, ramp, cut=0.3, lift=0.15)
        t = max(0.0, (k - n * 0.35) / (n * 0.65)) * 0.95   # hold, then bite away (STYLE rule 5)
        p = erode(p, t, seed + k)
        if k >= n - 3:
            p = step_down(p, ramp, k - (n - 4))
        put(crop(p) if p.getbbox() else p.crop((0, 0, 1, 1)), '%s%s0' % (name, L[k]))


def legend_glow():
    g = src('trails', 'RST1A0')
    for c in 'GBPO':
        ramp = RAMP[c]
        for k, f in enumerate([0.2, 0.17, 0.13, 0.1]):
            p = PX.pixelize(g, f, ramp, cut=0.1, additive=True, lift=0.1 - 0.05 * k)
            p = erode(p, 0.18 * k, 40 + k)
            put(crop(p), 'XGE%s%s0' % (c, L[k]))


def ripple():
    # a 1-pixel ring growing 9 -> 31 px, breaking into dots over its last frames
    ramp = PX.RAMPS['white']
    rng = np.random.default_rng(7)
    for k in range(6):
        r = 4 + k * 2.2
        S = int(r * 2 + 3) | 1
        idx = np.full((S, S), -1)
        c = S // 2
        for a in np.linspace(0, 2 * np.pi, int(2 * np.pi * r * 1.5), endpoint=False):
            x, y = int(round(c + r * np.cos(a))), int(round(c + r * np.sin(a) * 0.9))
            if k >= 3 and rng.random() < 0.25 * (k - 2):
                continue
            idx[y, x] = len(ramp) - 1 - k // 2
        put(PX.ramp_image(idx, ramp), 'XGRW%s0' % L[k])


def heat_haze():
    # three thin threads rising and swaying, warm and faint (drawn additive in the game)
    ramp = PX.RAMPS['fire']
    W, H = 12, 20
    for k in range(6):
        idx = np.full((H, W), -1)
        for j, x0 in enumerate((2.5, 6.0, 9.5)):
            for y in range(H):
                life = 1 - y / H
                if (y + k * 3 + j * 5) % 9 > 6:
                    continue       # gaps in the thread
                x = int(round(x0 + 1.3 * np.sin((y + k * 2.0 + j * 2.1) * 0.7)))
                if 0 <= x < W:
                    idx[H - 1 - y, x] = max(0, int(life * 4.0) - k // 3)
        put(PX.ramp_image(idx, ramp), 'XGHZ%s0' % L[k])


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in glob.glob(os.path.join(OUT, 'XG*.png')):
        os.remove(f)
    clash_stars()
    tracer_dashes()
    spark_shower()
    lightning()
    smoke('XGK1', 'RSK1', 'BDFHJLNP', 0.42, PALE_SMOKE, 11)
    smoke('XGK2', 'RSK2', 'ABCDEFGH', 0.3, WARM_SMOKE, 23)
    legend_glow()
    ripple()
    heat_haze()
    print(len(glob.glob(os.path.join(OUT, 'XG*.png'))), 'sprites in', OUT)


if __name__ == '__main__':
    main()
