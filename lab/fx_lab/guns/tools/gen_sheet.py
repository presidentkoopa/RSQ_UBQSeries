#!/usr/bin/env python3
"""RSQ FX Lab: Guns -- contact sheet of the pack's new art: every XG** sprite at 4x (nearest-neighbor, additive art
on black, smoke on a gray wall) and the heat / gold skin copies. Tool only; never ships.
Usage: python3 lab/fx_lab/guns/tools/gen_sheet.py [out.png]   (default /mnt/user-data/outputs/firemock/fxlab_guns_art.png)"""
import os, sys, glob
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.normpath(os.path.join(HERE, '..'))
OUT = sys.argv[1] if len(sys.argv) > 1 else '/mnt/user-data/outputs/firemock/fxlab_guns_art.png'
SPR = os.path.join(GUNS, 'sprites', 'rsqfxg')
LABEL = {'XGS': 'saber clash star', 'XGT': 'tracer dash', 'XGE': 'legendary trail', 'XGPS': 'saber sparks',
         'XGLA': 'force arc', 'XGLB': 'force crackle', 'XGK1': 'slow-mo smoke', 'XGK2': 'barrel wisp',
         'XGRW': 'air ripple', 'XGHZ': 'heat haze', 'XGFA': 'force arc (new look)',
         'XGFB': 'force crackle (new look)', 'XGFS': 'force sparks (new look)', 'XGFH': 'force finger glow (new look)'}
Z = 4


def main():
    groups = {}
    for f in sorted(glob.glob(os.path.join(SPR, 'XG*.png'))):
        if os.path.basename(f).startswith('XGFL'):
            continue   # the Force Lightning spray's placeholders (its drawings are skins: tools/gen_flightning.py)
        groups.setdefault(os.path.basename(f)[:4], []).append(f)
    order = sorted(groups, key=lambda g: ('XGS', 'XGT', 'XGE', 'XGK', 'XGR', 'XGH', 'XGP', 'XGL', 'XGF').index(g[:3]))
    rows = []
    for g in order:
        ims = []
        for f in groups[g]:
            im = Image.open(f).convert('RGBA')
            im = im.resize((im.width * Z, im.height * Z), Image.NEAREST)
            bg = Image.new('RGBA', im.size, (52, 56, 66, 255) if g.startswith('XGK') else (0, 0, 0, 255))
            bg.alpha_composite(im)
            ims.append(bg.convert('RGB'))
        rows.append((g, ims))
    W = 1500
    H = sum(max(i.height for i in ims) + 26 for _, ims in rows) + 300
    sheet = Image.new('RGB', (W, H), (22, 22, 28))
    d = ImageDraw.Draw(sheet)
    d.text((10, 6), 'RSQ FX LAB: GUNS -- new art (4x, nearest neighbor)', fill=(255, 220, 90))
    y = 26
    for g, ims in rows:
        lab = LABEL.get(g, LABEL.get(g[:3], ''))
        d.text((10, y + 2), '%s  %s' % (g, lab), fill=(230, 230, 230))
        x = 150
        for im in ims:
            sheet.paste(im, (x, y))
            x += im.width + 6
        y += max(i.height for i in ims) + 26
    d.text((10, y), 'skins: heat copies (Minigun, Plasma Gun, levels 1-4) and gold copies (first 6 of 25)', fill=(230, 230, 230))
    y += 18
    x = 10
    sk = [os.path.join(GUNS, 'models', 'rsqfxg', 'heat', '%s%d.png' % (k, i)) for k in ('mg', 'pl') for i in (1, 4)]
    sk += sorted(glob.glob(os.path.join(GUNS, 'models', 'rsqfxg', 'gold', '*.png')))[:6]
    for p in sk:
        im = Image.open(p).convert('RGB').resize((140, 140), Image.NEAREST)
        sheet.paste(im, (x, y))
        x += 146
    sheet = sheet.crop((0, 0, W, y + 150))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)
    print(OUT, sheet.size)


if __name__ == '__main__':
    main()
