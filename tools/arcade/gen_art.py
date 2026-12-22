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


# ---- THE TITLE'S BACKDROP (render 53's left half): one wall texture, violet at the top falling to orange. textures/rsqas/RQATBK.png
def backdrop():
    from PIL import Image
    import numpy as np
    here = os.path.dirname(os.path.abspath(__file__))
    top, mid, low = np.array([70, 44, 150.]), np.array([150, 70, 170.]), np.array([255, 150, 50.])
    t = np.linspace(0, 1, 256)[:, None]
    g = np.where(t < 0.55, top + (mid - top) * (t / 0.55), mid + (low - mid) * ((t - 0.55) / 0.45))
    Image.fromarray(np.repeat(g[:, None, :], 64, 1).astype('uint8'), 'RGB').save(os.path.join(here, '..', '..', 'ArcadeSystems', 'textures', 'rsqas', 'RQATBK.png'))
    print('backdrop')

if __name__ == '__main__':
    backdrop()
