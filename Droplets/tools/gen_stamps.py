#!/usr/bin/env python3
"""gen_stamps.py -- turns Droplets' flat blood art (tools/art, by Josh771) and Stiegi's Nice Blood On The Walls HQ
(tools/art/nicewallblood, from Environmental_NiceWallBlood 3.05) into RSQ Droplets' stamp table.

A stamp is a small pixel shape, stored as a list of filled rectangles in two tones (rim, body). The painter
(zscript/rsdr/paint.zs) can only fill exact rectangles on a canvas in VR (see README, "How the floor is painted"),
so every shape is covered by as few rectangles as possible; rectangles of one tone may overlap.

Writes zscript/rsdr/stamps.zs and tools/stamps_preview.png.   usage: python3 tools/gen_stamps.py
"""
import os, math, random
from PIL import Image
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, 'art')
random.seed(7)

def mask_from(png, size, thresh=96, sizey=None):
    im = Image.open(os.path.join(ART, png)).convert('RGBA')
    a = im.split()[3]
    bb = a.point(lambda v: 255 if v > 40 else 0).getbbox()
    a = a.crop(bb)
    w, h = a.size
    if sizey is None:
        s = size / max(w, h); tw, th = max(1, round(w * s)), max(1, round(h * s))
    else:
        tw, th = size, sizey
    a = a.resize((tw, th), Image.BOX)
    return (np.asarray(a) > thresh)

def erode(m):
    p = np.pad(m, 1)
    return p[1:-1,1:-1] & p[:-2,1:-1] & p[2:,1:-1] & p[1:-1,:-2] & p[1:-1,2:]

def largest_rect(m, need):
    """largest all-true rectangle in m, scored by how many 'need' pixels it covers"""
    h, w = m.shape
    best = (0, None)
    hist = np.zeros(w, int)
    # prefix sums of need for scoring
    ps = np.zeros((h + 1, w + 1), int); ps[1:,1:] = np.cumsum(np.cumsum(need, 0), 1)
    def cover(x0, y0, x1, y1): return ps[y1, x1] - ps[y0, x1] - ps[y1, x0] + ps[y0, x0]
    for y in range(h):
        hist = np.where(m[y], hist + 1, 0)
        for x0 in range(w):
            if not hist[x0]: continue
            mh = hist[x0]
            for x1 in range(x0, w):
                if not hist[x1]: break
                mh = min(mh, hist[x1])
                # try the full height and nothing else (good enough, and fast)
                c = cover(x0, y - mh + 1, x1 + 1, y + 1)
                if c > best[0]: best = (c, (x0, y - mh + 1, x1 - x0 + 1, mh))
    return best[1]

def cover_rects(m):
    need = m.copy(); out = []
    while need.any():
        r = largest_rect(m, need)
        x, y, w, h = r
        need[y:y+h, x:x+w] = False
        out.append(r)
    return out

def shape(m, two_tone=True):
    """-> (w, h, [(x,y,w,h,tone)]) ; tone 0 = rim (drawn first, whole silhouette), 1 = body"""
    ys, xs = np.where(m)
    m = m[ys.min():ys.max()+1, xs.min():xs.max()+1]
    h, w = m.shape
    if w > 64 or h > 64: raise SystemExit('shape too big')
    rects = []
    inner = erode(m) if two_tone else None
    if two_tone and inner.any() and min(w, h) >= 10:
        rects += [(x, y, rw, rh, 0) for x, y, rw, rh in cover_rects(m)]
        rects += [(x, y, rw, rh, 1) for x, y, rw, rh in cover_rects(inner)]
    else:
        rects += [(x, y, rw, rh, 1) for x, y, rw, rh in cover_rects(m)]
    return (w, h, rects)

def disc(d, wob=0.0):
    r = d / 2.0; m = np.zeros((d, d), bool)
    for y in range(d):
        for x in range(d):
            dx, dy = x + 0.5 - r, y + 0.5 - r
            ang = math.atan2(dy, dx)
            rr = r * (1 + wob * math.sin(3 * ang + 1.3) * 0.5 + wob * math.sin(5 * ang) * 0.5)
            m[y, x] = dx * dx + dy * dy <= rr * rr
    return m

def foot(left, ang):
    """a boot print, about 5 x 11 px before turning; ang in degrees, 0 = toe toward canvas +x"""
    S = 17; m = np.zeros((S, S), bool); c = (S - 1) / 2.0
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    for y in range(S):
        for x in range(S):
            dx, dy = x - c, y - c
            u = dx * ca + dy * sa          # along the foot (toe +)
            v = -dx * sa + dy * ca         # across
            if left: v = -v
            sole = (-1.0 <= u <= 5.2) and abs(v - 0.3 * (u > 2)) <= 2.4 - 0.25 * max(0, u - 3.5)
            heel = (-5.4 <= u <= -2.4) and abs(v) <= 1.9
            m[y, x] = sole or heel
    return m

SHAPES = []      # (name, w, h, rects)
CLASSES = {}     # class name -> [shape indices]
def add(cls, name, m, two_tone=True):
    w, h, rects = shape(m, two_tone)
    CLASSES.setdefault(cls, []).append(len(SHAPES))
    SHAPES.append((name, w, h, rects))

# dots: what a single drop leaves
for d in (2, 3, 4, 5): add('SPECK', 'speck%d' % d, disc(d), False)
# spots: Droplets' three floor spots, at four sizes
for n in (7, 10, 13):
    for src in ('bloodpool.png', 'bloodpool2.png', 'bloodpool4.png'):
        add('SPOT%d' % n, '%s@%d' % (src[:-4], n), mask_from(src, n))
# splats: Droplets' seven floor splats (the hit splat under a wound)
def no_lone(m):
    """drop pixels with no neighbour (each would cost a rectangle of its own)"""
    p = np.pad(m, 1); n = sum(p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx].astype(int) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - m
    return m & (n > 0)
for i in range(1, 8):
    add('SPLAT', 'fsplat%d@40' % i, no_lone(mask_from('fsplat%d.png' % i, 40, 70)), False)
# pools: the death pool, six growth steps
for n in (14, 22, 30, 40, 50, 60):
    add('POOL', 'pool@%d' % n, mask_from('bloodpool3.png', n))
# wall runs: Droplets' three drip strands and three of Stiegi's, three lengths each (the run grows by repainting a
# longer one). A class's shapes must be contiguous (RUN0 + strand is read as the same strand as RUN1 + strand), so the
# lengths are the outer loop. (Until 2026-12-17 the strands were the outer loop, and RUN0 + 1 was strand A's 20.)
NWB = os.path.join('nicewallblood', '')
RUNSRC = [('WBLDA0.png', 14), ('WBLDB0.png', 14), ('WBLDC0.png', 14), (NWB + 'BS3S.png', 0), (NWB + 'BS4S.png', 0), (NWB + 'SBS1S.png', 0)]
def strand(src, w):
    if w: return mask_from(src, 14, 60, 30)
    # Stiegi's: 30 tall and slimmed to 60 % of its own width (a run is a thin thing; at full width a single drip
    # reads as a plug)
    im = Image.open(os.path.join(ART, src)).convert('RGBA').split()[3]
    bb = im.point(lambda v: 255 if v > 40 else 0).getbbox()
    bw, bh = bb[2] - bb[0], bb[3] - bb[1]
    return mask_from(src, max(3, round(bw / bh * 30 * 0.6)), 90, 30)
for k, h in enumerate((10, 20, 30)):
    for src, w in RUNSRC:
        m = strand(src, w)[:h]
        add('RUN%d' % k, '%s@%d' % (os.path.basename(src)[:-4], h), m, False)
# wall splats (Stiegi's Nice Blood On The Walls HQ): the mark a big drop leaves on a wall, and the big splat a heavy
# hit throws onto the wall behind the victim
WALLSRC = ['BS1', 'BS1Y', 'BS3', 'BS3Y', 'BS4', 'BS4Y', 'BS5', 'BS6X', 'BS6Y', 'SBS2Y']
for cls, size in (('WSPLAT', 22), ('WSPLATB', 34)):
    for n in WALLSRC:
        add(cls, '%s@%d' % (n, size), no_lone(mask_from(NWB + n + '.png', size, 90)))
# boot prints: left and right, 16 headings
for left in (1, 0):
    for a in range(16):
        add('FOOTL' if left else 'FOOTR', 'foot%s%02d' % ('L' if left else 'R', a), foot(left, a * 22.5), False)

# ---- write ----
out = ['// GENERATED by tools/gen_stamps.py from Droplets\' art (Josh771) and Nice Blood On The Walls HQ (Stiegi). Do not edit: edit the generator.',
       '// A rect is x | y<<6 | (w-1)<<12 | (h-1)<<18 | tone<<24 (tone 0 rim, 1 body), in a shape box of sw x sh pixels.',
       'class RSDR_Stamps', '{']
for cls, idx in CLASSES.items():
    out.append('\tconst %s = %d; const %s_N = %d;' % (cls, idx[0], cls, len(idx)))
out.append('\tconst SHAPES = %d;' % len(SHAPES))
starts, counts, sizes, flat = [], [], [], []
for name, w, h, rects in SHAPES:
    starts.append(len(flat)); counts.append(len(rects)); sizes.append(w | (h << 8))
    for x, y, rw, rh, t in rects:
        flat.append(x | (y << 6) | ((rw - 1) << 12) | ((rh - 1) << 18) | (t << 24))
def arr(n, v):
    s = '\tstatic const int %s[] = {' % n
    lines = []
    for i in range(0, len(v), 16): lines.append('\t\t' + ', '.join(str(x) for x in v[i:i+16]))
    return s + '\n' + ',\n'.join(lines) + '\n\t};'
out += [arr('start', starts), arr('count', counts), arr('size', sizes), arr('rect', flat), '}', '']
open(os.path.join(HERE, '..', 'zscript', 'rsdr', 'stamps.zs'), 'w').write('\n'.join(out))

# ---- preview: paint every shape from its rectangles, as the game will ----
cols = 16; cell = 68
img = Image.new('RGB', (cols * cell, ((len(SHAPES) + cols - 1) // cols) * cell), (96, 84, 70))
px = img.load()
for i, (name, w, h, rects) in enumerate(SHAPES):
    ox, oy = (i % cols) * cell + 2, (i // cols) * cell + 2
    for x, y, rw, rh, t in rects:
        c = (86, 0, 0) if t == 0 else (140, 0, 0)
        for yy in range(y, y + rh):
            for xx in range(x, x + rw): px[ox + xx, oy + yy] = c
img = img.resize((img.width * 2, img.height * 2), Image.NEAREST)
img.save(os.path.join(HERE, 'stamps_preview.png'))
tot = sum(len(s[3]) for s in SHAPES)
print('%d shapes, %d rects' % (len(SHAPES), tot))
for cls, idx in CLASSES.items():
    print('  %-7s %2d shapes, %s rects each' % (cls, len(idx), '/'.join(str(len(SHAPES[i][3])) for i in idx[:8])))
