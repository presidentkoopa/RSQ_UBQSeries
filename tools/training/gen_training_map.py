#!/usr/bin/env python3
"""gen_training_map.py -- RSQ Controls' Training Room, the map RSQTRAIN (design/TRAINING_CONCEPT.md, phase 1, 2026-12-12).

    python3 tools/training/gen_training_map.py              write Controls/maps/RSQTRAIN.wad
    python3 tools/training/gen_training_map.py --check      write nothing; exit 1 if the wad on disk is not what this writes
    python3 tools/training/gen_training_map.py --report     also print every sector tag and thing TID

WHY A GENERATOR (2026-12-12): the room's script (Controls/zscript/rsqct/training.zs) finds everything in the map by number:
booth floors by sector tag (Glow In The Dark's amber flare and green wave go on them), doors by tag (only the script opens
them: no door line has a special, so Use never opens one), SKIP plates by tag, and every sign, coach podium, target and gun
by the TID of a MapSpot (Doom's own invisible thing 9001: no new editor number, so nothing in another mod's DoomEdNums can
clash). A map drawn in an editor would carry those numbers by hand; here they come from the same table the script reads
(the constants below and TRN_* in training.zs say the same thing: change one, change the other). UDMF, Doom 2 textures,
no nodes (the engine builds its own, as for the rig's test maps: tools/throwrig/mkarena.py, proof/stairs_kit/mkstairs.py).

THE MAP IS A WAD IN THE PK3: maps/RSQTRAIN.wad. GZDoom takes a wad under maps/ as the map named by its file name, whatever
its own marker lump says, so the marker below is RSQTRAIN too only for clarity. MAPINFO's map block (Controls/MAPINFO.txt)
names it, without an episode, so no episode list changes.

THE LAYOUT, south to north (+y), every room 512 wide (x -256..256), ceilings 192, doors 128 wide and 16 deep:
  ENTRANCE (0..512)       player start, the hall's scoreboard (TID 9001) over door 300
  BOOTH 1 CALIBRATE       a circle in the middle (its own floor, same tag)
  BOOTH 2 SHOOTING GALLERY  the shooter's floor, then two raised stages (32 up, monsters kept on them by blockmonsters
                          lines) either side of a centre aisle to the next door; six target spots on the stages
  BOOTH 3 GUN RACK        a rack (16 up) on the east wall, two gun spots on it
  BOOTH 4 THE WHEEL       four gun spots high on the north wall, two each side of the door
  HALL END                the corridor goes on: a closed door north (booth 5, tag 305) and closed side doors (the
                          specials wing 401, the colour gallery 402), each with a sign spot; phase 2 opens them
Each booth: floor tag 100+k (every sector of the room, the circle / stages / rack included), SKIP plate tag 200+k (64 x 64
in the south-east corner, GATE4), the door after it tag 300+k (door 300 is the entrance's). Coach podium (24 up, 64 x 64,
west side) in every booth. TIDs: 1000k+1 the booth's sign (over its north door, z 100), +2 the coach (on the podium),
+3 where you stand for the drill, +4 the SKIP plate's sign, +10.. targets, +20.. guns."""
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
NBOOTH = 4
NAMES = ["CALIBRATE", "SHOOTING GALLERY", "GUN RACK", "THE WHEEL"]

TAG_FLOOR, TAG_SKIP, TAG_DOOR = 100, 200, 300
TAG_HALLEND, TAG_SIDE = 110, 400
TID_BOARD = 9001
MAPSPOT = 9001     # Doom's MapSpot

rects = []         # dicts: x0 y0 x1 y1 floor ceil ftex ctex light tag wall kind
things = []


def rect(x0, y0, x1, y1, floor=0, ceil=CEIL, ftex="FLOOR4_8", ctex="CEIL3_5", light=LIGHT, tag=0, wall="STARTAN3",
         kind="room"):
    rects.append(dict(x0=x0, y0=y0, x1=x1, y1=y1, floor=floor, ceil=ceil, ftex=ftex, ctex=ctex, light=light, tag=tag,
                      wall=wall, kind=kind))


def thing(x, y, ttype=MAPSPOT, tid=0, angle=90, z=0):
    things.append(dict(x=x, y=y, type=ttype, tid=tid, angle=angle, z=z))


def door(y, tag, x0=-DOOR_W, x1=DOOR_W, along_y=True):
    """a closed door sector (ceiling on its floor) of DOOR depth at y (across the hall), or on a side wall"""
    if along_y:
        rect(x0, y, x1, y + DOOR, ceil=0, ftex="FLAT20", ctex="FLAT20", tag=tag, wall="DOORTRAK", kind="door")
    else:
        rect(x0, y, x1, y + 2 * DOOR_W, ceil=0, ftex="FLAT20", ctex="FLAT20", tag=tag, wall="DOORTRAK", kind="door")


def booth(k, y0):
    """booth k (1-based), its floor from y0 to y0 + ROOM; returns the y its north door starts at"""
    ft = TAG_FLOOR + k
    y1 = y0 + ROOM
    base = 1000 * k
    if k == 2:
        # SHOOTING GALLERY: the shooter's floor, the two stages, the aisle between them
        rect(-W, y0, W, y0 + 256, tag=ft)
        rect(-W, y0 + 256, -DOOR_W, y1, floor=32, ftex="FLAT1_1", tag=ft, wall="STARTAN3", kind="stage")
        rect(DOOR_W, y0 + 256, W, y1, floor=32, ftex="FLAT1_1", tag=ft, wall="STARTAN3", kind="stage")
        rect(-DOOR_W, y0 + 256, DOOR_W, y1, tag=ft)
        for i, (x, dy) in enumerate([(-200, 352), (-120, 432), (-176, 464), (120, 432), (200, 352), (176, 464)]):
            thing(x, y0 + dy, tid=base + 10 + i, angle=270, z=0)
        thing(0, y0 + 112, tid=base + 3, angle=90)
    else:
        # the room's floor, cut round what stands in it: west strip (with the podium), the middle, east strip
        # (the SKIP plate, and the gun rack in booth 3)
        rect(-W, y0, -192, y0 + 224, tag=ft)
        rect(-W, y0 + 224, -192, y0 + 288, floor=24, ftex="CEIL1_2", tag=ft, kind="podium")
        rect(-W, y0 + 288, -192, y1, tag=ft)
        if k == 1:
            rect(-192, y0, -64, y1, tag=ft)
            rect(-64, y0, 64, y0 + 192, tag=ft)
            rect(-64, y0 + 192, 64, y0 + 320, ftex="FLAT22", tag=ft, kind="circle")
            rect(-64, y0 + 320, 64, y1, tag=ft)
            rect(64, y0, 192, y1, tag=ft)
            thing(0, y0 + 256, tid=base + 3, angle=90)
        else:
            rect(-192, y0, 192, y1, tag=ft)
            thing(0, y0 + 192, tid=base + 3, angle=90)
        # east strip: SKIP plate (south), then the rack (booth 3) or floor
        rect(192, y0, W, y0 + 64, ftex="GATE4", tag=TAG_SKIP + k, kind="skip")
        if k == 3:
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
        rect(192, y0, W, y0 + 64, ftex="GATE4", tag=TAG_SKIP + k, kind="skip_overlay")   # replaced below
    thing(-224, y0 + (304 if k == 2 else 256), tid=base + 2, angle=0, z=0)   # the host, on the podium (gallery: on the west stage)
    thing(0, y1 - 8, tid=base + 1, angle=270, z=100)          # the sign, over the north door
    thing(224, y0 + 32, tid=base + 4, angle=180, z=56)        # the SKIP plate's sign
    return y1


def build():
    rects.clear()
    things.clear()
    # ENTRANCE
    rect(-W, 0, W, ROOM, ftex="FLAT5_5", tag=TAG_FLOOR + 0)
    thing(0, 64, ttype=1, angle=90)
    thing(0, ROOM - 8, tid=TID_BOARD, angle=270, z=110)
    y = ROOM
    door(y, TAG_DOOR + 0)
    y += DOOR
    for k in range(1, NBOOTH + 1):
        y1 = booth(k, y)
        door(y1, TAG_DOOR + k)
        y = y1 + DOOR
    # the gallery's SKIP plate: its shooter's floor spans the room, so the plate is cut out of it here
    fix_gallery_skip()
    # HALL END: the corridor goes on to booths 5-10 and the side rooms, every door closed
    rect(-W, y, W, y + ROOM, ftex="FLAT5_5", tag=TAG_HALLEND)
    door(y + ROOM, TAG_DOOR + 5)
    door(y + 192, TAG_SIDE + 1, x0=W, x1=W + DOOR, along_y=False)
    door(y + 192, TAG_SIDE + 2, x0=-W - DOOR, x1=-W, along_y=False)
    thing(0, y + ROOM - 8, tid=5005, angle=270, z=100)       # booth 5's sign
    thing(W - 8, y + 256, tid=5401, angle=180, z=100)        # the specials wing's sign
    thing(-W + 8, y + 256, tid=5402, angle=0, z=100)         # the colour gallery's sign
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

    def side(sec, other):
        r = rects[sec]
        o = rects[other] if other >= 0 else None
        top = "BIGDOOR2" if (o and o["kind"] == "door") else r["wall"]
        bot = "STEP1" if o else r["wall"]
        S.append('sidedef { sector = %d; texturemiddle = "%s"; texturetop = "%s"; texturebottom = "%s"; }'
                 % (sec, "-" if o else r["wall"], top, bot))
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
                    L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (vid(p), vid(q), side(i, -1)))
                    continue
                kinds = {r["kind"], rects[o]["kind"]}
                if "stage" in kinds:
                    flags = " blockmonsters = true;"
                if "door" in kinds:
                    flags += " dontpegtop = false;"
                L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; sideback = %d; twosided = true;%s }'
                         % (vid(p), vid(q), side(i, o), side(o, i), flags))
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
        out.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d;%s }'
                   % (r["floor"], r["floor"] + r["ceil"] if r["kind"] != "door" else 0, r["ftex"], r["ctex"], r["light"],
                      (" id = %d;" % r["tag"]) if r["tag"] else ""))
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
