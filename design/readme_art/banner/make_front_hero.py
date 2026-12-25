"""The front page's hero (2026-12-25): make_front_hero.py <repo> <the 1504x1176 ModDB banner gif> <out gif>
Takes the big banner's animated lineup as it is, pixel for pixel, and redraws only its type: DOOM in its red, ARCADE in
the blue VR had. No VR line, no RADIANT SILVERGUN line, and the empty rows they leave are cut."""
import sys
import numpy as np
from PIL import Image
REPO, SRC, OUT = sys.argv[1:4]
sys.argv = ['x', REPO]
exec(open(REPO + '/design/readme_art/readme_art_lib.py').read().split("if __name__")[0])     # word, COL
RED_HOT, CYAN_HOT = ((235, 50, 40), (255, 160, 120)), ((70, 215, 240), (205, 255, 255))      # make_banner_big.py's
BG, BAR, K, GAP = (11, 11, 14), 16, 9, 68
TOP, CUT0, FOOT = 60, 424, 1056          # the title's row; the lineup starts under CUT0; the floor ends at FOOT
def line(hot):
    a = word('DOOM', RED_HOT if hot else COL['red'], K); b = word('ARCADE', CYAN_HOT if hot else COL['cyan'], K)
    c = Image.new('RGBA', (a.width + GAP + b.width, max(a.height, b.height)))
    c.alpha_composite(a, (0, 0)); c.alpha_composite(b, (a.width + GAP, 0)); return c
L = {h: line(h) for h in (False, True)}
im = Image.open(SRC); W = im.width; head = TOP + L[False].height + 34; H = head + FOOT - CUT0
out, dur = [], []
for f in range(im.n_frames):
    im.seek(f); src = im.convert('RGB'); dur.append(im.info['duration'])
    c = Image.new('RGBA', (W, H), BG + (255,)); c.paste(src.crop((0, 0, W, BAR)), (0, 0)); c.paste(src.crop((0, CUT0, W, FOOT)), (0, head))
    t = L[f in (0, 1, 4, 5)]; c.alpha_composite(t, ((W - t.width) // 2, TOP)); out.append(np.asarray(c.convert('RGB')))
# one palette for all: the lineup's own colours exactly, then the type's, most used first; what is over goes to its nearest
key = lambda a: (a[..., 0].astype(int) << 16) | (a[..., 1].astype(int) << 8) | a[..., 2]
ks = [key(a) for a in out]
lineup = np.unique(np.concatenate([np.unique(k[head:]) for k in ks] + [np.unique(k[:BAR]) for k in ks]))
u, n = np.unique(np.concatenate([k[BAR:head].ravel() for k in ks]), return_counts=True)
extra = [c for c in u[np.argsort(-n)] if c not in set(lineup)]
pal = np.array(list(lineup) + extra[:255 - len(lineup)]); print(len(lineup), 'lineup colours,', len(extra), 'type colours,', max(0, len(lineup) + len(extra) - 255), 'to the nearest')
rgb = lambda c: np.stack([(c >> 16) & 255, (c >> 8) & 255, c & 255], -1)
allk = np.unique(np.concatenate([np.unique(k) for k in ks])); near = np.array([np.argmin(((rgb(pal) - rgb(c)) ** 2).sum(1)) for c in allk], np.uint8)
flat = [int(v) for c in rgb(pal) for v in c]; flat += [0] * (768 - len(flat)); CLEAR = 255
idx = [near[np.searchsorted(allk, k)] for k in ks]
# written by hand, so that only what changed is stored
from PIL import GifImagePlugin as G
import io, struct
def lzw(a):
    q = Image.fromarray(a, 'P'); q.putpalette(flat); b = io.BytesIO(); q.save(b, 'GIF', optimize=False, interlace=0); d = b.getvalue()
    i = 13 + 3 * 2 ** ((d[10] & 7) + 1)
    while d[i] == 0x21:
        i += 2
        while d[i]: i += d[i] + 1
        i += 1
    assert d[i] == 0x2C and not d[i + 9] & 0x80 and 2 ** ((d[10] & 7) + 1) == 256
    return d[i + 10:-1]
with open(OUT, 'wb') as fo:
    fo.write(b'GIF89a' + struct.pack('<HHBBB', W, H, 0xF7, 0, 0) + bytes(flat) + b'!\xff\x0bNETSCAPE2.0\x03\x01\0\0\0')
    prev = None
    for a, ms in zip(idx, dur):
        x0, y0, x1, y1, d = 0, 0, W, H, a
        if prev is not None:
            ch = a != prev; ys, xs = np.nonzero(ch)
            if len(ys): x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
            else: x1 = y1 = 1
            d = np.where(ch, a, CLEAR)[y0:y1, x0:x1].astype(np.uint8)
        data = lzw(np.ascontiguousarray(d))
        fo.write(b'!\xf9\x04' + struct.pack('<BHBB', 5 if prev is not None else 4, ms // 10, CLEAR, 0) + b',' + struct.pack('<HHHHB', x0, y0, x1 - x0, y1 - y0, 0) + data); prev = a
    fo.write(b';')
print((W, H), len(idx), 'frames')
