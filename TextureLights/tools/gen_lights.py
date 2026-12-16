#!/usr/bin/env python3
"""gen_lights.py -- finds the lamps in an IWAD's own textures and writes RSTLDEFS, the table RSQ Texture Lights reads.

Marisa's Texture Lights shipped a table for E1M1 only (and the "Extreme" copy gives 241 textures the same made-up
lamp at pixel 1,16). This reads the pictures instead: for every wall texture and flat whose name is on the list below,
the bright pixels that stand out from the rest of the picture are grouped into lamps, and each lamp gets the middle
of its group, the group's own colour and a reach that grows with its size.

It also writes each lamp texture's BRIGHTMAP (brightmaps/rstl/<NAME>.png and GLDEFS.rstl): the lamp's own pixels in
white, so the engine draws them at full brightness whatever the room's light is. That is the lamp glowing in the dark,
and it costs nothing: one more texture read in a shader the wall already runs.

  usage: python3 tools/gen_lights.py <doom2.wad> [more.wad ...]
         -> RSTLDEFS.txt, GLDEFS.rstl, brightmaps/rstl/*.png, tools/lights_preview.png
"""
import sys, os, re, math
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import wadtex

# name pattern, kind: 'lamp' = find the bright groups; 'glow' = the whole picture is the light (fire, lava, a ceiling panel)
WALLS = [
    (r'^LITE', 'lamp'), (r'^BRICKLIT', 'lamp'), (r'^BSTONE3', 'lamp'), (r'^TEKLITE', 'lamp'), (r'^SILVER[23]', 'lamp'),
    (r'^EXITSIGN', 'lamp'), (r'^COMP(STA|UTE|TALL|WERD|BLUE|SPAN)', 'lamp'), (r'^SW[12]', 'lamp'), (r'^SW[34]S', 'lamp'),
    (r'^DOOR(RED|BLU|YEL)', 'lamp'), (r'^FIRE(WAL|BLU|LAV|MAG)', 'glow'), (r'^ROCKRED', 'glow'), (r'^SPACEW3', 'lamp'),
    (r'^PLANET1', 'lamp'), (r'^SP_HOT1', 'glow'), (r'^WOODMET[34]', 'lamp'), (r'^TEKGREN[35]', 'lamp'), (r'^EXITDOOR', 'lamp'),
    (r'^SHAWN2', 'lamp'), (r'^DOORSTOP', 'lamp'), (r'^SLADSKUL', 'lamp'), (r'^METAL3', 'lamp'),
]
FLATS = [
    (r'^TLITE', 'glow'), (r'^CEIL1_[23]', 'lamp'), (r'^CEIL3_[46]', 'lamp'), (r'^CEIL4_3', 'lamp'), (r'^FLAT2$', 'lamp'),
    (r'^FLAT17', 'lamp'), (r'^FLAT22', 'lamp'), (r'^GRNLITE1', 'lamp'), (r'^FLOOR1_7', 'lamp'), (r'^GATE[1-4]', 'lamp'),
    (r'^CONS1_[157]', 'lamp'), (r'^LAVA', 'glow'), (r'^NUKAGE', 'glow'), (r'^RROCK0[12]', 'glow'), (r'^STEP[12]', 'lamp'),
]

def groups(m):
    """connected groups of true pixels (8 neighbours) -> list of (ys, xs)"""
    h, w = m.shape; seen = np.zeros_like(m); out = []
    for y0 in range(h):
        for x0 in range(w):
            if not m[y0, x0] or seen[y0, x0]: continue
            st = [(y0, x0)]; seen[y0, x0] = True; ys = []; xs = []
            while st:
                y, x = st.pop(); ys.append(y); xs.append(x)
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        yy, xx = y + dy, x + dx
                        if 0 <= yy < h and 0 <= xx < w and m[yy, xx] and not seen[yy, xx]:
                            seen[yy, xx] = True; st.append((yy, xx))
            out.append((np.array(ys), np.array(xs)))
    return out

def lamp_colour(px):
    """the colour a group of pixels would throw: their mean, pushed to full strength, kept a little off white"""
    c = px.astype(float).mean(0)
    c = c * (255.0 / max(1.0, c.max()))
    return [int(round(v)) for v in c]

def analyse(rgb, kind):
    """-> ([(x, y, r, g, b, reach, strength 0..1)], brightmap: uint8 h x w, 255 = always fully bright)"""
    h, w, _ = rgb.shape
    f = rgb.astype(float)
    v = f.max(2); lum = f @ np.array([0.30, 0.59, 0.11])
    sat = (v - f.min(2)) / np.maximum(v, 1)
    if kind == 'glow':
        top = lum >= np.percentile(lum, 50)
        c = lamp_colour(rgb[top])
        strength = min(1.0, lum[top].mean() / 170.0)
        # the whole picture glows, its bright half fully and the rest less (fire keeps its dark gaps, lava its crust)
        lo, hi = np.percentile(lum, 20), np.percentile(lum, 70)
        bm = np.clip((lum - lo) / max(1.0, hi - lo), 0, 1) * 255
        return [(w // 2, h // 2, c[0], c[1], c[2], int(min(160, 48 + 0.75 * max(w, h))), round(strength, 2))], bm.astype(np.uint8)
    medv = np.median(v)
    # a lamp pixel is bright, and brighter than the picture it sits in; a strongly coloured one may be a little dimmer
    lit = ((v >= 208) | ((v >= 150) & (sat >= 0.6))) & (v >= medv + 45)
    if lit.sum() < 5: return [], None
    # pixels within 6 of each other are one lamp (a row of tubes, a ring of bulbs)
    R = 6
    p = np.pad(lit, R); grown = np.zeros_like(lit)
    for dy in range(2 * R + 1):
        for dx in range(2 * R + 1): grown |= p[dy:dy + h, dx:dx + w]
    out = []; bm = np.zeros((h, w), np.uint8)
    for gy, gx in groups(grown):
        sel = lit[gy, gx]
        if sel.sum() < 5: continue
        bm[gy[sel], gx[sel]] = 255
        ys, xs = gy[sel], gx[sel]
        # a long lamp (a strip down a wall) is cut into pieces of 48 pixels at most, each a lamp
        tall = (ys.max() - ys.min()) >= (xs.max() - xs.min())
        along = ys if tall else xs
        lo, hi = along.min(), along.max() + 1
        parts = max(1, int(math.ceil((hi - lo) / 48.0)))
        for k in range(parts):
            a0 = lo + (hi - lo) * k / parts; a1 = lo + (hi - lo) * (k + 1) / parts
            part = (along >= a0) & (along < a1)
            if part.sum() < 5: continue
            py, px = ys[part], xs[part]
            area = len(py)
            c = lamp_colour(rgb[py, px])
            reach = int(max(40, min(144, 28 + 6.5 * math.sqrt(area))))
            strength = round(min(1.0, 0.45 + area / 260.0), 2)
            out.append((int(round(px.mean())), int(round(py.mean())), c[0], c[1], c[2], reach, strength, area))
    out.sort(key=lambda o: -o[7])
    return [o[:7] for o in out[:4]], bm

def main():
    wads = sys.argv[1:]
    if not wads: raise SystemExit(__doc__)
    T, F = {}, {}
    for p in wads:
        w = wadtex.Wad(p); T.update(w.textures()); F.update(w.flats())
    rows = []; shown = []; missed = []; gl = []
    BM = os.path.join(HERE, '..', 'brightmaps', 'rstl'); os.makedirs(BM, exist_ok=True)
    for f in os.listdir(BM): os.remove(os.path.join(BM, f))
    for table, pats, tag in ((T, WALLS, 'W'), (F, FLATS, 'F')):
        for name in sorted(table):
            kind = next((k for p, k in pats if re.match(p, name)), None)
            if not kind: continue
            rgb, mask = table[name]
            spots, bm = analyse(rgb, kind)
            if not spots: missed.append(name); continue
            Image.fromarray(bm, 'L').save(os.path.join(BM, name + '.png'))
            gl.append('brightmap %s %s { map "brightmaps/rstl/%s.png" iwad }' % ('texture' if tag == 'W' else 'flat', name, name))
            rows.append((name, tag, rgb.shape[1], rgb.shape[0], spots)); shown.append((name, rgb, spots))
    out = ['# RSTLDEFS -- RSQ Texture Lights\' lamp table. GENERATED by tools/gen_lights.py from: ' + ', '.join(os.path.basename(p) for p in wads),
           '# One line a lamp:  texture  W|F  x y  r g b  reach  strength',
           '#   W a wall texture, F a flat; x y the lamp\'s pixel in the picture; r g b its colour; reach how far its light',
           '#   goes, in map units; strength 0..1 how bright. Any pk3 may add an RSTLDEFS of its own: all of them are read,',
           '#   and a later line for the same texture and pixel replaces an earlier one. "texture W|F none" removes a texture.']
    for name, tag, w, h, spots in rows:
        for s in spots: out.append('%-8s %s %3d %3d  %3d %3d %3d  %3d %.2f' % ((name, tag) + s))
    open(os.path.join(HERE, '..', 'RSTLDEFS.txt'), 'w', newline='\n').write('\n'.join(out) + '\n')
    open(os.path.join(HERE, '..', 'GLDEFS.rstl'), 'w', newline='\n').write('\n'.join(
        ['// GENERATED by tools/gen_lights.py. A lamp glows in the dark: its own pixels are drawn at full brightness whatever',
         '// the room\'s light is (white in the brightmap). "iwad": only while the texture is the IWAD\'s own picture.'] + gl) + '\n')
    # preview
    cell = 140; cols = 12
    sh = Image.new('RGB', (cols * cell, ((len(shown) + cols - 1) // cols) * cell), (30, 30, 46))
    for i, (name, rgb, spots) in enumerate(shown):
        im = Image.fromarray(rgb); s = min(128 / im.width, 116 / im.height, 2.0)
        im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.NEAREST)
        ox, oy = (i % cols) * cell + 4, (i // cols) * cell + 4
        sh.paste(im, (ox, oy)); d = ImageDraw.Draw(sh)
        for x, y, r, g, b, reach, st in spots:
            cx, cy = ox + x * s, oy + y * s; rr = 3 + reach / 24.0
            d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), outline=(r, g, b), width=2)
            d.line((cx - 3, cy, cx + 3, cy), fill=(255, 0, 255)); d.line((cx, cy - 3, cx, cy + 3), fill=(255, 0, 255))
        d.text((ox, oy + 120), name, fill=(220, 220, 220))
    sh.save(os.path.join(HERE, 'lights_preview.png'))
    print('no lamp found in: ' + ' '.join(missed))
    print('%d textures, %d lamps -> RSTLDEFS.txt' % (len(rows), sum(len(r[4]) for r in rows)))

if __name__ == '__main__':
    main()
