"""RSQ BDXM Bestiary page: TIER LOOKS (still PNG + animated WEBP), from the rig cut-outs in /tmp/cut."""
import sys, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, '/home/claude/presidentkoopa/rsq_ubqseries/design/mockups/fonts')
sys.argv = ['x']
import make_font_sheets as M

BIG, _ = M.fon2(open('/tmp/page/zbigfont.lmp', 'rb').read())
W, H = 1275, 1650
BG = (11, 11, 14)
RED = (200, 32, 42)
POP = '/usr/share/fonts/truetype/google-fonts/Poppins-%s.ttf'
def pop(w, s): return ImageFont.truetype(POP % w, s)

TIERS = [  # name, colour, card line (from the Tier Looks tooltips)
    ('GREEN', (60, 220, 70), 'Acid drips run down the body.'),
    ('BLUE', (60, 120, 255), 'Jagged arcs, a crackling outline.'),
    ('PURPLE', (170, 70, 230), 'Plasma veins, a pulse running up.'),
    ('CYAN', (60, 240, 240), 'Ice creeps over it and glints.'),
    ('BROWN', (176, 112, 52), 'A green heartbeat rim, a healing ring.'),
    ('YELLOW', (255, 200, 40), 'Flames lick up the legs.'),
    ('FIREBLU', (40, 160, 220), 'Twin flame: blue one side, red the other.'),
    ('GRAY', (150, 150, 150), 'Gritty stone skin, dark cracks.'),
    ('RED', (230, 40, 40), 'A two-thump heartbeat pumps red light.'),
    ('ABYSS', (120, 60, 220), 'Violet scanlines, stars in the dark.'),
    ('BLACK', (110, 110, 122), 'A smoky rim, slow ember veins.'),
    ('WHITE', (255, 255, 255), 'A pulsing rim, a sweeping glint.'),
]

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
        t = y / (h - 1)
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

def fix_dash(a):
    # the rig's one-pixel aim line across the screen centre (crop row 176): filled from the rows round it
    a = a.copy()
    y0, y1, x0, x1 = 174, 179, 196, 240
    for y in range(y0 + 1, y1):
        t = (y - y0) / (y1 - y0)
        a[y, x0:x1] = (a[y0, x0:x1] * (1 - t) + a[y1, x0:x1] * t).astype(a.dtype)
        a[y, x0:x1, 3] = np.maximum(a[y0, x0:x1, 3], a[y1, x0:x1, 3])
    return a

def cut(s, i):
    a = np.asarray(Image.open('/tmp/cut/t%02d_%02d.png' % (s, i)).convert('RGBA'))
    return Image.fromarray(fix_dash(a), 'RGBA')

def base():
    im = Image.new('RGBA', (W, H), BG + (255,))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W, 11), fill=RED)
    t = big_text('TIER LOOKS', 6, (246, 152, 14), (246, 226, 118))
    im.alpha_composite(t, (92, 92))
    # cards: 4 columns x 3 rows
    return im

COLS, ROWS = 4, 3
X0, Y0, CW, CH = 92, 262, 272, 410
def place(im, frame):
    d = ImageDraw.Draw(im)
    fl = pop('Regular', 16)
    for k, (name, col, line) in enumerate(TIERS):
        cx, cy = X0 + (k % COLS) * CW, Y0 + (k // COLS) * CH
        # card ground and a soft floor glow in the tier colour
        d.rounded_rectangle((cx + 4, cy, cx + CW - 12, cy + CH - 16), 10, fill=(17, 17, 21))
        m = cut(k + 1, frame)
        sc = 0.64
        m = m.resize((int(m.width * sc), int(m.height * sc)), Image.LANCZOS)
        mx = cx + (CW - 8 - m.width) // 2
        my = cy + 6
        im.alpha_composite(m, (mx, my))
        n = tier_name(name, col)
        im.alpha_composite(n, (cx + 18, cy + CH - 98))
        # the line, wrapped to the card
        words, rows, cur = line.split(), [], ''
        for w_ in words:
            t_ = (cur + ' ' + w_).strip()
            if d.textlength(t_, font=fl) > CW - 44: rows.append(cur); cur = w_
            else: cur = t_
        rows.append(cur)
        for r_, txt in enumerate(rows): d.text((cx + 18, cy + CH - 66 + r_ * 22), txt, font=fl, fill=(178, 178, 186))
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

if __name__ == '__main__':
    frames = []
    n = len(glob.glob('/tmp/cut/t01_*.png'))
    b = base()
    for i in range(n):
        frames.append(place(b.copy(), i).convert('RGB'))
    frames[10].save('/tmp/page/RSQ_BDXM_11_Tier_Looks.png')
    frames[0].save('/tmp/page/RSQ_BDXM_11_Tier_Looks.webp', save_all=True, append_images=frames[1:], duration=66, loop=0, quality=88, method=4)
    print('ok', n)
