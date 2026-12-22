# TOOL ONLY. Writes RSQ Arcade Systems' route room, ArcadeSystems/maps/RSQAR00.wad to RSQAR12.wad: one copy per
# cluster number (the handoff's trap 1: a room in the leaving map's own cluster shows no story text).
#
# THE ROOM (owner 2026-12-21 18:58, after the bare one: "those renders i sent you promised a big game"; render 04,
# "the fork in world"). A hall, and in its north wall two doors onto two long lanes that run to a vanishing point:
# the LEFT LANE is the easier map and runs in nukage (green), the RIGHT LANE is the harder one and runs in lava
# (red). Both lanes are ribbed (every other 64 units the ceiling drops and the light falls) and end on a gate pad.
# The hall has a raised stand to start on, six pylons along its outer walls, a nukage river up its west side that runs on into the left lane, and a
# lava river up its east side that runs on into the right one.
#
# BUILT FOR RSQ GLOW IN THE DARK. It gives each sector TAG its own pair of colours, makes liquids glow and breathe in
# their own colour and shimmers gate pads cyan, so every part here has its own tag and the liquids are real liquid
# flats. Nothing is a line special and nothing hurts: zscript/rsqas/handler.zs reads where the player stands (the lanes'
# boxes are in LANES below and in the handler) and gives the three parts their own light colour when it loads.
#   python3 tools/arcade/mkroom.py
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mapkit import Map  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'ArcadeSystems', 'maps')
COPIES = 13
# the lanes: x from, x to; they start at y 256 and run to y 1088. The handler's copy: RSQAS_Handler.LANE_*.
LANES = ((-320, -64), (64, 320))
TAG_HALL, TAG_STAND, TAG_WEST, TAG_EAST, TAG_LEFT, TAG_RIGHT, TAG_GATE_L, TAG_GATE_R = 1, 2, 3, 4, 5, 6, 7, 8


def build():
    m = Map(64)
    m.sector('hall', 0, 256, 'FLOOR4_8', 'CEIL5_1', 232, TAG_HALL, 'TEKWALL4')
    m.sector('stand', 24, 256, 'FLAT23', 'CEIL5_1', 255, TAG_STAND, 'SUPPORT2')
    m.sector('step', 8, 256, 'FLAT5_4', 'CEIL5_1', 240, TAG_STAND, 'SUPPORT2')
    m.sector('west', -16, 256, 'NUKAGE1', 'CEIL5_1', 255, TAG_WEST, 'TEKWALL4')
    m.sector('east', -16, 256, 'LAVA1', 'CEIL5_1', 255, TAG_EAST, 'TEKWALL4')
    # the lanes: a walkway between two channels, in ribs
    for side, liq, wall, tag, gtag in (('l', 'NUKAGE1', 'COMPBLUE', TAG_LEFT, TAG_GATE_L), ('r', 'LAVA1', 'REDWALL', TAG_RIGHT, TAG_GATE_R)):
        m.sector(side + 'walk_hi', 0, 176, 'FLAT20', 'CEIL3_5', 255, tag, wall)
        m.sector(side + 'walk_lo', 0, 144, 'FLAT20', 'CEIL3_5', 176, tag, 'SUPPORT2')
        m.sector(side + 'liq_hi', -16, 176, liq, 'CEIL3_5', 255, tag, wall)
        m.sector(side + 'liq_lo', -16, 144, liq, 'CEIL3_5', 192, tag, 'SUPPORT2')
        m.sector(side + 'gate', 8, 176, 'GATE1', 'CEIL3_5', 255, gtag, wall)
    # the hall
    m.fill('hall', -448, -384, 448, 256)
    # the two rivers: each runs up the hall and on into its lane's outer channel
    m.fill('west', -320, -384, -256, 256)
    m.fill('east', 256, -384, 320, 256)
    m.fill('step', -192, -320, 192, -128)
    m.fill('stand', -128, -256, 128, -192)
    # pylons along the outer walls, clear of the view from the stand to the doors
    for px in (-448, 384):
        for py in (-256, -64, 128):
            m.fill(None, px, py, px + 64, py + 64)
    # the lanes
    for (x0, x1), side in zip(LANES, 'lr'):
        for k, y in enumerate(range(256, 1024, 64)):
            r = 'hi' if k % 2 == 0 else 'lo'
            m.fill(side + 'liq_' + r, x0, y, x1, y + 64)
            m.fill(side + 'walk_' + r, x0 + 64, y, x1 - 64, y + 64)
        m.fill(side + 'liq_hi', x0, 1024, x1, 1088)
        m.fill(side + 'gate', x0 + 64, 1024, x1 - 64, 1088)
    # the players, on the stand, looking at the doors
    m.thing(0, -224, 90, 1)
    for k, x in ((2, -64), (3, 64), (4, -96)):
        m.thing(x, -224, 90, k)
    # lamps: blue on the stand's corners, green by the left door, red by the right one, down each lane
    for x in (-176, 176):
        m.thing(x, -144, 0, 44)             # tall blue firestick
    for x in (-336, -48):
        m.thing(x, 224, 0, 45)              # tall green
    for x in (48, 336):
        m.thing(x, 224, 0, 46)              # tall red
    for (x0, x1), short in zip(LANES, (56, 57)):   # short green, short red
        for y in range(416, 1024, 256):
            m.thing((x0 + x1) // 2 - 28, y, 0, short)
            m.thing((x0 + x1) // 2 + 28, y, 0, short)
    for x in (-352, 352):
        for y in (-160, 32):
            m.thing(x, y, 0, 85)            # tall techno lamp
    return m


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    m = build()
    for c in range(COPIES):
        n = 'RSQAR%02d' % c
        open(os.path.join(OUT, n + '.wad'), 'wb').write(m.wad(n))
    print('wrote', COPIES, 'rooms to', os.path.normpath(OUT), 'cells', len(m.cells))
