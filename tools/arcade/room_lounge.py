# TOOL ONLY. THE LOUNGE, THE BOWLING ROOM AND THE WINDOW (owner 2026-12-23 12:42: "this lounge is outstanding. don't be afraid to have fun with rounded corners or more
# detail, it is a small room packed with detail"; 12:52: "a window looking out over a neon highway"). Both plans he saw, side by side: design/arcade_systems/BARROOM.md has
# every number. mkroom.build() calls lounge(m), bowling(m) and outside(m) after the bar room and the arena.
#
#   A WALL is a path (Wall): straight pieces and round corners, the room on its left. Everything along it is the same path moved in or out, so it goes round a corner
#   as it goes along: from the wall in, a chair rail (34 high), a step (3), a line of light in the carpet; over them a cornice in two steps with a tube in it, and then
#   nothing, black, up to HIGH. In the wall at 98 to 114 the room's tube. Pilasters stand where POST says.
#   THE ROUND FLOOR is let in: a low kerb with the ring of light in it, 4 high, and inside it the floor is the room's own again (every table stands at 0).
#   OUTSIDE is one long haze (sector tag OUT) with the road through it; its colors are the hour's (zscript/rsqas/window.zs). Nothing out there can be reached or shot.
import math

HIGH, BLACK, LINE = 400, 'RQAC10', 'RQAC09'
TRIM, LIP, LOW, UP, POST, CARPET, TILE = 'RQXHWT', 'RQXHWS', 'RQXHWL', 'RQXHWU', 'RQXHVP', 'RQXCPT', 'RQXHWF00'
RAIL, STEP, EDGE = 3, 6, 7.5                # how far out from the wall each of the three goes
CORNICE, COVE = 144, 156
ROUND = (1448, 250)                         # the couches' middle
OUT, NEAR, LOUNGE, RAILS = 20, 21, 22, 23   # sector tags: the haze outside; the strip against the glass, without it; the lounge; the tube along each of the road's rails
WINDOW = (1560, 140, 360, 20, 118)          # x, its two ends, its sill and its head
ROADZ, DROP, SKYTOP = -74, -640, 1800
ENDS, FAR = (-3500, 4000), 5200             # how long the outside is, and how far it goes
PENDANTS = ((1196, 92, 104, 0xFFB870, 110), (1448, 250, 122, 0xFFB060, 150), (1260, 372, 128, 0xFF70B0, 120), (1370, 98, 112, 0xFFA868, 110),
            (738, 400, 112, 0xFFB060, 150), (863, 330, 122, 0xFFA868, 120), (1004, 404, 128, 0xFFC890, 130))        # x y z, the light's color and reach (window.zs hangs the lamps: LAMPX ..)


class Wall:
    def __init__(self, *way):
        """way: (x, y, name) a point on a straight piece, (x, y, name, rx, ry) a corner, rounded so far along the piece that comes in or goes out, whichever is x"""
        self.way, self.name = way, {}
        self.count = 0
        n = 0
        for w in way:
            if len(w) > 3:
                self.name[w[2] + '0'] = n
                n += self.pieces(w) + 1
                self.name[w[2] + '1'] = n - 1
            else:
                self.name[w[2]] = n
                n += 1
        self.count = n

    @staticmethod
    def pieces(w):
        return max(8, min(12, int(max(w[3], w[4]) / 9)))

    def at(self, g):
        """every corner of the wall moved g into the room"""
        P = []
        W = self.way
        for i, w in enumerate(W):
            a = W[i - 1] if i else None
            b = W[i + 1] if i + 1 < len(W) else None
            d = lambda p, q: ((q[0] > p[0]) - (q[0] < p[0]), (q[1] > p[1]) - (q[1] < p[1]))
            if len(w) == 3:
                e = d(w, b) if b else d(a, w)
                P.append((w[0] - e[1] * g, w[1] + e[0] * g))
                continue
            e, f = d(a, w), d(w, b)                     # the way in, the way out: always a turn to the left, the room inside it
            rx, ry = w[3], w[4]
            cx, cy = w[0] + (f[0] - e[0]) * rx, w[1] + (f[1] - e[1]) * ry
            n = self.pieces(w)
            for k in range(n + 1):
                t = math.pi / 2 * k / n
                # from the end of the piece that comes in (out from the middle along -f) to the beginning of the next (along e)
                P.append((cx + (e[0] * math.sin(t) - f[0] * math.cos(t)) * (rx - g), cy + (e[1] * math.sin(t) - f[1] * math.cos(t)) * (ry - g)))
        return P

    def cut(self, a, b, g):
        i, j = self.name[a], self.name[b]
        P = self.at(g)
        far = [0.]
        for p, q in zip(P, P[1:]):
            far.append(far[-1] + math.dist(p, q))
        return P[i:j + 1], {P[k]: far[k] for k in range(i, j + 1)}


def band(m, path, a, b, g0, g1, **k):
    """a sector along the wall from a to b, from g0 to g1 out from it"""
    p, u = path.cut(a, b, g0)
    q, v = path.cut(a, b, g1)
    m.P(p + q[::-1], run={**u, **v}, **k)


SCREENS = 80, 136           # the two TVs' foot and head: arena.zs Hung, TOPZ, HIGH


def dress(m, path, spans, light, tag, tube=True):
    """spans: (from, to, what): wall, bare (no tube), post, window"""
    k = dict(tag=tag, light=light)
    for a, b, what in spans:
        lit = {**k, 'light': 255}
        if what == 'post':
            band(m, path, a, b, 0, STEP, floor=COVE, ceil=COVE, ftex=TRIM, ctex=TRIM, side=POST, post=True, **lit)
        elif what == 'window':
            band(m, path, a, b, 0, RAIL, floor=WINDOW[3], ceil=WINDOW[4], ftex=TRIM, ctex=TRIM, wall=TRIM, side=UP, sidetop=TRIM, **k)
        elif what == 'glass':                           # over the ring (room_arena.py WINDOWS)
            band(m, path, a, b, 0, RAIL, floor=16, ceil=140, ftex=TRIM, ctex=TRIM, wall=TRIM, side=UP, sidetop=LIP, **k)
        else:
            band(m, path, a, b, 0, RAIL, floor=34, ceil=CORNICE, ftex=TRIM, ctex=TRIM, wall=UP, side=UP, sidetop=LIP, pegtop=True, **k)
            if what == 'wall' and tube:
                band(m, path, a, b, -2, 0, floor=98, ceil=114, ftex=LIP, ctex=LIP, wall=LIP, side=LOW, sidetop=UP, **lit)
        if what != 'post':
            band(m, path, a, b, RAIL, STEP, floor=3, ceil=CORNICE, ftex=TRIM, ctex=TRIM, side=TRIM, sidetop=LIP, **k)
        band(m, path, a, b, STEP, EDGE, floor=0, ceil=COVE, ftex=LINE, ctex=LINE, side=TRIM, sidetop=BLACK, **lit)


def ring(r, lo, hi, n=48):
    """a piece of a circle round ROUND, from angle lo to hi, against the clock"""
    k0, k1 = round(lo * n / 360), round(hi * n / 360)
    return [(ROUND[0] + r * math.cos(2 * math.pi * k / n), ROUND[1] + r * math.sin(2 * math.pi * k / n)) for k in range(k0, k1 + 1)]


def lounge(m):
    m.tint = None
    lit = 168
    core = dict(ceil=HIGH, ftex=CARPET, ctex=BLACK, wall=BLACK, side=TRIM, sidetop=BLACK, light=lit, tag=LOUNGE)
    # the south wall, the round corner by the jukebox, the window's wall, the big corner, the north wall as far as the ski ball
    east = Wall((1136, 36, 'open'), (1146, 36, 's0'), (1236, 36, 's1'), (1246, 36, 's2'), (1364, 36, 's3'), (1374, 36, 's4'), (1560, 36, 'se', 90, 90), (1560, 129, 'e0'), (1560, 139, 'e1'),
                (1560, 140, 'w0'), (1560, 250, 'mid'), (1560, 360, 'w1'), (1560, 361, 'e2'), (1560, 371, 'e3'), (1560, 430, 'ne', 110, 56), (1444, 430, 'n0'), (1434, 430, 'n1'), (1420, 430, 'f0'), (1352, 430, 'f1'), (1344, 430, 'ski'))
    dress(m, east, (('open', 's0', 'post'), ('s0', 's1', 'glass'), ('s1', 's2', 'post'), ('s2', 's3', 'glass'), ('s3', 's4', 'post'), ('s4', 'se0', 'glass'), ('se0', 'e0', 'wall'), ('e0', 'e1', 'post'), ('e1', 'w0', 'bare'),
                    ('w0', 'w1', 'window'), ('w1', 'e2', 'bare'), ('e2', 'e3', 'post'), ('e3', 'n0', 'wall'), ('n0', 'n1', 'post'), ('n1', 'f0', 'wall'), ('f0', 'f1', 'bare'), ('f1', 'ski', 'post')), lit, LOUNGE)
    # west of the ski ball: the small corner, and down to the bar room's own corner
    west = Wall((1176, 430, 'ski'), (1136, 430, 'nw', 34, 34), (1136, 372, 'a'), (1136, 362, 'b'), (1136, 260, 'c'), (1136, 248, 'bar'))
    dress(m, west, (('ski', 'a', 'wall'), ('a', 'b', 'post'), ('b', 'c', 'bare'), ('c', 'bar', 'post')), lit, LOUNGE)
    screen(m, 1134, 262, 1136, 358, LOUNGE)
    # the floor between them, in two halves round the kerb
    e, w = east.at(EDGE), west.at(EDGE)
    im, ic = east.name['mid'], west.name['c']
    south = ring(103, 180, 360)[::-1]                                   # from its east point back round the south to its west
    north = ring(103, 0, 180)[::-1]                                     # from its west point round the north to its east
    m.P(e[:im + 1] + south + w[ic:] + [(1136, 248)], **core)
    m.P(e[im:] + [(1344, 430), (1176, 430)] + w[:ic + 1] + north, **core)
    for lo, hi in ((0, 180), (180, 360)):                               # the kerb, and the ring of light in it
        m.P(ring(103, lo, hi) + ring(100, lo, hi)[::-1], **{**core, 'floor': 2, 'ftex': TRIM})
        m.P(ring(100, lo, hi) + ring(96, lo, hi)[::-1], **{**core, 'floor': 4, 'ftex': LINE, 'side': LINE, 'light': 255})
    m.P(ring(96, 0, 360)[:-1], **{**core, 'ftex': TILE, 'light': 190})
    # THE SKI BALL's recess, a tube over its mouth; the four alleys are models
    k = dict(ftex=BLACK, wall='RQXHVW1', side=LOW, sidetop=UP, tag=LOUNGE)
    m.R(1176, 430, 1344, 560, ceil=128, ctex=TRIM, light=190, **k)
    m.R(1176, 430, 1344, 434, ceil=122, ctex=LINE, light=255, **{**k, 'ftex': LINE, 'side': TRIM})
    m.R(1176, 552, 1344, 560, ceil=134, ctex=LINE, light=230, **k)
    window(m)
    for x, y, z, c, r in PENDANTS[:4]:
        m.light(x, y, z - 10, c, r)
    m.light(1260, 470, 100, 0xFF3C96, 130)
    m.light(1520, 96, 50, 0xFF9040, 80)
    m.light(1160, 330, 60, 0x8060FF, 120)


def screen(m, x0, y0, x1, y1, tag=0):
    """what a camera over the ring sees (arena.zs hangs the picture in it)"""
    m.R(x0, y0, x1, y1, floor=SCREENS[0], ceil=SCREENS[1], ftex=BLACK, ctex=BLACK, wall=BLACK, side=UP, sidetop=UP, light=255, tag=tag)


def window(m):
    """a dark steel frame in three lights, and glass that nothing goes through"""
    x, y0, y1, z0, z1 = WINDOW
    k = dict(ftex=TRIM, ctex=TRIM, wall=TRIM, side=TRIM, sidetop=TRIM, light=150)
    m.R(x, y0, x + 10, y1, floor=z0 + 2, ceil=z1 - 2, **k)
    m.R(x + 3, y0, x + 7, y1, floor=z0 + 3, ceil=z1 - 3, glass=True, **k)
    m.R(x + 10, y0, x + 16, y1, floor=z0, ceil=z1, **k)
    for a, b in ((y0, y0 + 3), (y0 + 71, y0 + 75), (y1 - 75, y1 - 71), (y1 - 3, y1)):
        m.R(x, a, x + 10, b, floor=z1, ceil=z1, **k)


def outside(m):
    """The road: six lanes and a median on a deck high over nothing. One long haze; its color, its light and its thickness are the hour's (window.zs Hour)."""
    a, b = ENDS
    x = WINDOW[0] + 16
    void = dict(floor=DROP, ceil=SKYTOP, ftex=BLACK, ctex=BLACK, wall=BLACK, side=BLACK, sidetop=TRIM)
    haze = dict(void, tag=OUT, light=128)
    m.R(x, a, FAR, b, **haze)
    m.R(x, a, x + 4, b, **{**void, 'tag': NEAR, 'light': 128})          # (without the haze: the sky's bowl hangs from here)
    # the deck, from its west rail to its east one. The road's picture has all of it, both ways at once: 0 on it is x 1644
    w = 1644
    pan = ' xpanningfloor = %d.0;' % (-w % 1024)
    deck = dict(haze, ftex='RQRDWAY', side=TRIM, extra=pan)
    m.R(w, a, w + 816, b, **{**deck, 'floor': ROADZ})
    for x0, x1 in ((w - 8, w), (w + 400, w + 416), (w + 816, w + 824)):
        m.R(x0, a, x1, b, **{**haze, 'floor': ROADZ + 16, 'ftex': TRIM, 'side': LIP})
        m.R((x0 + x1) // 2 - 1, a, (x0 + x1) // 2 + 1, b, **{**haze, 'floor': ROADZ + 16, 'ftex': LINE, 'side': LINE, 'tag': RAILS, 'light': 255})
    m.R(w - 10, a, w - 8, b, **{**haze, 'floor': ROADZ + 16, 'ftex': TRIM})
    m.R(w + 824, a, w + 826, b, **{**haze, 'floor': ROADZ + 16, 'ftex': TRIM})
    beyond(m)


def beyond(m):
    """>>> HIS TO DESIGN: WHAT STANDS ROUND THE ROAD (owner 2026-12-23 13:00: "doin't leave me out of the design"). Nothing does until he has picked it. What is built goes HERE
    (free: x 2480 to FAR east of the deck, x 1580 to 1632 under the window, the ground is DROP); what moves or is a model goes in window.zs Beyond()."""


def bowling(m):
    m.tint = None
    lit = 160
    core = dict(ceil=HIGH, ftex=CARPET, ctex=BLACK, wall=BLACK, side=TRIM, sidetop=BLACK, light=lit)
    west = Wall((846, 540, 'lane'), (836, 540, 'a'), (814, 540, 't0'), (711, 540, 't1'), (640, 540, 'nw', 70, 70), (640, 405, 'b'), (640, 395, 'c'), (640, 264, 'sw', 70, 70), (800, 264, 'd'), (810, 264, 'e'), (975, 264, 'f'), (985, 264, 'door'))
    dress(m, west, (('lane', 'a', 'post'), ('a', 't0', 'wall'), ('t0', 't1', 'bare'), ('t1', 'b', 'wall'), ('b', 'c', 'post'), ('c', 'd', 'wall'), ('d', 'e', 'post'), ('e', 'f', 'wall'), ('f', 'door', 'post')), lit, 0)
    screen(m, 712, 540, 808, 542)
    east = Wall((1060, 264, 'door'), (1066, 264, 'a'), (1112, 264, 'se', 46, 46), (1112, 318, 'f0'), (1112, 382, 'f1'), (1112, 460, 'b'), (1112, 470, 'lane'))
    dress(m, east, (('door', 'a', 'post'), ('a', 'f0', 'wall'), ('f0', 'f1', 'bare'), ('f1', 'b', 'wall'), ('b', 'lane', 'post')), lit, 0)
    m.P(west.at(EDGE) + [(985, 264), (1060, 264)] + east.at(EDGE) + [(846, 470)], **core)
    # the door, from the bar room's north wall
    m.R(985, 248, 1060, 264, ceil=112, ftex=CARPET, ctex=TRIM, wall='RQXHVW0', side=LIP, sidetop=UP, light=200)
    m.R(985, 255, 1060, 257, ceil=112, ftex=LINE, ctex=LINE, wall=LIP, side=LIP, sidetop=UP, light=255)
    # THE LANES: black, floor 0; boards, gutters and pins are models that stand on it (the foul line y 484, the head pins 1030, the end of the boards 1064). Behind the pins a pit
    dark = dict(ceil=HIGH, ftex=BLACK, ctex=BLACK, wall=BLACK, side=BLACK, sidetop=BLACK)
    m.R(846, 470, 1112, 1092, light=120, **dark)
    m.R(846, 470, 1112, 472, light=255, **{**dark, 'ftex': LINE})
    m.R(846, 1064, 1112, 1092, floor=-24, light=0, **dark)
    for y0, y1, l in ((500, 640, 230), (640, 780, 140), (780, 900, 72), (900, 1000, 30)):       # a tube in each side wall that runs off into the dark
        for x0, x1 in ((844, 846), (1112, 1114)):
            m.R(x0, max(y0, 556 if x0 < 900 else 0), x1, y1, floor=30, ceil=44, ftex=LIP, ctex=LIP, wall=LIP, side=BLACK, sidetop=BLACK, light=l)
    for x, y, z, c, r in PENDANTS[4:]:
        m.light(x, y, z - 10, c, r)
    m.light(690, 480, 60, 0x8060FF, 130)
    m.light(1050, 330, 90, 0x7850FF, 130)
