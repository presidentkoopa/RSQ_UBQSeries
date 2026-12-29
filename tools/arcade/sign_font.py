# TOOL ONLY. Writes ArcadeSystems/zscript/rsqas/signfont.zs: the lane boards' letters (graphics/rsqas/RQAW<nnn>.png, 28 dots high, as wide as each is) as rectangles,
# so that a board's words can be painted into one picture (zscript/rsqas/handler.zs PaintSigns) and not stand there a picture a letter. A letter has two tones: its
# face, and the darker shade under it (in RQAW 255 and 66 of 255; the colored sets are the same shapes).
#   python3 tools/arcade/sign_font.py
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.normpath(os.path.join(HERE, '..', '..', 'ArcadeSystems'))
FIRST, LAST = 33, 96


def cuts(mask, w, h):
    """greedy rectangles over a set of dots"""
    left, out = set(mask), []
    for y in range(h):
        for x in range(w):
            if (x, y) not in left:
                continue
            x1 = x
            while (x1 + 1, y) in left:
                x1 += 1
            y1 = y
            while all((q, y1 + 1) in left for q in range(x, x1 + 1)):
                y1 += 1
            for yy in range(y, y1 + 1):
                for xx in range(x, x1 + 1):
                    left.discard((xx, yy))
            out.append((x, y, x1 - x, y1 - y))
    return out


def build():
    wide, frm, many, all_ = [], [], [], []
    for ch in range(FIRST, LAST + 1):
        p = os.path.join(MOD, 'graphics', 'rsqas', 'RQAW%03d.png' % ch)
        frm.append(len(all_))
        if not os.path.exists(p):
            wide.append(0); many.append(0)
            continue
        im = Image.open(p).convert('RGBA')
        w, h = im.size
        assert w <= 32 and h <= 32, (ch, w, h)
        px = im.load()
        face = {(x, y) for y in range(h) for x in range(w) if px[x, y][3] > 127 and px[x, y][0] > 160}
        shade = {(x, y) for y in range(h) for x in range(w) if px[x, y][3] > 127 and px[x, y][0] <= 160}
        n = 0
        for tone, m in ((0, face), (1, shade)):
            for x, y, cw, chh in cuts(m, w, h):
                all_.append(x | y << 5 | cw << 10 | chh << 15 | tone << 20); n += 1
        wide.append(w); many.append(n)
    row = lambda a: ', '.join(str(v) for v in a)
    s = ('// WRITTEN BY tools/arcade/sign_font.py: the lane boards\' letters (graphics/rsqas/RQAW<nnn>.png) as rectangles, x | y << 5 | (width - 1) << 10 | (height - 1) << 15 |\n'
         '// shade << 20, for signs %d to %d; WIDE is each picture\'s width, 0 where there is none. Do not change it by hand.\n'
         'class RSQAS_SignFont\n{\n'
         '\tstatic const int WIDE[] = { %s };\n\tstatic const int FROM[] = { %s };\n\tstatic const int MANY[] = { %s };\n\tstatic const int CUTS[] = { %s };\n'
         '\tstatic clearscope bool Has(int ch) { return ch >= %d && ch <= %d && RSQAS_SignFont.WIDE[ch - %d] > 0; }\n}\n') % (FIRST, LAST, row(wide), row(frm), row(many), row(all_), FIRST, LAST, FIRST)
    open(os.path.join(MOD, 'zscript', 'rsqas', 'signfont.zs'), 'w', newline='\n').write(s)
    return len(all_), sum(1 for v in wide if v)


if __name__ == '__main__':
    print('wrote signfont.zs: %d rectangles for %d letters' % build())
