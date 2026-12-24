#!/usr/bin/env python3
"""take_screen.py: the box with the screen that shows what Rip sees (zscript/rsqco/wristcam.zs).

It is RSQ Gadgets' own Motion Scanner (Gadgets/models/rsqga/fg_scanner.md3, its skin fg_scanner.png): its box alone. The grille over it and
the handle under it are left out, and in front of its glass goes one flat pane, mapped 0 to 1, for the camera's picture.
Nothing is drawn or painted here. Writes models/rsqco/wrist/screen.md3 and copies the skin.

  python3 tools/take_screen.py
"""
import os, shutil, struct
HERE = os.path.dirname(os.path.abspath(__file__)); COMP = os.path.dirname(HERE)
SRC = os.path.join(COMP, "..", "Gadgets", "models", "rsqga")
LO, HI = 5.9, 15.05                       # the box, up the scanner (its own units)
PANE = (0.95, -5.35, 5.77, 9.80, 13.38)   # x, y from, y to, z from, z to: over the glass, in front of its lines
MID = (0.0, 0.2, 10.5)                    # what becomes the model's own middle

d = open(os.path.join(SRC, "fg_scanner.md3"), "rb").read()
o = struct.unpack("<i", d[100:104])[0]; h = struct.unpack("<4s64s10i", d[o:o + 108])
nv, nt, otri, osh, ost, ox = h[5], h[6], h[7], h[8], h[9], h[10]
P = [struct.unpack("<hhhH", d[o + ox + 8 * k:o + ox + 8 * k + 8]) for k in range(nv)]
U = [struct.unpack("<ff", d[o + ost + 8 * k:o + ost + 8 * k + 8]) for k in range(nv)]
T = [struct.unpack("<iii", d[o + otri + 12 * k:o + otri + 12 * k + 12]) for k in range(nt)]
T = [t for t in T if all(LO * 64 <= P[v][2] <= HI * 64 for v in t)]
used = sorted({v for t in T for v in t}); at = {v: i for i, v in enumerate(used)}
body = ([(P[v][0] / 64 - MID[0], P[v][1] / 64 - MID[1], P[v][2] / 64 - MID[2], P[v][3]) for v in used], [U[v] for v in used], [tuple(at[v] for v in t) for t in T])
x, y0, y1, z0, z1 = PANE
q = [(x - MID[0], y - MID[1], z - MID[2], 0x4000 >> 0 & 0) for y, z in ((y0, z1), (y1, z1), (y1, z0), (y0, z0))]
N = 64 | (0 << 8)                          # md3's normal for +x: 90 degrees down from the pole, none round
q = [(a, b, c, N) for a, b, c, _ in q]
# seen from the front (from +x) the picture's right is +y; both faces of it, so that no winding can hide it
pane = (q, [(0, 0), (1, 0), (1, 1), (0, 1)], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)])

def surface(name, skin, s):
    V, uv, tri = s
    ot = 108; sh = ot + 12 * len(tri); st = sh + 68; xy = st + 8 * len(V); end = xy + 8 * len(V)
    b = struct.pack("<4s64s10i", b"IDP3", name, 0, 1, 1, len(V), len(tri), ot, sh, st, xy, end)
    b += b"".join(struct.pack("<iii", *t) for t in tri) + struct.pack("<64si", skin, 0)
    b += b"".join(struct.pack("<ff", *w) for w in uv)
    return b + b"".join(struct.pack("<hhhH", round(a * 64), round(c * 64), round(e * 64), n) for a, c, e, n in V)

S = surface(b"box", b"screen.png", body) + surface(b"pane", b"screen.png", pane)
frame = struct.pack("<10f16s", -4, -8, -5, 4, 8, 5, 0, 0, 0, 10, b"f")
head = 108 + len(frame)
out = struct.pack("<4si64s9i", b"IDP3", 15, b"screen", 0, 1, 0, 2, 0, 108, head, head, head + len(S)) + frame + S
dst = os.path.join(COMP, "models", "rsqco", "wrist"); os.makedirs(dst, exist_ok=True)
open(os.path.join(dst, "screen.md3"), "wb").write(out)
shutil.copyfile(os.path.join(SRC, "fg_scanner.png"), os.path.join(dst, "screen.png"))
print("screen.md3: %d triangles of %d, %d bytes" % (len(T) + 4, nt, len(out)))
