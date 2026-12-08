"""The flamer's and the Unmaker's sprites, rendered by RS Ballistics' own flipbook generator (tools/gen_flipbooks.py: a 3D
density field raymarched per frame, owned outright; RS Ballistics ships them as BC7 DDS for REMA's particle atlas, which
QuestZDoom 17.3 cannot read) as plain PNG sprites with straight alpha and a centred grAb offset.

  RVFB A-L  the fireball's hot third only (white-hot to orange), brightened: the flame, drawn additive (seed 3200)
  RVFC A-L  a second one (seed 3207), so a stream of them does not repeat
  RVSM A-L  a smoke puff (smoke_frame, seed 3100)
  RVGW A-C  a soft glow (orange, blood red, white-hot), drawn additive round flames and bolts
  RVUM A-J  the Unmaker's energy: the fireball's first frames turned blood red over a white core
fxsprites.make(out_dir, rsb_checkout)"""
import os, sys, struct, zlib
import numpy as np
from PIL import Image, PngImagePlugin

LET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'

def _png(path, rgba):
    a = rgba[..., 3:4]
    rgb = np.where(a > 1e-4, rgba[..., :3] / np.maximum(a, 1e-4), 0.0)		# premultiplied -> straight
    img8 = np.clip(np.rint(np.dstack([rgb, a]) * 255.0), 0, 255).astype(np.uint8)
    im = Image.fromarray(img8, 'RGBA')
    info = PngImagePlugin.PngInfo()
    info.add(b'grAb', struct.pack('>ii', im.width // 2, im.height // 2))	# the sprite's centre is its origin
    im.save(path, pnginfo=info)

def make(out, rsb, size=96):
    sys.path.insert(0, os.path.join(rsb, 'tools'))
    import gen_flipbooks as gf
    os.makedirs(out, exist_ok=True)
    made = []
    # the flame: only the fireball's hot part (its first third: white-hot to orange, no smoke), drawn additive in game so
    # it glows. 12 frames out of a 36-frame burn.
    for name, seed in (('RVFB', 3200), ('RVFC', 3207)):
        for k in range(12):
            f = gf.fireball_frame(k, 36, size, seed)
            f[..., :3] = np.clip(f[..., :3] * 1.35, 0, 1)		# hotter: the stream is the core of the fire
            _png(os.path.join(out, '%s%s0.png' % (name, LET[k])), f); made.append(name + LET[k])
    for k in range(12):
        _png(os.path.join(out, 'RVSM%s0.png' % LET[k]), gf.smoke_frame(k, 12, size, 3100)); made.append('RVSM' + LET[k])
    # the glow round a flame / a bolt: a soft radial falloff, drawn additive (A warm orange, B blood red, C white-hot)
    y, x = np.mgrid[0:size, 0:size]
    r = np.hypot(x - size / 2 + 0.5, y - size / 2 + 0.5) / (size / 2)
    fall = np.clip(np.exp(-r * r * 4.0) - np.exp(-4.0), 0, 1) / (1 - np.exp(-4.0))
    for k, c in enumerate(((1.0, 0.55, 0.18), (1.0, 0.10, 0.06), (1.0, 0.92, 0.80))):
        core = np.clip(np.exp(-r * r * 30.0), 0, 1)[..., None]
        rgb = np.clip(np.array(c) * fall[..., None] + core * 0.6, 0, 1) * fall[..., None]
        _png(os.path.join(out, 'RVGW%s0.png' % LET[k]), np.dstack([rgb, fall])); made.append('RVGW' + LET[k])
    # the Unmaker: the fireball's hot frames, its heat turned to blood red with a white-hot core
    for k in range(10):
        f = gf.fireball_frame(k, 22, size, 3311)
        a = f[..., 3]
        lum = np.where(a > 1e-4, f[..., :3].max(axis=2) / np.maximum(a, 1e-4), 0.0)
        r = np.clip(0.35 + lum * 1.2, 0, 1); g = np.clip((lum - 0.62) * 2.4, 0, 1); b = np.clip((lum - 0.7) * 2.6, 0, 1)
        col = np.dstack([r, g * 0.85, b * 0.85]) * a[..., None]
        _png(os.path.join(out, 'RVUM%s0.png' % LET[k]), np.dstack([col, a])); made.append('RVUM' + LET[k])
    return made

if __name__ == '__main__':
    print(len(make(sys.argv[1], sys.argv[2])))
