# touch_official.py: Meta's own Touch controller pictures (Quest 2), one source for every picture of them:
#   design/readme_art/make_controls_quest2.py   screens/keys_controllers.png (the front page)
#   tools/howtoplay/gen_howtoplay.py            Controls/graphics/RSQCTTL.png, RSQCTTR.png (How To Play's CONTROLS tab)
# The art: design/readme_art/touch/touch_left.png, touch_right.png (768 x 956, light gray line art on transparent), from
# the owner's UZDXREMA repo (selaco branch, wadsrc/static/graphics/vrcontrollers/). (c) Meta (Oculus), used under Meta's
# image terms: design/readme_art/touch/ATTRIBUTION_META.txt (only to refer to the controller in the game and its
# manuals; no endorsement implied). Scaled, never redrawn, recolored or mirrored. Credited in the README's credits.
#
# POINTS: where each part is, in the source pictures' pixels (measured 2026-12-14 on 3x and 4x crops with a 10 px grid).
#   trig stick up lo grip         the CONTROLS tab's line ends, its words outside each controller (left of the left
#                                  one, right of the right one): the trigger's face, high (so its words stand above
#                                  the grip's and the two lines do not cross), stick cap, upper face button's top edge
#                                  (Y / B: the buttons sit side by side, so the line comes in over the lower one), lower
#                                  face button's outer edge (X / A), the grip button's middle
#   up_in lo_in grip_in           the front page's inner column (between the controllers): the upper button's inner
#                                  edge, the lower button's bottom edge, the grip's inner end
#   upc loc                       the upper and lower buttons' centres (not drawn on: the art carries its own letters)
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = {"L": os.path.join(HERE, "touch", "touch_left.png"), "R": os.path.join(HERE, "touch", "touch_right.png")}
SIZE = (768, 956)
POINTS = {
    "L": dict(trig=(340, 553), stick=(425, 313), up=(512, 376), lo=(400, 397), grip=(540, 561),
              up_in=(547, 395), lo_in=(437, 425), grip_in=(570, 566), upc=(512, 390), loc=(437, 394)),
    "R": dict(trig=(430, 550), stick=(342, 313), up=(254, 376), lo=(365, 397), grip=(233, 560),
              up_in=(221, 396), lo_in=(330, 424), grip_in=(200, 568), upc=(254, 388), loc=(327, 394)),
}


def load(side):
    """the source picture (Pillow RGBA)"""
    from PIL import Image
    return Image.open(SRC[side]).convert("RGBA")


def scaled(side, w, h):
    """the picture at w x h, alpha kept (resized premultiplied, so the transparent pixels' color cannot bleed in)"""
    from PIL import Image
    return load(side).convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")
