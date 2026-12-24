#!/usr/bin/env python3
# TOOL ONLY. The two halls' walls, floors and ceilings, and the main room's (owner 2026-12-22 09:07, of his render 15: "maybe something like this
# for our hallways, remember we have GITD and the neon shader could really kickass in this tiny room if we build enough
# steps and details in the walls"). Each surface is an OTEX texture (its README lets them be changed under new names) with
# the hall's neon painted into it: bright at the seams with the floor and the ceiling, falling off across the panel, the
# neon tube itself white-hot at its middle. So the halls glow with or without RSQ Glow In The Dark; with it, its own glow
# and neon lines come on top. The floor's honeycomb carries light away from the player into the dark (OTEX's own frames).
#   python3 tools/arcade/hallart.py [OTEX folder]    -> ArcadeSystems/graphics/rsqas/hall/*.png, ArcadeSystems/TEXTURES.halls
import os, struct, sys, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.normpath(os.path.join(HERE, '..', '..', 'ArcadeSystems'))
OUT = os.path.join(MOD, 'graphics', 'rsqas', 'hall')
OT = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/otex'
# foot, top, tube, honeycomb
PAL = {'G': dict(foot=(.62, 1., .10), top=(.08, 1., .38), tube=(.30, 1., .22), comb=(.10, .95, .55)),
       'R': dict(foot=(1., .56, .06), top=(1., .13, .04), tube=(1., .26, .05), comb=(1., .34, .05)),
       'V': dict(foot=(.56, .16, 1.), top=(.20, .30, 1.), tube=(.56, .34, 1.), comb=(.50, .28, 1.)),        # the third, behind the stand
       'A': dict(foot=(.10, .78, .72), top=(.10, .52, .86), tube=(.36, .92, .88), comb=(.14, .72, .72)),        # the third when a board is won: a soft turquoise, the way to stop
       'W': dict(foot=(.34, .22, 1.), top=(.20, .34, 1.), tube=(.62, .56, 1.), comb=(.36, .24, 1.))}      # the room itself
WALLS = {'A': ('OBASEL34', 'OBASEL48', 'OBASEL38'), 'G': ('OBASEL38', 'OBASEL48', 'OBASEL44'), 'R': ('OBRCKQ43', 'OBASEL3A', 'OBRCKQ13'), 'V': ('OBASEL34', 'OBASEL48', 'OBASEL38')}
DEFS = []


def art(n):
    return np.asarray(Image.open(os.path.join(OT, 'Textures', n + '.png')).convert('RGB')).astype(np.float32) / 255


def lum(a):
    return a @ np.array((.3, .59, .11), np.float32)


def save(name, a, w, h, grab=None):
    """a: floats 0..1 (3 or 4 channels); w, h: its size in map units"""
    f = os.path.join(OUT, name + '.png')
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    if a.shape[2] == 3:
        im = im.quantize(200, dither=Image.Dither.NONE)
    im.save(f)
    if grab:
        d = open(f, 'rb').read(); c = b'grAb' + struct.pack('>ii', *grab)
        open(f, 'wb').write(d[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + d[33:])
    else:
        DEFS.append('Texture "%s", %d, %d { XScale %.4f YScale %.4f WorldPanning Patch "graphics/rsqas/hall/%s.png", 0, 0 }'
                    % (name[:2] + 'X' + name[2:], a.shape[1], a.shape[0], a.shape[1] / w, a.shape[0] / h, name))


def neon(d, col, r):
    """a tube seen at distance d (units) from its middle, r thick: white-hot, its colour, its haze"""
    d = d[..., None]; c = np.array(col, np.float32)
    core = np.clip(1.4 - d / r, 0, 1)
    return core * (.55 + .45 * c) + np.exp(-np.maximum(d - r, 0) / (r * 2.2)) * c * .75 * (1 - core) + np.exp(-d / (r * 9)) * c * .22


def wall(k, n, name):
    p = PAL[name]; W, H = 256, 352                      # 96 x 132 units
    a = np.repeat(np.repeat(art(n), 2, 0), 2, 1)
    a = np.concatenate([a, a], 0)[:H, :W]
    l = lum(a); sat = a.max(2) - a.min(2)
    lit = np.clip((sat - .18) * 3, 0, 1)[..., None] * (np.clip(l * 2.6, 0, 1)[..., None])       # the lamps and screens in the panel
    y = np.arange(H)[:, None] / H * 132; y = np.repeat(y, W, 1)
    foot, top = 132 - y, y
    F, T = (np.array(p[q], np.float32) for q in ('foot', 'top'))
    g = np.clip(l * 2.3, 0, 1)[..., None] ** .85
    if name == 'R' and n.startswith('OBRCK'):
        g = np.clip(l * 1.5, 0, 1)[..., None]
    light = .055 + F * np.exp(-foot / 26)[..., None] * 1.25 + T * np.exp(-top / 24)[..., None] * 1.15
    o = g * light + F * np.exp(-foot / 9)[..., None] * .38 + T * np.exp(-top / 9)[..., None] * .34
    o += neon(foot, p['foot'], 1.3) + neon(top, p['top'], 1.3)
    o = o * (1 - lit * .6) + lit * np.array(p['comb'], np.float32) * 1.0
    save('RQH%sW%d' % (name, k), o, 96, 132)


def roomwall(fn, n, units, lit_foot):
    """the main room's wall, dimmer than a hall's, lit from one end: the lower piece from the floor, the upper from the top"""
    p = PAL['W']; W = 256; H = int(units * 256 / 96.)
    a = np.repeat(np.repeat(art(n), 2, 0), 2, 1); a = np.concatenate([a, a], 0)[:H, :W]
    y = np.repeat(np.arange(H)[:, None] / H * units, W, 1)
    d = units - y if lit_foot else y
    c = np.array(p['foot' if lit_foot else 'top'], np.float32)
    g = np.clip(lum(a) * 2.2, 0, 1)[..., None] ** .85
    o = g * (.05 + c * np.exp(-d / 22)[..., None] * .8 + c * .08) + c * np.exp(-d / 8)[..., None] * .22 + neon(d, p['tube'], .9) * .9
    save(fn, o, 96, units)


def strip(name):                                        # the lip of a step: steel with a tube along it, 32 x 16 units
    p = PAL[name]; a = art('OMETLC43')[:128, :128]
    a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((128, 64))).astype(np.float32) / 255
    y = np.repeat(np.arange(64)[:, None] / 4., 128, 1)
    d = np.abs(y - 8)
    o = np.clip(lum(a) * 2, 0, 1)[..., None] * np.array(p['tube'], np.float32) * np.exp(-d / 5)[..., None] + neon(d, p['tube'], 1.1)
    save('RQH%sS' % name, o, 32, 16)
    # the lines in the room's floor: light laid in dark steel, along (L) and across (A), 16 wide
    col = np.array(p['tube'], np.float32)
    o = np.clip(lum(a) * 1.2, 0, 1)[..., None] * (.05 + col * np.exp(-d / 4)[..., None] * .8) + neon(d, col, .8)
    save('RQH%sL' % name, o, 32, 16); save('RQH%sA' % name, o.transpose(1, 0, 2), 16, 32)


def post(name):                                         # a post: 10 x 160, a tube down its middle, held by clamps
    p = PAL[name]; W, H = 40, 640
    a = np.clip(lum(np.repeat(np.repeat(art('OLGHTQ08'), 3, 0), 3, 1)[:H // 2, :W]) * 1.0, 0, 1)
    x = np.repeat(np.arange(W)[None] / 4., H, 0); y = np.repeat(np.arange(H)[:, None] / 4., W, 1)
    d = np.hypot(np.abs(x - 4.875), np.maximum(np.maximum(9 - y, y - 151), 0))
    base = np.full((H, W), .10); base[:, :3] = .22; base[:, -3:] = .05
    for c in (4, 80, 156):
        m = np.abs(y - c) < 3; base[m] = .30; base[np.abs(y - c - 3) < .3] = .03
    o = base[..., None] * (.25 + np.array(p['tube'], np.float32) * np.exp(-d / 3)[..., None] * 1.8)
    t = neon(d, p['tube'], 1.2); t[np.abs(y - 80) < 3] *= .12
    save('RQH%sP' % name, o + t, 10, 160)


def flats(name, edge=1.0, glow=1.0):
    """edge: how much the hall's own seams light it (0 in the room, which has none beside it); glow: the honeycomb's strength"""
    p = PAL[name]; F, T, C = (np.array(p[q], np.float32) for q in ('foot', 'top', 'comb'))
    H, W = 128, 256                                     # 64 x 128 units
    x = np.arange(W) / 2.; e = np.minimum(x, 128 - x); e = np.repeat(e[None], H, 0)
    still = art('OIRONL80')
    base = np.clip(lum(still) * 2.6, 0, 1)[..., None]
    side = F * np.exp(-e / 17)[..., None] * edge
    for i in range(12):
        o = base * (.16 * C + .06 + side * 1.0) + side * .16
        if i:
            b = np.clip(lum(np.clip(art('OIRONL%d' % (80 + i)) - still, 0, 1)) * 1.7, 0, 1)
            blur = np.asarray(Image.fromarray((np.tile(b, (3, 3)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))).astype(np.float32)[H:2 * H, W:2 * W] / 255
            o = o + (b[..., None] * (C * .85 + .12) + blur[..., None] * C * .5) * glow
        save('RQH%sF%02d' % (name, i), o, 128, 64)
    a = art('OIRONL33'); g = np.clip(lum(a) * 2.6, 0, 1)[..., None]
    side = T * np.exp(-e / 14)[..., None] * edge
    save('RQH%sC' % name, g * (.05 + side * 1.1) + side * .10, 128, 64)
    a = art('OMETLC57')[:128, :128]
    save('RQH%sT' % name, np.clip(lum(a) * 1.5, 0, 1)[..., None] * (.18 + .35 * T), 64, 64)      # plain steel, the ledges and beams


def ring(name, fn, w, h, cut, r, solid):
    """the frame of light round a rib (or, solid, the hall's mouth), its two upper corners cut: light alone, or on steel"""
    p = PAL[name]; S = 3; M = 26
    W, H = int((w + 2 * M) * S), int((h + M) * S)
    q = [(M, h + M + 40), (M, M + cut), (M + cut, M), (M + w - cut, M), (M + w, M + cut), (M + w, h + M + 40)]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) / S
    d = np.full((H, W), 1e9, np.float32)
    for (ax, ay), (bx, by) in zip(q, q[1:]):
        vx, vy = bx - ax, by - ay
        t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / (vx * vx + vy * vy), 0, 1)
        d = np.minimum(d, np.hypot(xx - ax - t * vx, yy - ay - t * vy))
    o = neon(d, p['tube'], r)
    if not solid:
        o = np.where(np.minimum(np.minimum(xx, W / S - xx), yy)[..., None] < 6, o * np.clip(np.minimum(np.minimum(xx, W / S - xx), yy) / 6, 0, 1)[..., None], o)
        o[o.max(2) < .012] = 0
        save(fn, o, 1, 1, grab=(W // 2, H))
        return
    ax = np.abs(xx - W / S / 2)                         # the steel: the corners' filling and a band round the tube
    out = (ax > w / 2) | (yy < M) | ((ax - w / 2 + cut) + (M + cut - yy) > cut)
    band = (d < 7) | (out & (ax < w / 2 + 1) & (yy > M - 1))
    st = np.clip(lum(np.tile(art('OMETLC57'), (6, 6, 1))[:H, :W]) * 1.6, 0, 1)[..., None] * (.10 + np.array(p['tube'], np.float32) * np.exp(-d / 6)[..., None])
    al = np.clip(np.maximum(o.max(2) * 1.1, band * 1.), 0, 1)
    rgb = np.where(band[..., None], st + o, o / np.maximum(al, .01)[..., None])
    save(fn, np.dstack([np.clip(rgb, 0, 1), al]), 1, 1, grab=(W // 2, H))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for n in 'GRVA':
        for k, t in enumerate(WALLS[n]):
            wall(k, t, n)
        strip(n); post(n); flats(n)
        ring(n, 'RQH%sR' % n, 166, 140, 22, 1.3, False)
        ring(n, 'RQH%sM' % n, 192, 160, 30, 2.4, True)
    flats('W', 0, .36); strip('W')
    roomwall('RQHWL', 'OBASEL34', 98, True); roomwall('RQHWU', 'OBASEL44', 110, False)
    open(os.path.join(MOD, 'TEXTURES.halls'), 'w').write(
        '// Written by tools/arcade/hallart.py: the halls\' surfaces, painted with their neon, at their size in the map.\n' + '\n'.join(DEFS) + '\n')
    print(len(DEFS), 'surfaces,', sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, 'KB')
