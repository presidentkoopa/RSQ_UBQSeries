#!/usr/bin/env python3
# arcade.py: the kit for the game branches' README art.
# (A copy of the series' README kit, RS_ZelDOOM tools/readme_art/arcade.py, as RS_BrutalWolf and BD22 VR Reloaded carry
# it. Here make_weaponset_art.py uses its boxes and labels; the page headings stay readme_art_lib.py's.)
#
# The heading lettering is the REMA main page's own (docs/readme/head_*.gif on main), measured from those files:
#   - a letter is 12 cells tall and 14 wide (I is 6, M N W are 16), one cell = 3 px in a heading, 6 px in a title;
#   - a bright stroke (4 cells wide upright, 2 tall lying) inside a one-cell dark rim, then a black outline one cell wide;
#   - the top six rows take one colour ramp and the bottom six a lighter one;
#   - a cell that touches the rim on its left, right or underside is dim, the rest are lit;
#   - ten frames: four slanted ones straightening up (50 ms), five upright ones blinking gold / colour (110 ms),
#     then the colour held for 4.3 s. Nothing moves while it is held.
# The twenty letters the main page uses are its own shapes, read out of those files. The rest (C J K Q X Z, the
# digits, & and marks) are built here on the same 3 x 5 block plan.
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFont

INK = (8, 8, 10)
# '#' bright, 'o' rim, '.' open
REMA = {
 'A': "oooooooooooooo|o############o|o############o|o####oooo####o|o####oooo####o|o############o|o############o|o####oooo####o|o####o..o####o|o####o..o####o|o####o..o####o|oooooo..oooooo",
 'B': "oooooooooooooo|o############o|o############o|ooooooooo####o|ooooooooo####o|o###########oo|o###########oo|o####oooo####o|o####oooo####o|o############o|o############o|oooooooooooooo",
 'D': "oooooooooooooo|o############o|o############o|ooooooooo####o|oooooo..o####o|o####o..o####o|o####o..o####o|o####o..o####o|o####oooo####o|o############o|o############o|oooooooooooooo",
 'E': "oooooooooooooo|o############o|o############o|o####ooooooooo|o####ooooooooo|o############o|o############o|o####ooooooooo|o####ooooooooo|o############o|o############o|oooooooooooooo",
 'F': "oooooooooooooo|o############o|o############o|o####ooooooooo|o####ooooo....|o########o....|o########o....|o####ooooo....|o####o........|o####o........|o####o........|oooooo........",
 'G': "oooooooooooooo|o############o|o############o|o####ooooooooo|o####o........|o####o..oooooo|o####o..o####o|o####o..o####o|o####oooo####o|o############o|o############o|oooooooooooooo",
 'H': "oooooo..oooooo|o####o..o####o|o####o..o####o|o####o..o####o|o####oooo####o|o############o|o############o|o####oooo####o|o####o..o####o|o####o..o####o|o####o..o####o|oooooo..oooooo",
 'I': "oooooo|o####o|o####o|o####o|o####o|o####o|o####o|o####o|o####o|o####o|o####o|oooooo",
 'L': "oooooo........|o####o........|o####o........|o####o........|o####o........|o####o........|o####o........|o####o........|o####ooooooooo|o############o|o############o|oooooooooooooo",
 'M': "ooooo......ooooo|o####o....o####o|o#####o..o#####o|o######oo######o|o##############o|o##############o|o##############o|o####o####o####o|o####oo##oo####o|o####o.oo.o####o|o####o....o####o|oooooo....oooooo",
 'N': "ooooo.....oooooo|o####o....o####o|o#####o...o####o|o######o..o####o|o#######o.o####o|o########oo####o|o#########o####o|o####o#########o|o####oo########o|o####o.o#######o|o####o..o######o|oooooo...ooooooo",
 'O': "oooooooooooooo|o############o|o############o|o####oooo####o|o####o..o####o|o####o..o####o|o####o..o####o|o####o..o####o|o####oooo####o|o############o|o############o|oooooooooooooo",
 'P': "oooooooooooooo|o############o|o############o|ooooooooo####o|ooooooooo####o|o############o|o############o|o####ooooooooo|o####o........|o####o........|o####o........|oooooo........",
 'R': "oooooooooooooo|o############o|o############o|ooooooooo####o|ooooooooo####o|o###########o.|o###########o.|o####oooo####o|o####o..o####o|o####o..o####o|o####o..o####o|oooooo..oooooo",
 'S': "oooooooooooooo|o############o|o############o|o####ooooooooo|o####ooooooooo|o############o|o############o|ooooooooo####o|ooooooooo####o|o############o|o############o|oooooooooooooo",
 'T': "oooooooooooooo|o############o|o############o|ooooo####ooooo|....o####o....|....o####o....|....o####o....|....o####o....|....o####o....|....o####o....|....o####o....|....oooooo....",
 'U': "oooooo..oooooo|o####o..o####o|o####o..o####o|o####o..o####o|o####o..o####o|o####o..o####o|o####o..o####o|o####o..o####o|o####oooo####o|o############o|o############o|oooooooooooooo",
 'V': "oooooo..oooooo|o####o..o####o|o####o..o####o|.o###oooo###o.|.o####oo####o.|..o###oo###o..|..o########o..|...o######o...|...o######o...|....o####o....|....o####o....|....oooooo....",
 'W': "ooooo......ooooo|o###o......o###o|o###o..oo..o###o|o###o.o##o.o###o|o###oo####oo###o|o###o######o###o|o##############o|o##############o|o######oo######o|o#####o..o#####o|o####o....o####o|ooooo......ooooo",
 'Y': "oooo......oooo|o###o....o###o|o####o..o####o|.o####oo####o.|..o########o..|...o######o...|....o####o....|....o####o....|....o####o....|....o####o....|....o####o....|....oooooo....",
}
# block plans: 5 rows of blocks, a block = 4 cells wide and 2 tall
BLOCKS = {
 'C': "###|#..|#..|#..|###", 'J': "..#|..#|..#|#.#|###", 'Q': "###|#.#|#.#|###|..#",
 '0': "###|#.#|#.#|#.#|###", '1': "##|.#|.#|.#|.#", '2': "###|..#|###|#..|###", '3': "###|..#|###|..#|###",
 '4': "#.#|#.#|###|..#|..#", '5': "###|#..|###|..#|###", '6': "###|#..|###|#.#|###", '7': "###|..#|..#|..#|..#",
 '8': "###|#.#|###|#.#|###", '9': "###|#.#|###|..#|###",
 '-': "..|..|##|..|..", '+': ".#.|.#.|###|.#.|.#.", ':': ".|#|.|#|.", '.': ".|.|.|.|#",
 '!': "#|#|#|.|#", "'": "#|#|.|.|.", '?': "###|..#|.##|...|.#.",
}
# drawn cell by cell where blocks are too coarse
CELLS = {
 'K': "..............|.####....####.|.####...####..|.####..####...|.####.####....|.########.....|.########.....|.####.####....|.####..####...|.####...####..|.####....####.|..............",
 'X': "..............|.####....####.|.####....####.|..####..####..|...########...|....######....|....######....|...########...|..####..####..|.####....####.|.####....####.|..............",
 'Z': "..............|.############.|.############.|........####..|.......####...|.....####.....|....####......|..####........|.####.........|.############.|.############.|..............",
 '&': "................|..########......|..########......|..###..###......|..###..###......|...######...###.|..#######..###..|.###..########..|.###...######...|.##############.|..#######..####.|................",
}
SPACE = 9                                                   # cells between words (main page: 10 between fills)

def _from_blocks(plan):
    rows = plan.split('|'); nb = len(rows[0]); w = 4 * nb + 2
    s = np.zeros((12, w), bool)
    for by, r in enumerate(rows):
        for bx, c in enumerate(r):
            if c == '#': s[1 + 2 * by:3 + 2 * by, 1 + 4 * bx:5 + 4 * bx] = True
    return s, _rim(s)

def _rim(s):
    h, w = s.shape; rim = np.zeros_like(s)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ys, ye = max(0, dy), min(h, h + dy); xs, xe = max(0, dx), min(w, w + dx)
            rim[ys:ye, xs:xe] |= s[ys - dy:ye - dy, xs - dx:xe - dx]
    return rim & ~s

def glyph_cells(ch):
    """-> (bright, rim): two bool arrays [12, w]."""
    ch = ch.upper()
    if ch in REMA:
        rows = REMA[ch].split('|'); a = np.array([list(r) for r in rows]); return a == '#', a == 'o'
    if ch in CELLS:
        b = np.array([list(r) for r in CELLS[ch].split('|')]) == '#'; return b, _rim(b)
    return _from_blocks(BLOCKS.get(ch, BLOCKS['?']))

def text_cells(text):
    bs, rs = [], []
    for k, ch in enumerate(text):
        if ch == ' ':
            bs.append(np.zeros((12, SPACE), bool)); rs.append(np.zeros((12, SPACE), bool)); continue
        b, r = glyph_cells(ch)
        if bs: bs.append(np.zeros((12, 1), bool)); rs.append(np.zeros((12, 1), bool))
        bs.append(b); rs.append(r)
    return np.concatenate(bs, 1), np.concatenate(rs, 1)

# colour ramps measured from the main page's headings: (top half, bottom half), each darkest (the rim) first
RAMPS = {
 'gold':   ([(171, 148, 80), (191, 165, 90), (200, 173, 94), (214, 184, 101), (235, 203, 110), (255, 230, 125)],
            [(171, 171, 154), (189, 189, 170), (197, 197, 177), (212, 212, 191), (224, 224, 201), (251, 251, 233)]),
 'teal':   ([(13, 107, 127), (14, 120, 142), (16, 129, 154), (17, 140, 166), (19, 154, 183), (21, 171, 203)],
            [(100, 168, 171), (108, 181, 185), (111, 186, 190), (116, 193, 197), (126, 210, 214), (135, 226, 231), (152, 249, 251)]),
 'green':  ([(26, 114, 40), (30, 128, 45), (32, 139, 49), (35, 152, 53), (37, 159, 56), (42, 179, 63)],
            [(114, 171, 74), (129, 193, 83), (133, 200, 86), (146, 220, 94), (159, 239, 103), (179, 255, 116)]),
 'orange': ([(171, 74, 13), (195, 84, 15), (212, 91, 16), (225, 96, 17), (239, 103, 18), (255, 117, 21)],
            [(171, 141, 60), (187, 154, 66), (193, 159, 68), (204, 168, 72), (228, 187, 80), (245, 201, 86), (255, 219, 94)]),
 'purple': ([(87, 33, 141), (95, 37, 155), (100, 38, 162), (111, 42, 180), (119, 46, 193), (132, 51, 213)],
            [(148, 100, 171), (158, 108, 184), (164, 111, 190), (167, 114, 193), (173, 118, 200), (185, 126, 214), (214, 146, 244)]),
 'amber':  ([(161, 100, 13), (183, 115, 15), (202, 126, 16), (215, 134, 17), (230, 144, 19), (254, 160, 21)],
            [(171, 158, 80), (189, 175, 88), (193, 179, 91), (205, 190, 97), (222, 206, 104), (241, 222, 113), (255, 246, 125)]),
 'red':    ([(127, 13, 13), (140, 14, 14), (144, 15, 15), (156, 16, 16), (172, 17, 17), (187, 19, 19), (204, 21, 21)],
            [(171, 80, 60), (187, 88, 66), (193, 91, 68), (206, 97, 73), (228, 107, 80), (253, 124, 93)]),
 'blue':   ([(26, 60, 154), (30, 68, 175), (33, 75, 191), (35, 78, 202), (37, 84, 216), (42, 96, 245)],
            [(87, 127, 171), (95, 139, 188), (98, 144, 193), (102, 149, 200), (111, 162, 218), (122, 179, 240), (137, 200, 255)]),
 'lime':   ([(80, 134, 13), (90, 151, 15), (97, 162, 16), (107, 178, 17), (128, 214, 21)],
            [(154, 171, 80), (166, 185, 86), (174, 193, 91), (180, 200, 94), (192, 213, 100), (209, 232, 108), (236, 252, 123)]),
 'grey':   ([(64, 67, 75), (73, 76, 86), (80, 83, 93), (85, 88, 99), (88, 92, 103), (99, 103, 116)],
            [(161, 162, 166), (177, 178, 183), (182, 184, 188), (194, 196, 201), (213, 215, 220), (246, 248, 251)]),
}

def _levels(bright, seed):
    """Per bright cell, 0..1: how lit it is. Dim where it touches the rim on its left, right or underside."""
    h, w = bright.shape; rnd = random.Random(seed); lv = np.zeros((h, w), np.float32)
    g = lambda y, x: 0 <= y < h and 0 <= x < w and bright[y, x]
    for y in range(h):
        for x in range(w):
            if not bright[y, x]: continue
            L, R, U, D = not g(y, x - 1), not g(y, x + 1), not g(y - 1, x), not g(y + 1, x); r = rnd.random()
            if L or D: lv[y, x] = 0.0 if r < 0.72 else 0.25
            elif R: lv[y, x] = 0.25 if r < 0.6 else 0.5 if r < 0.85 else 0.0
            elif U: lv[y, x] = 1.0 if r < 0.42 else 0.75 if r < 0.74 else 0.5 if r < 0.9 else 0.25
            else: lv[y, x] = 0.75 if r < 0.55 else 1.0 if r < 0.9 else 0.5
    return lv

def rema_text(text, ramp='gold', cell=3, seed=1, pad=None):
    """One upright picture of `text` in the main page's lettering. RGBA, the outline included."""
    bright, rim = text_cells(text); h, w = bright.shape; lv = _levels(bright, seed)
    top, bot = RAMPS[ramp] if isinstance(ramp, str) else ramp
    cells = np.zeros((h, w, 3), np.uint8)
    for y in range(h):
        rp = top if y < 6 else bot; br = rp[1:]
        for x in range(w):
            if rim[y, x]: cells[y, x] = rp[0]
            elif bright[y, x]: cells[y, x] = br[int(round(lv[y, x] * (len(br) - 1)))]
    fill = np.kron(bright | rim, np.ones((cell, cell), bool)); col = np.kron(cells, np.ones((cell, cell, 1), np.uint8))
    pad = cell if pad is None else pad; H, W = fill.shape[0] + 2 * pad, fill.shape[1] + 2 * pad
    a = np.zeros((H, W), bool); a[pad:pad + fill.shape[0], pad:pad + fill.shape[1]] = fill
    o = a.copy()
    for dy in range(-cell, cell + 1):                         # the outline: one cell, square corners
        for dx in range(-cell, cell + 1):
            ys, ye = max(0, dy), min(H, H + dy); xs, xe = max(0, dx), min(W, W + dx)
            o[ys:ye, xs:xe] |= a[ys - dy:ye - dy, xs - dx:xe - dx]
    out = np.zeros((H, W, 4), np.uint8); out[o] = INK + (255,)
    out[pad:pad + fill.shape[0], pad:pad + fill.shape[1]][fill] = np.dstack([col, np.full(col.shape[:2], 255, np.uint8)])[fill]
    return Image.fromarray(out, 'RGBA')

def slant(im, k):
    """Push the top row k px to the right, the bottom row none, whole pixels (the main page's lean)."""
    if k <= 0: return im
    a = np.array(im); H, W = a.shape[:2]; out = np.zeros((H, W + k, 4), np.uint8)
    for y in range(H):
        dx = int(round(k * (H - 1 - y) / (H - 1))); out[y, dx:dx + W] = a[y]
    return Image.fromarray(out, 'RGBA')

FRAMES = [('gold', 19), ('gold', 14), (None, 9), (None, 5), ('gold', 0), (None, 0), ('gold', 0), (None, 0), ('gold', 0), (None, 0)]
WIDE = [1.30, 1.225, 1.15, 1.075, 1, 1, 1, 1, 1, 1]           # the slanted frames are also stretched, then it snaps to size
DURS = [50, 50, 50, 50, 110, 110, 110, 110, 110, 4310]

def rema_frames(text, ramp, cell=3, seed=1, stretch=True):
    """The main page's ten frames. Every frame is the same size; the letters sit at the left, 4/3 cell down.
    stretch=False leaves out the widening of the slanted frames, for a long title that must fit the page."""
    vpad = cell + (4 * cell) // 3
    pics = {r: rema_text(text, r, cell, seed) for r in ('gold', ramp)}
    w0, h0 = pics[ramp].size; W = int(w0 * (WIDE[0] if stretch else 1)) + 19 * cell // 3 + 2; H = h0 - 2 * cell + 2 * vpad; frames = []
    for (r, k), sx in zip(FRAMES, WIDE):
        p = pics[r or ramp]
        if sx != 1 and stretch: p = p.resize((int(p.width * sx), p.height), Image.NEAREST)
        c = Image.new('RGBA', (W, H), (0, 0, 0, 0)); c.alpha_composite(slant(p, k * cell // 3), (0, vpad - cell)); frames.append(c)
    return frames

def save_gif(frames, durs, path, colors=255):
    """RGBA frames -> GIF with one shared palette and 1-bit transparency."""
    pick = frames[:1] + frames[-1:] if len(frames) > 1 else frames
    strip = Image.new('RGB', (frames[0].width, frames[0].height * len(pick)))
    for i, fr in enumerate(pick): strip.paste(fr.convert('RGB'), (0, i * fr.height))
    pal = strip.quantize(colors, method=Image.MEDIANCUT, dither=Image.Dither.NONE)
    out = []
    for fr in frames:
        a = np.array(fr.convert('RGBA')); alpha = a[:, :, 3] > 127
        q = Image.fromarray(a[:, :, :3], 'RGB').quantize(palette=pal, dither=Image.Dither.NONE)
        p = np.minimum(np.array(q).astype(np.int16) + 1, 255); p[~alpha] = 0
        im = Image.fromarray(p.astype(np.uint8), 'P'); im.putpalette([0, 0, 0] + pal.getpalette()[:255 * 3]); out.append(im)
    out[0].save(path, save_all=True, append_images=out[1:], duration=durs, loop=0, transparency=0, disposal=2, optimize=False)

# ---------------------------------------------------------------------------------------- board labels
_TTF = ['/usr/share/fonts/truetype/google-fonts/ofl/firasans/FiraSans-SemiBold.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
        'C:/Windows/Fonts/segoeuib.ttf', 'C:/Windows/Fonts/arialbd.ttf', '/System/Library/Fonts/Supplemental/Arial Bold.ttf']
_SIZES = {1: 11, 2: 15, 3: 21, 4: 27, 5: 34, 6: 42}; _cache = {}
def _font(cell):
    if cell not in _cache:
        f = None
        for p in _TTF:
            try: f = ImageFont.truetype(p, _SIZES[cell]); break
            except Exception: pass
        _cache[cell] = f or ImageFont.load_default()
    return _cache[cell]

def text_w(text, cell=2): return int(_font(cell).getlength(text))

def small(im, xy, text, col, cell=2, anchor='l', shadow=None):
    """A plain label. Ordinary type on purpose: the block lettering is for headings, labels are for reading."""
    f = _font(cell); d = ImageDraw.Draw(im); x, y = xy; w = int(f.getlength(text))
    if anchor == 'm': x -= w // 2
    if anchor == 'r': x -= w
    if x < 0 or x + w > im.width: print('  ! label runs off (%d..%d of %d): %s' % (x, x + w, im.width, text))
    y -= _SIZES[cell] // 5
    if shadow is not None: d.text((x + 1, y + 1), text, font=f, fill=tuple(shadow) + (255,))
    d.text((x, y), text, font=f, fill=tuple(col) + (255,)); return w

def mix(a, b, t): return tuple(int(round(x + (y - x) * t)) for x, y in zip(a, b))
def up(im, k): return im.resize((im.width * k, im.height * k), Image.NEAREST)

def plate(w, h, col, r=0):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(im).rounded_rectangle((0, 0, w - 1, h - 1), r, fill=tuple(col) + (255,)); return im

def round_corners(im, r):
    m = Image.new('L', im.size, 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, im.width - 1, im.height - 1), r, fill=255)
    im = im.copy(); im.putalpha(m); return im

def frame_box(im, box, col, w=2, fill=None):
    d = ImageDraw.Draw(im)
    if fill is not None: d.rectangle(box, fill=tuple(fill) + (255,))
    for k in range(w): d.rectangle((box[0] + k, box[1] + k, box[2] - k, box[3] - k), outline=tuple(col) + (255,))

def bar(im, x, y, w, h, frac, col, back=(30, 30, 40), seg=0, edge=(0, 0, 0)):
    d = ImageDraw.Draw(im); d.rectangle((x - 2, y - 2, x + w + 1, y + h + 1), fill=tuple(edge) + (255,))
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=tuple(back) + (255,))
    fw = int(round(w * max(0, min(1, frac))))
    if fw: d.rectangle((x, y, x + fw - 1, y + h - 1), fill=tuple(col) + (255,)); d.rectangle((x, y, x + fw - 1, y + max(1, h // 4)), fill=mix(col, (255, 255, 255), 0.4) + (255,))
    if seg:
        for sx in range(x + seg, x + w, seg): d.line((sx, y, sx, y + h - 1), fill=tuple(edge) + (255,))
