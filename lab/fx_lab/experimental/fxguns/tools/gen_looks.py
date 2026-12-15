#!/usr/bin/env python3
"""The standing look's files (owner 2026-12-15 08:52): run after gen_skins_x.py.

models/rsqfxg/base/bNN.png   the gun's own skin (the ammo set's first step is the same image)
models/rsqfxg/fx/cRVC.png    1x1 codes for RS_LegendFX.fp: R rarity*50, G veins*50, B creep*50
TEXTURES.rsqfxg              RX<NN><R><V><C> on base/bNN.png, one per gun per combination (no image copied)
GLDEFS.txt                   one RS_LegendFX block per name, appended
"""
import os, shutil
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.normpath(os.path.join(HERE, '..'))
M = os.path.join(GUNS, 'models', 'rsqfxg')


def main():
    os.makedirs(os.path.join(M, 'base'), exist_ok=True)
    keys = sorted(f[1:3] for f in os.listdir(os.path.join(M, 'ammo')) if f.endswith('1.png'))
    for k in keys:
        shutil.copy(os.path.join(M, 'ammo', 'a%s1.png' % k), os.path.join(M, 'base', 'b%s.png' % k))
    combos = [(r, v, c) for r in range(5) for v in range(4) for c in range(4) if (r, v, c) != (0, 0, 0)]
    for r, v, c in combos:
        Image.new('RGB', (1, 1), (r * 50, v * 50, c * 50)).save(os.path.join(M, 'fx', 'c%d%d%d.png' % (r, v, c)))
    tx = ["// RSQ FX Lab: Guns: one name per gun per look combination, all on the gun's own image (see GLDEFS, RS_LegendFX.fp)", '']
    g = ['', "// ---- the standing look (RS_LegendFX.fp): rarity base + Gun Bonsai elements, one block per gun per combination;",
         "// RX<gun><rarity><veins><creep> are TEXTURES names on the gun's own image (base/bNN.png), so no image is copied ----", '']
    for k in keys:
        w, h = Image.open(os.path.join(M, 'base', 'b%s.png' % k)).size
        for r, v, c in combos:
            n = 'RX%s%d%d%d' % (k, r, v, c)
            tx.append('Texture "%s", %d, %d { Patch "models/rsqfxg/base/b%s.png", 0, 0 }' % (n, w, h, k))
            g += ['HardwareShader texture "%s"' % n, '{', '\tShader "shaders/rsqfxg/RS_LegendFX.fp"', '\tSpeed 1.0',
                  '\tTexture "RSNoiseTex" "models/rsqfxg/fx/RSQFXG_NOISE.png"',
                  '\tTexture "RSComboTex" "models/rsqfxg/fx/c%d%d%d.png"' % (r, v, c), '}', '']
    open(os.path.join(GUNS, 'TEXTURES.rsqfxg'), 'w').write('\n'.join(tx) + '\n')
    with open(os.path.join(GUNS, 'GLDEFS.txt'), 'a') as fh:
        fh.write('\n'.join(g) + '\n')
    print('%d guns x %d combinations' % (len(keys), len(combos)))


if __name__ == '__main__':
    main()
