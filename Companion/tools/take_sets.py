#!/usr/bin/env python3
"""take_sets.py <Vanilla_Doom_VR.pk3> <Weapons_of_Saturn_VR for QuestZDoom.pk3> <Weapons_of_Saturn_VR for RS Engine.pk3>: the guns of the owner's two weapon sets, for him to carry.

The owner, 2026-12-29: no more files to load, and no new build of a set. So it is text, in this pack: RSQCOSET.txt (the words of RSQCOGUN), MODELDEF.sets and zscript/rsqco/setguns.zs.
NOTHING OF A SET IS COPIED. Every number is read out of the guns' own scripts.
  Vanilla   its guns are Doom's, and he has their pieces already (take_guns.py): those, with the set's own numbers, magazines and sounds
  Saturn    the set's own models, which are there when the set is loaded: the light copy it hangs in a holster (forge2/avatar/hang.py), in one piece; RS Engine's build has none of
            those, so there the whole gun as it lies on the floor. The script puts them on (RSQCO_SetPiece): named in MODELDEF, each would be a warning where Saturn is not loaded
Run again after a set changes: it writes the same."""
import os, re, sys, zipfile
top = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
van, sat, rse = (zipfile.ZipFile(p) for p in sys.argv[1:4])
HEAD = 'MADE BY tools/take_sets.py FROM %s. DO NOT EDIT BY HAND: run the tool again.' % ', '.join(os.path.basename(p) for p in sys.argv[1:4])
UNIT, UP = .34, 1.2             # hang.py: map units a centimeter in a holster copy. And the engine takes the pixel stretch out of a model but not out of its Offset
txt = lambda z, n: z.read(n).decode('latin1')
def gun(z, p, n):
    s = txt(z, 'zscript/%s_%s.zs' % (p, n)); g = {}
    for k, v in re.findall(r'(\w+(?:\[\d+\])?) = ([^;]+);', s[s.index('override void Fit()'):s.index('\tStates')]): g[k] = v.strip()
    g['cls'], g['tag'] = re.search(r'class (\w+)', s)[1], re.search(r'Tag "([^"]*)"', s)[1]
    return g
vec = lambda s: [float(x) for x in s[1:-1].split(',')]
n3 = lambda v: '%.2f %.2f %.2f' % tuple(v)
def shot(g, p, n, z):
    snd = txt(z, 'SNDINFO.txt'); q = lambda k: g[k].strip("'")
    def own(ev):
        for s in (['%s/%s/x/%s' % (p, n, ev)] if ',%s,' % ev in g['loud'] else []) + ['%s/%s/%s' % (p, n, ev)]:
            if re.search(r'(?m)^(?:\$\w+ +)?%s\b' % re.escape(s), snd): return s
    L, pel, dmg, mag, works = [], int(g['pellets']), int(g['shotDamage']), int(g['clipSize']), g['works']
    if n == 'saw':
        L = ['shot   melee %.0f 2 20' % (vec(g['muzzleAt'])[0] - vec(g['trigAt'])[0]), 'rate   4']
        S = [('fire', own('full')), ('idle', own('idle'))]
    else:
        if q('missileKind') != 'None': L.append('shot   missile %s %d %s' % (q('missileKind'), pel, g['spreadOne']))
        else:
            L.append('shot   hitscan %d %s %d %d' % (pel, g['wideDeg'] if pel > 1 else g['spreadOne'], dmg, dmg * (3 if g['dice'] == 'true' else 1)) + (' step %d' % dmg if g['dice'] == 'true' else '')
                     + (' high %s' % g['highDeg'] if pel > 1 and float(g['highDeg']) else ''))
        L.append('rate   %d' % (1 + int(g['restTics']) + int(g['chargeTics'])))
        per = int(g['perShot'])
        if per > 1 and pel < 14: L.append('takes  %d' % per)
        if g['loading'] != 'BELT' and mag >= per:
            rl = (46 if g['hasRack'] == 'true' else 41) if g['loading'] == 'MAGAZINE' else 31 if works == 'BREAKS' else 12 * mag + (18 if works == 'PUMP' else 0)
            L.append('mag    %d   reload %d' % (mag // per, rl))
        S = [('fire', own('fire')), ('cycle', own('rack') if works == 'PUMP' else None), ('reload', own('magin') if g['loading'] != 'BELT' else None)]
    return L + ['sound  ' + '  '.join('%s %s' % x for x in S if x[1])]
out, zs, md = ['// ' + HEAD, "// The guns of two weapon sets, for when one of them is loaded and has no table for him (guns.zs Load). A gun whose class is not loaded is passed over.", ''], [], []
# ---- Vanilla: Doom's guns, his own pieces of them
std = {b.split()[1]: b.strip().splitlines() for b in re.split(r'\r?\n\s*\r?\n', open(os.path.join(top, 'RSQCOSTD.txt'), encoding='latin1').read()) if re.match(r'(?m)\s*gun ', b)}
for n, d in (('pistol', 'Pistol'), ('uacpistol', 'Pistol'), ('shotgun', 'Shotgun'), ('super', 'SuperShotgun'), ('chaingun', 'Chaingun'), ('rocket', 'RocketLauncher'), ('plasma', 'PlasmaRifle'), ('bfg', 'BFG9000'), ('saw', 'Chainsaw')):
    g = gun(van, 'vdvr', n)
    out += ['gun    ' + g['cls'], 'name   "%s"' % g['tag']] + [l.rstrip() for l in std[d] if l.split()[0] in ('piece', 'main', 'off', 'butt', 'muzzle')] + shot(g, 'vdvr', n, van) + ['']
# ---- Saturn: the set's own models
hands = {m[1]: [float(x) for x in m[2].split()] for m in re.finditer(r'(?m)^(\S+) main (.+?)\s*$', txt(sat, 'RSQAVHND.txt'))}
wr, fit, floor = txt(sat, 'zscript/wosf_avatar_wrists.zs'), txt(sat, 'RSQTRFIT.wosf'), txt(rse, 'MODELDEF.txt')
FLAGS = '\tUSEACTORPITCH\n\tUSEACTORROLL\n\tCORRECTPIXELSTRETCH\n'; DUMMY, CLEAR = 'models/rsqco/std/pistolflash.md3', 'models/rsqco/std/pistol_flash.png'
def model(cls, count, scale, at, frames):
    md.append('Model %s\n{\n' % cls + ''.join('\tModel %d "%s"\n\tSurfaceSkin %d 0 "%s"\n' % (i, DUMMY, i, CLEAR) for i in range(count)) + '\tScale %.4f %.4f %.4f\n\tOffset %.3f %.3f %.3f\n' % (scale, scale, scale, at[0], at[1], at[2] / UP)
              + FLAGS + ''.join('\tFrameIndex RQCG %s %d %d\n' % ('ABC'[f], i, f) for i in range(count) for f in range(frames)) + '}\n')
for n in ('beretta', 'colt', 'schmeisser', 'riot', 'coach', 'maschine', 'rotary', 'saturnv', 'nova', 'titan', 'saw'):
    g = gun(sat, 'wosf', n); c = g['cls']; N = c.split('_', 1)[1]; t, m = vec(g['trigAt']), vec(g['muzzleAt'])
    shift = (t[0], 0, m[2])                                  # as companion.py's: the trigger at 0 along the aim, the bore at 0 up
    r = [float(x) for x in re.search(r'(?m)^hi:%s (\S+) \S+ \S+ \S+ (\S+) (\S+) (\S+)' % c, fit).groups()]
    mid = [r[i] / UNIT for i in (1, 2, 3)]; rear = t[0] - (mid[0] - r[0] / UNIT / 2)
    P = 'RSQCO_Sat' + N
    for f in ('hung/hung_%s.md3' % n, 'hung/hung_%s.png' % n): sat.getinfo('models/wosf/' + f)
    block = next(b[1] for b in re.finditer(r'(?ms)^Model %s\s*\{(.*?)^\}' % c, floor) if re.search(r'FrameIndex WF\wP A ', b[1]))
    show = set(re.findall(r'FrameIndex WF\wP A (\d+)', block)); whole = []
    for i, f in re.findall(r'Model (\d+) "([^"]+)"', block):
        if i in show and f.endswith('.md3'):
            sk = re.search(r'SurfaceSkin %s 0 "([^"]+)"' % i, block) or re.search(r'Skin %s "([^"]+)"' % i, block)
            rse.getinfo('models/wosf/' + f); rse.getinfo('models/wosf/' + sk[1]); whole.append((f, sk[1]))
    model(P, 1, 1 / UNIT, [mid[i] - shift[i] for i in range(3)], 1)
    model(P + 'Whole', len(whole), 1.0, [-x for x in shift], 1)
    zs.append('class %s : RSQCO_SetPiece\n{\n\toverride void Dress()\n\t{\n\t\tif (Light("hung_%s")) return;\n\t\tA_ChangeModel(\'%sWhole\');\n%s\t}\n}\n' % (P, n, P, ''.join('\t\tPut(%d, "%s", "%s");\n' % (i, *w) for i, w in enumerate(whole))))
    zs.append('class %sWhole : RSQCO_GunPiece {}\n' % P)
    L = ['gun    ' + c, 'name   "%s"' % g['tag'], 'piece  ' + P]
    if n != 'saw':
        for x in ('md3', 'jpg'): sat.getinfo('models/wosf/%s_flash.%s' % (n, x)); rse.getinfo('models/wosf/%s_flash.%s' % (n, x))
        model(P + 'Flash', 1, 1.0, [-x for x in shift], 3)
        zs.append('class %sFlash : RSQCO_SetPiece\n{\n\tDefault { RenderStyle "Add"; +BRIGHT }\n\toverride void Dress() { Put(0, "%s_flash.md3", "%s_flash.jpg"); }\n}\n' % (P, n, n))
        L.append('piece  %sFlash flash' % P)
    L.append('main   ' + n3([a - b for a, b in zip(hands[c], shift)]))
    o = re.search(r'look == 4 && g is "%s"\) return true, \(([^)]*)\)' % c, wr)
    if o: L.append('off    ' + n3([float(a) - b for a, b in zip(o[1].split(','), shift)]))
    L += ['butt   %.1f' % (rear if rear > 16 and n != 'saw' else 0), 'muzzle %.1f' % (m[0] - t[0])] + shot(g, 'wosf', n, sat)
    out += L + ['']
    print('%-11s %d models whole, rear %.1f' % (N, len(whole), rear))
def put(name, text): open(os.path.join(top, name), 'wb').write(text.replace('\r', '').replace('\n', '\r\n').encode('latin1'))
put('RSQCOSET.txt', '\n'.join(out)); put('MODELDEF.sets', '// ' + HEAD + '\n// (each is dressed in the set\'s own model by its script: setguns.zs)\n\n' + '\n'.join(md))
put('zscript/rsqco/setguns.zs', '''// RSQ Companion: the guns of Weapons of Saturn in his hands, out of the set's own models. %s
// A piece as every other (body.zs), but its model is the loaded set's and is put on here: named in MODELDEF it would be a warning in the console for everybody without the set.
class RSQCO_SetPiece : RSQCO_GunPiece abstract
{
	const HOME = "models/wosf";
	override void BeginPlay() { Super.BeginPlay(); Dress(); }
	abstract void Dress();
	void Put(int i, Name what, Name skin) { A_ChangeModel("", i, HOME, what, i, HOME, skin); }
	// the light copy the set hangs in a holster. False: this build of the set has none
	bool Light(String stem)
	{
		if (Wads.CheckNumForFullName(HOME .. "/hung/" .. stem .. ".md3") < 0) return false;
		A_ChangeModel("", 0, HOME .. "/hung", stem .. ".md3", 0, HOME .. "/hung", stem .. ".png");
		return true;
	}
}
''' % HEAD + ''.join(zs))
