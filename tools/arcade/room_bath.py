# TOOL ONLY. THE TWO BATHROOMS (owner 2026-12-24 11:23: "oh fuck we need a bathroom, with a glowing neon wash your hands that the polayer sees on their way out"; 11:50: "two monster-neutral bathrooms
# please, comfortable and clean. maybe a towel attendant"; 14:07, of the first pair, whose tiles I had painted: "toss it", "otex and the fortge"). ALL OF IT IS OTEX: green marble panels with a gold rim
# below, white brick tile above, a Greek key under the ceiling, white tile on the floor inside a border of green marble, walnut panels for the stalls and the counters. Four of them are drawn at
# half size or so (TEXTURES.bath). What stands in the rooms comes out of the Forge (forge/bath.py). mkroom.build() calls bath(m); the script, with the same numbers: zscript/rsqas/bath.zs.
#   The left room is the right one turned round in MX. Two real mirrors: line special 182.
MX = -372
X0, X1, Y0, Y1, D0, D1 = -308, -149, -490, -284, -360, -304
TILE, LOWER, WOOD, STALL, KEY, STONE, FIELD, EDGE, CREAM, PANEL = '0TL08A01', 'RQXBTL', 'RQXBTW', 'OWOODH33', 'OMRBLB47', '0MRBLF00', '0TL16B01', '0MRBLA44', '0MRBLB00', '0LGHTI01'
RAIL, SINKS, DESK, HIGH = 48, 30, 31, 73                    # the panels' top; the two counters'; the stalls'


def bath(m):
    m.tint = 0xFFEBD2
    base = dict(ceil=128, ftex=FIELD, ctex=CREAM, wall=TILE, side=TILE, sidetop=KEY, light=200, pegtop=True)

    def rooms(R, x0, y0, x1, y1):                           # a room: a ledge along its walls with the panels under it and the Greek key over it, a border on the floor, a lit cove
        R(x0 - 2, y0 - 2, x1 + 2, y1 + 2, floor=RAIL, ceil=112, ftex=STONE, side=LOWER)
        R(x0, y0, x1, y1, ftex=EDGE)
        R(x0 + 10, y0 + 10, x1 - 10, y1 - 10)
    P = lambda x0, y0, x1, y1, **q: m.R(x0, y0, x1, y1, **dict(base, **q))
    rooms(P, -420, -420, -324, -274)                        # the way in
    P(-404, -274, -340, -256, ceil=94, ftex=EDGE, wall=WOOD, side=WOOD, sidetop='RQXHWU', pegtop=False)
    P(-388, -350, -356, -318, ctex=PANEL, light=250)
    P(-420, -400, -324, -378, floor=DESK, ftex=STONE, side=WOOD)
    for f in (0, 1):
        R = lambda x0, y0, x1, y1, **q: P(*((x0, y0, x1, y1) if not f else (2 * MX - x1, y0, 2 * MX - x0, y1)), **q)
        rooms(R, X0, Y0, X1, Y1)
        R(-324, D0, X0, D1, ceil=80, ftex=EDGE, wall=WOOD, side=WOOD, sidetop=TILE)
        R(-256, -400, -192, -336, ctex=PANEL, light=250)
        R(-278, Y1 - 24, -170, Y1, floor=SINKS, ftex=STONE, side=WOOD)
        R(-276, Y1 + 2, -172, Y1 + 3, floor=50, ceil=96, light=255, side=TILE, sidetop=TILE, mirror=Y1 + 3)
        R(X1 - 28, -368, X1 - 4, -344, ftex=EDGE, fence=True)                          # a chair
        for i in range(3):
            x = X0 + 53 * i
            R(x + 14, Y0, x + 40, Y0 + 28, fence=True, ftex=FIELD)                          # a toilet
            if i: R(x - 1, Y0, x + 1, Y0 + 67, floor=HIGH, ftex=STONE, side=STALL)
            R(x + 1, Y0 + 65, x + 7, Y0 + 67, floor=HIGH, ftex=STONE, side=STALL); R(x + 47, Y0 + 65, x + 52, Y0 + 67, floor=HIGH, ftex=STONE, side=STALL)
        R(X0, Y0 + 65, X0 + 1, Y0 + 67, floor=HIGH, ftex=STONE, side=STALL); R(X1 - 1, Y0 + 65, X1, Y0 + 67, floor=HIGH, ftex=STONE, side=STALL)
    for x in (-408, -336): m.light(x, -412, 80, 0xFFC890, 88)
    for x in (-291, -161):
        for q in (x, 2 * MX - x): m.light(q, -292, 80, 0xFFC890, 96)
    for q in (-296, 2 * MX + 296): m.light(q, -332, 92, 0xFF50B0, 72)          # the neon's
    m.tint = None
    m.used.update(('OPALCC29', 'OWOODH33', KEY))                 # (inside TEXTURES.bath)
