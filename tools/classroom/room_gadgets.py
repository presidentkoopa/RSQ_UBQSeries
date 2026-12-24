"""Room 23, GADGETS (RSQ Gadgets), for gen_classroom.py: its board, its floor, its things to look at. The lesson itself: Controls/zscript/rsqct/room_gadgets.zs"""
import os, re
K = 23
X0, X1, LEN = -384, 256, 576
BOARD = ("GADGETS", "YELLOW", "TO SET ONE DOWN: HOLD THE TRIGGER, THEN LET GO",       # (a board takes eleven rows at its smallest letters: this is all of them)
         ["SENTRY: SET IT DOWN. IT STANDS UP AND SHOOTS",
          "PUNCH THE SENTRY'S GUN: IT FIRES TWICE AS FAST",
          "WALL CHARGE: OFF GRIP PULLS THE RING. SET IT ON A WALL. TRIGGER: BOOM",
          "JUMP PAD: HOLD THE TRIGGER, SWING, LET GO. A SHORT PULL TAKES YOU THERE",
          "SHIELD: FACE THE MONSTER, SET IT DOWN. PUNCH ITS WALL INTO THE MONSTER",
          "CAR BOMB: SET IT DOWN. BOTH HANDS ON THE REMOTE, LEFT STICK: TO THE MONSTER. TRIGGER"])

def build(g, y):
    k, y0 = K, y
    y = g.room(k, y0, LEN, "YELLOW", "BLUE", g.WALL, x0=X0, x1=X1, nb=(-330, -50))
    tag = 100 + k
    # the teacher between the board and the door, clear of both; before him the ring for the shield and the car, beside it the sentry's
    g.pad(56, y0 + 430, 0, half=40, tag=tag); g.T(56, y0 + 430, tid=100 * k + 1)
    g.pad(56, y0 + 230, 0, half=32, tag=tag); g.pad(-100, y0 + 230, 0, half=32, tag=tag)
    # a brick panel in hazard stripes on the east wall: the wall charge's
    ym = y0 + 236
    g.R(X1, ym - 40, X1 + 2, ym + 40, floor=20, ceil=100, light=255, wall="0WRNGA01", side=g.WALL)
    g.R(X1, ym - 32, X1 + 2, ym + 32, floor=28, ceil=92, light=255, wall="OTUDRB20", side=g.WALL, wscale=2.0)
    g.hang("WALL CHARGE", "YELLOW", X1 - 3, ym, 112, 10, 90, angle=180)
    # RSQ Gadgets' own pictures: both hands on the remote, the ring to pull, the shield with its claws open
    g.onwall("e", X1, y0 + 440, 176, 36, "Gadgets/renders/game_drive.jpg")
    g.onwall("w", X0, y0 + 90, 112, 36, "Gadgets/renders/mine_charge.jpg")
    g.onwall("w", X0, y0 + 486, 112, 36, "Gadgets/renders/shield.jpg")
    return y

def dress(g, at):
    y0, _, zb, ox = g.ROOMY[K]
    was = g.OX[0]; g.OX[0] = ox                                     # (hang() counts from the column being built; the rooms are dressed after the last one)
    try:
        # the five he uses here, big, across the middle of the room
        for x, cls, name, h in ((-264, "SentryGun", "SENTRY", 84), (-164, "Mine", "WALL CHARGE", 70), (-64, "Teleporter", "JUMP PADS", 76), (36, "Shield", "SHIELD", 76), (136, "Car", "CAR BOMB", 84)):
            at(K, "Gadgets", "RSQGA_" + cls, x, 262, h, z=200, spin=1, bob=3)
            g.hang(name, "YELLOW", x, y0 + 262, zb + 148, 11, 90)
        # the rest of them along the side walls, over the pictures
        west = (("SentryHeavy", "HEAVY SENTRY"), ("SentryLight", "LIGHT SENTRY"), ("HeadShock", "SHOCK HEAD"), ("MineArms", "CLAMP MINE"), ("MineTrip", "LASER MINE"), ("MineBall", "HAZARD BALL"))
        east = (("Burner", "BURNER"), ("Decoy", "HOLO DECOY"), ("Scanner", "MOTION SCANNER"), ("Emergency", "EMERGENCY BUTTON"), ("Swarmers", "SWARMERS"), ("Beacon", "BEACON"))
        for cls, _ in west + east:                                  # (small on the wall: their pictures at half size, or the pack grows by twice as much)
            for f in re.findall(r'(?im)^\s*surfaceskin\s+\d+\s+\d+\s+"([^"]+)"', g.showroom.block("Gadgets", "RSQGA_" + cls)):
                g.showroom.take(os.path.join(g.showroom.HUB, "Gadgets", "models/rsqga", f), 512)
        for x, angle, row in ((X0 + 42, 0, west), (X1 - 42, 180, east)):
            for i, (cls, name) in enumerate(row):
                y = 108 + 74 * i
                at(K, "Gadgets", "RSQGA_" + cls, x, y, 50, z=212, spin=1 if angle else -1)
                g.hang(name, "YELLOW", x, y0 + y, zb + 178, 8, 68, angle=angle)
    finally: g.OX[0] = was
