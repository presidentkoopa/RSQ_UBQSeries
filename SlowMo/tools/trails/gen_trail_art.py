"""SlowMo's slow-motion trail art, built from Doom's own sprites and palette (owner 2026-12-16: "you don't redesign or
recolor or even reverse the image"; "both, though I'm sure it'll look horrible"; "pixel tail").

lab/fx_lab/STYLE.md decides the look: hard pixels (nearest only, no anti-aliasing), one art pixel to one map unit, Doom's
own palette ramps (5 to 8 steps, nothing between), a hot core and a cooler rim, erosion instead of alpha fades.

Every colour is a PLAYPAL entry read from the player's own IWAD, and every ramp is the one Doom's own sprite uses:
  fire    the imp fireball (BAL1A0-E0): its yellows, oranges and reds, hot to cool
  plasma  the plasma ball and its burst (PLSSA0-B0, PLSEA0-E0): white to deep blue
  smoke   the bullet puff (PUFFB0-D0): light grey to near black
Pieces (textures/rsqsm, animated by ANIMDEFS.txt, played per particle with SPF_LOCAL_ANIM, 2 tics a drawing):
  RSMEM1-5   an ember: a 4x4 coal with a white-yellow core, cooling down the fire ramp to one dark red pixel
  RSMPS1-4   a plasma spark: a 5x5 star with a white core, breaking to an X, two dots, one dark blue dot
  RSMSM1-6   rocket smoke: Doom's puff drawings grown in Doom's own order at 1:1 (B 9px, C 12px, D 15px), then bitten into a crescent, broken
             into dots and thinned, stepping darker each drawing (rule 6)
  bullet.png the round's skin redrawn as hard bands (models/rsqsm): Doom's white nose, yellow body, then the tracer stepping
             down the fire ramp to black (additive: black is nothing) with no gradient between bands
The afterimage that rides with these (clock.zs Wake) is the projectile's own current sprite, so it needs no art here.

    python3 tools/trails/gen_trail_art.py <path to doom2.wad>     (default: $RSQ_IWAD, else ../iwad/doom2.wad)
"""
import os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wad import Wad

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..')
TEX = os.path.join(ROOT, 'textures', 'rsqsm')
MDL = os.path.join(ROOT, 'models', 'rsqsm')

def lum(c): return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]

def ramp(pal, idxs, n):
    """n steps of a sprite's own colours, brightest first, spread evenly by brightness"""
    s = sorted(set(idxs), key=lambda i: -lum(pal[i]))
    return [s[round(k * (len(s) - 1) / (n - 1))] for k in range(n)]

def draw(rows, rmp, pal, canvas):
    """rows of digits (ramp steps) and '.' (empty), centred on a square canvas, hard pixels"""
    im = Image.new('RGBA', (canvas, canvas), (0, 0, 0, 0))
    h, w = len(rows), len(rows[0])
    ox, oy = (canvas - w) // 2, (canvas - h) // 2
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != '.':
                c = pal[rmp[int(ch)]]
                im.putpixel((ox + x, oy + y), (c[0], c[1], c[2], 255))
    return im

EMBER = [                      # fire ramp: 0 Doom's yellow-white, 1-3 oranges, 4-7 reds
    [".11.", "1001", "1002", ".22."],
    [".2.", "213", ".3."],
    ["45", "5."],
    ["6"],
    ["7"],
]
SPARK = [
    ["..2..", "..1..", "21012", "..1..", "..2.."],
    ["2.2", ".1.", "3.3"],
    ["3..", "...", "..4"],
    ["5"],
]

def smoke_frames(w, pal, grey):
    """Doom's puff, grown and eroded, on its own grey ramp"""
    def recolour(name, shift, scale):
        px, W, H = w.picture(name)
        idxs = [v for r in px for v in r if v >= 0]
        order = sorted(set(idxs), key=lambda i: -lum(pal[i]))
        step = {i: min(len(grey) - 1, round(k * (len(grey) - 3) / max(1, len(order) - 1)) + shift) for k, i in enumerate(order)}
        im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        for y in range(H):
            for x in range(W):
                if px[y][x] >= 0:
                    c = pal[grey[step[px[y][x]]]]
                    im.putpixel((x, y), (c[0], c[1], c[2], 255))
        return im.resize((W * scale, H * scale), Image.NEAREST)
    # Doom's own order, at Doom's own size: B (9) grows to C (12) to D (15), a step darker each drawing
    frames = [recolour('PUFFB0', 0, 1), recolour('PUFFC0', 0, 1), recolour('PUFFD0', 1, 1)]
    big = recolour('PUFFD0', 1, 1)
    W, H = big.size
    # bitten into a crescent: a disc taken out of the upper right
    bit = big.copy()
    for y in range(H):
        for x in range(W):
            if (x - W * 0.8) ** 2 + (y - H * 0.25) ** 2 < (W * 0.5) ** 2: bit.putpixel((x, y), (0, 0, 0, 0))
    frames.append(bit)
    # broken into dots: every other pixel of the crescent on a checker, a step darker
    dark = recolour('PUFFD0', 3, 1)
    dots = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    for y in range(H):
        for x in range(W):
            if bit.getpixel((x, y))[3] and (x + y) % 2 == 0: dots.putpixel((x, y), dark.getpixel((x, y)))
    frames.append(dots)
    thin = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    for y in range(H):
        for x in range(W):
            if dots.getpixel((x, y))[3] and x % 3 == 0 and y % 2 == 0: thin.putpixel((x, y), dots.getpixel((x, y)))
    frames.append(thin)
    out = []
    for f in frames:
        c = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
        c.paste(f, ((16 - f.size[0]) // 2, (16 - f.size[1]) // 2))
        out.append(c)
    return out

def bullet_skin(pal, fire):
    """hard bands: white-hot nose, yellow body, the tracer stepping down the fire ramp to black"""
    W = 32
    im = Image.new('RGBA', (W, 2))
    for x in range(W):
        u = (x + 0.5) / W
        if u < 0.12: c = pal[4]                          # PLAYPAL 4: Doom's white, the white-hot nose
        elif u < 0.32: c = pal[fire[0]]
        else:
            k = int((u - 0.32) / 0.68 * 7)            # seven bands down the tail
            c = pal[fire[min(k + 1, len(fire) - 1)]] if k < 6 else (0, 0, 0)
        for y in range(2): im.putpixel((x, y), (c[0], c[1], c[2], 255 if c != (0, 0, 0) else 0))
    return im

def main(iwad):
    w = Wad(iwad)
    pal = w.palette()
    def cols(*names): return [v for n in names for r in w.picture(n)[0] for v in r if v >= 0]
    fire = ramp(pal, cols('BAL1A0', 'BAL1B0', 'BAL1C0', 'BAL1D0', 'BAL1E0'), 8)
    plasma = ramp(pal, [i for i in cols('PLSSA0', 'PLSSB0', 'PLSEA0', 'PLSEB0', 'PLSEC0', 'PLSED0', 'PLSEE0')
                        if i not in (168, 169)], 7)                 # the burst's two pink specks are not plasma
    grey = ramp(pal, [i for i in cols('PUFFB0', 'PUFFC0', 'PUFFD0')
                      if max(pal[i]) - min(pal[i]) < 24], 6)     # the puff's greys only (not its yellow spark or browns)
    os.makedirs(TEX, exist_ok=True)
    anim = ['// SlowMo slow-motion trails (tools/trails/gen_trail_art.py): played per particle (SPF_LOCAL_ANIM), 2 tics a drawing']
    for base, frames, rmp, canvas in (('RSMEM', EMBER, fire, 8), ('RSMPS', SPARK, plasma, 8)):
        for k, rows in enumerate(frames):
            draw(rows, rmp, pal, canvas).save(os.path.join(TEX, '%s%d.png' % (base, k + 1)))
        anim.append('texture %s1 ' % base + ' '.join('pic %s%d tics 2' % (base, k + 1) for k in range(len(frames))))
    for k, im in enumerate(smoke_frames(w, pal, grey)):
        im.save(os.path.join(TEX, 'RSMSM%d.png' % (k + 1)))
    anim.append('texture RSMSM1 ' + ' '.join('pic RSMSM%d tics %d' % (k + 1, 2 if k < 2 else 4) for k in range(6)))
    open(os.path.join(ROOT, 'ANIMDEFS.txt'), 'w').write('\n'.join(anim) + '\n')
    bullet_skin(pal, fire).save(os.path.join(MDL, 'bullet.png'))
    print('fire', fire, 'plasma', plasma, 'grey', grey)

if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else os.environ.get('RSQ_IWAD', os.path.join(ROOT, '..', '..', 'iwad', 'doom2.wad')))
