#!/usr/bin/env python3
"""TOOL ONLY. THE TRAINING HALL'S LOOK (owner 2026-12-24 16:59: "look at the break room for RSQ ArcadeSystems, and get inspired to completely remake the training hall. it needs it.").

What the break room has and the hall had not: black walls lit from their feet by a tube, a ceiling that is not there, light laid in the floor.
The surfaces are the break room's own (tools/arcade/hallart.py, OTEX underneath), taken to each room's colour. Nothing is drawn here (his word, 17:35: "no invented art or sound, take from the repo"): the signs are in the owner's arcade font and the title screen's letters, the pictures the mods' own (showroom.py sets their models up). gen_classroom.py runs it."""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SRC = os.path.join(HUB, 'ArcadeSystems', 'graphics', 'rsqas', 'hall'); OUT = os.path.join(HUB, 'Controls', 'graphics', 'rsqct', 'hall'); LET = os.path.join(HUB, 'ArcadeSystems')
HIGH = 400
# a colour of RSQ Monsters' ladder as a neon tube: at the foot of the wall, at its top
TUBE = {'COMMON': (.78, .88, 1.), 'GREEN': (.22, 1., .28), 'BLUE': (.16, .46, 1.), 'PURPLE': (.70, .26, 1.), 'CYAN': (.16, .95, 1.), 'BROWN': (1., .50, .12), 'YELLOW': (1., .80, .10), 'FIREBLU': (1., .20, .14),
        'GRAY': (.50, .68, .95), 'RED': (1., .10, .08), 'ABYSS': (.46, .16, 1.), 'BLACK': (.62, .56, .80), 'WHITE': (1., .96, .90)}
TOP = {'FIREBLU': (.20, .40, 1.)}
N = {c: i + 1 for i, c in enumerate(('COMMON', 'GREEN', 'BLUE', 'PURPLE', 'CYAN', 'BROWN', 'YELLOW', 'FIREBLU', 'GRAY', 'RED', 'ABYSS', 'BLACK', 'WHITE'))}
DEFS = []
WHITE = (1., 1., 1.)

def load(n): return np.asarray(Image.open(os.path.join(SRC, n + '.png')).convert('RGB')).astype(np.float32) / 255
def to(a, col):
    """what is lit there, in another colour: how bright it is stays, and how white-hot"""
    v = a.max(2, keepdims=True); w = (a.min(2, keepdims=True) / np.maximum(v, 1e-3)); w = np.clip((w - .30) / .70, 0, 1)
    return v * (w + (1 - w) * np.array(col, np.float32))
def save(name, a, w, h, colours=160):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).quantize(colours, dither=Image.Dither.NONE)
    im.save(os.path.join(OUT, name + '.png'))
    DEFS.append('Texture "%s", %d, %d { XScale %.5f YScale %.5f WorldPanning Patch "graphics/rsqct/hall/%s.png", 0, 0 }' % (name.replace('RQZ', 'RQY', 1), a.shape[1], a.shape[0], a.shape[1] / w, a.shape[0] / h, name))
def fit(a, w, h): return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(np.float32) / 255

def surfaces():
    low, up, lip, comb, post = (load(n) for n in ('RQHWL', 'RQHWU', 'RQHWS', 'RQHWF00', 'RQHVP')); tun = [load('RQHVW%d' % i) for i in range(3)]; k = 256 / 96.
    combs = [load('RQHVF%02d' % i) for i in range(12)]; plate = load('RQHWT'); ringed = load('RQHVR')
    for c, n in N.items():
        foot, top = TUBE[c], TOP.get(c, TUBE[c]); H = int(HIGH * k)
        a = np.zeros((H, 256, 3), np.float32)                                                        # a whole wall, floor to the dark: its upper panels, the tube at 104, its lower panels
        y98 = H - int(98 * k); y114 = H - int(114 * k)
        a[y98:] = fit(to(low, foot), 256, H - y98); a[y114:y98] = fit(to(np.concatenate([lip, lip], 1), top), 256, y98 - y114)
        h2 = int(110 * k); a[y114 - h2:y114] = fit(to(up, top), 256, h2)[::1]
        for y in range(y114 - h2): a[y] = np.array(top, np.float32) * .5 * math.exp(-(y114 - h2 - y) / (7 * k))   # over the last tube, up into nothing
        save('RQZ%02dA' % n, a, 96, HIGH, 200)
        for q, c0 in enumerate(combs): save('RQZ%02dF%02d' % (n, q), to(c0, foot) * .9, 128, 64, 48)
        for i in range(3): save('RQZ%02dW%d' % (n, i), to(tun[i], foot), 96, 132)
        # one platform of SQUAD TACTICS' floor (owner 2026-12-25 15:02: "a floor comprised of tiny individual platforms, so the whole arena can reconfigure"): its side, lit along its edges, and its top
        if c == 'BROWN':
            t = fit(to(low, foot), 256, 512) * 1.6; e = fit(to(lip, top), 256, 40); po = fit(to(post, top), 12, 512); t[:40] = np.maximum(t[:40], e); t[:, :12] = np.maximum(t[:, :12], po); t[:, -12:] = np.maximum(t[:, -12:], po); save('RQZ%02dK' % n, t, 64, 128)
            q = fit(to(combs[4], foot), 256, 256) * .9; r = fit(to(post, top), 12, 256); q[:, :12] = np.maximum(q[:, :12], r); q[:, -12:] = np.maximum(q[:, -12:], r); r = r.transpose(1, 0, 2); q[:12] = np.maximum(q[:12], r); q[-12:] = np.maximum(q[-12:], r); save('RQZ%02dQ' % n, q, 64, 64)
        save('RQZ%02dS' % n, to(lip, foot), 32, 16); save('RQZ%02dP' % n, to(post, foot), 10, 160)
        # a door: the break room's arch of light on its dark plate. Where somebody stands: its ring of light, on the honeycomb
        d = np.concatenate([plate] * 2, 1); d = fit(np.concatenate([d] * 2, 0), 512, 512) * .8; arch = fit(to(ringed, foot), 512, 512); save('RQZ%02dD' % n, np.maximum(d, arch), 128, 128, 96)
        g = np.tile(to(combs[4], foot), (3, 2, 1))[:384, :384] * .55; r = np.asarray(Image.open(os.path.join(SRC, 'RQHSTZ.png')).convert('RGBA').resize((384, 384), Image.LANCZOS)).astype(np.float32) / 255; save('RQZ%02dO' % n, np.maximum(g, to(r[..., :3], foot) * r[..., 3:]), 128, 128, 96)
    save('RQZBLK', np.zeros((8, 8, 3), np.float32), 8, 8, 2)

FONT = os.path.join(HUB, 'design', 'fonts', 'dodonpachi', 'dodonpachi.otf')          # DoDonPachi by Patrick H. Lauke (CC BY 3.0), the owner's pick for the arcade letters (2026-12-24 18:24)
INK = {'YELLOW': (1., .80, .14), 'BROWN': (1., .56, .16), 'RED': (1., .24, .18), 'FIREBLU': (1., .30, .20), 'GREEN': (.30, 1., .34), 'CYAN': (.24, .92, 1.), 'BLUE': (.30, .62, 1.), 'PURPLE': (.80, .42, 1.),
       'ABYSS': (.62, .36, 1.), 'WHITE': (1., 1., 1.), 'COMMON': (1., 1., 1.), 'GRAY': (.86, .92, 1.), 'BLACK': (.80, .76, .96), 'GOLD': (1., .78, .12)}
SHADED = {}                        # sprite -> its shader (GLDEFS.txt)
def sprite(name, a, h, w, shader):
    k = max(a.height / h, a.width / w if w else 0); a.save(os.path.join(OUT, name + '.png')); SHADED[name] = shader
    DEFS.append('Sprite "%s", %d, %d { XScale %.4f YScale %.4f Offset %d, %d Patch "graphics/rsqct/hall/%s.png", 0, 0 }' % (name, a.width, a.height, k, k, a.width // 2, a.height // 2, name))
def dots(text, px=6):
    """a line of the arcade letters, px pixels a dot: where they are"""
    f = ImageFont.truetype(FONT, 8 * px); im = Image.new('L', (8 * px * (len(text) + 1), 10 * px)); ImageDraw.Draw(im).text((0, 0), text, font=f, fill=255); im = im.point(lambda v: 255 if v > 127 else 0); return im.crop(im.getbbox())
def word(text, colour, h, name, w=0):
    """a sign in the arcade letters, h units high (w: no wider): flat colour, a dark edge and shadow; the shader moves the light through it"""
    if colour.startswith('THIN'): return thin(text, h, name, w)
    m = dots(text); W, H = m.width + 14, m.height + 14; e = Image.new('L', (W, H)); e.paste(m, (4, 4)); edge = e.filter(ImageFilter.MaxFilter(7)); sh = Image.new('L', (W, H)); sh.paste(edge, (5, 5))
    a = Image.new('RGBA', (W, H)); a.paste((6, 4, 14, 255), (0, 0), sh); a.paste((14, 8, 24, 255), (0, 0), edge); a.paste(tuple(int(255 * q) for q in INK[colour]) + (255,), (0, 0), e); sprite(name, a, h * H / m.height, w, 'letters')
def thin(text, h, name, w=0):
    """a line in the title screen's thin letters (ArcadeSystems RQTBnnn, its own two colours: white, then the light blue), with the light they throw round them"""
    P = 40; adv = 42; ims = [None if c == ' ' else Image.open(os.path.join(LET, 'graphics', 'rsqas', 'RQTB%03d.png' % ord(c))).convert('RGBA').getchannel('A') for c in text]; H = max(i.height for i in ims if i)
    m = Image.new('L', (adv * len(text) + 2 * P, H + 2 * P))
    for i, q in enumerate(ims):
        if q: m.paste(q, (P + i * adv, P + H - q.height if q.height > H // 2 else P))
    x = np.asarray(m).astype(np.float32) / 255; f = lambda r: np.asarray(m.filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255
    halo = np.clip(f(4) * 1.1 + f(11) * 1.5 + f(22) * 1.2, 0, 1) * (1 - x); al = np.clip(x + halo * .85, 0, 1); hc, cc = np.array((.52, .40, 1.)), np.array((1., 1., 1.))
    rgb = (x[..., None] * cc + halo[..., None] * (hc * (1 - .35 * halo[..., None]) + .35 * halo[..., None])) / np.maximum((x + halo)[..., None], 1e-3)
    a = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8), 'RGBA'); sprite(name, a, h * a.height / H, w * a.width / (a.width - 2 * P) if w else 0, 'glow')
def picture(name, src, w, crop=None, size=768):
    """a picture out of the repo on a wall: a render or a sheet a mod has already"""
    im = Image.open(os.path.join(HUB, src)).convert('RGB')
    if crop: im = im.crop(crop)
    if max(im.size) > size: im.thumbnail((size, size), Image.LANCZOS)
    im.save(os.path.join(OUT, name + '.jpg'), quality=88)
    DEFS.append('Texture "%s", %d, %d { XScale %.5f YScale %.5f WorldPanning Patch "graphics/rsqct/hall/%s.jpg", 0, 0 }' % (name.replace('RQZ', 'RQY', 1), im.width, im.height, im.width / w, im.width / w, name))
    return w * im.height / im.width
def main(signs, pictures):
    """signs: (sprite, words, colour, height, most width); pictures: (name, file, width, crop)"""
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT): os.remove(os.path.join(OUT, f))
    del DEFS[:]; surfaces()
    g = Image.open(os.path.join(HUB, 'ArcadeSystems', 'models', 'rsqas', 'crane_glass.png')).convert('RGBA'); g.save(os.path.join(OUT, 'RQZGLS.png')); DEFS.append('Texture "RQYGLS", %d, %d { XScale %.4f YScale %.4f WorldPanning Patch "graphics/rsqct/hall/RQZGLS.png", 0, 0 }' % (g.width, g.height, g.width / 96., g.height / 112.))
    for t in signs: word(t[1], t[2], t[3], t[0], t[4])
    for t in pictures: picture(*t)
    open(os.path.join(HUB, 'Controls', 'TEXTURES.txt'), 'w').write("// Written by tools/classroom/neon.py: the training hall's surfaces, signs and pictures, at their size in the map. All of it is out of this repo.\n" + '\n'.join(DEFS) + '\n')
    open(os.path.join(HUB, 'Controls', 'ANIMDEFS.txt'), 'w').write("// Written by tools/classroom/neon.py: the honeycomb in the floors, as the break room's halls have it\n" + ''.join('Texture Optional RQY%02dF00\n' % n + ''.join('\tPic RQY%02dF%02d Tics 4\n' % (n, i) for i in range(1, 12)) + '\tPic RQY%02dF00 Tics 4\n' % n for n in N.values()))
    open(os.path.join(HUB, 'Controls', 'GLDEFS.txt'), 'w').write('// Written by tools/classroom/neon.py: the signs\' moving light\n' + ''.join('HardwareShader Sprite "%s" { Shader "shaders/rsqct/%s.fp" }\n' % t for t in SHADED.items()))
    print(len(DEFS), 'pictures,', sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) >> 10, 'KB')
