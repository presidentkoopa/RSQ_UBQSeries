#!/usr/bin/env python3
"""GROUND POUND'S COMBAT FX FRAMES (owner 2026-12-14: "source from our repos first"): the frames Melee's Ground Pound
needs from RS Combat FX (presidentkoopa's own effect library, as RSQ Monsters carries it: Monsters/sprites/combatfx/),
copied into Melee under Melee's own MZ** names so Melee works without RSQ Monsters (as RQRG / RQSW were copied).
Nothing repainted: the dust puffs are multiplied by one dusty tint (the same as tinting them in the engine, done once
here), the flat-laid frames get a centerd offset, everything else is byte-for-byte the source.
  RSS1 A        -> MZSF A       the star flash (first frame of the pound)
  RSU1 A-D      -> MZSU A-D     the burst
  RSE6 b-d      -> MZSE A-C     the orange swirl ground shock, laid flat (offset centerd)
  RSK6 A-R      -> MZK6 A-R     big billowing dust puffs, tinted dusty (the dust wall)
  RSK7 A-R      -> MZK7 A-R
  RSK8 A-P      -> MZK8 A-P
  RSE1 A-Y      -> MZE1 A-Y     the dust explosion at the center
  RSS2 A-B      -> MZS2 A-B     radial sparks, laid flat
  RSS3 A-G      -> MZS3 A-G     radial sparks, laid flat (A-F are PNGs named .lmp there: named .png here)
Run: python3 Melee/tools/groundpound/gen_copy.py"""
import os, glob, shutil
from PIL import Image
import gp_common as G

SRC = os.path.join(G.HUB, 'Monsters', 'sprites', 'combatfx')
DUST = (206, 184, 150)   # the dusty tint, multiplied in (grey smoke to concrete dust)

PLAN = [  # (source folder, source prefix, our prefix, how)
    ('sparks', 'RSS1', 'MZSF', 'copy'),
    ('puffs', 'RSU1', 'MZSU', 'copy'),
    ('explosions', 'RSE6', 'MZSE', 'center'),
    ('smoke', 'RSK6', 'MZK6', 'dust'),
    ('smoke', 'RSK7', 'MZK7', 'dust'),
    ('smoke', 'RSK8', 'MZK8', 'dust'),
    ('explosions', 'RSE1', 'MZE1', 'copy'),
    ('sparks', 'RSS2', 'MZS2', 'copy'),
    ('sparks', 'RSS3', 'MZS3', 'copy'),
]


def main():
    os.makedirs(G.OUT, exist_ok=True)
    n = 0
    for folder, sp, ours, how in PLAN:
        files = sorted(glob.glob(os.path.join(SRC, folder, sp + '*')), key=lambda p: os.path.basename(p)[4].upper())
        for k, p in enumerate(files):
            ext = os.path.splitext(p)[1].lower()
            if open(p, 'rb').read(4) == b'\x89PNG':
                ext = '.png'   # RSS3A0-F0 are PNGs named .lmp: copied as .png
            dst = os.path.join(G.OUT, '%s%s0%s' % (ours, G.LETTERS[k], ext))
            if how == 'copy' or ext != '.png':
                shutil.copyfile(p, dst)
            elif how == 'center':
                im = Image.open(p)
                G.save(im, dst, im.width // 2, im.height // 2)
            elif how == 'dust':
                im = Image.open(p).convert('RGBA')
                r, g, b, a = im.split()
                r = r.point(lambda v: v * DUST[0] // 255)
                g = g.point(lambda v: v * DUST[1] // 255)
                b = b.point(lambda v: v * DUST[2] // 255)
                ox, oy = G.grab_of(p) or (im.width // 2, im.height // 2)
                G.save(Image.merge('RGBA', (r, g, b, a)), dst, ox, oy)
            n += 1
        print('%s: %d frames -> %s' % (sp, len(files), ours))
    print('%d files in %s' % (n, G.OUT))


if __name__ == '__main__':
    main()
