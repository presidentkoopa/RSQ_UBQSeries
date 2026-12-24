#!/usr/bin/env python3
"""TEST ONLY. Beside run.sh: keeps the picture asked for by each "X SHOT name" line, throws the other frames away at once, and stops the engine at "X END", at a script error, or when the log has stood still for five minutes."""
import glob, os, re, subprocess, sys, time
from PIL import Image
O = sys.argv[1]; L = O + '/run.log'; S = O + '/shots'; os.makedirs(S, exist_ok=True); [os.remove(f) for f in glob.glob(S + '/*')]; at = 0; want = []; t0 = time.time(); last = time.time(); stop = 0
if os.path.exists(O + '/over'): os.remove(O + '/over')
while True:
    if os.path.exists(L):
        b = open(L, 'rb').read(); new = b[at:].decode('latin1'); cut = new.rfind('\n') + 1
        if cut:
            at += len(new[:cut].encode('latin1')); last = time.time()
            for l in new[:cut].split('\n'):
                m = re.search(r'X SHOT (\w+)', l)
                if m: want.append([m[1], time.time(), len(glob.glob(O + '/frames/*.ppm')) and max(glob.glob(O + '/frames/*.ppm'))])
                if 'X END' in l: stop = time.time() + 6
                if 'VM execution aborted' in l or 'Script error' in l and 'gldefs' not in l.lower(): stop = stop or time.time() + 8
    F = sorted(glob.glob(O + '/frames/*.ppm'))
    for w in want[:]:
        g = [f for f in F if not w[2] or f > w[2]]
        if len(g) >= 3:                                  # (the third after: the frame before it is whole)
            try: Image.open(g[1]).convert('RGB').save('%s/%s.png' % (S, w[0])); want.remove(w)
            except Exception: pass
    keep = min([w[2] or '' for w in want], default=None)
    for f in F[:-3]:
        if keep is None or f < keep: os.remove(f)
    if not stop and time.time() - last > 300: stop = time.time(); open(O + '/stuck', 'w').write('the log stood still')
    if stop and time.time() > stop: subprocess.run(['pkill', '-f', r'^\S*qz(doom)? .*' + O + '/run.log'])          # (the engine alone, not a shell that names the log)
    if os.path.exists(O + '/over'): break
    time.sleep(.25)
for f in glob.glob(O + '/frames/*.ppm'): os.remove(f)
print('watched %d s, pictures: %d' % (time.time() - t0, len(glob.glob(S + '/*.png'))))
