#!/usr/bin/env python3
"""keep_all.py <mod folder> <PREFIX> [<zscript.txt name>]    every setting still asked by name goes through the mod's CvKeep

(structure lane, 2026-12-21) Puts the mod's stamped cvkeep.zs in (once), points every CVar.FindCVar / CVar.GetCVar in its
scripts at it, and turns String parameters that only carry a setting's name into Names. Same setting, same value, same
moment (see cvkeep_template.zs). Left alone: the generated menu files (rsmenu, rslook), comments, test tools. Run
tools/barecv.py after it: what can be read by its bare name costs nothing at all."""
import re, sys, os, subprocess
here = os.path.dirname(os.path.abspath(__file__)); mod, P = sys.argv[1:3]; main = os.path.join(mod, sys.argv[3] if len(sys.argv) > 3 else 'zscript.txt')
SKIP = ('rsmenu.zs', 'cvkeep.zs', 'rslook.zs', 'rsqmn_cvkeep.zs')   # the keeper itself must go on asking the engine
def walk():
    for d, _, fs in os.walk(mod):
        if re.search(r'/(tools|docs|test|original|rigtest)(/|$)', d.replace(os.sep, '/')): continue
        for f in fs:
            if f.lower().endswith(('.zs', '.zsc')) and f not in SKIP or os.path.join(d, f) == main: yield os.path.join(d, f)
n = 0
for p in walk():
    s = open(p, encoding='utf-8', errors='surrogateescape', newline='').read(); out = []; k = 0
    for l in s.split('\n'):
        i = l.find('//'); code, com = (l, '') if i < 0 else (l[:i], l[i:])
        code, a = re.subn(r'\bCVar\.FindCVar\(', P + '_CvKeep.Find(', code, flags=re.I); code, b = re.subn(r'\bCVar\.GetCVar\(', P + '_CvKeep.Get(', code, flags=re.I); k += a + b; out.append(code + com)
    if k: open(p, 'w', encoding='utf-8', errors='surrogateescape', newline='').write('\n'.join(out)); n += k
have = any('class ' + P + '_CvKeep' in open(os.path.join(d, f), encoding='utf-8', errors='replace').read() for d, _, fs in os.walk(mod) for f in fs if f == 'cvkeep.zs')
if not have:
    s = open(main, encoding='utf-8', errors='surrogateescape', newline='').read(); nl = '\r\n' if '\r\n' in s else '\n'
    m = re.search(r'^[ \t]*#include[ \t]+"([^"]+)"', s, re.M | re.I); sub = os.path.dirname(m[1]) if m else 'zscript'
    if not sub or not os.path.isdir(os.path.join(mod, sub)): sub = 'zscript'
    os.makedirs(os.path.join(mod, sub), exist_ok=True); out = sub + '/cvkeep.zs'
    subprocess.check_call(['sh', os.path.join(here, 'gen_cvkeep.sh'), P, os.path.join(mod, out)])
    line = '#include "%s"   // settings read by name, kept (tools/cvkeep)' % out + nl
    if m: s = s[:m.start()] + line + s[m.start():]
    else: v = re.search(r'^version[^\n]*\n', s, re.M | re.I); s = s[:v.end()] + line + s[v.end():]
    open(main, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(s)
print(mod, P, n, 'calls;', 'keeper was there' if have else 'keeper added: ' + out)
