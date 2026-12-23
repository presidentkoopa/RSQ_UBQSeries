#!/usr/bin/env python3
"""TOOL ONLY. THE THREE THINGS THAT TAKE HIS GOLD (owner 2026-12-23 12:50: "a kiosk that shows your currently held mainhand and offhand weapon, and you can
re-roll your GBOVR stats for a price? ... some way to raise or lower monster tiers? ... a vending machine in the break room for our gadgets!!!!").
    vendor   the gadget machine: a window, three shelves of four, a coil for each, a button under each, the hatch (zscript/rsqas/gadgetmachine.zs)
    guns     the gun kiosk: a black board in two halves, a bay for a gun at the head of each, a console before it (gunkiosk.zs)
    switch   a double throw knife switch as big as an arm on its slate, and thirteen lamps on a strip beside it (tierswitch.zs)
Worn dark steel, gold neon painted into it: gold is the colour of what costs gold in this room.

    gold.py forge|print|age|into [names]        (forge needs Blender's Python; WORK is where the pictures in between go)
As lounge.py: heights are true here (map height x 1.2), everything faces +y, its foot's middle at 0. The numbers in capitals are the scripts' own too."""
import math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); os.environ.setdefault('WORK', '/tmp/gold')
import bar as B  # noqa: E402,F401  (its materials)
from airhockey import loft, tube, raster, look, shine, OUT, WORK  # noqa: E402
from forge2 import smooth  # noqa: E402
from forge2.smooth import Shop, fillet  # noqa: E402
T = lambda m: m * 1.2; Pi = math.pi
# the gadget machine, in map units: half its width and depth, its height; the shelves' tops, the columns' middles, the window's half width, the hatch
VX, VY, VH = 24.0, 12.0, 68.0
SHELF = (24.5, 36.5, 48.5); COLS = (14.4, 4.8, -4.8, -14.4); WINX, WIN0, WIN1 = 20.0, 24.5, 60.0
HATCHX, HATCH0, HATCH1 = 13.0, 9.0, 18.0
# the kiosk: half its width, the board's face, its head; the bays; the console's top
KX, KY, KH = 40.0, 3.0, 76.0; BAY0, BAY1 = 57.0, 72.0; CONS = 19.0
# the switch: the hinge's height and how far out it is; a blade's length; the lamps' column
HZ, HOUT, BLADE = 42.0, 2.6, 11.0; LX, LZ0, LSTEP = 15.0, 14.0, 5.0
FAR = dict(coil=(0, 100, 0), key=(0, 130, 0), throw=(0, 160, 0), lamp=(0, 190, 0))


def box(s, p, m, x0, x1, y0, y1, z0, z1, e=.12): return s.box(p, m, x0, x1, y0, y1, T(z0), T(z1), edge=e)
def slab(s, p, m, x0, x1, z0, z1, y0, y1, r=.8, e=.12, n=5): q = fillet([(x0, T(z0)), (x1, T(z0)), (x1, T(z1)), (x0, T(z1))], r, n); return loft(s, p, m, [[(x, y0, z) for x, z in q], [(x, y1, z) for x, z in q]], e)
def frame(s, p, m, x0, x1, z0, z1, y, r, n=8, rr=1.2):
    q = fillet([(x0, T(z0)), (x1, T(z0)), (x1, T(z1)), (x0, T(z1))], rr, 5); q = [(x, y, z) for x, z in q]; return tube(s, p, m, q + [q[0]], r, n)


def vendor(s):
    p = 'vendor'
    for x in (-19, 19):
        for y in (-8.5, 8): s.lathe(p, 'dark', [(0, 0), (0, 1.9), (.7, 2.0), (1.2, 1.0), (2.6, 1.0), (2.6, 0)], (x, y, 0), (0, 0, 1), 16, .05)
    c = slab(s, p, 'panel', -VX, VX, 2, VH, -VY, VY - 1.0, 2.2, .25)                                             # the cabinet, hollow behind its window and its hatch
    s.cut(c, slab(s, '_', 'ink', -WINX, WINX, WIN0 - 3.4, WIN1, -VY + 4.5, VY + 2, .5, 0)); s.cut(c, slab(s, '_', 'ink', -HATCHX, HATCHX, HATCH0, HATCH1, -VY + 4.5, VY + 2, .5, 0))
    f = slab(s, p, 'gun', -VX + .4, VX - .4, 2.6, VH - .6, VY - 1.0, VY, 1.9, .18)                                # its door: a plate with the window and the hatch in it
    s.cut(f, slab(s, '_', 'ink', -WINX, WINX, WIN0 - 3.4, WIN1, VY - 3, VY + 2, 1.0, 0)); s.cut(f, slab(s, '_', 'ink', -HATCHX, HATCHX, HATCH0, HATCH1, VY - 3, VY + 2, 1.0, 0))
    frame(s, p, 'light', -WINX - 1.1, WINX + 1.1, WIN0 - 4.3, WIN1 + .9, VY + .15, .42); frame(s, p, 'light', -HATCHX - 1.0, HATCHX + 1.0, HATCH0 - .8, HATCH1 + .8, VY + .15, .32)
    box(s, p, 'panel', -WINX, WINX, -VY + 4.3, -VY + 4.6, WIN0 - 3, WIN1, 0)
    for z in SHELF:                                                                                              # a shelf: its tray, its rail with the buttons' wells
        box(s, p, 'steel', -WINX + .1, WINX - .1, -VY + 4.6, VY - 1.6, z - .55, z, .05); box(s, p, 'dark', -WINX + .1, WINX - .1, VY - 1.7, VY - .4, z - 3.2, z + .1, .14)
        box(s, p, 'steel', -WINX + .1, WINX - .1, VY - .6, VY - .15, z - .05, z + .25, .08)
        for x in COLS:
            s.lathe(p, 'steel', [(0, 0), (0, 1.35), (.35, 1.35), (.5, 1.15), (.5, 0)], (x + 3.1, VY - .45, T(z - 1.55)), (0, 1, 0), 20, .04)                                                   # (on his left, the price on his right)
            s.lathe(p, 'gun', [(0, 0), (0, 1.0), (.8, 1.0), (.8, 0)], (x, -VY + 4.6, T(z) + 1.9), (0, 1, 0), 14, .05)
    for x in (COLS[0] + COLS[1]) / 2, 0, (COLS[2] + COLS[3]) / 2: [box(s, p, 'steel', x - .12, x + .12, -VY + 4.6, VY - 2.2, z, z + 3.0, .04) for z in SHELF]
    # inside, over it all, a tube; the hatch: a dark box with a lip, its flap swung in
    box(s, p, 'light', -17, 17, VY - 4.2, VY - 3.2, WIN1 - 1.0, WIN1 - .35, .1); box(s, p, 'steel', -HATCHX + .1, HATCHX - .1, VY - 1.0, VY + 1.2, HATCH0 - .4, HATCH0 + .4, .16)
    q = [(VY - 2.2, T(HATCH1) - .2), (VY - 1.8, T(HATCH1) - .2), (VY - 6.2, T(HATCH1) - 4.2), (VY - 6.6, T(HATCH1) - 4.2)]; loft(s, p, 'steel', [[(x, y, z) for y, z in q] for x in (-HATCHX + .4, HATCHX - .4)], .05)
    # the head: a sign box, a tube over and under it; the side trims; the door's hinges and lock
    slab(s, p, 'panel', -VX + 2.2, VX - 2.2, WIN1 + 2.0, VH - 1.6, VY - .2, VY + .55, .7, .10); [box(s, p, 'light', -VX + 2.4, VX - 2.4, VY + .35, VY + .85, z, z + .42, .12) for z in (WIN1 + 1.55, VH - 1.75)]
    for z in (12, 32, 56): s.lathe(p, 'steel', [(-1.6, 0), (-1.6, .75), (1.6, .75), (1.6, 0)], (-VX + .1, VY - .2, T(z)), (0, 0, 1), 12, .06)
    s.lathe(p, 'bright', [(0, 0), (0, 1.0), (.5, 1.0), (.5, .45), (.3, 0)], (21.6, VY, T(16)), (0, 1, 0), 18, .04); slab(s, p, 'dark', 16.4, 20.4, 10, 17, VY - .1, VY + .35, .4, .08); s.box(p, 'ink', 18.1, 18.7, VY + .3, VY + .45, T(13), T(15.6), edge=0)
    for x in (-VX + 1.5, VX - 1.5):
        for z in (4.5, 24, 44, VH - 2.6): s.screw(p, 'steel', (x, VY, T(z)), (0, 1, 0), .38, .1)
    for sx in (-1, 1):
        for i in range(6): s.box(p, 'ink', *sorted((sx * (VX - .1), sx * (VX + .05))), -7, 5, T(6.0 + i * 1.5), T(6.7 + i * 1.5), edge=.02)
    # a coil, its axis along x here (its middle on it), and a button's cap
    o = FAR['coil']; n = 56; q = [(o[0] - 7.2 + 14.4 * k / n, o[1] + 1.35 * math.cos(2 * Pi * 5.5 * k / n), o[2] + 1.35 * math.sin(2 * Pi * 5.5 * k / n)) for k in range(n + 1)]; tube(s, 'coil', 'bright', q, .17, 5)
    o = FAR['key']; s.lathe('key', 'light', [(0, 0), (0, .98), (.55, .95), (.8, .72), (.88, 0)], o, (0, 1, 0), 20, .03)


def guns(s):
    p = 'guns'
    slab(s, p, 'panel', -KX, KX, 0, KH, 0, KY, 2.4, .25)
    box(s, p, 'gun', -KX + 1, KX - 1, 0, KY + 7.5, 0, 2.4, .2); b = [(KY - 1, T(2.2)), (KY + 6.6, T(2.2)), (KY + 6.6, T(CONS - 5)), (KY + 8.4, T(CONS - 2.2)), (KY + 8.4, T(CONS - .6)), (KY - 1, T(CONS + .9))]
    loft(s, p, 'mesh', [[(x, y, z) for y, z in b] for x in (-KX + 2, KX - 2)], .25, 3); tube(s, p, 'light', [(-KX + 2.4, KY + 8.5, T(CONS - 1.4)), (KX - 2.4, KY + 8.5, T(CONS - 1.4))], .36, 8); tube(s, p, 'light', [(-KX + 2.4, KY + 7.0, T(3.2)), (KX - 2.4, KY + 7.0, T(3.2))], .30, 8)
    for x in (-KX + 1.4, 0, KX - 1.4): s.box(p, 'steel', x - 1.0, x + 1.0, KY - .2, KY + .8, T(CONS), T(KH - 2), edge=.18); [s.screw(p, 'dark', (x, KY + .8, T(z)), (0, 1, 0), .4, .1) for z in (CONS + 3, 38, 55, KH - 4)]
    for sx in (-1, 1):
        a, c = sorted((sx * 1.4, sx * (KX - 2.8))); frame(s, p, 'light', a + .8, c - .8, BAY0, BAY1 + 1.2, KY + .3, .40); slab(s, p, 'ink', a + 1.2, c - 1.2, BAY0 + .4, BAY1 + .8, KY - .3, KY + .06, 1.0, .02)
        frame(s, p, 'light', a + .8, c - .8, CONS + 2.4, BAY0 - 6.4, KY + .25, .26); m = (a + c) / 2                       # (the list's own frame; the name and the price stand between the two)
        # the turntable under each gun: a foot on the console, a disc, a ring of light in it
        s.box(p, 'dark', m - 1.2, m + 1.2, KY - .2, KY + 3.4, T(BAY0 - 1.2), T(BAY0 + .2), edge=.15); s.lathe(p, 'steel', [(0, 0), (0, 5.0), (.5, 5.2), (1.0, 4.9), (1.0, 0)], (m, KY + 4.6, T(BAY0) - .1), (0, 0, 1), 36, .08); s.lathe(p, 'light', [(.9, 3.5), (1.14, 3.6), (1.14, 4.3), (.9, 4.4)], (m, KY + 4.6, T(BAY0) - .1), (0, 0, 1), 36, 0); s.lathe(p, 'gun', [(.9, 1.4), (1.3, 1.2), (1.3, 0)], (m, KY + 4.6, T(BAY0) - .1), (0, 0, 1), 20, .05)
        for i in range(9): s.box(p, 'ink', m - 9 + i * 2.1, m - 7.8 + i * 2.1, KY + 6.5, KY + 6.68, T(6), T(11), edge=.03)
    slab(s, p, 'gun', -KX + 6, KX - 6, KH - .4, KH + 2.4, .4, KY + .6, .6, .15); box(s, p, 'light', -KX + 7, KX - 7, KY + .5, KY + .9, KH + .5, KH + 1.2, .12)


def switch(s):
    p = 'switch'; z = T(HZ)
    slab(s, p, 'gun', -11, 11, HZ - 18, HZ + 18, 0, .8, 1.4, .16); slab(s, p, 'plank', -9, 9, HZ - 16, HZ + 16, .7, 1.7, .5, .22)                                       # iron, and the slate on it
    frame(s, p, 'light', -10.2, 10.2, HZ - 17.2, HZ + 17.2, .95, .34)
    for x in (-8, 8):
        for q in (-14.8, 14.8): s.lathe(p, 'brass', [(0, 0), (0, .95), (.3, 1.0), (.65, .5), (.7, 0)], (x, 1.7, T(HZ + q)), (0, 1, 0), 14, .03)
    for x in (-4.6, 4.6):
        for q, m in ((0, .9), (9.4, .75), (-9.4, .75)):                                                          # the hinge's cheeks in the middle, the jaws over and under it
            c = z + T(q); s.box(p, 'brass', x - 1.7, x + 1.7, 1.6, 2.1, c - 2.0, c + 2.0, edge=.10); [s.box(p, 'brass', x + k * .62 - .16, x + k * .62 + .16, 2.0, 2.0 + (2.6 if q == 0 else 3.4), c - 1.2, c + 1.2, edge=.08) for k in (-1, 1)]
            [s.lathe(p, 'steel', [(0, 0), (0, .5), (.35, .5), (.4, 0)], (x + 1.2 * k, 2.1, c + 1.45 * j), (0, 1, 0), 6, .03) for k in (-1, 1) for j in (-1, 1)] if q else s.lathe(p, 'steel', [(-1.3, 0), (-1.3, .5), (1.3, .5), (1.3, 0)], (x, HOUT + .9, c), (1, 0, 0), 10, .04)
        tube(s, p, 'dark', [(x, 1.3, z - T(9.4) - 2), (x, 2.4, z - T(9.4) - 4), (x, 1.6, z - T(16) - 1.5), (x, .9, z - T(18) - 6), (x * .7, .5, z - T(18) - 14), (x * .6, .5, 4)], .55, 6)       # its two fat cables, down the wall
    # the strip of lamps' wells, first at the foot
    slab(s, p, 'gun', LX - 2.6, LX + 2.6, LZ0 - 3.6, LZ0 + 12 * LSTEP + 3.6, 0, .7, 1.2, .14)
    for i in range(13): s.lathe(p, 'steel', [(0, 0), (0, 1.95), (.4, 2.0), (.55, 1.7), (.4, 1.55), (.3, 0)], (LX, .65, T(LZ0 + i * LSTEP)), (0, 1, 0), 14, .03)
    for q in (LZ0 - 2.6, LZ0 + 12 * LSTEP + 2.6): s.screw(p, 'steel', (LX, .7, T(q)), (0, 1, 0), .4, .1)
    tube(s, p, 'steel', [(LX - 2.4, .5, z), (12.0, .5, z), (10.8, .5, z)], .5, 8)
    # what is thrown: two blades and the bar and grip across their ends. It points along +x here, its hinge at 0
    o = np.array(FAR['throw'], float); P = lambda x, y, zz: tuple(o + (x, y, zz))
    for y in (-4.6, 4.6): s.box('throw', 'brass', o[0] - 1.2, o[0] + BLADE - .8, o[1] + y - .32, o[1] + y + .32, o[2] - .95, o[2] + .95, edge=.10)
    s.box('throw', 'black', o[0] + BLADE - 2.2, o[0] + BLADE - .4, o[1] - 5.8, o[1] + 5.8, o[2] - 1.15, o[2] + 1.15, edge=.35); s.rod('throw', 'brass', P(BLADE - .6, 0, 0), P(BLADE + 1.6, 0, 0), .55, 12)
    s.lathe('throw', 'wood', [(-3.4, 0), (-3.4, .75), (-2.6, 1.05), (-1, .92), (0, 1.0), (1, .92), (2.6, 1.05), (3.4, .75), (3.4, 0)], P(BLADE + 2.2, 0, 0), (0, 1, 0), 20, .06)
    o = FAR['lamp']; s.lathe('lamp', 'light', [(0, 1.55), (.5, 1.5), (.95, 1.1), (1.2, .55), (1.28, 0)], o, (0, 1, 0), 18, 0)


MAKE = dict(vendor=vendor, guns=guns, switch=switch); LOOSE = dict(vendor=('coil', 'key'), guns=(), switch=('throw', 'lamp'))
NAME = dict(vendor='gadgetmachine', guns='gunkiosk', switch='tierswitch')


def main():
    what = sys.argv[1]; a = [x for x in sys.argv[2:] if not x.isdigit()] or list(MAKE); n = ([int(x) for x in sys.argv[2:] if x.isdigit()] or [1024])[0]
    if what != 'forge': import gold_print; return getattr(gold_print, what)(sys.modules[__name__], a)
    from forge2 import patina
    for k in a:                         # as pc.py does it, here: the paint, and beside it what the surface is like everywhere, for grime.py
        s = Shop(); MAKE[k](s); smooth.LOOSE = LOOSE[k]; plain = s._paint
        def both(ob, picture, size, samples, keys, wear, maps, loose, s=s): plain(ob, picture, size, samples, keys, wear, maps, loose); R = patina.raw(s, ob, size, 16, loose); R['keys'] = np.array(keys); np.savez_compressed(picture.replace('_raw.png', '_life.npz'), **R)
        s._paint = both; surf = s.finish(os.path.join(WORK, k + '_raw.png'), n, 24, wear=.7); np.savez(os.path.join(WORK, k + '.npz'), names=np.array(list(surf)), **{'%s_%d' % (q, i): v for q, t in surf.items() for i, v in enumerate(t)}); print(k, {q: len(v[3]) for q, v in surf.items()}, flush=True)


if __name__ == '__main__': main()
