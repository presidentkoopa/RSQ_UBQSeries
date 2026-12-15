"""Cut fresh lineup captures into /tmp/banner_x/cutx/<Class>_sNN_FF.png, the same way /tmp/cutfam was cut
(verified pixel-exact against cutfam Imp: flat room colour keyed out, the connected part at screen centre, 6 px pad).
26 frames spread evenly over the settled part of the run (camera arrived, monster full size)."""
import sys, glob, os
import numpy as np
from PIL import Image
from scipy import ndimage

BG = np.array([52, 38, 20])
PAD = 6

def comp(p):
    a = np.asarray(Image.open(p).convert('RGB'))
    m = np.abs(a.astype(int) - BG).sum(2) > 0
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    c = lab[:, 560:640]
    if not (c > 0).any(): return a, None
    k = np.bincount(c[c > 0]).argmax()
    return a, lab == k

def cut(cls, slot, src, dst):
    fs = sorted(glob.glob(src + '/f*.ppm'))
    info = []
    for p in fs:
        a, m = comp(p)
        if m is None or m.all() or m.sum() > 0.6 * m.size: info.append(None); continue
        ys, xs = np.nonzero(m)
        info.append((ys.min(), ys.max(), xs.min(), xs.max(), m.sum()))
    hs = [i[1] - i[0] if i else 0 for i in info]
    ref = np.median([h for h in hs[len(hs) // 2:] if h])
    good = [i for i, h in enumerate(hs) if h >= 0.95 * ref and h <= 1.1 * ref]
    # the settled run: from the first good frame after which all (but a few) are good
    st = next(i for i in range(len(fs)) if sum(1 for g in good if g >= i) >= 0.95 * (len(fs) - i))
    st = max(st, good[0]) + 2
    run = [g for g in good if g >= st and g <= len(fs) - 3]
    pick = [run[round(k * (len(run) - 1) / 25)] for k in range(26)]
    os.makedirs(dst, exist_ok=True)
    cm = [comp(fs[f]) for f in pick]
    # one screen-fixed crop for all frames (the union box + 6 px), as cutfam: overlays stay put frame to frame
    ys0 = min(np.nonzero(m)[0].min() for _, m in cm); ys1 = max(np.nonzero(m)[0].max() for _, m in cm)
    xs0 = min(np.nonzero(m)[1].min() for _, m in cm); xs1 = max(np.nonzero(m)[1].max() for _, m in cm)
    y0, y1, x0, x1 = ys0 - PAD, ys1 + 1 + PAD, xs0 - PAD, xs1 + 1 + PAD
    for k, (a, m) in enumerate(cm):
        o = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
        sub = m[max(y0, 0):y1, max(x0, 0):x1]
        oy, ox = max(y0, 0) - y0, max(x0, 0) - x0
        o[oy:oy + sub.shape[0], ox:ox + sub.shape[1], :3][sub] = a[max(y0, 0):y1, max(x0, 0):x1][sub]
        o[oy:oy + sub.shape[0], ox:ox + sub.shape[1], 3][sub] = 255
        Image.fromarray(o, 'RGBA').save('%s/%s_s%02d_%02d.png' % (dst, cls, slot, k))
    print(cls, 'frames', len(fs), 'settled from', st, 'run', len(run), 'picked', pick[0], '..', pick[-1],
          'size', (x1 - x0, y1 - y0))

if __name__ == '__main__':
    for a in sys.argv[1:]:
        cls, slot = a.split(':')
        cut(cls, int(slot), '/tmp/banner_x/cap/' + cls, '/tmp/banner_x/cutx')
