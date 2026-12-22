#!/usr/bin/env python3
"""SKIN THAT CATCHES LIGHT: what each spot of a body's skin does with it, in one small picture beside the skin.

    python3 Avatar/tools/shine.py <body> [<npz>] [--repo <folder>] [--show out.png]        after wounds.py

Doom lights a body with one flat brightness: sweat, leather and plate look the same as cloth. The shader skin.fp beside the body's models (written from
Avatar/tools/skin.fp) adds the light that moves as you turn a thing, from this picture:

    red, green   which way the surface leans there (right and down the picture; 128 is flat)
    blue         how much it gives back
    alpha        how polished it is (never 0: the engine paints over clear texels)

A shader belongs to a picture's NAME, so every skin gets a second name for the same file, <skin>_l (TEXTURES.<ext>shine: no second copy in the
pack; no folder in it, because that is how the engine asks for a skin that is not a file), and GLDEFS.<ext>shine ties the shader to those. Which name a body wears is Your Body, Shine (skins.zs): off, the shader never runs.

"shine" in tools/bodies/<body>.json: "kinds": what each tile is made of, in the order of its pictures (skin, cloth, leather, glove, hair, eye, metal,
armor, gear), "spots": [[tile, x0, y0, x1, y1, kind], ...] for parts of one (0 to 1), "also": {picture: kind} for hands with a picture of their own ("cut": a cut of the skin; a ! after
the kind: it always shines, for a hand whose weapon cannot change it), "at": {picture: another place the built pack keeps a copy of it}.
A model that came with roughness and metal pictures (Smash's) uses them.
"""
import argparse, os, sys
import cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import port

KIND = dict(skin=(.20, .40), cloth=(.015, .10), leather=(.13, .42), glove=(.24, .66), hair=(.09, .42), eye=(.50, .92), metal=(.62, .62), armor=(.40, .60), gear=(.12, .40), wool=(.0, .10))      # gives back, polish
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
du = lambda q: cv2.Sobel(q, cv2.CV_32F, 1, 0, scale=.125); dv = lambda q: cv2.Sobel(q, cv2.CV_32F, 0, 1, scale=.125)


def tile(col, rgb, kind, extra, seed):
    """(lean x, lean y, gives back, polish) of one tile"""
    h, w = rgb.shape[:2]; lum = rgb.max(-1); k = w / 1024.0; f = lambda s: extra and extra + s + '.png' if extra and os.path.exists(extra + s + '.png') else None
    load = lambda p, m: np.asarray(Image.open(p).convert(m).resize((w, h), Image.LANCZOS), np.float32) / 255
    rgh = f('_rgh') or f('_prm_g')
    if f('_nor'):
        n = load(f('_nor'), 'RGB') * 2 - 1; x, y = n[..., 0], n[..., 1]; gx, gy = blur(x, 1.5), blur(y, 1.5)
        y = y * (-1 if np.abs(dv(gx) + du(gy)).mean() < np.abs(dv(gx) - du(gy)).mean() else 1)              # which way its green runs (relief.py)
        x, y = x - .7 * blur(x, 30 * k), y - .7 * blur(y, 30 * k)          # the broad shape is mostly in the mesh already
    else: g = blur(lum, max(.6, .9 * k)); a = 2.6 * max(k, .35) * 8; x, y = -du(g) * a, -dv(g) * a                                           # no relief of its own: its painted creases
    R, P = (np.full((h, w), v, np.float32) for v in KIND[kind])
    if rgh:
        g = 1 - load(rgh, 'L'); t = load(f('_mtl'), 'L') if f('_mtl') else 0 * g
        if kind in ('gear', 'leather', 'glove'): P = np.clip(.12 + .95 * g, .1, .9); R = np.clip(.02 + .62 * g ** 1.5, 0, .34) * (1 - t) + .66 * t; P = np.maximum(P, .55 * t)
        elif kind == 'skin': P = np.clip(P + .5 * (g - np.median(g)), .2, .75)
        elif kind == 'hair': P = np.clip(P + .4 * (g - np.median(g)), .2, .7)
    if kind == 'armor':                                                         # painted plate, bare metal, rubber: told apart by colour
        mx, mn = rgb.max(-1), rgb.min(-1); sat = (mx - mn) / np.maximum(mx, .02); warm = np.clip((rgb[..., 0] - rgb[..., 1] * 1.25) / np.maximum(mx, .05) * 3, 0, 1)
        plate = np.clip((blur(rgb[..., 1], 2 * k) - .16) / .2, 0, 1) * (1 - blur(warm, 2 * k)); R = .08 + .36 * plate; P = .34 + .30 * plate; edge = np.clip((lum - blur(lum, 6 * k)) * 6, 0, 1) * plate; R = np.clip(R + .25 * edge, 0, .8); P = np.clip(P + .12 * edge, 0, .8)
    if kind == 'leather' and not rgh: R = R * (.6 + .8 * np.clip(lum / max(np.percentile(lum, 90), .05), 0, 1))
    if kind == 'skin':
        q = blur(np.random.default_rng(seed).random((h, w)).astype(np.float32), 14 * k + 1); q = np.clip((q - q.mean()) / max(q.std(), 1e-6) * .28 + .5, 0, 1)      # damp in some places more than in others
        R = R * (.7 + .6 * q); P = P * (.8 + .4 * q)
    m = np.hypot(x, y); s = np.minimum(1, .85 / np.maximum(m, 1e-6)); return x * s, y * s, R, P


def picture(rgb, kinds, cols, spots, extras, seed):
    H, W = rgb.shape[:2]; T = W // cols; out = np.zeros((H, W, 4), np.float32); out[..., 3] = .1
    def put(y0, y1, x0, x1, kind, ex, s, ref=None):
        a = rgb[y0:y1, x0:x1]
        if not a.size: return
        for c, q in enumerate(tile(None, a, kind, ex, s)): out[y0:y1, x0:x1, c] = q[:a.shape[0], :a.shape[1]]
    for i, k in enumerate(kinds):
        y, x = (i // cols) * T, (i % cols) * T
        if y < H: put(y, min(y + T, H), x, x + T, k, extras[i] if extras else None, seed + i)
    for i, x0, y0, x1, y1, k in spots: y, x = (i // cols) * T, (i % cols) * T; put(y + int(y0 * T), min(y + int(y1 * T), H), x + int(x0 * T), x + int(x1 * T), k, None, seed + 50)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); ap.add_argument('body'); ap.add_argument('npz', nargs='?'); ap.add_argument('--repo'); ap.add_argument('--show'); a = ap.parse_args()
    c = port.load(a.body); c.setdefault('ext', 'rsqav'); top = port.root(c, a.repo) if c.get('repo') else port.AV; j = lambda *p: os.path.join(top, *p); s = c['shine']; cols, order = c.get('tiles') or [s.get('cols', 1), None]; seed = c.get('wounds', {}).get('seed', 1) * 31
    ex = None
    if a.npz:
        pics = [str(p) for p in np.load(a.npz, allow_pickle=True)['pics']]
        if order: pics = [next(p for p in pics if os.path.basename(p) == o) for o in order]
        ex = [p[:-8] if p.endswith('_col.png') else os.path.splitext(p)[0] for p in pics]
    load = lambda p: np.asarray(Image.open(p).convert('RGB'), np.float32) / 255; enc = lambda o: np.clip(np.dstack([o[..., :2] * 127 + 128, o[..., 2:] * 255]) + .5, 0, 255).astype(np.uint8)
    def save(path, o, small):
        o = enc(o); h, w = o.shape[:2]; o[..., 3] = np.maximum(o[..., 3], 12)
        if small and w > 512: o = cv2.resize(o, (w // 2, h // 2), interpolation=cv2.INTER_AREA)
        Image.fromarray(o, 'RGBA').save(path); return o
    skin = c['skin']; rgb = load(j(skin)); m = os.path.splitext(skin)[0] + '_m.png'; o = save(j(m), picture(rgb, s['kinds'], cols, s.get('spots', []), ex, seed), True); say = [os.path.basename(m) + ' %dx%d' % o.shape[1::-1]]
    if a.show: Image.fromarray(np.hstack([o[..., :3], np.repeat(o[..., 3:], 3, 2)])).save(a.show)
    # every picture this body wears in this place: clean, hurt, and its other colours
    base = [skin] + c.get('reliefalso', []) + [p for p in c.get('wounds', {}).get('skins', []) if p != skin]; wear = []
    for p in base:
        for d in ('', '_d1', '_d2'):
            q = os.path.splitext(p)[0] + d + '.png'
            if os.path.exists(j(q)): wear.append((q, m, False))
    for q, kind in s.get('also', {}).items():
        z = os.path.splitext(q)[0] + '_m.png'; wear.append((q, z, kind[-1] == '!')); kind = kind.rstrip('!'); r = load(j(q)); cut = None
        if kind == 'cut':                                                       # a cut of the skin: the same spot of its picture
            f = cv2.matchTemplate((rgb * 255).astype(np.uint8), (r * 255).astype(np.uint8), cv2.TM_SQDIFF); _, _, (x, y), _ = cv2.minMaxLoc(f); full = picture(rgb, s['kinds'], cols, s.get('spots', []), ex, seed); o = full[y:y + r.shape[0], x:x + r.shape[1]]
        else: o = picture(r, [kind], 1, [], None, seed + 7)
        o = save(j(z), o, True); say.append(os.path.basename(z) + ' %dx%d' % o.shape[1::-1])
    fp = c['parts'] + '/skin.fp'; open(j(fp), 'w', newline='\n').write(open(os.path.join(port.AV, 'tools', 'skin.fp')).read())
    head = '// GENERATED by RSQ_UBQSeries/Avatar/tools/shine.py -- DO NOT EDIT BY HAND. Skin that catches light (Your Body, Shine): %s.\n'
    T = head % 'a second name for each skin, the same file'; G = head % 'the shader those second names run'
    for q, z, always in wear:
        w, h = Image.open(j(q)).size; l = q if always else os.path.basename(os.path.splitext(q)[0]) + '_l.png'; T += '' if always else 'Texture "%s", %d, %d { Patch "%s", 0, 0 }\n' % (l, w, h, q); G += ''.join('material texture "%s"\n{\n\tshader "%s"\n\ttexture BODYMAP "%s"\n}\n' % (x, fp, z) for x in [l] + ([s['at'][q]] if q in s.get('at', {}) else []))
    open(j('TEXTURES.%sshine' % c['ext']), 'w', newline='\n').write(T); open(j('GLDEFS.%sshine' % c['ext']), 'w', newline='\n').write(G); print('%-6s %d skins shine; %s' % (a.body, len(wear), ', '.join(say)))

if __name__ == '__main__': main()
