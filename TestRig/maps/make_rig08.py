#!/usr/bin/env python3
"""make_rig08.py -- writes TestRig/maps/rig08.wad: THE LEDGE ROOM, for RSQ Texture Lights' neon seams (field.glsl
RF_Ledge, RF_Opening: the lines on ledges and at the sides of openings). UDMF, Doom 2 textures. Test only.

    python3 TestRig/maps/make_rig08.py

MAP01: one room (x -512..512, y -384..384, floor 0, ceiling 192, light 104; the two openings' yards 255). Along its north side, west to east:
  a SHALLOW SHELF   floor 40, x -400..-240, y 300..308: 8 deep and off the 16 unit grid, so no texel's middle is in it
  STAIRS            four treads 8 deep, x -160..-32, y 300..332, floors 16 32 48 64
  a WINDOW          in the flat north wall, x 64..224, sill 48, lintel 144, a yard 64 deep behind it, open to the sky
                    (so the sun comes in: the one-sun and Day Length tests)
  a SLIT            a window 16 wide, x 320..336, sill 48, lintel 144, 32 deep
The player starts at (0, -100) facing north.
"""
import os, struct
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'rig08.wad')
verts, lines, sides, sectors = {}, [], [], []
def V(x, y):
    if (x, y) not in verts: verts[(x, y)] = len(verts)
    return verts[(x, y)]
def S(sector, mid='-', top='-', bot='-'): sides.append((sector, mid, top, bot)); return len(sides) - 1
def W(a, b, sec, tex='STARTAN2'): lines.append((V(*a), V(*b), S(sec, tex), None))                    # a wall: sec on the right of a -> b
def T(a, b, front, back, tex='BROWN96'): lines.append((V(*a), V(*b), S(front, '-', tex, tex), S(back, '-', tex, tex)))   # two-sided
ROOM = 0
sectors.append((0, 192, 'FLOOR0_1', 'F_SKY1', 128))      # rig07: THE YARD. rig05's room under open sky (weather on the ground), its walls lamps
def sec(fl, ce, tf='FLAT5_4', tc='F_SKY1', li=128): sectors.append((fl, ce, tf, tc, li)); return len(sectors) - 1
# the room's outline, clockwise (inside on the right), with the two openings in the north wall
W((-512, -384), (-512, 384), ROOM); W((-512, 384), (64, 384), ROOM)
YARD = sec(48, 144, 'FLAT5_4', 'F_SKY1', 255); T((64, 384), (224, 384), ROOM, YARD)
W((224, 384), (320, 384), ROOM)
SLIT = sec(48, 144, 'FLAT5_4', 'F_SKY1', 255); T((320, 384), (336, 384), ROOM, SLIT)
W((336, 384), (512, 384), ROOM); W((512, 384), (512, -384), ROOM); W((512, -384), (-512, -384), ROOM)
W((64, 384), (64, 448), YARD); W((64, 448), (224, 448), YARD); W((224, 448), (224, 384), YARD)
W((320, 384), (320, 416), SLIT); W((320, 416), (336, 416), SLIT); W((336, 416), (336, 384), SLIT)
# the shallow shelf: its own sector on the right, the room behind
SH = sec(40, 192)
p = [(-400, 300), (-400, 308), (-240, 308), (-240, 300)]
for i in range(4): T(p[i], p[(i + 1) % 4], SH, ROOM)
# the stairs: four treads 8 deep
prev = ROOM
ys = [300, 308, 316, 324, 332]
tr = [sec(16 * (k + 1), 192) for k in range(4)]
for k in range(4):
    T((-160, ys[k]), (-32, ys[k]), prev, tr[k])           # heading east: the lower one (south) on the right
    T((-160, ys[k]), (-160, ys[k + 1]), tr[k], ROOM)       # west side, heading north: the tread on the right
    T((-32, ys[k + 1]), (-32, ys[k]), tr[k], ROOM)         # east side, heading south
    prev = tr[k]
T((-32, 332), (-160, 332), ROOM, tr[3])                    # the back, heading west: the room (north of it) on the right
# rig08: STEPS AT OTHER ANGLES (owner 2026-12-19 11:35: "all of your weather renders with things pooling are only at
# 90 degree angles"): a diamond (45 degrees), a slanted block (about 27 degrees) and an octagon, each one step up
for pts in ([(-100, -50), (0, 50), (100, -50), (0, -150)], [(200, -200), (180, -160), (340, -80), (360, -120)], [(-300, -90), (-258, -108), (-240, -150), (-258, -192), (-300, -210), (-342, -192), (-360, -150), (-342, -108)]):
    blk = sec(24, 192)
    for i in range(len(pts)): T(pts[i], pts[(i + 1) % len(pts)], blk, ROOM)
t = ['namespace = "zdoom";']
for (x, y), i in sorted(verts.items(), key=lambda kv: kv[1]): t.append('vertex { x = %d; y = %d; }' % (x, y))
for (v1, v2, fr, bk) in lines:
    s = 'linedef { v1 = %d; v2 = %d; sidefront = %d;' % (v1, v2, fr)
    s += (' sideback = %d; twosided = true;' % bk) if bk is not None else ' blocking = true;'
    t.append(s + ' }')
for (sc, mid, top, bot) in sides:
    t.append('sidedef { sector = %d; texturemiddle = "%s"; texturetop = "%s"; texturebottom = "%s"; }' % (sc, mid, top, bot))
for (fl, ce, tf, tc, li) in sectors:
    t.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d; }' % (fl, ce, tf, tc, li))
t.append('thing { x = 0; y = -100; angle = 90; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }')
textmap = '\n'.join(t) + '\n'
lumps = [('MAP01', b''), ('TEXTMAP', textmap.encode('ascii')), ('ENDMAP', b'')]
data = b''; dirents = []; off = 12
for name, body in lumps:
    dirents.append((off, len(body), name)); data += body; off += len(body)
hdr = b'PWAD' + struct.pack('<ii', len(lumps), 12 + len(data))
dirbytes = b''.join(struct.pack('<ii', o, n) + name.encode('ascii').ljust(8, b'\0') for (o, n, name) in dirents)
open(OUT, 'wb').write(hdr + data + dirbytes)
print('wrote', OUT, len(hdr + data + dirbytes), 'bytes')
