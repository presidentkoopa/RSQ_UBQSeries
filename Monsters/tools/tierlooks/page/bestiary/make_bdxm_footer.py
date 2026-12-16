"""RSQ BDXM Bestiary cover footer (owner 2026-12-16 13:36: "this one should say, RSQ Optimize, next to RSQ Miniboss ... it
needs bd22 to run so it may as well have rsq optimize with it"). Repaints the gold footer line of the BDXM cover, its
Tier Looks still and every frame of its Tier Looks GIF; everything else stays as it was. The Babel cover keeps its own
line (make_babel_cover.py repaints it).

Run: python3 make_bdxm_footer.py   (then make_babel_cover.py and make_babel_cover_anim.py, which start from the BDXM cover)"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_live_tiers as LT

REPO = os.path.abspath(os.path.join(HERE, '../../../../..'))
DOCS = os.path.join(REPO, 'Monsters/docs/bestiary')
W, BG = 1275, (11, 11, 14)
POP = '/usr/share/fonts/truetype/google-fonts/Poppins-%s.ttf'
FOOT_Y = 1531                                       # the gold line (make_cover2.py FOOT_Y)
LINE = 'RSQ MONSTERS  ·  RSQ BDXMTIERS  ·  RSQ MINIBOSS  ·  RSQ OPTIMIZATION'
GOLD = (232, 185, 49)


def repaint(im):
    im = im.convert('RGB')
    d = ImageDraw.Draw(im)
    d.rectangle((0, FOOT_Y - 4, W - 1, FOOT_Y + 27), fill=BG)
    f = ImageFont.truetype(POP % 'Bold', 19)
    d.text(((W - d.textlength(LINE, font=f)) / 2, FOOT_Y), LINE, font=f, fill=GOLD)
    return im


def main():
    for name in ('RSQ_BDXM_01_Cover.png', 'RSQ_BDXM_01_Cover_Tier_Looks.png'):
        p = os.path.join(DOCS, name)
        repaint(Image.open(p)).save(p)
        print(p)
    p = os.path.join(DOCS, 'RSQ_BDXM_01_Cover_Tier_Looks.gif')
    g = Image.open(p)
    ms = g.info.get('duration', 90)
    frames = []
    for i in range(g.n_frames):
        g.seek(i)
        frames.append(np.asarray(repaint(g.convert('RGBA'))))
    LT.write_gif(frames, p, ms)
    print(p, len(frames), 'frames', round(os.path.getsize(p) / 1e6, 2), 'MB')


if __name__ == '__main__':
    main()
