#!/usr/bin/env python3
"""mkroom.py <out folder> -- a stand-in IWAD and a mirror room for the series' test rig (tools/rig). TEST ONLY, never ships.

Writes two files, made from nothing but this script (no id Software data):
    doom2.wad        an IWAD the engine accepts as Doom 2: a made-up palette, its colormap, and MAP01, one room
                     232 x 256 units, 128 high, whose east wall is a mirror (Line_Mirror, special 182). The player
                     starts facing it, 72 units away, so every frame shows the body twice: through the eyes and whole.
    rsqav_room.pk3   the room's two textures (a grid, so limbs can be judged against straight lines)
There are no monsters, weapons or sounds in it, so the log is full of "unknown texture" lines from the engine's own
menus: they mean nothing here.
"""
import os, struct, sys, zipfile, io
from PIL import Image, ImageDraw
out = sys.argv[1] if len(sys.argv) > 1 else '.'
os.makedirs(out, exist_ok=True)

# a palette of 16 ramps of 16 shades: enough for the engine's own colour lookups to find something near
pal = []
BASE = [(255, 255, 255), (255, 102, 102), (255, 170, 102), (255, 236, 120), (150, 255, 120), (102, 255, 190), (110, 220, 255), (120, 150, 255),
        (190, 120, 255), (255, 120, 220), (200, 170, 130), (150, 160, 120), (130, 150, 170), (170, 130, 130), (120, 120, 120), (255, 200, 170)]
for r, g, b in BASE:
    for i in range(16):
        k = (i + 1) / 16.0
        pal.append((int(r * k), int(g * k), int(b * k)))
playpal = bytes(c for p in pal for c in p) * 14
def near(r, g, b):
    return min(range(256), key=lambda i: (pal[i][0] - r) ** 2 + (pal[i][1] - g) ** 2 + (pal[i][2] - b) ** 2)
cmap = bytearray()
for lvl in range(32):                                  # 32 light levels, then the invulnerability map and a black one
    f = 1.0 - lvl / 32.0
    cmap += bytes(near(int(r * f), int(g * f), int(b * f)) for r, g, b in pal)
cmap += bytes(near(*(3 * (255 - int(0.3 * r + 0.59 * g + 0.11 * b),))) for r, g, b in pal)
cmap += bytes(near(0, 0, 0) for _ in pal)

textmap = '''namespace = "zdoom";
vertex { x = -160.0; y = -128.0; }
vertex { x = -160.0; y = 128.0; }
vertex { x = 72.0; y = 128.0; }
vertex { x = 72.0; y = -128.0; }
linedef { v1 = 0; v2 = 1; sidefront = 0; blocking = true; }
linedef { v1 = 1; v2 = 2; sidefront = 1; blocking = true; }
linedef { v1 = 2; v2 = 3; sidefront = 2; blocking = true; special = 182; }
linedef { v1 = 3; v2 = 0; sidefront = 3; blocking = true; }
sidedef { sector = 0; texturemiddle = "RQWALL"; }
sidedef { sector = 0; texturemiddle = "RQWALL"; }
sidedef { sector = 0; texturemiddle = "RQWALL"; }
sidedef { sector = 0; texturemiddle = "RQWALL"; }
sector { heightfloor = 0; heightceiling = 128; texturefloor = "RQFLOOR"; textureceiling = "RQFLOOR"; lightlevel = 240; }
thing { x = 0.0; y = 0.0; angle = 0; type = 1; skill1=true;skill2=true;skill3=true;skill4=true;skill5=true;single=true;dm=true;coop=true; }
'''.encode()
lumps = [('PLAYPAL', playpal), ('COLORMAP', bytes(cmap)), ('MAP01', b''), ('TEXTMAP', textmap), ('ENDMAP', b'')]
data = b''; table = b''; at = 12
for name, d in lumps:
    table += struct.pack('<ii8s', at, len(d), name.encode()); data += d; at += len(d)
open(os.path.join(out, 'doom2.wad'), 'wb').write(struct.pack('<4sii', b'IWAD', len(lumps), 12 + len(data)) + data + table)

def grid(base, line):
    im = Image.new('RGB', (64, 64), base); d = ImageDraw.Draw(im)
    d.line([(0, 0), (63, 0)], fill=line); d.line([(0, 0), (0, 63)], fill=line)
    b = io.BytesIO(); im.save(b, 'PNG'); return b.getvalue()
with zipfile.ZipFile(os.path.join(out, 'rsqav_room.pk3'), 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('textures/RQWALL.png', grid((112, 118, 138), (170, 178, 200)))
    z.writestr('textures/RQFLOOR.png', grid((92, 88, 80), (140, 134, 120)))
print('wrote doom2.wad and rsqav_room.pk3 in', out)
