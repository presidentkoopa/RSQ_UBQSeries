#!/usr/bin/env python3
"""Rip's rows in F1, from his own Help. ONE place for the words: HTEXT in Companion/zscript/rsqco/help.zs.

    python3 Companion/tools/f1_rows.py          writes the RIP rows of design/controls/F1_CORE.md (tables Tab and Explain) and
                                                RowsCoreRip in Controls/zscript/rsqct/howto_data.zs
    python3 Companion/tools/f1_rows.py check    says what would change, writes nothing; exit 1 when something would

Never runs the generator over howto.zs (it has hand-made fixes the generator lacks).
"""
import os, re, sys
HUB = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SECS = ["ORDERS", "HAND SIGNS", "GOING DOWN", "HIS SIGNALS", "FIGHT HIM"]
P = lambda *a: os.path.join(HUB, *a)
rd = lambda p: open(p, encoding='utf-8').read()

rows = [m.group(1).split('|') for m in re.finditer(r'^\t\t"(\d\|[^"]*)"', rd(P('Companion/zscript/rsqco/help.zs')), re.M)]
rows = [(SECS[int(k)], do, say) for k, do, say in rows]
assert len(rows) > 20 and len({r[1] for r in rows}) == len(rows)
for r in rows:
    assert r[1] == r[1].upper() and r[2] == r[2].upper() and '~' not in r[2], r

core = P('design/controls/F1_CORE.md')
a = rd(core)
b = re.sub(r'(?:^\| RIP \| Companion \|.*\n)+', lambda m: ''.join('| RIP | Companion | %s | %s | | |\n' % r[:2] for r in rows), a, flags=re.M)
i = b.index('| Explain | Words |\n|---|---|\n') + len('| Explain | Words |\n|---|---|\n')
j = i
while b.startswith('|', j): j = b.index('\n', j) + 1
b = b[:i] + ''.join('| %s | %s |\n' % r[1:] for r in rows) + b[j:]

data = P('Controls/zscript/rsqct/howto_data.zs')
c = rd(data)
i = c.index('\t{\n', c.index('static void RowsCoreRip')) + 3
j = c.index('\t}\n', i)
d = c[:i] + ''.join('\t\tr.Push("%s||%s||||%s||RSQCO_Handler");\n' % r for r in rows) + c[j:]
changed = [n for n, x, y in (('F1_CORE.md', a, b), ('howto_data.zs', c, d)) if x != y]
print('%d rows; %s' % (len(rows), 'changes: ' + ', '.join(changed) if changed else 'nothing to change'))
if sys.argv[1:] == ['check']: sys.exit(1 if changed else 0)
open(core, 'w', encoding='utf-8').write(b); open(data, 'w', encoding='utf-8').write(d)
