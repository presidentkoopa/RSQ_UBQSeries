# TOOL ONLY. THE TWO BATHROOMS (owner 2026-12-24 11:23: "oh fuck we need a bathroom, with a glowing neon wash your hands that the polayer sees on their way out"; 11:50: "two monster-neutral bathrooms
# please, comfortable and clean. maybe a towel attendant"; 14:07, of the first pair, whose tiles I had painted: "toss it", "otex and the fortge"). ALL OF IT IS OTEX: green marble panels with a gold rim
# below, white brick tile above, a Greek key under the ceiling, white tile on the floor inside a border of green marble, walnut panels for the stalls and the counters. Four of them are drawn at
# half size or so (TEXTURES.bath). What stands in the rooms comes out of the Forge (forge/bath.py). mkroom.build() calls bath(m); the script, with the same numbers: zscript/rsqas/bath.zs.
#   The left room is the right one turned round in MX. Two real mirrors: line special 182.
MX = -372
X0, X1, Y0, Y1, D0, D1 = -308, -149, -490, -284, -360, -304
PANEL = '0LGHTI01'
RAIL, SINKS, DESK, HIGH = 48, 30, 31, 73                    # the panels' top; the two counters'; the stalls'


def bath(m):
    m.tint = 0xE8DEFF
    pic = lambda r, w: 'RQXB%s%s' % (r, w)                  # (bath_paint.py: L the marble panels, U the tile over them, S the stalls, C the counters, F the floor, E its border, K the key, R the ceiling, T a counter's top)
    def P(x0, y0, x1, y1, r='W', **q):
        k = dict(ceil=128, ftex='F', ctex='R', wall='U', side='U', sidetop='K', light=184, pegtop=True); k.update(q)
        m.R(x0, y0, x1, y1, **{a: pic(r, b) if isinstance(b, str) and len(b) == 1 else b for a, b in k.items()})

    def rooms(R, x0, y0, x1, y1):                           # a room: a ledge along its walls with the panels under it and the Greek key over it, a border on the floor
        R(x0 - 2, y0 - 2, x1 + 2, y1 + 2, floor=RAIL, ceil=112, ftex='T', side='L')
        R(x0, y0, x1, y1, ftex='E')
        R(x0 + 10, y0 + 10, x1 - 10, y1 - 10)
    rooms(P, -420, -420, -324, -274)                        # the way in
    P(-404, -274, -340, -256, ceil=94, ftex='E', wall='C', side='C', sidetop='RQXHWU', pegtop=False)
    P(-388, -350, -356, -318, ctex=PANEL, light=250)
    P(-420, -400, -324, -378, floor=DESK, ftex='T', side='C')
    for f, r in ((0, 'T'), (1, 'V')):
        R = lambda x0, y0, x1, y1, **q: P(*((x0, y0, x1, y1) if not f else (2 * MX - x1, y0, 2 * MX - x0, y1)), r, **q)
        rooms(R, X0, Y0, X1, Y1)
        R(-324, D0, X0, D1, ceil=80, ftex='E', wall='C', side='C', sidetop='U')
        R(-256, -400, -192, -336, ctex=PANEL, light=250)
        R(-278, Y1 - 24, -170, Y1, floor=SINKS, ftex='T', side='C')
        # (THE MIRRORS HANG LOWER, owner 2026-12-29: "the bathroom mirrors are too high we can't see ourselves it is over our heads": they began at 50, eyes are at 41. The ledge is cut away before them,
        # down to the counter. The frame: bath.zs; the neon round it: forge/bath.py)
        R(-278, Y1, -170, Y1 + 2, floor=SINKS, ceil=112, ftex='T', side='L')
        R(-276, Y1 + 2, -172, Y1 + 3, floor=35, ceil=81, light=255, sidetop='U', mirror=Y1 + 3)
        R(X1 - 28, -368, X1 - 4, -344, ftex='E', fence=True)                           # a chair
        post = lambda a, b: R(a, Y0 + 65, b, Y0 + 67, floor=HIGH, ftex='T', side='S')
        for i in range(3):
            x = X0 + 53 * i
            R(x + 14, Y0, x + 40, Y0 + 28, fence=True)                                 # a toilet
            if i: R(x - 1, Y0, x + 1, Y0 + 67, floor=HIGH, ftex='T', side='S')
            post(x + 1, x + 7); post(x + 47, x + 52)
        post(X0, X0 + 1); post(X1 - 1, X1)
    lamp = lambda x, y, z, c, r: [m.light(q, y, z, c[k], r) for k, q in enumerate((x, 2 * MX - x))]
    for x in (-408, -336): m.light(x, -412, 80, 0xFFC890, 80)
    for x in (-291, -161): lamp(x, -292, 80, (0xFFC890, 0xFFC890), 84)
    # what the neon throws on the floor and the walls (forge/bath.py NEON)
    pink, teal, vio = 0xFF3CA0, 0x28D8D8, 0x8246FF
    lamp(-296, -332, 92, (pink, pink), 72); lamp(-224, -316, 6, (pink, teal), 90); lamp(-228, -414, 84, (teal, pink), 100); m.light(-372, -368, 6, vio, 80); m.light(-372, -246, 70, vio, 110)
    m.tint = None
