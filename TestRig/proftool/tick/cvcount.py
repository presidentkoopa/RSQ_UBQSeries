#!/usr/bin/env python3
"""TEST ONLY. cvcount.py in.pk3 out.pk3: every CVar.GetCVar( / CVar.FindCVar( call site -> RSQCvc.G / F with its site."""
import re, sys, zipfile
sys.path.insert(0, '/home/claude/work_tick/tools')
from instrument_scan import strip_for_scan
src, dst = sys.argv[1], sys.argv[2]; tag = src.rsplit('/', 1)[-1].replace('.pk3', '')
tot = 0
with zipfile.ZipFile(src) as zi, zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED) as zo:
    for info in zi.infolist():
        data = zi.read(info.filename)
        n = info.filename.lower()
        if not info.is_dir() and (n.endswith('.zs') or n.endswith('.zsc') or n.rsplit('/', 1)[-1].startswith('zscript')):
            t = data.decode('latin-1'); sc = strip_for_scan(t)
            edits = []
            for m in re.finditer(r'\bCVar\s*\.\s*(GetCVar|FindCVar)\s*\(', sc):
                line = sc[:m.start()].count('\n') + 1
                site = '%s:%s:%d' % (tag, info.filename.rsplit('/', 1)[-1], line)
                edits.append((m.start(), m.end(), 'RSQCvc.%s("%s", ' % ('G' if m.group(1) == 'GetCVar' else 'F', site)))
            for s, e, r in reversed(edits): t = t[:s] + r + t[e:]
            tot += len(edits); data = t.encode('latin-1')
        zo.writestr(info, data)
print(tag, tot, 'sites')
