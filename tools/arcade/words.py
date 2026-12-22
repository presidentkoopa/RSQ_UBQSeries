#!/usr/bin/env python3
"""THE LOCK ON WORDS. Owner, 2026-12-22 07:05: "what kind of jargon slop is TOUCH TO SEE SLAP TO GO who asked for that? how can
you STOP doing that". Promising did not stop it, so ArcadeSystems/build.sh runs this first and does not build the pack when it fails.

Every string in the mod that looks like words has to stand in design/arcade_systems/WORDS.txt with where it came from. A new one is
added there only with the owner's own message, quoted, or his pick. No message, no word: draw it, or leave it out.
"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..'); MOD = os.path.join(ROOT, 'ArcadeSystems')
LIST = os.path.join(ROOT, 'design', 'arcade_systems', 'WORDS.txt')
STR = re.compile(r'"((?:[^"\\]|\\.)*)"')


def wordy(s):
    if re.search(r'[/$]', s) and not ' ' in s: return False                       # a path
    if re.fullmatch(r'(RS[A-Z]*_\w+|RQ[\w%]+)', s): return False                     # a class's or a picture's name: one word with a line under or our prefix
    return bool(re.search(r'[A-Za-z]{3,}.* .*[A-Za-z%]', s) or re.search(r'(?<![A-Za-z])[A-Z]{3,}(?![a-z_0-9])', s))


def strings():
    files = [os.path.join(MOD, f) for f in os.listdir(MOD) if re.match(r'(MENUDEF|MAPINFO|LANGUAGE|language)', f)]
    for d, _, fs in os.walk(os.path.join(MOD, 'zscript')): files += [os.path.join(d, f) for f in fs]
    for f in sorted(files):
        t = open(f, encoding='utf8', errors='replace').read()
        t = re.sub(r'/\*.*?\*/', lambda m: '\n' * m.group(0).count('\n'), t, flags=re.S)
        for n, line in enumerate(t.split('\n'), 1):
            line = re.sub(r'^((?:[^"/]|"(?:[^"\\]|\\.)*"|/(?!/))*)//.*$', r'\1', line)
            if 'Console.Printf' in line: line = re.sub(r'Console\.Printf\("(?:[^"\\]|\\.)*"', '', line)         # the log, not the player
            for m in STR.finditer(line):
                if wordy(m.group(1)): yield m.group(1).strip(), '%s:%d' % (os.path.relpath(f, MOD), n)
    f = os.path.join(HERE, 'memcard.py')                                          # words painted on the card's skin
    for n, line in enumerate(open(f), 1):
        for m in re.finditer(r"\('([A-Z][A-Z ]+)', *\d+", line) if 'word(' in line or 'for s, x, y' in line else re.finditer(r"word\('([A-Z ]+)'", line): yield m.group(1), 'memcard.py:%d' % n


def allowed():
    out = {}
    for line in open(LIST, encoding='utf8'):
        if line.strip() and not line.startswith('#'):
            w, _, why = line.rstrip('\n').partition('\t'); out[w.strip()] = why.strip()
    return out


if __name__ == '__main__':
    ok = allowed(); bad = [(s, at) for s, at in strings() if not ok.get(s)]
    if '--dump' in sys.argv:
        for s in sorted(set(s for s, _ in bad)): print(s)
        sys.exit()
    for s, at in bad: print('NOT THE OWNER\'S WORDS: "%s" (%s)' % (s, at))
    if bad: print('Not built. See tools/arcade/words.py.'); sys.exit(1)
