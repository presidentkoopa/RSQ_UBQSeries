#!/usr/bin/env python3
"""RSQ GITD Neon for a map pack's own textures.

GLDEFS can only give a texture a shader by its name (no wildcards), so RSQ GlowInTheDark's neon lists (rsqne/gldefs_*.txt)
cover Doom's own textures. A map pack that brings its own textures gets the plain glow on those walls and no neon. This
writes a small add-on pk3 whose GLDEFS names that pack's textures, each with the same shader GITD gives Doom's:

  wall    shaders/rsqne/wall.fp     a texture the maps use mostly on walls
  floor   shaders/rsqne/floor.fp    a texture the maps use mostly on floors and ceilings
  screen  shaders/rsqne/screen.fp   monitors and terminals (by name)
  lava / toxic / water / blood      liquids (by name, from the pack's liquid folder)

Only textures the pack carries AND its maps use are listed, so with the pack loaded every name exists (GLDEFS logs a line for a
name that doesn't), and only names GITD doesn't already list. Skies are left alone. The shaders live in RSQ_GlowInTheDark.pk3,
so load order is: the map pack, RSQ_GlowInTheDark.pk3, this add-on.

  python3 tools/gitd_neon/neon_pack.py <Name> <texture source> <maps.wad> [<maps.wad> ...]
     <texture source>: a .names file (name<TAB>subfolder, as in packs/), a pk3, or a folder (its textures/ and flats/)
  -> pk3/RSQ_GITD_Neon_<Name>.pk3
"""
import os, re, struct, sys, zipfile, collections, io

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
GITD = os.path.join(REPO, 'lab/fx_lab/experimental/gitd_experimental/rsqne')

SCREEN = re.compile(r'^(Z?MONIT|MONITR|TRMNAL|COMPT|COMPST|COMPUTE|KEYBO)')
LIQUID = [  # (pattern, shader) checked in order, only for textures in a liquid folder or with these names
    (re.compile(r'^(LAVA|LFALL|LAVFALL|LAVAFL|FIRELAV|FIREMAG)'), 'lava'),
    (re.compile(r'^(SLIME|SLMFAL|SLUDGE|NUKAGE|GFALL|FHDS)'), 'toxic'),
    (re.compile(r'^(BLOOD|BLODGR|BLODRIP|BFALL|FHDB)'), 'blood'),
    (re.compile(r'^(FWATER|SWATER|WFALL|WF4LL|GRWAT|SFALL|FHDW)'), 'water'),
]


def names_from_source(src):
    """name -> subfolder (upper-case names)"""
    out = {}
    if src.endswith('.names'):
        for line in open(src, encoding='utf-8'):
            if not line.strip() or line.startswith('#'):
                continue
            n, _, f = line.rstrip('\n').partition('\t')
            out.setdefault(n.upper(), f.upper())
        return out
    if os.path.isdir(src):
        paths = [os.path.relpath(os.path.join(r, f), src) for r, _, fs in os.walk(src) for f in fs]
    else:
        paths = zipfile.ZipFile(src).namelist()
    for p in paths:
        parts = p.replace('\\', '/').split('/')
        if len(parts) >= 2 and parts[0].lower() in ('textures', 'flats', 'hires') and parts[-1]:
            out.setdefault(parts[-1].rsplit('.', 1)[0].upper()[:8], '/'.join(parts[1:-1]).upper())
    return out


def map_usage(wads):
    """name -> [wall uses, plane uses] over every map in the wads (Doom/Hexen binary and UDMF)"""
    use = collections.defaultdict(lambda: [0, 0])
    for wad in wads:
        w = open(wad, 'rb').read()
        _, n, o = struct.unpack('<4sii', w[:12])
        for i in range(n):
            p, s, nm = struct.unpack('<ii8s', w[o + 16 * i:o + 16 * i + 16])
            nm = nm.rstrip(b'\0')
            d = w[p:p + s]
            if nm == b'SIDEDEFS':
                for k in range(0, len(d) - 29, 30):
                    for t in (d[k + 4:k + 12], d[k + 12:k + 20], d[k + 20:k + 28]):
                        use[t.rstrip(b'\0').decode('latin1').upper()][0] += 1
            elif nm == b'SECTORS':
                for k in range(0, len(d) - 25, 26):
                    for t in (d[k + 4:k + 12], d[k + 12:k + 20]):
                        use[t.rstrip(b'\0').decode('latin1').upper()][1] += 1
            elif nm == b'TEXTMAP':
                for m in re.finditer(rb'(texture(?:top|middle|bottom|floor|ceiling))\s*=\s*"([^"]*)"', d):
                    use[m.group(2).decode('latin1').upper()][1 if m.group(1) in (b'texturefloor', b'textureceiling') else 0] += 1
    use.pop('-', None)
    return use


def main():
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    name, src, wads = sys.argv[1], sys.argv[2], sys.argv[3:]
    have = names_from_source(src)
    use = map_usage(wads)
    listed = set()
    for f in os.listdir(GITD):
        if f.startswith('gldefs_'):
            listed |= {x.upper() for x in re.findall(r'material (?:texture|flat) "([^"]+)"', open(os.path.join(GITD, f)).read())}
    pick = collections.defaultdict(list)
    for n, (walls, planes) in sorted(use.items()):
        if n not in have or n in listed or have[n] == 'SKIES' or n.startswith('SKY'):
            continue
        kind = None
        for rx, sh in LIQUID:
            if rx.match(n):
                kind = sh
                break
        if kind is None and have[n] == 'LIQUIDS':
            continue                      # a liquid we can't place (unknown kind): no shader rather than the wrong one
        if kind is None:
            kind = 'screen' if SCREEN.match(n) else ('wall' if walls >= planes else 'floor')
        pick[kind].append(n)
    lines = [f'// RSQ GITD Neon for {name}: its own textures (tools/gitd_neon/neon_pack.py). Load after RSQ_GlowInTheDark.pk3.']
    for kind in ('wall', 'floor', 'screen', 'lava', 'toxic', 'water', 'blood'):
        for n in pick[kind]:
            lines.append(f'material texture "{n}" {{ shader "shaders/rsqne/{kind}.fp" }}')
    out = os.path.join(REPO, 'pk3', f'RSQ_GITD_Neon_{name}.pk3')
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        z.writestr('GLDEFS.rsqne_' + name.lower(), '\n'.join(lines) + '\n')
    tot = sum(a + b for a, b in use.values())
    covered = sum(sum(use[n]) for k in pick for n in pick[k])
    already = sum(sum(v) for n, v in use.items() if n in listed)
    print(f'{out}: ' + ', '.join(f'{k} {len(v)}' for k, v in pick.items()))
    print(f'map surfaces: GITD already {100 * already / tot:.0f}%, this add-on {100 * covered / tot:.0f}%, '
          f'together {100 * (already + covered) / tot:.0f}%')


if __name__ == '__main__':
    main()
