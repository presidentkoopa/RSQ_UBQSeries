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
(FIRE AND LIGHT's gap in the wall, OFF THE FLOOR's stairs). MapSpots: 100k+1 the teacher, +2 the lock, +3 +4 props."""
import os, sys, struct, glob, shutil
from PIL import Image

HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CTL = os.path.join(HUB, "Controls")
OUT = os.path.join(CTL, "maps", "RSQCLASS.wad")
PACK = next((a for a in sys.argv[1:] if not a.startswith("--")), None)
W, CEIL, LIGHT, DOORW, GAP = 256, 192, 208, 64, 16
# THE LOOK (owner 2026-12-14 09:46: "some of your mockups were clean, clinical ... i miss the color band"): every room is
# the same clean tile (OTEX OCONCA49) over the dark hex floor, as the SLOW mockup; a room's colour comes from its band
# (16 tall now) and from a light lean of the room's own light toward the teacher's colour (the sector's lightcolor: no
# texture is recoloured). Only what a lesson needs keeps a texture of its own (the liquids, pads, locks, the brick panel).
WALL = "OCONCA49"
TINT = [None]      # the room being built: its light's colour (0xRRGGBB), None plain
def lean(colour, share=0.22):
    rgb = TIER[colour][1]
    ch = [int(255 * (1 - share) + ((rgb >> sh) & 255) * share) for sh in (16, 8, 0)]
    return (ch[0] << 16) | (ch[1] << 8) | ch[2]
MAPSPOT = 9001

# RSQ Monsters' ladder: tier number, name, colour (the words' and the colour line's)
TIER = {"COMMON": (1, 0xE0E0E0), "GREEN": (2, 0x40FF40), "BLUE": (3, 0x4090FF), "PURPLE": (4, 0xC060FF),
        "CYAN": (5, 0x40FFFF), "BROWN": (6, 0xB08040), "YELLOW": (7, 0xFFE040), "FIREBLU": (8, 0x60A0FF),
        "GRAY": (9, 0xA0A0A0), "RED": (10, 0xFF3030), "ABYSS": (11, 0x8040C0), "BLACK": (12, 0x606060),
        "WHITE": (13, 0xFFFFFF)}
def ctex(colour): return "RQCL%02d" % TIER[colour][0]

rects, things, used = [], [], set()

def R(x0, y0, x1, y1, floor=0, ceil=CEIL, ftex="0HEXAA01", ctex_="OBKMTD01", light=LIGHT, tag=0, wall=WALL,
      side=None, **k):
    """a sector. wall: its one-sided walls. side: what its step faces show from outside (default: wall)"""
    d = dict(x0=x0, y0=y0, x1=x1, y1=y1, floor=floor, ceil=ceil, ftex=ftex, ctex=ctex_, light=light, tag=tag, wall=wall,
             side=side or wall, tint=TINT[0] if light < 255 else None)
    d.update(k)
    rects.append(d)
    used.update([ftex, ctex_, wall, d["side"]] + ([k["mid"]] if k.get("mid") else []))
    return d

def T(x, y, tid=0, ttype=MAPSPOT, angle=270, z=0):
    things.append(dict(x=x, y=y, type=ttype, tid=tid, angle=angle, z=z))

def strip(x0, y0, x1, y1, colour, zb, room_wall):
    """a piece of the colour line: a recess 2 deep, 104..110 over the floor"""
    R(x0, y0, x1, y1, floor=zb + 98, ceil=zb + 114, ftex="0HEXAA01", light=255, wall=ctex(colour), side=room_wall)

def sign(x, y, n, zb, room_wall, facing="s"):
    """the room's wall sign: 128 x 64, a recess 1 deep in the north wall at x (its west end), 72..136 over the floor"""
    R(x, y, x + 128, y + 1, floor=zb + 72, ceil=zb + 136, light=255, wall="RQKS%02d" % n, side=room_wall, wscale=4.0)

def switch(x, y, tex, zb, room_wall, special, args, hazard=True):
    """a 64 x 64 switch let into the north wall at x: the line across its mouth carries the special (Use, or a punch)"""
    if hazard: R(x - 8, y, x + 72, y + 1, floor=zb + 32, ceil=zb + 112, light=255, wall="0WRNGA01", side=room_wall)
    R(x, y, x + 64, y + 2, floor=zb + 40, ceil=zb + 104, light=255, wall=tex, side=room_wall, wscale=2.0,
      use=dict(special=special, args=args))

def plate(x, y, zb, room_wall, lo=88):
    """a lock plate on the north wall: the red star in hazard stripes (the script's lock stands in front of it)"""
    R(x - 44, y, x + 44, y + 1, floor=zb + lo - 12, ceil=zb + lo + 76, light=255, wall="0WRNGA01", side=room_wall)
    R(x - 32, y, x + 32, y + 2, floor=zb + lo, ceil=zb + lo + 64, light=255, wall="0TLPTA14", side=room_wall)

def room(k, y0, length, colour, nxt, wall, floor="0HEXAA01", zb=0, ceil=CEIL, door_in=0, door_out=0, zout=None,
         x0=-W, x1=W, light=LIGHT, board_at=96, board_east=True):
    """room k's shell: floor, the colour line, the exit's jambs and door. Returns the y the next room starts at"""
    y1 = y0 + length
    zout = zb if zout is None else zout
    TINT[0] = lean(colour)
    R(x0, y0, x1, y1, floor=zb, ceil=zb + ceil, ftex=floor, tag=100 + k, wall=wall, light=light)
    # the colour line: west, east, and the north and south walls either side of their doors
    strip(x0 - 2, y0, x0, y1, colour, zb, wall)
    strip(x1, y0, x1 + 2, y1, colour, zb, wall)
    for (dx, yy) in ((door_in, y0 - 2), (door_out, y1)):
        if dx - DOORW - 8 > x0: strip(x0, yy, dx - DOORW - 8, yy + 2, colour, zb, wall)
        if dx + DOORW + 8 < x1: strip(dx + DOORW + 8, yy, x1, yy + 2, colour, zb, wall)
    board(k, y0 + board_at, zb, wall, x0, x1, east=board_east)
    # the exit: jambs in the next teacher's colour, the door (shut: its ceiling on its floor)
    for jx in (door_out - DOORW - 8, door_out + DOORW):
        R(jx, y1, jx + 8, y1 + 2, floor=zout, ceil=zout + 136, light=255, wall=ctex(nxt), side=wall)
    doorway(door_out, y1, zout, 200 + k, wall)
    return y1 + GAP

def doorway(x, y, z, tag, wall, use=None):
    """a door 128 wide and 128 high across the gap at y: a header piece on each side (the wall comes down to 128 over the
    floor there), so the door's 128 x 128 face shows whole and once; the door itself between them"""
    for yy in (y, y + GAP - 2):
        R(x - DOORW, yy, x + DOORW, yy + 2, floor=z, ceil=z + 128, ftex="0GRATA01", wall=wall, side=wall)
    k = dict(use=use) if use else {}
    R(x - DOORW, y + 2, x + DOORW, y + GAP - 2, floor=z, ceil=z, ftex="0GRATA01", tag=tag, wall=wall, side="ODOORE01", door=True, **k)

def crate(x, y, zb, tag):
    """a 64 x 64 x 64 crate on the map's 64 grid (so its top lines up): OCRATA01 at half size on every face"""
    x -= x % 64; y -= y % 64
    R(x, y, x + 64, y + 64, floor=zb + 64, ceil=zb + CEIL, ftex="OCRATA01", tag=tag, side="OCRATA01", sscale=2.0, fscale=2.0)

def pad(x, y, tex, zb=0, half=64, tag=0):
    R(x - half - 16, y - half - 16, x + half + 16, y + half + 16, floor=zb, ceil=zb + CEIL, ftex="0WRNGA01", tag=tag)
    R(x - half, y - half, x + half, y + half, floor=zb, ceil=zb + CEIL, ftex=tex, tag=tag, light=224)

SIGNS = []   # (n, name, colour, [lines])
# THE BOARDS (owner 2026-12-14 09:28: "we are wasting wall real estate when we could have clear instructions"): one big
# instruction board per room, 256 x 128 on the west wall and again on the east, 36..164 over the floor (RQKBnn, 4 pixels a
# map unit). Its lines are the moves' own words from design/controls/F1_CORE.md where a move has a row there.
BOARD = {
    0: ("THE DOOR", "COMMON", ["PUT A HAND ON THE DOOR", "HOLD GRIP AND LIFT", "OR PRESS USE"]),
    1: ("FITTING", "BROWN", ["THE FIGURE ON THE PAD IS YOU", "ITS HANDS SHOW THE MOVE, OVER AND OVER", "MAIN HAND: GUN INTO A HOLSTER", "OFF HAND: EMPTY HAND IN A HOLSTER, GRIP"]),
    2: ("GUNS", "PURPLE", ["SHOOT THE RED LOCK 8 TIMES", "YOUR GUN STARTS WITH 4 ROUNDS", "EMPTY? RELOAD"]),
    3: ("TWO HANDS", "FIREBLU", ["A GUN IN EACH HAND", "SHOOT ONE RED LOCK WITH EACH GUN", "HOLSTER, OR FOREARM ACROSS CHEST: THE WHEEL"]),
    4: ("HANDS", "GRAY", ["HOLSTER YOUR GUNS: EMPTY HANDS ARE FISTS", "SWING A FIST: JAB, HOOK, UPPERCUT", "PUNCH THE GRAY ONE", "THEN PUNCH THE SWITCH BY THE DOOR"]),
    5: ("SEND IT BACK", "BLUE", ["IT THROWS A SLOW SHOT AT YOU", "FIST THROUGH A SHOT: SWAT", "SEND IT BACK INTO THE RED LOCK"]),
    6: ("SHIELDSAW", "BLACK", ["RAISE THE SHIELD: BLOCK", "HOLD GRIP, SWING, LET GO: THROW DISC", "HIT THE RED LOCK WITH THE DISC"]),
    7: ("SABER", "WHITE", ["SWING THE BLADE: CUT", "CUT THE RED LOCK"]),
    8: ("REACH", "ABYSS", ["THE KEY IS BEHIND THE BARS", "PALM OUT, POINT, FLICK: IT COMES", "THEN GRIP THE BARREL UP CLOSE: TAKE IT", "SWING IT AT THE BRICK WALL, LET GO"]),
    9: ("FIRE AND LIGHT", "YELLOW", ["GRIP THE BELT: A GRENADE", "PULL THE RING, OR BITE IT", "SWING AND LET GO: THROW", "OVER THE WALL, AT THE RED LOCK"]),
    10: ("OFF THE FLOOR", "GREEN", ["THE DOOR IS UP ON THE LEDGE", "AIM AT THE WALL ABOVE IT", "FIRE THE HOOK: FLY TO IT"]),
    11: ("SLOW", "CYAN", ["IT IS TOO FAST TO HIT", "CROSS YOUR WRISTS: SLOW TIME", "THEN HIT IT"]),
    12: ("DOWN", "BROWN", ["LET IT HIT YOU", "KILLING HIT? YOU GO DOWN", "KILL YOUR TARGET: YOU GET UP"]),
    13: ("MONSTER TIERS", "COMMON", ["COLOR SAYS HOW TOUGH", "THEY RANK UP OR DOWN WITH YOUR PLAY", "KILL THREE WAVES"]),
    14: ("THE BOSS", "RED", ["KILLS FILL THE BOSS METER", "FULL: TURN THE INSIDE OF YOUR OFF WRIST TO YOUR EYES", "START FIGHT SHOWS IN GOLD: PRESS USE", "THAT CALLS A MINIBOSS IN A GAME"]),
}
def board(k, y, zb, room_wall, x0=-W, x1=W, west=True, east=True):
    for on, xa, xb in ((west, x0 - 1, x0), (east, x1, x1 + 1)):
        if on: R(xa, y, xb, y + 256, floor=zb + 36, ceil=zb + 164, light=255, wall="RQKB%02d" % k, side=room_wall, wscale=4.0)
def lockspot(k, x, y, lo, zb=0, n=2):
    T(x, y - 16, tid=100 * k + n, z=zb + lo)

def build():
    y = 0
    TINT[0] = lean("COMMON")
    # ---- 0 THE DOOR (Common): a door with no switch; a hand lifts it (RSQ Melee), Use opens it
    R(-W, y, W, y + 384, tag=100, wall=WALL)
    strip(-W - 2, y, -W, y + 384, "COMMON", 0, WALL); strip(W, y, W + 2, y + 384, "COMMON", 0, WALL)
    strip(-W, y + 384, -DOORW - 8, y + 386, "COMMON", 0, WALL); strip(DOORW + 8, y + 384, W - 136, y + 386, "COMMON", 0, WALL)
    for jx in (-DOORW - 8, DOORW): R(jx, y + 384, jx + 8, y + 386, ceil=136, light=255, wall=ctex("BROWN"), side=WALL)
    doorway(0, y + 384, 0, 200, WALL, use=dict(special=12, args=(0, 16, 150)))   # Door_Raise, arg 0: the door behind the line (an ordinary door)
    sign(W - 132, y + 384, 0, 0, WALL)
    board(0, y + 100, 0, WALL)
    T(0, y + 96, ttype=1, angle=90)
    T(-120, y + 300, tid=1)
    SIGNS.append((0, "THE DOOR", "COMMON", ["LIFT THE DOOR", "WITH YOUR HAND"]))
    y += 400
    # ---- 1 FITTING (Brown): Tactical Rig. The mirror stands up; holster with the main hand, draw with the off hand
    k = 1; y0 = y
    y = room(k, y0, 448, "BROWN", "PURPLE", WALL, board_at=150)
    pad(0, y0 + 250, "0HEXAA08", half=48, tag=100 + k)                              # the figure's pad: the room's middle
    pad(-180, y0 + 370, "0TECHB01", half=36, tag=100 + k)
    sign(96, y0 + 448, k, 0, WALL)
    T(-180, y0 + 370, tid=100 * k + 1); T(0, y0 + 250, tid=100 * k + 7, angle=90)
    SIGNS.append((k, "FITTING", "BROWN", ["HOLSTER WITH YOUR MAIN HAND", "DRAW WITH YOUR OFF HAND"]))
    # ---- 2 GUNS (Purple): a range; the lock takes more rounds than the gun is left with
    k = 2; y0 = y
    y = room(k, y0, 640, "PURPLE", "FIREBLU", WALL, door_out=-150)
    R(-8, y0, 8, y0 + 560, ftex="0WRNGA01", tag=100 + k)
    plate(40, y0 + 640, 0, WALL); lockspot(k, 40, y0 + 640, 88)
    sign(110, y0 + 640, k, 0, WALL)
    pad(170, y0 + 200, "0TECHB02", half=48, tag=100 + k)
    T(170, y0 + 200, tid=100 * k + 1)
    SIGNS.append((k, "GUNS", "PURPLE", ["SHOOT THE LOCK", "RELOAD WHEN YOU RUN DRY"]))
    # ---- 3 TWO HANDS (FireBlu): two locks; each wants a different gun
    k = 3; y0 = y
    y = room(k, y0, 512, "FIREBLU", "GRAY", WALL, door_in=-150, door_out=-150)
    plate(0, y0 + 512, 0, WALL); lockspot(k, 0, y0 + 512, 88)
    plate(206, y0 + 512, 0, WALL); lockspot(k, 206, y0 + 512, 88, n=5)
    R(52, y0 + 512, 152, y0 + 513, floor=40, ceil=90, light=255, wall="RQKS%02d" % k, side=WALL, wscale=5.12)
    pad(150, y0 + 230, "0TECHB06", half=48, tag=100 + k)
    T(150, y0 + 230, tid=100 * k + 1)
    SIGNS.append((k, "TWO HANDS", "FIREBLU", ["TAKE A SECOND GUN", "HIT EACH LOCK WITH A DIFFERENT GUN"]))
    # ---- 4 HANDS (Gray): the teacher on a pad; a switch you punch
    k = 4; y0 = y
    y = room(k, y0, 512, "GRAY", "BLUE", WALL, door_in=-150, door_out=-150)
    pad(0, y0 + 300, "0TECHB07", tag=100 + k)
    switch(120, y0 + 512, "OSWTCHE7", 0, WALL, 11, (200 + k, 32, 0))       # Door_Open
    sign(-64, y0 + 512, k, 0, WALL)
    T(0, y0 + 300, tid=100 * k + 1)
    SIGNS.append((k, "HANDS", "GRAY", ["JAB, HOOK, UPPERCUT", "PUNCH THE SWITCH"]))
    # ---- 5 SEND IT BACK (Blue): a mound at the far end, the lock behind it, a lane to you
    k = 5; y0 = y
    y = room(k, y0, 640, "BLUE", "BLACK", WALL, door_in=-150, door_out=176)
    R(-72, y0, -56, y0 + 400, ftex="0WRNGA01", tag=100 + k); R(56, y0, 72, y0 + 400, ftex="0WRNGA01", tag=100 + k)
    R(-96, y0 + 400, 96, y0 + 528, floor=32, ftex="0TECHB06", tag=100 + k, side=WALL, light=224)
    plate(0, y0 + 640, 0, WALL); lockspot(k, 0, y0 + 640, 88)
    sign(-200, y0 + 640, k, 0, WALL)
    T(0, y0 + 464, tid=100 * k + 1, z=32)
    SIGNS.append((k, "SEND IT BACK", "BLUE", ["SWAT ITS SHOT", "BACK INTO THE LOCK"]))
    # ---- 6 SHIELDSAW (Black): the lock takes only the thrown disc
    k = 6; y0 = y
    y = room(k, y0, 576, "BLACK", "WHITE", WALL, door_in=176, door_out=176)
    R(-8, y0 + 120, 8, y0 + 500, ftex="0WRNGA01", tag=100 + k)
    plate(0, y0 + 576, 0, WALL); lockspot(k, 0, y0 + 576, 88)
    sign(-200, y0 + 576, k, 0, WALL)
    pad(-150, y0 + 260, "0TECHB07", half=48, tag=100 + k)
    pad(150, y0 + 200, "0HEXAA08", half=48, tag=100 + k); T(150, y0 + 200, tid=100 * k + 7, angle=90)
    T(-150, y0 + 260, tid=100 * k + 1)
    SIGNS.append((k, "SHIELDSAW", "BLACK", ["HOLD THE GRIP AND SWING", "LET GO: THE DISC CUTS THE LOCK"]))
    # ---- 7 SABER (White): the lock takes only the blade
    k = 7; y0 = y
    y = room(k, y0, 512, "WHITE", "ABYSS", WALL, door_in=176, door_out=176, light=200)
    plate(0, y0 + 512, 0, WALL, lo=40); lockspot(k, 0, y0 + 512, 40)
    sign(-200, y0 + 512, k, 0, WALL)
    pad(-150, y0 + 240, "0TECHB07", half=48, tag=100 + k)
    pad(150, y0 + 200, "0HEXAA08", half=48, tag=100 + k); T(150, y0 + 200, tid=100 * k + 7, angle=90)
    T(-150, y0 + 240, tid=100 * k + 1)
    SIGNS.append((k, "SABER", "WHITE", ["LIGHT THE SABER", "CUT THE LOCK"]))
    # ---- 8 REACH (Abyss): the key in a cage let into the east wall; then a barrel to the brick panel
    k = 8; y0 = y
    y = room(k, y0, 512, "ABYSS", "YELLOW", WALL, door_in=176, door_out=-176, board_east=False)
    R(256, y0 + 150, 352, y0 + 280, ftex="0GOOPY01", light=255, tag=100 + k, wall=WALL, mid="OLASRA16")
    pad(-50, y0 + 250, "0TECHB02", half=56, tag=100 + k)
    R(-76, y0 + 512, 76, y0 + 513, floor=0, ceil=140, light=224, wall="0WRNGA01", side=WALL)
    R(-64, y0 + 512, 64, y0 + 514, floor=0, ceil=128, light=224, wall="OTUDRB20", side=WALL)
    R(84, y0 + 512, 84 + 128, y0 + 513, floor=72, ceil=136, light=255, wall="RQKS%02d" % k, side=WALL, wscale=4.0)
    T(-50, y0 + 250, tid=100 * k + 1); T(304, y0 + 215, ttype=6)
    T(-200, y0 + 140, tid=100 * k + 3); T(0, y0 + 470, tid=100 * k + 4)
    SIGNS.append((k, "REACH", "ABYSS", ["PULL THE KEY TO YOUR HAND", "THROW A BARREL AT THE WALL"]))
    # ---- 9 FIRE AND LIGHT (Yellow): a chest-high wall across the room, the lock low behind it
    k = 9; y0 = y
    y = room(k, y0, 576, "YELLOW", "GREEN", WALL, floor="0STARA01", door_in=-176, door_out=-176, board_at=6)
    R(-W, y0 + 300, W, y0 + 576, ftex="0GRATA01", tag=100 + k, wall=WALL)
    R(-W, y0 + 300, W, y0 + 332, ftex="0LAVAD03", tag=100 + k, wall=WALL, light=255)
    R(-W, y0 + 268, W, y0 + 300, floor=44, ftex="0WRNGA01", tag=100 + k, wall=WALL, side=WALL)
    R(-240, y0 + 268, -112, y0 + 300, floor=44, ftex="0GRATA01", tag=300 + k, wall=WALL, side=WALL)   # sinks to the floor (the script)
    plate(72, y0 + 576, 0, WALL, lo=14); lockspot(k, 72, y0 + 576, 14)
    crate(150, y0 + 130, 0, 100 + k)
    R(-64, y0 + 576, 0, y0 + 577, floor=100, ceil=132, light=255, wall="RQKS%02d" % k, side=WALL, wscale=8.0)
    pad(0, y0 + 190, "0HEXAA08", half=40, tag=100 + k); T(0, y0 + 190, tid=100 * k + 7, angle=90)
    T(-120, y0 + 190, tid=100 * k + 1)
    SIGNS.append((k, "FIRE AND LIGHT", "YELLOW", ["PULL THE PIN", "THROW IT OVER THE WALL"]))
    # ---- 10 OFF THE FLOOR (Green): acid wall to wall, the exit on a ledge 96 up
    k = 10; y0 = y
    y = room(k, y0, 640, "GREEN", "CYAN", WALL, ceil=288, door_in=-176, door_out=0, zout=96, board_at=0, board_east=False)
    R(-W, y0 + 160, W, y0 + 448, floor=-24, ceil=288, ftex="0NUKEA01", light=255, tag=100 + k, wall=WALL, side=WALL)
    R(-W, y0 + 448, W, y0 + 640, floor=96, ceil=288, ftex="0HEXAA01", tag=100 + k, wall=WALL, side=WALL)
    R(-W, y0 + 448, W, y0 + 456, floor=96, ceil=288, ftex="0WRNGA01", tag=100 + k, wall=WALL, side=WALL)
    # the way round for a player with no grapple: stairs along the east wall behind a door (the script opens it)
    R(192, y0 + 160, W, y0 + 176, floor=0, ceil=0, ftex="0GRATA01", tag=300 + k, wall=WALL, side=WALL, door=True)
    for i, f in enumerate((24, 48, 72, 96)):
        R(192, y0 + 176 + 68 * i, W, y0 + 176 + 68 * (i + 1), floor=f, ceil=288, ftex="0GRATA01", tag=100 + k, wall=WALL, side=WALL)
    R(-200, y0 + 640, -72, y0 + 641, floor=96 + 72, ceil=96 + 136, light=255, wall="RQKS%02d" % k, side=WALL, wscale=4.0)
    switch(132, y0 + 640, "0LGHTD05", 96 + 60, WALL, 0, (0, 0, 0))
    T(-90, y0 + 300, tid=100 * k + 1, z=40)
    SIGNS.append((k, "OFF THE FLOOR", "GREEN", ["HOOK THE FAR WALL", "FLY TO THE LEDGE"]))
    # ---- 11 SLOW (Cyan), 96 up from here on: an ice lane the teacher slides along
    k = 11; y0 = y; zb = 96
    y = room(k, y0, 512, "CYAN", "BROWN", "OCONCA49", zb=zb)
    R(-W, y0 + 232, W, y0 + 360, floor=zb, ceil=zb + CEIL, ftex="0ICYWA01", light=255, tag=100 + k, wall="OCONCA49")
    R(-W, y0 + 216, W, y0 + 232, floor=zb, ceil=zb + CEIL, ftex="0WRNGA01", tag=100 + k, wall="OCONCA49")
    R(96, y0 + 512, 224, y0 + 513, floor=zb + 72, ceil=zb + 136, light=255, wall="RQKS%02d" % k, side="OCONCA49", wscale=4.0)
    T(0, y0 + 296, tid=100 * k + 1, z=zb + 28)
    SIGNS.append((k, "SLOW", "CYAN", ["CROSS YOUR WRISTS", "HIT IT WHILE TIME IS SLOW"]))
    # ---- 12 DOWN (Brown): a monster's killing hit puts you DOWN (RSQ SlowMo); kill your target to get up
    k = 12; y0 = y
    y = room(k, y0, 512, "BROWN", "COMMON", WALL, zb=zb)
    pad(0, y0 + 400, "0TLPTA14", zb=zb, half=40, tag=100 + k)
    pad(-170, y0 + 170, "0TECHB01", zb=zb, half=40, tag=100 + k)
    R(96, y0 + 512, 224, y0 + 513, floor=zb + 72, ceil=zb + 136, light=255, wall="RQKS%02d" % k, side=WALL, wscale=4.0)
    T(-170, y0 + 170, tid=100 * k + 1, z=zb); T(0, y0 + 400, tid=100 * k + 6, z=zb)
    SIGNS.append((k, "DOWN", "BROWN", ["A KILLING HIT PUTS YOU DOWN", "KILL YOUR TARGET TO GET UP"]))
    # ---- 13 MONSTER TIERS (Common, then Green, then Blue): three waves; the real World Tier goes up after each
    k = 13; y0 = y
    y = room(k, y0, 640, "COMMON", "RED", WALL, zb=zb)
    R(-W, y0 + 384, W, y0 + 400, floor=zb, ceil=zb + CEIL, ftex="0WRNGA01", tag=100 + k, wall=WALL)
    for i, x in enumerate((-160, 0, 160)): T(x, y0 + 520, tid=100 * k + 6 + i, z=zb)
    pad(-180, y0 + 150, "0TECHB07", zb=zb, half=40, tag=100 + k)
    R(96, y0 + 640, 224, y0 + 641, floor=zb + 72, ceil=zb + 136, light=255, wall="RQKS%02d" % k, side=WALL, wscale=4.0)
    T(-180, y0 + 150, tid=100 * k + 1, z=zb)
    SIGNS.append((k, "MONSTER TIERS", "COMMON", ["THEY RANK UP OR DOWN WITH YOUR PLAY", "CLEAR THREE WAVES"]))
    # ---- 14 THE BOSS (Red): the call plate in the middle; the teacher is the Boss
    k = 14; y0 = y
    y = room(k, y0, 768, "RED", "WHITE", WALL, zb=zb)
    R(-48, y0 + 200, 48, y0 + 296, floor=zb, ceil=zb + CEIL, ftex="0WRNGA01", tag=100 + k, wall=WALL)
    R(-32, y0 + 216, 32, y0 + 280, floor=zb, ceil=zb + CEIL, ftex="0TLPTA01", light=255, tag=150, wall=WALL)
    R(-80, y0 + 520, 80, y0 + 680, floor=zb, ceil=zb + CEIL, ftex="0TECHB04", light=224, tag=100 + k, wall=WALL)
    R(96, y0 + 768, 224, y0 + 769, floor=zb + 72, ceil=zb + 136, light=255, wall="RQKS%02d" % k, side=WALL, wscale=4.0)
    pad(170, y0 + 150, "0HEXAA08", zb=zb, half=40, tag=100 + k); T(170, y0 + 150, tid=100 * k + 7, angle=90, z=zb)
    T(0, y0 + 600, tid=100 * k + 1, z=zb)
    SIGNS.append((k, "THE BOSS", "RED", ["INSIDE OFF WRIST TO YOUR EYES", "PRESS USE ON START FIGHT"]))
    # ---- the way out
    TINT[0] = None
    R(-W, y, W, y + 256, floor=zb, ceil=zb + CEIL, tag=190, wall=WALL, ftex="0TECHB07", light=224)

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

def write_boards():
    d = os.path.join(CTL, "textures", "class")
    for k, (name, colour, lines) in BOARD.items():
        rgb = TIER[colour][1]; c = ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)
        im = Image.new("RGB", (1024, 512), (10, 10, 12))
        for i in range(10):
            for xx in range(1024): im.putpixel((xx, i), c); im.putpixel((xx, 511 - i), c)
            for yy in range(512): im.putpixel((i, yy), c); im.putpixel((1023 - i, yy), c)
        def put(text, top, height, col):
            row = tinted(glyph_row(text), col)
            sc = min(height / row.size[1], 964 / row.size[0])
            row = row.resize((max(1, int(row.size[0] * sc)), max(1, int(row.size[1] * sc))), Image.NEAREST)
            im.paste(row, ((1024 - row.size[0]) // 2, top + (height - row.size[1]) // 2), row)
        put(name, 28, 96, c)
        step = min(92, 350 // len(lines))
        for i, ln in enumerate(lines): put("%d  %s" % (i + 1, ln), 144 + step * i, step - 22, (240, 240, 240))
        im.save(os.path.join(d, "RQKB%02d.png" % k))

def write_signs():
    d = os.path.join(CTL, "textures", "class"); os.makedirs(d, exist_ok=True)
    for name, (n, rgb) in TIER.items():
        Image.new("RGB", (8, 8), ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)).save(os.path.join(d, "RQCL%02d.png" % n))
    for n, name, colour, lines in SIGNS:
        rgb = TIER[colour][1]; c = ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)
        im = Image.new("RGB", (512, 256), (14, 14, 16))
        for i in range(6):                                    # a frame in the teacher's colour
            for xx in range(512): im.putpixel((xx, i), c); im.putpixel((xx, 255 - i), c)
            for yy in range(256): im.putpixel((i, yy), c); im.putpixel((511 - i, yy), c)
        def put(text, top, height, col):
            row = tinted(glyph_row(text), col)
            s = min(height / row.size[1], 480 / row.size[0])
            row = row.resize((max(1, int(row.size[0] * s)), max(1, int(row.size[1] * s))), Image.NEAREST)
            im.paste(row, ((512 - row.size[0]) // 2, top + (height - row.size[1]) // 2), row)
        put(name, 22, 72, c)
        for i, ln in enumerate(lines): put(ln, 112 + 62 * i, 44, (235, 235, 235))
        im.save(os.path.join(d, "RQKS%02d.png" % n))

# ---- rectangles to lines ---------------------------------------------------------------------------------------------------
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
        mid = r.get("mid") or o.get("mid")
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
            S.append(sidedef(a, b)); sf = len(S) - 1
            props = "v1 = %d; v2 = %d; sidefront = %d;" % (v(*p), v(*q), sf)
            if b < 0: props += " blocking = true;"
            else:
                S.append(sidedef(b, a)); props += " sideback = %d; twosided = true;" % (len(S) - 1)
                ra, rb = rects[a], rects[b]
                use = ra.get("use") or rb.get("use")
                if use and use["special"]:
                    props += " special = %d; arg0 = %d; arg1 = %d; arg2 = %d; playeruse = true; repeatspecial = true;" % (
                        use["special"], use["args"][0], use["args"][1], use["args"][2])
                if ra.get("mid") or rb.get("mid"): props += " blockplayers = true; blockmonsters = true; wrapmidtex = true;"
                if ra.get("door") or rb.get("door"): props += " dontpegtop = false;"
            L.append("linedef { %s }" % props)
    out = ['namespace = "zdoom";']
    out += ["vertex { x = %d.0; y = %d.0; }" % p for p in V]
    out += L + S
    for n in live:
        r = rects[n]
        out.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d;%s }' % (
            r["floor"], r["ceil"], r["ftex"], r["ctex"], r["light"], ((" id = %d;" % r["tag"]) if r["tag"] else "") + ((" lightcolor = %d;" % r["tint"]) if r.get("tint") else "") + ((" xscalefloor = %.2f; yscalefloor = %.2f;" % (r["fscale"], r["fscale"])) if r.get("fscale") else "")))
    for t in things:
        out.append("thing { x = %d.0; y = %d.0; height = %d.0; angle = %d; type = %d;%s skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }" % (
            t["x"], t["y"], t["z"], t["angle"], t["type"], (" id = %d;" % t["tid"]) if t["tid"] else ""))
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

def main():
    build()
    write_signs()
    write_boards()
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
