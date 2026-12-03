#!/usr/bin/env python3
"""TEST ONLY. fntime.py in.pk3 out.pk3 path:Class.Func[:Func2] ...  inclusive timing of whole functions.
Each named method (in that class) gets a wrapper with its own name and signature that times a renamed copy.
Key: Class.Func(fn). Single return type only."""
import re, sys, zipfile
sys.path.insert(0, '/home/claude/work_tick/tools')
QUAL = r'(?:(?:override|virtual|static|clearscope|play|ui|private|protected|final|native|action|const|version\("[^"]*"\))\s+)*'
def body_end(t, i):
    d = 0; j = i
    while True:
        c = t[j]
        if c == '{': d += 1
        elif c == '}':
            d -= 1
            if d == 0: return j
        j += 1
from instrument_scan import strip_for_scan
def wrap(t, cls, fn):
    sc = strip_for_scan(t)
    c = re.search(r'\b(?:class|struct|extend\s+class|mixin\s+class)\s+' + cls + r'\b[^{]*\{', sc)
    if not c: raise SystemExit('no class ' + cls)
    cend = body_end(sc, c.end() - 1)
    pat = re.compile(r'(\n[ \t]*)(' + QUAL + r')([\w<>.]+(?:\s*<\s*[\w.]+\s*>)?)\s+' + fn + r'\s*\(([^)]*)\)\s*(const\s*)?\{', re.S)
    m = pat.search(sc, c.end(), cend)
    if not m:
        print('  skip (not found) %s.%s' % (cls, fn)); return t
    ind, qual, rt, params = m.group(1), m.group(2), m.group(3), t[m.start(4):m.end(4)]
    if re.search(r'\b(clearscope|ui|native|action)\b', qual) or 'out ' in params or 'in out' in params:
        print('  skip (scope) %s.%s' % (cls, fn)); return t
    names = []
    for p in params.split(','):
        p = p.split('=')[0].strip()
        if p: names.append(p.split()[-1])
    args = ', '.join(names)
    q2 = re.sub(r'\b(override|virtual)\s+', '', qual)
    pd = re.sub(r'=\s*[^,]+', '', params)   # the renamed copy takes every argument
    key = '%s.%s(fn)' % (cls, fn)
    if rt == 'void':
        w = '%s%svoid %s(%s) { double rsqft_t = MSTimeF(); RSQFT_%s(%s); RSQProf.Add("%s", MSTimeF() - rsqft_t); }' % (ind, qual, fn, params, fn, args, key)
    else:
        w = '%s%s%s %s(%s) { double rsqft_t = MSTimeF(); %s rsqft_r = RSQFT_%s(%s); RSQProf.Add("%s", MSTimeF() - rsqft_t); return rsqft_r; }' % (ind, qual, rt, fn, params, rt, fn, args, key)
    head = '%s%s%s RSQFT_%s(%s) %s{' % (ind, q2, rt, fn, pd, m.group(5) or '')
    return t[:m.start()] + w + head + t[m.end():]
def main():
    src, dst = sys.argv[1], sys.argv[2]
    specs = {}
    for a in sys.argv[3:]:
        p, cm = a.split(':', 1)
        specs.setdefault(p, []).append(cm)
    with zipfile.ZipFile(src) as zi, zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED) as zo:
        for info in zi.infolist():
            data = zi.read(info.filename)
            if info.filename in specs:
                t = data.decode('latin-1')
                for cm in specs[info.filename]:
                    cls, fns = cm.split('.', 1)
                    for fn in fns.split(':'): t = wrap(t, cls, fn)
                    print(info.filename, cls, fns.count(':') + 1)
                data = t.encode('latin-1')
            zo.writestr(info, data)
main()
