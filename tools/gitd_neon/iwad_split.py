#!/usr/bin/env python3
"""RSQ GITD Neon: Doom's own textures, split by game so every name exists in the game that reads it.

GLDEFS logs a line for every material naming a texture the game doesn't have, so the neon lists are split by IWAD with
GZDoom's filter folders (a pk3's filter/<game>/ is read only for that game and the games under it):

  rsqne/gldefs_<kind>.txt               names every Doom IWAD has (Doom 1, Doom 2, TNT, Plutonia), read only in Doom
                                        games (filter/doom/GLDEFS.rsqne includes them)
  filter/doom.id.doom1/GLDEFS.rsqne     Doom 1 only
  filter/doom.id.doom2/GLDEFS.rsqne     Doom 2, TNT and Plutonia (and every edition of them), not Doom 1
  filter/doom.id.doom2.tnt/GLDEFS.rsqne       TNT's own
  filter/doom.id.doom2.plutonia/GLDEFS.rsqne  Plutonia's own
  filter/doom.freedoom.phase1 / phase2  Freedoom carries Doom 1's / Doom 2's names: the same lists
  filter/heretic.heretic, heretic.shadow / hexen.hexen, hexen.deathkings   Heretic's and Hexen's (no Doom name in them)

A name keeps the kind (wall, floor, screen, liquid) the lists already gave it; a name new to the lists (TNT's and Plutonia's
own, Doom 1's not yet listed) gets neon_pack.py's rule: liquids and screens by name, the rest wall or floor by namespace.

  python3 tools/gitd_neon/iwad_split.py doom.wad doom2.wad tnt.wad plutonia.wad heretic.wad hexen.wad
"""
import os, re, struct, sys, collections

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import neon_pack  # LIQUID, SCREEN

REPO = os.path.dirname(os.path.dirname(HERE))
GITD = os.path.join(REPO, 'lab/fx_lab/experimental/gitd_experimental')
KINDS = ('blood', 'bluefire', 'floor', 'lava', 'screen', 'toxic', 'wall', 'water')


def iwad_names(path):
    w = open(path, 'rb').read()
    _, n, o = struct.unpack('<4sii', w[:12])
    lumps = []
    for i in range(n):
        p, s, nm = struct.unpack('<ii8s', w[o + 16 * i:o + 16 * i + 16])
        lumps.append((nm.rstrip(b'\0').decode('latin1').upper(), p, s))
    tex, flats, inf = set(), set(), False
    for nm, p, s in lumps:
        if nm in ('TEXTURE1', 'TEXTURE2'):
            d = w[p:p + s]
            for j in range(struct.unpack('<i', d[:4])[0]):
                off = struct.unpack('<i', d[4 + 4 * j:8 + 4 * j])[0]
                tex.add(d[off:off + 8].rstrip(b'\0').decode('latin1').upper())
        elif nm in ('F_START', 'FF_START'):
            inf = True
        elif nm in ('F_END', 'FF_END'):
            inf = False
        elif inf and s == 4096:
            flats.add(nm)
    return tex, flats


def kind_of(name, is_flat):
    for rx, sh in neon_pack.LIQUID:
        if rx.match(name):
            return sh
    if neon_pack.SCREEN.match(name):
        return 'screen'
    return 'floor' if is_flat else 'wall'


def main():
    if len(sys.argv) != 7:
        sys.exit(__doc__)
    games = dict(zip(('doom1', 'doom2', 'tnt', 'plutonia'), (iwad_names(p) for p in sys.argv[1:5])))
    others = dict(zip(('heretic', 'hexen'), (iwad_names(p) for p in sys.argv[5:7])))
    # the lists as they stand: (what, name) -> kind, what = 'texture' or 'flat'
    have = {}
    files = [os.path.join(GITD, 'rsqne', f'gldefs_{k}.txt') for k in KINDS]
    fdir = os.path.join(GITD, 'filter')
    files += [os.path.join(fdir, d, 'GLDEFS.rsqne') for d in (os.listdir(fdir) if os.path.isdir(fdir) else [])
              if d.startswith('doom.')]
    for f in files:
        if os.path.exists(f):
            for what, n, k in re.findall(r'material (texture|flat) "([^"]+)" \{ shader "shaders/rsqne/(\w+)\.fp"', open(f).read()):
                have[(what, n.upper())] = k
    # every Doom texture and flat gets one: the listed keep their kind, the rest are added
    for g, (tex, flats) in games.items():
        for n in tex:
            if ('texture', n) not in have and ('flat', n) not in have and not n.startswith('SKY') and n not in ('AASHITTY', 'AASTINKY'):
                have[('texture', n)] = kind_of(n, False)
        for n in flats:
            if ('flat', n) not in have and ('texture', n) not in have and n != 'F_SKY1':
                have[('flat', n)] = kind_of(n, True)

    def where(what, n):
        out = set()
        for g, (tex, flats) in games.items():
            # a material's name is looked up among both walls and flats (TEXMAN_TryAny)
            if n in tex or n in flats:
                out.add(g)
        return out

    buckets = collections.defaultdict(list)   # bucket -> [(what, name, kind)]
    dropped = []
    for (what, n), k in sorted(have.items(), key=lambda x: (x[1], x[0][1])):
        g = where(what, n)
        if g == {'doom1', 'doom2', 'tnt', 'plutonia'}:
            b = 'root'
        elif g == {'doom2', 'tnt', 'plutonia'}:
            b = 'doom.id.doom2'
        elif g == {'doom1'}:
            b = 'doom.id.doom1'
        elif g == {'tnt'}:
            b = 'doom.id.doom2.tnt'
        elif g == {'plutonia'}:
            b = 'doom.id.doom2.plutonia'
        elif g == {'tnt', 'plutonia'}:
            buckets['doom.id.doom2.tnt'].append((what, n, k))
            b = 'doom.id.doom2.plutonia'
        elif not g:
            dropped.append(n)
            continue
        else:
            # some other mix (Doom 1 and TNT, say): each game's own folder
            for gg in sorted(g):
                buckets[{'doom1': 'doom.id.doom1', 'doom2': 'doom.id.doom2.commercial', 'tnt': 'doom.id.doom2.tnt',
                         'plutonia': 'doom.id.doom2.plutonia'}[gg]].append((what, n, k))
            continue
        buckets[b].append((what, n, k))

    # Heretic and Hexen: every texture and flat of their own (none shares a Doom list)
    for g, (tex, flats) in others.items():
        b = {'heretic': 'heretic.heretic', 'hexen': 'hexen.hexen'}[g]
        for n in sorted(tex):
            if 'SKY' not in n and n not in ('-',):
                buckets[b].append(('texture', n, kind_of(n, False)))
        for n in sorted(flats):
            if 'SKY' not in n and n not in ('F_SKY', 'F_SKY1'):
                buckets[b].append(('flat', n, kind_of(n, True)))

    line = lambda what, n, k: f'material {what} "{n}" {{ shader "shaders/rsqne/{k}.fp" }}'
    # root: one file per kind, as GLDEFS.txt includes them
    for k in KINDS:
        rows = [line(w, n, kk) for w, n, kk in buckets['root'] if kk == k]
        with open(os.path.join(GITD, 'rsqne', f'gldefs_{k}.txt'), 'w') as f:
            f.write(f'// RSQ GITD Neon: {k} -- names every Doom IWAD has (tools/gitd_neon/iwad_split.py; '
                    f'each game\'s own in filter/<game>/GLDEFS.rsqne)\n' + '\n'.join(rows) + ('\n' if rows else ''))
    copies = {'doom.id.doom1': ['doom.freedoom.phase1'], 'doom.id.doom2': ['doom.freedoom.phase2'],
              'heretic.heretic': ['heretic.shadow'], 'hexen.hexen': ['hexen.deathkings']}
    d = os.path.join(GITD, 'filter', 'doom')
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, 'GLDEFS.rsqne'), 'w') as f:
        f.write('// RSQ GITD Neon: the names every Doom IWAD has, read only in Doom games (tools/gitd_neon/iwad_split.py)\n'
                + ''.join(f'#include "rsqne/gldefs_{k}.txt"\n' for k in KINDS))
    for b, rows in buckets.items():
        if b == 'root':
            continue
        for folder in [b] + copies.get(b, []):
            d = os.path.join(GITD, 'filter', folder)
            os.makedirs(d, exist_ok=True)
            with open(os.path.join(d, 'GLDEFS.rsqne'), 'w') as f:
                f.write(f'// RSQ GITD Neon: the {b} textures (tools/gitd_neon/iwad_split.py)\n'
                        + '\n'.join(line(*r) for r in rows) + '\n')
    for b in sorted(buckets):
        c = collections.Counter(k for _, _, k in buckets[b])
        print(f'{b:28s} {len(buckets[b]):4d}  ' + ', '.join(f'{k} {v}' for k, v in sorted(c.items())))
    if dropped:
        print('in no Doom IWAD, dropped:', ' '.join(sorted(dropped)))


if __name__ == '__main__':
    main()
