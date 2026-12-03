#!/usr/bin/env python3
"""apply_cvkeep.py <repo> <ModDir> [--dry]: generate <P>_CvKeep beside the mod's lookup.zs (tools/cvkeep/gen_cvkeep.sh),
#include it after the lookup's include, and route CVar.FindCVar( / CVar.GetCVar( through it in every hand-written
ZScript file of the mod (generated copies -- a header naming a tools/ template or GENERATED -- are left alone)."""
import re, sys, os, subprocess, glob
repo, mod = sys.argv[1], sys.argv[2]; dry = '--dry' in sys.argv
root = os.path.join(repo, mod)
zt = os.path.join(root, 'pk3/zscript.txt') if mod == 'VisualRewards' else os.path.join(root, 'zscript.txt')
base = os.path.dirname(zt)
s = open(zt, newline='').read()
m = re.search(r'#include\s+"([^"]*lookup\.zs)"[^\n]*\((?:\w+)_Lookup|#include\s+"([^"]*lookup\.zs)"\s*//\s*(\w+)_Lookup', s)
m = re.search(r'(#include\s+"([^"]*lookup\.zs)"\s*//\s*(\w+)_Lookup[^\n]*\n)', s)
line, lpath, P = m.group(1), m.group(2), m.group(3)
kpath = lpath.replace('lookup.zs', 'cvkeep.zs')
nl = '\r\n' if '\r\n' in s else '\n'
inc = '#include "%s"   // %s_CvKeep: settings by name, each cvar object looked up once and kept (tools/cvkeep)' % (kpath, P)
if inc not in s:
    s = s.replace(line, line.rstrip('\r\n') + nl + inc + nl, 1)
def generated(t):
    h = '\n'.join(t.split('\n')[:3])
    return 'GENERATED' in h or '_template.zs' in h or 'written by tools/' in h
files = [f for f in glob.glob(base + '/zscript/**/*.zs', recursive=True)] + [zt]
tot = 0; touched = []
for f in files:
    t = s if f == zt else open(f, newline='', errors='surrogateescape').read()
    if f != zt and generated(t): continue
    n = len(re.findall(r'\bCVar\.(?:FindCVar|GetCVar)\(', t))
    if not n: 
        if f == zt and not dry: open(zt, 'w', newline='').write(s)
        continue
    t = re.sub(r'\bCVar\.FindCVar\(', P + '_CvKeep.Find(', t); t = re.sub(r'\bCVar\.GetCVar\(', P + '_CvKeep.Get(', t)
    tot += n; touched.append('%s(%d)' % (os.path.relpath(f, root), n))
    if f == zt: s = t
    if not dry: open(f, 'w', newline='', errors='surrogateescape').write(t)
if not dry:
    open(zt, 'w', newline='').write(s)
    subprocess.run(['sh', os.path.join(repo, 'tools/cvkeep/gen_cvkeep.sh'), P, os.path.join(base, kpath)], check=True)
print(mod, P, kpath, tot, ' '.join(touched))
