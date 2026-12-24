"""TEST ONLY. sheets.py <log> <folder of f00000.jpg> <out folder>: one sheet of up to 12 frames a scene, evenly spread, so that a
person can LOOK at each scene. A scene's frames are found by the QZSTATE line room.sh puts after every rsqco_ck."""
import re, sys, glob, os
from PIL import Image, ImageDraw
log, shots, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)
marks, cur = [], None
for l in open(log, errors='replace'):
    m = re.search(r'(?:CK|ROOM) ===== scene (\d+) begins', l)
    if m: cur = int(m.group(1))
    m = re.match(r'QZSTATE t(\d+) frame (\d+)', l)
    if m: marks.append((int(m.group(2)), cur))
files = [(int(os.path.basename(f)[1:-4]), f) for f in sorted(glob.glob(shots + '/f*.jpg'))]
# the state line comes BEFORE the scene's own line (the handler sees the cvar a tic later): name each stretch by the next scene line
names, seen = [], set()
for l in open(log, errors='replace'):
    m = re.search(r'(?:CK|ROOM) ===== scene (\d+) begins at tic (\d+)', l)
    if m and m.group(1) != '0' and m.group(2) not in seen: seen.add(m.group(2)); names.append(int(m.group(1)))   # (two packs may both announce a scene; 0 is not stamped)
starts = [f for f, _ in marks][1:1 + len(names)]
for i, (st, n) in enumerate(zip(starts, names)):
    end = starts[i + 1] if i + 1 < len(starts) else 10 ** 9
    fs = [f for k, f in files if st <= k < end]
    if not fs: print('scene', n, 'NO FRAMES'); continue
    pick = fs if len(fs) <= 12 else [fs[int(j * (len(fs) - 1) / 11)] for j in range(12)]
    s = Image.new('RGB', (6 * 240, ((len(pick) + 5) // 6) * 240))
    for j, f in enumerate(pick): s.paste(Image.open(f).resize((240, 240)), ((j % 6) * 240, (j // 6) * 240))
    ImageDraw.Draw(s).text((4, 4), 'scene %d' % n, fill=(255, 255, 0))
    s.save(os.path.join(out, '%02d_scene%02d.jpg' % (i, n)), quality=82)
    print('scene %d: %d frames' % (n, len(fs)))
