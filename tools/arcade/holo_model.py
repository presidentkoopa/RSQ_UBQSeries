#!/usr/bin/env python3
"""holo_model.py -- the holograms' two models (ArcadeSystems/zscript/rsqas/hologram.zs): sixteen level sheets, lowest first, 64 high all told, the lowest at 4 and
the highest at 64. A sheet is as large as the picture in the room, and AROUND wider on every side: a line of sight can come in under a sheet's edge."""
import os, struct
SHEETS, AROUND = 16, 24
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ArcadeSystems', 'models', 'rsqas')
for name, w, d in (('holo_wide', 352, 216), ('holo_half', 180, 216)):
    x, y = w / 2 + AROUND, d / 2 + AROUND
    tri = st = xyz = b''
    for i in range(SHEETS):
        z = 64 * (i + 1) / SHEETS
        tri += struct.pack('<6i', *[4 * i + k for k in (0, 1, 2, 0, 2, 3)])
        for px, py in ((-x, -y), (x, -y), (x, y), (-x, y)):
            st += struct.pack('<2f', .5 + px / w, .5 - py / d)
            xyz += struct.pack('<3hH', round(px * 64), round(py * 64), round(z * 64), 0)
    sh = struct.pack('<64si', name.encode(), 0)
    ot = 108; osh = ot + len(tri); ost = osh + len(sh); ox = ost + len(st); oe = ox + len(xyz)
    surf = struct.pack('<4s64s10i', b'IDP3', name.encode(), 0, 1, 1, 4 * SHEETS, 2 * SHEETS, ot, osh, ost, ox, oe) + tri + sh + st + xyz
    fr = struct.pack('<10f16s', -x, -y, 0, x, y, 64, 0, 0, 0, (x * x + y * y + 4096) ** .5, b'f0')
    a = 108 + len(fr)
    open(os.path.join(out, name + '.md3'), 'wb').write(struct.pack('<4si64s9i', b'IDP3', 15, name.encode(), 0, 1, 0, 1, 0, 108, a, a, a + len(surf)) + fr + surf)
    print(name, 4 * SHEETS, 'points')
