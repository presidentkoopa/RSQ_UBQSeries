"""bigfuncs.py [folder or file ...]: script functions near the engine's limit of 256 different whole numbers.

WHY (launch room40, 2026-12-24): in QuestZDoom 17.3 a function that uses more than 256 different ints (its numbers, its named
constants AND the place of every field it touches count) is compiled wrong without a word: `x == 93`, when 93 is the 257th or
later, is ALWAYS TRUE. (codegen.cpp FxCompareEq::EmitCommon frees x's register before vmbuilder.cpp Emit takes one for the
number, and gets the same one.) The test room's scenes 93 and 94 ran inside every other scene.
This is an estimate from the text, on the high side: fields and constants by name, numbers by value. 230 and up: split it."""
import re, sys, os, glob
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:] or [HERE + '/zscript/rsqco', HERE + '/tools/testnext/zscript.txt', HERE + '/tools/testroom/zscript.txt', HERE + '/tools/checktest/zscript.txt', HERE + '/tools/checktest2/zscript.txt', HERE + '/tools/checktest3/zscript.txt']
files = []
for a in args: files += sorted(glob.glob(a + '/**/*.zs', recursive=True)) if os.path.isdir(a) else [a]
def clean(t):
    t = re.sub(r'/\*.*?\*/', '', t, flags=re.S)
    out = []
    for l in t.split('\n'):
        l = re.sub(r'"(?:\\.|[^"\\])*"', '""', l); l = re.sub(r"'[^']*'", "''", l); out.append(re.sub(r'//.*', '', l))
    return '\n'.join(out)
res = []
for f in files:
    t = clean(open(f, encoding='utf-8', errors='replace').read())
    for m in re.finditer(r'^\t(?!if|else|for|while|switch|return)[\w<>, ]+?\b(\w+)\s*\(([^;{}]*)\)\s*(?:const\s*)?\{', t, flags=re.M):
        i, d = m.end(), 1
        while i < len(t) and d: d += (t[i] == '{') - (t[i] == '}'); i += 1
        b = t[m.end():i]
        locs = set()
        for d in re.findall(r'\b(?:int|double|bool|let|String|Vector[23]|Actor|Name|Color|CVar|Inventory|Weapon|Service|Sector|Line|RSQ\w+)\s+(\w+[^;()]*(?:\([^;]*)?)', b + ' ' + m.group(2)):
            depth, cur = 0, ''
            for c in d + ',':
                depth += (c in '([{') - (c in ')]}')
                if c == ',' and depth <= 0:
                    w = re.match(r'\s*(\w+)', cur)
                    if w: locs.add(w.group(1).lower())
                    cur = ''
                else: cur += c
        nums = set(re.findall(r'(?<![\w.])(?:0x[0-9a-fA-F]+|\d+)(?![\w.])', b))
        names = set(x.lower() for x in re.findall(r'(?<![\w])([A-Za-z_]\w*)(?!\s*[\w(])', b)) - locs - {'if','else','for','while','return','null','true','false','break','continue','self','int','double','let','bool','static','const','string','super'}
        res.append((len(nums) + len(names), len(nums), len(names), os.path.basename(f), m.group(1), b.count('\n')))
res.sort(reverse=True)
for r in res[:14]: print('%4d  (%d numbers, %d names)  %s %s, %d lines%s' % (r[0], r[1], r[2], r[3], r[4], r[5], '   TOO NEAR' if r[0] >= 230 else ''))
sys.exit(1 if res and res[0][0] >= 230 else 0)
