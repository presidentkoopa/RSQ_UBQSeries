#!/usr/bin/env python3
"""names.py <changed file>... -- <every other folder that is loaded>...: words in the changed files that nothing declares, and calls with too many or too few arguments.
A rough reader (it knows no types): a line here is something to look at. The engine's own scripts: ZS=<folder>, default /tmp/qzs/zscript."""
import re, os, sys, glob
ZS = os.environ.get('ZS', '/tmp/qzs/zscript')
a = sys.argv[1:]; k = a.index('--'); changed, folders = a[:k], a[k + 1:] + [ZS]
rd = lambda p: open(p, encoding='utf-8', errors='replace').read()
def clean(s):
    s = re.sub(r'/\*.*?\*/', lambda m: re.sub(r'[^\n]', ' ', m.group()), s, flags=re.S)
    return re.sub(r'"(?:\\.|[^"\\\n])*"|//[^\n]*|\'[^\'\n]*\'', lambda m: '""' if m.group()[0] == '"' else "''" if m.group()[0] == "'" else '', s)
T = r'(?:[A-Za-z_]\w*(?:\s*<[^;(){}]*?>)?(?:\s*\[\s*\w*\s*\])?)'
files = set(changed)
for f in folders:
    files |= {p for p in glob.glob(f + '/**/*', recursive=True) if p.endswith(('.zs', '.zsc', 'zscript.txt')) and '/tools/' not in p} if os.path.isdir(f) else {f}
known, funcs = set(), {}
def args(s, i):                                                         # s[i] is '(': its arguments
    d, n, cur, out = 0, i, '', []
    while n < len(s):
        c = s[n]
        if c in '([{': d += 1
        if c in ')]}':
            d -= 1
            if d == 0: break
        if c == ',' and d == 1: out.append(cur); cur = ''
        elif not (d == 1 and c == '(' and n == i): cur += c
        n += 1
    if cur.strip(): out.append(cur)
    return out, n
for f in files:
    s = clean(rd(f))
    for m in re.finditer(r'\b(?:class|struct|enum|const|property|flagdef|mixin)\s+(\w+)', s, re.I): known.add(m.group(1).lower())
    for m in re.finditer(r'\benum\b[^{]*\{([^}]*)\}', s, re.I): known |= {w.lower() for w in re.findall(r'\b[A-Za-z_]\w*', m.group(1))}
    for m in re.finditer(r'(?<![\w.])' + T + r'\s+(\w+)\s*(?=[;,=\[)(:])', s): known.add(m.group(1).lower())
    for m in re.finditer(r'[;,{]\s*(?:[^;{}()]*,\s*)?(\w+)(?:\[\w*\])*\s*(?=[;,=])', s): known.add(m.group(1).lower())
    for m in re.finditer(r'(?:^|[;{}])[ \t\n]*((?:\w+[ \t]+|deprecated\([^)]*\)\s*|version\([^)]*\)\s*)*' + T + r'(?:\s*,\s*' + T + r')*)\s+(\w+)\s*\(', s, re.M):
        if re.search(r'\b(return|else|new|case|goto)\b', m.group(1)): continue
        p, e = args(s, m.end() - 1)
        t = s[e + 1:e + 40].lstrip()
        if not (t[:1] in '{;' or t[:5] == 'const'): continue
        p = [x for x in p if x.strip() and x.strip() != 'void']
        if p and not all(re.match(r'\s*(?:out|in|ref|\.\.\.|' + T + r')', x) and (len(x.split()) > 1 or '...' in x) for x in p): continue
        lo = sum('=' not in x and '...' not in x for x in p); hi = 99 if any('...' in x for x in p) else len(p)
        funcs.setdefault(m.group(2).lower(), set()).add((lo, hi)); known.add(m.group(2).lower())
for f in glob.glob('**/CVARINFO*', recursive=True): known |= {w.lower() for w in re.findall(r'\b(\w+)\s*=', rd(f))}
LANG = set('''if else for while do switch case default break continue return void int uint double float bool string name color sound state vector2 vector3 let class actor object self invoker super null true false
is dot cross out in static private protected virtual override native transient const extend version play ui clearscope action array map readonly struct enum random frandom random2 abs sin cos tan asin acos atan atan2 sqrt min max clamp floor ceil
exp log round size push pop delete clear copy move insert find resize append new x y z xy length unit format alignof sizeof stop loop wait goto states spawn tnt1 bright see melee missile pain death gettype getclass getclassname getparentclass foreach
byteat charat left mid right indexof rightindexof replace split toint todouble tolower toupper makelower makeupper include default bdestroyed pickup countof vectorangle deltaangle uservar consoleplayer playeringame players level gamestate font screen'''.split())
n = 0
for f in changed:
    s = clean(rd(f)); s = re.sub(r'\bstates\s*\{.*?\n\t?\}', '', s, flags=re.S | re.I)
    seen = set()
    for m in re.finditer(r'\b[A-Za-z_]\w*', s):
        w = m.group().lower()
        if w in LANG or w in known or w in seen or re.match(r'b[a-z]', w): continue
        seen.add(w); n += 1; print('%s:%d: nothing declares %s' % (f, s.count('\n', 0, m.start()) + 1, m.group()))
    for m in re.finditer(r'\b([A-Za-z_]\w*)\s*\(', s):
        w = m.group(1).lower()
        if w not in funcs or w in LANG: continue
        p, e = args(s, m.end() - 1)
        if not any(lo <= len(p) <= hi for lo, hi in funcs[w]):
            n += 1; print('%s:%d: %s with %d arguments; it takes %s' % (f, s.count('\n', 0, m.start()) + 1, m.group(1), len(p), sorted(funcs[w])))
print(n, 'to look at')
