"""RSQ BDXM Bestiary pages 02 (The Ladder), 03 (BD XMVE Tiers), 04 (XMVE Tiers) as GIFs with the Tier Looks running.

Each tier sprite on the page gets its tier's look, ported from Monsters/tools/tierlooks/shaders_src/<colour>.glsl and run
on the page's own pixels (about one texel each). Common and anything not in a tier column stay as they are.
usage: python3 make_live_tiers.py <page png> <kind: ladder|grid> <out stem>
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

BG = np.array([11, 11, 14])
TIERS = ['common', 'green', 'blue', 'purple', 'cyan', 'brown', 'yellow', 'fireblu', 'gray', 'red', 'abyss', 'black', 'white']
COL = {'green': 0x3CDC46, 'blue': 0x3C78FF, 'purple': 0xAA46E6, 'cyan': 0x3CF0F0, 'brown': 0xB07034, 'yellow': 0xFFC828,
       'fireblu': 0x28A0DC, 'gray': 0x969696, 'red': 0xE62828, 'abyss': 0x783CDC, 'black': 0x505058, 'white': 0xFFFFFF}
import os
FPS, SECS = float(os.environ.get('FPS', 10)), float(os.environ.get('SECS', 3.0))   # ModDB: 4 MB a GIF


def V(*a): return np.array(a, dtype=np.float64)
def col(t): c = COL[t]; return V(((c >> 16) & 255) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255)
def fract(x): return x - np.floor(x)
def sstep(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def luma(c): return c[..., 0] * 0.299 + c[..., 1] * 0.587 + c[..., 2] * 0.114


def hsh(x, y):
    p = np.stack([x, y, x], -1) * 0.1031
    p = fract(p)
    d = (p * (p[..., [1, 2, 0]] + 33.33)).sum(-1)
    p = p + d[..., None]
    return fract((p[..., 0] + p[..., 1]) * p[..., 2])


def noise(x, y):
    ix, iy = np.floor(x), np.floor(y)
    fx, fy = x - ix, y - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b, c, d = hsh(ix, iy), hsh(ix + 1, iy), hsh(ix, iy + 1), hsh(ix + 1, iy + 1)
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def ridge(n, s): return (1 - np.abs(n * 2 - 1)) ** s


class Spr:
    """one sprite on the page: its pixels, its mask, its texel grid"""
    def __init__(self, img, mask, box, tier):
        y0, y1, x0, x1 = box
        self.box = box
        self.base = img[y0:y1, x0:x1].astype(np.float64) / 255
        self.m = mask[y0:y1, x0:x1]
        h, w = self.m.shape
        self.ts = V(w, h)
        yy, xx = np.mgrid[0:h, 0:w]
        self.px, self.py = xx + 0.5, yy + 0.5
        self.tier = tier
        self.edges = {r: self.edge(r) for r in (1.0, 1.5, 2.0)}

    def edge(self, r):
        a = np.pad(self.m.astype(np.float64), 3)
        h, w = self.m.shape
        dp, dn = int(r + 0.5), int(r)                  # nearest sampling of uv +- r texels from a texel centre
        s = lambda dy, dx: a[3 + dy:3 + dy + h, 3 + dx:3 + dx + w]
        mn = np.minimum.reduce([s(0, dp), s(0, -max(dn, 1)), s(dp, 0), s(-max(dn, 1), 0)])
        return 1 - sstep(0.2, 0.8, mn)


def emit(b, c, amt):
    amt = np.clip(amt, 0, 1)[..., None]
    c = np.broadcast_to(c, b.shape) if np.ndim(c) == 1 else c
    return b + (c - b) * amt


def look(s, t):
    """the tier's LT_Look at time t (state off, own clock off, no brightmap): returns rgb and a drawn mask"""
    b = s.base.copy()
    px, py, ts = s.px, s.py, s.ts
    T = s.tier
    C = col(T)
    keep = 0.0
    drawn = s.m.copy()
    if T == 'green':
        c = np.floor(px / 2)
        h = hsh(c, 7.0 + 0 * c)
        speed = 7 + 11 * h
        ln = 0.25 + 0.3 * hsh(c, 3.0 + 0 * c)
        ph = fract((py - t * speed) / 36 + h * 5)
        drip = (h >= 0.5) * sstep(1 - ln, 1.0, ph)
        acid = V(.15, .75, .05) + (V(.8, 1, .35) - V(.15, .75, .05)) * (drip ** 3)[..., None]
        b = emit(b, acid, drip * 0.85)
        sheen = sstep(0.5, 0.9, luma(b)) * (0.5 + 0.5 * np.sin(t * 2.2 + py * 0.15))
        b = emit(b, V(.45, 1, .2), sheen * 0.3)
    elif T == 'blue':
        ep = np.floor(t * 14)
        burst = float(hsh(np.array(np.floor(t * 3)), np.array(1.7)) >= 0.4)
        core = np.zeros_like(px); halo = np.zeros_like(px)
        for i in range(2):
            base = ts[1] * (0.15 + 0.7 * hsh(np.array(ep), np.array(i + 3.1)))
            wob = (noise(px / 4, ep * 1.3 + i * 9.0 + 0 * px) - 0.5) * ts[1] * 0.4
            d = np.abs(py - base - wob)
            core = np.maximum(core, 1 - sstep(0, 1.2, d)); halo = np.maximum(halo, 1 - sstep(0, 5, d))
        core *= burst; halo *= burst
        e = s.edges[1.5]
        b = emit(b, V(.25, .5, 1), np.maximum(halo * 0.35, e * (0.3 + 0.4 * burst)))
        b = emit(b, V(.85, .95, 1), core)
    elif T == 'purple':
        v1 = ridge(noise(px / 7, py / 7 + t * 0.15), 7)
        v2 = ridge(noise(px / 3.5 - t * 0.1, py / 3.5), 9) * 0.6
        v = np.maximum(v1, v2)
        wave = 0.5 + 0.5 * np.sin(py * 0.3 + t * 4.5)
        dark = 1 - sstep(0.25, 0.75, luma(b))
        c = V(.55, .12, 1) + (V(1, .45, .9) - V(.55, .12, 1)) * wave[..., None]
        b = emit(b, c, v * dark * (0.3 + 0.7 * wave))
    elif T == 'cyan':
        l = luma(b)
        n = noise(px / 6, py / 6)
        creep = 0.42 + 0.12 * np.sin(t * 0.7)
        ice = sstep(creep, creep + 0.15, n)
        front = sstep(creep, creep + 0.04, n) - sstep(creep + 0.05, creep + 0.12, n)
        ic = V(.35, .7, .95) + (V(.9, .98, 1) - V(.35, .7, .95)) * l[..., None]
        b = b + (ic - b) * (ice * 0.7)[..., None]
        e = s.edges[1.5]
        b = emit(b, V(.7, .95, 1), np.maximum(front * 0.6, e * 0.45))
        g = hsh(px + np.floor(t * 1.5) * 13, py + np.floor(t * 1.5) * 13)
        tw = (g >= 0.985) * (0.5 + 0.5 * np.sin(t * 9 + g * 50))
        b = emit(b, V(1, 1, 1), tw * ice)
    elif T == 'brown':
        e = s.edges[1.5]
        r = np.hypot(px - ts[0] * 0.5, py - ts[1] * 0.45) / ts.max()
        w = fract(t * 0.55)
        ring = (1 - sstep(0, 0.05, np.abs(r - w * 0.7))) * (1 - w)
        beat = (0.5 + 0.5 * np.sin(t * 3.45)) ** 4
        b = emit(b, V(.35, 1, .45), np.maximum(e * (0.25 + 0.55 * beat), ring * 0.55))
    elif T == 'yellow':
        up = 1 - py / ts[1]
        zone = 1 - sstep(0.2, 0.55, up)
        qx, qy = px / 4, py / 4 + t * 3.5
        f = noise(qx, qy) * 0.65 + noise(qx * 2.1 + 5, qy * 2.1 + 5) * 0.35
        heat = f * (0.45 + 0.75 * zone) * zone
        flame = sstep(0.22, 0.6, heat)
        fc = V(1, .3, .03) + (V(1, .8, .25) - V(1, .3, .03)) * sstep(0.4, 0.7, heat)[..., None]
        fc = fc + (V(1, .97, .85) - fc) * sstep(0.7, 0.9, heat)[..., None]
        b = emit(b, fc, flame * 0.9)
    elif T == 'fireblu':
        e = s.edges[2.0]
        side = sstep(0.35, 0.65, px / ts[0])
        c = V(.975, .28, .295) + (C - V(.975, .28, .295)) * side[..., None]
        fl = 0.6 + 0.4 * noise(py / 3 + t * 7, side * 7)
        b = emit(b, c, e * fl)
        b = emit(b, c, 0.1 * (0.5 + 0.5 * np.sin(t * 2.5 + side * np.pi)))
    elif T == 'gray':
        l = luma(b)
        stone = l[..., None] * V(.95, .97, 1.02) + ((hsh(px, py) - 0.5) * 0.12)[..., None]
        crack = (1 - sstep(0, 0.04, np.abs(noise(px / 9, py / 9) - 0.5))) * (noise(px / 4.5 + 11, py / 4.5 + 11) >= 0.45)
        stone = stone * (1 - crack * 0.65)[..., None]
        b = b + (np.maximum(stone, 0) - b) * 0.88
    elif T == 'red':
        tt = fract(t * 1.1)
        beat = np.exp(-tt * 14) + 0.6 * (tt >= 0.22) * np.exp(-(tt - 0.22) * 14)
        redness = np.clip((b[..., 0] - np.maximum(b[..., 1], b[..., 2])) * 2.5, 0, 1)
        veins = ridge(noise(px / 6, py / 6), 8) * redness
        e = s.edges[1.5]
        b = emit(b, V(1, .12, .05), np.maximum(redness * (0.15 + 0.45 * beat), e * (0.2 + 0.6 * beat)))
        b = emit(b, V(1, .45, .2), veins * (0.3 + 0.7 * beat))
    elif T == 'abyss':
        y = py / ts[1]
        band = 1 - sstep(0, 0.07, np.abs(y - (fract(t / 2.6) * 1.4 - 0.2)))
        drawn = drawn & ~((band > 0.5) & ((np.floor(px) + np.floor(py)) % 2 > 0.5))
        scan = (fract((py + t * 10) / 4) >= 0.75).astype(float)
        l = luma(b)
        sv = hsh(px + 3.7, py + 3.7)
        star = (sv >= 0.985) * (1 - sstep(0.15, 0.45, l)) * (0.5 + 0.5 * np.sin(t * 3 + sv * 60))
        b = b + (b * V(.6, .5, 1.15) - b) * 0.5
        b = emit(b, V(.55, .35, 1), np.maximum(scan * 0.25, band * 0.6))
        b = emit(b, V(.9, .9, 1), star)
    elif T == 'black':
        e = s.edges[2.0]
        b = b * 0.8
        b = b + (C * 0.08 - b) * (e * 0.6)[..., None]
        b = emit(b, C, e * 0.25 * (0.6 + 0.4 * np.sin(t * 1.3)))
        r = ridge(noise(px / 8 + t * 0.05, py / 8 + t * 0.08), 10)
        glow = 0.5 + 0.5 * np.sin(t * 1.2 + py * 0.08)
        c = V(.9, .2, .02) + (V(1, .6, .15) - V(.9, .2, .02)) * glow[..., None]
        b = emit(b, c, np.minimum(1, r * glow * 0.9))
    elif T == 'white':
        e = s.edges[2.0]
        b = b + ((b + (C - b) * 0.25) - b) * 0.5
        b = emit(b, C, e * (0.7 + 0.3 * np.sin(t * 2.2)))
        diag = (px / ts[0] + py / ts[1]) * 0.5
        glint = 1 - sstep(0, 0.05, np.abs(diag - (fract(t / 3) * 2 - 0.5)))
        b = emit(b, C, glint * 0.6)
    return np.clip(b, 0, 1), drawn


def find_sprites(img, kind):
    diff = np.abs(img.astype(int) - BG).max(-1)
    mask = diff > 10
    def is_line(y):                                    # the row lines (page, not sprite): the same grey right across
        for sep in ([28, 28, 34], [34, 34, 40]):
            if all(np.abs(img[y, x].astype(int) - sep).max() < 4 for x in (95, 600, 1000, 1185)): return True
        return False
    line_rows = [y for y in range(img.shape[0]) if is_line(y)]
    mask[line_rows] = False
    out = []
    if kind == 'grid':
        # tier columns: the header labels' centres (pages 03 and 04 share the grid)
        cx = np.array([326 + i * (1157 - 326) / 12 for i in range(13)])
        lab, n = ndimage.label(mask[225:1600, 285:1200], structure=np.ones((3, 3)))
        for i, sl in enumerate(ndimage.find_objects(lab)):
            y0, y1 = sl[0].start + 225, sl[0].stop + 225
            x0, x1 = sl[1].start + 285, sl[1].stop + 285
            if (y1 - y0) < 3 and (x1 - x0) > 200: continue        # a row line
            if (y1 - y0) * (x1 - x0) < 30: continue
            pass
        # assign per column band: each pixel to its nearest column; one sprite per (row band, column)
        lines = [y for y in line_rows if 225 <= y < 1600]
        rows = []
        top = 222
        for y in lines:
            if y - top > 20: rows.append((top, y))
            top = y + 1
        half = (cx[1] - cx[0]) / 2
        for (y0, y1) in rows:
            for k in range(1, 13):
                x0, x1 = int(cx[k] - half), int(cx[k] + half) + 1
                m = mask[y0:y1, x0:x1]
                if m.sum() < 30: continue
                ys, xs = np.nonzero(m)
                box = (y0 + ys.min(), y0 + ys.max() + 1, x0 + xs.min(), x0 + xs.max() + 1)
                cm = np.zeros_like(mask); cm[y0:y1, x0:x1] = mask[y0:y1, x0:x1]
                out.append(Spr(img, cm, box, TIERS[k]))
    else:
        # the ladder: one icon a row, x 100..200; rows in ladder order
        sub = mask[370:1600, 100:200]
        lab, n = ndimage.label(ndimage.binary_dilation(sub, iterations=3))
        sls = sorted(ndimage.find_objects(lab), key=lambda s: s[0].start)
        sls = [s for s in sls if (s[0].stop - s[0].start) > 30]
        assert len(sls) == 13, len(sls)
        for k, sl in enumerate(sls):
            if k == 0: continue
            y0, y1, x0, x1 = sl[0].start + 370, sl[0].stop + 370, sl[1].start + 100, sl[1].stop + 100
            cm = np.zeros_like(mask); cm[y0:y1, x0:x1] = mask[y0:y1, x0:x1]
            ys, xs = np.nonzero(cm[y0:y1, x0:x1])
            out.append(Spr(img, cm, (y0 + ys.min(), y0 + ys.max() + 1, x0 + xs.min(), x0 + xs.max() + 1), TIERS[k]))
    return out


def main():
    src, kind, stem = sys.argv[1], sys.argv[2], sys.argv[3]
    img = np.asarray(Image.open(src).convert('RGB')).copy()
    if kind == 'ladder':
        img[185:290, 85:1200] = BG                       # the paragraph under THE LADDER (owner 12:55: no text)
    sprites = find_sprites(img, kind)
    print(len(sprites), 'sprites')
    n = int(FPS * SECS)
    frames = []
    for f in range(n):
        t = 10.0 + f / FPS
        fr = img.copy()
        for s in sprites:
            rgb, drawn = look(s, t)
            y0, y1, x0, x1 = s.box
            reg = fr[y0:y1, x0:x1]
            pix = (rgb * 255 + 0.5).astype(np.uint8)
            reg[s.m] = np.where(drawn[s.m][:, None], pix[s.m], BG.astype(np.uint8))
        frames.append(fr)
    Image.fromarray(frames[0]).save(stem + '.png')
    write_gif(frames, stem + '.gif', int(1000 // FPS))


def write_gif(frames, path, ms):
    # one palette for every frame (the still plus samples of the moving pixels), then each frame after the first
    # draws only the pixels that changed (the rest transparent): small and no shimmer on the page
    still = Image.fromarray(frames[0])
    moving = np.any(np.stack(frames) != frames[0][None], axis=(0, 3))
    samp = np.concatenate([frames[0].reshape(-1, 3)[::7]] + [fr[moving] for fr in frames[::4]])
    side = int(np.ceil(np.sqrt(len(samp))))
    pad = np.zeros((side * side, 3), np.uint8); pad[:len(samp)] = samp; pad[len(samp):] = samp[0]
    pal = Image.fromarray(pad.reshape(side, side, 3)).quantize(255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    idx = [np.asarray(Image.fromarray(fr).quantize(palette=pal, dither=Image.Dither.NONE)) for fr in frames]
    palette = pal.getpalette()[:765] + [0, 0, 0]
    out = []
    for i, a in enumerate(idx):
        b = a.copy()
        if i: b[a == idx[i - 1]] = 255
        im = Image.fromarray(b, 'P'); im.putpalette(palette)
        out.append(im)
    # the loop back to frame 0 must also draw: frame 0 is full, so it repaints everything
    out[0].save(path, save_all=True, append_images=out[1:], duration=ms, loop=0, disposal=1, transparency=255,
                optimize=False)


if __name__ == '__main__':
    main()
