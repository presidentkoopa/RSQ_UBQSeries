"""ModDB title banner, BIG (1504x1176, everything drawn at 2x): DOOM ARCADE (red) / VR (cyan), RADIANT SILVERGUN
(gold) at the foot, on the bestiary ground (near-black, red top bar, the cover's dark-red glow), red horizon + floor
grid, and twelve tier monsters -- classic BD and XMVE -- in a staggered two-row lineup, each of the 12 tier colours
once, their live tier looks animating.
Type: word() + RSSCFON + COL from design/readme_art.  Monster cut-outs: /tmp/cutfam (classic) and
/tmp/banner_x/cutx (XMVE: fresh lineup captures cut by cut_xmve.py), cleaned with /tmp/pages/make_cover2.py's
overlay finder.  Out: /tmp/banner/doom_arcade_vr_banner_big.gif / .png"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

REPO = '/home/claude/presidentkoopa/rsq_ubqseries'
_argv = sys.argv
sys.argv = ['x', REPO]
exec(open(REPO + '/design/readme_art/readme_art_lib.py').read().split("if __name__")[0])   # word, COL, F1
sys.argv = _argv
sys.path.insert(0, '/tmp/pages'); sys.path.insert(0, '/tmp/banner')
import make_cover2 as C
from texel import texel as measure_texel

OUT = '/tmp/banner/doom_arcade_vr_banner_big'
S = 2                                   # everything at twice the 752x588 banner
W, H = 752 * S, 588 * S
BG = (11, 11, 14)
RED_BAR = (200, 32, 42)
BAR_H = 8 * S
NF, MS = 26, 90

# ---------- cast ----------
# name, dir, stem, tier, capture px per texel (classic: cover2's measured values; XMVE: measured), actor Scale,
# row (B back / F front), hover in world units (the floaters)
CF, CX = '/tmp/cutfam', '/tmp/banner_x/cutx'
CAST = [   # left to right; rows interleave; 'A' = floaters, hung in the air over the front monster named in the last field
    ('CyberBaron',   CX, 'Cyberbaron_s02',     'BLUE',    None, 1.1,  'B', None),
    ('Arachnotron',  CF, 'Arachnotron1_s03',   'PURPLE',  10.87, 1.0, 'F', None),
    ('Cacodemon',    CF, 'Cacodemon__s04',     'CYAN',    8.86, 1.0,  'A', 'Arachnotron'),
    ('Diabloist',    CX, 'DIABloist_s11',      'BLACK',   None, 1.0,  'B', None),
    ('Major',        CX, 'Major_s08',          'GRAY',    None, 1.08, 'F', None),
    ('Cyberdemon',   CF, 'TheCyberdemon_s07',  'FIREBLU', 5.33, 1.0,  'B', None),
    ('Labgal',       CX, 'Labgal_s12',         'WHITE',   None, 0.93, 'F', None),
    ('Bruiser',      CX, 'BruiserDemon_s06',   'YELLOW',  None, 1.1,  'B', None),
    ('Mancubus',     CF, 'Mancubus_s10',       'ABYSS',   4.92, 1.0,  'F', None),
    ('PainElem',     CF, 'PainElemental1_s05', 'BROWN',   9.88, 1.0,  'A', 'Mancubus'),
    ('Revenant',     CF, 'Revenant1_s09',      'RED',     8.90, 1.0,  'B', None),
    ('Imp',          CF, 'Imp_s01',            'GREEN',   10.20, 1.0, 'F', None),
]
AIR_CLEAR = 14     # floaters' lowest point this far above the top of the monster under them

# ---------- layout (big-canvas pixels) ----------
HORIZON = int(os.environ.get('HZ', 842))      # back row's feet
FRONT_DY = int(os.environ.get('FDY', 112))    # front row stands this much lower ...
FRONT_K = float(os.environ.get('FK', 1.2))    # ... and this much bigger
MARGIN = 22
BETA = float(os.environ.get('BETA', 0.7))    # rows interleave: neighbour centres >= BETA * (w1+w2)/2
GAP = 14                                      # same-row neighbours: at least this apart
TITLE_Y = 100

# ---------- monsters ----------
def path_of(key):
    d, stem = key
    return lambda f: '%s/%s_%02d.png' % (d, stem, f)

def drop_islands(a):
    """loose specks apart from the monster: keep only the big connected parts"""
    lab, n = ndimage.label(a[..., 3] > 8, structure=np.ones((3, 3)))
    if n > 1:
        sz = np.bincount(lab.ravel()); sz[0] = 0
        keep = sz >= max(400, 0.02 * sz.max())
        a = a.copy(); a[~keep[lab] & (lab > 0), 3] = 0
    return a

_src = {}
def source(i):
    """cleaned full-size frames of cast member i (26, frame-mapped past any bad lead-in frames) and its union box"""
    if i in _src: return _src[i]
    name, d, stem, tier, tex, scale, row, hover = CAST[i]
    key = (d, stem)
    if tex is None:
        tex = measure_texel([path_of(key)(f) for f in (5, 15)])[0]
    C.path = lambda s, f: path_of(s)(f)            # cover2's helpers read cut-outs through C.path
    fm = C.frame_map(key)
    boxes, holes = C.overlay_boxes(key)
    cache = {}
    for f in set(fm):
        a = np.asarray(Image.open(path_of(key)(f)).convert('RGBA'))
        cache[f] = Image.fromarray(drop_islands(C.clean(a, boxes, holes, tex)), 'RGBA')
    seq = [cache[f] for f in fm]
    a = np.max([np.asarray(f)[..., 3] for f in seq], axis=0)
    ys, xs = np.nonzero(a > 8)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    _src[i] = dict(seq=seq, fm=fm, boxes=boxes, box=box, tex=tex)
    return _src[i]

def sizes(sb):
    out = []
    for i, (name, d, stem, tier, tex, scale, row, hover) in enumerate(CAST):
        s = source(i)
        unit = sb * (FRONT_K if row == 'F' else 1.0)          # canvas px per world unit
        sc = unit * scale / s['tex']
        bx = s['box']
        out.append(dict(name=name, tier=tier, row=row, sc=sc, over=hover,
                        size=(max(1, round((bx[2] - bx[0]) * sc)), max(1, round((bx[3] - bx[1]) * sc)))))
    return out

def place(ms):
    """centres left to right: same-row neighbours never overlap; the two rows interleave and may overlap a little.
    Floaters ('A') take the centre of the front monster they hang over."""
    c = [None] * len(ms)
    g = [i for i, m in enumerate(ms) if m['row'] != 'A']
    for n, i in enumerate(g):
        m = ms[i]; w = m['size'][0]
        x = MARGIN + w / 2
        for j in g[max(0, n - 3):n]:
            p = ms[j]
            need = (p['size'][0] + w) / 2 + GAP if p['row'] == m['row'] else BETA * (p['size'][0] + w) / 2
            x = max(x, c[j] + need)
        c[i] = x
    right = max(c[i] + ms[i]['size'][0] / 2 for i in g)
    return c, right

def spread(ms, c, right):
    g = [i for i, m in enumerate(ms) if m['row'] != 'A']
    extra = (W - MARGIN - right) / (len(g) - 1)
    for n, i in enumerate(g): c[i] += n * extra
    names = {m['name']: i for i, m in enumerate(ms)}
    for i, m in enumerate(ms):
        if m['row'] == 'A': c[i] = c[names[m['over']]]
    return c

def layout():
    lo, hi = 1.0, 6.0
    for _ in range(22):                                    # the largest scale whose lineup fits the width
        sb = (lo + hi) / 2
        if place(sizes(sb))[1] <= W - MARGIN: lo = sb
        else: hi = sb
    ms = sizes(lo)
    c, right = place(ms)
    c = spread(ms, c, right)
    for i, m in enumerate(ms):
        s = source(i)
        rs = Image.NEAREST if m['sc'] > 1 else Image.LANCZOS
        m['frames'] = [f.crop(s['box']).resize(m['size'], rs) for f in s['seq']]
        m.update(fm=s['fm'], boxes=s['boxes'], tex=s['tex'])
    return lo, ms, c

# ---------- ground ----------
def background():
    a = np.empty((H, W, 3), np.float64)
    a[:] = BG
    y = np.arange(H, dtype=float)
    # the bestiary cover's dark-red glow (red channel only), peaking a little above the back row's feet
    peak = HORIZON - 44 * S
    up = np.clip(1 - (peak - y) / (150 * S), 0, 1) ** 1.6
    dn = np.clip(1 - (y - peak) / (120 * S), 0, 1) ** 1.3
    g = np.where(y <= peak, up, dn)
    a[:, :, 0] = np.round(11 + 42 * g)[:, None]
    fl = y >= HORIZON
    t = np.clip((y - HORIZON) / (H - 70 * S - HORIZON), 0, 1)
    a[fl, :, 0] = np.maximum(a[fl, :, 0], np.round(30 - 19 * t[fl])[:, None])
    a[:BAR_H] = RED_BAR
    a = a.clip(0, 255).astype(np.uint8)
    # perspective floor grid, 2 px lines, four flat shades fading toward the foot
    mk = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(mk)
    vx, vy = W / 2, HORIZON - 150 * S
    floor_end = H - 64 * S
    t0 = (HORIZON - vy) / (floor_end - vy)
    for k in range(-14, 15):
        xb = W / 2 + k * 70 * S
        d.line((vx + (xb - vx) * t0, HORIZON, xb, floor_end), fill=255, width=S)
    yy, step = HORIZON, 7.0 * S
    while True:
        yy += step; step *= 1.45
        if yy >= floor_end: break
        d.rectangle((0, round(yy), W, round(yy) + S - 1), fill=255)
    m = np.asarray(mk) > 0
    shade = [(46, 16, 20), (38, 14, 18), (30, 12, 16), (22, 11, 15)]
    for r in range(HORIZON + 1, floor_end + 1):
        f = (r - (floor_end - 56 * S)) / (56 * S)
        lvl = 0 if f <= 0 else min(3, 1 + int(f * 3))
        a[r, m[r]] = shade[lvl]
    a[HORIZON:HORIZON + S] = (120, 40, 40)
    return Image.fromarray(a, 'RGB').convert('RGBA')

# ---------- type ----------
RED_HOT = ((235, 50, 40), (255, 160, 120))
CYAN_HOT = ((70, 215, 240), (205, 255, 255))

def compose_base(hot=False):
    im = background()
    l1 = word('DOOM ARCADE', RED_HOT if hot else COL['red'], 4 * S)
    l2 = word('VR', CYAN_HOT if hot else COL['cyan'], 7 * S)
    im.alpha_composite(l1, ((W - l1.width) // 2, TITLE_Y))
    im.alpha_composite(l2, ((W - l2.width) // 2, TITLE_Y + l1.height + 8 * S))
    rs = word('RADIANT SILVERGUN', COL['gold'], 2 * S)
    im.alpha_composite(rs, ((W - rs.width) // 2, H - 26 * S - rs.height))
    return im

def build():
    sb, ms, cs = layout()
    print('back px/unit %.2f  front %.2f' % (sb, sb * FRONT_K))
    for m, c in zip(ms, cs):
        print('  %-12s %-7s %s size %s centre %d tex %.2f fm0 %s overlays %d' % (
            m['name'], m['tier'], m['row'], m['size'], c, m['tex'], m['fm'][:3], len(m['boxes'])))
    bases = {False: compose_base(False), True: compose_base(True)}
    names = {m['name']: i for i, m in enumerate(ms)}
    order = [i for i in range(len(ms)) if ms[i]['row'] == 'B'] + [i for i in range(len(ms)) if ms[i]['row'] == 'F'] \
        + [i for i in range(len(ms)) if ms[i]['row'] == 'A']
    frames = []
    for i in range(NF):
        im = bases[i in (0, 1, 4, 5)].copy()
        for k in order:
            m = ms[k]; fr = m['frames'][i]
            if m['row'] == 'A':
                u = ms[names[m['over']]]
                bottom = HORIZON + FRONT_DY - u['size'][1] - AIR_CLEAR
                y = bottom - m['size'][1] + (m['size'][1] - fr.height)
            else:
                feet = HORIZON + S if m['row'] == 'B' else HORIZON + FRONT_DY
                y = feet - fr.height
            im.alpha_composite(fr, (round(cs[k] - m['size'][0] / 2), y))
        frames.append(np.asarray(im.convert('RGB')))
    return frames

# ---------- GIF ----------
def _mediancut(px, n, kmeans=0):
    px = np.asarray(px, np.uint8).reshape(-1, 3)
    side = int(np.ceil(np.sqrt(len(px))))
    buf = np.empty((side * side, 3), np.uint8); buf[:len(px)] = px; buf[len(px):] = px[0]
    p = Image.fromarray(buf.reshape(side, side, 3), 'RGB').quantize(
        colors=n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE, kmeans=kmeans).getpalette()
    return [tuple(p[i:i + 3]) for i in range(0, n * 3, 3)]

def _map(a, pal):
    from scipy.spatial import cKDTree
    pk = (a[..., 0].astype(np.int32) << 16) | (a[..., 1].astype(np.int32) << 8) | a[..., 2]
    u, inv = np.unique(pk.ravel(), return_inverse=True)
    uc = np.stack([(u >> 16) & 255, (u >> 8) & 255, u & 255], 1)
    _, ix = cKDTree(np.array(pal, float)).query(uc)
    return ix[inv].reshape(a.shape[:2]).astype(np.uint8)

def write_gif(frames, path, ms):
    """one global 255-colour palette: the ground's colours exactly, 40 for the type, the rest median-cut + k-means
    from the moving pixels; frame 0 full, later frames only the changed pixels (255 transparent, disposal 1)"""
    st = np.stack(frames)
    moving = np.any(st != st[0][None], axis=(0, 3))
    G = np.asarray(background().convert('RGB'))
    ground = sorted({tuple(int(v) for v in c) for c in np.unique(G.reshape(-1, 3), axis=0)})
    # the type, plain and hot (the flash), from the two bases: 56 colours
    typ = np.concatenate([b[(b != G).any(2)] for b in (np.asarray(compose_base(h).convert('RGB')) for h in (0, 1))])
    fixed = ground + _mediancut(typ, 56)
    T = np.zeros(moving.shape, bool)
    for h in (0, 1): T |= (np.asarray(compose_base(h).convert('RGB')) != G).any(2)
    mov = np.concatenate([f[moving & ~T] for f in frames[::2]])
    pal = fixed + _mediancut(mov, 255 - len(fixed), kmeans=3)
    flat = [v for col in pal for v in col] + [0, 0, 0] * (256 - len(pal))
    idx = [_map(f, pal) for f in frames]
    out = []
    for i, a in enumerate(idx):
        b = a.copy()
        if i: b[a == idx[i - 1]] = 255
        im = Image.fromarray(b, 'P'); im.putpalette(flat)
        out.append(im)
    out[0].save(path, save_all=True, append_images=out[1:], duration=ms, loop=0, disposal=1, transparency=255,
                optimize=False)
    print('ground colours (exact)', len(ground), 'palette', len(pal))

def check(frames):
    from PIL import ImageSequence
    g = Image.open(OUT + '.gif')
    e = []
    for i, f in enumerate(ImageSequence.Iterator(g)):
        d = np.abs(np.asarray(f.convert('RGB')).astype(int) - frames[i].astype(int)).max(2)
        e.append((d.mean(), np.percentile(d, 99.9), d.max()))
    e = np.array(e)
    print('gif vs source: mean %.2f  p99.9 %.0f  max %.0f' % (e[:, 0].mean(), e[:, 1].max(), e[:, 2].max()))

if __name__ == '__main__':
    frames = build()
    Image.fromarray(frames[int(os.environ.get('STILL', 9))]).save(OUT + '.png', optimize=True)
    if os.environ.get('NOGIF'): sys.exit()
    write_gif(frames, OUT + '.gif', MS)
    check(frames)
    print('gif MB', os.path.getsize(OUT + '.gif') / 1e6, 'png KB', os.path.getsize(OUT + '.png') // 1024)
