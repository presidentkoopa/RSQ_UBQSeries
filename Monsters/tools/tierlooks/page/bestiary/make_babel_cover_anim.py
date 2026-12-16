"""RSQ Babel Bestiary cover, animated (owner 2026-12-16 08:27): "the archvile front and center with a pain elemental and
spider to either side". The BDXM Tier Looks cover's page (RSQ_BDXM_01_Cover_Tier_Looks), the Babel title and footer
from make_babel_cover.py, Project Babel's own frames painted per tier (MonsterRecolour/babel/rsrecolour) with each
tier's look running on them (make_live_tiers.py, the port of Monsters/tools/tierlooks/shaders_src).

Stars: Pain Elemental CYAN | Arch-vile FIREBLU, in front and biggest | Arachnotron RED (the BDXM cover's three tiers,
left to right). The Arch-vile walks, then raises the fire; the Pain Elemental floats, then opens up; the Arachnotron
walks. Below: twelve Babel monsters, one per tier, each in its look.
Run: python3 make_babel_cover_anim.py   (after make_babel_cover.py) -> Monsters/docs/bestiary/RSQ_Babel_01_Cover_Tier_Looks.{png,gif}"""
import os, sys, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '../../../../..'))
sys.path.insert(0, HERE)
os.environ.setdefault('FPS', '9')
import make_live_tiers as LT

ART = os.path.join(REPO, 'MonsterRecolour/babel/rsrecolour')
STATIC = os.path.join(REPO, 'Monsters/docs/bestiary/RSQ_Babel_01_Cover.png')
OUT = os.path.join(REPO, 'Monsters/docs/bestiary/RSQ_Babel_01_Cover_Tier_Looks')
W, H = 1275, 1650
BG = (11, 11, 14)
POP = '/usr/share/fonts/truetype/google-fonts/Poppins-%s.ttf'
def pop(w, s): return ImageFont.truetype(POP % w, s)
NF, MS = 36, 90                                  # the BDXM cover's 90 ms; a pose holds 3 frames (about Doom's tics)

# stars: (sprite, tier, frame per page frame, texel scale, origin x, floor y)
STARS = [
    # owner 08:43: "much more animation in yours than the source": a pose per 3 frames (270 ms), as Doom runs them
    ('PAIN', 'cyan',    'AAABBBCCCAAABBBCCCDDDDEEEEFFFFAAABBB', 4, 262, 1100),    # floats: its origin well off the floor
    ('BSPI', 'red',     'AAABBBCCCDDDEEEFFFAAABBBCCCDDDEEEFFF', 4, 1000, 1196),
    ('VILE', 'fireblu', 'AAAAAAAAGGHHHIIIJJJKKKLLLMMMNNNOOOOO', 6, 637, 1236),    # last: in front of both. Stands, then the fire
]
# strip: one Babel monster per tier, walking (the BDXM cover's choice of monster per tier)
STRIP = [('TROO', 'green', 'ABCD'), ('SARG', 'blue', 'ABCD'), ('BSPI', 'purple', 'ABCDEF'), ('HEAD', 'cyan', 'A'),
         ('PAIN', 'brown', 'ABC'), ('BOS2', 'yellow', 'ABCD'), ('CYBR', 'fireblu', 'ABCD'), ('CPOS', 'gray', 'ABCD'),
         ('SKEL', 'red', 'ABCDEF'), ('FATT', 'abyss', 'ABCDEF'), ('VILE', 'black', 'ABCDEF'), ('POSS', 'white', 'ABCD')]
BABEL_CELL = 11.19                                   # BABEL's cell on the page (make_babel_cover.py)
STRIP_H, STRIP_MAXW, STRIP_FLOOR, STRIP_GAP, CAP_Y = 96, 100, 1420, 14, 1440
# caption colours: the BDXM cover's (make_cover2.py TIERS)
CAP = {'green': (60, 220, 70), 'blue': (60, 120, 255), 'purple': (170, 70, 230), 'cyan': (60, 240, 240), 'brown': (176, 112, 52),
       'yellow': (255, 200, 40), 'fireblu': (40, 160, 220), 'gray': (150, 150, 150), 'red': (230, 40, 40),
       'abyss': (120, 60, 220), 'black': (110, 110, 122), 'white': (255, 255, 255)}


def frame_file(spr, tier, f):
    """the front view (rotation 1, or 0) of frame f, also where it is the mirrored half of a pair (VILEA1D1 for D)"""
    d = os.path.join(ART, tier)
    for n in sorted(os.listdir(d)):
        if not n.startswith(spr): continue
        b = n[:-4]
        if (b[4] == f and b[5] in '01') or (len(b) >= 8 and b[6] == f and b[7] in '01'):
            return os.path.join(d, n)
    raise FileNotFoundError('%s %s %s' % (spr, tier, f))


def grab(path):
    b = open(path, 'rb').read(); i = b.find(b'grAb')
    return struct.unpack('>ii', b[i + 4:i + 12]) if i > 0 else (0, 0)


def canvas(spr, tier, frames):
    """every frame on one native-size canvas, origins aligned: -> {frame: RGBA array}, origin (x, y) in the canvas"""
    ims = {f: (Image.open(frame_file(spr, tier, f)).convert('RGBA'), grab(frame_file(spr, tier, f))) for f in set(frames)}
    x0 = min(-o[0] for im, o in ims.values()); y0 = min(-o[1] for im, o in ims.values())
    x1 = max(im.width - o[0] for im, o in ims.values()); y1 = max(im.height - o[1] for im, o in ims.values())
    out = {}
    for f, (im, o) in ims.items():
        c = Image.new('RGBA', (x1 - x0, y1 - y0), (0, 0, 0, 0)); c.alpha_composite(im, (-o[0] - x0, -o[1] - y0))
        out[f] = np.asarray(c)
    return out, (-x0, -y0)


def looked(a, tier, t):
    """the tier's look on one native frame at time t -> RGBA"""
    m = a[..., 3] > 8
    img = np.zeros(a.shape[:2] + (3,), np.uint8); img[:] = BG; img[m] = a[..., :3][m]
    s = LT.Spr(img, m, (0, m.shape[0], 0, m.shape[1]), tier)
    rgb, drawn = LT.look(s, t)
    o = np.zeros(a.shape, np.uint8)
    o[..., :3] = (np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)
    o[..., 3] = np.where(m & drawn, 255, 0)
    return Image.fromarray(o, 'RGBA')


SHINE = (255, 255, 235)                              # the series' shine (VisualRewards/tools/gen_banners.py)
# the title's words and their cell grids (x0, y0, x1, y1, cell px): BABEL as make_babel_cover.py draws it, BESTIARY
# as the BDXM cover has it (113 x 14 cells over 196..1071)
WORDS = [(201, 237, 1074, 396, None), (196, 414, 1072, 528, 876 / 113)]
SWEEP = 12                                           # frames the glint takes to cross; then the title rests


def glint(a, i):
    """owner 08:43, "the text has no life": a white glint runs across BABEL then BESTIARY, cell by cell, once a loop"""
    if i >= SWEEP: return a
    a = a.copy()
    for k, (x0, y0, x1, y1, cs) in enumerate(WORDS):
        cs = cs or BABEL_CELL
        reg = a[y0:y1, x0:x1].astype(np.float32)
        lit = reg.sum(2) > 120
        yy, xx = np.mgrid[0:y1 - y0, 0:x1 - x0]
        d = (np.floor(xx / cs) + np.floor(yy / cs) * 0.5) * cs   # a leaning band, whole cells
        p = (i / (SWEEP - 1)) * ((x1 - x0) + (y1 - y0) * 0.5 + 6 * cs) - 3 * cs - k * 60
        r = np.abs(d - p) / cs                       # distance from the band's centre, in cells
        amt = np.where(r < 1.6, 0.9, np.where(r < 3.0, 0.45, 0.0))   # hard steps: core, halo (the series' banded shine)
        amt[~lit] = 0
        reg += (np.array(SHINE, np.float32) - reg) * amt[..., None]
        a[y0:y1, x0:x1] = reg.astype(np.uint8)
    return a


def page_base():
    st = np.asarray(Image.open(STATIC).convert('RGB'))
    a = np.empty((H, W, 3), np.uint8); a[:] = BG
    a[:, :, 0] = st[:, 5, 0][:, None]                        # the red bar and the dark-red glow, row for row
    a[:13] = st[:13]
    a[110:560] = st[110:560]                                # RSQ / BABEL / BESTIARY
    a[1520:1600] = st[1520:1600]                            # the footer
    return Image.fromarray(a).convert('RGBA')


def main():
    stars = [(spr, tier, seq, k, ox, fy) + canvas(spr, tier, seq) for spr, tier, seq, k, ox, fy in STARS]
    strip = []
    fc = pop('Medium', 16); d0 = ImageDraw.Draw(Image.new('RGB', (1, 1)))
    for spr, tier, seq in STRIP:
        cv, org = canvas(spr, tier, seq)
        h, w = next(iter(cv.values())).shape[:2]
        sc = min(STRIP_H / h, STRIP_MAXW / w)
        mw = round(w * sc)
        strip.append([spr, tier, seq, cv, sc, mw, max(mw, d0.textlength(tier.upper(), font=fc))])
    tot = sum(s[6] for s in strip) + STRIP_GAP * (len(strip) - 1)
    x = (W - tot) / 2
    for s in strip: s.append(x + s[6] / 2); x += s[6] + STRIP_GAP

    base = page_base()
    d = ImageDraw.Draw(base)
    for spr, tier, seq, cv, sc, mw, sw, cx in strip:
        name = tier.upper(); w = d.textlength(name, font=fc)
        d.text((round(cx - w / 2), CAP_Y), name, font=fc, fill=CAP[tier])

    frames = []
    for i in range(NF):
        t = 10.0 + i * MS / 1000.0
        im = base.copy()
        for spr, tier, seq, k, ox, fy, cv, org in stars:
            m = looked(cv[seq[i]], tier, t)
            m = m.resize((m.width * k, m.height * k), Image.NEAREST)
            im.alpha_composite(m, (round(ox - org[0] * k), round(fy - org[1] * k)))
        for spr, tier, seq, cv, sc, mw, sw, cx in strip:
            m = looked(cv[seq[(i // 3) % len(seq)]], tier, t)
            m = m.resize((max(1, round(m.width * sc)), max(1, round(m.height * sc))), Image.NEAREST if sc > 1 else Image.LANCZOS)
            im.alpha_composite(m, (round(cx - m.width / 2), STRIP_FLOOR - m.height))
        frames.append(glint(np.asarray(im.convert('RGB')), i))
    Image.fromarray(frames[int(os.environ.get('STILL', 17))]).save(OUT + '.png')
    LT.write_gif(frames, OUT + '.gif', MS)
    print(OUT + '.gif', round(os.path.getsize(OUT + '.gif') / 1e6, 2), 'MB')


if __name__ == '__main__':
    main()
