# TOOL ONLY. Writes RSQ Arcade Systems' title map, ArcadeSystems/maps/TITLEMAP.wad: the scene behind the main menu.
#
# THE SCENE, FIRST PASS (owner 2026-12-21: "we want an interesting backdrop but we don't have a lot to work with";
# 17:58 "let's improve the map over time, liquids, corpses, blood"; 18:58 "more colors n shit, come on GITD can do
# wild shit"). Open sky, so RSQ Environment gives it weather and an hour. A stair of six wide steps climbs north from
# the camera to a gate between two towers, each step its own sector tag, so RSQ Glow In The Dark gives every step its
# own pair of colours. A lake of blood lies to the west and a lake of nukage to the east, each with three islands and a
# pylon on each; a moat of lava burns behind the gate and a strip of water lies under the camera. The liquids are real
# liquid flats: Glow In The Dark makes the walls round them glow and breathe in the liquid's colour. The dead are
# everywhere: impaled and twitching on the islands, piled on the steps, pools of blood between.
#
# The marine's own platform is the 'plinth', left of centre in front of the camera (render 53's framing). Nothing here
# is a line special. zscript/rsqas/title.zs gives each tag its own light colour, for when Glow In The Dark is not loaded.
#   python3 tools/arcade/mktitle.py
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mapkit import Map  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'ArcadeSystems', 'maps')
SKY = 'F_SKY1'
STEPS = 6
# tags: 10 ground, 11 blood lake, 12 nukage lake, 13/14 the ledges, 15/16 the islands, 20..25 the steps, 26 the gate,
# 27 the lava moat, 28 the plinth, 29 the water
CAMERA = (112, -256, 100)   # x, y, facing: a little right of centre, close to the first step, looking up the stair


def build():
    m = Map(64)
    top = 640
    m.sector('ground', 0, top, 'RROCK09', SKY, 255, 10, 'ROCKRED1')
    m.sector('blood', -24, top, 'BLOOD1', SKY, 224, 11, 'ROCKRED1')
    m.sector('nukage', -24, top, 'NUKAGE1', SKY, 224, 12, 'ROCKRED1')
    m.sector('ledge_w', 8, top, 'FLAT5_4', SKY, 200, 13, 'METAL')
    m.sector('ledge_e', 8, top, 'FLAT5_4', SKY, 200, 14, 'METAL')
    m.sector('isle_w', 12, top, 'RROCK03', SKY, 208, 15, 'SP_ROCK1')
    m.sector('isle_e', 12, top, 'RROCK03', SKY, 208, 16, 'SP_ROCK1')
    for k in range(STEPS):
        m.sector('step%d' % k, 16 + 20 * k, top, 'FLAT23' if k % 2 == 0 else 'FLAT20', SKY, 255, 20 + k, 'SUPPORT2')
    m.sector('gate', 16 + 20 * STEPS, top, 'GATE3', SKY, 255, 26, 'SUPPORT3')
    m.sector('lava', -24, top, 'LAVA1', SKY, 255, 27, 'ROCKRED1')
    m.sector('plinth', 32, top, 'FLAT23', SKY, 255, 28, 'SUPPORT2')
    m.sector('water', -16, top, 'FWATER1', SKY, 224, 29, 'ROCKRED1')

    m.fill('ground', -832, -512, 832, 1984)
    m.fill('water', -832, -512, 832, -448)
    m.fill('blood', -832, -256, -256, 1408)
    m.fill('nukage', 256, -256, 832, 1408)
    m.fill('ledge_w', -256, -64, -128, 1472)
    m.fill('ledge_e', 128, -64, 256, 1472)
    for k in range(STEPS):
        m.fill('step%d' % k, -128, -64 + 256 * k, 128, 192 + 256 * k)
    m.fill('gate', -320, 1472, 320, 1664)
    m.fill('lava', -832, 1728, 832, 1984)
    # the gate's two towers, and the islands with a pylon on each
    for x in (-320, 192):
        m.fill(None, x, 1536, x + 128, 1664)
    for side, key, sx in (('w', 'isle_w', -640), ('e', 'isle_e', 448)):
        for y in (128, 576, 1024):
            m.fill(key, sx, y, sx + 192, y + 192)
            m.fill(None, sx + 64, y + 64, sx + 128, y + 128)
    m.fill('plinth', -256, -128, -128, 0)

    cx, cy, ca = CAMERA
    m.thing(cx, cy, ca, 1)
    for k in (2, 3, 4):
        m.thing(cx + 48 * (k - 1), cy - 32, ca, k)
    # light: torches up the stair, red and blue and green in turn; candelabra on the gate
    kinds = (46, 44, 45)        # tall red, blue, green firesticks
    for k in range(STEPS):
        y = 64 + 256 * k
        m.thing(-160, y, 0, kinds[k % 3])
        m.thing(160, y, 0, kinds[(k + 1) % 3])
    for x in (-160, 160):
        m.thing(x, 1504, 0, 35)             # candelabra
    m.thing(-96, 1568, 0, 41)               # evil eyes on the gate
    m.thing(96, 1568, 0, 41)
    # the dead. On the islands: impaled, twitching, heads on sticks, a torch each
    for sx, torch in ((-640, 46), (448, 45)):
        for n, y in enumerate((128, 576, 1024)):
            m.thing(sx + 32, y + 32, 0, (25, 26, 27)[n])
            m.thing(sx + 160, y + 32, 0, (28, 25, 26)[n])
            m.thing(sx + 32, y + 160, 0, (29, 28, 25)[n])
            m.thing(sx + 160, y + 160, 0, torch)
    # on the ledges and the ground: dead marines, dead demons, blood, gibs, burnt trees
    dead = (15, 18, 19, 20, 21, 22, 10, 12, 24, 79, 80, 81)
    spots = ((-192, 96), (192, 224), (-208, 480), (176, 608), (-176, 864), (208, 992), (-200, 1248), (184, 1376),
             (-64, -160), (48, -256), (-320, -256), (352, -224), (-480, -320), (512, -288), (0, -352), (-144, -400))
    for n, (x, y) in enumerate(spots):
        m.thing(x, y, (n * 77) % 360, dead[n % len(dead)])
    for n, (x, y) in enumerate(((-96, 320), (64, 832), (-32, 1344), (96, 1100), (-80, 580))):
        m.thing(x, y, 0, (24, 79, 80, 81, 10)[n])
    for x, y in ((-704, -320), (704, -256), (-560, -192), (624, -400), (-384, 1568), (416, 1600)):
        m.thing(x, y, 0, 43)                # burnt tree
    for x, y in ((-768, 1600), (768, 1600)):
        m.thing(x, y, 0, 54)                # big tree
    return m


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    m = build()
    open(os.path.join(OUT, 'TITLEMAP.wad'), 'wb').write(m.wad('TITLEMAP'))
    print('wrote TITLEMAP: cells', len(m.cells), 'things', len(m.things))
