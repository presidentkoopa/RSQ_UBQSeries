#!/usr/bin/env python3
"""Python port of ToxicFrog's zspp (doom-mods), for reproducing Gun Bonsai's preprocessed .zsc files."""
import re, sys, os
src, dst = sys.argv[1], sys.argv[2]
dirname = re.sub(r'[^/]+$', '', src)
lines = []; ns = None; debug = False
AN = 'A-Za-z0-9'
for line in open(src, encoding='utf-8', newline='').read().split('\n'):
    line = line.rstrip('\r') if False else line
    if line.startswith('#namespace'):
        m = re.match(r'^#namespace (\S+);', line); assert m, line
        ns = m.group(1); lines.append('// ' + line)
    elif line.startswith('#debug on'):
        debug = True; lines.append('// ' + line)
    elif line.startswith('#debug off'):
        debug = False; lines.append('// ' + line)
    elif re.match(r'^#include "\./(.*)"', line):
        path = re.match(r'^#include "\./(.*)"', line).group(1)
        lines.append('#include "%s%s"' % (dirname, path))
    elif '::' in line and ns:
        l = ' ' + line
        l = re.sub(r'([^%s])::' % AN, lambda m: m.group(1) + ns + '_', l)
        l = re.sub(r'([%s])::' % AN, lambda m: m.group(1) + '_', l)
        lines.append(l[1:])
    else:
        lines.append(line)
lines.append('')
buf = '\n'.join(lines)
def balanced(s, i):  # s[i] == '('
    d = 0
    for j in range(i, len(s)):
        if s[j] == '(': d += 1
        elif s[j] == ')':
            d -= 1
            if d == 0: return j
    return -1
if (debug and not os.getenv('ZSPP_ELIDE_DEBUG')) or os.getenv('ZSPP_FORCE_DEBUG'):
    raise SystemExit('debug mode not ported (set ZSPP_ELIDE_DEBUG=1 to drop the DEBUG lines anyway)')
out = []; i = 0
pat = re.compile(r'\s*DEBUG\(')
while True:
    m = pat.search(buf, i)
    if not m: out.append(buf[i:]); break
    j = balanced(buf, m.end() - 1)
    if j < 0 or j + 1 >= len(buf) or buf[j + 1] != ';':
        out.append(buf[i:m.end()]); i = m.end(); continue
    out.append(buf[i:m.start()]); out.append(buf[m.start():j + 2].replace('\n', '\n//')); i = j + 2
buf = ''.join(out)
buf = re.sub(r'\s*MOD_VERSION\(\)', '"' + os.getenv('MOD_VERSION', '<unknown>') + '"', buf)
open(dst, 'w', encoding='utf-8', newline='').write(buf)
