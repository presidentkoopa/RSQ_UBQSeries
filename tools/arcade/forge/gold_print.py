"""TOOL ONLY. The gold things' neon, years and exports (gold.py says what they are; this half needs no Blender). No words on any of them."""
import builtins, math, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
import neon as K
from airhockey import raster, look, shine, OUT, WORK
from bar_print import load
say = builtins.print; HERE = os.path.dirname(os.path.abspath(__file__)); ICONS = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'Gadgets', 'graphics', 'rsqga'))
GOLD = (255, 176, 44); G1 = np.array(GOLD) / 255.; WARM = np.array((255, 206, 120)) / 255.
# (the thirteen as the lamps show them: neon.py's ladder, its Black a dark violet glass and not pink, so that no two are alike)
TIERS = [c for _, c in K.TIERS]


def icon(name, h, thick=5):              # a gadget's own picture as a neon line drawing: its outline and the strongest edges in it
    im = Image.open(os.path.join(ICONS, 'QGAIC%s.png' % name)).convert('RGBA'); im = im.crop(im.getbbox()); im = im.resize((max(1, int(im.width * h / im.height)), h), Image.LANCZOS); a = np.asarray(im, np.float32) / 255; al = np.pad(a[..., 3] > .5, 6); al = nd.binary_opening(al, iterations=1)
    rim = al & ~nd.binary_erosion(al, iterations=thick); g = nd.gaussian_filter(np.pad(a[..., :3].mean(-1) * a[..., 3], 6), h / 45.); e = np.hypot(nd.sobel(g, 0), nd.sobel(g, 1)); q = e > np.quantile(e[al], .90); q &= nd.binary_erosion(al, iterations=thick + 2); lab, n = nd.label(q); big = np.isin(lab, 1 + np.flatnonzero(nd.sum(q, lab, range(1, n + 1)) > h * .35)) if n else q
    return Image.fromarray(((rim * 1. + nd.gaussian_filter(big * .8, 1.0)).clip(0, 1) * 255).astype(np.uint8))


def draw(g, name, x, y, h, col=GOLD):    # it, on the glass: its middle at x, y, h high
    m = icon(name, int(h * g.px)); s = Image.new('L', (g.w, g.h)); s.paste(m, (int(x * g.px - m.width / 2), int(y * g.px - m.height / 2)))
    g.neon(lambda d, X, Y, q: d.bitmap((0, 0), s, fill=255), col, .16, .8, .55)


def edgeline(g, m, w, col=GOLD, r=1.2): g.neon(lambda d, X, Y, q: d.rounded_rectangle((X(m), Y(m), g.w - X(m), g.h - Y(m)), X(r), outline=255, width=q), col, w, .9)


def print(M_, names):
    T = M_.T
    for k in names:
        a = np.asarray(Image.open(os.path.join(WORK, k + '_raw.png')).convert('RGB')).astype(np.float32) / 255; S = load(k); Z = np.load(os.path.join(WORK, k + '_life.npz')); keys = [str(q) for q in Z['keys']]; mt = np.kron(Z['mat'], np.ones((a.shape[0] // Z['mat'].shape[0],) * 2, int)); of = lambda *n: np.isin(mt, [keys.index(q) for q in n if q in keys]); shade = a.mean(-1)
        for part, sf in S.items():
            P, N, M = raster(sf, a.shape[0]); x, y, z = P[..., 0], P[..., 1], P[..., 2]; lamp = M & of('light')
            def lit(m, c, h=.10): c = np.asarray(c, np.float32); a[m] = np.clip(c * 1.05 + h, 0, 1)
            def put(m, g, u, v, low=.72): l = np.clip(shade[m] / max(np.percentile(shade[m], 60) if m.any() else 1, .004), low, 1.08)[:, None]; a[m] = np.clip(look(g.done(), np.clip(u[m], 0, 1), np.clip(v[m], 0, 1)) * l, 0, 1)
            m = M & of('steel', 'gun', 'dark', 'mesh', 'black'); a[m] = a[m] * np.where(of('steel')[m], .50, .42)[:, None] * np.array((.96, .92, 1.04)) if part != 'throw' else a[m]          # dark steel
            m = M & of('brass', 'bright'); a[m] *= (.72 + .62 * shine((np.arctan2(N[..., 2], N[..., 0] + N[..., 1] * .4) / math.pi)[m]))[:, None]
            if part == 'key': lit(lamp, G1, .06); w = np.clip(N[lamp] @ np.array((.3, .5, .8)), 0, 1); a[lamp] = np.clip(a[lamp] * (.75 + .3 * w[:, None]) + (w ** 20)[:, None] * .3, 0, 1); continue
            if part in ('coil', 'throw', 'lamp'): continue
            lit(lamp, G1)
            if k == 'vendor':
                lit(lamp & (y < M_.VY - 3) & (z > T(M_.WIN1) - 3), WARM, .12)
                # its sides: honeycomb, a line round and three across
                w, h = 2 * M_.VY - 1, T(M_.VH - 2); g = K.Glass(w, h, 22, comb=2.2, combcol=(34, 24, 14), ground=(13, 11, 12)); edgeline(g, 1.7, .42); [g.neon(lambda d, X, Y, q: d.line((X(3.4), Y(v), g.w - X(3.4), Y(v)), fill=255, width=q), GOLD, .30, .8) for v in (h * .5 - 1.2, h * .5, h * .5 + 1.2)]
                for sx in (-1, 1): put(M & of('panel') & (N[..., 0] * sx > .8) & (np.abs(x) > M_.VX - .3), g, .5 + sx * (y + .5) / w, (T(M_.VH) - z) / h)
                # behind the window: dark, slanted lines, warm where the tube is
                h = T(M_.WIN1 - M_.WIN0 + 3); w = 2 * M_.WINX; g = K.Glass(w, h, 24, comb=0, ground=(20, 14, 12)); yy, xx = np.mgrid[0:g.h, 0:g.w].astype(np.float32) / g.px; d = np.abs((xx + yy * .5) % 3.6 - 1.8); g.a += np.clip(1 - d / .10, 0, 1)[..., None] * np.array((60, 38, 14)); g.a *= (1.35 - .9 * yy / h)[..., None]
                put(M & of('panel') & (N[..., 1] > .8) & (y < -M_.VY + 5.5) & (np.abs(x) < M_.WINX), g, .5 - x / w, (T(M_.WIN1) - z) / h, .6)
                m = M & (y < M_.VY - 1.1) & (z > T(M_.WIN0 - 3)) & (z < T(M_.WIN1)) & (np.abs(x) < M_.WINX + .2) & ~lamp; a[m] = np.clip(a[m] * (1.15 + .35 * (N[..., 2] > .5))[m][:, None] + .02, 0, 1)
            elif k == 'guns':
                w, h = 2 * M_.KX, T(M_.KH); g = K.Glass(w, h, 24, comb=2.0, combcol=(30, 22, 14), ground=(9, 8, 10)); g.glow(w * .27, h * .16, 15, 9, (70, 46, 14), .5); g.glow(w * .73, h * .16, 15, 9, (70, 46, 14), .5); edgeline(g, 1.0, .20, (190, 120, 30))
                put(M & of('panel') & (N[..., 1] > .8) & (y > 2), g, .5 - x / w, (h - z) / h, .8)
                # the console's slope: a hand, its finger out, over each half's middle (what he does here)
                bay = M & of('ink') & (y < M_.KY + .2) & (y > M_.KY - .5) & (z > T(M_.BAY0)); r = np.hypot((np.abs(x) - 19.3) / 15, (z - T(M_.BAY0 + 4)) / 12); a[bay] = np.clip(np.array((.10, .065, .022)) * np.exp(-r ** 2 * 1.6)[bay][:, None] * 2.2 + .012, 0, 1)
            elif k == 'switch':
                m = M & of('plank'); g_ = a[m].mean(1, keepdims=True); a[m] = np.clip(g_ * np.array((.92, .95, 1.10)) * 1.5 + .02, 0, 1)                        # slate, not wood
                for q, c in ((14.2, 1), (-14.2, -1)):                                                          # an arrow on the slate, up over the upper jaws and down under the lower
                    f = M & of('plank') & (N[..., 1] > .8); u, v = np.abs(x), (z - T(M_.HZ + q)) * c; t = f & (v > -1.5) & (v < 1.3) & (np.abs(u - (1.3 - v) * .95) < .30) | f & (np.abs(v + 1.5) < .30) & (u < 2.75); a[t] = np.clip(G1 * (1.05 if c < 0 else .9), 0, 1)
        Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(WORK, k + '_new.png'))


def age(M_, names):
    import grime; T = M_.T; V, KY, KX = M_.VY, M_.KY, M_.KX; P = dict(
        vendor=dict(seed=131, rust=.45, dents=90, fine=260, deep=60, dead=.06, burns=2, gum=6, tide=3.2, hands=[((0, V, T(M_.HATCH0)), (12, 3, 4), 1.0), ((0, V, T(24)), (18, 2, 3), .7), ((0, V, T(36)), (18, 2, 3), .7), ((21, V, T(15)), (3, 2, 5), .8)], wiped=[((0, V, T(36)), (20, 3, 30))],
            runs=[((-22, V, T(40)), 18), ((21.5, V, T(58)), 14), ((9, V, T(20)), 8), ((V * 2, 3, T(50)), 20)], claws=[((-21.8, V, T(30)), (.15, 0, -1), 15, 4, 1.2), ((24, 0, T(44)), (0, 1, -.7), 14, 4, 1.4), ((-24, -2, T(26)), (0, 1, -.9), 16, 4, 1.5)], blood=[((-15, V, T(8)), (6, 5, 8), .8)], tape=[]),
        guns=dict(seed=137, rust=.45, dents=80, fine=260, deep=50, dead=.05, burns=6, gum=4, tide=3.0, top=T(M_.CONS), smoke=lambda P: (np.abs(P[:, 2] - T(M_.CONS)) < 2) * 1., hands=[((-19, KY + 8, T(M_.CONS)), (12, 4, 3), .9), ((19, KY + 8, T(M_.CONS)), (12, 4, 3), .9), ((0, KY, T(40)), (3, 2, 18), .5)], wiped=[((-19, KY, T(37)), (16, 3, 18)), ((19, KY, T(37)), (16, 3, 18))],
            rings=[((-9, KY + 5, T(M_.CONS)), 1.5, 2)], runs=[((-30, KY + 8.4, T(M_.CONS - 3)), 10), ((12, KY + 8.4, T(M_.CONS - 3)), 12), ((-37.6, KY, T(60)), 24)], claws=[((26, KY + 7, T(9)), (1, 0, -.5), 14, 4, 1.3)], blood=[((-32, KY + 7, T(6)), (7, 4, 6), .8)], tape=[]),
        switch=dict(seed=139, unit=.7, dents=40, fine=200, deep=40, dead=0, burns=0, gum=1, tide=.5, rust=.55, hands=[((0, 2, T(M_.HZ)), (8, 4, 10), .7)], runs=[((-4.6, 2, T(M_.HZ - 11)), 9), ((8, 1, T(M_.HZ - 15)), 7)], claws=[((9, 1, T(M_.HZ + 12)), (-.3, 0, -1), 8, 3, 1.0)], blood=[], tape=[]))
    for k in names: grime.age(os.path.join(WORK, k + '_new.png'), os.path.join(WORK, k + '_life.npz'), os.path.join(WORK, k + '.png'), {**dict(rings=[], runs=[]), **P[k]})


def into(M_, names):
    """the models and skins into the pack, what the shader needs beside each, and MODELDEF.gold and GLDEFS.gold"""
    from forge2.mesh import write_md3_tris
    import glow
    fl = lambda v: v / (1, 1, 1.2); nr = lambda n: (lambda m: m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9))(n * (1, 1, 1.2)); tris = 0
    for k in names:
        nm = M_.NAME[k]; S = load(k); w = lambda f, part, less, true=False: write_md3_tris(os.path.join(OUT, f + '.md3'), [(part, np.array([S[part][0] - less if true else fl(S[part][0] - np.array(less))]), np.array([S[part][1] if true else nr(S[part][1])]), S[part][2], S[part][3])], nm + '.jpg')
        n = [w(nm, k, (0, 0, 0))]; F = M_.FAR
        if k == 'vendor': n += [w('gadgetcoil', 'coil', F['coil'], True), w('gadgetkey', 'key', F['key'])]
        if k == 'switch': n += [w('tierthrow', 'throw', F['throw'], True)]; lampskins(M_, S['lamp'], write_md3_tris)
        Image.open(os.path.join(WORK, k + '.png')).convert('RGB').save(os.path.join(OUT, nm + '.png')); say(k, n)
        for e in ('.npz', '_life.npz', '.png'): (lambda s, d: (os.path.lexists(d) and os.remove(d), os.symlink(s, d)))(os.path.join(WORK, k + e), os.path.join(WORK, nm + e))
        glow.REACH[nm] = 7.; glow.one(nm)
        for e, q in (('', 93), ('_glow', 92), ('_spill', 90)): f = os.path.join(OUT, nm + e); Image.open(f + '.png').convert('RGB').resize((1024, 1024) if e != '_spill' else (512, 512), Image.LANCZOS).save(f + '.jpg', quality=q, subsampling=0); os.remove(f + '.png')
    sign(M_, write_md3_tris); glass(M_, write_md3_tris); lumps()


def lampskins(M_, sf, write):
    """thirteen lamps' lenses, lit and out, on one little dome; and the light round the one that is lit"""
    v, n, uv, t = sf; d = np.c_[v[:, 0] - M_.FAR['lamp'][0], v[:, 1] - M_.FAR['lamp'][1], (v[:, 2] - M_.FAR['lamp'][2]) / 1.2]; r = np.hypot(d[:, 0], d[:, 2] * 1.2) / 1.6; an = np.arctan2(d[:, 2], d[:, 0]); r = np.clip(r, 0, 1) * .48
    write(os.path.join(OUT, 'tierlamp.md3'), [('lamp', np.array([d]), np.array([n]), np.c_[.5 + r * np.cos(an), .5 - r * np.sin(an)], t)], 'tierlamp0.png'); yy, xx = (np.mgrid[0:64, 0:64] - 31.5) / 31.5; r = np.hypot(xx, yy); hot = np.exp(-(np.hypot(xx + .28, yy + .32) / .16) ** 2)[..., None]; rib = (.92 + .08 * np.cos(xx * 26))[..., None]
    for i, c in enumerate(TIERS):
        c = np.array(c) / 255.; c2 = np.array((62, 124, 255)) / 255. if i == 7 else c                       # (FireBlu is both)
        mixc = np.where((xx < 0)[..., None], c, c2); core = np.exp(-(r / .55) ** 2)[..., None]
        for on in (1, 0): q = mixc * (.86 + .2 * core) + core * .55 if on else mixc * (.10 + .06 * core) + .02; q = np.clip(q * rib + hot * (.35 if on else .22), 0, 1); Image.fromarray((q * 255).astype(np.uint8)).save(os.path.join(OUT, 'tierlamp%d.png' % (i if on else i + 13)))
        yq, xq = (np.mgrid[0:128, 0:128] - 63.5) / 63.5; rq = np.hypot(xq, yq); k = np.clip(np.exp(-(rq / .30) ** 2) * .55 + np.exp(-(rq / .60) ** 2) * .22 - .012, 0, 1)[..., None]; Image.fromarray((np.clip(np.where((xq < 0)[..., None], c, c2) * k, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'tierhalo%d.png' % i))
    V = np.array([(-7, .3, -7 / 1.2), (7, .3, -7 / 1.2), (7, .3, 7 / 1.2), (-7, .3, 7 / 1.2)]); write(os.path.join(OUT, 'tierhalo.md3'), [('halo', V[None], np.tile((0., 1, 0), (4, 1))[None], np.array([(0, 1), (1, 1), (1, 0), (0, 0)], float), np.array([(0, 2, 1), (0, 3, 2)]))], 'tierhalo0.png')


def sign(M_, write):
    """the head of the gadget machine: what it sells, drawn in gold neon on black glass; a picture of its own, for the lines are fine"""
    w, h = 2 * M_.VX - 5.0, 1.2 * (M_.VH - 1.9 - M_.WIN1 - 2.2); g = K.Glass(w, h, 1024 / w, comb=1.3, combcol=(40, 28, 14), ground=(11, 8, 8)); [draw(g, n, w * (i + .5) / 7, h * .5, h * .80) for i, n in enumerate(('MIN', 'DEC', 'SHI', 'SEN', 'TEL', 'SWA', 'BEA'))]
    r = np.random.RandomState(12); d = np.asarray(Image.fromarray((r.rand(8, 60) * 255).astype(np.uint8)).resize((g.w, g.h), Image.BICUBIC), np.float32)[..., None] / 255; f = np.asarray(Image.fromarray((r.rand(40, 300) * 255).astype(np.uint8)).resize((g.w, g.h), Image.BICUBIC), np.float32)[..., None] / 255; a = g.done() * (.62 + .45 * d) * (1 - .35 * (f > .78)) + np.clip(d - .6, 0, 1) * np.array((.10, .075, .05))
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((1024, 128), Image.LANCZOS).save(os.path.join(OUT, 'gadgetsign.jpg'), quality=92, subsampling=0); x, y, z0, z1 = w / 2, M_.VY + .62, M_.WIN1 + 2.2, M_.VH - 1.9
    V = np.array([(x, y, z0), (-x, y, z0), (-x, y, z1), (x, y, z1)], float); write(os.path.join(OUT, 'gadgetsign.md3'), [('sign', V[None], np.tile((0., 1, 0), (4, 1))[None], np.array([(0, 1), (1, 1), (1, 0), (0, 0)], float), np.array([(0, 1, 2), (0, 2, 3)]))], 'gadgetsign.jpg')


def glass(M_, write):
    G = 512; yy, xx = np.mgrid[0:G, 0:G] / G; t = (xx + yy * .55); k = sum(w * np.clip(1 - np.abs(t - c) / h, 0, 1) for c, h, w in ((.45, .05, 1), (.56, .018, .8), (1.02, .09, .7), (1.16, .02, .6))) * (.4 + .6 * (1 - yy)); r = np.random.RandomState(8); d = np.asarray(Image.fromarray((r.rand(12, 12) * 255).astype(np.uint8)).resize((G, G), Image.BICUBIC), np.float32) / 255
    g = k[..., None] * np.array((44, 36, 26)) + np.clip(d - .45, 0, 1)[..., None] * np.array((20, 17, 13)) + np.array((5, 4, 3)); Image.fromarray(np.clip(g, 0, 255).astype(np.uint8)).save(os.path.join(OUT, 'gadgetglass.png')); x, y, z0, z1 = M_.WINX, M_.VY - 1.0, M_.WIN0 + .1, M_.WIN1
    V = np.array([(x, y, z0), (-x, y, z0), (-x, y, z1), (x, y, z1)], float); write(os.path.join(OUT, 'gadgetglass.md3'), [('glass', V[None], np.tile((0., 1, 0), (4, 1))[None], np.array([(0, 1), (1, 1), (1, 0), (0, 0)], float), np.array([(0, 1, 2), (0, 2, 3)]))], 'gadgetglass.png')


def lumps():
    MOD = os.path.normpath(os.path.join(OUT, '..', '..')); L = ['// Written by tools/arcade/forge/gold.py: the gadget machine, the gun kiosk, the knife switch (zscript/rsqas/gadgetmachine.zs, gunkiosk.zs, tierswitch.zs)']
    def model(cls, md3, skin, tip=False, true=False, fr='A'): return ['Model %s' % cls, '{', '\tPath "models/rsqas"', '\tModel 0 "%s.md3"' % md3, '\tSkin 0 "%s"' % skin] + (['\tUSEACTORPITCH', '\tUSEACTORROLL'] if tip else []) + (['\tCORRECTPIXELSTRETCH'] if true else []) + ['\tDONTCULLBACKFACES', '\tFrameIndex BAL1 %s 0 0' % fr, '}']
    L += model('RSQAS_PropVendor', 'gadgetmachine', 'gadgetmachine.jpg') + model('RSQAS_PropVendorGlass', 'gadgetglass', 'gadgetglass.png') + model('RSQAS_PropVendorSign', 'gadgetsign', 'gadgetsign.jpg') + model('RSQAS_PropCoil', 'gadgetcoil', 'gadgetmachine.jpg', True, True) + model('RSQAS_PropVendorKey', 'gadgetkey', 'gadgetmachine.jpg')
    L += model('RSQAS_PropGunKiosk', 'gunkiosk', 'gunkiosk.jpg') + model('RSQAS_PropSwitch', 'tierswitch', 'tierswitch.jpg') + model('RSQAS_PropThrow', 'tierthrow', 'tierswitch.jpg', True, True)
    for i in range(26): L += model('RSQAS_PropTierLamp', 'tierlamp', 'tierlamp%d.png' % i, fr=chr(65 + i))                 # A to M lit, N to Z out
    for i in range(13): L += model('RSQAS_PropTierHalo', 'tierhalo', 'tierhalo%d.png' % i, fr=chr(65 + i))
    open(os.path.join(MOD, 'MODELDEF.gold'), 'w').write('\n'.join(L) + '\n')
    open(os.path.join(MOD, 'GLDEFS.gold'), 'w').write('// Written by tools/arcade/forge/gold.py: their tubes, and the light they throw (as GLDEFS.neon)\n' + ''.join('HardwareShader Texture "models/rsqas/%s.jpg" { Shader "shaders/rsqas/neon.fp" Texture "glowmask" "models/rsqas/%s_glow.jpg" Texture "spill" "models/rsqas/%s_spill.jpg" }\n' % (k, k, k) for k in ('gadgetmachine', 'gunkiosk', 'tierswitch')))
