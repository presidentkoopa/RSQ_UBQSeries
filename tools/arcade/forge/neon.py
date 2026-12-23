"""TOOL ONLY. DOOM ARCADE's print for the forged furniture: black glass, the room's honeycomb, neon, and the thirteen monster tiers (RSQ Monsters'
own ladder; the art is pk3/RSQ_BabelTiers_<Tier>.pk3's). Owner 2026-12-23 00:12: "use our colored monster tiers to decorate that table, let's DOOM ARCADE
it up. think about the room it's going to be in"."""
import io, math, os, zipfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
TIERS = [('Common', (214, 178, 128)), ('Green', (92, 242, 60)), ('Blue', (62, 124, 255)), ('Purple', (208, 66, 255)), ('Cyan', (70, 236, 255)), ('Brown', (190, 112, 50)), ('Yellow', (255, 196, 32)),
         ('FireBlu', (255, 106, 24)), ('Gray', (176, 178, 190)), ('Red', (255, 40, 30)), ('Abyss', (116, 66, 255)), ('Black', (226, 30, 122)), ('White', (255, 246, 222))]
TIER = dict(TIERS); VIOLET, RED, GREEN, CYAN = (150, 112, 255), (255, 52, 26), (32, 255, 110), (60, 226, 255); GROUND = (9, 7, 17)


def art(tier, name):
    z = zipfile.ZipFile(os.path.join(REPO, 'pk3', 'RSQ_BabelTiers_%s.pk3' % tier)); f = [i for i in z.namelist() if i.rsplit('/', 1)[-1].split('.')[0] in (name, name + 'D1', name + 'C1')]
    im = Image.open(io.BytesIO(z.read(f[0]))).convert('RGBA'); return im.crop(im.getbbox())


class Glass:
    """A sheet of black glass, px to a unit; light is added to it."""
    def __init__(s, w, h, px, ground=GROUND, comb=2.3, combcol=(34, 25, 66)):
        s.px, s.w, s.h = px, int(round(w * px)), int(round(h * px)); s.a = np.zeros((s.h, s.w, 3), np.float32) + np.array(ground, np.float32)
        if comb:                                    # the honeycomb of the room's floor
            yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32) / (px * comb); q = xx * 2 / 3; r = yy / math.sqrt(3) - xx / 3; X, Z = q, r; Y = -X - Z; rx, ry, rz = np.round(X), np.round(Y), np.round(Z)
            dx, dy, dz = abs(rx - X), abs(ry - Y), abs(rz - Z); a = (dx > dy) & (dx > dz); b = ~a & (dy > dz); rx = np.where(a, -ry - rz, rx); rz = np.where(~a & ~b, -rx - ry, rz)
            u, v = xx - 1.5 * rx, yy - math.sqrt(3) * (rz + rx / 2); d = math.sqrt(3) / 2 - np.maximum(abs(v), abs(v) / 2 + abs(u) * math.sqrt(3) / 2)
            s.a += np.clip(1 - np.abs(d) * comb * px / 1.6, 0, 1)[..., None] * np.array(combcol, np.float32) + (np.random.RandomState(4).rand(int(rx.max() - rx.min()) + 2, int(rz.max() - rz.min()) + 2)[(rx - rx.min()).astype(int), (rz - rz.min()).astype(int)] ** 4)[..., None] * np.array((10, 7, 22), np.float32)

    def neon(s, draw, col, wide=.34, glow=1.1, core=.75):
        """draw(d, X, Y, w): the shape on a mask. A tube: its colour, a pale core, a glow round it. col may be a picture the size of the sheet."""
        m = Image.new('L', (s.w, s.h)); d = ImageDraw.Draw(m); X = lambda v: v * s.px; draw(d, X, X, max(1, int(wide * s.px))); t = np.asarray(m, np.float32) / 255
        k = 4; sm = m.resize((s.w // k, s.h // k), Image.BOX); g = np.asarray(sm.filter(ImageFilter.GaussianBlur(glow * s.px / k)).resize((s.w, s.h), Image.BILINEAR), np.float32) / 255; g2 = np.asarray(sm.filter(ImageFilter.GaussianBlur(glow * .33 * s.px / k)).resize((s.w, s.h), Image.BILINEAR), np.float32) / 255
        c = np.asarray(col, np.float32); c = c if c.ndim == 3 else c[None, None]; e = np.asarray(m.filter(ImageFilter.GaussianBlur(max(.6, wide * s.px * .22))), np.float32) / 255; hot = np.clip(e * 1.6 - .75, 0, 1) * core
        s.a = s.a * (1 - t[..., None]) + (c * (1 - hot[..., None]) + 255 * hot[..., None]) * t[..., None] + c * (.85 * g + .60 * g2)[..., None] * (1 - t[..., None])

    def glow(s, x, y, rx, ry, col, much=1.):
        yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32); s.a += (np.exp(-((xx / s.px - x) / rx) ** 2 - ((yy / s.px - y) / ry) ** 2) * much)[..., None] * np.array(col, np.float32)

    def stand(s, im, x, foot, w, h, turn=0, rim=None):
        """a sprite, pixel for pixel, its foot's middle there, as big as fits; rim: a glow of its colour round it"""
        k = min(w / im.width, h / im.height) * s.px; j = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.NEAREST); j = j.rotate(turn, expand=True); W, H = j.size
        px, py = int(x * s.px - W / 2), int(foot * s.px - (H if not turn else H / 2)); F = Image.new('RGBA', (s.w, s.h)); F.paste(j, (px, py)); a = np.asarray(F.getchannel('A'), np.float32) / 255
        if rim is not None: g = np.asarray(F.getchannel('A').resize((s.w // 4, s.h // 4)).filter(ImageFilter.GaussianBlur(.35 * s.px / 4)).resize((s.w, s.h), Image.BILINEAR), np.float32) / 255; s.a += (g * .75)[..., None] * np.array(rim, np.float32)
        s.a = s.a * (1 - a[..., None]) + np.asarray(F)[..., :3].astype(np.float32) * a[..., None]

    def lay(s, im, x, y):
        s.a = np.clip(s.a, 0, 255); F = Image.new('RGBA', (s.w, s.h)); F.paste(im, (int(x * s.px - im.width / 2), int(y * s.px - im.height / 2))); a = np.asarray(F.getchannel('A'), np.float32)[..., None] / 255; s.a = s.a * (1 - a) + np.asarray(F)[..., :3].astype(np.float32) * a

    def done(s): return np.clip(s.a, 0, 255) / 255


def ladder(n, vertical=False):              # the thirteen colours running into each other, n long
    c = np.array([t[1] for t in TIERS], np.float32); t = np.linspace(0, len(c) - 1, n); i = np.minimum(t.astype(int), len(c) - 2); f = np.clip((t - i - .3) / .4, 0, 1)[:, None]; return c[i] * (1 - f) + c[i + 1] * f


PARADE = ['POSSA1', 'SPOSA1', 'TROOA1', 'SARGA1', 'CPOSA1', 'SKELA1', 'BOS2A1', 'HEADA1', 'FATTA1', 'BOSSA1', 'PAINA1', 'VILEA1', 'CYBRA1']


def parade(w, h, px=40, ground=.80):
    """a bay a tier, its monster standing in its light, weakest to toughest"""
    g = Glass(w, h, px, comb=1.5, combcol=(26, 19, 52)); b = w / len(TIERS); foot = h * ground + .35
    for i, (t, c) in enumerate(TIERS):
        x = (i + .5) * b; c2 = (62, 124, 255) if t == 'FireBlu' else c; g.glow(x - b * .2, foot, b * .34, h * .62, c, .42); g.glow(x + b * .2, foot, b * .34, h * .62, c2, .42)
    lad = np.broadcast_to(ladder(g.w)[None], (g.h, g.w, 3))
    g.neon(lambda d, X, Y, q: d.line((0, Y(h * ground + .55), g.w, Y(h * ground + .55)), fill=255, width=q), lad, .30, .9); g.neon(lambda d, X, Y, q: d.line((0, Y(h * .955), g.w, Y(h * .955)), fill=255, width=q), VIOLET, .16, .5)
    for i, ((t, c), n) in enumerate(zip(TIERS, PARADE)): im = art(t, n); g.stand(im, (i + .5) * b, foot, b * 1.04, h * ground - .35 if n not in ('HEADA1', 'PAINA1') else h * .62, rim=c)
    return g.done()


def wheel(g, x, y, r0, r1, gap=2.2):        # the thirteen as a ring
    for i, (t, c) in enumerate(TIERS):
        a0, a1 = -90 + i * 360 / 13 + gap, -90 + (i + 1) * 360 / 13 - gap; g.neon(lambda d, X, Y, q: d.arc((X(x - r1), Y(y - r1), X(x + r1), Y(y + r1)), a0, a1, fill=255, width=int((r1 - r0) * g.px)), c, .3, .8, .35)


def star(g, x, y, r, col=RED):
    P = [(x + r * math.cos(math.radians(-90 + i * 144)), y + r * math.sin(math.radians(-90 + i * 144))) for i in range(5)]
    g.neon(lambda d, X, Y, q: (d.line([(X(a), Y(b)) for a, b in P + P[:2]], fill=255, width=q, joint='curve'), d.ellipse((X(x - r), Y(y - r), X(x + r), Y(y + r)), outline=255, width=q)), col, .26, .9)
