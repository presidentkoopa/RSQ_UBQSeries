#!/usr/bin/env python3
"""pixelize.py -- the FX Lab's shared PIXELIZE step (lab/fx_lab/STYLE.md rule 7), used by both FX Lab packs.

Reused CombatFX art (Monsters/sprites/combatfx) is painted and soft. Before it ships in an effect it goes through:
  1. downsample to Doom scale (box average, so nothing is lost before the cut),
  2. quantize each pixel to ONE step of a ramp (dark -> light, 5 to 8 steps, no colors in between) by its brightness,
  3. a hard alpha cut (a pixel is there or it is not; additive light art keeps 255 and lets the ramp's dark end vanish).
No anti-aliasing, no blur: anything scaled after this is nearest-neighbor.

    import pixelize as PX
    img, grab = PX.load('.../RSS2A0.png')            # any PNG, CombatFX's bad grAb CRCs included; grab (x, y) or None
    out = PX.pixelize(img, 0.5, PX.RAMPS['ice'])     # half size, ice ramp, hard alpha
    PX.save(out, 'XHxxA0.png', ox, oy)               # PNG with Doom offsets (grAb)

Ramps (STYLE.md rule 3): every ramp is dark rim -> saturated mid -> near-white core. Shared names: fire (the PSX fire's
warm steps), dust, stone, smoke, ice, acid, plasma, lightning, gold, blood, abyss, heal, white (a gray ramp for art that
is tinted in the game with a Shaded / AddShaded render style).
"""
import io, os, struct, zlib
import numpy as np
from PIL import Image

RAMPS = {
    # the PSX Doom fire ramp, 7 of its 37 warm steps (Score tools/revivefire)
    'fire':      [(47, 15, 7), (119, 31, 7), (191, 71, 7), (223, 87, 7), (207, 135, 23), (243, 199, 79), (255, 255, 255)],
    # Ground Pound's dust and rock tones (Melee/tools/groundpound)
    'dust':      [(58, 50, 44), (84, 74, 64), (112, 100, 86), (142, 128, 108), (170, 156, 132), (196, 184, 160)],
    'stone':     [(24, 20, 22), (50, 52, 64), (78, 77, 84), (108, 101, 96), (142, 130, 114), (180, 166, 140)],
    'smoke':     [(10, 9, 12), (22, 20, 24), (36, 33, 38), (52, 48, 54), (70, 66, 72), (92, 88, 94)],
    'ice':       [(16, 40, 72), (30, 92, 150), (64, 168, 220), (120, 220, 250), (190, 246, 255), (246, 255, 255)],
    'acid':      [(14, 44, 10), (34, 100, 18), (70, 170, 30), (130, 230, 50), (200, 255, 120), (246, 255, 220)],
    'plasma':    [(40, 10, 70), (90, 24, 150), (150, 60, 220), (200, 120, 255), (236, 196, 255), (255, 248, 255)],
    'lightning': [(14, 24, 90), (30, 60, 190), (70, 120, 255), (130, 180, 255), (200, 230, 255), (255, 255, 255)],
    'gold':      [(90, 50, 8), (160, 100, 16), (230, 170, 30), (255, 214, 70), (255, 240, 160), (255, 255, 240)],
    'blood':     [(60, 4, 4), (120, 10, 8), (190, 24, 16), (240, 60, 36), (255, 140, 110), (255, 230, 220)],
    'abyss':     [(8, 2, 14), (26, 8, 44), (50, 16, 84), (84, 34, 140), (130, 70, 200), (200, 160, 255)],
    'heal':      [(10, 50, 20), (24, 110, 40), (50, 190, 70), (110, 240, 120), (190, 255, 190), (240, 255, 240)],
    'white':     [(40, 40, 40), (80, 80, 80), (124, 124, 124), (170, 170, 170), (214, 214, 214), (255, 255, 255)],
}


def _chunk(t, d):
    return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)


def _clean(data):
    """the PNG with its grAb dropped and every other chunk's CRC rewritten (CombatFX has grAb chunks with bad CRCs,
    which PIL refuses); returns (bytes, grab or None)"""
    out = [data[:8]]
    grab = None
    i = 8
    while i < len(data):
        n = struct.unpack('>I', data[i:i + 4])[0]
        t = data[i + 4:i + 8]
        d = data[i + 8:i + 8 + n]
        i += 12 + n
        if t == b'grAb':
            grab = struct.unpack('>ii', d[:8])
            continue
        out.append(_chunk(t, d))
    return b''.join(out), grab


def load(path):
    """(RGBA PIL image, grAb offsets or None) of any PNG"""
    raw, grab = _clean(open(path, 'rb').read())
    return Image.open(io.BytesIO(raw)).convert('RGBA'), grab


def with_grab(png_bytes, ox, oy):
    sig, rest = png_bytes[:8], png_bytes[8:]
    out = [sig]
    i = 0
    while i < len(rest):
        n = struct.unpack('>I', rest[i:i + 4])[0]
        t = rest[i + 4:i + 8]
        whole = rest[i:i + 12 + n]
        i += 12 + n
        if t == b'grAb':
            continue
        out.append(whole)
        if t == b'IHDR':
            out.append(_chunk(b'grAb', struct.pack('>ii', int(ox), int(oy))))
    return b''.join(out)


def save(img, path, ox, oy):
    """a PIL image to path with Doom offsets (ox, oy)"""
    b = io.BytesIO()
    img.save(b, 'PNG', optimize=True)
    os.makedirs(os.path.dirname(path) or '.', exist_ok=True)
    open(path, 'wb').write(with_grab(b.getvalue(), ox, oy))


def downsample(img, f):
    """box-average downsample by factor f (0 < f <= 1), premultiplied so transparent pixels do not darken edges"""
    if f >= 1.0:
        return img
    w, h = max(1, int(round(img.width * f))), max(1, int(round(img.height * f)))
    a = np.asarray(img, np.float32) / 255.0
    pm = a.copy()
    pm[..., :3] *= pm[..., 3:4]
    small = np.asarray(Image.fromarray((pm * 255).astype(np.uint8), 'RGBA').resize((w, h), Image.BOX), np.float32) / 255.0
    al = small[..., 3:4]
    rgb = np.where(al > 1e-4, small[..., :3] / np.maximum(al, 1e-4), 0)
    out = np.concatenate([np.clip(rgb, 0, 1), al], axis=2)
    return Image.fromarray((out * 255).astype(np.uint8), 'RGBA')


def pixelize(img, f, ramp, cut=0.35, additive=False, lift=0.0, gamma=1.0):
    """THE PIXELIZE STEP: downsample by f, then every pixel becomes one ramp step (by brightness), alpha hard-cut.
      cut       alpha threshold (straight art) or, with additive, the brightness x alpha threshold under which a pixel
                is dropped
      additive  the art is light on black (CombatFX's additive flares, sparks, lightning): brightness x alpha picks the
                step, so a soft glow's fringe falls to the dark steps and then away
      lift      added to the 0..1 brightness before the step is picked (brighter art), gamma: brightness ** gamma
    """
    ramp = np.array(ramp, np.uint8)
    n = len(ramp)
    small = np.asarray(downsample(img, f), np.float32) / 255.0
    rgb, al = small[..., :3], small[..., 3]
    lum = rgb.max(axis=2) * 0.5 + (rgb @ np.array([0.299, 0.587, 0.114], np.float32)) * 0.5
    if additive:
        lum = lum * al
    keep = (lum >= cut) if additive else (al >= cut)     # decided on the art itself, before any lift
    lum = np.clip(lum ** gamma + lift, 0, 1)
    lo = min(cut + lift, 0.9) if additive else 0.0
    t = np.clip((lum - lo) / max(1e-4, 1.0 - lo), 0, 0.9999)
    idx = (t * n).astype(int)
    out = np.zeros(small.shape[:2] + (4,), np.uint8)
    out[..., :3] = ramp[idx]
    out[..., 3] = np.where(keep, 255, 0)
    return Image.fromarray(out, 'RGBA')


def ramp_image(idx, ramp, alpha=None):
    """an index grid (-1 empty) drawn with a ramp: the generators' own pixel art"""
    ramp = np.array(ramp, np.uint8)
    idx = np.asarray(idx)
    out = np.zeros(idx.shape + (4,), np.uint8)
    m = idx >= 0
    out[m, :3] = ramp[np.clip(idx[m], 0, len(ramp) - 1)]
    out[m, 3] = 255 if alpha is None else alpha
    return Image.fromarray(out, 'RGBA')


def recolor(img, ramp):
    """art already in hard pixels (PSX fire, cracks, rocks) moved onto another ramp by brightness, alpha untouched"""
    a = np.asarray(img.convert('RGBA'), np.float32) / 255.0
    ramp = np.array(ramp, np.uint8)
    lum = a[..., :3].max(axis=2) * 0.5 + (a[..., :3] @ np.array([0.299, 0.587, 0.114], np.float32)) * 0.5
    idx = np.clip((lum * len(ramp)).astype(int), 0, len(ramp) - 1)
    out = np.zeros(a.shape, np.uint8)
    out[..., :3] = ramp[idx]
    out[..., 3] = (a[..., 3] * 255).astype(np.uint8)
    return Image.fromarray(out, 'RGBA')
