#!/usr/bin/env python3
# sheet.py <run> <out.png> <tic0> <tic1> [cols] [x0 y0 x1 y1 as shares] [step]   a strip of the frames between two game tics (TEST ONLY)
import sys, re, glob, os
from PIL import Image, ImageDraw
run, out, t0, t1 = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
cols = int(sys.argv[5]) if len(sys.argv) > 5 else 8
box = [float(v) for v in sys.argv[6:10]] if len(sys.argv) > 9 else [0.2, 0.2, 0.8, 0.85]
step = int(sys.argv[10]) if len(sys.argv) > 10 else 1
D = '/home/claude/rigdata'
every = int(os.environ.get('EVERY', '3'))
pts = [(int(a), int(b)) for a, b in re.findall(r'QZSTATE t(\d+) frame (\d+)', open(f'{D}/logs/{run}.log', errors='replace').read())]
def frame(t):
    for (ta, fa), (tb, fb) in zip(pts, pts[1:]):
        if ta <= t <= tb: return fa + (t - ta) * (fb - fa) / (tb - ta)
    (ta, fa), (tb, fb) = (pts[0], pts[1]) if t < pts[0][0] else (pts[-2], pts[-1])
    return fa + (t - ta) * (fb - fa) / (tb - ta)
fs = sorted(glob.glob(f'{D}/shots/{run}/*.jpg'))
i0, i1 = max(0, int(frame(t0) / every)), min(len(fs) - 1, int(frame(t1) / every) + 1)
sel = fs[i0:i1 + 1:step]
if not sel: sys.exit('no frames')
im0 = Image.open(sel[0]); w, h = im0.size
bx = (int(w * box[0]), int(h * box[1]), int(w * box[2]), int(h * box[3]))
cw = 1900 // cols; ch = int(cw * (bx[3] - bx[1]) / (bx[2] - bx[0])); rows = (len(sel) + cols - 1) // cols
sh = Image.new('RGB', (cols * cw, rows * ch))
for i, f in enumerate(sel): sh.paste(Image.open(f).crop(bx).resize((cw, ch)), ((i % cols) * cw, (i // cols) * ch))
sh.save(out); print(out, len(sel), 'frames', w, 'x', h, 'files', i0, 'to', i1)
