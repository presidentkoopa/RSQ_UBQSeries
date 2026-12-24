#!/usr/bin/env python3
"""THE STAFF ROLL'S PICTURES, for zscript/rsqas/staffroll.zs. The list is ArcadeSystems/STAFFROLL.txt; run this again when a monster
or a color not used there before is wanted.

  graphics/rsqas/roll/<sprite>_<color>/<k><F>.png   the monsters: k f walking toward us, s walking to our left, t the turn between
                                                    the two, d hurt and dying, r an Arch-vile's raised arms; F the sprite's frame
  graphics/rsqas/roll/band_<color>.png              a band: dark at its top, colored toward the bright line at its foot
  graphics/rsqas/roll/word_<color>/nnn.png          the small colored letters
  graphics/rsqas/roll/title_nn.png, title_glow.png  the title's letters and the light behind them
  graphics/rsqas/RQCW039.png, RQCW095.png           two letters the white alphabet did not have: ' and _

The monsters are RSQ Babel Tiers' own recolored frames (pk3/RSQ_BabelTiers_<Color>.pk3: Babel by datanon, colors by the series), reduced
to 64 colors to stay small, their feet put on the origin. The bands, the title and the letters are drawn the way
design/arcade_systems/art_scripts (c7.py staff()) drew the picture the owner chose (2026-12-22 09:10).

    python3 tools/arcade/staffroll.py
"""
import glob, io, os, re, shutil, struct, sys, zipfile, zlib
import numpy as np
from PIL import Image, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..'); MOD = os.path.join(ROOT, 'ArcadeSystems')
OUT = os.path.join(MOD, 'graphics', 'rsqas', 'roll')
TC = {'Green': 0x58d838, 'Blue': 0x3878f8, 'Purple': 0xb848e0, 'Cyan': 0x30d0c8, 'Brown': 0xc07848, 'Yellow': 0xffb820, 'FireBlu': 0xff6820,
      'Gray': 0xa0a4a0, 'Red': 0xff3020, 'Abyss': 0x9070ff, 'White': 0xf0f4ff}         # art_scripts/mon.py's, Abyss and Brown lighter to be seen


def rgb(h): return np.array([h >> 16, (h >> 8) & 255, h & 255], float)


def table():
    """the credits [(what, [names], monster, color, [files])] and the monsters {name: (sprite, walk, hurt, die, stands, sound)}"""
    cred, mon = [], {}
    for line in open(os.path.join(MOD, 'STAFFROLL.txt'), encoding='utf8'):
        if not line.strip() or line.startswith('//'): continue
        f = [x.strip() for x in line.split('|')]
        if f[0] == 'monster': mon[f[1]] = tuple(f[2:])
        else: cred.append((f[0], [n.strip() for n in f[1].split(',')], f[2], f[3], [s.strip() for s in f[4].split(',')]))
    return cred, mon


def save(im, path, off=None, colors=0):
    if colors: im = im.quantize(colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    b = io.BytesIO(); im.save(b, 'PNG', optimize=True); b = b.getvalue()
    if off:                                                                     # the sprite's offsets, right behind the header
        c = b'grAb' + struct.pack('>ii', *off)
        b = b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:]
    os.makedirs(os.path.dirname(path), exist_ok=True); open(path, 'wb').write(b)
    return len(b)


def monsters(cred, mon):
    need = {}
    for _, _, m, c, _ in cred:
        s, walk, hurt, die, _, _ = mon[m]
        need.setdefault((s, c), set()).update([('f', f, 1) for f in walk] + [('s', f, 3) for f in walk] + [('t', walk[0], 2)] + [('d', f, 1) for f in hurt + die])
    need[('VILE', 'White')].update(('r', f, 1) for f in 'GHIJKLMNOP')            # the finale: he raises the dead
    total = n = 0
    for (s, c), want in sorted(need.items()):
        z = zipfile.ZipFile(os.path.join(ROOT, 'pk3', 'RSQ_BabelTiers_%s.pk3' % c)); have = {}
        for name in z.namelist():
            q = re.search(r'/(%s)([A-Z])([0-8])(?:([A-Z])([0-8]))?\.png$' % s, name)
            if not q: continue
            _, f, r, f2, r2 = q.groups(); have.setdefault((f, int(r)), (name, False))
            if f2: have.setdefault((f2, int(r2)), (name, True))
        pics = {}
        for k, f, r in want:
            name, flip = have.get((f, r)) or have[(f, 0)]
            raw = z.read(name); im = Image.open(io.BytesIO(raw)).convert('RGBA')
            i = raw.find(b'grAb'); ox, oy = struct.unpack('>ii', raw[i + 4:i + 12]) if i > 0 else (im.width // 2, im.height)
            if flip: im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT); ox = im.width - ox
            a = np.asarray(im).copy(); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); a[a[..., 3] == 0] = 0
            pics[(k, f)] = (Image.fromarray(a, 'RGBA'), ox, oy)
        foot = sorted(p.height - oy for (k, _), (p, _, oy) in pics.items() if k == 'f')
        foot = foot[len(foot) // 2]
        for (k, f), (im, ox, oy) in pics.items():
            total += save(im, os.path.join(OUT, '%s_%s' % (s.lower(), c.lower()), '%s%s.png' % (k, f.lower())), (ox, oy + foot), 64); n += 1
    print('monsters: %d of them, %d pictures, %d KB' % (len(need), n, total // 1024))


def alphabet():
    src = open(os.path.join(ROOT, 'design', 'arcade_systems', 'art_scripts', 'kit.py')).read()
    return {c: np.array([[ch == '1' for ch in r] for r in s.split()], bool) for c, s in re.findall(r"^g\(['\"](.)['\"],'([01 ]+)'\)", src, re.M)}


def epx(m):
    a = np.pad(m, 1); p = a[1:-1, 1:-1]; u = a[:-2, 1:-1]; d = a[2:, 1:-1]; l = a[1:-1, :-2]; r = a[1:-1, 2:]
    o = np.zeros((m.shape[0] * 2, m.shape[1] * 2), bool)
    o[0::2, 0::2] = np.where((l == u) & (l != d) & (u != r), u, p); o[0::2, 1::2] = np.where((u == r) & (u != l) & (r != d), r, p)
    o[1::2, 0::2] = np.where((d == l) & (d != r) & (l != u), l, p); o[1::2, 1::2] = np.where((r == d) & (r != u) & (d != l), d, p)
    return o


def grow(m, t):
    p = np.pad(m, t); o = np.zeros_like(p)
    for dy in range(-t, t + 1):
        for dx in range(-t, t + 1): o |= np.roll(np.roll(p, dy, 0), dx, 1)
    return p, o


def dots(px):
    """DoDonPachi by Patrick H. Lauke (CC BY 3.0; design/fonts/dodonpachi): the owner's pick for these letters (2026-12-24 18:24). 7 x 7 dots a letter, px pixels a dot. What it has not (_) stays the old one's"""
    from PIL import ImageDraw, ImageFont
    old = alphabet(); f = ImageFont.truetype(os.path.join(ROOT, 'design', 'fonts', 'dodonpachi', 'dodonpachi.otf'), 8 * px); have = f.font.getsize; out = {}
    from fontTools.ttLib import TTFont
    cmap = TTFont(os.path.join(ROOT, 'design', 'fonts', 'dodonpachi', 'dodonpachi.otf')).getBestCmap()
    top = f.getbbox('H')[1]
    for ch in set(old) | set("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'-.,!?&"):
        if ord(ch) not in cmap: out[ch] = np.kron(old[ch], np.ones((px, px), bool)); continue
        im = Image.new('L', (8 * px, 8 * px)); ImageDraw.Draw(im).text((0, -top), ch, font=f, fill=255); out[ch] = np.asarray(im)[:7 * px, :7 * px] > 127
    return out


def letters(cred):
    G = alphabet(); D = dots(2); D4 = dots(4)

    def small(ch, col, path):
        p, edge = grow(D[ch], 1); a = np.zeros(p.shape + (4,), np.uint8); a[edge] = (12, 6, 10, 255); a[p, :3] = col; a[p, 3] = 255
        save(Image.fromarray(a, 'RGBA'), path)
    chars = sorted(k for k in G if k.isupper() or k.isdigit() or k in "'_-.,!")
    for ch in chars: small(ch, (255, 255, 255), os.path.join(OUT, 'word_plain', '%03d.png' % ord(ch)))
    for c, h in TC.items():
        for ch in chars: small(ch, (rgb(h) * .65 + 255 * .35).astype(int), os.path.join(OUT, 'word_' + c.lower(), '%03d.png' % ord(ch)))
        # a band: 88 rows of it, its line, and the line's light running out under it
        a = np.zeros((100, 4, 3)); k = rgb(h)
        for y in range(100):
            if y < 87: v = k * (.03 + .27 * y / 86) + k * .22 * max(0, 1 - (86 - y) / 14.0) ** 2
            elif y < 91: v = k * .75 + 255 * .25
            else: v = k * .34 * (1 - (y - 91) / 9.0) ** 2
            a[y] = np.minimum(v, 255)
        save(Image.fromarray(a.astype(np.uint8), 'RGB'), os.path.join(OUT, 'band_%s.png' % c.lower()))
    bad = [ch for w, ns, _, _, _ in cred for ch in (w + ''.join(ns)).upper() if ch != ' ' and ch not in G]
    if bad: sys.exit('no letter for: ' + ''.join(sorted(set(bad))))
    # the title, as art_scripts/world.py pix(): four bands of color, a violet outline, a shadow; one picture a letter, 40 x 40 with 6 round it
    T = 'STAFF ROLL'; cols = [rgb(h) for h in (0xffffff, 0xffe860, 0xff9820, 0xff4828)]; W = 32 * len(T) + 80; full = np.zeros((120, W, 3), np.uint8)
    for i, ch in enumerate(T):
        if ch == ' ': continue
        m = np.pad(D4[ch], 6); _, o = grow(m, 2); o = o[2:-2, 2:-2]; sh = np.roll(np.roll(o, 3, 0), 3, 1)
        a = np.zeros(m.shape + (4,), np.uint8); a[sh] = (0, 0, 0, 255); a[o] = (0x4a, 0x1c, 0x70, 255)
        for y in range(28): a[y + 6][m[y + 6]] = (255, 190, 40, 255)            # (one gold: the light that climbs through it is the shader's)
        save(Image.fromarray(a, 'RGBA'), os.path.join(OUT, 'title_%02d.png' % i))
        # ...and the letter as a block going round, 13 steps to half a turn (the other half is the same, mirrored): owner 2026-12-24 18:30
        g = D4[ch]; xs = np.arange(28) - 13.5; DEEP = 9
        for st in range(1, 24):
            th = np.pi * 2 * st / 24; b = np.zeros((40, 40, 4), np.uint8)
            for d in sorted(range(DEEP), key=lambda q: (q - (DEEP - 1) / 2) * np.cos(th)):
                face = d == (DEEP - 1 if np.cos(th) > 0 else 0)
                for c in range(28):
                    if not g[:, c].any(): continue
                    u = xs[c] * np.cos(th) + (d - (DEEP - 1) / 2) * np.sin(th); w = max(1, int(np.ceil(abs(np.cos(th)))))
                    u0 = int(round(19.5 + u)); ys = np.nonzero(g[:, c])[0] + 6
                    for q in range(w):
                        if 0 <= u0 + q < 40: b[ys, u0 + q] = (255, 190, 40, 255) if face else (112, 26, 14, 255)
            save(Image.fromarray(b, 'RGBA'), os.path.join(OUT, 'title_%02d_%02d.png' % (i, st)))
        x = 40 + 32 * i; full[46:74, x:x + 28][m[6:34, 6:34]] = a[6:34, 6:34, :3][m[6:34, 6:34]]
    glow = Image.fromarray(full, 'RGB').filter(ImageFilter.GaussianBlur(9)); glow = Image.fromarray((np.asarray(glow) * .55).astype(np.uint8))
    names = sorted(os.path.relpath(f, MOD).replace(os.sep, '/') for f in glob.glob(os.path.join(OUT, 'word_*', '*.png')) + glob.glob(os.path.join(OUT, 'title_[0-9]*.png')))
    open(os.path.join(MOD, 'GLDEFS.roll'), 'w').write('// Written by tools/arcade/staffroll.py: the staff roll\'s letters, bands of light climbing through them\n' + ''.join('HardwareShader Texture "%s" { Shader "shaders/rsqas/letters.fp" }\n' % n for n in names))
    save(glow.crop((0, 28, W, 92)).resize((W // 2, 32)), os.path.join(OUT, 'title_glow.png'))


if __name__ == '__main__':
    cred, mon = table()
    if '--letters' in sys.argv: letters(cred); sys.exit()          # the letters alone: no monsters, no zips
    shutil.rmtree(OUT, ignore_errors=True)
    monsters(cred, mon); letters(cred)
    size = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(OUT) for f in fs); n = sum(len(fs) for _, _, fs in os.walk(OUT))
    print('%d credits, %d people named; %d files, %d KB' % (len(cred), len(set(n for c in cred for n in c[1])), n, size // 1024))
