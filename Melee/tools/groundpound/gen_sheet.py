#!/usr/bin/env python3
"""A contact sheet of Ground Pound's own art: the six cracks' 13 frames (reveal A-E, cooling F-M) at 1x on a concrete
grey, and the six rocks' 16 tumble frames at 6x. Run: python3 Melee/tools/groundpound/gen_sheet.py [out.png]"""
import os, sys
from PIL import Image, ImageDraw
import gp_common as G

out = sys.argv[1] if len(sys.argv) > 1 else '/mnt/user-data/outputs/firemock/groundpound_art.png'
BG = (96, 92, 88, 255)
cs, rz = 148, 6
W = 16 * 24 * rz // 1
cw = 13 * cs
W = max(cw, 16 * 22 * rz // 1 + 20)
H = 24 + 6 * cs + 30 + 6 * 22 * rz
sh = Image.new('RGBA', (W, H), BG)
d = ImageDraw.Draw(sh)
d.text((6, 6), 'MZC1-6: floor cracks, reveal A-E then cooling F-M (1x, laid flat in game)', fill=(255, 255, 255, 255))
for i in range(6):
    for k in range(13):
        im = Image.open(os.path.join(G.OUT, 'MZC%d%s0.png' % (i + 1, G.LETTERS[k]))).convert('RGBA')
        sh.alpha_composite(im, (k * cs + 2, 24 + i * cs + 2))
y0 = 24 + 6 * cs + 6
d.text((6, y0), 'MZR1-6: rock debris, 16 tumble frames A-P (shown 6x; 9-20 px in game)', fill=(255, 255, 255, 255))
y0 += 22
for i in range(6):
    for k in range(16):
        im = Image.open(os.path.join(G.OUT, 'MZR%d%s0.png' % (i + 1, G.LETTERS[k]))).convert('RGBA')
        im = im.resize((im.width * rz, im.height * rz), Image.NEAREST)
        sh.alpha_composite(im, (k * 22 * rz + 4, y0 + i * 22 * rz))
os.makedirs(os.path.dirname(out), exist_ok=True)
sh.convert('RGB').save(out)
print(out, sh.size)
