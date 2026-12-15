"""RSQ BDXM Bestiary page 11: TIER LOOKS v2 -- twelve different monsters, each in its own tier's look.

Still PNG + animated GIF (26 frames, 90 ms, one shared 255-colour palette, no dithering) from the engine
cut-outs in /tmp/cutfam/<Class>_sNN_FF.png.  Page style and helpers from reference_make_page.py."""
import sys, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

sys.path.insert(0, '/home/claude/presidentkoopa/rsq_ubqseries/design/mockups/fonts')
sys.argv = ['x']
import make_font_sheets as M

BIG, _ = M.fon2(open('/tmp/page/zbigfont.lmp', 'rb').read())
W, H = 1275, 1650
BG = (11, 11, 14)
RED = (200, 32, 42)
CARD = (17, 17, 21)
POP = '/usr/share/fonts/truetype/google-fonts/Poppins-%s.ttf'
def pop(w, s): return ImageFont.truetype(POP % w, s)
CUT = '/tmp/cutfam/%s_%02d.png'
NF = 26
STILL = 6  # the still: Pinky mid-crackle, the healing ring out, embers lit

MON = [  # class, tier, colour, monster, look
    ('Imp_s01', 'GREEN', (60, 220, 70), 'IMP', 'Acid drips run down the body.'),
    ('BullDemon_s02', 'BLUE', (60, 120, 255), 'PINKY', 'Jagged arcs, a crackling outline.'),
    ('Arachnotron1_s03', 'PURPLE', (170, 70, 230), 'ARACHNOTRON', 'Plasma veins, a pulse running up.'),
    ('Cacodemon__s04', 'CYAN', (60, 240, 240), 'CACODEMON', 'Ice creeps over it and glints.'),
    ('PainElemental1_s05', 'BROWN', (176, 112, 52), 'PAIN ELEMENTAL', 'A green heartbeat rim, a healing ring.'),
    ('HellKnight2_s06', 'YELLOW', (255, 200, 40), 'HELL KNIGHT', 'Flames lick up the legs.'),
    ('TheCyberdemon_s07', 'FIREBLU', (40, 160, 220), 'CYBERDEMON', 'Twin flame: blue one side, red the other.'),
    ('ChaingunGuy1_s08', 'GRAY', (150, 150, 150), 'CHAINGUNNER', 'Gritty stone skin, dark cracks.'),
    ('Revenant1_s09', 'RED', (230, 40, 40), 'REVENANT', 'A two-thump heartbeat pumps red light.'),
    ('Mancubus_s10', 'ABYSS', (120, 60, 220), 'MANCUBUS', 'Violet scanlines, stars in the dark.'),
    ('TehArchvile_s11', 'BLACK', (110, 110, 122), 'ARCH-VILE', 'A smoky rim, slow ember veins.'),
    ('RifleZombie_s12', 'WHITE', (255, 255, 255), 'ZOMBIEMAN', 'A pulsing rim, a sweeping glint.'),
]


# ---- type (from reference_make_page.py) -----------------------------------------------------------------------------
def big_text(s, scale, top, bottom, shade=True):
    """the engine's big font, coloured top-to-bottom (the bestiary's two-band gold), with a dark drop"""
    gl = [BIG.get(ord(c)) for c in s]
    w = sum((g.width if g else 8) + 1 for g in gl)
    h = 12
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    x = 0
    for g in gl:
        if g: im.alpha_composite(g, (x, 0))
        x += (g.width if g else 8) + 1
    a = np.asarray(im).astype(float)
    lum = a[..., :3].max(axis=2) / 255.0
    out = np.zeros_like(a)
    for y in range(h):
        c = np.array(top) if y < h // 2 else np.array(bottom)
        k = 0.82 + 0.18 * lum[y] if shade else 1.0
        out[y, :, :3] = (c * k[:, None]) if shade else c
    out[..., 3] = a[..., 3]
    big = Image.fromarray(out.clip(0, 255).astype(np.uint8), 'RGBA').resize((w * scale, h * scale), Image.NEAREST)
    sh = Image.new('RGBA', (big.width + scale, big.height + scale), (0, 0, 0, 0))
    blk = Image.new('RGBA', big.size, (0, 0, 0, 200)); blk.putalpha(big.getchannel('A').point(lambda v: 160 if v else 0))
    sh.alpha_composite(blk, (scale, scale)); sh.alpha_composite(big, (0, 0))
    return sh

def tier_name(s, col):
    dark = tuple(int(c * 0.62) for c in col)
    return big_text(s, 2, col, dark if s != 'WHITE' else (200, 200, 210))

def ink_box(im):
    """bbox of the visible ink (trims the trailing 1px glyph gap so centring is true)"""
    return im.getchannel('A').getbbox()


# ---- cut-out repair -------------------------------------------------------------------------------------------------
# The rig's screen-fixed HUD bits sit in every capture: a 2-row target bar (rows -319..-316 from the anchor),
# an oval keyed out of the mask (17x27 at the anchor), a score counter (x +84..+128, y -38..-20) and a small tick
# (x +108..+126, y -7..+8).  They are found per class from the bar's exact palette colours and filled back in
# from the surrounding art; nothing else of the sprite is touched.
_caco = np.asarray(Image.open(CUT % ('Cacodemon__s04', 10)).convert('RGBA'))[..., 3]
_lab, _ = ndimage.label(_caco == 0)
OVAL = (_lab[445:472, 269:286] == _lab[445 + 13, 269 + 8])  # 27x17 template, anchor = its top-left

def hud_anchor(a):
    h, w = a.shape[:2]
    m = (a[..., 0] == 0x43) & (a[..., 1] == 0x38) & (a[..., 2] == 0x10) & (a[..., 3] > 0)
    rows = np.nonzero(m.sum(1) >= 5)[0]
    if not len(rows): return None
    yd = rows[0]
    xs = np.nonzero(m[yd])[0]
    bar = np.zeros((h, w), bool)
    for y in range(yd - 2, yd + 2):
        r = a[y]
        bar[y] = ((r[:, 0] == 0x3f) & (r[:, 1] == 0) & (r[:, 2] == 0)) | m[y]
    bx = np.nonzero(bar[yd - 2:yd + 2].any(0))[0]
    bx = bx[(bx > xs.min() - 16) & (bx < xs.max() + 24)]
    ay = yd + 317
    best, ax = -1, xs.min() + 1
    if ay + 27 <= h:
        for cx in range(xs.min() - 4, xs.min() + 6):
            win = a[ay:ay + 27, cx:cx + 17, 3]
            if win.shape != OVAL.shape or (win[OVAL] > 0).any(): continue
            ring = ndimage.binary_dilation(np.pad(OVAL, 2), iterations=2) & ~np.pad(OVAL, 2)
            ww = a[ay - 2:ay + 29, cx - 2:cx + 19, 3]
            sc = (ww[ring] > 0).sum() if ww.shape == ring.shape else 0
            if sc > best: best, ax = sc, cx
    return dict(yd=yd, bx0=bx.min() - 3, bx1=bx.max() + 4, ax=ax, ay=ay)

def hud_mask(shape, hd):
    h, w = shape
    mk = np.zeros((h + 80, w + 200), bool)  # padded so boxes can run off the crop
    ax, ay = hd['ax'], hd['ay']
    if ay - 40 < h:
        ov = np.zeros_like(mk); ov[ay:ay + 27, ax:ax + 17] = OVAL
        mk |= ndimage.binary_dilation(ov, iterations=1)
        mk[max(ay - 38, 0):ay - 20, ax + 84:ax + 129] = True
        mk[max(ay - 7, 0):ay + 9, ax + 108:ax + 127] = True
    return mk[:h, :w]

def inpaint(a, mk, iters=400):
    """harmonic fill of the masked pixels (colour premultiplied by alpha) from the art round them"""
    if not mk.any(): return a
    ys, xs = np.nonzero(mk)
    y0, y1, x0, x1 = max(ys.min() - 2, 0), ys.max() + 3, max(xs.min() - 2, 0), xs.max() + 3
    sub = a[y0:y1, x0:x1].astype(float)
    m = mk[y0:y1, x0:x1]
    al = sub[..., 3:4] / 255.0
    f = np.concatenate([sub[..., :3] * al, al], 2)
    f[m] = 0
    for _ in range(iters):
        p = np.pad(f, ((1, 1), (1, 1), (0, 0)), mode='edge')
        avg = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4
        f[m] = avg[m]
    out = a.copy()
    alpha = f[..., 3]
    rgb = f[..., :3] / np.maximum(alpha, 1e-6)[..., None]
    reg = out[y0:y1, x0:x1]
    reg[m, :3] = rgb[m].clip(0, 255).astype(np.uint8)
    reg[m, 3] = np.where(alpha[m] >= 0.5, 255, 0)
    return out

def fix_bar(a, hd):
    """the 2+2-row target bar: filled row-wise from the rows just above and below (like fix_dash)"""
    a = a.copy()
    y0, y1 = hd['yd'] - 3, hd['yd'] + 2
    x0, x1 = max(hd['bx0'], 0), min(hd['bx1'], a.shape[1])
    if y0 < 0 or y1 >= a.shape[0]: return a
    top, bot = a[y0, x0:x1].astype(float), a[y1, x0:x1].astype(float)
    for y in range(y0 + 1, y1):
        t = (y - y0) / (y1 - y0)
        row = top * (1 - t) + bot * t
        row[:, 3] = (top[:, 3] if t < 0.5 else bot[:, 3])
        a[y, x0:x1] = row.astype(np.uint8)
    return a

def load_class(cls):
    raw = [np.asarray(Image.open(CUT % (cls, i)).convert('RGBA')) for i in range(NF)]
    # bad captures (a few lead-in frames grabbed from far away): drop, then resample the good run to 26
    area = []
    for a in raw:
        ys, xs = np.nonzero(a[..., 3])
        area.append((xs.max() - xs.min()) * (ys.max() - ys.min()))
    good = [i for i in range(NF) if area[i] >= 0.5 * max(area)]
    src = [good[int(round(k * (len(good) - 1) / (NF - 1)))] for k in range(NF)] if len(good) < NF else list(range(NF))
    hd = hud_anchor(raw[good[len(good) // 2]])
    mk = hud_mask(raw[0].shape[:2], hd) if hd else None
    cache, out = {}, []
    for s in src:
        if s not in cache:
            a = raw[s]
            if hd:
                a = fix_bar(a, hd)
                a = inpaint(a, mk)
            cache[s] = Image.fromarray(a, 'RGBA')
        out.append(cache[s])
    return out, src, hd


# ---- layout ---------------------------------------------------------------------------------------------------------
COLS, ROWS = 4, 3
X0, Y0 = 94, 218
CW, CH, GX, GY = 262, 424, 13, 14
PAD = 10                    # art may run this close to the card's sides
ART_TOP, ART_BASE = 16, 287  # within the card: art box top, shared baseline (feet)

def card_xy(k): return X0 + (k % COLS) * (CW + GX), Y0 + (k // COLS) * (CH + GY)

def wrap(d, text, font, width):
    """one line if it fits, else the two-line split with the most even line lengths (no orphan words)"""
    if d.textlength(text, font=font) <= width: return [text]
    ws = text.split()
    best = min(range(1, len(ws)), key=lambda i: max(d.textlength(' '.join(ws[:i]), font=font),
                                                   d.textlength(' '.join(ws[i:]), font=font)))
    return [' '.join(ws[:best]), ' '.join(ws[best:])]

def spaced(d, xy_c, y, s, font, fill, track=1.6):
    """letter-spaced caps, centred on xy_c"""
    ws = [d.textlength(c, font=font) for c in s]
    tw = sum(ws) + track * (len(s) - 1)
    x = xy_c - tw / 2
    for c, w_ in zip(s, ws):
        d.text((x, y), c, font=font, fill=fill); x += w_ + track

def base():
    im = Image.new('RGBA', (W, H), BG + (255,))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W, 11), fill=RED)
    t = big_text('TIER LOOKS', 6, (246, 152, 14), (246, 226, 118))
    im.alpha_composite(t, (92, 92))
    fm, fl = pop('Medium', 13), pop('Regular', 15)
    for k, (cls, name, col, mon, line) in enumerate(MON):
        cx, cy = card_xy(k)
        d.rounded_rectangle((cx, cy, cx + CW - 1, cy + CH - 1), 10, fill=CARD)
        # a flat tier-colour accent along the card's top edge (flat colour: no gradient to band in the GIF)
        d.rectangle((cx + 12, cy, cx + CW - 13, cy + 2), fill=col)
        # text block, centred: tier name (pixel type, its colour), monster (grey caps), the look
        n = tier_name(name, col)
        bb = ink_box(n)
        im.alpha_composite(n, (cx + (CW - (bb[2] - bb[0])) // 2 - bb[0], cy + ART_BASE + 18))
        spaced(d, cx + CW / 2, cy + ART_BASE + 52, mon, fm, (138, 138, 146))
        for r_, txt in enumerate(wrap(d, line, fl, CW - 36)):
            tw = d.textlength(txt, font=fl)
            d.text((cx + (CW - tw) / 2, cy + ART_BASE + 76 + r_ * 21), txt, font=fl, fill=(186, 186, 194))
    # footer
    ff = pop('Bold', 20)
    s = 'RSQ MONSTERS  ·  RSQ BDXMTIERS'
    w = d.textlength(s, font=ff)
    d.text(((W - w) / 2, H - 92), s, font=ff, fill=(232, 178, 32))
    f2 = pop('Regular', 17)
    s2 = 'RSQ UBQ Series  ·  BD22 + XMVE  ·  QuestZDoom 17.3'
    w2 = d.textlength(s2, font=f2)
    d.text(((W - w2) / 2, H - 60), s2, font=f2, fill=(150, 150, 158))
    return im

def fitted(frames):
    """one scale per monster (no size jitter): its union box over all frames fills the art box, feet on the baseline"""
    a = np.max([np.asarray(f)[..., 3] for f in frames], axis=0)
    ys, xs = np.nonzero(a)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    bw, bh = box[2] - box[0], box[3] - box[1]
    sc = min((CW - 2 * PAD) / bw, (ART_BASE - ART_TOP) / bh)
    out = []
    for f in frames:
        c = f.crop(box)
        size = (max(1, round(bw * sc)), max(1, round(bh * sc)))
        out.append(c.resize(size, Image.NEAREST if sc > 1 else Image.LANCZOS))
    return out, sc, box

def build():
    mons, info = [], []
    for cls, *_ in MON:
        fr, src, hd = load_class(cls)
        fr, sc, box = fitted(fr)
        mons.append(fr); info.append((cls, round(sc, 3), fr[0].size, src[:4], hd and (hd['ax'], hd['ay'])))
    b = base()
    frames = []
    for i in range(NF):
        im = b.copy()
        for k, fr in enumerate(mons):
            cx, cy = card_xy(k)
            m = fr[i]
            im.alpha_composite(m, (cx + (CW - m.width) // 2, cy + ART_BASE - m.height))
        frames.append(im.convert('RGB'))
    return frames, info

def save_gif(frames, path, base_rgb):
    """one shared 255-colour palette, no dithering: the 64 commonest static colours exactly (page, cards, red bar,
    title and type, so the static parts match the PNG), plus 191 colours median-cut from the art boxes of a spread
    of frames.  Static pixels quantize identically in every frame, so each GIF frame only carries the art."""
    b = np.asarray(base_rgb).reshape(-1, 3)
    u, c = np.unique(b, axis=0, return_counts=True)
    fixed = [tuple(int(v) for v in u[i]) for i in np.argsort(-c)[:64]]
    tiles = []
    for i in range(0, NF, 3):
        f = frames[i]
        for k in range(len(MON)):
            cx, cy = card_xy(k)
            tiles.append(f.crop((cx, cy + ART_TOP, cx + CW, cy + ART_BASE + 1)))
    st = Image.new('RGB', (CW * len(tiles), ART_BASE + 1 - ART_TOP))
    for j, t in enumerate(tiles): st.paste(t, (CW * j, 0))
    art = st.quantize(colors=191, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).getpalette()[:191 * 3]
    flat = [v for col in fixed for v in col] + art
    pal = Image.new('P', (1, 1)); pal.putpalette(flat + [0, 0, 0] * (256 - len(flat) // 3))
    q = [f.quantize(colors=255, palette=pal, dither=Image.Dither.NONE) for f in frames]
    q[0].save(path, save_all=True, append_images=q[1:], duration=90, loop=0, optimize=True, disposal=1)
    return q

if __name__ == '__main__':
    frames, info = build()
    for r in info: print(r)
    frames[STILL].save('/tmp/pages/RSQ_BDXM_11_Tier_Looks_v2.png', optimize=True)
    save_gif(frames, '/tmp/pages/RSQ_BDXM_11_Tier_Looks_v2.gif', base().convert('RGB'))
    import os
    print('gif MB', os.path.getsize('/tmp/pages/RSQ_BDXM_11_Tier_Looks_v2.gif') / 1e6)
