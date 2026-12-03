#!/usr/bin/env python3
"""rewrite_c.py file Class Old=New,... : in the class's NON-STATIC methods, call sites Old( -> New( (not after '.' or a word char)."""
import re, sys
sys.path.insert(0, '/home/claude/work_tick/tools')
from instrument_scan import strip_for_scan
f, cls, pairs = sys.argv[1], sys.argv[2], dict(p.split('=') for p in sys.argv[3].split(','))
t = open(f, errors='replace').read(); sc = strip_for_scan(t)
c = re.search(r'\bclass\s+' + cls + r'\b[^{]*\{', sc)
def end(s, i):
    d = 0; j = i
    while True:
        if s[j] == '{': d += 1
        elif s[j] == '}':
            d -= 1
            if d == 0: return j
        j += 1
cend = end(sc, c.end() - 1)
i = c.end(); d = 1; meths = []
mpat = re.compile(r'((?:(?:override|virtual|static|clearscope|play|ui|private|protected|final|action|transient)\s+)*)([\w<>.,\s]+?)\s+(\w+)\s*\(([^)]*)\)\s*(const\s*)?\{', re.S)
while i < cend:
    if sc[i].isspace(): i += 1; continue
    m = mpat.match(sc, i)
    if d == 1 and m and not re.match(r'\s*(if|for|while|switch|return)\b', sc[i:i+10]):
        b = m.end() - 1; e = end(sc, b)
        meths.append((m.group(3), 'static' in m.group(1), b, e)); i = e + 1; continue
    ch = sc[i]
    if ch == '{': d += 1
    elif ch == '}': d -= 1
    i += 1
hp = re.compile(r'(?<![\w.])(' + '|'.join(pairs) + r')(\s*\()')
edits = []
for name, st, b, e in meths:
    if st: continue
    for m in hp.finditer(sc, b, e): edits.append((m.start(1), m.end(1), pairs[m.group(1)]))
for s, e, r in reversed(edits): t = t[:s] + r + t[e:]
open(f, 'w').write(t)
print('%d call sites rewritten' % len(edits))
