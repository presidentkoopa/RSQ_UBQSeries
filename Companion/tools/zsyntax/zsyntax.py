#!/usr/bin/env python3
"""zsyntax.py <file or folder>...: ZScript against the ENGINE'S OWN GRAMMAR, with no engine started (a compile check is a launch, and the owner counts launches).

It builds a reader from the engine's source (ENGINE=<gzdoom source>, default /home/claude/dxr): zcc-parse.lemon with its actions taken out, its keywords from
sc_man_scanner.re, its token table from zcc_parser.cpp. It finds what stops the engine's parser (a word the language keeps used as a name, a missing bracket, a bad for).
IT DOES NOT CHECK TYPES or names. State code (inside States { }) is passed over. Made 2026-12-25, after a field named reTurn ("return": names ignore case) cost the one
launch there was. Exit 1 when something is wrong.
"""
import re, os, sys, subprocess, glob, ctypes
E = os.environ.get('ENGINE', '/home/claude/dxr')
W = os.environ.get('ZSYN', '/tmp/zsyn')
FR = E + '/src/common/scripting/frontend/'
rd = lambda p: open(p, encoding='utf-8', errors='replace').read()

def braces(s, i):                                   # s[i] is '{': the index after its '}'
    d, q = 0, None
    while i < len(s):
        c = s[i]
        if q:
            if c == '\\': i += 1
            elif c == q: q = None
        elif c in '"\'': q = c
        elif s.startswith('//', i): i = s.index('\n', i)
        elif s.startswith('/*', i): i = s.index('*/', i) + 1
        elif c == '{': d += 1
        elif c == '}':
            d -= 1
            if d == 0: return i + 1
        i += 1
    raise SystemExit('unbalanced in the grammar')

def build():
    os.makedirs(W, exist_ok=True)
    s = re.sub(r'/\*.*?\*/', ' ', rd(FR + 'zcc-parse.lemon'), flags=re.S)
    s = re.sub(r'//[^\n]*', '', s)
    out, i = '', 0
    while i < len(s):                               # every code block goes
        if s[i] == '{': i = braces(s, i); continue
        out += s[i]; i += 1
    keep = []
    out = re.sub(r'^[ \t]*%(include|type|token_type|token_destructor|destructor|extra_argument|syntax_error|parse_accept|parse_failure|stack_overflow|name|token_prefix|stack_size)\b[^\n]*', '', out, flags=re.M)
    out = re.sub(r'(?<=\w)\(\w+\)', '', out)        # the labels
    head = '''%name Z
%token_prefix ZCC_
%token_type {int}
%extra_argument {int *bad}
%stack_size 0
%include { #include <assert.h>
#include <stdlib.h>
#include <stdio.h> }
%syntax_error { ++*bad; }
'''
    open(W + '/z.lemon', 'w').write(head + out)
    subprocess.check_call(['gcc', '-O1', '-w', '-o', W + '/lemon', E + '/tools/lemon/lemon.c'])
    subprocess.run(['cp', E + '/tools/lemon/lempar.c', W])
    r = subprocess.run([W + '/lemon', '-q', W + '/z.lemon'], capture_output=True, text=True, cwd=W)
    if not os.path.exists(W + '/z.c'): raise SystemExit('lemon: ' + r.stdout[-800:] + r.stderr[-800:])
    c = rd(W + '/z.c')
    c += '''
int run(int *tok, int n) { int bad = 0, i; void *p = ZAlloc(malloc);
 for (i = 0; i < n; i++) { Z(p, tok[i], 0, &bad); if (bad) break; }
 if (!bad) { Z(p, 0, 0, &bad); if (bad) i = n; }
 ZFree(p, free); return bad ? i : -1; }
'''
    open(W + '/zz.c', 'w').write(c)
    subprocess.check_call(['gcc', '-O1', '-w', '-shared', '-fPIC', '-I', W, '-o', W + '/z.so', W + '/zz.c'])

def tables():
    ids = {m.group(1): int(m.group(2)) for m in re.finditer(r'#define ZCC_(\w+)\s+(\d+)', rd(W + '/z.h'))}
    sym, tk = {}, {}
    for m in re.finditer(r"TOKENDEF2?\s*\(\s*(?:'(.)'|TK_(\w+))\s*,\s*ZCC_(\w+)", rd(FR + 'zcc_parser.cpp')):
        if m.group(1): sym[m.group(1)] = m.group(3)
        else: tk[m.group(2)] = m.group(3)
    re2c = rd(E + '/src/common/engine/sc_man_scanner.re')
    kw, ops = {}, {}
    part = re2c[re2c.index("'break'"):]
    for line in part.split('\n'):
        m = re.match(r"\s*'(#?\w+)'\s*\{(.*)", line)
        if m:
            t = re.search(r'TK_(\w+)', m.group(2))
            if t: kw[m.group(1).lower()] = t.group(1)
        m = re.match(r'\s*"([^"\w]+)"\s*\{ RET\(TK_(\w+)\)', line)
        if m: ops[m.group(1)] = m.group(2)
    return ids, sym, tk, kw, ops

LEX = None
def lex(src, kw, ops):
    global LEX
    if LEX is None:
        o = '|'.join(re.escape(x) for x in sorted(ops, key=len, reverse=True))
        LEX = re.compile(r'(?P<ws>\s+|//[^\n]*|/\*.*?\*/)|(?P<str>"(?:\\.|[^"\\])*")|(?P<nm>\'[^\'\n]*\')|(?P<fl>\d+\.\d*(?:[eE][+-]?\d+)?[fF]?|\.\d+(?:[eE][+-]?\d+)?[fF]?|\d+[eE][+-]?\d+[fF]?)|(?P<int>0[xX][0-9a-fA-F]+[uUlL]*|\d+[uUlL]*)|(?P<id>#?[A-Za-z_]\w*)|(?P<op>' + o + r')|(?P<ch>.)', re.S)
    i, line = 0, 1
    while i < len(src):
        m = LEX.match(src, i); k = m.lastgroup; t = m.group()
        if k != 'ws': yield k, t, line, i
        line += t.count('\n'); i = m.end()

def check(path, T, lib):
    ids, sym, tk, kw, ops = T
    kw = {k: v for k, v in kw.items() if k not in ('bright', 'fast', 'slow', 'nodelay', 'offset', 'canraise', 'light', 'none')}      # (these only in state code; none: zcc_parser.cpp 358, a plain name here)
    src = rd(path)
    src = re.sub(r'\bstatic([ \t]+)const\b', lambda m: 'staticconst' + m.group(1), src, flags=re.I)                       # (one token: sc_man_scanner.re)
    src = re.sub(r'^\s*version\s+"[^"]*"', '', src, count=1)
    toks, where, bad = [], [], []
    L = list(lex(src, kw, ops)); n = 0
    while n < len(L):
        k, t, line, i = L[n]
        name = None
        if k == 'id' and t.lower() == 'states' and n + 1 < len(L):
            j = n + 1
            while j < len(L) and L[j][1] != '{': j += 1
            d = 0; e = j
            while e < len(L):
                d += (L[e][1] == '{') - (L[e][1] == '}')
                if d == 0: break
                e += 1
            for name in ('STATES', 'LBRACE', 'RBRACE'): toks.append(ids[name]); where.append((line, 'States'))
            n = e + 1; continue
        if k == 'str': name = 'STRCONST'
        elif k == 'nm': name = 'NAMECONST'
        elif k == 'fl': name = 'FLOATCONST'
        elif k == 'int': name = 'UINTCONST' if 'u' in t.lower() and not t.lower().startswith('0x') else 'INTCONST'
        elif k == 'id' and t.lower() == 'staticconst': name = 'STATICCONST'
        elif k == 'id': name = tk.get(kw.get(t.lower(), 'Identifier'))
        elif k == 'op': name = tk.get(ops[t])
        else: name = sym.get(t) or ('COLON' if t == ':' else None)
        if name is None or name not in ids: bad.append((line, t, 'a word or sign the language keeps')); break
        toks.append(ids[name]); where.append((line, t)); n += 1
    if not bad:
        a = (ctypes.c_int * max(1, len(toks)))(*toks)
        r = lib.run(a, len(toks))
        if r >= 0: bad.append((where[r][0], where[r][1], 'not expected here') if r < len(toks) else (src.count('\n'), 'the end', 'not expected here'))
    return bad

if __name__ == '__main__':
    if not os.path.exists(W + '/z.so'): build()
    T = tables(); lib = ctypes.CDLL(W + '/z.so')
    files = []
    for p in sys.argv[1:]:
        files += sorted(f for f in glob.glob(p + '/**/*', recursive=True) if f.endswith(('.zs', '.zsc', 'zscript.txt'))) if os.path.isdir(p) else [p]
    wrong = 0
    for f in files:
        for line, t, why in check(f, T, lib):
            wrong += 1; print('%s:%d: %r %s' % (f, line, t, why))
    print('%d files, %d wrong' % (len(files), wrong))
    sys.exit(1 if wrong else 0)
