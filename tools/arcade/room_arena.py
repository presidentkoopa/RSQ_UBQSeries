# TOOL ONLY. THE ARENA, second layout (owner 2026-12-23 01:46: "i love the arena idea but it is super tiny ... widen the arena, make it half octoagon off the bar, large,
# across from the bar so the abrtender and customers can watch, with the crowd on the opposing side going up into darkness, i really do love this it just needs more
# space to breathe"). /home/claude/lanes/BARROOM.md holds the numbers all share. mkroom.build() calls arena(m) after the bar room is laid.
#
#   the window   the bar room's south side but for the board's wall, and the lounge's, WINDOWS, one sheet of glass and no post. Its lines let nothing through but the eye of the one who looks (rectmap.py
#                `glass`): no body, no shot, no blast, no monster's sight, no sound that wakes one.
#   the ring     half an octagon round C, RADIUS, its flat side on the window, its floor FLOOR below the bar's: he looks down into it over the counter. Rings of light in
#                the floor follow its sides, red on the red gate's half, blue on the blue one's
#   the gates    in the west side and the east one, a short tunnel of light behind each: the fighters come out of them
#   the stands   on the two southern sides, twenty rows, 28 back and 14 up each, behind a rail and a sheet of glass; an aisle up each side with a light on every step; every
#                row darker than the one before, the last is shapes and eyes. Who sits there: arena.zs, whose numbers (SX SY RINGR ROW*) are these.
# No sector here has a tag. Everything round the ring is RectMap.P's polygons.
import math

# (his plan, 2026-12-24 07:24: "the arena could be bigger", "the stands need to go deeper": it was round 792, 336 wide, ten rows. It lies under the bar AND the lounge now)
C, RADIUS, FLOOR, SKY = (996, 20), 536, -40, 460
WINDOWS, SILL, TOP = ((584, 20, 1124, 36, 150), (1146, 20, 1236, 36, 140), (1246, 20, 1364, 36, 140), (1374, 20, 1470, 36, 140)), 16, 150      # the bar's, and the lounge's three (room_lounge.py 'glass')
EAST = 1556                                  # nothing of the stands past here: the road outside the lounge's window (room_lounge.py outside)
GATE, DEEP, LEDGE, GATETOP, WALLTOP = 70, 30, 5, 64, 92     # a gate's half width, how far back it goes (the break room is behind it), the wall's ledge, their heights
ROWS, ROWR, ROWD, ROWH, BENCH = 20, 542, 28, 14, 16
ROWLIGHT = (200, 172, 146, 122, 100, 82, 66, 52, 40, 31, 24, 18, 13, 9, 6, 4, 2, 0, 0, 0)
AISLE = (.46, .54)
RED, BLUE, VIOLET, WHITE, BLACK = 'RQAC04', 'RQAC08', 'RQAC09', 'RQAC00', 'RQAC10'


def corner(r, i):
    """corner i of the half octagon of radius r: 0 the west end of the window, 1 2 3 southwest, south, southeast, 4 its east end"""
    a = math.radians(180 + 45 * i)
    return (C[0] + r * math.cos(a), C[1] + (0 if i in (0, 4) else r * math.sin(a)))


def along(i, u, r):
    p, q = corner(r, i), corner(r, i + 1)
    return (p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u)


def ring(m, T):
    dark = dict(floor=FLOOR, ceil=SKY, ctex=BLACK, wall=BLACK, side=T('S'))
    # from the wall in: dark steel, a line of the corner's color, honeycomb, violet, the hex floor, the corner's color again, honeycomb, white, the hex floor
    bands = ((RADIUS, 518, T('T'), 170), (518, 510, None, 255), (510, 396, T('F00'), 200), (396, 390, VIOLET, 255), (390, 270, '0HEXAA01', 190),
             (270, 264, None, 255), (264, 140, T('F00'), 200), (140, 134, WHITE, 255), (134, 0, '0HEXAA01', 200))
    for h, col in ((0, RED), (2, BLUE)):
        for a, b, tex, light in bands:
            pts = [corner(a, h + k) for k in (0, 1, 2)] + ([corner(b, h + k) for k in (2, 1, 0)] if b else [C])
            m.P(pts, ftex=tex or col, light=light, **dark)


def gate(m, i, n, col, tint):
    """the side i of the ring: a panelled wall with a ledge on top, a gate in its middle and a tunnel of light behind that"""
    T = lambda q: 'RQXH%s%s' % (n, q)
    a, b = corner(RADIUS, i), corner(RADIUS, i + 1)
    d = math.dist(a, b)
    e = ((b[0] - a[0]) / d, (b[1] - a[1]) / d)
    x, y = (a[0] + b[0]) / 2 - C[0], (a[1] + b[1]) / 2 - C[1]
    out = (x / math.hypot(x, y), y / math.hypot(x, y))
    at = lambda s, o: (a[0] + e[0] * s + out[0] * o, a[1] + e[1] * s + out[1] * o)
    g0, g1 = d / 2 - GATE, d / 2 + GATE
    for s0, s1 in ((0, g0), (g1, d)):
        m.P([at(s0, 0), at(s1, 0), at(s1, LEDGE), at(s0, LEDGE)], floor=WALLTOP, ceil=SKY, ftex=T('T'), ctex=BLACK, wall=BLACK, side=T('W1'), light=150)
    m.tint = tint
    m.P([at(g0, 0), at(g1, 0), at(g1, DEEP - 6), at(g0, DEEP - 6)], floor=FLOOR, ceil=GATETOP, ftex=T('F00'), ctex=T('T'), wall=T('W0'), side=T('S'), sidetop=BLACK, light=250)
    m.P([at(g0, DEEP - 6), at(g1, DEEP - 6), at(g1, DEEP), at(g0, DEEP)], floor=FLOOR, ceil=GATETOP - 8, ftex=col, ctex=col, wall=T('S'), side=T('S'), light=254)
    m.tint = None
    mid = at(d / 2, -40)
    m.light(int(mid[0]), int(mid[1]), 50, 0xFF3C28 if col == RED else 0x2C78FF, 190)


def clip(p):
    """what of it is west of EAST"""
    out = []
    for a, b in zip(p, p[1:] + p[:1]):
        if a[0] <= EAST: out.append(a)
        if (a[0] < EAST) != (b[0] < EAST) and a[0] != b[0]:
            t = (EAST - a[0]) / (b[0] - a[0])
            if 0 < t < 1: out.append((EAST, a[1] + (b[1] - a[1]) * t))
    return out


def stands(m, T):
    dark = dict(ceil=SKY, ctex=BLACK, wall=BLACK)
    whole = ((0, 1),)
    parts = ((0, AISLE[0], 1), (AISLE[0], AISLE[1], 0), (AISLE[1], 1, 1))
    for i in (1, 2):
        def Q(u0, u1, r0, r1, **k):
            k = {**dark, **k}
            p = clip([along(i, u0, r0), along(i, u1, r0), along(i, u1, r1), along(i, u0, r1)])
            if len(p) > 2: m.P(p, **k)
        Q(0, 1, RADIUS, RADIUS + 1, floor=0, ftex=T('T'), side=T('S'), light=200, glass=True)
        Q(0, 1, RADIUS + 1, RADIUS + 2, floor=0, ftex=T('T'), side=T('S'), light=200)
        for u0, u1, bench in parts:                             # the rail, its tube toward the ring
            Q(u0, u1, RADIUS + 2, ROWR, floor=14 if bench else 0, ftex=VIOLET if bench else T('T'), side=T('S'), light=255 if bench else 200)
        for k in range(ROWS):
            r, f, lit = ROWR + ROWD * k, ROWH * k, ROWLIGHT[k]
            for u0, u1, bench in parts:
                if bench:                                       # the back of the row in front: a tube along it, dimmer every row
                    Q(u0, u1, r, r + 8, floor=f + BENCH, ftex=T('T'), side=T('S'), light=lit)
                else:                                           # a light on every step
                    Q(u0, u1, r, r + 2, floor=f, ftex=VIOLET, side=T('T'), light=max(30, 200 - 13 * k))
                    Q(u0, u1, r + 2, r + 8, floor=f, ftex=T('T'), side=T('T'), light=lit)
            Q(0, 1, r + 8, r + ROWD, floor=f, ftex=T('T'), side=T('T'), light=lit)
        r, f = ROWR + ROWD * ROWS, ROWH * (ROWS - 1)            # the way out at the top: what the last row is seen against
        Q(AISLE[0], AISLE[1], r, r + 2, floor=f, ceil=f + 62, ftex=BLACK, ctex=BLACK, wall=RED if i == 1 else BLUE, side=BLACK, light=56)


def arena(m):
    m.tint = None
    T = lambda q: 'RQXHV%s' % q
    ring(m, T)
    gate(m, 0, 'R', RED, None)
    gate(m, 3, 'V', BLUE, 0x60A8FF)
    stands(m, T)
    m.light(996, -215, 190, 0xE8E0FF, 400)
    m.light(996, -420, 50, 0x8050FF, 320)
    m.light(690, -110, 80, 0xFF5070, 230)
    m.light(1300, -110, 80, 0x4090FF, 230)
    for x0, y0, x1, y1, top in WINDOWS:
        m.R(x0, y0, x1, y1, floor=SILL, ceil=top, ftex='RQXHWT', ctex='RQXHWT', wall='RQXHWT', side='RQXHWS', sidetop='RQXHWU', light=210, glass=True)
