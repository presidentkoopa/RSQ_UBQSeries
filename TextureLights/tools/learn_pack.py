#!/usr/bin/env python3
"""learn_pack.py -- TEACH THE LIGHTING A TEXTURE PACK (owner 2026-12-18 17:40: "your shader will need to learn some
texture packs from me"; 2026-12-19 07:33, on the worklist).

A texture pack brings pictures the lighting has never seen. Three things are missing for them:
  1. THE SHADER. The field is a material on each texture BY NAME. A texture with a new name (OTEX's 3,900) has none:
     its walls take no lamp light, no neon, no darkness. -> a material line for every wall texture and flat.
  2. THE LAMPS. Which pixels of which pictures are lights, where, what color. -> an RSTLDEFS table, measured from the
     pack's own pictures (tools/gen_lights.py's own measure).
  3. THE GLOW. A lamp's own pixels drawn at full brightness. -> a brightmap for every lamp texture.
It writes those as a small ADD-ON pack to load together with the texture pack, AFTER the lighting and AFTER the
texture pack. Nothing in the lighting's own packs changes, and nobody who does not use the texture pack pays for it.

    python3 tools/learn_pack.py <texture pack .pk3> <out.pk3> <tag> [--iwad doom2.wad] [--sheet preview.png]
                                [--have <the lighting's pk3>]   (skip the names it already has a material for)

Two kinds of pack are told apart by their folders:
  NEW NAMES (Textures/ and Flats/: OTEX): all three things are written. Which families hold lamps is in FAMILIES
     below (by the pack's own naming); a picture in one is measured, and one with no bright group gets nothing.
  NEW PICTURES FOR THE IWAD'S OWN NAMES (hires/: HAMTEX): the names have their materials already. The lamps are
     measured again on the new pictures (they may sit elsewhere), written in the IWAD picture's own pixels (the new
     picture's size over the old one's, so --iwad is needed), and the brightmaps are made at the new pictures' size.
"""
import sys, os, re, io, zipfile, math
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import gen_lights, wadtex

# a pack's lamp families by name: (pattern, kind). 'lamp': find the bright groups; 'glow': the whole picture is light;
# 'panel': try lamp, and if nothing stands out but the picture is bright all over, it is a glow (a light panel).
FAMILIES = {
    'otex': {
        'W': [(r'^OLGHT', 'panel'), (r'^OCOMP', 'lamp'), (r'^OSWTC', 'lamp'), (r'^OLASR', 'lamp'), (r'^OEXIT', 'lamp'), (r'^OKEYS', 'lamp'),
              (r'^OTECH', 'lamp'), (r'^OWARP', 'panel'), (r'^OFIRE', 'glow'), (r'^OEFCT', 'lamp')],
        'F': [(r'^0LGHT', 'panel'), (r'^0FLUO', 'panel'), (r'^0TLPT', 'lamp'), (r'^0TECH', 'lamp'), (r'^0LAVA', 'glow'), (r'^0NUKE', 'glow')],
    },
}

def measure(rgb, kind):
    if kind != 'panel': return gen_lights.analyse(rgb, kind)
    spots, bm = gen_lights.analyse(rgb, 'lamp')
    if spots: return spots, bm
    lum = rgb.astype(float) @ np.array([0.30, 0.59, 0.11])
    if lum.mean() >= 120 or np.percentile(lum, 75) >= 170: return gen_lights.analyse(rgb, 'glow')
    return [], None

def main():
    a = [x for x in sys.argv[1:] if not x.startswith('--')]
    if len(a) < 3: raise SystemExit(__doc__)
    pack, outp, tag = a[0], a[1], re.sub(r'[^a-z0-9]', '', a[2].lower())
    iwad = sys.argv[sys.argv.index('--iwad') + 1] if '--iwad' in sys.argv else None
    sheet = sys.argv[sys.argv.index('--sheet') + 1] if '--sheet' in sys.argv else None
    z = zipfile.ZipFile(pack)
    walls, flats, hires = {}, {}, False
    for n in z.namelist():
        low = n.lower()
        if n.endswith('/') or not low.endswith(('.png', '.jpg', '.jpeg')): continue
        base = os.path.splitext(os.path.basename(n))[0].upper()
        if not (0 < len(base) <= 8) or base.startswith('SKY'): continue
        m = re.search(r'(^|/)hires/(walltextures|flats)/', low)
        if m: hires = True; (walls if m.group(2) == 'walltextures' else flats)[base] = n
        elif m is None and re.search(r'(^|/)hires/[^/]+$', low): hires = True; walls.setdefault(base, n)
        elif low.startswith('textures/'): walls[base] = n
        elif low.startswith('flats/'): flats[base] = n
    def pic(n): return np.array(Image.open(io.BytesIO(z.read(n))).convert('RGB'))
    if hires:
        if not iwad: raise SystemExit('this pack redraws the IWAD\'s own textures: give --iwad <the IWAD> for their sizes')
        wd = wadtex.Wad(iwad); T, F = wd.textures(), wd.flats()
        fam = {'W': gen_lights.WALLS, 'F': gen_lights.FLATS}
    else:
        key = next((k for k in FAMILIES if k in tag), None)
        if not key: raise SystemExit('no lamp families known for "%s": add them to FAMILIES' % tag)
        fam = FAMILIES[key]
    rows, gl, shown, bms = [], [], [], {}
    for table, t, pats in ((walls, 'W', fam['W']), (flats, 'F', fam['F'])):
        for name in sorted(table):
            kind = next((k for p, k in pats if re.match(p, name)), None)
            if not kind: continue
            rgb = pic(table[name])
            sx = sy = 1.0
            if hires:
                orig = (T if t == 'W' else F).get(name)
                if orig is None: continue                     # (a picture for a name this IWAD does not have)
                oh, ow = orig[0].shape[0], orig[0].shape[1]
                sx, sy = rgb.shape[1] / float(ow), rgb.shape[0] / float(oh)
            # measured at the IWAD's own scale (a lamp's size in pixels decides its reach), marked at the picture's own
            small = rgb if (sx == 1.0 and sy == 1.0) else np.array(Image.fromarray(rgb).resize((max(1, int(round(rgb.shape[1] / sx))), max(1, int(round(rgb.shape[0] / sy)))), Image.BOX))
            spots, bm = measure(small, 'lamp' if kind == 'lamp' else kind)
            if not spots: continue
            if bm.shape != rgb.shape[:2]: bm = np.array(Image.fromarray(bm, 'L').resize((rgb.shape[1], rgb.shape[0]), Image.NEAREST))
            bms['brightmaps/rstlpk/%s/%s.png' % (tag, name)] = bm
            gl.append('brightmap %s %s { map "brightmaps/rstlpk/%s/%s.png" }' % ('texture' if t == 'W' else 'flat', name, tag, name))
            rows.append((name, t, spots)); shown.append((name, small, spots))
    out = ['# RSTLDEFS for %s. GENERATED by tools/learn_pack.py from the pack\'s own pictures. One line a lamp:' % os.path.basename(pack),
           '#   texture  W|F  x y  r g b  reach  strength   (see RSQ Texture Lights\' own RSTLDEFS)']
    if hires: out.append('# (these names are the IWAD\'s: each texture\'s IWAD lamps are taken out first, then the new picture\'s put in)')
    for name, t, spots in rows:
        if hires: out.append('%-8s %s none' % (name, t))
        for s in spots: out.append('%-8s %s %3d %3d  %3d %3d %3d  %3d %.2f' % ((name, t) + tuple(s)))
    g = ['// GENERATED by tools/learn_pack.py for %s. Load this add-on AFTER the lighting and AFTER the texture pack.' % os.path.basename(pack),
         '// A lamp\'s own pixels are drawn at full brightness:'] + gl
    nmat = 0; have = set()
    if '--have' in sys.argv:
        hz = zipfile.ZipFile(sys.argv[sys.argv.index('--have') + 1])
        for n in hz.namelist():
            if 'gldefs' in n.lower():
                have.update(m.upper() for m in re.findall(r'^\s*material\s+\w+\s+"?([^"\s]+)"?', hz.read(n).decode('latin1'), re.M | re.I))
    if not hires:
        src = open(os.path.join(HERE, 'field', 'build_world.py')).read()
        tx = re.search(r"^tx = '(.*)'$", src, re.M).group(1)
        ok = re.compile(r'^[A-Z0-9_\-\[\]\\^`+]{1,8}$')
        g.append('// Every wall texture and flat of the pack takes the field (the same line the IWADs\' own textures have):')
        for n in sorted(walls):
            if ok.match(n) and n not in have: g.append('material texture "%s" { shader "shaders/rsqne/wall.fp"%s' % (n, tx)); nmat += 1
        for n in sorted(flats):
            if ok.match(n) and n not in walls and n not in have: g.append('material flat "%s" { shader "shaders/rsqne/floor.fp"%s' % (n, tx)); nmat += 1
    if os.path.exists(outp): os.remove(outp)
    with zipfile.ZipFile(outp, 'w', zipfile.ZIP_DEFLATED) as o:
        o.writestr('RSTLDEFS.txt', '\n'.join(out) + '\n')
        o.writestr('GLDEFS.rstlpk_%s' % tag, '\n'.join(g) + '\n')
        for p, bm in bms.items():
            b = io.BytesIO(); Image.fromarray(bm, 'L').save(b, 'PNG'); o.writestr(p, b.getvalue())
        o.writestr('README.txt', 'RSQ Texture Lights add-on for %s.\nLoad it AFTER the lighting (RSQ_GlowInTheDark_FIELD...) and AFTER the texture pack.\nMade by TextureLights/tools/learn_pack.py: %d lamp textures, %d lamps, %d materials.\n' % (os.path.basename(pack), len(rows), sum(len(r[2]) for r in rows), nmat))
    if sheet and shown:
        cell, cols = 140, 12
        sh = Image.new('RGB', (cols * cell, ((len(shown) + cols - 1) // cols) * cell), (30, 30, 46))
        for i, (name, rgb, spots) in enumerate(shown):
            im = Image.fromarray(rgb); s = min(128 / im.width, 116 / im.height, 2.0)
            im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.NEAREST)
            ox, oy = (i % cols) * cell + 4, (i // cols) * cell + 4
            sh.paste(im, (ox, oy)); d = ImageDraw.Draw(sh)
            for x, y, r, gg, b, reach, st in spots:
                cx, cy = ox + x * s, oy + y * s; rr = 3 + reach / 24.0
                d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), outline=(r, gg, b), width=2)
            d.text((ox, oy + 120), name, fill=(220, 220, 220))
        sh.save(sheet)
    print('%s: %s; %d wall textures, %d flats; %d lamp textures, %d lamps, %d materials -> %s' % (os.path.basename(pack), 'the IWAD\'s names redrawn' if hires else 'new names', len(walls), len(flats), len(rows), sum(len(r[2]) for r in rows), nmat, outp))

if __name__ == '__main__':
    main()
