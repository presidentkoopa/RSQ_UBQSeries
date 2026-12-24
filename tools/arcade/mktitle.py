# TOOL ONLY. Writes RSQ Arcade Systems' title map, ArcadeSystems/maps/TITLEMAP.wad: the scene behind the main menu.
#
# THE SCENE, SECOND PASS, IN THE TUTORIAL'S LOOK (owner 2026-12-21 19:11: "look at mod RSQ Control and it's training
# room, use that as an inspriation"; 18:58 "more colors n shit, come on GITD can do wild shit"; 17:58 "liquids,
# corpses, blood"). The same kit as the route room (tools/arcade/mkroom.py), under open sky, so RSQ Environment gives
# it weather and an hour:
#   a plaza of the dark hex floor inside clean OTEX walls with a white colour line
#   a STAIR of six wide slabs climbing north from the camera, each slab edged in its own colour (red to violet) and
#     its own sector tag, so RSQ Glow In The Dark gives every slab its own pair of colours
#   a channel of blood down the stair's west side and of nukage down its east; a field of lava beyond the blood and of
#     water beyond the nukage (real liquid flats: Glow In The Dark makes the walls round them glow and breathe)
#   light pylons standing in the channels beside every slab, a small light in the slab's colour on each
#   a gate at the top: two towers and a pad ringed in hazard stripes between them
#   the PLINTH, left of centre in front of the camera, ringed in hazard stripes: the marine's place (render 53)
#   the dead: bodies, blood and gibs on the plaza and the slabs
# Nothing here is a line special.
#   python3 tools/arcade/mktitle.py [OTEX pk3 folder, unpacked]
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rectmap import RectMap  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.normpath(os.path.join(HERE, '..', '..', 'ArcadeSystems'))
OUT = os.path.join(MOD, 'maps')
SKY, TOP = 'F_SKY1', 640
HAZARD, RIB, PAD = '0WRNGA01', 'OLGHTB01', '0TLPTA01'
SIX = (0xFF3850, 0xFF9028, 0xFFE038, 0x48FF78, 0x40B0FF, 0xA860FF)
ANIMS = ('0NUKEA01', '0LAVAD01', '0TLPTA01', '0BLODA01', '0WATER01')
STUDIO = (4000, 0, 90)     # the title's camera: x, y, facing
CAMERA = (104, -272, 98)    # x, y, facing: a little right of centre, looking up the stair
PLINTH = (-112, -24, 16, 104)     # on the stair's first slab, left of the camera's line
MAPPIC = 14680; TECHLAMP = (1,)     # RSQAS_MapPic and which (games.zs)


def lean(rgb, share):
    ch = [int(255 * (1 - share) + ((rgb >> sh) & 255) * share) for sh in (16, 8, 0)]
    return (ch[0] << 16) | (ch[1] << 8) | ch[2]


def build():
    m = RectMap(height=TOP, light=144, ceil=SKY)
    x0, y0, x1, y1 = -640, -448, 640, 1664
    m.tint = lean(0x8070FF, 0.25)
    m.R(x0, y0, x1, y1, tag=10)
    # the white line round the walls
    m.strip(x0 - 2, y0, x0, y1, 'RQAC00')
    m.strip(x1, y0, x1 + 2, y1, 'RQAC00')
    m.strip(x0, y0 - 2, x1, y0, 'RQAC00')
    m.strip(x0, y1, x1, y1 + 2, 'RQAC00')
    # the liquids
    m.tint = None
    m.R(-256, -64, -128, 1472, floor=-8, ftex='0BLODA01', tag=11, light=255)
    m.R(128, -64, 256, 1472, floor=-8, ftex='0NUKEA01', tag=12, light=255)
    m.R(-640, 192, -384, 1280, floor=-8, ftex='0LAVAD01', tag=13, light=255)
    m.R(384, 192, 640, 1280, floor=-8, ftex='0WATER01', tag=14, light=255)
    # near the camera: a pool of nukage to the right ringed in hazard stripes, a line of the six colours across the plaza
    m.R(272, -416, 528, -224, floor=0, ftex=HAZARD, tag=30, light=255)
    m.R(288, -400, 512, -240, floor=-8, ftex='0NUKEA01', tag=30, light=255)
    for k in range(6):
        m.R(-384 + 128 * k, -96, -256 + 128 * k, -84, ftex='RQAC%02d' % (4 + k), tag=10, light=255, special=8)
    # the stair: six slabs, each edged in its colour
    for k, rgb in enumerate(SIX):
        ya = -64 + 256 * k
        z = 8 + 12 * k
        m.tint = lean(rgb, 0.45)
        m.R(-128, ya, 128, ya + 256, floor=z, tag=20 + k, light=176)
        m.R(-128, ya, 128, ya + 12, floor=z, ftex='RQAC%02d' % (4 + k), tag=20 + k, light=255)
        for px in (-184, 168):                                  # a light pylon in each channel
            m.R(px, ya + 120, px + 16, ya + 136, floor=120 + 16 * k, side=RIB, tag=20 + k, light=255)
            m.light(px + (24 if px < 0 else -8), ya + 128, 96 + 16 * k, rgb, 144)
    # the gate
    m.tint = lean(0x60FFFF, 0.3)
    gz = 8 + 12 * len(SIX)
    m.R(-320, 1472, 320, 1664, floor=gz, tag=26, light=176)
    for tx in (-320, 192):
        m.R(tx, 1536, tx + 128, 1664, floor=gz + 320, tag=26, light=200)
        m.strip(tx, 1534, tx + 128, 1536, 'RQAC08', base=gz)
    m.R(-72, 1496, 72, 1640, floor=gz, ftex=HAZARD, tag=27, light=255)
    m.R(-60, 1508, 60, 1628, floor=gz, ftex=PAD, tag=27, light=255)
    m.light(0, 1568, gz + 64, 0x60FFFF, 256)
    # the plinth
    m.tint = None
    px0, py0, px1, py1 = PLINTH
    m.R(px0 - 16, py0 - 16, px1 + 16, py1 + 16, floor=24, ftex=HAZARD, tag=28, light=255)
    m.R(px0, py0, px1, py1, floor=40, tag=28, light=224)
    m.light((px0 + px1) // 2 + 72, (py0 + py1) // 2 - 48, 96, 0xFFFFFF, 192)

    # THE STUDIO (owner 2026-12-21 20:24: "just do a torso up close shot of our boi facing forward, that map is
    # disgusting"): a closed room far from the plaza, one plain backdrop, the camera and the marine in it. The title
    # shows this room and nothing of the plaza.
    cx, cy, ca = STUDIO
    m.tint = None
    # Open to the sky (owner 20:47: "what happend to the backfround ... the clouds or whatever"): a black floor under
    # the game's own sky, which is the storm when RSQ Environment is loaded. The outer ring's ceiling sits on its floor,
    # so no wall stands between the camera and the sky.
    m.R(cx - 768, cy - 256, cx + 768, cy + 1280, floor=0, ceil=0, ftex='RQAC10', wall='RQAC10', tag=0, light=255)
    m.R(cx - 704, cy - 192, cx + 704, cy + 1216, floor=0, ftex='RQAC10', wall='RQAC10', tag=0, light=255)
    m.T(cx, cy, 1, angle=ca)
    for k in (2, 3, 4):
        m.T(cx - 96 + 48 * (k - 2), cy - 40, k, angle=ca)
    for lx, ly in ((-592, -400), (592, -400), (-592, 1616), (592, 1616), (-336, 48), (336, 48)):
        m.T(lx, ly, MAPPIC, args=TECHLAMP)
    # the dead: dead marines, dead demons, blood, gibs
    dead = range(2, 14)                 # (games.zs WHAT)
    spots = ((-40, -8), (72, 112), (-88, 300), (56, 520), (-64, 780), (90, 1040), (-30, 1300), (40, 1420),
             (-336, -240), (300, -200), (-480, -96), (488, -64), (0, -352), (-112, -400), (208, -368), (-420, 60),
             (-320, 420), (320, 700), (-300, 1000), (310, 1340), (-520, 1450), (540, 1480), (-560, 1380), (420, -320))
    for n, (x, y) in enumerate(spots):
        m.T(x, y, MAPPIC, angle=(n * 77) % 360, args=(dead[n % len(dead)],))
    return m


if __name__ == '__main__':
    pack = sys.argv[1] if len(sys.argv) > 1 else None
    os.makedirs(OUT, exist_ok=True)
    m = build()
    data, (nv, nl, ns) = m.wad('TITLEMAP')
    open(os.path.join(OUT, 'TITLEMAP.wad'), 'wb').write(data)
    missing = m.copy_textures(pack, MOD, ANIMS)
    print('wrote TITLEMAP: %d vertices, %d lines, %d sectors, %d things%s' % (nv, nl, ns, len(m.things),
          ('; MISSING: ' + ' '.join(missing)) if missing else ''))
