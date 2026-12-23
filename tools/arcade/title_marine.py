#!/usr/bin/env python3
# TOOL ONLY. The title's marine breathes (owner 2026-12-22 23:24: "there was a demogif of an animated Cyberdemon ... i want to see some life in
# our boi here"). As the Cyberdemon (tools/arcade/cutup): the one still picture is bent on a mesh, every pixel its own. He is one soft mesh
# here, not cut parts: nothing of him moves far enough to need what is behind an arm.
#   python3 tools/arcade/title_marine.py PICTURE.png    -> ArcadeSystems/graphics/rsqas/title/RQTM00.png ... , one breath, FRAMES long
import math, os, sys
import cv2
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ArcadeSystems', 'graphics', 'rsqas', 'title')
FRAMES, SHUT = 48, (30, 31, 32)
BOX = (90, 80, 680, 800)            # what of the picture is kept (mainmenu.zs HIM_X, HIM_Y are this corner)


def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


src = np.asarray(Image.open(sys.argv[1]).convert('RGBA')).astype(np.float32)
H, W = src.shape[:2]
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
shut = src.copy()                   # his eyes shut: his own cheek under each eye, drawn up over it
for x0, x1 in ((340, 368), (384, 410)):
    lid = src[196:206, x0:x1].copy(); lid[..., :3] *= .80
    shut[179:189, x0:x1] = lid
    shut[189:194, x0:x1, :3] *= .55
rise = 1 - step(250, 600, y)        # the shoulders go up all the way, the belt not at all
chest = np.exp(-((y - 345) / 95) ** 2) * (1 - step(210, 330, np.abs(x - 380)))
head = (1 - step(225, 285, y)) * (1 - step(80, 130, np.abs(x - 375)))
os.makedirs(OUT, exist_ok=True)
for i in range(FRAMES):
    p = i / FRAMES
    b = .5 - .5 * math.cos(2 * math.pi * (p / .84 if p < .42 else .5 + (p - .42) / 1.16))      # in quicker than out
    s, late = math.sin(2 * math.pi * p), math.sin(2 * math.pi * p - 1.0)
    dy = -8 * b * rise + 2.2 * late * head
    dx = 5 * s * (1 - step(120, 620, y)) + (x - 380) * .022 * b * chest + 3 * late * head
    a = (shut if i in SHUT else src).copy(); a[..., :3] *= a[..., 3:] / 255
    f = cv2.remap(a, x - dx.astype(np.float32), y - dy.astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0))
    f = np.clip(f, 0, 255); al = f[..., 3:]; f[..., :3] = np.where(al > 0, np.minimum(255, f[..., :3] * 255 / np.maximum(al, 1)), 0)
    im = Image.fromarray(f.astype(np.uint8)).crop(BOX).quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    im.save(os.path.join(OUT, 'RQTM%02d.png' % i))
print(FRAMES, 'pictures,', sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, 'KB')
