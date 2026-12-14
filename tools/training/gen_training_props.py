#!/usr/bin/env python3
"""gen_training_props.py -- the Training Room's own props, as VOXELS (owner 2026-12-12: "keep them VOXEL (KVX voxels via
VOXELDEF, like the series/BD voxel packs)"), drawn here in code, no other game's art.

    python3 tools/training/gen_training_props.py           write Controls/voxels/*.kvx and Controls/sprites/*.png
    python3 tools/training/gen_training_props.py --check   write nothing; exit 1 if what is on disk is not what this writes

THE PROPS (Controls/zscript/rsqct/props.zs has their actors; Controls/VOXELDEF.txt maps each sprite to its voxel):
  RQDU  the target dummy (RSQCT_Dummy): a post on a round foot, a straw body with a red and white target on its chest,
        a sack head with two stitched eyes. 56 tall, as a Doom zombie. Barrel Alley's target, the specials wing's dummies.
  RQCN  the coin (RSQCT_Coin): a gold coin with a raised rim and a star, 16 across, standing on edge (INSERT COIN).
  RQBT  the answer buttons (RSQCT_Button, 2026-12-14, owner's note 6: "a way to say YES, NO or REPEAT"; 2026-12-14b,
        playtest note 9: "BEGIN + REPEAT only"): an arcade plate with its word, frames A BEGIN (green), B REPEAT (gold);
        C, D the same lit (a hit). The old frames (YES, NO, REPEAT, SKIP and their lit E-H) are taken off disk. NOT a voxel:
        a word must read the right way round from wherever it is seen, and a sprite always faces you (a voxel's letters
        read backwards from behind). PNG only, 5x7 pixel letters drawn here.
Each voxel prop also gets a sprite (the voxel seen from the front, one PNG with its grAb offset), so the actor has a picture where
voxels are switched off.

THE KVX FORMAT (Ken Silverman's, as GZDoom reads it, src/common/models/voxels.cpp): one mip level: int32 bytes that
follow, int32 xsiz ysiz zsiz, int32 pivots (8.8 fixed), int32 xoffset[xsiz+1], int16 xyoffset[xsiz][ysiz+1], then the
slabs (ztop, zleng, cull, zleng colour bytes), and the 768-byte palette (6-bit) at the file's end. z runs DOWN."""
import io
import os
import struct
import sys

HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
VOX = os.path.join(HUB, "Controls", "voxels")
SPR = os.path.join(HUB, "Controls", "sprites")

# the palette: index -> (r, g, b) 0..255. 0 is never used (KVX tools treat 255 as empty; we stay clear of both)
PAL = {
    1: (110, 74, 40),    # wood
    2: (80, 52, 28),     # dark wood
    3: (214, 180, 96),   # straw
    4: (170, 136, 64),   # straw shade
    5: (200, 30, 30),    # target red
    6: (235, 235, 225),  # target white
    7: (190, 160, 110),  # sack
    8: (40, 30, 24),     # stitches
    9: (255, 208, 48),   # gold (the series' arcade gold, C_GOLD)
    10: (196, 140, 20),  # gold shade
    11: (255, 244, 160), # gold shine
    12: (60, 60, 64),    # iron foot
}


def dummy():
    """the target dummy: x 16, y 16, z 56 (z 0 the top)"""
    X, Y, Z = 16, 16, 56
    v = {}
    cx, cy = 7.5, 7.5
    for x in range(X):
        for y in range(Y):
            r = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            for zz in range(Z):          # zz: height from the floor
                c = 0
                if zz < 3 and r <= 7.5:
                    c = 12                                   # the round iron foot
                elif zz < 24 and r <= 1.6:
                    c = 1 if (zz // 4) % 2 else 2            # the post
                elif 24 <= zz < 44 and r <= 6.0 - (0 if zz < 40 else (zz - 39) * 0.8):
                    c = 3 if (x + zz) % 5 else 4             # the straw body
                    if (y <= 3 or y >= 12) and 27 <= zz <= 41:  # the target on its chest and its back (either way round it reads)
                        tr = ((x - cx) ** 2 + (zz - 34) ** 2) ** 0.5
                        if tr <= 6.5:
                            c = 5 if int(tr) % 3 != 1 else 6
                elif 44 <= zz < 54 and ((x - cx) ** 2 + (y - cy) ** 2 + ((zz - 49) * 1.1) ** 2) ** 0.5 <= 5.2:
                    c = 7                                    # the sack head
                    if (y <= 4 or y >= 11) and zz in (49, 50) and x in (5, 10):
                        c = 8                                # stitched eyes
                    if (y <= 4 or y >= 11) and zz == 46 and 5 <= x <= 10:
                        c = 8                                # stitched mouth
                elif 30 <= zz < 33 and abs(y - cy) <= 1 and (x <= 1 or x >= 14):
                    c = 1                                    # the cross-bar arms
                if c:
                    v[(x, y, Z - 1 - zz)] = c
    return X, Y, Z, v


def coin():
    """the coin, on edge: x 16 across, y 3 thick, z 16 tall"""
    X, Y, Z = 16, 3, 16
    v = {}
    c0 = 7.5
    star = set()
    import math
    for i in range(5):
        for t in range(0, 6):
            a = math.radians(-90 + i * 72)
            star.add((round(c0 + math.cos(a) * t * 0.9), round(c0 + math.sin(a) * t * 0.9)))
    for x in range(X):
        for zz in range(Z):
            r = ((x - c0) ** 2 + (zz - c0) ** 2) ** 0.5
            if r > 7.6:
                continue
            for y in range(Y):
                c = 9
                if r > 6.4:
                    c = 10 if y != 1 else 9                  # the rim
                elif y != 1 and (x, zz) in star:
                    c = 11                                   # the star, both faces
                elif y != 1 and (x + zz) % 7 == 0:
                    c = 10
                v[(x, y, Z - 1 - zz)] = c
    return X, Y, Z, v


# THE BUTTONS' LETTERS: 5 x 7, "#" a pixel
GLYPH = {
    "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "G": [".####", "#....", "#....", "#.###", "#...#", "#...#", ".###."],
}
# word, plate colour, its shade (the rim)
BUTTONS = [("BEGIN", (40, 170, 60), (18, 90, 30)), ("REPEAT", (220, 160, 30), (120, 84, 10))]
# frames no longer drawn (2026-12-14b: YES / NO / REPEAT / SKIP were A-D, lit E-H): removed from disk when writing
GONE = ["RQBT%s0.png" % f for f in "EFGH"]
BW, BH = 42, 17     # the plate, pixels (the actor's Scale makes it 67 x 27 map units)


def button(word, col, shade, lit):
    """an arcade plate: a dark rim, a light top edge, the word in white with a dark drop shadow, centred"""
    from PIL import Image
    im = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    p = im.load()
    face = tuple(min(255, c + 70) for c in col) if lit else col
    for x in range(BW):
        for y in range(BH):
            edge = x == 0 or y == 0 or x == BW - 1 or y == BH - 1
            corner = (x in (0, BW - 1)) and (y in (0, BH - 1))
            if corner:
                continue
            if edge:
                p[x, y] = shade + (255,)
            elif y == 1:
                p[x, y] = tuple(min(255, c + 60) for c in face) + (255,)
            elif y == BH - 2:
                p[x, y] = tuple(c * 3 // 4 for c in face) + (255,)
            else:
                p[x, y] = face + (255,)
    tw = len(word) * 6 - 1
    x0, y0 = (BW - tw) // 2, (BH - 7) // 2
    for i, ch in enumerate(word):
        for gy, row in enumerate(GLYPH[ch]):
            for gx, c in enumerate(row):
                if c != "#":
                    continue
                X, Y = x0 + i * 6 + gx, y0 + gy
                if X + 1 < BW - 1 and Y + 1 < BH - 1:
                    p[X + 1, Y + 1] = shade + (255,)
    for i, ch in enumerate(word):
        for gy, row in enumerate(GLYPH[ch]):
            for gx, c in enumerate(row):
                if c == "#":
                    p[x0 + i * 6 + gx, y0 + gy] = (255, 255, 255, 255)
    return im


def png_image(im, xoff, yoff):
    from PIL.PngImagePlugin import PngInfo
    info = PngInfo()
    info.add(b"grAb", struct.pack(">ii", xoff, yoff))
    out = io.BytesIO()
    im.save(out, "PNG", pnginfo=info)
    return out.getvalue()


def kvx(X, Y, Z, v, zpivot=None):
    cols = []
    for x in range(X):
        col = []
        for y in range(Y):
            data = b""
            z = 0
            while z < Z:
                if (x, y, z) not in v:
                    z += 1
                    continue
                z0 = z
                while z < Z and (x, y, z) in v and z - z0 < 255:
                    z += 1
                data += bytes([z0, z - z0, 63]) + bytes(v[(x, y, zz)] for zz in range(z0, z))
            col.append(data)
        cols.append(col)
    head = 4 * (X + 1) + 2 * X * (Y + 1)
    xoff, xyoff, body = [], b"", b""
    off = head
    for x in range(X):
        xoff.append(off)
        o = 0
        for y in range(Y):
            xyoff += struct.pack("<H", o)
            o += len(cols[x][y])
        xyoff += struct.pack("<H", o)
        body += b"".join(cols[x])
        off += o
    xoff.append(off)
    mip = struct.pack("<6i", X, Y, Z, int(X / 2.0 * 256), int(Y / 2.0 * 256), int((Z if zpivot is None else zpivot) * 256))
    mip += b"".join(struct.pack("<i", o) for o in xoff) + xyoff + body
    pal = b"".join(bytes(c // 4 for c in PAL.get(i, (0, 0, 0))) for i in range(256))
    return struct.pack("<i", len(mip)) + mip + pal


def png(X, Y, Z, v, xoff, yoff):
    """the voxel seen from the front (-y), nearest voxel wins; PNG with a grAb chunk (the sprite's offsets)"""
    from PIL import Image
    from PIL.PngImagePlugin import PngInfo
    im = Image.new("RGBA", (X, Z), (0, 0, 0, 0))
    for x in range(X):
        for z in range(Z):
            for y in range(Y):
                if (x, y, z) in v:
                    r, g, b = PAL[v[(x, y, z)]]
                    im.putpixel((x, z), (r, g, b, 255))
                    break
    info = PngInfo()
    info.add(b"grAb", struct.pack(">ii", xoff, yoff))
    out = io.BytesIO()
    im.save(out, "PNG", pnginfo=info)
    return out.getvalue()


def files():
    out = {}
    X, Y, Z, v = dummy()
    out[os.path.join(VOX, "rqctdumy.kvx")] = kvx(X, Y, Z, v)
    out[os.path.join(SPR, "RQDUA0.png")] = png(X, Y, Z, v, X // 2, Z - 1)
    X, Y, Z, v = coin()
    out[os.path.join(VOX, "rqctcoin.kvx")] = kvx(X, Y, Z, v, zpivot=Z / 2.0)
    out[os.path.join(SPR, "RQCNA0.png")] = png(X, Y, Z, v, X // 2, Z // 2)
    # the answer buttons: frames A, B, lit C, D; the origin at the plate's foot, in the middle
    for lit in (0, 1):
        for i, (word, col, shade) in enumerate(BUTTONS):
            fr = "ABCD"[lit * len(BUTTONS) + i]
            out[os.path.join(SPR, "RQBT%s0.png" % fr)] = png_image(button(word, col, shade, lit), BW // 2, BH - 1)
    return out


def main():
    out = files()
    gone = [os.path.join(SPR, g) for g in GONE if os.path.exists(os.path.join(SPR, g))]
    if "--check" in sys.argv:
        bad = [p for p, d in out.items() if not os.path.exists(p) or open(p, "rb").read() != d] + gone
        print("props are %s" % ("current" if not bad else "STALE: " + ", ".join(os.path.relpath(p, HUB) for p in bad)))
        sys.exit(1 if bad else 0)
    for p, d in out.items():
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "wb").write(d)
        print("wrote %s (%d bytes)" % (os.path.relpath(p, HUB), len(d)))
    for p in gone:
        os.remove(p)
        print("removed %s (no longer drawn)" % os.path.relpath(p, HUB))


if __name__ == "__main__":
    main()
