#!/usr/bin/env python3
# TOOL ONLY. The radio (zscript/rsqas/radio.zs), made of what the neon halls are made of (hallart.py): OTEX steel with a tube round it.
#   python3 tools/arcade/radio_art.py [OTEX folder]   -> graphics/rsqas/radio/*.png, zscript/rsqas/RSQASRM.txt (how loud our own song is, a digit each 3 tics)
import os, subprocess
import numpy as np
from PIL import Image
import hallart as H
OUT = os.path.join(H.MOD, 'graphics', 'rsqas', 'radio'); os.makedirs(OUT, exist_ok=True)
V = H.PAL['V']; TUBE = np.array(V['tube'], np.float32); S = 4


def rr(w, h, m, r):                                     # how far each point is from a rounded box m inside a w by h picture
    y, x = np.mgrid[0:h * S, 0:w * S].astype(np.float32) / S
    dx = np.abs(x - w / 2) - (w / 2 - m - r); dy = np.abs(y - h / 2) - (h / 2 - m - r)
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


def steel(w, h, n='OMETLC57', k=1.5):
    a = H.lum(H.art(n)); a = np.tile(a, (h * S // a.shape[0] + 1, w * S // a.shape[1] + 1))[:h * S, :w * S]
    return np.clip(a * k, 0, 1)[..., None]


def out(name, rgb, al):
    Image.fromarray((np.clip(np.dstack([rgb, al]), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name + '.png'))


def panel():
    w, h = 268, 238; d = rr(w, h, 8, 16); inn = d < 0
    y = np.linspace(0, 1, h * S)[:, None, None]
    o = steel(w, h) * (.10 + TUBE * np.exp(-np.abs(d) / 12)[..., None] * 1.1 + np.array(V['foot'], np.float32) * (y ** 3) * .30)
    t = H.neon(np.abs(d), V['tube'], 1.5)
    # the glass the wave is on
    yy, xx = np.mgrid[0:h * S, 0:w * S].astype(np.float32) / S
    g = np.maximum(np.abs(xx - w / 2) - 118, np.abs(yy - 38) - 21)
    o = np.where((g < 0)[..., None], np.array((.012, .010, .03), np.float32) + np.array((.03, .02, .09), np.float32) * (np.abs((xx % 14.75) - 7.4) > 7.1)[..., None], o)
    t += H.neon(np.abs(g), V['top'], .5) * .8
    al = np.clip(np.maximum(inn * 1., t.max(2) * 1.2), 0, 1)
    al = np.where(al < .02, 0, al)
    out('RQRDP', np.where(inn[..., None], o + t, t / np.maximum(al, .01)[..., None]), al)


def plate(name, lit):
    w, h = 172, 20; d = rr(w, h, 2.5, 4); inn = d < 0
    o = steel(w, h, 'OMETLC43', 1.3) * ((.30 if lit else .13) + TUBE * np.exp(-np.abs(d) / 6)[..., None] * (1.3 if lit else .35)) + (TUBE * .16 if lit else 0)
    t = H.neon(np.abs(d), V['tube'], .8) * (1. if lit else .42) * np.clip((2.5 - d) / 2.5, 0, 1)[..., None]
    al = np.clip(np.maximum(inn * 1., t.max(2)), 0, 1)
    out(name, np.where(inn[..., None], o + t, t / np.maximum(al, .01)[..., None]), al)


def knob():
    w = 64; y, x = np.mgrid[0:w * S, 0:w * S].astype(np.float32) / S - w / 2; r = np.hypot(x, y); a = np.arctan2(y, x)
    ridge = .75 + .25 * np.cos(a * 28)
    body = np.where(r < 18, .42 - (x + y) / 110, np.where(r < 24, (.34 - (x + y) / 130) * ridge, 0))
    o = steel(w, w) * .25 + body[..., None] * np.array((.62, .58, .78), np.float32)
    t = H.neon(np.abs(r - 28), V['tube'], 1.1); m = H.neon(np.where(y < 0, np.hypot(np.abs(x), np.maximum(0, np.maximum(-16 - y, y + 6))), 99.), (1., .5, .9), .9)
    inn = r < 24.5; al = np.clip(np.maximum(inn * 1., t.max(2) * 1.2 * np.clip((32 - r) / 3, 0, 1)), 0, 1)
    rgb = np.where(inn[..., None], o + m, t / np.maximum(al, .01)[..., None])
    im = Image.fromarray((np.clip(np.dstack([rgb, al]), 0, 1) * 255).astype(np.uint8)).resize((192, 192), Image.LANCZOS)
    for i in range(24): im.rotate(-15 * i, Image.BICUBIC).save(os.path.join(OUT, 'RQRDK%02d.png' % i))


def song():
    f = os.path.join(H.MOD, 'music', 'RSQASRM.ogg')
    a = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', '22050', '-f', 's16le', '-'], stdout=subprocess.PIPE, check=True).stdout, np.int16).astype(np.float32)
    n = int(22050 * 3 / 35.); k = len(a) // n; e = np.sqrt((a[:k * n].reshape(k, n) ** 2).mean(1)); e = np.clip((e / np.percentile(e, 97)) ** 1.3, 0, 1)
    open(os.path.join(H.MOD, 'zscript', 'rsqas', 'RSQASRM.txt'), 'w').write(''.join('%d' % round(v * 9) for v in e)); print('song', len(a) / 22050., 's', k)


panel(); plate('RQRDS', False); plate('RQRDL', True); knob(); song()
