"""ModDB title banner: DOOM ARCADE VR (red + cyan), RADIANT SILVERGUN (gold) at the foot, the twelve tier monsters
standing on a horizon with their live tier looks.  Background brought in line with the bestiary pages: near-black
(11,11,14), red bar along the top, the cover's dark-red glow rising behind the monsters.
Type: word() + RSSCFON big font + COL palette from design/readme_art (make_readme_art.py / readme_art_lib.py).
Monsters: /tmp/cutfam engine cut-outs, cleaned and frame-mapped with /tmp/pages/make_cover2.py's helpers.
Out: /tmp/banner/doom_arcade_vr_banner.gif (+ .png still)."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

REPO = '/home/claude/presidentkoopa/rsq_ubqseries'
_argv = sys.argv
sys.argv = ['x', REPO]
exec(open(REPO + '/design/readme_art/readme_art_lib.py').read().split("if __name__")[0])   # word, COL, F1, WHITE
sys.argv = _argv
sys.path.insert(0, '/tmp/pages')
import make_cover2 as C          # TIERS (class, texel size), frame_map, load (overlay clean), union_box

OUT = '/tmp/banner/doom_arcade_vr_banner'
W, H = int(os.environ.get('BW', 752)), int(os.environ.get('BH', 588))
BG = (11, 11, 14)
RED_BAR = (200, 32, 42)
BAR_H = 8
NF = 26
MS = 90

# ---------- layout ----------
HORIZON = 418          # feet line
TEXEL = float(os.environ.get('TEXEL', 0.98))   # on-banner pixels per engine texel (common: true relative sizes)
FLOAT = {4: 16, 5: 12}  # Cacodemon, Pain Elemental hover above the floor (as they do in the game)
MARGIN = 10
TITLE_Y = 54

# ---------- monsters ----------
def drop_islands(im):
    """loose specks apart from the monster (stray capture bits): keep only the big connected parts"""
    a = np.asarray(im).copy()
    lab, n = ndimage.label(a[..., 3] > 8, structure=np.ones((3, 3)))
    if n > 1:
        sz = np.bincount(lab.ravel()); sz[0] = 0
        keep = sz >= max(400, 0.02 * sz.max())
        a[~keep[lab] & (lab > 0), 3] = 0
    return Image.fromarray(a, 'RGBA')

def monsters():
    out = []
    for s in range(1, 13):
        fm = C.frame_map(s)
        frames = [drop_islands(C.load(s, f)) for f in fm]
        a = np.max([np.asarray(f)[..., 3] for f in frames], axis=0)
        ys, xs = np.nonzero(a > 8)
        box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
        sc = TEXEL / C.TIERS[s - 1][3]
        size = (max(1, round((box[2] - box[0]) * sc)), max(1, round((box[3] - box[1]) * sc)))
        rs = Image.NEAREST if sc > 1 else Image.LANCZOS
        seq = [f.crop(box).resize(size, rs) for f in frames]
        out.append((s, seq, fm))
    return out

def placements(mons):
    ws = [m[1][0].width for m in mons]
    gap = (W - 2 * MARGIN - sum(ws)) / (len(ws) - 1)
    xs, x = [], MARGIN
    for w in ws:
        xs.append(round(x)); x += w + gap
    return xs, gap

# ---------- ground ----------
def background():
    a = np.empty((H, W, 3), np.float64)
    a[:] = BG
    y = np.arange(H, dtype=float)
    # the bestiary cover's dark-red glow: red channel only, rising to a peak a little above the feet line,
    # falling away fast below it (cover: 11 -> 53 over ~210 rows, peak ~140 rows above the feet)
    peak = HORIZON - 44
    up = np.clip(1 - (peak - y) / 150, 0, 1) ** 1.6
    dn = np.clip(1 - (y - peak) / 120, 0, 1) ** 1.3
    g = np.where(y <= peak, up, dn)
    a[:, :, 0] = np.round(11 + 42 * g)[:, None]
    # the floor: a faint dark-red ground, fading to the page black near the foot
    fl = y >= HORIZON
    t = np.clip((y - HORIZON) / (H - 70 - HORIZON), 0, 1)
    a[fl, :, 0] = np.maximum(a[fl, :, 0], np.round(30 - 19 * t[fl])[:, None])
    a[:BAR_H] = RED_BAR
    a = a.clip(0, 255).astype(np.uint8)
    # perspective grid (drawn as a mask): rays from a vanishing point above the horizon centre, and rungs closing
    # in toward the horizon; four flat shades, fading out toward the foot (few colours: the GIF palette stays free
    # for the monsters)
    mk = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(mk)
    vx, vy = W / 2, HORIZON - 150
    floor_end = H - 64
    t0 = (HORIZON - vy) / (floor_end - vy)
    for k in range(-14, 15):
        xb = W / 2 + k * 70
        d.line((vx + (xb - vx) * t0, HORIZON, xb, floor_end), fill=255)
    yy, step = HORIZON, 7.0
    while True:
        yy += step; step *= 1.45
        if yy >= floor_end: break
        d.line((0, round(yy), W, round(yy)), fill=255)
    m = np.asarray(mk) > 0
    shade = [(46, 16, 20), (38, 14, 18), (30, 12, 16), (22, 11, 15)]
    for r in range(HORIZON + 1, floor_end + 1):
        f = (r - (floor_end - 56)) / 56
        lvl = 0 if f <= 0 else min(3, 1 + int(f * 3))
        a[r, m[r]] = shade[lvl]
    im = Image.fromarray(a, 'RGB').convert('RGBA')
    d = ImageDraw.Draw(im)
    d.line((0, HORIZON, W, HORIZON), fill=(120, 40, 40, 255))
    return im

# ---------- type ----------
VR_COL = COL['cyan']
RED_HOT = ((235, 50, 40), (255, 160, 120))
CYAN_HOT = ((70, 215, 240), (205, 255, 255))

def title(hot=False):
    l1 = word('DOOM ARCADE', RED_HOT if hot else COL['red'], int(os.environ.get('SC1', 4)))
    l2 = word('VR', CYAN_HOT if hot else VR_COL, int(os.environ.get('SC2', 7)))
    return l1, l2

def compose_base(hot=False):
    im = background()
    l1, l2 = title(hot)
    im.alpha_composite(l1, ((W - l1.width) // 2, TITLE_Y))
    im.alpha_composite(l2, ((W - l2.width) // 2, TITLE_Y + l1.height + 8))
    rs = word('RADIANT SILVERGUN', COL['gold'], 2)
    im.alpha_composite(rs, ((W - rs.width) // 2, H - 26 - rs.height))
    return im

def build():
    mons = monsters()
    xs, gap = placements(mons)
    print('gap', round(gap, 1), 'sizes', [(m[0], m[1][0].size) for m in mons])
    print('frame maps', {m[0]: m[2][:5] for m in mons if m[2][0] != 0})
    bases = {False: compose_base(False), True: compose_base(True)}
    frames = []
    for i in range(NF):
        hot = i in (0, 1, 4, 5)
        im = bases[hot].copy()
        for (s, seq, _), x in zip(mons, xs):
            m = seq[i]
            im.alpha_composite(m, (x, HORIZON + 1 - m.height - FLOAT.get(s, 0)))
        frames.append(np.asarray(im.convert('RGB')))
    return frames, bases[False].convert('RGB')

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

def write_gif(frames, base_rgb, path, ms):
    """one global 255-colour palette: every static ground/type colour exactly (so the ground never bands), the rest
    median-cut + k-means from the pixels that move.  Frame 0 full; every later frame draws only the pixels that
    changed (index 255 transparent elsewhere, disposal 1)."""
    st = np.stack(frames)
    moving = np.any(st != st[0][None], axis=(0, 3))
    G = np.asarray(background().convert('RGB'))
    ground = sorted({tuple(int(v) for v in c) for c in np.unique(G.reshape(-1, 3), axis=0)})
    F0 = st[0]
    typ = F0[(~moving) & (F0 != G).any(2)]                        # title + footer ink (static, not ground)
    fixed = ground + _mediancut(typ, 40)
    mov = np.concatenate([f[moving] for f in frames[::2]])
    pal = fixed + _mediancut(mov, 255 - len(fixed), kmeans=3)       # monsters: median-cut + k-means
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
    errs = []
    for i, f in enumerate(ImageSequence.Iterator(g)):
        d = np.abs(np.asarray(f.convert('RGB')).astype(int) - frames[i].astype(int)).max(2)
        errs.append((d.mean(), np.percentile(d, 99.9), d.max()))
    e = np.array(errs)
    print('gif vs source: mean %.2f  p99.9 %.0f  max %.0f' % (e[:, 0].mean(), e[:, 1].max(), e[:, 2].max()))

if __name__ == '__main__':
    frames, base_rgb = build()
    still = int(os.environ.get('STILL', 9))
    Image.fromarray(frames[still]).save(OUT + '.png', optimize=True)
    write_gif(frames, base_rgb, OUT + '.gif', MS)
    check(frames)
    print('gif MB', os.path.getsize(OUT + '.gif') / 1e6, 'png KB', os.path.getsize(OUT + '.png') // 1024)
