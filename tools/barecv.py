#!/usr/bin/env python3
"""barecv.py -- a mod's own shared settings read by their bare name (structure lane, 2026-12-21).

    python3 tools/barecv.py <mod folder> [...]      rewrite the readers' call sites in place, print what was left alone

WHY: ZScript compiles a bare setting name to a direct read of the setting's memory (EngineSurvey 24_CVARS fact 6,
codegen.cpp:6839-6849, :7449-7507): 0.00 us. The same setting asked by name costs 0.4-1.6 us, and the series asked about
1,100 times a tic (rig, full load order, a fight). WHAT IS CHANGED: a call of a reader function (a function whose whole body
is "find the setting, answer its value or a fallback") with a name written in the code, when that name is a setting THIS mod
defines in its own CVARINFO, not a `user` one (the engine refuses those: they are each player's own). The value is converted
exactly as GetInt / GetFloat / GetBool do. Left alone: `user` settings, other mods' settings (they may not be loaded), names
built at run time, string and color settings."""
import re, sys, os, glob
ENGINE = {}   # engine settings by type (QuestZDoom 17.3), read bare too
for t, names in {'float': 'vr_vunits_per_meter vr_height_adjust vr_weaponScale vr_3dweaponOffsetX vr_3dweaponOffsetY vr_3dweaponOffsetZ vr_snapTurn',
                 'bool': 'vr_crouch_use_button', 'int': 'vr_control_scheme vr_mode developer'}.items():
    for n in names.split(): ENGINE[n.lower()] = t
def blank(t):
    o = list(t); i = 0; n = len(t)
    while i < n:
        c = t[i]
        if t.startswith('//', i): j = t.find('\n', i); j = n if j < 0 else j
        elif t.startswith('/*', i): j = t.find('*/', i); j = n if j < 0 else j + 2
        elif c in '"\'':
            j = i + 1
            while j < n and t[j] != c and t[j] != '\n': j += 2 if t[j] == '\\' else 1
            j = min(n, j + 1)
        else: i += 1; continue
        for k in range(i, j):
            if o[k] != '\n': o[k] = ' '
        i = j
    return ''.join(o)
READER = re.compile(r'\b(double|float|int|bool)\s+([A-Za-z_]\w*)\s*\(([^(){}]*)\)\s*(?:const\s*)?\{\s*let\s+(\w+)\s*=\s*(?:\w+\s*\?\s*)?(?:\w+_CvKeep\.(?:Get|Find)|CVar\.(?:GetCVar|FindCVar))\(\s*(\w+)[^;]*\);\s*return\s+\4\s*\?\s*\4\.Get(Int|Float|Bool)\(\)\s*:\s*\w+\s*;\s*\}', re.I)
# the same answer written longer: the type tested first (Wheel), or the player's own object first and the shared one after (Saber)
READER2 = re.compile(r'\b(double|bool)\s+([A-Za-z_]\w*)\s*\(([^(){}]*)\)\s*\{\s*let\s+(\w+)\s*=\s*\w+_CvKeep\.Find\(\s*(\w+)\s*\);[^\n]*\n\s*if\s*\(\4\s*==\s*null\)\s*return\s+\w+;\s*return\s*\(\4\.GetRealType\(\)\s*==\s*CVar\.CVAR_Bool\)\s*\?\s*\(?\4\.GetBool\(\)[^;]*;\s*\}', re.I)
READER3 = re.compile(r'\b(double|int)\s+([A-Za-z_]\w*)\s*\(([^(){}]*)\)\s*\{\s*CVar\s+(\w+)\s*=\s*null;\s*if\s*\(who && who\.player\)\s*\4\s*=\s*\w+_CvKeep\.Get\((\w+), who\.player\);\s*if\s*\(!\4\)\s*\4\s*=\s*\w+_CvKeep\.Find\(\5\);\s*return\s+\4\s*\?\s*\4\.Get(Int|Float)\(\)\s*:\s*\w+\s*;\s*\}', re.I)
def files(mod):
    for d, _, fs in os.walk(mod):
        if re.search(r'/(tools|docs|test|original|rigtest)(/|$)', d.replace(os.sep, '/')): continue
        for f in fs:
            if f.lower().endswith(('.zs', '.zsc')) or f.lower() in ('zscript.txt', 'zscript'): yield os.path.join(d, f)
def conv(kind, typ, n):
    if kind == 'Truth': return n if typ == 'bool' else '(int(%s) != 0)' % n if typ == 'float' else '(%s != 0)' % n
    if kind == 'Bool': return n if typ == 'bool' else '(%s != 0)' % n
    if kind == 'Int': return n if typ == 'int' else ('(%s ? 1 : 0)' % n if typ == 'bool' else 'int(%s)' % n)
    return n if typ == 'float' else ('(%s ? 1.0 : 0.0)' % n if typ == 'bool' else 'double(%s)' % n)
def main(mod):
    cv = {}
    for f in glob.glob(os.path.join(mod, 'CVARINFO*')) + glob.glob(os.path.join(mod, 'cvarinfo*')):
        t = re.sub(r'//[^\n]*|/\*.*?\*/', ' ', open(f, encoding='utf-8', errors='replace').read(), flags=re.S)
        for m in re.finditer(r'((?:\b(?:server|user|nosave|noarchive|cheat|latch)\b\s+|handlerclass\s*\([^)]*\)\s*)+)(bool|int|float|color|string)\s+(\w+)', t, re.I):
            a = m.group(1).lower().split(); cv[m.group(3).lower()] = ('user' if 'user' in a and 'nosave' not in a else 'own', m.group(2).lower(), m.group(3))
    readers = {}; srcs = {}
    for p in files(mod):
        s = open(p, encoding='utf-8', errors='surrogateescape', newline='').read(); srcs[p] = s
        for m in READER.finditer(s):
            ps = [x.split('=')[0].split() for x in m.group(3).split(',')]; idx = [i for i, x in enumerate(ps) if x and x[-1].lower() == m.group(5).lower()]
            if not idx: continue
            if m.group(1).lower() == 'int' and m.group(6).lower() != 'int' or m.group(1).lower() == 'bool' and m.group(6).lower() != 'bool': continue
            readers.setdefault(m.group(2).lower(), set()).add((idx[0], m.group(6).title(), len(ps)))
    for p, s in srcs.items():
        for R in (READER2, READER3):
            for m in R.finditer(s):
                ps = [x.split('=')[0].split() for x in m.group(3).split(',')]; idx = [i for i, x in enumerate(ps) if x and x[-1].lower() == m.group(5).lower()]
                readers.setdefault(m.group(2).lower(), set()).add((idx[0], ('Truth' if m.group(1).lower() == 'bool' else 'Float') if R is READER2 else m.group(6).title(), len(ps)))
    readers = {k: next(iter(v)) for k, v in readers.items() if len(v) == 1}
    if os.path.basename(mod.rstrip('/')) == 'Miniboss': readers.update(ci=(0, 'Int', 2), cf=(0, 'Float', 2))   # telegraph, vrfinish, traits forward to the handler's own
    # a name also given to a function that is not a plain reader is not trusted
    for p, s in srcs.items():
        b = blank(s); plain = {m.start(2) for R in (READER, READER2, READER3) for m in R.finditer(s)}
        for m in re.finditer(r'\b(?:double|float|int|bool|string|void|name|color)\s+([A-Za-z_]\w*)\s*\([^(){};]*\)\s*(?:const\s*)?\{', b, re.I):
            if m.group(1).lower() in readers and m.start(1) not in plain and os.path.basename(mod.rstrip('/')) != 'Miniboss': print('  reader name also used otherwise, left alone:', m.group(1), p); readers.pop(m.group(1).lower())
    done = 0; left = {}
    # a setting that shares its name with a class: the engine finds the class first ("Invalid global identifier")
    classes = set()
    for d in glob.glob('*/'):
        for p in files(d): classes |= {x.lower() for x in re.findall(r'^\s*class\s+(\w+)', open(p, encoding='utf-8', errors='replace').read(), re.M | re.I)}
    call = re.compile(r'(?<![\w.])((?:[A-Za-z_]\w*\.)?)(' + '|'.join(sorted(readers)) + r')\s*\(', re.I) if readers else None
    if not call: print(mod, 'no readers'); two(mod, cv, {x.lower() for d in glob.glob('*/') for p in files(d) for x in re.findall(r'^\s*class\s+(\w+)', open(p, encoding='utf-8', errors='replace').read(), re.M | re.I)}, srcs); return
    for p, s in srcs.items():
        b = blank(s); ed = []
        for m in call.finditer(b):
            if re.search(r'\b(double|float|int|bool)\s+$', b[:m.start()][-20:], re.I): continue     # the reader itself
            j = m.end(); dep = 1
            while dep and j < len(b): dep += {'(': 1, ')': -1}.get(b[j], 0); j += 1
            parts = []; q = 0; st = m.end()
            for i in range(m.end(), j - 1):
                if b[i] in '([': q += 1
                elif b[i] in ')]': q -= 1
                elif b[i] == ',' and not q: parts.append(s[st:i]); st = i + 1
            parts.append(s[st:j - 1])
            idx, kind, np = readers[m.group(2).lower()]
            if idx >= len(parts): continue
            lit = re.fullmatch(r'\s*["\'](\w+)["\']\s*', parts[idx])
            if not lit: left['name built at run time'] = left.get('name built at run time', 0) + 1; continue
            n = lit.group(1).lower()
            if n in cv: scope, typ, real = cv[n]
            elif n in ENGINE: scope, typ, real = 'own', ENGINE[n], lit.group(1)
            else: left["another mod's"] = left.get("another mod's", 0) + 1; continue
            if n in classes: left['shares a class name'] = left.get('shares a class name', 0) + 1; continue
            if scope == 'user': left['user'] = left.get('user', 0) + 1; continue
            if typ in ('color', 'string'): left['color or string'] = left.get('color or string', 0) + 1; continue
            others = [x for i, x in enumerate(parts) if i != idx]
            if any(re.search(r'\w\s*\(', x) for x in others): left['a call in the fallback'] = left.get('a call in the fallback', 0) + 1; continue
            ed.append((m.start(), j, conv(kind, typ, real)))
        for st, en, w in reversed(ed): s = s[:st] + w + s[en:]
        if ed: open(p, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(s); done += len(ed)
    print('%s: %d reads by bare name now; left: %s' % (mod, done, left or 'none'))
    two(mod, cv, classes, srcs)
LET = re.compile(r'([ \t]*)\blet\s+(\w+)\s*=\s*(?:\w+_CvKeep\.(?:Get|Find)|CVar\.(?:GetCVar|FindCVar))\(\s*["\'](\w+)["\']\s*(?:,[^;()]*)?\)\s*;([ \t]*\r?\n)?', re.I)
def two(mod, cv, classes, srcs):
    """let c = Find("x"); ... c ? c.GetFloat() : d ... : every use of c in its block is one of the known forms, or it is left alone"""
    done = 0
    for p in srcs:
        s = open(p, encoding='utf-8', errors='surrogateescape', newline='').read(); pos = 0; n0 = done
        while True:
            m = LET.search(s, pos)
            if not m: break
            pos = m.end(); v, n = m.group(2), m.group(3).lower()
            if n in classes: continue
            if n in cv: scope, typ, real = cv[n]
            elif n in ENGINE: scope, typ, real = 'own', ENGINE[n], m.group(3)
            else: continue
            if scope == 'user' or typ in ('color', 'string') or blank(s[:m.start() + 1 + len(m.group(1))])[-1:] == ' ' and s[m.start(2) - 4:m.start(2)].strip() != 'let': continue
            b = blank(s); 
            if b[m.start(2):m.end(2)].strip() == '': continue
            j = m.end(); dep = 1
            while j < len(b) and dep: dep += {'{': 1, '}': -1}.get(b[j], 0); j += 1
            blk = s[m.end():j]; V = re.escape(v); new = blk
            G = lambda k: conv(k.title(), typ, real)
            num = r'(?:-?[\w.]+)'
            new = re.sub(r'\b' + V + r'\s*\?\s*' + V + r'\.Get(Int|Float|Bool)\(\)\s*:\s*' + num + r'(?!\s*[(\[.])', lambda x: G(x.group(1)), new, flags=re.I)
            new = re.sub(r'!' + V + r'\s*\|\|\s*' + V + r'\.Get(Int|Float|Bool)\(\)', lambda x: G(x.group(1)), new, flags=re.I)
            new = re.sub(r'(?<![\w.!])' + V + r'\s*&&\s*(!?)' + V + r'\.Get(Int|Float|Bool)\(\)', lambda x: x.group(1) + G(x.group(2)), new, flags=re.I)
            if new == blk or re.search(r'(?<![\w.\'"])' + V + r'\b', blank(new), re.I): continue
            s = s[:m.start()] + (s[m.start():m.start(1)] + ('' if m.group(4) else m.group(1))) + new + s[j:]; done += 1; pos = m.start()
        if done != n0: open(p, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(s)
    print('   two-line form: %d' % done)
for m in sys.argv[1:]: main(m)
