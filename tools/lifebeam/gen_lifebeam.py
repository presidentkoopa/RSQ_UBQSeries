#!/usr/bin/env python3
"""Generate RSQ Score's life crate LOOT BEAM. Procedural, deterministic, no Blender.

    python3 tools/lifebeam/gen_lifebeam.py

The look (owner 2026-12-14: "a better visual for the life crate"): a legendary drop. A solid gold column of light from
the crate up to the ceiling (or 1024 up into the sky): a bright narrow core with bands rising up it, a softer, wider glow
around it that fades toward the top, a slow pulse, and a ring on the floor that pulses outward. Four model actors, no
particles, no extra lights (Score/zscript/rsscore/lifecrate.zs drives them).

Writes (all under Score/)
  models/rsqsc/lbcore.md3        the core: 3 crossed double-sided planes, 16 segments of 64 world units; frame k-1 is a
                                 column k segments tall (segments past k folded flat onto the top), so the bands keep
                                 one spacing at any height; the actor picks the frame and fine-scales Scale.Y
  models/rsqsc/lbcore00..15.png  its skins: the hot core line + the gold body + one band a segment, each skin the band
                                 1/16 of a segment higher than the one before (the scroll: one skin a tic)
  models/rsqsc/lbglow.md3        the glow: 3 crossed double-sided planes, one segment, 0..64 (Scale.Y = height / 64)
  models/rsqsc/lbglow.png        soft and wide, fading toward the top
  models/rsqsc/lbring.md3        the floor ring: one double-sided quad, 64 each way from the centre
  models/rsqsc/lbring.png        a bright thin ring with a faint haze inside
  MODELDEF.txt                   GENERATED: edit this script, not that
  sprites/rslifebeam/*.png       1x1 transparent placeholders so the sprite names exist (never drawn)

Colors are baked into the skins (gold): the actors are additive and full-bright, so black is clear and brightness is
opacity. No CORRECTPIXELSTRETCH: model units are map units, so a column N tall meets a ceiling N above it.
MD3 stores positions at 1/64 unit in 16 bits (+-511.98), so the core is authored at a quarter height (16 a segment)
and MODELDEF scales it 4x vertically.
"""
import os, math, struct
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SCORE = os.path.normpath(os.path.join(HERE, '..', '..', 'Score'))
MDIR = os.path.join(SCORE, 'models', 'rsqsc')
SDIR = os.path.join(SCORE, 'sprites', 'rslifebeam')

SEGS = 16              # core segments (16 x 64 = 1024, the cap under sky)
SEG_AUTH = 16.0        # authored segment height; MODELDEF z scale 4 -> 64 world units (one band)
PHASES = 16            # core skins: the bands scroll one skin a tic -> 64 units in 16 tics
CORE_W = 7.0           # half-width of a core plane (world units at Scale.X 1)
GLOW_W = 20.0          # half-width of a glow plane
GLOW_H = 64.0          # authored glow height (Scale.Y = height / 64)
RING_R = 64.0          # half-size of the ring quad
PLANES = 3

CORE_SPR = ['QLB' + chr(ord('A') + p) for p in range(PHASES)]   # QLBA..QLBP: one sprite name a phase (skin)
GLOW_SPR = 'QLGW'
RING_SPR = 'QLRG'
LETTERS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'


# ---------------------------------------------------------------- MD3 writer
def pad(s, n):
    b = s.encode('ascii')[:n - 1]
    return b + b'\0' * (n - len(b))


def write_md3(path, name, frames, uvs, tris, skin_name):
    nf, nv, nt = len(frames), len(frames[0]), len(tris)
    s_hdr = 4 + 64 + 4 * 10
    ofs_shaders = s_hdr
    ofs_tris = ofs_shaders + 68
    ofs_st = ofs_tris + nt * 12
    ofs_xyz = ofs_st + nv * 8
    ofs_send = ofs_xyz + nf * nv * 8
    surf = bytearray()
    surf += b'IDP3' + pad(name, 64)
    surf += struct.pack('<10i', 0, nf, 1, nv, nt, ofs_tris, ofs_shaders, ofs_st, ofs_xyz, ofs_send)
    surf += pad(skin_name, 64) + struct.pack('<i', 0)
    for t in tris: surf += struct.pack('<3i', *t)
    for (s, t) in uvs: surf += struct.pack('<2f', s, t)
    for fv in frames:
        for p in fv:
            q = [int(round(c * 64)) for c in p]
            assert all(-32768 <= c <= 32767 for c in q), 'vertex out of MD3 range'
            surf += struct.pack('<3hH', q[0], q[1], q[2], 0)   # full-bright: normals unused
    assert len(surf) == ofs_send
    fr = bytearray()
    for i, fv in enumerate(frames):
        mn = [min(p[k] for p in fv) for k in range(3)]
        mx = [max(p[k] for p in fv) for k in range(3)]
        rad = max(math.sqrt(p[0] ** 2 + p[1] ** 2 + p[2] ** 2) for p in fv)
        fr += struct.pack('<3f3f3ff', *mn, *mx, 0, 0, 0, rad) + pad('f%d' % i, 16)
    hdr_len = 4 + 4 + 64 + 4 * 9
    ofs_frames = hdr_len
    ofs_surf = ofs_frames + len(fr)
    ofs_end = ofs_surf + len(surf)
    out = bytearray()
    out += b'IDP3' + struct.pack('<i', 15) + pad(name, 64)
    out += struct.pack('<9i', 0, nf, 0, 1, 0, ofs_frames, ofs_surf, ofs_surf, ofs_end)
    out += fr + surf
    with open(path, 'wb') as f: f.write(out)
    return len(out)


# ---------------------------------------------------------------- meshes
def crossed_planes(width, zs, vs):
    """PLANES vertical planes about +Z, each a strip of rows at heights zs with texture V vs; U 0..1 across the width.
    Both windings, so they show from either side whatever the renderer culls. Returns (verts per zs-list, uvs, tris)."""
    uvs, tris, layout = [], [], []
    for k in range(PLANES):
        a = math.pi * k / PLANES
        dx, dy = math.cos(a) * width, math.sin(a) * width
        base = len(uvs)
        for r, v in enumerate(vs):
            layout.append((-dx, -dy, r)); uvs.append((0.0, v))
            layout.append((dx, dy, r)); uvs.append((1.0, v))
        for r in range(len(vs) - 1):
            a0, a1 = base + 2 * r, base + 2 * r + 1
            b0, b1 = a0 + 2, a1 + 2
            tris += [(a0, a1, b1), (a0, b1, b0), (a0, b1, a1), (a0, b0, b1)]
    def place(zlist):
        return [(x, y, zlist[r]) for (x, y, r) in layout]
    return place, uvs, tris


def core_model():
    vs = [float(i) for i in range(SEGS + 1)]                   # one band period a segment
    place, uvs, tris = crossed_planes(CORE_W, None, vs)
    frames = []
    for k in range(1, SEGS + 1):                               # frame k-1: k segments tall
        frames.append(place([SEG_AUTH * min(i, k) for i in range(SEGS + 1)]))
    return frames, uvs, tris


def glow_model():
    eps = 0.5 / 64
    place, uvs, tris = crossed_planes(GLOW_W, None, [eps, 0.5, 1 - eps])
    return [place([0.0, GLOW_H * 0.5, GLOW_H])], uvs, tris


def ring_model():
    r = RING_R
    verts = [(-r, -r, 0.0), (r, -r, 0.0), (r, r, 0.0), (-r, r, 0.0)]
    uvs = [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)]
    tris = [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)]
    return [verts], uvs, tris


# ---------------------------------------------------------------- skins
HOT = (255, 246, 205)     # the core line: near-white gold
GOLD = (255, 196, 60)     # Score's gold (TEXTCOLO RSScore_Gold #FFD030), a touch warmer
EMBER = (255, 150, 28)    # the glow


def clamp8(x): return max(0, min(255, int(round(x))))


def mix(*terms):
    r = g = b = 0.0
    for (c, k) in terms:
        r += c[0] * k; g += c[1] * k; b += c[2] * k
    return (clamp8(r), clamp8(g), clamp8(b), 255)


def core_skin(phase):
    W, H = 32, 64
    img = Image.new('RGBA', (W, H))
    px = img.load()
    for y in range(H):
        v = (y + 0.5) / H
        # one band a period: a soft peak with a long tail below it (rising light), rising with the phase
        f = (v - phase / PHASES) % 1.0
        band = (0.5 + 0.5 * math.cos(2 * math.pi * f)) ** 6
        for x in range(W):
            u = (x + 0.5) / W
            s = (u - 0.5) * 2.0                                # -1..1 across the plane (CORE_W each side)
            hot = math.exp(-(s / 0.24) ** 2)                   # ~1.7 units: the hot line
            body = math.exp(-(s / 0.55) ** 2)                  # ~3.9 units: the solid gold column
            wide = math.exp(-(s / 0.85) ** 2)                  # the bands flare wider than the body
            win = (1.0 - s * s) ** 2                           # 0 at the plane's edges: no hard rim
            px[x, y] = mix((HOT, 0.55 * hot), (GOLD, 0.30 * body * win), (GOLD, 0.70 * band * wide * win))
    return img


def glow_skin():
    W, H = 32, 64
    img = Image.new('RGBA', (W, H))
    px = img.load()
    for y in range(H):
        v = (y + 0.5) / H                                       # 0 at the crate, 1 at the top
        fade = 0.22 + 0.78 * (1.0 - v) ** 1.6
        for x in range(W):
            s = ((x + 0.5) / W - 0.5) * 2.0
            bell = math.exp(-(s / 0.5) ** 2) - math.exp(-4.0)  # 0 at the plane's edges
            px[x, y] = mix((EMBER, 0.60 * fade * max(0.0, bell)))
    return img


def ring_skin():
    N = 128
    img = Image.new('RGBA', (N, N))
    px = img.load()
    for y in range(N):
        for x in range(N):
            dx = (x + 0.5) / N * 2 - 1
            dy = (y + 0.5) / N * 2 - 1
            r = math.sqrt(dx * dx + dy * dy)
            ring = math.exp(-((r - 0.86) / 0.05) ** 2)
            trail = math.exp(-((r - 0.74) / 0.14) ** 2) * (1.0 if r < 0.86 else 0.0)
            haze = 0.10 * max(0.0, 1.0 - r / 0.86) if r < 0.86 else 0.0
            k = ring + 0.25 * trail + haze
            if r > 0.98: k = 0.0
            px[x, y] = mix((HOT, 0.35 * ring), (GOLD, 0.8 * k))
    return img


# ---------------------------------------------------------------- main
def main():
    os.makedirs(MDIR, exist_ok=True); os.makedirs(SDIR, exist_ok=True)
    for f in os.listdir(SDIR): os.remove(os.path.join(SDIR, f))

    fr, uv, tr = core_model()
    n = write_md3(os.path.join(MDIR, 'lbcore.md3'), 'lbcore', fr, uv, tr, 'lbcore00.png')
    print('lbcore.md3  %d frames %d verts %d tris %d bytes' % (len(fr), len(fr[0]), len(tr), n))
    for p in range(PHASES):
        core_skin(p).save(os.path.join(MDIR, 'lbcore%02d.png' % p), optimize=True)
    fr, uv, tr = glow_model()
    write_md3(os.path.join(MDIR, 'lbglow.md3'), 'lbglow', fr, uv, tr, 'lbglow.png')
    glow_skin().save(os.path.join(MDIR, 'lbglow.png'), optimize=True)
    fr, uv, tr = ring_model()
    write_md3(os.path.join(MDIR, 'lbring.md3'), 'lbring', fr, uv, tr, 'lbring.png')
    ring_skin().save(os.path.join(MDIR, 'lbring.png'), optimize=True)

    blank = Image.new('RGBA', (1, 1), (0, 0, 0, 0))
    for s in CORE_SPR + [GLOW_SPR, RING_SPR]:
        blank.save(os.path.join(SDIR, s + 'A0.png'))

    L = ['// RSQ Score -- the life crate\'s loot beam. GENERATED by tools/lifebeam/gen_lifebeam.py: edit that, not this.',
         '// The core: one sprite name a skin (QLBA..QLBP: the bands scrolled 1/16 further each), one frame letter a height',
         '// (A..P = 1..16 segments of 64). zscript/rsscore/lifecrate.zs sets sprite and frame every tic.',
         '']
    for p, s in enumerate(CORE_SPR):
        L += ['Model RSQ_ScoreLifeBeam', '{', '\tPath "models/rsqsc"', '\tModel 0 "lbcore.md3"',
              '\tSkin 0 "lbcore%02d.png"' % p, '\tScale 1.0 1.0 %.1f' % (64.0 / SEG_AUTH)]
        L += ['\tFrameIndex %s %s 0 %d' % (s, LETTERS[k], k) for k in range(SEGS)]
        L += ['}', '']
    L += ['// the glow: Scale.Y = height / %d' % int(GLOW_H),
          'Model RSQ_ScoreLifeBeam', '{', '\tPath "models/rsqsc"', '\tModel 0 "lbglow.md3"', '\tSkin 0 "lbglow.png"',
          '\tScale 1.0 1.0 1.0', '\tFrameIndex %s A 0 0' % GLOW_SPR, '}', '',
          '// the floor ring: Scale.X = radius / %d' % int(RING_R),
          'Model RSQ_ScoreLifeBeam', '{', '\tPath "models/rsqsc"', '\tModel 0 "lbring.md3"', '\tSkin 0 "lbring.png"',
          '\tScale 1.0 1.0 1.0', '\tFrameIndex %s A 0 0' % RING_SPR, '}', '']
    with open(os.path.join(SCORE, 'MODELDEF.txt'), 'w', newline='\n') as f: f.write('\n'.join(L))
    print('MODELDEF.txt, %d skins, %d placeholder sprites' % (PHASES + 2, len(CORE_SPR) + 2))


if __name__ == '__main__':
    main()
