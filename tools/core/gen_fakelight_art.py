#!/usr/bin/env python3
"""gen_fakelight_art.py -- FAKE LIGHTS' two sprites (RSQ Glow In The Dark's "Fake Lights (faster)", 2026-12-14), the masters
tools/core/stamp.py copies into every mod that makes a light (sprites/qfkl/), beside its copy of fakelight_template.zs.

  QFKLA0  32x32  the halo: a billboard drawn AddShaded (the red channel is the strength, the light's colour the shade)
  QFKLB0  48x48  the floor glow: the same disc as a flat sprite on the floor, a little flatter

lab/fx_lab/STYLE.md: hard pixels, no anti-aliasing, a hard-stepped ramp (6 steps, hot core, dark rim), centred grAb offsets.
Fixed, no randomness: a rerun writes the same files.
"""
import os, struct
import numpy as np
from PIL import Image, PngImagePlugin

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fakelight')

# (outer edge as a fraction of the disc's radius, strength 0-255): the ramp, hot core to dark rim
HALO = [(0.22, 255), (0.38, 200), (0.54, 140), (0.70, 88), (0.85, 46), (1.00, 18)]
FLOOR = [(0.18, 230), (0.36, 180), (0.54, 128), (0.70, 84), (0.85, 46), (1.00, 20)]


def disc(size, ramp):
    a = np.zeros((size, size, 4), np.uint8)
    c = size / 2.0
    for y in range(size):
        for x in range(size):
            d = ((x + 0.5 - c) ** 2 + (y + 0.5 - c) ** 2) ** 0.5 / c
            for edge, v in ramp:
                if d < edge:
                    a[y, x] = (v, v, v, 255)
                    break
    return a


def save(rgba, name):
    info = PngImagePlugin.PngInfo()
    h, w = rgba.shape[:2]
    info.add(b'grAb', struct.pack('>ii', w // 2, h // 2))
    Image.fromarray(rgba, 'RGBA').save(os.path.join(OUT, name + '.png'), pnginfo=info, optimize=True)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    save(disc(32, HALO), 'QFKLA0')
    save(disc(48, FLOOR), 'QFKLB0')
    print('wrote', OUT)
