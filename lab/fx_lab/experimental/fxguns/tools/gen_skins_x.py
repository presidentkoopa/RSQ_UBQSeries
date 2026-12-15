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

# the tier ladder's colours (RSQ Monsters / FXLab Enemies TIERRGB): green 2, blue 3, purple 4, red 10
BANDS = {'green': (0x50, 0xFF, 0x50), 'blue': (0x5A, 0x8C, 0xFF), 'purple': (0xC0, 0x60, 0xFF), 'red': (0xFF, 0x3C, 0x32)}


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
    for b in BANDS:
        os.makedirs(os.path.join(OUTM, 'band', b), exist_ok=True)
        for f in os.listdir(os.path.join(OUTM, 'band', b)):
            os.remove(os.path.join(OUTM, 'band', b, f))
    for f in sorted(gold_src):
        g = Image.open(os.path.join(OUTM, 'gold', f))
        for b in BANDS:
            G.save_png(band_skin(g, b), os.path.join(OUTM, 'band', b, f), 0)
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
    add += ['// ---- EXPERIMENTAL: the tier ladder bands (Rarity Colours, Kill Streak, Low Ammo) ----', '']
    for b, c in BANDS.items():
        tint = 'vec3(%.3f, %.3f, %.3f)' % tuple(v / 255.0 for v in c)
        for f in sorted(gold_src):
            add += ['HardwareShader "models/rsqfxg/band/%s/%s"' % (b, f), '{',
                    '\tShader "shaders/rsqfxg/RS_GoldShimmer.fp"', '\tSpeed 1.0',
                    '\tDefine "RS_GOLD_MIX" = "0.55"', '\tDefine "RS_GOLD_TINT" = "%s"' % tint, '}', '']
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
