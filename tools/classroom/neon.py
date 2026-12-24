#!/usr/bin/env python3
"""TOOL ONLY. THE TRAINING HALL'S LOOK (owner 2026-12-24 16:59: "look at the break room for RSQ ArcadeSystems, and get inspired to completely remake the training hall. it needs it.").

What the break room has and the hall had not: black walls lit from their feet by a tube, a ceiling that is not there, light laid in the floor, and in every room one big thing to look at.
The surfaces are the break room's own (tools/arcade/hallart.py, OTEX underneath), taken to each room's colour. The big thing is drawn here: a picture in light on each room's floor (what
the room teaches), and a neon sign of its name.   python3 tools/classroom/neon.py    -> Controls/graphics/rsqct/hall/*.png, Controls/TEXTURES.txt (gen_classroom.py runs it)"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SRC = os.path.join(HUB, 'ArcadeSystems', 'graphics', 'rsqas', 'hall'); OUT = os.path.join(HUB, 'Controls', 'graphics', 'rsqct', 'hall'); LET = os.path.join(HUB, 'ArcadeSystems')
HIGH = 400
# a colour of RSQ Monsters' ladder as a neon tube: at the foot of the wall, at its top
TUBE = {'COMMON': (.78, .88, 1.), 'GREEN': (.22, 1., .28), 'BLUE': (.16, .46, 1.), 'PURPLE': (.70, .26, 1.), 'CYAN': (.16, .95, 1.), 'BROWN': (1., .50, .12), 'YELLOW': (1., .80, .10), 'FIREBLU': (1., .20, .14),
        'GRAY': (.50, .68, .95), 'RED': (1., .10, .08), 'ABYSS': (.46, .16, 1.), 'BLACK': (.62, .56, .80), 'WHITE': (1., .96, .90)}
TOP = {'FIREBLU': (.20, .40, 1.)}
N = {c: i + 1 for i, c in enumerate(('COMMON', 'GREEN', 'BLUE', 'PURPLE', 'CYAN', 'BROWN', 'YELLOW', 'FIREBLU', 'GRAY', 'RED', 'ABYSS', 'BLACK', 'WHITE'))}
DEFS = []
WHITE = (1., 1., 1.)

def load(n): return np.asarray(Image.open(os.path.join(SRC, n + '.png')).convert('RGB')).astype(np.float32) / 255
def to(a, col):
    """what is lit there, in another colour: how bright it is stays, and how white-hot"""
    v = a.max(2, keepdims=True); w = (a.min(2, keepdims=True) / np.maximum(v, 1e-3)); w = np.clip((w - .30) / .70, 0, 1)
    return v * (w + (1 - w) * np.array(col, np.float32))
def save(name, a, w, h, colours=160):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).quantize(colours, dither=Image.Dither.NONE)
    im.save(os.path.join(OUT, name + '.png'))
    DEFS.append('Texture "%s", %d, %d { XScale %.5f YScale %.5f WorldPanning Patch "graphics/rsqct/hall/%s.png", 0, 0 }' % (name.replace('RQZ', 'RQY', 1), a.shape[1], a.shape[0], a.shape[1] / w, a.shape[0] / h, name))
def fit(a, w, h): return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(np.float32) / 255

def surfaces():
    low, up, lip, comb, post = (load(n) for n in ('RQHWL', 'RQHWU', 'RQHWS', 'RQHWF00', 'RQHVP')); tun = [load('RQHVW%d' % i) for i in range(3)]; k = 256 / 96.
    for c, n in N.items():
        foot, top = TUBE[c], TOP.get(c, TUBE[c]); H = int(HIGH * k)
        a = np.zeros((H, 256, 3), np.float32)                                                        # a whole wall, floor to the dark: its upper panels, the tube at 104, its lower panels
        y98 = H - int(98 * k); y114 = H - int(114 * k)
        a[y98:] = fit(to(low, foot), 256, H - y98); a[y114:y98] = fit(to(np.concatenate([lip, lip], 1), top), 256, y98 - y114)
        h2 = int(110 * k); a[y114 - h2:y114] = fit(to(up, top), 256, h2)[::1]
        for y in range(y114 - h2): a[y] = np.array(top, np.float32) * .5 * math.exp(-(y114 - h2 - y) / (7 * k))   # over the last tube, up into nothing
        save('RQZ%02dA' % n, a, 96, HIGH, 200)
        save('RQZ%02dF' % n, to(comb, foot) * .9, 128, 64)
        for i in range(3): save('RQZ%02dW%d' % (n, i), to(tun[i], foot), 96, 132)
        save('RQZ%02dS' % n, to(lip, foot), 32, 16); save('RQZ%02dP' % n, to(post, foot), 10, 160)
        # a door: two dark leaves with a chevron of light on each, the way it goes: up
        d = np.zeros((512, 512, 3), np.float32) + .035; d[::64] = .08; d[:, 252:260] = .0; d[:, :8] = .10; d[:, -8:] = .10
        L = Light(512, 512)
        for q in (150, 260, 370): L.line([(60, q + 70), (256, q - 40), (452, q + 70)], 7)
        L.line([(20, 20), (492, 20), (492, 492), (20, 492), (20, 20)], 5)
        save('RQZ%02dD' % n, d + L.out(foot), 128, 128, 96)
        L = Light(384, 384); L.arc(192, 192, 176, t=7); L.arc(192, 192, 150, t=2.5); [L.line([(192 + 60 * math.cos(math.radians(a)), 192 + 60 * math.sin(math.radians(a))), (192 + 96 * math.cos(math.radians(a)), 192 + 96 * math.sin(math.radians(a)))], 4) for a in range(45, 360, 90)]
        g = np.tile(to(comb, foot), (3, 2, 1))[:384, :384] * .55; save('RQZ%02dO' % n, g + L.out(foot), 128, 128, 96)      # where somebody stands
    save('RQZBLK', np.zeros((8, 8, 3), np.float32), 8, 8, 2)

class Light:
    """lines of light: drawn once as a mask, then their haze round them"""
    def __init__(s, w, h): s.w, s.h = w, h; s.im = Image.new('L', (w * 2, h * 2)); s.d = ImageDraw.Draw(s.im)
    def line(s, p, t=6, v=255):
        q = [(x * 2, y * 2) for x, y in p]; s.d.line(q, fill=v, width=int(t * 2), joint='curve')
        for x, y in (q[0], q[-1]): s.d.ellipse((x - t, y - t, x + t, y + t), fill=v)
    def arc(s, x, y, r, a=0, b=360, t=6, v=255, ry=None):
        n = max(12, int(abs(b - a) / 5)); s.line([(x + r * math.cos(math.radians(a + (b - a) * i / n)), y - (ry or r) * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)], t, v)
    def dash(s, p, on=22, off=16, t=6):
        (x0, y0), (x1, y1) = p; L = math.hypot(x1 - x0, y1 - y0); q = 0
        while q < L: e = min(L, q + on); s.line([(x0 + (x1 - x0) * q / L, y0 + (y1 - y0) * q / L), (x0 + (x1 - x0) * e / L, y0 + (y1 - y0) * e / L)], t); q += on + off
    def out(s, col, haze=1.0):
        m = s.im.resize((s.w, s.h), Image.LANCZOS); f = lambda r: np.asarray(m.filter(ImageFilter.GaussianBlur(r))).astype(np.float32)[..., None] / 255
        core = f(.7); c = np.array(col, np.float32)
        return core * (.45 + .55 * c) + (f(6) * 1.1 + f(20) * 1.0) * c * haze * (1 - core * .7)

# ---- WHAT IS DRAWN ON EACH ROOM'S FLOOR. x and y in map units from the room's south-west corner, north up; Z pixels a unit
Z = 2
def mural(k, w, l, colour, mid=None):
    global Z
    Z = 1.5 if k == 21 else 2                               # (a big room: its floor a little coarser)
    w, l = int(w), int(l)
    X = lambda x, y: (x * Z, (l - y) * Z); c = TUBE[colour]; c2 = TOP.get(colour, c); cx = mid[0] if mid else w / 2; cy = mid[1] if mid else l / 2
    A, B = (Light(int(w * Z), int(l * Z)) for _ in range(2))                                                    # two colours
    P = lambda L, pts, t=2.5: L.line([X(*p) for p in pts], t * Z)
    C = lambda L, x, y, r, a=0, b=360, t=2.5: L.arc(*X(x, y), r * Z, a, b, t * Z)
    pol = lambda x, y, r, a: (x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)))
    if k == 20:                                             # YOUR BODY: where to stand, and rings going out from it to the mirror
        for i, r in enumerate((34, 56, 78, 98)): C(A, cx, cy, r, t=2.6 - i * .4)
        for s in (-1, 1):
            C(B, cx + s * 13, cy + 7, 7, t=2); C(B, cx + s * 12, cy - 12, 5, t=2); P(B, [(cx + s * 6, cy + 7), (cx + s * 8, cy - 12)], 2); P(B, [(cx + s * 20, cy + 7), (cx + s * 16.5, cy - 12)], 2)
        for a in range(0, 360, 30): P(A, [pol(cx, cy, 90, a), pol(cx, cy, 98, a)], 1.6)
        c2 = WHITE
    elif k == 21:                                           # YOUR COMPANION: the stage, what each camera sees of it, and the steps he took, as they were filmed
        F = Light(int(w * Z), int(l * Z))
        for r, t in ((404, 3), (304, 1), (204, 1)): C(A if r == 404 else F, cx, cy, r, t=t)
        for a in range(0, 360, 15): P(F, [pol(cx, cy, 160, a), pol(cx, cy, 396, a)], .8)
        for r, t in ((122, 3), (84, 1.2), (30, 2)): C(A, cx, cy, r, t=t)
        for a in range(0, 360, 10): P(A, [pol(cx, cy, 108 if a % 30 else 96, a), pol(cx, cy, 116, a)], 1.6)
        for a in (62, 118, 152, 208, 242, 298):
            q = pol(cx, cy, 340, 90 - a); C(B, *q, 17, t=2)
            for e in (-22, 22): P(B, [pol(cx, cy, 322, 90 - a), pol(cx, cy, 158, 90 - a + e)], 1.2)
        C(A, cx, cy - 236, 34, t=3); C(A, cx, cy - 236, 26, t=1.2)                                                                       # you
        g = (cx + 226, cy - 62); C(B, *g, 34, t=4); C(B, *g, 18, t=2.5); [P(B, [pol(*g, 40, a), pol(*g, 54, a)], 3) for a in (0, 90, 180, 270)]    # there
        x = 0; walk = table()['walk']; n = 0; was = [1, 1]; pos = 40.
        while pos < cy - 290:
            f = walk[n % len(walk)]; n += 1; pos += f[34] * 44
            for i, s in ((0, 1), (1, -1)):
                on = f[36 + i] > .5
                if on and not was[i]: P(B, [(cx + s * 9, pos + 10), (cx + s * 10, pos + 18)], 6); C(B, cx + s * 9, pos + 2, 3, t=1.6)
                was[i] = on
        return finish(k, F.out(c, .5) * .35 + A.out(c) + B.out((1., .45, .15)), w, l, colour)
    elif k == 0:                                            # THE DOOR: this way
        for i in range(7): y = 60 + i * 44; x = cx + (mid[0] * 0) + min(150, i * 27); P(A, [(x - 40, y), (x, y + 30), (x + 40, y)], 3)
    elif k == 2:                                            # HOLSTERS: you, and the places a gun hangs
        C(A, cx, cy, 96); C(A, cx, cy, 104, t=1.2)
        for a in (20, 90, 160, 215, 325): p = pol(cx, cy, 128, a); C(B, *p, 18); C(B, *p, 9, t=1.5); P(A, [pol(cx, cy, 104, a), pol(cx, cy, 110, a)], 2)
        c2 = (1., .9, .6)
    elif k == 1:                                            # THE WHEEL
        for r, t in ((178, 4), (166, 1.5), (92, 2), (30, 3)): C(A if r != 92 else B, cx, cy, r, t=t)
        for a in range(0, 360, 45): P(B, [pol(cx, cy, 34, a + 22.5), pol(cx, cy, 166, a + 22.5)], 2); C(A, *pol(cx, cy, 130, a), 14, t=2)
    elif k == 3:                                            # GUNS: lanes, and how far
        for x in (150, 235, 320, 405): P(A, [(x, 60), (x, l - 30)], 2.4)
        for y in range(120, l - 60, 90): P(B, [(150, y), (405, y)], 1.2)
        for r in (16, 32, 48): C(B, 296, l - 78, r, t=2.2)
        c2 = WHITE
    elif k == 4:                                            # TWO HANDS: one of you, two of them
        for L, x in ((A, 216), (B, 308)): P(L, [(cx, 90), (cx, 200), (x, l - 130), (x, l - 90)], 3.5); C(L, x, l - 60, 28); C(L, x, l - 60, 14, t=2)
        C(A, cx, 70, 22, 90, 270); C(B, cx, 70, 22, -90, 90)
    elif k in (5, 16):                                      # HANDS, HEADLOCK: a ring
        for q, t in ((150, 4), (138, 1.6), (126, 1.6)): P(A, [(cx - q, cy - q), (cx + q, cy - q), (cx + q, cy + q), (cx - q, cy + q), (cx - q, cy - q)], t)
        if k == 5: C(B, cx, cy, 70, t=2); [P(B, [(cx - 70, cy + s * 6), (cx - 90, cy + s * 6)], 2) or P(B, [(cx + 70, cy + s * 6), (cx + 90, cy + s * 6)], 2) for s in (-1, 1)]
        else: C(B, cx, cy, 108, t=3); C(B, cx, cy, 98, t=1.2); C(B, cx, cy, 30, t=2)
        c2 = (1., .25, .2)
    elif k == 6:                                            # HADOUKEN (not in the map since 2026-12-24): waves down the lane at you
        for i in range(8): C(A, cx, l - 176, 60 + i * 44, 215, 325, 4.2 - i * .4)
        c2 = WHITE
    elif k == 7:                                            # SHIELDSAW: its blade
        pts = []
        for i in range(24): pts += [pol(cx, cy, 128, i * 15), pol(cx, cy, 156, i * 15 + 5)]
        P(A, pts + [pts[0]], 3); C(B, cx, cy, 104, t=2); C(A, cx, cy, 52); C(B, cx, cy, 18, t=3)
        for a in range(0, 360, 60): P(B, [pol(cx, cy, 52, a), pol(cx, cy, 104, a + 24)], 2)
        c2 = (1., .3, .25)
    elif k == 8:                                            # SABER: two cuts crossing
        for s, L in ((1, A), (-1, B)): C(L, cx + s * 120, cy, 180, 130 if s > 0 else -50, 230 if s > 0 else 50, 5); C(L, cx + s * 120, cy, 168, 135 if s > 0 else -45, 225 if s > 0 else 45, 1.4)
        c2 = (.2, .6, 1.)
    elif k == 18:                                           # THE FORCE: pushed out from one place
        for i in range(9): C(A if i % 2 else B, cx, cy, 24 + i * 24, i * 37, i * 37 + 250, 3.6 - i * .28)
        c2 = (.45, .7, 1.)
    elif k == 9:                                            # REACH: a line to the thing you want
        for i in range(5): P(A, [(w - 150 - i * 62, 215 - 26), (w - 176 - i * 62, 215), (w - 150 - i * 62, 215 + 26)], 3)
        P(A, [(w - 20, 160), (w - 60, 160), (w - 60, 270), (w - 20, 270)], 2.4)
        for r in (34, 62): C(B, 270, l - 80, r, t=2.4)
        c2 = (1., .55, .15)
    elif k == 10:                                           # GRENADES: how it flies
        for i, x in enumerate((130, 205, 290)):
            for j in range(9): t = j / 8.; C(A, x + (296 - x) * t, 110 + 150 * t, 3 + 9 * math.sin(math.pi * t), t=1.8)
        for r in (20, 40, 60): C(B, 296, l - 62, r, t=2.4)
        c2 = (1., .3, .08)
    elif k == 19:                                           # FLASHLIGHT: its beam
        P(A, [(cx, 60), (cx - 170, l - 60)], 3); P(A, [(cx, 60), (cx + 170, l - 60)], 3); C(A, cx, 60, 14)
        for r in (150, 250, 350): C(A, cx, 60, r, 66, 114, 2)
    elif k == 11:                                           # GRAPPLE: up there
        for i in range(3): y = 40 + i * 34; P(A, [(cx - 50, y), (cx, y + 28), (cx + 50, y)], 3.5)
        P(A, [(60, l - 90), (w - 60, l - 90)], 3); C(B, cx, l - 90, 34, t=3)
        c2 = WHITE
    elif k == 12:                                           # SLOW: a clock
        C(A, cx, 116, 92, t=4)
        for a in range(0, 360, 30): P(A, [pol(cx, 116, 78 if a % 90 else 66, a), pol(cx, 116, 86, a)], 3)
        P(B, [(cx, 116), pol(cx, 116, 44, 55)], 4); P(B, [(cx, 116), pol(cx, 116, 66, 90)], 3)
        for y in (l - 110, l - 80, l - 50): P(A, [(70, y), (w - 70, y)], 1.6)
        c2 = WHITE
    elif k == 13:                                           # DOWN: a heart going
        P(A, [(20, cy), (150, cy), (172, cy + 26), (190, cy), (214, cy), (232, cy - 40), (262, cy + 118), (292, cy - 88), (312, cy), (346, cy), (366, cy + 36), (390, cy), (w - 20, cy)], 4)
        c2 = c
    elif k == 14:                                           # MONSTER TIERS: worse and worse
        T = Light(w * Z, l * Z)
        for i, L in enumerate((A, B, T)):
            for j in range(3): y = 96 + i * 92 + j * 24; P(L, [(cx - 110, y), (cx, y + 40), (cx + 110, y)], 3.4)
        a = A.out(WHITE) + B.out(TUBE['GREEN']) + T.out(TUBE['BLUE']); return finish(k, a, w, l, colour)
    elif k == 15:                                           # THE BOSS
        C(A, cx, cy, 162, t=5); C(A, cx, cy, 150, t=1.6); p = [pol(cx, cy, 150, 90 + i * 144) for i in range(6)]; P(A, p, 4); C(B, cx, cy, 72, t=2)
        c2 = (1., .5, .1)
    elif k == 17:                                           # SMOKE BREAK: an old arcade's carpet
        rnd = random.Random(7); a = 0; cols = [(1., .25, .75), (.2, .8, 1.), (1., .7, .15), (.35, 1., .4), (.65, .35, 1.)]
        for q in cols:
            L = Light(w * Z, l * Z)
            for _ in range(5):
                x, y, h = rnd.uniform(0, w), rnd.uniform(0, l), rnd.uniform(0, 360); p = []; bend = rnd.uniform(-9, 9)
                for i in range(34): p.append((x, y)); x += 9 * math.cos(math.radians(h)); y += 9 * math.sin(math.radians(h)); h += bend; bend += rnd.uniform(-2.5, 2.5); bend = max(-14, min(14, bend))
                P(L, p, 2)
            for _ in range(26): C(L, rnd.uniform(6, w - 6), rnd.uniform(6, l - 6), 1.6, t=1.6)
            a = a + L.out(q, .55) * .75
        return finish(k, a, w, l, colour)
    finish(k, A.out(c) + B.out(c2), w, l, colour)
def finish(k, a, w, l, colour):
    W, H = int(w * Z), int(l * Z); comb = to(load('RQHWF00'), TUBE[colour]); comb = np.tile(comb, (math.ceil(H / 128), math.ceil(W / 256), 1))[:H, :W]
    E = Light(W, H)
    if k == 21: E.arc(W / 2, H / 2, 430 * Z, t=4)
    else: E.line([(16, 16), (W - 16, 16), (W - 16, H - 16), (16, H - 16), (16, 16)], 4)           # and a line of light round the floor's edge
    save('RQZM%02d' % k, comb * .55 + a * .92 + E.out(TUBE[colour]) * .8, w, l, 220)

# ---- THE COMPANION'S FILMED MOVES (Companion/RQCMOVES.txt: a real person's, Carnegie Mellon's motion capture), as men of light on his stage's screens
RUN, SHOW = 18, 24                 # the small screens round the wall: one run, each a frame on from the last, so it runs round the room; the big screen: this many frames
def table():
    t, cur = {}, None
    for ln in open(os.path.join(HUB, 'Companion', 'RQCMOVES.txt')):
        p = ln.split()
        if not p or ln[0] == '#': continue
        if p[0] == 'clip': cur = t[p[1]] = []
        else: cur.append([float(v) for v in p])
    return {k: np.array(v) for k, v in t.items()}
def man(L, f, ox, oy, s, turn, t=2.):
    """one tic of a clip, seen from turn degrees round him; ox, oy the floor under his hips; s pixels a leg"""
    c, n = math.cos(math.radians(turn)), math.sin(math.radians(turn)); P = lambda p: (ox + (p[0] * c - p[1] * n) * s, oy - p[2] * s)
    ARM = .72; pel, tx, tz = f[0:3], f[3:6], f[6:9]; ty = np.cross(tz, tx); neck = pel + tz * .62; head = neck + tz * .20 + f[9:12] * .06
    J = [head]
    for i, sg in ((0, -1), (1, 1)):
        hip = pel + ty * .11 * sg; ank = f[12 + i * 5:15 + i * 5] + np.array([0, 0, .06]); d = ank - hip; q = np.linalg.norm(d); a = min(q, .999) / 2
        kn = hip + d / max(q, 1e-6) * a + tx * math.sqrt(max(.25 - a * a, 0)); yaw = math.radians(f[15 + i * 5]); toe = ank + np.array([math.cos(yaw), math.sin(yaw), -math.sin(math.radians(f[16 + i * 5]))]) * .15
        sh = neck + ty * .21 * sg - tz * .05; wr = sh + f[22 + i * 6:25 + i * 6] * ARM; el = wr - f[25 + i * 6:28 + i * 6] * ARM * .48
        L.line([P(pel), P(hip), P(kn), P(ank), P(toe)], t); L.line([P(neck), P(sh), P(el), P(wr)], t); J += [hip, kn, ank, sh, el, wr]
    L.line([P(pel), P(neck)], t); x, y = P(head); L.arc(x, y, .13 * s, t=t)
    return [P(j) for j in J]
def screens(colour):
    m = table(); c = TUBE[colour]; dots = (1., .45, .15)
    def frame(w, h, k):
        a = np.zeros((h, w, 3), np.float32) + .010; a[::8] += .012; a[:, ::int(10 * k)] += np.array(c, np.float32) * .035; a[::int(10 * k)] += np.array(c, np.float32) * .035; return a
    def shot(name, w, h, k, men):
        W, H = int(w * k), int(h * k); A, B, E = Light(W, H), Light(W, H), Light(W, H); E.line([(3, 3), (W - 4, 3), (W - 4, H - 4), (3, H - 4), (3, 3)], 1.6)
        for f, ox, s, turn in men:
            A.line([((ox - 22) * k, (h - 9) * k), ((ox + 22) * k, (h - 9) * k)], .8)
            for x, y in man(A, f, ox * k, (h - 10) * k, s * k, turn): B.arc(x, y, 1.1, t=1.3)                    # the markers on him
        save(name, frame(W, H, k) + A.out(c, .8) + B.out(dots, .7) + E.out(c, .6), w, h, 64)
    r = m['run']
    for i in range(RUN): shot('RQZR%02d' % i, 70, 116, 1.8, [(r[int(i * len(r) / RUN)], 35, 46, 25)])
    at = lambda n, i: m[n][min(int(i * len(m[n]) / SHOW), len(m[n]) - 1)]
    for i in range(SHOW): shot('RQZK%02d' % i, 232, 116, 1.5, [(at('combo', i), 44, 44, 20), (at('sidek', (i + 8) % SHOW), 116, 44, 40), (at('upper', (i + 16) % SHOW), 188, 44, 200)])

def letters(L, text, x, y, h):
    """the title's thin letters, bent into tube"""
    import glob
    g = {int(os.path.basename(f)[4:7]): f for f in glob.glob(os.path.join(LET, '**', 'RQTB[0-9][0-9][0-9].png'), recursive=True)}
    im = [Image.open(g[ord(c)]).convert('RGBA').split()[3] if ord(c) in g else None for c in text]; hh = max(i.height for i in im if i); step = hh * .98
    row = Image.new('L', (int(step * len(text)), hh))
    for i, q in enumerate(im):
        if q: row.paste(q, (int(step * i), hh - q.height), q)
    k = min(h * 2 / hh, (L.w * 2 - 2 * x * 2) / row.width); row = row.resize((int(row.width * k), int(hh * k)), Image.LANCZOS)
    L.im.paste(255, ((L.w * 2 - row.width) // 2, int(y * 2)), row)
def signs(names):
    """each room's name in neon on its east wall, 224 x 56 units, on a black board"""
    for k, (name, colour) in names.items():
        A, B = Light(896, 224), Light(896, 224); letters(A, name, 92, 62, 100)
        B.line([(24, 24), (872, 24), (872, 200), (24, 200), (24, 24)], 5)
        for x in (48, 848): B.line([(x, 60), (x, 164)], 3)
        c = TUBE[colour]; save('RQZN%02d' % k, .012 + A.out(tuple(.35 + .65 * q for q in c)) + B.out(TOP.get(colour, c)), 224, 56, 96)
def main(rooms):
    """rooms: number -> (name, colour, width, length, the drawing's middle or None)"""
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT): os.remove(os.path.join(OUT, f))
    del DEFS[:]; surfaces(); signs({k: r[:2] for k, r in rooms.items()})
    for k, (name, colour, w, l, mid) in rooms.items(): mural(k, w, l, colour, mid)
    screens('GREEN')
    open(os.path.join(HUB, 'Controls', 'TEXTURES.txt'), 'w').write("// Written by tools/classroom/neon.py: the training hall's surfaces, the floors' drawings and the signs, at their size in the map.\n" + '\n'.join(DEFS) + '\n')
    open(os.path.join(HUB, 'Controls', 'ANIMDEFS.txt'), 'w').write('// Written by tools/classroom/neon.py: the companion\'s filmed moves on his stage\'s screens\ntexture RQYR00 range RQYR%02d tics 2\ntexture RQYK00 range RQYK%02d tics 3\n' % (RUN - 1, SHOW - 1))
    print(len(DEFS), 'pictures,', sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) >> 10, 'KB')
