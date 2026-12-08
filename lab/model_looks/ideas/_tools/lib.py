# Mockup kit for the RSQ "model looks" ideas book. Concept art only: nothing here is engine output.
import math, random, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
sys.path.insert(0, os.path.dirname(__file__))
import arcade as A

SRC = '/tmp/modellooks/ideas/_src'
OUT = '/tmp/modellooks/ideas/mockups'
ART = '/tmp/wt_ubq/design/readme_art'
W, H = 960, 540
BG = (13, 12, 19)
GOLD = (255, 205, 80)
FONT = '/usr/share/fonts/truetype/google-fonts/ofl/firasans/FiraSans-%s.ttf'
_fc = {}
def font(size, weight='SemiBold'):
    k = (size, weight)
    if k not in _fc: _fc[k] = ImageFont.truetype(FONT % weight, size)
    return _fc[k]

# the series' tier ladder (RSQ Monsters), with a display colour per tier
TIERS = [('Common', (170, 150, 120)), ('Green', (70, 190, 60)), ('Blue', (60, 110, 235)), ('Purple', (170, 70, 210)),
         ('Cyan', (40, 200, 200)), ('Brown', (150, 95, 50)), ('Yellow', (240, 180, 40)), ('FireBlu', (255, 110, 40)),
         ('Gray', (150, 150, 155)), ('Red', (220, 40, 40)), ('Abyss', (90, 60, 220)), ('Black', (40, 40, 48)),
         ('White', (240, 240, 250))]
TC = {n.lower(): c for n, c in TIERS}

def canvas(col=BG):
    return Image.new('RGBA', (W, H), col + (255,))

def text(im, xy, s, col=(235, 235, 240), size=16, weight='SemiBold', anchor='la', shadow=(0, 0, 0)):
    d = ImageDraw.Draw(im); f = font(size, weight)
    if shadow is not None: d.text((xy[0] + 1, xy[1] + 1), s, font=f, fill=tuple(shadow) + (255,), anchor=anchor)
    d.text(xy, s, font=f, fill=tuple(col) + (255,), anchor=anchor)
    return int(f.getlength(s))

def wrap(im, xy, s, width, col=(215, 215, 225), size=13, weight='Regular', lead=4):
    f = font(size, weight); words = s.split(); line = ''; x, y = xy
    for w_ in words:
        t = (line + ' ' + w_).strip()
        if f.getlength(t) > width and line:
            text(im, (x, y), line, col, size, weight); y += size + lead; line = w_
        else: line = t
    if line: text(im, (x, y), line, col, size, weight); y += size + lead
    return y

def title(im, s, ramp='gold', cell=2, y=10, x=None):
    t = A.rema_text(s, ramp, cell=cell)
    if x is None: x = (W - t.width) // 2
    im.alpha_composite(t, (x, y)); return t.height + y

def stamp(im, note='Drawn in PIL from the series\' own art (README cards, RSQ_BDXMTiers frames). Not engine output.'):
    d = ImageDraw.Draw(im)
    d.rectangle((0, H - 22, W, H), fill=(0, 0, 0, 230))
    d.rectangle((0, H - 22, 148, H), fill=(200, 40, 40, 255))
    text(im, (8, H - 19), 'CONCEPT MOCKUP', (255, 255, 255), 14, 'Bold', shadow=None)
    text(im, (158, H - 18), note, (200, 200, 210), 12, 'Regular', shadow=None)
    # thin frame round the whole picture, the README cards' gold
    for k in range(2): d.rectangle((k, k, W - 1 - k, H - 1 - k), outline=(150, 115, 50, 255))

def box(im, b, col, w=2, fill=None, r=0):
    d = ImageDraw.Draw(im)
    if fill is not None: d.rounded_rectangle(b, r, fill=tuple(fill) + ((255,) if len(fill) == 3 else ()))
    d.rounded_rectangle(b, r, outline=tuple(col) + (255,), width=w)

def sprite(colour, name, k=3):
    im = Image.open(f'{SRC}/{colour}_{name}.png').convert('RGBA')
    return im.resize((im.width * k, im.height * k), Image.NEAREST)

def alpha_of(im): return np.array(im)[:, :, 3].astype(np.float32) / 255.0

def pad(im, p):
    o = Image.new('RGBA', (im.width + 2 * p, im.height + 2 * p), (0, 0, 0, 0)); o.alpha_composite(im, (p, p)); return o

def silhouette(im, col, a=1.0):
    m = (alpha_of(im) > 0.5).astype(np.float32) * a
    arr = np.zeros((im.height, im.width, 4), np.uint8); arr[..., :3] = col; arr[..., 3] = (m * 255).astype(np.uint8)
    return Image.fromarray(arr, 'RGBA')

def dilate(im, r):
    m = Image.fromarray(((alpha_of(im) > 0.5) * 255).astype(np.uint8), 'L')
    return m.filter(ImageFilter.MaxFilter(2 * r + 1))

def outline(im, col, r=3):
    """Inverted-hull look for a sprite: a solid shell r px bigger than the body, drawn under it."""
    p = pad(im, r + 2); m = dilate(p, r)
    shell = Image.new('RGBA', p.size, tuple(col) + (0,)); shell.putalpha(m)
    shell.alpha_composite(p); return shell, r + 2

def glow(im, col, r=10, strength=1.0, grow=2):
    p = pad(im, r * 3); m = dilate(p, grow).filter(ImageFilter.GaussianBlur(r))
    a = np.clip(np.array(m).astype(np.float32) * strength, 0, 255).astype(np.uint8)
    g = Image.new('RGBA', p.size, tuple(col) + (0,)); g.putalpha(Image.fromarray(a, 'L'))
    return g, r * 3

def add(base, layer, xy):
    """Additive blend of layer (premultiplied by its alpha) onto base at xy."""
    b = np.array(base).astype(np.float32); l = np.array(layer).astype(np.float32)
    x, y = xy; h, w = l.shape[:2]
    x0, y0 = max(0, x), max(0, y); x1, y1 = min(base.width, x + w), min(base.height, y + h)
    if x1 <= x0 or y1 <= y0: return base
    ls = l[y0 - y:y1 - y, x0 - x:x1 - x]; a = ls[..., 3:4] / 255.0
    b[y0:y1, x0:x1, :3] = np.clip(b[y0:y1, x0:x1, :3] + ls[..., :3] * a, 0, 255)
    return Image.fromarray(b.astype(np.uint8), 'RGBA')

def tint(im, col, t):
    """Mix the colour toward col by t, alpha kept (a Doom translation / stencil-ish flash)."""
    a = np.array(im).astype(np.float32); a[..., :3] = a[..., :3] * (1 - t) + np.array(col, np.float32) * t
    return Image.fromarray(a.astype(np.uint8), 'RGBA')

def grade(im, sat=1.0, mul=(1, 1, 1), lift=0.0, gamma=1.0, contrast=1.0):
    a = np.array(im).astype(np.float32) / 255.0; rgb = a[..., :3]
    l = (rgb @ np.array([0.2126, 0.7152, 0.0722]))[..., None]
    rgb = l + (rgb - l) * sat
    rgb = (rgb - 0.5) * contrast + 0.5
    rgb = rgb * np.array(mul) + lift
    rgb = np.clip(rgb, 0, 1) ** gamma
    a[..., :3] = rgb
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA')

def noise(w, h, scale=6, seed=1):
    rng = np.random.default_rng(seed)
    small = rng.random((h // scale + 2, w // scale + 2)).astype(np.float32)
    im = Image.fromarray((small * 255).astype(np.uint8), 'L').resize((w + scale * 2, h + scale * 2), Image.BICUBIC)
    n = np.array(im).astype(np.float32)[:h, :w] / 255.0
    fine = rng.random((h, w)).astype(np.float32)
    return np.clip(0.8 * n + 0.2 * fine, 0, 1)

def dissolve(im, t, edge=(255, 140, 40), seed=3, ew=0.07):
    a = np.array(im).astype(np.float32); n = noise(im.width, im.height, 5, seed)
    alive = n > t; rim = (n > t) & (n < t + ew)
    a[..., 3] = np.where(alive, a[..., 3], 0)
    a[rim, :3] = np.array(edge, np.float32) * 0.6 + a[rim, :3] * 0.4 + 60
    a = np.clip(a, 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA'), rim

def screen(name, crop=6):
    im = Image.open(f'{ART}/screens/{name}').convert('RGBA')
    return im.crop((crop, crop, im.width - crop, im.height - crop))

def fit(im, w, h):
    """Cover-crop to w x h."""
    s = max(w / im.width, h / im.height); im = im.resize((int(im.width * s + 0.5), int(im.height * s + 0.5)), Image.LANCZOS)
    x = (im.width - w) // 2; y = (im.height - h) // 2; return im.crop((x, y, x + w, y + h))

def key_gun(path):
    """Cut a gun picture out of an armoury card: flood the card's flat background from the edges."""
    im = Image.open(path).convert('RGBA'); a = np.array(im).astype(np.int32)
    bg = a[2, 2, :3]; d = np.abs(a[..., :3] - bg).sum(-1) < 14
    h, w = d.shape; seen = np.zeros_like(d); st = [(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0, h - 1)]
    while st:
        y, x = st.pop()
        if seen[y, x] or not d[y, x]: continue
        seen[y, x] = True
        for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= yy < h and 0 <= xx < w and not seen[yy, xx] and d[yy, xx]: st.append((yy, xx))
    a[seen, 3] = 0
    out = Image.fromarray(a.astype(np.uint8), 'RGBA'); return out.crop(out.getbbox())

def star(im, c, r, col, a=255, n=4):
    d = ImageDraw.Draw(im); x, y = c
    for k in range(n):
        ang = math.pi * k / n * 2 / 2
        dx, dy = math.cos(ang) * r, math.sin(ang) * r
        d.line((x - dx, y - dy, x + dx, y + dy), fill=tuple(col) + (a,), width=1)
    d.ellipse((x - 1.5, y - 1.5, x + 1.5, y + 1.5), fill=tuple(col) + (a,))

def arrow(im, a, b, col=(255, 255, 255), w=2):
    d = ImageDraw.Draw(im); d.line((a, b), fill=tuple(col) + (255,), width=w)
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    for s in (2.6, -2.6):
        d.line((b, (b[0] + 9 * math.cos(ang + s), b[1] + 9 * math.sin(ang + s))), fill=tuple(col) + (255,), width=w)

def chip(im, xy, s, col, size=12):
    f = font(size, 'Bold'); w = int(f.getlength(s)) + 12; x, y = xy
    d = ImageDraw.Draw(im); d.rounded_rectangle((x, y, x + w, y + size + 8), 4, fill=tuple(col) + (255,))
    lum = 0.3 * col[0] + 0.59 * col[1] + 0.11 * col[2]
    d.text((x + 6, y + 3), s, font=f, fill=(0, 0, 0, 255) if lum > 140 else (255, 255, 255, 255))
    return w

def save(im, name):
    p = f'{OUT}/{name}'; im.convert('RGB').save(p, optimize=True); print('wrote', p, im.size)

def floor_bg(w, h, top=(16, 12, 24), bot=(60, 14, 18), grid=(120, 30, 30), horizon=0.55):
    im = Image.new('RGBA', (w, h)); a = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        t = y / max(1, h - 1); a[y, :, :3] = [int(top[i] + (bot[i] - top[i]) * t) for i in range(3)]
    a[..., 3] = 255; im = Image.fromarray(a, 'RGBA'); d = ImageDraw.Draw(im)
    hy = int(h * horizon); d.line((0, hy, w, hy), fill=grid + (255,))
    for k in range(-12, 13):
        d.line((w / 2 + k * 18, hy, w / 2 + k * 140, h), fill=grid + (110,))
    for k in range(1, 9):
        yy = hy + (h - hy) * (k / 8) ** 1.8; d.line((0, yy, w, yy), fill=grid + (110,))
    return im

def ring(im, c, rx, ry, col, wdt=3, blur=3, alpha=255):
    l = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(l)
    d.ellipse((c[0] - rx, c[1] - ry, c[0] + rx, c[1] + ry), outline=tuple(col) + (alpha,), width=wdt)
    g = l.filter(ImageFilter.GaussianBlur(blur)); im = add(im, g, (0, 0)); im = add(im, l, (0, 0)); return im

def shimmer(im, pos, width=14, col=(255, 240, 190), k=0.5, strength=1.0):
    a = np.array(im).astype(np.float32); h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]; d = xx + k * yy - pos
    band = np.exp(-(d / width) ** 2) * strength
    band2 = np.exp(-((d - width * 2.2) / (width * 0.35)) ** 2) * strength * 0.7
    b = (band + band2)[..., None] * (a[..., 3:4] / 255.0)
    a[..., :3] = np.clip(a[..., :3] + np.array(col, np.float32) * b, 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA')
