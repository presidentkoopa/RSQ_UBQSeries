# TOOL ONLY. Writes RSQ Arcade Systems' route room, ArcadeSystems/maps/RSQAR00.wad to RSQAR12.wad: one copy per
# cluster number (the handoff's trap 1: a room in the leaving map's own cluster shows no story text).
#
# THE ROOM, IN THE TUTORIAL'S LOOK (owner 2026-12-21 19:11: "look at mod RSQ Control and it's training room, use that
# as an inspriation"; 18:58, of the bare first room: "those renders i sent you promised a big game"). The Tutorial's
# six rules (tools/classroom/gen_classroom.py), kept here:
#   the same clean OTEX tile over the dark hex floor, the rooms dark, so RSQ Glow In The Dark carries the colour
#   a COLOUR LINE round the walls at 98..114: white in the hall, green down the left lane, red down the right one
#   the words are that colour (the handler's letters, the series' Score Small, on black boards with a white frame)
#   orange hazard stripes ring the stand, the lanes' mouths and the pads, and nothing else
#   the floor shows what a lane is: the left lane runs between two channels of nukage, the right one of lava
#   light panels in the ceiling, light ribs on the walls with a small light in the place's colour, tech lamps
# LIFE (owner 19:25: "spice up the room more, some life. a lamp maybe?"): tech lamps flank the boards, the lanes' mouths
# and the stand; the liquids move (ANIMDEFS.txt); the floor's colour lines swell and fall slowly; the boards' words type themselves in (the handler).
# A HALL and TWO LANES (render 04, "the fork in world"): the lanes run 832 units north into darkness, ribbed every 128
# units (a rib of light on each wall and the ceiling dropped across), which is what gives them a vanishing point. A line of
# colour in the hall's floor runs from the stand to each lane.
#
# Nothing is a line special and nothing hurts: zscript/rsqas/handler.zs reads where the player stands. Its copies of
# the numbers here: LANE_* and the boards' places (BOARD_*).
#   python3 tools/arcade/mkroom.py [OTEX pk3 folder, unpacked]
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rectmap import RectMap  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.normpath(os.path.join(HERE, '..', '..', 'ArcadeSystems'))
OUT = os.path.join(MOD, 'maps')
COPIES = 13
HALL = (-448, -256, 448, 256)
LANES = ((-400, -208), (208, 400))      # x from, x to; y 256 to 1088
LANE_END = 1088
BAY = 96                # a hall's posts and beam come every BAY units
PIT = (-184, -24, 184, 224)
C_WHITE, C_GREEN, C_RED, C_GOLD = 'RQAC00', 'RQAC01', 'RQAC02', 'RQAC03'
HAZARD, PANEL, RIB, PAD = '0WRNGA01', '0LGHTI01', 'OLGHTB01', '0TLPTA01'
TECHLAMP, TALLLAMP = 86, 85
GLOW = 8                # the sector special: its light swells and falls, slowly (nothing flashes)
ANIMS = ('0NUKEA01', '0LAVAD01')


from room_arena import arena  # noqa: E402
from room_lounge import BLACK, HIGH, bowling, lounge, outside  # noqa: E402


def lean(rgb, share):
    ch = [int(255 * (1 - share) + ((rgb >> sh) & 255) * share) for sh in (16, 8, 0)]
    return (ch[0] << 16) | (ch[1] << 8) | ch[2]


def build():
    m = RectMap(height=224, light=128)
    x0, y0, x1, y1 = HALL
    # ---- the hall
    m.tint = lean(0x8070FF, 0.25)
    # its floor is the halls' honeycomb, faint, in the room's own violet; its ceiling steps up from the walls to the middle,
    # a tube along the step; its walls are lit from their feet and their tops (tools/arcade/hallart.py)
    m.tint = None
    low, high, floor, roof, trim, lip = 'RQXHWL', 'RQXHWU', 'RQXHWF00', 'RQXHWC', 'RQXHWT', 'RQXHWS'
    # THE CEILING GOES UP INTO BLACK (owner 2026-12-23 12:06: "let's try and use GITD's enhanced darkness to hide the ceiling and the ends of the hallways"): along the
    # walls a cornice, a tube in its step, and from there on nothing, HIGH. F lays a piece of floor under all three
    def F(ax, ay, bx, by, **k):
        k = dict(dict(tag=1, side=lip, light=255), **k)
        m.R(ax, ay, bx, by, **dict(k, ceil=224, ctex=trim, sidetop=lip))
        for g, c in ((14, 236), (20, HIGH)):
            cx0, cy0, cx1, cy1 = max(ax, x0 + g), max(ay, y0 + g), min(bx, x1 - g), min(by, y1 - g)
            if cx0 < cx1 and cy0 < cy1:
                m.R(cx0, cy0, cx1, cy1, **dict(k, ceil=c, ctex=trim if c < HIGH else BLACK, sidetop=BLACK))
    F(x0, y0, x1, y1, ftex=floor, wall=trim)
    # THE CARPET (owner 2026-12-23 00:21, his picture: "a weird texture we can use for carpet. from the purple hall into the main room ... the holo maps keep their
    # wirereame flooring, and the exit halls keep their glowing tile, but i'd like to see this somewhere in the middle, maybe around the pit of maps"): out of the
    # purple hall, then all round the pit, a line of violet light at its edge. Everything outside it is the neon tile still.
    carpet, line = 'RQXCPT', 'RQAC09'
    for g, tex in ((2, line), (0, carpet)):
        F(-96 - g, y0, 96 + g, -110, ftex=tex)
        F(-296 - g, -112 - g, 296 + g, 236, ftex=tex)
    F(-96, -114, 96, -110, ftex=carpet)
    F(-200, 236, 200, y1, ftex=carpet)
    m.R(-48, -176, 48, -80, ceil=236, ctex=PANEL, ftex=carpet, side=lip, sidetop=BLACK, tag=1, light=255)       # the light panel over the stand, hung down out of the black
    # (A stand of three steps stood under it, 48 high, and he began on top of it. Owner 2026-12-22 22:53: "why is there a raised
    # platform as soon as i walk into it? that's goofy." The floor is flat now, and the lines of light meet where he begins.)
    # THE PIT (2026-12-22): where the holograms of the maps stand (zscript/rsqas/hologram.zs: BASE_Z, PIT_Z and the
    # places in roomart.zs). Two steps of 20 down, a hazard ring round it; the projectors' light is the script's. All of it is black, so that
    # RSQ Glow In The Dark, which lights dark walls, leaves nothing bright behind the holograms. There
    # is a way round it on both sides to the lanes, and it can be walked out of. The ceiling over it goes up, a tube round it.
    px0, py0, px1, py1 = PIT
    m.R(px0 - 8, py0 - 8, px1 + 8, py1 + 8, ftex=HAZARD, side='RQAC10', sidetop=BLACK, tag=1, light=255, ceil=HIGH, ctex=BLACK)
    m.R(px0, py0, px1, py1, floor=-20, ceil=HIGH, ftex='RQAC10', ctex='RQAC10', wall='RQAC10', side='RQAC10', tag=1, light=96)
    m.R(px0 + 16, py0 + 16, px1 - 16, py1 - 16, floor=-40, ceil=HIGH, ftex='RQAC10', ctex='RQAC10', wall='RQAC10', side='RQAC10', tag=1, light=72)
    # a line of colour in the floor from the stand to each lane
    for (lx0, lx1), n, sx in zip(LANES, 'GR', (-1, 1)):
        cx = (lx0 + lx1) // 2
        along, across = 'RQXH%sA' % n, 'RQXH%sL' % n
        a, b = sorted((0, cx + sx * 8))
        F(a, -136, b, -120, ftex=across, extra=' ypanningfloor = 8.0;')
        pan = ' xpanningfloor = 8.0;'
        F(cx - 8, -128, cx + 8, y1, ftex=along, extra=pan)
    # the white line round the hall's walls (not across the lanes' mouths or the boards)
    m.strip(x0 - 2, y0, x0, y1, lip, room_wall=low, over=high)
    m.strip(x1, y0, x1 + 2, y1, lip, room_wall=low, over=high)
    m.strip(x0, y0 - 2, -120, y0, lip, room_wall=low, over=high)
    m.strip(120, y0 - 2, x1, y0, lip, room_wall=low, over=high)
    for a, b in ((x0, LANES[0][0]), (LANES[0][1], -196), (196, LANES[1][0]), (LANES[1][1], x1)):
        m.strip(a, y1, b, y1 + 2, lip, room_wall=low, over=high)
    # (the three boards hang on the wall that sinks, between the lanes: below, tag 11)
    # THE THIRD HALL, behind the stand (zscript/rsqas/fallen.zs): built as the two ahead, in the room's violet, its walk as wide as itself.
    # THE FOURTH, IN THE NORTH WALL BETWEEN THE TWO LANES (owner 2026-12-23 06:51: "'Found all Secrets!' appears, and a wall lowers to show a different color
    # hallway, maybe a rainbow one? with corpses leading INTO it"): the same hall again, its own textures (TEXTURES.rainbow; shaders/rsqas/rainbow.fp gives
    # them their colors), behind a wall that is all there is between the lanes, the three boards on it: sector tag 11, its floor at the top until secret.zs lowers it.
    def deep(n, tag, far, first):
        T = lambda q: 'RQXH%s%s' % (n, q)
        trim, lip, post = T('T'), T('S'), T('P')
        vx0, vx1 = -96, 96

        def V(xa, a, xb, b, **k):                                   # a and b: how far into the hall
            ya, yb = (y1 + a, y1 + b) if far > 0 else (y0 - b, y0 - a)
            m.R(xa, ya, xb, yb, tag=tag, **k)
        for k in range(8):
            a, b = BAY * k + (first if k == 0 else 0), BAY * (k + 1)
            lit = int(255 * max(0.0, 1.0 - k / 6.5) ** 1.25)
            wall, aw = T('W%d' % (k % 3)), a + 11 if k == 0 else a
            if k > 5: wall = trim = lip = post = BLACK                 # (its end is not there to be seen)
            top, ground = (BLACK, BLACK) if k > 5 else (T('C'), T('F00'))
            V(vx0 - 10, aw, vx0, b, floor=14, ceil=146, ftex=trim, ctex=trim, wall=wall, side=lip, light=lit)
            V(vx1, aw, vx1 + 10, b, floor=14, ceil=146, ftex=trim, ctex=trim, wall=wall, side=lip, light=lit)
            V(vx0, a, vx1, b, floor=0, ceil=160, ftex=ground, ctex=trim, wall=wall, side=lip, light=lit)
            V(vx0 + 32, a, vx1 - 32, b, floor=0, ceil=172, ftex=ground, ctex=top, wall=wall, side=lip, light=lit)
            V(vx0 + 10, a, vx1 - 10, a + 10, floor=0, ceil=144, ftex=ground, ctex=trim, wall=wall, side=lip, light=lit)
            for xa, xb in ((vx0 - (10 if k else 0), vx0 + 10), (vx1 - 10, vx1 + (10 if k else 0))):
                V(xa, a, xb, a + 10, floor=172, ceil=172, ftex=trim, ctex=trim, side=post, light=lit)
        trim, lip = T('T'), T('S')
        V(vx0, first, vx1, first + 1, ceil=160, ftex=trim, ctex=trim, wall=T('W0'), side='RQXHWT', light=200 if not first else 255)
        V(vx0 + 10, first + 1, vx1 - 10, first + 10, ceil=144, ftex=HAZARD, ctex=trim, side=lip, light=255)
    deep('V', 9, -1, 0)
    deep('Z', 10, 1, 10)
    m.R(-196, y1, 196, y1 + 10, floor=208, ceil=208, ftex='RQXCPT', ctex='RQXHWT', wall='RQXHWT', side='RQXHWL', sidetop=high, light=255, tag=11)
    F(-8, y0, 8, -136, ftex='RQXHVL')     # a line in the floor to the stand
    trim, lip = 'RQXHWT', 'RQXHWS'
    # light ribs and lamps
    for wx, xa, xb in ((x0, x0, x0 + 8), (x1, x1 - 8, x1)):
        for ry in (-160, 128):
            m.R(xa, ry - 8, xb, ry + 8, floor=224, ceil=224, tag=1, side=RIB, light=255, ftex=trim, ctex=trim)
            m.light(xa + (12 if wx == x0 else -4), ry, 110, 0xB0A0FF, 96)
    for lx, ly in ((x0 + 24, y0 + 24), (x1 - 24, y0 + 24)):
        m.T(lx, ly, TALLLAMP, angle=90)
    for lx in (-204, 204):                                      # beside the boards (two stood between them, in the way of the wall that sinks)
        m.T(lx, y1 - 14, TECHLAMP, angle=270)
    for (la, lb) in LANES:                                      # a tall lamp each side of each lane's mouth
        m.T(la - 20, y1 - 20, TALLLAMP, angle=270)
        m.T(lb + 20, y1 - 20, TALLLAMP, angle=270)
    for lx in (-116, 116):                                      # and each side of the third's
        m.T(lx, y0 + 20, TALLLAMP, angle=90)
    # ---- the lanes: each runs north and FADES TO DARKNESS (owner 2026-12-21 19:42: "the level select corridors end in a
    # fade to darkness, once we walk in we 'end' or 'teleport' to next maop"). No torches (owner 19:43). Walking into the
    # dark is the choice (the handler's LANE_GO).
    # NEON HALLS (owner 2026-12-22 09:07, of his render 15: "maybe something like this for our hallways, remember we have
    # GITD and the neon shader could really kickass in this tiny room if we build enough steps and details in the walls",
    # 09:07 "or floor or ceiling"). From the middle out: a floor of honeycomb whose light runs away into the dark, a line
    # of light at its edge, the channel of nukage or lava, a ledge with a tube along its lip, the panelled wall set back
    # behind it, a cornice with a tube along its lip, and a raised ceiling with one along its edge. Every BAY a pair of
    # posts and a beam, each with its tube, and a line across the floor under them: a ring of light, eight of them, each
    # dimmer than the last. The surfaces carry their neon painted in (tools/arcade/hallart.py); the handler of
    # zscript/rsqas/halls.zs hangs a glowing ring on each rib and lets the light run down the hall.
    m.tint = None
    for (lx0, lx1), liquid, ctex, n, tag in zip(LANES, ('0NUKEA01', '0LAVAD01'), (C_GREEN, C_RED), 'GR', (5, 6)):
        T = lambda q: 'RQXH%s%s' % (n, q)
        trim, lip, post = T('T'), T('S'), T('P')
        bays = (LANE_END - y1) // BAY
        pan = ' xpanningfloor = %d.0; xpanningceiling = %d.0;' % ((-(lx0 + 32)) % 128, (-(lx0 + 32)) % 128)
        for k in range(bays):
            ya, yb = y1 + BAY * k, y1 + BAY * (k + 1)
            lit = int(255 * max(0.0, 1.0 - k / (bays - 1.5)) ** 1.25)
            over = dict(tag=tag, light=lit)
            wall = T('W%d' % (k % 3))
            top, ground = T('C'), T('F00')
            trim, lip, post, glow, wet = T('T'), T('S'), T('P'), ctex, liquid
            if k > 5: wall = trim = lip = post = top = ground = glow = wet = BLACK          # its far end is not there to be seen
            m.wall, plain = wall, m.wall                        # (also the hall's end)
            yw = ya + 11 if k == 0 else ya                      # nothing of the hall is wider than its mouth in the room's wall
            # the wall, set back behind a ledge and under a cornice (its lips carry the tubes)
            m.R(lx0 - 10, yw, lx0, yb, floor=14, ceil=146, ftex=trim, ctex=trim, wall=wall, side=lip, **over)
            m.R(lx1, yw, lx1 + 10, yb, floor=14, ceil=146, ftex=trim, ctex=trim, wall=wall, side=lip, **over)
            # the channel, and the lower ceiling over it
            m.R(lx0, ya, lx1, yb, floor=-8, ceil=160, ftex=wet, ctex=trim, side=lip, **over)
            # the walk, its two edges a line of light, under the raised ceiling
            m.R(lx0 + 30, ya, lx1 - 30, yb, floor=0, ceil=160, ftex=glow, ctex=trim, side=lip, **over)
            m.R(lx0 + 32, ya, lx1 - 32, yb, floor=0, ceil=172, ftex=ground, ctex=top, side=lip, extra=pan, **over)
            # the rib: the beam, the posts, and the line across the floor
            m.R(lx0 + 10, ya, lx1 - 10, ya + 10, floor=-8, ceil=144, ftex=wet, ctex=trim, side=lip, **over)
            m.R(lx0 + 30, ya, lx1 - 30, ya + 10, floor=0, ceil=144, ftex=glow, ctex=trim, side=lip, **over)
            m.R(lx0 + 32, ya, lx1 - 32, ya + 10, floor=0, ceil=144, ftex=ground, ctex=trim, side=lip, extra=pan, **over)
            m.R(lx0 + 32, ya + 4, lx1 - 32, ya + 6, floor=0, ceil=144, ftex=glow, ctex=glow, side=lip, **over)
            for xa, xb in ((lx0 - (10 if k else 0), lx0 + 10), (lx1 - 10, lx1 + (10 if k else 0))):
                m.R(xa, ya, xb, ya + 10, floor=172, ceil=172, ftex=trim, ctex=trim, side=post, **over)
            m.wall = plain
        trim, lip = T('T'), T('S')
        m.R(lx0, y1, lx1, y1 + 1, ceil=160, ftex=trim, ctex=trim, side='RQXHWT', tag=tag, light=200)     # the wall over the mouth
        m.R(lx0 + 30, y1 + 1, lx1 - 30, y1 + 10, ceil=144, ftex=HAZARD, ctex=trim, side=lip, tag=tag, light=255)     # the mouth
    # THE BAR ROOM (owner 2026-12-23 01:31: "it needs to be clsoed off at one end, maybe bigger"; 01:46: "half octoagon off the bar, large, across from the bar so the
    # abrtender and customers can watch"; all its numbers: /home/claude/lanes/BARROOM.md): behind this room's east wall, as long as the arena's window, which is its
    # whole south side. Carpet, with a border of the neon tile; the white line round its walls; a corner of solid wall for the counter's closed end to run into.
    # The bar, the pool table, the booths and the rest are models (bar.zs, pool.zs, lounge.zs).
    trim, lip = 'RQXHWT', 'RQXHWS'
    bx0, bx1, by0, by1, in0, in1, corner = 452, 1136, 36, 248, 40, 150, 488
    # (the lounge begins at bx1, where its east wall was: room_lounge.py. Its cornice and the black over it are laid as the break room's are)
    def B(ax, ay, bx, by, **k):
        k = dict(dict(wall=low, side=lip, light=215), **k)
        m.R(ax, ay, bx, by, **dict(k, ceil=192, ctex=trim, sidetop=lip))
        for g, c in ((12, 204), (18, HIGH)):
            for qx0, qy0, qx1, qy1 in ((corner + g, by0 + g, bx1, by1 - g), (bx0 + g, by0 + g, corner + g, in1 - g)):
                cx0, cy0, cx1, cy1 = max(ax, qx0), max(ay, qy0), min(bx, qx1), min(by, qy1)
                if cx0 < cx1 and cy0 < cy1:
                    m.R(cx0, cy0, cx1, cy1, **dict(k, ceil=c, ctex=trim if c < HIGH else BLACK, sidetop=BLACK))
    for g, tex in ((0, floor), (15, 'RQAC09'), (17, 'RQXCPT')):
        B(corner + g, by0 + g, bx1, by1 - g, ftex=tex)
        B(bx0 + (0 if g < 17 else -6), max(by0 + g, in0), corner + 30, in1 - g, ftex=tex)
    B(bx0, by0, corner, in0, ftex=floor)
    B(bx1 - 4, by0, bx1, by1, ftex='RQXCPT'); B(bx1 - 6, by0 + 15, bx1 - 4, by1 - 15, ftex='RQAC09')         # the border closes across the way into the lounge
    for ya, yb, c in ((by0, by0 + 12, 192), (by1 - 12, by1, 192), (by0 + 12, by0 + 18, 204), (by1 - 18, by1 - 12, 204)):         # the cornice's ends, seen from the lounge
        m.R(bx1 - 4, ya, bx1, yb, ceil=c, ftex='RQXCPT', ctex=trim, wall=low, side=lip, sidetop=BLACK, light=215)
    m.R(948, by1 - 15, 1097, by1, ceil=192, ftex='RQAC09', ctex=trim, wall=low, side=lip, sidetop=lip, light=215); m.R(950, by1 - 17, 1095, by1, ceil=192, ftex='RQXCPT', ctex=trim, wall=low, side=lip, sidetop=lip, light=215)
    F(440, 120, 448, 136, ftex=floor, wall=trim)                                    # (a rib stood where the way in is)
    m.R(446, in0, bx0, in1, ceil=128, ftex='RQXCPT', ctex=trim, wall=lip, side=lip, sidetop=high, light=255)               # the way in
    m.R(446, in0, 449, in1, ceil=128, ftex='RQAC09', ctex=trim, wall=lip, side=lip, sidetop=high, light=255)                # the line of light he steps over
    F(320, 52, x1 - 2, 138, ftex='RQAC09'); F(312, 54, x1 - 2, 136, ftex='RQXCPT')      # the carpet runs over from the pit
    for a, b in ((corner, 520), (720, 980), (1065, bx1 - 6)):                              # (the door to the bowling room is between the last two)
        m.strip(a, by1, b, by1 + 2, lip, room_wall=low, over=high)
    for sx in (520, 624):                                       # what the two cameras see, over the bottles (arena.zs hangs the pictures)
        m.R(sx, by1, sx + 96, by1 + 2, floor=124, ceil=180, ftex='RQAC10', ctex='RQAC10', wall='RQAC10', side=low, sidetop=high, light=255)
    m.strip(616, by1, 624, by1 + 2, lip, room_wall=low, over=high)
    for lx, ly, lz, c, r in ((560, 140, 90, 0xFF3C96, 120), (690, 140, 90, 0x28F6E0, 120), (880, 152, 60, 0xFFD090, 130), (910, 70, 80, 0xFF3C96, 110), (1066, 180, 90, 0xB0A0FF, 130)):
        m.light(lx, ly, lz, c, r)
    arena(m)                                                    # PLACE YOUR BETS, behind the bar room's window (room_arena.py)
    lounge(m)
    bowling(m)
    outside(m)
    m.tint = None
    # the players, on the stand, looking at the boards
    m.T(0, -128, 1, angle=90)
    for k, x in ((2, -64), (3, 64), (4, -96)):
        m.T(x, -128, k, angle=90)
    return m


if __name__ == '__main__':
    pack = sys.argv[1] if len(sys.argv) > 1 else None
    os.makedirs(OUT, exist_ok=True)
    m = build()
    for c in range(COPIES):
        n = 'RSQAR%02d' % c
        data, (nv, nl, ns) = m.wad(n)
        open(os.path.join(OUT, n + '.wad'), 'wb').write(data)
    missing = m.copy_textures(pack, MOD, ANIMS)
    for w in m.check():
        print('WRONG:', w)
    print('wrote %d rooms: %d vertices, %d lines, %d sectors, %d things%s' % (COPIES, nv, nl, ns, len(m.things),
          ('; MISSING: ' + ' '.join(missing)) if missing else ''))
