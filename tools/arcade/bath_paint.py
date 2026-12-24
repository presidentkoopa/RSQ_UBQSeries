#!/usr/bin/env python3
"""TOOL ONLY. The bathrooms' OTEX in the arcade's colors (owner 2026-12-24 14:26: "it can have a little more color tho this is still the arcade break room, soem tasteful neaon, recolor those terxtures").
Every picture is OTEX's own (Ola Bjorling, ukiro), its shapes and its shading as they are; only the hue, how strong it is, and how bright. The gold rims stay gold.
Writes ArcadeSystems/textures/rsqas/bath/RQB<room><what>.png and TEXTURES.bath. Rooms: T teal marble with violet stalls, V violet marble with teal stalls, W the way in.
    bath_paint.py <OTEX unpacked>"""
import os, sys, numpy as np
from PIL import Image
T = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/otex/x'; A = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../ArcadeSystems')) + '/'; O = A + 'textures/rsqas/bath/'; os.makedirs(O, exist_ok=True)
def get(n): return np.asarray(Image.open('%s/%s/%s.png' % (T, 'Flats' if n[0] == '0' else 'Textures', n)).convert('RGB'), float) / 255
def dye(a, c, bright=1., gamma=1., deep=.0):            # its light and dark in one color, the lightest parts whiter
    g = (a @ (.35, .5, .15)) ** gamma * bright; c = np.array(c, float) / 255; c = c / (c @ (.35, .5, .15)); q = g[..., None] * c; over = np.clip(q.max(-1) - 1, 0, None)[..., None]; return np.clip(q + over * .8 + deep * c * .1, 0, 1)
def gold(a): m = a.max(-1) - a.min(-1); return np.clip((m - .16) / .14, 0, 1)[..., None] * (a[..., 0] > a[..., 2] * 1.5)[..., None]
TEAL, VIOLET, PINK, NAVY = (24, 190, 190), (138, 74, 236), (236, 70, 170), (70, 60, 150)
def tiles(a, n, one, two):                              # every second tile the other color
    y, x = np.mgrid[:a.shape[0], :a.shape[1]] // n; k = ((x + y) % 2)[..., None]; return one * (1 - k) + two * k
o = ['// OTEX pictures in the arcade\'s colors, some drawn smaller, for the bathrooms (written by tools/arcade/bath_paint.py; tools/arcade/room_bath.py)']
def save(name, a, k=1.):
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(O + name + '.png'); o.append('Texture "%s", %d, %d { XScale %.4f YScale %.4f WorldPanning Patch "textures/rsqas/bath/%s.png", 0, 0 }' % (name.replace('RQB', 'RQXB'), a.shape[1], a.shape[0], k, k, name))
pan, wood, tile, field, edge, key, roof, top = (get(n) for n in ('OPALCC29', 'OWOODH33', '0TL08A01', '0TL16B01', '0MRBLA44', 'OMRBLB47', '0MRBLB00', '0MRBLF00'))
for r, marble, stall, wall, tint in (('T', TEAL, VIOLET, (120, 196, 206), .44), ('V', VIOLET, TEAL, (168, 140, 220), .44), ('W', NAVY, VIOLET, (150, 150, 214), .42)):
    g = gold(pan); save('RQB%sL' % r, dye(pan, marble, .92, .95) * (1 - g) + np.clip(pan * 1.15, 0, 1) * g, 2.6666)
    save('RQB%sS' % r, dye(wood, stall, .80)); save('RQB%sC' % r, dye(wood, stall, .80), 2)
    save('RQB%sU' % r, dye(tile, wall, tint / tile.mean()))
    save('RQB%sF' % r, tiles(field, 16, dye(field, wall, .46 / field.mean()), dye(field, marble, .15 / field.mean())))
    save('RQB%sE' % r, dye(edge, marble, 1.5)); save('RQB%sK' % r, dye(key, marble, .50)); save('RQB%sR' % r, dye(roof, NAVY, .34)); save('RQB%sT' % r, dye(top, marble, 1.6))
M = A + 'models/rsqas/bath/'                             # the forged walnut of the doors and the seats goes with its room's stalls; its brass stays
for n in ('door', 'toilet'):
    a = np.asarray(Image.open(M + n + '.jpg').convert('RGB'), float) / 255; g = a @ (.35, .5, .15); s = (a[..., 0] - a[..., 2]) / np.maximum(a[..., 0], .02); k = (np.clip((s - .30) / .12, 0, 1) * np.clip((.50 - g) / .08, 0, 1))[..., None]
    for r, c in (('t', VIOLET), ('v', TEAL)): Image.fromarray(((dye(a, c, .95) * k + a * (1 - k)) * 255).astype(np.uint8)).save(M + n + '_' + r + '.jpg', quality=92)
open(A + 'TEXTURES.bath', 'w').write('\n'.join(o) + '\n'); print(len(o) - 1, 'pictures')
S = Image.new('RGB', (9 * 132, 3 * 132))
for i, r in enumerate('TVW'):
    for j, w in enumerate('LSCUFEKRT'):
        im = Image.open(O + 'RQB%s%s.png' % (r, w)); q = Image.new('RGB', (128, 128)); [q.paste(im, (x, y)) for x in range(0, 128, im.width) for y in range(0, 128, im.height)]; S.paste(q, (j * 132, i * 132))
S.resize((S.width * 3 // 2, S.height * 3 // 2), 0).save('/tmp/v/paint.png')
