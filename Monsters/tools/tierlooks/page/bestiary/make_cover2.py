"""RSQ BDXM Bestiary page 01: hero COVER with the animated tier looks (still PNG + animated GIF).
Built on the owner's favourite cover (d62e01db-image.webp): same red top bar, near-black ground, the original
RSQ / BDXM / BESTIARY title block copied pixel-for-pixel from that image, the same dark-red glow rising behind
the stars, three big monsters on one floor line, a strip of all twelve tier monsters, the gold footer.
Monsters: /tmp/cutfam/<Class>_sNN_FF.png engine cut-outs (RGBA), NN = tier, FF = frame 00..25."""
import os, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ORIG = '/mnt/user-data/uploads/d62e01db-image.webp'
OUT = '/tmp/pages/RSQ_BDXM_01_Cover_Tier_Looks'
W, H = 1275, 1650
BG = (11, 11, 14)
RED = (200, 32, 42)
BAR_H = 13                                   # the original's bar: rows 0..12
TITLE_BOX = (190, 130, 1078, 532)            # the original's title block (ink is 196..1071 x 137..525)
POP = '/usr/share/fonts/truetype/google-fonts/Poppins-%s.ttf'
def pop(w, s): return ImageFont.truetype(POP % w, s)

# tier -> (cut-out class, name, colour, measured engine texel size in cut-out pixels)
TIERS = [
    ('Imp',            'GREEN',   (60, 220, 70),   10.20),
    ('BullDemon',      'BLUE',    (60, 120, 255),  10.85),
    ('Arachnotron1',   'PURPLE',  (170, 70, 230),  10.87),
    ('Cacodemon_',     'CYAN',    (60, 240, 240),   8.86),
    ('PainElemental1', 'BROWN',   (176, 112, 52),   9.88),
    ('HellKnight2',    'YELLOW',  (255, 200, 40),   9.89),
    ('TheCyberdemon',  'FIREBLU', (40, 160, 220),   5.33),
    ('ChaingunGuy1',   'GRAY',    (150, 150, 150),  9.84),
    ('Revenant1',      'RED',     (230, 40, 40),    8.90),
    ('Mancubus',       'ABYSS',   (120, 60, 220),   4.92),
    ('TehArchvile',    'BLACK',   (110, 110, 122),  9.82),
    ('RifleZombie',    'WHITE',   (255, 255, 255),  9.57),
]
NF = 26

# ---------- layout ----------
STARS = [4, 7, 9]            # tiers: Cacodemon Cyan | Cyberdemon FireBlu (largest) | Revenant Red
STAR_TEXEL = 4.55            # one common on-page texel size: true relative sizes, Cyberdemon tallest
STAR_GAP = 58                # between the star figures' boxes
FLOOR = 1222                 # feet line of the three stars (as the original)
STRIP_H = 96                 # strip: one height, one floor line (as the original's row of Barons) ...
STRIP_MAXW = 112             # ... except the very wide ones (Arachnotron), held to a box so the row stays even
STRIP_FLOOR = 1420
STRIP_GAP = 20
CAP_Y = 1440                 # top of the tier-name captions
FOOT_Y = 1531                # gold footer line (original ink 1536..1552)

# ---------- cut-outs ----------
def path(s, f):
    return '/tmp/cutfam/%s_s%02d_%02d.png' % (TIERS[s - 1][0], s, f)

def frame_map(s):
    """a few clips start with spawn-in frames (tiny / far sprite): drop them and stretch the good run over 26"""
    hs = []
    for f in range(NF):
        a = np.asarray(Image.open(path(s, f)).convert('RGBA'))[..., 3]
        ys = np.nonzero(a.max(axis=1) > 20)[0]
        hs.append(ys.max() - ys.min())
    ref = np.median(hs)
    good = [f for f in range(NF) if hs[f] >= 0.97 * ref]
    assert good == list(range(good[0], NF)), (s, good)     # bad frames are only at the start
    b = good[0]
    return [b + (i * (NF - b)) // NF for i in range(NF)]

def overlay_boxes(s):
    """the capture rig left two screen-resolution overlays in the clips: a tiny aim dash at screen centre and, in
    some, a 4-digit HUD counter (its first two digits were keyed out as holes, the last two stayed as gold pixels).
    Both are finer than any texel and sit still in all frames: find them as boxes to refill."""
    from scipy import ndimage
    acc = None
    for f in (8, 14, 20):
        a = np.asarray(Image.open(path(s, f)).convert('RGBA')).astype(int)
        rgb = a[..., :3]
        l = np.abs(rgb[:, 1:-1] - rgb[:, :-2]).sum(2)
        r = np.abs(rgb[:, 1:-1] - rgb[:, 2:]).sum(2)
        m = np.zeros(a.shape[:2], bool)
        m[:, 1:-1] = (l > 120) & (r > 120) & (a[:, 1:-1, 3] > 200)
        acc = m if acc is None else acc & m
    alpha = np.asarray(Image.open(path(s, 14)).convert('RGBA'))[..., 3] > 0
    holes = ndimage.binary_fill_holes(alpha) & ~alpha
    lab, n = ndimage.label(ndimage.binary_dilation(acc, iterations=4))
    out = []
    for k, o in enumerate(ndimage.find_objects(lab)):
        sub = acc[o] & (lab[o] == k + 1)
        if sub.sum() < 6: continue
        ys, xs = np.nonzero(sub)
        x0, x1 = xs.min() + o[1].start, xs.max() + o[1].start + 1
        y0, y1 = ys.min() + o[0].start, ys.max() + o[0].start + 1
        if y1 - y0 >= 7:                                   # the counter: take in the keyed-out digits to its left
            hy, hx = np.nonzero(holes[y0 - 2:y1 + 2, max(0, x0 - 34):x1 + 2])
            if len(hx):
                x0 = min(x0, hx.min() + max(0, x0 - 34)); y0 = min(y0, hy.min() + y0 - 2)
                y1 = max(y1, hy.max() + y0 - 1)
            out.append((x0 - 2, y0 - 2, x1 + 2, y1 + 2))
        else:                                              # the aim dash
            out.append((x0 - 5, y0 - 2, x1 + 5, y1 + 2))
    return out, holes

def clean(a, boxes, holes, texel):
    """refill the overlay boxes with the monster's own texels from a whole number of texel rows above (or below).
    Opaque pixels get new RGB only; keyed-out holes enclosed by the monster are closed. Nothing outside changes."""
    a = a.copy()
    for x0, y0, x1, y1 in boxes:
        P = int(np.ceil((y1 - y0) / texel) * texel + 0.5)
        for y in range(y0, y1):
            for x in range(x0, x1):
                if a[y, x, 3] == 0 and not holes[y, x]: continue
                for sy in (y - P, y + P, y - 2 * P, y + 2 * P):
                    if 0 <= sy < a.shape[0] and a[sy, x, 3] > 200 and not any(
                            bx0 <= x < bx1 and by0 <= sy < by1 for bx0, by0, bx1, by1 in boxes):
                        a[y, x, :3] = a[sy, x, :3]
                        if holes[y, x]: a[y, x, 3] = a[sy, x, 3]
                        break
    return a

_cache, _boxes = {}, {}
def load(s, f):
    k = (s, f)
    if k not in _cache:
        if s not in _boxes: _boxes[s] = overlay_boxes(s)
        a = np.asarray(Image.open(path(s, f)).convert('RGBA'))
        _cache[k] = Image.fromarray(clean(a, *_boxes[s], TIERS[s - 1][3]), 'RGBA')
    return _cache[k]

def union_box(s, fmap):
    bx = None
    for f in set(fmap):
        b = load(s, f).getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox()
        bx = b if bx is None else (min(bx[0], b[0]), min(bx[1], b[1]), max(bx[2], b[2]), max(bx[3], b[3]))
    return bx

def scaled(s, f, box, sc):
    m = load(s, f).crop(box)
    w, h = max(1, round(m.width * sc)), max(1, round(m.height * sc))
    return m.resize((w, h), Image.NEAREST if sc > 1 else Image.LANCZOS)

# ---------- page ----------
def background():
    orig = Image.open(ORIG).convert('RGB')
    o = np.asarray(orig)
    a = np.empty((H, W, 3), np.uint8)
    a[:] = BG
    # the original's dark-red glow, row for row (red channel of its clean left margin)
    a[BAR_H:, :, 0] = o[BAR_H:, 5, 0][:, None]
    a[:BAR_H] = RED
    im = Image.fromarray(a, 'RGB')
    # the original title block, pixel for pixel, same place
    im.paste(orig.crop(TITLE_BOX), TITLE_BOX[:2])
    return im.convert('RGBA')

def centre_text(d, y, s, font, fill):
    w = d.textlength(s, font=font)
    d.text(((W - w) / 2, y), s, font=font, fill=fill)

def plan():
    fm = {s: frame_map(s) for s in range(1, 13)}
    box = {s: union_box(s, fm[s]) for s in range(1, 13)}
    # stars: common texel size
    st = []
    for s in STARS:
        sc = STAR_TEXEL / TIERS[s - 1][3]
        bw = round((box[s][2] - box[s][0]) * sc)
        st.append((s, sc, bw))
    tot = sum(bw for _, _, bw in st) + STAR_GAP * (len(st) - 1)
    x = (W - tot) // 2
    stars = []
    for s, sc, bw in st:
        stars.append((s, sc, x)); x += bw + STAR_GAP
    # strip: one height; slot = max(figure width, caption width)
    fc = pop('Medium', 16)
    d = ImageDraw.Draw(Image.new('RGB', (1, 1)))
    slots = []
    for s in range(1, 13):
        sc = min(STRIP_H / (box[s][3] - box[s][1]), STRIP_MAXW / (box[s][2] - box[s][0]))
        mw = round((box[s][2] - box[s][0]) * sc)
        lw = d.textlength(TIERS[s - 1][1], font=fc)
        slots.append((s, sc, mw, max(mw, lw)))
    tot = sum(sl[3] for sl in slots) + STRIP_GAP * 11
    x = (W - tot) / 2
    strip = []
    for s, sc, mw, sw in slots:
        strip.append((s, sc, x + sw / 2)); x += sw + STRIP_GAP
    return fm, box, stars, strip, fc, tot

def base(strip, fc):
    im = background()
    d = ImageDraw.Draw(im)
    for s, sc, cx in strip:
        name, col = TIERS[s - 1][1], TIERS[s - 1][2]
        w = d.textlength(name, font=fc)
        d.text((round(cx - w / 2), CAP_Y), name, font=fc, fill=col)
    centre_text(d, FOOT_Y, 'RSQ MONSTERS  ·  RSQ BDXMTIERS  ·  RSQ MINIBOSS', pop('Bold', 19), (232, 185, 49))
    centre_text(d, FOOT_Y + 31, 'RSQ UBQ Series  ·  BD22 + XMVE  ·  QuestZDoom 17.3', pop('Regular', 17), (146, 143, 140))
    return im

def place(im, i, fm, box, stars, strip):
    for s, sc, x in stars:
        m = scaled(s, fm[s][i], box[s], sc)
        im.alpha_composite(m, (x, FLOOR - m.height))
    for s, sc, cx in strip:
        m = scaled(s, fm[s][i], box[s], sc)
        im.alpha_composite(m, (round(cx - m.width / 2), STRIP_FLOOR - m.height))
    return im

def _mediancut(pixels, n, kmeans=0):
    """median-cut (optionally k-means refined) palette of n colours for an arbitrary bag of RGB pixels"""
    px = np.asarray(pixels, np.uint8).reshape(-1, 3)
    side = int(np.ceil(np.sqrt(len(px))))
    buf = np.empty((side * side, 3), np.uint8); buf[:len(px)] = px; buf[len(px):] = px[0]
    im = Image.fromarray(buf.reshape(side, side, 3), 'RGB')
    p = im.quantize(colors=n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE, kmeans=kmeans).getpalette()
    return [tuple(p[i:i + 3]) for i in range(0, n * 3, 3)]

def _map(a, pal):
    """exact nearest-colour mapping, no dithering (Pillow's own palette lookup is approximate and bands the glow)"""
    from scipy.spatial import cKDTree
    pk = (a[..., 0].astype(np.int32) << 16) | (a[..., 1].astype(np.int32) << 8) | a[..., 2]
    u, inv = np.unique(pk.ravel(), return_inverse=True)
    uc = np.stack([(u >> 16) & 255, (u >> 8) & 255, u & 255], 1)
    _, ix = cKDTree(np.array(pal, float)).query(uc)
    return ix[inv].reshape(a.shape[:2]).astype(np.uint8)

def save_gif(frames, base_rgb, path, ms=90):
    """one shared 255-colour palette for all frames: the ground's exact colours (bar, every glow row, the caption
    and footer colours), 48 for the title block, the rest median-cut + k-means from the monster pixels of
    several frames. No dithering, so every static pixel is the same index in every frame."""
    B = np.asarray(base_rgb)
    A = [np.asarray(f) for f in frames]
    res = sorted(set(map(tuple, B[:, 5])) | {c for _, _, c, _ in TIERS} | {(232, 185, 49), (146, 143, 140)})
    tx0, ty0, tx1, ty1 = TITLE_BOX
    tit = _mediancut(B[ty0:ty1, tx0:tx1], 48)
    mon_px = np.concatenate([a[(a != B).any(2)] for a in A[::3]])
    pal = res + tit
    pal += _mediancut(mon_px, 255 - len(pal), kmeans=4)
    flat = [v for c in pal for v in c] + [0, 0, 0] * (256 - len(pal))
    q = []
    for a in A:
        im = Image.fromarray(_map(a, pal), 'P'); im.putpalette(flat); q.append(im)
    q[0].save(path, save_all=True, append_images=q[1:], duration=ms, loop=0, optimize=False, disposal=1)

if __name__ == '__main__':
    fm, box, stars, strip, fc, stw = plan()
    print('stars', [(s, round(sc, 3), x) for s, sc, x in stars], 'strip width', round(stw))
    print('frame maps', {s: fm[s][:4] for s in fm if fm[s][0] != 0})
    b = base(strip, fc)
    frames = [place(b.copy(), i, fm, box, stars, strip).convert('RGB') for i in range(NF)]
    frames[int(os.environ.get('STILL', 5))].save(OUT + '.png')
    save_gif(frames, b.convert('RGB'), OUT + '.gif')
    print('gif MB', os.path.getsize(OUT + '.gif') / 1e6)
