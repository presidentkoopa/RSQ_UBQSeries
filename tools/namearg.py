#!/usr/bin/env python3
"""namearg.py [-n] <mod folder>...     a reader function's `String` argument becomes a `Name` (structure lane, 2026-12-21)

WHY (design/ENGINE_COST_RULEBOOK.md, 2): a String handed to something that wants a Name is searched for among the engine's ~90,000
names at every call; a name written in the code and handed on as a Name was made once, when the game loaded.
HOW: an argument is changed only when every use of it in the function hands it straight on to something that takes a Name:
the mod's keeper, CVar.GetCVar / FindCVar, a native that takes a class or an item by name, or a function of the mod whose argument
there is a Name already (so chains convert from the bottom up, round after round). Virtual functions and overrides are left alone.
-n: only say what would change."""
import re, sys, os, collections
dry = '-n' in sys.argv; dirs = [a for a in sys.argv[1:] if a != '-n']
def blank(s):      # comments and strings out, places kept
    return re.sub(r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\\n])*"|\'[^\'\n]*\'', lambda m: ('"' + ' ' * (len(m[0]) - 2) + '"') if m[0][0] == '"' and len(m[0]) > 1 else ("'" + ' ' * (len(m[0]) - 2) + "'") if m[0][0] == "'" and len(m[0]) > 1 else re.sub(r'[^\n]', ' ', m[0]), s, flags=re.S)
def close(b, i, o='{', c='}'):
    d = 1
    while d and i < len(b): d += (b[i] == o) - (b[i] == c); i += 1
    return i
FN = re.compile(r'^[ \t]*((?:[A-Za-z_][\w<>]*(?:[ \t]*,[ \t]*[A-Za-z_][\w<>]*)*[ \t]+)+)([A-Za-z_]\w*)[ \t]*\(([^(){};]*(?:\([^()]*\)[^(){};]*)*)\)\s*(?:const\s*)?\{', re.M)
def args(b, i):      # the arguments of a call whose "(" ends at i: their (start, end)
    d = 0; st = i; out = []
    while i < len(b):
        ch = b[i]
        if ch in '([{': d += 1
        elif ch in ')]}':
            if d == 0: out.append((st, i)); return out
            d -= 1
        elif ch == ',' and d == 0: out.append((st, i)); st = i + 1
        i += 1
    return out
NATIVE = {('CVar', 'GetCVar'): {0}, ('CVar', 'FindCVar'): {0}}; total = 0
for D in dirs:
    fs = [os.path.join(d, f) for d, _, x in os.walk(D) for f in x if (f.endswith(('.zs', '.zsc')) or (f.lower().startswith('zscript') and f.endswith('.txt'))) and '/.git' not in d and '/tools' not in d and '/docs' not in d and '/test' not in d]
    T = {p: open(p, 'rb').read().decode('utf-8', 'surrogateescape') for p in fs}; n0 = 0
    while True:
        F = []; kinds = collections.defaultdict(set)      # function name (lower) -> set of its argument type tuples
        B = {p: blank(s) for p, s in T.items()}
        for p, b in B.items():
            for m in FN.finditer(b):
                if re.match(r'\s*(return|else|if|while|for|switch|new)\b', m[1]): continue
                ps = args(b, m.start(3)) if m[3].strip() else []; ty = []
                for a, e in ps:
                    q = re.match(r'\s*(?:(?:in|out|ref)\s+)*([A-Za-z_][\w<>]*)\s+([A-Za-z_]\w*)', b[a:e]); ty.append((q[1].lower(), q[2], a + q.start(1)) if q else ('?', '', a))
                kinds[m[2].lower()].add(tuple(t[0] for t in ty)); F.append((p, m, ty))
        ed = collections.defaultdict(list)
        for p, m, ty in F:
            if re.search(r'\b(virtual|override|action)\b', m[1], re.I): continue
            b = B[p]; end = close(b, m.end())
            for i, (t, x, at) in enumerate(ty):
                if t != 'string': continue
                if re.search('menu|look|rows', p.split('/')[-1]) or m[2] == 'Init': continue      # (menu labels: a Name is shown in the capitals of whoever used that word first)
                uses = [u for u in re.finditer(r'\b%s\b' % re.escape(x), b[m.end():end], re.I)]; ok = bool(uses); sink = False
                for u in uses:
                    # the call this use stands alone in
                    k = m.end() + u.start(); j = k - 1; dd = 0
                    if re.search(r'\bclass\s*<\s*\w+\s*>\s*\w+\s*=\s*$', b[max(0, k - 90):k], re.I) and re.match(r'\s*;', b[k + len(x):]): sink = True; continue      # class<X> c = n;
                    while j > m.end() and not (b[j] == '(' and dd == 0): dd += (b[j] in ')]') - (b[j] in '(['); j -= 1
                    q = re.search(r'(?:([A-Za-z_]\w*)\s*\.\s*)?([A-Za-z_]\w*)\s*$', b[:j]); al = args(b, j + 1) if q else []
                    ix = next((n for n, (s, e) in enumerate(al) if b[s:e].strip().lower() == x.lower() and s <= k < e), None)
                    if q is None or ix is None: ok = False; break
                    cl, fn = q[1] or '', q[2]
                    if (cl.endswith('_CvKeep') and fn in ('Get', 'Find') or cl.endswith('_Lookup') and fn == 'Find') and ix == 0: sink = True; continue
                    if (cl, fn) in NATIVE and ix in NATIVE[cl, fn]: sink = True; continue
                    ks = kinds.get(fn.lower(), ())
                    if ks and fn.lower() not in ('find', m[2].lower()) and not cl.endswith('_CvKeep') and all(len(z) > ix and z[ix] == 'name' for z in ks): sink = True; continue
                    if not cl and fn.lower() == m[2].lower() and ix == i: continue      # itself
                    ok = False; break
                if ok and sink: ed[p].append((at, m[2], x))
        if not ed: break
        for p, l in ed.items():
            s = T[p]
            for at, f, x in sorted(l, reverse=True): assert s[at:at + 6].lower() == 'string'; s = s[:at] + 'Name' + s[at + 6:]; n0 += 1; print('  ', p, f, x)
            T[p] = s
            if not dry: open(p, 'wb').write(s.encode('utf-8', 'surrogateescape'))
    # A CHOICE BETWEEN WRITTEN NAMES, `Flag(h == 0 ? "a" : "b", p)`: the choice is a String, made a Name at every call. Written 'a' : 'b'
    # both are Names when the game loads. Only where the callee's argument is a Name in every function of that name.
    n1 = 0; B = {p: blank(s) for p, s in T.items()}; kinds = collections.defaultdict(set)
    for p, b in B.items():
        for m in FN.finditer(b):
            if re.match(r'\s*(return|else|if|while|for|switch|new)\b', m[1]): continue
            ty = []
            for a, e in (args(b, m.start(3)) if m[3].strip() else []):
                q = re.match(r'\s*(?:(?:in|out|ref)\s+)*([A-Za-z_][\w<>]*)\s+([A-Za-z_]\w*)', b[a:e]); ty.append(q[1].lower() if q else '?')
            kinds[m[2].lower()].add(tuple(ty))
    for p, b in B.items():
        s = T[p]; ed = []
        for m in re.finditer(r'(?:([A-Za-z_]\w*)\s*\.\s*)?\b([A-Za-z_]\w*)\s*\(', b):
            ks = kinds.get(m[2].lower(), ()); kp = (m[1] or '').endswith('_CvKeep') and m[2] in ('Get', 'Find')
            if not ks and not kp or m[2].lower() == 'init': continue
            for ix, (a, e) in enumerate(args(b, m.end())):
                if not ((kp and ix == 0) or (ks and not kp and m[2].lower() not in ('find', 'get') and all(len(z) > ix and z[ix] == 'name' for z in ks))): continue
                t = s[a:e]; q = b[a:e].find('?')
                if q < 0 or '..' in b[a:e]: continue
                tail = t[q:]
                if not re.fullmatch(r'[\w\s?:()=!<>&|.\-]*', re.sub(r'"\w+"', '', tail)) or not re.search(r'"\w+"', tail): continue
                if re.search(r'[=!~]=\s*"', tail): continue
                for l in re.finditer(r'"(\w+)"', tail): ed.append((a + q + l.start(), l[0]))
        # A CLASS NOT KNOWN WHEN THE MOD LOADS: String n = "X"; class<Actor> c = n; (every use of n is such a line)
        for m in re.finditer(r'^([ \t]*)String((?:\s+\w+\s*=\s*"[ ]*"\s*,)*\s+\w+\s*=\s*"[ ]*")\s*;', b, re.M):
            end = close(b, m.end()); body = b[m.end():end]; vs = re.findall(r'(\w+)\s*=', m[2]); ok = True
            for v in vs:
                us = [u.start() for u in re.finditer(r'\b%s\b' % v, body, re.I)]
                ok &= bool(us) and all(re.search(r'\bclass\s*<\s*\w+\s*>\s*\w+\s*=\s*$', body[max(0, u - 90):u], re.I) and re.match(r'\s*;', body[u + len(v):]) for u in us)
            lits = [(m.start(2) + l.start(), l[0]) for l in re.finditer(r'"[^"\n]*"', s[m.start(2):m.end(2)])]
            if ok and all(re.fullmatch(r'"\w+"', l) for _, l in lits): ed += lits + [(m.start() + len(m[1]), 'String')]
        for at, l in sorted(set(ed), reverse=True):
            if l == 'String': s = s[:at] + 'Name' + s[at + 6:]; n1 += 1; continue
            assert s[at:at + len(l)] == l; s = s[:at] + "'" + l[1:-1] + "'" + s[at + len(l):]; n1 += 1
        if ed and not dry: open(p, 'wb').write(s.encode('utf-8', 'surrogateescape'))
        if ed: print('  ', p, len(set(ed)), 'written names')
    print(D, n0, 'arguments', n1, 'choices'); total += n0 + n1
print(total)
