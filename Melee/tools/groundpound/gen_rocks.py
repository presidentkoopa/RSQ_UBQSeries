#!/usr/bin/env python3
"""GROUND POUND'S ROCK DEBRIS (owner 2026-12-14: pixel debris, drawn by us). Our own low-poly rocks, rendered by the
tiny software rasterizer below (numpy, no 3D package) as a classic rotation sheet, then pixelated to Doom scale:
  1. a rock: the convex hull of 12-20 random points on a squashed, lumpy ellipsoid (scipy.spatial.ConvexHull)
  2. 16 steps of a tumble round its own random axis, orthographic, z-buffered, flat-shaded: the key light from above,
     a warm lit side and a cool shadow side (5 banded tones, gray-brown concrete)
  3. rendered at 4x the final size, each final pixel the most common tone of its 4x4 block (no blending), then a dark
     1-px outline round the shape
Six rocks, MZR1..MZR6 (finished 9 to 20 px), 16 frames A-P each, centerd offset (a billboard spinning on its middle).
Run: python3 Melee/tools/groundpound/gen_rocks.py"""
import math, os
import numpy as np
from PIL import Image
from scipy.spatial import ConvexHull
import gp_common as G

ROCKS = [(20, 101), (17, 202), (15, 303), (13, 404), (11, 505), (9, 606)]   # (finished size px, seed)
STEPS = 16
SS = 4                     # supersampling before the pixelation
# the tones, shadow to light: cool blue-grey to warm tan (gray-brown concrete)
TONES = [(50, 52, 64), (78, 77, 84), (108, 101, 96), (142, 130, 114), (180, 166, 140)]
OUTLINE = (24, 20, 22)
LIGHT = np.array([0.30, 0.82, 0.48]); LIGHT /= np.linalg.norm(LIGHT)   # x right, y up, z to the viewer


def rock_mesh(seed):
    rng = np.random.default_rng(seed)
    n = rng.integers(12, 21)
    v = rng.normal(size=(n, 3))
    v /= np.linalg.norm(v, axis=1, keepdims=True)
    v *= rng.uniform(0.75, 1.0, size=(n, 1))                 # lumpy
    v *= np.array([1.0, rng.uniform(0.55, 0.8), rng.uniform(0.7, 0.95)])   # squashed: a slab, not a ball
    hull = ConvexHull(v)
    tris = []
    c = v.mean(axis=0)
    for s in hull.simplices:
        a, b, d = v[s]
        nrm = np.cross(b - a, d - a)
        if np.dot(nrm, (a + b + d) / 3 - c) < 0:
            s = s[[0, 2, 1]]
        tris.append(s)
    v -= c
    v /= np.abs(v).max()
    return v, np.array(tris), rng


def rot(axis, ang):
    axis = axis / np.linalg.norm(axis)
    x, y, z = axis
    c, s = math.cos(ang), math.sin(ang)
    C = 1 - c
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s],
                     [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def raster(v, tris, size):
    """tone index per pixel (-1 empty) of the mesh v (already turned), orthographic onto size x size"""
    img = np.full((size, size), -1, int)
    zb = np.full((size, size), -np.inf)
    half = size / 2.0
    k = half * 0.92
    P = np.stack([half + v[:, 0] * k, half - v[:, 1] * k, v[:, 2]], axis=1)
    yy, xx = np.mgrid[0:size, 0:size] + 0.5
    for t in tris:
        a, b, c = v[t]
        nrm = np.cross(b - a, c - a)
        ln = np.linalg.norm(nrm)
        if ln == 0 or nrm[2] <= 0:            # facing away
            continue
        nrm /= ln
        lam = max(0.0, float(np.dot(nrm, LIGHT)))
        s = 0.15 + 0.85 * lam
        tone = min(len(TONES) - 1, int(s * len(TONES)))
        p0, p1, p2 = P[t]
        x0, x1 = int(max(0, min(p0[0], p1[0], p2[0]))), int(min(size - 1, max(p0[0], p1[0], p2[0]) + 1))
        y0, y1 = int(max(0, min(p0[1], p1[1], p2[1]))), int(min(size - 1, max(p0[1], p1[1], p2[1]) + 1))
        if x1 < x0 or y1 < y0:
            continue
        X = xx[y0:y1 + 1, x0:x1 + 1]; Y = yy[y0:y1 + 1, x0:x1 + 1]
        den = (p1[1] - p2[1]) * (p0[0] - p2[0]) + (p2[0] - p1[0]) * (p0[1] - p2[1])
        if abs(den) < 1e-9:
            continue
        w0 = ((p1[1] - p2[1]) * (X - p2[0]) + (p2[0] - p1[0]) * (Y - p2[1])) / den
        w1 = ((p2[1] - p0[1]) * (X - p2[0]) + (p0[0] - p2[0]) * (Y - p2[1])) / den
        w2 = 1 - w0 - w1
        inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        z = w0 * p0[2] + w1 * p1[2] + w2 * p2[2]
        sub_z = zb[y0:y1 + 1, x0:x1 + 1]; sub_i = img[y0:y1 + 1, x0:x1 + 1]
        win = inside & (z > sub_z)
        sub_z[win] = z[win]; sub_i[win] = tone
    return img


def pixelate(hi, size):
    """the most common tone of each SS x SS block; empty when under half covered"""
    out = np.full((size, size), -1, int)
    for y in range(size):
        for x in range(size):
            blk = hi[y * SS:(y + 1) * SS, x * SS:(x + 1) * SS].ravel()
            full = blk[blk >= 0]
            if len(full) * 2 < len(blk):
                continue
            out[y, x] = np.bincount(full).argmax()
    return out


def to_image(ix):
    n = ix.shape[0] + 2
    rgba = np.zeros((n, n, 4), np.uint8)
    body = np.zeros((n, n), bool)
    body[1:-1, 1:-1] = ix >= 0
    for t, col in enumerate(TONES):
        m = np.zeros((n, n), bool); m[1:-1, 1:-1] = ix == t
        rgba[m] = (*col, 255)
    ol = np.zeros_like(body)
    ol[1:, :] |= body[:-1, :]; ol[:-1, :] |= body[1:, :]; ol[:, 1:] |= body[:, :-1]; ol[:, :-1] |= body[:, 1:]
    ol &= ~body
    rgba[ol] = (*OUTLINE, 255)
    return Image.fromarray(rgba, 'RGBA')


def frames(size, seed):
    v, tris, rng = rock_mesh(seed)
    axis = rng.normal(size=3)
    tilt = rot(rng.normal(size=3), rng.uniform(0, math.pi))
    v = v @ tilt.T
    out = []
    for k in range(STEPS):
        R = rot(axis, 2 * math.pi * k / STEPS)
        hi = raster(v @ R.T, tris, size * SS)
        out.append(to_image(pixelate(hi, size)))
    return out


def main():
    for i, (size, seed) in enumerate(ROCKS):
        for k, im in enumerate(frames(size, seed)):
            G.save(im, os.path.join(G.OUT, 'MZR%d%s0.png' % (i + 1, G.LETTERS[k])), im.width // 2, im.height // 2)
    print('%d rocks x %d frames -> %s' % (len(ROCKS), STEPS, G.OUT))


if __name__ == '__main__':
    main()
