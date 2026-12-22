#!/usr/bin/env python3
"""zsread.py -- a mod's ZScript classes read as decorate.py's Actors, for gen_parent_rests.py (2026-12-22).

Until then only a mod's DECORATE was read, and a class written in ZScript was never listed: MetaDoom (833 classes),
DOOM Infinite, TTech, Doomablo and Unseen Evil have nearly nothing else. This is no compiler. It follows the root
ZSCRIPT lumps and their #includes, as the engine does, and for every class takes
  * its Default block and its States block, written as DECORATE writes them, so decorate.py reads flags, properties,
    frames, labels and flow from both languages the same way;
  * the rest of its body (its functions), with every `extend class` and `mixin` it has joined on, so a caller can see
    what it overrides. What it does in them is not understood, only named.
"""
import posixpath
import re
import decorate as D

CLS = re.compile(r'\b(extend\s+class|mixin\s+class|class)\s+([A-Za-z_]\w*)\s*([^{;]*)([{;])', re.I)


def files(pk):
    """The ZScript files the engine would compile, in order: (lower name, text without comments)."""
    out, seen = [], set()

    def go(n):
        if n in seen:
            return
        seen.add(n)
        t = D.strip_comments(pk.read(n))
        inc = [m for m in re.finditer(r'(?m)^[ \t]*#include\s+"([^"]+)"', t, re.I)]
        out.append((n, t))
        for m in inc:
            i = m.group(1).replace('\\', '/').lower()
            for c in (i.lstrip('/'), posixpath.normpath(posixpath.join(posixpath.dirname(n), i))):
                if c in pk.names:
                    go(c)
                    break
    for r in sorted(k for k in pk.names if '/' not in k and k.split('.', 1)[0] == 'zscript'):
        go(r)
    return out


def block(body, word):
    """(start, end, inside) of `word [(...)] {` at the top level of a class body, or None."""
    i, n, depth = 0, len(body), 0
    while i < n:
        c = body[i]
        if c == '"':
            i += 1
            while i < n and body[i] != '"':
                i += 2 if body[i] == '\\' else 1
        elif c == '{':
            depth += 1
        elif c == '}':
            depth -= 1
        elif depth == 0 and body[i:i + len(word)].lower() == word and (i == 0 or not (body[i - 1].isalnum() or body[i - 1] == '_')):
            m = re.match(word + r'\s*(\([^)]*\))?\s*\{', body[i:], re.I)
            if m:
                j = D.match_brace(body, i + m.end() - 1)
                return i, j + 1, body[i + m.end():j]
        i += 1
    return None


def as_decorate(states):
    """A ZScript States block one statement a line, as decorate.parse_states wants it."""
    out, i, n = [], 0, len(states)
    while i < n:
        c = states[i]
        if c == '"':
            j = i + 1
            while j < n and states[j] != '"':
                j += 2 if states[j] == '\\' else 1
            s = states[i:j + 1]
            out.append('"#"' if s == '"\\"' else s)
            i = j + 1
        elif c == '(':
            j = D.match_brace(states, i, '(', ')')
            out.append(re.sub(r'\s+', ' ', states[i:j + 1])); i = j + 1
        elif c == '{':
            j = D.match_brace(states, i)
            out.append(re.sub(r'\s+', ' ', states[i:j + 1]) + '\n'); i = j + 1
        elif c == ';':
            out.append('\n'); i += 1
        elif c == ':' and states[i:i + 2] == '::':
            out.append('::'); i += 2
        elif c == ':':
            out.append(':\n'); i += 1
        elif c in '\r\n\t':
            out.append(' '); i += 1
        else:
            out.append(c); i += 1
    return ''.join(out)


def read(path, short):
    """[(decorate.Actor, rest of the body)] for every class of the pack, and [(file, text)]."""
    if path.lower().endswith('.wad'):
        return [], []
    pk = D.Pk3(path, short)
    fs = files(pk)
    cls, ext, mix = [], {}, {}
    for fn, t in fs:
        i = 0
        while True:
            m = CLS.search(t, i)
            if not m:
                break
            kind = re.sub(r'\s+', ' ', m.group(1).lower())
            if m.group(4) == ';':           # `class X : Y;` closes nothing: the body runs to the end of the file
                j = len(t)
                body = t[m.end():]
            else:
                j = D.match_brace(t, m.end() - 1)
                body = t[m.end():j]
            i = j + 1
            if kind == 'class':
                head = m.group(3)
                p = re.search(r':\s*(\w+)', head)
                r = re.search(r'\breplaces\s+(\w+)', head, re.I)
                cls.append((m.group(2), p.group(1) if p else None, r.group(1) if r else None, fn, body, bool(re.search(r'\babstract\b', head, re.I))))
            elif kind == 'extend class':
                ext.setdefault(m.group(2).lower(), []).append(body)
            else:
                mix[m.group(2).lower()] = body
    out = []
    for nm, par, rep, fn, body, abstract in cls:
        parts = [body] + ext.get(nm.lower(), [])
        for x in re.findall(r'(?m)^\s*mixin\s+(\w+)\s*;', '\n'.join(parts)):
            parts.append(mix.get(x.lower(), ''))
        defs, sts, rest = [], [], []
        for b in parts:
            for word, to in (('default', defs), ('states', sts)):
                while True:
                    r = block(b, word)
                    if not r:
                        break
                    to.append(r[2])
                    b = b[:r[0]] + '\n' + b[r[1]:]
            rest.append(b)
        txt = '\n'.join(defs[::-1]).replace(';', '\n').replace('{', '\n').replace('}', '\n')
        if sts:
            txt += '\nstates {\n' + '\n'.join(as_decorate(s) for s in sts) + '\n}\n'
        txt = re.sub(r'(?i)([+-]\s*)actor\.', r'\1', txt)
        a = D.Actor(nm, par, rep, '%s:%s' % (short, fn), txt)
        a.zscript = True
        a.abstract = abstract
        out.append((a, '\n'.join(rest)))
    return out, fs
