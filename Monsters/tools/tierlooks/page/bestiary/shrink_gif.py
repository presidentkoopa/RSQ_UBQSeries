"""re-encode a GIF under a size cap: keep every Nth frame (longer delay), one palette, unchanged pixels transparent"""
import sys, os
import numpy as np
from PIL import Image, ImageSequence
sys.path.insert(0, '/tmp/pages')
from make_live_tiers import write_gif
src, dst, cap = sys.argv[1], sys.argv[2], float(sys.argv[3]) * 1e6
g = Image.open(src)
fr = [np.asarray(f.convert('RGB')).copy() for f in ImageSequence.Iterator(g)]
ms = g.info.get('duration', 90)
for step in (1, 2, 3, 4):
    write_gif(fr[::step], dst, ms * step)
    sz = os.path.getsize(dst)
    print(src, 'step', step, len(fr[::step]), 'frames', ms * step, 'ms', sz)
    if sz <= cap: break
