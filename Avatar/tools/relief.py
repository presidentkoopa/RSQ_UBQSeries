#!/usr/bin/env python3
"""THE SKINS WITH THEIR RELIEF WORKED IN.      python3 Avatar/tools/relief.py <body> <npz> [--repo <folder>] [--show out.png]

Doom lights a body with one flat brightness, so a skin made for a lit game looks like cardboard: its creases, folds and contact
shadows were in pictures of their own (relief, cavity, occlusion, roughness) that nothing here reads. A shader could read them, at
a price on every pixel. This puts them into the skin instead, once: dark in the creases and under the straps, a light edge where
the relief turns, a little more contrast on leather and metal than on skin. It costs nothing in the game.

The tiles are the baker's: the npz names the pictures ("pics"), the config says how they are laid out ("tiles": [columns, order or
null]). The held hand's picture is a cut of the same skin; it is found there and done the same way. A finished picture carries a
note, so running this twice changes nothing; a baker writes a plain one again.
"""
import argparse, os, sys
import cv2, numpy as np
from PIL import Image, PngImagePlugin
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import port

L = lambda p, s: np.asarray(Image.open(p).convert('L').resize(s, Image.LANCZOS), np.float32) / 255
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)


def gain(col, size):
    """what to multiply a tile by, and what to add, from the pictures beside it"""
    b = col[:-8] if col.endswith('_col.png') else os.path.splitext(col)[0]; f = lambda s: b + s + '.png' if os.path.exists(b + s + '.png') else None
    m = np.ones((size, size), np.float32); add = np.zeros_like(m); k = size / 1024.0
    if os.path.basename(col).startswith('eye'): return m, add
    if f('_ao'): a = L(f('_ao'), (size, size)); m *= np.clip(a, .3, 1) ** (.45 if os.path.basename(col).startswith('skin') else .65)
    if f('_nor_a'): c = L(f('_nor_a'), (size, size)); m *= np.clip(c / max(float(np.percentile(c, 90)), .05), .4, 1.05) ** (.30 if os.path.basename(col).startswith('skin') else .55)
    if f('_nor'):
        n = np.asarray(Image.open(f('_nor')).convert('RGB').resize((size, size), Image.LANCZOS), np.float32) / 127.5 - 1; x, y = n[..., 0], n[..., 1]
        x, y = x - blur(x, 40 * k), y - blur(y, 40 * k); du = lambda q: cv2.Sobel(q, cv2.CV_32F, 1, 0); dv = lambda q: cv2.Sobel(q, cv2.CV_32F, 0, 1)
        # which way the map's green runs is read off the map: a real surface has no curl
        gx, gy = blur(x, 1.5), blur(y, 1.5); up = -1 if np.abs(dv(gx) + du(gy)).mean() < np.abs(dv(gx) - du(gy)).mean() else 1; y = y * up; cv = 0
        for s, w in ((1.0, .35), (2.5, .35), (6.0, .30)): cv = cv + w * s * (du(blur(x, s * k)) + dv(blur(y, s * k)))          # positive on a ridge, negative in a crease
        skin = os.path.basename(col).startswith(('skin', 'bj_head')); cv = cv / max(float(np.percentile(np.abs(cv), 95)), .02); cv = np.clip(cv, -1.6, 1.3); m *= 1 + np.where(cv > 0, .05 if skin else .11, .09 if skin else .20) * cv
    if f('_rgh') and f('_mtl'):
        g = 1 - L(f('_rgh'), (size, size)); t = L(f('_mtl'), (size, size)); m = m ** (1 + .35 * t); add += .06 * t * g
    return m, add


def work(im, m, add, keep=.96):
    """the skin's own brightness is kept: the shading moves detail, it does not make him darker"""
    a = im.astype(np.float32) / 255; w = m[..., None]; o = a * w + add[..., None] * a.max(-1, keepdims=True); lum = lambda q: q.max(-1)
    k = keep * lum(a)[lum(a) > .04].mean() / max(lum(o)[lum(a) > .04].mean(), 1e-3); return np.clip(o * k * 255 + .5, 0, 255).astype(np.uint8)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); ap.add_argument('body'); ap.add_argument('npz'); ap.add_argument('--repo'); ap.add_argument('--show'); a = ap.parse_args()
    c = port.load(a.body); top = port.root(c, a.repo); sk = os.path.join(top, c['skin']); im = Image.open(sk)
    if im.info.get('relief'): print(a.body, 'already has its relief'); return
    im = np.asarray(im.convert('RGB')); cols, order = c['tiles']; pics = [str(p) for p in np.load(a.npz, allow_pickle=True)['pics']]
    if order: pics = [next(p for p in pics if os.path.basename(p) == o) for o in order]
    T = im.shape[1] // cols; M = np.ones(im.shape[:2], np.float32); A = np.zeros_like(M)
    for i, p in enumerate(pics):
        y, x = (i // cols) * T, (i % cols) * T; m, ad = gain(p, T); M[y:y + T, x:x + T] = m[:im.shape[0] - y]; A[y:y + T, x:x + T] = ad[:im.shape[0] - y]
        print('  %-28s %.2f to %.2f' % (os.path.basename(p), np.percentile(m, 2), np.percentile(m, 98)))
    out = work(im, M, A); note = PngImagePlugin.PngInfo(); note.add_text('relief', 'worked in by Avatar/tools/relief.py')
    if a.show: Image.fromarray(np.hstack([im, out])).save(a.show); return
    Image.fromarray(out).save(sk, pnginfo=note)
    for q in c.get('reliefalso', []):                       # the same skin in other colours
        p = os.path.join(top, q); Image.fromarray(work(np.asarray(Image.open(p).convert('RGB')), M, A)).save(p, pnginfo=note); print('  %s: the same' % os.path.basename(p))
    for q in c.get('reliefhands', []):                      # cuts of the same skin
        p = os.path.join(top, q); h = np.asarray(Image.open(p).convert('RGB')); r = cv2.matchTemplate(im, h, cv2.TM_SQDIFF); _, _, (x, y), _ = cv2.minMaxLoc(r); e = float(np.abs(im[y:y + h.shape[0], x:x + h.shape[1]].astype(int) - h).mean())
        if e > 1.5: sys.exit('relief: %s is not a cut of the skin (off by %.1f)' % (q, e))
        Image.fromarray(out[y:y + h.shape[0], x:x + h.shape[1]]).save(p, pnginfo=note); print('  %s: the same spot of the skin' % os.path.basename(p))
    print(a.body, 'done')

if __name__ == '__main__': main()
