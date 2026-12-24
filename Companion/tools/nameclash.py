#!/usr/bin/env python3
"""nameclash.py [folder of .zs]: names that this engine would take for one another.

ZScript names ignore case. In QuestZDoom 17.3 a field and a function of one name do not compile (the check of
2026-12-23, launch 1: thatOne / ThatOne). A LOCAL that shares a name with a member does compile: the rig's skill records
one such clash that was silently wrong, and this pack has others that were seen to work (the laser's local `reach`
beside the constant REACH draws its full length), so a LOCAL line here is something to look at, not a fault. This
lists, for every class (its extend blocks in other files included): members declared twice in any case, and locals or
parameters that share a name with a member. Run it before a launch. It is a rough reader, not a parser.
"""
import re, glob, sys, os
folder = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'zscript', 'rsqco')
T = r'(?:void|int|double|bool|String|Actor|Vector2|Vector3|Sound|Name|State|Service|CVar|class<\w+>|Array<\w+>|RSQCO_\w+|Inventory|PlayerPawn|PlayerInfo|let|uint|float|Sector|Line|Weapon|BlockThingsIterator|FLineTraceData)'
SKIP = ('rsmenu.zs', 'gen_avatar.zs', 'gen_outfits.zs')
mem, locs = {}, []
for f in sorted(glob.glob(os.path.join(folder, '*.zs'))):
    b = os.path.basename(f)
    if b in SKIP: continue
    src = re.sub(r'//[^\n]*', '', open(f).read())
    depth, cname = 0, None
    for ln, l in enumerate(src.split('\n'), 1):
        d0 = depth
        m = re.match(r'\s*(?:extend\s+)?class\s+(\w+)', l)
        if m and d0 == 0: cname = m.group(1)
        if cname and d0 == 1:
            names = []
            m = re.match(r'\s*const\s+(\w+)\s*=', l)
            if m: names.append(('const', m.group(1)))
            m2 = re.match(r'\s*(?:override\s+|static\s+|virtual\s+|private\s+|clearscope\s+|action\s+|play\s+|ui\s+)*' + T + r'(?:\s*,\s*' + T + r')*\s+(\w+)\s*\(([^)]*)', l)
            if m2:
                names.append(('func', m2.group(1)))
                for part in m2.group(2).split(','):
                    pm = re.match(r'\s*(?:out\s+)?' + T + r'\s+(\w+)', part)
                    if pm: locs.append((cname, pm.group(1), b, ln))
            elif not m:
                m3 = re.match(r'\s*(?:transient\s+|private\s+|ui\s+)*' + T + r'\s+([^;(]+);', l)
                if m3:
                    for part in m3.group(1).split(','):
                        nm = re.match(r'\s*(\w+)', part)
                        if nm: names.append(('field', nm.group(1)))
                for m4 in re.finditer(r';\s*' + T + r'\s+(\w+)\s*(?=[;,\[])', l): names.append(('field', m4.group(1)))
            for kind, nm in names: mem.setdefault((cname, nm.lower()), []).append((kind, nm, b, ln))
        if cname and d0 >= 2:
            for m in re.finditer(r'(?:^|[;{(,]\s*|\s)' + T + r'\s+(\w+)\s*(?==|;|,|\))', l): locs.append((cname, m.group(1), b, ln))
        depth += l.count('{') - l.count('}')
bad = 0
for (c, k), v in sorted(mem.items()):
    if len(v) > 1: bad += 1; print('MEMBER TWICE in', c, v)
seen = set()
for c, n, b, ln in locs:
    if (c, n.lower()) in mem and (c, n, b) not in seen:
        seen.add((c, n, b)); k = mem[(c, n.lower())][0]
        print('LOCAL = %-5s %-10s %s:%d   (%s %s, %s:%d)' % (k[0].upper(), n, b, ln, k[0], k[1], k[2], k[3])); bad += 1
print(len(mem), 'members read;', bad, 'to look at')

# KNOWN TO CRASH THIS ENGINE (each compiles). `out Vector2/3`: launch room27, 2026-12-24, and before it RSQ Gore, RSQ ShieldSaw and both
# weapon sets, whose sources say so. room.sh will not launch while there is one.
crash = 0
for f in sorted(glob.glob(os.path.join(folder, '**', '*.zs'), recursive=True)):
    for ln, l in enumerate(open(f, errors='replace').read().split('\n'), 1):
        if re.search(r'\bout\s+Vector[23]\b', l.split('//')[0]): crash += 1; print('CRASHES THE ENGINE: %s:%d  %s' % (os.path.basename(f), ln, l.strip()[:120]))
# DOES NOT COMPILE: a part of a vector straight off a call, `Where().xy` (launch room42, 2026-12-24, never started for it; and once before). Take it
# into a variable first. Looked for in this pack and in the test packs beside it.
packs = sorted(glob.glob(os.path.join(folder, '**', '*.zs'), recursive=True)) + sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), '*', 'zscript.txt')))
vec = set(['AngleToVector', 'Vec3Angle', 'Vec3Offset', 'Vec3To', 'Vec2To', 'Vec2Angle', 'Vec2Offset', 'RotateVector', 'PosRelative'])
for f in packs: vec |= set(re.findall(r'\bVector[23]\s+(\w+)\s*\(', open(f, errors='replace').read()))
for f in packs:
    for ln, l in enumerate(open(f, errors='replace').read().split('\n'), 1):
        l = l.split('//')[0]
        for m in re.finditer(r'\b(\w+)\s*\(', l):
            if m.group(1) not in vec: continue
            i, d = m.end(), 1
            while i < len(l) and d: d += (l[i] == '(') - (l[i] == ')'); i += 1
            if re.match(r'\.(xy|x|y|z)\b', l[i:]): crash += 1; print('DOES NOT COMPILE: %s:%d  %s' % (os.path.basename(f), ln, l.strip()[:120]))
# A WORD THE LANGUAGE KEEPS, as a name of ours: `bool out = ...` (launch next1, 2026-12-24, never started for it). The words: the engine's own list,
# sc_man_scanner.re, less those it lets through as names.
KEPT = 'out array map auto break case class const continue default do double else enum extend float for foreach goto if in int is mapiterator mixin native null none override play private property protected readonly return state states static stop string struct super switch transient true false ui uint until vararg version virtual void volatile wait while loop fail char byte long short'.split()
for f in packs:
    for ln, l in enumerate(open(f, errors='replace').read().split('\n'), 1):
        l = re.sub(r'"[^"]*"', '""', l.split('//')[0])
        if re.search(r'\b(?:int|double|bool|String|Vector2|Vector3|Actor|let|Name|Line|Sector|Color)\s+(?:\w+(?:\s*=[^,;()]*)?,\s*)*(?:%s)\s*(?:[=;,]|$)' % '|'.join(KEPT), l) or re.search(r'\bout\b(?!\s+\w)', l):
            crash += 1; print('DOES NOT COMPILE: %s:%d  a word the language keeps:  %s' % (os.path.basename(f), ln, l.strip()[:120]))
if crash: sys.exit(3)
