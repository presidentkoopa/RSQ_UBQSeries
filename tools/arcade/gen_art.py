# TOOL ONLY. Writes RSQ Arcade Systems' own small art:
#   ArcadeSystems/graphics/rsqas/RQA<c>nnn.png   the series' Score Small letters (Visual Rewards' QWSWnnn, the letters the
#                                                Tutorial's boards are drawn in) in four colours: W white, G green, R red,
#                                                Y gold. The room's signs are made of them, a letter an actor.
#   ArcadeSystems/textures/rsqas/RQACnn.png      flat colours for the colour lines: 00 white, 01 green, 02 red, 03 gold, 04 to 09 the title stair's six, 10 black (the lanes' dark)
#   ArcadeSystems/textures/rsqas/RQABRD.png      a board (640 x 320, 4 pixels a map unit: 160 x 80): black, a white frame
#   ArcadeSystems/textures/rsqas/RQABHD.png      the narrow middle board (240 x 320: 60 x 80)
#   python3 tools/arcade/gen_art.py
import glob
import os

from PIL import Image, ImageDraw

HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
MOD = os.path.join(HUB, 'ArcadeSystems')
COLOURS = {'W': (255, 255, 255), 'G': (64, 255, 128), 'R': (255, 96, 48), 'Y': (255, 208, 64)}
FLAT = {0: (255, 255, 255), 1: (64, 255, 128), 2: (255, 96, 48), 3: (255, 208, 64),
        # the title stair's six: red, orange, yellow, green, blue, violet
        10: (0, 0, 0), 4: (255, 56, 80), 5: (255, 144, 40), 6: (255, 224, 56), 7: (72, 255, 120), 8: (64, 176, 255), 9: (168, 96, 255)}


def tinted(g, rgb):
    px = g.load()
    out = Image.new('RGBA', g.size)
    op = out.load()
    for y in range(g.size[1]):
        for x in range(g.size[0]):
            r, gg, b, a = px[x, y]
            l = min(1.0, max(r, gg, b) / 255.0 * 1.35)
            op[x, y] = (int(rgb[0] * l), int(rgb[1] * l), int(rgb[2] * l), a)
    return out


def board(w, h):
    im = Image.new('RGB', (w, h), (10, 8, 14))
    d = ImageDraw.Draw(im)
    d.rectangle((6, 6, w - 7, h - 7), outline=(240, 240, 240), width=4)
    return im


def main():
    gdir = os.path.join(MOD, 'graphics', 'rsqas')
    tdir = os.path.join(MOD, 'textures', 'rsqas')
    os.makedirs(gdir, exist_ok=True)
    os.makedirs(tdir, exist_ok=True)
    n = 0
    for f in sorted(glob.glob(os.path.join(HUB, 'VisualRewards', 'pk3', 'graphics', 'rsqvrwf', 'QWSW*.png'))):
        code = os.path.basename(f)[4:7]
        g = Image.open(f).convert('RGBA')
        for c, rgb in COLOURS.items():
            tinted(g, rgb).save(os.path.join(gdir, 'RQA%s%s.png' % (c, code)))
            n += 1
    for c, rgb in COLOURS.items():      # the cursor: a solid block, letter 127
        Image.new('RGBA', (18, 28), rgb + (255,)).save(os.path.join(gdir, 'RQA%s127.png' % c))
    for k, rgb in FLAT.items():
        Image.new('RGB', (64, 16), rgb).save(os.path.join(tdir, 'RQAC%02d.png' % k))
    board(640, 320).save(os.path.join(tdir, 'RQABRD.png'))
    board(240, 320).save(os.path.join(tdir, 'RQABHD.png'))
    print('wrote', n, 'letters,', len(FLAT), 'colours, 2 boards')


if __name__ == '__main__':
    main()


# ---- THE THIN LETTERS (the title screen): design/arcade_systems/art_scripts/thin.py's strokes as one texture a letter.
# graphics/rsqas/RQTBnnn.png (big: the game's name) and RQTSnnn.png (small: every other line), nnn the ASCII code.
# White; the menu colours them as it draws (DTA_Color). The advance is in THIN below and in mainmenu.zs.
THIN = {'B': (5.8, 3, 7), 'S': (2.6, 2, 5)}
def thin_letters():
    import importlib.util, numpy as np
    from PIL import Image
    here = os.path.dirname(os.path.abspath(__file__))
    spec = importlib.util.spec_from_file_location('thin', os.path.join(here, '..', '..', 'design', 'arcade_systems', 'art_scripts', 'thin.py'))
    thin = importlib.util.module_from_spec(spec); spec.loader.exec_module(thin)
    out = os.path.join(here, '..', '..', 'ArcadeSystems', 'graphics', 'rsqas')
    n = 0
    for tag, (k, t, sp) in THIN.items():
        for ch in thin.G:
            m = thin.glyph(ch, k, t)
            a = np.zeros(m.shape + (4,), np.uint8); a[m] = 255
            Image.fromarray(a, 'RGBA').save(os.path.join(out, 'RQT%s%03d.png' % (tag, ord(ch)))); n += 1
    print('thin letters', n)

if __name__ == '__main__':
    thin_letters()


# ---- THE BOOT MARK (render 54): the coin going into the cartridge. graphics/rsqas/RQABOOT.png, drawn 4x and shrunk.
def boot_mark():
    from PIL import Image, ImageDraw
    here = os.path.dirname(os.path.abspath(__file__))
    S = 4; W, H = 368 * S, 256 * S
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    cx, cy, r = 112 * S, 128 * S, 108 * S
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 144, 24, 255))
    r2 = 84 * S; d.ellipse((cx - r2, cy - r2, cx + r2, cy + r2), outline=(255, 196, 88, 255), width=10 * S)
    d.rectangle((104 * S, 0, 120 * S, H), fill=(0, 0, 0, 0))                          # the gap between coin and cartridge
    d.rectangle((120 * S, 0, 368 * S, H), fill=(34, 22, 92, 255))
    d.rectangle((306 * S, 40 * S, 322 * S, 216 * S), fill=(255, 144, 24, 255))
    im.resize((368, 256), Image.LANCZOS).save(os.path.join(here, '..', '..', 'ArcadeSystems', 'graphics', 'rsqas', 'RQABOOT.png'))
    print('boot mark')

if __name__ == '__main__':
    boot_mark()



# ---- THE CHUNKY LETTERS (the renders' own alphabet: design/arcade_systems/art_scripts/kit.py, 7 x 7 dots a letter).
# The owner's renders are the look (2026-12-21 21:43); the thin letters are only for the screens his renders use them on.
#   RQCGnnn  the big ones: 4 x, corners smoothed as kit.py does, pale yellow falling through orange to red, a dark edge
#   RQCWnnn / RQCAnnn / RQCRnnn / RQCYnnn  the small ones (2 x): white, amber, red, yellow, a dark edge
#   RQC7n    the countdown's seven-segment figures 0..9, red on dark red (kit.py seg7)
#   RQCHAZ   the hazard tape's edge: yellow and red slanted stripes
def chunky():
    import re, numpy as np
    from PIL import Image
    here = os.path.dirname(os.path.abspath(__file__))
    src = open(os.path.join(here, '..', '..', 'design', 'arcade_systems', 'art_scripts', 'kit.py')).read()
    G = {c: np.array([[ch == '1' for ch in r] for r in s.split()], bool) for c, s in re.findall(r"^g\('(.)','([01 ]+)'\)", src, re.M)}
    out = os.path.join(here, '..', '..', 'ArcadeSystems', 'graphics', 'rsqas')
    def epx(m):
        a = np.pad(m, 1); p = a[1:-1, 1:-1]; u = a[:-2, 1:-1]; d = a[2:, 1:-1]; l = a[1:-1, :-2]; r = a[1:-1, 2:]
        o = np.zeros((m.shape[0] * 2, m.shape[1] * 2), bool)
        o[0::2, 0::2] = np.where((l == u) & (l != d) & (u != r), u, p); o[0::2, 1::2] = np.where((u == r) & (u != l) & (r != d), r, p)
        o[1::2, 0::2] = np.where((d == l) & (d != r) & (l != u), l, p); o[1::2, 1::2] = np.where((r == d) & (r != u) & (d != l), d, p)
        return o
    def grow(m, t):
        p = np.pad(m, t); o = np.zeros_like(p)
        for dy in range(-t, t + 1):
            for dx in range(-t, t + 1):
                o |= np.roll(np.roll(p, dy, 0), dx, 1)
        return p, o
    def ramp(h, stops):
        o = np.zeros((h, 3))
        for i, y in enumerate(np.linspace(0, 1, h)):
            for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
                if p0 <= y <= p1:
                    o[i] = np.array(c0) + (np.array(c1) - np.array(c0)) * ((y - p0) / max(p1 - p0, 1e-6)); break
        return o
    n = 0
    for ch, m in G.items():
        if ch in ' #_' or ord(ch) > 126: continue
        big = epx(epx(m)); p, edge = grow(big, 2)
        a = np.zeros(p.shape + (4,), np.uint8); a[edge] = (40, 6, 10, 255)
        r = ramp(p.shape[0], [(0, (255, 244, 170)), (.3, (255, 208, 64)), (.62, (255, 128, 28)), (1, (232, 44, 24))])
        a[p, :3] = np.repeat(r[:, None, :], p.shape[1], 1)[p]; a[p, 3] = 255
        Image.fromarray(a, 'RGBA').save(os.path.join(out, 'RQCG%03d.png' % ord(ch)))
        sm = epx(m); p, edge = grow(sm, 1)
        for tag, col in (('W', (255, 255, 255)), ('A', (255, 176, 48)), ('R', (255, 72, 48)), ('Y', (255, 232, 64))):
            a = np.zeros(p.shape + (4,), np.uint8); a[edge] = (24, 6, 10, 255); a[p] = col + (255,)
            Image.fromarray(a, 'RGBA').save(os.path.join(out, 'RQC%s%03d.png' % (tag, ord(ch))))
        n += 5
    S = {'0': 'abcdef', '1': 'bc', '2': 'abged', '3': 'abgcd', '4': 'fgbc', '5': 'afgcd', '6': 'afgedc', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg'}
    s = 40; t = 8; w = h = s
    R = {'a': (t, 0, w - 2 * t, t), 'g': (t, h, w - 2 * t, t), 'd': (t, 2 * h, w - 2 * t, t), 'f': (0, t, t, h - t), 'b': (w - t, t, t, h - t), 'e': (0, h + t, t, h - t), 'c': (w - t, h + t, t, h - t)}
    for dg, on in S.items():
        a = np.zeros((2 * h + t, w, 4), np.uint8)
        for k, (x, y, ww, hh) in R.items():
            a[y:y + hh, x:x + ww] = (255, 42, 26, 255) if k in on else (58, 8, 8, 255)
        Image.fromarray(a, 'RGBA').save(os.path.join(out, 'RQC7%s.png' % dg))
    hz = np.zeros((8, 256, 4), np.uint8)
    for y in range(8):
        for x in range(256):
            hz[y, x] = (255, 224, 48, 255) if ((x + y) // 8) % 2 == 0 else (232, 40, 24, 255)
    Image.fromarray(hz, 'RGBA').save(os.path.join(out, 'RQCHAZ.png'))
    print('chunky letters', n, 'keys', ''.join(sorted(k for k in G if 32 < ord(k) < 127)))

if __name__ == '__main__':
    chunky()


# ---- THE BIG BOSS CARD (render 13): the name's letters in six hues (RQCH..RQCM nnn: red, orange, yellow, green, cyan,
# violet, each pale at the top and deep at the foot, a dark edge), and the sunburst behind the monster (RQCSUN).
def bigboss_art():
    import re, math, numpy as np
    from PIL import Image
    here = os.path.dirname(os.path.abspath(__file__))
    src = open(os.path.join(here, '..', '..', 'design', 'arcade_systems', 'art_scripts', 'kit.py')).read()
    G = {c: np.array([[ch == '1' for ch in r] for r in s.split()], bool) for c, s in re.findall(r"^g\('(.)','([01 ]+)'\)", src, re.M)}
    out = os.path.join(here, '..', '..', 'ArcadeSystems', 'graphics', 'rsqas')
    def epx(m):
        a = np.pad(m, 1); p = a[1:-1, 1:-1]; u = a[:-2, 1:-1]; d = a[2:, 1:-1]; l = a[1:-1, :-2]; r = a[1:-1, 2:]
        o = np.zeros((m.shape[0] * 2, m.shape[1] * 2), bool)
        o[0::2, 0::2] = np.where((l == u) & (l != d) & (u != r), u, p); o[0::2, 1::2] = np.where((u == r) & (u != l) & (r != d), r, p)
        o[1::2, 0::2] = np.where((d == l) & (d != r) & (l != u), l, p); o[1::2, 1::2] = np.where((r == d) & (r != u) & (d != l), d, p)
        return o
    hues = {'H': (255, 64, 56), 'I': (255, 144, 32), 'J': (255, 224, 56), 'K': (88, 224, 88), 'L': (64, 208, 240), 'M': (176, 112, 255)}
    for ch, m in G.items():
        if ch in ' #_' or ord(ch) > 126: continue
        big = epx(epx(m)); p = np.pad(big, 2); edge = np.zeros_like(p)
        for dy in range(-2, 3):
            for dx in range(-2, 3): edge |= np.roll(np.roll(p, dy, 0), dx, 1)
        t = np.linspace(0, 1, p.shape[0])[:, None, None]
        for tag, c in hues.items():
            c = np.array(c, float); col = np.where(t < .35, 255 + (c - 255) * (t / .35), c * (1 - .45 * (t - .35) / .65))
            a = np.zeros(p.shape + (4,), np.uint8); a[edge] = (20, 8, 24, 255)
            a[p, :3] = np.broadcast_to(col, p.shape + (3,))[p]; a[p, 3] = 255
            Image.fromarray(a, 'RGBA').save(os.path.join(out, 'RQC%s%03d.png' % (tag, ord(ch))))
    W, H = 256, 160; a = np.zeros((H, W, 4), np.uint8); cx, cy = W / 2, H * 0.62
    for y in range(H):
        for x in range(W):
            k = int((math.degrees(math.atan2(y - cy, x - cx)) + 360) / 15) % 2
            d = min(1.0, math.hypot(x - cx, y - cy) / 150)
            c = (255, 176 - 60 * d, 40) if k else (40, 96 + 60 * (1 - d), 216)
            a[y, x] = (int(c[0]), int(c[1]), int(c[2]), 255)
    a[H - 30:, :, :3] = (a[H - 30:, :, :3] * 0.55).astype(np.uint8)        # the floor under him
    a[:2] = a[-2:] = (255, 224, 48, 255)
    Image.fromarray(a, 'RGBA').save(os.path.join(out, 'RQCSUN.png'))
    print('big boss art')

if __name__ == '__main__':
    bigboss_art()
