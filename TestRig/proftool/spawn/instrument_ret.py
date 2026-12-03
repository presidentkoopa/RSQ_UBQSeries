#!/usr/bin/env python3
"""TEST ONLY. Where each spawn-side hook leaves, and what each way out costs: every `return;` in a WorldThingSpawned /
CheckReplacement / WorldThingDestroyed override becomes `{ RSQRet.Hit("Class.Hook:line", MSTimeF() - t0); return; }`
(t0 taken as the body starts) and the end of the body counts as "Class.Hook:end". RSQRet (ret_probe_zscript.txt, load it
first as its own pk3) prints `RSQRET <count> <us per call> <Class.Hook:line>` every 350 tics; the line is the original
file's. Usage: python3 -I instrument_ret.py in.pk3 out.pk3"""
import re, sys, zipfile
sys.path.insert(0, __import__("os").path.join(__import__("os").path.dirname(__file__), ".."))
from instrument import strip_for_scan, is_code, CLASS_RE
HOOKS = ['WorldThingSpawned', 'WorldThingDestroyed', 'CheckReplacement']

def instrument(text):
    scan = strip_for_scan(text)
    decls = [(m.start(), m.group(1)) for m in CLASS_RE.finditer(scan)]
    pat = re.compile(r'override\s+void\s+(' + '|'.join(HOOKS) + r')\s*\([^)]*\)\s*\{', re.S)
    edits = []
    for m in pat.finditer(scan):
        cls = None
        for pos, name in decls:
            if pos < m.start(): cls = name
            else: break
        hook = m.group(1)
        hk = {'WorldThingSpawned': 'WTS', 'WorldThingDestroyed': 'WTD', 'CheckReplacement': 'CR'}[hook]
        i = m.end() - 1; d = 0; j = i
        while True:
            c = scan[j]
            if c == '{': d += 1
            elif c == '}':
                d -= 1
                if d == 0: break
            j += 1
        for r in re.finditer(r'\breturn\s*;', scan[i:j]):
            s = i + r.start(); ln = scan[:s].count('\n') + 1
            edits.append((s, i + r.end(), '{ RSQRet.Hit("%s.%s:%d", MSTimeF() - rsqret_t); return; }' % (cls, hk, ln)))
        edits.append((j, j, ' RSQRet.Hit("%s.%s:end", MSTimeF() - rsqret_t); ' % (cls, hk)))
        edits.append((i + 1, i + 1, ' double rsqret_t = MSTimeF(); '))
    for s, e, r in sorted(edits, reverse=True):
        text = text[:s] + r + text[e:]
    return text, len(edits)

def main():
    src, dst = sys.argv[1], sys.argv[2]
    total = 0
    with zipfile.ZipFile(src) as zi, zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED) as zo:
        for info in zi.infolist():
            data = zi.read(info.filename)
            if not info.is_dir() and is_code(info.filename):
                t, n = instrument(data.decode('latin-1')); total += n; data = t.encode('latin-1')
            zo.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
    print('%s: %d exits counted' % (src.rsplit('/', 1)[-1], total))

if __name__ == '__main__':
    main()
