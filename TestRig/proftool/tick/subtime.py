#!/usr/bin/env python3
"""TEST ONLY. subtime.py in.pk3 out.pk3 path/in/pk3:Class.Method[:Method2...] ...
Wraps every plain call statement at the top level of the method's body ("Foo(...);", "x = Foo(...);")
with MSTimeF() timing reported to RSQProf as Class.Method/<line text>. Also wraps whole for/while/if
blocks that start at the top level if their header line is given via +N (line numbers within the body)."""
import re, sys, zipfile
def find_body(t, cls, meth):
    c = re.search(r'\bclass\s+' + cls + r'\b', t)
    if not c: raise SystemExit('no class ' + cls)
    m = re.compile(r'\b(?:override\s+)?(?:\w+\s+)+' + meth + r'\s*\([^)]*\)\s*(?:const\s*)?\{', re.S).search(t, c.end())
    if not m: raise SystemExit('no method ' + meth)
    i = m.end() - 1; d = 0; j = i
    while True:
        ch = t[j]
        if ch == '{': d += 1
        elif ch == '}':
            d -= 1
            if d == 0: break
        j += 1
    return i + 1, j
def wrap(t, cls, meth):
    s, e = find_body(t, cls, meth)
    body = t[s:e]
    lines = body.split('\n'); out = []; d = 0; n = 0; blk = None
    for ln in lines:
        code = re.sub(r'//.*', '', ln)
        if d == 0 and blk is None and re.match(r'^\s*(for|while)\s*\(', code):
            blk = '%s.%s/%s' % (cls, meth, code.strip()[:50].replace('"', "'"))
            ln = '{ double rsqst_b = MSTimeF(); ' + ln; n += 1
            d += code.count('{') - code.count('}')
            opened = '{' in code
            if d == 0 and (opened or code.rstrip().endswith(';')): ln = ln + ' RSQProf.Add("%s", MSTimeF() - rsqst_b); }' % blk; blk = None
            out.append(ln); continue
        if blk is not None:
            d += code.count('{') - code.count('}')
            opened = opened or '{' in code
            if d == 0 and (opened or code.rstrip().endswith(';')): ln = ln + ' RSQProf.Add("%s", MSTimeF() - rsqst_b); }' % blk; blk = None
            out.append(ln); continue
        if d == 0 and re.match(r'^\s*(?:[\w.]+\s*(?:\+?=)\s*)?(?:let\s+)?[\w.]+\(.*\);\s*$', code) and not re.match(r'^\s*(?:return|if|let|for|while)\b', code) and code.count('(') == code.count(')'):
            key = '%s.%s/%s' % (cls, meth, code.strip()[:50].replace('"', "'"))
            ln = '{ double rsqst_t = MSTimeF(); %s RSQProf.Add("%s", MSTimeF() - rsqst_t); }' % (code.strip(), key); n += 1
        d += code.count('{') - code.count('}')
        out.append(ln)
    return t[:s] + '\n'.join(out) + t[e:], n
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
                    cls, meths = cm.split('.', 1)
                    for meth in meths.split(':'):
                        t, n = wrap(t, cls, meth); print(info.filename, cls, meth, n, 'wrapped')
                data = t.encode('latin-1')
            zo.writestr(info, data)
main()
