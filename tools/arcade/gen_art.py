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


# ---- THE HOLOGRAM (render 09): zscript/rsqas/hologram.zs.
#   RQH<hue><w><h>  a wall sheet, 8<<w by 8<<h pixels, 4 pixels a room unit: a hot top edge, dim foot and ends
#   RQHB<hue> the projector's light, RQHF<hue> the grid it stands on, RQHS<hue> the sheet of light through it
#   RQHD<c>   a small light: Y monsters, W items, G start, O exit, B R keys
def holo_art():
    import numpy as np
    from PIL import Image
    here = os.path.dirname(os.path.abspath(__file__))
    out = os.path.join(here, '..', '..', 'ArcadeSystems', 'graphics', 'rsqas')
    def save(a, n, ox=None, oy=None):
        f = os.path.join(out, n + '.png')
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA').save(f)
        if ox is None: return
        import struct, zlib                                 # the picture's own middle, where its actor stands (grAb)
        d = open(f, 'rb').read(); c = b'grAb' + struct.pack('>ii', ox, oy)
        open(f, 'wb').write(d[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + d[33:])
    hues = {'G': (40, 255, 120), 'R': (255, 78, 30), 'Y': (255, 176, 40), 'C': (30, 190, 215)}
    for tag, c in hues.items():
        c = np.array(c, float); hot = c + (255 - c) * 0.72
        for wi in range(6):
            for hi in range(4):
                w, h = 8 << wi, 8 << hi
                a = np.zeros((h, w, 4)); a[..., :3] = c
                a[..., 3] = np.linspace(34, 6, h)[:, None]
                a[:, 0, 3] = a[:, -1, 3] = 150
                a[-1, :, 3] = 190
                a[2:4, :, 3] = np.maximum(a[2:4, :, 3], [[110], [60]])
                a[0:2, :, :3] = hot; a[0:2, :, 3] = 255
                save(a, 'RQH%s%d%d' % (tag, wi, hi))
        # the beam: narrow and bright at the foot, wide and gone at the top
        a = np.zeros((64, 128, 4)); a[..., :3] = c
        for y in range(64):
            f = 1 - y / 63.0                                # 1 at the top
            half = 9 + 55 * f
            x = np.abs(np.arange(128) - 63.5)
            a[y, :, 3] = np.clip((half - x) / (half * 0.55), 0, 1) * (150 * (1 - f) + 26)
        save(a, 'RQHB' + tag, 64, 64)
        # the grid, brighter at its middle, gone at its edge
        yy, xx = np.mgrid[0:256, 0:256]; r = np.maximum(np.abs(xx - 127.5), np.abs(yy - 127.5)) / 128
        a = np.zeros((256, 256, 4)); a[..., :3] = c
        a[..., 3] = np.where((xx % 32 < 2) | (yy % 32 < 2), 70, 7) * np.clip(1.25 - r, 0, 1)
        a[(r > .985)] = [*c, 120]
        save(a, 'RQHF' + tag, 128, 128)
        a = np.zeros((256, 256, 4)); a[..., :3] = c; a[..., 3] = 7
        a[r > .975] = [*hot, 85]
        save(a, 'RQHS' + tag, 128, 128)
        # the projector: a pool of light on the pit's floor
        yy2, xx2 = np.mgrid[0:64, 0:64]; r2 = np.hypot(xx2 - 31.5, yy2 - 31.5) / 32
        core = np.clip(1 - r2 * 2.6, 0, 1)[..., None]
        a = np.zeros((64, 64, 4)); a[..., :3] = c + (255 - c) * core * 0.8
        a[..., 3] = 165 * np.clip(1 - r2, 0, 1) ** 1.6
        save(a, 'RQHP' + tag, 32, 32)
    yy, xx = np.mgrid[0:16, 0:16]; r = np.hypot(xx - 7.5, yy - 7.5) / 7.5
    for tag, c in {'Y': (255, 232, 64), 'W': (150, 210, 255), 'G': (80, 255, 130), 'O': (255, 190, 50), 'B': (70, 150, 255), 'R': (255, 50, 60)}.items():
        a = np.zeros((16, 16, 4)); core = np.clip(1.5 - r * 2.2, 0, 1)[..., None]
        a[..., :3] = np.array(c) + (255 - np.array(c)) * core * 0.7
        a[..., 3] = 255 * np.clip(1.35 - r * 1.35, 0, 1)
        save(a, 'RQHD' + tag, 8, 8)
    print('hologram art')

if __name__ == '__main__':
    holo_art()


# ---- THE CONTINUE SCREEN (renders 06 and 47): zscript/rsqas/continue.zs, fallmap.zs.
#   RQHL<c>    flat pieces for lines: Y the way walked, R its end, D a dim line, G a gold one; RQHND a place not taken
#   RQFIRE<nnn>  THE FIRE that climbs while the count runs down: one film, 3 tics a frame. The first FIRE_COUNT frames
#              are the ten seconds of the count, the flames rising all the way; the rest are GAME OVER: they flare up
#              over everything and die down.
#   models/rsqas/sheet.md3  a unit sheet (64 x 64, foot and left end at its origin), for walls at any tilt
FIRE_W, FIRE_H, FIRE_COUNT, FIRE_OVER = 112, 72, 117, 46
def continue_art():
    import struct, numpy as np
    from PIL import Image
    here = os.path.dirname(os.path.abspath(__file__))
    mod = os.path.join(here, '..', '..', 'ArcadeSystems'); out = os.path.join(mod, 'graphics', 'rsqas')
    for n, c in {'RQHLY': (255, 214, 40), 'RQHLR': (255, 50, 30), 'RQHLD': (92, 26, 30), 'RQHLG': (255, 208, 64), 'RQHND': (84, 34, 40),
                 'RQHLW': (235, 245, 255), 'RQHLC': (40, 170, 190), 'RQHLT': (16, 62, 74), 'RQHLN': (56, 255, 124), 'RQHLO': (255, 104, 44)}.items():
        Image.new('RGB', (16, 16), c).save(os.path.join(out, n + '.png'))
    # the route map's tiles (routemap.zs): 200 x 124, a frame and a foot bar. G taken, W on offer, C still to be reached, T passed by
    for n, c, f in (('G', (255, 208, 64), 6), ('W', (240, 248, 255), 6), ('C', (30, 128, 146), 4), ('T', (18, 52, 62), 3)):
        a = np.zeros((124, 200, 4), np.uint8); a[...] = (*[int(v * .05) for v in c], 255)
        a[:f] = a[-f:] = (*c, 255); a[:, :f] = a[:, -f:] = (*c, 255)
        a[-32:] = (*[int(v * {'G': .55, 'W': .36}.get(n, .7)) for v in c], 255); a[-32:-32 + f] = (*c, 255)
        Image.fromarray(a, 'RGBA').save(os.path.join(out, 'RQTF%s.png' % n))
    # its board: near black, a fine grid, a teal rule at its top and round it
    a = np.zeros((220, 304, 4), np.uint8); a[...] = (2, 8, 14, 255)
    a[::16] = (6, 26, 34, 255); a[:, ::16] = (6, 26, 34, 255)
    a[:18] = (8, 40, 50, 255); a[17:19] = (36, 140, 158, 255)
    a[:2] = a[-2:] = (36, 140, 158, 255); a[:, :2] = a[:, -2:] = (36, 140, 158, 255)
    Image.fromarray(a, 'RGBA').save(os.path.join(out, 'RQTBOARD.png'))
    # the dark behind the page: soft at its sides and top, whole at the floor
    yy, xx = np.mgrid[0:40, 0:64]
    soft = np.clip(np.minimum(xx, 63 - xx) / 12.0, 0, 1) * np.clip(yy / 9.0, 0, 1); soft = soft * soft * (3 - 2 * soft)
    bk = np.zeros((40, 64, 4), np.uint8); bk[..., 3] = (soft * 255).astype(np.uint8)
    Image.fromarray(bk, 'RGBA').save(os.path.join(out, 'RQHBACK.png'))
    # the fire: tongues, cut by a slow smoke of noise that streams upward through them
    rng = np.random.default_rng(1998)
    W, H = FIRE_W, FIRE_H
    def field(cx, cy, size=(64, 400)):                      # smooth noise with cells cx by cy dots, asked at any height
        g = rng.random((size[1], size[0]))
        def at(xs, ys):
            fx, fy = xs / cx, ys / cy
            x0, y0 = np.floor(fx).astype(int), np.floor(fy).astype(int); tx, ty = fx - x0, fy - y0
            tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
            v = lambda i, j: g[j % size[1], i % size[0]]
            return (v(x0, y0) * (1 - tx) + v(x0 + 1, y0) * tx) * (1 - ty) + (v(x0, y0 + 1) * (1 - tx) + v(x0 + 1, y0 + 1) * tx) * ty
        return at
    big, mid, fine = field(15, 24), field(7, 11), field(3, 5)
    stops = [(0, (0, 0, 0)), (.12, (40, 4, 6)), (.3, (150, 14, 6)), (.5, (240, 66, 10)), (.7, (255, 150, 26)), (.86, (255, 224, 80)), (1, (255, 252, 214))]
    pal = np.zeros((256, 3))
    for i in range(256):
        v = i / 255
        for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
            if p0 <= v <= p1: pal[i] = np.array(c0) + (np.array(c1) - np.array(c0)) * (v - p0) / (p1 - p0); break
    total = FIRE_COUNT + FIRE_OVER
    def tall(f):                                            # how high the flames stand, in dots, at frame f
        if f < FIRE_COUNT: return 9 + 41 * (f / FIRE_COUNT) ** 1.15
        g = (f - FIRE_COUNT) / FIRE_OVER
        return 50 + 46 * min(1, g / .22) if g < .5 else 96 * max(0, 1 - (g - .5) / .42)
    n = 0
    yy, xx = np.mgrid[0:H, 0:W].astype(float); yy = H - 1 - yy        # 0 at the foot
    for f in range(total):
        want = max(1.0, tall(f)); t = f * 3.0
        w = xx + 2.2 * np.sin(yy / 9.0 + f * .21)                     # they sway
        nz = .56 * big(w, 900 - 0 + yy * .9 - t * 1.0 + 4000) + .30 * mid(w, yy - t * 1.5 + 4000) + .14 * fine(xx, yy - t * 1.9 + 4000)
        h = yy / want
        heat = .98 - h * .95 + (nz - .5) * (0.9 + 1.9 * np.clip(h, 0, 1)) - 1.5 * np.clip(h - .95, 0, 9)
        heat = heat * min(1, want / 6)
        v = np.clip(heat, 0, 1) ** 1.25
        v = np.round(v * 22) / 22                                      # in steps, as the series' art is
        # the two ends of the row of flames thin out, so the sheet has no edge
        ends = np.clip(np.minimum(np.arange(W), np.arange(W)[::-1]) / 14.0, 0, 1)
        v = np.clip(v - (1 - ends) * .8, 0, 1)
        im = Image.fromarray((v * 255).astype(np.uint8), 'P'); im.putpalette(pal.astype(np.uint8).flatten().tolist())
        im.save(os.path.join(out, 'RQFIRE%03d.png' % n)); n += 1
    # the unit sheet
    sys_path = os.path.join(mod, 'models', 'rsqas', 'sheet.md3')
    q = lambda v: struct.pack('<3hH', *[int(round(x * 64)) for x in v], 0)
    pts = [(0, 0, 0), (64, 0, 0), (64, 0, 64), (0, 0, 64)]; uv = [(0, 1), (1, 1), (1, 0), (0, 0)]
    tri = struct.pack('<6i', 0, 1, 2, 0, 2, 3); sh = struct.pack('<64si', b'sheet', 0); st = b''.join(struct.pack('<2f', *u) for u in uv); xyz = b''.join(q(v) for v in pts)
    ot = 108; osh = ot + len(tri); ost = osh + len(sh); ox = ost + len(st); oe = ox + len(xyz)
    surf = struct.pack('<4s64s10i', b'IDP3', b'sheet', 0, 1, 1, 4, 2, ot, osh, ost, ox, oe) + tri + sh + st + xyz
    fr = struct.pack('<10f16s', 0, 0, 0, 64, 0, 64, 0, 0, 0, 91, b'f0')
    open(sys_path, 'wb').write(struct.pack('<4si64s9i', b'IDP3', 15, b'sheet', 0, 1, 0, 1, 0, 108, 108 + len(fr), 108 + len(fr), 108 + len(fr) + len(surf)) + fr + surf)
    # its skins: one block a picture
    a = '// GENERATED by tools/arcade/gen_art.py continue_art: the unit sheet in each size of the hologram\'s wall pictures\n// (hologram.zs) and in each colour of line (fallmap.zs).\n'
    def block(cls, frame, skin):
        return 'Model %s\n{\n\tPath "models/rsqas"\n\tModel 0 "sheet.md3"\n\tPath "graphics/rsqas"\n\tSkin 0 "%s.png"\n\tUSEACTORPITCH\n\tUSEACTORROLL\n\tCORRECTPIXELSTRETCH\n\tNOPERPIXELLIGHTING\n\tDONTCULLBACKFACES\n\tFrameIndex BAL1 %s 0 0\n}\n' % (cls, skin, frame)
    for w in range(6):
        for h in range(4): a += block('RSQAS_TiltWall', chr(65 + w * 4 + h), 'RQHC%d%d' % (w, h))
    for i, c in enumerate('YRDGWCTNO'): a += block('RSQAS_TiltLine', chr(65 + i), 'RQHL' + c)
    md = os.path.join(mod, 'MODELDEF.txt'); t = open(md).read(); mark = '// GENERATED by tools/arcade/gen_art.py continue_art'
    if mark in t: t = t[:t.index(mark)]
    open(md, 'w').write(t.rstrip('\n') + '\n\n' + a)
    print('continue art', n, 'frames of fire')

if __name__ == '__main__':
    continue_art()
