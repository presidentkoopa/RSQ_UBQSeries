#!/usr/bin/env python3
"""THE ROUTE MAP'S WALL AND THE MEMORY CARD'S BOARD (owner 2026-12-23 12:58 and 12:50; zscript/rsqas/poster.zs, routemap.zs, slots.zs).

  graphics/rsqas/poster/   RQPSB<nn> a poster's sunburst, floor and name band, one a pair of colors; RQPSF<c> its frame: C been there, G on offer,
                           D the rest, W the one shown in the pit; RQPSWHT, RQPSKIN the ink's white and its clear skin
  graphics/rsqas/RQTBOARD  the sheet of dark steel they hang on, and RQSH<nn> the forty pieces it breaks into (zscript/rsqas/shards.zs)
  graphics/rsqas/slots/    the memory card's board: its panel, its slots by the monster's color, the squares of the route
  zscript/rsqas/inkfont.zs the letters the posters are written in, as rectangles, and each pair's two light colors
The maps' outlines and names are in no file: the game paints them (poster.zs).
"""
import os, re, struct, zlib
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); MOD = os.path.join(HERE, '..', '..', 'ArcadeSystems')
G = os.path.join(MOD, 'graphics', 'rsqas'); P = os.path.join(G, 'poster'); S = os.path.join(G, 'slots'); Z = os.path.join(MOD, 'zscript', 'rsqas')
W, H, BAND, FLOOR = 128, 184, 141, 112            # a poster in its own dots; every dot is two of the picture's
BW, BH = 192, 86                                  # the board, map units (routemap.zs BOARD_W, BOARD_H); its picture has 4 dots a unit across

# two rays, and the light color its lines and its slot are drawn in
PAIRS = [((0, 176, 190), (150, 40, 130), (255, 236, 90)), ((196, 82, 20), (140, 42, 16), (255, 196, 120)), ((128, 40, 170), (176, 56, 150), (255, 140, 240)),
         ((86, 0, 200), (50, 0, 130), (160, 130, 255)), ((20, 160, 140), (208, 110, 130), (120, 255, 216)), ((0, 66, 150), (0, 34, 92), (110, 200, 255)),
         ((206, 60, 0), (160, 24, 0), (255, 160, 80)), ((168, 188, 214), (110, 140, 186), (240, 248, 255)), ((190, 170, 120), (140, 120, 76), (255, 240, 190)),
         ((0, 170, 90), (0, 110, 60), (130, 255, 170)), ((112, 0, 40), (62, 0, 26), (255, 120, 150)), ((60, 0, 108), (28, 70, 60), (190, 130, 255)),
         ((90, 190, 20), (50, 130, 10), (220, 255, 110)), ((206, 0, 190), (70, 110, 200), (255, 150, 250)), ((0, 150, 190), (0, 104, 140), (150, 240, 255)),
         ((140, 0, 0), (84, 0, 0), (255, 110, 90))]
# RSQ's ladder, Common to White
TIERS = [(150, 120, 96), (92, 214, 60), (60, 110, 255), (176, 70, 226), (44, 206, 200), (168, 104, 52), (255, 214, 50), (255, 116, 30), (150, 152, 160), (255, 74, 56), (108, 70, 220), (74, 74, 92), (236, 238, 250)]


def save(a, path, grab=None):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA').save(path, optimize=True)
    if grab:
        q = open(path, 'rb').read(); c = b'grAb' + struct.pack('>ii', *grab)
        open(path, 'wb').write(q[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + q[33:])


def big(a, k=2): return a.repeat(k, 0).repeat(k, 1)


def rays(w, h, cx, cy, n, a, b):
    yy, xx = np.mgrid[0:h, 0:w]
    on = (np.floor((np.arctan2(yy - cy, xx - cx) / (2 * np.pi) + 1 + .5 / n) * n).astype(int) & 1)[..., None]
    near = np.clip(np.hypot(xx - cx, yy - cy) / (h * .75), 0, 1)[..., None]
    return np.where(on, np.array(a, float), np.array(b, float)) * (1.18 - .42 * np.round(near * 6) / 6)


def posters():
    for i, (a, b, l) in enumerate(PAIRS):
        im = np.zeros((H, W, 4)); im[..., 3] = 255
        im[:BAND, :, :3] = rays(W, BAND, W / 2 - .5, 74, 20, a, b)
        im[FLOOR:BAND, :, :3] *= .34                                              # the floor it stands on, a row of lamps along its edge
        for k, y in enumerate((FLOOR - 6, FLOOR - 2)): im[y:y + 2, (k * 2) % 4::4, :3] *= .55; im[y:y + 2, (k * 2) % 4 + 1::4, :3] *= .55
        im[BAND:, :, :3] = (9, 9, 14); im[BAND:BAND + 1, :, :3] = l
        save(big(im), os.path.join(P, 'RQPSB%02d.png' % i))
    for n, c, w, glow in (('C', (70, 255, 255), 3, 1), ('G', (255, 206, 52), 3, 1), ('D', (52, 74, 92), 2, 0), ('W', (250, 252, 255), 3, 1)):
        h2, w2 = H * 2, W * 2
        yy, xx = np.mgrid[0:h2, 0:w2]; d = np.minimum(np.minimum(xx, w2 - 1 - xx), np.minimum(yy, h2 - 1 - yy))
        im = np.zeros((h2, w2, 4)); im[..., :3] = c; im[..., 3] = (d < w * 2) * 255
        if glow:                                                                   # a tube: its middle white, its light in dots (no half clear edge)
            im[(d >= 2) & (d < 4), :3] = 255 - (255 - np.array(c, float)) * .25
            for q, m in ((6, 2), (8, 4)): im[(d >= q) & (d < q + 2) & (xx // 2 % m == 0) & (yy // 2 % m == 0), 3] = 255
        save(im, os.path.join(P, 'RQPSF%s.png' % n))
    save(np.full((8, 8, 4), 255), os.path.join(P, 'RQPSWHT.png')); save(np.zeros((8, 8, 4)), os.path.join(P, 'RQPSKIN.png'))


def steel(w, h, seed, tube, inset=5):
    """a sheet of dark steel, dirty, a tube of light painted round it: everything in this room is made of that"""
    rng = np.random.RandomState(seed); yy, xx = np.mgrid[0:h, 0:w]
    def soft(k):
        n = Image.fromarray((rng.rand(max(2, h // k), max(2, w // k)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC); return np.asarray(n, float) / 255
    base = 17 + 8 * soft(64) + 5 * soft(9) + 3 * rng.rand(h, w) + 3 * (np.asarray(Image.fromarray((rng.rand(h, 1) * 255).astype(np.uint8)).resize((w, h)), float) / 255)
    im = np.stack([base * .86, base * .95, base * 1.22], -1)
    d = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)).astype(float)
    drip = np.clip(soft(40) * 1.7 - .75, 0, 1) * np.clip(yy / h + .25, 0, 1)      # rust and grime, running down
    im = im * (1 - .55 * drip[..., None]) + np.array((38, 20, 10)) * (.5 * drip[..., None])
    c = np.array(tube, float); wear = .72 + .28 * soft(30)
    im += c * (np.exp(-((d - inset) / 11) ** 2) * .30 * wear)[..., None]
    t = np.abs(d - inset) < 1.6; im[t] = (c * 1.0 + 60)[None] * wear[t][:, None]
    im[d < 1.5] = (52, 56, 68)
    return im


def board():
    w, h = BW * 4, round(BH * 1.2 * 4)
    im = steel(w, h, 12, (40, 190, 214), 6)
    y = round(7.6 * 1.2 * 4); im[y:y + 2, 12:w - 12] = (36, 150, 170)                 # the rule under its name
    for x in np.linspace(14, w - 15, 9):                                          # its screws
        for yy0 in (h - 14, 13):
            yy, xx = np.mgrid[0:h, 0:w]; r = np.hypot(xx - x, yy - yy0); im[r < 3.4] = (64, 68, 80); im[(r < 3.4) & (abs(yy - yy0 - (xx - x) * .5) < .8)] = (16, 16, 22)
    b = np.dstack([np.clip(im, 0, 255), np.full((h, w), 255.)]); save(b, os.path.join(G, 'RQTBOARD.png')); shards(b.astype(np.uint8))


def shards(b):
    h, w = b.shape[:2]; rng = np.random.RandomState(7); pts = np.stack([rng.uniform(0, w, 40), rng.uniform(0, h, 40)], 1)
    yy, xx = np.mgrid[0:h, 0:w]; d = np.hypot(xx[..., None] - pts[:, 0], yy[..., None] - pts[:, 1])
    who = d.argmin(2); two = np.sort(d, 2); edge = two[..., 1] - two[..., 0] < 2.6; at = []
    for i in range(40):
        ys, xs = np.nonzero(who == i); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        im = b[y0:y1, x0:x1].copy(); on = who[y0:y1, x0:x1] == i; im[edge[y0:y1, x0:x1]] = (150, 225, 255, 255); im[~on] = 0
        ox, oy = (x1 - x0) // 2, (y1 - y0) // 2; save(im, os.path.join(G, 'RQSH%02d.png' % i), (ox, oy))
        at.append(((x0 + ox) * BW / w - BW / 2, BH - (y0 + oy) * BH / h))
    open(os.path.join(Z, 'shards.zs'), 'w').write('''// WRITTEN BY tools/arcade/poster_art.py: where the middle of each piece of the route map's sheet (graphics/rsqas/RQSHnn.png)
// stood, across from its middle and up from its foot, in the board's own units; and what one of a piece's dots measures there.
class RSQAS_Shards
{
	const DOTW = %.6f; const DOTH = %.6f;
	static int Count() { return %d; }
	static double, double At(int i)
	{
		static const double x[] = { %s };
		static const double z[] = { %s };
		return x[i], z[i];
	}
}
''' % (BW / w, BH / h, len(at), ', '.join('%.1f' % a for a, _ in at), ', '.join('%.1f' % c for _, c in at)))


def letters():
    """the series' letters, read back out of their pictures: RQCW is 16 dots a letter, dark round its edge"""
    out = {}
    for ch in range(33, 96):
        f = os.path.join(G, 'RQCW%03d.png' % ch)
        if not os.path.exists(f): continue
        a = np.array(Image.open(f).convert('RGBA')).astype(int); out[ch] = (a[..., 3] > 127) & (a[..., :3].max(2) > 110)
    return out


def rects(on):
    """a letter as few rectangles as it takes, the largest first"""
    on = on.copy(); r = []
    while on.any():
        best = (0,)
        for y in range(16):
            for x in range(16):
                if not on[y, x]: continue
                w = 16
                for h in range(1, 17 - y):
                    row = on[y + h - 1, x:x + w]; w = len(row) if row.all() else int(np.argmin(row))
                    if not w: break
                    if w * h > best[0]: best = (w * h, x, y, w, h)
        _, x, y, w, h = best; on[y:y + h, x:x + w] = False; r.append((x, y, w, h))
    return r


def font():
    start, count, all_ = [], [], []; L = letters()
    for ch in range(33, 96):
        q = rects(L[ch]) if ch in L else []; start.append(len(all_)); count.append(len(q)); all_ += [x | y << 4 | (w - 1) << 8 | (h - 1) << 12 for x, y, w, h in q]
    n = lambda v: ', '.join(str(x) for x in v); c = lambda k: ', '.join('0x%02X%02X%02X' % tuple(k(p)) for p in PAIRS)
    open(os.path.join(Z, 'inkfont.zs'), 'w').write('''// WRITTEN BY tools/arcade/poster_art.py: the posters' letters (graphics/rsqas/RQCW<nnn>.png) as rectangles, x | y << 4 | (width - 1) << 8 | (height - 1) << 12,
// for signs 33 to 95; and the light color that goes with each sunburst (graphics/rsqas/poster/RQPSB<nn>.png).
class RSQAS_InkFont
{
	const PAIRS = %d;
	static const int FROM[] = { %s };
	static const int MANY[] = { %s };
	static const int CUTS[] = { %s };
	static const int LIGHT[] = { %s };
	static clearscope bool Has(int ch) { return ch >= 33 && ch <= 95 && RSQAS_InkFont.MANY[ch - 33] > 0; }
}
''' % (len(PAIRS), n(start), n(count), n(all_), c(lambda p: p[2])))
    print('letters: %d, %.1f rectangles each' % (len(L), len(all_) / len(L)))


def slots():
    pw, ph = 42 * 8, round(37 * 1.2 * 8); im = steel(pw, ph, 5, (70, 240, 250), 3)
    y = round((37 - 16.6) * 1.2 * 8); im[y:y + 2, 14:pw - 14] = (60, 190, 206)
    save(np.dstack([im, np.full((ph, pw), 255.)]), os.path.join(S, 'RQSLPAN.png'))
    w, h = 46, 49                                                                  # a slot in its dots
    for i, c in enumerate(TIERS + [None, None]):
        a = np.zeros((h, w, 4)); a[..., 3] = 255
        if c:
            yy, xx = np.mgrid[0:h, 0:w]; r = np.clip(np.hypot(xx - w / 2, yy - h / 2) / 34, 0, 1)[..., None]
            a[..., :3] = np.array(c, float) * (.46 - .22 * np.round(r * 5) / 5); edge = np.array(c, float)
        else: a[..., :3] = (13, 11, 22); edge = np.array((40, 36, 58), float)
        a[0] = a[-1] = a[:, 0] = a[:, -1] = (*edge, 255)
        a = big(a, 4)
        if i == 13:                                                                 # EMPTY, small and dim, as on his picture
            L = letters(); x = (w * 4 - 5 * 18) // 2
            for ch in 'EMPTY': g = L[ord(ch)]; q = a[90:106, x:x + 16]; q[g] = (84, 74, 116, 255); x += 18
        save(a, os.path.join(S, 'RQSLT%02d.png' % i))
    a = np.zeros((h * 4 + 8, w * 4 + 8, 4)); a[..., :3] = 255; a[:6, :, 3] = a[-6:, :, 3] = 255; a[:, :6, 3] = a[:, -6:, 3] = 255; save(a, os.path.join(S, 'RQSLMARK.png'))
    for i, c in enumerate(((92, 218, 56), (44, 206, 200), (56, 116, 250), (255, 48, 32), (196, 70, 226), (62, 52, 88))): a = np.full((32, 32, 4), 255.); a[..., :3] = c; a[-3:, :, :3] *= .6; save(a, os.path.join(S, 'RQSLP%d.png' % i))


if __name__ == '__main__':
    for d in (P, S): os.makedirs(d, exist_ok=True)
    posters(); board(); font(); slots()
