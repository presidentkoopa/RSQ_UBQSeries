# mklight.py <his GlowInTheDark FIELD pack> <out pk3>: the lighting pack as the rebuild lane ships it (2026-12-21).
# His pack as it stands, with the files below taken from the repo, the rows below taken out of its own menu page, and the files in GONE left out.
# (mkfield.sh is the structure lane's full recipe and needs /home/claude/rig/fp; this one needs only his pack.)
import sys, zipfile, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); T = R + '/TextureLights/'; G = R + '/lab/fx_lab/experimental/gitd_experimental/'
REP = {'CVARINFO.rstl': T + 'CVARINFO.txt', 'zscript/rstl/frames.zs': T + 'zscript/rstl/frames.zs', 'zscript/rstl/core.zs': T + 'zscript/rstl/core.zs', 'zscript/rstl/glow.zs': T + 'zscript/rstl/glow.zs', 'zscript/rstl/field.zs': T + 'zscript/rstl/field.zs', 'zscript/rstl/show.zs': T + 'zscript/rstl/show.zs', 'zscript/rstl/paint.zs': T + 'zscript/rstl/paint.zs', 'zscript/rstl/rooms.zs': T + 'zscript/rstl/rooms.zs', 'zscript/rstl/sheets.zs': T + 'zscript/rstl/sheets.zs', 'zscript/rstl/torch.zs': T + 'zscript/rstl/torch.zs', 'zscript/rstl/air.zs': T + 'zscript/rstl/air.zs', 'zscript/rstl/dark.zs': T + 'zscript/rstl/dark.zs',
       'CVARINFO.txt': G + 'CVARINFO.txt', 'zscript/rsqne/beacons.zs': G + 'zscript/rsqne/beacons.zs'}
# Glow In The Dark's own scripts as they run in this pack: REAL SOURCE since 2026-12-22 (they were made by build_field.py laying edits on another folder).
for _d in ('rsqgd', 'rsqne'):
    for _f in sorted(os.listdir(T + 'pack/' + _d)): REP['zscript/%s/%s' % (_d, _f)] = T + 'pack/%s/%s' % (_d, _f)
for _f in sorted(os.listdir(T + 'zscript/rstl')): REP['zscript/rstl/' + _f] = T + 'zscript/rstl/' + _f      # (all of the lighting's own scripts too)
# the menu rows, their tips and the canvas list are the repo's too, since the old way of drawing lamp light went (2026-12-22, his yes at 11:23)
REP.update({'MENUDEF.rstl': T + 'MENUDEF.txt', 'language.rstltips': T + 'language.rstips', 'ANIMDEFS.rstl': T + 'ANIMDEFS.rstl'})
GONE = {'graphics/rsqne/RSNEBEAM.png', 'sprites/rsqne/RSNRA0.png',
        'GLDEFS.sheets', 'MODELDEF.rstl', 'TEXTURES.rstl', 'shaders/rstl/light.fp', 'models/rstl/quad.md3', 'textures/rstl/RSTLSKIN.png'}      # the old way: 40 flat models and their pictures
MENU_OUT = [b'tip: Over each door, in red digits: how many monsters wait close behind it.', b'Option "Door Numbers", "rstl_doornums", "OnOff"']
# the shaders: his, with every change made to tools/field/field.glsl since his pack was built (54a8cde9a) laid on: the source's own diff, each piece at the one
# place in his world.fp and liquid.fp where its old text and the three lines round it stand, word for word (2026-12-22). A full rebuild needs the structure lane's inputs.
import subprocess, difflib
txt = lambda b: b.decode('latin-1').replace('\r\n', '\n').split('\n'); HUNKS = []
for F in ('TextureLights/tools/field/field.glsl', 'TextureLights/tools/field/torch.glsl', 'TextureLights/tools/field/dark.glsl'):
    OLD = txt(subprocess.check_output(['git', '-C', R, 'show', '54a8cde9a:' + F])); NEW = txt(open(R + '/' + F, 'rb').read())
    for g in difflib.SequenceMatcher(None, OLD, NEW, autojunk=False).get_grouped_opcodes(3):
        HUNKS.append((os.path.basename(F), '\n' + '\n'.join(OLD[g[0][1]:g[-1][2]]) + '\n', '\n' + '\n'.join(NEW[g[0][3]:g[-1][4]]) + '\n'))
def splice(d, name):      # the walls, floors and liquids need every change; the things' and skins' shaders hold only part of the source and get what they hold
    t = '\n' + d.decode('latin-1') + '\n'; assert '\r' not in t; n = 0
    for f, a, b in HUNKS:
        c = t.count(a); assert c == 1 or (c == 0 and '/rsqne/' not in name), (name, f, c, a[:300])
        if c: t = t.replace(a, b); n += 1
    print('  %s: %d of %d changes laid on' % (name, n, len(HUNKS))); return t[1:-1].encode('latin-1')
# TWO DEAD PICTURES (2026-12-22): every thing's entry bound RSTLFLZ and RSTLSKY, which no shader has read since the heights and the sky's light moved into others
import re
DEAD = re.compile(rb'\s+texture\s+"?flztex"?\s+"RSTLFLZ"\s+texture\s+"?skytex"?\s+"RSTLSKY"', re.I)
z = zipfile.ZipFile(sys.argv[1]); names = {i.filename for i in z.infolist()}
for k in list(REP) + list(GONE): assert k in names, 'not in his pack: ' + k
with zipfile.ZipFile(sys.argv[2], 'w', zipfile.ZIP_DEFLATED) as o:
    for i in z.infolist():
        if i.is_dir() or i.filename in GONE: continue
        d = z.read(i)
        if i.filename in REP: d = open(REP[i.filename], 'rb').read()
        elif i.filename.endswith('.fp') and b'bool RF_Mark(' in d: d = splice(d, i.filename)
        elif i.filename == 'MENUDEF.txt':
            nl = b'\r\n' if b'\r\n' in d else b'\n'; ls = d.split(nl); out = [l for l in ls if not any(m in l for m in MENU_OUT)]
            assert len(ls) - len(out) == len(MENU_OUT), 'menu rows not found'; d = nl.join(out)
        if os.path.basename(i.filename).lower().startswith('gldefs'): d = DEAD.sub(b'', d)
        o.writestr(i.filename, d)
# the tier lights' pack beside it: mklight.py <his> <out> <his tier pack> <out tier pack>
if len(sys.argv) > 4:
    zt = zipfile.ZipFile(sys.argv[3])
    with zipfile.ZipFile(sys.argv[4], 'w', zipfile.ZIP_DEFLATED) as o:
        for i in zt.infolist():
            if i.is_dir(): continue
            d = zt.read(i)
            if os.path.basename(i.filename).lower().startswith('gldefs'): d, k = DEAD.subn(b'', d); print('  %s: %d entries' % (i.filename, k))
            o.writestr(i.filename, d)
    print('wrote', sys.argv[4])
print('wrote', sys.argv[2])
