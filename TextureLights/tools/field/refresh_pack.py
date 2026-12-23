#!/usr/bin/env python3
"""refresh_pack.py <the shipped RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3> <the commit it was built from> <out pk3>      2026-12-23

GITD'S PACK BROUGHT UP TO THE SOURCE WITHOUT THE OWNER'S MOD FILES. build_all.sh needs his mods on disk only for the generated
lists (which sprites and walls get the light's shader). When the scripts, settings, menus, sounds or tips of TextureLights/
changed and the lists' tools and shaders did not, this puts the changed files in and takes the deleted ones out, under the
names merge_packs.py gives them. It stops if the pack's copy of a file is not the one that commit had: then something else
wrote it, and the whole build is the way. It stops too when a shader source or a generator changed since."""
import os, subprocess, sys, zipfile
HUB = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
pack, since, out = sys.argv[1:4]
git = lambda *a: subprocess.run(['git', '-C', HUB, *a], check=True, capture_output=True).stdout
RENAME = {'MENUDEF.txt': 'MENUDEF.rstl', 'CVARINFO.txt': 'CVARINFO.rstl', 'MAPINFO.txt': 'MAPINFO.rstl', 'language.rstips': 'language.rstltips'}
SKIP = ('docs/', 'tools/', 'README', 'FIELD_HANDOFF', 'build')
z = zipfile.ZipFile(pack)
files = {i.filename: z.read(i) for i in z.infolist() if not i.filename.endswith('/')}
if git('diff', '--name-only', since, '--', 'lab/fx_lab/experimental/gitd_experimental'):
    sys.exit('refresh_pack: Glow In The Dark\'s own source changed since %s: run the whole build' % since)
puts = dels = 0
for line in git('diff', '--name-status', '--no-renames', since, '--', 'TextureLights').decode().splitlines():
    s, f = line.split('\t'); r = f[len('TextureLights/'):]
    if r.endswith('.glsl') or r.startswith('tools/field/build_') and r.endswith('.py'):
        sys.exit('refresh_pack: %s changed since %s: run the whole build' % (r, since))
    if r.startswith(SKIP):
        continue
    if r == 'zscript.txt':
        sys.exit('refresh_pack: the include list changed: run merge_packs.py')
    n = r[len('pack/'):] if r.startswith('pack/') else r
    n = 'zscript/' + n if r.startswith('pack/') else RENAME.get(n, n)
    if s != 'A' and files.get(n) != git('show', '%s:%s' % (since, f)):
        sys.exit('refresh_pack: %s in the pack is not the one of %s' % (n, since))
    if s == 'D':
        del files[n]; dels += 1
    else:
        files[n] = open(os.path.join(HUB, f), 'rb').read(); puts += 1
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as o:
    for n in sorted(files):
        o.writestr(zipfile.ZipInfo(n, (2026, 12, 23, 0, 0, 0)), files[n], zipfile.ZIP_DEFLATED)
print('refreshed: %d files put in, %d taken out, %d in all -> %s' % (puts, dels, len(files), out))
