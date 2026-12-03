#!/usr/bin/env python3
"""methods.py file Class: the class's method names (single return type, not constructors of states)."""
import re, sys
sys.path.insert(0, '/home/claude/work_tick/tools')
from instrument_scan import strip_for_scan
t = strip_for_scan(open(sys.argv[1], errors='replace').read())
c = re.search(r'\b(?:class|mixin\s+class|struct)\s+' + sys.argv[2] + r'\b[^{]*\{', t)
d = 0; j = c.end() - 1
while True:
    if t[j] == '{': d += 1
    elif t[j] == '}':
        d -= 1
        if d == 0: break
    j += 1
body = t[c.end():j]
QUAL = r'(?:(?:override|virtual|static|clearscope|play|ui|private|protected|final|native|action|const)\s+)*'
names = []
for m in re.finditer(r'\n[ \t]*' + QUAL + r'([\w<>.]+)\s+(\w+)\s*\([^)]*\)\s*(?:const\s*)?\{', body):
    if m.group(2) in ('if', 'for', 'while', 'switch', 'return'): continue
    if 'override' in body[m.start():m.start(2)]: continue
    names.append(m.group(2))
print(':'.join(dict.fromkeys(names)))
