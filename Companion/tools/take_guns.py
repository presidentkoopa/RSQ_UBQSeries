#!/usr/bin/env python3
"""take_guns.py <Vanilla_Doom_VR.pk3>: Doom's own guns for him, out of the owner's Vanilla Doom VR set (its RSQCOGUN lump and the pieces it names).

Writes models/rsqco/std/, MODELDEF.std, zscript/rsqco/stdguns.zs and RSQCOSTD.txt. They are what he holds where no loaded pack has a table for him
(zscript/rsqco/guns.zs Load), and what a gun he makes out by himself looks like (sharpguns.zs GxLook). The shotgun is the one he always had (take_gun.py).
Doom's guns have no magazines, so here they have none. Run again: it writes the same."""
import sys, os, re, zipfile
z = zipfile.ZipFile(sys.argv[1]); low = {n.lower(): n for n in z.namelist()}
top = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
lump = z.read([n for n in z.namelist() if n.upper().split('/')[-1].startswith('RSQCOGUN')][0]).decode('latin1')
md = '\n'.join(z.read(n).decode('latin1') for n in z.namelist() if n.lower().startswith('modeldef'))
blocks = dict(re.findall(r'(?ims)^\s*model\s+(\w+)\s*\{(.*?)^\s*\}', md))
#        his gun in the set       Doom's class       rate  sounds                                  words of its own
WANT = [('VDVR_Pistol',  'Pistol',         14, 'fire weapons/pistol'),
        ('VDVR_Super',   'SuperShotgun',   57, 'fire weapons/sshotf  cycle weapons/sshotc'),
        ('VDVR_Chaingun','Chaingun',        4, 'fire weapons/chngun'),
        ('VDVR_Rocket',  'RocketLauncher', 20, 'fire weapons/rocklf'),
        ('VDVR_Plasma',  'PlasmaRifle',     3, 'fire weapons/plasmaf'),
        ('VDVR_Bfg',     'BFG9000',        60, 'fire weapons/bfgf'),
        ('VDVR_Saw',     'Chainsaw',        4, 'fire weapons/sawfull  idle weapons/sawidle')]
HEAD = 'MADE BY tools/take_guns.py FROM %s. DO NOT EDIT BY HAND: run the tool again.' % os.path.basename(sys.argv[1])
guns = {b.split()[1]: b.strip().split('\n') for b in re.split(r'\n\s*\n', lump) if b.strip().startswith('gun ')}
new = lambda c: 'RSQCO_Std' + c.split('_Co', 1)[1]
out, zs, defs, files = ['// ' + HEAD, '// Doom\'s own guns, for when no loaded pack has a table for him. The words are those of RSQCOGUN, and `always`: his from the start, and never dry', '',
    'gun    Shotgun', 'name   "Shotgun"', 'piece  RSQCO_GunBody', 'piece  RSQCO_GunPump slide %SLIDE%', 'piece  RSQCO_GunFlash flash', 'main   -8.39 -6.12 -0.64',
    'off    30.0 -2.35 -8.39 on RSQCO_GunPump', 'butt   24.5', 'muzzle 72.0', 'shot   hitscan 7 5.6 5 15 step 5 high 0.8', 'rate   36', 'sound  fire weapons/shotgf', 'always yes', ''], [], [], {}
built = open(os.path.join(top, 'zscript', 'rsqco', 'guns.zs'), encoding='utf-8').read()
out = [l.replace('%SLIDE%', re.search(r'p\.a = i == 1 \? ([\d.]+)', built).group(1)) for l in out]
for old, cls, rate, snd in WANT:
    for l in guns[old]:
        w = l.split()[0]
        if w == 'gun': l = 'gun    ' + cls
        elif w in ('mag', 'mount', 'sound', 'rate'): continue
        elif w == 'piece':
            c = l.split()[1]; l = l.replace(c, new(c))
            if new(c) not in zs:
                zs.append(new(c)); b = blocks[c]
                for f in re.findall(r'"([^"]+)"', b):
                    g = 'models/rsqco/std/' + os.path.basename(f).lower().replace('vdvr_co', ''); files[g] = z.read(low[f.lower()]); b = b.replace(f, g)
                defs.append('Model %s\n{%s}\n' % (new(c), b.replace('\r', '').replace('VDCO', 'RQCG')))
        elif w == 'off': l = re.sub(r'VDVR_Co\w+', lambda m: new(m.group(0)), l)
        out.append(l.rstrip())
    out += ['rate   %d' % rate, 'sound  ' + snd, '']
def put(name, text):
    p = os.path.join(top, name); os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, 'wb').write(text if isinstance(text, bytes) else text.replace('\r', '').replace('\n', '\r\n').encode('latin1'))
for g, d in files.items(): put(g, d)
put('RSQCOSTD.txt', '\n'.join(out)); put('MODELDEF.std', '// ' + HEAD + '\n\n' + '\n'.join(defs))
put('zscript/rsqco/stdguns.zs', '// RSQ Companion: the pieces of Doom\'s own guns in his hands. ' + HEAD + '\n' + ''.join(
    'class %s : RSQCO_GunPiece {%s}\n' % (c, ' Default { RenderStyle "Add"; +BRIGHT } ' if c.endswith('Flash') else '') for c in zs))
print(len(WANT) + 1, 'guns,', len(zs), 'pieces,', len(files), 'files,', sum(map(len, files.values())) // 1000, 'kB')
