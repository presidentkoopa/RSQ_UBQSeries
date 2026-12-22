#!/usr/bin/env python3
"""gen_parent_bd.py -- RSQ Optimization for the other Brutal Dooms: Brutal Doom 21 and Brutal Doom 64 (2026-12-22).

Owner's list of 2026-12-22 (docs/NEXT_GAMES.md): BrutalDoom and DooM_64_Res_Brut_UnseenEvil. Both define Brutal_Blood and hundreds of
Brutal Doom 22's class names, so until now RSQ Optimization took them for Brutal Doom 22 and played 22's blood, meat and flames in their
place. Compared class by class (its whole line of ancestors, its pictures, and everything it makes in turn), 113 of the 994 names
Brutal Doom 21 shares with 22 are the same thing; of Brutal Doom 64's 165, none.

What Brutal Wolfenstein II got on 2026-12-17 (gen_parent_bw.py), each of them gets here, by the same makers run on its own files: a
complete second set (hit blood and sprays, floor and ceiling blood, meat, limbs and casings, deaths), used in place of Brutal Doom 22's
while that game is loaded, and a list of the names left to the game itself. gen_parent_bw.py runs in a scratch copy of this folder and its
output comes back under this parent's own names, so Brutal Wolfenstein's files are not touched.
Brutal Doom 21 Lite (a third version, 21 names the same) gets the list alone: what is not the same is its own.

  usage: RSQGO_ENGINE=<QuestZDoom 17.3 source> python3 -I Gore/tools/gen_parent_bd.py <game folder> <doom2.wad> [skip]
  <game folder> holds bd22.pk3, bd22xmve.pk3, bd21m.pk3 (Brutal_v21-PerformanceEdition with bd21.0.3patch laid over it: packmerge),
  bd21xmve.pk3, bd21lite.pk3 and bd64s.pk3 (BD64_game, out of its one folder). With `skip` only the lists are made.
  Writes zscript/rsqgo/parents_bd.zs, {cards,chunk_cards,residue_cards,death_cards}_{b21,b64}.zs, graphics/rsqg{x,y}, the
  MODELDEF / TEXTURES / ANIMDEFS / GLDEFS lumps *b21 and *b64, generated/*_b21.txt, *_b64.txt, *_b21l.txt.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import decorate as D  # noqa: E402
D.LOOP_ENDS = True
os.environ['RSQGO_LOOP_ENDS'] = '1'
import parent_skip as P  # noqa: E402

GORE = os.path.dirname(HERE)
ZS = os.path.join('zscript', 'rsqgo')
# tag, letter of its classes and pictures, title, its packs (its marker, a class only it defines, is chosen below)
PARENTS = (
    ('B21', 'X', 'Brutal Doom 21', ('bd21m.pk3', 'bd21xmve.pk3')),
    ('B64', 'Y', 'Brutal Doom 64', ('bd64s.pk3',)),
    ('B21L', '', 'Brutal Doom 21 Lite', ('bd21lite.pk3', 'bd21xmve.pk3')),
)


def load(folder, packs):
    w, l = D.World([(os.path.join(folder, p), 'P%d' % i) for i, p in enumerate(packs)]), {}
    for p in packs:
        l.update(P.sprite_lumps(os.path.join(folder, p)))
    return w, l


def table_names():
    out = []
    for tbl in ('takeover_table.txt', 'fx_takeover_table.txt'):
        hdr = None
        for line in open(os.path.join(P.GEN, tbl)):
            if line.startswith('#'):
                continue
            f = line.rstrip('\n').split('\t')
            if hdr is None:
                hdr = f
                continue
            d = dict(zip(hdr, f))
            if d.get('owner') in ('gore', 'fx'):
                out.append(d['class'])
    return out + P.EXTRA


def compare(bd, lbd, par, lpar):
    """name -> '' (the same thing) or why it is not"""
    by = {}
    for x in lbd:
        by.setdefault(x[:5], []).append(x)
    own = {}

    def bad(k):
        if k not in own:
            own[k] = ''
            if k not in par.cls:
                own[k] = 'not defined'
            elif [P.sig(bd, c) for c in bd.chain(k)] != [P.sig(par, c) for c in par.chain(k)]:
                own[k] = 'definition differs'
            else:
                art = sorted({x for c in bd.chain(k) for sp, fr in P.shown(bd, c) for f in fr for x in by.get(sp + f, ()) if lpar.get(x) != lbd[x]})
                if art:
                    own[k] = 'art differs: ' + ' '.join(art[:4])
        return own[k]

    def kids(k):
        s = set()
        for c in bd.chain(k):
            if bd.cls[c].states:
                for x in bd.cls[c].states.S:
                    s |= {m.lower() for m in re.findall(r'"([^"]+)"', x.get('action', '')) if m.lower() in bd.cls}
        return s
    out = {}
    for n in table_names():
        k = n.lower()
        if k not in par.cls:
            continue
        nm = par.cls[k].name
        if k not in bd.cls:
            out[nm] = 'not in Brutal Doom 22'
            continue
        why, todo, seen = bad(k), [k], {k}
        while todo and not why:
            for c in kids(todo.pop()):
                if c not in seen:
                    seen.add(c)
                    if bad(c):
                        why = 'what it makes differs: %s (%s)' % (c, bad(c))
                        break
                    todo.append(c)
        out[nm] = why
    return out


def rename(t, tag, X, title):
    for a, b in (('RSQGO_RWL', 'RSQGO_R%sL' % X), ('RSQGO_RW_', 'RSQGO_R%s_' % X), ('RSQGO_GBW_', 'RSQGO_GB%s_' % X), ('RSQGO_GW_', 'RSQGO_G%s_' % X),
                 ('RSQGO_WW_', 'RSQGO_W%s_' % X), ('RSQGO_DW_', 'RSQGO_D%s_' % X), ('RSQGO_W_', 'RSQGO_%s_' % X), ('RSQGW', 'RSQG' + X),
                 ('graphics/rsqgw', 'graphics/rsqg' + X.lower())):
        t = t.replace(a, b)
    t = re.sub(r'\b(NCARDS|NTEX|NLIQUID)_BW\b', r'\1_' + tag, t)
    t = re.sub(r'\b(Build\w*|Cards|Table|AddTable)BW(\w*)\b', r'\1%s\2' % tag, t)
    t = t.replace('for Brutal Wolfenstein II', 'for ' + title).replace('gen_parent_bw.py', 'gen_parent_bd.py').replace('Brutal Wolfenstein II', title).replace('Brutal Wolfenstein', title)
    return t


def own_set(tag, X, title, pack, folder, wad, skip):
    tmp = tempfile.mkdtemp()
    try:
        g = os.path.join(tmp, 'Gore')
        shutil.copytree(GORE, g)
        L = ['# %s: left to it' % title] + ['%s\t%s' % kv for kv in sorted(skip.items(), key=lambda kv: kv[0].lower())]
        open(os.path.join(g, 'generated', 'parent_skip_bw.txt'), 'w').write('\n'.join(L) + '\n')
        subprocess.run([sys.executable, '-I', os.path.join(g, 'tools', 'gen_parent_bw.py'), os.path.join(folder, pack), wad, os.path.join(folder, 'bd22.pk3')], check=True)
        low = tag.lower()
        for n in ('cards', 'chunk_cards', 'residue_cards', 'death_cards'):
            t = rename(open(os.path.join(g, ZS, n + '_bw.zs'), encoding='utf-8').read(), tag, X, title)
            code = '\n'.join(l for l in t.split('\n') if not l.lstrip().startswith('//'))
            left = set(re.findall(r'\b\w*(?:BW|RSQGW)\w*\b', code)) - set(re.findall(r'"[^"]*"|\'[^\']*\'', code))
            left = {x for x in left if re.search(r'^(RSQ|Build|Cards|Table|N[A-Z]+_BW)', x)}
            assert not left, (n, sorted(left)[:5])
            open(os.path.join(GORE, ZS, '%s_%s.zs' % (n, low)), 'w', encoding='utf-8', newline='\n').write(t)
        for n in ('MODELDEF.chunks', 'MODELDEF.residue', 'TEXTURES.residue', 'ANIMDEFS.residue', 'GLDEFS.residue'):
            open(os.path.join(GORE, n + low), 'w', encoding='utf-8', newline='\n').write(rename(open(os.path.join(g, n + 'bw'), encoding='utf-8').read(), tag, X, title))
        for d in ('rsqgw', 'rsqgw_res'):
            src, dst = os.path.join(g, 'graphics', d), os.path.join(GORE, 'graphics', d.replace('rsqgw', 'rsqg' + X.lower()))
            shutil.rmtree(dst, ignore_errors=True)
            if os.path.isdir(src) and os.listdir(src):
                os.makedirs(dst)
                for f in sorted(os.listdir(src)):
                    shutil.copyfile(os.path.join(src, f), os.path.join(dst, f.replace('RSQGW', 'RSQG' + X)))
        for f in sorted(os.listdir(os.path.join(g, 'generated'))):
            if f.endswith('_bw.txt') and f != 'parent_skip_bw.txt':
                t = open(os.path.join(g, 'generated', f), encoding='utf-8').read()
                open(os.path.join(GORE, 'generated', f.replace('_bw', '_' + low)), 'w', encoding='utf-8', newline='\n').write(rename(t, tag, X, title))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main(argv):
    if len(argv) < 3:
        print(__doc__.strip().split('\n\n')[-1]); return 2
    folder, wad = os.path.abspath(argv[1]), os.path.abspath(argv[2])
    bd, lbd = load(folder, ('bd22.pk3', 'bd22xmve.pk3'))
    W = {t[0]: load(folder, t[3]) for t in PARENTS}
    out = ['// GENERATED by Gore/tools/gen_parent_bd.py. Never hand-edit.',
           '// The other games with Brutal Doom\'s class names: which of our takeovers each keeps for itself, and which one is loaded.',
           'class RSQGO_ParentsBD', '{']
    marks = {}
    for tag, X, title, packs in PARENTS:
        w, l = W[tag]
        others = set(bd.cls) | {k for t in W if t != tag for k in W[t][0].cls}
        xm = D.World([(os.path.join(folder, 'bd21xmve.pk3'), 'X')]).cls if len(packs) > 1 else {}
        uniq = sorted((k for k in w.cls if k not in others and k not in xm and re.match(r'^[a-z]\w{5,}$', k)), key=lambda k: (-len(k), k))
        assert uniq, title
        marks[tag] = w.cls[uniq[0]].name
        r = compare(bd, lbd, w, l)
        skip = {n: why for n, why in r.items() if why}
        print('%s: mark %s; %d of our names are in it, %d the same thing, %d left to it' % (title, marks[tag], len(r), len(r) - len(skip), len(skip)))
        names = sorted(skip, key=str.lower)
        out += ["\tstatic const Name %s_MARK[] = { '%s' };" % (tag, marks[tag]), '\tstatic const Name %s_SKIP[] = {' % tag]
        for i in range(0, len(names), 6):
            out.append('\t\t' + ', '.join("'%s'" % s for s in names[i:i + 6]) + ',')
        out[-1] = out[-1].rstrip(',')
        out.append('\t};')
        open(os.path.join(GORE, 'generated', 'parent_skip_%s.txt' % tag.lower()), 'w', newline='\n').write(
            '\n'.join(['# GENERATED by Gore/tools/gen_parent_bd.py. %d of our takeovers are the same thing in %s and stay ours; %d are left to it, or are its own set\'s.' % (len(r) - len(skip), title, len(skip))]
                      + ['%s\t%s' % (n, skip[n]) for n in names]) + '\n')
        if X and 'skip' not in argv[3:]:
            own_set(tag, X, title, packs[0], folder, wad, skip)
    out += ['', '\t// 0 Brutal Doom 22 (or none), 1 Brutal Wolfenstein II, 2 Brutal Doom 21, 3 Brutal Doom 64, 4 Brutal Doom 21 Lite', '\tstatic int Which()', '\t{',
            '\t\tClass<Actor> m = RSQGO_Parents.BW_MARK[0];', '\t\tif (m) return 1;']
    for i, (tag, *_r) in enumerate(PARENTS):
        out += ['\t\tm = RSQGO_ParentsBD.%s_MARK[0];' % tag, '\t\tif (m) return %d;' % (i + 2)]
    out += ['\t\treturn 0;', '\t}', '', '\t// has it a set of its own (1, 2, 3)? Lite has only the list', '\tstatic bool HasSet(int w) { return w >= 1 && w <= 3; }', '',
            '\tstatic void Skip(int w, out Map<Name, int> m)', '\t{']
    for i, (cls, tag) in enumerate((('RSQGO_Parents', 'BW'), ('RSQGO_ParentsBD', 'B21'), ('RSQGO_ParentsBD', 'B64'), ('RSQGO_ParentsBD', 'B21L'))):
        out.append('\t\t%sif (w == %d) for (int i = 0; i < %s.%s_SKIP.Size(); i++) m.Insert(%s.%s_SKIP[i], 1);' % ('else ' if i else '', i + 1, cls, tag, cls, tag))
    out += ['\t}', '}', '']
    open(os.path.join(GORE, ZS, 'parents_bd.zs'), 'w', newline='\n').write('\n'.join(out))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
