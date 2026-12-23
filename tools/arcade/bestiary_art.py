#!/usr/bin/env python3
"""TOOL ONLY. THE BESTIARY's art (ArcadeSystems/zscript/rsqas/bestiary.zs), after the owner's picture THE CARD BINDER (2026-12-23 00:36: "we had
talked about some kind of posted besitary where you could keep tradk of what you've fought and how many times you've killed one or it's killed you").
An open binder in an oxblood frame, a card for each monster over rays in its tier's colours. It has hung in "a dirty pocket dimension arcade for untold
time" (his, the same night): the corners are rubbed, the frame is chipped, the pages are stained.

  python3 bestiary_art.py             writes ArcadeSystems/graphics/rsqas/bestiary/RQB*.png
  python3 bestiary_art.py <out.png>   and a preview of a full spread, laid out by the numbers bestiary.zs uses

THE SIZES (bestiary.zs has the same): the binder is 744 x 476 pixels, 150 x 80 map units; a card 208 x 376, four to one of the picture's own chunks.
"""
import io, math, os, random, sys, zipfile
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
GFX = os.path.join(REPO, 'ArcadeSystems', 'graphics', 'rsqas'); OUT = os.path.join(GFX, 'bestiary')

# each tier: the two colours its rays take in turn, its floor, its line
TIERS = [('COMMON', (208, 184, 120), (200, 192, 168), (62, 56, 44)), ('GREEN', (40, 150, 32), (76, 190, 44), (16, 48, 14)), ('BLUE', (8, 60, 168), (28, 96, 212), (6, 18, 58)),
         ('PURPLE', (116, 24, 168), (160, 48, 212), (38, 10, 58)), ('CYAN', (16, 150, 176), (64, 200, 212), (8, 48, 60)), ('BROWN', (108, 62, 26), (142, 88, 40), (40, 24, 12)),
         ('YELLOW', (204, 160, 8), (240, 200, 40), (66, 48, 8)), ('FIREBLU', (208, 0, 200), (64, 120, 208), (44, 8, 72)), ('GRAY', (92, 94, 106), (128, 130, 144), (36, 36, 44)),
         ('RED', (120, 0, 0), (196, 24, 8), (44, 0, 6)), ('ABYSS', (40, 14, 110), (72, 34, 170), (16, 6, 46)), ('BLACK', (44, 6, 32), (84, 12, 56), (18, 4, 16)),
         ('WHITE', (232, 224, 204), (248, 244, 236), (92, 88, 92))]
EDGE = [((74, 66, 88), (50, 43, 62)), ((200, 132, 64), (140, 84, 38)), ((188, 196, 220), (122, 130, 160)), ((255, 238, 64), (206, 160, 20))]     # plain, bronze, silver, gold
FAMILY = ['ZOMBIEMAN', 'SHOTGUNNER', 'CHAINGUNNER', 'IMP', 'DEMON', 'SPECTRE', 'LOST SOUL', 'CACODEMON', 'PAIN|ELEMENTAL', 'HELL KNIGHT', 'BARON', 'REVENANT', 'MANCUBUS', 'ARACHNOTRON', 'ARCH-VILE', 'CYBERDEMON', 'MASTERMIND', 'SS']
SHOWN = ['POSSA1', 'SPOSA1', 'CPOSA1', 'TROOA1', 'SARGA1', 'SCTRA1', 'SKULA1', 'HEADA1', 'PAINA1', 'BOS2A1C1', 'BOSSA1', 'SKELA1D1', 'FATTA1', 'BSPIA1D1', 'VILEA1D1', 'CYBRA1', 'SPIDA1D1', '']
CW, CH, PIC = 208, 376, 264               # a card, and where its picture ends and its words begin
CX = [32, 146, 260, 390, 504, 618]; CY = [26, 242]        # the cards' corners on the binder


def glyph(font, ch): return Image.open(os.path.join(GFX, 'RQC%s%03d.png' % (font, ord(ch)))).convert('RGBA')


def wide(s, k=1, gap=8): return sum((gap if c == ' ' else 16) * k for c in s)


def text(im, s, font, x, y, k=1, gap=8):
    for c in s:
        if c == ' ': x += gap * k; continue
        g = glyph(font, c); g = g.resize((round(g.width * k), round(g.height * k)), Image.NEAREST); im.alpha_composite(g, (round(x), round(y))); x += g.width
    return x


def mix(a, b, t): return tuple(int(p * (1 - t) + q * t) for p, q in zip(a, b))


def card(tier, edge, known=True):
    """52 x 94 chunks, four pixels each"""
    n, a, b, floor = TIERS[tier]; r = random.Random(tier * 7 + 3); w, h, p = CW // 4, CH // 4, PIC // 4
    if not known: a, b, floor = [mix(tuple([sum(c) // 3] * 3), c, .55) for c in (a, b, floor)]; a, b, floor = mix(a, (14, 11, 20), .80), mix(b, (14, 11, 20), .72), mix(floor, (10, 8, 14), .7)
    im = Image.new('RGBA', (w, h), (8, 7, 12, 255)); px = im.load(); hz = p - 9; line = mix(b, (255, 255, 255), .15 if known else 0)
    for y in range(2, p):
        for x in range(2, w - 2):
            if y >= hz: c = floor
            else:
                t = math.atan2((y - 31) * 1.0, x - w / 2 + .5) / (2 * math.pi) * 18 + .5; c = a if int(math.floor(t)) % 2 else b
                if y in (hz - 4, hz - 2) and (x + y // 2) % 2: c = mix(c, floor, .85)          # the far edge of the floor, dithered
                if y == hz - 1 and r.random() < .3: c = mix(c, floor, .6)
            px[x, y] = c + (255,)
    for x in range(2, w - 2): px[x, p] = line + (255,)
    e, d = EDGE[edge]
    for y in range(h):
        for x in range(w):
            m = min(x, y, w - 1 - x, h - 1 - y)
            if m < 2: px[x, y] = (e if m == 0 or x + y * .55 < 40 else mix(e, d, .55)) + (255,)
    for i in range(9):                    # the edge has been handled
        s = r.randrange(4); q = r.randrange(3, 49 if s < 2 else 90); l = r.randrange(1, 4)
        for j in range(l):
            x, y = [(q + j, 0), (q + j, h - 1), (0, q + j), (w - 1, q + j)][s]
            if 0 <= x < w and 0 <= y < h: px[x, y] = d + (255,)
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)): px[x, y] = (0, 0, 0, 0)
    im = im.resize((CW, CH), Image.NEAREST)
    if known: text(im, 'KILLED', 'W', 12, 318); text(im, 'KILLED BY', 'W', 12, 344)          # (his words, 2026-12-23 01:05)
    else:
        t = Image.new('RGBA', im.size); text(t, '???', 'W', CW // 2 - 24, 280); im.alpha_composite(Image.composite(Image.new('RGBA', im.size, (122, 112, 146, 255)), Image.new('RGBA', im.size), t.getchannel('A').point(lambda v: 255 if v > 200 else 0)))
    return im


def binder():
    w, h = 372, 238; r = random.Random(11); im = Image.new('RGBA', (w, h)); px = im.load(); A, B, P = (142, 62, 44), (78, 28, 24), (30, 24, 36)
    for y in range(h):
        for x in range(w):
            m = min(x, y, w - 1 - x, h - 1 - y)
            if m < 2: c = A if (x + y) % 97 > 3 else mix(A, B, .6)
            elif m < 7: c = B if m < 6 else (48, 17, 17)
            else:
                c = P; f = abs(x - w / 2)
                if f < 9: c = mix(P, (12, 9, 16), (9 - f) / 12)                 # the fold
                elif m < 9: c = (20, 15, 25)
            px[x, y] = c + (255,)
    for i in range(70):                   # chips out of the frame, down to the board under it
        s = r.randrange(4); q = r.randrange(8, (w if s < 2 else h) - 12); d = r.choice((0, 0, 1, 1, 3, 5)); l = r.randrange(1, 6); c = r.choice(((176, 100, 66), (48, 16, 16), (56, 20, 18), (108, 46, 34)))
        for j in range(l):
            x, y = [(q + j, d), (q + j, h - 1 - d), (d, q + j), (w - 1 - d, q + j)][s]; px[min(x, w - 1), min(y, h - 1)] = c + (255,)
    for x, y, sx, sy in ((0, 0, 1, 1), (w - 1, 0, -1, 1), (0, h - 1, 1, -1), (w - 1, h - 1, -1, -1)):          # the corners, rubbed
        for i in range(9):
            for j in range(9 - i):
                if i + j < 2: px[x + i * sx, y + j * sy] = (0, 0, 0, 0)
                elif r.random() < .5: px[x + i * sx, y + j * sy] = mix(px[x + i * sx, y + j * sy][:3], (188, 128, 92), .4) + (255,)
    for cx, cy, rr in ((62, 214, 17), (300, 24, 13), (212, 122, 15)):              # where a glass stood
        for t in range(260):
            q = t / 260 * 2 * math.pi; x, y = int(cx + rr * math.cos(q)), int(cy + rr * math.sin(q))
            if 8 < x < w - 8 and 8 < y < h - 8 and r.random() < .7: px[x, y] = mix(px[x, y][:3], (70, 48, 40), .5) + (255,)
    for i in range(520):
        x, y = r.randrange(9, w - 9), r.randrange(9, h - 9); px[x, y] = mix(px[x, y][:3], r.choice(((60, 50, 70), (10, 8, 14))), .45) + (255,)
    d = ImageDraw.Draw(im)
    for y in CY:
        for x in CX: d.rectangle((x // 2 - 1, y // 2 - 1, x // 2 + 52, y // 2 + 94), fill=(42, 35, 54, 255)); d.rectangle((x // 2, y // 2, x // 2 + 51, y // 2 + 93), fill=(16, 12, 21, 255))
    for y in (32, 118, 204): d.rectangle((w // 2 - 4, y - 6, w // 2 + 3, y + 6), fill=(186, 186, 198, 255)); d.rectangle((w // 2 - 4, y + 5, w // 2 + 3, y + 6), fill=(118, 116, 134, 255)); d.rectangle((w // 2 - 2, y - 3, w // 2 + 1, y + 3), fill=(80, 76, 104, 255))
    return im.resize((w * 2, h * 2), Image.NEAREST)


def band(h, under, s=None):
    """the black strip over the binder, its name on it, or the one under it: an orange line on the binder's side"""
    im = Image.new('RGBA', (800, h), (6, 5, 9, 255)); d = ImageDraw.Draw(im); y = h - 2 if under else 0; d.rectangle((0, y, 799, y + 1), fill=(255, 158, 44, 255))
    if s:
        x = 400 - len(s) * 32
        for c in s: g = glyph('G', c); g = g.resize((64, 64), Image.NEAREST); im.alpha_composite(g, (x, (h - 66) // 2)); x += 64
    return im


def tab(right):
    im = Image.new('RGBA', (16, 44)); d = ImageDraw.Draw(im); d.rectangle((0, 1, 14, 42), fill=(142, 62, 44, 255)); d.rectangle((0, 3, 12, 40), fill=(78, 28, 24, 255))
    for i in range(8): d.line((3 + i, 14 + i, 3 + i, 29 - i), fill=(255, 238, 64, 255) if i < 4 else (255, 158, 44, 255))
    if not right: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im.resize((32, 88), Image.NEAREST)


# THE RIBBONS, strongest first (bestiary.zs Wears() has the rules). His names, 2026-12-23 01:05: "i'd rather it say Big Bad", and 01:13: 'never beath = "Untouchable",
# punching bag = "Glass Joe" = Rival can stay, Never Beaten = "Stomping On", maybe a few more, and we assume there can be more than one'.
RIBBON = ['BIG BAD', 'UNTOUCHABLE', 'GLASS JOE', 'RIVAL', 'STOMPING ON']


def ribbon(n):
    """124 x 26 chunks of two: red with split tails; black and gold with points; cracked glass; two colours clashing; a trodden green one, boots on its tails"""
    im = Image.new('RGBA', (124, 26)); d = ImageDraw.Draw(im); r = random.Random(n)
    A, D, hi, lo = [((196, 24, 20), (104, 8, 14), (255, 96, 60), (140, 12, 16)), ((34, 22, 48), (160, 104, 16), (255, 214, 64), (255, 170, 32)), ((36, 128, 158), (22, 74, 100), (214, 250, 255), (96, 206, 228)),
                    ((30, 78, 200), (14, 34, 104), (120, 176, 255), (18, 46, 128)), ((52, 118, 30), (62, 40, 22), (150, 214, 70), (30, 70, 18))][n]
    for x0, k in ((0, 1), (123, -1)):
        tail = (104, 8, 14) if n == 3 and k < 0 else D; X = lambda v: x0 + v * k
        if n == 1: d.polygon([(X(0), 16), (X(8), 7), (X(17), 7), (X(17), 25), (X(8), 25)], fill=tail)
        elif n == 2: d.polygon([(X(3), 7), (X(17), 7), (X(17), 25), (X(7), 25), (X(9), 20), (X(2), 17), (X(6), 12)], fill=tail)
        elif n == 4: d.rectangle(sorted((X(1), X(17))) [:1] + [7] + sorted((X(1), X(17)))[1:] + [25], fill=tail)
        else: d.polygon([(X(0), 7), (X(17), 7), (X(17), 25), (X(0), 25), (X(6), 16)], fill=tail)
        if n == 4:                        # a sole and a heel
            q = (150, 112, 66); d.rectangle(sorted((X(3), X(6)))[:1] + [10] + sorted((X(3), X(6)))[1:] + [17], fill=q); d.rectangle(sorted((X(3), X(6)))[:1] + [20] + sorted((X(3), X(6)))[1:] + [22], fill=q)
    d.rectangle((9, 1, 114, 20), fill=A)
    if n == 3: d.polygon([(66, 1), (114, 1), (114, 20), (58, 20)], fill=(200, 28, 22)); d.line((66, 1, 58, 20), fill=(255, 238, 64), width=2)
    d.line((9, 2, 114, 2), fill=hi); d.line((9, 19, 114, 19), fill=lo)
    if n == 1: d.line((9, 4, 114, 4), fill=(120, 78, 20)); d.line((9, 17, 114, 17), fill=(120, 78, 20))
    if n == 2:
        for x in (22, 28, 88): d.line((x, 3, x - 7, 18), fill=(78, 176, 204))
        for x, y in ((14, 3), (106, 18), (100, 3)):          # cracks
            for i in range(14):
                d.point((x, y), fill=(226, 252, 255)); x += r.choice((-1, 0, 1)); y += 1 if y < 10 or (y < 18 and i % 2) else 0
        for q in ((9, 1), (10, 1), (9, 2), (114, 19), (114, 20), (113, 20), (60, 20), (61, 20)): im.putpixel(q, (0, 0, 0, 0))
    if n == 4:
        for i in range(60): im.putpixel((r.randrange(9, 115), r.randrange(3, 19)), r.choice(((38, 86, 24), (92, 68, 36))) + (255,))
    im = im.resize((248, 52), Image.NEAREST); text(im, RIBBON[n], 'W', 124 - wide(RIBBON[n]) // 2, 14); return im


def ribbons(k, by, most, third):
    """as bestiary.zs Wears()"""
    return [i for i, y in enumerate((by >= 3 and by == most, by >= 2 and k == 0, k >= 50 and k >= third and by * 100 < k * 3, k >= 5 and by >= 5 and abs(k - by) * 4 <= max(k, by), k >= 25 and by == 0)) if y]


def plate():
    im = Image.new('RGBA', (152, 46), (142, 62, 44, 255)); d = ImageDraw.Draw(im); d.rectangle((2, 2, 149, 43), fill=(78, 28, 24, 255)); d.rectangle((4, 4, 147, 41), fill=(12, 9, 16, 255))
    for i, c in enumerate(((214, 196, 150), (176, 156, 112), (214, 196, 150))): d.polygon([(8 + i * 5, 31 + i % 2), (12 + i * 5, 32 - i % 2), (12 + i * 5, 40 - i % 2), (8 + i * 5, 39 + i % 2)], fill=c)     # a folded map, for where he first saw it
    d.line((10, 37, 13, 34), fill=(120, 60, 40)); d.line((13, 34, 16, 36), fill=(120, 60, 40)); d.line((18, 34, 20, 36), fill=(208, 24, 20)); d.line((18, 36, 20, 34), fill=(208, 24, 20))
    im = im.resize((304, 92), Image.NEAREST); text(im, 'SEEN', 'W', 16, 38); return im


def label(s, h=32):
    im = Image.new('RGBA', (CW, h)); ls = s.split('|')
    for i, l in enumerate(ls): text(im, l, 'W', (CW - wide(l)) // 2, i * 17 if len(ls) > 1 else (h - 16) // 2)
    return im


def bake():
    os.makedirs(OUT, exist_ok=True); all_ = {'RQBFRAME': binder(), 'RQBHEAD': band(72, True, 'BESTIARY'), 'RQBFOOT': band(38, False), 'RQBTABL': tab(False), 'RQBTABR': tab(True), 'RQBPLATE': plate()}
    for t in range(13):
        for e in range(4): all_['RQBC%02d%d' % (t, e)] = card(t, e)
        all_['RQBC%02d4' % t] = card(t, 0, False); all_['RQBT%02d' % t] = label(TIERS[t][0], 16)
    for n in range(5): all_['RQBR%d' % n] = ribbon(n)
    for i, f in enumerate(FAMILY): all_['RQBN%02d' % i] = label(f)
    for n, im in all_.items(): im.save(os.path.join(OUT, n + '.png'), optimize=True)
    return all_


# ---- the preview: his spread, as bestiary.zs lays it
def sprite(tier, fam):
    nm = ('Common', 'Green', 'Blue', 'Purple', 'Cyan', 'Brown', 'Yellow', 'FireBlu', 'Gray', 'Red', 'Abyss', 'Black', 'White')[tier]; z = zipfile.ZipFile(os.path.join(REPO, 'pk3', 'RSQ_BabelTiers_%s.pk3' % nm))
    return Image.open(io.BytesIO(z.read([n for n in z.namelist() if n.rsplit('/', 1)[-1] == SHOWN[fam] + '.png'][0]))).convert('RGBA')


def number(im, n, font, right, y, most):
    s = str(n); k = min(1, most / (16 * len(s))); x = right - 16 * k * len(s)
    text(im, s, font, x, y + 8 - 8 * k, k)


def dealt(art, fam, tier, kills, deaths, rib=()):
    known = kills + deaths > 0; im = art['RQBC%02d%d' % (tier, (3 if kills >= 200 else 2 if kills >= 50 else 1 if kills >= 10 else 0) if known else 4)].copy(); sp = sprite(tier if known else 0, fam)
    k = min(184 / sp.width, 212 / (sp.height * 1.2), 4); sp = sp.resize((round(sp.width * k), round(sp.height * k * 1.2)), Image.NEAREST)
    if not known: sp = Image.merge('RGBA', [sp.getchannel('A').point(lambda v: 0)] * 3 + [sp.getchannel('A')])
    im.alpha_composite(sp, (CW // 2 - sp.width // 2, 254 - sp.height))
    if known:
        im.alpha_composite(art['RQBN%02d' % fam], (0, 274)); number(im, kills, 'Y', 198, 318, 100); number(im, deaths, 'R', 198, 344, 46)
    if rib:
        up = 12 + 44 * (len(rib) - 1); o = Image.new('RGBA', (248, CH + up)); o.alpha_composite(im, (20, up)); im = o
        for i in range(len(rib) - 1, -1, -1): im.alpha_composite(art['RQBR%d' % rib[i]], (0, 44 * i))
    return im


def preview(art, path):
    S = 2; W, H = 1000 * S, 640 * S; im = Image.new('RGBA', (W, H), (20, 14, 30, 255)); fx, fy = 128, 90; put = lambda p, x, y, k: im.alpha_composite(p.resize((round(p.width * k * S), round(p.height * k * S)), Image.NEAREST), (round(x * S), round(y * S)))
    put(art['RQBHEAD'], fx - 28, 12, 1); put(art['RQBFRAME'], fx, fy, 1); put(art['RQBTABL'], fx - 32, fy + 194, 1); put(art['RQBTABR'], fx + 744, fy + 194, 1); put(art['RQBFOOT'], fx - 28, fy + 482, 1)
    s = '37 OF 221'; t = Image.new('RGBA', (len(s) * 16, 16)); text(t, s, 'W', 0, 0, 1, 16); put(t, fx + 372 - len(s) * 12, fy + 490, 1.5)
    hand = [(0, 0, 214, 6), (1, 1, 61, 3), (3, 2, 88, 12), (3, 7, 18, 21), (4, 9, 23, 2), (7, 3, 9, 1), (7, 4, 52, 0), (10, 10, 0, 5), (12, 6, 11, 1), (15, 11, 1, 104), (16, 0, 0, 0), (14, 12, 0, 0)]
    most, third = max(q[3] for q in hand), sorted(q[2] for q in hand)[-3]
    for i, (f, t, k, d) in enumerate(hand):
        rb = ribbons(k, d, most, third)[:1]; c = dealt(art, f, t, k, d, rb); o = (20, 12) if rb else (0, 0); put(c, fx + CX[i % 6] - o[0] / 2, fy + CY[i // 6] - o[1] / 2, .5)
    im.save(path)
    big = Image.new('RGBA', (440, 570), (20, 14, 30, 255)); big.alpha_composite(dealt(art, 3, 7, 18, 21, ribbons(18, 21, 21, 50)), (90, 10)); p = art['RQBPLATE'].copy(); p.alpha_composite(art['RQBT07'], (48, 14)); number(p, 41, 'Y', 288, 38, 180); number(p, 'MAP07', 'Y', 288, 62, 128); big.alpha_composite(p, (62, 450)); big.save(path.replace('.png', '_big.png'))


if __name__ == '__main__':
    a = bake()
    if len(sys.argv) > 1: preview(a, sys.argv[1])
