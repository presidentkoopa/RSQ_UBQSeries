#!/usr/bin/env python3
"""TOOL ONLY. THE LIGHT IN THE FURNITURE (owner 2026-12-23 01:12: "we have a small room so we can pack it with detail and GITD shader the hell out of it").
For every forged skin, two small pictures the shader (ArcadeSystems/shaders/rsqas/neon.fp) reads beside it:
    <name>_glow.png    red: how much of this is light. green: which stretch of tube it is (some flicker). blue: how it lives: 0 a tube, .5 a vein, 1 a colour wheel
    <name>_spill.png   the light its own tubes throw on the rest of it
and WORK/<name>_lit.png, skin and spill together, for stills. Then ArcadeSystems/GLDEFS.neon.
    glow.py <names...>"""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from airhockey import raster, OUT, WORK
from bar_print import load
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); srgb = lambda a: (lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055))(np.clip(a, 0, 1))
KIND = dict(monstera=.5, snake=.5, cactus=.5, well=1., side=1.); REACH = dict(jukebox=5., bar=9., crane=7., hockey=5., couch=7., booth=6., arc=7., monstera=4., lava=6.); N = 1024


def one(k):
    pic = np.asarray(Image.open(os.path.join(OUT, k + '.png')).convert('RGB').resize((N, N), Image.BOX), np.float32) / 255; Z = np.load(os.path.join(WORK, k + '_life.npz')); keys = [str(q) for q in Z['keys']]; f = Z['mat'].shape[0] / N; ix = (np.arange(N) * f + f / 2).astype(int); mat = Z['mat'][ix][:, ix]
    P = np.zeros((N, N, 3), np.float32); Nn = P.copy(); on = np.zeros((N, N), bool); S = load(k if os.path.exists(os.path.join(WORK, k + '.npz')) else 'surf')
    for q, sf in S.items(): p, n, m = raster(sf, N); P[m], Nn[m] = p[m], n[m]; on |= m
    lamp = on & (mat == (keys.index('light') if 'light' in keys else -1)); c = lin(pic); lum, sat = c.max(2), c.max(2) - c.min(2); G = np.where(lamp, sm(.06, .30, lum), 0)
    if k in ('bar', 'crane', 'hockey', 'pool', 'poolkit', 'gadgetmachine', 'gunkiosk'): G = np.maximum(G, on * np.isin(mat, [keys.index(q) for q in ('panel', 'pink', 'cap', 'mesh') if q in keys]) * sm(.12, .4, lum) * sm(.10, .30, sat) * .8)
    r = np.random.RandomState(5); w = r.normal(size=(5, 3)) * .11 / max(REACH.get(k, 5) / 6, .5); ph = np.zeros((N, N), np.float32); [np.add(ph, np.sin(P @ v + r.rand() * 6.3) / 5, out=ph) for v in w]; ph = np.clip(ph * .5 + .5, 0, 1); kind = np.full((N, N), KIND.get(k, 0.), np.float32)
    if k in ('monstera', 'snake', 'cactus'): kind[P[..., 2] < {'monstera': 21, 'snake': 14.6, 'cactus': 0}[k]] = 0
    # the light it throws: a few hundred points of its tubes, each lighting what faces it
    J = np.argwhere(G > .35); J = J[r.permutation(len(J))[:420]] if len(J) else J; Y = np.argwhere(on); A = np.zeros((N, N, 3), np.float32); R = REACH.get(k, 5.)
    if len(J):
        q, qc = P[J[:, 0], J[:, 1]], c[J[:, 0], J[:, 1]] * G[J[:, 0], J[:, 1]][:, None]; area = (G > .35).sum() / on.sum(); lo, hi = P[on].min(0), P[on].max(0); size = np.linalg.norm(hi - lo)
        for i in range(0, len(Y), 40000):
            y = Y[i:i + 40000]; p, n = P[y[:, 0], y[:, 1]], Nn[y[:, 0], y[:, 1]]; d = q[None] - p[:, None]; l = np.sqrt((d * d).sum(2)) + 1e-3; h = np.clip(((d * n[:, None]).sum(2) / l) * .75 + .25, 0, 1); A[y[:, 0], y[:, 1]] = (h * np.exp(-l / R)) @ qc
        ref = np.percentile(A[on & (G < .1)].max(1), 97) + 1e-6; A = A / ref * {'lava': .14, 'bar': .42, 'well': .30, 'monstera': .30, 'snake': .34, 'cactus': .30, 'pool': .34, 'arcade': .30}.get(k, .40)
    A *= (1 - G)[..., None]; sp = srgb(A); from scipy import ndimage as nd; i = nd.distance_transform_edt(~on, return_distances=False, return_indices=True); near = lambda a: a[i[0], i[1]]
    Image.fromarray((np.clip(np.stack((near(G), near(ph), near(kind)), -1), 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(OUT, k + '_glow.png')); Image.fromarray((near(sp) * 255 + .5).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, k + '_spill.png'))
    full = np.asarray(Image.open(os.path.join(OUT, k + '.png')).convert('RGB'), np.float32) / 255; s2 = np.asarray(Image.open(os.path.join(OUT, k + '_spill.png')).resize(full.shape[1::-1], Image.BILINEAR), np.float32) / 255; Image.fromarray((np.clip(full + s2 * (.22 + full * 1.0), 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(WORK, k + '_lit.png')); print(k, 'light %.3f' % (G > .35).mean(), flush=True)


def gldefs():
    import shutil
    for e in ('_glow.png', '_spill.png'):
        if os.path.exists(os.path.join(OUT, 'poolkit' + e)): shutil.copy(os.path.join(OUT, 'poolkit' + e), os.path.join(OUT, 'poolkit2' + e))
    MOD = os.path.normpath(os.path.join(OUT, '..', '..')); L = ['// Written by tools/arcade/forge/glow.py. The furniture is alight: tubes hum and stutter, veins pulse, light falls on what is round it.']
    for f in sorted(os.listdir(OUT)):
        if f.endswith('_glow.png'): k = f[:-9]; L.append('HardwareShader Texture "models/rsqas/%s.png" { Shader "shaders/rsqas/neon.fp" Texture "glowmask" "models/rsqas/%s_glow.png" Texture "spill" "models/rsqas/%s_spill.png" }' % (k, k, k))
    L += ['HardwareShader Texture "models/rsqas/glass%d.png" { Shader "shaders/rsqas/drink.fp" }' % i for i in range(13)]
    L += ['HardwareShader Texture "models/rsqas/well_top.png" { Shader "shaders/rsqas/well.fp" }', 'HardwareShader Texture "models/rsqas/arcade_screen.png" { Shader "shaders/rsqas/tablegame.fp" Texture "game" "models/rsqas/arcade_game.png" }']
    open(os.path.join(MOD, 'GLDEFS.neon'), 'w').write('\n'.join(L) + '\n')


if __name__ == '__main__':
    for k in sys.argv[1:]: one(k)
    gldefs()
