#!/usr/bin/env python3
"""WHAT THE HANDS HOLD, FOR MIRRORS: a pack's RSQTRLAY.<ext>, read from its own MODELDEFs.

    python3 Avatar/tools/held.py simon bj        or --all; a body whose config has no "held" needs none

The engine never draws a held model in a mirror. mirrorbody.zs stands a copy of each held layer in the world for it, and to
put the copy exactly where the engine draws the layer it needs the MODELDEF block's Scale and Offset, which a running game
cannot read. One row a class, sprite and block:

    <Class> <sprite> <frames> <scale x y z> <offset x y z> [H | h]    H: the block draws the body's own hand, alone or with the thing
                                                                      h: another set's hand and nothing else (the body's own is shown for it)

bodies/<name>.json "held": the classes that hold something (a pattern), and "heldhand": the meshes that are the body's own
hands. A block that is only such a hand is listed too (the exact hand, on the exact spot; the body's plain closed hand then
stays out of the mirror). Other hands and the arms are left out. Run it after the pack's MODELDEFs change.
"""
import argparse, json, os, re, sys

AV = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HAND = re.compile(r'hand|^fbx_|_oh_|glove', re.I)
ARM = re.compile(r'^arm_(upper|fore)', re.I)


def rows(texts, want, own=None):
    """texts: the pack's MODELDEFs, in the engine's order (the last block naming a frame wins)"""
    last = {}
    for t in texts:
        t = re.sub(r'//[^\n]*|/\*.*?\*/', '', t, flags=re.S)
        for m in re.finditer(r'^\s*Model\s+"?(\w+)"?\s*\{(.*?)\}', t, re.M | re.S | re.I):
            if not want.search(m[1]): continue
            b = m[2]
            mesh = {int(i): f for i, f in re.findall(r'(?im)^\s*Model\s+(\d+)\s+"?([^"\s]+)', b)}
            num = lambda k, d: [float(x) for x in (re.findall(r'(?im)^\s*%s\s+(\S+)\s+(\S+)\s+(\S+)' % k, b) or [d])[-1]]
            sc, off = num('Scale', (1, 1, 1)), num('Offset', (0, 0, 0))
            z = re.findall(r'(?im)^\s*ZOffset\s+(\S+)', b)
            if z: off[2] = float(z[-1])
            use = {}
            for s, f, i in re.findall(r'(?im)^\s*FrameIndex\s+"?([^"\s]+)"?\s+"?([^"\s]+)"?\s+(\d+)', b): use.setdefault((s.upper(), f.upper()), set()).add(mesh.get(int(i), ''))
            for k, ms in use.items():
                ms = {x for x in ms if x and not ARM.match(x)}
                thing = {x for x in ms if not HAND.search(x) or own and own.search(x)}
                last[(m[1],) + k] = (tuple(sc), tuple(off), any(HAND.search(x) or own and own.search(x) for x in ms)) if thing else None
    group = {}
    for (c, s, f), v in last.items():
        if v: group.setdefault((c, s) + v, []).append(f)
    return ['%s %s %s %s%s' % (c, s, ''.join(sorted(set(fr))), ' '.join('%g' % x for x in sc + off), ' H' if h else '') for (c, s, sc, off, h), fr in sorted(group.items())]


def tag(table, texts):
    """The Doom Slayer's list is Brutal Doom 22 VR Reloaded's guns (RSQTRLAY.txt, by TacticalRig/tools/measure_pickups.py): mark the rows
    that are only a hand. texts: that mod's MODELDEFs"""
    only = {}
    for t in texts:
        t = re.sub(r'//[^\n]*', '', t)
        for m in re.finditer(r'^\s*Model\s+"?(\w+)"?\s*\{(.*?)\}', t, re.M | re.S | re.I):
            mesh = {int(i): f.rsplit('/', 1)[-1] for i, f in re.findall(r'(?im)^\s*Model\s+(\d+)\s+"?([^"\s]+)', m[2])}
            for s, i in re.findall(r'(?im)^\s*FrameIndex\s+"?([^"\s]+)"?\s+\S+\s+(\d+)', m[2]):
                k = (m[1], s.upper()); only[k] = only.get(k, True) and bool(re.search(r'hand|^fbx_|support|_ring_', mesh.get(int(i), ''), re.I))
    out, n = [], 0
    for l in open(table, encoding='latin-1').read().split('\n'):
        w = l.split()
        if len(w) >= 9 and not l.startswith('//'):
            w = w[:9]
            if only.get((w[0], w[1])): w.append('h'); n += 1
            l = ' '.join(w)
        out.append(l)
    open(table, 'w', encoding='latin-1', newline='').write('\n'.join(out))
    return n


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('body', nargs='*'); ap.add_argument('--all', action='store_true')
    a = ap.parse_args()
    D = os.path.join(AV, 'tools', 'bodies')
    for n in sorted(f[:-5] for f in os.listdir(D)) if a.all else a.body:
        c = json.load(open(os.path.join(D, n + '.json')))
        if 'source' in c:
            src = os.path.join(os.path.dirname(os.path.dirname(AV)), 'rsq_bd_vr_reloaded', 'src')
            if not os.path.isdir(src): print('%-6s RSQ_BD_VR_Reloaded is not beside this checkout: its hands stay as they were marked' % n); continue
            print('%-6s %d rows are only a hand' % (n, tag(os.path.join(AV, 'RSQTRLAY.txt'), [open(os.path.join(src, f), encoding='latin-1').read() for f in sorted(os.listdir(src)) if f.startswith('MODELDEF')]))); continue
        if 'held' not in c: print('%-6s holds nothing of its own' % n); continue
        top = os.path.join(os.path.dirname(os.path.dirname(AV)), c['repo'], c['pk3'])
        fs = sorted(f for f in os.listdir(top) if f.lower().startswith('modeldef'))
        r = rows([open(os.path.join(top, f), encoding='latin-1').read() for f in fs], re.compile(c['held']), re.compile(c['heldhand']) if 'heldhand' in c else None)
        open(os.path.join(top, 'RSQTRLAY.' + c['ext']), 'w', newline='\n').write(
            '// GENERATED by RSQ_UBQSeries/Avatar/tools/held.py -- DO NOT EDIT BY HAND. What the hands hold, for mirrors.\n' + '\n'.join(r) + '\n')
        print('%-6s %d rows, %d classes, %d with a hand' % (n, len(r), len({x.split()[0] for x in r}), sum(x.endswith(' H') for x in r)))


if __name__ == '__main__': sys.exit(main())
