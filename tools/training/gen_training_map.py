#!/usr/bin/env python3
"""gen_training_map.py -- RSQ Controls' Tutorial (the Training Room until 2026-12-14), the map RSQTRAIN (design/TRAINING_CONCEPT.md, phases 1 and 2, 2026-12-12).

    python3 tools/training/gen_training_map.py              write Controls/maps/RSQTRAIN.wad
    python3 tools/training/gen_training_map.py --check      write nothing; exit 1 if the wad on disk is not what this writes
    python3 tools/training/gen_training_map.py --report     also print every sector tag and thing TID

WHY A GENERATOR (2026-12-12): the room's script (Controls/zscript/rsqct/training.zs) finds everything in the map by number:
booth floors by sector tag (Glow In The Dark's amber flare and green wave go on them), doors by tag (only the script opens
them: no door line has a special, so Use never opens one), SKIP plates by tag, and every sign, coach podium, target and gun
by the TID of a MapSpot (Doom's own invisible thing 9001: no new editor number, so nothing in another mod's DoomEdNums can
clash). A map drawn in an editor would carry those numbers by hand; here they come from the same table the script reads
(the constants below and the TAG_* / TID_* constants in training.zs say the same thing: change one, change the other). UDMF, Doom 2 textures and a few of OTEX 1.1's (Controls/textures/otex, flats/otex; by Ola Bjorling (ukiro), names kept),
no nodes (the engine builds its own, as for the rig's test maps: tools/throwrig/mkarena.py, proof/stairs_kit/mkstairs.py).

THE MAP IS A WAD IN THE PK3: maps/RSQTRAIN.wad. GZDoom takes a wad under maps/ as the map named by its file name, whatever
its own marker lump says, so the marker below is RSQTRAIN too only for clarity. MAPINFO's map block (Controls/MAPINFO.txt)
names it, without an episode, so no episode list changes.

THE LAYOUT, south to north (+y), every room 512 wide (x -256..256), ceilings 192, doors 128 wide and 16 deep:
  ENTRANCE (0..512)       player start, the hall's scoreboard (TID 501) over door 300
  BOOTH 1 THE TACTICAL RIG  a circle in the middle (its own floor, same tag)
  BOOTH 2 SHOOTING GALLERY  the shooter's floor, then two raised stages (32 up, monsters kept on them by blockmonsters
                          lines) either side of a centre aisle to the next door; six target spots on the stages
  BOOTH 3 HOLSTERS        a rack (16 up) on the east wall, two gun spots on it
  BOOTH 4 THE WHEEL       four gun spots high on the north wall, two each side of the door
  THE HALL'S MIDDLE (tag 150)  the arcade wall's six screens (TIDs 621..626), door 350 on north (open from the start), and
                          the side doors: east 401 to THE SPECIALS WING (seven cabinets in a row going east, tags 131..137,
                          each a sign 700+10i+1, a dummy spot +2, a turret spot +3), west 402 to THE COLOUR GALLERY (a walk,
                          tag 160, and thirteen cells north of it behind glass, tags 161..173, blocking lines, a statue spot
                          each, TIDs 820..832)
  BOOTH 5 THE HEAVY BAG   three bag spots (+10..+12), the turret (+30) high on the north wall
  BOOTH 6 BARREL ALLEY    a shelf (16 up) on the east wall with two barrel spots (+20, +21), the far barrel (+23) and the
                          target dummy (+10) by the north wall
  BOOTH 7 THE TRENCH      a wall 40 up across the middle (no step climbs it), the pen behind it (blockmonsters all round,
                          three spots +10..+12), the way on round its ends; the grenade crate's spot (+20)
  BOOTH 8 CHECK YOUR WATCH  plain (the script dims it)
  BOOTH 9 MONSTER TIERS   six spawn spots (+10..+15) in the north half
  BOOTH 10 THE BOSS       the coin plate (tag 140, 64 x 64, GATE3) with the coin's spot (+20) over it, the Boss's spot
                          (+10), the Boss meter (+5) on the north wall
  THE EXIT (tag 151)      past door 310: its floor takes you to the game (the script)
Each booth: floor tag 100+k (every sector of the room, the circle / stages / rack included), SKIP plate tag 200+k (64 x 64
in the south-east corner, GATE4), the door after it tag 300+k (door 300 is the entrance's). Coach podium (24 up, 64 x 64,
west side) in every booth. TIDs: 1000k+1 the booth's sign (over its north door, z 100), +2 the coach (on the podium),
+3 where you stand for the drill, +4 the SKIP plate's sign, +10.. targets, +20.. guns / props, +40..+42 the question's
YES / NO / REPEAT buttons and +45 the words over them, +43 / +44 the drill's REPEAT / SKIP on the east wall (2026-12-14;
the entrance's row is TIDs 40..45)."""
import os
import struct
import sys

HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(HUB, "Controls", "maps", "RSQTRAIN.wad")

W = 256            # half a room's width
ROOM = 512         # a room's length
DOOR = 16          # a door's depth
DOOR_W = 64        # half a door's width
CEIL = 192
DOOR_CEIL = 128
LIGHT = 176
NBOOTH = 10
NAMES = ["THE TACTICAL RIG", "SHOOTING GALLERY", "HOLSTERS", "THE WHEEL", "THE HEAVY BAG", "BARREL ALLEY", "THE TRENCH",
         "CHECK YOUR WATCH", "MONSTER TIERS", "THE BOSS"]     # (the signs' names, training.zs NAMES; 2026-12-14 renames)

TAG_FLOOR, TAG_SKIP, TAG_DOOR = 100, 200, 300
TAG_HALLEND, TAG_EXIT = 150, 151      # the hall's middle (between booths 4 and 5), the exit room after booth 10
TAG_WING, TAG_GALLERY = 130, 160      # the specials wing's cabinets 131.., the colour gallery's walk 160 and cells 161..
TAG_COIN = 140                        # booth 10's coin plate
TAG_SIDE = 400                        # the side doors: 401 the specials wing, 402 the colour gallery
DOOR_HALL = 350                       # the door from the hall's middle on to booth 5 (open from the start)
TID_BOARD = 501                       # the hall's scoreboard (was 9001 until phase 2: booth 9's own TIDs are 9001..)
TID_HALL = 601                        # the hall's middle: the sign over door 350; 611 / 612 the side rooms' signs
TID_ARCADE = 621                      # .. 626 the arcade wall's screens (the hall's middle's walls)
TID_EXIT = 650                        # the exit room's sign
TID_WING = 700                        # + 10 i + 1 cabinet i's sign, + 2 its dummy, + 3 its turret
TID_CELL = 820                        # + i the colour gallery's cell i (its statue)
NWING, NCELL = 7, 13
WING_W, CELL_W = 192, 96
MAPSPOT = 9001     # Doom's MapSpot
# THE ANSWER BUTTONS (2026-12-14, owner's notes 3, 6, 11): in every booth (k 0 the entrance) a row of three across the
# room, where the question is asked: 1000k + 40 YES (middle), + 41 NO (left), + 42 REPEAT (right), and + 45 the booth's
# words (its name and what to do) over the row; on the east wall by the SKIP plate the drill's own pair: + 43 REPEAT, + 44 SKIP
TID_YES, TID_NO, TID_REP, TID_SREP, TID_SSKIP, TID_TALK = 40, 41, 42, 43, 44, 45
ROW_Y = {1: 400, 2: 200, 7: 224}      # the row's distance from the booth's south wall (others ROW_DEFAULT)
ROW_DEFAULT = 352
# FLATS AND WALLS LINE UP (2026-12-14, owner's note 7: "a texture cuts off mid-pattern; align flats and patterns"): every
# room is 512 long but a door is 16 deep, so the booths' south walls fall 16, 32, 48 units off the engine's 64 grid and
# a flat's pattern was cut there. Each sector's flats are now panned so their tiles start at its room's south-west
# corner (ORIGIN: the room for its plain floor, the sector's own corner for a plate, a circle, a stage, a door, a cell),
# and every wall's texture runs on along a straight wall across the lines a corner splits it into (offsetx: the line's
# own x or y along it), so no pattern restarts mid-wall.
OWN_ORIGIN = {"circle", "coin", "skip", "skip_overlay", "podium", "rack", "stage", "wall", "cell", "door"}
ORIGIN = [None]    # the room being built: (x, y) of its south-west corner
rects = []         # dicts: x0 y0 x1 y1 floor ceil ftex ctex light tag wall kind
things = []


def rect(x0, y0, x1, y1, floor=0, ceil=CEIL, ftex="0HEXAA01", ctex="CEIL3_5", light=LIGHT, tag=0, wall="OMETLC33",
         kind="room"):
    org = (x0, y0) if (kind in OWN_ORIGIN or ORIGIN[0] is None) else ORIGIN[0]
    rects.append(dict(x0=x0, y0=y0, x1=x1, y1=y1, floor=floor, ceil=ceil, ftex=ftex, ctex=ctex, light=light, tag=tag,
                      wall=wall, kind=kind, org=org))


def thing(x, y, ttype=MAPSPOT, tid=0, angle=90, z=0):
    things.append(dict(x=x, y=y, type=ttype, tid=tid, angle=angle, z=z))


def door(y, tag, x0=-DOOR_W, x1=DOOR_W, along_y=True):
    """a closed door sector (ceiling on its floor) of DOOR depth at y (across the hall), or on a side wall"""
    if along_y:
        rect(x0, y, x1, y + DOOR, ceil=0, ftex="FLAT20", ctex="FLAT20", tag=tag, wall="DOORTRAK", kind="door")
    else:
        rect(x0, y, x1, y + 2 * DOOR_W, ceil=0, ftex="FLAT20", ctex="FLAT20", tag=tag, wall="DOORTRAK", kind="door")


def holed(x0, y0, x1, y1, hx0, hy0, hx1, hy1, tag, hole):
    """the floor x0..x1 / y0..y1 cut round a hole (hx0..hx1 / hy0..hy1, inside it): four rects round it, then the hole's
    own (hole: a dict of rect() keywords)"""
    rect(x0, y0, x1, hy0, tag=tag)
    rect(x0, hy1, x1, y1, tag=tag)
    rect(x0, hy0, hx0, hy1, tag=tag)
    rect(hx1, hy0, x1, hy1, tag=tag)
    rect(hx0, hy0, hx1, hy1, **hole)


def booth(k, y0):
    """booth k (1-based), its floor from y0 to y0 + ROOM; returns the y its north door starts at"""
    ft = TAG_FLOOR + k
    y1 = y0 + ROOM
    base = 1000 * k
    ORIGIN[0] = (-W, y0)
    if k == 2:
        # SHOOTING GALLERY: the shooter's floor, the two stages, the aisle between them
        rect(-W, y0, W, y0 + 256, tag=ft)
        rect(-W, y0 + 256, -DOOR_W, y1, floor=32, ftex="FLAT1_1", tag=ft, kind="stage")
        rect(DOOR_W, y0 + 256, W, y1, floor=32, ftex="FLAT1_1", tag=ft, kind="stage")
        rect(-DOOR_W, y0 + 256, DOOR_W, y1, tag=ft)
        for i, (x, dy) in enumerate([(-200, 352), (-120, 432), (-176, 464), (120, 432), (200, 352), (176, 464)]):
            thing(x, y0 + dy, tid=base + 10 + i, angle=270, z=0)
        thing(0, y0 + 112, tid=base + 3, angle=90)
    else:
        # the room's floor, cut round what stands in it: west strip (with the podium), the middle, east strip
        # (the SKIP plate, and the gun rack in booth 3, the barrel shelf in booth 6)
        rect(-W, y0, -192, y0 + 224, tag=ft)
        rect(-W, y0 + 224, -192, y0 + 288, floor=24, ftex="CEIL1_2", tag=ft, kind="podium")
        rect(-W, y0 + 288, -192, y1, tag=ft)
        if k == 1:
            rect(-192, y0, -64, y1, tag=ft)
            rect(-64, y0, 64, y0 + 192, tag=ft)
            rect(-64, y0 + 192, 64, y0 + 320, ftex="0TLPTA01", tag=ft, kind="circle")
            rect(-64, y0 + 320, 64, y1, tag=ft)
            rect(64, y0, 192, y1, tag=ft)
            thing(0, y0 + 256, tid=base + 3, angle=90)
        elif k == 7:
            # THE TRENCH: a chest-high wall (40 up: no step climbs it) across the middle, the monsters' pen behind it
            # (blockmonsters all round: they stay in it), a strip north of the pen to the next door (round by the sides)
            rect(-192, y0, 192, y0 + 288, tag=ft)
            rect(-192, y0 + 288, 192, y0 + 320, floor=40, ftex="FLAT19", tag=ft, wall="BRICK7", kind="wall")
            rect(-192, y0 + 320, 192, y1 - 64, ftex="FLAT10", tag=ft, kind="stage")
            rect(-192, y1 - 64, 192, y1, tag=ft)
            for i, x in enumerate([-112, 0, 112]):
                thing(x, y0 + 400 + (32 if i == 1 else 0), tid=base + 10 + i, angle=270)
            thing(64, y0 + 160, tid=base + 20, angle=90, z=0)      # the grenade crate's pack
            thing(0, y0 + 192, tid=base + 3, angle=90)
        elif k == 10:
            # INSERT COIN: the coin plate in the middle's east half
            holed(-192, y0, 192, y1, 96, y0 + 224, 160, y0 + 288, ft,
                  dict(ftex="0TLPTA01", tag=TAG_COIN, kind="coin"))
            thing(128, y0 + 256, tid=base + 20, angle=180, z=24)  # the coin, over its plate
            thing(0, y0 + 400, tid=base + 10, angle=270)          # where the Boss lands
            thing(-180, y1 - 8, tid=base + 5, angle=270, z=72)    # the Boss meter, on the north wall
            thing(0, y0 + 160, tid=base + 3, angle=90)
        else:
            rect(-192, y0, 192, y1, tag=ft)
            thing(0, y0 + 192, tid=base + 3, angle=90)
            if k == 5:
                # THE HEAVY BAG: three bags (held monsters) and the fireball turret, off the bags' line to you
                for i, (x, dy) in enumerate([(-112, 300), (-40, 340), (-176, 360)]):
                    thing(x, y0 + dy, tid=base + 10 + i, angle=270)
                thing(96, y1 - 40, tid=base + 30, angle=270, z=40)
            if k == 6:
                thing(96, y1 - 64, tid=base + 10, angle=270)           # the target dummy, down the alley
                thing(-128, y1 - 48, tid=base + 23, angle=270)         # the far barrel (pull it)
            if k == 9:
                for i, (x, dy) in enumerate([(-160, 400), (0, 440), (160, 400), (-96, 330), (96, 330), (0, 360)]):
                    thing(x, y0 + dy, tid=base + 10 + i, angle=270)
        # east strip: SKIP plate (south), then the rack (booth 3), the barrel shelf (booth 6), or floor
        rect(192, y0, W, y0 + 64, ftex="0WRNGA01", tag=TAG_SKIP + k, kind="skip")
        if k in (3, 6):
            rect(192, y0 + 64, W, y0 + 192, tag=ft)
            rect(192, y0 + 192, W, y0 + 320, floor=16, ftex="CEIL1_3", tag=ft, kind="rack")
            rect(192, y0 + 320, W, y1, tag=ft)
            thing(224, y0 + 224, tid=base + 20, angle=180, z=0)
            thing(224, y0 + 288, tid=base + 21, angle=180, z=0)
        else:
            rect(192, y0 + 64, W, y1, tag=ft)
        if k == 4:
            for i, x in enumerate([-208, -128, 128, 208]):
                thing(x, y1 - 24, tid=base + 20 + i, angle=270, z=64)
    if k == 2:
        rect(192, y0, W, y0 + 64, ftex="0WRNGA01", tag=TAG_SKIP + k, kind="skip_overlay")   # replaced below
    thing(-224, y0 + (304 if k == 2 else 256), tid=base + 2, angle=0, z=0)   # the host, on the podium (gallery: on the west stage)
    thing(0, y1 - 8, tid=base + 1, angle=270, z=100)          # the sign, over the north door
    thing(224, y0 + 32, tid=base + 4, angle=180, z=56)        # the SKIP plate's sign
    answer_row(base, y0 + ROW_Y.get(k, ROW_DEFAULT))
    thing(222, y0 + 112, tid=base + TID_SREP, angle=180, z=16)   # the drill's REPEAT and SKIP, on the east wall
    thing(222, y0 + 176, tid=base + TID_SSKIP, angle=180, z=16)
    ORIGIN[0] = None
    return y1


def answer_row(base, y):
    """the question's row: YES in the middle (straight ahead as you walk in north: the shot you fire without aiming says
    yes), NO on its left, REPEAT on its right; the booth's words over YES"""
    for i, x in enumerate((0, -96, 96)):
        thing(x, y, tid=base + TID_YES + i, angle=270, z=16)
    thing(0, y, tid=base + TID_TALK, angle=270, z=60)


def side_rooms(y):
    """the hall's middle (y .. y + ROOM) and the two side rooms off it: the specials wing east, the colour gallery west"""
    door(y + 192, TAG_SIDE + 1, x0=W, x1=W + DOOR, along_y=False)
    door(y + 192, TAG_SIDE + 2, x0=-W - DOOR, x1=-W, along_y=False)
    thing(W - 8, y + 256, tid=TID_HALL + 10, angle=180, z=100)       # SPECIALS WING
    thing(-W + 8, y + 256, tid=TID_HALL + 11, angle=0, z=100)        # COLOUR GALLERY
    thing(0, y + ROOM - 8, tid=TID_HALL, angle=270, z=150)           # over door 350
    # THE ARCADE WALL: six screens on the hall's middle's walls (two each side, one each side of the north door)
    for i, (x, dy, a) in enumerate([(W - 8, 80, 180), (W - 8, 432, 180), (-W + 8, 80, 0), (-W + 8, 432, 0),
                                    (-160, ROOM - 8, 270), (160, ROOM - 8, 270)]):
        thing(x, y + dy, tid=TID_ARCADE + i, angle=a, z=88)
    # THE SPECIALS WING: seven cabinets in a row going east, each its own sector (its own light: the dark room)
    x = W + DOOR
    for i in range(NWING):
        rect(x, y, x + WING_W, y + ROOM, ftex="0GRATA01", ctex="CEIL3_5", tag=TAG_WING + 1 + i, wall="OSPRTD14")
        cx = x + WING_W // 2
        thing(cx, y + ROOM - 8, tid=TID_WING + 10 * i + 1, angle=270, z=100)
        thing(cx, y + 360, tid=TID_WING + 10 * i + 2, angle=270)
        thing(cx, y + ROOM - 24, tid=TID_WING + 10 * i + 3, angle=270, z=40)
        x += WING_W
    # THE COLOUR GALLERY: a walk going west, thirteen cells north of it behind glass (blocking lines, nothing drawn)
    x1 = -W - DOOR
    x0 = x1 - NCELL * CELL_W
    rect(x0, y, x1, y + 320, ftex="0CRPTA01", ctex="CEIL3_5", tag=TAG_GALLERY, wall="OBKMTD01")
    for i in range(NCELL):
        cx0 = x1 - (i + 1) * CELL_W
        rect(cx0, y + 320, cx0 + CELL_W, y + ROOM, floor=32, ftex="0STARA01", tag=TAG_GALLERY + 1 + i, wall="OBKMTD01",
             kind="cell")
        thing(cx0 + CELL_W // 2, y + 420, tid=TID_CELL + i, angle=270)
    thing(x1 - 64, y + 160, tid=TID_HALL + 19, angle=180, z=110)      # the gallery's own title, inside its door


def build():
    rects.clear()
    things.clear()
    # ENTRANCE (its row asks PLAY THE TUTORIAL? before door 300 opens)
    rect(-W, 0, W, ROOM, ftex="0CRPTA01", tag=TAG_FLOOR + 0, wall="OCOMPA00")
    thing(0, 64, ttype=1, angle=90)
    thing(0, ROOM - 8, tid=TID_BOARD, angle=270, z=110)
    answer_row(0, 320)
    y = ROOM
    door(y, TAG_DOOR + 0)
    y += DOOR
    for k in range(1, NBOOTH + 1):
        if k == 5:
            # THE HALL'S MIDDLE between booths 4 and 5: the side rooms and the arcade wall
            rect(-W, y, W, y + ROOM, ftex="0CRPTA01", tag=TAG_HALLEND, wall="OCOMPA00")
            side_rooms(y)
            door(y + ROOM, DOOR_HALL)
            y += ROOM + DOOR
        y1 = booth(k, y)
        door(y1, TAG_DOOR + k)
        y = y1 + DOOR
    # the gallery's SKIP plate: its shooter's floor spans the room, so the plate is cut out of it here
    fix_gallery_skip()
    # THE EXIT: past booth 10's door, a room that takes you to the first map
    rect(-W, y, W, y + 256, ftex="0LGHTD05", tag=TAG_EXIT, light=208, wall="OLGHTC01")
    thing(0, y + 256 - 8, tid=TID_EXIT, angle=270, z=100)
    return y


def fix_gallery_skip():
    # booth 2's shooter floor is one rect from -W to W; cut the SKIP plate's 64 x 64 out of its south-east corner
    for i, r in enumerate(rects):
        if r["kind"] == "skip_overlay":
            ov = rects.pop(i)
            break
    else:
        return
    for i, r in enumerate(rects):
        if r["tag"] == TAG_FLOOR + 2 and r["x0"] == -W and r["x1"] == W and r["y0"] == ov["y0"]:
            sh = rects.pop(i)
            y0, y1 = sh["y0"], sh["y1"]
            a = dict(sh); a.update(x1=192)
            b = dict(sh); b.update(x0=192, y0=y0 + 64)
            ov.update(kind="skip")
            rects.extend([a, b, ov])
            return


# ---------------------------------------------------------------------------------------------------- UDMF
def udmf():
    V, vidx = [], {}

    def vid(p):
        if p not in vidx:
            vidx[p] = len(V)
            V.append(p)
        return vidx[p]

    def inside(px, py, r):
        return r["x0"] < px < r["x1"] and r["y0"] < py < r["y1"]

    def owner(px, py):
        for j, r in enumerate(rects):
            if inside(px, py, r):
                return j
        return -1

    corners = set()
    for r in rects:
        corners.update([(r["x0"], r["y0"]), (r["x0"], r["y1"]), (r["x1"], r["y0"]), (r["x1"], r["y1"])])

    S, L = [], []
    done = set()

    def side(sec, other, a, b):
        """a side of sector sec running from a to b; its texture's x offset is the line's place along its wall (x or y,
        signed by the way it runs), so a wall split by a corner runs on without a restart"""
        r = rects[sec]
        o = rects[other] if other >= 0 else None
        top = "ODOORE01" if (o and o["kind"] == "door") else r["wall"]
        bot = "STEP1" if o else r["wall"]
        if a[1] == b[1]:
            off = a[0] if b[0] > a[0] else -a[0]
        else:
            off = a[1] if b[1] > a[1] else -a[1]
        S.append('sidedef { sector = %d; texturemiddle = "%s"; texturetop = "%s"; texturebottom = "%s"; offsetx = %d; }'
                 % (sec, "-" if o else r["wall"], top, bot, off % 1024))
        return len(S) - 1

    for i, r in enumerate(rects):
        # clockwise: up the west edge, along the north, down the east, back along the south (front side inside)
        edges = [((r["x0"], r["y0"]), (r["x0"], r["y1"])), ((r["x0"], r["y1"]), (r["x1"], r["y1"])),
                 ((r["x1"], r["y1"]), (r["x1"], r["y0"])), ((r["x1"], r["y0"]), (r["x0"], r["y0"]))]
        for a, b in edges:
            vert = a[0] == b[0]
            if vert:
                cuts = sorted({a[1], b[1]} | {c[1] for c in corners if c[0] == a[0] and min(a[1], b[1]) < c[1] < max(a[1], b[1])},
                              reverse=a[1] > b[1])
                pts = [(a[0], c) for c in cuts]
            else:
                cuts = sorted({a[0], b[0]} | {c[0] for c in corners if c[1] == a[1] and min(a[0], b[0]) < c[0] < max(a[0], b[0])},
                              reverse=a[0] > b[0])
                pts = [(c, a[1]) for c in cuts]
            for p, q in zip(pts, pts[1:]):
                mx, my = (p[0] + q[0]) / 2.0, (p[1] + q[1]) / 2.0
                # the outside: left of p -> q (the front side is the right)
                dx, dy = q[0] - p[0], q[1] - p[1]
                ln = (dx * dx + dy * dy) ** 0.5
                ox, oy = mx - dy / ln * 0.5, my + dx / ln * 0.5
                o = owner(ox, oy)
                key = (min(p, q), max(p, q))
                if key in done:
                    continue
                done.add(key)
                flags = ""
                if o < 0:
                    L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (vid(p), vid(q), side(i, -1, p, q)))
                    continue
                kinds = {r["kind"], rects[o]["kind"]}
                if "stage" in kinds:
                    flags = " blockmonsters = true;"
                if "cell" in kinds:
                    flags += " blocking = true;"   # the gallery's glass (and the walls between cells)
                if "door" in kinds:
                    flags += " dontpegtop = false;"
                L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; sideback = %d; twosided = true;%s }'
                         % (vid(p), vid(q), side(i, o, p, q), side(o, i, q, p), flags))
    out = ['namespace = "zdoom";']
    for t in things:
        s = 'thing { x = %.1f; y = %.1f; type = %d; angle = %d; height = %.1f; ' % (t["x"], t["y"], t["type"], t["angle"], t["z"])
        if t["tid"]:
            s += 'id = %d; ' % t["tid"]
        s += 'skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }'
        out.append(s)
    out += ['vertex { x = %d.0; y = %d.0; }' % v for v in V]
    out += L + S
    for r in rects:
        # the flats' tiles start at the sector's ORIGIN (hardware renderer: u = (x + xpanning) / width, v = (ypanning - y)
        # / height, so a tile's edge falls at x = -xpanning and y = ypanning)
        px, py = (-r["org"][0]) % 1024, r["org"][1] % 1024
        pan = " xpanningfloor = %d.0; ypanningfloor = %d.0; xpanningceiling = %d.0; ypanningceiling = %d.0;" % (px, py, px, py)
        out.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d;%s%s }'
                   % (r["floor"], r["floor"] + r["ceil"] if r["kind"] != "door" else 0, r["ftex"], r["ctex"], r["light"],
                      (" id = %d;" % r["tag"]) if r["tag"] else "", pan))
    return "\n".join(out).encode(), len(V), len(L), len(S)


def wad(textmap):
    lumps = [("RSQTRAIN", b""), ("TEXTMAP", textmap), ("ENDMAP", b"")]
    data, dirs, off = b"", [], 12
    for n, d in lumps:
        dirs.append((off, len(d), n))
        data += d
        off += len(d)
    return b"PWAD" + struct.pack("<ii", len(lumps), off) + data + b"".join(struct.pack("<ii8s", o, s, n.encode()) for o, s, n in dirs)


def main():
    build()
    tm, nv, nl, ns = udmf()
    w = wad(tm)
    if "--check" in sys.argv:
        ok = os.path.exists(OUT) and open(OUT, "rb").read() == w
        print("RSQTRAIN.wad is %s" % ("current" if ok else "STALE: run tools/training/gen_training_map.py"))
        sys.exit(0 if ok else 1)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "wb").write(w)
    print("wrote %s: %d sectors, %d lines, %d sides, %d vertices, %d things" % (os.path.relpath(OUT, HUB), len(rects), nl, ns, nv, len(things)))
    if "--report" in sys.argv:
        for r in rects:
            if r["tag"]:
                print("  sector tag %d %s (%d,%d)-(%d,%d) floor %d" % (r["tag"], r["kind"], r["x0"], r["y0"], r["x1"], r["y1"], r["floor"]))
        for t in things:
            if t["tid"]:
                print("  tid %d at (%d,%d) z %d" % (t["tid"], t["x"], t["y"], t["z"]))


if __name__ == "__main__":
    main()
