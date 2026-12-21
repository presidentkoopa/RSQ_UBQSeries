#!/usr/bin/env python3
"""merge_programs.py <unpacked merged Glow In The Dark folder> [four]      ten world programs -> two, or four   (structure lane, 2026-12-21)

WHY: the engine compiles every (shader file, defines) once for each of its two pass types at EVERY startup on NVIDIA
(gl_shader.cpp:861-876, its own program cache is Intel only). Neon's ten world shaders (wall, wallk, floor, floork, screen, water,
toxic, blood, lava, bluefire) each carry the whole field, about 130 KB, so 20 big compiles for ten small differences.
HOW: every material may carry a plain number the engine hands to the shader and nothing else here reads:
GLDEFS "glossiness N" -> uSpecularMaterial.x (gametexture.h:219, gl_renderstate.cpp:335; only SHADER_Specular materials
use it for light). So the ground programs become shaders/rsqne/world.fp ("four": world.fp walls, ground.fp, screens.fp) and the liquids shaders/rsqne/liquid.fp, and the number says
which one a surface is. What each kind does is the same code as before, under an "if" on that number.
Reads and writes only the generated files of an unpacked pack; run it after build_field.py + merge_packs.py. The ten files it
replaces are removed. Texture Lights alone keeps its own wall and floor copies."""
import sys, os, re, glob
root = sys.argv[1]; FOUR = 'four' in sys.argv[2:]; D = os.path.join(root, 'shaders/rsqne')
rd = lambda n: open(os.path.join(D, n + '.fp'), encoding='latin-1', newline='').read().replace('\r\n', '\n')
SOLID = ['wall', 'wallk', 'floor', 'floork', 'screen']; LIQ = ['water', 'toxic', 'blood', 'lava', 'bluefire']
src = {n: rd(n) for n in SOLID + LIQ}
def one(s, a, b, what):
    if s.count(a) != 1: raise SystemExit('merge_programs: %s found %d times' % (what, s.count(a)))
    return s.replace(a, b)
def chunks(s):
    """top level functions by name + everything between them"""
    out, i = [], 0
    for m in re.finditer(r'^(?:[A-Za-z_]\w*)[ \t]+(\w+)[ \t]*\([^;{]*\)[^;{\n]*\n\{\n.*?^\}\n', s, re.M | re.S):
        if m.start() < i: continue
        out.append((None, s[i:m.start()])); out.append((m.group(1), m.group(0))); i = m.end()
    out.append((None, s[i:])); return out
def fn(s, name):
    r = [t for n, t in chunks(s) if n == name]
    if len(r) != 1: raise SystemExit('merge_programs: function %s found %d times' % (name, len(r)))
    return r[0]
strip = lambda s: re.sub(r'\s+', ' ', re.sub(r'//[^\n]*', '', s)).strip()
def same(a, b, but):
    """the two programs differ in nothing but the functions named"""
    A, B = ({n: strip(t) for n, t in chunks(x) if n} for x in (a, b))
    d = {n for n in set(A) | set(B) if A.get(n) != B.get(n)}
    if d - set(but): raise SystemExit('merge_programs: unexpected difference in %s' % sorted(d - set(but)))
    ga, gb = (strip(re.sub(r'^#define (?:LQ_\w+|RF_LIQ) .*\n', '', ' '.join(t for n, t in chunks(x) if not n), flags=re.M)) for x in (a, b))
    fwd = 'float RF_Neon(float v, inout vec3 c);'
    if ga.replace(fwd, '').split() != gb.replace(fwd, '').split(): raise SystemExit('merge_programs: the text between the functions differs')
kindline = '#define RF_KIND int(uSpecularMaterial.x + 0.5)      // which surface this is: GLDEFS "glossiness", merge_programs.py\n'

# ---- the ground: walls, floors, ceilings, screens ----
if src['wallk'] != '#define RF_KEEPER\n' + src['wall'] or src['floork'] != '#define RF_KEEPER\n' + src['floor']: raise SystemExit('merge_programs: a keeper is more than its define')
same(src['wall'], src['floor'], ('NE_Band', 'NE_Setup', 'SetupMaterial')); same(src['wall'], src['screen'], ('NE_Band', 'NE_Setup', 'SetupMaterial', 'NE_Code'))
w = src['wall']
w = one(w, '\tif (c.r > 15 || c.g > 15 || c.b > 15) return 0;\n', '\t// a channel above 15 is the map\'s own colour: no code can be read (a screen then stays as the map made it)\n\tif (c.r > 15 || c.g > 15 || c.b > 15) return RF_KIND == 4 ? 2 : 0;\n', 'the code reader')
k = re.search(r'#ifdef RF_KEEPER\n(.*?)#endif\n', w, re.S); w = w[:k.start()] + '\tif (RF_KIND == 1 || RF_KIND == 3)      // a keeper\n\t{\n' + k.group(1) + '\t}\n' + w[k.end():]
if 'RF_KEEPER' in w: raise SystemExit('merge_programs: a second keeper test')
# what every ground surface does first is written once (written three times, the compiler would carry the field three times);
# what is left of each kind's setup is its tail
pro = fn(src['screen'], 'NE_Setup').split('{\n', 1)[1]; pro = pro[:pro.index('\n', pro.index('\tRF_BlendGlow(RF_nrm);')) + 1]; black = '\tRF_Blackout(material, RF_nrm);\n'; der = '\t// derivatives first: never after a branch or a discard\n\tvec2 gw = fwidth(glowdist.xy);\n'
tail = {n: fn(src[n], 'NE_Setup').split('{\n', 1)[1] for n in ('wall', 'floor', 'screen')}
tail['wall'] = one(tail['wall'], der, '', 'the wall\'s derivatives')
for n in tail:
    head = pro + (black if n != 'screen' else '')
    if not tail[n].startswith(head) or 'RF_Blackout' in tail[n][len(head):]: raise SystemExit('merge_programs: the %s starts otherwise' % n)
    tail[n] = 'void NE_Tail%s(inout Material material, vec2 gw)\n{\n' % n.title() + tail[n][len(head):]
w = one(w, fn(src['wall'], 'NE_Setup'), '\n'.join(tail[n] for n in ('wall', 'floor', 'screen')) + '\nvoid NE_Setup(inout Material material)\n{\n' + der + pro + '\tif (RF_KIND != 4) RF_Blackout(material, RF_nrm);\n'
    '\tif (RF_KIND <= 1) NE_TailWall(material, gw);\n\telse if (RF_KIND <= 3) NE_TailFloor(material, gw);\n\telse NE_TailScreen(material, gw);\n}\n', 'the setup')
line = ('\t\tvec3 rfc;\n\t\tfloat rfl = abs(rfn.y) < 0.7 ? RF_Line(rfc) : 0.0;\n\t\trfl = RF_Neon(rfl, rfc);\n\t\tif (rfl > 0.0) NE_Emit(material, rfc, rfl);\n')
fm, wm = fn(src['floor'], 'SetupMaterial'), fn(src['wall'], 'SetupMaterial')
if fm != fn(src['screen'], 'SetupMaterial') or one(fm, line, '', 'Neon\'s line') != wm: raise SystemExit('merge_programs: the last step differs in more than Neon\'s line')
w = one(w, wm, one(fm, line, '\t\tif (RF_KIND >= 2)      // (a wall drew Neon\'s line itself)\n\t\t{\n' + re.sub(r'^', '\t', line, flags=re.M).rstrip('\t') + '\t\t}\n', 'Neon\'s line'), 'the last step')
i = w.index('\n') + 1
w = '// RSQ GITD Neon + Texture Lights FIELD: walls, floors, ceilings and screens in one program (GENERATED by tools/field/merge_programs.py; never hand-edit)\n' + kindline + '// 0 wall, 1 wall that is a lamp (kept in Wireframe World), 2 floor or ceiling, 3 the same that is a lamp, 4 screen\n' + w[i:]

# ---- the liquids ----
for n in LIQ:
    if n != 'lava': same(src['lava'], src[n], ('NE_Setup', 'LQ_Sheen') if n == 'bluefire' else ())
q = src['lava']; tab = []
for d in ('COLOR', 'RATE', 'SCALE', 'GLOW', 'CAUS', 'GLINT', 'FALL', 'SHARP'):
    v = [re.search(r'^#define LQ_%s (.+)$' % d, src[n], re.M).group(1).strip() for n in LIQ]; t = 'vec3' if d == 'COLOR' else 'float'
    tab.append('const %s LQ_T%s[5] = %s[5](%s);\n#define LQ_%s LQ_T%s[RF_KIND]\n' % (t, d, t, ', '.join(v), d, d)); q = re.sub(r'^#define LQ_%s .+\n' % d, '', q, count=1, flags=re.M)
if [int(re.search(r'^#define RF_LIQ (\d)', src[n], re.M).group(1)) for n in LIQ] != [1, 2, 3, 4, 5]: raise SystemExit('merge_programs: the liquids are numbered otherwise')
q = one(q, '#define RF_LIQ 4\n', '#define RF_LIQ 1      // a liquid (which one: RF_KIND + 1)\n', 'the liquid\'s number')
m = re.search(r'#if RF_LIQ <= 3\n(.*?)#if RF_LIQ != 3\n(.*?)#endif\n(.*?)#else\n(.*?)#endif\n', q, re.S)
q = q[:m.start()] + '\tif (RF_KIND <= 2)\n\t{\n' + m.group(1) + '\t\tif (RF_KIND != 2)      // (blood rain on blood)\n' + m.group(2) + m.group(3) + '\t}\n\telse\n\t{\n' + m.group(4) + '\t}\n' + q[m.end():]
if re.findall(r'^#(?:el)?if.*RF_LIQ.*$', q, re.M) != ['#if RF_LIQ == 0'] * len(re.findall(r'^#(?:el)?if.*RF_LIQ.*$', q, re.M)) and set(re.findall(r'^#(?:el)?if.*RF_LIQ.*$', q, re.M)) - {'#if RF_LIQ == 0', '#ifndef RF_LIQ'}: raise SystemExit('merge_programs: a liquid test is left')
b = one(fn(src['bluefire'], 'NE_Setup'), '\tif ((code & 2) != 0) return;\n', '@', 'bluefire\'s setup'); l = one(fn(src['lava'], 'NE_Setup'), '\tif ((code & 2) != 0)\n\t{\n\t\tif ((code & 4) != 0 && !NE_PlainMode()) LQ_Sheen(material, dpx, dpy);\n\t\treturn;\n\t}\n', '@', 'the sheen')
if b != l: raise SystemExit('merge_programs: bluefire differs in more than the sheen')
q = one(q, 'if ((code & 4) != 0 && !NE_PlainMode()) LQ_Sheen', 'if (RF_KIND != 4 && (code & 4) != 0 && !NE_PlainMode()) LQ_Sheen', 'the sheen')
i = q.index('\n') + 1
q = '// RSQ GITD Neon + Texture Lights FIELD: the five liquids in one program (GENERATED by tools/field/merge_programs.py; never hand-edit)\n' + kindline + '// 0 water, 1 nukage and slime, 2 blood, 3 lava, 4 fire\n' + ''.join(tab) + q[i:]

# ONE GROUND PROGRAM, OR THREE ("four"). In principle a program that may be any surface carries what every surface needs, for every pixel. So the same text is
# written three times with the kind narrowed: the driver sees that the other kinds' tests can never be true and leaves their code out. What is
# left to the number is the lamp's one line (kept in Wireframe World). (On the owner's PC, four launches of one
# against three of three, in turn: no difference that stands out of the launches' own wobble, and 52 seconds less to start. So one is the default.)
GROUND = {'world': ('int(uSpecularMaterial.x + 0.5)', 'any of them')} if not FOUR else {'world': ('(uSpecularMaterial.x > 0.5 ? 1 : 0)', 'walls'), 'ground': ('(uSpecularMaterial.x > 2.5 ? 3 : 2)', 'floors and ceilings'), 'screens': ('4', 'screens')}
for f, (k, what) in GROUND.items():
    t = w if not FOUR else one(w, kindline, '#define RF_KIND %s      // %s only; GLDEFS "glossiness" tells the lamps, merge_programs.py\n' % (k, what), 'the kind')
    open(os.path.join(D, f + '.fp'), 'w', encoding='latin-1', newline='').write(t)
open(os.path.join(D, 'liquid.fp'), 'w', encoding='latin-1', newline='').write(q)
for n in SOLID + LIQ: os.remove(os.path.join(D, n + '.fp'))
# ---- the materials ----
num = {n: (('world', 'world', 'ground', 'ground', 'screens')[i] if FOUR else 'world', i) for i, n in enumerate(SOLID)}; num.update({n: ('liquid', i) for i, n in enumerate(LIQ)}); tot = 0
for p in [x for x in glob.glob(os.path.join(root, '**', '*'), recursive=True) if os.path.isfile(x) and re.search(r'gldefs', os.path.basename(x), re.I)]:
    s = open(p, encoding='latin-1', newline='').read()
    s, c = re.subn(r'\{ shader "shaders/rsqne/(\w+)\.fp"', lambda m: '{ glossiness %d shader "shaders/rsqne/%s.fp"' % (num[m.group(1)][1], num[m.group(1)][0]), s)
    if re.search(r'rsqne/(?!world|ground|screens|liquid)\w+\.fp', s): raise SystemExit('merge_programs: a material line of another form in ' + p)
    if c: open(p, 'w', encoding='latin-1', newline='').write(s); tot += c
print('ten world programs are %s now; %d material lines' % ('four' if FOUR else 'two', tot))
