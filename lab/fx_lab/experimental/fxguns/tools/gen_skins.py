#!/usr/bin/env python3
"""RSQ FX Lab: Guns -- the model skins the pack swaps onto BD22 VR Reloaded's guns, its GLDEFS and the gun table.

Reads BD22 VR Reloaded's built pk3 (never changes it) and writes, inside lab/fx_lab/guns/:
  models/rsqfxg/heat/mg_mask.png, pl_mask.png   the Overheat shader's heat masks in each gun's own UV layout, drawn
        from the md3 itself: every triangle of the parts that heat (the Minigun's "Pipe" surface and the body in front
        of the grip; the Plasma Gun's frame in front of its battery) painted with R = 0 at the breech .. 1 at the
        muzzle (the model's +X end), G = 1. Grown by 2 pixels so no UV seam shows.
  models/rsqfxg/heat/mg1-4.png, pl1-4.png       the gun's own skin, one copy per heat level, with the heat already
        banded in (4 hard bands toward the muzzle, PSX fire ramp): what shows if material shaders are off. With them
        on, GLDEFS puts RS_Overheat.fp on each copy at RS_HEAT_LEVEL 0.25 / 0.5 / 0.75 / 1.0.
  models/rsqfxg/gold/<n>.png                    each legendary-capable gun's skin as 256-pixel gold pixel art (its
        brightness quantized to an 8-step gold ramp); GLDEFS puts RS_GoldShimmer.fp on each.
  GLDEFS.txt                                    the HardwareShader blocks for all of the above
  zscript/rsqfxg_table.zs                       per gun class: its heat skin set, its gold skin and the sprite frames
        that draw the gun's own mesh (the only frames a swapped skin may show on: the same class also keys its fist,
        grenade and kick meshes as model 0, which must keep their own skins), and Gun Cards' card sprites (Cards)
Usage: python3 lab/fx_lab/guns/tools/gen_skins.py [BD22_VR-Reloaded.pk3]
"""
import io, os, re, sys, zipfile, struct
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.normpath(os.path.join(HERE, '..'))
BDVR = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/rsq_brutaldoom_reloaded/pk3/1.2_BD22_VR-Reloaded_3.0.6.1.pk3'
OUTM = os.path.join(GUNS, 'models', 'rsqfxg')

# LegenDoom's gun families as BD22 VR Reloaded's rsld lists them (src/zscript/rsld/data.zs RSLD_Data.Family)
FAMILY = """Melee_Attacks Chain_Saw BrutalPistol DualPistols PuristPistol BrutalRevolver Shot_Gun PuristShot_Gun SSG PuristSSG
MiniGun PuristMiniGun Rifle DualRifles PuristRifle Rocket_Launcher PuristRocket_Launcher Plasma_Gun DualPlasmaRifles
PuristPlasma_Gun BIG_FUCKING_GUN PuristBIG_FUCKING_GUN BrutalAxe DSweap Flamethrower2 PuristFlamethrower2 FlameCannon
DualFlameCannon PuristFlameCannon BrutalSMG DualSMG PuristSMG MP40 DualMP40 PuristMP40 AssaultShotgun
PuristAssaultShotgun Revolver PuristRevolver Machinegun MG42 PuristMG42 Sniper PuristSniper GrenadeLauncher
PuristGrenadeLauncher IncendiaryLauncher PuristIncendiaryLauncher Devastator PuristDevastator RailGun PuristRailGun
BFG10k PuristBFG10k NukeLauncher PuristNukeLauncher Unmaker PuristUnmaker HellishMissileLauncher
PuristHellishMissileLauncher""".split()

HEAT = {  # key: (skin, md3, which surfaces heat, the breech x where the heat starts)
    'mg': ('models/bd/minigun/minigun.png', 'models/bd/minigun/minigun.md3', lambda name, x: name == 'Pipe' or x > 45.0, 41.0),
    'pl': ('models/bd/plasma_gun/plasma.png', 'models/bd/plasma_gun/plasma.md3', lambda name, x: x > 30.0, 30.0),
}
FIRE = [(47, 15, 7), (119, 31, 7), (191, 71, 7), (223, 87, 7), (207, 135, 23), (243, 199, 79), (255, 255, 255)]
SHARED = ('/boot/', '/grenade/', '/fist/', 'models/rsq/', 'rsr_clear')
GOLD8 = [(52, 28, 4), (90, 50, 8), (130, 76, 12), (170, 108, 18), (214, 152, 30), (245, 196, 64), (255, 230, 140), (255, 250, 220)]


def parse_modeldef(text):
    """[(class, path, {modelindex: md3}, {skinindex: skin}, [(sprite, frame, modelindex)])]"""
    text = re.sub(r'//[^\n]*', '', text)
    out = []
    for m in re.finditer(r'\bModel\s+(\w+)\s*\{(.*?)\}', text, re.S | re.I):
        cls, body = m.group(1), m.group(2)
        path = ''
        models, skins, frames = {}, {}, []
        for line in body.splitlines():
            t = line.split()
            if not t:
                continue
            k = t[0].lower()
            if k == 'path':
                path = line.split('"')[1]
            elif k == 'model' and len(t) >= 3:
                models[int(t[1])] = line.split('"')[1]
            elif k == 'skin' and len(t) >= 3:
                skins[int(t[1])] = line.split('"')[1]
            elif k == 'frameindex' and len(t) >= 5:
                frames.append((t[1].upper(), t[2].upper(), int(t[3])))
        out.append((cls, path, models, skins, frames))
    return out


def md3(data):
    ident, ver, name, flags, nf, nt, ns, nsk, ofr, ota, osu, oend = struct.unpack('<4si64siiiiiiiii', data[:108])
    o = osu
    surfs = []
    for _ in range(ns):
        _, sname, sflags, snf, nsh, nv, ntri, otri, osh, ost, oxyz, oe = struct.unpack('<4s64siiiiiiiiii', data[o:o + 108])
        tris = [struct.unpack('<iii', data[o + otri + i * 12:o + otri + i * 12 + 12]) for i in range(ntri)]
        st = [struct.unpack('<ff', data[o + ost + i * 8:o + ost + i * 8 + 8]) for i in range(nv)]
        xyz = [tuple(v / 64.0 for v in struct.unpack('<hhhH', data[o + oxyz + i * 8:o + oxyz + i * 8 + 8])[:3]) for i in range(nv)]
        surfs.append((sname.rstrip(b'\0').decode('latin1'), tris, st, xyz))
        o += oe
    return surfs


def heat_mask(surfs, heats, x0, size=256):
    xs = [v[0] for s in surfs for v in s[3]]
    x1 = max(xs)
    R = Image.new('L', (size, size), 0)
    G = Image.new('L', (size, size), 0)
    dr, dg = ImageDraw.Draw(R), ImageDraw.Draw(G)
    for name, tris, st, xyz in surfs:
        for t in tris:
            cx = sum(xyz[i][0] for i in t) / 3.0
            if not heats(name, cx):
                continue
            poly = [((st[i][0] % 1.0) * size, (st[i][1] % 1.0) * size) for i in t]
            r = int(255 * min(1.0, max(0.0, (cx - x0) / (x1 - x0))))
            dr.polygon(poly, fill=r)
            dg.polygon(poly, fill=255)
    # grow by 2 pixels (max filter on both channels), so filtering at UV seams finds the mask
    from PIL import ImageFilter
    R = R.filter(ImageFilter.MaxFilter(5))
    G = G.filter(ImageFilter.MaxFilter(5))
    z = Image.new('L', (size, size), 0)
    return Image.merge('RGB', (R, G, z))


def heat_skin(skin, mask, level):
    """the skin with `level` (0..1) of heat banded in: the hot area creeps from the muzzle (R = 1) back, in 4 hard bands"""
    s = np.asarray(skin.convert('RGB'), np.float32)
    m = np.asarray(mask.resize(skin.size, Image.NEAREST), np.float32) / 255.0
    r, g = m[..., 0], m[..., 1]
    band = np.floor(r * 4.0) / 4.0                      # 0, .25, .5, .75 (1 at the very tip)
    hot = (band >= 1.0 - level) & (g > 0.5)
    temp = np.clip((band - (1.0 - level)) / max(level, 1e-3) * level + 0.25 * level, 0, 1)
    idx = np.clip((temp * (len(FIRE) - 2)).astype(int) + 1, 0, len(FIRE) - 1)
    col = np.array(FIRE, np.float32)[idx]
    amt = np.where(hot, 0.12 + 0.33 * level, 0.0)[..., None]
    lum = (s @ np.array([0.299, 0.587, 0.114], np.float32))[..., None] / 255.0
    out = s * (1 - amt) + col * amt * (0.55 + 0.9 * lum)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGB')


def gold_skin(skin, size=256):
    s = skin.convert('RGB').resize((size, size), Image.BOX)
    a = np.asarray(s, np.float32) / 255.0
    lum = a.max(axis=2) * 0.4 + (a @ np.array([0.299, 0.587, 0.114], np.float32)) * 0.6
    lo, hi = np.percentile(lum, 3), np.percentile(lum, 97)      # each skin's own range, so a pale skin keeps its detail
    lum = np.clip((lum - lo) / max(hi - lo, 0.05), 0, 0.9999) ** 0.9
    idx = (lum * len(GOLD8)).astype(int)
    return Image.fromarray(np.array(GOLD8, np.uint8)[idx], 'RGB')


def save_png(img, path, colors=256):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if img.mode == 'RGB' and colors:
        img = img.quantize(colors, method=Image.MEDIANCUT, dither=Image.NONE)
    img.save(path, optimize=True)


def main():
    z = zipfile.ZipFile(BDVR)
    lower = {n.lower(): n for n in z.namelist()}
    blocks = []
    for n in z.namelist():
        if os.path.basename(n).upper().startswith('MODELDEF'):
            blocks += parse_modeldef(z.read(n).decode('latin1'))
    # Gun Cards' small card: its blocks in this pack (Path models/rsq/gcmc, MODELDEF.rsqgc), in whatever model slot. Its
    # layers belong to the gun in the off hand, so a skin on that gun reaches the card when the two share a slot; the
    # handler reads the slot from the loaded MODELDEF.rsqgc (RSQFXG_Handler.CardsShareSlot), these are the sprites it asks for
    cards = sorted(set(s for cls, path, models, skins, frames in blocks if '/gcmc' in path.lower() for s, f, mi in frames))
    # per class: skin file -> its model-0 frames
    per = {}
    for cls, path, models, skins, frames in blocks:
        skin = skins.get(0)
        if not skin:
            continue
        full = (path.rstrip('/') + '/' + skin).lower() if path else skin.lower()
        d = per.setdefault(cls.lower(), {'name': cls, 'skins': {}})
        d['skins'].setdefault(full, set()).update(s + f for s, f, mi in frames if mi == 0)
    rows = []   # (class, heat key, gold file, frames)
    gold_files = {}
    os.makedirs(os.path.join(OUTM, 'heat'), exist_ok=True)
    os.makedirs(os.path.join(OUTM, 'gold'), exist_ok=True)
    for f in os.listdir(os.path.join(OUTM, 'gold')):
        os.remove(os.path.join(OUTM, 'gold', f))
    fam = set(c.lower() for c in FAMILY) | set('rsq_off_' + c.lower() for c in FAMILY)
    for key, d in sorted(per.items()):
        # the gun's own skin: of the skins that are not a shared body part (BD22's boot, fist and grenade meshes, the
        # series' hands and Gun Cards' card under models/rsq, the clear skin), the one its most frames draw with
        own = {k: v for k, v in d['skins'].items() if not any(x in k for x in SHARED)}
        if not own:
            continue
        skin, fr = max(own.items(), key=lambda kv: len(kv[1]))
        # every other model-0 sprite of the class: a layer showing one of these (not a gun frame) blocks the swap
        other = sorted(set(f[:4] for k, v in d['skins'].items() if k != skin for f in v))
        heat = next((k for k, h in HEAT.items() if h[0] == skin), '')
        gold = ''
        if key in fam and skin in lower and 'rsr_clear' not in skin:
            if skin not in gold_files:
                gold_files[skin] = 'g%02d.png' % len(gold_files)
                save_png(gold_skin(Image.open(io.BytesIO(z.read(lower[skin])))), os.path.join(OUTM, 'gold', gold_files[skin]), 0)
            gold = gold_files[skin]
        if heat or gold:
            rows.append((d['name'], heat, gold, sorted(fr), other))
    # heat skins and masks
    for k, (skin, mdl, heats, x0) in HEAT.items():
        mask = heat_mask(md3(z.read(lower[mdl])), heats, x0)
        mask.save(os.path.join(OUTM, 'heat', k + '_mask.png'), optimize=True)
        base = Image.open(io.BytesIO(z.read(lower[skin])))
        for lv in range(1, 5):
            save_png(heat_skin(base, mask, lv / 4.0), os.path.join(OUTM, 'heat', '%s%d.png' % (k, lv)))
    # GLDEFS
    g = ['// RSQ FX Lab: Guns -- material shaders on the pack\'s own skin copies (generated by tools/gen_skins.py).',
         '// RS_Overheat.fp and RS_GoldShimmer.fp are lab/model_looks/shaders\' own (compile-checked there).', '']
    for k in HEAT:
        for lv in range(1, 5):
            g += ['HardwareShader "models/rsqfxg/heat/%s%d.png"' % (k, lv), '{',
                  '\tShader "shaders/rsqfxg/RS_Overheat.fp"', '\tSpeed 1.0',
                  '\tTexture "RSHeatMask" "models/rsqfxg/heat/%s_mask.png"' % k,
                  '\tDefine "RS_HEAT_LEVEL" = "%.2f"' % (lv / 4.0), '}', '']
    for skin, f in sorted(gold_files.items(), key=lambda kv: kv[1]):
        g += ['// %s' % skin, 'HardwareShader "models/rsqfxg/gold/%s"' % f, '{',
              '\tShader "shaders/rsqfxg/RS_GoldShimmer.fp"', '\tSpeed 1.0', '\tDefine "RS_GOLD_MIX" = "0.55"', '}', '']
    open(os.path.join(GUNS, 'GLDEFS.txt'), 'w').write('\n'.join(g))
    # the table
    zs = ['// RSQ FX Lab: Guns -- GENERATED by tools/gen_skins.py from BD22 VR Reloaded\'s MODELDEFs. Do not edit.',
          '// Per gun class: its heat skin set ("mg" / "pl" -> models/rsqfxg/heat/<set>1-4.png), its gold skin',
          '// (models/rsqfxg/gold/<file>), the sprite frames (SPRITE + frame letter) that draw the gun\'s own mesh and the',
          '// sprites its other model-0 meshes use (fist, boot, grenade, hands, Gun Cards\' card): while any layer the gun',
          '// owns shows one of those, its skin stays its own (an override is per actor and would paint them too).',
          'class RSQFXG_Table', '{']
    zs.append('\tstatic const string Cls[] = { %s };' % ', '.join('"%s"' % r[0] for r in rows))
    zs.append('\tstatic const string Heat[] = { %s };' % ', '.join('"%s"' % r[1] for r in rows))
    zs.append('\tstatic const string Gold[] = { %s };' % ', '.join('"%s"' % r[2] for r in rows))
    zs.append('\tstatic const string Frames[] = {')
    for r in rows:
        zs.append('\t\t"%s",' % ' '.join(r[3]))
    zs[-1] = zs[-1].rstrip(',')
    zs.append('\t};')
    zs.append('\tstatic const string Others[] = {')
    for r in rows:
        zs.append('\t\t"%s",' % ' '.join(r[4]))
    zs[-1] = zs[-1].rstrip(',')
    zs.append('\t};')
    zs.append('\t// Gun Cards\' small card on these guns (MODELDEF.rsqgc, any model slot): one of these blocks a swap only while the')
    zs.append('\t// loaded card shares the gun\'s model slot 0 (RSQFXG_Handler.LayersOk, CardsShareSlot)')
    zs.append('\tconst Cards = "%s";' % ' '.join(cards))
    zs.append('}')
    open(os.path.join(GUNS, 'zscript', 'rsqfxg_table.zs'), 'w').write('\n'.join(zs) + '\n')
    print('%d gun classes (%d heat), %d gold skins' % (len(rows), sum(1 for r in rows if r[1]), len(gold_files)))
    for r in rows:
        if r[1]:
            print('  heat', r[0], r[1], len(r[3]), 'frames')


if __name__ == '__main__':
    main()
