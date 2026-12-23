#!/usr/bin/env python3
"""TOOL ONLY. THE BAR's pictures (ArcadeSystems/zscript/rsqas/bar.zs; owner 2026-12-23: "a bar? chairs? a PoS system?"): what a drink does, drawn, not
written, one little picture a monster tier; the register's screen; the rag; the wet spot a dropped glass leaves. Chunky pixels, a black edge.

  python3 bar_art.py             writes ArcadeSystems/graphics/rsqas/bar/RQBR*.png
  python3 bar_art.py <out.png>   and a sheet of them all, to look at
"""
import math, os, struct, sys, zlib
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.normpath(os.path.join(HERE, '..', '..')); OUT = os.path.join(REPO, 'ArcadeSystems', 'graphics', 'rsqas', 'bar')
# the tiers' colours: tools/arcade/forge/neon.py TIERS (and bar.zs Tint)
TIERS = [(214, 178, 128), (92, 242, 60), (62, 124, 255), (208, 66, 255), (70, 236, 255), (190, 112, 50), (255, 196, 32), (255, 106, 24), (176, 178, 190), (255, 40, 30), (116, 66, 255), (226, 30, 122), (255, 246, 222)]
# a letter is a colour: o the tier's own, h its light, d its dark, w white, r red, b blue, k black, g gold
ICON = [
    # Common: a heart, and a little more
    ['...........hh...', '...........hh...', '..rrr..rrhhhhhh.', '.rwwrrrrrhhhhhh.', '.rwrrrrrrrrhh...', 'rrwrrrrrrrrhh...', 'rrrrrrrrrrrrr...', 'rrrrrrrrrrrrr...', '.rrrrrrrrrrr....', '..rrrrrrrrr.....', '...rrrrrrr......', '....rrrrr.......', '.....rrr........', '......r.........'],
    # Green: a heart that fills, drop by drop
    ['.......h........', '......hoo.......', '......hoo.......', '.....hoooo......', '.....hoooo......', '......ooo.......', '................', '...rrr...rrr....', '..rwwrr.rrrrr...', '..rwrrrrrrrrr...', '..ooooooooooo...', '...ooooooooo....', '....ooooooo.....', '.....ooooo......', '......ooo.......', '.......o........'],
    # Blue: a bolt
    ['........hhhh....', '.......hhoo.....', '......hhoo......', '.....hhoo.......', '....hhoooooo....', '...hhooooooo....', '...hhhhooo......', '......hoo.......', '.....hoo........', '.....ho.........', '....ho..........', '....h...........'],
    # Purple: one shot more
    ['..hh......hh....', '.hhoo....hhoo...', '.hooo....hooo...', '.hooo....hooo...', 'hoooog..hoooog..', 'gwgggg..gwgggg..', 'gwgggg..gwgggg..', 'gwgggg..gwgggg..', 'gwgggg..gwgggg..', 'gwgggg..gwgggg..', 'gggggg..gggggg..', '................', 'gggggg..gggggg..'],
    # Cyan: a snowflake
    ['......h.h.......', '..h....h....h...', '..ho...o...oh...', '.hhoo..o..oohh..', '....oo.o.oo.....', '..h...ooo...h...', '...h..ooo..h....', 'h.oooooooooooo.h', '...h..ooo..h....', '..h...ooo...h...', '....oo.o.oo.....', '.hhoo..o..oohh..', '..ho...o...oh...', '..h....h....h...', '......h.h.......'],
    # Brown: the heart that comes back
    ['................', '..rrr...rrr.....', '.rwwrr.rrrrr....', '.rwrrrhrrrrr....', 'rrrrrrhrrrrrr...', 'rrrrrhhhrrrrr...', 'hhhhhhrhrrhhhhh.', 'rrrrrrrhhhrrr...', '.rrrrrrrhrrr....', '..rrrrrrhrr.....', '...rrrrrrr......', '....rrrrr.......', '.....rrr........', '......r.........'],
    # Yellow: fire, behind a shield
    ['wwwwwwwwwwwwww..', 'w.....r......w..', 'w....rr..r...w..', 'w....rrr.rr..w..', 'w.r.rrorrrr..w..', 'w.rrrooorrr..w..', 'w.rroohorrrr.w..', 'w.rroohhoorr.w..', '.wrroohhhorrw...', '.wrroohhhorrw...', '..wrroohoorw....', '...wwrrrrww.....', '.....wwww.......'],
    # FireBlu: a flame of two colours, a bolt in it
    ['.......r........', '......rrb.......', '..r...rrbb......', '..rr.rrobb..b...', '..rrrrowwbbbb...', '.rrrroowbbbbb...', '.rrroowwbhbbb...', '.rrroowwwwhbb...', '.rrrooohwwhbb...', '.rrrooowwhhbb...', '..rrroowhhbb....', '...rrrowhbb.....', '....rrrbbb......'],
    # Gray: armour
    ['.hh........oo...', '.hhhooooooooo...', '.hhoooooooodd...', '.hhoooooooodd...', '.hhooooooooddd..', '..hhooooooodd...', '..hhooddooodd...', '..hhoddddoodd...', '...hhoddoodd....', '...hhooooodd....', '....hooooodd....', '.....hooodd.....', '......hod.......'],
    # Red: a fist
    ['..hhh.hh.hh.....', '.hooohoohooh....', '.hooohoohoohhh..', '.hooohoohoohooh.', '.hooohoohoohooh.', '.dddddddddohooh.', '.hhhhhhhoooooo..', '.hoooooooooooo..', '.dddddddoooooo..', '..oooooooooood..', '...ooooooooodd..', '...oooooooood...', '...wwwwwwwwww...', '...wwwwwwwwww...'],
    # Abyss: a ghost
    ['.....hhhhh......', '...hhooooohh....', '..hooooooooo....', '..hokkookkoo....', '.hookwookwooo...', '.hookkookkooo...', '.hoooooooooood..', '.hoooookkooood..', '.hoooookkooood..', '.hooooooooooood.', '.hoooooooooooood', '.hoo.oooo.oood..', '.ho...oo...od...', '..............d.'],
    # Black: a skull
    ['....wwwwwww.....', '..wwwwwwwwwww...', '.wwwwwwwwwwwww..', '.wwwwwwwwwwwww..', '.wkkkwwwwwkkkw..', '.wkookwwwkookw..', '.wkookwwwkookw..', '.wwkkwwkwwkkww..', '..wwwwkkkwwww...', '...wwwwwwwww....', '...wkwkwkwkw....', '...wkwkwkwkw....', '....w.w.w.w.....'],
    # White: the star with everything in it
    ['.......w........', '......www.......', '......wgw.......', '.....wwgww......', 'wwwwwwgggwwwwww.', '.wwgrrggggbbgw..', '..wgrrrggbbbw...', '...wgrrrbbbw....', '...wggrrbbgw....', '...wgggrbggw....', '..wwggwwwggww...', '..wgww...wwgw...', '.www.......www..', '.w...........w..'],
]
COIN = ['....gggggg....', '..gghhhhhhgg..', '.ghhhggggggdg.', '.ghggghhgggdg.', 'ghhgghhhhgggdg', 'ghggghggggggdg', 'ghggghhhhgggdg', 'ghgggggghgggdg', 'ghggghhhhgggdg', '.ggggghhgggdg.', '.ggggggggggdg.', '..ggddddddgg..', '....gggggg....']
CAR = ['.......wwww.......', '.....hbbwbbb......', '...ohbbbwbbboo....', '.oooooooooooooooo.', 'wooooohhhhhhooooor', 'oooooooooooooooood', 'dokkoooooooookkodd', '.kwwkdddddddkwwk..', '..kk.........kk...']                 # it drives to the left
BOX = ['oooooooooooooo', 'ohhhhhhhhhhhdo', 'ohooooooooootd'.replace('t', 'd'), 'dddddddddddddd', 'ohooowwwwooodd', 'ohooowwwwooodd', 'ohwwwwwwwwwwdd', 'ohwwwwwwwwwwdd', 'ohooowwwwooodd', 'ohooowwwwooodd', 'odddddddddddd.']


def mix(a, b, t): return tuple(int(p * (1 - t) + q * t) for p, q in zip(a, b))


def draw(rows, c, k=1):
    """a picture of letters, a black edge round it, k pixels to a letter"""
    pal = dict(o=c, h=mix(c, (255, 255, 255), .55), d=mix(c, (0, 0, 0), .5), w=(255, 255, 255), r=(255, 44, 40), b=(62, 124, 255), k=(10, 8, 16), g=(255, 190, 40)); w = max(map(len, rows)) + 2; h = len(rows) + 2; im = Image.new('RGBA', (w, h))
    P = [(x + 1, y + 1, pal[ch]) for y, r in enumerate(rows) for x, ch in enumerate(r) if ch != '.']
    for x, y, _ in P: [im.putpixel((x + i, y + j), (6, 4, 12, 255)) for i in (-1, 0, 1) for j in (-1, 0, 1)]
    for x, y, q in P: im.putpixel((x, y), q + (255,))
    return im.crop(im.getbbox()).resize([v * k for v in im.crop(im.getbbox()).size], Image.NEAREST)


def save(im, name, at=None):
    os.makedirs(OUT, exist_ok=True); f = os.path.join(OUT, name + '.png'); im.save(f)
    if at:                                      # where its actor stands in it (grAb), as gen_art.py does
        d = open(f, 'rb').read(); c = b'grAb' + struct.pack('>ii', *at); open(f, 'wb').write(d[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + d[33:])
    return name, im


def screen(split):
    """the register's glass, 114 by 72: a dark picture tube, its lines, and four windows or one"""
    im = Image.new('RGBA', (114, 72), (4, 16, 16, 255)); d = ImageDraw.Draw(im)
    for y in range(0, 72, 2): d.line((0, y, 113, y), fill=(6, 26, 25, 255))
    for x0, y0 in ([(2, 2), (58, 2), (2, 37), (58, 37)] if split else []): d.rectangle((x0, y0, x0 + 53, y0 + 32), outline=(24, 150, 140, 255)); d.rectangle((x0 + 1, y0 + 1, x0 + 52, y0 + 31), outline=(8, 60, 58, 255))
    if not split: d.rectangle((2, 2, 111, 69), outline=(24, 150, 140, 255)); d.rectangle((4, 4, 109, 67), outline=(8, 60, 58, 255))
    return im


def main():
    all_ = [save(draw(r, TIERS[i], 2), 'RQBRI%02d' % i) for i, r in enumerate(ICON)]
    for n, im in all_: save(im, n, (im.width // 2, im.height))
    coin = draw(COIN, (255, 190, 40)); all_ += [save(coin, 'RQBRCOIN'), save(draw(BOX, (70, 200, 160), 2), 'RQBRBOX'), save(screen(True), 'RQBRSCR4'), save(screen(False), 'RQBRSCR1')]
    car = draw(CAR, (255, 60, 40), 2); all_.append(save(car, 'RQBRCAR', (car.width // 2, car.height)))
    # what one of them has on: a birthday's paper hat, a bandage, the bartender's towel (each stands on its foot's middle)
    for n, rows, c in (('HAT', ['.....w.....', '....wgw....', '.....r.....', '....rbr....', '....bbb....', '...rrrrr...', '...gbbbg...', '..rrrrrrr..', '..bbbgbbb..', '.rrgrrrgrr.', 'wwwwwwwwwww'], (255, 80, 60)), ('BAND', ['...wwwwwwwwwwwww..', '.wwwhwwwwwhwwwwww.', 'wwwwwwrrwwwwwwwwww', 'wwhwwrrrrwwwhwwwww', '.wwwwwrrwwwwwwwww.', '...wwwwwwwwwwhw...', '............www...', '.............ww...'], (214, 206, 190)), ('TOWL', ['wwwww..............', 'whhhww.............', 'wwwwwwwww..........', 'bbwwwwwwwwwwww.....', 'wwbbbwwwwwwwwwww...', '..wwwbbbwwwwwwwww..', '....wwwwbbbwwwwww..', '..........wwbbwww..', '............wwwww..', '............wwwww..', '............bbbbb..', '............wwwww..', '............w.w.w..'], (206, 206, 214))):
        j = draw(rows, c, 1); all_.append(save(j, 'RQBR' + n, (j.width // 2, j.height)))
    x = Image.new('RGBA', (54, 33)); d = ImageDraw.Draw(x); d.rectangle((0, 0, 53, 32), fill=(4, 10, 10, 170))            # sold: crossed out
    for w, c in ((9, (6, 4, 12, 255)), (5, (255, 40, 30, 255))): d.line((10, 5, 43, 27), fill=c, width=w); d.line((43, 5, 10, 27), fill=c, width=w)
    all_.append(save(x, 'RQBRSOLD'))
    rag = Image.new('RGBA', (24, 18))                                                                                  # the rag, from above
    for y in range(18):
        for q in range(24):
            if ((q - 12) / 12) ** 2 + ((y - 9) / 9) ** 2 < 1 - .22 * (math.sin(q * 1.7) * math.cos(y * 1.3) + 1) / 2: rag.putpixel((q, y), mix((214, 206, 188), (120, 104, 84), (.5 + .5 * math.sin(q * .9 + y * .7)) * .8) + (255,) if (q // 4) % 3 else (176, 58, 50, 255))
    all_.append(save(rag, 'RQBRRAG', (12, 9)))
    p = Image.new('RGBA', (48, 48))                                                                                    # a wet spot, white: bar.zs gives it the drink's colour
    B = [(24, 24, 13), (14, 18, 6), (34, 31, 7), (30, 13, 5), (15, 33, 5), (41, 20, 2.6), (7, 27, 2.4), (24, 43, 2.6), (39, 41, 1.8), (9, 8, 1.8)]
    for y in range(48):
        for q in range(48):
            m = max(1 - math.hypot(q + .5 - a, y + .5 - b) / r for a, b, r in B)
            if m > 0: p.putpixel((q, y), (255, 255, 255, 255 if m < .25 else 170))
    all_.append(save(p, 'RQBRWET', (24, 24)))
    if len(sys.argv) > 1:
        S = Image.new('RGBA', (900, 420), (30, 26, 44, 255)); x = y = 10; hi = 0
        for n, im in all_:
            j = im.resize((im.width * 3, im.height * 3), Image.NEAREST)
            if x + j.width > 890: x = 10; y += hi + 10; hi = 0
            S.alpha_composite(j, (x, y)) if y + j.height < 420 and x + j.width < 900 else None; x += j.width + 10; hi = max(hi, j.height)
        S.save(sys.argv[1])
    print('%d pictures in %s' % (len(all_), OUT))


if __name__ == '__main__': main()
