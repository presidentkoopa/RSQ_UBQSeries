#!/usr/bin/env python3
"""gore_patch_pack.py <shipped RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3> <commit before Gore Light> <out pk3>     2026-12-23

GORE LIGHT PUT INTO THE SHIPPED LIGHTING PACK WITHOUT THE WHOLE BUILD. Gore Light (build_field.py) changes nothing in the
programs the pack already has: it adds ONE program (shaders/rstl/field_gore.fp), points the gore sprites' lines of the
mods' list at it, and changes field.zs, the settings, the menu and the tips. So the whole build's result is the shipped
pack with exactly those files changed. This does that and nothing else, and it stops when
  - the pack's thing program is not what the generator writes today (then the pack is older than the shader source), or
  - the pack's copy of a file it would replace is not the file of <commit before> (then something else wrote it).
The gore names come from the folder's own filter/doom/GLDEFS.rstlmods (build_things.py's output on the owner's mods)."""
import os, re, subprocess, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); TL = os.path.join(HERE, '..', '..'); HUB = os.path.join(TL, '..')
pack, since, out = sys.argv[1:4]
git = lambda *a: subprocess.run(['git', '-C', HUB, *a], check=True, capture_output=True).stdout
z = zipfile.ZipFile(pack); infos = [i for i in z.infolist()]; files = {i.filename: z.read(i) for i in infos if not i.filename.endswith('/')}
rd = lambda r: open(os.path.join(TL, r), 'rb').read()
if files['shaders/rstl/field_thing.fp'] != rd('shaders/rstl/field_thing.fp'): sys.exit('gore_patch_pack: the pack\'s thing program is not the generator\'s: run the whole build')
SWAP = {'zscript/rstl/field.zs': 'zscript/rstl/field.zs', 'CVARINFO.txt': 'CVARINFO.rstl', 'MENUDEF.txt': 'MENUDEF.rstl', 'language.rstips': 'language.rstltips'}
for src, dst in SWAP.items():
    was = git('show', '%s:TextureLights/%s' % (since, src))
    if files.get(dst) != was: sys.exit('gore_patch_pack: the pack\'s %s is not %s of %s: run the whole build' % (dst, src, since))
    files[dst] = rd(src)
gore = set(re.findall(r'^HardwareShader Sprite "([^"]+)" \{ Shader "shaders/rstl/field_gore\.fp"', rd('filter/doom/GLDEFS.rstlmods').decode('latin1'), re.M))
n = 0; lines = files['filter/doom/GLDEFS.rstlmods'].decode('latin1').split('\n')
for i, l in enumerate(lines):
    m = re.match(r'HardwareShader Sprite "([^"]+)" \{ Shader "shaders/rstl/field_thing\.fp"', l)
    if m and m.group(1) in gore: lines[i] = l.replace('shaders/rstl/field_thing.fp', 'shaders/rstl/field_gore.fp', 1); n += 1
files['filter/doom/GLDEFS.rstlmods'] = '\n'.join(lines).encode('latin1')
files['shaders/rstl/field_gore.fp'] = rd('shaders/rstl/field_gore.fp')
order = [i.filename for i in infos if not i.filename.endswith('/')] + ['shaders/rstl/field_gore.fp']
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as o:
    for name in order:
        zi = zipfile.ZipInfo(name, date_time=(2026, 12, 23, 0, 0, 0)); zi.compress_type = zipfile.ZIP_DEFLATED; zi.external_attr = 0o644 << 16
        o.writestr(zi, files[name])
print('gore_patch_pack: %d gore lines of %d named, %d files replaced, 1 added -> %s' % (n, len(gore), len(SWAP) + 1, out))
