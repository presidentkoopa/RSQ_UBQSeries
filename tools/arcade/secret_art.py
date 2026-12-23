#!/usr/bin/env python3
"""THE RAINBOW HALL (owner 2026-12-23 06:51: "a different color hallway, maybe a rainbow one"): nothing is drawn. It is the purple hall's own pictures
under names of their own (RQXHZ..), so that shaders/rsqas/rainbow.fp can color them. Writes TEXTURES.rainbow, GLDEFS.rainbow and the hall's two rings."""
import os, re
HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.normpath(os.path.join(HERE, '..', '..', 'ArcadeSystems')); GFX = os.path.join(MOD, 'graphics', 'rsqas')


def hall():
    out = ['// Written by tools/arcade/secret_art.py: the rainbow hall is the purple one\'s pictures, colored by shaders/rsqas/rainbow.fp.']
    names = []
    for l in open(os.path.join(MOD, 'TEXTURES.halls')):
        m = re.match(r'Texture "RQXHV(\w+)"', l)
        if m and m.group(1) not in 'LA': out.append(l.strip().replace('"RQXHV', '"RQXHZ', 1)); names.append('RQXHZ' + m.group(1))
    open(os.path.join(MOD, 'TEXTURES.rainbow'), 'w').write('\n'.join(out) + '\n')
    for q in 'RM': open(os.path.join(GFX, 'hall', 'RQHZ%s.png' % q), 'wb').write(open(os.path.join(GFX, 'hall', 'RQHV%s.png' % q), 'rb').read())
    g = ['// Written by tools/arcade/secret_art.py: the rainbow hall and the question ball.']
    for n in names + ['graphics/rsqas/hall/RQHZR.png', 'graphics/rsqas/hall/RQHZM.png']: g.append('HardwareShader Texture "%s" { Shader "shaders/rsqas/rainbow.fp" }' % n)
    for k in 'ABCD': g += ['HardwareShader Texture "RQ%s%s" { Shader "shaders/rsqas/ball.fp" }' % (n, k) for n in ('MEGA', 'SOUL')]          # the question ball
    open(os.path.join(MOD, 'GLDEFS.rainbow'), 'w').write('\n'.join(g) + '\n')
    print(len(names), 'hall pictures')


if __name__ == '__main__':
    hall()
