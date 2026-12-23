#!/usr/bin/env python3
"""TOOL ONLY. Last step after any forging: the big skins of ArcadeSystems/models/rsqas go from .png to .jpg (a pack over 100 MB cannot go to GitHub), and MODELDEF.* and
GLDEFS.neon are pointed at them. Safe to run again.    slim.py"""
import glob, os, re
from PIL import Image
A = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'ArcadeSystems')) + '/'; M = A + 'models/rsqas/'
for f in sorted(os.listdir(M)):
    p = M + f
    if f.endswith('.png') and f != 'arcade_game.png' and os.path.getsize(p) > 300000:
        im = Image.open(p)
        if im.mode in ('RGBA', 'LA') and im.getchannel('A').getextrema()[0] < 255: continue
        im.convert('RGB').save(p[:-4] + '.jpg', quality=93, subsampling=0); os.remove(p)
done = [f[:-4] for f in os.listdir(M) if f.endswith('.jpg')]
for g in glob.glob(A + 'MODELDEF*') + [A + 'GLDEFS.neon']:
    s = open(g).read(); t = s
    for d in done: t = re.sub(r'(["/])%s\.png"' % re.escape(d), r'\1%s.jpg"' % d, t)
    if t != s: open(g, 'w').write(t)
