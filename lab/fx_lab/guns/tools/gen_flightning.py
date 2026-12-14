#!/usr/bin/env python3
"""RSQ FX Lab: Guns -- FORCE LIGHTNING (NEW LOOK): the art, the mesh and its MODELDEF. Deterministic, no Blender.

    python3 lab/fx_lab/guns/tools/gen_flightning.py [--sheet out.png]

The owner's animation (source/force_lightning/Force Lightning_00001..00046.png: 46 frames, 482x1080, a looping spray of
forking blue-violet lightning, narrow at the top) is run through the FX Lab's pixelize step (lab/fx_lab/STYLE.md,
lab/fx_lab/pixelize.py): every second frame (23 drawings, each held 2 tics in the game), the strokes thickened a little
so the forks survive the cut, downsampled to 64 x 139, quantized to a 6-step violet ramp (deep purple -> violet ->
blue-violet -> pale lavender -> near-white), hard alpha cut.

Writes (under lab/fx_lab/guns/)
  models/rsqfxg/flight/flspray.md3   3 crossed double-sided planes round +Z, 0..128 long, 59 wide (the frames' aspect);
                                     Z = 0 is the frames' top (the narrow end: the fingers). Scale.Y = length / 128,
                                     Scale.X = width / 59, laid along the cast with angle and pitch (UBQS_LightningBeam's
                                     convention: pitch = 90 - elevation; no roll: roll turns about the mesh's X)
  models/rsqfxg/flight/fl00..fl22.png its skins, one per drawing
  MODELDEF.txt                       GENERATED: RSQFXG_FLSpray, sprite XGFL, frame A..W = skin fl00..fl22
  sprites/rsqfxg/XGFL?0.png          1x1 transparent placeholders so the frames exist (never drawn: the model is)
  sprites/rsqfxg/XGFA A-F            the arcs crawling over the target: RS Combat FX RSL2 G-L, violet
  sprites/rsqfxg/XGFB A-H            the crackle at the hit point: RSL0 A-H, violet
  sprites/rsqfxg/XGFS A-G            the sparks at the hit point: RSS3 A-G, violet
  sprites/rsqfxg/XGFH A-D            the fingers' glow: RST1 A, violet, shrinking and eroding
"""
import os, sys, glob, math, struct
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.normpath(os.path.join(HERE, '..'))
HUB = os.path.normpath(os.path.join(GUNS, '..', '..', '..'))
sys.path.insert(0, os.path.normpath(os.path.join(GUNS, '..')))
sys.path.insert(0, HERE)
import pixelize as PX
from gen_art import crop, erode, put, src   # the pack's own helpers (gen_art writes nothing on import)

SRC = os.path.join(GUNS, 'source', 'force_lightning', 'Force Lightning_%05d.png')
MDIR = os.path.join(GUNS, 'models', 'rsqfxg', 'flight')
SPR = os.path.join(GUNS, 'sprites', 'rsqfxg')
L = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'

# the violet ramp (STYLE rule 3: dark rim, saturated mid, near-white core)
VIOLET = [(44, 12, 84), (98, 30, 176), (124, 84, 255), (184, 164, 255), (224, 214, 255), (252, 250, 255)]
FRAMES = list(range(1, 47, 2))   # 23 drawings
TEX_W = 64
MESH_L = 128.0
PLANES = 3


def spray_frames():
    out = []
    for i in FRAMES:
        im = PX.load(SRC % i)[0].crop((0, 30, 482, 1080))      # the frames' empty top rows off: the tip at the top edge
        im = im.filter(ImageFilter.MaxFilter(3))               # strokes 1-2 px wide would vanish in a 7.5x box average
        out.append(PX.pixelize(im, TEX_W / 482.0, VIOLET, cut=0.08, additive=True, gamma=1.4))
    return out


# ---------------------------------------------------------------- MD3 (tools/lifebeam/gen_lifebeam.py's writer)
def pad(s, n):
    b = s.encode('ascii')[:n - 1]
    return b + b'\0' * (n - len(b))


def write_md3(path, name, verts, uvs, tris, skin_name):
    nv, nt = len(verts), len(tris)
    ofs_tris = 4 + 64 + 40 + 68
    ofs_st = ofs_tris + nt * 12
    ofs_xyz = ofs_st + nv * 8
    ofs_send = ofs_xyz + nv * 8
    surf = bytearray(b'IDP3' + pad(name, 64))
    surf += struct.pack('<10i', 0, 1, 1, nv, nt, ofs_tris, 108, ofs_st, ofs_xyz, ofs_send)
    surf += pad(skin_name, 64) + struct.pack('<i', 0)
    for t in tris: surf += struct.pack('<3i', *t)
    for (s, t) in uvs: surf += struct.pack('<2f', s, t)
    for p in verts:
        q = [int(round(c * 64)) for c in p]
        assert all(-32768 <= c <= 32767 for c in q)
        surf += struct.pack('<3hH', q[0], q[1], q[2], 0)
    assert len(surf) == ofs_send
    mn = [min(p[k] for p in verts) for k in range(3)]
    mx = [max(p[k] for p in verts) for k in range(3)]
    rad = max(math.sqrt(sum(c * c for c in p)) for p in verts)
    fr = struct.pack('<3f3f3ff', *mn, *mx, 0, 0, 0, rad) + pad('f0', 16)
    hdr = 4 + 4 + 64 + 36
    out = bytearray(b'IDP3' + struct.pack('<i', 15) + pad(name, 64))
    out += struct.pack('<9i', 0, 1, 0, 1, 0, hdr, hdr + len(fr), hdr + len(fr), hdr + len(fr) + len(surf))
    out += fr + surf
    open(path, 'wb').write(out)


def spray_mesh(half_w, tex_h):
    verts, uvs, tris = [], [], []
    e = 0.5 / tex_h
    for k in range(PLANES):
        a = math.pi * k / PLANES
        dx, dy = math.cos(a) * half_w, math.sin(a) * half_w
        b = len(verts)
        verts += [(-dx, -dy, 0.0), (dx, dy, 0.0), (-dx, -dy, MESH_L), (dx, dy, MESH_L)]
        uvs += [(0.0, e), (1.0, e), (0.0, 1 - e), (1.0, 1 - e)]     # V 0 (the frames' top, the narrow end) at Z 0
        tris += [(b, b + 1, b + 3), (b, b + 3, b + 2), (b, b + 3, b + 1), (b, b + 2, b + 3)]   # both windings
    return verts, uvs, tris


def modeldef(n):
    lines = ['// GENERATED by tools/gen_flightning.py -- edit that, not this.',
             '// FORCE LIGHTNING (NEW LOOK), rsqfxg_flightning: the spray, 3 crossed planes laid along the cast. One frame',
             '// letter a drawing (A..%s = skins fl00..fl%02d); the handler sets the frame, angle, pitch and scale every tic.' % (L[n - 1], n - 1),
             '// Mesh along +Z (Scale.Y = length / 128): pitch = 90 - elevation, as RSQ Saber\'s UBQS_LightningBeam. No',
             '// CORRECTPIXELSTRETCH: model units are map units, so the spray ends at the target.', '']
    for k in range(n):
        lines += ['Model RSQFXG_FLSpray', '{', '\tPath "models/rsqfxg/flight"', '\tModel 0 "flspray.md3"',
                  '\tSkin 0 "fl%02d.png"' % k, '\tScale 1.0 1.0 1.0', '\tUSEACTORPITCH',
                  '\tFrameIndex XGFL %s 0 0' % L[k], '}', '']
    return '\n'.join(lines)


def sprites():
    for k, f in enumerate('GHIJKL'):
        im = src('lightning', 'RSL2' + f + '0')
        put(crop(PX.pixelize(im, 0.5, VIOLET, cut=0.1, additive=True, lift=0.1)), 'XGFA%s0' % L[k])
    for k, f in enumerate('ABCDEFGH'):
        im = src('lightning', 'RSL0' + f + '0')
        put(crop(PX.pixelize(im, 0.2, VIOLET, cut=0.1, additive=True, lift=0.05)), 'XGFB%s0' % L[k])
    for k in range(7):
        im = src('sparks', 'RSS3' + L[k] + '0')
        put(crop(PX.pixelize(im, 0.25, VIOLET, cut=0.1, additive=True, lift=0.15)), 'XGFS%s0' % L[k])
    g = src('trails', 'RST1A0')
    for k, f in enumerate([0.14, 0.12, 0.1, 0.08]):
        p = erode(PX.pixelize(g, f, VIOLET, cut=0.1, additive=True, lift=0.12 - 0.04 * k), 0.15 * k, 70 + k)
        put(crop(p), 'XGFH%s0' % L[k])


def sheet(frames, path):
    Z = 3
    cols = 12
    cw, ch = TEX_W * Z + 6, frames[0].height * Z + 18
    rows = (len(frames) + cols - 1) // cols
    extra = 150
    im = Image.new('RGB', (cols * cw + 6, rows * ch + 30 + extra), (0, 0, 0))
    d = ImageDraw.Draw(im)
    d.text((6, 6), 'RSQ FX LAB: GUNS -- Force Lightning (new look): %d drawings, %dx%d, 3x nearest, 2 tics each, ping-pong loop'
           % (len(frames), frames[0].width, frames[0].height), fill=(220, 200, 255))
    for i, f in enumerate(frames):
        x, y = 6 + (i % cols) * cw, 26 + (i // cols) * ch
        bg = Image.new('RGBA', f.size, (0, 0, 0, 255))
        bg.alpha_composite(f)
        im.paste(bg.convert('RGB').resize((f.width * Z, f.height * Z), Image.NEAREST), (x, y))
        d.text((x, y + f.height * Z + 2), 'fl%02d (src %02d)' % (i, FRAMES[i]), fill=(150, 140, 180))
    x, y = 6, 26 + rows * ch
    d.text((x, y), 'target arcs XGFA, crackle XGFB, sparks XGFS, finger glow XGFH (3x)', fill=(150, 140, 180))
    x, y = 6, y + 16
    for g in ('XGFA', 'XGFB', 'XGFS', 'XGFH'):
        for p in sorted(glob.glob(os.path.join(SPR, g + '*.png'))):
            s = Image.open(p).convert('RGBA')
            s = s.resize((s.width * 3, s.height * 3), Image.NEAREST)
            if x + s.width > im.width - 6:
                break
            bg = Image.new('RGBA', s.size, (0, 0, 0, 255)); bg.alpha_composite(s)
            im.paste(bg.convert('RGB'), (x, y))
            x += s.width + 4
        x += 12
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


def main():
    os.makedirs(MDIR, exist_ok=True)
    frames = spray_frames()
    for k, f in enumerate(frames):
        f.save(os.path.join(MDIR, 'fl%02d.png' % k), optimize=True)
    write_md3(os.path.join(MDIR, 'flspray.md3'), 'flspray', *spray_mesh(MESH_L * TEX_W / frames[0].height / 2, frames[0].height), 'fl00.png')
    open(os.path.join(GUNS, 'MODELDEF.txt'), 'w').write(modeldef(len(frames)))
    blank = Image.new('RGBA', (1, 1), (0, 0, 0, 0))
    for k in range(len(frames)):
        PX.save(blank, os.path.join(SPR, 'XGFL%s0.png' % L[k]), 0, 0)
    sprites()
    if '--sheet' in sys.argv:
        sheet(frames, sys.argv[sys.argv.index('--sheet') + 1])
    print('force lightning: %d drawings, mesh, MODELDEF, XGFL/XGFA/XGFB/XGFS/XGFH' % len(frames))


if __name__ == '__main__':
    main()
