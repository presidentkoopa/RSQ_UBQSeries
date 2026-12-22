#!/usr/bin/env python3
# merge_packs.py <merged Glow In The Dark pk3> <Texture Lights pk3> <out pk3>          2026-12-19
#
# ONE PACK (owner 2026-12-19 01:45: "let's go on the merge"; LOOKS_PROFILES_AND_MERGE_CONCEPT.md section 6). Texture
# Lights folded into Glow In The Dark: the field's light was already drawn inside Glow In The Dark's own shaders, both
# packs carried the same shader files and canvas lines and had to be replaced together. This writes one pk3 that holds
# both. Load it WITHOUT RSQ Texture Lights (either pack of it): the same classes twice will not start.
# Every setting keeps its name, so nobody's settings reset. The menus are still two pages; one page comes with the Looks.
#   - a file only one of them has: copied
#   - the same file in both, byte for byte (the shaders): once
#   - a lump both have under the same name: Texture Lights' goes in under its own ending (the engine reads a lump by
#     its name, whatever follows the dot): CVARINFO.rstl, MENUDEF.rstl, MAPINFO.rstl, LANGUAGE.rstltips ...
#   - zscript.txt: one file, Glow In The Dark's with Texture Lights' includes after it
#   - ANIMDEFS.rstlfield (the canvases, declared for a Glow In The Dark alone): left out, Texture Lights' own declares them
import sys, zipfile
gd, tl, out = sys.argv[1:4]
zg, zt = zipfile.ZipFile(gd), zipfile.ZipFile(tl)

# THE GLOBAL STYLES (owner 2026-12-19 02:13; tools/rsmenu/gen_rslook.py has the table): Glow In The Dark's own copy of
# the row is in his pack, which this build only patches, so its four parts are put right here: the table
# (tools/field/gitd_rslook.zs, a copy of the generator's output), the row's choices, its tip, and the two defaults
# that make a fresh install and Reset All land on the first style, Doom Arcade.
import os, re
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import style_rows   # the Global Style rows, the same block on every mod's page (three slots, the part rows, Random, Print)
def one(s, pat, rep, what):
    s2, n = re.subn(pat, lambda m: rep, s, count=1, flags=re.S)
    if n != 1: raise SystemExit('merge: could not patch ' + what)
    return s2
def looks(name, data):
    k = name.lower()
    if k == 'zscript/rsqgd/rslook.zs': return open(os.path.join(here, 'gitd_rslook.zs'), 'rb').read()
    if k == 'zscript/rsqgd/handler.zs':
        # THE LIFE FLASH ONLY WHEN THERE WAS ONE (2026-12-19; the same change is in the source handler.zs): lfEnd is 0 until
        # RSQ Score spends a life, and "lfEnd + LF_SETTLE > maptime" was true for the first 35 tics of every map, so a map
        # opened in the flash's gray and a look with steady rooms (Variety off) stayed gray until a savegame load.
        t = data.decode('latin1')
        if 'lfEnd > 0 &&' not in t:
            t = t.replace('lfEnd + LF_SETTLE > Level.maptime - 2', '(lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime - 2)')
            t = t.replace('if (lfEnd + LF_SETTLE > Level.maptime) LifeFlash(c, hh, ownC);', 'if (lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime) LifeFlash(c, hh, ownC);')
            t = t.replace('|| lfEnd + LF_SETTLE > Level.maptime ||', '|| (lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime) ||')
            t = t.replace('if (tintUntil > Level.maptime || lfEnd + LF_SETTLE > Level.maptime) return true;', 'if (tintUntil > Level.maptime || (lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime)) return true;')
            t = t.replace('if (tintUntil == now || lfEnd + LF_SETTLE == now) dirty = true;', 'if (tintUntil == now || (lfEnd > 0 && now >= lfEnd + LF_SETTLE && now <= lfEnd + LF_SETTLE + 2)) dirty = true;')
            if t.count('lfEnd > 0 &&') != 6: raise SystemExit('merge: could not patch the life flash in handler.zs (%d of 6)' % t.count('lfEnd > 0 &&'))
        return t.encode('latin1')
    if k == 'menudef.txt': return style_rows.menudef('RSQGD', data.decode()).encode()
    if k == 'language.rstips': return style_rows.rstips('RSQGD', data.decode()).encode()
    if k == 'cvarinfo.txt':
        return style_rows.cvarinfo('RSQGD', one(data.decode(), r'nosave int rsqgd_profile = 2;', 'nosave int rsqgd_profile = 1;', 'the profile default')).encode()
    if k == 'cvarinfo.ddz': return one(data.decode(), r'nosave int ddz_mode = 10;', 'nosave int ddz_mode = 11;', 'the darkness default').encode()
    return data
zo = zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED)
names = {}
for it in zg.infolist():
    if it.filename == 'ANIMDEFS.rstlfield' or it.filename.endswith('/'): continue
    names[it.filename.lower()] = zg.read(it)
skip = ('tools/', 'README', 'FIELD_HANDOFF', 'CLAUDE.md', 'docs/', 'build')
renamed, same, added = [], 0, 0
zs_extra = ''
for it in zt.infolist():
    n = it.filename
    if n.endswith('/') or n.startswith(skip): continue
    data = zt.read(it)
    k = n.lower()
    if k == 'zscript.txt':
        zs_extra = '\n// ---- RSQ Texture Lights, merged in (tools/field/merge_packs.py) ----\n' + '\n'.join(l for l in data.decode().split('\n') if l.strip().startswith('#include')) + '\n'
        continue
    if k in names:
        if names[k] == data: same += 1; continue
        if '/' in n: raise SystemExit('merge: both packs have %s and they differ' % n)
        base = n.split('.')[0]
        n2 = base + ('.rstltips' if k.endswith('.rstips') else '.rstl')
        if n2.lower() in names: raise SystemExit('merge: %s is taken' % n2)
        renamed.append('%s -> %s' % (n, n2)); n = n2; k = n.lower()
    names[k] = data; added += 1
    zo.writestr(n, data)
for it in zg.infolist():
    if it.filename == 'ANIMDEFS.rstlfield' or it.filename.endswith('/'): continue
    data = zg.read(it)
    if it.filename.lower() == 'zscript.txt': data = (data.decode().rstrip('\n') + '\n' + zs_extra).encode()
    data = looks(it.filename, data)
    zo.writestr(it.filename, data)
zo.close()
print('merged: %d files of Texture Lights added, %d the same in both, renamed: %s' % (added, same, ', '.join(renamed) or 'none'))
