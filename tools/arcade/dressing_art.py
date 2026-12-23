#!/usr/bin/env python3
"""TOOL ONLY. THE PICTURES AND THE ONE SOUND of the lounge's dressing (owner 2026-12-23 12:06): the smoke's sixteen frames, its puff, the coal, the light through the fan, the taped
paper sign, and the fan's hum.    dressing_art.py  -> ArcadeSystems/graphics/rsqas/dress/*.png, ArcadeSystems/sounds/rsqas/dress/fan_hum.ogg"""
import os, struct, subprocess, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd
MOD = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ArcadeSystems')); OUT = os.path.join(MOD, 'graphics', 'rsqas', 'dress'); os.makedirs(OUT, exist_ok=True); rng = np.random.default_rng(12)


def save(im, name, at):                          # at: where its actor stands in it (grAb), as gen_art.py does
    f = os.path.join(OUT, name + '.png'); im.save(f, optimize=True); d = open(f, 'rb').read(); c = b'grAb' + struct.pack('>ii', *at); open(f, 'wb').write(d[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + d[33:])


def smoke(n=16, W=64, H=256):                    # a thread that rises straight, then curls and thins. All its waves go up a whole number of turns in the n frames: no seam
    y = (np.arange(H * 2) + .5) / (H * 2); h = 1 - y; xs = (np.arange(W * 2) + .5) / (W * 2) - .5
    for k in range(n):
        t = k / n * 2 * np.pi; a = np.zeros((H * 2, W * 2))
        for j, (ph, am, wd, lv) in enumerate(((0, 1., 1., .9), (1.1, .82, .8, .55), (2.3, 1.15, 1.6, .30))):
            sway = np.clip(h - .10, 0, 1) ** 1.25 * am * (.22 * np.sin(2 * np.pi * 1.6 * h - t + ph) + .10 * np.sin(2 * np.pi * 3.7 * h - 2 * t + ph * 2.7))
            w = (.010 + .055 * h ** 1.6) * wd; b = lv * np.clip(h / .02, 0, 1) * np.clip(1 - h, 0, 1) ** 1.15 * (.80 + .20 * np.sin(2 * np.pi * 2.3 * h - 2 * t + ph * 5)); a += b[:, None] * np.exp(-((xs[None] - sway[:, None]) / w[:, None]) ** 2) * (.022 / (w[:, None] + .012))
        a = np.clip(a * 1.05, 0, 1) * np.clip((.5 - np.abs(xs)) / .1, 0, 1)[None]; al = Image.fromarray((a * 255).astype('u1')).resize((W, H), Image.LANCZOS); im = Image.new('RGBA', (W, H), (196, 200, 222, 0)); im.putalpha(al); save(im, 'RQDRSM%02d' % k, (W // 2, H - 1))


def soft(name, N, f, rgb): r = np.hypot(*np.mgrid[-1:1:N * 1j, -1:1:N * 1j]); a = np.clip(f(r), 0, 1); im = np.dstack([np.zeros((N, N)) + c for c in rgb] + [a * 255]).astype('u1'); save(Image.fromarray(im, 'RGBA'), name, (N // 2, N // 2))


def puff(N=128):                                 # what he blows out
    y, x = np.mgrid[-1:1:N * 1j, -1:1:N * 1j]; q = sum(nd.gaussian_filter(rng.standard_normal((N, N)), s, mode='wrap') * s for s in (8, 14, 24)); q = (q - q.min()) / np.ptp(q); a = np.clip(1 - np.hypot(x, y) ** 1.6, 0, 1) * np.clip(q * 1.7 - .35, 0, 1); im = np.dstack([np.zeros((N, N)) + c for c in (200, 203, 220)] + [a * 235]).astype('u1'); save(Image.fromarray(im, 'RGBA'), 'RQDRPUFF', (N // 2, N // 2))


def pool(N=256, blades=15):                      # the light that comes through the blades, on the floor
    y, x = np.mgrid[-1:1:N * 1j, -1:1:N * 1j]; r = np.hypot(x, y); a = np.arctan2(y, x); b = .5 + .5 * np.sin(a * 5 + r * .8); b = nd.gaussian_filter(np.where(b > .42, 1., .12), 3); v = np.clip(1 - r, 0, 1) ** .8 * np.clip(r / .22, .0, 1) * b * .9
    im = np.dstack([np.zeros((N, N)) + c for c in (120, 150, 255)] + [v * 255]).astype('u1'); save(Image.fromarray(im, 'RGBA'), 'RQDRPOOL', (N // 2, N // 2))


def sign(W=512, H=320):                          # a sheet of paper, a fat marker, four bits of yellow tape, years of smoke
    P = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(P); pts = [(34, 26), (478, 20), (484, 296), (452, 299), (30, 302)]; d.polygon(pts, fill=(255, 255, 255, 255)); al = np.asarray(P.getchannel('A'), float) / 255
    n = sum(nd.gaussian_filter(rng.standard_normal((H, W)), s) * s for s in (1, 4, 22, 60)); n = (n - n.mean()) / n.std(); base = np.array((205, 192, 156.)) + n[..., None] * np.array((9, 10, 12.)); ed = nd.distance_transform_edt(al > .5); base *= (1 - .30 * np.exp(-ed / 14))[..., None]
    for x0, s in ((258, 1.), (118, .5)): f = np.abs(np.arange(W) - x0); base *= (1 - .12 * s * np.exp(-f / 1.6))[None, :, None]; base += (7 * s * np.exp(-((np.arange(W) - x0 - 4) / 4.) ** 2))[None, :, None]
    yy, xx = np.mgrid[:H, :W]; ring = np.hypot(xx - 404, yy - 236); base *= (1 - .20 * np.exp(-((ring - 44) / 2.6) ** 2) * (.6 + .4 * np.sin(np.arctan2(yy - 236, xx - 404) * 1.5)))[..., None]          # somebody stood a glass on it
    ink = Image.new('L', (W * 2, H * 2), 0); font = [f for f in ('/usr/share/fonts/truetype/google-fonts/ofl/dmsans/DMSans[opsz,wght].ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf') if os.path.exists(f)][0]
    for line, y0, sz, x0, gap in (('OUT OF', 62, 196, 128, 8), ('ORDER', 318, 214, 120, 16)):
        x = x0
        for ch in line:
            F = ImageFont.truetype(font, int(sz * rng.uniform(.94, 1.06)))
            if ch == ' ': x += sz * .34; continue
            w, h = int(F.getlength(ch)), int(sz * 1.35); g = Image.new('L', (w + 120, h + 120), 0); ImageDraw.Draw(g).text((60, 40), ch, font=F, fill=255, stroke_width=5, stroke_fill=255); g = g.rotate(rng.uniform(-6, 6), Image.BICUBIC); ink.paste(255, (int(x) - 60, int(y0 - 40 + rng.uniform(-9, 9))), g); x += w + gap
    i = np.asarray(ink, float) / 255; w1, w2 = (nd.gaussian_filter(rng.standard_normal(i.shape), 16) * 110 for _ in range(2)); Y, X = np.mgrid[:i.shape[0], :i.shape[1]]; i = nd.map_coordinates(i, [Y + w1, X + w2], order=1); i = np.asarray(Image.fromarray((i * 255).astype('u1')).resize((W, H), Image.LANCZOS), float) / 255
    streak = nd.gaussian_filter(rng.standard_normal((H, W)), (1, 14)); streak = np.clip(.88 + streak * 1.4, .62, 1); i = (i * streak)[..., None]; base = base * (1 - i) + np.array((120, 16, 14.)) * i
    im = Image.fromarray(np.dstack([np.clip(base, 0, 255), al * 255]).astype('u1'), 'RGBA')
    for cx, cy, an in ((40, 32, 44), (470, 30, -41), (36, 292, -48), (476, 290, 43)):
        t = Image.new('RGBA', (96, 34), (196, 170, 96, 178)); q = np.asarray(t).copy(); q[..., :3] = np.clip(q[..., :3] + nd.gaussian_filter(rng.standard_normal((34, 96)), (6, 1))[..., None] * 40, 0, 255); q[:, :2, 3] = q[:, -2:, 3] = 90; t = Image.fromarray(q, 'RGBA').rotate(an, Image.BICUBIC, expand=True); im.alpha_composite(t, (max(0, min(W - t.size[0], cx - t.size[0] // 2)), max(0, min(H - t.size[1], cy - t.size[1] // 2))))
    save(im, 'RQDROOO', (W // 2, H // 2))


def hum(R=44100, s=6.0):                         # an old motor that never quite comes round, and the air it chops: five blades' worth of beat, all of it whole turns in the loop
    t = np.arange(int(R * s)) / R; w = 2 * np.pi; f = lambda q: round(q * s) / s; slip = .35 * np.sin(w * t * f(.34)) + .2 * np.sin(w * t * f(.83)); y = .55 * np.sin(w * f(49) * t + slip) + .30 * np.sin(w * f(98) * t + 2 * slip + 1) + .11 * np.sin(w * f(147) * t + .4) + .05 * np.sin(w * f(294) * t + 2)
    n = len(t); q = np.fft.rfftfreq(n, 1 / R); S = np.exp(1j * rng.uniform(0, 2 * np.pi, len(q))) * np.where(q > 25, 1, 0) / (1 + (q / 260) ** 2) ** .9; air = np.fft.irfft(S, n); air /= air.std(); beat = (.5 + .5 * np.sin(w * f(3.0) * t)) ** 2; y += air * (.10 + .16 * beat); y += .05 * np.sin(w * f(49) * t * 3) * np.clip(np.sin(w * f(1) * t) * 6 - 5, 0, 1)
    y = y / np.sqrt((y ** 2).mean()) * .16; o = os.path.join(MOD, 'sounds', 'rsqas', 'dress'); os.makedirs(o, exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', os.path.join(o, 'fan_hum.ogg')], input=(np.clip(y, -1, 1) * 32767).astype('<i2').tobytes(), check=True)


smoke(); puff(); pool(); sign(); hum()
soft('RQDRCOAL', 32, lambda r: np.exp(-(r / .30) ** 2) + .35 * np.exp(-(r / .62) ** 2) * (r < 1) * (1 - r).clip(0, 1), (255, 96, 14))
