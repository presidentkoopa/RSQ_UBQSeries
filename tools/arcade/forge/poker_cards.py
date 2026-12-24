#!/usr/bin/env python3
"""TOOL ONLY. THE POKER MACHINE'S PICTURES (owner 2026-12-23 12:27: "our poker game can have our monsters? ... they could be animated like that demo cyberdemon was!").
Thirteen ranks, each a monster; four suits, each one of our painted colors. Writes ArcadeSystems/models/rsqas/poker/ (faces, monsters, back, screen, numbers, buttons),
ArcadeSystems/GLDEFS.poker and ArcadeSystems/MODELDEF.poker.

    poker_cards.py [quick] [picture.png]       quick: leave the aces as they are; a picture: also draw the whole screen as a still

HOW A CARD LIVES. Its skin is the plain card with its rank. Its monster is a second picture that shaders/rsqas/pokercard.fp bends as tools/arcade/cutup/rollfilm.py's
alive() does, 4.6 seconds round, so there are no frames to load. The ace is the cutup rig's cyberdemon: 24 real frames on one sheet, each run into the next."""
import os, sys
import numpy as np, cv2
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..')); MOD = os.path.join(ROOT, 'ArcadeSystems')
SRC = os.environ.get('RSQ_REPO', '/home/claude/presidentkoopa/rsq_ubqseries'); SRC = SRC if os.path.isdir(os.path.join(SRC, 'MonsterRecolour')) else ROOT          # (the painted monsters are only in the whole repo)
OUT = os.path.join(MOD, 'models', 'rsqas', 'poker')
RANKS = '2 3 4 5 6 7 8 9 10 J Q K A'.split(); SUITS = 'red green blue purple'.split()
WHO = dict(zip(RANKS, 'SKULA1 POSSA1 SPOSA1 CPOSA1 BSPIA1D1 VILEA1D1 TROOA1 SARGA1 FATTA1 SKELA1D1 HEADA1 BOSSA1 CYBRA1'.split())); AIR = ('2', 'Q')
INK = dict(red=(226, 40, 30), green=(30, 170, 60), blue=(40, 90, 235), purple=(150, 60, 220))
W, H, S = 116, 196, 2                     # a card, and how fine it is painted
IN = (7, 7, 109, 189)                     # where the monster shows; under it a strip that tells the shader its height
SW, SH, SS = 640, 433, 1.6                # the screen, and how fine
CARDX = [12 + i * 125 for i in range(5)]; CARDY = 150
PAPER, NIGHT, SLOT = (233, 227, 206), (9, 8, 40), (9, 8, 40)
GOLD, CREAM = (255, 206, 70), (255, 240, 210)
dark = lambda s: tuple(int(v * .20 + 8) for v in INK[s])
os.makedirs(OUT, exist_ok=True)


def monster(suit, rank):
    n = WHO[rank] + '.png'
    for d in ('MonsterRecolour/rsrecolour', 'MonsterRecolour/babel/rsrecolour'):
        f = os.path.join(SRC, d, suit, n)
        if os.path.exists(f): im = Image.open(f).convert('RGBA'); return im.crop(im.getchannel('A').point(lambda v: 255 * (v > 40)).getbbox())
    raise SystemExit('no ' + suit + ' ' + n)


def word(s, h, col):
    ims = [Image.open(os.path.join(MOD, 'graphics/rsqas/RQCW%03d.png' % ord(c))).convert('RGBA') for c in s]; ims = [i.crop(i.getbbox()) for i in ims]; o = Image.new('RGBA', (sum(i.width for i in ims) + len(ims) - 1, max(i.height for i in ims))); x = 0
    for i in ims: o.paste(i, (x, 0), i); x += i.width + 1
    o = o.resize((max(1, round(o.width * 8)), o.height * 8), 0).resize((max(1, round(o.width * h / o.height)), h), Image.BOX); a = np.asarray(o).astype(np.float32); l = a[..., :3].max(2, keepdims=True) / 255; a[..., :3] = np.array(col) * (.30 + .70 * l); return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def save(im, name, colors=255): im.convert('RGB').quantize(colors, dither=Image.Dither.NONE).save(os.path.join(OUT, name + '.png'), optimize=True)


def rounded(w, h, r, fill, outline=None, width=0, back=SLOT):
    im = Image.new('RGB', (w * 4, h * 4), back); ImageDraw.Draw(im).rounded_rectangle((0, 0, w * 4 - 1, h * 4 - 1), r * 4, fill=fill, outline=outline, width=width * 4); return im


def face(rank, suit):
    s = S * 4; im = rounded(W * S, H * S, 9 * S, PAPER); d = ImageDraw.Draw(im); d.rounded_rectangle((5 * s, 5 * s, (W - 5) * s, (H - 5) * s), 6 * s, fill=dark(suit), outline=INK[suit], width=2 * s); im = im.resize((W * S, H * S), Image.LANCZOS).convert('RGBA')
    r = word(rank, 27 * S, CREAM); im.alpha_composite(r, (12 * S, 12 * S)); return im.convert('RGB')


def place(rank, a):                       # how large it stands, and where its head and its feet are
    q = min((W - 26 if rank not in AIR else W - 18) / a.width, (H - 52) / a.height); h = a.height * q; foot = H - 11 if rank not in AIR else (40 + H - 10 + h) / 2; return q, foot - h, foot


def canvas(rank, suit):
    a = monster(suit, rank); q, top, foot = place(rank, a); w, h = IN[2] - IN[0], IN[3] - IN[1]; k = 8; big = a.resize((round(a.width * q * k), round(a.height * q * k)), 0); o = Image.new('RGBA', (w * k, h * k), dark(suit)); o.alpha_composite(big, (max(0, (w * k - big.width) // 2), round((top - IN[1]) * k)))
    c = Image.new('RGB', (w * S, h * S + 20), (round(top / H * 255), round(foot / H * 255), 128 * (rank in AIR) + (RANKS.index(rank) * 4 + SUITS.index(suit)) * 2)); c.paste(o.resize((w * S, h * S), Image.BOX).convert('RGB'), (0, 0)); return c


COLS, ROWS, CW, CH = 6, 4, 152, 271       # the ace's sheet
def aces():
    sys.path.insert(0, os.path.join(SRC, 'tools/arcade/cutup')); from cyberdemon import Rig, idle, load; from cutrig import paint, PADX, PADT, PADB
    rig = Rig(); Q = 5; w, h = IN[2] - IN[0], IN[3] - IN[1]
    for suit in SUITS:
        a = load(suit, 'CYBRA1'); q = min((W - 26) / a.shape[1], (H - 52) / a.shape[0]); sheet = Image.new('RGB', (COLS * CW, ROWS * CH), dark(suit)); kx, ky = CW / w, CH / h
        for i in range(COLS * ROWS):
            m = rig.frame(idle(4.6 * i / (COLS * ROWS)), Q); s = paint(m, a).astype(np.float32); s[..., :3] *= rig.shade[..., None]; s = Image.fromarray(s.clip(0, 255).astype(np.uint8)); n = (round(s.width / Q * q * kx), round(s.height / Q * q * ky)); p = np.asarray(s).astype(np.float32); al = p[..., 3:] / 255
            p[..., :3] *= al; p = cv2.resize(p, n, interpolation=cv2.INTER_AREA); al = p[..., 3:] / 255; cell = np.zeros((CH, CW, 3), np.float32) + dark(suit); x0 = (CW - n[0]) // 2; y0 = round((H - 11 - IN[1]) * ky) - n[1] + round(PADB * q * ky)
            ya, yb, xa, xb = max(0, y0), min(CH, y0 + n[1]), max(0, x0), min(CW, x0 + n[0]); u = p[ya - y0:yb - y0, xa - x0:xb - x0]; v = al[ya - y0:yb - y0, xa - x0:xb - x0]; cell[ya:yb, xa:xb] = cell[ya:yb, xa:xb] * (1 - v) + u[..., :3]
            sheet.paste(Image.fromarray(cell.clip(0, 255).astype(np.uint8)), (i % COLS * CW, i // COLS * CH))
        save(sheet, 'mon_%s_A' % suit)


def back():
    s = S * 4; im = rounded(W * S, H * S, 9 * S, PAPER); d = ImageDraw.Draw(im); d.rounded_rectangle((5 * s, 5 * s, (W - 5) * s, (H - 5) * s), 6 * s, fill=(46, 10, 34)); m = Image.new('L', im.size); ImageDraw.Draw(m).rounded_rectangle((8 * s, 8 * s, (W - 8) * s, (H - 8) * s), 4 * s, fill=255); g = Image.new('RGB', im.size, (46, 10, 34)); e = ImageDraw.Draw(g)
    for k in range(-20, 32): x = k * 13 * s; e.line((x, 0, x + H * s, H * s), fill=(112, 26, 62), width=2 * s); e.line((x + H * s, 0, x, H * s), fill=(112, 26, 62), width=2 * s)
    c = (W / 2 * s, H / 2 * s); e.ellipse((c[0] - 34 * s, c[1] - 34 * s, c[0] + 34 * s, c[1] + 34 * s), fill=(46, 10, 34), outline=(214, 150, 60), width=2 * s); p = [(c[0] + 29 * s * np.sin(k * np.pi * .8), c[1] + 29 * s * np.cos(k * np.pi * .8)) for k in range(5)]        # (point down, as Doom's is)
    e.line([tuple(q) for q in p + p[:2]], fill=(214, 150, 60), width=int(2.4 * s), joint='curve'); im.paste(g, (0, 0), m); return im.resize((W * S, H * S), Image.LANCZOS)


# ---- the screen: nine hands, each drawn as five small cards, and what each pays
PAYS = [4000, 250, 125, 45, 30, 20, 15, 10, 5]         # (poker.zs PAYS: the same)
C = dict(r=INK['red'], g=INK['green'], b=INK['blue'], p=INK['purple'], w=(235, 228, 205), y=GOLD, o=(52, 50, 92))
ROWSP = [('yyyyy', (4, 6, 8, 10, 12), ('10', 'J', 'Q', 'K', 'A')), ('ggggg', (2, 4, 6, 8, 10), None), ('wwwwo', (0,) * 5, None), ('wwwyy', (0,) * 5, None), ('ppppp', (0,) * 5, None), ('rgbpr', (2, 4, 6, 8, 10), None), ('wwwoo', (0,) * 5, None), ('wwyyo', (0,) * 5, None), ('wwooo', (0,) * 5, ('J', 'J', None, None, None))]
def cellat(i): return 12 + (i // 3) * 208, 12 + (i % 3) * 43


def screen():
    k = 4; im = Image.new('RGB', (SW * k, SH * k), NIGHT); d = ImageDraw.Draw(im); R = lambda x, y, w, h, r, **a: d.rounded_rectangle((x * k, y * k, (x + w) * k, (y + h) * k), r * k, **a)
    for i, (cols, up, lab) in enumerate(ROWSP):
        x, y = cellat(i); R(x, y, 200, 38, 5, fill=(16, 15, 62))
        for j in range(5):
            n = up[j]; h = 24 if not n else 16 + n; cx, cy = x + 7 + j * 22, y + 32 - h; R(cx, cy, 19, h, 3, fill=C[cols[j]])
            if lab and lab[j]: w_ = word(lab[j], 11 * k if lab[j] != '10' else 9 * k, (60, 20, 10)); w_ = w_.resize((min(w_.width, 15 * k), w_.height)); a = np.asarray(w_).copy(); a[..., :3] = (34, 14, 30); w_ = Image.fromarray(a); im.paste(w_, (round(cx * k + (19 * k - w_.width) / 2), round(cy * k + 3 * k)), w_)
        t = 20 if PAYS[i] < 1000 else 16; n = word(str(PAYS[i]), t * k, GOLD); im.paste(n, ((x + 193) * k - n.width, round((y + 19 - t / 2) * k)), n)
    for x in CARDX: R(x - 1, CARDY - 1, W + 2, H + 2, 9, fill=(6, 5, 28))
    im = im.resize((round(SW * SS), round(SH * SS)), Image.LANCZOS); return im


def digits():
    for t, col in enumerate((CREAM, GOLD)):
        for n in range(10): c = Image.new('RGB', (40, 60), NIGHT); w_ = word(str(n), 52, col); w_ = w_.resize((min(w_.width, 38), 52)); c.paste(w_, ((40 - w_.width) // 2, 4), w_); save(c, 'num%d%d' % (t, n), 64)


def buttons():
    for nm, c in dict(hold0=(74, 62, 36), hold1=(222, 184, 96), hold2=(255, 236, 150), deal0=(58, 12, 10), deal1=(236, 54, 30)).items():          # out, lit, held
        y, x = np.mgrid[0:64, 0:64] / 63.; e = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)); k = .55 + .45 * np.clip(e / .16, 0, 1); k = k * (1.12 - .34 * np.hypot(x - .5, y - .45)); r = np.random.RandomState(3); g = cv2.resize(r.rand(9, 9).astype(np.float32), (64, 64), interpolation=cv2.INTER_CUBIC); k *= .92 + .10 * g; a = np.clip(np.array(c) * k[..., None], 0, 255); save(Image.fromarray(a.astype(np.uint8)), nm, 64)


# ---- the lumps
def lumps():
    g = ['// Written by tools/arcade/forge/poker_cards.py: the poker machine. Its cards breathe (shaders/rsqas/pokercard.fp); the ace is 24 frames on a sheet (pokerace.fp).',
         'HardwareShader Texture "models/rsqas/pokercab.jpg" { Shader "shaders/rsqas/neon.fp" Texture "glowmask" "models/rsqas/pokercab_glow.png" Texture "spill" "models/rsqas/pokercab_spill.png" }']
    for s in SUITS:
        for r in RANKS: g.append('HardwareShader Texture "models/rsqas/poker/face_%s_%s.png" { Shader "shaders/rsqas/%s.fp" Texture "monster" "models/rsqas/poker/mon_%s_%s.png" }' % (s, r, 'pokerace' if r == 'A' else 'pokercard', s, r))
    open(os.path.join(MOD, 'GLDEFS.poker'), 'w').write('\n'.join(g) + '\n')
    L = ['// Written by tools/arcade/forge/poker_cards.py: the poker machine (tools/arcade/forge/poker_cab.py; zscript/rsqas/poker.zs)']
    def model(cls, md3, frames, path='models/rsqas'):
        for skin, spr, fr in frames: L.extend(['Model %s' % cls, '{', '\tScale 1 1 1.2', '\tPath "%s"' % path, '\tModel 0 "%s.md3"' % md3, '\tSkin 0 "%s"' % skin, '\tDONTCULLBACKFACES', '\tFrameIndex %s "%s" 0 0' % (spr, chr(65 + fr)), '}'])
    model('RSQAS_PropPoker', 'pokercab', [('pokercab.jpg', 'BAL1', 0), ('pokercab_off.jpg', 'BAL1', 1)])
    P = 'models/rsqas/poker'; model('RSQAS_PokerGlass', 'glass', [('screen.png', 'BAL1', 0), ('far.png', 'BAL1', 1), ('dead.png', 'BAL1', 2)], P)
    model('RSQAS_PokerCard', 'card', [('face_%s_%s.png' % (s, r), 'BAL%d' % (1 + i // 2), i % 2 * 13 + j) for i, s in enumerate(SUITS) for j, r in enumerate(RANKS)] + [('back.png', 'BAL1', 26)], P)
    model('RSQAS_PokerHeld', 'held', [('gold.png', 'BAL1', 0)], P); model('RSQAS_PokerRow', 'row', [('gold.png', 'BAL1', 0)], P)
    model('RSQAS_PokerNum', 'num', [('num%d%d.png' % (t, n), 'BAL1', t * 10 + n) for t in (0, 1) for n in range(10)], P)
    model('RSQAS_PokerButton', 'button', [(n + '.png', 'BAL1', i) for i, n in enumerate(('hold0', 'hold1', 'hold2', 'deal0', 'deal1'))], P)
    open(os.path.join(MOD, 'MODELDEF.poker'), 'w').write('\n'.join(L) + '\n')


def still(hand=(('A', 'red', 1), ('A', 'green', 1), ('Q', 'blue', 0), ('J', 'purple', 0), ('8', 'green', 0)), left='15', right='110', row=None):
    im = screen(); d = ImageDraw.Draw(im); X = lambda v: round(v * SS)
    for i, (r, s, held) in enumerate(hand):
        if held: d.rounded_rectangle((X(CARDX[i] - 4), X(CARDY - 4), X(CARDX[i] + W + 4), X(CARDY + H + 4)), X(11), fill=GOLD); d.rectangle((X(CARDX[i] + 20), X(CARDY + H + 11), X(CARDX[i] + W - 20), X(CARDY + H + 21)), fill=GOLD)
        c = Image.open(os.path.join(OUT, 'face_%s_%s.png' % (s, r))).convert('RGB'); m = Image.open(os.path.join(OUT, 'mon_%s_%s.png' % (s, r))).convert('RGB'); w, h = IN[2] - IN[0], IN[3] - IN[1]; m = m.crop((0, 0, CW, CH)) if r == 'A' else m.crop((0, 0, w * S, h * S)); m = m.resize((w * S, h * S), Image.LANCZOS); lab = c.crop((12 * S, 12 * S, 60 * S, 39 * S)); c.paste(m, (IN[0] * S, IN[1] * S)); a = np.abs(np.asarray(lab).astype(int) - dark(s)).max(2); c.paste(lab, (12 * S, 12 * S), Image.fromarray((a > 30).astype(np.uint8) * 255)); im.paste(c.resize((X(W), X(H)), Image.LANCZOS), (X(CARDX[i]), X(CARDY)))
    if row is not None: x, y = cellat(row); d.rounded_rectangle((X(x - 2), X(y - 2), X(x + 202), X(y + 40)), X(6), outline=GOLD, width=X(2.4))
    for t, s, x in ((1, left, 22), (0, right, 618 - 22 * len(right))):
        for j, ch in enumerate(s): im.paste(Image.open(os.path.join(OUT, 'num%d%s.png' % (t, ch))).convert('RGB').resize((X(20), X(30)), Image.LANCZOS), (X(x + j * 22), X(388)))
    return im


if __name__ == '__main__':
    for s in SUITS:
        for r in RANKS:
            save(face(r, s), 'face_%s_%s' % (s, r), 128)
            if r != 'A': save(canvas(r, s), 'mon_%s_%s' % (s, r))
    if 'quick' not in sys.argv: aces()
    save(back(), 'back', 64); save(screen(), 'screen'); save(Image.new('RGB', (8, 8), GOLD), 'gold', 4); digits(); buttons(); lumps()
    save(still().resize((512, 346), Image.LANCZOS), 'far'); n = np.random.RandomState(6).rand(9, 13).astype(np.float32); a = (np.array((9, 9, 13)) + cv2.resize(n, (256, 173), interpolation=cv2.INTER_CUBIC)[..., None] * np.array((13, 12, 12))); y, x = np.mgrid[0:173, 0:256]; a += (np.exp(-((x + y * .8 - 90) / 16.) ** 2) * 9)[..., None]; save(Image.fromarray(a.clip(0, 255).astype(np.uint8)), 'dead')
    if len(sys.argv) > 1 and sys.argv[-1].endswith('.png'): still(row=6).save(sys.argv[-1])
    print(sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, 'KB')
