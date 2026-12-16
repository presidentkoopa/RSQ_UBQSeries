#!/usr/bin/env python3
"""RSQ FX Lab: Guns -- the guns BD22 VR Reloaded skins PER SURFACE, added to the pack without regenerating it.

Owner 2026-12-16 04:57: "why the fuck was i never told this shit skips the railgun what fucking other guns does it
fucking skip".  The four: Railgun, Sniper, Devastator, Incendiary Launcher (and their Purist / off-hand classes).

tools/gen_skins.py reads a gun's whole-model "Skin 0" and so never saw these four, whose MODELDEF blocks use SurfaceSkin
(the Railgun so its scope glass can stay glass and take the scope camera: MODELDEF.bd.txt "per-surface skins, NOT a
whole-model Skin"). This adds them: the gun's skin is the one most of its model-0 surfaces wear; the surfaces that wear
something else (scope glass) go in Keep[], which the handler never paints.

It only ADDS: new files gNN / aNN / bNN / cNN / lNN / sNN from the next free number, new blocks at the end of GLDEFS.txt
and TEXTURES.rsqfxg, new rows at the end of every array of zscript/rsqfxg_table.zs (and Keep[], 0 for the old rows).
Run once:  python3 -I tools/add_surface_guns.py BD22_VR-Reloaded.pk3     (it refuses if RailGun already has a row)
Another set's own per-surface gun (owner 2026-12-16 05:15, WoS Reloaded's 1911):
           python3 -I tools/add_surface_guns.py WoS_Reloaded.pk3 RSQWS_1911 RSQ_Off_RSQWS_1911
"""
import io, os, re, sys, zipfile, collections
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_skins as G      # noqa: E402
import gen_skins_x as X    # noqa: E402

GUNS = os.path.normpath(os.path.join(HERE, '..'))
M = os.path.join(GUNS, 'models', 'rsqfxg')
SHARED = G.SHARED


def arr(t, name):
    i = next(k for k, l in enumerate(t) if ('static const string %s[]' % name) in l or ('static const int %s[]' % name) in l)
    return i


def main():
    z = zipfile.ZipFile(sys.argv[1])
    lower = {n.lower(): n for n in z.namelist()}
    tp = os.path.join(GUNS, 'zscript', 'rsqfxg_table.zs')
    t = open(tp).read().splitlines()
    cls = [s.strip().strip('"') for s in t[arr(t, 'Cls')].split('{', 1)[1].rsplit('}', 1)[0].split(',')]
    want = set(c.lower() for c in sys.argv[2:])     # named classes (another weapon set's own gun: WoS Reloaded's 1911)
    if not want and any(c.lower() == 'railgun' for c in cls): sys.exit('RailGun already has a row: nothing to add')
    # per class: per gun-mesh block, its surfaces' skins, frames, clear surfaces
    per = {}
    for n in z.namelist():
        if not os.path.basename(n).upper().startswith('MODELDEF'): continue
        text = re.sub(r'//[^\n]*', '', z.read(n).decode('latin1'))
        for m in re.finditer(r'\bModel\s+(\w+)\s*\{(.*?)\}', text, re.S | re.I):
            c, b = m.group(1), m.group(2)
            if re.search(r'(?im)^\s*Skin\s+0\s', b): 
                whole = True
            else: whole = False
            path = (re.search(r'(?i)\bPath\s+"([^"]+)"', b) or [0, ''])[1].rstrip('/')
            mdl = re.search(r'(?i)\bModel\s+0\s+"([^"]+)"', b)
            if not mdl: continue
            d = per.setdefault(c.lower(), {'name': c, 'blocks': []})
            ss = {int(si): sk for mi, si, sk in re.findall(r'(?i)SurfaceSkin\s+(\d+)\s+(\d+)\s+"([^"]*)"', b) if int(mi) == 0}
            fr = [(s.upper(), f.upper()) for s, f, mi in re.findall(r'(?i)FrameIndex\s+(\S{4})\s+(\S)\s+(\d+)', b) if int(mi) == 0]
            d['blocks'].append({'path': path.lower(), 'mdl': (path + '/' + mdl.group(1)).lower(), 'whole': whole, 'ss': ss, 'fr': fr})
    fam = set(c.lower() for c in G.FAMILY) | set('rsq_off_' + c.lower() for c in G.FAMILY)
    have = set(c.lower() for c in cls)
    rows = []
    for key, d in sorted(per.items()):
        if key in have or (key not in want if want else key not in fam): continue
        gunb = [b for b in d['blocks'] if b['ss'] and not b['whole'] and not any(x in b['mdl'] for x in SHARED)]
        if not gunb: continue
        # the gun mesh: the one most of its per-surface blocks draw; its skin: the one most surfaces wear
        mesh = collections.Counter(b['mdl'] for b in gunb).most_common(1)[0][0]
        gunb = [b for b in gunb if b['mdl'] == mesh]
        cnt = collections.Counter(sk.lower() for b in gunb for sk in b['ss'].values() if 'clear' not in sk.lower())
        skinfile = cnt.most_common(1)[0][0]
        path = gunb[0]['path']
        skin = path + '/' + skinfile
        if skin not in lower or mesh not in lower: print('  skip %s: %s not in the pk3' % (d['name'], skin)); continue
        keep = clear = 0; high = 0; hide = {}
        for b in gunb:
            blk = 0
            for s, sk in b['ss'].items():
                high = max(high, s + 1)
                if 'clear' in sk.lower(): clear |= 1 << s; blk |= 1 << s
                elif sk.lower() != skinfile: keep |= 1 << s
            if blk:
                for s, f in b['fr']: hide['%s,%d' % (s, ord(f) - 65)] = hide.get('%s,%d' % (s, ord(f) - 65), 0) | blk
        frames = sorted(set(s + f for b in gunb for s, f in b['fr']))
        gs = set(f[:4] for f in frames)
        other = sorted(set(s for b in d['blocks'] if b['mdl'] != mesh for s, f in b['fr']) - gs)
        rows.append({'cls': d['name'], 'skin': skin, 'mesh': mesh, 'keep': keep, 'clear': clear, 'surfs': max(8, high),
                     'hide': ' '.join('%s,%d' % kv for kv in sorted(hide.items())), 'frames': frames, 'other': other})
    if not rows: sys.exit('no per-surface guns found')
    # one number per skin, from the next free one
    nxt = 1 + max(int(f[1:3]) for f in os.listdir(os.path.join(M, 'gold')) if re.match(r'g\d\d\.png', f))
    num = {}
    for r in rows:
        if r['skin'] not in num: num[r['skin']] = '%02d' % (nxt + len(num))
        r['k'] = num[r['skin']]
    combos = [(r, v, c) for r in range(5) for v in range(4) for c in range(4) if (r, v, c) != (0, 0, 0)]
    RATE, AMT, DIS = (6.0, 8.0, 10.0, 13.0, 16.0), (0.15, 0.25, 0.35, 0.45, 0.60), (0.00, 0.08, 0.16, 0.26, 0.38)
    g, tx = ['', '// ---- the per-surface guns (tools/add_surface_guns.py; owner 2026-12-16 04:57): Railgun, Sniper, Devastator, Incendiary Launcher ----', ''], []
    for skin, k in sorted(num.items(), key=lambda kv: kv[1]):
        mesh = next(r['mesh'] for r in rows if r['skin'] == skin)
        src = Image.open(io.BytesIO(z.read(lower[skin])))
        gold = G.gold_skin(src)
        G.save_png(gold, os.path.join(M, 'gold', 'g%s.png' % k), 0)
        G.save_png(X.band_skin(Image.open(os.path.join(M, 'gold', 'g%s.png' % k)), 'red'), os.path.join(M, 'band', 'red', 'g%s.png' % k), 0)
        base = X.cap(src.convert('RGB'), X.EV)
        for i in range(5): G.save_png(base, os.path.join(M, 'ammo', 'a%s%d.png' % (k, i + 1)))
        G.save_png(base, os.path.join(M, 'base', 'b%s.png' % k))
        G.save_png(X.tinted(base, X.CYAN, 0.78, 0.35), os.path.join(M, 'event', 'c%s1.png' % k))
        G.save_png(X.tinted(base, X.CYAN, 0.42, 0.2), os.path.join(M, 'event', 'c%s2.png' % k))
        G.save_png(X.tinted(base, X.LIFE, 0.80, 0.35), os.path.join(M, 'event', 'l%s1.png' % k))
        G.save_png(X.tinted(base, X.LIFE, 0.45, 0.2), os.path.join(M, 'event', 'l%s2.png' % k))
        try: R, Gm = X.axis_map(G.md3(z.read(lower[mesh])), X.EV)
        except Exception as ex: R = Gm = None; print('  sweep: no axis for', skin, ex)
        for i, c in enumerate((0.92, 0.66, 0.40, 0.14)):
            img = X.sweep(base, R, Gm, c) if R is not None else X.tinted(base, X.WHITE, (0.7, 0.5, 0.3, 0.15)[i], 0.3)
            G.save_png(img, os.path.join(M, 'event', 's%s%d.png' % (k, i + 1)))
        g += ['// %s' % skin, 'HardwareShader "models/rsqfxg/gold/g%s.png"' % k, '{', '\tShader "shaders/rsqfxg/RS_GoldShimmer.fp"',
              '\tSpeed 1.0', '\tDefine "RS_GOLD_MIX" = "0.55"', '}', '',
              'HardwareShader "models/rsqfxg/band/red/g%s.png"' % k, '{', '\tShader "shaders/rsqfxg/RS_EmptyRed.fp"', '\tSpeed 1.0', '}', '']
        for n in range(5):
            g += ['HardwareShader "models/rsqfxg/ammo/a%s%d.png"' % (k, n + 1), '{', '\tShader "shaders/rsqfxg/RS_AmmoOut.fp"', '\tSpeed 1.0',
                  '\tTexture "RSNoiseTex" "models/rsqfxg/fx/RSL_NOISE.png"',
                  '\tDefine "RS_GLITCH_RATE" = "%.1f"' % RATE[n], '\tDefine "RS_GLITCH_AMOUNT" = "%.2f"' % AMT[n],
                  '\tDefine "RS_DISSOLVE_FIXED" = "%.2f"' % DIS[n], '}', '']
        for f in ['c%s1' % k, 'c%s2' % k, 'l%s1' % k, 'l%s2' % k] + ['s%s%d' % (k, i) for i in range(1, 5)]:
            g += ['material texture "models/rsqfxg/event/%s.png" { brightmap "models/rsqfxg/event/white8.png" }' % f]
        g += ['']
        w, h = base.size
        for r, v, c in combos:
            n = 'RX%s%d%d%d' % (k, r, v, c)
            tx.append('Texture "%s", %d, %d { Patch "models/rsqfxg/base/b%s.png", 0, 0 }' % (n, w, h, k))
            g += ['HardwareShader texture "%s"' % n, '{', '\tShader "shaders/rsqfxg/RS_LegendFX.fp"', '\tSpeed 1.0',
                  '\tTexture "RSNoiseTex" "models/rsqfxg/fx/RSQFXG_NOISE.png"',
                  '\tTexture "RSComboTex" "models/rsqfxg/fx/c%d%d%d.png"' % (r, v, c), '}', '']
    with open(os.path.join(GUNS, 'GLDEFS.txt'), 'a') as fh: fh.write('\n'.join(g) + '\n')
    with open(os.path.join(GUNS, 'TEXTURES.rsqfxg'), 'a') as fh: fh.write('\n'.join(tx) + '\n')
    # the table: a row at the end of every array
    def app(name, vals, q):
        i = arr(t, name)
        head, rest = t[i].rsplit('}', 1)
        t[i] = head.rstrip() + ', ' + ', '.join(('"%s"' % v) if q else str(v) for v in vals) + ' }' + rest
    old = len(cls)
    app('Cls', [r['cls'] for r in rows], 1); app('Heat', ['' for r in rows], 1); app('Gold', ['g%s.png' % r['k'] for r in rows], 1)
    app('Clear', [r['clear'] for r in rows], 0); app('Surfs', [r['surfs'] for r in rows], 0); app('Hide', [r['hide'] for r in rows], 1)
    for name, key in (('Frames', 'frames'), ('Others', 'other')):
        i = arr(t, name)
        e = next(k for k in range(i + 1, len(t)) if t[k].strip() == '};')
        t[e - 1] = t[e - 1] + ','
        t[e:e] = ['\t\t"%s",' % ' '.join(r[key]) for r in rows[:-1]] + ['\t\t"%s"' % ' '.join(rows[-1][key])]
    if any('static const int Keep[]' in l for l in t):
        app('Keep', [r['keep'] for r in rows], 0)
        open(tp, 'w').write('\n'.join(t) + '\n')
        for r in rows: print('%-26s g%s  %s  keep %d clear %d surfs %d  %d frames' % (r['cls'], r['k'], r['skin'], r['keep'], r['clear'], r['surfs'], len(r['frames'])))
        return
    i = arr(t, 'Hide')
    t.insert(i + 1, '\t// Keep[] (tools/add_surface_guns.py): per row, the model-0 surfaces that are not gun body (the Railgun\'s and the')
    t.insert(i + 2, '\t// Sniper\'s scope glass): a look is put on per surface and never on these')
    t.insert(i + 3, '\tstatic const int Keep[] = { %s };' % ', '.join(['0'] * old + [str(r['keep']) for r in rows]))
    open(tp, 'w').write('\n'.join(t) + '\n')
    for r in rows: print('%-26s g%s  %s  keep %d clear %d surfs %d  %d frames' % (r['cls'], r['k'], r['skin'], r['keep'], r['clear'], r['surfs'], len(r['frames'])))


if __name__ == '__main__':
    main()
