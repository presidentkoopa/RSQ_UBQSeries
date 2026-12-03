#!/usr/bin/env python3
"""sites.py file Class helper1,helper2,...: call sites of the helpers inside the class's methods, per method, static or not."""
import re, sys
sys.path.insert(0, '/home/claude/work_tick/tools')
from instrument_scan import strip_for_scan
f, cls, helpers = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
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
# methods: at class depth 1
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
hp = re.compile(r'(?<![\w.])(' + '|'.join(helpers) + r')\s*\(')
tot = {}
for name, st, b, e in meths:
    n = len(hp.findall(sc, b, e))
    if n: print('%-28s %-7s %3d  line %d' % (name, 'static' if st else 'inst', n, sc[:b].count('\n') + 1))
