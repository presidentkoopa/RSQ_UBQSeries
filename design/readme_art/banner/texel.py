import numpy as np
from PIL import Image
def texel(paths):
    """engine texel size in capture pixels: the commonest short run length of identical colour along rows/cols"""
    runs = []
    for p in paths:
        a = np.asarray(Image.open(p).convert('RGBA')).astype(int)
        for arr in (a, a.transpose(1, 0, 2)):
            for row in arr[::3]:
                ok = row[:, 3] > 0
                key = row[:, 0] * 65536 + row[:, 1] * 256 + row[:, 2]
                key[~ok] = -1
                ch = np.nonzero(np.diff(key) != 0)[0]
                r = np.diff(ch)
                v = key[ch[:-1] + 1]
                runs += list(r[v >= 0])
    h = np.bincount(np.array(runs), minlength=40)[:40]
    # a texel of non-integer size t shows up as runs of floor(t)/ceil(t) (plus jitter): the best 3-bin window
    lo = max(range(2, 36), key=lambda k: h[k:k + 3].sum())
    k = np.arange(lo, lo + 3)
    t = (k * h[lo:lo + 3]).sum() / h[lo:lo + 3].sum()
    return t, h[:20]
if __name__ == '__main__':
    import sys
    for c in sys.argv[1:]:
        d = '/tmp/cutfam' if 'cutx' not in c else ''
        print(c, texel([c % f for f in (5, 15)]))
