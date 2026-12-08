#!/usr/bin/env python3
"""RS_ModelLooksDemo asset generator: procedural MD3 models, skins and a test map.

Everything here is made from code (no game assets). The Doom palette is read from the IWAD
only to index the paletted skins (PLAYPAL is not copied into the pk3).

  python3 -I gen.py <pk3 source dir> <iwad>
"""
import math, os, random, struct, sys
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1]
IWAD = sys.argv[2]
# Winding: True = triangles are counter-clockwise seen from OUTSIDE (right-handed, z up).
# Calibrated on the rig (see README "winding"): flip here if the base models vanish with ForceCullBackFaces.
CCW_OUTSIDE = os.environ.get("RS_CCW", "0") == "1"   # rig run t1: GZDoom treats the other winding as front
os.makedirs(f"{OUT}/models", exist_ok=True)
os.makedirs(f"{OUT}/maps", exist_ok=True)

# ---------------------------------------------------------------- palette
def read_playpal(path):
    f = open(path, 'rb').read()
    n, off = struct.unpack('<ii', f[4:12])
    for i in range(n):
        o, s, name = struct.unpack('<ii8s', f[off + 16 * i:off + 16 * i + 16])
        if name.rstrip(b'\0') == b'PLAYPAL':
            p = f[o:o + 768]
            return [tuple(p[3 * k:3 * k + 3]) for k in range(256)]
    raise SystemExit("no PLAYPAL")
PAL = read_playpal(IWAD)
GREEN = list(range(112, 128))   # the ramp the TRNSLATE ranges remap
def nearest(rgb, exclude=range(112, 128)):
    best, bi = 1e9, 0
    for i, c in enumerate(PAL):
        if i in exclude: continue
        d = sum((a - b) ** 2 for a, b in zip(c, rgb))
        if d < best: best, bi = d, i
    return bi

# ---------------------------------------------------------------- mesh
class Mesh:
    def __init__(s): s.v = []; s.uv = []; s.t = []
    def add(s, other):
        b = len(s.v); s.v += other.v; s.uv += other.uv; s.t += [(a + b, c + b, d + b) for a, c, d in other.t]; return s
    def xform(s, fn): s.v = [fn(p) for p in s.v]; return s

def rot_x(a):
    c, si = math.cos(a), math.sin(a)
    return lambda p: (p[0], p[1] * c - p[2] * si, p[1] * si + p[2] * c)
def rot_y(a):
    c, si = math.cos(a), math.sin(a)
    return lambda p: (p[0] * c + p[2] * si, p[1], -p[0] * si + p[2] * c)
def rot_z(a):
    c, si = math.cos(a), math.sin(a)
    return lambda p: (p[0] * c - p[1] * si, p[0] * si + p[1] * c, p[2])
def move(dx, dy, dz): return lambda p: (p[0] + dx, p[1] + dy, p[2] + dz)

def revolve(profile, seg, u0, u1, v0, v1, az0=0.0):
    """profile: [(r, z)] from bottom to top, revolved about z. Outward CCW faces."""
    m = Mesh(); n = len(profile)
    for j, (r, z) in enumerate(profile):
        for i in range(seg + 1):
            a = az0 + 2 * math.pi * i / seg
            m.v.append((r * math.cos(a), r * math.sin(a), z))
            m.uv.append((u0 + (u1 - u0) * i / seg, v1 - (v1 - v0) * j / (n - 1)))
    for j in range(n - 1):
        for i in range(seg):
            a = j * (seg + 1) + i; b = a + 1; c = a + seg + 1; d = c + 1
            # quad a(bottom,i) b(bottom,i+1) d(top,i+1) c(top,i): CCW from outside
            for tri in ((a, b, d), (a, d, c)):
                P = [m.v[k] for k in tri]
                if P[0] == P[1] or P[1] == P[2] or P[0] == P[2]: continue
                m.t.append(tri)
    return m

def box(x0, x1, y0, y1, z0, z1, uvr):
    """Six flat faces, each mapped to uv rect uvr=(u0,v0,u1,v1). CCW outside."""
    m = Mesh(); u0, v0, u1, v1 = uvr
    faces = [  # corners listed CCW seen from outside
        [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],  # +x
        [(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)],  # -x
        [(x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)],  # +y
        [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)],  # -y
        [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)],  # +z
        [(x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0)],  # -z
    ]
    for f in faces:
        b = len(m.v); m.v += f
        m.uv += [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
        m.t += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    return m

def flat(m):
    """Unweld: every triangle gets its own vertices (faceted normals)."""
    o = Mesh()
    for tri in m.t:
        b = len(o.v)
        for k in tri: o.v.append(m.v[k]); o.uv.append(m.uv[k])
        o.t.append((b, b + 1, b + 2))
    return o

def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def norm(a):
    l = math.sqrt(sum(x * x for x in a)) or 1.0
    return tuple(x / l for x in a)

def normals(m, smooth=True):
    """Per-vertex normals. smooth: averaged over vertices sharing a position (welded)."""
    acc = [[0, 0, 0] for _ in m.v]
    key = lambda p: (round(p[0], 3), round(p[1], 3), round(p[2], 3))
    groups = {}
    for i, p in enumerate(m.v): groups.setdefault(key(p), []).append(i)
    for a, b, c in m.t:
        fn = cross(sub(m.v[b], m.v[a]), sub(m.v[c], m.v[a]))
        for k in (a, b, c):
            ks = groups[key(m.v[k])] if smooth else [k]
            for kk in ks:
                for j in range(3): acc[kk][j] += fn[j]
    return [norm(a) for a in acc]

def hull(m, d, flip=True, wobble=None):
    """Inverted hull: push each vertex out along its welded normal by d, reverse winding."""
    n = normals(m, smooth=True)
    h = Mesh(); h.uv = list(m.uv)
    for i, (p, q) in enumerate(zip(m.v, n)):
        dd = d if wobble is None else d * wobble(p)
        h.v.append((p[0] + q[0] * dd, p[1] + q[1] * dd, p[2] + q[2] * dd))
    h.t = [(a, c, b) for a, b, c in m.t] if flip else list(m.t)
    return h

# ---------------------------------------------------------------- MD3 writer
def enc_normal(n):
    x, y, z = n
    lng = int(round(math.acos(max(-1, min(1, z))) * 128 / math.pi)) & 255
    lat = int(round(math.atan2(y, x) * 128 / math.pi)) & 255
    return (lat << 8) | lng

def write_md3(path, surfaces, smooth=True):
    """surfaces: [(name, [frame Mesh, ...])] all frames share topology/uv."""
    if not CCW_OUTSIDE:  # flip copies only: the caller still builds hulls from these meshes
        fl = []
        for name, frames in surfaces:
            nf = []
            for f in frames:
                g = Mesh(); g.v = f.v; g.uv = f.uv; g.t = [(a, c, b) for a, b, c in f.t]; nf.append(g)
            fl.append((name, nf))
        surfaces = fl
    nframes = len(surfaces[0][1])
    surf_blobs = []
    for name, frames in surfaces:
        m0 = frames[0]; nv = len(m0.v); nt = len(m0.t)
        hdr = 108; ofs_tri = hdr; ofs_sh = ofs_tri + 12 * nt; ofs_st = ofs_sh + 68
        ofs_xyz = ofs_st + 8 * nv; ofs_end = ofs_xyz + 8 * nv * nframes
        b = bytearray()
        b += struct.pack('<4s64siiiiiiiiii', b'IDP3', name.encode(), 0, nframes, 1, nv, nt,
                         ofs_tri, ofs_sh, ofs_st, ofs_xyz, ofs_end)
        for a, c, d in m0.t: b += struct.pack('<iii', a, c, d)
        b += struct.pack('<64si', (name + ".png").encode(), 0)
        for s, t in m0.uv: b += struct.pack('<ff', s, t)
        for f in frames:
            ns = normals(f, smooth)
            if not CCW_OUTSIDE: ns = [(-a, -b, -c) for a, b, c in ns]  # normals stay outward
            for p, q in zip(f.v, ns):
                b += struct.pack('<hhhH', *[max(-32768, min(32767, int(round(c * 64)))) for c in p], enc_normal(q))
        assert len(b) == ofs_end
        surf_blobs.append(bytes(b))
    frames_blob = bytearray()
    for fi in range(nframes):
        pts = [p for _, fr in surfaces for p in fr[fi].v]
        mn = [min(p[k] for p in pts) for k in range(3)]; mx = [max(p[k] for p in pts) for k in range(3)]
        rad = max(math.sqrt(sum(c * c for c in p)) for p in pts)
        frames_blob += struct.pack('<3f3f3ff16s', *mn, *mx, 0, 0, 0, rad, f"f{fi}".encode())
    ofs_frames = 108; ofs_tags = ofs_frames + len(frames_blob); ofs_surf = ofs_tags
    ofs_eof = ofs_surf + sum(len(s) for s in surf_blobs)
    out = struct.pack('<4si64s9i', b'IDP3', 15, os.path.basename(path).encode(), 0, nframes, 0,
                      len(surfaces), 0, ofs_frames, ofs_tags, ofs_surf, ofs_eof)
    out += bytes(frames_blob) + b''.join(surf_blobs)
    open(path, 'wb').write(out)

# ---------------------------------------------------------------- models
R, H = 15.0, 50.0
def blob_mesh():
    prof = []
    for k in range(5):  # bottom hemisphere, pole first
        ph = -math.pi / 2 + k * math.pi / 8
        prof.append((R * math.cos(ph), R + R * math.sin(ph)))
    for k in range(1, 5):  # belly bulge
        z = R + (H - 2 * R) * k / 4
        prof.append((R * (1 + 0.08 * math.sin(math.pi * k / 4)), z))
    for k in range(1, 5):
        ph = k * math.pi / 8
        prof.append((R * math.cos(ph) * (0.92 + 0.08 * math.cos(ph)), H - R + R * math.sin(ph)))
    # body: u covers full turn, front (+x) at u=0.5 -> start azimuth at pi
    body = revolve(prof, 20, 0.0, 1.0, 0.01, 0.73, az0=math.pi)  # keep off the atlas edge
    m = Mesh().add(body)
    for side in (1, -1):  # eyes: spheres revolved about x so the pole (pupil) points forward
        eprof = [(0.0, -4.5)] + [(4.5 * math.sin(math.pi * k / 6), -4.5 * math.cos(math.pi * k / 6)) for k in range(1, 6)] + [(0.0, 4.5)]
        eye = revolve(eprof, 10, 0.01, 0.24, 0.77, 0.99)
        eye.xform(rot_y(math.pi / 2)).xform(move(R * 1.0, side * 6.0, 37.0))  # profile +z -> +x: front pole = pupil
        m.add(eye)
    for side in (1, -1):  # horns
        hprof = [(3.2, 0.0), (2.2, 5.0), (1.0, 10.0), (0.0, 14.0)]
        horn = revolve(hprof, 8, 0.26, 0.49, 0.77, 0.99)
        horn.xform(rot_x(-side * 0.5)).xform(move(-1.0, side * 7.0, H - 4.0))
        m.add(horn)
    return m

def crystal_mesh():
    prof = [(0.0, 0.0), (9.0, 13.0), (9.0, 17.0), (0.0, 38.0)]
    return flat(revolve(prof, 6, 0.0, 1.0, 0.0, 1.0))

def gun_meshes():
    body = Mesh()
    body.add(box(-12, 10, -3, 3, 0, 7, (0.0, 0.0, 0.5, 0.25)))          # receiver
    body.add(box(10, 14, -2.6, 2.6, 1.5, 6.5, (0.5, 0.0, 0.625, 0.25)))  # muzzle block
    barrel = revolve([(1.8, 0.0), (1.8, 12.0)], 8, 0.5, 1.0, 0.25, 0.5)
    barrel.xform(rot_y(math.pi / 2)).xform(move(12.0, 0.0, 4.0)); body.add(barrel)
    grip = box(-9, -4, -2.2, 2.2, -10, 0, (0.0, 0.25, 0.25, 0.5)); grip.xform(lambda p: (p[0] - 0.25 * p[2], p[1], p[2]))
    body.add(grip)
    body.add(box(-13, -10, -2.4, 2.4, 1, 6, (0.25, 0.25, 0.5, 0.5)))  # stock stub
    core = Mesh()
    core.add(box(-7, 5, -3.8, 3.8, 6.5, 10.5, (0.0, 0.0, 1.0, 1.0)))   # energy cell
    fins = revolve([(2.3, 0.0), (2.3, 1.2)], 8, 0, 1, 0, 1); fins.xform(rot_y(math.pi / 2)).xform(move(16.0, 0, 4.0))
    fins2 = revolve([(2.3, 0.0), (2.3, 1.2)], 8, 0, 1, 0, 1); fins2.xform(rot_y(math.pi / 2)).xform(move(20.0, 0, 4.0))
    core.add(fins).add(fins2)
    return flat(body), flat(core)

def shard_mesh(seed):
    rnd = random.Random(seed)
    pts = [(rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)) for _ in range(4)]
    # a stretched octahedron chunk with jittered tips
    tips = [(5, 0, 0), (-4, 0, 0), (0, 3.5, 0), (0, -3, 0), (0, 0, 4), (0, 0, -3)]
    tips = [(x + p[0], y + p[1], z + p[2]) for (x, y, z), p in zip(tips, pts + pts)]
    px, nx_, py, ny, pz, nz = tips
    faces = [(px, py, pz), (py, nx_, pz), (nx_, ny, pz), (ny, px, pz), (py, px, nz), (nx_, py, nz), (ny, nx_, nz), (px, ny, nz)]
    m = Mesh()
    for k, f in enumerate(faces):
        b = len(m.v); m.v += list(f)
        u = 0.1 + 0.8 * rnd.random(); v = 0.1 + 0.55 * rnd.random()
        m.uv += [(u, v), (u + 0.08, v), (u, v + 0.08)]
        m.t.append((b, b + 1, b + 2))
    return m

def wobble_frames(m, d, n):
    frames = []
    for f in range(n):
        ph = 2 * math.pi * f / n
        wob = lambda p, ph=ph: 1.0 + 0.45 * math.sin(p[2] * 0.35 + ph) * math.cos(math.atan2(p[1], p[0]) * 3 - ph)
        frames.append(hull(m, d, flip=False, wobble=wob))
    return frames

def build_models():
    blob = blob_mesh()
    write_md3(f"{OUT}/models/rs_blob.md3", [("blob", [blob])])
    write_md3(f"{OUT}/models/rs_blob_hull.md3", [("hull", [hull(blob, 1.4)])])          # outline shell
    write_md3(f"{OUT}/models/rs_blob_aura.md3", [("aura", wobble_frames(blob, 3.0, 6))])  # pulsing shell, front faces
    cr = crystal_mesh()
    write_md3(f"{OUT}/models/rs_crystal.md3", [("crystal", [cr])], smooth=False)
    write_md3(f"{OUT}/models/rs_crystal_hull.md3", [("hull", [hull(cr, 2.2)])])
    body, core = gun_meshes()
    write_md3(f"{OUT}/models/rs_gun.md3", [("body", [body]), ("core", [core])], smooth=False)
    both = Mesh().add(body).add(core)
    write_md3(f"{OUT}/models/rs_gun_hull.md3", [("hull", [hull(both, 1.2)])])
    for i in range(3):
        write_md3(f"{OUT}/models/rs_shard{i}.md3", [("shard", [flat(shard_mesh(i))])], smooth=False)

# ---------------------------------------------------------------- skins
def noise2(w, h, seed, scale):
    rnd = random.Random(seed)
    small = Image.new('L', (max(1, w // scale), max(1, h // scale)))
    small.putdata([rnd.randint(0, 255) for _ in range(small.size[0] * small.size[1])])
    return small.resize((w, h), Image.BICUBIC)

def blob_skin_rgb(truecolor):
    """Paint the monster atlas. truecolor=False -> exact green-ramp colours; True -> smooth off-palette RGB."""
    W = 128; img = Image.new('RGB', (W, W)); px = img.load()
    nz = noise2(W, W, 7, 8).load(); fine = noise2(W, W, 11, 3).load()
    idx = [[0] * W for _ in range(W)]
    for y in range(W):
        for x in range(W):
            u, v = x / W, y / W
            if v < 0.75:  # body (v=0 top)
                h = v / 0.75
                front = math.cos((u - 0.5) * 2 * math.pi)            # 1 at the front
                shade = 0.25 + 0.5 * h - 0.25 * max(0, front) + (nz[x, y] - 128) / 400
                if abs(u - 0.5) < 0.09 and 0.42 < h < 0.47: shade = 1.2  # mouth
                k = int(max(0, min(15, shade * 15)))
                idx[y][x] = 112 + k
                if truecolor:  # continuous, deliberately between palette entries
                    t = max(0.0, min(1.0, shade))
                    g = 215 - 175 * t + (fine[x, y] - 128) / 6
                    px[x, y] = (int(35 + 45 * (1 - t)), int(g), int(70 + 60 * (1 - t) * max(0, front)))
                else:
                    px[x, y] = PAL[112 + k]
            elif u < 0.25:  # eyes: pole (front) at v=1
                e = 1.0 - (v - 0.75) / 0.25   # e=1 at the front pole (v=0.75)
                c = (10, 10, 10) if e > 0.83 else ((255, 60, 20) if e > 0.7 else (255, 235, 90))
                idx[y][x] = nearest(c); px[x, y] = PAL[idx[y][x]] if not truecolor else c
            elif u < 0.5:  # horns: bone ramp
                e = (v - 0.75) / 0.25
                c = (int(230 - 120 * (1 - e)), int(215 - 120 * (1 - e)), int(170 - 100 * (1 - e)))
                idx[y][x] = nearest(c); px[x, y] = PAL[idx[y][x]] if not truecolor else c
            else:
                idx[y][x] = 0; px[x, y] = (0, 0, 0)
    return img, idx

def save_pal(path, idx):
    W = len(idx[0]); H = len(idx)
    p = Image.new('P', (W, H)); p.putdata([idx[y][x] for y in range(H) for x in range(W)])
    flatpal = [c for rgb in PAL for c in rgb]; p.putpalette(flatpal); p.save(path)

def build_skins():
    M = f"{OUT}/models"
    _, idx = blob_skin_rgb(False); save_pal(f"{M}/blob_pal.png", idx)
    rgb, _ = blob_skin_rgb(True); rgb.save(f"{M}/blob_rgb.png")
    Image.new('RGB', (8, 8), (255, 255, 255)).save(f"{M}/flash_white.png")
    # hit-flash skin: the monster skin pushed 70% to white, so eyes/mouth still read during the flash
    fl = Image.open(f"{M}/blob_pal.png").convert('RGB').point(lambda v: int(v + (255 - v) * 0.7))
    fl.save(f"{M}/blob_flash.png")
    Image.new('RGB', (8, 8), (12, 12, 16)).save(f"{M}/hull_black.png")
    Image.new('RGB', (8, 8), (255, 140, 30)).save(f"{M}/hull_orange.png")
    Image.new('RGB', (8, 8), (60, 220, 255)).save(f"{M}/hull_cyan.png")
    Image.new('RGB', (8, 8), (255, 255, 160)).save(f"{M}/hull_gold.png")
    # aura: paletted greys with flowing bands -> coloured by translation (colourize ranges)
    W = 64; nz = noise2(W, W, 3, 6).load(); a = [[0] * W for _ in range(W)]
    for y in range(W):
        for x in range(W):
            band = 0.5 + 0.5 * math.sin(y * 0.6 + x * 0.2) * (nz[x, y] / 255)
            g = int(band * 31); a[y][x] = 111 - g  # 80 (white) .. 111 (black) grey ramp
    save_pal(f"{M}/aura_grey.png", a)
    # crystal (truecolor, never translated)
    W = 64; img = Image.new('RGB', (W, W)); p = img.load(); nz = noise2(W, W, 5, 4).load()
    for y in range(W):
        for x in range(W):
            t = y / W; s = nz[x, y] / 255
            p[x, y] = (int(40 + 80 * s), int(150 + 90 * (1 - t) * s + 20), int(220 + 35 * s))
    ImageDraw.Draw(img).line([(0, 20), (63, 30)], fill=(230, 255, 255), width=2)
    img.save(f"{M}/crystal.png")
    # dissolve steps: alpha holes by noise threshold with a hot rim (truecolor RGBA over the paletted look)
    base = Image.open(f"{M}/blob_pal.png").convert('RGB'); bp = base.load()
    dn = noise2(128, 128, 21, 6).load(); dn2 = noise2(128, 128, 22, 2).load()
    for s in range(6):
        thr = 0.12 + s * 0.16
        img = Image.new('RGBA', (128, 128)); p = img.load()
        for y in range(128):
            for x in range(128):
                n = 0.75 * dn[x, y] / 255 + 0.25 * dn2[x, y] / 255
                if n < thr: p[x, y] = (0, 0, 0, 0)
                elif n < thr + 0.07: p[x, y] = (255, 230, 120, 255)
                elif n < thr + 0.13: p[x, y] = (255, 110, 20, 255)
                else:
                    r, g, b = bp[x, y]; k = min(1.0, s * 0.12)  # char toward ember
                    p[x, y] = (int(r + (90 - r) * k), int(g + (25 - g) * k), int(b + (10 - b) * k), 255)
        img.save(f"{M}/blob_dis{s}.png")
    # gun tiers: body plating + core cell
    tiers = [((110, 115, 125), (40, 70, 140)), ((95, 120, 100), (40, 230, 90)),
             ((130, 95, 60), (255, 140, 20)), ((120, 90, 150), (255, 250, 220))]
    for i, (plate, glow) in enumerate(tiers):
        W = 64; img = Image.new('RGB', (W, W)); p = img.load(); nz = noise2(W, W, 30 + i, 4).load()
        for y in range(W):
            for x in range(W):
                s = nz[x, y] / 255; edge = (x % 32 < 2) or (y % 16 < 1)
                c = tuple(int(ch * (0.75 + 0.35 * s) * (0.6 if edge else 1)) for ch in plate)
                p[x, y] = tuple(min(255, v) for v in c)
        d = ImageDraw.Draw(img)
        for k in range(i + 1):  # tier pips on the receiver side
            d.rectangle([4 + 7 * k, 8, 8 + 7 * k, 12], fill=glow)
        img.save(f"{M}/gun_body{i + 1}.png")
        img = Image.new('RGB', (32, 32)); p = img.load()
        for y in range(32):
            for x in range(32):
                coil = 0.55 + 0.45 * math.sin(x * (0.8 + 0.3 * i))
                p[x, y] = tuple(min(255, int(ch * coil + (40 if i == 3 else 0))) for ch in glow)
        img.save(f"{M}/gun_core{i + 1}.png")

# ---------------------------------------------------------------- map (UDMF, nodes built by the engine)
def build_map():
    S = 640
    verts = [(-S, -S), (S, -S), (S, S), (-S, S)]
    tm = ['namespace = "zdoom";']
    for x, y in verts: tm.append(f'vertex {{ x = {x}.0; y = {y}.0; }}')
    for i in range(4):  # CCW vertex order with sidedef on the right (inside) -> v1 = i+1, v2 = i
        tm.append(f'linedef {{ v1 = {(i + 1) % 4}; v2 = {i}; sidefront = {i}; blocking = true; }}')
    for i in range(4): tm.append('sidedef { sector = 0; texturemiddle = "GRAY1"; }')
    tm.append('sector { heightfloor = 0; heightceiling = 320; texturefloor = "FLAT19"; textureceiling = "CEIL5_1"; lightlevel = 200; }')
    tm.append('thing { x = -200.0; y = 0.0; type = 1; angle = 0; coop = true; dm = true; single = true; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; }')
    textmap = "\n".join(tm).encode()
    lumps = [(b"MAP01", b""), (b"TEXTMAP", textmap), (b"ENDMAP", b"")]
    data = b""; dirs = []; ofs = 12
    for name, d in lumps:
        dirs.append(struct.pack('<ii8s', ofs, len(d), name)); data += d; ofs += len(d)
    open(f"{OUT}/maps/MAP01.wad", 'wb').write(struct.pack('<4sii', b'PWAD', len(lumps), ofs) + data + b"".join(dirs))

build_models(); build_skins(); build_map()
print("generated into", OUT)
