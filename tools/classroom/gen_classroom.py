#!/usr/bin/env python3
"""gen_classroom.py -- the Tutorial's CLASSES map, RSQCLASS (2026-12-14; the owner's "taught by the monsters" design).

    python3 tools/classroom/gen_classroom.py <OTEX pk3 folder>     write Controls/maps/RSQCLASS.wad, the wall signs, the colour
                                                                   textures, and copy the OTEX textures the map names
    python3 tools/classroom/gen_classroom.py --report              also print every tag and TID
The OTEX folder is OTEX_1.1.pk3 unpacked (Textures/ Flats/). Without it the map is still written; only textures not yet
in Controls/textures/otex and Controls/flats/otex are reported as missing.

WHAT THE MAP IS. A path of rooms, south to north. Each room is one class: a coloured monster (the teacher) stands in it,
and the way out is shut by something only that class's move opens (zscript/rsqct/classes.zs). The look follows six rules
(the design doc's "How it looks"):
  1 a COLOUR LINE round the walls: a lit strip at 98..114 over the floor in the teacher's tier colour. It is plain
    geometry: a recess 2 deep whose back wall carries a flat colour texture (RQCLnn), lit 255
  2 the words are that colour (the script's)
  3 the exit's JAMBS are the NEXT teacher's colour
  4 orange hazard stripes (0WRNGA01) ring every lock, pad and lane, and nothing else
  5 the floor shows the teacher's power (acid under Green, ice under Cyan, lava behind Yellow's wall, a circuit pad)
  6 each room has its own walls and its own shape
ONE SIGN PER ROOM (owner 2026-12-14 06:25): the room's name and what clears it, a wall texture beside the exit (RQKSnn,
4 pixels a map unit, drawn here in Visual Rewards' Score Small letters).

HOW IT IS BUILT. Every sector is an axis-aligned rectangle; later rectangles paint over earlier ones. The rectangles are
laid on the grid of all their edges, and every grid edge between two different rectangles (or a rectangle and the void)
becomes a line. No nodes: the engine builds its own. UDMF, namespace zdoom.

NUMBERS (classes.zs says the same). Room k: every floor sector tag 100+k; its exit door tag 200+k; a second door 300+k
(GRENADES's gap in the wall, GRAPPLE's stairs). MapSpots: 100k+1 the teacher, +2 the lock, +3 +4 props."""
import math, os, re, sys, struct, glob, shutil
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import neon, showroom, room_gadgets, room_rip
from showroom import show

HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CTL = os.path.join(HUB, "Controls")
OUT = os.path.join(CTL, "maps", "RSQCLASS.wad")
PACK = next((a for a in sys.argv[1:] if not a.startswith("--")), None)
# THE ROOMS COME DOWN IN THE DARK (owner 2026-12-15 11:55: "the rooms can come down some in darkness ... it should be fun
# visually, the distance grab room is a nice deep purple"): the rooms' light 128 (208 until then), their pads 176 (224),
# FLASHLIGHT AND FLARE 80, so Glow In The Dark's lean to each teacher's colour carries the room. Boards, signs, switches,
# light panels and liquids stay full bright.
# (2026-12-24, the remake: a room's surfaces are painted with their light, as the break room's are, so its sectors are full bright; FLASHLIGHT AND FLARE alone is dark. The ceiling is black
# and 400 up: there is none to see.)
W, CEIL, LIGHT, DOORW, GAP = 256, neon.HIGH, 255, 64, 16
TUNNEL = 160       # the hall of light between two rooms
# THE LOOK (owner 2026-12-14 09:46: "some of your mockups were clean, clinical ... i miss the color band"): every room is
# the same clean tile (OTEX OCONCA49) over the dark hex floor, as the SLOW mockup; a room's colour comes from its band
# (16 tall now) and from a light lean of the room's own light toward the teacher's colour (the sector's lightcolor: no
# texture is recoloured). Only what a lesson needs keeps a texture of its own (the liquids, pads, locks, the brick panel).
WALL = "WALL"      # the room's own neon wall, floor to dark (neon.py): RQYnnA, nn the colour of the room being built
TINT, CUR = [None], ["COMMON"]      # the room being built: its light's colour (0xRRGGBB), None plain
def lean(colour, share=0.22):
    rgb = TIER[colour][1]
    ch = [int(255 * (1 - share) + ((rgb >> sh) & 255) * share) for sh in (16, 8, 0)]
    return (ch[0] << 16) | (ch[1] << 8) | ch[2]
MAPSPOT = 9001

DX = 176           # every door's x: the north wall west of it is the room's big board (owner 10:10: "why are we leaving so
                   # much wallspace without any instructions")
# RSQ Monsters' ladder: tier number, name, colour (the words' and the colour line's)
TIER = {"COMMON": (1, 0xE0E0E0), "GREEN": (2, 0x40FF40), "BLUE": (3, 0x4090FF), "PURPLE": (4, 0xC060FF),
        "CYAN": (5, 0x40FFFF), "BROWN": (6, 0xB08040), "YELLOW": (7, 0xFFE040), "FIREBLU": (8, 0x60A0FF),
        "GRAY": (9, 0xA0A0A0), "RED": (10, 0xFF3030), "ABYSS": (11, 0x8040C0), "BLACK": (12, 0x606060),
        "WHITE": (13, 0xFFFFFF)}
def ctex(colour): return "RQCL%02d" % TIER[colour][0]
def neo(part, colour=None): return "RQY%02d%s" % (neon.N[colour or CUR[0]], part + ("00" if part == "F" else ""))
OX = [0]           # the column being built: a wing stands so far east of the lobby (every x below is its own column's)
COL = 2000

rects, things, used = [], [], set()

def R(x0, y0, x1, y1, floor=0, ceil=CEIL, ftex="0HEXAA01", ctex_="RQYBLK", light=LIGHT, tag=0, wall=WALL,
      side=None, **k):
    """a sector. wall: its one-sided walls. side: what its step faces show from outside (default: wall)"""
    wall, side = (neo("A") if q == WALL else q for q in (wall, side or wall))
    o = OX[0]; x0 += o; x1 += o
    if k.get("pan"): k["pan"] = (k["pan"][0] + o,) + tuple(k["pan"][1:])
    d = dict(x0=x0, y0=y0, x1=x1, y1=y1, floor=floor, ceil=ceil, ftex=ftex, ctex=ctex_, light=light, tag=tag, wall=wall,
             side=side or wall, tint=TINT[0] if light < 255 else None)
    d.update(k)
    rects.append(d)
    used.update([ftex, ctex_, d["wall"], d["side"]] + ([k["mid"]] if k.get("mid") else []))
    return d

# z IS THE HEIGHT OVER THE FLOOR THE THING STANDS ON (UDMF "height"), never the room's own floor height: until 2026-12-15
# the raised rooms (SLOW onward, zb 96) passed zb here too, so every teacher, spawn spot, lamp and light in them hung 96
# units in the air (owner 06:30: "every monster in the DOWN room appear hovering in air").
def T(x, y, tid=0, ttype=MAPSPOT, angle=270, z=0, args=None):
    things.append(dict(x=x + OX[0], y=y, type=ttype, tid=tid, angle=angle, z=z, args=args))

POINTLIGHT = 9800   # GZDoom's dynamic point light: arg0..2 the colour, arg3 its radius
TECHLAMP = 86       # Doom's short tech lamp: under Brutal Doom 22 with its voxel pack a voxel (TechLamp21 / TLP2; owner 16:55)
def light(x, y, z, rgb, radius):
    T(x, y, ttype=POINTLIGHT, z=z, args=((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255, radius))

# THE DRESSING (owner 2026-12-14 16:02: "clinical, otex, but some detail, some dynamic lights - this tiny map can afford
# it"): every room the same small kit, in its own colour
#   two light panels down the middle of the ceiling (OTEX's white diffuser 0LGHTI01, 8 up), each with a white point light;
#   the ceiling a plain light concrete (0CONCD01; owner 16:55 "questionable texture work": it was a dark speckled metal)
#   light ribs on the side walls (an 8 deep column faced with OTEX's light strip OLGHTB01), each with a small light in
#   the room's colour
#   a green EXIT sign hung over the exit (OEXITB02, a 16 tall drop of the ceiling in front of the door)
#   Doom's short tech lamps in the two corners you come in by (voxels with BD22's voxel pack)
def dress(k, y0, length, colour, floor, zb, ceil, x0, x1, door_out, zs):
    """what stands in every room: a tube of light in each corner, and the room's name in neon"""
    y1 = y0 + length
    def post(px, py): R(px - 5, py - 5, px + 5, py + 5, floor=zb + 160, ceil=zb + CEIL, ftex="RQYBLK", tag=100 + k, side=neo("P"), light=255, post=True)
    for px, py in ((x0 + 9, y0 + 9), (x1 - 9, y0 + 9), (x0 + 9, y1 - 9), (x1 - 9, y1 - 9)): post(px, py)
    for px in (x0, x1):
        light(px + (24 if px == x0 else -24), (y0 + y1) // 2, 104, TIER[colour][1], 128)
    hang(BOARD[k][0], colour, 0 if x1 - x0 < 600 else (x0 + x1) // 2, y1 - 4, zs + 196, 34, x1 - x0 - 60)
    # THE SKIP BUTTON (classes.zs SkipTick): on the right as you come in
    ys = y0 + 84
    R(x1, ys - 7, x1 + 2, ys + 7, floor=zb + 38, ceil=zb + 52, light=255, wall="0WRNGA01", side=WALL)
    R(x1, ys - 5, x1 + 2, ys + 5, floor=zb + 40, ceil=zb + 50, light=255, wall="OSWTCHB1", side=WALL, wscale=3.2, lid=1000 + k)
    hang("SKIP", "WHITE", x1 - 3, ys, zb + 62, 9, 60, angle=180)

SIGN, SIGNAT, PICS, BLOCKS = [], [], [], []
def hang(text, colour, x, y, z, h, w=0, angle=270):
    """a sign in the arcade letters (colour "THIN": the title screen's): its middle at x, y, z over the floor there; h high, no wider than w"""
    if h >= 15 and colour != "THIN":                          # a big one stands as blocks, a letter each (letters.py): RSQCT_Letter turns them
        n = len(text); dot = min(h / 7., (w or 9999) / (8. * n - 1)); a = math.radians(angle + 90)
        for i, ch in enumerate(text):
            if ch != " ": o = (i - (n - 1) / 2.) * 8 * dot; BLOCKS.append((ch, colour, x + OX[0] + o * math.cos(a), y + o * math.sin(a), z, angle, dot, i))
        return
    key = (text, colour, h, w)
    if key not in SIGN: SIGN.append(key)
    SIGNAT.append((SIGN.index(key), x + OX[0], y, z, angle))
def signame(i): return "RQ%s%s%s0" % ("STUVWX"[i // 26], "G", "") if False else "RQG%s%s0" % ("ABCDEFG"[i // 26], chr(65 + i % 26))
ZB = [0]

def sign(x, y, n, zb, room_wall, facing="s"):
    """the room's wall sign: 128 x 64, a recess 1 deep in the north wall at x (its west end), 72..136 over the floor"""
    R(x, y, x + 128, y + 1, floor=zb + 72, ceil=zb + 136, light=255, wall="RQKS%02d" % n, side=room_wall, wscale=4.0)

def switch(x, y, tex, zb, room_wall, special, args, hazard=True, wscale=2.0, lid=0, lo=40):
    """a 64 x 64 switch let into the north wall at x: the line across its mouth carries the special (Use, or a punch)"""
    if hazard: R(x - 8, y, x + 72, y + 2, floor=zb + lo - 8, ceil=zb + lo + 72, light=255, wall="0WRNGA01", side=room_wall)
    R(x, y, x + 64, y + 2, floor=zb + lo, ceil=zb + lo + 64, light=255, wall=tex, side=room_wall, wscale=wscale, lid=lid,
      use=dict(special=special, args=args))

def plate(x, y, zb, room_wall, lo=16):   # (owner 14:16 "too high to touch": was 88)
    """a lock plate on the north wall: the red star in hazard stripes (the script's lock stands in front of it)"""
    R(x - 44, y, x + 44, y + 2, floor=zb + lo - 12, ceil=zb + lo + 76, light=255, wall="0WRNGA01", side=room_wall)
    R(x - 32, y, x + 32, y + 2, floor=zb + lo, ceil=zb + lo + 64, light=255, wall="0TLPTA14", side=room_wall)

ROOMY = {}
def room(k, y0, length, colour, nxt, wall, floor=None, zb=0, ceil=CEIL, door_in=DX, door_out=DX, zout=None,
         x0=-W, x1=W, light=LIGHT, nb=(-250, -10), door_use=None, nblo=36, mid=None, chart=True, chy=None, chlo=30):
    """room k's shell: its walls, the board, the way out. Returns the y the next room starts at. mid: the drawing's middle, from the south-west corner.
    chy, chlo: the controls board's middle along the west wall (from the south wall) and its foot, where something stands before the middle of it"""
    y1 = y0 + length
    ROOMY[k] = (y0, length, zb, OX[0]); ZB[0] = zb
    CUR[0] = colour
    zout = zb if zout is None else zout
    floor = floor or neo("F")
    R(x0, y0, x1, y1, floor=zb, ceil=zb + CEIL, ftex=floor, tag=100 + k, wall=wall, light=light)
    dress(k, y0, length, colour, floor, zb, ceil, x0, x1, door_out, zout + nblo - 36)
    # THE CONTROLLER CHART ON A WALL IN EVERY ROOM (owner 2026-12-14 16:35: "we need this on a wall in every room"): both
    # controllers' buttons (chart_image, from the layout; texture RQCTRL01) let into the west wall, the middle of the room
    # NOTHING STANDS IN FRONT OF IT (owner 2026-12-31: "in some rooms our controls board it gets cut off by geometry"): a crate, a low wall, a couch or a model on show. A room that has one
    # says where the board hangs instead (chy, chlo)
    cw = min(224, length - 176)
    ch = cw * CHART_H // CHART_W
    ym = y0 + (chy or length // 2)
    if chart: R(x0 - 2, ym - cw // 2, x0, ym + cw // 2, floor=zb + chlo, ceil=zb + chlo + ch, light=255, wall="RQCTRL01", side=wall, wscale=CHART_W / cw)
    # the big board on the wall you face, west of the door (2 units of height a unit of width, as its texture)
    if nb: R(nb[0], y1, nb[1], y1 + 2, floor=zout + nblo, ceil=zout + nblo + (nb[1] - nb[0]) // 2, light=255, wall="RQB%02d00" % k, side=wall,
             wscale=1024.0 / (nb[1] - nb[0]), lid=900 + k)
    # the way out: its jambs and its door in the next room's colour, then the hall of light to it
    for jx in (door_out - DOORW - 8, door_out + DOORW):
        R(jx, y1, jx + 8, y1 + 2, floor=zout, ceil=zout + 136, light=255, wall=ctex(nxt), side=wall)
    doorway(door_out, y1, zout, 200 + k, wall, use=door_use, face=neo("D", nxt))
    return tunnel(door_out, y1 + GAP, zout, nxt)

def tunnel(x, y, z, nxt):
    """THE HALL BETWEEN TWO ROOMS (the break room's): 128 wide, its walls lit from their feet and their tops, a rib of light every 40 units, all of it the colour of where it goes"""
    was = CUR[0]; CUR[0] = nxt; top = 160
    for i in range(4):
        a, b = y + 40 * i, y + 40 * (i + 1)
        R(x - DOORW, a, x + DOORW, b, floor=z, ceil=z + 132, ftex=neo("F"), ctex_="RQYBLK", wall=neo("W%d" % (i % 3)), side=neo("W%d" % (i % 3)), light=255)
        R(x - DOORW, b - 6, x + DOORW, b, floor=z, ceil=z + 124, ftex=neo("S"), ctex_="RQYBLK", wall=neo("P"), side=WALL if i == 3 else neo("S"), light=255)
        for px in (x - DOORW, x + DOORW - 6): R(px, b - 6, px + 6, b, floor=z + 124, ceil=z + 124, ftex="RQYBLK", side=neo("P"), light=255, post=True)
    CUR[0] = was
    return y + TUNNEL

def doorway(x, y, z, tag, wall, use=None, face="ODOORE01"):
    """a door 128 wide and 128 high across the gap at y: a header piece on each side (the wall comes down to 128 over the
    floor there), so the door's 128 x 128 face shows whole and once; the door itself between them"""
    for yy in (y, y + GAP - 2):
        R(x - DOORW, yy, x + DOORW, yy + 2, floor=z, ceil=z + 128, ftex="RQYBLK", wall=wall, side=wall)
    k = dict(use=use) if use else {}
    R(x - DOORW, y + 2, x + DOORW, y + GAP - 2, floor=z, ceil=z, ftex="0GRATA01", tag=tag, wall=wall, side=face, door=True, **k)

# ---- A ROOM THAT IS NOT A BOX (owner 2026-12-24 17:23: "you can design something that isn't boxes if you feel like it"). Everything else in this map is rectangles on a grid; these sectors have
# their own outline, and are joined to the grid where a rectangle's edge is one of LINK's
POLY, PLINE, LINK = [], [], []     # sectors; lines (p, q, front, back, front side's extras, back side's extras, line's extras); (y, x0, x1, sector)
def psec(floor, ceil, ftex, tag, pan=None, size=0): POLY.append(dict(floor=floor, ceil=ceil, ftex=ftex, tag=tag, pan=pan, size=size)); used.add(ftex); return len(POLY) - 1
def ppad(sec, x, y, half, tag, floor=0):
    """pad(), in a sector of its own outline"""
    loop([(x - half, y - half), (x + half, y - half), (x + half, y + half), (x - half, y + half)], sec, psec(floor, CEIL, neo("O"), tag, (x - half, y + half, half * 2, half * 2), half * 2), "RQYBLK")
def loop(pts, front, back, tex):
    """a step or a post standing in a sector: its outline, anticlockwise"""
    used.add(tex)
    for a, b in zip(pts, pts[1:] + pts[:1]): PLINE.append((a, b, front, back, 'texturebottom = "%s";' % tex, "", ""))
def facet(p, q, sec, off, recess=None, tex=None, z=None, wscale=None, lid=0):
    """a piece of the round wall from p to q; recess: something let into the middle of it, so many units wide, z its foot and its head"""
    A = neo("A"); used.add(A); L = math.hypot(q[0] - p[0], q[1] - p[1]); at = lambda t, d=0: (p[0] + (q[0] - p[0]) * t - (q[1] - p[1]) / L * d, p[1] + (q[1] - p[1]) * t + (q[0] - p[0]) / L * d)
    wall = lambda a, b, o: PLINE.append((a, b, sec, None, 'texturemiddle = "%s"; offsetx_mid = %.2f;' % (A, o), "", " dontpegbottom = true;"))
    if not recess: wall(p, q, off); return off + L
    assert recess <= L, "%s is %d wide, its piece of the round wall %d: its ends would be cut off" % (tex, recess, L)
    used.add(tex); t0 = (1 - recess / L) / 2; a, b = at(t0), at(1 - t0); a2, b2 = at(t0, 2), at(1 - t0, 2)
    n = psec(z[0], z[1], "RQYBLK", 0)
    wall(p, a, off); wall(b, q, off + L * (1 - t0))
    PLINE.append((a, b, sec, n, 'texturetop = "%s"; texturebottom = "%s"; offsetx_top = %.2f; offsetx_bottom = %.2f;' % (A, A, off + L * t0, off + L * t0), "", " dontpegtop = true; dontpegbottom = true;"))
    for u, v, w in ((a, a2, 0), (a2, b2, 1), (b2, b, 0)):
        PLINE.append((u, v, n, None, 'texturemiddle = "%s";%s' % (tex if w else "RQYBLK", (" scalex_mid = %.4f; scaley_mid = %.4f;" % (wscale, wscale)) if w and wscale else ""), "", (" id = %d;" % lid) if w and lid else ""))
    return off + L
def pic(src, w, crop=None, size=768):
    """a repo picture for a facet(): its texture; pich() is how high the last one is"""
    n = "RQZX%02d" % len(PICS); im = Image.open(os.path.join(HUB, src)); iw, ih = ((crop[2] - crop[0], crop[3] - crop[1]) if crop else im.size); PICS.append((n, src, w, crop, size)); PICH[0] = int(w * ih / iw); return n.replace("RQZ", "RQY")
PICH = [0]
def pich(): return PICH[0]
def stage_room(k, y0, colour, nxt, R0=440, half=72):
    """YOUR COMPANION: a motion capture stage, round, 880 across"""
    CUR[0] = colour; d = int(math.sqrt(R0 * R0 - half * half)); cx, cy = DX, y0 + 8 + d; length = 16 + 2 * d; y1 = y0 + length
    ROOMY[k] = (y0, length, 0, 0); fl = neo("F"); pan = None
    room_ = psec(0, CEIL, fl, 100 + k, pan)
    for a, b in ((y0, y0 + 8), (y1 - 8, y1)): R(cx - half, a, cx + half, b, ftex=fl, tag=100 + k, pan=pan)
    LINK.append((y0 + 8, cx - half, cx + half, room_)); LINK.append((y1 - 8, cx - half, cx + half, room_))
    # the wall, clockwise from the way out's east side to the way in's, and from there up the west side. 15 pieces a side, by the angle from north
    h = math.degrees(math.atan2(half, d)); st = (180 - 2 * h) / 15; pt = lambda a: (round(cx + R0 * math.sin(math.radians(a)), 2), round(cy + R0 * math.cos(math.radians(a)), 2))
    ends = {h: (cx + half, y1 - 8), 180 - h: (cx + half, y0 + 8), 180 + h: (cx - half, y0 + 8), 360 - h: (cx - half, y1 - 8)}; P = lambda a: next((v for q, v in ends.items() if abs(q - a) < .01), None) or pt(a)
    for side in (0, 1):
        big = {1: ("K", 232, pic("Avatar/docs/avatar_outfits_hero.jpg", 232), (36, 36 + pich()), None, 0), 6: ("N", 232, pic("Avatar/docs/avatar_outfits_slayer.jpg", 232), (36, 36 + pich()), None, 0), 11: ("M", 232, pic("Avatar/docs/avatar_hand_poses.jpg", 232), (36, 36 + pich()), None, 0)} if not side else {
               1: ("O", 232, pic("Avatar/docs/avatar_outfits_doomguy.jpg", 232), (36, 36 + pich()), None, 0), 6: ("C", 224, "RQCTRL01", (30, 30 + 224 * CHART_H // CHART_W), CHART_W / 224., 0), 11: ("B", 232, "RQB%02d00" % k, (36, 152), 1024 / 232., 900 + k)}
        base = h + 180 * side; off = 0.; i = 0
        while i < 15:
            if i in big: _, w, tex, z, ws, lid = big[i]; off = facet(P(base + st * i), P(base + st * (i + 3)), room_, off, w, tex, z, ws, lid); i += 3
            else: off = facet(P(base + st * i), P(base + st * (i + 1)), room_, off); i += 1
    ring = lambda x, y, r, n, a0=0: [(round(x + r * math.cos(math.radians(a0 + 360. * i / n)), 2), round(y + r * math.sin(math.radians(a0 + 360. * i / n)), 2)) for i in range(n)]
    low = psec(6, CEIL, fl, 100 + k, pan); top = psec(12, CEIL, fl, 100 + k, pan)
    loop(ring(cx, cy, 152, 32), room_, low, neo("S")); loop(ring(cx, cy, 128, 32), low, top, neo("S"))
    for a in (62, 118, 152, 208, 242, 298):                                                                                      # the cameras' posts
        q = psec(160, CEIL, "RQYBLK", 100 + k); loop(ring(cx + 352 * math.sin(math.radians(a)), cy + 352 * math.cos(math.radians(a)), 7, 4, 45 - a), room_, q, neo("P"))
    for a in (45, 135, 225, 315): light(int(cx + 400 * math.sin(math.radians(a))), int(cy + 400 * math.cos(math.radians(a))), 104, TIER[colour][1], 160)
    hang(BOARD[k][0], colour, cx, cy + 384, 190, 36, 380); light(cx, int(cy) - 60, 150, 0xFFFFFF, 320)
    ppad(room_, cx, cy - 236, 32, 100 + k); ppad(room_, cx + 226, cy - 62, 40, 100 + k); ppad(top, cx, cy, 64, 100 + k, 12)
    T(cx, cy, tid=100 * k + 1); T(cx, cy - 236, tid=100 * k + 7, angle=90); T(cx + 226, cy - 62, tid=100 * k + 3)
    hang("SKIP", "WHITE", cx + 226, int(cy) - 62, 62, 9, 60)          # (that pad passes the room, A held on it: classes.zs SkipTick. Nothing asks you to send him there any more)
    for jx in (cx - DOORW - 8, cx + DOORW): R(jx, y1, jx + 8, y1 + 2, floor=0, ceil=136, light=255, wall=ctex(nxt), side=WALL)
    doorway(cx, y1, 0, 200 + k, WALL, face=neo("D", nxt))
    return tunnel(cx, y1 + GAP, 0, nxt)

def mouth(x, y, z, north, id, to=0, type=2, align=0):
    """a portal's mouth, 128 wide, across the hall at y: a dark closet behind it to step into. north: the closet is north of the line (you walk north into it); else south (you come out of it, north)"""
    R(x - DOORW, y if north else y - 72, x + DOORW, y + 72 if north else y, floor=z, ceil=z + 128, ftex="RQYBLK", light=255, wall="RQYBLK", side=WALL, use=dict(special=0, args=(0, 0, 0), portal=dict(id=id, to=to, type=type, align=align, y=y)))
WINGS = (("GUNS", "PURPLE"), ("HANDS", "GRAY"), ("POWERS", "CYAN"), ("GEAR", "YELLOW"), ("THE FIGHT", "RED"), ("RIP", "GREEN"))
GATES = (5, 0, 1, 2, 3, 4); GSTEP = 196      # the gates west to east by wing, and how far apart: RIP's first, his wing is the newest column
def lobby(y0, R0=600, half=232):
    """THE LOBBY (owner 2026-12-24 17:34: "restruicture the training course at your convience, you have carte blance to make this visually spectacular, user friendly, and informative"): half round, 1200
    across, six gates in its flat north wall. Each gate is a portal of the engine's own (Line_SetPortal) onto its wing; a wing's last door gives onto the lobby again. The way out is behind you"""
    CUR[0] = "BLUE"; d = int(math.sqrt(R0 * R0 - half * half)); cx = DX; cy = y0 + 8 + d; yn = cy + 160; tag = 195
    main_ = psec(0, CEIL, neo("F"), tag); LOB.append((cx, cy, yn, main_)); A = lambda p, q, o=0.: facet(p, q, main_, o)
    # north wall, west to east: the gates
    x = cx - R0
    for p_, i in enumerate(GATES):
        name, colour = WINGS[i]; gx = int(cx + (p_ - 2.5) * GSTEP); CUR[0] = "BLUE"; A((x, yn), (gx - 72, yn), x); LINK.append((yn, gx - 72, gx + 72, main_)); x = gx + 72
        CUR[0] = colour; R(gx - 72, yn, gx + 72, yn + 8, ftex=neo("F"), tag=tag, wall=WALL)
        for jx in (gx - 72, gx + 64): R(jx, yn + 8, jx + 8, yn + 10, floor=0, ceil=136, light=255, wall=ctex(colour), side=WALL)
        mouth(gx, yn + 8, 0, True, 801 + i, 811 + i, 3); hang(name, colour, gx, yn - 5, 172, 30, 176); light(gx, yn - 70, 60, TIER[colour][1], 140)
    CUR[0] = "BLUE"; A((x, yn), (cx + R0, yn), x)
    A((cx + R0, yn), (cx + R0, cy))
    A((cx - R0, cy), (cx - R0, yn))
    # the round: 9 pieces a side, down to the flat south wall
    h = math.degrees(math.atan2(half, d)); st = (90 - h) / 9; pt = lambda a: (round(cx + R0 * math.sin(math.radians(a)), 2), round(cy + R0 * math.cos(math.radians(a)), 2))
    def P(a): return (cx + R0, cy) if abs(a - 90) < .01 else (cx + half, y0 + 8) if abs(a - 180 + h) < .01 else (cx - half, y0 + 8) if abs(a - 180 - h) < .01 else (cx - R0, cy) if abs(a - 270) < .01 else pt(a)
    # THE CONTROLS ON BOTH SIDES OF THE WAY IN, AND NO PICTURES (owner 2026-12-31: the pictures stay in YOUR COMPANION, "i dont need them in the rest of the training map. Just the wall text").
    # Each takes four of the nine pieces: on three, 233 wide, the 288 of it was cut off at both ends by the walls beside it
    for side in (0, 1):
        base = 90 if not side else 180 + h; off = 0.
        i = 0; w = 288; at = 5 if not side else 0
        while i < 9:
            if i == at: off = facet(P(base + st * i), P(base + st * (i + 4)), main_, off, w, "RQCTRL01", (30, 30 + w * CHART_H // CHART_W), CHART_W / float(w)); i += 4
            else: off = facet(P(base + st * i), P(base + st * (i + 1)), main_, off); i += 1
    # the south wall, east to west: where a wing lets you out again, the hall you came by, the way out
    edge = [(cx + half, None), (cx + 224, None), (cx + 80, "back"), (cx + 72, None), (cx - 72, "in"), (cx - 80, None), (cx - 224, "out"), (cx - half, None)]
    for (xa, _), (xb, what) in zip(edge, edge[1:]):
        if what is None: A((xa, y0 + 8), (xb, y0 + 8), -xa); continue
        R(xb, y0, xa, y0 + 8, ftex=neo("F"), tag=tag, wall=WALL); LINK.append((y0 + 8, xb, xa, main_))
    mouth(cx + 152, y0, 0, False, 820)
    CUR[0] = "PURPLE"; R(cx - 88 - 128, y0 - 150, cx - 88, y0, tag=190, wall=WALL, ftex=neo("F"), ceil=140)
    R(cx - 88 - 112, y0 - 132, cx - 88 - 16, y0 - 36, floor=0, ceil=140, ftex="GATE3", light=255, tag=191, wall=WALL)
    CUR[0] = "BLUE"; hang("THE WAY OUT", "PURPLE", cx - 152, y0 + 14, 160, 20, 140, angle=90)
    # the middle: a round stage with a beam of light on it, and what each wing is about standing before its gate
    ring = lambda x, y, r, n: [(round(x + r * math.cos(math.radians(360. * i / n)), 2), round(y + r * math.sin(math.radians(360. * i / n)), 2)) for i in range(n)]
    low = psec(6, CEIL, neo("F"), tag); top = psec(12, CEIL, neo("F"), tag); loop(ring(cx, cy - 60, 150, 32), main_, low, neo("S")); loop(ring(cx, cy - 60, 120, 32), low, top, neo("S"))
    ppad(top, cx, cy - 60, 72, tag, 12)
    hang("DOOM ARCADE VR", "THIN", cx, cy - 60, 318, 40, 520); hang("RSQ UBQ SERIES", "GOLD", cx, cy - 60, 262, 46, 460); hang("PICK A GATE", "THIN", cx, cy - 60, 216, 17, 300)
    return yn
LOB = []

def crate(x, y, zb, tag):
    """a 64 x 64 x 64 crate on the map's 64 grid (so its top lines up): OCRATA01 at half size on every face"""
    x -= x % 64; y -= y % 64
    R(x, y, x + 64, y + 64, floor=zb + 64, ceil=zb + CEIL, ftex="OCRATA01", tag=tag, side="OCRATA01", sscale=2.0, fscale=2.0)

def drawn(k, x0, y0, x1, y1, **a):
    """a piece of the room's floor at another height: the drawing goes on over it"""
    return R(x0, y0, x1, y1, ftex=neo("F"), tag=100 + k, **a)

def pad(x, y, tex, zb=0, half=64, tag=0):
    """where somebody stands: a ring of light in the floor, in the room's colour (tex, the old pads' OTEX plate, is not used any more)"""
    R(x - half, y - half, x + half, y + half, floor=zb, ceil=zb + CEIL, ftex=neo("O"), tag=tag, pan=(x - half, y + half, half * 2, half * 2), size=half * 2)

SIGNS = []   # (n, name, colour, [lines])
# THE BOARDS (owner 2026-12-14 09:28: "we are wasting wall real estate when we could have clear instructions"): one big
# instruction board per room, 256 x 128 on the west wall and again on the east, 36..164 over the floor (RQKBnn, 4 pixels a
# map unit). Its lines are the moves' own words from design/controls/F1_CORE.md where a move has a row there.
# THE BOARD IS A CHECKLIST (owner 2026-12-14 10:21: "the walls need to be a checklist which change color as we accomplish
# them"; "you have the same text three times on three walls"): ONE board per room, on the wall you face. A line of what
# the room is about, then its steps, each with a box; a step done turns green (the script swaps the board's texture:
# RQBkkmm, room kk, mm the done steps as hex bits; the board's line carries the id 900 + k). Every step is something the
# script can see happen (classes.zs Step). Buttons are RSQ Controls' own.
BOARD = {
    20: ("YOUR BODY", "CYAN", "THIS IS YOU IN THE MIRROR. KEEP BOTH HANDS EMPTY. ANY ORDER",
         ["LOOK DOWN AT YOUR OWN BODY", "LOOK AHEAD. BOTH CONTROLLERS FLAT ON YOUR CHEST, CLOSE TOGETHER. PRESS NOTHING, HOLD STILL",
          "WALK TO THE MIRROR AND LAY A HAND FLAT ON IT", "MIDDLE FINGER: SQUEEZE GRIP, HAND UP, BACK OF YOUR HAND TO THE MIRROR. OR CLICK A STICK TWICE", "KICK: PUSH THE RIGHT STICK DOWN"]),
    21: ("YOUR COMPANION", "GREEN", "RIP, YOUR MARINE. STUCK? STAND ON THE PAD ON YOUR RIGHT, HOLD A",
         ["WAIT: HE WALKS ON STAGE AND SHOWS SOME MOVES", "STAY: WALK UP TO HIM AND PRESS A",
          "COME HERE: PRESS A ON HIM AGAIN", "HE FALLS DOWN: WALK TO HIM AND PRESS A"]),
    22: ("THE WHIP", "BROWN", "THE WHIP IS IN YOUR MAIN HAND. HOLD THE TRIGGER TO LET THE CHAIN OUT",
         ["CRACK IT AT THE MONSTER: HOLD TRIGGER, HAND BACK, THROW FORWARD, STOP SHORT", "SHIELD: HOLD TRIGGER AND SPIN YOUR WRIST IN CIRCLES",
          "CATCH: OFF HAND UP AT YOUR EYES. CRACK THE WHIP UP AT THE SHINING BODY. KEEP THE TRIGGER HELD", "SWING ACROSS THE PIT ON IT, THEN LET GO OF THE TRIGGER",
          "FLAME WHIP: HOLD IT HIGH AND STILL, THEN SWING IT DOWN HARD"]),
    23: room_gadgets.BOARD, **room_rip.BOARD,
    0: ("THE DOOR", "COMMON", "YOUR HANDS START EMPTY. PRESSING A ALSO WORKS FOR BOTH STEPS",
        ["TOUCH THE RED BUTTON WITH YOUR FIST. OR STAND AT IT AND PRESS A", "HAND ON THE DOOR, SQUEEZE GRIP, RAISE YOUR HAND. OR PRESS A AT THE DOOR"]),
    1: ("THE WHEEL", "FIREBLU", "HOLD THE RIGHT GRIP AND CLICK THE RIGHT STICK: THE GUN WHEEL OPENS",
        ["POINT YOUR MAIN HAND AT A GUN CARD, PULL THE MAIN TRIGGER", "OPEN IT AGAIN. POINT YOUR OFF HAND AT A GUN CARD, PULL THE OFF TRIGGER",
         "OPEN IT. HOLD RIGHT GRIP, PULL THE OFF TRIGGER ON A CARD: THE GUN GOES TO YOUR OFF HAND, THE WHEEL STAYS OPEN",
         "HOLD RIGHT GRIP, PULL THE MAIN TRIGGER ON A CARD. LET GO OF THE GRIP. PULL THE TRIGGER ON A HOLSTER RING: THE GUN GOES IN THAT HOLSTER"]),
    2: ("HOLSTERS", "BROWN", "YOU HAVE HOLSTERS AT YOUR HIPS, CHEST AND SHOULDERS. THE FIGURE SHOWS YOU",
        ["MAIN HAND: HOLD THE GUN AT YOUR SHOULDER AND PRESS A. IT GOES IN THE HOLSTER", "OFF HAND: PUT YOUR EMPTY HAND AT THAT SHOULDER, SQUEEZE GRIP. YOU DRAW THE GUN",
         "RESET YOUR BODY: LOOK AHEAD, BOTH HANDS FLAT ON YOUR CHEST, HOLD STILL"]),
    3: ("GUNS", "PURPLE", "SHOOT, RELOAD, AND HOLD THE GUN STEADY",
        ["SHOOT THE RED LOCK 8 TIMES", "WHEN THE GUN IS EMPTY, RELOAD: HOLD RIGHT GRIP, PUSH THE RIGHT STICK DOWN", "STEADY: PUT YOUR OFF HAND ON THE GUN IN FRONT OF YOUR TRIGGER HAND, SQUEEZE THE OFF GRIP",
         "SHOVE: PUSH THE BACK OF THE SHOTGUN INTO THE MONSTER"]),
    4: ("TWO HANDS", "FIREBLU", "EACH HAND FIRES ITS OWN GUN",
        ["HOLD RIGHT GRIP AND PRESS A: A SECOND GUN APPEARS IN YOUR OFF HAND", "SHOOT THE LEFT RED LOCK WITH ONE HAND'S GUN", "SHOOT THE RIGHT RED LOCK WITH THE OTHER HAND'S GUN"]),
    5: ("HANDS", "GRAY", "EMPTY HANDS ARE FISTS. A PUNCH THAT LANDS STUNS THE MONSTER FOR A MOMENT",
        ["JAB: PUNCH STRAIGHT FORWARD INTO IT", "HOOK: SWING YOUR FIST IN FROM THE SIDE", "UPPERCUT: SWING YOUR FIST UP FROM BELOW",
         "GROUND POUND: BOTH FISTS DOWN HARD, TOGETHER, IN FRONT OF YOU", "CLEAR OUT: HANDS APART, THEN PUSH BOTH FORWARD TOGETHER"]),
    7: ("SHIELDSAW", "BLACK", "THE SHIELD IS IN YOUR OFF HAND",
        ["BLOCK: HOLD THE SHIELD BETWEEN YOU AND THE SHOT", "BASH: SHOVE THE SHIELD INTO THE MONSTER", "HOLD THE OFF TRIGGER AND POINT THE SHIELD AT THE MONSTER: A RING APPEARS",
         "KEEP HOLDING THE OFF TRIGGER, SWING, LET GO: THE DISC FLIES", "HIT THE MONSTER WITH THE DISC",
         "PERFECT BLOCK: PUSH THE SHIELD INTO THE SHOT JUST AS IT HITS"]),
    8: ("SABER", "WHITE", "THE SABER IS IN YOUR MAIN HAND",
        ["CUT: SWING THE BLADE THROUGH THE MONSTER", "BLOCK: HOLD THE BLADE ACROSS THE PATH OF THE SHOT", "THROW: HOLD THE TRIGGER, SWING, LET GO. IT COMES BACK"]),
    9: ("REACH", "ABYSS", "THE KEY IS BEHIND THE BARS ON YOUR RIGHT",
        ["OFF HAND OUT, PALM TOWARD THE KEY, FLICK YOUR WRIST BACK: THE KEY FLIES TO YOU", "WALK TO THE BARREL, SQUEEZE THE OFF GRIP ON IT TO PICK IT UP AND CARRY IT",
         "LOOK AT THE BRICK WALL AND PULL THE OFF TRIGGER: THE BARREL FLIES THERE", "LOOK WHERE YOU WANT IT TO GO AND PUNCH THE NEXT BARREL: IT FLIES THERE"]),
    10: ("GRENADES", "YELLOW", "GRENADES ARE ON YOUR BELT",
         ["MAIN HAND TO THE FRONT OF YOUR BELT, PRESS A: A GRENADE. OFF TRIGGER ON ITS RING PULLS THE PIN. HOLD MAIN TRIGGER, SWING, LET GO", "THROW ONE OVER THE LOW WALL SO IT LANDS BY THE RED LOCK",
          "CHANGE TYPE: PIN STILL IN, HOLD GRIP AND PULL THE TRIGGER OF THE GRENADE HAND", "PIN WITH YOUR TEETH: BRING THE GRENADE TO YOUR MOUTH, HOLD ITS TRIGGER"]),
    # FLASHLIGHT AND FLARE (owner 2026-12-15 08:02: "save grenades until this grenade room, then after it we have the
    # Flashlight and Flare room"): RSQ FnF's own moves, worded from its README and the RSQ Avatar's (the flashlight clip
    # on the chest toward the off hand, the Flare holster on the off hand's hip)
    # (with the RSQ Avatar, which HOLSTERS already needs, both hang at the off hip: the flare in its holster, the
    # flashlight's clip behind it; rig 12-15: the chest clip of FnF's own README is not used then)
    # (2026-12-24: FnF's defaults since 12-18 are the light on the helmet, the off grip twice, and the flare gun in the pocket: the board had still the clip and the hand flare)
    19: ("FLASHLIGHT AND FLARE", "WHITE", "THE LIGHT IS ON YOUR HELMET. THE FLARE GUN IS AT YOUR OFF-HAND HIP",
         ["LIGHT ON: SQUEEZE THE OFF GRIP TWICE, FAST", "LIGHT OFF: SQUEEZE THE OFF GRIP TWICE, FAST, AGAIN",
          "FLARE GUN: OFF HAND BESIDE YOUR OFF-HAND HIP, SQUEEZE GRIP", "FIRE IT: PULL THE OFF TRIGGER. SQUEEZE GRIP THERE AGAIN TO PUT IT AWAY"]),
    11: ("GRAPPLE", "GREEN", "THE WAY OUT IS UP ON THE HIGH LEDGE",
         ["AIM AT THE MONSTER, CLICK THE RIGHT STICK: YOU FLY TO IT AND KICK IT", "RIGHT AFTER THE KICK, JUMP (RIGHT STICK UP) AND HOOK THE OTHER MONSTER IN THE AIR",
          "GROUND POUND: WHILE IN THE AIR, SWING BOTH FISTS DOWN HARD",
          "AIM AT THE WALL ABOVE THE LEDGE, CLICK THE RIGHT STICK", "FLY UP ONTO THE LEDGE"]),
    12: ("SLOW", "CYAN", "THE MONSTER IS TOO FAST TO HIT. SLOW MOTION USES UP ADRENALINE. KILLS REFILL IT",
         ["SLOW TIME: CROSS YOUR WRISTS IN FRONT OF YOUR FACE, OR CLICK THE LEFT STICK", "HIT THE MONSTER WHILE TIME IS SLOW", "CRISIS DIVE: HOLD RIGHT GRIP AND CLICK THE LEFT STICK"]),
    13: ("DOWN", "BROWN", "A HIT THAT WOULD KILL YOU KNOCKS YOU DOWN INSTEAD", ["LET THE MONSTER HIT YOU", "WHILE YOU ARE DOWN, SHOOT YOUR TARGET TO GET BACK UP"]),
    14: ("MONSTER TIERS", "COMMON", "A MONSTER'S COLOR SAYS HOW TOUGH IT IS. THEY GET TOUGHER AS YOU PLAY", ["KILL THE COMMON WAVE", "KILL THE GREEN WAVE", "KILL THE BLUE WAVE"]),
    15: ("THE BOSS", "RED", "KILL THESE MONSTERS: EVERY KILL FILLS THE BOSS METER. THEY STAND STILL AND WILL NOT ATTACK",
         ["WHEN THE METER IS FULL, TURN THE INSIDE OF YOUR OFF WRIST TO YOUR EYES", "POINT AT THE GOLD START FIGHT CARD THERE AND PRESS A"]),
    # THE BOSS'S SECOND BOARD, shown once the fight is called (owner 2026-12-15 09:47: "once the boss comes in we can change
    # the board to say that thralls reduce its damage taken ... kill the thralls to kill the boss easier, each time you
    # bring down the boss bar it gets reinforcements and ... invuln or phrase it succinctly"). The numbers are RSQ
    # Miniboss's own (its README: the Boss takes 20% of each blow with every thrall up, 100% with none; 2 lives in this room, owner 10:34; a life
    # lost: 5 s it cannot be hurt, rsqmb_invuln, and its thralls come back, rig 12-15). Key 115: textures RQB115mm; no room of its own.
    115: ("THE BOSS", "RED", "THE BOSS HAS 2 LIVES. ITS HELPERS STAND STILL AND WILL NOT ATTACK",
          ["KILL ITS HELPERS FIRST: WHILE THEY ALL LIVE, THE BOSS TAKES ONLY 20% DAMAGE",
           "KILL THE BOSS. EACH TIME IT LOSES A LIFE, IT CANNOT BE HURT FOR 5 SECONDS AND UP TO 2 HELPERS COME BACK"]),
    16: ("HEADLOCK", "GRAY", "YOUR OFF HAND CAN GRAB A MONSTER",
         ["PUT YOUR OFF HAND ON THE MONSTER, SQUEEZE AND HOLD THE OFF GRIP", "KEEP HOLDING. PUNCH IT 3 TIMES WITH YOUR OTHER FIST: THE THIRD SENDS IT FLYING",
          "GRAB IT AGAIN, SWING YOUR OFF ARM, LET GO OF THE GRIP: YOU THROW IT",
          "WALL SPLAT: PUNCH THE MONSTER STANDING BY THE WALL INTO THE WALL"]),
    # (owner 2026-12-15 11:44: "can we note that smoking slow mo is different than regular slow mo, more advantageous, and
    # don't we get unlimited mags or something else?": the window's own parts, RSQ Avatar smoke80.zs: no reloads, damage
    # taken x0.25, your hits x1.5, 15 s)
    17: ("SMOKE BREAK", "FIREBLU", "15 SECONDS: NO RELOADS, 1/4 DAMAGE, HITS X1.5",
         ["MAIN HAND TO THE POCKET ON YOUR CHEST STRAP, ON YOUR OFF-HAND SIDE: SQUEEZE GRIP", "CIGARETTE TO YOUR LIPS, PRESS A",
          "QUICK: HOLD THE LIGHTER FLAME TO THE TIP AND PULL THE OFF TRIGGER", "SMOKE IT: 15 SECONDS OF SLOW TIME",
          "A KEY RISES WHEN IT IS LIT: TAKE IT", "THE KEY OPENS THE DOOR: HAND ON THE DOOR, SQUEEZE GRIP, LIFT"]),
    18: ("THE FORCE", "WHITE", "SABER IN YOUR MAIN HAND, OFF HAND EMPTY",
         ["PUSH: HOLD RIGHT GRIP AND PULL THE SABER HAND'S TRIGGER", "PULL: HOLD RIGHT GRIP AND THE OFF TRIGGER, YANK YOUR OFF HAND BACK TOWARD YOU",
          "HOLD IT: HOLD RIGHT GRIP AND THE OFF TRIGGER, POINT YOUR OFF HAND AT THE MONSTER, KEEP STILL", "FORCE JUMP: HOLD THE RIGHT STICK UP"]),
}
# THE LEFT-HANDED BOARDS (owner 2026-12-15 03:19: "the boards need to change with the control scheme, we advertise left
# hand support"). QuestZDoom's left-handed scheme swaps the hands (questzdoom a85c819 QzDoom_OpenXR.cpp:397-416): the
# modifier is the LEFT grip, the main hand's stick is the LEFT one, the off hand's the RIGHT one, and the main hand's
# buttons are X / Y. A board that names a controller is drawn a second time in those words, RQLkkmm beside RQBkkmm
# (classes.zs BoardShow takes RQL when the scheme is left-handed and the room has one). Only a CONTROLLER's words are
# swapped, each by its own phrase: "THE LEFT RED LOCK", "THE BARS ON YOUR RIGHT" and "4 ROUNDS LEFT" are places and
# counts, and "RIGHT GRIP + A TRIGGER" keeps its "A" (the word, not the button).
LEFTY_WORDS = (("RIGHT GRIP", "LEFT GRIP"), ("RIGHT STICK", "LEFT STICK"), ("LEFT STICK", "RIGHT STICK"),
               ("PRESS A", "PRESS X"), ("A WORKS ON BOTH", "X WORKS ON BOTH"))
def lefty(text):
    for i, (a, b) in enumerate(LEFTY_WORDS): text = text.replace(a, "\x00%d\x00" % i)
    for i, (a, b) in enumerate(LEFTY_WORDS): text = text.replace("\x00%d\x00" % i, b)
    return text

def lockspot(k, x, y, lo, zb=0, n=2):
    T(x, y - 16, tid=100 * k + n, z=lo)

def build():
    y = 0; OX[0] = 0
    # ---- 20 YOUR BODY (Cyan), THE FIRST ROOM (owner 2026-12-24 16:51: "you need a room of your own it has to be the first fuckin room"): a mirror as big as a wall (the engine's own, line
    # special 182: hw_portal.cpp), a mark on the floor to stand on, a zombie to be rude to. What clears it is seen by RSQ Avatar (its RSQAV_BodyService) and the controllers
    k = 20; y0 = y
    y = room(k, y0, 480, "CYAN", "GREEN", WALL, x0=-384, nb=(-376, -136), mid=(374, 372))
    R(-116, y0 + 480, 96, y0 + 482, floor=0, ceil=168, ftex=neo("F"), wall="RQYBLK", side=WALL, mirror=True, lid=970)      # (the room's own floor and light right up to the glass: any other is a line across its foot, twice as thick in the mirror: the owner, 2026-12-25)
    for mx in (-122, 96): R(mx, y0 + 480, mx + 6, y0 + 482, floor=0, ceil=174, light=255, wall=ctex("CYAN"), side=WALL)
    T(-10, y0 + 190, ttype=1, angle=90)
    pad(-270, y0 + 350, "0TECHB07", half=32, tag=100 + k); T(-270, y0 + 350, tid=100 * k + 1)
    # ---- 21 YOUR COMPANION (Green), after YOUR BODY (owner 2026-12-24 17:23: "his room should be after yours, it can be larger if it needs to be"): RSQ Companion's own
    y = stage_room(21, y, "GREEN", "BLUE")
    lobby(y)
    roster()
    # ======== GUNS, the first gate
    y = wing(0); zb = 0
    # ---- 2 HOLSTERS (Brown), before THE WHEEL (owner 2026-12-15 02:58: holstering before the Wheel assigns a holster): RSQ Avatar. The figure on the pad; holster with the main hand, draw with the off hand
    k = 2; y0 = y
    y = room(k, y0, 448, "BROWN", "FIREBLU", WALL, mid=(256, 250))
    pad(0, y0 + 250, "0HEXAA08", half=48, tag=100 + k); T(0, y0 + 250, tid=100 * k + 7, angle=90)
    pad(-180, y0 + 370, "0TECHB01", half=36, tag=100 + k); T(-180, y0 + 370, tid=100 * k + 1)
    # ---- 1 THE WHEEL (FireBlu): the guns are on the Wheel; take one
    k = 1; y0 = y
    y = room(k, y0, 448, "FIREBLU", "PURPLE", WALL)
    pad(-120, y0 + 300, "0TECHB06", half=40, tag=100 + k); T(-120, y0 + 300, tid=100 * k + 1)
    # ---- 3 GUNS (Purple): the lock takes more rounds than the gun is left with
    k = 3; y0 = y
    y = room(k, y0, 640, "PURPLE", "FIREBLU", WALL)
    plate(40, y0 + 640, 0, WALL); lockspot(k, 40, y0 + 640, 16)
    pad(-170, y0 + 200, "0TECHB02", half=48, tag=100 + k); T(-170, y0 + 200, tid=100 * k + 1)
    # ---- 4 TWO HANDS (FireBlu): two locks; each wants a different gun
    k = 4; y0 = y
    y = room(k, y0, 512, "FIREBLU", "BLUE", WALL, nb=(-250, -90))
    plate(-40, y0 + 512, 0, WALL); lockspot(k, -40, y0 + 512, 16)
    plate(52, y0 + 512, 0, WALL); lockspot(k, 52, y0 + 512, 16, n=5)
    pad(-150, y0 + 230, "0TECHB06", half=48, tag=100 + k); T(-150, y0 + 230, tid=100 * k + 1)
    wing_end(0, y, 0)
    # ======== HANDS, the second gate
    y = wing(1); zb = 0
    # ---- 0 THE DOOR (Common): fists only; a door with no switch: a hand lifts it (RSQ Melee), Use opens it
    k = 0; y0 = y
    y = room(k, y0, 384, "COMMON", "GRAY", WALL, mid=(256, 0), door_use=dict(special=12, args=(0, 16, 150)))   # Door_Raise, arg 0: an ordinary door
    # THE BUTTON, NORMAL SIZE (owner 2026-12-15 16:38: "can't make a normal size button out of a giant body size button",
    # "can't make it not trigger itself"). It was 64 x 64 (2 m square) in an 80 x 80 hazard frame, a switch line any use
    # from 64 units out could work, with a target in front of it that heard blows. Now: 10 x 10 (30 cm) at chest height
    # (37 to 47 over the floor) in a 14 x 14 frame, NO special on its line and no target: the script presses it when a
    # hand is on it, or on Use / A beside it (classes.zs ButtonTick). Its faces keep line id 950 (the script finds it by them).
    R(45, y0 + 384, 59, y0 + 386, floor=35, ceil=49, light=255, wall="0WRNGA01", side=WALL)
    R(47, y0 + 384, 57, y0 + 386, floor=37, ceil=47, light=255, wall="OSWTCHB1", side=WALL, wscale=3.2, lid=950)
    T(-120, y0 + 300, tid=1)
    # ---- 5 HANDS (Gray): punch the teacher three times
    k = 5; y0 = y
    y = room(k, y0, 512, "GRAY", "GRAY", WALL, mid=(256, 300), nblo=68)        # (the board over the ring's posts, 56 high: one stood before its last line)
    drawn(k, -158, y0 + 300 - 158, 158, y0 + 300 + 158, floor=8, side=neo("S"))                                  # the ring: a step up, a post at each corner
    for px in (-146, 146):
        for py in (-146, 146): R(px - 5, y0 + 300 + py - 5, px + 5, y0 + 300 + py + 5, floor=56, ftex="RQYBLK", side=neo("P", "RED" if px * py > 0 else "BLUE"), tag=100 + k, post=True)
    pad(0, y0 + 300, "0TECHB07", zb=8, tag=100 + k); T(0, y0 + 300, tid=100 * k + 1)
    # ---- 16 HEADLOCK (Gray), standing here after HANDS: the off grip takes the teacher; the combo; the throw
    k = 16; y0 = y
    y = room(k, y0, 512, "GRAY", "BLACK", WALL, mid=(256, 280), nblo=68)
    drawn(k, -158, y0 + 280 - 158, 158, y0 + 280 + 158, floor=8, side=neo("S"))                                  # the ring: a step up, a post at each corner
    for px in (-146, 146):
        for py in (-146, 146): R(px - 5, y0 + 280 + py - 5, px + 5, y0 + 280 + py + 5, floor=56, ftex="RQYBLK", side=neo("P", "RED" if px * py > 0 else "BLUE"), tag=100 + k, post=True)
    pad(0, y0 + 280, "0TECHB07", zb=8, tag=100 + k); T(0, y0 + 280, tid=100 * k + 1)
    pad(-196, y0 + 250, "0TECHB02", half=32, tag=100 + k); T(-196, y0 + 250, tid=100 * k + 3)
    # ---- 7 SHIELDSAW (Black): the lock takes only the thrown disc
    k = 7; y0 = y
    y = room(k, y0, 576, "BLACK", "ABYSS", WALL, mid=(256, 330))
    pad(-150, y0 + 260, "0TECHB07", half=48, tag=100 + k); T(-150, y0 + 260, tid=100 * k + 1)
    pad(60, y0 + 200, "0HEXAA08", half=48, tag=100 + k); T(60, y0 + 200, tid=100 * k + 7, angle=90)
    # ---- 9 REACH (Abyss): the key in a cage let into the east wall; then a barrel to the brick panel
    k = 9; y0 = y
    y = room(k, y0, 512, "ABYSS", "BLUE", WALL, nb=(-250, -70))
    R(256, y0 + 150, 352, y0 + 280, ftex="0GOOPY01", light=255, tag=100 + k, wall=WALL, mid="OLASRA16")
    pad(-80, y0 + 250, "0TECHB02", half=56, tag=100 + k)
    R(-62, y0 + 512, 90, y0 + 514, floor=0, ceil=140, light=224, wall="0WRNGA01", side=WALL)
    R(-50, y0 + 512, 78, y0 + 514, floor=0, ceil=128, light=224, wall="OTUDRB20", side=WALL)
    # THE KEY ON A PEDESTAL (owner 2026-12-15 06:46: "just put the key on a raised pedestal"): it lay on the cage floor,
    # behind the bars and under the palm's line; now chest high (40) on a lit block just inside the bars
    R(272, y0 + 199, 304, y0 + 231, floor=40, ftex="0TECHB02", light=255, tag=100 + k, wall=WALL, side="0WRNGA01", nobars=True)
    T(-80, y0 + 250, tid=100 * k + 1); T(288, y0 + 215, ttype=6)
    T(-200, y0 + 140, tid=100 * k + 3); T(14, y0 + 470, tid=100 * k + 4)
    wing_end(1, y, 0)
    # ======== POWERS, the third gate
    y = wing(2); zb = 0
    # ---- 8 SABER (White): the lock takes only the blade
    k = 8; y0 = y
    y = room(k, y0, 512, "WHITE", "WHITE", WALL)
    pad(-150, y0 + 240, "0TECHB07", half=48, tag=100 + k); T(-150, y0 + 240, tid=100 * k + 1)
    pad(60, y0 + 200, "0HEXAA08", half=48, tag=100 + k); T(60, y0 + 200, tid=100 * k + 7, angle=90)
    # ---- 18 THE FORCE (White), standing here after SABER: push, pull, grip, the Force jump
    k = 18; y0 = y
    y = room(k, y0, 576, "WHITE", "BROWN", WALL, mid=(256, 330))
    pad(0, y0 + 330, "0TECHB07", half=48, tag=100 + k); T(0, y0 + 330, tid=100 * k + 1)
    # ---- 22 THE WHIP (Brown): crack it, circle it, catch something overhead and swing (RSQ Whip as RSQ Castlevania's, 2026-12-24). The pit is a step deep: a fall costs nothing
    k = 22; y0 = y
    y = room(k, y0, 640, "BROWN", "GREEN", WALL)
    R(-W, y0 + 330, W, y0 + 442, floor=-24, ftex="0LAVAD03", light=255, tag=100 + k, wall=WALL, side=WALL)
    pad(-150, y0 + 200, 0, half=48, tag=100 + k); T(-150, y0 + 200, tid=100 * k + 1)
    T(30, y0 + 386, tid=100 * k + 3); T(-110, y0 + 386, tid=100 * k + 4)
    # ---- 11 GRAPPLE (Green): acid wall to wall, the exit on a ledge 96 up
    k = 11; y0 = y
    y = room(k, y0, 640, "GREEN", "CYAN", WALL, zout=96)
    R(-W, y0 + 160, W, y0 + 448, floor=-24, ftex="0NUKEA01", light=255, tag=100 + k, wall=WALL, side=WALL)
    R(-W, y0 + 448, W, y0 + 640, floor=96, ftex=neo("F"), tag=100 + k, wall=WALL, side=WALL)
    R(-W, y0 + 448, W, y0 + 456, floor=96, ftex="0WRNGA01", tag=100 + k, wall=WALL, side=WALL)
    # the way round for a player with no grapple: stairs along the east wall behind a panel (the script opens it)
    R(192, y0 + 160, W, y0 + 176, floor=0, ceil=0, ftex="0GRATA01", tag=300 + k, wall=WALL, side=WALL, door=True)
    for i, f in enumerate((24, 48, 72, 96)):
        R(192, y0 + 176 + 68 * i, W, y0 + 176 + 68 * (i + 1), floor=f, ftex="0GRATA01", tag=100 + k, wall=WALL, side=WALL)
    switch(10, y0 + 640, "0LGHTD05", 96 + 110, WALL, 0, (0, 0, 0))
    T(-90, y0 + 300, tid=100 * k + 1, z=40)
    # ---- 12 SLOW (Cyan), 96 up from here on: an ice lane the teacher slides along
    k = 12; y0 = y; zb = 96
    y = room(k, y0, 512, "CYAN", "BLUE", WALL, zb=zb)
    R(-W, y0 + 232, W, y0 + 360, floor=zb, ceil=zb + CEIL, ftex="0ICYWA01", light=255, tag=100 + k, wall=WALL)
    R(-W, y0 + 216, W, y0 + 232, floor=zb, ceil=zb + CEIL, ftex="0WRNGA01", tag=100 + k, wall=WALL)
    T(0, y0 + 296, tid=100 * k + 1, z=28)
    wing_end(2, y, 96)
    # ======== GEAR, the fourth gate
    y = wing(3); zb = 0
    # ---- 10 GRENADES (Yellow): a waist-high wall across the room, the lock low behind it
    k = 10; y0 = y
    # THE BOARD HANGS HIGHER HERE, AND THE ROOM IS NAMED FOR WHAT IT TEACHES (owner 2026-12-15 07:54: "wall is too high cannot
    # read bottom instruction, also for a room called fire and light it seems to be about the grenade"): the 44-high wall
    # across the room hid the board's bottom rows (board 36 to 156); now 68 to 188, under the 192 ceiling. FIRE AND LIGHT until then.
    y = room(k, y0, 576, "YELLOW", "WHITE", WALL, nblo=68, chy=316, chlo=68)      # (the controls as high as the board, and clear of the crate)
    R(-W, y0 + 300, W, y0 + 332, ftex="0LAVAD03", tag=100 + k, wall=WALL, light=255)
    # (the wall 32 high, was 44: at a 1.2 m eye it stood level with the eyes and cut the board's last row even raised; rig 12-15)
    R(-W, y0 + 268, W, y0 + 300, floor=32, ftex="0WRNGA01", tag=100 + k, wall=WALL, side=WALL)
    R(112, y0 + 268, 240, y0 + 300, floor=32, ftex="0GRATA01", tag=300 + k, wall=WALL, side=WALL)   # sinks to the floor (the script)
    plate(40, y0 + 576, 0, WALL, lo=14); lockspot(k, 40, y0 + 576, 14)
    crate(-200, y0 + 130, 0, 100 + k)
    pad(60, y0 + 170, "0HEXAA08", half=40, tag=100 + k); T(60, y0 + 170, tid=100 * k + 7, angle=90)
    T(-100, y0 + 190, tid=100 * k + 1)
    # ---- 19 FLASHLIGHT AND FLARE (White), standing here after GRENADES: a dim room, the figure on its pad
    k = 19; y0 = y
    y = room(k, y0, 512, "WHITE", "YELLOW", WALL, light=80)
    pad(-150, y0 + 240, "0TECHB07", half=48, tag=100 + k); T(-150, y0 + 240, tid=100 * k + 1)
    pad(60, y0 + 200, "0HEXAA08", half=48, tag=100 + k); T(60, y0 + 200, tid=100 * k + 7, angle=90)
    y = room_gadgets.build(sys.modules[__name__], y)
    wing_end(3, y, 0)
    # ======== THE FIGHT, the fifth gate
    y = wing(4); zb = 0
    # ---- 13 DOWN (Brown): a monster's killing hit puts you DOWN (RSQ SlowMo); kill your target to get up
    k = 13; y0 = y
    y = room(k, y0, 512, "BROWN", "COMMON", WALL, zb=zb)
    pad(0, y0 + 400, "0TLPTA14", zb=zb, half=40, tag=100 + k)
    pad(-170, y0 + 170, "0TECHB01", zb=zb, half=40, tag=100 + k)
    T(-170, y0 + 170, tid=100 * k + 1, z=0); T(0, y0 + 400, tid=100 * k + 6, z=0)
    # ---- 14 MONSTER TIERS (Common, then Green, then Blue): three waves; the real World Tier goes up after each
    k = 14; y0 = y
    y = room(k, y0, 640, "COMMON", "RED", WALL, zb=zb)
    R(-W, y0 + 384, W, y0 + 400, floor=zb, ceil=zb + CEIL, ftex="0WRNGA01", tag=100 + k, wall=WALL)
    for i, x in enumerate((-160, 0, 160)): T(x, y0 + 520, tid=100 * k + 6 + i, z=0)
    pad(-180, y0 + 150, "0TECHB07", zb=zb, half=40, tag=100 + k); T(-180, y0 + 150, tid=100 * k + 1, z=0)
    # ---- 15 THE BOSS (Red): the Start Fight button; the plate in the middle opens the door too
    k = 15; y0 = y
    y = room(k, y0, 512, "RED", "FIREBLU", WALL, zb=zb, x0=-384, x1=384, mid=(384, 340))
    R(-48, y0 + 300, 48, y0 + 396, floor=zb, ceil=zb + CEIL, ftex="0WRNGA01", tag=100 + k, wall=WALL)
    R(-32, y0 + 316, 32, y0 + 380, floor=zb, ceil=zb + CEIL, ftex="0TLPTA01", light=255, tag=150, wall=WALL)
    pad(120, y0 + 170, "0HEXAA08", zb=zb, half=40, tag=100 + k); T(120, y0 + 170, tid=100 * k + 7, angle=90, z=0)
    pad(-160, y0 + 330, "0TECHB04", zb=zb, half=40, tag=100 + k); T(-160, y0 + 330, tid=100 * k + 1, z=0)
    # ---- 17 SMOKE BREAK (FireBlu), the last room (owner 13:01: "have time-smokes be the last thing for the player to do")
    k = 17; y0 = y
    # THE WAY OUT IS A LOCKED DOOR (owner 2026-12-15 15:34: "the cig room should have a key in it and teach us to use the
    # key on the door to get out"; 15:35: "a pedestal that raises with a key on it once we light a cigarette and thats how
    # we exit"): the room's door is Door_LockedRaise for the red card (special 13, lock 1), yours to lift. The pedestal is
    # a 32 x 32 block flush with the floor (tag 400 + k) that the script raises 40 with the key on it (spot 100k + 3) when
    # the cigarette is lit (classes.zs SmokeKey)
    y = room(k, y0, 448, "FIREBLU", "BLUE", WALL, zb=zb, door_use=dict(special=13, args=(0, 16, 150, 1)), chy=314)      # (past the couch)
    pad(-150, y0 + 260, "0TECHB06", zb=zb, half=40, tag=100 + k); T(-150, y0 + 260, tid=100 * k + 1, z=0)
    R(44, y0 + 244, 76, y0 + 276, floor=zb, ceil=zb + CEIL, ftex="0TECHB02", light=255, tag=400 + k, wall=WALL, side="0WRNGA01", nobars=True)
    T(60, y0 + 260, tid=100 * k + 3, z=0)
    wing_end(4, y, 0)
    # ======== RIP, the sixth wing, behind the first gate
    room_rip.build(sys.modules[__name__], 5)
    OX[0] = ROOMY[3][3]; CUR[0] = "PURPLE"
    for i, q in enumerate((540, 420)): glass(-4, 84, ROOMY[3][0] + q, 0, i, 103)          # before the lock: shoot your way through, or punch
    OX[0] = 0
    dress_rooms()

def wing(n):
    """a wing's column: its first room begins at y 0, behind the portal's mouth"""
    OX[0] = COL * (n + 1); CUR[0] = WINGS[n][1]; mouth(DX, 0, 0, False, 811 + n, 801 + n, 3); return 0
def wing_end(n, y, z): CUR[0] = "BLUE"; mouth(DX, y, z, True, 821 + n, 820, 1 if z else 2, 1 if z else 0); OX[0] = 0
def roster():
    # ---- RSQ Miniboss's roster (classes.zs Start): a sealed room behind the start, three dormant monsters it builds a squad from
    R(-96, -400, 96, -272, floor=0, ceil=128, wall=WALL, light=96)
    for i, x in enumerate((-60, 0, 60)): T(x, -336, tid=991 + i, angle=90)
def dress_rooms():
    """the series' own things, in the room that teaches them: x and y in the room's own column, y from its south wall, z over the floor"""
    def at(k, folder, cls, x, y, h, **a): y0, l, zb, ox = ROOMY[k]; show(k, folder, cls, ox + x, y0 + y, h, **a)
    def mid(k): return ROOMY[k][1] // 2
    G = ("Pistol", "Shotgun", "SuperShotgun", "Chaingun", "RocketLauncher", "PlasmaRifle", "BFG9000", "Chainsaw")
    at(0, "Avatar", "RSQAV_HandR", 176, 190, 90, z=150, spin=1)
    at(2, "Avatar", "RSQTR_VH_Shotgun", 170, 224, 130, z=150, spin=1)
    for i, g in enumerate(G): a = 45. * i; at(1, "Avatar", "RSQTR_VH_" + g, 130 * math.cos(math.radians(a)), 224 + 130 * math.sin(math.radians(a)), 62, z=165, spin=1.2, angle=a, bob=5)
    at(3, "Avatar", "RSQTR_VH_SuperShotgun", 176, 330, 150, z=150, spin=1)
    for x, sp in ((-85, 1), (85, -1)): at(4, "Avatar", "RSQTR_VH_Pistol", x, 256, 90, z=150, spin=sp)
    # (UP: 245 and not 150 where it would turn before a board. Owner 2026-12-31)
    UP = 245
    for x, c in ((-200, "RSQAV_HandL"), (200, "RSQAV_HandR")): at(5, "Avatar", c, x, 190, 80, z=UP, spin=1); at(16, "Avatar", c, x, 170, 80, z=UP, spin=-1)
    at(7, "ShieldSaw", "SSQ_Disc", 176, 330, 130, z=150, spin=7)
    at(8, "QuestSaber", "UBQS_WorldSaber", 176, 300, 110, z=150, spin=2, pitch=30)
    at(18, "QuestSaber", "UBQS_Remote", 176, 260, 60, z=150, spin=3, bob=14)
    at(9, "Avatar", "RSQAV_HandL", -190, 330, 90, z=UP, spin=1)
    at(10, "Grenade", "RSQGN_Thrown", 0, 170, 90, z=150, spin=2)
    for i, n in enumerate(("impact", "incendiary", "freeze", "stun", "flash", "smoke", "charm", "infight")):
        at(10, "Grenade", "RSQGN_Thrown", 236, 116 + 19 * i, 13, z=62, spin=2, skin="nade_%s.png" % n)
    at(19, "FlashFlare", "RSQFF_Gun", -190, 330, 90, z=UP, spin=1.5); at(19, "FlashFlare", "RSQFF_TorchStowed", 190, 330, 90, z=UP, spin=-1.5)
    import random; rnd = random.Random(4)                       # SLOW: a burst of rounds, hanging where they are
    for i in range(46):
        x, y, z = rnd.uniform(-225, 225), rnd.uniform(60, 470), rnd.uniform(70, 230)
        if x < 0 and 110 < y < 402 and z < 200: x = -x          # (not before the controls board: across the room)
        at(12, "SlowMo", "RSQSM_Round", x, y, 9, z=z, angle=90 + rnd.uniform(-9, 9), pitch=rnd.uniform(-8, 8) or .1, only=(0,))
    at(13, "Score", "RSQ_ScoreLifeBeam", 0, 400, 260, add=True)
    at(22, "Whip", "RSQWP_WhipStar", 176, 260, 60, z=150, spin=2); at(22, "Whip", "RSQWP_WhipHandle", -190, 540, 90, z=UP, spin=1)
    at(17, "Avatar", "RSQTR_CigProp", 150, 230, 90, z=150, spin=1, pitch=20)
    at(17, "ArcadeSystems", "RSQAS_PropJukebox", 214, 90, 74, angle=90); at(17, "ArcadeSystems", "RSQAS_PropCouch2", -214, 110, 84, angle=270); at(17, "ArcadeSystems", "RSQAS_PropLava", -220, 190, 34); at(17, "ArcadeSystems", "RSQAS_PropMonstera", 214, 400, 60)
    room_gadgets.dress(sys.modules[__name__], at); room_rip.dress(sys.modules[__name__], at)
    cx, cy, yn, _ = LOB[0]
    for i, (f, c, h, kw) in enumerate((("Avatar", "RSQTR_VH_SuperShotgun", 80, {}), ("Avatar", "RSQAV_HandR", 50, {}), ("QuestSaber", "UBQS_WorldSaber", 90, dict(pitch=30)), ("Grenade", "RSQGN_Thrown", 46, {}), ("ShieldSaw", "SSQ_Disc", 70, {}))):
        show(None, f, c, cx + (i - 2) * GSTEP, yn - 60, h, z=70, spin=1.5, bob=4, **kw)
    for a, c, h in ((96, "RSQAS_PropArcade", 78), (264, "RSQAS_PropArcade", 78), (116, "RSQAS_PropCrane", 92), (244, "RSQAS_PropJukebox", 76), (106, "RSQAS_PropMonstera", 60), (254, "RSQAS_PropCactus", 60)):      # (clear of the controls, 127 to 157 and 203 to 233)
        show(None, "ArcadeSystems", c, cx + 530 * math.sin(math.radians(a)), cy + 530 * math.cos(math.radians(a)), h, angle=(180 - a) % 360)   # (these face a quarter turn left of their angle: lounge.zs TURN)

# ---- the signs and the colour textures ---------------------------------------------------------------------------------
def glyph_row(text):
    gl = []
    for ch in text:
        f = os.path.join(HUB, "VisualRewards", "pk3", "graphics", "rsqvrwf", "QWSW%03d.png" % ord(ch))
        gl.append(Image.open(f).convert("RGBA") if ch != " " and os.path.exists(f) else None)
    gh = max(g.size[1] for g in gl if g)
    w = sum((g.size[0] if g else gh // 2) + 1 for g in gl)
    row = Image.new("RGBA", (w, gh), (0, 0, 0, 0))
    x = 0
    for g in gl:
        if g: row.paste(g, (x, gh - g.size[1]))
        x += (g.size[0] if g else gh // 2) + 1
    return row

def tinted(row, rgb):
    px = row.load(); out = Image.new("RGBA", row.size)
    op = out.load()
    for yy in range(row.size[1]):
        for xx in range(row.size[0]):
            r, g, b, a = px[xx, yy]; l = min(1.0, max(r, g, b) / 255.0 * 1.35)
            op[xx, yy] = (int(rgb[0] * l), int(rgb[1] * l), int(rgb[2] * l), a)
    return out

TH_OF = {}
LAST = [0]
def fits(k, name, info, steps):
    """the height board k's text takes at TH_OF[k] (the same wrapping as write_boards draws)"""
    TH = TH_OF[k]
    def rows(text, width):
        n, cur = 1, ""
        for wd in text.split(" "):
            t = (cur + " " + wd).strip(); r = glyph_row(t)
            if cur and r.size[0] * TH / r.size[1] > width: n += 1; cur = wd
            else: cur = t
        return n
    yy = 112 + rows(info, 944) * (TH + 6) + 14
    for ln in steps: yy += rows(ln, 884) * (TH + 6) + 12
    LAST[0] = yy
# THE CONTROLLER CHART (owner 16:35; 16:39 "wait you used my screenshot?"): drawn from the layout itself, as the front page's
# picture is (design/readme_art/make_controls_table.py reads design/controls/rsq_standard_controls.ini), its title cut off
# so the two controllers fill the wall. A layout change shows on the walls the next time this runs.
def chart_image(left=False):
    import subprocess, tempfile
    with tempfile.TemporaryDirectory() as td:
        subprocess.run([sys.executable, os.path.join(HUB, "design", "readme_art", "make_controls_table.py"), HUB, td] + (["left"] if left else []),
                       check=True, capture_output=True)
        im = Image.open(os.path.join(td, "keys_buttons.png")).convert("RGB")
    px = im.load()
    bg = px[2, 2]
    top = next(y for y in range(110, im.size[1]) if any(px[x, y] != bg for x in range(0, im.size[0], 4)))
    return im.crop((0, top - 24, im.size[0], im.size[1]))
CHART = chart_image()
CHART_W, CHART_H = CHART.size
def write_chart():
    d = os.path.join(CTL, "textures", "class"); os.makedirs(d, exist_ok=True)
    CHART.save(os.path.join(d, "RQCTRL01.png"))
    # the chart as a left-handed player holds it (classes.zs HandSkin puts it on the walls); the same size, so the map's
    # lines fit both
    left = chart_image(True)
    assert left.size == CHART.size, "the left-handed chart is another size: %s, %s" % (left.size, CHART.size)
    left.save(os.path.join(d, "RQCTRL02.png"))

def write_end_board():
    """the last board, the way out's (owner 2026-12-16 09:25), drawn as the room boards are: 1024 x 512, Score Small letters"""
    d = os.path.join(CTL, "textures", "class")
    c = (240, 80, 220)                                   # SynthDoom's neon pink
    im = Image.new("RGB", (1024, 512), (10, 10, 12))
    for i in range(10):
        for xx in range(1024): im.putpixel((xx, i), c); im.putpixel((xx, 511 - i), c)
        for yy in range(512): im.putpixel((i, yy), c); im.putpixel((1023 - i, yy), c)
    def put(text, top, height, col):
        row = tinted(glyph_row(text), col)
        sc = min(height / row.size[1], 944 / row.size[0])
        row = row.resize((max(1, int(row.size[0] * sc)), max(1, int(row.size[1] * sc))), Image.NEAREST)
        im.paste(row, ((1024 - row.size[0]) // 2, top + (height - row.size[1]) // 2), row)
    put("THE WAY OUT", 24, 70, c)
    put("USE SYNTHDOOM", 120, 76, (240, 240, 240))
    put("FOR THE BEST EXPERIENCE", 204, 60, (240, 240, 240))
    put("MUSIC: FSCHR, L'EMPEREUR - SPEED AND VIOLENCE", 300, 30, (150, 150, 150))
    put("FROM SYNTHDOOM ENCHANTED MIX ON MODDB", 340, 30, (150, 150, 150))
    put("STEP ON THE TELEPORTER: THE GAME STARTS", 410, 44, (64, 255, 96))
    im.convert("P", palette=Image.ADAPTIVE, colors=16).save(os.path.join(d, "RQKEND.png"))

def write_boards():
    d = os.path.join(CTL, "textures", "class"); os.makedirs(d, exist_ok=True)
    only = [int(a[8:]) for a in sys.argv if a.startswith("--board=")]          # --board=20: that room's board alone is drawn again (all of them take six minutes)
    if not only:
        for f in glob.glob(os.path.join(d, "RQKB*.png")) + glob.glob(os.path.join(d, "RQB*.png")) + glob.glob(os.path.join(d, "RQL*.png")): os.remove(f)
    for name, (n, rgb) in TIER.items():
        Image.new("RGB", (8, 8), ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)).save(os.path.join(d, "RQCL%02d.png" % n))
    room_rip.facts(sys.modules[__name__], d)
    GREEN, WHITE, DIM = (64, 255, 96), (240, 240, 240), (150, 150, 150)
    both = []
    for k, (name, colour, info, steps) in BOARD.items():
        both.append((k, "RQB", name, colour, info, steps))
        li, ls = lefty(info), [lefty(x) for x in steps]
        if li != info or ls != steps: both.append((k, "RQL", name, colour, li, ls))
    for k, pre, name, colour, info, steps in both:
        if only and k not in only: continue
        rgb = TIER[colour][1]; c = ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)
        for th in (32, 28, 24, 20):
            TH_OF[k] = th; fits(k, name, info, steps)
            if LAST[0] <= 508: break
        else:
            if LAST[0] > 516: raise SystemExit("board %d (%s) has more words than it holds: %d high, 516 is all" % (k, name, LAST[0]))      # (18 of it is the gap under the last line)
        for mask in range(1 << len(steps)):
            im = Image.new("RGB", (1024, 512), (10, 10, 12))
            for i in range(10):
                for xx in range(1024): im.putpixel((xx, i), c); im.putpixel((xx, 511 - i), c)
                for yy in range(512): im.putpixel((i, yy), c); im.putpixel((1023 - i, yy), c)
            def put(text, left, top, width, height, col, centre=False):
                row = tinted(glyph_row(text), col)
                sc = min(height / row.size[1], width / row.size[0])
                row = row.resize((max(1, int(row.size[0] * sc)), max(1, int(row.size[1] * sc))), Image.NEAREST)
                im.paste(row, (left + ((width - row.size[0]) // 2 if centre else 0), top + (height - row.size[1]) // 2), row)
            put(name, 30, 22, 964, 78, c, True)
            # every line of text is the same size (TH pixels high), wrapped to the board's width: nothing shrinks to fit
            TH = TH_OF[k]
            def wrap(text, width):
                rows, cur = [], ""
                for wd in text.split(" "):
                    t = (cur + " " + wd).strip()
                    r = glyph_row(t)
                    if cur and r.size[0] * TH / r.size[1] > width: rows.append(cur); cur = wd
                    else: cur = t
                return rows + [cur]
            def lines(text, left, top, width, col, centre=False):
                for i, row in enumerate(wrap(text, width)): put(row, left, top + i * (TH + 6), width, TH, col, centre)
                return top + len(wrap(text, width)) * (TH + 6)
            yy = lines(info, 40, 112, 944, DIM, True) + 14
            for i, ln in enumerate(steps):
                done = bool(mask & (1 << i)); col = GREEN if done else WHITE
                bx, by, sz = 40, yy - 2, TH + 2
                for t in range(5):                         # the box; filled when done
                    for q in range(sz):
                        for (px, py) in ((bx + q, by + t), (bx + q, by + sz - 1 - t), (bx + t, by + q), (bx + sz - 1 - t, by + q)): im.putpixel((px, py), col)
                if done:
                    for px in range(bx + 8, bx + sz - 8):
                        for py in range(by + 8, by + sz - 8): im.putpixel((px, py), col)
                yy = lines(ln, 100, yy, 884, col) + 12
            LAST[0] = yy
            im.convert("P", palette=Image.ADAPTIVE, colors=16).save(os.path.join(d, "%s%02d%02X.png" % (pre, k, mask)))

# ---- rectangles to lines ---------------------------------------------------------------------------------------------------
GLASSY = [None]
def glass(x0, x1, y, zb, n, tag, h=112):
    """a pane across part of a room, from x0 to x1, to be broken (classes.zs GlassTick, after Jekyll Grim's ZSGlassBreak): line id 3000 + n"""
    R(x0, y, x1, y + 4, floor=zb, ceil=zb + CEIL, ftex=neo("F"), tag=tag, wall=WALL, side=WALL, glass=3000 + n, pane="RQYGLS", post=True)
    used.add("RQYGLS")
def udmf():
    xs = sorted({r[k] for r in rects for k in ("x0", "x1")}); ys = sorted({r[k] for r in rects for k in ("y0", "y1")})
    xi = {x: i for i, x in enumerate(xs)}; yi = {y: i for i, y in enumerate(ys)}
    cell = [[-1] * (len(ys) - 1) for _ in range(len(xs) - 1)]
    for n, r in enumerate(rects):
        for i in range(xi[r["x0"]], xi[r["x1"]]):
            for j in range(yi[r["y0"]], yi[r["y1"]]): cell[i][j] = n
    live = sorted({c for col in cell for c in col if c >= 0}); sec = {n: i for i, n in enumerate(live)}
    def at(i, j): return cell[i][j] if 0 <= i < len(xs) - 1 and 0 <= j < len(ys) - 1 else -1
    segs = {}   # (front, back, axis, fixed, dir) -> [(a, b)]
    def front_of(a, b):
        if b < 0: return a
        if rects[a].get("use") and not rects[b].get("use"): return b
        if rects[b].get("use") and not rects[a].get("use"): return a
        return max(a, b)
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            a = cell[i][j]
            if a < 0: continue
            for (b, axis, fixed, lo, hi, d) in ((at(i - 1, j), "x", xs[i], ys[j], ys[j + 1], 1), (at(i + 1, j), "x", xs[i + 1], ys[j], ys[j + 1], -1),
                                                (at(i, j - 1), "y", ys[j], xs[i], xs[i + 1], -1), (at(i, j + 1), "y", ys[j + 1], xs[i], xs[i + 1], 1)):
                if b == a or front_of(a, b) != a: continue     # the pair's line is written once, by its front
                segs.setdefault((a, b, axis, fixed, d), []).append((lo, hi))
    V, L, S = [], [], []
    vi = {}
    def v(x, y):
        if (x, y) not in vi: vi[(x, y)] = len(V); V.append((x, y))
        return vi[(x, y)]
    def sidedef(n, other):
        r = rects[n]; t = '"-"'
        o = rects[other] if other >= 0 else None
        extra = ""
        if o is None:
            mid = r["wall"]
            if r.get("wscale"): extra = " scalex_mid = %.3f; scaley_mid = %.3f;" % (r["wscale"], r["wscale"])
            return 'sidedef { sector = %d; texturemiddle = "%s";%s }' % (sec[n], mid, extra)
        mid = None if (r.get("nobars") or o.get("nobars")) else (r.get("mid") or o.get("mid"))
        gl = r if r.get("glass") else o if o.get("glass") else None
        if gl: mid = gl["pane"] if GLASSY[0] == gl["y0"] else None; extra = " alpha = 0.5;"
        if o.get("sscale"): extra = " scalex_bottom = %.3f; scaley_bottom = %.3f; scalex_top = %.3f; scaley_top = %.3f;" % ((o["sscale"],) * 4)
        return 'sidedef { sector = %d; texturetop = "%s"; texturebottom = "%s";%s%s }' % (
            sec[n], o["side"], o["side"], (' texturemiddle = "%s";' % mid) if mid else "", extra)
    for (a, b, axis, fixed, d), runs in sorted(segs.items()):
        runs.sort(); merged = [list(runs[0])]
        for lo, hi in runs[1:]:
            if lo == merged[-1][1]: merged[-1][1] = hi
            else: merged.append([lo, hi])
        for lo, hi in merged:
            # the front (a) is on the line's right. a west edge (axis x, d 1) runs north; an east edge south;
            # a south edge (axis y, d -1) runs west; a north edge east
            if axis == "x": p, q = ((fixed, lo), (fixed, hi)) if d == 1 else ((fixed, hi), (fixed, lo))
            else: p, q = ((hi, fixed), (lo, fixed)) if d == -1 else ((lo, fixed), (hi, fixed))
            link = next((g[3] for g in LINK if b < 0 and axis == "y" and g[0] == fixed and g[1] <= lo and hi <= g[2]), None)
            if link is not None:
                S.append('sidedef { sector = %d; }' % sec[a]); S.append('sidedef { sector = %d; }' % (len(live) + link))
                L.append("linedef { v1 = %d; v2 = %d; sidefront = %d; sideback = %d; twosided = true; }" % (v(*p), v(*q), len(S) - 2, len(S) - 1)); continue
            GLASSY[0] = fixed if axis == "y" else None
            S.append(sidedef(a, b)); sf = len(S) - 1
            props = "v1 = %d; v2 = %d; sidefront = %d;" % (v(*p), v(*q), sf)
            if b < 0 and rects[a].get("mirror"): props += " special = 182; id = %d; blocking = true;" % rects[a]["lid"]
            elif b < 0: props += " blocking = true;" + ((" id = %d;" % rects[a]["lid"]) if rects[a].get("lid") else "")
            else:
                S.append(sidedef(b, a)); props += " sideback = %d; twosided = true;" % (len(S) - 1)
                ra, rb = rects[a], rects[b]
                use = ra.get("use") or rb.get("use")
                if use and use.get("portal") and not (axis == "y" and fixed == use["portal"]["y"]): pass
                elif use and use.get("portal"):
                    pt = use["portal"]; props += " id = %d;" % pt["id"]
                    if pt.get("to"): props += " special = 156; arg0 = %d; arg1 = 0; arg2 = %d; arg3 = %d;" % (pt["to"], pt["type"], pt.get("align", 0))
                elif use and use["special"]:
                    props += " special = %d; arg0 = %d; arg1 = %d; arg2 = %d; playeruse = true; repeatspecial = true;" % (
                        use["special"], use["args"][0], use["args"][1], use["args"][2])
                    if len(use["args"]) > 3: props += " arg3 = %d;" % use["args"][3]
                # BARS STOP THE PLAYER ONLY (owner 2026-12-15 06:59: "fix why we can't grab past the beams"): they were
                # blockmonsters too, and the engine stops EVERY thing that is not a player or a missile at such a line,
                # the key Distance Grab was pulling included (rig: "lost YellowCard -- blocked on tic 2/21").
                gl = ra.get("glass") or rb.get("glass")
                if gl and axis == "y" and (rb if rb.get("glass") else ra)["y0"] == fixed: props += " id = %d; blocking = true; blockeverything = true; dontpegbottom = true;" % gl
                elif (ra.get("mid") or rb.get("mid")) and not (ra.get("nobars") or rb.get("nobars")):
                    props += " blockplayers = true; wrapmidtex = true;"
                # a neon wall is one picture from the dark down to the floor: a hole in it does not move the rest of it
                if not (ra.get("door") or rb.get("door") or ra.get("post") or rb.get("post")) and any(re.match(r"RQY..A$", q["side"]) for q in (ra, rb)): props += " dontpegtop = true; dontpegbottom = true;"
            L.append("linedef { %s }" % props)
    for p, q, f, b, fx, bx, lx in PLINE:
        S.append('sidedef { sector = %d; %s }' % (len(live) + f, fx)); n = len(S) - 1
        if b is not None: S.append('sidedef { sector = %d; %s }' % (len(live) + b, bx))
        L.append("linedef { v1 = %d; v2 = %d; sidefront = %d;%s%s }" % (v(*p), v(*q), n, (" sideback = %d; twosided = true;" % (n + 1)) if b is not None else " blocking = true;", lx))
    out = ['namespace = "zdoom";']
    out += ["vertex { x = %.2f; y = %.2f; }" % p for p in V]
    out += L + S
    for n in live:
        r = rects[n]
        out.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d;%s }' % (
            r["floor"], r["ceil"], r["ftex"], r["ctex"], r["light"], ((" id = %d;" % r["tag"]) if r["tag"] else "") + ("") + ((" xscalefloor = %.4f; yscalefloor = %.4f;" % (128. / r["size"], 128. / r["size"])) if r.get("size") else "") + ((" xpanningfloor = %.1f; ypanningfloor = %.1f;" % (-r["pan"][0] % r["pan"][2], r["pan"][1] % r["pan"][3])) if r.get("pan") else "") + ((" xscalefloor = %.2f; yscalefloor = %.2f;" % (r["fscale"], r["fscale"])) if r.get("fscale") else "")))
    for r in POLY:
        x0, y1, w, h = r["pan"] or (0, 0, 0, 0)
        out.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "RQYBLK"; lightlevel = 255;%s%s }' % (r["floor"], r["ceil"], r["ftex"], (" id = %d;" % r["tag"]) if r["tag"] else "", ((" xscalefloor = %.4f; yscalefloor = %.4f;" % (128. / r["size"], 128. / r["size"])) if r["size"] else "") + " xpanningfloor = %.1f; ypanningfloor = %.1f;" % (-x0 % w, y1 % h) if r["pan"] else ""))
    for t in things:
        out.append("thing { x = %d.0; y = %d.0; height = %d.0; angle = %d; type = %d;%s skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }" % (
            t["x"], t["y"], t["z"], t["angle"], t["type"], ((" id = %d;" % t["tid"]) if t["tid"] else "") + ((" arg0 = %d; arg1 = %d; arg2 = %d; arg3 = %d;" % t["args"]) if t.get("args") else "")))
    return "\n".join(out) + "\n", len(V), len(L), len(live)

def wad(textmap):
    lumps = [("RSQCLASS", b""), ("TEXTMAP", textmap.encode()), ("ENDMAP", b"")]
    data = b"".join(l[1] for l in lumps); pos = 12; d = b""
    for name, body in lumps:
        d += struct.pack("<ii8s", pos, len(body), name.encode()); pos += len(body)
    return b"PWAD" + struct.pack("<ii", len(lumps), 12 + len(data)) + data + d

def copy_textures():
    missing = []
    for name in sorted(used):
        if name.startswith("RQ") or name == "-": continue
        kind = "flats" if name[0] == "0" else "textures"
        dst = os.path.join(CTL, kind, "otex", name + ".png")
        if os.path.exists(dst): continue
        src = glob.glob(os.path.join(PACK, "*", name + ".png")) if PACK else []
        if src: shutil.copyfile(src[0], dst)
        else: missing.append(name)
    return missing

def write_signs():
    """where the signs hang, for show.zs"""
    f = os.path.join(CTL, "zscript", "rsqct", "show_data.zs"); z = open(f).read()
    z += "class RSQCT_SignData play\n{\n\tconst N = %d;\n" % len(SIGNAT)
    for ty, nm, fn in (("String", "SPR", lambda t: '"%s"' % signame(t[0])[:4]), ("int", "FR", lambda t: "%d" % (t[0] % 26)), ("double", "X", lambda t: "%.1f" % t[1]), ("double", "Y", lambda t: "%.1f" % t[2]), ("double", "Z", lambda t: "%.1f" % t[3]), ("double", "A", lambda t: "%.0f" % t[4])):
        z += "\tstatic const %s %s[] = { %s };\n" % (ty, nm, ", ".join(fn(t) for t in SIGNAT))
    z += "}\nclass RSQCT_LetterData play\n{\n\tconst N = %d;\n" % len(BLOCKS)
    for ty, nm, fn in (("String", "CLS", lambda t: '"RSQCT_L%03d%s"' % (ord(t[0]), t[1])), ("double", "X", lambda t: "%.2f" % t[2]), ("double", "Y", lambda t: "%.2f" % t[3]), ("double", "Z", lambda t: "%.1f" % t[4]), ("int", "A", lambda t: "%d" % t[5]), ("double", "S", lambda t: "%.3f" % t[6]), ("int", "I", lambda t: "%d" % t[7])):
        z += "\tstatic const %s %s[] = { %s };\n" % (ty, nm, ", ".join(fn(t) for t in BLOCKS))
    open(f, "w").write(z + "}\n")
    import letters
    letters.write({t[:2] for t in BLOCKS}, neon.INK)
def main():
    showroom.clear()
    build()
    neon.main([(signame(i),) + t for i, t in enumerate(SIGN)], PICS)
    showroom.write()
    write_signs()
    write_boards()
    write_end_board()
    write_chart()
    import json
    json.dump({str(k): v for k, v in ROOMY.items()}, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "rooms.json"), "w"))
    missing = copy_textures()
    text, nv, nl, ns = udmf()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "wb").write(wad(text))
    print("RSQCLASS: %d vertices, %d lines, %d sectors, %d things; %d OTEX textures named%s" % (
        nv, nl, ns, len(things), len([u for u in used if not u.startswith("RQ")]), ("; MISSING: " + " ".join(missing)) if missing else ""))
    if "--report" in sys.argv:
        for t in things: print("thing", t)
        print("tags", sorted({r["tag"] for r in rects if r["tag"]}))

if __name__ == "__main__":
    main()
