#!/usr/bin/env python3
"""TEST ONLY. lobby.wad: the ballistics lane's lobby-fight map (owner 2026-12-19 16:08: "yes, go on that"). UDMF, Doom 2
textures only, so it runs on doom2.wad with nothing else. One big hall with every surface RSQ Ballistics treats
differently, and a crowd at the far end.

  hall      x -512..512, y -384..384, floor 0, ceiling 256, marble floor (FLOOR7_2), light 160
  west      MARBLE1, the player's end; the entrance floor is tile (FLAT20)
  north     BRICK7, with four wall lamps (LITE5, 64 wide each) between the brick
  south     WOOD1, with four wall lamps (LITEBLU1)
  east      PIPE2 (north third), COMPSTA1 screens (middle), COMPBLUE panels (south third)
  pillars   six marble pillars (MARBGRAY, 48 square) in two rows: the cover the fight chews up
  desk      a wooden reception desk (40 high, WOOD1 sides, FLAT5_1 top) across the middle
  planters  two raised dirt beds (24 high, BRICK10 sides, RROCK19) by the west wall
  ceiling   six ceiling lights (TLITE6_4 / TLITE6_6, 64 square, light 208) over the hall
  crowd     36 monsters in the east half (zombies, shotgun guys, chaingunners, imps, demons, two hell knights)
  player    (-440, 0) facing east

Each kind of surface has a fixed place, listed in AIM below, so a rig script can shoot it by name (bt2 14).
Glass: Doom 2 has no glass texture, so there is none here."""
import struct, sys
OUT = sys.argv[1]
MONSTERS = len(sys.argv) < 3 or sys.argv[2] != 'empty'
verts = []; lines = []; sides = []; sectors = []; things = []
def V(x, y):
    verts.append((x, y)); return len(verts) - 1
def S(sec, mid='-', up='-', lo='-'):
    sides.append((sec, mid, up, lo)); return len(sides) - 1
def L(a, b, fr, bk=None):
    lines.append((a, b, fr, bk))
def SEC(fl, ce, tf, tc, li):
    sectors.append((fl, ce, tf, tc, li)); return len(sectors) - 1

HALL = SEC(0, 256, 'FLOOR7_2', 'CEIL3_5', 160)

def wall(x0, y0, x1, y1, pattern):
    """one outer wall from (x0,y0) to (x1,y1), the hall on its right, cut into 64-unit pieces textured by pattern(i)"""
    n = int(max(abs(x1 - x0), abs(y1 - y0)) // 64)
    pts = [V(x0 + (x1 - x0) * i // n, y0 + (y1 - y0) * i // n) for i in range(n + 1)]
    for i in range(n):
        L(pts[i], pts[i + 1], S(HALL, pattern(i, n)))

# the outer walls, clockwise (the hall on the right of each)
wall(-512, -384, -512, 384, lambda i, n: 'MARBLE1')                                         # west, going north
wall(-512, 384, 512, 384, lambda i, n: 'LITE5' if i in (3, 6, 9, 12) else 'BRICK7')          # north, going east
wall(512, 384, 512, -384, lambda i, n: 'PIPE2' if i < 4 else ('COMPSTA1' if i < 8 else 'COMPBLUE'))  # east, going south
wall(512, -384, -512, -384, lambda i, n: 'LITEBLU1' if i in (3, 6, 9, 12) else 'WOOD1')     # south, going west

def hole(x0, y0, x1, y1, tex):
    """a solid block in the hall (a pillar): its sides walk counter-clockwise, so the hall is on their right"""
    a, b, c, d = V(x0, y0), V(x1, y0), V(x1, y1), V(x0, y1)
    for p, q in ((a, b), (b, c), (c, d), (d, a)):
        L(p, q, S(HALL, tex))

def inner(x0, y0, x1, y1, sec, side_lo='-', side_up='-'):
    """a sector inside the hall (desk, planter, ceiling light): two-sided lines, the hall in front, the sector behind"""
    a, b, c, d = V(x0, y0), V(x1, y0), V(x1, y1), V(x0, y1)
    for p, q in ((a, b), (b, c), (c, d), (d, a)):
        L(p, q, S(HALL, '-', side_up, side_lo), S(sec, '-', '-', '-'))

for x in (-160, 96, 320):
    for y in (-200, 152):
        hole(x, y, x + 48, y + 48, 'MARBGRAY')
DESK = SEC(40, 256, 'FLAT5_1', 'CEIL3_5', 160)
inner(-40, -120, 8, 120, DESK, side_lo='WOOD1')
for y0 in (-320, 224):
    inner(-480, y0, -384, y0 + 96, SEC(24, 256, 'RROCK19', 'CEIL3_5', 160), side_lo='BRICK10')
ENTRY = SEC(0, 256, 'FLAT20', 'CEIL3_5', 160)
inner(-512 + 8, -96, -352, 96, ENTRY)
for i, (x, y) in enumerate(((-288, -224), (-288, 160), (32, -32), (224, -224), (224, 160), (416, -32))):
    inner(x, y, x + 64, y + 64, SEC(0, 256, 'FLOOR7_2', 'TLITE6_4' if i % 2 else 'TLITE6_6', 208))

# the player and the crowd
things.append((-440, 0, 0, 1))
if MONSTERS:
    crowd = [3004] * 10 + [9] * 8 + [65] * 4 + [3001] * 8 + [3002] * 4 + [69] * 2
    for i, t in enumerate(crowd):
        things.append((160 + (i % 6) * 56, -300 + (i // 6) * 100, 180, t))

t = ['namespace = "zdoom";']
for x, y in verts: t.append('vertex { x = %d; y = %d; }' % (x, y))
for a, b, fr, bk in lines:
    s = 'linedef { v1 = %d; v2 = %d; sidefront = %d;' % (a, b, fr)
    s += (' sideback = %d; twosided = true;' % bk) if bk is not None else ' blocking = true;'
    t.append(s + ' }')
for sec, mid, up, lo in sides:
    t.append('sidedef { sector = %d; texturemiddle = "%s"; texturetop = "%s"; texturebottom = "%s"; }' % (sec, mid, up, lo))
for fl, ce, tf, tc, li in sectors:
    t.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d; }' % (fl, ce, tf, tc, li))
for x, y, ang, typ in things:
    t.append('thing { x = %d; y = %d; angle = %d; type = %d; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }' % (x, y, ang, typ))
tm = ('\n'.join(t) + '\n').encode()
lumps = [('MAP01', b''), ('TEXTMAP', tm), ('ENDMAP', b'')]
data = b''; d = []; off = 12
for n, b in lumps: d.append((off, len(b), n)); data += b; off += len(b)
open(OUT, 'wb').write(b'PWAD' + struct.pack('<ii', len(lumps), 12 + len(data)) + data + b''.join(struct.pack('<ii', o, n) + nm.encode().ljust(8, b'\0') for o, n, nm in d))
print(OUT, len(verts), 'vertices', len(lines), 'lines', len(sectors), 'sectors', len(things), 'things')

# where to stand and which way to face to shoot each surface: name -> (x, y, yaw, pitch)  (pitch down is positive)
AIM = {
    'marble_pillar': (-300, -176, 0, 0), 'brick': (-160, 300, 90, 0), 'wall_lamp': (-288, 300, 90, 0),
    'wood_wall': (-160, -300, 270, 0), 'blue_lamp': (-288, -300, 270, 0), 'pipe': (440, 300, 0, 0),
    'screen': (440, 0, 0, 0), 'tech': (440, -300, 0, 0), 'desk': (-120, 0, 0, 25), 'dirt': (-432, -200, 270, 20),
    'tile': (-400, 0, 180, 60), 'ceiling_lamp': (-256, -192, 0, -89), 'marble_floor': (-200, 0, 0, 60),
}
