#!/usr/bin/env python3
"""RSQ FX Lab: Guns EXPERIMENTAL -- every skin copy the experimental build swaps onto BD22 VR Reloaded's guns.

Runs tools/gen_skins.py first (the shipped pack's heat skins for the Minigun and Plasma Gun, the gold skins, GLDEFS and
the gun table), then adds, reading the same BD22 VR Reloaded pk3 (never changing it):
  models/rsqfxg/heat/hNN_mask.png, hNN1-4.png   HEAT ON EVERY GUN: a heat set for every other gun skin. The mask is
        drawn from the gun's own md3 like the shipped two, with no hand-picked parts: the muzzle end is the end of the
        model's long (x) axis with the smaller cross-section (a barrel is thinner than a stock), and the front 55% of the
        model heats, R = 0 at the start of that zone .. 1 at the muzzle. Skins are capped at 512 pixels.
  models/rsqfxg/band/<band>/gNN.png             the gold skins re-ramped into the tier ladder's colours (green, blue,
        purple, red: RSQ Monsters' TIERRGB). Same pixels, other ramp: no new art. RS_GoldShimmer.fp with its tint set
        to the band's colour runs on each.
  GLDEFS.txt                                     the shipped blocks plus the new ones
  zscript/rsqfxg_table.zs                        Heat[] now names a set for every gun that has a mesh skin
Usage: python3 tools/gen_skins_x.py [BD22_VR-Reloaded.pk3]
"""
import io, os, sys, zipfile, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.normpath(os.path.join(HERE, '..'))
sys.path.insert(0, HERE)
import gen_skins as G  # noqa: E402

BDVR = sys.argv[1] if len(sys.argv) > 1 else G.BDVR
OUTM = G.OUTM

# COLOURS (owner 2026-12-15 06:45: legendary colours are reserved, every colour keeps one meaning)
#   reserved for legendaries: LegenDoom's bands and the gold skin (green, blue, purple, orange, gold): nothing here uses them
#   red      ammo running out and the empty glitch      RSQ Monsters' red tier colour, the series' danger red
#   cyan     a head shot                                 RS Score's crit cyan, Score/TEXTCOLO.txt:84 (#40E0F0)
#   white    a Gun Bonsai level-up sweep                 (gold would be a legendary's colour)
#   ice      a Score life (+1UP)                         RS Score's own +1UP flash, Score/zscript/rsscore/handler.zs:1115 (C0 E0 FF)
BANDS = {'red': (0xFF, 0x3C, 0x32),     # the empty glitch
         # a legendary's LegenDoom rarity (owner 2026-12-15 08:44): Common, Uncommon, Rare, Epic
         'green': (0x50, 0xFF, 0x50), 'blue': (0x5A, 0x8C, 0xFF), 'purple': (0xC0, 0x60, 0xFF), 'orange': (0xFF, 0x8C, 0x1E)}
CYAN = (0x40, 0xE0, 0xF0)
LIFE = (0xC0, 0xE0, 0xFF)
WHITE = (0xFF, 0xFF, 0xFF)
AMMO_T = (0.18, 0.34, 0.50, 0.66, 0.82)     # Ammo Red: the five steps from half a magazine to its last round
EV = 256                                     # event and ammo skins are capped at this (small, swapped for a few tics)


def ramp(c, n=8):
    """n steps from near black through the band colour to near white, like GOLD8's shape"""
    c = np.array(c, np.float32) / 255.0
    out = []
    for i in range(n):
        t = i / (n - 1)
        if t < 0.72:
            k = t / 0.72
            col = c * (0.12 + 0.88 * k)
        else:
            k = (t - 0.72) / 0.28
            col = c + (np.ones(3) - c) * (0.75 * k)
        out.append(tuple(int(round(v * 255)) for v in np.clip(col, 0, 1)))
    return out


def band_skin(gold_png, band):
    """the gold skin's 8-step ramp mapped onto the band's ramp, pixel for pixel"""
    a = np.asarray(gold_png.convert('RGB'), np.int32)
    src = np.array(G.GOLD8, np.int32)
    dst = np.array(ramp(BANDS[band]), np.uint8)
    d = ((a[:, :, None, :] - src[None, None, :, :]) ** 2).sum(-1)
    return Image.fromarray(dst[d.argmin(-1)], 'RGB')


def muzzle_mask(surfs, size=256):
    xs = np.array([v[0] for s in surfs for v in s[3]])
    yz = np.array([(v[1], v[2]) for s in surfs for v in s[3]])
    lo, hi = xs.min(), xs.max()
    span = max(hi - lo, 1e-3)

    def cross(sel):
        p = yz[sel]
        if len(p) < 3:
            return 1e9
        return float(np.ptp(p[:, 0]) * np.ptp(p[:, 1]) + 1e-3)
    # the muzzle: the end whose last 12% has the smaller cross-section
    plus = cross(xs > hi - 0.12 * span) <= cross(xs < lo + 0.12 * span)
    R = Image.new('L', (size, size), 0)
    Gm = Image.new('L', (size, size), 0)
    dr, dg = ImageDraw.Draw(R), ImageDraw.Draw(Gm)
    for name, tris, st, xyz in surfs:
        for t in tris:
            cx = sum(xyz[i][0] for i in t) / 3.0
            u = (cx - lo) / span if plus else (hi - cx) / span      # 0 at the breech end .. 1 at the muzzle end
            if u < 0.45:
                continue
            poly = [((st[i][0] % 1.0) * size, (st[i][1] % 1.0) * size) for i in t]
            dr.polygon(poly, fill=int(255 * min(1.0, (u - 0.45) / 0.55)))
            dg.polygon(poly, fill=255)
    R = R.filter(ImageFilter.MaxFilter(5))
    Gm = Gm.filter(ImageFilter.MaxFilter(5))
    return Image.merge('RGB', (R, Gm, Image.new('L', (size, size), 0)))


def axis_map(surfs, size=256):
    """R: where each triangle sits along the gun's long axis, 0 at the breech end .. 255 at the muzzle; G: covered"""
    xs = np.array([v[0] for s in surfs for v in s[3]])
    yz = np.array([(v[1], v[2]) for s in surfs for v in s[3]])
    lo, hi = xs.min(), xs.max()
    span = max(hi - lo, 1e-3)

    def cross(sel):
        p = yz[sel]
        if len(p) < 3:
            return 1e9
        return float(np.ptp(p[:, 0]) * np.ptp(p[:, 1]) + 1e-3)
    plus = cross(xs > hi - 0.12 * span) <= cross(xs < lo + 0.12 * span)
    R = Image.new('L', (size, size), 0)
    Gm = Image.new('L', (size, size), 0)
    dr, dg = ImageDraw.Draw(R), ImageDraw.Draw(Gm)
    for name, tris, st, xyz in surfs:
        for t in tris:
            cx = sum(xyz[i][0] for i in t) / 3.0
            u = (cx - lo) / span if plus else (hi - cx) / span
            poly = [((st[i][0] % 1.0) * size, (st[i][1] % 1.0) * size) for i in t]
            dr.polygon(poly, fill=int(255 * min(1.0, max(0.0, u))))
            dg.polygon(poly, fill=255)
    return R.filter(ImageFilter.MaxFilter(5)), Gm.filter(ImageFilter.MaxFilter(5))


def tinted(base, col, t, lift=0.0):
    """the skin pulled toward `col` by t, keeping its own light and dark (the colour's ramp indexed by the skin's light)"""
    a = np.asarray(base.convert('RGB'), np.float32)
    lum = (a @ np.array([0.299, 0.587, 0.114], np.float32)) / 255.0
    lum = np.clip(lum * (1.0 - lift) + lift, 0, 0.9999)
    rp = np.array(ramp(col), np.float32)
    tgt = rp[(lum * len(rp)).astype(int)]
    return Image.fromarray(np.clip(a * (1 - t) + tgt * t, 0, 255).astype(np.uint8), 'RGB')


def reddened(base, t):
    """Ammo Red: the skin's own colour drains as red comes in, so it reads red, never orange (orange is heat's and a
    legendary's): grey by 2t (all grey by mid ramp), then red scaled by the skin's own light, mixed by t"""
    a = np.asarray(base.convert('RGB'), np.float32)
    lum = (a @ np.array([0.299, 0.587, 0.114], np.float32))[..., None]
    g = min(1.0, 2.0 * t)                                   # the colour is gone by mid ramp
    d = a * (1 - g) + lum * g
    red = np.clip(lum * np.array([1.25, 0.22, 0.18], np.float32), 0, 255)
    return Image.fromarray(np.clip(d * (1 - t) + red * t, 0, 255).astype(np.uint8), 'RGB')


def sweep(base, R, Gm, c, width=0.14):
    """one frame of the level-up sweep: a white band across the gun at `c` along its axis (0 breech .. 1 muzzle)"""
    a = np.asarray(base.convert('RGB'), np.float32)
    u = np.asarray(R.resize(base.size, Image.NEAREST), np.float32) / 255.0
    g = np.asarray(Gm.resize(base.size, Image.NEAREST), np.float32) / 255.0
    k = np.clip(1.0 - np.abs(u - c) / width, 0, 1) * (g > 0.5)
    k = np.floor(k * 3.0) / 3.0                              # three hard steps, pixel style (lab/fx_lab/STYLE.md)
    out = a + (255.0 - a) * (0.85 * k)[..., None]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGB')


def cap(img, n=512):
    if max(img.size) <= n:
        return img
    s = n / max(img.size)
    return img.resize((max(1, int(img.size[0] * s)), max(1, int(img.size[1] * s))), Image.BOX)


def main():
    subprocess.check_call([sys.executable, '-I', os.path.join(HERE, 'gen_skins.py'), BDVR])
    z = zipfile.ZipFile(BDVR)
    lower = {n.lower(): n for n in z.namelist()}
    # skin -> md3 of the same model-0 slot, from every MODELDEF block
    skin_md3 = {}
    for n in z.namelist():
        if os.path.basename(n).upper().startswith('MODELDEF'):
            for cls, path, models, skins, frames in G.parse_modeldef(z.read(n).decode('latin1')):
                if 0 in skins and 0 in models:
                    pre = path.rstrip('/') + '/' if path else ''
                    skin_md3.setdefault((pre + skins[0]).lower(), (pre + models[0]).lower())
    # gold file -> its source skin (the comment above each gold block in the shipped GLDEFS)
    gl = open(os.path.join(GUNS, 'GLDEFS.txt')).read().splitlines()
    gold_src = {}
    for i, line in enumerate(gl):
        if line.startswith('HardwareShader "models/rsqfxg/gold/') and i > 0 and gl[i - 1].startswith('// '):
            gold_src[line.split('/')[-1].rstrip('"')] = gl[i - 1][3:].strip().lower()
    # BAND SKINS
    import shutil
    if os.path.isdir(os.path.join(OUTM, 'band')):
        shutil.rmtree(os.path.join(OUTM, 'band'))
    for d in ('ammo', 'event'):
        if os.path.isdir(os.path.join(OUTM, d)):
            shutil.rmtree(os.path.join(OUTM, d))
        os.makedirs(os.path.join(OUTM, d))
    for b in BANDS:
        os.makedirs(os.path.join(OUTM, 'band', b), exist_ok=True)
    for f in sorted(gold_src):
        g = Image.open(os.path.join(OUTM, 'gold', f))
        for b in BANDS:
            G.save_png(band_skin(g, b), os.path.join(OUTM, 'band', b, f), 0)
    # AMMO RED, THE EVENT BEATS: per gold-capable skin (the same guns the gold and the empty glitch reach)
    swept = 0
    for f, skin in sorted(gold_src.items()):
        if skin not in lower:
            continue
        k = f[1:3]
        base = cap(Image.open(io.BytesIO(z.read(lower[skin]))).convert('RGB'), EV)
        for i, t in enumerate(AMMO_T):
            # owner 2026-12-15 07:51: the red tint read as rust and blood; the gun keeps its own colours and
            # the lab glitch RS_Glitch.fp (GLDEFS below) brings the living red neon glitch, stronger each step
            G.save_png(base, os.path.join(OUTM, 'ammo', 'a%s%d.png' % (k, i + 1)))
        G.save_png(tinted(base, CYAN, 0.78, 0.35), os.path.join(OUTM, 'event', 'c%s1.png' % k))
        G.save_png(tinted(base, CYAN, 0.42, 0.2), os.path.join(OUTM, 'event', 'c%s2.png' % k))
        G.save_png(tinted(base, LIFE, 0.80, 0.35), os.path.join(OUTM, 'event', 'l%s1.png' % k))
        G.save_png(tinted(base, LIFE, 0.45, 0.2), os.path.join(OUTM, 'event', 'l%s2.png' % k))
        R = Gm = None
        mdl = skin_md3.get(skin)
        if mdl and mdl in lower and mdl.endswith('.md3'):
            try:
                R, Gm = axis_map(G.md3(z.read(lower[mdl])), EV)
            except Exception as ex:
                print('  sweep: no axis for', skin, ex)
        for i, c in enumerate((0.92, 0.66, 0.40, 0.14)):    # muzzle to stock, one frame every 2 tics
            if R is not None:
                img = sweep(base, R, Gm, c)
            else:                                           # no mesh this reader takes: a white pulse instead
                img = tinted(base, WHITE, (0.7, 0.5, 0.3, 0.15)[i], 0.3)
            G.save_png(img, os.path.join(OUTM, 'event', 's%s%d.png' % (k, i + 1)))
        swept += R is not None
    print('ammo/event skins for %d guns (%d with a mesh sweep)' % (len(gold_src), swept))

    # HEAT ON EVERY GUN: one set per gold-capable skin not already hand-made (mg, pl)
    hand = {h[0].lower(): k for k, h in G.HEAT.items()}
    heat_key = {}
    made = []
    for f, skin in sorted(gold_src.items()):
        if skin in hand:
            heat_key[f] = hand[skin]
            continue
        mdl = skin_md3.get(skin)
        if not mdl or mdl not in lower or not mdl.endswith('.md3') or skin not in lower:
            continue
        try:
            surfs = G.md3(z.read(lower[mdl]))
            mask = muzzle_mask(surfs)
        except Exception as ex:   # a mesh this reader cannot take: that gun keeps no heat set
            print('  skip', skin, ex)
            continue
        k = 'h' + f[1:3]
        mask.save(os.path.join(OUTM, 'heat', k + '_mask.png'))
        base = cap(Image.open(io.BytesIO(z.read(lower[skin]))).convert('RGB'))
        for lv in range(1, 5):
            G.save_png(G.heat_skin(base, mask, lv / 4.0), os.path.join(OUTM, 'heat', '%s%d.png' % (k, lv)))
        heat_key[f] = k
        made.append(k)
    # GLDEFS: the shipped blocks, then the new heat sets and the band skins
    add = ['', '// ---- EXPERIMENTAL (tools/gen_skins_x.py): Heat on Every Gun ----', '']
    for k in made:
        for lv in range(1, 5):
            add += ['HardwareShader "models/rsqfxg/heat/%s%d.png"' % (k, lv), '{',
                    '\tShader "shaders/rsqfxg/RS_Overheat.fp"', '\tSpeed 1.0',
                    '\tTexture "RSHeatMask" "models/rsqfxg/heat/%s_mask.png"' % k,
                    '\tDefine "RS_HEAT_LEVEL" = "%.2f"' % (lv / 4.0), '}', '']
    add += ['// ---- the empty glitch (red) and the legendary rarity colours (green, blue, purple, orange) ----', '']
    for b, c in BANDS.items():
        tint = 'vec3(%.3f, %.3f, %.3f)' % tuple(v / 255.0 for v in c)
        for f in sorted(gold_src):
            add += ['HardwareShader "models/rsqfxg/band/%s/%s"' % (b, f), '{',
                    '\tShader "shaders/rsqfxg/RS_GoldShimmer.fp"', '\tSpeed 1.0',
                    '\tDefine "RS_GOLD_MIX" = "0.55"', '\tDefine "RS_GOLD_TINT" = "%s"' % tint, '}', '']
    # Ammo Red: the lab's glitch (lab/model_looks RS_Glitch.fp, unchanged) in two reds, stronger each step
    RATE, AMT = (5.0, 7.0, 9.0, 12.0, 15.0), (0.15, 0.22, 0.30, 0.40, 0.50)
    add += ['// ---- EXPERIMENTAL: Ammo Red, the lab glitch (lab/model_looks RS_Glitch.fp) in two reds, stronger each step ----', '']
    for f in sorted(os.listdir(os.path.join(OUTM, 'ammo'))):
        n = int(f[-5]) - 1
        add += ['HardwareShader "models/rsqfxg/ammo/%s"' % f, '{', '\tShader "shaders/rsqfxg/RS_Glitch.fp"', '\tSpeed 1.0',
                '\tDefine "RS_GLITCH_RATE" = "%.1f"' % RATE[n], '\tDefine "RS_GLITCH_AMOUNT" = "%.2f"' % AMT[n],
                '\tDefine "RS_GLITCH_COLOR_A" = "vec3(1.0, 0.08, 0.12)"', '\tDefine "RS_GLITCH_COLOR_B" = "vec3(1.0, 0.42, 0.30)"', '}', '']
    # the event beats glow: a white brightmap, so a pulse reads in a dark room
    Image.new('L', (8, 8), 255).save(os.path.join(OUTM, 'event', 'white8.png'))
    add += ['// ---- EXPERIMENTAL: the event beats (head shot, level-up, life) are fullbright ----', '']
    for f in sorted(os.listdir(os.path.join(OUTM, 'event'))):
        if f != 'white8.png':
            add += ['material texture "models/rsqfxg/event/%s" { brightmap "models/rsqfxg/event/white8.png" }' % f]
    add += ['']
    with open(os.path.join(GUNS, 'GLDEFS.txt'), 'a') as fh:
        fh.write('\n'.join(add) + '\n')
    # the table: Heat[] gets the new set for every gun whose gold skin has one
    tp = os.path.join(GUNS, 'zscript', 'rsqfxg_table.zs')
    t = open(tp).read().splitlines()
    gi = next(i for i, l in enumerate(t) if 'static const string Gold[]' in l)
    hi = next(i for i, l in enumerate(t) if 'static const string Heat[]' in l)
    gold = [s.strip().strip('"') for s in t[gi].split('{', 1)[1].rsplit('}', 1)[0].split(',')]
    heat = [s.strip().strip('"') for s in t[hi].split('{', 1)[1].rsplit('}', 1)[0].split(',')]
    heat = [h if h else heat_key.get(g, '') for h, g in zip(heat, gold)]
    t[hi] = '\tstatic const string Heat[] = { %s };' % ', '.join('"%s"' % h for h in heat)
    t.insert(1, '// EXPERIMENTAL: Heat[] also names the generated sets (hNN) of tools/gen_skins_x.py.')
    open(tp, 'w').write('\n'.join(t) + '\n')
    print('experimental: %d new heat sets, %d band skins (%d bands), %d of %d guns heat' % (
        len(made), len(gold_src) * len(BANDS), len(BANDS), sum(1 for h in heat if h), len(heat)))


if __name__ == '__main__':
    main()
