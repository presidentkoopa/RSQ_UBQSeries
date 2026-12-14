"""THE TUTORIAL'S WALL SIGNS (2026-12-14, the owner at 06:25: "ONE SIGN ON THE WALL per room, with the room's name and the
conditions for clearing it. Nothing else floating"). Writes Controls/textures/signs/RQSGkkss.png: sign kk in state ss.

    python3 tools/training/gen_training_signs.py

Every sign is a wall texture 4 pixels a map unit, put on the map at scale 4 (gen_training_map.py SIGNS: the sidedef's
scalex/scaley), so it covers its wall piece exactly (128 x 192 on a door's face, 192 x 192 on a wall), the text flat on
the wall at eye height. A booth's sign is on the face of its north door (the wall that faces the booth's entrance): it
rises with the door when the booth is passed. Its states (training.zs SignState swaps the texture on the line, id 900 +
k): a clear condition turns green when done (ss = the bitmask of the done conditions); MONSTER RANK TESTS lights its
tiers COMMON, GREEN, BLUE as they are reached (ss 0 none yet, 1 .. 3 the tier reached, 4 passed: all lit).
The letters are the series' own: Visual Rewards' Score Small (VisualRewards/pk3/graphics/rsqvrwf/QWSWnnn.png, 4 texture
pixels a font pixel), coloured as Visual Rewards colours them (the face lit, the outline dark)."""
import os
import sys
from PIL import Image, ImageDraw

HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
GLYPHS = os.path.join(HUB, "VisualRewards", "pk3", "graphics", "rsqvrwf")
BASE = os.path.join(HUB, "Controls", "textures", "otex")
OUT = os.path.join(HUB, "Controls", "textures", "signs")
K = 4              # texture pixels a map unit (the map's scale on the sign's side)
CEIL = 192         # the wall's height: the texture's height, its top row at the ceiling, its bottom on the floor
PANEL_LO = 66      # the panel's lowest edge, map units over the floor (over the BEGIN / REPEAT plates, 14 .. 48, as the
                   # eye (44) sees them from the row: rig 2026-12-14, the plate hid the sign's foot at 24 .. 58)
# map units a font pixel (letters 7 font pixels tall): the biggest that fits, the name in 2 lines, the condition in 4
TITLE_FS, BODY_FS = (2.0, 1.75, 1.5), (2.0, 1.5, 1.25, 1.0)

GOLD, WHITE, GREEN, GRAY = (255, 208, 48), (255, 255, 255), (64, 255, 96), (110, 110, 110)
TIER_RGB = [(224, 224, 224), (64, 255, 64), (64, 144, 255)]
N = None
# the booths' signs (k 0 the entrance): name, the condition (segments: text, the condition's bit or None)
BOOTHS = {
    0: ("RSQ TUTORIAL", [("SHOOT OR TOUCH BEGIN TO START", N)]),
    1: ("TACTICAL RIG TESTS", [("HOLSTER AND RETRIEVE WITH YOUR MAIN HAND,", 0), (" THEN OFF HAND", 1)]),
    2: ("MONSTER RANK TESTS", [("COMMON", 0), (", ", N), ("GREEN", 1), (", ", N), ("BLUE", 2)]),
    3: ("HOLSTER TESTS", [("TAKE A GUN FROM THE RACK, ", N), ("HOLSTER IT,", 0), (" THEN DRAW IT", 1)]),
    4: ("WHEEL TESTS", [("OPEN THE WHEEL, PICK EACH GUN ON THE WALL", N)]),
    5: ("MELEE TESTS", [("JAB", 0), (", ", N), ("HOOK", 1), (", ", N), ("UPPERCUT", 2), (", THEN ", N), ("SWAT A FIREBALL", 3)]),
    6: ("BARREL TESTS", [("PULL A BARREL TO YOUR HAND,", 0), (" THEN THROW ONE AT THE DUMMY", 1)]),
    7: ("GRENADE TESTS", [("KILL ONE WITH A GRENADE OVER THE WALL", N)]),
    8: ("WATCH TESTS", [("LOOK AT YOUR WRIST", N)]),
    9: ("GALLERY TESTS", [("SHOOT 6 TARGETS", 0), (" AND ", N), ("RELOAD ONCE", 1)]),
    10: ("BOSS TESTS", [("STEP ON THE COIN PLATE,", 0), (" THEN BEAT THE BOSS", 1)]),
}
TIER_SIGN = 2
# the side rooms' wall signs (192 wide): 20 + i the specials wing's cabinets (state 1: its mod not loaded), 30 / 31 the hall's
# way to the wing / the gallery, 32 the colour gallery's own
WING = [("SABER", "SWING TO CUT, THROW IT ROUND"), ("SHIELDSAW", "DRAW IT, BLOCK THE FIREBALL"),
        ("GRAPPLE", "HOOK A WALL, FLY TO IT"), ("WHIP", "SWING WIDE, CRACK THE GROUND"),
        ("DARK ROOM", "LIGHT A FLARE"), ("SLOW MOTION", "CROSS YOUR WRISTS: TIME SLOWS"),
        ("LASER", "POINT YOUR GUN, FOLLOW THE DOT")]
WALLS = {30: ("SPECIALS WING", "THROUGH THIS DOOR"), 31: ("COLOR GALLERY", "THROUGH THIS DOOR"),
         32: ("COLOR GALLERY", "WEAKEST BY THE DOOR, STRONGEST AT THE FAR END")}


_glyphs = {}


def glyph(c):
    """character c's glyph at one texture pixel a font pixel (RGBA), or None (a space)"""
    o = ord(c)
    if 97 <= o <= 122:
        o -= 32
    if o not in _glyphs:
        p = os.path.join(GLYPHS, "QWSW%03d.png" % o)
        if o == 32 or not os.path.exists(p):
            _glyphs[o] = None
        else:
            im = Image.open(p).convert("RGBA")
            _glyphs[o] = im.resize((im.width // 4, im.height // 4), Image.NEAREST)
    return _glyphs[o]


def adv(c):
    g = glyph(c)
    return 4 if g is None else g.width


def text_w(s):
    return sum(adv(c) for c in s)


def tint(g, rgb):
    """Visual Rewards' colouring: the glyph's grey (the face light, the outline dark) times the colour"""
    px = g.load()
    out = Image.new("RGBA", g.size)
    po = out.load()
    for y in range(g.height):
        for x in range(g.width):
            r, gg, b, a = px[x, y]
            lum = max(r, gg, b) / 255.0
            po[x, y] = (int(rgb[0] * lum), int(rgb[1] * lum), int(rgb[2] * lum), a)
    return out


def wrap(segs, max_w):
    """segments (text, colour) into lines of (text, colour) runs, broken at spaces, each line at most max_w font pixels"""
    # words (word, colour, a space before it): a space at a segment's end or start parts it from its neighbour; a
    # segment that starts with no space ("," after a word) runs on from the word before
    words = []
    pend_space = False
    for text, rgb in segs:
        parts = text.split(" ")
        for i, p in enumerate(parts):
            if i > 0:
                pend_space = True
            if p == "":
                continue
            if words and not pend_space:
                words[-1] = (words[-1][0], words[-1][1], words[-1][2], words[-1][3] + [(p, rgb)])
            else:
                words.append((p, rgb, pend_space, []))
            pend_space = False
    lines, cur, w = [], [], 0
    for word, rgb, sp_before, tail in words:
        ww = text_w(word) + sum(text_w(t) for t, _ in tail)
        sp = 4 if (cur and sp_before) else 0
        if cur and w + sp + ww > max_w:
            lines.append(cur)
            cur, w, sp = [], 0, 0
        if sp:
            cur.append((" ", rgb))
        cur.append((word, rgb))
        cur.extend(tail)
        w += sp + ww
    if cur:
        lines.append(cur)
    return lines


def put_line(img, runs, f, y_px):
    """one line of runs, centred, f map units a font pixel, its top at texture row y_px"""
    m = int(round(f * K))
    w = sum(text_w(t) for t, _ in runs) * m
    x = (img.width - w) // 2
    for t, rgb in runs:
        for c in t:
            g = glyph(c)
            if g is not None:
                gi = tint(g, rgb).resize((g.width * m, g.height * m), Image.NEAREST)
                img.alpha_composite(gi, (x, y_px))
            x += adv(c) * m


def sign(width_u, base_tex, title, title_rgb, segs):
    """a sign texture: the wall's own texture (base_tex, enlarged K times) with a dark plate on it, the name over the
    condition, centred, the plate's foot PANEL_LO over the floor"""
    W, H = width_u * K, CEIL * K
    base = Image.open(os.path.join(BASE, base_tex + ".png")).convert("RGBA")
    base = base.resize((base.width * K, base.height * K), Image.NEAREST)
    img = Image.new("RGBA", (W, H))
    for y in range(0, H, base.height):
        for x in range(0, W, base.width):
            img.paste(base, (x, y))
    margin = 6        # map units each side
    for TITLE_F in TITLE_FS:
        tl = wrap([(title, title_rgb)], int((width_u - 2 * margin) / TITLE_F))
        if len(tl) <= 2:
            break
    for BODY_F in BODY_FS:
        bl = wrap(segs, int((width_u - 2 * margin) / BODY_F))
        if len(bl) <= 4 and PANEL_LO + 10 + len(tl) * 9 * TITLE_F + 3 + len(bl) * 9 * BODY_F <= CEIL - 12:
            break
    lh_t, lh_b = 9 * TITLE_F, 9 * BODY_F       # line heights, map units (7 font pixels and 2 between)
    gap = 3
    pad = 5
    block = len(tl) * lh_t + gap + len(bl) * lh_b
    top_z = PANEL_LO + pad + block + pad             # the plate's top, map units over the floor
    if top_z > CEIL - 8:
        raise SystemExit("sign %r is too tall (%d)" % (title, top_z))
    y0 = int((CEIL - top_z) * K)
    d = ImageDraw.Draw(img)
    d.rectangle([margin * K // 2, y0, W - 1 - margin * K // 2, int((CEIL - PANEL_LO) * K)], fill=(12, 12, 16, 255),
                outline=(200, 160, 40, 255), width=K)
    y = y0 + pad * K
    for ln in tl:
        put_line(img, ln, TITLE_F, y)
        y += int(lh_t * K)
    y += gap * K
    for ln in bl:
        put_line(img, ln, BODY_F, y)
        y += int(lh_b * K)
    return img.convert("RGB").quantize(colors=64)


def save(img, kk, ss):
    img.save(os.path.join(OUT, "RQSG%02d%02d.png" % (kk, ss)), optimize=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.startswith("RQSG") and f.endswith(".png"):
            os.remove(os.path.join(OUT, f))
    n = 0
    for k, (title, segs) in BOOTHS.items():
        bits = sorted({b for _, b in segs if b is not None})
        if k == TIER_SIGN:
            # 0 not started: every tier dim; s 1..3: the tiers up to s lit in their colours; 4 passed: all lit
            for s in range(5):
                lit = 3 if s == 4 else s
                cs = [(t, GRAY if (b is not None and b >= lit) else (TIER_RGB[b] if b is not None else WHITE)) for t, b in segs]
                save(sign(128, "ODOORE01", title, GREEN if s == 4 else GOLD, cs), k, s)
                n += 1
            continue
        for s in range(1 << len(bits)):
            cs = [(t, GREEN if (b is not None and s & (1 << bits.index(b))) else WHITE) for t, b in segs]
            save(sign(128, "ODOORE01", title, GOLD, cs), k, s)
            n += 1
    for i, (name, line) in enumerate(WING):
        save(sign(192, "OSPRTD14", name, GOLD, [(line, WHITE)]), 20 + i, 0)
        save(sign(192, "OSPRTD14", name, GRAY, [("NOT LOADED", GRAY)]), 20 + i, 1)
        n += 2
    for kk, (name, line) in WALLS.items():
        save(sign(192, "OBKMTD01" if kk == 32 else "OCOMPA00", name, GOLD, [(line, WHITE)]), kk, 0)
        n += 1
    print("wrote %d signs into %s" % (n, os.path.relpath(OUT, HUB)))


if __name__ == "__main__":
    main()
